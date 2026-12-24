-- LVE-2026-12-10-TASK4: extend append-only My Log correction actions.
-- This migration alters constraints/functions only. It does not UPDATE or DELETE count_entries rows.

ALTER TABLE public.count_entries
  DROP CONSTRAINT IF EXISTS count_entries_correction_metadata_check;

ALTER TABLE public.count_entries
  ADD CONSTRAINT count_entries_correction_metadata_check
  CHECK (
    (entry_kind = 'count'
      AND correction_action IS NULL
      AND correction_target_quantity IS NULL)
    OR
    (entry_kind = 'correction'
      AND correction_action IS NOT NULL
      AND correction_action IN ('bulk_replace','delete_card','add_piece','add_unit')
      AND correction_target_quantity IS NOT NULL
      AND correction_target_quantity >= 0
      AND correction_target_quantity <= 999999999
      AND (correction_action <> 'delete_card' OR correction_target_quantity = 0))
  );

CREATE OR REPLACE FUNCTION counting_private.set_count_entry_unit_factor()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO ''
AS $function$
DECLARE
  v_factor numeric;
  v_units jsonb;
  v_meta jsonb;
  v_precision integer := 3;
  v_precision_text text;
  v_base_unit text;
BEGIN
  v_factor := counting_private.unit_factor_to_base(NEW.product_id, NEW.unit);
  IF v_factor IS NULL THEN
    RAISE EXCEPTION 'UNIT_CONVERSION_REQUIRED: define a positive factor_to_base for every non-base unit';
  END IF;

  SELECT units, base_unit INTO v_units, v_base_unit
  FROM public.count_products
  WHERE id = NEW.product_id;

  IF NEW.entry_kind = 'correction' THEN
    IF NEW.correction_action IS NULL
       OR NEW.correction_action NOT IN ('bulk_replace','delete_card','add_piece','add_unit') THEN
      RAISE EXCEPTION 'INVALID_CORRECTION_ACTION';
    END IF;
    IF NEW.correction_target_quantity IS NULL OR NEW.correction_target_quantity < 0 THEN
      RAISE EXCEPTION 'INVALID_CORRECTION_TARGET';
    END IF;
    IF NEW.correction_action IN ('bulk_replace','delete_card','add_piece')
       AND NEW.unit IS DISTINCT FROM v_base_unit THEN
      RAISE EXCEPTION 'CORRECTION_MUST_USE_BASE_UNIT';
    END IF;
    IF NEW.correction_action = 'add_unit'
       AND NEW.unit IS NOT DISTINCT FROM v_base_unit THEN
      RAISE EXCEPTION 'ADD_UNIT_REQUIRES_REGISTERED_ALTERNATE_UNIT';
    END IF;
    IF NEW.correction_action IN ('add_piece','add_unit') AND NEW.quantity <= 0 THEN
      RAISE EXCEPTION 'ADDITION_CORRECTION_REQUIRES_POSITIVE_QUANTITY';
    END IF;
    IF NEW.correction_action = 'delete_card' AND NEW.correction_target_quantity <> 0 THEN
      RAISE EXCEPTION 'DELETE_CARD_TARGET_MUST_BE_ZERO';
    END IF;
  ELSIF NEW.quantity < 0 THEN
    RAISE EXCEPTION 'NEGATIVE_QUANTITY_REQUIRES_CORRECTION_EVENT';
  END IF;

  SELECT value INTO v_meta
  FROM jsonb_array_elements(coalesce(v_units, '[]'::jsonb)) AS x(value)
  WHERE value->>'__countflow_unit_meta' = 'true'
  LIMIT 1;

  v_precision_text := v_meta->>'decimal_precision';
  IF v_precision_text ~ '^[0-6]$' THEN
    v_precision := v_precision_text::integer;
  ELSIF counting_private.infer_item_unit_class(v_base_unit) = 'count' THEN
    v_precision := 0;
  END IF;

  IF NEW.quantity IS NULL OR NEW.quantity <> round(NEW.quantity, v_precision) THEN
    RAISE EXCEPTION 'QUANTITY_PRECISION_EXCEEDED: item allows at most % decimal places', v_precision;
  END IF;

  IF NEW.entry_kind = 'correction'
     AND NEW.correction_target_quantity <> round(NEW.correction_target_quantity, v_precision) THEN
    RAISE EXCEPTION 'CORRECTION_TARGET_PRECISION_EXCEEDED: item allows at most % decimal places', v_precision;
  END IF;

  NEW.unit_factor_to_base := v_factor;
  RETURN NEW;
END;
$function$;

-- New 9-argument overload; the original 7-argument RPC remains available to older clients.
CREATE OR REPLACE FUNCTION public.count_record_correction_entry(
  p_session_id uuid,
  p_product_id uuid,
  p_location_id uuid,
  p_target_quantity numeric,
  p_correction_action text,
  p_client_event_id uuid,
  p_device_id text,
  p_input_quantity numeric,
  p_input_unit text
)
RETURNS public.count_entries
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_member public.count_members;
  v_product public.count_products;
  v_entry public.count_entries;
  v_existing public.count_entries;
  v_current numeric := 0;
  v_delta numeric;
  v_target numeric;
  v_factor numeric;
  v_insert_quantity numeric;
  v_insert_unit text;
  v_lock_key bigint;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  IF p_session_id IS NULL OR p_product_id IS NULL OR p_location_id IS NULL
     OR p_client_event_id IS NULL OR nullif(btrim(p_device_id), '') IS NULL
     OR p_correction_action IS NULL
     OR p_correction_action NOT IN ('bulk_replace','delete_card','add_piece','add_unit') THEN
    RAISE EXCEPTION 'INVALID_COUNTER_CORRECTION_PAYLOAD';
  END IF;

  IF p_correction_action IN ('bulk_replace','delete_card') THEN
    IF p_target_quantity IS NULL OR p_target_quantity < 0 OR p_target_quantity > 999999999
       OR p_input_quantity IS NOT NULL OR p_input_unit IS NOT NULL
       OR (p_correction_action = 'delete_card' AND p_target_quantity <> 0) THEN
      RAISE EXCEPTION 'INVALID_COUNTER_CORRECTION_PAYLOAD';
    END IF;
  ELSE
    IF p_target_quantity IS NOT NULL
       OR p_input_quantity IS NULL OR p_input_quantity <= 0 OR p_input_quantity > 999999999
       OR nullif(btrim(p_input_unit), '') IS NULL
       OR p_input_unit IS DISTINCT FROM btrim(p_input_unit) THEN
      RAISE EXCEPTION 'INVALID_COUNTER_ADDITION_PAYLOAD';
    END IF;
  END IF;

  SELECT * INTO v_session
  FROM public.count_sessions
  WHERE id = p_session_id
  FOR SHARE;

  IF NOT FOUND OR v_session.status <> 'active' THEN
    RAISE EXCEPTION 'SESSION_NOT_ACTIVE';
  END IF;

  SELECT * INTO v_member
  FROM public.count_members m
  WHERE m.project_id = v_session.project_id
    AND m.user_id = (SELECT auth.uid())
    AND m.status = 'active'
    AND counting_private.is_countflow_account_active(m.user_id)
    AND counting_private.has_project_permission(m.project_id, 'count.entry.create')
  ORDER BY m.created_at, m.id
  LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'COUNTER_NOT_ACTIVE';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.count_devices d
    WHERE d.project_id = v_session.project_id
      AND d.member_id = v_member.id
      AND d.device_id = p_device_id
      AND d.status = 'active'
  ) THEN
    RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED';
  END IF;

  SELECT * INTO v_product
  FROM public.count_products p
  WHERE p.id = p_product_id
    AND p.project_id = v_session.project_id
    AND p.is_active;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'PRODUCT_NOT_ACTIVE_IN_PROJECT';
  END IF;

  IF p_correction_action = 'add_piece' THEN
    IF p_input_unit IS DISTINCT FROM v_product.base_unit THEN
      RAISE EXCEPTION 'ADD_PIECE_REQUIRES_BASE_UNIT';
    END IF;
  ELSIF p_correction_action = 'add_unit' THEN
    IF p_input_unit IS NOT DISTINCT FROM v_product.base_unit THEN
      RAISE EXCEPTION 'ADD_UNIT_REQUIRES_REGISTERED_ALTERNATE_UNIT';
    END IF;
  END IF;

  IF p_correction_action IN ('add_piece','add_unit') THEN
    v_factor := counting_private.unit_factor_to_base(p_product_id, p_input_unit);
    IF v_factor IS NULL OR v_factor <= 0 OR v_factor > 1000000000 THEN
      RAISE EXCEPTION 'UNIT_CONVERSION_REQUIRED: selected unit is not registered for this product';
    END IF;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.count_locations l
    WHERE l.id = p_location_id
      AND l.project_id = v_session.project_id
  ) THEN
    RAISE EXCEPTION 'LOCATION_NOT_IN_PROJECT';
  END IF;

  IF NOT counting_private.member_has_location_assignment(
    p_session_id, v_member.id, p_location_id
  ) THEN
    RAISE EXCEPTION 'LOCATION_NOT_ASSIGNED';
  END IF;

  v_lock_key := pg_catalog.hashtextextended(
    p_session_id::text || ':' || p_product_id::text || ':' || p_location_id::text,
    0
  );
  PERFORM pg_catalog.pg_advisory_xact_lock(v_lock_key);

  SELECT * INTO v_existing
  FROM public.count_entries e
  WHERE e.session_id = p_session_id
    AND e.client_event_id = p_client_event_id;

  IF FOUND THEN
    IF v_existing.member_id IS DISTINCT FROM v_member.id
       OR v_existing.product_id IS DISTINCT FROM p_product_id
       OR v_existing.location_id IS DISTINCT FROM p_location_id
       OR v_existing.entry_kind IS DISTINCT FROM 'correction'
       OR v_existing.correction_action IS DISTINCT FROM p_correction_action
       OR v_existing.device_id IS DISTINCT FROM p_device_id
       OR (p_correction_action IN ('bulk_replace','delete_card')
           AND v_existing.correction_target_quantity IS DISTINCT FROM p_target_quantity)
       OR (p_correction_action IN ('add_piece','add_unit')
           AND (v_existing.quantity IS DISTINCT FROM p_input_quantity
             OR v_existing.unit IS DISTINCT FROM p_input_unit)) THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
    RETURN v_existing;
  END IF;

  SELECT c.counted_qty INTO v_current
  FROM counting_private.member_effective_counts(p_session_id, v_member.id) c
  WHERE c.product_id = p_product_id
    AND c.location_id IS NOT DISTINCT FROM p_location_id;

  v_current := coalesce(v_current, 0);

  IF p_correction_action IN ('bulk_replace','delete_card') THEN
    v_target := p_target_quantity;
    v_delta := v_target - v_current;
    v_insert_quantity := v_delta;
    v_insert_unit := v_product.base_unit;
  ELSE
    v_delta := p_input_quantity * v_factor;
    v_target := v_current + v_delta;
    v_insert_quantity := p_input_quantity;
    v_insert_unit := p_input_unit;
  END IF;

  IF v_target < 0 OR v_target > 999999999 THEN
    RAISE EXCEPTION 'CORRECTION_TARGET_OUT_OF_RANGE';
  END IF;

  INSERT INTO public.count_entries(
    session_id, project_id, product_id, location_id, member_id,
    client_event_id, quantity, unit, scan_code, device_id, note,
    entry_kind, correction_action, correction_target_quantity
  )
  VALUES (
    p_session_id, v_session.project_id, p_product_id, p_location_id, v_member.id,
    p_client_event_id, v_insert_quantity, v_insert_unit,
    coalesce(v_product.barcode, v_product.sku), p_device_id,
    CASE p_correction_action
      WHEN 'bulk_replace' THEN 'CountFlow My Log: Bulk replacement correction'
      WHEN 'delete_card' THEN 'CountFlow My Log: card deletion correction'
      WHEN 'add_piece' THEN 'CountFlow My Log: base-unit addition correction'
      ELSE 'CountFlow My Log: registered-unit addition correction'
    END,
    'correction', p_correction_action, v_target
  )
  RETURNING * INTO v_entry;

  RETURN v_entry;
END;
$function$;

REVOKE ALL ON FUNCTION public.count_record_correction_entry(uuid,uuid,uuid,numeric,text,uuid,text,numeric,text)
  FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.count_record_correction_entry(uuid,uuid,uuid,numeric,text,uuid,text,numeric,text)
  TO authenticated;

COMMENT ON FUNCTION public.count_record_correction_entry(uuid,uuid,uuid,numeric,text,uuid,text,numeric,text)
  IS 'Append-only My Log correction and addition events. Computes base-unit deltas under an advisory position lock, validates units server-side, and never updates or deletes count_entries.';

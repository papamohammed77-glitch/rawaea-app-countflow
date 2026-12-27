-- LVE-2026-12-09 Counter My Log: append-only signed correction events.
-- Existing count rows remain immutable. Only this security-definer RPC may append corrections.

ALTER TABLE public.count_entries
  ADD COLUMN entry_kind text NOT NULL DEFAULT 'count',
  ADD COLUMN correction_action text,
  ADD COLUMN correction_target_quantity numeric(24,8);

ALTER TABLE public.count_entries
  ADD CONSTRAINT count_entries_entry_kind_check
    CHECK (entry_kind IN ('count','correction')),
  ADD CONSTRAINT count_entries_correction_metadata_check
    CHECK (
      (entry_kind='count' AND correction_action IS NULL AND correction_target_quantity IS NULL)
      OR
      (entry_kind='correction'
        AND correction_action IN ('bulk_replace','delete_card')
        AND correction_target_quantity IS NOT NULL
        AND correction_target_quantity >= 0
        AND (correction_action <> 'delete_card' OR correction_target_quantity = 0))
    );

ALTER TABLE public.count_entries
  DROP CONSTRAINT count_entries_quantity_check;
ALTER TABLE public.count_entries
  ADD CONSTRAINT count_entries_quantity_check
    CHECK (entry_kind='correction' OR quantity >= 0);

-- Preserve the original direct-insert path for ordinary count events only.
DROP POLICY IF EXISTS count_entries_insert ON public.count_entries;
CREATE POLICY count_entries_insert
ON public.count_entries
FOR INSERT
TO authenticated
WITH CHECK (
  entry_kind = 'count'
  AND correction_action IS NULL
  AND correction_target_quantity IS NULL
  AND quantity >= 0
  AND quantity <= 999999999
  AND client_event_id IS NOT NULL
  AND NULLIF(btrim(device_id), '') IS NOT NULL
  AND counted_at >= now() - interval '5 minutes'
  AND counted_at <= now() + interval '1 minute'
  AND revision = 1
  AND count_round = 1
  AND supersedes_id IS NULL
  AND recount_task_id IS NULL
  AND location_id IS NOT NULL
  AND counting_private.has_project_permission(project_id, 'count.entry.create')
  AND EXISTS (
    SELECT 1 FROM public.count_sessions s
    WHERE s.id = count_entries.session_id
      AND s.project_id = count_entries.project_id
      AND s.status = 'active'
  )
  AND EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id = count_entries.member_id
      AND m.project_id = count_entries.project_id
      AND m.user_id = (SELECT auth.uid())
      AND m.status = 'active'
  )
  AND EXISTS (
    SELECT 1 FROM public.count_products p
    WHERE p.id = count_entries.product_id
      AND p.project_id = count_entries.project_id
      AND p.is_active
      AND (
        p.base_unit = count_entries.unit
        OR EXISTS (
          SELECT 1
          FROM jsonb_array_elements(
            CASE WHEN jsonb_typeof(p.units)='array' THEN p.units ELSE '[]'::jsonb END
          ) u(value)
          WHERE coalesce(u.value->>'name',u.value#>>'{}') = count_entries.unit
        )
      )
  )
  AND EXISTS (
    SELECT 1 FROM public.count_locations l
    WHERE l.id = count_entries.location_id
      AND l.project_id = count_entries.project_id
  )
  AND EXISTS (
    SELECT 1 FROM public.count_devices d
    WHERE d.project_id = count_entries.project_id
      AND d.member_id = count_entries.member_id
      AND d.device_id = count_entries.device_id
      AND d.status = 'active'
  )
  AND counting_private.member_has_location_assignment(
    session_id, member_id, location_id
  )
);

-- The entry trigger now serializes all changes for the same session/product/location.
-- This prevents a count insert from racing with a server-computed Bulk correction.
CREATE OR REPLACE FUNCTION counting_private.guard_count_entry_queue_barrier()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_lock_key bigint;
BEGIN
  v_lock_key := pg_catalog.hashtextextended(
    NEW.session_id::text || ':' || NEW.product_id::text || ':' || NEW.location_id::text,
    0
  );
  PERFORM pg_catalog.pg_advisory_xact_lock(v_lock_key);

  SELECT * INTO v_session
  FROM public.count_sessions
  WHERE id = NEW.session_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;

  IF v_session.queue_barrier_action = 'approve' AND EXISTS (
    SELECT 1
    FROM public.count_presence p
    WHERE p.session_id = NEW.session_id
      AND p.member_id = NEW.member_id
      AND p.device_id = NEW.device_id
      AND p.acknowledged_lifecycle_version = v_session.sync_barrier_version
      AND (p.pending_queue_count = 0 OR p.queue_resolution = 'waived')
  ) THEN
    RAISE EXCEPTION 'SESSION_QUEUE_BARRIER_FROZEN_DEVICE';
  END IF;

  RETURN NEW;
END;
$function$;

-- Keep the existing product-specific decimal precision guard.
-- Corrections are expressed only in the product's base unit; normal counts stay non-negative.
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
    IF NEW.unit IS DISTINCT FROM v_base_unit THEN
      RAISE EXCEPTION 'CORRECTION_MUST_USE_BASE_UNIT';
    END IF;
    IF NEW.correction_target_quantity IS NULL OR NEW.correction_target_quantity < 0 THEN
      RAISE EXCEPTION 'INVALID_CORRECTION_TARGET';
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

-- Global effective totals now apply the latest reviewed recount as a baseline,
-- then add any later count/correction events. Signed corrections are never updates/deletes.
CREATE OR REPLACE FUNCTION counting_private.session_effective_counts(p_session_id uuid)
RETURNS TABLE(
  product_id uuid,
  location_id uuid,
  counted_qty numeric,
  unit text,
  events bigint,
  counters integer
)
LANGUAGE sql
STABLE
SET search_path TO ''
AS $function$
  WITH latest_reviewed_recount AS (
    SELECT DISTINCT ON (t.product_id, t.location_id)
      t.product_id,
      t.location_id,
      re.id AS entry_id,
      re.base_quantity AS counted_qty,
      re.counted_at AS baseline_at,
      p.base_unit AS unit
    FROM public.count_recount_tasks t
    JOIN public.count_products p ON p.id = t.product_id
    JOIN LATERAL (
      SELECT e.id, e.base_quantity, e.counted_at
      FROM public.count_entries e
      WHERE e.recount_task_id = t.id
      ORDER BY e.counted_at DESC, e.id DESC
      LIMIT 1
    ) re ON true
    WHERE t.session_id = p_session_id
      AND t.status = 'reviewed'
      AND t.second_count_quantity IS NOT NULL
    ORDER BY t.product_id, t.location_id,
      t.reviewed_at DESC NULLS LAST, t.created_at DESC, t.id DESC
  ),
  base_after_recount AS (
    SELECT e.product_id, e.location_id,
      sum(e.base_quantity)::numeric AS counted_qty,
      max(p.base_unit) AS unit
    FROM public.count_entries e
    JOIN public.count_products p ON p.id = e.product_id
    LEFT JOIN latest_reviewed_recount r
      ON r.product_id = e.product_id
     AND r.location_id IS NOT DISTINCT FROM e.location_id
    WHERE e.session_id = p_session_id
      AND e.recount_task_id IS NULL
      AND (r.baseline_at IS NULL OR e.counted_at > r.baseline_at)
    GROUP BY e.product_id, e.location_id
  ),
  effective_positions AS (
    SELECT
      coalesce(b.product_id, r.product_id) AS product_id,
      coalesce(b.location_id, r.location_id) AS location_id,
      CASE WHEN r.entry_id IS NOT NULL
        THEN r.counted_qty + coalesce(b.counted_qty, 0)
        ELSE b.counted_qty
      END AS counted_qty,
      coalesce(r.unit, b.unit, 'وحدة') AS unit
    FROM base_after_recount b
    FULL OUTER JOIN latest_reviewed_recount r
      ON r.product_id = b.product_id
     AND r.location_id IS NOT DISTINCT FROM b.location_id
  ),
  metrics AS (
    SELECT e.product_id, e.location_id,
      count(*)::bigint AS events,
      count(DISTINCT e.member_id)::integer AS counters
    FROM public.count_entries e
    WHERE e.session_id = p_session_id
    GROUP BY e.product_id, e.location_id
  )
  SELECT e.product_id, e.location_id, e.counted_qty, e.unit,
    coalesce(m.events, 0), coalesce(m.counters, 0)
  FROM effective_positions e
  LEFT JOIN metrics m
    ON m.product_id = e.product_id
   AND m.location_id IS NOT DISTINCT FROM e.location_id;
$function$;

-- Member-scoped effective ledger and unit breakdown. The explicit member predicate
-- is retained even when called from a SECURITY DEFINER correction RPC.
CREATE OR REPLACE FUNCTION counting_private.member_effective_counts(
  p_session_id uuid,
  p_member_id uuid
)
RETURNS TABLE(
  product_id uuid,
  location_id uuid,
  counted_qty numeric,
  base_unit text,
  unit_breakdown jsonb,
  event_count bigint,
  last_event_at timestamptz
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path TO ''
AS $function$
  WITH latest_reviewed_recount AS (
    SELECT DISTINCT ON (t.product_id, t.location_id)
      t.product_id,
      t.location_id,
      re.id AS entry_id,
      re.counted_at AS baseline_at
    FROM public.count_recount_tasks t
    JOIN LATERAL (
      SELECT e.id, e.counted_at
      FROM public.count_entries e
      WHERE e.recount_task_id = t.id
        AND e.member_id = p_member_id
      ORDER BY e.counted_at DESC, e.id DESC
      LIMIT 1
    ) re ON true
    WHERE t.session_id = p_session_id
      AND t.assigned_member_id = p_member_id
      AND t.status = 'reviewed'
      AND t.second_count_quantity IS NOT NULL
    ORDER BY t.product_id, t.location_id,
      t.reviewed_at DESC NULLS LAST, t.created_at DESC, t.id DESC
  ),
  effective_events AS (
    SELECT e.*
    FROM public.count_entries e
    LEFT JOIN latest_reviewed_recount r
      ON r.product_id = e.product_id
     AND r.location_id IS NOT DISTINCT FROM e.location_id
    WHERE e.session_id = p_session_id
      AND e.member_id = p_member_id
      AND e.recount_task_id IS NULL
      AND (r.baseline_at IS NULL OR e.counted_at > r.baseline_at)
    UNION ALL
    SELECT e.*
    FROM latest_reviewed_recount r
    JOIN public.count_entries e ON e.id = r.entry_id
  ),
  unit_rows AS (
    SELECT product_id, location_id, unit, entry_kind,
      correction_action,
      sum(quantity)::numeric AS quantity,
      max(unit_factor_to_base)::numeric AS factor_to_base,
      sum(base_quantity)::numeric AS base_quantity,
      count(*)::bigint AS events
    FROM effective_events
    GROUP BY product_id, location_id, unit, entry_kind, correction_action
  ),
  position_rows AS (
    SELECT product_id, location_id,
      sum(base_quantity)::numeric AS counted_qty,
      count(*)::bigint AS event_count,
      max(counted_at) AS last_event_at
    FROM effective_events
    GROUP BY product_id, location_id
  )
  SELECT p.product_id, p.location_id, p.counted_qty,
    item.base_unit,
    coalesce((
      SELECT jsonb_agg(
        jsonb_build_object(
          'unit', u.unit,
          'quantity', u.quantity,
          'factor_to_base', u.factor_to_base,
          'base_quantity', u.base_quantity,
          'entry_kind', u.entry_kind,
          'correction_action', u.correction_action,
          'events', u.events
        )
        ORDER BY u.unit, u.entry_kind, coalesce(u.correction_action, '')
      )
      FROM unit_rows u
      WHERE u.product_id = p.product_id
        AND u.location_id IS NOT DISTINCT FROM p.location_id
    ), '[]'::jsonb),
    p.event_count, p.last_event_at
  FROM position_rows p
  JOIN public.count_products item ON item.id = p.product_id;
$function$;

REVOKE ALL ON FUNCTION counting_private.member_effective_counts(uuid,uuid)
  FROM PUBLIC, anon;
GRANT USAGE ON SCHEMA counting_private TO authenticated;
GRANT EXECUTE ON FUNCTION counting_private.member_effective_counts(uuid,uuid)
  TO authenticated;

-- Public read RPC: only the active authenticated counter's assigned session/device
-- and only rows belonging to that exact member.
CREATE OR REPLACE FUNCTION public.count_get_counter_my_log(
  p_session_id uuid,
  p_device_id text
)
RETURNS TABLE(
  product_id uuid,
  location_id uuid,
  counted_qty numeric,
  base_unit text,
  unit_breakdown jsonb,
  event_count bigint,
  last_event_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_member_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;
  IF p_session_id IS NULL OR nullif(btrim(p_device_id), '') IS NULL THEN
    RAISE EXCEPTION 'INVALID_COUNTER_LOG_SCOPE';
  END IF;

  SELECT s.project_id, s.status
  INTO v_project_id, v_session_status
  FROM public.count_sessions s
  WHERE s.id = p_session_id;

  IF NOT FOUND OR v_session_status NOT IN ('active','paused','review') THEN
    RAISE EXCEPTION 'COUNTER_LOG_SESSION_NOT_AVAILABLE';
  END IF;

  SELECT m.id INTO v_member_id
  FROM public.count_members m
  WHERE m.project_id = v_project_id
    AND m.user_id = (SELECT auth.uid())
    AND m.status = 'active'
    AND counting_private.has_project_permission(m.project_id, 'count.entry.create')
  ORDER BY m.created_at, m.id
  LIMIT 1;

  IF v_member_id IS NULL THEN
    RAISE EXCEPTION 'COUNTER_NOT_ACTIVE';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.count_devices d
    WHERE d.project_id = v_project_id
      AND d.member_id = v_member_id
      AND d.device_id = p_device_id
      AND d.status = 'active'
  ) THEN
    RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.count_assignments a
    WHERE a.session_id = p_session_id
      AND a.project_id = v_project_id
      AND a.member_id = v_member_id
      AND a.status IN ('assigned','active','done')
  ) THEN
    RAISE EXCEPTION 'ASSIGNMENT_REQUIRED';
  END IF;

  RETURN QUERY
  SELECT *
  FROM counting_private.member_effective_counts(p_session_id, v_member_id);
END;
$function$;

REVOKE ALL ON FUNCTION public.count_get_counter_my_log(uuid,text)
  FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.count_get_counter_my_log(uuid,text)
  TO authenticated;

-- Server-side Bulk replacement / card deletion. The RPC computes the signed delta
-- under the same per-position transaction lock used by all entry inserts.
CREATE OR REPLACE FUNCTION public.count_record_correction_entry(
  p_session_id uuid,
  p_product_id uuid,
  p_location_id uuid,
  p_target_quantity numeric,
  p_correction_action text,
  p_client_event_id uuid,
  p_device_id text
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
  v_lock_key bigint;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;
  IF p_session_id IS NULL OR p_product_id IS NULL OR p_location_id IS NULL
     OR p_client_event_id IS NULL OR nullif(btrim(p_device_id), '') IS NULL
     OR p_target_quantity IS NULL OR p_target_quantity < 0
     OR p_target_quantity > 999999999
     OR p_correction_action NOT IN ('bulk_replace','delete_card')
     OR (p_correction_action = 'delete_card' AND p_target_quantity <> 0) THEN
    RAISE EXCEPTION 'INVALID_COUNTER_CORRECTION_PAYLOAD';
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
       OR v_existing.correction_target_quantity IS DISTINCT FROM p_target_quantity
       OR v_existing.device_id IS DISTINCT FROM p_device_id THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
    RETURN v_existing;
  END IF;

  SELECT c.counted_qty INTO v_current
  FROM counting_private.member_effective_counts(p_session_id, v_member.id) c
  WHERE c.product_id = p_product_id
    AND c.location_id IS NOT DISTINCT FROM p_location_id;

  v_current := coalesce(v_current, 0);
  v_delta := p_target_quantity - v_current;

  INSERT INTO public.count_entries(
    session_id, project_id, product_id, location_id, member_id,
    client_event_id, quantity, unit, scan_code, device_id, note,
    entry_kind, correction_action, correction_target_quantity
  )
  VALUES (
    p_session_id, v_session.project_id, p_product_id, p_location_id, v_member.id,
    p_client_event_id, v_delta, v_product.base_unit, v_product.barcode, p_device_id,
    CASE p_correction_action
      WHEN 'delete_card' THEN 'CountFlow My Log: card deletion correction'
      ELSE 'CountFlow My Log: Bulk replacement correction'
    END,
    'correction', p_correction_action, p_target_quantity
  )
  RETURNING * INTO v_entry;

  RETURN v_entry;
END;
$function$;

REVOKE ALL ON FUNCTION public.count_record_correction_entry(uuid,uuid,uuid,numeric,text,uuid,text)
  FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.count_record_correction_entry(uuid,uuid,uuid,numeric,text,uuid,text)
  TO authenticated;

COMMENT ON FUNCTION public.count_get_counter_my_log(uuid,text)
  IS 'Read-only member-scoped effective CountFlow log. Returns one row per product/location and unit breakdown; excludes other members.';
COMMENT ON FUNCTION public.count_record_correction_entry(uuid,uuid,uuid,numeric,text,uuid,text)
  IS 'Append-only counter correction. Computes a signed base-unit delta under an advisory position lock; never updates or deletes count_entries.';
COMMENT ON TABLE public.count_entries
  IS 'Append-only CountFlow event ledger. entry_kind=count rows are non-negative counts; entry_kind=correction rows are signed base-unit adjustments. Never UPDATE or DELETE.';

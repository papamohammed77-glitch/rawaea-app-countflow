-- Correct the manual-unknown marker check without SQL string escape ambiguity.
-- Uses chr(10) so the marker's description, kind and notes lines are validated exactly.
CREATE OR REPLACE FUNCTION counting_private.guard_unknown_count_entry_scope()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_branch public.count_locations;
  v_shelf public.count_locations;
  v_branch_in_assignment boolean := false;
BEGIN
  IF NEW.entry_kind <> 'count' THEN RETURN NEW; END IF;

  SELECT * INTO v_session FROM public.count_sessions s
  WHERE s.id=NEW.session_id AND s.project_id=NEW.project_id AND s.status='active';
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE_OR_PROJECT_MISMATCH'; END IF;

  IF NOT EXISTS (SELECT 1 FROM public.count_members m
    WHERE m.id=NEW.member_id AND m.project_id=NEW.project_id
      AND m.user_id=(SELECT auth.uid()) AND m.status='active'
      AND counting_private.is_my_countflow_account_active()
      AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  ) THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;

  -- Product-unknown rows carry raw_barcode. Branch/shelf context-only markers
  -- may omit product_id/raw_barcode only when quantity is exactly zero and
  -- at least one raw context barcode is present.
  -- Description-only unknown items use the existing note column's validated marker.
  -- Context-only branch/shelf markers remain limited to zero quantity.
  IF NEW.product_id IS NULL
     AND nullif(btrim(NEW.raw_barcode),'') IS NULL
     AND NOT (
       (
         coalesce(NEW.quantity,0)=0
         AND (
           nullif(btrim(NEW.raw_branch_barcode),'') IS NOT NULL
           OR nullif(btrim(NEW.raw_shelf_barcode),'') IS NOT NULL
         )
       )
       OR (
       coalesce(NEW.note,'') LIKE 'وصف مجهول: %'
       AND length(btrim(split_part(coalesce(NEW.note,''),chr(10),1))) > length('وصف مجهول: ')
       AND (
         position(chr(10)||'نوع العد: piece'||chr(10)||'ملاحظات العداد:'||chr(10) in coalesce(NEW.note,''))>0
         OR position(chr(10)||'نوع العد: weight'||chr(10)||'ملاحظات العداد:'||chr(10) in coalesce(NEW.note,''))>0
       )
     )
     ) THEN
    RAISE EXCEPTION 'UNKNOWN_PRODUCT_RAW_BARCODE_REQUIRED';
  END IF;

  IF NEW.branch_location_id IS NOT NULL THEN
    SELECT * INTO v_branch FROM public.count_locations b
    WHERE b.id=NEW.branch_location_id AND b.project_id=NEW.project_id
      AND b.location_type IN ('site','branch','store','warehouse','market','hypermarket');
    IF NOT FOUND THEN RAISE EXCEPTION 'BRANCH_NOT_FOUND_OR_INVALID_TYPE'; END IF;
    IF NEW.location_id IS NULL THEN
      IF NOT counting_private.session_location_in_scope(NEW.session_id,NEW.branch_location_id) THEN
        RAISE EXCEPTION 'BRANCH_OUTSIDE_SESSION_SCOPE';
      END IF;
      SELECT EXISTS (
        SELECT 1 FROM public.count_assignments a
        WHERE a.project_id=NEW.project_id AND a.session_id=NEW.session_id
          AND a.member_id=NEW.member_id AND a.status IN ('assigned','active')
          AND (a.location_id IS NULL OR counting_private.is_location_descendant_or_self(
            NEW.branch_location_id,a.location_id,NEW.project_id
          ))
      ) INTO v_branch_in_assignment;
      IF NOT v_branch_in_assignment THEN RAISE EXCEPTION 'BRANCH_NOT_IN_COUNTER_ASSIGNMENT_SUBTREE'; END IF;
    END IF;
  ELSIF NEW.location_id IS NULL AND nullif(btrim(NEW.raw_branch_barcode),'') IS NULL THEN
    RAISE EXCEPTION 'BRANCH_OR_BRANCH_BARCODE_REQUIRED';
  END IF;

  IF NEW.location_id IS NOT NULL THEN
    SELECT * INTO v_shelf FROM public.count_locations l
    WHERE l.id=NEW.location_id AND l.project_id=NEW.project_id
      AND l.location_type IN ('shelf','bin','rack')
      AND NOT EXISTS (SELECT 1 FROM public.count_locations child
        WHERE child.project_id=l.project_id AND child.parent_id=l.id);
    IF NOT FOUND THEN RAISE EXCEPTION 'SHELF_NOT_FOUND_OR_NOT_LEAF'; END IF;
    IF NOT counting_private.member_has_location_assignment(NEW.session_id,NEW.member_id,NEW.location_id) THEN
      RAISE EXCEPTION 'SHELF_NOT_ASSIGNED'; END IF;
    IF NEW.branch_location_id IS NOT NULL
      AND NOT counting_private.is_location_descendant_or_self(NEW.location_id,NEW.branch_location_id,NEW.project_id) THEN
      RAISE EXCEPTION 'SHELF_OUTSIDE_BRANCH'; END IF;
  ELSE
    IF nullif(btrim(NEW.raw_shelf_barcode),'') IS NULL THEN
      IF NOT (
        coalesce(NEW.quantity,0)=0
        AND NEW.branch_location_id IS NULL
        AND nullif(btrim(NEW.raw_branch_barcode),'') IS NOT NULL
      ) THEN
        RAISE EXCEPTION 'SHELF_OR_SHELF_BARCODE_REQUIRED';
      END IF;
    END IF;
    IF NEW.branch_location_id IS NULL AND nullif(btrim(NEW.raw_branch_barcode),'') IS NULL THEN
      RAISE EXCEPTION 'UNKNOWN_SHELF_BRANCH_CONTEXT_REQUIRED';
    END IF;
  END IF;

  IF NEW.product_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.count_products p
    WHERE p.id=NEW.product_id AND p.project_id=NEW.project_id AND p.is_active
  ) THEN RAISE EXCEPTION 'PRODUCT_NOT_ACTIVE_IN_PROJECT'; END IF;

  RETURN NEW;
END;
$function$
;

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
  IF NEW.product_id IS NULL THEN
    IF NEW.entry_kind <> 'count'
       OR NOT (
         nullif(btrim(NEW.raw_barcode),'') IS NOT NULL
         OR (
           coalesce(NEW.quantity,0)=0
           AND (
             nullif(btrim(NEW.raw_branch_barcode),'') IS NOT NULL
             OR nullif(btrim(NEW.raw_shelf_barcode),'') IS NOT NULL
           )
         )
         OR (
       coalesce(NEW.note,'') LIKE 'وصف مجهول: %'
       AND length(btrim(split_part(coalesce(NEW.note,''),chr(10),1))) > length('وصف مجهول: ')
       AND (
         position(chr(10)||'نوع العد: piece'||chr(10)||'ملاحظات العداد:'||chr(10) in coalesce(NEW.note,''))>0
         OR position(chr(10)||'نوع العد: weight'||chr(10)||'ملاحظات العداد:'||chr(10) in coalesce(NEW.note,''))>0
       )
     )
       ) THEN
      RAISE EXCEPTION 'PRODUCT_REQUIRED_FOR_COUNT_ENTRY';
    END IF;
    -- A raw identifier is never converted until a trusted product is linked.
    -- Zero-quantity branch/shelf context markers use neutral factor 1.
    NEW.unit_factor_to_base := 1;
    RETURN NEW;
  END IF;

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
$function$
;

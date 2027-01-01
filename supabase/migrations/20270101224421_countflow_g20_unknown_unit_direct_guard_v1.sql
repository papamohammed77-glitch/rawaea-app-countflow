-- G20 M9 direct INSERT guard; no schema, RLS or GRANT changes.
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
  v_requested_unit text;
BEGIN
  IF NEW.entry_kind <> 'count' THEN RETURN NEW; END IF;

  SELECT * INTO v_session FROM public.count_sessions s
  WHERE s.id=NEW.session_id AND s.project_id=NEW.project_id
    AND s.status IN ('planned','active','paused','review');
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_COUNTABLE_OR_PROJECT_MISMATCH'; END IF;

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

  -- Unknown product entries cannot create or persist an unregistered unit.
  -- Preserve a legacy client's requested unit in notes, then store only the neutral unit.
  IF NEW.product_id IS NULL AND (
    nullif(btrim(NEW.raw_barcode),'') IS NOT NULL
    OR coalesce(NEW.note,'') LIKE 'وصف مجهول: %'
  ) THEN
    v_requested_unit := coalesce(nullif(btrim(NEW.unit),''),'وحدة');
    IF length(v_requested_unit)>40 THEN RAISE EXCEPTION 'INVALID_UNIT'; END IF;
    IF v_requested_unit<>'وحدة'
       AND position('الوحدة المطلوبة: '||v_requested_unit in coalesce(NEW.note,''))=0 THEN
      NEW.note := concat_ws(chr(10),nullif(btrim(NEW.note),''),'الوحدة المطلوبة: '||v_requested_unit);
    END IF;
    NEW.unit := 'وحدة';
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


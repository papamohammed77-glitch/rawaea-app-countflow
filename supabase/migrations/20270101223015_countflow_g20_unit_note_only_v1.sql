-- Applied in rawaea-staging at 20270101223015; source parity.
CREATE OR REPLACE FUNCTION public.count_record_unknown_entry(p_session_id uuid, p_client_event_id uuid, p_product_id uuid, p_location_id uuid, p_branch_location_id uuid, p_quantity numeric, p_unit text, p_scan_code text, p_device_id text, p_note text, p_raw_barcode text, p_raw_shelf_barcode text, p_raw_branch_barcode text)
 RETURNS count_entries
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_member public.count_members;
  v_entry public.count_entries;
  v_requested_unit text := coalesce(nullif(btrim(p_unit),''),'وحدة');
  v_unit text;
  v_note text := nullif(btrim(p_note),'');
  v_legacy_note text := nullif(btrim(p_note),'');
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF p_client_event_id IS NULL THEN RAISE EXCEPTION 'CLIENT_EVENT_ID_REQUIRED'; END IF;
  IF p_quantity IS NULL OR p_quantity<0 OR p_quantity>999999999 THEN RAISE EXCEPTION 'INVALID_QUANTITY'; END IF;
  IF length(v_requested_unit)>40 THEN RAISE EXCEPTION 'INVALID_UNIT'; END IF;
  IF nullif(btrim(p_raw_barcode),'') IS NULL
     AND nullif(btrim(p_raw_shelf_barcode),'') IS NULL
     AND nullif(btrim(p_raw_branch_barcode),'') IS NULL THEN
    RAISE EXCEPTION 'RAW_IDENTIFIER_REQUIRED';
  END IF;

  -- An entry without a catalog product cannot register a new unit.
  -- Preserve a legacy client's proposed unit in notes so the Owner can resolve it later.
  v_unit := CASE WHEN p_product_id IS NULL THEN 'وحدة' ELSE v_requested_unit END;
  IF p_product_id IS NULL AND v_requested_unit<>'وحدة' THEN
    v_note := concat_ws(chr(10),v_note,'الوحدة المطلوبة: '||v_requested_unit);
  END IF;

  SELECT * INTO v_session
  FROM public.count_sessions s
  WHERE s.id=p_session_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session.status NOT IN ('planned','active','paused','review') THEN
    IF v_session.status='completed' THEN RAISE EXCEPTION 'SESSION_COMPLETED'; END IF;
    IF v_session.status='cancelled' THEN RAISE EXCEPTION 'SESSION_CANCELLED'; END IF;
    RAISE EXCEPTION 'SESSION_NOT_COUNTABLE';
  END IF;

  SELECT * INTO v_member
  FROM public.count_members m
  WHERE m.project_id=v_session.project_id
    AND m.user_id=(SELECT auth.uid())
    AND m.status='active'
    AND counting_private.is_my_countflow_account_active()
    AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  ORDER BY m.created_at,m.id
  LIMIT 1;
  IF NOT FOUND THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;

  IF nullif(btrim(p_device_id),'') IS NULL THEN RAISE EXCEPTION 'INVALID_DEVICE_ID'; END IF;

  SELECT * INTO v_entry
  FROM public.count_entries e
  WHERE e.session_id=p_session_id AND e.client_event_id=p_client_event_id;
  IF FOUND THEN
    IF v_entry.project_id IS DISTINCT FROM v_session.project_id
      OR v_entry.member_id IS DISTINCT FROM v_member.id
      OR v_entry.quantity IS DISTINCT FROM p_quantity
      OR (
        v_entry.unit IS DISTINCT FROM v_unit
        AND NOT (p_product_id IS NULL AND v_entry.unit IS NOT DISTINCT FROM v_requested_unit)
      )
      OR v_entry.scan_code IS DISTINCT FROM nullif(btrim(p_scan_code),'')
      OR v_entry.device_id IS DISTINCT FROM p_device_id
      OR (
        v_entry.note IS DISTINCT FROM v_note
        AND NOT (p_product_id IS NULL AND v_entry.note IS NOT DISTINCT FROM v_legacy_note)
      )
      OR v_entry.raw_barcode IS DISTINCT FROM nullif(btrim(p_raw_barcode),'')
      OR v_entry.raw_shelf_barcode IS DISTINCT FROM nullif(btrim(p_raw_shelf_barcode),'')
      OR v_entry.raw_branch_barcode IS DISTINCT FROM nullif(btrim(p_raw_branch_barcode),'') THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
    RETURN v_entry;
  END IF;

  INSERT INTO public.count_entries(
    session_id,project_id,product_id,location_id,branch_location_id,
    member_id,client_event_id,quantity,unit,scan_code,device_id,note,
    raw_barcode,raw_shelf_barcode,raw_branch_barcode
  )
  VALUES(
    p_session_id,v_session.project_id,p_product_id,p_location_id,p_branch_location_id,
    v_member.id,p_client_event_id,p_quantity,v_unit,nullif(btrim(p_scan_code),''),p_device_id,
    v_note,nullif(btrim(p_raw_barcode),''),
    nullif(btrim(p_raw_shelf_barcode),''),nullif(btrim(p_raw_branch_barcode),'')
  )
  ON CONFLICT(session_id,client_event_id) DO NOTHING
  RETURNING * INTO v_entry;

  IF v_entry.id IS NULL THEN
    SELECT * INTO v_entry FROM public.count_entries
    WHERE session_id=p_session_id AND client_event_id=p_client_event_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'IDEMPOTENCY_CONFLICT_NOT_VISIBLE'; END IF;
    IF v_entry.member_id IS DISTINCT FROM v_member.id
      OR v_entry.project_id IS DISTINCT FROM v_session.project_id
      OR v_entry.quantity IS DISTINCT FROM p_quantity
      OR (
        v_entry.unit IS DISTINCT FROM v_unit
        AND NOT (p_product_id IS NULL AND v_entry.unit IS NOT DISTINCT FROM v_requested_unit)
      )
      OR v_entry.note IS DISTINCT FROM v_note
      OR v_entry.raw_barcode IS DISTINCT FROM nullif(btrim(p_raw_barcode),'')
      OR v_entry.raw_shelf_barcode IS DISTINCT FROM nullif(btrim(p_raw_shelf_barcode),'')
      OR v_entry.raw_branch_barcode IS DISTINCT FROM nullif(btrim(p_raw_branch_barcode),'') THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
  END IF;

  RETURN v_entry;
END;
$function$


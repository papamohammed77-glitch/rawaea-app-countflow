-- G19C-2A-FIX P2: permit Counter entry in planned/active/paused/review.
-- Keep all existing authorization, location, idempotency, quantity and freshness checks.
CREATE OR REPLACE FUNCTION public.count_record_entry(
  p_session_id uuid,
  p_product_id uuid,
  p_location_id uuid,
  p_quantity numeric,
  p_unit text,
  p_client_event_id uuid,
  p_scan_code text DEFAULT NULL::text,
  p_device_id text DEFAULT NULL::text,
  p_note text DEFAULT NULL::text
)
RETURNS public.count_entries
LANGUAGE plpgsql
SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_member public.count_members;
  v_product public.count_products;
  v_entry public.count_entries;
  v_unit text := coalesce(nullif(trim(p_unit),''),'وحدة');
BEGIN
  SELECT * INTO v_session FROM public.count_sessions WHERE id=p_session_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session.status NOT IN ('planned','active','paused','review') THEN
    IF v_session.status='completed' THEN RAISE EXCEPTION 'SESSION_COMPLETED'; END IF;
    IF v_session.status='cancelled' THEN RAISE EXCEPTION 'SESSION_CANCELLED'; END IF;
    RAISE EXCEPTION 'SESSION_NOT_COUNTABLE';
  END IF;
  SELECT * INTO v_member
  FROM public.count_members
  WHERE project_id=v_session.project_id
    AND user_id=(SELECT auth.uid())
    AND status='active'
    AND counting_private.is_my_countflow_account_active()
    AND counting_private.has_project_permission(project_id,'count.entry.create')
  ORDER BY created_at,id LIMIT 1;
  IF NOT FOUND THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;
  IF p_client_event_id IS NULL THEN RAISE EXCEPTION 'CLIENT_EVENT_ID_REQUIRED'; END IF;

  SELECT * INTO v_entry FROM public.count_entries
  WHERE session_id=p_session_id AND client_event_id=p_client_event_id;
  IF FOUND THEN
    IF v_entry.member_id IS DISTINCT FROM v_member.id
      OR v_entry.product_id IS DISTINCT FROM p_product_id
      OR v_entry.location_id IS DISTINCT FROM p_location_id
      OR v_entry.quantity IS DISTINCT FROM p_quantity
      OR v_entry.unit IS DISTINCT FROM v_unit
      OR v_entry.scan_code IS DISTINCT FROM p_scan_code
      OR v_entry.device_id IS DISTINCT FROM p_device_id
      OR v_entry.note IS DISTINCT FROM p_note THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
    IF nullif(btrim(p_device_id),'') IS NULL THEN RAISE EXCEPTION 'INVALID_DEVICE_ID'; END IF;
    IF NOT counting_private.member_can_read_location_assignment(p_session_id,v_member.id,v_entry.location_id) THEN
      RAISE EXCEPTION 'ASSIGNMENT_REQUIRED_FOR_IDEMPOTENT_REPLAY';
    END IF;
    RETURN v_entry;
  END IF;

  IF p_quantity IS NULL OR p_quantity<0 OR p_quantity>999999999 THEN RAISE EXCEPTION 'INVALID_QUANTITY'; END IF;
  IF p_location_id IS NULL THEN RAISE EXCEPTION 'LOCATION_REQUIRED'; END IF;
  IF nullif(btrim(p_device_id),'') IS NULL THEN RAISE EXCEPTION 'INVALID_DEVICE_ID'; END IF;
  SELECT * INTO v_product FROM public.count_products
  WHERE id=p_product_id AND project_id=v_session.project_id AND is_active;
  IF NOT FOUND THEN RAISE EXCEPTION 'PRODUCT_NOT_ACTIVE_IN_PROJECT'; END IF;
  IF NOT (
    v_product.base_unit=v_unit
    OR EXISTS (
      SELECT 1 FROM jsonb_array_elements(
        CASE WHEN jsonb_typeof(v_product.units)='array' THEN v_product.units ELSE '[]'::jsonb END
      ) AS u(value)
      WHERE coalesce(u.value->>'name',u.value#>>'{}')=v_unit
    )
  ) THEN RAISE EXCEPTION 'UNIT_NOT_ALLOWED_FOR_PRODUCT'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_locations WHERE id=p_location_id AND project_id=v_session.project_id) THEN
    RAISE EXCEPTION 'LOCATION_NOT_IN_PROJECT';
  END IF;
  IF NOT counting_private.member_has_location_assignment(p_session_id,v_member.id,p_location_id) THEN
    RAISE EXCEPTION 'LOCATION_NOT_ASSIGNED';
  END IF;

  INSERT INTO public.count_entries(
    session_id,project_id,product_id,location_id,member_id,client_event_id,
    quantity,unit,scan_code,device_id,note
  )
  VALUES(
    p_session_id,v_session.project_id,p_product_id,p_location_id,v_member.id,p_client_event_id,
    p_quantity,v_unit,p_scan_code,p_device_id,p_note
  )
  ON CONFLICT(session_id,client_event_id) DO NOTHING
  RETURNING * INTO v_entry;
  IF v_entry.id IS NULL THEN
    SELECT * INTO v_entry FROM public.count_entries
    WHERE session_id=p_session_id AND client_event_id=p_client_event_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'IDEMPOTENCY_CONFLICT_NOT_VISIBLE'; END IF;
    IF v_entry.member_id IS DISTINCT FROM v_member.id
      OR v_entry.product_id IS DISTINCT FROM p_product_id
      OR v_entry.location_id IS DISTINCT FROM p_location_id
      OR v_entry.quantity IS DISTINCT FROM p_quantity
      OR v_entry.unit IS DISTINCT FROM v_unit
      OR v_entry.scan_code IS DISTINCT FROM p_scan_code
      OR v_entry.device_id IS DISTINCT FROM p_device_id
      OR v_entry.note IS DISTINCT FROM p_note THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
  END IF;
  RETURN v_entry;
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.can_insert_count_entry(
  p_project_id uuid,
  p_session_id uuid,
  p_product_id uuid,
  p_location_id uuid,
  p_member_id uuid,
  p_client_event_id uuid,
  p_quantity numeric,
  p_unit text,
  p_device_id text,
  p_counted_at timestamp with time zone,
  p_revision integer,
  p_count_round smallint,
  p_entry_kind text,
  p_correction_action text,
  p_correction_target_quantity numeric,
  p_supersedes_id uuid,
  p_recount_task_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND p_entry_kind='count'
    AND p_correction_action IS NULL
    AND p_correction_target_quantity IS NULL
    AND p_quantity IS NOT NULL AND p_quantity>=0 AND p_quantity<=999999999
    AND p_client_event_id IS NOT NULL AND nullif(btrim(p_device_id),'') IS NOT NULL
    AND p_counted_at >= now()-interval '5 minutes'
    AND p_counted_at <= now()+interval '1 minute'
    AND p_revision=1 AND p_count_round=1
    AND p_supersedes_id IS NULL AND p_recount_task_id IS NULL
    AND counting_private.has_project_permission(p_project_id,'count.entry.create')
    AND EXISTS (
      SELECT 1 FROM public.count_sessions s
      WHERE s.id=p_session_id AND s.project_id=p_project_id
        AND s.status IN ('planned','active','paused','review')
    )
    AND EXISTS (
      SELECT 1 FROM public.count_members m
      WHERE m.id=p_member_id AND m.project_id=p_project_id
        AND m.user_id=(SELECT auth.uid()) AND m.status='active'
        AND counting_private.is_my_countflow_account_active()
    )
    AND (
      (p_location_id IS NOT NULL
        AND EXISTS (SELECT 1 FROM public.count_locations l WHERE l.id=p_location_id AND l.project_id=p_project_id)
        AND counting_private.member_has_location_assignment(p_session_id,p_member_id,p_location_id))
      OR
      (p_location_id IS NULL
        AND EXISTS (
          SELECT 1 FROM public.count_assignments a
          WHERE a.project_id=p_project_id AND a.session_id=p_session_id
            AND a.member_id=p_member_id AND a.status IN ('assigned','active')
        ))
    )
    AND (
      p_product_id IS NULL
      OR EXISTS (
        SELECT 1 FROM public.count_products p
        WHERE p.id=p_product_id AND p.project_id=p_project_id AND p.is_active
          AND (
            p.base_unit=p_unit
            OR EXISTS (
              SELECT 1 FROM jsonb_array_elements(
                CASE WHEN jsonb_typeof(p.units)='array' THEN p.units ELSE '[]'::jsonb END
              ) AS u(value)
              WHERE coalesce(u.value->>'name',u.value#>>'{}')=p_unit
            )
          )
      )
    );
$function$;

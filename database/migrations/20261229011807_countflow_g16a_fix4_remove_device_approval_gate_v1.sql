-- G16-A-FIX-4 Phase 4 — remove device approval gate. Account + operation assignment remain authoritative.

-- count_presence and count_touch_presence stay enabled for presence and per-Counter KPIs.

CREATE OR REPLACE FUNCTION counting_private.register_count_device(p_project_id uuid, p_member_id uuid, p_device_id text, p_device_label text, p_platform text, p_app_version text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_device public.count_devices;
BEGIN
 PERFORM 1 FROM public.count_members WHERE id=p_member_id AND project_id=p_project_id
  AND user_id=(SELECT auth.uid()) AND status='active' FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'MEMBER_NOT_ACTIVE'; END IF;
 SELECT * INTO v_device FROM public.count_devices
 WHERE project_id=p_project_id AND device_id=p_device_id FOR UPDATE;
 IF FOUND THEN
  IF v_device.member_id<>p_member_id THEN RAISE EXCEPTION 'DEVICE_OWNED_BY_ANOTHER_MEMBER'; END IF;
  UPDATE public.count_devices SET status='active',
   device_label=coalesce(p_device_label,device_label),
   platform=coalesce(p_platform,platform),app_version=coalesce(p_app_version,app_version),
   revoked_by=NULL,revoked_at=NULL,last_seen_at=now()
  WHERE id=v_device.id;
  RETURN 'active';
 END IF;
 INSERT INTO public.count_devices(project_id,member_id,device_id,device_label,platform,app_version,status,last_seen_at)
 VALUES(p_project_id,p_member_id,p_device_id,p_device_label,p_platform,p_app_version,'active',now());
 RETURN 'active';
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_touch_presence(p_session_id uuid, p_device_id text, p_device_label text DEFAULT NULL::text, p_platform text DEFAULT NULL::text, p_app_version text DEFAULT NULL::text, p_state text DEFAULT 'online'::text, p_location_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_member public.count_members;
  v_device_status text;
BEGIN
  IF nullif(btrim(p_device_id),'') IS NULL OR p_state NOT IN ('online','idle','offline') THEN
    RAISE EXCEPTION 'INVALID_PRESENCE_PAYLOAD';
  END IF;

  SELECT * INTO v_session
  FROM public.count_sessions
  WHERE id=p_session_id;
  IF NOT FOUND OR v_session.status NOT IN ('active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ACTIVE';
  END IF;

  SELECT m.* INTO v_member
  FROM public.count_members m
  WHERE m.project_id=v_session.project_id
    AND m.user_id=(SELECT auth.uid())
    AND m.status='active'
    AND (
      counting_private.has_project_permission(m.project_id,'count.entry.create')
      OR counting_private.has_project_permission(m.project_id,'control.read')

    )
  ORDER BY m.created_at,m.id
  LIMIT 1;
  IF NOT FOUND THEN RAISE EXCEPTION 'MEMBER_NOT_ACTIVE'; END IF;

  IF counting_private.has_project_permission(v_session.project_id,'count.entry.create') THEN
    IF NOT counting_private.is_my_countflow_account_active()
       OR counting_private.is_platform_owner_actor(v_member.user_id) THEN
      RAISE EXCEPTION 'COUNTER_ACCOUNT_NOT_ACTIVE';
    END IF;

    IF NOT EXISTS (
      SELECT 1 FROM public.count_assignments a
      WHERE a.session_id=p_session_id
        AND a.member_id=v_member.id
        AND a.status IN ('assigned','active')
    ) THEN RAISE EXCEPTION 'ASSIGNMENT_REQUIRED'; END IF;

    IF p_location_id IS NOT NULL
       AND NOT counting_private.member_has_location_assignment(
         p_session_id,v_member.id,p_location_id
       ) THEN RAISE EXCEPTION 'LOCATION_NOT_ASSIGNED'; END IF;
  END IF;

  IF p_location_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.count_locations
    WHERE id=p_location_id
      AND project_id=v_session.project_id
  ) THEN RAISE EXCEPTION 'INVALID_PRESENCE_LOCATION'; END IF;

  v_device_status:=counting_private.register_count_device(
    v_session.project_id,v_member.id,p_device_id,p_device_label,p_platform,p_app_version
  );
  IF v_device_status IS DISTINCT FROM 'active' THEN
    RAISE EXCEPTION 'DEVICE_REGISTRATION_FAILED';
  END IF;

  INSERT INTO public.count_presence(
    project_id,session_id,member_id,device_id,presence_state,current_location_id,started_at,last_seen_at
  )
  VALUES(v_session.project_id,p_session_id,v_member.id,p_device_id,p_state,p_location_id,now(),now())
  ON CONFLICT(session_id,member_id,device_id)
  DO UPDATE SET
    presence_state=EXCLUDED.presence_state,
    current_location_id=EXCLUDED.current_location_id,
    last_seen_at=now();

  RETURN jsonb_build_object(
    'ok',true,'member_id',v_member.id,'session_id',p_session_id,
    'session_status',v_session.status,'lifecycle_version',v_session.sync_barrier_version,
    'queue_barrier_action',v_session.queue_barrier_action,'last_seen_at',now()
  );
END;
$function$;

DROP FUNCTION public.count_supervisor_set_device_status(uuid,uuid,text);

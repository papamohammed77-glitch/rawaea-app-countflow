-- Allow the assigned supervisor to add a counter in the same operation.
-- The existing rotate/remove/replace RPCs already use this authorization model.
-- No table, column, index, trigger, or RLS policy changes.

CREATE OR REPLACE FUNCTION public.count_assign_member_to_session(p_session_id uuid, p_member_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_member_status text;
  v_member_user_id uuid;
  v_existing_id uuid;
  v_existing_status text;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501'; END IF;
  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
  IF v_project_id IS NULL THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE'; END IF;
  IF NOT (
    counting_private.is_platform_owner()
    OR counting_private.is_assigned_session_supervisor(p_session_id)
    OR (
      NOT counting_private.has_project_permission(v_project_id,'app.supervisor.access')
      AND counting_private.has_project_permission(v_project_id,'team.manage')
      AND counting_private.has_project_permission(v_project_id,'operation.manage')
    )
  ) THEN
    RAISE EXCEPTION 'TEAM_AND_OPERATION_MANAGE_PERMISSION_REQUIRED' USING ERRCODE='42501';
  END IF;

  SELECT m.status,m.user_id INTO v_member_status,v_member_user_id
  FROM public.count_members m
  WHERE m.id=p_member_id AND m.project_id=v_project_id FOR UPDATE;
  IF v_member_status IS DISTINCT FROM 'active' OR v_member_user_id IS NULL
     OR NOT counting_private.is_countflow_account_active(v_member_user_id)
     OR counting_private.is_platform_owner_actor(v_member_user_id)
     OR NOT EXISTS (
       SELECT 1 FROM public.count_members m
       JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project' AND r.role_key='counter'
       JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
       JOIN public.count_role_permissions counter_app ON counter_app.role_id=r.id AND counter_app.permission_code='app.counter.access'
       WHERE m.id=p_member_id AND m.project_id=v_project_id AND m.status='active'
     ) THEN RAISE EXCEPTION 'SESSION_MEMBER_NOT_COUNT_CAPABLE'; END IF;

  PERFORM 1 FROM auth.users u WHERE u.id=v_member_user_id FOR UPDATE;
  IF EXISTS (
    SELECT 1 FROM public.count_assignments a
    JOIN public.count_sessions s ON s.id=a.session_id
    JOIN public.count_members m ON m.id=a.member_id
    WHERE m.user_id=v_member_user_id AND s.id<>p_session_id
      AND s.status IN ('planned','active','paused','review')
      AND a.status IN ('assigned','active')
  ) OR EXISTS (
    SELECT 1 FROM public.count_sessions s
    JOIN public.count_members sm ON sm.id=s.supervisor_member_id
    WHERE sm.user_id=v_member_user_id AND s.id<>p_session_id
      AND s.status IN ('planned','active','paused','review')
  ) OR EXISTS (
      SELECT 1 FROM public.count_recount_tasks rt
      JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id
      JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
      WHERE recount_member.user_id=v_member_user_id AND rt.session_id<>p_session_id
        AND recount_session.status IN ('planned','active','paused','review')
        AND rt.status IN ('assigned','in_progress','escalated')
    ) THEN RAISE EXCEPTION 'SESSION_MEMBER_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION'; END IF;
  IF EXISTS (
    SELECT 1 FROM public.count_sessions s
    JOIN public.count_members sm ON sm.id=s.supervisor_member_id
    WHERE s.id=p_session_id AND sm.user_id=v_member_user_id
  ) THEN RAISE EXCEPTION 'SESSION_MEMBER_IS_ALREADY_SUPERVISOR'; END IF;
  IF EXISTS (
    SELECT 1 FROM public.count_session_team_members stm
    JOIN public.count_session_teams st ON st.id=stm.session_team_id
    WHERE st.session_id=p_session_id AND st.project_id=v_project_id AND st.status='active'
      AND stm.member_id=p_member_id AND stm.status IN ('assigned','active','paused')
  ) THEN RAISE EXCEPTION 'SESSION_MEMBER_ALREADY_ASSIGNED_VIA_TEAM'; END IF;

  SELECT a.id,a.status INTO v_existing_id,v_existing_status
  FROM public.count_assignments a
  WHERE a.session_id=p_session_id AND a.member_id=p_member_id AND a.location_id IS NULL FOR UPDATE;
  IF v_existing_id IS NOT NULL THEN
    IF v_existing_status IN ('assigned','active') THEN
      RETURN jsonb_build_object('assignment_id',v_existing_id,'status',v_existing_status,'already_assigned',true);
    END IF;
    IF v_existing_status='done' THEN RAISE EXCEPTION 'SESSION_MEMBER_ASSIGNMENT_ALREADY_COMPLETED'; END IF;
    IF EXISTS (SELECT 1 FROM public.count_session_team_members stm
      WHERE stm.assignment_id=v_existing_id AND stm.assignment_origin='team_created') THEN
      RAISE EXCEPTION 'TEAM_OWNED_ASSIGNMENT_MUST_BE_REASSIGNED_THROUGH_TEAM';
    END IF;
    UPDATE public.count_assignments SET status='assigned' WHERE id=v_existing_id;
    UPDATE public.count_session_team_members SET status='assigned',removed_at=NULL
    WHERE assignment_id=v_existing_id AND status IN ('paused','removed');
    RETURN jsonb_build_object('assignment_id',v_existing_id,'status','assigned','reactivated',true,'operation_member_status','assigned');
  END IF;
  INSERT INTO public.count_assignments(session_id,member_id,location_id,status)
  VALUES(p_session_id,p_member_id,NULL,'assigned') RETURNING id INTO v_existing_id;
  RETURN jsonb_build_object('assignment_id',v_existing_id,'status','assigned','already_assigned',false);
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_ensure_membership_and_assign_member(p_session_id uuid, p_user_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_account_status text;
  v_default_role_id uuid;
  v_display_name text;
  v_email text;
  v_role_id uuid;
  v_role_key text;
  v_role_scope text;
  v_role_client_id uuid;
  v_role_active boolean;
  v_member_id uuid;
  v_member_status text;
  v_created boolean := false;
  v_result jsonb;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501'; END IF;
  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN RAISE EXCEPTION 'SESSION_NOT_OPEN'; END IF;
  IF NOT (
    counting_private.is_platform_owner()
    OR counting_private.is_assigned_session_supervisor(p_session_id)
    OR (
      NOT counting_private.has_project_permission(v_project_id,'app.supervisor.access')
      AND counting_private.has_project_permission(v_project_id,'team.manage')
      AND counting_private.has_project_permission(v_project_id,'operation.manage')
    )
  ) THEN
    RAISE EXCEPTION 'TEAM_AND_OPERATION_MANAGE_PERMISSION_REQUIRED' USING ERRCODE='42501';
  END IF;

  SELECT ua.status,ua.default_role_id,ua.display_name,u.email
    INTO v_account_status,v_default_role_id,v_display_name,v_email
  FROM public.count_user_accounts ua
  JOIN auth.users u ON u.id=ua.user_id
  WHERE ua.user_id=p_user_id
  FOR UPDATE OF ua;
  IF NOT FOUND OR v_account_status IS DISTINCT FROM 'active' THEN RAISE EXCEPTION 'TARGET_ACCOUNT_NOT_ACTIVE'; END IF;
  IF counting_private.is_platform_owner_actor(p_user_id) THEN RAISE EXCEPTION 'PLATFORM_OWNER_CANNOT_BE_ASSIGNED'; END IF;
  PERFORM 1 FROM auth.users u WHERE u.id=p_user_id FOR UPDATE;

  SELECT m.id,m.status,m.role_id,r.role_key,r.scope,r.client_id,r.is_active
    INTO v_member_id,v_member_status,v_role_id,v_role_key,v_role_scope,v_role_client_id,v_role_active
  FROM public.count_members m
  LEFT JOIN public.count_roles r ON r.id=m.role_id
  WHERE m.project_id=v_project_id AND m.user_id=p_user_id
  FOR UPDATE OF m;

  IF v_member_id IS NOT NULL THEN
    IF v_member_status IS DISTINCT FROM 'active' THEN RAISE EXCEPTION 'TARGET_PROJECT_MEMBERSHIP_NOT_ACTIVE'; END IF;
    IF v_role_key IS DISTINCT FROM 'counter' OR v_role_scope IS DISTINCT FROM 'project'
       OR v_role_active IS DISTINCT FROM true
       OR (v_role_client_id IS NOT NULL AND v_role_client_id IS DISTINCT FROM (SELECT p.client_id FROM public.count_projects p WHERE p.id=v_project_id))
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='app.counter.access')
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='count.entry.create')
    THEN RAISE EXCEPTION 'TARGET_MEMBERSHIP_NOT_COUNTER_ELIGIBLE'; END IF;
  ELSE
    SELECT r.id,r.role_key,r.scope,r.client_id,r.is_active
      INTO v_role_id,v_role_key,v_role_scope,v_role_client_id,v_role_active
    FROM public.count_roles r WHERE r.id=v_default_role_id;
    IF NOT FOUND OR v_role_key IS DISTINCT FROM 'counter' OR v_role_scope IS DISTINCT FROM 'project'
       OR v_role_active IS DISTINCT FROM true OR v_role_client_id IS NOT NULL
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='app.counter.access')
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='count.entry.create')
    THEN RAISE EXCEPTION 'TARGET_DEFAULT_ROLE_NOT_COUNTER_ELIGIBLE'; END IF;

    INSERT INTO public.count_members(project_id,user_id,display_name,username,role,role_id,status)
    VALUES(v_project_id,p_user_id,COALESCE(NULLIF(v_display_name,''),v_email,'مسؤول الجرد'),
      COALESCE(lower(v_email::text),p_user_id::text),'counter',v_role_id,'active')
    RETURNING id INTO v_member_id;
    v_created := true;
  END IF;

  v_result := public.count_assign_member_to_session(p_session_id,v_member_id);
  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(v_project_id,CASE WHEN counting_private.is_platform_owner() THEN NULL ELSE (SELECT auth.uid()) END,
    'operation.counter.assigned','session',p_session_id,
    jsonb_build_object('user_id',p_user_id,'member_id',v_member_id,'membership_created',v_created));
  RETURN COALESCE(v_result,'{}'::jsonb)||jsonb_build_object('user_id',p_user_id,'member_id',v_member_id,'membership_created',v_created);
END;
$function$;

REVOKE ALL ON FUNCTION public.count_assign_member_to_session(uuid,uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.count_ensure_membership_and_assign_member(uuid,uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_assign_member_to_session(uuid,uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.count_ensure_membership_and_assign_member(uuid,uuid) TO authenticated, service_role;

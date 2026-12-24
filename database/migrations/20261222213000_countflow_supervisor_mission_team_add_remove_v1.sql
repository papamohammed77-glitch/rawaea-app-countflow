-- G3-FIX per-mission Supervisor team RPCs.
-- Public API functions are SECURITY INVOKER; private definer implementations re-check auth.uid() and the exact assigned session.
-- Existing count_members and count_assignments audit triggers preserve before/after changes.

CREATE OR REPLACE FUNCTION counting_private.count_mission_team_add_impl(p_session_id uuid, p_user_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_operation_root uuid;
  v_display_name text;
  v_counter_role_id uuid;
  v_member_id uuid;
  v_member_status text;
  v_member_role_id uuid;
  v_username text;
  v_assignment_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT s.project_id,s.status,coalesce(s.site_location_id,s.branch_location_id)
    INTO v_project_id,v_session_status,v_operation_root
  FROM public.count_sessions s
  WHERE s.id=p_session_id
  FOR UPDATE;

  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;
  IF NOT counting_private.is_assigned_session_supervisor(p_session_id) THEN
    RAISE EXCEPTION 'SUPERVISOR_MISSION_ASSIGNMENT_REQUIRED';
  END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;
  IF v_operation_root IS NULL THEN
    RAISE EXCEPTION 'SESSION_OPERATION_ROOT_REQUIRED';
  END IF;

  SELECT ua.display_name,r.id
    INTO v_display_name,v_counter_role_id
  FROM public.count_user_accounts ua
  JOIN public.count_roles r
    ON r.id=ua.default_role_id
   AND r.role_key='counter'
   AND r.scope='project'
   AND r.client_id IS NULL
   AND r.is_system IS TRUE
   AND r.is_active IS TRUE
  JOIN public.count_role_permissions rp
    ON rp.role_id=r.id
   AND rp.permission_code='count.entry.create'
  WHERE ua.user_id=p_user_id
    AND ua.status='active'
    AND counting_private.is_countflow_account_active(ua.user_id)
    AND NOT counting_private.is_platform_owner_actor(ua.user_id)
  FOR UPDATE OF ua;

  IF v_counter_role_id IS NULL THEN
    RAISE EXCEPTION 'ACTIVE_PLATFORM_COUNTER_ACCOUNT_REQUIRED';
  END IF;

  SELECT m.id,m.status,m.role_id,m.username
    INTO v_member_id,v_member_status,v_member_role_id,v_username
  FROM public.count_members m
  WHERE m.project_id=v_project_id
    AND m.user_id=p_user_id
  FOR UPDATE;

  IF v_member_id IS NOT NULL THEN
    IF v_member_status<>'active' THEN
      RAISE EXCEPTION 'TARGET_PROJECT_COUNTER_MEMBERSHIP_NOT_ACTIVE';
    END IF;
    IF v_member_role_id IS DISTINCT FROM v_counter_role_id THEN
      RAISE EXCEPTION 'TARGET_PROJECT_MEMBERSHIP_IS_NOT_SYSTEM_COUNTER';
    END IF;
  ELSE
    v_username:='counter_'||replace(p_user_id::text,'-','');
    INSERT INTO public.count_members(
      project_id,user_id,display_name,username,role,role_id,status
    )
    VALUES(
      v_project_id,p_user_id,v_display_name,v_username,'counter',v_counter_role_id,'active'
    )
    RETURNING id INTO v_member_id;
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.count_assignments a
    WHERE a.session_id=p_session_id
      AND a.project_id=v_project_id
      AND a.member_id=v_member_id
  ) THEN
    RAISE EXCEPTION 'COUNTER_ALREADY_HAS_ASSIGNMENT_IN_THIS_MISSION';
  END IF;

  INSERT INTO public.count_assignments(
    project_id,session_id,member_id,location_id,status,assigned_at
  )
  VALUES(
    v_project_id,p_session_id,v_member_id,NULL,'assigned',now()
  )
  RETURNING id INTO v_assignment_id;

  RETURN jsonb_build_object(
    'session_id',p_session_id,
    'project_id',v_project_id,
    'member_id',v_member_id,
    'user_id',p_user_id,
    'assignment_id',v_assignment_id,
    'display_name',v_display_name,
    'status','assigned',
    'project_membership_created',v_member_status IS NULL,
    'audit_triggers_preserve_history',true
  );
END;
$function$


CREATE OR REPLACE FUNCTION counting_private.count_mission_team_candidates_impl(p_session_id uuid)
 RETURNS TABLE(user_id uuid, display_name text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT s.project_id,s.status
    INTO v_project_id,v_session_status
  FROM public.count_sessions s
  WHERE s.id=p_session_id;

  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;
  IF NOT counting_private.is_assigned_session_supervisor(p_session_id) THEN
    RAISE EXCEPTION 'SUPERVISOR_MISSION_ASSIGNMENT_REQUIRED';
  END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;

  RETURN QUERY
  SELECT ua.user_id,ua.display_name
  FROM public.count_user_accounts ua
  JOIN public.count_roles r
    ON r.id=ua.default_role_id
   AND r.role_key='counter'
   AND r.scope='project'
   AND r.client_id IS NULL
   AND r.is_system IS TRUE
   AND r.is_active IS TRUE
  JOIN public.count_role_permissions rp
    ON rp.role_id=r.id
   AND rp.permission_code='count.entry.create'
  LEFT JOIN public.count_members target_member
    ON target_member.user_id=ua.user_id
   AND target_member.project_id=v_project_id
  WHERE ua.status='active'
    AND counting_private.is_countflow_account_active(ua.user_id)
    AND NOT counting_private.is_platform_owner_actor(ua.user_id)
    AND (
      target_member.id IS NULL
      OR (
        target_member.status='active'
        AND target_member.role_id=r.id
      )
    )
    AND NOT EXISTS (
      SELECT 1
      FROM public.count_assignments a
      JOIN public.count_members assigned_member
        ON assigned_member.id=a.member_id
       AND assigned_member.project_id=a.project_id
      WHERE a.session_id=p_session_id
        AND a.project_id=v_project_id
        AND assigned_member.user_id=ua.user_id
    )
  ORDER BY ua.display_name,ua.user_id;
END;
$function$


CREATE OR REPLACE FUNCTION counting_private.count_mission_team_remove_impl(p_session_id uuid, p_member_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_member_role text;
  v_removed_count integer;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT s.project_id,s.status
    INTO v_project_id,v_session_status
  FROM public.count_sessions s
  WHERE s.id=p_session_id
  FOR UPDATE;

  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;
  IF NOT counting_private.is_assigned_session_supervisor(p_session_id) THEN
    RAISE EXCEPTION 'SUPERVISOR_MISSION_ASSIGNMENT_REQUIRED';
  END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;

  SELECT r.role_key
    INTO v_member_role
  FROM public.count_members m
  JOIN public.count_roles r ON r.id=m.role_id
  WHERE m.id=p_member_id
    AND m.project_id=v_project_id
  FOR UPDATE OF m;

  IF v_member_role IS DISTINCT FROM 'counter' THEN
    RAISE EXCEPTION 'MISSION_MEMBER_NOT_A_COUNTER';
  END IF;

  UPDATE public.count_session_team_members stm
  SET status='removed',removed_at=now()
  FROM public.count_assignments a
  WHERE a.id=stm.assignment_id
    AND a.session_id=p_session_id
    AND a.project_id=v_project_id
    AND a.member_id=p_member_id
    AND stm.status IN ('assigned','active','paused');

  DELETE FROM public.count_assignments a
  WHERE a.session_id=p_session_id
    AND a.project_id=v_project_id
    AND a.member_id=p_member_id;
  GET DIAGNOSTICS v_removed_count=ROW_COUNT;

  IF v_removed_count=0 THEN
    RAISE EXCEPTION 'MISSION_MEMBER_ASSIGNMENT_NOT_FOUND';
  END IF;

  RETURN jsonb_build_object(
    'session_id',p_session_id,
    'project_id',v_project_id,
    'member_id',p_member_id,
    'removed_assignments',v_removed_count,
    'member_project_membership_preserved',true,
    'count_entries_preserved',true,
    'audit_log_written_by_existing_triggers',true
  );
END;
$function$


CREATE OR REPLACE FUNCTION public.count_mission_team_add(p_session_id uuid, p_user_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$
  SELECT counting_private.count_mission_team_add_impl(p_session_id,p_user_id);
$function$


CREATE OR REPLACE FUNCTION public.count_mission_team_candidates(p_session_id uuid)
 RETURNS TABLE(user_id uuid, display_name text)
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  SELECT * FROM counting_private.count_mission_team_candidates_impl(p_session_id);
$function$


CREATE OR REPLACE FUNCTION public.count_mission_team_remove(p_session_id uuid, p_member_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$
  SELECT counting_private.count_mission_team_remove_impl(p_session_id,p_member_id);
$function$


ALTER FUNCTION public.count_mission_team_candidates(uuid) SECURITY INVOKER;
ALTER FUNCTION public.count_mission_team_add(uuid,uuid) SECURITY INVOKER;
ALTER FUNCTION public.count_mission_team_remove(uuid,uuid) SECURITY INVOKER;
REVOKE ALL ON FUNCTION counting_private.count_mission_team_candidates_impl(uuid) FROM PUBLIC,anon,service_role;
REVOKE ALL ON FUNCTION counting_private.count_mission_team_add_impl(uuid,uuid) FROM PUBLIC,anon,service_role;
REVOKE ALL ON FUNCTION counting_private.count_mission_team_remove_impl(uuid,uuid) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION counting_private.count_mission_team_candidates_impl(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION counting_private.count_mission_team_add_impl(uuid,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION counting_private.count_mission_team_remove_impl(uuid,uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.count_mission_team_candidates(uuid) FROM PUBLIC,anon,service_role;
REVOKE ALL ON FUNCTION public.count_mission_team_add(uuid,uuid) FROM PUBLIC,anon,service_role;
REVOKE ALL ON FUNCTION public.count_mission_team_remove(uuid,uuid) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.count_mission_team_candidates(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.count_mission_team_add(uuid,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.count_mission_team_remove(uuid,uuid) TO authenticated;

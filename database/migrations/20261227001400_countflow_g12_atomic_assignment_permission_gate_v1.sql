-- G12 security hardening: authorize the caller before inspecting target-account
-- status, role, or assignment state in SECURITY DEFINER wrapper RPCs.
-- No table, column, index, trigger, or RLS policy changes.

CREATE OR REPLACE FUNCTION public.count_ensure_membership_and_set_supervisor(p_session_id uuid, p_user_id uuid)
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
  v_actor_is_owner boolean;
  v_actor_is_admin boolean;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501'; END IF;
  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN RAISE EXCEPTION 'SESSION_NOT_OPEN'; END IF;

  v_actor_is_owner := counting_private.is_platform_owner();
  v_actor_is_admin :=
    NOT counting_private.has_project_permission(v_project_id,'app.supervisor.access')
    AND counting_private.has_project_permission(v_project_id,'app.admin.access')
    AND counting_private.has_project_permission(v_project_id,'team.manage')
    AND counting_private.has_project_permission(v_project_id,'operation.manage');
  IF NOT v_actor_is_owner AND NOT v_actor_is_admin THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_OR_OPERATION_ADMIN_REQUIRED' USING ERRCODE='42501';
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
    IF v_role_key IS DISTINCT FROM 'supervisor' OR v_role_scope IS DISTINCT FROM 'project'
       OR v_role_active IS DISTINCT FROM true
       OR (v_role_client_id IS NOT NULL AND v_role_client_id IS DISTINCT FROM (SELECT p.client_id FROM public.count_projects p WHERE p.id=v_project_id))
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='app.supervisor.access')
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='team.manage')
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='operation.read')
    THEN RAISE EXCEPTION 'TARGET_MEMBERSHIP_NOT_SUPERVISOR_ELIGIBLE'; END IF;
  ELSE
    SELECT r.id,r.role_key,r.scope,r.client_id,r.is_active
      INTO v_role_id,v_role_key,v_role_scope,v_role_client_id,v_role_active
    FROM public.count_roles r WHERE r.id=v_default_role_id;
    IF NOT FOUND OR v_role_key IS DISTINCT FROM 'supervisor' OR v_role_scope IS DISTINCT FROM 'project'
       OR v_role_active IS DISTINCT FROM true OR v_role_client_id IS NOT NULL
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='app.supervisor.access')
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='team.manage')
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='operation.read')
    THEN RAISE EXCEPTION 'TARGET_DEFAULT_ROLE_NOT_SUPERVISOR_ELIGIBLE'; END IF;

    INSERT INTO public.count_members(project_id,user_id,display_name,username,role,role_id,status)
    VALUES(v_project_id,p_user_id,COALESCE(NULLIF(v_display_name,''),v_email,'مشرف الجرد'),
      COALESCE(lower(v_email::text),p_user_id::text),'supervisor',v_role_id,'active')
    RETURNING id INTO v_member_id;
    v_created := true;
  END IF;

  v_result := public.count_set_session_supervisor(p_session_id,v_member_id);
  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(v_project_id,CASE WHEN counting_private.is_platform_owner() THEN NULL ELSE (SELECT auth.uid()) END,
    'operation.supervisor.assigned','session',p_session_id,
    jsonb_build_object('user_id',p_user_id,'member_id',v_member_id,'membership_created',v_created));
  RETURN COALESCE(v_result,'{}'::jsonb)||jsonb_build_object('user_id',p_user_id,'member_id',v_member_id,'membership_created',v_created);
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
  IF NOT counting_private.has_project_permission(v_project_id,'team.manage')
     OR NOT counting_private.has_project_permission(v_project_id,'operation.manage') THEN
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

CREATE OR REPLACE FUNCTION public.count_ensure_membership_and_replace_counter(
  p_session_id uuid, p_outgoing_member_id uuid, p_user_id uuid, p_location_ids uuid[] DEFAULT NULL::uuid[]
)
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
  v_location_id uuid;
  v_result jsonb;
  v_results jsonb := '[]'::jsonb;
  v_outgoing_user_id uuid;
  v_replacement_count integer := 0;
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
  ) THEN RAISE EXCEPTION 'TEAM_AND_OPERATION_MANAGE_PERMISSION_REQUIRED' USING ERRCODE='42501'; END IF;

  SELECT m.user_id INTO v_outgoing_user_id
  FROM public.count_members m
  WHERE m.id=p_outgoing_member_id AND m.project_id=v_project_id
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'OUTGOING_ASSIGNMENT_NOT_FOUND'; END IF;

  SELECT ua.status,ua.default_role_id,ua.display_name,u.email
    INTO v_account_status,v_default_role_id,v_display_name,v_email
  FROM public.count_user_accounts ua
  JOIN auth.users u ON u.id=ua.user_id
  WHERE ua.user_id=p_user_id
  FOR UPDATE OF ua;
  IF NOT FOUND OR v_account_status IS DISTINCT FROM 'active' THEN RAISE EXCEPTION 'TARGET_ACCOUNT_NOT_ACTIVE'; END IF;
  IF p_user_id=v_outgoing_user_id OR counting_private.is_platform_owner_actor(p_user_id) THEN RAISE EXCEPTION 'INVALID_REPLACEMENT_USER'; END IF;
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

  FOR v_location_id IN
    SELECT DISTINCT a.location_id FROM public.count_assignments a
    WHERE a.session_id=p_session_id AND a.project_id=v_project_id
      AND a.member_id=p_outgoing_member_id AND a.status IN ('assigned','active')
    ORDER BY a.location_id NULLS FIRST
  LOOP
    v_result := public.count_rotate_session_member(p_session_id,p_outgoing_member_id,v_location_id,'replace',v_member_id);
    v_results := v_results || jsonb_build_array(v_result);
    v_replacement_count := v_replacement_count + 1;
  END LOOP;
  IF v_replacement_count=0 THEN RAISE EXCEPTION 'ACTIVE_ASSIGNMENT_NOT_FOUND'; END IF;

  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(v_project_id,CASE WHEN counting_private.is_platform_owner() THEN NULL ELSE (SELECT auth.uid()) END,
    'operation.counter.replaced','session',p_session_id,
    jsonb_build_object('outgoing_member_id',p_outgoing_member_id,'incoming_user_id',p_user_id,
      'incoming_member_id',v_member_id,'membership_created',v_created,'location_ids',
      (SELECT COALESCE(jsonb_agg(x.location_id ORDER BY x.location_id NULLS FIRST),'[]'::jsonb)
       FROM (SELECT DISTINCT a.location_id FROM public.count_assignments a
         WHERE a.session_id=p_session_id AND a.project_id=v_project_id
           AND a.member_id=v_member_id AND a.status IN ('assigned','active')) x),
      'replacement_count',v_replacement_count));
  RETURN jsonb_build_object('ok',true,'user_id',p_user_id,'member_id',v_member_id,
    'membership_created',v_created,'replacement_count',v_replacement_count,'replacements',v_results);
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_remove_member_from_session(p_session_id uuid, p_member_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_user_id uuid;
  v_location_id uuid;
  v_result jsonb;
  v_removed_locations jsonb := '[]'::jsonb;
  v_removed_count integer := 0;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501'; END IF;
  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE'; END IF;
  IF NOT (
    counting_private.is_platform_owner()
    OR counting_private.is_assigned_session_supervisor(p_session_id)
    OR (
      NOT counting_private.has_project_permission(v_project_id,'app.supervisor.access')
      AND counting_private.has_project_permission(v_project_id,'team.manage')
      AND counting_private.has_project_permission(v_project_id,'operation.manage')
    )
  ) THEN RAISE EXCEPTION 'TEAM_AND_OPERATION_MANAGE_PERMISSION_REQUIRED' USING ERRCODE='42501'; END IF;

  SELECT m.user_id INTO v_user_id FROM public.count_members m
  WHERE m.id=p_member_id AND m.project_id=v_project_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'OUTGOING_MEMBER_NOT_FOUND_IN_PROJECT'; END IF;

  FOR v_location_id IN
    SELECT DISTINCT a.location_id FROM public.count_assignments a
    WHERE a.session_id=p_session_id AND a.project_id=v_project_id
      AND a.member_id=p_member_id AND a.status IN ('assigned','active')
    ORDER BY a.location_id NULLS FIRST
  LOOP
    v_result := public.count_rotate_session_member(p_session_id,p_member_id,v_location_id,'remove',NULL);
    v_removed_locations := v_removed_locations || jsonb_build_array(jsonb_build_object('location_id',v_location_id,'result',v_result));
    v_removed_count := v_removed_count + 1;
  END LOOP;
  IF v_removed_count=0 THEN RAISE EXCEPTION 'SESSION_MEMBER_ASSIGNMENT_NOT_FOUND'; END IF;

  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(v_project_id,CASE WHEN counting_private.is_platform_owner() THEN NULL ELSE (SELECT auth.uid()) END,
    'operation.counter.removed','session',p_session_id,
    jsonb_build_object('member_id',p_member_id,'user_id',v_user_id,'removed_assignment_count',v_removed_count,
      'locations',v_removed_locations,'assignment_status_after_remove','paused','team_member_status_after_remove','removed'));
  RETURN jsonb_build_object('session_id',p_session_id,'member_id',p_member_id,'user_id',v_user_id,'removed',true,
    'removed_assignment_count',v_removed_count,'locations',v_removed_locations,
    'assignment_status_after_remove','paused','team_member_status_after_remove','removed');
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_remove_session_supervisor(p_session_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_previous_member_id uuid;
  v_previous_user_id uuid;
  v_result jsonb;
  v_actor_is_owner boolean;
  v_actor_is_admin boolean;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501'; END IF;
  SELECT s.project_id,s.supervisor_member_id INTO v_project_id,v_previous_member_id
  FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;

  v_actor_is_owner := counting_private.is_platform_owner();
  v_actor_is_admin :=
    NOT counting_private.has_project_permission(v_project_id,'app.supervisor.access')
    AND counting_private.has_project_permission(v_project_id,'app.admin.access')
    AND counting_private.has_project_permission(v_project_id,'team.manage')
    AND counting_private.has_project_permission(v_project_id,'operation.manage');
  IF NOT v_actor_is_owner AND NOT v_actor_is_admin THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_OR_OPERATION_ADMIN_REQUIRED' USING ERRCODE='42501';
  END IF;

  IF v_previous_member_id IS NULL THEN
    RETURN jsonb_build_object('session_id',p_session_id,'removed',false,'already_unassigned',true);
  END IF;
  SELECT m.user_id INTO v_previous_user_id FROM public.count_members m
  WHERE m.id=v_previous_member_id AND m.project_id=v_project_id;
  v_result := public.count_set_session_supervisor(p_session_id,NULL);

  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(v_project_id,CASE WHEN counting_private.is_platform_owner() THEN NULL ELSE (SELECT auth.uid()) END,
    'operation.supervisor.removed','session',p_session_id,
    jsonb_build_object('previous_supervisor_member_id',v_previous_member_id,
      'previous_supervisor_user_id',v_previous_user_id,'supervisor_member_id',NULL,'removed',true));
  RETURN COALESCE(v_result,'{}'::jsonb)||jsonb_build_object('removed',true,
    'previous_supervisor_member_id',v_previous_member_id,'previous_supervisor_user_id',v_previous_user_id);
END;
$function$;

REVOKE ALL ON FUNCTION public.count_ensure_membership_and_set_supervisor(uuid,uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.count_ensure_membership_and_assign_member(uuid,uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.count_ensure_membership_and_replace_counter(uuid,uuid,uuid,uuid[]) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.count_remove_member_from_session(uuid,uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.count_remove_session_supervisor(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_ensure_membership_and_set_supervisor(uuid,uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.count_ensure_membership_and_assign_member(uuid,uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.count_ensure_membership_and_replace_counter(uuid,uuid,uuid,uuid[]) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.count_remove_member_from_session(uuid,uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.count_remove_session_supervisor(uuid) TO authenticated, service_role;

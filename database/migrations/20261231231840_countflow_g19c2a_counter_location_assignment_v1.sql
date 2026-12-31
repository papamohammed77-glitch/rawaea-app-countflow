CREATE OR REPLACE FUNCTION counting_private.assign_counter_location_impl(p_session_id uuid, p_user_id uuid, p_location_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_project_client_id uuid;
  v_session_status text;
  v_operation_root uuid;
  v_location_type text;
  v_account_status text;
  v_member_id uuid;
  v_member_status text;
  v_member_role_id uuid;
  v_role_key text;
  v_role_scope text;
  v_role_client_id uuid;
  v_role_active boolean;
  v_open_assignment_count integer;
  v_done_assignment_count integer;
  v_assignment_id uuid;
  v_assignment_status text;
  v_previous_location_id uuid;
  v_result jsonb;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501';
  END IF;
  IF p_session_id IS NULL OR p_user_id IS NULL OR p_location_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_MEMBER_AND_LOCATION_REQUIRED';
  END IF;

  SELECT s.project_id,s.status,coalesce(s.site_location_id,s.branch_location_id)
    INTO v_project_id,v_session_status,v_operation_root
  FROM public.count_sessions s
  WHERE s.id=p_session_id
  FOR UPDATE;

  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;
  IF v_operation_root IS NULL THEN
    RAISE EXCEPTION 'SESSION_OPERATION_ROOT_REQUIRED';
  END IF;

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

  SELECT p.client_id INTO v_project_client_id
  FROM public.count_projects p
  WHERE p.id=v_project_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'PROJECT_NOT_FOUND';
  END IF;

  SELECT l.location_type INTO v_location_type
  FROM public.count_locations l
  WHERE l.id=p_location_id
    AND l.project_id=v_project_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'ASSIGNMENT_LOCATION_NOT_FOUND_IN_PROJECT';
  END IF;
  IF v_location_type NOT IN ('store','warehouse') THEN
    RAISE EXCEPTION 'COUNTER_ASSIGNMENT_REQUIRES_STORE_OR_WAREHOUSE';
  END IF;
  IF NOT counting_private.session_location_in_scope(p_session_id,p_location_id) THEN
    RAISE EXCEPTION 'COUNT_ASSIGNMENT_LOCATION_OUTSIDE_OPERATION_SCOPE';
  END IF;

  SELECT ua.status INTO v_account_status
  FROM public.count_user_accounts ua
  WHERE ua.user_id=p_user_id
  FOR UPDATE;
  IF v_account_status IS DISTINCT FROM 'active'
     OR NOT counting_private.is_countflow_account_active(p_user_id) THEN
    RAISE EXCEPTION 'TARGET_ACCOUNT_NOT_ACTIVE';
  END IF;
  IF counting_private.is_platform_owner_actor(p_user_id) THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_CANNOT_BE_ASSIGNED';
  END IF;
  PERFORM 1 FROM auth.users u WHERE u.id=p_user_id FOR UPDATE;

  SELECT m.id,m.status,m.role_id,r.role_key,r.scope,r.client_id,r.is_active
    INTO v_member_id,v_member_status,v_member_role_id,v_role_key,v_role_scope,
         v_role_client_id,v_role_active
  FROM public.count_members m
  LEFT JOIN public.count_roles r ON r.id=m.role_id
  WHERE m.project_id=v_project_id
    AND m.user_id=p_user_id
  FOR UPDATE OF m;

  IF v_member_id IS NOT NULL THEN
    IF v_member_status NOT IN ('active','paused') THEN
      RAISE EXCEPTION 'TARGET_PROJECT_MEMBERSHIP_NOT_ACTIVE';
    END IF;
    IF v_role_key IS DISTINCT FROM 'counter'
       OR v_role_scope IS DISTINCT FROM 'project'
       OR v_role_active IS DISTINCT FROM true
       OR (v_role_client_id IS NOT NULL AND v_role_client_id IS DISTINCT FROM v_project_client_id)
       OR NOT EXISTS (
         SELECT 1 FROM public.count_role_permissions rp
         WHERE rp.role_id=v_member_role_id
           AND rp.permission_code='app.counter.access'
       )
       OR NOT EXISTS (
         SELECT 1 FROM public.count_role_permissions rp
         WHERE rp.role_id=v_member_role_id
           AND rp.permission_code='count.entry.create'
       ) THEN
      RAISE EXCEPTION 'TARGET_MEMBERSHIP_NOT_COUNTER_ELIGIBLE';
    END IF;
    IF v_member_status='paused' THEN
      UPDATE public.count_members SET status='active' WHERE id=v_member_id;
      v_member_status:='active';
    END IF;
  END IF;

  SELECT
    count(*) FILTER (WHERE a.status IN ('assigned','active','paused'))::integer,
    count(*) FILTER (WHERE a.status='done')::integer
  INTO v_open_assignment_count,v_done_assignment_count
  FROM public.count_assignments a
  WHERE a.project_id=v_project_id
    AND a.session_id=p_session_id
    AND a.member_id=v_member_id;

  IF v_member_id IS NOT NULL AND v_open_assignment_count>1 THEN
    RAISE EXCEPTION 'COUNTER_HAS_MULTIPLE_OPERATION_SCOPES';
  END IF;
  IF v_member_id IS NOT NULL AND v_open_assignment_count=0 AND v_done_assignment_count>0 THEN
    RAISE EXCEPTION 'SESSION_MEMBER_ASSIGNMENT_ALREADY_COMPLETED';
  END IF;

  IF v_member_id IS NULL OR v_open_assignment_count=0 THEN
    v_result := public.count_ensure_membership_and_assign_member(p_session_id,p_user_id);
    v_member_id := nullif(v_result->>'member_id','')::uuid;
    v_assignment_id := nullif(v_result->>'assignment_id','')::uuid;
    IF v_member_id IS NULL OR v_assignment_id IS NULL THEN
      RAISE EXCEPTION 'ATOMIC_COUNTER_ASSIGNMENT_NOT_CONFIRMED';
    END IF;

    UPDATE public.count_assignments a
    SET location_id=p_location_id
    WHERE a.id=v_assignment_id
      AND a.project_id=v_project_id
      AND a.session_id=p_session_id
      AND a.member_id=v_member_id
      AND a.status IN ('assigned','active');
    IF NOT FOUND THEN
      RAISE EXCEPTION 'COUNTER_ASSIGNMENT_SCOPE_UPDATE_NOT_CONFIRMED';
    END IF;

    RETURN COALESCE(v_result,'{}'::jsonb)
      || jsonb_build_object(
        'location_id',p_location_id,
        'location_type',v_location_type,
        'location_assignment_saved',true
      );
  END IF;

  SELECT a.id,a.status,a.location_id
    INTO v_assignment_id,v_assignment_status,v_previous_location_id
  FROM public.count_assignments a
  WHERE a.project_id=v_project_id
    AND a.session_id=p_session_id
    AND a.member_id=v_member_id
    AND a.status IN ('assigned','active','paused')
  FOR UPDATE;

  IF v_assignment_status='paused' THEN
    PERFORM public.count_rotate_session_member(
      p_session_id,v_member_id,v_previous_location_id,'resume',NULL
    );
  ELSIF v_assignment_status NOT IN ('assigned','active') THEN
    RAISE EXCEPTION 'SESSION_MEMBER_ASSIGNMENT_NOT_ACTIVE';
  END IF;

  UPDATE public.count_assignments a
  SET location_id=p_location_id
  WHERE a.id=v_assignment_id
    AND a.project_id=v_project_id
    AND a.session_id=p_session_id
    AND a.member_id=v_member_id
    AND a.status IN ('assigned','active');

  IF NOT FOUND THEN
    RAISE EXCEPTION 'COUNTER_ASSIGNMENT_SCOPE_UPDATE_NOT_CONFIRMED';
  END IF;

  RETURN jsonb_build_object(
    'session_id',p_session_id,
    'project_id',v_project_id,
    'member_id',v_member_id,
    'assignment_id',v_assignment_id,
    'previous_location_id',v_previous_location_id,
    'location_id',p_location_id,
    'location_type',v_location_type,
    'status','assigned',
    'location_assignment_saved',true,
    'membership_reactivated',v_member_status='active'
  );
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.counter_assignment_location_options_impl(p_session_id uuid)
 RETURNS TABLE(location_id uuid, code text, name text, location_type text, depth integer)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_root_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501';
  END IF;
  SELECT s.project_id,s.status,coalesce(s.site_location_id,s.branch_location_id)
    INTO v_project_id,v_session_status,v_root_id
  FROM public.count_sessions s
  WHERE s.id=p_session_id;
  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;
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
  IF v_root_id IS NULL THEN
    RETURN;
  END IF;

  RETURN QUERY
  WITH RECURSIVE operation_locations AS (
    SELECT l.id,l.parent_id,l.project_id,l.code,l.name,l.location_type,0 AS depth,
           ARRAY[l.id]::uuid[] AS visited
    FROM public.count_locations l
    WHERE l.id=v_root_id AND l.project_id=v_project_id
    UNION ALL
    SELECT child.id,child.parent_id,child.project_id,child.code,child.name,
           child.location_type,parent.depth+1,parent.visited||child.id
    FROM operation_locations parent
    JOIN public.count_locations child
      ON child.parent_id=parent.id
     AND child.project_id=v_project_id
    WHERE NOT child.id=ANY(parent.visited)
  )
  SELECT l.id,l.code,l.name,l.location_type,l.depth
  FROM operation_locations l
  WHERE l.location_type IN ('store','warehouse')
  ORDER BY l.depth,l.name,l.id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_assign_member_to_location(p_session_id uuid, p_user_id uuid, p_location_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$
  SELECT counting_private.assign_counter_location_impl(
    p_session_id,p_user_id,p_location_id
  );
$function$;

CREATE OR REPLACE FUNCTION public.count_assignment_location_options(p_session_id uuid)
 RETURNS TABLE(location_id uuid, code text, name text, location_type text, depth integer)
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  SELECT * FROM counting_private.counter_assignment_location_options_impl(p_session_id);
$function$;

REVOKE ALL ON FUNCTION counting_private.assign_counter_location_impl(uuid,uuid,uuid) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION counting_private.assign_counter_location_impl(uuid,uuid,uuid) TO authenticated;
REVOKE ALL ON FUNCTION counting_private.counter_assignment_location_options_impl(uuid) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION counting_private.counter_assignment_location_options_impl(uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.count_assign_member_to_location(uuid,uuid,uuid) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.count_assign_member_to_location(uuid,uuid,uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.count_assignment_location_options(uuid) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.count_assignment_location_options(uuid) TO authenticated;

# Private Supervisor mission-team add implementation

Source: `rawaea-staging` `hfzznsiprnwkpayskzhu`, verbatim `pg_get_functiondef(oid)`.

## counting_private.count_mission_team_add_impl(p_session_id uuid, p_user_id uuid)

**SECURITY:** DEFINER  
**ACL:** `{postgres=X/postgres,authenticated=X/postgres}`

```sql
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

```


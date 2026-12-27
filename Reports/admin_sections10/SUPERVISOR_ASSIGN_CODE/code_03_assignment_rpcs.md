# Public RPCs used by Admin assignment

Source: `rawaea-staging` `hfzznsiprnwkpayskzhu`, verbatim `pg_get_functiondef(oid)`.

## public.count_set_session_supervisor(p_session_id uuid, p_supervisor_member_id uuid)

**SECURITY:** DEFINER  
**ACL:** `{postgres=X/postgres,authenticated=X/postgres}`

```sql
CREATE OR REPLACE FUNCTION public.count_set_session_supervisor(p_session_id uuid, p_supervisor_member_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_actor_is_owner boolean;
  v_actor_is_admin boolean;
  v_supervisor_user_id uuid;
  v_previous_supervisor_member_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT s.project_id,s.status,s.supervisor_member_id
  INTO v_project_id,v_session_status,v_previous_supervisor_member_id
  FROM public.count_sessions s
  WHERE s.id=p_session_id
  FOR UPDATE;

  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;

  v_actor_is_owner:=counting_private.is_platform_owner();

  v_actor_is_admin:=
    NOT counting_private.has_project_permission(v_project_id,'app.supervisor.access')
    AND counting_private.has_project_permission(v_project_id,'app.admin.access')
    AND counting_private.has_project_permission(v_project_id,'team.manage')
    AND counting_private.has_project_permission(v_project_id,'operation.manage');

  IF NOT v_actor_is_owner AND NOT v_actor_is_admin THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_OR_OPERATION_ADMIN_REQUIRED'
      USING ERRCODE='42501';
  END IF;

  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;

  IF p_supervisor_member_id IS NOT NULL THEN
    SELECT m.user_id
    INTO v_supervisor_user_id
    FROM public.count_members m
    JOIN public.count_roles r ON r.id=m.role_id
    JOIN public.count_projects p ON p.id=m.project_id
    WHERE m.id=p_supervisor_member_id
      AND m.project_id=v_project_id
      AND m.status='active'
      AND r.role_key='supervisor'
      AND r.scope='project'
      AND r.is_active IS TRUE
      AND (r.client_id IS NULL OR r.client_id=p.client_id)
      AND EXISTS (
        SELECT 1 FROM public.count_role_permissions rp
        WHERE rp.role_id=r.id AND rp.permission_code='app.supervisor.access'
      )
      AND EXISTS (
        SELECT 1 FROM public.count_role_permissions rp
        WHERE rp.role_id=r.id AND rp.permission_code='team.manage'
      )
      AND EXISTS (
        SELECT 1 FROM public.count_role_permissions rp
        WHERE rp.role_id=r.id AND rp.permission_code='operation.read'
      )
    FOR UPDATE OF m;

    IF v_supervisor_user_id IS NULL
       OR NOT counting_private.is_countflow_account_active(v_supervisor_user_id)
       OR counting_private.is_platform_owner_actor(v_supervisor_user_id) THEN
      RAISE EXCEPTION 'TARGET_MEMBER_IS_NOT_AN_ACTIVE_SUPERVISOR';
    END IF;
  END IF;

  UPDATE public.count_sessions s
  SET supervisor_member_id=p_supervisor_member_id
  WHERE s.id=p_session_id
    AND s.project_id=v_project_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'SESSION_SUPERVISOR_UPDATE_NOT_CONFIRMED';
  END IF;

  RETURN jsonb_build_object(
    'session_id',p_session_id,
    'project_id',v_project_id,
    'previous_supervisor_member_id',v_previous_supervisor_member_id,
    'supervisor_member_id',p_supervisor_member_id,
    'updated',true
  );
END;
$function$

```

## public.count_team_assign_to_session(p_team_id uuid, p_session_id uuid)

**SECURITY:** DEFINER  
**ACL:** `{postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}`

```sql
CREATE OR REPLACE FUNCTION public.count_team_assign_to_session(p_team_id uuid, p_session_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  RETURN counting_private.count_team_assign_to_session_impl(p_team_id, p_session_id, false);
END;
$function$

```

## public.count_assign_member_to_session(p_session_id uuid, p_member_id uuid)

**SECURITY:** DEFINER  
**ACL:** `{postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}`

```sql
CREATE OR REPLACE FUNCTION public.count_assign_member_to_session(p_session_id uuid, p_member_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid; v_session_status text; v_member_status text; v_member_user_id uuid;
  v_existing_id uuid; v_existing_status text;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
  IF v_project_id IS NULL THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE'; END IF;
  IF NOT counting_private.has_project_permission(v_project_id,'team.manage')
     OR NOT counting_private.has_project_permission(v_project_id,'operation.manage') THEN
    RAISE EXCEPTION 'TEAM_AND_OPERATION_MANAGE_PERMISSION_REQUIRED';
  END IF;
  SELECT m.status,m.user_id INTO v_member_status,v_member_user_id
  FROM public.count_members m
  WHERE m.id=p_member_id AND m.project_id=v_project_id FOR UPDATE;
  IF v_member_status IS DISTINCT FROM 'active' OR v_member_user_id IS NULL
     OR NOT counting_private.is_countflow_account_active(v_member_user_id)
     OR counting_private.is_platform_owner_actor(v_member_user_id)
     OR NOT EXISTS (
       SELECT 1 FROM public.count_members m
       JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
       JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
       WHERE m.id=p_member_id AND m.project_id=v_project_id AND m.status='active'
     ) THEN RAISE EXCEPTION 'SESSION_MEMBER_NOT_COUNT_CAPABLE'; END IF;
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
    RETURN jsonb_build_object('assignment_id',v_existing_id,'status','assigned','reactivated',true);
  END IF;
  INSERT INTO public.count_assignments(session_id,member_id,location_id,status)
  VALUES(p_session_id,p_member_id,NULL,'assigned') RETURNING id INTO v_existing_id;
  RETURN jsonb_build_object('assignment_id',v_existing_id,'status','assigned','already_assigned',false);
END;
$function$

```


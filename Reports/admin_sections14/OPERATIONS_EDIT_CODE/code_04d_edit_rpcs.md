# RPC — direct counter and team assignment

## public.count_assign_member_to_session
Signature: `public.count_assign_member_to_session(p_session_id uuid, p_member_id uuid) → jsonb`
Security definer: `true` (pg_proc.prosecdef)
Source: read-only pg_get_functiondef from Supabase staging hfzznsiprnwkpayskzhu.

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

## public.count_team_assign_to_session
Signature: `public.count_team_assign_to_session(p_team_id uuid, p_session_id uuid) → jsonb`
Security definer: `true` (pg_proc.prosecdef)
Source: read-only pg_get_functiondef from Supabase staging hfzznsiprnwkpayskzhu.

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

## public.count_team_unassign_from_session
Signature: `public.count_team_unassign_from_session(p_team_id uuid, p_session_id uuid) → jsonb`
Security definer: `true` (pg_proc.prosecdef)
Source: read-only pg_get_functiondef from Supabase staging hfzznsiprnwkpayskzhu.

```sql
CREATE OR REPLACE FUNCTION public.count_team_unassign_from_session(p_team_id uuid, p_session_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_link_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  SELECT s.project_id, s.status INTO v_project_id, v_session_status
  FROM public.count_sessions s WHERE s.id = p_session_id FOR UPDATE;
  IF v_project_id IS NULL THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;
  IF NOT counting_private.has_project_permission(v_project_id, 'team.manage')
     OR NOT counting_private.has_project_permission(v_project_id, 'operation.manage') THEN
    RAISE EXCEPTION 'TEAM_AND_OPERATION_MANAGE_PERMISSION_REQUIRED';
  END IF;

  SELECT id INTO v_link_id
  FROM public.count_session_teams
  WHERE team_id = p_team_id AND session_id = p_session_id
    AND project_id = v_project_id AND status = 'active'
  FOR UPDATE;

  IF v_link_id IS NULL THEN RAISE EXCEPTION 'ACTIVE_SESSION_TEAM_NOT_FOUND'; END IF;

  UPDATE public.count_session_teams
  SET status = 'removed', removed_at = now(), updated_at = now()
  WHERE id = v_link_id;

  UPDATE public.count_session_team_members
  SET status = 'removed', removed_at = now()
  WHERE session_team_id = v_link_id AND status <> 'removed';

  UPDATE public.count_assignments a
  SET status = 'paused'
  FROM public.count_session_team_members stm
  WHERE stm.session_team_id = v_link_id
    AND stm.assignment_id = a.id
    AND stm.assignment_origin = 'team_created'
    AND a.status IN ('assigned','active')
    AND NOT EXISTS (
      SELECT 1
      FROM public.count_session_team_members other_member
      JOIN public.count_session_teams other_team
        ON other_team.id = other_member.session_team_id
      WHERE other_team.session_id = p_session_id
        AND other_team.status = 'active'
        AND other_member.member_id = stm.member_id
        AND other_member.status IN ('assigned','active','paused')
    );

  RETURN jsonb_build_object('team_id', p_team_id, 'session_id', p_session_id,
    'status', 'removed', 'count_history_preserved', true);
END;
$function$

```

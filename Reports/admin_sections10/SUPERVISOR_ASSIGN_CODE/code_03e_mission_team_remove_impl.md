# Private Supervisor mission-team remove implementation

Source: `rawaea-staging` `hfzznsiprnwkpayskzhu`, verbatim `pg_get_functiondef(oid)`.

## counting_private.count_mission_team_remove_impl(p_session_id uuid, p_member_id uuid)

**SECURITY:** DEFINER  
**ACL:** `{postgres=X/postgres,authenticated=X/postgres}`

```sql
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

```


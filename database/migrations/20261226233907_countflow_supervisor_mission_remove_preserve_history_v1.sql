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
  v_snapshot_count integer := 0;
  v_assignment_count integer := 0;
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

  UPDATE public.count_assignments a
  SET status='paused'
  WHERE a.session_id=p_session_id
    AND a.project_id=v_project_id
    AND a.member_id=p_member_id
    AND a.status IN ('assigned','active');
  GET DIAGNOSTICS v_removed_count=ROW_COUNT;

  UPDATE public.count_session_team_members stm
  SET status='removed',removed_at=now()
  FROM public.count_assignments a
  WHERE a.id=stm.assignment_id
    AND a.session_id=p_session_id
    AND a.project_id=v_project_id
    AND a.member_id=p_member_id
    AND a.status='paused'
    AND stm.status IN ('assigned','active','paused');
  GET DIAGNOSTICS v_snapshot_count=ROW_COUNT;

  SELECT count(*)::integer INTO v_assignment_count
  FROM public.count_assignments a
  WHERE a.session_id=p_session_id
    AND a.project_id=v_project_id
    AND a.member_id=p_member_id
    AND a.status IN ('assigned','active','paused');

  IF v_assignment_count=0 THEN
    RAISE EXCEPTION 'MISSION_MEMBER_ASSIGNMENT_NOT_FOUND';
  END IF;

  IF v_removed_count=0 AND v_snapshot_count=0 THEN
    RETURN jsonb_build_object(
      'session_id',p_session_id,'project_id',v_project_id,'member_id',p_member_id,
      'removed_assignments',v_assignment_count,'assignment_status','paused',
      'already_removed',true,'assignment_history_preserved',true,
      'member_project_membership_preserved',true,'count_entries_preserved',true
    );
  END IF;

  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(
    v_project_id,
    CASE WHEN counting_private.is_platform_owner() THEN NULL ELSE (SELECT auth.uid()) END,
    'operation.counter.removed','session',p_session_id,
    jsonb_build_object(
      'member_id',p_member_id,'removed_assignments',v_assignment_count,
      'active_assignments_paused',v_removed_count,'team_snapshots_removed',v_snapshot_count,
      'assignment_history_preserved',true
    )
  );

  RETURN jsonb_build_object(
    'session_id',p_session_id,'project_id',v_project_id,'member_id',p_member_id,
    'removed_assignments',v_assignment_count,'assignment_status','paused',
    'team_snapshots_removed',v_snapshot_count,'already_removed',false,
    'assignment_history_preserved',true,'member_project_membership_preserved',true,
    'count_entries_preserved',true,'audit_log_written',true
  );
END;
$function$
;
REVOKE ALL ON FUNCTION counting_private.count_mission_team_remove_impl(uuid,uuid) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION counting_private.count_mission_team_remove_impl(uuid,uuid) TO authenticated;

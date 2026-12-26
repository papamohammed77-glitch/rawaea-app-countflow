
-- G12-FIX removal hardening.
-- count_assignments.status remains paused for a removal event;
-- count_session_team_members.status carries removed + removed_at.
-- Supervisor assignment is count_sessions.supervisor_member_id, not count_assignments.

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
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501';
  END IF;

  SELECT s.project_id,s.supervisor_member_id
    INTO v_project_id,v_previous_member_id
  FROM public.count_sessions s
  WHERE s.id=p_session_id
  FOR UPDATE;

  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_previous_member_id IS NULL THEN
    RETURN jsonb_build_object('session_id',p_session_id,'removed',false,'already_unassigned',true);
  END IF;

  SELECT m.user_id INTO v_previous_user_id
  FROM public.count_members m
  WHERE m.id=v_previous_member_id AND m.project_id=v_project_id;

  -- Preserve all existing actor, session-state, role and G10-C2 guards.
  v_result:=public.count_set_session_supervisor(p_session_id,NULL);

  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(
    v_project_id,
    CASE WHEN counting_private.is_platform_owner() THEN NULL ELSE (SELECT auth.uid()) END,
    'operation.supervisor.removed',
    'session',
    p_session_id,
    jsonb_build_object(
      'previous_supervisor_member_id',v_previous_member_id,
      'previous_supervisor_user_id',v_previous_user_id,
      'supervisor_member_id',NULL,
      'removed',true
    )
  );

  RETURN COALESCE(v_result,'{}'::jsonb)
    || jsonb_build_object('removed',true,'previous_supervisor_member_id',v_previous_member_id,
      'previous_supervisor_user_id',v_previous_user_id);
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_remove_member_from_session(
  p_session_id uuid,
  p_member_id uuid
)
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
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501';
  END IF;

  SELECT s.project_id,s.status
    INTO v_project_id,v_session_status
  FROM public.count_sessions s
  WHERE s.id=p_session_id
  FOR UPDATE;

  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;

  SELECT m.user_id INTO v_user_id
  FROM public.count_members m
  WHERE m.id=p_member_id AND m.project_id=v_project_id;

  IF NOT FOUND THEN RAISE EXCEPTION 'OUTGOING_MEMBER_NOT_FOUND_IN_PROJECT'; END IF;

  -- Delegate each location to the established rotation RPC, inside this one transaction.
  -- Any failed location raises and rolls back every prior location and the audit event.
  FOR v_location_id IN
    SELECT DISTINCT a.location_id
    FROM public.count_assignments a
    WHERE a.session_id=p_session_id
      AND a.project_id=v_project_id
      AND a.member_id=p_member_id
      AND a.status IN ('assigned','active')
    ORDER BY a.location_id NULLS FIRST
  LOOP
    v_result:=public.count_rotate_session_member(
      p_session_id,p_member_id,v_location_id,'remove',NULL
    );
    v_removed_locations:=v_removed_locations||jsonb_build_array(
      jsonb_build_object('location_id',v_location_id,'result',v_result)
    );
    v_removed_count:=v_removed_count+1;
  END LOOP;

  IF v_removed_count=0 THEN RAISE EXCEPTION 'SESSION_MEMBER_ASSIGNMENT_NOT_FOUND'; END IF;

  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(
    v_project_id,
    CASE WHEN counting_private.is_platform_owner() THEN NULL ELSE (SELECT auth.uid()) END,
    'operation.counter.removed',
    'session',
    p_session_id,
    jsonb_build_object(
      'member_id',p_member_id,
      'user_id',v_user_id,
      'removed_assignment_count',v_removed_count,
      'locations',v_removed_locations,
      'assignment_status_after_remove','paused',
      'team_member_status_after_remove','removed'
    )
  );

  RETURN jsonb_build_object(
    'session_id',p_session_id,
    'member_id',p_member_id,
    'user_id',v_user_id,
    'removed',true,
    'removed_assignment_count',v_removed_count,
    'locations',v_removed_locations,
    'assignment_status_after_remove','paused',
    'team_member_status_after_remove','removed'
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.count_remove_session_supervisor(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.count_remove_session_supervisor(uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.count_remove_member_from_session(uuid,uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.count_remove_member_from_session(uuid,uuid) TO authenticated;

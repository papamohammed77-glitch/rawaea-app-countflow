-- G16-A-FIX-3: scoped read API for removed assignment IDs.
-- Supervisors cannot SELECT count_session_team_members directly under the existing D-RLS policy.
-- This RPC returns only removed assignment IDs for a session the caller can read/manage.
-- No RLS policy, table, column, or grant widening is performed.
BEGIN;

CREATE OR REPLACE FUNCTION public.count_mission_team_removed_assignment_ids(p_session_id uuid)
RETURNS TABLE(assignment_id uuid)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT s.project_id
    INTO v_project_id
  FROM public.count_sessions s
  WHERE s.id=p_session_id;

  IF v_project_id IS NULL OR NOT (
    counting_private.can_read_supervisor_session(p_session_id)
    OR counting_private.has_project_permission(v_project_id,'team.read')
    OR counting_private.has_project_permission(v_project_id,'team.manage')
    OR counting_private.has_project_permission(v_project_id,'control.read')
  ) THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND_OR_FORBIDDEN';
  END IF;

  RETURN QUERY
  SELECT DISTINCT snapshot.assignment_id
  FROM public.count_session_teams session_team
  JOIN public.count_session_team_members snapshot
    ON snapshot.session_team_id=session_team.id
  WHERE session_team.session_id=p_session_id
    AND session_team.project_id=v_project_id
    AND snapshot.status='removed'
    AND snapshot.assignment_id IS NOT NULL;
END;
$function$;

REVOKE ALL ON FUNCTION public.count_mission_team_removed_assignment_ids(uuid) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.count_mission_team_removed_assignment_ids(uuid) TO authenticated;

DO $verify$
DECLARE v_definition text;
BEGIN
  SELECT pg_get_functiondef('public.count_mission_team_removed_assignment_ids(uuid)'::regprocedure)
    INTO v_definition;

  IF position('can_read_supervisor_session' in v_definition)=0
     OR position('snapshot.status=''removed''' in v_definition)=0
     OR position('snapshot.assignment_id IS NOT NULL' in v_definition)=0
     OR NOT has_function_privilege('authenticated','public.count_mission_team_removed_assignment_ids(uuid)'::regprocedure,'EXECUTE')
     OR has_function_privilege('anon','public.count_mission_team_removed_assignment_ids(uuid)'::regprocedure,'EXECUTE')
     OR has_function_privilege('public','public.count_mission_team_removed_assignment_ids(uuid)'::regprocedure,'EXECUTE') THEN
    RAISE EXCEPTION 'G16A3_REMOVED_ASSIGNMENT_READ_RPC_CONTRACT_FAILED';
  END IF;
END;
$verify$;

COMMIT;
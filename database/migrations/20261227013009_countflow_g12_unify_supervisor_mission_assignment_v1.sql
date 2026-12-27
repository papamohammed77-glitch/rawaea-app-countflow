-- G12: unify the Supervisor app's mission-team Add path with the same
-- account-first atomic assignment RPC used by Operations Edit.
-- This preserves the assigned-Supervisor-only API scope, supports paused
-- project-membership reactivation for active accounts, and centralizes G10 C2
-- locking / cross-operation occupancy guards / assignment audit.
-- No table, column, index, trigger, or RLS policy changes.

DO $migration$
DECLARE
  v_definition text;
  v_old text := $old$AND (
      target_member.id IS NULL
      OR (
        target_member.status='active'
        AND target_member.role_id=r.id
      )
    )$old$;
  v_new text := $new$AND (
      target_member.id IS NULL
      OR (
        target_member.status IN ('active','paused')
        AND target_member.role_id=r.id
      )
    )$new$;
BEGIN
  SELECT pg_get_functiondef(
    'counting_private.count_mission_team_candidates_impl(uuid)'::regprocedure
  ) INTO v_definition;

  IF position(v_old in v_definition)=0 THEN
    RAISE EXCEPTION 'EXPECTED_MISSION_TEAM_CANDIDATE_MEMBERSHIP_FILTER_NOT_FOUND';
  END IF;

  v_definition := replace(v_definition,v_old,v_new);
  EXECUTE v_definition;
END;
$migration$;

CREATE OR REPLACE FUNCTION counting_private.count_mission_team_add_impl(
  p_session_id uuid,
  p_user_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_operation_root uuid;
  v_result jsonb;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501';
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
    RAISE EXCEPTION 'SUPERVISOR_MISSION_ASSIGNMENT_REQUIRED' USING ERRCODE='42501';
  END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;
  IF v_operation_root IS NULL THEN
    RAISE EXCEPTION 'SESSION_OPERATION_ROOT_REQUIRED';
  END IF;

  -- Shared RPC validates account + role, locks the account and Auth identity,
  -- creates/reactivates membership atomically, enforces global G10 C2 guards,
  -- audits, and inserts/resumes the operation assignment. It authorizes the
  -- assigned Supervisor for this exact session.
  v_result := public.count_ensure_membership_and_assign_member(p_session_id,p_user_id);

  RETURN COALESCE(v_result,'{}'::jsonb)
    || jsonb_build_object(
      'project_membership_created',COALESCE((v_result->>'membership_created')::boolean,false),
      'audit_triggers_preserve_history',true
    );
END;
$function$;

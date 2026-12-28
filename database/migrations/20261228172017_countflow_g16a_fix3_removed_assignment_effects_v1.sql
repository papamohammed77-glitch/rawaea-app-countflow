-- G16-A-FIX-3: make removal snapshots authoritative for Supervisor roster/candidate availability.
-- The count_assignments row remains paused as immutable history per G10-C5 and the live
-- count_assignments_status_check; the explicit removed relationship event is the team snapshot.
-- No tables, columns, constraints, RLS policies, or grants are changed.
BEGIN;
DO $migration$
DECLARE
  v_definition text;
  v_candidate_old text := $old$(a.status IN ('assigned','active','done') OR (a.status='paused' AND a.location_id IS NOT NULL))$old$;
  v_candidate_new text := $new$(a.status IN ('assigned','active','done') OR (a.status='paused' AND a.location_id IS NOT NULL AND NOT EXISTS (
        SELECT 1
        FROM public.count_session_team_members removed_snapshot
        WHERE removed_snapshot.assignment_id=a.id
          AND removed_snapshot.status='removed'
      )))$new$;
  v_kpi_old text := $old$        AND a.status IN ('assigned','active','paused','done')
        AND m.status='active'
        AND r.role_key IS DISTINCT FROM 'supervisor'$old$;
  v_kpi_new text := $new$        AND a.status IN ('assigned','active','paused','done')
        AND NOT EXISTS (
          SELECT 1
          FROM public.count_session_team_members removed_snapshot
          WHERE removed_snapshot.assignment_id=a.id
            AND removed_snapshot.status='removed'
        )
        AND m.status='active'
        AND r.role_key IS DISTINCT FROM 'supervisor'$new$;
  v_candidate_oid oid := 'counting_private.count_mission_team_candidates_impl(uuid)'::regprocedure;
  v_kpi_oid oid := 'public.count_session_kpis(uuid)'::regprocedure;
BEGIN
  SELECT pg_get_functiondef(v_candidate_oid) INTO v_definition;
  IF position(v_candidate_new in v_definition)>0 THEN
    RAISE EXCEPTION 'G16A3_CANDIDATE_REMOVAL_FILTER_ALREADY_INSTALLED';
  END IF;
  IF position(v_candidate_old in v_definition)=0 THEN
    RAISE EXCEPTION 'G16A3_EXPECTED_CANDIDATE_PAUSED_SCOPE_FILTER_NOT_FOUND';
  END IF;
  v_definition := replace(v_definition,v_candidate_old,v_candidate_new);
  EXECUTE v_definition;

  SELECT pg_get_functiondef(v_kpi_oid) INTO v_definition;
  IF position(v_kpi_new in v_definition)>0 THEN
    RAISE EXCEPTION 'G16A3_KPI_REMOVED_SNAPSHOT_FILTER_ALREADY_INSTALLED';
  END IF;
  IF position(v_kpi_old in v_definition)=0 THEN
    RAISE EXCEPTION 'G16A3_EXPECTED_ACTIVE_MEMBERS_KPI_FILTER_NOT_FOUND';
  END IF;
  v_definition := replace(v_definition,v_kpi_old,v_kpi_new);
  EXECUTE v_definition;
END;
$migration$;

DO $verify$
DECLARE
  v_candidate text;
  v_kpi text;
  v_candidate_oid oid := 'counting_private.count_mission_team_candidates_impl(uuid)'::regprocedure;
  v_kpi_oid oid := 'public.count_session_kpis(uuid)'::regprocedure;
BEGIN
  SELECT pg_get_functiondef(v_candidate_oid) INTO v_candidate;
  SELECT pg_get_functiondef(v_kpi_oid) INTO v_kpi;

  IF position('removed_snapshot.status=''removed''' in v_candidate)=0
     OR position('removed_snapshot.assignment_id=a.id' in v_candidate)=0
     OR position($old$(a.status IN ('assigned','active','done') OR (a.status='paused' AND a.location_id IS NOT NULL))$old$ in v_candidate)>0 THEN
    RAISE EXCEPTION 'G16A3_CANDIDATE_REMOVAL_CONTRACT_NOT_INSTALLED';
  END IF;
  IF position('removed_snapshot.status=''removed''' in v_kpi)=0
     OR position('removed_snapshot.assignment_id=a.id' in v_kpi)=0 THEN
    RAISE EXCEPTION 'G16A3_ACTIVE_MEMBERS_KPI_STILL_COUNTS_REMOVED_ASSIGNMENTS';
  END IF;
  IF NOT (SELECT prosecdef FROM pg_proc WHERE oid=v_candidate_oid) THEN
    RAISE EXCEPTION 'G16A3_CANDIDATE_SECURITY_DEFINER_CHANGED';
  END IF;
  IF NOT has_function_privilege('authenticated',v_candidate_oid,'EXECUTE')
     OR NOT has_function_privilege('authenticated','public.count_mission_team_candidates(uuid)'::regprocedure,'EXECUTE')
     OR has_function_privilege('anon','public.count_mission_team_candidates(uuid)'::regprocedure,'EXECUTE') THEN
    RAISE EXCEPTION 'G16A3_CANDIDATE_RPC_ACL_CHANGED';
  END IF;
  IF NOT has_function_privilege('authenticated',v_kpi_oid,'EXECUTE') THEN
    RAISE EXCEPTION 'G16A3_SESSION_KPI_AUTHENTICATED_GRANT_MISSING';
  END IF;
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public'
      AND table_name='count_assignments'
      AND column_name IN ('removed','removed_at')
  ) THEN
    RAISE EXCEPTION 'G16A3_UNEXPECTED_ASSIGNMENT_SCHEMA_CHANGE';
  END IF;
END;
$verify$;
COMMIT;

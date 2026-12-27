-- G15 follow-up: preserve the safe reactivation path for a paused whole-operation
-- (NULL-scope) assignment while excluding paused location-scoped history from
-- the whole-operation Add candidate directory.
--
-- count_mission_team_add_impl delegates to count_ensure_membership_and_assign_member,
-- which reactivates an existing paused NULL-scope row. A paused non-NULL location
-- slice overlaps the whole-operation NULL scope and must remain unavailable here.
-- No table, column, index, trigger, RLS policy, or RPC ACL changes.

DO $migration$
DECLARE
  v_definition text;
  v_old text := $old$a.status IN ('assigned','active','paused','done')$old$;
  v_new text := $new$(a.status IN ('assigned','active','done') OR (a.status='paused' AND a.location_id IS NOT NULL))$new$;
BEGIN
  SELECT pg_get_functiondef(
    'counting_private.count_mission_team_candidates_impl(uuid)'::regprocedure
  ) INTO v_definition;

  IF position(v_old in v_definition)=0 THEN
    RAISE EXCEPTION 'G15_EXPECTED_PAUSED_MISSION_CANDIDATE_FILTER_NOT_FOUND';
  END IF;
  IF position(v_new in v_definition)>0 THEN
    RAISE EXCEPTION 'G15_SCOPE_REACTIVATION_FILTER_ALREADY_INSTALLED';
  END IF;

  v_definition := replace(v_definition,v_old,v_new);
  EXECUTE v_definition;
END;
$migration$;

DO $verify$
DECLARE
  v_definition text;
  v_oid oid := 'counting_private.count_mission_team_candidates_impl(uuid)'::regprocedure;
BEGIN
  SELECT pg_get_functiondef(v_oid) INTO v_definition;

  IF position($expected$(a.status IN ('assigned','active','done') OR (a.status='paused' AND a.location_id IS NOT NULL))$expected$ in v_definition)=0 THEN
    RAISE EXCEPTION 'G15_SCOPE_REACTIVATION_FILTER_NOT_INSTALLED';
  END IF;
  IF position($old$a.status IN ('assigned','active','paused','done')$old$ in v_definition)>0 THEN
    RAISE EXCEPTION 'G15_OLD_PAUSED_CANDIDATE_FILTER_REMAINS';
  END IF;
  IF NOT (SELECT prosecdef FROM pg_proc WHERE oid=v_oid) THEN
    RAISE EXCEPTION 'G15_MISSION_CANDIDATE_SECURITY_BOUNDARY_CHANGED';
  END IF;
  IF NOT has_function_privilege('authenticated',v_oid,'EXECUTE') THEN
    RAISE EXCEPTION 'G15_AUTHENTICATED_PRIVATE_HELPER_GRANT_MISSING';
  END IF;
  IF NOT has_function_privilege('authenticated','public.count_mission_team_candidates(uuid)'::regprocedure,'EXECUTE')
     OR has_function_privilege('anon','public.count_mission_team_candidates(uuid)'::regprocedure,'EXECUTE') THEN
    RAISE EXCEPTION 'G15_PUBLIC_MISSION_CANDIDATE_ACL_CHANGED';
  END IF;
END;
$verify$;

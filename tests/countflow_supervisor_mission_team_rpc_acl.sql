-- Read-only G3-FIX mission team RPC privilege and guard contract.
DO $verify$
DECLARE v_name text; v_oid oid; v_def text;
BEGIN
  FOR v_name IN SELECT unnest(ARRAY['count_mission_team_candidates','count_mission_team_add','count_mission_team_remove']) LOOP
    SELECT p.oid,pg_get_functiondef(p.oid) INTO v_oid,v_def
    FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname='public' AND p.proname=v_name;
    IF v_oid IS NULL THEN RAISE EXCEPTION 'MISSION_TEAM_RPC_MISSING:%',v_name; END IF;
    IF (SELECT prosecdef FROM pg_proc WHERE oid=v_oid) THEN RAISE EXCEPTION 'PUBLIC_MISSION_TEAM_RPC_MUST_BE_INVOKER:%',v_name; END IF;
    IF NOT has_function_privilege('authenticated',v_oid,'EXECUTE')
       OR has_function_privilege('anon',v_oid,'EXECUTE')
       OR has_function_privilege('service_role',v_oid,'EXECUTE') THEN
      RAISE EXCEPTION 'MISSION_TEAM_RPC_ACL_INVALID:%',v_name;
    END IF;
    IF position('counting_private.' in v_def)=0 THEN RAISE EXCEPTION 'MISSION_TEAM_PRIVATE_HELPER_MISSING:%',v_name; END IF;
  END LOOP;
  IF NOT EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname='counting_private' AND p.proname='count_mission_team_add_impl'
      AND p.prosecdef
      AND position('is_assigned_session_supervisor' in pg_get_functiondef(p.oid))>0
      AND position('count_ensure_membership_and_assign_member' in pg_get_functiondef(p.oid))>0
  ) THEN RAISE EXCEPTION 'MISSION_TEAM_ADD_SCOPE_GUARD_OR_ATOMIC_ASSIGNMENT_MISSING'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname='counting_private' AND p.proname='count_mission_team_remove_impl'
      AND p.prosecdef AND position('is_assigned_session_supervisor' in pg_get_functiondef(p.oid))>0
      AND position('count_entries_preserved' in pg_get_functiondef(p.oid))>0
  ) THEN RAISE EXCEPTION 'MISSION_TEAM_REMOVE_SCOPE_OR_HISTORY_GUARD_MISSING'; END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.triggers WHERE trigger_schema='public' AND event_object_table='count_assignments' AND trigger_name='countflow_audit_row_change')
     OR NOT EXISTS (SELECT 1 FROM information_schema.triggers WHERE trigger_schema='public' AND event_object_table='count_members' AND trigger_name='countflow_audit_row_change') THEN
    RAISE EXCEPTION 'MISSION_TEAM_AUDIT_TRIGGERS_MISSING';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname='counting_private'
      AND p.proname='count_mission_team_candidates_impl'
      AND p.prosecdef
      AND position($expected$a.status IN ('assigned','active','paused','done')$expected$ in pg_get_functiondef(p.oid))>0
  ) THEN
    RAISE EXCEPTION 'MISSION_TEAM_PAUSED_HISTORY_CANDIDATE_GUARD_MISSING';
  END IF;
END;
$verify$;

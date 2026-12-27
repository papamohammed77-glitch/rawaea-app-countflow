-- Read-only G3-FIX ACL contract. No records are inserted or changed.
DO $verify$
DECLARE v_qual text; v_def text; v_secdef boolean;
BEGIN
  IF NOT has_table_privilege('authenticated','public.count_recount_tasks','SELECT')
     OR has_table_privilege('anon','public.count_recount_tasks','SELECT') THEN
    RAISE EXCEPTION 'RECOUNT_TABLE_GRANT_SCOPE_INVALID';
  END IF;
  SELECT qual INTO v_qual FROM pg_policies
  WHERE schemaname='public' AND tablename='count_recount_tasks'
    AND policyname='count_recount_tasks_assigned_supervisor_session_read'
    AND cmd='SELECT' AND roles @> ARRAY['authenticated']::name[];
  IF v_qual IS NULL
     OR position('has_project_permission' in v_qual)=0
     OR position('is_assigned_session_supervisor' in v_qual)=0
     OR position('count_sessions' in v_qual)=0 THEN
    RAISE EXCEPTION 'ASSIGNED_SUPERVISOR_RECOUNT_POLICY_INVALID';
  END IF;
  IF NOT has_table_privilege('authenticated','public.count_expected_balances','SELECT')
     OR has_table_privilege('anon','public.count_expected_balances','SELECT') THEN
    RAISE EXCEPTION 'EXPECTED_BALANCE_GRANT_SCOPE_INVALID';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public' AND tablename='count_expected_balances'
      AND policyname='count_expected_read' AND cmd='SELECT'
      AND qual LIKE '%is_assigned_session_supervisor%'
  ) THEN
    RAISE EXCEPTION 'EXPECTED_BALANCE_SESSION_POLICY_MISSING';
  END IF;
  SELECT prosecdef,pg_get_functiondef(oid) INTO v_secdef,v_def
  FROM pg_proc WHERE oid='counting_private.session_effective_counts(uuid)'::regprocedure;
  IF v_secdef OR position('count_recount_tasks' in v_def)=0 THEN
    RAISE EXCEPTION 'EFFECTIVE_COUNT_INVOKER_DEPENDENCY_INVALID';
  END IF;
END;
$verify$;

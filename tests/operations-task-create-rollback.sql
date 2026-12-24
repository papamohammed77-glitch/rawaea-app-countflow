-- CountFlow operation/task creation E2E: transaction-scoped, owner-authenticated, no persistent QA rows.
BEGIN;

DO $e2e$
DECLARE
  v_owner_id uuid;
  v_client_id uuid;
  v_client_code text;
  v_first_workspace jsonb;
  v_reused_workspace jsonb;
  v_first_task jsonb;
  v_second_task jsonb;
  v_first_session uuid;
  v_second_session uuid;
  v_project_id uuid;
  v_branch_id uuid;
  v_project_count integer;
  v_session_count integer;
  v_branch_count integer;
  v_overview_count integer;
  v_status text;
BEGIN
  SELECT u.id INTO v_owner_id
  FROM auth.users u
  WHERE lower(u.email)='owner@rawaea.com'
    AND u.email_confirmed_at IS NOT NULL
  ORDER BY u.created_at
  LIMIT 1;

  IF v_owner_id IS NULL THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: confirmed platform owner missing';
  END IF;

  PERFORM set_config('request.jwt.claim.sub',v_owner_id::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  PERFORM set_config(
    'request.jwt.claims',
    jsonb_build_object('sub',v_owner_id::text,'role','authenticated','email','owner@rawaea.com')::text,
    true
  );

  v_client_code := 'QA_OPS_TASK_' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,12));

  INSERT INTO public.count_clients(
    code,name,default_timezone,default_currency,status,created_by
  ) VALUES (
    v_client_code,'QA Operations Task Client','Africa/Cairo','EGP','active',v_owner_id
  )
  RETURNING id INTO v_client_id;

  v_first_workspace := public.count_ensure_client_workspace(v_client_id);
  v_reused_workspace := public.count_ensure_client_workspace(v_client_id);

  IF v_first_workspace->>'project_id' IS NULL
     OR v_first_workspace->>'project_id' IS DISTINCT FROM v_reused_workspace->>'project_id'
     OR coalesce((v_reused_workspace->>'workspace_created')::boolean,true) THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: client workspace was not idempotently reused';
  END IF;

  v_first_task := public.count_create_task_for_client(
    v_client_id,'QA Task - First','QA Shared Branch',now()+interval '1 day',
    ARRAY[]::uuid[],ARRAY[]::uuid[],NULL,'full_inventory',
    NULL,'Africa/Cairo',3::smallint,'mixed',false,true,false,false,NULL
  );
  v_second_task := public.count_create_task_for_client(
    v_client_id,'QA Task - Second','QA Shared Branch',now()+interval '2 days',
    ARRAY[]::uuid[],ARRAY[]::uuid[],NULL,'cycle_count',
    NULL,'Africa/Cairo',3::smallint,'mixed',false,true,false,false,NULL
  );

  v_first_session := (v_first_task->>'session_id')::uuid;
  v_second_session := (v_second_task->>'session_id')::uuid;
  v_project_id := (v_first_task->>'project_id')::uuid;
  v_branch_id := (v_first_task->>'branch_location_id')::uuid;

  IF v_first_session IS NULL OR v_second_session IS NULL OR v_first_session=v_second_session
     OR v_project_id IS DISTINCT FROM (v_second_task->>'project_id')::uuid
     OR v_branch_id IS DISTINCT FROM (v_second_task->>'branch_location_id')::uuid THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: task identities or workspace/branch reuse are invalid';
  END IF;

  SELECT count(*)::integer INTO v_project_count
  FROM public.count_projects p WHERE p.client_id=v_client_id;
  SELECT count(*)::integer INTO v_session_count
  FROM public.count_sessions s WHERE s.project_id=v_project_id;
  SELECT count(*)::integer INTO v_branch_count
  FROM public.count_locations l
  WHERE l.project_id=v_project_id AND l.location_type='branch';
  SELECT count(*)::integer INTO v_overview_count
  FROM public.count_operation_overview v
  WHERE v.project_id=v_project_id;

  IF v_project_count<>1 OR v_session_count<>2 OR v_branch_count<>1 OR v_overview_count<>2 THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: unexpected task workspace/branch/overview row counts %,%,%,%',
      v_project_count,v_session_count,v_branch_count,v_overview_count;
  END IF;

  PERFORM public.count_transition_session(v_first_session,'active');
  PERFORM public.count_transition_session(v_first_session,'paused');
  PERFORM public.count_transition_session(v_first_session,'active');

  SELECT s.status INTO v_status
  FROM public.count_sessions s WHERE s.id=v_first_session;

  IF v_status IS DISTINCT FROM 'active' THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: planned/active/paused/resumed lifecycle did not finish active';
  END IF;

  BEGIN
    PERFORM public.count_create_task_for_client(
      v_client_id,'QA Invalid Task','',now()+interval '3 days',
      ARRAY[]::uuid[],ARRAY[]::uuid[],NULL,'full_inventory',
      NULL,'Africa/Cairo',3::smallint,'mixed',false,true,false,false,NULL
    );
    RAISE EXCEPTION 'ASSERTION_FAILED: empty branch name was accepted';
  EXCEPTION WHEN OTHERS THEN
    IF position('INVALID_TASK_CONFIGURATION' in SQLERRM)=0 THEN
      RAISE;
    END IF;
  END;

  RAISE NOTICE 'PASS: workspace reuse, one branch for two tasks, two overview rows, lifecycle and invalid-input rejection';
END;
$e2e$;

SELECT 'PASS' AS result,
 (SELECT count(*) FROM public.count_clients WHERE code LIKE 'QA_OPS_TASK_%') AS qa_clients_inside_transaction;

ROLLBACK;

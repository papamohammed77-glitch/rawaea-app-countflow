-- CountFlow operation site and per-member KPI E2E.
-- This creates only transaction-scoped fixtures and leaves no persistent QA rows.
BEGIN;

DO $e2e$
DECLARE
  v_owner uuid;
  v_other uuid;
  v_client uuid;
  v_project uuid;
  v_branch_a uuid;
  v_branch_b uuid;
  v_site_a uuid;
  v_site_b uuid;
  v_task jsonb;
  v_session uuid;
  v_site_saved uuid;
  v_kpi_rows integer;
  v_session_rows integer;
  v_status text;
  v_started timestamptz;
  v_message text;
BEGIN
  SELECT id INTO v_owner
  FROM auth.users
  WHERE lower(email)='owner@rawaea.com'
    AND email_confirmed_at IS NOT NULL
  ORDER BY created_at
  LIMIT 1;

  SELECT id INTO v_other
  FROM auth.users
  WHERE id IS DISTINCT FROM v_owner
  ORDER BY created_at
  LIMIT 1;

  IF v_owner IS NULL OR v_other IS NULL THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: confirmed Owner or unrelated Auth fixture missing';
  END IF;

  PERFORM set_config('request.jwt.claim.sub',v_owner::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  PERFORM set_config(
    'request.jwt.claims',
    jsonb_build_object('sub',v_owner::text,'role','authenticated','email','owner@rawaea.com')::text,
    true
  );

  INSERT INTO public.count_clients(
    code,name,default_timezone,default_currency,status,created_by
  ) VALUES (
    'QA_OP_SITE_' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,12)),
    'QA Operation Site Client','Africa/Cairo','EGP','active',v_owner
  )
  RETURNING id INTO v_client;

  v_project := (public.count_ensure_client_workspace(v_client)->>'project_id')::uuid;
  IF v_project IS NULL THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: client workspace not created';
  END IF;

  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project,NULL,'branch','QA-BR-A','QA Branch A',0)
  RETURNING id INTO v_branch_a;

  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project,v_branch_a,'site','QA-SITE-A','QA Site A',1)
  RETURNING id INTO v_site_a;

  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project,NULL,'branch','QA-BR-B','QA Branch B',2)
  RETURNING id INTO v_branch_b;

  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project,v_branch_b,'warehouse','QA-SITE-B','QA Warehouse B',3)
  RETURNING id INTO v_site_b;

  v_task := public.count_create_task_for_client_v2(
    v_client,'QA Site Selection Task','QA Branch A',now()+interval '1 day',
    ARRAY[]::uuid[],ARRAY[]::uuid[],NULL,'full_inventory',NULL,'Africa/Cairo',
    3::smallint,'mixed',false,true,false,false,NULL,v_site_a
  );

  v_session := (v_task->>'session_id')::uuid;
  IF v_session IS NULL
     OR (v_task->>'branch_location_id')::uuid IS DISTINCT FROM v_branch_a
     OR (v_task->>'site_location_id')::uuid IS DISTINCT FROM v_site_a THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: task result did not preserve selected branch/site';
  END IF;

  SELECT site_location_id INTO v_site_saved
  FROM public.count_sessions
  WHERE id=v_session AND project_id=v_project;

  IF v_site_saved IS DISTINCT FROM v_site_a THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: selected site was not persisted on the operation';
  END IF;

  SELECT count(*)::integer INTO v_kpi_rows
  FROM public.count_operation_member_kpis(v_session);

  IF v_kpi_rows<>0 THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: an empty operation unexpectedly returned member KPI rows';
  END IF;

  BEGIN
    PERFORM public.count_create_task_for_client_v2(
      v_client,'QA Wrong Site Task','QA Branch A',now()+interval '2 days',
      ARRAY[]::uuid[],ARRAY[]::uuid[],NULL,'full_inventory',NULL,'Africa/Cairo',
      3::smallint,'mixed',false,true,false,false,NULL,v_site_b
    );
    RAISE EXCEPTION 'ASSERTION_FAILED: a site from a different branch was accepted';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_message = MESSAGE_TEXT;
    IF v_message NOT LIKE '%SITE_NOT_IN_SELECTED_BRANCH%' THEN
      RAISE;
    END IF;
  END;

  SELECT count(*)::integer INTO v_session_rows
  FROM public.count_sessions
  WHERE project_id=v_project;

  IF v_session_rows<>1 THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: invalid-site task was not rolled back atomically';
  END IF;

  PERFORM public.count_transition_session(v_session,'active');
  SELECT status,started_at INTO v_status,v_started
  FROM public.count_sessions WHERE id=v_session;
  IF v_status<>'active' OR v_started IS NULL THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: planned -> active failed';
  END IF;

  PERFORM public.count_transition_session(v_session,'paused');
  IF (SELECT status FROM public.count_sessions WHERE id=v_session)<>'paused' THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: active -> paused failed';
  END IF;
  IF (SELECT started_at FROM public.count_sessions WHERE id=v_session) IS DISTINCT FROM v_started THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: pause changed the original start timestamp';
  END IF;

  PERFORM public.count_transition_session(v_session,'active');
  IF (SELECT status FROM public.count_sessions WHERE id=v_session)<>'active' THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: paused -> active failed';
  END IF;
  IF (SELECT started_at FROM public.count_sessions WHERE id=v_session) IS DISTINCT FROM v_started THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: resume reset the original start timestamp';
  END IF;

  BEGIN
    PERFORM public.count_transition_session(v_session,'completed');
    RAISE EXCEPTION 'ASSERTION_FAILED: premature close bypassed reconciliation gate';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_message = MESSAGE_TEXT;
    IF v_message NOT LIKE '%SESSION_CLOSE_REQUIRES_LATEST_APPROVED_RECONCILIATION%' THEN
      RAISE;
    END IF;
  END;
  IF (SELECT status FROM public.count_sessions WHERE id=v_session)<>'active' THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: rejected close changed operation status';
  END IF;

  PERFORM set_config('request.jwt.claim.sub',v_other::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  PERFORM set_config(
    'request.jwt.claims',
    jsonb_build_object('sub',v_other::text,'role','authenticated')::text,
    true
  );

  BEGIN
    PERFORM count(*) FROM public.count_operation_member_kpis(v_session);
    RAISE EXCEPTION 'ASSERTION_FAILED: unrelated Auth user received operation member KPIs';
  EXCEPTION WHEN SQLSTATE '42501' THEN
    NULL;
  END;

  BEGIN
    PERFORM public.count_transition_session(v_session,'paused');
    RAISE EXCEPTION 'ASSERTION_FAILED: unrelated Auth user changed operation state';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_message = MESSAGE_TEXT;
    IF v_message NOT LIKE '%SESSION_NOT_FOUND_OR_FORBIDDEN%' THEN
      RAISE;
    END IF;
  END;
END;
$e2e$;

SELECT
  'PASS' AS result,
  'site persisted; cross-branch site rejected atomically; start/pause/resume preserved timestamps; premature close blocked; unrelated user denied KPI and lifecycle mutation' AS assertions,
  (SELECT count(*) FROM public.count_clients WHERE code LIKE 'QA_OP_SITE_%') AS qa_clients_inside_transaction;

ROLLBACK;

-- Client-owned branch/site hierarchy and branch-ID task binding E2E.
-- All records are transaction-scoped; keep the final ROLLBACK.
BEGIN;

DO $e2e$
DECLARE
  v_owner uuid;
  v_client uuid;
  v_other_client uuid;
  v_project uuid;
  v_other_project uuid;
  v_branch_a uuid;
  v_branch_b uuid;
  v_other_branch uuid;
  v_site_a uuid;
  v_site_b uuid;
  v_task jsonb;
  v_session uuid;
  v_saved_site uuid;
  v_sessions integer;
  v_error text;
BEGIN
  SELECT id INTO v_owner
  FROM auth.users
  WHERE lower(email)='owner@rawaea.com'
    AND email_confirmed_at IS NOT NULL
  ORDER BY created_at LIMIT 1;
  IF v_owner IS NULL THEN RAISE EXCEPTION 'ASSERTION_FAILED: confirmed Owner missing'; END IF;

  PERFORM set_config('request.jwt.claim.sub',v_owner::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub',v_owner::text,'role','authenticated','aud','authenticated','email','owner@rawaea.com')::text,true);

  INSERT INTO public.count_clients(code,name,default_timezone,default_currency,status,created_by)
  VALUES('QA_BRANCH_'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12)),
    'QA Branch Client','Africa/Cairo','EGP','active',v_owner)
  RETURNING id INTO v_client;

  v_project:=(public.count_ensure_client_workspace(v_client)->>'project_id')::uuid;
  IF v_project IS NULL THEN RAISE EXCEPTION 'ASSERTION_FAILED: client workspace missing'; END IF;

  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project,NULL,'branch','QA-BR-A','Carrefour City Centre Alexandria',0)
  RETURNING id INTO v_branch_a;

  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project,v_branch_a,'store','QA-SITE-A','Sales Floor',1)
  RETURNING id INTO v_site_a;

  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project,NULL,'branch','QA-BR-B','Carrefour Smouha',2)
  RETURNING id INTO v_branch_b;

  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project,v_branch_b,'warehouse','QA-SITE-B','Back Warehouse',3)
  RETURNING id INTO v_site_b;

  INSERT INTO public.count_clients(code,name,default_timezone,default_currency,status,created_by)
  VALUES('QA_BRANCH_OTHER_'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12)),
    'QA Other Branch Client','Africa/Cairo','EGP','active',v_owner)
  RETURNING id INTO v_other_client;
  v_other_project:=(public.count_ensure_client_workspace(v_other_client)->>'project_id')::uuid;

  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_other_project,NULL,'branch','QA-BR-OTHER','Other Client Branch',0)
  RETURNING id INTO v_other_branch;

  BEGIN
    INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
    VALUES(v_project,NULL,'branch','QA-BR-DUP',' carrefour city centre alexandria ',4);
    RAISE EXCEPTION 'ASSERTION_FAILED: duplicate branch name was accepted';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;

  v_task:=public.count_create_task_for_client_v3(
    v_client,'QA City Centre Count',v_branch_a,now()+interval '1 day',
    ARRAY[]::uuid[],ARRAY[]::uuid[],NULL,'full_inventory',NULL,'Africa/Cairo',
    3::smallint,'mixed',false,true,false,false,NULL,v_site_a
  );
  v_session:=(v_task->>'session_id')::uuid;
  IF v_session IS NULL OR (v_task->>'branch_location_id')::uuid IS DISTINCT FROM v_branch_a
     OR (v_task->>'site_location_id')::uuid IS DISTINCT FROM v_site_a THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: selected branch/site did not bind to task';
  END IF;

  SELECT site_location_id INTO v_saved_site
  FROM public.count_sessions WHERE id=v_session AND project_id=v_project;
  IF v_saved_site IS DISTINCT FROM v_site_a THEN RAISE EXCEPTION 'ASSERTION_FAILED: site not persisted'; END IF;

  BEGIN
    PERFORM public.count_create_task_for_client_v3(
      v_client,'QA Wrong Site Count',v_branch_a,now()+interval '2 days',
      ARRAY[]::uuid[],ARRAY[]::uuid[],NULL,'full_inventory',NULL,'Africa/Cairo',
      3::smallint,'mixed',false,true,false,false,NULL,v_site_b
    );
    RAISE EXCEPTION 'ASSERTION_FAILED: site from another branch was accepted';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error=MESSAGE_TEXT;
    IF v_error NOT LIKE '%SITE_NOT_IN_SELECTED_BRANCH%' THEN RAISE; END IF;
  END;

  BEGIN
    PERFORM public.count_create_task_for_client_v3(
      v_client,'QA Wrong Client Branch Count',v_other_branch,now()+interval '3 days',
      ARRAY[]::uuid[],ARRAY[]::uuid[],NULL,'full_inventory',NULL,'Africa/Cairo',
      3::smallint,'mixed',false,true,false,false,NULL,NULL
    );
    RAISE EXCEPTION 'ASSERTION_FAILED: branch from another client was accepted';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error=MESSAGE_TEXT;
    IF v_error NOT LIKE '%BRANCH_NOT_FOUND_OR_NOT_IN_CLIENT%' THEN RAISE; END IF;
  END;

  SELECT count(*)::integer INTO v_sessions FROM public.count_sessions WHERE project_id=v_project;
  IF v_sessions<>1 THEN RAISE EXCEPTION 'ASSERTION_FAILED: invalid task was not rolled back'; END IF;
END;
$e2e$;

SELECT 'PASS' AS result,
  'unique branch identity; client workspace hierarchy; UUID branch/site persisted; cross-branch and cross-client selection rejected atomically' AS assertions,
  (SELECT count(*) FROM public.count_clients WHERE code LIKE 'QA_BRANCH_%') AS qa_rows_inside_transaction;
ROLLBACK;

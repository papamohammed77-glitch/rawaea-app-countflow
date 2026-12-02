-- Verify deletion of an empty client workspace does not fail its AFTER DELETE audit trigger.
-- The whole fixture is transaction-scoped and always rolled back.
BEGIN;
DO $e2e$
DECLARE
  v_owner uuid;
  v_client uuid;
  v_project uuid;
  v_deleted integer;
BEGIN
  SELECT id INTO v_owner FROM auth.users
  WHERE lower(email)='owner@rawaea.com' AND email_confirmed_at IS NOT NULL
  ORDER BY created_at LIMIT 1;
  IF v_owner IS NULL THEN RAISE EXCEPTION 'ASSERTION_FAILED: confirmed Owner missing'; END IF;

  PERFORM set_config('request.jwt.claim.sub',v_owner::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',v_owner::text,'role','authenticated','email','owner@rawaea.com')::text,true);

  INSERT INTO public.count_clients(code,name,default_timezone,default_currency,status,created_by)
  VALUES('QA_PROJECT_DELETE_'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,10)),
    'QA Project Delete Audit','Africa/Cairo','EGP','active',v_owner)
  RETURNING id INTO v_client;

  v_project:=(public.count_ensure_client_workspace(v_client)->>'project_id')::uuid;
  IF v_project IS NULL THEN RAISE EXCEPTION 'ASSERTION_FAILED: workspace missing'; END IF;

  DELETE FROM public.count_members WHERE project_id=v_project;
  DELETE FROM public.count_projects WHERE id=v_project AND client_id=v_client;
  GET DIAGNOSTICS v_deleted=ROW_COUNT;
  IF v_deleted<>1 THEN RAISE EXCEPTION 'ASSERTION_FAILED: workspace delete did not affect exactly one row'; END IF;

  IF EXISTS(SELECT 1 FROM public.count_audit_log WHERE project_id=v_project) THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: project-scoped audit rows survived project cascade';
  END IF;

  DELETE FROM public.count_clients WHERE id=v_client;
  GET DIAGNOSTICS v_deleted=ROW_COUNT;
  IF v_deleted<>1 THEN RAISE EXCEPTION 'ASSERTION_FAILED: client cleanup failed'; END IF;
END;
$e2e$;

SELECT 'PASS' AS result,'empty workspace and client deleted without an orphaned project audit row' AS assertions;
ROLLBACK;

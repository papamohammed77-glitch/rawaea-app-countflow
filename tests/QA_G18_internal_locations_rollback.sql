-- QA_G18_INTERNAL_LOCATIONS_ROLLBACK.sql
-- Staging Golden QA: hierarchy + project-code uniqueness + location variance contract.
-- All fixture writes are scoped to one branch and rolled back in the same transaction.
BEGIN;
DO $qa$
DECLARE
  v_branch_id uuid;
  v_project_id uuid;
  v_store_id uuid;
  v_rack_id uuid;
  v_shelf_id uuid;
  v_bin_id uuid;
  v_prefix text := 'QA_G18_'||to_char(clock_timestamp(),'YYYYMMDDHH24MISSMS')||'_';
  v_path_count integer;
  v_duplicate_rejected boolean := false;
  v_insert_policy boolean;
  v_update_policy boolean;
  v_delete_policy boolean;
  v_read_policy boolean;
BEGIN
  SELECT l.id,l.project_id INTO v_branch_id,v_project_id
  FROM public.count_locations l
  WHERE l.location_type='branch'
  ORDER BY l.created_at,l.id
  LIMIT 1;
  IF v_branch_id IS NULL THEN RAISE EXCEPTION 'QA_G18_REQUIRES_BRANCH_FIXTURE'; END IF;

  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project_id,v_branch_id,'store',v_prefix||'STORE','QA G18 Store',910001)
  RETURNING id INTO v_store_id;
  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project_id,v_store_id,'rack',v_prefix||'RACK','QA G18 Rack',910002)
  RETURNING id INTO v_rack_id;
  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project_id,v_rack_id,'shelf',v_prefix||'SHELF','QA G18 Shelf',910003)
  RETURNING id INTO v_shelf_id;
  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project_id,v_shelf_id,'bin',v_prefix||'BIN','QA G18 Bin',910004)
  RETURNING id INTO v_bin_id;

  WITH RECURSIVE path(id,parent_id,depth,visited) AS (
    SELECT id,parent_id,1,ARRAY[id]::uuid[] FROM public.count_locations WHERE id=v_bin_id
    UNION ALL
    SELECT parent.id,parent.parent_id,path.depth+1,path.visited||parent.id
    FROM path JOIN public.count_locations parent ON parent.id=path.parent_id
    WHERE NOT parent.id=ANY(path.visited) AND path.depth<20
  )
  SELECT count(*) INTO v_path_count FROM path
  WHERE id IN (v_store_id,v_rack_id,v_shelf_id,v_bin_id);
  IF v_path_count<>4 THEN RAISE EXCEPTION 'QA_G18_HIERARCHY_PATH_INVALID: %',v_path_count; END IF;

  BEGIN
    INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
    VALUES(v_project_id,v_shelf_id,'bin',v_prefix||'BIN','QA G18 Duplicate Bin',910005);
  EXCEPTION WHEN unique_violation THEN
    v_duplicate_rejected := true;
  END;
  IF NOT v_duplicate_rejected THEN RAISE EXCEPTION 'QA_G18_DUPLICATE_PROJECT_CODE_NOT_REJECTED'; END IF;

  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='count_entries' AND column_name='location_id')
    THEN RAISE EXCEPTION 'QA_G18_COUNT_ENTRIES_LOCATION_ID_MISSING'; END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='count_expected_balances' AND column_name='location_id')
    THEN RAISE EXCEPTION 'QA_G18_EXPECTED_BALANCES_LOCATION_ID_MISSING'; END IF;

  SELECT EXISTS(SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='count_locations' AND policyname='count_locations_insert'),
         EXISTS(SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='count_locations' AND policyname='count_locations_update'),
         EXISTS(SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='count_locations' AND policyname='count_locations_delete'),
         EXISTS(SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='count_locations' AND policyname='count_locations_read')
  INTO v_insert_policy,v_update_policy,v_delete_policy,v_read_policy;
  IF NOT (v_insert_policy AND v_update_policy AND v_delete_policy AND v_read_policy)
    THEN RAISE EXCEPTION 'QA_G18_LOCATION_RLS_POLICY_SET_INCOMPLETE'; END IF;
  IF NOT (SELECT relrowsecurity FROM pg_class WHERE oid='public.count_locations'::regclass)
    THEN RAISE EXCEPTION 'QA_G18_LOCATION_RLS_DISABLED'; END IF;

  DELETE FROM public.count_locations WHERE id=v_bin_id;
  DELETE FROM public.count_locations WHERE id=v_shelf_id;
  DELETE FROM public.count_locations WHERE id=v_rack_id;
  DELETE FROM public.count_locations WHERE id=v_store_id;
  IF EXISTS (SELECT 1 FROM public.count_locations WHERE code LIKE v_prefix||'%')
    THEN RAISE EXCEPTION 'QA_G18_RESIDUAL_ROWS_NOT_ZERO'; END IF;
END;
$qa$;

SELECT
  'PASS' AS qa_status,
  (SELECT count(*)::integer FROM public.count_locations WHERE code LIKE 'QA_G18_%') AS qa_g18_residual_rows,
  (SELECT relrowsecurity FROM pg_class WHERE oid='public.count_locations'::regclass) AS rls_enabled,
  EXISTS(SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='count_entries' AND column_name='location_id') AS count_entries_location_id,
  EXISTS(SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='count_expected_balances' AND column_name='location_id') AS expected_balances_location_id;
ROLLBACK;
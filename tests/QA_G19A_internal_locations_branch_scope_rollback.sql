-- QA_G19A_INTERNAL_LOCATIONS_BRANCH_SCOPE_ROLLBACK.sql
-- Staging Golden QA: branch-bound hierarchy, cross-branch isolation and RLS protection.
-- All QA_G19A_ rows are removed within the transaction; final ROLLBACK is mandatory.
BEGIN;
DO $qa$
DECLARE
  v_project_id uuid;
  v_branch_id uuid;
  v_other_branch_id uuid;
  v_store_id uuid;
  v_shelf_id uuid;
  v_bin_id uuid;
  v_other_store_id uuid;
  v_prefix text := 'QA_G19A_'||to_char(clock_timestamp(),'YYYYMMDDHH24MISSMS')||'_';
  v_count integer;
  v_rls boolean;
BEGIN
  SELECT l.project_id,l.id INTO v_project_id,v_branch_id
  FROM public.count_locations l
  WHERE l.location_type='branch'
    AND NOT EXISTS (
      SELECT 1 FROM public.count_locations child
      WHERE child.project_id=l.project_id AND child.parent_id=l.id
    )
  ORDER BY l.created_at,l.id
  LIMIT 1;
  IF v_project_id IS NULL OR v_branch_id IS NULL THEN
    RAISE EXCEPTION 'QA_G19A_REQUIRES_EXISTING_BRANCH';
  END IF;

  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project_id,v_branch_id,'store',v_prefix||'STORE','QA G19A Store',920001)
  RETURNING id INTO v_store_id;
  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project_id,v_store_id,'shelf',v_prefix||'SHELF','QA G19A Shelf',920002)
  RETURNING id INTO v_shelf_id;
  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project_id,v_shelf_id,'bin',v_prefix||'BIN','QA G19A Bin',920003)
  RETURNING id INTO v_bin_id;

  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project_id,NULL,'branch',v_prefix||'OTHER_BRANCH','QA G19A Other Branch',920004)
  RETURNING id INTO v_other_branch_id;
  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name,sort_order)
  VALUES(v_project_id,v_other_branch_id,'warehouse',v_prefix||'OTHER_STORE','QA G19A Other Warehouse',920005)
  RETURNING id INTO v_other_store_id;

  WITH RECURSIVE scoped(id,parent_id,visited) AS (
    SELECT l.id,l.parent_id,ARRAY[l.id]::uuid[]
    FROM public.count_locations l
    WHERE l.id=v_branch_id AND l.project_id=v_project_id AND l.location_type='branch'
    UNION ALL
    SELECT child.id,child.parent_id,scoped.visited||child.id
    FROM public.count_locations child
    JOIN scoped ON child.parent_id=scoped.id
    WHERE child.project_id=v_project_id AND NOT child.id=ANY(scoped.visited)
  )
  SELECT count(*) INTO v_count FROM scoped;
  IF v_count<>4 THEN RAISE EXCEPTION 'QA_G19A_EXPECTED_BRANCH_SUBTREE_4_GOT_%',v_count; END IF;

  IF NOT EXISTS(SELECT 1 FROM public.count_locations WHERE id=v_shelf_id AND parent_id=v_store_id AND project_id=v_project_id AND location_type='shelf') THEN
    RAISE EXCEPTION 'QA_G19A_SHELF_NOT_UNDER_OPERATION_BRANCH';
  END IF;
  IF NOT EXISTS(SELECT 1 FROM public.count_locations WHERE id=v_bin_id AND parent_id=v_shelf_id AND project_id=v_project_id AND location_type='bin') THEN
    RAISE EXCEPTION 'QA_G19A_BIN_HIERARCHY_INVALID';
  END IF;
  IF EXISTS (
    WITH RECURSIVE scoped(id,parent_id,visited) AS (
      SELECT l.id,l.parent_id,ARRAY[l.id]::uuid[]
      FROM public.count_locations l
      WHERE l.id=v_branch_id AND l.project_id=v_project_id AND l.location_type='branch'
      UNION ALL
      SELECT child.id,child.parent_id,scoped.visited||child.id
      FROM public.count_locations child
      JOIN scoped ON child.parent_id=scoped.id
      WHERE child.project_id=v_project_id AND NOT child.id=ANY(scoped.visited)
    )
    SELECT 1 FROM scoped WHERE id IN (v_other_branch_id,v_other_store_id)
  ) THEN RAISE EXCEPTION 'QA_G19A_OTHER_BRANCH_LEAKED_INTO_SELECTED_TREE'; END IF;

  SELECT relrowsecurity INTO v_rls FROM pg_class WHERE oid='public.count_locations'::regclass;
  IF v_rls IS DISTINCT FROM true THEN RAISE EXCEPTION 'QA_G19A_LOCATION_RLS_DISABLED'; END IF;
  IF NOT EXISTS(SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='count_locations' AND policyname='count_locations_insert' AND with_check ILIKE '%location.manage%')
    THEN RAISE EXCEPTION 'QA_G19A_LOCATION_INSERT_PERMISSION_GATE_MISSING'; END IF;
  IF NOT EXISTS(SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='count_locations' AND policyname='count_locations_update' AND with_check ILIKE '%location.manage%')
    THEN RAISE EXCEPTION 'QA_G19A_LOCATION_UPDATE_PERMISSION_GATE_MISSING'; END IF;

  DELETE FROM public.count_locations WHERE id=v_bin_id;
  DELETE FROM public.count_locations WHERE id=v_shelf_id;
  DELETE FROM public.count_locations WHERE id=v_store_id;
  DELETE FROM public.count_locations WHERE id=v_other_store_id;
  DELETE FROM public.count_locations WHERE id=v_other_branch_id;
  IF EXISTS(SELECT 1 FROM public.count_locations WHERE code LIKE v_prefix||'%')
    THEN RAISE EXCEPTION 'QA_G19A_RESIDUAL_ROWS_NOT_ZERO'; END IF;
END;
$qa$;

SELECT
  'PASS' AS qa_status,
  (SELECT count(*)::integer FROM public.count_locations WHERE code LIKE 'QA_G19A_%') AS qa_g19a_residual_rows,
  (SELECT relrowsecurity FROM pg_class WHERE oid='public.count_locations'::regclass) AS rls_enabled,
  EXISTS(SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='count_locations' AND column_name='parent_id') AS parent_hierarchy_unchanged;
ROLLBACK;

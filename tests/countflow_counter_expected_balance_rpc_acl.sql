-- Read-only verification of CountFlow G20 Blind Count ACLs.
DO $verification$
DECLARE
  v_public_expected oid := to_regprocedure('public.count_get_counter_expected_balance(uuid,uuid,uuid,text)');
  v_private_expected oid := to_regprocedure('counting_private.count_get_counter_expected_balance_impl(uuid,uuid,uuid,text)');
  v_public_export oid := to_regprocedure('public.count_owner_export_project_catalog_page(uuid,integer,integer)');
  v_private_export oid := to_regprocedure('counting_private.count_owner_export_project_catalog_page_impl(uuid,integer,integer)');
  v_public_expected_definer boolean;
  v_private_expected_definer boolean;
  v_public_export_definer boolean;
  v_private_export_definer boolean;
  v_public_config text[];
  v_private_config text[];
BEGIN
  IF v_public_expected IS NULL OR v_private_expected IS NULL
     OR v_public_export IS NULL OR v_private_export IS NULL THEN
    RAISE EXCEPTION 'G20_BLIND_COUNT_ROUTINE_MISSING';
  END IF;
  SELECT prosecdef,proconfig INTO v_public_expected_definer,v_public_config
  FROM pg_proc WHERE oid=v_public_expected;
  SELECT prosecdef,proconfig INTO v_private_expected_definer,v_private_config
  FROM pg_proc WHERE oid=v_private_expected;
  SELECT prosecdef INTO v_public_export_definer FROM pg_proc WHERE oid=v_public_export;
  SELECT prosecdef INTO v_private_export_definer FROM pg_proc WHERE oid=v_private_export;
  IF v_public_expected_definer IS TRUE OR v_private_expected_definer IS NOT TRUE THEN
    RAISE EXCEPTION 'G20_EXPECTED_ROUTINE_SECURITY_BOUNDARY_CHANGED';
  END IF;
  IF NOT (coalesce(v_public_config,ARRAY[]::text[]) @> ARRAY['search_path=""'])
     OR NOT (coalesce(v_private_config,ARRAY[]::text[]) @> ARRAY['search_path=""']) THEN
    RAISE EXCEPTION 'G20_EXPECTED_ROUTINE_SEARCH_PATH_NOT_EMPTY';
  END IF;
  IF has_function_privilege('anon',v_public_expected,'EXECUTE')
     OR has_function_privilege('authenticated',v_public_expected,'EXECUTE')
     OR has_function_privilege('service_role',v_public_expected,'EXECUTE')
     OR has_function_privilege('anon',v_private_expected,'EXECUTE')
     OR has_function_privilege('authenticated',v_private_expected,'EXECUTE')
     OR has_function_privilege('service_role',v_private_expected,'EXECUTE') THEN
    RAISE EXCEPTION 'G20_COUNTER_EXPECTED_RPC_STILL_EXECUTABLE';
  END IF;
  IF has_table_privilege('anon','public.count_products','SELECT')
     OR has_table_privilege('authenticated','public.count_products','SELECT')
     OR has_column_privilege('authenticated','public.count_products','expected_qty','SELECT') THEN
    RAISE EXCEPTION 'G20_PRODUCT_EXPECTED_COLUMN_STILL_READABLE';
  END IF;
  IF NOT has_column_privilege('authenticated','public.count_products','id','SELECT')
     OR NOT has_column_privilege('authenticated','public.count_products','base_unit','SELECT')
     OR NOT has_column_privilege('authenticated','public.count_products','units','SELECT') THEN
    RAISE EXCEPTION 'G20_SAFE_PRODUCT_METADATA_COLUMNS_NOT_GRANTED';
  END IF;
  IF has_table_privilege('anon','public.count_expected_balances','SELECT')
     OR NOT has_table_privilege('authenticated','public.count_expected_balances','SELECT') THEN
    RAISE EXCEPTION 'G20_EXPECTED_BALANCE_TABLE_GRANT_CHANGED';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public' AND tablename='count_expected_balances'
      AND policyname='count_expected_read' AND cmd='SELECT'
      AND qual LIKE '%is_platform_owner()%' AND qual LIKE '%is_supervisor(project_id)%'
  ) THEN
    RAISE EXCEPTION 'G20_EXPECTED_BALANCE_RLS_POLICY_MISSING';
  END IF;
  IF v_public_export_definer IS TRUE OR v_private_export_definer IS NOT TRUE THEN
    RAISE EXCEPTION 'G20_OWNER_EXPORT_SECURITY_BOUNDARY_CHANGED';
  END IF;
  IF has_function_privilege('anon',v_public_export,'EXECUTE')
     OR NOT has_function_privilege('authenticated',v_public_export,'EXECUTE')
     OR has_function_privilege('anon',v_private_export,'EXECUTE')
     OR NOT has_function_privilege('authenticated',v_private_export,'EXECUTE') THEN
    RAISE EXCEPTION 'G20_OWNER_EXPORT_EXECUTE_ACL_INVALID';
  END IF;
  IF NOT has_schema_privilege('authenticated','counting_private','USAGE')
     OR has_schema_privilege('anon','counting_private','USAGE') THEN
    RAISE EXCEPTION 'G20_PRIVATE_SCHEMA_USAGE_CHANGED';
  END IF;
END;
$verification$;

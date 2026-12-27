-- Read-only verification of the CountFlow Counter expected-balance RPC boundary.
DO $verification$
DECLARE
  v_public_oid oid := to_regprocedure('public.count_get_counter_expected_balance(uuid,uuid,uuid,text)');
  v_private_oid oid := to_regprocedure('counting_private.count_get_counter_expected_balance_impl(uuid,uuid,uuid,text)');
  v_public_definer boolean;
  v_private_definer boolean;
  v_public_config text[];
  v_private_config text[];
BEGIN
  IF v_public_oid IS NULL OR v_private_oid IS NULL THEN
    RAISE EXCEPTION 'COUNTER_EXPECTED_BALANCE_RPC_MISSING';
  END IF;

  SELECT prosecdef, proconfig INTO v_public_definer, v_public_config
  FROM pg_proc WHERE oid = v_public_oid;
  SELECT prosecdef, proconfig INTO v_private_definer, v_private_config
  FROM pg_proc WHERE oid = v_private_oid;

  IF v_public_definer IS TRUE OR v_private_definer IS NOT TRUE THEN
    RAISE EXCEPTION 'COUNTER_EXPECTED_BALANCE_DEFINER_BOUNDARY_INVALID';
  END IF;
  IF NOT (coalesce(v_public_config, ARRAY[]::text[]) @> ARRAY['search_path=""'])
     OR NOT (coalesce(v_private_config, ARRAY[]::text[]) @> ARRAY['search_path=""']) THEN
    RAISE EXCEPTION 'COUNTER_EXPECTED_BALANCE_SEARCH_PATH_NOT_EMPTY';
  END IF;

  IF has_function_privilege('anon', v_public_oid, 'EXECUTE')
     OR NOT has_function_privilege('authenticated', v_public_oid, 'EXECUTE')
     OR has_function_privilege('service_role', v_public_oid, 'EXECUTE') THEN
    RAISE EXCEPTION 'COUNTER_EXPECTED_BALANCE_PUBLIC_RPC_ACL_INVALID';
  END IF;

  IF has_function_privilege('anon', v_private_oid, 'EXECUTE')
     OR NOT has_function_privilege('authenticated', v_private_oid, 'EXECUTE')
     OR has_function_privilege('service_role', v_private_oid, 'EXECUTE') THEN
    RAISE EXCEPTION 'COUNTER_EXPECTED_BALANCE_PRIVATE_RPC_ACL_INVALID';
  END IF;

  IF NOT has_schema_privilege('authenticated', 'counting_private', 'USAGE')
     OR has_schema_privilege('anon', 'counting_private', 'USAGE') THEN
    RAISE EXCEPTION 'COUNTER_EXPECTED_BALANCE_PRIVATE_SCHEMA_USAGE_INVALID';
  END IF;

  IF has_table_privilege('anon', 'public.count_expected_balances', 'SELECT')
     OR NOT has_table_privilege('authenticated', 'public.count_expected_balances', 'SELECT') THEN
    RAISE EXCEPTION 'COUNTER_EXPECTED_BALANCE_TABLE_ACL_CHANGED';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'count_expected_balances'
      AND policyname = 'count_expected_read'
      AND cmd = 'SELECT'
      AND qual LIKE '%is_platform_owner()%'
      AND qual LIKE '%is_supervisor(project_id)%'
  ) THEN
    RAISE EXCEPTION 'COUNTER_EXPECTED_BALANCE_RLS_POLICY_MISSING';
  END IF;
END;
$verification$;

-- Read-only guard for the whole-session Counter cart aggregate RPC.
DO $verification$
DECLARE
  v_oid oid := to_regprocedure('public.count_get_counter_cart_totals(uuid,text)');
  v_definer boolean;
  v_config text[];
  v_definition text;
BEGIN
  IF v_oid IS NULL THEN
    RAISE EXCEPTION 'COUNTER_CART_TOTALS_RPC_MISSING';
  END IF;
  SELECT prosecdef, proconfig INTO v_definer, v_config FROM pg_proc WHERE oid = v_oid;
  v_definition := pg_get_functiondef(v_oid);
  IF v_definer IS TRUE THEN
    RAISE EXCEPTION 'COUNTER_CART_TOTALS_MUST_BE_INVOKER';
  END IF;
  IF NOT (coalesce(v_config, ARRAY[]::text[]) @> ARRAY['search_path=""']) THEN
    RAISE EXCEPTION 'COUNTER_CART_TOTALS_SEARCH_PATH_NOT_EMPTY';
  END IF;
  IF has_function_privilege('anon', v_oid, 'EXECUTE')
     OR NOT has_function_privilege('authenticated', v_oid, 'EXECUTE')
     OR has_function_privilege('service_role', v_oid, 'EXECUTE') THEN
    RAISE EXCEPTION 'COUNTER_CART_TOTALS_ACL_INVALID';
  END IF;
  IF position('sum(e.base_quantity)' in lower(v_definition)) = 0
     OR position('p.base_unit' in lower(v_definition)) = 0
     OR position('group by p.base_unit' in lower(v_definition)) = 0 THEN
    RAISE EXCEPTION 'COUNTER_CART_TOTALS_NOT_BASE_UNIT_NORMALIZED';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'count_entries'
      AND policyname = 'count_entries_read'
      AND cmd = 'SELECT'
      AND qual LIKE '%auth.uid()%'
  ) THEN
    RAISE EXCEPTION 'COUNTER_CART_TOTALS_ENTRY_RLS_MISSING';
  END IF;
END;
$verification$;

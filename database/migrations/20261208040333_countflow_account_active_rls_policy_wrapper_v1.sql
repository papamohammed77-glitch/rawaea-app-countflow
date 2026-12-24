-- CountFlow: use the authenticated-user wrapper in RLS policies.
-- Keep the arbitrary-user-id helper private; preserve every other policy predicate.
DO $migration$
DECLARE
  v_row record;
  v_using text;
  v_check text;
  v_replaced integer := 0;
  v_expected constant integer := 7;
  v_old_helper constant text := 'counting_private.is_countflow_account_active(';
  v_my_helper constant text := 'counting_private.is_my_countflow_account_active()';
BEGIN
  IF NOT has_schema_privilege('authenticated', 'counting_private', 'USAGE') THEN
    RAISE EXCEPTION 'COUNTFLOW_ACCOUNT_HELPER_SCHEMA_USAGE_MISSING';
  END IF;
  IF NOT has_function_privilege('authenticated', 'counting_private.is_my_countflow_account_active()', 'EXECUTE') THEN
    RAISE EXCEPTION 'COUNTFLOW_CURRENT_USER_HELPER_EXECUTE_MISSING';
  END IF;
  IF has_function_privilege('anon', 'counting_private.is_my_countflow_account_active()', 'EXECUTE') THEN
    RAISE EXCEPTION 'COUNTFLOW_CURRENT_USER_HELPER_EXPOSED_TO_ANON';
  END IF;
  IF has_function_privilege('authenticated', 'counting_private.is_countflow_account_active(uuid)', 'EXECUTE')
     OR has_function_privilege('anon', 'counting_private.is_countflow_account_active(uuid)', 'EXECUTE') THEN
    RAISE EXCEPTION 'COUNTFLOW_GENERIC_ACCOUNT_HELPER_MUST_REMAIN_PRIVATE';
  END IF;

  FOR v_row IN
    SELECT expected.schemaname, expected.tablename, expected.policyname,
           p.qual, p.with_check
    FROM (VALUES
      ('public',  'count_products',    'count_products_read'),
      ('public',  'count_sessions',    'count_sessions_read'),
      ('public',  'count_shelf_images','count_shelf_images_insert'),
      ('public',  'count_shelf_images','count_shelf_images_read'),
      ('storage', 'objects',           'shelf_images_counter_delete_unregistered_own'),
      ('storage', 'objects',           'shelf_images_counter_read'),
      ('storage', 'objects',           'shelf_images_counter_upload')
    ) AS expected(schemaname, tablename, policyname)
    JOIN pg_policies p
      ON p.schemaname = expected.schemaname
     AND p.tablename = expected.tablename
     AND p.policyname = expected.policyname
  LOOP
    IF position(v_old_helper IN coalesce(v_row.qual, '') || ' ' || coalesce(v_row.with_check, '')) = 0 THEN
      RAISE EXCEPTION 'COUNTFLOW_EXPECTED_PRIVATE_HELPER_NOT_FOUND_IN_POLICY %.%.%',
        v_row.schemaname, v_row.tablename, v_row.policyname;
    END IF;

    v_using := CASE WHEN v_row.qual IS NULL THEN NULL ELSE
      replace(
        replace(
          v_row.qual,
          'counting_private.is_countflow_account_active(m.user_id)',
          v_my_helper
        ),
        'counting_private.is_countflow_account_active(( SELECT auth.uid() AS uid))',
        v_my_helper
      )
    END;
    v_check := CASE WHEN v_row.with_check IS NULL THEN NULL ELSE
      replace(
        replace(
          v_row.with_check,
          'counting_private.is_countflow_account_active(m.user_id)',
          v_my_helper
        ),
        'counting_private.is_countflow_account_active(( SELECT auth.uid() AS uid))',
        v_my_helper
      )
    END;

    IF position(v_old_helper IN coalesce(v_using, '') || ' ' || coalesce(v_check, '')) > 0 THEN
      RAISE EXCEPTION 'COUNTFLOW_POLICY_HELPER_REPLACEMENT_INCOMPLETE %.%.%',
        v_row.schemaname, v_row.tablename, v_row.policyname;
    END IF;
    IF position(v_my_helper IN coalesce(v_using, '') || ' ' || coalesce(v_check, '')) = 0 THEN
      RAISE EXCEPTION 'COUNTFLOW_POLICY_WRAPPER_MISSING %.%.%',
        v_row.schemaname, v_row.tablename, v_row.policyname;
    END IF;

    EXECUTE format(
      'ALTER POLICY %I ON %I.%I%s%s',
      v_row.policyname,
      v_row.schemaname,
      v_row.tablename,
      CASE WHEN v_using IS NULL THEN '' ELSE format(' USING (%s)', v_using) END,
      CASE WHEN v_check IS NULL THEN '' ELSE format(' WITH CHECK (%s)', v_check) END
    );
    v_replaced := v_replaced + 1;
  END LOOP;

  IF v_replaced <> v_expected THEN
    RAISE EXCEPTION 'COUNTFLOW_POLICY_SET_INCOMPLETE expected %, updated %', v_expected, v_replaced;
  END IF;

  IF EXISTS (
    SELECT 1
    FROM pg_policies p
    WHERE (p.schemaname, p.tablename, p.policyname) IN (
      ('public','count_products','count_products_read'),
      ('public','count_sessions','count_sessions_read'),
      ('public','count_shelf_images','count_shelf_images_insert'),
      ('public','count_shelf_images','count_shelf_images_read'),
      ('storage','objects','shelf_images_counter_delete_unregistered_own'),
      ('storage','objects','shelf_images_counter_read'),
      ('storage','objects','shelf_images_counter_upload')
    )
    AND position(v_old_helper IN coalesce(p.qual, '') || ' ' || coalesce(p.with_check, '')) > 0
  ) THEN
    RAISE EXCEPTION 'COUNTFLOW_POLICY_SET_STILL_REFERENCES_PRIVATE_GENERIC_HELPER';
  END IF;
END
$migration$;

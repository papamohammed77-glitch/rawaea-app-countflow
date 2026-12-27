-- Read-only verification of the CountFlow account-active RLS helper boundary.
DO $verify$
DECLARE v_count integer;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_policies p
  WHERE (p.schemaname,p.tablename,p.policyname) IN (
    ('public','count_products','count_products_read'),
    ('public','count_sessions','count_sessions_read'),
    ('public','count_shelf_images','count_shelf_images_insert'),
    ('public','count_shelf_images','count_shelf_images_read'),
    ('storage','objects','shelf_images_counter_delete_unregistered_own'),
    ('storage','objects','shelf_images_counter_read'),
    ('storage','objects','shelf_images_counter_upload')
  )
  AND position('counting_private.is_my_countflow_account_active()' IN coalesce(p.qual,'') || ' ' || coalesce(p.with_check,'')) > 0;
  IF v_count <> 7 THEN RAISE EXCEPTION 'COUNTFLOW_EXPECTED_SEVEN_WRAPPED_POLICIES_GOT_%',v_count; END IF;

  IF EXISTS (
    SELECT 1 FROM pg_policies p
    WHERE (p.schemaname,p.tablename,p.policyname) IN (
      ('public','count_products','count_products_read'),
      ('public','count_sessions','count_sessions_read'),
      ('public','count_shelf_images','count_shelf_images_insert'),
      ('public','count_shelf_images','count_shelf_images_read'),
      ('storage','objects','shelf_images_counter_delete_unregistered_own'),
      ('storage','objects','shelf_images_counter_read'),
      ('storage','objects','shelf_images_counter_upload')
    )
    AND position('counting_private.is_countflow_account_active(' IN coalesce(p.qual,'') || ' ' || coalesce(p.with_check,'')) > 0
  ) THEN RAISE EXCEPTION 'COUNTFLOW_GENERIC_HELPER_STILL_REFERENCED_BY_RLS'; END IF;

  IF NOT has_function_privilege('authenticated','counting_private.is_my_countflow_account_active()','EXECUTE')
     OR has_function_privilege('anon','counting_private.is_my_countflow_account_active()','EXECUTE')
     OR has_function_privilege('authenticated','counting_private.is_countflow_account_active(uuid)','EXECUTE')
     OR has_function_privilege('anon','counting_private.is_countflow_account_active(uuid)','EXECUTE')
     OR NOT has_schema_privilege('authenticated','counting_private','USAGE') THEN
    RAISE EXCEPTION 'COUNTFLOW_ACCOUNT_HELPER_ACL_BOUNDARY_MISMATCH';
  END IF;
END
$verify$;

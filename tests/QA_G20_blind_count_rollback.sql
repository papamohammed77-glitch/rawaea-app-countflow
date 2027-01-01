-- G20 Blind Count Golden QA. All fixture data is created inside BEGIN/ROLLBACK.
-- Verifies Counter column/RPC denial, Counter expected-balance RLS, and Owner-only export.
BEGIN;

DO $preflight$
BEGIN
  IF EXISTS (
    SELECT 1 FROM public.count_products
    WHERE id='f20b11d0-0000-4000-8000-000000000001'::uuid
       OR sku='QA_G20_BLIND_SKU' OR barcode='QA_G20_BLIND_BARCODE'
  ) OR EXISTS (
    SELECT 1 FROM public.count_expected_balances
    WHERE product_id='f20b11d0-0000-4000-8000-000000000001'::uuid
  ) THEN
    RAISE EXCEPTION 'QA_G20_BLIND_FIXTURE_ALREADY_EXISTS';
  END IF;
END
$preflight$;

SET LOCAL ROLE service_role;
SELECT set_config('request.jwt.claims',jsonb_build_object(
  'sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','role','authenticated'
)::text,true);
SELECT set_config('request.jwt.claim.sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',true);
SELECT set_config('request.jwt.claim.role','authenticated',true);

INSERT INTO public.count_products(
  id,project_id,sku,barcode,name,category,base_unit,units,expected_qty,is_active
)
VALUES(
  'f20b11d0-0000-4000-8000-000000000001'::uuid,
  '5086b36c-ee5d-44ae-83e0-50b76c26029a',
  'QA_G20_BLIND_SKU','QA_G20_BLIND_BARCODE','QA G20 Blind Count Product',
  'QA','pcs','[]'::jsonb,42,true
);

INSERT INTO public.count_expected_balances(
  project_id,session_id,product_id,location_id,expected_quantity,unit
)
VALUES(
  '5086b36c-ee5d-44ae-83e0-50b76c26029a',
  '53f08400-4f28-4b46-b767-ebf04eeeb58d',
  'f20b11d0-0000-4000-8000-000000000001'::uuid,
  '65457b2a-a5d5-4c41-90fa-358c21aaf2c1'::uuid,
  42,'pcs'
);

RESET ROLE;
SELECT set_config('request.jwt.claims',jsonb_build_object(
  'sub','d85a1474-888d-4e4e-883b-abe245ba7d7a','role','authenticated'
)::text,true);
SELECT set_config('request.jwt.claim.sub','d85a1474-888d-4e4e-883b-abe245ba7d7a',true);
SELECT set_config('request.jwt.claim.role','authenticated',true);
SET LOCAL ROLE authenticated;

DO $counter$
DECLARE
  v_product uuid := 'f20b11d0-0000-4000-8000-000000000001'::uuid;
  v_count bigint;
  v_expected numeric;
  v_column_denied boolean := false;
  v_public_rpc_denied boolean := false;
  v_private_rpc_denied boolean := false;
  v_owner_export_denied boolean := false;
BEGIN
  IF has_table_privilege('authenticated','public.count_products','SELECT')
     OR has_column_privilege('authenticated','public.count_products','expected_qty','SELECT')
     OR NOT has_column_privilege('authenticated','public.count_products','id','SELECT')
     OR NOT has_column_privilege('authenticated','public.count_products','units','SELECT') THEN
    RAISE EXCEPTION 'QA_G20_COUNTER_PRODUCT_COLUMN_ACL_FAILED';
  END IF;

  SELECT count(*) INTO v_count
  FROM public.count_products
  WHERE id=v_product AND project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a';
  IF v_count<>1 THEN
    RAISE EXCEPTION 'QA_G20_COUNTER_CANNOT_READ_SAFE_ASSIGNED_CATALOG_ROW: %',v_count;
  END IF;

  BEGIN
    EXECUTE format(
      'SELECT expected_qty FROM public.count_products WHERE id=%L',
      v_product
    ) INTO v_expected;
  EXCEPTION WHEN insufficient_privilege THEN
    v_column_denied := true;
  END;
  IF NOT v_column_denied THEN
    RAISE EXCEPTION 'QA_G20_COUNTER_DIRECT_EXPECTED_QTY_SELECT_SUCCEEDED';
  END IF;

  SELECT count(*) INTO v_count
  FROM public.count_expected_balances
  WHERE session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
    AND product_id=v_product;
  IF v_count<>0 THEN
    RAISE EXCEPTION 'QA_G20_COUNTER_EXPECTED_BALANCE_RLS_LEAKED: %',v_count;
  END IF;

  IF has_function_privilege('authenticated',
      'public.count_get_counter_expected_balance(uuid,uuid,uuid,text)','EXECUTE')
     OR has_function_privilege('authenticated',
      'counting_private.count_get_counter_expected_balance_impl(uuid,uuid,uuid,text)','EXECUTE') THEN
    RAISE EXCEPTION 'QA_G20_COUNTER_EXPECTED_RPC_PRIVILEGE_STILL_GRANTED';
  END IF;

  BEGIN
    EXECUTE format(
      'SELECT expected_quantity FROM public.count_get_counter_expected_balance(%L,%L,%L,%L)',
      '53f08400-4f28-4b46-b767-ebf04eeeb58d',v_product,
      '65457b2a-a5d5-4c41-90fa-358c21aaf2c1','QA_G20_DEVICE'
    ) INTO v_expected;
  EXCEPTION WHEN insufficient_privilege THEN
    v_public_rpc_denied := true;
  END;
  IF NOT v_public_rpc_denied THEN
    RAISE EXCEPTION 'QA_G20_COUNTER_PUBLIC_EXPECTED_RPC_CALL_SUCCEEDED';
  END IF;

  BEGIN
    EXECUTE format(
      'SELECT expected_quantity FROM counting_private.count_get_counter_expected_balance_impl(%L,%L,%L,%L)',
      '53f08400-4f28-4b46-b767-ebf04eeeb58d',v_product,
      '65457b2a-a5d5-4c41-90fa-358c21aaf2c1','QA_G20_DEVICE'
    ) INTO v_expected;
  EXCEPTION WHEN insufficient_privilege THEN
    v_private_rpc_denied := true;
  END;
  IF NOT v_private_rpc_denied THEN
    RAISE EXCEPTION 'QA_G20_COUNTER_PRIVATE_EXPECTED_RPC_CALL_SUCCEEDED';
  END IF;

  BEGIN
    EXECUTE format(
      'SELECT expected_qty FROM public.count_owner_export_project_catalog_page(%L,500,0) WHERE sku=%L',
      '5086b36c-ee5d-44ae-83e0-50b76c26029a','QA_G20_BLIND_SKU'
    ) INTO v_expected;
  EXCEPTION WHEN raise_exception THEN
    v_owner_export_denied := true;
  END;
  IF NOT v_owner_export_denied THEN
    RAISE EXCEPTION 'QA_G20_COUNTER_OWNER_EXPORT_AUTHORITY_NOT_ENFORCED';
  END IF;

  RAISE NOTICE 'QA_G20_COUNTER_BLIND_COUNT PASS: safe metadata visible; expected_qty, expected balances, expected RPCs and Owner export denied.';
END
$counter$;

SELECT set_config('request.jwt.claims',jsonb_build_object(
  'sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','role','authenticated'
)::text,true);
SELECT set_config('request.jwt.claim.sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',true);
SELECT set_config('request.jwt.claim.role','authenticated',true);

DO $owner$
DECLARE
  v_expected numeric;
  v_rows integer;
BEGIN
  SELECT count(*),max(x.expected_qty) INTO v_rows,v_expected
  FROM public.count_owner_export_project_catalog_page(
    '5086b36c-ee5d-44ae-83e0-50b76c26029a',500,0
  ) x
  WHERE x.sku='QA_G20_BLIND_SKU';
  IF v_rows<>1 OR v_expected<>42 THEN
    RAISE EXCEPTION 'QA_G20_OWNER_EXPORT_FAILED: rows %, expected %',v_rows,v_expected;
  END IF;
  RAISE NOTICE 'QA_G20_OWNER_EXPORT PASS: Owner-only export returned expected quantity.';
END
$owner$;

RESET ROLE;
ROLLBACK;

SELECT 'count_products' AS table_name,count(*)::bigint AS residual_rows
FROM public.count_products WHERE id='f20b11d0-0000-4000-8000-000000000001'::uuid
UNION ALL
SELECT 'count_expected_balances',count(*)::bigint
FROM public.count_expected_balances
WHERE product_id='f20b11d0-0000-4000-8000-000000000001'::uuid
UNION ALL
SELECT 'count_entries',count(*)::bigint
FROM public.count_entries WHERE device_id='QA_G20_DEVICE';

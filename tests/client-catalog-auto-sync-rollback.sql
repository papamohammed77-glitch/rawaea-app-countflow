-- E2E: barcode identity is global, client mappings are separate, and the first task
-- attaches all active mapped products to each client's workspace without inventing balances.
-- All fixture rows are rolled back at the end.
BEGIN;

DO $e2e$
DECLARE
  v_owner uuid;
  v_client_a uuid;
  v_client_b uuid;
  v_import_a jsonb;
  v_import_b jsonb;
  v_reimport_a jsonb;
  v_catalog_a uuid;
  v_catalog_b uuid;
  v_task_a jsonb;
  v_task_b jsonb;
  v_project_a uuid;
  v_project_b uuid;
  v_product_a uuid;
  v_product_b uuid;
  v_count_a integer;
  v_count_b integer;
  v_catalog_count integer;
  v_mapping_a integer;
  v_mapping_b integer;
  v_expected_null integer;
BEGIN
  SELECT id INTO v_owner
  FROM auth.users
  WHERE lower(email)='owner@rawaea.com'
    AND email_confirmed_at IS NOT NULL
  ORDER BY created_at
  LIMIT 1;
  IF v_owner IS NULL THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: confirmed platform Owner fixture missing';
  END IF;

  PERFORM set_config('request.jwt.claim.sub',v_owner::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',v_owner::text,'role','authenticated','email','owner@rawaea.com')::text,true);

  INSERT INTO public.count_clients(code,name,default_timezone,default_currency,status,created_by)
  VALUES('QA_SHARED_A_'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,8)),'QA Carrefour Client','Africa/Cairo','EGP','active',v_owner)
  RETURNING id INTO v_client_a;

  INSERT INTO public.count_clients(code,name,default_timezone,default_currency,status,created_by)
  VALUES('QA_SHARED_B_'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,8)),'QA Panda Client','Africa/Cairo','EGP','active',v_owner)
  RETURNING id INTO v_client_b;

  v_import_a:=public.count_upsert_items_chunk(v_client_a,jsonb_build_array(jsonb_build_object(
    'canonical_sku','QA-SHARED-ITEM-001','client_sku','CAR-001','barcode','4006381333931',
    'name','QA Shared Global Product','client_name_override','QA Carrefour Name',
    'base_unit','قطعة','unit_class','count','units','[]'::jsonb,'_row_number',2
  )));

  v_import_b:=public.count_upsert_items_chunk(v_client_b,jsonb_build_array(jsonb_build_object(
    'canonical_sku','QA-SHARED-ITEM-001','client_sku','PAN-001','barcode','4006381333931',
    'name','QA Shared Global Product','client_name_override','QA Panda Name',
    'base_unit','قطعة','unit_class','count','units','[]'::jsonb,'_row_number',2
  )));

  SELECT catalog_product_id INTO v_catalog_a FROM public.count_client_products WHERE client_id=v_client_a;
  SELECT catalog_product_id INTO v_catalog_b FROM public.count_client_products WHERE client_id=v_client_b;
  IF v_catalog_a IS NULL OR v_catalog_a IS DISTINCT FROM v_catalog_b THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: identical barcode did not reuse the same global identity';
  END IF;

  v_task_a:=public.count_create_task_for_client_v2(
    v_client_a,'QA Auto Link Task A','QA Branch A',now()+interval '1 day',
    ARRAY[]::uuid[],ARRAY[]::uuid[],NULL,'full_inventory',NULL,'Africa/Cairo',
    3::smallint,'mixed',false,true,false,false,NULL,NULL
  );
  v_task_b:=public.count_create_task_for_client_v2(
    v_client_b,'QA Auto Link Task B','QA Branch B',now()+interval '1 day',
    ARRAY[]::uuid[],ARRAY[]::uuid[],NULL,'full_inventory',NULL,'Africa/Cairo',
    3::smallint,'mixed',false,true,false,false,NULL,NULL
  );

  v_project_a:=(v_task_a->>'project_id')::uuid;
  v_project_b:=(v_task_b->>'project_id')::uuid;
  SELECT id INTO v_product_a FROM public.count_products WHERE project_id=v_project_a AND catalog_product_id=v_catalog_a;
  SELECT id INTO v_product_b FROM public.count_products WHERE project_id=v_project_b AND catalog_product_id=v_catalog_b;
  SELECT count(*)::integer INTO v_count_a FROM public.count_products WHERE project_id=v_project_a;
  SELECT count(*)::integer INTO v_count_b FROM public.count_products WHERE project_id=v_project_b;
  SELECT count(*)::integer INTO v_catalog_count FROM public.count_catalog_products WHERE id=v_catalog_a;
  SELECT count(*)::integer INTO v_mapping_a FROM public.count_client_products WHERE client_id=v_client_a AND catalog_product_id=v_catalog_a;
  SELECT count(*)::integer INTO v_mapping_b FROM public.count_client_products WHERE client_id=v_client_b AND catalog_product_id=v_catalog_b;
  SELECT count(*)::integer INTO v_expected_null FROM public.count_products WHERE id IN (v_product_a,v_product_b) AND expected_qty IS NULL;

  IF v_product_a IS NULL OR v_product_b IS NULL OR v_product_a=v_product_b
     OR v_count_a<>1 OR v_count_b<>1 OR v_catalog_count<>1
     OR v_mapping_a<>1 OR v_mapping_b<>1 OR v_expected_null<>2 THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: client workspaces were not independently linked without duplicate identity or fabricated balance';
  END IF;

  IF coalesce((v_task_a->>'client_products_attached')::integer,0)<>1
     OR coalesce((v_task_b->>'client_products_attached')::integer,0)<>1 THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: task result did not report the new product attachment';
  END IF;

  v_reimport_a:=public.count_upsert_items_chunk(v_client_a,jsonb_build_array(jsonb_build_object(
    'canonical_sku','QA-SHARED-ITEM-001','client_sku','CAR-001','barcode','4006381333931',
    'name','QA Shared Global Product','client_name_override','QA Carrefour Name',
    'base_unit','قطعة','unit_class','count','units','[]'::jsonb,'_row_number',3
  )));

  IF (SELECT count(*) FROM public.count_client_products WHERE client_id=v_client_a AND catalog_product_id=v_catalog_a)<>1 THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: re-import duplicated a client mapping';
  END IF;
END;
$e2e$;

SELECT
  'PASS' AS result,
  'same barcode reuses one catalog identity; client mappings remain separate; first task auto-attaches one operational item per client; expected quantity remains NULL; re-import is idempotent' AS assertions,
  (SELECT count(*) FROM public.count_clients WHERE code LIKE 'QA_SHARED_%') AS qa_clients_inside_transaction;

ROLLBACK;

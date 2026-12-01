-- CountFlow end-to-end 50,000-row institution item import and first-task sync.
-- Uses the exact bounded RPC contract called by the Items > Import button:
-- count_upsert_items_chunk(p_client_id, p_rows) with 500 rows per call.
-- Then creates two real task records through count_create_task_for_client_v2.
-- ALL fixtures are transaction-scoped. Never remove the final ROLLBACK.
BEGIN;
SET LOCAL statement_timeout='600s';
SET LOCAL lock_timeout='60s';

CREATE TEMP TABLE qa_client_catalog_50k_result(result jsonb) ON COMMIT DROP;

DO $e2e$
DECLARE
  v_owner uuid;
  v_client uuid;
  v_seed jsonb;
  v_sku_prefix text;
  v_client_sku_prefix text;
  v_barcode_prefix text;
  v_seed_sku text;
  v_seed_base text;
  v_seed_barcode text;
  v_seed_sum integer;
  v_rows jsonb;
  v_batch jsonb;
  v_offset integer;
  v_digit integer;
  v_barcode text;
  v_total_processed integer:=0;
  v_catalog_inserted integer:=0;
  v_catalog_matched integer:=0;
  v_client_inserted integer:=0;
  v_client_updated integer:=0;
  v_duplicates integer:=0;
  v_rejected integer:=0;
  v_catalog_count integer;
  v_mapping_count integer;
  v_task_one jsonb;
  v_task_two jsonb;
  v_project_one uuid;
  v_project_two uuid;
  v_project_products integer;
  v_project_null_balances integer;
  v_task_sessions integer;
BEGIN
  SELECT id INTO v_owner
  FROM auth.users
  WHERE lower(email)='owner@rawaea.com'
    AND email_confirmed_at IS NOT NULL
  ORDER BY created_at
  LIMIT 1;

  IF v_owner IS NULL THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: confirmed platform Owner is unavailable';
  END IF;

  PERFORM set_config('request.jwt.claim.sub',v_owner::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  PERFORM set_config(
    'request.jwt.claims',
    jsonb_build_object('sub',v_owner::text,'role','authenticated','aud','authenticated','email','owner@rawaea.com')::text,
    true
  );

  INSERT INTO public.count_clients(
    code,name,default_timezone,default_currency,status,created_by
  )
  VALUES(
    'QA_50K_'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12)),
    'QA 50K Carrefour Client','Africa/Cairo','EGP','active',v_owner
  )
  RETURNING id INTO v_client;

  -- A run-unique identity avoids collisions with concurrent operator imports or other QA runs.
  -- The same barcode is placed on the first source row, proving a true catalog match.
  v_sku_prefix:='QA50K-SKU-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,8))||'-';
  v_client_sku_prefix:='CAR-50K-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,8))||'-';
  v_barcode_prefix:=lpad(mod(abs(hashtextextended(gen_random_uuid()::text,0)),10000000)::text,7,'0');
  v_seed_sku:=v_sku_prefix||lpad('1',6,'0');
  v_seed_base:=v_barcode_prefix||lpad('1',5,'0');
  SELECT sum(substr(v_seed_base,pos,1)::integer * CASE WHEN mod(pos,2)=1 THEN 1 ELSE 3 END)::integer
  INTO v_seed_sum FROM generate_series(1,12) AS digits(pos);
  v_seed_barcode:=v_seed_base||(((10-mod(v_seed_sum,10))%10)::text);

  -- One known catalogue identity proves "match and link" rather than creating a duplicate.
  v_seed:=public.count_upsert_items_chunk(
    NULL,
    jsonb_build_array(jsonb_build_object(
      '_row_number',2,
      'canonical_sku',v_seed_sku,
      'barcode',v_seed_barcode,
      'name','QA 50K Existing Global Item',
      'category','QA 50K',
      'base_unit','قطعة',
      'unit_class','count',
      'units','[]'::jsonb
    ))
  );

  IF coalesce((v_seed->>'catalog_inserted')::integer,0)<>1
     OR coalesce((v_seed->>'rejected')::integer,0)<>0 THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: seed catalogue item was not created: %',v_seed;
  END IF;

  -- This is the same batch size accepted and emitted by the browser importer.
  FOR v_offset IN 0..49500 BY 500 LOOP
    SELECT jsonb_agg(jsonb_build_object(
      '_row_number',row_num+1,
      'canonical_sku',v_sku_prefix||lpad(row_num::text,6,'0'),
      'barcode',
        CASE WHEN row_num=1 THEN v_seed_barcode
        ELSE (
          SELECT base_code || (((10-mod(weighted_sum,10))%10)::text)
          FROM (
            SELECT v_barcode_prefix||lpad(row_num::text,5,'0') AS base_code
          ) barcode_base
          CROSS JOIN LATERAL (
            SELECT sum(
              substr(barcode_base.base_code,pos,1)::integer *
              CASE WHEN mod(pos,2)=1 THEN 1 ELSE 3 END
            )::integer AS weighted_sum
            FROM generate_series(1,12) AS digit(pos)
          ) barcode_sum
        )
        END,
      'name','QA 50K Imported Item '||lpad(row_num::text,6,'0'),
      'category','QA 50K',
      'base_unit','قطعة',
      'unit_class','count',
      'units','[]'::jsonb,
      'client_sku',v_client_sku_prefix||lpad(row_num::text,6,'0'),
      'client_name_override',CASE WHEN row_num=1 THEN 'QA Carrefour Existing Name' ELSE NULL END
    ) ORDER BY row_num)
    INTO v_rows
    FROM generate_series(v_offset+1,v_offset+500) AS rows(row_num);

    v_batch:=public.count_upsert_items_chunk(v_client,v_rows);

    v_total_processed:=v_total_processed+coalesce((v_batch->>'processed')::integer,0);
    v_catalog_inserted:=v_catalog_inserted+coalesce((v_batch->>'catalog_inserted')::integer,0);
    v_catalog_matched:=v_catalog_matched+coalesce((v_batch->>'catalog_matched')::integer,0);
    v_client_inserted:=v_client_inserted+coalesce((v_batch->>'client_inserted')::integer,0);
    v_client_updated:=v_client_updated+coalesce((v_batch->>'client_updated')::integer,0);
    v_duplicates:=v_duplicates+coalesce((v_batch->>'duplicates')::integer,0);
    v_rejected:=v_rejected+coalesce((v_batch->>'rejected')::integer,0);

    IF coalesce((v_batch->>'processed')::integer,0)<>500 THEN
      RAISE EXCEPTION 'ASSERTION_FAILED: import batch at offset % did not process 500 rows: %',v_offset,v_batch;
    END IF;
    IF coalesce((v_batch->>'rejected')::integer,0)<>0 THEN
      RAISE EXCEPTION 'ASSERTION_FAILED: import batch rejected rows at offset %: %',v_offset,v_batch;
    END IF;
  END LOOP;

  SELECT count(*)::integer INTO v_catalog_count
  FROM public.count_catalog_products
  WHERE canonical_sku LIKE v_sku_prefix||'%';

  SELECT count(*)::integer INTO v_mapping_count
  FROM public.count_client_products cp
  JOIN public.count_catalog_products c ON c.id=cp.catalog_product_id
  WHERE cp.client_id=v_client
    AND c.canonical_sku LIKE v_sku_prefix||'%';

  IF v_total_processed<>50000
     OR v_catalog_inserted<>49999
     OR v_catalog_matched<>1
     OR v_client_inserted<>50000
     OR v_client_updated<>0
     OR v_duplicates<>0
     OR v_rejected<>0
     OR v_catalog_count<>50000
     OR v_mapping_count<>50000 THEN
    RAISE EXCEPTION
      'ASSERTION_FAILED: real 50k import totals differ: processed %, inserted %, matched %, client links %, catalog rows %, mapping rows %, dup %, rejected %',
      v_total_processed,v_catalog_inserted,v_catalog_matched,v_client_inserted,
      v_catalog_count,v_mapping_count,v_duplicates,v_rejected;
  END IF;

  -- First task: the committed client list is attached to the persistent workspace once.
  v_task_one:=public.count_create_task_for_client_v2(
    v_client,'QA 50K First Task','QA 50K Branch A',now()+interval '1 day',
    ARRAY[]::uuid[],ARRAY[]::uuid[],NULL,'full_inventory',NULL,'Africa/Cairo',
    3::smallint,'mixed',false,true,false,false,NULL,NULL
  );
  v_project_one:=(v_task_one->>'project_id')::uuid;

  IF v_project_one IS NULL
     OR coalesce((v_task_one->>'client_products_available')::integer,0)<>50000
     OR coalesce((v_task_one->>'client_products_attached')::integer,0)<>50000 THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: first task did not attach the complete 50k client catalogue: %',v_task_one;
  END IF;

  SELECT count(*)::integer INTO v_project_products
  FROM public.count_products p
  JOIN public.count_client_products cp ON cp.id=p.client_product_id
  WHERE p.project_id=v_project_one
    AND cp.client_id=v_client
    AND cp.client_sku LIKE v_client_sku_prefix||'%' ;

  SELECT count(*)::integer INTO v_project_null_balances
  FROM public.count_products p
  JOIN public.count_client_products cp ON cp.id=p.client_product_id
  WHERE p.project_id=v_project_one
    AND cp.client_id=v_client
    AND cp.client_sku LIKE v_client_sku_prefix||'%' 
    AND p.expected_qty IS NULL;

  IF v_project_products<>50000 OR v_project_null_balances<>50000 THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: first task product materialization or NULL balances differ: %, %',
      v_project_products,v_project_null_balances;
  END IF;

  -- Second task for the same client must reuse the same 50k operational item set.
  v_task_two:=public.count_create_task_for_client_v2(
    v_client,'QA 50K Second Task','QA 50K Branch B',now()+interval '2 days',
    ARRAY[]::uuid[],ARRAY[]::uuid[],NULL,'cycle_count',NULL,'Africa/Cairo',
    3::smallint,'mixed',false,true,false,false,NULL,NULL
  );
  v_project_two:=(v_task_two->>'project_id')::uuid;

  SELECT count(*)::integer INTO v_task_sessions
  FROM public.count_sessions
  WHERE project_id=v_project_one;

  SELECT count(*)::integer INTO v_project_products
  FROM public.count_products p
  JOIN public.count_client_products cp ON cp.id=p.client_product_id
  WHERE p.project_id=v_project_one
    AND cp.client_id=v_client
    AND cp.client_sku LIKE v_client_sku_prefix||'%' ;

  IF v_project_two IS DISTINCT FROM v_project_one
     OR coalesce((v_task_two->>'client_products_already_linked')::integer,0)<>50000
     OR v_task_sessions<>2
     OR v_project_products<>50000 THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: second task duplicated or forked the client item set: %',v_task_two;
  END IF;

  INSERT INTO pg_temp.qa_client_catalog_50k_result(result)
  VALUES(jsonb_build_object(
    'status','PASS',
    'source_rows_processed',v_total_processed,
    'browser_chunk_contract_rows',500,
    'browser_chunk_calls',100,
    'global_catalog_rows_created',v_catalog_inserted,
    'existing_catalog_rows_matched',v_catalog_matched,
    'client_mappings_created',v_client_inserted,
    'catalog_total',v_catalog_count,
    'client_mappings_total',v_mapping_count,
    'first_task_project_products',50000,
    'first_task_null_expected_balances',v_project_null_balances,
    'second_task_reused_existing_project',true,
    'second_task_no_duplicate_items',true,
    'persistent_qa_rows',true,
    'rollback_only',true
  ));
END;
$e2e$;

DO $evidence$
BEGIN
  RAISE LOG 'QA50K_FINAL_RESULT: %', (SELECT result FROM pg_temp.qa_client_catalog_50k_result);
END;
$evidence$;
SELECT result FROM pg_temp.qa_client_catalog_50k_result;
ROLLBACK;

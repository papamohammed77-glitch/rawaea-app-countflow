-- Real 5,000-row institution catalogue import + first-task attachment E2E.
-- Uses the exact 500-row RPC batch contract used by the Items Import button.
-- Every row is transaction-scoped and the final ROLLBACK is mandatory.
BEGIN;
SET LOCAL statement_timeout='180s';

CREATE TEMP TABLE qa_client_catalog_5k_result(result jsonb) ON COMMIT DROP;

DO $e2e$
DECLARE
  v_owner uuid;
  v_client uuid;
  v_seed jsonb;
  v_rows jsonb;
  v_batch jsonb;
  v_offset integer;
  v_total integer:=0;
  v_inserted integer:=0;
  v_matched integer:=0;
  v_linked integer:=0;
  v_updated integer:=0;
  v_duplicates integer:=0;
  v_rejected integer:=0;
  v_catalog_count integer;
  v_mapping_count integer;
  v_task jsonb;
  v_project uuid;
  v_project_count integer;
  v_null_balance_count integer;
BEGIN
  SELECT id INTO v_owner
  FROM auth.users
  WHERE lower(email)='owner@rawaea.com' AND email_confirmed_at IS NOT NULL
  ORDER BY created_at LIMIT 1;
  IF v_owner IS NULL THEN RAISE EXCEPTION 'ASSERTION_FAILED: confirmed Owner missing'; END IF;

  PERFORM set_config('request.jwt.claim.sub',v_owner::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',v_owner::text,'role','authenticated','aud','authenticated','email','owner@rawaea.com')::text,true);

  INSERT INTO public.count_clients(code,name,default_timezone,default_currency,status,created_by)
  VALUES('QA_CLIENT_IMPORT_5K_'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,10)),
         'QA Client Import Five Thousand','Africa/Cairo','EGP','active',v_owner)
  RETURNING id INTO v_client;

  v_seed:=public.count_upsert_items_chunk(NULL,jsonb_build_array(jsonb_build_object(
    '_row_number',2,'sku','QA5K-SKU-000001','barcode','4006381333931',
    'name','QA 5K Existing Global Product','category','QA 5K',
    'base_unit','قطعة','unit_class','count','units','[]'::jsonb
  )));
  IF coalesce((v_seed->>'catalog_inserted')::integer,0)<>1
     OR coalesce((v_seed->>'rejected')::integer,0)<>0 THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: existing catalogue seed failed: %',v_seed;
  END IF;

  FOR v_offset IN 0..4500 BY 500 LOOP
    SELECT jsonb_agg(jsonb_build_object(
      '_row_number',row_num+1,
      'sku','QA5K-SKU-'||lpad(row_num::text,6,'0'),
      'barcode',CASE WHEN row_num=1 THEN '4006381333931' ELSE (
        SELECT base_code||(((10-mod(weighted_sum,10))%10)::text)
        FROM (SELECT lpad((200000000000::bigint+row_num)::text,12,'0') AS base_code) b
        CROSS JOIN LATERAL (
          SELECT sum(substr(b.base_code,pos,1)::integer*
            CASE WHEN mod(pos,2)=1 THEN 1 ELSE 3 END)::integer AS weighted_sum
          FROM generate_series(1,12) AS digits(pos)
        ) s
      ) END,
      'name','QA 5K Imported Item '||lpad(row_num::text,6,'0'),
      'category','QA 5K','base_unit','قطعة','unit_class','count',
      'units','[]'::jsonb,
      'client_sku','CAR-5K-'||lpad(row_num::text,6,'0')
    ) ORDER BY row_num)
    INTO v_rows
    FROM generate_series(v_offset+1,v_offset+500) AS items(row_num);

    v_batch:=public.count_upsert_items_chunk(v_client,v_rows);
    v_total:=v_total+coalesce((v_batch->>'processed')::integer,0);
    v_inserted:=v_inserted+coalesce((v_batch->>'catalog_inserted')::integer,0);
    v_matched:=v_matched+coalesce((v_batch->>'catalog_matched')::integer,0);
    v_linked:=v_linked+coalesce((v_batch->>'client_inserted')::integer,0);
    v_updated:=v_updated+coalesce((v_batch->>'client_updated')::integer,0);
    v_duplicates:=v_duplicates+coalesce((v_batch->>'duplicates')::integer,0);
    v_rejected:=v_rejected+coalesce((v_batch->>'rejected')::integer,0);

    IF coalesce((v_batch->>'processed')::integer,0)<>500
       OR coalesce((v_batch->>'rejected')::integer,0)<>0 THEN
      RAISE EXCEPTION 'ASSERTION_FAILED: client import chunk % failed: %',v_offset,v_batch;
    END IF;
  END LOOP;

  SELECT count(*)::integer INTO v_catalog_count
  FROM public.count_catalog_products WHERE canonical_sku LIKE 'QA5K-SKU-%';
  SELECT count(*)::integer INTO v_mapping_count
  FROM public.count_client_products cp
  JOIN public.count_catalog_products c ON c.id=cp.catalog_product_id
  WHERE cp.client_id=v_client AND c.canonical_sku LIKE 'QA5K-SKU-%';

  IF v_total<>5000 OR v_inserted<>4999 OR v_matched<>1 OR v_linked<>5000
     OR v_updated<>0 OR v_duplicates<>0 OR v_rejected<>0
     OR v_catalog_count<>5000 OR v_mapping_count<>5000 THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: import totals %,%,%,%,%,%,%,%,%',
      v_total,v_inserted,v_matched,v_linked,v_updated,v_duplicates,v_rejected,v_catalog_count,v_mapping_count;
  END IF;

  v_task:=public.count_create_task_for_client_v2(
    v_client,'QA Client Import 5K Operation','QA 5K Branch',
    now()+interval '1 day',ARRAY[]::uuid[],ARRAY[]::uuid[],NULL,'full_inventory',
    NULL,'Africa/Cairo',3::smallint,'mixed',false,true,false,false,NULL,NULL
  );
  v_project:=(v_task->>'project_id')::uuid;

  SELECT count(*)::integer INTO v_project_count
  FROM public.count_products p
  JOIN public.count_client_products cp ON cp.id=p.client_product_id
  WHERE p.project_id=v_project AND cp.client_id=v_client AND cp.client_sku LIKE 'CAR-5K-%';
  SELECT count(*)::integer INTO v_null_balance_count
  FROM public.count_products p
  JOIN public.count_client_products cp ON cp.id=p.client_product_id
  WHERE p.project_id=v_project AND cp.client_id=v_client
    AND cp.client_sku LIKE 'CAR-5K-%' AND p.expected_qty IS NULL;

  IF coalesce((v_task->>'client_products_available')::integer,0)<>5000
     OR coalesce((v_task->>'client_products_attached')::integer,0)<>5000
     OR v_project_count<>5000 OR v_null_balance_count<>5000 THEN
    RAISE EXCEPTION 'ASSERTION_FAILED: task catalogue auto-sync failed: %, %, %',v_task,v_project_count,v_null_balance_count;
  END IF;

  INSERT INTO pg_temp.qa_client_catalog_5k_result(result)
  VALUES(jsonb_build_object(
    'status','PASS','rows_processed',v_total,'chunks',10,'chunk_size',500,
    'catalog_inserted',v_inserted,'catalog_matched',v_matched,
    'client_mappings_created',v_linked,'rejected',v_rejected,
    'catalog_count',v_catalog_count,'client_mapping_count',v_mapping_count,
    'first_task_items_attached',5000,'expected_qty_null_rows',v_null_balance_count,
    'rollback_only',true
  ));
END;
$e2e$;

SELECT result FROM pg_temp.qa_client_catalog_5k_result;
ROLLBACK;

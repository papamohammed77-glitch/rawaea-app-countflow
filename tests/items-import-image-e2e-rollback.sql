-- CountFlow item/import/image relationship end-to-end integration test.
-- Runs against the live CountFlow schema but leaves NO business data: final ROLLBACK is mandatory.
BEGIN;
SET LOCAL statement_timeout='180s';
SELECT set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users WHERE lower(email)='owner@rawaea.com' AND email_confirmed_at IS NOT NULL),true);
SELECT set_config('request.jwt.claims',(SELECT jsonb_build_object('sub',id,'role','authenticated','aud','authenticated')::text FROM auth.users WHERE lower(email)='owner@rawaea.com' AND email_confirmed_at IS NOT NULL),true);
CREATE TEMP TABLE qa_items_e2e_result(result jsonb) ON COMMIT DROP;
DO $qa$
DECLARE
 v_client uuid;v_project uuid;v_session uuid;v_catalog_barcode uuid;v_catalog_mass uuid;
 v_client_product_barcode uuid;v_client_product_mass uuid;v_project_product_barcode uuid;v_project_product_mass uuid;
 v_batch uuid;v_stage jsonb;v_commit jsonb;v_global_import jsonb;v_client_import jsonb;
 v_kpis jsonb;v_heatmap jsonb;v_run uuid;v_member uuid;v_user uuid;
 v_device text:='qa-items-device-'||gen_random_uuid()::text;
 v_entry public.count_entries;v_sku_barcode text;v_barcode text;v_sku_mass text;v_barcode_mass text;
 v_catalog_image_path text;v_project_count integer;v_entry_count integer;v_balance_count integer;v_import_rows integer;
 v_valid_without_object boolean;v_valid_with_object boolean;v_image_setter_rejected boolean:=false;
 v_bad_image_guard_rejected boolean:=false;
BEGIN
 IF auth.uid() IS NULL OR NOT counting_private.is_platform_owner() THEN RAISE EXCEPTION 'QA_OWNER_CLAIM_NOT_VALID'; END IF;
 INSERT INTO public.count_clients(code,name,industry,created_by)
 VALUES('QA-ITEMS-E2E-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,8)),'QA Items E2E — Rollback Only','QA',auth.uid())
 RETURNING id INTO v_client;

 v_global_import:=public.count_upsert_items_chunk(NULL,jsonb_build_array(
  jsonb_build_object('_row_number',2,'canonical_sku','QA-E2E-SKU-001','barcode','4006381333931','name','QA E2E Barcode Product','category','QA','base_unit','قطعة','unit_class','count','units',jsonb_build_array(jsonb_build_object('name','كرتونة','factor_to_base',12))),
  jsonb_build_object('_row_number',3,'canonical_sku',NULL,'barcode',NULL,'name','QA E2E Weighed Product','category','QA','base_unit','كجم','unit_class','mass','units','[]'::jsonb),
  jsonb_build_object('_row_number',4,'canonical_sku','QA-E2E-SKU-001','barcode','4006381333931','name','QA E2E Exact Duplicate','category','QA','base_unit','قطعة','unit_class','count','units','[]'::jsonb),
  jsonb_build_object('_row_number',5,'canonical_sku','QA-E2E-WRONG-SKU','barcode','4006381333931','name','QA E2E Barcode SKU Conflict','category','QA','base_unit','قطعة','unit_class','count','units','[]'::jsonb),
  jsonb_build_object('_row_number',6,'canonical_sku',NULL,'barcode',NULL,'name','QA E2E Missing Identity','category','QA','base_unit','قطعة','unit_class','count','units','[]'::jsonb)
 ));
 IF (v_global_import->>'processed')::integer<>5 OR (v_global_import->>'catalog_inserted')::integer<>2
    OR (v_global_import->>'duplicates')::integer<>1 OR (v_global_import->>'rejected')::integer<>2
 THEN RAISE EXCEPTION 'QA_GLOBAL_ITEM_IMPORT_ASSERTION_FAILED:%',v_global_import; END IF;

 SELECT id,canonical_sku,barcode INTO v_catalog_barcode,v_sku_barcode,v_barcode
 FROM public.count_catalog_products WHERE canonical_sku='QA-E2E-SKU-001';
 IF v_catalog_barcode IS NULL OR v_barcode<>'4006381333931' THEN RAISE EXCEPTION 'QA_GLOBAL_BARCODE_PRODUCT_NOT_PERSISTED'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_catalog_products c WHERE c.id=v_catalog_barcode AND EXISTS(
  SELECT 1 FROM jsonb_array_elements(c.units) u(value) WHERE u.value->>'name'='كرتونة' AND (u.value->>'factor_to_base')::numeric=12))
 THEN RAISE EXCEPTION 'QA_ALTERNATE_UOM_IMPORT_NOT_PERSISTED'; END IF;
 SELECT id,canonical_sku,barcode INTO v_catalog_mass,v_sku_mass,v_barcode_mass
 FROM public.count_catalog_products WHERE name='QA E2E Weighed Product';
 IF v_catalog_mass IS NULL OR v_barcode_mass NOT LIKE 'CFI-%' OR v_sku_mass NOT LIKE 'CFI-%' THEN RAISE EXCEPTION 'QA_WEIGHTED_ITEM_AUTO_IDENTITY_NOT_PERSISTED'; END IF;

 v_client_import:=public.count_upsert_items_chunk(v_client,jsonb_build_array(
  jsonb_build_object('_row_number',2,'canonical_sku',v_sku_barcode,'barcode',v_barcode,'name','QA E2E Barcode Product','category','QA','base_unit','قطعة','unit_class','count','units','[]'::jsonb,'client_sku','QA-CLIENT-001','client_barcode','4006381333931','client_name_override','QA Client Barcode Name'),
  jsonb_build_object('_row_number',3,'canonical_sku',v_sku_mass,'barcode',v_barcode_mass,'name','QA E2E Weighed Product','category','QA','base_unit','كجم','unit_class','mass','units','[]'::jsonb,'client_sku','QA-CLIENT-002','client_name_override','QA Client Weighed Name')
 ));
 IF (v_client_import->>'catalog_matched')::integer<>2 OR (v_client_import->>'client_inserted')::integer<>2 OR (v_client_import->>'rejected')::integer<>0
 THEN RAISE EXCEPTION 'QA_CLIENT_ITEM_IMPORT_ASSERTION_FAILED:%',v_client_import; END IF;
 SELECT id INTO v_client_product_barcode FROM public.count_client_products WHERE client_id=v_client AND catalog_product_id=v_catalog_barcode AND is_active;
 SELECT id INTO v_client_product_mass FROM public.count_client_products WHERE client_id=v_client AND catalog_product_id=v_catalog_mass AND is_active;
 IF v_client_product_barcode IS NULL OR v_client_product_mass IS NULL THEN RAISE EXCEPTION 'QA_CLIENT_MAPPING_NOT_CREATED'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_catalog_products WHERE id=v_catalog_barcode AND name='QA E2E Barcode Product') THEN RAISE EXCEPTION 'QA_CLIENT_IMPORT_OVERWROTE_GLOBAL_MASTER'; END IF;

 INSERT INTO public.count_projects(name,code,status,created_by,client_id)
 VALUES('QA Items E2E Project','QA-ITEMS-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,8)),'draft',auth.uid(),v_client)
 RETURNING id INTO v_project;
 INSERT INTO public.count_sessions(project_id,name,status,created_by) VALUES(v_project,'QA Items E2E Operation','planned',auth.uid()) RETURNING id INTO v_session;
 INSERT INTO public.count_locations(project_id,location_type,code,name) VALUES(v_project,'shelf','QA-SHELF-01','QA Shelf 01');
 PERFORM public.count_attach_catalog_product(v_project,v_client_product_barcode,NULL);
 PERFORM public.count_attach_catalog_product(v_project,v_client_product_mass,NULL);
 SELECT id INTO v_project_product_barcode FROM public.count_products WHERE project_id=v_project AND catalog_product_id=v_catalog_barcode;
 SELECT id INTO v_project_product_mass FROM public.count_products WHERE project_id=v_project AND catalog_product_id=v_catalog_mass;
 IF v_project_product_barcode IS NULL OR v_project_product_mass IS NULL THEN RAISE EXCEPTION 'QA_PROJECT_CATALOG_ATTACHMENT_FAILED'; END IF;

 v_batch:=public.count_create_import_batch(v_project,v_session,'qa-items-e2e-operation.csv','csv',encode(digest('countflow-items-e2e-operation','sha256'),'hex'));
 v_stage:=public.count_stage_import_rows(v_batch,jsonb_build_array(
  jsonb_build_object('_row_number',2,'sku','QA-CLIENT-001','barcode','4006381333931','name','QA Client Barcode Name','category','QA','base_unit','قطعة','units','[]'::jsonb,'expected_qty','10','location_code','QA-SHELF-01'),
  jsonb_build_object('_row_number',3,'sku','QA-CLIENT-002','barcode',v_barcode_mass,'name','QA Client Weighed Name','category','QA','base_unit','كجم','units','[]'::jsonb,'expected_qty','5','location_code','QA-SHELF-01')
 ),0);
 IF (v_stage->>'accepted_rows')::integer<>2 OR (v_stage->>'rejected_rows')::integer<>0 THEN RAISE EXCEPTION 'QA_OPERATION_IMPORT_STAGE_FAILED:%',v_stage; END IF;
 v_commit:=public.count_commit_import_batch(v_batch);
 FOR i IN 1..100 LOOP
  EXIT WHEN v_commit->>'status'='committed';
  IF v_commit->>'status'<>'committing' THEN RAISE EXCEPTION 'QA_OPERATION_IMPORT_COMMIT_STATUS_INVALID:%',v_commit; END IF;
  v_commit:=public.count_commit_import_batch(v_batch);
 END LOOP;
 IF v_commit->>'status'<>'committed' OR (v_commit->>'accepted_rows')::integer<>2 THEN RAISE EXCEPTION 'QA_OPERATION_IMPORT_NOT_COMMITTED:%',v_commit; END IF;
 SELECT count(*) INTO v_project_count FROM public.count_products WHERE project_id=v_project AND is_active;
 SELECT count(*) INTO v_balance_count FROM public.count_expected_balances WHERE session_id=v_session;
 SELECT count(*) INTO v_entry_count FROM public.count_entries WHERE session_id=v_session;
 SELECT count(*) INTO v_import_rows FROM public.count_import_rows WHERE batch_id=v_batch;
 IF v_project_count<>2 OR v_balance_count<>2 OR v_entry_count<>0 OR v_import_rows<>2
 THEN RAISE EXCEPTION 'QA_OPERATION_IMPORT_PERSISTENCE_FAILED products %, balances %, entries %, rows %',v_project_count,v_balance_count,v_entry_count,v_import_rows; END IF;

 INSERT INTO auth.users(id,aud,role,email,encrypted_password,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at,is_sso_user,is_anonymous)
 VALUES(gen_random_uuid(),'authenticated','authenticated','qa-items-counter-'||gen_random_uuid()::text||'@countflow.invalid','',now(),
  '{"provider":"email","providers":["email"]}','{"display_name":"QA Items Counter"}',now(),now(),false,false)
 RETURNING id INTO v_user;
 INSERT INTO public.count_members(project_id,user_id,display_name,username,role,status)
 VALUES(v_project,v_user,'QA Items Counter','qa-items-'||substr(v_user::text,1,8),'counter','active') RETURNING id INTO v_member;
 INSERT INTO public.count_devices(project_id,member_id,device_id,device_label,platform,app_version,status)
 VALUES(v_project,v_member,v_device,'QA Items Device','test','qa','active');
 INSERT INTO public.count_assignments(session_id,member_id,location_id,status)
 SELECT v_session,v_member,id,'assigned' FROM public.count_locations WHERE project_id=v_project AND code='QA-SHELF-01';

 PERFORM public.count_transition_session(v_session,'active');
 PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
 PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',v_user,'role','authenticated','aud','authenticated')::text,true);
 PERFORM set_config('role','authenticated',true);
 v_stage:=public.count_touch_presence(v_session,v_device,'QA Items Device','test','qa','online',
   (SELECT id FROM public.count_locations WHERE project_id=v_project AND code='QA-SHELF-01'));
 IF v_stage->>'ok'<>'true' THEN RAISE EXCEPTION 'QA_COUNTER_PRESENCE_FAILED:%',v_stage; END IF;
 v_entry:=public.count_record_entry(v_session,v_project_product_barcode,
  (SELECT id FROM public.count_locations WHERE project_id=v_project AND code='QA-SHELF-01'),
  12,'قطعة',gen_random_uuid(),'4006381333931',v_device,'QA real counter entry');
 IF v_entry.product_id IS DISTINCT FROM v_project_product_barcode THEN RAISE EXCEPTION 'QA_COUNTER_ENTRY_PRODUCT_MISMATCH'; END IF;
 SELECT count(*) INTO v_project_count FROM public.count_products WHERE project_id=v_project AND is_active;
 SELECT count(*) INTO v_entry_count FROM public.count_entries WHERE session_id=v_session;
 IF v_project_count<>2 OR v_entry_count<>1 THEN RAISE EXCEPTION 'QA_COUNTER_RLS_READ_FAILED products %, entries %',v_project_count,v_entry_count; END IF;
 PERFORM set_config('role','none',true);

 PERFORM set_config('request.jwt.claim.sub',(SELECT id::text FROM auth.users WHERE lower(email)='owner@rawaea.com'),true);
 PERFORM set_config('request.jwt.claims',(SELECT jsonb_build_object('sub',id,'role','authenticated','aud','authenticated')::text FROM auth.users WHERE lower(email)='owner@rawaea.com'),true);
 v_kpis:=public.count_session_kpis(v_session);v_heatmap:=public.count_session_heatmap(v_session);
 IF (v_kpis->>'total_products')::integer<>2 OR (v_kpis->>'expected_positions')::integer<>2
    OR (v_kpis->>'counted_positions')::integer<>1 OR (v_kpis->>'count_events')::integer<>1
 THEN RAISE EXCEPTION 'QA_SESSION_KPI_PRODUCT_FLOW_FAILED:%',v_kpis; END IF;
 IF (v_heatmap->>'expected_positions_total')::integer<>2 OR (v_heatmap->>'counted_positions_total')::integer<>1
    OR (v_heatmap->>'coverage_percent_total')::numeric<>50
 THEN RAISE EXCEPTION 'QA_SUPERVISOR_HEATMAP_PRODUCT_FLOW_FAILED:%',v_heatmap; END IF;
 v_run:=public.count_reconcile_session(v_session);
 IF v_run IS NULL OR (SELECT count(*) FROM public.count_reconciliation_lines WHERE run_id=v_run)<>2 THEN RAISE EXCEPTION 'QA_RECONCILIATION_PRODUCT_LINES_MISSING'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_reconciliation_lines l WHERE l.run_id=v_run AND l.product_id=v_project_product_barcode
  AND l.product_name='QA Client Barcode Name' AND l.expected_quantity=10 AND l.counted_quantity=12 AND l.variance_quantity=2)
 THEN RAISE EXCEPTION 'QA_RECONCILIATION_LINE_PRODUCT_VALUES_WRONG'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_reconciliation_lines l WHERE l.run_id=v_run AND l.product_id=v_project_product_mass
  AND l.expected_quantity=5 AND l.counted_quantity IS NULL AND l.result_status='not_counted')
 THEN RAISE EXCEPTION 'QA_RECONCILIATION_UNCOUNTED_PRODUCT_MISSING'; END IF;

 v_catalog_image_path:='catalog/products/'||v_catalog_barcode::text||'/qa-image.png';
 UPDATE public.count_catalog_products SET image_storage_path=v_catalog_image_path WHERE id=v_catalog_barcode;
 v_valid_without_object:=counting_private.is_valid_product_image_reference(v_project,v_catalog_image_path,false);
 v_valid_with_object:=counting_private.is_valid_product_image_reference(v_project,v_catalog_image_path,true);
 IF NOT v_valid_without_object OR v_valid_with_object THEN RAISE EXCEPTION 'QA_CATALOG_IMAGE_MAPPING_OR_OBJECT_GUARD_FAILED'; END IF;
 BEGIN
  PERFORM public.count_set_catalog_product_image(v_catalog_barcode,v_catalog_image_path);
  RAISE EXCEPTION 'QA_IMAGE_SETTER_ACCEPTED_MISSING_OBJECT';
 EXCEPTION WHEN OTHERS THEN
  IF SQLERRM='QA_IMAGE_SETTER_ACCEPTED_MISSING_OBJECT' THEN RAISE; END IF;
  IF SQLERRM<>'CATALOG_PRODUCT_IMAGE_OBJECT_NOT_FOUND_OR_INVALID' THEN RAISE; END IF;
  v_image_setter_rejected:=true;
 END;
 BEGIN
  UPDATE public.count_products SET image_url=v_catalog_image_path WHERE id=v_project_product_barcode;
  RAISE EXCEPTION 'QA_IMAGE_GUARD_ACCEPTED_MISSING_OBJECT';
 EXCEPTION WHEN OTHERS THEN
  IF SQLERRM='QA_IMAGE_GUARD_ACCEPTED_MISSING_OBJECT' THEN RAISE; END IF;
  IF SQLERRM<>'INVALID_PRODUCT_IMAGE_REFERENCE' THEN RAISE; END IF;
  v_bad_image_guard_rejected:=true;
 END;

 INSERT INTO qa_items_e2e_result(result) VALUES(jsonb_build_object(
  'status','PASS','global_import',v_global_import,'client_import',v_client_import,'operation_import_commit',v_commit,
  'catalog_products',2,'client_mappings',2,'project_products',2,'operation_import_rows',v_import_rows,'expected_balances',2,'count_entries',1,
  'alternate_uom_factor_12_persisted',true,'weighted_item_auto_internal_code',true,'barcode_sku_mismatch_rejected',true,
  'exact_duplicate_ignored',true,'counter_rls_item_read',true,'session_kpis',v_kpis,'supervisor_heatmap',v_heatmap,
  'reconciliation_run_id',v_run,'reconciliation_lines',2,'not_counted_product_retained',true,
  'catalog_image_mapping_valid',v_valid_without_object,'catalog_image_requires_physical_object',not v_valid_with_object,
  'image_setter_rejects_missing_object',v_image_setter_rejected,'project_image_guard_rejects_missing_object',v_bad_image_guard_rejected,
  'rollback_only',true));
END
$qa$;
SELECT result FROM qa_items_e2e_result;
ROLLBACK;

-- G20 resolver Golden QA: auto-link only after the requested Admin unit exists.
BEGIN;
DO $preflight$
BEGIN
 IF EXISTS(SELECT 1 FROM public.count_products WHERE sku='QA_G20_RELINK_SKU' OR barcode='QA_G20_RELINK_BARCODE')
 OR EXISTS(SELECT 1 FROM public.count_catalog_products WHERE canonical_sku='QA_G20_RELINK_SKU' OR barcode='QA_G20_RELINK_BARCODE')
 OR EXISTS(SELECT 1 FROM public.count_entries WHERE client_event_id='f20b11d0-0000-4000-8000-000000000021')
 THEN RAISE EXCEPTION 'QA_G20_RELINK_FIXTURE_ALREADY_EXISTS'; END IF;
END
$preflight$;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims',jsonb_build_object('sub','d85a1474-888d-4e4e-883b-abe245ba7d7a','role','authenticated')::text,true);
SELECT set_config('request.jwt.claim.sub','d85a1474-888d-4e4e-883b-abe245ba7d7a',true);
SELECT set_config('request.jwt.claim.role','authenticated',true);
INSERT INTO public.count_entries(session_id,project_id,product_id,location_id,member_id,client_event_id,quantity,unit,scan_code,device_id,counted_at,note,raw_barcode,raw_shelf_barcode,raw_branch_barcode)
VALUES('53f08400-4f28-4b46-b767-ebf04eeeb58d','5086b36c-ee5d-44ae-83e0-50b76c26029a',NULL,NULL,'4b13d8a1-2f12-4d62-ac8a-d94ff524561a','f20b11d0-0000-4000-8000-000000000021',7,'وحدة','QA_G20_RELINK_BARCODE','QA_G20_RELINK_DEVICE',now(),'الوحدة المطلوبة: كرتونة','QA_G20_RELINK_BARCODE','QA_G20_RELINK_SHELF','QA_G20_RELINK_BRANCH');
RESET ROLE;
SELECT set_config('request.jwt.claims',jsonb_build_object('sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','role','authenticated')::text,true);
SELECT set_config('request.jwt.claim.sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',true);
SELECT set_config('request.jwt.claim.role','authenticated',true);
SET LOCAL ROLE service_role;
DO $admin_product$
DECLARE v_product_id uuid;v_linked_product_id uuid;v_unit text;v_factor numeric;v_base_qty numeric;
BEGIN
 INSERT INTO public.count_products(project_id,sku,barcode,name,category,base_unit,units,is_active)
 VALUES('5086b36c-ee5d-44ae-83e0-50b76c26029a','QA_G20_RELINK_SKU','QA_G20_RELINK_BARCODE','QA G20 Relink Item','QA','قطعة','[]'::jsonb,true)
 RETURNING id INTO v_product_id;
 SELECT product_id,unit INTO v_linked_product_id,v_unit FROM public.count_entries WHERE client_event_id='f20b11d0-0000-4000-8000-000000000021';
 IF v_linked_product_id IS NOT NULL OR v_unit IS DISTINCT FROM 'وحدة' THEN RAISE EXCEPTION 'QA_G20_RESOLVER_GUESSED_UNREGISTERED_UNIT: %, %',v_linked_product_id,v_unit; END IF;
 UPDATE public.count_products SET units=jsonb_build_array(jsonb_build_object('name','كرتونة','factor_to_base',12)) WHERE id=v_product_id;
 SELECT product_id,unit,unit_factor_to_base,base_quantity INTO v_linked_product_id,v_unit,v_factor,v_base_qty
 FROM public.count_entries WHERE client_event_id='f20b11d0-0000-4000-8000-000000000021';
 IF v_linked_product_id IS DISTINCT FROM v_product_id OR v_unit IS DISTINCT FROM 'كرتونة' OR v_factor IS DISTINCT FROM 12 OR v_base_qty IS DISTINCT FROM 84
 THEN RAISE EXCEPTION 'QA_G20_REGISTERED_UNIT_RELINK_FAILED: %, %, %, %',v_linked_product_id,v_unit,v_factor,v_base_qty; END IF;
 RAISE NOTICE 'QA_G20 RE-LINK PASS: exact registered factor 12 applied, quantity 7 -> base quantity 84.';
END
$admin_product$;
RESET ROLE;
ROLLBACK;
SELECT 'count_entries' AS table_name,count(*)::bigint residual_rows FROM public.count_entries WHERE client_event_id='f20b11d0-0000-4000-8000-000000000021'
UNION ALL SELECT 'count_products',count(*)::bigint FROM public.count_products WHERE sku='QA_G20_RELINK_SKU' OR barcode='QA_G20_RELINK_BARCODE'
UNION ALL SELECT 'count_catalog_products',count(*)::bigint FROM public.count_catalog_products WHERE canonical_sku='QA_G20_RELINK_SKU' OR barcode='QA_G20_RELINK_BARCODE'
UNION ALL SELECT 'count_client_products',count(*)::bigint FROM public.count_client_products WHERE client_sku='QA_G20_RELINK_SKU' OR client_barcode='QA_G20_RELINK_BARCODE';

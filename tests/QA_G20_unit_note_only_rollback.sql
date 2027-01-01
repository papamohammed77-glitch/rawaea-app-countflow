-- G20 M9 Golden QA: direct authenticated INSERTs normalize unknown units.
BEGIN;
DO $preflight$
BEGIN
 IF EXISTS (SELECT 1 FROM public.count_entries WHERE client_event_id IN (
  'f20b11d0-0000-4000-8000-000000000011','f20b11d0-0000-4000-8000-000000000012'
 )) THEN RAISE EXCEPTION 'QA_G20_UNIT_NOTE_FIXTURE_ALREADY_EXISTS'; END IF;
END
$preflight$;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims',jsonb_build_object('sub','d85a1474-888d-4e4e-883b-abe245ba7d7a','role','authenticated')::text,true);
SELECT set_config('request.jwt.claim.sub','d85a1474-888d-4e4e-883b-abe245ba7d7a',true);
SELECT set_config('request.jwt.claim.role','authenticated',true);
DO $qa$
DECLARE v_unit text;v_note text;v_factor numeric;v_rows bigint;
BEGIN
 INSERT INTO public.count_entries(session_id,project_id,product_id,location_id,member_id,client_event_id,quantity,unit,scan_code,device_id,counted_at,note,raw_barcode,raw_shelf_barcode,raw_branch_barcode)
 VALUES('53f08400-4f28-4b46-b767-ebf04eeeb58d','5086b36c-ee5d-44ae-83e0-50b76c26029a',NULL,NULL,'4b13d8a1-2f12-4d62-ac8a-d94ff524561a','f20b11d0-0000-4000-8000-000000000011',7,'كرتونة','QA_G20_UNIT_BARCODE','QA_G20_UNIT_NOTE_DEVICE',now(),'عبوة مفتوحة','QA_G20_UNKNOWN_ITEM_01','QA_G20_SHELF_01','QA_G20_BRANCH_01')
 RETURNING unit,note,unit_factor_to_base INTO v_unit,v_note,v_factor;
 IF v_unit IS DISTINCT FROM 'وحدة' OR position('الوحدة المطلوبة: كرتونة' in coalesce(v_note,''))=0 OR v_factor IS DISTINCT FROM 1 THEN
  RAISE EXCEPTION 'QA_G20_RAW_BARCODE_UNIT_NORMALIZATION_FAILED: %, %, %',v_unit,v_note,v_factor;
 END IF;
 INSERT INTO public.count_entries(session_id,project_id,product_id,location_id,member_id,client_event_id,quantity,unit,scan_code,device_id,counted_at,note,raw_barcode,raw_shelf_barcode,raw_branch_barcode)
 VALUES('53f08400-4f28-4b46-b767-ebf04eeeb58d','5086b36c-ee5d-44ae-83e0-50b76c26029a',NULL,NULL,'4b13d8a1-2f12-4d62-ac8a-d94ff524561a','f20b11d0-0000-4000-8000-000000000012',1.25,'كيلو','QA_G20_DESCRIPTION_ONLY','QA_G20_UNIT_NOTE_DEVICE',now(),E'وصف مجهول: عبوة اختبار\nنوع العد: weight\nملاحظات العداد:\nملصق غير مقروء',NULL,'QA_G20_SHELF_02','QA_G20_BRANCH_01')
 RETURNING unit,note,unit_factor_to_base INTO v_unit,v_note,v_factor;
 IF v_unit IS DISTINCT FROM 'وحدة' OR position('الوحدة المطلوبة: كيلو' in coalesce(v_note,''))=0 OR position('وصف مجهول: عبوة اختبار' in coalesce(v_note,''))=0 OR v_factor IS DISTINCT FROM 1 THEN
  RAISE EXCEPTION 'QA_G20_DESCRIPTION_ONLY_UNIT_NORMALIZATION_FAILED: %, %, %',v_unit,v_note,v_factor;
 END IF;
 INSERT INTO public.count_entries(session_id,project_id,product_id,location_id,member_id,client_event_id,quantity,unit,scan_code,device_id,counted_at,note,raw_barcode,raw_shelf_barcode,raw_branch_barcode)
 VALUES('53f08400-4f28-4b46-b767-ebf04eeeb58d','5086b36c-ee5d-44ae-83e0-50b76c26029a',NULL,NULL,'4b13d8a1-2f12-4d62-ac8a-d94ff524561a','f20b11d0-0000-4000-8000-000000000011',7,'كرتونة','QA_G20_UNIT_BARCODE','QA_G20_UNIT_NOTE_DEVICE',now(),'عبوة مفتوحة','QA_G20_UNKNOWN_ITEM_01','QA_G20_SHELF_01','QA_G20_BRANCH_01')
 ON CONFLICT(session_id,client_event_id) DO NOTHING;
 SELECT count(*) INTO v_rows FROM public.count_entries WHERE session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d' AND client_event_id='f20b11d0-0000-4000-8000-000000000011';
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_G20_RAW_BARCODE_REPLAY_NOT_IDEMPOTENT: %',v_rows; END IF;
 RAISE NOTICE 'QA_G20 M9 PASS: both unknown flows generic; requested units kept in notes; old retry idempotent.';
END
$qa$;
RESET ROLE;
ROLLBACK;
SELECT count(*)::bigint residual_rows FROM public.count_entries
WHERE client_event_id IN ('f20b11d0-0000-4000-8000-000000000011','f20b11d0-0000-4000-8000-000000000012');
SELECT id,status FROM public.count_sessions WHERE id='53f08400-4f28-4b46-b767-ebf04eeeb58d';

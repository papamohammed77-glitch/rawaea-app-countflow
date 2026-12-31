-- QA_G19C1_ — Unknown item -> owner resolution -> cross-entry aggregation.
-- Uses the real Staging owner/counter/session/assignment fixture.
-- All product, count-entry and session writes are inside BEGIN/ROLLBACK.
-- No table/column/trigger/policy is created or altered.
BEGIN;

-- Temporarily activate the known QA session as its existing platform owner.
SET LOCAL ROLE authenticated;
SELECT
 set_config('request.jwt.claim.sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',true),
 set_config('request.jwt.claim.role','authenticated',true),
 set_config('request.jwt.claims','{"sub":"19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c","role":"authenticated"}',true);
UPDATE public.count_sessions
SET status='active'
WHERE id='53f08400-4f28-4b46-b767-ebf04eeeb58d';

-- The product has a prior count entry, to prove aggregation includes older data.
INSERT INTO public.count_products(
 id,project_id,barcode,name,base_unit,units,is_active
) VALUES (
 'c19c1000-0000-4000-8000-000000000001',
 '5086b36c-ee5d-44ae-83e0-50b76c26029a',
 'QA-G19C1-STAGING-BARCODE-20261231',
 'G19C1 QA Existing Count Product','قطعة',
 jsonb_build_array(jsonb_build_object(
  '__countflow_unit_meta',true,'unit_class','count','decimal_precision',0,
  'item_kind','BARCODED','barcode_type','AUTO'
 )),true
);

-- SKU-only Owner creation: existing project-master trigger supplies a CFI barcode.
INSERT INTO public.count_products(
 project_id,sku,barcode,name,base_unit,units,is_active
) VALUES (
 '5086b36c-ee5d-44ae-83e0-50b76c26029a',
 'QA-G19C1-SKU-ONLY-ROLLBACK',NULL,'G19C1 QA SKU-only Product','قطعة','[]'::jsonb,true
);

-- Counter inserts known + description-only unknown rows with product_id=NULL/raw_barcode=NULL.
RESET ROLE;
SET LOCAL ROLE authenticated;
SELECT
 set_config('request.jwt.claim.sub','d85a1474-888d-4e4e-883b-abe245ba7d7a',true),
 set_config('request.jwt.claim.role','authenticated',true),
 set_config('request.jwt.claims','{"sub":"d85a1474-888d-4e4e-883b-abe245ba7d7a","role":"authenticated"}',true);

INSERT INTO public.count_entries(
 session_id,project_id,product_id,location_id,branch_location_id,member_id,client_event_id,
 quantity,unit,scan_code,device_id,counted_at,revision,count_round,entry_kind,
 raw_barcode,raw_shelf_barcode,raw_branch_barcode,note
) VALUES (
 '53f08400-4f28-4b46-b767-ebf04eeeb58d',
 '5086b36c-ee5d-44ae-83e0-50b76c26029a',
 'c19c1000-0000-4000-8000-000000000001',NULL,
 '65457b2a-a5d5-4c41-90fa-358c21aaf2c1',
 '4b13d8a1-2f12-4d62-ac8a-d94ff524561a',
 'c19c1000-0000-4000-8000-000000000101',
 7,'قطعة','QA-G19C1-STAGING-BARCODE-20261231',
 'QA_G19C1_ROLLBACK_DEVICE',now(),1,1,'count',
 NULL,'QA_G19C1_ROLLBACK_SHELF',NULL,'قيد موجود سابقاً قبل ربط الصنف'
),(
 '53f08400-4f28-4b46-b767-ebf04eeeb58d',
 '5086b36c-ee5d-44ae-83e0-50b76c26029a',
 NULL,NULL,'65457b2a-a5d5-4c41-90fa-358c21aaf2c1',
 '4b13d8a1-2f12-4d62-ac8a-d94ff524561a',
 'c19c1000-0000-4000-8000-000000000102',
 3,'قطعة',NULL,'QA_G19C1_ROLLBACK_DEVICE',now(),1,1,'count',
 NULL,'QA_G19C1_ROLLBACK_SHELF',NULL,
 'وصف مجهول: عبوة اختبار غير معروفة'||chr(10)||
 'نوع العد: piece'||chr(10)||'ملاحظات العداد:'||chr(10)||'QA rollback validation'
);

-- Counter role is append-only: both attempts must affect zero rows.
DO $qa$
DECLARE v_rows integer;
BEGIN
 WITH attempted_update AS (
  UPDATE public.count_entries SET quantity=999
  WHERE session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
    AND client_event_id='c19c1000-0000-4000-8000-000000000102'
  RETURNING 1
 ) SELECT count(*) INTO v_rows FROM attempted_update;
 IF v_rows<>0 THEN RAISE EXCEPTION 'QA_G19C1_COUNTER_UPDATE_NOT_APPEND_ONLY: %',v_rows; END IF;
END;
$qa$;
DO $qa$
DECLARE v_rows integer;
BEGIN
 WITH attempted_delete AS (
  DELETE FROM public.count_entries
  WHERE session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
    AND client_event_id='c19c1000-0000-4000-8000-000000000102'
  RETURNING 1
 ) SELECT count(*) INTO v_rows FROM attempted_delete;
 IF v_rows<>0 THEN RAISE EXCEPTION 'QA_G19C1_COUNTER_DELETE_NOT_APPEND_ONLY: %',v_rows; END IF;
END;
$qa$;

-- Owner resolves the line manually, retaining product_id NULL semantics until this operation.
RESET ROLE;
SET LOCAL ROLE authenticated;
SELECT
 set_config('request.jwt.claim.sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',true),
 set_config('request.jwt.claim.role','authenticated',true),
 set_config('request.jwt.claims','{"sub":"19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c","role":"authenticated"}',true);

UPDATE public.count_entries
SET product_id='c19c1000-0000-4000-8000-000000000001',
    quantity=4,unit='قطعة',
    note='وصف مجهول: عبوة اختبار بعد الحل'||chr(10)||
         'نوع العد: piece'||chr(10)||'ملاحظات العداد:'||chr(10)||'تمت المراجعة'
WHERE session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
  AND client_event_id='c19c1000-0000-4000-8000-000000000102'
  AND product_id IS NULL;

RESET ROLE;

-- Golden proof: direct FK chain, generated base_quantity, prior-entry aggregation,
-- no orphans, no schema changes, no duplicate barcode resolver, owner audit suppression policy.
SELECT jsonb_build_object(
 'qa_status',CASE WHEN
   (SELECT count(*) FROM public.count_entries e
     WHERE e.client_event_id='c19c1000-0000-4000-8000-000000000102'
       AND e.product_id='c19c1000-0000-4000-8000-000000000001'
       AND e.raw_barcode IS NULL AND e.quantity=4
       AND e.unit_factor_to_base=1 AND e.base_quantity=4)=1
   AND (SELECT sum(base_quantity)=11 AND count(*)=2
     FROM public.count_entries
     WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
       AND product_id='c19c1000-0000-4000-8000-000000000001')
   AND (SELECT count(*)=1 AND bool_and(sku='QA-G19C1-SKU-ONLY-ROLLBACK'
       AND barcode IS NOT NULL AND catalog_product_id IS NOT NULL)
     FROM public.count_products
     WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
       AND sku='QA-G19C1-SKU-ONLY-ROLLBACK')
   AND (SELECT count(*)=2
     FROM public.count_assignments a
     JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
     JOIN public.count_entries e ON e.session_id=s.id AND e.project_id=s.project_id AND e.member_id=a.member_id
     JOIN public.count_products p ON p.id=e.product_id AND p.project_id=e.project_id
     WHERE a.id='d8bdfcc7-d364-49cd-a486-fbb0ee805e98'
       AND e.device_id='QA_G19C1_ROLLBACK_DEVICE')
   THEN 'PASS' ELSE 'FAIL' END,
 'resolved_entry',(SELECT jsonb_build_object(
   'product_id',product_id,'raw_barcode',raw_barcode,'quantity',quantity,'unit',unit,
   'unit_factor_to_base',unit_factor_to_base,'base_quantity',base_quantity,'note',note
  ) FROM public.count_entries
  WHERE client_event_id='c19c1000-0000-4000-8000-000000000102'),
 'existing_product_total',(SELECT jsonb_build_object('entry_count',count(*),'sum_base_quantity',sum(base_quantity))
  FROM public.count_entries WHERE product_id='c19c1000-0000-4000-8000-000000000001'),
 'sku_only_product',(SELECT jsonb_build_object('sku',sku,'barcode',barcode,'catalog_product_id',catalog_product_id)
  FROM public.count_products WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
   AND sku='QA-G19C1-SKU-ONLY-ROLLBACK'),
 'assignment_session_entry_product_join_rows',(SELECT count(*)::integer
  FROM public.count_assignments a
  JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
  JOIN public.count_entries e ON e.session_id=s.id AND e.project_id=s.project_id AND e.member_id=a.member_id
  JOIN public.count_products p ON p.id=e.product_id AND p.project_id=e.project_id
  WHERE a.id='d8bdfcc7-d364-49cd-a486-fbb0ee805e98'
    AND e.device_id='QA_G19C1_ROLLBACK_DEVICE'),
 'orphan_counts',(SELECT jsonb_build_object(
   'missing_session',count(*) FILTER(WHERE s.id IS NULL),
   'missing_member',count(*) FILTER(WHERE m.id IS NULL),
   'missing_product',count(*) FILTER(WHERE e.product_id IS NOT NULL AND p.id IS NULL),
   'missing_branch',count(*) FILTER(WHERE e.branch_location_id IS NOT NULL AND l.id IS NULL)
  )
  FROM public.count_entries e
  LEFT JOIN public.count_sessions s ON s.id=e.session_id AND s.project_id=e.project_id
  LEFT JOIN public.count_members m ON m.id=e.member_id AND m.project_id=e.project_id
  LEFT JOIN public.count_products p ON p.id=e.product_id AND p.project_id=e.project_id
  LEFT JOIN public.count_locations l ON l.id=e.branch_location_id AND l.project_id=e.project_id
  WHERE e.device_id='QA_G19C1_ROLLBACK_DEVICE'),
 'counter_update_delete_gate','PASS',
 'count_entries_columns',(SELECT count(*)::integer FROM information_schema.columns
   WHERE table_schema='public' AND table_name='count_entries'),
 'aaa_resolve_trigger_count',(SELECT count(*)::integer FROM pg_trigger
   WHERE tgrelid='public.count_entries'::regclass AND NOT tgisinternal
     AND tgname='aaa_resolve_count_entry_identifiers' AND tgenabled='O'),
 'non_owner_update_delete_policy_count',(SELECT count(*)::integer FROM pg_policies
   WHERE schemaname='public' AND tablename='count_entries'
     AND cmd IN ('UPDATE','DELETE') AND coalesce(qual,'') NOT LIKE '%is_platform_owner%'),
 'owner_entry_audit_suppressed_by_existing_policy',(SELECT count(*)::integer FROM pg_trigger
   WHERE tgrelid='public.count_audit_log'::regclass
     AND tgname='count_audit_skip_platform_owner_actor' AND tgenabled='O'),
 'owner_entry_audit_log_rows',(SELECT count(*)::integer FROM public.count_audit_log
   WHERE action='entry.updated' AND entity_type='entry'
     AND details->'after'->>'device_id'='QA_G19C1_ROLLBACK_DEVICE')
) AS qa_g19c1_result;

ROLLBACK;

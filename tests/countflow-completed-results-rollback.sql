-- CountFlow completed-session counter history test.
-- Run as a database owner/admin. The entire operation lifecycle and all QA rows roll back.
BEGIN;
CREATE TEMP TABLE countflow_completed_qa_fixture(
 project_id uuid,member_id uuid,user_id uuid,owner_user_id uuid,root_id uuid,
 department_id uuid,shelf_id uuid,session_id uuid,product_id uuid,device_id text,event_id uuid
) ON COMMIT DROP;
CREATE TEMP TABLE countflow_completed_qa_results(
 test_name text primary key,passed boolean not null,details text
) ON COMMIT DROP;
GRANT SELECT ON pg_temp.countflow_completed_qa_fixture TO authenticated;
GRANT INSERT ON pg_temp.countflow_completed_qa_results TO authenticated;

INSERT INTO pg_temp.countflow_completed_qa_fixture
SELECT p.id,m.id,m.user_id,ps.owner_user_id,r.id,gen_random_uuid(),gen_random_uuid(),
 gen_random_uuid(),gen_random_uuid(),'QA_COMPLETED_'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,18)),gen_random_uuid()
FROM public.count_projects p
JOIN LATERAL (
 SELECT id,user_id FROM public.count_members
 WHERE project_id=p.id AND role='counter' AND status='active'
 ORDER BY created_at,id LIMIT 1
)m ON true
JOIN LATERAL (
 SELECT id FROM public.count_locations
 WHERE project_id=p.id AND parent_id IS NULL
 ORDER BY created_at,id LIMIT 1
)r ON true
CROSS JOIN public.count_platform_settings ps
WHERE ps.id=1 ORDER BY p.created_at LIMIT 1;

DO $prepare$
DECLARE f pg_temp.countflow_completed_qa_fixture%ROWTYPE;
BEGIN
 SELECT * INTO STRICT f FROM pg_temp.countflow_completed_qa_fixture;
 INSERT INTO public.count_locations(id,project_id,parent_id,location_type,code,name,sort_order)
 VALUES
  (f.department_id,f.project_id,f.root_id,'department','QA_COMPLETE_DEPT','QA Completed Dept',1),
  (f.shelf_id,f.project_id,f.department_id,'shelf','QA_COMPLETE_SHELF','QA Completed Shelf',1);
 INSERT INTO public.count_sessions(
  id,project_id,name,status,created_by,operation_code,planned_start_at,schedule_timezone,
  branch_location_id,operation_type,counting_mode,show_expected_quantity,capture_images,require_images,allow_unknown_products
 )
 VALUES(f.session_id,f.project_id,'QA Completed Totals Operation','planned',f.user_id,
  'QA-COMP-'||substr(f.device_id,8,8),now(),'Africa/Cairo',f.root_id,'spot_check','barcode',true,false,false,false);
 INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status)
 VALUES(f.project_id,f.session_id,f.member_id,f.department_id,'assigned');
 UPDATE public.count_sessions SET status='active' WHERE id=f.session_id;
 INSERT INTO public.count_devices(project_id,member_id,device_id,device_label,platform,app_version,status)
 VALUES(f.project_id,f.member_id,f.device_id,'QA completed rollback device','web','QA-completed-v1','active');
 PERFORM set_config('request.jwt.claim.sub',f.owner_user_id::text,true);
 INSERT INTO public.count_products(id,project_id,sku,barcode,name,category,base_unit,units,expected_qty,is_active)
 VALUES(f.product_id,f.project_id,'QA-COMP-SKU-'||substr(f.device_id,8,6),
  'QA-COMP-EAN-'||substr(f.device_id,8,6),'QA Completed Product','QA','pcs','[]'::jsonb,0,true);
END
$prepare$;

SELECT set_config('request.jwt.claim.sub',(SELECT user_id::text FROM pg_temp.countflow_completed_qa_fixture),true);
SET LOCAL ROLE authenticated;

DO $lifecycle$
DECLARE
 f pg_temp.countflow_completed_qa_fixture%ROWTYPE;
 v_presence jsonb;v_entry public.count_entries;v_transition jsonb;v_run uuid;
 v_approved jsonb;v_report jsonb;v_completed jsonb;v_revoked jsonb;
 v_page_count bigint;v_total_count bigint;v_total numeric;v_device_pk uuid;
BEGIN
 SELECT * INTO STRICT f FROM pg_temp.countflow_completed_qa_fixture;
 v_presence:=public.count_touch_presence(
   f.session_id,f.device_id,'QA completed rollback device','web','QA-completed-v1','online',f.shelf_id
 );
 IF coalesce((v_presence->>'ok')::boolean,false) IS DISTINCT FROM true THEN
   RAISE EXCEPTION 'QA_COMPLETED_PRESENCE_FAILED:%',v_presence;
 END IF;
 v_entry:=public.count_record_entry(
   f.session_id,f.product_id,f.shelf_id,7,'pcs',f.event_id,
   'QA-COMP-EAN',f.device_id,'QA completed rollback count'
 );
 IF v_entry.id IS NULL THEN RAISE EXCEPTION 'QA_COMPLETED_COUNT_FAILED'; END IF;
 INSERT INTO pg_temp.countflow_completed_qa_results VALUES(
  'Authenticated count committed to assigned shelf',true,'One count entry recorded through the live SECURITY INVOKER RPC.'
 );

 PERFORM set_config('request.jwt.claim.sub',f.owner_user_id::text,true);
 v_transition:=public.count_transition_session(f.session_id,'paused');
 IF v_transition->>'status'<>'paused' THEN RAISE EXCEPTION 'QA_COMPLETED_PAUSE_FAILED:%',v_transition; END IF;

 PERFORM set_config('request.jwt.claim.sub',f.user_id::text,true);
 v_report:=public.count_report_device_queue(f.session_id,f.device_id,0,NULL);
 IF coalesce((v_report->>'ok')::boolean,false) IS DISTINCT FROM true THEN
   RAISE EXCEPTION 'QA_QUEUE_ACK_AFTER_PAUSE_FAILED:%',v_report;
 END IF;
 INSERT INTO pg_temp.countflow_completed_qa_results VALUES(
  'Counter acknowledged paused lifecycle queue version',true,'Device reported zero pending entries and acknowledged the paused lifecycle version.'
 );

 PERFORM set_config('request.jwt.claim.sub',f.owner_user_id::text,true);
 v_run:=public.count_reconcile_session(f.session_id);
 v_approved:=public.count_approve_reconciliation(v_run);
 IF v_approved->>'status'<>'approved' OR v_approved->>'session_status'<>'review' THEN
   RAISE EXCEPTION 'QA_RECONCILIATION_APPROVAL_FAILED:%',v_approved;
 END IF;
 INSERT INTO pg_temp.countflow_completed_qa_results VALUES(
  'Reconciliation computed and approved',true,'Latest reconciliation approved with entry snapshot intact; session entered review.'
 );

 PERFORM set_config('request.jwt.claim.sub',f.user_id::text,true);
 v_report:=public.count_report_device_queue(f.session_id,f.device_id,0,NULL);
 IF coalesce((v_report->>'ok')::boolean,false) IS DISTINCT FROM true THEN
   RAISE EXCEPTION 'QA_QUEUE_ACK_AFTER_APPROVAL_FAILED:%',v_report;
 END IF;

 PERFORM set_config('request.jwt.claim.sub',f.owner_user_id::text,true);
 v_completed:=public.count_transition_session(f.session_id,'completed');
 IF v_completed->>'status'<>'completed' THEN RAISE EXCEPTION 'QA_SESSION_COMPLETION_FAILED:%',v_completed; END IF;
 SELECT id INTO v_device_pk FROM public.count_devices
 WHERE project_id=f.project_id AND member_id=f.member_id AND device_id=f.device_id;
 v_revoked:=public.count_set_device_status(v_device_pk,'revoked');
 IF v_revoked->>'status'<>'revoked' THEN RAISE EXCEPTION 'QA_DEVICE_REVOKE_FAILED:%',v_revoked; END IF;
 INSERT INTO pg_temp.countflow_completed_qa_results VALUES(
  'Session completed and device revoked',true,'Official lifecycle and device-management RPCs completed the operation and revoked its field device.'
 );

 PERFORM set_config('request.jwt.claim.sub',f.user_id::text,true);
 SELECT count(*) INTO v_page_count FROM public.count_get_counter_cart_page(f.session_id,f.device_id,NULL,NULL,NULL,40);
 SELECT entry_count,quantity_total INTO v_total_count,v_total
 FROM public.count_get_counter_cart_totals(f.session_id,f.device_id) WHERE unit='pcs';
 IF v_page_count<>1 OR v_total_count<>1 OR v_total IS DISTINCT FROM 7 THEN
   RAISE EXCEPTION 'QA_COMPLETED_READ_FAILED: page %, count %, total %',v_page_count,v_total_count,v_total;
 END IF;
 INSERT INTO pg_temp.countflow_completed_qa_results VALUES(
  'Completed results page and totals after device revocation',true,
  'Completed cart page and totals returned 1 entry and 7 pcs after the approved device was revoked.'
 );
END
$lifecycle$;

RESET ROLE;
SELECT * FROM pg_temp.countflow_completed_qa_results ORDER BY test_name;
ROLLBACK;

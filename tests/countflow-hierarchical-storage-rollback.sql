-- CountFlow hierarchical shelf-image and count-evidence Storage test.
-- Run as a database owner/admin. Every object, metadata row, operation and QA identity rolls back.
BEGIN;
CREATE TEMP TABLE countflow_storage_qa(
 project_id uuid,member_id uuid,user_id uuid,owner_id uuid,root_id uuid,
 dept_id uuid,shelf_id uuid,sibling_dept_id uuid,sibling_shelf_id uuid,
 session_id uuid,product_id uuid,device_id text,event_id uuid,sibling_entry_id uuid,assigned_entry_id uuid,
 shelf_path text,evidence_path text,sibling_shelf_path text,sibling_evidence_path text
) ON COMMIT DROP;
CREATE TEMP TABLE countflow_storage_results(test_name text primary key,passed boolean not null,details text) ON COMMIT DROP;
GRANT SELECT,UPDATE ON TABLE pg_temp.countflow_storage_qa TO authenticated;
GRANT INSERT ON TABLE pg_temp.countflow_storage_results TO authenticated;

INSERT INTO pg_temp.countflow_storage_qa
SELECT p.id,m.id,m.user_id,ps.owner_user_id,r.id,gen_random_uuid(),gen_random_uuid(),gen_random_uuid(),gen_random_uuid(),
 gen_random_uuid(),gen_random_uuid(),'QA_STORAGE_'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,18)),
 gen_random_uuid(),gen_random_uuid(),NULL,
 p.id::text||'/'||gen_random_uuid()::text,NULL,
 p.id::text||'/'||gen_random_uuid()::text,p.id::text||'/'||gen_random_uuid()::text
FROM public.count_projects p
JOIN LATERAL(SELECT id,user_id FROM public.count_members WHERE project_id=p.id AND role='counter' AND status='active' ORDER BY created_at,id LIMIT 1)m ON true
JOIN LATERAL(SELECT id FROM public.count_locations WHERE project_id=p.id AND parent_id IS NULL ORDER BY created_at,id LIMIT 1)r ON true
CROSS JOIN public.count_platform_settings ps WHERE ps.id=1 ORDER BY p.created_at LIMIT 1;

DO $prepare$
DECLARE f pg_temp.countflow_storage_qa%ROWTYPE;
BEGIN
 SELECT * INTO STRICT f FROM pg_temp.countflow_storage_qa;
 INSERT INTO public.count_locations(id,project_id,parent_id,location_type,code,name,sort_order)
 VALUES
 (f.dept_id,f.project_id,f.root_id,'department','QA_STORAGE_DEPT','QA Storage Department',1),
 (f.shelf_id,f.project_id,f.dept_id,'shelf','QA_STORAGE_SHELF','QA Storage Assigned Shelf',1),
 (f.sibling_dept_id,f.project_id,f.root_id,'department','QA_STORAGE_OTHER','QA Storage Other Department',2),
 (f.sibling_shelf_id,f.project_id,f.sibling_dept_id,'shelf','QA_STORAGE_OTHER_SHELF','QA Storage Other Shelf',1);
 UPDATE pg_temp.countflow_storage_qa
 SET shelf_path=project_id::text||'/'||session_id::text||'/'||member_id::text||'/'||shelf_id::text||
  '/shelf-'||floor(extract(epoch from clock_timestamp())*1000)::bigint::text||'-'||gen_random_uuid()::text||'.jpg',
 sibling_shelf_path=project_id::text||'/'||session_id::text||'/'||member_id::text||'/'||sibling_shelf_id::text||
  '/shelf-'||floor(extract(epoch from clock_timestamp())*1000)::bigint::text||'-'||gen_random_uuid()::text||'.jpg';
 SELECT * INTO STRICT f FROM pg_temp.countflow_storage_qa;
 INSERT INTO public.count_sessions(id,project_id,name,status,created_by,operation_code,planned_start_at,schedule_timezone,
  branch_location_id,operation_type,counting_mode,show_expected_quantity,capture_images,require_images,allow_unknown_products)
 VALUES(f.session_id,f.project_id,'QA Storage Scope Operation','planned',f.user_id,'QA-STORAGE-'||substr(f.device_id,8,8),
  now(),'Africa/Cairo',f.root_id,'spot_check','barcode',true,true,false,false);
 INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status)
 VALUES(f.project_id,f.session_id,f.member_id,f.dept_id,'assigned');
 UPDATE public.count_sessions SET status='active' WHERE id=f.session_id;
 INSERT INTO public.count_devices(project_id,member_id,device_id,device_label,platform,app_version,status)
 VALUES(f.project_id,f.member_id,f.device_id,'QA storage rollback device','web','QA-storage-v1','active');
 PERFORM set_config('request.jwt.claim.sub',f.owner_id::text,true);
 INSERT INTO public.count_products(id,project_id,sku,barcode,name,category,base_unit,units,expected_qty,is_active)
 VALUES(f.product_id,f.project_id,'QA-STORAGE-SKU','QA-STORAGE-EAN','QA Storage Product','QA','pcs','[]'::jsonb,0,true);
 INSERT INTO public.count_entries(id,session_id,project_id,product_id,location_id,member_id,client_event_id,quantity,unit,scan_code,device_id,note)
 VALUES(f.sibling_entry_id,f.session_id,f.project_id,f.product_id,f.sibling_shelf_id,f.member_id,gen_random_uuid(),8,'pcs','QA-STORAGE-EAN',f.device_id,'QA storage sibling row');
END
$prepare$;

SELECT set_config('request.jwt.claim.sub',(SELECT user_id::text FROM pg_temp.countflow_storage_qa),true);
SET LOCAL ROLE authenticated;
DO $active$
DECLARE f pg_temp.countflow_storage_qa%ROWTYPE;v_entry public.count_entries;v_rows bigint;v_rejected boolean:=false;v_presence jsonb;
BEGIN
 SELECT * INTO STRICT f FROM pg_temp.countflow_storage_qa;
 v_presence:=public.count_touch_presence(f.session_id,f.device_id,'QA storage rollback device','web','QA-storage-v1','online',f.shelf_id);
 IF coalesce((v_presence->>'ok')::boolean,false) IS DISTINCT FROM true THEN RAISE EXCEPTION 'QA_STORAGE_PRESENCE_FAILED:%',v_presence; END IF;
 v_entry:=public.count_record_entry(f.session_id,f.product_id,f.shelf_id,4,'pcs',f.event_id,'QA-STORAGE-EAN',f.device_id,'QA storage assigned entry');
 IF v_entry.id IS NULL THEN RAISE EXCEPTION 'QA_STORAGE_COUNT_ENTRY_FAILED'; END IF;
 UPDATE pg_temp.countflow_storage_qa SET assigned_entry_id=v_entry.id,
  evidence_path=project_id::text||'/'||session_id::text||'/'||v_entry.id::text||'/'||gen_random_uuid()::text||'.jpg';
 INSERT INTO storage.objects(bucket_id,name,owner,metadata)
 VALUES('shelf-images',f.shelf_path,(SELECT auth.uid()),jsonb_build_object('mimetype','image/jpeg','size',128));
 INSERT INTO public.count_shelf_images(project_id,session_id,member_id,location_id,storage_path,mime_type,size_bytes)
 VALUES(f.project_id,f.session_id,f.member_id,f.shelf_id,f.shelf_path,'image/jpeg',128);
 SELECT count(*) INTO v_rows FROM storage.objects WHERE bucket_id='shelf-images' AND name=f.shelf_path;
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_SHELF_STORAGE_ACTIVE_READ_FAILED'; END IF;
 SELECT count(*) INTO v_rows FROM public.count_shelf_images WHERE storage_path=f.shelf_path;
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_SHELF_METADATA_ACTIVE_READ_FAILED'; END IF;
 INSERT INTO pg_temp.countflow_storage_results VALUES('Shelf image upload to assigned descendant shelf',true,'Parent assignment permits child shelf object and metadata.');

 BEGIN
  INSERT INTO storage.objects(bucket_id,name,owner,metadata)
  VALUES('shelf-images',f.sibling_shelf_path,(SELECT auth.uid()),jsonb_build_object('mimetype','image/jpeg','size',128));
  RAISE EXCEPTION 'QA_SIBLING_SHELF_STORAGE_UPLOAD_WAS_ACCEPTED';
 EXCEPTION WHEN insufficient_privilege THEN v_rejected:=true; END;
 IF NOT v_rejected THEN RAISE EXCEPTION 'QA_SIBLING_SHELF_STORAGE_UPLOAD_NOT_REJECTED'; END IF;
 INSERT INTO pg_temp.countflow_storage_results VALUES('Sibling shelf image object upload rejected',true,'Storage blocks an unrelated sibling shelf.');

 SELECT * INTO STRICT f FROM pg_temp.countflow_storage_qa;
 INSERT INTO storage.objects(bucket_id,name,owner,metadata)
 VALUES('counting-evidence',f.evidence_path,(SELECT auth.uid()),jsonb_build_object('mimetype','image/jpeg','size',128));
 INSERT INTO public.count_entry_images(project_id,entry_id,storage_path,mime_type,size_bytes,caption,uploaded_by)
 VALUES(f.project_id,f.assigned_entry_id,f.evidence_path,'image/jpeg',128,'QA evidence',f.user_id);
 SELECT count(*) INTO v_rows FROM storage.objects WHERE bucket_id='counting-evidence' AND name=f.evidence_path;
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_COUNT_EVIDENCE_ACTIVE_READ_FAILED'; END IF;
 INSERT INTO pg_temp.countflow_storage_results VALUES('Count evidence object upload/read scoped to assignment',true,'Storage file and metadata work for the assigned count entry.');

 BEGIN
  INSERT INTO storage.objects(bucket_id,name,owner,metadata)
  VALUES('counting-evidence',f.sibling_evidence_path,(SELECT auth.uid()),jsonb_build_object('mimetype','image/jpeg','size',128));
  RAISE EXCEPTION 'QA_SIBLING_EVIDENCE_STORAGE_UPLOAD_WAS_ACCEPTED';
 EXCEPTION WHEN insufficient_privilege THEN v_rejected:=true; END;
 IF NOT v_rejected THEN RAISE EXCEPTION 'QA_SIBLING_EVIDENCE_STORAGE_UPLOAD_NOT_REJECTED'; END IF;
 INSERT INTO pg_temp.countflow_storage_results VALUES('Sibling count evidence object upload rejected',true,'Evidence upload outside assigned subtree is rejected.');
END
$active$;

SELECT set_config('request.jwt.claim.sub',(SELECT owner_id::text FROM pg_temp.countflow_storage_qa),true);
DO $close$
DECLARE f pg_temp.countflow_storage_qa%ROWTYPE;v_transition jsonb;v_run uuid;v_result jsonb;v_device_id uuid;
BEGIN
 SELECT * INTO STRICT f FROM pg_temp.countflow_storage_qa;
 v_transition:=public.count_transition_session(f.session_id,'paused');
 IF v_transition->>'status'<>'paused' THEN RAISE EXCEPTION 'QA_STORAGE_PAUSE_FAILED:%',v_transition; END IF;
 PERFORM set_config('request.jwt.claim.sub',f.user_id::text,true);
 v_result:=public.count_report_device_queue(f.session_id,f.device_id,0,NULL);
 IF coalesce((v_result->>'ok')::boolean,false) IS DISTINCT FROM true THEN RAISE EXCEPTION 'QA_STORAGE_ACK_PAUSE_FAILED:%',v_result; END IF;
 PERFORM set_config('request.jwt.claim.sub',f.owner_id::text,true);
 v_run:=public.count_reconcile_session(f.session_id);
 v_result:=public.count_approve_reconciliation(v_run);
 IF v_result->>'session_status'<>'review' THEN RAISE EXCEPTION 'QA_STORAGE_APPROVAL_FAILED:%',v_result; END IF;
 PERFORM set_config('request.jwt.claim.sub',f.user_id::text,true);
 v_result:=public.count_report_device_queue(f.session_id,f.device_id,0,NULL);
 IF coalesce((v_result->>'ok')::boolean,false) IS DISTINCT FROM true THEN RAISE EXCEPTION 'QA_STORAGE_ACK_REVIEW_FAILED:%',v_result; END IF;
 PERFORM set_config('request.jwt.claim.sub',f.owner_id::text,true);
 v_result:=public.count_transition_session(f.session_id,'completed');
 IF v_result->>'status'<>'completed' THEN RAISE EXCEPTION 'QA_STORAGE_COMPLETE_FAILED:%',v_result; END IF;
 SELECT id INTO v_device_id FROM public.count_devices WHERE project_id=f.project_id AND member_id=f.member_id AND device_id=f.device_id;
 v_result:=public.count_set_device_status(v_device_id,'revoked');
 IF v_result->>'status'<>'revoked' THEN RAISE EXCEPTION 'QA_STORAGE_DEVICE_REVOKE_FAILED:%',v_result; END IF;
END
$close$;

SELECT set_config('request.jwt.claim.sub',(SELECT user_id::text FROM pg_temp.countflow_storage_qa),true);
SET LOCAL ROLE authenticated;
DO $history$
DECLARE f pg_temp.countflow_storage_qa%ROWTYPE;v_rows bigint;
BEGIN
 SELECT * INTO STRICT f FROM pg_temp.countflow_storage_qa;
 SELECT count(*) INTO v_rows FROM storage.objects WHERE bucket_id='shelf-images' AND name=f.shelf_path;
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_COMPLETED_SHELF_OBJECT_READ_FAILED'; END IF;
 SELECT count(*) INTO v_rows FROM public.count_shelf_images WHERE storage_path=f.shelf_path;
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_COMPLETED_SHELF_METADATA_READ_FAILED'; END IF;
 SELECT count(*) INTO v_rows FROM storage.objects WHERE bucket_id='counting-evidence' AND name=f.evidence_path;
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_COMPLETED_EVIDENCE_OBJECT_READ_FAILED'; END IF;
 SELECT count(*) INTO v_rows FROM public.count_entry_images WHERE storage_path=f.evidence_path;
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_COMPLETED_EVIDENCE_METADATA_READ_FAILED'; END IF;
 INSERT INTO pg_temp.countflow_storage_results VALUES('Completed historical shelf/evidence image read after device revoke',true,'Historical image objects remain readable after completion and device revocation.');
END
$history$;
RESET ROLE;
SELECT * FROM pg_temp.countflow_storage_results ORDER BY test_name;
ROLLBACK;

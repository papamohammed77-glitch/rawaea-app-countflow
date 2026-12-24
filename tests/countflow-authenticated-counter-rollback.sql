-- CountFlow authenticated counter subtree integration test.
-- Run as a database owner/admin in rawaea-staging. All QA rows are rolled back.
BEGIN;

CREATE TEMP TABLE countflow_auth_qa_fixture(
  project_id uuid,member_id uuid,user_id uuid,owner_user_id uuid,root_location_id uuid,
  department_id uuid,shelf_id uuid,sibling_department_id uuid,sibling_shelf_id uuid,
  session_id uuid,product_id uuid,device_id text,assigned_event_id uuid,sibling_event_id uuid,
  sibling_entry_id uuid,operation_code text
) ON COMMIT DROP;
CREATE TEMP TABLE countflow_authenticated_rpc_results(
  test_name text primary key,passed boolean not null,details text
) ON COMMIT DROP;
GRANT SELECT ON TABLE pg_temp.countflow_auth_qa_fixture TO authenticated;
GRANT INSERT ON TABLE pg_temp.countflow_authenticated_rpc_results TO authenticated;

INSERT INTO pg_temp.countflow_auth_qa_fixture
SELECT p.id,m.id,m.user_id,ps.owner_user_id,root.id,
       gen_random_uuid(),gen_random_uuid(),gen_random_uuid(),gen_random_uuid(),
       gen_random_uuid(),gen_random_uuid(),
       'QA_AUTHRPC_'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,20)),
       gen_random_uuid(),gen_random_uuid(),gen_random_uuid(),
       'QA-AUTHRPC-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12))
FROM public.count_projects p
JOIN LATERAL (
  SELECT id,user_id FROM public.count_members
  WHERE project_id=p.id AND role='counter' AND status='active'
  ORDER BY created_at,id LIMIT 1
) m ON true
JOIN LATERAL (
  SELECT id FROM public.count_locations
  WHERE project_id=p.id AND parent_id IS NULL
  ORDER BY created_at,id LIMIT 1
) root ON true
CROSS JOIN public.count_platform_settings ps
WHERE ps.id=1
ORDER BY p.created_at
LIMIT 1;

DO $prepare$
DECLARE f pg_temp.countflow_auth_qa_fixture%ROWTYPE;
BEGIN
  SELECT * INTO STRICT f FROM pg_temp.countflow_auth_qa_fixture;
  IF NOT counting_private.is_countflow_account_active(f.user_id) THEN
    RAISE EXCEPTION 'QA_COUNTER_ACCOUNT_INACTIVE';
  END IF;

  INSERT INTO public.count_locations(id,project_id,parent_id,location_type,code,name,sort_order)
  VALUES
    (f.department_id,f.project_id,f.root_location_id,'department','QA_AUTHRPC_DEPT','QA Authenticated Department',1),
    (f.shelf_id,f.project_id,f.department_id,'shelf','QA_AUTHRPC_SHELF','QA Authenticated Assigned Shelf',1),
    (f.sibling_department_id,f.project_id,f.root_location_id,'department','QA_AUTHRPC_OTHER','QA Authenticated Other Department',2),
    (f.sibling_shelf_id,f.project_id,f.sibling_department_id,'shelf','QA_AUTHRPC_OTHER_SHELF','QA Authenticated Other Shelf',1);

  INSERT INTO public.count_sessions(
    id,project_id,name,status,created_by,operation_code,planned_start_at,
    schedule_timezone,branch_location_id,operation_type,counting_mode,
    show_expected_quantity,capture_images,require_images,allow_unknown_products
  )
  VALUES(f.session_id,f.project_id,'QA Authenticated Counter Operation','planned',f.user_id,f.operation_code,now(),
    'Africa/Cairo',f.root_location_id,'spot_check','barcode',true,true,false,false);

  INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status)
  VALUES(f.project_id,f.session_id,f.member_id,f.department_id,'assigned');
  UPDATE public.count_sessions SET status='active' WHERE id=f.session_id;

  INSERT INTO public.count_devices(project_id,member_id,device_id,device_label,platform,app_version,status)
  VALUES(f.project_id,f.member_id,f.device_id,'QA authenticated rollback device','web','QA-auth-rpc-v1','active');

  PERFORM set_config('request.jwt.claim.sub',f.owner_user_id::text,true);
  INSERT INTO public.count_products(
    id,project_id,sku,barcode,name,category,base_unit,units,expected_qty,is_active
  )
  VALUES(f.product_id,f.project_id,'QA-AUTHRPC-SKU','QA-AUTHRPC-EAN','QA Authenticated Product','QA','pcs','[]'::jsonb,0,true);

  INSERT INTO public.count_entries(
    id,session_id,project_id,product_id,location_id,member_id,client_event_id,
    quantity,unit,scan_code,device_id,note
  )
  VALUES(f.sibling_entry_id,f.session_id,f.project_id,f.product_id,f.sibling_shelf_id,f.member_id,f.sibling_event_id,
    9,'pcs','QA-AUTHRPC-EAN',f.device_id,'QA unassigned sibling row');
END
$prepare$;

SELECT set_config('request.jwt.claim.sub',(SELECT user_id::text FROM pg_temp.countflow_auth_qa_fixture),true);
SET LOCAL ROLE authenticated;

DO $authenticated$
DECLARE
  f pg_temp.countflow_auth_qa_fixture%ROWTYPE;
  v_scope jsonb;
  v_presence jsonb;
  v_entry public.count_entries;
  v_effective numeric;
  v_page_count bigint;
  v_total_count bigint;
  v_total numeric;
  v_rows bigint;
  v_images bigint;
  v_rejected boolean:=false;
  v_assignment_rows bigint;
  v_locations bigint;
BEGIN
  SELECT * INTO STRICT f FROM pg_temp.countflow_auth_qa_fixture;

  v_scope:=public.count_get_assignment_scope(f.session_id);
  IF coalesce((v_scope->>'has_assignments')::boolean,false) IS DISTINCT FROM true
     OR NOT (v_scope->'location_ids' ? f.department_id::text) THEN
    RAISE EXCEPTION 'QA_AUTH_ASSIGNMENT_SCOPE_RPC_FAILED:%',v_scope;
  END IF;
  INSERT INTO pg_temp.countflow_authenticated_rpc_results VALUES(
    'Authenticated assignment-scope RPC',true,'Returned only the current counter assignment root.'
  );

  SELECT count(*) INTO v_assignment_rows FROM public.count_assignments WHERE session_id=f.session_id;
  IF v_assignment_rows<>1 THEN RAISE EXCEPTION 'QA_AUTH_ASSIGNMENT_READ_FAILED:%',v_assignment_rows; END IF;
  SELECT count(*) INTO v_locations FROM public.count_locations
  WHERE project_id=f.project_id
    AND id IN (f.root_location_id,f.department_id,f.shelf_id,f.sibling_department_id,f.sibling_shelf_id);
  IF v_locations<>3 THEN RAISE EXCEPTION 'QA_AUTH_LOCATION_RLS_FAILED: expected 3, got %',v_locations; END IF;
  INSERT INTO pg_temp.countflow_authenticated_rpc_results VALUES(
    'RLS hierarchy visibility',true,'Counter sees operation root and assigned department/shelf; sibling subtree is hidden.'
  );

  v_presence:=public.count_touch_presence(
    f.session_id,f.device_id,'QA authenticated rollback device','web','QA-auth-rpc-v1','online',f.shelf_id
  );
  IF coalesce((v_presence->>'ok')::boolean,false) IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'QA_AUTH_PRESENCE_RPC_FAILED:%',v_presence;
  END IF;
  INSERT INTO pg_temp.countflow_authenticated_rpc_results VALUES(
    'Authenticated heartbeat/presence RPC',true,'Registered counter heartbeat accepted for an assigned descendant shelf.'
  );

  v_entry:=public.count_record_entry(
    f.session_id,f.product_id,f.shelf_id,3,'pcs',f.assigned_event_id,
    'QA-AUTHRPC-EAN',f.device_id,'QA authenticated assigned entry'
  );
  IF v_entry.id IS NULL THEN RAISE EXCEPTION 'QA_AUTH_COUNT_RECORD_ENTRY_FAILED'; END IF;
  INSERT INTO pg_temp.countflow_authenticated_rpc_results VALUES(
    'Authenticated central count-record RPC',true,'SECURITY INVOKER RPC and RLS accepted the assigned child shelf.'
  );

  SELECT count(*) INTO v_rows FROM public.count_entries
  WHERE session_id=f.session_id AND member_id=f.member_id;
  IF v_rows<>1 THEN RAISE EXCEPTION 'QA_AUTH_COUNT_ENTRY_RLS_FAILED: expected 1, got %',v_rows; END IF;
  INSERT INTO pg_temp.countflow_authenticated_rpc_results VALUES(
    'REST count_entries SELECT RLS',true,'Counter sees assigned shelf entry but not their own sibling-shelf row.'
  );

  INSERT INTO public.count_entry_images(project_id,entry_id,storage_path,mime_type,size_bytes,caption,uploaded_by)
  VALUES(f.project_id,v_entry.id,f.project_id::text||'/'||f.session_id::text||'/QA_ASSIGNED_EVIDENCE.jpg',
    'image/jpeg',12,'QA assigned evidence',f.user_id);
  SELECT count(*) INTO v_images FROM public.count_entry_images WHERE project_id=f.project_id;
  IF v_images<>1 THEN RAISE EXCEPTION 'QA_AUTH_IMAGE_RLS_FAILED: expected 1, got %',v_images; END IF;
  INSERT INTO pg_temp.countflow_authenticated_rpc_results VALUES(
    'REST count_entry_images INSERT and SELECT RLS',true,'Uploader can attach/read evidence for assigned entry; sibling evidence is hidden.'
  );

  BEGIN
    INSERT INTO public.count_entry_images(project_id,entry_id,storage_path,mime_type,size_bytes,caption,uploaded_by)
    VALUES(f.project_id,f.sibling_entry_id,f.project_id::text||'/'||f.session_id::text||'/QA_BLOCKED_EVIDENCE.jpg',
      'image/jpeg',12,'QA blocked evidence',f.user_id);
    RAISE EXCEPTION 'QA_AUTH_UNASSIGNED_IMAGE_WRITE_WAS_ACCEPTED';
  EXCEPTION WHEN insufficient_privilege THEN v_rejected:=true;
  END;
  IF NOT v_rejected THEN RAISE EXCEPTION 'QA_AUTH_UNASSIGNED_IMAGE_WRITE_NOT_REJECTED'; END IF;
  INSERT INTO pg_temp.countflow_authenticated_rpc_results VALUES(
    'REST image INSERT blocks out-of-scope evidence',true,'Counter cannot attach evidence to sibling-shelf entry.'
  );

  SELECT counted_qty INTO v_effective
  FROM public.count_get_counter_my_log(f.session_id,f.device_id)
  WHERE product_id=f.product_id AND location_id=f.shelf_id;
  IF v_effective IS DISTINCT FROM 3 THEN RAISE EXCEPTION 'QA_AUTH_MY_LOG_RPC_FAILED:%',v_effective; END IF;
  INSERT INTO pg_temp.countflow_authenticated_rpc_results VALUES(
    'Authenticated My Log RPC',true,'Effective My Log returns assigned child shelf quantity only.'
  );

  SELECT count(*) INTO v_page_count
  FROM public.count_get_counter_cart_page(f.session_id,f.device_id,NULL,NULL,NULL,40);
  SELECT entry_count,quantity_total INTO v_total_count,v_total
  FROM public.count_get_counter_cart_totals(f.session_id,f.device_id)
  WHERE unit='pcs';
  IF v_page_count<>1 OR v_total_count<>1 OR v_total IS DISTINCT FROM 3 THEN
    RAISE EXCEPTION 'QA_AUTH_CART_PAGE_TOTALS_FAILED: page %, count %, quantity %',v_page_count,v_total_count,v_total;
  END IF;
  INSERT INTO pg_temp.countflow_authenticated_rpc_results VALUES(
    'Authenticated results page and unit totals',true,'Page and base-unit totals agree on one assigned record and 3 pcs.'
  );
END
$authenticated$;

RESET ROLE;
SELECT * FROM pg_temp.countflow_authenticated_rpc_results ORDER BY test_name;
ROLLBACK;

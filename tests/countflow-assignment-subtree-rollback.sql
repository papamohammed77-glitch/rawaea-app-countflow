-- CountFlow assigned-subtree production verification.
-- Execute as an administrative SQL role on rawaea-staging. ALL inserted QA_ rows are rolled back.
BEGIN;
CREATE TEMP TABLE countflow_scope_test_results(test_name text primary key,passed boolean not null,details text) ON COMMIT DROP;

DO $countflow_scope_test$
DECLARE
  v_project uuid;
  v_root uuid;
  v_member uuid;
  v_user uuid;
  v_owner uuid;
  v_department uuid:=gen_random_uuid();
  v_shelf uuid:=gen_random_uuid();
  v_sibling_department uuid:=gen_random_uuid();
  v_sibling_shelf uuid:=gen_random_uuid();
  v_session uuid:=gen_random_uuid();
  v_product uuid:=gen_random_uuid();
  v_device text:='QA_CFSCOPE_'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,20));
  v_event uuid:=gen_random_uuid();
  v_code text:='QA-CFSCOPE-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12));
  v_effective numeric;
  v_page_count bigint;
  v_total_count bigint;
  v_total numeric;
BEGIN
  SELECT id INTO v_project FROM public.count_projects ORDER BY created_at LIMIT 1;
  SELECT id,user_id INTO v_member,v_user FROM public.count_members
   WHERE project_id=v_project AND role='counter' AND status='active'
   ORDER BY created_at,id LIMIT 1;
  SELECT id INTO v_root FROM public.count_locations
   WHERE project_id=v_project AND parent_id IS NULL AND location_type IN ('branch','site')
   ORDER BY created_at,id LIMIT 1;
  SELECT owner_user_id INTO v_owner FROM public.count_platform_settings WHERE id=1;
  IF v_project IS NULL OR v_member IS NULL OR v_user IS NULL OR v_root IS NULL OR v_owner IS NULL THEN
    RAISE EXCEPTION 'QA_COUNTFLOW_FIXTURE_NOT_READY';
  END IF;

  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
  IF NOT counting_private.is_countflow_account_active(v_user)
     OR NOT counting_private.has_project_permission(v_project,'count.entry.create') THEN
    RAISE EXCEPTION 'QA_COUNTER_MEMBERSHIP_OR_PERMISSION_NOT_READY';
  END IF;

  INSERT INTO public.count_locations(id,project_id,parent_id,location_type,code,name,sort_order)
  VALUES
    (v_department,v_project,v_root,'department','QA_CFSCOPE_DEPT','QA Assigned Department',1),
    (v_shelf,v_project,v_department,'shelf','QA_CFSCOPE_SHELF','QA Assigned Shelf',1),
    (v_sibling_department,v_project,v_root,'department','QA_CFSCOPE_OTHER','QA Unassigned Department',2),
    (v_sibling_shelf,v_project,v_sibling_department,'shelf','QA_CFSCOPE_OTHER_SHELF','QA Unassigned Shelf',1);

  INSERT INTO public.count_sessions(
    id,project_id,name,status,created_by,operation_code,planned_start_at,
    schedule_timezone,branch_location_id,operation_type,counting_mode,
    show_expected_quantity,capture_images,require_images,allow_unknown_products
  )
  VALUES(v_session,v_project,'QA CFSCOPE Subtree Operation','planned',v_user,v_code,now(),
    'Africa/Cairo',v_root,'spot_check','barcode',true,false,false,false);

  INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status)
  VALUES(v_project,v_session,v_member,v_department,'assigned');

  IF NOT counting_private.member_has_location_assignment(v_session,v_member,v_shelf)
     OR counting_private.member_has_location_assignment(v_session,v_member,v_root)
     OR counting_private.member_has_location_assignment(v_session,v_member,v_sibling_shelf) THEN
    RAISE EXCEPTION 'QA_WRITE_SCOPE_CONTRACT_FAILED';
  END IF;
  INSERT INTO pg_temp.countflow_scope_test_results VALUES
    ('Write scope includes descendants only',true,'Assigned department is writable; branch ancestor and sibling shelf are not.');

  BEGIN
    INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status)
    VALUES(v_project,v_session,v_member,v_shelf,'assigned');
    RAISE EXCEPTION 'QA_OVERLAPPING_ASSIGNMENT_INSERT_WAS_ACCEPTED';
  EXCEPTION WHEN check_violation THEN
    IF SQLERRM<>'COUNT_ASSIGNMENT_SCOPE_OVERLAP' THEN RAISE; END IF;
  END;
  INSERT INTO pg_temp.countflow_scope_test_results VALUES
    ('Parent/child overlapping assignment rejected',true,'Database trigger rejected assigning a child already covered by its parent assignment.');

  UPDATE public.count_sessions SET status='active' WHERE id=v_session;
  IF NOT counting_private.member_can_read_location_assignment(v_session,v_member,v_shelf)
     OR counting_private.member_can_read_location_assignment(v_session,v_member,v_sibling_shelf)
     OR counting_private.member_can_read_location_assignment(v_session,v_member,v_root) THEN
    RAISE EXCEPTION 'QA_MEMBER_EFFECTIVE_READ_SCOPE_FAILED';
  END IF;
  IF NOT counting_private.counter_can_read_location(v_project,v_root)
     OR NOT counting_private.counter_can_read_location(v_project,v_department)
     OR NOT counting_private.counter_can_read_location(v_project,v_shelf)
     OR counting_private.counter_can_read_location(v_project,v_sibling_shelf) THEN
    RAISE EXCEPTION 'QA_RLS_LOCATION_VISIBILITY_SCOPE_FAILED';
  END IF;
  INSERT INTO pg_temp.countflow_scope_test_results VALUES
    ('Active RLS exposes subtree plus navigation ancestors',true,'Branch, department and shelf are visible; the sibling subtree is hidden.');

  INSERT INTO public.count_devices(project_id,member_id,device_id,device_label,platform,app_version,status)
  VALUES(v_project,v_member,v_device,'QA rollback device','web','QA-subtree-v1','active');

  PERFORM set_config('request.jwt.claim.sub',v_owner::text,true);
  INSERT INTO public.count_products(id,project_id,sku,barcode,name,category,base_unit,units,expected_qty,is_active)
  VALUES(v_product,v_project,'QA-CFSCOPE-SKU','QA-CFSCOPE-EAN','QA Subtree Product','QA','pcs','[]'::jsonb,5,true);
  PERFORM set_config('request.jwt.claim.sub',v_user::text,true);

  PERFORM public.count_record_entry(v_session,v_product,v_shelf,5,'pcs',v_event,'QA-CFSCOPE-EAN',v_device,'QA transaction rollback');

  SELECT counted_qty INTO v_effective
  FROM public.count_get_counter_my_log(v_session,v_device)
  WHERE product_id=v_product AND location_id=v_shelf;
  IF v_effective IS DISTINCT FROM 5 THEN RAISE EXCEPTION 'QA_MEMBER_MY_LOG_EFFECTIVE_COUNT_FAILED:%',v_effective; END IF;
  INSERT INTO pg_temp.countflow_scope_test_results VALUES
    ('Central count RPC writes to assigned child shelf',true,'Production count_record_entry accepted the assigned descendant shelf.');

  SELECT count(*) INTO v_page_count
  FROM public.count_get_counter_cart_page(v_session,v_device,NULL,NULL,NULL,40);
  SELECT entry_count,quantity_total INTO v_total_count,v_total
  FROM public.count_get_counter_cart_totals(v_session,v_device)
  WHERE unit='pcs';
  IF v_page_count<>1 OR v_total_count<>1 OR v_total IS DISTINCT FROM 5 THEN
    RAISE EXCEPTION 'QA_ACTIVE_CART_HISTORY_FAILED:page %, total count %, quantity %',v_page_count,v_total_count,v_total;
  END IF;
  INSERT INTO pg_temp.countflow_scope_test_results VALUES
    ('Active My Log page and base-unit totals align',true,'One assigned child-shelf count appears with the expected base-unit total.');
END
$countflow_scope_test$;

SELECT * FROM pg_temp.countflow_scope_test_results ORDER BY test_name;
ROLLBACK;

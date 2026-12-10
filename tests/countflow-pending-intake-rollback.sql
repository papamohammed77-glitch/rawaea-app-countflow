-- LVE-847 — Unknown field intake / delayed approval E2E rollback suite
-- Target: rawaea-staging only. All QA_ rows are created inside one transaction and rolled back.
-- Run only after the pending-intake migrations are reconciled in supabase_migrations.schema_migrations.

BEGIN;

DO $qa_capture_and_approve$
DECLARE
  v_project uuid := '46a64b12-a436-47da-bf8c-0a8de27fbd2b';
  v_branch uuid := '28fc0cc7-d03d-4a23-8dbe-25924fafcbbd';
  v_counter_member uuid := '6ca8c814-a2d4-49d1-8ea5-ace38663e7f5';
  v_counter_user uuid := 'd85a1474-888d-4e4e-883b-abe245ba7d7a';
  v_auditor_user uuid := 'a720bfc2-b3de-4aa6-8020-1b8ba48ed295';
  v_session uuid := gen_random_uuid();
  v_site_intake uuid := gen_random_uuid();
  v_shelf_intake uuid := gen_random_uuid();
  v_product_intake uuid := gen_random_uuid();
  v_device text := 'QA_PENDING_DEVICE_'||replace(gen_random_uuid()::text,'-','');
  v_site_code text := 'QA_PENDING_SITE_'||replace(gen_random_uuid()::text,'-','');
  v_shelf_code text := 'QA_PENDING_SHELF_'||replace(gen_random_uuid()::text,'-','');
  v_gtin12 text;
  v_gtin text;
  v_digit_sum integer := 0;
  v_resolution jsonb;
  v_alias jsonb;
  v_entry public.count_entries;
  v_site_id uuid;
  v_raw_unit text;
  v_approved_unit text;
  v_count bigint;
  v_error text;
  v_captured timestamptz := now();
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.count_locations WHERE id=v_branch AND project_id=v_project) THEN
    RAISE EXCEPTION 'QA_ROOT_BRANCH_NOT_FOUND';
  END IF;

  -- Generate an unused, valid EAN-13 for a repeatable structural test.
  v_gtin12:=lpad((floor(random()*999999999999))::bigint::text,12,'0');
  FOR i IN 1..12 LOOP
    v_digit_sum:=v_digit_sum+substring(v_gtin12,i,1)::integer*
      CASE WHEN i%2=0 THEN 3 ELSE 1 END;
  END LOOP;
  v_gtin:=v_gtin12||((10-(v_digit_sum%10))%10)::text;
  IF NOT counting_private.is_valid_gtin(v_gtin) THEN RAISE EXCEPTION 'QA_GENERATED_GTIN_INVALID'; END IF;

  PERFORM set_config('request.jwt.claim.sub',v_counter_user::text,true);
  INSERT INTO public.count_sessions(
    id,project_id,name,status,created_by,branch_location_id,site_location_id,
    planned_start_at,operation_type
  ) VALUES(
    v_session,v_project,'QA_PENDING_UNKNOWN_INTAKE','planned',v_counter_user,
    v_branch,v_branch,v_captured-interval '1 minute','audit'
  );
  UPDATE public.count_sessions SET status='active' WHERE id=v_session;
  INSERT INTO public.count_assignments(id,session_id,member_id,project_id,location_id,status)
  VALUES(gen_random_uuid(),v_session,v_counter_member,v_project,v_branch,'assigned');
  INSERT INTO public.count_devices(project_id,member_id,device_id,device_label,status)
  VALUES(v_project,v_counter_member,v_device,'QA pending intake device','active');

  -- Capture three unknown entities. The product has no product_id and is not yet a count entry.
  PERFORM public.count_submit_pending_intake(
    p_intake_id=>v_site_intake,p_session_id=>v_session,p_device_id=>v_device,
    p_scan_kind=>'site',p_scan_code=>v_site_code,
    p_site_parent_location_id=>v_branch,p_counted_at=>v_captured
  );
  PERFORM public.count_submit_pending_intake(
    p_intake_id=>v_shelf_intake,p_session_id=>v_session,p_device_id=>v_device,
    p_scan_kind=>'shelf',p_scan_code=>v_shelf_code,
    p_site_intake_id=>v_site_intake,p_counted_at=>v_captured
  );
  PERFORM public.count_submit_pending_intake(
    p_intake_id=>v_product_intake,p_session_id=>v_session,p_device_id=>v_device,
    p_scan_kind=>'product',p_scan_code=>v_gtin,
    p_site_intake_id=>v_site_intake,p_shelf_intake_id=>v_shelf_intake,
    p_quantity=>7,p_unit=>'وحدة ميدانية غير معروفة',p_note=>'QA pending quantity',
    p_counted_at=>v_captured
  );

  -- A transport retry is idempotent; reusing the key with changed content is rejected.
  PERFORM public.count_submit_pending_intake(
    p_intake_id=>v_product_intake,p_session_id=>v_session,p_device_id=>v_device,
    p_scan_kind=>'product',p_scan_code=>v_gtin,
    p_site_intake_id=>v_site_intake,p_shelf_intake_id=>v_shelf_intake,
    p_quantity=>7,p_unit=>'وحدة ميدانية غير معروفة',p_note=>'QA pending quantity',
    p_counted_at=>v_captured
  );
  BEGIN
    PERFORM public.count_submit_pending_intake(
      p_intake_id=>v_product_intake,p_session_id=>v_session,p_device_id=>v_device,
      p_scan_kind=>'product',p_scan_code=>v_gtin,
      p_site_intake_id=>v_site_intake,p_shelf_intake_id=>v_shelf_intake,
      p_quantity=>8,p_unit=>'كرتونة',p_note=>'QA changed payload',
      p_counted_at=>v_captured
    );
    RAISE EXCEPTION 'QA_EXPECTED_IDEMPOTENCY_REJECTION_MISSING';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error <> 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD' THEN RAISE; END IF;
  END;

  SELECT count(*) INTO v_count FROM public.count_pending_intakes WHERE session_id=v_session;
  IF v_count<>3 THEN RAISE EXCEPTION 'QA_PENDING_CAPTURE_COUNT_MISMATCH:%',v_count; END IF;
  SELECT count(*) INTO v_count FROM public.count_entries WHERE session_id=v_session;
  IF v_count<>0 THEN RAISE EXCEPTION 'QA_UNKNOWN_QUANTITY_POSTED_BEFORE_APPROVAL:%',v_count; END IF;

  -- The auditor has approval permission only, never the general counter-create permission.
  PERFORM set_config('request.jwt.claim.sub',v_auditor_user::text,true);
  IF counting_private.has_project_permission(v_project,'count.entry.create') THEN
    RAISE EXCEPTION 'QA_AUDITOR_HAS_GENERAL_COUNT_CREATE';
  END IF;
  IF NOT counting_private.has_project_permission(v_project,'count.pending.resolve') THEN
    RAISE EXCEPTION 'QA_AUDITOR_PENDING_APPROVAL_PERMISSION_MISSING';
  END IF;

  v_resolution:=public.count_resolve_pending_intake(
    p_intake_id=>v_site_intake,
    p_new_location=>jsonb_build_object('name','QA Pending Branch','location_type','branch'),
    p_resolution_note=>'QA create branch'
  );
  IF v_resolution->>'status'<>'resolved' THEN RAISE EXCEPTION 'QA_SITE_RESOLUTION_FAILED:%',v_resolution; END IF;

  v_resolution:=public.count_resolve_pending_intake(
    p_intake_id=>v_shelf_intake,
    p_new_location=>jsonb_build_object('name','QA Pending Shelf','location_type','shelf'),
    p_resolution_note=>'QA create shelf'
  );
  IF v_resolution->>'status'<>'resolved' THEN RAISE EXCEPTION 'QA_SHELF_RESOLUTION_FAILED:%',v_resolution; END IF;

  v_resolution:=public.count_resolve_pending_intake(
    p_intake_id=>v_product_intake,
    p_new_product=>jsonb_build_object('name','QA Unknown Product','base_unit','قطعة','category','QA','units',jsonb_build_array(jsonb_build_object('name','كرتونة','factor_to_base',12))),
    p_resolution_note=>'QA create product',p_approved_unit=>'كرتونة'
  );
  IF v_resolution->>'status'<>'resolved' OR nullif(v_resolution->>'count_entry_id','') IS NULL THEN
    RAISE EXCEPTION 'QA_PRODUCT_RESOLUTION_FAILED:%',v_resolution;
  END IF;

  SELECT * INTO v_entry FROM public.count_entries WHERE id=(v_resolution->>'count_entry_id')::uuid;
  IF NOT FOUND OR v_entry.member_id<>v_counter_member OR v_entry.quantity<>7
    OR v_entry.unit<>'كرتونة' OR v_entry.unit_factor_to_base<>12 OR v_entry.base_quantity<>84 OR v_entry.scan_code<>v_gtin
    OR v_entry.device_id<>v_device OR v_entry.counted_at<>v_captured THEN
    RAISE EXCEPTION 'QA_APPROVED_ENTRY_ORIGINAL_COUNTER_ATTRIBUTION_MISMATCH';
  END IF;

  v_resolution:=public.count_resolve_pending_intake(p_intake_id=>v_product_intake);
  IF v_resolution->>'status'<>'already_resolved' THEN RAISE EXCEPTION 'QA_APPROVAL_REPLAY_NOT_IDEMPOTENT'; END IF;
  SELECT i.unit,r.approved_unit INTO v_raw_unit,v_approved_unit FROM public.count_pending_intakes i JOIN public.count_pending_intake_resolutions r ON r.intake_id=i.id WHERE i.id=v_product_intake;
  IF v_raw_unit<>'وحدة ميدانية غير معروفة' OR v_approved_unit<>'كرتونة' THEN RAISE EXCEPTION 'QA_RAW_AND_APPROVED_UNITS_NOT_PRESERVED_SEPARATELY'; END IF;
  SELECT count(*) INTO v_count FROM public.count_entries WHERE session_id=v_session;
  IF v_count<>1 THEN RAISE EXCEPTION 'QA_DUPLICATE_OR_MISSING_APPROVED_ENTRY:%',v_count; END IF;

  PERFORM set_config('request.jwt.claim.sub',v_counter_user::text,true);
  SELECT resolved_location_id INTO v_site_id FROM public.count_pending_intake_resolutions WHERE intake_id=v_site_intake;
  v_alias:=public.count_resolve_location_barcode_alias(v_session,v_site_code);
  IF v_alias->>'id' IS DISTINCT FROM v_site_id::text THEN RAISE EXCEPTION 'QA_SITE_BARCODE_ALIAS_NOT_RESOLVED'; END IF;
  v_alias:=public.count_resolve_product_barcode_alias(v_session,v_gtin);
  IF v_alias->>'id' IS DISTINCT FROM v_entry.product_id::text THEN
    RAISE EXCEPTION 'QA_PRODUCT_BARCODE_ALIAS_NOT_RESOLVED';
  END IF;
  RAISE NOTICE 'QA_PENDING_CAPTURE_AND_APPROVAL_PASS: 3 pending captures; no early count entry; auditor does not have general count-create; one approved count entry; original counter/device/time preserved; replay idempotent; site and product aliases resolve';
END;
$qa_capture_and_approve$;

DO $qa_assignment_scope$
DECLARE
  v_project uuid := '46a64b12-a436-47da-bf8c-0a8de27fbd2b';
  v_branch uuid := '28fc0cc7-d03d-4a23-8dbe-25924fafcbbd';
  v_counter_member uuid := '91a42ffe-e14d-49d7-9f50-4f41521028f8';
  v_counter_user uuid := '4857b07c-4a54-4718-b8a2-daa5991a2acb';
  v_session uuid := gen_random_uuid();
  v_department uuid := gen_random_uuid();
  v_site_intake uuid := gen_random_uuid();
  v_shelf_intake uuid := gen_random_uuid();
  v_product_intake uuid := gen_random_uuid();
  v_device text := 'QA_PENDING_DEVICE_'||replace(gen_random_uuid()::text,'-','');
  v_error text;
  v_count bigint;
  v_captured timestamptz := now();
BEGIN
  PERFORM set_config('request.jwt.claim.sub',v_counter_user::text,true);
  INSERT INTO public.count_locations(id,project_id,parent_id,location_type,code,name)
  VALUES(v_department,v_project,v_branch,'department','QA_PENDING_DEPT','QA Pending Department');
  INSERT INTO public.count_sessions(
    id,project_id,name,status,created_by,branch_location_id,site_location_id,planned_start_at,operation_type
  ) VALUES(
    v_session,v_project,'QA_PENDING_SCOPE_GUARD','planned',v_counter_user,v_branch,v_branch,
    v_captured-interval '1 minute','audit'
  );
  UPDATE public.count_sessions SET status='active' WHERE id=v_session;
  INSERT INTO public.count_assignments(id,session_id,member_id,project_id,location_id,status)
  VALUES(gen_random_uuid(),v_session,v_counter_member,v_project,v_department,'assigned');
  INSERT INTO public.count_devices(project_id,member_id,device_id,device_label,status)
  VALUES(v_project,v_counter_member,v_device,'QA pending narrow-scope device','active');

  BEGIN
    PERFORM public.count_submit_pending_intake(
      p_intake_id=>gen_random_uuid(),p_session_id=>v_session,p_device_id=>v_device,
      p_scan_kind=>'site',p_scan_code=>'QA_SCOPE_ESCAPE',
      p_site_parent_location_id=>v_branch,p_counted_at=>v_captured
    );
    RAISE EXCEPTION 'QA_EXPECTED_PARENT_SCOPE_REJECTION_MISSING';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error <> 'SITE_PARENT_OUTSIDE_ASSIGNMENT' THEN RAISE; END IF;
  END;

  BEGIN
    PERFORM public.count_submit_pending_intake(
      p_intake_id=>gen_random_uuid(),p_session_id=>v_session,p_device_id=>v_device,
      p_scan_kind=>'site',p_scan_code=>'QA_NULL_PARENT_SCOPE_ESCAPE',p_counted_at=>v_captured
    );
    RAISE EXCEPTION 'QA_EXPECTED_NULL_PARENT_SCOPE_REJECTION_MISSING';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error <> 'SITE_PARENT_SCOPE_REQUIRED' THEN RAISE; END IF;
  END;

  -- An assigned descendant counter may use the known operation branch as navigation context.
  -- The actual unknown shelf remains pending and cannot be posted before approval.
  PERFORM public.count_submit_pending_intake(
    p_intake_id=>v_shelf_intake,p_session_id=>v_session,p_device_id=>v_device,
    p_scan_kind=>'shelf',p_scan_code=>'QA_UNKNOWN_SHELF_UNDER_ASSIGNED_DEPARTMENT',
    p_site_location_id=>v_branch,p_counted_at=>v_captured
  );
  PERFORM public.count_submit_pending_intake(
    p_intake_id=>v_product_intake,p_session_id=>v_session,p_device_id=>v_device,
    p_scan_kind=>'product',p_scan_code=>'QA_UNKNOWN_PRODUCT_UNDER_ASSIGNED_DEPARTMENT',
    p_site_location_id=>v_branch,p_shelf_intake_id=>v_shelf_intake,
    p_quantity=>2,p_unit=>'قطعة',p_counted_at=>v_captured
  );
  SELECT count(*) INTO v_count FROM public.count_pending_intakes WHERE session_id=v_session;
  IF v_count<>2 THEN RAISE EXCEPTION 'QA_SCOPE_PENDING_COUNT_MISMATCH:%',v_count; END IF;
  SELECT count(*) INTO v_count FROM public.count_entries WHERE session_id=v_session;
  IF v_count<>0 THEN RAISE EXCEPTION 'QA_SCOPE_UNKNOWN_QUANTITY_POSTED_EARLY:%',v_count; END IF;
  RAISE NOTICE 'QA_ASSIGNMENT_SCOPE_PASS: scoped counter cannot invent another branch; known ancestor navigation is allowed for descendant shelf capture';
END;
$qa_assignment_scope$;

DO $qa_parent_selection$
DECLARE
  v_project uuid := '46a64b12-a436-47da-bf8c-0a8de27fbd2b';
  v_branch uuid := '28fc0cc7-d03d-4a23-8dbe-25924fafcbbd';
  v_counter_member uuid := '91a42ffe-e14d-49d7-9f50-4f41521028f8';
  v_counter_user uuid := '4857b07c-4a54-4718-b8a2-daa5991a2acb';
  v_auditor_user uuid := 'a720bfc2-b3de-4aa6-8020-1b8ba48ed295';
  v_department uuid := gen_random_uuid();
  v_sibling_department uuid := gen_random_uuid();
  v_session uuid := gen_random_uuid();
  v_shelf_intake uuid := gen_random_uuid();
  v_device text := 'QA_PENDING_DEVICE_'||replace(gen_random_uuid()::text,'-','');
  v_error text;
  v_result jsonb;
  v_location public.count_locations;
  v_captured timestamptz := now();
BEGIN
  INSERT INTO public.count_locations(id,project_id,parent_id,location_type,code,name)
  VALUES(v_department,v_project,v_branch,'department','QA_PENDING_PARENT_DEPT','QA Pending Parent Department');
  INSERT INTO public.count_locations(id,project_id,parent_id,location_type,code,name)
  VALUES(v_sibling_department,v_project,v_branch,'department','QA_PENDING_SIBLING_DEPT','QA Pending Sibling Department');
  PERFORM set_config('request.jwt.claim.sub',v_counter_user::text,true);
  INSERT INTO public.count_sessions(id,project_id,name,status,created_by,branch_location_id,site_location_id,planned_start_at,operation_type)
  VALUES(v_session,v_project,'QA_PENDING_PARENT_SELECTOR','planned',v_counter_user,v_branch,v_branch,v_captured-interval '1 minute','audit');
  UPDATE public.count_sessions SET status='active' WHERE id=v_session;
  INSERT INTO public.count_assignments(id,session_id,member_id,project_id,location_id,status)
  VALUES(gen_random_uuid(),v_session,v_counter_member,v_project,v_department,'assigned');
  INSERT INTO public.count_devices(project_id,member_id,device_id,device_label,status)
  VALUES(v_project,v_counter_member,v_device,'QA parent selector device','active');
  PERFORM public.count_submit_pending_intake(
    p_intake_id=>v_shelf_intake,p_session_id=>v_session,p_device_id=>v_device,
    p_scan_kind=>'shelf',p_scan_code=>'QA_PENDING_PARENT_SHELF',
    p_site_location_id=>v_branch,p_counted_at=>v_captured
  );

  PERFORM set_config('request.jwt.claim.sub',v_auditor_user::text,true);
  BEGIN
    PERFORM public.count_resolve_pending_intake(
      p_intake_id=>v_shelf_intake,
      p_new_location=>jsonb_build_object('name','QA Outside Assigned Shelf','location_type','shelf','parent_location_id',v_sibling_department::text)
    );
    RAISE EXCEPTION 'QA_EXPECTED_OUT_OF_SCOPE_PARENT_REJECTION_MISSING';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error <> 'PENDING_SHELF_RESOLVED_OUTSIDE_COUNTER_ASSIGNMENT' THEN RAISE; END IF;
  END;

  v_result:=public.count_resolve_pending_intake(
    p_intake_id=>v_shelf_intake,
    p_new_location=>jsonb_build_object('name','QA In Scope Shelf','location_type','shelf','parent_location_id',v_department::text)
  );
  IF v_result->>'status'<>'resolved' THEN RAISE EXCEPTION 'QA_IN_SCOPE_PARENT_RESOLUTION_FAILED:%',v_result; END IF;
  SELECT * INTO v_location FROM public.count_locations WHERE id=(v_result->>'resolved_location_id')::uuid;
  IF NOT FOUND OR v_location.parent_id<>v_department THEN
    RAISE EXCEPTION 'QA_PARENT_SELECTOR_DID_NOT_PRESERVE_SELECTED_PARENT';
  END IF;
  RAISE NOTICE 'QA_SHELF_PARENT_SELECTION_PASS: scoped department accepted; sibling department rejected; selected parent persisted';
END;
$qa_parent_selection$;

DO $qa_session_lifecycle$
DECLARE
  v_project uuid := '46a64b12-a436-47da-bf8c-0a8de27fbd2b';
  v_branch uuid := '28fc0cc7-d03d-4a23-8dbe-25924fafcbbd';
  v_counter_member uuid := '6ca8c814-a2d4-49d1-8ea5-ace38663e7f5';
  v_counter_user uuid := 'd85a1474-888d-4e4e-883b-abe245ba7d7a';
  v_session uuid := gen_random_uuid();
  v_intake uuid := gen_random_uuid();
  v_device text := 'QA_PENDING_DEVICE_'||replace(gen_random_uuid()::text,'-','');
  v_error text;
  v_status text;
  v_captured timestamptz := now();
BEGIN
  PERFORM set_config('request.jwt.claim.sub',v_counter_user::text,true);
  INSERT INTO public.count_sessions(id,project_id,name,status,created_by,branch_location_id,site_location_id,planned_start_at,operation_type)
  VALUES(v_session,v_project,'QA_PENDING_LIFECYCLE_GUARD','planned',v_counter_user,v_branch,v_branch,v_captured-interval '1 minute','audit');
  UPDATE public.count_sessions SET status='active' WHERE id=v_session;
  INSERT INTO public.count_assignments(id,session_id,member_id,project_id,location_id,status)
  VALUES(gen_random_uuid(),v_session,v_counter_member,v_project,v_branch,'assigned');
  INSERT INTO public.count_devices(project_id,member_id,device_id,device_label,status)
  VALUES(v_project,v_counter_member,v_device,'QA pending lifecycle device','active');
  PERFORM public.count_submit_pending_intake(
    p_intake_id=>v_intake,p_session_id=>v_session,p_device_id=>v_device,
    p_scan_kind=>'site',p_scan_code=>'QA_PENDING_LIFECYCLE_SITE',
    p_site_parent_location_id=>v_branch,p_counted_at=>v_captured
  );

  BEGIN
    UPDATE public.count_sessions SET status='review' WHERE id=v_session;
    RAISE EXCEPTION 'QA_EXPECTED_REVIEW_PENDING_GUARD_MISSING';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error NOT LIKE 'SESSION_HAS_UNRESOLVED_PENDING_INTAKES:%' THEN RAISE; END IF;
  END;
  BEGIN
    UPDATE public.count_sessions SET status='completed' WHERE id=v_session;
    RAISE EXCEPTION 'QA_EXPECTED_COMPLETION_PENDING_GUARD_MISSING';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error NOT LIKE 'SESSION_HAS_UNRESOLVED_PENDING_INTAKES:%' THEN RAISE; END IF;
  END;
  SELECT status INTO v_status FROM public.count_sessions WHERE id=v_session;
  IF v_status<>'active' THEN RAISE EXCEPTION 'QA_PENDING_SESSION_STATUS_CHANGED:%',v_status; END IF;
  RAISE NOTICE 'QA_SESSION_LIFECYCLE_GUARD_PASS: pending intakes block review and completion';
END;
$qa_session_lifecycle$;

ROLLBACK;

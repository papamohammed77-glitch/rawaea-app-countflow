-- LVE-2026-12-12 — Direct unknown count entry / trigger linking rollback test.
-- Target: rawaea-staging only. All QA_ data is created within one transaction and rolled back.
-- No schema objects, permissions, or persistent records are modified.

BEGIN;

DO $qa_direct_unknown_count$
DECLARE
  v_project uuid := '46a64b12-a436-47da-bf8c-0a8de27fbd2b';
  v_parent_branch uuid := '28fc0cc7-d03d-4a23-8dbe-25924fafcbbd';
  v_counter_member uuid := '6ca8c814-a2d4-49d1-8ea5-ace38663e7f5';
  v_counter_user uuid := 'd85a1474-888d-4e4e-883b-abe245ba7d7a';
  v_session uuid := gen_random_uuid();
  v_device text := 'QA_DIRECT_UNKNOWN_DEVICE_'||replace(gen_random_uuid()::text,'-','');
  v_branch_code text := 'QA_DIRECT_UNKNOWN_BRANCH_'||replace(gen_random_uuid()::text,'-','');
  v_shelf_code text := 'QA_DIRECT_UNKNOWN_SHELF_'||replace(gen_random_uuid()::text,'-','');
  v_product_barcode text;
  v_invalid_unit_barcode text;
  v_branch_id uuid := gen_random_uuid();
  v_shelf_id uuid := gen_random_uuid();
  v_product_id uuid := gen_random_uuid();
  v_invalid_unit_product_id uuid := gen_random_uuid();
  v_branch_event uuid := gen_random_uuid();
  v_shelf_event uuid := gen_random_uuid();
  v_product_event uuid := gen_random_uuid();
  v_invalid_unit_event uuid := gen_random_uuid();
  v_entry public.count_entries;
  v_idempotent public.count_entries;
  v_count bigint;
  v_sum integer;
  v_base12 text;
  v_base2 text;
  v_error text;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.count_locations WHERE id=v_parent_branch AND project_id=v_project) THEN
    RAISE EXCEPTION 'QA_PARENT_BRANCH_NOT_FOUND';
  END IF;

  -- Generate two valid EAN-13 barcodes, each unique to this transaction.
  v_base12:=lpad((floor(random()*999999999999))::bigint::text,12,'0');
  v_sum:=0;
  FOR i IN 1..12 LOOP
    v_sum:=v_sum+substring(v_base12,i,1)::integer*CASE WHEN i%2=0 THEN 3 ELSE 1 END;
  END LOOP;
  v_product_barcode:=v_base12||((10-(v_sum%10))%10)::text;

  v_base2:=lpad((floor(random()*999999999999))::bigint::text,12,'0');
  v_sum:=0;
  FOR i IN 1..12 LOOP
    v_sum:=v_sum+substring(v_base2,i,1)::integer*CASE WHEN i%2=0 THEN 3 ELSE 1 END;
  END LOOP;
  v_invalid_unit_barcode:=v_base2||((10-(v_sum%10))%10)::text;

  PERFORM set_config('request.jwt.claim.sub',v_counter_user::text,true);

  INSERT INTO public.count_sessions(
    id,project_id,name,status,created_by,branch_location_id,site_location_id,planned_start_at,operation_type
  ) VALUES(
    v_session,v_project,'QA_DIRECT_UNKNOWN_ENTRIES','planned',v_counter_user,
    v_parent_branch,v_parent_branch,now()-interval '1 minute','audit'
  );
  UPDATE public.count_sessions SET status='active' WHERE id=v_session;

  INSERT INTO public.count_assignments(id,session_id,member_id,project_id,location_id,status)
  VALUES(gen_random_uuid(),v_session,v_counter_member,v_project,v_parent_branch,'assigned');

  INSERT INTO public.count_devices(project_id,member_id,device_id,device_label,status)
  VALUES(v_project,v_counter_member,v_device,'QA direct unknown count device','active');

  -- Three distinct field scans are committed directly to count_entries:
  -- branch marker (zero quantity), shelf marker (zero quantity), and the actual product count.
  v_entry:=public.count_record_unknown_entry(
    p_session_id=>v_session,p_client_event_id=>v_branch_event,p_product_id=>null,p_location_id=>null,p_branch_location_id=>null,
    p_quantity=>0,p_unit=>'وحدة',p_scan_code=>v_branch_code,p_device_id=>v_device,p_note=>'UNKNOWN_BRANCH_CONTEXT',
    p_raw_barcode=>null,p_raw_shelf_barcode=>null,p_raw_branch_barcode=>v_branch_code
  );
  v_entry:=public.count_record_unknown_entry(
    p_session_id=>v_session,p_client_event_id=>v_shelf_event,p_product_id=>null,p_location_id=>null,p_branch_location_id=>null,
    p_quantity=>0,p_unit=>'وحدة',p_scan_code=>v_shelf_code,p_device_id=>v_device,p_note=>'UNKNOWN_SHELF_CONTEXT',
    p_raw_barcode=>null,p_raw_shelf_barcode=>v_shelf_code,p_raw_branch_barcode=>v_branch_code
  );
  v_entry:=public.count_record_unknown_entry(
    p_session_id=>v_session,p_client_event_id=>v_product_event,p_product_id=>null,p_location_id=>null,p_branch_location_id=>null,
    p_quantity=>7,p_unit=>'كرتونة',p_scan_code=>v_product_barcode,p_device_id=>v_device,p_note=>'QA_DIRECT_UNKNOWN_PRODUCT_COUNT',
    p_raw_barcode=>v_product_barcode,p_raw_shelf_barcode=>v_shelf_code,p_raw_branch_barcode=>v_branch_code
  );
  v_entry:=public.count_record_unknown_entry(
    p_session_id=>v_session,p_client_event_id=>v_invalid_unit_event,p_product_id=>null,p_location_id=>null,p_branch_location_id=>null,
    p_quantity=>5,p_unit=>'وحدة ميدانية غير مسجلة',p_scan_code=>v_invalid_unit_barcode,p_device_id=>v_device,p_note=>'QA_UNKNOWN_UNIT_MUST_REMAIN_RAW',
    p_raw_barcode=>v_invalid_unit_barcode,p_raw_shelf_barcode=>v_shelf_code,p_raw_branch_barcode=>v_branch_code
  );

  -- Replaying an identical client event is idempotent; reusing the key with changed payload is rejected.
  v_idempotent:=public.count_record_unknown_entry(
    p_session_id=>v_session,p_client_event_id=>v_product_event,p_product_id=>null,p_location_id=>null,p_branch_location_id=>null,
    p_quantity=>7,p_unit=>'كرتونة',p_scan_code=>v_product_barcode,p_device_id=>v_device,p_note=>'QA_DIRECT_UNKNOWN_PRODUCT_COUNT',
    p_raw_barcode=>v_product_barcode,p_raw_shelf_barcode=>v_shelf_code,p_raw_branch_barcode=>v_branch_code
  );
  IF v_idempotent.id IS DISTINCT FROM (
    SELECT id FROM public.count_entries WHERE session_id=v_session AND client_event_id=v_product_event
  ) THEN RAISE EXCEPTION 'QA_UNKNOWN_EVENT_IDEMPOTENCY_REPLAY_FAILED'; END IF;

  BEGIN
    PERFORM public.count_record_unknown_entry(
      p_session_id=>v_session,p_client_event_id=>v_product_event,p_product_id=>null,p_location_id=>null,p_branch_location_id=>null,
      p_quantity=>8,p_unit=>'كرتونة',p_scan_code=>v_product_barcode,p_device_id=>v_device,p_note=>'QA_CHANGED_PAYLOAD',
      p_raw_barcode=>v_product_barcode,p_raw_shelf_barcode=>v_shelf_code,p_raw_branch_barcode=>v_branch_code
    );
    RAISE EXCEPTION 'QA_EXPECTED_IDEMPOTENCY_REJECTION_MISSING';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error=MESSAGE_TEXT;
    IF v_error<>'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD' THEN RAISE; END IF;
  END;

  SELECT count(*) INTO v_count FROM public.count_entries WHERE session_id=v_session;
  IF v_count<>4 THEN RAISE EXCEPTION 'QA_DIRECT_COUNT_ENTRY_INSERT_COUNT:%',v_count; END IF;
  IF EXISTS(
    SELECT 1 FROM public.count_pending_intakes WHERE session_id=v_session
  ) THEN RAISE EXCEPTION 'QA_LEGACY_PENDING_TABLE_WAS_WRITTEN'; END IF;

  -- Register branch and shelf, proving that existing triggers attach the raw IDs to the same entries.
  INSERT INTO public.count_locations(id,project_id,parent_id,location_type,code,name)
  VALUES(v_branch_id,v_project,v_parent_branch,'branch',v_branch_code,'QA direct unknown branch');
  INSERT INTO public.count_locations(id,project_id,parent_id,location_type,code,name)
  VALUES(v_shelf_id,v_project,v_branch_id,'shelf',v_shelf_code,'QA direct unknown shelf');

  -- Product-master writes are owner-governed. Simulate the configured platform owner only inside this rollback transaction.
  PERFORM set_config('request.jwt.claim.sub',(SELECT owner_user_id::text FROM public.count_platform_settings WHERE id=1),true);
  IF NOT counting_private.is_platform_owner() THEN RAISE EXCEPTION 'QA_PLATFORM_OWNER_CONTEXT_UNAVAILABLE'; END IF;

  -- Register the item with a valid alternative unit. The resolver must preserve its raw count and convert 7 cartons to 84 pieces.
  INSERT INTO public.count_products(id,project_id,sku,barcode,name,category,base_unit,units)
  VALUES(v_product_id,v_project,'QA_DIRECT_UNKNOWN_SKU',v_product_barcode,'QA direct unknown product','QA','قطعة',
    jsonb_build_array(jsonb_build_object('name','كرتونة','factor_to_base',12)));

  -- A later product registration with an unrecognized field unit must not erase or coerce the original count.
  INSERT INTO public.count_products(id,project_id,sku,barcode,name,category,base_unit,units)
  VALUES(v_invalid_unit_product_id,v_project,'QA_DIRECT_UNKNOWN_UNIT_SKU',v_invalid_unit_barcode,'QA unknown unit product','QA','قطعة','[]'::jsonb);

  SELECT * INTO v_entry FROM public.count_entries WHERE session_id=v_session AND client_event_id=v_branch_event;
  IF v_entry.branch_location_id IS DISTINCT FROM v_branch_id OR v_entry.raw_branch_barcode IS DISTINCT FROM v_branch_code
    OR v_entry.quantity<>0 THEN RAISE EXCEPTION 'QA_BRANCH_TRIGGER_LINK_FAILED'; END IF;

  SELECT * INTO v_entry FROM public.count_entries WHERE session_id=v_session AND client_event_id=v_shelf_event;
  IF v_entry.branch_location_id IS DISTINCT FROM v_branch_id OR v_entry.location_id IS DISTINCT FROM v_shelf_id
    OR v_entry.raw_branch_barcode IS DISTINCT FROM v_branch_code OR v_entry.raw_shelf_barcode IS DISTINCT FROM v_shelf_code
    OR v_entry.quantity<>0 THEN RAISE EXCEPTION 'QA_SHELF_TRIGGER_LINK_FAILED'; END IF;

  SELECT * INTO v_entry FROM public.count_entries WHERE session_id=v_session AND client_event_id=v_product_event;
  IF v_entry.product_id IS DISTINCT FROM v_product_id OR v_entry.branch_location_id IS DISTINCT FROM v_branch_id
    OR v_entry.location_id IS DISTINCT FROM v_shelf_id OR v_entry.quantity<>7 OR v_entry.unit<>'كرتونة'
    OR v_entry.unit_factor_to_base<>12 OR v_entry.base_quantity<>84
    OR v_entry.raw_barcode IS DISTINCT FROM v_product_barcode
    OR v_entry.raw_branch_barcode IS DISTINCT FROM v_branch_code
    OR v_entry.raw_shelf_barcode IS DISTINCT FROM v_shelf_code THEN
    RAISE EXCEPTION 'QA_ITEM_TRIGGER_LINK_OR_UNIT_CONVERSION_FAILED';
  END IF;

  SELECT * INTO v_entry FROM public.count_entries WHERE session_id=v_session AND client_event_id=v_invalid_unit_event;
  IF v_entry.product_id IS NOT NULL OR v_entry.raw_barcode IS DISTINCT FROM v_invalid_unit_barcode
    OR v_entry.quantity<>5 OR v_entry.unit<>'وحدة ميدانية غير مسجلة'
    OR v_entry.branch_location_id IS DISTINCT FROM v_branch_id OR v_entry.location_id IS DISTINCT FROM v_shelf_id THEN
    RAISE EXCEPTION 'QA_UNREGISTERED_UNIT_RAW_COUNT_NOT_PRESERVED';
  END IF;

  RAISE NOTICE 'QA_DIRECT_UNKNOWN_COUNT_PASS: four direct count_entries rows; no pending intake writes; idempotent retry; branch/shelf/product triggers linked; unit factor converted accurately; unknown unit retained raw';
END;
$qa_direct_unknown_count$;

ROLLBACK;

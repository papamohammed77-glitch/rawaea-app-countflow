-- G19C-2A — Store/warehouse assignment + scoped Counter + known/unknown count + resolution.
-- Staging-only transactional proof. All fixture writes are rolled back.
BEGIN;
-- The temporary default-role fixture requires UPDATE on count_user_accounts.
-- Perform only this one fixture mutation with service_role, then execute the
-- application RPC assertions as authenticated and roll back the entire transaction.
SET LOCAL ROLE service_role;
UPDATE public.count_user_accounts
SET default_role_id='8bce631e-2822-4041-acea-5745526c853f'
WHERE user_id='5aea70a2-810c-432f-bb78-7c04db5355a7' AND status='active';
UPDATE public.count_members
SET status='paused'
WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
  AND user_id='4857b07c-4a54-4718-b8a2-daa5991a2acb'
  AND status='active';
RESET ROLE;
SET LOCAL ROLE authenticated;

DO $g19c2a$
DECLARE
  v_session_id uuid := '53f08400-4f28-4b46-b767-ebf04eeeb58d';
  v_project_id uuid := '5086b36c-ee5d-44ae-83e0-50b76c26029a';
  v_branch_id uuid := '65457b2a-a5d5-4c41-90fa-358c21aaf2c1';
  v_supervisor_id uuid := 'f99e12a4-c059-47d4-9174-f523042e3799';
  v_counter_id uuid := 'd85a1474-888d-4e4e-883b-abe245ba7d7a';
  v_paused_counter_id uuid := '4857b07c-4a54-4718-b8a2-daa5991a2acb';
  v_new_counter_id uuid := '5aea70a2-810c-432f-bb78-7c04db5355a7';
  v_new_member_id uuid;
  v_owner_id uuid := '19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c';
  v_store_supervisor uuid := 'f19c2a00-0000-4000-8000-000000000001';
  v_shelf_supervisor uuid := 'f19c2a00-0000-4000-8000-000000000002';
  v_store_admin uuid := 'f19c2a00-0000-4000-8000-000000000003';
  v_shelf_admin uuid := 'f19c2a00-0000-4000-8000-000000000004';
  v_store_outside uuid := 'f19c2a00-0000-4000-8000-000000000005';
  v_shelf_outside uuid := 'f19c2a00-0000-4000-8000-000000000006';
  v_product_id uuid := 'f19c2a00-0000-4000-8000-000000000010';
  v_assignment jsonb;
  v_scope jsonb;
  v_options integer;
  v_visible integer;
  v_outside integer;
  v_known_id uuid;
  v_unknown_id uuid;
  v_aggregate numeric;
  v_linked_rows integer;
BEGIN
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',v_owner_id,'role','authenticated')::text,true);
  PERFORM set_config('request.jwt.claim.sub',v_owner_id::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  IF NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'QA_OWNER_CLAIM_NOT_RECOGNIZED';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.count_locations
    WHERE id IN (v_store_supervisor,v_shelf_supervisor,v_store_admin,v_shelf_admin,v_store_outside,v_shelf_outside)
  ) OR EXISTS (SELECT 1 FROM public.count_products WHERE id=v_product_id) THEN
    RAISE EXCEPTION 'QA_G19C2A_MARKER_ALREADY_EXISTS';
  END IF;

  INSERT INTO public.count_locations(id,project_id,parent_id,location_type,code,name,sort_order)
  VALUES
    (v_store_supervisor,v_project_id,v_branch_id,'store','QA_G19C2A_SUPERVISOR_STORE','QA G19C2A Store — Supervisor',91001),
    (v_shelf_supervisor,v_project_id,v_store_supervisor,'shelf','QA_G19C2A_SUPERVISOR_SHELF','QA G19C2A Shelf — Supervisor',1),
    (v_store_admin,v_project_id,v_branch_id,'warehouse','QA_G19C2A_ADMIN_WAREHOUSE','QA G19C2A Warehouse — Admin',91002),
    (v_shelf_admin,v_project_id,v_store_admin,'bin','QA_G19C2A_ADMIN_BIN','QA G19C2A Bin — Admin',1),
    (v_store_outside,v_project_id,v_branch_id,'store','QA_G19C2A_OUTSIDE_STORE','QA G19C2A Store — Unassigned',91003),
    (v_shelf_outside,v_project_id,v_store_outside,'shelf','QA_G19C2A_OUTSIDE_SHELF','QA G19C2A Shelf — Unassigned',1);

  INSERT INTO public.count_products(id,project_id,sku,barcode,name,category,base_unit,units,is_active)
  VALUES(v_product_id,v_project_id,'QA_G19C2A_SKU','QA_G19C2A_KNOWN_BARCODE',
         'QA G19C2A Known Product','QA','pcs','[]'::jsonb,true);

  -- Verify the temporary default role is available and no project membership exists.
  IF NOT EXISTS (
    SELECT 1 FROM public.count_user_accounts
    WHERE user_id=v_new_counter_id AND status='active'
      AND default_role_id='8bce631e-2822-4041-acea-5745526c853f'
  ) THEN RAISE EXCEPTION 'QA_NEW_COUNTER_ACCOUNT_NOT_AVAILABLE'; END IF;
  IF EXISTS (SELECT 1 FROM public.count_members WHERE project_id=v_project_id AND user_id=v_new_counter_id) THEN
    RAISE EXCEPTION 'QA_NEW_COUNTER_ALREADY_HAS_PROJECT_MEMBERSHIP';
  END IF;

  UPDATE public.count_sessions
  SET status='active',started_at=coalesce(started_at,now()),allow_unknown_products=true
  WHERE id=v_session_id AND project_id=v_project_id AND status='planned';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'QA_SESSION_NOT_PLANNED_AS_EXPECTED';
  END IF;

  -- Supervisor chooses and assigns an internal Store.
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',v_supervisor_id,'role','authenticated')::text,true);
  PERFORM set_config('request.jwt.claim.sub',v_supervisor_id::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  IF NOT counting_private.is_assigned_session_supervisor(v_session_id) THEN
    RAISE EXCEPTION 'QA_SUPERVISOR_NOT_ASSIGNED_TO_SESSION';
  END IF;
  SELECT count(*) INTO v_options
  FROM public.count_assignment_location_options(v_session_id)
  WHERE location_id IN (v_store_supervisor,v_store_admin,v_store_outside);
  IF v_options<>3 THEN
    RAISE EXCEPTION 'QA_SUPERVISOR_LOCATION_OPTIONS_MISMATCH: %',v_options;
  END IF;
  v_assignment:=public.count_assign_member_to_location(v_session_id,v_counter_id,v_store_supervisor);
  IF v_assignment->>'location_assignment_saved'<>'true'
     OR (v_assignment->>'location_id')::uuid<>v_store_supervisor THEN
    RAISE EXCEPTION 'QA_SUPERVISOR_LOCATION_ASSIGNMENT_FAILED: %',v_assignment;
  END IF;

  -- Supervisor also resumes a paused project membership and its paused Counter
  -- assignment using the existing rotation lifecycle, then sets the Store scope.
  IF NOT EXISTS (
    SELECT 1 FROM public.count_members
    WHERE project_id=v_project_id AND user_id=v_paused_counter_id AND status='paused'
  ) THEN RAISE EXCEPTION 'QA_PAUSED_COUNTER_MEMBERSHIP_FIXTURE_NOT_READY'; END IF;
  v_assignment:=public.count_assign_member_to_location(v_session_id,v_paused_counter_id,v_store_supervisor);
  IF v_assignment->>'location_assignment_saved'<>'true'
     OR (v_assignment->>'location_id')::uuid<>v_store_supervisor THEN
    RAISE EXCEPTION 'QA_PAUSED_COUNTER_LOCATION_ASSIGNMENT_FAILED: %',v_assignment;
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.count_assignments a
    JOIN public.count_members m ON m.id=a.member_id
    WHERE a.session_id=v_session_id AND m.user_id=v_paused_counter_id
      AND a.location_id=v_store_supervisor AND a.status='assigned'
      AND m.status='active'
  ) THEN
    RAISE EXCEPTION 'QA_PAUSED_COUNTER_NOT_RESUMED';
  END IF;

  -- New platform account: the existing atomic membership/assignment RPC must
  -- create an active Counter project membership before setting the Store scope.
  v_assignment:=public.count_assign_member_to_location(v_session_id,v_new_counter_id,v_store_supervisor);
  v_new_member_id:=nullif(v_assignment->>'member_id','')::uuid;
  IF v_assignment->>'location_assignment_saved'<>'true'
     OR (v_assignment->>'location_id')::uuid<>v_store_supervisor
     OR v_assignment->>'membership_created'<>'true'
     OR v_new_member_id IS NULL THEN
    RAISE EXCEPTION 'QA_NEW_COUNTER_LOCATION_ASSIGNMENT_FAILED: %',v_assignment;
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.count_members m
    JOIN public.count_assignments a ON a.member_id=m.id AND a.session_id=v_session_id
    WHERE m.id=v_new_member_id AND m.user_id=v_new_counter_id
      AND m.role='counter' AND m.status='active'
      AND a.location_id=v_store_supervisor AND a.status='assigned'
  ) THEN
    RAISE EXCEPTION 'QA_NEW_COUNTER_MEMBERSHIP_OR_ASSIGNMENT_NOT_CONFIRMED';
  END IF;

  -- Owner/Admin changes the same Counter to a Warehouse root.
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',v_owner_id,'role','authenticated')::text,true);
  PERFORM set_config('request.jwt.claim.sub',v_owner_id::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  v_assignment:=public.count_assign_member_to_location(v_session_id,v_counter_id,v_store_admin);
  IF v_assignment->>'location_assignment_saved'<>'true'
     OR (v_assignment->>'location_id')::uuid<>v_store_admin
     OR (v_assignment->>'previous_location_id')::uuid<>v_store_supervisor THEN
    RAISE EXCEPTION 'QA_ADMIN_LOCATION_CHANGE_FAILED: %',v_assignment;
  END IF;

  -- Counter sees only the assigned Warehouse root and its own Bin.
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',v_counter_id,'role','authenticated')::text,true);
  PERFORM set_config('request.jwt.claim.sub',v_counter_id::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  v_scope:=public.count_get_assignment_scope(v_session_id);
  IF coalesce((v_scope->>'has_assignments')::boolean,false) IS NOT TRUE
     OR coalesce((v_scope->>'all_locations')::boolean,true) IS TRUE
     OR v_scope->'location_ids'<>jsonb_build_array(v_store_admin) THEN
    RAISE EXCEPTION 'QA_COUNTER_ASSIGNMENT_SCOPE_MISMATCH: %',v_scope;
  END IF;

  SELECT count(*) INTO v_visible FROM public.count_locations
  WHERE project_id=v_project_id AND id IN (v_store_admin,v_shelf_admin);
  SELECT count(*) INTO v_outside FROM public.count_locations
  WHERE project_id=v_project_id AND id IN (v_store_supervisor,v_shelf_supervisor,v_store_outside,v_shelf_outside);
  IF v_visible<>2 OR v_outside<>0 THEN
    RAISE EXCEPTION 'QA_COUNTER_LOCATION_RLS_SCOPE_FAILED: visible %, outside %',v_visible,v_outside;
  END IF;

  SELECT (public.count_record_entry(
    v_session_id,v_product_id,v_shelf_admin,3,'pcs',
    'f19c2a00-0000-4000-8000-000000000020'::uuid,
    'QA_G19C2A_KNOWN_BARCODE','QA_G19C2A_DEVICE','known count QA'
  )).id INTO v_known_id;
  IF v_known_id IS NULL THEN RAISE EXCEPTION 'QA_KNOWN_COUNT_NOT_RECORDED'; END IF;

  SELECT (public.count_record_unknown_entry(
    v_session_id,'f19c2a00-0000-4000-8000-000000000021'::uuid,
    NULL,v_shelf_admin,v_store_admin,2,'pcs',
    'QA_G19C2A_UNKNOWN_BARCODE','QA_G19C2A_DEVICE','وصف مجهول QA G19C2A',
    'QA_G19C2A_UNKNOWN_BARCODE',NULL,NULL
  )).id INTO v_unknown_id;
  IF v_unknown_id IS NULL THEN RAISE EXCEPTION 'QA_UNKNOWN_COUNT_NOT_RECORDED'; END IF;

  -- Owner resolution links the unknown row; aggregation must include both count events.
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',v_owner_id,'role','authenticated')::text,true);
  PERFORM set_config('request.jwt.claim.sub',v_owner_id::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  UPDATE public.count_entries SET product_id=v_product_id
  WHERE id=v_unknown_id AND project_id=v_project_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'QA_UNKNOWN_RESOLUTION_UPDATE_FAILED'; END IF;

  SELECT sum(base_quantity),count(*) INTO v_aggregate,v_linked_rows
  FROM public.count_entries
  WHERE project_id=v_project_id AND session_id=v_session_id AND product_id=v_product_id;
  IF v_aggregate<>5 OR v_linked_rows<>2 THEN
    RAISE EXCEPTION 'QA_BASE_QUANTITY_AGGREGATION_FAILED: sum %, rows %',v_aggregate,v_linked_rows;
  END IF;

  RAISE NOTICE 'G19C2A PASS: Supervisor active assignment + paused resume + atomic new membership + Admin reassignment + Counter one-root RLS + known count + unknown capture + product resolution + base_quantity sum = %, rows = %',v_aggregate,v_linked_rows;
END
$g19c2a$;

ROLLBACK;

-- Post-rollback residual checks: every metric must be zero.
SELECT 'count_locations' table_name,count(*)::bigint residual_rows
FROM public.count_locations WHERE code LIKE 'QA_G19C2A_%'
UNION ALL
SELECT 'count_products',count(*)::bigint FROM public.count_products WHERE sku LIKE 'QA_G19C2A_%' OR barcode LIKE 'QA_G19C2A_%'
UNION ALL
SELECT 'count_entries',count(*)::bigint FROM public.count_entries WHERE device_id='QA_G19C2A_DEVICE'
UNION ALL
SELECT 'count_assignments',count(*)::bigint FROM public.count_assignments
WHERE session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
  AND location_id IN (
    'f19c2a00-0000-4000-8000-000000000001',
    'f19c2a00-0000-4000-8000-000000000003'
  )
UNION ALL
SELECT 'count_sessions',count(*)::bigint FROM public.count_sessions
WHERE id='53f08400-4f28-4b46-b767-ebf04eeeb58d' AND status<>'planned';

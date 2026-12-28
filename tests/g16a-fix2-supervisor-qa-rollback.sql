-- G16-A-FIX-2 Golden QA — Staging only.
-- Every account, membership, session, assignment, entry and audit row is inside BEGIN/ROLLBACK.
-- Existing Auth identities are used; no Auth user or persistent fixture is created.
BEGIN;
SET LOCAL TIME ZONE 'UTC';
-- Owner context is used only for fixture setup because the product-master trigger
-- correctly requires platform-owner authority; all writes are rolled back.
SELECT set_config('request.jwt.claim.sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',true);
SELECT set_config('request.jwt.claims','{"sub":"19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c","role":"authenticated"}',true);

-- QA actors (auth.users already exist in rawaea-staging).
INSERT INTO public.count_user_accounts(user_id,display_name,default_role_id,status,created_by)
VALUES
 ('8a4ed15b-f947-438e-8679-08a4a9874b96','QA_G16A2_SUPERVISOR_A','063c74e2-5ca0-41ff-b617-0ae031bf2083','active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c'),
 ('af42183a-b41a-4024-84bf-01fa6cc921a8','QA_G16A2_SUPERVISOR_B','063c74e2-5ca0-41ff-b617-0ae031bf2083','active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c'),
 ('caeae506-5d44-4d32-9eb6-b4e32a58b351','QA_G16A2_COUNTER_NULL_SESSION','8bce631e-2822-4041-acea-5745526c853f','active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c'),
 ('55dc779c-2e70-4359-8212-49c7f6e5f3e3','QA_G16A2_PLATFORM_REPLACEMENT_COUNTER','8bce631e-2822-4041-acea-5745526c853f','active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c')
ON CONFLICT(user_id) DO UPDATE SET
 display_name=EXCLUDED.display_name,default_role_id=EXCLUDED.default_role_id,status='active';

-- Project and cross-project memberships.
INSERT INTO public.count_members(id,project_id,user_id,display_name,username,role,role_id,status)
VALUES
 ('b2600000-0000-4000-8000-000000000020','5086b36c-ee5d-44ae-83e0-50b76c26029a','8a4ed15b-f947-438e-8679-08a4a9874b96','QA_G16A2_SUPERVISOR_A','qa_g16a2_supervisor_a','supervisor','063c74e2-5ca0-41ff-b617-0ae031bf2083','active'),
 ('b2600000-0000-4000-8000-000000000021','5086b36c-ee5d-44ae-83e0-50b76c26029a','af42183a-b41a-4024-84bf-01fa6cc921a8','QA_G16A2_SUPERVISOR_B','qa_g16a2_supervisor_b','supervisor','063c74e2-5ca0-41ff-b617-0ae031bf2083','active'),
 ('b2600000-0000-4000-8000-000000000030','5086b36c-ee5d-44ae-83e0-50b76c26029a','4857b07c-4a54-4718-b8a2-daa5991a2acb','QA_G16A2_COUNTER_DIRECT','qa_g16a2_direct_counter','counter','8bce631e-2822-4041-acea-5745526c853f','active'),
 ('b2600000-0000-4000-8000-000000000031','5086b36c-ee5d-44ae-83e0-50b76c26029a','caeae506-5d44-4d32-9eb6-b4e32a58b351','QA_G16A2_COUNTER_NULL_SESSION','qa_g16a2_null_session_counter','counter','8bce631e-2822-4041-acea-5745526c853f','active'),
 ('b2600000-0000-4000-8000-000000000040','46a64b12-a436-47da-bf8c-0a8de27fbd2b','55dc779c-2e70-4359-8212-49c7f6e5f3e3','QA_G16A2_COUNTER_OTHER_PROJECT','qa_g16a2_counter_other_project','counter','8bce631e-2822-4041-acea-5745526c853f','active');

-- Three planned, date-past operations: A is assigned to Supervisor A,
-- B belongs to Supervisor B, and C has no supervisor but one Counter assignment.
INSERT INTO public.count_sessions(
 id,project_id,name,status,created_by,branch_location_id,site_location_id,
 operation_code,operation_type,supervisor_member_id,planned_start_at,schedule_timezone
) VALUES
 ('b2600000-0000-4000-8000-000000000001','5086b36c-ee5d-44ae-83e0-50b76c26029a',
  'QA_G16A2_SESSION_SUPERVISOR_A','planned','8a4ed15b-f947-438e-8679-08a4a9874b96',
  '65457b2a-a5d5-4c41-90fa-358c21aaf2c1','65457b2a-a5d5-4c41-90fa-358c21aaf2c1',
  'QA_G16A2_A','full_inventory','b2600000-0000-4000-8000-000000000020','2026-12-20T17:10:00Z','Africa/Cairo'),
 ('b2600000-0000-4000-8000-000000000002','5086b36c-ee5d-44ae-83e0-50b76c26029a',
  'QA_G16A2_SESSION_SUPERVISOR_B','planned','af42183a-b41a-4024-84bf-01fa6cc921a8',
  '65457b2a-a5d5-4c41-90fa-358c21aaf2c1','65457b2a-a5d5-4c41-90fa-358c21aaf2c1',
  'QA_G16A2_B','full_inventory','b2600000-0000-4000-8000-000000000021','2026-12-20T17:10:00Z','Africa/Cairo'),
 ('b2600000-0000-4000-8000-000000000003','5086b36c-ee5d-44ae-83e0-50b76c26029a',
  'QA_G16A2_SESSION_NULL_SUPERVISOR','planned','8a4ed15b-f947-438e-8679-08a4a9874b96',
  '65457b2a-a5d5-4c41-90fa-358c21aaf2c1','65457b2a-a5d5-4c41-90fa-358c21aaf2c1',
  'QA_G16A2_NULL','full_inventory',NULL,'2026-12-20T17:10:00Z','Africa/Cairo');

-- Sessions must be created as planned; transition the working ledger session to active afterwards.
UPDATE public.count_sessions
SET status='active',started_at=now()
WHERE id='b2600000-0000-4000-8000-000000000001';

INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status)
VALUES
 ('5086b36c-ee5d-44ae-83e0-50b76c26029a','b2600000-0000-4000-8000-000000000001','b2600000-0000-4000-8000-000000000030',NULL,'assigned'),
 ('5086b36c-ee5d-44ae-83e0-50b76c26029a','b2600000-0000-4000-8000-000000000003','b2600000-0000-4000-8000-000000000031',NULL,'assigned');

-- A real ledger row: expected 10, effective count 8, variance -2.
INSERT INTO public.count_products(id,project_id,sku,barcode,name,base_unit,units,expected_qty,is_active)
VALUES ('b2600000-0000-4000-8000-000000000100','5086b36c-ee5d-44ae-83e0-50b76c26029a',
 'QA_G16A2_SKU_001','QA_G16A2_BARCODE_001','QA_G16A2_PRODUCT_001','piece','[]'::jsonb,10,true);
INSERT INTO public.count_expected_balances(project_id,session_id,product_id,location_id,expected_quantity,unit)
VALUES ('5086b36c-ee5d-44ae-83e0-50b76c26029a','b2600000-0000-4000-8000-000000000001',
 'b2600000-0000-4000-8000-000000000100','65457b2a-a5d5-4c41-90fa-358c21aaf2c1',10,'piece');
SET LOCAL session_replication_role='replica';
INSERT INTO public.count_entries(
 id,session_id,project_id,product_id,location_id,member_id,client_event_id,
 quantity,unit,scan_code,counted_at,note
) VALUES (
 'b2600000-0000-4000-8000-000000000110','b2600000-0000-4000-8000-000000000001',
 '5086b36c-ee5d-44ae-83e0-50b76c26029a','b2600000-0000-4000-8000-000000000100',
 '65457b2a-a5d5-4c41-90fa-358c21aaf2c1','b2600000-0000-4000-8000-000000000030',
 'b2600000-0000-4000-8000-000000000111',8,'piece','QA_G16A2_BARCODE_001',now(),'QA_G16A2 ledger entry'
);
SET LOCAL session_replication_role='origin';

-- Closed-session and cross-project fixtures for D-RLS. All writes are rolled back.
INSERT INTO public.count_sessions(id,project_id,name,status,created_by,operation_code,operation_type) VALUES
 ('b2600000-0000-4000-8000-000000000004','5086b36c-ee5d-44ae-83e0-50b76c26029a','QA_G16A2_R2_SESSION_COMPLETED','planned','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','QA_R2_CLOSED','audit'),
 ('b2600000-0000-4000-8000-000000000005','46a64b12-a436-47da-bf8c-0a8de27fbd2b','QA_G16A2_R2_SESSION_OTHER_PROJECT','planned','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','QA_R2_CROSS','audit');
UPDATE public.count_sessions SET status='active' WHERE id='b2600000-0000-4000-8000-000000000004';
INSERT INTO public.count_products(id,project_id,sku,barcode,name,base_unit,units,is_active)
VALUES ('b2600000-0000-4000-8000-000000000101','5086b36c-ee5d-44ae-83e0-50b76c26029a','QA_G16A2_R2_SKU_CLOSED','QA_G16A2_R2_BARCODE_CLOSED','QA_G16A2_R2_CLOSED_ONLY','piece','[]'::jsonb,true);
SET LOCAL session_replication_role='replica';
INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status)
VALUES ('5086b36c-ee5d-44ae-83e0-50b76c26029a','b2600000-0000-4000-8000-000000000004','b2600000-0000-4000-8000-000000000030',NULL,'assigned');
SET LOCAL session_replication_role='origin';
INSERT INTO public.count_expected_balances(project_id,session_id,product_id,location_id,expected_quantity,unit)
VALUES ('5086b36c-ee5d-44ae-83e0-50b76c26029a','b2600000-0000-4000-8000-000000000004','b2600000-0000-4000-8000-000000000101','65457b2a-a5d5-4c41-90fa-358c21aaf2c1',4,'piece');
SET LOCAL session_replication_role='replica';
INSERT INTO public.count_entries(id,session_id,project_id,product_id,location_id,member_id,client_event_id,quantity,unit,scan_code,counted_at,note)
VALUES ('b2600000-0000-4000-8000-000000000120','b2600000-0000-4000-8000-000000000004','5086b36c-ee5d-44ae-83e0-50b76c26029a',
 'b2600000-0000-4000-8000-000000000101','65457b2a-a5d5-4c41-90fa-358c21aaf2c1',
 'b2600000-0000-4000-8000-000000000030','b2600000-0000-4000-8000-000000000121',4,'piece',
 'QA_G16A2_R2_CLOSED_ENTRY',now(),'QA_G16A2_R2 closed-session entry');
SET LOCAL session_replication_role='origin';
INSERT INTO public.count_entry_images(project_id,entry_id,storage_path,mime_type,size_bytes,uploaded_by)
VALUES ('5086b36c-ee5d-44ae-83e0-50b76c26029a','b2600000-0000-4000-8000-000000000120',
 '5086b36c-ee5d-44ae-83e0-50b76c26029a/b2600000-0000-4000-8000-000000000004/b2600000-0000-4000-8000-000000000120',
 'image/jpeg',64,'8a4ed15b-f947-438e-8679-08a4a9874b96');
INSERT INTO public.count_session_product_costs(project_id,session_id,product_id,purchase_unit_cost,currency_code)
VALUES ('5086b36c-ee5d-44ae-83e0-50b76c26029a','b2600000-0000-4000-8000-000000000004','b2600000-0000-4000-8000-000000000101',12.5,'EGP');
INSERT INTO public.count_exports(project_id,session_id,requested_by,export_format,status,storage_path)
VALUES ('5086b36c-ee5d-44ae-83e0-50b76c26029a','b2600000-0000-4000-8000-000000000004','8a4ed15b-f947-438e-8679-08a4a9874b96',
 'csv','ready','5086b36c-ee5d-44ae-83e0-50b76c26029a/b2600000-0000-4000-8000-000000000004/QA_G16A2_R2.csv');

-- Test-only completed-state fixture: replication role is transaction-local, restored immediately.
SET LOCAL session_replication_role='replica';
UPDATE public.count_sessions SET status='completed',closed_at=now()
WHERE id='b2600000-0000-4000-8000-000000000004';
SET LOCAL session_replication_role='origin';

-- Supervisor A may READ only own-assigned and NULL-supervisor OPEN operations.
-- Another Supervisor's assigned operation is not visible.
SELECT set_config('request.jwt.claim.sub','8a4ed15b-f947-438e-8679-08a4a9874b96',true);
SELECT set_config('request.jwt.claims','{"sub":"8a4ed15b-f947-438e-8679-08a4a9874b96","role":"authenticated"}',true);
SET LOCAL ROLE authenticated;

DO $read_scope$
DECLARE v_count integer; v_rows integer; v_empty integer; v_variance numeric; v_kpi jsonb;
BEGIN
 IF NOT counting_private.is_open_count_session('b2600000-0000-4000-8000-000000000001') THEN
  RAISE EXCEPTION 'QA_G16A2_ACTIVE_SESSION_NOT_MARKED_OPEN';
 END IF;
 IF counting_private.can_read_supervisor_session('b2600000-0000-4000-8000-000000000004') THEN
  RAISE EXCEPTION 'QA_G16A2_SUPERVISOR_CAN_READ_COMPLETED_SESSION';
 END IF;
 IF counting_private.can_read_supervisor_session('b2600000-0000-4000-8000-000000000005') THEN
  RAISE EXCEPTION 'QA_G16A2_SUPERVISOR_CAN_READ_OTHER_PROJECT_SESSION';
 END IF;
 IF counting_private.can_access_countflow_topic('countflow:session:b2600000-0000-4000-8000-000000000004') THEN
  RAISE EXCEPTION 'QA_G16A2_CLOSED_SESSION_REALTIME_TOPIC_NOT_DENIED';
 END IF;
 IF NOT counting_private.can_access_countflow_topic('countflow:session:b2600000-0000-4000-8000-000000000001') THEN
  RAISE EXCEPTION 'QA_G16A2_OPEN_SESSION_REALTIME_TOPIC_NOT_ALLOWED';
 END IF;
 SELECT count(*) INTO v_count FROM public.count_sessions
 WHERE id IN ('b2600000-0000-4000-8000-000000000004','b2600000-0000-4000-8000-000000000005');
 IF v_count<>0 THEN RAISE EXCEPTION 'QA_G16A2_CLOSED_OR_CROSS_PROJECT_SESSION_RLS_ROWS:%',v_count; END IF;
 SELECT count(*) INTO v_count FROM public.count_expected_balances WHERE session_id='b2600000-0000-4000-8000-000000000004';
 IF v_count<>0 THEN RAISE EXCEPTION 'QA_G16A2_CLOSED_EXPECTED_BALANCE_VISIBLE:%',v_count; END IF;
 SELECT count(*) INTO v_count FROM public.count_products WHERE id='b2600000-0000-4000-8000-000000000101';
 IF v_count<>0 THEN RAISE EXCEPTION 'QA_G16A2_CLOSED_ONLY_PRODUCT_VISIBLE:%',v_count; END IF;
 SELECT count(*) INTO v_count FROM public.count_entries WHERE id='b2600000-0000-4000-8000-000000000120';
 IF v_count<>0 THEN RAISE EXCEPTION 'QA_G16A2_CLOSED_ENTRY_VISIBLE:%',v_count; END IF;
 SELECT count(*) INTO v_count FROM public.count_entry_images WHERE entry_id='b2600000-0000-4000-8000-000000000120';
 IF v_count<>0 THEN RAISE EXCEPTION 'QA_G16A2_CLOSED_ENTRY_IMAGE_VISIBLE:%',v_count; END IF;
 SELECT count(*) INTO v_count FROM public.count_session_product_costs WHERE session_id='b2600000-0000-4000-8000-000000000004';
 IF v_count<>0 THEN RAISE EXCEPTION 'QA_G16A2_CLOSED_SESSION_COST_VISIBLE:%',v_count; END IF;
 SELECT count(*) INTO v_count FROM public.count_exports WHERE session_id='b2600000-0000-4000-8000-000000000004';
 IF v_count<>0 THEN RAISE EXCEPTION 'QA_G16A2_CLOSED_SESSION_EXPORT_VISIBLE:%',v_count; END IF;
 IF NOT counting_private.can_read_supervisor_session('b2600000-0000-4000-8000-000000000001') THEN
  RAISE EXCEPTION 'QA_G16A2_OWN_SESSION_NOT_READABLE';
 END IF;
 IF counting_private.can_read_supervisor_session('b2600000-0000-4000-8000-000000000002') THEN
  RAISE EXCEPTION 'QA_G16A2_OTHER_SUPERVISOR_SESSION_LEAKED';
 END IF;
 IF NOT counting_private.can_read_supervisor_session('b2600000-0000-4000-8000-000000000003') THEN
  RAISE EXCEPTION 'QA_G16A2_NULL_SUPERVISOR_SESSION_NOT_READABLE';
 END IF;
 IF counting_private.can_read_count_session('b2600000-0000-4000-8000-000000000002') THEN
  RAISE EXCEPTION 'QA_G16A2_COUNT_SESSION_OTHER_SUPERVISOR_LEAKED';
 END IF;
 IF NOT counting_private.can_read_count_session('b2600000-0000-4000-8000-000000000003') THEN
  RAISE EXCEPTION 'QA_G16A2_COUNT_SESSION_NULL_SUPERVISOR_NOT_READABLE';
 END IF;
 IF counting_private.is_assigned_session_supervisor('b2600000-0000-4000-8000-000000000002')
    OR counting_private.is_assigned_session_supervisor('b2600000-0000-4000-8000-000000000003') THEN
  RAISE EXCEPTION 'QA_G16A2_READ_EXPANSION_BROadenED_WRITE_HELPER';
 END IF;
 SELECT count(*) INTO v_count FROM public.count_sessions
 WHERE id IN ('b2600000-0000-4000-8000-000000000001','b2600000-0000-4000-8000-000000000002','b2600000-0000-4000-8000-000000000003');
 IF v_count<>2 THEN RAISE EXCEPTION 'QA_G16A2_PROJECT_SESSION_RLS_ROWS:%',v_count; END IF;
 SELECT count(*) INTO v_rows FROM public.count_operation_live_variance(
  'b2600000-0000-4000-8000-000000000001',NULL,NULL,'all',NULL,500,0);
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_G16A2_SUPERVISOR_LEDGER_ROWS:%',v_rows; END IF;
 SELECT variance INTO v_variance FROM public.count_operation_live_variance(
  'b2600000-0000-4000-8000-000000000001',NULL,NULL,'all',NULL,500,0) LIMIT 1;
 IF v_variance IS DISTINCT FROM -2 THEN RAISE EXCEPTION 'QA_G16A2_VARIANCE_VALUE:%',v_variance; END IF;
 SELECT count(*) INTO v_empty FROM public.count_operation_live_variance(
  'b2600000-0000-4000-8000-000000000003',NULL,NULL,'all',NULL,500,0);
 IF v_empty<>0 THEN RAISE EXCEPTION 'QA_G16A2_EMPTY_SESSION_LEDGER_NOT_EMPTY:%',v_empty; END IF;
 v_kpi:=public.count_session_kpis('b2600000-0000-4000-8000-000000000001');
 IF (v_kpi->>'active_members')::integer<>1 OR (v_kpi->>'expected_positions')::integer<>1
    OR (v_kpi->>'count_events')::integer<>1 THEN
  RAISE EXCEPTION 'QA_G16A2_KPI_SOURCE_MISMATCH:%',v_kpi;
 END IF;
END;
$read_scope$;

-- Owner retains historical access even when the session is completed.
RESET ROLE;
SELECT set_config('request.jwt.claim.sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',true);
SELECT set_config('request.jwt.claims','{"sub":"19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c","role":"authenticated"}',true);
SET LOCAL ROLE authenticated;
DO $owner_scope$
DECLARE v_rows integer;
BEGIN
 IF NOT counting_private.is_platform_owner()
    OR NOT counting_private.can_read_supervisor_session('b2600000-0000-4000-8000-000000000004') THEN
  RAISE EXCEPTION 'QA_G16A2_OWNER_CLOSED_SESSION_ACCESS_DENIED';
 END IF;
 SELECT count(*) INTO v_rows FROM public.count_sessions WHERE id='b2600000-0000-4000-8000-000000000004';
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_G16A2_OWNER_CLOSED_SESSION_RLS:%',v_rows; END IF;
 SELECT count(*) INTO v_rows FROM public.count_expected_balances WHERE session_id='b2600000-0000-4000-8000-000000000004';
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_G16A2_OWNER_CLOSED_EXPECTED_RLS:%',v_rows; END IF;
 SELECT count(*) INTO v_rows FROM public.count_entry_images WHERE entry_id='b2600000-0000-4000-8000-000000000120';
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_G16A2_OWNER_CLOSED_IMAGE_RLS:%',v_rows; END IF;
 SELECT count(*) INTO v_rows FROM public.count_session_product_costs WHERE session_id='b2600000-0000-4000-8000-000000000004';
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_G16A2_OWNER_CLOSED_COST_RLS:%',v_rows; END IF;
 SELECT count(*) INTO v_rows FROM public.count_exports WHERE session_id='b2600000-0000-4000-8000-000000000004';
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_G16A2_OWNER_CLOSED_EXPORT_RLS:%',v_rows; END IF;
END;
$owner_scope$;
RESET ROLE;
SELECT set_config('request.jwt.claim.sub','8a4ed15b-f947-438e-8679-08a4a9874b96',true);
SELECT set_config('request.jwt.claims','{"sub":"8a4ed15b-f947-438e-8679-08a4a9874b96","role":"authenticated"}',true);
SET LOCAL ROLE authenticated;

-- Team actions: pause -> resume -> replace by platform user_id -> remove -> available again.
DO $team_actions$
DECLARE
 v_pause jsonb; v_resume jsonb; v_replace jsonb; v_remove jsonb;
 v_old_status text; v_new_member uuid; v_new_status text;
 v_candidates integer; v_entries integer; v_kpi jsonb;
 v_denied boolean:=false; v_message text;
BEGIN
 v_pause:=public.count_rotate_session_member(
  'b2600000-0000-4000-8000-000000000001','b2600000-0000-4000-8000-000000000030',NULL,'pause',NULL);
 SELECT status INTO v_old_status FROM public.count_assignments
 WHERE session_id='b2600000-0000-4000-8000-000000000001' AND member_id='b2600000-0000-4000-8000-000000000030';
 IF v_old_status IS DISTINCT FROM 'paused' OR v_pause->>'action' IS DISTINCT FROM 'pause' THEN
  RAISE EXCEPTION 'QA_G16A2_PAUSE_FAILED';
 END IF;

 v_resume:=public.count_rotate_session_member(
  'b2600000-0000-4000-8000-000000000001','b2600000-0000-4000-8000-000000000030',NULL,'resume',NULL);
 SELECT status INTO v_old_status FROM public.count_assignments
 WHERE session_id='b2600000-0000-4000-8000-000000000001' AND member_id='b2600000-0000-4000-8000-000000000030';
 IF v_old_status IS DISTINCT FROM 'assigned' OR v_resume->>'action' IS DISTINCT FROM 'resume' THEN
  RAISE EXCEPTION 'QA_G16A2_RESUME_FAILED';
 END IF;

 v_replace:=public.count_ensure_membership_and_replace_counter(
  'b2600000-0000-4000-8000-000000000001',
  'b2600000-0000-4000-8000-000000000030',
  '55dc779c-2e70-4359-8212-49c7f6e5f3e3',
  NULL);
 IF v_replace->>'ok' IS DISTINCT FROM 'true' OR coalesce((v_replace->>'replacement_count')::integer,0)<>1 THEN
  RAISE EXCEPTION 'QA_G16A2_ATOMIC_REPLACEMENT_FAILED:%',v_replace;
 END IF;
 SELECT id INTO v_new_member FROM public.count_members
 WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
  AND user_id='55dc779c-2e70-4359-8212-49c7f6e5f3e3' AND role='counter' AND status='active';
  PERFORM set_config('qa.g16a2_new_member',v_new_member::text,true);
 SELECT a.status INTO v_new_status
 FROM public.count_assignments a WHERE a.session_id='b2600000-0000-4000-8000-000000000001'
  AND a.member_id=v_new_member AND a.status='assigned';
 IF v_new_member IS NULL OR v_new_status IS DISTINCT FROM 'assigned' THEN
  RAISE EXCEPTION 'QA_G16A2_REPLACEMENT_MEMBERSHIP_OR_ASSIGNMENT_MISSING';
 END IF;

 v_remove:=public.count_mission_team_remove('b2600000-0000-4000-8000-000000000001',v_new_member);
 SELECT status INTO v_new_status FROM public.count_assignments
 WHERE session_id='b2600000-0000-4000-8000-000000000001' AND member_id=v_new_member;
 IF v_new_status IS DISTINCT FROM 'paused' OR v_remove->>'count_entries_preserved' IS DISTINCT FROM 'true' THEN
  RAISE EXCEPTION 'QA_G16A2_REMOVE_FAILED:%',v_remove;
 END IF;
 IF NOT EXISTS (SELECT 1 FROM public.count_members
  WHERE id=v_new_member AND status='active' AND project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a') THEN
  RAISE EXCEPTION 'QA_G16A2_REMOVAL_CHANGED_PROJECT_MEMBERSHIP';
 END IF; 
  IF v_remove->>'audit_log_written' IS DISTINCT FROM 'true' THEN
   RAISE EXCEPTION 'QA_G16A2_TEAM_REMOVE_AUDIT_FLAG_MISSING:%',v_remove;
  END IF;
 SELECT count(*) INTO v_candidates FROM public.count_mission_team_candidates('b2600000-0000-4000-8000-000000000001')
 WHERE user_id='55dc779c-2e70-4359-8212-49c7f6e5f3e3';
 IF v_candidates<>1 THEN RAISE EXCEPTION 'QA_G16A2_REMOVED_MEMBER_NOT_AVAILABLE:%',v_candidates; END IF;
 SELECT count(*) INTO v_entries FROM public.count_entries WHERE session_id='b2600000-0000-4000-8000-000000000001';
 IF v_entries<>1 THEN RAISE EXCEPTION 'QA_G16A2_COUNT_HISTORY_NOT_PRESERVED:%',v_entries; END IF;
 v_kpi:=public.count_session_kpis('b2600000-0000-4000-8000-000000000001');
 IF (v_kpi->>'active_members')::integer<>2 THEN
  RAISE EXCEPTION 'QA_G16A2_TEAM_KPI_DISTINCT_MEMBER_COUNT_MISMATCH:%',v_kpi;
 END IF;

 -- Exact assigned-Supervisor write boundary: Supervisor A cannot mutate B or C.
 BEGIN
  PERFORM public.count_mission_team_remove(
   'b2600000-0000-4000-8000-000000000002','b2600000-0000-4000-8000-000000000030');
  RAISE EXCEPTION 'QA_G16A2_OTHER_SUPERVISOR_REMOVE_SHOULD_BE_DENIED';
 EXCEPTION WHEN OTHERS THEN
  GET STACKED DIAGNOSTICS v_message=MESSAGE_TEXT;
  IF v_message='QA_G16A2_OTHER_SUPERVISOR_REMOVE_SHOULD_BE_DENIED' THEN RAISE; END IF;
  IF position('SUPERVISOR_MISSION_ASSIGNMENT_REQUIRED' IN v_message)=0 THEN RAISE; END IF;
  v_denied:=true;
 END;
 IF NOT v_denied THEN RAISE EXCEPTION 'QA_G16A2_OTHER_SUPERVISOR_REMOVE_NOT_DENIED'; END IF;
END;
$team_actions$;

-- Ensure the NULL-supervisor session's single Counter assignment is visible,
-- but no Supervisor can pass the exact write gate for it.
DO $null_session$
DECLARE v_assignments integer; v_denied boolean:=false; v_message text;
BEGIN
 SELECT count(*) INTO v_assignments FROM public.count_assignments
 WHERE session_id='b2600000-0000-4000-8000-000000000003' AND status IN ('assigned','active');
 IF v_assignments<>1 THEN RAISE EXCEPTION 'QA_G16A2_NULL_SESSION_COUNTER_ASSIGNMENT_MISSING:%',v_assignments; END IF;
 BEGIN
  PERFORM public.count_mission_team_remove(
   'b2600000-0000-4000-8000-000000000003','b2600000-0000-4000-8000-000000000031');
  RAISE EXCEPTION 'QA_G16A2_NULL_SUPERVISOR_WRITE_SHOULD_BE_DENIED';
 EXCEPTION WHEN OTHERS THEN
  GET STACKED DIAGNOSTICS v_message=MESSAGE_TEXT;
  IF v_message='QA_G16A2_NULL_SUPERVISOR_WRITE_SHOULD_BE_DENIED' THEN RAISE; END IF;
  IF position('SUPERVISOR_MISSION_ASSIGNMENT_REQUIRED' IN v_message)=0 THEN RAISE; END IF;
  v_denied:=true;
 END;
 IF NOT v_denied THEN RAISE EXCEPTION 'QA_G16A2_NULL_SUPERVISOR_WRITE_NOT_DENIED'; END IF;
END;
$null_session$;

RESET ROLE;
DO $audit_proof$
DECLARE v_member text := current_setting('qa.g16a2_new_member',true); v_rows integer;
BEGIN
 IF v_member IS NULL THEN RAISE EXCEPTION 'QA_G16A2_NEW_MEMBER_ID_NOT_CAPTURED'; END IF;
 SELECT count(*) INTO v_rows FROM public.count_audit_log
 WHERE action='operation.counter.removed'
  AND entity_id='b2600000-0000-4000-8000-000000000001'
  AND details->>'member_id'=v_member;
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_G16A2_TEAM_REMOVE_AUDIT_MISSING_FOR_REPLACEMENT_MEMBER:%:%',v_member,v_rows; END IF;
END;
$audit_proof$;
ROLLBACK;

-- All QA counts must be zero after rollback. No audit/stock/accounting event persists.
SELECT
 (SELECT count(*) FROM public.count_sessions WHERE id::text LIKE 'b2600000-%') AS qa_sessions,
 (SELECT count(*) FROM public.count_user_accounts WHERE display_name LIKE 'QA_G16A2%') AS qa_accounts,
 (SELECT count(*) FROM public.count_members WHERE username LIKE 'qa_g16a2_%') AS qa_members,
 (SELECT count(*) FROM public.count_products WHERE barcode LIKE 'QA_G16A2%') AS qa_products,
 (SELECT count(*) FROM public.count_expected_balances eb JOIN public.count_sessions s ON s.id=eb.session_id WHERE s.id::text LIKE 'b2600000-%') AS qa_expected,
 (SELECT count(*) FROM public.count_entries WHERE scan_code LIKE 'QA_G16A2%') AS qa_entries,
 (SELECT count(*) FROM public.count_entry_images WHERE storage_path LIKE '%b2600000-%') AS qa_images,
 (SELECT count(*) FROM public.count_session_product_costs WHERE session_id::text LIKE 'b2600000-%') AS qa_costs,
 (SELECT count(*) FROM public.count_exports WHERE session_id::text LIKE 'b2600000-%') AS qa_exports,
 (SELECT count(*) FROM public.count_assignments a JOIN public.count_sessions s ON s.id=a.session_id WHERE s.id::text LIKE 'b2600000-%') AS qa_assignments,
 (SELECT count(*) FROM public.count_devices WHERE device_id LIKE 'QA_G16A2%') AS qa_devices,
 (SELECT count(*) FROM public.count_presence WHERE device_id LIKE 'QA_G16A2%') AS qa_presence,
 (SELECT count(*) FROM public.count_audit_log WHERE entity_id='b2600000-0000-4000-8000-000000000001') AS qa_audit;

-- G16-A-FIX-3 Golden QA — rawaea-staging only.
-- Uses existing auth.users identities. Every fixture and audit write is inside BEGIN/ROLLBACK.
-- No table/column/constraint changes. The historical assignment stays paused; the removal
-- event is asserted on count_session_team_members.status='removed' + removed_at.

BEGIN;
SET LOCAL TIME ZONE 'UTC';

SELECT set_config('request.jwt.claim.sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',true);
SELECT set_config('request.jwt.claims','{"sub":"19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c","role":"authenticated"}',true);

-- Existing Auth users: supervisor 8a4..., counter 55dc..., platform owner 19cf...
INSERT INTO public.count_user_accounts(user_id,display_name,default_role_id,status,created_by)
VALUES
 ('8a4ed15b-f947-438e-8679-08a4a9874b96','QA_G16A3_SUPERVISOR','063c74e2-5ca0-41ff-b617-0ae031bf2083','active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c'),
 ('55dc779c-2e70-4359-8212-49c7f6e5f3e3','QA_G16A3_COUNTER','8bce631e-2822-4041-acea-5745526c853f','active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c')
ON CONFLICT(user_id) DO UPDATE SET
 display_name=EXCLUDED.display_name,default_role_id=EXCLUDED.default_role_id,status='active';

INSERT INTO public.count_members(id,project_id,user_id,display_name,username,role,role_id,status)
VALUES
 ('b3600000-0000-4000-8000-000000000020','5086b36c-ee5d-44ae-83e0-50b76c26029a',
  '8a4ed15b-f947-438e-8679-08a4a9874b96','QA_G16A3_SUPERVISOR','qa_g16a3_supervisor',
  'supervisor','063c74e2-5ca0-41ff-b617-0ae031bf2083','active'),
 ('b3600000-0000-4000-8000-000000000030','5086b36c-ee5d-44ae-83e0-50b76c26029a',
  '55dc779c-2e70-4359-8212-49c7f6e5f3e3','QA_G16A3_COUNTER','qa_g16a3_counter',
  'counter','8bce631e-2822-4041-acea-5745526c853f','active'),
 ('b3600000-0000-4000-8000-000000000031','46a64b12-a436-47da-bf8c-0a8de27fbd2b',
  '55dc779c-2e70-4359-8212-49c7f6e5f3e3','QA_G16A3_COUNTER_OTHER_PROJECT','qa_g16a3_counter_other_project',
  'counter','8bce631e-2822-4041-acea-5745526c853f','active');

INSERT INTO public.count_sessions(
 id,project_id,name,status,created_by,branch_location_id,site_location_id,
 operation_code,operation_type,supervisor_member_id,planned_start_at,schedule_timezone
) VALUES
 ('b3600000-0000-4000-8000-000000000001','5086b36c-ee5d-44ae-83e0-50b76c26029a',
  'QA_G16A3_REMOVAL_SESSION','planned','8a4ed15b-f947-438e-8679-08a4a9874b96',
  '65457b2a-a5d5-4c41-90fa-358c21aaf2c1','65457b2a-a5d5-4c41-90fa-358c21aaf2c1',
  'QA_G16A3_A','full_inventory','b3600000-0000-4000-8000-000000000020','2026-12-20T17:10:00Z','Africa/Cairo'),
 ('b3600000-0000-4000-8000-000000000002','46a64b12-a436-47da-bf8c-0a8de27fbd2b',
  'QA_G16A3_OTHER_OPEN_SESSION','planned','8a4ed15b-f947-438e-8679-08a4a9874b96',
  NULL,NULL,'QA_G16A3_B','full_inventory',NULL,'2026-12-20T17:10:00Z','Africa/Cairo');
UPDATE public.count_sessions SET status='active',started_at=now()
WHERE id IN ('b3600000-0000-4000-8000-000000000001','b3600000-0000-4000-8000-000000000002');

INSERT INTO public.count_teams(id,project_id,code,name,status,created_by)
VALUES ('b3600000-0000-4000-8000-000000000040','5086b36c-ee5d-44ae-83e0-50b76c26029a',
 'TEAM-A316000001','QA_G16A3_TEAM','active','8a4ed15b-f947-438e-8679-08a4a9874b96');
INSERT INTO public.count_team_members(id,project_id,team_id,member_id,team_role,status,added_by)
VALUES ('b3600000-0000-4000-8000-000000000041','5086b36c-ee5d-44ae-83e0-50b76c26029a',
 'b3600000-0000-4000-8000-000000000040','b3600000-0000-4000-8000-000000000030',
 'member','active','8a4ed15b-f947-438e-8679-08a4a9874b96');
INSERT INTO public.count_session_teams(id,project_id,session_id,team_id,status,assigned_by)
VALUES ('b3600000-0000-4000-8000-000000000042','5086b36c-ee5d-44ae-83e0-50b76c26029a',
 'b3600000-0000-4000-8000-000000000001','b3600000-0000-4000-8000-000000000040',
 'active','8a4ed15b-f947-438e-8679-08a4a9874b96');

INSERT INTO public.count_products(id,project_id,sku,barcode,name,base_unit,units,expected_qty,is_active)
VALUES ('b3600000-0000-4000-8000-000000000100','5086b36c-ee5d-44ae-83e0-50b76c26029a',
 'QA_G16A3_SKU','QA_G16A3_BARCODE','QA_G16A3_PRODUCT','piece','[]'::jsonb,10,true);

-- Fixture assignment + snapshot. Replica mode bypasses unrelated assignment guards for test setup only.
SET LOCAL session_replication_role='replica';
INSERT INTO public.count_assignments(id,project_id,session_id,member_id,location_id,status)
VALUES ('b3600000-0000-4000-8000-000000000044','5086b36c-ee5d-44ae-83e0-50b76c26029a',
 'b3600000-0000-4000-8000-000000000001','b3600000-0000-4000-8000-000000000030',
 '65457b2a-a5d5-4c41-90fa-358c21aaf2c1','assigned');
SET LOCAL session_replication_role='origin';
INSERT INTO public.count_session_team_members(id,project_id,session_team_id,member_id,assignment_id,assignment_origin,status)
VALUES ('b3600000-0000-4000-8000-000000000043','5086b36c-ee5d-44ae-83e0-50b76c26029a',
 'b3600000-0000-4000-8000-000000000042','b3600000-0000-4000-8000-000000000030',
 'b3600000-0000-4000-8000-000000000044','preexisting','assigned');

SET LOCAL session_replication_role='replica';
INSERT INTO public.count_entries(
 id,session_id,project_id,product_id,location_id,member_id,client_event_id,
 quantity,unit,scan_code,counted_at,note
) VALUES (
 'b3600000-0000-4000-8000-000000000110','b3600000-0000-4000-8000-000000000001',
 '5086b36c-ee5d-44ae-83e0-50b76c26029a','b3600000-0000-4000-8000-000000000100',
 '65457b2a-a5d5-4c41-90fa-358c21aaf2c1','b3600000-0000-4000-8000-000000000030',
 'b3600000-0000-4000-8000-000000000111',8,'piece','QA_G16A3_BARCODE',now(),'QA_G16A3 preserve count entry'
);
SET LOCAL session_replication_role='origin';

-- Supervisor executes the real removal-event RPC under its own authenticated identity.
SELECT set_config('request.jwt.claim.sub','8a4ed15b-f947-438e-8679-08a4a9874b96',true);
SELECT set_config('request.jwt.claims','{"sub":"8a4ed15b-f947-438e-8679-08a4a9874b96","role":"authenticated"}',true);
SET LOCAL ROLE authenticated;

DO $perform_removal$
DECLARE v_result jsonb;
BEGIN
 v_result:=public.count_mission_team_remove(
  'b3600000-0000-4000-8000-000000000001','b3600000-0000-4000-8000-000000000030');
 IF v_result->>'team_snapshots_removed' IS DISTINCT FROM '1' THEN
  RAISE EXCEPTION 'QA_G16A3_REMOVE_RPC_DID_NOT_REMOVE_ONE_TEAM_SNAPSHOT: %',v_result;
 END IF;
END;
$perform_removal$;

DO $removed_ids_rls_test$
DECLARE v_visible integer;
BEGIN
 SELECT count(*) INTO v_visible
 FROM public.count_mission_team_removed_assignment_ids('b3600000-0000-4000-8000-000000000001')
 WHERE assignment_id='b3600000-0000-4000-8000-000000000044';
 IF v_visible<>1 THEN
  RAISE EXCEPTION 'QA_G16A3_SUPERVISOR_CANNOT_READ_REMOVED_ASSIGNMENT_ID: %',v_visible;
 END IF;
END;
$removed_ids_rls_test$;

-- The RPC runs as Supervisor; switch back to migration owner for direct snapshot verification.
-- JWT claims remain the Supervisor so protected RPC authorization remains representative.
RESET ROLE;
DO $remove_test$
DECLARE
 v_result jsonb;
 v_assignment_status text;
 v_snapshot_status text;
 v_removed_at timestamptz;
 v_kpi jsonb;
 v_candidate boolean;
 v_permissions text[];
 v_entry_count integer;
 v_member_status text;
BEGIN
 v_result:=jsonb_build_object('team_snapshots_removed','1');
 SELECT status INTO v_assignment_status FROM public.count_assignments
 WHERE id='b3600000-0000-4000-8000-000000000044';
 SELECT status,removed_at INTO v_snapshot_status,v_removed_at FROM public.count_session_team_members
 WHERE assignment_id='b3600000-0000-4000-8000-000000000044';
 SELECT status INTO v_member_status FROM public.count_members
 WHERE id='b3600000-0000-4000-8000-000000000030';
 SELECT count(*) INTO v_entry_count FROM public.count_entries
 WHERE id='b3600000-0000-4000-8000-000000000110';
 v_kpi:=public.count_session_kpis('b3600000-0000-4000-8000-000000000001');
 SELECT EXISTS(SELECT 1 FROM public.count_mission_team_candidates('b3600000-0000-4000-8000-000000000001')
  WHERE user_id='55dc779c-2e70-4359-8212-49c7f6e5f3e3') INTO v_candidate;

 IF v_result->>'team_snapshots_removed' IS DISTINCT FROM '1'
   OR v_assignment_status IS DISTINCT FROM 'paused'
   OR v_snapshot_status IS DISTINCT FROM 'removed'
   OR v_removed_at IS NULL
   OR v_member_status IS DISTINCT FROM 'active'
   OR v_entry_count<>1
   OR (v_kpi->>'active_members')::integer<>0
   OR NOT v_candidate THEN
  RAISE EXCEPTION 'QA_G16A3_REMOVAL_POSTCONDITIONS_FAILED: result=%, assignment=%, snapshot=%, removed_at=%, member=%, entries=%, kpi=%, candidate=%',
    v_result,v_assignment_status,v_snapshot_status,v_removed_at,v_member_status,v_entry_count,v_kpi,v_candidate;
 END IF;
END;
$remove_test$;

-- A removed counter is globally available when no other open Counter/Supervisor/Recount work exists.
RESET ROLE;
SELECT set_config('request.jwt.claim.sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',true);
SELECT set_config('request.jwt.claims','{"sub":"19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c","role":"authenticated"}',true);
SET LOCAL ROLE authenticated;
DO $availability_test$
DECLARE v_permissions text[];
BEGIN
 SELECT application_permissions INTO v_permissions
 FROM public.count_project_member_directory_v2(ARRAY['5086b36c-ee5d-44ae-83e0-50b76c26029a'::uuid])
 WHERE id='b3600000-0000-4000-8000-000000000030';
 IF NOT ('count.operation.assignable'=ANY(coalesce(v_permissions,ARRAY[]::text[]))) THEN
  RAISE EXCEPTION 'QA_G16A3_REMOVED_COUNTER_NOT_AVAILABLE: %',v_permissions;
 END IF;
END;
$availability_test$;

-- Create a second open operation in another project for the same Auth identity.
-- This assignment is intentionally inserted with replica mode to simulate another legal active workload.
RESET ROLE;
SET LOCAL session_replication_role='replica';
INSERT INTO public.count_assignments(id,project_id,session_id,member_id,location_id,status)
VALUES ('b3600000-0000-4000-8000-000000000045','46a64b12-a436-47da-bf8c-0a8de27fbd2b',
 'b3600000-0000-4000-8000-000000000002','b3600000-0000-4000-8000-000000000031',NULL,'assigned');
SET LOCAL session_replication_role='origin';

SELECT set_config('request.jwt.claim.sub','8a4ed15b-f947-438e-8679-08a4a9874b96',true);
SELECT set_config('request.jwt.claims','{"sub":"8a4ed15b-f947-438e-8679-08a4a9874b96","role":"authenticated"}',true);
SET LOCAL ROLE authenticated;
DO $busy_test$
DECLARE v_permissions text[]; v_candidate boolean;
BEGIN
 SELECT application_permissions INTO v_permissions
 FROM public.count_project_member_directory_v2(ARRAY['5086b36c-ee5d-44ae-83e0-50b76c26029a'::uuid])
 WHERE id='b3600000-0000-4000-8000-000000000030';
 SELECT EXISTS(SELECT 1 FROM public.count_mission_team_candidates('b3600000-0000-4000-8000-000000000001')
  WHERE user_id='55dc779c-2e70-4359-8212-49c7f6e5f3e3') INTO v_candidate;
 IF 'count.operation.assignable'=ANY(coalesce(v_permissions,ARRAY[]::text[])) OR v_candidate THEN
  RAISE EXCEPTION 'QA_G16A3_COUNTER_WRONGLY_AVAILABLE_WITH_OTHER_OPEN_ASSIGNMENT: permissions=%, candidate=%',
    v_permissions,v_candidate;
 END IF;
END;
$busy_test$;

ROLLBACK;

-- Rollback proof: every QA_G16A3 fixture and audit row must be 0.
DO $cleanup_assert$
DECLARE v_total integer;
BEGIN
 SELECT
  (SELECT count(*) FROM public.count_user_accounts WHERE display_name LIKE 'QA_G16A3%')+
  (SELECT count(*) FROM public.count_members WHERE username LIKE 'qa_g16a3_%')+
  (SELECT count(*) FROM public.count_sessions WHERE name LIKE 'QA_G16A3%')+
  (SELECT count(*) FROM public.count_assignments WHERE id IN ('b3600000-0000-4000-8000-000000000044','b3600000-0000-4000-8000-000000000045'))+
  (SELECT count(*) FROM public.count_session_team_members WHERE id='b3600000-0000-4000-8000-000000000043')+
  (SELECT count(*) FROM public.count_session_teams WHERE id='b3600000-0000-4000-8000-000000000042')+
  (SELECT count(*) FROM public.count_teams WHERE code='TEAM-A316000001')+
  (SELECT count(*) FROM public.count_team_members WHERE id='b3600000-0000-4000-8000-000000000041')+
  (SELECT count(*) FROM public.count_products WHERE sku='QA_G16A3_SKU')+
  (SELECT count(*) FROM public.count_entries WHERE note='QA_G16A3 preserve count entry')+
  (SELECT count(*) FROM public.count_audit_log WHERE action='operation.counter.removed'
    AND entity_id='b3600000-0000-4000-8000-000000000001')
 INTO v_total;
 IF v_total<>0 THEN RAISE EXCEPTION 'QA_G16A3_ROLLBACK_RESIDUALS:%',v_total; END IF;
END;
$cleanup_assert$;

SELECT
 (SELECT count(*) FROM public.count_user_accounts WHERE display_name LIKE 'QA_G16A3%') AS qa_accounts,
 (SELECT count(*) FROM public.count_members WHERE username LIKE 'qa_g16a3_%') AS qa_members,
 (SELECT count(*) FROM public.count_sessions WHERE name LIKE 'QA_G16A3%') AS qa_sessions,
 (SELECT count(*) FROM public.count_assignments WHERE id IN ('b3600000-0000-4000-8000-000000000044','b3600000-0000-4000-8000-000000000045')) AS qa_assignments,
 (SELECT count(*) FROM public.count_session_team_members WHERE id='b3600000-0000-4000-8000-000000000043') AS qa_team_snapshots,
 (SELECT count(*) FROM public.count_session_teams WHERE id='b3600000-0000-4000-8000-000000000042') AS qa_session_teams,
 (SELECT count(*) FROM public.count_teams WHERE code='TEAM-A316000001') AS qa_teams,
 (SELECT count(*) FROM public.count_team_members WHERE id='b3600000-0000-4000-8000-000000000041') AS qa_team_members,
 (SELECT count(*) FROM public.count_products WHERE sku='QA_G16A3_SKU') AS qa_products,
 (SELECT count(*) FROM public.count_entries WHERE note='QA_G16A3 preserve count entry') AS qa_entries,
 (SELECT count(*) FROM public.count_audit_log WHERE action='operation.counter.removed'
   AND entity_id='b3600000-0000-4000-8000-000000000001') AS qa_audit;

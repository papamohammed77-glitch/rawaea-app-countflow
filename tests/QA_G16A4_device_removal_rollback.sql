-- G16-A-FIX-4 Golden QA — rawaea-staging only.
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
 ('8a4ed15b-f947-438e-8679-08a4a9874b96','QA_G16A4_SUPERVISOR','063c74e2-5ca0-41ff-b617-0ae031bf2083','active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c'),
 ('55dc779c-2e70-4359-8212-49c7f6e5f3e3','QA_G16A4_COUNTER','8bce631e-2822-4041-acea-5745526c853f','active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c')
ON CONFLICT(user_id) DO UPDATE SET
 display_name=EXCLUDED.display_name,default_role_id=EXCLUDED.default_role_id,status='active';

INSERT INTO public.count_members(id,project_id,user_id,display_name,username,role,role_id,status)
VALUES
 ('a4600000-0000-4000-8000-000000000020','5086b36c-ee5d-44ae-83e0-50b76c26029a',
  '8a4ed15b-f947-438e-8679-08a4a9874b96','QA_G16A4_SUPERVISOR','qa_g16a3_supervisor',
  'supervisor','063c74e2-5ca0-41ff-b617-0ae031bf2083','active'),
 ('a4600000-0000-4000-8000-000000000030','5086b36c-ee5d-44ae-83e0-50b76c26029a',
  '55dc779c-2e70-4359-8212-49c7f6e5f3e3','QA_G16A4_COUNTER','qa_g16a3_counter',
  'counter','8bce631e-2822-4041-acea-5745526c853f','active'),
 ('a4600000-0000-4000-8000-000000000031','46a64b12-a436-47da-bf8c-0a8de27fbd2b',
  '55dc779c-2e70-4359-8212-49c7f6e5f3e3','QA_G16A4_COUNTER_OTHER_PROJECT','qa_g16a3_counter_other_project',
  'counter','8bce631e-2822-4041-acea-5745526c853f','active');

INSERT INTO public.count_sessions(
 id,project_id,name,status,created_by,branch_location_id,site_location_id,
 operation_code,operation_type,supervisor_member_id,planned_start_at,schedule_timezone
) VALUES
 ('a4600000-0000-4000-8000-000000000001','5086b36c-ee5d-44ae-83e0-50b76c26029a',
  'QA_G16A4_REMOVAL_SESSION','planned','8a4ed15b-f947-438e-8679-08a4a9874b96',
  '65457b2a-a5d5-4c41-90fa-358c21aaf2c1','65457b2a-a5d5-4c41-90fa-358c21aaf2c1',
  'QA_G16A4_A','full_inventory','a4600000-0000-4000-8000-000000000020','2026-12-20T17:10:00Z','Africa/Cairo'),
 ('a4600000-0000-4000-8000-000000000002','46a64b12-a436-47da-bf8c-0a8de27fbd2b',
  'QA_G16A4_OTHER_OPEN_SESSION','planned','8a4ed15b-f947-438e-8679-08a4a9874b96',
  NULL,NULL,'QA_G16A4_B','full_inventory',NULL,'2026-12-20T17:10:00Z','Africa/Cairo');
UPDATE public.count_sessions SET status='active',started_at=now()
WHERE id IN ('a4600000-0000-4000-8000-000000000001','a4600000-0000-4000-8000-000000000002');

INSERT INTO public.count_products(id,project_id,sku,barcode,name,base_unit,units,expected_qty,is_active)
VALUES ('a4600000-0000-4000-8000-000000000100','5086b36c-ee5d-44ae-83e0-50b76c26029a',
 'QA_G16A4_SKU','QA_G16A4_BARCODE','QA_G16A4_PRODUCT','piece','[]'::jsonb,10,true);

-- A real leaf shelf under the assigned branch is required by the count-entry guard.
INSERT INTO public.count_locations(id,project_id,parent_id,location_type,code,name)
VALUES('a4600000-0000-4000-8000-000000000101','5086b36c-ee5d-44ae-83e0-50b76c26029a',
 '65457b2a-a5d5-4c41-90fa-358c21aaf2c1','shelf','QA_G16A4_SHELF','QA_G16A4 shelf');

-- Direct assignment without a pre-existing team/snapshot. Replica mode bypasses unrelated assignment guards for test setup only.
SET LOCAL session_replication_role='replica';
INSERT INTO public.count_assignments(id,project_id,session_id,member_id,location_id,status)
VALUES ('a4600000-0000-4000-8000-000000000044','5086b36c-ee5d-44ae-83e0-50b76c26029a',
 'a4600000-0000-4000-8000-000000000001','a4600000-0000-4000-8000-000000000030',
 'a4600000-0000-4000-8000-000000000101','assigned');
SET LOCAL session_replication_role='origin';
SET LOCAL session_replication_role='replica';
INSERT INTO public.count_entries(
 id,session_id,project_id,product_id,location_id,member_id,client_event_id,
 quantity,unit,scan_code,counted_at,note
) VALUES (
 'a4600000-0000-4000-8000-000000000110','a4600000-0000-4000-8000-000000000001',
 '5086b36c-ee5d-44ae-83e0-50b76c26029a','a4600000-0000-4000-8000-000000000100',
 'a4600000-0000-4000-8000-000000000101','a4600000-0000-4000-8000-000000000030',
 'a4600000-0000-4000-8000-000000000111',8,'piece','QA_G16A4_BARCODE',now(),'QA_G16A4 preserve count entry'
);
SET LOCAL session_replication_role='origin';

-- D1: a revoked device can write/read before presence registration, then presence auto-reactivates it.
-- A new device also immediately records presence.
INSERT INTO public.count_devices(project_id,member_id,device_id,device_label,platform,app_version,status,revoked_by,revoked_at)
VALUES('5086b36c-ee5d-44ae-83e0-50b76c26029a','a4600000-0000-4000-8000-000000000030',
 'QA_G16A4_DEVICE_OLD','Legacy revoked device','web','qa','revoked',
 '19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',now());

SELECT set_config('request.jwt.claim.sub','55dc779c-2e70-4359-8212-49c7f6e5f3e3',true);
SELECT set_config('request.jwt.claims','{"sub":"55dc779c-2e70-4359-8212-49c7f6e5f3e3","role":"authenticated"}',true);
SET LOCAL ROLE authenticated;
DO $revoked_device_count_write$
DECLARE v_entry public.count_entries;v_log_rows integer;v_status text;
BEGIN
 SELECT status INTO v_status FROM public.count_devices
 WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
  AND member_id='a4600000-0000-4000-8000-000000000030'
  AND device_id='QA_G16A4_DEVICE_OLD';
 IF v_status IS DISTINCT FROM 'revoked' THEN
  RAISE EXCEPTION 'QA_G16A4_DEVICE_FIXTURE_NOT_REVOKED_BEFORE_TEST:%',v_status;
 END IF;

 v_entry:=public.count_record_entry(
  'a4600000-0000-4000-8000-000000000001',
  'a4600000-0000-4000-8000-000000000100',
  'a4600000-0000-4000-8000-000000000101',
  3,'piece','a4600000-0000-4000-8000-000000000112',
  'QA_G16A4_BARCODE','QA_G16A4_DEVICE_OLD',
  'QA_G16A4 unregistered/revoked device accepted'
 );
 IF v_entry.id IS NULL OR v_entry.device_id IS DISTINCT FROM 'QA_G16A4_DEVICE_OLD' THEN
  RAISE EXCEPTION 'QA_G16A4_REVOKED_DEVICE_COUNT_WRITE_BLOCKED:%',v_entry;
 END IF;

 SELECT count(*) INTO v_log_rows FROM public.count_get_counter_my_log(
  'a4600000-0000-4000-8000-000000000001','QA_G16A4_DEVICE_OLD'
 );
 IF v_log_rows=0 THEN
  RAISE EXCEPTION 'QA_G16A4_REVOKED_DEVICE_READ_PATH_BLOCKED';
 END IF;

 SELECT status INTO v_status FROM public.count_devices
 WHERE device_id='QA_G16A4_DEVICE_OLD';
 IF v_status IS DISTINCT FROM 'revoked' THEN
  RAISE EXCEPTION 'QA_G16A4_COUNT_WRITE_SHOULD_NOT_MUTATE_DEVICE_STATE:%',v_status;
 END IF;
END;
$revoked_device_count_write$;

DO $device_presence_test$
DECLARE v_old jsonb;v_new jsonb;
BEGIN
 v_old:=public.count_touch_presence('a4600000-0000-4000-8000-000000000001',
   'QA_G16A4_DEVICE_OLD','Legacy device','web','qa','online',NULL);
 v_new:=public.count_touch_presence('a4600000-0000-4000-8000-000000000001',
   'QA_G16A4_DEVICE_NEW','New device','web','qa','online',NULL);
 IF coalesce((v_old->>'ok')::boolean,false) IS NOT TRUE
   OR coalesce((v_new->>'ok')::boolean,false) IS NOT TRUE THEN
  RAISE EXCEPTION 'QA_G16A4_DEVICE_PRESENCE_WRITE_FAILED: old=%, new=%',v_old,v_new;
 END IF;
END;
$device_presence_test$;
RESET ROLE;
DO $device_auto_approval$
DECLARE v_active integer;v_presence integer;v_revoked_fields integer;
BEGIN
 SELECT count(*) INTO v_active FROM public.count_devices
 WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
   AND device_id IN ('QA_G16A4_DEVICE_OLD','QA_G16A4_DEVICE_NEW') AND status='active';
 SELECT count(*) INTO v_presence FROM public.count_presence
 WHERE session_id='a4600000-0000-4000-8000-000000000001'
   AND device_id IN ('QA_G16A4_DEVICE_OLD','QA_G16A4_DEVICE_NEW');
 SELECT count(*) INTO v_revoked_fields FROM public.count_devices
 WHERE device_id='QA_G16A4_DEVICE_OLD' AND revoked_by IS NULL AND revoked_at IS NULL;
 IF v_active<>2 OR v_presence<>2 OR v_revoked_fields<>1 THEN
  RAISE EXCEPTION 'QA_G16A4_DEVICE_AUTO_APPROVAL_FAILED: active=%, presence=%, revoked_fields=%',
   v_active,v_presence,v_revoked_fields;
 END IF;
END;
$device_auto_approval$;

-- Supervisor executes the real removal-event RPC under its own authenticated identity.
SELECT set_config('request.jwt.claim.sub','8a4ed15b-f947-438e-8679-08a4a9874b96',true);
SELECT set_config('request.jwt.claims','{"sub":"8a4ed15b-f947-438e-8679-08a4a9874b96","role":"authenticated"}',true);
SET LOCAL ROLE authenticated;

-- Replace a direct assignment that has no team link: the old row remains paused history,
-- but its removal event must be created in count_session_team_members.
DO $perform_replacement$
DECLARE v_result jsonb;v_incoming uuid;v_old_status text;v_snapshot_status text;v_active_count integer;v_active_id uuid;
BEGIN
 v_result:=public.count_rotate_session_member(
  'a4600000-0000-4000-8000-000000000001',
  'a4600000-0000-4000-8000-000000000030',
  'a4600000-0000-4000-8000-000000000101',
  'replace',
  '06f74391-d9ee-4e43-88bd-0fb677e2b08f');
 v_incoming:=(v_result->>'incoming_assignment_id')::uuid;
 SELECT status INTO v_old_status FROM public.count_assignments
  WHERE id='a4600000-0000-4000-8000-000000000044';
 SELECT CASE WHEN EXISTS(
   SELECT 1 FROM public.count_mission_team_removed_assignment_ids('a4600000-0000-4000-8000-000000000001')
   WHERE assignment_id='a4600000-0000-4000-8000-000000000044'
  ) THEN 'removed' ELSE NULL END INTO v_snapshot_status;
 SELECT count(*),(array_agg(id ORDER BY id))[1] INTO v_active_count,v_active_id
  FROM public.count_mission_team_active_roster('a4600000-0000-4000-8000-000000000001');
 IF v_result->>'outgoing_assignment_status'<>'paused'
   OR v_result->>'incoming_status'<>'assigned'
   OR v_incoming IS NULL
   OR v_old_status IS DISTINCT FROM 'paused'
   OR v_snapshot_status IS DISTINCT FROM 'removed'
   OR v_active_count<>1
   OR v_active_id IS DISTINCT FROM '06f74391-d9ee-4e43-88bd-0fb677e2b08f'::uuid THEN
  RAISE EXCEPTION 'QA_G16A4_REPLACE_SNAPSHOT_FAILED: result=%, old=%, snapshot=%, incoming=%, active_count=%, active_id=%',
   v_result,v_old_status,v_snapshot_status,v_incoming,v_active_count,v_active_id;
 END IF;
END;
$perform_replacement$;

-- Remove the replacement Counter as well; a second direct removal uses the same archived history container.
DO $perform_removal$
DECLARE v_result jsonb;
BEGIN
 v_result:=public.count_mission_team_remove(
  'a4600000-0000-4000-8000-000000000001','06f74391-d9ee-4e43-88bd-0fb677e2b08f');
 IF v_result->>'team_snapshots_removed' IS DISTINCT FROM '1' THEN
  RAISE EXCEPTION 'QA_G16A4_REMOVE_RPC_DID_NOT_REMOVE_REPLACEMENT_SNAPSHOT: %',v_result;
 END IF;
END;
$perform_removal$;

DO $removed_ids_rls_test$
DECLARE v_visible integer;
BEGIN
 SELECT count(*) INTO v_visible
 FROM public.count_mission_team_removed_assignment_ids('a4600000-0000-4000-8000-000000000001')
 WHERE assignment_id IN ('a4600000-0000-4000-8000-000000000044')
    OR assignment_id IN (
      SELECT id FROM public.count_assignments
      WHERE session_id='a4600000-0000-4000-8000-000000000001'
        AND member_id='06f74391-d9ee-4e43-88bd-0fb677e2b08f'
    );
 IF v_visible<>2 THEN
  RAISE EXCEPTION 'QA_G16A4_SUPERVISOR_CANNOT_READ_BOTH_REMOVED_ASSIGNMENTS: %',v_visible;
 END IF;
 SELECT count(*) INTO v_visible FROM public.count_mission_team_active_roster(
  'a4600000-0000-4000-8000-000000000001'
 );
 IF v_visible<>0 THEN
  RAISE EXCEPTION 'QA_G16A4_REMOVED_COUNTER_REMAINS_IN_ACTIVE_ROSTER: %',v_visible;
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
 v_snapshot_origin text;
 v_history_team_status text;
 v_history_link_status text;
 v_history_team_count integer;
 v_kpi jsonb;
 v_candidate boolean;
 v_permissions text[];
 v_entry_count integer;
 v_member_status text;
BEGIN
 v_result:=jsonb_build_object('team_snapshots_removed','1');
 SELECT status INTO v_assignment_status FROM public.count_assignments
 WHERE id='a4600000-0000-4000-8000-000000000044';
 SELECT stm.status,stm.removed_at,stm.assignment_origin,t.status,st.status
 INTO v_snapshot_status,v_removed_at,v_snapshot_origin,v_history_team_status,v_history_link_status
 FROM public.count_session_team_members stm
 JOIN public.count_session_teams st ON st.id=stm.session_team_id AND st.project_id=stm.project_id
 JOIN public.count_teams t ON t.id=st.team_id AND t.project_id=st.project_id
 WHERE stm.assignment_id='a4600000-0000-4000-8000-000000000044';
 SELECT count(*) INTO v_history_team_count FROM public.count_teams
 WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
   AND description LIKE '[countflow:auto-assignment-history]%';
 IF NOT EXISTS (
  SELECT 1 FROM public.count_assignments a
  JOIN public.count_session_team_members stm ON stm.assignment_id=a.id
  WHERE a.session_id='a4600000-0000-4000-8000-000000000001'
    AND a.member_id='06f74391-d9ee-4e43-88bd-0fb677e2b08f'
    AND a.status='paused' AND stm.status='removed' AND stm.removed_at IS NOT NULL
 ) THEN RAISE EXCEPTION 'QA_G16A4_REPLACEMENT_COUNTER_REMOVAL_SNAPSHOT_MISSING'; END IF;
 SELECT status INTO v_member_status FROM public.count_members
 WHERE id='a4600000-0000-4000-8000-000000000030';
 SELECT count(*) INTO v_entry_count FROM public.count_entries
 WHERE id='a4600000-0000-4000-8000-000000000110';
 v_kpi:=public.count_session_kpis('a4600000-0000-4000-8000-000000000001');
 SELECT EXISTS(SELECT 1 FROM public.count_mission_team_candidates('a4600000-0000-4000-8000-000000000001')
  WHERE user_id='55dc779c-2e70-4359-8212-49c7f6e5f3e3') INTO v_candidate;

 IF v_result->>'team_snapshots_removed' IS DISTINCT FROM '1'
   OR v_assignment_status IS DISTINCT FROM 'paused'
   OR v_snapshot_status IS DISTINCT FROM 'removed'
   OR v_removed_at IS NULL
   OR v_snapshot_origin IS DISTINCT FROM 'preexisting'
   OR v_history_team_status IS DISTINCT FROM 'archived'
   OR v_history_link_status IS DISTINCT FROM 'active'
   OR v_history_team_count<>1
   OR v_member_status IS DISTINCT FROM 'active'
   OR v_entry_count<>1
   OR (v_kpi->>'active_members')::integer<>0
   OR NOT v_candidate
   OR NOT EXISTS(SELECT 1 FROM public.count_mission_team_candidates('a4600000-0000-4000-8000-000000000001')
      WHERE user_id='4857b07c-4a54-4718-b8a2-daa5991a2acb') THEN
  RAISE EXCEPTION 'QA_G16A4_REMOVAL_POSTCONDITIONS_FAILED: result=%, assignment=%, snapshot=%, removed_at=%, origin=%, history_team=%, history_link=%, synthetic_count=%, member=%, entries=%, kpi=%, candidate=%',
    v_result,v_assignment_status,v_snapshot_status,v_removed_at,v_snapshot_origin,v_history_team_status,v_history_link_status,v_history_team_count,v_member_status,v_entry_count,v_kpi,v_candidate;
 END IF;
END;
$remove_test$;

-- D-WAIVER: an assigned Supervisor is denied both the helper and the waiver RPC.
-- This role's stored permission row includes device.manage; the effective app permission gate must still deny it.
SET LOCAL ROLE authenticated;
DO $waiver_supervisor_denied$
DECLARE
  v_allowed boolean;
  v_denied boolean := false;
  v_message text;
BEGIN
  v_allowed:=counting_private.can_manage_session_device(
    'a4600000-0000-4000-8000-000000000001'
  );
  IF v_allowed IS DISTINCT FROM false THEN
    RAISE EXCEPTION 'QA_G16A4_SUPERVISOR_DEVICE_MANAGE_MUST_BE_DENIED:%',v_allowed;
  END IF;
  BEGIN
    PERFORM public.count_waive_device_queue(
      'a4600000-0000-4000-8000-000000000001',
      'a4600000-0000-4000-8000-000000000030',
      'QA_G16A4_DEVICE_OLD',
      'QA_G16A4 unauthorized waiver attempt'
    );
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_message=MESSAGE_TEXT;
    IF v_message='SESSION_NOT_FOUND_OR_FORBIDDEN' THEN
      v_denied:=true;
    ELSE
      RAISE;
    END IF;
  END;
  IF NOT v_denied THEN
    RAISE EXCEPTION 'QA_G16A4_SUPERVISOR_WAIVER_RPC_WAS_NOT_DENIED';
  END IF;
END;
$waiver_supervisor_denied$;
RESET ROLE;

-- A removed counter is globally available when no other open Counter/Supervisor/Recount work exists.
RESET ROLE;
SELECT set_config('request.jwt.claim.sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',true);
SELECT set_config('request.jwt.claims','{"sub":"19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c","role":"authenticated"}',true);
SET LOCAL ROLE authenticated;
DO $availability_test$
DECLARE v_permissions text[];
BEGIN
 IF counting_private.can_manage_session_device('a4600000-0000-4000-8000-000000000001') IS DISTINCT FROM true THEN
  RAISE EXCEPTION 'QA_G16A4_PLATFORM_OWNER_DEVICE_WAIVER_PERMISSION_MISSING';
 END IF;
 SELECT application_permissions INTO v_permissions
 FROM public.count_project_member_directory_v2(ARRAY['5086b36c-ee5d-44ae-83e0-50b76c26029a'::uuid])
 WHERE id='a4600000-0000-4000-8000-000000000030';
 IF NOT ('count.operation.assignable'=ANY(coalesce(v_permissions,ARRAY[]::text[]))) THEN
  RAISE EXCEPTION 'QA_G16A4_REMOVED_COUNTER_NOT_AVAILABLE: %',v_permissions;
 END IF;
END;
$availability_test$;

-- Create a second open operation in another project for the same Auth identity.
-- This assignment is intentionally inserted with replica mode to simulate another legal active workload.
RESET ROLE;
SET LOCAL session_replication_role='replica';
INSERT INTO public.count_assignments(id,project_id,session_id,member_id,location_id,status)
VALUES ('a4600000-0000-4000-8000-000000000045','46a64b12-a436-47da-bf8c-0a8de27fbd2b',
 'a4600000-0000-4000-8000-000000000002','a4600000-0000-4000-8000-000000000031',NULL,'assigned');
SET LOCAL session_replication_role='origin';

SELECT set_config('request.jwt.claim.sub','8a4ed15b-f947-438e-8679-08a4a9874b96',true);
SELECT set_config('request.jwt.claims','{"sub":"8a4ed15b-f947-438e-8679-08a4a9874b96","role":"authenticated"}',true);
SET LOCAL ROLE authenticated;
DO $busy_test$
DECLARE v_permissions text[]; v_candidate boolean;
BEGIN
 SELECT application_permissions INTO v_permissions
 FROM public.count_project_member_directory_v2(ARRAY['5086b36c-ee5d-44ae-83e0-50b76c26029a'::uuid])
 WHERE id='a4600000-0000-4000-8000-000000000030';
 SELECT EXISTS(SELECT 1 FROM public.count_mission_team_candidates('a4600000-0000-4000-8000-000000000001')
  WHERE user_id='55dc779c-2e70-4359-8212-49c7f6e5f3e3') INTO v_candidate;
 IF 'count.operation.assignable'=ANY(coalesce(v_permissions,ARRAY[]::text[])) OR v_candidate THEN
  RAISE EXCEPTION 'QA_G16A4_COUNTER_WRONGLY_AVAILABLE_WITH_OTHER_OPEN_ASSIGNMENT: permissions=%, candidate=%',
    v_permissions,v_candidate;
 END IF;
END;
$busy_test$;

-- D3: seed one disposable legacy object as the migration owner, then prove that a Counter
-- cannot insert a new shelf-image object or metadata row under the authenticated RLS role.
-- All fixtures are in this transaction and are removed by the final ROLLBACK.
RESET ROLE;
DO $shelf_policy_contract$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM information_schema.tables WHERE table_schema='public' AND table_name='count_shelf_images')
  OR NOT EXISTS(SELECT 1 FROM storage.buckets WHERE id='shelf-images' AND public IS FALSE)
  OR NOT EXISTS(SELECT 1 FROM pg_trigger WHERE tgname='count_shelf_images_storage_guard' AND NOT tgisinternal)
  OR NOT EXISTS(SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='count_shelf_images'
    AND policyname='count_shelf_images_read' AND cmd='SELECT')
  OR NOT EXISTS(SELECT 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects'
    AND policyname='shelf_images_counter_read' AND cmd='SELECT')
  OR NOT EXISTS(SELECT 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects'
    AND policyname='shelf_images_counter_delete_unregistered_own' AND cmd='DELETE')
  OR EXISTS(SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='count_shelf_images'
    AND policyname='count_shelf_images_insert')
  OR EXISTS(SELECT 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects'
    AND policyname='shelf_images_counter_upload')
  OR NOT (SELECT relrowsecurity FROM pg_class WHERE oid='public.count_shelf_images'::regclass)
  OR NOT (SELECT relrowsecurity FROM pg_class WHERE oid='storage.objects'::regclass)
 THEN RAISE EXCEPTION 'QA_G16A4_D3_POLICY_OR_HISTORIC_READ_CONTRACT_FAILED'; END IF;
END;
$shelf_policy_contract$;

-- This QA object is a transaction-local stand-in for a retained historical object.
INSERT INTO storage.objects(id,bucket_id,name,owner,metadata)
VALUES(
 'a4600000-0000-4000-8000-000000000120',
 'shelf-images',
 '5086b36c-ee5d-44ae-83e0-50b76c26029a/a4600000-0000-4000-8000-000000000001/a4600000-0000-4000-8000-000000000030/a4600000-0000-4000-8000-000000000101/shelf-1767000000000-a4600000-0000-4000-8000-000000000120.jpg',
 '55dc779c-2e70-4359-8212-49c7f6e5f3e3',
 '{"mimetype":"image/jpeg","size":"128"}'::jsonb
);

SELECT set_config('request.jwt.claim.sub','55dc779c-2e70-4359-8212-49c7f6e5f3e3',true);
SELECT set_config('request.jwt.claims','{"sub":"55dc779c-2e70-4359-8212-49c7f6e5f3e3","role":"authenticated"}',true);
SET LOCAL ROLE authenticated;
DO $d3_counter_inserts_denied$
DECLARE
  v_metadata_denied boolean := false;
  v_storage_denied boolean := false;
  v_state text;
  v_message text;
  v_path text := '5086b36c-ee5d-44ae-83e0-50b76c26029a/a4600000-0000-4000-8000-000000000001/a4600000-0000-4000-8000-000000000030/a4600000-0000-4000-8000-000000000101/shelf-1767000000000-a4600000-0000-4000-8000-000000000120.jpg';
BEGIN
  BEGIN
    INSERT INTO public.count_shelf_images(
      id,project_id,session_id,member_id,location_id,storage_path,mime_type,size_bytes,created_by
    ) VALUES (
      gen_random_uuid(),'5086b36c-ee5d-44ae-83e0-50b76c26029a',
      'a4600000-0000-4000-8000-000000000001','a4600000-0000-4000-8000-000000000030',
      'a4600000-0000-4000-8000-000000000101',v_path,'image/jpeg',128,auth.uid()
    );
  EXCEPTION WHEN insufficient_privilege THEN
    GET STACKED DIAGNOSTICS v_state=RETURNED_SQLSTATE,v_message=MESSAGE_TEXT;
    IF v_state='42501' THEN v_metadata_denied:=true; ELSE RAISE; END IF;
  END;
  IF NOT v_metadata_denied THEN
    RAISE EXCEPTION 'QA_G16A4_COUNTER_INSERTED_SHELF_IMAGE_METADATA';
  END IF;

  BEGIN
    INSERT INTO storage.objects(bucket_id,name,owner,metadata)
    VALUES(
      'shelf-images',
      replace(v_path,'shelf-1767000000000-a4600000-0000-4000-8000-000000000120.jpg',
        'shelf-1767000000001-a4600000-0000-4000-8000-000000000121.jpg'),
      auth.uid(),
      '{"mimetype":"image/jpeg","size":"128"}'::jsonb
    );
  EXCEPTION WHEN insufficient_privilege THEN
    GET STACKED DIAGNOSTICS v_state=RETURNED_SQLSTATE,v_message=MESSAGE_TEXT;
    IF v_state='42501' THEN v_storage_denied:=true; ELSE RAISE; END IF;
  END;
  IF NOT v_storage_denied THEN
    RAISE EXCEPTION 'QA_G16A4_COUNTER_UPLOADED_SHELF_IMAGE_OBJECT';
  END IF;
END;
$d3_counter_inserts_denied$;
RESET ROLE;

ROLLBACK;

-- Rollback proof: every QA_G16A4 fixture and audit row must be 0.
DO $cleanup_assert$
DECLARE v_total integer;
BEGIN
 SELECT
  (SELECT count(*) FROM public.count_user_accounts WHERE display_name LIKE 'QA_G16A4%')+
  (SELECT count(*) FROM public.count_members WHERE username LIKE 'qa_g16a4_%')+
  (SELECT count(*) FROM public.count_sessions WHERE name LIKE 'QA_G16A4%')+
  (SELECT count(*) FROM public.count_assignments WHERE session_id='a4600000-0000-4000-8000-000000000001')+
  (SELECT count(*) FROM public.count_session_team_members stm
    JOIN public.count_session_teams st ON st.id=stm.session_team_id AND st.project_id=stm.project_id
    WHERE st.session_id='a4600000-0000-4000-8000-000000000001')+
  (SELECT count(*) FROM public.count_session_teams WHERE session_id='a4600000-0000-4000-8000-000000000001')+
  (SELECT count(*) FROM public.count_teams WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
    AND description LIKE '[countflow:auto-assignment-history]%')+
  (SELECT count(*) FROM public.count_devices WHERE device_id LIKE 'QA_G16A4_DEVICE_%')+
  (SELECT count(*) FROM public.count_presence WHERE device_id LIKE 'QA_G16A4_DEVICE_%')+
  (SELECT count(*) FROM public.count_products WHERE sku='QA_G16A4_SKU')+
  (SELECT count(*) FROM public.count_locations WHERE code='QA_G16A4_SHELF')+
  (SELECT count(*) FROM public.count_entries WHERE note LIKE 'QA_G16A4%')+
  (SELECT count(*) FROM public.count_audit_log WHERE action='operation.counter.removed'
    AND entity_id='a4600000-0000-4000-8000-000000000001')
 INTO v_total;
 IF v_total<>0 THEN RAISE EXCEPTION 'QA_G16A4_ROLLBACK_RESIDUALS:%',v_total; END IF;
END;
$cleanup_assert$;

SELECT
 (SELECT count(*) FROM public.count_user_accounts WHERE display_name LIKE 'QA_G16A4%') AS qa_accounts,
 (SELECT count(*) FROM public.count_members WHERE username LIKE 'qa_g16a4_%') AS qa_members,
 (SELECT count(*) FROM public.count_sessions WHERE name LIKE 'QA_G16A4%') AS qa_sessions,
 (SELECT count(*) FROM public.count_assignments WHERE session_id='a4600000-0000-4000-8000-000000000001') AS qa_assignments,
 (SELECT count(*) FROM public.count_session_team_members stm
   JOIN public.count_session_teams st ON st.id=stm.session_team_id AND st.project_id=stm.project_id
   WHERE st.session_id='a4600000-0000-4000-8000-000000000001') AS qa_team_snapshots,
 (SELECT count(*) FROM public.count_session_teams WHERE session_id='a4600000-0000-4000-8000-000000000001') AS qa_session_teams,
 (SELECT count(*) FROM public.count_teams WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
   AND description LIKE '[countflow:auto-assignment-history]%') AS qa_synthetic_history_teams,
 (SELECT count(*) FROM public.count_devices WHERE device_id LIKE 'QA_G16A4_DEVICE_%') AS qa_devices,
 (SELECT count(*) FROM public.count_presence WHERE device_id LIKE 'QA_G16A4_DEVICE_%') AS qa_presence,
 (SELECT count(*) FROM public.count_products WHERE sku='QA_G16A4_SKU') AS qa_products,
 (SELECT count(*) FROM public.count_locations WHERE code='QA_G16A4_SHELF') AS qa_locations,
 (SELECT count(*) FROM public.count_entries WHERE note LIKE 'QA_G16A4%') AS qa_entries,
 (SELECT count(*) FROM public.count_audit_log WHERE action='operation.counter.removed'
   AND entity_id='a4600000-0000-4000-8000-000000000001') AS qa_audit;

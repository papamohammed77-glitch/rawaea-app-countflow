-- G16-A Supervisor Golden QA — Staging only.
-- No persistent fixture data: all QA mutations and audit rows are rolled back.
-- Requires the documented QA Auth identities already present in rawaea-staging.
BEGIN;
SET LOCAL TIME ZONE 'UTC';

SELECT set_config('request.jwt.claim.sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',true);
SELECT set_config('request.jwt.claims','{"sub":"19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c","role":"authenticated"}',true);

-- Two isolated Supervisor identities. Neither has an open operation before this fixture.
INSERT INTO public.count_user_accounts(user_id,display_name,default_role_id,status,created_by)
VALUES
 ('8a4ed15b-f947-438e-8679-08a4a9874b96','QA_G16A_SUPERVISOR_A','063c74e2-5ca0-41ff-b617-0ae031bf2083','active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c'),
 ('af42183a-b41a-4024-84bf-01fa6cc921a8','QA_G16A_SUPERVISOR_B','063c74e2-5ca0-41ff-b617-0ae031bf2083','active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c')
ON CONFLICT (user_id) DO NOTHING;

INSERT INTO public.count_members(id,project_id,user_id,display_name,username,role,role_id,status)
VALUES
 ('a1600000-0000-4000-8000-000000000020','5086b36c-ee5d-44ae-83e0-50b76c26029a','8a4ed15b-f947-438e-8679-08a4a9874b96','QA_G16A_SUPERVISOR_A','qa_g16a_supervisor_a','supervisor','063c74e2-5ca0-41ff-b617-0ae031bf2083','active'),
 ('a1600000-0000-4000-8000-000000000021','5086b36c-ee5d-44ae-83e0-50b76c26029a','af42183a-b41a-4024-84bf-01fa6cc921a8','QA_G16A_SUPERVISOR_B','qa_g16a_supervisor_b','supervisor','063c74e2-5ca0-41ff-b617-0ae031bf2083','active');

-- Platform Counter already belongs to another project, but not to the target project.
INSERT INTO public.count_user_accounts(user_id,display_name,default_role_id,status,created_by)
VALUES ('55dc779c-2e70-4359-8212-49c7f6e5f3e3','QA_G16A_PLATFORM_COUNTER',
 '8bce631e-2822-4041-acea-5745526c853f','active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c')
ON CONFLICT (user_id) DO NOTHING;
INSERT INTO public.count_members(id,project_id,user_id,display_name,username,role,role_id,status)
VALUES ('a1600000-0000-4000-8000-000000000040','46a64b12-a436-47da-bf8c-0a8de27fbd2b',
 '55dc779c-2e70-4359-8212-49c7f6e5f3e3','QA_G16A_CROSS_PROJECT_COUNTER','qa_g16a_cross_project_55dc',
 'counter','8bce631e-2822-4041-acea-5745526c853f','active');

-- Active target-project Counter membership for the direct-upsert path.
INSERT INTO public.count_members(id,project_id,user_id,display_name,username,role,role_id,status)
VALUES ('a1600000-0000-4000-8000-000000000030','5086b36c-ee5d-44ae-83e0-50b76c26029a',
 '4857b07c-4a54-4718-b8a2-daa5991a2acb','QA_G16A_DIRECT_COUNTER','qa_g16a_direct_4857',
 'counter','8bce631e-2822-4041-acea-5745526c853f','active');

INSERT INTO public.count_sessions(id,project_id,name,status,created_by,branch_location_id,site_location_id,operation_code,operation_type,supervisor_member_id)
VALUES
 ('a1600000-0000-4000-8000-000000000001','5086b36c-ee5d-44ae-83e0-50b76c26029a','QA_G16A_TODAY_NULL_SUPERVISOR','planned','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','QA_G16A_NULL','full_inventory',NULL),
 ('a1600000-0000-4000-8000-000000000002','5086b36c-ee5d-44ae-83e0-50b76c26029a','QA_G16A_TEAM_A','planned','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','QA_G16A_A','full_inventory','a1600000-0000-4000-8000-000000000020'),
 ('a1600000-0000-4000-8000-000000000003','5086b36c-ee5d-44ae-83e0-50b76c26029a','QA_G16A_TEAM_B','planned','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','QA_G16A_B','full_inventory','a1600000-0000-4000-8000-000000000021');

INSERT INTO public.count_devices(id,project_id,member_id,device_id,device_label,platform,app_version,status)
VALUES ('a1600000-0000-4000-8000-000000000010','5086b36c-ee5d-44ae-83e0-50b76c26029a',
 'a1600000-0000-4000-8000-000000000030','QA_G16A_DEVICE_4857','QA_G16A device','web','G16-A','pending');
INSERT INTO public.count_presence(project_id,session_id,member_id,device_id,presence_state,last_seen_at,pending_queue_count,queue_reported_at,acknowledged_lifecycle_version)
VALUES ('5086b36c-ee5d-44ae-83e0-50b76c26029a','a1600000-0000-4000-8000-000000000002',
 'a1600000-0000-4000-8000-000000000030','QA_G16A_DEVICE_4857','online',now(),3,now(),0);
INSERT INTO public.count_pending_intakes(
 id,project_id,session_id,member_id,device_id,client_event_id,scan_kind,scan_code,
 site_location_id,shelf_location_id,counted_at,quantity,unit,note
) VALUES (
 'a1600000-0000-4000-8000-000000000060','5086b36c-ee5d-44ae-83e0-50b76c26029a',
 'a1600000-0000-4000-8000-000000000002','a1600000-0000-4000-8000-000000000030',
 'QA_G16A_DEVICE_4857','a1600000-0000-4000-8000-000000000061','product',
 'QA_G16A_LEGACY_PENDING_ITEM','65457b2a-a5d5-4c41-90fa-358c21aaf2c1',
 '65457b2a-a5d5-4c41-90fa-358c21aaf2c1',now(),2,'piece','QA_G16A D4 privacy fixture'
);

-- D3, Today read visibility and server analytics, as Supervisor A.
SELECT set_config('request.jwt.claim.sub','8a4ed15b-f947-438e-8679-08a4a9874b96',true);
SELECT set_config('request.jwt.claims','{"sub":"8a4ed15b-f947-438e-8679-08a4a9874b96","role":"authenticated"}',true);
SET LOCAL ROLE authenticated;

DO $d3$
DECLARE v_visible integer; v_heatmap jsonb; v_kpi jsonb;
BEGIN
 IF counting_private.is_assigned_session_supervisor('a1600000-0000-4000-8000-000000000001') THEN
  RAISE EXCEPTION 'G16A_D3_STRICT_WRITE_HELPER_WRONGLY_ACCEPTED_NULL_SUPERVISOR';
 END IF;
 IF NOT counting_private.can_read_supervisor_session('a1600000-0000-4000-8000-000000000001') THEN
  RAISE EXCEPTION 'G16A_D3_READ_HELPER_DENIED_NULL_SUPERVISOR';
 END IF;
 IF counting_private.can_read_supervisor_session('a1600000-0000-4000-8000-000000000003') THEN
  RAISE EXCEPTION 'G16A_D3_SUPERVISOR_CAN_READ_ANOTHER_SUPERVISOR_SESSION';
 END IF;
 SELECT count(*) INTO v_visible FROM public.count_sessions WHERE id='a1600000-0000-4000-8000-000000000001';
 IF v_visible<>1 THEN RAISE EXCEPTION 'G16A_D3_SESSION_RLS_NOT_VISIBLE:%',v_visible; END IF;
 SELECT count(*) INTO v_visible FROM public.count_projects WHERE id='5086b36c-ee5d-44ae-83e0-50b76c26029a';
 IF v_visible<>1 THEN RAISE EXCEPTION 'G16A_D3_PROJECT_RLS_NOT_VISIBLE:%',v_visible; END IF;
 v_heatmap:=public.count_session_heatmap('a1600000-0000-4000-8000-000000000001');
 v_kpi:=public.count_session_kpis('a1600000-0000-4000-8000-000000000001');
 IF v_heatmap->>'session_id' IS DISTINCT FROM 'a1600000-0000-4000-8000-000000000001'
  OR v_kpi->>'session_id' IS DISTINCT FROM 'a1600000-0000-4000-8000-000000000001' THEN
  RAISE EXCEPTION 'G16A_D3_ANALYTICS_DID_NOT_RETURN_SELECTED_SESSION';
 END IF;
END;
$d3$;

-- D2 candidate is a platform account whose pre-existing membership belongs to another project.
-- D5 direct upsert retains the existing target-project membership path.
-- D1 approves a pending device and waives a reported non-empty queue.
-- D2/D5 atomic RPC creates target-project membership before assigning.
DO $d1d2d5$
DECLARE v_candidate boolean; v_added jsonb; v_member_id uuid; v_device jsonb; v_status text; v_resolution text;
BEGIN
 SELECT EXISTS(
  SELECT 1 FROM public.count_mission_team_candidates('a1600000-0000-4000-8000-000000000002')
  WHERE user_id='55dc779c-2e70-4359-8212-49c7f6e5f3e3'
 ) INTO v_candidate;
 IF NOT v_candidate THEN RAISE EXCEPTION 'G16A_D2_CROSS_PROJECT_PLATFORM_COUNTER_NOT_CANDIDATE'; END IF;

 INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status)
 VALUES ('5086b36c-ee5d-44ae-83e0-50b76c26029a','a1600000-0000-4000-8000-000000000002',
 'a1600000-0000-4000-8000-000000000030','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','assigned')
 ON CONFLICT(session_id,member_id,location_id) DO UPDATE SET status='assigned';

 v_device:=public.count_supervisor_set_device_status(
  'a1600000-0000-4000-8000-000000000002','a1600000-0000-4000-8000-000000000010','active');
 IF v_device->>'status' IS DISTINCT FROM 'active' THEN RAISE EXCEPTION 'G16A_D1_DEVICE_APPROVAL_FAILED:%',v_device; END IF;

 v_device:=public.count_waive_device_queue(
  'a1600000-0000-4000-8000-000000000002','a1600000-0000-4000-8000-000000000030',
  'QA_G16A_DEVICE_4857','QA_G16A approved queue waiver reason');
 IF v_device->>'resolution' IS DISTINCT FROM 'waived' THEN RAISE EXCEPTION 'G16A_D1_DEVICE_WAIVER_FAILED:%',v_device; END IF;

 SELECT status INTO v_status FROM public.count_devices WHERE id='a1600000-0000-4000-8000-000000000010';
 SELECT queue_resolution INTO v_resolution FROM public.count_presence
 WHERE session_id='a1600000-0000-4000-8000-000000000002'
  AND member_id='a1600000-0000-4000-8000-000000000030' AND device_id='QA_G16A_DEVICE_4857';
 IF v_status IS DISTINCT FROM 'active' OR v_resolution IS DISTINCT FROM 'waived' THEN
  RAISE EXCEPTION 'G16A_D1_DEVICE_POSTCONDITIONS_FAILED';
 END IF;

 v_added:=public.count_mission_team_add('a1600000-0000-4000-8000-000000000002','55dc779c-2e70-4359-8212-49c7f6e5f3e3');
 IF v_added->>'membership_created' IS DISTINCT FROM 'true' THEN
  RAISE EXCEPTION 'G16A_D2_MEMBERSHIP_NOT_CREATED_ATOMICALLY:%',v_added;
 END IF;
 SELECT id INTO v_member_id FROM public.count_members
 WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
  AND user_id='55dc779c-2e70-4359-8212-49c7f6e5f3e3' AND role='counter' AND status='active';
 IF v_member_id IS NULL THEN RAISE EXCEPTION 'G16A_D2_TARGET_MEMBERSHIP_MISSING'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_assignments WHERE session_id='a1600000-0000-4000-8000-000000000002'
  AND member_id=v_member_id AND status='assigned' AND location_id IS NULL) THEN
  RAISE EXCEPTION 'G16A_D5_ATOMIC_ASSIGNMENT_MISSING';
 END IF;
END;
$d1d2d5$;

-- Confirm database audit writes with the database owner context (not Supervisor's RLS view).
RESET ROLE;
SELECT set_config('request.jwt.claim.sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',true);
SELECT set_config('request.jwt.claims','{"sub":"19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c","role":"authenticated"}',true);
DO $owner_d4$
DECLARE v_pending integer;
BEGIN
 SELECT count(*) INTO v_pending FROM public.count_pending_intakes
 WHERE id='a1600000-0000-4000-8000-000000000060';
 IF v_pending<>1 THEN RAISE EXCEPTION 'G16A_D4_OWNER_CANNOT_READ_PENDING_INTAKE:%',v_pending; END IF;
END;
$owner_d4$;

DO $audit$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM public.count_audit_log
  WHERE action='device.approved' AND entity_id='a1600000-0000-4000-8000-000000000010') THEN
  RAISE EXCEPTION 'G16A_D1_DEVICE_APPROVAL_AUDIT_MISSING';
 END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_audit_log
  WHERE action='device.queue_waived' AND entity_id='a1600000-0000-4000-8000-000000000002'
   AND details->>'reason'='QA_G16A approved queue waiver reason') THEN
  RAISE EXCEPTION 'G16A_D1_DEVICE_QUEUE_WAIVER_AUDIT_MISSING';
 END IF;
END;
$audit$;

-- C2: another Supervisor cannot assign the same user to a second open operation.
SELECT set_config('request.jwt.claim.sub','af42183a-b41a-4024-84bf-01fa6cc921a8',true);
SELECT set_config('request.jwt.claims','{"sub":"af42183a-b41a-4024-84bf-01fa6cc921a8","role":"authenticated"}',true);
SET LOCAL ROLE authenticated;

DO $c2$
DECLARE v_direct_rejected boolean:=false; v_rpc_rejected boolean:=false; v_message text;
BEGIN
 BEGIN
  INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status)
  VALUES('5086b36c-ee5d-44ae-83e0-50b76c26029a','a1600000-0000-4000-8000-000000000003',
  'a1600000-0000-4000-8000-000000000030','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','assigned');
  RAISE EXCEPTION 'G16A_C2_DIRECT_PATH_DID_NOT_REJECT';
 EXCEPTION WHEN SQLSTATE '23505' OR SQLSTATE '23514' THEN v_direct_rejected:=true;
 END;
 IF NOT v_direct_rejected THEN RAISE EXCEPTION 'G16A_C2_DIRECT_REJECTION_NOT_PROVEN'; END IF;

 BEGIN
  PERFORM public.count_mission_team_add('a1600000-0000-4000-8000-000000000003','55dc779c-2e70-4359-8212-49c7f6e5f3e3');
  RAISE EXCEPTION 'G16A_C2_RPC_PATH_DID_NOT_REJECT';
 EXCEPTION WHEN OTHERS THEN
  GET STACKED DIAGNOSTICS v_message=MESSAGE_TEXT;
  IF v_message='G16A_C2_RPC_PATH_DID_NOT_REJECT' THEN RAISE; END IF;
  IF position('SESSION_MEMBER_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION' IN v_message)=0 THEN RAISE; END IF;
  v_rpc_rejected:=true;
 END;
 IF NOT v_rpc_rejected THEN RAISE EXCEPTION 'G16A_C2_RPC_REJECTION_NOT_PROVEN'; END IF;
END;
$c2$;

-- D4: no Supervisor select branch remains; Owner read access remains.
DO $d4$
DECLARE v_pending integer;
BEGIN
 SELECT count(*) INTO v_pending FROM public.count_pending_intakes
 WHERE id='a1600000-0000-4000-8000-000000000060';
 IF v_pending<>0 THEN RAISE EXCEPTION 'G16A_D4_SUPERVISOR_CAN_READ_PENDING_INTAKE:%',v_pending; END IF;
 IF EXISTS(SELECT 1 FROM pg_policies WHERE schemaname='public'
  AND tablename IN ('count_pending_intakes','count_pending_intake_resolutions')
  AND cmd='SELECT' AND qual LIKE '%is_assigned_session_supervisor%') THEN
  RAISE EXCEPTION 'G16A_D4_SUPERVISOR_PENDING_POLICY_REMAINS';
 END IF;
 IF NOT EXISTS(SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='count_pending_intakes'
  AND cmd='SELECT' AND qual LIKE '%is_platform_owner%') THEN
  RAISE EXCEPTION 'G16A_D4_OWNER_POLICY_MISSING';
 END IF;
END;
$d4$;

ROLLBACK;

-- Every count must be 0 after rollback.
SELECT
 (SELECT count(*) FROM public.count_sessions WHERE name LIKE 'QA_G16A%') AS qa_sessions,
 (SELECT count(*) FROM public.count_user_accounts WHERE display_name LIKE 'QA_G16A%') AS qa_accounts,
 (SELECT count(*) FROM public.count_members WHERE username LIKE 'qa_g16a_%') AS qa_members,
 (SELECT count(*) FROM public.count_devices WHERE device_id LIKE 'QA_G16A%') AS qa_devices,
 (SELECT count(*) FROM public.count_presence WHERE device_id LIKE 'QA_G16A%') AS qa_presence,
 (SELECT count(*) FROM public.count_assignments a JOIN public.count_sessions s ON s.id=a.session_id WHERE s.name LIKE 'QA_G16A%') AS qa_assignments,
 (SELECT count(*) FROM public.count_audit_log WHERE details::text LIKE '%QA_G16A%' OR entity_id IN
  (SELECT id FROM public.count_sessions WHERE name LIKE 'QA_G16A%')) AS qa_audit;

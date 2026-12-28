-- G16-A-FIX-2-RESUME: D-RLS live Staging policy proof.
-- QA_G16A2_R2_* rows are created in one transaction and fully rolled back.
BEGIN;
SET LOCAL TIME ZONE 'UTC';
SELECT set_config('request.jwt.claim.sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',true);
SELECT set_config('request.jwt.claims','{"sub":"19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c","role":"authenticated"}',true);
DO $policy_proof$
DECLARE v_qual text;
BEGIN
 SELECT qual INTO v_qual FROM pg_policies
 WHERE schemaname='public' AND tablename='count_recount_tasks'
  AND policyname='count_recount_tasks_read';
 IF v_qual IS NULL OR position('is_supervisor_session_in_scope' IN v_qual)=0
    OR position('is_supervisor' IN v_qual)=0 THEN
  RAISE EXCEPTION 'QA_G16A2_R2_RECOUNT_TASK_POLICY_OPEN_SCOPE_MISSING:%',v_qual;
 END IF;
 SELECT qual INTO v_qual FROM pg_policies
 WHERE schemaname='storage' AND tablename='objects'
  AND policyname='count_evidence_read';
 IF v_qual IS NULL OR position('can_read_supervisor_session' IN v_qual)=0 THEN
  RAISE EXCEPTION 'QA_G16A2_R2_EVIDENCE_STORAGE_D3_SCOPE_MISSING:%',v_qual;
 END IF;
 SELECT qual INTO v_qual FROM pg_policies
 WHERE schemaname='storage' AND tablename='objects'
  AND policyname='shelf_images_counter_read';
 IF v_qual IS NULL OR position('can_read_supervisor_session' IN v_qual)=0 THEN
  RAISE EXCEPTION 'QA_G16A2_R2_SHELF_STORAGE_D3_SCOPE_MISSING:%',v_qual;
 END IF;
 SELECT qual INTO v_qual FROM pg_policies
 WHERE schemaname='storage' AND tablename='objects'
  AND policyname='count_image_read';
 IF v_qual IS NULL OR position('can_read_supervisor_session' IN v_qual)=0
    OR position('is_supervisor_session_in_scope' IN v_qual)=0 THEN
  RAISE EXCEPTION 'QA_G16A2_R2_PRODUCT_IMAGE_OPEN_SCOPE_MISSING:%',v_qual;
 END IF;
 SELECT qual INTO v_qual FROM pg_policies
  WHERE schemaname='public' AND tablename='count_import_batches'
   AND policyname='count_import_read';
 IF v_qual IS NULL OR position('is_supervisor_session_in_scope' IN v_qual)=0 THEN
  RAISE EXCEPTION 'QA_G16A2_R2_IMPORT_READ_POLICY_OPEN_SCOPE_MISSING:%',v_qual;
 END IF;
 SELECT qual INTO v_qual FROM pg_policies
  WHERE schemaname='public' AND tablename='count_pending_intakes'
   AND policyname='count_pending_intakes_read';
 IF v_qual IS NULL OR position('is_supervisor_session_in_scope' IN v_qual)=0 THEN
  RAISE EXCEPTION 'QA_G16A2_R2_PENDING_INTAKE_READ_POLICY_OPEN_SCOPE_MISSING:%',v_qual;
 END IF;
 SELECT qual INTO v_qual FROM pg_policies
  WHERE schemaname='public' AND tablename='count_reconciliation_lines'
   AND policyname='count_recon_lines_read';
 IF v_qual IS NULL OR position('is_supervisor_session_in_scope' IN v_qual)=0 THEN
  RAISE EXCEPTION 'QA_G16A2_R2_RECON_LINES_READ_POLICY_OPEN_SCOPE_MISSING:%',v_qual;
 END IF;
 SELECT qual INTO v_qual FROM pg_policies
  WHERE schemaname='public' AND tablename='count_reconciliation_runs'
   AND policyname='count_recon_runs_read';
 IF v_qual IS NULL OR position('is_supervisor_session_in_scope' IN v_qual)=0 THEN
  RAISE EXCEPTION 'QA_G16A2_R2_RECON_RUNS_READ_POLICY_OPEN_SCOPE_MISSING:%',v_qual;
 END IF;
 SELECT qual INTO v_qual FROM pg_policies
  WHERE schemaname='public' AND tablename='count_session_teams'
   AND policyname='count_session_teams_read';
 IF v_qual IS NULL OR position('is_supervisor_session_in_scope' IN v_qual)=0 THEN
  RAISE EXCEPTION 'QA_G16A2_R2_SESSION_TEAMS_READ_POLICY_OPEN_SCOPE_MISSING:%',v_qual;
 END IF;
END;
$policy_proof$;
INSERT INTO public.count_user_accounts(user_id,display_name,default_role_id,status,created_by)
VALUES ('af42183a-b41a-4024-84bf-01fa6cc921a8','QA_G16A2_R2_SUPERVISOR','063c74e2-5ca0-41ff-b617-0ae031bf2083','active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c')
ON CONFLICT(user_id) DO UPDATE SET display_name=EXCLUDED.display_name,default_role_id=EXCLUDED.default_role_id,status='active';
INSERT INTO public.count_user_accounts(user_id,display_name,default_role_id,status,created_by)
VALUES ('8a4ed15b-f947-438e-8679-08a4a9874b96','QA_G16A2_R2_FOREIGN_SUPERVISOR','063c74e2-5ca0-41ff-b617-0ae031bf2083','active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c')
ON CONFLICT(user_id) DO UPDATE SET display_name=EXCLUDED.display_name,default_role_id=EXCLUDED.default_role_id,status='active';
INSERT INTO public.count_members(id,project_id,user_id,display_name,username,role,role_id,status)
VALUES
('c2600000-0000-4000-8000-000000000020','5086b36c-ee5d-44ae-83e0-50b76c26029a','af42183a-b41a-4024-84bf-01fa6cc921a8','QA_G16A2_R2_SUPERVISOR','qa_g16a2_r2_supervisor','supervisor','063c74e2-5ca0-41ff-b617-0ae031bf2083','active'),
('c2600000-0000-4000-8000-000000000021','5086b36c-ee5d-44ae-83e0-50b76c26029a','8a4ed15b-f947-438e-8679-08a4a9874b96','QA_G16A2_R2_FOREIGN_SUPERVISOR','qa_g16a2_r2_foreign_supervisor','supervisor','063c74e2-5ca0-41ff-b617-0ae031bf2083','active');
INSERT INTO public.count_sessions(id,project_id,name,status,created_by,branch_location_id,site_location_id,operation_code,operation_type,supervisor_member_id,planned_start_at,schedule_timezone)
VALUES
('c2600000-0000-4000-8000-000000000041','5086b36c-ee5d-44ae-83e0-50b76c26029a','QA_G16A2_R2_OPEN_SESSION','planned','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','QA_G16A2_R2_OPEN','full_inventory','c2600000-0000-4000-8000-000000000020',now(),'Africa/Cairo'),
('c2600000-0000-4000-8000-000000000042','5086b36c-ee5d-44ae-83e0-50b76c26029a','QA_G16A2_R2_COMPLETED_SESSION','planned','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','QA_G16A2_R2_COMPLETED','full_inventory',NULL,now(),'Africa/Cairo'),
('c2600000-0000-4000-8000-000000000043','46a64b12-a436-47da-bf8c-0a8de27fbd2b','QA_G16A2_R2_OTHER_PROJECT_SESSION','planned','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',NULL,NULL,'QA_G16A2_R2_OTHER','full_inventory',NULL,now(),'Africa/Cairo'),
('c2600000-0000-4000-8000-000000000044','5086b36c-ee5d-44ae-83e0-50b76c26029a','QA_G16A2_R2_OTHER_SUPERVISOR_SESSION','planned','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','QA_G16A2_R2_FOREIGN','full_inventory','c2600000-0000-4000-8000-000000000021',now(),'Africa/Cairo'),
('c2600000-0000-4000-8000-000000000045','5086b36c-ee5d-44ae-83e0-50b76c26029a','QA_G16A2_R2_UNASSIGNED_SESSION','planned','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','QA_G16A2_R2_NULL','full_inventory',NULL,now(),'Africa/Cairo');
SET LOCAL session_replication_role='replica';
UPDATE public.count_sessions
 SET status='completed',closed_at=now(),supervisor_member_id='c2600000-0000-4000-8000-000000000020'
 WHERE id='c2600000-0000-4000-8000-000000000042';
INSERT INTO public.count_members(id,project_id,user_id,display_name,username,role,role_id,status)
VALUES
 ('c2600000-0000-4000-8000-000000000031','5086b36c-ee5d-44ae-83e0-50b76c26029a',
  '4857b07c-4a54-4718-b8a2-daa5991a2acb','QA_G16A2_R2_OPEN_COUNTER','qa_g16a2_r2_open_counter',
  'counter','8bce631e-2822-4041-acea-5745526c853f','active'),
 ('c2600000-0000-4000-8000-000000000032','5086b36c-ee5d-44ae-83e0-50b76c26029a',
  'caeae506-5d44-4d32-9eb6-b4e32a58b351','QA_G16A2_R2_CLOSED_COUNTER','qa_g16a2_r2_closed_counter',
  'counter','8bce631e-2822-4041-acea-5745526c853f','active');
INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status)
VALUES
 ('5086b36c-ee5d-44ae-83e0-50b76c26029a','c2600000-0000-4000-8000-000000000041','c2600000-0000-4000-8000-000000000031',NULL,'assigned'),
 ('5086b36c-ee5d-44ae-83e0-50b76c26029a','c2600000-0000-4000-8000-000000000042','c2600000-0000-4000-8000-000000000032',NULL,'assigned');
SET LOCAL session_replication_role='origin';
SELECT set_config('request.jwt.claim.sub','af42183a-b41a-4024-84bf-01fa6cc921a8',true);
SELECT set_config('request.jwt.claims','{"sub":"af42183a-b41a-4024-84bf-01fa6cc921a8","role":"authenticated"}',true);
SET LOCAL ROLE authenticated;
DO $supervisor_proof$
DECLARE v_rows integer; v_denied boolean;
BEGIN
 IF NOT counting_private.is_open_count_session('c2600000-0000-4000-8000-000000000041') THEN RAISE EXCEPTION 'QA_G16A2_R2_OPEN_STATUS_HELPER_FAILED'; END IF;
 IF NOT counting_private.can_read_supervisor_session('c2600000-0000-4000-8000-000000000041') THEN RAISE EXCEPTION 'QA_G16A2_R2_SUPERVISOR_OPEN_HELPER_DENIED'; END IF;
 IF counting_private.can_read_supervisor_session('c2600000-0000-4000-8000-000000000042') THEN RAISE EXCEPTION 'QA_G16A2_R2_SUPERVISOR_COMPLETED_HELPER_ALLOWED'; END IF;
 IF counting_private.can_read_supervisor_session('c2600000-0000-4000-8000-000000000043') THEN RAISE EXCEPTION 'QA_G16A2_R2_SUPERVISOR_OTHER_PROJECT_HELPER_ALLOWED'; END IF;
 IF counting_private.can_read_supervisor_session('c2600000-0000-4000-8000-000000000044') THEN RAISE EXCEPTION 'QA_G16A2_R2_SUPERVISOR_OTHER_SUPERVISOR_SESSION_LEAKED'; END IF;
 IF NOT counting_private.can_read_supervisor_session('c2600000-0000-4000-8000-000000000045') THEN RAISE EXCEPTION 'QA_G16A2_R2_SUPERVISOR_UNASSIGNED_SESSION_DENIED'; END IF;
 IF counting_private.can_read_count_session('c2600000-0000-4000-8000-000000000042') THEN RAISE EXCEPTION 'QA_G16A2_R2_COUNT_SESSION_COMPLETED_BYPASS'; END IF;
 IF counting_private.can_read_count_session('c2600000-0000-4000-8000-000000000043') THEN RAISE EXCEPTION 'QA_G16A2_R2_COUNT_SESSION_CROSS_PROJECT_BYPASS'; END IF;
 IF counting_private.can_read_count_session('c2600000-0000-4000-8000-000000000044') THEN RAISE EXCEPTION 'QA_G16A2_R2_COUNT_SESSION_OTHER_SUPERVISOR_LEAKED'; END IF;
 IF NOT counting_private.can_read_count_session('c2600000-0000-4000-8000-000000000045') THEN RAISE EXCEPTION 'QA_G16A2_R2_COUNT_SESSION_UNASSIGNED_DENIED'; END IF;
  IF NOT counting_private.supervisor_can_read_member('5086b36c-ee5d-44ae-83e0-50b76c26029a','c2600000-0000-4000-8000-000000000031') THEN
   RAISE EXCEPTION 'QA_G16A2_R2_OPEN_SESSION_COUNTER_MEMBER_HIDDEN';
  END IF;
  IF counting_private.supervisor_can_read_member('5086b36c-ee5d-44ae-83e0-50b76c26029a','c2600000-0000-4000-8000-000000000032') THEN
   RAISE EXCEPTION 'QA_G16A2_R2_CLOSED_SESSION_COUNTER_MEMBER_LEAKED';
  END IF;
  SELECT count(*) INTO v_rows FROM public.count_members WHERE id='c2600000-0000-4000-8000-000000000031';
  IF v_rows<>1 THEN RAISE EXCEPTION 'QA_G16A2_R2_OPEN_SESSION_MEMBER_RLS_DENIED:%',v_rows; END IF;
  SELECT count(*) INTO v_rows FROM public.count_members WHERE id='c2600000-0000-4000-8000-000000000032';
  IF v_rows<>0 THEN RAISE EXCEPTION 'QA_G16A2_R2_CLOSED_SESSION_MEMBER_RLS_LEAKED:%',v_rows; END IF;

 IF counting_private.can_access_countflow_topic('countflow:session:c2600000-0000-4000-8000-000000000042') THEN RAISE EXCEPTION 'QA_G16A2_R2_CLOSED_REALTIME_TOPIC_ALLOWED'; END IF;
 IF NOT counting_private.can_access_countflow_topic('countflow:session:c2600000-0000-4000-8000-000000000041') THEN RAISE EXCEPTION 'QA_G16A2_R2_OPEN_REALTIME_TOPIC_DENIED'; END IF;
 IF counting_private.can_access_countflow_topic('countflow:project:5086b36c-ee5d-44ae-83e0-50b76c26029a') THEN RAISE EXCEPTION 'QA_G16A2_R2_SUPERVISOR_PROJECT_TOPIC_ALLOWED'; END IF;
 IF counting_private.can_access_countflow_topic('countflow:session:c2600000-0000-4000-8000-000000000044') THEN RAISE EXCEPTION 'QA_G16A2_R2_OTHER_SUPERVISOR_TOPIC_LEAKED'; END IF;
 IF NOT counting_private.can_access_countflow_topic('countflow:session:c2600000-0000-4000-8000-000000000045') THEN RAISE EXCEPTION 'QA_G16A2_R2_UNASSIGNED_TOPIC_DENIED'; END IF;
 SELECT count(*) INTO v_rows FROM public.count_sessions WHERE id='c2600000-0000-4000-8000-000000000041';
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_G16A2_R2_OPEN_SESSION_RLS_DENIED:%',v_rows; END IF;
 SELECT count(*) INTO v_rows FROM public.count_sessions WHERE id IN ('c2600000-0000-4000-8000-000000000042','c2600000-0000-4000-8000-000000000043','c2600000-0000-4000-8000-000000000044');
 IF v_rows<>0 THEN RAISE EXCEPTION 'QA_G16A2_R2_CLOSED_FOREIGN_OR_CROSS_PROJECT_RLS_ROWS:%',v_rows; END IF;
 SELECT count(*) INTO v_rows FROM public.count_sessions WHERE id IN ('c2600000-0000-4000-8000-000000000041','c2600000-0000-4000-8000-000000000045');
 IF v_rows<>2 THEN RAISE EXCEPTION 'QA_G16A2_R2_OWN_AND_UNASSIGNED_OPEN_RLS_ROWS:%',v_rows; END IF;
 v_denied:=false;
 BEGIN PERFORM public.count_session_kpis('c2600000-0000-4000-8000-000000000042');
 EXCEPTION WHEN OTHERS THEN IF position('SESSION_NOT_FOUND_OR_FORBIDDEN' IN SQLERRM)=0 THEN RAISE; END IF; v_denied:=true; END;
 IF NOT v_denied THEN RAISE EXCEPTION 'QA_G16A2_R2_CLOSED_KPI_RPC_ALLOWED'; END IF;
 v_denied:=false;
 BEGIN PERFORM public.count_session_heatmap('c2600000-0000-4000-8000-000000000042');
 EXCEPTION WHEN OTHERS THEN IF position('SESSION_NOT_FOUND_OR_FORBIDDEN' IN SQLERRM)=0 THEN RAISE; END IF; v_denied:=true; END;
 IF NOT v_denied THEN RAISE EXCEPTION 'QA_G16A2_R2_CLOSED_HEATMAP_RPC_ALLOWED'; END IF;
 v_denied:=false;
 BEGIN PERFORM * FROM public.count_operation_member_kpis('c2600000-0000-4000-8000-000000000042');
 EXCEPTION WHEN OTHERS THEN IF position('SESSION_NOT_FOUND_OR_FORBIDDEN' IN SQLERRM)=0 THEN RAISE; END IF; v_denied:=true; END;
 IF NOT v_denied THEN RAISE EXCEPTION 'QA_G16A2_R2_CLOSED_MEMBER_KPI_RPC_ALLOWED'; END IF;

  PERFORM * FROM public.count_operation_live_variance('c2600000-0000-4000-8000-000000000041',NULL,NULL,'all',NULL,100,0);
  v_denied:=false;
  BEGIN
   PERFORM * FROM public.count_operation_live_variance('c2600000-0000-4000-8000-000000000042',NULL,NULL,'all',NULL,100,0);
  EXCEPTION WHEN OTHERS THEN
   IF position('SESSION_NOT_FOUND_OR_NOT_VISIBLE' IN SQLERRM)=0 THEN RAISE; END IF;
   v_denied:=true;
  END;
  IF NOT v_denied THEN RAISE EXCEPTION 'QA_G16A2_R2_CLOSED_LIVE_VARIANCE_RPC_ALLOWED'; END IF;
END;
$supervisor_proof$;
RESET ROLE;
SELECT set_config('request.jwt.claim.sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',true);
SELECT set_config('request.jwt.claims','{"sub":"19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c","role":"authenticated"}',true);
SET LOCAL ROLE authenticated;
DO $owner_proof$
DECLARE v_rows integer; v_kpi jsonb;
BEGIN
 IF NOT counting_private.is_platform_owner()
    OR NOT counting_private.can_read_supervisor_session('c2600000-0000-4000-8000-000000000042')
    OR NOT counting_private.can_read_count_session('c2600000-0000-4000-8000-000000000042') THEN RAISE EXCEPTION 'QA_G16A2_R2_OWNER_CLOSED_HELPER_DENIED'; END IF;
 SELECT count(*) INTO v_rows FROM public.count_members WHERE id='c2600000-0000-4000-8000-000000000032';
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_G16A2_R2_OWNER_CLOSED_SESSION_MEMBER_HIDDEN:%',v_rows; END IF;
 SELECT count(*) INTO v_rows FROM public.count_sessions WHERE id='c2600000-0000-4000-8000-000000000042';
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_G16A2_R2_OWNER_CLOSED_RLS_DENIED:%',v_rows; END IF;
 v_kpi:=public.count_session_kpis('c2600000-0000-4000-8000-000000000042');
 IF v_kpi->>'session_id' IS DISTINCT FROM 'c2600000-0000-4000-8000-000000000042' THEN RAISE EXCEPTION 'QA_G16A2_R2_OWNER_CLOSED_KPI_DENIED:%',v_kpi; END IF;
END;
$owner_proof$;
RESET ROLE;
ROLLBACK;
SELECT
 (SELECT count(*) FROM public.count_sessions WHERE id::text LIKE 'c2600000-%') AS qa_sessions,
 (SELECT count(*) FROM public.count_members WHERE id::text LIKE 'c2600000-%') AS qa_members,
 (SELECT count(*) FROM public.count_assignments a JOIN public.count_sessions s ON s.id=a.session_id WHERE s.id::text LIKE 'c2600000-%') AS qa_assignments,
 (SELECT count(*) FROM public.count_user_accounts WHERE user_id='af42183a-b41a-4024-84bf-01fa6cc921a8' AND display_name='QA_G16A2_R2_SUPERVISOR') AS qa_accounts;

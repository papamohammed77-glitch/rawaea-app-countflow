-- G16A4-HOTFIX-2 Golden QA — name/username/email search + real add/remove lifecycle.
-- rawaea-staging only. Existing assigned Supervisor/session and existing eligible Counter.
-- All assignment, Snapshot and audit writes are inside BEGIN/ROLLBACK; no QA fixture entities are created.

BEGIN;
SET LOCAL TIME ZONE 'UTC';

SELECT set_config('request.jwt.claim.sub','f99e12a4-c059-47d4-9174-f523042e3799',true);
SELECT set_config('request.jwt.claims','{"sub":"f99e12a4-c059-47d4-9174-f523042e3799","role":"authenticated"}',true);

-- Capture search terms privately in transaction-local settings. No email/username is selected into
-- returned output, and the search RPC itself returns only user_id + display_name.
DO $qa_g16a4h2_prepare$
DECLARE
 v_user_id uuid := '4857b07c-4a54-4718-b8a2-daa5991a2acb';
 v_name text;
 v_email text;
 v_username text;
BEGIN
 SELECT display_name INTO v_name FROM public.count_user_accounts WHERE user_id=v_user_id;
 SELECT email INTO v_email FROM auth.users WHERE id=v_user_id;
 SELECT username INTO v_username FROM public.count_members
 WHERE user_id=v_user_id AND project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a' LIMIT 1;
 IF v_name IS NULL OR v_email IS NULL OR v_username IS NULL THEN
  RAISE EXCEPTION 'QA_G16A4H2_SEARCH_FIXTURE_INPUT_MISSING';
 END IF;
 PERFORM set_config('qa.g16a4h2.user_id',v_user_id::text,true);
 PERFORM set_config('qa.g16a4h2.name',v_name,true);
 PERFORM set_config('qa.g16a4h2.email',v_email,true);
 PERFORM set_config('qa.g16a4h2.username',v_username,true);
END;
$qa_g16a4h2_prepare$;

SET LOCAL ROLE authenticated;

DO $qa_g16a4h2_search_and_lifecycle$
DECLARE
 v_session_id uuid := '53f08400-4f28-4b46-b767-ebf04eeeb58d';
 v_user_id uuid := current_setting('qa.g16a4h2.user_id')::uuid;
 v_name text := current_setting('qa.g16a4h2.name');
 v_email text := current_setting('qa.g16a4h2.email');
 v_username text := current_setting('qa.g16a4h2.username');
 v_add jsonb;
 v_remove jsonb;
 v_member_id uuid;
 v_assignment_id uuid;
 v_active_roster_count integer;
 v_removed_assignment_count integer;
BEGIN
 IF NOT EXISTS(SELECT 1 FROM public.count_mission_team_candidate_search(v_session_id,v_name) WHERE user_id=v_user_id) THEN
  RAISE EXCEPTION 'QA_G16A4H2_DISPLAY_NAME_SEARCH_FAILED';
 END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_mission_team_candidate_search(v_session_id,v_email) WHERE user_id=v_user_id) THEN
  RAISE EXCEPTION 'QA_G16A4H2_EMAIL_SEARCH_FAILED';
 END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_mission_team_candidate_search(v_session_id,v_username) WHERE user_id=v_user_id) THEN
  RAISE EXCEPTION 'QA_G16A4H2_USERNAME_SEARCH_FAILED';
 END IF;
 IF EXISTS(SELECT 1 FROM public.count_mission_team_candidate_search(v_session_id,'QA_G16A4H2_NO_MATCH_TOKEN')) THEN
  RAISE EXCEPTION 'QA_G16A4H2_NO_MATCH_SEARCH_RETURNED_ROWS';
 END IF;

 v_add:=public.count_mission_team_add(v_session_id,v_user_id);
 v_member_id:=(v_add->>'member_id')::uuid;
 v_assignment_id:=(v_add->>'assignment_id')::uuid;
 IF v_member_id IS DISTINCT FROM '06f74391-d9ee-4e43-88bd-0fb677e2b08f'::uuid
  OR v_assignment_id IS DISTINCT FROM '49223053-4f9f-494f-b256-b6c0bd345fad'::uuid
 THEN
  RAISE EXCEPTION 'QA_G16A4H2_ADD_DID_NOT_REUSE_ELIGIBLE_NULL_SCOPE_ASSIGNMENT:%',v_add;
 END IF;

 SELECT count(*) INTO v_active_roster_count
 FROM public.count_mission_team_active_roster(v_session_id)
 WHERE id=v_member_id;
 IF v_active_roster_count<>1 THEN
  RAISE EXCEPTION 'QA_G16A4H2_ADDED_COUNTER_NOT_IN_ROSTER';
 END IF;

 v_remove:=public.count_mission_team_remove(v_session_id,v_member_id);
 IF v_remove->>'assignment_status' IS DISTINCT FROM 'paused'
  OR v_remove->>'team_snapshots_removed' IS DISTINCT FROM '1'
 THEN
  RAISE EXCEPTION 'QA_G16A4H2_REMOVE_DID_NOT_PRESERVE_REMOVAL_SNAPSHOT:%',v_remove;
 END IF;

 SELECT count(*) INTO v_removed_assignment_count
 FROM public.count_mission_team_removed_assignment_ids(v_session_id)
 WHERE assignment_id=v_assignment_id;
 SELECT count(*) INTO v_active_roster_count
 FROM public.count_mission_team_active_roster(v_session_id)
 WHERE id=v_member_id;
 IF v_removed_assignment_count<>1 OR v_active_roster_count<>0 THEN
  RAISE EXCEPTION 'QA_G16A4H2_REMOVE_ROSTER_OR_HISTORY_FAILED:removed=%,roster=%',
   v_removed_assignment_count,v_active_roster_count;
 END IF;

 -- The same counter remains available after the removal event (NULL-scope historical rule).
 IF NOT EXISTS(
  SELECT 1 FROM public.count_mission_team_candidate_search(v_session_id,v_email)
  WHERE user_id=v_user_id
 ) THEN
  RAISE EXCEPTION 'QA_G16A4H2_REMOVED_COUNTER_NOT_REAVAILABLE';
 END IF;
END;
$qa_g16a4h2_search_and_lifecycle$;

RESET ROLE;

-- Validate the actual persisted-in-transaction rows and audit event before rolling everything back.
DO $qa_g16a4h2_pre_rollback$
DECLARE
 v_assignment_status text;
 v_snapshot_status text;
 v_removed_at timestamptz;
 v_audit_count integer;
BEGIN
 SELECT status INTO v_assignment_status
 FROM public.count_assignments
 WHERE id='49223053-4f9f-494f-b256-b6c0bd345fad';
 SELECT stm.status,stm.removed_at INTO v_snapshot_status,v_removed_at
 FROM public.count_session_team_members stm
 WHERE stm.id='764835bc-8852-461c-bec0-9bb47b247f6d';
 SELECT count(*) INTO v_audit_count
 FROM public.count_audit_log
 WHERE action='operation.counter.removed'
  AND entity_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
  AND details->>'member_id'='06f74391-d9ee-4e43-88bd-0fb677e2b08f';
 IF v_assignment_status IS DISTINCT FROM 'paused'
  OR v_snapshot_status IS DISTINCT FROM 'removed'
  OR v_removed_at IS NULL
  OR v_audit_count<>3
 THEN
  RAISE EXCEPTION 'QA_G16A4H2_SNAPSHOT_OR_AUDIT_FAILED:assignment=%,snapshot=%,removed_at=%,audit=%',
   v_assignment_status,v_snapshot_status,v_removed_at,v_audit_count;
 END IF;
END;
$qa_g16a4h2_pre_rollback$;

ROLLBACK;

-- Post-rollback cleanup proof: historical assignment/Snapshot/Audit are restored to the exact baseline.
DO $qa_g16a4h2_cleanup$
DECLARE
 v_assignment_status text;
 v_snapshot_status text;
 v_removed_at timestamptz;
 v_audit_count integer;
 v_qa_sessions integer;
 v_qa_locations integer;
 v_qa_teams integer;
 v_qa_members integer;
BEGIN
 SELECT status INTO v_assignment_status
 FROM public.count_assignments
 WHERE id='49223053-4f9f-494f-b256-b6c0bd345fad';
 SELECT stm.status,stm.removed_at INTO v_snapshot_status,v_removed_at
 FROM public.count_session_team_members stm
 WHERE stm.id='764835bc-8852-461c-bec0-9bb47b247f6d';
 SELECT count(*) INTO v_audit_count
 FROM public.count_audit_log
 WHERE action='operation.counter.removed'
  AND entity_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
  AND details->>'member_id'='06f74391-d9ee-4e43-88bd-0fb677e2b08f';
 SELECT count(*) INTO v_qa_sessions FROM public.count_sessions WHERE name LIKE 'QA_G16A4H2_%';
 SELECT count(*) INTO v_qa_locations FROM public.count_locations WHERE code LIKE 'QA_G16A4H2_%';
 SELECT count(*) INTO v_qa_teams FROM public.count_teams WHERE code LIKE 'QA_G16A4H2_%';
 SELECT count(*) INTO v_qa_members FROM public.count_members WHERE username LIKE 'QA_G16A4H2_%';

 IF v_assignment_status IS DISTINCT FROM 'paused'
  OR v_snapshot_status IS DISTINCT FROM 'removed'
  OR v_removed_at IS DISTINCT FROM '2026-12-30T16:28:24.12985+00'::timestamptz
  OR v_audit_count<>2
  OR v_qa_sessions<>0 OR v_qa_locations<>0 OR v_qa_teams<>0 OR v_qa_members<>0
 THEN
  RAISE EXCEPTION 'QA_G16A4H2_ROLLBACK_RESIDUALS:assignment=%,snapshot=%,removed_at=%,audit=%,sessions=%,locations=%,teams=%,members=%',
   v_assignment_status,v_snapshot_status,v_removed_at,v_audit_count,
   v_qa_sessions,v_qa_locations,v_qa_teams,v_qa_members;
 END IF;
END;
$qa_g16a4h2_cleanup$;

SELECT
 (SELECT count(*) FROM public.count_sessions WHERE name LIKE 'QA_G16A4H2_%') AS qa_sessions,
 (SELECT count(*) FROM public.count_locations WHERE code LIKE 'QA_G16A4H2_%') AS qa_locations,
 (SELECT count(*) FROM public.count_teams WHERE code LIKE 'QA_G16A4H2_%') AS qa_teams,
 (SELECT count(*) FROM public.count_members WHERE username LIKE 'QA_G16A4H2_%') AS qa_members,
 (SELECT count(*) FROM public.count_assignments
   WHERE id='49223053-4f9f-494f-b256-b6c0bd345fad' AND status IN ('assigned','active')) AS qa_active_assignments;

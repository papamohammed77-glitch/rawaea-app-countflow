-- G16A4-HOTFIX Golden QA — branch-root Team selectors + counter add/remove lifecycle.
-- rawaea-staging only. No schema changes. All writes and audit rows are rolled back.
-- Uses the already-assigned Staging Supervisor and its existing planned session; no new session
-- or auth/member account is created. The live pre-state has the selected Counter paused with
-- a NULL location, making it eligible for atomic reactivation and then removal.

BEGIN;
SET LOCAL TIME ZONE 'UTC';

-- A disposable internal shelf verifies session RLS scope below the existing branch root.
INSERT INTO public.count_locations(id,project_id,parent_id,location_type,code,name)
VALUES(
 'a4600000-0000-4000-8000-000000000202',
 '5086b36c-ee5d-44ae-83e0-50b76c26029a',
 '65457b2a-a5d5-4c41-90fa-358c21aaf2c1',
 'shelf','QA_G16A4H_SHELF','QA_G16A4H shelf'
);

SELECT set_config('request.jwt.claim.sub','f99e12a4-c059-47d4-9174-f523042e3799',true);
SELECT set_config('request.jwt.claims','{"sub":"f99e12a4-c059-47d4-9174-f523042e3799","role":"authenticated"}',true);
SET LOCAL ROLE authenticated;

DO $team_hotfix_lifecycle$
DECLARE
 v_user_id uuid := '4857b07c-4a54-4718-b8a2-daa5991a2acb';
 v_member_id uuid := '06f74391-d9ee-4e43-88bd-0fb677e2b08f';
 v_expected_assignment_id uuid := '49223053-4f9f-494f-b256-b6c0bd345fad';
 v_session_id uuid := '53f08400-4f28-4b46-b767-ebf04eeeb58d';
 v_add jsonb;
 v_remove jsonb;
 v_assignment_id uuid;
 v_assignment_status text;
 v_removed_count integer;
 v_roster_count integer;
 v_location_count integer;
 v_candidate_again boolean;
BEGIN
 IF NOT EXISTS(
  SELECT 1 FROM public.count_sessions s
  WHERE s.id=v_session_id AND s.status='planned'
   AND s.site_location_id IS NULL
   AND s.branch_location_id='65457b2a-a5d5-4c41-90fa-358c21aaf2c1'
   AND s.supervisor_member_id='57168ee9-2af8-4e93-9862-be71aff5923c'
 ) THEN
  RAISE EXCEPTION 'QA_G16A4H_LIVE_BRANCH_ROOT_SESSION_PRECONDITION_CHANGED';
 END IF;
 IF NOT EXISTS(
  SELECT 1 FROM public.count_mission_team_candidates(v_session_id) WHERE user_id=v_user_id
 ) THEN
  RAISE EXCEPTION 'QA_G16A4H_COUNTER_NOT_ELIGIBLE_PRECONDITION_CHANGED';
 END IF;

 v_add:=public.count_mission_team_add(v_session_id,v_user_id);
 v_assignment_id:=(v_add->>'assignment_id')::uuid;
 IF v_add->>'member_id' IS DISTINCT FROM v_member_id::text
  OR v_assignment_id IS DISTINCT FROM v_expected_assignment_id THEN
  RAISE EXCEPTION 'QA_G16A4H_ADD_DID_NOT_REACTIVATE_EXPECTED_ASSIGNMENT:%',v_add;
 END IF;

 SELECT count(*) INTO v_roster_count
 FROM public.count_mission_team_active_roster(v_session_id)
 WHERE id=v_member_id;
 IF v_roster_count<>1 THEN
  RAISE EXCEPTION 'QA_G16A4H_ADDED_COUNTER_NOT_IN_ACTIVE_ROSTER:%',v_add;
 END IF;

 v_remove:=public.count_mission_team_remove(v_session_id,v_member_id);
 SELECT status INTO v_assignment_status FROM public.count_assignments WHERE id=v_assignment_id;
 SELECT count(*) INTO v_removed_count
 FROM public.count_mission_team_removed_assignment_ids(v_session_id)
 WHERE assignment_id=v_assignment_id;
 SELECT count(*) INTO v_roster_count
 FROM public.count_mission_team_active_roster(v_session_id)
 WHERE id=v_member_id;
 SELECT count(*) INTO v_location_count
 FROM public.count_locations
 WHERE id='a4600000-0000-4000-8000-000000000202'
  AND location_type='shelf'
  AND counting_private.session_location_in_scope(v_session_id,id);
 SELECT EXISTS(
  SELECT 1 FROM public.count_mission_team_candidates(v_session_id) WHERE user_id=v_user_id
 ) INTO v_candidate_again;

 IF v_assignment_status IS DISTINCT FROM 'paused'
  OR v_removed_count<>1
  OR v_roster_count<>0
  OR v_location_count<>1
  OR NOT v_candidate_again
  OR v_remove->>'assignment_status' IS DISTINCT FROM 'paused'
  OR v_remove->>'team_snapshots_removed' IS DISTINCT FROM '1'
 THEN
  RAISE EXCEPTION 'QA_G16A4H_POSTCONDITIONS_FAILED: add=%, remove=%, assignment=%, snapshot=%, removed=%, roster=%, location=%, candidate_again=%',
   v_add,v_remove,v_assignment_status,v_snapshot_status,v_removed_count,v_roster_count,v_location_count,v_candidate_again;
 END IF;
END;
$team_hotfix_lifecycle$;

RESET ROLE;

-- Verify underlying snapshot and audit rows as the database owner. The authenticated role
-- already proved the scoped removed-assignment RPC and active-roster visibility above.
DO $team_hotfix_snapshot_owner_check$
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
 JOIN public.count_session_teams st ON st.id=stm.session_team_id AND st.project_id=stm.project_id
 WHERE st.session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
  AND stm.member_id='06f74391-d9ee-4e43-88bd-0fb677e2b08f'
  AND stm.assignment_id='49223053-4f9f-494f-b256-b6c0bd345fad';
 SELECT count(*) INTO v_audit_count
 FROM public.count_audit_log
 WHERE action='operation.counter.removed'
  AND entity_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
  AND details->>'member_id'='06f74391-d9ee-4e43-88bd-0fb677e2b08f';
 IF v_assignment_status IS DISTINCT FROM 'paused'
  OR v_snapshot_status IS DISTINCT FROM 'removed'
  OR v_removed_at IS NULL
  OR v_audit_count<2 THEN
  RAISE EXCEPTION 'QA_G16A4H_DB_SNAPSHOT_OR_AUDIT_FAILED: assignment=%, snapshot=%, removed_at=%, audits=%',
   v_assignment_status,v_snapshot_status,v_removed_at,v_audit_count;
 END IF;
END;
$team_hotfix_snapshot_owner_check$;

ROLLBACK;

-- Cleanup proof after ROLLBACK. The pre-existing assignment and audit are preserved exactly;
-- no new snapshot, active assignment, or QA location remains.
DO $qa_g16a4h_cleanup$
DECLARE
 v_location_count integer;
 v_assignment_state_count integer;
 v_snapshot_count integer;
 v_audit_count integer;
BEGIN
 SELECT count(*) INTO v_location_count
 FROM public.count_locations WHERE id='a4600000-0000-4000-8000-000000000202' OR code='QA_G16A4H_SHELF';
 SELECT count(*) INTO v_assignment_state_count
 FROM public.count_assignments
 WHERE id='49223053-4f9f-494f-b256-b6c0bd345fad' AND status='paused';
 SELECT count(*) INTO v_snapshot_count
 FROM public.count_session_team_members stm
 JOIN public.count_session_teams st ON st.id=stm.session_team_id AND st.project_id=stm.project_id
 WHERE st.session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
  AND stm.member_id='06f74391-d9ee-4e43-88bd-0fb677e2b08f';
 SELECT count(*) INTO v_audit_count
 FROM public.count_audit_log
 WHERE action='operation.counter.removed'
  AND entity_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
  AND details->>'member_id'='06f74391-d9ee-4e43-88bd-0fb677e2b08f';
 IF v_location_count<>0 OR v_assignment_state_count<>1 OR v_snapshot_count<>0 OR v_audit_count<>1 THEN
  RAISE EXCEPTION 'QA_G16A4H_ROLLBACK_PROOF_FAILED: location=%, assignment_paused=%, snapshots=%, baseline_audit=%',
   v_location_count,v_assignment_state_count,v_snapshot_count,v_audit_count;
 END IF;
END;
$qa_g16a4h_cleanup$;

SELECT
 (SELECT count(*) FROM public.count_locations WHERE id='a4600000-0000-4000-8000-000000000202' OR code='QA_G16A4H_SHELF') AS qa_locations,
 (SELECT count(*) FROM public.count_assignments
   WHERE id='49223053-4f9f-494f-b256-b6c0bd345fad' AND status IN ('assigned','active')) AS qa_active_assignments,
 (SELECT count(*) FROM public.count_session_team_members stm
   JOIN public.count_session_teams st ON st.id=stm.session_team_id AND st.project_id=stm.project_id
   WHERE st.session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
    AND stm.member_id='06f74391-d9ee-4e43-88bd-0fb677e2b08f') AS qa_snapshots;

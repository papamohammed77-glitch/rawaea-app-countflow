-- G16A4-HOTFIX Golden QA — branch-root Team selectors + counter add/remove lifecycle.
-- rawaea-staging only. No schema changes. All writes and audit rows are rolled back.
BEGIN;
SET LOCAL TIME ZONE 'UTC';

-- Existing Staging Supervisor whose account is assigned to the target session.
-- Session intentionally uses branch_location_id with site_location_id NULL, as observed live.
INSERT INTO public.count_sessions(
 id,project_id,name,status,created_by,branch_location_id,site_location_id,
 operation_code,operation_type,supervisor_member_id,planned_start_at,schedule_timezone
) VALUES (
 'a4600000-0000-4000-8000-000000000201',
 '5086b36c-ee5d-44ae-83e0-50b76c26029a',
 'QA_G16A4H_TEAM_HOTFIX','planned',
 'f99e12a4-c059-47d4-9174-f523042e3799',
 '65457b2a-a5d5-4c41-90fa-358c21aaf2c1',NULL,
 'QA_G16A4H','full_inventory',
 '57168ee9-2af8-4e93-9862-be71aff5923c',now(),'Africa/Cairo'
);

-- A disposable internal shelf verifies the Supervisor can read descendants of the branch root.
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
 v_user_id uuid;
 v_add jsonb;
 v_remove jsonb;
 v_member_id uuid;
 v_assignment_id uuid;
 v_assignment_status text;
 v_snapshot_status text;
 v_removed_count integer;
 v_roster_count integer;
 v_location_count integer;
 v_candidate_again boolean;
BEGIN
 SELECT c.user_id INTO v_user_id
 FROM public.count_mission_team_candidates('a4600000-0000-4000-8000-000000000201') c
 ORDER BY c.display_name,c.user_id
 LIMIT 1;
 IF v_user_id IS NULL THEN
  RAISE EXCEPTION 'QA_G16A4H_NO_ACTIVE_PLATFORM_COUNTER_CANDIDATE';
 END IF;

 v_add:=public.count_mission_team_add('a4600000-0000-4000-8000-000000000201',v_user_id);
 v_member_id:=(v_add->>'member_id')::uuid;
 v_assignment_id:=(v_add->>'assignment_id')::uuid;
 IF v_member_id IS NULL OR v_assignment_id IS NULL THEN
  RAISE EXCEPTION 'QA_G16A4H_ADD_DID_NOT_RETURN_MEMBER_AND_ASSIGNMENT:%',v_add;
 END IF;

 SELECT count(*) INTO v_roster_count
 FROM public.count_mission_team_active_roster('a4600000-0000-4000-8000-000000000201')
 WHERE id=v_member_id;
 IF v_roster_count<>1 THEN
  RAISE EXCEPTION 'QA_G16A4H_ADDED_COUNTER_NOT_IN_ACTIVE_ROSTER:%',v_add;
 END IF;

 v_remove:=public.count_mission_team_remove(
  'a4600000-0000-4000-8000-000000000201',v_member_id
 );
 SELECT status INTO v_assignment_status FROM public.count_assignments WHERE id=v_assignment_id;
 SELECT stm.status INTO v_snapshot_status
 FROM public.count_session_team_members stm
 JOIN public.count_session_teams st ON st.id=stm.session_team_id AND st.project_id=stm.project_id
 WHERE st.session_id='a4600000-0000-4000-8000-000000000201'
  AND st.project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
  AND stm.assignment_id=v_assignment_id AND stm.member_id=v_member_id;

 SELECT count(*) INTO v_removed_count
 FROM public.count_mission_team_removed_assignment_ids('a4600000-0000-4000-8000-000000000201')
 WHERE assignment_id=v_assignment_id;
 SELECT count(*) INTO v_roster_count
 FROM public.count_mission_team_active_roster('a4600000-0000-4000-8000-000000000201')
 WHERE id=v_member_id;
 SELECT count(*) INTO v_location_count
 FROM public.count_locations
 WHERE id='a4600000-0000-4000-8000-000000000202'
  AND location_type='shelf'
  AND counting_private.session_location_in_scope(
    'a4600000-0000-4000-8000-000000000201',id
  );
 SELECT EXISTS(
  SELECT 1 FROM public.count_mission_team_candidates('a4600000-0000-4000-8000-000000000201')
  WHERE user_id=v_user_id
 ) INTO v_candidate_again;

 IF v_assignment_status IS DISTINCT FROM 'paused'
  OR v_snapshot_status IS DISTINCT FROM 'removed'
  OR v_removed_count<>1
  OR v_roster_count<>0
  OR v_location_count<>1
  OR NOT v_candidate_again
  OR v_remove->>'assignment_status' IS DISTINCT FROM 'paused'
 THEN
  RAISE EXCEPTION 'QA_G16A4H_POSTCONDITIONS_FAILED: add=%, remove=%, assignment=%, snapshot=%, removed=%, roster=%, location=%, candidate_again=%',
   v_add,v_remove,v_assignment_status,v_snapshot_status,v_removed_count,v_roster_count,v_location_count,v_candidate_again;
 END IF;
END;
$team_hotfix_lifecycle$;

RESET ROLE;
ROLLBACK;

-- Cleanup proof after ROLLBACK: QA_G16A4H rows, relationships and audit = 0.
DO $qa_g16a4h_cleanup$
DECLARE v_total integer;
BEGIN
 SELECT
  (SELECT count(*) FROM public.count_sessions WHERE id='a4600000-0000-4000-8000-000000000201'
    AND name='QA_G16A4H_TEAM_HOTFIX')+
  (SELECT count(*) FROM public.count_locations WHERE id='a4600000-0000-4000-8000-000000000202'
    AND code='QA_G16A4H_SHELF')+
  (SELECT count(*) FROM public.count_assignments WHERE session_id='a4600000-0000-4000-8000-000000000201')+
  (SELECT count(*) FROM public.count_session_teams WHERE session_id='a4600000-0000-4000-8000-000000000201')+
  (SELECT count(*) FROM public.count_session_team_members stm
    JOIN public.count_session_teams st ON st.id=stm.session_team_id AND st.project_id=stm.project_id
    WHERE st.session_id='a4600000-0000-4000-8000-000000000201')+
  (SELECT count(*) FROM public.count_audit_log
    WHERE entity_id='a4600000-0000-4000-8000-000000000201'
      AND action='operation.counter.removed')
 INTO v_total;
 IF v_total<>0 THEN RAISE EXCEPTION 'QA_G16A4H_ROLLBACK_RESIDUALS:%',v_total; END IF;
END;
$qa_g16a4h_cleanup$;

SELECT
 (SELECT count(*) FROM public.count_sessions WHERE id='a4600000-0000-4000-8000-000000000201') AS qa_sessions,
 (SELECT count(*) FROM public.count_locations WHERE id='a4600000-0000-4000-8000-000000000202') AS qa_locations,
 (SELECT count(*) FROM public.count_assignments WHERE session_id='a4600000-0000-4000-8000-000000000201') AS qa_assignments,
 (SELECT count(*) FROM public.count_session_teams WHERE session_id='a4600000-0000-4000-8000-000000000201') AS qa_session_teams,
 (SELECT count(*) FROM public.count_session_team_members stm
   JOIN public.count_session_teams st ON st.id=stm.session_team_id AND st.project_id=stm.project_id
   WHERE st.session_id='a4600000-0000-4000-8000-000000000201') AS qa_snapshots,
 (SELECT count(*) FROM public.count_audit_log
   WHERE entity_id='a4600000-0000-4000-8000-000000000201'
    AND action='operation.counter.removed') AS qa_audit;

-- G15 Staging QA: verify mission-team candidate eligibility against retained paused history.
-- Uses pre-existing synthetic Auth identities with no CountFlow rows.
-- All DML and audit effects are inside one transaction and rolled back.
BEGIN;
SET LOCAL request.jwt.claim.sub = '19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c';

DO $qa$
DECLARE
  v_project_id uuid := '5086b36c-ee5d-44ae-83e0-50b76c26029a';
  v_branch_id uuid := '65457b2a-a5d5-4c41-90fa-358c21aaf2c1';
  v_owner_id uuid := '19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c';
  v_supervisor_user uuid := '8a4ed15b-f947-438e-8679-08a4a9874b96';
  v_counter_history_user uuid := '55dc779c-2e70-4359-8212-49c7f6e5f3e3';
  v_counter_new_user uuid := 'af42183a-b41a-4024-84bf-01fa6cc921a8';
  v_counter_unused_user uuid := 'caeae506-5d44-4d32-9eb6-b4e32a58b351';
  v_supervisor_role uuid;
  v_counter_role uuid;
  v_site_a uuid;
  v_site_b uuid;
  v_session_id uuid;
  v_supervisor_member uuid;
  v_history_member uuid;
  v_new_member uuid;
  v_supervisor_result jsonb;
  v_history_result jsonb;
  v_new_result jsonb;
  v_remove_result jsonb;
  v_candidate_count integer;
  v_blocked boolean := false;
  v_active_assignments integer;
  v_paused_assignments integer;
  v_audit_count integer;
BEGIN
  IF NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'QA_G15_OWNER_CONTEXT_REQUIRED';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_projects WHERE id=v_project_id AND status='active')
     OR NOT EXISTS (SELECT 1 FROM public.count_locations WHERE id=v_branch_id AND project_id=v_project_id) THEN
    RAISE EXCEPTION 'QA_G15_PROJECT_OR_BRANCH_NOT_FOUND';
  END IF;
  IF EXISTS (SELECT 1 FROM public.count_locations WHERE project_id=v_project_id AND code IN ('QA_G15_SITE_A','QA_G15_SITE_B'))
     OR EXISTS (SELECT 1 FROM public.count_sessions WHERE project_id=v_project_id AND name='QA_G15_SUPERVISOR_HISTORY_GUARD')
     OR EXISTS (SELECT 1 FROM public.count_user_accounts WHERE user_id IN (v_supervisor_user,v_counter_history_user,v_counter_new_user,v_counter_unused_user))
     OR EXISTS (SELECT 1 FROM public.count_members WHERE user_id IN (v_supervisor_user,v_counter_history_user,v_counter_new_user,v_counter_unused_user)) THEN
    RAISE EXCEPTION 'QA_G15_FIXTURE_ALREADY_EXISTS';
  END IF;
  IF (SELECT count(*) FROM auth.users WHERE id IN (v_owner_id,v_supervisor_user,v_counter_history_user,v_counter_new_user,v_counter_unused_user))<>5 THEN
    RAISE EXCEPTION 'QA_G15_AUTH_IDENTITIES_NOT_FOUND';
  END IF;

  SELECT id INTO v_supervisor_role
  FROM public.count_roles
  WHERE role_key='supervisor' AND scope='project' AND client_id IS NULL AND is_system AND is_active
  ORDER BY id LIMIT 1;
  SELECT id INTO v_counter_role
  FROM public.count_roles
  WHERE role_key='counter' AND scope='project' AND client_id IS NULL AND is_system AND is_active
  ORDER BY id LIMIT 1;
  IF v_supervisor_role IS NULL OR v_counter_role IS NULL THEN
    RAISE EXCEPTION 'QA_G15_SYSTEM_ROLES_NOT_FOUND';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_role_permissions WHERE role_id=v_supervisor_role AND permission_code='app.supervisor.access')
     OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions WHERE role_id=v_supervisor_role AND permission_code='team.manage')
     OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions WHERE role_id=v_supervisor_role AND permission_code='operation.read')
     OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions WHERE role_id=v_counter_role AND permission_code='app.counter.access')
     OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions WHERE role_id=v_counter_role AND permission_code='count.entry.create') THEN
    RAISE EXCEPTION 'QA_G15_ROLE_PERMISSIONS_NOT_CONFIGURED';
  END IF;

  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name)
  VALUES(v_project_id,v_branch_id,'site','QA_G15_SITE_A','QA_G15 Site A')
  RETURNING id INTO v_site_a;
  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name)
  VALUES(v_project_id,v_branch_id,'site','QA_G15_SITE_B','QA_G15 Site B')
  RETURNING id INTO v_site_b;

  IF EXISTS (SELECT 1 FROM public.count_user_accounts WHERE user_id IN (v_supervisor_user,v_counter_history_user,v_counter_new_user,v_counter_unused_user))
     OR EXISTS (SELECT 1 FROM public.count_members WHERE user_id IN (v_supervisor_user,v_counter_history_user,v_counter_new_user,v_counter_unused_user)) THEN
    RAISE EXCEPTION 'QA_G15_IDENTITIES_NOT_CLEAN';
  END IF;

  INSERT INTO public.count_user_accounts(user_id,display_name,default_role_id,status,created_by,updated_by)
  VALUES
    (v_supervisor_user,'QA_G15 Supervisor',v_supervisor_role,'active',v_owner_id,v_owner_id),
    (v_counter_history_user,'QA_G15 Counter History',v_counter_role,'active',v_owner_id,v_owner_id),
    (v_counter_new_user,'QA_G15 Counter New',v_counter_role,'active',v_owner_id,v_owner_id),
    (v_counter_unused_user,'QA_G15 Counter Unused',v_counter_role,'active',v_owner_id,v_owner_id);

  INSERT INTO public.count_sessions(project_id,name,status,created_by,branch_location_id,operation_type,counting_mode,allow_unknown_products)
  VALUES(v_project_id,'QA_G15_SUPERVISOR_HISTORY_GUARD','planned',v_owner_id,v_branch_id,'full_inventory','mixed',true)
  RETURNING id INTO v_session_id;

  v_supervisor_result := public.count_ensure_membership_and_set_supervisor(v_session_id,v_supervisor_user);
  v_history_result := public.count_ensure_membership_and_assign_member(v_session_id,v_counter_history_user);
  v_supervisor_member := (v_supervisor_result->>'member_id')::uuid;
  v_history_member := (v_history_result->>'member_id')::uuid;
  IF v_supervisor_member IS NULL OR v_history_member IS NULL THEN
    RAISE EXCEPTION 'QA_G15_INITIAL_MEMBERSHIP_OR_ASSIGNMENT_FAILED';
  END IF;

  UPDATE public.count_assignments
  SET location_id=v_site_a
  WHERE session_id=v_session_id AND member_id=v_history_member
    AND location_id IS NULL AND status IN ('assigned','active');
  IF NOT FOUND THEN RAISE EXCEPTION 'QA_G15_FIRST_LOCATION_ASSIGNMENT_NOT_FOUND'; END IF;
  INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status,assigned_at)
  VALUES(v_project_id,v_session_id,v_history_member,v_site_b,'assigned',now());

  SELECT count(*) INTO v_active_assignments
  FROM public.count_assignments
  WHERE session_id=v_session_id AND member_id=v_history_member AND status IN ('assigned','active');
  IF v_active_assignments<>2 THEN RAISE EXCEPTION 'QA_G15_EXPECTED_TWO_LOCATION_SLICES_BEFORE_REMOVE'; END IF;

  -- Switch to the assigned Supervisor: removing from the mission must preserve
  -- both location slices as paused history and retain account + project membership.
  PERFORM set_config('request.jwt.claim.sub',v_supervisor_user::text,true);
  v_remove_result := public.count_mission_team_remove(v_session_id,v_history_member);
  IF coalesce((v_remove_result->>'removed_assignments')::integer,0)<>2
     OR coalesce((v_remove_result->>'count_entries_preserved')::boolean,false) IS NOT TRUE THEN
    RAISE EXCEPTION 'QA_G15_MISSION_REMOVE_RESULT_INVALID:%',v_remove_result;
  END IF;
  SELECT count(*) INTO v_paused_assignments
  FROM public.count_assignments
  WHERE session_id=v_session_id AND member_id=v_history_member AND status='paused';
  IF v_paused_assignments<>2 THEN RAISE EXCEPTION 'QA_G15_REMOVAL_DID_NOT_RETAIN_TWO_PAUSED_ROWS'; END IF;

  IF EXISTS (SELECT 1 FROM public.count_mission_team_candidates(v_session_id) WHERE user_id=v_counter_history_user) THEN
    RAISE EXCEPTION 'QA_G15_PAUSED_HISTORY_MEMBER_STILL_OFFERED_AS_WHOLE_OPERATION_CANDIDATE';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_mission_team_candidates(v_session_id) WHERE user_id=v_counter_new_user) THEN
    RAISE EXCEPTION 'QA_G15_FRESH_COUNTER_NOT_OFFERED_AS_CANDIDATE';
  END IF;

  -- The direct add call for the historic member must still be rejected by the
  -- database overlap guard. The candidate filter prevents the misleading UI
  -- path; it must not weaken the underlying trigger.
  BEGIN
    PERFORM public.count_mission_team_add(v_session_id,v_counter_history_user);
  EXCEPTION WHEN check_violation THEN
    v_blocked := true;
  END;
  IF NOT v_blocked THEN
    RAISE EXCEPTION 'QA_G15_DIRECT_ADD_BYPASSED_RETAINED_LOCATION_HISTORY_GUARD';
  END IF;

  v_new_result := public.count_mission_team_add(v_session_id,v_counter_new_user);
  v_new_member := (v_new_result->>'member_id')::uuid;
  IF v_new_member IS NULL OR v_new_result->>'assignment_id' IS NULL THEN
    RAISE EXCEPTION 'QA_G15_FRESH_COUNTER_ADD_DID_NOT_RETURN_MEMBERSHIP_AND_ASSIGNMENT:%',v_new_result;
  END IF;
  IF (SELECT count(*) FROM public.count_assignments
      WHERE session_id=v_session_id AND member_id=v_new_member AND status IN ('assigned','active'))<>1
     OR (SELECT count(*) FROM public.count_members WHERE id=v_new_member AND project_id=v_project_id AND status='active')<>1 THEN
    RAISE EXCEPTION 'QA_G15_FRESH_COUNTER_ADD_STATE_INVALID';
  END IF;

  v_remove_result := public.count_mission_team_remove(v_session_id,v_new_member);
  IF coalesce((v_remove_result->>'removed_assignments')::integer,0)<>1 THEN
    RAISE EXCEPTION 'QA_G15_NEW_COUNTER_REMOVE_FAILED';
  END IF;
  IF (SELECT status FROM public.count_user_accounts WHERE user_id=v_counter_new_user) IS DISTINCT FROM 'active'
     OR (SELECT status FROM public.count_members WHERE id=v_new_member) IS DISTINCT FROM 'active' THEN
    RAISE EXCEPTION 'QA_G15_REMOVE_CHANGED_ACCOUNT_OR_PROJECT_MEMBERSHIP';
  END IF;

  SELECT count(*) INTO v_audit_count
  FROM public.count_audit_log
  WHERE entity_type='session' AND entity_id=v_session_id AND action='operation.counter.removed';
  IF v_audit_count<>2 THEN RAISE EXCEPTION 'QA_G15_EXPECTED_TWO_AUDITED_MISSION_REMOVALS_GOT_%',v_audit_count; END IF;
  IF EXISTS (SELECT 1 FROM public.count_entries WHERE session_id=v_session_id) THEN
    RAISE EXCEPTION 'QA_G15_FIXTURE_MUST_NOT_CREATE_COUNT_ENTRIES';
  END IF;

  RAISE NOTICE 'PASS QA_G15: paused location history excluded from candidate list; direct add still blocked by overlap guard; fresh counter add/remove preserves account, membership and audit.';
END;
$qa$;

ROLLBACK;

SELECT jsonb_build_object(
  'qa_accounts',(SELECT count(*) FROM public.count_user_accounts WHERE display_name LIKE 'QA_G15%'),
  'qa_members',(SELECT count(*) FROM public.count_members WHERE username LIKE 'counter_%' AND display_name LIKE 'QA_G15%'),
  'qa_locations',(SELECT count(*) FROM public.count_locations WHERE code IN ('QA_G15_SITE_A','QA_G15_SITE_B')),
  'qa_sessions',(SELECT count(*) FROM public.count_sessions WHERE name='QA_G15_SUPERVISOR_HISTORY_GUARD'),
  'qa_assignments',(SELECT count(*) FROM public.count_assignments WHERE session_id IN (SELECT id FROM public.count_sessions WHERE name='QA_G15_SUPERVISOR_HISTORY_GUARD')),
  'qa_entries',(SELECT count(*) FROM public.count_entries WHERE session_id IN (SELECT id FROM public.count_sessions WHERE name='QA_G15_SUPERVISOR_HISTORY_GUARD')),
  'qa_audit_events',(SELECT count(*) FROM public.count_audit_log WHERE entity_id IN (SELECT id FROM public.count_sessions WHERE name='QA_G15_SUPERVISOR_HISTORY_GUARD'))
) AS rollback_cleanup_proof;

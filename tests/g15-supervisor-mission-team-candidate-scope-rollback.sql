-- G15 Staging QA: a paused location-scoped assignment must not be offered
-- for whole-operation Add, while a paused NULL-scope assignment must remain
-- eligible and reactivate in place. All writes are rolled back.
BEGIN;
SET LOCAL request.jwt.claim.sub = '19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c';

DO $qa$
DECLARE
  v_project_id uuid := '5086b36c-ee5d-44ae-83e0-50b76c26029a';
  v_branch_id uuid := '65457b2a-a5d5-4c41-90fa-358c21aaf2c1';
  v_owner_id uuid := '19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c';
  v_supervisor_user uuid := '8a4ed15b-f947-438e-8679-08a4a9874b96';
  v_counter_site_user uuid := '55dc779c-2e70-4359-8212-49c7f6e5f3e3';
  v_counter_null_user uuid := 'af42183a-b41a-4024-84bf-01fa6cc921a8';
  v_supervisor_role uuid := '063c74e2-5ca0-41ff-b617-0ae031bf2083';
  v_counter_role uuid := '8bce631e-2822-4041-acea-5745526c853f';
  v_site_id uuid;
  v_session_id uuid;
  v_supervisor_member uuid;
  v_site_member uuid;
  v_null_member uuid;
  v_site_assignment uuid;
  v_null_assignment uuid;
  v_supervisor jsonb;
  v_site jsonb;
  v_null jsonb;
  v_removed jsonb;
  v_added jsonb;
  v_site_candidates integer;
  v_null_candidates integer;
  v_active_count integer;
BEGIN
  IF NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'QA_G15_OWNER_CONTEXT_REQUIRED';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_projects WHERE id=v_project_id AND status='active')
     OR NOT EXISTS (SELECT 1 FROM public.count_locations WHERE id=v_branch_id AND project_id=v_project_id) THEN
    RAISE EXCEPTION 'QA_G15_PROJECT_OR_BRANCH_NOT_FOUND';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.count_user_accounts
    WHERE user_id IN (v_supervisor_user,v_counter_site_user,v_counter_null_user)
  ) OR EXISTS (
    SELECT 1 FROM public.count_members
    WHERE project_id=v_project_id AND user_id IN (v_supervisor_user,v_counter_site_user,v_counter_null_user)
  ) OR EXISTS (
    SELECT 1 FROM public.count_sessions
    WHERE project_id=v_project_id AND name='QA_G15_CANDIDATE_SCOPE_REACTIVATION'
  ) OR EXISTS (
    SELECT 1 FROM public.count_locations
    WHERE project_id=v_project_id AND code='QA_G15_CANDIDATE_SITE'
  ) THEN
    RAISE EXCEPTION 'QA_G15_FIXTURE_ALREADY_EXISTS';
  END IF;
  IF (SELECT count(*) FROM auth.users WHERE id IN (v_supervisor_user,v_counter_site_user,v_counter_null_user))<>3 THEN
    RAISE EXCEPTION 'QA_G15_AUTH_IDENTITIES_NOT_FOUND';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_roles WHERE id=v_supervisor_role AND role_key='supervisor' AND scope='project' AND is_active)
     OR NOT EXISTS (SELECT 1 FROM public.count_roles WHERE id=v_counter_role AND role_key='counter' AND scope='project' AND is_active) THEN
    RAISE EXCEPTION 'QA_G15_REQUIRED_ROLES_NOT_ACTIVE';
  END IF;

  INSERT INTO public.count_user_accounts(user_id,display_name,default_role_id,status,created_by,updated_by)
  VALUES
    (v_supervisor_user,'QA_G15 Supervisor',v_supervisor_role,'active',v_owner_id,v_owner_id),
    (v_counter_site_user,'QA_G15 Paused Site History',v_counter_role,'active',v_owner_id,v_owner_id),
    (v_counter_null_user,'QA_G15 Paused Whole-operation History',v_counter_role,'active',v_owner_id,v_owner_id);

  INSERT INTO public.count_members(project_id,user_id,display_name,username,role,role_id,status)
  VALUES
    (v_project_id,v_supervisor_user,'QA_G15 Supervisor','qa_g15_supervisor','supervisor',v_supervisor_role,'active'),
    (v_project_id,v_counter_site_user,'QA_G15 Site History','qa_g15_site_counter','counter',v_counter_role,'active'),
    (v_project_id,v_counter_null_user,'QA_G15 NULL History','qa_g15_null_counter','counter',v_counter_role,'active')
  RETURNING id INTO v_supervisor_member;

  SELECT id INTO v_supervisor_member FROM public.count_members
  WHERE project_id=v_project_id AND user_id=v_supervisor_user;
  SELECT id INTO v_site_member FROM public.count_members
  WHERE project_id=v_project_id AND user_id=v_counter_site_user;
  SELECT id INTO v_null_member FROM public.count_members
  WHERE project_id=v_project_id AND user_id=v_counter_null_user;

  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name)
  VALUES(v_project_id,v_branch_id,'site','QA_G15_CANDIDATE_SITE','QA_G15 Candidate Site')
  RETURNING id INTO v_site_id;

  INSERT INTO public.count_sessions(project_id,name,status,created_by,branch_location_id,operation_type,counting_mode,allow_unknown_products)
  VALUES(v_project_id,'QA_G15_CANDIDATE_SCOPE_REACTIVATION','planned',v_owner_id,v_branch_id,'full_inventory','mixed',true)
  RETURNING id INTO v_session_id;

  v_supervisor := public.count_ensure_membership_and_set_supervisor(v_session_id,v_supervisor_user);
  v_site := public.count_ensure_membership_and_assign_member(v_session_id,v_counter_site_user);
  v_null := public.count_ensure_membership_and_assign_member(v_session_id,v_counter_null_user);
  v_supervisor_member := (v_supervisor->>'member_id')::uuid;
  v_site_member := (v_site->>'member_id')::uuid;
  v_null_member := (v_null->>'member_id')::uuid;
  v_site_assignment := (v_site->>'assignment_id')::uuid;
  v_null_assignment := (v_null->>'assignment_id')::uuid;

  IF v_supervisor_member IS NULL OR v_site_member IS NULL OR v_null_member IS NULL
     OR v_site_assignment IS NULL OR v_null_assignment IS NULL THEN
    RAISE EXCEPTION 'QA_G15_ATOMIC_INITIAL_ASSIGNMENT_INCOMPLETE';
  END IF;

  -- Preserve a paused child-site slice and a paused whole-operation NULL slice.
  UPDATE public.count_assignments
  SET location_id=v_site_id,status='paused'
  WHERE id=v_site_assignment AND session_id=v_session_id AND member_id=v_site_member;
  IF NOT FOUND THEN RAISE EXCEPTION 'QA_G15_SITE_HISTORY_FIXTURE_FAILED'; END IF;

  v_removed := public.count_remove_member_from_session(v_session_id,v_null_member);
  IF coalesce((v_removed->>'removed')::boolean,false) IS NOT TRUE THEN
    RAISE EXCEPTION 'QA_G15_NULL_SCOPE_PAUSE_FAILED';
  END IF;
  IF (SELECT status FROM public.count_assignments WHERE id=v_null_assignment) IS DISTINCT FROM 'paused'
     OR (SELECT location_id FROM public.count_assignments WHERE id=v_null_assignment) IS NOT NULL THEN
    RAISE EXCEPTION 'QA_G15_NULL_SCOPE_HISTORY_NOT_PRESERVED';
  END IF;

  -- Exercise the real Supervisor candidate RPC with the assigned Supervisor identity.
  PERFORM set_config('request.jwt.claim.sub',v_supervisor_user::text,true);
  SELECT count(*) INTO v_site_candidates
  FROM public.count_mission_team_candidates(v_session_id)
  WHERE user_id=v_counter_site_user;
  SELECT count(*) INTO v_null_candidates
  FROM public.count_mission_team_candidates(v_session_id)
  WHERE user_id=v_counter_null_user;

  IF v_site_candidates<>0 THEN
    RAISE EXCEPTION 'QA_G15_PAUSED_SITE_HISTORY_MUST_NOT_BE_A_WHOLE_OPERATION_CANDIDATE';
  END IF;
  IF v_null_candidates<>1 THEN
    RAISE EXCEPTION 'QA_G15_PAUSED_NULL_SCOPE_HISTORY_MUST_REMAIN_A_REACTIVATABLE_CANDIDATE';
  END IF;

  -- The Supervisor Add RPC must reactivate the exact NULL-scope row, not append a duplicate.
  v_added := public.count_mission_team_add(v_session_id,v_counter_null_user);
  IF (v_added->>'assignment_id')::uuid IS DISTINCT FROM v_null_assignment THEN
    RAISE EXCEPTION 'QA_G15_NULL_SCOPE_ASSIGNMENT_ID_WAS_NOT_REUSED';
  END IF;
  SELECT count(*) INTO v_active_count
  FROM public.count_assignments
  WHERE session_id=v_session_id AND member_id=v_null_member AND status IN ('assigned','active');
  IF v_active_count<>1
     OR (SELECT count(*) FROM public.count_assignments WHERE session_id=v_session_id AND member_id=v_null_member)<>1
     OR (SELECT status FROM public.count_assignments WHERE id=v_null_assignment)<>'assigned' THEN
    RAISE EXCEPTION 'QA_G15_NULL_SCOPE_REACTIVATION_DUPLICATED_OR_FAILED';
  END IF;

  -- Removal through the same Supervisor dialog must pause the assignment but preserve account and membership.
  v_removed := public.count_mission_team_remove(v_session_id,v_null_member);
  IF coalesce((v_removed->>'assignment_history_preserved')::boolean,false) IS NOT TRUE
     OR (SELECT status FROM public.count_assignments WHERE id=v_null_assignment)<>'paused'
     OR (SELECT status FROM public.count_members WHERE id=v_null_member)<>'active'
     OR (SELECT status FROM public.count_user_accounts WHERE user_id=v_counter_null_user)<>'active' THEN
    RAISE EXCEPTION 'QA_G15_SUPERVISOR_REMOVE_DID_NOT_PRESERVE_RELATIONSHIP_HISTORY';
  END IF;

  RAISE NOTICE 'PASS QA_G15: paused site history is hidden; paused NULL-scope history is offered and reactivated in place; Supervisor removal preserves account, membership and assignment history.';
END;
$qa$;

ROLLBACK;

SELECT jsonb_build_object(
  'qa_accounts',(SELECT count(*) FROM public.count_user_accounts WHERE display_name LIKE 'QA_G15%'),
  'qa_members',(SELECT count(*) FROM public.count_members WHERE username LIKE 'qa_g15_%'),
  'qa_sessions',(SELECT count(*) FROM public.count_sessions WHERE name='QA_G15_CANDIDATE_SCOPE_REACTIVATION'),
  'qa_locations',(SELECT count(*) FROM public.count_locations WHERE code='QA_G15_CANDIDATE_SITE'),
  'qa_assignments',(SELECT count(*) FROM public.count_assignments WHERE session_id IN (SELECT id FROM public.count_sessions WHERE name='QA_G15_CANDIDATE_SCOPE_REACTIVATION')),
  'qa_audit_events',(SELECT count(*) FROM public.count_audit_log WHERE entity_id IN (SELECT id FROM public.count_sessions WHERE name='QA_G15_CANDIDATE_SCOPE_REACTIVATION'))
) AS rollback_cleanup_proof;

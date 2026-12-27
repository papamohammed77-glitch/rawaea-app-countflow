-- G13 staging lifecycle QA: uses pre-existing synthetic Auth identities with no CountFlow rows.
-- Everything is performed inside one transaction and rolled back at the end.
BEGIN;
SET LOCAL request.jwt.claim.sub = '19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c';

DO $qa$
DECLARE
  v_project_id uuid := '5086b36c-ee5d-44ae-83e0-50b76c26029a';
  v_branch_id uuid := '65457b2a-a5d5-4c41-90fa-358c21aaf2c1';
  v_location_a_id uuid;
  v_location_b_id uuid;
  v_owner_id uuid := '19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c';
  v_supervisor_user uuid := '8a4ed15b-f947-438e-8679-08a4a9874b96';
  v_counter_a_user uuid := '55dc779c-2e70-4359-8212-49c7f6e5f3e3';
  v_counter_b_user uuid := 'af42183a-b41a-4024-84bf-01fa6cc921a8';
  v_counter_c_user uuid := 'caeae506-5d44-4d32-9eb6-b4e32a58b351';
  v_supervisor_role uuid := '063c74e2-5ca0-41ff-b617-0ae031bf2083';
  v_counter_role uuid := '8bce631e-2822-4041-acea-5745526c853f';
  v_session_id uuid;
  v_supervisor_member uuid;
  v_counter_a_member uuid;
  v_counter_b_member uuid;
  v_counter_c_member uuid;
  v_sup jsonb;
  v_a jsonb;
  v_b jsonb;
  v_removed jsonb;
  v_replacement jsonb;
  v_active_count integer;
  v_paused_count integer;
  v_available_count integer;
  v_membership_count integer;
  v_audit_count integer;
BEGIN
  IF NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'QA_G13_OWNER_CONTEXT_REQUIRED';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_projects WHERE id=v_project_id AND status='active')
     OR NOT EXISTS (SELECT 1 FROM public.count_locations WHERE id=v_branch_id AND project_id=v_project_id) THEN
    RAISE EXCEPTION 'QA_G13_PROJECT_OR_BRANCH_NOT_FOUND';
  END IF;
  IF EXISTS (SELECT 1 FROM public.count_locations WHERE project_id=v_project_id AND code IN ('QA_G14_SITE_A','QA_G14_SITE_B')) THEN
    RAISE EXCEPTION 'QA_G13_QA_SITE_CODES_ALREADY_EXIST';
  END IF;
  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name)
  VALUES(v_project_id,v_branch_id,'site','QA_G14_SITE_A','QA_G14 Site A')
  RETURNING id INTO v_location_a_id;
  INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name)
  VALUES(v_project_id,v_branch_id,'site','QA_G14_SITE_B','QA_G14 Site B')
  RETURNING id INTO v_location_b_id;
  IF (SELECT count(*) FROM auth.users WHERE id IN (v_supervisor_user,v_counter_a_user,v_counter_b_user,v_counter_c_user))<>4 THEN
    RAISE EXCEPTION 'QA_G13_AUTH_IDENTITIES_NOT_FOUND';
  END IF;
  IF EXISTS (SELECT 1 FROM public.count_user_accounts WHERE user_id IN (v_supervisor_user,v_counter_a_user,v_counter_b_user,v_counter_c_user))
     OR EXISTS (SELECT 1 FROM public.count_members WHERE user_id IN (v_supervisor_user,v_counter_a_user,v_counter_b_user,v_counter_c_user)) THEN
    RAISE EXCEPTION 'QA_G13_AUTH_IDENTITIES_ALREADY_HAVE_COUNTFLOW_ROWS';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_roles WHERE id=v_supervisor_role AND role_key='supervisor' AND scope='project' AND is_active)
     OR NOT EXISTS (SELECT 1 FROM public.count_roles WHERE id=v_counter_role AND role_key='counter' AND scope='project' AND is_active) THEN
    RAISE EXCEPTION 'QA_G13_REQUIRED_ROLES_NOT_ACTIVE';
  END IF;

  INSERT INTO public.count_user_accounts(user_id,display_name,default_role_id,status,created_by,updated_by)
  VALUES
    (v_supervisor_user,'QA_G13 Supervisor',v_supervisor_role,'active',v_owner_id,v_owner_id),
    (v_counter_a_user,'QA_G13 Counter A',v_counter_role,'active',v_owner_id,v_owner_id),
    (v_counter_b_user,'QA_G13 Counter B',v_counter_role,'active',v_owner_id,v_owner_id),
    (v_counter_c_user,'QA_G13 Counter C',v_counter_role,'active',v_owner_id,v_owner_id);

  INSERT INTO public.count_sessions(project_id,name,status,created_by,branch_location_id,operation_type,counting_mode,allow_unknown_products)
  VALUES(v_project_id,'QA_G13_USERS_MODAL_LIFECYCLE','planned',v_owner_id,v_branch_id,'full_inventory','mixed',true)
  RETURNING id INTO v_session_id;

  -- Reproduce project linking only: active memberships, but no operation assignment or supervisor link.
  INSERT INTO public.count_members(project_id,user_id,display_name,username,role,role_id,status)
  VALUES
    (v_project_id,v_supervisor_user,'QA_G13 Supervisor','qa_g13_supervisor','supervisor',v_supervisor_role,'active'),
    (v_project_id,v_counter_a_user,'QA_G13 Counter A','qa_g13_counter_a','counter',v_counter_role,'active');
  IF (SELECT count(*) FROM public.count_members WHERE project_id=v_project_id AND user_id IN (v_supervisor_user,v_counter_a_user,v_counter_b_user))<>2
     OR (SELECT count(*) FROM public.count_assignments WHERE session_id=v_session_id)<>0
     OR (SELECT supervisor_member_id FROM public.count_sessions WHERE id=v_session_id) IS NOT NULL THEN
    RAISE EXCEPTION 'QA_G13_MEMBERSHIP_ONLY_MUST_NOT_ASSIGN_OPERATION';
  END IF;

  -- Users modal path: atomic assignment must reuse the two memberships and create only the missing Counter membership.
  v_sup := public.count_ensure_membership_and_set_supervisor(v_session_id,v_supervisor_user);
  v_a := public.count_ensure_membership_and_assign_member(v_session_id,v_counter_a_user);
  v_b := public.count_ensure_membership_and_assign_member(v_session_id,v_counter_b_user);
  v_supervisor_member := (v_sup->>'member_id')::uuid;
  v_counter_a_member := (v_a->>'member_id')::uuid;
  v_counter_b_member := (v_b->>'member_id')::uuid;
  IF v_supervisor_member IS NULL OR v_counter_a_member IS NULL OR v_counter_b_member IS NULL
     OR v_a->>'assignment_id' IS NULL OR v_b->>'assignment_id' IS NULL THEN
    RAISE EXCEPTION 'QA_G13_ATOMIC_ASSIGNMENT_RETURNED_INCOMPLETE_IDS';
  END IF;
  IF (SELECT supervisor_member_id FROM public.count_sessions WHERE id=v_session_id) IS DISTINCT FROM v_supervisor_member THEN
    RAISE EXCEPTION 'QA_G13_SUPERVISOR_ASSIGNMENT_NOT_SAVED';
  END IF;
  SELECT count(*) INTO v_active_count FROM public.count_assignments
  WHERE session_id=v_session_id AND member_id IN (v_counter_a_member,v_counter_b_member) AND status IN ('assigned','active');
  IF v_active_count<>2 THEN RAISE EXCEPTION 'QA_G13_EXPECTED_TWO_ACTIVE_COUNTER_ASSIGNMENTS_GOT_%',v_active_count; END IF;

  -- Release Counter B first, leaving its active account and project membership available for replacement.
  v_removed := public.count_remove_member_from_session(v_session_id,v_counter_b_member);
  IF coalesce((v_removed->>'removed')::boolean,false) IS NOT TRUE OR coalesce((v_removed->>'removed_assignment_count')::integer,0)<>1 THEN
    RAISE EXCEPTION 'QA_G13_COUNTER_B_PRE_RELEASE_NOT_CONFIRMED';
  END IF;
  -- Reactivate Counter B's paused NULL-scope row before it becomes a later target in the test.
  v_b := public.count_ensure_membership_and_assign_member(v_session_id,v_counter_b_user);
  IF (v_b->>'member_id')::uuid IS DISTINCT FROM v_counter_b_member
     OR (SELECT count(*) FROM public.count_assignments WHERE session_id=v_session_id AND member_id=v_counter_b_member AND status IN ('assigned','active'))<>1 THEN
    RAISE EXCEPTION 'QA_G13_COUNTER_B_REASSIGNMENT_BEFORE_REPLACEMENT_FAILED';
  END IF;

  -- Give Counter A two distinct branch slices, then replace it from the Users/Operations shared atomic RPC.
  UPDATE public.count_assignments SET location_id=v_location_a_id
  WHERE session_id=v_session_id AND member_id=v_counter_a_member AND location_id IS NULL AND status IN ('assigned','active');
  IF NOT FOUND THEN RAISE EXCEPTION 'QA_G13_COUNTER_A_PRIMARY_LOCATION_NOT_FOUND'; END IF;
  INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status,assigned_at)
  VALUES(v_project_id,v_session_id,v_counter_a_member,v_location_b_id,'assigned',now());
  v_replacement := public.count_ensure_membership_and_replace_counter(
    v_session_id,v_counter_a_member,v_counter_c_user,ARRAY[]::uuid[]);
  v_counter_c_member := (v_replacement->>'member_id')::uuid;
  IF coalesce((v_replacement->>'ok')::boolean,false) IS NOT TRUE
     OR v_counter_c_member IS NULL
     OR coalesce((v_replacement->>'replacement_count')::integer,0)<>2 THEN
    RAISE EXCEPTION 'QA_G13_EXPECTED_TWO_LOCATION_ATOMIC_REPLACEMENTS';
  END IF;
  IF EXISTS (SELECT 1 FROM public.count_assignments WHERE session_id=v_session_id AND member_id=v_counter_a_member AND status IN ('assigned','active'))
     OR (SELECT count(*) FROM public.count_assignments WHERE session_id=v_session_id AND member_id=v_counter_c_member AND status IN ('assigned','active'))<>2
     OR (SELECT count(DISTINCT location_id) FROM public.count_assignments WHERE session_id=v_session_id AND member_id=v_counter_c_member AND status IN ('assigned','active'))<>2 THEN
    RAISE EXCEPTION 'QA_G13_COUNTER_REPLACEMENT_LOCATION_STATE_INVALID';
  END IF;

  -- Removal path: audited removal from both roles, with account and membership retained.
  v_removed := public.count_remove_session_supervisor(v_session_id);
  IF coalesce((v_removed->>'removed')::boolean,false) IS NOT TRUE THEN
    RAISE EXCEPTION 'QA_G13_SUPERVISOR_REMOVAL_NOT_AUDITED';
  END IF;
  v_removed := public.count_remove_member_from_session(v_session_id,v_counter_b_member);
  IF coalesce((v_removed->>'removed')::boolean,false) IS NOT TRUE OR coalesce((v_removed->>'removed_assignment_count')::integer,0)<>1 THEN
    RAISE EXCEPTION 'QA_G13_COUNTER_B_FINAL_REMOVAL_NOT_CONFIRMED';
  END IF;
  v_removed := public.count_remove_member_from_session(v_session_id,v_counter_c_member);
  IF coalesce((v_removed->>'removed')::boolean,false) IS NOT TRUE OR coalesce((v_removed->>'removed_assignment_count')::integer,0)<>2 THEN
    RAISE EXCEPTION 'QA_G13_REPLACEMENT_COUNTER_REMOVAL_NOT_CONFIRMED';
  END IF;
  IF (SELECT supervisor_member_id FROM public.count_sessions WHERE id=v_session_id) IS NOT NULL THEN
    RAISE EXCEPTION 'QA_G13_SUPERVISOR_STILL_LINKED_AFTER_REMOVE';
  END IF;
  SELECT count(*) INTO v_paused_count FROM public.count_assignments
  WHERE session_id=v_session_id AND member_id IN (v_counter_a_member,v_counter_b_member,v_counter_c_member) AND status='paused';
  IF v_paused_count<>5 THEN RAISE EXCEPTION 'QA_G13_EXPECTED_FIVE_PAUSED_COUNTER_ASSIGNMENTS_GOT_%',v_paused_count; END IF;
  SELECT count(*) INTO v_membership_count FROM public.count_members
  WHERE project_id=v_project_id AND user_id IN (v_supervisor_user,v_counter_a_user,v_counter_b_user,v_counter_c_user) AND status='active';
  IF v_membership_count<>4 OR (SELECT count(*) FROM public.count_user_accounts WHERE user_id IN (v_supervisor_user,v_counter_a_user,v_counter_b_user,v_counter_c_user) AND status='active')<>4 THEN
    RAISE EXCEPTION 'QA_G13_ACCOUNT_OR_MEMBERSHIP_CHANGED_DURING_OPERATION_REMOVAL';
  END IF;
  SELECT count(*) INTO v_audit_count FROM public.count_audit_log
  WHERE entity_type='session' AND entity_id=v_session_id AND (
    (action='operation.supervisor.removed' AND details->>'previous_supervisor_user_id'=v_supervisor_user::text)
    OR (action='operation.counter.removed' AND details->>'user_id' IN (v_counter_b_user::text,v_counter_c_user::text))
  );
  IF v_audit_count<>4 THEN RAISE EXCEPTION 'QA_G13_EXPECTED_ONE_SUPERVISOR_AND_THREE_COUNTER_REMOVAL_EVENTS_GOT_%',v_audit_count; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_audit_log WHERE entity_type='session' AND entity_id=v_session_id
    AND action='operation.counter.replaced' AND details->>'incoming_user_id'=v_counter_c_user::text
    AND (details->>'replacement_count')::integer=2) THEN
    RAISE EXCEPTION 'QA_G13_COUNTER_REPLACEMENT_AUDIT_NOT_FOUND';
  END IF;
  SELECT count(*) INTO v_available_count
  FROM public.count_project_member_directory_v2(ARRAY[v_project_id]) d
  WHERE d.id IN (v_supervisor_member,v_counter_a_member,v_counter_b_member,v_counter_c_member)
    AND 'count.operation.assignable'=ANY(d.application_permissions);
  IF v_available_count<>4 THEN RAISE EXCEPTION 'QA_G13_EXPECTED_FOUR_AVAILABLE_IDENTITIES_GOT_%',v_available_count; END IF;

  -- Reassign only Counter B's NULL-scope row; site-sliced A/C histories remain paused.
  v_sup := public.count_ensure_membership_and_set_supervisor(v_session_id,v_supervisor_user);
  v_b := public.count_ensure_membership_and_assign_member(v_session_id,v_counter_b_user);
  SELECT count(*) INTO v_active_count FROM public.count_assignments
  WHERE session_id=v_session_id AND member_id=v_counter_b_member AND status IN ('assigned','active');
  IF v_active_count<>1 OR (SELECT count(*) FROM public.count_assignments WHERE session_id=v_session_id AND member_id=v_counter_b_member)<>1 THEN
    RAISE EXCEPTION 'QA_G13_COUNTER_B_REASSIGNMENT_DUPLICATED_OR_NOT_ACTIVE';
  END IF;
  IF (SELECT supervisor_member_id FROM public.count_sessions WHERE id=v_session_id) IS DISTINCT FROM v_supervisor_member THEN
    RAISE EXCEPTION 'QA_G13_SUPERVISOR_REASSIGNMENT_FAILED';
  END IF;

  PERFORM public.count_remove_session_supervisor(v_session_id);
  PERFORM public.count_remove_member_from_session(v_session_id,v_counter_b_member);
  RAISE NOTICE 'PASS QA_G13: atomic supervisor/counter assign, audited remove, retained active account/membership, available state, and duplicate-free reassignment.';
END;
$qa$;

ROLLBACK;

SELECT jsonb_build_object(
  'qa_accounts',(SELECT count(*) FROM public.count_user_accounts WHERE display_name LIKE 'QA_G13%'),
  'qa_members',(SELECT count(*) FROM public.count_members WHERE username LIKE 'qa_g13_%'),
  'qa_locations',(SELECT count(*) FROM public.count_locations WHERE code IN ('QA_G14_SITE_A','QA_G14_SITE_B')),
  'qa_sessions',(SELECT count(*) FROM public.count_sessions WHERE name LIKE 'QA_G13_%'),
  'qa_assignments',(SELECT count(*) FROM public.count_assignments WHERE session_id IN (SELECT id FROM public.count_sessions WHERE name LIKE 'QA_G13_%')),
  'qa_entries',(SELECT count(*) FROM public.count_entries WHERE session_id IN (SELECT id FROM public.count_sessions WHERE name LIKE 'QA_G13_%')),
  'qa_audit_events',(SELECT count(*) FROM public.count_audit_log WHERE details::text LIKE '%QA_G13%' OR entity_id IN (SELECT id FROM public.count_sessions WHERE name LIKE 'QA_G13_%'))
) AS rollback_cleanup_proof;

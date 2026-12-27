
-- G11 lifecycle QA: reuse existing client/project/branch; all QA user rows and one session
-- are created and tested inside a transaction then rolled back.
BEGIN;
SET LOCAL request.jwt.claim.sub='19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c';
DO $qa$
DECLARE
  v_project_id uuid := '5086b36c-ee5d-44ae-83e0-50b76c26029a';
  v_branch_id uuid := '65457b2a-a5d5-4c41-90fa-358c21aaf2c1';
  v_owner_id uuid := '19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c';
  v_supervisor_user uuid := 'a720bfc2-b3de-4aa6-8020-1b8ba48ed295';
  v_counter_a_user uuid := '3afd644c-a491-409b-93c0-e5fe47e05d1d';
  v_counter_b_user uuid := 'f99e12a4-c059-47d4-9174-f523042e3799';
  v_supervisor_role uuid; v_counter_role uuid;
  v_supervisor_member uuid; v_counter_a_member uuid; v_counter_b_member uuid;
  v_session_id uuid;
  v_supervisor_available boolean; v_counter_a_available boolean; v_counter_b_available boolean;
  v_assignment_count integer; v_paused_count integer; v_live_count integer;
BEGIN
  SELECT id INTO STRICT v_supervisor_role FROM public.count_roles
  WHERE role_key='supervisor' AND scope='project' AND is_active IS TRUE ORDER BY id LIMIT 1;
  SELECT id INTO STRICT v_counter_role FROM public.count_roles
  WHERE role_key='counter' AND scope='project' AND is_active IS TRUE ORDER BY id LIMIT 1;
  IF (SELECT count(*) FROM auth.users WHERE id IN (v_supervisor_user,v_counter_a_user,v_counter_b_user))<>3 THEN
    RAISE EXCEPTION 'QA_G11_AUTH_TEST_IDENTITIES_MISSING';
  END IF;
  IF EXISTS(SELECT 1 FROM public.count_user_accounts WHERE user_id IN (v_supervisor_user,v_counter_a_user,v_counter_b_user))
     OR EXISTS(SELECT 1 FROM public.count_members WHERE user_id IN (v_supervisor_user,v_counter_a_user,v_counter_b_user)) THEN
    RAISE EXCEPTION 'QA_G11_TEST_IDENTITIES_ALREADY_HAVE_APPLICATION_ROWS';
  END IF;
  INSERT INTO public.count_user_accounts(user_id,display_name,default_role_id,status,created_by,updated_by)
  VALUES
   (v_supervisor_user,'QA_G11 Supervisor',v_supervisor_role,'active',v_owner_id,v_owner_id),
   (v_counter_a_user,'QA_G11 Counter A',v_counter_role,'active',v_owner_id,v_owner_id),
   (v_counter_b_user,'QA_G11 Counter B',v_counter_role,'active',v_owner_id,v_owner_id);
  INSERT INTO public.count_members(project_id,user_id,display_name,username,role,role_id,status)
  VALUES(v_project_id,v_supervisor_user,'QA_G11 Supervisor','qa_g11_supervisor','supervisor',v_supervisor_role,'active')
  RETURNING id INTO v_supervisor_member;
  INSERT INTO public.count_members(project_id,user_id,display_name,username,role,role_id,status)
  VALUES(v_project_id,v_counter_a_user,'QA_G11 Counter A','qa_g11_counter_a','counter',v_counter_role,'active')
  RETURNING id INTO v_counter_a_member;
  INSERT INTO public.count_members(project_id,user_id,display_name,username,role,role_id,status)
  VALUES(v_project_id,v_counter_b_user,'QA_G11 Counter B','qa_g11_counter_b','counter',v_counter_role,'active')
  RETURNING id INTO v_counter_b_member;
  INSERT INTO public.count_sessions(project_id,name,status,created_by,branch_location_id,operation_type,counting_mode,allow_unknown_products)
  VALUES(v_project_id,'QA_G11_LIFECYCLE','planned',v_owner_id,v_branch_id,'full_inventory','mixed',true)
  RETURNING id INTO v_session_id;

  -- Flow A: Operations Edit.
  PERFORM public.count_set_session_supervisor(v_session_id,v_supervisor_member);
  PERFORM public.count_assign_member_to_session(v_session_id,v_counter_a_member);
  PERFORM public.count_assign_member_to_session(v_session_id,v_counter_b_member);
  IF (SELECT supervisor_member_id FROM public.count_sessions WHERE id=v_session_id) IS DISTINCT FROM v_supervisor_member THEN
    RAISE EXCEPTION 'QA_G11_FLOW_A_SUPERVISOR_ASSIGN_FAILED';
  END IF;
  SELECT count(*) INTO v_assignment_count FROM public.count_assignments
  WHERE session_id=v_session_id AND status IN ('assigned','active') AND member_id IN (v_counter_a_member,v_counter_b_member);
  IF v_assignment_count<>2 THEN RAISE EXCEPTION 'QA_G11_FLOW_A_EXPECTED_2_COUNTERS_GOT_%',v_assignment_count; END IF;
  SELECT 'count.operation.assignable'=ANY(application_permissions) INTO v_supervisor_available
  FROM public.count_project_member_directory_v2(ARRAY[v_project_id]) WHERE id=v_supervisor_member;
  SELECT 'count.operation.assignable'=ANY(application_permissions) INTO v_counter_a_available
  FROM public.count_project_member_directory_v2(ARRAY[v_project_id]) WHERE id=v_counter_a_member;
  SELECT 'count.operation.assignable'=ANY(application_permissions) INTO v_counter_b_available
  FROM public.count_project_member_directory_v2(ARRAY[v_project_id]) WHERE id=v_counter_b_member;
  IF coalesce(v_supervisor_available,true) OR coalesce(v_counter_a_available,true) OR coalesce(v_counter_b_available,true) THEN
    RAISE EXCEPTION 'QA_G11_FLOW_A_MEMBERS_SHOULD_BE_BUSY';
  END IF;

  PERFORM public.count_set_session_supervisor(v_session_id,NULL);
  IF (SELECT supervisor_member_id FROM public.count_sessions WHERE id=v_session_id) IS NOT NULL THEN
    RAISE EXCEPTION 'QA_G11_FLOW_A_SUPERVISOR_REMOVE_FAILED';
  END IF;
  SELECT 'count.operation.assignable'=ANY(application_permissions) INTO v_supervisor_available
  FROM public.count_project_member_directory_v2(ARRAY[v_project_id]) WHERE id=v_supervisor_member;
  IF NOT coalesce(v_supervisor_available,false) THEN RAISE EXCEPTION 'QA_G11_SUPERVISOR_DID_NOT_RETURN_AVAILABLE'; END IF;

  PERFORM public.count_rotate_session_member(v_session_id,v_counter_a_member,NULL,'remove',NULL);
  PERFORM public.count_rotate_session_member(v_session_id,v_counter_b_member,NULL,'remove',NULL);
  SELECT count(*) INTO v_paused_count FROM public.count_assignments
  WHERE session_id=v_session_id AND member_id IN (v_counter_a_member,v_counter_b_member) AND status='paused';
  IF v_paused_count<>2 THEN RAISE EXCEPTION 'QA_G11_FLOW_A_COUNTER_REMOVE_EXPECTED_2_PAUSED_GOT_%',v_paused_count; END IF;
  SELECT count(*) INTO v_live_count FROM public.count_assignments
  WHERE session_id=v_session_id AND member_id IN (v_counter_a_member,v_counter_b_member) AND status IN ('assigned','active');
  IF v_live_count<>0 THEN RAISE EXCEPTION 'QA_G11_FLOW_A_OPERATION_STILL_HAS_ACTIVE_COUNTERS'; END IF;
  SELECT 'count.operation.assignable'=ANY(application_permissions) INTO v_counter_a_available
  FROM public.count_project_member_directory_v2(ARRAY[v_project_id]) WHERE id=v_counter_a_member;
  SELECT 'count.operation.assignable'=ANY(application_permissions) INTO v_counter_b_available
  FROM public.count_project_member_directory_v2(ARRAY[v_project_id]) WHERE id=v_counter_b_member;
  IF NOT coalesce(v_counter_a_available,false) OR NOT coalesce(v_counter_b_available,false) THEN
    RAISE EXCEPTION 'QA_G11_COUNTERS_DID_NOT_RETURN_AVAILABLE_AFTER_REMOVE';
  END IF;

  -- Flow B: Users tab.
  PERFORM public.count_set_session_supervisor(v_session_id,v_supervisor_member);
  PERFORM public.count_assign_member_to_session(v_session_id,v_counter_a_member);
  PERFORM public.count_assign_member_to_session(v_session_id,v_counter_b_member);
  SELECT count(*) INTO v_assignment_count FROM public.count_assignments
  WHERE session_id=v_session_id AND status IN ('assigned','active') AND member_id IN (v_counter_a_member,v_counter_b_member);
  IF v_assignment_count<>2 THEN RAISE EXCEPTION 'QA_G11_FLOW_B_REASSIGN_EXPECTED_2_COUNTERS_GOT_%',v_assignment_count; END IF;
  PERFORM public.count_set_session_supervisor(v_session_id,NULL);
  PERFORM public.count_rotate_session_member(v_session_id,v_counter_a_member,NULL,'remove',NULL);
  PERFORM public.count_rotate_session_member(v_session_id,v_counter_b_member,NULL,'remove',NULL);
  SELECT 'count.operation.assignable'=ANY(application_permissions) INTO v_supervisor_available
  FROM public.count_project_member_directory_v2(ARRAY[v_project_id]) WHERE id=v_supervisor_member;
  SELECT 'count.operation.assignable'=ANY(application_permissions) INTO v_counter_a_available
  FROM public.count_project_member_directory_v2(ARRAY[v_project_id]) WHERE id=v_counter_a_member;
  SELECT 'count.operation.assignable'=ANY(application_permissions) INTO v_counter_b_available
  FROM public.count_project_member_directory_v2(ARRAY[v_project_id]) WHERE id=v_counter_b_member;
  IF NOT coalesce(v_supervisor_available,false) OR NOT coalesce(v_counter_a_available,false) OR NOT coalesce(v_counter_b_available,false) THEN
    RAISE EXCEPTION 'QA_G11_FLOW_B_MEMBERS_DID_NOT_RETURN_AVAILABLE';
  END IF;
  RAISE NOTICE 'PASS: Operations Edit and Users tab assignment/removal lifecycle; all three identities returned to available.';
END;
$qa$;
ROLLBACK;
SELECT jsonb_build_object(
 'qa_accounts',(SELECT count(*) FROM public.count_user_accounts WHERE display_name LIKE 'QA_G11%'),
 'qa_members',(SELECT count(*) FROM public.count_members WHERE username LIKE 'qa_g11_%'),
 'qa_sessions',(SELECT count(*) FROM public.count_sessions WHERE name LIKE 'QA_G11_%'),
 'qa_assignments',(SELECT count(*) FROM public.count_assignments WHERE session_id IN (SELECT id FROM public.count_sessions WHERE name LIKE 'QA_G11_%')),
 'qa_entries',(SELECT count(*) FROM public.count_entries WHERE session_id IN (SELECT id FROM public.count_sessions WHERE name LIKE 'QA_G11_%')),
 'qa_supervisor_links',(SELECT count(*) FROM public.count_sessions WHERE name LIKE 'QA_G11_%' AND supervisor_member_id IS NOT NULL)
) AS cleanup_proof;

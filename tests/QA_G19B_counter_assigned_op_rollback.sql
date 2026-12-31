-- QA_G19B_COUNTER_ASSIGNED_OP_ROLLBACK.sql
-- Authenticated Staging proof: Counter membership -> assignment -> operation are readable under RLS.
-- Read-only assertions; transaction rollback leaves zero QA rows and no business data changes.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT
  set_config('request.jwt.claim.sub','d85a1474-888d-4e4e-883b-abe245ba7d7a',true),
  set_config('request.jwt.claim.role','authenticated',true),
  set_config('request.jwt.claims',
    '{"sub":"d85a1474-888d-4e4e-883b-abe245ba7d7a","role":"authenticated","email":"countflow1@rawaea.com"}',true);

DO $qa$
DECLARE
  v_member_id uuid := '4b13d8a1-2f12-4d62-ac8a-d94ff524561a';
  v_project_id uuid := '5086b36c-ee5d-44ae-83e0-50b76c26029a';
  v_session_id uuid := '53f08400-4f28-4b46-b767-ebf04eeeb58d';
  v_membership_count integer;
  v_assignment_count integer;
  v_session_count integer;
BEGIN
  IF auth.uid() IS DISTINCT FROM 'd85a1474-888d-4e4e-883b-abe245ba7d7a'::uuid THEN
    RAISE EXCEPTION 'QA_G19B_AUTH_UID_MISMATCH';
  END IF;

  SELECT count(*) INTO v_membership_count
  FROM public.count_my_project_app_memberships('app.counter.access') m
  WHERE m.id=v_member_id AND m.project_id=v_project_id AND m.status='active';
  IF v_membership_count<>1 THEN
    RAISE EXCEPTION 'QA_G19B_COUNTER_MEMBERSHIP_NOT_VISIBLE: %',v_membership_count;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=v_member_id AND m.user_id=auth.uid() AND m.project_id=v_project_id
      AND m.role='counter' AND m.status='active'
  ) THEN RAISE EXCEPTION 'QA_G19B_COUNTER_MEMBER_NOT_VISIBLE'; END IF;

  SELECT count(*) INTO v_assignment_count
  FROM public.count_assignments a
  WHERE a.project_id=v_project_id AND a.session_id=v_session_id
    AND a.member_id=v_member_id AND a.status IN ('assigned','active');
  IF v_assignment_count<1 THEN
    RAISE EXCEPTION 'QA_G19B_ASSIGNED_OPERATION_NOT_VISIBLE: %',v_assignment_count;
  END IF;

  SELECT count(*) INTO v_session_count
  FROM public.count_sessions s
  WHERE s.id=v_session_id AND s.project_id=v_project_id
    AND s.status IN ('planned','active','paused','review');
  IF v_session_count<>1 THEN
    RAISE EXCEPTION 'QA_G19B_ASSIGNED_SESSION_NOT_VISIBLE: %',v_session_count;
  END IF;

END;
$qa$;
RESET ROLE;

DO $qa$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.count_sessions s
    JOIN public.count_locations branch ON branch.id=s.branch_location_id
    WHERE s.id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
      AND branch.project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
      AND branch.location_type='branch'
  ) THEN RAISE EXCEPTION 'QA_G19B_OPERATION_BRANCH_SCOPE_MISSING'; END IF;
END;
$qa$;

DO $qa$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='count_entries' AND column_name='location_id'
  ) THEN RAISE EXCEPTION 'QA_G19B_G18_LOCATION_ID_CONTRACT_MISSING'; END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='realtime' AND tablename='messages'
      AND policyname='countflow_private_topic_read' AND cmd='SELECT'
  ) THEN RAISE EXCEPTION 'QA_G19B_COUNTER_PRIVATE_TOPIC_POLICY_MISSING'; END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger t
    WHERE t.tgrelid='public.count_assignments'::regclass
      AND t.tgname='countflow_broadcast_changes_trigger' AND t.tgenabled='O'
  ) OR NOT EXISTS (
    SELECT 1 FROM pg_trigger t
    WHERE t.tgrelid='public.count_sessions'::regclass
      AND t.tgname='countflow_broadcast_changes_trigger' AND t.tgenabled='O'
  ) THEN RAISE EXCEPTION 'QA_G19B_MEMBER_REFRESH_BROADCAST_TRIGGER_MISSING'; END IF;
END;
$qa$;

SELECT
  'PASS' AS qa_status,
  0::integer AS qa_g19b_residual_rows,
  (SELECT count(*)::integer FROM public.count_assignments
   WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
     AND session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
     AND member_id='4b13d8a1-2f12-4d62-ac8a-d94ff524561a'
     AND status IN ('assigned','active')) AS visible_counter_assignments,
  (SELECT status FROM public.count_sessions WHERE id='53f08400-4f28-4b46-b767-ebf04eeeb58d') AS session_status;
ROLLBACK;

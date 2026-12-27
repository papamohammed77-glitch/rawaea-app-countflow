-- G16-A D4 — Pending intake records are system-private per Owner decision.
-- Keep both legacy tables and all Owner/Control/Counter policies intact.
DO $g16a_d4$
DECLARE
  v_policy record;
  v_old text := '(counting_private.has_project_permission(project_id, ''app.supervisor.access''::text) AND counting_private.is_assigned_session_supervisor(session_id)) OR ';
  v_changed integer := 0;
  v_new text;
BEGIN
  FOR v_policy IN
    SELECT schemaname,tablename,policyname,qual
    FROM pg_policies
    WHERE schemaname='public'
      AND tablename IN ('count_pending_intakes','count_pending_intake_resolutions')
      AND cmd='SELECT'
  LOOP
    IF position(v_old IN v_policy.qual)=0 THEN
      RAISE EXCEPTION 'G16A_D4_SUPERVISOR_PENDING_POLICY_BRANCH_NOT_FOUND:%',v_policy.policyname;
    END IF;
    v_new:=replace(v_policy.qual,v_old,'');
    EXECUTE format('ALTER POLICY %I ON %I.%I USING (%s)',
      v_policy.policyname,v_policy.schemaname,v_policy.tablename,v_new);
    v_changed:=v_changed+1;
  END LOOP;
  IF v_changed<>2 THEN RAISE EXCEPTION 'G16A_D4_EXPECTED_TWO_PENDING_POLICIES_CHANGED:%',v_changed; END IF;
END;
$g16a_d4$;

DO $verify$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public'
      AND tablename IN ('count_pending_intakes','count_pending_intake_resolutions')
      AND cmd='SELECT'
      AND qual LIKE '%is_assigned_session_supervisor%'
  ) THEN RAISE EXCEPTION 'G16A_D4_SUPERVISOR_PENDING_READ_REMAINS'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public' AND tablename='count_pending_intakes'
      AND cmd='SELECT' AND qual LIKE '%is_platform_owner%'
  ) THEN RAISE EXCEPTION 'G16A_D4_OWNER_PENDING_READ_REMOVED'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public' AND tablename='count_pending_intakes'
      AND cmd='SELECT' AND qual LIKE '%control.read%'
  ) THEN RAISE EXCEPTION 'G16A_D4_CONTROL_PENDING_READ_REMOVED'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public' AND tablename='count_pending_intakes'
      AND cmd='SELECT' AND qual LIKE '%count.entry.create%'
  ) THEN RAISE EXCEPTION 'G16A_D4_COUNTER_PENDING_READ_REMOVED'; END IF;
END;
$verify$;

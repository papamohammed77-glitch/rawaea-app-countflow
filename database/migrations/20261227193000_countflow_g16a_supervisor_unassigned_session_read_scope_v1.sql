-- G16-A: read access to operations that have no assigned Supervisor.
-- Strict write authorization remains on is_assigned_session_supervisor().
CREATE OR REPLACE FUNCTION counting_private.can_read_supervisor_session(p_session_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND EXISTS (
      SELECT 1 FROM public.count_sessions s
      WHERE s.id=p_session_id
        AND (
          counting_private.is_platform_owner()
          OR counting_private.is_assigned_session_supervisor(s.id)
          OR (
            s.supervisor_member_id IS NULL
            AND counting_private.has_project_permission(s.project_id,'app.supervisor.access')
            AND counting_private.is_my_countflow_account_active()
            AND EXISTS (
              SELECT 1
              FROM public.count_members m
              JOIN public.count_roles r
                ON r.id=m.role_id AND r.role_key='supervisor'
               AND r.scope='project' AND r.client_id IS NULL AND r.is_active
              WHERE m.user_id=(SELECT auth.uid())
                AND m.project_id=s.project_id AND m.status='active'
                AND EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=r.id AND rp.permission_code='team.manage')
                AND EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=r.id AND rp.permission_code='operation.read')
            )
          )
        )
    );
$function$;
REVOKE ALL ON FUNCTION counting_private.can_read_supervisor_session(uuid) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION counting_private.can_read_supervisor_session(uuid) TO authenticated;

DO $migration$
DECLARE v_oid oid; v_definition text; v_rewritten text; v_changed integer:=0;
BEGIN
 FOR v_oid IN
  SELECT p.oid FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
  WHERE p.prokind='f' AND (
   (n.nspname='counting_private' AND p.proname IN
    ('can_read_count_session','can_read_count_entry','can_read_count_assignment','supervisor_can_read_counter_presence','can_access_countflow_topic'))
   OR (n.nspname='public' AND p.proname IN ('count_session_heatmap','count_session_kpis','count_operation_member_kpis'))
  )
 LOOP
  v_definition:=pg_get_functiondef(v_oid);
  v_rewritten:=replace(v_definition,'counting_private.is_assigned_session_supervisor(','counting_private.can_read_supervisor_session(');
  IF v_rewritten IS DISTINCT FROM v_definition THEN EXECUTE v_rewritten; v_changed:=v_changed+1; END IF;
 END LOOP;
 IF v_changed<8 THEN RAISE EXCEPTION 'G16A_D3_EXPECTED_READ_FUNCTIONS_NOT_REWRITTEN:%',v_changed; END IF;
END;
$migration$;

DO $policies$
DECLARE v_policy record; v_rewritten text; v_changed integer:=0;
BEGIN
 FOR v_policy IN
  SELECT schemaname,tablename,policyname,qual FROM pg_policies
  WHERE schemaname='public' AND cmd='SELECT'
    AND tablename NOT IN ('count_pending_intakes','count_pending_intake_resolutions')
    AND qual LIKE '%counting_private.is_assigned_session_supervisor(%'
 LOOP
  v_rewritten:=replace(v_policy.qual,'counting_private.is_assigned_session_supervisor(','counting_private.can_read_supervisor_session(');
  EXECUTE format('ALTER POLICY %I ON %I.%I USING (%s)',v_policy.policyname,v_policy.schemaname,v_policy.tablename,v_rewritten);
  v_changed:=v_changed+1;
 END LOOP;
 IF v_changed<6 THEN RAISE EXCEPTION 'G16A_D3_EXPECTED_SELECT_POLICIES_NOT_REWRITTEN:%',v_changed; END IF;
END;
$policies$;

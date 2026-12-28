
-- D3 correction: Supervisor may read only own-assigned or unassigned OPEN sessions.
-- A session assigned to a different Supervisor remains invisible to this Supervisor.
CREATE OR REPLACE FUNCTION counting_private.is_supervisor_session_in_scope(p_session_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
 SELECT (SELECT auth.uid()) IS NOT NULL
  AND EXISTS (
   SELECT 1
   FROM public.count_sessions s
   WHERE s.id=p_session_id
    AND s.status IN ('planned','active','paused','review')
    AND (
     counting_private.is_assigned_session_supervisor(s.id)
     OR (
      s.supervisor_member_id IS NULL
      AND counting_private.has_project_permission(s.project_id,'app.supervisor.access')
      AND counting_private.is_my_countflow_account_active()
      AND EXISTS (
       SELECT 1
       FROM public.count_members m
       JOIN public.count_roles r
         ON r.id=m.role_id
        AND r.role_key='supervisor'
        AND r.scope='project'
        AND r.client_id IS NULL
        AND r.is_active
       WHERE m.user_id=(SELECT auth.uid())
        AND m.project_id=s.project_id
        AND m.status='active'
        AND EXISTS (
         SELECT 1 FROM public.count_role_permissions rp
         WHERE rp.role_id=r.id AND rp.permission_code='team.manage'
        )
        AND EXISTS (
         SELECT 1 FROM public.count_role_permissions rp
         WHERE rp.role_id=r.id AND rp.permission_code='operation.read'
        )
      )
     )
    )
  );
$function$;

REVOKE ALL ON FUNCTION counting_private.is_supervisor_session_in_scope(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION counting_private.is_supervisor_session_in_scope(uuid) TO authenticated,service_role;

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
     OR counting_private.is_supervisor_session_in_scope(s.id)
    )
  );
$function$;

COMMENT ON FUNCTION counting_private.is_supervisor_session_in_scope(uuid)
IS 'D3 Supervisor read scope: only planned/active/paused/review sessions assigned to the current Supervisor or with no Supervisor assigned; another Supervisor''s session is denied.';
COMMENT ON FUNCTION counting_private.can_read_supervisor_session(uuid)
IS 'Supervisor reads only own-assigned or NULL-supervisor OPEN sessions within project scope; platform Owner retains all-status access.';

-- Legacy project/team permission paths must share the same session + Supervisor boundary.
DO $g16a_resume_d3_scope$
DECLARE
 v_signature text;
 v_def text;
 v_new text;
 v_old_fragment text;
 v_new_fragment text;
 v_policy record;
BEGIN
 FOREACH v_signature IN ARRAY ARRAY[
  'counting_private.can_read_count_session(uuid)',
  'counting_private.can_read_count_assignment(uuid,uuid,uuid)',
  'counting_private.can_read_count_presence(uuid,uuid,uuid)',
  'counting_private.can_read_count_entry(uuid)',
  'counting_private.can_read_count_entry(uuid,uuid,uuid,uuid)',
  'counting_private.can_access_countflow_topic(text)',
  'public.count_operation_member_kpis(uuid)',
  'public.count_session_heatmap(uuid)',
  'public.count_session_kpis(uuid)'
 ] LOOP
  SELECT pg_get_functiondef(v_signature::regprocedure) INTO v_def;
  v_new:=replace(
   v_def,
   'counting_private.is_open_count_session(',
   'counting_private.is_supervisor_session_in_scope('
  );
  IF v_new=v_def THEN
   RAISE EXCEPTION 'G16A_RESUME_D3_EXPECTED_OPEN_SCOPE_FRAGMENT_MISSING:%',v_signature;
  END IF;

  IF v_signature='counting_private.can_access_countflow_topic(text)' THEN
   v_old_fragment := $old$NOT counting_private.has_project_permission(m.project_id,'app.supervisor.access')
                AND (
                  counting_private.is_supervisor(m.project_id)
                  OR counting_private.is_auditor(m.project_id)
                )$old$;
   v_new_fragment := $new$NOT counting_private.has_project_permission(m.project_id,'app.supervisor.access')
                AND (
                  (
                    counting_private.is_supervisor(m.project_id)
                    AND counting_private.supervisor_can_read_member(m.project_id,m.id)
                  )
                  OR (
                    counting_private.is_auditor(m.project_id)
                    AND NOT counting_private.is_supervisor(m.project_id)
                  )
                )$new$;
   IF position(v_old_fragment IN v_new)=0 THEN
    RAISE EXCEPTION 'G16A_RESUME_D3_MEMBER_TOPIC_FRAGMENT_MISSING';
   END IF;
   v_new:=replace(v_new,v_old_fragment,v_new_fragment);
  END IF;
  EXECUTE v_new;
 END LOOP;

 -- Every policy that combined project Supervisor status with the old status-only
 -- open predicate now checks assignment to the current Supervisor or NULL supervisor.
 FOR v_policy IN
  SELECT schemaname,tablename,policyname,qual
  FROM pg_policies
  WHERE cmd='SELECT'
   AND coalesce(qual,'') LIKE '%counting_private.is_supervisor%'
   AND coalesce(qual,'') LIKE '%counting_private.is_open_count_session%'
 LOOP
  v_new:=replace(
   v_policy.qual,
   'counting_private.is_open_count_session(',
   'counting_private.is_supervisor_session_in_scope('
  );
  IF v_new<>v_policy.qual THEN
   EXECUTE format(
    'ALTER POLICY %I ON %I.%I USING (%s)',
    v_policy.policyname,v_policy.schemaname,v_policy.tablename,v_new
   );
  END IF;
 END LOOP;
END;
$g16a_resume_d3_scope$;

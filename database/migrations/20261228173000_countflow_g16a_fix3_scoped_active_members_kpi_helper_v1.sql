-- G16-A-FIX-3 follow-up: count active Team members through a tightly scoped SECURITY DEFINER helper.
-- count_session_kpis remains SECURITY INVOKER. This helper repeats its operation authorization guard
-- and returns only one aggregate, avoiding broad RLS bypass for the KPI function.
BEGIN;

CREATE OR REPLACE FUNCTION counting_private.count_session_active_members_impl(p_session_id uuid)
RETURNS bigint
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project uuid;
  v_count bigint;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT s.project_id
    INTO v_project
  FROM public.count_sessions s
  WHERE s.id=p_session_id;

  IF v_project IS NULL OR NOT (
    counting_private.is_platform_owner()
    OR counting_private.can_read_supervisor_session(p_session_id)
    OR (
      NOT counting_private.has_project_permission(v_project,'app.supervisor.access')
      AND (
        (counting_private.is_supervisor(v_project)
         AND counting_private.is_supervisor_session_in_scope(p_session_id))
        OR
        (counting_private.is_auditor(v_project)
         AND NOT counting_private.is_supervisor(v_project))
      )
    )
  ) THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND_OR_FORBIDDEN';
  END IF;

  SELECT count(DISTINCT a.member_id)::bigint
    INTO v_count
  FROM public.count_assignments a
  JOIN public.count_members m
    ON m.id=a.member_id
   AND m.project_id=a.project_id
  JOIN public.count_roles r
    ON r.id=m.role_id
   AND r.is_active
   AND r.scope='project'
  JOIN public.count_role_permissions rp
    ON rp.role_id=r.id
   AND rp.permission_code='count.entry.create'
  WHERE a.project_id=v_project
    AND a.session_id=p_session_id
    AND a.status IN ('assigned','active','paused','done')
    AND NOT EXISTS (
      SELECT 1
      FROM public.count_session_team_members removed_snapshot
      WHERE removed_snapshot.assignment_id=a.id
        AND removed_snapshot.status='removed'
    )
    AND m.status='active'
    AND r.role_key IS DISTINCT FROM 'supervisor';

  RETURN coalesce(v_count,0);
END;
$function$;

REVOKE ALL ON FUNCTION counting_private.count_session_active_members_impl(uuid) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION counting_private.count_session_active_members_impl(uuid) TO authenticated;

DO $replace_kpi$
DECLARE
  v_definition text;
  v_old text := $old$    'active_members',(
      SELECT count(DISTINCT a.member_id)::bigint
      FROM public.count_assignments a
      JOIN public.count_members m
        ON m.id=a.member_id AND m.project_id=a.project_id
      JOIN public.count_roles r
        ON r.id=m.role_id AND r.is_active AND r.scope='project'
      JOIN public.count_role_permissions rp
        ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
      WHERE a.project_id=v_project
        AND a.session_id=p_session_id
        AND a.status IN ('assigned','active','paused','done')
        AND NOT EXISTS (
          SELECT 1
          FROM public.count_session_team_members removed_snapshot
          WHERE removed_snapshot.assignment_id=a.id
            AND removed_snapshot.status='removed'
        )
        AND m.status='active'
        AND r.role_key IS DISTINCT FROM 'supervisor'
    ),$old$;
  v_new text := $new$    'active_members',counting_private.count_session_active_members_impl(p_session_id),$new$;
  v_kpi_oid oid := 'public.count_session_kpis(uuid)'::regprocedure;
  v_helper_oid oid := 'counting_private.count_session_active_members_impl(uuid)'::regprocedure;
BEGIN
  SELECT pg_get_functiondef(v_kpi_oid) INTO v_definition;
  IF position(v_new in v_definition)>0 THEN
    RAISE EXCEPTION 'G16A3_KPI_HELPER_ALREADY_WIRED';
  END IF;
  IF position(v_old in v_definition)=0 THEN
    RAISE EXCEPTION 'G16A3_KPI_ACTIVE_MEMBERS_SOURCE_NOT_FOUND';
  END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  IF NOT (SELECT prosecdef FROM pg_proc WHERE oid=v_helper_oid) THEN
    RAISE EXCEPTION 'G16A3_ACTIVE_MEMBERS_HELPER_NOT_SECURITY_DEFINER';
  END IF;
  IF has_function_privilege('anon',v_helper_oid,'EXECUTE')
     OR NOT has_function_privilege('authenticated',v_helper_oid,'EXECUTE') THEN
    RAISE EXCEPTION 'G16A3_ACTIVE_MEMBERS_HELPER_ACL_INVALID';
  END IF;
  SELECT pg_get_functiondef(v_kpi_oid) INTO v_definition;
  IF position(v_new in v_definition)=0 THEN
    RAISE EXCEPTION 'G16A3_KPI_HELPER_WIRING_FAILED';
  END IF;
  IF (SELECT prosecdef FROM pg_proc WHERE oid=v_kpi_oid) THEN
    RAISE EXCEPTION 'G16A3_KPI_SHOULD_REMAIN_SECURITY_INVOKER';
  END IF;
END;
$replace_kpi$;

COMMIT;
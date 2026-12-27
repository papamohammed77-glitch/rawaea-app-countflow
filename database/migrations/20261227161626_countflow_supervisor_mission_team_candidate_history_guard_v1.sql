-- G15: do not offer a Counter with preserved paused assignment history as a
-- whole-operation mission-team candidate. The Add path creates a NULL-scope
-- assignment; the overlap guard correctly rejects that when child-scope
-- assignment history is retained. This candidate filter prevents a misleading
-- selectable result while preserving every historical assignment row.
-- No table, column, index, trigger, RLS policy, or public RPC ACL changes.

CREATE OR REPLACE FUNCTION counting_private.count_mission_team_candidates_impl(p_session_id uuid)
 RETURNS TABLE(user_id uuid, display_name text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT s.project_id,s.status
    INTO v_project_id,v_session_status
  FROM public.count_sessions s
  WHERE s.id=p_session_id;

  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;
  IF NOT counting_private.is_assigned_session_supervisor(p_session_id) THEN
    RAISE EXCEPTION 'SUPERVISOR_MISSION_ASSIGNMENT_REQUIRED';
  END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;

  RETURN QUERY
  SELECT ua.user_id,ua.display_name
  FROM public.count_user_accounts ua
  JOIN public.count_roles r
    ON r.id=ua.default_role_id
   AND r.role_key='counter'
   AND r.scope='project'
   AND r.client_id IS NULL
   AND r.is_system IS TRUE
   AND r.is_active IS TRUE
  JOIN public.count_role_permissions rp
    ON rp.role_id=r.id
   AND rp.permission_code='count.entry.create'
  JOIN public.count_role_permissions counter_app
    ON counter_app.role_id=r.id
   AND counter_app.permission_code='app.counter.access'
  LEFT JOIN public.count_members target_member
    ON target_member.user_id=ua.user_id
   AND target_member.project_id=v_project_id
  WHERE ua.status='active'
    AND counting_private.is_countflow_account_active(ua.user_id)
    AND NOT counting_private.is_platform_owner_actor(ua.user_id)
    AND (
      target_member.id IS NULL
      OR (
        target_member.status IN ('active','paused')
        AND target_member.role_id=r.id
      )
    )
    AND NOT EXISTS (
      SELECT 1
      FROM public.count_assignments a
      JOIN public.count_members assigned_member
        ON assigned_member.id=a.member_id
       AND assigned_member.project_id=a.project_id
      WHERE a.session_id=p_session_id
        AND a.project_id=v_project_id
        AND assigned_member.user_id=ua.user_id
        AND a.status IN ('assigned','active','paused','done')
    )
    AND NOT EXISTS (
      SELECT 1
      FROM public.count_assignments a
      JOIN public.count_sessions other_session ON other_session.id=a.session_id
      JOIN public.count_members assigned_member ON assigned_member.id=a.member_id AND assigned_member.project_id=a.project_id
      WHERE assigned_member.user_id=ua.user_id
        AND other_session.status IN ('planned','active','paused','review')
        AND a.status IN ('assigned','active')
    )
    AND NOT EXISTS (
      SELECT 1
      FROM public.count_sessions other_session
      JOIN public.count_members assigned_supervisor ON assigned_supervisor.id=other_session.supervisor_member_id
      WHERE assigned_supervisor.user_id=ua.user_id
        AND other_session.status IN ('planned','active','paused','review')
    )
    AND NOT EXISTS (
      SELECT 1
      FROM public.count_recount_tasks rt
      JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id
      JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
      WHERE recount_member.user_id=ua.user_id
        AND recount_session.status IN ('planned','active','paused','review')
        AND rt.status IN ('assigned','in_progress','escalated')
    )
  ORDER BY ua.display_name,ua.user_id;
END;
$function$;

DO $verify$
DECLARE
  v_definition text;
BEGIN
  SELECT pg_get_functiondef(
    'counting_private.count_mission_team_candidates_impl(uuid)'::regprocedure
  ) INTO v_definition;

  IF position($expected$a.status IN ('assigned','active','paused','done')$expected$ in v_definition)=0 THEN
    RAISE EXCEPTION 'G15_PAUSED_MISSION_HISTORY_FILTER_NOT_INSTALLED';
  END IF;
  IF NOT (
    SELECT prosecdef
    FROM pg_proc
    WHERE oid='counting_private.count_mission_team_candidates_impl(uuid)'::regprocedure
  ) THEN
    RAISE EXCEPTION 'G15_MISSION_CANDIDATE_SECURITY_BOUNDARY_CHANGED';
  END IF;
  IF NOT has_function_privilege(
    'authenticated',
    'public.count_mission_team_candidates(uuid)'::regprocedure,
    'EXECUTE'
  ) THEN
    RAISE EXCEPTION 'G15_PUBLIC_MISSION_CANDIDATE_GRANT_MISSING';
  END IF;
END;
$verify$;

-- CountFlow: separate account activity, project membership, operation assignment and removal.
-- Account status lives in count_user_accounts (active / paused).
-- Membership status lives in count_members (active / paused / legacy removed); only active memberships can be newly assigned.
-- Removing a user from an operation pauses the assignment row and retains history; it does not reactivate or mutate membership.
-- An operation availability candidate requires active account + active project membership + no active assignment on an open operation.
-- This migration replaces existing live function definitions only; no tables, grants, RLS or data rows are changed.

CREATE OR REPLACE FUNCTION public.count_project_member_directory_v2(p_project_ids uuid[])
 RETURNS TABLE(id uuid, project_id uuid, user_id uuid, email text, display_name text, username text, role text, role_id uuid, role_name text, status text, last_seen_at timestamp with time zone, created_at timestamp with time zone, application_permissions text[])
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF p_project_ids IS NULL OR cardinality(p_project_ids)=0 THEN RETURN; END IF;
  IF cardinality(p_project_ids)>2000 THEN RAISE EXCEPTION 'PROJECT_SCOPE_TOO_LARGE'; END IF;
  RETURN QUERY
  SELECT
    m.id,m.project_id,m.user_id,lower(u.email::text),m.display_name,m.username,
    m.role,m.role_id,r.name,
    CASE WHEN counting_private.is_countflow_account_active(m.user_id) THEN m.status ELSE 'paused' END,
    m.last_seen_at,m.created_at,
    COALESCE(
      array_agg(DISTINCT rp.permission_code)
        FILTER (
          WHERE m.status='active'
            AND counting_private.is_countflow_account_active(m.user_id)
            AND (rp.permission_code LIKE 'app.%'
              OR rp.permission_code IN ('operation.read','operation.manage','team.read','team.manage','control.read'))
        ),
      ARRAY[]::text[]
    )
    || CASE
      WHEN m.status='active'
        AND counting_private.is_countflow_account_active(m.user_id)
        AND NOT EXISTS (
          SELECT 1
          FROM public.count_assignments a
          JOIN public.count_sessions s ON s.id=a.session_id
          JOIN public.count_members assigned_member ON assigned_member.id=a.member_id
          WHERE assigned_member.user_id=m.user_id
            AND s.status IN ('planned','active','paused','review')
            AND a.status IN ('assigned','active')
        )
        AND NOT EXISTS (
          SELECT 1
          FROM public.count_sessions s
          JOIN public.count_members assigned_supervisor ON assigned_supervisor.id=s.supervisor_member_id
          WHERE assigned_supervisor.user_id=m.user_id
            AND s.status IN ('planned','active','paused','review')
        )
        AND NOT EXISTS (
          SELECT 1 FROM public.count_recount_tasks rt
          JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id
          JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
          WHERE recount_member.user_id=m.user_id
            AND recount_session.status IN ('planned','active','paused','review')
            AND rt.status IN ('assigned','in_progress','escalated')
        )
      THEN ARRAY['count.operation.assignable']::text[]
      ELSE ARRAY[]::text[]
    END
  FROM public.count_members m
  JOIN public.count_projects p ON p.id=m.project_id
  JOIN auth.users u ON u.id=m.user_id
  LEFT JOIN public.count_roles r ON r.id=m.role_id
  LEFT JOIN public.count_role_permissions rp ON rp.role_id=r.id
  WHERE m.project_id=ANY(p_project_ids)
    AND NOT counting_private.is_platform_owner_actor(m.user_id)
    AND (
      counting_private.is_platform_owner()
      OR counting_private.has_project_permission(m.project_id,'team.read')
      OR counting_private.has_project_permission(m.project_id,'team.manage')
      OR (
        p.client_id IS NOT NULL
        AND (
          counting_private.has_client_permission(p.client_id,'client.members.read')
          OR counting_private.has_client_permission(p.client_id,'role.manage')
        )
      )
    )
  GROUP BY m.id,m.project_id,m.user_id,u.email,m.display_name,m.username,
    m.role,m.role_id,r.name,m.status,m.last_seen_at,m.created_at
  ORDER BY m.created_at DESC,m.id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_assign_member_to_session(p_session_id uuid, p_member_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid; v_session_status text; v_member_status text; v_member_user_id uuid;
  v_existing_id uuid; v_existing_status text;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
  IF v_project_id IS NULL THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE'; END IF;
  IF NOT counting_private.has_project_permission(v_project_id,'team.manage')
     OR NOT counting_private.has_project_permission(v_project_id,'operation.manage') THEN
    RAISE EXCEPTION 'TEAM_AND_OPERATION_MANAGE_PERMISSION_REQUIRED';
  END IF;
  SELECT m.status,m.user_id INTO v_member_status,v_member_user_id
  FROM public.count_members m
  WHERE m.id=p_member_id AND m.project_id=v_project_id FOR UPDATE;
  IF v_member_status IS DISTINCT FROM 'active' OR v_member_user_id IS NULL
     OR NOT counting_private.is_countflow_account_active(v_member_user_id)
     OR counting_private.is_platform_owner_actor(v_member_user_id)
     OR NOT EXISTS (
       SELECT 1 FROM public.count_members m
       JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project' AND r.role_key='counter'
       JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
       JOIN public.count_role_permissions counter_app ON counter_app.role_id=r.id AND counter_app.permission_code='app.counter.access'
       WHERE m.id=p_member_id AND m.project_id=v_project_id AND m.status='active'
     ) THEN RAISE EXCEPTION 'SESSION_MEMBER_NOT_COUNT_CAPABLE'; END IF;

  PERFORM 1 FROM auth.users u WHERE u.id=v_member_user_id FOR UPDATE;
  IF EXISTS (
    SELECT 1 FROM public.count_assignments a
    JOIN public.count_sessions s ON s.id=a.session_id
    JOIN public.count_members m ON m.id=a.member_id
    WHERE m.user_id=v_member_user_id AND s.id<>p_session_id
      AND s.status IN ('planned','active','paused','review')
      AND a.status IN ('assigned','active')
  ) OR EXISTS (
    SELECT 1 FROM public.count_sessions s
    JOIN public.count_members sm ON sm.id=s.supervisor_member_id
    WHERE sm.user_id=v_member_user_id AND s.id<>p_session_id
      AND s.status IN ('planned','active','paused','review')
  ) OR EXISTS (
      SELECT 1 FROM public.count_recount_tasks rt
      JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id
      JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
      WHERE recount_member.user_id=v_member_user_id AND rt.session_id<>p_session_id
        AND recount_session.status IN ('planned','active','paused','review')
        AND rt.status IN ('assigned','in_progress','escalated')
    ) THEN RAISE EXCEPTION 'SESSION_MEMBER_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION'; END IF;
  IF EXISTS (
    SELECT 1 FROM public.count_sessions s
    JOIN public.count_members sm ON sm.id=s.supervisor_member_id
    WHERE s.id=p_session_id AND sm.user_id=v_member_user_id
  ) THEN RAISE EXCEPTION 'SESSION_MEMBER_IS_ALREADY_SUPERVISOR'; END IF;
  IF EXISTS (
    SELECT 1 FROM public.count_session_team_members stm
    JOIN public.count_session_teams st ON st.id=stm.session_team_id
    WHERE st.session_id=p_session_id AND st.project_id=v_project_id AND st.status='active'
      AND stm.member_id=p_member_id AND stm.status IN ('assigned','active','paused')
  ) THEN RAISE EXCEPTION 'SESSION_MEMBER_ALREADY_ASSIGNED_VIA_TEAM'; END IF;
  SELECT a.id,a.status INTO v_existing_id,v_existing_status
  FROM public.count_assignments a
  WHERE a.session_id=p_session_id AND a.member_id=p_member_id AND a.location_id IS NULL FOR UPDATE;
  IF v_existing_id IS NOT NULL THEN
    IF v_existing_status IN ('assigned','active') THEN
      RETURN jsonb_build_object('assignment_id',v_existing_id,'status',v_existing_status,'already_assigned',true);
    END IF;
    IF v_existing_status='done' THEN RAISE EXCEPTION 'SESSION_MEMBER_ASSIGNMENT_ALREADY_COMPLETED'; END IF;
    IF EXISTS (SELECT 1 FROM public.count_session_team_members stm
      WHERE stm.assignment_id=v_existing_id AND stm.assignment_origin='team_created') THEN
      RAISE EXCEPTION 'TEAM_OWNED_ASSIGNMENT_MUST_BE_REASSIGNED_THROUGH_TEAM';
    END IF;
    UPDATE public.count_assignments SET status='assigned' WHERE id=v_existing_id;
    RETURN jsonb_build_object('assignment_id',v_existing_id,'status','assigned','reactivated',true);
  END IF;
  INSERT INTO public.count_assignments(session_id,member_id,location_id,status)
  VALUES(p_session_id,p_member_id,NULL,'assigned') RETURNING id INTO v_existing_id;
  RETURN jsonb_build_object('assignment_id',v_existing_id,'status','assigned','already_assigned',false);
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_set_session_supervisor(p_session_id uuid, p_supervisor_member_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_actor_is_owner boolean;
  v_actor_is_admin boolean;
  v_supervisor_user_id uuid;
  v_previous_supervisor_member_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT s.project_id,s.status,s.supervisor_member_id
  INTO v_project_id,v_session_status,v_previous_supervisor_member_id
  FROM public.count_sessions s
  WHERE s.id=p_session_id
  FOR UPDATE;

  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;

  v_actor_is_owner:=counting_private.is_platform_owner();

  v_actor_is_admin:=
    NOT counting_private.has_project_permission(v_project_id,'app.supervisor.access')
    AND counting_private.has_project_permission(v_project_id,'app.admin.access')
    AND counting_private.has_project_permission(v_project_id,'team.manage')
    AND counting_private.has_project_permission(v_project_id,'operation.manage');

  IF NOT v_actor_is_owner AND NOT v_actor_is_admin THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_OR_OPERATION_ADMIN_REQUIRED'
      USING ERRCODE='42501';
  END IF;

  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;

  IF p_supervisor_member_id IS NOT NULL THEN
    SELECT m.user_id
    INTO v_supervisor_user_id
    FROM public.count_members m
    JOIN public.count_roles r ON r.id=m.role_id
    JOIN public.count_projects p ON p.id=m.project_id
    WHERE m.id=p_supervisor_member_id
      AND m.project_id=v_project_id
      AND m.status='active'
      AND r.role_key='supervisor'
      AND r.scope='project'
      AND r.is_active IS TRUE
      AND (r.client_id IS NULL OR r.client_id=p.client_id)
      AND EXISTS (
        SELECT 1 FROM public.count_role_permissions rp
        WHERE rp.role_id=r.id AND rp.permission_code='app.supervisor.access'
      )
      AND EXISTS (
        SELECT 1 FROM public.count_role_permissions rp
        WHERE rp.role_id=r.id AND rp.permission_code='team.manage'
      )
      AND EXISTS (
        SELECT 1 FROM public.count_role_permissions rp
        WHERE rp.role_id=r.id AND rp.permission_code='operation.read'
      )
    FOR UPDATE OF m;

    IF v_supervisor_user_id IS NULL
       OR NOT counting_private.is_countflow_account_active(v_supervisor_user_id)
       OR counting_private.is_platform_owner_actor(v_supervisor_user_id) THEN
      RAISE EXCEPTION 'TARGET_MEMBER_IS_NOT_AN_ACTIVE_SUPERVISOR';
    END IF;

    PERFORM 1 FROM auth.users u WHERE u.id=v_supervisor_user_id FOR UPDATE;
    IF EXISTS (
      SELECT 1 FROM public.count_sessions s
      JOIN public.count_members sm ON sm.id=s.supervisor_member_id
      WHERE sm.user_id=v_supervisor_user_id AND s.id<>p_session_id
        AND s.status IN ('planned','active','paused','review')
    ) OR EXISTS (
      SELECT 1 FROM public.count_assignments a
      JOIN public.count_sessions s ON s.id=a.session_id
      JOIN public.count_members m ON m.id=a.member_id
      WHERE m.user_id=v_supervisor_user_id AND s.id<>p_session_id
        AND s.status IN ('planned','active','paused','review')
        AND a.status IN ('assigned','active')
    ) OR EXISTS (
      SELECT 1 FROM public.count_recount_tasks rt
      JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id
      JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
      WHERE recount_member.user_id=v_supervisor_user_id AND rt.session_id<>p_session_id
        AND recount_session.status IN ('planned','active','paused','review')
        AND rt.status IN ('assigned','in_progress','escalated')
    ) THEN RAISE EXCEPTION 'TARGET_SUPERVISOR_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION'; END IF;
    IF EXISTS (
      SELECT 1 FROM public.count_assignments a
      JOIN public.count_members m ON m.id=a.member_id
      WHERE a.session_id=p_session_id AND m.user_id=v_supervisor_user_id
        AND a.status IN ('assigned','active')
    ) THEN RAISE EXCEPTION 'TARGET_SUPERVISOR_ALREADY_ASSIGNED_AS_COUNTER_IN_SESSION'; END IF;
  END IF;

  UPDATE public.count_sessions s
  SET supervisor_member_id=p_supervisor_member_id
  WHERE s.id=p_session_id
    AND s.project_id=v_project_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'SESSION_SUPERVISOR_UPDATE_NOT_CONFIRMED';
  END IF;

  RETURN jsonb_build_object(
    'session_id',p_session_id,
    'project_id',v_project_id,
    'previous_supervisor_member_id',v_previous_supervisor_member_id,
    'supervisor_member_id',p_supervisor_member_id,
    'updated',true
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_rotate_session_member(p_session_id uuid, p_member_id uuid, p_location_id uuid, p_action text, p_replacement_member_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_outgoing public.count_assignments%ROWTYPE;
  v_incoming_assignment_id uuid;
  v_incoming_assignment_status text;
  v_incoming_user_id uuid;
  v_session_team_id uuid;
  v_team_id uuid;
  v_snapshot_count integer := 0;
  v_snapshot_status text;
  v_in_team_roster boolean := false;
  v_new_assignment_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF p_action IS NULL OR p_action NOT IN ('pause','resume','replace') THEN RAISE EXCEPTION 'INVALID_ASSIGNMENT_ROTATION_ACTION'; END IF;
  IF (p_action='replace' AND (p_replacement_member_id IS NULL OR p_replacement_member_id=p_member_id))
     OR (p_action<>'replace' AND p_replacement_member_id IS NOT NULL) THEN RAISE EXCEPTION 'INVALID_ASSIGNMENT_REPLACEMENT'; END IF;

  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
  IF v_project_id IS NULL THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE'; END IF;
  IF NOT (counting_private.is_assigned_session_supervisor(p_session_id) OR (NOT counting_private.has_project_permission(v_project_id,'app.supervisor.access') AND counting_private.has_project_permission(v_project_id,'team.manage') AND counting_private.has_project_permission(v_project_id,'operation.manage'))) THEN
    RAISE EXCEPTION 'TEAM_AND_OPERATION_MANAGE_PERMISSION_REQUIRED';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_members m WHERE m.id=p_member_id AND m.project_id=v_project_id) THEN
    RAISE EXCEPTION 'OUTGOING_MEMBER_NOT_FOUND_IN_PROJECT';
  END IF;
  IF p_location_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.count_locations l WHERE l.id=p_location_id AND l.project_id=v_project_id
  ) THEN RAISE EXCEPTION 'ASSIGNMENT_LOCATION_NOT_FOUND_IN_PROJECT'; END IF;

  SELECT a.* INTO v_outgoing
  FROM public.count_assignments a
  WHERE a.session_id=p_session_id AND a.project_id=v_project_id
    AND a.member_id=p_member_id AND a.location_id IS NOT DISTINCT FROM p_location_id
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'OUTGOING_ASSIGNMENT_NOT_FOUND'; END IF;

  IF p_action='pause' THEN
    IF v_outgoing.status NOT IN ('assigned','active') THEN RAISE EXCEPTION 'ASSIGNMENT_NOT_ACTIVE_FOR_PAUSE'; END IF;
    UPDATE public.count_assignments SET status='paused' WHERE id=v_outgoing.id;
    UPDATE public.count_session_team_members SET status='paused'
    WHERE assignment_id=v_outgoing.id AND status IN ('assigned','active');
    RETURN jsonb_build_object('session_id',p_session_id,'member_id',p_member_id,'assignment_id',v_outgoing.id,
      'action','pause','assignment_status','paused','count_history_preserved',true);
  END IF;

  IF p_action='resume' THEN
    IF v_outgoing.status<>'paused' THEN RAISE EXCEPTION 'ASSIGNMENT_NOT_PAUSED'; END IF;
    IF NOT EXISTS (
      SELECT 1 FROM public.count_members m
      JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
      JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
      JOIN public.count_role_permissions counter_app ON counter_app.role_id=r.id AND counter_app.permission_code='app.counter.access'
      WHERE m.id=p_member_id AND m.project_id=v_project_id AND m.status='active'
        AND r.role_key='counter'
        AND counting_private.is_countflow_account_active(m.user_id)
        AND NOT counting_private.is_platform_owner_actor(m.user_id)
    ) THEN RAISE EXCEPTION 'RESUMED_MEMBER_MUST_BE_ACTIVE_AND_COUNT_CAPABLE'; END IF;
    SELECT m.user_id INTO v_incoming_user_id FROM public.count_members m
    WHERE m.id=p_member_id AND m.project_id=v_project_id FOR UPDATE;
    PERFORM 1 FROM auth.users u WHERE u.id=v_incoming_user_id FOR UPDATE;
    IF EXISTS (
      SELECT 1 FROM public.count_assignments a
      JOIN public.count_sessions s ON s.id=a.session_id
      JOIN public.count_members m ON m.id=a.member_id
      WHERE m.user_id=v_incoming_user_id AND s.id<>p_session_id
        AND s.status IN ('planned','active','paused','review')
        AND a.status IN ('assigned','active')
    ) OR EXISTS (
      SELECT 1 FROM public.count_sessions s
      JOIN public.count_members sm ON sm.id=s.supervisor_member_id
      WHERE sm.user_id=v_incoming_user_id AND s.id<>p_session_id
        AND s.status IN ('planned','active','paused','review')
    ) OR EXISTS (
      SELECT 1 FROM public.count_recount_tasks rt
      JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id
      JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
      WHERE recount_member.user_id=v_incoming_user_id AND rt.session_id<>p_session_id
        AND recount_session.status IN ('planned','active','paused','review')
        AND rt.status IN ('assigned','in_progress','escalated')
    ) THEN RAISE EXCEPTION 'RESUMED_MEMBER_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION'; END IF;
    IF EXISTS (
      SELECT 1 FROM public.count_sessions s
      JOIN public.count_members sm ON sm.id=s.supervisor_member_id
      WHERE s.id=p_session_id AND sm.user_id=v_incoming_user_id
    ) THEN RAISE EXCEPTION 'RESUMED_MEMBER_IS_SESSION_SUPERVISOR'; END IF;
    IF EXISTS (
      SELECT 1 FROM public.count_session_team_members stm
      WHERE stm.assignment_id=v_outgoing.id AND stm.status IN ('done','removed')
    ) THEN RAISE EXCEPTION 'TEAM_SNAPSHOT_NOT_RESUMABLE'; END IF;
    UPDATE public.count_assignments SET status='assigned',assigned_at=now() WHERE id=v_outgoing.id;
    UPDATE public.count_session_team_members SET status='assigned',removed_at=NULL
    WHERE assignment_id=v_outgoing.id AND status='paused';
    RETURN jsonb_build_object('session_id',p_session_id,'member_id',p_member_id,'assignment_id',v_outgoing.id,
      'action','resume','assignment_status','assigned','count_history_preserved',true);
  END IF;

  IF v_outgoing.status NOT IN ('assigned','active') THEN RAISE EXCEPTION 'OUTGOING_ASSIGNMENT_NOT_ACTIVE_FOR_REPLACEMENT'; END IF;
  SELECT m.user_id INTO v_incoming_user_id
  FROM public.count_members m
  JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
  JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
  JOIN public.count_role_permissions counter_app ON counter_app.role_id=r.id AND counter_app.permission_code='app.counter.access'
  WHERE m.id=p_replacement_member_id AND m.project_id=v_project_id AND m.status='active'
    AND r.role_key='counter'
    AND counting_private.is_countflow_account_active(m.user_id)
    AND NOT counting_private.is_platform_owner_actor(m.user_id)
  FOR UPDATE OF m;
  IF v_incoming_user_id IS NULL THEN RAISE EXCEPTION 'REPLACEMENT_MEMBER_MUST_BE_ACTIVE_AND_COUNT_CAPABLE'; END IF;

  PERFORM 1 FROM auth.users u WHERE u.id=v_incoming_user_id FOR UPDATE;
  IF EXISTS (
    SELECT 1 FROM public.count_assignments a
    JOIN public.count_sessions s ON s.id=a.session_id
    JOIN public.count_members m ON m.id=a.member_id
    WHERE m.user_id=v_incoming_user_id AND s.id<>p_session_id
      AND s.status IN ('planned','active','paused','review')
      AND a.status IN ('assigned','active')
  ) OR EXISTS (
    SELECT 1 FROM public.count_sessions s
    JOIN public.count_members sm ON sm.id=s.supervisor_member_id
    WHERE sm.user_id=v_incoming_user_id AND s.id<>p_session_id
      AND s.status IN ('planned','active','paused','review')
  ) OR EXISTS (
      SELECT 1 FROM public.count_recount_tasks rt
      JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id
      JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
      WHERE recount_member.user_id=v_incoming_user_id AND rt.session_id<>p_session_id
        AND recount_session.status IN ('planned','active','paused','review')
        AND rt.status IN ('assigned','in_progress','escalated')
    ) THEN RAISE EXCEPTION 'REPLACEMENT_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION'; END IF;
  IF EXISTS (
    SELECT 1 FROM public.count_sessions s
    JOIN public.count_members sm ON sm.id=s.supervisor_member_id
    WHERE s.id=p_session_id AND sm.user_id=v_incoming_user_id
  ) THEN RAISE EXCEPTION 'REPLACEMENT_IS_SESSION_SUPERVISOR'; END IF;

  SELECT a.id,a.status INTO v_incoming_assignment_id,v_incoming_assignment_status
  FROM public.count_assignments a
  WHERE a.session_id=p_session_id AND a.project_id=v_project_id
    AND a.member_id=p_replacement_member_id AND a.location_id IS NOT DISTINCT FROM p_location_id
  FOR UPDATE;
  IF v_incoming_assignment_status IN ('assigned','active','done') THEN
    RAISE EXCEPTION 'REPLACEMENT_ALREADY_ASSIGNED_IN_THIS_SCOPE';
  END IF;
  IF p_location_id IS NULL THEN
    IF EXISTS (SELECT 1 FROM public.count_assignments a WHERE a.session_id=p_session_id AND a.project_id=v_project_id
      AND a.member_id=p_replacement_member_id AND a.status IN ('assigned','active','done')) THEN
      RAISE EXCEPTION 'REPLACEMENT_HAS_OVERLAPPING_OPERATION_ASSIGNMENT';
    END IF;
  ELSE
    IF EXISTS (SELECT 1 FROM public.count_assignments a WHERE a.session_id=p_session_id AND a.project_id=v_project_id
      AND a.member_id=p_replacement_member_id AND a.location_id IS NULL AND a.status IN ('assigned','active','done')) THEN
      RAISE EXCEPTION 'REPLACEMENT_HAS_OVERLAPPING_OPERATION_ASSIGNMENT';
    END IF;
  END IF;

  SELECT count(*) INTO v_snapshot_count
  FROM public.count_session_team_members stm
  JOIN public.count_session_teams st ON st.id=stm.session_team_id AND st.project_id=stm.project_id
  WHERE stm.project_id=v_project_id AND stm.assignment_id=v_outgoing.id
    AND st.session_id=p_session_id AND st.status='active' AND stm.status IN ('assigned','active');
  IF v_snapshot_count>1 THEN RAISE EXCEPTION 'OUTGOING_MEMBER_HAS_AMBIGUOUS_TEAM_SNAPSHOTS';
  ELSIF v_snapshot_count=1 THEN
    SELECT stm.session_team_id,st.team_id INTO v_session_team_id,v_team_id
    FROM public.count_session_team_members stm
    JOIN public.count_session_teams st ON st.id=stm.session_team_id AND st.project_id=stm.project_id
    WHERE stm.project_id=v_project_id AND stm.assignment_id=v_outgoing.id
      AND st.session_id=p_session_id AND st.status='active' AND stm.status IN ('assigned','active')
    LIMIT 1;

    IF EXISTS (
      SELECT 1 FROM public.count_session_team_members other_member
      JOIN public.count_session_teams other_team ON other_team.id=other_member.session_team_id
      WHERE other_team.session_id=p_session_id AND other_team.project_id=v_project_id AND other_team.status='active'
        AND other_member.member_id=p_replacement_member_id
        AND other_member.status IN ('assigned','active','paused')
        AND other_member.session_team_id<>v_session_team_id
    ) THEN RAISE EXCEPTION 'REPLACEMENT_ALREADY_BELONGS_TO_ANOTHER_OPERATION_TEAM'; END IF;

    SELECT stm.status INTO v_snapshot_status
    FROM public.count_session_team_members stm
    WHERE stm.session_team_id=v_session_team_id AND stm.member_id=p_replacement_member_id
    FOR UPDATE;
    IF v_snapshot_status IS NOT NULL AND v_snapshot_status<>'paused' THEN
      RAISE EXCEPTION 'REPLACEMENT_ALREADY_EXISTS_IN_TEAM_SNAPSHOT';
    END IF;
    SELECT EXISTS (
      SELECT 1 FROM public.count_team_members tm
      WHERE tm.team_id=v_team_id AND tm.project_id=v_project_id
        AND tm.member_id=p_replacement_member_id AND tm.status='active'
    ) INTO v_in_team_roster;
  END IF;

  UPDATE public.count_assignments SET status='paused' WHERE id=v_outgoing.id;
  UPDATE public.count_session_team_members SET status='paused'
  WHERE assignment_id=v_outgoing.id AND status IN ('assigned','active');

  INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status,assigned_at)
  VALUES (v_project_id,p_session_id,p_replacement_member_id,p_location_id,'assigned',now())
  ON CONFLICT (session_id,member_id,location_id)
  DO UPDATE SET status='assigned',assigned_at=now()
  RETURNING id INTO v_new_assignment_id;

  IF v_session_team_id IS NOT NULL AND v_in_team_roster THEN
    IF v_snapshot_status='paused' THEN
      UPDATE public.count_session_team_members
      SET assignment_id=v_new_assignment_id,assignment_origin='team_created',status='assigned',removed_at=NULL
      WHERE session_team_id=v_session_team_id AND member_id=p_replacement_member_id;
    ELSE
      INSERT INTO public.count_session_team_members(project_id,session_team_id,member_id,assignment_id,
        assignment_origin,status,removed_at)
      VALUES (v_project_id,v_session_team_id,p_replacement_member_id,v_new_assignment_id,'team_created','assigned',NULL);
    END IF;
  END IF;

  RETURN jsonb_build_object('session_id',p_session_id,'outgoing_member_id',p_member_id,
    'incoming_member_id',p_replacement_member_id,'outgoing_assignment_id',v_outgoing.id,
    'incoming_assignment_id',v_new_assignment_id,'location_id',p_location_id,'action','replace',
    'outgoing_status','paused','incoming_status','assigned','count_history_preserved',true);
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_team_add_members(p_team_id uuid, p_member_ids uuid[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_project_id uuid; v_valid_count integer; v_input_count integer;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  SELECT project_id INTO v_project_id FROM public.count_teams
  WHERE id=p_team_id AND status='active' FOR UPDATE;
  IF v_project_id IS NULL THEN RAISE EXCEPTION 'ACTIVE_TEAM_NOT_FOUND'; END IF;
  IF NOT counting_private.has_project_permission(v_project_id,'team.manage') THEN
    RAISE EXCEPTION 'TEAM_MANAGE_PERMISSION_REQUIRED';
  END IF;
  v_input_count:=coalesce(cardinality(p_member_ids),0);
  IF v_input_count<1 OR v_input_count>500 THEN RAISE EXCEPTION 'INVALID_TEAM_MEMBER_BATCH_SIZE'; END IF;
  SELECT count(DISTINCT x) INTO v_valid_count
  FROM unnest(p_member_ids) AS x
  JOIN public.count_members m ON m.id=x
  JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
  JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
  JOIN public.count_role_permissions counter_app ON counter_app.role_id=r.id AND counter_app.permission_code='app.counter.access'
  WHERE m.project_id=v_project_id AND m.status='active'
    AND r.role_key='counter'
    AND counting_private.is_countflow_account_active(m.user_id)
    AND NOT counting_private.is_platform_owner_actor(m.user_id);
  IF v_valid_count<>(SELECT count(DISTINCT x) FROM unnest(p_member_ids) AS x) THEN
    RAISE EXCEPTION 'TEAM_MEMBERS_MUST_BE_ACTIVE_COUNT_CAPABLE_IN_SAME_PROJECT';
  END IF;
  INSERT INTO public.count_team_members(project_id,team_id,member_id,team_role,status,added_by)
  SELECT v_project_id,p_team_id,x,'member','active',(SELECT auth.uid())
  FROM (SELECT DISTINCT unnest(p_member_ids) AS x) selected
  ON CONFLICT(team_id,member_id)
  DO UPDATE SET status='active',team_role='member',updated_at=now(),added_by=EXCLUDED.added_by;
  RETURN jsonb_build_object('team_id',p_team_id,'added_or_reactivated',v_valid_count);
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.count_team_assign_to_session_impl(p_team_id uuid, p_session_id uuid, p_allow_create_permission boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_team_status text;
  v_session_team_id uuid;
  v_member record;
  v_assignment_id uuid;
  v_assignment_status text;
  v_assignment_origin text;
  v_previous_origin text;
  v_member_count integer := 0;
  v_created_count integer := 0;
  v_reused_count integer := 0;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT s.project_id, s.status INTO v_project_id, v_session_status
  FROM public.count_sessions s
  WHERE s.id = p_session_id
  FOR UPDATE;

  IF v_project_id IS NULL THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;

  SELECT t.status INTO v_team_status
  FROM public.count_teams t
  WHERE t.id = p_team_id AND t.project_id = v_project_id
  FOR UPDATE;

  IF v_team_status IS NULL THEN RAISE EXCEPTION 'TEAM_NOT_FOUND_IN_PROJECT'; END IF;
  IF v_team_status <> 'active' THEN RAISE EXCEPTION 'TEAM_NOT_ACTIVE'; END IF;
  IF EXISTS (
    SELECT 1
    FROM public.count_team_members tm
    JOIN public.count_members m ON m.id = tm.member_id AND m.project_id = tm.project_id
    LEFT JOIN public.count_roles r ON r.id = m.role_id AND r.is_active AND r.scope = 'project'
    LEFT JOIN public.count_role_permissions rp
      ON rp.role_id = r.id AND rp.permission_code = 'count.entry.create'
    LEFT JOIN public.count_role_permissions counter_app
      ON counter_app.role_id = r.id AND counter_app.permission_code = 'app.counter.access'
    WHERE tm.team_id = p_team_id AND tm.project_id = v_project_id
      AND tm.status = 'active' AND m.status='active'
      AND counting_private.is_countflow_account_active(m.user_id)
      AND (r.id IS NULL OR rp.role_id IS NULL OR counter_app.role_id IS NULL OR r.role_key IS DISTINCT FROM 'counter')
  ) THEN
    RAISE EXCEPTION 'TEAM_MEMBER_COUNT_PERMISSION_REQUIRED';
  END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;
  IF NOT counting_private.has_project_permission(v_project_id, 'team.manage') THEN
    RAISE EXCEPTION 'TEAM_MANAGE_PERMISSION_REQUIRED';
  END IF;
  IF p_allow_create_permission THEN
    IF NOT (
      counting_private.has_project_permission(v_project_id, 'operation.manage')
      OR counting_private.has_project_permission(v_project_id, 'operation.create')
    ) THEN
      RAISE EXCEPTION 'OPERATION_MANAGE_PERMISSION_REQUIRED';
    END IF;
  ELSIF NOT counting_private.has_project_permission(v_project_id, 'operation.manage') THEN
    RAISE EXCEPTION 'OPERATION_MANAGE_PERMISSION_REQUIRED';
  END IF;

  INSERT INTO public.count_session_teams(project_id, session_id, team_id, status, assigned_by, removed_at)
  VALUES (v_project_id, p_session_id, p_team_id, 'active', (SELECT auth.uid()), NULL)
  ON CONFLICT (session_id, team_id)
  DO UPDATE SET status = 'active', assigned_by = EXCLUDED.assigned_by,
                updated_at = now(), removed_at = NULL
  RETURNING id INTO v_session_team_id;

  FOR v_member IN
    SELECT tm.member_id, m.user_id
    FROM public.count_team_members tm
    JOIN public.count_members m
      ON m.id = tm.member_id AND m.project_id = tm.project_id
    WHERE tm.team_id = p_team_id
      AND tm.project_id = v_project_id
      AND tm.status = 'active'
      AND m.status='active'
      AND counting_private.is_countflow_account_active(m.user_id)
      AND NOT counting_private.is_platform_owner_actor(m.user_id)
    ORDER BY m.user_id, tm.member_id
    FOR UPDATE OF m
  LOOP
    v_member_count := v_member_count + 1;
    PERFORM 1 FROM auth.users u WHERE u.id=v_member.user_id FOR UPDATE;
    IF EXISTS (
      SELECT 1 FROM public.count_assignments a
      JOIN public.count_sessions s ON s.id=a.session_id
      JOIN public.count_members m ON m.id=a.member_id
      WHERE m.user_id=v_member.user_id AND s.id<>p_session_id
        AND s.status IN ('planned','active','paused','review')
        AND a.status IN ('assigned','active')
    ) OR EXISTS (
      SELECT 1 FROM public.count_sessions s
      JOIN public.count_members sm ON sm.id=s.supervisor_member_id
      WHERE sm.user_id=v_member.user_id AND s.id<>p_session_id
        AND s.status IN ('planned','active','paused','review')
    ) OR EXISTS (
      SELECT 1 FROM public.count_recount_tasks rt
      JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id
      JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
      WHERE recount_member.user_id=v_member.user_id AND rt.session_id<>p_session_id
        AND recount_session.status IN ('planned','active','paused','review')
        AND rt.status IN ('assigned','in_progress','escalated')
    ) THEN RAISE EXCEPTION 'TEAM_MEMBER_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION:%',v_member.member_id; END IF;
    IF EXISTS (
      SELECT 1 FROM public.count_sessions s
      JOIN public.count_members sm ON sm.id=s.supervisor_member_id
      WHERE s.id=p_session_id AND sm.user_id=v_member.user_id
    ) THEN RAISE EXCEPTION 'TEAM_MEMBER_IS_SESSION_SUPERVISOR:%',v_member.member_id; END IF;

    IF EXISTS (
      SELECT 1
      FROM public.count_session_teams other_team
      JOIN public.count_session_team_members other_member
        ON other_member.session_team_id = other_team.id
      WHERE other_team.session_id = p_session_id
        AND other_team.project_id = v_project_id
        AND other_team.status = 'active'
        AND other_team.id <> v_session_team_id
        AND other_member.member_id = v_member.member_id
        AND other_member.status IN ('assigned','active','paused')
    ) THEN
      RAISE EXCEPTION 'TEAM_MEMBER_ALREADY_ASSIGNED_TO_ANOTHER_TEAM:%', v_member.member_id;
    END IF;

    SELECT stm.assignment_origin INTO v_previous_origin
    FROM public.count_session_team_members stm
    WHERE stm.session_team_id = v_session_team_id
      AND stm.member_id = v_member.member_id;

    SELECT a.id, a.status INTO v_assignment_id, v_assignment_status
    FROM public.count_assignments a
    WHERE a.session_id = p_session_id
      AND a.member_id = v_member.member_id
      AND a.location_id IS NULL
    FOR UPDATE;

    IF v_assignment_id IS NULL THEN
      IF EXISTS (
        SELECT 1 FROM public.count_assignments a
        WHERE a.session_id = p_session_id
          AND a.member_id = v_member.member_id
      ) THEN
        RAISE EXCEPTION 'TEAM_MEMBER_HAS_LOCATION_SCOPED_ASSIGNMENT:%', v_member.member_id;
      END IF;

      INSERT INTO public.count_assignments(session_id, member_id, location_id, status)
      VALUES (p_session_id, v_member.member_id, NULL, 'assigned')
      RETURNING id INTO v_assignment_id;
      v_assignment_status := 'assigned';
      v_assignment_origin := 'team_created';
      v_created_count := v_created_count + 1;
    ELSE
      IF v_assignment_status = 'done' THEN
        RAISE EXCEPTION 'TEAM_MEMBER_ALREADY_COMPLETED_THIS_SESSION:%', v_member.member_id;
      END IF;
      IF v_assignment_status = 'paused' THEN
        IF v_previous_origin IS DISTINCT FROM 'team_created' THEN
          RAISE EXCEPTION 'TEAM_MEMBER_ASSIGNMENT_PAUSED:%', v_member.member_id;
        END IF;
        UPDATE public.count_assignments
        SET status = 'assigned'
        WHERE id = v_assignment_id;
        v_assignment_status := 'assigned';
      END IF;
      v_assignment_origin := CASE
        WHEN v_previous_origin = 'team_created' THEN 'team_created'
        ELSE 'preexisting'
      END;
      v_reused_count := v_reused_count + 1;
    END IF;

    INSERT INTO public.count_session_team_members(
      project_id, session_team_id, member_id, assignment_id, assignment_origin, status, removed_at
    )
    VALUES (
      v_project_id, v_session_team_id, v_member.member_id, v_assignment_id,
      v_assignment_origin, v_assignment_status, NULL
    )
    ON CONFLICT (session_team_id, member_id)
    DO UPDATE SET assignment_id = EXCLUDED.assignment_id,
                  assignment_origin = EXCLUDED.assignment_origin,
                  status = EXCLUDED.status,
                  removed_at = NULL;
  END LOOP;

  IF v_member_count = 0 THEN RAISE EXCEPTION 'TEAM_HAS_NO_ACTIVE_MEMBERS'; END IF;

  RETURN jsonb_build_object(
    'team_id', p_team_id,
    'session_id', p_session_id,
    'session_team_id', v_session_team_id,
    'member_count', v_member_count,
    'created_assignments', v_created_count,
    'reused_assignments', v_reused_count
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_project_count_capable_members(p_project_id uuid)
 RETURNS TABLE(id uuid, display_name text, username text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  IF counting_private.has_project_permission(p_project_id,'app.supervisor.access') THEN
    IF NOT EXISTS (
      SELECT 1
      FROM public.count_sessions s
      WHERE s.project_id=p_project_id
        AND counting_private.is_assigned_session_supervisor(s.id)
    ) THEN
      RAISE EXCEPTION 'SUPERVISOR_OPERATION_ASSIGNMENT_REQUIRED';
    END IF;
  ELSIF NOT counting_private.has_project_permission(p_project_id,'team.read')
     AND NOT counting_private.has_project_permission(p_project_id,'team.manage') THEN
    RAISE EXCEPTION 'TEAM_READ_PERMISSION_REQUIRED';
  END IF;

  RETURN QUERY
  SELECT m.id,m.display_name,m.username
  FROM public.count_members m
  JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
  JOIN public.count_role_permissions rp
    ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
  JOIN public.count_role_permissions counter_app
    ON counter_app.role_id=r.id AND counter_app.permission_code='app.counter.access'
  WHERE m.project_id=p_project_id
    AND m.status='active'
    AND r.role_key='counter'
    AND counting_private.is_countflow_account_active(m.user_id)
    AND counting_private.is_countflow_account_active(m.user_id)
    AND NOT counting_private.is_platform_owner_actor(m.user_id)
    AND NOT EXISTS (
      SELECT 1 FROM public.count_assignments a
      JOIN public.count_sessions other_session ON other_session.id=a.session_id
      JOIN public.count_members assigned_member ON assigned_member.id=a.member_id AND assigned_member.project_id=a.project_id
      WHERE assigned_member.user_id=m.user_id
        AND other_session.status IN ('planned','active','paused','review')
        AND a.status IN ('assigned','active')
    )
    AND NOT EXISTS (
      SELECT 1 FROM public.count_sessions other_session
      JOIN public.count_members assigned_supervisor ON assigned_supervisor.id=other_session.supervisor_member_id
      WHERE assigned_supervisor.user_id=m.user_id
        AND other_session.status IN ('planned','active','paused','review')
    )
    AND NOT EXISTS (
      SELECT 1 FROM public.count_recount_tasks rt
      JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id
      JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
      WHERE recount_member.user_id=m.user_id
        AND recount_session.status IN ('planned','active','paused','review')
        AND rt.status IN ('assigned','in_progress','escalated')
    )
  ORDER BY m.display_name,m.id;
END;
$function$;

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
        target_member.status='active'
        AND target_member.role_id=r.id
      )
    )
    AND NOT EXISTS (
      SELECT 1 FROM public.count_assignments a
      JOIN public.count_members assigned_member ON assigned_member.id=a.member_id AND assigned_member.project_id=a.project_id
      WHERE a.session_id=p_session_id AND a.project_id=v_project_id AND assigned_member.user_id=ua.user_id
        AND a.status IN ('assigned','active','done')
    )
    AND NOT EXISTS (
      SELECT 1 FROM public.count_assignments a
      JOIN public.count_sessions other_session ON other_session.id=a.session_id
      JOIN public.count_members assigned_member ON assigned_member.id=a.member_id AND assigned_member.project_id=a.project_id
      WHERE assigned_member.user_id=ua.user_id
        AND other_session.status IN ('planned','active','paused','review') AND a.status IN ('assigned','active')
    )
    AND NOT EXISTS (
      SELECT 1 FROM public.count_sessions other_session
      JOIN public.count_members assigned_supervisor ON assigned_supervisor.id=other_session.supervisor_member_id
      WHERE assigned_supervisor.user_id=ua.user_id
        AND other_session.status IN ('planned','active','paused','review')
    )
    AND NOT EXISTS (
      SELECT 1 FROM public.count_recount_tasks rt
      JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id
      JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
      WHERE recount_member.user_id=ua.user_id
        AND recount_session.status IN ('planned','active','paused','review')
        AND rt.status IN ('assigned','in_progress','escalated')
    )
  ORDER BY ua.display_name,ua.user_id;
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.count_mission_team_add_impl(p_session_id uuid, p_user_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_operation_root uuid;
  v_display_name text;
  v_counter_role_id uuid;
  v_member_id uuid;
  v_member_status text;
  v_member_role_id uuid;
  v_username text;
  v_assignment_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT s.project_id,s.status,coalesce(s.site_location_id,s.branch_location_id)
    INTO v_project_id,v_session_status,v_operation_root
  FROM public.count_sessions s
  WHERE s.id=p_session_id
  FOR UPDATE;

  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;
  IF NOT counting_private.is_assigned_session_supervisor(p_session_id) THEN
    RAISE EXCEPTION 'SUPERVISOR_MISSION_ASSIGNMENT_REQUIRED';
  END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;
  IF v_operation_root IS NULL THEN
    RAISE EXCEPTION 'SESSION_OPERATION_ROOT_REQUIRED';
  END IF;

  SELECT ua.display_name,r.id
    INTO v_display_name,v_counter_role_id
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
  WHERE ua.user_id=p_user_id
    AND ua.status='active'
    AND counting_private.is_countflow_account_active(ua.user_id)
    AND NOT counting_private.is_platform_owner_actor(ua.user_id)
  FOR UPDATE OF ua;

  IF v_counter_role_id IS NULL THEN
    RAISE EXCEPTION 'ACTIVE_PLATFORM_COUNTER_ACCOUNT_REQUIRED';
  END IF;

  SELECT m.id,m.status,m.role_id,m.username
    INTO v_member_id,v_member_status,v_member_role_id,v_username
  FROM public.count_members m
  WHERE m.project_id=v_project_id
    AND m.user_id=p_user_id
  FOR UPDATE;

  IF v_member_id IS NOT NULL THEN
    IF v_member_status IS DISTINCT FROM 'active' THEN
      RAISE EXCEPTION 'TARGET_PROJECT_COUNTER_MEMBERSHIP_NOT_AVAILABLE';
    END IF;
    IF v_member_role_id IS DISTINCT FROM v_counter_role_id THEN
      RAISE EXCEPTION 'TARGET_PROJECT_MEMBERSHIP_IS_NOT_SYSTEM_COUNTER';
    END IF;
  ELSE
    v_username:='counter_'||replace(p_user_id::text,'-','');
    INSERT INTO public.count_members(
      project_id,user_id,display_name,username,role,role_id,status
    )
    VALUES(
      v_project_id,p_user_id,v_display_name,v_username,'counter',v_counter_role_id,'active'
    )
    RETURNING id INTO v_member_id;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.count_assignments a
    WHERE a.session_id=p_session_id AND a.project_id=v_project_id AND a.member_id=v_member_id
      AND a.status IN ('assigned','active','done')
  ) THEN RAISE EXCEPTION 'COUNTER_ALREADY_HAS_ASSIGNMENT_IN_THIS_MISSION'; END IF;

  IF EXISTS (
    SELECT 1 FROM public.count_assignments a
    JOIN public.count_sessions other_session ON other_session.id=a.session_id
    JOIN public.count_members assigned_member ON assigned_member.id=a.member_id AND assigned_member.project_id=a.project_id
    WHERE assigned_member.user_id=p_user_id AND other_session.id<>p_session_id
      AND other_session.status IN ('planned','active','paused','review') AND a.status IN ('assigned','active')
  ) OR EXISTS (
    SELECT 1 FROM public.count_sessions other_session
    JOIN public.count_members assigned_supervisor ON assigned_supervisor.id=other_session.supervisor_member_id
    WHERE assigned_supervisor.user_id=p_user_id AND other_session.status IN ('planned','active','paused','review')
  ) OR EXISTS (
      SELECT 1 FROM public.count_recount_tasks rt
      JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id
      JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
      WHERE recount_member.user_id=p_user_id AND rt.session_id<>p_session_id
        AND recount_session.status IN ('planned','active','paused','review')
        AND rt.status IN ('assigned','in_progress','escalated')
    ) THEN RAISE EXCEPTION 'COUNTER_ALREADY_ASSIGNED_TO_ANOTHER_OPEN_OPERATION'; END IF;

  SELECT a.id INTO v_assignment_id FROM public.count_assignments a
  WHERE a.session_id=p_session_id AND a.project_id=v_project_id AND a.member_id=v_member_id
    AND a.location_id IS NULL AND a.status='paused' FOR UPDATE;
  IF v_assignment_id IS NULL THEN
    INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status,assigned_at)
    VALUES(v_project_id,p_session_id,v_member_id,NULL,'assigned',now()) RETURNING id INTO v_assignment_id;
  ELSE
    UPDATE public.count_assignments SET status='assigned',assigned_at=now() WHERE id=v_assignment_id;
  END IF;
  UPDATE public.count_session_team_members SET status='assigned',removed_at=NULL
  WHERE project_id=v_project_id AND assignment_id=v_assignment_id AND status='paused';

  RETURN jsonb_build_object(
    'session_id',p_session_id,
    'project_id',v_project_id,
    'member_id',v_member_id,
    'user_id',p_user_id,
    'assignment_id',v_assignment_id,
    'display_name',v_display_name,
    'status','assigned',
    'project_membership_created',v_member_status IS NULL,
    'audit_triggers_preserve_history',true
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_assign_recount_task(p_task_id uuid, p_member_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_task public.count_recount_tasks; v_member_user_id uuid;
BEGIN
  SELECT * INTO v_task FROM public.count_recount_tasks WHERE id=p_task_id FOR UPDATE;
  IF NOT FOUND OR NOT counting_private.has_project_permission(v_task.project_id,'team.manage') THEN
    RAISE EXCEPTION 'RECOUNT_TASK_NOT_FOUND_OR_FORBIDDEN';
  END IF;
  IF v_task.status NOT IN ('pending','assigned','escalated') THEN RAISE EXCEPTION 'RECOUNT_TASK_NOT_ASSIGNABLE'; END IF;
  SELECT m.user_id INTO v_member_user_id
  FROM public.count_members m
  JOIN public.count_roles r ON r.id=m.role_id AND r.scope='project' AND r.is_active AND r.role_key='counter'
  JOIN public.count_role_permissions entry_permission ON entry_permission.role_id=r.id AND entry_permission.permission_code='count.entry.create'
  JOIN public.count_role_permissions counter_permission ON counter_permission.role_id=r.id AND counter_permission.permission_code='app.counter.access'
  WHERE m.id=p_member_id AND m.project_id=v_task.project_id
    AND m.status='active'
    AND counting_private.is_countflow_account_active(m.user_id)
    AND NOT counting_private.is_platform_owner_actor(m.user_id)
  FOR UPDATE OF m;
  IF v_member_user_id IS NULL THEN RAISE EXCEPTION 'INVALID_RECOUNT_ASSIGNEE'; END IF;
  IF EXISTS (
    SELECT 1 FROM public.count_assignments a
    JOIN public.count_sessions other_session ON other_session.id=a.session_id
    JOIN public.count_members assigned_member ON assigned_member.id=a.member_id
    WHERE assigned_member.user_id=v_member_user_id AND other_session.id<>v_task.session_id
      AND other_session.status IN ('planned','active','paused','review') AND a.status IN ('assigned','active')
  ) OR EXISTS (
    SELECT 1 FROM public.count_sessions other_session
    JOIN public.count_members assigned_supervisor ON assigned_supervisor.id=other_session.supervisor_member_id
    WHERE assigned_supervisor.user_id=v_member_user_id AND other_session.id<>v_task.session_id
      AND other_session.status IN ('planned','active','paused','review')
  ) OR EXISTS (
    SELECT 1 FROM public.count_recount_tasks other_task
    JOIN public.count_sessions other_session ON other_session.id=other_task.session_id
    JOIN public.count_members other_member ON other_member.id=other_task.assigned_member_id
    WHERE other_member.user_id=v_member_user_id AND other_task.id<>p_task_id
      AND other_session.id<>v_task.session_id AND other_session.status IN ('planned','active','paused','review')
      AND other_task.status IN ('assigned','in_progress','escalated')
  ) THEN RAISE EXCEPTION 'RECOUNT_ASSIGNEE_ALREADY_BUSY'; END IF;
  UPDATE public.count_recount_tasks
  SET assigned_member_id=p_member_id,status='assigned',assigned_at=now(),
      started_at=NULL,completed_at=NULL,reviewed_by=NULL,reviewed_at=NULL,second_count_quantity=NULL
  WHERE id=p_task_id;
  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(v_task.project_id,(SELECT auth.uid()),'recount.assigned','recount_task',p_task_id,
    jsonb_build_object('member_id',p_member_id));
  RETURN jsonb_build_object('task_id',p_task_id,'assigned_member_id',p_member_id,'status','assigned');
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_generate_recount_tasks(p_run_id uuid, p_assigned_member_id uuid DEFAULT NULL::uuid, p_min_variance_percent numeric DEFAULT 0)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_run public.count_reconciliation_runs; v_created integer:=0; v_member_user_id uuid;
BEGIN
  SELECT * INTO v_run FROM public.count_reconciliation_runs WHERE id=p_run_id;
  IF NOT FOUND OR NOT counting_private.has_project_permission(v_run.project_id,'reconciliation.approve') THEN
    RAISE EXCEPTION 'RECONCILIATION_NOT_FOUND_OR_FORBIDDEN';
  END IF;
  IF v_run.status<>'computed' THEN RAISE EXCEPTION 'RECONCILIATION_NOT_COMPUTED'; END IF;
  IF p_min_variance_percent<0 THEN RAISE EXCEPTION 'INVALID_VARIANCE_THRESHOLD'; END IF;
  IF p_assigned_member_id IS NOT NULL AND NOT counting_private.has_project_permission(v_run.project_id,'team.manage') THEN
    RAISE EXCEPTION 'TEAM_MANAGE_PERMISSION_REQUIRED';
  END IF;
  IF p_assigned_member_id IS NOT NULL THEN
    SELECT m.user_id INTO v_member_user_id
    FROM public.count_members m
    JOIN public.count_roles r ON r.id=m.role_id AND r.scope='project' AND r.is_active AND r.role_key='counter'
    JOIN public.count_role_permissions entry_permission ON entry_permission.role_id=r.id AND entry_permission.permission_code='count.entry.create'
    JOIN public.count_role_permissions counter_permission ON counter_permission.role_id=r.id AND counter_permission.permission_code='app.counter.access'
    WHERE m.id=p_assigned_member_id AND m.project_id=v_run.project_id
      AND m.status='active'
      AND counting_private.is_countflow_account_active(m.user_id)
      AND NOT counting_private.is_platform_owner_actor(m.user_id)
    FOR UPDATE OF m;
    IF v_member_user_id IS NULL THEN RAISE EXCEPTION 'INVALID_RECOUNT_ASSIGNEE'; END IF;
    IF EXISTS (
      SELECT 1 FROM public.count_assignments a
      JOIN public.count_sessions other_session ON other_session.id=a.session_id
      JOIN public.count_members assigned_member ON assigned_member.id=a.member_id
      WHERE assigned_member.user_id=v_member_user_id AND other_session.id<>v_run.session_id
        AND other_session.status IN ('planned','active','paused','review') AND a.status IN ('assigned','active')
    ) OR EXISTS (
      SELECT 1 FROM public.count_sessions other_session
      JOIN public.count_members assigned_supervisor ON assigned_supervisor.id=other_session.supervisor_member_id
      WHERE assigned_supervisor.user_id=v_member_user_id AND other_session.id<>v_run.session_id
        AND other_session.status IN ('planned','active','paused','review')
    ) OR EXISTS (
      SELECT 1 FROM public.count_recount_tasks other_task
      JOIN public.count_sessions other_session ON other_session.id=other_task.session_id
      JOIN public.count_members other_member ON other_member.id=other_task.assigned_member_id
      WHERE other_member.user_id=v_member_user_id AND other_session.id<>v_run.session_id
        AND other_session.status IN ('planned','active','paused','review') AND other_task.status IN ('assigned','in_progress','escalated')
    ) THEN RAISE EXCEPTION 'RECOUNT_ASSIGNEE_ALREADY_BUSY'; END IF;
  END IF;
  INSERT INTO public.count_recount_tasks(
    project_id,session_id,reconciliation_line_id,product_id,location_id,
    assigned_member_id,status,reason,first_count_quantity,variance_percent,created_by,assigned_at
  )
  SELECT v_run.project_id,v_run.session_id,l.id,l.product_id,l.location_id,
    p_assigned_member_id,
    CASE WHEN p_assigned_member_id IS NULL THEN 'pending' ELSE 'assigned' END,
    CASE l.result_status
      WHEN 'not_counted' THEN 'Expected item not counted'
      WHEN 'under' THEN 'Count below expected balance'
      WHEN 'over' THEN 'Count above expected balance' END,
    l.counted_quantity,l.variance_percent,(SELECT auth.uid()),
    CASE WHEN p_assigned_member_id IS NULL THEN NULL ELSE now() END
  FROM public.count_reconciliation_lines l
  WHERE l.run_id=p_run_id
    AND l.result_status IN ('not_counted','under','over')
    AND (l.variance_percent IS NULL OR abs(l.variance_percent)>=p_min_variance_percent)
  ON CONFLICT(session_id,reconciliation_line_id) DO NOTHING;
  GET DIAGNOSTICS v_created=ROW_COUNT;
  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(v_run.project_id,(SELECT auth.uid()),'recount.tasks_created','reconciliation_run',p_run_id,
    jsonb_build_object('created',v_created,'assigned_member_id',p_assigned_member_id,
      'minimum_variance_percent',p_min_variance_percent));
  RETURN jsonb_build_object('run_id',p_run_id,'created_tasks',v_created);
END;
$function$;


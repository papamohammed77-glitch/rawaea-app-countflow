-- One account can hold only one open CountFlow operation assignment at a time.
-- Covers Supervisor, direct Counter, team Counter, Counter replacement and Counter resume paths.
-- No table/column/RLS/GRANT changes. Count history and paused assignment records remain intact.
-- auth.users row locking serializes competing assignments across project memberships.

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
    WHERE tm.team_id = p_team_id AND tm.project_id = v_project_id
      AND tm.status = 'active' AND m.status = 'active'
      AND (r.id IS NULL OR rp.role_id IS NULL OR r.role_key='supervisor')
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
      AND m.status = 'active'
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
$function$
;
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
       JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
       JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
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
$function$
;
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
$function$
;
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
      WHERE m.id=p_member_id AND m.project_id=v_project_id AND m.status='active'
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
  WHERE m.id=p_replacement_member_id AND m.project_id=v_project_id AND m.status='active'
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
$function$
;

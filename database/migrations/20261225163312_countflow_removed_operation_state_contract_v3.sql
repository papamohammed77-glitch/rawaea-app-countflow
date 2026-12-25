-- CountFlow semantic boundary:
-- Account: count_user_accounts.status active/paused (نشط/موقوف).
-- Project membership: count_members.status active/paused only.
-- Operation assignment: count_assignments assigned/active = busy; paused = inactive assignment record.
-- Operation removal event: count_session_team_members.status='removed', removed_at populated.
-- Removing from an operation never changes count_user_accounts.status or count_members.status.
-- Reassignment restores the operation snapshot while leaving account status unchanged.
-- No count entries or user/account rows are modified by this migration.

ALTER TABLE public.count_members
  DROP CONSTRAINT count_members_status_check;
ALTER TABLE public.count_members
  ADD CONSTRAINT count_members_status_check
  CHECK (status = ANY (ARRAY['active'::text,'paused'::text]));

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
    UPDATE public.count_session_team_members SET status='assigned',removed_at=NULL
    WHERE assignment_id=v_existing_id AND status IN ('paused','removed');
    RETURN jsonb_build_object('assignment_id',v_existing_id,'status','assigned','reactivated',true,'operation_member_status','assigned');
  END IF;
  INSERT INTO public.count_assignments(session_id,member_id,location_id,status)
  VALUES(p_session_id,p_member_id,NULL,'assigned') RETURNING id INTO v_existing_id;
  RETURN jsonb_build_object('assignment_id',v_existing_id,'status','assigned','already_assigned',false);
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
  IF p_action IS NULL OR p_action NOT IN ('pause','remove','resume','replace') THEN RAISE EXCEPTION 'INVALID_ASSIGNMENT_ROTATION_ACTION'; END IF;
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

  IF p_action IN ('pause','remove') THEN
    IF v_outgoing.status NOT IN ('assigned','active') THEN RAISE EXCEPTION 'ASSIGNMENT_NOT_ACTIVE_FOR_REMOVE'; END IF;
    UPDATE public.count_assignments SET status='paused' WHERE id=v_outgoing.id;
    IF p_action='remove' THEN
      UPDATE public.count_session_team_members
      SET status='removed',removed_at=now()
      WHERE assignment_id=v_outgoing.id AND status IN ('assigned','active','paused');
    ELSE
      UPDATE public.count_session_team_members
      SET status='paused'
      WHERE assignment_id=v_outgoing.id AND status IN ('assigned','active');
    END IF;
    RETURN jsonb_build_object('session_id',p_session_id,'member_id',p_member_id,'assignment_id',v_outgoing.id,
      'action',CASE WHEN p_action='remove' THEN 'remove' ELSE 'pause' END,
      'assignment_status','paused',
      'operation_member_status',CASE WHEN p_action='remove' THEN 'removed' ELSE 'paused' END,
      'account_status_unchanged',true,'project_membership_unchanged',true,'count_history_preserved',true);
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
  UPDATE public.count_session_team_members SET status='removed',removed_at=now()
  WHERE assignment_id=v_outgoing.id AND status IN ('assigned','active','paused');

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
    'outgoing_status','removed','outgoing_assignment_status','paused','incoming_status','assigned',
    'account_status_unchanged',true,'project_membership_unchanged',true,'count_history_preserved',true);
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
  UPDATE public.count_session_team_members stm
  SET assignment_id=v_assignment_id,status='assigned',removed_at=NULL
  FROM public.count_session_teams st
  WHERE stm.session_team_id=st.id AND stm.project_id=v_project_id
    AND st.session_id=p_session_id AND st.status='active'
    AND stm.member_id=v_member_id AND stm.status IN ('paused','removed');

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

CREATE OR REPLACE FUNCTION public.count_update_project_member_role(p_member_id uuid, p_role_id uuid)
 RETURNS TABLE(member_id uuid, project_id uuid, user_id uuid, role_id uuid, role_key text, role_name text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_member_user_id uuid;
  v_old_role_id uuid;
  v_new_role_key text;
  v_new_role_name text;
  v_old_has_supervisor_capability boolean;
  v_new_has_supervisor_capability boolean;
  v_other_supervisors bigint;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT m.project_id,m.user_id,m.role_id
  INTO v_project_id,v_member_user_id,v_old_role_id
  FROM public.count_members m
  WHERE m.id=p_member_id
    AND m.status IN ('active','paused')
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'PROJECT_MEMBER_NOT_FOUND';
  END IF;

  IF v_member_user_id=(SELECT auth.uid()) THEN
    RAISE EXCEPTION 'CANNOT_CHANGE_OWN_PROJECT_ROLE';
  END IF;

  IF NOT public.count_can_assign_project_role(v_project_id,p_role_id) THEN
    RAISE EXCEPTION 'ROLE_ASSIGNMENT_PERMISSION_REQUIRED'
      USING ERRCODE='42501';
  END IF;

  SELECT r.role_key,r.name
  INTO v_new_role_key,v_new_role_name
  FROM public.count_roles r
  WHERE r.id=p_role_id
    AND r.is_active
    AND r.scope='project';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'TARGET_PROJECT_ROLE_NOT_FOUND';
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.count_role_permissions rp
    WHERE rp.role_id=v_old_role_id
      AND rp.permission_code IN (
        'app.admin.access','app.supervisor.access','team.manage','operation.manage'
      )
  ) INTO v_old_has_supervisor_capability;

  SELECT EXISTS (
    SELECT 1 FROM public.count_role_permissions rp
    WHERE rp.role_id=p_role_id
      AND rp.permission_code IN (
        'app.admin.access','app.supervisor.access','team.manage','operation.manage'
      )
  ) INTO v_new_has_supervisor_capability;

  IF v_old_has_supervisor_capability AND NOT v_new_has_supervisor_capability THEN
    SELECT count(*) INTO v_other_supervisors
    FROM public.count_members m
    WHERE m.project_id=v_project_id
      AND m.status='active'
      AND m.id<>p_member_id
      AND EXISTS (
        SELECT 1
        FROM public.count_role_permissions rp
        WHERE rp.role_id=m.role_id
          AND rp.permission_code IN (
            'app.admin.access','app.supervisor.access','team.manage','operation.manage'
          )
      );

    IF v_other_supervisors=0 THEN
      RAISE EXCEPTION 'CANNOT_REMOVE_LAST_ACTIVE_PROJECT_SUPERVISOR';
    END IF;
  END IF;

  UPDATE public.count_members
  SET role=v_new_role_key,
      role_id=p_role_id
  WHERE id=p_member_id
    AND project_id=v_project_id;

  RETURN QUERY
  SELECT m.id,m.project_id,m.user_id,m.role_id,r.role_key,r.name
  FROM public.count_members m
  JOIN public.count_roles r ON r.id=m.role_id
  WHERE m.id=p_member_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_user_directory()
 RETURNS TABLE(user_id uuid, email text, display_name text, role_id uuid, role_key text, role_name text, status text, application_permissions text[], project_assignments jsonb, created_at timestamp with time zone, updated_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  IF NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED' USING ERRCODE='42501';
  END IF;

  RETURN QUERY
  SELECT
    ua.user_id,
    lower(u.email::text),
    ua.display_name,
    ua.default_role_id,
    r.role_key,
    r.name,
    ua.status,
    COALESCE((
      SELECT array_agg(DISTINCT granted.permission_code ORDER BY granted.permission_code)
      FROM public.count_members membership
      JOIN public.count_projects project
        ON project.id = membership.project_id
      JOIN public.count_roles membership_role
        ON membership_role.id = membership.role_id
      JOIN public.count_role_permissions granted
        ON granted.role_id = membership_role.id
      WHERE ua.status = 'active'
        AND membership.user_id = ua.user_id
        AND membership.status = 'active'
        AND membership_role.scope = 'project'
        AND membership_role.is_active
        AND (membership_role.client_id IS NULL OR membership_role.client_id = project.client_id)
        AND granted.permission_code IN (
          'app.admin.access',
          'app.supervisor.access',
          'app.counter.access',
          'app.monitoring.access',
          'operation.read',
          'operation.manage',
          'team.read',
          'team.manage',
          'control.read'
        )
        AND CASE granted.permission_code
          WHEN 'app.supervisor.access' THEN
            EXISTS (
              SELECT 1 FROM public.count_role_permissions dependency
              WHERE dependency.role_id = membership_role.id
                AND dependency.permission_code = 'team.manage'
            )
            AND EXISTS (
              SELECT 1 FROM public.count_role_permissions dependency
              WHERE dependency.role_id = membership_role.id
                AND dependency.permission_code IN ('operation.read','operation.manage')
            )
          WHEN 'app.counter.access' THEN
            EXISTS (
              SELECT 1 FROM public.count_role_permissions dependency
              WHERE dependency.role_id = membership_role.id
                AND dependency.permission_code = 'count.entry.create'
            )
          WHEN 'app.monitoring.access' THEN
            EXISTS (
              SELECT 1 FROM public.count_role_permissions dependency
              WHERE dependency.role_id = membership_role.id
                AND dependency.permission_code = 'control.read'
            )
          ELSE true
        END
    ), ARRAY[]::text[]),
    COALESCE((
      SELECT jsonb_agg(
        jsonb_build_object(
          'project_id', m.project_id,
          'project_name', p.name,
          'project_code', p.code,
          'membership_status', m.status,
          'membership_role_id', m.role_id,
          'membership_role_key', mr.role_key,
          'membership_role_name', mr.name,
          'operation_count', (
            SELECT count(DISTINCT a.session_id)
            FROM public.count_assignments a
            JOIN public.count_sessions s ON s.id = a.session_id
            WHERE a.member_id = m.id
              AND s.project_id = m.project_id
          )
        ) ORDER BY m.created_at DESC, m.id
      )
      FROM public.count_members m
      JOIN public.count_projects p ON p.id = m.project_id
      LEFT JOIN public.count_roles mr ON mr.id = m.role_id
      WHERE m.user_id = ua.user_id
        AND m.status IN ('active','paused')
    ), '[]'::jsonb),
    ua.created_at,
    ua.updated_at
  FROM public.count_user_accounts ua
  JOIN auth.users u ON u.id = ua.user_id
  LEFT JOIN public.count_roles r ON r.id = ua.default_role_id
  GROUP BY
    ua.user_id,u.email,ua.display_name,ua.default_role_id,
    r.role_key,r.name,ua.status,ua.created_at,ua.updated_at
  ORDER BY ua.created_at DESC, lower(u.email::text), ua.user_id;
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.is_project_account_active(p_project_id uuid, p_user_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND (
      counting_private.is_platform_owner()
      OR counting_private.has_project_permission(p_project_id,'team.read')
      OR counting_private.has_project_permission(p_project_id,'team.manage')
      OR EXISTS (
        SELECT 1
        FROM public.count_projects p
        JOIN public.count_client_members cm ON cm.client_id=p.client_id
        JOIN public.count_roles r ON r.id=cm.role_id
        JOIN public.count_role_permissions rp ON rp.role_id=r.id
        WHERE p.id=p_project_id
          AND cm.user_id=(SELECT auth.uid())
          AND cm.status='active' AND r.scope='client' AND r.is_active
          AND rp.permission_code IN ('client.members.read','role.manage')
      )
    )
    AND EXISTS (
      SELECT 1 FROM public.count_members member_row
      WHERE member_row.project_id=p_project_id
        AND member_row.user_id=p_user_id
        AND member_row.status='active'
    )
    AND counting_private.is_countflow_account_active(p_user_id);
$function$;


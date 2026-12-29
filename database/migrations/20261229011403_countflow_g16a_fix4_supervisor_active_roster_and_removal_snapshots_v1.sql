-- G16-A-FIX-4 Phase 2 — unified active roster and durable removal snapshots.

-- Function-only migration. No tables, columns, constraints, indexes or RLS policies changed.

CREATE OR REPLACE FUNCTION counting_private.ensure_session_member_removal_snapshot(p_session_id uuid, p_member_id uuid, p_assignment_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
 v_project_id uuid; v_team_id uuid; v_session_team_id uuid; v_snapshot_id uuid;
 v_assignment_id uuid; v_code text; v_salt integer := 0;
BEGIN
 IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501'; END IF;
 SELECT s.project_id INTO v_project_id FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
 IF v_project_id IS NULL OR NOT EXISTS(SELECT 1 FROM public.count_members m WHERE m.id=p_member_id AND m.project_id=v_project_id)
 THEN RAISE EXCEPTION 'REMOVAL_SNAPSHOT_SCOPE_NOT_FOUND'; END IF;
 v_assignment_id:=p_assignment_id;
 IF v_assignment_id IS NOT NULL AND NOT EXISTS(
   SELECT 1 FROM public.count_assignments a WHERE a.id=v_assignment_id AND a.session_id=p_session_id AND a.project_id=v_project_id AND a.member_id=p_member_id
 ) THEN RAISE EXCEPTION 'REMOVAL_SNAPSHOT_ASSIGNMENT_MISMATCH'; END IF;
 IF v_assignment_id IS NULL THEN
   SELECT a.id INTO v_assignment_id FROM public.count_assignments a
   WHERE a.session_id=p_session_id AND a.project_id=v_project_id AND a.member_id=p_member_id
   ORDER BY a.assigned_at,a.id LIMIT 1;
 END IF;
 SELECT t.id INTO v_team_id FROM public.count_teams t
 WHERE t.project_id=v_project_id AND t.description='[countflow:auto-assignment-history]'
 ORDER BY t.created_at,t.id LIMIT 1 FOR UPDATE;
 IF v_team_id IS NULL THEN
   LOOP
     v_code:='TEAM-'||upper(substr(md5(v_project_id::text||':countflow-auto-assignment-history:'||v_salt::text),1,10));
     EXIT WHEN NOT EXISTS(SELECT 1 FROM public.count_teams t WHERE t.project_id=v_project_id AND t.code=v_code);
     v_salt:=v_salt+1;
   END LOOP;
   INSERT INTO public.count_teams(project_id,code,name,description,status,created_by)
   VALUES(v_project_id,v_code,'سجل إسنادات العمليات (آلي)',
     '[countflow:auto-assignment-history] — archived history container; not an assignable team.','archived',NULL)
   RETURNING id INTO v_team_id;
 END IF;
 SELECT st.id INTO v_session_team_id FROM public.count_session_teams st
 WHERE st.project_id=v_project_id AND st.session_id=p_session_id AND st.team_id=v_team_id FOR UPDATE;
 IF v_session_team_id IS NULL THEN
   INSERT INTO public.count_session_teams(project_id,session_id,team_id,status,assigned_by)
   VALUES(v_project_id,p_session_id,v_team_id,'active',NULL) RETURNING id INTO v_session_team_id;
 ELSE
   UPDATE public.count_session_teams SET status='active',removed_at=NULL,updated_at=now()
   WHERE id=v_session_team_id AND status='removed';
 END IF;
 INSERT INTO public.count_session_team_members(project_id,session_team_id,member_id,assignment_id,assignment_origin,status,removed_at)
 VALUES(v_project_id,v_session_team_id,p_member_id,v_assignment_id,'preexisting','removed',now())
 ON CONFLICT(session_team_id,member_id) DO UPDATE SET
   assignment_id=COALESCE(EXCLUDED.assignment_id,public.count_session_team_members.assignment_id),
   assignment_origin=CASE WHEN public.count_session_team_members.assignment_origin='team_created' THEN 'team_created' ELSE 'preexisting' END,
   status='removed',removed_at=now()
 RETURNING id INTO v_snapshot_id;
 RETURN v_snapshot_id;
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.count_mission_team_remove_impl(p_session_id uuid, p_member_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
 v_project_id uuid; v_session_status text; v_member_role text;
 v_removed_count integer:=0; v_snapshot_count integer:=0; v_assignment_count integer:=0;
BEGIN
 IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
 SELECT s.project_id,s.status INTO v_project_id,v_session_status FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
 IF v_project_id IS NULL THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
 IF NOT counting_private.is_assigned_session_supervisor(p_session_id) THEN RAISE EXCEPTION 'SUPERVISOR_MISSION_ASSIGNMENT_REQUIRED'; END IF;
 IF v_session_status NOT IN ('planned','active','paused','review') THEN RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE'; END IF;
 SELECT r.role_key INTO v_member_role FROM public.count_members m JOIN public.count_roles r ON r.id=m.role_id
 WHERE m.id=p_member_id AND m.project_id=v_project_id FOR UPDATE OF m;
 IF v_member_role IS DISTINCT FROM 'counter' THEN RAISE EXCEPTION 'MISSION_MEMBER_NOT_A_COUNTER'; END IF;
 UPDATE public.count_assignments a SET status='paused'
 WHERE a.session_id=p_session_id AND a.project_id=v_project_id AND a.member_id=p_member_id AND a.status IN ('assigned','active');
 GET DIAGNOSTICS v_removed_count=ROW_COUNT;
 UPDATE public.count_session_team_members stm SET status='removed',removed_at=now()
 FROM public.count_session_teams st
 WHERE st.id=stm.session_team_id AND st.project_id=stm.project_id AND st.session_id=p_session_id AND st.project_id=v_project_id
 AND stm.member_id=p_member_id AND stm.status IN ('assigned','active','paused');
 GET DIAGNOSTICS v_snapshot_count=ROW_COUNT;
 IF v_snapshot_count=0 AND NOT EXISTS(
  SELECT 1 FROM public.count_session_team_members stm JOIN public.count_session_teams st ON st.id=stm.session_team_id AND st.project_id=stm.project_id
  WHERE st.session_id=p_session_id AND st.project_id=v_project_id AND stm.member_id=p_member_id AND stm.status='removed'
 ) THEN
  PERFORM counting_private.ensure_session_member_removal_snapshot(p_session_id,p_member_id,NULL);
  v_snapshot_count:=1;
 END IF;
 SELECT count(*)::integer INTO v_assignment_count FROM public.count_assignments a
 WHERE a.session_id=p_session_id AND a.project_id=v_project_id AND a.member_id=p_member_id AND a.status IN ('assigned','active','paused');
 IF v_assignment_count=0 THEN RAISE EXCEPTION 'MISSION_MEMBER_ASSIGNMENT_NOT_FOUND'; END IF;
 IF v_removed_count=0 AND v_snapshot_count=0 THEN
  RETURN jsonb_build_object('session_id',p_session_id,'project_id',v_project_id,'member_id',p_member_id,
   'removed_assignments',v_assignment_count,'assignment_status','paused','already_removed',true,
   'assignment_history_preserved',true,'member_project_membership_preserved',true,'count_entries_preserved',true,'removal_snapshot_present',true);
 END IF;
 INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
 VALUES(v_project_id,CASE WHEN counting_private.is_platform_owner() THEN NULL ELSE (SELECT auth.uid()) END,
  'operation.counter.removed','session',p_session_id,
  jsonb_build_object('member_id',p_member_id,'removed_assignments',v_assignment_count,
   'active_assignments_paused',v_removed_count,'team_snapshots_removed',v_snapshot_count,
   'assignment_history_preserved',true,'removal_snapshot_present',true));
 RETURN jsonb_build_object('session_id',p_session_id,'project_id',v_project_id,'member_id',p_member_id,
  'removed_assignments',v_assignment_count,'assignment_status','paused','team_snapshots_removed',v_snapshot_count,
  'already_removed',false,'assignment_history_preserved',true,'member_project_membership_preserved',true,
  'count_entries_preserved',true,'audit_log_written',true,'removal_snapshot_present',true);
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.count_session_active_members_impl(p_session_id uuid)
 RETURNS bigint
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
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
      WHERE removed_snapshot.member_id=a.member_id
        AND removed_snapshot.status='removed'
        AND EXISTS(SELECT 1 FROM public.count_session_teams removed_team
          WHERE removed_team.id=removed_snapshot.session_team_id
            AND removed_team.session_id=p_session_id AND removed_team.project_id=v_project)
    )
    AND m.status='active'
    AND r.role_key IS DISTINCT FROM 'supervisor';

  RETURN coalesce(v_count,0);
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
        AND (a.status IN ('assigned','active','done') OR (a.status='paused' AND a.location_id IS NOT NULL AND NOT EXISTS (
        SELECT 1
        FROM public.count_session_team_members removed_snapshot
        WHERE removed_snapshot.member_id=a.member_id
          AND removed_snapshot.status='removed'
          AND EXISTS(SELECT 1 FROM public.count_session_teams removed_team
            WHERE removed_team.id=removed_snapshot.session_team_id
              AND removed_team.session_id=p_session_id AND removed_team.project_id=v_project_id)
      )))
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

CREATE OR REPLACE FUNCTION public.count_mission_team_removed_assignment_ids(p_session_id uuid)
 RETURNS TABLE(assignment_id uuid)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_project_id uuid;
BEGIN
 IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
 SELECT s.project_id INTO v_project_id FROM public.count_sessions s WHERE s.id=p_session_id;
 IF v_project_id IS NULL OR NOT (
  counting_private.can_read_supervisor_session(p_session_id)
  OR counting_private.has_project_permission(v_project_id,'team.read')
  OR counting_private.has_project_permission(v_project_id,'team.manage')
  OR counting_private.has_project_permission(v_project_id,'control.read')
 ) THEN RAISE EXCEPTION 'SESSION_NOT_FOUND_OR_FORBIDDEN'; END IF;
 RETURN QUERY
 SELECT DISTINCT a.id FROM public.count_session_teams st
 JOIN public.count_session_team_members snapshot ON snapshot.session_team_id=st.id AND snapshot.project_id=st.project_id
 JOIN public.count_assignments a ON a.session_id=st.session_id AND a.project_id=st.project_id AND a.member_id=snapshot.member_id
 WHERE st.session_id=p_session_id AND st.project_id=v_project_id AND snapshot.status='removed' AND a.status='paused';
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_mission_team_active_roster(p_session_id uuid)
 RETURNS TABLE(id uuid, user_id uuid, display_name text, username text, role text, status text, last_seen_at timestamp with time zone, created_at timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_project_id uuid;
BEGIN
 IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501'; END IF;
 SELECT s.project_id INTO v_project_id FROM public.count_sessions s WHERE s.id=p_session_id;
 IF v_project_id IS NULL OR NOT (
  counting_private.is_platform_owner()
  OR counting_private.can_read_supervisor_session(p_session_id)
  OR counting_private.has_project_permission(v_project_id,'team.read')
  OR counting_private.has_project_permission(v_project_id,'team.manage')
  OR counting_private.has_project_permission(v_project_id,'control.read')
 ) THEN RAISE EXCEPTION 'SESSION_NOT_FOUND_OR_FORBIDDEN' USING ERRCODE='42501'; END IF;
 RETURN QUERY
 SELECT DISTINCT m.id,m.user_id,m.display_name,m.username,r.role_key::text,m.status,m.last_seen_at,m.created_at
 FROM public.count_assignments a
 JOIN public.count_members m ON m.id=a.member_id AND m.project_id=a.project_id
 JOIN public.count_roles r ON r.id=m.role_id
 WHERE a.project_id=v_project_id AND a.session_id=p_session_id
  AND a.status IN ('assigned','active') AND m.status='active'
  AND r.role_key='counter' AND r.scope='project' AND r.is_active IS TRUE
  AND EXISTS(SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=r.id AND rp.permission_code='count.entry.create')
  AND NOT EXISTS(
   SELECT 1 FROM public.count_session_team_members rs
   JOIN public.count_session_teams rt ON rt.id=rs.session_team_id AND rt.project_id=rs.project_id
   WHERE rt.session_id=p_session_id AND rt.project_id=v_project_id
    AND rs.member_id=m.id AND rs.status='removed'
  )
 ORDER BY m.display_name,m.username;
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
  IF NOT (counting_private.is_platform_owner() OR counting_private.is_assigned_session_supervisor(p_session_id) OR (NOT counting_private.has_project_permission(v_project_id,'app.supervisor.access') AND counting_private.has_project_permission(v_project_id,'team.manage') AND counting_private.has_project_permission(v_project_id,'operation.manage'))) THEN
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
      UPDATE public.count_session_team_members stm
      SET status='removed',removed_at=now()
      FROM public.count_session_teams st
      WHERE st.id=stm.session_team_id AND st.project_id=stm.project_id
        AND st.session_id=p_session_id AND st.project_id=v_project_id
        AND stm.member_id=p_member_id AND stm.status IN ('assigned','active','paused');
      GET DIAGNOSTICS v_snapshot_count=ROW_COUNT;
      IF v_snapshot_count=0 AND NOT EXISTS(
        SELECT 1 FROM public.count_session_team_members stm JOIN public.count_session_teams st ON st.id=stm.session_team_id
        WHERE st.session_id=p_session_id AND st.project_id=v_project_id AND stm.member_id=p_member_id AND stm.status='removed'
      ) THEN
        PERFORM counting_private.ensure_session_member_removal_snapshot(p_session_id,p_member_id,v_outgoing.id);
        v_snapshot_count:=1;
      END IF;
    ELSE
      UPDATE public.count_session_team_members
      SET status='paused'
      WHERE assignment_id=v_outgoing.id AND status IN ('assigned','active');
    END IF;
    RETURN jsonb_build_object('session_id',p_session_id,'member_id',p_member_id,'assignment_id',v_outgoing.id,
      'action',CASE WHEN p_action='remove' THEN 'remove' ELSE 'pause' END,
      'assignment_status','paused',
      'operation_member_status',CASE WHEN p_action='remove' THEN 'removed' ELSE 'paused' END,
      'removal_snapshot_present',p_action='remove',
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
      WHERE stm.assignment_id=v_outgoing.id
        AND (stm.status='done' OR (stm.status='removed' AND stm.assignment_origin='team_created'))
    ) THEN RAISE EXCEPTION 'TEAM_SNAPSHOT_NOT_RESUMABLE'; END IF;
    UPDATE public.count_assignments SET status='assigned',assigned_at=now() WHERE id=v_outgoing.id;
    UPDATE public.count_session_team_members SET status='assigned',removed_at=NULL
    WHERE assignment_id=v_outgoing.id AND status='paused';
    UPDATE public.count_session_team_members stm
    SET status='assigned',removed_at=NULL,assignment_id=v_outgoing.id
    FROM public.count_session_teams st
    WHERE st.id=stm.session_team_id AND st.session_id=p_session_id
      AND st.project_id=v_project_id AND stm.member_id=p_member_id
      AND stm.assignment_origin='preexisting' AND stm.status='removed';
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

CREATE OR REPLACE FUNCTION public.count_assign_member_to_session(p_session_id uuid, p_member_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_member_status text;
  v_member_user_id uuid;
  v_existing_id uuid;
  v_existing_status text;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501'; END IF;
  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
  IF v_project_id IS NULL THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE'; END IF;
  IF NOT (
    counting_private.is_platform_owner()
    OR counting_private.is_assigned_session_supervisor(p_session_id)
    OR (
      NOT counting_private.has_project_permission(v_project_id,'app.supervisor.access')
      AND counting_private.has_project_permission(v_project_id,'team.manage')
      AND counting_private.has_project_permission(v_project_id,'operation.manage')
    )
  ) THEN
    RAISE EXCEPTION 'TEAM_AND_OPERATION_MANAGE_PERMISSION_REQUIRED' USING ERRCODE='42501';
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
    UPDATE public.count_session_team_members stm
    SET status='assigned',removed_at=NULL,assignment_id=v_existing_id
    FROM public.count_session_teams st
    WHERE st.id=stm.session_team_id AND st.session_id=p_session_id
      AND st.project_id=v_project_id AND stm.member_id=p_member_id
      AND stm.assignment_origin='preexisting' AND stm.status='removed';
    RETURN jsonb_build_object('assignment_id',v_existing_id,'status','assigned','reactivated',true,'operation_member_status','assigned');
  END IF;
  INSERT INTO public.count_assignments(session_id,member_id,location_id,status)
  VALUES(p_session_id,p_member_id,NULL,'assigned') RETURNING id INTO v_existing_id;
  RETURN jsonb_build_object('assignment_id',v_existing_id,'status','assigned','already_assigned',false);
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_release_member_from_project_operations(p_project_id uuid, p_member_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_member_user_id uuid;
  v_member_status text;
  v_assignments_released integer := 0;
  v_operation_members_removed integer := 0;
  v_supervisor_links_removed integer := 0;
  v_recount_tasks_released integer := 0;
  v_account_status text := 'active';
  v_other_open_work boolean := false;
  v_session_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  IF p_project_id IS NULL OR p_member_id IS NULL THEN
    RAISE EXCEPTION 'PROJECT_AND_MEMBER_REQUIRED';
  END IF;

  IF NOT public.count_can_manage_project_members(p_project_id) THEN
    RAISE EXCEPTION 'TEAM_MANAGE_PERMISSION_REQUIRED'
      USING ERRCODE='42501';
  END IF;

  SELECT m.user_id,m.status
  INTO v_member_user_id,v_member_status
  FROM public.count_members m
  WHERE m.id=p_member_id
    AND m.project_id=p_project_id
  FOR UPDATE;

  IF v_member_user_id IS NULL THEN
    RAISE EXCEPTION 'MEMBER_NOT_FOUND';
  END IF;
  IF counting_private.is_platform_owner_actor(v_member_user_id) THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_PROTECTED';
  END IF;
  IF v_member_user_id=(SELECT auth.uid()) THEN
    RAISE EXCEPTION 'CANNOT_RELEASE_OWN_ASSIGNMENTS';
  END IF;
  IF v_member_status NOT IN ('active','paused') THEN
    RAISE EXCEPTION 'PROJECT_MEMBERSHIP_NOT_AVAILABLE';
  END IF;

  -- Serialize changes against the member's project operations.
  PERFORM 1
  FROM public.count_sessions s
  WHERE s.project_id=p_project_id
    AND s.status IN ('planned','active','paused','review')
    AND (
      s.supervisor_member_id=p_member_id
      OR EXISTS (
        SELECT 1 FROM public.count_assignments a
        WHERE a.session_id=s.id
          AND a.project_id=p_project_id
          AND a.member_id=p_member_id
          AND a.status IN ('assigned','active')
      )
      OR EXISTS (
        SELECT 1 FROM public.count_recount_tasks rt
        WHERE rt.session_id=s.id
          AND rt.project_id=p_project_id
          AND rt.assigned_member_id=p_member_id
          AND rt.status IN ('assigned','in_progress','escalated')
      )
    )
  FOR UPDATE;

  -- Create a durable snapshot for direct assignments that have no team-member row.
  FOR v_session_id IN
    SELECT DISTINCT s.id
    FROM public.count_sessions s
    JOIN public.count_assignments a ON a.session_id=s.id AND a.project_id=s.project_id
    WHERE s.project_id=p_project_id AND s.status IN ('planned','active','paused','review')
      AND a.member_id=p_member_id AND a.status IN ('assigned','active')
  LOOP
    IF NOT EXISTS(
      SELECT 1 FROM public.count_session_teams st
      JOIN public.count_session_team_members stm ON stm.session_team_id=st.id AND stm.project_id=st.project_id
      WHERE st.session_id=v_session_id AND st.project_id=p_project_id
        AND stm.member_id=p_member_id AND stm.status IN ('assigned','active','paused')
    ) THEN
      PERFORM counting_private.ensure_session_member_removal_snapshot(v_session_id,p_member_id,NULL);
    END IF;
  END LOOP;

  -- A removed operation snapshot is the durable record of releasing a Counter.
  UPDATE public.count_session_team_members stm
  SET status='removed',removed_at=now()
  FROM public.count_session_teams st
  WHERE st.id=stm.session_team_id
    AND st.project_id=stm.project_id
    AND st.project_id=p_project_id
    AND st.status='active'
    AND st.session_id IN (
      SELECT s.id FROM public.count_sessions s
      WHERE s.project_id=p_project_id
        AND s.status IN ('planned','active','paused','review')
    )
    AND stm.member_id=p_member_id
    AND stm.status IN ('assigned','active','paused');
  GET DIAGNOSTICS v_operation_members_removed=ROW_COUNT;

  -- Keep every assignment row and count history; paused rows are no longer busy.
  UPDATE public.count_assignments a
  SET status='paused'
  FROM public.count_sessions s
  WHERE s.id=a.session_id
    AND s.project_id=a.project_id
    AND a.project_id=p_project_id
    AND a.member_id=p_member_id
    AND s.status IN ('planned','active','paused','review')
    AND a.status IN ('assigned','active');
  GET DIAGNOSTICS v_assignments_released=ROW_COUNT;

  -- Release the Supervisor link without changing the Supervisor's account or membership.
  UPDATE public.count_sessions s
  SET supervisor_member_id=NULL
  WHERE s.project_id=p_project_id
    AND s.status IN ('planned','active','paused','review')
    AND s.supervisor_member_id=p_member_id;
  GET DIAGNOSTICS v_supervisor_links_removed=ROW_COUNT;

  -- Recount work remains in the system, but no longer belongs to this person.
  -- First-count entries and all linked count_entries are preserved.
  UPDATE public.count_recount_tasks rt
  SET assigned_member_id=NULL,
      status='pending',
      assigned_at=NULL,
      started_at=NULL,
      second_count_quantity=NULL,
      completed_at=NULL,
      reviewed_by=NULL,
      reviewed_at=NULL
  FROM public.count_sessions s
  WHERE s.id=rt.session_id
    AND s.project_id=rt.project_id
    AND rt.project_id=p_project_id
    AND rt.assigned_member_id=p_member_id
    AND s.status IN ('planned','active','paused','review')
    AND rt.status IN ('assigned','in_progress','escalated');
  GET DIAGNOSTICS v_recount_tasks_released=ROW_COUNT;

  INSERT INTO public.count_audit_log(
    project_id,actor_id,action,entity_type,entity_id,details
  )
  VALUES(
    p_project_id,
    CASE WHEN counting_private.is_platform_owner() THEN NULL ELSE (SELECT auth.uid()) END,
    'member.released_from_operations',
    'member',
    p_member_id,
    jsonb_build_object(
      'assignments_released',v_assignments_released,
      'operation_members_removed',v_operation_members_removed,
      'supervisor_links_removed',v_supervisor_links_removed,
      'recount_tasks_released',v_recount_tasks_released,
      'account_status_unchanged',true,
      'project_membership_status_unchanged',true,
      'count_entries_preserved',true
    )
  );

  SELECT a.status INTO v_account_status
  FROM public.count_user_accounts a
  WHERE a.user_id=v_member_user_id;
  IF NOT FOUND THEN v_account_status:='active'; END IF;

  SELECT
    EXISTS (
      SELECT 1
      FROM public.count_assignments a
      JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
      JOIN public.count_members m ON m.id=a.member_id AND m.project_id=a.project_id
      WHERE m.user_id=v_member_user_id
        AND s.status IN ('planned','active','paused','review')
        AND a.status IN ('assigned','active')
    )
    OR EXISTS (
      SELECT 1
      FROM public.count_sessions s
      JOIN public.count_members m ON m.id=s.supervisor_member_id
      WHERE m.user_id=v_member_user_id
        AND s.status IN ('planned','active','paused','review')
    )
    OR EXISTS (
      SELECT 1
      FROM public.count_recount_tasks rt
      JOIN public.count_sessions s ON s.id=rt.session_id AND s.project_id=rt.project_id
      JOIN public.count_members m ON m.id=rt.assigned_member_id AND m.project_id=rt.project_id
      WHERE m.user_id=v_member_user_id
        AND s.status IN ('planned','active','paused','review')
        AND rt.status IN ('assigned','in_progress','escalated')
    )
  INTO v_other_open_work;

  RETURN jsonb_build_object(
    'project_id',p_project_id,
    'member_id',p_member_id,
    'assignments_released',v_assignments_released,
    'operation_members_removed',v_operation_members_removed,
    'supervisor_links_removed',v_supervisor_links_removed,
    'recount_tasks_released',v_recount_tasks_released,
    'account_status',v_account_status,
    'account_status_unchanged',true,
    'project_membership_status_unchanged',true,
    'count_entries_preserved',true,
    'availability_after_release',
      CASE
        WHEN v_account_status<>'active' THEN 'not_applicable'
        WHEN v_other_open_work THEN 'busy'
        ELSE 'available'
      END
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_team_unassign_from_session(p_team_id uuid, p_session_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_link_id uuid;
  v_member_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  SELECT s.project_id, s.status INTO v_project_id, v_session_status
  FROM public.count_sessions s WHERE s.id = p_session_id FOR UPDATE;
  IF v_project_id IS NULL THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;
  IF NOT counting_private.has_project_permission(v_project_id, 'team.manage')
     OR NOT counting_private.has_project_permission(v_project_id, 'operation.manage') THEN
    RAISE EXCEPTION 'TEAM_AND_OPERATION_MANAGE_PERMISSION_REQUIRED';
  END IF;

  SELECT id INTO v_link_id
  FROM public.count_session_teams
  WHERE team_id = p_team_id AND session_id = p_session_id
    AND project_id = v_project_id AND status = 'active'
  FOR UPDATE;

  IF v_link_id IS NULL THEN RAISE EXCEPTION 'ACTIVE_SESSION_TEAM_NOT_FOUND'; END IF;

  FOR v_member_id IN
    SELECT DISTINCT a.member_id
    FROM public.count_team_members tm
    JOIN public.count_assignments a ON a.member_id=tm.member_id AND a.project_id=tm.project_id
    WHERE tm.project_id=v_project_id AND tm.team_id=p_team_id AND tm.status='active'
      AND a.project_id=v_project_id AND a.session_id=p_session_id AND a.status IN ('assigned','active')
  LOOP
    IF NOT EXISTS(
      SELECT 1 FROM public.count_session_teams st
      JOIN public.count_session_team_members stm ON stm.session_team_id=st.id AND stm.project_id=st.project_id
      WHERE st.session_id=p_session_id AND st.project_id=v_project_id
        AND stm.member_id=v_member_id AND stm.status IN ('assigned','active','paused')
    ) THEN
      PERFORM counting_private.ensure_session_member_removal_snapshot(p_session_id,v_member_id,NULL);
    END IF;
  END LOOP;

  UPDATE public.count_session_teams
  SET status = 'removed', removed_at = now(), updated_at = now()
  WHERE id = v_link_id;

  UPDATE public.count_session_team_members
  SET status = 'removed', removed_at = now()
  WHERE session_team_id = v_link_id AND status <> 'removed';

  UPDATE public.count_assignments a
  SET status = 'paused'
  FROM public.count_session_team_members stm
  WHERE stm.session_team_id = v_link_id
    AND stm.assignment_id = a.id
    AND stm.assignment_origin = 'team_created'
    AND a.status IN ('assigned','active')
    AND NOT EXISTS (
      SELECT 1
      FROM public.count_session_team_members other_member
      JOIN public.count_session_teams other_team
        ON other_team.id = other_member.session_team_id
      WHERE other_team.session_id = p_session_id
        AND other_team.status = 'active'
        AND other_member.member_id = stm.member_id
        AND other_member.status IN ('assigned','active','paused')
    );

  RETURN jsonb_build_object('team_id', p_team_id, 'session_id', p_session_id,
    'status', 'removed', 'count_history_preserved', true);
END;
$function$;

REVOKE ALL ON FUNCTION counting_private.ensure_session_member_removal_snapshot(uuid,uuid,uuid) FROM PUBLIC, anon, authenticated, service_role;

REVOKE ALL ON FUNCTION public.count_mission_team_active_roster(uuid) FROM PUBLIC, anon, service_role;

GRANT EXECUTE ON FUNCTION public.count_mission_team_active_roster(uuid) TO authenticated;

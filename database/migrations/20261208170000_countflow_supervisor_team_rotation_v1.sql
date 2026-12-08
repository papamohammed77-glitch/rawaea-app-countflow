-- LVE-845: secure, atomic supervisor actions for pausing, resuming and rotating
-- operation assignments. Count history is append-only and is never deleted here.

CREATE OR REPLACE FUNCTION public.count_rotate_session_member(
  p_session_id uuid,
  p_member_id uuid,
  p_location_id uuid,
  p_action text,
  p_replacement_member_id uuid DEFAULT NULL
)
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
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  IF p_action IS NULL OR p_action NOT IN ('pause','resume','replace') THEN
    RAISE EXCEPTION 'INVALID_ASSIGNMENT_ROTATION_ACTION';
  END IF;

  IF (p_action = 'replace' AND (p_replacement_member_id IS NULL OR p_replacement_member_id = p_member_id))
     OR (p_action <> 'replace' AND p_replacement_member_id IS NOT NULL) THEN
    RAISE EXCEPTION 'INVALID_ASSIGNMENT_REPLACEMENT';
  END IF;

  SELECT s.project_id, s.status
    INTO v_project_id, v_session_status
  FROM public.count_sessions s
  WHERE s.id = p_session_id
  FOR UPDATE;

  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;

  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;

  IF NOT counting_private.has_project_permission(v_project_id,'team.manage')
     OR NOT counting_private.has_project_permission(v_project_id,'operation.manage') THEN
    RAISE EXCEPTION 'TEAM_AND_OPERATION_MANAGE_PERMISSION_REQUIRED';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=p_member_id AND m.project_id=v_project_id
  ) THEN
    RAISE EXCEPTION 'OUTGOING_MEMBER_NOT_FOUND_IN_PROJECT';
  END IF;

  IF p_location_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.count_locations l
    WHERE l.id=p_location_id AND l.project_id=v_project_id
  ) THEN
    RAISE EXCEPTION 'ASSIGNMENT_LOCATION_NOT_FOUND_IN_PROJECT';
  END IF;

  SELECT a.*
    INTO v_outgoing
  FROM public.count_assignments a
  WHERE a.session_id=p_session_id
    AND a.project_id=v_project_id
    AND a.member_id=p_member_id
    AND a.location_id IS NOT DISTINCT FROM p_location_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'OUTGOING_ASSIGNMENT_NOT_FOUND';
  END IF;

  IF p_action='pause' THEN
    IF v_outgoing.status NOT IN ('assigned','active') THEN
      RAISE EXCEPTION 'ASSIGNMENT_NOT_ACTIVE_FOR_PAUSE';
    END IF;

    UPDATE public.count_assignments
    SET status='paused'
    WHERE id=v_outgoing.id;

    UPDATE public.count_session_team_members
    SET status='paused'
    WHERE assignment_id=v_outgoing.id
      AND status IN ('assigned','active');

    RETURN jsonb_build_object(
      'session_id',p_session_id,'member_id',p_member_id,
      'assignment_id',v_outgoing.id,'action','pause',
      'assignment_status','paused','count_history_preserved',true
    );
  END IF;

  IF p_action='resume' THEN
    IF v_outgoing.status<>'paused' THEN
      RAISE EXCEPTION 'ASSIGNMENT_NOT_PAUSED';
    END IF;

    IF NOT EXISTS (
      SELECT 1
      FROM public.count_members m
      JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
      JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
      WHERE m.id=p_member_id AND m.project_id=v_project_id AND m.status='active'
        AND counting_private.is_countflow_account_active(m.user_id)
        AND NOT counting_private.is_platform_owner_actor(m.user_id)
    ) THEN
      RAISE EXCEPTION 'RESUMED_MEMBER_MUST_BE_ACTIVE_AND_COUNT_CAPABLE';
    END IF;

    UPDATE public.count_assignments
    SET status='assigned',assigned_at=now()
    WHERE id=v_outgoing.id;

    UPDATE public.count_session_team_members
    SET status='assigned',removed_at=NULL
    WHERE assignment_id=v_outgoing.id AND status='paused';

    RETURN jsonb_build_object(
      'session_id',p_session_id,'member_id',p_member_id,
      'assignment_id',v_outgoing.id,'action','resume',
      'assignment_status','assigned','count_history_preserved',true
    );
  END IF;

  IF v_outgoing.status NOT IN ('assigned','active') THEN
    RAISE EXCEPTION 'OUTGOING_ASSIGNMENT_NOT_ACTIVE_FOR_REPLACEMENT';
  END IF;

  SELECT m.user_id
    INTO v_incoming_user_id
  FROM public.count_members m
  JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
  JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
  WHERE m.id=p_replacement_member_id
    AND m.project_id=v_project_id
    AND m.status='active'
    AND counting_private.is_countflow_account_active(m.user_id)
    AND NOT counting_private.is_platform_owner_actor(m.user_id)
  FOR UPDATE OF m;

  IF v_incoming_user_id IS NULL THEN
    RAISE EXCEPTION 'REPLACEMENT_MEMBER_MUST_BE_ACTIVE_AND_COUNT_CAPABLE';
  END IF;

  SELECT a.id,a.status
    INTO v_incoming_assignment_id,v_incoming_assignment_status
  FROM public.count_assignments a
  WHERE a.session_id=p_session_id
    AND a.project_id=v_project_id
    AND a.member_id=p_replacement_member_id
    AND a.location_id IS NOT DISTINCT FROM p_location_id
  FOR UPDATE;

  IF v_incoming_assignment_status IN ('assigned','active','done') THEN
    RAISE EXCEPTION 'REPLACEMENT_ALREADY_ASSIGNED_IN_THIS_SCOPE';
  END IF;

  IF p_location_id IS NULL THEN
    IF EXISTS (
      SELECT 1 FROM public.count_assignments a
      WHERE a.session_id=p_session_id AND a.project_id=v_project_id
        AND a.member_id=p_replacement_member_id
        AND a.status IN ('assigned','active','done')
    ) THEN
      RAISE EXCEPTION 'REPLACEMENT_HAS_OVERLAPPING_OPERATION_ASSIGNMENT';
    END IF;
  ELSE
    IF EXISTS (
      SELECT 1 FROM public.count_assignments a
      WHERE a.session_id=p_session_id AND a.project_id=v_project_id
        AND a.member_id=p_replacement_member_id
        AND a.location_id IS NULL
        AND a.status IN ('assigned','active','done')
    ) THEN
      RAISE EXCEPTION 'REPLACEMENT_HAS_OVERLAPPING_OPERATION_ASSIGNMENT';
    END IF;
  END IF;

  SELECT count(*)
    INTO v_snapshot_count
  FROM public.count_session_team_members stm
  JOIN public.count_session_teams st
    ON st.id=stm.session_team_id AND st.project_id=stm.project_id
  WHERE stm.project_id=v_project_id
    AND stm.assignment_id=v_outgoing.id
    AND st.session_id=p_session_id
    AND st.status='active'
    AND stm.status IN ('assigned','active');

  IF v_snapshot_count>1 THEN
    RAISE EXCEPTION 'OUTGOING_MEMBER_HAS_AMBIGUOUS_TEAM_SNAPSHOTS';
  ELSIF v_snapshot_count=1 THEN
    SELECT stm.session_team_id,st.team_id
      INTO v_session_team_id,v_team_id
    FROM public.count_session_team_members stm
    JOIN public.count_session_teams st
      ON st.id=stm.session_team_id AND st.project_id=stm.project_id
    WHERE stm.project_id=v_project_id
      AND stm.assignment_id=v_outgoing.id
      AND st.session_id=p_session_id
      AND st.status='active'
      AND stm.status IN ('assigned','active')
    LIMIT 1;

    IF EXISTS (
      SELECT 1
      FROM public.count_session_team_members other_member
      JOIN public.count_session_teams other_team
        ON other_team.id=other_member.session_team_id
      WHERE other_team.session_id=p_session_id
        AND other_team.project_id=v_project_id
        AND other_team.status='active'
        AND other_member.member_id=p_replacement_member_id
        AND other_member.status IN ('assigned','active','paused')
        AND other_member.session_team_id<>v_session_team_id
    ) THEN
      RAISE EXCEPTION 'REPLACEMENT_ALREADY_BELONGS_TO_ANOTHER_OPERATION_TEAM';
    END IF;

    SELECT stm.status
      INTO v_snapshot_status
    FROM public.count_session_team_members stm
    WHERE stm.session_team_id=v_session_team_id
      AND stm.member_id=p_replacement_member_id
    FOR UPDATE;

    IF v_snapshot_status IS NOT NULL AND v_snapshot_status<>'paused' THEN
      RAISE EXCEPTION 'REPLACEMENT_ALREADY_EXISTS_IN_TEAM_SNAPSHOT';
    END IF;

    SELECT EXISTS (
      SELECT 1 FROM public.count_team_members tm
      WHERE tm.team_id=v_team_id
        AND tm.project_id=v_project_id
        AND tm.member_id=p_replacement_member_id
        AND tm.status='active'
    ) INTO v_in_team_roster;
  END IF;

  UPDATE public.count_assignments
  SET status='paused'
  WHERE id=v_outgoing.id;

  UPDATE public.count_session_team_members
  SET status='paused'
  WHERE assignment_id=v_outgoing.id
    AND status IN ('assigned','active');

  INSERT INTO public.count_assignments(
    project_id,session_id,member_id,location_id,status,assigned_at
  )
  VALUES (
    v_project_id,p_session_id,p_replacement_member_id,p_location_id,'assigned',now()
  )
  ON CONFLICT (session_id,member_id,location_id)
  DO UPDATE SET status='assigned',assigned_at=now()
  RETURNING id INTO v_new_assignment_id;

  IF v_session_team_id IS NOT NULL AND v_in_team_roster THEN
    IF v_snapshot_status='paused' THEN
      UPDATE public.count_session_team_members
      SET assignment_id=v_new_assignment_id,
          assignment_origin='team_created',
          status='assigned',
          removed_at=NULL
      WHERE session_team_id=v_session_team_id
        AND member_id=p_replacement_member_id;
    ELSE
      INSERT INTO public.count_session_team_members(
        project_id,session_team_id,member_id,assignment_id,
        assignment_origin,status,removed_at
      )
      VALUES (
        v_project_id,v_session_team_id,p_replacement_member_id,
        v_new_assignment_id,'team_created','assigned',NULL
      );
    END IF;
  END IF;

  RETURN jsonb_build_object(
    'session_id',p_session_id,
    'outgoing_member_id',p_member_id,
    'incoming_member_id',p_replacement_member_id,
    'outgoing_assignment_id',v_outgoing.id,
    'incoming_assignment_id',v_new_assignment_id,
    'location_id',p_location_id,
    'action','replace',
    'outgoing_status','paused',
    'incoming_status','assigned',
    'count_history_preserved',true
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.count_rotate_session_member(uuid,uuid,uuid,text,uuid) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.count_rotate_session_member(uuid,uuid,uuid,text,uuid) TO authenticated;

COMMENT ON FUNCTION public.count_rotate_session_member(uuid,uuid,uuid,text,uuid) IS
  'Supervisor-only transactional pause/resume/replace for a single operation assignment scope. Keeps count entries and assignment history; never deletes rows.';

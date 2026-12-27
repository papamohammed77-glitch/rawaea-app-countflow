-- CountFlow release RPC reports account state and global availability independently.
-- Release of one project's assignments must not report available if other open projects still keep the user busy.
-- Account status and project membership remain unchanged.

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

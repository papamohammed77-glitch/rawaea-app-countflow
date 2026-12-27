CREATE OR REPLACE FUNCTION counting_private.guard_session_supervisor_member()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_user_id uuid;
  v_member_project uuid;
  v_member_status text;
  v_role_key text;
  v_role_scope text;
  v_role_active boolean;
  v_role_client_id uuid;
  v_project_client_id uuid;
BEGIN
  IF NEW.supervisor_member_id IS NULL THEN
    RETURN NEW;
  END IF;

  SELECT
    m.user_id,
    m.project_id,
    m.status,
    r.role_key,
    r.scope,
    r.is_active,
    r.client_id,
    p.client_id
  INTO
    v_user_id,
    v_member_project,
    v_member_status,
    v_role_key,
    v_role_scope,
    v_role_active,
    v_role_client_id,
    v_project_client_id
  FROM public.count_members m
  JOIN public.count_roles r ON r.id=m.role_id
  JOIN public.count_projects p ON p.id=m.project_id
  WHERE m.id=NEW.supervisor_member_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'SESSION_SUPERVISOR_MEMBERSHIP_NOT_FOUND';
  END IF;

  IF v_member_project IS DISTINCT FROM NEW.project_id THEN
    RAISE EXCEPTION 'SESSION_SUPERVISOR_PROJECT_SCOPE_MISMATCH';
  END IF;

  IF v_member_status IS DISTINCT FROM 'active'
     OR v_user_id IS NULL
     OR NOT counting_private.is_countflow_account_active(v_user_id)
     OR counting_private.is_platform_owner_actor(v_user_id) THEN
    RAISE EXCEPTION 'SESSION_SUPERVISOR_ACCOUNT_NOT_ACTIVE';
  END IF;

  IF v_role_key IS DISTINCT FROM 'supervisor'
     OR v_role_scope IS DISTINCT FROM 'project'
     OR v_role_active IS DISTINCT FROM true
     OR (v_role_client_id IS NOT NULL AND v_role_client_id IS DISTINCT FROM v_project_client_id)
     OR NOT EXISTS (
       SELECT 1
       FROM public.count_role_permissions rp
       WHERE rp.role_id=(
         SELECT m.role_id
         FROM public.count_members m
         WHERE m.id=NEW.supervisor_member_id
           AND m.project_id=NEW.project_id
       )
         AND rp.permission_code='app.supervisor.access'
     )
     OR NOT EXISTS (
       SELECT 1
       FROM public.count_role_permissions rp
       WHERE rp.role_id=(
         SELECT m.role_id
         FROM public.count_members m
         WHERE m.id=NEW.supervisor_member_id
           AND m.project_id=NEW.project_id
       )
         AND rp.permission_code='team.manage'
     )
     OR NOT EXISTS (
       SELECT 1
       FROM public.count_role_permissions rp
       WHERE rp.role_id=(
         SELECT m.role_id
         FROM public.count_members m
         WHERE m.id=NEW.supervisor_member_id
           AND m.project_id=NEW.project_id
       )
         AND rp.permission_code='operation.read'
     ) THEN
    RAISE EXCEPTION 'SESSION_SUPERVISOR_ROLE_NOT_ELIGIBLE';
  END IF;

  -- Also protect direct RLS-authorized session updates, not only the RPC.
  IF NEW.status IN ('planned','active','paused','review') THEN
    PERFORM 1 FROM auth.users u WHERE u.id=v_user_id FOR UPDATE;

    IF EXISTS (
      SELECT 1
      FROM public.count_assignments a
      JOIN public.count_sessions other_session ON other_session.id=a.session_id AND other_session.project_id=a.project_id
      JOIN public.count_members assigned_member ON assigned_member.id=a.member_id AND assigned_member.project_id=a.project_id
      WHERE assigned_member.user_id=v_user_id
        AND other_session.id<>NEW.id
        AND other_session.status IN ('planned','active','paused','review')
        AND a.status IN ('assigned','active')
    ) OR EXISTS (
      SELECT 1
      FROM public.count_sessions other_session
      JOIN public.count_members other_supervisor ON other_supervisor.id=other_session.supervisor_member_id
      WHERE other_supervisor.user_id=v_user_id
        AND other_session.id<>NEW.id
        AND other_session.status IN ('planned','active','paused','review')
    ) OR EXISTS (
      SELECT 1
      FROM public.count_recount_tasks other_task
      JOIN public.count_sessions other_session ON other_session.id=other_task.session_id AND other_session.project_id=other_task.project_id
      JOIN public.count_members other_member ON other_member.id=other_task.assigned_member_id AND other_member.project_id=other_task.project_id
      WHERE other_member.user_id=v_user_id
        AND other_session.id<>NEW.id
        AND other_session.status IN ('planned','active','paused','review')
        AND other_task.status IN ('assigned','in_progress','escalated')
    ) OR EXISTS (
      SELECT 1
      FROM public.count_assignments same_session_assignment
      JOIN public.count_members same_session_member ON same_session_member.id=same_session_assignment.member_id
      WHERE same_session_assignment.session_id=NEW.id
        AND same_session_member.user_id=v_user_id
        AND same_session_assignment.status IN ('assigned','active')
    ) THEN
      RAISE EXCEPTION 'SESSION_SUPERVISOR_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION';
    END IF;
  END IF;

  RETURN NEW;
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
  PERFORM 1 FROM auth.users u WHERE u.id=v_member_user_id FOR UPDATE;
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
  PERFORM 1 FROM auth.users u WHERE u.id=v_member_user_id FOR UPDATE;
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
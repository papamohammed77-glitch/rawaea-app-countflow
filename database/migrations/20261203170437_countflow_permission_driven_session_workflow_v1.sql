-- LVE-818: enable workflow actions by project permission code while retaining
-- counting_private.has_project_permission() as the platform-owner bypass.
-- All write functions below have an explicit per-project permission guard.
DO $permission_migration$
DECLARE
  v_definition text;
  v_old text;
  v_new text;
BEGIN
  v_old := 'IF NOT FOUND OR NOT counting_private.is_platform_owner() THEN';
  v_new := 'IF NOT FOUND OR NOT counting_private.has_project_permission(v_session.project_id,''operation.manage'') THEN';
  v_definition := pg_get_functiondef('public.count_transition_session(uuid,text)'::regprocedure);
  IF position(v_old IN v_definition) = 0 THEN RAISE EXCEPTION 'LVE818_TRANSITION_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  v_definition := pg_get_functiondef('public.count_reconcile_session(uuid)'::regprocedure);
  IF position(v_old IN v_definition) = 0 THEN RAISE EXCEPTION 'LVE818_RECONCILE_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);
  ALTER FUNCTION public.count_reconcile_session(uuid) SECURITY DEFINER;

  v_definition := pg_get_functiondef('public.count_approve_reconciliation(uuid)'::regprocedure);
  v_new := 'IF NOT FOUND OR NOT counting_private.has_project_permission(v_run.project_id,''reconciliation.approve'') THEN';
  IF position(v_old IN v_definition) = 0 THEN RAISE EXCEPTION 'LVE818_APPROVE_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  v_definition := pg_get_functiondef('public.count_generate_recount_tasks(uuid,uuid,numeric)'::regprocedure);
  IF position(v_old IN v_definition) = 0 THEN RAISE EXCEPTION 'LVE818_GENERATE_GUARD_ANCHOR_MISSING'; END IF;
  v_definition := replace(v_definition,v_old,v_new);
  v_old := '  IF p_assigned_member_id IS NOT NULL AND NOT EXISTS (';
  v_new := '  IF p_assigned_member_id IS NOT NULL AND NOT counting_private.has_project_permission(v_run.project_id,''team.manage'') THEN RAISE EXCEPTION ''TEAM_MANAGE_PERMISSION_REQUIRED''; END IF;' || chr(10) || v_old;
  IF position(v_old IN v_definition) = 0 THEN RAISE EXCEPTION 'LVE818_GENERATE_ASSIGNMENT_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);
  ALTER FUNCTION public.count_generate_recount_tasks(uuid,uuid,numeric) SECURITY DEFINER;

  v_definition := pg_get_functiondef('public.count_assign_recount_task(uuid,uuid)'::regprocedure);
  v_old := 'IF NOT FOUND OR NOT counting_private.is_platform_owner() THEN RAISE EXCEPTION ''RECOUNT_TASK_NOT_FOUND_OR_FORBIDDEN''; END IF;';
  v_new := 'IF NOT FOUND OR NOT counting_private.has_project_permission(v_task.project_id,''team.manage'') THEN RAISE EXCEPTION ''RECOUNT_TASK_NOT_FOUND_OR_FORBIDDEN''; END IF;';
  IF position(v_old IN v_definition) = 0 THEN RAISE EXCEPTION 'LVE818_ASSIGN_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);
  ALTER FUNCTION public.count_assign_recount_task(uuid,uuid) SECURITY DEFINER;

  v_definition := pg_get_functiondef('public.count_review_recount_task(uuid,text,text)'::regprocedure);
  v_old := 'IF NOT FOUND OR NOT counting_private.is_platform_owner() THEN RAISE EXCEPTION ''RECOUNT_TASK_NOT_FOUND_OR_FORBIDDEN''; END IF;';
  v_new := 'IF NOT FOUND OR NOT counting_private.has_project_permission(v_task.project_id,''reconciliation.approve'') THEN RAISE EXCEPTION ''RECOUNT_TASK_NOT_FOUND_OR_FORBIDDEN''; END IF;';
  IF position(v_old IN v_definition) = 0 THEN RAISE EXCEPTION 'LVE818_REVIEW_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);
  ALTER FUNCTION public.count_review_recount_task(uuid,text,text) SECURITY DEFINER;

  v_definition := pg_get_functiondef('public.count_set_alert_status(uuid,text,text)'::regprocedure);
  v_old := 'IF NOT FOUND OR NOT counting_private.is_platform_owner() THEN';
  v_new := 'IF NOT FOUND OR NOT counting_private.has_project_permission(v_alert.project_id,''alerts.manage'') THEN';
  IF position(v_old IN v_definition) = 0 THEN RAISE EXCEPTION 'LVE818_ALERT_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  v_definition := pg_get_functiondef('public.count_waive_device_queue(uuid,uuid,text,text)'::regprocedure);
  v_old := 'IF NOT FOUND OR NOT counting_private.is_platform_owner() THEN';
  v_new := 'IF NOT FOUND OR NOT counting_private.has_project_permission(v_session.project_id,''device.manage'') THEN';
  IF position(v_old IN v_definition) = 0 THEN RAISE EXCEPTION 'LVE818_DEVICE_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);
END;
$permission_migration$;

CREATE OR REPLACE FUNCTION public.count_my_project_workflow_permissions()
RETURNS TABLE(
  project_id uuid,
  operation_read boolean,
  operation_manage boolean,
  team_read boolean,
  team_manage boolean,
  location_read boolean,
  location_manage boolean,
  control_read boolean,
  reconciliation_read boolean,
  reconciliation_approve boolean,
  alerts_manage boolean,
  device_manage boolean
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT
    p.id,
    counting_private.has_project_permission(p.id,'operation.read'),
    counting_private.has_project_permission(p.id,'operation.manage'),
    counting_private.has_project_permission(p.id,'team.read'),
    counting_private.has_project_permission(p.id,'team.manage'),
    counting_private.has_project_permission(p.id,'location.read'),
    counting_private.has_project_permission(p.id,'location.manage'),
    counting_private.has_project_permission(p.id,'control.read'),
    counting_private.has_project_permission(p.id,'reconciliation.read'),
    counting_private.has_project_permission(p.id,'reconciliation.approve'),
    counting_private.has_project_permission(p.id,'alerts.manage'),
    counting_private.has_project_permission(p.id,'device.manage')
  FROM public.count_projects p
  WHERE (SELECT auth.uid()) IS NOT NULL
    AND (
      counting_private.has_project_permission(p.id,'operation.read')
      OR counting_private.has_project_permission(p.id,'operation.manage')
      OR counting_private.has_project_permission(p.id,'team.read')
      OR counting_private.has_project_permission(p.id,'team.manage')
      OR counting_private.has_project_permission(p.id,'control.read')
    )
  ORDER BY p.created_at,p.id;
$function$;

REVOKE ALL ON FUNCTION public.count_my_project_workflow_permissions() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_my_project_workflow_permissions() TO authenticated, service_role;

DROP POLICY IF EXISTS count_recon_runs_read ON public.count_reconciliation_runs;
CREATE POLICY count_recon_runs_read ON public.count_reconciliation_runs
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR counting_private.has_project_permission(project_id,'reconciliation.read')
  OR counting_private.has_project_permission(project_id,'reconciliation.approve')
  OR counting_private.has_project_permission(project_id,'control.read')
);

DROP POLICY IF EXISTS count_recon_lines_read ON public.count_reconciliation_lines;
CREATE POLICY count_recon_lines_read ON public.count_reconciliation_lines
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR counting_private.has_project_permission(project_id,'reconciliation.read')
  OR counting_private.has_project_permission(project_id,'reconciliation.approve')
  OR counting_private.has_project_permission(project_id,'control.read')
);

DROP POLICY IF EXISTS count_recount_tasks_read ON public.count_recount_tasks;
CREATE POLICY count_recount_tasks_read ON public.count_recount_tasks
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    NOT EXISTS (
      SELECT 1 FROM public.count_members m
      WHERE m.id=count_recount_tasks.assigned_member_id
        AND m.project_id=count_recount_tasks.project_id
        AND counting_private.is_platform_owner_actor(m.user_id)
    )
    AND (
      counting_private.has_project_permission(project_id,'reconciliation.read')
      OR counting_private.has_project_permission(project_id,'reconciliation.approve')
      OR counting_private.has_project_permission(project_id,'team.manage')
      OR counting_private.has_project_permission(project_id,'control.read')
      OR counting_private.can_access_recount_task(project_id,assigned_member_id)
    )
  )
);

DROP POLICY IF EXISTS count_alerts_read ON public.count_alerts;
CREATE POLICY count_alerts_read ON public.count_alerts
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    NOT counting_private.is_platform_owner_actor(acknowledged_by)
    AND NOT counting_private.is_platform_owner_actor(resolved_by)
    AND (
      counting_private.has_project_permission(project_id,'alerts.manage')
      OR counting_private.has_project_permission(project_id,'control.read')
    )
  )
);

DROP POLICY IF EXISTS count_presence_read ON public.count_presence;
CREATE POLICY count_presence_read ON public.count_presence
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=count_presence.member_id
      AND m.project_id=count_presence.project_id
      AND NOT counting_private.is_platform_owner_actor(m.user_id)
      AND (
        counting_private.has_project_permission(count_presence.project_id,'control.read')
        OR counting_private.has_project_permission(count_presence.project_id,'team.read')
        OR counting_private.has_project_permission(count_presence.project_id,'team.manage')
        OR counting_private.has_project_permission(count_presence.project_id,'device.manage')
        OR m.user_id=(SELECT auth.uid())
      )
  )
);

DROP POLICY IF EXISTS count_devices_read ON public.count_devices;
CREATE POLICY count_devices_read ON public.count_devices
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=count_devices.member_id
      AND m.project_id=count_devices.project_id
      AND NOT counting_private.is_platform_owner_actor(m.user_id)
      AND (
        counting_private.has_project_permission(count_devices.project_id,'control.read')
        OR counting_private.has_project_permission(count_devices.project_id,'team.read')
        OR counting_private.has_project_permission(count_devices.project_id,'team.manage')
        OR counting_private.has_project_permission(count_devices.project_id,'device.manage')
        OR m.user_id=(SELECT auth.uid())
      )
  )
);

DROP POLICY IF EXISTS count_devices_update ON public.count_devices;
CREATE POLICY count_devices_update ON public.count_devices
FOR UPDATE TO authenticated
USING (
  counting_private.is_platform_owner()
  OR counting_private.has_project_permission(project_id,'device.manage')
)
WITH CHECK (
  counting_private.is_platform_owner()
  OR counting_private.has_project_permission(project_id,'device.manage')
);

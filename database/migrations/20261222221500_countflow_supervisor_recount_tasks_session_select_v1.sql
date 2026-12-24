-- Recount-task read access for only the Supervisor assigned to that exact session.
-- Keep the pre-existing reconciliation/control policies unchanged.
GRANT SELECT ON TABLE public.count_recount_tasks TO authenticated;

CREATE POLICY count_recount_tasks_assigned_supervisor_session_read
ON public.count_recount_tasks
FOR SELECT
TO authenticated
USING (
  session_id IS NOT NULL
  AND project_id IS NOT NULL
  AND counting_private.has_project_permission(project_id,'app.supervisor.access')
  AND counting_private.is_assigned_session_supervisor(session_id)
  AND EXISTS (
    SELECT 1
    FROM public.count_sessions s
    WHERE s.id=count_recount_tasks.session_id
      AND s.project_id=count_recount_tasks.project_id
  )
);

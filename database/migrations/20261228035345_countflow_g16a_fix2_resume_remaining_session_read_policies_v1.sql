-- Remaining direct session-read policies enforce D-RLS open-only Supervisor scope.

-- G16-A-FIX-2-RESUME: close remaining direct-policy Supervisor paths to completed sessions.

ALTER POLICY count_import_read ON public.count_import_batches
USING (
 counting_private.is_platform_owner()
 OR (
  counting_private.is_supervisor(project_id)
  AND counting_private.is_open_count_session(session_id)
 )
);

ALTER POLICY count_pending_intakes_read ON public.count_pending_intakes
USING (
 counting_private.is_platform_owner()
 OR (
  NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
  AND (
   NOT counting_private.is_supervisor(project_id)
   OR counting_private.is_open_count_session(session_id)
  )
  AND (
   counting_private.has_project_permission(project_id,'control.read')
   OR counting_private.has_project_permission(project_id,'count.pending.resolve')
   OR counting_private.has_project_permission(project_id,'operation.manage')
   OR counting_private.has_project_permission(project_id,'team.manage')
  )
 )
 OR EXISTS (
  SELECT 1 FROM public.count_members m
  WHERE m.id=count_pending_intakes.member_id
   AND m.project_id=count_pending_intakes.project_id
   AND m.user_id=(SELECT auth.uid())
   AND m.status='active'
   AND counting_private.has_project_permission(m.project_id,'app.counter.access')
   AND counting_private.has_project_permission(m.project_id,'count.entry.create')
   AND (
    NOT counting_private.is_supervisor(m.project_id)
    OR counting_private.is_open_count_session(count_pending_intakes.session_id)
   )
 )
);

ALTER POLICY count_recon_lines_read ON public.count_reconciliation_lines
USING (
 counting_private.is_platform_owner()
 OR (
  (
   NOT counting_private.is_supervisor(count_reconciliation_lines.project_id)
   OR counting_private.is_open_count_session(count_reconciliation_lines.session_id)
  )
  AND (
   counting_private.has_project_permission(count_reconciliation_lines.project_id,'operation.manage')
   OR counting_private.has_project_permission(count_reconciliation_lines.project_id,'reconciliation.read')
   OR counting_private.has_project_permission(count_reconciliation_lines.project_id,'reconciliation.approve')
   OR counting_private.has_project_permission(count_reconciliation_lines.project_id,'control.read')
  )
 )
);

ALTER POLICY count_recon_runs_read ON public.count_reconciliation_runs
USING (
 counting_private.is_platform_owner()
 OR (
  (
   NOT counting_private.is_supervisor(count_reconciliation_runs.project_id)
   OR counting_private.is_open_count_session(count_reconciliation_runs.session_id)
  )
  AND (
   counting_private.has_project_permission(count_reconciliation_runs.project_id,'operation.manage')
   OR counting_private.has_project_permission(count_reconciliation_runs.project_id,'reconciliation.read')
   OR counting_private.has_project_permission(count_reconciliation_runs.project_id,'reconciliation.approve')
   OR counting_private.has_project_permission(count_reconciliation_runs.project_id,'control.read')
  )
 )
);

ALTER POLICY count_session_teams_read ON public.count_session_teams
USING (
 (
  NOT counting_private.is_supervisor(count_session_teams.project_id)
  OR counting_private.is_open_count_session(count_session_teams.session_id)
 )
 AND (
  counting_private.has_project_permission(count_session_teams.project_id,'team.read')
  OR counting_private.has_project_permission(count_session_teams.project_id,'team.manage')
  OR counting_private.has_project_permission(count_session_teams.project_id,'control.read')
 )
);

COMMENT ON POLICY count_import_read ON public.count_import_batches
IS 'Supervisor import-batch reads are open-session only; platform Owner remains unrestricted.';
COMMENT ON POLICY count_pending_intakes_read ON public.count_pending_intakes
IS 'Supervisor/Counter role-overlap reads of pending intake rows require an open session; platform Owner remains unrestricted.';
COMMENT ON POLICY count_recon_lines_read ON public.count_reconciliation_lines
IS 'Supervisor reconciliation line reads are open-session only; platform Owner and non-Supervisor permission paths remain unchanged.';
COMMENT ON POLICY count_recon_runs_read ON public.count_reconciliation_runs
IS 'Supervisor reconciliation run reads are open-session only; platform Owner and non-Supervisor permission paths remain unchanged.';
COMMENT ON POLICY count_session_teams_read ON public.count_session_teams
IS 'Supervisor team snapshots are readable only for open sessions; non-Supervisor team/control permissions remain unchanged.';

-- Extend reconciliation result reads to operation managers.
-- Computing a reconciliation does not grant approval; approval has its own permission.
DROP POLICY IF EXISTS count_recon_runs_read ON public.count_reconciliation_runs;
CREATE POLICY count_recon_runs_read ON public.count_reconciliation_runs
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR counting_private.has_project_permission(project_id,'operation.manage')
  OR counting_private.has_project_permission(project_id,'reconciliation.read')
  OR counting_private.has_project_permission(project_id,'reconciliation.approve')
  OR counting_private.has_project_permission(project_id,'control.read')
);

DROP POLICY IF EXISTS count_recon_lines_read ON public.count_reconciliation_lines;
CREATE POLICY count_recon_lines_read ON public.count_reconciliation_lines
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR counting_private.has_project_permission(project_id,'operation.manage')
  OR counting_private.has_project_permission(project_id,'reconciliation.read')
  OR counting_private.has_project_permission(project_id,'reconciliation.approve')
  OR counting_private.has_project_permission(project_id,'control.read')
);

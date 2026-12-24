-- CountFlow Phase 1: Owner RLS override and explicit Supervisor project-entry scope.
-- Preserve the Counter / Auditor read path while narrowing Supervisor reads
-- to projects where the authenticated user has an active supervisor membership.
-- Owner DML table grants are paired with owner-only RLS policies.

DROP POLICY IF EXISTS "count_entries_no_update" ON public.count_entries;
DROP POLICY IF EXISTS "count_entries_no_delete" ON public.count_entries;
DROP POLICY IF EXISTS "Supervisors can see all entries" ON public.count_entries;
DROP POLICY IF EXISTS "count_entries_read" ON public.count_entries;
DROP POLICY IF EXISTS "Supervisor sees own project entries" ON public.count_entries;
DROP POLICY IF EXISTS "count_entries_other_authorized_read" ON public.count_entries;

DROP POLICY IF EXISTS "Owner full access entries" ON public.count_entries;
CREATE POLICY "Owner full access entries"
ON public.count_entries
AS PERMISSIVE
FOR ALL
TO authenticated
USING (counting_private.is_platform_owner())
WITH CHECK (counting_private.is_platform_owner());

DROP POLICY IF EXISTS "Owner full access sessions" ON public.count_sessions;
CREATE POLICY "Owner full access sessions"
ON public.count_sessions
AS PERMISSIVE
FOR ALL
TO authenticated
USING (counting_private.is_platform_owner())
WITH CHECK (counting_private.is_platform_owner());

DROP POLICY IF EXISTS "Owner full access balances" ON public.count_expected_balances;
CREATE POLICY "Owner full access balances"
ON public.count_expected_balances
AS PERMISSIVE
FOR ALL
TO authenticated
USING (counting_private.is_platform_owner())
WITH CHECK (counting_private.is_platform_owner());

CREATE POLICY "Supervisor sees own project entries"
ON public.count_entries
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (
  counting_private.can_read_count_entry(
    project_id, member_id, session_id, location_id
  )
  AND EXISTS (
    SELECT 1
    FROM public.count_members AS supervisor_membership
    WHERE supervisor_membership.user_id = (SELECT auth.uid())
      AND supervisor_membership.role = 'supervisor'
      AND supervisor_membership.status = 'active'
      AND supervisor_membership.project_id = count_entries.project_id
      AND counting_private.has_project_permission(
        count_entries.project_id, 'count.entry.read'
      )
  )
);

CREATE POLICY "count_entries_other_authorized_read"
ON public.count_entries
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (
  NOT counting_private.is_supervisor(project_id)
  AND counting_private.can_read_count_entry(
    project_id, member_id, session_id, location_id
  )
);

-- The authenticated role gains DML capability at the SQL privilege layer;
-- RLS policies above/below restrict the sensitive DML paths to the platform owner.
GRANT UPDATE, DELETE ON TABLE public.count_entries TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.count_expected_balances TO authenticated;

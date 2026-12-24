-- LVE-844: consolidate the two intentionally complementary Counter product-read policies.
-- The predicate is the exact OR-union of the prior count_products_read and
-- count_products_completed_counter_history_read policies; this is behavior-preserving
-- and removes PostgreSQL's multiple-permissive-policy ambiguity for SELECT.
DROP POLICY IF EXISTS count_products_completed_counter_history_read ON public.count_products;
DROP POLICY IF EXISTS count_products_read ON public.count_products;

CREATE POLICY count_products_read
ON public.count_products
FOR SELECT
TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.is_member(project_id)
    AND (
      NOT counting_private.has_project_permission(project_id, 'app.counter.access')
      OR counting_private.has_project_permission(project_id, 'app.supervisor.access')
      OR counting_private.has_project_permission(project_id, 'app.monitoring.access')
      OR counting_private.has_active_counter_catalog_assignment(project_id)
    )
  )
  OR (
    counting_private.is_countflow_account_active((SELECT auth.uid() AS uid))
    AND counting_private.has_project_permission(project_id, 'app.counter.access')
    AND counting_private.has_project_permission(project_id, 'count.entry.create')
    AND EXISTS (
      SELECT 1
      FROM public.count_entries e
      JOIN public.count_sessions s
        ON s.id=e.session_id AND s.project_id=e.project_id
      JOIN public.count_members m
        ON m.id=e.member_id AND m.project_id=e.project_id
      JOIN public.count_assignments a
        ON a.session_id=e.session_id AND a.project_id=e.project_id AND a.member_id=e.member_id
      WHERE e.project_id=count_products.project_id
        AND e.product_id=count_products.id
        AND m.user_id=(SELECT auth.uid() AS uid)
        AND m.status='active'
        AND s.status='completed'
        AND a.status='done'
        AND counting_private.counter_can_read_location(e.project_id,e.location_id)
    )
  )
);

COMMENT ON POLICY count_products_read ON public.count_products IS
  'Owner, project members with catalog/supervisor/monitoring access, and counters with their own completed-session entries may read only products in their authorized scope.';

BEGIN;

-- LVE-849 storage isolation: the legacy project-product path must not grant a
-- linked Supervisor read access to every product image in the project.
-- Owner, Admin/Monitor and active Counter catalog/history paths remain intact.
DROP POLICY IF EXISTS count_image_read ON storage.objects;

CREATE POLICY count_image_read
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id='counting-product-images'
  AND cardinality(storage.foldername(name))=2
  AND (storage.foldername(name))[2]='products'
  AND CASE
    WHEN (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    THEN
      (
        counting_private.is_platform_owner()
        AND EXISTS (
          SELECT 1
          FROM public.count_projects p
          WHERE p.id=((storage.foldername(objects.name))[1])::uuid
        )
      )
      OR (
        counting_private.has_project_permission(
          ((storage.foldername(objects.name))[1])::uuid,
          'app.supervisor.access'
        )
        AND EXISTS (
          SELECT 1
          FROM public.count_products p
          JOIN public.count_sessions s
            ON s.project_id=p.project_id
          WHERE p.project_id=((storage.foldername(objects.name))[1])::uuid
            AND p.image_url=objects.name
            AND counting_private.is_assigned_session_supervisor(s.id)
            AND (
              EXISTS (
                SELECT 1
                FROM public.count_expected_balances eb
                WHERE eb.project_id=p.project_id
                  AND eb.session_id=s.id
                  AND eb.product_id=p.id
              )
              OR EXISTS (
                SELECT 1
                FROM public.count_entries e
                WHERE e.project_id=p.project_id
                  AND e.session_id=s.id
                  AND e.product_id=p.id
              )
            )
        )
      )
      OR (
        NOT counting_private.has_project_permission(
          ((storage.foldername(objects.name))[1])::uuid,
          'app.supervisor.access'
        )
        AND EXISTS (
          SELECT 1
          FROM public.count_members m
          WHERE m.project_id=((storage.foldername(objects.name))[1])::uuid
            AND m.user_id=(SELECT auth.uid())
            AND m.status IN ('active','paused')
            AND (
              NOT counting_private.has_project_permission(m.project_id,'app.counter.access')
              OR counting_private.has_project_permission(m.project_id,'app.monitoring.access')
              OR counting_private.has_active_counter_catalog_assignment(m.project_id)
            )
        )
      )
    ELSE false
  END
);

COMMIT;

-- Keep RLS authorization semantics unchanged while evaluating uncorrelated gates once per statement.
ALTER POLICY count_products_read ON public.count_products
USING ((SELECT counting_private.is_platform_owner()) OR counting_private.is_member(project_id));

ALTER POLICY count_catalog_products_read ON public.count_catalog_products
USING ((SELECT counting_private.can_browse_catalog()));

ALTER POLICY count_catalog_identifiers_read ON public.count_catalog_product_identifiers
USING ((SELECT counting_private.can_browse_catalog()));

ALTER POLICY count_client_products_read ON public.count_client_products
USING (
  (SELECT counting_private.is_platform_owner())
  OR counting_private.has_client_permission(client_id,'catalog.read'::text)
  OR EXISTS (
    SELECT 1 FROM public.count_projects p
    WHERE p.client_id=count_client_products.client_id
      AND counting_private.has_project_permission(p.id,'catalog.read'::text)
  )
);

-- CountFlow global catalogue: platform-owner-only delete access.
-- RLS remains enabled. The authenticated SQL role receives table DELETE privilege,
-- but the RLS policy restricts row deletion to counting_private.is_platform_owner().

DROP POLICY IF EXISTS "Owner delete catalog products" ON public.count_catalog_products;
REVOKE DELETE ON TABLE public.count_catalog_products FROM authenticated;

CREATE POLICY "Owner delete catalog products"
ON public.count_catalog_products
FOR DELETE
TO authenticated
USING (counting_private.is_platform_owner());

GRANT DELETE ON TABLE public.count_catalog_products TO authenticated;

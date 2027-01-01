-- G20 Phase 3: Blind Count is enforced at the database/API boundary.
-- No table or column is created or altered. Existing Owner export remains available
-- only through a platform-owner-checked server function.

REVOKE ALL ON FUNCTION public.count_get_counter_expected_balance(uuid,uuid,uuid,text)
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION counting_private.count_get_counter_expected_balance_impl(uuid,uuid,uuid,text)
  FROM PUBLIC, anon, authenticated, service_role;

-- Counter and other authenticated field clients may read product metadata,
-- but expected_qty is not part of the direct count_products Data API.
REVOKE SELECT ON TABLE public.count_products FROM authenticated;
REVOKE SELECT (expected_qty) ON TABLE public.count_products FROM authenticated;
GRANT SELECT (
  id,project_id,sku,barcode,name,category,base_unit,units,image_url,is_active,
  search_text,created_at,updated_at,catalog_product_id,client_product_id
) ON TABLE public.count_products TO authenticated;

CREATE OR REPLACE FUNCTION counting_private.count_owner_export_project_catalog_page_impl(
  p_project_id uuid,p_limit integer,p_offset integer
)
RETURNS TABLE (
  sku text,barcode text,name text,category text,base_unit text,units jsonb,
  expected_qty numeric,image_url text,is_active boolean
)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE
  v_limit integer := least(greatest(coalesce(p_limit,500),1),500);
  v_offset integer := greatest(coalesce(p_offset,0),0);
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF NOT counting_private.is_platform_owner() THEN RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED'; END IF;
  IF p_project_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM public.count_projects p WHERE p.id=p_project_id
  ) THEN RAISE EXCEPTION 'PROJECT_NOT_FOUND'; END IF;
  RETURN QUERY
  SELECT p.sku,p.barcode,p.name,p.category,p.base_unit,p.units,p.expected_qty,p.image_url,p.is_active
  FROM public.count_products p
  WHERE p.project_id=p_project_id
  ORDER BY p.name NULLS LAST,p.id
  LIMIT v_limit OFFSET v_offset;
END;
$function$;

REVOKE ALL ON FUNCTION counting_private.count_owner_export_project_catalog_page_impl(uuid,integer,integer)
  FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION counting_private.count_owner_export_project_catalog_page_impl(uuid,integer,integer)
  TO authenticated;

CREATE OR REPLACE FUNCTION public.count_owner_export_project_catalog_page(
  p_project_id uuid,p_limit integer DEFAULT 500,p_offset integer DEFAULT 0
)
RETURNS TABLE (
  sku text,barcode text,name text,category text,base_unit text,units jsonb,
  expected_qty numeric,image_url text,is_active boolean
)
LANGUAGE sql STABLE SECURITY INVOKER SET search_path TO ''
AS $function$
  SELECT * FROM counting_private.count_owner_export_project_catalog_page_impl(
    p_project_id,p_limit,p_offset
  );
$function$;

REVOKE ALL ON FUNCTION public.count_owner_export_project_catalog_page(uuid,integer,integer)
  FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.count_owner_export_project_catalog_page(uuid,integer,integer)
  TO authenticated;


CREATE OR REPLACE FUNCTION counting_private.resolve_item_identity(
  p_barcode text,
  p_sku text DEFAULT NULL,
  p_client_id uuid DEFAULT NULL,
  p_project_id uuid DEFAULT NULL,
  p_project_product_id uuid DEFAULT NULL,
  p_catalog_product_id uuid DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_barcode text := nullif(lower(btrim(p_barcode)),'');
  v_sku text := nullif(lower(btrim(p_sku)),'');
  v_catalog_ids uuid[] := ARRAY[]::uuid[];
  v_legacy_ids uuid[] := ARRAY[]::uuid[];
  v_catalog_id uuid;
  v_legacy_id uuid;
  v_legacy_project uuid;
  v_catalog_count integer := 0;
  v_legacy_count integer := 0;
  v_matches jsonb := '[]'::jsonb;
BEGIN
  SELECT coalesce(array_agg(DISTINCT candidate.catalog_product_id),ARRAY[]::uuid[])
    INTO v_catalog_ids
  FROM (
    SELECT p.id AS catalog_product_id
    FROM public.count_catalog_products p
    WHERE (v_barcode IS NOT NULL AND lower(btrim(coalesce(p.barcode,'')))=v_barcode)
       OR (v_sku IS NOT NULL AND lower(btrim(coalesce(p.canonical_sku,'')))=v_sku)
       OR (v_barcode IS NOT NULL AND EXISTS (
         SELECT 1 FROM jsonb_array_elements(coalesce(p.units,'[]'::jsonb)) u(value)
         WHERE lower(btrim(coalesce(u.value->>'barcode','')))=v_barcode
       ))
    UNION
    SELECT i.catalog_product_id
    FROM public.count_catalog_product_identifiers i
    WHERE (v_barcode IS NOT NULL AND i.identifier_type IN ('barcode','gtin','ean','upc')
           AND lower(btrim(coalesce(i.normalized_value,i.identifier_value)))=v_barcode)
       OR (v_sku IS NOT NULL AND i.identifier_type IN ('manufacturer_sku','platform_sku','legacy_code')
           AND lower(btrim(coalesce(i.normalized_value,i.identifier_value)))=v_sku)
    UNION
    SELECT cp.catalog_product_id
    FROM public.count_client_products cp
    WHERE (v_barcode IS NOT NULL AND lower(btrim(coalesce(cp.client_barcode,'')))=v_barcode)
       OR (v_sku IS NOT NULL AND p_client_id IS NOT NULL AND cp.client_id=p_client_id
           AND lower(btrim(coalesce(cp.client_sku,'')))=v_sku)
       OR (v_barcode IS NOT NULL AND EXISTS (
         SELECT 1 FROM jsonb_array_elements(coalesce(cp.units_override,'[]'::jsonb)) u(value)
         WHERE lower(btrim(coalesce(u.value->>'barcode','')))=v_barcode
       ))
    UNION
    SELECT p.catalog_product_id
    FROM public.count_products p
    WHERE p.catalog_product_id IS NOT NULL
      AND ((v_barcode IS NOT NULL AND lower(btrim(coalesce(p.barcode,'')))=v_barcode)
        OR (v_sku IS NOT NULL AND p_project_id IS NOT NULL AND p.project_id=p_project_id
            AND lower(btrim(coalesce(p.sku,'')))=v_sku)
        OR (v_barcode IS NOT NULL AND EXISTS (
          SELECT 1 FROM jsonb_array_elements(coalesce(p.units,'[]'::jsonb)) u(value)
          WHERE lower(btrim(coalesce(u.value->>'barcode','')))=v_barcode
        )))
    UNION
    SELECT p_catalog_product_id
    WHERE p_catalog_product_id IS NOT NULL
      AND EXISTS (SELECT 1 FROM public.count_catalog_products p WHERE p.id=p_catalog_product_id)
  ) candidate
  WHERE candidate.catalog_product_id IS NOT NULL;

  SELECT coalesce(array_agg(p.id ORDER BY p.id),ARRAY[]::uuid[])
    INTO v_legacy_ids
  FROM public.count_products p
  WHERE p.catalog_product_id IS NULL
    AND (
      (p_project_product_id IS NOT NULL AND p.id=p_project_product_id)
      OR (v_barcode IS NOT NULL AND lower(btrim(coalesce(p.barcode,'')))=v_barcode)
      OR (v_sku IS NOT NULL AND p_project_id IS NOT NULL AND p.project_id=p_project_id
          AND lower(btrim(coalesce(p.sku,'')))=v_sku)
      OR (v_barcode IS NOT NULL AND EXISTS (
        SELECT 1 FROM jsonb_array_elements(coalesce(p.units,'[]'::jsonb)) u(value)
        WHERE lower(btrim(coalesce(u.value->>'barcode','')))=v_barcode
      ))
    );

  v_catalog_count := coalesce(array_length(v_catalog_ids,1),0);
  v_legacy_count := coalesce(array_length(v_legacy_ids,1),0);

  IF v_catalog_count > 1 OR v_legacy_count > 1 THEN
    SELECT coalesce(jsonb_agg(jsonb_build_object('catalog_product_id',id,'kind','catalog')), '[]'::jsonb)
      INTO v_matches
    FROM unnest(v_catalog_ids) x(id);
    v_matches := v_matches || coalesce((
      SELECT jsonb_agg(jsonb_build_object('project_product_id',id,'kind','unlinked_project'))
      FROM unnest(v_legacy_ids) x(id)
    ),'[]'::jsonb);
    RETURN jsonb_build_object('status','CONFLICT','matches',v_matches);
  END IF;

  IF v_legacy_count=1 THEN
    v_legacy_id := v_legacy_ids[1];
    SELECT project_id INTO v_legacy_project
    FROM public.count_products WHERE id=v_legacy_id;
    IF p_project_id IS NULL OR v_legacy_project IS DISTINCT FROM p_project_id
       OR (p_project_product_id IS NOT NULL AND p_project_product_id IS DISTINCT FROM v_legacy_id) THEN
      RETURN jsonb_build_object(
        'status','CONFLICT',
        'matches',jsonb_build_array(jsonb_build_object('project_product_id',v_legacy_id,'project_id',v_legacy_project,'kind','unlinked_project'))
      );
    END IF;
  END IF;

  IF v_catalog_count=1 THEN
    v_catalog_id := v_catalog_ids[1];
    RETURN jsonb_build_object(
      'status','EXISTS',
      'catalog_product_id',v_catalog_id,
      'legacy_project_product_id',v_legacy_id,
      'matches',jsonb_build_array(jsonb_build_object('catalog_product_id',v_catalog_id,'kind','catalog'))
    );
  END IF;

  IF v_legacy_id IS NOT NULL THEN
    RETURN jsonb_build_object(
      'status','LEGACY_TARGET',
      'catalog_product_id',NULL,
      'legacy_project_product_id',v_legacy_id,
      'matches',jsonb_build_array(jsonb_build_object('project_product_id',v_legacy_id,'kind','legacy_target'))
    );
  END IF;
  RETURN jsonb_build_object('status','NOT_FOUND','matches','[]'::jsonb);
END;
$function$;

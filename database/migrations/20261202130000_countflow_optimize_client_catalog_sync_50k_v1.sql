-- Optimize 50k+ client catalog synchronization.
-- Replace pair-wise duplicate comparisons with hash-aggregate checks and split
-- SKU/barcode conflicts so existing project identity indexes can be used.
CREATE OR REPLACE FUNCTION counting_private.sync_client_catalog_to_project(
  p_client_id uuid,
  p_project_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_project_client uuid;
  v_source_count integer:=0;
  v_duplicate_count integer:=0;
  v_conflict_count integer:=0;
  v_pending_count integer:=0;
  v_backfill_count integer:=0;
  v_attached integer:=0;
  v_backfilled integer:=0;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT p.client_id INTO v_project_client
  FROM public.count_projects p
  WHERE p.id=p_project_id
  FOR UPDATE;

  IF NOT FOUND OR v_project_client IS DISTINCT FROM p_client_id THEN
    RAISE EXCEPTION 'CLIENT_PROJECT_SCOPE_MISMATCH';
  END IF;

  IF NOT (
    counting_private.is_platform_owner()
    OR counting_private.has_client_permission(p_client_id,'operation.create')
    OR counting_private.has_client_permission(p_client_id,'catalog.manage')
    OR counting_private.has_project_permission(p_project_id,'catalog.attach')
  ) THEN
    RAISE EXCEPTION 'CLIENT_CATALOG_SYNC_PERMISSION_REQUIRED';
  END IF;

  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('countflow-client-catalog-sync:'||p_project_id::text,0)
  );

  WITH source_rows AS MATERIALIZED (
    SELECT
      cp.id AS client_product_id,
      c.id AS catalog_product_id,
      coalesce(nullif(btrim(cp.client_sku),''),nullif(btrim(c.canonical_sku),'')) AS sku,
      coalesce(nullif(btrim(cp.client_barcode),''),nullif(btrim(c.barcode),'')) AS barcode
    FROM public.count_client_products cp
    JOIN public.count_catalog_products c ON c.id=cp.catalog_product_id
    WHERE cp.client_id=p_client_id AND cp.is_active AND c.is_active
  )
  SELECT count(*)::integer INTO v_source_count FROM source_rows;

  IF v_source_count=0 THEN
    RETURN jsonb_build_object('available',0,'attached',0,'backfilled',0,'already_linked',0);
  END IF;

  -- O(n log n) grouping, not an O(n²) row-pair self join.
  WITH source_rows AS MATERIALIZED (
    SELECT
      coalesce(nullif(btrim(cp.client_sku),''),nullif(btrim(c.canonical_sku),'')) AS sku,
      coalesce(nullif(btrim(cp.client_barcode),''),nullif(btrim(c.barcode),'')) AS barcode
    FROM public.count_client_products cp
    JOIN public.count_catalog_products c ON c.id=cp.catalog_product_id
    WHERE cp.client_id=p_client_id AND cp.is_active AND c.is_active
  ),
  duplicate_identities AS (
    SELECT lower(sku) AS identity_value
    FROM source_rows
    WHERE sku IS NOT NULL
    GROUP BY lower(sku)
    HAVING count(*)>1
    UNION ALL
    SELECT lower(barcode) AS identity_value
    FROM source_rows
    WHERE barcode IS NOT NULL
    GROUP BY lower(barcode)
    HAVING count(*)>1
  )
  SELECT count(*)::integer INTO v_duplicate_count FROM duplicate_identities;

  IF v_duplicate_count>0 THEN
    RAISE EXCEPTION 'CLIENT_CATALOG_HAS_DUPLICATE_IDENTITIES:%',v_duplicate_count;
  END IF;

  -- Separate indexed probes allow project SKU and barcode indexes to serve each lookup.
  WITH source_rows AS MATERIALIZED (
    SELECT cp.id AS client_product_id,
      c.id AS catalog_product_id,
      coalesce(nullif(btrim(cp.client_sku),''),nullif(btrim(c.canonical_sku),'')) AS sku,
      coalesce(nullif(btrim(cp.client_barcode),''),nullif(btrim(c.barcode),'')) AS barcode
    FROM public.count_client_products cp
    JOIN public.count_catalog_products c ON c.id=cp.catalog_product_id
    WHERE cp.client_id=p_client_id AND cp.is_active AND c.is_active
  ),
  conflicts AS (
    SELECT src.client_product_id
    FROM source_rows src
    JOIN public.count_products p
      ON p.project_id=p_project_id
     AND lower(btrim(p.sku))=lower(src.sku)
    WHERE src.sku IS NOT NULL
      AND p.catalog_product_id IS DISTINCT FROM src.catalog_product_id
      AND p.client_product_id IS DISTINCT FROM src.client_product_id
    UNION
    SELECT src.client_product_id
    FROM source_rows src
    JOIN public.count_products p
      ON p.project_id=p_project_id
     AND lower(btrim(p.barcode))=lower(src.barcode)
    WHERE src.barcode IS NOT NULL
      AND p.catalog_product_id IS DISTINCT FROM src.catalog_product_id
      AND p.client_product_id IS DISTINCT FROM src.client_product_id
  )
  SELECT count(*)::integer INTO v_conflict_count FROM conflicts;

  IF v_conflict_count>0 THEN
    RAISE EXCEPTION 'PROJECT_PRODUCT_IDENTITY_CONFLICT:%',v_conflict_count;
  END IF;

  WITH source_rows AS MATERIALIZED (
    SELECT cp.id AS client_product_id,c.id AS catalog_product_id
    FROM public.count_client_products cp
    JOIN public.count_catalog_products c ON c.id=cp.catalog_product_id
    WHERE cp.client_id=p_client_id AND cp.is_active AND c.is_active
  )
  SELECT count(*)::integer INTO v_pending_count
  FROM source_rows src
  WHERE NOT EXISTS (
    SELECT 1 FROM public.count_products p
    WHERE p.project_id=p_project_id AND p.catalog_product_id=src.catalog_product_id
  )
  AND NOT EXISTS (
    SELECT 1 FROM public.count_products p
    WHERE p.project_id=p_project_id AND p.client_product_id=src.client_product_id
  );

  SELECT count(*)::integer INTO v_backfill_count
  FROM public.count_products p
  JOIN public.count_client_products cp
    ON cp.client_id=p_client_id
   AND cp.catalog_product_id=p.catalog_product_id
   AND cp.is_active
  WHERE p.project_id=p_project_id
    AND p.client_product_id IS DISTINCT FROM cp.id;

  IF v_pending_count+v_backfill_count>0 AND EXISTS (
    SELECT 1 FROM public.count_sessions s
    WHERE s.project_id=p_project_id
      AND s.status IN ('active','paused','review')
  ) THEN
    RAISE EXCEPTION 'PROJECT_CATALOG_ATTACHMENT_BLOCKED_DURING_OPEN_SESSION';
  END IF;

  UPDATE public.count_products p
  SET client_product_id=cp.id
  FROM public.count_client_products cp
  WHERE cp.client_id=p_client_id
    AND cp.is_active
    AND p.project_id=p_project_id
    AND p.catalog_product_id=cp.catalog_product_id
    AND p.client_product_id IS DISTINCT FROM cp.id;
  GET DIAGNOSTICS v_backfilled=ROW_COUNT;

  INSERT INTO public.count_products(
    project_id,sku,barcode,name,category,base_unit,units,expected_qty,
    image_url,is_active,catalog_product_id,client_product_id
  )
  SELECT
    p_project_id,
    coalesce(nullif(btrim(cp.client_sku),''),nullif(btrim(c.canonical_sku),'')),
    coalesce(nullif(btrim(cp.client_barcode),''),nullif(btrim(c.barcode),'')),
    coalesce(nullif(btrim(cp.name_override),''),c.name),
    coalesce(nullif(btrim(cp.category_override),''),c.category),
    coalesce(nullif(btrim(cp.base_unit_override),''),c.base_unit),
    coalesce(cp.units_override,c.units,'[]'::jsonb),
    NULL,
    c.image_storage_path,
    true,
    c.id,
    cp.id
  FROM public.count_client_products cp
  JOIN public.count_catalog_products c ON c.id=cp.catalog_product_id
  WHERE cp.client_id=p_client_id
    AND cp.is_active
    AND c.is_active
    AND coalesce(
      nullif(btrim(cp.client_sku),''),
      nullif(btrim(c.canonical_sku),''),
      nullif(btrim(cp.client_barcode),''),
      nullif(btrim(c.barcode),'')
    ) IS NOT NULL
    AND NOT EXISTS (
      SELECT 1 FROM public.count_products p
      WHERE p.project_id=p_project_id AND p.catalog_product_id=c.id
    )
    AND NOT EXISTS (
      SELECT 1 FROM public.count_products p
      WHERE p.project_id=p_project_id AND p.client_product_id=cp.id
    );

  GET DIAGNOSTICS v_attached=ROW_COUNT;

  RETURN jsonb_build_object(
    'available',v_source_count,
    'attached',v_attached,
    'backfilled',v_backfilled,
    'already_linked',greatest(v_source_count-v_attached-v_backfilled,0)
  );
END;
$function$;

REVOKE ALL ON FUNCTION counting_private.sync_client_catalog_to_project(uuid,uuid)
  FROM PUBLIC,anon,authenticated;

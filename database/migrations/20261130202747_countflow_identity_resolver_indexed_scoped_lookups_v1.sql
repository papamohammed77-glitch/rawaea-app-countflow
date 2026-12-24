
CREATE INDEX IF NOT EXISTS count_catalog_products_sku_ci_idx
  ON public.count_catalog_products (lower(btrim(canonical_sku)))
  WHERE canonical_sku IS NOT NULL AND btrim(canonical_sku)<>'';
CREATE INDEX IF NOT EXISTS count_client_products_sku_ci_idx
  ON public.count_client_products (client_id,lower(btrim(client_sku)))
  WHERE client_sku IS NOT NULL AND btrim(client_sku)<>'';
CREATE INDEX IF NOT EXISTS count_products_project_sku_ci_idx
  ON public.count_products (project_id,lower(btrim(sku)))
  WHERE sku IS NOT NULL AND btrim(sku)<>'';

CREATE OR REPLACE FUNCTION counting_private.resolve_item_identity_scoped(
  p_barcode text,p_sku text,p_client_sku text,p_client_id uuid,p_project_id uuid,
  p_project_product_id uuid,p_catalog_product_id uuid
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE
  v_barcode text:=nullif(lower(btrim(p_barcode)),'');
  v_raw_barcode text:=nullif(btrim(p_barcode),'');
  v_sku text:=nullif(lower(btrim(p_sku)),'');
  v_client_sku text:=nullif(lower(btrim(p_client_sku)),'');
  v_catalog_ids uuid[]:=ARRAY[]::uuid[];
  v_legacy_ids uuid[]:=ARRAY[]::uuid[];
  v_catalog_id uuid;
  v_legacy_id uuid;
  v_catalog_count integer:=0;
  v_legacy_count integer:=0;
  v_matches jsonb:='[]'::jsonb;
BEGIN
  SELECT coalesce(array_agg(DISTINCT ids.catalog_product_id),ARRAY[]::uuid[])
  INTO v_catalog_ids
  FROM (
    SELECT p.id AS catalog_product_id
    FROM public.count_catalog_products p
    WHERE v_barcode IS NOT NULL AND lower(btrim(p.barcode))=v_barcode
    UNION
    SELECT p.id
    FROM public.count_catalog_products p
    WHERE v_sku IS NOT NULL AND lower(btrim(p.canonical_sku))=v_sku
    UNION
    SELECT i.catalog_product_id
    FROM public.count_catalog_product_identifiers i
    WHERE v_barcode IS NOT NULL AND i.identifier_type IN ('barcode','gtin','ean','upc')
      AND i.normalized_value=v_barcode
    UNION
    SELECT i.catalog_product_id
    FROM public.count_catalog_product_identifiers i
    WHERE v_sku IS NOT NULL AND i.identifier_type IN ('manufacturer_sku','platform_sku','legacy_code')
      AND i.normalized_value=v_sku
    UNION
    SELECT cp.catalog_product_id
    FROM public.count_client_products cp
    WHERE p_client_id IS NOT NULL AND v_barcode IS NOT NULL
      AND cp.client_id=p_client_id AND lower(cp.client_barcode)=v_barcode
    UNION
    SELECT cp.catalog_product_id
    FROM public.count_client_products cp
    WHERE p_client_id IS NOT NULL AND v_client_sku IS NOT NULL
      AND cp.client_id=p_client_id AND lower(btrim(cp.client_sku))=v_client_sku
    UNION
    SELECT cp.catalog_product_id
    FROM public.count_client_products cp
    WHERE p_client_id IS NOT NULL AND v_raw_barcode IS NOT NULL
      AND cp.client_id=p_client_id
      AND coalesce(cp.units_override,'[]'::jsonb) @> jsonb_build_array(jsonb_build_object('barcode',v_raw_barcode))
    UNION
    SELECT p.catalog_product_id
    FROM public.count_products p
    WHERE p_project_id IS NOT NULL AND v_barcode IS NOT NULL
      AND p.project_id=p_project_id AND lower(btrim(p.barcode))=v_barcode
      AND p.catalog_product_id IS NOT NULL
    UNION
    SELECT p.catalog_product_id
    FROM public.count_products p
    WHERE p_project_id IS NOT NULL AND v_sku IS NOT NULL
      AND p.project_id=p_project_id AND lower(btrim(p.sku))=v_sku
      AND p.catalog_product_id IS NOT NULL
    UNION
    SELECT p.catalog_product_id
    FROM public.count_products p
    WHERE p_project_id IS NOT NULL AND p_project_product_id IS NOT NULL
      AND p.project_id=p_project_id AND p.id=p_project_product_id
      AND p.catalog_product_id IS NOT NULL
    UNION
    SELECT p.catalog_product_id
    FROM public.count_products p
    WHERE p_project_id IS NOT NULL AND v_raw_barcode IS NOT NULL
      AND p.project_id=p_project_id AND p.catalog_product_id IS NOT NULL
      AND p.units @> jsonb_build_array(jsonb_build_object('barcode',v_raw_barcode))
    UNION
    SELECT p_catalog_product_id
    WHERE p_catalog_product_id IS NOT NULL
      AND EXISTS(SELECT 1 FROM public.count_catalog_products p WHERE p.id=p_catalog_product_id)
  ) ids
  WHERE ids.catalog_product_id IS NOT NULL;

  SELECT coalesce(array_agg(p.id ORDER BY p.id),ARRAY[]::uuid[])
  INTO v_legacy_ids
  FROM public.count_products p
  WHERE p_project_id IS NOT NULL AND p.project_id=p_project_id AND p.catalog_product_id IS NULL
    AND (
      (p_project_product_id IS NOT NULL AND p.id=p_project_product_id)
      OR (v_barcode IS NOT NULL AND lower(btrim(p.barcode))=v_barcode)
      OR (v_sku IS NOT NULL AND lower(btrim(p.sku))=v_sku)
      OR (v_raw_barcode IS NOT NULL AND p.units @> jsonb_build_array(jsonb_build_object('barcode',v_raw_barcode)))
    );

  v_catalog_count:=coalesce(array_length(v_catalog_ids,1),0);
  v_legacy_count:=coalesce(array_length(v_legacy_ids,1),0);

  IF v_catalog_count>1 OR v_legacy_count>1 OR (v_catalog_count=1 AND v_legacy_count=1) THEN
    SELECT coalesce(jsonb_agg(jsonb_build_object('catalog_product_id',id,'kind','catalog')),'[]'::jsonb)
    INTO v_matches FROM unnest(v_catalog_ids) x(id);
    v_matches:=v_matches||coalesce((
      SELECT jsonb_agg(jsonb_build_object('project_product_id',id,'kind','unlinked_project'))
      FROM unnest(v_legacy_ids) x(id)
    ),'[]'::jsonb);
    RETURN jsonb_build_object('status','CONFLICT','matches',v_matches);
  END IF;

  IF v_catalog_count=1 THEN
    v_catalog_id:=v_catalog_ids[1];
    RETURN jsonb_build_object('status','EXISTS','catalog_product_id',v_catalog_id,
      'legacy_project_product_id',NULL,
      'matches',jsonb_build_array(jsonb_build_object('catalog_product_id',v_catalog_id,'kind','catalog')));
  END IF;
  IF v_legacy_count=1 THEN
    v_legacy_id:=v_legacy_ids[1];
    RETURN jsonb_build_object('status','LEGACY_TARGET','catalog_product_id',NULL,
      'legacy_project_product_id',v_legacy_id,
      'matches',jsonb_build_array(jsonb_build_object('project_product_id',v_legacy_id,'kind','legacy_target')));
  END IF;
  RETURN jsonb_build_object('status','NOT_FOUND','matches','[]'::jsonb);
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.assert_unique_product_barcodes(
  p_scope text,p_scope_id uuid,p_item_id uuid,p_catalog_product_id uuid,p_primary_barcode text,p_units jsonb
)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE
  v_row record;
  v_duplicate boolean;
BEGIN
  IF p_scope NOT IN ('GLOBAL','CLIENT','PROJECT') THEN RAISE EXCEPTION 'INVALID_ITEM_BARCODE_SCOPE'; END IF;
  IF p_scope IN ('CLIENT','PROJECT') AND p_scope_id IS NULL THEN RAISE EXCEPTION 'ITEM_BARCODE_SCOPE_ID_REQUIRED'; END IF;

  FOR v_row IN
    SELECT DISTINCT btrim(code) AS raw_code,lower(btrim(code)) AS normalized_code
    FROM (
      SELECT nullif(btrim(p_primary_barcode),'') AS code
      UNION ALL
      SELECT nullif(btrim(value->>'barcode'),'')
      FROM jsonb_array_elements(coalesce(p_units,'[]'::jsonb)) AS x(value)
      WHERE jsonb_typeof(value)='object'
    ) src
    WHERE code IS NOT NULL
  LOOP
    PERFORM pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended('countflow-item-barcode:'||v_row.normalized_code,0)
    );

    SELECT EXISTS(
      SELECT 1 FROM public.count_catalog_products p
      WHERE p.id IS DISTINCT FROM p_catalog_product_id
        AND lower(btrim(p.barcode))=v_row.normalized_code
    )
    OR EXISTS(
      SELECT 1 FROM public.count_catalog_product_identifiers i
      WHERE i.catalog_product_id IS DISTINCT FROM p_catalog_product_id
        AND i.identifier_type IN ('barcode','gtin','ean','upc')
        AND i.normalized_value=v_row.normalized_code
    )
    OR (
      p_scope='CLIENT'
      AND EXISTS(
        SELECT 1 FROM public.count_client_products cp
        WHERE cp.client_id=p_scope_id AND cp.id IS DISTINCT FROM p_item_id
          AND lower(cp.client_barcode)=v_row.normalized_code
      )
    )
    OR (
      p_scope='CLIENT'
      AND EXISTS(
        SELECT 1 FROM public.count_client_products cp
        WHERE cp.client_id=p_scope_id AND cp.id IS DISTINCT FROM p_item_id
          AND cp.units_override @> jsonb_build_array(jsonb_build_object('barcode',v_row.raw_code))
      )
    )
    OR (
      p_scope='PROJECT'
      AND EXISTS(
        SELECT 1 FROM public.count_products p
        WHERE p.project_id=p_scope_id AND p.id IS DISTINCT FROM p_item_id
          AND p.catalog_product_id IS DISTINCT FROM p_catalog_product_id
          AND lower(btrim(p.barcode))=v_row.normalized_code
      )
    )
    OR (
      p_scope='PROJECT'
      AND EXISTS(
        SELECT 1 FROM public.count_products p
        WHERE p.project_id=p_scope_id AND p.id IS DISTINCT FROM p_item_id
          AND p.catalog_product_id IS DISTINCT FROM p_catalog_product_id
          AND p.units @> jsonb_build_array(jsonb_build_object('barcode',v_row.raw_code))
      )
    )
    INTO v_duplicate;

    IF v_duplicate THEN
      RAISE EXCEPTION USING ERRCODE='23505',MESSAGE='ITEM_BARCODE_ALREADY_ASSIGNED_IN_SCOPE';
    END IF;
  END LOOP;
END;
$function$;

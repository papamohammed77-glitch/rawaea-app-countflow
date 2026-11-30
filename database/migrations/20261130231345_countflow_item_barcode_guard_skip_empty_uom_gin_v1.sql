-- LVE-2026-12-01: skip alternate-unit GIN probes for items with no unit barcodes.
-- Primary barcode checks remain unconditional; alternate-unit collision checks remain mandatory when any are supplied.
CREATE OR REPLACE FUNCTION counting_private.assert_unique_product_barcodes(p_scope text, p_scope_id uuid, p_item_id uuid, p_catalog_product_id uuid, p_primary_barcode text, p_units jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_row record;
  v_duplicate boolean;
  v_has_unit_barcodes boolean := false;
BEGIN
  IF p_scope NOT IN ('GLOBAL','CLIENT','PROJECT') THEN RAISE EXCEPTION 'INVALID_ITEM_BARCODE_SCOPE'; END IF;
  IF p_scope IN ('CLIENT','PROJECT') AND p_scope_id IS NULL THEN RAISE EXCEPTION 'ITEM_BARCODE_SCOPE_ID_REQUIRED'; END IF;

  SELECT EXISTS(
    SELECT 1 FROM jsonb_array_elements(coalesce(p_units,'[]'::jsonb)) AS x(value)
    WHERE jsonb_typeof(value)='object'
      AND nullif(btrim(value->>'barcode'),'') IS NOT NULL
  ) INTO v_has_unit_barcodes;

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
    IF p_scope IN ('CLIENT','PROJECT') THEN
      PERFORM pg_catalog.pg_advisory_xact_lock(
        pg_catalog.hashtextextended(
          'countflow-'||lower(p_scope)||'-'||p_scope_id::text||':'||v_row.normalized_code,0
        )
      );
    END IF;

    SELECT EXISTS(
      SELECT 1 FROM public.count_catalog_products p
      WHERE p.id IS DISTINCT FROM p_catalog_product_id
        AND p.barcode IS NOT NULL AND btrim(p.barcode)<>''
        AND lower(btrim(p.barcode))=v_row.normalized_code
    ) OR EXISTS(
      SELECT 1 FROM public.count_catalog_product_identifiers i
      WHERE i.catalog_product_id IS DISTINCT FROM p_catalog_product_id
        AND i.identifier_type IN ('barcode','gtin','ean','upc')
        AND i.normalized_value IS NOT NULL AND btrim(i.normalized_value)<>''
        AND lower(btrim(i.normalized_value))=v_row.normalized_code
    ) INTO v_duplicate;

    IF NOT v_duplicate AND p_scope='CLIENT' THEN
      SELECT EXISTS(
        SELECT 1 FROM public.count_client_products cp
        WHERE cp.client_id=p_scope_id AND cp.id IS DISTINCT FROM p_item_id
          AND cp.client_barcode IS NOT NULL
          AND lower(cp.client_barcode)=v_row.normalized_code
      ) INTO v_duplicate;
      IF NOT v_duplicate AND v_has_unit_barcodes THEN
        SELECT EXISTS(
          SELECT 1 FROM public.count_client_products cp
          WHERE cp.client_id=p_scope_id AND cp.id IS DISTINCT FROM p_item_id
            AND cp.units_override IS NOT NULL
            AND cp.units_override @> jsonb_build_array(jsonb_build_object('barcode',v_row.raw_code))
        ) INTO v_duplicate;
      END IF;
    ELSIF NOT v_duplicate AND p_scope='PROJECT' THEN
      SELECT EXISTS(
        SELECT 1 FROM public.count_products p
        WHERE p.project_id=p_scope_id AND p.id IS DISTINCT FROM p_item_id
          AND p.catalog_product_id IS DISTINCT FROM p_catalog_product_id
          AND p.barcode IS NOT NULL AND btrim(p.barcode)<>''
          AND lower(btrim(p.barcode))=v_row.normalized_code
      ) INTO v_duplicate;
      IF NOT v_duplicate AND v_has_unit_barcodes THEN
        SELECT EXISTS(
          SELECT 1 FROM public.count_products p
          WHERE p.project_id=p_scope_id AND p.id IS DISTINCT FROM p_item_id
            AND p.catalog_product_id IS DISTINCT FROM p_catalog_product_id
            AND p.units @> jsonb_build_array(jsonb_build_object('barcode',v_row.raw_code))
        ) INTO v_duplicate;
      END IF;
    END IF;

    IF v_duplicate THEN RAISE EXCEPTION USING ERRCODE='23505',MESSAGE='ITEM_BARCODE_ALREADY_ASSIGNED_IN_SCOPE'; END IF;
  END LOOP;
END;
$function$;

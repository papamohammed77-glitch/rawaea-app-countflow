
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
    -- Do not hold one transaction-level lock per Master barcode. Master
    -- primary/UoM codes are protected atomically by the unique identifier
    -- index and the AFTER trigger below, avoiding the 64K lock-table ceiling.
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
        AND lower(btrim(p.barcode))=v_row.normalized_code
    ) OR EXISTS(
      SELECT 1 FROM public.count_catalog_product_identifiers i
      WHERE i.catalog_product_id IS DISTINCT FROM p_catalog_product_id
        AND i.identifier_type IN ('barcode','gtin','ean','upc')
        AND i.normalized_value=v_row.normalized_code
    ) INTO v_duplicate;

    IF NOT v_duplicate AND p_scope='CLIENT' THEN
      SELECT EXISTS(
        SELECT 1 FROM public.count_client_products cp
        WHERE cp.client_id=p_scope_id AND cp.id IS DISTINCT FROM p_item_id
          AND lower(cp.client_barcode)=v_row.normalized_code
      ) OR EXISTS(
        SELECT 1 FROM public.count_client_products cp
        WHERE cp.client_id=p_scope_id AND cp.id IS DISTINCT FROM p_item_id
          AND cp.units_override @> jsonb_build_array(jsonb_build_object('barcode',v_row.raw_code))
      ) INTO v_duplicate;
    ELSIF NOT v_duplicate AND p_scope='PROJECT' THEN
      SELECT EXISTS(
        SELECT 1 FROM public.count_products p
        WHERE p.project_id=p_scope_id AND p.id IS DISTINCT FROM p_item_id
          AND p.catalog_product_id IS DISTINCT FROM p_catalog_product_id
          AND lower(btrim(p.barcode))=v_row.normalized_code
      ) OR EXISTS(
        SELECT 1 FROM public.count_products p
        WHERE p.project_id=p_scope_id AND p.id IS DISTINCT FROM p_item_id
          AND p.catalog_product_id IS DISTINCT FROM p_catalog_product_id
          AND p.units @> jsonb_build_array(jsonb_build_object('barcode',v_row.raw_code))
      ) INTO v_duplicate;
    END IF;

    IF v_duplicate THEN
      RAISE EXCEPTION USING ERRCODE='23505',MESSAGE='ITEM_BARCODE_ALREADY_ASSIGNED_IN_SCOPE';
    END IF;
  END LOOP;
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.sync_item_identity_aliases()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE
  v_code text;
  v_inserted integer;
BEGIN
  IF TG_TABLE_NAME<>'count_catalog_products' THEN RETURN NEW; END IF;

  FOR v_code IN
    SELECT DISTINCT btrim(code)
    FROM (
      SELECT nullif(NEW.barcode,'') AS code
      UNION ALL
      SELECT nullif(value->>'barcode','')
      FROM jsonb_array_elements(coalesce(NEW.units,'[]'::jsonb)) AS x(value)
      WHERE jsonb_typeof(value)='object'
    ) s
    WHERE code IS NOT NULL AND length(btrim(code)) BETWEEN 1 AND 100
  LOOP
    INSERT INTO public.count_catalog_product_identifiers(
      catalog_product_id,identifier_type,identifier_value,source
    )
    VALUES(NEW.id,'barcode',v_code,'platform')
    ON CONFLICT DO NOTHING;

    GET DIAGNOSTICS v_inserted=ROW_COUNT;
    IF v_inserted=0 AND NOT EXISTS(
      SELECT 1 FROM public.count_catalog_product_identifiers i
      WHERE i.catalog_product_id=NEW.id
        AND i.identifier_type='barcode'
        AND i.normalized_value=lower(btrim(v_code))
    ) THEN
      RAISE EXCEPTION USING ERRCODE='23505',MESSAGE='ITEM_BARCODE_ALREADY_ASSIGNED_SYSTEM_WIDE';
    END IF;
  END LOOP;
  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION counting_private.assert_unique_product_barcodes(text,uuid,uuid,uuid,text,jsonb) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION counting_private.sync_item_identity_aliases() FROM PUBLIC,anon,authenticated;

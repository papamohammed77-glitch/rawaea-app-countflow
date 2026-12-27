-- LVE-2026-11-30: make scoped identity probes match existing partial B-tree/GIN index predicates.
-- No identity scope or matching semantics are changed; null/blank identifiers were excluded before these probes already.
CREATE OR REPLACE FUNCTION counting_private.resolve_item_identity_scoped(p_barcode text, p_sku text, p_client_sku text, p_client_id uuid, p_project_id uuid, p_project_product_id uuid, p_catalog_product_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_barcode text:=nullif(lower(btrim(p_barcode)),'');
  v_raw_barcode text:=nullif(btrim(p_barcode),'');
  v_sku text:=nullif(lower(btrim(p_sku)),'');
  v_client_sku text:=nullif(lower(btrim(p_client_sku)),'');
  v_catalog_ids uuid[]:=ARRAY[]::uuid[];
  v_hits uuid[];
  v_legacy_ids uuid[]:=ARRAY[]::uuid[];
  v_catalog_id uuid;
  v_legacy_id uuid;
  v_catalog_count integer:=0;
  v_legacy_count integer:=0;
  v_matches jsonb:='[]'::jsonb;
BEGIN
  -- Global Master identifiers. Each probe is isolated so the matching B-tree
  -- index is selected without forcing a scan of project/client tables.
  IF v_barcode IS NOT NULL THEN
    SELECT coalesce(array_agg(p.id),ARRAY[]::uuid[]) INTO v_hits
    FROM public.count_catalog_products p
    WHERE p.barcode IS NOT NULL AND btrim(p.barcode)<>'' AND lower(btrim(p.barcode))=v_barcode;
    v_catalog_ids:=v_catalog_ids||v_hits;

    SELECT coalesce(array_agg(i.catalog_product_id),ARRAY[]::uuid[]) INTO v_hits
    FROM public.count_catalog_product_identifiers i
    WHERE i.identifier_type IN ('barcode','gtin','ean','upc') AND i.normalized_value IS NOT NULL AND btrim(i.normalized_value)<>'' AND i.normalized_value=v_barcode;
    v_catalog_ids:=v_catalog_ids||v_hits;
  END IF;

  IF v_sku IS NOT NULL THEN
    SELECT coalesce(array_agg(p.id),ARRAY[]::uuid[]) INTO v_hits
    FROM public.count_catalog_products p
    WHERE p.canonical_sku IS NOT NULL AND btrim(p.canonical_sku)<>'' AND lower(btrim(p.canonical_sku))=v_sku;
    v_catalog_ids:=v_catalog_ids||v_hits;

    SELECT coalesce(array_agg(i.catalog_product_id),ARRAY[]::uuid[]) INTO v_hits
    FROM public.count_catalog_product_identifiers i
    WHERE i.identifier_type IN ('manufacturer_sku','platform_sku','legacy_code') AND i.normalized_value IS NOT NULL AND btrim(i.normalized_value)<>'' AND i.normalized_value=v_sku;
    v_catalog_ids:=v_catalog_ids||v_hits;
  END IF;

  -- Client-local identifiers are only searched inside the selected client.
  IF p_client_id IS NOT NULL AND v_barcode IS NOT NULL THEN
    SELECT coalesce(array_agg(cp.catalog_product_id),ARRAY[]::uuid[]) INTO v_hits
    FROM public.count_client_products cp
    WHERE cp.client_id=p_client_id AND cp.client_barcode IS NOT NULL AND lower(cp.client_barcode)=v_barcode;
    v_catalog_ids:=v_catalog_ids||v_hits;
  END IF;

  IF p_client_id IS NOT NULL AND v_client_sku IS NOT NULL THEN
    SELECT coalesce(array_agg(cp.catalog_product_id),ARRAY[]::uuid[]) INTO v_hits
    FROM public.count_client_products cp
    WHERE cp.client_id=p_client_id AND cp.client_sku IS NOT NULL AND btrim(cp.client_sku)<>'' AND lower(btrim(cp.client_sku))=v_client_sku;
    v_catalog_ids:=v_catalog_ids||v_hits;
  END IF;

  IF p_client_id IS NOT NULL AND v_raw_barcode IS NOT NULL THEN
    SELECT coalesce(array_agg(cp.catalog_product_id),ARRAY[]::uuid[]) INTO v_hits
    FROM public.count_client_products cp
    WHERE cp.client_id=p_client_id AND cp.units_override IS NOT NULL
      AND cp.units_override @> jsonb_build_array(jsonb_build_object('barcode',v_raw_barcode));
    v_catalog_ids:=v_catalog_ids||v_hits;
  END IF;

  -- Project-local identifiers are only searched inside the current project.
  IF p_project_id IS NOT NULL AND v_barcode IS NOT NULL THEN
    SELECT coalesce(array_agg(p.catalog_product_id),ARRAY[]::uuid[]) INTO v_hits
    FROM public.count_products p
    WHERE p.project_id=p_project_id AND p.barcode IS NOT NULL AND btrim(p.barcode)<>'' AND lower(btrim(p.barcode))=v_barcode AND p.catalog_product_id IS NOT NULL;
    v_catalog_ids:=v_catalog_ids||v_hits;
  END IF;

  IF p_project_id IS NOT NULL AND v_sku IS NOT NULL THEN
    SELECT coalesce(array_agg(p.catalog_product_id),ARRAY[]::uuid[]) INTO v_hits
    FROM public.count_products p
    WHERE p.project_id=p_project_id AND p.sku IS NOT NULL AND btrim(p.sku)<>'' AND lower(btrim(p.sku))=v_sku AND p.catalog_product_id IS NOT NULL;
    v_catalog_ids:=v_catalog_ids||v_hits;
  END IF;

  IF p_project_id IS NOT NULL AND p_project_product_id IS NOT NULL THEN
    SELECT coalesce(array_agg(p.catalog_product_id),ARRAY[]::uuid[]) INTO v_hits
    FROM public.count_products p
    WHERE p.project_id=p_project_id AND p.id=p_project_product_id AND p.catalog_product_id IS NOT NULL;
    v_catalog_ids:=v_catalog_ids||v_hits;
  END IF;

  IF p_project_id IS NOT NULL AND v_raw_barcode IS NOT NULL THEN
    SELECT coalesce(array_agg(p.catalog_product_id),ARRAY[]::uuid[]) INTO v_hits
    FROM public.count_products p
    WHERE p.project_id=p_project_id AND p.catalog_product_id IS NOT NULL
      AND p.units @> jsonb_build_array(jsonb_build_object('barcode',v_raw_barcode));
    v_catalog_ids:=v_catalog_ids||v_hits;
  END IF;

  IF p_catalog_product_id IS NOT NULL THEN
    IF EXISTS(SELECT 1 FROM public.count_catalog_products p WHERE p.id=p_catalog_product_id) THEN
      v_catalog_ids:=v_catalog_ids||ARRAY[p_catalog_product_id];
    END IF;
  END IF;

  SELECT coalesce(array_agg(DISTINCT id),ARRAY[]::uuid[])
  INTO v_catalog_ids FROM unnest(v_catalog_ids) x(id);

  -- Legacy, not-yet-linked project rows can only match in the current project.
  IF p_project_id IS NOT NULL THEN
    IF p_project_product_id IS NOT NULL THEN
      SELECT coalesce(array_agg(p.id),ARRAY[]::uuid[]) INTO v_hits
      FROM public.count_products p
      WHERE p.project_id=p_project_id AND p.id=p_project_product_id AND p.catalog_product_id IS NULL;
      v_legacy_ids:=v_legacy_ids||v_hits;
    END IF;
    IF v_barcode IS NOT NULL THEN
      SELECT coalesce(array_agg(p.id),ARRAY[]::uuid[]) INTO v_hits
      FROM public.count_products p
      WHERE p.project_id=p_project_id AND p.catalog_product_id IS NULL AND p.barcode IS NOT NULL AND btrim(p.barcode)<>'' AND lower(btrim(p.barcode))=v_barcode;
      v_legacy_ids:=v_legacy_ids||v_hits;
    END IF;
    IF v_sku IS NOT NULL THEN
      SELECT coalesce(array_agg(p.id),ARRAY[]::uuid[]) INTO v_hits
      FROM public.count_products p
      WHERE p.project_id=p_project_id AND p.catalog_product_id IS NULL AND p.sku IS NOT NULL AND btrim(p.sku)<>'' AND lower(btrim(p.sku))=v_sku;
      v_legacy_ids:=v_legacy_ids||v_hits;
    END IF;
    IF v_raw_barcode IS NOT NULL THEN
      SELECT coalesce(array_agg(p.id),ARRAY[]::uuid[]) INTO v_hits
      FROM public.count_products p
      WHERE p.project_id=p_project_id AND p.catalog_product_id IS NULL
        AND p.units @> jsonb_build_array(jsonb_build_object('barcode',v_raw_barcode));
      v_legacy_ids:=v_legacy_ids||v_hits;
    END IF;
    SELECT coalesce(array_agg(DISTINCT id),ARRAY[]::uuid[])
    INTO v_legacy_ids FROM unnest(v_legacy_ids) x(id);
  END IF;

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

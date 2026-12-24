
-- CountFlow item identity unification. No new tables; existing Master, Client, Project
-- contracts are retained. Existing project rows are linked only when explicitly written.
CREATE UNIQUE INDEX IF NOT EXISTS count_catalog_identifiers_barcode_global_uq
  ON public.count_catalog_product_identifiers (lower(btrim(normalized_value)))
  WHERE identifier_type IN ('barcode','gtin','ean','upc')
    AND normalized_value IS NOT NULL AND btrim(normalized_value) <> '';

CREATE UNIQUE INDEX IF NOT EXISTS count_products_project_catalog_uq
  ON public.count_products (project_id,catalog_product_id)
  WHERE catalog_product_id IS NOT NULL;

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
    AND ((v_barcode IS NOT NULL AND lower(btrim(coalesce(p.barcode,'')))=v_barcode)
      OR (v_sku IS NOT NULL AND p_project_id IS NOT NULL AND p.project_id=p_project_id
          AND lower(btrim(coalesce(p.sku,'')))=v_sku)
      OR (v_barcode IS NOT NULL AND EXISTS (
        SELECT 1 FROM jsonb_array_elements(coalesce(p.units,'[]'::jsonb)) u(value)
        WHERE lower(btrim(coalesce(u.value->>'barcode','')))=v_barcode
      )));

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

REVOKE ALL ON FUNCTION counting_private.resolve_item_identity(text,text,uuid,uuid,uuid,uuid) FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION counting_private.assert_unique_product_barcodes(
  p_scope text,p_scope_id uuid,p_item_id uuid,p_catalog_product_id uuid,
  p_primary_barcode text,p_units jsonb
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_code text;
  v_duplicate boolean;
BEGIN
  FOR v_code IN
    SELECT DISTINCT lower(btrim(code))
    FROM (
      SELECT nullif(btrim(p_primary_barcode),'') AS code
      UNION ALL
      SELECT nullif(btrim(value->>'barcode'),'')
      FROM jsonb_array_elements(coalesce(p_units,'[]'::jsonb)) AS x(value)
      WHERE jsonb_typeof(value)='object'
    ) s
    WHERE code IS NOT NULL
    ORDER BY 1
  LOOP
    PERFORM pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended('countflow-item-barcode:'||v_code,0)
    );

    SELECT
      EXISTS(
        SELECT 1 FROM public.count_catalog_products p
        WHERE p.id IS DISTINCT FROM p_catalog_product_id
          AND (lower(btrim(coalesce(p.barcode,'')))=v_code OR EXISTS(
            SELECT 1 FROM jsonb_array_elements(coalesce(p.units,'[]'::jsonb)) u(value)
            WHERE lower(btrim(coalesce(u.value->>'barcode','')))=v_code
          ))
      )
      OR EXISTS(
        SELECT 1 FROM public.count_catalog_product_identifiers i
        WHERE i.catalog_product_id IS DISTINCT FROM p_catalog_product_id
          AND i.identifier_type IN ('barcode','gtin','ean','upc')
          AND lower(btrim(coalesce(i.normalized_value,i.identifier_value)))=v_code
      )
      OR EXISTS(
        SELECT 1 FROM public.count_client_products cp
        WHERE cp.catalog_product_id IS DISTINCT FROM p_catalog_product_id
          AND (lower(btrim(coalesce(cp.client_barcode,'')))=v_code OR EXISTS(
            SELECT 1 FROM jsonb_array_elements(coalesce(cp.units_override,'[]'::jsonb)) u(value)
            WHERE lower(btrim(coalesce(u.value->>'barcode','')))=v_code
          ))
      )
      OR EXISTS(
        SELECT 1 FROM public.count_products p
        WHERE p.id IS DISTINCT FROM p_item_id
          AND p.catalog_product_id IS DISTINCT FROM p_catalog_product_id
          AND (lower(btrim(coalesce(p.barcode,'')))=v_code OR EXISTS(
            SELECT 1 FROM jsonb_array_elements(coalesce(p.units,'[]'::jsonb)) u(value)
            WHERE lower(btrim(coalesce(u.value->>'barcode','')))=v_code
          ))
      )
    INTO v_duplicate;

    IF v_duplicate THEN
      RAISE EXCEPTION USING ERRCODE='23505',MESSAGE='ITEM_BARCODE_ALREADY_ASSIGNED_SYSTEM_WIDE';
    END IF;
  END LOOP;
END;
$function$;

-- Compatibility wrapper for any older server-side caller using the original signature.
CREATE OR REPLACE FUNCTION counting_private.assert_unique_product_barcodes(
  p_scope text,p_scope_id uuid,p_item_id uuid,p_primary_barcode text,p_units jsonb
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE v_catalog_product_id uuid;
BEGIN
  IF p_scope='GLOBAL' THEN
    v_catalog_product_id:=p_item_id;
  ELSIF p_scope='CLIENT' THEN
    SELECT catalog_product_id INTO v_catalog_product_id FROM public.count_client_products WHERE id=p_item_id;
  ELSIF p_scope='PROJECT' THEN
    SELECT catalog_product_id INTO v_catalog_product_id FROM public.count_products WHERE id=p_item_id;
  ELSE
    RAISE EXCEPTION 'INVALID_ITEM_BARCODE_SCOPE';
  END IF;
  PERFORM counting_private.assert_unique_product_barcodes(
    p_scope,p_scope_id,p_item_id,v_catalog_product_id,p_primary_barcode,p_units
  );
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.validate_global_product_master()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_meta jsonb;
  v_item_kind text;
  v_barcode_type text;
  v_unit_class text;
  v_auto_barcode boolean;
BEGIN
  NEW.canonical_sku:=nullif(btrim(NEW.canonical_sku),'');
  NEW.base_unit:=nullif(btrim(NEW.base_unit),'');
  IF NEW.base_unit IS NULL THEN RAISE EXCEPTION 'PRODUCT_BASE_UNIT_REQUIRED'; END IF;
  v_auto_barcode:=nullif(btrim(NEW.barcode),'') IS NULL;
  IF NEW.canonical_sku IS NULL THEN
    NEW.canonical_sku:='CFI-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,24));
  END IF;
  IF v_auto_barcode THEN
    NEW.barcode:='CFI-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,24));
  ELSE
    NEW.barcode:=btrim(NEW.barcode);
  END IF;
  SELECT value INTO v_meta FROM jsonb_array_elements(coalesce(NEW.units,'[]'::jsonb)) AS x(value)
  WHERE value->>'__countflow_unit_meta'='true' LIMIT 1;
  v_unit_class:=coalesce(nullif(v_meta->>'unit_class',''),counting_private.infer_item_unit_class(NEW.base_unit));
  v_item_kind:=coalesce(nullif(v_meta->>'item_kind',''),CASE WHEN v_auto_barcode THEN
    CASE WHEN v_unit_class='mass' THEN 'WEIGHED' ELSE 'NO_BARCODE' END
    WHEN v_unit_class='mass' THEN 'WEIGHED' ELSE 'BARCODED' END);
  v_barcode_type:=counting_private.resolve_item_barcode_type(NEW.barcode,coalesce(v_meta->>'barcode_type',CASE WHEN v_auto_barcode THEN 'INTERNAL' ELSE 'AUTO' END));
  NEW.units:=counting_private.normalize_product_units(coalesce(NEW.units,'[]'::jsonb),NEW.base_unit,NEW.barcode,v_barcode_type,v_item_kind);
  PERFORM counting_private.assert_unique_product_barcodes(
    'GLOBAL',NULL,NEW.id,NEW.id,NEW.barcode,NEW.units
  );
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.validate_client_product_units()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_meta jsonb;
  v_item_kind text;
  v_barcode_type text;
  v_unit_class text;
BEGIN
  IF NEW.client_barcode IS NOT NULL THEN
    NEW.client_barcode:=btrim(NEW.client_barcode);
    SELECT value INTO v_meta FROM jsonb_array_elements(coalesce(NEW.units_override,'[]'::jsonb)) AS x(value)
    WHERE value->>'__countflow_unit_meta'='true' LIMIT 1;
    v_barcode_type:=counting_private.resolve_item_barcode_type(NEW.client_barcode,coalesce(v_meta->>'barcode_type','AUTO'));
  ELSE
    v_barcode_type:=NULL;
  END IF;
  IF NEW.units_override IS NOT NULL THEN
    IF NEW.base_unit_override IS NULL THEN RAISE EXCEPTION 'CLIENT_UOM_OVERRIDE_REQUIRES_BASE_UNIT'; END IF;
    v_meta:=NULL;
    SELECT value INTO v_meta FROM jsonb_array_elements(NEW.units_override) AS x(value)
    WHERE value->>'__countflow_unit_meta'='true' LIMIT 1;
    v_unit_class:=coalesce(nullif(v_meta->>'unit_class',''),counting_private.infer_item_unit_class(NEW.base_unit_override));
    v_item_kind:=coalesce(nullif(v_meta->>'item_kind',''),CASE WHEN v_unit_class='mass' THEN 'WEIGHED' ELSE 'BARCODED' END);
    NEW.units_override:=counting_private.normalize_product_units(
      NEW.units_override,NEW.base_unit_override,NEW.client_barcode,v_barcode_type,v_item_kind
    );
  END IF;
  IF NEW.client_barcode IS NOT NULL OR NEW.units_override IS NOT NULL THEN
    PERFORM counting_private.assert_unique_product_barcodes(
      'CLIENT',NEW.client_id,NEW.id,NEW.catalog_product_id,NEW.client_barcode,coalesce(NEW.units_override,'[]'::jsonb)
    );
  END IF;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.validate_project_product_master()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_meta jsonb;
  v_item_kind text;
  v_barcode_type text;
  v_unit_class text;
  v_auto_barcode boolean;
BEGIN
  NEW.sku:=nullif(btrim(NEW.sku),'');
  NEW.base_unit:=nullif(btrim(NEW.base_unit),'');
  IF NEW.base_unit IS NULL THEN RAISE EXCEPTION 'PRODUCT_BASE_UNIT_REQUIRED'; END IF;
  v_auto_barcode:=nullif(btrim(NEW.barcode),'') IS NULL;
  IF NEW.sku IS NULL THEN
    NEW.sku:='CFI-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,24));
  END IF;
  IF v_auto_barcode THEN
    NEW.barcode:='CFI-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,24));
  ELSE
    NEW.barcode:=btrim(NEW.barcode);
  END IF;
  SELECT value INTO v_meta FROM jsonb_array_elements(coalesce(NEW.units,'[]'::jsonb)) AS x(value)
  WHERE value->>'__countflow_unit_meta'='true' LIMIT 1;
  v_unit_class:=coalesce(nullif(v_meta->>'unit_class',''),counting_private.infer_item_unit_class(NEW.base_unit));
  v_item_kind:=coalesce(nullif(v_meta->>'item_kind',''),CASE WHEN v_auto_barcode THEN
    CASE WHEN v_unit_class='mass' THEN 'WEIGHED' ELSE 'NO_BARCODE' END
    WHEN v_unit_class='mass' THEN 'WEIGHED' ELSE 'BARCODED' END);
  v_barcode_type:=counting_private.resolve_item_barcode_type(NEW.barcode,coalesce(v_meta->>'barcode_type',CASE WHEN v_auto_barcode THEN 'INTERNAL' ELSE 'AUTO' END));
  NEW.units:=counting_private.normalize_product_units(coalesce(NEW.units,'[]'::jsonb),NEW.base_unit,NEW.barcode,v_barcode_type,v_item_kind);
  PERFORM counting_private.assert_unique_product_barcodes(
    'PROJECT',NEW.project_id,NEW.id,NEW.catalog_product_id,NEW.barcode,NEW.units
  );
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.sync_item_identity_aliases()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_catalog_id uuid;
  v_row jsonb;
  v_code text;
  v_units jsonb;
  v_primary text;
BEGIN
  IF TG_TABLE_NAME='count_catalog_products' THEN
    v_catalog_id:=NEW.id;
    v_primary:=NEW.barcode;
    v_units:=NEW.units;
  ELSIF TG_TABLE_NAME='count_client_products' THEN
    v_catalog_id:=NEW.catalog_product_id;
    v_primary:=NEW.client_barcode;
    v_units:=NEW.units_override;
  ELSIF TG_TABLE_NAME='count_products' THEN
    v_catalog_id:=NEW.catalog_product_id;
    v_primary:=NEW.barcode;
    v_units:=NEW.units;
  ELSE
    RETURN NEW;
  END IF;

  IF v_catalog_id IS NULL THEN RETURN NEW; END IF;

  FOR v_code IN
    SELECT DISTINCT btrim(code)
    FROM (
      SELECT nullif(v_primary,'') AS code
      UNION ALL
      SELECT nullif(value->>'barcode','')
      FROM jsonb_array_elements(coalesce(v_units,'[]'::jsonb)) AS x(value)
      WHERE jsonb_typeof(value)='object'
    ) s
    WHERE code IS NOT NULL AND length(btrim(code)) BETWEEN 1 AND 100
  LOOP
    INSERT INTO public.count_catalog_product_identifiers(
      catalog_product_id,identifier_type,identifier_value,normalized_value,source
    )
    VALUES(v_catalog_id,'barcode',v_code,lower(btrim(v_code)),'platform')
    ON CONFLICT DO NOTHING;
  END LOOP;
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS count_catalog_products_identity_sync ON public.count_catalog_products;
CREATE TRIGGER count_catalog_products_identity_sync
AFTER INSERT OR UPDATE OF barcode,units ON public.count_catalog_products
FOR EACH ROW EXECUTE FUNCTION counting_private.sync_item_identity_aliases();

DROP TRIGGER IF EXISTS count_client_products_identity_sync ON public.count_client_products;
CREATE TRIGGER count_client_products_identity_sync
AFTER INSERT OR UPDATE OF catalog_product_id,client_barcode,units_override ON public.count_client_products
FOR EACH ROW EXECUTE FUNCTION counting_private.sync_item_identity_aliases();

DROP TRIGGER IF EXISTS count_products_identity_sync ON public.count_products;
CREATE TRIGGER count_products_identity_sync
AFTER INSERT OR UPDATE OF catalog_product_id,barcode,units ON public.count_products
FOR EACH ROW EXECUTE FUNCTION counting_private.sync_item_identity_aliases();

CREATE OR REPLACE FUNCTION counting_private.guard_count_product_catalog_scope()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project_client uuid;
  v_mapping_client uuid;
  v_mapping_catalog uuid;
  v_catalog_id uuid;
  v_mapping_id uuid;
  v_master public.count_catalog_products;
  v_resolution jsonb;
  v_legacy_id uuid;
  v_local_sku text;
  v_local_barcode text;
  v_local_name text;
BEGIN
  SELECT p.client_id INTO v_project_client
  FROM public.count_projects p WHERE p.id=NEW.project_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'PROJECT_NOT_FOUND'; END IF;

  IF NEW.client_product_id IS NOT NULL THEN
    SELECT cp.client_id,cp.catalog_product_id INTO v_mapping_client,v_mapping_catalog
    FROM public.count_client_products cp
    WHERE cp.id=NEW.client_product_id AND cp.is_active;
    IF NOT FOUND THEN RAISE EXCEPTION 'CLIENT_PRODUCT_MAPPING_NOT_FOUND_OR_INACTIVE'; END IF;
    IF v_project_client IS NULL OR v_mapping_client IS DISTINCT FROM v_project_client THEN
      RAISE EXCEPTION 'CLIENT_PRODUCT_MAPPING_SCOPE_MISMATCH';
    END IF;
    IF NEW.catalog_product_id IS NOT NULL AND NEW.catalog_product_id IS DISTINCT FROM v_mapping_catalog THEN
      RAISE EXCEPTION 'CATALOG_PRODUCT_MAPPING_MISMATCH';
    END IF;
    v_catalog_id:=v_mapping_catalog;
  ELSE
    v_catalog_id:=NEW.catalog_product_id;
  END IF;

  IF v_catalog_id IS NULL THEN
    v_resolution:=counting_private.resolve_item_identity(
      NEW.barcode,NEW.sku,v_project_client,NEW.project_id,
      CASE WHEN TG_OP='UPDATE' THEN NEW.id ELSE NULL END,NULL
    );
    IF v_resolution->>'status'='CONFLICT' THEN
      RAISE EXCEPTION USING ERRCODE='23505',MESSAGE='ITEM_IDENTITY_CONFLICT';
    END IF;
    IF v_resolution->>'catalog_product_id' IS NOT NULL THEN
      v_catalog_id:=(v_resolution->>'catalog_product_id')::uuid;
    ELSE
      v_legacy_id:=nullif(v_resolution->>'legacy_project_product_id','')::uuid;
      IF NOT counting_private.is_platform_owner() THEN
        RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED_TO_CREATE_ITEM_MASTER';
      END IF;
      INSERT INTO public.count_catalog_products(
        id,canonical_sku,barcode,name,category,base_unit,units,source_type,is_active,created_by,updated_by
      )
      VALUES(
        gen_random_uuid(),nullif(btrim(NEW.sku),''),NULL,
        coalesce(nullif(btrim(NEW.name),''),'صنف بدون اسم'),
        nullif(btrim(NEW.category),''),NEW.base_unit,
        coalesce(NEW.units,'[]'::jsonb),'curated',true,(SELECT auth.uid()),(SELECT auth.uid())
      )
      RETURNING id INTO v_catalog_id;
      IF v_legacy_id IS NOT NULL AND v_legacy_id IS DISTINCT FROM NEW.id THEN
        RAISE EXCEPTION 'LEGACY_PROJECT_ITEM_IDENTITY_CHANGED';
      END IF;
    END IF;
  END IF;

  SELECT * INTO v_master FROM public.count_catalog_products c
  WHERE c.id=v_catalog_id AND c.is_active;
  IF NOT FOUND THEN RAISE EXCEPTION 'CATALOG_PRODUCT_NOT_FOUND_OR_INACTIVE'; END IF;

  IF v_project_client IS NULL THEN
    IF NEW.client_product_id IS NOT NULL THEN RAISE EXCEPTION 'CLIENT_MAPPING_NOT_ALLOWED_FOR_UNLINKED_PROJECT'; END IF;
    NEW.catalog_product_id:=v_catalog_id;
    RETURN NEW;
  END IF;

  IF NEW.client_product_id IS NULL THEN
    IF NOT (
      counting_private.is_platform_owner()
      OR counting_private.has_client_permission(v_project_client,'catalog.manage')
    ) THEN
      RAISE EXCEPTION 'CLIENT_CATALOG_MANAGE_PERMISSION_REQUIRED';
    END IF;
    v_local_sku:=CASE WHEN nullif(btrim(NEW.sku),'') IS NOT NULL
      AND lower(btrim(NEW.sku)) IS DISTINCT FROM lower(coalesce(v_master.canonical_sku,'')) THEN nullif(btrim(NEW.sku),'') END;
    v_local_barcode:=CASE WHEN nullif(btrim(NEW.barcode),'') IS NOT NULL
      AND lower(btrim(NEW.barcode)) IS DISTINCT FROM lower(coalesce(v_master.barcode,'')) THEN nullif(btrim(NEW.barcode),'') END;
    v_local_name:=CASE WHEN nullif(btrim(NEW.name),'') IS NOT NULL
      AND NEW.name IS DISTINCT FROM v_master.name THEN NEW.name END;
    INSERT INTO public.count_client_products(
      client_id,catalog_product_id,client_sku,client_barcode,name_override,is_active,created_by,updated_by
    ) VALUES(
      v_project_client,v_catalog_id,v_local_sku,v_local_barcode,v_local_name,true,(SELECT auth.uid()),(SELECT auth.uid())
    )
    ON CONFLICT(client_id,catalog_product_id) DO UPDATE SET
      client_sku=coalesce(EXCLUDED.client_sku,public.count_client_products.client_sku),
      client_barcode=coalesce(EXCLUDED.client_barcode,public.count_client_products.client_barcode),
      name_override=coalesce(EXCLUDED.name_override,public.count_client_products.name_override),
      is_active=true,updated_by=(SELECT auth.uid()),updated_at=now()
    RETURNING id INTO v_mapping_id;
    NEW.client_product_id:=v_mapping_id;
  ELSE
    IF v_mapping_catalog IS DISTINCT FROM v_catalog_id THEN RAISE EXCEPTION 'CATALOG_PRODUCT_MAPPING_MISMATCH'; END IF;
  END IF;

  NEW.catalog_product_id:=v_catalog_id;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.upsert_item_unified(p_payload jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_actor uuid := (SELECT auth.uid());
  v_item jsonb := coalesce(p_payload->'item','{}'::jsonb);
  v_client jsonb := coalesce(p_payload->'client','{}'::jsonb);
  v_project jsonb := coalesce(p_payload->'project','{}'::jsonb);
  v_item_id uuid := nullif(v_item->>'id','')::uuid;
  v_candidate_id uuid := coalesce(nullif(v_item->>'candidate_id','')::uuid,gen_random_uuid());
  v_client_id uuid := nullif(v_client->>'client_id','')::uuid;
  v_project_id uuid := nullif(v_project->>'project_id','')::uuid;
  v_project_product_id uuid := nullif(v_project->>'product_id','')::uuid;
  v_sku text := nullif(btrim(coalesce(v_item->>'canonical_sku',v_item->>'sku')),'');
  v_barcode text := nullif(btrim(v_item->>'barcode'),'');
  v_name text := nullif(btrim(v_item->>'name'),'');
  v_category text := nullif(btrim(v_item->>'category'),'');
  v_base_unit text := nullif(btrim(v_item->>'base_unit'),'');
  v_units jsonb := CASE WHEN jsonb_typeof(v_item->'units')='array' THEN v_item->'units' ELSE '[]'::jsonb END;
  v_image_path text := nullif(btrim(v_item->>'image_storage_path'),'');
  v_update_master boolean := coalesce((v_item->>'update_master')::boolean,true);
  v_owner boolean;
  v_resolution jsonb;
  v_status text;
  v_catalog_id uuid;
  v_client_product_id uuid;
  v_project_product_out uuid;
  v_project_client uuid;
  v_master public.count_catalog_products;
  v_existing_count integer;
  v_existing_project_id uuid;
  v_active_session boolean;
  v_item_kind text;
  v_unit_class text;
  v_precision integer;
  v_barcode_type text;
BEGIN
  IF v_actor IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  v_owner:=counting_private.is_platform_owner();
  IF v_name IS NULL OR length(v_name)>240 THEN RAISE EXCEPTION 'PRODUCT_NAME_REQUIRED_OR_TOO_LONG'; END IF;
  IF v_base_unit IS NULL OR length(v_base_unit)>40 THEN RAISE EXCEPTION 'PRODUCT_BASE_UNIT_REQUIRED'; END IF;
  IF v_barcode IS NULL THEN RAISE EXCEPTION 'PRODUCT_BARCODE_REQUIRED'; END IF;
  IF length(v_barcode)>120 THEN RAISE EXCEPTION 'PRODUCT_BARCODE_TOO_LONG'; END IF;
  IF v_category IS NOT NULL AND length(v_category)>120 THEN RAISE EXCEPTION 'PRODUCT_CATEGORY_TOO_LONG'; END IF;
  IF jsonb_typeof(v_units)<>'array' OR jsonb_array_length(v_units)>50 THEN RAISE EXCEPTION 'INVALID_PRODUCT_UOM_ROWS'; END IF;

  IF v_client_id IS NOT NULL THEN
    IF NOT EXISTS(SELECT 1 FROM public.count_clients c WHERE c.id=v_client_id AND c.status='active') THEN
      RAISE EXCEPTION 'CLIENT_NOT_FOUND_OR_INACTIVE';
    END IF;
    IF NOT (v_owner OR counting_private.has_client_permission(v_client_id,'catalog.manage')) THEN
      RAISE EXCEPTION 'CLIENT_CATALOG_MANAGE_PERMISSION_REQUIRED';
    END IF;
  END IF;

  IF v_project_id IS NOT NULL THEN
    SELECT p.client_id INTO v_project_client FROM public.count_projects p WHERE p.id=v_project_id FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'PROJECT_NOT_FOUND'; END IF;
    IF v_project_client IS NOT NULL THEN
      IF v_client_id IS NOT NULL AND v_client_id IS DISTINCT FROM v_project_client THEN
        RAISE EXCEPTION 'PROJECT_CLIENT_SCOPE_MISMATCH';
      END IF;
      v_client_id:=v_project_client;
      IF NOT (v_owner OR counting_private.has_project_permission(v_project_id,'catalog.attach')
              OR counting_private.has_client_permission(v_client_id,'catalog.manage')) THEN
        RAISE EXCEPTION 'PROJECT_CATALOG_ATTACH_PERMISSION_REQUIRED';
      END IF;
    ELSE
      IF v_client_id IS NOT NULL THEN RAISE EXCEPTION 'CLIENT_NOT_ALLOWED_FOR_UNLINKED_PROJECT'; END IF;
      IF NOT (v_owner OR counting_private.has_project_permission(v_project_id,'catalog.attach')) THEN
        RAISE EXCEPTION 'PROJECT_CATALOG_ATTACH_PERMISSION_REQUIRED';
      END IF;
    END IF;
    SELECT EXISTS(
      SELECT 1 FROM public.count_sessions s WHERE s.project_id=v_project_id AND s.status IN ('active','paused','review')
    ) INTO v_active_session;
    IF v_active_session THEN RAISE EXCEPTION 'PROJECT_CATALOG_ATTACHMENT_BLOCKED_DURING_OPEN_SESSION'; END IF;
  END IF;

  IF NOT v_owner AND (v_client_id IS NULL OR NOT counting_private.has_client_permission(v_client_id,'catalog.manage')) THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED_TO_EDIT_ITEM_MASTER';
  END IF;

  v_resolution:=counting_private.resolve_item_identity(
    v_barcode,v_sku,v_client_id,v_project_id,v_project_product_id,v_item_id
  );
  v_status:=v_resolution->>'status';
  IF v_status='CONFLICT' THEN
    RETURN jsonb_build_object('status','CONFLICT','matches',v_resolution->'matches');
  END IF;
  v_catalog_id:=nullif(v_resolution->>'catalog_product_id','')::uuid;
  IF v_item_id IS NOT NULL AND v_catalog_id IS NOT NULL AND v_item_id IS DISTINCT FROM v_catalog_id THEN
    RETURN jsonb_build_object('status','CONFLICT','matches',jsonb_build_array(
      jsonb_build_object('catalog_product_id',v_item_id,'kind','editing'),
      jsonb_build_object('catalog_product_id',v_catalog_id,'kind','barcode_match')
    ));
  END IF;
  IF v_catalog_id IS NULL AND v_item_id IS NOT NULL THEN
    SELECT id INTO v_catalog_id FROM public.count_catalog_products WHERE id=v_item_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'ITEM_TO_EDIT_NOT_FOUND'; END IF;
  END IF;

  v_unit_class:=coalesce(nullif(v_item->>'counting_method',''), 'count');
  IF v_unit_class NOT IN ('count','mass','volume','length','area','other') THEN RAISE EXCEPTION 'INVALID_COUNTING_METHOD'; END IF;
  v_item_kind:=CASE WHEN v_unit_class='mass' THEN 'WEIGHED' ELSE 'BARCODED' END;
  v_precision:=CASE WHEN v_unit_class='count' THEN 0 ELSE 3 END;
  v_barcode_type:=counting_private.resolve_item_barcode_type(v_barcode,'AUTO');
  v_units:=counting_private.normalize_product_units(
    v_units || jsonb_build_array(jsonb_build_object(
      '__countflow_unit_meta',true,'unit_class',v_unit_class,'decimal_precision',v_precision,
      'item_kind',v_item_kind,'barcode_type',v_barcode_type
    )),v_base_unit,v_barcode,v_barcode_type,v_item_kind
  );

  IF v_catalog_id IS NULL THEN
    IF NOT v_owner THEN RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED_TO_CREATE_ITEM_MASTER'; END IF;
    IF nullif(v_resolution->>'legacy_project_product_id','') IS NOT NULL THEN
      -- The legacy project row is linked first; its existing barcode is retained as an alias.
      INSERT INTO public.count_catalog_products(
        id,canonical_sku,barcode,name,category,base_unit,units,image_storage_path,source_type,is_active,created_by,updated_by
      ) VALUES(
        v_candidate_id,v_sku,NULL,v_name,v_category,v_base_unit,v_units,v_image_path,'curated',true,v_actor,v_actor
      ) RETURNING id INTO v_catalog_id;
      v_project_product_out:=(v_resolution->>'legacy_project_product_id')::uuid;
      UPDATE public.count_products
      SET catalog_product_id=v_catalog_id,updated_at=now()
      WHERE id=v_project_product_out AND project_id=v_project_id;
      IF NOT FOUND THEN RAISE EXCEPTION 'LEGACY_PROJECT_ITEM_NOT_FOUND'; END IF;
    ELSE
      INSERT INTO public.count_catalog_products(
        id,canonical_sku,barcode,name,category,base_unit,units,image_storage_path,source_type,is_active,created_by,updated_by
      ) VALUES(
        v_candidate_id,v_sku,v_barcode,v_name,v_category,v_base_unit,v_units,v_image_path,'curated',true,v_actor,v_actor
      ) RETURNING id INTO v_catalog_id;
    END IF;
  ELSE
    SELECT * INTO v_master FROM public.count_catalog_products WHERE id=v_catalog_id FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'CATALOG_PRODUCT_NOT_FOUND'; END IF;
    IF v_owner AND v_update_master THEN
      UPDATE public.count_catalog_products
      SET canonical_sku=coalesce(v_sku,canonical_sku),
          barcode=v_barcode,name=v_name,category=v_category,base_unit=v_base_unit,
          units=v_units,
          image_storage_path=CASE WHEN coalesce((v_item->>'clear_image')::boolean,false) THEN NULL
                                  ELSE coalesce(v_image_path,image_storage_path) END,
          updated_by=v_actor,updated_at=now()
      WHERE id=v_catalog_id;
    ELSE
      IF lower(btrim(v_master.barcode)) IS DISTINCT FROM lower(v_barcode)
         AND NOT EXISTS(SELECT 1 FROM public.count_catalog_product_identifiers i
           WHERE i.catalog_product_id=v_catalog_id AND i.identifier_type IN ('barcode','gtin','ean','upc')
             AND lower(btrim(coalesce(i.normalized_value,i.identifier_value)))=lower(v_barcode)) THEN
        RAISE EXCEPTION 'ITEM_CORE_UPDATE_REQUIRES_PLATFORM_OWNER';
      END IF;
    END IF;
  END IF;

  SELECT * INTO v_master FROM public.count_catalog_products WHERE id=v_catalog_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'CATALOG_PRODUCT_NOT_FOUND_AFTER_UPSERT'; END IF;

  IF v_client_id IS NOT NULL THEN
    INSERT INTO public.count_client_products(
      client_id,catalog_product_id,client_sku,client_barcode,name_override,is_active,created_by,updated_by
    ) VALUES(
      v_client_id,v_catalog_id,
      nullif(btrim(v_client->>'client_sku'),''),
      nullif(btrim(v_client->>'client_barcode'),''),
      nullif(btrim(v_client->>'name_override'),''),
      true,v_actor,v_actor
    )
    ON CONFLICT(client_id,catalog_product_id) DO UPDATE SET
      client_sku=EXCLUDED.client_sku,
      client_barcode=EXCLUDED.client_barcode,
      name_override=EXCLUDED.name_override,
      is_active=true,updated_by=v_actor,updated_at=now()
    RETURNING id INTO v_client_product_id;
  END IF;

  IF v_project_id IS NOT NULL THEN
    IF v_client_id IS NOT NULL AND v_client_product_id IS NULL THEN
      SELECT id INTO v_client_product_id FROM public.count_client_products
      WHERE client_id=v_client_id AND catalog_product_id=v_catalog_id AND is_active;
    END IF;

    SELECT count(*),(array_agg(p.id ORDER BY p.id))[1]
      INTO v_existing_count,v_project_product_out
    FROM public.count_products p
    WHERE p.project_id=v_project_id
      AND (p.catalog_product_id=v_catalog_id OR p.id=v_project_product_id);
    IF v_existing_count>1 THEN
      RETURN jsonb_build_object('status','CONFLICT','matches',jsonb_build_array(jsonb_build_object('project_id',v_project_id,'kind','multiple_project_memberships')));
    END IF;

    IF v_client_id IS NOT NULL THEN
      v_sku:=coalesce(nullif(v_client->>'client_sku',''),v_master.canonical_sku);
      v_barcode:=coalesce(nullif(v_client->>'client_barcode',''),v_master.barcode);
      v_name:=coalesce(nullif(v_client->>'name_override',''),v_master.name);
    ELSE
      v_sku:=v_master.canonical_sku;
      v_barcode:=v_master.barcode;
      v_name:=v_master.name;
    END IF;

    IF v_existing_count=1 THEN
      UPDATE public.count_products
      SET sku=v_sku,barcode=v_barcode,name=v_name,category=v_master.category,
          base_unit=v_master.base_unit,units=v_master.units,
          catalog_product_id=v_catalog_id,client_product_id=v_client_product_id,
          updated_at=now()
      WHERE id=v_project_product_out AND project_id=v_project_id;
    ELSE
      INSERT INTO public.count_products(
        project_id,sku,barcode,name,category,base_unit,units,expected_qty,
        is_active,catalog_product_id,client_product_id,updated_at
      ) VALUES(
        v_project_id,v_sku,v_barcode,v_name,v_master.category,v_master.base_unit,v_master.units,
        NULL,true,v_catalog_id,v_client_product_id,now()
      )
      RETURNING id INTO v_project_product_out;
    END IF;
  END IF;

  RETURN jsonb_build_object(
    'status','SAVED','catalog_product_id',v_catalog_id,
    'client_product_id',v_client_product_id,
    'project_product_id',v_project_product_out,
    'created',(v_status='NOT_FOUND' OR v_status='LEGACY_TARGET'),
    'identity_status',v_status
  );
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.ensure_project_item_master()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_client_id uuid;
  v_resolution jsonb;
  v_catalog_id uuid;
  v_legacy_id uuid;
  v_master public.count_catalog_products;
  v_map_id uuid;
  v_local_sku text;
  v_local_barcode text;
  v_local_name text;
BEGIN
  SELECT p.client_id INTO v_client_id FROM public.count_projects p WHERE p.id=NEW.project_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'PROJECT_NOT_FOUND'; END IF;

  IF NEW.catalog_product_id IS NULL THEN
    IF NEW.client_product_id IS NOT NULL THEN
      SELECT cp.catalog_product_id INTO v_catalog_id
      FROM public.count_client_products cp
      WHERE cp.id=NEW.client_product_id AND cp.client_id=v_client_id AND cp.is_active;
      IF NOT FOUND THEN RAISE EXCEPTION 'CLIENT_PRODUCT_MAPPING_SCOPE_MISMATCH'; END IF;
    ELSE
      v_resolution:=counting_private.resolve_item_identity(
        NEW.barcode,NEW.sku,v_client_id,NEW.project_id,
        CASE WHEN TG_OP='UPDATE' THEN NEW.id ELSE NULL END,NULL
      );
      IF v_resolution->>'status'='CONFLICT' THEN
        RAISE EXCEPTION USING ERRCODE='23505',MESSAGE='ITEM_IDENTITY_CONFLICT';
      END IF;
      v_catalog_id:=nullif(v_resolution->>'catalog_product_id','')::uuid;
      v_legacy_id:=nullif(v_resolution->>'legacy_project_product_id','')::uuid;
      IF v_catalog_id IS NULL THEN
        IF NOT counting_private.is_platform_owner() THEN
          RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED_TO_CREATE_ITEM_MASTER';
        END IF;
        INSERT INTO public.count_catalog_products(
          canonical_sku,barcode,name,category,base_unit,units,source_type,is_active,created_by,updated_by
        ) VALUES(
          nullif(btrim(NEW.sku),''),NULL,
          coalesce(nullif(btrim(NEW.name),''),'صنف بدون اسم'),
          nullif(btrim(NEW.category),''),NEW.base_unit,coalesce(NEW.units,'[]'::jsonb),
          'curated',true,(SELECT auth.uid()),(SELECT auth.uid())
        ) RETURNING id INTO v_catalog_id;
        IF v_legacy_id IS NOT NULL AND v_legacy_id IS DISTINCT FROM NEW.id THEN
          RAISE EXCEPTION 'LEGACY_PROJECT_ITEM_IDENTITY_CHANGED';
        END IF;
      END IF;
    END IF;
    NEW.catalog_product_id:=v_catalog_id;
  ELSE
    v_catalog_id:=NEW.catalog_product_id;
  END IF;

  SELECT * INTO v_master FROM public.count_catalog_products c
  WHERE c.id=v_catalog_id AND c.is_active;
  IF NOT FOUND THEN RAISE EXCEPTION 'CATALOG_PRODUCT_NOT_FOUND_OR_INACTIVE'; END IF;

  IF v_client_id IS NULL THEN
    IF NEW.client_product_id IS NOT NULL THEN RAISE EXCEPTION 'CLIENT_MAPPING_NOT_ALLOWED_FOR_UNLINKED_PROJECT'; END IF;
    RETURN NEW;
  END IF;

  IF NEW.client_product_id IS NOT NULL THEN
    SELECT cp.client_id,cp.catalog_product_id INTO v_map_id,v_catalog_id
    FROM public.count_client_products cp
    WHERE cp.id=NEW.client_product_id AND cp.is_active;
    IF NOT FOUND OR v_catalog_id IS DISTINCT FROM NEW.catalog_product_id THEN
      RAISE EXCEPTION 'CLIENT_PRODUCT_MAPPING_SCOPE_MISMATCH';
    END IF;
    IF (SELECT client_id FROM public.count_client_products WHERE id=NEW.client_product_id) IS DISTINCT FROM v_client_id THEN
      RAISE EXCEPTION 'CLIENT_PRODUCT_MAPPING_SCOPE_MISMATCH';
    END IF;
    RETURN NEW;
  END IF;

  IF NOT (
    counting_private.is_platform_owner()
    OR counting_private.has_client_permission(v_client_id,'catalog.manage')
  ) THEN
    RAISE EXCEPTION 'CLIENT_CATALOG_MANAGE_PERMISSION_REQUIRED';
  END IF;

  v_local_sku:=CASE WHEN nullif(btrim(NEW.sku),'') IS NOT NULL
    AND lower(btrim(NEW.sku)) IS DISTINCT FROM lower(coalesce(v_master.canonical_sku,'')) THEN nullif(btrim(NEW.sku),'') END;
  v_local_barcode:=CASE WHEN nullif(btrim(NEW.barcode),'') IS NOT NULL
    AND lower(btrim(NEW.barcode)) IS DISTINCT FROM lower(coalesce(v_master.barcode,'')) THEN nullif(btrim(NEW.barcode),'') END;
  v_local_name:=CASE WHEN nullif(btrim(NEW.name),'') IS NOT NULL
    AND NEW.name IS DISTINCT FROM v_master.name THEN NEW.name END;

  INSERT INTO public.count_client_products(
    client_id,catalog_product_id,client_sku,client_barcode,name_override,is_active,created_by,updated_by
  ) VALUES(v_client_id,v_catalog_id,v_local_sku,v_local_barcode,v_local_name,true,(SELECT auth.uid()),(SELECT auth.uid()))
  ON CONFLICT(client_id,catalog_product_id) DO UPDATE SET
    client_sku=coalesce(EXCLUDED.client_sku,public.count_client_products.client_sku),
    client_barcode=coalesce(EXCLUDED.client_barcode,public.count_client_products.client_barcode),
    name_override=coalesce(EXCLUDED.name_override,public.count_client_products.name_override),
    is_active=true,updated_by=(SELECT auth.uid()),updated_at=now()
  RETURNING id INTO v_map_id;
  NEW.client_product_id:=v_map_id;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.sync_legacy_project_primary_barcode()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
  -- Alias barcodes are registered against the canonical item after the row is linked.
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS count_products_catalog_scope_guard ON public.count_products;
CREATE TRIGGER count_products_catalog_scope_guard
BEFORE INSERT OR UPDATE OF project_id,client_product_id,catalog_product_id,barcode,sku,name,category,base_unit,units
ON public.count_products
FOR EACH ROW EXECUTE FUNCTION counting_private.ensure_project_item_master();

CREATE OR REPLACE FUNCTION public.count_resolve_item_identity(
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
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF NOT counting_private.is_platform_owner()
     AND p_client_id IS NULL AND p_project_id IS NULL THEN
    RAISE EXCEPTION 'CATALOG_SCOPE_REQUIRED';
  END IF;
  IF NOT counting_private.is_platform_owner() AND p_client_id IS NOT NULL
     AND NOT counting_private.has_client_permission(p_client_id,'catalog.read')
     AND (p_project_id IS NULL OR NOT counting_private.has_project_permission(p_project_id,'catalog.read')) THEN
    RAISE EXCEPTION 'CATALOG_READ_PERMISSION_REQUIRED';
  END IF;
  RETURN counting_private.resolve_item_identity(
    p_barcode,p_sku,p_client_id,p_project_id,p_project_product_id,p_catalog_product_id
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_upsert_item_unified(p_payload jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
  RETURN counting_private.upsert_item_unified(p_payload);
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_upsert_items_chunk(p_client_id uuid,p_rows jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_row jsonb;
  v_result jsonb;
  v_error text;
  v_processed integer:=0;
  v_catalog_inserted integer:=0;
  v_catalog_matched integer:=0;
  v_client_inserted integer:=0;
  v_client_updated integer:=0;
  v_duplicates integer:=0;
  v_rejected integer:=0;
  v_errors jsonb:='[]'::jsonb;
  v_seen uuid[]:=ARRAY[]::uuid[];
  v_product_id uuid;
  v_created boolean;
BEGIN
  IF (SELECT auth.uid()) IS NULL OR NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED';
  END IF;
  IF p_client_id IS NOT NULL AND NOT EXISTS(
    SELECT 1 FROM public.count_clients c WHERE c.id=p_client_id AND c.status='active'
  ) THEN RAISE EXCEPTION 'CLIENT_NOT_FOUND_OR_INACTIVE'; END IF;
  IF p_rows IS NULL OR jsonb_typeof(p_rows)<>'array'
     OR jsonb_array_length(p_rows)<1 OR jsonb_array_length(p_rows)>500 THEN
    RAISE EXCEPTION 'ITEM_IMPORT_CHUNK_MUST_CONTAIN_1_TO_500_ROWS';
  END IF;

  FOR v_row IN SELECT value FROM jsonb_array_elements(p_rows) AS x(value)
  LOOP
    v_processed:=v_processed+1;
    BEGIN
      v_result:=counting_private.upsert_item_unified(jsonb_build_object(
        'item',jsonb_build_object(
          'canonical_sku',coalesce(v_row->>'canonical_sku',v_row->>'sku'),
          'barcode',v_row->>'barcode','name',v_row->>'name',
          'category',v_row->>'category','base_unit',v_row->>'base_unit',
          'counting_method',coalesce(v_row->>'unit_class','count'),
          'units',coalesce(v_row->'units','[]'::jsonb),
          'image_storage_path',v_row->>'image_storage_path',
          'update_master',false
        ),
        'client',CASE WHEN p_client_id IS NULL THEN '{}'::jsonb ELSE jsonb_build_object(
          'client_id',p_client_id,
          'client_sku',v_row->>'client_sku',
          'client_barcode',v_row->>'client_barcode',
          'name_override',coalesce(v_row->>'client_name_override',v_row->>'client_name')
        ) END
      ));
      IF v_result->>'status'='CONFLICT' THEN
        RAISE EXCEPTION 'ITEM_IDENTITY_CONFLICT';
      END IF;
      v_product_id:=(v_result->>'catalog_product_id')::uuid;
      IF v_product_id=ANY(v_seen) THEN
        v_duplicates:=v_duplicates+1;
        CONTINUE;
      END IF;
      v_seen:=array_append(v_seen,v_product_id);
      v_created:=coalesce((v_result->>'created')::boolean,false);
      IF v_created THEN v_catalog_inserted:=v_catalog_inserted+1;
      ELSE v_catalog_matched:=v_catalog_matched+1; END IF;
      IF p_client_id IS NOT NULL THEN
        IF v_result->>'client_product_id' IS NOT NULL THEN
          IF (v_result->>'client_product_created')::boolean THEN v_client_inserted:=v_client_inserted+1;
          ELSE v_client_updated:=v_client_updated+1; END IF;
        END IF;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      GET STACKED DIAGNOSTICS v_error=MESSAGE_TEXT;
      v_rejected:=v_rejected+1;
      IF jsonb_array_length(v_errors)<30 THEN
        v_errors:=v_errors||jsonb_build_array(jsonb_build_object(
          'row_number',v_row->>'_row_number','sku',coalesce(v_row->>'canonical_sku',v_row->>'sku',''),
          'barcode',coalesce(v_row->>'barcode',''),'error',v_error
        ));
      END IF;
    END;
  END LOOP;

  RETURN jsonb_build_object(
    'processed',v_processed,'catalog_inserted',v_catalog_inserted,
    'catalog_matched',v_catalog_matched,'client_inserted',v_client_inserted,
    'client_updated',v_client_updated,'duplicates',v_duplicates,
    'rejected',v_rejected,'errors',v_errors
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.count_resolve_item_identity(text,text,uuid,uuid,uuid,uuid) FROM PUBLIC,anon;
REVOKE ALL ON FUNCTION public.count_upsert_item_unified(jsonb) FROM PUBLIC,anon;
REVOKE ALL ON FUNCTION public.count_upsert_items_chunk(uuid,jsonb) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.count_resolve_item_identity(text,text,uuid,uuid,uuid,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.count_upsert_item_unified(jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.count_upsert_items_chunk(uuid,jsonb) TO authenticated;

REVOKE ALL ON FUNCTION counting_private.upsert_item_unified(jsonb) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION counting_private.ensure_project_item_master() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION counting_private.sync_item_identity_aliases() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION counting_private.sync_legacy_project_primary_barcode() FROM PUBLIC,anon,authenticated;

COMMENT ON FUNCTION public.count_upsert_item_unified(jsonb)
IS 'Atomic CountFlow item save. Resolves primary/UoM/client/project barcode aliases system-wide, writes Master + optional institution link + optional project membership in one transaction.';
COMMENT ON FUNCTION public.count_upsert_items_chunk(uuid,jsonb)
IS 'Owner-only unlinked or institution-scoped item import using the same central resolver as manual item saves.';

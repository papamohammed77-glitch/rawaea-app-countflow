
-- CountFlow identity is global only at the Master layer. Client and project
-- identifiers are scoped to their owning client/project and never promoted
-- into the global identifier registry.
CREATE INDEX IF NOT EXISTS count_products_project_barcode_ci_idx
  ON public.count_products (project_id, lower(btrim(barcode)))
  WHERE barcode IS NOT NULL AND btrim(barcode) <> '';

CREATE INDEX IF NOT EXISTS count_catalog_products_units_barcode_gin_idx
  ON public.count_catalog_products USING gin (units jsonb_path_ops);

CREATE INDEX IF NOT EXISTS count_client_products_units_override_gin_idx
  ON public.count_client_products USING gin (units_override jsonb_path_ops)
  WHERE units_override IS NOT NULL;

CREATE OR REPLACE FUNCTION counting_private.assert_unique_product_barcodes(
  p_scope text,
  p_scope_id uuid,
  p_item_id uuid,
  p_catalog_product_id uuid,
  p_primary_barcode text,
  p_units jsonb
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
  IF p_scope NOT IN ('GLOBAL','CLIENT','PROJECT') THEN
    RAISE EXCEPTION 'INVALID_ITEM_BARCODE_SCOPE';
  END IF;
  IF p_scope IN ('CLIENT','PROJECT') AND p_scope_id IS NULL THEN
    RAISE EXCEPTION 'ITEM_BARCODE_SCOPE_ID_REQUIRED';
  END IF;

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
        SELECT 1
        FROM public.count_catalog_products p
        WHERE p.id IS DISTINCT FROM p_catalog_product_id
          AND (
            lower(btrim(coalesce(p.barcode,'')))=v_code
            OR EXISTS(
              SELECT 1
              FROM jsonb_array_elements(coalesce(p.units,'[]'::jsonb)) u(value)
              WHERE lower(btrim(coalesce(u.value->>'barcode','')))=v_code
            )
          )
      )
      OR EXISTS(
        SELECT 1
        FROM public.count_catalog_product_identifiers i
        WHERE i.catalog_product_id IS DISTINCT FROM p_catalog_product_id
          AND i.identifier_type IN ('barcode','gtin','ean','upc')
          AND lower(btrim(coalesce(i.normalized_value,i.identifier_value)))=v_code
      )
      OR (
        p_scope='CLIENT'
        AND EXISTS(
          SELECT 1
          FROM public.count_client_products cp
          WHERE cp.client_id=p_scope_id
            AND cp.id IS DISTINCT FROM p_item_id
            AND (
              lower(btrim(coalesce(cp.client_barcode,'')))=v_code
              OR EXISTS(
                SELECT 1
                FROM jsonb_array_elements(coalesce(cp.units_override,'[]'::jsonb)) u(value)
                WHERE lower(btrim(coalesce(u.value->>'barcode','')))=v_code
              )
            )
        )
      )
      OR (
        p_scope='PROJECT'
        AND EXISTS(
          SELECT 1
          FROM public.count_products p
          WHERE p.project_id=p_scope_id
            AND p.id IS DISTINCT FROM p_item_id
            AND p.catalog_product_id IS DISTINCT FROM p_catalog_product_id
            AND (
              lower(btrim(coalesce(p.barcode,'')))=v_code
              OR EXISTS(
                SELECT 1
                FROM jsonb_array_elements(coalesce(p.units,'[]'::jsonb)) u(value)
                WHERE lower(btrim(coalesce(u.value->>'barcode','')))=v_code
              )
            )
        )
      )
    INTO v_duplicate;

    IF v_duplicate THEN
      RAISE EXCEPTION USING ERRCODE='23505',MESSAGE='ITEM_BARCODE_ALREADY_ASSIGNED_IN_SCOPE';
    END IF;
  END LOOP;
END;
$function$;

-- A client barcode/SKU must not be mistaken for a global identity. It is
-- looked up only in the selected client. Project identifiers are likewise
-- checked only inside the selected project.
CREATE OR REPLACE FUNCTION counting_private.resolve_item_identity_scoped(
  p_barcode text,
  p_sku text,
  p_client_sku text,
  p_client_id uuid,
  p_project_id uuid,
  p_project_product_id uuid,
  p_catalog_product_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_barcode text := nullif(lower(btrim(p_barcode)),'');
  v_sku text := nullif(lower(btrim(p_sku)),'');
  v_client_sku text := nullif(lower(btrim(p_client_sku)),'');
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
    WHERE p_client_id IS NOT NULL
      AND cp.client_id=p_client_id
      AND (
        (v_barcode IS NOT NULL AND lower(btrim(coalesce(cp.client_barcode,'')))=v_barcode)
        OR (v_client_sku IS NOT NULL AND lower(btrim(coalesce(cp.client_sku,'')))=v_client_sku)
        OR (v_barcode IS NOT NULL AND EXISTS (
          SELECT 1 FROM jsonb_array_elements(coalesce(cp.units_override,'[]'::jsonb)) u(value)
          WHERE lower(btrim(coalesce(u.value->>'barcode','')))=v_barcode
        ))
      )
    UNION
    SELECT p.catalog_product_id
    FROM public.count_products p
    WHERE p_project_id IS NOT NULL
      AND p.project_id=p_project_id
      AND p.catalog_product_id IS NOT NULL
      AND (
        (v_barcode IS NOT NULL AND lower(btrim(coalesce(p.barcode,'')))=v_barcode)
        OR (v_sku IS NOT NULL AND lower(btrim(coalesce(p.sku,'')))=v_sku)
        OR (p_project_product_id IS NOT NULL AND p.id=p_project_product_id)
        OR (v_barcode IS NOT NULL AND EXISTS (
          SELECT 1 FROM jsonb_array_elements(coalesce(p.units,'[]'::jsonb)) u(value)
          WHERE lower(btrim(coalesce(u.value->>'barcode','')))=v_barcode
        ))
      )
    UNION
    SELECT p_catalog_product_id
    WHERE p_catalog_product_id IS NOT NULL
      AND EXISTS (SELECT 1 FROM public.count_catalog_products p WHERE p.id=p_catalog_product_id)
  ) candidate
  WHERE candidate.catalog_product_id IS NOT NULL;

  SELECT coalesce(array_agg(p.id ORDER BY p.id),ARRAY[]::uuid[])
    INTO v_legacy_ids
  FROM public.count_products p
  WHERE p_project_id IS NOT NULL
    AND p.project_id=p_project_id
    AND p.catalog_product_id IS NULL
    AND (
      (p_project_product_id IS NOT NULL AND p.id=p_project_product_id)
      OR (v_barcode IS NOT NULL AND lower(btrim(coalesce(p.barcode,'')))=v_barcode)
      OR (v_sku IS NOT NULL AND lower(btrim(coalesce(p.sku,'')))=v_sku)
      OR (v_barcode IS NOT NULL AND EXISTS (
        SELECT 1 FROM jsonb_array_elements(coalesce(p.units,'[]'::jsonb)) u(value)
        WHERE lower(btrim(coalesce(u.value->>'barcode','')))=v_barcode
      ))
    );

  v_catalog_count := coalesce(array_length(v_catalog_ids,1),0);
  v_legacy_count := coalesce(array_length(v_legacy_ids,1),0);

  IF v_catalog_count>1 OR v_legacy_count>1 OR (v_catalog_count=1 AND v_legacy_count=1) THEN
    SELECT coalesce(jsonb_agg(jsonb_build_object('catalog_product_id',id,'kind','catalog')),'[]'::jsonb)
      INTO v_matches
    FROM unnest(v_catalog_ids) x(id);
    v_matches := v_matches || coalesce((
      SELECT jsonb_agg(jsonb_build_object('project_product_id',id,'kind','unlinked_project'))
      FROM unnest(v_legacy_ids) x(id)
    ),'[]'::jsonb);
    RETURN jsonb_build_object('status','CONFLICT','matches',v_matches);
  END IF;

  IF v_legacy_count=1 THEN
    v_legacy_id:=v_legacy_ids[1];
    SELECT project_id INTO v_legacy_project FROM public.count_products WHERE id=v_legacy_id;
    IF v_legacy_project IS DISTINCT FROM p_project_id THEN
      RETURN jsonb_build_object(
        'status','CONFLICT',
        'matches',jsonb_build_array(jsonb_build_object('project_product_id',v_legacy_id,'project_id',v_legacy_project,'kind','unlinked_project'))
      );
    END IF;
  END IF;

  IF v_catalog_count=1 THEN
    v_catalog_id:=v_catalog_ids[1];
    RETURN jsonb_build_object(
      'status','EXISTS',
      'catalog_product_id',v_catalog_id,
      'legacy_project_product_id',NULL,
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

-- Backward-compatible internal resolver for existing project triggers.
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
BEGIN
  RETURN counting_private.resolve_item_identity_scoped(
    p_barcode,p_sku,NULL,p_client_id,p_project_id,p_project_product_id,p_catalog_product_id
  );
END;
$function$;

-- Only Master-level primary/alternate barcodes enter the global identifier table.
CREATE OR REPLACE FUNCTION counting_private.sync_item_identity_aliases()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_code text;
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
    WHERE code IS NOT NULL AND length(btrim(code)) BETWEEN 1 AND 120
  LOOP
    INSERT INTO public.count_catalog_product_identifiers(
      catalog_product_id,identifier_type,identifier_value,normalized_value,source
    )
    VALUES(NEW.id,'barcode',v_code,lower(btrim(v_code)),'platform')
    ON CONFLICT DO NOTHING;
  END LOOP;
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS count_client_products_identity_sync ON public.count_client_products;
DROP TRIGGER IF EXISTS count_products_identity_sync ON public.count_products;

-- One atomic item save: Master + optional client mapping + optional project link.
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
  v_client_sku text := nullif(btrim(v_client->>'client_sku'),'');
  v_barcode text := nullif(btrim(v_item->>'barcode'),'');
  v_client_barcode text := nullif(btrim(v_client->>'client_barcode'),'');
  v_identity_barcode text;
  v_identity_sku text;
  v_master_barcode text;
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
  v_client_product_created boolean := false;
  v_client_mapping_exists boolean := false;
  v_project_product_out uuid;
  v_project_client uuid;
  v_master public.count_catalog_products;
  v_existing_count integer;
  v_active_session boolean;
  v_unit_class text;
  v_item_kind text;
  v_precision integer;
  v_barcode_type text;
BEGIN
  IF v_actor IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  v_owner:=counting_private.is_platform_owner();

  IF v_name IS NULL OR length(v_name)>240 THEN RAISE EXCEPTION 'PRODUCT_NAME_REQUIRED_OR_TOO_LONG'; END IF;
  IF v_base_unit IS NULL OR length(v_base_unit)>40 THEN RAISE EXCEPTION 'PRODUCT_BASE_UNIT_REQUIRED'; END IF;
  IF v_category IS NOT NULL AND length(v_category)>120 THEN RAISE EXCEPTION 'PRODUCT_CATEGORY_TOO_LONG'; END IF;
  IF jsonb_typeof(v_units)<>'array' OR jsonb_array_length(v_units)>50 THEN RAISE EXCEPTION 'INVALID_PRODUCT_UOM_ROWS'; END IF;
  IF v_sku IS NOT NULL AND length(v_sku)>100 THEN RAISE EXCEPTION 'PRODUCT_SKU_TOO_LONG'; END IF;
  IF v_client_sku IS NOT NULL AND length(v_client_sku)>100 THEN RAISE EXCEPTION 'CLIENT_SKU_TOO_LONG'; END IF;
  IF v_barcode IS NOT NULL AND length(v_barcode)>120 THEN RAISE EXCEPTION 'PRODUCT_BARCODE_TOO_LONG'; END IF;
  IF v_client_barcode IS NOT NULL AND length(v_client_barcode)>120 THEN RAISE EXCEPTION 'CLIENT_BARCODE_TOO_LONG'; END IF;
  IF (v_client_sku IS NOT NULL OR v_client_barcode IS NOT NULL) AND v_client_id IS NULL THEN
    RAISE EXCEPTION 'CLIENT_ITEM_IDENTIFIERS_REQUIRE_CLIENT_SCOPE';
  END IF;

  v_identity_barcode:=coalesce(v_barcode,v_client_barcode);
  v_identity_sku:=coalesce(v_sku,v_client_sku);
  IF v_identity_barcode IS NULL AND v_identity_sku IS NULL AND coalesce(v_item->>'counting_method','count')<>'mass' THEN
    RAISE EXCEPTION 'ITEM_IDENTITY_REQUIRED';
  END IF;

  IF v_client_id IS NOT NULL THEN
    IF NOT EXISTS(SELECT 1 FROM public.count_clients c WHERE c.id=v_client_id AND c.status='active') THEN
      RAISE EXCEPTION 'CLIENT_NOT_FOUND_OR_INACTIVE';
    END IF;
    IF NOT (v_owner OR counting_private.has_client_permission(v_client_id,'catalog.manage')) THEN
      RAISE EXCEPTION 'CLIENT_CATALOG_MANAGE_PERMISSION_REQUIRED';
    END IF;
  END IF;

  IF v_project_id IS NOT NULL THEN
    SELECT p.client_id INTO v_project_client
    FROM public.count_projects p
    WHERE p.id=v_project_id
    FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'PROJECT_NOT_FOUND'; END IF;

    IF v_project_client IS NOT NULL THEN
      IF v_client_id IS NOT NULL AND v_client_id IS DISTINCT FROM v_project_client THEN
        RAISE EXCEPTION 'PROJECT_CLIENT_SCOPE_MISMATCH';
      END IF;
      v_client_id:=v_project_client;
      IF NOT (v_owner
        OR counting_private.has_project_permission(v_project_id,'catalog.attach')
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
      SELECT 1 FROM public.count_sessions s
      WHERE s.project_id=v_project_id AND s.status IN ('active','paused','review')
    ) INTO v_active_session;
    IF v_active_session THEN RAISE EXCEPTION 'PROJECT_CATALOG_ATTACHMENT_BLOCKED_DURING_OPEN_SESSION'; END IF;
  END IF;

  IF NOT v_owner AND (v_client_id IS NULL OR NOT counting_private.has_client_permission(v_client_id,'catalog.manage')) THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED_TO_EDIT_ITEM_MASTER';
  END IF;

  v_resolution:=counting_private.resolve_item_identity_scoped(
    v_identity_barcode,v_sku,v_client_sku,v_client_id,v_project_id,v_project_product_id,v_item_id
  );
  v_status:=v_resolution->>'status';
  IF v_status='CONFLICT' THEN
    RETURN jsonb_build_object('status','CONFLICT','matches',v_resolution->'matches');
  END IF;
  v_catalog_id:=nullif(v_resolution->>'catalog_product_id','')::uuid;

  IF v_item_id IS NOT NULL AND v_catalog_id IS NOT NULL AND v_item_id IS DISTINCT FROM v_catalog_id THEN
    RETURN jsonb_build_object('status','CONFLICT','matches',jsonb_build_array(
      jsonb_build_object('catalog_product_id',v_item_id,'kind','editing'),
      jsonb_build_object('catalog_product_id',v_catalog_id,'kind','identity_match')
    ));
  END IF;
  IF v_catalog_id IS NULL AND v_item_id IS NOT NULL THEN
    SELECT id INTO v_catalog_id FROM public.count_catalog_products WHERE id=v_item_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'ITEM_TO_EDIT_NOT_FOUND'; END IF;
  END IF;

  v_unit_class:=coalesce(nullif(v_item->>'counting_method',''),'count');
  IF v_unit_class NOT IN ('count','mass','volume','length','area','other') THEN
    RAISE EXCEPTION 'INVALID_COUNTING_METHOD';
  END IF;
  IF v_unit_class NOT IN ('count','mass','volume') AND v_item_id IS NULL THEN
    RAISE EXCEPTION 'NEW_ITEMS_REQUIRE_COUNT_MASS_OR_VOLUME';
  END IF;

  IF v_catalog_id IS NULL THEN
    IF NOT v_owner THEN RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED_TO_CREATE_ITEM_MASTER'; END IF;
    v_master_barcode:=coalesce(
      v_barcode,
      'CFI-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,24))
    );
  ELSE
    SELECT * INTO v_master FROM public.count_catalog_products WHERE id=v_catalog_id FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'CATALOG_PRODUCT_NOT_FOUND'; END IF;
    v_master_barcode:=coalesce(v_barcode,v_master.barcode);
  END IF;

  v_barcode_type:=counting_private.resolve_item_barcode_type(
    v_master_barcode,CASE WHEN v_master_barcode LIKE 'CFI-%' THEN 'INTERNAL' ELSE 'AUTO' END
  );
  v_item_kind:=CASE
    WHEN v_unit_class='mass' THEN 'WEIGHED'
    WHEN v_barcode_type='INTERNAL' THEN 'NO_BARCODE'
    ELSE 'BARCODED'
  END;
  v_precision:=CASE WHEN v_unit_class='count' THEN 0 ELSE 3 END;
  v_units:=counting_private.normalize_product_units(
    v_units || jsonb_build_array(jsonb_build_object(
      '__countflow_unit_meta',true,
      'unit_class',v_unit_class,
      'decimal_precision',v_precision,
      'item_kind',v_item_kind,
      'barcode_type',v_barcode_type
    )),
    v_base_unit,v_master_barcode,v_barcode_type,v_item_kind
  );

  IF v_catalog_id IS NULL THEN
    INSERT INTO public.count_catalog_products(
      id,canonical_sku,barcode,name,category,base_unit,units,image_storage_path,
      source_type,is_active,created_by,updated_by
    ) VALUES(
      v_candidate_id,v_sku,v_master_barcode,v_name,v_category,v_base_unit,v_units,v_image_path,
      'curated',true,v_actor,v_actor
    )
    RETURNING id INTO v_catalog_id;

    IF v_status='LEGACY_TARGET' THEN
      v_project_product_out:=(v_resolution->>'legacy_project_product_id')::uuid;
      UPDATE public.count_products
      SET catalog_product_id=v_catalog_id,updated_at=now()
      WHERE id=v_project_product_out AND project_id=v_project_id;
      IF NOT FOUND THEN RAISE EXCEPTION 'LEGACY_PROJECT_ITEM_NOT_FOUND'; END IF;
    END IF;
  ELSE
    IF v_owner AND v_update_master THEN
      UPDATE public.count_catalog_products
      SET canonical_sku=coalesce(v_sku,canonical_sku),
          barcode=coalesce(v_barcode,barcode),
          name=v_name,
          category=v_category,
          base_unit=v_base_unit,
          units=v_units,
          image_storage_path=CASE
            WHEN coalesce((v_item->>'clear_image')::boolean,false) THEN NULL
            ELSE coalesce(v_image_path,image_storage_path)
          END,
          updated_by=v_actor,
          updated_at=now()
      WHERE id=v_catalog_id;
    ELSE
      SELECT * INTO v_master FROM public.count_catalog_products WHERE id=v_catalog_id;
      IF v_barcode IS NOT NULL
         AND lower(btrim(coalesce(v_master.barcode,''))) IS DISTINCT FROM lower(v_barcode)
         AND NOT EXISTS(
           SELECT 1 FROM public.count_catalog_product_identifiers i
           WHERE i.catalog_product_id=v_catalog_id
             AND i.identifier_type IN ('barcode','gtin','ean','upc')
             AND lower(btrim(coalesce(i.normalized_value,i.identifier_value)))=lower(v_barcode)
         ) THEN
        RAISE EXCEPTION 'ITEM_CORE_UPDATE_REQUIRES_PLATFORM_OWNER';
      END IF;
    END IF;
  END IF;

  SELECT * INTO v_master FROM public.count_catalog_products WHERE id=v_catalog_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'CATALOG_PRODUCT_NOT_FOUND_AFTER_UPSERT'; END IF;

  IF v_client_id IS NOT NULL THEN
    SELECT id INTO v_client_product_id
    FROM public.count_client_products
    WHERE client_id=v_client_id AND catalog_product_id=v_catalog_id
    FOR UPDATE;
    v_client_mapping_exists:=FOUND;

    INSERT INTO public.count_client_products(
      client_id,catalog_product_id,client_sku,client_barcode,name_override,
      is_active,created_by,updated_by
    ) VALUES(
      v_client_id,v_catalog_id,v_client_sku,v_client_barcode,
      nullif(btrim(v_client->>'name_override'),''),
      true,v_actor,v_actor
    )
    ON CONFLICT(client_id,catalog_product_id) DO UPDATE SET
      client_sku=EXCLUDED.client_sku,
      client_barcode=EXCLUDED.client_barcode,
      name_override=EXCLUDED.name_override,
      is_active=true,updated_by=v_actor,updated_at=now()
    RETURNING id INTO v_client_product_id;
    v_client_product_created:=NOT v_client_mapping_exists;
  END IF;

  IF v_project_id IS NOT NULL THEN
    SELECT count(*),(array_agg(p.id ORDER BY p.id))[1]
      INTO v_existing_count,v_project_product_out
    FROM public.count_products p
    WHERE p.project_id=v_project_id
      AND (p.catalog_product_id=v_catalog_id OR p.id=v_project_product_id);
    IF v_existing_count>1 THEN
      RETURN jsonb_build_object('status','CONFLICT','matches',jsonb_build_array(
        jsonb_build_object('project_id',v_project_id,'kind','multiple_project_memberships')
      ));
    END IF;

    IF v_client_id IS NOT NULL THEN
      v_sku:=coalesce(v_client_sku,v_master.canonical_sku);
      v_barcode:=coalesce(v_client_barcode,v_master.barcode);
      v_name:=coalesce(nullif(btrim(v_client->>'name_override'),''),v_master.name);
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
    'status','SAVED',
    'catalog_product_id',v_catalog_id,
    'client_product_id',v_client_product_id,
    'client_product_created',v_client_product_created,
    'project_product_id',v_project_product_out,
    'created',(v_status='NOT_FOUND' OR v_status='LEGACY_TARGET'),
    'identity_status',v_status
  );
END;
$function$;

REVOKE ALL ON FUNCTION counting_private.upsert_item_unified(jsonb) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION counting_private.upsert_item_unified(jsonb) TO service_role;

CREATE OR REPLACE FUNCTION public.count_resolve_item_identity_scoped(
  p_barcode text,
  p_sku text,
  p_client_sku text,
  p_client_id uuid,
  p_project_id uuid,
  p_project_product_id uuid,
  p_catalog_product_id uuid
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
  RETURN counting_private.resolve_item_identity_scoped(
    p_barcode,p_sku,p_client_sku,p_client_id,p_project_id,p_project_product_id,p_catalog_product_id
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
          'barcode',v_row->>'barcode',
          'name',v_row->>'name',
          'category',v_row->>'category',
          'base_unit',v_row->>'base_unit',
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

      IF v_result->>'status'='CONFLICT' THEN RAISE EXCEPTION 'ITEM_IDENTITY_CONFLICT'; END IF;
      v_product_id:=(v_result->>'catalog_product_id')::uuid;
      IF v_product_id=ANY(v_seen) THEN v_duplicates:=v_duplicates+1;CONTINUE;END IF;
      v_seen:=array_append(v_seen,v_product_id);
      v_created:=coalesce((v_result->>'created')::boolean,false);
      IF v_created THEN v_catalog_inserted:=v_catalog_inserted+1;
      ELSE v_catalog_matched:=v_catalog_matched+1;END IF;
      IF p_client_id IS NOT NULL AND v_result->>'client_product_id' IS NOT NULL THEN
        IF coalesce((v_result->>'client_product_created')::boolean,false) THEN
          v_client_inserted:=v_client_inserted+1;
        ELSE
          v_client_updated:=v_client_updated+1;
        END IF;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      GET STACKED DIAGNOSTICS v_error=MESSAGE_TEXT;
      v_rejected:=v_rejected+1;
      IF jsonb_array_length(v_errors)<30 THEN
        v_errors:=v_errors||jsonb_build_array(jsonb_build_object(
          'row_number',v_row->>'_row_number',
          'sku',coalesce(v_row->>'canonical_sku',v_row->>'sku',v_row->>'client_sku',''),
          'barcode',coalesce(v_row->>'barcode',v_row->>'client_barcode',''),
          'error',v_error
        ));
      END IF;
    END;
  END LOOP;

  RETURN jsonb_build_object(
    'processed',v_processed,
    'catalog_inserted',v_catalog_inserted,
    'catalog_matched',v_catalog_matched,
    'client_inserted',v_client_inserted,
    'client_updated',v_client_updated,
    'duplicates',v_duplicates,
    'rejected',v_rejected,
    'errors',v_errors
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.count_resolve_item_identity_scoped(text,text,text,uuid,uuid,uuid,uuid) FROM PUBLIC,anon;
REVOKE ALL ON FUNCTION public.count_upsert_item_unified(jsonb) FROM PUBLIC,anon;
REVOKE ALL ON FUNCTION public.count_upsert_items_chunk(uuid,jsonb) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.count_resolve_item_identity_scoped(text,text,text,uuid,uuid,uuid,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.count_upsert_item_unified(jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.count_upsert_items_chunk(uuid,jsonb) TO authenticated;

REVOKE ALL ON FUNCTION counting_private.resolve_item_identity_scoped(text,text,text,uuid,uuid,uuid,uuid) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION counting_private.sync_item_identity_aliases() FROM PUBLIC,anon,authenticated;

COMMENT ON FUNCTION public.count_upsert_item_unified(jsonb)
IS 'Atomic CountFlow item save. A client SKU/barcode remains scoped to its client; only Master primary/UoM codes are registered globally.';
COMMENT ON FUNCTION public.count_upsert_items_chunk(uuid,jsonb)
IS 'Owner-only item import for a client or unlinked Master records. Chunks max 500 rows and reuse the same scoped identity resolver.';
COMMENT ON FUNCTION counting_private.resolve_item_identity_scoped(text,text,text,uuid,uuid,uuid,uuid)
IS 'Central identity resolver. Master identifiers are global; client identifiers are tenant-scoped; project identifiers are project-scoped.';

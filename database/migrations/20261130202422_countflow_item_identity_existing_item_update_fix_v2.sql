
CREATE OR REPLACE FUNCTION counting_private.upsert_item_unified(p_payload jsonb)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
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
  v_master_barcode text;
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

  IF v_barcode IS NULL AND v_sku IS NULL AND v_client_sku IS NULL AND v_client_barcode IS NULL
     AND v_item_id IS NULL AND v_project_product_id IS NULL
     AND coalesce(v_item->>'counting_method','count')<>'mass' THEN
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
    SELECT EXISTS(SELECT 1 FROM public.count_sessions s WHERE s.project_id=v_project_id AND s.status IN ('active','paused','review'))
      INTO v_active_session;
    IF v_active_session THEN RAISE EXCEPTION 'PROJECT_CATALOG_ATTACHMENT_BLOCKED_DURING_OPEN_SESSION'; END IF;
  END IF;

  IF NOT v_owner AND (v_client_id IS NULL OR NOT counting_private.has_client_permission(v_client_id,'catalog.manage')) THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED_TO_EDIT_ITEM_MASTER';
  END IF;

  v_resolution:=counting_private.resolve_item_identity_scoped(
    coalesce(v_barcode,v_client_barcode),v_sku,v_client_sku,v_client_id,v_project_id,v_project_product_id,v_item_id
  );
  v_status:=v_resolution->>'status';
  IF v_status='CONFLICT' THEN RETURN jsonb_build_object('status','CONFLICT','matches',v_resolution->'matches'); END IF;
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
  IF v_unit_class NOT IN ('count','mass','volume','length','area','other') THEN RAISE EXCEPTION 'INVALID_COUNTING_METHOD'; END IF;
  IF v_unit_class NOT IN ('count','mass','volume') AND v_item_id IS NULL THEN
    RAISE EXCEPTION 'NEW_ITEMS_REQUIRE_COUNT_MASS_OR_VOLUME';
  END IF;

  IF v_catalog_id IS NULL THEN
    IF NOT v_owner THEN RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED_TO_CREATE_ITEM_MASTER'; END IF;
    v_master_barcode:=coalesce(v_barcode,'CFI-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,24)));
  ELSE
    SELECT * INTO v_master FROM public.count_catalog_products WHERE id=v_catalog_id FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'CATALOG_PRODUCT_NOT_FOUND'; END IF;
    v_master_barcode:=coalesce(v_barcode,v_master.barcode);
  END IF;

  v_barcode_type:=counting_private.resolve_item_barcode_type(
    v_master_barcode,CASE WHEN v_master_barcode LIKE 'CFI-%' THEN 'INTERNAL' ELSE 'AUTO' END
  );
  v_item_kind:=CASE WHEN v_unit_class='mass' THEN 'WEIGHED' WHEN v_barcode_type='INTERNAL' THEN 'NO_BARCODE' ELSE 'BARCODED' END;
  v_precision:=CASE WHEN v_unit_class='count' THEN 0 ELSE 3 END;
  v_units:=counting_private.normalize_product_units(
    v_units||jsonb_build_array(jsonb_build_object('__countflow_unit_meta',true,'unit_class',v_unit_class,
      'decimal_precision',v_precision,'item_kind',v_item_kind,'barcode_type',v_barcode_type)),
    v_base_unit,v_master_barcode,v_barcode_type,v_item_kind
  );

  IF v_catalog_id IS NULL THEN
    INSERT INTO public.count_catalog_products(
      id,canonical_sku,barcode,name,category,base_unit,units,image_storage_path,source_type,is_active,created_by,updated_by
    ) VALUES(v_candidate_id,v_sku,v_master_barcode,v_name,v_category,v_base_unit,v_units,v_image_path,'curated',true,v_actor,v_actor)
    RETURNING id INTO v_catalog_id;
    IF v_status='LEGACY_TARGET' THEN
      v_project_product_out:=(v_resolution->>'legacy_project_product_id')::uuid;
      UPDATE public.count_products SET catalog_product_id=v_catalog_id,updated_at=now()
      WHERE id=v_project_product_out AND project_id=v_project_id;
      IF NOT FOUND THEN RAISE EXCEPTION 'LEGACY_PROJECT_ITEM_NOT_FOUND'; END IF;
    END IF;
  ELSE
    IF v_owner AND v_update_master THEN
      UPDATE public.count_catalog_products
      SET canonical_sku=coalesce(v_sku,canonical_sku),barcode=coalesce(v_barcode,barcode),name=v_name,
          category=v_category,base_unit=v_base_unit,units=v_units,
          image_storage_path=CASE WHEN coalesce((v_item->>'clear_image')::boolean,false) THEN NULL ELSE coalesce(v_image_path,image_storage_path) END,
          updated_by=v_actor,updated_at=now()
      WHERE id=v_catalog_id;
    ELSE
      SELECT * INTO v_master FROM public.count_catalog_products WHERE id=v_catalog_id;
      IF v_barcode IS NOT NULL AND lower(btrim(coalesce(v_master.barcode,''))) IS DISTINCT FROM lower(v_barcode)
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
    SELECT id INTO v_client_product_id FROM public.count_client_products
    WHERE client_id=v_client_id AND catalog_product_id=v_catalog_id FOR UPDATE;
    v_client_mapping_exists:=FOUND;
    INSERT INTO public.count_client_products(client_id,catalog_product_id,client_sku,client_barcode,name_override,is_active,created_by,updated_by)
    VALUES(v_client_id,v_catalog_id,v_client_sku,v_client_barcode,nullif(btrim(v_client->>'name_override'),''),true,v_actor,v_actor)
    ON CONFLICT(client_id,catalog_product_id) DO UPDATE SET
      client_sku=EXCLUDED.client_sku,client_barcode=EXCLUDED.client_barcode,name_override=EXCLUDED.name_override,
      is_active=true,updated_by=v_actor,updated_at=now()
    RETURNING id INTO v_client_product_id;
    v_client_product_created:=NOT v_client_mapping_exists;
  END IF;

  IF v_project_id IS NOT NULL THEN
    SELECT count(*),(array_agg(p.id ORDER BY p.id))[1]
      INTO v_existing_count,v_project_product_out
    FROM public.count_products p
    WHERE p.project_id=v_project_id AND (p.catalog_product_id=v_catalog_id OR p.id=v_project_product_id);
    IF v_existing_count>1 THEN
      RETURN jsonb_build_object('status','CONFLICT','matches',jsonb_build_array(jsonb_build_object('project_id',v_project_id,'kind','multiple_project_memberships')));
    END IF;

    IF v_client_id IS NOT NULL THEN
      v_sku:=coalesce(v_client_sku,v_master.canonical_sku);
      v_barcode:=coalesce(v_client_barcode,v_master.barcode);
      v_name:=coalesce(nullif(btrim(v_client->>'name_override'),''),v_master.name);
    ELSE
      v_sku:=v_master.canonical_sku;v_barcode:=v_master.barcode;v_name:=v_master.name;
    END IF;

    IF v_existing_count=1 THEN
      UPDATE public.count_products SET sku=v_sku,barcode=v_barcode,name=v_name,category=v_master.category,
        base_unit=v_master.base_unit,units=v_master.units,catalog_product_id=v_catalog_id,
        client_product_id=v_client_product_id,updated_at=now()
      WHERE id=v_project_product_out AND project_id=v_project_id;
    ELSE
      INSERT INTO public.count_products(project_id,sku,barcode,name,category,base_unit,units,expected_qty,is_active,catalog_product_id,client_product_id,updated_at)
      VALUES(v_project_id,v_sku,v_barcode,v_name,v_master.category,v_master.base_unit,v_master.units,NULL,true,v_catalog_id,v_client_product_id,now())
      RETURNING id INTO v_project_product_out;
    END IF;
  END IF;

  RETURN jsonb_build_object('status','SAVED','catalog_product_id',v_catalog_id,'client_product_id',v_client_product_id,
    'client_product_created',v_client_product_created,'project_product_id',v_project_product_out,
    'created',(v_status='NOT_FOUND' OR v_status='LEGACY_TARGET'),'identity_status',v_status);
END;
$function$;

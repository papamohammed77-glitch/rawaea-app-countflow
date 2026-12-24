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
    SELECT coalesce(array_agg(p.catalog_product_id) FILTER (WHERE p.catalog_product_id IS NOT NULL),ARRAY[]::uuid[]) INTO v_hits
    FROM public.count_products p
    WHERE p.project_id=p_project_id AND p.barcode IS NOT NULL AND btrim(p.barcode)<>'' AND lower(btrim(p.barcode))=v_barcode;
    v_catalog_ids:=v_catalog_ids||v_hits;
  END IF;

  IF p_project_id IS NOT NULL AND v_sku IS NOT NULL THEN
    SELECT coalesce(array_agg(p.catalog_product_id) FILTER (WHERE p.catalog_product_id IS NOT NULL),ARRAY[]::uuid[]) INTO v_hits
    FROM public.count_products p
    WHERE p.project_id=p_project_id AND p.sku IS NOT NULL AND btrim(p.sku)<>'' AND lower(btrim(p.sku))=v_sku;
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

  -- Do not collapse a globally matching barcode with an unregistered, different canonical SKU.
  -- A registered platform/manufacturer/legacy SKU alias remains an accepted identity.
  IF v_barcode IS NOT NULL AND v_sku IS NOT NULL
     AND coalesce(array_length(v_catalog_ids,1),0)=1
     AND EXISTS (
       SELECT 1 FROM public.count_catalog_products c
       WHERE c.id=v_catalog_ids[1]
         AND (
           lower(btrim(coalesce(c.barcode,'')))=v_barcode
           OR EXISTS (
             SELECT 1 FROM public.count_catalog_product_identifiers i
             WHERE i.catalog_product_id=c.id
               AND i.identifier_type IN ('barcode','gtin','ean','upc')
               AND lower(btrim(coalesce(i.normalized_value,i.identifier_value)))=v_barcode
           )
         )
         AND nullif(lower(btrim(c.canonical_sku)),'') IS NOT NULL
         AND lower(btrim(c.canonical_sku))<>v_sku
         AND NOT EXISTS (
           SELECT 1 FROM public.count_catalog_product_identifiers i
           WHERE i.catalog_product_id=c.id
             AND i.identifier_type IN ('manufacturer_sku','platform_sku','legacy_code')
             AND lower(btrim(coalesce(i.normalized_value,i.identifier_value)))=v_sku
         )
     ) THEN
    RETURN jsonb_build_object(
      'status','CONFLICT',
      'matches',jsonb_build_array(
        jsonb_build_object('catalog_product_id',v_catalog_ids[1],'kind','barcode_sku_mismatch')
      )
    );
  END IF;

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
$function$
;

CREATE OR REPLACE FUNCTION counting_private.is_valid_product_image_reference(
  p_project_id uuid,
  p_reference text,
  p_require_storage_object boolean DEFAULT false
)
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_reference text;
  v_prefix text;
  v_filename text;
  v_host text;
  v_catalog_id_text text;
BEGIN
  IF p_reference IS NULL OR p_reference='' THEN RETURN true; END IF;
  IF p_project_id IS NULL THEN RETURN false; END IF;
  v_reference:=btrim(p_reference);
  IF v_reference<>p_reference OR length(v_reference)>2048
     OR v_reference ~ '[[:space:]]' OR strpos(v_reference,chr(92))>0 THEN
    RETURN false;
  END IF;

  IF v_reference ~* '^https://' THEN
    IF v_reference ~* '/storage/v1/object/sign/'
       OR v_reference ~* '[?&](token|expiresin)=' THEN RETURN false; END IF;
    v_host:=split_part(split_part(split_part(v_reference,'/',3),'?','1'),'#',1);
    IF v_host='' OR strpos(v_host,'@')>0
       OR v_host !~ '^[A-Za-z0-9.-]+(:[0-9]{1,5})?$' THEN RETURN false; END IF;
    RETURN true;
  END IF;

  IF v_reference ~* '^[a-z][a-z0-9+.-]*://' THEN RETURN false; END IF;

  -- The object must belong to the active global catalogue row and that row must
  -- have an active mapping to the client owning this project. This works before
  -- the new count_products row becomes visible to its BEFORE trigger.
  IF v_reference ~ '^catalog/products/[0-9a-fA-F-]{36}/[A-Za-z0-9][A-Za-z0-9._-]{0,180}$'
     AND v_reference ~* '\.(jpg|jpeg|png)$' THEN
    v_catalog_id_text:=split_part(split_part(v_reference,'/',3), '/',1);
    IF NOT p_require_storage_object THEN
      RETURN EXISTS(
        SELECT 1
        FROM public.count_projects pr
        JOIN public.count_client_products cp
          ON cp.client_id=pr.client_id AND cp.catalog_product_id::text=v_catalog_id_text
        JOIN public.count_catalog_products c
          ON c.id=cp.catalog_product_id AND c.image_storage_path=v_reference AND c.is_active
        WHERE pr.id=p_project_id AND cp.is_active
      );
    END IF;
    RETURN EXISTS(
      SELECT 1
      FROM public.count_projects pr
      JOIN public.count_client_products cp
        ON cp.client_id=pr.client_id AND cp.catalog_product_id::text=v_catalog_id_text
      JOIN public.count_catalog_products c
        ON c.id=cp.catalog_product_id AND c.image_storage_path=v_reference AND c.is_active
      JOIN storage.objects o
        ON o.bucket_id='counting-product-images' AND o.name=v_reference
      WHERE pr.id=p_project_id AND cp.is_active
        AND o.metadata->>'mimetype' IN ('image/jpeg','image/png')
        AND CASE WHEN coalesce(o.metadata->>'size','') ~ '^[0-9]+$'
          THEN (o.metadata->>'size')::bigint BETWEEN 1 AND 1048576 ELSE false END
    );
  END IF;

  -- Project-owned images are scoped to one project and match the client-facing
  -- Excel image contract: JPEG/PNG up to 1 MiB.
  v_prefix:=p_project_id::text||'/products/';
  IF left(v_reference,length(v_prefix))<>v_prefix THEN RETURN false; END IF;
  v_filename:=substr(v_reference,length(v_prefix)+1);
  IF v_filename !~ '^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$'
     OR v_filename !~* '.*\.(jpg|jpeg|png)$' THEN RETURN false; END IF;
  IF NOT p_require_storage_object THEN RETURN true; END IF;
  RETURN EXISTS(
    SELECT 1 FROM storage.objects o
    WHERE o.bucket_id='counting-product-images'
      AND o.name=v_reference
      AND o.metadata->>'mimetype' IN ('image/jpeg','image/png')
      AND CASE WHEN coalesce(o.metadata->>'size','') ~ '^[0-9]+$'
        THEN (o.metadata->>'size')::bigint BETWEEN 1 AND 1048576 ELSE false END
  );
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.enforce_count_product_image_reference()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
  NEW.image_url:=nullif(btrim(NEW.image_url),'');
  IF NEW.image_url ~ '^catalog/products/' AND (
    NEW.catalog_product_id IS NULL
    OR NEW.image_url !~ ('^catalog/products/'||NEW.catalog_product_id::text||'/')
  ) THEN
    RAISE EXCEPTION USING ERRCODE='23514',MESSAGE='PRODUCT_IMAGE_CATALOG_ID_MISMATCH';
  END IF;
  IF NOT counting_private.is_valid_product_image_reference(NEW.project_id,NEW.image_url,true) THEN
    RAISE EXCEPTION USING ERRCODE='23514',MESSAGE='INVALID_PRODUCT_IMAGE_REFERENCE';
  END IF;
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS count_products_product_image_reference_guard ON public.count_products;
CREATE TRIGGER count_products_product_image_reference_guard
BEFORE INSERT OR UPDATE OF project_id,catalog_product_id,image_url
ON public.count_products
FOR EACH ROW
EXECUTE FUNCTION counting_private.enforce_count_product_image_reference();

CREATE OR REPLACE FUNCTION counting_private.can_read_catalog_image(p_catalog_product_id_text text)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT (SELECT auth.uid()) IS NOT NULL
    AND (
      counting_private.is_platform_owner()
      OR counting_private.can_browse_catalog()
      OR EXISTS (
        SELECT 1
        FROM public.count_client_products cp
        JOIN public.count_projects pr ON pr.client_id=cp.client_id
        JOIN public.count_members m ON m.project_id=pr.id
        WHERE cp.catalog_product_id::text=p_catalog_product_id_text
          AND cp.is_active
          AND m.user_id=(SELECT auth.uid())
          AND m.status IN ('active','paused')
      )
      OR EXISTS (
        SELECT 1
        FROM public.count_client_products cp
        JOIN public.count_client_members cm ON cm.client_id=cp.client_id
        WHERE cp.catalog_product_id::text=p_catalog_product_id_text
          AND cp.is_active
          AND cm.user_id=(SELECT auth.uid())
          AND cm.status IN ('active','paused')
      )
    );
$function$;
REVOKE ALL ON FUNCTION counting_private.can_read_catalog_image(text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION counting_private.can_read_catalog_image(text) TO authenticated;

CREATE OR REPLACE FUNCTION public.count_set_catalog_product_image(
  p_catalog_product_id uuid,
  p_storage_path text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_actor uuid := (SELECT auth.uid());
  v_old_path text;
  v_new_path text := nullif(btrim(p_storage_path),'');
  v_synced integer := 0;
BEGIN
  IF v_actor IS NULL OR NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED';
  END IF;

  SELECT image_storage_path INTO v_old_path
  FROM public.count_catalog_products
  WHERE id=p_catalog_product_id
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'CATALOG_PRODUCT_NOT_FOUND'; END IF;

  IF v_new_path IS NOT NULL THEN
    IF v_new_path !~ ('^catalog/products/'||p_catalog_product_id::text||'/[A-Za-z0-9][A-Za-z0-9._-]{0,180}$')
       OR v_new_path !~* '\.(jpg|jpeg|png)$' THEN
      RAISE EXCEPTION 'INVALID_CATALOG_PRODUCT_IMAGE_PATH';
    END IF;
    IF NOT EXISTS(
      SELECT 1 FROM storage.objects o
      WHERE o.bucket_id='counting-product-images' AND o.name=v_new_path
        AND o.metadata->>'mimetype' IN ('image/jpeg','image/png')
        AND CASE WHEN coalesce(o.metadata->>'size','') ~ '^[0-9]+$'
          THEN (o.metadata->>'size')::bigint BETWEEN 1 AND 1048576 ELSE false END
    ) THEN
      RAISE EXCEPTION 'CATALOG_PRODUCT_IMAGE_OBJECT_NOT_FOUND_OR_INVALID';
    END IF;
  END IF;

  UPDATE public.count_catalog_products
  SET image_storage_path=v_new_path,updated_by=v_actor,updated_at=now()
  WHERE id=p_catalog_product_id;

  UPDATE public.count_products p
  SET image_url=v_new_path,updated_at=now()
  FROM public.count_projects pr, public.count_client_products cp
  WHERE p.catalog_product_id=p_catalog_product_id
    AND pr.id=p.project_id
    AND cp.id=p.client_product_id
    AND cp.client_id=pr.client_id
    AND cp.catalog_product_id=p_catalog_product_id
    AND cp.is_active
    AND (p.image_url IS NULL OR p.image_url IS NOT DISTINCT FROM v_old_path)
    AND p.image_url IS DISTINCT FROM v_new_path;
  GET DIAGNOSTICS v_synced=ROW_COUNT;

  RETURN jsonb_build_object(
    'catalog_product_id',p_catalog_product_id,
    'old_path',v_old_path,
    'storage_path',v_new_path,
    'synced_project_products',v_synced
  );
END;
$function$;
REVOKE ALL ON FUNCTION public.count_set_catalog_product_image(uuid,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.count_set_catalog_product_image(uuid,text) TO authenticated;
COMMENT ON FUNCTION public.count_set_catalog_product_image(uuid,text)
IS 'Owner-only catalogue image setter. Requires an existing private JPEG/PNG object, updates the master reference, and synchronizes linked project items without overwriting project-specific images.';

DROP POLICY IF EXISTS count_catalog_image_read ON storage.objects;
CREATE POLICY count_catalog_image_read
ON storage.objects
FOR SELECT TO authenticated
USING (
  bucket_id='counting-product-images'
  AND cardinality(storage.foldername(name))=3
  AND (storage.foldername(name))[1]='catalog'
  AND (storage.foldername(name))[2]='products'
  AND EXISTS (
    SELECT 1 FROM public.count_catalog_products c
    WHERE c.id::text=(storage.foldername(objects.name))[3]
      AND c.image_storage_path=objects.name
      AND c.is_active
  )
  AND counting_private.can_read_catalog_image((storage.foldername(objects.name))[3])
);

REVOKE ALL ON FUNCTION counting_private.resolve_item_identity_scoped(text,text,text,uuid,uuid,uuid,uuid) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION counting_private.is_valid_product_image_reference(uuid,text,boolean) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION counting_private.enforce_count_product_image_reference() FROM PUBLIC,anon,authenticated;
COMMENT ON FUNCTION counting_private.resolve_item_identity_scoped(text,text,text,uuid,uuid,uuid,uuid)
IS 'Scoped item identity resolver; a globally matched barcode paired with a different unregistered canonical SKU is a conflict, not a duplicate.';
COMMENT ON FUNCTION counting_private.is_valid_product_image_reference(uuid,text,boolean)
IS 'Validates safe external HTTPS, project-owned JPEG/PNG images, and mapped catalogue JPEG/PNG objects with existence and size checks.';
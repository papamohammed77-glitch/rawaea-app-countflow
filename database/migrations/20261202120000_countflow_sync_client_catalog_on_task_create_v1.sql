-- Ensure client catalog mappings are attached to the client's persistent count workspace
-- before a new operation becomes visible. This removes the need for 1-by-1 item attachment.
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

  SELECT p.client_id
  INTO v_project_client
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

  -- Serialize workspace catalog attachment to avoid concurrent duplicate links.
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
    WHERE cp.client_id=p_client_id
      AND cp.is_active
      AND c.is_active
  )
  SELECT count(*)::integer INTO v_source_count FROM source_rows;

  IF v_source_count=0 THEN
    RETURN jsonb_build_object(
      'available',0,'attached',0,'backfilled',0,'already_linked',0
    );
  END IF;

  WITH source_rows AS MATERIALIZED (
    SELECT
      cp.id AS client_product_id,
      c.id AS catalog_product_id,
      coalesce(nullif(btrim(cp.client_sku),''),nullif(btrim(c.canonical_sku),'')) AS sku,
      coalesce(nullif(btrim(cp.client_barcode),''),nullif(btrim(c.barcode),'')) AS barcode
    FROM public.count_client_products cp
    JOIN public.count_catalog_products c ON c.id=cp.catalog_product_id
    WHERE cp.client_id=p_client_id
      AND cp.is_active
      AND c.is_active
  )
  SELECT count(*)::integer INTO v_duplicate_count
  FROM source_rows a
  JOIN source_rows b ON a.client_product_id<b.client_product_id
  WHERE (a.sku IS NOT NULL AND b.sku IS NOT NULL AND lower(a.sku)=lower(b.sku))
     OR (a.barcode IS NOT NULL AND b.barcode IS NOT NULL AND lower(a.barcode)=lower(b.barcode));

  IF v_duplicate_count>0 THEN
    RAISE EXCEPTION 'CLIENT_CATALOG_HAS_DUPLICATE_IDENTITIES:%',v_duplicate_count;
  END IF;

  WITH source_rows AS MATERIALIZED (
    SELECT
      cp.id AS client_product_id,
      c.id AS catalog_product_id,
      coalesce(nullif(btrim(cp.client_sku),''),nullif(btrim(c.canonical_sku),'')) AS sku,
      coalesce(nullif(btrim(cp.client_barcode),''),nullif(btrim(c.barcode),'')) AS barcode
    FROM public.count_client_products cp
    JOIN public.count_catalog_products c ON c.id=cp.catalog_product_id
    WHERE cp.client_id=p_client_id
      AND cp.is_active
      AND c.is_active
  )
  SELECT count(*)::integer INTO v_conflict_count
  FROM source_rows src
  JOIN public.count_products p
    ON p.project_id=p_project_id
   AND (
     (src.sku IS NOT NULL AND p.sku IS NOT NULL AND lower(btrim(p.sku))=lower(src.sku))
     OR
     (src.barcode IS NOT NULL AND p.barcode IS NOT NULL AND lower(btrim(p.barcode))=lower(src.barcode))
   )
  WHERE p.catalog_product_id IS DISTINCT FROM src.catalog_product_id
    AND p.client_product_id IS DISTINCT FROM src.client_product_id;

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
    WHERE p.project_id=p_project_id
      AND (p.catalog_product_id=src.catalog_product_id OR p.client_product_id=src.client_product_id)
  );

  SELECT count(*)::integer INTO v_backfill_count
  FROM public.count_products p
  JOIN public.count_client_products cp
    ON cp.client_id=p_client_id
   AND cp.catalog_product_id=p.catalog_product_id
   AND cp.is_active
  WHERE p.project_id=p_project_id
    AND p.client_product_id IS DISTINCT FROM cp.id;

  -- A new item/master link must not alter an open count's product universe.
  IF v_pending_count+v_backfill_count>0 AND EXISTS (
    SELECT 1
    FROM public.count_sessions s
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
    AND coalesce(nullif(btrim(cp.client_sku),''),nullif(btrim(c.canonical_sku),''),nullif(btrim(cp.client_barcode),''),nullif(btrim(c.barcode),'')) IS NOT NULL
    AND NOT EXISTS (
      SELECT 1 FROM public.count_products p
      WHERE p.project_id=p_project_id
        AND (p.catalog_product_id=c.id OR p.client_product_id=cp.id)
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

-- Extend task creation: create/resolve the task, bind the optional site, then
-- synchronise the entire active client item map to the persistent workspace.
-- If an identity conflict or open-session catalog lock occurs, the task is rolled back.
CREATE OR REPLACE FUNCTION public.count_create_task_for_client_v2(
  p_client_id uuid,
  p_name text,
  p_branch_name text,
  p_planned_start_at timestamptz,
  p_team_ids uuid[],
  p_member_ids uuid[],
  p_operation_code text,
  p_operation_type text,
  p_planned_end_at timestamptz,
  p_timezone text,
  p_priority smallint,
  p_counting_mode text,
  p_show_expected_quantity boolean,
  p_capture_images boolean,
  p_require_images boolean,
  p_allow_unknown_products boolean,
  p_instructions text,
  p_site_location_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_task jsonb;
  v_project_id uuid;
  v_branch_id uuid;
  v_session_id uuid;
  v_sync jsonb;
BEGIN
  v_task := public.count_create_task_for_client(
    p_client_id,
    p_name,
    p_branch_name,
    p_planned_start_at,
    p_team_ids,
    p_member_ids,
    p_operation_code,
    p_operation_type,
    p_planned_end_at,
    p_timezone,
    p_priority,
    p_counting_mode,
    p_show_expected_quantity,
    p_capture_images,
    p_require_images,
    p_allow_unknown_products,
    p_instructions
  );

  v_project_id := (v_task->>'project_id')::uuid;
  v_branch_id := (v_task->>'branch_location_id')::uuid;
  v_session_id := (v_task->>'session_id')::uuid;

  IF v_project_id IS NULL OR v_branch_id IS NULL OR v_session_id IS NULL THEN
    RAISE EXCEPTION 'TASK_CREATION_RESULT_INCOMPLETE';
  END IF;

  IF p_site_location_id IS NOT NULL THEN
    IF NOT EXISTS (
      SELECT 1
      FROM public.count_locations l
      WHERE l.id = p_site_location_id
        AND l.project_id = v_project_id
        AND l.parent_id = v_branch_id
        AND l.location_type IN ('site', 'store', 'warehouse')
    ) THEN
      RAISE EXCEPTION 'SITE_NOT_IN_SELECTED_BRANCH';
    END IF;

    UPDATE public.count_sessions s
    SET site_location_id = p_site_location_id
    WHERE s.id = v_session_id
      AND s.project_id = v_project_id;
  END IF;

  v_sync := counting_private.sync_client_catalog_to_project(p_client_id,v_project_id);

  RETURN v_task || jsonb_build_object(
    'site_location_id',p_site_location_id,
    'client_products_available',coalesce((v_sync->>'available')::integer,0),
    'client_products_attached',coalesce((v_sync->>'attached')::integer,0),
    'client_products_backfilled',coalesce((v_sync->>'backfilled')::integer,0),
    'client_products_already_linked',coalesce((v_sync->>'already_linked')::integer,0)
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.count_create_task_for_client_v2(
  uuid,text,text,timestamptz,uuid[],uuid[],text,text,timestamptz,text,
  smallint,text,boolean,boolean,boolean,boolean,text,uuid
) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.count_create_task_for_client_v2(
  uuid,text,text,timestamptz,uuid[],uuid[],text,text,timestamptz,text,
  smallint,text,boolean,boolean,boolean,boolean,text,uuid
) TO authenticated;

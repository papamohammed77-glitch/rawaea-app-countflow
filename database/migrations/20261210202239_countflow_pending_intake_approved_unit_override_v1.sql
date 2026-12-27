-- LVE-847 approved unit selection for pending product intake.
-- Already applied on rawaea-staging; retained here as the exact migration source.
-- Reconcile the live migration ledger before applying to another initialized database.
ALTER TABLE public.count_pending_intake_resolutions
  ADD COLUMN IF NOT EXISTS approved_unit text
  CHECK(approved_unit IS NULL OR length(btrim(approved_unit)) BETWEEN 1 AND 40);

DROP FUNCTION public.count_resolve_pending_intake(uuid,uuid,uuid,jsonb,jsonb,text);

CREATE OR REPLACE FUNCTION public.count_resolve_pending_intake(p_intake_id uuid, p_resolved_location_id uuid DEFAULT NULL::uuid, p_resolved_product_id uuid DEFAULT NULL::uuid, p_new_location jsonb DEFAULT NULL::jsonb, p_new_product jsonb DEFAULT NULL::jsonb, p_resolution_note text DEFAULT NULL::text, p_approved_unit text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_user uuid := (SELECT auth.uid());
  v_intake public.count_pending_intakes;
  v_session public.count_sessions;
  v_project public.count_projects;
  v_prior public.count_pending_intake_resolutions;
  v_site_id uuid;
  v_shelf_id uuid;
  v_location_id uuid;
  v_location_parent_id uuid;
  v_location public.count_locations;
  v_product_id uuid;
  v_client_product_id uuid;
  v_product public.count_products;
  v_catalog public.count_catalog_products;
  v_entry public.count_entries;
  v_new_name text;
  v_new_unit text;
  v_new_category text;
  v_location_name text;
  v_location_type text;
  v_identity jsonb;
  v_note text;
  v_approved_unit text;
BEGIN
  IF v_user IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  SELECT * INTO v_intake FROM public.count_pending_intakes WHERE id=p_intake_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'PENDING_INTAKE_NOT_FOUND'; END IF;
  IF NOT (
    counting_private.is_platform_owner()
    OR counting_private.has_project_permission(v_intake.project_id,'count.pending.resolve')
    OR counting_private.has_project_permission(v_intake.project_id,'operation.manage')
    OR counting_private.has_project_permission(v_intake.project_id,'team.manage')
  ) THEN RAISE EXCEPTION 'PENDING_INTAKE_RESOLVE_PERMISSION_REQUIRED'; END IF;

  SELECT * INTO v_prior FROM public.count_pending_intake_resolutions WHERE intake_id=v_intake.id;
  IF FOUND THEN
    RETURN jsonb_build_object('status','already_resolved','intake_id',v_intake.id,
      'resolved_location_id',v_prior.resolved_location_id,'resolved_product_id',v_prior.resolved_product_id,
      'count_entry_id',v_prior.count_entry_id,'approved_unit',v_prior.approved_unit,'resolved_at',v_prior.resolved_at);
  END IF;
  SELECT * INTO v_session FROM public.count_sessions
  WHERE id=v_intake.session_id AND project_id=v_intake.project_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  SELECT * INTO v_project FROM public.count_projects WHERE id=v_intake.project_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'PROJECT_NOT_FOUND'; END IF;

  IF v_intake.scan_kind IN ('site','shelf') THEN
    IF p_resolved_product_id IS NOT NULL OR p_new_product IS NOT NULL THEN
      RAISE EXCEPTION 'LOCATION_INTAKE_CANNOT_RESOLVE_TO_PRODUCT';
    END IF;
    IF v_intake.scan_kind='site' THEN
      IF v_intake.site_parent_location_id IS NOT NULL
        AND NOT counting_private.session_location_in_scope(v_intake.session_id,v_intake.site_parent_location_id) THEN
        RAISE EXCEPTION 'SITE_PARENT_OUTSIDE_SESSION_SCOPE';
      END IF;
      IF p_resolved_location_id IS NOT NULL THEN
        SELECT * INTO v_location FROM public.count_locations l
        WHERE l.id=p_resolved_location_id AND l.project_id=v_intake.project_id
          AND l.location_type IN ('site','branch','store','warehouse');
        IF NOT FOUND THEN RAISE EXCEPTION 'RESOLVED_SITE_NOT_FOUND_OR_INVALID_TYPE'; END IF;
        IF v_intake.site_parent_location_id IS NOT NULL
          AND NOT counting_private.is_location_descendant_or_self(v_location.id,v_intake.site_parent_location_id,v_intake.project_id) THEN
          RAISE EXCEPTION 'RESOLVED_SITE_OUTSIDE_CAPTURED_PARENT';
        END IF;
        v_location_id:=v_location.id;
      ELSE
        v_location_name:=nullif(btrim(p_new_location->>'name'),'');
        v_location_type:=coalesce(nullif(btrim(p_new_location->>'location_type'),''),'store');
        IF jsonb_typeof(p_new_location)<>'object' OR v_location_name IS NULL OR length(v_location_name)>240
          OR v_location_type NOT IN ('site','branch','store','warehouse') THEN
          RAISE EXCEPTION 'NEW_SITE_NAME_AND_VALID_TYPE_REQUIRED';
        END IF;
        INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name)
        VALUES(v_intake.project_id,v_intake.site_parent_location_id,v_location_type,v_intake.scan_code,v_location_name)
        RETURNING id INTO v_location_id;
      END IF;
    ELSE
      IF v_intake.site_location_id IS NOT NULL THEN
        v_site_id:=v_intake.site_location_id;
      ELSE
        SELECT r.resolved_location_id INTO v_site_id FROM public.count_pending_intake_resolutions r
        WHERE r.intake_id=v_intake.site_intake_id AND r.project_id=v_intake.project_id;
      END IF;
      IF v_site_id IS NULL OR NOT EXISTS (SELECT 1 FROM public.count_locations l
        WHERE l.id=v_site_id AND l.project_id=v_intake.project_id
          AND l.location_type IN ('site','branch','store','warehouse')) THEN
        RAISE EXCEPTION 'PENDING_SITE_MUST_BE_RESOLVED_FIRST';
      END IF;
      IF p_resolved_location_id IS NOT NULL THEN
        SELECT * INTO v_location FROM public.count_locations l
        WHERE l.id=p_resolved_location_id AND l.project_id=v_intake.project_id
          AND l.location_type IN ('shelf','bin','rack');
        IF NOT FOUND OR NOT counting_private.is_location_descendant_or_self(v_location.id,v_site_id,v_intake.project_id) THEN
          RAISE EXCEPTION 'RESOLVED_SHELF_NOT_FOUND_OR_NOT_UNDER_SITE';
        END IF;
        IF EXISTS (SELECT 1 FROM public.count_locations ch
          WHERE ch.project_id=v_intake.project_id AND ch.parent_id=v_location.id) THEN
          RAISE EXCEPTION 'RESOLVED_SHELF_MUST_BE_LEAF';
        END IF;
        v_location_id:=v_location.id;
      ELSE
        v_location_name:=nullif(btrim(p_new_location->>'name'),'');
        v_location_type:=coalesce(nullif(btrim(p_new_location->>'location_type'),''),'shelf');
        IF jsonb_typeof(p_new_location)<>'object' OR v_location_name IS NULL OR length(v_location_name)>240
          OR v_location_type NOT IN ('shelf','bin','rack') THEN
          RAISE EXCEPTION 'NEW_SHELF_NAME_AND_VALID_TYPE_REQUIRED';
        END IF;
        v_location_parent_id:=coalesce(
          nullif(btrim(p_new_location->>'parent_location_id'),'')::uuid,
          v_site_id
        );
        IF NOT EXISTS (SELECT 1 FROM public.count_locations parent
          WHERE parent.id=v_location_parent_id AND parent.project_id=v_intake.project_id
            AND counting_private.is_location_descendant_or_self(
              parent.id,v_site_id,v_intake.project_id)) THEN
          RAISE EXCEPTION 'NEW_SHELF_PARENT_OUTSIDE_RESOLVED_SITE';
        END IF;
        INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name)
        VALUES(v_intake.project_id,v_location_parent_id,v_location_type,v_intake.scan_code,v_location_name)
        RETURNING id INTO v_location_id;
      END IF;
    END IF;
    IF NOT counting_private.member_has_location_assignment(v_intake.session_id,v_intake.member_id,v_location_id) THEN
      RAISE EXCEPTION 'PENDING_SHELF_RESOLVED_OUTSIDE_COUNTER_ASSIGNMENT';
    END IF;
    IF EXISTS (SELECT 1 FROM public.count_locations l
      WHERE l.project_id=v_intake.project_id AND lower(l.code)=lower(v_intake.scan_code)
        AND l.id<>v_location_id) THEN RAISE EXCEPTION 'LOCATION_BARCODE_ALREADY_USED'; END IF;
    IF EXISTS (SELECT 1 FROM public.count_location_barcode_aliases a
      WHERE a.project_id=v_intake.project_id AND a.normalized_barcode=lower(v_intake.scan_code)
        AND a.location_id<>v_location_id) THEN RAISE EXCEPTION 'LOCATION_BARCODE_ALIAS_CONFLICT'; END IF;
    INSERT INTO public.count_location_barcode_aliases(project_id,normalized_barcode,barcode,location_id,created_by)
    VALUES(v_intake.project_id,lower(v_intake.scan_code),v_intake.scan_code,v_location_id,v_user)
    ON CONFLICT(project_id,normalized_barcode) DO NOTHING;
    INSERT INTO public.count_pending_intake_resolutions(
      intake_id,project_id,session_id,resolved_location_id,resolved_by,resolution_note
    ) VALUES(v_intake.id,v_intake.project_id,v_intake.session_id,v_location_id,v_user,nullif(btrim(p_resolution_note),'')); 
    RETURN jsonb_build_object('status','resolved','intake_id',v_intake.id,'resolved_location_id',v_location_id);
  END IF;

  IF p_resolved_location_id IS NOT NULL OR p_new_location IS NOT NULL THEN
    RAISE EXCEPTION 'PRODUCT_INTAKE_CANNOT_RESOLVE_TO_LOCATION';
  END IF;
  IF v_intake.site_location_id IS NOT NULL THEN
    v_site_id:=v_intake.site_location_id;
  ELSE
    SELECT r.resolved_location_id INTO v_site_id FROM public.count_pending_intake_resolutions r
    WHERE r.intake_id=v_intake.site_intake_id AND r.project_id=v_intake.project_id;
  END IF;
  IF v_intake.shelf_location_id IS NOT NULL THEN
    v_shelf_id:=v_intake.shelf_location_id;
  ELSE
    SELECT r.resolved_location_id INTO v_shelf_id FROM public.count_pending_intake_resolutions r
    WHERE r.intake_id=v_intake.shelf_intake_id AND r.project_id=v_intake.project_id;
  END IF;
  IF v_site_id IS NULL OR v_shelf_id IS NULL THEN RAISE EXCEPTION 'PENDING_SITE_AND_SHELF_MUST_BE_RESOLVED_FIRST'; END IF;
  IF NOT counting_private.member_has_location_assignment(v_intake.session_id,v_intake.member_id,v_shelf_id) THEN
    RAISE EXCEPTION 'PENDING_PRODUCT_SHELF_OUTSIDE_COUNTER_ASSIGNMENT';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_locations sh
    WHERE sh.id=v_shelf_id AND sh.project_id=v_intake.project_id
      AND sh.location_type IN ('shelf','bin','rack')
      AND NOT EXISTS(SELECT 1 FROM public.count_locations ch
        WHERE ch.project_id=sh.project_id AND ch.parent_id=sh.id))
    OR NOT counting_private.is_location_descendant_or_self(v_shelf_id,v_site_id,v_intake.project_id) THEN
    RAISE EXCEPTION 'RESOLVED_PRODUCT_LOCATION_INVALID';
  END IF;
  IF v_session.status<>'active' THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE_REOPEN_BEFORE_PROMOTION'; END IF;

  IF p_new_product IS NOT NULL THEN
    IF v_intake.product_id IS NOT NULL OR p_resolved_product_id IS NOT NULL THEN RAISE EXCEPTION 'PRODUCT_ALREADY_SELECTED'; END IF;
    v_new_name:=nullif(btrim(p_new_product->>'name'),'');
    v_new_unit:=nullif(btrim(p_new_product->>'base_unit'),'');
    v_new_category:=nullif(btrim(p_new_product->>'category'),'');
    IF jsonb_typeof(p_new_product)<>'object' OR v_new_name IS NULL OR length(v_new_name)>240
      OR v_new_unit IS NULL OR length(v_new_unit)>40 THEN RAISE EXCEPTION 'NEW_PRODUCT_NAME_AND_BASE_UNIT_REQUIRED'; END IF;
    v_identity:=counting_private.resolve_item_identity(v_intake.scan_code,NULL,v_project.client_id,v_project.id,NULL,NULL);
    IF coalesce(v_identity->>'status','NOT_FOUND')<>'NOT_FOUND' THEN RAISE EXCEPTION 'BARCODE_ALREADY_EXISTS_LINK_EXISTING_PRODUCT'; END IF;
    INSERT INTO public.count_catalog_products(
      canonical_sku,barcode,name,category,base_unit,units,source_type,is_active,created_by,updated_by
    ) VALUES(NULL,v_intake.scan_code,v_new_name,v_new_category,v_new_unit,
      CASE WHEN jsonb_typeof(p_new_product->'units')='array' THEN p_new_product->'units' ELSE '[]'::jsonb END,
      'curated',true,v_user,v_user) RETURNING * INTO v_catalog;
    IF v_project.client_id IS NOT NULL THEN
      INSERT INTO public.count_client_products(client_id,catalog_product_id,is_active,created_by,updated_by)
      VALUES(v_project.client_id,v_catalog.id,true,v_user,v_user)
      ON CONFLICT(client_id,catalog_product_id) DO UPDATE
        SET is_active=true,updated_by=v_user,updated_at=now()
      RETURNING id INTO v_client_product_id;
    END IF;
    INSERT INTO public.count_products(
      project_id,catalog_product_id,client_product_id,sku,barcode,name,category,base_unit,units,is_active
    ) VALUES(v_project.id,v_catalog.id,v_client_product_id,v_catalog.canonical_sku,v_catalog.barcode,
      v_catalog.name,v_catalog.category,v_catalog.base_unit,v_catalog.units,true)
    RETURNING * INTO v_product;
    v_product_id:=v_product.id;
  ELSE
    IF p_resolved_product_id IS NOT NULL AND v_intake.product_id IS NOT NULL
      AND p_resolved_product_id<>v_intake.product_id THEN RAISE EXCEPTION 'CAPTURED_PRODUCT_CANNOT_BE_REPLACED'; END IF;
    v_product_id:=coalesce(p_resolved_product_id,v_intake.product_id);
    IF v_product_id IS NULL THEN RAISE EXCEPTION 'RESOLVED_PRODUCT_REQUIRED'; END IF;
    SELECT * INTO v_product FROM public.count_products p
    WHERE p.id=v_product_id AND p.project_id=v_intake.project_id AND p.is_active;
    IF NOT FOUND THEN RAISE EXCEPTION 'RESOLVED_PRODUCT_NOT_ACTIVE_IN_PROJECT'; END IF;
    IF v_product.catalog_product_id IS NOT NULL THEN
      SELECT * INTO v_catalog FROM public.count_catalog_products c WHERE c.id=v_product.catalog_product_id AND c.is_active;
      IF NOT FOUND THEN RAISE EXCEPTION 'PRODUCT_CATALOG_MASTER_NOT_FOUND'; END IF;
      v_identity:=counting_private.resolve_item_identity(v_intake.scan_code,NULL,v_project.client_id,v_project.id,NULL,NULL);
      IF v_identity->>'status' NOT IN ('NOT_FOUND','EXISTS') THEN RAISE EXCEPTION 'BARCODE_IDENTITY_CONFLICT'; END IF;
      IF v_identity->>'status'='EXISTS'
        AND (v_identity->>'catalog_product_id')::uuid IS DISTINCT FROM v_catalog.id THEN
        RAISE EXCEPTION 'BARCODE_ALREADY_LINKED_TO_ANOTHER_PRODUCT';
      END IF;
      IF NOT EXISTS (SELECT 1 FROM public.count_catalog_product_identifiers i
        WHERE i.catalog_product_id=v_catalog.id AND i.identifier_type IN ('barcode','gtin','ean','upc')
          AND lower(coalesce(i.normalized_value,i.identifier_value))=lower(v_intake.scan_code)) THEN
        INSERT INTO public.count_catalog_product_identifiers(
          catalog_product_id,identifier_type,identifier_value,normalized_value,source
        ) VALUES(v_catalog.id,'barcode',v_intake.scan_code,lower(v_intake.scan_code),'platform')
        ON CONFLICT DO NOTHING;
      END IF;
    ELSE
      IF EXISTS (SELECT 1 FROM public.count_products other
        WHERE other.project_id=v_intake.project_id AND other.id<>v_product.id
          AND lower(btrim(other.barcode))=lower(v_intake.scan_code)) THEN
        RAISE EXCEPTION 'BARCODE_ALREADY_LINKED_TO_ANOTHER_PROJECT_PRODUCT';
      END IF;
    END IF;
  END IF;

  IF EXISTS (SELECT 1 FROM public.count_products other
    WHERE other.project_id=v_intake.project_id AND other.id<>v_product.id
      AND lower(btrim(other.barcode))=lower(v_intake.scan_code)) THEN
    RAISE EXCEPTION 'BARCODE_ALREADY_LINKED_TO_ANOTHER_PROJECT_PRODUCT';
  END IF;
  IF EXISTS (SELECT 1 FROM public.count_product_barcode_aliases a
    WHERE a.project_id=v_intake.project_id AND a.normalized_barcode=lower(v_intake.scan_code)
      AND a.product_id<>v_product.id) THEN
    RAISE EXCEPTION 'PROJECT_PRODUCT_BARCODE_ALIAS_CONFLICT';
  END IF;
  INSERT INTO public.count_product_barcode_aliases(
    project_id,normalized_barcode,barcode,product_id,created_by
  ) VALUES(v_intake.project_id,lower(v_intake.scan_code),v_intake.scan_code,v_product.id,v_user)
  ON CONFLICT(project_id,normalized_barcode) DO NOTHING;

  v_approved_unit:=coalesce(nullif(btrim(p_approved_unit),''),v_intake.unit);
  IF v_approved_unit IS NULL OR length(v_approved_unit)>40 THEN
    RAISE EXCEPTION 'APPROVED_UNIT_REQUIRED';
  END IF;
  IF NOT (v_product.base_unit=v_approved_unit OR EXISTS (
    SELECT 1 FROM jsonb_array_elements(CASE WHEN jsonb_typeof(v_product.units)='array'
      THEN v_product.units ELSE '[]'::jsonb END) u(value)
    WHERE coalesce(u.value->>'name',u.value#>>'{}')=v_approved_unit
  )) THEN RAISE EXCEPTION 'UNIT_NOT_ALLOWED_FOR_RESOLVED_PRODUCT'; END IF;
  v_note:=concat_ws(' · ',nullif(v_intake.note,''),'اعتماد سجل ميداني مجهول: '||v_intake.id::text);
  SELECT * INTO v_entry FROM public.count_entries e
  WHERE e.session_id=v_intake.session_id AND e.client_event_id=v_intake.client_event_id;
  IF FOUND THEN
    IF v_entry.project_id IS DISTINCT FROM v_intake.project_id
      OR v_entry.member_id IS DISTINCT FROM v_intake.member_id
      OR v_entry.product_id IS DISTINCT FROM v_product_id
      OR v_entry.location_id IS DISTINCT FROM v_shelf_id
      OR v_entry.quantity IS DISTINCT FROM v_intake.quantity
      OR v_entry.unit IS DISTINCT FROM v_intake.unit
      OR v_entry.scan_code IS DISTINCT FROM v_intake.scan_code
      OR v_entry.device_id IS DISTINCT FROM v_intake.device_id THEN
      RAISE EXCEPTION 'PENDING_INTAKE_APPROVAL_IDEMPOTENCY_CONFLICT';
    END IF;
  ELSE
    INSERT INTO public.count_entries(
      session_id,project_id,product_id,location_id,member_id,client_event_id,
      quantity,unit,scan_code,device_id,note,counted_at
    ) VALUES (
      v_intake.session_id,v_intake.project_id,v_product_id,v_shelf_id,v_intake.member_id,
      v_intake.client_event_id,v_intake.quantity,v_approved_unit,v_intake.scan_code,
      v_intake.device_id,v_note,v_intake.counted_at
    ) RETURNING * INTO v_entry;
  END IF;
  INSERT INTO public.count_pending_intake_resolutions(
    intake_id,project_id,session_id,resolved_location_id,resolved_product_id,count_entry_id,
    resolved_by,resolution_note,approved_unit
  ) VALUES(v_intake.id,v_intake.project_id,v_intake.session_id,v_shelf_id,v_product_id,v_entry.id,
    v_user,nullif(btrim(p_resolution_note),''),v_approved_unit);
  RETURN jsonb_build_object('status','resolved','intake_id',v_intake.id,
    'resolved_product_id',v_product_id,'resolved_location_id',v_shelf_id,'count_entry_id',v_entry.id);
END;
$function$
;

GRANT EXECUTE ON FUNCTION public.count_resolve_pending_intake(uuid,uuid,uuid,jsonb,jsonb,text,text) TO authenticated;
REVOKE ALL ON FUNCTION public.count_resolve_pending_intake(uuid,uuid,uuid,jsonb,jsonb,text,text) FROM PUBLIC,anon;

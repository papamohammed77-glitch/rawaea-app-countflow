-- G2 Phase 1: audited, permission-scoped Operations RPCs.

-- No table or column changes. Every function is SECURITY INVOKER.

CREATE OR REPLACE FUNCTION public.count_delete_operation_v1(p_session_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY INVOKER
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions%ROWTYPE;
BEGIN
  IF NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED';
  END IF;
  IF p_session_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_ID_REQUIRED';
  END IF;

  SELECT s.* INTO v_session
    FROM public.count_sessions s
   WHERE s.id=p_session_id
   FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND_OR_NOT_VISIBLE';
  END IF;
  IF v_session.status<>'planned' THEN
    RAISE EXCEPTION 'ONLY_PLANNED_OPERATIONS_CAN_BE_DELETED';
  END IF;

  IF EXISTS (SELECT 1 FROM public.count_entries e WHERE e.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_expected_balances b WHERE b.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_import_batches b WHERE b.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_alerts a WHERE a.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_exports e WHERE e.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_reconciliation_runs r WHERE r.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_reconciliation_lines r WHERE r.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_recount_tasks t WHERE t.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_presence p WHERE p.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_shelf_images i WHERE i.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_session_product_costs c WHERE c.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_pending_intakes i WHERE i.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_pending_intake_resolutions r WHERE r.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_session_teams t WHERE t.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_assignments a WHERE a.session_id=p_session_id) THEN
    RAISE EXCEPTION 'OPERATION_HAS_HISTORY_OR_LINKED_DATA; ARCHIVE_NOT_AVAILABLE_WITHOUT_SCHEMA_CHANGE';
  END IF;

  DELETE FROM public.count_sessions s WHERE s.id=p_session_id;
  RETURN jsonb_build_object('deleted',true,'session_id',p_session_id,
                            'audit_trigger','countflow_audit_row_change');
END;
$function$


CREATE OR REPLACE FUNCTION public.count_operation_live_variance(p_session_id uuid, p_branch_id uuid DEFAULT NULL::uuid, p_shelf_id uuid DEFAULT NULL::uuid, p_status text DEFAULT 'all'::text, p_search text DEFAULT NULL::text, p_limit integer DEFAULT 500, p_offset integer DEFAULT 0)
 RETURNS TABLE(product_id uuid, barcode text, product_name text, image_url text, unit_name text, expected numeric, counted_total numeric, counted_by_location jsonb, variance numeric, locations_count integer, is_duplicate boolean, unit_cost numeric, total_cost numeric, notes text)
 LANGUAGE plpgsql
 SECURITY INVOKER
 STABLE
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_is_owner boolean;
  v_root_id uuid;
  v_search text := nullif(btrim(p_search), '');
  v_limit integer := greatest(1, least(coalesce(p_limit, 500), 500));
  v_offset integer := greatest(0, coalesce(p_offset, 0));
BEGIN
  IF p_session_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_ID_REQUIRED';
  END IF;

  IF lower(coalesce(p_status, 'all')) NOT IN ('all','counted','uncounted','duplicate') THEN
    RAISE EXCEPTION 'INVALID_VARIANCE_STATUS';
  END IF;

  SELECT s.project_id
    INTO v_project_id
    FROM public.count_sessions s
   WHERE s.id = p_session_id;

  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND_OR_NOT_VISIBLE';
  END IF;

  v_is_owner := counting_private.is_platform_owner();

  IF p_branch_id IS NOT NULL AND NOT EXISTS (
    SELECT 1
      FROM public.count_locations l
     WHERE l.id = p_branch_id
       AND l.project_id = v_project_id
       AND l.location_type = 'branch'
  ) THEN
    RAISE EXCEPTION 'BRANCH_NOT_IN_SESSION_PROJECT';
  END IF;

  IF p_shelf_id IS NOT NULL AND NOT EXISTS (
    SELECT 1
      FROM public.count_locations l
     WHERE l.id = p_shelf_id
       AND l.project_id = v_project_id
  ) THEN
    RAISE EXCEPTION 'SHELF_NOT_IN_SESSION_PROJECT';
  END IF;

  IF p_branch_id IS NOT NULL AND p_shelf_id IS NOT NULL THEN
    WITH RECURSIVE branch_tree(id,parent_id) AS (
      SELECT l.id,l.parent_id
        FROM public.count_locations l
       WHERE l.id = p_branch_id AND l.project_id = v_project_id
      UNION ALL
      SELECT child.id,child.parent_id
        FROM public.count_locations child
        JOIN branch_tree parent ON child.parent_id = parent.id
       WHERE child.project_id = v_project_id
    )
    SELECT p_shelf_id
      INTO v_root_id
     WHERE EXISTS (SELECT 1 FROM branch_tree WHERE id = p_shelf_id);

    IF v_root_id IS NULL THEN
      RAISE EXCEPTION 'SHELF_OUTSIDE_SELECTED_BRANCH';
    END IF;
  END IF;

  v_root_id := coalesce(p_shelf_id, p_branch_id);

  RETURN QUERY
  WITH RECURSIVE location_tree(id,parent_id) AS (
    SELECT l.id,l.parent_id
      FROM public.count_locations l
     WHERE l.project_id = v_project_id
       AND v_root_id IS NOT NULL
       AND l.id = v_root_id
    UNION ALL
    SELECT child.id,child.parent_id
      FROM public.count_locations child
      JOIN location_tree parent ON child.parent_id = parent.id
     WHERE child.project_id = v_project_id
  ),
  scope_ids AS (
    SELECT l.id
      FROM public.count_locations l
     WHERE l.project_id = v_project_id
       AND v_root_id IS NULL
    UNION
    SELECT t.id FROM location_tree t
  ),
  expected_positions AS (
    SELECT b.product_id,b.location_id,sum(b.expected_quantity)::numeric AS expected_quantity
      FROM public.count_expected_balances b
     WHERE b.session_id = p_session_id
       AND (v_root_id IS NULL OR EXISTS (SELECT 1 FROM scope_ids s WHERE s.id = b.location_id))
     GROUP BY b.product_id,b.location_id
  ),
  counted_positions AS (
    SELECT e.product_id,e.location_id,sum(e.counted_qty)::numeric AS counted_quantity
      FROM counting_private.session_effective_counts(p_session_id) e
     WHERE v_root_id IS NULL OR EXISTS (SELECT 1 FROM scope_ids s WHERE s.id = e.location_id)
     GROUP BY e.product_id,e.location_id
  ),
  positions AS (
    SELECT coalesce(e.product_id,c.product_id) AS product_id,
           coalesce(e.location_id,c.location_id) AS location_id,
           e.expected_quantity,
           c.counted_quantity
      FROM expected_positions e
      FULL OUTER JOIN counted_positions c
        ON c.product_id = e.product_id
       AND c.location_id IS NOT DISTINCT FROM e.location_id
  ),
  product_rollup AS (
    SELECT x.product_id,
           CASE WHEN count(x.expected_quantity) > 0
                THEN sum(x.expected_quantity) FILTER (WHERE x.expected_quantity IS NOT NULL)
                ELSE NULL END AS expected_quantity,
           coalesce(sum(x.counted_quantity),0)::numeric AS counted_quantity,
           count(DISTINCT x.location_id) FILTER (
             WHERE coalesce(x.counted_quantity,0) > 0 AND x.location_id IS NOT NULL
           )::integer AS location_total,
           coalesce(
             jsonb_agg(
               jsonb_build_object(
                 'location_id',x.location_id,
                 'location_name',l.name,
                 'location_code',l.code,
                 'quantity',x.counted_quantity
               )
               ORDER BY l.sort_order NULLS LAST,l.name
             ) FILTER (WHERE x.location_id IS NOT NULL AND coalesce(x.counted_quantity,0) > 0),
             '[]'::jsonb
           ) AS locations_json
      FROM positions x
      LEFT JOIN public.count_locations l ON l.id = x.location_id
     GROUP BY x.product_id
  ),
  entry_notes AS (
    SELECT e.product_id,
           left(string_agg(DISTINCT nullif(btrim(e.note), ''), ' · '), 2000) AS note_text
      FROM public.count_entries e
     WHERE e.session_id = p_session_id
       AND e.product_id IS NOT NULL
       AND nullif(btrim(e.note), '') IS NOT NULL
       AND (v_root_id IS NULL OR EXISTS (SELECT 1 FROM scope_ids s WHERE s.id=e.location_id))
     GROUP BY e.product_id
  ),
  cost_rows AS (
    SELECT c.product_id,
           CASE
             WHEN v_is_owner
              AND count(*) = count(c.purchase_unit_cost)
              AND count(*) = count(c.currency_code)
              AND count(*) = count(c.unit_factor_to_base)
              AND count(DISTINCT c.purchase_unit_cost) = 1
              AND count(DISTINCT c.currency_code) = 1
              AND count(DISTINCT c.unit_factor_to_base) = 1
              AND max(c.unit_factor_to_base) > 0
             THEN (max(c.purchase_unit_cost) / max(c.unit_factor_to_base))::numeric
             ELSE NULL
           END AS base_unit_cost
      FROM public.count_session_product_costs c
     WHERE c.session_id = p_session_id
       AND v_is_owner
     GROUP BY c.product_id
  ),
  result_rows AS (
    SELECT p.id AS product_id,
           coalesce(nullif(p.barcode,''),nullif(p.sku,'')) AS barcode,
           p.name AS product_name,
           p.image_url,
           p.base_unit AS unit_name,
           r.expected_quantity,
           r.counted_quantity AS counted_total,
           r.locations_json AS counted_by_location,
           CASE WHEN r.expected_quantity IS NULL THEN NULL
                ELSE r.counted_quantity-r.expected_quantity END AS variance,
           coalesce(r.location_total,0)::integer AS locations_count,
           coalesce(r.location_total,0)>1 AS is_duplicate,
           CASE WHEN v_is_owner THEN c.base_unit_cost ELSE NULL END AS unit_cost,
           CASE WHEN v_is_owner AND c.base_unit_cost IS NOT NULL
                THEN r.counted_quantity*c.base_unit_cost ELSE NULL END AS total_cost,
           n.note_text AS notes
      FROM product_rollup r
      JOIN public.count_products p
        ON p.id = r.product_id
       AND p.project_id = v_project_id
      LEFT JOIN cost_rows c ON c.product_id = p.id
      LEFT JOIN entry_notes n ON n.product_id = p.id
  )
  SELECT rr.product_id,rr.barcode,rr.product_name,rr.image_url,rr.unit_name,
         rr.expected,rr.counted_total,rr.counted_by_location,rr.variance,
         rr.locations_count,rr.is_duplicate,rr.unit_cost,rr.total_cost,rr.notes
    FROM result_rows rr
   WHERE (
      v_search IS NULL
      OR coalesce(rr.barcode,'') ILIKE '%'||v_search||'%'
      OR coalesce(rr.product_name,'') ILIKE '%'||v_search||'%'
   )
     AND (
       lower(coalesce(p_status,'all')) = 'all'
       OR (lower(p_status)='counted' AND rr.locations_count>0)
       OR (lower(p_status)='uncounted' AND rr.expected IS NOT NULL AND rr.locations_count=0)
       OR (lower(p_status)='duplicate' AND rr.is_duplicate)
     )
   ORDER BY rr.product_name COLLATE "C",rr.product_id
   LIMIT v_limit OFFSET v_offset;
END;
$function$


CREATE OR REPLACE FUNCTION public.count_update_operation_settings_v1(p_session_id uuid, p_site_location_id uuid, p_operation_code text, p_operation_type text, p_planned_end_at timestamp with time zone, p_timezone text, p_priority smallint, p_counting_mode text, p_show_expected_quantity boolean, p_capture_images boolean, p_require_images boolean, p_allow_unknown_products boolean)
 RETURNS SETOF count_sessions
 LANGUAGE plpgsql
 SECURITY INVOKER
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions%ROWTYPE;
  v_timezone text;
  v_site_valid boolean := false;
BEGIN
  IF NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED';
  END IF;
  IF p_session_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_ID_REQUIRED';
  END IF;

  SELECT s.* INTO v_session
    FROM public.count_sessions s
   WHERE s.id=p_session_id
   FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND_OR_NOT_VISIBLE';
  END IF;
  IF v_session.status<>'planned' THEN
    RAISE EXCEPTION 'OPERATION_SETTINGS_LOCKED_AFTER_COUNTING_STARTS';
  END IF;

  IF p_operation_type IS NULL OR p_operation_type NOT IN ('unclassified','full_inventory','cycle_count','spot_check','recount','audit','other') THEN
    RAISE EXCEPTION 'INVALID_OPERATION_TYPE';
  END IF;
  IF p_counting_mode IS NULL OR p_counting_mode NOT IN ('barcode','manual','mixed') THEN
    RAISE EXCEPTION 'INVALID_COUNTING_MODE';
  END IF;
  IF p_priority IS NULL OR p_priority NOT BETWEEN 1 AND 5 THEN
    RAISE EXCEPTION 'INVALID_OPERATION_PRIORITY';
  END IF;
  IF p_show_expected_quantity IS NULL OR p_capture_images IS NULL
     OR p_require_images IS NULL OR p_allow_unknown_products IS NULL THEN
    RAISE EXCEPTION 'OPERATION_BOOLEAN_SETTING_REQUIRED';
  END IF;
  IF p_require_images AND NOT p_capture_images THEN
    RAISE EXCEPTION 'REQUIRED_IMAGES_MUST_BE_ENABLED';
  END IF;

  v_timezone := nullif(btrim(p_timezone),'');
  IF v_timezone IS NULL OR NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_timezone_names z WHERE z.name=v_timezone
  ) THEN
    RAISE EXCEPTION 'INVALID_OPERATION_TIMEZONE';
  END IF;

  IF p_operation_code IS NOT NULL AND
     upper(btrim(p_operation_code)) !~ '^[A-Z0-9_-]{2,40}$' THEN
    RAISE EXCEPTION 'INVALID_OPERATION_CODE';
  END IF;

  IF p_planned_end_at IS NOT NULL
     AND v_session.planned_start_at IS NOT NULL
     AND p_planned_end_at<=v_session.planned_start_at THEN
    RAISE EXCEPTION 'PLANNED_END_MUST_FOLLOW_START';
  END IF;

  IF p_site_location_id IS NOT NULL THEN
    WITH RECURSIVE branch_tree(id,parent_id) AS (
      SELECT l.id,l.parent_id
        FROM public.count_locations l
       WHERE l.id=v_session.branch_location_id
         AND l.project_id=v_session.project_id
      UNION ALL
      SELECT child.id,child.parent_id
        FROM public.count_locations child
        JOIN branch_tree parent ON child.parent_id=parent.id
       WHERE child.project_id=v_session.project_id
    )
    SELECT EXISTS (SELECT 1 FROM branch_tree WHERE id=p_site_location_id)
      INTO v_site_valid;
    IF NOT v_site_valid THEN
      RAISE EXCEPTION 'SITE_LOCATION_OUTSIDE_OPERATION_BRANCH';
    END IF;
  END IF;

  UPDATE public.count_sessions s
     SET site_location_id=p_site_location_id,
         operation_code=nullif(upper(btrim(p_operation_code)),''),
         operation_type=p_operation_type,
         planned_end_at=p_planned_end_at,
         schedule_timezone=v_timezone,
         priority=p_priority,
         counting_mode=p_counting_mode,
         show_expected_quantity=p_show_expected_quantity,
         capture_images=p_capture_images,
         require_images=p_require_images,
         allow_unknown_products=p_allow_unknown_products,
         updated_at=now()
   WHERE s.id=p_session_id
  RETURNING s.* INTO v_session;

  RETURN NEXT v_session;
END;
$function$


CREATE OR REPLACE FUNCTION public.count_update_operation_v1(p_session_id uuid, p_name text, p_branch_id uuid, p_client_id uuid, p_start_date date, p_notes text)
 RETURNS SETOF count_sessions
 LANGUAGE plpgsql
 SECURITY INVOKER
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions%ROWTYPE;
  v_client_id uuid;
  v_timezone text;
  v_local_time time;
  v_new_start timestamptz;
BEGIN
  IF NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED';
  END IF;
  IF p_session_id IS NULL OR p_client_id IS NULL OR p_branch_id IS NULL OR p_start_date IS NULL THEN
    RAISE EXCEPTION 'REQUIRED_OPERATION_FIELDS_MISSING';
  END IF;
  IF nullif(btrim(p_name),'') IS NULL OR length(btrim(p_name))>160 THEN
    RAISE EXCEPTION 'INVALID_OPERATION_NAME';
  END IF;
  IF p_notes IS NOT NULL AND length(p_notes)>2000 THEN
    RAISE EXCEPTION 'OPERATION_NOTES_TOO_LONG';
  END IF;

  SELECT s.*
    INTO v_session
    FROM public.count_sessions s
   WHERE s.id=p_session_id
   FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND_OR_NOT_VISIBLE';
  END IF;

  SELECT p.client_id
    INTO v_client_id
    FROM public.count_projects p
   WHERE p.id=v_session.project_id;
  IF v_client_id IS DISTINCT FROM p_client_id THEN
    RAISE EXCEPTION 'CLIENT_WORKSPACE_IS_IMMUTABLE';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.count_locations l
     WHERE l.id=p_branch_id
       AND l.project_id=v_session.project_id
       AND l.location_type='branch'
  ) THEN
    RAISE EXCEPTION 'BRANCH_NOT_IN_SESSION_PROJECT';
  END IF;

  v_timezone := coalesce(nullif(v_session.schedule_timezone,''),'Africa/Cairo');
  v_local_time := CASE WHEN v_session.planned_start_at IS NULL
                       THEN time '00:00'
                       ELSE (v_session.planned_start_at AT TIME ZONE v_timezone)::time
                  END;
  v_new_start := (p_start_date::timestamp + v_local_time) AT TIME ZONE v_timezone;

  IF v_session.status IN ('completed','cancelled') THEN
    RAISE EXCEPTION 'CLOSED_OPERATION_IS_READ_ONLY';
  END IF;

  IF v_session.status <> 'planned' THEN
    IF p_branch_id IS DISTINCT FROM v_session.branch_location_id
       OR (v_session.planned_start_at AT TIME ZONE v_timezone)::date IS DISTINCT FROM p_start_date THEN
      RAISE EXCEPTION 'BRANCH_AND_START_DATE_LOCKED_AFTER_COUNTING_STARTS';
    END IF;
  ELSE
    IF v_session.planned_end_at IS NOT NULL AND v_session.planned_end_at<=v_new_start THEN
      RAISE EXCEPTION 'START_DATE_MUST_PRECEDE_PLANNED_END';
    END IF;
  END IF;

  UPDATE public.count_sessions s
     SET name=btrim(p_name),
         branch_location_id=CASE WHEN v_session.status='planned' THEN p_branch_id ELSE s.branch_location_id END,
         planned_start_at=CASE WHEN v_session.status='planned' THEN v_new_start ELSE s.planned_start_at END,
         instructions=nullif(btrim(p_notes),''),
         updated_at=now()
   WHERE s.id=p_session_id
  RETURNING s.* INTO v_session;

  RETURN NEXT v_session;
END;
$function$


ALTER FUNCTION public.count_operation_live_variance(uuid,uuid,uuid,text,text,integer,integer) SECURITY INVOKER;

ALTER FUNCTION public.count_update_operation_v1(uuid,text,uuid,uuid,date,text) SECURITY INVOKER;

ALTER FUNCTION public.count_update_operation_settings_v1(uuid,uuid,text,text,timestamptz,text,smallint,text,boolean,boolean,boolean,boolean) SECURITY INVOKER;

ALTER FUNCTION public.count_delete_operation_v1(uuid) SECURITY INVOKER;

REVOKE ALL ON FUNCTION public.count_operation_live_variance(uuid,uuid,uuid,text,text,integer,integer) FROM PUBLIC;

REVOKE EXECUTE ON FUNCTION public.count_operation_live_variance(uuid,uuid,uuid,text,text,integer,integer) FROM anon;

GRANT EXECUTE ON FUNCTION public.count_operation_live_variance(uuid,uuid,uuid,text,text,integer,integer) TO authenticated;

REVOKE ALL ON FUNCTION public.count_update_operation_v1(uuid,text,uuid,uuid,date,text) FROM PUBLIC;

REVOKE EXECUTE ON FUNCTION public.count_update_operation_v1(uuid,text,uuid,uuid,date,text) FROM anon;

GRANT EXECUTE ON FUNCTION public.count_update_operation_v1(uuid,text,uuid,uuid,date,text) TO authenticated;

REVOKE ALL ON FUNCTION public.count_update_operation_settings_v1(uuid,uuid,text,text,timestamptz,text,smallint,text,boolean,boolean,boolean,boolean) FROM PUBLIC;

REVOKE EXECUTE ON FUNCTION public.count_update_operation_settings_v1(uuid,uuid,text,text,timestamptz,text,smallint,text,boolean,boolean,boolean,boolean) FROM anon;

GRANT EXECUTE ON FUNCTION public.count_update_operation_settings_v1(uuid,uuid,text,text,timestamptz,text,smallint,text,boolean,boolean,boolean,boolean) TO authenticated;

REVOKE ALL ON FUNCTION public.count_delete_operation_v1(uuid) FROM PUBLIC;

REVOKE EXECUTE ON FUNCTION public.count_delete_operation_v1(uuid) FROM anon;

GRANT EXECUTE ON FUNCTION public.count_delete_operation_v1(uuid) TO authenticated;

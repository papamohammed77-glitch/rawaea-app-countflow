-- G2 Preview semantics: expected remains item-level; counted follows selected branch/shelf scope;

-- location count and per-location breakdown remain global for duplicate identification.

-- No table/column/policy/role changes.

CREATE OR REPLACE FUNCTION public.count_operation_live_variance(p_session_id uuid, p_branch_id uuid DEFAULT NULL::uuid, p_shelf_id uuid DEFAULT NULL::uuid, p_status text DEFAULT 'all'::text, p_search text DEFAULT NULL::text, p_limit integer DEFAULT 500, p_offset integer DEFAULT 0)
 RETURNS TABLE(product_id uuid, barcode text, product_name text, image_url text, unit_name text, expected numeric, counted_total numeric, counted_by_location jsonb, variance numeric, locations_count integer, is_duplicate boolean, unit_cost numeric, total_cost numeric, notes text)
 LANGUAGE plpgsql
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
    SELECT 1 FROM public.count_locations l
     WHERE l.id = p_branch_id
       AND l.project_id = v_project_id
       AND l.location_type = 'branch'
  ) THEN
    RAISE EXCEPTION 'BRANCH_NOT_IN_SESSION_PROJECT';
  END IF;

  IF p_shelf_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.count_locations l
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
  expected_all AS (
    SELECT b.product_id,sum(b.expected_quantity)::numeric AS expected_quantity
      FROM public.count_expected_balances b
     WHERE b.session_id = p_session_id
     GROUP BY b.product_id
  ),
  expected_scoped AS (
    SELECT b.product_id,b.location_id,sum(b.expected_quantity)::numeric AS expected_quantity
      FROM public.count_expected_balances b
     WHERE b.session_id = p_session_id
       AND (v_root_id IS NULL OR EXISTS (
         SELECT 1 FROM scope_ids s WHERE s.id = b.location_id
       ))
     GROUP BY b.product_id,b.location_id
  ),
  counted_all AS (
    SELECT e.product_id,e.location_id,sum(e.counted_qty)::numeric AS counted_quantity
      FROM counting_private.session_effective_counts(p_session_id) e
     GROUP BY e.product_id,e.location_id
  ),
  counted_scoped AS (
    SELECT e.product_id,e.location_id,sum(e.counted_qty)::numeric AS counted_quantity
      FROM counting_private.session_effective_counts(p_session_id) e
     WHERE v_root_id IS NULL OR EXISTS (
       SELECT 1 FROM scope_ids s WHERE s.id = e.location_id
     )
     GROUP BY e.product_id,e.location_id
  ),
  scoped_positions AS (
    SELECT coalesce(e.product_id,c.product_id) AS product_id,
           coalesce(e.location_id,c.location_id) AS location_id,
           e.expected_quantity,
           c.counted_quantity
      FROM expected_scoped e
      FULL OUTER JOIN counted_scoped c
        ON c.product_id = e.product_id
       AND c.location_id IS NOT DISTINCT FROM e.location_id
  ),
  scoped_rollup AS (
    SELECT x.product_id,
           coalesce(sum(x.counted_quantity),0)::numeric AS counted_quantity,
           count(DISTINCT x.location_id) FILTER (
             WHERE coalesce(x.counted_quantity,0) > 0
               AND x.location_id IS NOT NULL
           )::integer AS scoped_locations_count
      FROM scoped_positions x
     GROUP BY x.product_id
  ),
  global_location_rollup AS (
    SELECT x.product_id,
           count(DISTINCT x.location_id) FILTER (
             WHERE coalesce(x.counted_quantity,0) > 0
               AND x.location_id IS NOT NULL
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
             ) FILTER (
               WHERE x.location_id IS NOT NULL
                 AND coalesce(x.counted_quantity,0) > 0
             ),
             '[]'::jsonb
           ) AS locations_json
      FROM counted_all x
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
           ea.expected_quantity,
           sr.counted_quantity AS counted_total,
           coalesce(gl.locations_json,'[]'::jsonb) AS counted_by_location,
           CASE WHEN ea.expected_quantity IS NULL THEN NULL
                ELSE sr.counted_quantity - ea.expected_quantity END AS variance,
           coalesce(gl.location_total,0)::integer AS locations_count,
           coalesce(gl.location_total,0)>1 AS is_duplicate,
           coalesce(sr.scoped_locations_count,0)::integer AS scoped_locations_count,
           CASE WHEN v_is_owner THEN c.base_unit_cost ELSE NULL END AS unit_cost,
           CASE WHEN v_is_owner AND c.base_unit_cost IS NOT NULL
                THEN sr.counted_quantity*c.base_unit_cost ELSE NULL END AS total_cost,
           n.note_text AS notes
      FROM scoped_rollup sr
      JOIN public.count_products p
        ON p.id = sr.product_id
       AND p.project_id = v_project_id
      LEFT JOIN expected_all ea ON ea.product_id = p.id
      LEFT JOIN global_location_rollup gl ON gl.product_id = p.id
      LEFT JOIN cost_rows c ON c.product_id = p.id
      LEFT JOIN entry_notes n ON n.product_id = p.id
  )
  SELECT rr.product_id,rr.barcode,rr.product_name,rr.image_url,rr.unit_name,
         rr.expected_quantity,rr.counted_total,rr.counted_by_location,rr.variance,
         rr.locations_count,rr.is_duplicate,rr.unit_cost,rr.total_cost,rr.notes
    FROM result_rows rr
   WHERE (
      v_search IS NULL
      OR coalesce(rr.barcode,'') ILIKE '%'||v_search||'%'
      OR coalesce(rr.product_name,'') ILIKE '%'||v_search||'%'
   )
     AND (
       lower(coalesce(p_status,'all')) = 'all'
       OR (lower(p_status)='counted' AND rr.scoped_locations_count>0)
       OR (lower(p_status)='uncounted' AND rr.expected_quantity IS NOT NULL AND rr.scoped_locations_count=0)
       OR (lower(p_status)='duplicate' AND rr.is_duplicate)
     )
   ORDER BY rr.product_name COLLATE "C",rr.product_id
   LIMIT v_limit OFFSET v_offset;
END;
$function$
;

REVOKE ALL ON FUNCTION public.count_operation_live_variance(uuid,uuid,uuid,text,text,integer,integer) FROM PUBLIC;

REVOKE EXECUTE ON FUNCTION public.count_operation_live_variance(uuid,uuid,uuid,text,text,integer,integer) FROM anon;

GRANT EXECUTE ON FUNCTION public.count_operation_live_variance(uuid,uuid,uuid,text,text,integer,integer) TO authenticated;

-- CountFlow operation site scope and per-member operation KPIs.
-- Additive, backward-compatible: existing tasks keep a NULL site_location_id.
ALTER TABLE public.count_sessions
  ADD COLUMN IF NOT EXISTS site_location_id uuid;

DO $migration$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_catalog.pg_constraint c
    WHERE c.conrelid = 'public.count_sessions'::regclass
      AND c.conname = 'count_sessions_site_project_fk'
  ) THEN
    ALTER TABLE public.count_sessions
      ADD CONSTRAINT count_sessions_site_project_fk
      FOREIGN KEY (site_location_id, project_id)
      REFERENCES public.count_locations(id, project_id)
      ON DELETE RESTRICT;
  END IF;
END;
$migration$;

CREATE INDEX IF NOT EXISTS count_sessions_site_project_fk_idx
  ON public.count_sessions(site_location_id, project_id)
  WHERE site_location_id IS NOT NULL;

COMMENT ON COLUMN public.count_sessions.site_location_id IS
  'Optional physical site selected for this operation; must be a direct site/store/warehouse child of its branch.';

-- Create an operation atomically with its optional site.
-- The existing v1 RPC remains intact for older clients and internal compatibility.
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

  RETURN v_task || jsonb_build_object(
    'site_location_id', p_site_location_id
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.count_create_task_for_client_v2(
  uuid,text,text,timestamptz,uuid[],uuid[],text,text,timestamptz,text,
  smallint,text,boolean,boolean,boolean,boolean,text,uuid
) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_create_task_for_client_v2(
  uuid,text,text,timestamptz,uuid[],uuid[],text,text,timestamptz,text,
  smallint,text,boolean,boolean,boolean,boolean,text,uuid
) TO authenticated;

-- A narrow SECURITY INVOKER aggregate for the manager's team KPI modal.
-- RLS remains effective for count_members, count_assignments and count_entries.
CREATE OR REPLACE FUNCTION public.count_operation_member_kpis(p_session_id uuid)
RETURNS TABLE (
  member_id uuid,
  display_name text,
  username text,
  member_role text,
  assignment_status text,
  count_events bigint,
  counted_products bigint,
  counted_locations bigint,
  last_counted_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $function$
DECLARE
  v_project_id uuid;
BEGIN
  SELECT s.project_id
  INTO v_project_id
  FROM public.count_sessions s
  WHERE s.id = p_session_id;

  IF v_project_id IS NULL
     OR NOT counting_private.is_supervisor(v_project_id) THEN
    RAISE EXCEPTION USING
      ERRCODE = '42501',
      MESSAGE = 'SESSION_NOT_FOUND_OR_FORBIDDEN';
  END IF;

  RETURN QUERY
  WITH assigned AS (
    SELECT
      a.member_id,
      CASE
        WHEN bool_or(a.status IN ('assigned', 'active')) THEN 'assigned'
        WHEN bool_or(a.status = 'paused') THEN 'paused'
        WHEN bool_or(a.status = 'done') THEN 'done'
        ELSE 'unknown'
      END::text AS assignment_status
    FROM public.count_assignments a
    WHERE a.session_id = p_session_id
      AND a.project_id = v_project_id
    GROUP BY a.member_id
  ),
  activity AS (
    SELECT
      e.member_id,
      count(*)::bigint AS count_events,
      count(DISTINCT e.product_id)::bigint AS counted_products,
      count(DISTINCT e.location_id) FILTER (
        WHERE e.location_id IS NOT NULL
      )::bigint AS counted_locations,
      max(e.counted_at) AS last_counted_at
    FROM public.count_entries e
    WHERE e.session_id = p_session_id
      AND e.project_id = v_project_id
    GROUP BY e.member_id
  ),
  scoped_members AS (
    SELECT a.member_id FROM assigned a
    UNION
    SELECT x.member_id FROM activity x
  )
  SELECT
    m.id,
    m.display_name,
    m.username,
    m.role,
    coalesce(a.assignment_status, 'غير مسند')::text,
    coalesce(x.count_events, 0)::bigint,
    coalesce(x.counted_products, 0)::bigint,
    coalesce(x.counted_locations, 0)::bigint,
    x.last_counted_at
  FROM scoped_members sm
  JOIN public.count_members m
    ON m.id = sm.member_id
   AND m.project_id = v_project_id
  LEFT JOIN assigned a ON a.member_id = m.id
  LEFT JOIN activity x ON x.member_id = m.id
  ORDER BY coalesce(x.counted_products, 0) DESC,
           coalesce(x.count_events, 0) DESC,
           m.display_name;
END;
$function$;

REVOKE ALL ON FUNCTION public.count_operation_member_kpis(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_operation_member_kpis(uuid) TO authenticated;

COMMENT ON FUNCTION public.count_operation_member_kpis(uuid) IS
  'Returns per-member unique-product, count-event and location totals for one operation. Requires supervisor/operation-management permission and remains subject to table RLS.';

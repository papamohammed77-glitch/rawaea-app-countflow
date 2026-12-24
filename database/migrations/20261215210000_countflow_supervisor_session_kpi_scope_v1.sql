BEGIN;

-- LVE-849: all Supervisor KPI dimensions must describe the selected operation,
-- and Counter productivity must never include the Supervisor membership itself.
CREATE OR REPLACE FUNCTION public.count_session_kpis(p_session_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO ''
AS $function$
DECLARE
  v_project uuid;
  v_result jsonb;
BEGIN
  SELECT project_id
  INTO v_project
  FROM public.count_sessions
  WHERE id=p_session_id;

  IF v_project IS NULL OR NOT (
    counting_private.is_platform_owner()
    OR counting_private.is_assigned_session_supervisor(p_session_id)
    OR (
      NOT counting_private.has_project_permission(v_project,'app.supervisor.access')
      AND (
        counting_private.is_supervisor(v_project)
        OR counting_private.is_auditor(v_project)
      )
    )
  ) THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND_OR_FORBIDDEN';
  END IF;

  WITH effective AS MATERIALIZED (
    SELECT *
    FROM counting_private.session_effective_counts(p_session_id)
  ),
  effective_metrics AS (
    SELECT
      count(*)::bigint AS counted_positions,
      count(DISTINCT product_id)::bigint AS counted_products,
      count(DISTINCT location_id) FILTER (WHERE location_id IS NOT NULL)::bigint AS counted_locations,
      coalesce(sum(counted_qty),0)::numeric AS quantity_total
    FROM effective
  ),
  unit_totals AS (
    SELECT unit,sum(counted_qty)::numeric AS total_qty
    FROM effective
    GROUP BY unit
  ),
  unit_metrics AS (
    SELECT coalesce(jsonb_object_agg(unit,total_qty),'{}'::jsonb) AS quantity_by_unit
    FROM unit_totals
  ),
  operation_products AS (
    SELECT product_id
    FROM public.count_expected_balances
    WHERE project_id=v_project
      AND session_id=p_session_id
      AND product_id IS NOT NULL
    UNION
    SELECT product_id
    FROM public.count_entries
    WHERE project_id=v_project
      AND session_id=p_session_id
      AND product_id IS NOT NULL
  )
  SELECT jsonb_build_object(
    'session_id',p_session_id,
    'total_products',(
      SELECT count(*)::bigint
      FROM operation_products op
      JOIN public.count_products p
        ON p.id=op.product_id
       AND p.project_id=v_project
       AND p.is_active
    ),
    'expected_positions',(
      SELECT count(*)::bigint
      FROM public.count_expected_balances
      WHERE project_id=v_project AND session_id=p_session_id
    ),
    'counted_positions',em.counted_positions,
    'counted_products',em.counted_products,
    'counted_locations',em.counted_locations,
    'count_events',(
      SELECT count(*)::bigint
      FROM public.count_entries
      WHERE project_id=v_project AND session_id=p_session_id
    ),
    'quantity_total',em.quantity_total,
    'quantity_by_unit',um.quantity_by_unit,
    'events_last_minute',(
      SELECT count(*)::bigint
      FROM public.count_entries
      WHERE project_id=v_project
        AND session_id=p_session_id
        AND counted_at>=now()-interval '1 minute'
    ),
    'events_today',(
      SELECT count(*)::bigint
      FROM public.count_entries
      WHERE project_id=v_project
        AND session_id=p_session_id
        AND counted_at>=date_trunc('day',now())
    ),
    'active_members',(
      SELECT count(DISTINCT a.member_id)::bigint
      FROM public.count_assignments a
      JOIN public.count_members m
        ON m.id=a.member_id AND m.project_id=a.project_id
      JOIN public.count_roles r
        ON r.id=m.role_id AND r.is_active AND r.scope='project'
      JOIN public.count_role_permissions rp
        ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
      WHERE a.project_id=v_project
        AND a.session_id=p_session_id
        AND a.status IN ('assigned','active','paused','done')
        AND m.status='active'
        AND r.role_key IS DISTINCT FROM 'supervisor'
    ),
    'members_with_activity',(
      SELECT count(DISTINCT e.member_id)::bigint
      FROM public.count_entries e
      JOIN public.count_members m
        ON m.id=e.member_id AND m.project_id=e.project_id
      JOIN public.count_roles r
        ON r.id=m.role_id AND r.is_active AND r.scope='project'
      JOIN public.count_role_permissions rp
        ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
      WHERE e.project_id=v_project
        AND e.session_id=p_session_id
        AND r.role_key IS DISTINCT FROM 'supervisor'
    ),
    'online_members',(
      SELECT count(DISTINCT p.member_id)::bigint
      FROM public.count_presence p
      JOIN public.count_assignments a
        ON a.project_id=p.project_id
       AND a.session_id=p.session_id
       AND a.member_id=p.member_id
      JOIN public.count_members m
        ON m.id=p.member_id AND m.project_id=p.project_id
      JOIN public.count_roles r
        ON r.id=m.role_id AND r.is_active AND r.scope='project'
      JOIN public.count_role_permissions rp
        ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
      WHERE p.project_id=v_project
        AND p.session_id=p_session_id
        AND p.presence_state='online'
        AND p.last_seen_at>=now()-interval '90 seconds'
        AND a.status IN ('assigned','active','done')
        AND m.status IN ('active','paused')
        AND r.role_key IS DISTINCT FROM 'supervisor'
    ),
    'last_entry_at',(
      SELECT max(counted_at)
      FROM public.count_entries
      WHERE project_id=v_project AND session_id=p_session_id
    )
  )
  INTO v_result
  FROM effective_metrics em
  CROSS JOIN unit_metrics um;

  RETURN v_result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_operation_member_kpis(p_session_id uuid)
RETURNS TABLE(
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
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
BEGIN
  SELECT s.project_id
  INTO v_project_id
  FROM public.count_sessions s
  WHERE s.id=p_session_id;

  IF v_project_id IS NULL OR NOT (
    counting_private.is_platform_owner()
    OR counting_private.is_assigned_session_supervisor(p_session_id)
    OR (
      NOT counting_private.has_project_permission(v_project_id,'app.supervisor.access')
      AND (
        counting_private.is_supervisor(v_project_id)
        OR counting_private.is_auditor(v_project_id)
      )
    )
  ) THEN
    RAISE EXCEPTION USING
      ERRCODE='42501',
      MESSAGE='SESSION_NOT_FOUND_OR_FORBIDDEN';
  END IF;

  RETURN QUERY
  WITH counter_members AS (
    SELECT m.id,m.display_name,m.username,m.role,m.project_id
    FROM public.count_members m
    JOIN public.count_roles r
      ON r.id=m.role_id AND r.is_active AND r.scope='project'
    JOIN public.count_role_permissions rp
      ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
    WHERE m.project_id=v_project_id
      AND r.role_key IS DISTINCT FROM 'supervisor'
  ),
  assigned AS (
    SELECT a.member_id,
      CASE
        WHEN bool_or(a.status IN ('assigned','active')) THEN 'assigned'
        WHEN bool_or(a.status='paused') THEN 'paused'
        WHEN bool_or(a.status='done') THEN 'done'
        ELSE 'unknown'
      END::text AS assignment_status
    FROM public.count_assignments a
    JOIN counter_members cm
      ON cm.id=a.member_id AND cm.project_id=a.project_id
    WHERE a.session_id=p_session_id
      AND a.project_id=v_project_id
    GROUP BY a.member_id
  ),
  activity AS (
    SELECT e.member_id,
      count(*)::bigint AS count_events,
      count(DISTINCT e.product_id)::bigint AS counted_products,
      count(DISTINCT e.location_id) FILTER (WHERE e.location_id IS NOT NULL)::bigint AS counted_locations,
      max(e.counted_at) AS last_counted_at
    FROM public.count_entries e
    JOIN counter_members cm
      ON cm.id=e.member_id AND cm.project_id=e.project_id
    WHERE e.session_id=p_session_id
      AND e.project_id=v_project_id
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
    coalesce(a.assignment_status,'غير مسند')::text,
    coalesce(x.count_events,0)::bigint,
    coalesce(x.counted_products,0)::bigint,
    coalesce(x.counted_locations,0)::bigint,
    x.last_counted_at
  FROM scoped_members sm
  JOIN counter_members m
    ON m.id=sm.member_id AND m.project_id=v_project_id
  LEFT JOIN assigned a ON a.member_id=m.id
  LEFT JOIN activity x ON x.member_id=m.id
  ORDER BY
    coalesce(x.counted_products,0) DESC,
    coalesce(x.count_events,0) DESC,
    m.display_name;
END;
$function$;

COMMIT;

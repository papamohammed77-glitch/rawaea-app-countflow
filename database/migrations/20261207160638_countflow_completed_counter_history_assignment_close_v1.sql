-- Applied on 2026-12-07 to rawaea-staging as migration 20261207160638.
-- LVE-837: session closure and assignment completion are atomic.
-- Completed history is available only to the authenticated active member with their own done assignment.
-- Live sessions still require the current device to be registered and active.
CREATE OR REPLACE FUNCTION public.count_transition_session(p_session_id uuid, p_target_status text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
BEGIN
  IF p_target_status NOT IN ('active','paused','completed') THEN
    RAISE EXCEPTION 'UNSUPPORTED_SESSION_TARGET_STATUS';
  END IF;

  SELECT * INTO v_session
  FROM public.count_sessions
  WHERE id=p_session_id
  FOR UPDATE;

  IF NOT FOUND OR NOT counting_private.has_project_permission(v_session.project_id,'operation.manage') THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND_OR_FORBIDDEN';
  END IF;

  IF v_session.status=p_target_status THEN
    IF p_target_status='completed' THEN
      UPDATE public.count_assignments
      SET status='done'
      WHERE session_id=p_session_id
        AND status IN ('assigned','active','paused');
    END IF;
    RETURN jsonb_build_object(
      'session_id',v_session.id,
      'status',v_session.status,
      'idempotent',true,
      'started_at',v_session.started_at,
      'closed_at',v_session.closed_at
    );
  END IF;

  UPDATE public.count_sessions
  SET status=p_target_status
  WHERE id=p_session_id
  RETURNING * INTO v_session;

  IF p_target_status='completed' THEN
    UPDATE public.count_assignments
    SET status='done'
    WHERE session_id=p_session_id
      AND status IN ('assigned','active','paused');
  END IF;

  RETURN jsonb_build_object(
    'session_id',v_session.id,
    'status',v_session.status,
    'started_at',v_session.started_at,
    'closed_at',v_session.closed_at
  );
END;
$function$
;
CREATE OR REPLACE FUNCTION public.count_get_counter_cart_page(p_session_id uuid, p_device_id text, p_after_location_order_key text DEFAULT NULL::text, p_after_counted_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_after_entry_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 40)
 RETURNS TABLE(id uuid, quantity numeric, unit text, scan_code text, counted_at timestamp with time zone, product_id uuid, location_id uuid, location_order_key text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_member_id uuid;
  v_session_status text;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF p_session_id IS NULL OR nullif(btrim(p_device_id),'') IS NULL THEN
    RAISE EXCEPTION 'INVALID_COUNTER_CART_SCOPE';
  END IF;
  IF (p_after_location_order_key IS NULL) <>
     (p_after_counted_at IS NULL AND p_after_entry_id IS NULL) THEN
    RAISE EXCEPTION 'INVALID_COUNTER_CART_CURSOR';
  END IF;
  IF (p_after_counted_at IS NULL) <> (p_after_entry_id IS NULL) THEN
    RAISE EXCEPTION 'INVALID_COUNTER_CART_CURSOR';
  END IF;

  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions AS s
  WHERE s.id=p_session_id;
  IF NOT FOUND OR v_session_status NOT IN ('active','paused','review','completed') THEN
    RAISE EXCEPTION 'COUNTER_CART_SESSION_NOT_AVAILABLE';
  END IF;

  SELECT m.id INTO v_member_id
  FROM public.count_members AS m
  WHERE m.project_id=v_project_id
    AND m.user_id=(SELECT auth.uid())
    AND m.status='active'
    AND counting_private.is_countflow_account_active(m.user_id)
    AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  ORDER BY m.created_at,m.id
  LIMIT 1;
  IF v_member_id IS NULL THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;

  IF v_session_status <> 'completed' AND NOT EXISTS (
    SELECT 1 FROM public.count_devices AS d
    WHERE d.project_id=v_project_id
      AND d.member_id=v_member_id
      AND d.device_id=p_device_id
      AND d.status='active'
  ) THEN RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED'; END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.count_assignments AS a
    WHERE a.session_id=p_session_id
      AND a.member_id=v_member_id
      AND ((v_session_status='completed' AND a.status='done') OR (v_session_status<>'completed' AND a.status IN ('assigned','active','done')))
  ) THEN RAISE EXCEPTION 'ASSIGNMENT_REQUIRED'; END IF;

  RETURN QUERY
  WITH RECURSIVE location_chain AS (
    SELECT l.id AS leaf_id,l.parent_id,ARRAY[l.id]::uuid[] AS visited,1 AS depth,
      lpad((coalesce(l.sort_order,0)::bigint+2147483648)::text,10,'0')
      || ':' || lower(coalesce(l.code,'')) || ':' || l.id::text AS path_segment
    FROM public.count_locations AS l
    WHERE l.project_id=v_project_id
      AND EXISTS (
        SELECT 1 FROM public.count_entries AS e
        WHERE e.session_id=p_session_id
          AND e.member_id=v_member_id
          AND e.location_id=l.id
          AND EXISTS (
            SELECT 1 FROM public.count_assignments AS a
            WHERE a.session_id=p_session_id
              AND a.member_id=v_member_id
              AND ((v_session_status='completed' AND a.status='done') OR (v_session_status<>'completed' AND a.status IN ('assigned','active','done')))
              AND (a.location_id IS NULL OR a.location_id=e.location_id)
              AND counting_private.session_location_in_scope(p_session_id,e.location_id)
          )
      )
    UNION ALL
    SELECT lc.leaf_id,parent.parent_id,lc.visited||parent.id,lc.depth+1,
      lpad((coalesce(parent.sort_order,0)::bigint+2147483648)::text,10,'0')
      || ':' || lower(coalesce(parent.code,'')) || ':' || parent.id::text
    FROM location_chain AS lc
    JOIN public.count_locations AS parent
      ON parent.id=lc.parent_id AND parent.project_id=v_project_id
    WHERE NOT parent.id=ANY(lc.visited)
      AND coalesce((SELECT coalesce(s.site_location_id,s.branch_location_id)
                    FROM public.count_sessions s WHERE s.id=p_session_id),lc.leaf_id) IS NOT NULL
      AND (
        coalesce((SELECT coalesce(s.site_location_id,s.branch_location_id)
                  FROM public.count_sessions s WHERE s.id=p_session_id),NULL::uuid) IS NULL
        OR lc.leaf_id <> coalesce((SELECT coalesce(s.site_location_id,s.branch_location_id)
                                   FROM public.count_sessions s WHERE s.id=p_session_id),NULL::uuid)
        OR lc.leaf_id IS NOT NULL
      )
  ),
  location_paths AS (
    SELECT leaf_id,string_agg(path_segment,'/' ORDER BY depth DESC) AS order_key
    FROM location_chain GROUP BY leaf_id
  ),
  scoped AS (
    SELECT e.id,e.quantity,e.unit,e.scan_code,e.counted_at,e.product_id,e.location_id,
      coalesce(lp.order_key,'~~~~~~~~') AS order_key
    FROM public.count_entries AS e
    LEFT JOIN location_paths AS lp ON lp.leaf_id=e.location_id
    WHERE e.session_id=p_session_id
      AND e.project_id=v_project_id
      AND e.member_id=v_member_id
      AND EXISTS (
        SELECT 1 FROM public.count_assignments AS a
        WHERE a.session_id=p_session_id
          AND a.member_id=v_member_id
          AND ((v_session_status='completed' AND a.status='done') OR (v_session_status<>'completed' AND a.status IN ('assigned','active','done')))
          AND (a.location_id IS NULL OR a.location_id=e.location_id)
          AND counting_private.session_location_in_scope(p_session_id,e.location_id)
      )
  )
  SELECT s.id,s.quantity,s.unit,s.scan_code,s.counted_at,s.product_id,s.location_id,s.order_key
  FROM scoped AS s
  WHERE p_after_location_order_key IS NULL
    OR s.order_key>p_after_location_order_key
    OR (s.order_key=p_after_location_order_key AND (s.counted_at,s.id)<(p_after_counted_at,p_after_entry_id))
  ORDER BY s.order_key ASC,s.counted_at DESC,s.id DESC
  LIMIT greatest(1,least(coalesce(p_limit,40),100));
END;
$function$
;
CREATE OR REPLACE FUNCTION public.count_get_counter_cart_totals(p_session_id uuid, p_device_id text)
 RETURNS TABLE(unit text, entry_count bigint, quantity_total numeric)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_member_id uuid;
  v_session_status text;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF p_session_id IS NULL OR nullif(btrim(p_device_id),'') IS NULL THEN
    RAISE EXCEPTION 'INVALID_COUNTER_CART_SCOPE';
  END IF;
  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions AS s WHERE s.id=p_session_id;
  IF NOT FOUND OR v_session_status NOT IN ('active','paused','review','completed') THEN
    RAISE EXCEPTION 'COUNTER_CART_SESSION_NOT_AVAILABLE';
  END IF;
  SELECT m.id INTO v_member_id
  FROM public.count_members AS m
  WHERE m.project_id=v_project_id AND m.user_id=(SELECT auth.uid())
    AND m.status='active'
    AND counting_private.is_countflow_account_active(m.user_id)
    AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  ORDER BY m.created_at,m.id LIMIT 1;
  IF v_member_id IS NULL THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;
  IF v_session_status <> 'completed' AND NOT EXISTS (
    SELECT 1 FROM public.count_devices d
    WHERE d.project_id=v_project_id AND d.member_id=v_member_id
      AND d.device_id=p_device_id AND d.status='active'
  ) THEN RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.count_assignments a
    WHERE a.session_id=p_session_id AND a.member_id=v_member_id
      AND ((v_session_status='completed' AND a.status='done') OR (v_session_status<>'completed' AND a.status IN ('assigned','active','done')))
  ) THEN RAISE EXCEPTION 'ASSIGNMENT_REQUIRED'; END IF;
  RETURN QUERY
  SELECT p.base_unit,count(*)::bigint,coalesce(sum(e.base_quantity),0)::numeric
  FROM public.count_entries AS e
  JOIN public.count_products AS p ON p.id=e.product_id AND p.project_id=e.project_id
  WHERE e.session_id=p_session_id
    AND e.project_id=v_project_id
    AND e.member_id=v_member_id
    AND EXISTS (
      SELECT 1 FROM public.count_assignments AS a
      WHERE a.session_id=p_session_id
        AND a.member_id=v_member_id
        AND ((v_session_status='completed' AND a.status='done') OR (v_session_status<>'completed' AND a.status IN ('assigned','active','done')))
        AND (a.location_id IS NULL OR a.location_id=e.location_id)
        AND counting_private.session_location_in_scope(p_session_id,e.location_id)
    )
  GROUP BY p.base_unit
  ORDER BY p.base_unit;
END;
$function$
;

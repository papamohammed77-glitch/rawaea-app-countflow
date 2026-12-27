-- Make authenticated counter RPC calls compatible with private account/scope helpers.
-- Arbitrary-user status and arbitrary-session scope helpers remain ungranted.
-- SECURITY INVOKER is preserved for live count writes, heartbeat, and result reads.

CREATE OR REPLACE FUNCTION public.count_get_assignment_scope(p_session_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project uuid;
  v_member uuid;
  v_all boolean;
  v_ids jsonb;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT s.project_id INTO v_project
  FROM public.count_sessions AS s
  WHERE s.id=p_session_id;
  IF v_project IS NULL THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;

  SELECT m.id INTO v_member
  FROM public.count_members AS m
  WHERE m.project_id=v_project
    AND m.user_id=(SELECT auth.uid())
    AND m.status='active'
    AND counting_private.is_my_countflow_account_active()
    AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  ORDER BY m.created_at,m.id
  LIMIT 1;
  IF v_member IS NULL THEN
    RAISE EXCEPTION 'COUNTER_NOT_ACTIVE';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.count_assignments AS a
    WHERE a.session_id=p_session_id
      AND a.member_id=v_member
      AND a.status IN ('assigned','active')
  ) THEN
    RAISE EXCEPTION 'ASSIGNMENT_REQUIRED';
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.count_assignments AS a
    JOIN public.count_sessions AS s ON s.id=a.session_id
    WHERE a.session_id=p_session_id
      AND a.member_id=v_member
      AND a.location_id IS NULL
      AND a.status IN ('assigned','active')
      AND coalesce(s.site_location_id,s.branch_location_id) IS NOT NULL
  ) INTO v_all;

  SELECT coalesce(jsonb_agg(a.location_id ORDER BY a.location_id),'[]'::jsonb)
  INTO v_ids
  FROM public.count_assignments AS a
  WHERE a.session_id=p_session_id
    AND a.member_id=v_member
    AND a.location_id IS NOT NULL
    AND a.status IN ('assigned','active')
    AND counting_private.session_location_in_scope(p_session_id,a.location_id);

  RETURN jsonb_build_object(
    'has_assignments',true,
    'all_locations',v_all,
    'location_ids',v_ids
  );
END;
$function$


CREATE OR REPLACE FUNCTION public.count_record_entry(p_session_id uuid, p_product_id uuid, p_location_id uuid, p_quantity numeric, p_unit text, p_client_event_id uuid, p_scan_code text DEFAULT NULL::text, p_device_id text DEFAULT NULL::text, p_note text DEFAULT NULL::text)
 RETURNS count_entries
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_member public.count_members;
  v_product public.count_products;
  v_entry public.count_entries;
  v_unit text := coalesce(nullif(trim(p_unit),''),'وحدة');
BEGIN
  SELECT * INTO v_session
  FROM public.count_sessions
  WHERE id=p_session_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;

  SELECT * INTO v_member
  FROM public.count_members
  WHERE project_id=v_session.project_id
    AND user_id=(SELECT auth.uid())
    AND status='active'
    AND counting_private.is_my_countflow_account_active()
    AND counting_private.has_project_permission(project_id,'count.entry.create')
  ORDER BY created_at,id
  LIMIT 1;
  IF NOT FOUND THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;
  IF p_client_event_id IS NULL THEN RAISE EXCEPTION 'CLIENT_EVENT_ID_REQUIRED'; END IF;

  SELECT * INTO v_entry
  FROM public.count_entries
  WHERE session_id=p_session_id
    AND client_event_id=p_client_event_id;
  IF FOUND THEN
    IF v_entry.member_id IS DISTINCT FROM v_member.id
      OR v_entry.product_id IS DISTINCT FROM p_product_id
      OR v_entry.location_id IS DISTINCT FROM p_location_id
      OR v_entry.quantity IS DISTINCT FROM p_quantity
      OR v_entry.unit IS DISTINCT FROM v_unit
      OR v_entry.scan_code IS DISTINCT FROM p_scan_code
      OR v_entry.device_id IS DISTINCT FROM p_device_id
      OR v_entry.note IS DISTINCT FROM p_note THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;

    IF nullif(btrim(p_device_id),'') IS NULL OR NOT EXISTS (
      SELECT 1 FROM public.count_devices d
      WHERE d.project_id=v_session.project_id
        AND d.member_id=v_member.id
        AND d.device_id=p_device_id
        AND d.status='active'
    ) THEN RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED'; END IF;

    IF NOT counting_private.member_can_read_location_assignment(
      p_session_id,v_member.id,v_entry.location_id
    ) THEN RAISE EXCEPTION 'ASSIGNMENT_REQUIRED_FOR_IDEMPOTENT_REPLAY'; END IF;
    RETURN v_entry;
  END IF;

  IF v_session.status<>'active' THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE'; END IF;
  IF p_quantity IS NULL OR p_quantity<0 OR p_quantity>999999999 THEN RAISE EXCEPTION 'INVALID_QUANTITY'; END IF;
  IF p_location_id IS NULL THEN RAISE EXCEPTION 'LOCATION_REQUIRED'; END IF;

  IF nullif(btrim(p_device_id),'') IS NULL OR NOT EXISTS (
    SELECT 1 FROM public.count_devices d
    WHERE d.project_id=v_session.project_id
      AND d.member_id=v_member.id
      AND d.device_id=p_device_id
      AND d.status='active'
  ) THEN RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED'; END IF;

  SELECT * INTO v_product
  FROM public.count_products
  WHERE id=p_product_id
    AND project_id=v_session.project_id
    AND is_active;
  IF NOT FOUND THEN RAISE EXCEPTION 'PRODUCT_NOT_ACTIVE_IN_PROJECT'; END IF;

  IF NOT (
    v_product.base_unit=v_unit
    OR EXISTS (
      SELECT 1
      FROM jsonb_array_elements(
        CASE WHEN jsonb_typeof(v_product.units)='array'
          THEN v_product.units ELSE '[]'::jsonb END
      ) AS u(value)
      WHERE coalesce(u.value->>'name',u.value#>>'{}')=v_unit
    )
  ) THEN RAISE EXCEPTION 'UNIT_NOT_ALLOWED_FOR_PRODUCT'; END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.count_locations
    WHERE id=p_location_id
      AND project_id=v_session.project_id
  ) THEN RAISE EXCEPTION 'LOCATION_NOT_IN_PROJECT'; END IF;

  IF NOT counting_private.member_has_location_assignment(
    p_session_id,v_member.id,p_location_id
  ) THEN RAISE EXCEPTION 'LOCATION_NOT_ASSIGNED'; END IF;

  INSERT INTO public.count_entries(
    session_id,project_id,product_id,location_id,member_id,client_event_id,
    quantity,unit,scan_code,device_id,note
  )
  VALUES(
    p_session_id,v_session.project_id,p_product_id,p_location_id,v_member.id,p_client_event_id,
    p_quantity,v_unit,p_scan_code,p_device_id,p_note
  )
  ON CONFLICT(session_id,client_event_id) DO NOTHING
  RETURNING * INTO v_entry;

  IF v_entry.id IS NULL THEN
    SELECT * INTO v_entry
    FROM public.count_entries
    WHERE session_id=p_session_id
      AND client_event_id=p_client_event_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'IDEMPOTENCY_CONFLICT_NOT_VISIBLE'; END IF;

    IF v_entry.member_id IS DISTINCT FROM v_member.id
      OR v_entry.product_id IS DISTINCT FROM p_product_id
      OR v_entry.location_id IS DISTINCT FROM p_location_id
      OR v_entry.quantity IS DISTINCT FROM p_quantity
      OR v_entry.unit IS DISTINCT FROM v_unit
      OR v_entry.scan_code IS DISTINCT FROM p_scan_code
      OR v_entry.device_id IS DISTINCT FROM p_device_id
      OR v_entry.note IS DISTINCT FROM p_note THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
  END IF;
  RETURN v_entry;
END;
$function$


CREATE OR REPLACE FUNCTION public.count_touch_presence(p_session_id uuid, p_device_id text, p_device_label text DEFAULT NULL::text, p_platform text DEFAULT NULL::text, p_app_version text DEFAULT NULL::text, p_state text DEFAULT 'online'::text, p_location_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_member public.count_members;
  v_device_status text;
BEGIN
  IF nullif(btrim(p_device_id),'') IS NULL OR p_state NOT IN ('online','idle','offline') THEN
    RAISE EXCEPTION 'INVALID_PRESENCE_PAYLOAD';
  END IF;

  SELECT * INTO v_session
  FROM public.count_sessions
  WHERE id=p_session_id;
  IF NOT FOUND OR v_session.status NOT IN ('active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ACTIVE';
  END IF;

  SELECT m.* INTO v_member
  FROM public.count_members m
  WHERE m.project_id=v_session.project_id
    AND m.user_id=(SELECT auth.uid())
    AND m.status='active'
    AND (
      counting_private.has_project_permission(m.project_id,'count.entry.create')
      OR counting_private.has_project_permission(m.project_id,'control.read')
      OR counting_private.has_project_permission(m.project_id,'count.entry.read')
    )
  ORDER BY m.created_at,m.id
  LIMIT 1;
  IF NOT FOUND THEN RAISE EXCEPTION 'MEMBER_NOT_ACTIVE'; END IF;

  IF counting_private.has_project_permission(v_session.project_id,'count.entry.create') THEN
    IF NOT counting_private.is_my_countflow_account_active()
       OR counting_private.is_platform_owner_actor(v_member.user_id) THEN
      RAISE EXCEPTION 'COUNTER_ACCOUNT_NOT_ACTIVE';
    END IF;

    IF NOT EXISTS (
      SELECT 1 FROM public.count_assignments a
      WHERE a.session_id=p_session_id
        AND a.member_id=v_member.id
        AND a.status IN ('assigned','active')
    ) THEN RAISE EXCEPTION 'ASSIGNMENT_REQUIRED'; END IF;

    IF p_location_id IS NOT NULL
       AND NOT counting_private.member_has_location_assignment(
         p_session_id,v_member.id,p_location_id
       ) THEN RAISE EXCEPTION 'LOCATION_NOT_ASSIGNED'; END IF;
  END IF;

  IF p_location_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.count_locations
    WHERE id=p_location_id
      AND project_id=v_session.project_id
  ) THEN RAISE EXCEPTION 'INVALID_PRESENCE_LOCATION'; END IF;

  v_device_status:=counting_private.register_count_device(
    v_session.project_id,v_member.id,p_device_id,p_device_label,p_platform,p_app_version
  );
  IF v_device_status='pending' THEN
    RETURN jsonb_build_object('ok',false,'device_status','pending','message','DEVICE_PENDING_APPROVAL');
  END IF;
  IF v_device_status='revoked' THEN
    RETURN jsonb_build_object('ok',false,'device_status','revoked','message','DEVICE_REVOKED_OR_OWNED_BY_ANOTHER_MEMBER');
  END IF;

  INSERT INTO public.count_presence(
    project_id,session_id,member_id,device_id,presence_state,current_location_id,started_at,last_seen_at
  )
  VALUES(v_session.project_id,p_session_id,v_member.id,p_device_id,p_state,p_location_id,now(),now())
  ON CONFLICT(session_id,member_id,device_id)
  DO UPDATE SET
    presence_state=EXCLUDED.presence_state,
    current_location_id=EXCLUDED.current_location_id,
    last_seen_at=now();

  RETURN jsonb_build_object(
    'ok',true,'member_id',v_member.id,'session_id',p_session_id,
    'session_status',v_session.status,'lifecycle_version',v_session.sync_barrier_version,
    'queue_barrier_action',v_session.queue_barrier_action,'last_seen_at',now()
  );
END;
$function$


CREATE OR REPLACE FUNCTION public.count_get_counter_cart_page(p_session_id uuid, p_device_id text, p_after_location_order_key text DEFAULT NULL::text, p_after_counted_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_after_entry_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 40)
 RETURNS TABLE(id uuid, quantity numeric, unit text, scan_code text, counted_at timestamp with time zone, product_id uuid, location_id uuid, location_order_key text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
DECLARE v_project_id uuid;v_member_id uuid;v_session_status text;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF p_session_id IS NULL OR nullif(btrim(p_device_id),'') IS NULL THEN RAISE EXCEPTION 'INVALID_COUNTER_CART_SCOPE'; END IF;

  IF (p_after_location_order_key IS NULL) <>
     (p_after_counted_at IS NULL AND p_after_entry_id IS NULL) THEN
    RAISE EXCEPTION 'INVALID_COUNTER_CART_CURSOR';
  END IF;
  IF (p_after_counted_at IS NULL) <> (p_after_entry_id IS NULL) THEN
    RAISE EXCEPTION 'INVALID_COUNTER_CART_CURSOR';
  END IF;

  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions s WHERE s.id=p_session_id;
  IF NOT FOUND OR v_session_status NOT IN ('active','paused','review','completed') THEN
    RAISE EXCEPTION 'COUNTER_CART_SESSION_NOT_AVAILABLE';
  END IF;

  SELECT m.id INTO v_member_id
  FROM public.count_members m
  WHERE m.project_id=v_project_id
    AND m.user_id=(SELECT auth.uid())
    AND m.status='active'
    AND counting_private.is_my_countflow_account_active()
    AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  ORDER BY m.created_at,m.id LIMIT 1;
  IF v_member_id IS NULL THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;

  IF v_session_status<>'completed' AND NOT EXISTS(
    SELECT 1 FROM public.count_devices d
    WHERE d.project_id=v_project_id AND d.member_id=v_member_id
      AND d.device_id=p_device_id AND d.status='active'
  ) THEN RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED'; END IF;

  IF NOT EXISTS(
    SELECT 1 FROM public.count_assignments a
    WHERE a.session_id=p_session_id AND a.member_id=v_member_id
      AND ((v_session_status='completed' AND a.status='done')
        OR (v_session_status<>'completed' AND a.status IN ('assigned','active','done')))
  ) THEN RAISE EXCEPTION 'ASSIGNMENT_REQUIRED'; END IF;

  RETURN QUERY
  WITH RECURSIVE location_chain AS (
    SELECT l.id AS leaf_id,l.parent_id,ARRAY[l.id]::uuid[] AS visited,1 AS depth,
      lpad((coalesce(l.sort_order,0)::bigint+2147483648)::text,10,'0')
      || ':' || lower(coalesce(l.code,'')) || ':' || l.id::text AS path_segment
    FROM public.count_locations l
    WHERE l.project_id=v_project_id
      AND EXISTS(
        SELECT 1 FROM public.count_entries e
        WHERE e.session_id=p_session_id AND e.member_id=v_member_id AND e.location_id=l.id
          AND counting_private.member_can_read_location_assignment(p_session_id,v_member_id,e.location_id)
      )
    UNION ALL
    SELECT lc.leaf_id,parent.parent_id,lc.visited||parent.id,lc.depth+1,
      lpad((coalesce(parent.sort_order,0)::bigint+2147483648)::text,10,'0')
      || ':' || lower(coalesce(parent.code,'')) || ':' || parent.id::text
    FROM location_chain lc
    JOIN public.count_locations parent ON parent.id=lc.parent_id AND parent.project_id=v_project_id
    WHERE NOT parent.id=ANY(lc.visited)
  ),
  location_paths AS(
    SELECT leaf_id,string_agg(path_segment,'/' ORDER BY depth DESC) AS order_key
    FROM location_chain GROUP BY leaf_id
  ),
  scoped AS(
    SELECT e.id,e.quantity,e.unit,e.scan_code,e.counted_at,e.product_id,e.location_id,
      coalesce(lp.order_key,'~~~~~~~~') AS order_key
    FROM public.count_entries e
    LEFT JOIN location_paths lp ON lp.leaf_id=e.location_id
    WHERE e.session_id=p_session_id AND e.project_id=v_project_id AND e.member_id=v_member_id
      AND counting_private.member_can_read_location_assignment(p_session_id,v_member_id,e.location_id)
  )
  SELECT s.id,s.quantity,s.unit,s.scan_code,s.counted_at,s.product_id,s.location_id,s.order_key
  FROM scoped s
  WHERE p_after_location_order_key IS NULL
    OR s.order_key>p_after_location_order_key
    OR (s.order_key=p_after_location_order_key AND (s.counted_at,s.id)<(p_after_counted_at,p_after_entry_id))
  ORDER BY s.order_key ASC,s.counted_at DESC,s.id DESC
  LIMIT greatest(1,least(coalesce(p_limit,40),100));
END;
$function$


CREATE OR REPLACE FUNCTION public.count_get_counter_cart_totals(p_session_id uuid, p_device_id text)
 RETURNS TABLE(unit text, entry_count bigint, quantity_total numeric)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
DECLARE v_project_id uuid;v_member_id uuid;v_session_status text;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF p_session_id IS NULL OR nullif(btrim(p_device_id),'') IS NULL THEN RAISE EXCEPTION 'INVALID_COUNTER_CART_SCOPE'; END IF;

  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions s WHERE s.id=p_session_id;
  IF NOT FOUND OR v_session_status NOT IN ('active','paused','review','completed') THEN
    RAISE EXCEPTION 'COUNTER_CART_SESSION_NOT_AVAILABLE';
  END IF;

  SELECT m.id INTO v_member_id
  FROM public.count_members m
  WHERE m.project_id=v_project_id
    AND m.user_id=(SELECT auth.uid())
    AND m.status='active'
    AND counting_private.is_my_countflow_account_active()
    AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  ORDER BY m.created_at,m.id LIMIT 1;
  IF v_member_id IS NULL THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;

  IF v_session_status<>'completed' AND NOT EXISTS(
    SELECT 1 FROM public.count_devices d
    WHERE d.project_id=v_project_id AND d.member_id=v_member_id
      AND d.device_id=p_device_id AND d.status='active'
  ) THEN RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED'; END IF;

  IF NOT EXISTS(
    SELECT 1 FROM public.count_assignments a
    WHERE a.session_id=p_session_id AND a.project_id=v_project_id AND a.member_id=v_member_id
      AND ((v_session_status='completed' AND a.status='done')
        OR (v_session_status<>'completed' AND a.status IN ('assigned','active','done')))
  ) THEN RAISE EXCEPTION 'ASSIGNMENT_REQUIRED'; END IF;

  RETURN QUERY
  SELECT p.base_unit,count(*)::bigint,coalesce(sum(e.base_quantity),0)::numeric
  FROM public.count_entries e
  JOIN public.count_products p ON p.id=e.product_id AND p.project_id=e.project_id
  WHERE e.session_id=p_session_id AND e.project_id=v_project_id AND e.member_id=v_member_id
    AND counting_private.member_can_read_location_assignment(p_session_id,v_member_id,e.location_id)
  GROUP BY p.base_unit ORDER BY p.base_unit;
END;
$function$


REVOKE ALL ON FUNCTION public.count_get_assignment_scope(uuid) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.count_get_assignment_scope(uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.count_record_entry(uuid,uuid,uuid,numeric,text,uuid,text,text,text)
  FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.count_record_entry(uuid,uuid,uuid,numeric,text,uuid,text,text,text)
  TO authenticated;
REVOKE ALL ON FUNCTION public.count_touch_presence(uuid,text,text,text,text,text,uuid)
  FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.count_touch_presence(uuid,text,text,text,text,text,uuid)
  TO authenticated;
REVOKE ALL ON FUNCTION public.count_get_counter_cart_page(uuid,text,text,timestamptz,uuid,integer)
  FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.count_get_counter_cart_page(uuid,text,text,timestamptz,uuid,integer)
  TO authenticated;
REVOKE ALL ON FUNCTION public.count_get_counter_cart_totals(uuid,text)
  FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.count_get_counter_cart_totals(uuid,text)
  TO authenticated;

COMMENT ON FUNCTION public.count_get_assignment_scope(uuid)
  IS 'Returns only the authenticated counter own active assignment roots; private helper calls remain unexposed.';
COMMENT ON FUNCTION public.count_get_counter_cart_page(uuid,text,text,timestamptz,uuid,integer)
  IS 'Counter history pages are scoped to assigned location subtrees; completed sessions remain read-only and available after device revocation.';
COMMENT ON FUNCTION public.count_get_counter_cart_totals(uuid,text)
  IS 'Counter unit totals are scoped to assigned location subtrees and include completed read-only sessions.';

-- G16-A-FIX-4 D1: device identity is attribution/telemetry, never a counter authorization gate.

-- Authorization continues to require active account and membership, app permission, active session, and assignment/location scope.

-- Non-empty device_id remains required for attribution and count_presence/per-counter analytics.

-- This migration changes functions only; no table/column/index/constraint, historical data or Storage is altered.

CREATE OR REPLACE FUNCTION counting_private.can_insert_count_entry(p_project_id uuid, p_session_id uuid, p_product_id uuid, p_location_id uuid, p_member_id uuid, p_client_event_id uuid, p_quantity numeric, p_unit text, p_device_id text, p_counted_at timestamp with time zone, p_revision integer, p_count_round smallint, p_entry_kind text, p_correction_action text, p_correction_target_quantity numeric, p_supersedes_id uuid, p_recount_task_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND p_entry_kind='count'
    AND p_correction_action IS NULL
    AND p_correction_target_quantity IS NULL
    AND p_quantity IS NOT NULL AND p_quantity>=0 AND p_quantity<=999999999
    AND p_client_event_id IS NOT NULL AND nullif(btrim(p_device_id),'') IS NOT NULL
    AND p_counted_at >= now()-interval '5 minutes'
    AND p_counted_at <= now()+interval '1 minute'
    AND p_revision=1 AND p_count_round=1
    AND p_supersedes_id IS NULL AND p_recount_task_id IS NULL
    AND counting_private.has_project_permission(p_project_id,'count.entry.create')
    AND EXISTS (SELECT 1 FROM public.count_sessions s
      WHERE s.id=p_session_id AND s.project_id=p_project_id AND s.status='active')
    AND EXISTS (SELECT 1 FROM public.count_members m
      WHERE m.id=p_member_id AND m.project_id=p_project_id
        AND m.user_id=(SELECT auth.uid()) AND m.status='active'
        AND counting_private.is_my_countflow_account_active())
    AND true
    AND (
      (p_location_id IS NOT NULL
        AND EXISTS (SELECT 1 FROM public.count_locations l
          WHERE l.id=p_location_id AND l.project_id=p_project_id)
        AND counting_private.member_has_location_assignment(p_session_id,p_member_id,p_location_id))
      OR
      (p_location_id IS NULL
        AND EXISTS (SELECT 1 FROM public.count_assignments a
          WHERE a.project_id=p_project_id AND a.session_id=p_session_id
            AND a.member_id=p_member_id AND a.status IN ('assigned','active')))
    )
    AND (
      p_product_id IS NULL
      OR EXISTS (SELECT 1 FROM public.count_products p
        WHERE p.id=p_product_id AND p.project_id=p_project_id AND p.is_active
          AND (
            p.base_unit=p_unit
            OR EXISTS (SELECT 1 FROM jsonb_array_elements(
              CASE WHEN jsonb_typeof(p.units)='array' THEN p.units ELSE '[]'::jsonb END
            ) AS u(value)
            WHERE coalesce(u.value->>'name',u.value#>>'{}')=p_unit)
          ))
    );
$function$;

CREATE OR REPLACE FUNCTION counting_private.count_get_counter_expected_balance_impl(p_session_id uuid, p_product_id uuid, p_location_id uuid, p_device_id text)
 RETURNS TABLE(expected_quantity numeric, unit text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_show_expected boolean;
  v_member_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF p_session_id IS NULL OR p_product_id IS NULL OR p_location_id IS NULL
     OR nullif(btrim(p_device_id), '') IS NULL THEN
    RAISE EXCEPTION 'INVALID_EXPECTED_BALANCE_SCOPE';
  END IF;

  SELECT s.project_id, s.status, s.show_expected_quantity
    INTO v_project_id, v_session_status, v_show_expected
  FROM public.count_sessions AS s
  WHERE s.id = p_session_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status <> 'active' THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE'; END IF;
  IF coalesce(v_show_expected, false) IS NOT TRUE THEN RETURN; END IF;

  SELECT m.id INTO v_member_id
  FROM public.count_members AS m
  WHERE m.project_id = v_project_id
    AND m.user_id = (SELECT auth.uid())
    AND m.status = 'active'
    AND counting_private.has_project_permission(m.project_id, 'count.entry.create')
  ORDER BY m.created_at, m.id
  LIMIT 1;
  IF v_member_id IS NULL THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.count_products AS p
    WHERE p.id = p_product_id
      AND p.project_id = v_project_id
      AND p.is_active IS TRUE
  ) THEN RAISE EXCEPTION 'PRODUCT_NOT_ACTIVE_IN_PROJECT'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.count_locations AS l
    WHERE l.id = p_location_id
      AND l.project_id = v_project_id
  ) THEN RAISE EXCEPTION 'LOCATION_NOT_IN_PROJECT'; END IF;
  IF NOT counting_private.member_has_location_assignment(
    p_session_id, v_member_id, p_location_id
  ) THEN RAISE EXCEPTION 'LOCATION_NOT_ASSIGNED'; END IF;

  RETURN QUERY
  SELECT b.expected_quantity, b.unit
  FROM public.count_expected_balances AS b
  WHERE b.session_id = p_session_id
    AND b.project_id = v_project_id
    AND b.product_id = p_product_id
    AND b.location_id = p_location_id
  LIMIT 1;
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.guard_unknown_count_entry_scope()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_branch public.count_locations;
  v_shelf public.count_locations;
  v_branch_in_assignment boolean := false;
BEGIN
  IF NEW.entry_kind <> 'count' THEN RETURN NEW; END IF;

  SELECT * INTO v_session FROM public.count_sessions s
  WHERE s.id=NEW.session_id AND s.project_id=NEW.project_id AND s.status='active';
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE_OR_PROJECT_MISMATCH'; END IF;

  IF NOT EXISTS (SELECT 1 FROM public.count_members m
    WHERE m.id=NEW.member_id AND m.project_id=NEW.project_id
      AND m.user_id=(SELECT auth.uid()) AND m.status='active'
      AND counting_private.is_my_countflow_account_active()
      AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  ) THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;

  -- Product-unknown rows carry raw_barcode. Branch/shelf context-only markers
  -- may omit product_id/raw_barcode only when quantity is exactly zero and
  -- at least one raw context barcode is present.
  IF NEW.product_id IS NULL
     AND nullif(btrim(NEW.raw_barcode),'') IS NULL
     AND NOT (
       coalesce(NEW.quantity,0)=0
       AND (
         nullif(btrim(NEW.raw_branch_barcode),'') IS NOT NULL
         OR nullif(btrim(NEW.raw_shelf_barcode),'') IS NOT NULL
       )
     ) THEN
    RAISE EXCEPTION 'UNKNOWN_PRODUCT_RAW_BARCODE_REQUIRED';
  END IF;

  IF NEW.branch_location_id IS NOT NULL THEN
    SELECT * INTO v_branch FROM public.count_locations b
    WHERE b.id=NEW.branch_location_id AND b.project_id=NEW.project_id
      AND b.location_type IN ('site','branch','store','warehouse','market','hypermarket');
    IF NOT FOUND THEN RAISE EXCEPTION 'BRANCH_NOT_FOUND_OR_INVALID_TYPE'; END IF;
    IF NEW.location_id IS NULL THEN
      IF NOT counting_private.session_location_in_scope(NEW.session_id,NEW.branch_location_id) THEN
        RAISE EXCEPTION 'BRANCH_OUTSIDE_SESSION_SCOPE';
      END IF;
      SELECT EXISTS (
        SELECT 1 FROM public.count_assignments a
        WHERE a.project_id=NEW.project_id AND a.session_id=NEW.session_id
          AND a.member_id=NEW.member_id AND a.status IN ('assigned','active')
          AND (a.location_id IS NULL OR counting_private.is_location_descendant_or_self(
            NEW.branch_location_id,a.location_id,NEW.project_id
          ))
      ) INTO v_branch_in_assignment;
      IF NOT v_branch_in_assignment THEN RAISE EXCEPTION 'BRANCH_NOT_IN_COUNTER_ASSIGNMENT_SUBTREE'; END IF;
    END IF;
  ELSIF NEW.location_id IS NULL AND nullif(btrim(NEW.raw_branch_barcode),'') IS NULL THEN
    RAISE EXCEPTION 'BRANCH_OR_BRANCH_BARCODE_REQUIRED';
  END IF;

  IF NEW.location_id IS NOT NULL THEN
    SELECT * INTO v_shelf FROM public.count_locations l
    WHERE l.id=NEW.location_id AND l.project_id=NEW.project_id
      AND l.location_type IN ('shelf','bin','rack')
      AND NOT EXISTS (SELECT 1 FROM public.count_locations child
        WHERE child.project_id=l.project_id AND child.parent_id=l.id);
    IF NOT FOUND THEN RAISE EXCEPTION 'SHELF_NOT_FOUND_OR_NOT_LEAF'; END IF;
    IF NOT counting_private.member_has_location_assignment(NEW.session_id,NEW.member_id,NEW.location_id) THEN
      RAISE EXCEPTION 'SHELF_NOT_ASSIGNED'; END IF;
    IF NEW.branch_location_id IS NOT NULL
      AND NOT counting_private.is_location_descendant_or_self(NEW.location_id,NEW.branch_location_id,NEW.project_id) THEN
      RAISE EXCEPTION 'SHELF_OUTSIDE_BRANCH'; END IF;
  ELSE
    IF nullif(btrim(NEW.raw_shelf_barcode),'') IS NULL THEN
      IF NOT (
        coalesce(NEW.quantity,0)=0
        AND NEW.branch_location_id IS NULL
        AND nullif(btrim(NEW.raw_branch_barcode),'') IS NOT NULL
      ) THEN
        RAISE EXCEPTION 'SHELF_OR_SHELF_BARCODE_REQUIRED';
      END IF;
    END IF;
    IF NEW.branch_location_id IS NULL AND nullif(btrim(NEW.raw_branch_barcode),'') IS NULL THEN
      RAISE EXCEPTION 'UNKNOWN_SHELF_BRANCH_CONTEXT_REQUIRED';
    END IF;
  END IF;

  IF NEW.product_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.count_products p
    WHERE p.id=NEW.product_id AND p.project_id=NEW.project_id AND p.is_active
  ) THEN RAISE EXCEPTION 'PRODUCT_NOT_ACTIVE_IN_PROJECT'; END IF;

  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.record_recount_entry(p_task_id uuid, p_quantity numeric, p_unit text, p_client_event_id uuid, p_scan_code text DEFAULT NULL::text, p_device_id text DEFAULT NULL::text, p_note text DEFAULT NULL::text)
 RETURNS count_entries
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
 v_task public.count_recount_tasks;
 v_session public.count_sessions;
 v_member public.count_members;
 v_entry public.count_entries;
 v_previous public.count_entries;
 v_product public.count_products;
 v_next_round smallint;
 v_unit text := coalesce(nullif(trim(p_unit),''),'وحدة');
BEGIN
 IF p_quantity IS NULL OR p_quantity<0 OR p_quantity>999999999 OR p_client_event_id IS NULL THEN
  RAISE EXCEPTION 'INVALID_RECOUNT_PAYLOAD';
 END IF;
 SELECT * INTO v_task FROM public.count_recount_tasks WHERE id=p_task_id FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'RECOUNT_TASK_NOT_FOUND'; END IF;
 SELECT * INTO v_member FROM public.count_members
 WHERE project_id=v_task.project_id AND user_id=(SELECT auth.uid())
   AND status = 'active' AND counting_private.has_project_permission(project_id, 'count.entry.create');
 IF NOT FOUND OR v_task.assigned_member_id IS DISTINCT FROM v_member.id THEN
  RAISE EXCEPTION 'RECOUNT_TASK_NOT_ASSIGNED_TO_CALLER';
 END IF;
 SELECT * INTO v_entry FROM public.count_entries
 WHERE session_id=v_task.session_id AND client_event_id=p_client_event_id;
 IF FOUND THEN
  IF v_entry.member_id<>v_member.id OR v_entry.recount_task_id<>p_task_id
    OR v_entry.quantity<>p_quantity OR v_entry.unit<>v_unit THEN
    RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
  END IF;
  RETURN v_entry;
 END IF;
 IF v_member.status<>'active' THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;
 IF v_task.status NOT IN ('assigned','in_progress') THEN RAISE EXCEPTION 'RECOUNT_TASK_NOT_OPEN'; END IF;
 SELECT * INTO v_session FROM public.count_sessions
 WHERE id=v_task.session_id AND project_id=v_task.project_id;
 IF NOT FOUND OR v_session.status<>'active' THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE'; END IF;
 IF nullif(btrim(p_device_id),'') IS NULL THEN RAISE EXCEPTION 'INVALID_DEVICE_ID'; END IF;
 SELECT * INTO v_product FROM public.count_products
 WHERE id=v_task.product_id AND project_id=v_task.project_id AND is_active;
 IF NOT FOUND THEN RAISE EXCEPTION 'PRODUCT_NOT_ACTIVE_IN_PROJECT'; END IF;
 IF NOT (
  v_product.base_unit=v_unit OR EXISTS(
   SELECT 1 FROM jsonb_array_elements(
    CASE WHEN jsonb_typeof(v_product.units)='array' THEN v_product.units ELSE '[]'::jsonb END
   ) u WHERE coalesce(u->>'name',u#>>'{}')=v_unit
  )
 ) THEN RAISE EXCEPTION 'UNIT_NOT_ALLOWED_FOR_PRODUCT'; END IF;
 SELECT * INTO v_previous FROM public.count_entries
 WHERE session_id=v_task.session_id AND product_id=v_task.product_id
   AND location_id IS NOT DISTINCT FROM v_task.location_id
 ORDER BY counted_at DESC,id DESC LIMIT 1;
 SELECT coalesce(max(count_round),1)+1 INTO v_next_round
 FROM public.count_entries
 WHERE session_id=v_task.session_id AND product_id=v_task.product_id
   AND location_id IS NOT DISTINCT FROM v_task.location_id;
 IF v_next_round>5 THEN RAISE EXCEPTION 'MAX_COUNT_ROUNDS_REACHED'; END IF;
 INSERT INTO public.count_entries(
  session_id,project_id,product_id,location_id,member_id,client_event_id,
  quantity,unit,scan_code,device_id,note,revision,supersedes_id,count_round,recount_task_id
 ) VALUES (
  v_task.session_id,v_task.project_id,v_task.product_id,v_task.location_id,v_member.id,p_client_event_id,
  p_quantity,v_unit,p_scan_code,p_device_id,p_note,v_next_round,v_previous.id,v_next_round,p_task_id
 ) RETURNING * INTO v_entry;
 UPDATE public.count_recount_tasks SET status='completed',second_count_quantity=p_quantity,
  started_at=coalesce(started_at,now()),completed_at=now(),notes=coalesce(nullif(p_note,''),notes)
 WHERE id=p_task_id;
 INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
 VALUES(v_task.project_id,(SELECT auth.uid()),'recount.completed','recount_task',p_task_id,
  jsonb_build_object('entry_id',v_entry.id,'quantity',p_quantity,'count_round',v_next_round));
 RETURN v_entry;
END;
$function$;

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
$function$;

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
$function$;

CREATE OR REPLACE FUNCTION public.count_get_counter_my_log(p_session_id uuid, p_device_id text)
 RETURNS TABLE(product_id uuid, location_id uuid, counted_qty numeric, base_unit text, unit_breakdown jsonb, event_count bigint, last_event_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_member_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;
  IF p_session_id IS NULL OR nullif(btrim(p_device_id), '') IS NULL THEN
    RAISE EXCEPTION 'INVALID_COUNTER_LOG_SCOPE';
  END IF;

  SELECT s.project_id, s.status
  INTO v_project_id, v_session_status
  FROM public.count_sessions s
  WHERE s.id = p_session_id;

  IF NOT FOUND OR v_session_status NOT IN ('active','paused','review') THEN
    RAISE EXCEPTION 'COUNTER_LOG_SESSION_NOT_AVAILABLE';
  END IF;

  SELECT m.id INTO v_member_id
  FROM public.count_members m
  WHERE m.project_id = v_project_id
    AND m.user_id = (SELECT auth.uid())
    AND m.status = 'active'
    AND counting_private.has_project_permission(m.project_id, 'count.entry.create')
  ORDER BY m.created_at, m.id
  LIMIT 1;

  IF v_member_id IS NULL THEN
    RAISE EXCEPTION 'COUNTER_NOT_ACTIVE';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.count_assignments a
    WHERE a.session_id = p_session_id
      AND a.project_id = v_project_id
      AND a.member_id = v_member_id
      AND a.status IN ('assigned','active','done')
  ) THEN
    RAISE EXCEPTION 'ASSIGNMENT_REQUIRED';
  END IF;

  RETURN QUERY
  SELECT *
  FROM counting_private.member_effective_counts(p_session_id, v_member_id);
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_record_correction_entry(p_session_id uuid, p_product_id uuid, p_location_id uuid, p_target_quantity numeric, p_correction_action text, p_client_event_id uuid, p_device_id text)
 RETURNS count_entries
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_member public.count_members;
  v_product public.count_products;
  v_entry public.count_entries;
  v_existing public.count_entries;
  v_current numeric := 0;
  v_delta numeric;
  v_lock_key bigint;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;
  IF p_session_id IS NULL OR p_product_id IS NULL OR p_location_id IS NULL
     OR p_client_event_id IS NULL OR nullif(btrim(p_device_id), '') IS NULL
     OR p_target_quantity IS NULL OR p_target_quantity < 0
     OR p_target_quantity > 999999999
     OR p_correction_action NOT IN ('bulk_replace','delete_card')
     OR (p_correction_action = 'delete_card' AND p_target_quantity <> 0) THEN
    RAISE EXCEPTION 'INVALID_COUNTER_CORRECTION_PAYLOAD';
  END IF;

  SELECT * INTO v_session
  FROM public.count_sessions
  WHERE id = p_session_id
  FOR SHARE;

  IF NOT FOUND OR v_session.status <> 'active' THEN
    RAISE EXCEPTION 'SESSION_NOT_ACTIVE';
  END IF;

  SELECT * INTO v_member
  FROM public.count_members m
  WHERE m.project_id = v_session.project_id
    AND m.user_id = (SELECT auth.uid())
    AND m.status = 'active'
    AND counting_private.is_countflow_account_active(m.user_id)
    AND counting_private.has_project_permission(m.project_id, 'count.entry.create')
  ORDER BY m.created_at, m.id
  LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'COUNTER_NOT_ACTIVE';
  END IF;

  SELECT * INTO v_product
  FROM public.count_products p
  WHERE p.id = p_product_id
    AND p.project_id = v_session.project_id
    AND p.is_active;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'PRODUCT_NOT_ACTIVE_IN_PROJECT';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.count_locations l
    WHERE l.id = p_location_id
      AND l.project_id = v_session.project_id
  ) THEN
    RAISE EXCEPTION 'LOCATION_NOT_IN_PROJECT';
  END IF;

  IF NOT counting_private.member_has_location_assignment(
    p_session_id, v_member.id, p_location_id
  ) THEN
    RAISE EXCEPTION 'LOCATION_NOT_ASSIGNED';
  END IF;

  v_lock_key := pg_catalog.hashtextextended(
    p_session_id::text || ':' || p_product_id::text || ':' || p_location_id::text,
    0
  );
  PERFORM pg_catalog.pg_advisory_xact_lock(v_lock_key);

  SELECT * INTO v_existing
  FROM public.count_entries e
  WHERE e.session_id = p_session_id
    AND e.client_event_id = p_client_event_id;

  IF FOUND THEN
    IF v_existing.member_id IS DISTINCT FROM v_member.id
       OR v_existing.product_id IS DISTINCT FROM p_product_id
       OR v_existing.location_id IS DISTINCT FROM p_location_id
       OR v_existing.entry_kind IS DISTINCT FROM 'correction'
       OR v_existing.correction_action IS DISTINCT FROM p_correction_action
       OR v_existing.correction_target_quantity IS DISTINCT FROM p_target_quantity
       OR v_existing.device_id IS DISTINCT FROM p_device_id THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
    RETURN v_existing;
  END IF;

  SELECT c.counted_qty INTO v_current
  FROM counting_private.member_effective_counts(p_session_id, v_member.id) c
  WHERE c.product_id = p_product_id
    AND c.location_id IS NOT DISTINCT FROM p_location_id;

  v_current := coalesce(v_current, 0);
  v_delta := p_target_quantity - v_current;

  INSERT INTO public.count_entries(
    session_id, project_id, product_id, location_id, member_id,
    client_event_id, quantity, unit, scan_code, device_id, note,
    entry_kind, correction_action, correction_target_quantity
  )
  VALUES (
    p_session_id, v_session.project_id, p_product_id, p_location_id, v_member.id,
    p_client_event_id, v_delta, v_product.base_unit, v_product.barcode, p_device_id,
    CASE p_correction_action
      WHEN 'delete_card' THEN 'CountFlow My Log: card deletion correction'
      ELSE 'CountFlow My Log: Bulk replacement correction'
    END,
    'correction', p_correction_action, p_target_quantity
  )
  RETURNING * INTO v_entry;

  RETURN v_entry;
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_record_correction_entry(p_session_id uuid, p_product_id uuid, p_location_id uuid, p_target_quantity numeric, p_correction_action text, p_client_event_id uuid, p_device_id text, p_input_quantity numeric, p_input_unit text)
 RETURNS count_entries
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_member public.count_members;
  v_product public.count_products;
  v_entry public.count_entries;
  v_existing public.count_entries;
  v_current numeric := 0;
  v_delta numeric;
  v_target numeric;
  v_factor numeric;
  v_insert_quantity numeric;
  v_insert_unit text;
  v_lock_key bigint;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  IF p_session_id IS NULL OR p_product_id IS NULL OR p_location_id IS NULL
     OR p_client_event_id IS NULL OR nullif(btrim(p_device_id), '') IS NULL
     OR p_correction_action IS NULL
     OR p_correction_action NOT IN ('bulk_replace','delete_card','add_piece','add_unit') THEN
    RAISE EXCEPTION 'INVALID_COUNTER_CORRECTION_PAYLOAD';
  END IF;

  IF p_correction_action IN ('bulk_replace','delete_card') THEN
    IF p_target_quantity IS NULL OR p_target_quantity < 0 OR p_target_quantity > 999999999
       OR p_input_quantity IS NOT NULL OR p_input_unit IS NOT NULL
       OR (p_correction_action = 'delete_card' AND p_target_quantity <> 0) THEN
      RAISE EXCEPTION 'INVALID_COUNTER_CORRECTION_PAYLOAD';
    END IF;
  ELSE
    IF p_target_quantity IS NOT NULL
       OR p_input_quantity IS NULL OR p_input_quantity <= 0 OR p_input_quantity > 999999999
       OR nullif(btrim(p_input_unit), '') IS NULL
       OR p_input_unit IS DISTINCT FROM btrim(p_input_unit) THEN
      RAISE EXCEPTION 'INVALID_COUNTER_ADDITION_PAYLOAD';
    END IF;
  END IF;

  SELECT * INTO v_session
  FROM public.count_sessions
  WHERE id = p_session_id
  FOR SHARE;

  IF NOT FOUND OR v_session.status <> 'active' THEN
    RAISE EXCEPTION 'SESSION_NOT_ACTIVE';
  END IF;

  SELECT * INTO v_member
  FROM public.count_members m
  WHERE m.project_id = v_session.project_id
    AND m.user_id = (SELECT auth.uid())
    AND m.status = 'active'
    AND counting_private.is_countflow_account_active(m.user_id)
    AND counting_private.has_project_permission(m.project_id, 'count.entry.create')
  ORDER BY m.created_at, m.id
  LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'COUNTER_NOT_ACTIVE';
  END IF;

  SELECT * INTO v_product
  FROM public.count_products p
  WHERE p.id = p_product_id
    AND p.project_id = v_session.project_id
    AND p.is_active;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'PRODUCT_NOT_ACTIVE_IN_PROJECT';
  END IF;

  IF p_correction_action = 'add_piece' THEN
    IF p_input_unit IS DISTINCT FROM v_product.base_unit THEN
      RAISE EXCEPTION 'ADD_PIECE_REQUIRES_BASE_UNIT';
    END IF;
  ELSIF p_correction_action = 'add_unit' THEN
    IF p_input_unit IS NOT DISTINCT FROM v_product.base_unit THEN
      RAISE EXCEPTION 'ADD_UNIT_REQUIRES_REGISTERED_ALTERNATE_UNIT';
    END IF;
  END IF;

  IF p_correction_action IN ('add_piece','add_unit') THEN
    v_factor := counting_private.unit_factor_to_base(p_product_id, p_input_unit);
    IF v_factor IS NULL OR v_factor <= 0 OR v_factor > 1000000000 THEN
      RAISE EXCEPTION 'UNIT_CONVERSION_REQUIRED: selected unit is not registered for this product';
    END IF;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.count_locations l
    WHERE l.id = p_location_id
      AND l.project_id = v_session.project_id
  ) THEN
    RAISE EXCEPTION 'LOCATION_NOT_IN_PROJECT';
  END IF;

  IF NOT counting_private.member_has_location_assignment(
    p_session_id, v_member.id, p_location_id
  ) THEN
    RAISE EXCEPTION 'LOCATION_NOT_ASSIGNED';
  END IF;

  v_lock_key := pg_catalog.hashtextextended(
    p_session_id::text || ':' || p_product_id::text || ':' || p_location_id::text,
    0
  );
  PERFORM pg_catalog.pg_advisory_xact_lock(v_lock_key);

  SELECT * INTO v_existing
  FROM public.count_entries e
  WHERE e.session_id = p_session_id
    AND e.client_event_id = p_client_event_id;

  IF FOUND THEN
    IF v_existing.member_id IS DISTINCT FROM v_member.id
       OR v_existing.product_id IS DISTINCT FROM p_product_id
       OR v_existing.location_id IS DISTINCT FROM p_location_id
       OR v_existing.entry_kind IS DISTINCT FROM 'correction'
       OR v_existing.correction_action IS DISTINCT FROM p_correction_action
       OR v_existing.device_id IS DISTINCT FROM p_device_id
       OR (p_correction_action IN ('bulk_replace','delete_card')
           AND v_existing.correction_target_quantity IS DISTINCT FROM p_target_quantity)
       OR (p_correction_action IN ('add_piece','add_unit')
           AND (v_existing.quantity IS DISTINCT FROM p_input_quantity
             OR v_existing.unit IS DISTINCT FROM p_input_unit)) THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
    RETURN v_existing;
  END IF;

  SELECT c.counted_qty INTO v_current
  FROM counting_private.member_effective_counts(p_session_id, v_member.id) c
  WHERE c.product_id = p_product_id
    AND c.location_id IS NOT DISTINCT FROM p_location_id;

  v_current := coalesce(v_current, 0);

  IF p_correction_action IN ('bulk_replace','delete_card') THEN
    v_target := p_target_quantity;
    v_delta := v_target - v_current;
    v_insert_quantity := v_delta;
    v_insert_unit := v_product.base_unit;
  ELSE
    v_delta := p_input_quantity * v_factor;
    v_target := v_current + v_delta;
    v_insert_quantity := p_input_quantity;
    v_insert_unit := p_input_unit;
  END IF;

  IF v_target < 0 OR v_target > 999999999 THEN
    RAISE EXCEPTION 'CORRECTION_TARGET_OUT_OF_RANGE';
  END IF;

  INSERT INTO public.count_entries(
    session_id, project_id, product_id, location_id, member_id,
    client_event_id, quantity, unit, scan_code, device_id, note,
    entry_kind, correction_action, correction_target_quantity
  )
  VALUES (
    p_session_id, v_session.project_id, p_product_id, p_location_id, v_member.id,
    p_client_event_id, v_insert_quantity, v_insert_unit,
    coalesce(v_product.barcode, v_product.sku), p_device_id,
    CASE p_correction_action
      WHEN 'bulk_replace' THEN 'CountFlow My Log: Bulk replacement correction'
      WHEN 'delete_card' THEN 'CountFlow My Log: card deletion correction'
      WHEN 'add_piece' THEN 'CountFlow My Log: base-unit addition correction'
      ELSE 'CountFlow My Log: registered-unit addition correction'
    END,
    'correction', p_correction_action, v_target
  )
  RETURNING * INTO v_entry;

  RETURN v_entry;
END;
$function$;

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

    IF nullif(btrim(p_device_id),'') IS NULL THEN RAISE EXCEPTION 'INVALID_DEVICE_ID'; END IF;

    IF NOT counting_private.member_can_read_location_assignment(
      p_session_id,v_member.id,v_entry.location_id
    ) THEN RAISE EXCEPTION 'ASSIGNMENT_REQUIRED_FOR_IDEMPOTENT_REPLAY'; END IF;
    RETURN v_entry;
  END IF;

  IF v_session.status<>'active' THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE'; END IF;
  IF p_quantity IS NULL OR p_quantity<0 OR p_quantity>999999999 THEN RAISE EXCEPTION 'INVALID_QUANTITY'; END IF;
  IF p_location_id IS NULL THEN RAISE EXCEPTION 'LOCATION_REQUIRED'; END IF;

  IF nullif(btrim(p_device_id),'') IS NULL THEN RAISE EXCEPTION 'INVALID_DEVICE_ID'; END IF;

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
$function$;

CREATE OR REPLACE FUNCTION public.count_record_unknown_entry(p_session_id uuid, p_client_event_id uuid, p_product_id uuid, p_location_id uuid, p_branch_location_id uuid, p_quantity numeric, p_unit text, p_scan_code text, p_device_id text, p_note text, p_raw_barcode text, p_raw_shelf_barcode text, p_raw_branch_barcode text)
 RETURNS count_entries
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_member public.count_members;
  v_entry public.count_entries;
  v_unit text := coalesce(nullif(btrim(p_unit),''),'وحدة');
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF p_client_event_id IS NULL THEN RAISE EXCEPTION 'CLIENT_EVENT_ID_REQUIRED'; END IF;
  IF p_quantity IS NULL OR p_quantity<0 OR p_quantity>999999999 THEN RAISE EXCEPTION 'INVALID_QUANTITY'; END IF;
  IF length(v_unit)>40 THEN RAISE EXCEPTION 'INVALID_UNIT'; END IF;
  IF nullif(btrim(p_raw_barcode),'') IS NULL
     AND nullif(btrim(p_raw_shelf_barcode),'') IS NULL
     AND nullif(btrim(p_raw_branch_barcode),'') IS NULL THEN
    RAISE EXCEPTION 'RAW_IDENTIFIER_REQUIRED';
  END IF;

  SELECT * INTO v_session
  FROM public.count_sessions s
  WHERE s.id=p_session_id AND s.status='active';
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE_OR_NOT_FOUND'; END IF;

  SELECT * INTO v_member
  FROM public.count_members m
  WHERE m.project_id=v_session.project_id
    AND m.user_id=(SELECT auth.uid())
    AND m.status='active'
    AND counting_private.is_my_countflow_account_active()
    AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  ORDER BY m.created_at,m.id
  LIMIT 1;
  IF NOT FOUND THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;

  IF nullif(btrim(p_device_id),'') IS NULL THEN RAISE EXCEPTION 'INVALID_DEVICE_ID'; END IF;

  SELECT * INTO v_entry
  FROM public.count_entries e
  WHERE e.session_id=p_session_id AND e.client_event_id=p_client_event_id;
  IF FOUND THEN
    IF v_entry.project_id IS DISTINCT FROM v_session.project_id
      OR v_entry.member_id IS DISTINCT FROM v_member.id
      OR v_entry.quantity IS DISTINCT FROM p_quantity
      OR v_entry.unit IS DISTINCT FROM v_unit
      OR v_entry.scan_code IS DISTINCT FROM p_scan_code
      OR v_entry.device_id IS DISTINCT FROM p_device_id
      OR v_entry.note IS DISTINCT FROM p_note
      OR v_entry.raw_barcode IS DISTINCT FROM nullif(btrim(p_raw_barcode),'')
      OR v_entry.raw_shelf_barcode IS DISTINCT FROM nullif(btrim(p_raw_shelf_barcode),'')
      OR v_entry.raw_branch_barcode IS DISTINCT FROM nullif(btrim(p_raw_branch_barcode),'') THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
    RETURN v_entry;
  END IF;

  INSERT INTO public.count_entries(
    session_id,project_id,product_id,location_id,branch_location_id,
    member_id,client_event_id,quantity,unit,scan_code,device_id,note,
    raw_barcode,raw_shelf_barcode,raw_branch_barcode
  )
  VALUES(
    p_session_id,v_session.project_id,p_product_id,p_location_id,p_branch_location_id,
    v_member.id,p_client_event_id,p_quantity,v_unit,nullif(btrim(p_scan_code),''),p_device_id,
    nullif(btrim(p_note),''),nullif(btrim(p_raw_barcode),''),
    nullif(btrim(p_raw_shelf_barcode),''),nullif(btrim(p_raw_branch_barcode),'')
  )
  ON CONFLICT(session_id,client_event_id) DO NOTHING
  RETURNING * INTO v_entry;

  IF v_entry.id IS NULL THEN
    SELECT * INTO v_entry FROM public.count_entries
    WHERE session_id=p_session_id AND client_event_id=p_client_event_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'IDEMPOTENCY_CONFLICT_NOT_VISIBLE'; END IF;
    IF v_entry.member_id IS DISTINCT FROM v_member.id
      OR v_entry.project_id IS DISTINCT FROM v_session.project_id
      OR v_entry.quantity IS DISTINCT FROM p_quantity
      OR v_entry.unit IS DISTINCT FROM v_unit
      OR v_entry.raw_barcode IS DISTINCT FROM nullif(btrim(p_raw_barcode),'')
      OR v_entry.raw_shelf_barcode IS DISTINCT FROM nullif(btrim(p_raw_shelf_barcode),'')
      OR v_entry.raw_branch_barcode IS DISTINCT FROM nullif(btrim(p_raw_branch_barcode),'') THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
  END IF;

  RETURN v_entry;
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_report_device_queue(p_session_id uuid, p_device_id text, p_pending_count integer, p_queue_digest text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_member public.count_members;
  v_presence public.count_presence;
BEGIN
  IF nullif(btrim(p_device_id),'') IS NULL
     OR p_pending_count IS NULL
     OR p_pending_count<0
     OR p_pending_count>100000
     OR (p_pending_count>0 AND coalesce(p_queue_digest,'') !~ '^[0-9a-f]{64}$')
     OR (p_queue_digest IS NOT NULL AND p_queue_digest !~ '^[0-9a-f]{64}$') THEN
    RAISE EXCEPTION 'INVALID_DEVICE_QUEUE_REPORT';
  END IF;

  SELECT * INTO v_session
  FROM public.count_sessions
  WHERE id=p_session_id
  FOR UPDATE;
  IF NOT FOUND OR v_session.status NOT IN ('active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_REPORTABLE';
  END IF;

  SELECT * INTO v_member
  FROM public.count_members
  WHERE project_id=v_session.project_id
    AND user_id=(SELECT auth.uid())
    AND counting_private.has_project_permission(project_id, 'count.entry.create')
    AND status='active'
  LIMIT 1;
  IF NOT FOUND THEN RAISE EXCEPTION 'COUNTER_MEMBERSHIP_REQUIRED'; END IF;

  INSERT INTO public.count_presence AS cp(
    project_id,session_id,member_id,device_id,presence_state,
    started_at,last_seen_at,pending_queue_count,pending_queue_digest,
    queue_reported_at,acknowledged_lifecycle_version
  )
  VALUES(
    v_session.project_id,p_session_id,v_member.id,p_device_id,'online',
    now(),now(),p_pending_count,CASE WHEN p_pending_count=0 THEN NULL ELSE p_queue_digest END,
    now(),v_session.sync_barrier_version
  )
  ON CONFLICT(session_id,member_id,device_id) DO UPDATE SET
    presence_state='online',
    last_seen_at=now(),
    pending_queue_count=EXCLUDED.pending_queue_count,
    pending_queue_digest=EXCLUDED.pending_queue_digest,
    queue_reported_at=now(),
    acknowledged_lifecycle_version=v_session.sync_barrier_version,
    queue_resolution=CASE
      WHEN v_session.status='review' AND cp.queue_resolution='waived'
        AND cp.pending_queue_count=EXCLUDED.pending_queue_count
        AND cp.pending_queue_digest IS NOT DISTINCT FROM EXCLUDED.pending_queue_digest
        THEN cp.queue_resolution
      ELSE NULL
    END,
    queue_resolution_reason=CASE
      WHEN v_session.status='review' AND cp.queue_resolution='waived'
        AND cp.pending_queue_count=EXCLUDED.pending_queue_count
        AND cp.pending_queue_digest IS NOT DISTINCT FROM EXCLUDED.pending_queue_digest
        THEN cp.queue_resolution_reason
      ELSE NULL
    END,
    queue_resolved_by=CASE
      WHEN v_session.status='review' AND cp.queue_resolution='waived'
        AND cp.pending_queue_count=EXCLUDED.pending_queue_count
        AND cp.pending_queue_digest IS NOT DISTINCT FROM EXCLUDED.pending_queue_digest
        THEN cp.queue_resolved_by
      ELSE NULL
    END,
    queue_resolved_at=CASE
      WHEN v_session.status='review' AND cp.queue_resolution='waived'
        AND cp.pending_queue_count=EXCLUDED.pending_queue_count
        AND cp.pending_queue_digest IS NOT DISTINCT FROM EXCLUDED.pending_queue_digest
        THEN cp.queue_resolved_at
      ELSE NULL
    END
  RETURNING * INTO v_presence;

  RETURN jsonb_build_object(
    'ok',true,'session_id',p_session_id,'session_status',v_session.status,
    'lifecycle_version',v_session.sync_barrier_version,
    'pending_queue_count',v_presence.pending_queue_count,
    'queue_reported_at',v_presence.queue_reported_at,
    'queue_resolution',v_presence.queue_resolution,
    'queue_barrier_action',v_session.queue_barrier_action
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_submit_pending_intake(p_intake_id uuid, p_session_id uuid, p_device_id text, p_scan_kind text, p_scan_code text, p_site_parent_location_id uuid DEFAULT NULL::uuid, p_site_location_id uuid DEFAULT NULL::uuid, p_site_intake_id uuid DEFAULT NULL::uuid, p_shelf_location_id uuid DEFAULT NULL::uuid, p_shelf_intake_id uuid DEFAULT NULL::uuid, p_product_id uuid DEFAULT NULL::uuid, p_quantity numeric DEFAULT NULL::numeric, p_unit text DEFAULT NULL::text, p_note text DEFAULT NULL::text, p_counted_at timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS count_pending_intakes
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_user uuid := (SELECT auth.uid());
  v_session public.count_sessions;
  v_member public.count_members;
  v_existing public.count_pending_intakes;
  v_row public.count_pending_intakes;
  v_counted_at timestamptz := coalesce(p_counted_at,now());
  v_parent_ok boolean := false;
BEGIN
  IF v_user IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF p_intake_id IS NULL OR p_session_id IS NULL THEN RAISE EXCEPTION 'PENDING_INTAKE_ID_REQUIRED'; END IF;
  IF nullif(btrim(p_device_id),'') IS NULL OR length(btrim(p_device_id))>160 THEN RAISE EXCEPTION 'INVALID_DEVICE_ID'; END IF;
  IF nullif(btrim(p_scan_code),'') IS NULL OR length(btrim(p_scan_code))>100 THEN RAISE EXCEPTION 'INVALID_SCAN_CODE'; END IF;
  IF p_scan_kind IS NULL OR p_scan_kind NOT IN ('site','shelf','product') THEN RAISE EXCEPTION 'INVALID_PENDING_SCAN_KIND'; END IF;
  SELECT * INTO v_session FROM public.count_sessions WHERE id=p_session_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  SELECT * INTO v_member FROM public.count_members m
  WHERE m.project_id=v_session.project_id AND m.user_id=v_user AND m.status='active'
    AND counting_private.is_my_countflow_account_active()
    AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  ORDER BY m.created_at,m.id LIMIT 1;
  IF NOT FOUND THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;

  SELECT * INTO v_existing FROM public.count_pending_intakes i
  WHERE i.session_id=p_session_id AND i.client_event_id=p_intake_id;
  IF FOUND THEN
    IF v_existing.id IS DISTINCT FROM p_intake_id
      OR v_existing.member_id IS DISTINCT FROM v_member.id
      OR v_existing.device_id IS DISTINCT FROM p_device_id
      OR v_existing.scan_kind IS DISTINCT FROM p_scan_kind
      OR v_existing.scan_code IS DISTINCT FROM btrim(p_scan_code)
      OR v_existing.site_parent_location_id IS DISTINCT FROM p_site_parent_location_id
      OR v_existing.site_location_id IS DISTINCT FROM p_site_location_id
      OR v_existing.site_intake_id IS DISTINCT FROM p_site_intake_id
      OR v_existing.shelf_location_id IS DISTINCT FROM p_shelf_location_id
      OR v_existing.shelf_intake_id IS DISTINCT FROM p_shelf_intake_id
      OR v_existing.product_id IS DISTINCT FROM p_product_id
      OR v_existing.quantity IS DISTINCT FROM p_quantity
      OR v_existing.unit IS DISTINCT FROM nullif(btrim(p_unit),'')
      OR v_existing.note IS DISTINCT FROM nullif(btrim(p_note),'')
      OR v_existing.counted_at IS DISTINCT FROM v_counted_at THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
    RETURN v_existing;
  END IF;

  IF v_session.status<>'active' THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE'; END IF;
  IF v_counted_at>now()+interval '5 minutes'
    OR v_counted_at<coalesce(v_session.started_at,v_session.created_at)-interval '5 minutes' THEN
    RAISE EXCEPTION 'PENDING_INTAKE_CAPTURE_TIME_OUT_OF_RANGE';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_assignments a
    WHERE a.session_id=p_session_id AND a.project_id=v_session.project_id
      AND a.member_id=v_member.id AND a.status IN ('assigned','active')) THEN
    RAISE EXCEPTION 'ASSIGNMENT_REQUIRED';
  END IF;
  IF p_scan_kind='site' THEN
    IF p_site_parent_location_id IS NOT NULL THEN
      IF NOT counting_private.session_location_in_scope(p_session_id,p_site_parent_location_id)
        OR NOT EXISTS (
          SELECT 1 FROM public.count_assignments a
          WHERE a.session_id=p_session_id AND a.member_id=v_member.id
            AND a.status IN ('assigned','active')
            AND (a.location_id IS NULL OR counting_private.is_location_descendant_or_self(
              p_site_parent_location_id,a.location_id,v_session.project_id))
        ) THEN RAISE EXCEPTION 'SITE_PARENT_OUTSIDE_ASSIGNMENT'; END IF;
    ELSE
      SELECT EXISTS (SELECT 1 FROM public.count_assignments a
        WHERE a.session_id=p_session_id AND a.project_id=v_session.project_id
          AND a.member_id=v_member.id AND a.location_id IS NULL
          AND a.status IN ('assigned','active')) INTO v_parent_ok;
      IF NOT v_parent_ok THEN RAISE EXCEPTION 'SITE_PARENT_SCOPE_REQUIRED'; END IF;
    END IF;
    IF p_site_location_id IS NOT NULL OR p_site_intake_id IS NOT NULL
      OR p_shelf_location_id IS NOT NULL OR p_shelf_intake_id IS NOT NULL
      OR p_product_id IS NOT NULL OR p_quantity IS NOT NULL OR p_unit IS NOT NULL THEN
      RAISE EXCEPTION 'INVALID_SITE_INTAKE_CONTEXT';
    END IF;
  ELSIF p_scan_kind='shelf' THEN
    IF ((p_site_location_id IS NOT NULL)::integer + (p_site_intake_id IS NOT NULL)::integer)<>1 THEN
      RAISE EXCEPTION 'SHELF_SITE_CONTEXT_REQUIRED';
    END IF;
    IF p_site_location_id IS NOT NULL THEN
      IF NOT EXISTS (SELECT 1 FROM public.count_locations l
        WHERE l.id=p_site_location_id AND l.project_id=v_session.project_id
          AND l.location_type IN ('site','branch','store','warehouse'))
        OR NOT EXISTS (
          SELECT 1 FROM public.count_assignments a
          WHERE a.session_id=p_session_id AND a.member_id=v_member.id
            AND a.status IN ('assigned','active')
            AND (a.location_id IS NULL OR counting_private.is_location_descendant_or_self(
              a.location_id,p_site_location_id,v_session.project_id))
        ) THEN RAISE EXCEPTION 'SHELF_SITE_OUTSIDE_ASSIGNMENT'; END IF;
    ELSE
      IF NOT EXISTS (SELECT 1 FROM public.count_pending_intakes i
        WHERE i.id=p_site_intake_id AND i.project_id=v_session.project_id
          AND i.session_id=p_session_id AND i.member_id=v_member.id AND i.scan_kind='site') THEN
        RAISE EXCEPTION 'PENDING_SITE_CONTEXT_NOT_FOUND';
      END IF;
    END IF;
    IF p_site_parent_location_id IS NOT NULL OR p_shelf_location_id IS NOT NULL
      OR p_shelf_intake_id IS NOT NULL OR p_product_id IS NOT NULL
      OR p_quantity IS NOT NULL OR p_unit IS NOT NULL THEN
      RAISE EXCEPTION 'INVALID_SHELF_INTAKE_CONTEXT';
    END IF;
  ELSE
    IF ((p_site_location_id IS NOT NULL)::integer + (p_site_intake_id IS NOT NULL)::integer)<>1
      OR ((p_shelf_location_id IS NOT NULL)::integer + (p_shelf_intake_id IS NOT NULL)::integer)<>1 THEN
      RAISE EXCEPTION 'PRODUCT_SITE_AND_SHELF_CONTEXT_REQUIRED';
    END IF;
    IF p_quantity IS NULL OR p_quantity<0 OR p_quantity>999999999
      OR nullif(btrim(p_unit),'') IS NULL OR length(btrim(p_unit))>40 THEN
      RAISE EXCEPTION 'INVALID_PENDING_PRODUCT_QUANTITY_OR_UNIT';
    END IF;
    IF p_site_location_id IS NOT NULL THEN
      IF NOT counting_private.session_location_in_scope(p_session_id,p_site_location_id)
        OR NOT EXISTS (SELECT 1 FROM public.count_assignments a
          WHERE a.session_id=p_session_id AND a.member_id=v_member.id
            AND a.status IN ('assigned','active')
            AND (a.location_id IS NULL OR counting_private.is_location_descendant_or_self(
              a.location_id,p_site_location_id,v_session.project_id))) THEN
        RAISE EXCEPTION 'PRODUCT_SITE_OUTSIDE_ASSIGNMENT';
      END IF;
    ELSE
      IF NOT EXISTS (SELECT 1 FROM public.count_pending_intakes i
        WHERE i.id=p_site_intake_id AND i.project_id=v_session.project_id
          AND i.session_id=p_session_id AND i.member_id=v_member.id AND i.scan_kind='site') THEN
        RAISE EXCEPTION 'PENDING_SITE_CONTEXT_NOT_FOUND';
      END IF;
    END IF;
    IF p_shelf_location_id IS NOT NULL THEN
      IF NOT counting_private.member_has_location_assignment(p_session_id,v_member.id,p_shelf_location_id)
        OR NOT EXISTS (SELECT 1 FROM public.count_locations sh
          WHERE sh.id=p_shelf_location_id AND sh.project_id=v_session.project_id
            AND sh.location_type IN ('shelf','bin','rack')
            AND NOT EXISTS (SELECT 1 FROM public.count_locations ch
              WHERE ch.project_id=sh.project_id AND ch.parent_id=sh.id)) THEN
        RAISE EXCEPTION 'PRODUCT_SHELF_OUTSIDE_ASSIGNMENT_OR_NOT_LEAF';
      END IF;
      IF p_site_location_id IS NOT NULL
        AND NOT counting_private.is_location_descendant_or_self(p_shelf_location_id,p_site_location_id,v_session.project_id) THEN
        RAISE EXCEPTION 'PRODUCT_SHELF_NOT_UNDER_SITE';
      END IF;
      IF p_site_intake_id IS NOT NULL THEN RAISE EXCEPTION 'PENDING_SITE_SHELF_CONTEXT_MISMATCH'; END IF;
    ELSE
      IF NOT EXISTS (SELECT 1 FROM public.count_pending_intakes i
        WHERE i.id=p_shelf_intake_id AND i.project_id=v_session.project_id
          AND i.session_id=p_session_id AND i.member_id=v_member.id AND i.scan_kind='shelf'
          AND ((p_site_location_id IS NOT NULL AND i.site_location_id=p_site_location_id)
            OR (p_site_intake_id IS NOT NULL AND i.site_intake_id=p_site_intake_id))) THEN
        RAISE EXCEPTION 'PENDING_SHELF_CONTEXT_NOT_FOUND';
      END IF;
    END IF;
    IF p_product_id IS NOT NULL THEN
      IF NOT EXISTS (SELECT 1 FROM public.count_products p
        WHERE p.id=p_product_id AND p.project_id=v_session.project_id AND p.is_active) THEN
        RAISE EXCEPTION 'PRODUCT_NOT_ACTIVE_IN_PROJECT';
      END IF;
      IF counting_private.unit_factor_to_base(p_product_id,btrim(p_unit)) IS NULL THEN
        RAISE EXCEPTION 'UNIT_NOT_ALLOWED_FOR_PRODUCT';
      END IF;
    END IF;
    IF p_site_parent_location_id IS NOT NULL THEN RAISE EXCEPTION 'INVALID_PRODUCT_SITE_PARENT'; END IF;
  END IF;

  INSERT INTO public.count_pending_intakes(
    id,project_id,session_id,member_id,device_id,client_event_id,scan_kind,scan_code,
    site_parent_location_id,site_location_id,site_intake_id,shelf_location_id,shelf_intake_id,
    product_id,quantity,unit,note,counted_at
  ) VALUES (
    p_intake_id,v_session.project_id,p_session_id,v_member.id,btrim(p_device_id),p_intake_id,
    p_scan_kind,btrim(p_scan_code),p_site_parent_location_id,p_site_location_id,p_site_intake_id,
    p_shelf_location_id,p_shelf_intake_id,p_product_id,p_quantity,nullif(btrim(p_unit),''),
    nullif(btrim(p_note),''),v_counted_at
  )
  ON CONFLICT(session_id,client_event_id) DO NOTHING
  RETURNING * INTO v_row;
  IF v_row.id IS NULL THEN
    SELECT * INTO v_row FROM public.count_pending_intakes
    WHERE session_id=p_session_id AND client_event_id=p_intake_id;
    IF NOT FOUND OR v_row.id IS DISTINCT FROM p_intake_id OR v_row.member_id IS DISTINCT FROM v_member.id
      OR v_row.scan_code IS DISTINCT FROM btrim(p_scan_code) OR v_row.scan_kind IS DISTINCT FROM p_scan_kind THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
  END IF;
  RETURN v_row;
END;
$function$;

DROP FUNCTION IF EXISTS public.count_set_device_status(uuid,text);

DROP FUNCTION IF EXISTS counting_private.set_device_status(uuid,text);

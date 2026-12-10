-- CountFlow assigned-location subtree contract.
-- An assignment to a location grants that node and its descendants; ancestors remain navigation-only.
-- NULL location assignments continue to mean all locations under the operation root.

CREATE OR REPLACE FUNCTION counting_private.is_location_descendant_or_self(
  p_location_id uuid,p_ancestor_location_id uuid,p_project_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  WITH RECURSIVE location_ancestry AS (
    SELECT l.id,l.parent_id,ARRAY[l.id]::uuid[] AS visited
    FROM public.count_locations l
    WHERE l.id=p_location_id AND l.project_id=p_project_id
      AND p_location_id IS NOT NULL AND p_ancestor_location_id IS NOT NULL
      AND p_project_id IS NOT NULL
    UNION ALL
    SELECT parent.id,parent.parent_id,child.visited||parent.id
    FROM location_ancestry child
    JOIN public.count_locations parent
      ON parent.id=child.parent_id AND parent.project_id=p_project_id
    WHERE NOT parent.id=ANY(child.visited)
  )
  SELECT EXISTS(SELECT 1 FROM location_ancestry WHERE id=p_ancestor_location_id);
$function$;

REVOKE ALL ON FUNCTION counting_private.is_location_descendant_or_self(uuid,uuid,uuid)
  FROM PUBLIC,anon,authenticated,service_role;

CREATE OR REPLACE FUNCTION counting_private.member_has_location_assignment(
  p_session_id uuid,p_member_id uuid,p_location_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT EXISTS(
    SELECT 1
    FROM public.count_members m
    JOIN public.count_assignments a ON a.member_id=m.id AND a.project_id=m.project_id
    JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
    WHERE a.session_id=p_session_id AND a.member_id=p_member_id
      AND m.status='active'
      AND counting_private.is_countflow_account_active(m.user_id)
      AND a.status IN ('assigned','active')
      AND p_location_id IS NOT NULL
      AND counting_private.session_location_in_scope(p_session_id,p_location_id)
      AND (
        (a.location_id IS NULL AND coalesce(s.site_location_id,s.branch_location_id) IS NOT NULL)
        OR
        (a.location_id IS NOT NULL AND counting_private.is_location_descendant_or_self(p_location_id,a.location_id,m.project_id))
      )
  );
$function$;

REVOKE ALL ON FUNCTION counting_private.member_has_location_assignment(uuid,uuid,uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION counting_private.member_has_location_assignment(uuid,uuid,uuid) TO authenticated;

CREATE OR REPLACE FUNCTION counting_private.member_can_read_location_assignment(
  p_session_id uuid,p_member_id uuid,p_location_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT EXISTS(
    SELECT 1
    FROM public.count_members m
    JOIN public.count_assignments a ON a.member_id=m.id AND a.project_id=m.project_id
    JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
    WHERE a.session_id=p_session_id AND a.member_id=p_member_id
      AND m.status='active'
      AND counting_private.is_countflow_account_active(m.user_id)
      AND counting_private.has_project_permission(m.project_id,'count.entry.create')
      AND p_location_id IS NOT NULL
      AND (
        (s.status IN ('active','paused','review') AND a.status IN ('assigned','active','done'))
        OR (s.status='completed' AND a.status='done')
      )
      AND counting_private.session_location_in_scope(p_session_id,p_location_id)
      AND (
        (a.location_id IS NULL AND coalesce(s.site_location_id,s.branch_location_id) IS NOT NULL)
        OR
        (a.location_id IS NOT NULL AND counting_private.is_location_descendant_or_self(p_location_id,a.location_id,m.project_id))
      )
  );
$function$;

REVOKE ALL ON FUNCTION counting_private.member_can_read_location_assignment(uuid,uuid,uuid)
  FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION counting_private.member_can_read_location_assignment(uuid,uuid,uuid)
  TO authenticated;

CREATE OR REPLACE FUNCTION counting_private.counter_can_read_location(p_project_id uuid,p_location_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT p_project_id IS NOT NULL AND p_location_id IS NOT NULL AND EXISTS(
    SELECT 1
    FROM public.count_members m
    JOIN public.count_assignments a ON a.member_id=m.id AND a.project_id=m.project_id
    JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
    WHERE m.project_id=p_project_id AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND counting_private.is_countflow_account_active(m.user_id)
      AND counting_private.has_project_permission(m.project_id,'count.entry.create')
      AND (
        (s.status IN ('active','paused','review') AND a.status IN ('assigned','active','done'))
        OR (s.status='completed' AND a.status='done')
      )
      AND (
        (
          a.location_id IS NULL
          AND coalesce(s.site_location_id,s.branch_location_id) IS NOT NULL
          AND counting_private.session_location_in_scope(s.id,p_location_id)
        )
        OR
        (
          a.location_id IS NOT NULL
          AND (
            (
              counting_private.is_location_descendant_or_self(p_location_id,a.location_id,m.project_id)
              AND counting_private.session_location_in_scope(s.id,p_location_id)
            )
            OR
            (
              counting_private.is_location_descendant_or_self(a.location_id,p_location_id,m.project_id)
              AND counting_private.session_location_in_scope(s.id,p_location_id)
            )
          )
        )
      )
  );
$function$;

REVOKE ALL ON FUNCTION counting_private.counter_can_read_location(uuid,uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION counting_private.counter_can_read_location(uuid,uuid) TO authenticated;
COMMENT ON FUNCTION counting_private.counter_can_read_location(uuid,uuid)
  IS 'Counter can read assigned location subtrees plus their ancestors within the operation scope; NULL-location assignments remain bounded to the operation root.';

CREATE OR REPLACE FUNCTION counting_private.guard_count_assignment_no_overlap()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE v_project_id uuid;
BEGIN
  IF NEW.status NOT IN ('assigned','active') THEN RETURN NEW; END IF;
  SELECT s.project_id INTO v_project_id FROM public.count_sessions s WHERE s.id=NEW.session_id;
  IF v_project_id IS NULL THEN RAISE EXCEPTION 'COUNT_ASSIGNMENT_SESSION_NOT_FOUND'; END IF;
  IF EXISTS(
    SELECT 1 FROM public.count_assignments existing
    WHERE existing.session_id=NEW.session_id
      AND existing.member_id=NEW.member_id
      AND existing.id IS DISTINCT FROM NEW.id
      AND existing.status IN ('assigned','active','paused','done')
      AND (
        NEW.location_id IS NULL OR existing.location_id IS NULL
        OR counting_private.is_location_descendant_or_self(NEW.location_id,existing.location_id,v_project_id)
        OR counting_private.is_location_descendant_or_self(existing.location_id,NEW.location_id,v_project_id)
      )
  ) THEN
    RAISE EXCEPTION 'COUNT_ASSIGNMENT_SCOPE_OVERLAP' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION counting_private.guard_count_assignment_no_overlap()
  FROM PUBLIC,anon,authenticated,service_role;
DROP TRIGGER IF EXISTS count_assignments_no_overlapping_scope ON public.count_assignments;
CREATE TRIGGER count_assignments_no_overlapping_scope
BEFORE INSERT OR UPDATE ON public.count_assignments
FOR EACH ROW EXECUTE FUNCTION counting_private.guard_count_assignment_no_overlap();

CREATE OR REPLACE FUNCTION public.count_record_entry(
  p_session_id uuid,p_product_id uuid,p_location_id uuid,p_quantity numeric,p_unit text,
  p_client_event_id uuid,p_scan_code text DEFAULT NULL::text,p_device_id text DEFAULT NULL::text,p_note text DEFAULT NULL::text
)
RETURNS public.count_entries
LANGUAGE plpgsql
SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_member public.count_members;
  v_product public.count_products;
  v_entry public.count_entries;
  v_unit text:=coalesce(nullif(trim(p_unit),''),'وحدة');
BEGIN
  SELECT * INTO v_session FROM public.count_sessions WHERE id=p_session_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;

  SELECT * INTO v_member
  FROM public.count_members
  WHERE project_id=v_session.project_id AND user_id=(SELECT auth.uid())
    AND status='active'
    AND counting_private.is_countflow_account_active(user_id)
    AND counting_private.has_project_permission(project_id,'count.entry.create')
  ORDER BY created_at,id LIMIT 1;
  IF NOT FOUND THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;
  IF p_client_event_id IS NULL THEN RAISE EXCEPTION 'CLIENT_EVENT_ID_REQUIRED'; END IF;

  SELECT * INTO v_entry FROM public.count_entries
  WHERE session_id=p_session_id AND client_event_id=p_client_event_id;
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
    IF nullif(btrim(p_device_id),'') IS NULL OR NOT EXISTS(
      SELECT 1 FROM public.count_devices d
      WHERE d.project_id=v_session.project_id AND d.member_id=v_member.id
        AND d.device_id=p_device_id AND d.status='active'
    ) THEN RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED'; END IF;
    IF NOT counting_private.member_can_read_location_assignment(p_session_id,v_member.id,v_entry.location_id) THEN
      RAISE EXCEPTION 'ASSIGNMENT_REQUIRED_FOR_IDEMPOTENT_REPLAY';
    END IF;
    RETURN v_entry;
  END IF;

  IF v_session.status<>'active' THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE'; END IF;
  IF p_quantity IS NULL OR p_quantity<0 OR p_quantity>999999999 THEN RAISE EXCEPTION 'INVALID_QUANTITY'; END IF;
  IF p_location_id IS NULL THEN RAISE EXCEPTION 'LOCATION_REQUIRED'; END IF;
  IF nullif(btrim(p_device_id),'') IS NULL OR NOT EXISTS(
    SELECT 1 FROM public.count_devices d
    WHERE d.project_id=v_session.project_id AND d.member_id=v_member.id
      AND d.device_id=p_device_id AND d.status='active'
  ) THEN RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED'; END IF;

  SELECT * INTO v_product FROM public.count_products
  WHERE id=p_product_id AND project_id=v_session.project_id AND is_active;
  IF NOT FOUND THEN RAISE EXCEPTION 'PRODUCT_NOT_ACTIVE_IN_PROJECT'; END IF;
  IF NOT (
    v_product.base_unit=v_unit OR EXISTS(
      SELECT 1 FROM jsonb_array_elements(
        CASE WHEN jsonb_typeof(v_product.units)='array' THEN v_product.units ELSE '[]'::jsonb END
      ) AS u(value)
      WHERE coalesce(u.value->>'name',u.value#>>'{}')=v_unit
    )
  ) THEN RAISE EXCEPTION 'UNIT_NOT_ALLOWED_FOR_PRODUCT'; END IF;

  IF NOT EXISTS(
    SELECT 1 FROM public.count_locations
    WHERE id=p_location_id AND project_id=v_session.project_id
  ) THEN RAISE EXCEPTION 'LOCATION_NOT_IN_PROJECT'; END IF;
  IF NOT counting_private.member_has_location_assignment(p_session_id,v_member.id,p_location_id) THEN
    RAISE EXCEPTION 'LOCATION_NOT_ASSIGNED';
  END IF;

  INSERT INTO public.count_entries(
    session_id,project_id,product_id,location_id,member_id,client_event_id,
    quantity,unit,scan_code,device_id,note
  ) VALUES(
    p_session_id,v_session.project_id,p_product_id,p_location_id,v_member.id,p_client_event_id,
    p_quantity,v_unit,p_scan_code,p_device_id,p_note
  )
  ON CONFLICT(session_id,client_event_id) DO NOTHING
  RETURNING * INTO v_entry;

  IF v_entry.id IS NULL THEN
    SELECT * INTO v_entry FROM public.count_entries
    WHERE session_id=p_session_id AND client_event_id=p_client_event_id;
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

REVOKE ALL ON FUNCTION public.count_record_entry(uuid,uuid,uuid,numeric,text,uuid,text,text,text)
  FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.count_record_entry(uuid,uuid,uuid,numeric,text,uuid,text,text,text)
  TO authenticated;

CREATE OR REPLACE FUNCTION public.count_get_counter_cart_totals(p_session_id uuid,p_device_id text)
RETURNS TABLE(unit text,entry_count bigint,quantity_total numeric)
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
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
  WHERE m.project_id=v_project_id AND m.user_id=(SELECT auth.uid())
    AND m.status='active'
    AND counting_private.is_countflow_account_active(m.user_id)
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
  GROUP BY p.base_unit
  ORDER BY p.base_unit;
END;
$function$;

REVOKE ALL ON FUNCTION public.count_get_counter_cart_totals(uuid,text)
  FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.count_get_counter_cart_totals(uuid,text) TO authenticated;
COMMENT ON FUNCTION public.count_get_counter_cart_totals(uuid,text)
  IS 'Counter unit totals are scoped to assigned location subtrees and include completed read-only sessions.';

CREATE OR REPLACE FUNCTION public.count_get_counter_cart_page(
  p_session_id uuid,p_device_id text,p_after_location_order_key text DEFAULT NULL::text,
  p_after_counted_at timestamp with time zone DEFAULT NULL::timestamp with time zone,
  p_after_entry_id uuid DEFAULT NULL::uuid,p_limit integer DEFAULT 40
)
RETURNS TABLE(
  id uuid,quantity numeric,unit text,scan_code text,counted_at timestamp with time zone,
  product_id uuid,location_id uuid,location_order_key text
)
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path TO ''
AS $function$
DECLARE v_project_id uuid;v_member_id uuid;v_session_status text;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF p_session_id IS NULL OR nullif(btrim(p_device_id),'') IS NULL THEN RAISE EXCEPTION 'INVALID_COUNTER_CART_SCOPE'; END IF;
  IF (p_after_location_order_key IS NULL) <>
     (p_after_counted_at IS NULL AND p_after_entry_id IS NULL) THEN RAISE EXCEPTION 'INVALID_COUNTER_CART_CURSOR'; END IF;
  IF (p_after_counted_at IS NULL) <> (p_after_entry_id IS NULL) THEN RAISE EXCEPTION 'INVALID_COUNTER_CART_CURSOR'; END IF;

  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions s WHERE s.id=p_session_id;
  IF NOT FOUND OR v_session_status NOT IN ('active','paused','review','completed') THEN RAISE EXCEPTION 'COUNTER_CART_SESSION_NOT_AVAILABLE'; END IF;

  SELECT m.id INTO v_member_id
  FROM public.count_members m
  WHERE m.project_id=v_project_id AND m.user_id=(SELECT auth.uid())
    AND m.status='active'
    AND counting_private.is_countflow_account_active(m.user_id)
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
$function$;

REVOKE ALL ON FUNCTION public.count_get_counter_cart_page(uuid,text,text,timestamp with time zone,uuid,integer)
  FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.count_get_counter_cart_page(uuid,text,text,timestamp with time zone,uuid,integer)
  TO authenticated;
COMMENT ON FUNCTION public.count_get_counter_cart_page(uuid,text,text,timestamp with time zone,uuid,integer)
  IS 'Counter history pages are scoped to assigned location subtrees; completed sessions remain read-only and available after device revocation.';

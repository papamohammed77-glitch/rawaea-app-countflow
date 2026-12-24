-- LVE-829: assignment-required counter access and globally ordered history pages.
CREATE OR REPLACE FUNCTION public.count_get_assignment_scope(p_session_id uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path TO ''
AS $function$
DECLARE v_project uuid;v_member uuid;v_all boolean;v_ids jsonb;
BEGIN
 IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';END IF;
 SELECT s.project_id INTO v_project FROM public.count_sessions s WHERE s.id=p_session_id;
 IF v_project IS NULL THEN RAISE EXCEPTION 'SESSION_NOT_FOUND';END IF;
 SELECT m.id INTO v_member FROM public.count_members m WHERE m.project_id=v_project AND m.user_id=(SELECT auth.uid()) AND m.status='active' AND counting_private.has_project_permission(m.project_id,'count.entry.create') ORDER BY m.created_at,m.id LIMIT 1;
 IF v_member IS NULL THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_assignments a WHERE a.session_id=p_session_id AND a.member_id=v_member AND a.status IN ('assigned','active')) THEN RAISE EXCEPTION 'ASSIGNMENT_REQUIRED';END IF;
 SELECT EXISTS(SELECT 1 FROM public.count_assignments a WHERE a.session_id=p_session_id AND a.member_id=v_member AND a.location_id IS NULL AND a.status IN ('assigned','active')) INTO v_all;
 SELECT coalesce(jsonb_agg(a.location_id ORDER BY a.location_id),'[]'::jsonb) INTO v_ids FROM public.count_assignments a WHERE a.session_id=p_session_id AND a.member_id=v_member AND a.location_id IS NOT NULL AND a.status IN ('assigned','active');
 RETURN jsonb_build_object('has_assignments',true,'all_locations',v_all,'location_ids',v_ids);
END;$function$;
REVOKE ALL ON FUNCTION public.count_get_assignment_scope(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.count_get_assignment_scope(uuid) TO authenticated;

DROP POLICY IF EXISTS count_sessions_read ON public.count_sessions;
CREATE POLICY count_sessions_read ON public.count_sessions FOR SELECT TO authenticated USING (
 counting_private.is_platform_owner()
 OR counting_private.has_project_permission(project_id,'operation.read')
 OR counting_private.has_project_permission(project_id,'operation.manage')
 OR counting_private.has_project_permission(project_id,'team.read')
 OR counting_private.has_project_permission(project_id,'team.manage')
 OR counting_private.has_project_permission(project_id,'control.read')
 OR EXISTS(SELECT 1 FROM public.count_members m JOIN public.count_assignments a ON a.member_id=m.id AND a.project_id=m.project_id AND a.session_id=count_sessions.id
  WHERE m.project_id=count_sessions.project_id AND m.user_id=(SELECT auth.uid()) AND m.status='active' AND a.status IN ('assigned','active','done') AND counting_private.has_project_permission(m.project_id,'count.entry.create'))
);

DROP POLICY IF EXISTS count_entries_read ON public.count_entries;
CREATE POLICY count_entries_read ON public.count_entries FOR SELECT TO authenticated USING (
 counting_private.is_platform_owner()
 OR EXISTS(SELECT 1 FROM public.count_members m WHERE m.id=count_entries.member_id AND m.project_id=count_entries.project_id AND NOT counting_private.is_platform_owner_actor(m.user_id)
  AND (counting_private.is_supervisor(count_entries.project_id) OR counting_private.is_auditor(count_entries.project_id)
   OR (m.user_id=(SELECT auth.uid()) AND m.status='active' AND EXISTS(SELECT 1 FROM public.count_assignments a WHERE a.session_id=count_entries.session_id AND a.member_id=m.id AND a.status IN ('assigned','active','done')))))
);

DROP POLICY IF EXISTS count_entries_insert ON public.count_entries;
CREATE POLICY count_entries_insert ON public.count_entries FOR INSERT TO authenticated WITH CHECK (
 quantity>=0 AND quantity<=999999999 AND client_event_id IS NOT NULL AND NULLIF(btrim(device_id),'') IS NOT NULL
 AND counted_at >= now()-interval '5 minutes' AND counted_at <= now()+interval '1 minute'
 AND revision=1 AND count_round=1 AND supersedes_id IS NULL AND recount_task_id IS NULL AND location_id IS NOT NULL
 AND counting_private.has_project_permission(project_id,'count.entry.create')
 AND EXISTS(SELECT 1 FROM public.count_sessions s WHERE s.id=count_entries.session_id AND s.project_id=count_entries.project_id AND s.status='active')
 AND EXISTS(SELECT 1 FROM public.count_members m WHERE m.id=count_entries.member_id AND m.project_id=count_entries.project_id AND m.user_id=(SELECT auth.uid()) AND m.status='active')
 AND EXISTS(SELECT 1 FROM public.count_products p WHERE p.id=count_entries.product_id AND p.project_id=count_entries.project_id AND p.is_active
  AND (p.base_unit=count_entries.unit OR EXISTS(SELECT 1 FROM jsonb_array_elements(CASE WHEN jsonb_typeof(p.units)='array' THEN p.units ELSE '[]'::jsonb END) u(value) WHERE coalesce(u.value->>'name',u.value#>>'{}')=count_entries.unit)))
 AND EXISTS(SELECT 1 FROM public.count_locations l WHERE l.id=count_entries.location_id AND l.project_id=count_entries.project_id)
 AND EXISTS(SELECT 1 FROM public.count_devices d WHERE d.project_id=count_entries.project_id AND d.member_id=count_entries.member_id AND d.device_id=count_entries.device_id AND d.status='active')
 AND counting_private.member_has_location_assignment(session_id,member_id,location_id)
);

CREATE OR REPLACE FUNCTION public.count_record_entry(p_session_id uuid,p_product_id uuid,p_location_id uuid,p_quantity numeric,p_unit text,p_client_event_id uuid,p_scan_code text DEFAULT NULL::text,p_device_id text DEFAULT NULL::text,p_note text DEFAULT NULL::text)
RETURNS public.count_entries LANGUAGE plpgsql SET search_path TO ''
AS $function$
DECLARE v_session public.count_sessions;v_member public.count_members;v_product public.count_products;v_entry public.count_entries;v_unit text:=coalesce(nullif(trim(p_unit),''),'وحدة');
BEGIN
 SELECT * INTO v_session FROM public.count_sessions WHERE id=p_session_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND';END IF;
 SELECT * INTO v_member FROM public.count_members WHERE project_id=v_session.project_id AND user_id=(SELECT auth.uid()) AND status='active' AND counting_private.has_project_permission(project_id,'count.entry.create') ORDER BY created_at,id LIMIT 1;
 IF NOT FOUND THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE';END IF;
 IF p_client_event_id IS NULL THEN RAISE EXCEPTION 'CLIENT_EVENT_ID_REQUIRED';END IF;
 SELECT * INTO v_entry FROM public.count_entries WHERE session_id=p_session_id AND client_event_id=p_client_event_id;
 IF FOUND THEN
  IF v_entry.member_id<>v_member.id OR v_entry.product_id<>p_product_id OR v_entry.location_id IS DISTINCT FROM p_location_id OR v_entry.quantity<>p_quantity OR v_entry.unit<>v_unit THEN RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';END IF;
  RETURN v_entry;
 END IF;
 IF v_session.status<>'active' THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE';END IF;
 IF p_quantity IS NULL OR p_quantity<0 OR p_quantity>999999999 THEN RAISE EXCEPTION 'INVALID_QUANTITY';END IF;
 IF p_location_id IS NULL THEN RAISE EXCEPTION 'LOCATION_REQUIRED';END IF;
 IF nullif(btrim(p_device_id),'') IS NULL OR NOT EXISTS(SELECT 1 FROM public.count_devices d WHERE d.project_id=v_session.project_id AND d.member_id=v_member.id AND d.device_id=p_device_id AND d.status='active') THEN RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED';END IF;
 SELECT * INTO v_product FROM public.count_products WHERE id=p_product_id AND project_id=v_session.project_id AND is_active;
 IF NOT FOUND THEN RAISE EXCEPTION 'PRODUCT_NOT_ACTIVE_IN_PROJECT';END IF;
 IF NOT(v_product.base_unit=v_unit OR EXISTS(SELECT 1 FROM jsonb_array_elements(CASE WHEN jsonb_typeof(v_product.units)='array' THEN v_product.units ELSE '[]'::jsonb END) u(value) WHERE coalesce(u.value->>'name',u.value#>>'{}')=v_unit)) THEN RAISE EXCEPTION 'UNIT_NOT_ALLOWED_FOR_PRODUCT';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_locations WHERE id=p_location_id AND project_id=v_session.project_id) THEN RAISE EXCEPTION 'LOCATION_NOT_IN_PROJECT';END IF;
 IF NOT counting_private.member_has_location_assignment(p_session_id,v_member.id,p_location_id) THEN RAISE EXCEPTION 'LOCATION_NOT_ASSIGNED';END IF;
 INSERT INTO public.count_entries(session_id,project_id,product_id,location_id,member_id,client_event_id,quantity,unit,scan_code,device_id,note)
 VALUES(p_session_id,v_session.project_id,p_product_id,p_location_id,v_member.id,p_client_event_id,p_quantity,v_unit,p_scan_code,p_device_id,p_note)
 ON CONFLICT(session_id,client_event_id) DO NOTHING RETURNING * INTO v_entry;
 IF v_entry.id IS NULL THEN SELECT * INTO v_entry FROM public.count_entries WHERE session_id=p_session_id AND client_event_id=p_client_event_id;
  IF v_entry.member_id<>v_member.id OR v_entry.product_id<>p_product_id OR v_entry.location_id IS DISTINCT FROM p_location_id OR v_entry.quantity<>p_quantity OR v_entry.unit<>v_unit THEN RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';END IF;END IF;
 RETURN v_entry;
END;$function$;
REVOKE ALL ON FUNCTION public.count_record_entry(uuid,uuid,uuid,numeric,text,uuid,text,text,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.count_record_entry(uuid,uuid,uuid,numeric,text,uuid,text,text,text) TO authenticated;

CREATE OR REPLACE FUNCTION counting_private.count_get_counter_expected_balance_impl(p_session_id uuid,p_product_id uuid,p_location_id uuid,p_device_id text)
RETURNS TABLE(expected_quantity numeric,unit text) LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE v_project_id uuid;v_session_status text;v_show_expected boolean;v_member_id uuid;
BEGIN
 IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';END IF;
 IF p_session_id IS NULL OR p_product_id IS NULL OR p_location_id IS NULL OR nullif(btrim(p_device_id),'') IS NULL THEN RAISE EXCEPTION 'INVALID_EXPECTED_BALANCE_SCOPE';END IF;
 SELECT s.project_id,s.status,s.show_expected_quantity INTO v_project_id,v_session_status,v_show_expected FROM public.count_sessions s WHERE s.id=p_session_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND';END IF;
 IF v_session_status<>'active' THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE';END IF;
 IF coalesce(v_show_expected,false) IS NOT TRUE THEN RETURN;END IF;
 SELECT m.id INTO v_member_id FROM public.count_members m WHERE m.project_id=v_project_id AND m.user_id=(SELECT auth.uid()) AND m.status='active' AND counting_private.has_project_permission(m.project_id,'count.entry.create') ORDER BY m.created_at,m.id LIMIT 1;
 IF v_member_id IS NULL THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_devices d WHERE d.project_id=v_project_id AND d.member_id=v_member_id AND d.device_id=p_device_id AND d.status='active') THEN RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_products p WHERE p.id=p_product_id AND p.project_id=v_project_id AND p.is_active IS TRUE) THEN RAISE EXCEPTION 'PRODUCT_NOT_ACTIVE_IN_PROJECT';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_locations l WHERE l.id=p_location_id AND l.project_id=v_project_id) THEN RAISE EXCEPTION 'LOCATION_NOT_IN_PROJECT';END IF;
 IF NOT counting_private.member_has_location_assignment(p_session_id,v_member_id,p_location_id) THEN RAISE EXCEPTION 'LOCATION_NOT_ASSIGNED';END IF;
 RETURN QUERY SELECT b.expected_quantity,b.unit FROM public.count_expected_balances b WHERE b.session_id=p_session_id AND b.project_id=v_project_id AND b.product_id=p_product_id AND b.location_id=p_location_id LIMIT 1;
END;$function$;

CREATE OR REPLACE FUNCTION public.count_get_counter_cart_totals(p_session_id uuid,p_device_id text)
RETURNS TABLE(unit text,entry_count bigint,quantity_total numeric) LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path TO ''
AS $function$
DECLARE v_project_id uuid;v_member_id uuid;v_session_status text;
BEGIN
 IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';END IF;
 IF p_session_id IS NULL OR nullif(btrim(p_device_id),'') IS NULL THEN RAISE EXCEPTION 'INVALID_COUNTER_CART_SCOPE';END IF;
 SELECT s.project_id,s.status INTO v_project_id,v_session_status FROM public.count_sessions s WHERE s.id=p_session_id;
 IF NOT FOUND OR v_session_status NOT IN ('active','paused','review') THEN RAISE EXCEPTION 'COUNTER_CART_SESSION_NOT_AVAILABLE';END IF;
 SELECT m.id INTO v_member_id FROM public.count_members m WHERE m.project_id=v_project_id AND m.user_id=(SELECT auth.uid()) AND m.status='active' AND counting_private.has_project_permission(m.project_id,'count.entry.create') ORDER BY m.created_at,m.id LIMIT 1;
 IF v_member_id IS NULL THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_devices d WHERE d.project_id=v_project_id AND d.member_id=v_member_id AND d.device_id=p_device_id AND d.status='active') THEN RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_assignments a WHERE a.session_id=p_session_id AND a.member_id=v_member_id AND a.status IN ('assigned','active','done')) THEN RAISE EXCEPTION 'ASSIGNMENT_REQUIRED';END IF;
 RETURN QUERY SELECT p.base_unit,count(*)::bigint,coalesce(sum(e.base_quantity),0)::numeric FROM public.count_entries e JOIN public.count_products p ON p.id=e.product_id AND p.project_id=e.project_id WHERE e.session_id=p_session_id AND e.project_id=v_project_id AND e.member_id=v_member_id GROUP BY p.base_unit ORDER BY p.base_unit;
END;$function$;

CREATE OR REPLACE FUNCTION public.count_get_counter_cart_page(p_session_id uuid,p_device_id text,p_after_location_order_key text DEFAULT NULL,p_after_counted_at timestamptz DEFAULT NULL,p_after_entry_id uuid DEFAULT NULL,p_limit integer DEFAULT 40)
RETURNS TABLE(id uuid,quantity numeric,unit text,scan_code text,counted_at timestamptz,product_id uuid,location_id uuid,location_order_key text)
LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path TO ''
AS $function$
DECLARE v_project_id uuid;v_member_id uuid;v_session_status text;
BEGIN
 IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';END IF;
 IF p_session_id IS NULL OR nullif(btrim(p_device_id),'') IS NULL THEN RAISE EXCEPTION 'INVALID_COUNTER_CART_SCOPE';END IF;
 IF (p_after_location_order_key IS NULL)<>(p_after_counted_at IS NULL AND p_after_entry_id IS NULL) OR (p_after_counted_at IS NULL)<>(p_after_entry_id IS NULL) THEN RAISE EXCEPTION 'INVALID_COUNTER_CART_CURSOR';END IF;
 SELECT s.project_id,s.status INTO v_project_id,v_session_status FROM public.count_sessions s WHERE s.id=p_session_id;
 IF NOT FOUND OR v_session_status NOT IN ('active','paused','review') THEN RAISE EXCEPTION 'COUNTER_CART_SESSION_NOT_AVAILABLE';END IF;
 SELECT m.id INTO v_member_id FROM public.count_members m WHERE m.project_id=v_project_id AND m.user_id=(SELECT auth.uid()) AND m.status='active' AND counting_private.has_project_permission(m.project_id,'count.entry.create') ORDER BY m.created_at,m.id LIMIT 1;
 IF v_member_id IS NULL THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_devices d WHERE d.project_id=v_project_id AND d.member_id=v_member_id AND d.device_id=p_device_id AND d.status='active') THEN RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.count_assignments a WHERE a.session_id=p_session_id AND a.member_id=v_member_id AND a.status IN ('assigned','active','done')) THEN RAISE EXCEPTION 'ASSIGNMENT_REQUIRED';END IF;
 RETURN QUERY WITH RECURSIVE location_chain AS (
  SELECT l.id AS leaf_id,l.parent_id,ARRAY[l.id]::uuid[] AS visited,1 AS depth,lpad((coalesce(l.sort_order,0)::bigint+2147483648)::text,10,'0')||':'||lower(coalesce(l.code,''))||':'||l.id::text AS path_segment
  FROM public.count_locations l WHERE l.project_id=v_project_id AND EXISTS(SELECT 1 FROM public.count_entries e WHERE e.session_id=p_session_id AND e.member_id=v_member_id AND e.location_id=l.id)
  UNION ALL
  SELECT lc.leaf_id,parent.parent_id,lc.visited||parent.id,lc.depth+1,lpad((coalesce(parent.sort_order,0)::bigint+2147483648)::text,10,'0')||':'||lower(coalesce(parent.code,''))||':'||parent.id::text
  FROM location_chain lc JOIN public.count_locations parent ON parent.id=lc.parent_id AND parent.project_id=v_project_id WHERE NOT parent.id=ANY(lc.visited)
 ),location_paths AS(SELECT leaf_id,string_agg(path_segment,'/' ORDER BY depth DESC) order_key FROM location_chain GROUP BY leaf_id),
 scoped AS(SELECT e.id,e.quantity,e.unit,e.scan_code,e.counted_at,e.product_id,e.location_id,coalesce(lp.order_key,'~~~~~~~~') order_key FROM public.count_entries e LEFT JOIN location_paths lp ON lp.leaf_id=e.location_id WHERE e.session_id=p_session_id AND e.project_id=v_project_id AND e.member_id=v_member_id)
 SELECT s.id,s.quantity,s.unit,s.scan_code,s.counted_at,s.product_id,s.location_id,s.order_key FROM scoped s
 WHERE p_after_location_order_key IS NULL OR s.order_key>p_after_location_order_key OR(s.order_key=p_after_location_order_key AND(s.counted_at,s.id)<(p_after_counted_at,p_after_entry_id))
 ORDER BY s.order_key ASC,s.counted_at DESC,s.id DESC LIMIT greatest(1,least(coalesce(p_limit,40),100));
END;$function$;
REVOKE ALL ON FUNCTION public.count_get_counter_cart_totals(uuid,text) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.count_get_counter_cart_totals(uuid,text) TO authenticated;
REVOKE ALL ON FUNCTION public.count_get_counter_cart_page(uuid,text,text,timestamptz,uuid,integer) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.count_get_counter_cart_page(uuid,text,text,timestamptz,uuid,integer) TO authenticated;
COMMENT ON FUNCTION public.count_get_assignment_scope(uuid) IS 'Returns active Counter member assignment only; absence raises ASSIGNMENT_REQUIRED. NULL location is explicit all-locations grant.';
COMMENT ON FUNCTION public.count_get_counter_cart_page(uuid,text,text,timestamptz,uuid,integer) IS 'Read-only Counter history page ordered by complete location hierarchy, then newest entry; stable keyset cursor; distinct entries remain per location.';

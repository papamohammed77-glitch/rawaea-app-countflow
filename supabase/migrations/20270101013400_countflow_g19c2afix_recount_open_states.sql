-- Ordinary recount entries follow the same four-state counting contract.
-- Reconciliation/correction workflows remain separate and retain their existing gates.
CREATE OR REPLACE FUNCTION counting_private.record_recount_entry(
 p_task_id uuid,
 p_quantity numeric,
 p_unit text,
 p_client_event_id uuid,
 p_scan_code text DEFAULT NULL::text,
 p_device_id text DEFAULT NULL::text,
 p_note text DEFAULT NULL::text
)
RETURNS public.count_entries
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
   AND status='active' AND counting_private.is_my_countflow_account_active()
   AND counting_private.has_project_permission(project_id,'count.entry.create');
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
 IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
 IF v_session.status='completed' THEN RAISE EXCEPTION 'SESSION_COMPLETED'; END IF;
 IF v_session.status='cancelled' THEN RAISE EXCEPTION 'SESSION_CANCELLED'; END IF;
 IF v_session.status NOT IN ('planned','active','paused','review') THEN
  RAISE EXCEPTION 'SESSION_NOT_COUNTABLE';
 END IF;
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

-- Re-aggregate cart quantities by each product's base UoM.
-- Summing entered unit labels is invalid when two products use different conversion factors for the same label.
CREATE OR REPLACE FUNCTION public.count_get_counter_cart_totals(
  p_session_id uuid,
  p_device_id text
)
RETURNS TABLE(unit text, entry_count bigint, quantity_total numeric)
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $function$
DECLARE
  v_project_id uuid;
  v_member_id uuid;
  v_session_status text;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;
  IF p_session_id IS NULL OR nullif(btrim(p_device_id), '') IS NULL THEN
    RAISE EXCEPTION 'INVALID_COUNTER_CART_SCOPE';
  END IF;
  SELECT s.project_id, s.status INTO v_project_id, v_session_status
  FROM public.count_sessions AS s
  WHERE s.id = p_session_id;
  IF NOT FOUND OR v_session_status NOT IN ('active', 'paused', 'review') THEN
    RAISE EXCEPTION 'COUNTER_CART_SESSION_NOT_AVAILABLE';
  END IF;
  SELECT m.id INTO v_member_id
  FROM public.count_members AS m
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
    SELECT 1 FROM public.count_devices AS d
    WHERE d.project_id = v_project_id
      AND d.member_id = v_member_id
      AND d.device_id = p_device_id
      AND d.status = 'active'
  ) THEN
    RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED';
  END IF;
  RETURN QUERY
  SELECT p.base_unit, count(*)::bigint, coalesce(sum(e.base_quantity), 0)::numeric
  FROM public.count_entries AS e
  JOIN public.count_products AS p
    ON p.id = e.product_id
   AND p.project_id = e.project_id
  WHERE e.session_id = p_session_id
    AND e.project_id = v_project_id
    AND e.member_id = v_member_id
  GROUP BY p.base_unit
  ORDER BY p.base_unit;
END;
$function$;

REVOKE ALL ON FUNCTION public.count_get_counter_cart_totals(uuid, text)
  FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.count_get_counter_cart_totals(uuid, text)
  TO authenticated;

COMMENT ON FUNCTION public.count_get_counter_cart_totals(uuid, text)
  IS 'SECURITY INVOKER whole-session aggregate for the authenticated active Counter member and approved device. Groups server-generated base_quantity by product base_unit; count_entries and count_products RLS remain enforced. Does not sum potentially incompatible entered UoM labels.';

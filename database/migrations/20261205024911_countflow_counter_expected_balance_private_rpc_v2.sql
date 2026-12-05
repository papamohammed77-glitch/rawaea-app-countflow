-- Keep the only elevated read implementation in CountFlow's private schema.
-- The exposed public RPC is SECURITY INVOKER and delegates to this tightly scoped helper.
CREATE OR REPLACE FUNCTION counting_private.count_get_counter_expected_balance_impl(
  p_session_id uuid,
  p_product_id uuid,
  p_location_id uuid,
  p_device_id text
)
RETURNS TABLE(expected_quantity numeric, unit text)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_show_expected boolean;
  v_member_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  IF p_session_id IS NULL OR p_product_id IS NULL OR p_location_id IS NULL
     OR nullif(btrim(p_device_id), '') IS NULL THEN
    RAISE EXCEPTION 'INVALID_EXPECTED_BALANCE_SCOPE';
  END IF;

  SELECT s.project_id, s.status, s.show_expected_quantity
    INTO v_project_id, v_session_status, v_show_expected
  FROM public.count_sessions AS s
  WHERE s.id = p_session_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;

  IF v_session_status <> 'active' THEN
    RAISE EXCEPTION 'SESSION_NOT_ACTIVE';
  END IF;

  IF coalesce(v_show_expected, false) IS NOT TRUE THEN
    RETURN;
  END IF;

  SELECT m.id
    INTO v_member_id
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
    SELECT 1
    FROM public.count_devices AS d
    WHERE d.project_id = v_project_id
      AND d.member_id = v_member_id
      AND d.device_id = p_device_id
      AND d.status = 'active'
  ) THEN
    RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.count_products AS p
    WHERE p.id = p_product_id
      AND p.project_id = v_project_id
      AND p.is_active IS TRUE
  ) THEN
    RAISE EXCEPTION 'PRODUCT_NOT_ACTIVE_IN_PROJECT';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.count_locations AS l
    WHERE l.id = p_location_id
      AND l.project_id = v_project_id
  ) THEN
    RAISE EXCEPTION 'LOCATION_NOT_IN_PROJECT';
  END IF;

  IF counting_private.session_has_assignments(p_session_id)
     AND NOT counting_private.member_has_location_assignment(
       p_session_id, v_member_id, p_location_id
     ) THEN
    RAISE EXCEPTION 'LOCATION_NOT_ASSIGNED';
  END IF;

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

REVOKE ALL ON FUNCTION counting_private.count_get_counter_expected_balance_impl(uuid, uuid, uuid, text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION counting_private.count_get_counter_expected_balance_impl(uuid, uuid, uuid, text)
  TO authenticated;

CREATE OR REPLACE FUNCTION public.count_get_counter_expected_balance(
  p_session_id uuid,
  p_product_id uuid,
  p_location_id uuid,
  p_device_id text
)
RETURNS TABLE(expected_quantity numeric, unit text)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $function$
  SELECT scoped.expected_quantity, scoped.unit
  FROM counting_private.count_get_counter_expected_balance_impl(
    p_session_id, p_product_id, p_location_id, p_device_id
  ) AS scoped;
$function$;

REVOKE ALL ON FUNCTION public.count_get_counter_expected_balance(uuid, uuid, uuid, text)
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_get_counter_expected_balance(uuid, uuid, uuid, text)
  TO authenticated;

COMMENT ON FUNCTION counting_private.count_get_counter_expected_balance_impl(uuid, uuid, uuid, text)
  IS 'Private SECURITY DEFINER implementation: validates authenticated counter membership, active device, active session disclosure flag, project product and assigned location before returning one expected balance.';
COMMENT ON FUNCTION public.count_get_counter_expected_balance(uuid, uuid, uuid, text)
  IS 'SECURITY INVOKER Counter RPC. Delegates to a private, scope-validated SECURITY DEFINER implementation.';

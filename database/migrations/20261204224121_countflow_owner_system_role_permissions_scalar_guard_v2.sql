-- Correct the composite-row assignment used by the initial version.
-- The scalar columns below are the live, verified implementation.

CREATE OR REPLACE FUNCTION public.count_update_system_role_permissions(
  p_role_id uuid,
  p_permission_codes text[]
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_role_client_id uuid;
  v_role_is_system boolean;
  v_role_is_active boolean;
  v_role_scope text;
  v_codes text[] := coalesce(p_permission_codes, ARRAY[]::text[]);
  v_invalid text[];
  v_count integer;
BEGIN
  IF (SELECT auth.uid()) IS NULL OR NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED' USING ERRCODE = '42501';
  END IF;

  SELECT r.client_id, r.is_system, r.is_active, r.scope
    INTO v_role_client_id, v_role_is_system, v_role_is_active, v_role_scope
  FROM public.count_roles r
  WHERE r.id = p_role_id
  FOR UPDATE;

  IF NOT FOUND
     OR v_role_client_id IS NOT NULL
     OR v_role_is_system IS DISTINCT FROM true
     OR v_role_is_active IS DISTINCT FROM true
     OR v_role_scope IS DISTINCT FROM 'project' THEN
    RAISE EXCEPTION 'SYSTEM_PROJECT_ROLE_NOT_FOUND_OR_NOT_EDITABLE'
      USING ERRCODE = '42501';
  END IF;

  SELECT array_agg(x.code ORDER BY x.code)
    INTO v_invalid
  FROM (SELECT DISTINCT unnest(v_codes) AS code) x
  LEFT JOIN public.count_permissions p ON p.code = x.code
  WHERE p.code IS NULL OR p.scope IS DISTINCT FROM 'project';

  IF v_invalid IS NOT NULL THEN
    RAISE EXCEPTION 'INVALID_SYSTEM_ROLE_PERMISSIONS:%',
      array_to_string(v_invalid, ',')
      USING ERRCODE = '22023';
  END IF;

  IF 'app.counter.access' = ANY(v_codes)
     AND NOT 'count.entry.create' = ANY(v_codes) THEN
    RAISE EXCEPTION 'APP_COUNTER_REQUIRES_COUNT_ENTRY_CREATE';
  END IF;

  IF 'app.supervisor.access' = ANY(v_codes)
     AND (
       NOT 'team.manage' = ANY(v_codes)
       OR NOT ('operation.read' = ANY(v_codes) OR 'operation.manage' = ANY(v_codes))
     ) THEN
    RAISE EXCEPTION 'APP_SUPERVISOR_REQUIRES_TEAM_AND_OPERATION_ACCESS';
  END IF;

  IF 'app.monitoring.access' = ANY(v_codes)
     AND NOT 'control.read' = ANY(v_codes) THEN
    RAISE EXCEPTION 'APP_MONITORING_REQUIRES_CONTROL_READ';
  END IF;

  IF 'app.admin.access' = ANY(v_codes)
     AND NOT (
       'operation.read' = ANY(v_codes)
       OR 'operation.manage' = ANY(v_codes)
       OR 'team.read' = ANY(v_codes)
       OR 'team.manage' = ANY(v_codes)
       OR 'control.read' = ANY(v_codes)
     ) THEN
    RAISE EXCEPTION 'APP_ADMIN_REQUIRES_SCREEN_PERMISSION';
  END IF;

  DELETE FROM public.count_role_permissions
  WHERE role_id = p_role_id;

  INSERT INTO public.count_role_permissions (role_id, permission_code)
  SELECT p_role_id, x.code
  FROM (SELECT DISTINCT unnest(v_codes) AS code) x
  ORDER BY x.code;

  GET DIAGNOSTICS v_count = ROW_COUNT;

  UPDATE public.count_roles
  SET updated_by = (SELECT auth.uid()),
      updated_at = now()
  WHERE id = p_role_id
    AND client_id IS NULL
    AND is_system = true
    AND is_active = true
    AND scope = 'project';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'SYSTEM_PROJECT_ROLE_UPDATE_NOT_CONFIRMED';
  END IF;

  RETURN jsonb_build_object(
    'role_id', p_role_id,
    'permission_count', v_count,
    'scope', 'system_project',
    'updated', true
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.count_update_system_role_permissions(uuid, text[])
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_update_system_role_permissions(uuid, text[])
  TO authenticated, service_role;

COMMENT ON FUNCTION public.count_update_system_role_permissions(uuid, text[])
  IS 'Owner-only atomic permission editor for global CountFlow system project roles. Client roles and role identity metadata are never editable through this RPC.';

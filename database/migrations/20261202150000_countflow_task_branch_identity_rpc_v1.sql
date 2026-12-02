-- Branch identity RPC: bind a task to the selected branch UUID, not a stale/free-text name.
-- v2 remains available for older clients; v3 is the current Admin contract.
CREATE OR REPLACE FUNCTION public.count_create_task_for_client_v3(
  p_client_id uuid,
  p_name text,
  p_branch_location_id uuid,
  p_planned_start_at timestamptz,
  p_team_ids uuid[],
  p_member_ids uuid[],
  p_operation_code text,
  p_operation_type text,
  p_planned_end_at timestamptz,
  p_timezone text,
  p_priority smallint,
  p_counting_mode text,
  p_show_expected_quantity boolean,
  p_capture_images boolean,
  p_require_images boolean,
  p_allow_unknown_products boolean,
  p_instructions text,
  p_site_location_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $function$
DECLARE
  v_workspace jsonb;
  v_project_id uuid;
  v_branch_name text;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  v_workspace := public.count_ensure_client_workspace(p_client_id);
  v_project_id := (v_workspace->>'project_id')::uuid;

  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'CLIENT_WORKSPACE_NOT_FOUND';
  END IF;

  SELECT l.name
  INTO v_branch_name
  FROM public.count_locations l
  WHERE l.id = p_branch_location_id
    AND l.project_id = v_project_id
    AND l.location_type = 'branch'
  FOR SHARE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'BRANCH_NOT_FOUND_OR_NOT_IN_CLIENT';
  END IF;

  RETURN public.count_create_task_for_client_v2(
    p_client_id,
    p_name,
    v_branch_name,
    p_planned_start_at,
    p_team_ids,
    p_member_ids,
    p_operation_code,
    p_operation_type,
    p_planned_end_at,
    p_timezone,
    p_priority,
    p_counting_mode,
    p_show_expected_quantity,
    p_capture_images,
    p_require_images,
    p_allow_unknown_products,
    p_instructions,
    p_site_location_id
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.count_create_task_for_client_v3(
  uuid,text,uuid,timestamptz,uuid[],uuid[],text,text,timestamptz,text,
  smallint,text,boolean,boolean,boolean,boolean,text,uuid
) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_create_task_for_client_v3(
  uuid,text,uuid,timestamptz,uuid[],uuid[],text,text,timestamptz,text,
  smallint,text,boolean,boolean,boolean,boolean,text,uuid
) TO authenticated;

COMMENT ON FUNCTION public.count_create_task_for_client_v3(
  uuid,text,uuid,timestamptz,uuid[],uuid[],text,text,timestamptz,text,
  smallint,text,boolean,boolean,boolean,boolean,text,uuid
) IS
  'Creates a client task using a registered branch UUID and optional direct-child site UUID; prevents stale-name and cross-client branch binding.';

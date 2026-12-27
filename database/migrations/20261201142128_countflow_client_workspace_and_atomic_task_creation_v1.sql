-- Reconstructed exact live contract for migration 20261201142128.
-- Creates one stable workspace per client and a transactionally-created first task/branch/team assignment.

CREATE OR REPLACE FUNCTION public.count_ensure_client_workspace(p_client_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_client public.count_clients;
  v_project public.count_projects;
  v_project_count integer;
  v_base_code text;
  v_project_code text;
  v_suffix integer := 1;
  v_created boolean := false;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT c.* INTO v_client
  FROM public.count_clients c
  WHERE c.id = p_client_id
    AND c.status = 'active'
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'CLIENT_NOT_FOUND_OR_INACTIVE';
  END IF;

  IF NOT (
    counting_private.is_platform_owner()
    OR counting_private.has_client_permission(p_client_id, 'project.create')
  ) THEN
    RAISE EXCEPTION 'CLIENT_PROJECT_CREATE_PERMISSION_REQUIRED';
  END IF;

  -- Preserve an existing deterministic workspace; otherwise reuse a sole legacy project.
  v_base_code := left(
    'CF-CLIENT-' || upper(regexp_replace(coalesce(v_client.code, 'CLIENT'), '[^A-Z0-9_-]', '', 'g')),
    40
  );

  SELECT count(*)::integer INTO v_project_count
  FROM public.count_projects p
  WHERE p.client_id = p_client_id;

  SELECT p.* INTO v_project
  FROM public.count_projects p
  WHERE p.client_id = p_client_id
    AND p.code = v_base_code
  LIMIT 1
  FOR UPDATE;

  IF FOUND THEN
    RETURN jsonb_build_object(
      'client_id', p_client_id,
      'project_id', v_project.id,
      'project_name', v_project.name,
      'project_code', v_project.code,
      'workspace_created', false
    );
  END IF;

  IF v_project_count = 1 THEN
    SELECT p.* INTO v_project
    FROM public.count_projects p
    WHERE p.client_id = p_client_id
    LIMIT 1
    FOR UPDATE;

    RETURN jsonb_build_object(
      'client_id', p_client_id,
      'project_id', v_project.id,
      'project_name', v_project.name,
      'project_code', v_project.code,
      'workspace_created', false
    );
  ELSIF v_project_count > 1 THEN
    RAISE EXCEPTION 'CLIENT_HAS_MULTIPLE_WORKSPACES';
  END IF;

  v_project_code := v_base_code;
  WHILE EXISTS (
    SELECT 1 FROM public.count_projects p WHERE p.code = v_project_code
  ) LOOP
    v_suffix := v_suffix + 1;
    IF v_suffix > 999 THEN
      RAISE EXCEPTION 'CLIENT_WORKSPACE_CODE_EXHAUSTED';
    END IF;
    v_project_code := left(v_base_code, 35) || '-' || v_suffix::text;
  END LOOP;

  INSERT INTO public.count_projects (
    name, code, status, created_by, client_id
  )
  VALUES (
    v_client.name,
    v_project_code,
    'active',
    (SELECT auth.uid()),
    p_client_id
  )
  RETURNING * INTO v_project;

  v_created := true;

  RETURN jsonb_build_object(
    'client_id', p_client_id,
    'project_id', v_project.id,
    'project_name', v_project.name,
    'project_code', v_project.code,
    'workspace_created', v_created
  );
END;
$function$
;

REVOKE ALL ON FUNCTION public.count_ensure_client_workspace(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_ensure_client_workspace(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.count_create_task_for_client(p_client_id uuid, p_name text, p_branch_name text, p_planned_start_at timestamp with time zone, p_team_ids uuid[] DEFAULT ARRAY[]::uuid[], p_member_ids uuid[] DEFAULT ARRAY[]::uuid[], p_operation_code text DEFAULT NULL::text, p_operation_type text DEFAULT 'full_inventory'::text, p_planned_end_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_timezone text DEFAULT NULL::text, p_priority smallint DEFAULT 3, p_counting_mode text DEFAULT 'mixed'::text, p_show_expected_quantity boolean DEFAULT false, p_capture_images boolean DEFAULT true, p_require_images boolean DEFAULT false, p_allow_unknown_products boolean DEFAULT false, p_instructions text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_workspace jsonb;
  v_project_id uuid;
  v_branch_id uuid;
  v_branch_code text;
  v_branch_seq integer := 1;
  v_sort_order integer := 0;
  v_timezone text;
  v_task jsonb;
  v_client public.count_clients;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  IF NOT counting_private.has_client_permission(p_client_id, 'operation.create') THEN
    RAISE EXCEPTION 'CLIENT_OPERATION_CREATE_PERMISSION_REQUIRED';
  END IF;

  SELECT c.* INTO v_client
  FROM public.count_clients c
  WHERE c.id = p_client_id
    AND c.status = 'active';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'CLIENT_NOT_FOUND_OR_INACTIVE';
  END IF;

  IF nullif(btrim(p_name), '') IS NULL
     OR length(btrim(p_name)) > 160
     OR nullif(btrim(p_branch_name), '') IS NULL
     OR length(btrim(p_branch_name)) > 150
     OR p_planned_start_at IS NULL
     OR (p_planned_end_at IS NOT NULL AND p_planned_end_at <= p_planned_start_at)
     OR coalesce(p_priority, 3) NOT BETWEEN 1 AND 5
     OR coalesce(p_counting_mode, 'mixed') NOT IN ('barcode','manual','mixed')
     OR coalesce(p_operation_type, 'full_inventory') NOT IN ('unclassified','full_inventory','cycle_count','spot_check','recount','audit','other')
     OR (coalesce(p_require_images, false) AND NOT coalesce(p_capture_images, true))
     OR length(coalesce(p_instructions, '')) > 2000
     OR (p_operation_code IS NOT NULL AND btrim(p_operation_code) !~ '^[A-Za-z0-9_-]{2,40}$') THEN
    RAISE EXCEPTION 'INVALID_TASK_CONFIGURATION';
  END IF;

  IF coalesce(cardinality(p_team_ids), 0) > 100
     OR cardinality(coalesce(p_team_ids, ARRAY[]::uuid[])) <>
        (SELECT count(DISTINCT x) FROM unnest(coalesce(p_team_ids, ARRAY[]::uuid[])) AS x) THEN
    RAISE EXCEPTION 'INVALID_OPERATION_TEAM_IDS';
  END IF;

  IF coalesce(cardinality(p_member_ids), 0) > 500
     OR cardinality(coalesce(p_member_ids, ARRAY[]::uuid[])) <>
        (SELECT count(DISTINCT x) FROM unnest(coalesce(p_member_ids, ARRAY[]::uuid[])) AS x) THEN
    RAISE EXCEPTION 'INVALID_OPERATION_MEMBER_IDS';
  END IF;

  v_workspace := public.count_ensure_client_workspace(p_client_id);
  v_project_id := (v_workspace->>'project_id')::uuid;
  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'CLIENT_WORKSPACE_NOT_AVAILABLE';
  END IF;

  v_timezone := coalesce(
    nullif(btrim(p_timezone), ''),
    nullif(btrim(v_client.default_timezone), ''),
    'Africa/Cairo'
  );

  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_timezone_names z WHERE z.name = v_timezone
  ) THEN
    RAISE EXCEPTION 'INVALID_TASK_TIMEZONE';
  END IF;

  SELECT l.id INTO v_branch_id
  FROM public.count_locations l
  WHERE l.project_id = v_project_id
    AND l.location_type = 'branch'
    AND lower(btrim(l.name)) = lower(btrim(p_branch_name))
  ORDER BY l.sort_order, l.created_at, l.id
  LIMIT 1;

  IF v_branch_id IS NULL THEN
    IF NOT counting_private.has_project_permission(v_project_id, 'location.manage') THEN
      RAISE EXCEPTION 'LOCATION_MANAGE_PERMISSION_REQUIRED';
    END IF;

    PERFORM pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended('countflow-branch:' || v_project_id::text, 0)
    );

    SELECT l.id INTO v_branch_id
    FROM public.count_locations l
    WHERE l.project_id = v_project_id
      AND l.location_type = 'branch'
      AND lower(btrim(l.name)) = lower(btrim(p_branch_name))
    ORDER BY l.sort_order, l.created_at, l.id
    LIMIT 1;

    IF v_branch_id IS NULL THEN
      SELECT coalesce(max(l.sort_order) + 1, 0)::integer
      INTO v_sort_order
      FROM public.count_locations l
      WHERE l.project_id = v_project_id;

      WHILE EXISTS (
        SELECT 1 FROM public.count_locations l
        WHERE l.project_id = v_project_id
          AND l.location_type = 'branch'
          AND l.code = 'BR-' || lpad(v_branch_seq::text, 4, '0')
      ) LOOP
        v_branch_seq := v_branch_seq + 1;
        IF v_branch_seq > 999999 THEN
          RAISE EXCEPTION 'BRANCH_CODE_EXHAUSTED';
        END IF;
      END LOOP;

      v_branch_code := 'BR-' || lpad(v_branch_seq::text, 4, '0');

      INSERT INTO public.count_locations (
        project_id, parent_id, location_type, code, name, sort_order
      )
      VALUES (
        v_project_id, NULL, 'branch', v_branch_code, btrim(p_branch_name), v_sort_order
      )
      RETURNING id INTO v_branch_id;
    END IF;
  END IF;

  v_task := public.count_create_session_with_teams(
    v_project_id,
    btrim(p_name),
    nullif(upper(btrim(coalesce(p_operation_code, ''))), ''),
    coalesce(p_operation_type, 'full_inventory'),
    v_branch_id,
    p_planned_start_at,
    p_planned_end_at,
    v_timezone,
    coalesce(p_priority, 3),
    coalesce(p_counting_mode, 'mixed'),
    coalesce(p_show_expected_quantity, false),
    coalesce(p_capture_images, true),
    coalesce(p_require_images, false),
    coalesce(p_allow_unknown_products, false),
    nullif(btrim(coalesce(p_instructions, '')), ''),
    coalesce(p_member_ids, ARRAY[]::uuid[]),
    coalesce(p_team_ids, ARRAY[]::uuid[])
  );

  RETURN v_task || jsonb_build_object(
    'client_id', p_client_id,
    'project_id', v_project_id,
    'branch_location_id', v_branch_id,
    'branch_name', btrim(p_branch_name),
    'project_name', v_workspace->>'project_name',
    'project_code', v_workspace->>'project_code',
    'workspace_created', coalesce((v_workspace->>'workspace_created')::boolean, false)
  );
END;
$function$
;

REVOKE ALL ON FUNCTION public.count_create_task_for_client(uuid,text,text,timestamptz,uuid[],uuid[],text,text,timestamptz,text,smallint,text,boolean,boolean,boolean,boolean,text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_create_task_for_client(uuid,text,text,timestamptz,uuid[],uuid[],text,text,timestamptz,text,smallint,text,boolean,boolean,boolean,boolean,text) TO authenticated;

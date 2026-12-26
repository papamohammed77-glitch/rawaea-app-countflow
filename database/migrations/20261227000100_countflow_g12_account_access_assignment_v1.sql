
-- G12-FIX: account-only app entry and atomic membership + operation assignment.
-- No table/schema changes. Existing RLS and lifecycle constraints are preserved.

CREATE OR REPLACE FUNCTION public.count_user_directory()
RETURNS TABLE(
  user_id uuid,
  email text,
  display_name text,
  role_id uuid,
  role_key text,
  role_name text,
  status text,
  application_permissions text[],
  project_assignments jsonb,
  created_at timestamptz,
  updated_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
  IF NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED' USING ERRCODE='42501';
  END IF;

  RETURN QUERY
  SELECT
    ua.user_id,
    lower(u.email::text),
    ua.display_name,
    default_role.id,
    default_role.role_key,
    default_role.name,
    ua.status,
    COALESCE((
      SELECT array_agg(DISTINCT granted.permission_code ORDER BY granted.permission_code)
      FROM (
        SELECT rp.permission_code
        FROM public.count_role_permissions rp
        WHERE rp.role_id=ua.default_role_id
        UNION
        SELECT rp.permission_code
        FROM public.count_members m
        JOIN public.count_role_permissions rp ON rp.role_id=m.role_id
        WHERE m.user_id=ua.user_id AND m.status='active'
      ) granted
      WHERE ua.status='active'
    ),ARRAY[]::text[])
    || CASE
      WHEN ua.status='active'
        AND (
          EXISTS (
            SELECT 1
            FROM public.count_roles r
            JOIN public.count_role_permissions a ON a.role_id=r.id AND a.permission_code='app.supervisor.access'
            WHERE r.id=ua.default_role_id AND r.role_key='supervisor'
              AND r.scope='project' AND r.client_id IS NULL AND r.is_active
              AND EXISTS (SELECT 1 FROM public.count_role_permissions p WHERE p.role_id=r.id AND p.permission_code='team.manage')
              AND EXISTS (SELECT 1 FROM public.count_role_permissions p WHERE p.role_id=r.id AND p.permission_code='operation.read')
          )
          OR EXISTS (
            SELECT 1
            FROM public.count_roles r
            JOIN public.count_role_permissions a ON a.role_id=r.id AND a.permission_code='app.counter.access'
            WHERE r.id=ua.default_role_id AND r.role_key='counter'
              AND r.scope='project' AND r.client_id IS NULL AND r.is_active
              AND EXISTS (SELECT 1 FROM public.count_role_permissions p WHERE p.role_id=r.id AND p.permission_code='count.entry.create')
          )
          OR EXISTS (
            SELECT 1
            FROM public.count_members m
            JOIN public.count_roles r ON r.id=m.role_id AND r.is_active
            WHERE m.user_id=ua.user_id AND m.status='active'
              AND (
                (r.role_key='supervisor'
                  AND EXISTS (SELECT 1 FROM public.count_role_permissions p WHERE p.role_id=r.id AND p.permission_code='app.supervisor.access')
                  AND EXISTS (SELECT 1 FROM public.count_role_permissions p WHERE p.role_id=r.id AND p.permission_code='team.manage')
                  AND EXISTS (SELECT 1 FROM public.count_role_permissions p WHERE p.role_id=r.id AND p.permission_code='operation.read'))
                OR
                (r.role_key='counter'
                  AND EXISTS (SELECT 1 FROM public.count_role_permissions p WHERE p.role_id=r.id AND p.permission_code='app.counter.access')
                  AND EXISTS (SELECT 1 FROM public.count_role_permissions p WHERE p.role_id=r.id AND p.permission_code='count.entry.create'))
              )
          )
        )
        AND NOT EXISTS (
          SELECT 1
          FROM public.count_assignments a
          JOIN public.count_sessions s ON s.id=a.session_id
          JOIN public.count_members m ON m.id=a.member_id
          WHERE m.user_id=ua.user_id
            AND s.status IN ('planned','active','paused','review')
            AND a.status IN ('assigned','active')
        )
        AND NOT EXISTS (
          SELECT 1
          FROM public.count_sessions s
          JOIN public.count_members m ON m.id=s.supervisor_member_id
          WHERE m.user_id=ua.user_id
            AND s.status IN ('planned','active','paused','review')
        )
        AND NOT EXISTS (
          SELECT 1
          FROM public.count_recount_tasks rt
          JOIN public.count_sessions s ON s.id=rt.session_id
          JOIN public.count_members m ON m.id=rt.assigned_member_id
          WHERE m.user_id=ua.user_id
            AND s.status IN ('planned','active','paused','review')
            AND rt.status IN ('assigned','in_progress','escalated')
        )
      THEN ARRAY['count.operation.assignable']::text[]
      ELSE ARRAY[]::text[]
    END,
    COALESCE((
      SELECT jsonb_agg(
        jsonb_build_object(
          'project_id',pa.project_id,
          'project_name',pa.project_name,
          'project_code',pa.project_code,
          'membership_status',pa.membership_status,
          'membership_role_id',pa.membership_role_id,
          'membership_role_key',pa.membership_role_key,
          'membership_role_name',pa.membership_role_name,
          'application_permissions',pa.application_permissions,
          'operation_count',pa.operation_count
        )
        ORDER BY pa.project_name,pa.project_id
      )
      FROM (
        SELECT
          m.project_id,p.name AS project_name,p.code AS project_code,
          m.status AS membership_status,m.role_id AS membership_role_id,
          r.role_key AS membership_role_key,r.name AS membership_role_name,
          COALESCE((
            SELECT array_agg(DISTINCT rp.permission_code ORDER BY rp.permission_code)
            FROM public.count_role_permissions rp
            WHERE rp.role_id=m.role_id
          ),ARRAY[]::text[]) AS application_permissions,
          (SELECT count(*)::integer FROM public.count_sessions s WHERE s.project_id=m.project_id) AS operation_count
        FROM public.count_members m
        JOIN public.count_projects p ON p.id=m.project_id
        LEFT JOIN public.count_roles r ON r.id=m.role_id
        WHERE m.user_id=ua.user_id
      ) pa
    ),'[]'::jsonb),
    ua.created_at,
    ua.updated_at
  FROM public.count_user_accounts ua
  JOIN auth.users u ON u.id=ua.user_id
  LEFT JOIN public.count_roles default_role ON default_role.id=ua.default_role_id
  WHERE NOT counting_private.is_platform_owner_actor(ua.user_id)
  ORDER BY ua.created_at DESC,ua.user_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_project_assignable_account_directory(p_project_ids uuid[])
RETURNS TABLE(
  user_id uuid,
  email text,
  display_name text,
  role_id uuid,
  role_key text,
  role_name text,
  status text,
  application_permissions text[],
  project_assignments jsonb,
  created_at timestamptz,
  updated_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501';
  END IF;
  IF p_project_ids IS NULL OR cardinality(p_project_ids)=0 THEN RETURN; END IF;
  IF cardinality(p_project_ids)>2000 THEN RAISE EXCEPTION 'PROJECT_SCOPE_TOO_LARGE'; END IF;

  RETURN QUERY
  WITH visible_projects AS (
    SELECT p.id,p.client_id,p.name,p.code
    FROM public.count_projects p
    WHERE p.id=ANY(p_project_ids)
      AND (
        counting_private.is_platform_owner()
        OR (
          counting_private.has_project_permission(p.id,'team.manage')
          AND counting_private.has_project_permission(p.id,'operation.manage')
        )
      )
  )
  SELECT
    ua.user_id,
    lower(u.email::text),
    ua.display_name,
    default_role.id,
    default_role.role_key,
    default_role.name,
    ua.status,
    COALESCE((
      SELECT array_agg(DISTINCT granted.permission_code ORDER BY granted.permission_code)
      FROM (
        SELECT rp.permission_code
        FROM public.count_role_permissions rp
        WHERE rp.role_id=ua.default_role_id
        UNION
        SELECT rp.permission_code
        FROM public.count_members m
        JOIN visible_projects vp ON vp.id=m.project_id
        JOIN public.count_role_permissions rp ON rp.role_id=m.role_id
        WHERE m.user_id=ua.user_id AND m.status='active'
      ) granted
      WHERE ua.status='active'
    ),ARRAY[]::text[])
    || CASE
      WHEN ua.status='active'
        AND (
          EXISTS (
            SELECT 1 FROM public.count_roles r
            WHERE r.id=ua.default_role_id AND r.is_active AND r.scope='project' AND r.client_id IS NULL
              AND (
                (r.role_key='supervisor'
                  AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='app.supervisor.access')
                  AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='team.manage')
                  AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='operation.read'))
                OR
                (r.role_key='counter'
                  AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='app.counter.access')
                  AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='count.entry.create'))
              )
          )
          OR EXISTS (
            SELECT 1
            FROM public.count_members m
            JOIN visible_projects vp ON vp.id=m.project_id
            JOIN public.count_roles r ON r.id=m.role_id AND r.is_active
            WHERE m.user_id=ua.user_id AND m.status='active'
              AND (
                (r.role_key='supervisor'
                  AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='app.supervisor.access')
                  AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='team.manage')
                  AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='operation.read'))
                OR
                (r.role_key='counter'
                  AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='app.counter.access')
                  AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='count.entry.create'))
              )
          )
        )
        AND NOT EXISTS (
          SELECT 1 FROM public.count_assignments a
          JOIN public.count_sessions s ON s.id=a.session_id
          JOIN public.count_members m ON m.id=a.member_id
          WHERE m.user_id=ua.user_id AND s.status IN ('planned','active','paused','review')
            AND a.status IN ('assigned','active')
        )
        AND NOT EXISTS (
          SELECT 1 FROM public.count_sessions s
          JOIN public.count_members m ON m.id=s.supervisor_member_id
          WHERE m.user_id=ua.user_id AND s.status IN ('planned','active','paused','review')
        )
        AND NOT EXISTS (
          SELECT 1 FROM public.count_recount_tasks rt
          JOIN public.count_sessions s ON s.id=rt.session_id
          JOIN public.count_members m ON m.id=rt.assigned_member_id
          WHERE m.user_id=ua.user_id AND s.status IN ('planned','active','paused','review')
            AND rt.status IN ('assigned','in_progress','escalated')
        )
      THEN ARRAY['count.operation.assignable']::text[]
      ELSE ARRAY[]::text[]
    END,
    COALESCE((
      SELECT jsonb_agg(
        jsonb_build_object(
          'project_id',pa.project_id,
          'project_name',pa.project_name,
          'project_code',pa.project_code,
          'membership_status',pa.membership_status,
          'membership_role_id',pa.membership_role_id,
          'membership_role_key',pa.membership_role_key,
          'membership_role_name',pa.membership_role_name,
          'application_permissions',pa.application_permissions,
          'operation_count',pa.operation_count
        )
        ORDER BY pa.project_name,pa.project_id
      )
      FROM (
        SELECT
          m.project_id,vp.name AS project_name,vp.code AS project_code,
          m.status AS membership_status,m.role_id AS membership_role_id,
          r.role_key AS membership_role_key,r.name AS membership_role_name,
          COALESCE((
            SELECT array_agg(DISTINCT rp.permission_code ORDER BY rp.permission_code)
            FROM public.count_role_permissions rp WHERE rp.role_id=m.role_id
          ),ARRAY[]::text[]) AS application_permissions,
          (SELECT count(*)::integer FROM public.count_sessions s WHERE s.project_id=m.project_id) AS operation_count
        FROM public.count_members m
        JOIN visible_projects vp ON vp.id=m.project_id
        LEFT JOIN public.count_roles r ON r.id=m.role_id
        WHERE m.user_id=ua.user_id
      ) pa
    ),'[]'::jsonb),
    ua.created_at,
    ua.updated_at
  FROM public.count_user_accounts ua
  JOIN auth.users u ON u.id=ua.user_id
  LEFT JOIN public.count_roles default_role ON default_role.id=ua.default_role_id
  WHERE ua.status='active'
    AND NOT counting_private.is_platform_owner_actor(ua.user_id)
    AND (
      EXISTS (
        SELECT 1 FROM public.count_roles r
        WHERE r.id=ua.default_role_id AND r.is_active AND r.scope='project' AND r.client_id IS NULL
          AND (
            (r.role_key='supervisor'
              AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='app.supervisor.access')
              AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='team.manage')
              AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='operation.read'))
            OR
            (r.role_key='counter'
              AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='app.counter.access')
              AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='count.entry.create'))
          )
      )
      OR EXISTS (
        SELECT 1 FROM public.count_members m
        JOIN visible_projects vp ON vp.id=m.project_id
        JOIN public.count_roles r ON r.id=m.role_id AND r.is_active
        WHERE m.user_id=ua.user_id AND m.status='active'
          AND (
            (r.role_key='supervisor'
              AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='app.supervisor.access')
              AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='team.manage')
              AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='operation.read'))
            OR
            (r.role_key='counter'
              AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='app.counter.access')
              AND EXISTS (SELECT 1 FROM public.count_role_permissions x WHERE x.role_id=r.id AND x.permission_code='count.entry.create'))
          )
      )
    )
  ORDER BY ua.created_at DESC,ua.user_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_ensure_membership_and_set_supervisor(
  p_session_id uuid,
  p_user_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_account_status text;
  v_default_role_id uuid;
  v_display_name text;
  v_email text;
  v_role_id uuid;
  v_role_key text;
  v_role_scope text;
  v_role_client_id uuid;
  v_role_active boolean;
  v_member_id uuid;
  v_member_status text;
  v_created boolean := false;
  v_result jsonb;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501'; END IF;
  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN RAISE EXCEPTION 'SESSION_NOT_OPEN'; END IF;

  SELECT ua.status,ua.default_role_id,ua.display_name,u.email
    INTO v_account_status,v_default_role_id,v_display_name,v_email
  FROM public.count_user_accounts ua
  JOIN auth.users u ON u.id=ua.user_id
  WHERE ua.user_id=p_user_id
  FOR UPDATE OF ua;
  IF NOT FOUND OR v_account_status IS DISTINCT FROM 'active' THEN RAISE EXCEPTION 'TARGET_ACCOUNT_NOT_ACTIVE'; END IF;
  IF counting_private.is_platform_owner_actor(p_user_id) THEN RAISE EXCEPTION 'PLATFORM_OWNER_CANNOT_BE_ASSIGNED'; END IF;
  PERFORM 1 FROM auth.users u WHERE u.id=p_user_id FOR UPDATE;

  SELECT m.id,m.status,m.role_id,r.role_key,r.scope,r.client_id,r.is_active
    INTO v_member_id,v_member_status,v_role_id,v_role_key,v_role_scope,v_role_client_id,v_role_active
  FROM public.count_members m
  LEFT JOIN public.count_roles r ON r.id=m.role_id
  WHERE m.project_id=v_project_id AND m.user_id=p_user_id
  FOR UPDATE OF m;

  IF v_member_id IS NOT NULL THEN
    IF v_member_status IS DISTINCT FROM 'active' THEN RAISE EXCEPTION 'TARGET_PROJECT_MEMBERSHIP_NOT_ACTIVE'; END IF;
    IF v_role_key IS DISTINCT FROM 'supervisor' OR v_role_scope IS DISTINCT FROM 'project'
       OR v_role_active IS DISTINCT FROM true
       OR (v_role_client_id IS NOT NULL AND v_role_client_id IS DISTINCT FROM (SELECT p.client_id FROM public.count_projects p WHERE p.id=v_project_id))
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='app.supervisor.access')
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='team.manage')
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='operation.read')
    THEN RAISE EXCEPTION 'TARGET_MEMBERSHIP_NOT_SUPERVISOR_ELIGIBLE'; END IF;
  ELSE
    SELECT r.id,r.role_key,r.scope,r.client_id,r.is_active
      INTO v_role_id,v_role_key,v_role_scope,v_role_client_id,v_role_active
    FROM public.count_roles r WHERE r.id=v_default_role_id;
    IF NOT FOUND OR v_role_key IS DISTINCT FROM 'supervisor' OR v_role_scope IS DISTINCT FROM 'project'
       OR v_role_active IS DISTINCT FROM true OR v_role_client_id IS NOT NULL
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='app.supervisor.access')
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='team.manage')
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='operation.read')
    THEN RAISE EXCEPTION 'TARGET_DEFAULT_ROLE_NOT_SUPERVISOR_ELIGIBLE'; END IF;

    INSERT INTO public.count_members(project_id,user_id,display_name,username,role,role_id,status)
    VALUES(v_project_id,p_user_id,COALESCE(NULLIF(v_display_name,''),v_email,'مشرف الجرد'),
      COALESCE(lower(v_email::text),p_user_id::text),'supervisor',v_role_id,'active')
    RETURNING id INTO v_member_id;
    v_created := true;
  END IF;

  v_result := public.count_set_session_supervisor(p_session_id,v_member_id);
  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(v_project_id,CASE WHEN counting_private.is_platform_owner() THEN NULL ELSE (SELECT auth.uid()) END,
    'operation.supervisor.assigned','session',p_session_id,
    jsonb_build_object('user_id',p_user_id,'member_id',v_member_id,'membership_created',v_created));
  RETURN COALESCE(v_result,'{}'::jsonb)||jsonb_build_object('user_id',p_user_id,'member_id',v_member_id,'membership_created',v_created);
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_ensure_membership_and_assign_member(
  p_session_id uuid,
  p_user_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_account_status text;
  v_default_role_id uuid;
  v_display_name text;
  v_email text;
  v_role_id uuid;
  v_role_key text;
  v_role_scope text;
  v_role_client_id uuid;
  v_role_active boolean;
  v_member_id uuid;
  v_member_status text;
  v_created boolean := false;
  v_result jsonb;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501'; END IF;
  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN RAISE EXCEPTION 'SESSION_NOT_OPEN'; END IF;

  SELECT ua.status,ua.default_role_id,ua.display_name,u.email
    INTO v_account_status,v_default_role_id,v_display_name,v_email
  FROM public.count_user_accounts ua
  JOIN auth.users u ON u.id=ua.user_id
  WHERE ua.user_id=p_user_id
  FOR UPDATE OF ua;
  IF NOT FOUND OR v_account_status IS DISTINCT FROM 'active' THEN RAISE EXCEPTION 'TARGET_ACCOUNT_NOT_ACTIVE'; END IF;
  IF counting_private.is_platform_owner_actor(p_user_id) THEN RAISE EXCEPTION 'PLATFORM_OWNER_CANNOT_BE_ASSIGNED'; END IF;
  PERFORM 1 FROM auth.users u WHERE u.id=p_user_id FOR UPDATE;

  SELECT m.id,m.status,m.role_id,r.role_key,r.scope,r.client_id,r.is_active
    INTO v_member_id,v_member_status,v_role_id,v_role_key,v_role_scope,v_role_client_id,v_role_active
  FROM public.count_members m
  LEFT JOIN public.count_roles r ON r.id=m.role_id
  WHERE m.project_id=v_project_id AND m.user_id=p_user_id
  FOR UPDATE OF m;

  IF v_member_id IS NOT NULL THEN
    IF v_member_status IS DISTINCT FROM 'active' THEN RAISE EXCEPTION 'TARGET_PROJECT_MEMBERSHIP_NOT_ACTIVE'; END IF;
    IF v_role_key IS DISTINCT FROM 'counter' OR v_role_scope IS DISTINCT FROM 'project'
       OR v_role_active IS DISTINCT FROM true
       OR (v_role_client_id IS NOT NULL AND v_role_client_id IS DISTINCT FROM (SELECT p.client_id FROM public.count_projects p WHERE p.id=v_project_id))
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='app.counter.access')
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='count.entry.create')
    THEN RAISE EXCEPTION 'TARGET_MEMBERSHIP_NOT_COUNTER_ELIGIBLE'; END IF;
  ELSE
    SELECT r.id,r.role_key,r.scope,r.client_id,r.is_active
      INTO v_role_id,v_role_key,v_role_scope,v_role_client_id,v_role_active
    FROM public.count_roles r WHERE r.id=v_default_role_id;
    IF NOT FOUND OR v_role_key IS DISTINCT FROM 'counter' OR v_role_scope IS DISTINCT FROM 'project'
       OR v_role_active IS DISTINCT FROM true OR v_role_client_id IS NOT NULL
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='app.counter.access')
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='count.entry.create')
    THEN RAISE EXCEPTION 'TARGET_DEFAULT_ROLE_NOT_COUNTER_ELIGIBLE'; END IF;

    INSERT INTO public.count_members(project_id,user_id,display_name,username,role,role_id,status)
    VALUES(v_project_id,p_user_id,COALESCE(NULLIF(v_display_name,''),v_email,'مسؤول الجرد'),
      COALESCE(lower(v_email::text),p_user_id::text),'counter',v_role_id,'active')
    RETURNING id INTO v_member_id;
    v_created := true;
  END IF;

  v_result := public.count_assign_member_to_session(p_session_id,v_member_id);
  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(v_project_id,CASE WHEN counting_private.is_platform_owner() THEN NULL ELSE (SELECT auth.uid()) END,
    'operation.counter.assigned','session',p_session_id,
    jsonb_build_object('user_id',p_user_id,'member_id',v_member_id,'membership_created',v_created));
  RETURN COALESCE(v_result,'{}'::jsonb)||jsonb_build_object('user_id',p_user_id,'member_id',v_member_id,'membership_created',v_created);
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_ensure_membership_and_replace_counter(
  p_session_id uuid,
  p_outgoing_member_id uuid,
  p_user_id uuid,
  p_location_ids uuid[]
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_account_status text;
  v_default_role_id uuid;
  v_display_name text;
  v_email text;
  v_role_id uuid;
  v_role_key text;
  v_role_scope text;
  v_role_client_id uuid;
  v_role_active boolean;
  v_member_id uuid;
  v_member_status text;
  v_created boolean := false;
  v_location_id uuid;
  v_result jsonb;
  v_results jsonb := '[]'::jsonb;
  v_outgoing_user_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501'; END IF;
  IF p_location_ids IS NULL OR cardinality(p_location_ids)=0 OR cardinality(p_location_ids)>2000 THEN RAISE EXCEPTION 'INVALID_REPLACEMENT_SCOPE'; END IF;
  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN RAISE EXCEPTION 'SESSION_NOT_OPEN'; END IF;

  SELECT m.user_id INTO v_outgoing_user_id
  FROM public.count_members m
  WHERE m.id=p_outgoing_member_id AND m.project_id=v_project_id
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'OUTGOING_ASSIGNMENT_NOT_FOUND'; END IF;

  SELECT ua.status,ua.default_role_id,ua.display_name,u.email
    INTO v_account_status,v_default_role_id,v_display_name,v_email
  FROM public.count_user_accounts ua
  JOIN auth.users u ON u.id=ua.user_id
  WHERE ua.user_id=p_user_id
  FOR UPDATE OF ua;
  IF NOT FOUND OR v_account_status IS DISTINCT FROM 'active' THEN RAISE EXCEPTION 'TARGET_ACCOUNT_NOT_ACTIVE'; END IF;
  IF p_user_id=v_outgoing_user_id OR counting_private.is_platform_owner_actor(p_user_id) THEN RAISE EXCEPTION 'INVALID_REPLACEMENT_USER'; END IF;
  PERFORM 1 FROM auth.users u WHERE u.id=p_user_id FOR UPDATE;

  SELECT m.id,m.status,m.role_id,r.role_key,r.scope,r.client_id,r.is_active
    INTO v_member_id,v_member_status,v_role_id,v_role_key,v_role_scope,v_role_client_id,v_role_active
  FROM public.count_members m
  LEFT JOIN public.count_roles r ON r.id=m.role_id
  WHERE m.project_id=v_project_id AND m.user_id=p_user_id
  FOR UPDATE OF m;

  IF v_member_id IS NOT NULL THEN
    IF v_member_status IS DISTINCT FROM 'active' THEN RAISE EXCEPTION 'TARGET_PROJECT_MEMBERSHIP_NOT_ACTIVE'; END IF;
    IF v_role_key IS DISTINCT FROM 'counter' OR v_role_scope IS DISTINCT FROM 'project'
       OR v_role_active IS DISTINCT FROM true
       OR (v_role_client_id IS NOT NULL AND v_role_client_id IS DISTINCT FROM (SELECT p.client_id FROM public.count_projects p WHERE p.id=v_project_id))
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='app.counter.access')
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='count.entry.create')
    THEN RAISE EXCEPTION 'TARGET_MEMBERSHIP_NOT_COUNTER_ELIGIBLE'; END IF;
  ELSE
    SELECT r.id,r.role_key,r.scope,r.client_id,r.is_active
      INTO v_role_id,v_role_key,v_role_scope,v_role_client_id,v_role_active
    FROM public.count_roles r WHERE r.id=v_default_role_id;
    IF NOT FOUND OR v_role_key IS DISTINCT FROM 'counter' OR v_role_scope IS DISTINCT FROM 'project'
       OR v_role_active IS DISTINCT FROM true OR v_role_client_id IS NOT NULL
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='app.counter.access')
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=v_role_id AND rp.permission_code='count.entry.create')
    THEN RAISE EXCEPTION 'TARGET_DEFAULT_ROLE_NOT_COUNTER_ELIGIBLE'; END IF;

    INSERT INTO public.count_members(project_id,user_id,display_name,username,role,role_id,status)
    VALUES(v_project_id,p_user_id,COALESCE(NULLIF(v_display_name,''),v_email,'مسؤول الجرد'),
      COALESCE(lower(v_email::text),p_user_id::text),'counter',v_role_id,'active')
    RETURNING id INTO v_member_id;
    v_created := true;
  END IF;

  FOR v_location_id IN SELECT DISTINCT x.location_id FROM unnest(p_location_ids) AS x(location_id) ORDER BY x.location_id NULLS FIRST LOOP
    v_result := public.count_rotate_session_member(p_session_id,p_outgoing_member_id,v_location_id,'replace',v_member_id);
    v_results := v_results || jsonb_build_array(v_result);
  END LOOP;

  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(v_project_id,CASE WHEN counting_private.is_platform_owner() THEN NULL ELSE (SELECT auth.uid()) END,
    'operation.counter.replaced','session',p_session_id,
    jsonb_build_object('outgoing_member_id',p_outgoing_member_id,'incoming_user_id',p_user_id,'incoming_member_id',v_member_id,
      'membership_created',v_created,'location_ids',to_jsonb(p_location_ids)));
  RETURN jsonb_build_object('ok',true,'user_id',p_user_id,'member_id',v_member_id,'membership_created',v_created,'replacements',v_results);
END;
$function$;

REVOKE ALL ON FUNCTION public.count_project_assignable_account_directory(uuid[]) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.count_project_assignable_account_directory(uuid[]) TO authenticated;

REVOKE ALL ON FUNCTION public.count_ensure_membership_and_set_supervisor(uuid,uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.count_ensure_membership_and_set_supervisor(uuid,uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.count_ensure_membership_and_assign_member(uuid,uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.count_ensure_membership_and_assign_member(uuid,uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.count_ensure_membership_and_replace_counter(uuid,uuid,uuid,uuid[]) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.count_ensure_membership_and_replace_counter(uuid,uuid,uuid,uuid[]) TO authenticated;

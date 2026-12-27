-- Preserve the permissions of an account's default role separately from other project memberships.
-- This is required when linking the same account to another project with no membership there yet.
CREATE OR REPLACE FUNCTION public.count_user_directory()
 RETURNS TABLE(user_id uuid, email text, display_name text, role_id uuid, role_key text, role_name text, status text, application_permissions text[], project_assignments jsonb, created_at timestamp with time zone, updated_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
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
          'operation_count',pa.operation_count,
          'default_role_permissions',COALESCE((SELECT array_agg(DISTINCT rp.permission_code ORDER BY rp.permission_code) FROM public.count_role_permissions rp WHERE rp.role_id=ua.default_role_id),ARRAY[]::text[])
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
$function$
;

CREATE OR REPLACE FUNCTION public.count_project_assignable_account_directory(p_project_ids uuid[])
 RETURNS TABLE(user_id uuid, email text, display_name text, role_id uuid, role_key text, role_name text, status text, application_permissions text[], project_assignments jsonb, created_at timestamp with time zone, updated_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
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
          'operation_count',pa.operation_count,
          'default_role_permissions',COALESCE((SELECT array_agg(DISTINCT rp.permission_code ORDER BY rp.permission_code) FROM public.count_role_permissions rp WHERE rp.role_id=ua.default_role_id),ARRAY[]::text[])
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
$function$
;

-- LVE-2026-12-05: account-level default roles do not grant operational app access.
-- Application permissions shown in the owner account directory must be derived
-- from an active, project-scoped membership and its effective permission set.
BEGIN;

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
  created_at timestamp with time zone,
  updated_at timestamp with time zone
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
    ua.default_role_id,
    r.role_key,
    r.name,
    ua.status,
    COALESCE((
      SELECT array_agg(DISTINCT granted.permission_code ORDER BY granted.permission_code)
      FROM public.count_members membership
      JOIN public.count_projects project
        ON project.id = membership.project_id
      JOIN public.count_roles membership_role
        ON membership_role.id = membership.role_id
      JOIN public.count_role_permissions granted
        ON granted.role_id = membership_role.id
      WHERE ua.status = 'active'
        AND membership.user_id = ua.user_id
        AND membership.status = 'active'
        AND membership_role.scope = 'project'
        AND membership_role.is_active
        AND (membership_role.client_id IS NULL OR membership_role.client_id = project.client_id)
        AND granted.permission_code IN (
          'app.admin.access',
          'app.supervisor.access',
          'app.counter.access',
          'app.monitoring.access',
          'operation.read',
          'operation.manage',
          'team.read',
          'team.manage',
          'control.read'
        )
        AND CASE granted.permission_code
          WHEN 'app.supervisor.access' THEN
            EXISTS (
              SELECT 1 FROM public.count_role_permissions dependency
              WHERE dependency.role_id = membership_role.id
                AND dependency.permission_code = 'team.manage'
            )
            AND EXISTS (
              SELECT 1 FROM public.count_role_permissions dependency
              WHERE dependency.role_id = membership_role.id
                AND dependency.permission_code IN ('operation.read','operation.manage')
            )
          WHEN 'app.counter.access' THEN
            EXISTS (
              SELECT 1 FROM public.count_role_permissions dependency
              WHERE dependency.role_id = membership_role.id
                AND dependency.permission_code = 'count.entry.create'
            )
          WHEN 'app.monitoring.access' THEN
            EXISTS (
              SELECT 1 FROM public.count_role_permissions dependency
              WHERE dependency.role_id = membership_role.id
                AND dependency.permission_code = 'control.read'
            )
          ELSE true
        END
    ), ARRAY[]::text[]),
    COALESCE((
      SELECT jsonb_agg(
        jsonb_build_object(
          'project_id', m.project_id,
          'project_name', p.name,
          'project_code', p.code,
          'membership_status', m.status,
          'membership_role_id', m.role_id,
          'membership_role_key', mr.role_key,
          'membership_role_name', mr.name,
          'operation_count', (
            SELECT count(DISTINCT a.session_id)
            FROM public.count_assignments a
            JOIN public.count_sessions s ON s.id = a.session_id
            WHERE a.member_id = m.id
              AND s.project_id = m.project_id
          )
        ) ORDER BY m.created_at DESC, m.id
      )
      FROM public.count_members m
      JOIN public.count_projects p ON p.id = m.project_id
      LEFT JOIN public.count_roles mr ON mr.id = m.role_id
      WHERE m.user_id = ua.user_id
        AND m.status <> 'removed'
    ), '[]'::jsonb),
    ua.created_at,
    ua.updated_at
  FROM public.count_user_accounts ua
  JOIN auth.users u ON u.id = ua.user_id
  LEFT JOIN public.count_roles r ON r.id = ua.default_role_id
  GROUP BY
    ua.user_id,u.email,ua.display_name,ua.default_role_id,
    r.role_key,r.name,ua.status,ua.created_at,ua.updated_at
  ORDER BY ua.created_at DESC, lower(u.email::text), ua.user_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.count_user_directory() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_user_directory() TO authenticated, service_role;

COMMIT;

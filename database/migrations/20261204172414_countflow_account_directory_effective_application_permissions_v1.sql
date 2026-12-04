-- LVE-818: present only effective application permissions in account/member directories.
BEGIN;
CREATE OR REPLACE FUNCTION public.count_project_member_directory_v2(p_project_ids uuid[])
 RETURNS TABLE(id uuid, project_id uuid, user_id uuid, email text, display_name text, username text, role text, role_id uuid, role_name text, status text, last_seen_at timestamp with time zone, created_at timestamp with time zone, application_permissions text[])
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF p_project_ids IS NULL OR cardinality(p_project_ids)=0 THEN RETURN; END IF;
  IF cardinality(p_project_ids)>2000 THEN RAISE EXCEPTION 'PROJECT_SCOPE_TOO_LARGE'; END IF;
  RETURN QUERY
  SELECT
    m.id,m.project_id,m.user_id,lower(u.email::text),m.display_name,m.username,
    m.role,m.role_id,r.name,
    CASE WHEN counting_private.is_countflow_account_active(m.user_id) THEN m.status ELSE 'paused' END,
    m.last_seen_at,m.created_at,
    COALESCE(
      array_agg(DISTINCT rp.permission_code)
        FILTER (
          WHERE m.status='active'
            AND counting_private.is_countflow_account_active(m.user_id)
            AND (rp.permission_code LIKE 'app.%'
              OR rp.permission_code IN ('operation.read','operation.manage','team.read','team.manage','control.read'))
        ),
      ARRAY[]::text[]
    )
  FROM public.count_members m
  JOIN public.count_projects p ON p.id=m.project_id
  JOIN auth.users u ON u.id=m.user_id
  LEFT JOIN public.count_roles r ON r.id=m.role_id
  LEFT JOIN public.count_role_permissions rp ON rp.role_id=r.id
  WHERE m.project_id=ANY(p_project_ids)
    AND NOT counting_private.is_platform_owner_actor(m.user_id)
    AND (
      counting_private.is_platform_owner()
      OR counting_private.has_project_permission(m.project_id,'team.read')
      OR counting_private.has_project_permission(m.project_id,'team.manage')
      OR (
        p.client_id IS NOT NULL
        AND (
          counting_private.has_client_permission(p.client_id,'client.members.read')
          OR counting_private.has_client_permission(p.client_id,'role.manage')
        )
      )
    )
  GROUP BY m.id,m.project_id,m.user_id,u.email,m.display_name,m.username,
    m.role,m.role_id,r.name,m.status,m.last_seen_at,m.created_at
  ORDER BY m.created_at DESC,m.id;
END;
$function$;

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
    ua.default_role_id,
    r.role_key,
    r.name,
    ua.status,
    COALESCE((
      SELECT array_agg(DISTINCT granted.permission_code ORDER BY granted.permission_code)
      FROM public.count_role_permissions granted
      WHERE ua.status='active'
        AND (
        granted.role_id=ua.default_role_id
        OR granted.role_id IN (
          SELECT membership.role_id
          FROM public.count_members membership
          WHERE membership.user_id=ua.user_id AND membership.status='active'
        )
      )
      AND (
        granted.permission_code LIKE 'app.%'
        OR granted.permission_code IN ('operation.read','operation.manage','team.read','team.manage','control.read')
      )
    ),ARRAY[]::text[]),
    COALESCE((
      SELECT jsonb_agg(
        jsonb_build_object(
          'project_id',m.project_id,
          'project_name',p.name,
          'project_code',p.code,
          'membership_status',m.status,
          'membership_role_name',mr.name,
          'operation_count',(
            SELECT count(DISTINCT a.session_id)
            FROM public.count_assignments a
            JOIN public.count_sessions s ON s.id=a.session_id
            WHERE a.member_id=m.id AND s.project_id=m.project_id
          )
        ) ORDER BY m.created_at DESC,m.id
      )
      FROM public.count_members m
      JOIN public.count_projects p ON p.id=m.project_id
      LEFT JOIN public.count_roles mr ON mr.id=m.role_id
      WHERE m.user_id=ua.user_id AND m.status<>'removed'
    ),'[]'::jsonb),
    ua.created_at,
    ua.updated_at
  FROM public.count_user_accounts ua
  JOIN auth.users u ON u.id=ua.user_id
  LEFT JOIN public.count_roles r ON r.id=ua.default_role_id
  GROUP BY ua.user_id,u.email,ua.display_name,ua.default_role_id,r.role_key,r.name,ua.status,ua.created_at,ua.updated_at
  ORDER BY ua.created_at DESC,lower(u.email::text),ua.user_id;
END;
$function$;

COMMIT;

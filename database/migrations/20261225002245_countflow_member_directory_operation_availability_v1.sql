-- Expose a non-sensitive, account-wide operation availability marker in the existing member directory.
-- It reveals only whether an active member's auth user has no active/assigned Counter or Supervisor link
-- to any other open operation. It does not reveal operation names or other-project details.
-- Existing auth, project visibility, role permission arrays, RLS and grants remain unchanged.
-- The marker is advisory UI data; the assignment RPC guards remain the final integrity boundary.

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
    || CASE
      WHEN m.status='active'
        AND counting_private.is_countflow_account_active(m.user_id)
        AND NOT EXISTS (
          SELECT 1
          FROM public.count_assignments a
          JOIN public.count_sessions s ON s.id=a.session_id
          JOIN public.count_members assigned_member ON assigned_member.id=a.member_id
          WHERE assigned_member.user_id=m.user_id
            AND s.status IN ('planned','active','paused','review')
            AND a.status IN ('assigned','active')
        )
        AND NOT EXISTS (
          SELECT 1
          FROM public.count_sessions s
          JOIN public.count_members assigned_supervisor ON assigned_supervisor.id=s.supervisor_member_id
          WHERE assigned_supervisor.user_id=m.user_id
            AND s.status IN ('planned','active','paused','review')
        )
      THEN ARRAY['count.operation.assignable']::text[]
      ELSE ARRAY[]::text[]
    END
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
$function$
;

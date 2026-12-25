-- Preserve count_members.status as project-membership state; expose account and operational availability independently.
-- v2 stays backward-compatible in shape but no longer coerces account-paused into membership-paused.
-- v3 adds explicit account_status and operational_availability for Admin pickers.
-- Operational availability is global across open CountFlow sessions: Counter assignment, Supervisor link, or active Recount task.
-- No user, membership, assignment, Auth identity, or QA data is modified.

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
    m.status,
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
        AND NOT EXISTS (
          SELECT 1 FROM public.count_recount_tasks rt
          JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id
          JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
          WHERE recount_member.user_id=m.user_id
            AND recount_session.status IN ('planned','active','paused','review')
            AND rt.status IN ('assigned','in_progress','escalated')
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
$function$;

CREATE OR REPLACE FUNCTION public.count_project_member_directory_v3(p_project_ids uuid[])
 RETURNS TABLE(id uuid, project_id uuid, user_id uuid, email text, display_name text, username text, role text, role_id uuid, role_name text, status text, membership_status text, account_status text, operational_availability text, last_seen_at timestamp with time zone, created_at timestamp with time zone, application_permissions text[])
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
    m.status,
    m.status,
    CASE WHEN counting_private.is_countflow_account_active(m.user_id) THEN 'active' ELSE 'paused' END,
    CASE
      WHEN NOT counting_private.is_countflow_account_active(m.user_id) THEN 'not_applicable'
      WHEN EXISTS (
        SELECT 1
        FROM public.count_assignments a
        JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
        JOIN public.count_members assigned_member ON assigned_member.id=a.member_id AND assigned_member.project_id=a.project_id
        WHERE assigned_member.user_id=m.user_id
          AND s.status IN ('planned','active','paused','review')
          AND a.status IN ('assigned','active')
      ) OR EXISTS (
        SELECT 1 FROM public.count_sessions s
        JOIN public.count_members assigned_supervisor ON assigned_supervisor.id=s.supervisor_member_id
        WHERE assigned_supervisor.user_id=m.user_id
          AND s.status IN ('planned','active','paused','review')
      ) OR EXISTS (
        SELECT 1 FROM public.count_recount_tasks rt
        JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id AND recount_session.project_id=rt.project_id
        JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id AND recount_member.project_id=rt.project_id
        WHERE recount_member.user_id=m.user_id
          AND recount_session.status IN ('planned','active','paused','review')
          AND rt.status IN ('assigned','in_progress','escalated')
      ) THEN 'busy'
      ELSE 'available'
    END,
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
        AND NOT EXISTS (
          SELECT 1 FROM public.count_recount_tasks rt
          JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id
          JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
          WHERE recount_member.user_id=m.user_id
            AND recount_session.status IN ('planned','active','paused','review')
            AND rt.status IN ('assigned','in_progress','escalated')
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
$function$;

REVOKE ALL ON FUNCTION public.count_project_member_directory_v3(uuid[]) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.count_project_member_directory_v3(uuid[]) FROM anon;
GRANT EXECUTE ON FUNCTION public.count_project_member_directory_v3(uuid[]) TO authenticated, service_role;

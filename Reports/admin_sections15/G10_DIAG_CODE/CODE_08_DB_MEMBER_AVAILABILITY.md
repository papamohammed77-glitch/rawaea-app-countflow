# Member directory and global availability — live Staging SQL
Project: `hfzznsiprnwkpayskzhu`.

## public.count_project_member_directory_v2(p_project_ids uuid[])
Live Staging definition. Line numbers are relative to `pg_get_functiondef` output.

```sql
-- 1: CREATE OR REPLACE FUNCTION public.count_project_member_directory_v2(p_project_ids uuid[])
-- 2:  RETURNS TABLE(id uuid, project_id uuid, user_id uuid, email text, display_name text, username text, role text, role_id uuid, role_name text, status text, last_seen_at timestamp with time zone, created_at timestamp with time zone, application_permissions text[])
-- 3:  LANGUAGE plpgsql
-- 4:  STABLE SECURITY DEFINER
-- 5:  SET search_path TO ''
-- 6: AS $function$
-- 7: BEGIN
-- 8:   IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
-- 9:   IF p_project_ids IS NULL OR cardinality(p_project_ids)=0 THEN RETURN; END IF;
-- 10:   IF cardinality(p_project_ids)>2000 THEN RAISE EXCEPTION 'PROJECT_SCOPE_TOO_LARGE'; END IF;
-- 11:   RETURN QUERY
-- 12:   SELECT
-- 13:     m.id,m.project_id,m.user_id,lower(u.email::text),m.display_name,m.username,
-- 14:     m.role,m.role_id,r.name,
-- 15:     m.status,
-- 16:     m.last_seen_at,m.created_at,
-- 17:     COALESCE(
-- 18:       array_agg(DISTINCT rp.permission_code)
-- 19:         FILTER (
-- 20:           WHERE m.status='active'
-- 21:             AND counting_private.is_countflow_account_active(m.user_id)
-- 22:             AND (rp.permission_code LIKE 'app.%'
-- 23:               OR rp.permission_code IN ('operation.read','operation.manage','team.read','team.manage','control.read'))
-- 24:         ),
-- 25:       ARRAY[]::text[]
-- 26:     )
-- 27:     || CASE
-- 28:       WHEN m.status='active'
-- 29:         AND counting_private.is_countflow_account_active(m.user_id)
-- 30:         AND NOT EXISTS (
-- 31:           SELECT 1
-- 32:           FROM public.count_assignments a
-- 33:           JOIN public.count_sessions s ON s.id=a.session_id
-- 34:           JOIN public.count_members assigned_member ON assigned_member.id=a.member_id
-- 35:           WHERE assigned_member.user_id=m.user_id
-- 36:             AND s.status IN ('planned','active','paused','review')
-- 37:             AND a.status IN ('assigned','active')
-- 38:         )
-- 39:         AND NOT EXISTS (
-- 40:           SELECT 1
-- 41:           FROM public.count_sessions s
-- 42:           JOIN public.count_members assigned_supervisor ON assigned_supervisor.id=s.supervisor_member_id
-- 43:           WHERE assigned_supervisor.user_id=m.user_id
-- 44:             AND s.status IN ('planned','active','paused','review')
-- 45:         )
-- 46:         AND NOT EXISTS (
-- 47:           SELECT 1 FROM public.count_recount_tasks rt
-- 48:           JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id
-- 49:           JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
-- 50:           WHERE recount_member.user_id=m.user_id
-- 51:             AND recount_session.status IN ('planned','active','paused','review')
-- 52:             AND rt.status IN ('assigned','in_progress','escalated')
-- 53:         )
-- 54:       THEN ARRAY['count.operation.assignable']::text[]
-- 55:       ELSE ARRAY[]::text[]
-- 56:     END
-- 57:   FROM public.count_members m
-- 58:   JOIN public.count_projects p ON p.id=m.project_id
-- 59:   JOIN auth.users u ON u.id=m.user_id
-- 60:   LEFT JOIN public.count_roles r ON r.id=m.role_id
-- 61:   LEFT JOIN public.count_role_permissions rp ON rp.role_id=r.id
-- 62:   WHERE m.project_id=ANY(p_project_ids)
-- 63:     AND NOT counting_private.is_platform_owner_actor(m.user_id)
-- 64:     AND (
-- 65:       counting_private.is_platform_owner()
-- 66:       OR counting_private.has_project_permission(m.project_id,'team.read')
-- 67:       OR counting_private.has_project_permission(m.project_id,'team.manage')
-- 68:       OR (
-- 69:         p.client_id IS NOT NULL
-- 70:         AND (
-- 71:           counting_private.has_client_permission(p.client_id,'client.members.read')
-- 72:           OR counting_private.has_client_permission(p.client_id,'role.manage')
-- 73:         )
-- 74:       )
-- 75:     )
-- 76:   GROUP BY m.id,m.project_id,m.user_id,u.email,m.display_name,m.username,
-- 77:     m.role,m.role_id,r.name,m.status,m.last_seen_at,m.created_at
-- 78:   ORDER BY m.created_at DESC,m.id;
-- 79: END;
-- 80: $function$
-- 81: 
```

## counting_private.is_countflow_account_active(p_user_id uuid)
Live Staging definition. Line numbers are relative to `pg_get_functiondef` output.

```sql
-- 1: CREATE OR REPLACE FUNCTION counting_private.is_countflow_account_active(p_user_id uuid)
-- 2:  RETURNS boolean
-- 3:  LANGUAGE sql
-- 4:  STABLE SECURITY DEFINER
-- 5:  SET search_path TO ''
-- 6: AS $function$
-- 7:   SELECT CASE
-- 8:     WHEN p_user_id IS NULL THEN false
-- 9:     WHEN counting_private.is_platform_owner_actor(p_user_id) THEN true
-- 10:     ELSE NOT EXISTS (
-- 11:       SELECT 1
-- 12:       FROM public.count_user_accounts ua
-- 13:       WHERE ua.user_id = p_user_id
-- 14:         AND ua.status <> 'active'
-- 15:     )
-- 16:   END;
-- 17: $function$
-- 18: 
```


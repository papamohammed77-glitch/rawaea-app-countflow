# Counter assignment RLS access helpers

Source: `rawaea-staging` `hfzznsiprnwkpayskzhu`, verbatim `pg_get_functiondef(oid)`.

## counting_private.can_read_count_assignment(p_project_id uuid, p_session_id uuid, p_member_id uuid)

**SECURITY:** DEFINER  
**ACL:** `{postgres=X/postgres,authenticated=X/postgres}`

```sql
CREATE OR REPLACE FUNCTION counting_private.can_read_count_assignment(p_project_id uuid, p_session_id uuid, p_member_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT
    counting_private.is_platform_owner()
    OR (
      counting_private.has_project_permission(p_project_id,'app.supervisor.access')
      AND counting_private.is_assigned_session_supervisor(p_session_id)
      AND EXISTS (
        SELECT 1
        FROM public.count_members target_member
        JOIN public.count_roles target_role ON target_role.id=target_member.role_id
        JOIN public.count_role_permissions target_permission ON target_permission.role_id=target_role.id
        WHERE target_member.id=p_member_id
          AND target_member.project_id=p_project_id
          AND target_member.status IN ('active','paused')
          AND target_role.role_key IS DISTINCT FROM 'supervisor'
          AND target_permission.permission_code='count.entry.create'
      )
    )
    OR (
      NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
      AND NOT EXISTS (
        SELECT 1 FROM public.count_members own_member
        WHERE own_member.id=p_member_id
          AND counting_private.is_platform_owner_actor(own_member.user_id)
      )
      AND (
        counting_private.has_project_permission(p_project_id,'team.read')
        OR counting_private.has_project_permission(p_project_id,'team.manage')
        OR counting_private.has_project_permission(p_project_id,'control.read')
        OR EXISTS (
          SELECT 1 FROM public.count_members own_member
          WHERE own_member.id=p_member_id
            AND own_member.user_id=(SELECT auth.uid())
            AND own_member.status='active'
        )
      )
    );
$function$

```

## counting_private.can_write_counter_assignment(p_project_id uuid, p_session_id uuid, p_member_id uuid)

**SECURITY:** DEFINER  
**ACL:** `{postgres=X/postgres,authenticated=X/postgres}`

```sql
CREATE OR REPLACE FUNCTION counting_private.can_write_counter_assignment(p_project_id uuid, p_session_id uuid, p_member_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT
    counting_private.is_platform_owner()
    OR (
      NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
      AND counting_private.is_supervisor(p_project_id)
    )
    OR (
      counting_private.has_project_permission(p_project_id,'app.supervisor.access')
      AND counting_private.is_assigned_session_supervisor(p_session_id)
      AND EXISTS (
        SELECT 1
        FROM public.count_members target_member
        JOIN public.count_roles target_role ON target_role.id=target_member.role_id
        JOIN public.count_role_permissions target_permission ON target_permission.role_id=target_role.id
        WHERE target_member.id=p_member_id
          AND target_member.project_id=p_project_id
          AND target_member.status='active'
          AND target_role.role_key IS DISTINCT FROM 'supervisor'
          AND target_permission.permission_code='count.entry.create'
      )
    );
$function$

```


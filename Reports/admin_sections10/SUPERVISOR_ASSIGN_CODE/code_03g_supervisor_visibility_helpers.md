# Supervisor assignment and session visibility helpers

Source: `rawaea-staging` `hfzznsiprnwkpayskzhu`, verbatim `pg_get_functiondef(oid)`.

## counting_private.is_assigned_session_supervisor(p_session_id uuid)

**SECURITY:** DEFINER  
**ACL:** `{postgres=X/postgres,authenticated=X/postgres}`

```sql
CREATE OR REPLACE FUNCTION counting_private.is_assigned_session_supervisor(p_session_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.count_sessions s
      JOIN public.count_members m
        ON m.id=s.supervisor_member_id
       AND m.project_id=s.project_id
      JOIN public.count_roles r
        ON r.id=m.role_id
       AND r.role_key='supervisor'
       AND r.is_system IS TRUE
       AND r.client_id IS NULL
       AND r.scope='project'
       AND r.is_active IS TRUE
      WHERE s.id=p_session_id
        AND m.user_id=(SELECT auth.uid())
        AND m.status='active'
        AND NOT counting_private.is_platform_owner_actor(m.user_id)
        AND counting_private.is_countflow_account_active(m.user_id)
        AND EXISTS (
          SELECT 1 FROM public.count_role_permissions rp
          WHERE rp.role_id=r.id AND rp.permission_code='app.supervisor.access'
        )
        AND EXISTS (
          SELECT 1 FROM public.count_role_permissions rp
          WHERE rp.role_id=r.id AND rp.permission_code='team.manage'
        )
        AND EXISTS (
          SELECT 1 FROM public.count_role_permissions rp
          WHERE rp.role_id=r.id AND rp.permission_code='operation.read'
        )
    );
$function$

```

## counting_private.can_read_count_session(p_session_id uuid)

**SECURITY:** DEFINER  
**ACL:** `{postgres=X/postgres,authenticated=X/postgres}`

```sql
CREATE OR REPLACE FUNCTION counting_private.can_read_count_session(p_session_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.count_sessions s
      WHERE s.id=p_session_id
        AND (
          counting_private.is_platform_owner()
          OR (
            counting_private.has_project_permission(s.project_id,'app.supervisor.access')
            AND counting_private.is_assigned_session_supervisor(s.id)
          )
          OR (
            NOT counting_private.has_project_permission(s.project_id,'app.supervisor.access')
            AND (
              (
                (
                  NOT counting_private.has_project_permission(s.project_id,'app.counter.access')
                  OR counting_private.has_project_permission(s.project_id,'app.monitoring.access')
                  OR counting_private.has_project_permission(s.project_id,'app.admin.access')
                )
                AND (
                  counting_private.has_project_permission(s.project_id,'operation.read')
                  OR counting_private.has_project_permission(s.project_id,'operation.manage')
                  OR counting_private.has_project_permission(s.project_id,'team.read')
                  OR counting_private.has_project_permission(s.project_id,'team.manage')
                  OR counting_private.has_project_permission(s.project_id,'control.read')
                )
              )
              OR EXISTS (
                SELECT 1
                FROM public.count_members m
                JOIN public.count_assignments a
                  ON a.member_id=m.id
                 AND a.project_id=m.project_id
                 AND a.session_id=s.id
                WHERE m.project_id=s.project_id
                  AND m.user_id=(SELECT auth.uid())
                  AND m.status='active'
                  AND counting_private.is_my_countflow_account_active()
                  AND a.status IN ('assigned','active','done')
                  AND (
                    a.location_id IS NOT NULL
                    OR coalesce(s.site_location_id,s.branch_location_id) IS NOT NULL
                  )
                  AND counting_private.has_project_permission(m.project_id,'count.entry.create')
              )
            )
          )
        )
    );
$function$

```


-- G16-A-FIX-2: project-scoped Supervisor read access to all open operations.
-- Read-only scope expansion. Exact assigned-session write authorization remains unchanged.
CREATE OR REPLACE FUNCTION counting_private.can_read_supervisor_session(p_session_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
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
          OR counting_private.is_assigned_session_supervisor(s.id)
          OR (
            counting_private.has_project_permission(s.project_id,'app.supervisor.access')
            AND counting_private.is_my_countflow_account_active()
            AND EXISTS (
              SELECT 1
              FROM public.count_members m
              JOIN public.count_roles r
                ON r.id=m.role_id
               AND r.role_key='supervisor'
               AND r.scope='project'
               AND r.client_id IS NULL
               AND r.is_active
              WHERE m.user_id=(SELECT auth.uid())
                AND m.project_id=s.project_id
                AND m.status='active'
                AND EXISTS (
                  SELECT 1 FROM public.count_role_permissions rp
                  WHERE rp.role_id=r.id AND rp.permission_code='team.manage'
                )
                AND EXISTS (
                  SELECT 1 FROM public.count_role_permissions rp
                  WHERE rp.role_id=r.id AND rp.permission_code='operation.read'
                )
            )
          )
        )
    );
$function$;

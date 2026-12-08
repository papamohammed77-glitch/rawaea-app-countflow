-- LVE-2026-12-08: allow an active account with the global Supervisor role to open
-- the Supervisor application shell before a project membership exists.
-- This function grants no project/data access; all operational reads and writes
-- remain gated by active project membership and existing RLS policies.
BEGIN;

CREATE OR REPLACE FUNCTION public.count_my_account_app_role(p_permission_code text)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT CASE
    WHEN (SELECT auth.uid()) IS NULL THEN false
    WHEN p_permission_code IS DISTINCT FROM 'app.supervisor.access' THEN false
    ELSE EXISTS (
      SELECT 1
      FROM public.count_user_accounts ua
      JOIN public.count_roles r ON r.id = ua.default_role_id
      WHERE ua.user_id = (SELECT auth.uid())
        AND ua.status = 'active'
        AND r.scope = 'project'
        AND r.client_id IS NULL
        AND r.role_key = 'supervisor'
        AND r.is_active
        AND EXISTS (
          SELECT 1 FROM public.count_role_permissions rp
          WHERE rp.role_id = r.id
            AND rp.permission_code = 'app.supervisor.access'
        )
        AND EXISTS (
          SELECT 1 FROM public.count_role_permissions rp
          WHERE rp.role_id = r.id
            AND rp.permission_code = 'team.manage'
        )
        AND EXISTS (
          SELECT 1 FROM public.count_role_permissions rp
          WHERE rp.role_id = r.id
            AND rp.permission_code IN ('operation.read', 'operation.manage')
        )
    )
  END;
$function$;

REVOKE ALL ON FUNCTION public.count_my_account_app_role(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_my_account_app_role(text) TO authenticated, service_role;

COMMIT;

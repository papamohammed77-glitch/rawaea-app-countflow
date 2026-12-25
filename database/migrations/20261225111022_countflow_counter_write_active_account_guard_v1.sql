-- Prevent a stopped CountFlow account from writing counter entries even while its membership row is still active.
-- Target membership must be active and the functional role must be Counter; this additional check enforces account state.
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
          AND counting_private.is_countflow_account_active(target_member.user_id)
          AND target_role.role_key='counter'
          AND target_permission.permission_code='count.entry.create'
          AND EXISTS (SELECT 1 FROM public.count_role_permissions counter_app WHERE counter_app.role_id=target_role.id AND counter_app.permission_code='app.counter.access')
      )
    );
$function$;

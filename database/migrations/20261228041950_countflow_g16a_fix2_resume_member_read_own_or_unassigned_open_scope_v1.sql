
CREATE OR REPLACE FUNCTION counting_private.supervisor_can_read_member(
 p_project_id uuid,
 p_target_member_id uuid
)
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
   FROM public.count_members supervisor_member
   JOIN public.count_roles supervisor_role
     ON supervisor_role.id=supervisor_member.role_id
    AND supervisor_role.role_key='supervisor'
    AND supervisor_role.scope='project'
    AND supervisor_role.is_system IS TRUE
    AND supervisor_role.client_id IS NULL
    AND supervisor_role.is_active IS TRUE
   WHERE supervisor_member.project_id=p_project_id
    AND supervisor_member.user_id=(SELECT auth.uid())
    AND supervisor_member.status='active'
    AND NOT counting_private.is_platform_owner_actor(supervisor_member.user_id)
    AND counting_private.is_countflow_account_active(supervisor_member.user_id)
    AND EXISTS (
     SELECT 1 FROM public.count_role_permissions rp
     WHERE rp.role_id=supervisor_role.id
       AND rp.permission_code='app.supervisor.access'
    )
    AND (
     supervisor_member.id=p_target_member_id
     OR EXISTS (
      SELECT 1
      FROM public.count_assignments a
      JOIN public.count_sessions s
        ON s.id=a.session_id AND s.project_id=a.project_id
      JOIN public.count_members target_member
        ON target_member.id=a.member_id
       AND target_member.project_id=a.project_id
      JOIN public.count_roles target_role
        ON target_role.id=target_member.role_id
      JOIN public.count_role_permissions target_permission
        ON target_permission.role_id=target_role.id
      WHERE a.project_id=p_project_id
       AND (
        s.supervisor_member_id=supervisor_member.id
        OR s.supervisor_member_id IS NULL
       )
       AND s.status IN ('planned','active','paused','review')
       AND a.member_id=p_target_member_id
       AND a.status IN ('assigned','active','paused','done')
       AND target_member.status IN ('active','paused')
       AND target_role.role_key IS DISTINCT FROM 'supervisor'
       AND target_permission.permission_code='count.entry.create'
     )
    )
  );
$function$;

COMMENT ON FUNCTION counting_private.supervisor_can_read_member(uuid,uuid)
IS 'Supervisor sees self and counters assigned through own or unassigned open project sessions only; another Supervisor''s session and all completed sessions remain hidden.';

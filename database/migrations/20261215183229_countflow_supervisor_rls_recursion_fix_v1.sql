
-- LVE-849 Phase 2C: break the mutual count_members <-> count_assignments RLS recursion.
-- All complex Supervisor-to-counter relationship checks run in narrowly scoped,
-- SECURITY DEFINER helpers owned by postgres; policies no longer self-join the RLS tables.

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
        AND supervisor_member.id IS NOT NULL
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
              AND s.supervisor_member_id=supervisor_member.id
              AND a.member_id=p_target_member_id
              AND a.status IN ('assigned','active','paused','done')
              AND target_member.status IN ('active','paused')
              AND target_role.role_key IS DISTINCT FROM 'supervisor'
              AND target_permission.permission_code='count.entry.create'
          )
        )
    );
$function$;

CREATE OR REPLACE FUNCTION counting_private.can_read_count_assignment(
  p_project_id uuid,
  p_session_id uuid,
  p_member_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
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
$function$;

CREATE OR REPLACE FUNCTION counting_private.can_write_counter_assignment(
  p_project_id uuid,
  p_session_id uuid,
  p_member_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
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
$function$;

CREATE OR REPLACE FUNCTION counting_private.supervisor_can_read_counter_presence(
  p_project_id uuid,
  p_session_id uuid,
  p_member_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT
    counting_private.has_project_permission(p_project_id,'app.supervisor.access')
    AND counting_private.is_assigned_session_supervisor(p_session_id)
    AND EXISTS (
      SELECT 1
      FROM public.count_assignments a
      JOIN public.count_members cm ON cm.id=a.member_id AND cm.project_id=a.project_id
      JOIN public.count_roles r ON r.id=cm.role_id
      JOIN public.count_role_permissions rp ON rp.role_id=r.id
      WHERE a.project_id=p_project_id
        AND a.session_id=p_session_id
        AND a.member_id=p_member_id
        AND a.status IN ('assigned','active','done')
        AND r.role_key IS DISTINCT FROM 'supervisor'
        AND rp.permission_code='count.entry.create'
    );
$function$;

CREATE OR REPLACE FUNCTION counting_private.can_read_count_presence(
  p_project_id uuid,
  p_session_id uuid,
  p_member_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT
    counting_private.is_platform_owner()
    OR counting_private.supervisor_can_read_counter_presence(p_project_id,p_session_id,p_member_id)
    OR (
      NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
      AND EXISTS (
        SELECT 1
        FROM public.count_members m
        WHERE m.id=p_member_id
          AND m.project_id=p_project_id
          AND NOT counting_private.is_platform_owner_actor(m.user_id)
          AND (
            counting_private.has_project_permission(p_project_id,'control.read')
            OR counting_private.has_project_permission(p_project_id,'team.read')
            OR counting_private.has_project_permission(p_project_id,'team.manage')
            OR counting_private.has_project_permission(p_project_id,'device.manage')
            OR (
              m.user_id=(SELECT auth.uid())
              AND (
                (
                  counting_private.has_project_permission(p_project_id,'app.counter.access')
                  AND counting_private.has_project_permission(p_project_id,'count.entry.create')
                )
                OR counting_private.has_project_permission(p_project_id,'control.read')
              )
            )
          )
      )
    );
$function$;

REVOKE ALL ON FUNCTION counting_private.supervisor_can_read_member(uuid,uuid) FROM PUBLIC,anon,service_role;
REVOKE ALL ON FUNCTION counting_private.can_read_count_assignment(uuid,uuid,uuid) FROM PUBLIC,anon,service_role;
REVOKE ALL ON FUNCTION counting_private.can_write_counter_assignment(uuid,uuid,uuid) FROM PUBLIC,anon,service_role;
REVOKE ALL ON FUNCTION counting_private.supervisor_can_read_counter_presence(uuid,uuid,uuid) FROM PUBLIC,anon,service_role;
REVOKE ALL ON FUNCTION counting_private.can_read_count_presence(uuid,uuid,uuid) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION counting_private.supervisor_can_read_member(uuid,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION counting_private.can_read_count_assignment(uuid,uuid,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION counting_private.can_write_counter_assignment(uuid,uuid,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION counting_private.supervisor_can_read_counter_presence(uuid,uuid,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION counting_private.can_read_count_presence(uuid,uuid,uuid) TO authenticated;

DROP POLICY IF EXISTS count_members_read ON public.count_members;
CREATE POLICY count_members_read ON public.count_members
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.is_my_countflow_account_active()
    AND NOT counting_private.is_platform_owner_actor(user_id)
    AND (
      user_id=(SELECT auth.uid())
      OR counting_private.supervisor_can_read_member(project_id,id)
      OR (
        NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
        AND (
          counting_private.has_project_permission(project_id,'team.read')
          OR counting_private.has_project_permission(project_id,'team.manage')
          OR counting_private.has_project_permission(project_id,'control.read')
        )
      )
    )
  )
);

DROP POLICY IF EXISTS count_assignments_read ON public.count_assignments;
CREATE POLICY count_assignments_read ON public.count_assignments
FOR SELECT TO authenticated
USING (
  counting_private.can_read_count_assignment(project_id,session_id,member_id)
);

DROP POLICY IF EXISTS count_assignments_insert ON public.count_assignments;
CREATE POLICY count_assignments_insert ON public.count_assignments
FOR INSERT TO authenticated
WITH CHECK (
  counting_private.can_write_counter_assignment(project_id,session_id,member_id)
);

DROP POLICY IF EXISTS count_assignments_update ON public.count_assignments;
CREATE POLICY count_assignments_update ON public.count_assignments
FOR UPDATE TO authenticated
USING (
  counting_private.can_write_counter_assignment(project_id,session_id,member_id)
)
WITH CHECK (
  counting_private.can_write_counter_assignment(project_id,session_id,member_id)
);

DROP POLICY IF EXISTS count_assignments_delete ON public.count_assignments;
CREATE POLICY count_assignments_delete ON public.count_assignments
FOR DELETE TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
    AND counting_private.is_supervisor(project_id)
  )
);

DROP POLICY IF EXISTS count_presence_read ON public.count_presence;
CREATE POLICY count_presence_read ON public.count_presence
FOR SELECT TO authenticated
USING (
  counting_private.can_read_count_presence(project_id,session_id,member_id)
);

COMMIT;

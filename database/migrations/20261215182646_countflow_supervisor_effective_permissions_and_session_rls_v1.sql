
-- LVE-849 Phase 2A: effective Supervisor permission boundary + session-scoped data RLS.
-- No new tables. Legacy raw grants on the built-in Supervisor role are masked by policy.

CREATE OR REPLACE FUNCTION counting_private.has_project_permission(
  p_project_id uuid,
  p_permission_code text
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT
    counting_private.is_countflow_account_active((SELECT auth.uid()))
    AND (
      counting_private.is_platform_owner()
      OR EXISTS (
        SELECT 1
        FROM public.count_members m
        JOIN public.count_projects p ON p.id=m.project_id
        JOIN public.count_roles r ON r.id=m.role_id
        WHERE m.project_id=p_project_id
          AND m.user_id=(SELECT auth.uid())
          AND m.status='active'
          AND r.scope='project'
          AND r.is_active
          AND (r.client_id IS NULL OR r.client_id=p.client_id)
          AND (
            (
              r.role_key='supervisor'
              AND r.is_system IS TRUE
              AND r.client_id IS NULL
              AND p_permission_code=ANY(ARRAY[
                'app.supervisor.access',
                'operation.read',
                'count.entry.read',
                'catalog.read',
                'project.read'
              ]::text[])
              AND EXISTS (
                SELECT 1 FROM public.count_role_permissions rp
                WHERE rp.role_id=r.id
                  AND rp.permission_code='app.supervisor.access'
              )
            )
            OR (
              r.role_key IS DISTINCT FROM 'supervisor'
              AND EXISTS (
                SELECT 1 FROM public.count_role_permissions rp
                WHERE rp.role_id=r.id
                  AND rp.permission_code=p_permission_code
              )
            )
          )
      )
      OR EXISTS (
        SELECT 1
        FROM public.count_projects p
        JOIN public.count_client_members cm ON cm.client_id=p.client_id
        JOIN public.count_roles r ON r.id=cm.role_id
        JOIN public.count_role_permissions rp ON rp.role_id=r.id
        WHERE p.id=p_project_id
          AND cm.user_id=(SELECT auth.uid())
          AND cm.status='active'
          AND r.scope='client'
          AND r.is_active
          AND rp.permission_code=p_permission_code
      )
    );
$function$;

CREATE OR REPLACE FUNCTION counting_private.is_assigned_session_supervisor(p_session_id uuid)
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
$function$;

REVOKE ALL ON FUNCTION counting_private.is_assigned_session_supervisor(uuid)
  FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION counting_private.is_assigned_session_supervisor(uuid)
  TO authenticated;

CREATE OR REPLACE FUNCTION public.count_my_project_app_memberships(p_permission_code text)
RETURNS TABLE(
  id uuid,
  project_id uuid,
  display_name text,
  username text,
  role text,
  role_id uuid,
  status text,
  created_at timestamptz
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT m.id,m.project_id,m.display_name,m.username,m.role,m.role_id,m.status,m.created_at
  FROM public.count_members m
  JOIN public.count_roles r ON r.id=m.role_id
  JOIN public.count_role_permissions app_grant ON app_grant.role_id=r.id
  WHERE (SELECT auth.uid()) IS NOT NULL
    AND counting_private.is_countflow_account_active((SELECT auth.uid()))
    AND m.user_id=(SELECT auth.uid())
    AND m.status='active'
    AND r.scope='project'
    AND r.is_active
    AND NOT counting_private.is_platform_owner_actor(m.user_id)
    AND p_permission_code IN ('app.supervisor.access','app.counter.access','app.monitoring.access')
    AND app_grant.permission_code=p_permission_code
    AND (
      (
        p_permission_code='app.supervisor.access'
        AND r.role_key='supervisor'
        AND EXISTS (
          SELECT 1 FROM public.count_role_permissions rp
          WHERE rp.role_id=r.id AND rp.permission_code='team.manage'
        )
        AND EXISTS (
          SELECT 1 FROM public.count_role_permissions rp
          WHERE rp.role_id=r.id AND rp.permission_code='operation.read'
        )
      )
      OR (
        p_permission_code='app.counter.access'
        AND counting_private.has_project_permission(m.project_id,'count.entry.create')
      )
      OR (
        p_permission_code='app.monitoring.access'
        AND counting_private.has_project_permission(m.project_id,'control.read')
      )
    )
  ORDER BY m.created_at,m.id;
$function$;

DO $admin_membership_guard$
DECLARE
  v_definition text;
  v_old text;
  v_new text;
BEGIN
  v_definition:=pg_get_functiondef('public.count_my_project_admin_memberships()'::regprocedure);
  v_old:='    AND r.is_active'||chr(10)||
         '    AND (r.client_id IS NULL OR r.client_id=p.client_id)';
  v_new:='    AND r.is_active'||chr(10)||
         '    AND r.role_key IS DISTINCT FROM ''supervisor'''||chr(10)||
         '    AND (r.client_id IS NULL OR r.client_id=p.client_id)';
  IF position(v_old IN v_definition)=0 THEN
    RAISE EXCEPTION 'LVE849_ADMIN_MEMBERSHIP_ROLE_EXCLUSION_ANCHOR_MISSING';
  END IF;
  EXECUTE replace(v_definition,v_old,v_new);
END;
$admin_membership_guard$;

CREATE OR REPLACE FUNCTION public.count_can_manage_project_members(p_project_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO ''
AS $function$
  SELECT counting_private.is_platform_owner()
    OR (
      NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
      AND counting_private.has_project_permission(p_project_id,'team.manage')
    );
$function$;

CREATE OR REPLACE FUNCTION public.count_can_read_operation_overview(p_project_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO ''
AS $function$
  SELECT counting_private.is_member(p_project_id)
    AND NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
    AND (
      counting_private.has_project_permission(p_project_id,'operation.read')
      OR counting_private.has_project_permission(p_project_id,'control.read')
      OR counting_private.has_project_permission(p_project_id,'team.manage')
    );
$function$;

CREATE OR REPLACE FUNCTION public.count_project_count_capable_members(p_project_id uuid)
RETURNS TABLE(id uuid,display_name text,username text)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  IF counting_private.has_project_permission(p_project_id,'app.supervisor.access') THEN
    IF NOT EXISTS (
      SELECT 1
      FROM public.count_sessions s
      WHERE s.project_id=p_project_id
        AND counting_private.is_assigned_session_supervisor(s.id)
    ) THEN
      RAISE EXCEPTION 'SUPERVISOR_OPERATION_ASSIGNMENT_REQUIRED';
    END IF;
  ELSIF NOT counting_private.has_project_permission(p_project_id,'team.read')
     AND NOT counting_private.has_project_permission(p_project_id,'team.manage') THEN
    RAISE EXCEPTION 'TEAM_READ_PERMISSION_REQUIRED';
  END IF;

  RETURN QUERY
  SELECT m.id,m.display_name,m.username
  FROM public.count_members m
  JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
  JOIN public.count_role_permissions rp
    ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
  WHERE m.project_id=p_project_id
    AND m.status='active'
    AND r.role_key IS DISTINCT FROM 'supervisor'
    AND counting_private.is_countflow_account_active(m.user_id)
    AND NOT counting_private.is_platform_owner_actor(m.user_id)
  ORDER BY m.display_name,m.id;
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.can_read_count_entry(
  p_project_id uuid,
  p_member_id uuid,
  p_session_id uuid,
  p_location_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND (
      counting_private.is_platform_owner()
      OR EXISTS (
        SELECT 1
        FROM public.count_members m
        WHERE m.id=p_member_id
          AND m.project_id=p_project_id
          AND NOT counting_private.is_platform_owner_actor(m.user_id)
          AND (
            (
              counting_private.has_project_permission(p_project_id,'app.supervisor.access')
              AND counting_private.is_assigned_session_supervisor(p_session_id)
            )
            OR (
              NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
              AND (
                counting_private.is_supervisor(p_project_id)
                OR counting_private.is_auditor(p_project_id)
              )
            )
            OR (
              m.user_id=(SELECT auth.uid())
              AND m.status='active'
              AND (
                (
                  p_location_id IS NOT NULL
                  AND counting_private.member_can_read_location_assignment(
                    p_session_id,m.id,p_location_id
                  )
                )
                OR (
                  p_location_id IS NULL
                  AND EXISTS (
                    SELECT 1
                    FROM public.count_assignments a
                    JOIN public.count_sessions s
                      ON s.id=a.session_id AND s.project_id=a.project_id
                    WHERE a.project_id=p_project_id
                      AND a.session_id=p_session_id
                      AND a.member_id=m.id
                      AND (
                        (s.status IN ('active','paused','review') AND a.status IN ('assigned','active','done'))
                        OR (s.status='completed' AND a.status='done')
                      )
                  )
                )
              )
            )
          )
      )
    );
$function$;

CREATE OR REPLACE FUNCTION counting_private.can_read_count_entry(p_entry_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND (
      counting_private.is_platform_owner()
      OR EXISTS (
        SELECT 1
        FROM public.count_entries e
        JOIN public.count_members m
          ON m.id=e.member_id AND m.project_id=e.project_id
        WHERE e.id=p_entry_id
          AND NOT counting_private.is_platform_owner_actor(m.user_id)
          AND (
            (
              counting_private.has_project_permission(e.project_id,'app.supervisor.access')
              AND counting_private.is_assigned_session_supervisor(e.session_id)
            )
            OR (
              NOT counting_private.has_project_permission(e.project_id,'app.supervisor.access')
              AND (
                counting_private.is_supervisor(e.project_id)
                OR counting_private.is_auditor(e.project_id)
              )
            )
            OR (
              m.user_id=(SELECT auth.uid())
              AND m.status='active'
              AND counting_private.member_can_read_location_assignment(
                e.session_id,m.id,e.location_id
              )
            )
          )
      )
    );
$function$;

CREATE OR REPLACE FUNCTION counting_private.can_access_recount_task(p_project uuid,p_member uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.count_members m
    JOIN public.count_roles r ON r.id=m.role_id
    WHERE m.project_id=p_project
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND r.role_key IS DISTINCT FROM 'supervisor'
      AND (
        m.id=p_member
        OR counting_private.has_project_permission(p_project,'team.read')
        OR counting_private.has_project_permission(p_project,'team.manage')
        OR counting_private.has_project_permission(p_project,'control.read')
      )
  );
$function$;

-- Counter assignment enforcement remains counter-only even though the legacy Supervisor
-- system role still contains a stale raw count.entry.create grant.
DO $counter_only_guards$
DECLARE
  v_definition text;
  v_old text;
  v_new text;
  v_signature text;
BEGIN
  v_definition:=pg_get_functiondef('counting_private.set_count_assignment_project_id()'::regprocedure);
  v_old:='       AND r.is_active IS TRUE';
  v_new:='       AND r.is_active IS TRUE'||chr(10)||
         '       AND r.role_key IS DISTINCT FROM ''supervisor''';
  IF position(v_old IN v_definition)=0 THEN
    RAISE EXCEPTION 'LVE849_COUNTER_ASSIGNMENT_GUARD_ANCHOR_MISSING';
  END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  v_definition:=pg_get_functiondef('public.count_team_add_members(uuid,uuid[])'::regprocedure);
  v_old:='WHERE m.project_id=v_project_id AND m.status=''active''';
  v_new:='WHERE m.project_id=v_project_id AND m.status=''active'''||chr(10)||
         '    AND r.role_key IS DISTINCT FROM ''supervisor''';
  IF position(v_old IN v_definition)=0 THEN
    RAISE EXCEPTION 'LVE849_TEAM_TEMPLATE_COUNTER_ONLY_ANCHOR_MISSING';
  END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  v_definition:=pg_get_functiondef('counting_private.count_team_assign_to_session_impl(uuid,uuid,boolean)'::regprocedure);
  v_old:='AND (r.id IS NULL OR rp.role_id IS NULL)';
  v_new:='AND (r.id IS NULL OR rp.role_id IS NULL OR r.role_key=''supervisor'')';
  IF position(v_old IN v_definition)=0 THEN
    RAISE EXCEPTION 'LVE849_TEAM_SESSION_COUNTER_ONLY_ANCHOR_MISSING';
  END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  v_definition:=pg_get_functiondef('public.count_rotate_session_member(uuid,uuid,uuid,text,uuid)'::regprocedure);
  v_old:='IF NOT counting_private.has_project_permission(v_project_id,''team.manage'')'||chr(10)||
         '     OR NOT counting_private.has_project_permission(v_project_id,''operation.manage'') THEN';
  v_new:='IF NOT ('||
         'counting_private.is_assigned_session_supervisor(p_session_id) '||
         'OR ('||
         'NOT counting_private.has_project_permission(v_project_id,''app.supervisor.access'') '||
         'AND counting_private.has_project_permission(v_project_id,''team.manage'') '||
         'AND counting_private.has_project_permission(v_project_id,''operation.manage'')'||
         ')) THEN';
  IF position(v_old IN v_definition)=0 THEN
    RAISE EXCEPTION 'LVE849_SESSION_ROTATION_AUTH_ANCHOR_MISSING';
  END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  v_definition:=pg_get_functiondef('public.count_touch_presence(uuid,text,text,text,text,text,uuid)'::regprocedure);
  v_old:='      OR counting_private.has_project_permission(m.project_id,''count.entry.read'')';
  v_new:='';
  IF position(v_old IN v_definition)=0 THEN
    RAISE EXCEPTION 'LVE849_PRESENCE_COUNT_READ_GRANT_ANCHOR_MISSING';
  END IF;
  EXECUTE replace(v_definition,v_old,v_new);
END;
$counter_only_guards$;

-- Session-level KPI/heatmap RPC authorization. Counts remain protected by the RLS
-- policies below, and count_assignments is now guaranteed counter-only.
DO $session_rpc_guards$
DECLARE
  v_definition text;
  v_old text;
  v_new text;
  v_signature text;
BEGIN
  v_old:='IF v_project IS NULL OR NOT counting_private.is_supervisor(v_project) THEN';
  v_new:='IF v_project IS NULL OR NOT ('||
    'counting_private.is_platform_owner() OR '||
    'counting_private.is_assigned_session_supervisor(p_session_id) OR '||
    '(NOT counting_private.has_project_permission(v_project,''app.supervisor.access'') AND '||
    '(counting_private.is_supervisor(v_project) OR counting_private.is_auditor(v_project)))) THEN';

  v_definition:=pg_get_functiondef('public.count_session_kpis(uuid)'::regprocedure);
  IF position(v_old IN v_definition)=0 THEN RAISE EXCEPTION 'LVE849_SESSION_KPI_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  v_definition:=pg_get_functiondef('public.count_session_heatmap(uuid)'::regprocedure);
  IF position(v_old IN v_definition)=0 THEN RAISE EXCEPTION 'LVE849_HEATMAP_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  v_old:='IF v_project_id IS NULL'||chr(10)||
         '     OR NOT counting_private.is_supervisor(v_project_id) THEN';
  v_new:='IF v_project_id IS NULL OR NOT ('||
    'counting_private.is_platform_owner() OR '||
    'counting_private.is_assigned_session_supervisor(p_session_id) OR '||
    '(NOT counting_private.has_project_permission(v_project_id,''app.supervisor.access'') AND '||
    '(counting_private.is_supervisor(v_project_id) OR counting_private.is_auditor(v_project_id)))) THEN';

  v_definition:=pg_get_functiondef('public.count_operation_member_kpis(uuid)'::regprocedure);
  IF position(v_old IN v_definition)=0 THEN RAISE EXCEPTION 'LVE849_MEMBER_KPI_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);
END;
$session_rpc_guards$;

-- Project membership is not an operation grant. A Supervisor sees only projects with
-- at least one operation explicitly linked to that membership.
DROP POLICY IF EXISTS count_projects_read ON public.count_projects;
CREATE POLICY count_projects_read ON public.count_projects
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(count_projects.id,'app.supervisor.access')
    AND EXISTS (
      SELECT 1
      FROM public.count_sessions s
      WHERE s.project_id=count_projects.id
        AND counting_private.is_assigned_session_supervisor(s.id)
    )
  )
  OR (
    NOT counting_private.has_project_permission(count_projects.id,'app.supervisor.access')
    AND counting_private.is_member(count_projects.id)
    AND (
      NOT counting_private.has_project_permission(count_projects.id,'app.counter.access')
      OR counting_private.has_project_permission(count_projects.id,'app.monitoring.access')
      OR counting_private.has_active_counter_catalog_assignment(count_projects.id)
    )
  )
);

DROP POLICY IF EXISTS count_locations_read ON public.count_locations;
CREATE POLICY count_locations_read ON public.count_locations
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(count_locations.project_id,'app.supervisor.access')
    AND EXISTS (
      SELECT 1
      FROM public.count_sessions s
      WHERE s.project_id=count_locations.project_id
        AND counting_private.is_assigned_session_supervisor(s.id)
        AND (
          (
            coalesce(s.site_location_id,s.branch_location_id) IS NULL
          )
          OR counting_private.session_location_in_scope(s.id,count_locations.id)
          OR counting_private.is_location_descendant_or_self(
            coalesce(s.site_location_id,s.branch_location_id),
            count_locations.id,
            s.project_id
          )
        )
    )
  )
  OR (
    NOT counting_private.has_project_permission(count_locations.project_id,'app.supervisor.access')
    AND (
      (
        NOT counting_private.has_project_permission(count_locations.project_id,'app.counter.access')
        OR counting_private.has_project_permission(count_locations.project_id,'app.monitoring.access')
        OR counting_private.has_project_permission(count_locations.project_id,'app.admin.access')
      )
      AND (
        counting_private.has_project_permission(count_locations.project_id,'location.manage')
        OR counting_private.has_project_permission(count_locations.project_id,'operation.read')
        OR counting_private.has_project_permission(count_locations.project_id,'operation.manage')
        OR counting_private.has_project_permission(count_locations.project_id,'team.read')
        OR counting_private.has_project_permission(count_locations.project_id,'team.manage')
        OR counting_private.has_project_permission(count_locations.project_id,'control.read')
      )
    )
  )
  OR counting_private.counter_can_read_location(count_locations.project_id,count_locations.id)
);

DROP POLICY IF EXISTS count_products_read ON public.count_products;
CREATE POLICY count_products_read ON public.count_products
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(count_products.project_id,'app.supervisor.access')
    AND EXISTS (
      SELECT 1
      FROM public.count_sessions s
      WHERE s.project_id=count_products.project_id
        AND counting_private.is_assigned_session_supervisor(s.id)
        AND (
          EXISTS (
            SELECT 1 FROM public.count_expected_balances eb
            WHERE eb.session_id=s.id AND eb.project_id=s.project_id
              AND eb.product_id=count_products.id
          )
          OR EXISTS (
            SELECT 1 FROM public.count_entries e
            WHERE e.session_id=s.id AND e.project_id=s.project_id
              AND e.product_id=count_products.id
          )
        )
    )
  )
  OR (
    NOT counting_private.has_project_permission(count_products.project_id,'app.supervisor.access')
    AND (
      (
        counting_private.is_member(count_products.project_id)
        AND (
          NOT counting_private.has_project_permission(count_products.project_id,'app.counter.access')
          OR counting_private.has_project_permission(count_products.project_id,'app.monitoring.access')
          OR counting_private.has_active_counter_catalog_assignment(count_products.project_id)
        )
      )
      OR (
        counting_private.is_my_countflow_account_active()
        AND counting_private.has_project_permission(count_products.project_id,'app.counter.access')
        AND counting_private.has_project_permission(count_products.project_id,'count.entry.create')
        AND EXISTS (
          SELECT 1
          FROM public.count_entries e
          JOIN public.count_sessions s ON s.id=e.session_id AND s.project_id=e.project_id
          JOIN public.count_members m ON m.id=e.member_id AND m.project_id=e.project_id
          JOIN public.count_assignments a
            ON a.session_id=e.session_id AND a.project_id=e.project_id AND a.member_id=e.member_id
          WHERE e.project_id=count_products.project_id
            AND e.product_id=count_products.id
            AND m.user_id=(SELECT auth.uid())
            AND m.status='active'
            AND s.status='completed'
            AND a.status='done'
            AND counting_private.counter_can_read_location(e.project_id,e.location_id)
        )
      )
    )
  )
);

DROP POLICY IF EXISTS count_members_read ON public.count_members;
CREATE POLICY count_members_read ON public.count_members
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.is_my_countflow_account_active()
    AND NOT counting_private.is_platform_owner_actor(count_members.user_id)
    AND (
      count_members.user_id=(SELECT auth.uid())
      OR (
        counting_private.has_project_permission(count_members.project_id,'app.supervisor.access')
        AND EXISTS (
          SELECT 1
          FROM public.count_assignments a
          JOIN public.count_sessions s
            ON s.id=a.session_id AND s.project_id=a.project_id
          JOIN public.count_roles r ON r.id=count_members.role_id
          JOIN public.count_role_permissions rp ON rp.role_id=r.id
          WHERE a.project_id=count_members.project_id
            AND a.member_id=count_members.id
            AND a.status IN ('assigned','active','paused','done')
            AND r.role_key IS DISTINCT FROM 'supervisor'
            AND rp.permission_code='count.entry.create'
            AND counting_private.is_assigned_session_supervisor(s.id)
        )
      )
      OR (
        NOT counting_private.has_project_permission(count_members.project_id,'app.supervisor.access')
        AND (
          counting_private.has_project_permission(count_members.project_id,'team.read')
          OR counting_private.has_project_permission(count_members.project_id,'team.manage')
          OR counting_private.has_project_permission(count_members.project_id,'control.read')
        )
      )
    )
  )
);

DROP POLICY IF EXISTS count_assignments_read ON public.count_assignments;
CREATE POLICY count_assignments_read ON public.count_assignments
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(count_assignments.project_id,'app.supervisor.access')
    AND counting_private.is_assigned_session_supervisor(count_assignments.session_id)
    AND EXISTS (
      SELECT 1
      FROM public.count_members target_member
      JOIN public.count_roles target_role ON target_role.id=target_member.role_id
      JOIN public.count_role_permissions rp ON rp.role_id=target_role.id
      WHERE target_member.id=count_assignments.member_id
        AND target_member.project_id=count_assignments.project_id
        AND target_role.role_key IS DISTINCT FROM 'supervisor'
        AND rp.permission_code='count.entry.create'
    )
  )
  OR (
    NOT counting_private.has_project_permission(count_assignments.project_id,'app.supervisor.access')
    AND NOT EXISTS (
      SELECT 1 FROM public.count_members own_member
      WHERE own_member.id=count_assignments.member_id
        AND counting_private.is_platform_owner_actor(own_member.user_id)
    )
    AND (
      counting_private.has_project_permission(count_assignments.project_id,'team.read')
      OR counting_private.has_project_permission(count_assignments.project_id,'team.manage')
      OR counting_private.has_project_permission(count_assignments.project_id,'control.read')
      OR EXISTS (
        SELECT 1 FROM public.count_members own_member
        WHERE own_member.id=count_assignments.member_id
          AND own_member.user_id=(SELECT auth.uid())
          AND own_member.status='active'
      )
    )
  )
);

DROP POLICY IF EXISTS count_assignments_insert ON public.count_assignments;
CREATE POLICY count_assignments_insert ON public.count_assignments
FOR INSERT TO authenticated
WITH CHECK (
  counting_private.is_platform_owner()
  OR (
    NOT counting_private.has_project_permission(count_assignments.project_id,'app.supervisor.access')
    AND counting_private.is_supervisor(count_assignments.project_id)
  )
  OR (
    counting_private.has_project_permission(count_assignments.project_id,'app.supervisor.access')
    AND counting_private.is_assigned_session_supervisor(count_assignments.session_id)
    AND EXISTS (
      SELECT 1
      FROM public.count_members target_member
      JOIN public.count_roles target_role ON target_role.id=target_member.role_id
      JOIN public.count_role_permissions rp ON rp.role_id=target_role.id
      WHERE target_member.id=count_assignments.member_id
        AND target_member.project_id=count_assignments.project_id
        AND target_member.status='active'
        AND target_role.role_key IS DISTINCT FROM 'supervisor'
        AND rp.permission_code='count.entry.create'
    )
  )
);

DROP POLICY IF EXISTS count_assignments_update ON public.count_assignments;
CREATE POLICY count_assignments_update ON public.count_assignments
FOR UPDATE TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    NOT counting_private.has_project_permission(count_assignments.project_id,'app.supervisor.access')
    AND counting_private.is_supervisor(count_assignments.project_id)
  )
  OR (
    counting_private.has_project_permission(count_assignments.project_id,'app.supervisor.access')
    AND counting_private.is_assigned_session_supervisor(count_assignments.session_id)
    AND EXISTS (
      SELECT 1
      FROM public.count_members target_member
      JOIN public.count_roles target_role ON target_role.id=target_member.role_id
      JOIN public.count_role_permissions rp ON rp.role_id=target_role.id
      WHERE target_member.id=count_assignments.member_id
        AND target_member.project_id=count_assignments.project_id
        AND target_member.status='active'
        AND target_role.role_key IS DISTINCT FROM 'supervisor'
        AND rp.permission_code='count.entry.create'
    )
  )
)
WITH CHECK (
  counting_private.is_platform_owner()
  OR (
    NOT counting_private.has_project_permission(count_assignments.project_id,'app.supervisor.access')
    AND counting_private.is_supervisor(count_assignments.project_id)
  )
  OR (
    counting_private.has_project_permission(count_assignments.project_id,'app.supervisor.access')
    AND counting_private.is_assigned_session_supervisor(count_assignments.session_id)
    AND EXISTS (
      SELECT 1
      FROM public.count_members target_member
      JOIN public.count_roles target_role ON target_role.id=target_member.role_id
      JOIN public.count_role_permissions rp ON rp.role_id=target_role.id
      WHERE target_member.id=count_assignments.member_id
        AND target_member.project_id=count_assignments.project_id
        AND target_member.status='active'
        AND target_role.role_key IS DISTINCT FROM 'supervisor'
        AND rp.permission_code='count.entry.create'
    )
  )
);

DROP POLICY IF EXISTS count_assignments_delete ON public.count_assignments;
CREATE POLICY count_assignments_delete ON public.count_assignments
FOR DELETE TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    NOT counting_private.has_project_permission(count_assignments.project_id,'app.supervisor.access')
    AND counting_private.is_supervisor(count_assignments.project_id)
  )
);

DROP POLICY IF EXISTS count_locations_read ON public.count_locations;
CREATE POLICY count_locations_read ON public.count_locations
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(count_locations.project_id,'app.supervisor.access')
    AND EXISTS (
      SELECT 1
      FROM public.count_sessions s
      WHERE s.project_id=count_locations.project_id
        AND counting_private.is_assigned_session_supervisor(s.id)
        AND (
          coalesce(s.site_location_id,s.branch_location_id) IS NULL
          OR counting_private.session_location_in_scope(s.id,count_locations.id)
          OR counting_private.is_location_descendant_or_self(
            coalesce(s.site_location_id,s.branch_location_id),
            count_locations.id,
            s.project_id
          )
        )
    )
  )
  OR (
    NOT counting_private.has_project_permission(count_locations.project_id,'app.supervisor.access')
    AND (
      (
        NOT counting_private.has_project_permission(count_locations.project_id,'app.counter.access')
        OR counting_private.has_project_permission(count_locations.project_id,'app.monitoring.access')
        OR counting_private.has_project_permission(count_locations.project_id,'app.admin.access')
      )
      AND (
        counting_private.has_project_permission(count_locations.project_id,'location.manage')
        OR counting_private.has_project_permission(count_locations.project_id,'operation.read')
        OR counting_private.has_project_permission(count_locations.project_id,'operation.manage')
        OR counting_private.has_project_permission(count_locations.project_id,'team.read')
        OR counting_private.has_project_permission(count_locations.project_id,'team.manage')
        OR counting_private.has_project_permission(count_locations.project_id,'control.read')
      )
    )
  )
  OR counting_private.counter_can_read_location(count_locations.project_id,count_locations.id)
);

DROP POLICY IF EXISTS count_expected_read ON public.count_expected_balances;
CREATE POLICY count_expected_read ON public.count_expected_balances
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(count_expected_balances.project_id,'app.supervisor.access')
    AND counting_private.is_assigned_session_supervisor(count_expected_balances.session_id)
  )
  OR (
    NOT counting_private.has_project_permission(count_expected_balances.project_id,'app.supervisor.access')
    AND counting_private.is_supervisor(count_expected_balances.project_id)
  )
);

DROP POLICY IF EXISTS count_entry_images_read ON public.count_entry_images;
CREATE POLICY count_entry_images_read ON public.count_entry_images
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR EXISTS (
    SELECT 1
    FROM public.count_entries e
    JOIN public.count_members m ON m.id=e.member_id AND m.project_id=e.project_id
    WHERE e.id=count_entry_images.entry_id
      AND e.project_id=count_entry_images.project_id
      AND NOT counting_private.is_platform_owner_actor(m.user_id)
      AND (
        (
          m.user_id=(SELECT auth.uid())
          AND m.status='active'
          AND counting_private.member_can_read_location_assignment(e.session_id,m.id,e.location_id)
        )
        OR (
          counting_private.has_project_permission(e.project_id,'app.supervisor.access')
          AND counting_private.is_assigned_session_supervisor(e.session_id)
        )
        OR counting_private.is_auditor(e.project_id)
        OR (
          NOT counting_private.has_project_permission(e.project_id,'app.supervisor.access')
          AND counting_private.is_supervisor(e.project_id)
        )
      )
  )
);

DROP POLICY IF EXISTS count_presence_read ON public.count_presence;
CREATE POLICY count_presence_read ON public.count_presence
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(count_presence.project_id,'app.supervisor.access')
    AND counting_private.is_assigned_session_supervisor(count_presence.session_id)
    AND EXISTS (
      SELECT 1
      FROM public.count_assignments a
      JOIN public.count_members m ON m.id=a.member_id AND m.project_id=a.project_id
      JOIN public.count_roles r ON r.id=m.role_id
      JOIN public.count_role_permissions rp ON rp.role_id=r.id
      WHERE a.session_id=count_presence.session_id
        AND a.project_id=count_presence.project_id
        AND a.member_id=count_presence.member_id
        AND a.status IN ('assigned','active','done')
        AND r.role_key IS DISTINCT FROM 'supervisor'
        AND rp.permission_code='count.entry.create'
    )
  )
  OR (
    NOT counting_private.has_project_permission(count_presence.project_id,'app.supervisor.access')
    AND EXISTS (
      SELECT 1 FROM public.count_members m
      WHERE m.id=count_presence.member_id
        AND m.project_id=count_presence.project_id
        AND NOT counting_private.is_platform_owner_actor(m.user_id)
        AND (
          counting_private.has_project_permission(count_presence.project_id,'control.read')
          OR counting_private.has_project_permission(count_presence.project_id,'team.read')
          OR counting_private.has_project_permission(count_presence.project_id,'team.manage')
          OR counting_private.has_project_permission(count_presence.project_id,'device.manage')
          OR (
            m.user_id=(SELECT auth.uid())
            AND (
              (
                counting_private.has_project_permission(count_presence.project_id,'app.counter.access')
                AND counting_private.has_project_permission(count_presence.project_id,'count.entry.create')
              )
              OR counting_private.has_project_permission(count_presence.project_id,'control.read')
            )
          )
        )
    )
  )
);

DROP POLICY IF EXISTS count_presence_write_self_insert ON public.count_presence;
CREATE POLICY count_presence_write_self_insert ON public.count_presence
FOR INSERT TO authenticated
WITH CHECK (
  counting_private.is_member(count_presence.project_id)
  AND EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=count_presence.member_id
      AND m.project_id=count_presence.project_id
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND (
        (
          counting_private.has_project_permission(m.project_id,'app.counter.access')
          AND counting_private.has_project_permission(m.project_id,'count.entry.create')
        )
        OR counting_private.has_project_permission(m.project_id,'control.read')
      )
  )
);

DROP POLICY IF EXISTS count_presence_write_self_update ON public.count_presence;
CREATE POLICY count_presence_write_self_update ON public.count_presence
FOR UPDATE TO authenticated
USING (
  counting_private.is_member(count_presence.project_id)
  AND EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=count_presence.member_id
      AND m.project_id=count_presence.project_id
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND (
        (
          counting_private.has_project_permission(m.project_id,'app.counter.access')
          AND counting_private.has_project_permission(m.project_id,'count.entry.create')
        )
        OR counting_private.has_project_permission(m.project_id,'control.read')
      )
  )
)
WITH CHECK (
  counting_private.is_member(count_presence.project_id)
  AND EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=count_presence.member_id
      AND m.project_id=count_presence.project_id
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND (
        (
          counting_private.has_project_permission(m.project_id,'app.counter.access')
          AND counting_private.has_project_permission(m.project_id,'count.entry.create')
        )
        OR counting_private.has_project_permission(m.project_id,'control.read')
      )
  )
);

DROP POLICY IF EXISTS count_devices_read ON public.count_devices;
CREATE POLICY count_devices_read ON public.count_devices
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(count_devices.project_id,'app.supervisor.access')
    AND EXISTS (
      SELECT 1
      FROM public.count_assignments a
      JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
      JOIN public.count_members m ON m.id=a.member_id AND m.project_id=a.project_id
      JOIN public.count_roles r ON r.id=m.role_id
      JOIN public.count_role_permissions rp ON rp.role_id=r.id
      WHERE a.project_id=count_devices.project_id
        AND a.member_id=count_devices.member_id
        AND a.status IN ('assigned','active','done')
        AND r.role_key IS DISTINCT FROM 'supervisor'
        AND rp.permission_code='count.entry.create'
        AND counting_private.is_assigned_session_supervisor(s.id)
    )
  )
  OR (
    NOT counting_private.has_project_permission(count_devices.project_id,'app.supervisor.access')
    AND EXISTS (
      SELECT 1 FROM public.count_members m
      WHERE m.id=count_devices.member_id
        AND m.project_id=count_devices.project_id
        AND NOT counting_private.is_platform_owner_actor(m.user_id)
        AND (
          counting_private.has_project_permission(count_devices.project_id,'control.read')
          OR counting_private.has_project_permission(count_devices.project_id,'team.read')
          OR counting_private.has_project_permission(count_devices.project_id,'team.manage')
          OR counting_private.has_project_permission(count_devices.project_id,'device.manage')
          OR m.user_id=(SELECT auth.uid())
        )
    )
  )
);

DROP POLICY IF EXISTS count_shelf_images_read ON public.count_shelf_images;
CREATE POLICY count_shelf_images_read ON public.count_shelf_images
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(count_shelf_images.project_id,'app.supervisor.access')
    AND counting_private.is_assigned_session_supervisor(count_shelf_images.session_id)
  )
  OR counting_private.is_auditor(count_shelf_images.project_id)
  OR EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=count_shelf_images.member_id
      AND m.project_id=count_shelf_images.project_id
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND counting_private.is_my_countflow_account_active()
      AND counting_private.member_can_read_location_assignment(
        count_shelf_images.session_id,m.id,count_shelf_images.location_id
      )
  )
);

DROP POLICY IF EXISTS count_pending_intakes_read ON public.count_pending_intakes;
CREATE POLICY count_pending_intakes_read ON public.count_pending_intakes
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(count_pending_intakes.project_id,'app.supervisor.access')
    AND counting_private.is_assigned_session_supervisor(count_pending_intakes.session_id)
  )
  OR (
    NOT counting_private.has_project_permission(count_pending_intakes.project_id,'app.supervisor.access')
    AND (
      counting_private.has_project_permission(count_pending_intakes.project_id,'control.read')
      OR counting_private.has_project_permission(count_pending_intakes.project_id,'count.pending.resolve')
      OR counting_private.has_project_permission(count_pending_intakes.project_id,'operation.manage')
      OR counting_private.has_project_permission(count_pending_intakes.project_id,'team.manage')
    )
  )
  OR EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=count_pending_intakes.member_id
      AND m.project_id=count_pending_intakes.project_id
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND counting_private.has_project_permission(m.project_id,'app.counter.access')
      AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  )
);

DROP POLICY IF EXISTS count_pending_intake_resolutions_read ON public.count_pending_intake_resolutions;
CREATE POLICY count_pending_intake_resolutions_read ON public.count_pending_intake_resolutions
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(count_pending_intake_resolutions.project_id,'app.supervisor.access')
    AND counting_private.is_assigned_session_supervisor(count_pending_intake_resolutions.session_id)
  )
  OR (
    NOT counting_private.has_project_permission(count_pending_intake_resolutions.project_id,'app.supervisor.access')
    AND (
      counting_private.has_project_permission(count_pending_intake_resolutions.project_id,'control.read')
      OR counting_private.has_project_permission(count_pending_intake_resolutions.project_id,'count.pending.resolve')
      OR counting_private.has_project_permission(count_pending_intake_resolutions.project_id,'operation.manage')
      OR counting_private.has_project_permission(count_pending_intake_resolutions.project_id,'team.manage')
    )
  )
  OR EXISTS (
    SELECT 1
    FROM public.count_pending_intakes i
    JOIN public.count_members m ON m.id=i.member_id AND m.project_id=i.project_id
    WHERE i.id=count_pending_intake_resolutions.intake_id
      AND i.project_id=count_pending_intake_resolutions.project_id
      AND i.session_id=count_pending_intake_resolutions.session_id
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND counting_private.has_project_permission(m.project_id,'app.counter.access')
      AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  )
);

DROP POLICY IF EXISTS count_alerts_read ON public.count_alerts;
CREATE POLICY count_alerts_read ON public.count_alerts
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    NOT counting_private.is_platform_owner_actor(count_alerts.acknowledged_by)
    AND NOT counting_private.is_platform_owner_actor(count_alerts.resolved_by)
    AND (
      (
        counting_private.has_project_permission(count_alerts.project_id,'app.supervisor.access')
        AND counting_private.is_assigned_session_supervisor(count_alerts.session_id)
      )
      OR (
        NOT counting_private.has_project_permission(count_alerts.project_id,'app.supervisor.access')
        AND (
          counting_private.has_project_permission(count_alerts.project_id,'alerts.manage')
          OR counting_private.has_project_permission(count_alerts.project_id,'control.read')
        )
      )
    )
  )
);

-- Prevent the legacy role's raw count.entry.create grant from making Supervisor a Counter.
DO $counter_assignment_guard$
DECLARE
  v_definition text;
  v_old text;
  v_new text;
BEGIN
  v_definition:=pg_get_functiondef('counting_private.set_count_assignment_project_id()'::regprocedure);
  v_old:='       AND r.is_active IS TRUE';
  v_new:='       AND r.is_active IS TRUE'||chr(10)||
         '       AND r.role_key IS DISTINCT FROM ''supervisor''';
  IF position(v_old IN v_definition)=0 THEN
    RAISE EXCEPTION 'LVE849_COUNTER_TRIGGER_EXCLUSION_ANCHOR_MISSING';
  END IF;
  EXECUTE replace(v_definition,v_old,v_new);
END;
$counter_assignment_guard$;

COMMIT;

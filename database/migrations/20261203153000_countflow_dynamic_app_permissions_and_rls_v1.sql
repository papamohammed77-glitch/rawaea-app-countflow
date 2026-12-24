-- CountFlow: permission-driven application dependencies and RLS for dynamic roles.
-- No row data is modified. Only function definitions and row-level security policies change.
BEGIN;

CREATE OR REPLACE FUNCTION public.count_my_project_app_memberships(p_permission_code text)
RETURNS TABLE(id uuid, project_id uuid, display_name text, username text, role text, role_id uuid, status text, created_at timestamptz)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
  SELECT m.id,m.project_id,m.display_name,m.username,m.role,m.role_id,m.status,m.created_at
  FROM public.count_members m
  JOIN public.count_roles r ON r.id=m.role_id
  JOIN public.count_role_permissions app_grant ON app_grant.role_id=r.id
  WHERE (SELECT auth.uid()) IS NOT NULL
    AND m.user_id=(SELECT auth.uid()) AND m.status='active'
    AND r.scope='project' AND r.is_active
    AND NOT counting_private.is_platform_owner_actor(m.user_id)
    AND p_permission_code IN ('app.supervisor.access','app.counter.access','app.monitoring.access')
    AND app_grant.permission_code=p_permission_code
    AND (
      (p_permission_code='app.supervisor.access'
        AND counting_private.has_project_permission(m.project_id,'team.manage')
        AND (counting_private.has_project_permission(m.project_id,'operation.read')
          OR counting_private.has_project_permission(m.project_id,'operation.manage')))
      OR (p_permission_code='app.counter.access'
        AND counting_private.has_project_permission(m.project_id,'count.entry.create'))
      OR (p_permission_code='app.monitoring.access'
        AND counting_private.has_project_permission(m.project_id,'control.read'))
    )
  ORDER BY m.created_at,m.id;
$function$;

CREATE OR REPLACE FUNCTION public.count_can_assign_project_role(p_project_id uuid,p_role_id uuid)
RETURNS boolean LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE v_client_id uuid; v_role_client_id uuid; v_role_key text; v_role_scope text; v_role_active boolean;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RETURN false; END IF;
  SELECT p.client_id INTO v_client_id FROM public.count_projects p WHERE p.id=p_project_id;
  IF NOT FOUND THEN RETURN false; END IF;
  SELECT r.client_id,r.role_key,r.scope,r.is_active INTO v_role_client_id,v_role_key,v_role_scope,v_role_active
  FROM public.count_roles r WHERE r.id=p_role_id;
  IF NOT FOUND OR v_role_active IS DISTINCT FROM true OR v_role_scope IS DISTINCT FROM 'project'
     OR (v_role_client_id IS NOT NULL AND v_role_client_id IS DISTINCT FROM v_client_id)
     OR v_role_key='client_admin' THEN RETURN false; END IF;

  IF EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code='app.counter.access')
     AND NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code='count.entry.create') THEN RETURN false; END IF;
  IF EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code='app.supervisor.access')
     AND (NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code='team.manage')
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code IN ('operation.read','operation.manage'))) THEN RETURN false; END IF;
  IF EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code='app.monitoring.access')
     AND NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code='control.read') THEN RETURN false; END IF;
  IF EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code='app.admin.access')
     AND NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code IN ('operation.read','operation.manage','team.read','team.manage','control.read')) THEN RETURN false; END IF;

  IF counting_private.is_platform_owner() THEN RETURN true; END IF;
  IF v_client_id IS NOT NULL AND counting_private.has_client_permission(v_client_id,'role.manage') THEN RETURN true; END IF;
  IF NOT counting_private.has_project_permission(p_project_id,'team.manage') THEN RETURN false; END IF;
  IF EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code IN (
    'team.manage','operation.manage','app.admin.access','app.supervisor.access','app.monitoring.access','control.read',
    'role.manage','client.members.manage','client.members.read','client.manage','project.manage','project.create',
    'location.manage','device.manage','alerts.manage','export.create','reconciliation.approve','platform.license.manage'
  )) THEN RETURN false; END IF;
  RETURN true;
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_update_role_permissions(p_role_id uuid,p_permission_codes text[])
RETURNS jsonb LANGUAGE plpgsql SET search_path TO ''
AS $function$
DECLARE v_role public.count_roles; v_invalid text[]; v_count integer; v_codes text[]:=coalesce(p_permission_codes,ARRAY[]::text[]);
BEGIN
  SELECT r.id,r.client_id,r.is_system,r.is_active,r.scope INTO v_role FROM public.count_roles r WHERE r.id=p_role_id;
  IF NOT FOUND OR v_role.client_id IS NULL OR v_role.is_system OR NOT v_role.is_active THEN RAISE EXCEPTION 'CUSTOM_CLIENT_ROLE_NOT_FOUND_OR_NOT_EDITABLE'; END IF;
  IF NOT counting_private.has_client_permission(v_role.client_id,'role.manage') THEN RAISE EXCEPTION 'ROLE_MANAGE_PERMISSION_REQUIRED'; END IF;
  SELECT array_agg(x.code) INTO v_invalid
  FROM (SELECT DISTINCT unnest(v_codes) AS code) x LEFT JOIN public.count_permissions p ON p.code=x.code
  WHERE p.code IS NULL OR p.scope='platform'
     OR (v_role.scope='project' AND p.scope<>'project')
     OR (p.code IN ('client.members.manage','client.manage','role.manage') AND NOT counting_private.is_platform_owner());
  IF v_invalid IS NOT NULL THEN RAISE EXCEPTION 'INVALID_OR_ESCALATED_ROLE_PERMISSIONS:%',array_to_string(v_invalid,','); END IF;

  IF 'app.counter.access'=ANY(v_codes) AND NOT 'count.entry.create'=ANY(v_codes) THEN RAISE EXCEPTION 'APP_COUNTER_REQUIRES_COUNT_ENTRY_CREATE'; END IF;
  IF 'app.supervisor.access'=ANY(v_codes)
     AND (NOT 'team.manage'=ANY(v_codes) OR NOT ('operation.read'=ANY(v_codes) OR 'operation.manage'=ANY(v_codes))) THEN
    RAISE EXCEPTION 'APP_SUPERVISOR_REQUIRES_TEAM_AND_OPERATION_ACCESS';
  END IF;
  IF 'app.monitoring.access'=ANY(v_codes) AND NOT 'control.read'=ANY(v_codes) THEN RAISE EXCEPTION 'APP_MONITORING_REQUIRES_CONTROL_READ'; END IF;
  IF 'app.admin.access'=ANY(v_codes)
     AND NOT ('operation.read'=ANY(v_codes) OR 'operation.manage'=ANY(v_codes) OR 'team.read'=ANY(v_codes) OR 'team.manage'=ANY(v_codes) OR 'control.read'=ANY(v_codes)) THEN
    RAISE EXCEPTION 'APP_ADMIN_REQUIRES_SCREEN_PERMISSION';
  END IF;

  DELETE FROM public.count_role_permissions WHERE role_id=p_role_id;
  INSERT INTO public.count_role_permissions(role_id,permission_code)
  SELECT p_role_id,x.code FROM (SELECT DISTINCT unnest(v_codes) AS code) x;
  GET DIAGNOSTICS v_count=ROW_COUNT;
  UPDATE public.count_roles SET updated_by=(SELECT auth.uid()) WHERE id=p_role_id;
  RETURN jsonb_build_object('role_id',p_role_id,'permission_count',v_count);
END;
$function$;

CREATE OR REPLACE FUNCTION counting_private.can_access_recount_task(p_project uuid,p_member uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.project_id=p_project AND m.user_id=(SELECT auth.uid()) AND m.status='active'
      AND (m.id=p_member
        OR counting_private.has_project_permission(p_project,'team.read')
        OR counting_private.has_project_permission(p_project,'team.manage')
        OR counting_private.has_project_permission(p_project,'control.read'))
  );
$function$;

CREATE OR REPLACE FUNCTION public.count_is_supervisor(p_project uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$ SELECT counting_private.is_supervisor(p_project); $function$;

DROP POLICY IF EXISTS count_members_read ON public.count_members;
CREATE POLICY count_members_read ON public.count_members FOR SELECT USING (
  counting_private.is_platform_owner()
  OR (NOT counting_private.is_platform_owner_actor(user_id)
    AND (user_id=(SELECT auth.uid())
      OR counting_private.has_project_permission(project_id,'team.read')
      OR counting_private.has_project_permission(project_id,'team.manage')
      OR counting_private.has_project_permission(project_id,'control.read')))
);

DROP POLICY IF EXISTS count_assignments_read ON public.count_assignments;
CREATE POLICY count_assignments_read ON public.count_assignments FOR SELECT USING (
  counting_private.is_platform_owner()
  OR (NOT EXISTS (SELECT 1 FROM public.count_members own_member
       WHERE own_member.id=count_assignments.member_id AND counting_private.is_platform_owner_actor(own_member.user_id))
    AND (counting_private.has_project_permission(project_id,'team.read')
      OR counting_private.has_project_permission(project_id,'team.manage')
      OR counting_private.has_project_permission(project_id,'control.read')
      OR EXISTS (SELECT 1 FROM public.count_members own_member
        WHERE own_member.id=count_assignments.member_id AND own_member.user_id=(SELECT auth.uid()) AND own_member.status='active')))
);

DROP POLICY IF EXISTS count_session_team_members_read ON public.count_session_team_members;
CREATE POLICY count_session_team_members_read ON public.count_session_team_members FOR SELECT USING (
  counting_private.has_project_permission(project_id,'team.read')
  OR counting_private.has_project_permission(project_id,'team.manage')
  OR counting_private.has_project_permission(project_id,'control.read')
);

DROP POLICY IF EXISTS count_session_teams_read ON public.count_session_teams;
CREATE POLICY count_session_teams_read ON public.count_session_teams FOR SELECT USING (
  counting_private.has_project_permission(project_id,'team.read')
  OR counting_private.has_project_permission(project_id,'team.manage')
  OR counting_private.has_project_permission(project_id,'control.read')
);

DROP POLICY IF EXISTS count_team_members_read ON public.count_team_members;
CREATE POLICY count_team_members_read ON public.count_team_members FOR SELECT USING (
  counting_private.has_project_permission(project_id,'team.read')
  OR counting_private.has_project_permission(project_id,'team.manage')
  OR counting_private.has_project_permission(project_id,'control.read')
);

DROP POLICY IF EXISTS count_teams_read ON public.count_teams;
CREATE POLICY count_teams_read ON public.count_teams FOR SELECT USING (
  counting_private.has_project_permission(project_id,'team.read')
  OR counting_private.has_project_permission(project_id,'team.manage')
  OR counting_private.has_project_permission(project_id,'control.read')
);

DROP POLICY IF EXISTS count_presence_write_self_insert ON public.count_presence;
CREATE POLICY count_presence_write_self_insert ON public.count_presence FOR INSERT WITH CHECK (
  counting_private.is_member(project_id)
  AND EXISTS (SELECT 1 FROM public.count_members m
    WHERE m.id=count_presence.member_id AND m.project_id=count_presence.project_id
      AND m.user_id=(SELECT auth.uid()) AND m.status='active'
      AND (counting_private.has_project_permission(m.project_id,'count.entry.create')
        OR counting_private.has_project_permission(m.project_id,'team.manage')
        OR counting_private.has_project_permission(m.project_id,'control.read')
        OR counting_private.has_project_permission(m.project_id,'count.entry.read')))
);

DROP POLICY IF EXISTS count_presence_write_self_update ON public.count_presence;
CREATE POLICY count_presence_write_self_update ON public.count_presence FOR UPDATE USING (
  counting_private.is_member(project_id)
  AND EXISTS (SELECT 1 FROM public.count_members m
    WHERE m.id=count_presence.member_id AND m.project_id=count_presence.project_id
      AND m.user_id=(SELECT auth.uid()) AND m.status='active'
      AND (counting_private.has_project_permission(m.project_id,'count.entry.create')
        OR counting_private.has_project_permission(m.project_id,'team.manage')
        OR counting_private.has_project_permission(m.project_id,'control.read')
        OR counting_private.has_project_permission(m.project_id,'count.entry.read')))
) WITH CHECK (
  counting_private.is_member(project_id)
  AND EXISTS (SELECT 1 FROM public.count_members m
    WHERE m.id=count_presence.member_id AND m.project_id=count_presence.project_id
      AND m.user_id=(SELECT auth.uid()) AND m.status='active'
      AND (counting_private.has_project_permission(m.project_id,'count.entry.create')
        OR counting_private.has_project_permission(m.project_id,'team.manage')
        OR counting_private.has_project_permission(m.project_id,'control.read')
        OR counting_private.has_project_permission(m.project_id,'count.entry.read')))
);

DROP POLICY IF EXISTS count_shelf_images_insert_counter ON public.count_shelf_images;
CREATE POLICY count_shelf_images_insert_counter ON public.count_shelf_images FOR INSERT WITH CHECK (
  created_by=(SELECT auth.uid())
  AND EXISTS (SELECT 1
    FROM public.count_members m
    JOIN public.count_sessions s ON s.id=count_shelf_images.session_id AND s.project_id=m.project_id
    JOIN public.count_locations l ON l.id=count_shelf_images.location_id AND l.project_id=m.project_id
    WHERE m.id=count_shelf_images.member_id AND m.project_id=count_shelf_images.project_id
      AND m.user_id=(SELECT auth.uid()) AND m.status='active'
      AND counting_private.has_project_permission(m.project_id,'count.entry.create')
      AND s.status='active'
      AND (NOT counting_private.session_has_assignments(s.id)
        OR counting_private.member_has_location_assignment(s.id,m.id,l.id)))
);

DROP POLICY IF EXISTS count_shelf_images_read ON public.count_shelf_images;
CREATE POLICY count_shelf_images_read ON public.count_shelf_images FOR SELECT USING (
  counting_private.is_platform_owner()
  OR counting_private.is_supervisor(project_id)
  OR counting_private.is_auditor(project_id)
  OR EXISTS (SELECT 1 FROM public.count_members m
    WHERE m.project_id=count_shelf_images.project_id AND m.user_id=(SELECT auth.uid())
      AND m.status=ANY(ARRAY['active'::text,'paused'::text]))
);

COMMIT;
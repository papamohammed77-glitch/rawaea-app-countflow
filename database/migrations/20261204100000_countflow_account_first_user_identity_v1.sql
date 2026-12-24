-- CountFlow account-first identity and reusable global role assignments.
-- Account identity is independent from clients/projects. count_members remains a project membership.
BEGIN;

ALTER TABLE public.count_roles
  DROP CONSTRAINT IF EXISTS count_roles_system_scope_check;
ALTER TABLE public.count_roles
  ADD CONSTRAINT count_roles_system_scope_check CHECK (
    (client_id IS NULL AND is_system = true)
    OR (client_id IS NULL AND is_system = false AND scope = 'project')
    OR (client_id IS NOT NULL AND is_system = false)
  );

CREATE TABLE IF NOT EXISTS public.count_user_accounts (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name text NOT NULL CHECK (length(btrim(display_name)) BETWEEN 2 AND 120),
  default_role_id uuid NULL REFERENCES public.count_roles(id) ON DELETE RESTRICT,
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','paused')),
  created_by uuid NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  updated_by uuid NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS count_user_accounts_role_status_idx
  ON public.count_user_accounts(default_role_id,status,created_at DESC);

CREATE TABLE IF NOT EXISTS public.count_user_audit_log (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  actor_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  action text NOT NULL CHECK (length(btrim(action)) BETWEEN 2 AND 100),
  details jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS count_user_audit_log_user_created_idx
  ON public.count_user_audit_log(user_id,created_at DESC);

ALTER TABLE public.count_user_accounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.count_user_audit_log ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS count_user_accounts_read ON public.count_user_accounts;
CREATE POLICY count_user_accounts_read ON public.count_user_accounts
  FOR SELECT TO authenticated
  USING (counting_private.is_platform_owner() OR user_id = (SELECT auth.uid()));
DROP POLICY IF EXISTS count_user_accounts_insert ON public.count_user_accounts;
CREATE POLICY count_user_accounts_insert ON public.count_user_accounts
  FOR INSERT TO authenticated
  WITH CHECK (counting_private.is_platform_owner() AND created_by = (SELECT auth.uid()));
DROP POLICY IF EXISTS count_user_accounts_update ON public.count_user_accounts;
CREATE POLICY count_user_accounts_update ON public.count_user_accounts
  FOR UPDATE TO authenticated
  USING (counting_private.is_platform_owner())
  WITH CHECK (counting_private.is_platform_owner());
DROP POLICY IF EXISTS count_user_audit_log_read ON public.count_user_audit_log;
CREATE POLICY count_user_audit_log_read ON public.count_user_audit_log
  FOR SELECT TO authenticated
  USING (counting_private.is_platform_owner());

REVOKE ALL ON public.count_user_accounts FROM PUBLIC, anon, authenticated;
REVOKE ALL ON public.count_user_audit_log FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.count_user_accounts TO authenticated;
GRANT SELECT ON public.count_user_audit_log TO authenticated;

CREATE OR REPLACE FUNCTION counting_private.is_countflow_account_active(p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT CASE
    WHEN p_user_id IS NULL THEN false
    WHEN counting_private.is_platform_owner_actor(p_user_id) THEN true
    ELSE NOT EXISTS (
      SELECT 1
      FROM public.count_user_accounts ua
      WHERE ua.user_id = p_user_id
        AND ua.status <> 'active'
    )
  END;
$function$;
REVOKE ALL ON FUNCTION counting_private.is_countflow_account_active(uuid) FROM PUBLIC, anon, authenticated;
CREATE OR REPLACE FUNCTION counting_private.is_my_countflow_account_active()
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
  SELECT counting_private.is_countflow_account_active((SELECT auth.uid()));
$function$;
REVOKE ALL ON FUNCTION counting_private.is_my_countflow_account_active() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION counting_private.is_my_countflow_account_active() TO authenticated;

CREATE OR REPLACE FUNCTION counting_private.is_project_account_active(p_project_id uuid,p_user_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND (
      counting_private.is_platform_owner()
      OR counting_private.has_project_permission(p_project_id,'team.read')
      OR counting_private.has_project_permission(p_project_id,'team.manage')
      OR EXISTS (
        SELECT 1
        FROM public.count_projects p
        JOIN public.count_client_members cm ON cm.client_id=p.client_id
        JOIN public.count_roles r ON r.id=cm.role_id
        JOIN public.count_role_permissions rp ON rp.role_id=r.id
        WHERE p.id=p_project_id
          AND cm.user_id=(SELECT auth.uid())
          AND cm.status='active' AND r.scope='client' AND r.is_active
          AND rp.permission_code IN ('client.members.read','role.manage')
      )
    )
    AND EXISTS (
      SELECT 1 FROM public.count_members member_row
      WHERE member_row.project_id=p_project_id
        AND member_row.user_id=p_user_id
        AND member_row.status<>'removed'
    )
    AND counting_private.is_countflow_account_active(p_user_id);
$function$;
REVOKE ALL ON FUNCTION counting_private.is_project_account_active(uuid,uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION counting_private.is_project_account_active(uuid,uuid) TO authenticated;


CREATE OR REPLACE FUNCTION counting_private.has_project_permission(p_project_id uuid, p_permission_code text)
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
        JOIN public.count_role_permissions rp ON rp.role_id=r.id
        WHERE m.project_id=p_project_id
          AND m.user_id=(SELECT auth.uid())
          AND m.status='active'
          AND r.scope='project'
          AND r.is_active
          AND (r.client_id IS NULL OR r.client_id=p.client_id)
          AND rp.permission_code=p_permission_code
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

CREATE OR REPLACE FUNCTION counting_private.is_member(p_project uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT counting_private.is_countflow_account_active((SELECT auth.uid()))
    AND (
      counting_private.is_platform_owner()
      OR EXISTS (
        SELECT 1 FROM public.count_members m
        WHERE m.project_id=p_project AND m.user_id=(SELECT auth.uid())
          AND m.status IN ('active','paused')
          AND NOT counting_private.is_platform_owner_actor(m.user_id)
      )
      OR EXISTS (
        SELECT 1 FROM public.count_projects p
        JOIN public.count_client_members cm ON cm.client_id=p.client_id
        WHERE p.id=p_project AND cm.user_id=(SELECT auth.uid()) AND cm.status IN ('active','paused')
          AND NOT counting_private.is_platform_owner_actor(cm.user_id)
      )
    );
$function$;

DROP POLICY IF EXISTS count_members_read ON public.count_members;
CREATE POLICY count_members_read ON public.count_members FOR SELECT USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.is_my_countflow_account_active()
    AND NOT counting_private.is_platform_owner_actor(user_id)
    AND (
      user_id=(SELECT auth.uid())
      OR counting_private.has_project_permission(project_id,'team.read')
      OR counting_private.has_project_permission(project_id,'team.manage')
      OR counting_private.has_project_permission(project_id,'control.read')
    )
  )
);

DROP POLICY IF EXISTS count_roles_insert ON public.count_roles;
CREATE POLICY count_roles_insert ON public.count_roles FOR INSERT TO authenticated
WITH CHECK (
  (
    client_id IS NOT NULL AND NOT is_system
    AND counting_private.has_client_permission(client_id,'role.manage')
    AND created_by=(SELECT auth.uid())
  )
  OR (
    client_id IS NULL AND scope='project' AND NOT is_system
    AND counting_private.is_platform_owner()
    AND created_by=(SELECT auth.uid())
  )
);

DROP POLICY IF EXISTS count_roles_update ON public.count_roles;
CREATE POLICY count_roles_update ON public.count_roles FOR UPDATE TO authenticated
USING (
  (client_id IS NOT NULL AND NOT is_system AND counting_private.has_client_permission(client_id,'role.manage'))
  OR (client_id IS NULL AND scope='project' AND NOT is_system AND counting_private.is_platform_owner())
)
WITH CHECK (
  (client_id IS NOT NULL AND NOT is_system AND counting_private.has_client_permission(client_id,'role.manage'))
  OR (client_id IS NULL AND scope='project' AND NOT is_system AND counting_private.is_platform_owner())
);

DROP POLICY IF EXISTS count_roles_delete ON public.count_roles;
CREATE POLICY count_roles_delete ON public.count_roles FOR DELETE TO authenticated
USING (
  (
    client_id IS NOT NULL AND NOT is_system
    AND counting_private.has_client_permission(client_id,'role.manage')
  )
  OR (
    client_id IS NULL AND scope='project' AND NOT is_system
    AND counting_private.is_platform_owner()
    AND NOT EXISTS (SELECT 1 FROM public.count_members m WHERE m.role_id=count_roles.id AND m.status<>'removed')
    AND NOT EXISTS (SELECT 1 FROM public.count_user_accounts ua WHERE ua.default_role_id=count_roles.id)
  )
);

DROP POLICY IF EXISTS count_role_permissions_insert ON public.count_role_permissions;
CREATE POLICY count_role_permissions_insert ON public.count_role_permissions FOR INSERT TO authenticated
WITH CHECK (
  EXISTS (
    SELECT 1
    FROM public.count_roles r
    JOIN public.count_permissions p ON p.code=count_role_permissions.permission_code
    WHERE r.id=count_role_permissions.role_id
      AND p.scope<>'platform'
      AND (
        (
          r.client_id IS NOT NULL AND NOT r.is_system
          AND counting_private.has_client_permission(r.client_id,'role.manage')
          AND (r.scope='client' OR p.scope='project')
        )
        OR (
          r.client_id IS NULL AND r.scope='project' AND NOT r.is_system
          AND counting_private.is_platform_owner()
          AND p.scope='project'
        )
      )
      AND (
        p.code NOT IN ('client.members.manage','client.manage','role.manage')
        OR counting_private.is_platform_owner()
      )
  )
);

DROP POLICY IF EXISTS count_role_permissions_delete ON public.count_role_permissions;
CREATE POLICY count_role_permissions_delete ON public.count_role_permissions FOR DELETE TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM public.count_roles r
    WHERE r.id=count_role_permissions.role_id
      AND (
        (r.client_id IS NOT NULL AND NOT r.is_system AND counting_private.has_client_permission(r.client_id,'role.manage'))
        OR (r.client_id IS NULL AND r.scope='project' AND NOT r.is_system AND counting_private.is_platform_owner())
      )
  )
);

CREATE OR REPLACE FUNCTION public.count_update_role_permissions(p_role_id uuid,p_permission_codes text[])
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO ''
AS $function$
DECLARE
  v_role public.count_roles;
  v_invalid text[];
  v_count integer;
  v_codes text[]:=coalesce(p_permission_codes,ARRAY[]::text[]);
  v_allowed boolean;
BEGIN
  SELECT r.id,r.client_id,r.is_system,r.is_active,r.scope
    INTO v_role
  FROM public.count_roles r WHERE r.id=p_role_id;
  IF NOT FOUND OR v_role.is_system OR NOT v_role.is_active OR v_role.scope<>'project' THEN
    RAISE EXCEPTION 'CUSTOM_PROJECT_ROLE_NOT_FOUND_OR_NOT_EDITABLE';
  END IF;

  v_allowed := CASE
    WHEN v_role.client_id IS NULL THEN counting_private.is_platform_owner()
    ELSE counting_private.has_client_permission(v_role.client_id,'role.manage')
  END;
  IF NOT v_allowed THEN RAISE EXCEPTION 'ROLE_MANAGE_PERMISSION_REQUIRED'; END IF;

  SELECT array_agg(x.code) INTO v_invalid
  FROM (SELECT DISTINCT unnest(v_codes) AS code) x
  LEFT JOIN public.count_permissions p ON p.code=x.code
  WHERE p.code IS NULL OR p.scope<>'project'
     OR (p.code IN ('client.members.manage','client.manage','role.manage') AND NOT counting_private.is_platform_owner());
  IF v_invalid IS NOT NULL THEN
    RAISE EXCEPTION 'INVALID_OR_ESCALATED_ROLE_PERMISSIONS:%',array_to_string(v_invalid,',');
  END IF;

  IF 'app.counter.access'=ANY(v_codes) AND NOT 'count.entry.create'=ANY(v_codes) THEN
    RAISE EXCEPTION 'APP_COUNTER_REQUIRES_COUNT_ENTRY_CREATE';
  END IF;
  IF 'app.supervisor.access'=ANY(v_codes)
     AND (NOT 'team.manage'=ANY(v_codes)
       OR NOT ('operation.read'=ANY(v_codes) OR 'operation.manage'=ANY(v_codes))) THEN
    RAISE EXCEPTION 'APP_SUPERVISOR_REQUIRES_TEAM_AND_OPERATION_ACCESS';
  END IF;
  IF 'app.monitoring.access'=ANY(v_codes) AND NOT 'control.read'=ANY(v_codes) THEN
    RAISE EXCEPTION 'APP_MONITORING_REQUIRES_CONTROL_READ';
  END IF;
  IF 'app.admin.access'=ANY(v_codes)
     AND NOT ('operation.read'=ANY(v_codes) OR 'operation.manage'=ANY(v_codes)
       OR 'team.read'=ANY(v_codes) OR 'team.manage'=ANY(v_codes) OR 'control.read'=ANY(v_codes)) THEN
    RAISE EXCEPTION 'APP_ADMIN_REQUIRES_SCREEN_PERMISSION';
  END IF;

  DELETE FROM public.count_role_permissions WHERE role_id=p_role_id;
  INSERT INTO public.count_role_permissions(role_id,permission_code)
  SELECT p_role_id,x.code FROM (SELECT DISTINCT unnest(v_codes) AS code) x;
  GET DIAGNOSTICS v_count=ROW_COUNT;
  UPDATE public.count_roles SET updated_by=(SELECT auth.uid()) WHERE id=p_role_id;

  RETURN jsonb_build_object('role_id',p_role_id,'permission_count',v_count,'scope','global');
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_user_directory()
RETURNS TABLE(
  user_id uuid,
  email text,
  display_name text,
  role_id uuid,
  role_key text,
  role_name text,
  status text,
  application_permissions text[],
  project_assignments jsonb,
  created_at timestamptz,
  updated_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
  IF NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED' USING ERRCODE='42501';
  END IF;

  RETURN QUERY
  SELECT
    ua.user_id,
    lower(u.email::text),
    ua.display_name,
    ua.default_role_id,
    r.role_key,
    r.name,
    ua.status,
    COALESCE((
      SELECT array_agg(DISTINCT granted.permission_code ORDER BY granted.permission_code)
      FROM public.count_role_permissions granted
      WHERE ua.status='active'
        AND (
        granted.role_id=ua.default_role_id
        OR granted.role_id IN (
          SELECT membership.role_id
          FROM public.count_members membership
          WHERE membership.user_id=ua.user_id AND membership.status<>'removed'
        )
      )
      AND (
        granted.permission_code LIKE 'app.%'
        OR granted.permission_code IN ('operation.read','operation.manage','team.read','team.manage','control.read')
      )
    ),ARRAY[]::text[]),
    COALESCE((
      SELECT jsonb_agg(
        jsonb_build_object(
          'project_id',m.project_id,
          'project_name',p.name,
          'project_code',p.code,
          'membership_status',m.status,
          'membership_role_name',mr.name,
          'operation_count',(
            SELECT count(DISTINCT a.session_id)
            FROM public.count_assignments a
            JOIN public.count_sessions s ON s.id=a.session_id
            WHERE a.member_id=m.id AND s.project_id=m.project_id
          )
        ) ORDER BY m.created_at DESC,m.id
      )
      FROM public.count_members m
      JOIN public.count_projects p ON p.id=m.project_id
      LEFT JOIN public.count_roles mr ON mr.id=m.role_id
      WHERE m.user_id=ua.user_id AND m.status<>'removed'
    ),'[]'::jsonb),
    ua.created_at,
    ua.updated_at
  FROM public.count_user_accounts ua
  JOIN auth.users u ON u.id=ua.user_id
  LEFT JOIN public.count_roles r ON r.id=ua.default_role_id
  GROUP BY ua.user_id,u.email,ua.display_name,ua.default_role_id,r.role_key,r.name,ua.status,ua.created_at,ua.updated_at
  ORDER BY ua.created_at DESC,lower(u.email::text),ua.user_id;
END;
$function$;
REVOKE ALL ON FUNCTION public.count_user_directory() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_user_directory() TO authenticated;

CREATE OR REPLACE FUNCTION public.count_update_user_account(p_user_id uuid,p_display_name text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE v_old_name text;
BEGIN
  IF NOT counting_private.is_platform_owner() THEN RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED' USING ERRCODE='42501'; END IF;
  IF p_user_id IS NULL OR length(btrim(coalesce(p_display_name,''))) NOT BETWEEN 2 AND 120 THEN
    RAISE EXCEPTION 'INVALID_ACCOUNT_UPDATE';
  END IF;
  SELECT display_name INTO v_old_name FROM public.count_user_accounts WHERE user_id=p_user_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'USER_ACCOUNT_NOT_FOUND'; END IF;

  UPDATE public.count_user_accounts
  SET display_name=btrim(p_display_name),updated_by=(SELECT auth.uid()),updated_at=now()
  WHERE user_id=p_user_id;
  UPDATE public.count_members SET display_name=btrim(p_display_name) WHERE user_id=p_user_id;
  INSERT INTO public.count_user_audit_log(user_id,actor_id,action,details)
  VALUES(p_user_id,(SELECT auth.uid()),'account.updated',jsonb_build_object('previous_name',v_old_name,'display_name',btrim(p_display_name)));
  RETURN jsonb_build_object('user_id',p_user_id,'display_name',btrim(p_display_name));
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_set_user_default_role(p_user_id uuid,p_role_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_role public.count_roles;
  v_old_role_id uuid;
  v_project_id uuid;
  v_old_supervisor boolean;
  v_new_supervisor boolean;
  v_other_supervisors bigint;
BEGIN
  IF NOT counting_private.is_platform_owner() THEN RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED' USING ERRCODE='42501'; END IF;
  IF p_user_id IS NULL OR p_user_id=(SELECT auth.uid()) THEN RAISE EXCEPTION 'INVALID_TARGET_ACCOUNT'; END IF;
  IF counting_private.is_platform_owner_actor(p_user_id) THEN RAISE EXCEPTION 'PLATFORM_OWNER_PROTECTED'; END IF;

  SELECT r.* INTO v_role FROM public.count_roles r
  WHERE r.id=p_role_id AND r.client_id IS NULL AND r.scope='project' AND r.is_active;
  IF NOT FOUND OR v_role.role_key='client_admin' THEN RAISE EXCEPTION 'GLOBAL_ROLE_NOT_FOUND_OR_INACTIVE'; END IF;

  IF EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code='app.counter.access')
     AND NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code='count.entry.create') THEN
    RAISE EXCEPTION 'APP_COUNTER_REQUIRES_COUNT_ENTRY_CREATE';
  END IF;
  IF EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code='app.supervisor.access')
     AND (NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code='team.manage')
       OR NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code IN ('operation.read','operation.manage'))) THEN
    RAISE EXCEPTION 'APP_SUPERVISOR_REQUIRES_TEAM_AND_OPERATION_ACCESS';
  END IF;
  IF EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code='app.monitoring.access')
     AND NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code='control.read') THEN
    RAISE EXCEPTION 'APP_MONITORING_REQUIRES_CONTROL_READ';
  END IF;
  IF EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code='app.admin.access')
     AND NOT EXISTS (SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id AND rp.permission_code IN ('operation.read','operation.manage','team.read','team.manage','control.read')) THEN
    RAISE EXCEPTION 'APP_ADMIN_REQUIRES_SCREEN_PERMISSION';
  END IF;

  SELECT default_role_id INTO v_old_role_id FROM public.count_user_accounts WHERE user_id=p_user_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'USER_ACCOUNT_NOT_FOUND'; END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.count_role_permissions rp WHERE rp.role_id=p_role_id
      AND rp.permission_code IN ('app.admin.access','app.supervisor.access','team.manage','operation.manage')
  ) INTO v_new_supervisor;

  FOR v_project_id IN
    SELECT DISTINCT m.project_id FROM public.count_members m
    WHERE m.user_id=p_user_id AND m.status='active'
  LOOP
    SELECT EXISTS (
      SELECT 1
      FROM public.count_members current_member
      JOIN public.count_role_permissions rp ON rp.role_id=current_member.role_id
      WHERE current_member.project_id=v_project_id
        AND current_member.user_id=p_user_id
        AND current_member.status='active'
        AND rp.permission_code IN ('app.admin.access','app.supervisor.access','team.manage','operation.manage')
    ) INTO v_old_supervisor;

    IF v_old_supervisor AND NOT v_new_supervisor THEN
      SELECT count(*) INTO v_other_supervisors
      FROM public.count_members m
      WHERE m.project_id=v_project_id AND m.status='active' AND m.user_id<>p_user_id
        AND counting_private.is_countflow_account_active(m.user_id)
        AND EXISTS (
          SELECT 1 FROM public.count_role_permissions rp
          WHERE rp.role_id=m.role_id
            AND rp.permission_code IN ('app.admin.access','app.supervisor.access','team.manage','operation.manage')
        );
      IF v_other_supervisors=0 THEN RAISE EXCEPTION 'CANNOT_REMOVE_LAST_ACTIVE_PROJECT_SUPERVISOR:%',v_project_id; END IF;
    END IF;
  END LOOP;

  UPDATE public.count_user_accounts
  SET default_role_id=p_role_id,updated_by=(SELECT auth.uid()),updated_at=now()
  WHERE user_id=p_user_id;
  UPDATE public.count_members
  SET role=CASE WHEN v_role.is_system THEN v_role.role_key ELSE 'custom' END,role_id=p_role_id
  WHERE user_id=p_user_id AND status<>'removed';
  INSERT INTO public.count_user_audit_log(user_id,actor_id,action,details)
  VALUES(p_user_id,(SELECT auth.uid()),'account.role_changed',jsonb_build_object('previous_role_id',v_old_role_id,'role_id',p_role_id));
  RETURN jsonb_build_object('user_id',p_user_id,'role_id',p_role_id,'role_name',v_role.name);
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_set_user_account_status(p_user_id uuid,p_status text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_old_status text;
  v_project_id uuid;
  v_other_supervisors bigint;
  v_has_supervisor boolean;
BEGIN
  IF NOT counting_private.is_platform_owner() THEN RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED' USING ERRCODE='42501'; END IF;
  IF p_user_id IS NULL OR p_user_id=(SELECT auth.uid()) OR p_status NOT IN ('active','paused') THEN
    RAISE EXCEPTION 'INVALID_ACCOUNT_STATUS';
  END IF;
  IF counting_private.is_platform_owner_actor(p_user_id) THEN RAISE EXCEPTION 'PLATFORM_OWNER_PROTECTED'; END IF;

  SELECT status INTO v_old_status FROM public.count_user_accounts WHERE user_id=p_user_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'USER_ACCOUNT_NOT_FOUND'; END IF;
  IF v_old_status=p_status THEN RETURN jsonb_build_object('user_id',p_user_id,'status',p_status,'unchanged',true); END IF;

  IF p_status='paused' THEN
    FOR v_project_id IN SELECT DISTINCT project_id FROM public.count_members WHERE user_id=p_user_id AND status='active'
    LOOP
      SELECT EXISTS (
        SELECT 1 FROM public.count_members m
        JOIN public.count_role_permissions rp ON rp.role_id=m.role_id
        WHERE m.project_id=v_project_id AND m.user_id=p_user_id AND m.status='active'
          AND rp.permission_code IN ('app.admin.access','app.supervisor.access','team.manage','operation.manage')
      ) INTO v_has_supervisor;
      IF v_has_supervisor THEN
        SELECT count(*) INTO v_other_supervisors
        FROM public.count_members m
        WHERE m.project_id=v_project_id AND m.user_id<>p_user_id AND m.status='active'
          AND counting_private.is_countflow_account_active(m.user_id)
          AND EXISTS (
            SELECT 1 FROM public.count_role_permissions rp
            WHERE rp.role_id=m.role_id
              AND rp.permission_code IN ('app.admin.access','app.supervisor.access','team.manage','operation.manage')
          );
        IF v_other_supervisors=0 THEN RAISE EXCEPTION 'CANNOT_PAUSE_LAST_ACTIVE_PROJECT_SUPERVISOR:%',v_project_id; END IF;
      END IF;
    END LOOP;
  END IF;

  UPDATE public.count_user_accounts
  SET status=p_status,updated_by=(SELECT auth.uid()),updated_at=now()
  WHERE user_id=p_user_id;
  INSERT INTO public.count_user_audit_log(user_id,actor_id,action,details)
  VALUES(p_user_id,(SELECT auth.uid()),'account.status_changed',jsonb_build_object('previous_status',v_old_status,'status',p_status));
  RETURN jsonb_build_object('user_id',p_user_id,'status',p_status);
END;
$function$;

DO $backfill$
BEGIN
  INSERT INTO public.count_user_accounts(user_id,display_name,default_role_id,status)
  SELECT DISTINCT ON (m.user_id)
    m.user_id,
    m.display_name,
    CASE WHEN r.scope='project' AND r.client_id IS NULL THEN m.role_id ELSE NULL END,
    'active'
  FROM public.count_members m
  LEFT JOIN public.count_roles r ON r.id=m.role_id
  ORDER BY m.user_id,m.created_at,m.id
  ON CONFLICT (user_id) DO NOTHING;
END;
$backfill$;

REVOKE ALL ON FUNCTION public.count_update_user_account(uuid,text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.count_set_user_default_role(uuid,uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.count_set_user_account_status(uuid,text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_update_user_account(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.count_set_user_default_role(uuid,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.count_set_user_account_status(uuid,text) TO authenticated;


-- Account status also governs every server-side workforce picker and assignment path.
CREATE OR REPLACE FUNCTION public.count_admin_platform_kpis(p_project_id uuid DEFAULT NULL)
RETURNS TABLE(
  operations_this_month bigint,
  active_operations bigint,
  completed_operations bigint,
  active_teams bigint,
  active_team_people bigint,
  active_assigned_people bigint
)
LANGUAGE sql STABLE SET search_path TO ''
AS $function$
  SELECT
    (SELECT count(*)::bigint FROM public.count_sessions s
      WHERE (p_project_id IS NULL OR s.project_id=p_project_id)
        AND timezone('Africa/Cairo',s.created_at)>=date_trunc('month',timezone('Africa/Cairo',now()))
        AND timezone('Africa/Cairo',s.created_at)<date_trunc('month',timezone('Africa/Cairo',now()))+interval '1 month'),
    (SELECT count(*)::bigint FROM public.count_sessions s
      WHERE (p_project_id IS NULL OR s.project_id=p_project_id) AND s.status='active'),
    (SELECT count(*)::bigint FROM public.count_sessions s
      WHERE (p_project_id IS NULL OR s.project_id=p_project_id) AND s.status='completed'),
    (SELECT count(*)::bigint FROM public.count_teams t
      WHERE (p_project_id IS NULL OR t.project_id=p_project_id) AND t.status='active'),
    (SELECT count(DISTINCT m.user_id)::bigint
       FROM public.count_team_members tm
       JOIN public.count_teams t ON t.id=tm.team_id AND t.project_id=tm.project_id
       JOIN public.count_members m ON m.id=tm.member_id AND m.project_id=tm.project_id
       JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
       JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
      WHERE (p_project_id IS NULL OR t.project_id=p_project_id)
        AND t.status='active' AND tm.status='active' AND m.status='active'
        AND counting_private.is_project_account_active(t.project_id,m.user_id)
        AND NOT counting_private.is_platform_owner_actor(m.user_id)),
    (SELECT count(DISTINCT m.user_id)::bigint
       FROM public.count_assignments a
       JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
       JOIN public.count_members m ON m.id=a.member_id AND m.project_id=a.project_id
       JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
       JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
      WHERE (p_project_id IS NULL OR a.project_id=p_project_id)
        AND s.status='active' AND a.status IN ('assigned','active') AND m.status='active'
        AND counting_private.is_project_account_active(a.project_id,m.user_id)
        AND NOT counting_private.is_platform_owner_actor(m.user_id));
$function$;

CREATE OR REPLACE FUNCTION public.count_project_count_capable_members(p_project_id uuid)
RETURNS TABLE(id uuid,display_name text,username text)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF NOT counting_private.has_project_permission(p_project_id,'team.read')
     AND NOT counting_private.has_project_permission(p_project_id,'team.manage') THEN
    RAISE EXCEPTION 'TEAM_READ_PERMISSION_REQUIRED';
  END IF;
  RETURN QUERY
  SELECT m.id,m.display_name,m.username
  FROM public.count_members m
  JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
  JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
  WHERE m.project_id=p_project_id AND m.status='active'
    AND counting_private.is_countflow_account_active(m.user_id)
    AND NOT counting_private.is_platform_owner_actor(m.user_id)
  ORDER BY m.display_name,m.id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_team_add_members(p_team_id uuid,p_member_ids uuid[])
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE v_project_id uuid; v_valid_count integer; v_input_count integer;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  SELECT project_id INTO v_project_id FROM public.count_teams
  WHERE id=p_team_id AND status='active' FOR UPDATE;
  IF v_project_id IS NULL THEN RAISE EXCEPTION 'ACTIVE_TEAM_NOT_FOUND'; END IF;
  IF NOT counting_private.has_project_permission(v_project_id,'team.manage') THEN
    RAISE EXCEPTION 'TEAM_MANAGE_PERMISSION_REQUIRED';
  END IF;
  v_input_count:=coalesce(cardinality(p_member_ids),0);
  IF v_input_count<1 OR v_input_count>500 THEN RAISE EXCEPTION 'INVALID_TEAM_MEMBER_BATCH_SIZE'; END IF;
  SELECT count(DISTINCT x) INTO v_valid_count
  FROM unnest(p_member_ids) AS x
  JOIN public.count_members m ON m.id=x
  JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
  JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
  WHERE m.project_id=v_project_id AND m.status='active'
    AND counting_private.is_countflow_account_active(m.user_id)
    AND NOT counting_private.is_platform_owner_actor(m.user_id);
  IF v_valid_count<>(SELECT count(DISTINCT x) FROM unnest(p_member_ids) AS x) THEN
    RAISE EXCEPTION 'TEAM_MEMBERS_MUST_BE_ACTIVE_COUNT_CAPABLE_IN_SAME_PROJECT';
  END IF;
  INSERT INTO public.count_team_members(project_id,team_id,member_id,team_role,status,added_by)
  SELECT v_project_id,p_team_id,x,'member','active',(SELECT auth.uid())
  FROM (SELECT DISTINCT unnest(p_member_ids) AS x) selected
  ON CONFLICT(team_id,member_id)
  DO UPDATE SET status='active',team_role='member',updated_at=now(),added_by=EXCLUDED.added_by;
  RETURN jsonb_build_object('team_id',p_team_id,'added_or_reactivated',v_valid_count);
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_assign_member_to_session(p_session_id uuid,p_member_id uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid; v_session_status text; v_member_status text; v_member_user_id uuid;
  v_existing_id uuid; v_existing_status text;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
  IF v_project_id IS NULL THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE'; END IF;
  IF NOT counting_private.has_project_permission(v_project_id,'team.manage')
     OR NOT counting_private.has_project_permission(v_project_id,'operation.manage') THEN
    RAISE EXCEPTION 'TEAM_AND_OPERATION_MANAGE_PERMISSION_REQUIRED';
  END IF;
  SELECT m.status,m.user_id INTO v_member_status,v_member_user_id
  FROM public.count_members m
  WHERE m.id=p_member_id AND m.project_id=v_project_id FOR UPDATE;
  IF v_member_status IS DISTINCT FROM 'active' OR v_member_user_id IS NULL
     OR NOT counting_private.is_countflow_account_active(v_member_user_id)
     OR counting_private.is_platform_owner_actor(v_member_user_id)
     OR NOT EXISTS (
       SELECT 1 FROM public.count_members m
       JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
       JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
       WHERE m.id=p_member_id AND m.project_id=v_project_id AND m.status='active'
     ) THEN RAISE EXCEPTION 'SESSION_MEMBER_NOT_COUNT_CAPABLE'; END IF;
  IF EXISTS (
    SELECT 1 FROM public.count_session_team_members stm
    JOIN public.count_session_teams st ON st.id=stm.session_team_id
    WHERE st.session_id=p_session_id AND st.project_id=v_project_id AND st.status='active'
      AND stm.member_id=p_member_id AND stm.status IN ('assigned','active','paused')
  ) THEN RAISE EXCEPTION 'SESSION_MEMBER_ALREADY_ASSIGNED_VIA_TEAM'; END IF;
  SELECT a.id,a.status INTO v_existing_id,v_existing_status
  FROM public.count_assignments a
  WHERE a.session_id=p_session_id AND a.member_id=p_member_id AND a.location_id IS NULL FOR UPDATE;
  IF v_existing_id IS NOT NULL THEN
    IF v_existing_status IN ('assigned','active') THEN
      RETURN jsonb_build_object('assignment_id',v_existing_id,'status',v_existing_status,'already_assigned',true);
    END IF;
    IF v_existing_status='done' THEN RAISE EXCEPTION 'SESSION_MEMBER_ASSIGNMENT_ALREADY_COMPLETED'; END IF;
    IF EXISTS (SELECT 1 FROM public.count_session_team_members stm
      WHERE stm.assignment_id=v_existing_id AND stm.assignment_origin='team_created') THEN
      RAISE EXCEPTION 'TEAM_OWNED_ASSIGNMENT_MUST_BE_REASSIGNED_THROUGH_TEAM';
    END IF;
    UPDATE public.count_assignments SET status='assigned' WHERE id=v_existing_id;
    RETURN jsonb_build_object('assignment_id',v_existing_id,'status','assigned','reactivated',true);
  END IF;
  INSERT INTO public.count_assignments(session_id,member_id,location_id,status)
  VALUES(p_session_id,p_member_id,NULL,'assigned') RETURNING id INTO v_existing_id;
  RETURN jsonb_build_object('assignment_id',v_existing_id,'status','assigned','already_assigned',false);
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_assign_recount_task(p_task_id uuid,p_member_id uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE v_task public.count_recount_tasks;
BEGIN
  SELECT * INTO v_task FROM public.count_recount_tasks WHERE id=p_task_id FOR UPDATE;
  IF NOT FOUND OR NOT counting_private.has_project_permission(v_task.project_id,'team.manage') THEN
    RAISE EXCEPTION 'RECOUNT_TASK_NOT_FOUND_OR_FORBIDDEN';
  END IF;
  IF v_task.status NOT IN ('pending','assigned','escalated') THEN RAISE EXCEPTION 'RECOUNT_TASK_NOT_ASSIGNABLE'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=p_member_id AND m.project_id=v_task.project_id
      AND m.role_id IN (SELECT rp.role_id FROM public.count_role_permissions rp WHERE rp.permission_code='count.entry.create')
      AND m.status='active'
      AND counting_private.is_countflow_account_active(m.user_id)
  ) THEN RAISE EXCEPTION 'INVALID_RECOUNT_ASSIGNEE'; END IF;
  UPDATE public.count_recount_tasks
  SET assigned_member_id=p_member_id,status='assigned',assigned_at=now(),
      started_at=NULL,completed_at=NULL,reviewed_by=NULL,reviewed_at=NULL,second_count_quantity=NULL
  WHERE id=p_task_id;
  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(v_task.project_id,(SELECT auth.uid()),'recount.assigned','recount_task',p_task_id,
    jsonb_build_object('member_id',p_member_id));
  RETURN jsonb_build_object('task_id',p_task_id,'assigned_member_id',p_member_id,'status','assigned');
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_generate_recount_tasks(
  p_run_id uuid,
  p_assigned_member_id uuid DEFAULT NULL,
  p_min_variance_percent numeric DEFAULT 0
)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE v_run public.count_reconciliation_runs; v_created integer:=0;
BEGIN
  SELECT * INTO v_run FROM public.count_reconciliation_runs WHERE id=p_run_id;
  IF NOT FOUND OR NOT counting_private.has_project_permission(v_run.project_id,'reconciliation.approve') THEN
    RAISE EXCEPTION 'RECONCILIATION_NOT_FOUND_OR_FORBIDDEN';
  END IF;
  IF v_run.status<>'computed' THEN RAISE EXCEPTION 'RECONCILIATION_NOT_COMPUTED'; END IF;
  IF p_min_variance_percent<0 THEN RAISE EXCEPTION 'INVALID_VARIANCE_THRESHOLD'; END IF;
  IF p_assigned_member_id IS NOT NULL AND NOT counting_private.has_project_permission(v_run.project_id,'team.manage') THEN
    RAISE EXCEPTION 'TEAM_MANAGE_PERMISSION_REQUIRED';
  END IF;
  IF p_assigned_member_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=p_assigned_member_id AND m.project_id=v_run.project_id
      AND m.role_id IN (SELECT rp.role_id FROM public.count_role_permissions rp WHERE rp.permission_code='count.entry.create')
      AND m.status='active'
      AND counting_private.is_countflow_account_active(m.user_id)
  ) THEN RAISE EXCEPTION 'INVALID_RECOUNT_ASSIGNEE'; END IF;
  INSERT INTO public.count_recount_tasks(
    project_id,session_id,reconciliation_line_id,product_id,location_id,
    assigned_member_id,status,reason,first_count_quantity,variance_percent,created_by,assigned_at
  )
  SELECT v_run.project_id,v_run.session_id,l.id,l.product_id,l.location_id,
    p_assigned_member_id,
    CASE WHEN p_assigned_member_id IS NULL THEN 'pending' ELSE 'assigned' END,
    CASE l.result_status
      WHEN 'not_counted' THEN 'Expected item not counted'
      WHEN 'under' THEN 'Count below expected balance'
      WHEN 'over' THEN 'Count above expected balance' END,
    l.counted_quantity,l.variance_percent,(SELECT auth.uid()),
    CASE WHEN p_assigned_member_id IS NULL THEN NULL ELSE now() END
  FROM public.count_reconciliation_lines l
  WHERE l.run_id=p_run_id
    AND l.result_status IN ('not_counted','under','over')
    AND (l.variance_percent IS NULL OR abs(l.variance_percent)>=p_min_variance_percent)
  ON CONFLICT(session_id,reconciliation_line_id) DO NOTHING;
  GET DIAGNOSTICS v_created=ROW_COUNT;
  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(v_run.project_id,(SELECT auth.uid()),'recount.tasks_created','reconciliation_run',p_run_id,
    jsonb_build_object('created',v_created,'assigned_member_id',p_assigned_member_id,
      'minimum_variance_percent',p_min_variance_percent));
  RETURN jsonb_build_object('run_id',p_run_id,'created_tasks',v_created);
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_create_session_with_teams(
  p_project_id uuid,p_name text,p_operation_code text,p_operation_type text,
  p_branch_location_id uuid,p_planned_start_at timestamptz,p_planned_end_at timestamptz,
  p_timezone text,p_priority smallint,p_counting_mode text,p_show_expected_quantity boolean,
  p_capture_images boolean,p_require_images boolean,p_allow_unknown_products boolean,
  p_instructions text,p_member_ids uuid[],p_team_ids uuid[]
)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE
  v_session_id uuid; v_member_count integer; v_team_count integer; v_team_id uuid;
  v_team_results jsonb:='[]'::jsonb; v_timezone text:=coalesce(nullif(btrim(p_timezone),''),'Africa/Cairo');
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF NOT counting_private.has_project_permission(p_project_id,'operation.create') THEN
    RAISE EXCEPTION 'OPERATION_CREATE_PERMISSION_REQUIRED';
  END IF;
  IF nullif(btrim(p_name),'') IS NULL OR length(btrim(p_name))>160
     OR (p_operation_code IS NOT NULL AND (
       length(btrim(p_operation_code)) NOT BETWEEN 2 AND 40
       OR btrim(p_operation_code) ~ '[^A-Za-z0-9_-]'
     ))
     OR p_operation_type NOT IN ('unclassified','full_inventory','cycle_count','spot_check','recount','audit','other')
     OR coalesce(p_priority,3) NOT BETWEEN 1 AND 5
     OR coalesce(p_counting_mode,'mixed') NOT IN ('barcode','manual','mixed')
     OR (p_planned_start_at IS NOT NULL AND p_planned_end_at IS NOT NULL AND p_planned_end_at<=p_planned_start_at)
     OR NOT EXISTS (SELECT 1 FROM pg_catalog.pg_timezone_names z WHERE z.name=v_timezone)
     OR (coalesce(p_require_images,false) AND NOT coalesce(p_capture_images,true))
     OR length(coalesce(p_instructions,''))>2000 THEN RAISE EXCEPTION 'INVALID_OPERATION_CONFIGURATION'; END IF;
  IF p_branch_location_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.count_locations l WHERE l.id=p_branch_location_id AND l.project_id=p_project_id
  ) THEN RAISE EXCEPTION 'BRANCH_NOT_FOUND_IN_PROJECT'; END IF;
  v_member_count:=coalesce(cardinality(p_member_ids),0);
  v_team_count:=coalesce(cardinality(p_team_ids),0);
  IF v_member_count>500 OR v_team_count>100 THEN RAISE EXCEPTION 'OPERATION_TEAM_BATCH_TOO_LARGE'; END IF;
  IF (v_member_count>0 OR v_team_count>0) AND NOT counting_private.has_project_permission(p_project_id,'team.manage') THEN
    RAISE EXCEPTION 'TEAM_MANAGE_PERMISSION_REQUIRED';
  END IF;
  IF v_member_count<>(SELECT count(DISTINCT x) FROM unnest(coalesce(p_member_ids,ARRAY[]::uuid[])) AS x)
     OR v_team_count<>(SELECT count(DISTINCT x) FROM unnest(coalesce(p_team_ids,ARRAY[]::uuid[])) AS x) THEN
    RAISE EXCEPTION 'DUPLICATE_OPERATION_ASSIGNEES';
  END IF;
  IF v_member_count>0 AND v_member_count<>(
    SELECT count(*) FROM public.count_members m
    JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
    JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
    WHERE m.id=ANY(p_member_ids) AND m.project_id=p_project_id AND m.status='active'
      AND counting_private.is_countflow_account_active(m.user_id)
      AND NOT counting_private.is_platform_owner_actor(m.user_id)
  ) THEN RAISE EXCEPTION 'OPERATION_MEMBERS_MUST_BE_ACTIVE_IN_PROJECT'; END IF;
  IF EXISTS (
    SELECT 1 FROM public.count_team_members tm JOIN public.count_teams t ON t.id=tm.team_id
    WHERE tm.team_id=ANY(coalesce(p_team_ids,ARRAY[]::uuid[]))
      AND (tm.project_id<>p_project_id OR t.status<>'active')
  ) THEN RAISE EXCEPTION 'OPERATION_TEAM_NOT_ACTIVE_IN_PROJECT'; END IF;
  INSERT INTO public.count_sessions(
    project_id,name,status,created_by,operation_code,operation_type,branch_location_id,
    planned_start_at,planned_end_at,schedule_timezone,priority,counting_mode,
    show_expected_quantity,capture_images,require_images,allow_unknown_products,instructions
  ) VALUES (
    p_project_id,btrim(p_name),'planned',(SELECT auth.uid()),
    nullif(upper(btrim(coalesce(p_operation_code,''))),''),p_operation_type,p_branch_location_id,
    p_planned_start_at,p_planned_end_at,v_timezone,coalesce(p_priority,3),coalesce(p_counting_mode,'mixed'),
    coalesce(p_show_expected_quantity,false),coalesce(p_capture_images,true),
    coalesce(p_require_images,false),coalesce(p_allow_unknown_products,false),nullif(btrim(coalesce(p_instructions,'')),'')
  ) RETURNING id INTO v_session_id;
  IF v_member_count>0 THEN
    INSERT INTO public.count_assignments(session_id,member_id,location_id,status)
    SELECT v_session_id,x,NULL,'assigned' FROM unnest(p_member_ids) AS x;
  END IF;
  FOREACH v_team_id IN ARRAY coalesce(p_team_ids,ARRAY[]::uuid[]) LOOP
    v_team_results:=v_team_results||jsonb_build_array(
      counting_private.count_team_assign_to_session_impl(v_team_id,v_session_id,true)
    );
  END LOOP;
  RETURN jsonb_build_object('session_id',v_session_id,'project_id',p_project_id,
    'operation_type',p_operation_type,'individual_assignments',v_member_count,
    'teams_assigned',v_team_count,'team_results',v_team_results,'status','planned');
END;
$function$;


-- Client-scoped CountFlow access is also disabled when the standalone account is paused.
CREATE OR REPLACE FUNCTION counting_private.has_client_permission(p_client_id uuid,p_permission_code text)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
  SELECT counting_private.is_platform_owner()
    OR (
      counting_private.is_countflow_account_active((SELECT auth.uid()))
      AND EXISTS (
        SELECT 1
        FROM public.count_client_members cm
        JOIN public.count_roles r ON r.id=cm.role_id
        JOIN public.count_role_permissions rp ON rp.role_id=r.id
        WHERE cm.client_id=p_client_id
          AND cm.user_id=(SELECT auth.uid())
          AND cm.status='active'
          AND r.scope='client' AND r.is_active
          AND rp.permission_code=p_permission_code
      )
    );
$function$;

CREATE OR REPLACE FUNCTION public.count_is_member(p_project uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
  SELECT counting_private.is_member(p_project);
$function$;

-- Member directory reports the effective account state, not only the project-membership state.
CREATE OR REPLACE FUNCTION public.count_project_member_directory_v2(p_project_ids uuid[])
RETURNS TABLE(
  id uuid,project_id uuid,user_id uuid,email text,display_name text,username text,
  role text,role_id uuid,role_name text,status text,last_seen_at timestamptz,
  created_at timestamptz,application_permissions text[]
)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF p_project_ids IS NULL OR cardinality(p_project_ids)=0 THEN RETURN; END IF;
  IF cardinality(p_project_ids)>2000 THEN RAISE EXCEPTION 'PROJECT_SCOPE_TOO_LARGE'; END IF;
  RETURN QUERY
  SELECT
    m.id,m.project_id,m.user_id,lower(u.email::text),m.display_name,m.username,
    m.role,m.role_id,r.name,
    CASE WHEN counting_private.is_countflow_account_active(m.user_id) THEN m.status ELSE 'paused' END,
    m.last_seen_at,m.created_at,
    COALESCE(
      array_agg(DISTINCT rp.permission_code)
        FILTER (
          WHERE counting_private.is_countflow_account_active(m.user_id)
            AND (rp.permission_code LIKE 'app.%'
              OR rp.permission_code IN ('operation.read','operation.manage','team.read','team.manage','control.read'))
        ),
      ARRAY[]::text[]
    )
  FROM public.count_members m
  JOIN public.count_projects p ON p.id=m.project_id
  JOIN auth.users u ON u.id=m.user_id
  LEFT JOIN public.count_roles r ON r.id=m.role_id
  LEFT JOIN public.count_role_permissions rp ON rp.role_id=r.id
  WHERE m.project_id=ANY(p_project_ids)
    AND NOT counting_private.is_platform_owner_actor(m.user_id)
    AND (
      counting_private.is_platform_owner()
      OR counting_private.has_project_permission(m.project_id,'team.read')
      OR counting_private.has_project_permission(m.project_id,'team.manage')
      OR (
        p.client_id IS NOT NULL
        AND (
          counting_private.has_client_permission(p.client_id,'client.members.read')
          OR counting_private.has_client_permission(p.client_id,'role.manage')
        )
      )
    )
  GROUP BY m.id,m.project_id,m.user_id,u.email,m.display_name,m.username,
    m.role,m.role_id,r.name,m.status,m.last_seen_at,m.created_at
  ORDER BY m.created_at DESC,m.id;
END;
$function$;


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
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
  SELECT m.id,m.project_id,m.display_name,m.username,m.role,m.role_id,m.status,m.created_at
  FROM public.count_members m
  JOIN public.count_roles r ON r.id=m.role_id
  JOIN public.count_role_permissions app_grant ON app_grant.role_id=r.id
  WHERE (SELECT auth.uid()) IS NOT NULL
    AND counting_private.is_countflow_account_active((SELECT auth.uid()))
    AND m.user_id=(SELECT auth.uid())
    AND m.status='active'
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

COMMIT;

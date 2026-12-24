-- LVE-849 Phase 1: bind exactly one Supervisor membership to an operation.
-- No new table. Counter assignments and team snapshots remain count-only.

ALTER TABLE public.count_sessions
  ADD COLUMN IF NOT EXISTS supervisor_member_id uuid;

DO $fk$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint c
    WHERE c.conrelid='public.count_sessions'::regclass
      AND c.conname='count_sessions_supervisor_member_id_fkey'
  ) THEN
    ALTER TABLE public.count_sessions
      ADD CONSTRAINT count_sessions_supervisor_member_id_fkey
      FOREIGN KEY (supervisor_member_id)
      REFERENCES public.count_members(id)
      ON DELETE SET NULL;
  END IF;
END;
$fk$;

CREATE INDEX IF NOT EXISTS count_sessions_supervisor_member_idx
  ON public.count_sessions (supervisor_member_id, project_id)
  WHERE supervisor_member_id IS NOT NULL;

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
      WHERE s.id=p_session_id
        AND m.user_id=(SELECT auth.uid())
        AND m.status='active'
        AND NOT counting_private.is_platform_owner_actor(m.user_id)
        AND counting_private.is_countflow_account_active(m.user_id)
        AND counting_private.has_project_permission(s.project_id,'app.supervisor.access')
        AND counting_private.has_project_permission(s.project_id,'team.manage')
        AND counting_private.has_project_permission(s.project_id,'operation.read')
    );
$function$;

REVOKE ALL ON FUNCTION counting_private.is_assigned_session_supervisor(uuid)
  FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION counting_private.is_assigned_session_supervisor(uuid)
  TO authenticated;

CREATE OR REPLACE FUNCTION counting_private.guard_session_supervisor_member()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_user_id uuid;
  v_member_project uuid;
  v_member_status text;
  v_role_key text;
  v_role_scope text;
  v_role_active boolean;
  v_role_client_id uuid;
  v_project_client_id uuid;
BEGIN
  IF NEW.supervisor_member_id IS NULL THEN
    RETURN NEW;
  END IF;

  SELECT
    m.user_id,
    m.project_id,
    m.status,
    r.role_key,
    r.scope,
    r.is_active,
    r.client_id,
    p.client_id
  INTO
    v_user_id,
    v_member_project,
    v_member_status,
    v_role_key,
    v_role_scope,
    v_role_active,
    v_role_client_id,
    v_project_client_id
  FROM public.count_members m
  JOIN public.count_roles r ON r.id=m.role_id
  JOIN public.count_projects p ON p.id=m.project_id
  WHERE m.id=NEW.supervisor_member_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'SESSION_SUPERVISOR_MEMBERSHIP_NOT_FOUND';
  END IF;

  IF v_member_project IS DISTINCT FROM NEW.project_id THEN
    RAISE EXCEPTION 'SESSION_SUPERVISOR_PROJECT_SCOPE_MISMATCH';
  END IF;

  IF v_member_status IS DISTINCT FROM 'active'
     OR v_user_id IS NULL
     OR NOT counting_private.is_countflow_account_active(v_user_id)
     OR counting_private.is_platform_owner_actor(v_user_id) THEN
    RAISE EXCEPTION 'SESSION_SUPERVISOR_ACCOUNT_NOT_ACTIVE';
  END IF;

  IF v_role_key IS DISTINCT FROM 'supervisor'
     OR v_role_scope IS DISTINCT FROM 'project'
     OR v_role_active IS DISTINCT FROM true
     OR (v_role_client_id IS NOT NULL AND v_role_client_id IS DISTINCT FROM v_project_client_id)
     OR NOT EXISTS (
       SELECT 1
       FROM public.count_role_permissions rp
       WHERE rp.role_id=(
         SELECT m.role_id
         FROM public.count_members m
         WHERE m.id=NEW.supervisor_member_id
           AND m.project_id=NEW.project_id
       )
         AND rp.permission_code='app.supervisor.access'
     )
     OR NOT EXISTS (
       SELECT 1
       FROM public.count_role_permissions rp
       WHERE rp.role_id=(
         SELECT m.role_id
         FROM public.count_members m
         WHERE m.id=NEW.supervisor_member_id
           AND m.project_id=NEW.project_id
       )
         AND rp.permission_code='team.manage'
     )
     OR NOT EXISTS (
       SELECT 1
       FROM public.count_role_permissions rp
       WHERE rp.role_id=(
         SELECT m.role_id
         FROM public.count_members m
         WHERE m.id=NEW.supervisor_member_id
           AND m.project_id=NEW.project_id
       )
         AND rp.permission_code='operation.read'
     ) THEN
    RAISE EXCEPTION 'SESSION_SUPERVISOR_ROLE_NOT_ELIGIBLE';
  END IF;

  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION counting_private.guard_session_supervisor_member()
  FROM PUBLIC, anon, authenticated, service_role;

DROP TRIGGER IF EXISTS count_sessions_supervisor_member_guard ON public.count_sessions;
CREATE TRIGGER count_sessions_supervisor_member_guard
BEFORE INSERT OR UPDATE OF supervisor_member_id, project_id
ON public.count_sessions
FOR EACH ROW
EXECUTE FUNCTION counting_private.guard_session_supervisor_member();

-- Owner or a genuine Admin may set/clear the operation supervisor.
-- A Supervisor cannot use its own legacy app.admin.access permission for this action.
CREATE OR REPLACE FUNCTION public.count_set_session_supervisor(
  p_session_id uuid,
  p_supervisor_member_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_actor_is_owner boolean;
  v_actor_is_admin boolean;
  v_supervisor_user_id uuid;
  v_previous_supervisor_member_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT s.project_id,s.status,s.supervisor_member_id
  INTO v_project_id,v_session_status,v_previous_supervisor_member_id
  FROM public.count_sessions s
  WHERE s.id=p_session_id
  FOR UPDATE;

  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;

  v_actor_is_owner:=counting_private.is_platform_owner();

  v_actor_is_admin:=
    NOT counting_private.has_project_permission(v_project_id,'app.supervisor.access')
    AND counting_private.has_project_permission(v_project_id,'app.admin.access')
    AND counting_private.has_project_permission(v_project_id,'team.manage')
    AND counting_private.has_project_permission(v_project_id,'operation.manage');

  IF NOT v_actor_is_owner AND NOT v_actor_is_admin THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_OR_OPERATION_ADMIN_REQUIRED'
      USING ERRCODE='42501';
  END IF;

  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;

  IF p_supervisor_member_id IS NOT NULL THEN
    SELECT m.user_id
    INTO v_supervisor_user_id
    FROM public.count_members m
    JOIN public.count_roles r ON r.id=m.role_id
    JOIN public.count_projects p ON p.id=m.project_id
    WHERE m.id=p_supervisor_member_id
      AND m.project_id=v_project_id
      AND m.status='active'
      AND r.role_key='supervisor'
      AND r.scope='project'
      AND r.is_active IS TRUE
      AND (r.client_id IS NULL OR r.client_id=p.client_id)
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
    FOR UPDATE OF m;

    IF v_supervisor_user_id IS NULL
       OR NOT counting_private.is_countflow_account_active(v_supervisor_user_id)
       OR counting_private.is_platform_owner_actor(v_supervisor_user_id) THEN
      RAISE EXCEPTION 'TARGET_MEMBER_IS_NOT_AN_ACTIVE_SUPERVISOR';
    END IF;
  END IF;

  UPDATE public.count_sessions s
  SET supervisor_member_id=p_supervisor_member_id
  WHERE s.id=p_session_id
    AND s.project_id=v_project_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'SESSION_SUPERVISOR_UPDATE_NOT_CONFIRMED';
  END IF;

  RETURN jsonb_build_object(
    'session_id',p_session_id,
    'project_id',v_project_id,
    'previous_supervisor_member_id',v_previous_supervisor_member_id,
    'supervisor_member_id',p_supervisor_member_id,
    'updated',true
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.count_set_session_supervisor(uuid,uuid)
  FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.count_set_session_supervisor(uuid,uuid)
  TO authenticated;

-- Supervisor access must be explicitly bound to the selected operation.
-- Admin, Monitor, Counter, and Owner paths are retained as independent paths.
CREATE OR REPLACE FUNCTION counting_private.can_read_count_session(p_session_id uuid)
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
$function$;

-- Supervisor is not permitted to update the operation row directly (including status).
DROP POLICY IF EXISTS count_sessions_update ON public.count_sessions;
CREATE POLICY count_sessions_update ON public.count_sessions
FOR UPDATE TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    NOT counting_private.has_project_permission(public.count_sessions.project_id,'app.supervisor.access')
    AND counting_private.has_project_permission(public.count_sessions.project_id,'operation.manage')
  )
)
WITH CHECK (
  counting_private.is_platform_owner()
  OR (
    NOT counting_private.has_project_permission(public.count_sessions.project_id,'app.supervisor.access')
    AND counting_private.has_project_permission(public.count_sessions.project_id,'operation.manage')
  )
);

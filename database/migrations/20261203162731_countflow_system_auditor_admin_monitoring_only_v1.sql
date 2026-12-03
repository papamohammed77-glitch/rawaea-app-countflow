-- Restrict the built-in Auditor role to the Admin monitoring screen.
-- Existing project memberships are guarded so no live account is silently downgraded.
BEGIN;
DO $migration$
DECLARE
  v_auditor_role_id uuid;
  v_existing_memberships bigint;
BEGIN
  SELECT r.id
    INTO v_auditor_role_id
  FROM public.count_roles r
  WHERE r.role_key = 'auditor'
    AND r.scope = 'project'
    AND r.is_system = true
    AND r.client_id IS NULL
    AND r.is_active = true;

  IF v_auditor_role_id IS NULL THEN
    RAISE EXCEPTION 'SYSTEM_AUDITOR_ROLE_NOT_FOUND_OR_NOT_ACTIVE';
  END IF;

  SELECT count(*)
    INTO v_existing_memberships
  FROM public.count_members m
  WHERE m.role_id = v_auditor_role_id
    AND m.status <> 'removed';

  IF v_existing_memberships > 0 THEN
    RAISE EXCEPTION 'SYSTEM_AUDITOR_ROLE_HAS_EXISTING_MEMBERSHIPS:%', v_existing_memberships;
  END IF;

  DELETE FROM public.count_role_permissions rp
  WHERE rp.role_id = v_auditor_role_id
    AND rp.permission_code IN ('operation.read', 'team.read', 'app.monitoring.access');

  IF NOT EXISTS (
    SELECT 1 FROM public.count_role_permissions rp
    WHERE rp.role_id = v_auditor_role_id AND rp.permission_code = 'app.admin.access'
  ) OR NOT EXISTS (
    SELECT 1 FROM public.count_role_permissions rp
    WHERE rp.role_id = v_auditor_role_id AND rp.permission_code = 'control.read'
  ) THEN
    RAISE EXCEPTION 'SYSTEM_AUDITOR_MONITORING_SCOPE_INCOMPLETE';
  END IF;
END;
$migration$;
COMMIT;

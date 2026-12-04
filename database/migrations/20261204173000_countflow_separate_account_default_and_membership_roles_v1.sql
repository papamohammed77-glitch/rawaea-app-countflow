-- LVE-818 correction: the account default role and each engagement membership role are independent.
-- Updating a reusable account default must not overwrite client/project-specific membership roles.
BEGIN;

CREATE OR REPLACE FUNCTION public.count_set_user_default_role(p_user_id uuid,p_role_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_role public.count_roles;
  v_old_role_id uuid;
BEGIN
  IF NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED' USING ERRCODE='42501';
  END IF;
  IF p_user_id IS NULL OR p_user_id=(SELECT auth.uid()) THEN
    RAISE EXCEPTION 'INVALID_TARGET_ACCOUNT';
  END IF;
  IF counting_private.is_platform_owner_actor(p_user_id) THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_PROTECTED';
  END IF;

  SELECT r.* INTO v_role
  FROM public.count_roles r
  WHERE r.id=p_role_id
    AND r.client_id IS NULL
    AND r.scope='project'
    AND r.is_active;
  IF NOT FOUND OR v_role.role_key='client_admin' THEN
    RAISE EXCEPTION 'GLOBAL_ROLE_NOT_FOUND_OR_INACTIVE';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.count_role_permissions rp
    WHERE rp.role_id=p_role_id AND rp.permission_code='app.counter.access'
  ) AND NOT EXISTS (
    SELECT 1 FROM public.count_role_permissions rp
    WHERE rp.role_id=p_role_id AND rp.permission_code='count.entry.create'
  ) THEN
    RAISE EXCEPTION 'APP_COUNTER_REQUIRES_COUNT_ENTRY_CREATE';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.count_role_permissions rp
    WHERE rp.role_id=p_role_id AND rp.permission_code='app.supervisor.access'
  ) AND (
    NOT EXISTS (
      SELECT 1 FROM public.count_role_permissions rp
      WHERE rp.role_id=p_role_id AND rp.permission_code='team.manage'
    ) OR NOT EXISTS (
      SELECT 1 FROM public.count_role_permissions rp
      WHERE rp.role_id=p_role_id
        AND rp.permission_code IN ('operation.read','operation.manage')
    )
  ) THEN
    RAISE EXCEPTION 'APP_SUPERVISOR_REQUIRES_TEAM_AND_OPERATION_ACCESS';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.count_role_permissions rp
    WHERE rp.role_id=p_role_id AND rp.permission_code='app.monitoring.access'
  ) AND NOT EXISTS (
    SELECT 1 FROM public.count_role_permissions rp
    WHERE rp.role_id=p_role_id AND rp.permission_code='control.read'
  ) THEN
    RAISE EXCEPTION 'APP_MONITORING_REQUIRES_CONTROL_READ';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.count_role_permissions rp
    WHERE rp.role_id=p_role_id AND rp.permission_code='app.admin.access'
  ) AND NOT EXISTS (
    SELECT 1 FROM public.count_role_permissions rp
    WHERE rp.role_id=p_role_id
      AND rp.permission_code IN ('operation.read','operation.manage','team.read','team.manage','control.read')
  ) THEN
    RAISE EXCEPTION 'APP_ADMIN_REQUIRES_SCREEN_PERMISSION';
  END IF;

  SELECT ua.default_role_id INTO v_old_role_id
  FROM public.count_user_accounts ua
  WHERE ua.user_id=p_user_id
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'USER_ACCOUNT_NOT_FOUND';
  END IF;

  UPDATE public.count_user_accounts
  SET default_role_id=p_role_id,
      updated_by=(SELECT auth.uid()),
      updated_at=now()
  WHERE user_id=p_user_id;

  INSERT INTO public.count_user_audit_log(user_id,actor_id,action,details)
  VALUES(
    p_user_id,
    (SELECT auth.uid()),
    'account.default_role_changed',
    jsonb_build_object('previous_role_id',v_old_role_id,'role_id',p_role_id)
  );

  RETURN jsonb_build_object(
    'user_id',p_user_id,
    'role_id',p_role_id,
    'default_role_id',p_role_id,
    'role_name',v_role.name,
    'membership_roles_unchanged',true
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.count_set_user_default_role(uuid,uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_set_user_default_role(uuid,uuid) TO authenticated;

COMMIT;

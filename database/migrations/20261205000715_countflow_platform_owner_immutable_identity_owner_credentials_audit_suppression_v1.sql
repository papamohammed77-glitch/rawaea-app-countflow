BEGIN;
ALTER TABLE public.count_platform_settings ADD COLUMN IF NOT EXISTS owner_user_id uuid;
DO $migration$
DECLARE v_owner_id uuid; v_owner_count integer; v_existing_owner_id uuid;
BEGIN
  SELECT owner_user_id INTO v_existing_owner_id FROM public.count_platform_settings WHERE id=1 FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'COUNT_PLATFORM_SETTINGS_SINGLETON_MISSING'; END IF;
  IF v_existing_owner_id IS NULL THEN
    SELECT count(*) INTO v_owner_count FROM auth.users
    WHERE lower(coalesce(email,''))='owner@rawaea.com' AND email_confirmed_at IS NOT NULL;
    IF v_owner_count <> 1 THEN RAISE EXCEPTION 'EXPECTED_EXACTLY_ONE_CONFIRMED_BOOTSTRAP_OWNER,_FOUND:%',v_owner_count; END IF;
    SELECT id INTO v_owner_id FROM auth.users
    WHERE lower(coalesce(email,''))='owner@rawaea.com' AND email_confirmed_at IS NOT NULL LIMIT 1;
    UPDATE public.count_platform_settings SET owner_user_id=v_owner_id WHERE id=1;
  ELSE
    IF NOT EXISTS (SELECT 1 FROM auth.users u WHERE u.id=v_existing_owner_id AND u.email_confirmed_at IS NOT NULL) THEN
      RAISE EXCEPTION 'BOUND_PLATFORM_OWNER_AUTH_IDENTITY_MISSING_OR_UNCONFIRMED';
    END IF;
  END IF;
END
$migration$;
DO $migration$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.count_platform_settings'::regclass AND conname='count_platform_settings_owner_user_id_fkey') THEN
    ALTER TABLE public.count_platform_settings ADD CONSTRAINT count_platform_settings_owner_user_id_fkey FOREIGN KEY (owner_user_id) REFERENCES auth.users(id) ON DELETE RESTRICT;
  END IF;
END
$migration$;
ALTER TABLE public.count_platform_settings ALTER COLUMN owner_user_id SET NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS count_platform_settings_owner_user_id_uq ON public.count_platform_settings(owner_user_id);
REVOKE ALL ON TABLE public.count_platform_settings FROM PUBLIC, anon, authenticated;
GRANT SELECT (id, license_emails, updated_at) ON TABLE public.count_platform_settings TO authenticated;
GRANT UPDATE (license_emails, updated_by, updated_at) ON TABLE public.count_platform_settings TO authenticated;
DROP POLICY IF EXISTS count_platform_settings_owner_insert ON public.count_platform_settings;
CREATE OR REPLACE FUNCTION counting_private.is_platform_owner()
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.count_platform_settings s
    JOIN auth.users u ON u.id=s.owner_user_id
    WHERE s.id=1 AND s.owner_user_id=(SELECT auth.uid()) AND u.email_confirmed_at IS NOT NULL
  );
$function$;
CREATE OR REPLACE FUNCTION counting_private.is_platform_owner_actor(p_user_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $function$
  SELECT p_user_id IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.count_platform_settings s WHERE s.id=1 AND s.owner_user_id=p_user_id
  );
$function$;
REVOKE ALL ON FUNCTION counting_private.is_platform_owner() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION counting_private.is_platform_owner() TO authenticated;
REVOKE ALL ON FUNCTION counting_private.is_platform_owner_actor(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION counting_private.is_platform_owner_actor(uuid) TO authenticated;
CREATE OR REPLACE FUNCTION public.count_is_platform_owner()
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $function$ SELECT counting_private.is_platform_owner(); $function$;
REVOKE ALL ON FUNCTION public.count_is_platform_owner() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_is_platform_owner() TO authenticated;
CREATE OR REPLACE FUNCTION public.count_bootstrap_project_owner()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $function$
DECLARE v_email text; v_confirmed boolean;
BEGIN
  SELECT lower(coalesce(u.email,'')),u.email_confirmed_at IS NOT NULL INTO v_email,v_confirmed
  FROM auth.users u WHERE u.id=NEW.created_by;
  IF FOUND AND counting_private.is_platform_owner_actor(NEW.created_by) AND v_confirmed THEN
    INSERT INTO public.count_members(project_id,user_id,display_name,username,role,status)
    VALUES (NEW.id,NEW.created_by,'مالك CountFlow',v_email,'supervisor','active')
    ON CONFLICT(project_id,user_id) DO NOTHING;
    RETURN NEW;
  END IF;
  IF NEW.client_id IS NULL OR NOT counting_private.has_client_permission(NEW.client_id,'project.create') THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_OR_CLIENT_PROJECT_CREATE_PERMISSION_REQUIRED';
  END IF;
  RETURN NEW;
END
$function$;
DO $migration$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.count_roles'::regclass AND conname='count_roles_reserved_platform_owner_key_check') THEN
    ALTER TABLE public.count_roles ADD CONSTRAINT count_roles_reserved_platform_owner_key_check CHECK (lower(btrim(role_key)) NOT IN ('owner','platform_owner'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.count_roles'::regclass AND conname='count_roles_reserved_platform_owner_name_check') THEN
    ALTER TABLE public.count_roles ADD CONSTRAINT count_roles_reserved_platform_owner_name_check
    CHECK (lower(btrim(name)) NOT IN ('owner','platform owner','platform_owner','مالك المنصة','مالك countflow','مالك كاونت فلو'));
  END IF;
END
$migration$;
CREATE OR REPLACE FUNCTION counting_private.suppress_platform_owner_audit_insert()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $function$
BEGIN
  IF NEW.actor_id IS NOT NULL AND counting_private.is_platform_owner_actor(NEW.actor_id) THEN RETURN NULL; END IF;
  RETURN NEW;
END;
$function$;
REVOKE ALL ON FUNCTION counting_private.suppress_platform_owner_audit_insert() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS count_audit_skip_platform_owner_actor ON public.count_audit_log;
CREATE TRIGGER count_audit_skip_platform_owner_actor BEFORE INSERT ON public.count_audit_log
FOR EACH ROW EXECUTE FUNCTION counting_private.suppress_platform_owner_audit_insert();
DROP TRIGGER IF EXISTS count_user_audit_skip_platform_owner_actor ON public.count_user_audit_log;
CREATE TRIGGER count_user_audit_skip_platform_owner_actor BEFORE INSERT ON public.count_user_audit_log
FOR EACH ROW EXECUTE FUNCTION counting_private.suppress_platform_owner_audit_insert();
DROP TRIGGER IF EXISTS count_client_audit_skip_platform_owner_actor ON public.count_client_audit_log;
CREATE TRIGGER count_client_audit_skip_platform_owner_actor BEFORE INSERT ON public.count_client_audit_log
FOR EACH ROW EXECUTE FUNCTION counting_private.suppress_platform_owner_audit_insert();
DROP POLICY IF EXISTS count_audit_read ON public.count_audit_log;
CREATE POLICY count_audit_read ON public.count_audit_log FOR SELECT TO authenticated
USING (NOT counting_private.is_platform_owner_actor(actor_id)
AND (counting_private.is_platform_owner() OR counting_private.is_supervisor(project_id)));
DROP POLICY IF EXISTS count_user_audit_log_read ON public.count_user_audit_log;
CREATE POLICY count_user_audit_log_read ON public.count_user_audit_log FOR SELECT TO authenticated
USING (counting_private.is_platform_owner() AND NOT counting_private.is_platform_owner_actor(actor_id));
DROP POLICY IF EXISTS count_client_audit_read ON public.count_client_audit_log;
CREATE POLICY count_client_audit_read ON public.count_client_audit_log FOR SELECT TO authenticated
USING (NOT counting_private.is_platform_owner_actor(actor_id)
AND (counting_private.is_platform_owner() OR counting_private.has_client_permission(client_id,'client.read')));
COMMIT;

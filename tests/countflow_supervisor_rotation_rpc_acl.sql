-- LVE-845 read-only verification for the supervisor rotation RPC.
-- Catalog-only assertions; this script creates no fixtures and changes no data.
DO $verify$
DECLARE
  v_oid oid;
  v_security_definer boolean;
  v_config text[];
  v_definition text;
BEGIN
  SELECT p.oid,p.prosecdef,p.proconfig,pg_get_functiondef(p.oid)
    INTO v_oid,v_security_definer,v_config,v_definition
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='public'
    AND p.proname='count_rotate_session_member'
    AND pg_get_function_identity_arguments(p.oid)='p_session_id uuid, p_member_id uuid, p_location_id uuid, p_action text, p_replacement_member_id uuid';

  IF v_oid IS NULL THEN
    RAISE EXCEPTION 'SUPERVISOR_ROTATION_RPC_MISSING';
  END IF;
  IF NOT v_security_definer THEN
    RAISE EXCEPTION 'SUPERVISOR_ROTATION_RPC_MUST_BE_SECURITY_DEFINER';
  END IF;
  IF NOT ('search_path=""'=ANY(COALESCE(v_config,ARRAY[]::text[]))) THEN
    RAISE EXCEPTION 'SUPERVISOR_ROTATION_RPC_SEARCH_PATH_NOT_EMPTY';
  END IF;
  IF NOT has_function_privilege('authenticated',v_oid,'EXECUTE') THEN
    RAISE EXCEPTION 'AUTHENTICATED_EXECUTE_REQUIRED';
  END IF;
  IF has_function_privilege('anon',v_oid,'EXECUTE')
     OR has_function_privilege('service_role',v_oid,'EXECUTE') THEN
    RAISE EXCEPTION 'UNAUTHORIZED_ROLE_HAS_EXECUTE';
  END IF;
  IF EXISTS (
    SELECT 1 FROM aclexplode((SELECT p.proacl FROM pg_proc p WHERE p.oid=v_oid)) acl
    WHERE acl.grantee=0 AND acl.privilege_type='EXECUTE'
  ) THEN
    RAISE EXCEPTION 'PUBLIC_EXECUTE_MUST_BE_REVOKED';
  END IF;
  IF position('counting_private.has_project_permission' in v_definition)=0
     OR position('team.manage' in v_definition)=0
     OR position('operation.manage' in v_definition)=0
     OR position('count.entry.create' in v_definition)=0
     OR position('count_history_preserved' in v_definition)=0 THEN
    RAISE EXCEPTION 'SUPERVISOR_ROTATION_RPC_GUARD_OR_HISTORY_CONTRACT_MISSING';
  END IF;
END;
$verify$;

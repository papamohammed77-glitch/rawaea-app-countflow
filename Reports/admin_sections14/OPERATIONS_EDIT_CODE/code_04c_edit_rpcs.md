# RPC — Supervisor assignment and guarded delete

## public.count_set_session_supervisor
Signature: `public.count_set_session_supervisor(p_session_id uuid, p_supervisor_member_id uuid) → jsonb`
Security definer: `true` (pg_proc.prosecdef)
Source: read-only pg_get_functiondef from Supabase staging hfzznsiprnwkpayskzhu.

```sql
CREATE OR REPLACE FUNCTION public.count_set_session_supervisor(p_session_id uuid, p_supervisor_member_id uuid)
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
$function$

```

## public.count_delete_operation_v1
Signature: `public.count_delete_operation_v1(p_session_id uuid) → jsonb`
Security definer: `false` (pg_proc.prosecdef)
Source: read-only pg_get_functiondef from Supabase staging hfzznsiprnwkpayskzhu.

```sql
CREATE OR REPLACE FUNCTION public.count_delete_operation_v1(p_session_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions%ROWTYPE;
BEGIN
  IF NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED';
  END IF;
  IF p_session_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_ID_REQUIRED';
  END IF;

  SELECT s.* INTO v_session
    FROM public.count_sessions s
   WHERE s.id=p_session_id
   FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND_OR_NOT_VISIBLE';
  END IF;
  IF v_session.status<>'planned' THEN
    RAISE EXCEPTION 'ONLY_PLANNED_OPERATIONS_CAN_BE_DELETED';
  END IF;

  IF EXISTS (SELECT 1 FROM public.count_entries e WHERE e.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_expected_balances b WHERE b.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_import_batches b WHERE b.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_alerts a WHERE a.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_exports e WHERE e.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_reconciliation_runs r WHERE r.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_reconciliation_lines r WHERE r.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_recount_tasks t WHERE t.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_presence p WHERE p.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_shelf_images i WHERE i.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_session_product_costs c WHERE c.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_pending_intakes i WHERE i.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_pending_intake_resolutions r WHERE r.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_session_teams t WHERE t.session_id=p_session_id)
     OR EXISTS (SELECT 1 FROM public.count_assignments a WHERE a.session_id=p_session_id) THEN
    RAISE EXCEPTION 'OPERATION_HAS_HISTORY_OR_LINKED_DATA; ARCHIVE_NOT_AVAILABLE_WITHOUT_SCHEMA_CHANGE';
  END IF;

  DELETE FROM public.count_sessions s WHERE s.id=p_session_id;
  RETURN jsonb_build_object('deleted',true,'session_id',p_session_id,
                            'audit_trigger','countflow_audit_row_change');
END;
$function$

```

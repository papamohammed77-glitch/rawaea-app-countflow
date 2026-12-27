-- An explicit operation assignment may create OR reactivate the project's
-- membership for an active, eligible account. Account pause still blocks access.
-- Directory eligibility must include paused memberships so the Owner/assigned
-- Supervisor can select the account and the atomic RPC can reactivate it.
-- No tables, columns, indexes, triggers, or RLS policies are changed.

DO $migration$
DECLARE
  v_definition text;
  v_old_membership_filter text := $old$WHERE m.user_id=ua.user_id AND m.status='active'$old$;
  v_new_membership_filter text := $new$WHERE m.user_id=ua.user_id$new$;
  v_old_status_gate text := $old$IF v_member_status IS DISTINCT FROM 'active' THEN RAISE EXCEPTION 'TARGET_PROJECT_MEMBERSHIP_NOT_ACTIVE'; END IF;$old$;
  v_new_status_gate text := $new$IF v_member_status='paused' THEN
      UPDATE public.count_members SET status='active' WHERE id=v_member_id;
      v_member_status:='active';
    END IF;
    IF v_member_status IS DISTINCT FROM 'active' THEN RAISE EXCEPTION 'TARGET_PROJECT_MEMBERSHIP_NOT_ACTIVE'; END IF;$new$;
BEGIN
  -- Owner global directory: include role permissions from paused project rows.
  SELECT pg_get_functiondef('public.count_user_directory()'::regprocedure) INTO v_definition;
  IF position(v_old_membership_filter in v_definition)=0 THEN
    RAISE EXCEPTION 'COUNT_USER_DIRECTORY_MEMBERSHIP_FILTER_NOT_FOUND';
  END IF;
  v_definition:=replace(v_definition,v_old_membership_filter,v_new_membership_filter);
  EXECUTE v_definition;

  -- Project directory: include eligible paused memberships for explicit re-link.
  SELECT pg_get_functiondef('public.count_project_assignable_account_directory(uuid[])'::regprocedure) INTO v_definition;
  IF position(v_old_membership_filter in v_definition)=0 THEN
    RAISE EXCEPTION 'PROJECT_ACCOUNT_DIRECTORY_MEMBERSHIP_FILTER_NOT_FOUND';
  END IF;
  v_definition:=replace(v_definition,v_old_membership_filter,v_new_membership_filter);
  EXECUTE v_definition;

  -- Atomic assignment wrappers reactivate a paused membership after account,
  -- role, permission, and session validation; any later failure rolls back.
  SELECT pg_get_functiondef('public.count_ensure_membership_and_set_supervisor(uuid,uuid)'::regprocedure) INTO v_definition;
  IF position(v_old_status_gate in v_definition)=0 THEN
    RAISE EXCEPTION 'SUPERVISOR_WRAPPER_STATUS_GATE_NOT_FOUND';
  END IF;
  v_definition:=replace(v_definition,v_old_status_gate,v_new_status_gate);
  EXECUTE v_definition;

  SELECT pg_get_functiondef('public.count_ensure_membership_and_assign_member(uuid,uuid)'::regprocedure) INTO v_definition;
  IF position(v_old_status_gate in v_definition)=0 THEN
    RAISE EXCEPTION 'COUNTER_WRAPPER_STATUS_GATE_NOT_FOUND';
  END IF;
  v_definition:=replace(v_definition,v_old_status_gate,v_new_status_gate);
  EXECUTE v_definition;

  SELECT pg_get_functiondef('public.count_ensure_membership_and_replace_counter(uuid,uuid,uuid,uuid[])'::regprocedure) INTO v_definition;
  IF position(v_old_status_gate in v_definition)=0 THEN
    RAISE EXCEPTION 'REPLACE_WRAPPER_STATUS_GATE_NOT_FOUND';
  END IF;
  v_definition:=replace(v_definition,v_old_status_gate,v_new_status_gate);
  EXECUTE v_definition;
END;
$migration$;

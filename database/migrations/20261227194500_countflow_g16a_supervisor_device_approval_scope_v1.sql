-- G16-A D1: Supervisor device approval and queue waiver are scoped to exact assigned operation.
CREATE OR REPLACE FUNCTION counting_private.can_manage_session_device(p_session_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
 SELECT (SELECT auth.uid()) IS NOT NULL
 AND EXISTS(SELECT 1 FROM public.count_sessions s
  WHERE s.id=p_session_id AND s.status IN ('planned','active','paused','review')
  AND (
   counting_private.is_platform_owner()
   OR counting_private.has_project_permission(s.project_id,'device.manage')
   OR (
    counting_private.has_project_permission(s.project_id,'app.supervisor.access')
    AND counting_private.is_assigned_session_supervisor(s.id)
    AND EXISTS(
     SELECT 1 FROM public.count_members m
     JOIN public.count_roles r ON r.id=m.role_id AND r.role_key='supervisor'
       AND r.scope='project' AND r.client_id IS NULL AND r.is_active
     JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='device.manage'
     WHERE m.user_id=(SELECT auth.uid()) AND m.project_id=s.project_id AND m.status='active'
    )
   )
  ));
$function$;
REVOKE ALL ON FUNCTION counting_private.can_manage_session_device(uuid) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION counting_private.can_manage_session_device(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.count_supervisor_set_device_status(p_session_id uuid,p_device_id uuid,p_status text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE v_session public.count_sessions; v_device public.count_devices; v_action text;
BEGIN
 IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501'; END IF;
 IF p_status NOT IN ('active','revoked') THEN RAISE EXCEPTION 'INVALID_DEVICE_STATUS'; END IF;
 SELECT * INTO v_session FROM public.count_sessions WHERE id=p_session_id FOR UPDATE;
 IF NOT FOUND OR NOT counting_private.can_manage_session_device(p_session_id) THEN
  RAISE EXCEPTION 'SESSION_NOT_FOUND_OR_FORBIDDEN' USING ERRCODE='42501';
 END IF;
 SELECT * INTO v_device FROM public.count_devices d
 WHERE d.id=p_device_id AND d.project_id=v_session.project_id
 AND EXISTS(SELECT 1 FROM public.count_assignments a JOIN public.count_members m ON m.id=a.member_id AND m.project_id=a.project_id
  WHERE a.project_id=v_session.project_id AND a.session_id=p_session_id AND a.member_id=d.member_id
   AND a.status IN ('assigned','active','done') AND m.role='counter')
 FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'DEVICE_NOT_FOUND_IN_ASSIGNED_SESSION'; END IF;
 IF v_device.status=p_status THEN RETURN jsonb_build_object('ok',true,'already_set',true,'device_id',p_device_id,'status',p_status,'session_id',p_session_id); END IF;
 IF p_status='active' AND v_device.status NOT IN ('pending','revoked','active') THEN RAISE EXCEPTION 'DEVICE_CANNOT_BE_APPROVED_FROM_CURRENT_STATUS'; END IF;
 UPDATE public.count_devices SET status=p_status,
  revoked_by=CASE WHEN p_status='revoked' THEN (SELECT auth.uid()) ELSE NULL END,
  revoked_at=CASE WHEN p_status='revoked' THEN now() ELSE NULL END WHERE id=p_device_id;
 v_action:=CASE WHEN p_status='active' AND v_device.status='pending' THEN 'device.approved'
  WHEN p_status='active' THEN 'device.reactivated' ELSE 'device.revoked' END;
 INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
 VALUES(v_session.project_id,(SELECT auth.uid()),v_action,'device',p_device_id,
  jsonb_build_object('session_id',p_session_id,'member_id',v_device.member_id,'device_id',v_device.device_id,
   'previous_status',v_device.status,'new_status',p_status));
 RETURN jsonb_build_object('ok',true,'session_id',p_session_id,'device_id',p_device_id,'member_id',v_device.member_id,'status',p_status,'action',v_action);
END;
$function$;
REVOKE ALL ON FUNCTION public.count_supervisor_set_device_status(uuid,uuid,text) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.count_supervisor_set_device_status(uuid,uuid,text) TO authenticated;

DO $waiver$
DECLARE
 v_oid oid:='public.count_waive_device_queue(uuid,uuid,text,text)'::regprocedure;
 v_definition text;
 v_old text:='IF NOT FOUND OR NOT counting_private.has_project_permission(v_session.project_id,''device.manage'') THEN';
 v_new text:='IF NOT FOUND OR NOT (counting_private.has_project_permission(v_session.project_id,''device.manage'') OR counting_private.can_manage_session_device(p_session_id)) THEN';
 v_insert text:=$guard$
 IF NOT EXISTS(SELECT 1 FROM public.count_assignments a WHERE a.project_id=v_session.project_id
  AND a.session_id=p_session_id AND a.member_id=p_member_id AND a.status IN ('assigned','active','done'))
 THEN RAISE EXCEPTION 'DEVICE_COUNTER_NOT_ASSIGNED_TO_SESSION'; END IF;
 SELECT * INTO v_presence
$guard$;
BEGIN
 v_definition:=pg_get_functiondef(v_oid);
 IF position(v_old IN v_definition)=0 THEN RAISE EXCEPTION 'G16A_DEVICE_WAIVER_AUTHORIZATION_SOURCE_NOT_FOUND'; END IF;
 v_definition:=replace(v_definition,v_old,v_new);
 IF position('  SELECT * INTO v_presence' IN v_definition)=0 THEN RAISE EXCEPTION 'G16A_DEVICE_WAIVER_PRESENCE_SOURCE_NOT_FOUND'; END IF;
 v_definition:=replace(v_definition,'  SELECT * INTO v_presence',v_insert);
 EXECUTE v_definition;
END;
$waiver$;

DO $verify$
BEGIN
 IF NOT has_function_privilege('authenticated','public.count_supervisor_set_device_status(uuid,uuid,text)'::regprocedure,'EXECUTE')
  OR has_function_privilege('anon','public.count_supervisor_set_device_status(uuid,uuid,text)'::regprocedure,'EXECUTE') THEN
  RAISE EXCEPTION 'G16A_DEVICE_APPROVAL_RPC_ACL_INVALID';
 END IF;
 IF position('counting_private.can_manage_session_device(p_session_id)' IN pg_get_functiondef('public.count_waive_device_queue(uuid,uuid,text,text)'::regprocedure))=0
 THEN RAISE EXCEPTION 'G16A_DEVICE_WAIVER_SCOPED_GUARD_MISSING'; END IF;
END;
$verify$;

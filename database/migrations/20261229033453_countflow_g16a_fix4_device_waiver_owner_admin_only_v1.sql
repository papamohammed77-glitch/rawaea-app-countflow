-- G16-A-FIX-4 D-WAIVER: device queue waiver is Owner/Admin only.
-- Supervisor permissions do not authorize device queue waiver, even when a role row
-- contains device.manage. The Admin app remains the sole non-owner UI caller.

CREATE OR REPLACE FUNCTION counting_private.can_manage_session_device(p_session_id uuid)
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
        AND s.status IN ('planned','active','paused','review')
        AND (
          counting_private.is_platform_owner()
          OR (
            counting_private.has_project_permission(s.project_id,'app.admin.access')
            AND counting_private.has_project_permission(s.project_id,'device.manage')
          )
        )
    );
$function$;

CREATE OR REPLACE FUNCTION public.count_waive_device_queue(
  p_session_id uuid,
  p_member_id uuid,
  p_device_id text,
  p_reason text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_presence public.count_presence;
  v_actor uuid := (SELECT auth.uid());
BEGIN
  IF nullif(btrim(p_reason),'') IS NULL OR length(btrim(p_reason))<10 OR length(btrim(p_reason))>1000 THEN
    RAISE EXCEPTION 'DEVICE_QUEUE_WAIVER_REASON_REQUIRED';
  END IF;

  SELECT * INTO v_session FROM public.count_sessions WHERE id=p_session_id FOR UPDATE;
  IF NOT FOUND OR NOT counting_private.can_manage_session_device(p_session_id) THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND_OR_FORBIDDEN';
  END IF;
  IF v_session.status='completed' THEN RAISE EXCEPTION 'SESSION_ALREADY_COMPLETED'; END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=p_member_id AND m.project_id=v_session.project_id
      AND EXISTS (
        SELECT 1 FROM public.count_role_permissions rp
        WHERE rp.role_id=m.role_id AND rp.permission_code='count.entry.create'
      )
  ) THEN RAISE EXCEPTION 'COUNTER_DEVICE_NOT_FOUND'; END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.count_assignments a
    WHERE a.project_id=v_session.project_id
      AND a.session_id=p_session_id
      AND a.member_id=p_member_id
      AND a.status IN ('assigned','active','done')
  ) THEN RAISE EXCEPTION 'DEVICE_COUNTER_NOT_ASSIGNED_TO_SESSION'; END IF;

  SELECT * INTO v_presence
  FROM public.count_presence p
  WHERE p.session_id=p_session_id AND p.member_id=p_member_id AND p.device_id=p_device_id
  FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'DEVICE_PRESENCE_NOT_FOUND'; END IF;
  IF v_presence.pending_queue_count=0
     AND v_presence.acknowledged_lifecycle_version=v_session.sync_barrier_version
     AND v_presence.queue_resolution IS DISTINCT FROM 'waived' THEN
    RAISE EXCEPTION 'DEVICE_QUEUE_ALREADY_CLEAR';
  END IF;

  UPDATE public.count_presence
  SET queue_resolution='waived',
      queue_resolution_reason=btrim(p_reason),
      queue_resolved_by=v_actor,
      queue_resolved_at=now(),
      acknowledged_lifecycle_version=v_session.sync_barrier_version
  WHERE session_id=p_session_id AND member_id=p_member_id AND device_id=p_device_id
  RETURNING * INTO v_presence;

  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(
    v_session.project_id,v_actor,'device.queue_waived','count_device_queue',p_session_id,
    jsonb_build_object(
      'session_id',p_session_id,'member_id',p_member_id,'device_id',p_device_id,
      'pending_queue_count',v_presence.pending_queue_count,
      'pending_queue_digest',v_presence.pending_queue_digest,
      'last_queue_reported_at',v_presence.queue_reported_at,
      'lifecycle_version',v_session.sync_barrier_version,
      'reason',btrim(p_reason)
    )
  );

  RETURN jsonb_build_object(
    'ok',true,'session_id',p_session_id,'member_id',p_member_id,
    'device_id',p_device_id,'resolution','waived',
    'pending_queue_count',v_presence.pending_queue_count,
    'pending_queue_digest',v_presence.pending_queue_digest
  );
END;
$function$;

DO $verify_owner_admin_waiver$
DECLARE
  v_helper text;
  v_waiver text;
BEGIN
  SELECT pg_get_functiondef('counting_private.can_manage_session_device(uuid)'::regprocedure)
    INTO v_helper;
  SELECT pg_get_functiondef('public.count_waive_device_queue(uuid,uuid,text,text)'::regprocedure)
    INTO v_waiver;
  IF v_helper NOT ILIKE '%app.admin.access%'
     OR v_helper NOT ILIKE '%device.manage%'
     OR v_helper ILIKE '%is_assigned_session_supervisor%' THEN
    RAISE EXCEPTION 'D_WAIVER_HELPER_NOT_OWNER_ADMIN_ONLY';
  END IF;
  IF v_waiver ILIKE '%OR counting_private.has_project_permission(v_session.project_id,%device.manage%' THEN
    RAISE EXCEPTION 'D_WAIVER_DIRECT_DEVICE_PERMISSION_BYPASS_REMAINS';
  END IF;
  IF v_waiver NOT ILIKE '%can_manage_session_device(p_session_id)%' THEN
    RAISE EXCEPTION 'D_WAIVER_RPC_NOT_GATED_BY_OWNER_ADMIN_HELPER';
  END IF;
END;
$verify_owner_admin_waiver$;

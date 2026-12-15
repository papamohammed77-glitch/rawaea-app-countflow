BEGIN;

-- LVE-849: a project membership opens the Supervisor shell only.
-- A NULL-location count_assignments row is the explicit operation link.
-- No new tables or account/project-wide operation grants are introduced.

CREATE OR REPLACE FUNCTION counting_private.supervisor_has_session_assignment(p_session_id uuid)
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
        ON m.project_id=s.project_id
       AND m.user_id=(SELECT auth.uid())
       AND m.status='active'
      JOIN public.count_assignments a
        ON a.project_id=s.project_id
       AND a.session_id=s.id
       AND a.member_id=m.id
       AND a.location_id IS NULL
      WHERE s.id=p_session_id
        AND NOT counting_private.is_platform_owner_actor(m.user_id)
        AND counting_private.is_countflow_account_active(m.user_id)
        AND counting_private.has_project_permission(s.project_id,'app.supervisor.access')
        AND counting_private.has_project_permission(s.project_id,'team.manage')
        AND (
          counting_private.has_project_permission(s.project_id,'operation.read')
          OR counting_private.has_project_permission(s.project_id,'operation.manage')
        )
        AND (
          (s.status IN ('planned','active','paused','review')
            AND a.status IN ('assigned','active'))
          OR (s.status IN ('completed','cancelled') AND a.status='done')
        )
    );
$function$;

REVOKE ALL ON FUNCTION counting_private.supervisor_has_session_assignment(uuid)
  FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION counting_private.supervisor_has_session_assignment(uuid)
  TO authenticated;

-- Validate the operation link as a Supervisor membership OR a Counter membership.
-- A Supervisor link is always operation-wide (location_id IS NULL), but is not a count assignment.
CREATE OR REPLACE FUNCTION counting_private.set_count_assignment_project_id()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_session_project uuid;
  v_session_status text;
  v_member_project uuid;
  v_operation_root uuid;
  v_is_counter boolean;
  v_is_supervisor boolean;
BEGIN
  SELECT s.project_id,s.status,coalesce(s.site_location_id,s.branch_location_id)
    INTO v_session_project,v_session_status,v_operation_root
  FROM public.count_sessions s
  WHERE s.id=NEW.session_id;

  IF v_session_project IS NULL THEN
    RAISE EXCEPTION 'COUNT_ASSIGNMENT_SESSION_NOT_FOUND';
  END IF;

  SELECT m.project_id INTO v_member_project
  FROM public.count_members m WHERE m.id=NEW.member_id;

  IF v_member_project IS NULL THEN
    RAISE EXCEPTION 'COUNT_ASSIGNMENT_MEMBER_NOT_FOUND';
  END IF;

  IF v_member_project<>v_session_project
     OR (NEW.project_id IS NOT NULL AND NEW.project_id<>v_session_project) THEN
    RAISE EXCEPTION 'COUNT_ASSIGNMENT_PROJECT_SCOPE_MISMATCH';
  END IF;

  NEW.project_id:=v_session_project;

  IF NEW.status IN ('assigned','active') THEN
    IF v_session_status NOT IN ('planned','active','paused','review') THEN
      RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
    END IF;

    SELECT EXISTS (
      SELECT 1
      FROM public.count_members m
      JOIN public.count_roles r ON r.id=m.role_id AND r.scope='project' AND r.is_active
      JOIN public.count_role_permissions rp ON rp.role_id=r.id
      WHERE m.id=NEW.member_id AND m.project_id=v_session_project
        AND m.status='active'
        AND counting_private.is_countflow_account_active(m.user_id)
        AND NOT counting_private.is_platform_owner_actor(m.user_id)
        AND rp.permission_code='count.entry.create'
    ) INTO v_is_counter;

    SELECT EXISTS (
      SELECT 1
      FROM public.count_members m
      JOIN public.count_roles r ON r.id=m.role_id AND r.scope='project' AND r.is_active
      JOIN public.count_role_permissions rp ON rp.role_id=r.id
      WHERE m.id=NEW.member_id AND m.project_id=v_session_project
        AND m.status='active'
        AND counting_private.is_countflow_account_active(m.user_id)
        AND NOT counting_private.is_platform_owner_actor(m.user_id)
        AND rp.permission_code='app.supervisor.access'
        AND counting_private.has_project_permission(v_session_project,'team.manage')
        AND (
          counting_private.has_project_permission(v_session_project,'operation.read')
          OR counting_private.has_project_permission(v_session_project,'operation.manage')
        )
    ) INTO v_is_supervisor;

    IF NOT v_is_counter AND NOT v_is_supervisor THEN
      RAISE EXCEPTION 'SESSION_MEMBER_NOT_COUNT_CAPABLE_OR_SUPERVISOR';
    END IF;

    IF v_is_supervisor THEN
      IF NEW.location_id IS NOT NULL THEN
        RAISE EXCEPTION 'SUPERVISOR_OPERATION_LINK_MUST_USE_NULL_LOCATION';
      END IF;
    ELSE
      IF NEW.location_id IS NULL AND v_operation_root IS NULL THEN
        RAISE EXCEPTION 'COUNT_ASSIGNMENT_ALL_LOCATIONS_REQUIRES_OPERATION_ROOT';
      END IF;

      IF NEW.location_id IS NOT NULL
         AND NOT counting_private.session_location_in_scope(NEW.session_id,NEW.location_id) THEN
        RAISE EXCEPTION 'COUNT_ASSIGNMENT_LOCATION_OUTSIDE_OPERATION_SCOPE';
      END IF;
    END IF;
  END IF;

  RETURN NEW;
END;
$function$;

-- Owner/Admin creates the same existing operation-link row for either a Counter or a Supervisor.
-- Only Counter memberships are eligible for team snapshots and count-entry creation.
CREATE OR REPLACE FUNCTION public.count_assign_member_to_session(
  p_session_id uuid,
  p_member_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
  v_member_status text;
  v_member_user_id uuid;
  v_existing_id uuid;
  v_existing_status text;
  v_is_counter boolean;
  v_is_supervisor boolean;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT s.project_id,s.status INTO v_project_id,v_session_status
  FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;

  IF v_project_id IS NULL THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;

  IF NOT counting_private.has_project_permission(v_project_id,'team.manage')
     OR NOT counting_private.has_project_permission(v_project_id,'operation.manage') THEN
    RAISE EXCEPTION 'TEAM_AND_OPERATION_MANAGE_PERMISSION_REQUIRED';
  END IF;

  SELECT m.status,m.user_id INTO v_member_status,v_member_user_id
  FROM public.count_members m
  WHERE m.id=p_member_id AND m.project_id=v_project_id FOR UPDATE;

  IF v_member_status IS DISTINCT FROM 'active'
     OR v_member_user_id IS NULL
     OR NOT counting_private.is_countflow_account_active(v_member_user_id)
     OR counting_private.is_platform_owner_actor(v_member_user_id) THEN
    RAISE EXCEPTION 'SESSION_MEMBER_NOT_ACTIVE_OR_NOT_ASSIGNABLE';
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.count_members m
    JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
    JOIN public.count_role_permissions rp ON rp.role_id=r.id
    WHERE m.id=p_member_id AND m.project_id=v_project_id AND m.status='active'
      AND rp.permission_code='count.entry.create'
  ) INTO v_is_counter;

  SELECT EXISTS (
    SELECT 1
    FROM public.count_members m
    JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
    JOIN public.count_role_permissions rp ON rp.role_id=r.id
    WHERE m.id=p_member_id AND m.project_id=v_project_id AND m.status='active'
      AND rp.permission_code='app.supervisor.access'
      AND counting_private.has_project_permission(v_project_id,'team.manage')
      AND (
        counting_private.has_project_permission(v_project_id,'operation.read')
        OR counting_private.has_project_permission(v_project_id,'operation.manage')
      )
  ) INTO v_is_supervisor;

  IF NOT v_is_counter AND NOT v_is_supervisor THEN
    RAISE EXCEPTION 'SESSION_MEMBER_NOT_COUNT_CAPABLE_OR_SUPERVISOR';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.count_session_team_members stm
    JOIN public.count_session_teams st ON st.id=stm.session_team_id
    WHERE st.session_id=p_session_id AND st.project_id=v_project_id
      AND st.status='active'
      AND stm.member_id=p_member_id
      AND stm.status IN ('assigned','active','paused')
  ) THEN
    RAISE EXCEPTION 'SESSION_MEMBER_ALREADY_ASSIGNED_VIA_TEAM';
  END IF;

  SELECT a.id,a.status INTO v_existing_id,v_existing_status
  FROM public.count_assignments a
  WHERE a.session_id=p_session_id AND a.project_id=v_project_id
    AND a.member_id=p_member_id AND a.location_id IS NULL
  FOR UPDATE;

  IF v_existing_id IS NOT NULL THEN
    IF v_existing_status IN ('assigned','active') THEN
      RETURN jsonb_build_object(
        'assignment_id',v_existing_id,'status',v_existing_status,
        'already_assigned',true,'assignment_kind',CASE WHEN v_is_supervisor THEN 'supervisor' ELSE 'counter' END
      );
    END IF;
    IF v_existing_status='done' THEN
      RAISE EXCEPTION 'SESSION_MEMBER_ASSIGNMENT_ALREADY_COMPLETED';
    END IF;
    IF EXISTS (
      SELECT 1 FROM public.count_session_team_members stm
      WHERE stm.assignment_id=v_existing_id AND stm.assignment_origin='team_created'
    ) THEN
      RAISE EXCEPTION 'TEAM_OWNED_ASSIGNMENT_MUST_BE_REASSIGNED_THROUGH_TEAM';
    END IF;

    UPDATE public.count_assignments SET status='assigned' WHERE id=v_existing_id;
    RETURN jsonb_build_object(
      'assignment_id',v_existing_id,'status','assigned','reactivated',true,
      'assignment_kind',CASE WHEN v_is_supervisor THEN 'supervisor' ELSE 'counter' END
    );
  END IF;

  INSERT INTO public.count_assignments(session_id,member_id,location_id,status)
  VALUES(p_session_id,p_member_id,NULL,'assigned')
  RETURNING id INTO v_existing_id;

  RETURN jsonb_build_object(
    'assignment_id',v_existing_id,'status','assigned','already_assigned',false,
    'assignment_kind',CASE WHEN v_is_supervisor THEN 'supervisor' ELSE 'counter' END
  );
END;
$function$;

-- A project-level Supervisor permission is not an operation grant.
-- Admin, Monitor and Counter retain their existing entry paths.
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
            AND counting_private.supervisor_has_session_assignment(s.id)
          )
          OR (
            (
              NOT counting_private.has_project_permission(s.project_id,'app.supervisor.access')
              OR counting_private.has_project_permission(s.project_id,'app.admin.access')
              OR counting_private.has_project_permission(s.project_id,'app.monitoring.access')
            )
            AND (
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
    );
$function$;

CREATE OR REPLACE FUNCTION counting_private.can_read_count_entry(p_entry_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND (
      counting_private.is_platform_owner()
      OR EXISTS (
        SELECT 1
        FROM public.count_entries e
        JOIN public.count_members m
          ON m.id=e.member_id AND m.project_id=e.project_id
        WHERE e.id=p_entry_id
          AND NOT counting_private.is_platform_owner_actor(m.user_id)
          AND (
            (
              counting_private.has_project_permission(e.project_id,'app.supervisor.access')
              AND counting_private.supervisor_has_session_assignment(e.session_id)
            )
            OR (
              (
                NOT counting_private.has_project_permission(e.project_id,'app.supervisor.access')
                OR counting_private.has_project_permission(e.project_id,'app.admin.access')
                OR counting_private.has_project_permission(e.project_id,'app.monitoring.access')
              )
              AND (
                counting_private.is_supervisor(e.project_id)
                OR counting_private.is_auditor(e.project_id)
              )
            )
            OR (
              m.user_id=(SELECT auth.uid())
              AND m.status='active'
              AND counting_private.member_can_read_location_assignment(e.session_id,m.id,e.location_id)
            )
          )
      )
    );
$function$;

CREATE OR REPLACE FUNCTION counting_private.can_read_count_entry(
  p_project_id uuid,p_member_id uuid,p_session_id uuid,p_location_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND (
      counting_private.is_platform_owner()
      OR EXISTS (
        SELECT 1
        FROM public.count_members m
        WHERE m.id=p_member_id
          AND m.project_id=p_project_id
          AND NOT counting_private.is_platform_owner_actor(m.user_id)
          AND (
            (
              counting_private.has_project_permission(p_project_id,'app.supervisor.access')
              AND counting_private.supervisor_has_session_assignment(p_session_id)
            )
            OR (
              (
                NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
                OR counting_private.has_project_permission(p_project_id,'app.admin.access')
                OR counting_private.has_project_permission(p_project_id,'app.monitoring.access')
              )
              AND (
                counting_private.is_supervisor(p_project_id)
                OR counting_private.is_auditor(p_project_id)
              )
            )
            OR (
              m.user_id=(SELECT auth.uid())
              AND m.status='active'
              AND (
                (p_location_id IS NOT NULL
                  AND counting_private.member_can_read_location_assignment(p_session_id,m.id,p_location_id))
                OR (p_location_id IS NULL AND EXISTS (
                  SELECT 1
                  FROM public.count_assignments a
                  JOIN public.count_sessions s
                    ON s.id=a.session_id AND s.project_id=a.project_id
                  WHERE a.project_id=p_project_id
                    AND a.session_id=p_session_id
                    AND a.member_id=m.id
                    AND (
                      (s.status IN ('active','paused','review') AND a.status IN ('assigned','active','done'))
                      OR (s.status='completed' AND a.status='done')
                    )
                ))
              )
            )
          )
      )
    );
$function$;

-- Device presence is Counter/Monitor activity, never an implicit Supervisor assignment.
CREATE OR REPLACE FUNCTION public.count_touch_presence(
  p_session_id uuid,
  p_device_id text,
  p_device_label text DEFAULT NULL,
  p_platform text DEFAULT NULL,
  p_app_version text DEFAULT NULL,
  p_state text DEFAULT 'online',
  p_location_id uuid DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_member public.count_members;
  v_device_status text;
  v_is_counter boolean;
  v_is_monitor boolean;
BEGIN
  IF nullif(btrim(p_device_id),'') IS NULL OR p_state NOT IN ('online','idle','offline') THEN
    RAISE EXCEPTION 'INVALID_PRESENCE_PAYLOAD';
  END IF;

  SELECT * INTO v_session
  FROM public.count_sessions
  WHERE id=p_session_id;
  IF NOT FOUND OR v_session.status NOT IN ('active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ACTIVE';
  END IF;

  SELECT m.* INTO v_member
  FROM public.count_members m
  WHERE m.project_id=v_session.project_id
    AND m.user_id=(SELECT auth.uid())
    AND m.status='active'
    AND (
      (
        counting_private.has_project_permission(m.project_id,'app.counter.access')
        AND counting_private.has_project_permission(m.project_id,'count.entry.create')
      )
      OR counting_private.has_project_permission(m.project_id,'control.read')
    )
  ORDER BY m.created_at,m.id
  LIMIT 1;
  IF NOT FOUND THEN RAISE EXCEPTION 'MEMBER_NOT_ACTIVE_OR_NOT_COUNTER_OR_MONITOR'; END IF;

  v_is_counter :=
    counting_private.has_project_permission(v_session.project_id,'app.counter.access')
    AND counting_private.has_project_permission(v_session.project_id,'count.entry.create');
  v_is_monitor:=counting_private.has_project_permission(v_session.project_id,'control.read');

  IF v_is_counter THEN
    IF NOT counting_private.is_my_countflow_account_active()
       OR counting_private.is_platform_owner_actor(v_member.user_id) THEN
      RAISE EXCEPTION 'COUNTER_ACCOUNT_NOT_ACTIVE';
    END IF;

    IF NOT EXISTS (
      SELECT 1 FROM public.count_assignments a
      WHERE a.session_id=p_session_id
        AND a.member_id=v_member.id
        AND a.status IN ('assigned','active')
    ) THEN
      RAISE EXCEPTION 'ASSIGNMENT_REQUIRED';
    END IF;

    IF p_location_id IS NOT NULL
       AND NOT counting_private.member_has_location_assignment(p_session_id,v_member.id,p_location_id) THEN
      RAISE EXCEPTION 'LOCATION_NOT_ASSIGNED';
    END IF;
  ELSIF NOT v_is_monitor THEN
    RAISE EXCEPTION 'PRESENCE_REQUIRES_COUNTER_OR_MONITOR_ACCESS';
  END IF;

  IF p_location_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.count_locations
    WHERE id=p_location_id AND project_id=v_session.project_id
  ) THEN
    RAISE EXCEPTION 'INVALID_PRESENCE_LOCATION';
  END IF;

  v_device_status:=counting_private.register_count_device(
    v_session.project_id,v_member.id,p_device_id,p_device_label,p_platform,p_app_version
  );
  IF v_device_status='pending' THEN
    RETURN jsonb_build_object('ok',false,'device_status','pending','message','DEVICE_PENDING_APPROVAL');
  END IF;
  IF v_device_status='revoked' THEN
    RETURN jsonb_build_object('ok',false,'device_status','revoked','message','DEVICE_REVOKED_OR_OWNED_BY_ANOTHER_MEMBER');
  END IF;

  INSERT INTO public.count_presence(
    project_id,session_id,member_id,device_id,presence_state,current_location_id,started_at,last_seen_at
  )
  VALUES(v_session.project_id,p_session_id,v_member.id,p_device_id,p_state,p_location_id,now(),now())
  ON CONFLICT(session_id,member_id,device_id)
  DO UPDATE SET
    presence_state=EXCLUDED.presence_state,
    current_location_id=EXCLUDED.current_location_id,
    last_seen_at=now();

  RETURN jsonb_build_object(
    'ok',true,'member_id',v_member.id,'session_id',p_session_id,
    'session_status',v_session.status,'lifecycle_version',v_session.sync_barrier_version,
    'queue_barrier_action',v_session.queue_barrier_action,'last_seen_at',now()
  );
END;
$function$;

-- Keep the candidate list limited to Counters, and do not reveal it until at least one
-- operation is explicitly linked to the requesting Supervisor in this project.
CREATE OR REPLACE FUNCTION public.count_project_count_capable_members(p_project_id uuid)
RETURNS TABLE(id uuid,display_name text,username text)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF NOT counting_private.has_project_permission(p_project_id,'team.read')
     AND NOT counting_private.has_project_permission(p_project_id,'team.manage') THEN
    RAISE EXCEPTION 'TEAM_READ_PERMISSION_REQUIRED';
  END IF;

  IF counting_private.has_project_permission(p_project_id,'app.supervisor.access')
     AND NOT counting_private.is_platform_owner()
     AND NOT EXISTS (
       SELECT 1
       FROM public.count_sessions s
       WHERE s.project_id=p_project_id
         AND counting_private.supervisor_has_session_assignment(s.id)
     ) THEN
    RAISE EXCEPTION 'SUPERVISOR_OPERATION_ASSIGNMENT_REQUIRED';
  END IF;

  RETURN QUERY
  SELECT m.id,m.display_name,m.username
  FROM public.count_members m
  JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project'
  JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
  WHERE m.project_id=p_project_id
    AND m.status='active'
    AND counting_private.is_countflow_account_active(m.user_id)
    AND NOT counting_private.is_platform_owner_actor(m.user_id)
  ORDER BY m.display_name,m.id;
END;
$function$;

-- Session KPI totals must describe the selected operation and Counter crew only.
CREATE OR REPLACE FUNCTION public.count_session_kpis(p_session_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO ''
AS $function$
DECLARE
  v_project uuid;
  v_result jsonb;
BEGIN
  SELECT project_id INTO v_project FROM public.count_sessions WHERE id=p_session_id;

  IF v_project IS NULL OR NOT (
    counting_private.is_platform_owner()
    OR (
      counting_private.has_project_permission(v_project,'app.supervisor.access')
      AND counting_private.supervisor_has_session_assignment(p_session_id)
    )
    OR (
      NOT counting_private.has_project_permission(v_project,'app.supervisor.access')
      AND (
        counting_private.is_supervisor(v_project)
        OR counting_private.is_auditor(v_project)
      )
    )
  ) THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND_OR_FORBIDDEN';
  END IF;

  WITH effective AS MATERIALIZED (
    SELECT * FROM counting_private.session_effective_counts(p_session_id)
  ),
  effective_metrics AS (
    SELECT count(*)::bigint AS counted_positions,
      count(DISTINCT product_id)::bigint AS counted_products,
      count(DISTINCT location_id) FILTER (WHERE location_id IS NOT NULL)::bigint AS counted_locations,
      coalesce(sum(counted_qty),0)::numeric AS quantity_total
    FROM effective
  ),
  unit_totals AS (
    SELECT unit,sum(counted_qty)::numeric AS total_qty
    FROM effective GROUP BY unit
  ),
  unit_metrics AS (
    SELECT coalesce(jsonb_object_agg(unit,total_qty),'{}'::jsonb) AS quantity_by_unit
    FROM unit_totals
  )
  SELECT jsonb_build_object(
    'session_id',p_session_id,
    'total_products',(SELECT count(*) FROM public.count_products WHERE project_id=v_project AND is_active),
    'expected_positions',(SELECT count(*) FROM public.count_expected_balances WHERE session_id=p_session_id),
    'counted_positions',em.counted_positions,
    'counted_products',em.counted_products,
    'counted_locations',em.counted_locations,
    'count_events',(SELECT count(*) FROM public.count_entries WHERE session_id=p_session_id),
    'quantity_total',em.quantity_total,
    'quantity_by_unit',um.quantity_by_unit,
    'events_last_minute',(SELECT count(*) FROM public.count_entries WHERE session_id=p_session_id AND counted_at>=now()-interval '1 minute'),
    'events_today',(SELECT count(*) FROM public.count_entries WHERE session_id=p_session_id AND counted_at>=date_trunc('day',now())),
    'active_members',(
      SELECT count(DISTINCT a.member_id)
      FROM public.count_assignments a
      JOIN public.count_members m ON m.id=a.member_id AND m.project_id=a.project_id
      WHERE a.session_id=p_session_id AND a.project_id=v_project
        AND a.status IN ('assigned','active','done')
        AND EXISTS (
          SELECT 1 FROM public.count_role_permissions rp
          WHERE rp.role_id=m.role_id AND rp.permission_code='count.entry.create'
        )
    ),
    'members_with_activity',(
      SELECT count(DISTINCT e.member_id)
      FROM public.count_entries e
      JOIN public.count_members m ON m.id=e.member_id AND m.project_id=e.project_id
      WHERE e.session_id=p_session_id AND e.project_id=v_project
        AND EXISTS (
          SELECT 1 FROM public.count_role_permissions rp
          WHERE rp.role_id=m.role_id AND rp.permission_code='count.entry.create'
        )
    ),
    'online_members',(
      SELECT count(DISTINCT p.member_id)
      FROM public.count_presence p
      JOIN public.count_assignments a
        ON a.session_id=p.session_id AND a.project_id=p.project_id AND a.member_id=p.member_id
      JOIN public.count_members m ON m.id=p.member_id AND m.project_id=p.project_id
      WHERE p.session_id=p_session_id AND p.project_id=v_project
        AND p.presence_state='online' AND p.last_seen_at>=now()-interval '90 seconds'
        AND a.status IN ('assigned','active','done')
        AND EXISTS (
          SELECT 1 FROM public.count_role_permissions rp
          WHERE rp.role_id=m.role_id AND rp.permission_code='count.entry.create'
        )
    ),
    'last_entry_at',(SELECT max(counted_at) FROM public.count_entries WHERE session_id=p_session_id)
  ) INTO v_result
  FROM effective_metrics em CROSS JOIN unit_metrics um;

  RETURN v_result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.count_operation_member_kpis(p_session_id uuid)
RETURNS TABLE(
  member_id uuid,
  display_name text,
  username text,
  member_role text,
  assignment_status text,
  count_events bigint,
  counted_products bigint,
  counted_locations bigint,
  last_counted_at timestamptz
)
LANGUAGE plpgsql
STABLE
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
BEGIN
  SELECT s.project_id INTO v_project_id
  FROM public.count_sessions s
  WHERE s.id=p_session_id;

  IF v_project_id IS NULL OR NOT (
    counting_private.is_platform_owner()
    OR (
      counting_private.has_project_permission(v_project_id,'app.supervisor.access')
      AND counting_private.supervisor_has_session_assignment(p_session_id)
    )
    OR (
      NOT counting_private.has_project_permission(v_project_id,'app.supervisor.access')
      AND (
        counting_private.is_supervisor(v_project_id)
        OR counting_private.is_auditor(v_project_id)
      )
    )
  ) THEN
    RAISE EXCEPTION USING ERRCODE='42501',MESSAGE='SESSION_NOT_FOUND_OR_FORBIDDEN';
  END IF;

  RETURN QUERY
  WITH assigned AS (
    SELECT a.member_id,
      CASE
        WHEN bool_or(a.status IN ('assigned','active')) THEN 'assigned'
        WHEN bool_or(a.status='paused') THEN 'paused'
        WHEN bool_or(a.status='done') THEN 'done'
        ELSE 'unknown'
      END::text AS assignment_status
    FROM public.count_assignments a
    JOIN public.count_members m ON m.id=a.member_id AND m.project_id=a.project_id
    WHERE a.session_id=p_session_id AND a.project_id=v_project_id
      AND EXISTS (
        SELECT 1 FROM public.count_role_permissions rp
        WHERE rp.role_id=m.role_id AND rp.permission_code='count.entry.create'
      )
    GROUP BY a.member_id
  ),
  activity AS (
    SELECT e.member_id,
      count(*)::bigint AS count_events,
      count(DISTINCT e.product_id)::bigint AS counted_products,
      count(DISTINCT e.location_id) FILTER (WHERE e.location_id IS NOT NULL)::bigint AS counted_locations,
      max(e.counted_at) AS last_counted_at
    FROM public.count_entries e
    JOIN public.count_members m ON m.id=e.member_id AND m.project_id=e.project_id
    WHERE e.session_id=p_session_id AND e.project_id=v_project_id
      AND EXISTS (
        SELECT 1 FROM public.count_role_permissions rp
        WHERE rp.role_id=m.role_id AND rp.permission_code='count.entry.create'
      )
    GROUP BY e.member_id
  ),
  scoped_members AS (
    SELECT a.member_id FROM assigned a
    UNION
    SELECT x.member_id FROM activity x
  )
  SELECT m.id,m.display_name,m.username,m.role,
    coalesce(a.assignment_status,'غير مسند')::text,
    coalesce(x.count_events,0)::bigint,
    coalesce(x.counted_products,0)::bigint,
    coalesce(x.counted_locations,0)::bigint,
    x.last_counted_at
  FROM scoped_members sm
  JOIN public.count_members m ON m.id=sm.member_id AND m.project_id=v_project_id
  LEFT JOIN assigned a ON a.member_id=m.id
  LEFT JOIN activity x ON x.member_id=m.id
  ORDER BY coalesce(x.counted_products,0) DESC,coalesce(x.count_events,0) DESC,m.display_name;
END;
$function$;

-- Scope the heatmap RPC itself; RLS on its constituent session tables remains in force.
DO $scope_heatmap$
DECLARE
  v_definition text;
  v_old text;
  v_new text;
BEGIN
  v_definition:=pg_get_functiondef('public.count_session_heatmap(uuid)'::regprocedure);
  v_old:='IF v_project IS NULL OR NOT counting_private.is_supervisor(v_project) THEN';
  v_new:='IF v_project IS NULL OR NOT ('||
    'counting_private.is_platform_owner() OR '||
    '(counting_private.has_project_permission(v_project,''app.supervisor.access'') AND counting_private.supervisor_has_session_assignment(p_session_id)) OR '||
    '(NOT counting_private.has_project_permission(v_project,''app.supervisor.access'') AND '||
      '(counting_private.is_supervisor(v_project) OR counting_private.is_auditor(v_project)))) THEN';
  IF position(v_old IN v_definition)=0 THEN
    RAISE EXCEPTION 'LVE849_HEATMAP_GUARD_ANCHOR_MISSING';
  END IF;
  EXECUTE replace(v_definition,v_old,v_new);
END;
$scope_heatmap$;

-- Project locations are shared master data, but a Supervisor sees only the location trees
-- belonging to their linked operations (plus ancestor nodes needed to render the hierarchy).
DROP POLICY IF EXISTS count_locations_read ON public.count_locations;
CREATE POLICY count_locations_read ON public.count_locations
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(project_id,'app.supervisor.access')
    AND EXISTS (
      SELECT 1 FROM public.count_sessions s
      WHERE s.project_id=count_locations.project_id
        AND counting_private.supervisor_has_session_assignment(s.id)
        AND (
          counting_private.session_location_in_scope(s.id,count_locations.id)
          OR coalesce(s.site_location_id,s.branch_location_id) IS NULL
        )
    )
  )
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND (
      (
        NOT counting_private.has_project_permission(project_id,'app.counter.access')
        OR counting_private.has_project_permission(project_id,'app.monitoring.access')
        OR counting_private.has_project_permission(project_id,'app.admin.access')
      )
      AND (
        counting_private.has_project_permission(project_id,'location.manage')
        OR counting_private.has_project_permission(project_id,'operation.read')
        OR counting_private.has_project_permission(project_id,'operation.manage')
        OR counting_private.has_project_permission(project_id,'team.read')
        OR counting_private.has_project_permission(project_id,'team.manage')
        OR counting_private.has_project_permission(project_id,'control.read')
      )
    )
  )
  OR counting_private.counter_can_read_location(project_id,id)
);

DROP POLICY IF EXISTS count_assignments_read ON public.count_assignments;
CREATE POLICY count_assignments_read ON public.count_assignments
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    NOT EXISTS (
      SELECT 1 FROM public.count_members own_member
      WHERE own_member.id=count_assignments.member_id
        AND counting_private.is_platform_owner_actor(own_member.user_id)
    )
    AND (
      (
        counting_private.has_project_permission(project_id,'app.supervisor.access')
        AND counting_private.supervisor_has_session_assignment(session_id)
      )
      OR (
        (
          NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
          OR counting_private.has_project_permission(project_id,'app.admin.access')
          OR counting_private.has_project_permission(project_id,'app.monitoring.access')
        )
        AND (
          counting_private.has_project_permission(project_id,'team.read')
          OR counting_private.has_project_permission(project_id,'team.manage')
          OR counting_private.has_project_permission(project_id,'control.read')
          OR EXISTS (
            SELECT 1 FROM public.count_members own_member
            WHERE own_member.id=count_assignments.member_id
              AND own_member.user_id=(SELECT auth.uid())
              AND own_member.status='active'
          )
        )
      )
    )
  )
);

DROP POLICY IF EXISTS count_assignments_insert ON public.count_assignments;
CREATE POLICY count_assignments_insert ON public.count_assignments
FOR INSERT TO authenticated
WITH CHECK (
  counting_private.is_platform_owner()
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND counting_private.is_supervisor(project_id)
  )
  OR (
    counting_private.supervisor_has_session_assignment(session_id)
    AND EXISTS (
      SELECT 1
      FROM public.count_members target_member
      JOIN public.count_role_permissions rp ON rp.role_id=target_member.role_id
      WHERE target_member.id=count_assignments.member_id
        AND target_member.project_id=count_assignments.project_id
        AND target_member.status='active'
        AND rp.permission_code='count.entry.create'
    )
  )
);

DROP POLICY IF EXISTS count_assignments_update ON public.count_assignments;
CREATE POLICY count_assignments_update ON public.count_assignments
FOR UPDATE TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    (
      (
        NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
        OR counting_private.has_project_permission(project_id,'app.admin.access')
        OR counting_private.has_project_permission(project_id,'app.monitoring.access')
      )
      AND counting_private.is_supervisor(project_id)
    )
    OR (
      counting_private.supervisor_has_session_assignment(session_id)
      AND EXISTS (
        SELECT 1
        FROM public.count_members target_member
        JOIN public.count_role_permissions rp ON rp.role_id=target_member.role_id
        WHERE target_member.id=count_assignments.member_id
          AND target_member.project_id=count_assignments.project_id
          AND target_member.status='active'
          AND rp.permission_code='count.entry.create'
      )
    )
  )
)
WITH CHECK (
  counting_private.is_platform_owner()
  OR (
    (
      (
        NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
        OR counting_private.has_project_permission(project_id,'app.admin.access')
        OR counting_private.has_project_permission(project_id,'app.monitoring.access')
      )
      AND counting_private.is_supervisor(project_id)
    )
    OR (
      counting_private.supervisor_has_session_assignment(session_id)
      AND EXISTS (
        SELECT 1
        FROM public.count_members target_member
        JOIN public.count_role_permissions rp ON rp.role_id=target_member.role_id
        WHERE target_member.id=count_assignments.member_id
          AND target_member.project_id=count_assignments.project_id
          AND target_member.status='active'
          AND rp.permission_code='count.entry.create'
      )
    )
  )
);

DROP POLICY IF EXISTS count_assignments_delete ON public.count_assignments;
CREATE POLICY count_assignments_delete ON public.count_assignments
FOR DELETE TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND counting_private.is_supervisor(project_id)
  )
);

DROP POLICY IF EXISTS "Supervisor sees own project entries" ON public.count_entries;
CREATE POLICY "Supervisor sees linked operation entries"
ON public.count_entries
FOR SELECT TO authenticated
USING (
  counting_private.has_project_permission(project_id,'app.supervisor.access')
  AND counting_private.supervisor_has_session_assignment(session_id)
  AND counting_private.can_read_count_entry(project_id,member_id,session_id,location_id)
);

DROP POLICY IF EXISTS count_expected_read ON public.count_expected_balances;
CREATE POLICY count_expected_read ON public.count_expected_balances
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(project_id,'app.supervisor.access')
    AND counting_private.supervisor_has_session_assignment(session_id)
  )
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND counting_private.is_supervisor(project_id)
  )
);

DROP POLICY IF EXISTS count_alerts_read ON public.count_alerts;
CREATE POLICY count_alerts_read ON public.count_alerts
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    NOT counting_private.is_platform_owner_actor(acknowledged_by)
    AND NOT counting_private.is_platform_owner_actor(resolved_by)
    AND (
      (
        counting_private.has_project_permission(project_id,'app.supervisor.access')
        AND counting_private.supervisor_has_session_assignment(session_id)
      )
      OR (
        (
          NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
          OR counting_private.has_project_permission(project_id,'app.admin.access')
          OR counting_private.has_project_permission(project_id,'app.monitoring.access')
        )
        AND (
          counting_private.has_project_permission(project_id,'alerts.manage')
          OR counting_private.has_project_permission(project_id,'control.read')
        )
      )
    )
  )
);

DROP POLICY IF EXISTS count_presence_read ON public.count_presence;
CREATE POLICY count_presence_read ON public.count_presence
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(project_id,'app.supervisor.access')
    AND counting_private.supervisor_has_session_assignment(session_id)
    AND EXISTS (
      SELECT 1
      FROM public.count_assignments a
      JOIN public.count_members m ON m.id=a.member_id AND m.project_id=a.project_id
      JOIN public.count_role_permissions rp ON rp.role_id=m.role_id
      WHERE a.session_id=count_presence.session_id
        AND a.project_id=count_presence.project_id
        AND a.member_id=count_presence.member_id
        AND a.status IN ('assigned','active','done')
        AND rp.permission_code='count.entry.create'
    )
  )
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND EXISTS (
      SELECT 1 FROM public.count_members m
      WHERE m.id=count_presence.member_id
        AND m.project_id=count_presence.project_id
        AND NOT counting_private.is_platform_owner_actor(m.user_id)
        AND (
          counting_private.has_project_permission(count_presence.project_id,'control.read')
          OR counting_private.has_project_permission(count_presence.project_id,'team.read')
          OR counting_private.has_project_permission(count_presence.project_id,'team.manage')
          OR counting_private.has_project_permission(count_presence.project_id,'device.manage')
          OR (
            m.user_id=(SELECT auth.uid())
            AND (
              (
                counting_private.has_project_permission(count_presence.project_id,'app.counter.access')
                AND counting_private.has_project_permission(count_presence.project_id,'count.entry.create')
              )
              OR counting_private.has_project_permission(count_presence.project_id,'control.read')
            )
          )
        )
    )
  )
);

DROP POLICY IF EXISTS count_presence_write_self_insert ON public.count_presence;
CREATE POLICY count_presence_write_self_insert ON public.count_presence
FOR INSERT TO authenticated
WITH CHECK (
  counting_private.is_member(project_id)
  AND EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=count_presence.member_id
      AND m.project_id=count_presence.project_id
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND (
        (
          counting_private.has_project_permission(m.project_id,'app.counter.access')
          AND counting_private.has_project_permission(m.project_id,'count.entry.create')
        )
        OR counting_private.has_project_permission(m.project_id,'control.read')
      )
  )
);

DROP POLICY IF EXISTS count_presence_write_self_update ON public.count_presence;
CREATE POLICY count_presence_write_self_update ON public.count_presence
FOR UPDATE TO authenticated
USING (
  counting_private.is_member(project_id)
  AND EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=count_presence.member_id
      AND m.project_id=count_presence.project_id
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND (
        (
          counting_private.has_project_permission(m.project_id,'app.counter.access')
          AND counting_private.has_project_permission(m.project_id,'count.entry.create')
        )
        OR counting_private.has_project_permission(m.project_id,'control.read')
      )
  )
)
WITH CHECK (
  counting_private.is_member(project_id)
  AND EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=count_presence.member_id
      AND m.project_id=count_presence.project_id
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND (
        (
          counting_private.has_project_permission(m.project_id,'app.counter.access')
          AND counting_private.has_project_permission(m.project_id,'count.entry.create')
        )
        OR counting_private.has_project_permission(m.project_id,'control.read')
      )
  )
);

DROP POLICY IF EXISTS count_devices_read ON public.count_devices;
CREATE POLICY count_devices_read ON public.count_devices
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(project_id,'app.supervisor.access')
    AND EXISTS (
      SELECT 1
      FROM public.count_assignments a
      JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
      JOIN public.count_members m ON m.id=a.member_id AND m.project_id=a.project_id
      JOIN public.count_role_permissions rp ON rp.role_id=m.role_id
      WHERE a.project_id=count_devices.project_id
        AND a.member_id=count_devices.member_id
        AND a.status IN ('assigned','active','done')
        AND rp.permission_code='count.entry.create'
        AND counting_private.supervisor_has_session_assignment(s.id)
    )
  )
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND EXISTS (
      SELECT 1 FROM public.count_members m
      WHERE m.id=count_devices.member_id
        AND m.project_id=count_devices.project_id
        AND NOT counting_private.is_platform_owner_actor(m.user_id)
        AND (
          counting_private.has_project_permission(count_devices.project_id,'control.read')
          OR counting_private.has_project_permission(count_devices.project_id,'team.read')
          OR counting_private.has_project_permission(count_devices.project_id,'team.manage')
          OR counting_private.has_project_permission(count_devices.project_id,'device.manage')
          OR m.user_id=(SELECT auth.uid())
        )
    )
  )
);

DROP POLICY IF EXISTS count_devices_insert ON public.count_devices;
CREATE POLICY count_devices_insert ON public.count_devices
FOR INSERT TO authenticated
WITH CHECK (
  counting_private.is_platform_owner()
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND counting_private.is_supervisor(project_id)
  )
);

DROP POLICY IF EXISTS count_session_team_members_read ON public.count_session_team_members;
CREATE POLICY count_session_team_members_read ON public.count_session_team_members
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(project_id,'app.supervisor.access')
    AND EXISTS (
      SELECT 1 FROM public.count_session_teams st
      WHERE st.id=count_session_team_members.session_team_id
        AND st.project_id=count_session_team_members.project_id
        AND counting_private.supervisor_has_session_assignment(st.session_id)
    )
  )
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND (
      counting_private.has_project_permission(project_id,'team.read')
      OR counting_private.has_project_permission(project_id,'team.manage')
      OR counting_private.has_project_permission(project_id,'control.read')
    )
  )
);

DROP POLICY IF EXISTS count_session_teams_read ON public.count_session_teams;
CREATE POLICY count_session_teams_read ON public.count_session_teams
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(project_id,'app.supervisor.access')
    AND counting_private.supervisor_has_session_assignment(session_id)
  )
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND (
      counting_private.has_project_permission(project_id,'team.read')
      OR counting_private.has_project_permission(project_id,'team.manage')
      OR counting_private.has_project_permission(project_id,'control.read')
    )
  )
);

DROP POLICY IF EXISTS count_members_read ON public.count_members;
CREATE POLICY count_members_read ON public.count_members
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.is_my_countflow_account_active()
    AND NOT counting_private.is_platform_owner_actor(user_id)
    AND (
      user_id=(SELECT auth.uid())
      OR (
        counting_private.has_project_permission(project_id,'app.supervisor.access')
        AND EXISTS (
          SELECT 1
          FROM public.count_assignments a
          JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
          JOIN public.count_role_permissions rp ON rp.role_id=count_members.role_id
          WHERE a.project_id=count_members.project_id
            AND a.member_id=count_members.id
            AND a.status IN ('assigned','active','done')
            AND rp.permission_code='count.entry.create'
            AND counting_private.supervisor_has_session_assignment(s.id)
        )
      )
      OR (
        (
          NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
          OR counting_private.has_project_permission(project_id,'app.admin.access')
          OR counting_private.has_project_permission(project_id,'app.monitoring.access')
        )
        AND (
          counting_private.has_project_permission(project_id,'team.read')
          OR counting_private.has_project_permission(project_id,'team.manage')
          OR counting_private.has_project_permission(project_id,'control.read')
        )
      )
    )
  )
);

DROP POLICY IF EXISTS count_members_update ON public.count_members;
CREATE POLICY count_members_update ON public.count_members
FOR UPDATE TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND counting_private.has_project_permission(project_id,'team.manage')
    AND NOT counting_private.is_platform_owner_actor(user_id)
  )
)
WITH CHECK (
  counting_private.is_platform_owner()
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND counting_private.has_project_permission(project_id,'team.manage')
    AND NOT counting_private.is_platform_owner_actor(user_id)
  )
);

DROP POLICY IF EXISTS count_shelf_images_read ON public.count_shelf_images;
CREATE POLICY count_shelf_images_read ON public.count_shelf_images
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(project_id,'app.supervisor.access')
    AND counting_private.supervisor_has_session_assignment(session_id)
  )
  OR counting_private.is_auditor(project_id)
  OR EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=count_shelf_images.member_id
      AND m.project_id=count_shelf_images.project_id
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND counting_private.is_my_countflow_account_active()
      AND counting_private.member_can_read_location_assignment(
        count_shelf_images.session_id,m.id,count_shelf_images.location_id
      )
  )
);

DROP POLICY IF EXISTS count_entry_images_read ON public.count_entry_images;
CREATE POLICY count_entry_images_read ON public.count_entry_images
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR EXISTS (
    SELECT 1
    FROM public.count_entries e
    JOIN public.count_members m ON m.id=e.member_id AND m.project_id=e.project_id
    WHERE e.id=count_entry_images.entry_id
      AND e.project_id=count_entry_images.project_id
      AND NOT counting_private.is_platform_owner_actor(m.user_id)
      AND (
        (
          m.user_id=(SELECT auth.uid())
          AND m.status='active'
          AND counting_private.member_can_read_location_assignment(e.session_id,m.id,e.location_id)
        )
        OR (
          counting_private.has_project_permission(e.project_id,'app.supervisor.access')
          AND counting_private.supervisor_has_session_assignment(e.session_id)
        )
        OR counting_private.is_auditor(e.project_id)
        OR (
          (
            NOT counting_private.has_project_permission(e.project_id,'app.supervisor.access')
            OR counting_private.has_project_permission(e.project_id,'app.admin.access')
          )
          AND counting_private.is_supervisor(e.project_id)
        )
      )
  )
);

DROP POLICY IF EXISTS count_pending_intakes_read ON public.count_pending_intakes;
CREATE POLICY count_pending_intakes_read ON public.count_pending_intakes
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(project_id,'app.supervisor.access')
    AND counting_private.supervisor_has_session_assignment(session_id)
  )
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND (
      counting_private.has_project_permission(project_id,'control.read')
      OR counting_private.has_project_permission(project_id,'count.pending.resolve')
      OR counting_private.has_project_permission(project_id,'operation.manage')
      OR counting_private.has_project_permission(project_id,'team.manage')
    )
  )
  OR EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=count_pending_intakes.member_id
      AND m.project_id=count_pending_intakes.project_id
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND counting_private.has_project_permission(project_id,'app.counter.access')
  )
);

DROP POLICY IF EXISTS count_pending_intake_resolutions_read ON public.count_pending_intake_resolutions;
CREATE POLICY count_pending_intake_resolutions_read ON public.count_pending_intake_resolutions
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.has_project_permission(project_id,'app.supervisor.access')
    AND counting_private.supervisor_has_session_assignment(session_id)
  )
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND (
      counting_private.has_project_permission(project_id,'control.read')
      OR counting_private.has_project_permission(project_id,'count.pending.resolve')
      OR counting_private.has_project_permission(project_id,'operation.manage')
      OR counting_private.has_project_permission(project_id,'team.manage')
    )
  )
  OR EXISTS (
    SELECT 1
    FROM public.count_pending_intakes i
    JOIN public.count_members m ON m.id=i.member_id AND m.project_id=i.project_id
    WHERE i.id=count_pending_intake_resolutions.intake_id
      AND i.project_id=count_pending_intake_resolutions.project_id
      AND i.session_id=count_pending_intake_resolutions.session_id
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND counting_private.has_project_permission(project_id,'app.counter.access')
  )
);

DROP POLICY IF EXISTS count_devices_update ON public.count_devices;
CREATE POLICY count_devices_update ON public.count_devices
FOR UPDATE TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
    AND counting_private.has_project_permission(project_id,'device.manage')
  )
)
WITH CHECK (
  counting_private.is_platform_owner()
  OR (
    NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
    AND counting_private.has_project_permission(project_id,'device.manage')
  )
);

DROP POLICY IF EXISTS count_team_members_read ON public.count_team_members;
CREATE POLICY count_team_members_read ON public.count_team_members
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND (
      counting_private.has_project_permission(project_id,'team.read')
      OR counting_private.has_project_permission(project_id,'team.manage')
      OR counting_private.has_project_permission(project_id,'control.read')
    )
  )
);

DROP POLICY IF EXISTS count_teams_read ON public.count_teams;
CREATE POLICY count_teams_read ON public.count_teams
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND (
      counting_private.has_project_permission(project_id,'team.read')
      OR counting_private.has_project_permission(project_id,'team.manage')
      OR counting_private.has_project_permission(project_id,'control.read')
    )
  )
);

-- Remove project-wide Supervisor reads of global controls, imports, reconciliation and exports.
DROP POLICY IF EXISTS count_anomaly_rules_read ON public.count_anomaly_rules;
CREATE POLICY count_anomaly_rules_read ON public.count_anomaly_rules
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND counting_private.is_supervisor(project_id)
  )
);

DROP POLICY IF EXISTS count_audit_read ON public.count_audit_log;
CREATE POLICY count_audit_read ON public.count_audit_log
FOR SELECT TO authenticated
USING (
  NOT counting_private.is_platform_owner_actor(actor_id)
  AND (
    counting_private.is_platform_owner()
    OR (
      (
        NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
        OR counting_private.has_project_permission(project_id,'app.admin.access')
        OR counting_private.has_project_permission(project_id,'app.monitoring.access')
      )
      AND counting_private.is_supervisor(project_id)
    )
  )
);

DROP POLICY IF EXISTS count_audit_insert ON public.count_audit_log;
CREATE POLICY count_audit_insert ON public.count_audit_log
FOR INSERT TO authenticated
WITH CHECK (
  counting_private.is_platform_owner()
  OR (
    NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
    AND counting_private.is_supervisor(project_id)
    AND actor_id=(SELECT auth.uid())
  )
);

DROP POLICY IF EXISTS count_import_read ON public.count_import_batches;
CREATE POLICY count_import_read ON public.count_import_batches
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
    )
    AND counting_private.is_supervisor(project_id)
  )
);

DROP POLICY IF EXISTS count_import_rows_read ON public.count_import_rows;
CREATE POLICY count_import_rows_read ON public.count_import_rows
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
    )
    AND counting_private.is_supervisor(project_id)
  )
);

DROP POLICY IF EXISTS count_import_mappings_read ON public.count_import_mappings;
CREATE POLICY count_import_mappings_read ON public.count_import_mappings
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
    )
    AND counting_private.is_supervisor(project_id)
  )
);

DROP POLICY IF EXISTS count_exports_read ON public.count_exports;
CREATE POLICY count_exports_read ON public.count_exports
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
    )
    AND counting_private.is_supervisor(project_id)
    AND NOT counting_private.is_platform_owner_actor(requested_by)
  )
);

DROP POLICY IF EXISTS count_session_product_costs_read ON public.count_session_product_costs;
CREATE POLICY count_session_product_costs_read ON public.count_session_product_costs
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
    )
    AND counting_private.is_supervisor(project_id)
  )
);

DROP POLICY IF EXISTS count_recon_runs_read ON public.count_reconciliation_runs;
CREATE POLICY count_recon_runs_read ON public.count_reconciliation_runs
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND (
      counting_private.has_project_permission(project_id,'operation.manage')
      OR counting_private.has_project_permission(project_id,'reconciliation.read')
      OR counting_private.has_project_permission(project_id,'reconciliation.approve')
      OR counting_private.has_project_permission(project_id,'control.read')
    )
  )
);

DROP POLICY IF EXISTS count_recon_lines_read ON public.count_reconciliation_lines;
CREATE POLICY count_recon_lines_read ON public.count_reconciliation_lines
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    (
      NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
      OR counting_private.has_project_permission(project_id,'app.admin.access')
      OR counting_private.has_project_permission(project_id,'app.monitoring.access')
    )
    AND (
      counting_private.has_project_permission(project_id,'operation.manage')
      OR counting_private.has_project_permission(project_id,'reconciliation.read')
      OR counting_private.has_project_permission(project_id,'reconciliation.approve')
      OR counting_private.has_project_permission(project_id,'control.read')
    )
  )
);

DROP POLICY IF EXISTS count_recount_tasks_read ON public.count_recount_tasks;
CREATE POLICY count_recount_tasks_read ON public.count_recount_tasks
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
    AND NOT EXISTS (
      SELECT 1 FROM public.count_members m
      WHERE m.id=count_recount_tasks.assigned_member_id
        AND m.project_id=count_recount_tasks.project_id
        AND counting_private.is_platform_owner_actor(m.user_id)
    )
    AND (
      counting_private.has_project_permission(project_id,'reconciliation.read')
      OR counting_private.has_project_permission(project_id,'reconciliation.approve')
      OR counting_private.has_project_permission(project_id,'team.manage')
      OR counting_private.has_project_permission(project_id,'control.read')
      OR counting_private.can_access_recount_task(project_id,assigned_member_id)
    )
  )
);

-- The direct Supervisor roster is the selected operation's assigned Counter crew, not a project directory.
CREATE OR REPLACE FUNCTION public.count_can_manage_project_members(p_project_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO ''
AS $function$
  SELECT counting_private.is_platform_owner()
    OR (
      NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
      AND counting_private.has_project_permission(p_project_id,'team.manage')
    );
$function$;

CREATE OR REPLACE FUNCTION public.count_can_read_operation_overview(p_project_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO ''
AS $function$
  SELECT counting_private.is_platform_owner()
    OR (
      NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
      AND counting_private.is_member(p_project_id)
      AND (
        counting_private.has_project_permission(p_project_id,'operation.read')
        OR counting_private.has_project_permission(p_project_id,'control.read')
        OR counting_private.has_project_permission(p_project_id,'team.manage')
      )
    );
$function$;

CREATE OR REPLACE FUNCTION counting_private.can_access_recount_task(p_project uuid,p_member uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.project_id=p_project
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND NOT counting_private.has_project_permission(p_project,'app.supervisor.access')
      AND (
        m.id=p_member
        OR counting_private.has_project_permission(p_project,'team.read')
        OR counting_private.has_project_permission(p_project,'team.manage')
        OR counting_private.has_project_permission(p_project,'control.read')
      )
  );
$function$;

-- Session assignment does not grant reusable-team, member-directory, import or approval authority.
DO $lve849_rpc_guards$
DECLARE
  v_definition text;
  v_old text;
  v_new text;
  v_signature text;
  v_signatures text[]:=ARRAY[
    'public.count_team_create(uuid,text,text)',
    'public.count_team_add_members(uuid,uuid[])',
    'public.count_team_remove_member(uuid,uuid)',
    'public.count_team_set_member_role(uuid,uuid,text)',
    'public.count_team_set_status(uuid,text)'
  ];
BEGIN
  -- Supervisor cannot register/revoke devices through the project-wide helper.
  v_definition:=pg_get_functiondef('counting_private.set_device_status(uuid,text)'::regprocedure);
  v_old:='IF NOT FOUND OR NOT counting_private.is_supervisor(v_device.project_id) THEN';
  v_new:='IF NOT FOUND OR (counting_private.has_project_permission(v_device.project_id,''app.supervisor.access'') AND NOT counting_private.is_platform_owner()) OR NOT counting_private.is_supervisor(v_device.project_id) THEN';
  IF position(v_old IN v_definition)=0 THEN RAISE EXCEPTION 'LVE849_DEVICE_STATUS_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  -- Supervisor cannot resolve legacy unknown intakes from a read-only monitoring screen.
  v_definition:=pg_get_functiondef('public.count_resolve_pending_intake(uuid,uuid,uuid,jsonb,jsonb,text,text)'::regprocedure);
  v_old:='  IF NOT ('||chr(10)||
    '    counting_private.is_platform_owner()'||chr(10)||
    '    OR counting_private.has_project_permission(v_intake.project_id,''count.pending.resolve'')'||chr(10)||
    '    OR counting_private.has_project_permission(v_intake.project_id,''operation.manage'')'||chr(10)||
    '    OR counting_private.has_project_permission(v_intake.project_id,''team.manage'')'||chr(10)||
    '  ) THEN RAISE EXCEPTION ''PENDING_INTAKE_RESOLVE_PERMISSION_REQUIRED''; END IF;';
  v_new:='  IF counting_private.has_project_permission(v_intake.project_id,''app.supervisor.access'') AND NOT counting_private.is_platform_owner() THEN'||chr(10)||
    '    RAISE EXCEPTION ''SUPERVISOR_INTAKE_RESOLUTION_NOT_ALLOWED'';'||chr(10)||
    '  END IF;'||chr(10)||v_old;
  IF position(v_old IN v_definition)=0 THEN RAISE EXCEPTION 'LVE849_PENDING_RESOLVE_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  -- Supervisor cannot allocate/review recount tasks.
  v_definition:=pg_get_functiondef('public.count_assign_recount_task(uuid,uuid)'::regprocedure);
  v_old:='  IF NOT FOUND OR NOT counting_private.has_project_permission(v_task.project_id,''team.manage'') THEN';
  v_new:='  IF NOT FOUND OR (counting_private.has_project_permission(v_task.project_id,''app.supervisor.access'') AND NOT counting_private.is_platform_owner()) OR NOT counting_private.has_project_permission(v_task.project_id,''team.manage'') THEN';
  IF position(v_old IN v_definition)=0 THEN RAISE EXCEPTION 'LVE849_RECOUNT_ASSIGN_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  FOREACH v_signature IN ARRAY v_signatures LOOP
    v_definition:=pg_get_functiondef(v_signature::regprocedure);
    IF v_signature='public.count_team_create(uuid,text,text)' THEN
      v_old:='  IF NOT counting_private.has_project_permission(p_project_id, ''team.manage'') THEN';
      v_new:='  IF counting_private.has_project_permission(p_project_id,''app.supervisor.access'') AND NOT counting_private.is_platform_owner() THEN'||chr(10)||
        '    RAISE EXCEPTION ''SUPERVISOR_CANNOT_MANAGE_REUSABLE_TEAMS'';'||chr(10)||
        '  END IF;'||chr(10)||v_old;
    ELSE
      v_old:='  IF NOT counting_private.has_project_permission(v_project_id, ''team.manage'') THEN';
      v_new:='  IF counting_private.has_project_permission(v_project_id,''app.supervisor.access'') AND NOT counting_private.is_platform_owner() THEN'||chr(10)||
        '    RAISE EXCEPTION ''SUPERVISOR_CANNOT_MANAGE_REUSABLE_TEAMS'';'||chr(10)||
        '  END IF;'||chr(10)||v_old;
    END IF;
    IF position(v_old IN v_definition)=0 THEN
      RAISE EXCEPTION 'LVE849_TEAM_TEMPLATE_GUARD_ANCHOR_MISSING: %',v_signature;
    END IF;
    EXECUTE replace(v_definition,v_old,v_new);
  END LOOP;

  -- Generic project member directory is an Admin function, not a Supervisor lookup.
  v_definition:=pg_get_functiondef('public.count_project_member_directory(uuid[])'::regprocedure);
  v_old:='  IF p_project_ids IS NULL OR cardinality(p_project_ids)=0 THEN';
  v_new:='  IF NOT counting_private.is_platform_owner() AND EXISTS ('||
    'SELECT 1 FROM unnest(coalesce(p_project_ids,ARRAY[]::uuid[])) AS requested(project_id) '||
    'WHERE counting_private.has_project_permission(requested.project_id,''app.supervisor.access'') '||
    'AND NOT counting_private.has_project_permission(requested.project_id,''app.admin.access'')) THEN '||
    'RAISE EXCEPTION ''SUPERVISOR_PROJECT_DIRECTORY_NOT_ALLOWED''; END IF;'||chr(10)||v_old;
  IF position(v_old IN v_definition)=0 THEN RAISE EXCEPTION 'LVE849_MEMBER_DIRECTORY_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  v_definition:=pg_get_functiondef('public.count_project_member_directory_v2(uuid[])'::regprocedure);
  v_old:='  IF p_project_ids IS NULL OR cardinality(p_project_ids)=0 THEN RETURN; END IF;';
  v_new:='  IF NOT counting_private.is_platform_owner() AND EXISTS ('||
    'SELECT 1 FROM unnest(coalesce(p_project_ids,ARRAY[]::uuid[])) AS requested(project_id) '||
    'WHERE counting_private.has_project_permission(requested.project_id,''app.supervisor.access'') '||
    'AND NOT counting_private.has_project_permission(requested.project_id,''app.admin.access'')) THEN '||
    'RAISE EXCEPTION ''SUPERVISOR_PROJECT_DIRECTORY_NOT_ALLOWED''; END IF;'||chr(10)||v_old;
  IF position(v_old IN v_definition)=0 THEN RAISE EXCEPTION 'LVE849_MEMBER_DIRECTORY_V2_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  v_definition:=pg_get_functiondef('public.count_project_assignable_roles(uuid)'::regprocedure);
  v_old:='  IF NOT counting_private.is_platform_owner()';
  v_new:='  IF counting_private.has_project_permission(p_project_id,''app.supervisor.access'') AND NOT counting_private.is_platform_owner() THEN'||chr(10)||
    '    RAISE EXCEPTION ''SUPERVISOR_ROLE_MANAGEMENT_NOT_ALLOWED'';'||chr(10)||
    '  END IF;'||chr(10)||v_old;
  IF position(v_old IN v_definition)=0 THEN RAISE EXCEPTION 'LVE849_ASSIGNABLE_ROLES_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  v_definition:=pg_get_functiondef('public.count_can_assign_project_role(uuid,uuid)'::regprocedure);
  v_old:='  IF counting_private.is_platform_owner() THEN RETURN true; END IF;';
  v_new:='  IF counting_private.has_project_permission(p_project_id,''app.supervisor.access'') AND NOT counting_private.is_platform_owner() THEN RETURN false; END IF;'||chr(10)||v_old;
  IF position(v_old IN v_definition)=0 THEN RAISE EXCEPTION 'LVE849_CAN_ASSIGN_ROLE_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);

  -- Prevent project-level team assignment implementations being used by a Supervisor.
  v_definition:=pg_get_functiondef('counting_private.count_team_assign_to_session_impl(uuid,uuid,boolean)'::regprocedure);
  v_old:='  IF NOT counting_private.has_project_permission(v_project_id, ''team.manage'') THEN';
  v_new:='  IF counting_private.has_project_permission(v_project_id,''app.supervisor.access'') AND NOT counting_private.is_platform_owner() THEN'||chr(10)||
    '    RAISE EXCEPTION ''SUPERVISOR_CANNOT_ASSIGN_REUSABLE_TEAMS'';'||chr(10)||
    '  END IF;'||chr(10)||v_old;
  IF position(v_old IN v_definition)=0 THEN RAISE EXCEPTION 'LVE849_TEAM_ASSIGN_IMPL_GUARD_ANCHOR_MISSING'; END IF;
  EXECUTE replace(v_definition,v_old,v_new);
END;
$lve849_rpc_guards$;

-- Realtime authorization mirrors the operation binding. A Supervisor may subscribe only
-- to their own membership topic and the session topics explicitly linked to that membership.
CREATE OR REPLACE FUNCTION counting_private.can_access_countflow_topic(p_topic text)
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RETURN false; END IF;

  IF p_topic ~ '^countflow:project:[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$' THEN
    v_id:=split_part(p_topic,':',3)::uuid;
    RETURN counting_private.is_platform_owner()
      OR (
        (
          NOT counting_private.has_project_permission(v_id,'app.supervisor.access')
          OR counting_private.has_project_permission(v_id,'app.admin.access')
          OR counting_private.has_project_permission(v_id,'app.monitoring.access')
        )
        AND (
          counting_private.is_supervisor(v_id)
          OR counting_private.is_auditor(v_id)
        )
      );
  ELSIF p_topic ~ '^countflow:session:[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$' THEN
    v_id:=split_part(p_topic,':',3)::uuid;
    RETURN EXISTS (
      SELECT 1 FROM public.count_sessions s
      WHERE s.id=v_id
        AND (
          counting_private.is_platform_owner()
          OR (
            counting_private.has_project_permission(s.project_id,'app.supervisor.access')
            AND counting_private.supervisor_has_session_assignment(s.id)
          )
          OR (
            (
              NOT counting_private.has_project_permission(s.project_id,'app.supervisor.access')
              OR counting_private.has_project_permission(s.project_id,'app.admin.access')
              OR counting_private.has_project_permission(s.project_id,'app.monitoring.access')
            )
            AND (
              counting_private.is_supervisor(s.project_id)
              OR counting_private.is_auditor(s.project_id)
            )
          )
        )
    );
  ELSIF p_topic ~ '^countflow:member:[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$' THEN
    v_id:=split_part(p_topic,':',3)::uuid;
    RETURN EXISTS (
      SELECT 1
      FROM public.count_members m
      WHERE m.id=v_id
        AND (
          counting_private.is_platform_owner()
          OR (
            NOT counting_private.is_platform_owner_actor(m.user_id)
            AND (
              (m.user_id=(SELECT auth.uid()) AND m.status IN ('active','paused'))
              OR (
                counting_private.has_project_permission(m.project_id,'app.supervisor.access')
                AND EXISTS (
                  SELECT 1
                  FROM public.count_assignments a
                  JOIN public.count_sessions s
                    ON s.id=a.session_id AND s.project_id=a.project_id
                  WHERE a.project_id=m.project_id
                    AND a.member_id=m.id
                    AND a.status IN ('assigned','active','done')
                    AND counting_private.supervisor_has_session_assignment(s.id)
                )
              )
              OR (
                (
                  NOT counting_private.has_project_permission(m.project_id,'app.supervisor.access')
                  OR counting_private.has_project_permission(m.project_id,'app.admin.access')
                  OR counting_private.has_project_permission(m.project_id,'app.monitoring.access')
                )
                AND (
                  counting_private.is_supervisor(m.project_id)
                  OR counting_private.is_auditor(m.project_id)
                )
              )
            )
          )
        )
    );
  END IF;
  RETURN false;
END;
$function$;

-- A Supervisor's own member-topic receives session rows only for sessions carrying that
-- Supervisor's active operation assignment. Other member topics retain existing behavior.
DO $lve849_broadcast_scope$
DECLARE
  v_definition text;
  v_old text;
  v_new text;
  v_pos integer;
BEGIN
  v_definition:=pg_get_functiondef('public.countflow_broadcast_changes()'::regprocedure);
  v_old:='FOR m IN SELECT id FROM public.count_members WHERE project_id=v_project_id AND status IN (''active'',''paused'') LOOP';
  v_new:='FOR m IN SELECT id FROM public.count_members member_row '||
    'WHERE member_row.project_id=v_project_id AND member_row.status IN (''active'',''paused'') '||
    'AND ( '||
      'NOT counting_private.has_project_permission(member_row.project_id,''app.supervisor.access'') '||
      'OR counting_private.has_project_permission(member_row.project_id,''app.admin.access'') '||
      'OR counting_private.has_project_permission(member_row.project_id,''app.monitoring.access'') '||
      'OR EXISTS (SELECT 1 FROM public.count_assignments assigned '||
        'WHERE assigned.project_id=v_project_id AND assigned.session_id=v_session_id '||
        'AND assigned.member_id=member_row.id AND assigned.location_id IS NULL '||
        'AND assigned.status IN (''assigned'',''active'',''done'')) '||
    ') LOOP';
  v_pos:=position(v_old IN v_definition);
  IF v_pos=0 THEN RAISE EXCEPTION 'LVE849_SESSION_BROADCAST_MEMBER_LOOP_ANCHOR_MISSING'; END IF;
  v_definition:=left(v_definition,v_pos-1)||v_new||substr(v_definition,v_pos+length(v_old));
  EXECUTE v_definition;
END;
$lve849_broadcast_scope$;

-- Session-related data remains visible to Admin/Monitor as before, while Supervisors are
-- constrained to the one operation represented by their own count_assignments row.
DROP POLICY IF EXISTS count_members_read ON public.count_members;
CREATE POLICY count_members_read ON public.count_members
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    counting_private.is_my_countflow_account_active()
    AND NOT counting_private.is_platform_owner_actor(user_id)
    AND (
      user_id=(SELECT auth.uid())
      OR (
        counting_private.has_project_permission(project_id,'app.supervisor.access')
        AND EXISTS (
          SELECT 1
          FROM public.count_assignments a
          JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
          JOIN public.count_role_permissions rp ON rp.role_id=count_members.role_id
          WHERE a.project_id=count_members.project_id
            AND a.member_id=count_members.id
            AND a.status IN ('assigned','active','done')
            AND rp.permission_code='count.entry.create'
            AND counting_private.supervisor_has_session_assignment(s.id)
        )
      )
      OR (
        (
          NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
          OR counting_private.has_project_permission(project_id,'app.admin.access')
          OR counting_private.has_project_permission(project_id,'app.monitoring.access')
        )
        AND (
          counting_private.has_project_permission(project_id,'team.read')
          OR counting_private.has_project_permission(project_id,'team.manage')
          OR counting_private.has_project_permission(project_id,'control.read')
        )
      )
    )
  )
);

DROP POLICY IF EXISTS count_sessions_read ON public.count_sessions;
CREATE POLICY count_sessions_read ON public.count_sessions
FOR SELECT TO authenticated
USING (counting_private.can_read_count_session(id));

-- Restrict Supabase Storage directly as well; signed URLs must not bypass the session scope.
DROP POLICY IF EXISTS count_evidence_read ON storage.objects;
CREATE POLICY count_evidence_read ON storage.objects
FOR SELECT TO authenticated
USING (
  bucket_id='counting-evidence'
  AND cardinality(storage.foldername(name))=3
  AND CASE
    WHEN (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
     AND (storage.foldername(name))[2] ~* '^[0-9a-f-]{36}$'
     AND (storage.foldername(name))[3] ~* '^[0-9a-f-]{36}$'
    THEN
      counting_private.is_platform_owner()
      OR EXISTS (
        SELECT 1
        FROM public.count_entry_images i
        JOIN public.count_entries e ON e.id=i.entry_id AND e.project_id=i.project_id
        WHERE i.storage_path=objects.name
          AND i.project_id=((storage.foldername(name))[1])::uuid
          AND e.session_id=((storage.foldername(name))[2])::uuid
          AND e.id=((storage.foldername(name))[3])::uuid
          AND NOT counting_private.is_platform_owner_actor(i.uploaded_by)
          AND (
            (
              counting_private.has_project_permission(i.project_id,'app.supervisor.access')
              AND counting_private.supervisor_has_session_assignment(e.session_id)
            )
            OR (
              (
                NOT counting_private.has_project_permission(i.project_id,'app.supervisor.access')
                OR counting_private.has_project_permission(i.project_id,'app.admin.access')
                OR counting_private.has_project_permission(i.project_id,'app.monitoring.access')
              )
              AND (
                counting_private.is_supervisor(i.project_id)
                OR counting_private.is_auditor(i.project_id)
              )
            )
            OR EXISTS (
              SELECT 1 FROM public.count_members m
              WHERE m.id=e.member_id AND m.project_id=e.project_id
                AND m.user_id=(SELECT auth.uid())
                AND m.status='active'
                AND counting_private.member_can_read_location_assignment(e.session_id,m.id,e.location_id)
            )
          )
      )
    ELSE false
  END
);

DROP POLICY IF EXISTS count_evidence_insert ON storage.objects;
CREATE POLICY count_evidence_insert ON storage.objects
FOR INSERT TO authenticated
WITH CHECK (
  bucket_id='counting-evidence'
  AND cardinality(storage.foldername(name))=3
  AND CASE
    WHEN (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
     AND (storage.foldername(name))[2] ~* '^[0-9a-f-]{36}$'
     AND (storage.foldername(name))[3] ~* '^[0-9a-f-]{36}$'
    THEN
      counting_private.is_platform_owner()
      OR EXISTS (
        SELECT 1
        FROM public.count_entries e
        JOIN public.count_members m ON m.id=e.member_id AND m.project_id=e.project_id
        WHERE e.id=((storage.foldername(name))[3])::uuid
          AND e.session_id=((storage.foldername(name))[2])::uuid
          AND e.project_id=((storage.foldername(name))[1])::uuid
          AND m.user_id=(SELECT auth.uid())
          AND m.status='active'
          AND counting_private.member_has_location_assignment(e.session_id,m.id,e.location_id)
      )
    ELSE false
  END
);

DROP POLICY IF EXISTS count_evidence_delete_owner ON storage.objects;
CREATE POLICY count_evidence_delete_owner ON storage.objects
FOR DELETE TO authenticated
USING (
  bucket_id='counting-evidence'
  AND cardinality(storage.foldername(name))=3
  AND CASE
    WHEN (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
     AND (storage.foldername(name))[2] ~* '^[0-9a-f-]{36}$'
     AND (storage.foldername(name))[3] ~* '^[0-9a-f-]{36}$'
    THEN
      counting_private.is_platform_owner()
      OR EXISTS (
        SELECT 1
        FROM public.count_entries e
        JOIN public.count_members m ON m.id=e.member_id AND m.project_id=e.project_id
        WHERE e.id=((storage.foldername(name))[3])::uuid
          AND e.session_id=((storage.foldername(name))[2])::uuid
          AND e.project_id=((storage.foldername(name))[1])::uuid
          AND m.user_id=(SELECT auth.uid())
          AND m.status='active'
      )
    ELSE false
  END
);

DROP POLICY IF EXISTS count_exports_storage_read ON storage.objects;
CREATE POLICY count_exports_storage_read ON storage.objects
FOR SELECT TO authenticated
USING (
  bucket_id='counting-exports'
  AND CASE
    WHEN (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    THEN counting_private.is_platform_owner()
      OR (
        (
          NOT counting_private.has_project_permission(((storage.foldername(name))[1])::uuid,'app.supervisor.access')
          OR counting_private.has_project_permission(((storage.foldername(name))[1])::uuid,'app.admin.access')
        )
        AND counting_private.is_supervisor(((storage.foldername(name))[1])::uuid)
      )
    ELSE false
  END
);

DROP POLICY IF EXISTS count_exports_storage_insert ON storage.objects;
CREATE POLICY count_exports_storage_insert ON storage.objects
FOR INSERT TO authenticated
WITH CHECK (
  bucket_id='counting-exports'
  AND CASE
    WHEN (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    THEN counting_private.is_platform_owner()
      OR (
        (
          NOT counting_private.has_project_permission(((storage.foldername(name))[1])::uuid,'app.supervisor.access')
          OR counting_private.has_project_permission(((storage.foldername(name))[1])::uuid,'app.admin.access')
        )
        AND counting_private.is_supervisor(((storage.foldername(name))[1])::uuid)
      )
    ELSE false
  END
);

DROP POLICY IF EXISTS count_exports_storage_delete ON storage.objects;
CREATE POLICY count_exports_storage_delete ON storage.objects
FOR DELETE TO authenticated
USING (
  bucket_id='counting-exports'
  AND CASE
    WHEN (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    THEN counting_private.is_platform_owner()
      OR (
        (
          NOT counting_private.has_project_permission(((storage.foldername(name))[1])::uuid,'app.supervisor.access')
          OR counting_private.has_project_permission(((storage.foldername(name))[1])::uuid,'app.admin.access')
        )
        AND counting_private.is_supervisor(((storage.foldername(name))[1])::uuid)
      )
    ELSE false
  END
);

DROP POLICY IF EXISTS shelf_images_counter_read ON storage.objects;
CREATE POLICY shelf_images_counter_read ON storage.objects
FOR SELECT TO authenticated
USING (
  bucket_id='shelf-images'
  AND cardinality(storage.foldername(name))=4
  AND split_part(name,'/',5) ~ '^shelf-[0-9]{13}-[0-9a-f-]{36}\.(jpg|png|webp)$'
  AND EXISTS (
    SELECT 1
    FROM public.count_shelf_images i
    WHERE i.storage_path=objects.name
      AND (
        counting_private.is_platform_owner()
        OR counting_private.is_auditor(i.project_id)
        OR (
          counting_private.has_project_permission(i.project_id,'app.supervisor.access')
          AND counting_private.supervisor_has_session_assignment(i.session_id)
        )
        OR EXISTS (
          SELECT 1 FROM public.count_members m
          WHERE m.id=i.member_id AND m.project_id=i.project_id
            AND m.user_id=(SELECT auth.uid())
            AND m.status='active'
            AND counting_private.is_my_countflow_account_active()
            AND counting_private.member_can_read_location_assignment(i.session_id,m.id,i.location_id)
        )
      )
  )
);

-- Product image writes are Owner/Admin catalog actions; the legacy membership.role='supervisor'
-- exception must not survive the new read-only Supervisor role.
DROP POLICY IF EXISTS count_image_upload ON storage.objects;
CREATE POLICY count_image_upload ON storage.objects
FOR INSERT TO authenticated
WITH CHECK (
  bucket_id='counting-product-images'
  AND cardinality(storage.foldername(name))=2
  AND (storage.foldername(name))[2]='products'
  AND counting_private.is_platform_owner()
  AND EXISTS (
    SELECT 1 FROM public.count_projects p
    WHERE p.id::text=(storage.foldername(name))[1]
  )
);

DROP POLICY IF EXISTS count_image_update ON storage.objects;
CREATE POLICY count_image_update ON storage.objects
FOR UPDATE TO authenticated
USING (
  bucket_id='counting-product-images'
  AND cardinality(storage.foldername(name))=2
  AND (storage.foldername(name))[2]='products'
  AND counting_private.is_platform_owner()
  AND EXISTS (
    SELECT 1 FROM public.count_projects p
    WHERE p.id::text=(storage.foldername(name))[1]
  )
)
WITH CHECK (
  bucket_id='counting-product-images'
  AND cardinality(storage.foldername(name))=2
  AND (storage.foldername(name))[2]='products'
  AND counting_private.is_platform_owner()
  AND EXISTS (
    SELECT 1 FROM public.count_projects p
    WHERE p.id::text=(storage.foldername(name))[1]
  )
);

-- Change the built-in Supervisor role through the existing Owner-only, audited RPC.
DO $lve849_supervisor_role$
DECLARE
  v_owner_id uuid;
  v_role_id uuid;
  v_matches integer;
  v_permissions text[];
BEGIN
  SELECT count(*),min(id) INTO v_matches,v_owner_id
  FROM auth.users
  WHERE lower(email)='owner@rawaea.com'
    AND email_confirmed_at IS NOT NULL;
  IF v_matches<>1 OR v_owner_id IS NULL THEN
    RAISE EXCEPTION 'LVE849_CONFIRMED_PLATFORM_OWNER_NOT_UNIQUE';
  END IF;

  SELECT count(*),min(id) INTO v_matches,v_role_id
  FROM public.count_roles
  WHERE role_key='supervisor'
    AND scope='project'
    AND client_id IS NULL
    AND is_system IS TRUE
    AND is_active IS TRUE;
  IF v_matches<>1 OR v_role_id IS NULL THEN
    RAISE EXCEPTION 'LVE849_BUILTIN_SUPERVISOR_ROLE_NOT_UNIQUE';
  END IF;

  PERFORM set_config('request.jwt.claim.sub',v_owner_id::text,true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object(
      'sub',v_owner_id::text,
      'role','authenticated',
      'email','owner@rawaea.com',
      'email_verified',true
    )::text,true
  );

  PERFORM public.count_update_system_role_permissions(
    v_role_id,
    ARRAY[
      'app.supervisor.access',
      'team.manage',
      'operation.read',
      'count.entry.read',
      'catalog.read',
      'location.read',
      'project.read'
    ]::text[]
  );

  SELECT array_agg(rp.permission_code ORDER BY rp.permission_code)
    INTO v_permissions
  FROM public.count_role_permissions rp
  WHERE rp.role_id=v_role_id;

  IF v_permissions IS DISTINCT FROM ARRAY[
    'app.supervisor.access',
    'catalog.read',
    'count.entry.read',
    'location.read',
    'operation.read',
    'project.read',
    'team.manage'
  ]::text[] THEN
    RAISE EXCEPTION 'LVE849_SUPERVISOR_ROLE_PERMISSION_POSTCHECK_FAILED: %',v_permissions;
  END IF;
END;
$lve849_supervisor_role$;

COMMIT;

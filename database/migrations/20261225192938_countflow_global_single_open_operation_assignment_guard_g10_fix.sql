
-- G10-FIX: enforce the one-open-operation-per-identity invariant on direct writes.
-- Preserve multiple non-overlapping location slices inside one operation.
-- 'paused' is released/not busy; assignment status CHECK excludes 'review'.
CREATE OR REPLACE FUNCTION counting_private.can_write_counter_assignment(
  p_project_id uuid,
  p_session_id uuid,
  p_member_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT
    counting_private.is_platform_owner()
    OR (
      NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
      AND counting_private.is_supervisor(p_project_id)
    )
    OR (
      counting_private.has_project_permission(p_project_id,'app.supervisor.access')
      AND counting_private.is_assigned_session_supervisor(p_session_id)
      AND EXISTS (
        SELECT 1
        FROM public.count_members target_member
        JOIN public.count_roles target_role ON target_role.id=target_member.role_id
        JOIN public.count_role_permissions target_permission ON target_permission.role_id=target_role.id
        WHERE target_member.id=p_member_id
          AND target_member.project_id=p_project_id
          AND target_member.status='active'
          AND counting_private.is_countflow_account_active(target_member.user_id)
          AND target_role.role_key='counter'
          AND target_permission.permission_code='count.entry.create'
          AND EXISTS (
            SELECT 1 FROM public.count_role_permissions counter_app
            WHERE counter_app.role_id=target_role.id
              AND counter_app.permission_code='app.counter.access'
          )
          AND NOT EXISTS (
            SELECT 1
            FROM public.count_assignments a
            JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
            JOIN public.count_members assigned_member ON assigned_member.id=a.member_id
            WHERE assigned_member.user_id=target_member.user_id
              AND s.id<>p_session_id
              AND s.status IN ('planned','active','paused','review')
              AND a.status IN ('assigned','active')
          )
          AND NOT EXISTS (
            SELECT 1
            FROM public.count_sessions s
            JOIN public.count_members supervisor_member ON supervisor_member.id=s.supervisor_member_id
            WHERE supervisor_member.user_id=target_member.user_id
              AND s.id<>p_session_id
              AND s.status IN ('planned','active','paused','review')
          )
          AND NOT EXISTS (
            SELECT 1
            FROM public.count_recount_tasks rt
            JOIN public.count_sessions s ON s.id=rt.session_id AND s.project_id=rt.project_id
            JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
            WHERE recount_member.user_id=target_member.user_id
              AND rt.session_id<>p_session_id
              AND s.status IN ('planned','active','paused','review')
              AND rt.status IN ('assigned','in_progress','escalated')
          )
      )
    );
$function$;

CREATE OR REPLACE FUNCTION counting_private.guard_count_assignment_no_overlap()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_user_id uuid;
BEGIN
  IF NEW.status NOT IN ('assigned','active') THEN
    RETURN NEW;
  END IF;

  SELECT s.project_id,m.user_id
    INTO v_project_id,v_user_id
  FROM public.count_sessions s
  JOIN public.count_members m ON m.id=NEW.member_id
  WHERE s.id=NEW.session_id
    AND s.project_id=m.project_id;

  IF v_project_id IS NULL OR v_user_id IS NULL THEN
    RAISE EXCEPTION 'COUNT_ASSIGNMENT_SESSION_OR_MEMBER_NOT_FOUND';
  END IF;

  -- Serialize all assignment routes by Auth identity across project memberships.
  -- The primary assignment RPC already locks this same auth.users row.
  PERFORM 1 FROM auth.users u WHERE u.id=v_user_id FOR UPDATE;

  -- Keep the existing within-operation location overlap contract.
  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(NEW.session_id::text||':'||NEW.member_id::text,0)
  );

  IF EXISTS(
    SELECT 1
    FROM public.count_assignments existing
    WHERE existing.session_id=NEW.session_id
      AND existing.member_id=NEW.member_id
      AND existing.id IS DISTINCT FROM NEW.id
      AND existing.status IN ('assigned','active','paused','done')
      AND (
        NEW.location_id IS NULL
        OR existing.location_id IS NULL
        OR counting_private.is_location_descendant_or_self(
          NEW.location_id,existing.location_id,v_project_id
        )
        OR counting_private.is_location_descendant_or_self(
          existing.location_id,NEW.location_id,v_project_id
        )
      )
  ) THEN
    RAISE EXCEPTION 'COUNT_ASSIGNMENT_SCOPE_OVERLAP'
      USING ERRCODE='23514';
  END IF;

  -- A member may have multiple disjoint locations in this operation only.
  -- Any Counter, Supervisor or Recount work in another open operation blocks
  -- a direct INSERT/UPDATE just like the guarded RPC path.
  IF EXISTS (
    SELECT 1
    FROM public.count_assignments a
    JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
    JOIN public.count_members m ON m.id=a.member_id
    WHERE m.user_id=v_user_id
      AND s.id<>NEW.session_id
      AND s.status IN ('planned','active','paused','review')
      AND a.status IN ('assigned','active')
  ) OR EXISTS (
    SELECT 1
    FROM public.count_sessions s
    JOIN public.count_members sm ON sm.id=s.supervisor_member_id
    WHERE sm.user_id=v_user_id
      AND s.id<>NEW.session_id
      AND s.status IN ('planned','active','paused','review')
  ) OR EXISTS (
    SELECT 1
    FROM public.count_recount_tasks rt
    JOIN public.count_sessions s ON s.id=rt.session_id AND s.project_id=rt.project_id
    JOIN public.count_members rm ON rm.id=rt.assigned_member_id
    WHERE rm.user_id=v_user_id
      AND rt.session_id<>NEW.session_id
      AND s.status IN ('planned','active','paused','review')
      AND rt.status IN ('assigned','in_progress','escalated')
  ) THEN
    RAISE EXCEPTION 'SESSION_MEMBER_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION'
      USING ERRCODE='23505';
  END IF;

  RETURN NEW;
END;
$function$;

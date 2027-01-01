-- Keep Counter SELECT/RETURNING access consistent with planned-session count entry.
-- Only assigned Counter data and assigned location scope are exposed; terminal sessions stay closed.
CREATE OR REPLACE FUNCTION counting_private.member_can_read_location_assignment(
  p_session_id uuid,p_member_id uuid,p_location_id uuid
)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
  SELECT EXISTS(
    SELECT 1
    FROM public.count_members m
    JOIN public.count_assignments a ON a.member_id=m.id AND a.project_id=m.project_id
    JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
    WHERE a.session_id=p_session_id AND a.member_id=p_member_id
      AND m.status='active'
      AND counting_private.is_countflow_account_active(m.user_id)
      AND counting_private.has_project_permission(m.project_id,'count.entry.create')
      AND p_location_id IS NOT NULL
      AND (
        (s.status IN ('planned','active','paused','review') AND a.status IN ('assigned','active','done'))
        OR (s.status='completed' AND a.status='done')
      )
      AND counting_private.session_location_in_scope(p_session_id,p_location_id)
      AND (
        (a.location_id IS NULL AND coalesce(s.site_location_id,s.branch_location_id) IS NOT NULL)
        OR
        (a.location_id IS NOT NULL AND counting_private.is_location_descendant_or_self(p_location_id,a.location_id,m.project_id))
      )
  );
$function$;

CREATE OR REPLACE FUNCTION counting_private.can_read_count_entry(
  p_project_id uuid,p_member_id uuid,p_session_id uuid,p_location_id uuid
)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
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
              AND counting_private.can_read_supervisor_session(p_session_id)
            )
            OR (
              NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
              AND (
                (counting_private.is_supervisor(p_project_id)
                 AND counting_private.is_supervisor_session_in_scope(p_session_id))
                OR (counting_private.is_auditor(p_project_id)
                   AND NOT counting_private.is_supervisor(p_project_id))
              )
            )
            OR (
              m.user_id=(SELECT auth.uid())
              AND m.status='active'
              AND (NOT counting_private.is_supervisor(p_project_id)
                   OR counting_private.is_supervisor_session_in_scope(p_session_id))
              AND (
                (
                  p_location_id IS NOT NULL
                  AND counting_private.member_can_read_location_assignment(p_session_id,m.id,p_location_id)
                )
                OR (
                  p_location_id IS NULL
                  AND EXISTS (
                    SELECT 1
                    FROM public.count_assignments a
                    JOIN public.count_sessions s
                      ON s.id=a.session_id AND s.project_id=a.project_id
                    WHERE a.project_id=p_project_id
                      AND a.session_id=p_session_id
                      AND a.member_id=m.id
                      AND (
                        (s.status IN ('planned','active','paused','review') AND a.status IN ('assigned','active','done'))
                        OR (s.status='completed' AND a.status='done')
                      )
                  )
                )
              )
            )
          )
      )
    );
$function$;

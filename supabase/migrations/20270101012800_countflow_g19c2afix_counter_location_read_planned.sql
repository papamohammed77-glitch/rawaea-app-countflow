-- Allow a Counter to read only their assigned internal location tree while a session is planned.
-- This removes the remaining pre-scan visibility gate; it does not widen the tree or role scope.
CREATE OR REPLACE FUNCTION counting_private.counter_can_read_location(
  p_project_id uuid,
  p_location_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT p_project_id IS NOT NULL AND p_location_id IS NOT NULL AND EXISTS(
    SELECT 1
    FROM public.count_members m
    JOIN public.count_assignments a ON a.member_id=m.id AND a.project_id=m.project_id
    JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
    WHERE m.project_id=p_project_id AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND counting_private.is_countflow_account_active(m.user_id)
      AND counting_private.has_project_permission(m.project_id,'count.entry.create')
      AND (
        (
          s.status IN ('planned','active','paused','review')
          AND a.status IN ('assigned','active','done')
        )
        OR (s.status='completed' AND a.status='done')
      )
      AND (
        (
          a.location_id IS NULL
          AND coalesce(s.site_location_id,s.branch_location_id) IS NOT NULL
          AND counting_private.session_location_in_scope(s.id,p_location_id)
        )
        OR
        (
          a.location_id IS NOT NULL
          AND (
            (
              counting_private.is_location_descendant_or_self(p_location_id,a.location_id,m.project_id)
              AND counting_private.session_location_in_scope(s.id,p_location_id)
            )
            OR
            (
              counting_private.is_location_descendant_or_self(a.location_id,p_location_id,m.project_id)
              AND counting_private.session_location_in_scope(s.id,p_location_id)
            )
          )
        )
      )
  );
$function$;

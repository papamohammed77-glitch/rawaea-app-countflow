-- Avoid count_entries INSERT ... RETURNING self-recursion:
-- RLS read checks the row fields supplied by the executor instead of querying the new row by id.

CREATE OR REPLACE FUNCTION counting_private.can_read_count_entry(p_project_id uuid, p_member_id uuid, p_session_id uuid, p_location_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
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
            counting_private.is_supervisor(p_project_id)
            OR counting_private.is_auditor(p_project_id)
            OR (
              m.user_id=(SELECT auth.uid())
              AND m.status='active'
              AND counting_private.member_can_read_location_assignment(
                p_session_id,m.id,p_location_id
              )
            )
          )
      )
    );
$function$


REVOKE ALL ON FUNCTION counting_private.can_read_count_entry(uuid,uuid,uuid,uuid)
  FROM PUBLIC,anon,authenticated,service_role;
GRANT EXECUTE ON FUNCTION counting_private.can_read_count_entry(uuid,uuid,uuid,uuid)
  TO authenticated;

DROP POLICY IF EXISTS count_entries_read ON public.count_entries;
CREATE POLICY count_entries_read
ON public.count_entries
FOR SELECT
TO authenticated
USING (counting_private.can_read_count_entry(project_id,member_id,session_id,location_id));

COMMENT ON POLICY count_entries_read ON public.count_entries
  IS 'A counter reads only own assigned-subtree entries. The predicate uses row fields so INSERT RETURNING does not re-query the new row.';

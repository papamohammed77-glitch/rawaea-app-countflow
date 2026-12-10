-- Break counter RLS recursion by moving row-visibility and insert checks into
-- small, auth-bound SECURITY DEFINER predicates in the private schema.
-- Counter write/result RPCs remain SECURITY INVOKER.

CREATE OR REPLACE FUNCTION counting_private.can_read_count_session(p_session_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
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
            (
              NOT counting_private.has_project_permission(s.project_id,'app.counter.access')
              OR counting_private.has_project_permission(s.project_id,'app.supervisor.access')
              OR counting_private.has_project_permission(s.project_id,'app.monitoring.access')
            )
            AND (
              counting_private.has_project_permission(s.project_id,'operation.read')
              OR counting_private.has_project_permission(s.project_id,'operation.manage')
              OR counting_private.has_project_permission(s.project_id,'team.read')
              OR counting_private.has_project_permission(s.project_id,'team.manage')
              OR counting_private.has_project_permission(s.project_id,'control.read')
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
$function$

CREATE OR REPLACE FUNCTION counting_private.can_read_count_entry(p_entry_id uuid)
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
        FROM public.count_entries e
        JOIN public.count_members m
          ON m.id=e.member_id
         AND m.project_id=e.project_id
        WHERE e.id=p_entry_id
          AND NOT counting_private.is_platform_owner_actor(m.user_id)
          AND (
            counting_private.is_supervisor(e.project_id)
            OR counting_private.is_auditor(e.project_id)
            OR (
              m.user_id=(SELECT auth.uid())
              AND m.status='active'
              AND counting_private.member_can_read_location_assignment(
                e.session_id,m.id,e.location_id
              )
            )
          )
      )
    );
$function$

CREATE OR REPLACE FUNCTION counting_private.can_insert_count_entry(p_project_id uuid, p_session_id uuid, p_product_id uuid, p_location_id uuid, p_member_id uuid, p_client_event_id uuid, p_quantity numeric, p_unit text, p_device_id text, p_counted_at timestamp with time zone, p_revision integer, p_count_round smallint, p_entry_kind text, p_correction_action text, p_correction_target_quantity numeric, p_supersedes_id uuid, p_recount_task_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND p_entry_kind='count'
    AND p_correction_action IS NULL
    AND p_correction_target_quantity IS NULL
    AND p_quantity IS NOT NULL
    AND p_quantity>=0
    AND p_quantity<=999999999
    AND p_client_event_id IS NOT NULL
    AND nullif(btrim(p_device_id),'') IS NOT NULL
    AND p_counted_at >= now()-interval '5 minutes'
    AND p_counted_at <= now()+interval '1 minute'
    AND p_revision=1
    AND p_count_round=1
    AND p_supersedes_id IS NULL
    AND p_recount_task_id IS NULL
    AND p_location_id IS NOT NULL
    AND counting_private.has_project_permission(p_project_id,'count.entry.create')
    AND EXISTS (
      SELECT 1
      FROM public.count_sessions s
      WHERE s.id=p_session_id
        AND s.project_id=p_project_id
        AND s.status='active'
    )
    AND EXISTS (
      SELECT 1
      FROM public.count_members m
      WHERE m.id=p_member_id
        AND m.project_id=p_project_id
        AND m.user_id=(SELECT auth.uid())
        AND m.status='active'
        AND counting_private.is_my_countflow_account_active()
    )
    AND EXISTS (
      SELECT 1
      FROM public.count_products p
      WHERE p.id=p_product_id
        AND p.project_id=p_project_id
        AND p.is_active
        AND (
          p.base_unit=p_unit
          OR EXISTS (
            SELECT 1
            FROM jsonb_array_elements(
              CASE WHEN jsonb_typeof(p.units)='array' THEN p.units ELSE '[]'::jsonb END
            ) AS u(value)
            WHERE coalesce(u.value->>'name',u.value#>>'{}')=p_unit
          )
        )
    )
    AND EXISTS (
      SELECT 1
      FROM public.count_locations l
      WHERE l.id=p_location_id
        AND l.project_id=p_project_id
    )
    AND EXISTS (
      SELECT 1
      FROM public.count_devices d
      WHERE d.project_id=p_project_id
        AND d.member_id=p_member_id
        AND d.device_id=p_device_id
        AND d.status='active'
    )
    AND counting_private.member_has_location_assignment(
      p_session_id,p_member_id,p_location_id
    );
$function$


REVOKE ALL ON FUNCTION counting_private.can_read_count_session(uuid)
  FROM PUBLIC,anon,authenticated,service_role;
GRANT EXECUTE ON FUNCTION counting_private.can_read_count_session(uuid) TO authenticated;
REVOKE ALL ON FUNCTION counting_private.can_read_count_entry(uuid)
  FROM PUBLIC,anon,authenticated,service_role;
GRANT EXECUTE ON FUNCTION counting_private.can_read_count_entry(uuid) TO authenticated;
REVOKE ALL ON FUNCTION counting_private.can_insert_count_entry(
  uuid,uuid,uuid,uuid,uuid,uuid,numeric,text,text,timestamptz,integer,smallint,text,text,numeric,uuid,uuid
) FROM PUBLIC,anon,authenticated,service_role;
GRANT EXECUTE ON FUNCTION counting_private.can_insert_count_entry(
  uuid,uuid,uuid,uuid,uuid,uuid,numeric,text,text,timestamptz,integer,smallint,text,text,numeric,uuid,uuid
) TO authenticated;

DROP POLICY IF EXISTS count_sessions_read ON public.count_sessions;
CREATE POLICY count_sessions_read
ON public.count_sessions
FOR SELECT TO authenticated
USING (counting_private.can_read_count_session(id));

DROP POLICY IF EXISTS count_entries_read ON public.count_entries;
CREATE POLICY count_entries_read
ON public.count_entries
FOR SELECT TO authenticated
USING (counting_private.can_read_count_entry(id));

DROP POLICY IF EXISTS count_entries_insert ON public.count_entries;
CREATE POLICY count_entries_insert
ON public.count_entries
FOR INSERT TO authenticated
WITH CHECK (
  counting_private.can_insert_count_entry(
    project_id,session_id,product_id,location_id,member_id,client_event_id,
    quantity,unit,device_id,counted_at,revision,count_round,entry_kind,
    correction_action,correction_target_quantity,supersedes_id,recount_task_id
  )
);

COMMENT ON POLICY count_sessions_read ON public.count_sessions
  IS 'Session visibility is evaluated in a private auth-bound predicate to avoid RLS policy cycles.';
COMMENT ON POLICY count_entries_read ON public.count_entries
  IS 'Counter entry visibility is scoped to own assigned location subtrees by a private auth-bound predicate.';
COMMENT ON POLICY count_entries_insert ON public.count_entries
  IS 'Only valid count events for the authenticated active member, registered device, active session and assigned location subtree may be inserted.';

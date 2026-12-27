-- LVE-829 read-scope hardening: Counter users may read assigned locations and ancestors only.
CREATE OR REPLACE FUNCTION counting_private.counter_can_read_location(p_project_id uuid,p_location_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
WITH RECURSIVE assigned_location_tree AS(
 SELECT m.project_id,a.session_id,a.member_id,l.id visible_location_id,l.parent_id,ARRAY[l.id]::uuid[] visited
 FROM public.count_members m JOIN public.count_assignments a ON a.member_id=m.id AND a.project_id=m.project_id
 JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
 JOIN public.count_locations l ON l.id=a.location_id AND l.project_id=a.project_id
 WHERE m.user_id=(SELECT auth.uid()) AND m.status='active' AND a.status IN ('assigned','active','done') AND s.status IN ('active','paused','review')
 AND counting_private.has_project_permission(m.project_id,'count.entry.create')
 UNION ALL
 SELECT tree.project_id,tree.session_id,tree.member_id,parent.id,parent.parent_id,tree.visited||parent.id
 FROM assigned_location_tree tree JOIN public.count_locations parent ON parent.id=tree.parent_id AND parent.project_id=tree.project_id
 WHERE NOT parent.id=ANY(tree.visited)
)
SELECT p_project_id IS NOT NULL AND p_location_id IS NOT NULL AND(
 EXISTS(SELECT 1 FROM public.count_members m JOIN public.count_assignments a ON a.member_id=m.id AND a.project_id=m.project_id
  JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
  WHERE m.project_id=p_project_id AND m.user_id=(SELECT auth.uid()) AND m.status='active' AND a.location_id IS NULL
  AND a.status IN ('assigned','active','done') AND s.status IN ('active','paused','review')
  AND counting_private.has_project_permission(m.project_id,'count.entry.create'))
 OR EXISTS(SELECT 1 FROM assigned_location_tree tree WHERE tree.project_id=p_project_id AND tree.visible_location_id=p_location_id)
);
$function$;
REVOKE ALL ON FUNCTION counting_private.counter_can_read_location(uuid,uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION counting_private.counter_can_read_location(uuid,uuid) TO authenticated;

DROP POLICY IF EXISTS count_sessions_read ON public.count_sessions;
CREATE POLICY count_sessions_read ON public.count_sessions FOR SELECT TO authenticated USING(
 counting_private.is_platform_owner()
 OR counting_private.has_project_permission(project_id,'operation.read')
 OR counting_private.has_project_permission(project_id,'operation.manage')
 OR counting_private.has_project_permission(project_id,'team.read')
 OR counting_private.has_project_permission(project_id,'team.manage')
 OR counting_private.has_project_permission(project_id,'control.read')
 OR EXISTS(SELECT 1 FROM public.count_members m JOIN public.count_assignments a ON a.member_id=m.id AND a.project_id=m.project_id AND a.session_id=count_sessions.id
  WHERE m.project_id=count_sessions.project_id AND m.user_id=(SELECT auth.uid()) AND m.status='active' AND a.status IN ('assigned','active','done')
  AND counting_private.has_project_permission(m.project_id,'count.entry.create'))
);
DROP POLICY IF EXISTS count_locations_read ON public.count_locations;
CREATE POLICY count_locations_read ON public.count_locations FOR SELECT TO authenticated USING(
 counting_private.is_platform_owner()
 OR counting_private.has_project_permission(project_id,'location.manage')
 OR counting_private.has_project_permission(project_id,'operation.read')
 OR counting_private.has_project_permission(project_id,'operation.manage')
 OR counting_private.has_project_permission(project_id,'team.read')
 OR counting_private.has_project_permission(project_id,'team.manage')
 OR counting_private.has_project_permission(project_id,'control.read')
 OR counting_private.counter_can_read_location(project_id,id)
);

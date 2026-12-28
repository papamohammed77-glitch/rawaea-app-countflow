
CREATE OR REPLACE FUNCTION counting_private.is_open_count_session(p_session_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
 SELECT EXISTS(SELECT 1 FROM public.count_sessions s
  WHERE s.id=p_session_id AND s.status IN ('planned','active','paused','review'));
$function$;
REVOKE ALL ON FUNCTION counting_private.is_open_count_session(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION counting_private.is_open_count_session(uuid) TO authenticated,service_role;

CREATE OR REPLACE FUNCTION counting_private.can_read_supervisor_session(p_session_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
 SELECT (SELECT auth.uid()) IS NOT NULL AND EXISTS(
  SELECT 1 FROM public.count_sessions s WHERE s.id=p_session_id AND (
   counting_private.is_platform_owner()
   OR (
    s.status IN ('planned','active','paused','review')
    AND (
     counting_private.is_assigned_session_supervisor(s.id)
     OR (
      counting_private.has_project_permission(s.project_id,'app.supervisor.access')
      AND counting_private.is_my_countflow_account_active()
      AND EXISTS(
       SELECT 1 FROM public.count_members m
       JOIN public.count_roles r ON r.id=m.role_id
        AND r.role_key='supervisor' AND r.scope='project'
        AND r.client_id IS NULL AND r.is_active
       WHERE m.user_id=(SELECT auth.uid()) AND m.project_id=s.project_id
        AND m.status='active'
        AND EXISTS(SELECT 1 FROM public.count_role_permissions rp
          WHERE rp.role_id=r.id AND rp.permission_code='team.manage')
        AND EXISTS(SELECT 1 FROM public.count_role_permissions rp
          WHERE rp.role_id=r.id AND rp.permission_code='operation.read')
      )
     )
    )
   )
  )
 );
$function$;

ALTER POLICY count_expected_read ON public.count_expected_balances
USING (
 counting_private.is_platform_owner()
 OR (counting_private.has_project_permission(project_id,'app.supervisor.access')
     AND counting_private.can_read_supervisor_session(session_id))
 OR (NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
     AND counting_private.is_supervisor(project_id)
     AND counting_private.is_open_count_session(session_id))
);

ALTER POLICY count_entry_images_read ON public.count_entry_images
USING (
 counting_private.is_platform_owner()
 OR EXISTS(
  SELECT 1 FROM public.count_entries e
  JOIN public.count_members m ON m.id=e.member_id AND m.project_id=e.project_id
  WHERE e.id=count_entry_images.entry_id
   AND e.project_id=count_entry_images.project_id
   AND NOT counting_private.is_platform_owner_actor(m.user_id)
   AND (
    (m.user_id=(SELECT auth.uid()) AND m.status='active'
     AND counting_private.member_can_read_location_assignment(e.session_id,m.id,e.location_id))
    OR (counting_private.has_project_permission(e.project_id,'app.supervisor.access')
     AND counting_private.can_read_supervisor_session(e.session_id))
    OR counting_private.is_auditor(e.project_id)
    OR (NOT counting_private.has_project_permission(e.project_id,'app.supervisor.access')
     AND counting_private.is_supervisor(e.project_id)
     AND counting_private.is_open_count_session(e.session_id))
   )
 )
);

ALTER POLICY count_products_read ON public.count_products
USING (
 counting_private.is_platform_owner()
 OR (
  counting_private.has_project_permission(project_id,'app.supervisor.access')
  AND EXISTS(
   SELECT 1 FROM public.count_sessions s
   WHERE s.project_id=count_products.project_id
    AND counting_private.can_read_supervisor_session(s.id)
    AND (
     EXISTS(SELECT 1 FROM public.count_expected_balances eb
      WHERE eb.session_id=s.id AND eb.project_id=s.project_id AND eb.product_id=count_products.id)
     OR EXISTS(SELECT 1 FROM public.count_entries e
      WHERE e.session_id=s.id AND e.project_id=s.project_id AND e.product_id=count_products.id)
    )
  )
 )
 OR (
  NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
  AND (
   (
    counting_private.is_supervisor(project_id)
    AND EXISTS(
     SELECT 1 FROM public.count_sessions s
     WHERE s.project_id=count_products.project_id
      AND counting_private.is_open_count_session(s.id)
      AND (
       EXISTS(SELECT 1 FROM public.count_expected_balances eb
        WHERE eb.session_id=s.id AND eb.project_id=s.project_id AND eb.product_id=count_products.id)
       OR EXISTS(SELECT 1 FROM public.count_entries e
        WHERE e.session_id=s.id AND e.project_id=s.project_id AND e.product_id=count_products.id)
      )
    )
   )
   OR (
    NOT counting_private.is_supervisor(project_id)
    AND (
     (counting_private.is_member(project_id)
      AND (NOT counting_private.has_project_permission(project_id,'app.counter.access')
       OR counting_private.has_project_permission(project_id,'app.monitoring.access')
       OR counting_private.has_active_counter_catalog_assignment(project_id)))
     OR (
      counting_private.is_my_countflow_account_active()
      AND counting_private.has_project_permission(project_id,'app.counter.access')
      AND counting_private.has_project_permission(project_id,'count.entry.create')
      AND EXISTS(
       SELECT 1 FROM public.count_entries e
       JOIN public.count_sessions s ON s.id=e.session_id AND s.project_id=e.project_id
       JOIN public.count_members m ON m.id=e.member_id AND m.project_id=e.project_id
       JOIN public.count_assignments a ON a.session_id=e.session_id
        AND a.project_id=e.project_id AND a.member_id=e.member_id
       WHERE e.project_id=count_products.project_id AND e.product_id=count_products.id
        AND m.user_id=(SELECT auth.uid()) AND m.status='active'
        AND s.status='completed' AND a.status='done'
        AND counting_private.counter_can_read_location(e.project_id,e.location_id)
      )
     )
    )
   )
  )
 )
);

ALTER POLICY count_session_product_costs_read ON public.count_session_product_costs
USING(counting_private.is_platform_owner()
 OR (counting_private.is_supervisor(project_id)
  AND counting_private.is_open_count_session(session_id)));

ALTER POLICY count_exports_read ON public.count_exports
USING(counting_private.is_platform_owner()
 OR (counting_private.is_supervisor(project_id)
  AND counting_private.is_open_count_session(session_id)
  AND NOT counting_private.is_platform_owner_actor(requested_by)));

ALTER POLICY count_alerts_read ON public.count_alerts
USING(
 counting_private.is_platform_owner()
 OR (
  NOT counting_private.is_platform_owner_actor(acknowledged_by)
  AND NOT counting_private.is_platform_owner_actor(resolved_by)
  AND (
   (counting_private.has_project_permission(project_id,'app.supervisor.access')
    AND counting_private.can_read_supervisor_session(session_id))
   OR (
    NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
    AND (counting_private.has_project_permission(project_id,'alerts.manage')
     OR counting_private.has_project_permission(project_id,'control.read'))
    AND (NOT counting_private.is_supervisor(project_id)
     OR counting_private.is_open_count_session(session_id))
   )
  )
 )
);

ALTER POLICY count_devices_read ON public.count_devices
USING(
 counting_private.is_platform_owner()
 OR (
  counting_private.has_project_permission(project_id,'app.supervisor.access')
  AND EXISTS(
   SELECT 1 FROM public.count_assignments a
   JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
   JOIN public.count_members m ON m.id=a.member_id AND m.project_id=a.project_id
   JOIN public.count_roles r ON r.id=m.role_id
   JOIN public.count_role_permissions rp ON rp.role_id=r.id
   WHERE a.project_id=count_devices.project_id AND a.member_id=count_devices.member_id
    AND a.status IN ('assigned','active','done')
    AND r.role_key IS DISTINCT FROM 'supervisor'
    AND rp.permission_code='count.entry.create'
    AND counting_private.can_read_supervisor_session(s.id)
  )
 )
 OR (
  NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
  AND EXISTS(
   SELECT 1 FROM public.count_members m
   WHERE m.id=count_devices.member_id AND m.project_id=count_devices.project_id
    AND NOT counting_private.is_platform_owner_actor(m.user_id)
    AND (
     counting_private.has_project_permission(count_devices.project_id,'control.read')
     OR counting_private.has_project_permission(count_devices.project_id,'team.read')
     OR counting_private.has_project_permission(count_devices.project_id,'team.manage')
     OR counting_private.has_project_permission(count_devices.project_id,'device.manage')
     OR m.user_id=(SELECT auth.uid())
    )
  )
  AND (
   NOT counting_private.is_supervisor(project_id)
   OR EXISTS(
    SELECT 1 FROM public.count_assignments a
    JOIN public.count_sessions s ON s.id=a.session_id AND s.project_id=a.project_id
    WHERE a.project_id=count_devices.project_id AND a.member_id=count_devices.member_id
     AND a.status IN ('assigned','active','done')
     AND counting_private.is_open_count_session(s.id)
   )
  )
 )
);

ALTER POLICY count_locations_read ON public.count_locations
USING(
 counting_private.is_platform_owner()
 OR (
  counting_private.has_project_permission(project_id,'app.supervisor.access')
  AND EXISTS(
   SELECT 1 FROM public.count_sessions s
   WHERE s.project_id=count_locations.project_id
    AND counting_private.can_read_supervisor_session(s.id)
    AND (
     COALESCE(s.site_location_id,s.branch_location_id) IS NULL
     OR counting_private.session_location_in_scope(s.id,count_locations.id)
     OR counting_private.is_location_descendant_or_self(
      COALESCE(s.site_location_id,s.branch_location_id),count_locations.id,s.project_id)
    )
  )
 )
 OR (
  NOT counting_private.has_project_permission(project_id,'app.supervisor.access')
  AND (
   (
    (NOT counting_private.has_project_permission(project_id,'app.counter.access')
     OR counting_private.has_project_permission(project_id,'app.monitoring.access')
     OR counting_private.has_project_permission(project_id,'app.admin.access'))
    AND (counting_private.has_project_permission(project_id,'location.manage')
     OR counting_private.has_project_permission(project_id,'operation.read')
     OR counting_private.has_project_permission(project_id,'operation.manage')
     OR counting_private.has_project_permission(project_id,'team.read')
     OR counting_private.has_project_permission(project_id,'team.manage')
     OR counting_private.has_project_permission(project_id,'control.read'))
   )
  )
  AND (
   NOT counting_private.is_supervisor(project_id)
   OR EXISTS(
    SELECT 1 FROM public.count_sessions s
    WHERE s.project_id=count_locations.project_id
     AND counting_private.is_open_count_session(s.id)
     AND (
      COALESCE(s.site_location_id,s.branch_location_id) IS NULL
      OR counting_private.session_location_in_scope(s.id,count_locations.id)
      OR counting_private.is_location_descendant_or_self(
       COALESCE(s.site_location_id,s.branch_location_id),count_locations.id,s.project_id)
     )
   )
  )
 )
 OR counting_private.counter_can_read_location(project_id,id)
);

ALTER POLICY count_exports_storage_read ON storage.objects
USING(
 bucket_id='counting-exports'
 AND EXISTS(
  SELECT 1 FROM public.count_exports e
  WHERE e.project_id=(storage.foldername(objects.name))[1]::uuid
   AND e.storage_path=objects.name
   AND (
    counting_private.is_platform_owner()
    OR (counting_private.is_supervisor(e.project_id)
     AND counting_private.is_open_count_session(e.session_id))
   )
 )
);

ALTER POLICY count_evidence_read ON storage.objects
USING(
 bucket_id='counting-evidence'
 AND cardinality(storage.foldername(name))=3
 AND CASE
  WHEN (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
   AND (storage.foldername(name))[2] ~* '^[0-9a-f-]{36}$'
   AND (storage.foldername(name))[3] ~* '^[0-9a-f-]{36}$'
  THEN (
   counting_private.is_platform_owner()
   OR EXISTS(
    SELECT 1 FROM public.count_entry_images i
    JOIN public.count_entries e ON e.id=i.entry_id AND e.project_id=i.project_id
    WHERE i.storage_path=objects.name
     AND i.project_id=((storage.foldername(objects.name))[1])::uuid
     AND e.session_id=((storage.foldername(objects.name))[2])::uuid
     AND e.id=((storage.foldername(objects.name))[3])::uuid
     AND NOT counting_private.is_platform_owner_actor(i.uploaded_by)
     AND (
      (counting_private.has_project_permission(i.project_id,'app.supervisor.access')
       AND counting_private.is_assigned_session_supervisor(e.session_id)
       AND counting_private.is_open_count_session(e.session_id))
      OR counting_private.is_auditor(i.project_id)
      OR EXISTS(
       SELECT 1 FROM public.count_members m
       WHERE m.id=e.member_id AND m.project_id=e.project_id
        AND m.user_id=(SELECT auth.uid()) AND m.status='active'
        AND counting_private.member_can_read_location_assignment(e.session_id,m.id,e.location_id)
      )
     )
   )
  )
  ELSE false
 END
);

DO $g16a_resume_helpers$
DECLARE v_def text; v_old text; v_new text;
BEGIN
 SELECT pg_get_functiondef('counting_private.can_read_count_entry(uuid)'::regprocedure) INTO v_def;
 v_old := $old$NOT counting_private.has_project_permission(e.project_id,'app.supervisor.access')
              AND (
                counting_private.is_supervisor(e.project_id)
                OR counting_private.is_auditor(e.project_id)
              )$old$;
 v_new := $new$NOT counting_private.has_project_permission(e.project_id,'app.supervisor.access')
              AND (
                (counting_private.is_supervisor(e.project_id)
                 AND counting_private.is_open_count_session(e.session_id))
                OR counting_private.is_auditor(e.project_id)
              )$new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_EXPECTED_FRAGMENT_MISSING: can_read_count_entry(uuid)'; END IF;
 EXECUTE replace(v_def,v_old,v_new);

 SELECT pg_get_functiondef('counting_private.can_read_count_entry(uuid,uuid,uuid,uuid)'::regprocedure) INTO v_def;
 v_old := $old$NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
              AND (
                counting_private.is_supervisor(p_project_id)
                OR counting_private.is_auditor(p_project_id)
              )$old$;
 v_new := $new$NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
              AND (
                (counting_private.is_supervisor(p_project_id)
                 AND counting_private.is_open_count_session(p_session_id))
                OR counting_private.is_auditor(p_project_id)
              )$new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_EXPECTED_FRAGMENT_MISSING: can_read_count_entry(scope)'; END IF;
 EXECUTE replace(v_def,v_old,v_new);

 SELECT pg_get_functiondef('counting_private.can_access_countflow_topic(text)'::regprocedure) INTO v_def;
 v_old := $old$counting_private.is_supervisor(s.project_id)
              OR counting_private.is_auditor(s.project_id)$old$;
 v_new := $new$(counting_private.is_supervisor(s.project_id)
                 AND counting_private.is_open_count_session(s.id))
              OR counting_private.is_auditor(s.project_id)$new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_EXPECTED_FRAGMENT_MISSING: can_access_countflow_topic'; END IF;
 EXECUTE replace(v_def,v_old,v_new);

 SELECT pg_get_functiondef('public.count_operation_member_kpis(uuid)'::regprocedure) INTO v_def;
 v_old := $old$counting_private.is_supervisor(v_project_id)
        OR counting_private.is_auditor(v_project_id)$old$;
 v_new := $new$(counting_private.is_supervisor(v_project_id) AND EXISTS(
          SELECT 1 FROM public.count_sessions s WHERE s.id=p_session_id
           AND s.project_id=v_project_id AND counting_private.is_open_count_session(s.id)))
        OR counting_private.is_auditor(v_project_id)$new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_EXPECTED_FRAGMENT_MISSING: count_operation_member_kpis'; END IF;
 EXECUTE replace(v_def,v_old,v_new);

 SELECT pg_get_functiondef('public.count_session_heatmap(uuid)'::regprocedure) INTO v_def;
 v_old := $old$counting_private.is_supervisor(v_project) OR counting_private.is_auditor(v_project)$old$;
 v_new := $new$(counting_private.is_supervisor(v_project)
                 AND counting_private.is_open_count_session(p_session_id))
              OR counting_private.is_auditor(v_project)$new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_EXPECTED_FRAGMENT_MISSING: count_session_heatmap'; END IF;
 EXECUTE replace(v_def,v_old,v_new);

 SELECT pg_get_functiondef('public.count_session_kpis(uuid)'::regprocedure) INTO v_def;
 v_old := $old$counting_private.is_supervisor(v_project)
        OR counting_private.is_auditor(v_project)$old$;
 v_new := $new$(counting_private.is_supervisor(v_project)
                 AND counting_private.is_open_count_session(p_session_id))
              OR counting_private.is_auditor(v_project)$new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_EXPECTED_FRAGMENT_MISSING: count_session_kpis'; END IF;
 EXECUTE replace(v_def,v_old,v_new);
END;
$g16a_resume_helpers$;

COMMENT ON FUNCTION counting_private.can_read_supervisor_session(uuid)
 IS 'Supervisor reads within project scope for planned/active/paused/review sessions only; platform owner retains all-status access.';
COMMENT ON FUNCTION counting_private.is_open_count_session(uuid)
 IS 'True only for planned, active, paused, or review CountFlow sessions.';

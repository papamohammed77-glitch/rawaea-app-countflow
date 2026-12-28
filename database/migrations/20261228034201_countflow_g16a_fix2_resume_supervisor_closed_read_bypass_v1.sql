-- Staging-applied RLS role-overlap safeguards: historical session reads remain Owner-only for Supervisor accounts.

DO $g16a_resume_role_overlap$
DECLARE v_def text; v_old text; v_new text;
BEGIN
 SELECT pg_get_functiondef('counting_private.can_read_count_session(uuid)'::regprocedure) INTO v_def;
 v_old := $old$OR (
            NOT counting_private.has_project_permission(s.project_id,'app.supervisor.access')
            AND ($old$;
 v_new := $new$OR (
            NOT counting_private.has_project_permission(s.project_id,'app.supervisor.access')
            AND (NOT counting_private.is_supervisor(s.project_id)
                 OR counting_private.is_open_count_session(s.id))
            AND ($new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_ROLE_OVERLAP: can_read_count_session'; END IF;
 EXECUTE replace(v_def,v_old,v_new);

 SELECT pg_get_functiondef('counting_private.can_read_count_assignment(uuid,uuid,uuid)'::regprocedure) INTO v_def;
 v_old := $old$OR (
      NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
      AND NOT EXISTS ($old$;
 v_new := $new$OR (
      NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
      AND (NOT counting_private.is_supervisor(p_project_id)
           OR counting_private.is_open_count_session(p_session_id))
      AND NOT EXISTS ($new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_ROLE_OVERLAP: can_read_count_assignment'; END IF;
 EXECUTE replace(v_def,v_old,v_new);

 SELECT pg_get_functiondef('counting_private.can_read_count_presence(uuid,uuid,uuid)'::regprocedure) INTO v_def;
 v_old := $old$OR (
      NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
      AND EXISTS ($old$;
 v_new := $new$OR (
      NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
      AND (NOT counting_private.is_supervisor(p_project_id)
           OR counting_private.is_open_count_session(p_session_id))
      AND EXISTS ($new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_ROLE_OVERLAP: can_read_count_presence'; END IF;
 EXECUTE replace(v_def,v_old,v_new);

 SELECT pg_get_functiondef('counting_private.can_read_count_entry(uuid)'::regprocedure) INTO v_def;
 v_old := $old$OR counting_private.is_auditor(e.project_id)$old$;
 v_new := $new$OR (counting_private.is_auditor(e.project_id)
                   AND NOT counting_private.is_supervisor(e.project_id))$new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_ROLE_OVERLAP: can_read_count_entry(id) auditor'; END IF;
 v_def := replace(v_def,v_old,v_new);
 v_old := $old$m.user_id=(SELECT auth.uid())
              AND m.status='active'
              AND counting_private.member_can_read_location_assignment(
                e.session_id,m.id,e.location_id
              )$old$;
 v_new := $new$m.user_id=(SELECT auth.uid())
              AND m.status='active'
              AND (NOT counting_private.is_supervisor(e.project_id)
                   OR counting_private.is_open_count_session(e.session_id))
              AND counting_private.member_can_read_location_assignment(
                e.session_id,m.id,e.location_id
              )$new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_ROLE_OVERLAP: can_read_count_entry(id) member'; END IF;
 EXECUTE replace(v_def,v_old,v_new);

 SELECT pg_get_functiondef('counting_private.can_read_count_entry(uuid,uuid,uuid,uuid)'::regprocedure) INTO v_def;
 v_old := $old$OR counting_private.is_auditor(p_project_id)$old$;
 v_new := $new$OR (counting_private.is_auditor(p_project_id)
                   AND NOT counting_private.is_supervisor(p_project_id))$new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_ROLE_OVERLAP: can_read_count_entry(scope) auditor'; END IF;
 v_def := replace(v_def,v_old,v_new);
 v_old := $old$m.user_id=(SELECT auth.uid())
              AND m.status='active'
              AND ($old$;
 v_new := $new$m.user_id=(SELECT auth.uid())
              AND m.status='active'
              AND (NOT counting_private.is_supervisor(p_project_id)
                   OR counting_private.is_open_count_session(p_session_id))
              AND ($new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_ROLE_OVERLAP: can_read_count_entry(scope) member'; END IF;
 EXECUTE replace(v_def,v_old,v_new);

 SELECT pg_get_functiondef('public.count_operation_member_kpis(uuid)'::regprocedure) INTO v_def;
 v_old := $old$OR counting_private.is_auditor(v_project_id)$old$;
 v_new := $new$OR (counting_private.is_auditor(v_project_id)
                   AND NOT counting_private.is_supervisor(v_project_id))$new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_ROLE_OVERLAP: count_operation_member_kpis'; END IF;
 EXECUTE replace(v_def,v_old,v_new);

 SELECT pg_get_functiondef('public.count_session_heatmap(uuid)'::regprocedure) INTO v_def;
 v_old := $old$OR counting_private.is_auditor(v_project)$old$;
 v_new := $new$OR (counting_private.is_auditor(v_project)
                   AND NOT counting_private.is_supervisor(v_project))$new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_ROLE_OVERLAP: count_session_heatmap'; END IF;
 EXECUTE replace(v_def,v_old,v_new);

 SELECT pg_get_functiondef('public.count_session_kpis(uuid)'::regprocedure) INTO v_def;
 v_old := $old$OR counting_private.is_auditor(v_project)$old$;
 v_new := $new$OR (counting_private.is_auditor(v_project)
                   AND NOT counting_private.is_supervisor(v_project))$new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_ROLE_OVERLAP: count_session_kpis'; END IF;
 EXECUTE replace(v_def,v_old,v_new);

 SELECT pg_get_functiondef('counting_private.can_access_countflow_topic(text)'::regprocedure) INTO v_def;
 v_old := $old$counting_private.is_supervisor(v_id)
          OR counting_private.is_auditor(v_id)$old$;
 v_new := $new$NOT counting_private.is_supervisor(v_id)
          AND counting_private.is_auditor(v_id)$new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_ROLE_OVERLAP: project realtime topic'; END IF;
 v_def := replace(v_def,v_old,v_new);
 v_old := $old$OR counting_private.is_auditor(s.project_id)$old$;
 v_new := $new$OR (counting_private.is_auditor(s.project_id)
                   AND NOT counting_private.is_supervisor(s.project_id))$new$;
 IF position(v_old IN v_def)=0 THEN RAISE EXCEPTION 'G16A_RESUME_ROLE_OVERLAP: session realtime auditor'; END IF;
 EXECUTE replace(v_def,v_old,v_new);
END;
$g16a_resume_role_overlap$;

ALTER POLICY count_entry_images_read ON public.count_entry_images
USING (
 counting_private.is_platform_owner()
 OR EXISTS (
  SELECT 1 FROM public.count_entries e
  JOIN public.count_members m ON m.id=e.member_id AND m.project_id=e.project_id
  WHERE e.id=count_entry_images.entry_id
   AND e.project_id=count_entry_images.project_id
   AND NOT counting_private.is_platform_owner_actor(m.user_id)
   AND (
    (m.user_id=(SELECT auth.uid()) AND m.status='active'
     AND (NOT counting_private.is_supervisor(e.project_id)
          OR counting_private.is_open_count_session(e.session_id))
     AND counting_private.member_can_read_location_assignment(e.session_id,m.id,e.location_id))
    OR (counting_private.has_project_permission(e.project_id,'app.supervisor.access')
     AND counting_private.can_read_supervisor_session(e.session_id))
    OR (counting_private.is_auditor(e.project_id)
     AND NOT counting_private.is_supervisor(e.project_id))
    OR (NOT counting_private.has_project_permission(e.project_id,'app.supervisor.access')
     AND counting_private.is_supervisor(e.project_id)
     AND counting_private.is_open_count_session(e.session_id))
   )
 )
);

ALTER POLICY count_shelf_images_read ON public.count_shelf_images
USING (
 counting_private.is_platform_owner()
 OR (counting_private.has_project_permission(project_id,'app.supervisor.access')
     AND counting_private.can_read_supervisor_session(session_id))
 OR (counting_private.is_auditor(project_id)
     AND NOT counting_private.is_supervisor(project_id))
 OR EXISTS (
  SELECT 1 FROM public.count_members m
  WHERE m.id=count_shelf_images.member_id
   AND m.project_id=count_shelf_images.project_id
   AND m.user_id=(SELECT auth.uid())
   AND m.status='active'
   AND counting_private.is_my_countflow_account_active()
   AND (NOT counting_private.is_supervisor(count_shelf_images.project_id)
        OR counting_private.is_open_count_session(count_shelf_images.session_id))
   AND counting_private.member_can_read_location_assignment(
    count_shelf_images.session_id,m.id,count_shelf_images.location_id)
 )
);

ALTER POLICY count_audit_read ON public.count_audit_log
USING (
 NOT counting_private.is_platform_owner_actor(actor_id)
 AND (
  counting_private.is_platform_owner()
  OR (
   counting_private.is_supervisor(project_id)
   AND NOT EXISTS (
    SELECT 1 FROM public.count_sessions s
    WHERE s.id=count_audit_log.entity_id
     AND s.project_id=count_audit_log.project_id
     AND NOT counting_private.is_open_count_session(s.id)
   )
  )
 )
);

ALTER POLICY count_locations_read ON public.count_locations
USING (
 counting_private.is_platform_owner()
 OR (
  counting_private.has_project_permission(project_id,'app.supervisor.access')
  AND EXISTS (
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
  AND (
   NOT counting_private.is_supervisor(count_locations.project_id)
   OR EXISTS (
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
 OR (NOT counting_private.is_supervisor(count_locations.project_id)
     AND counting_private.counter_can_read_location(count_locations.project_id,count_locations.id))
);

ALTER POLICY count_pending_intake_resolutions_read ON public.count_pending_intake_resolutions
USING (
 counting_private.is_platform_owner()
 OR (
  NOT counting_private.has_project_permission(count_pending_intake_resolutions.project_id,'app.supervisor.access')
  AND (NOT counting_private.is_supervisor(count_pending_intake_resolutions.project_id)
       OR counting_private.is_open_count_session(count_pending_intake_resolutions.session_id))
  AND (
   counting_private.has_project_permission(count_pending_intake_resolutions.project_id,'control.read')
   OR counting_private.has_project_permission(count_pending_intake_resolutions.project_id,'count.pending.resolve')
   OR counting_private.has_project_permission(count_pending_intake_resolutions.project_id,'operation.manage')
   OR counting_private.has_project_permission(count_pending_intake_resolutions.project_id,'team.manage')
  )
 )
 OR EXISTS (
  SELECT 1 FROM public.count_pending_intakes i
  JOIN public.count_members m ON m.id=i.member_id AND m.project_id=i.project_id
  WHERE i.id=count_pending_intake_resolutions.intake_id
   AND i.project_id=count_pending_intake_resolutions.project_id
   AND i.session_id=count_pending_intake_resolutions.session_id
   AND m.user_id=(SELECT auth.uid())
   AND m.status='active'
   AND counting_private.has_project_permission(m.project_id,'app.counter.access')
   AND counting_private.has_project_permission(m.project_id,'count.entry.create')
   AND (NOT counting_private.is_supervisor(count_pending_intake_resolutions.project_id)
        OR counting_private.is_open_count_session(count_pending_intake_resolutions.session_id))
 )
);

ALTER POLICY count_evidence_read ON storage.objects
USING (
 bucket_id='counting-evidence'
 AND cardinality(storage.foldername(name))=3
 AND CASE
  WHEN (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
   AND (storage.foldername(name))[2] ~* '^[0-9a-f-]{36}$'
   AND (storage.foldername(name))[3] ~* '^[0-9a-f-]{36}$'
  THEN (
   counting_private.is_platform_owner()
   OR EXISTS (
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
      OR (counting_private.is_auditor(i.project_id)
       AND NOT counting_private.is_supervisor(i.project_id))
      OR EXISTS (
       SELECT 1 FROM public.count_members m
       WHERE m.id=e.member_id AND m.project_id=e.project_id
        AND m.user_id=(SELECT auth.uid()) AND m.status='active'
        AND (NOT counting_private.is_supervisor(i.project_id)
             OR counting_private.is_open_count_session(e.session_id))
        AND counting_private.member_can_read_location_assignment(e.session_id,m.id,e.location_id)
      )
     )
   )
  )
  ELSE false
 END
);

ALTER POLICY count_image_read ON storage.objects
USING (
 bucket_id='counting-product-images'
 AND cardinality(storage.foldername(name))=2
 AND (storage.foldername(name))[2]='products'
 AND CASE
  WHEN (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
  THEN (
   (counting_private.is_platform_owner()
    AND EXISTS (SELECT 1 FROM public.count_projects p
      WHERE p.id=((storage.foldername(objects.name))[1])::uuid))
   OR (
    counting_private.has_project_permission(((storage.foldername(name))[1])::uuid,'app.supervisor.access')
    AND EXISTS (
     SELECT 1 FROM public.count_products p
     JOIN public.count_sessions s ON s.project_id=p.project_id
     WHERE p.project_id=((storage.foldername(objects.name))[1])::uuid
      AND p.image_url=objects.name
      AND counting_private.is_assigned_session_supervisor(s.id)
      AND counting_private.is_open_count_session(s.id)
      AND (
       EXISTS (SELECT 1 FROM public.count_expected_balances eb
        WHERE eb.project_id=p.project_id AND eb.session_id=s.id AND eb.product_id=p.id)
       OR EXISTS (SELECT 1 FROM public.count_entries e
        WHERE e.project_id=p.project_id AND e.session_id=s.id AND e.product_id=p.id)
      )
    )
   )
   OR (
    NOT counting_private.has_project_permission(((storage.foldername(name))[1])::uuid,'app.supervisor.access')
    AND EXISTS (
     SELECT 1 FROM public.count_members m
     WHERE m.project_id=((storage.foldername(objects.name))[1])::uuid
      AND m.user_id=(SELECT auth.uid())
      AND m.status IN ('active','paused')
      AND (
       NOT counting_private.has_project_permission(m.project_id,'app.counter.access')
       OR counting_private.has_project_permission(m.project_id,'app.monitoring.access')
       OR counting_private.has_active_counter_catalog_assignment(m.project_id)
      )
    )
   )
  )
  ELSE false
 END
);

ALTER POLICY shelf_images_counter_read ON storage.objects
USING (
 bucket_id='shelf-images'
 AND cardinality(storage.foldername(name))=4
 AND split_part(name,'/',5) ~ '^shelf-[0-9]{13}-[0-9a-f-]{36}\.(jpg|png|webp)$'
 AND EXISTS (
  SELECT 1 FROM public.count_shelf_images i
  WHERE i.storage_path=objects.name
   AND (
    counting_private.is_platform_owner()
    OR (counting_private.is_auditor(i.project_id)
        AND NOT counting_private.is_supervisor(i.project_id))
    OR (counting_private.has_project_permission(i.project_id,'app.supervisor.access')
        AND counting_private.is_assigned_session_supervisor(i.session_id)
        AND counting_private.is_open_count_session(i.session_id))
    OR EXISTS (
     SELECT 1 FROM public.count_members m
     WHERE m.id=i.member_id AND m.project_id=i.project_id
      AND m.user_id=(SELECT auth.uid()) AND m.status='active'
      AND counting_private.is_my_countflow_account_active()
      AND (NOT counting_private.is_supervisor(i.project_id)
           OR counting_private.is_open_count_session(i.session_id))
      AND counting_private.member_can_read_location_assignment(i.session_id,m.id,i.location_id)
    )
   )
 )
);

COMMENT ON FUNCTION counting_private.can_read_count_session(uuid)
 IS 'Session reads: platform Owner unrestricted; Supervisor only planned/active/paused/review sessions, including role-overlap paths.';
COMMENT ON FUNCTION counting_private.can_read_count_assignment(uuid,uuid,uuid)
 IS 'Supervisor assignment reads are open-session only, including legacy team/control permission paths.';
COMMENT ON FUNCTION counting_private.can_read_count_presence(uuid,uuid,uuid)
 IS 'Supervisor presence reads are open-session only, including legacy team/control permission paths.';

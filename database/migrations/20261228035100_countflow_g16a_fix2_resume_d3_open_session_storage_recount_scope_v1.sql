-- Supervisor D3 open-session scope for recount tasks and session-attached media.

-- G16-A-FIX-2-RESUME: extend the open-only Supervisor boundary to task history and D3 media reads.

ALTER POLICY count_recount_tasks_read ON public.count_recount_tasks
USING (
 counting_private.is_platform_owner()
 OR (
  NOT EXISTS (
   SELECT 1 FROM public.count_members m
   WHERE m.id=count_recount_tasks.assigned_member_id
    AND m.project_id=count_recount_tasks.project_id
    AND counting_private.is_platform_owner_actor(m.user_id)
  )
  AND (
   NOT counting_private.is_supervisor(count_recount_tasks.project_id)
   OR counting_private.is_open_count_session(count_recount_tasks.session_id)
  )
  AND (
   counting_private.has_project_permission(count_recount_tasks.project_id,'reconciliation.read')
   OR counting_private.has_project_permission(count_recount_tasks.project_id,'reconciliation.approve')
   OR counting_private.has_project_permission(count_recount_tasks.project_id,'team.manage')
   OR counting_private.has_project_permission(count_recount_tasks.project_id,'control.read')
   OR counting_private.can_access_recount_task(
     count_recount_tasks.project_id,count_recount_tasks.assigned_member_id
   )
  )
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
      (
       counting_private.has_project_permission(i.project_id,'app.supervisor.access')
       AND counting_private.can_read_supervisor_session(e.session_id)
      )
      OR (
       counting_private.is_auditor(i.project_id)
       AND NOT counting_private.is_supervisor(i.project_id)
      )
      OR EXISTS (
       SELECT 1 FROM public.count_members m
       WHERE m.id=e.member_id
        AND m.project_id=e.project_id
        AND m.user_id=(SELECT auth.uid())
        AND m.status='active'
        AND (NOT counting_private.is_supervisor(i.project_id)
             OR counting_private.is_open_count_session(e.session_id))
        AND counting_private.member_can_read_location_assignment(
          e.session_id,m.id,e.location_id
        )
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
    OR (
      counting_private.is_auditor(i.project_id)
      AND NOT counting_private.is_supervisor(i.project_id)
    )
    OR (
      counting_private.has_project_permission(i.project_id,'app.supervisor.access')
      AND counting_private.can_read_supervisor_session(i.session_id)
    )
    OR EXISTS (
      SELECT 1 FROM public.count_members m
      WHERE m.id=i.member_id
       AND m.project_id=i.project_id
       AND m.user_id=(SELECT auth.uid())
       AND m.status='active'
       AND counting_private.is_my_countflow_account_active()
       AND (NOT counting_private.is_supervisor(i.project_id)
            OR counting_private.is_open_count_session(i.session_id))
       AND counting_private.member_can_read_location_assignment(
         i.session_id,m.id,i.location_id
       )
    )
   )
 )
);

COMMENT ON POLICY count_recount_tasks_read ON public.count_recount_tasks
IS 'Supervisor reads only recount tasks whose owning session is open; Owner and non-Supervisor reconciliation/control scope is preserved.';
COMMENT ON POLICY count_evidence_read ON storage.objects
IS 'Supervisor evidence image reads use the same D3 open project-session scope as count_entry_images; Owner retains full historical access.';
COMMENT ON POLICY shelf_images_counter_read ON storage.objects
IS 'Supervisor shelf-image reads use D3 open project-session scope; Owner and non-Supervisor auditor/counter rules remain separate.';

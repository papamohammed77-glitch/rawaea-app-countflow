-- Align shelf-image metadata and Storage policies with hierarchical assignment scope.
-- Parent assignments cover descendant shelves; historical reads remain available for completed sessions.

DROP POLICY IF EXISTS count_shelf_images_insert ON public.count_shelf_images;
CREATE POLICY count_shelf_images_insert
ON public.count_shelf_images
FOR INSERT TO authenticated
WITH CHECK (
  created_by=(SELECT auth.uid())
  AND storage_path=project_id::text||'/'||session_id::text||'/'||member_id::text||'/'||
      location_id::text||'/'||split_part(storage_path,'/',5)
  AND EXISTS (
    SELECT 1
    FROM public.count_members m
    JOIN public.count_sessions s ON s.id=count_shelf_images.session_id AND s.project_id=m.project_id
    JOIN public.count_devices d ON d.project_id=m.project_id AND d.member_id=m.id AND d.status='active'
    WHERE m.id=count_shelf_images.member_id
      AND m.project_id=count_shelf_images.project_id
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND counting_private.is_my_countflow_account_active()
      AND counting_private.has_project_permission(m.project_id,'app.counter.access')
      AND counting_private.has_project_permission(m.project_id,'count.entry.create')
      AND s.status='active'
      AND counting_private.member_has_location_assignment(s.id,m.id,count_shelf_images.location_id)
  )
);

DROP POLICY IF EXISTS count_shelf_images_read ON public.count_shelf_images;
CREATE POLICY count_shelf_images_read
ON public.count_shelf_images
FOR SELECT TO authenticated
USING (
  counting_private.is_platform_owner()
  OR counting_private.is_supervisor(project_id)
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

DROP POLICY IF EXISTS shelf_images_counter_upload ON storage.objects;
CREATE POLICY shelf_images_counter_upload
ON storage.objects
FOR INSERT TO authenticated
WITH CHECK (
  bucket_id='shelf-images'
  AND cardinality(storage.foldername(name))=4
  AND (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
  AND (storage.foldername(name))[2] ~* '^[0-9a-f-]{36}$'
  AND (storage.foldername(name))[3] ~* '^[0-9a-f-]{36}$'
  AND (storage.foldername(name))[4] ~* '^[0-9a-f-]{36}$'
  AND split_part(name,'/',5) ~ '^shelf-[0-9]{13}-[0-9a-f-]{36}\.(jpg|png|webp)$'
  AND (metadata->>'mimetype')=ANY(ARRAY['image/jpeg','image/png','image/webp'])
  AND EXISTS (
    SELECT 1
    FROM public.count_members m
    JOIN public.count_sessions s ON s.id=((storage.foldername(objects.name))[2])::uuid AND s.project_id=m.project_id
    JOIN public.count_locations l ON l.id=((storage.foldername(objects.name))[4])::uuid AND l.project_id=m.project_id
    JOIN public.count_devices d ON d.project_id=m.project_id AND d.member_id=m.id AND d.status='active'
    WHERE m.id=((storage.foldername(objects.name))[3])::uuid
      AND m.project_id=((storage.foldername(objects.name))[1])::uuid
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND counting_private.is_my_countflow_account_active()
      AND counting_private.has_project_permission(m.project_id,'app.counter.access')
      AND counting_private.has_project_permission(m.project_id,'count.entry.create')
      AND s.status='active'
      AND counting_private.member_has_location_assignment(s.id,m.id,l.id)
  )
);

DROP POLICY IF EXISTS shelf_images_counter_read ON storage.objects;
CREATE POLICY shelf_images_counter_read
ON storage.objects
FOR SELECT TO authenticated
USING (
  bucket_id='shelf-images'
  AND cardinality(storage.foldername(name))=4
  AND split_part(name,'/',5) ~ '^shelf-[0-9]{13}-[0-9a-f-]{36}\.(jpg|png|webp)$'
  AND EXISTS (
    SELECT 1 FROM public.count_shelf_images i
    WHERE i.storage_path=objects.name
      AND (
        counting_private.is_platform_owner()
        OR counting_private.is_supervisor(i.project_id)
        OR counting_private.is_auditor(i.project_id)
        OR EXISTS (
          SELECT 1 FROM public.count_members m
          WHERE m.id=i.member_id
            AND m.project_id=i.project_id
            AND m.user_id=(SELECT auth.uid())
            AND m.status='active'
            AND counting_private.is_my_countflow_account_active()
            AND counting_private.member_can_read_location_assignment(i.session_id,m.id,i.location_id)
        )
      )
  )
);

DROP POLICY IF EXISTS count_evidence_insert ON storage.objects;
CREATE POLICY count_evidence_insert
ON storage.objects
FOR INSERT TO authenticated
WITH CHECK (
  bucket_id='counting-evidence'
  AND cardinality(storage.foldername(name))=3
  AND (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
  AND (storage.foldername(name))[2] ~* '^[0-9a-f-]{36}$'
  AND (storage.foldername(name))[3] ~* '^[0-9a-f-]{36}$'
  AND (
    counting_private.is_supervisor(((storage.foldername(name))[1])::uuid)
    OR EXISTS (
      SELECT 1
      FROM public.count_entries e
      JOIN public.count_members m ON m.id=e.member_id AND m.project_id=e.project_id
      WHERE e.id=((storage.foldername(objects.name))[3])::uuid
        AND e.session_id=((storage.foldername(objects.name))[2])::uuid
        AND e.project_id=((storage.foldername(objects.name))[1])::uuid
        AND m.user_id=(SELECT auth.uid())
        AND m.status='active'
        AND counting_private.member_has_location_assignment(e.session_id,m.id,e.location_id)
    )
  )
);

DROP POLICY IF EXISTS count_evidence_read ON storage.objects;
CREATE POLICY count_evidence_read
ON storage.objects
FOR SELECT TO authenticated
USING (
  bucket_id='counting-evidence'
  AND cardinality(storage.foldername(name))=3
  AND (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
  AND (storage.foldername(name))[2] ~* '^[0-9a-f-]{36}$'
  AND (storage.foldername(name))[3] ~* '^[0-9a-f-]{36}$'
  AND (
    counting_private.is_platform_owner()
    OR (
      EXISTS (
        SELECT 1 FROM public.count_entry_images i
        WHERE i.storage_path=objects.name
          AND i.project_id=((storage.foldername(objects.name))[1])::uuid
          AND NOT counting_private.is_platform_owner_actor(i.uploaded_by)
      )
      AND (
        counting_private.is_supervisor(((storage.foldername(name))[1])::uuid)
        OR counting_private.is_auditor(((storage.foldername(name))[1])::uuid)
        OR EXISTS (
          SELECT 1
          FROM public.count_entries e
          JOIN public.count_members m ON m.id=e.member_id AND m.project_id=e.project_id
          WHERE e.id=((storage.foldername(objects.name))[3])::uuid
            AND e.session_id=((storage.foldername(objects.name))[2])::uuid
            AND e.project_id=((storage.foldername(objects.name))[1])::uuid
            AND m.user_id=(SELECT auth.uid())
            AND m.status='active'
            AND counting_private.member_can_read_location_assignment(e.session_id,m.id,e.location_id)
        )
      )
    )
  )
);

COMMENT ON POLICY count_shelf_images_insert ON public.count_shelf_images
  IS 'Shelf image metadata is accepted only for an assigned descendant shelf with an active device and counter permission.';
COMMENT ON POLICY count_shelf_images_read ON public.count_shelf_images
  IS 'Shelf image history is scoped to the assigned subtree and remains readable for completed sessions by done assignments.';
COMMENT ON POLICY shelf_images_counter_upload ON storage.objects
  IS 'Shelf image uploads use the hierarchical assignment predicate; parent assignments can upload to descendant shelves only.';
COMMENT ON POLICY shelf_images_counter_read ON storage.objects
  IS 'Shelf image reads use historical assignment visibility, including completed sessions, while excluding sibling scopes.';
COMMENT ON POLICY count_evidence_insert ON storage.objects
  IS 'Evidence object uploads are restricted to the counter own active assigned-location subtree or authorized supervisors.';
COMMENT ON POLICY count_evidence_read ON storage.objects
  IS 'Evidence objects remain visible only when metadata and assigned count-entry scope authorize the current counter, owner, supervisor or auditor.';

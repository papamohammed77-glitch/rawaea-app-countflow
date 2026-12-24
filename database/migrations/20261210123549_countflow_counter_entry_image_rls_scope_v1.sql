-- Restrict counter entry and evidence visibility to each user's assigned location subtree.
-- Owner, supervisor and auditor oversight remains available.

DROP POLICY IF EXISTS count_entries_read ON public.count_entries;
CREATE POLICY count_entries_read
ON public.count_entries
FOR SELECT
TO authenticated
USING (
  counting_private.is_platform_owner()
  OR EXISTS (
    SELECT 1
    FROM public.count_members m
    WHERE m.id=count_entries.member_id
      AND m.project_id=count_entries.project_id
      AND NOT counting_private.is_platform_owner_actor(m.user_id)
      AND (
        counting_private.is_supervisor(count_entries.project_id)
        OR counting_private.is_auditor(count_entries.project_id)
        OR (
          m.user_id=(SELECT auth.uid())
          AND m.status='active'
          AND counting_private.member_can_read_location_assignment(
            count_entries.session_id,m.id,count_entries.location_id
          )
        )
      )
  )
);

DROP POLICY IF EXISTS count_entry_images_insert ON public.count_entry_images;
CREATE POLICY count_entry_images_insert
ON public.count_entry_images
FOR INSERT
TO authenticated
WITH CHECK (
  uploaded_by=(SELECT auth.uid())
  AND EXISTS (
    SELECT 1
    FROM public.count_entries e
    JOIN public.count_members m
      ON m.id=e.member_id AND m.project_id=e.project_id
    WHERE e.id=count_entry_images.entry_id
      AND e.project_id=count_entry_images.project_id
      AND m.user_id=(SELECT auth.uid())
      AND m.status='active'
      AND counting_private.member_has_location_assignment(e.session_id,m.id,e.location_id)
  )
);

DROP POLICY IF EXISTS count_entry_images_read ON public.count_entry_images;
CREATE POLICY count_entry_images_read
ON public.count_entry_images
FOR SELECT
TO authenticated
USING (
  counting_private.is_platform_owner()
  OR (
    NOT counting_private.is_platform_owner_actor(uploaded_by)
    AND (
      (
        uploaded_by=(SELECT auth.uid())
        AND EXISTS (
          SELECT 1
          FROM public.count_entries e
          JOIN public.count_members m
            ON m.id=e.member_id AND m.project_id=e.project_id
          WHERE e.id=count_entry_images.entry_id
            AND e.project_id=count_entry_images.project_id
            AND m.user_id=(SELECT auth.uid())
            AND m.status='active'
            AND counting_private.member_can_read_location_assignment(e.session_id,m.id,e.location_id)
        )
      )
      OR counting_private.is_supervisor(project_id)
      OR counting_private.is_auditor(project_id)
    )
  )
);

COMMENT ON POLICY count_entries_read ON public.count_entries
  IS 'A counter can read only their own entries within assigned location subtrees; owner/supervisor/auditor oversight is preserved.';
COMMENT ON POLICY count_entry_images_insert ON public.count_entry_images
  IS 'A counter can attach evidence only to their own count entry within an active assigned location subtree.';
COMMENT ON POLICY count_entry_images_read ON public.count_entry_images
  IS 'Counter evidence reads are scoped to the uploader own assigned entries; supervisor/auditor/owner oversight is preserved.';

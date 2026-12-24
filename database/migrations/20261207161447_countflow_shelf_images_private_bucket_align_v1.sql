-- LVE-844: align shelf image storage with the private-media security contract.
-- The original MVP migration created a public bucket; the deployed bucket is already private.
-- This idempotent migration makes fresh and existing environments converge on private delivery.
UPDATE storage.buckets
SET public=false
WHERE id='shelf-images' AND public IS DISTINCT FROM false;

DO $verify$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM storage.buckets WHERE id='shelf-images' AND public=false) THEN
    RAISE EXCEPTION 'SHELF_IMAGES_BUCKET_MUST_BE_PRIVATE';
  END IF;
END;
$verify$;

COMMENT ON TABLE public.count_shelf_images IS
  'CountFlow private shelf-photo register. Each row links a private Storage object to its project, session, counter membership and authorized location.';

COMMENT ON POLICY shelf_images_counter_upload ON storage.objects IS
  'Only an active counter may upload a private shelf photo to its own active session and assigned location; object names are project/session/member/location scoped.';

-- G16-A-FIX-4 D3: block creation of new shelf-photo metadata and object uploads.
-- Historic rows, SELECT policies, the private bucket, and existing objects are retained.
DROP POLICY IF EXISTS count_shelf_images_insert ON public.count_shelf_images;
DROP POLICY IF EXISTS shelf_images_counter_upload ON storage.objects;

DO $verify_d3_policy_close$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public' AND tablename='count_shelf_images'
      AND policyname='count_shelf_images_insert'
  ) THEN
    RAISE EXCEPTION 'D3_COUNT_SHELF_IMAGES_INSERT_POLICY_REMAINS';
  END IF;
  IF EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='storage' AND tablename='objects'
      AND policyname='shelf_images_counter_upload'
  ) THEN
    RAISE EXCEPTION 'D3_SHELF_IMAGES_STORAGE_UPLOAD_POLICY_REMAINS';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public' AND tablename='count_shelf_images'
      AND policyname='count_shelf_images_read' AND cmd='SELECT'
  ) THEN
    RAISE EXCEPTION 'D3_HISTORIC_SHELF_IMAGE_SELECT_POLICY_MISSING';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='storage' AND tablename='objects'
      AND policyname='shelf_images_counter_read' AND cmd='SELECT'
  ) THEN
    RAISE EXCEPTION 'D3_HISTORIC_SHELF_STORAGE_SELECT_POLICY_MISSING';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM storage.buckets WHERE id='shelf-images' AND public IS FALSE) THEN
    RAISE EXCEPTION 'D3_PRIVATE_SHELF_IMAGES_BUCKET_MISSING';
  END IF;
END;
$verify_d3_policy_close$;


-- G10-FIX: project-scoped SHA checksum idempotency for CountFlow import batches.
-- Failed/cancelled batches release the checksum so an explicit retry can start.
CREATE UNIQUE INDEX IF NOT EXISTS count_import_batches_project_checksum_live_uq
ON public.count_import_batches(project_id, (btrim(source_checksum)))
WHERE source_checksum IS NOT NULL
  AND btrim(source_checksum) <> ''
  AND status NOT IN ('failed','cancelled');

CREATE OR REPLACE FUNCTION counting_private.count_create_import_batch_impl(
  p_project_id uuid,
  p_session_id uuid,
  p_source_name text,
  p_source_format text DEFAULT 'csv'::text,
  p_source_checksum text DEFAULT NULL::text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_id uuid;
  v_status text;
  v_checksum text := nullif(btrim(p_source_checksum),'');
BEGIN
  IF NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'SUPERVISOR_REQUIRED';
  END IF;
  IF p_project_id IS NULL THEN
    RAISE EXCEPTION 'PROJECT_REQUIRED';
  END IF;
  IF nullif(btrim(p_source_name),'') IS NULL
     OR p_source_format NOT IN ('csv','xlsx','json') THEN
    RAISE EXCEPTION 'INVALID_IMPORT_METADATA';
  END IF;
  IF p_session_id IS NOT NULL AND NOT EXISTS(
    SELECT 1 FROM public.count_sessions s
    WHERE s.id=p_session_id AND s.project_id=p_project_id
      AND s.status IN ('planned','active','paused','review')
  ) THEN
    RAISE EXCEPTION 'INVALID_IMPORT_SESSION';
  END IF;

  IF v_checksum IS NOT NULL THEN
    -- Serialize concurrent uploads of the same content within one project.
    PERFORM pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended(p_project_id::text||':'||v_checksum,0)
    );

    SELECT b.id,b.status
      INTO v_id,v_status
    FROM public.count_import_batches b
    WHERE b.project_id=p_project_id
      AND btrim(b.source_checksum)=v_checksum
      AND b.status NOT IN ('failed','cancelled')
    ORDER BY b.created_at DESC
    LIMIT 1
    FOR UPDATE;

    IF v_id IS NOT NULL THEN
      IF v_status='committed' THEN
        RETURN v_id;
      END IF;
      RAISE EXCEPTION USING
        ERRCODE='23505',
        MESSAGE='DUPLICATE_IMPORT_BATCH',
        DETAIL='A batch with this checksum is already in a non-terminal state.';
    END IF;
  END IF;

  INSERT INTO public.count_import_batches(
    project_id,imported_by,source_name,row_count,accepted_count,rejected_count,
    status,error_report,session_id,source_format,source_checksum
  ) VALUES(
    p_project_id,(SELECT auth.uid()),btrim(p_source_name),0,0,0,
    'uploading','{}'::jsonb,p_session_id,p_source_format,v_checksum
  ) RETURNING id INTO v_id;

  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
  VALUES(
    p_project_id,(SELECT auth.uid()),'import.created','import_batch',v_id,
    jsonb_build_object(
      'source_name',p_source_name,
      'source_format',p_source_format,
      'session_id',p_session_id,
      'source_checksum',v_checksum
    )
  );
  RETURN v_id;
END;
$function$;

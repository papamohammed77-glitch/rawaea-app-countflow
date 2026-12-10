-- Serialize overlapping member-scope checks so concurrent inserts cannot race.
CREATE OR REPLACE FUNCTION counting_private.guard_count_assignment_no_overlap()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE v_project_id uuid;
BEGIN
  IF NEW.status NOT IN ('assigned','active') THEN RETURN NEW; END IF;
  SELECT s.project_id INTO v_project_id
  FROM public.count_sessions s WHERE s.id=NEW.session_id;
  IF v_project_id IS NULL THEN RAISE EXCEPTION 'COUNT_ASSIGNMENT_SESSION_NOT_FOUND'; END IF;

  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(NEW.session_id::text||':'||NEW.member_id::text,0)
  );

  IF EXISTS(
    SELECT 1 FROM public.count_assignments existing
    WHERE existing.session_id=NEW.session_id
      AND existing.member_id=NEW.member_id
      AND existing.id IS DISTINCT FROM NEW.id
      AND existing.status IN ('assigned','active','paused','done')
      AND (
        NEW.location_id IS NULL OR existing.location_id IS NULL
        OR counting_private.is_location_descendant_or_self(NEW.location_id,existing.location_id,v_project_id)
        OR counting_private.is_location_descendant_or_self(existing.location_id,NEW.location_id,v_project_id)
      )
  ) THEN
    RAISE EXCEPTION 'COUNT_ASSIGNMENT_SCOPE_OVERLAP' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION counting_private.guard_count_assignment_no_overlap()
  FROM PUBLIC,anon,authenticated,service_role;

-- Keep both Counter correction RPC signatures aligned with the four open operation states.
-- This preserves every other validation and locking/idempotency rule in the live functions.
DO $g19c2afix$
DECLARE
  v_signature regprocedure;
  v_definition text;
  v_old text := $old$IF NOT FOUND OR v_session.status <> 'active' THEN
    RAISE EXCEPTION 'SESSION_NOT_ACTIVE';
  END IF;$old$;
  v_new text := $new$IF NOT FOUND THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;
  IF v_session.status='completed' THEN
    RAISE EXCEPTION 'SESSION_COMPLETED';
  END IF;
  IF v_session.status='cancelled' THEN
    RAISE EXCEPTION 'SESSION_CANCELLED';
  END IF;
  IF v_session.status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_COUNTABLE';
  END IF;$new$;
BEGIN
  FOREACH v_signature IN ARRAY ARRAY[
    'public.count_record_correction_entry(uuid,uuid,uuid,numeric,text,uuid,text)'::regprocedure,
    'public.count_record_correction_entry(uuid,uuid,uuid,numeric,text,uuid,text,numeric,text)'::regprocedure
  ]
  LOOP
    v_definition:=pg_get_functiondef(v_signature);
    IF position(v_old IN v_definition)=0 THEN
      RAISE EXCEPTION 'G19C2AFIX_CORRECTION_ACTIVE_GATE_PATTERN_NOT_FOUND: %',v_signature;
    END IF;
    IF length(v_definition)-length(replace(v_definition,v_old,''))<>length(v_old) THEN
      RAISE EXCEPTION 'G19C2AFIX_CORRECTION_ACTIVE_GATE_PATTERN_AMBIGUOUS: %',v_signature;
    END IF;
    v_definition:=replace(v_definition,v_old,v_new);
    EXECUTE v_definition;
  END LOOP;
END
$g19c2afix$;

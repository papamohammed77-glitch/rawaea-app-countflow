-- G19C-2A-FIX P2 follow-up: make unknown item counting obey the same
-- open-state contract as known items without broadening any assignment checks.
DO $migration$
DECLARE
  v_rpc text;
  v_guard text;
  v_old text;
BEGIN
  SELECT pg_get_functiondef(
    'public.count_record_unknown_entry(uuid,uuid,uuid,uuid,uuid,numeric,text,text,text,text,text,text,text)'::regprocedure
  ) INTO v_rpc;
  v_old := '  SELECT * INTO v_session' || chr(10) ||
           '  FROM public.count_sessions s' || chr(10) ||
           '  WHERE s.id=p_session_id AND s.status=''active'';' || chr(10) ||
           '  IF NOT FOUND THEN RAISE EXCEPTION ''SESSION_NOT_ACTIVE_OR_NOT_FOUND''; END IF;';
  IF position(v_old IN v_rpc)=0 THEN
    RAISE EXCEPTION 'G19C2AFIX_UNKNOWN_RPC_STATUS_PREDICATE_NOT_FOUND';
  END IF;
  v_rpc := replace(v_rpc,v_old,
    '  SELECT * INTO v_session' || chr(10) ||
    '  FROM public.count_sessions s' || chr(10) ||
    '  WHERE s.id=p_session_id;' || chr(10) ||
    '  IF NOT FOUND THEN RAISE EXCEPTION ''SESSION_NOT_FOUND''; END IF;' || chr(10) ||
    '  IF v_session.status NOT IN (''planned'',''active'',''paused'',''review'') THEN' || chr(10) ||
    '    IF v_session.status=''completed'' THEN RAISE EXCEPTION ''SESSION_COMPLETED''; END IF;' || chr(10) ||
    '    IF v_session.status=''cancelled'' THEN RAISE EXCEPTION ''SESSION_CANCELLED''; END IF;' || chr(10) ||
    '    RAISE EXCEPTION ''SESSION_NOT_COUNTABLE'';' || chr(10) ||
    '  END IF;'
  );
  EXECUTE v_rpc;

  SELECT pg_get_functiondef(
    'counting_private.guard_unknown_count_entry_scope()'::regprocedure
  ) INTO v_guard;
  v_old := '  SELECT * INTO v_session FROM public.count_sessions s' || chr(10) ||
           '  WHERE s.id=NEW.session_id AND s.project_id=NEW.project_id AND s.status=''active'';';
  IF position(v_old IN v_guard)=0 THEN
    RAISE EXCEPTION 'G19C2AFIX_UNKNOWN_SCOPE_STATUS_PREDICATE_NOT_FOUND';
  END IF;
  v_guard := replace(v_guard,v_old,
    '  SELECT * INTO v_session FROM public.count_sessions s' || chr(10) ||
    '  WHERE s.id=NEW.session_id AND s.project_id=NEW.project_id' || chr(10) ||
    '    AND s.status IN (''planned'',''active'',''paused'',''review'');'
  );
  v_guard := replace(v_guard,'SESSION_NOT_ACTIVE_OR_PROJECT_MISMATCH','SESSION_NOT_COUNTABLE_OR_PROJECT_MISMATCH');
  EXECUTE v_guard;
END
$migration$;

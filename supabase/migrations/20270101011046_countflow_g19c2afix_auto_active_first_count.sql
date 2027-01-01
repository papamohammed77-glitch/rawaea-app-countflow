-- G19C-2A-FIX P3: first successfully inserted count activates planned session.
CREATE OR REPLACE FUNCTION counting_private.auto_activate_session_after_first_count()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
  IF NEW.entry_kind IS DISTINCT FROM 'count' THEN
    RETURN NEW;
  END IF;
  UPDATE public.count_sessions
  SET status='active'
  WHERE id=NEW.session_id
    AND project_id=NEW.project_id
    AND status='planned';
  RETURN NEW;
END;
$function$;
REVOKE ALL ON FUNCTION counting_private.auto_activate_session_after_first_count() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS count_entries_auto_activate_session_after_first_count ON public.count_entries;
CREATE TRIGGER count_entries_auto_activate_session_after_first_count
AFTER INSERT ON public.count_entries
FOR EACH ROW
WHEN (NEW.entry_kind='count')
EXECUTE FUNCTION counting_private.auto_activate_session_after_first_count();

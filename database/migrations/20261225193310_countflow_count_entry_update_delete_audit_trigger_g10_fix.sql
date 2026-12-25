
-- G10-FIX: preserve Owner ALL corrections on count_entries and audit every mutation.
CREATE OR REPLACE FUNCTION counting_private.audit_count_entry_mutation()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_entry_id uuid;
  v_action text;
  v_before jsonb;
  v_after jsonb;
BEGIN
  IF TG_OP='UPDATE' THEN
    IF OLD IS NOT DISTINCT FROM NEW THEN
      RETURN NEW;
    END IF;
    v_project_id:=OLD.project_id;
    v_entry_id:=OLD.id;
    v_action:='entry.updated';
    v_before:=to_jsonb(OLD);
    v_after:=to_jsonb(NEW);
  ELSIF TG_OP='DELETE' THEN
    v_project_id:=OLD.project_id;
    v_entry_id:=OLD.id;
    v_action:='entry.deleted';
    v_before:=to_jsonb(OLD);
    v_after:=NULL;
  ELSE
    RAISE EXCEPTION 'UNSUPPORTED_COUNT_ENTRY_AUDIT_OPERATION';
  END IF;

  INSERT INTO public.count_audit_log(
    project_id,actor_id,action,entity_type,entity_id,details
  )
  VALUES(
    v_project_id,
    (SELECT auth.uid()),
    v_action,
    'entry',
    v_entry_id,
    jsonb_build_object(
      'operation',TG_OP,
      'before',v_before,
      'after',v_after,
      'audit_source','count_entries_mutation_trigger'
    )
  );

  IF TG_OP='DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION counting_private.audit_count_entry_mutation()
  FROM PUBLIC, anon, authenticated, service_role;

DROP TRIGGER IF EXISTS count_entries_audit_update_delete ON public.count_entries;
CREATE TRIGGER count_entries_audit_update_delete
AFTER UPDATE OR DELETE ON public.count_entries
FOR EACH ROW
EXECUTE FUNCTION counting_private.audit_count_entry_mutation();

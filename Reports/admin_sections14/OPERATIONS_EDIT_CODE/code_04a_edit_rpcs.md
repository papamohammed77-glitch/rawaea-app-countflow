# RPC — basic operation fields

## public.count_update_operation_v1
Signature: `public.count_update_operation_v1(p_session_id uuid, p_name text, p_branch_id uuid, p_client_id uuid, p_start_date date, p_notes text) → SETOF count_sessions`
Security definer: `false` (pg_proc.prosecdef)
Source: read-only pg_get_functiondef from Supabase staging hfzznsiprnwkpayskzhu.

```sql
CREATE OR REPLACE FUNCTION public.count_update_operation_v1(p_session_id uuid, p_name text, p_branch_id uuid, p_client_id uuid, p_start_date date, p_notes text)
 RETURNS SETOF count_sessions
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions%ROWTYPE;
  v_client_id uuid;
  v_timezone text;
  v_local_time time;
  v_new_start timestamptz;
BEGIN
  IF NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED';
  END IF;
  IF p_session_id IS NULL OR p_client_id IS NULL OR p_branch_id IS NULL OR p_start_date IS NULL THEN
    RAISE EXCEPTION 'REQUIRED_OPERATION_FIELDS_MISSING';
  END IF;
  IF nullif(btrim(p_name),'') IS NULL OR length(btrim(p_name))>160 THEN
    RAISE EXCEPTION 'INVALID_OPERATION_NAME';
  END IF;
  IF p_notes IS NOT NULL AND length(p_notes)>2000 THEN
    RAISE EXCEPTION 'OPERATION_NOTES_TOO_LONG';
  END IF;

  SELECT s.*
    INTO v_session
    FROM public.count_sessions s
   WHERE s.id=p_session_id
   FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND_OR_NOT_VISIBLE';
  END IF;

  SELECT p.client_id
    INTO v_client_id
    FROM public.count_projects p
   WHERE p.id=v_session.project_id;
  IF v_client_id IS DISTINCT FROM p_client_id THEN
    RAISE EXCEPTION 'CLIENT_WORKSPACE_IS_IMMUTABLE';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.count_locations l
     WHERE l.id=p_branch_id
       AND l.project_id=v_session.project_id
       AND l.location_type='branch'
  ) THEN
    RAISE EXCEPTION 'BRANCH_NOT_IN_SESSION_PROJECT';
  END IF;

  v_timezone := coalesce(nullif(v_session.schedule_timezone,''),'Africa/Cairo');
  v_local_time := CASE WHEN v_session.planned_start_at IS NULL
                       THEN time '00:00'
                       ELSE (v_session.planned_start_at AT TIME ZONE v_timezone)::time
                  END;
  v_new_start := (p_start_date::timestamp + v_local_time) AT TIME ZONE v_timezone;

  IF v_session.status IN ('completed','cancelled') THEN
    RAISE EXCEPTION 'CLOSED_OPERATION_IS_READ_ONLY';
  END IF;

  IF v_session.status <> 'planned' THEN
    IF p_branch_id IS DISTINCT FROM v_session.branch_location_id
       OR (v_session.planned_start_at AT TIME ZONE v_timezone)::date IS DISTINCT FROM p_start_date THEN
      RAISE EXCEPTION 'BRANCH_AND_START_DATE_LOCKED_AFTER_COUNTING_STARTS';
    END IF;
  ELSE
    IF v_session.planned_end_at IS NOT NULL AND v_session.planned_end_at<=v_new_start THEN
      RAISE EXCEPTION 'START_DATE_MUST_PRECEDE_PLANNED_END';
    END IF;
  END IF;

  UPDATE public.count_sessions s
     SET name=btrim(p_name),
         branch_location_id=CASE WHEN v_session.status='planned' THEN p_branch_id ELSE s.branch_location_id END,
         planned_start_at=CASE WHEN v_session.status='planned' THEN v_new_start ELSE s.planned_start_at END,
         instructions=nullif(btrim(p_notes),''),
         updated_at=now()
   WHERE s.id=p_session_id
  RETURNING s.* INTO v_session;

  RETURN NEXT v_session;
END;
$function$

```

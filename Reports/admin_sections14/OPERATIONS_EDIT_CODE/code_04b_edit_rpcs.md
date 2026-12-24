# RPC — advanced operation settings

## public.count_update_operation_settings_v1
Signature: `public.count_update_operation_settings_v1(p_session_id uuid, p_site_location_id uuid, p_operation_code text, p_operation_type text, p_planned_end_at timestamp with time zone, p_timezone text, p_priority smallint, p_counting_mode text, p_show_expected_quantity boolean, p_capture_images boolean, p_require_images boolean, p_allow_unknown_products boolean) → SETOF count_sessions`
Security definer: `false` (pg_proc.prosecdef)
Source: read-only pg_get_functiondef from Supabase staging hfzznsiprnwkpayskzhu.

```sql
CREATE OR REPLACE FUNCTION public.count_update_operation_settings_v1(p_session_id uuid, p_site_location_id uuid, p_operation_code text, p_operation_type text, p_planned_end_at timestamp with time zone, p_timezone text, p_priority smallint, p_counting_mode text, p_show_expected_quantity boolean, p_capture_images boolean, p_require_images boolean, p_allow_unknown_products boolean)
 RETURNS SETOF count_sessions
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions%ROWTYPE;
  v_timezone text;
  v_site_valid boolean := false;
BEGIN
  IF NOT counting_private.is_platform_owner() THEN
    RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED';
  END IF;
  IF p_session_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_ID_REQUIRED';
  END IF;

  SELECT s.* INTO v_session
    FROM public.count_sessions s
   WHERE s.id=p_session_id
   FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND_OR_NOT_VISIBLE';
  END IF;
  IF v_session.status<>'planned' THEN
    RAISE EXCEPTION 'OPERATION_SETTINGS_LOCKED_AFTER_COUNTING_STARTS';
  END IF;

  IF p_operation_type IS NULL OR p_operation_type NOT IN ('unclassified','full_inventory','cycle_count','spot_check','recount','audit','other') THEN
    RAISE EXCEPTION 'INVALID_OPERATION_TYPE';
  END IF;
  IF p_counting_mode IS NULL OR p_counting_mode NOT IN ('barcode','manual','mixed') THEN
    RAISE EXCEPTION 'INVALID_COUNTING_MODE';
  END IF;
  IF p_priority IS NULL OR p_priority NOT BETWEEN 1 AND 5 THEN
    RAISE EXCEPTION 'INVALID_OPERATION_PRIORITY';
  END IF;
  IF p_show_expected_quantity IS NULL OR p_capture_images IS NULL
     OR p_require_images IS NULL OR p_allow_unknown_products IS NULL THEN
    RAISE EXCEPTION 'OPERATION_BOOLEAN_SETTING_REQUIRED';
  END IF;
  IF p_require_images AND NOT p_capture_images THEN
    RAISE EXCEPTION 'REQUIRED_IMAGES_MUST_BE_ENABLED';
  END IF;

  v_timezone := nullif(btrim(p_timezone),'');
  IF v_timezone IS NULL OR NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_timezone_names z WHERE z.name=v_timezone
  ) THEN
    RAISE EXCEPTION 'INVALID_OPERATION_TIMEZONE';
  END IF;

  IF p_operation_code IS NOT NULL AND
     upper(btrim(p_operation_code)) !~ '^[A-Z0-9_-]{2,40}$' THEN
    RAISE EXCEPTION 'INVALID_OPERATION_CODE';
  END IF;

  IF p_planned_end_at IS NOT NULL
     AND v_session.planned_start_at IS NOT NULL
     AND p_planned_end_at<=v_session.planned_start_at THEN
    RAISE EXCEPTION 'PLANNED_END_MUST_FOLLOW_START';
  END IF;

  IF p_site_location_id IS NOT NULL THEN
    WITH RECURSIVE branch_tree(id,parent_id) AS (
      SELECT l.id,l.parent_id
        FROM public.count_locations l
       WHERE l.id=v_session.branch_location_id
         AND l.project_id=v_session.project_id
      UNION ALL
      SELECT child.id,child.parent_id
        FROM public.count_locations child
        JOIN branch_tree parent ON child.parent_id=parent.id
       WHERE child.project_id=v_session.project_id
    )
    SELECT EXISTS (SELECT 1 FROM branch_tree WHERE id=p_site_location_id)
      INTO v_site_valid;
    IF NOT v_site_valid THEN
      RAISE EXCEPTION 'SITE_LOCATION_OUTSIDE_OPERATION_BRANCH';
    END IF;
  END IF;

  UPDATE public.count_sessions s
     SET site_location_id=p_site_location_id,
         operation_code=nullif(upper(btrim(p_operation_code)),''),
         operation_type=p_operation_type,
         planned_end_at=p_planned_end_at,
         schedule_timezone=v_timezone,
         priority=p_priority,
         counting_mode=p_counting_mode,
         show_expected_quantity=p_show_expected_quantity,
         capture_images=p_capture_images,
         require_images=p_require_images,
         allow_unknown_products=p_allow_unknown_products,
         updated_at=now()
   WHERE s.id=p_session_id
  RETURNING s.* INTO v_session;

  RETURN NEXT v_session;
END;
$function$

```

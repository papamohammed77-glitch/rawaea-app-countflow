-- CountFlow trigger-based unknown count entry contract.
-- Applied to rawaea-staging as live migrations:
-- 20261211021057 countflow_trigger_based_unknown_count_entries_v1
-- 20261211021254 countflow_unknown_entry_rls_scope_correction_v1
-- This idempotent consolidated snapshot records the final state after both live migrations.
-- It intentionally does not create tables, disable RLS, or alter the legacy pending-intake ledgers.
BEGIN;

ALTER TABLE public.count_entries
  ALTER COLUMN product_id DROP NOT NULL,
  ALTER COLUMN location_id DROP NOT NULL;

ALTER TABLE public.count_entries
  ADD COLUMN IF NOT EXISTS raw_barcode text,
  ADD COLUMN IF NOT EXISTS raw_shelf_barcode text,
  ADD COLUMN IF NOT EXISTS raw_branch_barcode text,
  ADD COLUMN IF NOT EXISTS branch_location_id uuid;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid='public.count_entries'::regclass
      AND conname='count_entries_branch_location_id_fkey'
  ) THEN
    ALTER TABLE public.count_entries
      ADD CONSTRAINT count_entries_branch_location_id_fkey
      FOREIGN KEY (branch_location_id) REFERENCES public.count_locations(id);
  END IF;
END;
$$;

CREATE INDEX IF NOT EXISTS count_entries_project_raw_barcode_pending_idx
  ON public.count_entries(project_id, lower(btrim(raw_barcode)))
  WHERE product_id IS NULL AND raw_barcode IS NOT NULL;
CREATE INDEX IF NOT EXISTS count_entries_project_raw_shelf_pending_idx
  ON public.count_entries(project_id, lower(btrim(raw_shelf_barcode)))
  WHERE location_id IS NULL AND raw_shelf_barcode IS NOT NULL;
CREATE INDEX IF NOT EXISTS count_entries_project_raw_branch_pending_idx
  ON public.count_entries(project_id, lower(btrim(raw_branch_barcode)))
  WHERE branch_location_id IS NULL AND raw_branch_barcode IS NOT NULL;

CREATE OR REPLACE FUNCTION counting_private.can_insert_count_entry(p_project_id uuid, p_session_id uuid, p_product_id uuid, p_location_id uuid, p_member_id uuid, p_client_event_id uuid, p_quantity numeric, p_unit text, p_device_id text, p_counted_at timestamp with time zone, p_revision integer, p_count_round smallint, p_entry_kind text, p_correction_action text, p_correction_target_quantity numeric, p_supersedes_id uuid, p_recount_task_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND p_entry_kind='count'
    AND p_correction_action IS NULL
    AND p_correction_target_quantity IS NULL
    AND p_quantity IS NOT NULL AND p_quantity>=0 AND p_quantity<=999999999
    AND p_client_event_id IS NOT NULL AND nullif(btrim(p_device_id),'') IS NOT NULL
    AND p_counted_at >= now()-interval '5 minutes'
    AND p_counted_at <= now()+interval '1 minute'
    AND p_revision=1 AND p_count_round=1
    AND p_supersedes_id IS NULL AND p_recount_task_id IS NULL
    AND counting_private.has_project_permission(p_project_id,'count.entry.create')
    AND EXISTS (SELECT 1 FROM public.count_sessions s
      WHERE s.id=p_session_id AND s.project_id=p_project_id AND s.status='active')
    AND EXISTS (SELECT 1 FROM public.count_members m
      WHERE m.id=p_member_id AND m.project_id=p_project_id
        AND m.user_id=(SELECT auth.uid()) AND m.status='active'
        AND counting_private.is_my_countflow_account_active())
    AND EXISTS (SELECT 1 FROM public.count_devices d
      WHERE d.project_id=p_project_id AND d.member_id=p_member_id
        AND d.device_id=p_device_id AND d.status='active')
    AND (
      (p_location_id IS NOT NULL
        AND EXISTS (SELECT 1 FROM public.count_locations l
          WHERE l.id=p_location_id AND l.project_id=p_project_id)
        AND counting_private.member_has_location_assignment(p_session_id,p_member_id,p_location_id))
      OR
      (p_location_id IS NULL
        AND EXISTS (SELECT 1 FROM public.count_assignments a
          WHERE a.project_id=p_project_id AND a.session_id=p_session_id
            AND a.member_id=p_member_id AND a.status IN ('assigned','active')))
    )
    AND (
      p_product_id IS NULL
      OR EXISTS (SELECT 1 FROM public.count_products p
        WHERE p.id=p_product_id AND p.project_id=p_project_id AND p.is_active
          AND (
            p.base_unit=p_unit
            OR EXISTS (SELECT 1 FROM jsonb_array_elements(
              CASE WHEN jsonb_typeof(p.units)='array' THEN p.units ELSE '[]'::jsonb END
            ) AS u(value)
            WHERE coalesce(u.value->>'name',u.value#>>'{}')=p_unit)
          ))
    );
$function$


CREATE OR REPLACE FUNCTION counting_private.can_read_count_entry(p_entry_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND (
      counting_private.is_platform_owner()
      OR EXISTS (
        SELECT 1
        FROM public.count_entries e
        JOIN public.count_members m
          ON m.id=e.member_id
         AND m.project_id=e.project_id
        WHERE e.id=p_entry_id
          AND NOT counting_private.is_platform_owner_actor(m.user_id)
          AND (
            counting_private.is_supervisor(e.project_id)
            OR counting_private.is_auditor(e.project_id)
            OR (
              m.user_id=(SELECT auth.uid())
              AND m.status='active'
              AND counting_private.member_can_read_location_assignment(
                e.session_id,m.id,e.location_id
              )
            )
          )
      )
    );
$function$


CREATE OR REPLACE FUNCTION counting_private.can_read_count_entry(p_project_id uuid, p_member_id uuid, p_session_id uuid, p_location_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND (
      counting_private.is_platform_owner()
      OR EXISTS (
        SELECT 1
        FROM public.count_members m
        WHERE m.id=p_member_id
          AND m.project_id=p_project_id
          AND NOT counting_private.is_platform_owner_actor(m.user_id)
          AND (
            counting_private.is_supervisor(p_project_id)
            OR counting_private.is_auditor(p_project_id)
            OR (
              m.user_id=(SELECT auth.uid())
              AND m.status='active'
              AND (
                (p_location_id IS NOT NULL AND
                  counting_private.member_can_read_location_assignment(
                    p_session_id,m.id,p_location_id
                  ))
                OR
                (p_location_id IS NULL AND EXISTS (
                  SELECT 1 FROM public.count_assignments a
                  JOIN public.count_sessions s
                    ON s.id=a.session_id AND s.project_id=a.project_id
                  WHERE a.project_id=p_project_id
                    AND a.session_id=p_session_id
                    AND a.member_id=m.id
                    AND (
                      (s.status IN ('active','paused','review')
                        AND a.status IN ('assigned','active','done'))
                      OR (s.status='completed' AND a.status='done')
                    )
                ))
              )
            )
          )
      )
    );
$function$


CREATE OR REPLACE FUNCTION counting_private.emit_count_entry_alerts()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  r public.count_anomaly_rules;
  v_count integer;
  v_window integer;
BEGIN
  IF NEW.product_id IS NULL OR NEW.location_id IS NULL THEN
    RETURN NEW;
  END IF;

  FOR r IN
    SELECT * FROM public.count_anomaly_rules
    WHERE project_id=NEW.project_id AND is_active
      AND rule_type IN ('quantity_above','repeat_scan_window')
    ORDER BY created_at
  LOOP
    IF r.rule_type='quantity_above' AND NEW.base_quantity>r.threshold THEN
      INSERT INTO public.count_alerts(project_id,session_id,entry_id,rule_id,alert_type,severity,title,details)
      SELECT NEW.project_id,NEW.session_id,NEW.id,r.id,r.rule_type,r.severity,
        'كمية عد غير معتادة',
        jsonb_build_object('quantity',NEW.quantity,'quantity_base',NEW.base_quantity,
          'unit',NEW.unit,'threshold_base',r.threshold,'product_id',NEW.product_id,'member_id',NEW.member_id)
      WHERE NOT EXISTS (
        SELECT 1 FROM public.count_alerts a
        WHERE a.session_id=NEW.session_id AND a.rule_id=r.id AND a.entry_id=NEW.id
          AND a.status IN ('open','acknowledged')
      );

    ELSIF r.rule_type='repeat_scan_window' THEN
      v_window:=greatest(1,least(120,coalesce(nullif(r.config->>'window_minutes','')::integer,5)));
      SELECT count(*) INTO v_count
      FROM public.count_entries e
      WHERE e.session_id=NEW.session_id AND e.member_id=NEW.member_id
        AND e.product_id=NEW.product_id AND e.location_id IS NOT DISTINCT FROM NEW.location_id
        AND e.counted_at>=now()-make_interval(mins=>v_window);

      IF v_count>r.threshold AND NOT EXISTS (
        SELECT 1 FROM public.count_alerts a
        WHERE a.session_id=NEW.session_id AND a.rule_id=r.id
          AND a.details->>'member_id'=NEW.member_id::text
          AND a.details->>'product_id'=NEW.product_id::text
          AND a.status IN ('open','acknowledged')
      ) THEN
        INSERT INTO public.count_alerts(project_id,session_id,entry_id,rule_id,alert_type,severity,title,details)
        VALUES(NEW.project_id,NEW.session_id,NEW.id,r.id,r.rule_type,r.severity,
          'تكرار مسح الصنف في فترة قصيرة',
          jsonb_build_object('member_id',NEW.member_id,'product_id',NEW.product_id,
            'location_id',NEW.location_id,'event_count',v_count,'threshold',r.threshold,
            'window_minutes',v_window));
      END IF;
    END IF;
  END LOOP;
  RETURN NEW;
END;
$function$


CREATE OR REPLACE FUNCTION counting_private.guard_count_entry_queue_barrier()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_lock_key bigint;
BEGIN
  v_lock_key := pg_catalog.hashtextextended(
    NEW.session_id::text || ':' ||
    coalesce(NEW.product_id::text,'raw-item:'||coalesce(NEW.raw_barcode,'?')) || ':' ||
    coalesce(NEW.location_id::text,'raw-shelf:'||coalesce(NEW.raw_shelf_barcode,'?')) || ':' ||
    coalesce(NEW.branch_location_id::text,'raw-branch:'||coalesce(NEW.raw_branch_barcode,'?')),
    0
  );
  PERFORM pg_catalog.pg_advisory_xact_lock(v_lock_key);

  SELECT * INTO v_session
  FROM public.count_sessions
  WHERE id = NEW.session_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;

  IF v_session.queue_barrier_action = 'approve' AND EXISTS (
    SELECT 1
    FROM public.count_presence p
    WHERE p.session_id = NEW.session_id
      AND p.member_id = NEW.member_id
      AND p.device_id = NEW.device_id
      AND p.acknowledged_lifecycle_version = v_session.sync_barrier_version
      AND (p.pending_queue_count = 0 OR p.queue_resolution = 'waived')
  ) THEN
    RAISE EXCEPTION 'SESSION_QUEUE_BARRIER_FROZEN_DEVICE';
  END IF;

  RETURN NEW;
END;
$function$


CREATE OR REPLACE FUNCTION counting_private.guard_unknown_count_entry_scope()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_session public.count_sessions; v_branch public.count_locations; v_shelf public.count_locations;
BEGIN
  IF NEW.entry_kind <> 'count' THEN RETURN NEW; END IF;
  SELECT * INTO v_session FROM public.count_sessions s
  WHERE s.id=NEW.session_id AND s.project_id=NEW.project_id AND s.status='active';
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE_OR_PROJECT_MISMATCH'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_members m
    WHERE m.id=NEW.member_id AND m.project_id=NEW.project_id
      AND m.user_id=(SELECT auth.uid()) AND m.status='active'
      AND counting_private.is_my_countflow_account_active()
      AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  ) THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_devices d
    WHERE d.project_id=NEW.project_id AND d.member_id=NEW.member_id
      AND d.device_id=NEW.device_id AND d.status='active'
  ) THEN RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED'; END IF;
  IF NEW.product_id IS NULL AND nullif(btrim(NEW.raw_barcode),'') IS NULL THEN
    RAISE EXCEPTION 'UNKNOWN_PRODUCT_RAW_BARCODE_REQUIRED';
  END IF;
  IF NEW.branch_location_id IS NOT NULL THEN
    SELECT * INTO v_branch FROM public.count_locations b
    WHERE b.id=NEW.branch_location_id AND b.project_id=NEW.project_id
      AND b.location_type IN ('site','branch','store','warehouse');
    IF NOT FOUND THEN RAISE EXCEPTION 'BRANCH_NOT_FOUND_OR_INVALID_TYPE'; END IF;
    IF NEW.location_id IS NULL AND NOT counting_private.member_has_location_assignment(
      NEW.session_id,NEW.member_id,NEW.branch_location_id
    ) THEN RAISE EXCEPTION 'BRANCH_NOT_ASSIGNED'; END IF;
  ELSIF NEW.location_id IS NULL AND nullif(btrim(NEW.raw_branch_barcode),'') IS NULL THEN
    RAISE EXCEPTION 'BRANCH_OR_BRANCH_BARCODE_REQUIRED';
  END IF;
  IF NEW.location_id IS NOT NULL THEN
    SELECT * INTO v_shelf FROM public.count_locations l
    WHERE l.id=NEW.location_id AND l.project_id=NEW.project_id
      AND l.location_type IN ('shelf','bin','rack')
      AND NOT EXISTS (SELECT 1 FROM public.count_locations child
        WHERE child.project_id=l.project_id AND child.parent_id=l.id);
    IF NOT FOUND THEN RAISE EXCEPTION 'SHELF_NOT_FOUND_OR_NOT_LEAF'; END IF;
    IF NOT counting_private.member_has_location_assignment(
      NEW.session_id,NEW.member_id,NEW.location_id
    ) THEN RAISE EXCEPTION 'SHELF_NOT_ASSIGNED'; END IF;
    IF NEW.branch_location_id IS NOT NULL
      AND NOT counting_private.is_location_descendant_or_self(
        NEW.location_id,NEW.branch_location_id,NEW.project_id
      ) THEN RAISE EXCEPTION 'SHELF_OUTSIDE_BRANCH'; END IF;
  ELSE
    IF nullif(btrim(NEW.raw_shelf_barcode),'') IS NULL THEN
      RAISE EXCEPTION 'SHELF_OR_SHELF_BARCODE_REQUIRED';
    END IF;
    IF NEW.branch_location_id IS NULL AND nullif(btrim(NEW.raw_branch_barcode),'') IS NULL THEN
      RAISE EXCEPTION 'UNKNOWN_SHELF_BRANCH_CONTEXT_REQUIRED';
    END IF;
  END IF;
  IF NEW.product_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.count_products p
    WHERE p.id=NEW.product_id AND p.project_id=NEW.project_id AND p.is_active
  ) THEN RAISE EXCEPTION 'PRODUCT_NOT_ACTIVE_IN_PROJECT'; END IF;
  RETURN NEW;
END;
$function$


CREATE OR REPLACE FUNCTION counting_private.resolve_count_entry_identifiers(p_entry_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_entry public.count_entries; v_location_id uuid; v_branch_id uuid; v_product_id uuid;
BEGIN
  SELECT * INTO v_entry FROM public.count_entries WHERE id=p_entry_id;
  IF NOT FOUND THEN RETURN; END IF;
  IF v_entry.product_id IS NULL AND nullif(btrim(v_entry.raw_barcode),'') IS NOT NULL THEN
    SELECT p.id INTO v_product_id FROM public.count_products p
    WHERE p.project_id=v_entry.project_id AND p.is_active
      AND lower(btrim(p.barcode))=lower(btrim(v_entry.raw_barcode))
    ORDER BY p.created_at,p.id LIMIT 1;
    IF v_product_id IS NOT NULL THEN
      BEGIN
        UPDATE public.count_entries SET product_id=v_product_id
        WHERE id=v_entry.id AND project_id=v_entry.project_id AND product_id IS NULL;
      EXCEPTION WHEN raise_exception THEN
        IF SQLERRM NOT LIKE 'UNIT_CONVERSION_REQUIRED:%'
           AND SQLERRM NOT LIKE 'QUANTITY_PRECISION_EXCEEDED:%' THEN RAISE; END IF;
      END;
    END IF;
  END IF;
  IF v_entry.branch_location_id IS NULL AND nullif(btrim(v_entry.raw_branch_barcode),'') IS NOT NULL THEN
    SELECT min(l.id) INTO v_branch_id FROM public.count_locations l
    WHERE l.project_id=v_entry.project_id
      AND l.location_type IN ('site','branch','store','warehouse')
      AND lower(btrim(l.code))=lower(btrim(v_entry.raw_branch_barcode))
      AND counting_private.member_has_location_assignment(v_entry.session_id,v_entry.member_id,l.id)
      AND (SELECT count(*) FROM public.count_locations m
        WHERE m.project_id=v_entry.project_id
          AND m.location_type IN ('site','branch','store','warehouse')
          AND lower(btrim(m.code))=lower(btrim(v_entry.raw_branch_barcode)))=1;
    IF v_branch_id IS NOT NULL THEN
      UPDATE public.count_entries SET branch_location_id=v_branch_id
      WHERE id=v_entry.id AND branch_location_id IS NULL;
    END IF;
  END IF;
  SELECT * INTO v_entry FROM public.count_entries WHERE id=p_entry_id;
  IF v_entry.location_id IS NULL AND nullif(btrim(v_entry.raw_shelf_barcode),'') IS NOT NULL
     AND (v_entry.raw_branch_barcode IS NULL OR v_entry.branch_location_id IS NOT NULL) THEN
    SELECT min(l.id) INTO v_location_id FROM public.count_locations l
    WHERE l.project_id=v_entry.project_id
      AND l.location_type IN ('shelf','bin','rack')
      AND lower(btrim(l.code))=lower(btrim(v_entry.raw_shelf_barcode))
      AND NOT EXISTS (SELECT 1 FROM public.count_locations child
        WHERE child.project_id=l.project_id AND child.parent_id=l.id)
      AND counting_private.member_has_location_assignment(v_entry.session_id,v_entry.member_id,l.id)
      AND (v_entry.branch_location_id IS NULL
        OR counting_private.is_location_descendant_or_self(l.id,v_entry.branch_location_id,v_entry.project_id))
      AND (SELECT count(*) FROM public.count_locations m
        WHERE m.project_id=v_entry.project_id
          AND m.location_type IN ('shelf','bin','rack')
          AND lower(btrim(m.code))=lower(btrim(v_entry.raw_shelf_barcode)))=1;
    IF v_location_id IS NOT NULL THEN
      UPDATE public.count_entries SET location_id=v_location_id
      WHERE id=v_entry.id AND location_id IS NULL;
    END IF;
  END IF;
END;
$function$


CREATE OR REPLACE FUNCTION counting_private.set_count_entry_unit_factor()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
  v_factor numeric;
  v_units jsonb;
  v_meta jsonb;
  v_precision integer := 3;
  v_precision_text text;
  v_base_unit text;
BEGIN
  IF NEW.product_id IS NULL THEN
    IF NEW.entry_kind <> 'count'
       OR nullif(btrim(NEW.raw_barcode),'') IS NULL THEN
      RAISE EXCEPTION 'PRODUCT_REQUIRED_FOR_COUNT_ENTRY';
    END IF;
    -- Temporary neutral factor only; base_quantity remains an untrusted raw quantity
    -- until the matching product is linked by its barcode.
    NEW.unit_factor_to_base := 1;
    RETURN NEW;
  END IF;

  v_factor := counting_private.unit_factor_to_base(NEW.product_id, NEW.unit);
  IF v_factor IS NULL THEN
    RAISE EXCEPTION 'UNIT_CONVERSION_REQUIRED: define a positive factor_to_base for every non-base unit';
  END IF;

  SELECT units, base_unit INTO v_units, v_base_unit
  FROM public.count_products
  WHERE id = NEW.product_id;

  IF NEW.entry_kind = 'correction' THEN
    IF NEW.correction_action IS NULL
       OR NEW.correction_action NOT IN ('bulk_replace','delete_card','add_piece','add_unit') THEN
      RAISE EXCEPTION 'INVALID_CORRECTION_ACTION';
    END IF;
    IF NEW.correction_target_quantity IS NULL OR NEW.correction_target_quantity < 0 THEN
      RAISE EXCEPTION 'INVALID_CORRECTION_TARGET';
    END IF;
    IF NEW.correction_action IN ('bulk_replace','delete_card','add_piece')
       AND NEW.unit IS DISTINCT FROM v_base_unit THEN
      RAISE EXCEPTION 'CORRECTION_MUST_USE_BASE_UNIT';
    END IF;
    IF NEW.correction_action = 'add_unit'
       AND NEW.unit IS NOT DISTINCT FROM v_base_unit THEN
      RAISE EXCEPTION 'ADD_UNIT_REQUIRES_REGISTERED_ALTERNATE_UNIT';
    END IF;
    IF NEW.correction_action IN ('add_piece','add_unit') AND NEW.quantity <= 0 THEN
      RAISE EXCEPTION 'ADDITION_CORRECTION_REQUIRES_POSITIVE_QUANTITY';
    END IF;
    IF NEW.correction_action = 'delete_card' AND NEW.correction_target_quantity <> 0 THEN
      RAISE EXCEPTION 'DELETE_CARD_TARGET_MUST_BE_ZERO';
    END IF;
  ELSIF NEW.quantity < 0 THEN
    RAISE EXCEPTION 'NEGATIVE_QUANTITY_REQUIRES_CORRECTION_EVENT';
  END IF;

  SELECT value INTO v_meta
  FROM jsonb_array_elements(coalesce(v_units, '[]'::jsonb)) AS x(value)
  WHERE value->>'__countflow_unit_meta' = 'true'
  LIMIT 1;

  v_precision_text := v_meta->>'decimal_precision';
  IF v_precision_text ~ '^[0-6]$' THEN
    v_precision := v_precision_text::integer;
  ELSIF counting_private.infer_item_unit_class(v_base_unit) = 'count' THEN
    v_precision := 0;
  END IF;

  IF NEW.quantity IS NULL OR NEW.quantity <> round(NEW.quantity, v_precision) THEN
    RAISE EXCEPTION 'QUANTITY_PRECISION_EXCEEDED: item allows at most % decimal places', v_precision;
  END IF;

  IF NEW.entry_kind = 'correction'
     AND NEW.correction_target_quantity <> round(NEW.correction_target_quantity, v_precision) THEN
    RAISE EXCEPTION 'CORRECTION_TARGET_PRECISION_EXCEEDED: item allows at most % decimal places', v_precision;
  END IF;

  NEW.unit_factor_to_base := v_factor;
  RETURN NEW;
END;
$function$


CREATE OR REPLACE FUNCTION public.count_record_unknown_entry(p_session_id uuid, p_client_event_id uuid, p_product_id uuid, p_location_id uuid, p_branch_location_id uuid, p_quantity numeric, p_unit text, p_scan_code text, p_device_id text, p_note text, p_raw_barcode text, p_raw_shelf_barcode text, p_raw_branch_barcode text)
 RETURNS count_entries
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_member public.count_members;
  v_entry public.count_entries;
  v_unit text := coalesce(nullif(btrim(p_unit),''),'وحدة');
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF p_client_event_id IS NULL THEN RAISE EXCEPTION 'CLIENT_EVENT_ID_REQUIRED'; END IF;
  IF p_quantity IS NULL OR p_quantity<0 OR p_quantity>999999999 THEN RAISE EXCEPTION 'INVALID_QUANTITY'; END IF;
  IF length(v_unit)>40 THEN RAISE EXCEPTION 'INVALID_UNIT'; END IF;
  IF nullif(btrim(p_raw_barcode),'') IS NULL
     AND nullif(btrim(p_raw_shelf_barcode),'') IS NULL
     AND nullif(btrim(p_raw_branch_barcode),'') IS NULL THEN
    RAISE EXCEPTION 'RAW_IDENTIFIER_REQUIRED';
  END IF;

  SELECT * INTO v_session
  FROM public.count_sessions s
  WHERE s.id=p_session_id AND s.status='active';
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE_OR_NOT_FOUND'; END IF;

  SELECT * INTO v_member
  FROM public.count_members m
  WHERE m.project_id=v_session.project_id
    AND m.user_id=(SELECT auth.uid())
    AND m.status='active'
    AND counting_private.is_my_countflow_account_active()
    AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  ORDER BY m.created_at,m.id
  LIMIT 1;
  IF NOT FOUND THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;

  IF nullif(btrim(p_device_id),'') IS NULL OR NOT EXISTS (
    SELECT 1 FROM public.count_devices d
    WHERE d.project_id=v_session.project_id
      AND d.member_id=v_member.id
      AND d.device_id=p_device_id
      AND d.status='active'
  ) THEN RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED'; END IF;

  SELECT * INTO v_entry
  FROM public.count_entries e
  WHERE e.session_id=p_session_id AND e.client_event_id=p_client_event_id;
  IF FOUND THEN
    IF v_entry.project_id IS DISTINCT FROM v_session.project_id
      OR v_entry.member_id IS DISTINCT FROM v_member.id
      OR v_entry.quantity IS DISTINCT FROM p_quantity
      OR v_entry.unit IS DISTINCT FROM v_unit
      OR v_entry.scan_code IS DISTINCT FROM p_scan_code
      OR v_entry.device_id IS DISTINCT FROM p_device_id
      OR v_entry.note IS DISTINCT FROM p_note
      OR v_entry.raw_barcode IS DISTINCT FROM nullif(btrim(p_raw_barcode),'')
      OR v_entry.raw_shelf_barcode IS DISTINCT FROM nullif(btrim(p_raw_shelf_barcode),'')
      OR v_entry.raw_branch_barcode IS DISTINCT FROM nullif(btrim(p_raw_branch_barcode),'') THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
    RETURN v_entry;
  END IF;

  INSERT INTO public.count_entries(
    session_id,project_id,product_id,location_id,branch_location_id,
    member_id,client_event_id,quantity,unit,scan_code,device_id,note,
    raw_barcode,raw_shelf_barcode,raw_branch_barcode
  )
  VALUES(
    p_session_id,v_session.project_id,p_product_id,p_location_id,p_branch_location_id,
    v_member.id,p_client_event_id,p_quantity,v_unit,nullif(btrim(p_scan_code),''),p_device_id,
    nullif(btrim(p_note),''),nullif(btrim(p_raw_barcode),''),
    nullif(btrim(p_raw_shelf_barcode),''),nullif(btrim(p_raw_branch_barcode),'')
  )
  ON CONFLICT(session_id,client_event_id) DO NOTHING
  RETURNING * INTO v_entry;

  IF v_entry.id IS NULL THEN
    SELECT * INTO v_entry FROM public.count_entries
    WHERE session_id=p_session_id AND client_event_id=p_client_event_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'IDEMPOTENCY_CONFLICT_NOT_VISIBLE'; END IF;
    IF v_entry.member_id IS DISTINCT FROM v_member.id
      OR v_entry.project_id IS DISTINCT FROM v_session.project_id
      OR v_entry.quantity IS DISTINCT FROM p_quantity
      OR v_entry.unit IS DISTINCT FROM v_unit
      OR v_entry.raw_barcode IS DISTINCT FROM nullif(btrim(p_raw_barcode),'')
      OR v_entry.raw_shelf_barcode IS DISTINCT FROM nullif(btrim(p_raw_shelf_barcode),'')
      OR v_entry.raw_branch_barcode IS DISTINCT FROM nullif(btrim(p_raw_branch_barcode),'') THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
  END IF;

  RETURN v_entry;
END;
$function$


CREATE OR REPLACE FUNCTION public.resolve_new_count_entry_identifiers()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  PERFORM counting_private.resolve_count_entry_identifiers(NEW.id);
  RETURN NEW;
END;
$function$


CREATE OR REPLACE FUNCTION public.resolve_pending_location_entries()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_entry_id uuid;
BEGIN
  IF NEW.code IS NULL OR nullif(btrim(NEW.code),'') IS NULL THEN RETURN NEW; END IF;
  FOR v_entry_id IN
    SELECT e.id
    FROM public.count_entries e
    WHERE e.project_id=NEW.project_id
      AND (
        (e.branch_location_id IS NULL AND lower(btrim(e.raw_branch_barcode))=lower(btrim(NEW.code)))
        OR
        (e.location_id IS NULL AND lower(btrim(e.raw_shelf_barcode))=lower(btrim(NEW.code)))
      )
    ORDER BY e.counted_at,e.id
  LOOP
    PERFORM counting_private.resolve_count_entry_identifiers(v_entry_id);
  END LOOP;
  RETURN NEW;
END;
$function$


CREATE OR REPLACE FUNCTION public.resolve_pending_product_entries()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_entry_id uuid;
BEGIN
  IF NEW.barcode IS NULL OR nullif(btrim(NEW.barcode),'') IS NULL THEN RETURN NEW; END IF;
  FOR v_entry_id IN
    SELECT e.id
    FROM public.count_entries e
    WHERE e.project_id=NEW.project_id
      AND e.product_id IS NULL
      AND lower(btrim(e.raw_barcode))=lower(btrim(NEW.barcode))
    ORDER BY e.counted_at,e.id
  LOOP
    PERFORM counting_private.resolve_count_entry_identifiers(v_entry_id);
  END LOOP;
  RETURN NEW;
END;
$function$


REVOKE ALL ON FUNCTION counting_private.guard_unknown_count_entry_scope() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION counting_private.resolve_count_entry_identifiers(uuid) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.resolve_pending_product_entries() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.resolve_pending_location_entries() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.resolve_new_count_entry_identifiers() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.count_record_unknown_entry(uuid,uuid,uuid,uuid,uuid,numeric,text,text,text,text,text,text,text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_record_unknown_entry(uuid,uuid,uuid,uuid,uuid,numeric,text,text,text,text,text,text,text) TO authenticated;

DROP TRIGGER IF EXISTS count_entries_unit_conversion_guard ON public.count_entries;
CREATE TRIGGER count_entries_unit_conversion_guard
BEFORE INSERT OR UPDATE OF product_id, quantity, unit ON public.count_entries
FOR EACH ROW EXECUTE FUNCTION counting_private.set_count_entry_unit_factor();

DROP TRIGGER IF EXISTS count_entries_queue_barrier_guard ON public.count_entries;
CREATE TRIGGER count_entries_queue_barrier_guard
BEFORE INSERT ON public.count_entries
FOR EACH ROW EXECUTE FUNCTION counting_private.guard_count_entry_queue_barrier();

DROP TRIGGER IF EXISTS count_entries_unknown_scope_guard ON public.count_entries;
CREATE TRIGGER count_entries_unknown_scope_guard
BEFORE INSERT ON public.count_entries
FOR EACH ROW EXECUTE FUNCTION counting_private.guard_unknown_count_entry_scope();

DROP TRIGGER IF EXISTS aaa_resolve_count_entry_identifiers ON public.count_entries;
CREATE TRIGGER aaa_resolve_count_entry_identifiers
AFTER INSERT ON public.count_entries
FOR EACH ROW EXECUTE FUNCTION public.resolve_new_count_entry_identifiers();

DROP TRIGGER IF EXISTS trg_resolve_products ON public.count_products;
CREATE TRIGGER trg_resolve_products
AFTER INSERT OR UPDATE OF barcode, units, base_unit ON public.count_products
FOR EACH ROW EXECUTE FUNCTION public.resolve_pending_product_entries();

DROP TRIGGER IF EXISTS trg_resolve_locations ON public.count_locations;
CREATE TRIGGER trg_resolve_locations
AFTER INSERT OR UPDATE OF code, location_type ON public.count_locations
FOR EACH ROW EXECUTE FUNCTION public.resolve_pending_location_entries();

DROP TRIGGER IF EXISTS count_entries_auto_anomaly_alerts ON public.count_entries;
CREATE TRIGGER count_entries_auto_anomaly_alerts
AFTER INSERT ON public.count_entries
FOR EACH ROW EXECUTE FUNCTION counting_private.emit_count_entry_alerts();

DROP TRIGGER IF EXISTS count_entries_auto_anomaly_alerts_on_resolution ON public.count_entries;
CREATE TRIGGER count_entries_auto_anomaly_alerts_on_resolution
AFTER UPDATE OF product_id, location_id ON public.count_entries
FOR EACH ROW
WHEN (NEW.product_id IS NOT NULL AND NEW.location_id IS NOT NULL)
EXECUTE FUNCTION counting_private.emit_count_entry_alerts();

COMMIT;

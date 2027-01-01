-- G19C-2A-FIX Golden QA: planned first count, auto-active, lifecycle, and counted_at time derivation.
-- Staging-only. All fixture writes are contained in BEGIN/ROLLBACK.
BEGIN;

DO $preflight$
BEGIN
  IF EXISTS (SELECT 1 FROM public.count_locations WHERE code LIKE 'QA_G19C2AFIX_%')
     OR EXISTS (SELECT 1 FROM public.count_products WHERE sku LIKE 'QA_G19C2AFIX_%')
     OR EXISTS (SELECT 1 FROM public.count_entries WHERE device_id='QA_G19C2AFIX_DEVICE') THEN
    RAISE EXCEPTION 'QA_G19C2AFIX_MARKER_ALREADY_EXISTS';
  END IF;
END
$preflight$;

SET LOCAL ROLE service_role;
SELECT set_config('request.jwt.claims',jsonb_build_object('sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','role','authenticated')::text,true);
SELECT set_config('request.jwt.claim.sub','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',true);
SELECT set_config('request.jwt.claim.role','authenticated',true);
INSERT INTO public.count_locations(id,project_id,parent_id,location_type,code,name,sort_order)
VALUES
 ('f19c2af1-0000-4000-8000-000000000001','5086b36c-ee5d-44ae-83e0-50b76c26029a','65457b2a-a5d5-4c41-90fa-358c21aaf2c1','store','QA_G19C2AFIX_STORE','QA G19C2A FIX Store',92001),
 ('f19c2af1-0000-4000-8000-000000000002','5086b36c-ee5d-44ae-83e0-50b76c26029a','f19c2af1-0000-4000-8000-000000000001','shelf','QA_G19C2AFIX_SHELF','QA G19C2A FIX Shelf',1);
INSERT INTO public.count_products(id,project_id,sku,barcode,name,category,base_unit,units,is_active)
VALUES ('f19c2af1-0000-4000-8000-000000000010','5086b36c-ee5d-44ae-83e0-50b76c26029a',
        'QA_G19C2AFIX_SKU','QA_G19C2AFIX_BARCODE','QA G19C2A FIX Product','QA','pcs','[]'::jsonb,true);
RESET ROLE;

SET LOCAL ROLE authenticated;
DO $g19c2afix$
DECLARE
  v_session uuid := '53f08400-4f28-4b46-b767-ebf04eeeb58d';
  v_project uuid := '5086b36c-ee5d-44ae-83e0-50b76c26029a';
  v_owner uuid := '19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c';
  v_supervisor uuid := 'f99e12a4-c059-47d4-9174-f523042e3799';
  v_counter uuid := 'd85a1474-888d-4e4e-883b-abe245ba7d7a';
  v_member uuid;
  v_assignment jsonb;
  v_first uuid;
  v_second uuid;
  v_paused uuid;
  v_started timestamptz;
  v_updated timestamptz;
  v_updated_after_second timestamptz;
  v_status text;
  v_rpc_def text;
  v_unknown_def text;
  v_helper_def text;
  v_policy text;
  v_entries bigint;
  v_visible integer;
BEGIN
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',v_supervisor,'role','authenticated')::text,true);
  PERFORM set_config('request.jwt.claim.sub',v_supervisor::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);

  IF NOT counting_private.is_assigned_session_supervisor(v_session) THEN
    RAISE EXCEPTION 'QA_G19C2AFIX_SUPERVISOR_NOT_ASSIGNED';
  END IF;
  IF (SELECT status FROM public.count_sessions WHERE id=v_session) IS DISTINCT FROM 'planned' THEN
    RAISE EXCEPTION 'QA_G19C2AFIX_SESSION_NOT_PLANNED';
  END IF;

  v_assignment:=public.count_assign_member_to_location(
    v_session,v_counter,'f19c2af1-0000-4000-8000-000000000001'
  );
  IF v_assignment->>'location_assignment_saved'<>'true'
     OR (v_assignment->>'location_id')::uuid<>'f19c2af1-0000-4000-8000-000000000001'::uuid THEN
    RAISE EXCEPTION 'QA_G19C2AFIX_LOCATION_ASSIGNMENT_FAILED: %',v_assignment;
  END IF;

  SELECT id INTO v_member FROM public.count_members
  WHERE project_id=v_project AND user_id=v_counter AND status='active'
  ORDER BY created_at,id LIMIT 1;
  IF v_member IS NULL THEN RAISE EXCEPTION 'QA_G19C2AFIX_COUNTER_MEMBERSHIP_MISSING'; END IF;

  -- First unknown count uses entry_kind DEFAULT 'count' and must auto-activate planned.
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',v_counter,'role','authenticated')::text,true);
  PERFORM set_config('request.jwt.claim.sub',v_counter::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  SELECT count(*) INTO v_visible
  FROM public.count_locations
  WHERE project_id=v_project
    AND id IN (
      'f19c2af1-0000-4000-8000-000000000001',
      'f19c2af1-0000-4000-8000-000000000002'
    );
  IF v_visible<>2 THEN
    RAISE EXCEPTION 'QA_G19C2AFIX_PLANNED_LOCATION_RLS_READ_FAILED: %',v_visible;
  END IF;
  SELECT (public.count_record_unknown_entry(
    v_session,
    'f19c2af1-0000-4000-8000-000000000101'::uuid,
    NULL,
    'f19c2af1-0000-4000-8000-000000000002'::uuid,
    'f19c2af1-0000-4000-8000-000000000001'::uuid,
    2,'pcs','QA_G19C2AFIX_UNKNOWN','QA_G19C2AFIX_DEVICE',
    'first planned unknown count','QA_G19C2AFIX_UNKNOWN',NULL,NULL
  )).id INTO v_first;
  IF v_first IS NULL THEN RAISE EXCEPTION 'QA_G19C2AFIX_FIRST_ENTRY_NOT_INSERTED'; END IF;

  SELECT status,started_at,updated_at INTO v_status,v_started,v_updated
  FROM public.count_sessions WHERE id=v_session;
  IF v_status<>'active' OR v_started IS NULL OR v_updated IS NULL THEN
    RAISE EXCEPTION 'QA_G19C2AFIX_AUTO_ACTIVE_FAILED: status %, started %, updated %',v_status,v_started,v_updated;
  END IF;

  -- Subsequent known count must not re-transition the session or touch its updated_at.
  SELECT (public.count_record_entry(
    v_session,'f19c2af1-0000-4000-8000-000000000010'::uuid,
    'f19c2af1-0000-4000-8000-000000000002'::uuid,
    4,'pcs','f19c2af1-0000-4000-8000-000000000102'::uuid,
    'QA_G19C2AFIX_BARCODE','QA_G19C2AFIX_DEVICE','second count'
  )).id INTO v_second;
  IF v_second IS NULL THEN RAISE EXCEPTION 'QA_G19C2AFIX_SECOND_ENTRY_NOT_INSERTED'; END IF;
  SELECT status,updated_at INTO v_status,v_updated_after_second
  FROM public.count_sessions WHERE id=v_session;
  IF v_status<>'active' OR v_updated_after_second IS DISTINCT FROM v_updated THEN
    RAISE EXCEPTION 'QA_G19C2AFIX_SECOND_ENTRY_RETRANSITIONED: status %, updated % -> %',
      v_status,v_updated,v_updated_after_second;
  END IF;

  -- Owner/Admin can still pause the session using the existing exception lifecycle RPC.
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',v_owner,'role','authenticated')::text,true);
  PERFORM set_config('request.jwt.claim.sub',v_owner::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  PERFORM public.count_transition_session(v_session,'paused');

  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',v_counter,'role','authenticated')::text,true);
  PERFORM set_config('request.jwt.claim.sub',v_counter::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  SELECT (public.count_record_entry(
    v_session,'f19c2af1-0000-4000-8000-000000000010'::uuid,
    'f19c2af1-0000-4000-8000-000000000002'::uuid,
    5,'pcs','f19c2af1-0000-4000-8000-000000000103'::uuid,
    'QA_G19C2AFIX_BARCODE','QA_G19C2AFIX_DEVICE','count while paused'
  )).id INTO v_paused;
  IF v_paused IS NULL OR (SELECT status FROM public.count_sessions WHERE id=v_session)<>'paused' THEN
    RAISE EXCEPTION 'QA_G19C2AFIX_PAUSED_ENTRY_OR_STATE_FAILED';
  END IF;

  -- Owner/Admin resumes using the same existing lifecycle RPC.
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',v_owner,'role','authenticated')::text,true);
  PERFORM set_config('request.jwt.claim.sub',v_owner::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  PERFORM public.count_transition_session(v_session,'active');

  SELECT pg_get_functiondef('public.count_record_entry(uuid,uuid,uuid,numeric,text,uuid,text,text,text)'::regprocedure)
    INTO v_rpc_def;
  SELECT pg_get_functiondef('public.count_record_unknown_entry(uuid,uuid,uuid,uuid,uuid,numeric,text,text,text,text,text,text,text)'::regprocedure)
    INTO v_unknown_def;
  SELECT pg_get_functiondef('counting_private.can_insert_count_entry(uuid,uuid,uuid,uuid,uuid,uuid,numeric,text,text,timestamp with time zone,integer,smallint,text,text,numeric,uuid,uuid)'::regprocedure)
    INTO v_helper_def;
  IF position('SESSION_COMPLETED' IN v_rpc_def)=0
     OR position('SESSION_CANCELLED' IN v_rpc_def)=0
     OR position('SESSION_COMPLETED' IN v_unknown_def)=0
     OR position('SESSION_CANCELLED' IN v_unknown_def)=0
     OR position('review' IN v_rpc_def)=0
     OR position('review' IN v_unknown_def)=0
     OR position('review' IN v_helper_def)=0 THEN
    RAISE EXCEPTION 'QA_G19C2AFIX_STATE_CONTRACT_MISSING';
  END IF;

  SELECT with_check INTO v_policy FROM pg_policies
  WHERE schemaname='public' AND tablename='count_entries' AND policyname='count_entries_insert';
  IF v_policy IS NULL OR position('can_insert_count_entry' IN v_policy)=0 THEN
    RAISE EXCEPTION 'QA_G19C2AFIX_INSERT_POLICY_CHANGED_OR_MISSING';
  END IF;
  RAISE NOTICE 'G19C2AFIX Phase 5 functional/lifecycle/state-contract checks PASS.';
END
$g19c2afix$;

RESET ROLE;
SET LOCAL ROLE service_role;
UPDATE public.count_entries
SET counted_at=CASE client_event_id
  WHEN 'f19c2af1-0000-4000-8000-000000000101'::uuid THEN date_trunc('second',now()-interval '1 hour')
  WHEN 'f19c2af1-0000-4000-8000-000000000102'::uuid THEN date_trunc('second',now()-interval '1 hour')+interval '60 seconds'
  WHEN 'f19c2af1-0000-4000-8000-000000000103'::uuid THEN date_trunc('second',now()-interval '1 hour')+interval '660 seconds'
END
WHERE session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
  AND client_event_id IN (
    'f19c2af1-0000-4000-8000-000000000101'::uuid,
    'f19c2af1-0000-4000-8000-000000000102'::uuid,
    'f19c2af1-0000-4000-8000-000000000103'::uuid
  );
RESET ROLE;
SET LOCAL ROLE authenticated;

DO $g19c2afix_time$
DECLARE
  v_owner uuid := '19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c';
  v_session uuid := '53f08400-4f28-4b46-b767-ebf04eeeb58d';
  v_counter uuid := 'd85a1474-888d-4e4e-883b-abe245ba7d7a';
  v_member uuid;
  v_active numeric;
  v_rate numeric;
  v_avg numeric;
  v_median numeric;
  v_idle_gaps bigint;
  v_idle_seconds numeric;
  v_count bigint;
BEGIN
  PERFORM set_config('request.jwt.claims',jsonb_build_object('sub',v_owner,'role','authenticated')::text,true);
  PERFORM set_config('request.jwt.claim.sub',v_owner::text,true);
  PERFORM set_config('request.jwt.claim.role','authenticated',true);
  SELECT id INTO v_member FROM public.count_members
  WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a' AND user_id=v_counter AND status='active'
  ORDER BY created_at,id LIMIT 1;

  SELECT entry_count,active_duration_seconds,entries_per_hour,average_item_seconds,median_item_seconds,idle_gap_count,idle_seconds
    INTO v_count,v_active,v_rate,v_avg,v_median,v_idle_gaps,v_idle_seconds
  FROM public.count_operation_member_time_kpis(v_session)
  WHERE member_id=v_member;
  IF v_count<>3 OR v_active<>60 OR v_rate<>180 OR v_avg<>60 OR v_median<>60
     OR v_idle_gaps<>1 OR v_idle_seconds<>600 THEN
    RAISE EXCEPTION 'QA_G19C2AFIX_TIME_KPI_FAILED: count %, active %, rate %, avg %, median %, idle gaps %, idle seconds %',
      v_count,v_active,v_rate,v_avg,v_median,v_idle_gaps,v_idle_seconds;
  END IF;
  RAISE NOTICE 'G19C2AFIX TIME PASS: entries/hour %, productive active seconds %, median/average seconds %, idle gaps %, idle seconds %',
    v_rate,v_active,v_median,v_idle_gaps,v_idle_seconds;
END
$g19c2afix_time$;

ROLLBACK;

SELECT 'count_locations' AS table_name,count(*)::bigint AS residual_rows
FROM public.count_locations WHERE code LIKE 'QA_G19C2AFIX_%'
UNION ALL
SELECT 'count_products',count(*)::bigint FROM public.count_products
WHERE sku LIKE 'QA_G19C2AFIX_%' OR barcode LIKE 'QA_G19C2AFIX_%'
UNION ALL
SELECT 'count_entries',count(*)::bigint FROM public.count_entries
WHERE device_id='QA_G19C2AFIX_DEVICE'
UNION ALL
SELECT 'count_assignments',count(*)::bigint FROM public.count_assignments
WHERE session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
  AND location_id='f19c2af1-0000-4000-8000-000000000001'
UNION ALL
SELECT 'count_sessions',count(*)::bigint FROM public.count_sessions
WHERE id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
  AND (status<>'planned' OR started_at IS NOT NULL);

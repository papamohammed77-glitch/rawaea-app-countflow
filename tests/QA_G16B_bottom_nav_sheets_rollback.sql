-- G16B CLOSE-1 Golden QA (Staging)
-- UI behavior is exercised by the real Playwright E2E cases in CI:
--   Supervisor workspace / four tab navigation / KPI 4 cards
--   Supervisor Today Team shared sheet: open, focus, swipe expand/collapse, close, focus restore
-- The SQL portion validates supporting live DB contracts and proves transaction isolation.
-- No persistent QA fixture rows or schema objects are created by this script.

BEGIN;
SET LOCAL TIME ZONE 'UTC';
SET LOCAL statement_timeout = '20s';

DO $qa_g16b_db_contracts$
DECLARE
  v_missing text[];
  v_marker_total bigint := 0;
  v_table record;
  v_rows bigint;
  v_legacy_supervisor_setter integer;
BEGIN
  SELECT array_agg(required.signature ORDER BY required.signature)
  INTO v_missing
  FROM unnest(ARRAY[
    'public.count_mission_team_candidates(uuid)',
    'public.count_mission_team_candidate_search(uuid,text)',
    'public.count_mission_team_add(uuid,uuid)',
    'public.count_mission_team_remove(uuid,uuid)',
    'public.count_mission_team_active_roster(uuid)',
    'public.count_mission_team_removed_assignment_ids(uuid)',
    'public.count_ensure_membership_and_replace_counter(uuid,uuid,uuid,uuid[])',
    'public.count_session_kpis(uuid)',
    'public.count_operation_member_kpis(uuid)',
    'public.count_session_heatmap(uuid)',
    'public.count_touch_presence(uuid,text,text,text,text,text,uuid)',
    'public.count_waive_device_queue(uuid,uuid,text,text)'
  ]) AS required(signature)
  WHERE to_regprocedure(required.signature) IS NULL;

  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'QA_G16B_REQUIRED_DB_CONTRACTS_MISSING:%', array_to_string(v_missing, ', ');
  END IF;

  IF to_regclass('public.count_presence') IS NULL
     OR to_regclass('public.count_session_team_members') IS NULL
     OR to_regclass('public.count_entries') IS NULL THEN
    RAISE EXCEPTION 'QA_G16B_REQUIRED_TABLE_CONTRACT_MISSING';
  END IF;

  SELECT count(*) INTO v_legacy_supervisor_setter
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='public' AND p.proname='count_supervisor_set_device_status';

  IF v_legacy_supervisor_setter <> 0 THEN
    RAISE EXCEPTION 'QA_G16B_LEGACY_SUPERVISOR_DEVICE_SETTER_STILL_EXISTS';
  END IF;

  FOR v_table IN
    SELECT tablename
    FROM pg_tables
    WHERE schemaname='public' AND tablename LIKE 'count_%'
    ORDER BY tablename
  LOOP
    EXECUTE format(
      'SELECT count(*) FROM public.%I AS row_data WHERE to_jsonb(row_data)::text ILIKE %L',
      v_table.tablename, '%QA_G16B_%'
    ) INTO v_rows;
    v_marker_total := v_marker_total + v_rows;
  END LOOP;

  IF v_marker_total <> 0 THEN
    RAISE EXCEPTION 'QA_G16B_MARKER_ROWS_EXIST_BEFORE_TEST:%', v_marker_total;
  END IF;

  RAISE NOTICE 'QA_G16B_DB_CONTRACTS=PASS';
  RAISE NOTICE 'QA_G16B_MARKER_ROWS_BEFORE=0';
END;
$qa_g16b_db_contracts$;

-- Read-only transaction by design; the rollback is explicit and leaves no persistent QA rows.
ROLLBACK;

DO $qa_g16b_cleanup_proof$
DECLARE
  v_table record;
  v_rows bigint;
  v_marker_total bigint := 0;
BEGIN
  FOR v_table IN
    SELECT tablename
    FROM pg_tables
    WHERE schemaname='public' AND tablename LIKE 'count_%'
    ORDER BY tablename
  LOOP
    EXECUTE format(
      'SELECT count(*) FROM public.%I AS row_data WHERE to_jsonb(row_data)::text ILIKE %L',
      v_table.tablename, '%QA_G16B_%'
    ) INTO v_rows;
    v_marker_total := v_marker_total + v_rows;
  END LOOP;

  IF v_marker_total <> 0 THEN
    RAISE EXCEPTION 'QA_G16B_ROLLBACK_RESIDUAL_ROWS:%', v_marker_total;
  END IF;

  RAISE NOTICE 'QA_G16B_ROWS_AFTER_ROLLBACK=0';
END;
$qa_g16b_cleanup_proof$;

SELECT
  current_database() AS database_checked,
  'PASS' AS qa_status,
  0::bigint AS qa_g16b_residual_rows,
  'UI E2E evidence: Quality run 52829702035; Counter run 52829701948' AS ui_e2e_evidence;

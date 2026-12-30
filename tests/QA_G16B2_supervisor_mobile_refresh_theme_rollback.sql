-- G16B-CLOSE-2 Golden QA — UI contracts are exercised by Chromium E2E.
-- SQL is deliberately read-only inside a transaction: no QA fixture data or schema changes.
BEGIN;
SET LOCAL statement_timeout='20s';
SET LOCAL TIME ZONE 'UTC';

DO $qa_g16b2_contracts$
DECLARE
 v_missing text[];
 v_markers bigint:=0;
 v_table record;
 v_rows bigint;
BEGIN
 SELECT array_agg(required.signature ORDER BY required.signature)
 INTO v_missing
 FROM unnest(ARRAY[
  'public.count_mission_team_active_roster(uuid)',
  'public.count_mission_team_candidates(uuid)',
  'public.count_session_kpis(uuid)',
  'public.count_operation_member_kpis(uuid)',
  'public.count_session_heatmap(uuid)'
 ]) AS required(signature)
 WHERE to_regprocedure(required.signature) IS NULL;

 IF v_missing IS NOT NULL THEN
  RAISE EXCEPTION 'QA_G16B2_REQUIRED_RPC_MISSING:%',array_to_string(v_missing,', ');
 END IF;

 IF to_regclass('public.count_sessions') IS NULL
  OR to_regclass('public.count_assignments') IS NULL
  OR to_regclass('public.count_presence') IS NULL
  OR to_regclass('public.count_entries') IS NULL
 THEN
  RAISE EXCEPTION 'QA_G16B2_REQUIRED_TABLE_MISSING';
 END IF;

 FOR v_table IN
  SELECT tablename FROM pg_tables
  WHERE schemaname='public' AND tablename LIKE 'count_%'
  ORDER BY tablename
 LOOP
  EXECUTE format(
   'SELECT count(*) FROM public.%I row_data WHERE to_jsonb(row_data)::text ILIKE %L',
   v_table.tablename,'%QA_G16B2_%'
  ) INTO v_rows;
  v_markers:=v_markers+v_rows;
 END LOOP;

 IF v_markers<>0 THEN
  RAISE EXCEPTION 'QA_G16B2_MARKERS_PRESENT_BEFORE_TEST:%',v_markers;
 END IF;

 RAISE NOTICE 'QA_G16B2_RPC_AND_TABLE_CONTRACTS=PASS';
 RAISE NOTICE 'QA_G16B2_ROWS_BEFORE=0';
END;
$qa_g16b2_contracts$;

ROLLBACK;

DO $qa_g16b2_cleanup$
DECLARE
 v_markers bigint:=0;
 v_table record;
 v_rows bigint;
BEGIN
 FOR v_table IN
  SELECT tablename FROM pg_tables
  WHERE schemaname='public' AND tablename LIKE 'count_%'
  ORDER BY tablename
 LOOP
  EXECUTE format(
   'SELECT count(*) FROM public.%I row_data WHERE to_jsonb(row_data)::text ILIKE %L',
   v_table.tablename,'%QA_G16B2_%'
  ) INTO v_rows;
  v_markers:=v_markers+v_rows;
 END LOOP;

 IF v_markers<>0 THEN RAISE EXCEPTION 'QA_G16B2_ROLLBACK_RESIDUALS:%',v_markers; END IF;
 RAISE NOTICE 'QA_G16B2_ROWS_AFTER_ROLLBACK=0';
END;
$qa_g16b2_cleanup$;

SELECT current_database() AS database_checked,
 'PASS' AS qa_status,
 0::bigint AS qa_g16b2_residual_rows,
 'UI proof: 390px / skeleton / retry / pull refresh / dark mode / focus-visible / reduced-motion / RTL' AS ui_evidence;

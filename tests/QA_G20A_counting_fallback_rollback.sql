-- G20-A Golden QA: Counter with assigned operation-wide scope can count inside its branch.
-- The Counter has count_assignments.location_id NULL; scope RPC returns all_locations=true.
-- A raw shelf barcode is accepted, the count row is committed inside this transaction,
-- and the existing AFTER INSERT trigger must move planned -> active. Everything is rolled back.
BEGIN;

DO $preflight$
BEGIN
 IF EXISTS (
   SELECT 1 FROM public.count_entries
   WHERE client_event_id='f20b11d0-0000-4000-8000-000000000041'
 ) THEN
   RAISE EXCEPTION 'QA_G20A_FIXTURE_ALREADY_EXISTS';
 END IF;
END
$preflight$;

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims',jsonb_build_object(
 'sub','d85a1474-888d-4e4e-883b-abe245ba7d7a','role','authenticated'
)::text,true);
SELECT set_config('request.jwt.claim.sub','d85a1474-888d-4e4e-883b-abe245ba7d7a',true);
SELECT set_config('request.jwt.claim.role','authenticated',true);

DO $qa$
DECLARE
 v_session_status text;
 v_scope jsonb;
 v_rows bigint;
 v_factor numeric;
 v_base_quantity numeric;
BEGIN
 SELECT status INTO v_session_status
 FROM public.count_sessions
 WHERE id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
   AND project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a';
 IF v_session_status IS DISTINCT FROM 'planned' THEN
   RAISE EXCEPTION 'QA_G20A_SESSION_NOT_PLANNED_BEFORE: %',v_session_status;
 END IF;

 SELECT public.count_get_assignment_scope('53f08400-4f28-4b46-b767-ebf04eeeb58d')
 INTO v_scope;
 IF v_scope->>'has_assignments' IS DISTINCT FROM 'true'
    OR v_scope->>'all_locations' IS DISTINCT FROM 'true'
    OR v_scope->'location_ids' IS DISTINCT FROM '[]'::jsonb THEN
   RAISE EXCEPTION 'QA_G20A_EXPECTED_OPERATION_WIDE_SCOPE: %',v_scope;
 END IF;

 IF NOT counting_private.session_location_in_scope(
   '53f08400-4f28-4b46-b767-ebf04eeeb58d',
   '65457b2a-a5d5-4c41-90fa-358c21aaf2c1'
 ) THEN
   RAISE EXCEPTION 'QA_G20A_OPERATION_BRANCH_NOT_IN_SCOPE';
 END IF;

 IF NOT EXISTS (
   SELECT 1 FROM public.count_assignments
   WHERE session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
     AND member_id='4b13d8a1-2f12-4d62-ac8a-d94ff524561a'
     AND location_id IS NULL
     AND status='assigned'
 ) THEN
   RAISE EXCEPTION 'QA_G20A_COUNTER_ASSIGNMENT_NOT_FOUND';
 END IF;

 INSERT INTO public.count_entries(
   session_id,project_id,product_id,location_id,member_id,client_event_id,
   quantity,unit,scan_code,device_id,counted_at,note,
   raw_barcode,raw_shelf_barcode,raw_branch_barcode,branch_location_id,
   revision,count_round,entry_kind
 )
 VALUES(
   '53f08400-4f28-4b46-b767-ebf04eeeb58d',
   '5086b36c-ee5d-44ae-83e0-50b76c26029a',
   NULL,NULL,
   '4b13d8a1-2f12-4d62-ac8a-d94ff524561a',
   'f20b11d0-0000-4000-8000-000000000041',
   1,'وحدة','QA_G20A_UNKNOWN_ITEM','QA_G20A_DEVICE',now(),
   'G20-A branch fallback authenticated count',
   'QA_G20A_UNKNOWN_ITEM','QA_G20A_RAW_SHELF',NULL,
   '65457b2a-a5d5-4c41-90fa-358c21aaf2c1',
   1,1,'count'
 );

 SELECT count(*),max(unit_factor_to_base),max(base_quantity)
 INTO v_rows,v_factor,v_base_quantity
 FROM public.count_entries
 WHERE session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
   AND client_event_id='f20b11d0-0000-4000-8000-000000000041'
   AND member_id='4b13d8a1-2f12-4d62-ac8a-d94ff524561a'
   AND product_id IS NULL AND location_id IS NULL
   AND branch_location_id='65457b2a-a5d5-4c41-90fa-358c21aaf2c1'
   AND raw_shelf_barcode='QA_G20A_RAW_SHELF'
   AND quantity=1 AND unit='وحدة' AND entry_kind='count';

 IF v_rows<>1 OR v_factor IS DISTINCT FROM 1 OR v_base_quantity IS DISTINCT FROM 1 THEN
   RAISE EXCEPTION 'QA_G20A_COUNT_ROW_NOT_SAVED: rows %, factor %, base quantity %',
     v_rows,v_factor,v_base_quantity;
 END IF;

 SELECT status INTO v_session_status
 FROM public.count_sessions
 WHERE id='53f08400-4f28-4b46-b767-ebf04eeeb58d';
 IF v_session_status IS DISTINCT FROM 'active' THEN
   RAISE EXCEPTION 'QA_G20A_AUTO_ACTIVE_FAILED: %',v_session_status;
 END IF;

 RAISE NOTICE 'QA_G20A PASS: Counter inserted one branch-scoped count with raw shelf barcode; session auto-activated.';
END
$qa$;

RESET ROLE;
ROLLBACK;

SELECT count(*)::bigint AS qa_g20a_residual_count_entries
FROM public.count_entries
WHERE client_event_id='f20b11d0-0000-4000-8000-000000000041';

SELECT id,status AS session_status_after_rollback
FROM public.count_sessions
WHERE id='53f08400-4f28-4b46-b767-ebf04eeeb58d';

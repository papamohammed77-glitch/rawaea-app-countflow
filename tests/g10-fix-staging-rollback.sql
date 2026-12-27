
-- G10-FIX staging QA. Every case runs inside an explicit transaction and ends with ROLLBACK.
-- Requires the staging project ids / QA Auth identities listed in the G10-FIX report.
-- No statement below leaves QA accounts, memberships, sessions, assignments, entries,
-- devices, batches or audit rows committed.

-- C2: cross-project duplicate assignment is denied by both the shared policy helper
-- and the DB trigger. The QA supervisor and Counter memberships are temporary.
BEGIN;
SET LOCAL request.jwt.claim.sub='19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c';
DO $qa$
DECLARE
  v_counter_user uuid := '3afd644c-a491-409b-93c0-e5fe47e05d1d';
  v_supervisor_user uuid := 'a720bfc2-b3de-4aa6-8020-1b8ba48ed295';
  v_supervisor_user_b uuid := 'f99e12a4-c059-47d4-9174-f523042e3799';
  v_counter_role uuid := '8bce631e-2822-4041-acea-5745526c853f';
  v_supervisor_role uuid := '063c74e2-5ca0-41ff-b617-0ae031bf2083';
  v_member_b uuid; v_member_a uuid; v_supervisor_b uuid; v_supervisor_a uuid;
  v_session_a uuid; v_policy_allowed boolean; v_blocked boolean := false;
BEGIN
  INSERT INTO public.count_user_accounts(user_id,display_name,default_role_id,status,created_by,updated_by)
  VALUES (v_counter_user,'QA_G10FIX Counter',v_counter_role,'active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c'),
         (v_supervisor_user,'QA_G10FIX Supervisor A',v_supervisor_role,'active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c'),
         (v_supervisor_user_b,'QA_G10FIX Supervisor B',v_supervisor_role,'active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c');
  INSERT INTO public.count_members(project_id,user_id,display_name,username,role,status,role_id)
  VALUES ('5086b36c-ee5d-44ae-83e0-50b76c26029a',v_counter_user,'QA_G10FIX Counter','qa_g10fix_counter_b','counter','active',v_counter_role)
  RETURNING id INTO v_member_b;
  INSERT INTO public.count_members(project_id,user_id,display_name,username,role,status,role_id)
  VALUES ('46a64b12-a436-47da-bf8c-0a8de27fbd2b',v_counter_user,'QA_G10FIX Counter','qa_g10fix_counter_a','counter','active',v_counter_role)
  RETURNING id INTO v_member_a;
  INSERT INTO public.count_members(project_id,user_id,display_name,username,role,status,role_id)
  VALUES ('5086b36c-ee5d-44ae-83e0-50b76c26029a',v_supervisor_user_b,'QA_G10FIX Supervisor B','qa_g10fix_supervisor_b','supervisor','active',v_supervisor_role)
  RETURNING id INTO v_supervisor_b;
  INSERT INTO public.count_members(project_id,user_id,display_name,username,role,status,role_id)
  VALUES ('46a64b12-a436-47da-bf8c-0a8de27fbd2b',v_supervisor_user,'QA_G10FIX Supervisor','qa_g10fix_supervisor_a','supervisor','active',v_supervisor_role)
  RETURNING id INTO v_supervisor_a;
  UPDATE public.count_sessions SET supervisor_member_id=v_supervisor_b
  WHERE id='53f08400-4f28-4b46-b767-ebf04eeeb58d';
  INSERT INTO public.count_sessions(project_id,name,created_by,status,branch_location_id,supervisor_member_id)
  VALUES ('46a64b12-a436-47da-bf8c-0a8de27fbd2b','QA_G10FIX_C2_second_open_session',
          '19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','planned',
          '28fc0cc7-d03d-4a23-8dbe-25924fafcbbd',v_supervisor_a)
  RETURNING id INTO v_session_a;
  PERFORM set_config('request.jwt.claim.sub',v_supervisor_user::text,true);
  INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status)
  VALUES ('5086b36c-ee5d-44ae-83e0-50b76c26029a','53f08400-4f28-4b46-b767-ebf04eeeb58d',
          v_member_b,'65457b2a-a5d5-4c41-90fa-358c21aaf2c1','assigned');
  SELECT counting_private.can_write_counter_assignment(
    '46a64b12-a436-47da-bf8c-0a8de27fbd2b',v_session_a,v_member_a
  ) INTO v_policy_allowed;
  IF v_policy_allowed IS DISTINCT FROM false THEN RAISE EXCEPTION 'QA_RLS_HELPER_DID_NOT_DENY_CROSS_OPERATION_ASSIGNMENT'; END IF;
  BEGIN
    INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status)
    VALUES ('46a64b12-a436-47da-bf8c-0a8de27fbd2b',v_session_a,v_member_a,
            '28fc0cc7-d03d-4a23-8dbe-25924fafcbbd','assigned');
    RAISE EXCEPTION 'QA_GLOBAL_ASSIGNMENT_BLOCK_DID_NOT_FIRE';
  EXCEPTION WHEN SQLSTATE '23505' THEN
    IF SQLERRM<>'SESSION_MEMBER_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION' THEN RAISE; END IF;
    v_blocked:=true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'QA_GLOBAL_ASSIGNMENT_BLOCK_NOT_PROVEN'; END IF;
END;
$qa$;
ROLLBACK;
SELECT 'C2' AS test, (SELECT count(*) FROM public.count_assignments) AS assignments,
       (SELECT count(*) FROM public.count_sessions WHERE name LIKE 'QA_G10FIX%') AS qa_sessions,
       (SELECT count(*) FROM public.count_members WHERE username LIKE 'qa_g10fix%') AS qa_members,
       (SELECT count(*) FROM public.count_user_accounts WHERE display_name LIKE 'QA_G10FIX%') AS qa_accounts;


-- C2-v2: an RLS-authorized direct Supervisor assignment cannot occupy a second open operation.
BEGIN;
SET LOCAL request.jwt.claim.sub='19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c';
DO $qa$
DECLARE
  v_user uuid := 'a720bfc2-b3de-4aa6-8020-1b8ba48ed295';
  v_role uuid := '063c74e2-5ca0-41ff-b617-0ae031bf2083';
  v_member_b uuid;
  v_member_a uuid;
  v_session_a uuid;
  v_blocked boolean := false;
BEGIN
  INSERT INTO public.count_user_accounts(user_id,display_name,default_role_id,status,created_by,updated_by)
  VALUES(v_user,'QA_G10FIX Supervisor',v_role,'active',
         '19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c',
         '19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c');
  INSERT INTO public.count_members(project_id,user_id,display_name,username,role,status,role_id)
  VALUES('5086b36c-ee5d-44ae-83e0-50b76c26029a',v_user,'QA_G10FIX Supervisor',
         'qa_g10fix_supervisor_b','supervisor','active',v_role)
  RETURNING id INTO v_member_b;
  INSERT INTO public.count_members(project_id,user_id,display_name,username,role,status,role_id)
  VALUES('46a64b12-a436-47da-bf8c-0a8de27fbd2b',v_user,'QA_G10FIX Supervisor',
         'qa_g10fix_supervisor_a','supervisor','active',v_role)
  RETURNING id INTO v_member_a;

  UPDATE public.count_sessions
  SET supervisor_member_id=v_member_b
  WHERE id='53f08400-4f28-4b46-b767-ebf04eeeb58d';

  INSERT INTO public.count_sessions(project_id,name,created_by,status,branch_location_id,supervisor_member_id)
  VALUES('46a64b12-a436-47da-bf8c-0a8de27fbd2b','QA_G10FIX_C2_supervisor_second_session',
         '19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','planned',
         '28fc0cc7-d03d-4a23-8dbe-25924fafcbbd',NULL)
  RETURNING id INTO v_session_a;

  BEGIN
    UPDATE public.count_sessions
    SET supervisor_member_id=v_member_a
    WHERE id=v_session_a;
    RAISE EXCEPTION 'QA_DIRECT_SUPERVISOR_SECOND_ASSIGNMENT_NOT_BLOCKED';
  EXCEPTION WHEN SQLSTATE 'P0001' THEN
    IF SQLERRM<>'SESSION_SUPERVISOR_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION' THEN RAISE; END IF;
    v_blocked:=true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'QA_DIRECT_SUPERVISOR_GLOBAL_GUARD_NOT_PROVEN'; END IF;
END;
$qa$;
ROLLBACK;
SELECT 'C2-v2' AS test,
 (SELECT count(*) FROM public.count_sessions WHERE name='QA_G10FIX_C2_supervisor_second_session') AS qa_sessions,
 (SELECT count(*) FROM public.count_members WHERE username LIKE 'qa_g10fix_supervisor_%') AS qa_members,
 (SELECT count(*) FROM public.count_user_accounts WHERE display_name='QA_G10FIX Supervisor') AS qa_accounts;

-- C3: reject an in-progress duplicate; return the same ID when the file is committed.
BEGIN;
SET LOCAL request.jwt.claim.sub='19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c';
DO $qa$
DECLARE v_id uuid; v_second uuid; v_blocked boolean:=false; v_rows integer;
BEGIN
 v_id:=public.count_create_import_batch('5086b36c-ee5d-44ae-83e0-50b76c26029a',NULL,
   'QA_G10FIX_checksum.csv','csv','QA_G10FIX_CHECKSUM_SHA256_TEST');
 BEGIN
  v_second:=public.count_create_import_batch('5086b36c-ee5d-44ae-83e0-50b76c26029a',NULL,
   'QA_G10FIX_checksum.csv','csv','QA_G10FIX_CHECKSUM_SHA256_TEST');
  RAISE EXCEPTION 'QA_EXPECTED_PENDING_BATCH_DUPLICATE_BLOCK_DID_NOT_FIRE';
 EXCEPTION WHEN SQLSTATE '23505' THEN
  IF SQLERRM<>'DUPLICATE_IMPORT_BATCH' THEN RAISE; END IF;
  v_blocked:=true;
 END;
 IF NOT v_blocked THEN RAISE EXCEPTION 'QA_PENDING_BATCH_DUPLICATE_NOT_BLOCKED'; END IF;
 UPDATE public.count_import_batches SET status='committed' WHERE id=v_id;
 v_second:=public.count_create_import_batch('5086b36c-ee5d-44ae-83e0-50b76c26029a',NULL,
   'QA_G10FIX_checksum.csv','csv','QA_G10FIX_CHECKSUM_SHA256_TEST');
 IF v_second IS DISTINCT FROM v_id THEN RAISE EXCEPTION 'QA_COMMITTED_CHECKSUM_DID_NOT_RETURN_EXISTING_ID'; END IF;
 SELECT count(*) INTO v_rows FROM public.count_import_batches
 WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
   AND source_checksum='QA_G10FIX_CHECKSUM_SHA256_TEST';
 IF v_rows<>1 THEN RAISE EXCEPTION 'QA_EXPECTED_ONE_IMPORT_BATCH_ROW_GOT_%',v_rows; END IF;
END;
$qa$;
ROLLBACK;
SELECT 'C3' AS test, count(*) AS persistent_qa_batches
FROM public.count_import_batches WHERE source_checksum='QA_G10FIX_CHECKSUM_SHA256_TEST';

-- C4: Owner-authorized count entry UPDATE and DELETE each produce before/after audit.
BEGIN;
SET LOCAL request.jwt.claim.sub='19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c';
DO $qa$
DECLARE
 v_user uuid:='3afd644c-a491-409b-93c0-e5fe47e05d1d';
 v_role uuid:='8bce631e-2822-4041-acea-5745526c853f';
 v_member uuid; v_entry uuid; v_updates integer; v_deletes integer;
BEGIN
 INSERT INTO public.count_user_accounts(user_id,display_name,default_role_id,status,created_by,updated_by)
 VALUES(v_user,'QA_G10FIX Audit Counter',v_role,'active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c');
 INSERT INTO public.count_members(project_id,user_id,display_name,username,role,status,role_id)
 VALUES('5086b36c-ee5d-44ae-83e0-50b76c26029a',v_user,'QA_G10FIX Audit Counter',
   'qa_g10fix_audit_counter','counter','active',v_role) RETURNING id INTO v_member;
 INSERT INTO public.count_devices(project_id,member_id,device_id,device_label,status)
 VALUES('5086b36c-ee5d-44ae-83e0-50b76c26029a',v_member,'QA_G10FIX_AUDIT_DEVICE','QA audit device','active');
 UPDATE public.count_sessions SET status='active'
 WHERE id='53f08400-4f28-4b46-b767-ebf04eeeb58d';
 INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status)
 VALUES('5086b36c-ee5d-44ae-83e0-50b76c26029a','53f08400-4f28-4b46-b767-ebf04eeeb58d',v_member,NULL,'assigned');
 PERFORM set_config('request.jwt.claim.sub',v_user::text,true);
 INSERT INTO public.count_entries(session_id,project_id,member_id,client_event_id,quantity,unit,device_id,entry_kind,raw_branch_barcode)
 VALUES('53f08400-4f28-4b46-b767-ebf04eeeb58d','5086b36c-ee5d-44ae-83e0-50b76c26029a',
   v_member,'8f0a3bb7-6b3d-4a99-92c4-cfae0e700001',0,'pcs','QA_G10FIX_AUDIT_DEVICE','count','QA_G10FIX_UNKNOWN_BRANCH')
 RETURNING id INTO v_entry;
 UPDATE public.count_entries SET note='QA_G10FIX_UPDATED_NOTE' WHERE id=v_entry;
 SELECT count(*) INTO v_updates FROM public.count_audit_log
 WHERE entity_type='entry' AND entity_id=v_entry AND action='entry.updated'
   AND actor_id=v_user AND details->'before' IS NOT NULL
   AND details->'after'->>'note'='QA_G10FIX_UPDATED_NOTE';
 IF v_updates<1 THEN RAISE EXCEPTION 'QA_ENTRY_UPDATE_AUDIT_MISSING_OR_INCOMPLETE'; END IF;
 DELETE FROM public.count_entries WHERE id=v_entry;
 SELECT count(*) INTO v_deletes FROM public.count_audit_log
 WHERE entity_type='entry' AND entity_id=v_entry AND action='entry.deleted'
   AND actor_id=v_user AND details->'before' IS NOT NULL
   AND details->'after'='null'::jsonb;
 IF v_deletes<1 THEN RAISE EXCEPTION 'QA_ENTRY_DELETE_AUDIT_MISSING_OR_INCOMPLETE'; END IF;
END;
$qa$;
ROLLBACK;
SELECT 'C4' AS test,
 (SELECT count(*) FROM public.count_entries) AS persistent_entries,
 (SELECT count(*) FROM public.count_audit_log WHERE details->>'audit_source'='count_entries_mutation_trigger') AS persistent_audit_rows,
 (SELECT count(*) FROM public.count_devices WHERE device_id LIKE 'QA_G10FIX%') AS persistent_qa_devices;

-- C1: release RPC direct call, assignment paused, project membership active,
-- effective availability recalculated as available; owner actor is intentionally
-- redacted (actor_id NULL) by the existing release RPC audit contract.
BEGIN;
SET LOCAL request.jwt.claim.sub='19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c';
DO $qa$
DECLARE
 v_user uuid:='3afd644c-a491-409b-93c0-e5fe47e05d1d';
 v_role uuid:='8bce631e-2822-4041-acea-5745526c853f';
 v_member uuid; v_result jsonb; v_assignment_status text; v_membership_status text;
 v_audit_count integer; v_audit_actor uuid;
BEGIN
 INSERT INTO public.count_user_accounts(user_id,display_name,default_role_id,status,created_by,updated_by)
 VALUES(v_user,'QA_G10FIX Release Counter',v_role,'active','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c','19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c');
 INSERT INTO public.count_members(project_id,user_id,display_name,username,role,status,role_id)
 VALUES('5086b36c-ee5d-44ae-83e0-50b76c26029a',v_user,'QA_G10FIX Release Counter',
   'qa_g10fix_release_counter','counter','active',v_role) RETURNING id INTO v_member;
 INSERT INTO public.count_assignments(project_id,session_id,member_id,location_id,status)
 VALUES('5086b36c-ee5d-44ae-83e0-50b76c26029a','53f08400-4f28-4b46-b767-ebf04eeeb58d',v_member,NULL,'assigned');
 v_result:=public.count_release_member_from_project_operations('5086b36c-ee5d-44ae-83e0-50b76c26029a',v_member);
 IF v_result->>'project_id'<>'5086b36c-ee5d-44ae-83e0-50b76c26029a'
   OR v_result->>'member_id'<>v_member::text
   OR v_result->>'availability_after_release'<>'available' THEN
   RAISE EXCEPTION 'QA_RELEASE_RPC_RESPONSE_MISMATCH: %',v_result;
 END IF;
 SELECT status INTO v_assignment_status FROM public.count_assignments WHERE member_id=v_member;
 SELECT status INTO v_membership_status FROM public.count_members WHERE id=v_member;
 SELECT count(*) INTO v_audit_count FROM public.count_audit_log
 WHERE action='member.released_from_operations' AND entity_type='member' AND entity_id=v_member
   AND details->>'account_status_unchanged'='true'
   AND details->>'project_membership_status_unchanged'='true';
 SELECT actor_id INTO v_audit_actor FROM public.count_audit_log
 WHERE action='member.released_from_operations' AND entity_type='member' AND entity_id=v_member
 ORDER BY created_at DESC LIMIT 1;
 IF v_assignment_status IS DISTINCT FROM 'paused'
   OR v_membership_status IS DISTINCT FROM 'active'
   OR v_audit_count<>1 OR v_audit_actor IS NOT NULL THEN
   RAISE EXCEPTION 'QA_RELEASE_STATE_OR_AUDIT_MISMATCH';
 END IF;
END;
$qa$;
ROLLBACK;
SELECT 'C1' AS test,
 (SELECT count(*) FROM public.count_assignments) AS persistent_assignments,
 (SELECT count(*) FROM public.count_members WHERE username LIKE 'qa_g10fix%') AS persistent_qa_members,
 (SELECT count(*) FROM public.count_user_accounts WHERE display_name LIKE 'QA_G10FIX%') AS persistent_qa_accounts;

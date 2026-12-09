-- Read-only verifier for LVE-2026-12-09 Counter effective My Log and append-only corrections.
DO $verify$
DECLARE
  v_def text;
  v_update boolean;
  v_delete boolean;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='count_entries' AND column_name='entry_kind'
  ) THEN RAISE EXCEPTION 'COUNTER_ENTRY_KIND_COLUMN_MISSING'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='public' AND table_name='count_entries' AND column_name='correction_target_quantity'
  ) THEN RAISE EXCEPTION 'COUNTER_CORRECTION_TARGET_COLUMN_MISSING'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid='public.count_entries'::regclass
      AND conname='count_entries_quantity_check'
      AND pg_get_constraintdef(oid) LIKE '%entry_kind%'
  ) THEN RAISE EXCEPTION 'COUNTER_SIGNED_CORRECTION_CHECK_MISSING'; END IF;

  SELECT pg_get_functiondef('public.count_get_counter_my_log(uuid,text)'::regprocedure)
  INTO v_def;
  IF v_def NOT LIKE '%member_effective_counts%'
     OR v_def NOT LIKE '%count.entry.create%'
     OR v_def NOT LIKE '%count_devices%' THEN
    RAISE EXCEPTION 'COUNTER_MY_LOG_SCOPE_OR_EFFECTIVE_QUERY_INVALID';
  END IF;

  SELECT pg_get_functiondef('public.count_record_correction_entry(uuid,uuid,uuid,numeric,text,uuid,text)'::regprocedure)
  INTO v_def;
  IF v_def NOT LIKE '%SECURITY DEFINER%'
     OR v_def NOT LIKE '%pg_advisory_xact_lock%'
     OR v_def NOT LIKE '%counting_private.member_effective_counts%'
     OR v_def NOT LIKE '%entry_kind%'
     OR v_def NOT LIKE '%correction_target_quantity%' THEN
    RAISE EXCEPTION 'COUNTER_CORRECTION_RPC_INVALID';
  END IF;
  IF has_function_privilege('anon','public.count_record_correction_entry(uuid,uuid,uuid,numeric,text,uuid,text)','EXECUTE')
     OR NOT has_function_privilege('authenticated','public.count_record_correction_entry(uuid,uuid,uuid,numeric,text,uuid,text)','EXECUTE') THEN
    RAISE EXCEPTION 'COUNTER_CORRECTION_RPC_ACL_INVALID';
  END IF;
  IF has_function_privilege('anon','public.count_get_counter_my_log(uuid,text)','EXECUTE')
     OR NOT has_function_privilege('authenticated','public.count_get_counter_my_log(uuid,text)','EXECUTE') THEN
    RAISE EXCEPTION 'COUNTER_MY_LOG_RPC_ACL_INVALID';
  END IF;

  SELECT has_table_privilege('authenticated','public.count_entries','UPDATE'),
         has_table_privilege('authenticated','public.count_entries','DELETE')
  INTO v_update,v_delete;
  IF v_update OR v_delete THEN
    RAISE EXCEPTION 'COUNT_ENTRIES_APPEND_ONLY_PRIVILEGE_BROKEN';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public' AND tablename='count_entries'
      AND policyname='count_entries_insert'
      AND with_check LIKE '%entry_kind%'
  ) THEN
    RAISE EXCEPTION 'COUNTER_DIRECT_INSERT_MUST_REMAIN_COUNT_ONLY';
  END IF;

  RAISE NOTICE 'PASS: effective member My Log RPC, signed correction append RPC, ACL, and append-only grants.';
END;
$verify$;

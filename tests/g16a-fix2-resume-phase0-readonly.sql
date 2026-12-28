-- G16-A-FIX-2-RESUME Phase 0 — read-only position and scope proof.
-- Staging only. No fixture creation, writes, DDL, or state changes.

-- Applied source migration versions: compare filename prefixes against the ledger.
SELECT version, name
FROM supabase_migrations.schema_migrations
WHERE name IN (
  'countflow_g16a_fix2_supervisor_project_session_read_scope_v1',
  'countflow_g16a_fix2_resume_supervisor_open_session_read_v1'
)
ORDER BY version;

-- Open-state vocabulary used by Supervisor Today and enforced by the read helper.
SELECT status, count(*) AS rows
FROM public.count_sessions
GROUP BY status
ORDER BY status;

SELECT p.proname, pg_get_function_identity_arguments(p.oid) AS arguments,
       p.prosecdef AS security_definer,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
JOIN pg_namespace n ON n.oid=p.pronamespace
WHERE n.nspname='counting_private'
  AND p.proname IN (
    'can_read_supervisor_session',
    'can_read_count_session',
    'can_read_count_entry',
    'is_open_count_session',
    'supervisor_can_read_counter_presence',
    'can_access_countflow_topic'
  )
ORDER BY p.proname, arguments;

-- Session-scoped read policies touched by D-RLS.
SELECT schemaname, tablename, policyname, cmd, qual
FROM pg_policies
WHERE (schemaname='public' AND tablename IN (
  'count_sessions','count_expected_balances','count_products','count_entry_images',
  'count_entries','count_session_product_costs','count_exports','count_alerts',
  'count_devices','count_locations','count_recount_tasks','count_shelf_images'
))
OR (schemaname='storage' AND tablename='objects'
    AND policyname IN ('count_evidence_read','count_exports_storage_read'))
ORDER BY schemaname, tablename, policyname;

-- QA_G16A2 residue check; every count must be zero before a new rollback-only run.
SELECT 'sessions' AS table_name, count(*) AS qa_rows
FROM public.count_sessions WHERE id::text LIKE 'b2600000-%'
UNION ALL
SELECT 'accounts', count(*) FROM public.count_user_accounts
WHERE display_name LIKE 'QA_G16A2%'
UNION ALL
SELECT 'members', count(*) FROM public.count_members
WHERE username LIKE 'qa_g16a2_%'
UNION ALL
SELECT 'products', count(*) FROM public.count_products
WHERE barcode LIKE 'QA_G16A2%'
UNION ALL
SELECT 'expected_balances', count(*) FROM public.count_expected_balances eb
JOIN public.count_sessions s ON s.id=eb.session_id
WHERE s.id::text LIKE 'b2600000-%'
UNION ALL
SELECT 'entries', count(*) FROM public.count_entries
WHERE scan_code LIKE 'QA_G16A2%'
UNION ALL
SELECT 'assignments', count(*) FROM public.count_assignments a
JOIN public.count_sessions s ON s.id=a.session_id
WHERE s.id::text LIKE 'b2600000-%'
UNION ALL
SELECT 'audit', count(*) FROM public.count_audit_log
WHERE entity_id='b2600000-0000-4000-8000-000000000001'
ORDER BY table_name;

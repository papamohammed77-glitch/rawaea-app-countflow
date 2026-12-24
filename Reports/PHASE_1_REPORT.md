# Phase 1 Completion Report — RLS Owner Override & Supervisor Project Scope

### 1. Executive Summary (2 lines)
Goal: apply Owner override RLS policies to `count_entries`, `count_sessions`, and `count_expected_balances`, and restrict Supervisor entry visibility to projects where the authenticated user has an active Supervisor membership.  
Achieved? **PARTIAL** — the migration is applied and policy, grant, trigger-enabled, and migration-ledger state are SQL-verified; authenticated UI/role-behavior testing has not been performed.

### 2. Proof of Implementation (With Evidence)

**Database — exact Step 1 investigation output**

```sql
SELECT column_name
FROM information_schema.columns
WHERE table_name = 'count_members'
  AND column_name IN ('user_id', 'auth_id', 'id');
```

```text
id
user_id
```

A broader live column read verified `count_members.role` is also present as text and NOT NULL. The FK query returned:

```text
count_members_user_id_fkey:
FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
```

Thus the correct membership fields are `user_id` (Auth identity) and `role` (the role value `supervisor` exists); they were verified before migration.

**Database — post-migration RLS policies**

Query:

```sql
SELECT tablename, policyname, permissive, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname='public'
  AND tablename IN ('count_entries','count_sessions','count_expected_balances')
ORDER BY tablename, policyname;
```

Exact returned rows:

```json
[
  {"tablename":"count_entries","policyname":"Owner full access entries","permissive":"PERMISSIVE","roles":"{authenticated}","cmd":"ALL","qual":"counting_private.is_platform_owner()","with_check":"counting_private.is_platform_owner()"},
  {"tablename":"count_entries","policyname":"Supervisor sees own project entries","permissive":"PERMISSIVE","roles":"{authenticated}","cmd":"SELECT","qual":"(counting_private.can_read_count_entry(project_id, member_id, session_id, location_id) AND (EXISTS ( SELECT 1\\n   FROM count_members supervisor_membership\\n  WHERE ((supervisor_membership.user_id = ( SELECT auth.uid() AS uid)) AND (supervisor_membership.role = 'supervisor'::text) AND (supervisor_membership.status = 'active'::text) AND (supervisor_membership.project_id = count_entries.project_id) AND counting_private.has_project_permission(count_entries.project_id, 'count.entry.read'::text)))))","with_check":null},
  {"tablename":"count_entries","policyname":"count_entries_insert","permissive":"PERMISSIVE","roles":"{authenticated}","cmd":"INSERT","qual":null,"with_check":"counting_private.can_insert_count_entry(project_id, session_id, product_id, location_id, member_id, client_event_id, quantity, unit, device_id, counted_at, revision, count_round, entry_kind, correction_action, correction_target_quantity, supersedes_id, recount_task_id)"},
  {"tablename":"count_entries","policyname":"count_entries_other_authorized_read","permissive":"PERMISSIVE","roles":"{authenticated}","cmd":"SELECT","qual":"((NOT counting_private.is_supervisor(project_id)) AND counting_private.can_read_count_entry(project_id, member_id, session_id, location_id))","with_check":null},
  {"tablename":"count_expected_balances","policyname":"Owner full access balances","permissive":"PERMISSIVE","roles":"{authenticated}","cmd":"ALL","qual":"counting_private.is_platform_owner()","with_check":"counting_private.is_platform_owner()"},
  {"tablename":"count_expected_balances","policyname":"count_expected_delete","permissive":"PERMISSIVE","roles":"{authenticated}","cmd":"DELETE","qual":"counting_private.is_platform_owner()","with_check":null},
  {"tablename":"count_expected_balances","policyname":"count_expected_insert","permissive":"PERMISSIVE","roles":"{authenticated}","cmd":"INSERT","qual":null,"with_check":"counting_private.is_platform_owner()"},
  {"tablename":"count_expected_balances","policyname":"count_expected_read","permissive":"PERMISSIVE","roles":"{authenticated}","cmd":"SELECT","qual":"(counting_private.is_platform_owner() OR counting_private.is_supervisor(project_id))","with_check":null},
  {"tablename":"count_expected_balances","policyname":"count_expected_update","permissive":"PERMISSIVE","roles":"{authenticated}","cmd":"UPDATE","qual":"counting_private.is_platform_owner()","with_check":"counting_private.is_platform_owner()"},
  {"tablename":"count_sessions","policyname":"Owner full access sessions","permissive":"PERMISSIVE","roles":"{authenticated}","cmd":"ALL","qual":"counting_private.is_platform_owner()","with_check":"counting_private.is_platform_owner()"},
  {"tablename":"count_sessions","policyname":"count_sessions_delete","permissive":"PERMISSIVE","roles":"{authenticated}","cmd":"DELETE","qual":"counting_private.is_platform_owner()","with_check":null},
  {"tablename":"count_sessions","policyname":"count_sessions_insert","permissive":"PERMISSIVE","roles":"{authenticated}","cmd":"INSERT","qual":null,"with_check":"(counting_private.is_platform_owner() OR ((created_by = ( SELECT auth.uid() AS uid)) AND counting_private.has_project_permission(project_id, 'operation.create'::text)))"},
  {"tablename":"count_sessions","policyname":"count_sessions_read","permissive":"PERMISSIVE","roles":"{authenticated}","cmd":"SELECT","qual":"counting_private.can_read_count_session(id)","with_check":null},
  {"tablename":"count_sessions","policyname":"count_sessions_update","permissive":"PERMISSIVE","roles":"{authenticated}","cmd":"UPDATE","qual":"(counting_private.is_platform_owner() OR counting_private.has_project_permission(project_id, 'operation.manage'::text))","with_check":"(counting_private.is_platform_owner() OR counting_private.has_project_permission(project_id, 'operation.manage'::text))"}
]
```

**Database — RLS enabled flags**

Query:

```sql
SELECT c.relname AS table_name, c.relrowsecurity AS rls_enabled, c.relforcerowsecurity AS force_rls
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public'
  AND c.relname IN ('count_entries','count_sessions','count_expected_balances')
ORDER BY c.relname;
```

Exact output:

```json
[
  {"table_name":"count_entries","rls_enabled":true,"force_rls":false},
  {"table_name":"count_expected_balances","rls_enabled":true,"force_rls":false},
  {"table_name":"count_sessions","rls_enabled":true,"force_rls":false}
]
```

**Database — authenticated table privileges**

Query:

```sql
SELECT c.relname AS table_name,
       has_table_privilege('authenticated', c.oid, 'SELECT') AS auth_select,
       has_table_privilege('authenticated', c.oid, 'INSERT') AS auth_insert,
       has_table_privilege('authenticated', c.oid, 'UPDATE') AS auth_update,
       has_table_privilege('authenticated', c.oid, 'DELETE') AS auth_delete
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public'
  AND c.relname IN ('count_entries','count_sessions','count_expected_balances')
ORDER BY c.relname;
```

Exact output:

```json
[
  {"table_name":"count_entries","auth_select":true,"auth_insert":true,"auth_update":true,"auth_delete":true},
  {"table_name":"count_expected_balances","auth_select":true,"auth_insert":true,"auth_update":true,"auth_delete":true},
  {"table_name":"count_sessions","auth_select":true,"auth_insert":true,"auth_update":true,"auth_delete":true}
]
```

These are table-level grants to the shared `authenticated` role. They do not prove every user can affect every row; RLS remains enabled and controls row access.

**Database — trigger enabled-state proof**

Query:

```sql
SELECT c.relname AS table_name, t.tgname AS trigger_name,
       t.tgenabled AS enabled_code,
       CASE t.tgenabled WHEN 'O' THEN 'ENABLED' WHEN 'D' THEN 'DISABLED' WHEN 'R' THEN 'REPLICA' WHEN 'A' THEN 'ALWAYS' END AS enabled_status,
       pg_get_triggerdef(t.oid) AS definition
FROM pg_trigger t
JOIN pg_class c ON c.oid=t.tgrelid
JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public'
  AND c.relname IN ('count_entries','count_sessions','count_expected_balances')
  AND NOT t.tgisinternal
ORDER BY c.relname,t.tgname;
```

Exact rows (all are enabled with `tgenabled='O'`):

```json
[
  {"table_name":"count_entries","trigger_name":"aaa_resolve_count_entry_identifiers","enabled_code":"O","enabled_status":"ENABLED","definition":"CREATE TRIGGER aaa_resolve_count_entry_identifiers AFTER INSERT ON public.count_entries FOR EACH ROW EXECUTE FUNCTION resolve_new_count_entry_identifiers()"},
  {"table_name":"count_entries","trigger_name":"count_entries_auto_anomaly_alerts","enabled_code":"O","enabled_status":"ENABLED","definition":"CREATE TRIGGER count_entries_auto_anomaly_alerts AFTER INSERT ON public.count_entries FOR EACH ROW EXECUTE FUNCTION counting_private.emit_count_entry_alerts()"},
  {"table_name":"count_entries","trigger_name":"count_entries_auto_anomaly_alerts_on_resolution","enabled_code":"O","enabled_status":"ENABLED","definition":"CREATE TRIGGER count_entries_auto_anomaly_alerts_on_resolution AFTER UPDATE OF product_id, location_id ON public.count_entries FOR EACH ROW WHEN (((new.product_id IS NOT NULL) AND (new.location_id IS NOT NULL))) EXECUTE FUNCTION counting_private.emit_count_entry_alerts()"},
  {"table_name":"count_entries","trigger_name":"count_entries_queue_barrier_guard","enabled_code":"O","enabled_status":"ENABLED","definition":"CREATE TRIGGER count_entries_queue_barrier_guard BEFORE INSERT ON public.count_entries FOR EACH ROW EXECUTE FUNCTION counting_private.guard_count_entry_queue_barrier()"},
  {"table_name":"count_entries","trigger_name":"count_entries_unit_conversion_guard","enabled_code":"O","enabled_status":"ENABLED","definition":"CREATE TRIGGER count_entries_unit_conversion_guard BEFORE INSERT OR UPDATE OF product_id, quantity, unit ON public.count_entries FOR EACH ROW EXECUTE FUNCTION counting_private.set_count_entry_unit_factor()"},
  {"table_name":"count_entries","trigger_name":"count_entries_unknown_scope_guard","enabled_code":"O","enabled_status":"ENABLED","definition":"CREATE TRIGGER count_entries_unknown_scope_guard BEFORE INSERT ON public.count_entries FOR EACH ROW EXECUTE FUNCTION counting_private.guard_unknown_count_entry_scope()"},
  {"table_name":"count_entries","trigger_name":"countflow_broadcast_changes_trigger","enabled_code":"O","enabled_status":"ENABLED","definition":"CREATE TRIGGER countflow_broadcast_changes_trigger AFTER INSERT ON public.count_entries FOR EACH ROW EXECUTE FUNCTION countflow_broadcast_changes()"},
  {"table_name":"count_expected_balances","trigger_name":"count_expected_balances_snapshot_guard","enabled_code":"O","enabled_status":"ENABLED","definition":"CREATE TRIGGER count_expected_balances_snapshot_guard BEFORE INSERT OR DELETE OR UPDATE ON public.count_expected_balances FOR EACH ROW EXECUTE FUNCTION counting_private.guard_expected_balance_mutation()"},
  {"table_name":"count_expected_balances","trigger_name":"count_expected_balances_touch_updated_at","enabled_code":"O","enabled_status":"ENABLED","definition":"CREATE TRIGGER count_expected_balances_touch_updated_at BEFORE UPDATE ON public.count_expected_balances FOR EACH ROW EXECUTE FUNCTION counting_private.touch_updated_at()"},
  {"table_name":"count_sessions","trigger_name":"count_sessions_lifecycle_guard","enabled_code":"O","enabled_status":"ENABLED","definition":"CREATE TRIGGER count_sessions_lifecycle_guard BEFORE INSERT OR UPDATE ON public.count_sessions FOR EACH ROW EXECUTE FUNCTION counting_private.guard_session_lifecycle()"},
  {"table_name":"count_sessions","trigger_name":"count_sessions_touch_updated_at","enabled_code":"O","enabled_status":"ENABLED","definition":"CREATE TRIGGER count_sessions_touch_updated_at BEFORE UPDATE ON public.count_sessions FOR EACH ROW EXECUTE FUNCTION counting_private.touch_updated_at()"},
  {"table_name":"count_sessions","trigger_name":"countflow_audit_row_change","enabled_code":"O","enabled_status":"ENABLED","definition":"CREATE TRIGGER countflow_audit_row_change AFTER INSERT OR DELETE OR UPDATE ON public.count_sessions FOR EACH ROW EXECUTE FUNCTION counting_private.audit_countflow_row_change()"},
  {"table_name":"count_sessions","trigger_name":"countflow_broadcast_changes_trigger","enabled_code":"O","enabled_status":"ENABLED","definition":"CREATE TRIGGER countflow_broadcast_changes_trigger AFTER INSERT OR DELETE OR UPDATE ON public.count_sessions FOR EACH ROW EXECUTE FUNCTION countflow_broadcast_changes()"}
]
```

This proves that these triggers are enabled, not that their effects were exercised by a data mutation in this phase.

**Database — applied migration and zero-row baseline**

```sql
SELECT version
FROM supabase_migrations.schema_migrations
WHERE version='20261213141329';
```

```json
[{"version":"20261213141329"}]
```

```sql
SELECT 'count_entries' AS table_name,count(*)::bigint AS rows FROM public.count_entries
UNION ALL SELECT 'count_sessions',count(*)::bigint FROM public.count_sessions
UNION ALL SELECT 'count_expected_balances',count(*)::bigint FROM public.count_expected_balances
ORDER BY table_name;
```

```json
[
  {"table_name":"count_entries","rows":0},
  {"table_name":"count_expected_balances","rows":0},
  {"table_name":"count_sessions","rows":0}
]
```

**Code / SQL migration evidence**

No application HTML/JavaScript was changed. The migration file is:

`database/migrations/20261213141329_countflow_owner_override_supervisor_project_entries_v1.sql`

Exact relevant line ranges:
- Lines 13–20: Owner ALL policy on `count_entries`.
- Lines 22–29: Owner ALL policy on `count_sessions`.
- Lines 31–38: Owner ALL policy on `count_expected_balances`.
- Lines 40–60: Supervisor SELECT policy tied to active `count_members.user_id = auth.uid()`, `role='supervisor'`, and matching `project_id`.
- Lines 62–72: retained authorized read policy for non-Supervisor readers.
- Lines 76–77: SQL table grants needed for Owner DML.

The proposed `is_platform_owner(auth.uid())` call was corrected to the existing `counting_private.is_platform_owner()` function (zero arguments; internally reads `auth.uid()`).

### 3. Testing & Validation

**How tested**
- Applied the migration to `rawaea-staging`.
- Re-ran SELECT-only queries against `pg_policies`, `pg_class.relrowsecurity`, `has_table_privilege`, `pg_trigger.tgenabled`, and `supabase_migrations.schema_migrations`.
- Re-read the committed migration file and confirmed its exact source content.
- Checked target table counts; no QA/business rows were inserted, updated, or deleted for this report.
- Browser control available in this session is read-only tab listing/context inspection; it has no interactive click/type/navigation action.

**Exact result**
- Migration `20261213141329` is present in the migration ledger.
- All three Owner policies and the Supervisor project-entry policy are present.
- The old `count_entries_read` policy is absent; the existing Counter INSERT policy and a separate non-Supervisor authorized SELECT path remain.
- RLS is enabled on all three target tables.
- The required table privileges exist for `authenticated`; RLS remains the row gate.
- All 13 non-internal triggers on the target tables have `tgenabled='O'`.
- All three target tables returned 0 rows.

**UI / role behavior:** Could not test via UI. Tested via SQL and it passed **for migration registration, policy catalog presence, RLS flags, grants, and trigger enabled state only**. Actual Owner DML, Supervisor row-level visibility/denial, Counter access, and Auditor access were not exercised as authenticated application identities. The phase is therefore not proven 100% functional.

### 4. Blockers & Deviations (Crucial)

1. **Owner helper signature:** live schema does not contain `is_platform_owner(auth.uid())`; the actual helper is `counting_private.is_platform_owner()`. The migration uses the verified signature.
2. **Permissive-policy OR behavior:** retaining the broad old `count_entries_read` while adding another permissive SELECT policy would not isolate supervisors. It was replaced by the Supervisor project-scope predicate and a dedicated fallback predicate for non-Supervisor authorized readers.
3. **Table grants vs RLS:** RLS policies do not grant SQL table privileges. UPDATE/DELETE grants on `count_entries` and all DML grants on `count_expected_balances` were added for `authenticated`, with RLS policies still limiting sensitive row operations to the Owner.
4. The requested legacy policy names `count_entries_no_update`, `count_entries_no_delete`, and `Supervisors can see all entries` were absent; their `DROP POLICY IF EXISTS` operations were no-ops.
5. **Scope limitation:** this Supervisor isolation is project-scoped. A Supervisor with an active membership in a project can see the entries in that project across its sessions. `count_sessions_read` remains project-permission based; per-supervisor/per-session isolation is not implemented.
6. The existing `count_expected_read` continues to permit its existing Supervisor project read scope.
7. `count_expected_balances_snapshot_guard` and `count_sessions_lifecycle_guard` remain enabled and unchanged. The Owner RLS policies do not bypass these business-rule triggers.
8. No authenticated UI/role test, real Owner DML test, cross-project denial test, or trigger-effect test was run. The relevant tables had no rows at verification time.
9. CI was not run. This proof report is documentation-only; no application code changed.

**Overall status: PARTIAL.** Migration implementation and database catalog verification are complete. Authenticated behavior acceptance and any required same-project session isolation remain open.

### 5. Handover State (For the Next Assistant)

The required `CURRENT_STATE.md` phrase is recorded:

```text
Phase 1 completed. Proceeding to Phase 2.
```

**Qualification:** this phrase marks completion of the Phase 1 implementation/catalog-verification checkpoint. It is not a 100% functional sign-off. The overall proof status remains **PARTIAL**; Phase 2 has not started.

**Very next step in Phase 2**
1. Confirm whether the intended Supervisor isolation boundary is project-level (implemented) or per-supervisor/per-session (not implemented).
2. Secure authenticated test sessions for Owner, two Supervisors, Counter, and Auditor.
3. With at least two project scopes and a safe approved rollback-only fixture, test Owner permitted DML, Supervisor same-project read, Supervisor out-of-project denial, Counter assigned-scope access, and Auditor review access.
4. Do not add UI features that assume stronger session isolation until that access contract is decided and verified.

Last verified pre-report HEAD: `3968bb2c68a5989e04814e49791afec31130c81a`; branch `main` only. Migration version: `20261213141329`. The report commit is intended to change only `Reports/PHASE_1_REPORT.md` and `CURRENT_STATE.md`. No data rows, application code, branches, or temporary files are created by this proof-report task.

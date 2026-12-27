# Phase 1 — Owner Authority & Employee Isolation Audit (Read-only)

**Date:** 15 December 2026  
**Status:** BACKEND OWNER/EMPLOYEE AUTHORIZATION EVIDENCE SUBSTANTIALLY COMPLETE; REAL DEPLOYED EMPLOYEE-BROWSER ACCEPTANCE OPEN. One narrowly scoped anon-grant remediation was applied and verified; no blanket grants or broad policy changes.  
**Database:** `rawaea-staging` (`hfzznsiprnwkpayskzhu`) — PostgreSQL 17.6.1.  
**Code baseline:** `main` HEAD at start `3c2ef0a70e2ef2a42f80ee56ed07c904b78df814`.

## 1. Verified positive controls

- CountFlow base tables returned by the live inventory have RLS enabled.
- The internal Owner identity function is `counting_private.is_platform_owner()`; the browser-facing wrapper is `public.count_is_platform_owner()`. Both are SECURITY DEFINER; anon cannot execute either; authenticated can.
- `counting_private.has_project_permission(project, permission)` explicitly allows the authenticated active CountFlow Owner before checking employee memberships. `has_client_permission` also has an Owner bypass.
- `counting_private.is_supervisor(project)` includes the platform Owner, so policies that use this helper can allow Owner operations without granting the employee a supervisor role.
- The four CountFlow views inspected use `security_invoker=true`; two also use `security_barrier=true`.
- All four Storage buckets are private. Existing object policies scope reads/writes by bucket, object path, project/session/member and Owner/supervisor checks. No Storage changes made.

## 2. Authorization gaps and intentional restrictions

The following are **policy/grant review targets**, not permission to grant blanket CRUD:

| Entity group | Live policy observation | Required decision |
|---|---|---|
| Projects / Clients | Owner read/insert/update; no direct Owner DELETE policy observed | Add safe delete only if dependency-aware archival/delete workflow is approved |
| Teams / team members / session teams | Some tables expose read-only policies and/or no direct authenticated write grant | Verify Admin workflows use safe Owner RPCs or need Owner CRUD |
| Permissions catalog | Read-only policy | Keep catalog immutable to employees; decide if Owner edits it through migrations only |
| Count entries | Owner ALL policy; counters remain constrained by insert policy | Preserve event/audit semantics; no destructive rewrite of counter history without explicit correction protocol |
| Expected balances / sessions / catalog products | Existing Owner ALL policies (plus table-specific policies) | Preserve tested protections and generated-column/trigger semantics |
| Alerts / devices / client products / exports / costs | Some Owner/supervisor paths exist but direct DELETE policy is absent | Determine whether delete is appropriate or lifecycle should be status/archive |
| Audit logs / reconciliation outputs / image evidence | Insert/read-only or constrained policies | Treat as evidence/derived records unless an approved retention/correction design says otherwise |
| Presence / user accounts / shelf evidence | Self-write or read/insert-only paths; no general Owner CRUD policy observed in the simple policy scan | Verify intended Owner admin operations and object deletion dependencies |
| Legacy pending-intake tables | Read-only RLS policies; new unknown-barcode path writes directly to `count_entries` | Keep legacy data safe; later converge Supervisor/Monitor without blind deletion |

**Important:** a missing explicit Owner policy in one table is not automatically a vulnerability or defect. It may be intentionally immutable, a view, a generated record, or managed through a SECURITY DEFINER RPC. Each entity must be traced through UI → RPC → RLS → grants → triggers/FKs before a change.

## 3. Security finding outside CountFlow scope

Supabase security advisor reports **65 public tables with RLS disabled**. The inventory includes generic ERP tables such as customers, orders, inventory, treasury, and accounting. The advisor warns that these tables may be reachable through anon/authenticated API roles. They are not `count_*` entities and are explicitly deferred by the CountFlow Constitution. **No remediation SQL was run.** Do not enable RLS or change grants on them without a separate system-owner-approved, table-specific plan.

A further advisor warning reports multiple SECURITY DEFINER RPCs executable by authenticated users (and some by anon) and leaked-password protection disabled. These need ownership/system-boundary classification; no blanket revoke or Auth setting change was made.

## 4. Immediate unresolved test cases

1. Real Owner login: verify License/Security, Audit, Cockpit and all Owner-only controls are present.
2. Employee login for each app role: verify those controls are absent, not merely hidden by navigation.
3. Direct URL/DOM invocation: employee cannot open Owner views or call their data loaders.
4. Direct PostgREST/RPC calls: employee cannot read or mutate platform-wide data by bypassing the UI.
5. Role escalation: employee/system manager cannot grant Owner identity or Owner-only permissions to self/others.
6. Owner CRUD tests: per-table operation matrix, excluding immutable/audit/event evidence and operations constrained by FK or lifecycle safeguards.
7. Storage tests: Owner access versus supervisor/project scope and counter-owned evidence.

## 5. Safety boundary and remediation record

The original discovery inventory was read-only. One narrowly scoped security remediation has since been applied: revoke the unnecessary anon SELECT grant on public.count_team_overview. It is recorded in migration database/migrations/20261215124234_countflow_revoke_anon_team_overview_view_access_v1.sql and live-verified (anon=false, authenticated=true). No blanket GRANT, broad RLS change, new table, new bucket, new branch, or non-CountFlow table change was made. Employee tests were transactionally rolled back. The separate Owner operation-creation probe was fully rolled back and verified absent. Existing QA_P3_ fixtures remain pending the Owner's browser confirmation.

**Next:** complete deployed employee-browser acceptance; agree an auditable Owner override model before touching snapshot/lifecycle triggers; complete the mandatory Owner Cockpit click and QA cleanup under Constitution §15. Phase 1 is not fully closed.


## 6. Exact authenticated table-grant gaps (second read-only query)

The live privilege query confirms the following CountFlow base tables do **not** grant authenticated users all four direct table privileges (SELECT/INSERT/UPDATE/DELETE). Because table privileges are checked before RLS, an Owner policy alone cannot make a missing direct operation possible. Some of these tables may intentionally be RPC-managed or immutable; source call-site tracing is required before changing grants.

- No authenticated SELECT/INSERT/UPDATE on: `count_catalog_products`, `count_client_members`, `count_client_products`, `count_clients`, `count_devices`, `count_location_barcode_aliases`, `count_platform_settings`, `count_product_barcode_aliases`, `count_roles`.
- No authenticated INSERT/UPDATE/DELETE on: `count_audit_log` (SELECT/INSERT only; UPDATE/DELETE intentionally absent).
- No authenticated INSERT/UPDATE/DELETE on: `count_client_audit_log` (SELECT only in the observed grants; audit semantics require preservation).
- No authenticated UPDATE/DELETE on: `count_reconciliation_lines` (read/insert only; derived result evidence).
- No authenticated SELECT on: `count_reconciliation_runs`, `count_recount_tasks` (write grants exist; read may be through views/RPCs).
- No authenticated INSERT/UPDATE/DELETE on: `count_permissions`, `count_session_product_costs`, `count_session_team_members`, `count_session_teams`, `count_team_members`, `count_teams`, `count_user_accounts`, `count_user_audit_log` (varies by table; inspect each exact boolean matrix before action).
- `count_presence` has INSERT/UPDATE/DELETE grants but no SELECT grant; RLS policies are self-write/read-scoped. This asymmetry must be checked against its client workflow.
- `count_catalog_products` has DELETE privilege only; this aligns with the recent Owner-delete migration but means direct Owner SELECT/INSERT/UPDATE require the existing API/RPC path or additional grants.
- `count_platform_settings` has no direct authenticated SELECT/INSERT/UPDATE/DELETE grant despite Owner RLS read/update policies; verify the credential/settings workflows use the intended protected RPC path.

## 7. Owner audit suppression is a governance gap

Live trigger inspection confirms `count_audit_skip_platform_owner_actor` calls `counting_private.suppress_platform_owner_audit_insert()`, which returns NULL for every Owner-originated `count_audit_log` INSERT. Therefore Owner actions are deliberately not persisted in this project audit ledger. The current Cockpit UI discloses that reason text is confirmation-only. This may be an intentional historical security rule, but it weakens accountability for platform-wide Owner changes. Do not silently remove the trigger; propose an append-only Owner audit design that records action metadata without creating an Owner-controlled route to rewrite/delete the audit trail.

## 8. Authorization helper behavior

- `counting_private.has_project_permission` first requires `is_countflow_account_active(auth.uid())`, then grants Owner bypass or checks project/client memberships and role permissions.
- `counting_private.has_client_permission` likewise requires an active CountFlow account for non-Owner paths and has an Owner bypass.
- `counting_private.is_supervisor(project)` returns true for the platform Owner, or a user with `team.manage` / `operation.manage`.
- `counting_private.is_platform_owner` binds the singleton Owner UUID in `count_platform_settings` to `auth.uid()` and requires the Auth email to be confirmed.
- All inspected helper functions use SECURITY DEFINER and an empty search_path. They must remain narrowly scoped and authenticated; do not blanket-revoke or broadly expose them.

**Updated determination:** RLS is enabled on CountFlow base tables, but universal Owner direct CRUD is **not proven**. The missing table grants and intentionally restricted ledgers must be reconciled with actual UI/RPC call paths. Phase 1 remains OPEN.


## 9. Correction — column-level grants are part of the security model

A follow-up query inspected `information_schema.column_privileges`. The earlier table-level `has_table_privilege` matrix is **not sufficient** to infer access gaps: several sensitive tables intentionally use column-level grants. In particular:

- `count_platform_settings`: authenticated may SELECT only `id, license_emails, updated_at`, and UPDATE only `license_emails, updated_by, updated_at`. `owner_user_id` is not readable or writable. anon has no column access. This exactly supports the current license-notification screen while protecting the immutable Owner UUID. **No grant change is needed.**
- `count_catalog_products`: authenticated has column-level SELECT/INSERT/UPDATE on the approved product fields and table-level DELETE; RLS policies still restrict Owner writes. The earlier table-level-only output did not mean the CRUD path was missing.
- `count_clients`, `count_client_members`, `count_client_products`, `count_roles`, and several others also have scoped column-level grants despite false table-level privilege checks.
- `count_audit_log` and `count_client_audit_log` intentionally omit UPDATE/DELETE; retain append-only evidence.
- Some entities are intentionally read-only at the table layer and may be managed through SECURITY DEFINER RPCs or Edge Functions. Their call paths must be traced before classifying them as gaps.

**Corrected determination:** do not add blanket table grants. The license-notification read/update path has the exact required column grants and Owner-only RLS policies. Its separation from Owner credentials remains in source; the remaining UI gap is real employee-account visibility testing, not a missing database grant.



## 10. Current Admin owner-only visibility source audit

Inspected the current `countflow-admin.html` on main:

- Owner-only contextual navigation buttons: Audit, License/Owner Security, Owner Cockpit are all marked `data-owner-only` (lines 405–407).
- The Clients root tab and its main section are owner-only (lines 412 and 539).
- License, Audit and Owner Cockpit sections are marked `data-owner-only` (lines 897, 918, 922).
- `showApp()` toggles every `[data-owner-only]` element according to `state.platformOwner` (lines 1072–1077).
- `isPlatformOwner()` uses the server RPC `count_is_platform_owner()` (lines 1067–1070).
- The credential-change handler separately checks Owner state and rechecks the RPC after reauthentication (lines 2866 onward); this behavior is already accepted by the Owner and is not scheduled for redundant retesting.
- `activateTab()` changes active navigation/section classes but does not remove the `hidden` class, so a hidden Owner-only section remains hidden through this route. This is still a client-side UI barrier, not the security boundary; RLS/grants/RPC and Storage remain authoritative.
- Existing Playwright coverage includes a mock-backed Owner/non-Owner Owner-Cockpit visibility test. It does **not** prove live employee account visibility for License/Security and Audit. CI's real Owner tests were skipped because protected credentials are unavailable.

**New Admin UX defect:** the login screen at line 390 still says «سجّل الدخول باستخدام حساب مالك المنصة المعتمد», although bootstrap supports non-Owner client/project managers. This copy is misleading and must be corrected during the Admin simplification stage.

**Employee visibility acceptance remains OPEN:** test real non-Owner accounts for each employee role; confirm all Owner-only destinations remain absent, direct tab invocation stays blocked, and direct database/RPC/Storage access is denied. Do not repeat the already-accepted Owner credential-change tests.


## 11. Application data-access inventory (source scan)

The current Admin app directly references the following CountFlow entities: alerts, assignments, audit log, catalog products/identifiers, client audit/members/products/clients, devices, entries, exports, import batches/mappings/rows, locations, members, operation overview, permissions, platform settings, presence, products, projects, reconciliation lines/runs, recount tasks, role permissions/roles, session teams/members, sessions, team members/teams, user accounts, plus the two private export/catalog-image buckets.

Admin's RPC surface includes the Owner check and platform KPIs, client workspace and task creation, user directory/account updates, project/system role and permission updates, team lifecycle, assignment, import staging/commit, reconciliation, session transitions, and export Edge Function. The exact source inventory was extracted from `countflow-admin.html` on main and should be used as the checklist for the remaining call-path audit.

Supervisor and Control still reference `count_pending_intakes` / `count_pending_intake_resolutions`; Counter writes unknown product/context events directly to `count_entries`. This legacy/new-path divergence is a later convergence task, not a reason to delete the legacy tables now.

### Confirmed root navigation and login copy
- Current root buttons at `countflow-admin.html:403, 412, 418, 422, 426, 430`: Overview, Clients, Operations, Items, Roles & Permissions, Users.
- This matches the latest Owner directive and Constitution v4.1. The older five-tab combined wording is superseded.
- Login helper at line 390 still tells users to sign in with the approved platform Owner account, even though bootstrap accepts employee/client/project managers. This is a user-facing defect for the Admin UX phase.



## 12. RPC exposure and Owner-role escalation controls

A live inventory of public `count_*` RPCs found **no CountFlow public RPC executable by anon**. The inspected RPCs are either unavailable to anon or require authenticated execution. This is positive exposure evidence, not a substitute for function-body review.

Specific Owner protections verified from live function definitions and the applied identity migration:

- Owner identity is a singleton UUID in `count_platform_settings.owner_user_id`, not a role value.
- Database constraints reject reserved Owner role keys/names in `count_roles` (`owner`, `platform_owner`, and Arabic/English equivalents).
- `count_set_user_default_role` and `count_set_user_account_status` require `is_platform_owner()`, reject self-targeting, and reject any target that is the platform Owner.
- `count_update_system_role_permissions` requires the platform Owner and only updates active system project roles.
- `count_update_custom_project_role` rejects system roles and requires Owner for global roles or client `role.manage` for client-scoped roles.
- `count_update_role_permissions` rejects unknown/out-of-scope permissions and blocks escalation permissions such as `client.members.manage`, `client.manage`, and `role.manage` unless the actor is Owner.
- `count_project_member_directory_v2` explicitly excludes the platform Owner account from employee membership listings.
- `count_team_add_members` excludes the Owner identity from team membership.

These controls strongly support the rule that an employee role cannot become Owner. Remaining work: adversarial execution tests using real employee accounts, plus review of all remaining exposed SECURITY DEFINER RPC bodies and Edge Functions. No role or permission change was executed.


## 13. Live database authorization tests (transactional, read-only)

Tests ran under PostgreSQL `authenticated` role with JWT claims set to an existing active non-Owner CountFlow member and to the singleton Owner identity. No rows were written; all test transactions were rolled back.

| Test | Result |
|---|---|
| Active employee: `count_is_platform_owner()` | FALSE |
| Active employee: visible `count_platform_settings` rows | 0 |
| Active employee: visible `count_clients` rows | 0 |
| Platform Owner: `count_is_platform_owner()` | TRUE |
| Platform Owner: visible `count_platform_settings` rows | 1 |
| Platform Owner: visible `count_clients` rows | 1 |
| Employee call to `count_set_user_default_role` | Denied (insufficient privilege) |
| Employee call to `count_set_user_account_status` | Denied (insufficient privilege) |
| Employee call to `count_update_system_role_permissions` | Denied (insufficient privilege) |

The three Owner-only RPC denial checks passed together. The employee identity was confirmed active and non-Owner before the test.

**Scope limitation:** these are live database RLS/RPC checks using a simulated JWT claim under the authenticated SQL role. They are stronger than source inspection, but they are not a real browser sign-in test and do not replace testing each employee app role through the deployed Admin UI. Phase 1 remains open until those UI checks and remaining RPC/Edge Function review are completed.


---

## 14. Extended live authorization and RPC/Edge audit — 15 December 2026

**Detailed evidence:** Reports/LVE-2026-12-15_OWNER_AUTHORIZATION_EXTENDED_AUDIT.md  
**Verified source/CI head:** b75e3ed610bdba8277a9b80dc3cfb7dd4ac9db13.

### 14.1 Live database counts
- 43/43 CountFlow base tables have RLS enabled.
- 0/43 CountFlow base tables grant data privileges to anon.
- 58 public count_* SECURITY DEFINER functions; 0 anon-executable; 55 authenticated-executable.
- All four existing CountFlow Storage buckets are private.
- The unnecessary anon SELECT grant on count_team_overview was revoked using migration database/migrations/20261215124234_countflow_revoke_anon_team_overview_view_access_v1.sql. Live recheck: anon_select=false, authenticated_select=true.

### 14.2 Employee isolation
Three existing active project identities with Auditor/Reviewer, Counter, and Supervisor roles were tested as authenticated via JWT claims in rolled-back transactions. Each was non-Owner, saw zero platform settings and zero clients, and was denied count_user_directory, count_set_catalog_product_image, and count_update_system_role_permissions with PLATFORM_OWNER_REQUIRED. Earlier transactional tests also denied default-role change, account-status change, system-role permission mutation, and an unprivileged client operation creation. Four project overview/reconciliation views returned no out-of-scope project rows.

### 14.3 Owner positive controls
The singleton Owner passed both Owner identity functions, is_supervisor(project), all 33 permission-catalog codes via has_project_permission, and all 23 currently granted client-role codes via has_client_permission. A separate authenticated Owner test called count_create_operation_with_teams successfully against the existing client; it returned a valid project, branch and planned session inside a transaction. ROLLBACK was followed by a SQL check proving zero probe project/session/branch rows remained.

### 14.4 RPC / Edge Function review
Reviewed key public wrappers and private implementations for operation creation, team assignment, unified catalog upsert, client-catalog sync, Owner user directory, Owner system-role/account operations, and Owner catalog image operations. Only two Edge Function directories exist: counting-provision-member and counting-export-session. Both validate the Bearer user; service-role operations are guarded by immutable Owner binding or a permission-checking caller RPC. Deno type-check passes in CI.

### 14.5 Integrity limitations — do not bypass casually
- count_expected_balances_snapshot_guard blocks insert/update/delete after first count, reconciliation, or session finalization even for Owner.
- count_sessions_lifecycle_guard enforces planned/active/paused/review/completed transitions, server-managed timestamps, queue barriers, approved reconciliation, unresolved legacy intake, recount/alert closure and cleared device queues; it does not have an Owner bypass.
- Owner-originated count_audit_log rows are suppressed by the current trigger. A reason typed in Owner Cockpit is not persisted in that log.

These are integrity and accountability limitations, not missing RLS grants. The Constitution's Owner absolute CRUD language conflicts with these lifecycle guards if interpreted as permission to bypass immutable snapshot/session controls. Preserve them until a reason-bearing, auditable Owner override design and reconciliation impact are defined. Do not grant blanket CRUD or remove triggers.

### 14.6 Phase 1 status
Backend Owner/employee authorization evidence is substantially complete, but Phase 1 remains PARTIAL until actual deployed employee-browser acceptance and direct-route/UI checks are performed. Browser test suites in CI are mock-backed; SQL tests above are live database role checks, not real browser employee sign-ins. Owner Cockpit manual CLICK_OK and QA_P3 cleanup remain separately pending under Constitution §15.

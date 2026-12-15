# LVE-2026-12-15 — Extended Owner Authorization, Employee Isolation, and App QA Audit

**Date:** 15 December 2026 (Africa/Cairo)  
**Verified application commit:** b75e3ed610bdba8277a9b80dc3cfb7dd4ac9db13  
**Repository / branch:** papamohammed77-glitch/rawaea-app-countflow / main only  
**Supabase:** rawaea-staging / hfzznsiprnwkpayskzhu  
**Disposition:** Extended database and source authorization checks PASS. Phase 1 remains OPEN for real employee-browser acceptance and a product decision on Owner override versus immutable lifecycle controls. The existing Owner Cockpit browser gate remains OPEN.

## 1. Verified CI on the current main

Both workflows completed successfully on b75e3ed:

| Workflow | Run | Result | Evidence |
|---|---:|---|---|
| CountFlow Counter Quality | 49553645560 | SUCCESS | 56 Playwright tests discovered; 280/280 unit/source-contract tests passed; 50 browser tests passed, 6 skipped |
| CountFlow quality gate | 49553645844 | SUCCESS | 280/280 unit/source-contract tests passed; 56 Playwright tests discovered; 51 production browser tests passed, 5 skipped |

The quality gate also completed Deno Edge Function type-check, application script and streamed XLSX validation, allowlisted Pages build, public-production browser run, and workflow production commit/parity checks.

**Qualification:** these CI browser suites include mock-backed user sessions and production-served application assets. They are not a substitute for a browser login performed by a real employee identity against the deployed Supabase project. Protected Owner credentials are not present in GitHub Actions; no real Owner Playwright success is claimed.

## 2. CountFlow database security inventory (live)

A live inventory of the CountFlow table family returned:

- **43/43** CountFlow base tables with RLS enabled.
- **0/43** CountFlow base tables with direct data privileges granted to anon.
- **58** public count_* SECURITY DEFINER functions.
- **0/58** executable by anon.
- **55/58** executable by authenticated; the remaining three are not exposed to authenticated callers.
- **4/4** existing Storage buckets private: counting-evidence, counting-exports, counting-product-images, and shelf-images.

The count_team_overview view had an unnecessary anon SELECT grant despite security_invoker and the underlying RLS boundary. That grant was revoked and recorded in migration database/migrations/20261215124234_countflow_revoke_anon_team_overview_view_access_v1.sql. Live verification returned anon_select=false and authenticated_select=true. No employee grant was removed.

No new table, bucket, branch, or repository was created. The 65 out-of-scope public ERP tables reported in earlier Supabase advisor findings remain untouched.

## 3. Employee adversarial checks (live authenticated database role)

The existing active project roles used were Auditor/Reviewer, Counter, and Supervisor. Each test ran under PostgreSQL authenticated with that user's JWT subject and claims, inside a transaction followed by ROLLBACK.

For all three roles:

- count_is_platform_owner() returned false.
- count_clients returned zero visible rows.
- count_platform_settings returned zero visible rows.
- count_user_directory() denied with PLATFORM_OWNER_REQUIRED.
- count_set_catalog_product_image() denied with PLATFORM_OWNER_REQUIRED.
- count_update_system_role_permissions() denied with PLATFORM_OWNER_REQUIRED.
- Previous adversarial tests also denied Owner-only default-role change, account-status change, system-role permission mutation, and unprivileged client operation creation.
- Project-scoped overview/reconciliation views returned no rows outside each member's active project memberships.

The tests created no persistent business data.

## 4. Owner positive controls (live authenticated database role)

The singleton Owner identity was read from count_platform_settings.owner_user_id and tested under the authenticated role. The public and private Owner identity functions both returned true; is_supervisor(project) returned true; and the permission helpers returned true for all **33** permission-catalog codes via has_project_permission and all **23** currently granted client-role permission codes via has_client_permission.

A transactional Owner operation-creation E2E called count_create_operation_with_teams against the existing client. The function returned a valid project, branch, and planned session with the requested operation type. The enclosing transaction was rolled back. A separate query then proved the rollback namespace contains zero project, session, and branch rows.

## 5. RPC and Edge Function call-path review

The live database definitions and current source were reviewed for the principal security-definer wrappers and their private implementations:

- count_create_operation_with_teams delegates to counting_private.count_create_operation_impl, which verifies an authenticated actor and requires client project.create plus operation.create; both helpers include the singleton Owner bypass.
- Team assignment wrappers delegate to counting_private.count_team_assign_to_session_impl, which checks authenticated identity, project/session/team scope, team.manage, and operation.manage (Owner bypass included). It excludes the Owner actor from team membership.
- count_upsert_item_unified delegates to counting_private.upsert_item_unified, which enforces Owner or client/project catalogue permissions, prevents master-catalog edits by non-Owners, and blocks attaching new project products during an open session.
- count_set_catalog_product_image, count_set_user_account_status, count_update_system_role_permissions, and count_user_directory have explicit Owner checks.
- Only two Edge Function directories exist in this repository. counting-provision-member validates the Bearer user with auth.getUser(), derives Owner only from the immutable Owner binding plus confirmed email, and checks role/project permissions before using the service-role client. counting-export-session validates the user token and immutable Owner binding, then requires Owner before export. Deno type-check is green in CI.

The code paths were inspected; this is not a claim that every possible request body/Edge Function branch has been browser-exercised with real employees.

## 6. Integrity constraints that are not Owner permission gaps

Two live database guards intentionally constrain writes even when an Owner RLS policy allows the statement:

1. count_expected_balances_snapshot_guard rejects insert/update/delete after the session has a count entry, a reconciliation run, or has reached review/completed. It also enforces the product base unit and non-negative expected quantities. The guard does not currently exempt Owner.
2. count_sessions_lifecycle_guard enforces planned → active → paused/active → review → completed transitions, server-managed lifecycle timestamps, queue-barrier fields, reconciliation approval, unresolved legacy intake, recount closure, critical-alert resolution, imported-product coverage, and cleared device queues. It does not currently provide an Owner bypass.

These are integrity controls, not missing RLS grants. Removing them would allow alteration of a frozen book baseline or bypass of session close controls. The Constitution's statement of Owner absolute CRUD and the live lifecycle/snapshot guards are therefore **not literally equivalent**. A safe Owner override would require an explicit, reason-bearing, auditable administrative correction design and reconciliation consequences; it must not be implemented by deleting the current guards or applying blanket table grants.

A separate accountability limitation remains: the existing trigger suppresses Owner-originated count_audit_log rows. Consequently the reason entered in the Owner Cockpit confirmation is not persisted in the project audit log. This should be resolved with a defined Owner audit record path before any high-impact override workflow is enabled.

## 7. Application fixes carried into the verified commit

The commits preceding b75e3ed contain these source and test changes:

- Admin login copy is role-neutral; Owner-only License, Audit, Cockpit and Clients remain owner-gated in the shell.
- Owner Cockpit now has the missing screen-reader live-status node referenced by its loader.
- Duplicate editProduct / resetProductForm function declarations were removed, and a regression assertion ensures one declaration each.
- Counter unknown-entry replay now compares immutable payload identity and context; resolver-filled IDs are accepted only where the original raw barcode permits them. counted_at is generated at sync time to satisfy the live five-minute insert freshness RLS check.
- IndexedDB queue/state helpers close connections on success and failure/abort. If the server commit succeeds but local queue deletion aborts, the local record is retained for safe idempotent replay.
- An unnecessary anon SELECT grant on count_team_overview was revoked and guarded by a source test.
- Supervisor/Control explanatory copy was shortened; legacy count_pending_intakes resolution was deliberately preserved and documented because Control still depends on it.
- Two stale Playwright text assertions were updated after the copy change. The full CI run is green on b75e3ed.

## 8. Phase disposition and remaining acceptance gates

| Phase | Current disposition |
|---|---|
| Phase 0 — recover state / Constitution v4.1 | CLOSED |
| Phase 1 — Owner authority and employee isolation | **PARTIAL**: live RLS/RPC evidence and source review are substantially complete; real deployed employee-browser acceptance and explicit Owner override/audit decision remain open |
| Phase 2 — Supervisor drill-down | CLOSED (prior confirmed Owner click and QA_P2 cleanup evidence retained) |
| Phase 3 Part 1 — CI repair | CLOSED |
| Phase 3 Part 2 — Owner Cockpit | Source, CI and live DB proof PASS; **Owner CLICK_OK and QA cleanup still PENDING** |
| Phase 4 — Counter reliability | Source hardening and CI regression suites PASS; real physical-device/airplane-mode/reopen acceptance not yet performed |
| Phase 5 — Supervisor/Control UX | Copy simplification and CI PASS; full screen-by-screen usability acceptance remains open |
| Phase 6 — final closure | OPEN until all gates above are evidenced |

**Owner Cockpit manual gate:** open the published Admin app, open Owner Cockpit, select project QA_P3 Owner Cockpit, session QA_P3 Owner Cockpit Operation, search QAP3OWNERITEM, and verify expected 100, counted 80, variance -20, coverage 100%. The exact reply remains:

    CLICK_OK: expected=100; counted=80; variance=-20; coverage=100%

The connected browser available during this audit exposes page reading only, not click/navigation control. It showed a real Owner session on the Overview page; the Cockpit has **not** been clicked by this audit. The QA_P3 project, session, and entry remain intentionally present. Post-rollback checks show zero rows for the separate QAROLLBACK20261215 / QAROLLBACKOP / QAROLLBACKBR probe. The Owner Cockpit QA fixture counts remain one project, one session, and one entry. Do not clean them until the exact Owner acceptance is received.

## 9. Next controlled actions

1. Perform the real deployed Admin smoke test with actual employee identities (manager/auditor, supervisor, counter), including Owner-only visibility and direct-route/DOM/API denial. Current browser access is read-only and the open authenticated tab belongs to the Owner.
2. Decide the formal meaning of Owner absolute CRUD against immutable expected-balance snapshots, session lifecycle transitions, and Owner audit suppression. Preserve the guards pending an auditable override design.
3. Complete real device/offline/reopen testing for the Counter queue and screen-by-screen Supervisor/Control usability acceptance.
4. Receive the exact Owner Cockpit CLICK_OK; then perform FK-safe cleanup of only QA_P3 rows and prove zero remaining.
5. Update final CURRENT_STATE and HANDOVER only after the gates are actually closed.

---


## 10. Counter approved-device gate — follow-up 15 December 2026

**Latest verified application/test commit:** `bda434e2cc78a16e0f5dec038e3f7fd5818ec0e6`.

### 10.1 Official device registration path verified
Live database definitions and Counter source confirm that the Counter does not write directly to `count_devices`. It calls `public.count_touch_presence(p_session_id,p_device_id,p_device_label,p_platform,p_app_version,p_state,p_location_id)`, which delegates device creation/update to `counting_private.register_count_device` under SECURITY DEFINER. The helper verifies the active membership belongs to `auth.uid()`; an existing device owned by a different member is denied; a revoked device remains revoked; the first device with no prior device history is active, while a later device may be pending supervisor approval. `count_report_device_queue` requires an already-active device.
  
A prior manual test that attempted direct `authenticated` INSERT into `count_devices` was rejected with permission denied. This is intentional narrow ACL design, not a reason to grant direct INSERT. The attempted transaction rolled back; an immediate count query proved zero rows in its project/session/branch/member/entry/device scope.

### 10.2 New Playwright regression coverage
Commit `bda434e` adds a Counter browser E2E that drives `count_touch_presence` through:
- pending device → counter save remains disabled and supervisor approval notice is shown;
- revoked device → counter save remains disabled and revoked notice is shown;
- active device → counter save becomes enabled;
- no direct client-side INSERT/UPDATE/UPSERT is issued to `count_devices`.

Verified CI on `bda434e`:
| Workflow | Run | Result |
|---|---:|---|
| Counter Quality | `49558500416` | SUCCESS — 57 Playwright discovered, 280/280 unit/source tests passed, 51 browser passed, 6 skipped |
| Quality Gate | `49558500513` | SUCCESS — 280/280 unit/source tests passed, 57 Playwright discovered, 52 production browser passed, 5 skipped |

This is a mock-backed browser regression test and is not being claimed as a live Supabase E2E.

### 10.3 Live DB unknown-entry E2E attempt — BLOCKED / UNVERIFIED
A rollback-only SQL test was prepared to use the existing active Counter membership in its existing project, create a temporary session via `count_create_session_with_teams`, transition it through `count_transition_session`, register a temporary device through the official `count_touch_presence` path, insert the three unknown branch/shelf/item `count_entries` shapes, verify generated `base_quantity=7`, and reject a duplicate `client_event_id`. The complete query was enclosed in `BEGIN … ROLLBACK`.

The Supabase MCP database call repeatedly returned an internal tool failure and no SQL result, including project-health reads during the same interval. No PASS is claimed. The post-test zero-count verification for the last attempted transaction has not yet been returned. Re-run this exact DB gate when SQL execution is available, then verify zero QA rows in the existing project/session/member/device/entry/presence scope. Do not create a replacement branch, table, bucket, project, member, or repository merely to work around this tool failure.

**Phase 4 disposition:** source and CI device gate PASS; physical-device / airplane-mode / reload / reconnect acceptance and the live DB rollback E2E remain open.


---

## 11. Phase 4 follow-up — Service Worker isolation and live unknown-entry E2E (15 December 2026)

**Latest CI-tested app/test HEAD:** 6986b61784e2a0302b094906df9bdd3f0676d1f7.

### 11.1 Counter reload E2E failure root cause and fix
The earlier test failure after offline reload was traced from the Playwright artifact. A registered application Service Worker intercepted the Supabase SDK CDN request after page reload, bypassed the test's route-mocked SDK, and caused the test's fake QA email/password to be sent to real Supabase Auth. The resulting invalid_credentials response left the Counter on the login page.

Fix:
- tests/e2e/playwright.config.ts now sets serviceWorkers: "block" for the mock/API-route-based E2E context.
- tests/e2e/smoke.spec.ts asserts that zero Service Worker registrations exist after the offline reload before attempting the mocked login.
- Production Service Worker code and deployment behavior were not changed.

### 11.2 CI on the corrected HEAD
Both workflows passed on 6986b61784e2a0302b094906df9bdd3f0676d1f7:
- Counter Quality 49565736561: SUCCESS; 57 Playwright tests discovered; 281/281 unit/source tests; 51 browser passed / 6 skipped.
- Quality Gate 49565736515: SUCCESS; 57 Playwright tests discovered; 281/281 unit/source tests; 52 production browser passed / 5 skipped. Deno, script/XLSX, Pages build, production E2E and Pages commit parity completed successfully.

The offline reload / IndexedDB queue / re-sync unknown-entry test passed in both workflows. These remain mock-backed browser tests, not a real employee sign-in or physical-device test.

### 11.3 Live database unknown branch/shelf/item E2E — PASS
A rollback-only SQL test was executed on the existing CountFlow project and active Counter member. It created a temporary operation rooted at the already existing branch, transitioned it to active, registered a fresh QA device through public.count_touch_presence, inserted three count_entries events (branch context marker, shelf context marker, unknown item quantity 7 / unit كرتونة), verified generated base_quantity=7.00000000, and confirmed a repeated client_event_id was rejected.

The SQL result reported:
- unknown_event_rows=3
- total_base_quantity=7.00000000
- qa_device_rows=1 (inside the still-open test transaction)

After explicit ROLLBACK, an independent query verified zero:
- QA sessions: 0
- QA devices: 0
- QA count_entries: 0
- QA presence: 0

Temporary session ID inside the transaction: 2ca3e78c-a73b-45f9-8abf-1341c26ff9bb. No persistent QA record remains. The earlier live DB unknown-entry gate is therefore **DATABASE VERIFIED / PASS**, superseding the BLOCKED / UNVERIFIED status in Section 10.3. The previous failed attempts were also separately verified at zero.

### 11.4 Updated phase disposition
- Phase 4 source hardening and CI: PASS.
- Phase 4 live database unknown-entry insertion / resolver-compatible shape / generated base quantity / duplicate-key rejection: PASS with rollback and zero post-state.
- Physical device airplane-mode / close / reopen / reconnect acceptance: OPEN.
- Employee deployed browser acceptance: OPEN.
- Owner Cockpit CLICK_OK / QA_P3 cleanup: OPEN.
- Phase 6 release closure: OPEN.

### 11.5 Recommendations for the next phase and continuity handoff
1. **P0 — physical Counter device:** run airplane-mode → capture branch/shelf/item unknowns → close/reopen → reconnect → one-time sync → queue count zero on a real authorized device; preserve evidence and do not use QA_P3.
2. **P0 — Owner Cockpit gate:** obtain the exact Owner CLICK_OK for expected 100 / counted 80 / variance -20 / coverage 100%, then perform FK-safe QA_P3 cleanup and prove zero.
3. **P1 — real employee Admin browser:** test actual manager/auditor, supervisor and counter logins; Owner-only visibility and direct-route/API/RPC denial.
4. **P1 — Owner audit/override policy:** preserve immutable-balance and session-lifecycle triggers until a reason-bearing, append-only Owner audit and reconciliation-impact design is explicitly approved.
5. **P2 — Supervisor/Control usability acceptance:** complete task-level screen review, mobile/RTL behavior and legacy pending-intake safety; do not remove the old intake path until records and dependencies are reconciled.
6. **Phase 6:** not started; do not label the platform release-ready while any P0/P1 acceptance remains open.

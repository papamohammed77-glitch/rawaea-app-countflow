# LVE-2026-12-15 — Phase 4 Counter Reliability, Service Worker Mock Isolation, and Live Unknown-Entry E2E

**Date:** 15 December 2026 — Africa/Cairo  
**Repository:** papamohammed77-glitch/rawaea-app-countflow  
**Branch:** main only  
**Verified application/test HEAD:** d10fea3030efe9e5658ba909904c47c9fa248f6c  
**Supabase:** rawaea-staging — hfzznsiprnwkpayskzhu  
**Disposition:** Phase 4 source/CI and rollback-only live database unknown-entry E2E PASS. Physical device / real airplane-mode / real employee browser acceptance remain OPEN.

## 1. Root cause of the reload E2E failure

The Counter unknown barcode E2E initially passed its offline capture steps, persisted three events in IndexedDB, then failed after reloading the page: the UI remained at the login surface and displayed the generic Counter bootstrap error.

The failure artifact countflow-playwright-failure-49561452400.zip was downloaded and the Playwright trace, screenshot and network activity inspected. The trace showed that, after reload, the application Service Worker controlled the page and intercepted the Supabase CDN script request. It supplied the real Supabase JS bundle instead of the route-mocked SDK. The test then sent its deliberately fake QA credentials to the real Supabase Auth endpoint and received invalid_credentials.

This was a test-harness isolation defect, not evidence that the real employee login flow was broken.

## 2. Corrective change

Two focused changes were committed:

- tests/e2e/playwright.config.ts: set use.serviceWorkers = "block" because these test suites deliberately mock the Supabase API/CDN through Playwright routes. This ensures a Service Worker cannot bypass the test's explicit request mocks after page navigation/reload.
- tests/e2e/smoke.spec.ts: the unknown-event offline reload test now checks that the page has zero Service Worker registrations after reload before attempting QA sign-in. The source comment records why the service worker is blocked in this mocked harness.

This change is test-only. Production Service Worker behavior is not disabled or changed.

## 3. Latest CI proof on 6986b61784e2a0302b094906df9bdd3f0676d1f7

Both required GitHub Actions workflows completed successfully:

| Workflow | Run | Unit/source tests | Browser E2E | Discovered | Result |
|---|---:|---:|---:|---:|---|
| CountFlow Counter Quality | 49569660171 | 282 passed / 0 failed | 51 passed / 6 skipped | 57 | SUCCESS |
| CountFlow quality gate | 49569660102 | 281 passed / 0 failed | 52 production tests passed / 5 skipped | 57 | SUCCESS |

The quality gate additionally completed the Deno Edge Function type-check, application script and streamed XLSX validation, allowlisted Pages build, production browser E2E and Pages/main commit-parity check. The mock-backed offline reload test passed on both workflows.

**Qualification:** skipped browser cases include live-authenticated account flows that require protected secrets; no real Owner or employee Supabase sign-in is claimed by these runs. A mock-backed browser test is not the same as a manual browser login by an actual field employee.

Run links:
- [Counter Quality — 49565736561](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/49565736561)
- [Quality Gate — 49565736515](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/49565736515)
- [Service Worker isolation test commit](https://github.com/papamohammed77-glitch/rawaea-app-countflow/commit/6986b61784e2a0302b094906df9bdd3f0676d1f7)

## 4. Live rollback-only database E2E — unknown branch, shelf, item

The earlier database gate had been marked BLOCKED when Supabase MCP returned internal failures. A retry used the existing project, active Counter membership, existing root branch, and the official device registration RPC. No persistent fixture or new schema object was created.

Execution sequence inside one explicit transaction:

1. Set PostgreSQL role to authenticated and set the JWT subject to the singleton Owner for controlled setup.
2. Verify the Owner identity and the existing Counter membership / count.entry.create role.
3. Create a planned QA operation using count_create_session_with_teams, rooted at the already existing project branch. This root is mandatory for a global operation assignment.
4. Activate the operation with count_transition_session.
5. Switch JWT claims to the existing Counter identity and register a fresh QA device through count_touch_presence. No direct INSERT into count_devices was used.
6. Insert a branch-only unknown marker (quantity 0), a branch+shelf unknown marker (quantity 0), and an unknown item with quantity 7 in وحدة packaging كرتونة, directly into count_entries.
7. Verify the database-generated base_quantity = 7.00000000.
8. Verify exactly three event rows and reject a repeated client_event_id via the unique constraint.
9. Return to Owner context, report the result, and explicitly ROLLBACK.

**SQL result inside the transaction:** PASS — three unknown events, total generated base quantity 7.00000000, one temporary approved device, duplicate key rejected.

The rollback then completed. An independent follow-up query confirmed:

| QA artifact | Rows after ROLLBACK |
|---|---:|
| Temporary session | 0 |
| Temporary device | 0 |
| Count entries | 0 |
| Presence rows | 0 |

QA namespace / device: QA-LVE-UNKNOWN-20261215-01 / QA-LVE-UNKNOWN-DEVICE-20261215-01. The reported session UUID was 2ca3e78c-a73b-45f9-8abf-1341c26ff9bb; its post-rollback count was zero.

**Status:** DATABASE VERIFIED. The unknown barcode database E2E gate is no longer BLOCKED.

## 5. Other confirmed app hardening carried forward

These changes remain in the current main baseline and were covered by the successful CI suite:

- Counter unknown-event replay checks the immutable event payload and raw context. Resolver-filled product/location/branch identifiers are accepted only when the corresponding raw barcode was present on the original event.
- The sync timestamp is generated at synchronization time to comply with the live five-minute count_entries insert freshness policy; stale offline event timestamps are not passed to the insert guard.
- IndexedDB queue/state helpers close their database connections on success, error and abort. When the server commit succeeds but local queue deletion fails, the local event remains queued for safe idempotent replay.
- Admin login is role-neutral; Owner-only navigation and views remain server-identity-gated in the UI.
- Owner Cockpit live status is now exposed to screen readers.
- Duplicate product editor functions were removed and protected by a source test.
- Supervisor/Control copy was shortened while preserving the old pending-intake resolver and its safety semantics.
- Admin catalog UX had a final copy-reduction pass: removed the redundant directory-search/sort/pagination instruction and repeated catalog action explanation, shortened the client-catalog import summary, and preserved the rule that matching global items are linked without modification while only missing items are created. A dedicated source test locks the shortened copy and the no-stock/no-financial-posting safety notices.
- The unnecessary anon SELECT grant on count_team_overview was revoked in migration database/migrations/20261215124234_countflow_revoke_anon_team_overview_view_access_v1.sql. Live verification: anon_select=false, authenticated_select=true.

## 6. Remaining gates — deliberately not marked closed

1. **Physical-device acceptance:** a real Counter device must be used for airplane-mode capture, app/page close, reopen, reconnect and queue sync. CI uses Playwright browser emulation; the live database test is a rollback-only SQL test, not a physical-device test.
2. **Employee browser acceptance:** actual deployed employee logins (manager/auditor, supervisor and counter) still need manual browser validation for Owner-only visibility, direct route/DOM invocation and access denial. Live SQL role simulation and mock Playwright tests do not close this gate.
3. **Owner Cockpit:** the earlier QA_P3_ fixture remains. Do not delete it before the exact Owner response: CLICK_OK: expected=100; counted=80; variance=-20; coverage=100%.
4. **Owner authority semantics:** immutable expected-balance snapshots, session lifecycle constraints, and Owner audit suppression require an auditable policy decision before adding administrative overrides.
5. **Supervisor/Control usability:** copy simplification is source/CI verified; full screen-by-screen task acceptance is not complete.
6. **Release closure:** Phase 6 remains open until all preceding human/device/Owner gates are proven.

## 7. Evidence classification

| Claim | Classification | Confidence |
|---|---|---|
| Service Worker mock bypass was the root cause of the failed reload test | CODE VERIFIED + Playwright trace | High |
| serviceWorkers:block and zero registration assertion fix the mock harness | CODE VERIFIED + CI SUCCESS | High |
| Unknown branch/shelf/item insertion, generated base quantity and duplicate-key rejection | DATABASE VERIFIED in authenticated transaction | High |
| Temporary session/device/entries/presence all absent after rollback | DATABASE VERIFIED | High |
| Counter and production browser suites pass on commit 6986b617 | CI VERIFIED | High |
| Real physical device offline/reopen workflow | UNKNOWN / NOT RUN | Open |
| Real deployed employee browser sign-in and visibility | UNKNOWN / NOT RUN | Open |
| Owner Cockpit manual acceptance | OWNER ACCEPTANCE PENDING | Open |

## 8. توصيات المرحلة التالية وتسليم الاستمرارية

1. **Priority P0 — real Counter device acceptance.** Use the deployed Counter app with a real authorized Counter device. Verify: enter site → shelf → unknown item → save while airplane mode is enabled → close/reopen app → confirm three queued events remain → reconnect → confirm each event is committed once and queue reaches zero. Capture browser/device evidence and verify no count_pending_intakes call is made by the current Counter path. Do not use Owner Cockpit QA_P3 records for this test.
2. **Priority P0 — Owner Cockpit manual gate.** Owner must open the Admin app and perform the exact QA_P3 variance confirmation documented in Reports/PHASE_3_OWNER_COCKPIT_QA_PREP.md. Only after the exact CLICK_OK string may the QA_P3 fixture be deleted in FK-safe order, followed by a zero-row proof and Phase 3 close report.
3. **Priority P1 — employee browser acceptance.** Authenticate actual employee accounts in the deployed Admin app and test Owner-only nav/sections, direct-route clicks, user-role escalation attempts, and direct data calls. Record each identity/role and result without disclosing passwords or secrets.
4. **Priority P1 — Owner override/audit design.** Before any lifecycle or snapshot override, design a reason-bearing append-only Owner audit mechanism and reconciliation-impact workflow. Keep current guards intact until that design is explicitly approved and tested.
5. **Priority P2 — Supervisor/Control screen acceptance.** Test task creation, assignment, heatmap drill-down, legacy pending-intake resolution, unknown record visual differentiation, and mobile/RTL navigation. Preserve legacy intake tables until old rows, FKs and RPC consumers are reconciled.
6. **Phase 6 is not started.** Do not call the system release-ready until P0/P1 acceptance gates above have actual evidence.

The next assistant should read AGENTS.md, Reports/CONSTITUTION.md, Reports/HANDOVER_SNAPSHOT.md, CURRENT_STATE.md, ARCHITECTURE.md, and USER_FIRST_ENGINEERING_PROTOCOL.md, then verify the live main HEAD before any further edit. Continue from commit 6986b61784e2a0302b094906df9bdd3f0676d1f7; do not restart the earlier closed work.

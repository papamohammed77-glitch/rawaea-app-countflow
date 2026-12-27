# CountFlow — CURRENT STATE
**Updated:** 2026-12-27  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main` only  
**Last application/test commit:** `32903e724eabc2349920b0d02b09d4674dcba0b1`  
**Supabase Staging:** `rawaea-staging` · `hfzznsiprnwkpayskzhu`


## 0. G15-FIX — SUPERVISOR WORKSPACE CURRENT VERIFIED STATE
- **LAST LVE:** G15-FIX — Supervisor operation navigation, unified live operation monitor, per-device sync visibility, and mission-team candidate history correctness.
- **LAST APPLICATION / TEST HEAD:** `32903e724eabc2349920b0d02b09d4674dcba0b1`. `main` only.
- **SUPERVISOR NAVIGATION:** selecting an operation from Today stores the selected session, refreshes its products and private session channel, then opens Operations. Selecting through the operation picker preserves the current tab while changing the selected session. No implicit auto-selection was introduced.
- **UNIFIED OPERATION MONITOR:** Operations shows the selected operation monitor before the operation catalogue. It reads server-authoritative session KPIs, current operation assignments, presence, active devices, pending queue reports and alerts. Seven indicators cover coverage, count events, last-minute activity, connected assigned counters, pending queue count, devices without a fresh sync report, and unresolved alerts.
- **LIVE REFRESH:** monitor is refreshed on tab load/manual refresh and authoritative Broadcast/poll refresh. Responses for an old session/project are ignored. Existing private channel authorization and 30-second authoritative fallback remain.
- **ENTERPRISE PAGINATION:** Supervisor sessions, assignments, member rosters, presence, devices, team-modal assignments/members and alerts now use `fetchAllRows`: 1,000-row pages, up to 200,000 rows with explicit `FETCH_LIMIT_EXCEEDED`, plus chunked large `IN` filters (200 IDs/request). `count_presence` uses its real composite PK `(session_id,member_id,device_id)` as the stable paging key. This removes prior silent caps (200/500/2,000) and long member-ID request risk.
- **PER-DEVICE SYNC:** Team now reads `pending_queue_count`, `queue_reported_at`, and `queue_resolution` from the operation-scoped presence rows. It reports pending, synchronized, stale and missing queue reports for each registered device, independently of member presence. Devices are keyed by member + device; no member-wide aggregation hides a second device's backlog.
- **MISSION TEAM ADD/REMOVE:** the Today operation card retains its mission-team action. The dialog uses the assigned-Supervisor-only `count_mission_team_candidates/add/remove` RPCs. Removal pauses operation assignment history and records the team relationship as removed; it preserves account, project membership and append-only count entries. No direct assignment deletion was introduced.
- **G15 CANDIDATE HISTORY FIX:** migration source `database/migrations/20261227174501_countflow_supervisor_mission_team_candidate_scope_reactivation_v2.sql`; Staging ledger version `20261227174501`. A paused child-location assignment is excluded from whole-operation Add candidates because it overlaps a NULL-scope assignment. A paused NULL-scope assignment remains a valid candidate and is reactivated in place by the shared atomic assignment RPC. No duplicate assignment is created.
- **DATABASE SECURITY:** live candidate function retains SECURITY DEFINER in the private schema and exact assigned-Supervisor / open-session guards. `authenticated` EXECUTE remains true and `anon` EXECUTE false for candidates/add/remove. No table, column, index, trigger, RLS policy or ACL changes.
- **STAGING G15 QA:** `tests/g15-supervisor-mission-team-candidate-scope-rollback.sql` ran successfully against the real Staging RPCs under a supervisor JWT claim, inside a transaction followed by ROLLBACK. It proved location-history exclusion, NULL-scope row reactivation by same assignment ID, no duplicate row, and audited Supervisor removal. Final QA account/member/session/location/assignment/audit counts: all zero.
- **SCALE E2E:** Supervisor scenario seeds 205 additional assigned counters (more than 200 member IDs), 505 devices and 505 presence rows. It verifies the last roster member is present, the Operations monitor reports 507 pending operations / 505 active devices, and Team displays all 505 devices. Both Browser suites pass this scenario.
- **CI — QUALITY GATE:** run `52150167672` PASS on exact head `32903e724eabc2349920b0d02b09d4674dcba0b1`; source/unit 366 PASS / 0 FAIL; browser E2E 73 PASS / 5 SKIP / 0 FAIL.
- **CI — COUNTER QUALITY:** run `52150167789` PASS on the same exact head; source/unit 366 PASS / 0 FAIL; browser E2E 72 PASS / 6 SKIP / 0 FAIL. Supervisor navigation, mission-team lifecycle, 205+ member filter batching, 505-device sync and variance drilldown passed.
- **PWA:** Service Worker shell is `countflow-sw-20261227-6`, forcing installed Supervisor clients to refresh the previous cached shell.
- **LIVE SUPERVISOR ACCOUNT:** `countflow-supervisor1@rawaea.com` remains active with active Supervisor membership. Its operation `53f08400-4f28-4b46-b767-ebf04eeeb58d` remains planned and `supervisor_member_id=NULL`; the account and operation were not used or modified as QA.
- **ACCEPTANCE BOUNDARY:** authenticated credential-backed Supervisor/Owner browser tests are skipped when the protected CI secrets are absent; the workflow logs showed empty password variables. The rollback SQL uses actual Staging RPCs with controlled JWT claims, and mock-backed browser E2E passed. Physical-device acceptance and manual CLICK_OK remain external acceptance, not claimed as complete.
- **REPORT:** `Reports/TASK_G15_SUPERVISOR_WORKSPACE_EXECUTION_REPORT.md`.
- **NO SCOPE CREEP:** no schema/RLS/ACL changes; Items, Clients, Counter app, P1 duplicate-barcode and D-01–D-04 remain outside this task.

---

## Historical baseline — G14-FIX (2026-12-27; superseded by G15)
- G14 added Counter Add/Edit/Replace/Remove parity between Operations Edit and Users modal, using the shared atomic all-location replacement RPC and history-compatible replacement filtering.
- G14 Staging rollback QA and its CI evidence remain in `Reports/TASK_G14_FIX_COUNTER_ASSIGNMENT_BOTH_TABS_REPORT.md`; G15 does not alter those Admin paths.
---

## Historical baseline — G12-READ (2026-12-26; superseded by G12-FIX)
- The READ report `Reports/admin_sections16/G12_READ_COMPREHENSION.md` diagnosed the create warning gate, Supervisor restricted shell regression, and project-member-only candidate source.
- Its current implementation findings are now superseded by G12-FIX; historical G10 invariants remain authoritative.
## Historical baseline — G10-FIX (2026-12-25; superseded for G12 account/access facts)
- **BASELINE LVE:** G10-FIX — System Fixes (release RPC, global assignment guards, import dedup, entry audit, removed semantics, migration source sync).
- **NEXT STEP AT G10 BASELINE:** Owner review / CLICK_OK after considering the two remaining browser-suite failures below.
- **Report:** `Reports/TASK_G10_FIX_SYSTEM_REPORT.md`.
- **C1 — PASS:** Admin now calls `count_release_member_from_project_operations(p_project_id,p_member_id)` directly. Edge v18 was not changed. Direct release preserves account + project-membership state, pauses assignment history, marks relationship snapshot removed, returns effective availability and audits the event.
- **C2 — PASS:** global open-operation exclusion is enforced by the assignment RLS helper + BEFORE assignment trigger, the direct Supervisor session-update trigger, and the Recount assignment RPC locks. Auth identity rows are serialized with `FOR UPDATE`. This intentionally replaces the proposed global `member_id` partial unique index: it would break legitimate multi-location slices within the same operation and count `paused` as occupied.
- **C3 — PASS:** project-scoped checksum idempotency. Committed duplicate returns the existing batch ID; a duplicate in a non-terminal state returns `DUPLICATE_IMPORT_BATCH`; failed/cancelled batches may be retried. Product and operation import screens handle the result.
- **C4 — PASS:** Owner `ALL` on `count_entries` remains. AFTER UPDATE/DELETE trigger stores before/after state in `count_audit_log`; resolver-driven updates are captured; no-op updates are skipped.
- **C5 — PASS:** Card §3 now defines `removed` as a relationship event, never an account or project-membership status. Operation assignment history remains `paused`.
- **C6 — PASS:** all 15 Staging migrations dated 2026-12-25 have source files under `database/migrations/` on `main`: 11 original applied migrations (six restored verbatim from Staging ledger) + four G10-FIX migrations.
- **QA:** rollback-only scenarios C1, C2 Counter, C2 direct Supervisor, C3, C4 all passed. Post-rollback QA accounts, memberships, sessions, assignments, entries, import batches, devices and audit rows = 0.
- **CI:** source/unit + script validation = 348 PASS / 0 FAIL. Public production browser E2E = 63 PASS / 2 FAIL / 6 SKIP. Counter Quality browser E2E = 62 PASS / 2 FAIL / 6 SKIP. The C1 browser flow “Owner Users Manage releases open operations…” passed. Full CI conclusion remains FAIL due to two out-of-scope UI tests documented in the G10-FIX report.
- **Known E2E failures:** (1) Owner user-management dialog expectation for `.cf-user-manage-apps` (“لا يملك وصولاً تشغيلياً”) not found. (2) Operations picker test cannot find `data-unified-switch` for “سارة البديلة” after smart search. No smart-search or unrelated user-management UI change was made in G10-FIX.
- **No live authenticated Owner visual acceptance in Staging:** not claimed. CI browser runs target the public Pages deployment; rollback SQL separately tests DB functions/policies/triggers directly.

## 1. Owner-defined authoritative status model
- **Account status:** `count_user_accounts.status='active'|'paused'` = نشط / موقوف. It is not an availability flag.
- **Operational availability:** متاح / مشغول is derived globally, not stored as an account status. Active Counter assignment, Supervisor link or Recount work in any open operation makes the identity مشغول; absence of all such work makes it متاح.
- **Project membership:** `count_members.status='active'|'paused'` only. A paused project membership does not mean the account itself is paused.
- **Operation removal:** relationship snapshot `count_session_team_members.status='removed'` + `removed_at`. The historical `count_assignments` row is `paused`; `removed` is not a value in that status check.
- **Completion:** `count_assignments.status='done'` is completed work, not member removal.

## 2. Assignment, release and import invariants
- Open-session statuses considered by availability/guards: `planned`, `active`, `paused`, `review`.
- Assignment statuses: `assigned`, `active`, `paused`, `done`; `review` and `removed` are not valid assignment statuses.
- Multiple disjoint location slices for one member in the same operation remain possible; the existing unique key is `(session_id,member_id,location_id) NULLS NOT DISTINCT`.
- A member cannot be assigned to another open operation while already occupied as Counter, Supervisor or Recount. The same Auth identity is locked to serialize the write paths.
- Release changes operation relationships and assignment records only; it does not change `count_user_accounts.status` or `count_members.status`.
- Import checksum scope is project + normalized checksum. A committed checksum is idempotent; pending/processing duplicate is rejected; failed/cancelled may retry.

## 3. Entry correction and audit
- Owner correction authority remains `ALL` on `count_entries`.
- Trigger `count_entries_audit_update_delete` writes `entry.updated` / `entry.deleted`, with `before`, `after`, operation and audit source in `count_audit_log`.
- Barcode-identifier resolver updates are also audited by the UPDATE trigger.
- Preview correction UI remains separate G11 work; no correction button was added in G10-FIX.

## 4. Staging snapshot after QA
| Measure | Rows |
|---|---:|
| `count_user_accounts` | 0 |
| `count_members` | 2 (platform-owner memberships) |
| `count_sessions` | 1 (planned/open) |
| `count_assignments` | 0 |
| `count_entries` | 0 |
| `count_products` | 0 |
| `count_import_batches` | 0 |
| `count_teams` / `count_team_members` | 0 / 0 |
| `count_audit_log` / `count_user_audit_log` | 26 / 8 |

The platform owner has two legitimate project membership rows and intentionally no `count_user_accounts` profile. Do not create a synthetic owner account.

## 5. December 25 migration source ledger
All 15 entries registered on Staging for 2026-12-25 have matching SQL source files on `main`:
- Original applied migrations: `20261225001043`, `20261225002245`, `20261225110205`, `20261225111022`, `20261225112600`, `20261225162633`, `20261225163312`, `20261225163652`, `20261225164544`, `20261225165538`, `20261225171957`.
- G10-FIX migrations: `20261225192938`, `20261225193213`, `20261225193310`, `20261225194309`.
- Six missing original sources were restored byte-for-byte from `supabase_migrations.schema_migrations.statements[1]`; no historical migration was re-applied during restoration.
- This is the December 25 CountFlow ledger reconciliation, not a claim that every historical migration across all dates is a standalone clean-install baseline.

## 6. G10-FIX change commits
- Admin direct release RPC: `41ee52f8234eb859f155b96b06042901dd6ce226`.
- Restore six applied migration sources: `6137d1fe2dd79c7e6ba480a4791753e0c930fbea`.
- Counter global guard + assignment RLS helper: `febcda3f37f91cc5e87b2ce540fd27094be502e4`.
- Import checksum dedup + Admin import handling: `8a10a295775fa24a578bb33549f2a391c36e8bb3`.
- Entry UPDATE/DELETE audit trigger: `042729aeb702fbf63721170968ebaeecf76f23d2`.
- Card removed semantics: `2a727e980ab9a3f87a9c2d5826d73941e7583398`.
- QA/source tests and E2E contract updates: `7c3495141d9858e20ba58afa22e0618e9ec928ea`, `c91bba86ee9abb10d7e772b67e9a8971377a3024`, `3b9cd590b289813c16f7a042f593bacb1ec87690`, `30bfbea97472326f77605d667036bb9ab9753df1`, `0c267f95b286c0393c89c854383d992ba084a5a6`, `d1b2c83b309cb74eccb14174d92a7c71f6d82876`.
- Direct Supervisor + Recount guard hardening: `c2040e54184a71946d6d9381e528e129793e482f`.

## 7. Authority and handover rules
1. `main` only. Actual commits are code truth; read this file and Card §0 first.
2. No new tables or breaking changes to existing table columns without a separately approved task.
3. Never use `removed` as account or `count_members` status.
4. Never conflate active/paused account or membership with global available/busy state.
5. Do not weaken RLS, remove audit triggers, or drop checksum/assignment guards as a rollback shortcut.
6. Treat the two current browser failures as open findings; do not describe the complete CI run as PASS.

# CountFlow — CURRENT STATE
**Updated:** 2026-12-27  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main` only  
**Last application/test commit:** `24a14b7ec1d0e75e4b6778732d13a858eaae0351`  
**Supabase Staging:** `rawaea-staging` · `hfzznsiprnwkpayskzhu`

## 0. G16-A-CI-FIX — SUPERVISOR TODAY + D1–D5 + CI LIVE STATE

- **LAST LVE:** G16-A — Today tab fix + Owner decisions D1–D5.
- **TODAY / D6:** `selectSession()` preserves Today; `loadSessions()` includes project sessions with NULL supervisor or the current assigned Supervisor; «بدون مشرف» label is shown; NULL-supervisor Team view remains read-only. Full manual Today refresh plus existing Heatmap Broadcast/polling are retained.
- **D3 READ SCOPE:** `counting_private.can_read_supervisor_session(uuid)` allows the active project Supervisor to read NULL-supervisor sessions. Strict `is_assigned_session_supervisor()` and `can_write_counter_assignment()` remain unchanged for writes.
- **D1 DEVICE:** added session-scoped `count_supervisor_set_device_status`; expanded `count_waive_device_queue` for the assigned Supervisor and exact session; audit preserved; Supervisor Team UI buttons added. Admin unchanged.
- **D2 TEAM CANDIDATES:** Team tab uses platform-wide `count_mission_team_candidates(p_session_id)` and `user_id`; not limited to existing project memberships.
- **D4 PENDING:** removed Supervisor legacy Pending section, loader, reads, refresh and broadcast subscription. Both DB tables remain; Supervisor SELECT branch removed; Owner/Control/Counter policy branches remain. Direct unknown `count_entries` view remains.
- **D5 ASSIGNMENT:** direct upsert retained for existing active Counter membership; atomic `count_mission_team_add` retained for missing/paused membership and invokes `count_ensure_membership_and_assign_member`. Both paths respect C2 overlap guard. UI maps cross-operation conflict to «العضو مسند لعملية أخرى — أزله أولاً».
- **STAGING GOLDEN QA:** `tests/g16a-supervisor-qa-rollback.sql` passed using real Staging RLS/RPCs and transaction-scoped JWT claims. Verified NULL-session read/write separation, Heatmap/KPI, cross-project candidate, D1 approve/waive/audit, D5 direct + atomic assignment, C2 rejection, and D4 Supervisor-denied/Owner-readable Pending fixture.
- **POST-ROLLBACK:** QA sessions/accounts/members/devices/presence/assignments/audit = 0.
- **CI FINAL:** Quality Gate `52181313655` / job `161359230929` SUCCESS; Counter Quality `52181313735` / job `161359230927` SUCCESS; both on head `24a14b7`.
- **UNIT/SOURCE:** `371 PASS / 0 FAIL` in each workflow.
- **BROWSER E2E:** Quality Gate `74 PASS / 5 SKIP / 0 FAIL`; Counter Quality `73 PASS / 6 SKIP / 0 FAIL`.
- **TODAY:** dedicated test passed in both workflows: NULL-supervisor item + «بدون مشرف» + stay in Today + read-only Team + manual refresh + interactive Heatmap.
- **ROTATION:** platform replacement now uses account `user_id` and the existing atomic all-active-scopes replacement RPC; regression test passes.
- **CI DIAGNOSIS:** original failing assertions and their fixes are fully recorded in `Reports/TASK_G16A_CI_FIX_REPORT.md` §2–3; no unresolved CI failures or out-of-scope failures remain.
- **ACCEPTANCE:** Owner Staging visual CLICK_OK and physical-device acceptance remain pending. Browser CI verifies public Pages using Playwright fixtures; it is not a live Staging owner/supervisor login.
- **OWNER CLICK_OK CHECKLIST:** sign in as Supervisor in Staging → confirm Today → select an operation and stay on Today → confirm NULL-supervisor label when one exists → open/close a Heatmap detail → press «تحديث اليوم» → open Team for NULL-supervisor and confirm assignment/write controls disabled. Full checklist: `Reports/TASK_G16A_CI_FIX_REPORT.md` §5.1.
- **REPORT:** `Reports/TASK_G16A_CI_FIX_REPORT.md` (CI closure) · `Reports/TASK_G16A_SUPERVISOR_FIXES_REPORT.md` (G16-A implementation).
- **PHASE 0:** `Reports/G16A_PHASE0_DIAGNOSIS.md`; read-only SQL `tests/g16a-phase0-readonly.sql`.
- **SCOPE:** no new tables and no existing-table column/schema changes; G16-A-CI-FIX made no Staging writes; Admin UI, Items, Clients, Counter, P1 duplicate-barcode, D-01–D-04 and G16-B performance work unchanged.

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

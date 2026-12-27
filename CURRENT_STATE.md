# CountFlow — CURRENT STATE
**Updated:** 2026-12-27  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main` only  
**Last application/test commit:** `6501f8b55db7e7c126cc9178dae344b611f6b18f`  
**Supabase Staging:** `rawaea-staging` · `hfzznsiprnwkpayskzhu`


## 0. G14-FIX — CURRENT VERIFIED STATE
- **LAST LVE:** G14-FIX — Counter Add + Edit/Replace from Operations Edit and Users modal.
- **LAST APPLICATION / TEST HEAD:** `6501f8b55db7e7c126cc9178dae344b611f6b18f`. Latest Admin application file includes the G14 implementation; `main` only.
- **G12/G13 BASELINES:** unchanged — account-status-only app gate, account-first creation, empty workspaces without assignment, project membership separate from operation assignment, atomic G12 assignment/removal and audit semantics.
- **COUNTER ADD:** Operations Edit and Users modal keep the existing atomic `count_ensure_membership_and_assign_member(p_session_id,p_user_id)` path. Adding a Counter is not split into separate membership and assignment writes.
- **COUNTER EDIT:** both tabs now show/use `تعديل العداد`. Operations Edit and Users modal call the shared `replaceCounterOnOperation(sessionId,outgoingMemberId,incomingUserId)`, which calls `count_ensure_membership_and_replace_counter(p_session_id,p_outgoing_member_id,p_user_id,p_location_ids)`. Server replaces all active location slices atomically and audits `operation.counter.replaced`.
- **COUNTER REMOVE:** both tabs preserve the existing audited removal path; assignments are paused, session/team snapshots retain removal metadata, account and membership remain active, and availability is derived.
- **CANDIDATE GUARD:** replacement candidates must be active, Counter-role/permission eligible, in project scope, and globally available. `counterReplacementHistoryCompatible` allows a paused assignment row only when its location exactly matches a location being replaced; historical rows with a different overlapping scope are not offered. The filter is conditional on an outgoing member, so initial add candidates are unaffected.
- **OPERATIONS / USERS PARITY:** Users modal exposes add, edit/replace and remove on the assigned-operation card. Operations Edit retains add, edit/replace and remove. Both use the same atomic replace helper and server RPC; Operations Edit visible labels now match Users modal.
- **STAGING QA:** `tests/g13-users-modal-lifecycle-rollback.sql` executed on Staging inside one transaction with `ROLLBACK`. Verified membership-only prestate, supervisor/counter assignment, two in-scope child sites, atomic replacement across both locations, replacement audit event, removals, availability and duplicate-free reassignment. Post-rollback counts: accounts 0, members 0, sessions 0, locations 0, assignments 0, entries 0, audit events 0.
- **LIVE TEST ACCOUNT:** `countflow-supervisor1@rawaea.com` was not modified; account active, membership active as Supervisor, operation `53f08400-4f28-4b46-b767-ebf04eeeb58d` remains planned with `supervisor_member_id=NULL`, active assignments 0, available true.
- **CI — QUALITY GATE:** run `52128944547` PASS on exact test head `6501f8b55db7e7c126cc9178dae344b611f6b18f`; Unit/Source 360/360 PASS; Browser 71 PASS / 5 SKIP / 1 flaky passed on retry. G13 Users lifecycle and QA_F2 multi-location passed.
- **CI — COUNTER QUALITY:** run `52128924302` PASS on `e7a3a2f2f94a2fe10830a8399329f1e2a9dd09bf`; Unit/Source 360/360 PASS; Browser 70 PASS / 6 SKIP / 1 flaky passed on retry. App and E2E file SHAs are identical to current `main`; the later changes were source-test assertions only. Exact-head run `52128944603` attempt 1 failed across several unrelated UI tests; attempt 2 is currently in progress after Unit/Source succeeded. Do not mark that attempt PASS until its final result is recorded.
- **STAGING QA FILE:** `tests/g13-users-modal-lifecycle-rollback.sql` (SHA `bc980e969b3318ff4057f798ab95d6195632fe65`).
- **OWNER ACCEPTANCE:** CLICK_OK remains PENDING. Browser E2E uses mocked Supabase; SQL rollback proves database behavior under owner context but not real credential-backed login or a manual authenticated Owner click.
- **REPORT:** `Reports/TASK_G14_FIX_COUNTER_ASSIGNMENT_BOTH_TABS_REPORT.md`.
- **NO SCOPE CREEP:** no new tables or schema/RLS/ACL/index/trigger changes; Items, Clients, Counter app code, P1 duplicate-barcode, D-01–D-04 unchanged.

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

## 0. G16-A-FIX-2-RESUME-REPORT — DOCS-ONLY HANDOFF (2026-12-28)

- **LAST LVE:** G16-A-FIX-2-RESUME-REPORT (docs only). Implementation task remains OPEN; not marked CLOSED.
- **LAST COMMIT (verified app/test HEAD at evidence cut):** `e17caf9002f650e07aa7c964e5ec7769b0904689` — test contract aligned with D3.
- **MAIN HEAD at evidence cut:** `e17caf9002f650e07aa7c964e5ec7769b0904689`; this change is docs-only.
- **LATEST DOCS BEFORE THIS REPORT:** `574278767ce1d9541f8031e60de0576fb0530785`.
- **CI at app/test HEAD:** Quality Gate `52223156736` FAILURE; Counter Quality `52223156631` FAILURE. Each Unit/Source 375/375; Quality E2E 74/2/5; Counter E2E 73/2/6 (pass/fail/skip).
- **D-RLS/D3:** source/policy scope checked; read-only live query passed on existing planned operation. No active/completed sessions exist for live proof.
- **GOLDEN QA:** UNKNOWN (no verified execution log). Live cleanup SELECT: all checked QA_G16A2 categories = 0.
- **MIGRATION GAP:** Staging registers `20261228041950_countflow_g16a_fix2_resume_member_read_own_or_unassigned_open_scope_v1`; its SQL file is absent on main.
- **NEXT STEP:** Owner decision for a separate fixes/QA task; reconcile two E2E failures and migration source, then rerun CI and capture Golden QA. CLICK_OK NOT READY.
- **REPORT:** `Reports/TASK_G16A_FIX2_RESUME_REPORT.md` — verdict `NEEDS_FIXES`.

---

# CountFlow — CURRENT STATE
**Updated:** 2026-12-28  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main` only  
**Last application/test HEAD (verified):** `e17caf9002f650e07aa7c964e5ec7769b0904689`  
**Supabase Staging:** `rawaea-staging` · `hfzznsiprnwkpayskzhu`

## 0. G16-A-FIX-2 — RECOVERY DIAGNOSIS (PARTIAL / CI FAIL)

- **LAST LVE:** G16-A-FIX-2 — Today + live variance ledger + team actions + UI consistency. Implementation exists; task is NOT closed.
- **BASELINE:** code/test HEAD `24a14b7ec1d0e75e4b6778732d13a858eaae0351`; known baseline docs commit `9dee3aaf25f391b0f60e1c58c19e71d2e2b749c0`.
- **CURRENT HEAD:** `7206bb7379ea3660706ab553f2938c04bf1e4c48`; 15 commits after `24a14b7` at diagnosis (14 G16-A-FIX-2 commits + baseline docs commit).
- **CI:** Quality Gate `52188026678` FAIL; Counter Quality `52188026680` FAIL. Both: 369/375 PASS, 6 FAIL, 0 SKIP; Browser E2E skipped.
- **TODAY:** `loadSessions()` loads all open project sessions (`planned/active/paused/review`), including other-supervisor + NULL-supervisor sessions. Selection retains current tab; Today refresh calls live/KPI/Heatmap. E2E not verified on current head.
- **RLS READ:** Staging `can_read_supervisor_session(uuid)` allows active project Supervisors with role permissions to read other project sessions. It has no status predicate although the migration comment says “all open operations”; `count_sessions_read` delegates through `can_read_count_session` to this helper. Closed-session impact is a code-level scope conflict; current Staging has one planned session only.
- **WRITE:** `is_assigned_session_supervisor()` remains strict; remove/rotate RPCs retain exact assigned-Supervisor checks. Recovery made no DB writes.
- **LEDGER:** Supervisor Operations uses existing `count_operation_live_variance`, displays 11 required columns, polls every 3 seconds. E2E skipped.
- **TEAM:** Members roster has pause/resume/remove/switch controls using existing RPCs and exact assigned-Supervisor UI guard. E2E skipped.
- **UI:** no baseline renders `—`; KPI active-member denominator and own/other/no-supervisor labels exist. Source tests fail on stale source assertions.
- **MIGRATION:** applied function body matches repo SQL body after trimming. Supabase ledger version `20261227231107` differs from filename prefix `20261228010000`; reconcile migration metadata.
- **QA:** all checked QA_G16A2 rows = 0. Golden QA execution UNKNOWN. Its final audit assertion expects member ID `...0040` from another project; replacement creates a new target-project membership ID, so assertion should use `v_new_member`.
- **REPORTS:** only new G16-A-FIX-2 report before recovery was `Reports/G16A_FIX2_PHASE0_DIAGNOSIS.md`. `TASK_G16A_CI_FIX_REPORT.md` documents the known baseline, not G16-A-FIX-2 closure.
- **NEXT STEP:** reconcile RLS read boundary, six unit assertions, QA audit assertion and migration version; rerun both full CI workflows/E2E. No automatic rollback.
- **OWNER ACCEPTANCE:** live Staging CLICK_OK / physical-device acceptance NOT RUN.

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

# COUNTFLOW — TAKEOVER CARD
**Version:** 4.2 — READ THIS FIRST before any task.
**If missing or outdated → STOP and report to Owner.**

## 0. G16-B — IN PROGRESS · PARTIAL IMPLEMENTATION / CI FAIL (2026-12-30)

- **LAST LVE:** G16A4-HOTFIX-2 remains the last green verified task. G16-B recovery diagnosis recommends FIX_PARTIAL; no rollback authorized or performed.
- **AUDIT POSITION:** main at audit start = 0cd61770fd73715abe1ec676ef6f75338d87a856 (the v3.1 takeover-report commit). The recovery report was committed as d44a227fce7babea45d19de899ea6557f06fed7e; this state synchronization follows it.
- **APP / TEST HEAD:** 280ebfbf8407e16871e2e5470d707680f04ab0f0. Exactly 9 commits after baseline 9743a1a9e36c6935641730c0d623a681774223f7; the tenth commit to main was documentation-only (0cd61770).
- **G16-B PHASES:** Phase 0 docs-first DONE; phases 1–3 and 5–6 PARTIAL; phase 4 and 7 NOT_STARTED; phase 8 PARTIAL. Do not rebuild the implemented bottom navigation, mobile cards, or shared sheets.
- **QUALITY BASELINE:** functional 4/5; visual 2/5; competitive rank 2/5. Post-change ratings and competitive review are not verified.
- **CI AT APP/TEST HEAD:** Quality Gate 52815249077 FAIL; Counter Quality 52815248999 FAIL. Both report 389/391 Unit/Source PASS, 2 FAIL; browser E2E skipped. Two source-contract tests need re-alignment to the current sheet DOM before a green run can establish acceptance.
- **ACCEPTED MILESTONES:** M-01 through M-11 remain protected. Their full regression is NOT re-certified at 280ebfbf because both workflows failed and browser E2E did not run. No M-12+ added.
- **QA / DB:** Staging was read-only; no QA_G16B_ rows found in CountFlow tables. No migration, schema, or data change in the nine commits or this audit.
- **DESIGN BASELINE:** Owner-confirmed Option A. No content is attributed to missing CONSULT_MOBILE_DEVICE_REVIEW.md.
- **SCOPE:** Supervisor app + related tests/docs only. No Admin/Counter/Items/Clients; no P1/D-01–D-04; no G17/G18; no new tables/schema. Preserve D1–D5, D-RLS, D-EmptyState, Law 6, Law 7, Law 8 and Principle 11.
- **NEXT:** Resume from app/test HEAD 280ebfbf. Close only the proven test/verification gaps under the next authorized implementation task; then run both full CI workflows and E2E, complete the unstarted phases, and obtain device/Owner acceptance.
- **REPORT:** Reports/G16B_RECOVERY_DIAGNOSIS.md — commit d44a227fce7babea45d19de899ea6557f06fed7e. Recommendation: FIX_PARTIAL; no rollback.

---

## Historical baseline — G16A4-HOTFIX — IMPLEMENTED / GOLDEN QA + BOTH CI PASS (2026-12-29)

- **LAST LVE:** G16A4-HOTFIX — Team selectors/add/remove restored; Team presence simplified.
- **CODE / TEST HEAD:** e059fbd037e2b48fca603d243fe3026e13db05be on main.
- **DIAGNOSIS:** Regression introduced by c6499521be441b30beda7cb1126d5fc310d269ff: it discarded branch_location_id fallback. Staging has a valid branch root, 2 counter candidates and 0 internal child locations.
- **SELECTS / ADD / REMOVE:** PASS — root helper uses site-or-branch; all-operation option remains enabled when no internal locations exist; E2E covers scoped internal descendants; add/remove/history pass.
- **PRESENCE:** PASS — «حضور الفريق» only displays member, connected/disconnected and last seen. Device list and queue/sync sub-block removed from Team. Counter device/presence telemetry retained.
- **GOLDEN QA:** PASS — tests/QA_G16A4H_team_hotfix_rollback.sql, authenticated Supervisor add/remove lifecycle, Snapshot/audit verified, BEGIN/ROLLBACK, QA residuals = 0.
- **CI:** Quality Gate 52454069020 SUCCESS (388 Unit/Source PASS; 78 Browser PASS / 0 FAIL / 5 SKIP). Counter Quality 52454068967 SUCCESS (388 Unit/Source PASS; 77 Browser PASS / 0 FAIL / 6 SKIP).
- **NO DB SCHEMA CHANGE:** No new tables/columns, migration, RLS or GRANT changes. No shelf-photo/Storage history deleted.
- **SCOPE:** main only; D1–D5, D-RLS, D-EmptyState, Law 6, Principle 11 preserved; no G16-B/G17.
- **REPORT:** Reports/TASK_G16A4_HOTFIX_REPORT.md. **OWNER CLICK_OK:** PENDING — complete its Team checklist §11.

---

## Historical baseline — G16-A-FIX-4-CLOSE — IMPLEMENTED / GOLDEN QA + CI PASS (2026-12-29)

- **LAST LVE:** G16-A-FIX-4-CLOSE — E2E #1747/#1827, D3 server policies, D-WAIVER, Golden QA and both CI workflows closed successfully.
- **VERIFIED CODE/TEST HEAD:** `fb09fbf583b25960218bd667fa0d39e88c17b09d`; this report/state sync is documentation-only and follows that code/test commit.
- **BASELINE:** G16-A-FIX-3 `96904ecbeaee8c4fe6a9fc2d47b3312ce4dc0e9a`. Preserve approved D1–D5, D-RLS, D-EmptyState, Law 6 and Principle 11.
- **E2E #1747:** PASS — authoritative roster reload occurs before assignment rendering; removal Snapshot contract is represented by the test mock.
- **E2E #1827:** PASS — D1 telemetry is visible; approval/waiver controls and Supervisor waiver calls are absent.
- **D3:** PASS — removed `count_shelf_images_insert` and `shelf_images_counter_upload`; retained SELECT, limited DELETE, private bucket and historic data.
- **D-WAIVER:** PASS — platform Owner or Admin with `app.admin.access` + `device.manage` only; Admin waiver caller remains. Assigned Supervisor is denied even when role includes `device.manage`.
- **GOLDEN QA:** PASS — `tests/QA_G16A4_device_removal_rollback.sql` executed on Staging with BEGIN/ROLLBACK; 13 residual categories = 0.
- **CI:** Quality Gate #52444395259 SUCCESS (77 browser PASS / 0 FAIL / 5 SKIP; 387/387 Unit/Source). Counter Quality #52444395251 SUCCESS (76 browser PASS / 0 FAIL / 6 SKIP; 387/387 Unit/Source).
- **STAGING:** seven relevant FIX-4 migrations applied: `20261229011403`, `011807`, `014043`, `014810`, `015740`, `033408`, `033453`.
- **OPEN MANUAL ACCEPTANCE:** physical phone/device identity, Storage Persist grant, Wake Lock behavior, live Owner/Supervisor Staging visual review and Owner CLICK_OK remain PENDING.
- **LIMITS:** authenticated SQL RLS denial was tested; external HTTP upload was not. SELECT policies remain, but Staging has zero historic shelf metadata rows and zero shelf objects. No live Admin browser waiver action was exercised.
- **SCOPE:** main only; no new tables/columns; no G16-B/G17; no historic shelf data or Storage objects deleted.
- **REPORT:** `Reports/TASK_G16A_FIX4_REPORT.md`. **OWNER CLICK_OK:** PENDING — follow its 8-step checklist.


---


## 1. BUSINESS (WHAT WE ARE)
B2B logistics consulting agency. Global hypermarkets (Carrefour, Panda, Othaim) hire us for massive audits:
90,000+ items · multiple floors/warehouses · hundreds of concurrent counters · multiple clients in parallel.
**Final deliverable per task:** Excel to client = counted quantities + units + variances (Shortage/Overage) vs book balance. **No images in Excel** (images are operational only).

## 2. THE FOUR APPS (ROLES — STRICT)
- **Admin (`countflow-admin.html`)** — Owner/Manager ONLY. Creates clients, imports items, creates tasks, assigns teams, exports Excel. Full CRUD for Owner.
- **Supervisor (`Countflow-supervisor.html`)** — Field lead. Own project ONLY. Heatmap + variance drill-down + team management + sync monitor. Does NOT create accounts or import.
- **Counter (`countflow.html`)** — Field soldier. 3 separate fields: Branch → Shelf → Item. Fast. Offline (IndexedDB). Sees own data only.
- **Control (المراقب)** — Separate monitoring app. Read-only. All projects, all variances, live sync.

**Owner is NOT a separate tab.** Owner = permission state (full CRUD inside the same tabs). No "Owner Cockpit" tab.

## 3. THE 10 GOVERNING PRINCIPLES (NEVER BREAK)
1. Barcode = item identity (no duplicate items).
2. No "Global Catalog" concept; items exist linked to a client OR unlinked (future prep).
3. 3 separate input fields (Branch → Shelf → Item) — never a unified field.
4. Unknown barcode → saved directly in `count_entries` (`product_id = NULL`, `raw_barcode`). No temp tables. DB Trigger auto-links later.
5. Direct sync — no approval cycle.
6. Privacy: Counter = own data · Supervisor = own project · Owner = all.
7. Owner = absolute authority (CRUD + correction).

   **Status semantics:** `removed` is a relationship-removal event, not an account or project-membership status. Operation removal marks the applicable team snapshot `removed` + `removed_at`; the historical `count_assignments` row remains `paused`. Effective availability is recalculated globally and is `متاح` only when no other open-operation Counter, Supervisor or Recount work remains.
8. Target = variances (Expected vs Counted vs Diff).
9. 5 tabs per app (Admin: Overview, Clients, Operations, Items, Users&Roles; Counter: Today, Count, My Log, Completed, Account).
10. Simple & stunning UX (compete with SAP/Odoo) — no visible complexity for Counter.
11. Identity = user account, not device. App access depends only on account status (نشط / موقوف). Devices are tracking/analytics tools for presence and per-Counter KPIs, never an approval gate.

## 4. THE 5 LAWS (OPERATIONAL — NON-NEGOTIABLE)
1. `main` ONLY. No branches. No new tables. No guessing columns (inspect `information_schema` first).
   **Exception (Owner-approved additions):** New Edge actions or status values that are **necessary, non-breaking, and consistent with existing schema** may be added with explicit Owner approval — **no new tables, no schema breaking**. Document in the report.
2. Atomic steps: after each → update `CURRENT_STATE.md` + update §0 LIVE STATE + write report + commit + STOP.
3. Golden QA Protocol: create `QA_` → verify via SQL/RPC → delete `QA_` → prove `SELECT count(*) = 0`.
4. Every phase ends with `Reports/FINAL_EXECUTION_REPORT_LVE-….md` (or `PHASE_X_REPORT.md`).
5. No fake verification. No broken code on session expiry. If blocked → STOP and report, do not guess.
6. Complete removal: before removing any feature, grep source/tests and inspect pg_proc + information_schema for consumers. Remove all parts in the same task — UI, JS, RPC, tables, data and tests. No partial removal and no deferred leftovers. Preserve an explicit owner-approved data-retention exception; do not delete retained shelf-photo history under D3.
7. Protect accepted milestones. End of every task = update ACCEPTED_MILESTONES + run its regression tests as a gate before the next edit. Before touching accepted behavior → run its test. Fail → STOP and report. No silent regressions.
8. Competitive quality standard. Every phase self-assessment MUST rate functional quality (1–5), visual quality (1–5), and competitive rank against Linear / Vercel / Notion (1–5). If any rating is below 5/5, fix the gap in the same task when in scope; otherwise record 🔴 debt in DEFERRED_ITEMS.md with the exact remediation plan and evidence. Record before/after ratings; do not claim 5/5 without specific test/source/visual evidence.
**No-deferred-without-record rule:** every postponed item MUST be in Reports/DEFERRED_ITEMS.md with id, title, reason, priority (🔴/🟡/🟢), date, status and reference. No exception.
**Re-evaluate before starting:** before executing any deferred item, verify it is still needed against the current product vision and priority. If obsolete, move it to «مُلغى» with the evidence/reason; do not implement stale backlog by default.

## 5. HISTORICAL MISTAKES (DO NOT REPEAT)
- 17 branches created & abandoned → `main` only.
- Skeleton UX without stunning UI.
- Single "unified" barcode field instead of 3.
- Temp tables (`count_pending_intakes`) instead of direct `count_entries`.
- Abandoned/broken code when session expired.
- Fake verification (claims without SQL/code proof).
- "Owner Cockpit" as separate tab (wrong — Owner is a permission).
- Duplicate barcodes / auto-link choosing first match blindly (OPEN: P1 identity contract).
- Reading only the last 200 lines of CURRENT_STATE without checking the phase reports.
- Blocking the whole task on a single unprovable element instead of dropping it with documentation.

## 6. CURRENT STATUS — HISTORICAL (VERIFY WITH CURRENT_STATE.md)
**Phase 1 — RLS Policies (Owner CRUD, Supervisor isolation, Counter append-only):**
- Status: VERIFIED (14/14 PASS) — may be re-opened by LVE-849/850.
- **Evidence reports:** `Reports/PHASE_1_QA_VERIFICATION.md`, `Reports/PHASE_1_REPORT.md`.

**Phase 2 — Supervisor Drill-Down UI (Heatmap → Variance modal):**
- Status: CLOSED (Owner click confirmed: expected 100 / counted 80 / variance -20).
- **Evidence reports:** `Reports/PHASE_2_FINAL_VERIFICATION.md`, `Reports/PHASE_2_REPORT.md`, `Reports/PHASE_2_BROWSER_CLICK_CONFIRMATION.md`.

**Phase 3 — Owner tools consolidation + CI + Owner Cockpit:**
- Part 1 (CI fix): CLOSED — commit `614bb965`.
- Part 2 (Owner Cockpit + Owner CLICK_OK + QA cleanup): PENDING — QA_P3 present.
- **Evidence reports:** `Reports/PHASE_3_CI_FIX.md`, `Reports/STATE_CONFLICT_RESOLUTION.md`.

**Phase 4:** physical-device acceptance OPEN.
**Phase 5:** usability acceptance OPEN.
**Phase 6:** OPEN.

**Related-reports index (read only the ones for your phase):**
- Overview simplification: `TAB_OVERVIEW_STUDY.md`, `TAB_OVERVIEW_REDESIGN.md`
- Permissions: `PHASE_1_QA_VERIFICATION.md`, `PHASE_3_PERMISSION_FIX.md`
- CI / workflows: `PHASE_3_CI_FIX.md`
- Barcode identity / duplicates: the P1 report in `CURRENT_STATE.md` LVE-850 section

> Authoritative status is in `CURRENT_STATE.md`. This section is context only.

## 7. DEFERRED ITEMS
> All postponed items live in Reports/DEFERRED_ITEMS.md.
> Card §7 = index only. Details → DEFERRED_ITEMS.md.
> Rule: No deferred item without a record.

## 8. WHAT TO READ (AND WHAT NOT)
**Always read (small):**
- `Reports/00_TAKEOVER_CARD.md` (this file)
- `CURRENT_STATE.md` — the last ~200 lines (live state)
- `Reports/HANDOVER_SNAPSHOT.md` (if

 present)

**Read only when the task needs them:**
- `Reports/CONSTITUTION.md` (for rules)
- The related-reports index (§6) — pick the ones for your phase.
- Task-specific reports named in your assignment.

**Do NOT read:** full history, all old LVE reports, huge admin_sections unless the task is about them. Long reads waste your session — read in slices if needed.

## 9. HOW TO UPDATE THIS CARD (who/when)
At the end of every commit (before push to `main`):
1. Update **§0 LIVE STATE** (LAST LVE, commit, gap, next step, QA list, CI status, updater).
2. Update **§6** evidence links if the phase status changed.
3. If a new debt appeared → add to **§7**.
4. Commit this file in the same commit as your work (or an immediately following docs commit).
5. The next assistant MUST trust §0 + CURRENT_STATE.md only — never guesses.

## 10. FIRST REPLY — 8 LINES (EXACT FORMAT)
```
- LAST LVE: [number + title from CURRENT_STATE.md — or UNKNOWN if truly absent]
- RULES: [the rule about new tables and branches — quoted]
- THE APPS: [4 apps + 1-line role each]
- CURRENT OPEN GAP: [1 line from CURRENT_STATE.md]
- QA PROTOCOL: [3 steps in 1 line]
- OATH: "I have read the Takeover Card and CURRENT_STATE. I commit to the 5 Laws. I am ready for the execution prompt."
```

## 11. IF YOU CANNOT READ / IF SOMETHING IS UNCLEAR
- Cannot read a file → reply: `BLOCKED: cannot read <path>. Need Owner to paste or split.`
- Contradiction between files → **STOP and ask**. Do NOT guess, do NOT invent.
- Missing number → say `UNKNOWN`; do not fabricate.
- Unprovable source → drop that element and document (do not block the whole task).

## 12. OWNER'S PREFERENCES (from long dialogue)
- SIMPLE UX. "ما قل وكفى خير مما كثر وألهي".
- Future-proof: dozens of operations now, thousands over time.
- Rejects the term "ملف التكليف" → use "مهمة/عملية".
- Rejects Owner as separate tab → permission only.
- Wants Variance visible with all locations + image for verification.
- Wants Excel WITHOUT images.
- Wants Control app as read-only, all-projects monitor.
- Owner performs one manual browser click when Playwright unavailable (Owner CLICK_OK).
- Zero noise: no charts, no long tables on Overview; 4 numbers + team line + attention list only.
```

---


### TASK D2 CLOSURE — 2026-12-20
- Edge deployed and post-deploy source-verified: `counting-provision-member` v15; `unlink_membership` present; JWT verification remains enabled.
- Live QA not run: no authenticated Owner Edge invocation path available. QA_D2 rows are 0 because no fixture was created; no audit row exists to verify.
- CI run 50563615184: 311/311 unit/source pass; browser 55 pass / 2 fail / 5 skipped; overall FAIL.
- CI run 50563615189: 311/311 unit/source pass; browser 54 pass / 2 fail / 6 skipped; overall FAIL.
- Owner CLICK_OK remains pending. Production Owner page snapshot shows the new Manage button, but row click/modal/unlink was not performed.
- Detailed evidence: `Reports/TASK_D2_USERS_UI_REPORT.md`; current state: `CURRENT_STATE.md`.


### TASK D2-FINAL UPDATE — 2026-12-20
- SQL fallback (2B): QA Counter status became `removed`; manual audit id 3186 has `member.unlinked` / `actor_id=NULL`; trigger audit id 3185 records the update. Not an Edge invocation.
- Edge v15 runtime Owner-protection and last-supervisor guards remain not live-tested. Static source-contract test #205 passed on both runs.
- Cleanup: 0 QA rows in count_projects, count_members, count_audit_log, count_user_audit_log, count_user_accounts, and auth.users.
- CI Unit/Source: 311/311 PASS (runs 50563615184 and 50563615189). Browser: SKIP for this closeout; previous failures remain documented.
- Owner CLICK_OK is READY / PENDING.
- Full evidence in `Reports/TASK_D2_USERS_UI_REPORT.md`; current handoff in `CURRENT_STATE.md`.

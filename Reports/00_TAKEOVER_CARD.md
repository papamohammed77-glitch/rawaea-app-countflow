# COUNTFLOW — TAKEOVER CARD
**Version:** 3.5 — READ THIS FIRST before any task.
**If missing or outdated → STOP and report to Owner.**

---

## 0. G16-A-CI-FIX — LIVE STATE (2026-12-27)
- **LAST LVE:** G16-A-CI-FIX — Supervisor CI failures resolved; Today E2E confirmed.
- **APP / TEST HEAD:** `24a14b7ec1d0e75e4b6778732d13a858eaae0351`. main only.
- **CI FINAL:** Quality Gate run `52181313655` SUCCESS; Counter Quality run `52181313735` SUCCESS. Unit/source tests: 371/371 PASS in each workflow.
- **BROWSER FINAL:** Quality Gate 74 PASS / 5 SKIP / 0 FAIL; Counter Quality 73 PASS / 6 SKIP / 0 FAIL.
- **TODAY E2E:** PASS in both workflows. NULL-supervisor operation is listed and labeled «بدون مشرف»; selecting it remains on Today; Team controls stay read-only; manual refresh invokes Heatmap; heatmap cells are keyboard/click interactive.
- **D3:** NULL-supervisor read is covered while write authorization remains strict. Team notice is restored after assignment-list rendering; assignMember/assignTask remain disabled.
- **D1:** assigned Supervisor device approve/reactivate/revoke and queue waiver remain session-scoped and audited. Admin device workflow unchanged.
- **D2:** platform-wide Counter candidates use `user_id`. Supervisor rotation/replacement now uses existing atomic `count_ensure_membership_and_replace_counter`; pause/resume use `count_rotate_session_member`.
- **D4:** Supervisor Pending legacy data remains system-private; direct unknown `count_entries` view remains.
- **D5:** direct assignment upsert and atomic membership+assignment paths remain protected by C2.
- **STAGING QA:** G16-A Golden QA previously passed using RLS/RPC inside ROLLBACK. Post-rollback QA sessions/accounts/members/devices/presence/assignments/audit = 0. This CI-FIX added no Staging writes, migrations or schema changes.
- **CLICK_OK:** Owner visual acceptance on Staging remains pending; checklist is in `Reports/TASK_G16A_CI_FIX_REPORT.md` §5.1. Physical-device acceptance is also pending.
- **REPORT:** `Reports/TASK_G16A_CI_FIX_REPORT.md`; G16-A implementation evidence: `Reports/TASK_G16A_SUPERVISOR_FIXES_REPORT.md`.
- **PHASE 0:** `Reports/G16A_PHASE0_DIAGNOSIS.md` and `tests/g16a-phase0-readonly.sql`.
- **SCOPE:** main only; no new tables/columns or DB schema change. G16-B performance work remains separate.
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

## 4. THE 5 LAWS (OPERATIONAL — NON-NEGOTIABLE)
1. `main` ONLY. No branches. No new tables. No guessing columns (inspect `information_schema` first).
   **Exception (Owner-approved additions):** New Edge actions or status values that are **necessary, non-breaking, and consistent with existing schema** may be added with explicit Owner approval — **no new tables, no schema breaking**. Document in the report.
2. Atomic steps: after each → update `CURRENT_STATE.md` + update §0 LIVE STATE + write report + commit + STOP.
3. Golden QA Protocol: create `QA_` → verify via SQL/RPC → delete `QA_` → prove `SELECT count(*) = 0`.
4. Every phase ends with `Reports/FINAL_EXECUTION_REPORT_LVE-….md` (or `PHASE_X_REPORT.md`).
5. No fake verification. No broken code on session expiry. If blocked → STOP and report, do not guess.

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

## 7. KNOWN OPEN DEBTS (TRACK, DO NOT IGNORE)
- **G16-A-CI-FIX — CLOSED:** both required workflows are SUCCESS on `24a14b7`; no unresolved CI failures remain. Owner CLICK_OK and physical-device acceptance are pending, not CI blockers.
- 65 public-schema tables without RLS — Owner will clean later.
- Non-CountFlow tables cleanup — deferred.
- **P1 duplicate barcode identity contract — OPEN** (do not fix without an approved plan).
- **QA_P3 fixture — do not delete until Owner CLICK_OK.**
- **Team Now simplification / Task B-closure:** CLOSED (2026-12-19). Trigger alias fix + recovery migrations, seven Unit assertions and Playwright contract, Golden QA and cleanup, both CI workflows, and Owner visual acceptance all passed. Final current state is `Paused=0`; prior 1-paused screenshot was stale.
- "Owner Cockpit" inside Operations — needs verification after simplification.
- **G16-A CLICK_OK:** live Staging Supervisor visual checklist remains open in `Reports/TASK_G16A_CI_FIX_REPORT.md` §5.1; CI browser tests passed against public Pages with mocked functional data.
- Items: XLS legacy import fails at commit; export buttons unlinked; project image upload/delete incomplete.

- **G3 Supervisor study (2026-12-22):** recount-task read ACL gap and false-shortage classification are documented in `Reports/admin_sections8/SUPERVISOR_STUDY_AND_PLAN.md`; owner decision pending. No fix or E2E in G3.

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

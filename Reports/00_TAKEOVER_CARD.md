# COUNTFLOW — TAKEOVER CARD
**Version:** 3.1 — READ THIS FIRST before any task.
**If missing or outdated → STOP and report to Owner.**

---

## 0. LIVE STATE (MUST be updated at the end of EVERY commit)
- **LAST LVE:** TASK D3-FIX — Team Now modal now separates counters, supervisors and auditors by project membership role; global summary counts remain unchanged. Modal shows one compact role table and adds the paused row only when paused > 0.
- **LATEST VERIFIED MAIN HEAD BEFORE DOCS CLOSEOUT:** `14dedee4388a3b7755daf37bdcdd0e0bca6a3f01`; branch `main` only.
- **D3-FIX FUNCTIONAL COMMIT:** `d2c7264c8ad39b5af9bdc8d8fa02de6bdc4dbd82` — Admin model/modal + Unit and E2E test changes.
- **D3-FIX TEST-CONTRACT CORRECTION:** `14dedee4388a3b7755daf37bdcdd0e0bca6a3f01` — corrected three stale Unit assertions; Unit/Source now passes 315/315.
- **PREVIOUS BASE:** `b70ce025d0b5e1171845153acacd1a6de8cdf3e0`; D2-FIX-2 and original D3 remain in history.
- **ROLE MODEL:** project memberships use `count_roles.role_key` (fallback `count_members.role`); active assignment is tested against the same membership ID. Standalone Owner-visible accounts use their verified directory default role. The project-member directory excludes the platform Owner.
- **GLOBAL SUMMARY:** existing global running/unassigned/paused counts and `#overviewTeamText` rendering were not changed. Role buckets deduplicate people inside each role; global totals remain unique by user. Unmapped/custom roles remain global-only.
- **MODAL:** one table only — عدادات / مشرفون / مراقبون, columns يعملون / متاحون; متوقفون appears only if paused > 0. Close, backdrop and Escape handlers unchanged.
- **QA SQL:** project `QA_D3FIX_20261221_01`; four active non-owner members (two counters, supervisor, auditor), one active assignment. Verified global 4 active / 1 running / 3 unassigned; counters 1/1, supervisors 0/1, auditors 0/1. Existing project bootstrap Owner membership was removed during cleanup.
- **QA CLEANUP:** final SQL counts are 0 for QA projects, members, sessions, assignments, locations, audit rows, teams and team members. Existing Auth accounts reused; no Auth identity, schema or table was created.
- **TESTS:** Unit/Source 315/315 PASS in both workflows. Admin Overview role-table browser E2E PASS in both workflows. Quality Gate run `50694610781`: overall FAIL (59 passed, 1 failed, 5 skipped), one out-of-scope Roles/Users popup failure at `smoke.spec.ts:3719`. Counter Quality run `50694610788`: overall FAIL (57 passed, 2 failed, 6 skipped), the same Roles/Users failure plus unrelated mock-only Counter barcode/location failure at `smoke.spec.ts:2463`.
- **CI PREREQUISITES:** Deno type-check, Pages allowlist build, Playwright discovery and Chromium install all PASS. Do not mark either full workflow green.
- **OWNER ACCEPTANCE:** `CLICK_OK` remains PENDING for a manual visual check of the new Team Now modal. Counter empty/assigned Today acceptance from D2-FIX-2 also remains pending.
- **EDGE:** `counting-provision-member` ACTIVE v16, `verify_jwt=true`; unchanged by D3-FIX.
- **REPORT:** `Reports/TASK_D3_FIX_ROLE_BREAKDOWN.md`.
- **NEXT STEP:** Owner manual `CLICK_OK` on Admin Overview → فريقك الآن → role table; do not modify Roles/Users or Counter barcode paths as part of this task.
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
- CI failures (if any) — fix in Phase 3+.
- 65 public-schema tables without RLS — Owner will clean later.
- Non-CountFlow tables cleanup — deferred.
- **P1 duplicate barcode identity contract — OPEN** (do not fix without an approved plan).
- **QA_P3 fixture — do not delete until Owner CLICK_OK.**
- **Team Now simplification / Task B-closure:** CLOSED (2026-12-19). Trigger alias fix + recovery migrations, seven Unit assertions and Playwright contract, Golden QA and cleanup, both CI workflows, and Owner visual acceptance all passed. Final current state is `Paused=0`; prior 1-paused screenshot was stale.
- "Owner Cockpit" inside Operations — needs verification after simplification.

## 8. WHAT TO READ (AND WHAT NOT)
**Always read (small):**
- `Reports/00_TAKEOVER_CARD.md` (this file)
- `CURRENT_STATE.md` — the last ~200 lines (live state)
- `Reports/HANDOVER_SNAPSHOT.md` (if present)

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

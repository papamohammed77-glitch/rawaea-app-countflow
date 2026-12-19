# COUNTFLOW — TAKEOVER CARD
**Version:** 3.1 — READ THIS FIRST before any task.
**If missing or outdated → STOP and report to Owner.**

---

## 0. LIVE STATE (MUST be updated at the end of EVERY commit)
- **LAST LVE:** UNKNOWN — TASK D1 Users/Members Study + Plan + Code COMPLETE (READ-ONLY); Owner decision pending (2026-12-20).
- **LAST APP/QA IMPLEMENTATION COMMIT (main):** 2fe5453beac9eba8fe5c7f686b93187bdae29656 (last recorded app/QA sync; D1 made no app/DB changes).
- **D1 BASE SOURCE HEAD (main):** b739f773e0b89498e7b70c294a37f5cccc9c15aa; Admin source blob 5d8a574127e323e63b8f761ab913a95459606563; shared Edge Function blob 6c1a23961d1263fc5b49e19ecb306c41ebadfb06.
- **D1 DOCUMENTATION:** Reports/admin_sections4/USERS_STUDY_AND_PLAN.md + USERS_CODE/ (9 verbatim code excerpt files + INDEX.md; each file <=250 lines).
- **TASK B-CLOSURE STATUS:** COMPLETE; not modified by D1.
- **TASK C1 STATUS:** COMPLETE — Owner decision pending from C1; C1 files not modified by D1.
- **D1 FINDINGS:** Separate account directory (`count_user_directory`) and project membership directory (`count_project_member_directory_v2`); roles remain separate data contracts. Current Admin nav separates `roles` and `members` while Card §3#9 target is one Users&Roles tab.
- **DATABASE VERIFIED:** D1 account, membership, role, permission, audit and assignment tables exist in rawaea-staging with RLS enabled; server RPC/Edge contracts inspected read-only.
- **OWNER SCOPE:** Client-admin/member login is outside D1; no count_client_members or client_admin provisioning excerpt included.
- **QA / CI:** No QA fixtures and no CI run (read-only documentation task). Existing unit and Playwright test references identified in D1 report; tests not executed.
- **REVIEW NOTE:** UI blocks self-reset of a project member password, while Edge project-reset branch lacks matching self-target guard; policy intent requires separate review. No fix made.
- **OWNER DECISION:** PENDING — Option 1 recommended (one Users&Roles nav area with two internal views) vs Option 2 (keep two nav items and compact the directory).
- **NEXT STEP:** Await Owner's explicit selection of Option 1 or Option 2. No app/DB changes before approval.
- **LAST REPORT:** Reports/admin_sections4/USERS_STUDY_AND_PLAN.md
- **Last Updated By:** Lead CTO (ChatGPT) — 2026-12-20 (Task D1 read-only study, code excerpts and state sync; no application/DB changes).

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

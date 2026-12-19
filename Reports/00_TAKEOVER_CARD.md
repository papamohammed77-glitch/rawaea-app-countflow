# COUNTFLOW — TAKEOVER CARD
**Version:** 3.0 — READ THIS FIRST before any task.
**If missing or outdated → STOP and report to Owner.**

---

## 0. LIVE STATE (UPDATE THIS BLOCK AT THE END OF EVERY COMMIT)

- **LAST LVE:** [number + title — from CURRENT_STATE.md]
- **LAST COMMIT (main):** [SHA — short]
- **CURRENT OPEN GAP:** [one line]
- **NEXT STEP:** [one line]
- **QA FIXTURES PRESENT:** [list QA_ ids or "none"]
- **CI STATUS:** [PASS / FAIL / PENDING]

> Rule: whoever commits, updates this block. If this block disagrees with CURRENT_STATE.md → CURRENT_STATE.md wins; report the mismatch.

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
2. Atomic steps: after each → update `CURRENT_STATE.md` + write report + commit + STOP.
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

## 6. CURRENT STATUS (HISTORICAL — VERIFY WITH CURRENT_STATE.md)
- **Phase 1 (RLS: Owner CRUD, Supervisor isolation, Counter append-only):** VERIFIED (14/14 pass). May be re-opened by LVE-849/850 — check CURRENT_STATE.md.
- **Phase 2 (Supervisor heatmap → variance modal):** CLOSED (Owner click: expected 100 / counted 80 / variance -20).
- **Phase 3 (Owner tools consolidation + CI + Owner Cockpit):** Part 1 (CI fix) CLOSED. Part 2 (Owner Cockpit click) PENDING — QA_P3 present.
- **Phase 4:** physical-device acceptance OPEN.
- **Phase 5:** usability acceptance OPEN.
- **Phase 6:** OPEN.

> Authoritative status is in `CURRENT_STATE.md`. This section is only context.

## 7. KNOWN OPEN DEBTS (TRACK, DO NOT IGNORE)
- CI failures (if any) — fix in Phase 3+.
- 65 public-schema tables without RLS — Owner will clean later.
- Non-CountFlow tables cleanup — deferred.
- P1 duplicate barcode identity contract — OPEN (do not fix without an approved plan).
- QA_P3 fixture — do not delete until Owner CLICK_OK.

## 8. WHAT TO READ (AND WHAT NOT)
**Always read (small):**
- `Reports/00_TAKEOVER_CARD.md` (this file)
- `CURRENT_STATE.md` — the last ~200 lines (for live state)
- `Reports/HANDOVER_SNAPSHOT.md` (if present)

**Read only when the task needs them:**
- `Reports/CONSTITUTION.md` (for rules)
- Task-specific reports named in your assignment.

**Do NOT read:** full history, old LVE reports, huge admin_sections unless the task is about them. Long reads waste your session — read in slices if needed.

## 9. FIRST REPLY — 8 LINES (EXACT FORMAT)
```
- LAST LVE: [number + title from CURRENT_STATE.md — or UNKNOWN if truly absent]
- RULES: [the rule about new tables and branches — quoted]
- THE APPS: [4 apps + 1-line role each]
- CURRENT OPEN GAP: [1 line from CURRENT_STATE.md]
- QA PROTOCOL: [3 steps in 1 line]
- OATH: "I have read the Takeover Card and CURRENT_STATE. I commit to the 5 Laws. I am ready for the execution prompt."
```

## 10. IF YOU CANNOT READ / IF SOMETHING IS UNCLEAR
- Cannot read a file → reply: `BLOCKED: cannot read <path>. Need Owner to paste or split.`
- Contradiction between files → **STOP and ask**. Do NOT guess, do NOT invent.
- Missing number → say `UNKNOWN`; do not fabricate.
- Unprovable source → drop that element and document (do not block the whole task).

## 11. OWNER'S PREFERENCES (from long dialogue)
- Wants SIMPLE UX. "ما قل وكفى خير مما كثر وألهي".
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

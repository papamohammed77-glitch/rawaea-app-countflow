# CountFlow — HANDOVER SNAPSHOT (Live State)
**Purpose:** Single source of truth for "where we are right now". Read this immediately after `CONSTITUTION.md`.
**Maintained by:** Every assistant, at the end of every phase (update this file, then commit).
**Last Updated:** 2026-12-14
**Last Verified Commit:** `9e257d8303e017cb21d9fcdc314cc1e0a51291c2` (Phase 2 closure)

---

## 1. PHASE STATUS (as of this snapshot)

| Phase | Scope | Status | Evidence |
|-------|-------|--------|----------|
| **Phase 1** | RLS Policies (Owner CRUD, Supervisor isolation, Counter append-only) | ✅ **CLOSED** | `Reports/PHASE_1_QA_VERIFICATION.md` (14 PASS / 0 FAIL) |
| **Phase 2** | Supervisor Drill-Down UI (Heatmap → Variance Modal) | ✅ **CLOSED** | `Reports/PHASE_2_BROWSER_CLICK_CONFIRMATION.md` (Owner `CLICK_OK`, variance -20, QA cleaned, commit `9e257d83`) |
| **Phase 3** | Owner God Mode (Admin Cockpit) + CI Fix | 🚫 **NOT STARTED** | This is the next task |

**Last verified point:** Phase 2 CLOSED. QA rows = 0. Ready for Phase 3.

---

## 2. THE NEXT TASK (Phase 3 — Owner God Mode + CI Fix)

**Part 1 — Fix CI (do first):**
- `CountFlow Counter Quality` fails at "Run Counter browser E2E".
- `CountFlow quality gate` fails at "Validate Playwright test discovery".
- Fix discovery/config so `npx playwright test --list` works. Do NOT fake tests.

**Part 2 — Owner Cockpit (in `countflow-admin.html`):**
- New tab visible only to Owner: `id="tab-owner-cockpit"`, label "Owner Cockpit".
- Live table of ALL `count_entries` (columns: id, project_id, product_id, raw_barcode, quantity, location_id, member_id, created_at).
- Each row: Edit (SweetAlert2 modal → UPDATE) and Delete (confirm → DELETE).
- Variance Dashboard using `count_expected_balances` (Expected / Counted / Variance).
- Owner-only visibility (use `counting_private.is_platform_owner()` check in JS).

**Part 3 — QA Verification (mandatory):**
- Create `QA_P3_` data (project, product, expected 100, entry 80).
- As Owner: open Cockpit → verify row → Edit to 90 → verify DB → Delete → verify gone.
- Delete ALL `QA_P3_` data → prove 0 rows.

**Part 4 — Report:** `Reports/PHASE_3_REPORT.md` (CI proof + code proof + QA proof + cleanup proof).

---

## 3. VERIFIED SCHEMA FACTS (as of Phase 2 — use these; still verify with `information_schema`)

| Fact | Value |
|------|-------|
| Owner function | `counting_private.is_platform_owner()` — **no arguments** |
| Expected balance column | `count_expected_balances.expected_quantity` |
| Product name column | `count_products.name` |
| Raw quantity column | `count_entries.quantity` |
| Base (generated) quantity | `count_entries.base_quantity` — **generated column; do NOT insert** |
| Member user column | `count_members.user_id` → `auth.users(id)` |
| Role values | `'supervisor'`, `'counter'`, `'auditor'` |
| Owner DELETE policy | `Owner delete catalog products` (migration `20261214172742`) |

**Note:** `count_entries` has NO direct FK to `count_expected_balances`. Joins use `product_id` + `location_id` + `project_id` (or the RPC `count_session_heatmap`).

---

## 4. OPEN DEBT (must be tracked; do not silently ignore)

1. **CI failing on main:** both workflows FAIL (not pending).
2. **Playwright unavailable in assistant environment:** Browser E2E = Owner manual click (`CLICK_OK`).
3. **65 public-schema tables without RLS:** Out of scope; Owner will clean later.
4. **Non-CountFlow tables cleanup:** Deferred to Owner.

---

## 5. MANDATORY READING ORDER (for a new assistant)

1. `Reports/CONSTITUTION.md` (governing law).
2. `Reports/HANDOVER_SNAPSHOT.md` (this file — live state).
3. `CURRENT_STATE.md` (detailed state).
4. Last 3 reports in `Reports/` (read evidence).
5. Then reply with the **Comprehension Test** (Section 10.4 of Constitution).

**Raw URLs:**
- Constitution: `https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/refs/heads/main/Reports/CONSTITUTION.md?nocache=1`
- This file: `https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/refs/heads/main/Reports/HANDOVER_SNAPSHOT.md?nocache=1`
- Current State: `https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/refs/heads/main/CURRENT_STATE.md?nocache=1`

**Note on caching:** Always append `?nocache=1` when reading raw GitHub URLs. Older cached versions may show stale state (Phase 2 "OPEN" instead of "CLOSED").

---

## 6. COMMITTED EVIDENCE INDEX

| Report | Purpose |
|--------|---------|
| `Reports/CONSTITUTION.md` | Governing law (v4.0) |
| `Reports/HANDOVER_SNAPSHOT.md` | This file — live state |
| `CURRENT_STATE.md` | Detailed LVE log |
| `Reports/PHASE_1_QA_VERIFICATION.md` | Phase 1 evidence (14 PASS) |
| `Reports/PHASE_2_BROWSER_CLICK_CONFIRMATION.md` | Phase 2 evidence (CLICK_OK, cleanup) |
| `Reports/PHASE_2_REPORT.md` | Phase 2 implementation report |
| `Reports/PHASE_2_FINAL_VERIFICATION.md` | Phase 2 API-proxy verification |
| `Reports/PHASE_2_QA_PREP_REPORT.md` | Phase 2 QA data prep |

---

## 7. HOW TO UPDATE THIS FILE

At the end of every phase, the assistant MUST:
1. Update the Phase Status table (mark the phase CLOSED, add evidence path).
2. Update the Next Task section.
3. Update Verified Schema Facts if any column/function changed.
4. Update Open Debt.
5. Update "Last Verified Commit" to the new commit SHA.
6. Commit to `main`.

If this file and `CURRENT_STATE.md` disagree, this file + last commit SHA on `main` win. Report any conflict.

---

**Acknowledgement:** I have read this snapshot and understood the current state. I will update it after my phase.

# CountFlow — HANDOVER SNAPSHOT (Live State)
**Purpose:** Single source of truth for "where we are right now". Read this immediately after `CONSTITUTION.md`.
**Maintained by:** Every assistant, at the end of every phase (update this file, then commit).
**Last Updated:** 2026-12-14
**Last Verified Commit:** `ab7a2d644a8eb952b8d16f7d13bd664132c18e15` (Owner Cockpit browser access test added; CI found stale sub-navigation expectation)

---

## 1. PHASE STATUS (as of this snapshot)

| Phase | Scope | Status | Evidence |
|-------|-------|--------|----------|
| **Phase 1** | RLS Policies (Owner CRUD, Supervisor isolation, Counter append-only) | ✅ **CLOSED** | `Reports/PHASE_1_QA_VERIFICATION.md` (14 PASS / 0 FAIL) |
| **Phase 2** | Supervisor Drill-Down UI (Heatmap → Variance Modal) | ✅ **CLOSED** | `Reports/PHASE_2_BROWSER_CLICK_CONFIRMATION.md` (Owner `CLICK_OK`, variance -20, QA cleaned, commit `9e257d83`) |
| **Phase 3** | Owner God Mode (Admin Cockpit) + CI Fix | 🟡 **IN PROGRESS — PART 1 CLOSED; PART 2 CODE IMPLEMENTED** | Owner Cockpit source and mock browser access tests committed; both workflows green on `f55cac0` (Counter has one unrelated retry-flake). Post-CI safety review patch requires revalidation; live `QA_P3_` verification/cleanup remains open. |

**Last verified point:** Phase 1, Phase 2 and Phase 3 Part 1 CI CLOSED. Phase 3 Part 2 Owner Cockpit source implemented and committed; CI and live QA remain pending. See `Reports/PHASE_3_OWNER_COCKPIT_IMPLEMENTATION.md` and `Reports/PHASE_3_OWNER_COCKPIT_AUDIT.md`.

---

## 2. THE NEXT TASK (Phase 3 — Owner God Mode + CI Fix)

**Part 1 — Fix CI: COMPLETED.**
- Both workflows passed on `772c0f1`: Counter Quality run `49371492063` (48 passed / 5 skipped); Quality Gate run `49371491962` (50 passed / 4 skipped).
- Both discovered 54 tests and passed Unit/source-contract checks. Quality Gate also passed Deno, app scripts/XLSX streaming, Pages build, production E2E and SHA parity.
- One Counter E2E test passed on retry after a first-attempt disabled-button timeout; tracked as a non-blocking flake in `Reports/PHASE_3_CI_FIX.md`.

**Part 2 — Owner Cockpit (source implemented; CI + live QA open):**
- Implemented contextual Owner-only subtab, paginated ledger using `counted_at`, batched display lookups, filters, edit/delete protections and read-only variance RPC.
- Unit/source-contract and mock-backed Playwright visibility/empty-ledger tests added. Legacy E2E expected only two subnav items; now updated to three. **Open conflict:** existing source/test enforce six Admin root tabs (`roles` and `members` separate), but the master primer specifies five with Users & Roles combined. Owner Cockpit remains a subnav and does not add another root tab. Revalidate both workflows.
- Live `QA_P3_` create/read/edit/delete/cleanup and Owner manual browser confirmation remain mandatory.
- Audit/schema evidence: `Reports/PHASE_3_OWNER_COCKPIT_AUDIT.md`; implementation: `Reports/PHASE_3_OWNER_COCKPIT_IMPLEMENTATION.md`.

**Part 3 — QA Verification (mandatory):**
- Create `QA_P3_` data (project, product, expected 100, entry 80).
- As Owner: open Cockpit → verify row → Edit to 90 → verify DB → Delete → verify gone.
- Delete ALL `QA_P3_` data → prove 0 rows.

**Part 4 — Report:** `Reports/PHASE_3_REPORT.md` (CI proof + code proof + QA proof + cleanup proof). **Separate schema audit:** `Reports/PHASE_3_OWNER_COCKPIT_AUDIT.md` (read-only findings).

---

## 3. VERIFIED SCHEMA FACTS (live rechecked 14 December 2026)

| Fact | Value |
|------|-------|
| Browser Owner check | `public.count_is_platform_owner()` — no arguments; returns boolean |
| Internal Owner check | `counting_private.is_platform_owner()` — no arguments; RLS-only helper |
| Expected quantity | `count_expected_balances.expected_quantity`; must be in product base unit |
| Count quantity | `count_entries.quantity`; stored in event's selected unit |
| Effective/base quantity | `count_entries.base_quantity` — GENERATED ALWAYS; never write |
| Count timestamp | `count_entries.counted_at`; there is **no** `count_entries.created_at` |
| Product display | `count_products.name, barcode, sku, base_unit, units` |
| Member display | `count_members.display_name, username, role` |
| Variance RPC | `public.count_session_heatmap(p_session_id uuid)`; Owner-readable, effective base-unit location metrics |
| Expected snapshot | `count_expected_balances` becomes locked after first count/reconciliation/finalization |
| Entry deletion | RESTRICT references from alerts, images, pending intake resolutions, and self-superseding entries |

**No direct FK** links `count_entries` to `count_expected_balances`; the existing RPC produces a safe effective-count/variance view. Full findings and RLS/trigger detail: `Reports/PHASE_3_OWNER_COCKPIT_AUDIT.md`.

---

## 4. OPEN DEBT (must be tracked; do not silently ignore)

1. **Counter E2E retry flake:** one offline unknown-item save test passed on retry after a first-attempt 30-second timeout on disabled `#saveBtn`; track and avoid hiding it. Both required CI workflows are currently green on `772c0f1`.
2. **Playwright unavailable in assistant environment:** the assistant cannot claim a local browser run; GitHub Actions is the browser-test runner for CI. Owner manual `CLICK_OK` protocol applied to Phase 2 and is already complete.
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

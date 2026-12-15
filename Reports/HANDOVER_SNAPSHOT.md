# CountFlow — HANDOVER SNAPSHOT (Live State)
**Purpose:** Single source of truth for "where we are right now". Read this immediately after `CONSTITUTION.md`.
**Maintained by:** Every assistant, at the end of every phase (update this file, then commit).
**Last Updated:** 2026-12-15
**Last Verified Commit:** `ddf46b0bbcc689dcff7527b32d789ebe60ce3421` (recovery plan recorded; read-only audit in progress)

---

## 0. CURRENT TAKEOVER — 15 DECEMBER 2026 (LATEST VERIFIED STATE)

**Latest main:** b75e3ed610bdba8277a9b80dc3cfb7dd4ac9db13; branch inventory confirms main only.  
**Latest LVE:** Reports/LVE-2026-12-15_OWNER_AUTHORIZATION_EXTENDED_AUDIT.md.  
**Latest CI:** Counter Quality 49553645560 SUCCESS; Quality Gate 49553645844 SUCCESS.

**Phase 1:** PARTIAL, not closed. Live DB inventory: 43/43 CountFlow base tables have RLS, 0 anon data grants, 58 SECURITY DEFINER count_* functions with zero anon EXECUTE and 55 authenticated EXECUTE, and 4/4 Storage buckets private. Auditor/Reviewer, Counter and Supervisor were denied Owner-only DB operations and had no Owner settings/client visibility. Owner helper bypass passed all 33 permission catalog codes and 23 client role grant codes. Owner transactional operation creation succeeded and was fully rolled back. Real deployed employee-browser login and direct-route acceptance remain open.

**Phase 2:** CLOSED; retain the prior real Owner click and QA_P2 cleanup report.  
**Phase 3 Part 1:** CLOSED. **Phase 3 Part 2:** source, CI and live DB checks PASS; Owner Cockpit visual CLICK_OK and QA_P3 cleanup remain pending under Constitution §15. QA_P3 currently has 1 project, 1 session and 1 entry; do not clean before the Owner's exact confirmation.  
**Phase 4:** Counter queue hardening and CI tests PASS; physical-device/airplane-mode/reopen acceptance remains open.  
**Phase 5:** Supervisor/Control copy simplification and CI regression PASS; full screen-by-screen usability acceptance remains open.  
**Phase 6:** OPEN until all previous acceptance gates are evidenced.

**Owner integrity conflict:** count_expected_balances_snapshot_guard blocks post-count/reconciliation/finalized balance mutation even for Owner. count_sessions_lifecycle_guard enforces lifecycle transitions and server-managed queue/timestamps even for Owner. Owner-originated count_audit_log rows are suppressed. Preserve these invariants; do not interpret Owner authority as a reason to remove triggers. Any override requires a reason-bearing audit path and reconciliation-impact design.

**Browser limitation:** the connected browser was an authenticated Owner session on Overview and supports page reading only. No employee browser sign-in or Cockpit click was performed by this audit. Do not claim otherwise. Exact manual reply for Owner Cockpit remains:
CLICK_OK: expected=100; counted=80; variance=-20; coverage=100%

**No new branch/table/bucket/repository was created.** The team overview anon grant was revoked and verified. QAROLLBACK transactional probe rows are zero after rollback. The old historical handover sections remain below.

---

## 1. PHASE STATUS (as of this snapshot)

| Phase | Scope | Status | Evidence |
|-------|-------|--------|----------|
| **Phase 1** | Owner authority, employee isolation, RPC/Edge/Storage review | 🟡 **PARTIAL** | Live DB authorization evidence in Reports/PHASE_1_OWNER_AUTHORIZATION_AUDIT.md; deployed employee-browser acceptance pending |
| **Phase 2** | Supervisor Drill-Down UI (Heatmap → Variance Modal) | ✅ **CLOSED** | `Reports/PHASE_2_BROWSER_CLICK_CONFIRMATION.md` (Owner `CLICK_OK`, variance -20, QA cleaned, commit `9e257d83`) |
| **Phase 3** | Owner Cockpit + CI Fix | 🟡 **PART 1 CLOSED; PART 2 SOURCE + CI + LIVE DB VERIFIED; OWNER CLICK/CLEANUP PENDING** | Latest CI green on b75e3ed; QA_P3_ Owner visual CLICK_OK and FK-safe cleanup remain pending under Constitution §15. |
| **Phase 4** | Counter performance/offline reliability | 🟡 **SOURCE + CI PASS; DEVICE ACCEPTANCE OPEN** | Reports/LVE-2026-12-15_OWNER_AUTHORIZATION_EXTENDED_AUDIT.md |
| **Phase 5** | Supervisor/Control UX simplification | 🟡 **COPY CHANGE + CI PASS; USABILITY ACCEPTANCE OPEN** | Reports/LVE-2026-12-15_OWNER_AUTHORIZATION_EXTENDED_AUDIT.md |
| **Phase 6** | Final security and release closure | ⏳ **OPEN** | All previous gates required |

**Last verified point:** Phase 1, Phase 2 and Phase 3 Part 1 CI CLOSED. Owner Cockpit source and both CI workflows are green on `67c39a7`; live Owner RLS update/delete, `count_is_platform_owner()` and heatmap variance are verified against isolated `QA_P3_` fixture. Owner visual `CLICK_OK` and cleanup remain pending by Constitution §15. See `Reports/PHASE_3_OWNER_COCKPIT_QA_PREP.md`.

---

## 2. THE NEXT TASK (Phase 3 — Owner God Mode + CI Fix)

**Part 1 — Fix CI: COMPLETED.**
- Both workflows passed on `772c0f1`: Counter Quality run `49371492063` (48 passed / 5 skipped); Quality Gate run `49371491962` (50 passed / 4 skipped).
- Both discovered 54 tests and passed Unit/source-contract checks. Quality Gate also passed Deno, app scripts/XLSX streaming, Pages build, production E2E and SHA parity.
- One Counter E2E test passed on retry after a first-attempt disabled-button timeout; tracked as a non-blocking flake in `Reports/PHASE_3_CI_FIX.md`.

**Part 2 — Owner Cockpit (source + CI green; live DB checks passed; browser click pending):**
- Implemented contextual Owner-only subtab, 50-row paginated ledger using `counted_at`, stable ordering, project/session filters, barcode search, edit/delete protections and read-only variance RPC.
- Both latest CI workflows PASS on `67c39a7`: Counter `49417091597` (50 passed / 6 skipped); Quality Gate `49417091594` (51 passed / 5 skipped); 275/275 Unit tests in both; 56 Playwright tests discovered. Mock Owner/non-Owner access test passed. Real Owner QA browser test is skipped because protected credentials are unavailable in CI.
- Live `QA_P3_` heatmap and RLS checks PASS: expected=100, counted=80, variance=-20, coverage=100%; actual Owner authenticated role updated 80→85 (generated base_quantity 85), restored 80, deleted the exact row successfully, and fixture was reinserted for visual acceptance.
- Real Owner visual confirmation and FK-safe Golden QA cleanup remain mandatory under Constitution §15. See `Reports/PHASE_3_OWNER_COCKPIT_QA_PREP.md` and `Reports/PHASE_3_OWNER_COCKPIT_IMPLEMENTATION.md`.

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

1. **Owner browser click and QA cleanup:** `QA_P3_` fixtures intentionally remain. Owner must confirm 100/80/-20/100% using `Reports/PHASE_3_OWNER_COCKPIT_QA_PREP.md`; only then clean exact fixture rows and prove zero.
2. **Real Owner Playwright credentials:** protected `COUNTFLOW_OWNER_EMAIL/PASSWORD` are unavailable to CI, so the live Owner E2E is skipped; do not claim it passed.
3. **Navigation conflict:** six existing root tabs versus five-root Users & Roles spec; separate consolidation phase required.
4. **65 public-schema tables without RLS:** Out of scope; Owner will clean later.
5. **Non-CountFlow tables cleanup:** Deferred to Owner.\n6. **Owner navigation decision:** Constitution v4.1 (15 Dec 2026) explicitly keeps six Admin root tabs; Users and Roles & Permissions remain separate. This supersedes older five-tab combined-navigation wording.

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

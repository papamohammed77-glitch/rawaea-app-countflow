# CountFlow — HANDOVER SNAPSHOT (Live State)
**Purpose:** Single source of truth for "where we are right now". Read this immediately after `CONSTITUTION.md`.
**Maintained by:** Every assistant, at the end of every phase (update this file, then commit).
**Last Updated:** 2026-12-15
**Latest verified application/test baseline:** d10fea3030efe9e5658ba909904c47c9fa248f6c (main only; documentation commits follow this tested baseline)
**Latest documentation sync:** CURRENT_STATE.md 64270be5846a28d81c35d5947d1cad3b97180c1a; Reports/HANDOVER_SNAPSHOT.md is being synchronized in this commit.

---

## 0. CURRENT TAKEOVER — 15 DECEMBER 2026 (LATEST VERIFIED STATE)

**Latest verified application/test commit:** d10fea3030efe9e5658ba909904c47c9fa248f6c; documentation follows on main. Branch inventory confirms main only.  
**Latest LVE:** Reports/LVE-2026-12-15_PHASE4_COUNTER_RELIABILITY_AND_LIVE_E2E.md and Reports/LVE-2026-12-15_OWNER_AUTHORIZATION_EXTENDED_AUDIT.md §11.  
**Latest CI:** Counter Quality 49569660171 SUCCESS; Quality Gate 49569660102 SUCCESS; 57 Playwright tests discovered.

**Latest CI counts:** 282/282 unit/source tests PASS. Counter browser: 51 passed / 6 skipped. Production browser: 52 passed / 5 skipped.

**Phase 1:** PARTIAL. Backend live RLS/RPC/Edge/Storage evidence is recorded, but deployed employee-browser acceptance and the policy decision for Owner immutable-snapshot/lifecycle override and a persisted Owner audit path remain open.

**Phase 2:** CLOSED; preserve prior Owner click and QA_P2 cleanup evidence.  
**Phase 3 Part 1:** CLOSED. **Phase 3 Part 2:** Source, CI and live DB checks pass; Owner Cockpit visual CLICK_OK and QA_P3 cleanup still pending under Constitution §15. QA_P3 fixture remains 1 project, 1 session, 1 entry; do not clean before exact Owner confirmation.  
**Phase 4:** Source, CI, and live rollback-only unknown-entry database E2E PASS. The SQL test created a temporary session, registered a device through count_touch_presence, inserted branch/shelf/item unknown events, verified generated base_quantity=7, rejected a duplicate event key, rolled back, then independently proved zero QA sessions/devices/entries/presence. The Playwright reload failure was fixed by blocking Service Workers in the mock E2E harness and asserting zero registrations after reload. Physical-device/airplane-mode/close/reopen/reconnect acceptance remains open.  
**Admin UX latest:** repetitive client-directory instructions and duplicate catalog action text were removed; import mapping and no-stock/no-financial-posting safeguards remain. The new source contract is included in the 282/282 unit suite.
**Phase 5:** Supervisor/Control copy simplification and CI PASS; full screen-by-screen usability acceptance remains open.  
**Phase 6:** OPEN until every previous gate is evidenced.

**Owner integrity conflict:** count_expected_balances_snapshot_guard blocks post-count/reconciliation/finalized balance mutation even for Owner. count_sessions_lifecycle_guard enforces lifecycle transitions and server-managed queue/timestamps even for Owner. Owner-originated count_audit_log rows are suppressed. Preserve these invariants; an override requires a reason-bearing audit path and reconciliation-impact design.

**Browser limitation:** connected browser was authenticated as Owner on Overview and supports page reading only. No actual employee browser sign-in or Owner Cockpit click was performed by this audit. Exact Owner confirmation remains:
CLICK_OK: expected=100; counted=80; variance=-20; coverage=100%

**No new branch/table/bucket/repository was created.** The count_team_overview anon grant was revoked and verified. Owner transactional operation probe was rolled back and verified zero. The Phase 4 unknown-entry SQL test was also rolled back and its post-state independently verified at zero. Historical sections remain below.

---

## 1. PHASE STATUS (as of this snapshot)

| Phase | Scope | Status | Evidence |
|-------|-------|--------|----------|
| **Phase 1** | Owner authority, employee isolation, RPC/Edge/Storage review | 🟡 **PARTIAL** | Live DB authorization evidence in Reports/PHASE_1_OWNER_AUTHORIZATION_AUDIT.md; deployed employee-browser acceptance pending |
| **Phase 2** | Supervisor Drill-Down UI (Heatmap → Variance Modal) | ✅ **CLOSED** | `Reports/PHASE_2_BROWSER_CLICK_CONFIRMATION.md` (Owner `CLICK_OK`, variance -20, QA cleaned, commit `9e257d83`) |
| **Phase 3** | Owner Cockpit + CI Fix | 🟡 **PART 1 CLOSED; PART 2 SOURCE + CI + LIVE DB VERIFIED; OWNER CLICK/CLEANUP PENDING** | Latest CI green on d10fea303; QA_P3_ Owner visual CLICK_OK and FK-safe cleanup remain pending under Constitution §15. |
| **Phase 4** | Counter reliability/device approval | 🟡 **SOURCE + CI + LIVE DB E2E PASS; PHYSICAL DEVICE OPEN** | 57 Playwright discovered; 281/281 unit/source; 51 Counter / 52 production browser pass; rollback-only unknown-entry E2E and zero post-rollback proof in latest LVE. |
| **Phase 5** | Supervisor/Control UX simplification | 🟡 **COPY CHANGE + CI PASS; USABILITY ACCEPTANCE OPEN** | Reports/LVE-2026-12-15_OWNER_AUTHORIZATION_EXTENDED_AUDIT.md |
| **Phase 6** | Final security and release closure | ⏳ **OPEN** | All previous gates required |

**Last verified application/test point:** CI is green on 6986b617 (281/281 unit/source; Counter browser 51 passed / 6 skipped; production browser 52 passed / 5 skipped). Phase 1's backend live authorization checks pass but deployed employee-browser acceptance is still open. Phase 2 remains closed. Phase 3 Owner Cockpit source/CI/live DB checks pass; Owner visual CLICK_OK and QA_P3 cleanup remain pending by Constitution §15. See Reports/PHASE_3_OWNER_COCKPIT_QA_PREP.md.

---

## 2. CURRENT NEXT TASKS — CONTINUE FROM THE VERIFIED BASELINE

1. **Phase 4 physical-device acceptance:** run real airplane-mode capture → close/reopen → reconnect → verify exactly-once sync and queue zero on a genuine Counter device. The SQL rollback E2E is closed; this device test is not.
2. **Phase 1 employee-browser acceptance:** use actual employee identities (auditor/client manager, supervisor, counter) in the deployed Admin app. Verify License, Audit, Owner Cockpit, and Clients visibility rules; direct URL/DOM invocation; direct RPC/API denials. Existing SQL JWT-role tests are live DB tests, not browser login acceptance.
3. **Owner Cockpit mandatory click:** Owner opens Admin → Owner Cockpit → QA_P3 Owner Cockpit → QA_P3 Owner Cockpit Operation → searches QAP3OWNERITEM and confirms expected 100 / counted 80 / variance -20 / coverage 100%. Reply with the exact CLICK_OK string in Section 4 before any QA cleanup.
4. **Resolve the Owner authority semantics:** keep expected-balance snapshot and session lifecycle guards intact. Define a reason-bearing override and persisted Owner audit path before any request to override immutable snapshots or session workflows.
5. **Phase 5 Supervisor/Control:** finish screen-by-screen copy/usability acceptance while preserving the legacy pending-intake resolver until its data/dependencies are reconciled with direct count_entries unknown events.
6. **Phase 6:** final full regression, QA cleanup after the Owner click, and release-state documentation.

Do not restart from zero. Read the new LVE first, then the historical evidence below. Do not clean QA_P3 or bypass integrity triggers.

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

1. **Owner Cockpit browser click and QA cleanup:** QA_P3 fixtures intentionally remain. Owner must confirm 100/80/-20/100% using Reports/PHASE_3_OWNER_COCKPIT_QA_PREP.md. Only then clean exact fixture rows in FK-safe order and prove all QA_P3 counts are zero.
2. **Real employee browser acceptance:** live SQL tests passed using authenticated JWT claims, but no real deployed browser sign-in was performed for employee auditor, supervisor, counter or client-manager identities.
3. **Owner integrity/authority conflict:** expected-balance snapshot and session lifecycle guards apply to Owner too. Do not remove them or offer unrestricted overrides without a reason-bearing, auditable correction design and reconciliation-impact handling.
4. **Owner audit suppression:** Owner-originated count_audit_log rows are suppressed, so Cockpit confirmation reasons are not persisted there. Define the approved Owner audit trail before enabling high-impact overrides.
5. **Non-CountFlow tables:** 65 public-schema tables reported without RLS remain outside CountFlow scope and untouched. They need a separate system-level plan, not a blanket policy change.
6. **Legacy intake convergence:** Supervisor and Control retain count_pending_intakes / count_pending_intake_resolutions. Keep this path until old rows, FK/RPC dependencies, and resolution state are migrated/reconciled safely.
7. **Physical-device and usability acceptance:** Counter airplane-mode/reopen acceptance and full Supervisor/Control screen-by-screen UX acceptance remain open.

**Admin navigation:** Constitution v4.1 keeps six roots: Overview, Clients, Operations, Items, Roles & Permissions, Users. Users and Roles remain separate. The older five-root combined wording is superseded.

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
| `Reports/CONSTITUTION.md` | Governing law (v4.1) |
| `Reports/HANDOVER_SNAPSHOT.md` | This file — live state |
| `CURRENT_STATE.md` | Detailed LVE log |
| `Reports/PHASE_1_QA_VERIFICATION.md` | Phase 1 evidence (14 PASS) |
| `Reports/PHASE_2_BROWSER_CLICK_CONFIRMATION.md` | Phase 2 evidence (CLICK_OK, cleanup) |
| `Reports/PHASE_2_REPORT.md` | Phase 2 implementation report |
| `Reports/PHASE_2_FINAL_VERIFICATION.md` | Phase 2 API-proxy verification |
| `Reports/PHASE_2_QA_PREP_REPORT.md` | Phase 2 QA data prep |
| Reports/LVE-2026-12-15_OWNER_AUTHORIZATION_EXTENDED_AUDIT.md | Extended live Owner/employee/RPC/Edge/Storage/CI audit and open gates |
| Reports/PHASE_1_OWNER_AUTHORIZATION_AUDIT.md | Phase 1 authorization matrix with Section 14 live evidence |
| Reports/LVE-2026-12-15_PHASE4_COUNTER_RELIABILITY_AND_LIVE_E2E.md | Service Worker mock reload root cause/fix, latest CI 282-pass evidence, live rollback-only unknown-entry DB E2E and zero post-state |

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

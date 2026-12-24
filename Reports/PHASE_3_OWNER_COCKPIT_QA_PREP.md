# PHASE 3 — OWNER COCKPIT LIVE QA PREPARATION AND EVIDENCE

**Status:** SOURCE + BOTH CI WORKFLOWS GREEN; LIVE DATABASE RLS / HEATMAP VERIFIED; OWNER BROWSER CONFIRMATION PENDING; QA DATA INTENTIONALLY RETAINED.  
**Date:** 15 December 2026 — Africa/Cairo.  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`, branch `main` only.  
**Verified main commit:** `67c39a79f99b399c9f3fd14b84cabefb1a5521ef`.  
**Database:** `rawaea-staging` (`hfzznsiprnwkpayskzhu`).

## 1. Phase status

- Phase 1: CLOSED.
- Phase 2: CLOSED; real Owner `CLICK_OK` and QA_P2 cleanup are in `Reports/PHASE_2_BROWSER_CLICK_CONFIRMATION.md`.
- Phase 3 Part 1 (CI repair): CLOSED / GREEN.
- Phase 3 Part 2 (Owner Cockpit source): IMPLEMENTED / BOTH CI WORKFLOWS GREEN.
- Live database RLS / edit / delete / variance checks: PASS.
- Real Owner browser confirmation: PENDING.
- Golden QA cleanup: PENDING the §15 click; do not clean beforehand.

## 2. CI evidence on the latest main commit

Both workflows targeted exactly `67c39a79f99b399c9f3fd14b84cabefb1a5521ef` and concluded SUCCESS:

| Workflow | Run ID | Conclusion | Playwright result |
|---|---:|---|---|
| CountFlow Counter Quality | `49417091597` | SUCCESS | 50 passed / 6 skipped |
| CountFlow quality gate | `49417091594` | SUCCESS | 51 passed / 5 skipped |

Both runs discovered **56 tests in one file** and passed Unit/source-contract tests: **275 passed / 0 failed / 0 skipped**. The mock-backed Owner Cockpit access test passed in both.

Quality Gate also passed Deno Edge Function type-check, application scripts and streamed XLSX tests, allowlisted Pages build, public production browser E2E and production commit parity.

**Qualification:** the real Owner login/UI tests (including `Owner Cockpit live QA reads the ledger...`) were skipped because protected `COUNTFLOW_OWNER_EMAIL` / `COUNTFLOW_OWNER_PASSWORD` credentials are not configured in CI. The mock test does not substitute for real Owner acceptance. No real Owner browser pass is claimed.

## 3. Current QA_P3 fixture (must remain until Owner confirms)

All fixtures use existing tables only. No migration, table, RLS policy, GRANT, RPC, trigger, Storage or Auth change was made.

| Entity | Count | QA identity |
|---|---:|---|
| Project | 1 | `QA_P3 Owner Cockpit` / `QAP3-OWNER-20261215` |
| Session | 1 | `QA_P3 Owner Cockpit Operation` |
| Locations | 2 | `QAP3-SITE` and child `QAP3-SHELF` |
| Project product | 1 | `QA_P3 Owner Cockpit Item`, barcode `QAP3OWNERITEM`, base unit `قطعة` |
| Platform catalog master | 1 | `QAP3-OWNER-SKU` / barcode `QAP3OWNERITEM` |
| Catalog barcode identifiers | 1 | Existing identifier-sync trigger |
| Project member | 1 | Auto-created Owner membership from existing project bootstrap trigger |
| Expected balance | 1 | 100 `قطعة` |
| Count entry | 1 | 80 `قطعة`, generated `base_quantity=80` |
| Project audit rows | 3 | Existing project/session/member audit triggers |

The session is active. The count entry is `entry_kind='correction'`, `correction_action='bulk_replace'`, quantity 80, correction target 80. PostgreSQL generated `base_quantity`; it was not written directly.

## 4. Live heatmap proof under Owner identity

Called `public.count_session_heatmap(session_id)` under Owner context, including through the `authenticated` role after setting the Owner JWT subject:

| Metric | Verified |
|---|---:|
| Expected | **100** |
| Counted base quantity | **80** |
| Variance | **−20** |
| Coverage | **100%** |
| Expected positions | 1 |
| Counted positions | 1 |
| Location | `QAP3-SITE / QAP3-SHELF` |
| Location status | `complete` |

The authenticated-role check returned `count_is_platform_owner() = true`; the Owner could read the QA project and the one QA entry.

## 5. Live RLS and conversion-trigger proof

Only the isolated QA row was targeted, always with both its row ID and project ID:

1. Under `SET LOCAL ROLE authenticated` + Owner subject, updated quantity to 85 and correction target to 85.
2. PostgreSQL returned quantity 85, unit factor 1 and generated base quantity 85.
3. Restored quantity and target to 80.
4. Deleted the exact QA row under the same Owner identity; the remaining row count was 0.
5. Reinserted that exact QA event to retain the fixture for the visual check.

Current final recheck confirms quantity/base quantity/correction target are all **80** and heatmap is again 100 / 80 / −20. No non-QA data was updated/deleted.

This proves live DB RLS mutation and trigger semantics, not a real human browser click.

## 6. Current dependency inventory

| Table group | Current rows |
|---|---:|
| Project / sessions / locations / members / project products | 1 / 1 / 2 / 1 / 1 |
| Catalog master / catalog identifiers | 1 / 1 |
| Expected balances / count entries | 1 / 1 |
| Project audit log rows | 3 |
| Alerts / entry images / shelf images | 0 / 0 / 0 |
| Assignments / devices / presence | 0 / 0 / 0 |
| Pending intakes / resolutions | 0 / 0 |
| Reconciliation runs / lines / recount tasks | 0 / 0 / 0 |
| Exports / imports / import rows | 0 / 0 / 0 |
| Location/product aliases | 0 / 0 |
| Teams / session teams / members | 0 / 0 / 0 |

The catalog master is a deliberate QA row: the existing `count_products` trigger requires/creates a canonical platform item. The platform catalog was empty before this QA; this master is linked to the QA project product and must be removed after that project product. The catalog identifier is a generated dependent row.

## 7. Mandatory Owner browser confirmation (§15)

The connected browser did not contain an authenticated CountFlow Admin tab. CI skipped real Owner login because protected credentials are unavailable. The Owner must perform the visual check.

Open:

`https://rawaea-app-countflow.pages.dev/countflow-admin.html`

Then:
1. Sign in with the real platform Owner account.
2. Open **إدارة العمليات** and expand **سجل العد والفروقات**.
3. Filter **ملف التكليف** to `QA_P3 Owner Cockpit`.
4. Filter **عملية الجرد** to `QA_P3 Owner Cockpit Operation`.
5. Search barcode `QAP3OWNERITEM`.
6. Confirm one record: `QA_P3 Owner Cockpit Item`, quantity 80 `قطعة`, base quantity 80, QA site/shelf and Owner member.
7. Select that same operation in the variance selector. Confirm expected **100**, counted **80**, variance **−20**, coverage **100%**.
8. This is a read-only confirmation. Do not use Edit/Delete or alter any QA_P3 record.

Reply exactly:

`CLICK_OK: expected=100; counted=80; variance=-20; coverage=100%`

If the screen differs, reply `CLICK_FAIL:` and the displayed result. Do not edit or delete the QA row during this read-only visual confirmation. The automated live Owner E2E is also read-only.

## 8. Cleanup plan (execute only after CLICK_OK)

Delete only these QA rows, in dependency-safe order:
1. Exact QA `count_entries`.
2. Exact QA `count_expected_balances`.
3. Exact QA `count_sessions`.
4. Exact QA `count_products`.
5. Child QA shelf, then parent QA site.
6. Exact QA project (existing FK cascades remove the auto-created Owner membership and its project-scoped audit rows).
7. Exact QA `count_catalog_products`; its generated `count_catalog_product_identifiers` child cascades.
8. Query all relevant tables and QA_P3 markers; prove zero.

Never delete the Owner Auth user, bypass RLS, disable triggers or touch existing customer records.

## 9. Open issues

- Owner browser confirmation remains pending. Do not close Phase 3 or clean QA before the click.
- Owner reason text is intentionally not persisted: `count_audit_skip_platform_owner_actor` suppresses Owner audit inserts; the UI discloses this.
- The Admin source exposes six root tabs (`roles` distinct from `members`). This now matches the explicit Owner directive recorded in Constitution v4.1 (15 Dec 2026): keep Users and Roles & Permissions separate. The former five-tab combined-navigation conflict is superseded; no navigation consolidation is required.

**Current determination:** source + CI + live DB/RLS proof complete; Owner browser acceptance and Golden QA cleanup remain open.


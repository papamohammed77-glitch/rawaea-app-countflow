# PHASE 3 — OWNER COCKPIT IMPLEMENTATION (CODE + SOURCE CONTRACT)

**Status:** IMPLEMENTED IN SOURCE; GITHUB ACTIONS VALIDATION PENDING; LIVE QA NOT STARTED.  
**Date:** 14 December 2026 — Africa/Cairo.  
**Baseline:** `03db36c1e1372daf94e255fe2fdb5b6bcd1b4e21`; branch `main` only.  
**Scope:** `countflow-admin.html` and source-contract tests only. No Supabase changes.

## Delivered UI

- Added Owner Cockpit as contextual sub-navigation under Overview; no new root navigation area.
- Added owner-only visibility using existing `data-owner-only`.
- Added a 50-row server-paginated count ledger, project/session filters, barcode search, newest-first `counted_at` ordering, and bounded lookup queries for product/location/member labels.
- Added summary metrics for entries, unresolved rows, projects and sessions.
- Added read-only variance dashboard through `count_session_heatmap(p_session_id)`, with totals and per-location Expected/Counted/Variance/Coverage.
- Re-checks Owner identity via `count_is_platform_owner()` before loading or mutating.

## Mutation safeguards

- Edit changes quantity and, for registered product count events, a registered unit. It does not change identity, project, session, product, member, location or barcode identifiers.
- Generated `base_quantity` is not included in payload; existing DB trigger recalculates conversion.
- Correction target metadata is recomputed for supported correction events; delete-card stays negative and target zero.
- Context-only unknown branch/shelf markers cannot be edited as quantity rows.
- Edit and Delete require a reason and explicit second confirmation.
- Delete is scoped by row ID plus project ID. FK RESTRICT is handled without cascading or deleting evidence.
- Variance does not write to `count_expected_balances`; snapshot is protected after count/reconciliation/finalization.
- Owner audit inserts are suppressed by `count_audit_skip_platform_owner_actor`; UI discloses that no `count_audit_log` row is created.

## Tests and validation

- Added Unit/source-contract coverage for Owner-only placement, identity recheck, counted_at pagination, scoped update/delete and variance RPC.
- GitHub Actions validation is pending for this commit. No local Playwright run is claimed.
- Live `QA_P3_` data has not been created; phase is not complete until live acceptance and cleanup.

## Change boundary

- No migrations, tables, policies, GRANTs, triggers, functions, Storage, or business database data changed.
- No QA database data, branches or temporary repository files created.


## 4. Mock-backed browser acceptance added

Added Playwright test:
`Owner Cockpit is visible only to the platform Owner and loads the paginated ledger`.

Coverage:
- authenticated platform Owner sees the contextual Owner Cockpit sub-navigation;
- clicking it opens `#tab-owner-cockpit`;
- the ledger query resolves and renders the empty-state in the no-fixture mock;
- a non-Owner session does not see the navigation or the Owner Cockpit section.

This is a local-mock browser contract test, not a live Supabase Owner acceptance test. The live QA and Owner click remain separate required gates.


## 5. CI follow-up — update legacy navigation source assertion

First Actions run after adding the Owner Cockpit reported one Unit/source-contract failure in the pre-existing test `Admin UI uses grouped accessible navigation, icons, SweetAlert2 and sticky table headers`. The app correctly exposed the additional contextual subtab `owner-cockpit`, but that test still expected only `audit` and `license`.

Correction:
- Updated the expected sub-navigation list to `["audit", "license", "owner-cockpit"]`.
- Preserved the explicit root navigation assertion: exactly five root tabs `overview, clients, operations, products, members`.
- No application code or database changes were needed for this correction.
- The new mock-backed Owner/non-Owner E2E test is now part of the latest `main` test suite; CI must revalidate it.



## 6. Governance conflict discovered — root navigation count

The existing Admin app and its long-standing Playwright navigation contract expose six root tabs:
`overview, clients, operations, products, roles, members`.

The user-supplied CountFlow master primer specifies five Admin tabs:
`Overview, Clients, Operations, Items, Users & Roles`, with Roles combined under Users.

**Status: CONFLICT / UNRESOLVED.**
This Owner Cockpit change preserves the existing six-root-tab structure and adds only a contextual subtab under Overview. The separate Roles root tab has not been moved/merged as part of the Owner Cockpit scope. A dedicated navigation-consolidation phase is required to meet the five-root-tab product specification without risking role-management access or permission flows.

The current Playwright test named `six-tab navigation keeps role management separate from users for an isolated Owner session` intentionally continues to verify the legacy six-root-tab behavior until that separate consolidation is implemented.

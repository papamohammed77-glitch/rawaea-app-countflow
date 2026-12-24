# PHASE 3 OWNER COCKPIT — LIVE SCHEMA AND SAFETY AUDIT

**Status:** READ-ONLY AUDIT COMPLETE; IMPLEMENTATION NOT STARTED.  
**Date:** 14 December 2026 — Africa/Cairo.  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`, branch `main` only.  
**Repository HEAD at audit:** `0b5eccd99dc83df365232719960d34db80a57d38`.  
**Admin source blob at audit:** `f4fe39c6bf92d31d09f16bc307695b964961fb18`.  
**Database:** `rawaea-staging` (`hfzznsiprnwkpayskzhu`).  
**Scope:** live read-only schema, RLS, trigger, FK, RPC and current Admin source inspection. No writes were executed.

## 1. Governing baseline and continuation point

- Phase 1 (RLS): CLOSED; existing evidence report remains authoritative.
- Phase 2 (Supervisor drill-down): CLOSED; Owner confirmed the real browser click; `QA_P2_` fixture cleanup verified at zero across 113 public tables.
- Phase 3 Part 1 (CI): CLOSED / GREEN on commit `772c0f11d4c714bf796666fff19d30e070e54671`.
- Both CI workflows on that exact commit passed: Counter Quality run `49371492063` (48 passed / 5 skipped) and Quality Gate run `49371491962` (50 passed / 4 skipped). 54 tests were discovered in both; Unit/source-contract suites passed. One Counter E2E test passed on retry after a first-attempt timeout and remains a non-blocking flake.
- Branch inventory at the start of this audit contained only `main`.

## 2. Exact live schema facts

### 2.1 `public.count_entries`

Live columns inspected through `information_schema.columns` include:

`id, session_id, project_id, product_id, location_id, member_id, client_event_id, quantity, unit, scan_code, device_id, counted_at, revision, supersedes_id, note, count_round, recount_task_id, unit_factor_to_base, base_quantity, entry_kind, correction_action, correction_target_quantity, raw_barcode, raw_shelf_barcode, raw_branch_barcode, branch_location_id`.

Critical corrections to the requested/hand-over concept:
- There is **no `created_at`** column on `count_entries`.
- The exact timestamp column is **`counted_at`** (NOT NULL, default `now()`).
- `base_quantity` is `GENERATED ALWAYS`; do not include it in INSERT or UPDATE payloads.
- The row identity/relationship columns, product/location context, raw barcode fields, unit, quantity and event metadata were verified.
- Unique key `(session_id, client_event_id)`; `id` primary key and unique `(id, project_id)`.

### 2.2 Expected balances and product/location metadata

- `count_expected_balances.expected_quantity` is numeric and must use the product's `base_unit`; a check/trigger validates that.
- Expected-balance fields include `project_id, session_id, product_id, location_id, expected_quantity, unit, source_batch_id, snapshot_at, created_at, updated_at`.
- `count_products` includes `name, barcode, sku, base_unit, units, is_active`; `search_text` is generated.
- `count_locations` includes `id, project_id, parent_id, location_type, code, name`.
- `count_members` includes `id, project_id, user_id, display_name, username, role, status`.
- `count_sessions` includes `id, project_id, name, status` and operation metadata.

### 2.3 RLS and grants

All inspected tables (`count_entries`, `count_expected_balances`, `count_products`, `count_locations`, `count_members`, `count_sessions`, `count_projects`) have RLS enabled.

For `count_entries`:
- `authenticated` has the table-level SELECT/INSERT/UPDATE/DELETE privileges, but RLS still decides which rows are accessible.
- Owner policy `Owner full access entries` is `FOR ALL`, with both `USING` and `WITH CHECK` set to `counting_private.is_platform_owner()`.
- Counter insert remains constrained by `count_entries_insert` and `counting_private.can_insert_count_entry(...)`.
- Supervisor and other roles have read-only policies; no Counter UPDATE/DELETE policy exists.
- `anon` has no SELECT privilege.

Owner verification:
- Internal function `counting_private.is_platform_owner()`: zero arguments, returns boolean, STABLE, SECURITY DEFINER, checks the UUID-bound owner identity and confirmed Auth email.
- Public API wrapper `public.count_is_platform_owner()`: zero arguments, returns boolean, STABLE, SECURITY DEFINER; it is the existing RPC used by `countflow-admin.html`.
- Frontend must re-check via `db.rpc('count_is_platform_owner')`; never call the private schema from the browser. Server-side RLS remains the enforcement layer.

### 2.4 Triggers and write semantics

Verified enabled triggers on `count_entries`:
- queue barrier guard (BEFORE INSERT)
- unknown count-entry scope guard (BEFORE INSERT)
- unit conversion guard (BEFORE INSERT OR UPDATE OF `product_id, quantity, unit`)
- identifier resolution (AFTER INSERT)
- automatic anomaly alerts (AFTER INSERT and AFTER UPDATE OF `product_id, location_id`)
- realtime broadcast (AFTER INSERT)

The unit conversion trigger recalculates `unit_factor_to_base`; the generated `base_quantity` follows the base-unit conversion. Unknown-product events with a raw barcode are supported; context-only markers require zero quantity and a raw branch/shelf barcode. Do not update the product/session/member/location identity fields from the cockpit.

## 3. Variance dashboard — safe source

- Existing public RPC: `count_session_heatmap(p_session_id uuid) RETURNS jsonb`.
- It checks `counting_private.is_supervisor(project_id)`; that function returns true for the platform Owner.
- It uses `counting_private.session_effective_counts(p_session_id)`, which aggregates generated `base_quantity` and handles reviewed recount baselines.
- Its result includes session totals and per-location `expected_quantity, counted_quantity, variance_quantity, expected_positions, counted_positions, coverage_percent, status`.
- It is suitable for a read-only Expected / Counted / Variance dashboard. The returned metric is per location, not a product-level balance table.
- `count_expected_balances` has a snapshot guard: INSERT/UPDATE/DELETE are rejected after the first count event, after reconciliation, or after the session enters review/completed. The cockpit must not edit or delete expected balances.

## 4. Delete constraints — protect evidence

Inbound FKs to `count_entries` were inspected:

| Referencing table | FK | Delete action |
|---|---|---|
| `count_alerts` | `(entry_id, project_id)` | RESTRICT |
| `count_entry_images` | `(entry_id, project_id)` | RESTRICT |
| `count_pending_intake_resolutions` | `(count_entry_id, project_id)` | RESTRICT |
| `count_entries` | `supersedes_id` self-reference | NO ACTION |

Owner Delete must be a confirmed direct delete scoped by both row ID and project ID. On FK restriction, stop and show that the row has linked evidence/dependent events; do not delete alerts, images, resolutions, or child events automatically and do not disable protections.

## 5. Owner audit behavior

`count_audit_log` has columns `id` (identity), `project_id, actor_id, action, entity_type, entity_id, details, created_at`. Its RLS:
- allows INSERT when `counting_private.is_supervisor(project_id)` and `actor_id=auth.uid()`;
- its read policy explicitly excludes events where `counting_private.is_platform_owner_actor(actor_id)` is true.

Additionally, migration `20261205000715_countflow_platform_owner_immutable_identity_owner_credentials_audit_suppression_v1.sql` creates `count_audit_skip_platform_owner_actor` BEFORE INSERT; its trigger function returns NULL for Owner actor IDs. Owner-generated rows are therefore not inserted at all, not merely hidden from SELECT. Do not attempt to write a false audit event; the UI discloses this current platform rule. Do not add a new table or alter existing policies for this task.

## 6. Existing Admin source and UI placement

Verified in `countflow-admin.html`:
- The application has the five constitutional root areas; Owner Audit and License are contextual sub-navigation items under Overview.
- Existing owner visibility mechanism is `data-owner-only` plus `showApp()`.
- Existing identity check is `isPlatformOwner()` calling `count_is_platform_owner`.
- Existing confirmation/reason helpers are `confirmAction()` and `promptReason()`; the latter enforces a reason of at least 10 characters.
- `activateTab()` maps contextual views to their root navigation area.
- The Owner Cockpit should therefore be a `.nav-sub[data-subtab="owner-cockpit"]` and `section#tab-owner-cockpit[data-owner-only]`; do not add a sixth root tab.
- For the ledger, paginate server-side (50 rows) and use `counted_at`; do not fetch the 90k+ ledger into browser memory.

## 7. Implementation contract for the next step

1. Add an Owner-only contextual cockpit in the existing Admin app.
2. Load only a page of `count_entries` with `counted_at` ordering and exact filters; resolve display names/products/locations for the current page in bounded batched queries.
3. Re-check Owner identity through `count_is_platform_owner` before listing and every mutation. Keep RLS as the backend authority.
4. Permit only scoped quantity/unit corrections on supported entry kinds; do not change immutable identifiers or generated `base_quantity`. Preserve registered unit conversion via the existing trigger.
5. Require a reason and an explicit confirmation for each update/delete. Preserve unknown context markers and do not offer them as editable count quantities.
6. Handle dependent-FK delete failures without cascading or touching linked evidence.
7. Use `count_session_heatmap` for read-only location variance; do not update expected balances.
8. Add mock-backed Playwright coverage and source-contract tests for visibility, page query, owner check, update/delete scoping, FK-safe error handling, and variance rendering.
9. Then prepare `QA_P3_` database records using existing schema only, verify Owner UI against real data, pause for the Owner's real browser confirmation if needed under Constitution §15, clean only after successful acceptance, and prove zero QA rows.
10. Write `Reports/PHASE_3_REPORT.md` with code/CI/SQL/QA cleanup proof; update `CURRENT_STATE.md` and `HANDOVER_SNAPSHOT.md`.

## 8. Audit execution boundary

- This was read-only inspection only.
- No SQL write, migration, DDL, GRANT, RLS policy, RPC, trigger, Storage, or production data change.
- No QA database records were created.
- No branches, new tables, or temporary repository files were created.

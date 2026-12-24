# PHASE 2 QA PREPARATION REPORT — OWNER ONE-CLICK HANDOFF

**Status:** QA DATA PREPARED / AWAITING OWNER ONE-CLICK / PHASE 2 OPEN  
**Date:** 14 December 2026 (Africa/Cairo)  
**Repository:** papamohammed77-glitch/rawaea-app-countflow — main only  
**Database:** rawaea-staging (hfzznsiprnwkpayskzhu)  
**Base main HEAD:** ca2ff595da311e5d3b317e9b8d775384760b184f  
**Supervisor source blob:** 5ac017abc13031214fe0626fbaa341c870633d9e

## 1. Result

Persistent QA records have been prepared in the existing schema. The Supervisor heatmap RPC returned expected=100, counted=80, variance=-20 for QA_P2_Shelf, with one expected position and one counted position. Status was complete.

This is database/RPC verification only. No real browser login, heatmap click, or visual modal acceptance has been performed. The Owner must perform the manual click described below. Do not clean up before the Owner replies CLICK_OK with the observed result.

Phase 2 remains OPEN. Phase 3 Owner God Mode has NOT started.

## 2. Existing active Supervisor account selected

A read-only query of count_members joined to auth.users found active Supervisor memberships. No Auth user was created.

- Login email: **countflow-supervisor1@rawaea.com**
- Original account display name: **مشرف جرد تجريبي 1**
- QA project membership display name: **QA_P2_Supervisor**
- Role/status in QA project: supervisor / active
- Auth user ID: f99e12a4-c059-47d4-9174-f523042e3799
- QA membership ID: af51c78a-eaf0-4f26-9e56-21af464707bc
- Role ID: 063c74e2-5ca0-41ff-b617-0ae031bf2083

Supervisor context checks:
| Check | Result |
|---|---:|
| is_owner_actor | false |
| account_active | true |
| app.supervisor.access | true |
| team.manage | true |
| operation.read | true |
| operation.manage | true |
| count_my_project_app_memberships rows for QA project | 1 |

Existing QA Counter account: countflow1@rawaea.com, user ID d85a1474-888d-4e4e-883b-abe245ba7d7a, QA membership ID 1dbc8359-df04-497a-a465-40cc34bed30b, role counter / active. No Auth user was created.

The project bootstrap trigger created a project-scoped Owner membership for owner@rawaea.com. It is part of the QA cleanup scope.

## 3. Schema verification before inserts

### 3.1 Catalog query used

~~~sql
SELECT table_name, ordinal_position, column_name, data_type, udt_name,
       is_nullable, column_default, is_generated,
       generation_expression, is_identity
FROM information_schema.columns
WHERE table_schema='public'
  AND table_name IN (
    'count_projects','count_sessions','count_locations','count_products',
    'count_expected_balances','count_entries','count_members'
  )
ORDER BY table_name, ordinal_position;
~~~

Actual columns returned:

| Table | Ordered columns |
|---|---|
| count_projects | id, name, code, status, created_by, created_at, updated_at, client_id |
| count_sessions | id, project_id, name, status, started_at, closed_at, created_by, created_at, updated_at, sync_barrier_version, queue_barrier_action, queue_barrier_run_id, queue_barrier_requested_at, operation_code, planned_start_at, planned_end_at, schedule_timezone, priority, counting_mode, show_expected_quantity, capture_images, require_images, allow_unknown_products, instructions, branch_location_id, operation_type, site_location_id |
| count_locations | id, project_id, parent_id, location_type, code, name, sort_order, created_at |
| count_products | id, project_id, sku, barcode, name, category, base_unit, units, expected_qty, image_url, is_active, search_text [GENERATED ALWAYS], created_at, updated_at, catalog_product_id, client_product_id |
| count_expected_balances | id, project_id, session_id, product_id, location_id, expected_quantity, unit, source_batch_id, snapshot_at, created_at, updated_at |
| count_entries | id, session_id, project_id, product_id, location_id, member_id, client_event_id, quantity, unit, scan_code, device_id, counted_at, revision, supersedes_id, note, count_round, recount_task_id, unit_factor_to_base, base_quantity [GENERATED ALWAYS], entry_kind, correction_action, correction_target_quantity, raw_barcode, raw_shelf_barcode, raw_branch_barcode, branch_location_id |
| count_members | id, project_id, user_id, display_name, username, role, status, last_seen_at, created_at, role_id |

Generated column query output:
| Column | is_generated | generation_expression |
|---|---|---|
| count_entries.base_quantity | ALWAYS | quantity * unit_factor_to_base |
| count_products.search_text | ALWAYS | lower(COALESCE(sku,'') || ' ' || COALESCE(barcode,'') || ' ' || COALESCE(name,'')) |

Required requested fields confirmed ordinary/not generated:
- count_expected_balances.expected_quantity: numeric, NEVER generated.
- count_products.name: text, NEVER generated.
- count_entries.quantity: numeric, NEVER generated.
- count_entries.base_quantity: numeric, ALWAYS generated; never inserted directly.
- count_products.search_text: ALWAYS generated; never inserted directly.

### 3.2 FK query used

~~~sql
SELECT c.conrelid::regclass::text AS source_table,
       c.conname AS constraint_name,
       c.confrelid::regclass::text AS referenced_table,
       pg_get_constraintdef(c.oid) AS definition
FROM pg_constraint c
WHERE c.contype='f'
  AND c.conrelid IN (
    'public.count_projects'::regclass,'public.count_sessions'::regclass,
    'public.count_locations'::regclass,'public.count_products'::regclass,
    'public.count_expected_balances'::regclass,'public.count_entries'::regclass,
    'public.count_members'::regclass
  )
ORDER BY source_table,constraint_name;
~~~

Observed FK definitions and delete behavior:

| Table | FK | Delete action |
|---|---|---|
| count_projects | client_id -> count_clients(id) | RESTRICT |
| count_projects | created_by -> auth.users(id) | NO ACTION |
| count_sessions | branch_location_id,project_id -> count_locations(id,project_id) | RESTRICT |
| count_sessions | created_by -> auth.users(id) | NO ACTION |
| count_sessions | project_id -> count_projects(id) | CASCADE |
| count_sessions | queue_barrier_run_id -> count_reconciliation_runs(id) | NO ACTION |
| count_sessions | site_location_id,project_id -> count_locations(id,project_id) | RESTRICT |
| count_locations | parent_id -> count_locations(id) | RESTRICT |
| count_locations | project_id -> count_projects(id) | CASCADE |
| count_products | catalog_product_id -> count_catalog_products(id) | RESTRICT |
| count_products | client_product_id -> count_client_products(id) | RESTRICT |
| count_products | project_id -> count_projects(id) | CASCADE |
| count_expected_balances | project_id -> count_projects(id) | RESTRICT |
| count_expected_balances | source_batch_id,project_id -> count_import_batches(id,project_id) | RESTRICT |
| count_expected_balances | location_id,project_id -> count_locations(id,project_id) | RESTRICT |
| count_expected_balances | product_id,project_id -> count_products(id,project_id) | RESTRICT |
| count_expected_balances | session_id,project_id -> count_sessions(id,project_id) | RESTRICT |
| count_entries | branch_location_id -> count_locations(id) | NO ACTION |
| count_entries | location_id -> count_locations(id) | NO ACTION |
| count_entries | member_id -> count_members(id) | NO ACTION |
| count_entries | product_id -> count_products(id) | NO ACTION |
| count_entries | project_id -> count_projects(id) | CASCADE |
| count_entries | recount_task_id -> count_recount_tasks(id) | RESTRICT |
| count_entries | session_id -> count_sessions(id) | CASCADE |
| count_entries | supersedes_id -> count_entries(id) | NO ACTION |
| count_members | project_id -> count_projects(id) | CASCADE |
| count_members | role_id -> count_roles(id) | RESTRICT |
| count_members | user_id -> auth.users(id) | CASCADE |

Additional required helper tables:
- count_devices columns: id, project_id, member_id, device_id, device_label, platform, app_version, status, first_seen_at, last_seen_at, revoked_by, revoked_at.
- count_assignments columns: id, session_id, member_id, location_id, status, assigned_at, project_id.
- count_devices has RESTRICT FKs to count_members(id,project_id) and count_projects(id).
- count_assignments references session and member with CASCADE; location uses SET NULL.
- count_catalog_product_identifiers.catalog_product_id -> count_catalog_products(id) ON DELETE CASCADE.
- count_products.catalog_product_id and count_client_products.catalog_product_id -> count_catalog_products(id) ON DELETE RESTRICT.

Additional checks inspected:
- Session status allowed planned/active/paused/review/completed/cancelled. Session insert trigger requires planned and server-managed timestamps; session was transitioned planned -> active.
- Location types include shelf.
- Expected quantity non-negative and expected unit must equal the product base unit.
- Count quantity non-negative for entry_kind=count; count_round 1..5; unit factor positive; unique (session_id,client_event_id).
- Assignment status allowed assigned/active/paused/done; device status active/pending/revoked.

### 3.3 Owner function signature query and output

~~~sql
SELECT n.nspname, p.proname,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       pg_get_function_result(p.oid) AS result_type,
       p.prosecdef, p.provolatile
FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
WHERE n.nspname='counting_private' AND p.proname='is_platform_owner';
~~~

~~~text
schema: counting_private
function: is_platform_owner
arguments: none
return: boolean
security_definer: true
volatility: STABLE
~~~

No new table, DDL, migration, policy, GRANT, trigger or function was created.

## 4. Created QA IDs

| Entity | Value | ID |
|---|---|---|
| Project | QA_P2_Project / QA_P2_PROJECT | bd390772-283d-4f4a-a9c2-e49c9af9db3f |
| Session | QA_P2_Session | fc332d81-f2b7-4cf8-a321-a830b8f1ce8e |
| Shelf | QA_P2_Shelf / QA_P2_SHELF | 58196dd2-48ff-49d3-abf4-0fe9f765986d |
| Project product | QA_P2_Product / QA_P2_999 / base unit قطعة | d5fbb47f-cf96-48fe-a136-bb69af1523d6 |
| Trigger-created canonical catalog product | QA_P2_999 | 6c408507-cfee-4964-8c72-a8328de4e355 |
| Trigger-created catalog barcode identifier | barcode QA_P2_999 | 52d91adc-04e6-4b40-904c-75afb2cc540b |
| Expected balance | 100 | 97dbf123-4ac1-42b1-a369-c49deb5792d5 |
| Count entry | quantity 80; base_quantity generated 80 | 9e7b6ff4-e5bc-4db3-b0bd-efa29adb0381 |
| Supervisor project membership | QA_P2_Supervisor | af51c78a-eaf0-4f26-9e56-21af464707bc |
| Counter project membership | QA_P2_Counter | 1dbc8359-df04-497a-a465-40cc34bed30b |
| Bootstrap Owner project membership | Owner | 6437970c-65a1-4c5a-a445-584cf11aabae |
| Counter device | QA_P2_DEVICE_01 | 41da4fe6-3000-4e7e-adba-e380e29c038e |
| Counter assignment | assigned to QA shelf | 9fed7678-b441-4f84-8222-74f6a473e6f9 |
| Entry client_event_id | unique | 42d6740e-18ac-4d00-9b5d-46a75e741c03 |

The catalog product and identifier are existing-trigger side effects. No client-product mapping was created.

## 5. Heatmap RPC output

The membership RPC and heatmap were checked using the selected Supervisor JWT identity. The heatmap returned:

~~~json
{
  "locations": [{
    "code": "QA_P2_SHELF",
    "name": "QA_P2_Shelf",
    "path": "QA_P2_SHELF",
    "status": "complete",
    "location_id": "58196dd2-48ff-49d3-abf4-0fe9f765986d",
    "count_events": 1,
    "counted_quantity": 80,
    "coverage_percent": 100,
    "counted_positions": 1,
    "expected_quantity": 100,
    "variance_quantity": -20,
    "expected_positions": 1
  }],
  "session_id": "fc332d81-f2b7-4cf8-a321-a830b8f1ce8e",
  "counted_quantity_total": 80,
  "coverage_percent_total": 100,
  "counted_positions_total": 1,
  "expected_quantity_total": 100,
  "expected_positions_total": 1
}
~~~

**SQL/RPC PASS: expected 100 / counted 80 / variance -20.**

Verification boundary: SQL tools execute through the database admin connection by default. The committed seed was performed in an admin SQL transaction; the Counter JWT claim was set and the exact count-entry authorization predicate counting_private.can_insert_count_entry(...) returned true, while triggers validated active session, assigned shelf, active Counter, registered device, product and unit. The INSERT itself was not a PostgREST request under the authenticated role. The prior Phase 1 report retains the independent RLS matrix (14 PASS / 0 FAIL), including Counter INSERT allowed and Counter UPDATE/DELETE denied. The supervisor membership RPC and heatmap were checked under Supervisor JWT context.

## 6. Exact Owner click instructions

1. Login as **countflow-supervisor1@rawaea.com** using the existing account password. Do not create an Auth user.
2. Open Supervisor App.
3. Select project **QA_P2_Project** explicitly.
4. Select session/operation **QA_P2_Session** in the operation selector (monitorSessionSelect).
5. Click heatmap cell **QA_P2_Shelf** once.
6. Expect the variance modal to show **QA_P2_Product**, expected **100**, counted **80**, variance **-20**. Arabic locale may display ١٠٠ / ٨٠ / -٢٠.

If the observed modal matches, reply: **CLICK_OK: expected=100; counted=80; variance=-20**.
If the modal fails or values differ, describe the exact observed result. Do not cleanup after a failed click.

**Browser click status: NOT RUN by assistant; Owner action required.**

## 7. QA search and deferred cleanup plan

A global read-only search across 113 public tables for QA_P2_ found:

| Table | Matching QA rows |
|---|---:|
| count_catalog_product_identifiers | 1 |
| count_catalog_products | 1 |
| count_devices | 1 |
| count_entries | 1 |
| count_locations | 1 |
| count_members | 2 |
| count_products | 1 |
| count_projects | 1 |
| count_sessions | 1 |

count_expected_balances and count_assignments are linked by project_id but have no QA-tagged text; the Owner bootstrap membership also lacks a QA string. They remain in cleanup scope. QA alerts, recount tasks, audit log, pending resolutions and client mappings were zero at prep.

Cleanup is forbidden until successful CLICK_OK. The verified cleanup sequence is:

1. Recheck inbound QA references: count_alerts, count_entry_images, count_pending_intake_resolutions, count_recount_tasks, count_exports and related rows. The current checks returned zero.
2. Delete only the exact QA entry 9e7b6ff4-e5bc-4db3-b0bd-efa29adb0381 using the Owner-authorized route. Do not UPDATE the ledger. If the database blocks this exact cleanup, stop; do not disable triggers or bypass protections.
3. Delete expected balance 97dbf123-4ac1-42b1-a369-c49deb5792d5 after the QA count event is removed; its trigger locks the snapshot while any session count entry remains.
4. Delete QA assignment and QA device before their referenced member/project. Device FKs are RESTRICT.
5. Delete project product before canonical catalog product because catalog FK is RESTRICT. Then delete canonical catalog product; its barcode identifier cascades.
6. Remove QA session and shelf/location after dependent rows, then delete project last. Project deletion cascades its project memberships including the bootstrap Owner membership.
7. Search all 113 public tables again and verify zero QA_P2_ references. Confirm baseline: projects=1, sessions=0, locations=1, products=0, expected_balances=0, entries=0, members=7, devices=0, assignments=0, catalog_products=0, catalog identifiers=0.

The database comment describes count_entries as an append-only event ledger and says Never UPDATE or DELETE. Counter policies deny UPDATE/DELETE; Owner RLS has a full-access policy. The user-directed QA protocol requires cleanup of this one fixture event after the click, so attempt only this exact QA row with Owner authorization. If a database guard/FK rejects deletion, stop without disabling protections or touching other entries.

## 8. CI and security caveats

Latest workflow runs on the base main HEAD were failures:

- CountFlow Counter Quality run 49152609107: unit/source-contract tests passed; Run Counter browser E2E failed.
- CountFlow quality gate run 49152609086: Deno, script/XLSX and Cloudflare build steps passed; Playwright discovery/public production shell validation failed.

No Playwright command or browser test was attempted by the assistant. These CI failures are not fixed by QA data preparation.

Separate critical Supabase security advisory: the live inventory reports **65 public tables with RLS disabled**, exposed to anon/authenticated roles. No blanket RLS enablement was applied because enabling RLS without designed policies could break existing access. This requires a separately reviewed security remediation plan and owner decision.

## 9. Execution controls

- main only; GitHub branch inventory contained only main.
- No new tables, DDL, migrations, GRANTs, RLS changes, RPC/trigger changes, or application source edits.
- No new Auth users.
- QA data intentionally persists until Owner click.
- Phase 3 has not started.

**Handoff:** Phase 2 QA data prepared. Awaiting Owner one-click verification. Do not cleanup yet.

# Admin Operations, Client Locations & Tab Data Audit

**Date:** 19 December 2026 (Africa/Cairo)  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main` only  
**Database:** `rawaea-staging` / `hfzznsiprnwkpayskzhu`  
**Verified HEAD:** `626b5204c74ff1934e653f15094e60712443a0ca`  
**Disposition:** Source fix + regression coverage + client-detail location summary implemented. Live DB reviewed read-only. Current main CI and public Pages browser E2E PASS. Real Owner credentials/manual acceptance remain unverified.

## 1. Executive findings

1. **No completed or cancelled customer operations are currently persisted in CountFlow.** The only row in `count_sessions` is one active `QA_P3` test session. It is intentionally excluded from the customer Operations ledger. The customer workspaces currently have zero sessions, so there is no completed customer operation for the UI to display.
2. **The Operations query does not filter out completed or cancelled statuses.** It reads `count_sessions` across all loaded project IDs with pagination, retains `status` and `closed_at`, and then supports status filtering in the UI. The only intentional exclusion is a project whose name and code both match the QA marker rule.
3. **The branch refresh console error was a modal-lifecycle race.** A location read could finish after the SweetAlert popup closed; the renderer then used global DOM lookup and attempted to update a detached/missing node. The current code binds to popup-local elements and rejects stale/closed refresh generations before rendering.
4. **Client details now show the registered branch hierarchy.** Editing a client loads its canonical client workspace and renders branch/store/warehouse counts and the branch's children. The manager supports branch, store and warehouse registration; store/warehouse parent choices are limited to root branches. Renaming preserves location IDs and historical references.
5. Several empty sections are explained by missing database rows rather than evidence of failed rendering: there are no formal teams, no assignments, no customer project products and no client-product mappings in the live database checked.

## 2. Live database evidence (read-only)

The following figures came from SELECT-only queries on `rawaea-staging`:

| Relation / domain | Live count | Interpretation |
|---|---:|---|
| `count_clients` | 2 | Two customer records exist. |
| `count_projects` | 3 | Two client workspaces plus `QA_P3 Owner Cockpit`. |
| `count_locations` | 5 | Three customer branches plus a QA site and its shelf. |
| Customer branches | 3 | Two under «سوبر ماركت الهدي والنور», one under «مؤسسة الشيخ للتجارة والتوزيع». |
| Customer stores | 0 | No registered store rows yet. |
| Customer warehouses | 0 | No registered warehouse rows yet. |
| `count_sessions` | 1 | The only row belongs to QA_P3 and is active. |
| Completed sessions | 0 | No persisted completed session in the database. |
| Cancelled sessions | 0 | No persisted cancelled session in the database. |
| Customer-workspace sessions | 0 | Both real client workspaces have no sessions. |
| `count_products` | 1 | The only project product belongs to QA_P3. |
| `count_catalog_products` active | 1 | One active global catalogue product exists. |
| `count_client_products` active | 0 | No customer/product mapping exists. |
| `count_members` | 9 | Project memberships across the two customer workspaces and QA_P3. |
| `count_user_accounts` active | 6 | Six active global user accounts. |
| `count_client_members` | 0 | No client-level manager memberships are currently stored. |
| `count_teams` / team members | 0 / 0 | No reusable teams or team roster records. |
| `count_session_teams` / snapshots | 0 / 0 | No team/session links or member snapshots. |
| `count_assignments` | 0 | No count assignments currently exist. |
| `count_entries` | 1 | The one entry is in QA_P3. |
| `count_roles` / permissions / grants | 4 / 33 / 56 | The role/permission reference data is present. |
| `count_audit_log` | 5 | Five project audit events. |
| `count_client_audit_log` | 1 | One client audit event. |

### Customer location records

- «سوبر ماركت الهدي والنور»: «فرع السيوف شماعة» and «السيوف شماعة - الاسكندرية».
- «مؤسسة الشيخ للتجارة والتوزيع»: «فرع العامرية - مخزن».
- No customer store or warehouse row existed at the time of this audit.

Location integrity checks returned **zero** orphan parents, cross-project parent references, branches with parents, invalid store/warehouse parents, or root shelves. The existing records are not structurally orphaned.

### What the empty views mean

- **Operations:** zero customer sessions are persisted. The single QA session is excluded by design; the customer ledger therefore correctly shows no customer operation.
- **Teams:** zero team rows and zero team membership/assignment rows exist. The empty table is consistent with the database.
- **Products:** one global active product exists, but there are no client mappings and no products in either customer workspace. In client catalogue scope the product is unlinked; this is not proof of a missing client product.
- **Client managers:** `count_client_members` contains no client manager membership. Global accounts and project memberships are separate concepts.
- **Audit:** the project-specific audit table has five events and the client audit table one. This is a small current event history, not a full history of every location/operation. No location create/rename event was found in the client audit rows returned by this query; the branch rows themselves are present in `count_locations`.

## 3. Operations history and display path

**Source path:** `loadGlobalOperations()` → paged `count_sessions` reads → `renderGlobalOperations()`.

Confirmed in the current source:
- The global loader fetches `count_sessions` across the project IDs in scope and does not add a status predicate.
- The selected row fields include `status`, `created_at`, `started_at`, and `closed_at`.
- The visible ledger includes all statuses in the loaded scope, with a 50-row display page and previous/next controls.
- The status filter offers planned, active, paused, review, completed and cancelled.
- QA exclusion is explicit and visible in the notice. A project is treated as QA only when **both** its project code and project name match the QA marker rule.
- The ledger's completed and cancelled cases are covered by the current Playwright browser test.

This separates two issues that can look similar to a user:
- If a completed operation exists in `count_sessions`, the Operations loader is designed to read it.
- If no such row exists in the database, there is nothing to display; a page refresh cannot reconstruct deleted or never-created business rows.

**Important distinction:** the selected-project session summary uses a separate project data read with a 200-row ceiling; the central global Operations ledger uses the paged global read. Do not use the selected-project summary count as the authoritative all-client operation history.

## 4. Client location manager — root cause and repair

### Root cause

The original error occurred at render time after a save had returned successfully. The refresh path awaited a new `count_locations` read, then the render closure resolved modal nodes globally. If the user closed the modal while that read was pending, the target node no longer existed and assigning `.textContent` threw:

`Cannot set properties of null (setting 'textContent')`.

This is a post-save refresh/render race; it is not evidence that the database insert or update failed.

### Current implementation

The current location manager:
- scopes the form and feedback/count/table nodes to the specific SweetAlert popup;
- tracks whether that popup remains open;
- increments a location refresh generation token for each manager instance;
- checks popup connectivity and token identity after asynchronous reads;
- does not render stale results into a later popup;
- suppresses a refresh warning from a popup that has already closed;
- preserves the saved record and its ID when renaming.

The parent selector rules are explicit:
- `branch` is a root customer location (no parent);
- `site`, `store` and `warehouse` must choose a registered root branch;
- deeper location types choose from existing parent locations.

### Client details

The client edit modal now includes a persisted location summary. It resolves the client's canonical `count_projects` workspace, reads all `count_locations` rows through the shared paged loader, and displays:
- branch count;
- store count;
- warehouse count;
- total location count;
- each branch with its child locations and their types.

The summary uses popup-scoped DOM references and is tested after saving and renaming records.

### Regression coverage

The Owner client-location Playwright scenario covers:
1. an intentionally delayed location refresh;
2. closing and immediately reopening the manager while the earlier request remains in flight;
3. no post-close refresh warning and no uncaught page error;
4. creating a branch;
5. registering a store and a warehouse under that branch;
6. renaming the branch without changing its identity;
7. reopening client details and asserting the persisted branch/store/warehouse summary.

The UI browser scenario uses a controlled Supabase mock fixture; it proves browser interaction and rendering behavior, not a live database write.

## 5. Review of the other Admin tab data paths

| Admin section | Primary data path | Display behavior / known boundary |
|---|---|---|
| Overview | `count_operation_overview`, project/team/assignment relations | Shows business scope after QA exclusion; current customer operations are zero. |
| Clients | `count_clients`, client memberships, canonical workspace and locations | Directory is paged; client detail now contains a branch hierarchy summary. No client-level membership exists in the current DB. |
| Operations | `count_sessions` plus location and assignment joins | Global session loader paginates all loaded project IDs; QA-only row is intentionally hidden from customer ledger. |
| Products | `count_catalog_products` and `count_client_products`; project tab uses `count_products` | Global product catalogue is paged; client-specific mappings are zero; both customer project product tables are empty. |
| Users | `count_user_directory` / `count_project_member_directory_v2` / `count_members` | Global accounts and project memberships are distinct. Six active accounts and nine project membership rows exist. |
| Roles & permissions | `count_roles`, `count_permissions`, `count_role_permissions` | Four roles, 33 permissions and 56 grants exist. |
| Teams | `count_team_overview`, team/roster relations | Empty because the database contains no teams or team members. |
| Locations | `count_locations` | All location pages are loaded; three customer branches and two QA location rows exist. |
| Audit | `count_audit_log` for selected project | Displays up to the latest 100 project events; current project audit history is small. |

**Assessment:** the data surfaces are not interchangeable. A customer can exist without a client manager, project membership, assigned team, client-product mapping, count session or count entries. Empty states in those views should not be interpreted as proof of a broken renderer unless the corresponding source table contains rows within that user's permission scope.

## 6. Commits and CI proof

Relevant main-branch source and regression work:
- Location refresh race guard: `eb3ca4ca11e5595d8f9c671b1971a750730c031e`.
- Location refresh generation regression test: `e8256ccd3d8ff0ea4136043b6c5cf861f57bb3f2`.
- Client detail location summary: `35c1f107ea53f140f033bba1513180cff56f3083`.
- Location manager/browser coverage: `5cdaf6d4d6f798815be2693c8186ff2f418dc074`, later extended in `8d8207f202c3f98d1ed382f8887701c653494298`.
- Operations/navigation/Overview test fixture corrections: `2bb7df8d76f6a25c39279cad4e35f4d148d5440b).
- Final E2E assertion alignment: `626b5204c74ff1934e653f15094e60712443a0ca`.

**Verified final HEAD:** `626b5204c74ff1934e653f15094e60712443a0ca`.

- [Quality Gate — 50513597734 SUCCESS](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/50513597734)
  - Deno Edge Function type check PASS.
  - app scripts / XLSX validation PASS.
  - Cloudflare Pages allowlisted build PASS.
  - Playwright discovery and Chromium install PASS.
  - Pages production commit expectation resolved to the exact HEAD above.
  - Public production browser E2E: **55 passed**.
- [Counter Quality — 50513597739 SUCCESS](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/50513597739)
  - Unit/source-contract tests: **307 passed**.
  - Counter browser E2E: **53 passed**.

The browser suites use the repository's test fixtures and mock Supabase for most authenticated scenarios. The CI result is not a claim that a human logged into the real Owner account or performed a manual visual review.

## 7. Safety / scope

- No Supabase INSERT, UPDATE, DELETE, DDL, migration, RLS policy, grant or RPC change was executed during this audit.
- No customer branch, store, warehouse, user, team, operation, product or count record was created or modified in the live database.
- QA_P3 rows were only read and were not changed or removed.
- This report distinguishes confirmed live data from browser-mocked regression proof.
- Real Owner account sign-in and visual acceptance remain a separate manual check.

## 8. Final conclusion

**The missing completed operations are currently a database-data absence, not a status filter defect in the central Operations ledger.** The main ledger reads completed/cancelled sessions when they exist, and current tests prove those statuses render and filter. The location refresh race is repaired in source and covered by browser regression. Client detail now shows its saved branch/store/warehouse structure. Several other empty views are explained by the live absence of teams, assignments, client-level memberships and customer product mappings.

If completed customer operations were present in an earlier environment or backup but are absent from the current `rawaea-staging` CountFlow tables, their recovery requires identifying that prior source or backup; they cannot be recreated safely from the current tables.

# TAB 1 — Overview Redesign: Implementation & Verification

> **Superseding audit (19 Dec 2026):** This file records the initial UI redesign and its original KPI assumptions. Its original team-line “working / available” definition and “automated CI pending” status are no longer authoritative. The live database relationship audit, revised role/assignment calculations, RLS scope handling, corrected catalogue-coverage semantics, and final CI proof are documented in [`Reports/OVERVIEW_DATA_RELATIONSHIP_AUDIT.md`](OVERVIEW_DATA_RELATIONSHIP_AUDIT.md). Use that report for current behavior.

**Status:** INITIAL REDESIGN IMPLEMENTED — SUPERSEDED FOR TEAM / ASSIGNMENT SEMANTICS BY LIVE RELATIONSHIP AUDIT.  
**Date:** 19 December 2026 (Africa/Cairo).  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow` — `main` only.  
**Supabase:** `rawaea-staging` / `hfzznsiprnwkpayskzhu`.  
**Scope:** Admin Overview redesign only, plus the minimum Operations-list filter integration required by the Overview metric clicks. Read-only database inspection; no DDL/DML, migrations, QA fixtures, or deployment.

## 1. Live source verification (Step 1)

### 1.1 `public.count_operation_overview`

**Live view definition inspected with `pg_get_viewdef`:** one row per project/session. The relevant verified projection is:

| Column | Type | Meaning |
|---|---|---|
| `client_id` | uuid | Owning client from `count_projects.client_id` |
| `project_id` | uuid | Project/customer workspace |
| `project_name` | text | Project name |
| `project_code` | text | Project code |
| `session_id` | uuid | Operation/session identifier |
| `operation_name` | text | Operation name |
| `operation_status` | text | Session status |
| `planned_start_at` / `planned_end_at` | timestamptz | Planned schedule |
| `active_products` | bigint | Active product count for the **project** |
| `counted_products` | bigint | Distinct non-null product IDs in count entries for this session/project |
| `operation_created_at` | timestamptz | `count_sessions.created_at` |
| `last_counted_at` | timestamptz | Latest count-entry timestamp |

Other view columns observed: `project_status`, `operation_code`, `schedule_timezone`, `priority`, `counting_mode`, `show_expected_quantity`, `capture_images`, `require_images`, `branch_location_id`, `entry_events`, `counted_locations`, `active_counters`, `assigned_members`, `active_assignments`, `location_count`, `operation_type`, `active_teams`, and `active_team_members`.

**Important semantic qualification:** the live view calculates `active_products` by counting active `count_products` for the project, not by counting session-specific expected-balance rows. Therefore the requested `SUM(counted_products) / SUM(active_products)` is implemented as the **weighted operation-row/project-catalog coverage** exactly as specified. It is not a unique-SKU-across-the-month metric. If a future operation is intentionally scoped to only a subset of its project catalog, this existing view does not prove that narrower denominator.

### 1.2 Members, sessions, and assignments

Live `information_schema.columns` output verified:

| Relation | Columns used | Verified status constraints |
|---|---|---|
| `count_members` | `id uuid`, `project_id uuid`, `user_id uuid`, `role text`, `status text`, `last_seen_at timestamptz` | Roles: `supervisor`, `counter`, `auditor`, `custom`. Status: `active`, `paused`, `removed`. |
| `count_sessions` | `id uuid`, `project_id uuid`, `status text`, `supervisor_member_id uuid` | `planned`, `active`, `paused`, `review`, `completed`, `cancelled`. |
| `count_assignments` | `id uuid`, `session_id uuid`, `member_id uuid`, `location_id uuid`, `status text`, `project_id uuid` | `assigned`, `active`, `paused`, `done`. |

Foreign keys and project-composite constraints confirm assignments belong to a session and member in the same project. The Admin source now selects `session_id, member_id, status, project_id` from `count_assignments`, retaining the same paged assignment read already used by the app.

### 1.3 Member directory RPC

Live SQL output:

- **Signature:** `public.count_project_member_directory_v2(uuid[])`
- **Return contract:** `TABLE(id uuid, project_id uuid, user_id uuid, email text, display_name text, username text, role text, role_id uuid, role_name text, status text, last_seen_at timestamptz, created_at timestamptz, application_permissions text[])`.
- **Security:** `STABLE SECURITY DEFINER`, empty `search_path`; rejects missing `auth.uid()`; limits project scope to supplied project IDs and enforces Owner/team/client permission checks.
- **Eligibility detail:** returned status is forced to `paused` when `counting_private.is_countflow_account_active(user_id)` is false. Thus `role='counter' AND status='active'` excludes inactive CountFlow accounts without using a heartbeat.

### 1.4 How the existing Admin loader obtains the sources

Source inspection of `countflow-admin.html` confirms:

1. `loadGlobalOperations()` calls `count_project_member_directory_v2({p_project_ids: permittedIds})` and stores the rows in `state.allMembers`.
2. It loads `count_sessions` through the existing paged `loadGlobalRows` helper and stores them in `state.allSessions`.
3. It loads `count_assignments` in session-ID chunks and 1,000-row pages. The redesign retains those same reads and additionally preserves the assignment rows in `state.allAssignments`.
4. `loadAdminOverview()` reads only the existing `count_operation_overview` view for the authorized project IDs. It no longer calls `count_admin_platform_kpis` or performs the former duplicate count query.

The old code selected `last_seen_at` in the directory projection but did not prove a five-minute heartbeat. **The redesigned team calculation never reads or uses `last_seen_at`.**

## 2. Row 2 — team line without heartbeat

The line is rendered only after the member-directory, session, and assignment loads complete successfully (`state.teamOverviewReady === true`). If any required load fails, Row 2 is hidden rather than displaying guessed zeroes.

- **يعملون:** distinct active counter membership IDs having an assignment with status `assigned` or `active` in a session whose status is `active`.
- **متاحون:** active counter memberships with no such active-session assignment.
- **متوقف:** distinct active counter membership IDs with an assignment status `assigned`, `active`, or `paused` in a session whose status is `paused`. The text is appended only when this count is greater than zero.
- Member IDs are stored in Sets, preventing multiple assignments or multiple active sessions from counting the same member more than once in the working count.
- The paused count is a separate paused-session indicator; the prompt does not define it as a mutually exclusive partition from available members.

The assignment status semantics are supported by the live constraints and function definitions: `can_insert_count_entry` accepts `assigned/active`; `count_rotate_session_member` pauses an `assigned/active` assignment and resumes a paused assignment as `assigned`.

## 3. Final Overview data rules

### Row 1 — four clickable monthly numbers

- Month membership is determined from `operation_created_at`, formatted in the `Africa/Cairo` timezone. The selector switches between the current Cairo month and the previous Cairo month.
- **منتهية:** count of selected-month rows with `operation_status='completed'`.
- **جارية:** count of selected-month rows with `operation_status='active'`.
- **تحتاج انتباه:** selected-month rows with status `paused` or `planned`, plus active rows whose measurable coverage is below 70%.
- **تغطية:** `SUM(counted_products) / SUM(active_products) * 100`, using only rows with `active_products > 0`. The numerator is summed over the same measurable rows. No denominator means the UI displays an em dash, not 0%.
- Active rows with a zero denominator are not assigned a fabricated coverage and therefore are not added to the low-coverage attention category. Planned and paused rows remain attention rows regardless of denominator.
- Attention list shows at most five rows, latest operation-created rows first, with operation name, resolved client name, coverage, status, and open action.

### Navigation

- Each Row-1 metric builds an exact `Set` of the matching `session_id` values and opens the existing Operations tab with that ID filter.
- **عرض الكل** opens Operations filtered to all attention rows in the selected month.
- **افتح** narrows Operations to the selected session and opens its existing operation detail.
- **تفاصيل** opens the Members tab.
- Manual Operations search/filter/reset clears the Overview ID filter so it cannot trap later manual browsing.
- `+ مهمة جديدة` retains the existing `data-operation-manage` permission gate and the existing create-operation workflow.

## 4. Removed Overview content

Removed from the Overview tab:

- Seven primary KPI cards, five hidden KPI cards, and four active-workspace KPI cards.
- Doughnut chart, chart legend, and chart-only containers/styles/JS.
- Advanced filter panel and its project/status/date controls.
- “عرض تفاصيل إضافية” and all hidden performance table, workspace summary, recent-task and app-link content.
- Duplicate scope selector `overviewProjectFilter`; the authorized `state.projects` scope is now the only project source.
- Old Overview KPI/chart/activity IDs and event handlers.

CSS used only by the removed elements was replaced with the new responsive Overview styles. The legacy project renderer still supports other workspace flows; its writes to the removed `projectSummary` / `recentSessions` nodes are now null-guarded, rather than leaving dangling DOM assumptions.

## 5. Static verification and safety

**PASS — source assertions performed before commit:**

- Required new Overview IDs exist; retired Overview IDs and selectors are absent from `countflow-admin.html`.
- Exact Arabic labels are present in the Overview markup.
- Team logic uses `role='counter'`, `status='active'`, session status, and assignment status; it contains no `last_seen_at` reference in the renderer.
- The month calculation uses `Africa/Cairo` and `operation_created_at`.
- Operations filter integration is keyed by exact session IDs.
- Existing `data-operation-manage` button guard and operation-create workflow are retained.
- The existing Operations and Members DOM roots were not redesigned; only the filter handoff needed by Overview clicks was integrated.

**Unit contract updates:** obsolete Overview assertions were replaced with tests for the four metrics, weighted coverage, zero denominators, assignment-based team line, exact labels, removed blocks, Cairo month selection, and exact-session Operations filtering.

**Automated CI / JavaScript parser:** PENDING at this report revision; do not treat the redesign as fully verified until the main-branch quality workflows complete successfully.

**Database:** read-only catalog inspection only. No tables, views, RPCs, migrations, policies, triggers, or business rows changed. No `QA_` rows were created. QA_P3 was not queried for modification or changed. No other app, project, bucket, or repository was touched. No branch was created.


## 6. Post-implementation surgical review — 19 December 2026

A second source-to-state trace found one implementation defect before acceptance: the paged `count_assignments` read was used for the legacy per-session assignment count but the returned rows were not retained in `state.allAssignments`, while the new team renderer consumed that array. This would have produced incorrect team counts despite a successful query. Corrected in commit `e522c1358c8608537207f368c2ed909afc06e4fd` by appending each fetched page to `state.allAssignments` before deriving existing assignment counts. Added a source-contract assertion in commit `c1cac48ef015c98844aab55e00260b3e57919ac7`.

### Verification after correction
- **PASS:** main-branch source/unit contract suite on `c1cac48ef015c98844aab55e00260b3e57919ac7` completed successfully. The earlier failed run was traced to stale assertions for the old Overview navigation and the old dual-scope prohibition; those assertions were corrected to the new action reset behavior and a precise `state.project` identifier check.
- **PASS:** Counter Playwright test discovery in the latest Counter Quality workflow.
- **PASS:** Edge Function type-check, application-script/XLSX validation, Cloudflare Pages allowlist build, and Playwright discovery in the latest quality-gate workflow.
- **PENDING:** Counter browser E2E and public production browser E2E are still running. Do not mark the LVE fully closed until both workflows reach terminal success or their exact failure is diagnosed.
- **PASS:** Owner-only create-task visibility remains guarded by `data-operation-manage` and the existing project permission visibility logic.
- **PASS:** branch inventory contains only `main`; no DB writes, migrations, QA fixtures, or QA_P3 changes were made.

**Last verified source point:** assignment pages are now retained and the unit/source-contract suite passes. **Next step:** record terminal results of both workflows, then update `CURRENT_STATE.md` to COMPLETED only if both pass; otherwise fix the precise failing gate. Owner visual verification remains separate from CI and deployment.

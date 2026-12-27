# G16-A-FIX-2 — Phase 0 diagnosis (read-only)

Date: 2026-12-28
Branch: main
Start head: 9dee3aaf25f391b0f60e1c58c19e71d2e2b749c0
Staging: rawaea-staging / hfzznsiprnwkpayskzhu

## 0A — Today

### Code evidence
- Countflow-supervisor.html:526-534: operationBucket() uses the local schedule day. A planned session with a prior planned_start_at becomes future.
- Countflow-supervisor.html:583: Today cards were limited to buckets today, ongoing, and unscheduled, plus a special NULL-supervisor exception. Thus a planned, date-past session with a non-NULL supervisor was excluded.
- Countflow-supervisor.html:607-624: loadSessions() fetches count_sessions for the selected project and then only keeps rows whose supervisor is NULL or the current member. It does not include other project operations supervised by another Supervisor and has no status filter.
- Countflow-supervisor.html:599-606: selectSession() preserves the active tab, sets the selected session, loads project KPI and subscribes, then calls loadSupervisorTab(sourceTab). Selecting on Today invokes loadLive(); selecting on Operations only invokes the monitor summary.
- Countflow-supervisor.html:788 onward: loadLive() reads count_entries for the selected project/session, calls count_session_kpis, builds progress and refreshes Heatmap when Today is active.
- Countflow-supervisor.html:804-817: KPI coverage falls back to 0.0% when expected_positions and total_products are both zero. Progress renders 0 / 0. This is misleading when no baseline exists.

### Actual Staging row (corrected identifier)
Owner's CF-CLIENT-000002 was not a count_projects.code. Staging has:
- Client code: CLIENT-000002, client: «سوبر ماركت الهدي والنور».
- Project code: CF-CLIENT-CLIENT-000002, project id 5086b36c-ee5d-44ae-83e0-50b76c26029a.
- Session id: 53f08400-4f28-4b46-b767-ebf04eeeb58d.
- Name: «جرد يناير 2027 فرع السيوف شماعة».
- Status: planned; planned_start_at 2026-12-20 17:10:00+00; timezone Africa/Cairo; created_at 2026-12-19 17:11:13.18792+00.
- supervisor_member_id 57168ee9-2af8-4e93-9862-be71aff5923c (NOT NULL).
- Assignment rows: 1; assigned Counter: 4b13d8a1-2f12-4d62-ac8a-d94ff524561a, status assigned, location_id NULL.
- Expected balance rows: 0; entry rows: 0; active project products: 0; project locations: 2.

### Identity discrepancy
The stored supervisor FK resolves to an active Supervisor membership 57168ee9-2af8-4e93-9862-be71aff5923c, user f99e12a4-c059-47d4-9174-f523042e3799, username countflow-supervisor1@rawaea.com, role_key supervisor. It is not NULL and is not a Counter. The sole assignment is a separate active Counter membership 4b13d8a1-2f12-4d62-ac8a-d94ff524561a, username countflow1@rawaea.com. Database evidence therefore contradicts the screenshot description «بدون مشرف مسند»; no supervisor FK will be nulled or reassigned as part of a UI fix.

### 0A RLS/ACL
- counting_private.can_read_supervisor_session(uuid) only granted Supervisor project read for NULL-supervisor sessions (plus owner/exact assigned supervisor).
- counting_private.can_read_count_session(uuid) already delegates the Supervisor project-read branch to can_read_supervisor_session; changing the latter is sufficient for session list and other helper-wrapped RLS policies.
- counting_private.is_assigned_session_supervisor(uuid) remains the strict action gate and must not be broadened.
- Project Supervisor role has active app.supervisor.access, team.manage, and operation.read grants.

### SQL auth probe
Under JWT sub f99e12a4-c059-47d4-9174-f523042e3799, role authenticated, transaction rolled back:
- session_visible = 1
- can_read_supervisor_session = true (for its currently assigned session)
- count_session_kpis: active_members=1, expected_positions=0, total_products=0, count_events=0
- count_session_heatmap: expected_positions_total=0, counted_positions_total=0, locations=[]
- count_operation_live_variance: []
- entry_rows=0; expected_rows=0.
No Staging writes were committed.

## 0B — Live variance ledger

- Supervisor Operations card click is wired to selectSession() (Countflow-supervisor.html around line 1390). On Operations tab the loader calls only loadOperationMonitorSummary(); it does not display a ledger.
- Admin already has the required RPC and read-only source projection:
  - countflow-admin.html:4299 calls count_operation_live_variance.
  - countflow-admin.html:4320 onward renders barcode, product, image, unit, expected, counted, variance, locations and notes; cost columns are Owner-only.
  - countflow-admin.html:4364 onward opens the view and runs its three-second polling.
- Staging function: public.count_operation_live_variance(uuid,uuid,uuid,text,text,integer,integer); SECURITY INVOKER (not SECURITY DEFINER), EXECUTE authenticated=true, anon=false.
- It validates the session/project and reads expected/effective counts under normal RLS. counted_by_location supplies location_id, location_name, location_code and quantity. No new RPC or ACL expansion is needed if project-scoped session read RLS is corrected.
- JWT probe invoked the existing ledger successfully as the assigned Supervisor and returned an empty result because the session has no products, expected balances, or entries. This is the correct empty state.

## 0C — Team actions

- Countflow-supervisor.html:438-471: loadAssignments() renders per-assignment rotate and resume controls in «الفريق في العملية المحددة».
- Countflow-supervisor.html:472-481: renderAssignedRoster() renders «أعضاء التكليف» as static names/roles/scopes only; no remove, pause, resume or switch buttons. This is the direct reason the Owner's members panel has no actions.
- Countflow-supervisor.html:1411: existing data-rotate/data-resume delegation is only attached to #assignmentList, not #membersList.
- Existing public RPCs:
  - count_mission_team_remove(uuid,uuid), authenticated EXECUTE, private implementation checks exact is_assigned_session_supervisor, pauses all active assignments for that member in this session, marks team snapshots removed, preserves membership and count entries, writes audit.
  - count_rotate_session_member supports pause/resume and scoped replacement transitions (existing UI already calls it).
  - account-based replacement uses the pre-existing count_ensure_membership_and_replace_counter RPC used in the G16-A-CI-FIX.
- No new assignment RPC is necessary. UI actions must keep exact assigned-Supervisor checks. NULL-supervisor sessions remain read-only.

## 0D — UI consistency

- loadOperationMonitorSummary() around lines 297-372 independently derives online/active counts from assignment and presence sets. The online/denominator must use the same KPI server projection and avoid an invalid/missing denominator.
- count_session_kpis is the server source for active_members, online_members, counted_products, expected_positions, counted_positions and other KPIs. Its active_members query matches active/assigned/paused/done Counter assignment rows with active membership and Counter permission, excluding Supervisor role.
- Team list count should use that same active-member truth; retained/removed assignment history must be labeled separately rather than counted as currently assigned.
- roleLabel() correctly maps supervisor to «مشرف جرد» and counter to «مندوب جرد». SQL for this operation proves the actual assigned row is a Counter and the supervisor FK is a different Supervisor. The Counter label is correct for the member, not the supervisor.

## Phase 0 verdict / scope

Root causes confirmed: date-bucket filtering hides valid planned sessions; project read helper only admits NULL or exactly assigned Supervisor sessions; Operations selection has no ledger surface; Members roster is static; monitor denominator/coverage falls back to invalid zero-denominators. The target session's 0/0 source data is real: it has no products, expected balances or count entries. Fixes must preserve C2, D1-D5, strict write checks, and all Admin workflows. G16-B is out of scope.

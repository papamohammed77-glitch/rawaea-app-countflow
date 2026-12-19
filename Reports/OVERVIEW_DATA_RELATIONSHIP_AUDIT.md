# Overview — Live Data, Relationship and Assignment Audit

**Status:** LIVE DATABASE VERIFIED READ-ONLY / RELATIONSHIP MODEL CORRECTED / UNIT + BROWSER E2E + PRODUCTION QUALITY GATE PASS  
**Date:** 19 December 2026 (Africa/Cairo)  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow` — `main` only  
**Supabase:** `rawaea-staging` / `hfzznsiprnwkpayskzhu`  
**Verified application HEAD:** `5ff0fd157a77a9e578414d939d2adfb0632cd9c7`

## 1. Executive finding

The apparent contradiction was caused by treating three separate facts as though they were interchangeable: project membership, permanent team membership, and assignment to a session/task.

The live customer project has **two active Counter memberships that pass the database's `count.entry.create` eligibility rule**. It has **zero formal teams, zero team memberships, zero sessions/tasks, zero team-to-session links, zero canonical assignments, and zero count entries**. Therefore the old phrase “0 working / 2 available” was misleading: an absent active assignment does not prove that a person is available, online, present at the site, or not doing other work. The KPI has been replaced with database-backed eligibility and persisted assignment states.

### Live values — customer project at audit time

| Measure | Value | Authoritative source |
|---|---:|---|
| Active eligible Counter memberships | 2 | `count_members` + active project role + `count_role_permissions` |
| Unique eligible Counter people | 2 | Distinct `count_members.user_id` |
| Active formal teams | 0 | `count_teams` |
| Active Counter memberships in formal teams | 0 | `count_team_members` joined to eligible Counter memberships |
| Unique eligible Counters in formal teams | 0 | Distinct eligible Counter people in those teams |
| Sessions/tasks | 0 | `count_sessions` |
| Team-to-session links | 0 | `count_session_teams` |
| Session-team snapshots | 0 | `count_session_team_members` |
| Canonical assignments | 0 | `count_assignments` |
| Count entries | 0 | `count_entries` |

The correct business interpretation is: **2 eligible counters; no registered team; neither counter belongs to a registered team; no task/session exists; no one is assigned to an open task; both Counters have no open assignment in this project.** The UI must not rename this last state “available” or imply physical presence.

There are also active Auditor and Supervisor memberships in the project. They are not Counter people. The database's assignment logic excludes Supervisor role members from Counter-team assignment, and Auditor roles lack the Counter `count.entry.create` eligibility grant. The two Counter memberships are the only eligible Counter people.

The QA project `QA_P3 Owner Cockpit` is separate. It contains one QA session and one count entry; those records are excluded from business Overview metrics. Its data was not modified or deleted.

## 2. Relationship model verified

These are different records and must not be conflated:

1. **Project membership — `count_members`:** connects a user to a project and role. Active membership does not imply team membership or task assignment.
2. **Counter eligibility — `count_roles` + `count_role_permissions`:** an eligible Counter must have an active project-scoped role, be active, not be a Supervisor, and have `count.entry.create`. The member-directory RPC also maps accounts that are not active in CountFlow to a paused membership state.
3. **Permanent team roster — `count_teams` + `count_team_members`:** defines registered teams and their standing members.
4. **Team assigned to a task — `count_session_teams`:** links a registered team to a particular `count_sessions` row.
5. **Task-specific team snapshot — `count_session_team_members`:** records members captured for the team/session link. Its `assignment_id` must resolve to the canonical assignment.
6. **Canonical member-to-task assignment — `count_assignments`:** the authoritative assignment of a particular member to a session. Team assignment still creates/uses canonical assignment rows; a snapshot is not a substitute for an assignment.
7. **Actual count activity — `count_entries`:** evidence that count activity was recorded. Membership, team membership, assignment, and count entry are separate facts.

Task creation uses the existing workflow RPC chain (including `count_create_task_for_client_v3` and the underlying task/session creation path). The UI accepts individual member selection and team selection separately. Merely selecting a person or a team in an unsubmitted form does not create a database relation. A successfully persisted task must appear in `count_sessions`; individual assignments must appear in `count_assignments`; team assignment must also be represented by `count_session_teams` and `count_session_team_members`.

## 3. Eligibility and assignment calculation

Overview deduplicates by `user_id`, not by membership ID. If one person has memberships in multiple projects, the project memberships may be read separately but the person is counted once within the visible scope.

If role/permission metadata has not yet loaded, the member rows are not treated as definitely eligible or definitely ineligible. The Overview is recalculated after `loadRoleCatalog()` hydrates roles and `count_role_permissions`; it no longer leaves an initial undercount in the UI. Eligibility that remains unverifiable is disclosed as an unknown membership count.

The persisted assignment and its parent session are evaluated together:

| Assignment + session | Display bucket |
|---|---|
| assignment `assigned/active` + session `active` | Running task |
| open assignment + session `planned` | Planned task |
| assignment `paused` or session `paused` | Paused task |
| open assignment + session `review` | Under review |
| no open assignment | No open assignment |
| member/project/session mismatch, or open assignment on a terminal session | Relationship integrity warning |
| assignment `done` | Closed/history; not an open assignment |

These represent saved workflow states. They are not online presence, GPS, attendance, or heartbeat indicators. The UI labels this limitation explicitly.

## 4. Team snapshot integrity

The detail modal does not attribute a task to a team merely because a snapshot row contains an `assignment_id`. It validates that:

- the session-team link exists and is active;
- the team exists, is active, and belongs to the same project;
- the linked session exists in the same project and is in an assignable lifecycle state;
- the canonical `count_assignments.id` exists;
- assignment `member_id`, `project_id`, and `session_id` match the snapshot and session-team link.

A snapshot that fails any of these checks is counted as a relationship-integrity issue and visibly labelled; it is not presented as a valid team-created assignment. Link anomalies are also counted in the modal summary.

The live read-only integrity scan found zero orphaned snapshots, zero snapshot-to-assignment identity mismatches, zero assignments without a valid same-project member/session, zero open assignments attached to inactive members, and zero open assignments attached to terminal sessions.

The Playwright fixture intentionally inserts one **in-memory only** mismatched team snapshot and verifies that the detail modal flags it. This fixture does not write to Supabase.

## 5. RLS and authorized read scope

The live policies were inspected before modifying the read path:

- `count_teams`, `count_team_members`, `count_session_teams`, and `count_session_team_members` SELECT requires `team.read`, `team.manage`, or `control.read`.
- `count_project_member_directory_v2` has a separate security-definer authorization contract: platform Owner, project `team.read/team.manage`, or eligible client-level `client.members.read/role.manage`.
- `count_assignments` and `count_sessions` use their own read predicates, including assigned Supervisor access and team/operation workflow scopes.

Therefore an RLS-filtered empty result is not proof that no team exists. The loader now separates the member-directory scope from the team/assignment read scope. It reads team relations and canonical assignments only for projects where the available project workflow permissions include `team.read` or `team.manage`. If that scope does not cover all projects represented in the Overview, it shows “تعذر التحقق” rather than fabricated zeroes, and disables the detail action. No RLS policy or grant was changed.

## 6. Other Overview metric semantics corrected

- **Completed this month:** uses the server-managed `count_sessions.closed_at` timestamp, not creation date. If any completed session has no close timestamp, the metric is unavailable (`—`) and the number of such sessions is disclosed.
- **Running / attention:** uses the session creation month in `Africa/Cairo`.
- **Catalog coverage:** the KPI is named **تغطية الكتالوج**. Its denominator is the active product catalogue for the whole project; its numerator is the number of distinct products with actual count entries in that session. It is not a session-specific expected-balance completion percentage or a location-completion percentage.
- **QA isolation:** projects whose names and codes are marked QA are excluded from business metrics, and the excluded row count is disclosed.
- **Navigation:** metric cards and attention rows use exact `session_id` values to filter/open their actual Operations records.

## 7. Pagination completeness

Paged relationship reads now use a stable ID tie-breaker: `orderColumn DESC, id ASC` for project-scoped reads and `id ASC` for canonical assignments. This avoids non-deterministic paging when timestamps tie. No new table or database object was created.

## 8. Verification

**Verified application commit:** `5ff0fd157a77a9e578414d939d2adfb0632cd9c7`

- Counter Quality [50450638365 — SUCCESS](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/50450638365)
  - 294 unit/source-contract tests passed; 0 failed.
  - Counter browser E2E passed.
  - `Admin Overview separates team roster, task assignments and counter eligibility` passed.
- Quality Gate [50450638295 — SUCCESS](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/50450638295)
  - Deno Edge Function type check passed.
  - application JavaScript and streamed XLSX validation passed.
  - allowlisted Cloudflare Pages build passed.
  - Playwright discovery and Chromium install passed.
  - exact Pages production commit expectation/parity passed.
  - public production browser E2E passed, including the Overview relationship scenario.

Only branch `main` exists. No temporary diagnostics remain in app/E2E source. No legacy Overview KPI DOM references remain.

## 9. Safety and remaining boundary

Live database checks were read-only and run in an authenticated Owner-claim SQL transaction followed by rollback. **No data was inserted, updated, or deleted.** No DDL, migration, trigger, RLS policy, RPC, grant, or table was changed. The invalid snapshot exists only in the Playwright in-memory fixture.

The browser workflows validate the deployed artifact with their configured browser fixture; they are not a manual Owner-account sign-in or real-world attendance validation. The live relationships were separately verified with read-only Owner-context SQL. No manual Owner browser login/visual acceptance is claimed.

# TAB 1 — Overview Redesign: Data Readiness Gate

**Status:** BLOCKED BEFORE IMPLEMENTATION — required live-team metric not yet proven.
**Date:** 19 December 2026 (Africa/Cairo).
**Branch:** `main` only.
**Baseline documentation:** `Reports/CONSTITUTION.md` v4.1 (current; v4.0 is superseded), `Reports/HANDOVER_SNAPSHOT.md`, `CURRENT_STATE.md`, and `Reports/TAB_OVERVIEW_STUDY.md`.
**Scope of this report:** read-only source inspection. No application, database, QA_P3, deployment, or user-data changes.

## 1. Confirmed existing sources

| Required output | Existing source found | Readiness |
|---|---|---|
| Completed tasks for selected month | `count_operation_overview.operation_status` + `operation_created_at` | **LIKELY DERIVABLE**; month-boundary calculation must use Cairo timezone. |
| Ongoing tasks for selected month | Same view fields; status `active` | **LIKELY DERIVABLE**. |
| Attention tasks and coverage | View fields `operation_status`, `active_products`, `counted_products`, `operation_created_at` | **PARTIALLY DERIVABLE**; per-operation coverage can be calculated where `active_products > 0`. The behavior for active tasks with zero/missing denominator must be explicitly handled, not guessed. |
| Monthly aggregate coverage | Sum of `counted_products` / sum of `active_products` across selected-month rows | **LIKELY DERIVABLE** as weighted operation-position coverage; must document that it is aggregated across operations, not unique products across the month. |
| Customer name in attention row | Existing `state.projects` includes `client_id`; `state.clients` is used elsewhere to resolve client names | **LIKELY DERIVABLE**, subject to confirming the exact loaded client projection at implementation. |
| Team: working / available | Existing global loader calls `count_project_member_directory_v2`, loads `count_sessions`, and reads `count_assignments` for accessible sessions | **NOT YET PROVEN END-TO-END**; see section 2. |

## 2. Exact blocker — live team counts

The Admin source proves the following:

- `loadGlobalOperations()` calls `count_project_member_directory_v2({p_project_ids: permittedIds})` and assigns its result to `state.allMembers` (source: `Reports/admin_sections/section_011.md`, original lines 2601–2618).
- It loads session status and identifiers from `count_sessions` (same source, original line 2615).
- It reads `count_assignments(session_id, member_id, status)`, excludes rows whose assignment status is `done`, and builds per-session member sets (same source, original lines 2633–2643).
- The project-local member loader explicitly selects `count_members.status` and `last_seen_at` (source: `Reports/admin_sections/section_005.md`, original lines 1216–1226).

What is not proven by the inspected source:

1. The exact output contract of `count_project_member_directory_v2` (including whether it returns the member primary key, role, and active status for every project in the global scope).
2. Whether `count_members.last_seen_at` is actually updated by a counter heartbeat/scan within five minutes. Selecting the column is not evidence that it is a live heartbeat.
3. Whether an active assignment attached to an active session is sufficient evidence that a member is currently working, and whether the assignment rows cover every relevant member type without omissions.
4. Whether the global member directory includes all active members needed to calculate `available = active members without an active task`.

The fallback permitted in the request — counting active members with an active session — may avoid a heartbeat requirement, but it still requires the exact RPC result contract and a verified join from assignment `member_id` to active directory members. That contract was not established from the available source excerpts. Therefore the dashboard must not show guessed zeroes or approximate counts.

## 3. Existing Overview code map

- HTML shell: `Reports/admin_sections/section_002.md`, original lines 440–498; continued in `section_003.md`, original lines 499–537.
- Existing Overview data loader and view projection: `section_011.md`, original lines 2656–2692. It selects `count_operation_overview` fields including `operation_status`, `active_products`, `counted_products`, `active_counters`, `assigned_members`, `active_assignments`, and `operation_created_at` (original line 2677).
- Existing Overview rendering: `section_011.md`, original lines 2694–2739; `section_012.md`, original lines 2741–2783.
- Overview event handlers: `section_022.md`, original lines 5296–5300.
- Overview-only styling is grouped under LVE-772/LVE-775 in `section_001.md`, original lines 72–159; this has not been deleted.
- Previous complete UX inventory: `Reports/TAB_OVERVIEW_STUDY.md`.

## 4. Scope and safety disposition

- **No application edits:** `countflow-admin.html` and split source sections remain unchanged.
- **No database changes:** no table, view, RPC, migration, DDL, or DML created or modified.
- **No QA_P3 access or changes:** fixture remains protected; Phase 3 Part 2 remains untouched.
- **No other tabs changed.**
- **No branch created.**
- No redesigned KPI, team line, or attention list is claimed complete.

## 5. Exact evidence required to resume

Before implementation, inspect and prove:

1. The SQL definition/signature and returned columns of `count_project_member_directory_v2`, including project scope and member identifiers/status/role.
2. The source that updates `count_members.last_seen_at`; if no heartbeat exists, explicitly adopt the permitted active-session fallback and prove the assignment/member join.
3. The status semantics for assignments and the eligible member roles, so `working` and `available` are disjoint and counted once across all accessible projects.
4. The view's monthly row semantics and the handling of operations with `active_products = 0` before displaying coverage and the attention list.

**Gate:** Do not modify the Overview HTML/CSS/JS until these proofs are available. No new database objects are requested at this stage.

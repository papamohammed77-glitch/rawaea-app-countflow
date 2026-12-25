# FINAL EXECUTION REPORT — LVE — User Availability and Functional Role Contract

**Date:** 2026-12-25  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main` only  
**Supabase:** `rawaea-staging` / `hfzznsiprnwkpayskzhu`  
**Status:** Database migration APPLIED and verified; application source/tests prepared for main commit; CI pending.

## 1. Owner-approved operational contract

The implementation separates two independent dimensions:

- **User state:** `نشط` or `موقوف`. This is the account's activation state.
- **Operation availability:** `متاح` or `مشغول`. A user is busy while assigned to an open operation as a Counter or linked as its Supervisor. Availability is account-wide across projects.

A membership with status `removed` is not the same as a stopped user. If the account is active and has no open operation assignment, the membership is available for a new role-appropriate assignment. The membership is restored to `active` only when the assignment succeeds, which restores the selected project's app access.

A `paused` membership or stopped account is not eligible. The migration does not reactivate any existing user or membership on its own.

Functional roles are exact:
- Counter / مسؤول الجرد: `role_key='counter'`, project role active, and both `count.entry.create` and `app.counter.access`.
- Supervisor / مشرف الجرد: `role_key='supervisor'`, project role active, and `app.supervisor.access`, `team.manage`, and `operation.read`.
- Auditor, custom, client, and other functional roles never appear as Counter or Supervisor merely because they have overlapping permissions.

## 2. Root causes found

1. The member directory RPC added `count.operation.assignable` only when `count_members.status='active'`, so active accounts with `removed` project memberships were omitted.
2. Direct Counter assignment and Supervisor assignment RPCs rejected a `removed` project membership instead of treating an active, available account as assignable.
3. Several Counter server guards accepted any non-Supervisor role with `count.entry.create`; they did not require the exact `counter` role key and, in some paths, `app.counter.access`.
4. The Users tab synthetic account projection skipped removed memberships when there was no `count_user_accounts` row. Its labels also conflated membership removal with account state.
5. Counter removal from Users Manage and Operation Edit paused only the first active location slice. A multi-location assignment could therefore leave the user busy after a removal.

## 3. Database migration

**Applied migration:** `20261225110205_countflow_operation_availability_role_contract_v1`

The migration replaces 10 existing function definitions from the exact live Staging definitions:
- `count_project_member_directory_v2`
- `count_assign_member_to_session`
- `count_set_session_supervisor`
- `count_rotate_session_member`
- `count_team_add_members`
- `count_project_count_capable_members`
- `counting_private.can_write_counter_assignment`
- `counting_private.count_team_assign_to_session_impl`
- `counting_private.count_mission_team_candidates_impl`
- `counting_private.count_mission_team_add_impl`

Key enforcement:
- Directory marks active and removed memberships as available candidates only when the account is active and no open-operation Counter assignment or Supervisor link exists.
- Counter assignment/rotation/team routes require the exact Counter role and both Counter permissions.
- Supervisor assignment accepts active/removed membership only for the exact Supervisor role and required Supervisor permissions.
- Successful assignment restores the specific selected membership to `active`.
- `count_rotate_session_member(... p_action='pause')` remains independent of Counter role checks so legacy or invalid assignments can be safely paused while preserving history.
- Supervisor-app candidate/add routes use the same account-wide busy test, exact Counter role and permissions. Paused same-operation assignment history can be resumed rather than treated as a still-busy assignment.

No tables, columns, RLS policies, grants, auth users, or persistent QA rows were added or changed by the migration.

## 4. Application and test changes prepared for main

- Role helpers accept membership states `active` and `removed`, require exact functional role keys and verify the dynamic availability marker.
- Counter and Supervisor empty states no longer describe removed memberships as stopped or inherently unavailable.
- Users Manage includes synthetic display rows for removed memberships with no account-profile row.
- Users list presents account state separately from operation availability: `نشط / موقوف` and `متاح / مشغول`.
- Assignment from Users Manage accepts an active, available removed membership; successful RPC reactivates it.
- Removal pauses every active location slice for the same member/operation; it does not delete assignment or count history.
- The F2 browser fixture includes a removed Supervisor, removed Counter candidates beyond the 500-row boundary, an Auditor with Counter-like permissions, and a paused Counter. The test verifies only the correct role and account state are displayed and successful assignment restores the membership.

## 5. Staging verification

**Before and after migration counts are equal:**

| Measure | After migration |
|---|---:|
| Active account profiles | 6 |
| Stopped account profiles | 0 |
| Active project memberships | 3 |
| Removed project memberships | 6 |
| Paused project memberships | 0 |
| Active/assigned Counter assignments | 0 |
| Open operations | 2 |

Readback confirms the migration version is present and the deployed function definitions now accept `active/removed` where intended and enforce exact Counter/Supervisor role contracts. The existing removed memberships remain removed; the migration performed no membership/user data updates.

## 6. Validation and explicit limits

- Supabase migration application: **PASS**.
- Migration ledger version readback: **PASS**.
- Post-migration function-definition checks: **PASS**.
- Before/after data-count invariance: **PASS**.
- Unit test suite: **PENDING main CI**.
- Browser E2E suite: **PENDING main CI**. The assignment UI/browser fixture uses mocked data/RPCs; it is not proof of an authenticated Owner live session.
- Real authenticated Owner/Supervisor visual acceptance: **NOT RUN**.
- Golden QA creation/cleanup: **NOT RUN**. No persistent QA fixture was written.
- Production environment: not modified.

## 7. Acceptance criteria for closure

Close this LVE only after both `CountFlow quality gate` and `CountFlow Counter Quality` finish successfully on the implementation commit, inspect Browser E2E outcomes (including skips), and confirm the final commit/documentation SHA. Any failed E2E must be fixed and rerun; a mock-based browser result must not be described as a real authenticated Staging RPC test.

## 8. Security follow-up and CI diagnosis

**Applied migration:** `20261225111022_countflow_counter_write_active_account_guard_v1`.

It updates `counting_private.can_write_counter_assignment` so Counter entry writes require both an active project membership and `counting_private.is_countflow_account_active(target_member.user_id)`, in addition to the exact Counter role and its two permissions. A stopped account cannot write while a membership row remains active.

The first CI attempt on `d09f29ba357c40f789d58ef1720e1276789f18f8` completed with 344/345 source/unit tests passing. The one failure was a source-contract assertion whose expected Arabic membership label omitted the word «العضوية». Both Browser E2E suites were skipped because the source gate failed first. The follow-up corrects that assertion and adds explicit multi-location removal coverage to both Operation Edit and Users Manage.

The no-profile synthetic account projection is corrected: the authoritative account-state helper treats a missing `count_user_accounts` row as active, so its display-only synthetic account now shows `نشط` regardless of project-membership state. Membership state continues to control assignment eligibility.

**Follow-up CI is required for final closure.** Real authenticated Owner/Supervisor RPC acceptance and production visual validation remain not run; the browser suite uses mocked QA fixtures.

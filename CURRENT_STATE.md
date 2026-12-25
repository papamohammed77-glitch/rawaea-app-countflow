# CountFlow — CURRENT STATE

**Updated:** 2026-12-25  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main` only  
**Supabase Staging:** `rawaea-staging` · `hfzznsiprnwkpayskzhu`

## 1. Single status model — authoritative

- **حالة الحساب:** `نشط` أو `موقوف`. This answers whether the person is enabled to work. Database values: `active` / `paused`.
- **الإتاحة التشغيلية:** `متاح` أو `مشغول`. This answers whether an active account can receive another assignment. Active Counter, Supervisor, or Recount work in an open operation means **مشغول**; no open assignment means **متاح**.
- **نشط لا تعني متاحًا.** An active account can be busy.
- **موقوف لا تعني removed.** `count_user_accounts.status='paused'` means the account is stopped, for any reason. Do not infer or invent the reason in the grid.
- **Project membership is separate:** `count_members.status='active'` = linked/active in that project; `removed` = no longer linked to that project; `paused` = project membership stopped. None of these values overrides account status.
- An active account with a `removed` membership may be considered for a role-appropriate project assignment when it has no conflicting open assignment. Restore that project membership only after successful assignment.
- Do not use `statusName('active')` for account status; that mapper is for operational records where active means قيد التنفيذ. Use account- and membership-specific labels.

## 2. Role eligibility

- **مسؤول الجرد / Counter:** exact active project role `role_key='counter'` plus `count.entry.create` and `app.counter.access`.
- **مشرف الجرد / Supervisor:** exact active project role `role_key='supervisor'` plus `app.supervisor.access`, `team.manage`, and `operation.read`.
- Other role keys must not appear as Counter or Supervisor because of overlapping permissions.
- Open Recount tasks count toward account-wide busy state. A Counter working in the same operation may receive a Recount task in that operation; another open operation blocks the user.

## 3. Current implementation

- Admin Users account grid: six essential columns — name, email, role, account status, availability, manage. App links and project memberships remain in the on-demand Manage dialog, not repeated in every row.
- Project membership grid uses membership terminology, never account terminology.
- Users Manage distinguishes account stop/reactivation from project unlink/pause.
- Operation Edit and Users Manage pause every active location slice when removing a Counter and preserve count history.
- Recount assignments are displayed separately and must not be removed through the main Counter pause RPC.
- Do not add reason, narrative, or audit-description fields to the main account table for absence/investigation/emergency examples unless a separately justified workflow requires them.

## 4. Staging database — read-only verification

Applied function-definition migrations:
- `20261225110205_countflow_operation_availability_role_contract_v1`
- `20261225111022_countflow_counter_write_active_account_guard_v1`
- `20261225112600_countflow_recount_assignment_role_availability_guard_v1`

Latest verified counts after these migrations:
- 6 active account profiles; 0 stopped account profiles.
- 3 active project memberships; 6 removed; 0 paused.
- 0 active main assignments; 0 active Recount tasks; 2 open operations.

No account, membership, assignment, or count-entry rows were changed by these migrations. No incorrect persistent account rows were identified in the read-only check; the main correction is semantic display and stale documentation.

## 5. Verification state

- Latest inspected CI on baseline `196380aaa1c093806e13cfeb0e57bc72eaecb11e`: both `CountFlow quality gate` and `CountFlow Counter Quality` failed in source/unit validation.
- Source result: 342/345 passed; three assertions were stale after Recount data was added to the global snapshot (#310, #311, #325). Browser E2E did not reach a verified pass.
- The assertions are corrected in the current source cleanup patch; rerun both workflows on the resulting `main` commit and inspect every E2E result before closure.
- Real authenticated Owner/Supervisor acceptance: NOT RUN. Golden QA creation/cleanup: NOT RUN.

## 6. Handover rules

1. Read this file and §0 of `Reports/00_TAKEOVER_CARD.md` first. They are the current-state references.
2. `main` actual HEAD is code truth. Do not promote historical status notes to current facts.
3. Historical details remain in Git history and phase reports. This file intentionally contains only current verified facts and next gates.
4. Do not delete count entries or correct assignment history as a documentation-cleanup action.

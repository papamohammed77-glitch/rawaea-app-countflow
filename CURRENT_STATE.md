## 2026-12-25 — Account-state clarity + compact Users grids — SOURCE CLEANUP / CI TEST FIX PENDING
- Semantics: account state = **نشط / موقوف**; operation availability = **متاح / مشغول**; project membership = **مرتبطة / موقوفة بالمشروع / غير مرتبطة بالمشروع**. An active account can be busy. `removed` is project unlink, not an account stop.
- Code has dedicated account/membership labels. Do not use operation `statusName('active')` (قيد التنفيذ) for account state.
- Owner account grid is six columns: name, email, role, account state, availability, manage. Project membership grid is five columns: name, email, role, membership status, manage. App links and project-level details remain inside the Manage dialog.
- Removed account directory custom-role count tile and removed app-links cells from project membership rows. No reason field or narrative clutter added.
- Removed membership labels now say `غير مرتبطة بهذا المشروع`, never `موقوف` or `متاح`. Account stop/reactivation and project membership lifecycle are separate controls.
- Documentation: `CURRENT_STATE.md` reduced from 790,243 characters / 8,892 lines / 933 headings to 4,709 characters / 61 lines / 7 headings. Previous text remains in Git history. `Reports/00_TAKEOVER_CARD.md` §0 updated to the current single status model.
- CI on `c7672aa3958feb5b2df6a06c82b8c978190bf6e2`: 343/345 passed; #110/#241 were stale expectations of app-links cells in the table. The next run (`b6cc5c5`) stopped at test-module parsing due an invalid slash escape in a new header regex; unit tests and Browser E2E did not execute. The regex is now replaced with a direct string assertion; rerun both workflows.
- Staging read-only facts unchanged: 6 active accounts, 0 stopped; 3 active memberships, 6 removed, 0 paused; 0 active main assignments, 0 active recount tasks, 2 open operations. No database rows were modified by the cleanup.
- Existing Staging function-definition migrations remain applied: `20261225110205_countflow_operation_availability_role_contract_v1`, `20261225111022_countflow_counter_write_active_account_guard_v1`, `20261225112600_countflow_recount_assignment_role_availability_guard_v1`.
- Real authenticated Owner/Supervisor acceptance: NOT RUN. Golden QA: NOT RUN.
- The only source/test follow-up pending is commit + verify CI on `main`.
- Report: `Reports/FINAL_EXECUTION_REPORT_LVE-2026-12-25-AVAILABILITY-ROLE-SEMANTICS.md`.

---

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

- CI on `c7672aa`: 343/345 passed; #110/#241 expected app-link cells in the dense table. Follow-up on `b6cc5c5` fixed those expectations but stopped at parsing because the closing HTML slash in one regex was over-escaped. Follow-up on `5aabeb8` stopped at parsing because another regex for `accountAppLinks` used an unmatched group. No Browser E2E ran; direct string assertions replace both fragile regexes now, then rerun both workflows.
- Test-source syntax cleanup is pending the next commit; rerun both workflows and inspect every E2E result before closure.
- Real authenticated Owner/Supervisor acceptance: NOT RUN. Golden QA creation/cleanup: NOT RUN.

## 6. Handover rules

1. Read this file and §0 of `Reports/00_TAKEOVER_CARD.md` first. They are the current-state references.
2. `main` actual HEAD is code truth. Do not promote historical status notes to current facts.
3. Historical details remain in Git history and phase reports. This file intentionally contains only current verified facts and next gates.
4. Do not delete count entries or correct assignment history as a documentation-cleanup action.

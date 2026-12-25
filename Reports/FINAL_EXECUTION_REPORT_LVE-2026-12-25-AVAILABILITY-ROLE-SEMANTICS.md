# CountFlow — Status model and documentation cleanup

**Date:** 2026-12-25  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main` only  
**Supabase:** `rawaea-staging` · `hfzznsiprnwkpayskzhu`

## Owner's authoritative definition

| Dimension | Values | Meaning |
|---|---|---|
| Account state | **نشط / موقوف** | Whether the account is enabled to work |
| Operation availability | **متاح / مشغول** | Whether the active account can accept another assignment |
| Project membership | **مرتبطة / موقوفة بالمشروع / غير مرتبطة بالمشروع** | Whether the person is linked to a specific project |

An active person can be busy or available. A stopped account is not the same thing as a removed project membership. An active account with no conflicting open assignment can be considered for a new role-appropriate assignment even when a prior project membership is `removed`.

Database representation:
- `count_user_accounts.status`: `active` or `paused`.
- `count_members.status`: project membership lifecycle, including `active`, `paused`, and `removed`.
- Do not translate the generic operation `active` status as an account state; it means قيد التنفيذ in operational records.

## Changes to reduce clutter and remove misleading labels

- Account list reduced from eight columns to six: name, email, role, account state, availability, manage.
- App links and project-membership details remain available inside the Manage dialog rather than repeating in every account row.
- Project-scoped member list removes the app-links column and labels project membership independently from account state.
- Account filters offer only `نشط` / `موقوف`; project-membership filters use their own membership wording.
- Dedicated status renderers ensure account `active` appears as **نشط**, account `paused` appears as **موقوف**, and membership `removed` appears as **غير مرتبطة بالمشروع**.
- Unlinking a project membership no longer tells the operator that the account is active; it explicitly says account state is independent.
- No new database field was added for absence/investigation/emergency reasons. Such information is not necessary in the main directory grid and should not be copied into unrelated cells.
- `CURRENT_STATE.md` reduced from 790,243 characters / 8,892 lines / 933 headings to a concise live-state handover. Prior snapshots remain recoverable from Git history; current state no longer repeats superseded task logs.

## Database state and safety

The three existing function-definition migrations remain applied:
1. `20261225110205_countflow_operation_availability_role_contract_v1`
2. `20261225111022_countflow_counter_write_active_account_guard_v1`
3. `20261225112600_countflow_recount_assignment_role_availability_guard_v1`

Latest read-only counts:
- 6 active account profiles; 0 stopped.
- 3 active project memberships; 6 removed; 0 paused.
- 0 active main assignments; 0 active Recount tasks; 2 open operations.

No persistent account, membership, assignment, or count-entry rows were deleted or modified as part of this cleanup. Read-only inspection did not identify incorrect persistent account records to erase. The confusion was caused by mixed labels, overfilled list cells, and stale duplicated current-state notes.

## CI and remaining acceptance

Latest inspected runs on baseline `196380aaa1c093806e13cfeb0e57bc72eaecb11e`:
- `CountFlow quality gate` — failed during source/unit validation.
- `CountFlow Counter Quality` — failed during source/unit validation.
- 342/345 source/unit tests passed. Three assertions (#310, #311, #325) referenced the old global snapshot shape / stale escaped source match after Recount tasks were added.
- Browser E2E has not been verified green. Re-run both workflows on the cleanup commit and inspect logs and skips.
- Real authenticated Owner/Supervisor acceptance and Golden QA remain NOT RUN.

No closure claim is made until both workflows pass and the actual browser test outcomes are inspected.


## 5. Follow-up CI diagnosis for compact Users directory

The compact directory change was pushed in `c7672aa3958feb5b2df6a06c82b8c978190bf6e2`. Both CI workflows stopped during unit/source validation, before Browser E2E. The source suite reported 343/345 passing; failures were two stale expectations:
- #110 expected generic operation status rendering in project membership rows. The new intended contract uses `membershipStatusPill` and keeps account state / client lifecycle labels independent.
- #241 expected effective application links in the account-directory grid. The new intended UX moves those links to the on-demand Manage dialog, while the grid is six essential columns.

The follow-up changes only test assertions to protect the simplified grid and its Manage-dialog detail behavior. The latest UI source also removes application-link cells from the project membership grid and changes the final remaining `removed` message from «مفكوكة» to «غير مرتبطة بهذا المشروع». No database schema or data rows are changed by this follow-up.

**CI after this test follow-up remains pending.** Both workflows must rerun successfully, and Browser E2E must be executed/reviewed before claiming closure.


## 6. Latest CI follow-up — test module parse correction

After the two stale assertions were updated to match the compact directory, the next workflow run on `b6cc5c5ef33735a07b6cf91873428c1d828430e9` failed before executing tests: one new regex intended to match the literal `</th>` contained an incorrectly escaped slash and Node reported `SyntaxError: Invalid regular expression flags`. No application or database code failed in this run, but no unit tests or Browser E2E ran. The assertion is now a direct string inclusion check. The follow-up commit must rerun both workflows; no E2E pass is claimed.


## 7. CI parser correction follow-up

The run after the compact directory test updates (`5aabeb8166723ef7c4ed0cf1e9963cb371c07555`) failed before executing tests: one new negative assertion represented `accountAppLinks(` with an incorrectly over-escaped regex, producing an unterminated group. The preceding follow-up (`b6cc5c5`) had the same class of issue on an HTML closing-tag slash. These were test-source syntax problems; application validation and unit assertions did not execute, and Browser E2E was not reached. The source test now replaces both fragile regexes with direct string checks. Both workflows must be rerun before closure.


## 8. Latest CI diagnosis and test-boundary correction

The two latest CI runs on `7f239b66cdc19948ed295d018fe2c4b881f19029`:
- `CountFlow quality gate`: run `51812234982`
- `CountFlow Counter Quality`: run `51812234969`

Both completed source/unit validation with 343/345 passing. The same two tests failed:
- #110 sliced from `renderMembers()` to `function roleName()`, which included later Manage functions; the negative app-link assertion therefore checked beyond the actual table rendering.
- #241 looked for `restoreUserManageFocus` after `openUserManageDialog`, but the focus restoration helper is defined before the dialog function.

The corrected tests now slice the project-member view to the next function `saveAccountRole()`, and slice the Manage dialog to `openAccountEditDialog()`. Application UI is unchanged by this correction. Browser E2E did not run in either failed workflow; rerun both workflows on the next commit and inspect all E2E results before closure.


## 10. Latest CI result — one exact-label assertion remains

On HEAD `a4dbbdad3c00450d393b3f829e3a9ac9f944d741`, both CountFlow source/unit workflows ran 345 tests: 344 passed and only #241 failed. The last mismatch is a wording expectation: the UI correctly labels an unlinked membership «غير مرتبطة بهذا المشروع», while the test expected «غير مرتبطة بالمشروع». The test-only correction now expects the actual UI string. Browser E2E did not run because the source gate stopped on this assertion. Rerun both workflows on the next commit before closure.


## 11. Current verified state on code/test HEAD `58fb3015be351415cd621604cbde5cc1581fae30`

The updated source-contract suite now reaches completion: the earlier stale table assertions and exact wording mismatch have been corrected. The public production quality workflow has passed application script/XLSX validation, Pages build validation, Playwright discovery and Chromium setup, and is executing public production Browser E2E. The Counter quality workflow has passed unit/source-contract tests, Playwright discovery and Chromium setup, and is executing Counter Browser E2E. Both browser steps remain IN PROGRESS at the latest check; no final E2E outcome is claimed until both have completed and the results/skips are inspected.


## 12. Owner-confirmed semantic correction and final DB contract

The Owner's definitive definition supersedes earlier interpretations:
- **نشط / موقوف** is account-level state. Active means not suspended for any reason; paused means stopped by the institution/temporarily unable to work.
- **متاح / مشغول** is derived operational availability for an active account. Busy means there is an open Counter assignment, Supervisor link, or active Recount task in any project. Available means none remains.
- Project membership is a separate scope state: `count_members.status` is only `active` or `paused`.
- `removed` is an operation-level removal event only: `count_session_team_members.status='removed'` and `removed_at`. Main assignment history is retained with `count_assignments.status='paused'`. It is not an account status, project membership status, or completed task state.

The database constraint `count_members_status_check` was replaced with an explicit `active/paused` check. Server-side candidate and assignment functions now require active project membership and active CountFlow account. No assignment function restores a `removed` project membership, and no operation-release function changes `count_user_accounts.status` or `count_members.status`.

## 13. Atomic release and global availability

The RPC `public.count_release_member_from_project_operations(uuid,uuid)` is the single atomic release path used from Owner Users Manage through Edge Function `counting-provision-member`:
- pauses all Counter assignments in open operations in the selected project, keeping the assignment rows;
- records operation membership removal in the operation snapshot;
- clears Supervisor links without altering account/member status;
- returns active Recount tasks to pending/unassigned while preserving their task rows and first-count history;
- writes an audit event;
- computes remaining availability across all projects. If the account is active and no other open work remains, returns `available`; if another assignment remains, returns `busy`; if the account is paused, returns `not_applicable`.

Applied follow-up migration `20261225165538_countflow_release_returns_global_operational_availability_v1` corrects the release payload so releasing one project does not incorrectly report the user globally available when another project still has open work.

Edge Function `counting-provision-member` was deployed to Staging as version **18**, status ACTIVE, `verify_jwt=true`. It accepts `release_from_operations` (and keeps `unlink_membership` as a compatibility alias) and delegates to the guarded database RPC. The obsolete `count_members.status='removed'` check was removed.

## 14. Staging cleanup

### QA_P3 Owner Cockpit
Removed test sessions, count entries, expected balances, test product, two locations, and the test project membership. The parent project remains as an archived shell named `أرشيف QA_P3 Owner Cockpit`, with six audit rows preserved. Physical deletion of the project is blocked by the audit-history foreign-key/trigger; the audit safeguard was not disabled.

### Six test application identities
Six test accounts matching the explicit CountFlow seed identity pattern were checked for dependent operational rows. All had zero assignments, devices, entries, pending intakes, presence, recount tasks, operation snapshots, shelf images, team memberships, or Supervisor links. Their six `count_user_accounts` rows and six `count_members` rows were deleted from the application database, removing them from the CountFlow directory. Their six Auth identities, 19 Auth sessions, and eight pre-existing user-audit rows were preserved. They were not hard-deleted from Supabase Auth.

### Verified post-cleanup counts
- `count_user_accounts`: 0 rows (no active or paused account profiles).
- `count_members`: 2 active memberships, both belonging to the platform owner; 0 paused; 0 legacy removed.
- `count_assignments`: 0 active, 0 paused.
- `count_session_team_members.status='removed'`: 0.
- Active Recount tasks: 0.
- Open operations: 1.
- Count entries: 0.
- QA_P3 archived project: 0 sessions, locations, products, memberships, entries, or expected balances; six audit rows retained.

The platform owner's two active memberships intentionally exist without a `count_user_accounts` profile; this is the owner-binding model and must not be "fixed" by creating a synthetic account.

## 15. Validation and remaining release gate

- Applied Staging migration ledger readback: PASS through `20261225165538`.
- `count_members` active/paused-only check constraint readback: PASS.
- Release RPC simulated under an Owner JWT claim inside `BEGIN ... ROLLBACK`: PASS; zero existing assignment rows were altered in that simulation.
- Six test account dependency audit before cleanup: PASS (all referenced operational dependent counts were zero).
- Post-cleanup row-count readback: PASS.
- Edge Function deployment: PASS, version 18 with JWT verification enabled.
- Final Git source bundle, unit/browser E2E, and Cloudflare Pages verification: pending next `main` commit and workflow completion. No CI or Browser E2E pass is claimed yet.
- Real authenticated Owner/Supervisor visual acceptance: NOT RUN. Golden QA: NOT RUN.

# TASK D3-FIX — Team Now Role Breakdown

**Date:** 2026-12-21
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`
**Branch:** `main` only
**Disposition:** IMPLEMENTED. SQL fixture verification, Unit/Source tests, and the task-specific Admin Overview browser E2E pass. Both full GitHub Actions workflows remain failed by unrelated tests; Owner visual acceptance is still pending.

## 1. Objective and scope

Separate the Admin Overview “فريقك الآن” modal into Counters, Supervisors and Auditors, each with running/unassigned counts. Keep the global totals and the existing `#overviewTeamText` renderer unchanged. Do not touch the Roles tab, Operations, Clients, P1, Task B, database schema or tables.

## 2. Verified data source and classification

- `loadGlobalOperations()` obtains project memberships from `count_project_member_directory_v2(p_project_ids)`. The inspected function definition excludes the platform Owner via `NOT counting_private.is_platform_owner_actor(m.user_id)`; this matches the QA treatment of the trigger-created Owner membership.
- Membership role resolution is `count_roles.role_key` via `role_id`, falling back to `count_members.role` when needed.
- Each active membership is grouped by its own role. An active assignment in status `assigned` or `active` marks the same `member_id` as running. A role bucket's unassigned count is its unique active people minus its unique running people.
- `count_user_directory()` provides the verified default `role_key` for a standalone/removed-only active account visible to the Owner. Such accounts are included in the appropriate role bucket when their role is one of the three requested roles.
- Each role bucket deduplicates people by `user_id`. The global summary continues to deduplicate a person across the whole population. A person who genuinely has memberships in more than one requested role can appear once in each applicable role bucket, while counting once globally.
- Custom/unmapped roles remain part of the original global total but are not forced into Counters, Supervisors or Auditors.

## 3. Code changes

| File | Verified lines | Change |
|---|---:|---|
| `countflow-admin.html` | 2935–2974 | Added role buckets while retaining the original global active/running/unassigned/paused calculations. |
| `countflow-admin.html` | 3035 | Confirmed existing global `teamLine` construction was not changed. Its existing optional paused suffix is also preserved. |
| `countflow-admin.html` | 107–113 | Compact single-table styling. |
| `countflow-admin.html` | 3078–3094 | Modal renders exactly one role table; paused row is conditional; no aggregate or “other” rows. |
| `tests/unit/countflow-quality.test.mjs` | 1686–1723 | Model-level classification test: counters 1/1, supervisors 0/1, auditors 0/1; global active 4, running 1, unassigned 3. |
| `tests/unit/countflow-quality.test.mjs` | 1748–1765, 5437–5460, 5532–5558 | Source contracts preserve global summary and directory isolation, and assert one role table. |
| `tests/e2e/smoke.spec.ts` | 3371–3608 | Browser E2E asserts table headers, all three role rows, optional paused row, and unchanged global summary. |

Modal structure:

| الفئة | يعملون | متاحون |
|---|---:|---:|
| عدادات | X | Y |
| مشرفون | X | Y |
| مراقبون | X | Y |
| متوقفون (only when Z > 0) | — | Z |

Close button, backdrop dismissal and Escape handling were not altered. There is exactly one table in the modal.

## 4. Golden QA — SQL fixture

**Fixture project:** `QA_D3FIX_20261221_01` (`f079f0cc-a8e0-4de2-b35e-9747a6bda89a`).

**Fixture members:** one available Counter, one assigned Counter, one Supervisor and one Auditor. The project bootstrap trigger also created an Owner membership; the inspected `count_project_member_directory_v2` definition excludes the platform Owner, so the verified four-person result excludes that automatic Owner membership.

**Assignment prerequisite:** the first assignment attempt without a session operation root was rejected by the existing trigger with `COUNT_ASSIGNMENT_ALL_LOCATIONS_REQUIRES_OPERATION_ROOT`. After inspecting the trigger and schema, a root `site` location was created and assigned to the session. The one intended assignment was then accepted. No guessed field or schema change was used.

**SQL result before cleanup:**

| Population | Running | Unassigned |
|---|---:|---:|
| Global active people | 1 | 3 |
| Counters | 1 | 1 |
| Supervisors | 0 | 1 |
| Auditors | 0 | 1 |

**Cleanup:** deleted the assignment, session, all five memberships (four QA users plus the trigger-created Owner membership), site location, QA audit rows and fixture project. The final SQL proof returned `0` for QA projects, members, sessions, assignments, locations, audit rows, teams and team members. No Auth identity or account was created. No schema or table was changed.

**Verification boundary:** the SQL fixture verified the persisted membership/assignment classification. The browser E2E verified the rendered role table using its deterministic Playwright mock fixture. The SQL fixture was not displayed in an authenticated Owner browser session; that final manual visual acceptance remains `CLICK_OK`.

## 5. Automated tests

**Unit/Source:** `315/315 PASS` in both workflows.

**Task-specific browser test:** `Admin Overview separates team roster, task assignments and counter eligibility` at `tests/e2e/smoke.spec.ts:3371` passed in both workflows. This test asserts the role breakdown table and the unchanged global summary.

**Quality Gate** — run [50694610781](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/50694610781):
- Overall result: **FAIL** — 59 passed, 1 failed, 5 skipped.
- The only failure is the out-of-scope Roles/Users E2E at `smoke.spec.ts:3719`; it waits for a SweetAlert popup that does not appear.

**Counter Quality** — run [50694610788](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/50694610788):
- Overall result: **FAIL** — 57 passed, 2 failed, 6 skipped.
- `smoke.spec.ts:3719`: same out-of-scope Roles/Users SweetAlert failure.
- `smoke.spec.ts:2463`: unrelated mock-only Counter barcode test expects `#location` to equal `qa-counter-location`, but receives an empty value.

Deno Edge Function type-check, Pages allowlist build, Playwright test discovery and Chromium installation passed. The two full workflows must not be reported as green. No Roles/Users implementation or Counter barcode path was modified.

## 6. Commits

- Functional commit: `d2c7264c8ad39b5af9bdc8d8fa02de6bdc4dbd82` — `feat(overview): modal shows role breakdown (counters/supervisors/auditors)`.
- Test-contract correction: `14dedee4388a3b7755daf37bdcdd0e0bca6a3f01` — corrected two stale paused-row assertions and the obsolete no-table privacy assertion. All 315 Unit/Source tests now pass.
- Source head before this documentation closeout: `14dedee4388a3b7755daf37bdcdd0e0bca6a3f01`.

## 7. Final status and next action

- Role aggregation/model: **PASS**.
- Modal markup/source contract: **PASS**.
- SQL QA values: **PASS**.
- QA cleanup: **PASS — zero rows** across all checked QA tables.
- Unit/Source: **PASS — 315/315**.
- Admin Overview target E2E: **PASS** in both workflows.
- Full CI workflows: **FAIL** due to the explicitly listed out-of-scope tests.
- Owner manual visual acceptance: **PENDING — `CLICK_OK` required**.

Next action: Owner opens Admin Overview → “فريقك الآن” → “تفصيل الفريق والمهام”, verifies the three role categories and available/running values, then supplies `CLICK_OK`. No additional code or database action is authorized by this report.
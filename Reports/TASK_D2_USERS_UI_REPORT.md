# TASK D2 — Users UI + Membership Unlink

**Status:** IMPLEMENTED IN SOURCE — Commit 1 and Commit 2 prepared for publication; CI and live Owner QA evidence remain pending.  
**Date:** 2026-12-20  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow` — `main` only  
**Base HEAD:** `f510c6418d9f7427b5b8981a7cd962846ff388a3`  
**Database:** `rawaea-staging` / `hfzznsiprnwkpayskzhu`

## Scope and pre-read

- Re-read the Takeover Card, last 200 lines of `CURRENT_STATE.md`, D1 study, and USERS_CODE index from raw GitHub URLs with `?nocache=1`.
- Current branch was `main`; no branch was created.
- Source confirmed the owner directory, membership directory, existing Edge actions, and the separate role catalogue.
- Existing source behavior before this change: owner row actions were rendered at `countflow-admin.html:1453-1454`; manager actions and role picker at `1472-1473`; there was no `data-user-row` row-click contract or `unlink_membership` Edge action.
- Database inspection confirmed `count_members.status` has CHECK values `active`, `paused`, `removed`; `count_audit_log.actor_id` is nullable.
- The existing `count_members` audit trigger and the `count_audit_skip_platform_owner_actor` trigger remain enabled and unchanged. Owner-approved policy is implemented in the Edge action: audit `actor_id=NULL` for platform Owner; manager uses the authenticated actor UUID.

## Commit 1 — Edge action

**Commit message:** `feat(edge): add unlink_membership action (removed status + audit)`

Files:
- `functions/counting-provision-member/index.ts` — added one `unlink_membership` action before the existing `set_status` action. Existing action branches were not edited.
- `tests/unit/countflow-quality.test.mjs` — added static source contract for authorization, Owner/self protections, last-active-supervisor guard, status tombstone, audit actor policy and audit payload.
- `Reports/TASK_D2_USERS_UI_REPORT.md` — this progress report.
- `CURRENT_STATE.md` and `Reports/00_TAKEOVER_CARD.md` — governance updates.

### Edge behavior

1. Requires `member_id` and `project_id`.
2. Requires platform Owner or `count_can_manage_project_members(project_id)`.
3. Rejects the platform Owner membership and the caller's own membership.
4. Returns idempotent success for an already removed membership.
5. For an active project supervisor/admin membership, duplicates the existing `set_status` last-active-supervisor protection.
6. Updates the membership via caller JWT to `status='removed'`.
7. Inserts `member.unlinked` into `count_audit_log`; platform Owner uses NULL actor_id to respect the existing audit suppression policy, project manager retains the real actor.
8. If the status update succeeds but the explicit audit insert fails, returns `UNLINK_AUDIT_FAILED` with `status_updated=true`; it does not report a false success.

### Verification status

- **DATABASE VERIFIED:** status CHECK permits `removed`; `actor_id` nullable; existing triggers inspected and not modified.
- **CODE VERIFIED:** only one new action was inserted; existing `set_status`, account status, password and creation paths are byte-preserved around the insertion.
- **UNIT TEST ADDED:** source contract added; not yet run at this atomic step.
- **LIVE EDGE DEPLOYMENT:** pending final verification/deployment; repository commit is not by itself proof of deployment.
- **GOLDEN QA:** pending; no `QA_D2_` fixture created in this commit.
- **UI / Browser / Owner CLICK_OK:** pending.

## Boundaries

No new tables, SQL migrations, schema changes, RLS changes, trigger changes, or production data writes were made. No changes to Roles tab, Operations, Clients, P1, D-PRE, or Task B.

## Next atomic step

Implement the unified Manage modal and row click in `countflow-admin.html`, update relevant source and browser contracts, run tests/CI, perform QA only through the authenticated Owner path, clean all QA fixtures, then finalize this report and state.


## Commit 2 — Users Manage UI

**Commit message:** `feat(users): single Manage button + unified modal (row click + unlink action)`  
**Base HEAD:** `4b8656e109543009b862eabb74201a5f9e9cb5f1` — `main` only.  
**Application source:** `countflow-admin.html` — account renderer at 1432+, member renderer at 1471+, shared modal from 1527+, member role saver at 1628+.

### Changes
- Owner rows now render exactly one eye-icon `إدارة` button using `data-user-manage`; each owner row has `data-user-row` and opens the same modal by click or Enter/Space.
- Owner default-role selection and save moved from the table cell into the unified modal. Removed old account row controls `data-account-edit`, `data-account-attach`, `data-account-password`, `data-account-status`, `data-account-role`, and `data-save-account-role`.
- Non-owner project manager rows now render one `إدارة` button only when the existing `memberManageProjects` permission allows action. Role editing, member details, password and status actions are in the same modal. No owner row-click or global account data is exposed to managers.
- Owner modal reads account information from the latest `state.allAccounts`, and joins actual membership IDs from the loaded `state.allMembers` snapshot by `user_id + project_id`. It does not infer membership IDs from project-assignment JSON.
- Modal sections include name, email, default role, effective application access, account status, project memberships, project role/status and operation count.
- Existing API paths are reused for account-name update, project attach, account password reset, account status, membership status, default role save, member role save and membership password reset. The new unlink button invokes the Commit 1 `unlink_membership` action.
- Unlink confirmation is Arabic; success refreshes member/account directories, closes the modal and shows a toast. Modal close via close button, Escape or backdrop restores focus to the originating or refreshed Manage entry.
- The `العمليات المرتبط بها` cell contents, filters, project/status filters, search, Roles tab, Operations and Clients were not changed.

### Tests updated
- `tests/unit/countflow-quality.test.mjs`: old row-control expectations replaced; added source contracts for owner row click, Manage button, modal action inventory, Arabic labels, manager permission gating and focus restoration.
- `tests/e2e/smoke.spec.ts`: owner attach flow now verifies row click, the Manage button, and the attach action from the modal. Added a mocked unlink E2E contract verifying request body, `status='removed'`, explicit audit intent and NULL actor for Owner.
- Commit 1 CI had passed: Quality Gate run `50562552259` SUCCESS; Counter Quality run `50562552401` SUCCESS.
- **Commit 2 CI:** pending immediately after publication; test totals and browser runs must be read from the resulting Actions runs before claiming PASS.
- **Live Golden QA:** NOT RUN. No authenticated Owner browser session/fixture provisioning path was used; no live Auth account, `count_user_accounts`, `count_members`, or audit data was written.
- **QA_D2 rows remaining:** 0 — no live QA fixtures were created.
- **Owner visual acceptance:** pending `CLICK_OK: manage=[...], modal=[...], unlink=[...]`.

### Rollback
- Revert Commit 2 to restore the previous Users renderers and row-level controls while retaining the independently committed Commit 1 Edge action.
- Revert Commit 1 separately only if the Owner explicitly asks to remove `unlink_membership`.

### Scope confirmation
Commit 2 changes only `countflow-admin.html`, the specified Unit/E2E tests, this report, `CURRENT_STATE.md`, and the Takeover Card. It does not modify Edge Function source, schema, tables, migrations, RLS, GRANTs, triggers, Roles catalogue, Operations, Clients, P1, D-PRE or Task B.


## CI follow-up — legacy source contracts corrected

- Commit 2 Quality Gate run `50563448763` and Counter Quality run `50563448775` both completed with FAILURE in the unit/source step.
- Both failures were the same two stale assertions in the unit test: one still expected the inline owner `data-account-role` selector, and one expected the inline membership `roleSelect` element. Both controls were intentionally moved into the unified Manage modal.
- Updated the assertions to require modal `data-default-role` / `data-manage-action="save-default-role"` and `data-manage-role` / `data-manage-action="save-member-role"`.
- All other source/unit assertions in the run passed: 309/311. Edge type-check passed. Browser and Pages steps were skipped because the source/unit step failed early.
- This follow-up commit changes only `tests/unit/countflow-quality.test.mjs` plus state/report documents; no app or Edge source is changed.
- CI rerun on this follow-up commit is required before recording PASS.

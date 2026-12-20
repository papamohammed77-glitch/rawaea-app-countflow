# TASK D2 — Users UI + Membership Unlink

**Status:** IN PROGRESS — atomic commit 1/2 completed; UI, final QA and final CI remain open.  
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

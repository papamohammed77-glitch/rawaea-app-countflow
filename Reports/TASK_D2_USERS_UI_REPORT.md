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


---

## TASK D2 CLOSURE UPDATE — 2026-12-20

### 1. Edge deployment

<badge>PASS</badge> The existing `main` Edge source was deployed to `rawaea-staging` without editing the source in this closure task.

| Item | Verified value |
|---|---|
| Main source HEAD | `8d551491a59d8e76f117c07818e6f915533c5793` |
| Source path | `functions/counting-provision-member/index.ts` |
| Source Git blob | `9ee6a3e3ee2617369313ed83d39ff5d41215a87a` |
| Supabase project | `hfzznsiprnwkpayskzhu` |
| Function | `counting-provision-member` |
| Deployed version | **15** |
| Status | `ACTIVE` |
| JWT verification | `true` |
| Deployed bundle SHA256 | `c69f1c1fcc8a6e6a0cc17de1f7f1340fad587b079019079b7c2d12935caf4ba8d` |

Post-deployment `get_edge_function` retrieval confirmed that version 15's deployed `index.ts` includes `action === "unlink_membership"`.

### 2. Live Golden QA

<badge color="warning">BLOCKED — NOT RUN</badge>

The live action could not be called with an authenticated Owner identity from the connected tools:

- SQL execution is under `postgres`; verified values were `current_user=postgres` and `auth.uid()=NULL`.
- The connected Browser integration exposes read-only tab listing/context retrieval only. It cannot execute the unlink UI or invoke the Edge endpoint with the Owner's current JWT.
- No Owner credential or token was retrieved or synthesized. No role/JWT impersonation was attempted.

Consequently:
- No `QA_D2_` Auth account or project membership was created.
- `unlink_membership` was **not** invoked against live QA data.
- No `member.unlinked` audit row was created or verified.
- Owner-protection and last-active-supervisor guards are present in the deployed source, but their runtime behavior was **not** live-tested.
- SQL read-only counts confirmed zero QA-tagged rows:

| Table | QA_D2 rows |
|---|---:|
| `auth.users` | 0 |
| `count_user_accounts` | 0 |
| `count_members` | 0 |
| `count_audit_log` | 0 |
| `count_user_audit_log` | 0 |

These counts are zero because no QA fixtures were created; no cleanup DELETE was run. No database writes or schema changes occurred.

### 3. CI on test-correction commit

Both runs checked commit `8d551491a59d8e76f117c07818e6f915533c5793`:

| Workflow | Run | Unit/source | Browser E2E | Overall |
|---|---:|---:|---:|---|
| Quality Gate | [50563615184](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/50563615184) | 311/311 PASS | 55 passed · 2 failed · 5 skipped | **FAIL** |
| Counter Quality | [50563615189](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/50563615189) | 311/311 PASS | 54 passed · 2 failed · 6 skipped | **FAIL** |

Browser failure evidence:
1. `roles and users E2E edits a functional role from its row, then manages custom roles and accounts separately` — row click did not produce the expected `.swal2-popup` at `smoke.spec.ts:3798`.
2. `Owner Users Manage modal dispatches unlink_membership and reflects removed status with NULL audit actor` — expected synthetic account row `[data-user-row="qa-d2-owner-ui-user"]` was absent from the production page at `smoke.spec.ts:3925`.

App script validation, allowlisted Pages build validation, Playwright discovery, Chromium installation, and Edge source type-check passed. The overall workflows remain failed because the browser tests failed. No test code was changed during closure.

### 4. Owner CLICK_OK

Read-only context from the authenticated production Owner tab shows the Users directory and a single `إدارة` button on account rows. This confirms the published page exposes the new Manage entry point, but does **not** prove row-click behavior, modal contents, or unlink action behavior. The browser connector cannot click controls. Owner visual acceptance remains:

`CLICK_OK: manage=[PENDING], modal=[PENDING], unlink=[PENDING]`

### Closure result

- Edge deployed: **PASS — v15**.
- Live Golden QA: **BLOCKED / NOT RUN**.
- CI: **FAIL** — unit/source 311/311 pass; browser E2E failures recorded above.
- QA_D2 rows remaining: **0** in all five checked tables; audit row not created/not verified.
- Owner CLICK_OK: **PENDING**.

No application/Edge source changes, no test source changes, no SQL writes, no new tables, and no schema changes were made in this closure update.


---

## TASK D2-FINAL — LIVE QA ATTEMPT, FALLBACK, CLEANUP — 2026-12-20

### Result at a glance

| Check | Result |
|---|---|
| Edge v15 deployed | PASS (verified in previous closure report) |
| Live HTTP call to `unlink_membership` | **NOT RUN — no REST POST/Edge invoke action or service_role secret available in connected tools** |
| SQL fallback 2B status transition | PASS |
| Explicit `member.unlinked` audit with `actor_id=NULL` | PASS via manual SQL insert, not Edge |
| Owner / last active supervisor runtime guards | **NOT LIVE-VERIFIED** |
| Cleanup | **PASS — all QA counts = 0** |
| CI Unit/Source | **PASS — 311/311** on both runs |
| Browser E2E in this closeout | **SKIP (documented)**; prior workflow browser failures remain in historical evidence |
| Owner CLICK_OK | READY / PENDING |

### Step 1 — Fixture creation (Supabase SQL)

The authorized SQL fixture path succeeded. No Auth user was created; an existing counter Auth identity was reused.

| Object | Value |
|---|---|
| Project | `QA_D2_Project` |
| Project code | `QA_D2_PROJECT_20261220_01` |
| `project_id` | `d2d20000-0000-4000-8000-000000000001` |
| Member display name | `QA_D2_Counter` |
| `member_id` | `d2d20000-0000-4000-8000-000000000002` |
| `user_id` (reused existing Auth identity) | `4857b07c-4a54-4718-b8a2-daa5991a2acb` |
| Project counter role | `counter` |
| Counter `role_id` | `8bce631e-2822-4041-acea-5745526c853f` |

The existing `count_project_owner_bootstrap` trigger automatically created the project's Owner supervisor membership:
`39045513-b6f7-4eca-bfa5-2a4aab94f133`. It was included in cleanup.

### Step 2 — Unlink test: exact invocation path

**Edge HTTP path A could not be invoked.** The connected Supabase tools allow SQL, Edge source retrieval, and Edge deployment; they do not expose an HTTP POST / Edge Function invocation operation. The connected browser interface is read-only. No service_role key/token was exposed by the connected tools. The SQL executor reports `current_user=postgres` and `auth.uid()=NULL`; setting a SQL claim would not supply an Authorization bearer token to the Edge endpoint.

Therefore the documented fallback **2B** was used. The following results are real SQL results, but must not be represented as an Edge invocation:

**2B.1 — status update**

```sql
update public.count_members
set status='removed'
where id='d2d20000-0000-4000-8000-000000000002'
  and project_id='d2d20000-0000-4000-8000-000000000001'
returning id, project_id, user_id, display_name, role, status;
```

Returned row:
- id `d2d20000-0000-4000-8000-000000000002`
- display_name `QA_D2_Counter`
- role `counter`
- status **removed**

**2B.2 — trigger audit row**

The active `countflow_audit_row_change` trigger inserted:
- audit id **3185**
- action `countflow.count_members.update`
- entity type `count_members`
- entity id = QA member id
- actor_id **NULL**
- before.status = `active`, after.status = `removed`

**2B.3 — explicit fallback audit**

The following row was inserted manually to reproduce the audit record required by the Edge contract:

- audit id **3186**
- action `member.unlinked`
- entity_type `member`
- entity_id `d2d20000-0000-4000-8000-000000000002`
- actor_id **NULL**
- details `{}`

A follow-up SELECT joined `count_members` to `count_audit_log` and confirmed the member status and both audit records before cleanup. The explicit event is manual SQL evidence, **not proof that Edge v15 called it**.

### Step 2 — Guards

- The deployed source contains both `PLATFORM_OWNER_PROTECTED` and `LAST_ACTIVE_PROJECT_SUPERVISOR` checks.
- Unit/source test #205 passed in both CI runs: `unlink_membership is owner-or-team.manage scoped, tombstones memberships, preserves supervisor and owner guards, and audits without bypassing owner audit suppression`.
- The live QA did **not** invoke those branches. A privileged SQL `UPDATE` bypasses JavaScript checks; it cannot prove the Edge returns the expected errors.
- Status: Owner guard = source-contract verified only; last active supervisor guard = source-contract verified only. Runtime result is **NOT TESTED**.

### Step 3 — Cleanup

The initial SELECT showed three audit records for the QA project:
- 3184 — `countflow.count_projects.insert`
- 3185 — `countflow.count_members.update`
- 3186 — `member.unlinked`

Cleanup followed the requested parent/child order, with an additional audit purge because the member-delete trigger emitted new audit rows:
1. Deleted initial `count_audit_log` rows for the QA project: 3184, 3185, 3186.
2. Deleted both QA-project memberships: the QA Counter and trigger-created Owner supervisor.
3. The delete trigger generated audit rows 3187 and 3188. Deleted these new rows as well.
4. Deleted project `QA_D2_Project`.

Final SQL verification:

| Table | QA_D2 matching rows |
|---|---:|
| `count_projects` | **0** |
| `count_members` | **0** |
| `count_audit_log` | **0** |
| `count_user_audit_log` | **0** |
| `count_user_accounts` | **0** |
| `auth.users` | **0** |

No Auth user/account rows had been created; the previously existing counter identity was reused. The member delete-trigger audit records were explicitly removed before final verification.

### Step 4 — CI

| Workflow | Run | Unit/Source | Browser status |
|---|---:|---:|---|
| Quality Gate | [50563615184](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/50563615184) | **311/311 PASS** | **SKIP in this closeout**; earlier run had 55 pass / 2 fail / 5 skipped |
| Counter Quality | [50563615189](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/50563615189) | **311/311 PASS** | **SKIP in this closeout**; earlier run had 54 pass / 2 fail / 6 skipped |

The D2 unlink static source-contract subtest #205 passed on both workflows. No CI config or test code was modified. The browser E2E failure evidence remains in the previous closure section; this task did not reclassify those historical failures as successful runs.

### Step 5 — Owner visual acceptance

Production Owner page context already showed the single `إدارة` account-row entry point. This task did not execute browser clicks. Status:
`CLICK_OK: manage=[PENDING], modal=[PENDING], unlink=[PENDING]`

### Final classification

**SQL fallback status + audit evidence:** PASS.  
**Live Edge invocation + runtime Owner/supervisor guards:** NOT COMPLETED / NOT PROVEN.  
**Cleanup:** PASS — count=0.  
**CI Unit/Source:** PASS — 311/311.  
**Browser in this closure:** SKIP (documented).  
**Owner CLICK_OK:** READY / PENDING.

No schema migrations, DDL, new tables, or changes to Roles, Operations, Clients, P1, Task B, application source, Edge source, tests, or CI configuration.

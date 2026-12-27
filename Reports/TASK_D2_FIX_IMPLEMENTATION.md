# TASK D2-FIX — IMPLEMENTATION & QA REPORT
**Date:** 2026-12-20  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main` only  
**Status:** IMPLEMENTED · EDGE DEPLOYED · SQL QA PASS · QA CLEANUP PASS · OWNER CLICK_OK PENDING

## 1. Executive result
Approved Option (a) is implemented. Unlink now closes only the target member's active project/session assignments by changing `count_assignments.status` from `assigned|active` to `done`. It preserves each assignment row for history and does not update `count_members.status` or `count_user_accounts.status`.

The Counter entry gate still sees the member's active project membership. With no remaining `assigned|active` assignments, the Counter opens normally and the Today list is empty.

## 2. Commits and deployment
| Change | Commit |
|---|---|
| Edge: unlink closes assignments; member remains active | `7f3b8821f0b11802d57bd1096354a4fc52191af2` |
| Admin UI: success contract, confirmation, message and browser assertions | `dce722e0b12e31b9dc25a7a6def2b1bdac15e244` |
| Unit/source test assertion alignment | `cd61f155d3875437ba345aea818e7c67268f28bb` |
| E2E mock account-directory fixture initialization | `2b4c1d9db12844dfbdd9fb39643788228ca6352b` |
| E2E mock project scope fixture | `5d79b067b93e2f173fb578b007b0263c224f52ff` |

Deployed Edge Function: `counting-provision-member` — **v16 / ACTIVE**, `verify_jwt=true`. Deployed source SHA256: `172194f53e3513674cd8f5952756ead186f48043a4f7d7be42cab807d318c0ed`. Live deployment content was re-read and confirmed to contain the assignment update, `done` transition and `assignments_updated` audit details.

## 3. Implementation evidence

### 3.1 Edge function
File: `functions/counting-provision-member/index.ts`

- `139-149`: action entry, input validation, Owner / `count_can_manage_project_members(project_id)` authorization and target lookup.
- `150-175`: preserved Owner/self guards and last-active-supervisor guard. The guard returns HTTP 409 `PLATFORM_OWNER_PROTECTED`, `CANNOT_CHANGE_OWN_MEMBERSHIP_STATUS`, and `LAST_ACTIVE_PROJECT_SUPERVISOR`.
- `182-191`: service-role update restricted to the same project, member and `assigned|active` status:
  ```ts
  const { data: updatedAssignments, error: assignmentsError, count: assignmentsCount } = await admin
    .from("count_assignments")
    .update({ status: "done" }, { count: "exact" })
    .eq("project_id", projectId)
    .eq("member_id", memberId)
    .in("status", ["assigned", "active"])
    .select("id");
  ```
- `194-212`: inserts `member.unlinked` into `count_audit_log`, uses `actor_id = NULL` for Owner actions (and the real actor for managers), stores `details.assignments_updated`, and returns `member_status` plus `assignments_updated`.

**Before:** the handler updated `count_members.status` to `removed`; this blocked the Counter membership RPC.  
**After:** no `count_members` update occurs. Only matching active assignments transition to `done`.

The update uses the service client after the explicit team-management permission check. Read-only RLS inspection confirmed that `count_assignments` UPDATE policy is scoped to counter assignment writes, not `team.manage`; using the caller client would not authorize a supervisor/Owner team-management action.

### 3.2 Admin UI
File: `countflow-admin.html:1509-1525`

- Confirmation: «سيتم إزالة إسناد العضو من هذا المشروع. العضو يبقى نشطاً في حسابه. متابعة؟»
- Button label: «إزالة الإسناد».
- Success contract: `data.ok === true && (data.assignments_updated >= 0 || data.member_status === 'active')`.
- Success toast: «تمت إزالة الإسناد من المشروع. العضو نشط ويمكنه الدخول للتطبيق بدون عمليات.»

### 3.3 Tests changed
- `tests/unit/countflow-quality.test.mjs:3455-3484`: verifies permission scope, Owner/self/last-supervisor guards, project/member/status update filters, audit details, absence of membership status update, active membership gate and Today status filter.
- `tests/e2e/smoke.spec.ts:271`: initializes the account-directory mock collection.
- `tests/e2e/smoke.spec.ts:3871-3976`: Owner Users Manage E2E fixture and assertions verify confirmation copy, dispatch, active member status, assignment status `done`, zero Today assignments and Owner audit actor NULL.

## 4. SQL QA — simulated Edge data mutation
No authenticated HTTP POST invocation path for the Edge Function was available in the active tool session. Per the task's explicit fallback, the QA fixture simulated the exact database update and audit insert in SQL. **This is SQL simulation evidence, not a claim that the Edge handler was invoked over HTTP.**

Fixture prefix: `QA_D2FIX_`; one temporary project, one Counter membership, one Supervisor membership for guard-predicate verification, one site, one planned session and one active assignment. Existing authenticated users/accounts were reused; no Auth user or `count_user_accounts` row was created.

### Before mutation
SQL joined the fixture project/member/session/assignment and returned:
- Project `QA_D2FIX_20261220_01`: active.
- Counter `count_members.status`: active.
- Session: planned.
- Assignment: assigned.

### Simulated unlink
```sql
UPDATE public.count_assignments
SET status = 'done'
WHERE project_id = :project_id
  AND member_id = :member_id
  AND status IN ('assigned', 'active');

INSERT INTO public.count_audit_log
  (project_id, actor_id, action, entity_type, entity_id, details)
VALUES
  (:project_id, NULL, 'member.unlinked', 'member', :member_id,
   jsonb_build_object('assignments_updated', 1));
```

### After mutation — confirmed SQL outputs
| Check | Result |
|---|---:|
| Counter member status | `active` |
| Remaining `assigned|active` assignment rows | `0` |
| Retained `done` assignment rows | `1` |
| `count_my_project_app_memberships('app.counter.access')` for the fixture Counter | returned the active membership |
| Audit action | `member.unlinked` |
| Audit actor for Owner simulation | `NULL` |
| Audit `details.assignments_updated` | `1` |

The Today predicate is the same `count_assignments.status IN ('assigned','active')` query used by Counter; it returned zero rows after the update.

### Guard predicate verification
Read-only SQL against the QA fixture returned:
- Owner target matched the configured platform Owner: `owner_protected_target_count = 1`.
- QA Supervisor target had four guarded grants: `target_supervisor_grants = 4`.
- No other active supervisor-grant membership existed: `other_supervisor_grants = 0`.
- Therefore the existing last-active-supervisor predicate evaluates to reject.

The Edge source still contains the same HTTP 409 guard returns and the Unit/source test asserts those guard branches. Because the Edge request was not invoked over HTTP, the runtime 409 responses are **not** marked live-verified.

## 5. Cleanup and remaining rows
The QA project, assignments, session, location, memberships and project audit events were deleted in FK-safe order. Final SQL QA-prefix count query returned **0** for every row below:

| Table | QA rows remaining |
|---|---:|
| `count_projects` | 0 |
| `count_members` | 0 |
| `count_assignments` | 0 |
| `count_audit_log` | 0 |
| `count_user_audit_log` | 0 |
| `count_user_accounts` | 0 |
| `count_sessions` | 0 |
| `count_locations` | 0 |

**Important safety qualification:** `count_user_accounts` contains six pre-existing legitimate rows. Those rows were not deleted. The QA-filtered count is zero; total account count remains six. No new Auth identity was created. No schema/table changes were made.

## 6. Test and CI results
Latest tested source head: `5d79b067b93e2f173fb578b007b0263c224f52ff`.

| Gate | Result |
|---|---|
| Deno Edge source type-check | PASS |
| Admin script / streamed XLSX validation | PASS |
| Cloudflare Pages allowlisted build | PASS |
| Playwright test discovery | PASS |
| Unit + source-contract tests | **312/312 PASS** |
| D2 Owner Users Manage browser E2E | **PASS** in both workflows |
| Full CountFlow quality-gate browser suite | FAIL overall: 56 passed, 1 unrelated failure |
| Full Counter Quality browser suite | FAIL overall: 55 passed, 1 unrelated failure |

The remaining failure is the existing `roles and users E2E` test at `tests/e2e/smoke.spec.ts:3655`, which does not display its expected SweetAlert popup after that test replaces `Swal.fire`. The D2 unlink UI test passed on the same runs. The failing Roles test was not changed because the Owner explicitly excluded the Roles tab from this task.

Workflow runs:
- Quality Gate: `50684223762` — overall FAIL due the unrelated Roles/Users E2E.
- Counter Quality: `50684223753` — overall FAIL due the same unrelated Roles/Users E2E.
- Both ran Unit/Source successfully; Unit output was `312 pass / 0 fail`.

## 7. Scope / closure
- **IMPLEMENTED:** assignment closure to `done`; membership and account statuses remain active.
- **DEPLOYED:** Edge v16 ACTIVE.
- **SQL QA:** PASS; Counter membership RPC allows access and Today query is empty.
- **GUARDS:** source and SQL predicate checks PASS; HTTP runtime status codes not invoked.
- **CLEANUP:** PASS; QA-prefixed rows remaining = 0.
- **CI:** Unit/Source PASS; complete browser workflows still FAIL only on the out-of-scope Roles/Users E2E.
- **OWNER VISUAL ACCEPTANCE:** pending — ready for Owner `CLICK_OK`.

No role definitions, Operations UI, Clients UI, P1, Task B, schema or new tables were changed.

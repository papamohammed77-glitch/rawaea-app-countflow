# TASK D2-FIX-2 + D3 — Counter Empty Today & Global Team Now

**Date:** 2026-12-20  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main` only  
**Final source head before documentation:** `be567c2bc5cc975d1e185afa30bcc4a36430f323`  
**Result:** Implemented · Unit/Source PASS · Task-specific Playwright PASS · Full workflows remain FAIL on one pre-existing out-of-scope Roles/Users E2E test · SQL QA cleaned to zero.

## 1. Executive result

### D2-FIX-2 — Counter login with empty Today
- An authenticated user is no longer denied the Counter workspace solely because `count_my_project_app_memberships('app.counter.access')` returns no rows.
- The user's own account status is checked first. `count_user_accounts.status='paused'` still blocks workspace entry.
- If the RPC returns no active memberships, Counter checks only the signed-in user's own active `count_members` rows under the existing RLS policies. If no active project membership exists at all, a safe empty Counter workspace is opened.
- If an active membership exists but the strict app-entry RPC did not authorize it, the client reads the role grants under the existing RLS policy and sets `member.app_permission` only when the role has both `app.counter.access` and `count.entry.create`. Otherwise, the user can see the appropriate empty/assigned Today workspace, but scan, camera, presence, pause/resume, and save paths remain blocked.
- No RPC, RLS policy, table, or schema was changed.

### D3 — Team Now global counts
- Team Now now deduplicates people by `user_id` across project memberships.
- Owner-visible active account rows with no active project membership are included, including accounts with no project and users whose only old project memberships are removed.
- `running` is unique active people with at least one `count_assignments.status IN ('assigned','active')`.
- `unassigned` is active people minus those running.
- `paused` is paused members not also active in another project.
- The summary is `X يعملون · Y متاحون`, appending `· Z متوقف` only when `Z > 0`.
- The details modal uses two to four text rows, not a table. The optional `أخرى` bucket is computed from planned + review + integrity assignment buckets.

## 2. Commits

### Owner-requested functional commits
| Part | Commit | Message |
|---|---|---|
| D2-FIX-2 | `2188c68ba5b2611d51a8564b29b1189569005449` | `fix(counter): allow login with no active assignments; empty Today` |
| D3 | `97d6831e6b04794d6e6ee88cab361c047807e1b7` | `fix(overview): global active/unassigned/running counts (Team Now)` |

### Supporting test and safety commits
- `cb06dd8a1b07231c8bc890816dcd99171b231c8c` — source-test contract alignment.
- `39e92165162a3742a14fe84922e08748ced3d269` — Team Now VM test source assembly correction.
- `c19c0ca335d49a286fb334780a5b21124cb307dc` — Counter Today E2E assertions keep Today visible rather than opening the operation.
- `d3f7513aca8239ff2f00e3db59470eba4fccc32b` — active accounts with removed-only memberships are counted as available, not dropped from Team Now.
- `2ee3bcb2555a0950eedb4bf4a3dcd08566665f06` — scan and presence gates require Counter permission.
- `be567c2bc5cc975d1e185afa30bcc4a36430f323` — authorised Counter test fixtures declare app permission and status-renderer test preserved.

No feature branch was created; all commits landed on `main`.

## 3. Part A — Counter login implementation

File: `countflow.html`

### 3.1 Relevant source ranges
- `1048`: canonical empty Today copy — «لا توجد عمليات مسندة إليك حالياً».
- `1145-1155`: `activateEmptyCounterWorkspace()` clears operation/device state, opens the Counter shell and renders empty Today.
- `1156-1179`: authenticated session restore and account-status gate.
- `1169-1179`: the signed-in user's own `count_user_accounts.status` lookup; `paused` blocks entry, and lookup errors fail closed.
- `1181-1197`: existing `count_my_project_app_memberships('app.counter.access')` call and strict-result path.
- `1198-1227`: fallback to the signed-in user's active project memberships under existing RLS, role-grant check, and `app_permission` assignment.
- `585-596`: save and scan-input capability gate.
- `889-930`: device presence checks and capability gate.
- `1267-1284`: the three scan fields and their buttons remain disabled without `app.counter.access`.
- `1763-1771`, `1856-1865`, `1940-1950`: barcode resolution, barcode entry and smart search capability gates.
- `2035`: save path rejects an absent Counter permission.
- `2679-2690`: camera start requires the Counter permission.

### 3.2 Before / after
**Before:** when the membership RPC returned no active membership, `boot()` displayed a membership error and returned before showing the Counter workspace.

**After:** the login flow separates workspace entry from count-entry authorization:
1. Verify authenticated session.
2. Read the caller's own account status. A paused account remains blocked.
3. Query the existing app-membership RPC.
4. If it returns active permitted memberships, keep the original path unchanged.
5. If it returns none, read only the caller's active membership rows under RLS.
6. If there is no active membership row, open an empty Today workspace with no project, session, device approval or count permission.
7. If there is an active membership row but it is not authorised for count entry, do not assign the app capability. Scan, camera, presence, pause/resume and save remain disabled unless `app.counter.access` is present.

The strict database RPC was **not** relaxed. No RLS policy was weakened.

## 4. Part B — Team Now implementation

File: `countflow-admin.html`

### 4.1 Relevant source ranges
- `2824-2946`: `getOverviewAssignmentModel()`, including the global person and assignment sets.
- `2910-2927`: global members deduplicated by `user_id`; removed-only membership rows do not suppress an active account row.
- `2929-2938`: active people, paused people and active-assignment people.
- `2939-2946`: global counts and retained planned/review/integrity buckets.
- `2999-3004`: summary text and conditional paused count.
- `3042-3063`: short text-only details modal.

### 4.2 Before / after
**Before:** `counts.eligible` and the status buckets were derived from the counter-eligible people Map, so standalone active accounts and members without active project assignments could disappear from Team Now.

**After:** the new global model is built from:
- all visible member-directory rows, deduplicated by user;
- Owner-visible active or paused accounts not represented by a live membership;
- assignment rows with status only `assigned` or `active`, mapped to active membership owners and deduplicated by user.

The core formulas are:
```js
active = activePeople.size;
running = activeAssignmentPeople.size;
unassigned = Math.max(0, activePeople.size - activeAssignmentPeople.size);
paused = pausedPeople.size;
```

The legacy operational counter model remains available for planned/review/integrity; Roles, Operations and Clients UI were not changed.

## 5. Tests

Updated:
- `tests/unit/countflow-quality.test.mjs`
- `tests/e2e/smoke.spec.ts`

### 5.1 Unit / source
**PASS — 314/314** in both CI workflows.

The updated contracts verify:
- empty workspace entry without an app-membership RPC row;
- the paused-account gate remains;
- no count-entry capability is granted by the empty-workspace fallback;
- scan, camera, presence and save require Counter permission;
- global active/running/unassigned/paused Team Now counts;
- standalone accounts and removed-only historical memberships are not dropped;
- planned/review/integrity remain a separate optional “Other” bucket.

### 5.2 Relevant Playwright E2E
**PASS** in both Playwright workflows:
- `Counter enters an empty Today workspace when no active project membership is returned`;
- `active unlinked member enters Counter when membership RPC returns no rows and sees empty Today`;
- `paused Counter account remains blocked even when application membership RPC is empty`;
- `active member with assignments still sees Today operations when membership RPC returns no rows`;
- `Admin Overview separates team roster, task assignments and counter eligibility`.

Team Now source-model unit test also passed, as did the E2E overview assertions for global running, available and paused counts.

### 5.3 Full workflow outcome
The full workflows remain **FAIL** because one pre-existing, out-of-scope Roles/Users E2E test fails waiting for its SweetAlert popup:
- Quality Gate run `50688609144`: **59 passed, 1 failed**.
- Counter Quality run `50688609150`: **58 passed, 1 failed**.
- Failing test: `roles and users E2E edits a functional role from its row, then manages custom roles and accounts separately` at `tests/e2e/smoke.spec.ts:3715`.
- Error: `expect(locator).toBeVisible() failed`.
- The D2-FIX-2 and D3 E2E tests passed in those same runs. The failing Roles/Users test and Roles tab were not modified.

Therefore: Unit/Source **PASS**; task-specific E2E **PASS**; aggregate CI **FAIL** solely on the existing out-of-scope Roles/Users browser test.

## 6. Supabase QA — A1 and Golden Protocol

Project: `rawaea-staging` (`hfzznsiprnwkpayskzhu`).  
Fixture prefix: `QA_D2F2_`.

### 6.1 No-membership-RPC case — verified
QA Counter member:
- `count_members.status = active`.
- `count_user_accounts.status = active`.
- Has `app.counter.access`.
- Does **not** have `count.entry.create`.
- Active assignment count = 0.

Under the simulated authenticated UID context, `count_my_project_app_memberships('app.counter.access')` returned **zero rows** for that member even though the membership row and account were active. This reproduced the actual mismatch: the RPC's permission filter is stricter than the workspace-entry requirement.

The separate Playwright test then verified the fallback login path opens empty Today and leaves Save disabled. This browser E2E used the established mock-auth harness; it was not a live sign-in with production credentials.

### 6.2 Assigned Counter — verified
Second QA Counter member:
- membership active; account active;
- system Counter role has `app.counter.access` and `count.entry.create`;
- one assignment with `count_assignments.status = active`;
- the membership RPC returned the active membership;
- Playwright verified that an active assigned member still sees the Today operation when the membership lookup fallback path is used.

### 6.3 Team Now SQL cross-check
The fixture included two Counter members and a QA Supervisor membership. Applying the same membership/assignment status predicates returned:

| Metric | SQL result |
|---|---:|
| Active people | 3 |
| Running (active assignment) | 1 |
| Unassigned (no active assignment) | 2 |
| Paused | 0 |

The unassigned Counter is included in the available count. The Owner Overview E2E additionally included an active standalone account with no project and verified the global count buckets.

### 6.4 Guards
Read-only SQL predicate checks returned:
- Owner target matched configured platform Owner: `true`.
- QA last-supervisor target had four protected grants.
- Another active supervisor remained: `false`.
- The existing last-active-supervisor predicate would reject the removal: `true`.

No Edge HTTP invocation mechanism was available in this session. Therefore the Owner and last-active-supervisor branches are verified by existing Edge source/Unit contracts and by the QA SQL predicates, **not** by a live HTTP 409 response. No claim of live Edge guard invocation is made.

## 7. Cleanup proof

The QA project, members, assignments, session, site, temporary custom role/permission and QA audit events were deleted in FK-safe order.

Final QA-prefix count query returned **0** in all requested tables and related fixture tables:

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
| `count_roles` | 0 |

There are six pre-existing `count_user_accounts` rows; they were intentionally retained. No Auth identity or user-account row was created for QA.

## 8. Scope and final status
- D2-FIX-2: implemented.
- D3 Team Now: implemented.
- Unit/Source: **314/314 PASS**.
- Task-specific Playwright tests: **PASS**.
- Full workflows: **FAIL** only on the existing out-of-scope Roles/Users E2E test.
- SQL QA: **PASS** for the no-RPC active member, assigned member, Team Now buckets and guard predicates.
- QA cleanup: **PASS**, all QA rows zero.
- Edge Function `counting-provision-member`: remains v16 ACTIVE; unchanged by this task.
- Schema and RLS: unchanged.
- Owner visual acceptance: pending — **ready for `CLICK_OK`**.

No Roles tab, Operations, Clients, P1, Task B or schema changes were made.

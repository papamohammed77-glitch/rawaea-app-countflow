# G20 — Phase 0 Diagnosis (READ-ONLY)

**Date:** 2027-01-01  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow` · **Branch:** `main` only  
**Main documentation HEAD before this commit:** `32a7c981af0c15df8c8e71fc59a974c2345a4084`  
**Current Counter blob on main:** `1922ca5b3d1701fb2ba2275b9ee7afa9cecb9e41`  
**Current Admin blob on main:** `01d0ae30035904af62d0a01ca6cf0b552b5158bb`  
**Current Unit-test blob on main:** `60b4bc7fb00b22e29f4ef10f910a2e9b1addb7f8`  
**Supabase:** `rawaea-staging` · `hfzznsiprnwkpayskzhu`  
**Baseline:** `Reports/TASK_G19C2AFIX_FINAL_REPORT.md` · M-01→M-28 retained.

> This phase was read-only. No database writes, QA fixtures, application edits, migration changes, or data cleanup were performed. The `main` app/test blobs above are the same blobs referenced by G19C-2A-FIX HEAD `e6f06b54cccd78636b81ac36498476044b4cae44`; the later main commit is documentation-only.

## Executive diagnosis

1. **Do not redo G19C-2A-FIX.** The planned-session gate removal, first-count auto-activation, assigned-tree read for planned, recount/correction open-state support, and time-between-counts KPIs are already present and certified by the baseline report, M-26→M-28, Golden QA, and both successful CI workflows.
2. **The current Staging freeze is explained by missing/incorrect location assignment data, not a proven UI deadlock.** The active Counter assignment has `location_id = NULL`, which the scope RPC represents as `all_locations = true`. The session has a geographic `branch_location_id`, but no internal Store/Warehouse root or rack/shelf/bin descendants in that project. The Counter correctly refuses to count without exactly one assigned internal Store/Warehouse root and a selectable leaf.
3. **Blind Count is not server-enforced end-to-end.** The Counter calls a callable expected-balance RPC; its internal helper returns expected quantities when `show_expected_quantity = true`. In addition, authenticated users have SELECT privilege on `count_products.expected_qty`, and the Counter-visible product RLS policy does not hide that column.
4. **Finish/Suspend/Reopen are not implemented as the Owner workflow.** Counter pause/resume currently changes only the local IndexedDB draft lock. The server lifecycle RPC is Manager/operation-manage scoped; no Counter Finish/Reopen action was found. The lifecycle trigger rejects `completed → active`.
5. **No persisted `end_time` or `duration` field exists.** `closed_at` is the current completion timestamp. Audit rows preserve before/after session snapshots, but no verified cumulative active-interval calculation exists. Per the task's explicit stop rule, Phase 6 must not invent a persistence model; the Owner must decide whether duration is derived from the audit event stream or a schema addition is authorized.
6. **Duplicate Case 1 is partially implemented.** My Log flags one product appearing on multiple counted locations with a yellow card and red border. Case 2 (same normalized barcode on different products) has no UI flag/review workflow; the exact trimmed barcode unique index is case-sensitive. Staging currently has zero normalized duplicate groups.
7. **Known-product units already come from the Admin product record, stored in `count_products.units` JSONB, and the Counter selector is read-only.** There is no `count_product_units` table. The unknown-item workflow still permits a free-text unit, which conflicts with the Owner's note-only rule.

## 1. Disabled conditions in the Counting tab

The source contains 58 occurrences of the `disabled` token including CSS, initial HTML attributes, and dynamic guards. The operative guards are grouped below; this is not a recommendation to remove all disabled states.

| Controls / source | Current disable condition | What enables the control |
|---|---|---|
| Shelf scan input, camera, Find button, location select — `countflow.html:254-255` | Initially disabled; remains disabled unless workflow is unblocked and scan stage is 1. | A valid session + active Counter membership + `app.counter.access` + not locally paused + `counterLocationScopeReady`; select/scan branch first. |
| Item scan input, camera, Find button — `:257` | Initially disabled; dynamic stage must be 2. | Branch/site and a valid terminal rack/shelf/bin selected. |
| Unknown item button — `:259`, `:623`, `:1332` | Disabled when workflow blocked, stage is not 2, a known product is already selected, or an unknown draft exists. | Active scan stage 2, no selected product/draft, and valid Counter/session/location scope. |
| Finish Shelf / Change Location — `:260`, `:1349-1350` | Hidden outside the relevant stage; disabled while blocked or an item/unknown draft is unsaved. | Valid stage and no unsaved product/draft. |
| Save button — `:618-624`, `:1811`, `:2147` | Disabled unless session is in planned/active/paused/review, membership is active, app permission is Counter, local pause is off, and location scope is ready; save routine revalidates terminal status, location, sequence, product and quantity. | Every authorization/scope/sequence condition succeeds. A valid product and quantity are still required at save time. |
| Branch / shelf / item scan inputs and camera/find buttons — `:1322-1350` | Each field is disabled when the workflow is blocked or its stage is not the current stage. | Stage 0 branch → stage 1 shelf → stage 2 item, while all workflow gates remain true. |
| Unit selector — `:1621`, `:1639` | Disabled in Fast Scan, when only base unit exists, without a product/session, with inactive membership/permission, terminal state, or local pause. | Fast Scan off and at least one registered alternate unit, with authorized open session. |
| Pause / Resume — `:630-631` | Disabled without an open session and active Counter membership. | An open session and active Counter membership. **These buttons currently pause/resume only this device's local draft, not `count_sessions.status`.** |
| Camera buttons — `:2743` | Disabled when camera is starting, the button is not for the current scan stage, session is not open, membership is inactive, or local pause is on. | Current stage + authorized open session + active Counter + not locally paused. HTTPS, device permission and decoder availability are checked on camera start. |
| Completed results paging — `:2226`, `:2233` | Disabled while loading or when there is no next cursor / all rows loaded. | A subsequent result page exists and loading is complete. |
| My Log unit-add action — `:2598` | Disabled when the item has no registered alternate unit. | At least one registered alternate unit exists. |
| My Log correction controls — `:2677-2687` | Temporarily disabled during an in-flight correction. The whole editor is read-only unless session is open, member active, local pause off and a location exists (`:2585-2598`). | The row has an assigned location and the authorized session/member state is open. |
| Project switch — `:1119` | Explicitly set enabled; not a freeze cause. | Not applicable. |
| Product lookup/reset controls — `:1142` | Location select is reset/disabled while loading. | Location scope and product context load successfully. |

**Visible reason/fix paths:** `setCounterFlowGuidance` at `:1098+` and `loadLocations` at `:1419-1522` show loading, assignment error, invalid root, missing descendants, and explicit instruction to ask Supervisor/Admin to assign an internal location or add internal locations. This is not a silent disabled state in the inspected source.

## 2. `counterLocationScopeReady` — full decision path

There is no function literally named `counterLocationScopeReady`; it is a state flag. The complete controlling loader is `loadLocations()` at `countflow.html:1419-1522`.

- Reset to `false` at the start of every load (`:1420-1422`).
- It remains false if session/member is missing (`:1423`).
- The app calls `count_get_assignment_scope(session.id)` (`:1426`). If that RPC fails, only a transient network failure with a restorable cached location tree can recover; authorization/validation failures remain blocked (`:1427-1434`).
- The RPC result must say `has_assignments = true`, `all_locations = false`, and contain **exactly one** location ID (`:1436-1440`).
- That ID must resolve in the same project and have location type `store` or `warehouse` (`:1442-1453`).
- All descendants and the root's ancestor path must load completely; errors or depth overflow remain blocked (`:1455-1504`).
- The assigned root and descendants are retained; the Counter may only use that tree (`:1505-1512`).
- At least one selectable terminal descendant must exist. A node is selectable only when it is not a Store/Warehouse root and has no children (`:1513-1517`).
- Only after all of the above is `counterLocationScopeReady = true` set (`:1519`).

**Conclusion:** the flag is not waiting on a later touch or a circular UI update. It is a deliberate security gate requiring one assigned internal Store/Warehouse and at least one terminal rack/shelf/bin. The Staging fixture does not currently meet that data contract.

## 3. Staging SQL — current assignment and branch tree

Read-only query set:

```sql
select s.id, s.status, s.branch_location_id, s.site_location_id,
       s.show_expected_quantity, a.id assignment_id, a.status assignment_status,
       a.location_id, m.id member_id, r.role_key
from public.count_sessions s
join public.count_assignments a on a.session_id=s.id
join public.count_members m on m.id=a.member_id
join public.count_roles r on r.id=m.role_id;

select id, project_id, name, location_type, parent_id
from public.count_locations
where project_id = '5086b36c-ee5d-44ae-83e0-50b76c26029a';
```

**Observed Staging rows (project `5086b36c-ee5d-44ae-83e0-50b76c26029a`):**

| Row | Value |
|---|---|
| Session | `53f08400-4f28-4b46-b767-ebf04eeeb58d` — `planned` |
| `branch_location_id` | `65457b2a-a5d5-4c41-90fa-358c21aaf2c1` — geographic branch «فرع السيوف شماعة» |
| `site_location_id` | `NULL` |
| `show_expected_quantity` | `false` |
| Counter assignment 1 | `assigned`, `location_id = NULL` |
| Counter assignment 2 | `paused`, `location_id = NULL` |
| Internal Store/Warehouse descendants in this project | **0** |
| Products in this project | **0** |

The assignment RPC therefore treats the active assignment as `all_locations = true`; the Counter loader rejects it because the Owner contract requires one internal Store/Warehouse root. A geographic branch is not an internal Store/Warehouse root. No assignment or location records were changed.

## 4. Deadlock check / primary frozen hypothesis

**Primary hypothesis — CONFIRMED for this Staging fixture:** the active assignment is all-locations (`location_id IS NULL`) and the project has no internal Store/Warehouse tree. This makes the scope RPC return all-locations/zero internal roots; the Counter remains disabled for the correct reason.

**NOT CONFIRMED:** a general code deadlock or an impossible branch-state transition. No circular dependency was found in `loadLocations()`; it calls the RPC, validates the assigned internal root, loads the tree, then sets the ready flag.

**Fix path (configuration, not code bypass):** Admin/Supervisor must assign one internal Store/Warehouse root through the existing operation-team assignment path, and the project must contain at least one terminal rack/shelf/bin below it. Do not change the Counter to treat the geographic branch as a rack or to accept `all_locations = true`.

## 5. Planned gate — already removed

**PASS / no change required.** `COUNTER_OPEN_SESSION_STATES` at `countflow.html:964` contains planned/active/paused/review. `counterSessionAllowsCounting()` uses that set; Today planned cards are actionable; `openAssignedSession`/location scope and save accept planned. The G19C-2A-FIX migrations and M-26/M-27 expressly supersede older planned-lock behavior. Do not repeat Phase 1 G19 fixes.

## 6. Auto-active — already implemented

**PASS / no change required.** Staging has trigger `count_entries_auto_activate_session_after_first_count` on `AFTER INSERT` when `new.entry_kind = 'count'`. Its SECURITY DEFINER helper updates only the same project/session where current status is `planned` to `active`; it is idempotent for subsequent entries and does not auto-resume paused/review.

G19C-2A-FIX E2E covers the first successful known count, a second count without another transition, pause/resume, and the Golden QA proves the first unknown entry also activates. Both current workflows passed: Quality #2023 and Counter #1264. Preserve this implementation.

## 7. Blind Count — server-side gap found

**FAIL for the strict Owner M4 contract.**

- Counter UI conditionally calls `count_get_counter_expected_balance` and renders `expected_quantity` when `session.show_expected_quantity` is true (`countflow.html:1675-1692`).
- Public wrapper `public.count_get_counter_expected_balance(uuid,uuid,uuid,text)` returns `expected_quantity, unit`; it is executable by role `authenticated`.
- Its internal SECURITY DEFINER implementation returns no row only when `show_expected_quantity` is false. When true, it validates membership, count permission, product, location and assignment, then returns expected balance. This is still a server-side read path available to a Counter.
- `count_products.expected_qty` has SELECT privilege for `authenticated`; `count_products_read` includes assigned Counters for product rows. The RLS policy does not mask individual columns.
- `count_expected_balances` direct SELECT policy does not include Counter, but the RPC above is an alternate expected-balance path.
- Current sample session flag is false and the current project has zero products, so this is a proven privilege/API exposure, not a claim that a non-zero expected value was retrieved in this fixture.

**Required G20 fix:** remove Counter expected-balance retrieval and close direct column/API access without breaking Owner/Admin exports or Manager/Supervisor reconciliation. This needs explicit regression tests for Counter denial and Admin/Owner authorized access. Do not rely on hiding the panel in the browser.

## 8. Role separation — gap to harden at the write boundary

- Counter role permissions include `app.counter.access` and `count.entry.create`.
- Supervisor role includes `app.supervisor.access`, `operation.manage`, and `count.entry.create`, but not `app.counter.access`.
- The normal assignment write helper and assignment-project trigger restrict assigned counting memberships to role `counter` and explicitly reject `supervisor`; Supervisor cannot normally receive a Counter assignment through those routes.
- However, `counting_private.can_insert_count_entry`, `public.count_record_entry`, and `public.count_record_unknown_entry` validate `count.entry.create` and assignment context but do not independently assert `role_key = 'counter'` / `app.counter.access`. The SECURITY DEFINER recount writer likewise validates `count.entry.create` and assigned task, not the Counter role. This is a stale/privileged-assignment defense-in-depth gap, not proof of a currently successful Supervisor count.
- UI `updateCounterSaveState` requires `app.counter.access`. Backend role enforcement must be equally explicit. Phase 9 must test direct RPC/RLS denial, not merely hide the Counter tab.

## 9. Unit source — partial PASS

- `count_product_units` table does **not** exist.
- Equivalent source is `count_products.units` JSONB plus `base_unit`. Admin item editor builds/validates the array (`countflow-admin.html:5879-5915`); Counter reads it via `counterUnitRows()` and renders a select (`countflow.html:1588-1625`). The Counter cannot edit the product JSON; count/recount writers validate submitted product units on the server.
- Known-product unit selector is read-only and supports the base + registered alternatives.
- Unknown-product path exposes `unknownCountUnit` text input and passes arbitrary unit text for a row where `product_id IS NULL` (`countflow.html:264-278`, `:1853-1869`; unknown-entry RPC validates length, not membership in Admin units).
- **G20 gap:** new/unknown unit text must be captured in notes and must not create/authorize a unit. Unknown count still needs a safe generic stored unit until Owner/Admin resolves the item; do not infer its base unit.

## 10. Finish vs Suspend — existing lifecycle contract

Staging `count_sessions.status` is text with CHECK values: `planned, active, paused, review, completed, cancelled`. Columns include `started_at`, `closed_at`, `updated_at`; no `end_time` or `duration`.

`counting_private.guard_session_lifecycle()` currently allows:
- `planned → active`: server sets `started_at = now()`, clears `closed_at`.
- `active → paused`: retains `started_at`, leaves `closed_at = NULL`.
- `paused → active`: retains `started_at`, leaves `closed_at = NULL`.
- `active/paused → review`: only after pending intake/reconciliation checks; not a Counter suspend button.
- `active/paused/review → completed`: only after latest approved reconciliation, no unresolved intake, no uncounted positions, no open recount tasks, no critical alerts, imported products covered, and all device queues clear; server sets `closed_at = now()`.
- `completed → active`: rejected by `INVALID_SESSION_STATUS_TRANSITION`.

`public.count_transition_session(uuid,text)` accepts active/paused/completed and requires `operation.manage`; it is not called from the Counter app, Admin app, Supervisor app, or Control app. Counter `pauseCounter()/resumeCounter()` (`countflow.html:685-686`) only set the local pause flag and IndexedDB draft; they do not change `count_sessions.status`.

**Conclusion:** planned activation exists. Server suspend, finish action in the Counter workbench, and a user-visible lifecycle distinction are missing. Preserve the reconciliation close barrier; do not replace it with a direct client status update.

## 11. Reopen completed — FAIL

The lifecycle trigger rejects `completed → active`. The current transition RPC does not authorize this transition, and the Counter count/recount/correction writers reject completed sessions. The Counter Completed tab is read-only (`countflow.html:2165-2240`): it lists completed operations and reads result pages, with no reopen action. No Admin/Supervisor/Control caller of the existing transition RPC was found in the current source files.

A complete implementation must coordinate lifecycle trigger, server transition authorization, entry-write scope, assignment state restoration, completed-list refresh, and reconciliation invalidation/re-approval. No one-layer/UI-only reopen is acceptable.

## 12. Time accumulation — STOP CONDITION RECORDED

- No `end_time`, `duration`, per-reopen interval, or total-duration field exists on `count_sessions`.
- `closed_at` is the only current end timestamp.
- G19C KPI `count_operation_member_time_kpis` measures inter-entry gaps using `count_entries.counted_at` (<=300 seconds productive, >300 idle). It is not session active-duration accumulation and cannot satisfy M10 by itself.
- Session audit trigger writes before/after row snapshots and `count_audit_log.created_at`. That may be sufficient to derive active intervals, but that derivation is not implemented or verified across pause/resume/completion/reopen cycles; Staging only has three session status audit events, not a full lifecycle sample.

**Phase 6 must stop before any implementation or data write and request Owner decision** on the approved time source: derive cumulative intervals from immutable `count_audit_log` transitions (without schema change), or authorize a schema field/model. The current task prohibits schema changes, so no field may be added by this run without the Owner's explicit amendment.

## 13. Duplicate detection — split result

**Case 1 — same product in multiple racks:** partially PASS. `renderMyLog()` counts cards per product across location groups; duplicate cards use `.my-log-card.duplicate-card` with yellow background, 2px red border, and red warning icon (`countflow.html:145`, `:2512-2518`). The Manager/Counter can open the detail card. The detail editor supports bulk quantity correction, add base unit, add registered unit, and delete-card correction (`:2583-2690`). It does not allow changing rack, category, barcode, or notes from this editor.

**Case 2 — same normalized barcode on different product IDs:** FAIL. Exact trimmed duplicates are blocked by unique index `count_products_project_barcode_uq(project_id, btrim(barcode))`; a separate lower(trim(barcode)) index is non-unique, so case/normalization variants can coexist. No Counter/Supervisor duplicate warning or Manager/Supervisor verification workflow for that collision was found. Read-only Staging query found **0** normalized duplicate groups, and Staging has zero products; there is no live dataset to exercise this case.

## 14. Recount — existing implementation, workflow incomplete

- Manager/Supervisor recount-task generation is already present.
- Counter loads assigned tasks and uses `count_record_recount_entry` (`countflow.html:2147+`; UI task list `:2153+`).
- The server appends a new immutable `count_entries` row with incremented `count_round`, `supersedes_id`, and `recount_task_id`, then marks the task completed. It does not UPDATE/delete the original count event. This preserves event history; the effective/latest count is what changes.
- The task workflow only accepts planned/active/paused/review; completed operation must first be reopened, which is currently impossible.
- Unit must be base or registered item unit; note is supported. Counter can use the task to recount/adjust quantity and unit, but no existing completed-operation reopen path exists.

## Scope-preserving implementation map

| Phase | Phase 0 decision |
|---|---|
| 1 — Freeze | Preserve current security gate. No code fix for the sampled freeze; correct internal assignment/tree data is missing. Verify a valid assigned Store/Warehouse in QA before declaring app freeze fixed. |
| 2 — Scan-first | Improve scanner feedback/dedupe and continuous scan. Current camera stream can advance across branch→shelf→item, but user must open it; no `navigator.vibrate`, `AudioContext`, or equivalent feedback is present. Frame detection is throttled at 200 ms. |
| 3 — Blind | Required server/API fix; do not rely on hidden UI. Preserve authorized Owner/Admin/Manager/Supervisor flows. |
| 4 — Unit | Preserve known-unit JSONB source/read-only selector. Replace unknown free-text unit with notes + safe generic unit. |
| 5 — Finish/Suspend | Add server lifecycle actions without bypassing reconciliation/device queue barriers. Clarify Counter authority in backend tests. |
| 6 — Reopen/time | **STOP and obtain Owner decision** on cumulative interval persistence/derivation before implementation. |
| 7 — Duplicates | Preserve Case 1; add Case 2 normalization detection. Supervisor UI scope remains constrained by the task's explicit "role check only" limit; implement a Manager-visible path only if supported by an existing authorized surface, otherwise mark 🔴 DEFERRED rather than editing Supervisor out of scope. |
| 8 — Recount | Keep append-only recount rounds; integrate with approved reopen after Phase 6 decision. |
| 9 — Role separation | Add explicit role authorization to ordinary, unknown, and recount write paths; prove Supervisor denial with real role JWT/RLS QA. |
| 10 — Tests/QA/CI | Re-certify M-01→M-28 and add QA_G20_ data with rollback/residual 0. |
| 11 — Report/milestones | Publish final evidence and M-29+ only for behavior that passes. |

## Phase 0 Quality & Delight Gate

These scores grade the diagnostic artifact and evidenced baseline, not a claim that G20 is implemented.

| Dimension | Score | Evidence | Before → after |
|---|---:|---|---|
| Functional | 4/5 | All 14 diagnostic topics have source/SQL evidence and a PASS/FAIL/UNKNOWN distinction. | Unranked symptoms → root causes and bounded implementation map. |
| Visual / UX | 4/5 | Every operative disabled state is mapped to the condition and its re-enable path; user-facing empty/error guidance is present. | Generic “frozen” symptom → explicit branch/site/rack reason and fix path. |
| Delight | 3/5 · 🔴 DEFERRED | 1 item/sec, haptic/audio feedback and scan dedupe are not yet implemented/measured. | Existing optional camera → target cashier-speed workbench, pending Phase 2. |
| Competitive vs Linear/Vercel/Notion | 3/5 · 🔴 DEFERRED | No comparative user study or measured scan-cycle benchmark is present in the baseline. | Unverified competitive claim → measurable targets awaiting Phase 2/10 evidence. |

## Phase 0 close criteria

- [x] Confirmed actual main authority and current app/test blobs.
- [x] Read G19C-2A-FIX final report and M-26→M-28; no completed G19 work duplicated.
- [x] Inspected disabled logic, location-scope path, lifecycle functions/triggers, RLS, grants, product units, duplicate indexes, recount writer and existing tests.
- [x] Executed read-only Staging SQL; no data changed.
- [ ] Phase 1+ application changes — not started in this read-only commit.
- [ ] Phase 6 time model — blocked for Owner decision as recorded above.
- [ ] Owner CLICK_OK — pending.

**Phase 0 result:** diagnosis complete and ready to commit. No application code or database state was changed.

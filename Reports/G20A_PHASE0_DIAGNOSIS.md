# G20-A — Phase 0 Diagnosis: Counting Tab Frozen Fields

**Date:** 2027-01-02  
**Branch:** `main` only  
**HEAD read:** `c3a8d3f57ba66a00da18e1046a08b1a151afc957`  
**Counter source blob:** `f5017f4cf52885ef8bac7fed09c233157249ec0e`  
**Staging:** `rawaea-staging` / `hfzznsiprnwkpayskzhu`  
**Scope:** read-only. No code, SQL write, fixture, or schema change in Phase 0.

## 1. Counting-tab disabled conditions — exact source

| File:line | Exact condition / effect | Becomes enabled when |
|---|---|---|
| `countflow.html:621` | `saveBtn.disabled = !allowed`; allowed = open session + active member + `app.counter.access` + not locally paused + `counterLocationScopeReady`. | All five predicates are true. |
| `:623` | `unknownItemOpenBtn.disabled = workflowBlocked || stage!==2 || product`. | Workflow is unblocked, scan stage is 2, and no product is already open. |
| `:624` | Branch, shelf, item, Fast Scan, location, unit, quantity, notes, +/- and evidence controls all receive `workflowBlocked`. | Session exists/open, member active, Counter app permission, not paused, and location scope ready. |
| `:630–631` | Pause / resume disabled if there is no session, terminal session, or inactive member. | Session is in planned/active/paused/review and member active. |
| `:743` | Save disabled if `count_report_device_queue` returns an error. | Queue acknowledgement RPC succeeds. |
| `:937` | Save disabled when presence preconditions fail: no member/project/session, session not active/paused, inactive member, or missing Counter app permission. | All presence preconditions are valid. |
| `:948` | Save disabled when live membership lookup finds no active membership. | Membership row exists and remains active. |
| `:1175` | Save explicitly re-enabled only for open session + active member + Counter permission + successful presence + ready scope + not locally paused. | Every listed condition is true. |
| `:1345` | Unknown-item button also requires scan stage 2 and no product/draft. | Workflow clear, stage 2, no product/draft. |
| `:1346` | Branch scan input disabled when workflow blocked or stage is not 0. | Workflow unblocked and stage 0. |
| `:1347–1348` | Shelf input/select disabled when workflow blocked or stage is not 1. | Workflow unblocked and stage 1. |
| `:1349` | Item input disabled when workflow blocked or stage is not 2. | Workflow unblocked and stage 2. |
| `:1350` | Branch/shelf/item Find and Camera buttons mirror the corresponding stage gates. | Workflow unblocked and button's matching stage active. |
| `:1362–1363` | Finish Shelf / Change Location disabled when workflow blocked or product/unknown draft is open. | Workflow unblocked; no unsaved product/draft. |
| `:1447` | Save disabled if assignment-scope RPC errors and no valid offline cache can be restored. | RPC succeeds or a valid verified cache is restored. |
| `:1450–1453` | Scope rejected if no assignment, `all_locations=true`, or assigned location-ID count is not exactly one; Save disabled and function returns false. | `has_assignments=true`, `all_locations=false`, exactly one valid `location_id`. |
| `:1458–1461` | Save disabled if the single assigned root cannot be loaded. | The assigned root exists and is readable. |
| `:1463–1465` | Save disabled unless root type is Store or Warehouse. | Root type is `store` or `warehouse`. |
| `:1495–1497` | Save disabled if descendant traversal does not complete within the bounded tree walk. | Descendant traversal completes. |
| `:1514–1516` | Save disabled if ancestor-chain verification does not complete. | Ancestor-chain traversal completes. |
| `:1526–1532` | If there is no selectable non-site leaf location, Save is disabled and `counterLocationScopeReady` remains false. | At least one assigned, selectable internal leaf exists. |
| `:1634` | Unit select disabled in Fast Scan, with one/no alternate unit, or when session/member/permission/pause gate fails. | Fast Scan off, multiple units, open session, active Counter and not paused. |
| `:1652` | Same unit-select gate is reapplied by Fast Scan UI. | Fast Scan off, valid item with multiple units, open/authorized/non-paused session. |
| `:1792` | Save disabled while direct count submission is in flight. | Submission finishes. |
| `:1803` | Save re-disabled unless open session + active member + Counter permission + not paused + ready scope. | All listed predicates are true. |
| `:1844` | Manual unknown-item Save disabled during its submission. | Submission finishes. |
| `:1860` | Manual unknown-item Save re-enabled after submission. | Always after the try/catch finishes; server validation still applies. |
| `:2140` | `saveCount()` returns immediately with an error if `counterLocationScopeReady=false`. | Scope becomes ready; otherwise it never reaches count save. |

**Initial markup:** shelf/item controls and their camera/find buttons start with the HTML `disabled` attribute at lines 254–259; JS stage logic at 1345–1350 is responsible for enabling them. Finish/Change start disabled at line 260.

**CSS equivalents:** line 9 styles `button:disabled` as unavailable; line 13 styles `.camera-toggle:disabled`; line 23 `.counter-scan-field.is-locked` only lowers opacity (it does not itself block pointer events). The actual interaction lock is the JS/HTML `disabled` property above. No counting-tab `pointer-events:none` rule was found.

## 2. `counterLocationScopeReady` — full decision path

It is a state variable, **not a function** (`countflow.html:451`).

- `counterHasSelectableInternalLocation()` (`:1316–1319`) is true only when `counterAssignedLocation` is a Store/Warehouse and `locations` contains a selectable non-site leaf.
- Cached recovery (`:1420–1430`) sets it from that helper.
- Live load (`:1432–1535`) resets it false; calls `count_get_assignment_scope`; requires exactly one non-null `count_assignments.location_id`; loads that row as a Store/Warehouse; traverses descendants and ancestors; requires at least one selectable leaf; only then sets it true at `:1532`.
- The location IDs come from `count_assignments.location_id` in `count_get_assignment_scope`. The session's geographic `branch_location_id` is only used to compute the RPC's `all_locations` flag; it is not returned as an assigned internal location ID.
- `updateCounterSaveState()` (`:618–624`) and `updateCounterScanSequenceUI()` (`:1342–1350`) include `!counterLocationScopeReady` in the global blocked condition. This is why the branch input itself stays disabled and the Counter cannot begin the fallback sequence.

## 3. Live Staging SQL — exact results

Counter identity verified: `countflow1@rawaea.com`, member `4b13d8a1-2f12-4d62-ac8a-d94ff524561a`, role `counter`, member status `active`.

**Session query**
```json
[{"id":"53f08400-4f28-4b46-b767-ebf04eeeb58d","name":"جرد يناير 2027 فرع السيوف شماعة","status":"planned","branch_location_id":"65457b2a-a5d5-4c41-90fa-358c21aaf2c1","site_location_id":null,"supervisor_member_id":"57168ee9-2af8-4e93-9862-be71aff5923c"}]
```

**Assignment query**
```json
[
 {"session_id":"53f08400-4f28-4b46-b767-ebf04eeeb58d","member_id":"4b13d8a1-2f12-4d62-ac8a-d94ff524561a","location_id":null,"status":"assigned"},
 {"session_id":"53f08400-4f28-4b46-b767-ebf04eeeb58d","member_id":"06f74391-d9ee-4e43-88bd-0fb677e2b08f","location_id":null,"status":"paused"}
]
```

**Children of the operation branch** (equivalent of the requested lookup; `count_locations` has no `branch_location_id` column, so children are queried by `parent_id`)
```json
[]
```

**All locations in the operation project**
```json
[
 {"id":"65457b2a-a5d5-4c41-90fa-358c21aaf2c1","name":"فرع السيوف شماعة","location_type":"branch","parent_id":null,"code":"CF-BRANCH-059F187B737442D4"},
 {"id":"e08cf309-1f19-4145-a0e2-b7fc386c7472","name":"السيوف شماعة - الاسكندرية","location_type":"branch","parent_id":null,"code":"CF-BRANCH-2BC34189023F4D00"}
]
```

**Authenticated Counter RPC scope (real JWT, read-only transaction)**
```json
[{"authenticated_user":"d85a1474-888d-4e4e-883b-abe245ba7d7a","counter_assignment_scope":{"location_ids":[],"all_locations":true,"has_assignments":true}}]
```

**NULL / EMPTY findings:** `site_location_id=NULL`; Counter's `count_assignments.location_id=NULL`; RPC returns empty `location_ids=[]`; the session branch is a geographic `branch` root, not a Store/Warehouse; it has zero child locations. `supervisor_member_id` is populated.

## 4. Residual `planned` gate — grep result

- `:977` — `COUNTER_OPEN_SESSION_STATES = new Set(['planned','active','paused','review'])`.
- `:978` — `counterSessionAllowsCounting(status)` returns membership in that set.
- `:979` — only `completed` and `cancelled` are terminal.
- `:749`, `:980`, `:1052–1061`, `:1071–1094`, `:1147–1150` render/label/sort planned operations; they do not block counting.
- No `planned` or `SESSION_NOT_ACTIVE` UI gate blocks the current Count tab. The operation being `planned` is permitted by the current state contract.

## 5. Auto-active trace

The live trigger is `count_entries_auto_activate_session_after_first_count`: AFTER INSERT on `count_entries`, WHEN `NEW.entry_kind='count'`. Its function updates the matching session from `planned` to `active`. Since the disabled fields / `saveCount()` readiness guard prevent the insert from being reached, the AFTER INSERT trigger does not fire and the session stays `planned`. Auto-active is present; no saved row means no activation.

## 6. Primary cause

**A — no internal counting root is assigned.** The Counter has an active operation assignment, but its `location_id` is NULL and the session's `site_location_id` is NULL. The RPC deliberately reports operation-wide scope (`all_locations=true`); the UI rejects that valid response because it only accepts one explicitly assigned Store/Warehouse root. The branch input lock (B) is a downstream effect of this fail-closed gate, not an independent primary cause. C is disproved.

## Quality & Delight Gate — Phase 0 diagnosis only

| dimension | 1–5 | evidence | before → after |
|---|---:|---|---|
| Functional | 4 | Exact root gate, live authenticated RPC scope and DB NULL/empty values identified. | Frozen 2 → diagnosis clarity 4 |
| Visual / UX | 2 | Branch, shelf and item controls visibly disabled by the same scope gate. | 2 → 2 |
| Delight | 1 | Assigned Counter cannot start the first item despite an open-state assignment. | 1 → 1 |
| Competitive | 2 | Assignment-first workflow stops before the first productive action. | 2 → 2 |

**Phase 0 conclusion:** confirmed primary cause A. Phase 1 may change only the Counter's handling of the already-authorized `all_locations=true` branch fallback. No schema change is required by this diagnosis. No implementation has been made in this phase.

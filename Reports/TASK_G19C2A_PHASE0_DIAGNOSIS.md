# G19C-2A — Phase 0 Diagnosis
**الحالة:** READ-ONLY DIAGNOSIS COMPLETE · Phase 0 commit only · no application or database writes
**Baseline main:** `23e473f439d11dbbb279d8e5d663eac2a8f8f18f`
**Staging:** `rawaea-staging` / `hfzznsiprnwkpayskzhu`
**Counter sample:** `countflow1@rawaea.com` · membership `4b13d8a1-2f12-4d62-ac8a-d94ff524561a` · session `53f08400-4f28-4b46-b767-ebf04eeeb58d` · assignment `d8bdfcc7-d364-49cd-a486-fbb0ee805e98`.

## 0A — Frozen fields: root-cause verdict

### Read-only Staging evidence
Query executed against `rawaea-staging`:

```sql
select m.id as member_id,m.project_id,m.role,m.status as member_status,
       a.id as assignment_id,a.status as assignment_status,a.location_id,
       s.id as session_id,s.name,s.status as session_status,
       s.branch_location_id,s.site_location_id,s.planned_start_at
from public.count_members m
join auth.users u on u.id=m.user_id
join public.count_assignments a on a.member_id=m.id and a.project_id=m.project_id
join public.count_sessions s on s.id=a.session_id and s.project_id=a.project_id
where lower(u.email)=lower('countflow1@rawaea.com')
  and a.status in ('assigned','active')
  and s.status in ('planned','active','paused','review');
```

Actual returned row:
- member `4b13d8a1-2f12-4d62-ac8a-d94ff524561a`, role `counter`, membership `active`.
- session `53f08400-4f28-4b46-b767-ebf04eeeb58d`, name `جرد يناير 2027 فرع السيوف شماعة`, status **`planned`**.
- assignment `d8bdfcc7-d364-49cd-a486-fbb0ee805e98`, status `assigned`, **`location_id=NULL`**.
- operation root: `branch_location_id=65457b2a-a5d5-4c41-90fa-358c21aaf2c1`; `site_location_id=NULL`.

Branch inventory query used a recursive CTE from that branch:

```sql
with recursive descendants as (
 select id,project_id,parent_id,location_type,code,name,sort_order,0 depth
 from public.count_locations
 where id='65457b2a-a5d5-4c41-90fa-358c21aaf2c1'
 union all
 select c.id,c.project_id,c.parent_id,c.location_type,c.code,c.name,c.sort_order,d.depth+1
 from public.count_locations c join descendants d on c.parent_id=d.id
 where c.project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
)
select count(*) filter(where depth>0) as internal_descendant_count,
       jsonb_agg(jsonb_build_object('id',id,'name',name,'type',location_type,'depth',depth)
                 order by depth,sort_order,name) as rows
from descendants;
```

Actual result: `internal_descendant_count=0`; only the geographic branch row `فرع السيوف شماعة` (type `branch`, depth 0) exists. There are no store, warehouse, floor, rack, shelf or bin descendants under this branch.

The authenticated Counter JWT readback of `count_get_assignment_scope('53f08400-4f28-4b46-b767-ebf04eeeb58d')` returned:
`{"has_assignments":true,"all_locations":true,"location_ids":[]}`.
An authenticated Counter SELECT on `count_locations` for the branch returned **0 rows**.

### Exact hypotheses
| hypothesis | verdict | evidence |
|---|---|---|
| Planned session is correctly locked | **CONFIRMED** | `countflow.html:1025-1038,1086-1091,1131-1144`: planned cards are disabled; open/activate both refuse planned; save remains disabled unless session is active. |
| No internal locations under the operation branch | **CONFIRMED** | recursive Staging query above: zero descendants; only branch root exists. |
| No location has been assigned to this counter | **CONFIRMED** | actual assignment row has `location_id=NULL`; authenticated scope RPC returns `all_locations=true`, empty `location_ids`. |
| Field event listeners are absent/broken | **RULED OUT as primary cause** | listeners are bound for branch, shelf, item, shelf select, scan/search and quantity: `countflow.html:2795-2817,2828-2837`. `updateCounterScanSequenceUI:1304-1327` intentionally disables fields when session is not active or the scan sequence is incomplete. |
| A separate visibility bug hides the explanation | **CONFIRMED** | `assignmentHint` is written by `loadLocations:1391-1458`, but its containing wrapper is `hidden aria-hidden=true` at `countflow.html:219-222`. This hides useful scope/empty-state guidance from the operator. |

**Phase 0A root cause:** three business-state causes coexist (planned session, no internal locations, no assigned location); the disabled fields are expected under those conditions. A fourth UI defect hides the location-scope explanation. Phase 1 must clarify each state without bypassing the start/authorization gates.

## 0B — Location-assignment mechanism: STOP condition check

Full `information_schema.columns` result for `public.count_assignments`:

| ordinal | column | type | nullable | default |
|---:|---|---|---|---|
| 1 | id | uuid | NO | gen_random_uuid() |
| 2 | session_id | uuid | NO | — |
| 3 | member_id | uuid | NO | — |
| 4 | **location_id** | **uuid** | **YES** | — |
| 5 | status | text | NO | 'assigned' |
| 6 | assigned_at | timestamptz | NO | now() |
| 7 | project_id | uuid | NO | — |

**Verdict: YES — an existing `count_assignments.location_id UUID NULL` field is available. The STOP condition does not apply. No column or table is needed.**

Actual FK/index evidence:
- `count_assignments_location_id_fkey`: `FOREIGN KEY (location_id) REFERENCES count_locations(id) ON DELETE SET NULL`.
- `count_assignments_session_member_location_uq`: unique `(session_id,member_id,location_id) NULLS NOT DISTINCT`.
- `count_assignments_location_idx`: btree on `location_id`.

Existing guard triggers on `count_assignments`:
- `count_assignments_no_overlapping_scope` → `counting_private.guard_count_assignment_no_overlap()`.
- `count_assignments_project_scope_guard` → `counting_private.set_count_assignment_project_id()`.
- Existing audit and realtime broadcast triggers remain enabled.

The project-scope guard rejects a non-null `location_id` outside `session_location_in_scope(session_id, location_id)`, and requires an operation root for NULL/all-operation assignments. The overlap guard serializes per-user assignment writes and rejects overlapping location scopes. These guards must remain in force.

### Who can assign today
- Supervisor Team has `assignLocation` and `assignableLocationsForSession()`: `Countflow-supervisor.html:981-1047`. The current selector offers “كل مواقع العملية” and currently lists store/warehouse/shelf/bin/rack descendants.
- For an existing active Counter, `assignTask` writes `location_id` via direct upsert: `Countflow-supervisor.html:2014-2045`.
- For a new/paused membership, a selected non-null location is explicitly rejected at `Countflow-supervisor.html:2047-2053`; the fallback `count_mission_team_add` route creates the broad/default assignment.
- Team roster displays the location scope but only exposes switch/remove, not a location-edit action: `Countflow-supervisor.html:1090-1097,1122-1146`.
- Parent Admin Operation Edit has a unified counter roster with switch/remove only: `countflow-admin.html:5076-5086`. Its add-member RPC `count_ensure_membership_and_assign_member` calls `count_assign_member_to_session`, which inserts `location_id=NULL`. Admin's cached assignment query also does not select `location_id`: `countflow-admin.html:3659,5271-5282`.
- Current `count_assignments_update` RLS delegates to `can_write_counter_assignment`; that helper accepts Owner/assigned Supervisor routes, but not the parent Admin `team.manage + operation.manage` route. Any shared Supervisor/Admin change-location action therefore needs a narrowly scoped existing-field RPC with explicit authorization; do not widen the table policy.

**Phase 2 is permitted using the existing field.** The implementation must assign only a store/warehouse root to the Counter. Counter must then choose rack/shelf/bin descendants beneath that root. Keep geographic `count_sessions.branch_location_id/site_location_id` separate from the internal assigned root and preserve the existing overlap/project/session guards.

## 0C — Counter tabs and transition evidence

The five primary destinations already exist: `Today`, `Counting`, `My Log`, `Completed`, `Account`: `countflow.html:324-329`.

| owner flow | current source | Phase 0 verdict |
|---|---|---|
| Today → select operation | click listener `2795` → `openAssignedSession:1086-1091` | **Partial**: active/paused/review can open; planned is deliberately disabled with only a transient toast and no visible coaching on the card. |
| open operation → Counting | `activateAssignedSession:1131-1150` calls `paintCounterTab('count')`, then loads assignment scope | **Implemented; activation remains gated** by active session, active membership, Counter permission, successful presence and valid location scope. |
| count → My Log | `saveCount:2083` inserts/queues entry and calls `loadHistory()`; `loadHistory:2633` → `loadMyLog(true)` | **Source transition exists**; real active-session save is unverified on the sampled fixture because it is planned and has no internal location. |
| Completed | `loadCompletedOperations:2101-2113` filters assignments status `done` and sessions status `completed` | **Read path exists**; completion lifecycle is external to Counter, as expected. Need regression proof with a completed fixture. |
| Account | `openCounterTab:981-987`, `renderCounterAccount:2193` | **Implemented profile/status screen**. Complaints/requests/reports remain outside this scope. |

## 0D — G19C-1 unknown flow and barcode edge case

- G19C-1 Counter dialog: `countflow.html:332-343`; save requires an active session and valid branch + internal shelf, then places an `unknown_count_entry` into the existing IndexedDB queue: `1766-1805`.
- Existing mocked Offline → Online → queue drain E2E: `tests/e2e/smoke.spec.ts:4343-4389`.
- Owner/Admin resolution and project-wide `base_quantity` aggregation E2E: `tests/e2e/smoke.spec.ts:5029-5145`; actual Staging Golden QA is retained in `tests/QA_G19C1_integrity_rollback.sql`.
- **Impact of current frozen state:** the unknown dialog is correctly inaccessible before the Supervisor starts the operation and before a shelf/bin is selected. With a scoped store assignment and a shelf/bin descendant, the existing dialog's preconditions can be satisfied; Phase 4 will prove that exact path.
- Empty name/unit edge: Staging query returned `active_barcoded_products_without_name=0` and `active_barcoded_products_without_unit=0` for the sampled project. Schema check `count_products_base_unit_nonblank` exists and `base_unit` is NOT NULL. Counter's product renderer already falls back through `name || sku || barcode || 'صنف بدون اسم'` (`countflow.html:674, activateCounterProduct)); no new schema/default is warranted. Phase 4 will add a mocked barcode + NULL name + valid base-unit E2E proof.

## 0E — M-10/current scope and RLS

- Supervisor's operation-root and descendant traversal: `Countflow-supervisor.html:978-1002`; current assignment dropdown renderer: `:1013-1047`.
- Counter calls `count_get_assignment_scope` and loads all locations only when the RPC says `all_locations`; explicit assignment roots load descendants and breadcrumb-only ancestors: `countflow.html:1387-1459`.
- `count_locations`, `count_assignments`, `count_sessions`, `count_entries` all have RLS enabled on Staging. Counter's `count_locations` SELECT is mediated by `counter_can_read_location(project_id,id)`.
- That helper allows Counter visibility only when session/assignment state is eligible; for a specific non-null assignment it restricts reads to that location's subtree plus breadcrumb ancestors. For a NULL assignment and operation root it exposes the operation subtree, but does not include a `planned` session. Actual Counter JWT SELECT returned zero location rows for the sample planned session.
- The intended distinction for G19C-2A is: **operation root = geographic branch; assignment.location_id = internal store/warehouse root; Counter's writable scope = that root's internal descendants.** Do not conflate the branch root with the Counter's assigned store.

## Phase 0 decision

**PASS — field exists; proceed.** No schema change and no database write occurred in Phase 0. Phase 1 will surface actionable planned/no-location/unassigned guidance without relaxing the lifecycle gate. Phase 2 will reuse `count_assignments.location_id` and existing trigger guards; no new table or column. Tabs flow is mostly wired and will receive transition tests rather than a redesign. Unknown-item UI and Owner resolution remain intact; verify them under the new location scope in Phase 4.

## UNKNOWN / limitations
1. Live sample has no internal location rows and session is planned; therefore a genuine counted entry cannot be created on this sample without first provisioning internal locations and starting the operation via the authorized Supervisor.
2. Browser extension could not read the connected Admin page due missing host permission in this turn. This Phase 0 relies on direct source + Staging SQL + existing E2E evidence, not a claim of live UI acceptance.
3. Owner G19C-1 CLICK_OK remains deferred as explicitly approved; merge it with this task's final Owner checklist.

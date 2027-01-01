# G19C-2A-FIX — Phase 1 Read-only Diagnosis

**Date:** 2027-01-01 · **Branch:** `main` · **Staging:** `rawaea-staging`  
**P0 constitution commit:** `2fcff0bed952d23c4b1cdf2585413619863b57db`  
**Scope:** Source + catalog/RPC/RLS inspection only. No application or database writes in Phase 1.

## 1. Where planned is blocked

| Layer | Evidence | Actual condition |
|---|---|---|
| Counter control state | `countflow.html:620,624` | `workflowBlocked` and `beforeStart` lock controls when session is not active / planned. |
| Today card | `countflow.html:1037,1046–1047,1058` | Planned shows «المشرف لم يبدأ العملية بعد» and disabled action. |
| Open session | `countflow.html:1099–1101,1142–1144,1151–1154` | planned is rejected before workbench; only active/paused/review are opened. |
| Scan/save | `countflow.html:1328,1781,1815,1877,1972,2055,2110,2142,2146` | scanner, smart search, unknown capture and known save use active-only conditions. |
| Queue/presence | `countflow.html:777,840,852–855,923–925` | planned queue sync exits; server queue sends only for active; presence accepts only active/paused. |
| RPC | `public.count_record_entry(uuid,uuid,uuid,numeric,text,uuid,text,text,text)` | `IF v_session.status<>'active' THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE'; END IF;` before new insert. |
| RLS helper | `counting_private.can_insert_count_entry(...)` | `EXISTS (SELECT 1 FROM public.count_sessions s WHERE s.id=p_session_id AND s.project_id=p_project_id AND s.status='active')`. |
| RLS policy | `public.count_entries_insert` | `WITH CHECK counting_private.can_insert_count_entry(..., counted_at, ...)`; no independent status check in policy itself. |

**Security boundary:** do not broaden the policy or remove assignment/location, member/account, permission, quantity, idempotency, unit/product, device, and timestamp freshness checks. Phase 2 should alter only the helper's allowed session-state predicate and the RPC gate.

## 2. Where active is set today

- Admin operation table has a planned-only «بدء» action at `countflow-admin.html:3290`; workflow details expose «بدء الجرد» at `:3396`.
- `runSessionAction` maps start → `active` and calls `db.rpc('count_transition_session', {p_session_id, p_target_status: target})` at `:3461`.
- Staging definition of `public.count_transition_session(uuid,text)`: locks the session `FOR UPDATE`, requires `operation.manage`, then `UPDATE public.count_sessions SET status=p_target_status ... RETURNING *`.
- Existing `count_sessions_lifecycle_guard` server trigger enforces planned→active and stamps `started_at=coalesce(old.started_at,now())`; `count_sessions_touch_updated_at` maintains `updated_at`.
- `count_approve_reconciliation` transitions paused→review after the latest reconciliation is approved. It is not the planned start path.
- Supervisor reads current KPI through `count_session_kpis` (e.g. `Countflow-supervisor.html:806,1202`) and member counts through `count_operation_member_kpis` (`:1610`); no Supervisor start RPC call was found in the scanned source.

## 3. Timestamp and current KPI use

Staging `information_schema.columns` confirms:

| table | column | type | nullable | default |
|---|---|---|---|---|
| `public.count_entries` | `counted_at` (ordinal 12/26) | `timestamp with time zone` (`timestamptz`) | NO | `now()` |
| `public.count_sessions` | `started_at` | `timestamptz` | YES | none |
| `public.count_sessions` | `closed_at` | `timestamptz` | YES | none |
| `public.count_sessions` | `updated_at` | `timestamptz` | NO | `now()` |

Existing usage:
- `public.count_operation_member_kpis` groups entries by member and returns event/product/location counts plus `max(counted_at) AS last_counted_at`.
- `public.count_session_kpis` derives `events_last_minute`, `events_today`, and `last_entry_at`.
- Supervisor reads `count_entries.counted_at` for operation monitoring at `Countflow-supervisor.html:1598`.
- Admin's Operation Team KPI displays total scan events and last activity at `countflow-admin.html:4304–4317`.
- No existing per-member entries/hour, median/average item interval, active-duration sum, or idle-gap count/seconds was found in the inspected RPCs/UI.

**Timestamp interpretation:** online RPC inserts use the DB default. The current offline queue deliberately sets a fresh `counted_at:new Date().toISOString()` at sync time (`countflow.html:800,823`) because the insert RLS helper enforces a five-minute freshness window. Therefore these derived KPIs measure server-recorded entry cadence; offline work is timestamped when synchronized, not the original offline scan time.

## 4. Other active-only assumptions found

- `countflow.html:522` labels every non-active session as paused; `:749,954–956` clears expected balance and chooses a fallback label when status is not active.
- `:631–632,686–687` device-local pause/resume controls require active.
- `:1620,1638` location selectors are disabled unless active.
- `:1677` expected-balance lookup is active-only (display/expected-value path).
- `:2622,2650` correction actions remain active-only; this task's normal count-entry permission does not imply bypassing correction workflow controls.
- `:2710,2724,2743,2786` refresh, post-refresh save state, scan overlay, and camera are active-only.
- Unit test `tests/unit/countflow-quality.test.mjs:302,344` and Browser E2E `tests/e2e/smoke.spec.ts:3660–3679,3767–3833,3932` explicitly protect the previous planned lock; these assertions must be replaced, not deleted without positive-path coverage.

## 5. Phase 1 Quality & Delight Card

| dimension | 1–5 | evidence | before → after |
|---|---:|---|---|
| Functional | 2/5 | Current UI/RPC/RLS helper require active; read-only diagnosis complete, implementation is P2. | 2 → 2 |
| Visual / UX | 2/5 | Manager-blocked planned copy + disabled Today action; P2 replaces this with assigned-ready copy/action. | 2 → 2 |
| Delight / الإبهار | 1/5 | The assigned Counter cannot perform first scan without a manager action; proven at UI/RPC gates above. | 1 → 1 |
| Competitive vs Linear/Vercel/Notion | 2/5 | One avoidable activation step remains; P2/P4 will remove the workflow and KPI visibility gap. | 2 → 2 |

**Phase status:** DONE — diagnosis only. No code or staging data was changed in this phase.  
**Next:** Phase 2 removes active-only restrictions for standard count entry while preserving terminal, assignment, location, account, and permission guards.


## Resolution follow-up — final state (2027-01-01)

The active-only gates documented above were findings at diagnosis time. They are not the current implementation:
- Planned is open for ordinary known/unknown count, recount, and My Log correction, provided the Counter retains active membership/account, count permission, device and assigned internal location scope.
- Location read, count-entry readback and insert helpers now agree on the planned/active/paused/review set; terminal states remain blocked.
- First count auto-activates planned once. Repeated counts do not retrigger; paused/review counts do not auto-resume.
- Quality #2023 and Counter #1264 both pass on `e6f06b54`; Golden QA PASS and residual groups 0.
- Time-derived metrics and the offline sync-time caveat are recorded in `G19C2AFIX_PHASE4_TIME_KPIS.md`.

This addendum supersedes the historical “other active-only assumptions” only for the ordinary count/recount/correction surfaces in G19C-2A-FIX; it does not assert that unrelated workflows are enabled.

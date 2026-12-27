# LVE-849 Phase 1 — Session Supervisor Link

**Status:** APPLIED / VERIFIED (Phase 1 only)  
**Date:** 15 December 2026  
**Database:** `rawaea-staging`  
**Migration version:** `20261215181450`  
**Migration name:** `countflow_supervisor_session_link_phase1`  
**Source file:** `database/migrations/20261215181450_countflow_supervisor_session_link_phase1.sql`

## Implemented

- Added nullable `count_sessions.supervisor_member_id uuid` with FK to `count_members(id) ON DELETE SET NULL` and a partial index on `(supervisor_member_id, project_id)`.
- Added `counting_private.guard_session_supervisor_member()` trigger validation for membership existence, same-project membership, active membership/account, built-in Supervisor role, required Supervisor permissions, and non-Owner actor.
- Added `counting_private.is_assigned_session_supervisor(uuid)` private helper, authenticated-only.
- Added `public.count_set_session_supervisor(uuid,uuid)` assignment/clear RPC. It requires authentication and either platform Owner or a genuine non-Supervisor Admin with `app.admin.access`, `team.manage`, and `operation.manage`. Supervisor app access alone is explicitly rejected.
- Replaced `counting_private.can_read_count_session(uuid)` so Supervisor access requires the explicit operation link. Non-Supervisor Admin/Monitor/Counter and Owner paths remain independent.
- Replaced `count_sessions_update` policy so a Supervisor cannot directly modify operation state or lifecycle.
- Left `count_assignments`, `count_session_teams`, their triggers, and Counter RPCs unchanged.

## Verification evidence

| Check | Result |
|---|---:|
| Migration history version | `20261215181450` present |
| `count_sessions.supervisor_member_id` | Present, uuid |
| Foreign key | `count_sessions_supervisor_member_id_fkey` present |
| Partial index | `count_sessions_supervisor_member_idx` present |
| Validation trigger | `count_sessions_supervisor_member_guard` present |
| Assignment RPC | Present; authenticated EXECUTE true; anon false |
| Supervisor helper | Present; authenticated EXECUTE true; anon false |
| Active same-project Supervisor assignment | Accepted in rollback-only QA fixture |
| Counter membership assigned as Supervisor | Rejected: `SESSION_SUPERVISOR_ROLE_NOT_ELIGIBLE` |
| Unauthenticated assignment RPC | Rejected: `AUTHENTICATION_REQUIRED` |
| QA session rows after rollback | 0 |
| Counter assignments after test | 0 |
| Count entries after test | 1 (unchanged) |

The test raised a deliberate rollback sentinel inside a PL/pgSQL subtransaction. This rolled back the test session, its audit rows, and Realtime side effects. No persistent QA data was left.

## Scope limitations

This does **not** close LVE-849. The current operational database session still has `supervisor_member_id=NULL`; no real Supervisor was assigned. RLS for count entries/balances/presence/devices/locations/teams/unknown intakes/alerts/media, RPC write/approval gates, Realtime topic and broadcast filtering, Storage media/export policies, and the Admin/Supervisor UI updates remain open. The live system Supervisor role still contains legacy broad permissions; no Owner-only role mutation was attempted.

## Next step

Phase 2: close every project-wide data/RPC/Realtime/Storage route using the new session supervisor link. Then implement separate Admin supervisor selection and Supervisor session-only UI. Full workflow acceptance remains deferred until Monitor is complete.

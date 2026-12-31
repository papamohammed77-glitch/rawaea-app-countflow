# G19C-2A RESUME — Position and CI Verification

**Verified on:** 2027-01-01 · **Branch:** main only · **Starting HEAD:** `6e12648273f32a940cca4a99cfc346b77a46f4b0`

## Position
- Recovery decision remains **RESUME**. No rollback and no code/test changes were made in this phase.
- Phase 0 diagnosis remains committed at `1815b22ac18c961d90c61f1862cd5a2aadaebe2e`.
- Phase 0B remains **NOT BLOCKED**: Staging `information_schema.columns` confirms `public.count_assignments.location_id uuid NULL` (ordinal 4 of 7).
- Phase 1 code remains as recovered: visible `planned` coaching, empty-scope guidance, and `counterLocationScopeReady` gating. The timing review found an intermediate `saveBtn.disabled` assignment in `activateAssignedSession` that can temporarily ignore the returned location-scope result; Phase 1 will close that narrow UI-state gap without changing the `planned` gate.

## CI on the recovery docs HEAD
| Workflow | Run | Head SHA | Result | Browser E2E |
|---|---:|---|---|---:|
| CountFlow quality gate | #1974 / `53051885406` | `1c4d1c6741d15d8b05802687e1a743f7d01be20b` | **CANCELLED** — Chromium step cancelled after the subsequent documentation push started a newer run; no failing test recorded. | Not completed |
| CountFlow quality gate | #1976 / `53052642379` | `6e12648273f32a940cca4a99cfc346b77a46f4b0` | **SUCCESS** — source/type/build checks and public production Browser E2E completed. | 89 passed / 6 skipped |
| CountFlow Counter Quality | #1217 / `53052642417` | `6e12648273f32a940cca4a99cfc346b77a46f4b0` | **SUCCESS** — Unit/Source checks and Counter Browser E2E completed. | 88 passed / 7 skipped |

The successful workflows ran against the current recovery documentation HEAD. This does not certify any G19C-2A location-assignment implementation; no such implementation was present on that HEAD.

## Database contract re-read (rawaea-staging)
`public.count_assignments` — exact relevant schema excerpt:

| ordinal | column | data_type | nullable |
|---:|---|---|---|
| 1 | id | uuid | NO |
| 2 | session_id | uuid | NO |
| 3 | member_id | uuid | NO |
| 4 | **location_id** | **uuid** | **YES** |
| 5 | status | text | NO |
| 6 | assigned_at | timestamp with time zone | NO |
| 7 | project_id | uuid | NO |

Existing guards remain:
- `count_assignments_project_scope_guard` validates session/member/project and calls `session_location_in_scope`.
- `count_assignments_no_overlapping_scope` serializes by Auth identity and preserves same-operation overlap plus cross-operation Counter/Supervisor/Recount exclusion.
- Existing audit and realtime triggers remain enabled.
- RLS INSERT/UPDATE continues using `counting_private.can_write_counter_assignment`; no policy broadening is authorized.

## Phase 2 implementation boundary
- The selected assigned root must be an internal `store` or `warehouse` under `coalesce(site_location_id, branch_location_id)`; geographic branch is never an assignable internal root.
- Counter receives only the assigned root and its descendants; it chooses its own Shelf/Rack/Bin within that subtree.
- Existing atomic membership/assignment and C2 guards must be preserved; a narrow RPC is preferred over changing table policies.
- Existing Staging inventory reports only `branch` and `store` location types. The sampled January session remains planned, with an assigned Counter row at `location_id=NULL`; no production fixture will be created as part of this position phase.

## Phase 0 exit
**DONE.** Read-only verification is complete. Phase 1 must correct the intermediate save-button state before Phase 2. No database writes, QA rows, schema changes, or app/test edits were performed in this phase.

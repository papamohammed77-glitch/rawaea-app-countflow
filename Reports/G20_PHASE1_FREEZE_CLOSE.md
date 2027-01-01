# G20 — Phase 1: Freeze Gate Closeout

**Date:** 2027-01-01  
**Branch:** `main` only  
**Phase 0 diagnosis commit:** `b8db70457b1d768874a1d88e76dbb1e743f5cbd6`  
**Counter source:** `countflow.html` blob `1922ca5b3d1701fb2ba2275b9ee7afa9cecb9e41`  
**Phase result:** **PASS — no application change required; existing G19 fix is retained.**

## Finding and decision

The alleged freeze in the current Staging sample is not a residual `planned` UI gate and is not a circular `counterLocationScopeReady` dependency.

The Staging operation is `planned`, but its assigned Counter rows have `count_assignments.location_id = NULL` (`all_locations = true`) and its project has no internal Store/Warehouse descendants. The current product contract requires one internal Store/Warehouse root and a terminal rack/shelf/bin. The existing UI refuses to reinterpret a geographic branch or an all-location assignment as the Counter's assigned internal location.

**No gate was removed.** Doing so would widen location scope and could allow counting outside the Supervisor/Admin assignment. Correct resolution for this fixture is to create/assign one internal Store/Warehouse tree using the existing authorized assignment flow. No data was modified.

## Verified implementation already on main

| Requirement | Evidence | Result |
|---|---|---|
| Planned is countable once assigned | `COUNTER_OPEN_SESSION_STATES` and `counterSessionAllowsCounting` at `countflow.html:964-965` | PASS |
| Assigned internal root scope is required | `loadLocations()` at `:1419-1522`; exact single root, Store/Warehouse, full descendant tree, terminal leaf | PASS |
| Missing root/descendants have a visible reason and fix path | `:1423-1440`, `:1445-1484`, `:1513-1517`; user is told to request Supervisor/Admin assignment or location creation | PASS |
| Stage enables branch → shelf → item fields | `updateCounterScanSequenceUI()` at `:1322-1350` | PASS |
| Save becomes enabled only after complete assignment/scope | `updateCounterSaveState()` at `:618-624`; save rechecks location/product/sequence at `:2147+` | PASS |
| First count auto-activates planned session | DB trigger `count_entries_auto_activate_session_after_first_count`; G19C-2A-FIX M-26 | PASS |

## Existing regression proof reused (no duplicate tests)

The existing G19C-2A E2E at `tests/e2e/smoke.spec.ts:8194+`:
1. Opens a Counter-assigned planned session.
2. Confirms the Counter workbench opens and `#saveBtn` is enabled.
3. Selects the assigned internal site and terminal shelf.
4. Scans/searches an item, enters quantity and saves.
5. Confirms `planned → active` happens once; a second entry does not create another transition.
6. Pauses/resumes the local draft without changing server session status.

G19C-2A-FIX Golden QA also proves the planned-session assigned-tree read and count RPC path inside `BEGIN/ROLLBACK`, with zero residual QA rows. The same main app/test blobs and existing two CI workflows are preserved.

## Staging limitation — not hidden

The current live Staging sample cannot prove a real logged-in Counter UI flow because its project has no internal Store/Warehouse descendants and no products. It is not valid to claim a real-device CLICK_OK from mocked E2E or SQL-only fixture evidence. The guidance path is visible; the underlying operational data still needs authorized setup.

## Phase 1 Quality & Delight Gate

| Dimension | Score | Evidence | Before → after |
|---|---:|---|---|
| Functional | 4/5 | G19C planned-open + first-count E2E and Golden QA retained; no unsafe scope bypass added. | Unverified freeze hypothesis → confirmed data-contract cause. |
| Visual / UX | 4/5 | Explicit assignment/root/leaf guidance and stage-specific field enablement already present. | Unclear disabled state → visible reason + authorized fix path. |
| Delight | 3/5 · 🔴 DEFERRED | Cashier-speed scan feedback belongs to Phase 2, not a location-gate patch. | No claim of improvement in this no-code phase. |
| Competitive vs Linear/Vercel/Notion | 3/5 · 🔴 DEFERRED | No performance benchmark added by Phase 1. | Deferred to measured scan-first + UX evidence. |

## Changes

- Application files changed: **0**
- Database writes/migrations/RLS/GRANTs changed: **0**
- New QA fixtures or rows: **0**
- Existing G19 fixes repeated: **0**
- Reason: the only reproducible Staging blocker is missing/invalid assigned internal-location data; the app's fail-closed behavior is correct.

**Phase 1:** PASS as a verified no-op closeout. Proceed to Phase 2 without changing the location gate.

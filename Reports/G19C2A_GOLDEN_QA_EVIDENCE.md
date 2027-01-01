# G19C-2A — Golden QA and Regression Gate Evidence

**Date:** 2027-01-01  
**Branch:** `main`  
**App/test HEAD verified:** `6391573a4fef6e8b299a9275c739b677fe72fd37`  
**Staging:** `rawaea-staging`

## Golden QA artifact and result

- Executable rollback fixture: `tests/QA_G19C2A_counter_location_assignment_rollback.sql`.
- Result: **PASS**. The complete script executed inside `BEGIN` and ended with `ROLLBACK`.
- Post-rollback marker sweep: **43 / 43 public `count_*` tables returned residual_rows = 0**.
- The original sample operation returned to `planned`, and its original Counter assignment remained `location_id = NULL`.
- The paused Counter membership returned to `active` while its pre-existing assignment remained `paused`.
- The new-account fixture returned to its original active Auditor default role and no project membership.
- No QA location, product, count entry, assignment, membership, or session mutation remained.

## Scenarios proven inside the transaction

1. An assigned Supervisor reads operation-internal `store` / `warehouse` roots and assigns an already-active Counter to a Store.
2. A Counter with a paused project membership and paused assignment is reactivated through the existing `count_rotate_session_member` lifecycle and receives its selected Store scope.
3. A new active platform account with no project membership receives a Counter membership and assignment through the existing atomic membership RPC. The fixture changes its default role only inside the transaction, using `service_role`; all application assignment calls then run as `authenticated`.
4. Owner/Admin changes the first Counter from a Store root to a Warehouse root using the same guarded location RPC.
5. The Counter assignment-scope RPC returns exactly the assigned Warehouse root. RLS exposes that root and its assigned Bin only; the previous Store and the unassigned Store subtree are not visible.
6. A known count of 3 base units and an unknown count of 2 base units are recorded within the assigned subtree. Owner resolution links the unknown row to the known project product. Aggregation returns **5 base units over 2 entries**.

## Database and security readback

- `public.count_assignments.location_id`: ordinal 4, `uuid`, nullable; the table remains at 7 columns.
- Applied migration ledger contains `20261231231840 / countflow_g19c2a_counter_location_assignment_v1`.
- Four assignment triggers remain installed, including project/location scope and overlap serialization guards.
- Existing `count_assignments` SELECT / INSERT / UPDATE / DELETE policies are unchanged. No RLS policy was added or broadened.
- Internal implementation functions are `SECURITY DEFINER` with empty `search_path`; public wrappers are `SECURITY INVOKER`. `authenticated` has EXECUTE; `anon` does not.
- The migration creates functions only. No table, column, index, or data-model change was made.

## CI — both required workflows SUCCESS

Both workflows ran on the same app/test HEAD above, including the complete Browser E2E step.

| Workflow | Run | Result | Browser E2E |
|---|---:|---|---:|
| CountFlow quality gate | #1998 / `53059365843` | **SUCCESS** | **92 passed / 6 skipped / 0 failed** |
| CountFlow Counter Quality | #1239 / `53059365682` | **SUCCESS** | **91 passed / 7 skipped / 0 failed** |

Both workflows also completed their Unit / Source checks successfully. Quality Gate additionally passed Edge Function type-check, application script validation, streaming XLSX validation, Pages build validation, and Playwright discovery.

## Regression interpretation

- The new G19C-2A Supervisor assignment, Counter root-scope, empty-internal-location, activation timing, integrated tabs, and null-name barcode Browser cases all passed.
- G19C-1 description-only unknown capture / offline IndexedDB sync and Owner unknown-resolution / aggregate-total Browser and Unit cases passed.
- M-01 → M-22 source, Unit, and Browser regression gates passed in the two workflows. M-01 → M-22 definitions remain unchanged.
- Seven / six CI skips are inherited environment-gated or intentionally skipped cases; they are not failures. Live authenticated Counter credentials are not configured in these Browser workflows, so real-user visual acceptance remains the Owner CLICK_OK step.

**Phase 5 exit:** **PASS** — Golden QA rolled back cleanly, residuals are zero, regression checks passed, and both required CI workflows are SUCCESS.

# G19C-2A-FIX — Phase 2: Remove the Counter Start Gate

**Date:** 2027-01-01 · **Branch:** `main` · **Staging:** `rawaea-staging`

## Delivered
- Planned assigned operation card now has an enabled «ابدأ العد مباشرة» action and says that assignment makes the operation ready.
- Workbench activation accepts planned, active, paused and review. Completed/cancelled are refused with explicit Arabic terminal messages.
- Scan sequence, item resolver, known and unknown item entry, camera, queue sync, and save-control state use the shared four-state allowlist.
- Device-local pause/resume remains available for all open states. Manager-controlled lifecycle remains separate; recount and My Log correction APIs now use the same four-state allowlist.
- Session assignment and internal Store/Warehouse subtree checks remain required. No global location bypass.

## Database
Migration: `20270101004626_countflow_g19c2afix_remove_start_gate` (applied to Staging).
- `public.count_record_entry`: allows planned/active/paused/review; completed/cancelled rejected.
- `counting_private.can_insert_count_entry`: same four-state predicate.
- `public.count_entries_insert` remains unchanged and still calls the helper.
- Membership/account/project permission, device ID, product and unit validity, location assignment, idempotency, quantity bounds, and five-minute counted_at freshness checks remain intact.
- No table, column, policy or schema shape added.

## Tests
- Unit source contracts rewritten to assert planned is open, not merely visible.
- Playwright E2E now opens a planned assigned operation, checks the Counter workbench and save CTA, and confirms no presence/start RPC is required.
- G19B future/overdue cards stay actionable; integrated G19C-2A regression opens planned first, then completes existing active known-count flow.
- Full dual CI verification is scheduled at Phase 5 so every final app/test commit shares a passing HEAD.

## Phase 2 Quality & Delight Card

| dimension | 1–5 | evidence | before → after |
|---|---:|---|---|
| Functional | 4/5 | Staging function definitions + unit contract + Browser E2E scenario; terminal statuses still denied server-side. | 2 → 4 |
| Visual / UX | 4/5 | Enabled planned CTA replaces manager-blocked card copy; same compact Today card layout. | 2 → 4 |
| Delight / الإبهار | 4/5 | One action removed; assignment itself is the ready signal. | 1 → 4 |
| Competitive vs Linear/Vercel/Notion | 4/5 | Removes unnecessary activation coordination; time/KPI depth follows in P4. | 2 → 4 |

**Phase status:** implementation/source test contracts updated; live browser and dual CI proof deferred to P5 regression gate.


## Validation correction — 2027-01-01

The first post-commit CI attempt (#2001 Quality, #1242 Counter) stopped before Browser E2E because the replacement unit tests contained over-escaped regex literals. This was a test-source syntax error, not an application runtime result. The affected four planned-state contract tests have been rewritten using literal source assertions to remove the parser ambiguity. P2 remains open until both CI workflows run E2E successfully.


## Unknown-entry path parity — 2027-01-01

The full path audit found a second valid count flow: `count_record_unknown_entry` is protected by `counting_private.guard_unknown_count_entry_scope`. Both previously required `active` even after the known-item RPC changed. Staging migration `20270101005933_countflow_g19c2afix_unknown_entry_start_gate` changes only these verified state predicates to planned/active/paused/review; project, membership, account, permission, branch/shelf, location assignment and unknown marker checks remain. No table/column or RLS policy changed. Migration source and unit assertions are included in this commit; final P2 CI remains pending.



## Final closure — P2 certified in G19C-2A-FIX (2027-01-01)

The remaining post-implementation read barriers were identified and closed:
- `counter_can_read_location` now permits planned only for the same active member/account, count permission, session scope and assigned Store/Warehouse subtree.
- `member_can_read_location_assignment` and `can_read_count_entry` now permit the planned INSERT RETURNING/readback path without exposing unassigned locations or other members' entries.
- `record_recount_entry` and both `count_record_correction_entry` overloads accept planned/active/paused/review and explicitly reject completed/cancelled. My Log controls use the shared Counter open-state predicate; local pause still blocks local edit/correction.
- Four follow-up SQL sources are on main: `20270101012800_countflow_g19c2afix_counter_location_read_planned.sql`, `20270101013000_countflow_g19c2afix_counter_entry_read_planned.sql`, `20270101013400_countflow_g19c2afix_recount_open_states.sql`, `20270101013600_countflow_g19c2afix_correction_open_states.sql`. Their Staging migrations are registered as applied.
- Golden QA exercises the planned location read, first unknown entry, known entry, pause/paused entry/resume and terminal guards; ROLLBACK residuals are zero.
- Quality #2023: 408 Unit PASS, 95 Browser PASS / 6 SKIP. Counter #1264: 408 Unit PASS, 94 Browser PASS / 7 SKIP. Both SUCCESS at `e6f06b54`.

**Final status:** P2 implementation and certification DONE. The earlier interim statements that dual CI was pending are historical and superseded by this closure addendum.

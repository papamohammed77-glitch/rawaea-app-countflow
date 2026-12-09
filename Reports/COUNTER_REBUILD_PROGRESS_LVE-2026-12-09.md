# CountFlow Counter Rebuild — Progress Record
**Date:** 2026-12-09
**Status:** IN_PROGRESS — not a final acceptance report.
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`
**Branch:** `main`
**HEAD when recorded:** `297f2bd616a1a84475afbf050db8315be77e9872`

## Scope
Rebuild the counter application (`countflow.html`) only. The admin app, supervisor app, database schema and unrelated modules are outside this task.

## Confirmed work
1. My Log now has a member-scoped aggregate loader using `count_get_counter_my_log`, instead of rendering each count entry as a separate result row.
2. Cards are grouped by product and location, with a duplicate visual state when the same product exists at multiple locations.
3. Detail actions stage new count events or correction events. Bulk replacement and card deletion route to `count_record_correction_entry`; regular additions route through the existing count-entry RPC.
4. Device queue events are timestamped and correction metadata is included in the queue digest. FIFO ordering preserves the intended application sequence.
5. The old current-session cart renderer was removed while completed-operation history continues to use its separate existing read RPCs.
6. Database inspection confirmed the aggregate and correction RPCs already exist. No new table, RPC, migration or schema change was applied.

## Quality status
- Phase 1: implementation largely present; acceptance blocked by incomplete Unit/Playwright verification.
- Phase 2: incomplete. Unified barcode and the site → shelf → item guard need DOM/runtime verification. An earlier change exposed defects in the old control references and barcode database-column naming; these must be closed before acceptance.
- Phase 3: not accepted.
- Phase 4: not accepted.

## Current CI observations
- CountFlow Counter Quality — run 48418882572; SHA 297f2bd616a1a84475afbf050db8315be77e9872; status completed; conclusion failure; https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/48418882572
- CountFlow quality gate — run 48418882362; SHA 297f2bd616a1a84475afbf050db8315be77e9872; status completed; conclusion failure; https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/48418882362
- CountFlow quality gate — run 48418607387; SHA ec78829fbf1aec673cb9c76ad5788a8b491087ec; status completed; conclusion failure; https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/48418607387
- CountFlow Counter Quality — run 48418607369; SHA ec78829fbf1aec673cb9c76ad5788a8b491087ec; status completed; conclusion failure; https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/48418607369
- CountFlow quality gate — run 48418537030; SHA 818a6156ef909490a3338db45c6c91679a75d1ac; status completed; conclusion failure; https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/48418537030
- CountFlow Counter Quality — run 48418536935; SHA 818a6156ef909490a3338db45c6c91679a75d1ac; status completed; conclusion failure; https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/48418536935
- CountFlow quality gate — run 48417899923; SHA 15572f6720be7e6e4cf4982ba7ee1e5458c5b9fc; status completed; conclusion failure; https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/48417899923
- CountFlow Counter Quality — run 48417899537; SHA 15572f6720be7e6e4cf4982ba7ee1e5458c5b9fc; status completed; conclusion failure; https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/48417899537
- CountFlow Counter Quality — run 48416519748; SHA 742b9f37f97e2ee89406f6a1da47667539c61c2b; status completed; conclusion failure; https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/48416519748
- CountFlow quality gate — run 48416519648; SHA 742b9f37f97e2ee89406f6a1da47667539c61c2b; status completed; conclusion failure; https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/48416519648
- CountFlow Counter Quality — run 48415979352; SHA 6cdd264b31eb01669030919fa98cfc39967137f4; status completed; conclusion failure; https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/48415979352
- CountFlow quality gate — run 48415979334; SHA 6cdd264b31eb01669030919fa98cfc39967137f4; status completed; conclusion failure; https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/48415979334

## Invariants
- No direct UPDATE or DELETE was added for `count_entries`.
- No database migrations or schema changes were applied.
- No permanent QA rows were inserted into Supabase.
- Only `main` was used; no additional branch was created.
- Do not mark this work COMPLETED until all phase gates and E2E checks pass.

## Next action
Finish DOM and JavaScript contract verification for the unified barcode field, the assigned-site/shelf hierarchy and fixed base-unit scan mode. Update local Playwright fixtures to include a parent site and assigned shelves, then rerun all Unit and Playwright workflows. Only after green CI should Phase 3 and Phase 4 proceed.

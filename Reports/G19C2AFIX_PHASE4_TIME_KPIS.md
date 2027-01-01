# G19C-2A-FIX — Phase 4: Derived Counter Time KPIs

**Date:** 2027-01-01 · **Staging:** rawaea-staging · **Schema:** no new table/column

## Derivation
Migration `20270101012500_countflow_g19c2afix_time_kpis` adds read-only STABLE SECURITY INVOKER function `public.count_operation_member_time_kpis(uuid)`.
- Source is only `count_entries.counted_at`, grouped per session + member; entry_kind=count only.
- First/last counted_at per member/session.
- Inter-entry gaps 0–300 seconds contribute to active duration; gaps >300 seconds contribute to idle-gap count + idle seconds.
- Entries/hour = count / sum of productive inter-entry seconds.
- Average and median item time are average/median productive inter-entry gaps, not stopwatch handling times.
- Zero productive interval gives NULL rate/avg/median; active duration and idle values return zero.
- Function reuses `count_operation_member_kpis(p_session_id)` as the authorization/member-scope source and remains SECURITY INVOKER. No RLS/policy changes.
- Offline entries receive counted_at at sync under the existing five-minute freshness policy; offline sync delay can therefore affect the derived cadence.

## UI
- Supervisor's operation-member KPI section calls the time function and adds a compact read-only table: entries/hour, avg/median seconds per item, active duration, idle gaps/time.
- Admin's operation-detail member KPI section calls the same function and renders the same metrics.
- No editing, manual time entry or new permissions are added.

## Phase 4 Quality & Delight Card

| dimension | 1–5 | evidence | before → after |
|---|---:|---|---|
| Functional | 3/5 | SQL definition applied; Unit contract added; SQL sample + Browser E2E pending P5. | 2 → 3 |
| Visual / UX | 4/5 | Both Supervisor and Admin operation member KPI areas receive the same compact read-only table. | 3 → 4 |
| Delight / الإبهار | 4/5 | Counter time is inferred from actual entries; no manager timekeeping burden. | 2 → 4 |
| Competitive vs Linear/Vercel/Notion | 4/5 | Moves from raw count totals to productivity + idle cadence insight; threshold remains configurable only by future decision. | 2 → 4 |

**Status:** Staging function applied; Supervisor/Admin UI and unit contract committed; full SQL/browser proof is Phase 5.


## Final closure — P4 certified in G19C-2A-FIX (2027-01-01)

Golden QA sets three `counted_at` values at 60-second productive intervals followed by a 600-second idle gap and reads the actual Staging RPC under authenticated Owner scope:
- `entry_count=3`; `active_duration_seconds=60`; `entries_per_hour=180`.
- Average and median productive interval = 60 seconds.
- One idle gap / 600 idle seconds.

The Admin KPI renderer E2E verifies the operation-member panel displays Counter name, entries/hour, item timing and idle duration. Unit/source contracts cover both Admin and Supervisor integrations. Quality #2023: 408 Unit PASS + 95 Browser PASS / 6 SKIP; Counter #1264: 408 Unit PASS + 94 Browser PASS / 7 SKIP; both SUCCESS at `e6f06b54`.

**Interpretation remains unchanged:** these are derived cadence metrics, not a stopwatch. Offline `counted_at` is assigned at sync due to the existing freshness policy.

**Final status:** P4 DONE and certified. Earlier P5-pending wording above is historical and superseded by this addendum.

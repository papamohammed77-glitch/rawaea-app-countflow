# G19C-2A-FIX — Phase 3: Auto-Active on First Count

**Date:** 2027-01-01 · **Staging:** rawaea-staging · **Branch:** main

## Implementation
Migration `20270101011046_countflow_g19c2afix_auto_active_first_count` applied.
- AFTER INSERT trigger on `public.count_entries`, only when `NEW.entry_kind='count'`.
- SECURITY DEFINER function in `counting_private`, empty `search_path`; execute revoked from PUBLIC, anon and authenticated.
- Updates only the matching session/project where status is planned; new status is active.
- Existing lifecycle guard stamps `started_at`; existing updated_at trigger maintains `updated_at`.
- Known/unknown count-entry paths use `entry_kind='count'`; corrections are excluded.
- UPDATE predicate is planned-only; repeat entries no-op and idempotent ON CONFLICT replay does not fire AFTER INSERT.
- Explicit pause/resume/close remain via `count_transition_session`; paused/review entry does not auto-resume.

## Staging readback
- AFTER INSERT trigger exists on count_entries.
- Function owner postgres, SECURITY DEFINER, empty search_path, execute ACL restricted to postgres.
- Existing lifecycle and updated_at triggers remain installed.

## Tests
- Unit contract asserts AFTER INSERT, entry_kind filter, planned-only predicate and ACL.
- Browser E2E creates an assigned planned session, opens it, records a valid known count and asserts active + started_at + updated_at in the database mock. Browser E2E runs in Phase 5.

## Phase 3 Quality & Delight Card

| dimension | 1–5 | evidence | before → after |
|---|---:|---|---|
| Functional | 3/5 | Staging trigger/function/ACL readback PASS; rollback SQL + full Browser E2E pending P5. | 2 → 3 |
| Visual / UX | 4/5 | No added control or new screen; lifecycle transition happens after successful save. | 3 → 4 |
| Delight / الإبهار | 4/5 | First successful count auto-activates planned without manager start. | 2 → 4 |
| Competitive vs Linear/Vercel/Notion | 4/5 | Lifecycle reflects actual count work rather than manual status management. | 3 → 4 |

**Status:** Staging migration applied/read back; source/tests/reports committed; P5 certification pending.

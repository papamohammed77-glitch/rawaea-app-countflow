# G20 Phase 3 — CI Follow-up

**Date:** 2027-01-01  
**Main application commit:** ba4e1c140b81b6632cc2cf490b26f6771ac52527  
**Staging migration:** 20270101221956_countflow_g20_blind_count_lockdown_v1

## Failure diagnosis

The first CI runs for the Phase 3 commit failed in two Unit/Source contracts. No application runtime or SQL Golden QA failure was reported.

1. LVE-790's unit helper test located the end of its helper block by searching for `counterExpectedQuantityInSelectedUnit`, which G20 correctly removed from Counter. The test now bounds the relevant source block at `handleCounterFastModeChange`, keeping the barcode/unit assertions independent of the deleted expected-balance feature.
2. The new ACL source test asserted outdated variable names (`v_public_oid`, `v_private_oid`) that were not used in the new read-only SQL verification file. Assertions now reference `v_public_expected` and `v_private_expected`, and column privilege checks tolerate the source SQL's compact comma spacing.

## Scope

- Changed: `tests/unit/countflow-quality.test.mjs` only.
- No application changes.
- No database changes.
- No QA fixtures or persistent rows.
- No tests skipped or weakened.

## Verification

Re-run both Quality Gate and Counter Quality on this commit. This report intentionally does not label CI PASS until GitHub Actions returns SUCCESS.

## Quality & Delight Gate

| Dimension | Score | Evidence | Before → after |
|---|---:|---|---|
| Functional | 4/5 | Restores precise unit and ACL contracts after intended removal of expected-balance helper. | Stale source boundary → actual unit helper boundary. |
| Visual / UX | 4/5 | No UI change; no test weakening. | Existing G20 UI contract retained. |
| Delight | 3/5 · 🔴 DEFERRED | Physical scan delight remains outside this test-only repair. | No new device claim. |
| Competitive | 3/5 · 🔴 DEFERRED | No competitive metric or field benchmark added. | Not claimed. |

**Follow-up status:** test correction committed; CI result pending.

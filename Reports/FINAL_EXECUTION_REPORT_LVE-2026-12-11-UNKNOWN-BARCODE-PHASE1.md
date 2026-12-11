# FINAL EXECUTION REPORT — LVE-2026-12-11-UNKNOWN-BARCODE-PHASE1

**Phase:** 1 — Database Migration & Automatic Trigger Linking  
**Status:** COMPLETED — DATABASE VERIFIED  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow` (`main` only)  
**Supabase:** `rawaea-staging` — `hfzznsiprnwkpayskzhu`  
**Starting HEAD:** `f6d558629bb46cd83f7b6b6695e29049115af29d`  
**Live migrations:** `20261211021057`, `20261211021254`

## Scope and result

The owner explicitly selected direct trigger-based linking without an approval/reviewer cycle. Phase 1 changed only CountFlow's staging schema. No table was created, no branch was created, and no RAWAEA ERP / SMART ERP project was changed.

The schema now allows `count_entries.product_id` and `location_id` to be NULL and adds `raw_barcode`, `raw_shelf_barcode`, `raw_branch_barcode`, plus `branch_location_id`. `count_locations.code` is used for branch/shelf barcodes because the live schema has no `count_locations.barcode` column.

## Automatic linking contract

- An unresolved product event is linked to an active `count_products` row only within the same `project_id`, using normalized `barcode`.
- An unresolved branch is linked using the normalized `count_locations.code` only when the project-wide matching branch/site/store/warehouse identity is unambiguous.
- An unresolved shelf is linked only when the matching project location is unambiguous, is a final shelf/bin/rack leaf, remains inside the captured branch (when present), and is within the counter's assignment scope.
- A newly inserted count event also invokes the resolver, covering the case where the product/location already exists at scan time but a captured row still has a missing identifier.
- Duplicate location barcodes do not cause arbitrary `LIMIT 1` matching: the identifier stays raw/unresolved.
- The resolution modifies the existing event in place as explicitly requested by Option B. It does not add an approval workflow or create another ledger table.

## Critical compatibility and safety corrections

1. **Generated base quantity:** `count_entries.base_quantity` is a GENERATED ALWAYS column. The unit guard no longer attempts to assign it; for a raw unresolved product it sets a neutral conversion factor and leaves generated base quantity unpromoted until the product is linked. The normal unit-conversion guard recalculates the factor during the product_id update.
2. **NULL-safe synchronization barrier:** the advisory lock key now uses explicit stable tokens for unresolved product, shelf and branch identifiers; NULL values cannot nullify the lock key.
3. **RLS policy ABI:** the INSERT policy calls the existing exact 17-argument `counting_private.can_insert_count_entry` function. The final migration preserves that exact signature, including `p_unit`; an intermediate overload was removed.
4. **Invoker write endpoint:** `public.count_record_unknown_entry` is SECURITY INVOKER. It enforces authenticated membership, active session/device, raw identifier presence, idempotency and normal RLS checks. It is executable by authenticated, not anon/PUBLIC.
5. **Unknown-scope trigger:** validates member, project, session, device, branch/shelf relationship and final-leaf rule without weakening normal known-item validation.
6. **Alerts:** unresolved rows do not trigger quantity/repeat alerts until both product and shelf are resolved; an AFTER UPDATE trigger runs alert checks after linking.

## Database verification

Read-only checks after the two successful `apply_migration` calls confirmed:
- Migration ledger versions exist in order: `20261211021057` then `20261211021254`.
- `product_id` and `location_id` are nullable.
- All three raw barcode columns and `branch_location_id` exist.
- `base_quantity` remains GENERATED ALWAYS.
- Product/location triggers and entry-insert resolver are enabled.
- RLS INSERT policy still references its exact original 17-argument helper signature.
- Relevant SECURITY DEFINER functions use empty `search_path`; direct client EXECUTE on trigger-only resolver functions is revoked.
- Row counts immediately after migration: `count_entries=0`, `count_pending_intakes=0`, `count_pending_intake_resolutions=0`. No test/business data was inserted.

Supabase Security Advisor returned a set of existing warnings involving unrelated legacy ERP/public-schema tables and existing SECURITY DEFINER RPCs. No broad grants/RLS changes were made; those unrelated findings are outside this task.

## Files committed in this phase

- `database/migrations/20261211021254_countflow_unknown_entry_rls_scope_correction_v1.sql` — consolidated idempotent final-state snapshot for both live migration versions.
- `database/migrations/README.md` — records live versions, intent and the distinction between applied migration ledger and consolidated snapshot.
- `CURRENT_STATE.md` — replaces the previous blocked handover with the confirmed direct-link contract.
- This report.

## Phase 2 handoff

Continue on `main` from the Phase 1 commit. In `countflow.html`, hide/remove the two visible location dropdowns while preserving the existing data/control identifiers until all old event handlers and boot paths have been migrated. The same unified scanner should resolve one step only: Branch → Shelf → Item. Add local branch-name smart search (minimum two characters), retain item full-text smart search (minimum two), and preserve camera/manual entry.

**Field acceptance:** physical scanner/camera on a real device remains UNVERIFIED. CI/E2E can prove application logic and trigger contract but cannot prove camera hardware acceptance.

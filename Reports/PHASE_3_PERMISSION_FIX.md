# Phase 3 Part 2 — Owner Permission Blocker Fix

**Status:** DATABASE FIX APPLIED / OWNER SQL VERIFICATION PASS / MANUAL OWNER CLICK PENDING  
**Date:** 16 December 2026 (Africa/Cairo)  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow` — `main` only  
**Supabase:** `rawaea-staging` — `hfzznsiprnwkpayskzhu`  
**Migration:** `20261216214312_countflow_admin_owner_location_read_acl_fix_v1`  
**Implementation commit:** `b86c8d677afa6689b065d14e3493365525db13d9`

## 1. Symptom and root cause

The Admin bootstrap fetched `count_locations` while rendering Operations, and then fetched the `count_operation_overview` view. The `count_locations_read` policy calls two private hierarchy helpers:

- `counting_private.session_location_in_scope(uuid, uuid)`
- `counting_private.is_location_descendant_or_self(uuid, uuid, uuid)`

Both functions existed and were `SECURITY DEFINER` with `SET search_path TO ''`, but their ACL contained only the database owner. `authenticated` therefore lacked `EXECUTE`. Postgres raised `42501 permission denied for function session_location_in_scope` while evaluating RLS. The location request failed with 403 and the bootstrap's Promise.all rejected, leaving the Admin workspace uninitialized. The later 403 on the view was part of the same request dependency path, not evidence that the view itself lacked SELECT.

## 2. Before — exact live findings

### `count_locations`

- Relation kind: ordinary table (`relkind = r`).
- RLS: enabled.
- `authenticated` already had table SELECT.
- `anon` did not have table SELECT.
- The existing `count_locations_read` SELECT policy already contained an Owner predicate, but it also contained Supervisor scope predicates that invoke the two helpers above. There was no separate Owner-only SELECT policy.
- Existing INSERT / UPDATE / DELETE policies were not the source of this read failure and were left unchanged.

### Helper function ACL

| Actual signature | ACL before | authenticated EXECUTE | anon EXECUTE |
|---|---|---:|---:|
| `counting_private.session_location_in_scope(uuid, uuid)` | `{postgres=X/postgres}` | false | false |
| `counting_private.is_location_descendant_or_self(uuid, uuid, uuid)` | `{postgres=X/postgres}` | false | false |

Both were SECURITY DEFINER and both had `proconfig = {search_path=""}`. Their function bodies, ownership, and search_path were not changed.

**Schema correction:** the prompt's sample signature used `public.session_location_in_scope(...)`. Live catalog inspection proved that the function actually resides in the non-public `counting_private` schema. The migration uses the verified schema and signatures; no guessed public wrapper was created.

### `count_operation_overview`

- Relation kind: view (`relkind = v`), owner `postgres`.
- `reloptions = {security_invoker=true}`.
- `authenticated` already had SELECT; `anon` did not.
- This view cannot have a table RLS policy. Its invoker-security mode applies the RLS policies of its underlying tables. Those Owner paths were retained. No conversion to SECURITY DEFINER and no view-definition rewrite was made.

### Owner identity

Live `count_platform_settings` joined to `auth.users` confirmed the configured Owner account is `owner@rawaea.com`, confirmed email. In a transaction using `SET LOCAL ROLE authenticated` and that Owner's JWT subject, `counting_private.is_platform_owner()` returned true. The same Owner identity successfully read the existing Owner policy on `count_entries` before the fix.

## 3. Applied minimal fix

Migration `20261216214312` was applied successfully to `rawaea-staging`.

1. Revoked helper EXECUTE from `PUBLIC`, `anon`, and `service_role`; granted EXECUTE to `authenticated` for the two exact private helper signatures required by the existing RLS policy.
2. Added the explicit `count_locations_owner_select` policy: `FOR SELECT TO authenticated USING (counting_private.is_platform_owner())`.
3. Reasserted `GRANT SELECT ON public.count_operation_overview TO authenticated` idempotently. This grant already existed before the migration.
4. Did not alter the existing `count_locations_read` employee-scope predicate, table CRUD policies, any Supervisor/Counter role permission, or either helper function body.

## 4. After — Owner verification (SET LOCAL)

The Owner test ran inside a transaction as `authenticated`, with the verified Owner subject, and was rolled back after the read-only checks. The exact app projection and filter/order/paging shape used for the Operations requests was selected.

**Returned Owner proof:**

```json
{
  "uid": "19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c",
  "owner": true,
  "locations": [
    {"id": "d3000003-0000-4000-8000-000000000003", "code": "QAP3-SITE", "name": "QA_P3 Test Site"},
    {"id": "d3000003-0000-4000-8000-000000000004", "code": "QAP3-SHELF", "name": "QA_P3 Test Shelf"}
  ],
  "operation_rows": [
    {
      "project_id": "d3000003-0000-4000-8000-000000000002",
      "session_id": "d3000003-0000-4000-8000-000000000006",
      "project_name": "QA_P3 Owner Cockpit",
      "operation_name": "QA_P3 Owner Cockpit Operation",
      "entry_events": 1,
      "active_products": 1,
      "counted_products": 1,
      "counted_locations": 1,
      "location_count": 2
    }
  ],
  "session_location_in_scope": true,
  "is_location_descendant_or_self": true
}
```

Post-migration ACL verification:

| Function | authenticated EXECUTE | anon EXECUTE | service_role EXECUTE | search_path |
|---|---:|---:|---:|---|
| `counting_private.session_location_in_scope(uuid, uuid)` | true | false | false | empty |
| `counting_private.is_location_descendant_or_self(uuid, uuid, uuid)` | true | false | false | empty |

Relation/grant verification after migration:

| Relation | Kind | Security | authenticated SELECT | anon SELECT |
|---|---|---|---:|---:|
| `public.count_locations` | table | RLS enabled | true | false |
| `public.count_operation_overview` | view | security_invoker=true | true | false |

The new `count_locations_owner_select` policy exists. The prior `count_locations_read` policy and its Supervisor/Counter expressions remain intact.

## 5. Supervisor / Counter isolation verification

Read-only `SET LOCAL ROLE authenticated` tests used active non-Owner accounts from the other customer project. Each was denied visibility of the QA_P3 project, session, locations, and overview rows:

| Actor | QA project rows | QA session rows | QA location rows | QA overview rows |
|---|---:|---:|---:|---:|
| Supervisor (`bbbd49e7-d671-4dad-9d2e-19ddb5030f0e`) | 0 | 0 | 0 | 0 |
| Counter (`d85a1474-888d-4e4e-883b-abe245ba7d7a`) | 0 | 0 | 0 | 0 |

Both identities returned `is_platform_owner=false`. The staging data inventory showed no active operations assigned to these two test memberships, so this is a negative cross-project isolation proof; it is not claimed as positive assigned-session workflow acceptance.

## 6. QA_P3 integrity — untouched

Read-only verification after the permission migration returned:

| Check | Value |
|---|---:|
| Projects | 1 |
| Sessions | 1 |
| Count entries | 1 |
| Expected quantity | 100 |
| Counted base quantity | 80 |
| Variance | -20 |
| Expected positions | 1 |
| Counted positions | 1 |
| Coverage | 100% |
| Locations | 2 |

No `QA_P3` business rows were inserted, updated, or deleted. No cleanup was run. Phase 3 remains open until the actual Owner UI confirmation is received:

`CLICK_OK: expected=100; counted=80; variance=-20; coverage=100%`

The Owner should re-open the deployed Admin only after this SQL proof is recorded; the previous instructions remain in `Reports/PHASE_3_OWNER_CLICK_INSTRUCTIONS.md`.

## 7. Console warning and UX scope boundary

- The reported 403 / `session_location_in_scope` denial is the blocker fixed by this migration. The same complete Operations projections now succeed in the Owner SQL simulation.
- The Chrome `Banner not shown: beforeinstallpromptevent.preventDefault()` message is a separate PWA install-prompt lifecycle warning. A search of `countflow-admin.html` and repository code did not locate a `beforeinstallprompt` handler. It was not the cause of the database bootstrap failure, and no unverified PWA code was changed. Its emitting script still needs separate source attribution before modifying install behavior.
- The user's broader concern that the Admin workflows feel fragmented and confusing remains valid. The permission repair restores the data path but is not a full UX simplification. LVE-850 Phase 1 remains explicitly on hold and was not started as part of this blocker task.

## 8. Security advisor and scope controls

The Supabase security advisor continues to report existing findings outside this CountFlow remediation, including 65 public ERP tables without RLS and existing security-definer/RLS findings. These pre-existing findings were not modified: the task and existing handover explicitly prohibit blanket changes to those non-CountFlow tables. No new tables, buckets, branches, projects, or repositories were created.

**Final disposition:** Owner database permission blocker fixed and verified; Supervisor/Counter cross-project isolation held; QA_P3 intact; Owner browser click pending; no cleanup; LVE-850 Phase 1 not started.

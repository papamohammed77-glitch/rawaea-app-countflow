# Phase 1 — Owner Authority & Employee Isolation Audit (Read-only)

**Date:** 15 December 2026  
**Status:** DISCOVERY COMPLETE / AUTHORIZATION TEST MATRIX IN PROGRESS. No remediation applied.  
**Database:** `rawaea-staging` (`hfzznsiprnwkpayskzhu`) — PostgreSQL 17.6.1.  
**Code baseline:** `main` HEAD at start `3c2ef0a70e2ef2a42f80ee56ed07c904b78df814`.

## 1. Verified positive controls

- CountFlow base tables returned by the live inventory have RLS enabled.
- The internal Owner identity function is `counting_private.is_platform_owner()`; the browser-facing wrapper is `public.count_is_platform_owner()`. Both are SECURITY DEFINER; anon cannot execute either; authenticated can.
- `counting_private.has_project_permission(project, permission)` explicitly allows the authenticated active CountFlow Owner before checking employee memberships. `has_client_permission` also has an Owner bypass.
- `counting_private.is_supervisor(project)` includes the platform Owner, so policies that use this helper can allow Owner operations without granting the employee a supervisor role.
- The four CountFlow views inspected use `security_invoker=true`; two also use `security_barrier=true`.
- All four Storage buckets are private. Existing object policies scope reads/writes by bucket, object path, project/session/member and Owner/supervisor checks. No Storage changes made.

## 2. Authorization gaps and intentional restrictions

The following are **policy/grant review targets**, not permission to grant blanket CRUD:

| Entity group | Live policy observation | Required decision |
|---|---|---|
| Projects / Clients | Owner read/insert/update; no direct Owner DELETE policy observed | Add safe delete only if dependency-aware archival/delete workflow is approved |
| Teams / team members / session teams | Some tables expose read-only policies and/or no direct authenticated write grant | Verify Admin workflows use safe Owner RPCs or need Owner CRUD |
| Permissions catalog | Read-only policy | Keep catalog immutable to employees; decide if Owner edits it through migrations only |
| Count entries | Owner ALL policy; counters remain constrained by insert policy | Preserve event/audit semantics; no destructive rewrite of counter history without explicit correction protocol |
| Expected balances / sessions / catalog products | Existing Owner ALL policies (plus table-specific policies) | Preserve tested protections and generated-column/trigger semantics |
| Alerts / devices / client products / exports / costs | Some Owner/supervisor paths exist but direct DELETE policy is absent | Determine whether delete is appropriate or lifecycle should be status/archive |
| Audit logs / reconciliation outputs / image evidence | Insert/read-only or constrained policies | Treat as evidence/derived records unless an approved retention/correction design says otherwise |
| Presence / user accounts / shelf evidence | Self-write or read/insert-only paths; no general Owner CRUD policy observed in the simple policy scan | Verify intended Owner admin operations and object deletion dependencies |
| Legacy pending-intake tables | Read-only RLS policies; new unknown-barcode path writes directly to `count_entries` | Keep legacy data safe; later converge Supervisor/Monitor without blind deletion |

**Important:** a missing explicit Owner policy in one table is not automatically a vulnerability or defect. It may be intentionally immutable, a view, a generated record, or managed through a SECURITY DEFINER RPC. Each entity must be traced through UI → RPC → RLS → grants → triggers/FKs before a change.

## 3. Security finding outside CountFlow scope

Supabase security advisor reports **65 public tables with RLS disabled**. The inventory includes generic ERP tables such as customers, orders, inventory, treasury, and accounting. The advisor warns that these tables may be reachable through anon/authenticated API roles. They are not `count_*` entities and are explicitly deferred by the CountFlow Constitution. **No remediation SQL was run.** Do not enable RLS or change grants on them without a separate system-owner-approved, table-specific plan.

A further advisor warning reports multiple SECURITY DEFINER RPCs executable by authenticated users (and some by anon) and leaked-password protection disabled. These need ownership/system-boundary classification; no blanket revoke or Auth setting change was made.

## 4. Immediate unresolved test cases

1. Real Owner login: verify License/Security, Audit, Cockpit and all Owner-only controls are present.
2. Employee login for each app role: verify those controls are absent, not merely hidden by navigation.
3. Direct URL/DOM invocation: employee cannot open Owner views or call their data loaders.
4. Direct PostgREST/RPC calls: employee cannot read or mutate platform-wide data by bypassing the UI.
5. Role escalation: employee/system manager cannot grant Owner identity or Owner-only permissions to self/others.
6. Owner CRUD tests: per-table operation matrix, excluding immutable/audit/event evidence and operations constrained by FK or lifecycle safeguards.
7. Storage tests: Owner access versus supervisor/project scope and counter-owned evidence.

## 5. Safety boundary

This report records read-only evidence only. No SQL DDL/DML, RLS, GRANT, RPC, trigger, Storage, Auth, source code, or production business-data change was made. No QA data was created or deleted. Existing `QA_P3_` fixtures remain pending the Owner's browser confirmation.

**Next:** build the definitive per-entity authorization matrix from source call sites and RPC definitions, classify immutable entities, then propose the smallest safe RLS/GRANT/RPC changes and tests. Phase 1 is not closed yet.

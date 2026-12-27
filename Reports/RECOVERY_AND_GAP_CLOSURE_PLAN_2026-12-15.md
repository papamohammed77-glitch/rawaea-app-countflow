# CountFlow — Recovery & Gap-Closure Plan / Baseline Audit

**Date:** 15 December 2026 (Africa/Cairo)  
**Status:** Phase 0 COMPLETE — baseline recovered and execution plan recorded. Phase 1 READ-ONLY SECURITY AUDIT IN PROGRESS.  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow` — `main` only.  
**Baseline HEAD:** `3c2ef0a70e2ef2a42f80ee56ed07c904b78df814`.  
**Database:** `rawaea-staging` — `hfzznsiprnwkpayskzhu`.

## 1. Recovery result

- Latest main commit `3c2ef0a` changes documentation only; it records the prior Owner Cockpit evidence.
- The preceding application/test commit is `67c39a7`.
- Both workflows on current HEAD passed: Counter Quality `49418347992`; Quality Gate `49418347955`.
- Branch inventory: `main` only.
- Read in order: Constitution v4.0, Reports/HANDOVER_SNAPSHOT.md, CURRENT_STATE.md, and the latest Phase 3 reports (CI fix, Owner Cockpit audit, implementation, QA preparation).
- Phase 1 and Phase 2 are closed. Phase 3 Part 1 is closed. Phase 3 Part 2 has source/CI/live DB proof, but Owner visual confirmation and QA cleanup remain OPEN.
- Existing `QA_P3_` fixtures must remain until the Owner completes the browser check in `Reports/PHASE_3_OWNER_COCKPIT_QA_PREP.md`. No cleanup was performed.

## 2. Execution plan

| Stage | Scope | Gate |
|---|---|---|
| 0 | Recover baseline, reconcile state, publish this plan | COMPLETE |
| 1 | Read-only Owner authority, employee isolation, RLS/GRANT/RPC/Storage audit | Evidence matrix; no security change without a verified design |
| 2 | Close Owner/employee authorization gaps; protect Owner-only tools; verify with Owner and non-Owner identities | Live role-based tests + CI |
| 3 | Admin UX: visible-copy inventory, remove repetitive instructions, preserve Users and Roles as separate tabs, visual/task testing | Screen-by-screen acceptance |
| 4 | Counter performance, offline queue durability, duplicate/loss/concurrency tests | Realistic repeat/airplane-mode/reconnect/reopen tests |
| 5 | Supervisor and Monitor UX simplification without changing proven operating logic | Regression + usability tests |
| 6 | Final security/quality review, documentation and handover | All gates evidenced; no unresolved blocker hidden |

Each implementation stage is atomic: inspect → change → test → report → commit to main. No new tables, branches, repositories, or buckets. Preserve append-only ledgers, immutable audit evidence, generated columns, and FK protections.

## 3. Phase 0 evidence

- Commit `3c2ef0a` was verified as documentation-only.
- Current main has exactly one branch: `main`.
- Current Supabase project status: `ACTIVE_HEALTHY`.
- Current CI workflows on `3c2ef0a`: both SUCCESS.
- No source, schema, policy, storage, authentication, or business data was changed during this recovery stage.

## 4. First security findings (read-only)

### 4.1 CountFlow tables
- All base CountFlow tables returned by the live schema inventory have RLS enabled.
- Four CountFlow views have no table RLS (expected for views); each inspected view uses `security_invoker=true`. Their effective access still requires separate view/underlying-table role testing.
- The current policy/grant inventory shows that several tables do not have an obvious explicit Owner CRUD policy or lack the corresponding authenticated table privilege. Examples include team/session-team read-only tables, count_permissions, presence, audit logs, pending-intake legacy tables, and several operational tables with intentionally restricted write semantics.
- This is a **candidate gap list**, not a final authorization verdict: append-only/audit/derived records and SECURITY DEFINER RPC workflows must be classified before deciding whether direct Owner CRUD is safe or appropriate.
- Owner identity functions exist and are callable by authenticated users only: `public.count_is_platform_owner()`, `counting_private.is_platform_owner()`, and `public.count_my_account_app_role(text)`; all are SECURITY DEFINER. The internal function is not executable by anon.

### 4.2 Critical out-of-scope database finding
Supabase's live security advisor reports **65 public tables with RLS disabled** and accessible through the project's anon/authenticated API roles. These include generic ERP tables (e.g. customers, orders, stock, treasury) and are not CountFlow tables. The repository Constitution explicitly defers these tables and prohibits blind remediation. **No changes were made.** A separate owner-approved cross-system isolation/remediation plan is required; enabling RLS without table-specific policies can break other applications.

### 4.3 Storage
Existing private buckets: `counting-evidence`, `counting-exports`, `counting-product-images`, `shelf-images`. No bucket changes.

## 5. Mandatory open gate carried forward

Owner must visually confirm the existing QA fixture using the exact instructions in `Reports/PHASE_3_OWNER_COCKPIT_QA_PREP.md`, then reply:
`CLICK_OK: expected=100; counted=80; variance=-20; coverage=100%`

Until then: do not delete QA_P3 data, do not close the earlier Owner Cockpit phase, and do not claim real Owner browser acceptance.

## 6. Safety boundary and next step

No application or database writes were made in this stage. The 65 non-CountFlow RLS findings were not remediated. No QA rows were created or deleted. No branch, temporary file, or bucket was created.

**Next step:** finish the table-by-table CountFlow Owner/employee authorization matrix (policies + grants + RPC paths + storage object policies), classify intentional immutable/append-only entities, and write a safe minimal remediation plan before any SQL or UI permission change.

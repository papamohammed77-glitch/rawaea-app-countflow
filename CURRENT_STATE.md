# CountFlow — CURRENT STATE

**Updated:** 2026-12-25  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main` only  
**Current HEAD before the next test-only correction:** `7f239b66cdc19948ed295d018fe2c4b881f19029`  
**Supabase Staging:** `rawaea-staging` · `hfzznsiprnwkpayskzhu`

## 1. Authoritative status model

1. **حالة الحساب:** `نشط / موقوف` — database `count_user_accounts.status='active'/'paused'`. This answers whether the account is enabled to work. An active account can be busy or available.
2. **الإتاحة التشغيلية:** `متاح / مشغول` — derived from an open Counter, Supervisor, or Recount assignment. It is not an account status. A stopped account is never shown as available.
3. **العضوية بالمشروع:** `مرتبطة / موقوفة بالمشروع / غير مرتبطة بالمشروع` — database `count_members.status`. `removed` means unlinked from this project; it does not mean the account is stopped and does not automatically mean assignable.

**Do not conflate these dimensions.** The generic operation label `statusName('active')` means `قيد التنفيذ`, not an active account. Use account- and membership-specific labels. Do not add reasons for absence/investigation/emergency to the main account grid.

## 2. Role rules

- **مسؤول الجرد / Counter:** exact active project role `role_key='counter'` + `count.entry.create` + `app.counter.access`.
- **مشرف الجرد / Supervisor:** exact active project role `role_key='supervisor'` + `app.supervisor.access` + `team.manage` + `operation.read`.
- Other roles cannot impersonate Counter/Supervisor through overlapping permissions.
- Active Recount tasks on open operations count as busy. A Counter working in the same operation may take Recount work there; another open operation blocks the account.

## 3. UI and data footprint

- Owner account grid: six columns — name, email, role, account state, availability, manage.
- Project membership grid: five columns — name, email, role, membership state, manage.
- Application links and detailed project membership information are shown inside the Manage dialog, not repeated in each row.
- `removed` is displayed as **غير مرتبطة بهذا المشروع**. It is not displayed as متاح or موقوف.
- Removing a Counter pauses all active location slices and preserves count history. Recount tasks are displayed separately; do not pass them through the main Counter pause RPC.
- No new reason/narrative columns or fields are required.

## 4. Staging database

Applied function-definition migrations:
- `20261225110205_countflow_operation_availability_role_contract_v1`
- `20261225111022_countflow_counter_write_active_account_guard_v1`
- `20261225112600_countflow_recount_assignment_role_availability_guard_v1`

Latest read-only counts: 6 active account profiles, 0 stopped; 3 active memberships, 6 removed, 0 paused; 0 active main assignments; 0 active Recount tasks; 2 open operations.

No account, membership, assignment, or count-entry rows were changed by these migrations or the UI/documentation cleanup. Read-only inspection did not identify persistent incorrect account rows requiring deletion.

## 5. Latest verification

- Runs `51812234982` (CountFlow quality gate) and `51812234969` (CountFlow Counter Quality) on HEAD `7f239b6` both failed during source/unit validation.
- Each run: 343/345 passed. The two failures were #110 and #241; assertions sliced too far into later functions and therefore mistook on-demand Manage details for table contents.
- The next source patch narrows #110 to `renderMembers()` ending at `saveAccountRole()`, and #241 to `openUserManageDialog()` ending at `openAccountEditDialog()`.
- Browser E2E did not execute in these runs. Do not claim E2E or CI success until the next runs pass and browser outcomes are inspected.
- Real authenticated Owner/Supervisor acceptance: NOT RUN. Golden QA: NOT RUN.

## 6. Handover

1. Read this file and §0 of `Reports/00_TAKEOVER_CARD.md` first.
2. `main` actual HEAD is code truth.
3. Historical status notes are in Git history and phase reports; this file intentionally contains only the current contract, verified staging state, and next test gate.
4. Do not delete count entries or assignment history as part of documentation cleanup.

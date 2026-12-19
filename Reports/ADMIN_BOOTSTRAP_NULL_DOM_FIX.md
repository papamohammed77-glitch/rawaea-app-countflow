# Admin Bootstrap — Retired Overview KPI Null-DOM Fix

**Date:** 19 December 2026 (Africa/Cairo)  
**Status:** SOURCE FIX COMMITTED — STATIC REFERENCE AUDIT PASS — CI PENDING  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main` only  
**Incident class:** Frontend bootstrap regression / stale DOM dependency

## 1. Incident evidence

Owner console reported:

```
TypeError: Cannot set properties of null (setting 'textContent')
at countflow-admin:1057:30
at async withTableSkeletons
at async bootstrap
```

The current source at the reported line was:

```js
$('kProjects').textContent=state.projects.length;
```

The `$()` helper resolves an element by ID and returns `null` when the element is absent. The Overview redesign had removed the old workspace KPI markup, including `kProjects`, but `loadProjects()` retained this write. The call occurs during the authenticated Admin bootstrap and is also reused after the sign-in form succeeds. Consequently the same exception surfaced through both bootstrap and sign-in handlers. It is not evidence of an authentication/password failure or a Supabase permission failure.

## 2. Reverse-engineering findings

A source-wide inventory compared all literal `$('id')` selectors against the static IDs still present in `countflow-admin.html`. It identified these retired KPI IDs without corresponding DOM nodes:

| Retired ID | Stale write location / path | Disposition |
|---|---|---|
| `kProjects` | `loadProjects()` | Removed obsolete project KPI write |
| `kProducts` | `clearProjectViews()`, `renderProject()`, catalog attach completion | Removed obsolete product KPI writes |
| `kMembers` | `clearProjectViews()`, `renderProject()`, `loadGlobalOperations()` | Removed obsolete member KPI writes |
| `kSessions` | `clearProjectViews()`, `renderProject()`, `loadGlobalOperations()` | Removed obsolete session KPI writes |

These were one family of stale UI dependencies left after the old workspace KPI cards were deleted. Merely guarding the first `kProjects` write would have exposed subsequent null writes in the project/no-project and catalog paths. All references to the four retired KPI IDs were therefore removed rather than individually optional-chained: those elements no longer exist in the target interface and their values have no remaining UI consumer.

The existing optional renderers for `projectSummary` and `recentSessions` were checked separately. Their DOM accesses were already null-guarded and were not the cause of this incident; no unrelated code was changed.

## 3. Repair

**Source commit:** `b60b2e4a9708f73bd11c6ac693e85efd093c6144`

Changes in `countflow-admin.html`:
- Removed the `kProjects` direct write from `loadProjects()`.
- Removed the obsolete `kProducts/kMembers/kSessions` reset from `clearProjectViews()`.
- Removed the three obsolete KPI writes from `renderProject()`.
- Removed the `kMembers/kSessions` writes from `loadGlobalOperations()`.
- Removed the `kProducts` write after catalog-to-project attachment.
- Preserved all underlying project, product, member, session, assignment, and catalog operations.

**Regression-test commit:** `3a5719e0292e4364ec88a71b797f755b1fa7f37d`

Added a unit/source-contract test asserting that:
- None of the four retired KPI IDs is reintroduced into static markup.
- No direct `$('id')` or `$("id")` selector remains for those IDs.

## 4. Static verification

At `3a5719e0292e4364ec88a71b797f755b1fa7f37d`:
- **PASS:** zero static references to `kProjects`, `kProducts`, `kMembers`, or `kSessions` as DOM selectors.
- **PASS:** none of the four IDs exists in static markup.
- **PASS:** regression test is present.
- **PASS:** source scan found no other unguarded references to the already-removed `projectSummary` / `recentSessions` UI nodes.
- **PASS:** branch inventory at investigation start contained only `main`.

## 5. CI and acceptance

- Counter Quality run: [50443096067](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/50443096067) — pending at report creation.
- Quality Gate run: [50443096102](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/50443096102) — queued at report creation.
- No claim of browser/runtime acceptance is made until both workflows finish successfully.
- Git commits do not themselves prove that the Pages deployment has picked up the fix. After CI, confirm deployed commit parity and verify an actual Owner sign-in/bootstrap in the browser.

## 6. Safety boundary

No Supabase schema or data changes, no migrations, no RLS/RPC/trigger changes, no QA fixtures, no QA_P3 reads/writes/cleanup, no deployment action, no unrelated tabs/apps, and no new branches or tables were performed.

**Last verified point:** all four stale KPI DOM dependencies have been removed and a regression test added.  
**Next step:** record terminal results for both CI workflows, then perform deployed Owner sign-in/bootstrap verification. Do not declare the incident fully closed before those gates pass.

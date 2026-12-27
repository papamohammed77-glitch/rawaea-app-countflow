# Admin Bootstrap — Retired Overview KPI Null-DOM Fix

**Date:** 19 December 2026 (Africa/Cairo)  
**Status:** SOURCE FIX / STATIC AUDIT / UNIT + COUNTER BROWSER E2E / PRODUCTION QUALITY GATE PASS — OWNER REAL-ACCOUNT CHECK PENDING  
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

**Latest tested source/test commit:** `bcbc7da2143d094206a85cef8cac0bf3ad98c066`.

- **Counter Quality — SUCCESS:** [Run 50443413765](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/50443413765). Unit/source-contract tests, Playwright discovery, Chromium install, and Counter browser E2E all passed.
- **Quality Gate — SUCCESS:** [Run 50443413793](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/50443413793). Deno Edge Function type-check, application-script/XLSX validation, Cloudflare Pages allowlist build, Playwright discovery, Chromium install, production commit-parity gate, and public production browser E2E all passed.
- **Production parity:** the `Resolve Pages production commit expectation` step passed for `bcbc7da2143d094206a85cef8cac0bf3ad98c066`; the browser workflow reached the exact deployed commit under test.
- **Historical test gap closed:** Counter Quality run `50443133176` failed only because an obsolete Overview Playwright test expected `#welcomeTitle`, old KPI IDs, and `overviewProjectFilter` / `overviewPerformanceChart`, all removed by the redesign. The current Admin source has no `#welcomeTitle`. Replaced that stale test in `tests/e2e/smoke.spec.ts` with coverage for the four monthly metrics, attention list, absence of retired UI, no legacy KPI RPC call, and exact-session Operations filtering. The updated test passed in both final workflows.
- **Remaining owner gate:** CI and public production mock-backed E2E do not replace a real Owner-account sign-in in the user's browser. That one live authenticated bootstrap observation remains for Owner confirmation.

## 6. Safety boundary

No Supabase schema or data changes, no migrations, no RLS/RPC/trigger changes, no QA fixtures, no QA_P3 reads/writes/cleanup, no deployment action, no unrelated tabs/apps, and no new branches or tables were performed.

**Last verified point:** all four stale KPI DOM dependencies have been removed; unit/source and Counter browser E2E passed; production Quality Gate and deployed commit parity passed.  
**Next step:** Owner reloads the deployed Admin app and repeats sign-in/bootstrap with the real account, confirming no null-DOM error. No QA cleanup or database action is required for this incident.

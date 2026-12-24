# G9 — Independent Operation Section Pages + Back Navigation

**Date:** 2026-12-24  
**Status:** COMPLETE — implementation, Unit/Source, and both Browser E2E workflows passed.  
**Validated code/test HEAD:** `cb39d9dfba684885ec652905b91cbbc6b8333cf7` (`main`).  
**UI architecture commit:** `ef2d6d70539d323d4c9aae68b9a32e5acdd19c47`.  
**E2E compatibility correction:** `cb39d9dfba684885ec652905b91cbbc6b8333cf7`.

## 1. Owner intent — clarified and decomposed

The required interaction is not an in-place tab panel:

1. Operation Edit opens on a **section home** with the six section choices at the top.
2. Clicking a section opens a **separate in-app page/screen** for that section.
3. Every section page has a **Back to operation sections** button at the top.
4. Back returns to the section home without reloading the operation or losing unsaved form values.
5. Common operation information and the unified team/counter assignment remain on the section home.

**Terminology:** these are independent screens inside the existing Admin single-page workspace. They do not open separate browser tabs or windows.

## 2. Reverse-engineering result

The previous G9 implementation used `role="tablist"`, `role="tab"`, `aria-selected`, and one visible `tabpanel` at a time. That implementation changed the content region in place; it did not provide the requested navigation-home → independent page → Back flow.

The requirement therefore needed a navigation model change, not further styling of the tab strip. The six section contents, existing form fields, save handlers, RPC paths, and permissions were retained; the surrounding navigation and visibility state were replaced.

## 3. Implemented interaction

### Section home

- Six section buttons are rendered inside `<nav id="operationEditSubtabs">` at the top of `operationEditHub`, in the approved order:
  1. مؤشرات العملية
  2. إدارة دورة الجلسة
  3. استيراد جدول الأصناف
  4. ملخص التسوية + التصدير
  5. إعدادات تنفيذ الجرد المتقدمة
  6. إجراء حساس (حذف العملية)
- Operation header actions remain above the form. Common basic information, Supervisor, and unified counter/team management remain in the home view.
- Nav uses a responsive grid: three columns on desktop, two columns at widths ≤760px, and one column at widths ≤380px. Labels wrap; selected/focus/disabled styles are distinct.
- Existing permission gates still disable sections the current role or operation lifecycle cannot access.

### Independent section pages

Each section is now a separate hidden/shown page region with its own heading and top Back button:

| Section | Page ID | Back button ID |
|---|---|---|
| مؤشرات العملية | `operationEditSubtabPanelKpi` | `operationEditPageBackKpi` |
| إدارة دورة الجلسة | `operationEditSubtabPanelWorkflow` | `operationEditPageBackWorkflow` |
| استيراد جدول الأصناف | `operationEditSubtabPanelImport` | `operationEditPageBackImport` |
| ملخص التسوية والتصدير | `operationEditSubtabPanelReconciliation` | `operationEditPageBackReconciliation` |
| الإعدادات المتقدمة | `operationEditSubtabPanelAdvanced` | `operationEditPageBackAdvanced` |
| إجراء حساس | `operationEditSubtabPanelDanger` | `operationEditPageBackDanger` |

`operationEditSetSubtab()` hides the home and shows one page. `operationEditShowHub()` hides all section pages and restores the home. Back is delegated from the existing form and returns focus to the last selected section button.

### Retaining unsaved values

The operation is not reloaded when moving between screens. The six pages and the home live in the same existing form/DOM; navigation changes only `hidden` and `aria-hidden` state. The browser E2E fills the basic fields, visits every section and returns from each, then completes the Advanced page and saves. The values are still present and are verified after the existing update RPC mocks run.

## 4. Permissions and save contracts

- No new RPC, table, schema, migration, RLS policy, GRANT, or permission was introduced.
- Existing section visibility gates remain in force: workflow permission, Owner-only import, planned-only advanced settings, and Owner/planned-only delete.
- Owner edit mode and the previously corrected editable fields remain intact. Structural fields remain locked after counting starts.
- Existing save behavior remains through `count_update_operation_v1` and `count_update_operation_settings_v1`; save is still the established sequential RPC flow. This task does not claim atomic save semantics.
- Supervisor/team/counter role restrictions are unchanged.

## 5. E2E and Unit coverage

### Browser E2E coverage added/updated

- Confirms the six section choices appear on the home page and no section page is shown initially.
- Opens each of the six sections, checks the section page and its dedicated Back button, returns to the home, and checks that the page is hidden.
- Exercises keyboard focus movement across section choices (ArrowLeft/ArrowRight, Home, End) without turning the navigation into an in-place tab widget.
- Verifies the Workflow page and its role-specific content, the Import page, and the KPI/Reconciliation page transitions.
- Fills Owner operation fields, traverses all six pages and returns, edits advanced settings, saves, confirms the Operations register is visible, and checks saved values and both existing RPC calls.
- Updates the KPI modal regression test to open the KPI page before using its button; that control is intentionally inside the KPI page and hidden while the section home is displayed.

### Final results — same code/test HEAD `cb39d9dfba684885ec652905b91cbbc6b8333cf7`

| Check | CountFlow Counter Quality | CountFlow quality gate |
|---|---:|---:|
| Unit / Source | 343 passed / 0 failed / 0 skipped | 343 passed / 0 failed / 0 skipped |
| Browser E2E | 64 passed / 6 skipped / 0 failed | 65 passed / 5 skipped / 0 failed |
| New six-page + Back navigation E2E | Passed | Passed |
| Owner edit/save after page traversal | Passed | Passed |

- [CountFlow Counter Quality #51656881514 — SUCCESS](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/51656881514).
- [CountFlow quality gate #51656881418 — SUCCESS](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/51656881418).
- The first run on the UI-only commit `ef2d6d7` exposed one legacy test expectation: the KPI modal button was expected to be visible on the section home. It now correctly opens the KPI page first. The failed first-run evidence remains auditable: [Counter #51656416885](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/51656416885) and [Quality gate #51656416870](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/51656416870). Both workflows passed on the corrected test head `cb39d9d`.

## 6. Safety and acceptance limits

- **Database / Supabase:** no DDL, DML, migrations, RLS, GRANT, RPC-definition, or permission writes. No application data written.
- **Auth / Storage:** no writes.
- **Golden QA:** NOT RUN. No persistent QA fixtures created; `QA_P3` and `QA_G8` untouched.
- **Live Owner acceptance:** real authenticated Owner `CLICK_OK` NOT RUN. The automated edit/navigation/save test uses the established in-memory Supabase mock. The Quality Gate browser run uses the published Pages frontend but does not authenticate with a real Owner account in this flow.
- **Supervisor acceptance:** real authenticated Supervisor login remains NOT VERIFIED; the role E2E scenario is mock-based.
- **G8:** remains PARTIAL. This navigation correction does not close G8.

## 7. Final status

**CONFIRMED:** the default Operation Edit view is a section home with six choices. Every choice opens its own in-app page with a Back button at the top. Returning preserves the live form state. Both CI workflows and the full Browser E2E suites passed on `cb39d9d`.

**NEXT:** Owner visual acceptance on the real authenticated Admin workspace. Keep Golden QA and G8 restrictions in force.

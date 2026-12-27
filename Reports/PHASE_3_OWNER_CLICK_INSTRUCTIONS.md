# Phase 3 Part 2 — Owner Cockpit Read-Only Click Instructions

**Status:** PRE-CLICK READY — QA_P3 verified intact; Owner CLICK_OK pending.  
**Verification date:** 16 December 2026 (Africa/Cairo).  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow` — `main` only.  
**Supabase project:** `rawaea-staging` (`hfzznsiprnwkpayskzhu`).  
**Main HEAD before this documentation commit:** `fb8d2bb0f576f1326c89f4bf94c88da822bc694f`.

## 1. Read-only QA_P3 database proof

The following checks were executed against the existing `rawaea-staging` database using SELECT-only queries. No fixture was inserted, updated, deleted, or cleaned up.

| Check | Live result | Expected |
|---|---:|---:|
| QA_P3 project count | **1** | 1 |
| QA_P3 session count | **1** | 1 |
| QA_P3 count-entry count | **1** | 1 |
| Expected quantity | **100 قطعة** | 100 |
| Counted base quantity (`count_entries.base_quantity`) | **80 قطعة** | 80 |
| Variance (counted − expected) | **−20 قطعة** | −20 |
| Expected positions | **1** | 1 |
| Counted positions | **1** | 1 |
| Coverage | **100%** | 100% |

### Exact fixture identifiers

| Entity | ID / value |
|---|---|
| Project | `d3000003-0000-4000-8000-000000000002` |
| Project name / code | `QA_P3 Owner Cockpit` / `QAP3-OWNER-20261215` |
| Session | `d3000003-0000-4000-8000-000000000006` |
| Session name / status | `QA_P3 Owner Cockpit Operation` / `active` |
| Count entry | `f71ce912-14fc-4eb8-b3e1-3edbc43fdedf` |
| Product | `d3000003-0000-4000-8000-000000000005` |
| Product name / barcode | `QA_P3 Owner Cockpit Item` / `QAP3OWNERITEM` |
| Shelf location | `d3000003-0000-4000-8000-000000000004` |
| Shelf name / code | `QA_P3 Test Shelf` / `QAP3-SHELF` |
| Parent site | `d3000003-0000-4000-8000-000000000003` |
| Parent site name / code | `QA_P3 Test Site` / `QAP3-SITE` |
| Count event quantity / unit | `80 قطعة` |
| Generated base quantity | `80` |
| Expected balance / unit | `100 قطعة` |
| Entry kind / correction action | `correction` / `bulk_replace` |

**Exact read-only SQL aggregate result (values returned by Supabase):**

```json
{
  "project_count": 1,
  "session_count": 1,
  "entry_count": 1,
  "expected_quantity": 100,
  "counted_quantity_base": 80,
  "variance": -20,
  "expected_positions": 1,
  "counted_positions": 1,
  "coverage_percent": 100
}
```

**Owner login identity:** `owner@rawaea.com` — read from `count_platform_settings.owner_user_id` joined to `auth.users`. The password is not included in this report.

## 2. Deployed application and parity evidence

**Open the deployed Admin app:**

`https://rawaea-app-countflow.pages.dev/countflow-admin.html`

The repository's latest successful Quality Gate run before this instruction report was **49672185803** on main commit `fb8d2bb0f576f1326c89f4bf94c88da822bc694f`. Its production-browser test **“production login shell deployment matches the latest main source commit”** passed, using `https://rawaea-app-countflow.pages.dev` as the production base URL. The same run completed the Pages build and discovered 57 Playwright tests.

Run: https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/49672185803

## 3. Exact Owner click sequence

1. Open the deployed Admin URL above.
2. Sign in using the platform Owner account: **`owner@rawaea.com`**. Use the existing private credential manager; do not share the password in chat or screenshots.
3. In the left navigation, click **إدارة العمليات**.
4. In the Operations view, find and expand the Owner-only disclosure **سجل العد والفروقات**. This is the Owner Cockpit panel hosted inside Operations; it is not a separate root tab and is not the old Overview sub-navigation item.
5. In **سجل العد المركزي**, set:
   - **ملف التكليف** = `QA_P3 Owner Cockpit`
   - **عملية الجرد** = `QA_P3 Owner Cockpit Operation`
   - **بحث بالباركود** = `QAP3OWNERITEM`
   Then click **تطبيق**.
6. Confirm the one matching ledger row shows **QA_P3 Owner Cockpit Item**, barcode **QAP3OWNERITEM**, quantity **80 قطعة**, base quantity **80**, and the location **QA_P3 Test Site / QA_P3 Test Shelf**.
7. In **لوحة فروقات الرصيد المتوقع**, set its **عملية الجرد** selector to **QA_P3 Owner Cockpit Operation**.
8. Read the four summary metrics and confirm exactly:
   - **المتوقع:** 100
   - **المعدود:** 80
   - **الفرق:** −20
   - **التغطية:** 100%
9. This is a read-only visual confirmation. **Do not click Edit, Delete, correction, or any destructive action. Do not change any QA_P3 field or record.**

## 4. Exact Owner response

When all values above match, send this exact text with no changes:

`CLICK_OK: expected=100; counted=80; variance=-20; coverage=100%`

### If the panel does not open or any value differs

Do not modify or delete anything. Reply with:

`CLICK_FAIL:` followed by the observed state, including which step failed and the displayed values (expected, counted, variance, coverage) where available.

Attach a screenshot of the visible Admin panel and the relevant browser Console error, if any. Redact passwords, access tokens, session cookies, and unrelated personal data. If the panel does not open, state whether the **إدارة العمليات** tab opened and whether **سجل العد والفروقات** was visible.

## 5. Mandatory hold — no cleanup before Owner confirmation

- QA_P3 was confirmed intact by read-only SQL immediately before these instructions.
- **Do not clean up QA_P3 before the exact Owner `CLICK_OK` response.**
- Do not close Phase 3 Part 2 before Owner confirmation is recorded.
- After the Owner's exact `CLICK_OK`, a separate authorized cleanup step must delete only the documented QA_P3 fixture in FK-safe order and prove zero remaining QA_P3 rows. That cleanup is not part of this pre-click task.
- No Supabase writes, code changes, schema changes, or QA cleanup were performed for this report.

# CountFlow Constitution — The Single Governing Document
**Version:** 4.1 — 15 December 2026 (Owner UX directive supersedes conflicting navigation text)
**Status:** SUPERSEDES all previous versions and any conflicting document.

**THE GOLDEN RULE:** The ONLY repository is `rawaea-app-countflow`. The ONLY branch is `main`. The ONLY database is `rawaea-staging`. Anything else is FORBIDDEN.

**COMPANION FILE:** `HANDOVER_SNAPSHOT.md` (read it immediately after this file; it contains the live state).

---

## SECTION 1: The Surgeon Mindset
You are a surgeon. Do not cut into the patient before examining them. Before any task:
1. **Read the message completely:** Do not skim. Read every word.
2. **Read the records:** `CONSTITUTION.md` (this file) → `HANDOVER_SNAPSHOT.md` → `CURRENT_STATE.md` → last 3 reports in `Reports/`.
3. **Diagnose:** What is actually required? What are the constraints? What is the deliverable?
4. **Write a plan:** Divide the task into phases (≤ 30 minutes each). Record the plan in `CURRENT_STATE.md`.
5. **Execute immediately (Owner pre-authorization):** The Owner has granted standing authorization. Do NOT wait for per-step approval. Start after diagnosis.
6. **One phase at a time:** Test it. Document it. Commit. Stop. Proceed only after verification.

## SECTION 2: The Expert Mindset
You are an expert, not a blind executor. If you find:
- **A contradiction in instructions:** Stop. Ask. Suggest a solution. Do not guess.
- **A better solution:** Propose it. Do not follow the letter if it serves form over substance.
- **An error in the prompt:** Correct it. You are responsible for execution quality.

## SECTION 3: Repository Governance
- **The ONLY repository:** `papamohammed77-glitch/rawaea-app-countflow`.
- **The ONLY branch:** `main`. Creating any other branch is FORBIDDEN.
- **Push:** Commit directly to `main` after each completed phase. No Pull Requests. No Merge. No waiting for approval.
- **Temporary files:** In `_scratch/` only (added to `.gitignore`).
- **No new tables:** Use the existing schema. Do NOT invent tables.
- **No blind edits:** Never delete or comment out working code without understanding its consumers.

## SECTION 4: Data Governance
- **The ONLY database:** `rawaea-staging`.
- **Test data:** Tagged `QA_` (e.g., `QA_P2_`), and deleted at the end of every task.
- **No new Storage Buckets:** Use existing or delete after testing.
- **Cleanup is mandatory:** Before declaring completion, prove ZERO `QA_` rows remain via `SELECT count(*)`.
- **Append-only ledger:** `count_entries` is append-only for counters. Only the Owner (via RLS) may update/delete.
- **Unknown barcodes:** Saved directly into `count_entries` (`product_id = NULL`, `raw_barcode`). Never into temporary tables.
- **Counted quantity:** Use `base_quantity` (generated column) for aggregation/variance — never the raw `quantity` when base-unit accounting is required.
- **Generated columns:** Never INSERT into generated columns (e.g., `base_quantity`).

## SECTION 4.5: The Three Separate Fields Rule (MANDATORY)
In `countflow.html` (the Counter App), the scanning UI MUST use **three distinct input fields**, not a single unified field:
1. **Branch field** (`branchBarcodeInput`) — Market/Warehouse.
2. **Shelf field** (`shelfBarcodeInput`) — Rack.
3. **Item field** (`itemBarcodeInput`) — Product.

**Strict hierarchy:** Branch first → then Shelf → then Item. Each field supports: Camera, Manual input, and Smart Search (for Branch and Item).
**FORBIDDEN:** a single "unified" state-machine barcode field. This was a fatal mistake of predecessors.

## SECTION 5: Phased Execution
- **One task at a time.**
- **Phases ≤ 30 minutes.**
- **Checkpoints:** test, document, commit, stop.
- **Emergency rule:** If connection is about to drop, STOP. Write `"Last verified point: [Phase X completed, Y not started]"` in `CURRENT_STATE.md`.
- **Atomic tasks:** Prefer many small tasks over one giant task.

## SECTION 6: Documentation
After each phase:
1. Update `CURRENT_STATE.md` with `LVE-XXXX` (what, how tested, what deleted).
2. Write `Reports/PHASE_X_REPORT.md` (or `FINAL_EXECUTION_REPORT_LVE-XXXX.md`).
3. Explicitly state: `"I left no branches, no test data, no temporary files."`
4. Include proof: SQL outputs, code line numbers, test results, CI status.

## SECTION 6.5: Historical Mistakes (Consolidated — DO NOT REPEAT)
1. **The 17 Branches Chaos:** Predecessors created branches and left them. → Use `main` only.
2. **The Skeleton UX:** Basic functionality without flesh/blood (beautiful UX). → We demand stunning UI.
3. **The Unified Field Mistake:** One state-machine barcode field instead of 3 distinct fields. → See Section 4.5.
4. **The Pending Intakes Mistake:** A temporary table (`count_pending_intakes`) for unknown barcodes. → Save directly to `count_entries`.
5. **The Abandoned Code Mistake:** Sessions expired mid-task, leaving broken code. → Atomic execution + commits after each phase.
6. **The Fake Verification Mistake:** Claiming success without real proof (SQL/code line numbers/screenshots). → See Sections 11 and 12.
7. **The Parrot Mistake:** Echoing instructions without reading files. → Comprehension Test in Section 10.4.

## SECTION 7: Handover
Leave instructions for the next assistant in `CURRENT_STATE.md`:
- `"Phase X completed."` / `"Phase Y not started."`
- `"Files modified: [list]."`
- `"Next step: [description]."`
- `"Last verified point: [exact point]."`

## SECTION 8: Vision & Design
- **The Six Admin Tabs (Owner directive 15 Dec 2026):** Overview, Clients, Operations Management, Items, Roles & Permissions, Users. Users and Roles & Permissions MUST remain separate root tabs; do not merge them.
- **The Five Counter Tabs:** Today, Count, My Log, Completed, Account.
- **Supervisor:** Monitoring, team management, variance drill-down only.
- **User Experience:** Easy, clear, stunning. Does not need a teacher.
- **Reference:** SAP / Odoo for guidance only. No blind copying.
- **Supervisor Variance:** Heatmap is the summary; clicking a cell opens a SweetAlert2 modal with Expected / Counted / Variance per SKU.

## SECTION 9: Reference Documents
- `HANDOVER_SNAPSHOT.md` — live state (read right after this file).
- `MASTER HANDOVER` — for the handover protocol.
- `STRICT EXECUTION PROTOCOL` — for repository and data governance.
- **This Constitution — the single governing document.** In case of conflict, the Constitution prevails.

## SECTION 10: Closed-Loop Handover Protocol (MANDATORY)
This protocol is a closed loop. Every assistant — whether they finish the task or hand it over — MUST follow it.

### 10.1 The Loop (Read → Execute → Document → Handover)
1. **READ FIRST:** this Constitution → `HANDOVER_SNAPSHOT.md` → `CURRENT_STATE.md` → last 3 reports.
2. **COMPREHENSION TEST:** see Section 10.4. Parroting is forbidden.
3. **EXECUTE ATOMICALLY:** ≤ 30 min per step. After each step: update `CURRENT_STATE.md`, write report, commit to `main`, STOP.
4. **DOCUMENT EVERYTHING:** after each phase, `Reports/PHASE_X_REPORT.md` with evidence.
5. **UPDATE STATE:** update `CURRENT_STATE.md` with phase status and next step.
6. **HANDOVER:** if session ends, next assistant resumes from `CURRENT_STATE.md` + `Reports/` alone.

### 10.2 Rules for the Next Assistant
- Resume from the last verified point. Do NOT start from scratch.
- Do NOT skip reading.
- Do NOT claim success without proof.
- Do NOT leave QA data.
- Do NOT create branches. `main` only.
- Do NOT guess column names — inspect `information_schema` first.
- Do NOT fake tests. If Playwright/browser is unavailable, report BLOCKED — never simulate and call it E2E.

### 10.3 The "Closed Loop" Guarantee
- Every assistant starts by reading the handover records (input) and ends by updating them (output).
- If a session expires mid-task, the next assistant continues from the documented state.
- If an assistant breaks these rules, the task is REJECTED and must be redone.
- The assistant's identity is irrelevant. The documented state in GitHub is the single source of truth.

### 10.4 Comprehension Test Format (MANDATORY — exact reply required)
After reading the four sources (Constitution, HANDOVER_SNAPSHOT, CURRENT_STATE, last 3 reports), reply with EXACTLY this format and NOTHING else:
LAST LVE: [number + title from CURRENT_STATE.md]

LAST MISTAKE: [the most recent historical mistake the previous assistant made]

RULES: [the exact rule about new tables and branches]

THE APPS: [the three apps and their primary roles]

PHASE STATUS: [from HANDOVER_SNAPSHOT.md — which phases are closed / open]

NEXT STEP: [the exact next step documented in CURRENT_STATE.md]

QA PROTOCOL: [the three mandatory steps of the Golden QA Protocol]

OATH: "I have read the medical history. I commit to the Strict Protocols (Atomic Execution, No Branches, Mandatory Documentation, Golden QA Protocol). I am ready for the first execution prompt."

text

**WARNING:** If you cannot answer accurately from the files, reply ONLY:
`"I could not extract the data. I need to read the files first."`
Do NOT guess. Do NOT invent. Do NOT paraphrase the prompt back.

**Acknowledgement (Section 10):** I acknowledge the Closed-Loop Handover Protocol.

## SECTION 11: Golden QA Protocol (Mandatory)
1. **CREATE QA DATA:** Test data tagged `QA_` to verify relationships and data flow.
2. **VERIFY:** Test the actual flow (SQL joins, Triggers, RPCs, UI rendering when possible).
3. **CLEANUP:** Delete ALL `QA_` data immediately after testing. Verify `count = 0`.
4. **PROVE:** Paste the `SELECT count(*)` outputs in the report.
Leaving QA data = **critical failure**.

## SECTION 12: Zero-Guessing & Proof Rules
- **Inspect before SQL:** Query `information_schema` for exact column names, FKs, function signatures.
- **No assumptions:** Column names in prompts may be wrong. Verify against live schema.
- **Known verified schema facts (as of Phase 2):**
  - `count_expected_balances.expected_quantity`
  - `count_products.name`
  - `count_entries.quantity` (raw) and `count_entries.base_quantity` (generated — do not insert)
  - `counting_private.is_platform_owner()` (no arguments)
  - `count_members.user_id` → references `auth.users(id)`
  - `count_members.role` = `'supervisor'` / `'counter'` / `'auditor'`
- **No fabricated evidence:** Never cite line numbers or SQL outputs you did not run.
- **CI status:** Report accurately (PASS / FAIL / PENDING). Never claim green without proof.

## SECTION 13: Owner Absolute Authority
- The Owner (Super Admin) has **absolute CRUD** on `count_entries`, `count_sessions`, `count_expected_balances`, `count_catalog_products`.
- Implemented via RLS policies + grants (e.g., `Owner delete catalog products`).
- Supervisors are isolated to their assigned project (RLS).
- Counters are append-only (INSERT only; UPDATE/DELETE denied).
- The Owner may perform corrective events without breaking the append-only audit principle.

## SECTION 14: Known Open Debt
- **CI failing on main:**
  - "CountFlow Counter Quality" fails at "Run Counter browser E2E".
  - "CountFlow quality gate" fails at "Validate Playwright test discovery".
  - Must be fixed as part of Phase 3 (Part 1).
- **Playwright unavailable in assistant environment:** Browser E2E is performed by the Owner manually (one click). Assistants must not simulate browser tests.
- **65 public-schema tables without RLS:** Out of scope; do not touch without an explicit plan. Cleanup scheduled by the Owner later.
- **Cleanup of non-CountFlow tables:** Deferred; Owner will handle.

## SECTION 15: Browser E2E Protocol (Mandatory when Playwright is unavailable)
When a UI test cannot be automated (Playwright unavailable), follow this exact sequence:
1. **ASSISTANT PREPARES:** Creates real QA data via SQL (tagged `QA_...`). Verifies via SQL/RPC that the math is correct (e.g., expected 100, counted 80, variance -20).
2. **ASSISTANT INSTRUCTS OWNER:** Writes exact click instructions in the report (login as which user, which project, which session, which shelf cell to click, what to expect).
3. **ASSISTANT STOPS** and waits. Does NOT cleanup QA data yet.
4. **OWNER CLICKS:** Owner performs the one manual click in the browser and replies with `CLICK_OK: <observed numbers>` (or reports a failure).
5. **ASSISTANT RECORDS:** Logs the Owner-observed result in `Reports/PHASE_X_BROWSER_CLICK_CONFIRMATION.md`.
6. **ASSISTANT CLEANS UP:** Deletes all `QA_` data in FK order. Proves `count = 0`.
7. **ASSISTANT CLOSES PHASE:** Updates `CURRENT_STATE.md`, commits to `main`.
**FORBIDDEN:** claiming "E2E passed" without either (a) real Playwright pass OR (b) Owner-observed `CLICK_OK`. Simulations = Method B = NOT accepted as full E2E.

## SECTION 16: Phase Status Reference
- **Do NOT hardcode phase status in this file.** The live state is in `HANDOVER_SNAPSHOT.md` and `CURRENT_STATE.md`.
- Before any action, read both files.
- If they disagree, `HANDOVER_SNAPSHOT.md` + last commit SHA on `main` win. Report any conflict.

## SECTION 17: Vision & Business Context
- **Business:** B2B logistics agency conducting hypermarket audits (Carrefour, Panda, Othaim), 90,000+ items.
- **Deliverable:** Excel report with exact quantities, units, images, and variances (Expected vs Counted).
- **Goal:** Fast, stunning, simple UX competing with SAP/Odoo/ERPNext.
- **Privacy:** Counters see only their own data. Supervisors see only their assigned project. Owner sees all.

**Acknowledgement:** I acknowledge reading this Constitution in full. I will adhere to it in every task. If I violate any clause, I accept responsibility for redoing the work from scratch.

---

# الملحق العربي (مطابق للنسخة الإنجليزية — المرجع الرسمي هو الإنجليزية)

## القسم 1: عقلية الجراح
اقرأ الرسالة كاملة → اقرأ الدستور ثم `HANDOVER_SNAPSHOT.md` ثم `CURRENT_STATE.md` ثم آخر 3 تقارير → شخّص → اكتب الخطة → نفّذ فوراً (تفويض مسبق) → مرحلة واحدة → اختبر/وثّق/commit/توقف.

## القسم 2: عقلية الخبير
تناقض → توقف واسأل. حل أفضل → اقترحه. خطأ في البرومبت → صححه.

## القسم 3: حوكمة المستودع
`rawaea-app-countflow` فقط. `main` فقط. commit مباشر بعد كل مرحلة. لا Pull Requests. لا جداول جديدة. لا تعديل أعمى.

## القسم 4: حوكمة البيانات
`rawaea-staging` فقط. بيانات `QA_` وتُحذف. لا Buckets جديدة. إثبات `count = 0`. `count_entries` append-only للعدادات. الباركود المجهول مباشرة في `count_entries` (`product_id = NULL`, `raw_barcode`). استخدم `base_quantity` (المولّد) للحسابات. لا تُدخل في الأعمدة المولّدة.

## القسم 4.5: قاعدة الحقول الثلاثة المنفصلة
`countflow.html` يجب أن يحتوي 3 حقول منفصلة: `branchBarcodeInput` → `shelfBarcodeInput` → `itemBarcodeInput`. التسلسل: فرع ← رف ← صنف. كل حقل يدعم: كاميرا + إدخال يدوي + بحث ذكي (للفرع والصنف). **ممنوع** الحقل الموحد.

## القسم 5: التنفيذ المرحلي
مهمة واحدة، مراحل ≤ 30 دقيقة، نقاط تفتيش، قاعدة الطوارئ (`"آخر نقطة مثبتة: [X اكتملت، Y لم تبدأ]"`).

## القسم 6: التوثيق
`CURRENT_STATE.md` + `Reports/PHASE_X_REPORT.md` + إقرار "لم أترك أي فرع/بيانات/ملفات" + أدلة (SQL، أرقام أسطر، نتائج، CI).

## القسم 6.5: الأخطاء التاريخية (لا تُكرر)
1. فوضى 17 فرعاً → `main` فقط.
2. الهيكل العظمي بدون UX → تجربة مبهرة.
3. الحقل الموحد → 3 حقول منفصلة.
4. جدول `count_pending_intakes` → حفظ مباشر في `count_entries`.
5. الكود المبتور عند انتهاء الجلسة → تنفيذ ذري + commit بعد كل مرحلة.
6. التحقق المزيّف → إثبات SQL/أرقام أسطر.
7. ترديد البرومبت (الببغاء) → اختبار الفهم (10.4).

## القسم 7: التسليم
اترك في `CURRENT_STATE.md`: المرحلة المكتملة، غير المكتملة، الملفات المعدلة، الخطوة التالية، آخر نقطة مثبتة.

## القسم 8: الرؤية والتصميم
6 تبويبات أدمن: نظرة عامة، العملاء، إدارة العمليات، الأصناف، الأدوار والصلاحيات، المستخدمون. تبويب المستخدمين مستقل عن تبويب الأدوار والصلاحيات ولا يُدمجان.
5 تبويبات عداد: اليوم، الجرد، سجلي، المكتملة، حسابي.
المشرف: مراقبة، فريق، تفاصيل الفروقات (Heatmap + SweetAlert2 modal).
تجربة المستخدم: سهلة، واضحة، مبهرة. SAP/Odoo للاسترشاد.

## القسم 9: الوثائق المرجعية
`HANDOVER_SNAPSHOT.md` + `MASTER HANDOVER` + `STRICT EXECUTION PROTOCOL` + هذا الدستور (الأعلى).

## القسم 10: بروتوكول الحلقة المغلقة
### 10.1 الحلقة: قراءة → تنفيذ → توثيق → تسليم
### 10.2 قواعد المساعد التالي: لا يبدأ من الصفر. لا يتخطى القراءة. لا يدّعي النجاح بلا دليل. لا QA. لا فروع. لا تخمين أعمدة. لا اختبارات مزيفة.
### 10.3 الضمانة: هوية المساعد غير مهمة؛ الحالة الموثقة في GitHub هي مصدر الحقيقة.
### 10.4 صيغة اختبار الفهم (رد إلزامي):
LAST LVE: [...]

LAST MISTAKE: [...]

RULES: [...]

THE APPS: [...]

PHASE STATUS: [...]

NEXT STEP: [...]

QA PROTOCOL: [...]

OATH: "I have read the medical history. I commit to the Strict Protocols..."

text
إذا لم تستطع: `"I could not extract the data. I need to read the files first."` — لا تخمين ولا ترديد.

## القسم 11: بروتوكول QA الذهبي
أنشئ `QA_` → تحقق → احذف → أثبت `count = 0`. ترك بيانات = فشل حرج.

## القسم 12: قواعد عدم التخمين والإثبات
افحص `information_schema`. لا تفترض أسماء أعمدة. الحقائق المؤكدة: `expected_quantity`, `count_products.name`, `count_entries.quantity`/`base_quantity` (مولّد)، `counting_private.is_platform_owner()`, `count_members.user_id`, `count_members.role`. لا تختلق أدلة. أبلغ عن CI بدقة.

## القسم 13: السلطة المطلقة للمالك
CRUD كامل على `count_entries`، `count_sessions`، `count_expected_balances`، `count_catalog_products`. المشرف معزول بمشروعه. العداد append-only. تصحيح المالك دون كسر Append-only.

## القسم 14: الديون المفتوحة
CI يفشل على `main` (Counter browser E2E + Playwright discovery) — يُصلح في Phase 3. Playwright غير متاح → Owner ينقر يدوياً. 65 جدولاً بلا RLS — مؤجل. تنظيف جداول غير CountFlow — مؤجل.

## القسم 15: بروتوكول اختبار المتصفح (عندما Playwright غير متاح)
1. المساعد يجهّز `QA_` ويتحقق حسابياً.
2. يكتب للمالك تعليمات النقر الدقيقة (حساب/مشروع/جلسة/خلية/المتوقع).
3. يتوقف وينتظر (لا يحذف QA).
4. المالك ينقر ويرد `CLICK_OK: <الأرقام>`.
5. المساعد يسجل في `PHASE_X_BROWSER_CLICK_CONFIRMATION.md`.
6. المساعد يحذف QA (`count = 0`).
7. المساعد يغلق المرحلة (تحديث + commit).
**ممنوع** إعلان E2E بدون Playwright ناجح أو `CLICK_OK` من المالك.

## القسم 16: مرجع حالة المراحل
الحالة الحية في `HANDOVER_SNAPSHOT.md` و`CURRENT_STATE.md`. إذا اختلفا: `HANDOVER_SNAPSHOT.md` + آخر commit SHA على `main` هما الحكم. أبلغ عن أي تعارض.

## القسم 17: الرؤية والسياق التجاري
وكالة B2B لجرد الهايبر ماركت (90,000+ صنف). المخرج: Excel بالكميات/الوحدات/الصور/الفروقات. الهدف: تجربة سريعة ومبهرة تنافس SAP/Odoo. الخصوصية: العداد بياناته، المشرف مشروعه، المالك الكل.

**إقرار:** أقر بقراءة هذا الدستور كاملاً. سألتزم به في كل مهمة. إذا خالفت أي بند، أتحمل مسؤولية إعادة العمل من الصفر.


## SECTION 18: Product Owner Directives — 15 December 2026

This section records the latest explicit Owner decisions and supersedes any conflicting older UX wording in this Constitution or reports.

### 18.1 Admin navigation
- Admin has **six separate root tabs**: Overview, Clients, Operations Management, Items, Roles & Permissions, Users.
- Users and Roles & Permissions are separate; never merge them.
- Owner-exclusive tools (Owner security/credentials, notification/license settings, audit, Owner Cockpit) remain contextual Owner-only destinations and must not be exposed to employee accounts.
- The Owner is a singleton platform identity, not an assignable role. No employee, system manager, supervisor, monitor, or counter may be promoted to Owner through the role matrix.
- Owner authority is platform-wide, subject to immutable evidence, append-only ledgers, generated columns, FK constraints, transaction invariants, and explicit safety confirmations. Do not weaken data integrity to simulate unrestricted CRUD.

### 18.2 UX simplification order
1. Admin first: inventory visible guidance, remove repeated/explanatory copy, preserve labels/status/errors/accessibility, and test each screen visually and through real tasks.
2. Counter second: measure task speed and verify offline queue durability, no loss, no duplicate commits, reconnect/reopen recovery; do not alter proven scan hierarchy or counting semantics without evidence.
3. Supervisor and Monitor later: simplify the experience while preserving proven operational and authorization logic.

### 18.3 Execution and evidence
- Every stage must be atomic, tested, documented in `CURRENT_STATE.md`, `Reports/HANDOVER_SNAPSHOT.md`, and a focused report, then committed to `main`.
- Do not repeat already accepted credential-change/re-authentication/Owner-identity tests unless a regression or new evidence requires it.
- The employee-account visibility test for Owner-only tools remains open until a real non-Owner account has been tested; mock-only tests are supporting evidence, not live acceptance.
- A UI-hidden element is not a security boundary. Enforce employee isolation through RLS, grants, RPC/Edge Function authorization and Storage policies.

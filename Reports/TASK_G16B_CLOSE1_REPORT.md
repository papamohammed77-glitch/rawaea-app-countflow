# تقرير TASK G16B-CLOSE-1 — إغلاق إصلاحي الاختبارات والتحقق

**التاريخ:** 2026-12-30  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow`  
**الفرع:** `main` فقط  
**خط أساس الاسترداد:** `280ebfbf8407e16871e2e5470d707680f04ab0f0`  
**HEAD الاختبارات وGolden QA:** `54f81b9a35482abebd2894091dfe9922296e9bda`

## 1. النتيجة التنفيذية

- **Assertions:** 2/2 مصححة، مع الحفاظ على نية الاختبارين وعدم حذف فحوص السلوك.
- **Quality Gate:** SUCCESS — run `52832807922` (#1914).
- **Counter Quality:** SUCCESS — run `52832807901` (#1155).
- **Unit / Source:** 391/391 PASS في كل Workflow، 0 FAIL، 0 SKIP.
- **Browser E2E:** Quality = 79 PASS / 0 FAIL / 5 SKIP؛ Counter = 77 PASS / 0 فشل نهائي / 6 SKIP / 1 FLAKY نجح في retry.
- **M-01 → M-11:** PASS على HEAD المذكور؛ لا توجد إخفاقات في اختبارات تلك المعالم.
- **Golden QA:** PASS على `rawaea-staging`؛ `QA_G16B_` residual rows = 0.
- لم يتغير أي ملف تطبيق، ولم تُعد بناء واجهات Bottom Navigation أو Mobile Cards أو Shared Sheets. لا migrations أو schema changes أو جداول جديدة.

## 2. PHASE 0 — تشخيص الفشلين

### الاختبار الأول — Workspace boundary

**الموضع القديم:** `tests/unit/countflow-quality.test.mjs:5616`، داخل الاختبار `Supervisor task workspaces separate monitoring, team exceptions and performance...`.

- الـassertion القديم كان يبحث عن `</section></main><div id="entryDetailModal"`، ويشترط أن يأتي هذا العنصر مباشرة بعد حاوية التطبيق.
- هذا DOM لم يعد العقد الحالي بعد دمج النوافذ في الغلاف المشترك.
- **DOM الفعلي المؤكد:** `Countflow-supervisor.html:323` يبدأ `#supervisorSheet` بعد التطبيق؛ `#supervisorSheetBody` عند :331؛ و`#entryDetailModal` عنصر داخله عند :332.
- لذلك كان الفشل في محدد بنيوي قديم، لا في فقدان عنصر التفاصيل أو تعذّر فتحه.

### الاختبار الثاني — Shared Sheet class contract

**الموضع القديم:** `tests/unit/countflow-quality.test.mjs:6961`، داخل اختبار Phase 3.

- الـassertion القديم كان يفرض على كل View الصنف الحرفي `supervisor-sheet-view hidden`.
- **DOM الفعلي:** `Countflow-supervisor.html:347` يحمل `#missionTeamDialog` الأصناف `supervisor-sheet-view hidden mission-team-sheet`.
- الصنف الإضافي مقصود لتنسيق فريق المهمة، ولا يغيّر View contract أو آلية الفتح والإغلاق.
- آلية الفتح عند :381–398، والإغلاق عند :400–418، وEscape/keyboard handling عند :419–428.

**الاستنتاج:** الفشلان كانا stale source assertions. لم يظهر دليل على خلل وظيفي في الـDOM أو controller.

## 3. PHASE 1 — الإصلاحان

Commit: `ed820a983e219d6b0ddf0126d2558798ed3f8d25`  
Message: `test(supervisor): align 2 stale assertions to shared sheet + mission-team-sheet`

| الموضع | قبل | بعد |
|---|---|---|
| Unit test قرب :5615 | البحث عن `entryDetailModal` خارج shared shell | تحديد بداية ونهاية `supervisorSheet` والتحقق أن `entryDetailModal` داخله، مع بقاء ترتيب Tabs/Navigation وفحوص Workspaces |
| Unit test قرب :6963–6980 | فرض class واحدة على الـViews الثلاثة | إبقاء assertion على entry/rotation، وفحص class الدقيقة لـ`missionTeamDialog` بما فيها `mission-team-sheet`، والتحقق من إظهار/إخفاء الـViews والغلاف واستدعاء open controller |

لم تُحذف أي assertions أخرى من الاختبارين، ولم يتم تحويلها إلى assertions أضعف.

**نتيجة التنفيذ:** كلا CI workflows شغّلا `node --test tests/unit/countflow-quality.test.mjs` وأعادا 391/391 PASS.

> لم يُنفذ `npm test` داخل clone محلي مستقل؛ مستودع المشروع لم يكن mounted محليًا في بيئة التنفيذ. البديل المنفذ والموثق هو أمر Node نفسه داخل Quality وCounter CI، وقد مرّ 391/391 في الاثنين.

## 4. PHASE 2 — CI وBrowser E2E الفعلي

### Quality Gate

- Run: [52832807922](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/52832807922)
- Commit: `54f81b9a35482abebd2894091dfe9922296e9bda`
- Conclusion: **SUCCESS**.
- Unit/Source: 391 PASS / 0 FAIL / 0 SKIP.
- Chromium Browser E2E: 79 PASS / 0 FAIL / 5 SKIP / 0 FLAKY.
- تم تنفيذ خطوة `Run public production browser E2E` فعليًا؛ ليست skipped.

### Counter Quality

- Run: [52832807901](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/52832807901)
- Commit: `54f81b9a35482abebd2894091dfe9922296e9bda`
- Conclusion: **SUCCESS**.
- Unit/Source: 391 PASS / 0 FAIL / 0 SKIP.
- Chromium Browser E2E: 77 PASS / 0 فشل نهائي / 6 SKIP / 1 FLAKY.
- الاختبار الوحيد المصنف FLAKY هو Counter status bar عند `tests/e2e/smoke.spec.ts:3915`؛ فشل في المحاولة الأولى بسبب عدم تحديث `#location` ثم نجح في retry. هذا الاختبار خارج نطاق G16-B، ولم نعدّل Counter أو نوسّع نطاق المهمة لإصلاحه.

### اختبارات G16-B التي نُفذت في المتصفح

- `tests/e2e/smoke.spec.ts:1854` — Supervisor workspace: Today/Operations/Team/KPI، التنقل بلوحة المفاتيح، تدوير الفريق، و4 KPI cards.
- `:2097–2141` — فتح Mission Team داخل Shared Sheet، احتواء التركيز، Swipe expand/collapse، الإغلاق، واستعادة التركيز إلى الزر المشغّل.
- `:2143–2354` — بحث مرشحي الفريق بالاسم/username/email، حالات المرشحين، الإضافة، والمحافظة على التاريخ.
- `:1952–2095` — Team tabs: الإضافة/الإزالة، نطاق المواقع، السجل، والحضور فقط.

## 5. PHASE 3 — Golden QA_G16B_

Commit: `54f81b9a35482abebd2894091dfe9922296e9bda`  
File: `tests/QA_G16B_bottom_nav_sheets_rollback.sql`

تم تشغيل الملف على `rawaea-staging` / `hfzznsiprnwkpayskzhu`.

**فحوص SQL داخل المعاملة:**
- التحقق من وجود عقود RPC المستخدمة في Team/rotation/KPI/heatmap/presence/waiver.
- التحقق من الجداول الموجودة `count_presence` و`count_session_team_members` و`count_entries`.
- التأكد من غياب legacy Supervisor device setter.
- مسح جميع جداول `public.count_%` قبل الاختبار وبعد ROLLBACK بحثًا عن `QA_G16B_`.
- واجهات UI (أربع Tabs، Shared Sheet، مجموعات Team، وKPI الأربع) دليلها المتصفح والاختبارات المصدرية؛ SQL لا يدّعي اختبار DOM.

**سجل التنفيذ:** `database_checked=postgres` · `qa_status=PASS` · `qa_g16b_residual_rows=0`.  
الملف نفذ `BEGIN` ثم `ROLLBACK` صراحةً؛ لم ينشئ بيانات دائمة أو أي schema object.  
**QA_G16B rows قبل التنفيذ = 0، وبعد ROLLBACK = 0.**

## 6. Regression Gate — M-01 → M-11

الحالة التالية بعد تشغيل Quality #1914 وCounter #1155 على HEAD `54f81b9a`:

| المعلم | الحالة | دليل الاختبار |
|---|---|---|
| M-01 | **PASS** | E2E `smoke.spec.ts:1449,1952` — scoped operation locations وTeam selectors |
| M-02 | **PASS** | E2E `:1952` — إضافة Counter وظهوره في roster؛ Unit `countflow-quality.test.mjs:537` |
| M-03 | **PASS** | E2E `:1741,1952` — إزالة العضو، Snapshot/history، وبقاء العضوية |
| M-04 | **PASS** | E2E `:1854` — استبدال العداد وتحديث roster قبل العرض |
| M-05 | **PASS** | E2E `:1952`؛ Unit `countflow-quality.test.mjs:595,6863` — presence only |
| M-06 | **PASS** | E2E `:3341`؛ Unit `:233,497` — device telemetry لا يمنع العد |
| M-07 | **PASS** | Unit `:2865,4711` — تعطيل shelf-photo capture مع بقاء barcode scan والتاريخ الخاص |
| M-08 | **PASS** | Unit `:910` — device waiver permission-gated؛ Golden QA السابق `QA_G16A4_device_removal_rollback.sql` |
| M-09 | **PASS** | Unit `:6878` — Storage Persist وWake Lock أثناء العد فقط والتحرير عند الإيقاف |
| M-10 | **PASS** | E2E `smoke.spec.ts:1449,1952`؛ Unit `countflow-quality.test.mjs:6841` — branch/site scoping |
| M-11 | **PASS** | Unit `countflow-quality.test.mjs:6935`؛ E2E `smoke.spec.ts:2143–2354` — platform smart search والخصوصية والإضافة |

كل اختبارات Unit/Source ذات الصلة دخلت في 391/391 PASS في كلا المسارين. لا توجد إخفاقات في اختبارات المعالم M-01 إلى M-11.

## 7. معالم G16-B الجديدة التي أُضيفت

أُضيفت M-12 إلى M-15 فقط لأن لها اختبارات ناجحة:

| المعلم الجديد | السلوك المثبت | دليل PASS |
|---|---|---|
| M-12 | Supervisor bottom nav بأربع وجهات، safe-area، focus-visible، وتنقل keyboard | Unit test #319؛ E2E `smoke.spec.ts:1854` |
| M-13 | Shared bottom sheet موحّد accessible، وفتح/إغلاق/Swipe/استعادة التركيز | Unit test #391؛ E2E `:2097–2141` |
| M-14 | Team مقسّم إلى 3 مجموعات: assignment / roster / history | Unit test #320؛ E2E `:1952–2095` |
| M-15 | KPI primary summary يعرض 4 metrics مع progressive details | Unit test #320؛ E2E `:1854–1937` |

**لم يُضف معلم Mobile Cards مستقل:** يوجد مصدر responsive/card markup واختبارات source، لكن لا يوجد في هذه المجموعة اختبار Browser مخصص يثبت Supervisor cards على viewport هاتف 390px. لذلك تبقى Phase 2 **PARTIAL**، ولا نسجلها PASS دون هذا الدليل.

**Option 1:** غير محدد كعنصر مسمى في سجل المعالم أو خط أساس الاسترداد؛ الحالة UNKNOWN ولم يُنشأ له milestone تخميني.

## 8. حالة مراحل G16-B بعد هذا الإغلاق

| المرحلة | الحالة الحالية |
|---|---|
| Phase 0 — docs-first baseline | DONE |
| Phase 1 — bottom navigation | DONE |
| Phase 2 — mobile cards | PARTIAL — يحتاج Browser viewport proof |
| Phase 3 — shared bottom sheets | DONE |
| Phase 4 — skeleton/loading/retry/pull-to-refresh | NOT_STARTED |
| Phase 5 — dark mode/accessibility polish | PARTIAL |
| Phase 6 — Team 3 groups + KPI 4 metrics | DONE |
| Phase 7 — competitive review / after scores | NOT_STARTED |
| Phase 8 — tests / Golden QA / CI / report | DONE |

لا rollback؛ التنفيذ هو FIX_PARTIAL المستمر. لا تعديل على Admin/Counter/Items/Clients/P1/D-01–D-04/G17/G18، ولا إعادة بناء لأي واجهة منفذة.

## 9. Rollback / UNKNOWN

- لا app source edits، ولا DB migrations، ولا schema/table changes، ولا بيانات QA دائمة.
- Golden SQL قرأ العقود الحالية داخل transaction ثم نفذ ROLLBACK؛ residual marker count = 0.
- Browser E2E جرى عبر Chromium في GitHub Actions. لا ندّعي بذلك اكتمال Owner visual acceptance على جهاز حقيقي أو جلسة Staging مصادقة.
- `npm test` محليًا: UNKNOWN / لم ينفذ؛ CI Node test command هو التحقق المنفذ.
- Mobile Cards على viewport هاتف حقيقي: UNKNOWN حتى Owner CLICK_OK أو اختبار مخصص.
- Option 1: UNKNOWN كما سبق.
- اختبار Counter status bar flaky واحد، نجح في retry، وخارج نطاق المهمة.

## 10. Owner CLICK_OK — قائمة مراجعة سريعة

1. افتح Supervisor في بيئة Staging/النشر المعتمدة، وجرّب عرض هاتف بعرض 390px: تأكد من ظهور Today / Operations / Team / KPIs دون قص أو horizontal overflow.
2. انتقل بين الأربع Tabs؛ تحقق من بقاء selected tab واضحًا ومن ملاءمة مساحة Safe Area أسفل الشاشة.
3. من Today افتح «فريق العملية»: تحقق من فتح Shared Sheet، ثم وسّعه واسحبه للإغلاق، وجرّب زر الإغلاق وEscape.
4. افتح Team وتحقق من المجموعات الثلاث (الإسناد، الروستر، التاريخ) ومن أن السجل السابق لم يُحذف.
5. افتح KPI وتحقق من ظهور 4 metrics رئيسية، ثم افتح التفاصيل الإضافية.
6. راجع Console: لا أخطاء JavaScript، ولا عناصر مقصوصة أو تغطية شريط التنقل للمحتوى.

**حالة Owner CLICK_OK:** READY / PENDING — البنود أعلاه لم ينفذها مالك النظام بعد.

## 11. الخطوة التالية

**G16B-CLOSE-2** — محصور في Phase 4 / Phase 5 / Phase 7، وبحسب موافقة منفصلة. لا تنفيذ لهذه المراحل في CLOSE-1.

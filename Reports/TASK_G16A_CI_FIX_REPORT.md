# تقرير G16-A-CI-FIX — المرحلة 0: تشخيص CI

**التاريخ:** 2026-12-27  
**الفرع:** `main` فقط  
**رأس الفحص:** `bc404dd85975e03e020e183616c22259aaebbebe` (وسلفه `a9ba2de3367836848c94f4d6700d22585e6c370f`)  
**النطاق:** تشخيص بوابتي Quality Gate وCounter Quality بعد تغييرات G16-A، دون تعديل كود التطبيق أو قاعدة البيانات.

## 1. مصدر الأدلة

| Workflow | Run ID | Head | Job | Step الفاشلة |
|---|---:|---|---|---|
| CountFlow quality gate | 52173102780 | a9ba2de3 | `source-and-streaming-tests` | `Run public production browser E2E` (#12) |
| CountFlow Counter Quality | 52173102762 | a9ba2de3 | `counter-quality` | `Run Counter browser E2E` (#8) |
| CountFlow quality gate | 52174078868 | bc404dd | `source-and-streaming-tests` | `Run public production browser E2E` (#12) |
| CountFlow Counter Quality | 52174078925 | bc404dd | `counter-quality` | `Run Counter browser E2E` (#8) |

تم جلب Jobs وLogs من GitHub Actions API فعليًا. أعادت البوابتان نفس مجموعة الإخفاقات على الرأسين. لا يوجد فشل في تثبيت Chromium، أو اكتشاف Playwright، أو Deno check، أو Node unit/source step. تشغيل Quality Gate رفع Artifact تشخيصيًا رقم `18000964574`؛ أما Counter run فلم يُصدر Artifact.

## 2. الإخفاقات الفعلية

### Failure 1 — حقل المرشح في عملية قديمة بلا موقع

- **الملف/الاختبار:** `tests/e2e/smoke.spec.ts:1248` — Supervisor assignment locations stay inside the selected operation site and refresh when operations change.
- **موضع الفشل:** السطر 1288.
- **الرسالة:** `expect(locator).toBeEnabled()`؛ Locator `#assignMember`؛ Expected `enabled`؛ Received `disabled`؛ بعد 14 محاولة بقي العنصر `<select disabled id="assignMember">`.
- **السبب المثبت:** صفحة Supervisor بعد G16-A تطلب المرشحين من RPC `count_mission_team_candidates(p_session_id)`. محاكاة Supabase المشتركة داخل `installMockOwnerImportSession` لا تعرّف هذا RPC، والـfallback يعيد مصفوفة فارغة. لذلك تصبح `countCapableMembers.length=0` ويُعطّل الحقل. الاختبار يتوقع مرشحًا صالحًا في نطاق العملية القديمة، لكن مصدر البيانات الوهمي لا يعيده.
- **التصنيف:** داخل نطاق عقد G16-A/D2؛ خلل في test harness، وليس دليلًا على خلل في RPC أو UI الحقيقي.

### Failure 2 — لا يوجد بديل للتدوير

- **الملف/الاختبار:** `tests/e2e/smoke.spec.ts:1351` — Supervisor workspace selects today's operation, rotates team members, and reports KPIs.
- **موضع الفشل:** السطر 1387 أثناء `#replacementMember.selectOption("00000000-0000-4000-8000-000000000194")`.
- **الرسالة:** Playwright timeout بعد 30 ثانية؛ لا يجد الخيار المطلوب في قائمة البدائل.
- **السبب المثبت:** السبب نفسه في Failure 1: الـRPC المشترك يعيد قائمة مرشحين فارغة، لذلك لا يحتوي rotation modal على «سارة البديلة» رغم وجود حساب Counter النشط في Fixture.
- **التصنيف:** داخل نطاق عقد G16-A/D2؛ خلل في test harness لا في منطق التدوير أو كود الإنتاج.

### Failure 3 — رقم متوقع غير صحيح في اختبار طوابير الأجهزة

- **الملف/الاختبار:** `tests/e2e/smoke.spec.ts:1424` — Supervisor mission team removes and adds counters without losing history and displays per-device sync queues.
- **موضع الفشل:** السطر 1574؛ assertion يتوقع وجود `505` في نص ملخص المراقبة.
- **رسالة الخطأ:** `Expected substring: "505"`; النص الفعلي يعرض `507` عمليات منتظرة، و`504` جهازًا لديه طابور، وجهازًا واحدًا بلا تقرير حديث.
- **السبب المثبت من Fixture:** العدد الإجمالي 505 أجهزة: جهاز طابوره 3، جهاز واحد متزامن بطابور 0، جهاز واحد قديم بطابور 2، و502 جهازًا إضافيًا بطابور 1. إذن أصحاب الطوابير = 1 + 1 + 502 = **504**؛ إجمالي الأجهزة = **505**.
- **الإصلاح الصحيح:** تصحيح assertion الخاص بعدد الأجهزة ذات الطابور إلى 504 فقط. يبقى assertion عدد عناصر `[data-team-device]` مساويًا لـ505 لأنه يقيس إجمالي الأجهزة.
- **التصنيف:** assertion/fixture arithmetic قديم وغير متعلق بسلوك G16-A الإنتاجي.

## 3. ملخص نتائج كل تشغيل

| Run | Browser E2E | Pass | Fail | Skip | النتيجة |
|---|---|---:|---:|---:|---|
| Quality Gate 52173102780 | Public production browser | 70 | 3 | 6 | FAILURE |
| Counter Quality 52173102762 | Counter browser | 69 | 3 | 6 | FAILURE |
| Quality Gate 52174078868 | Public production browser | UNKNOWN في هذا الملخص | 3 | — | FAILURE |
| Counter Quality 52174078925 | Counter browser | UNKNOWN في هذا الملخص | 3 | — | FAILURE |

في الرأس `a9ba2de3` كانت خطوات المصدر/الوحدات ناجحة، وانحصرت الإخفاقات الثلاثة في الاختبارات أعلاه. وفي الرأس `bc404dd` أعادت سجلات Actions نفس أسماء الاختبارات ورسائلها.

## 4. حدود ما يثبته هذا التشخيص

- الـbrowser workflows تتصل بعنوان Cloudflare Pages العام `https://rawaea-app-countflow.pages.dev`؛ هذا ليس اختبار تسجيل دخول متصلًا ببيئة Staging.
- نجاح Golden QA السابق على Staging لدوال D1–D5 وRLS/الأثر مع ROLLBACK يبقى دليلًا منفصلًا، ولا يحل محل browser E2E.
- لا يوجد في هذه المرحلة تغيير schema أو جداول أو بيانات Staging.
- لا يُعلن نجاح CI أو Today E2E قبل إعادة التشغيل على Commit الإصلاح.

**قرار المرحلة 0:** Root causes الثلاثة معروفة من Playwright stack والـfixture؛ يجوز الانتقال إلى إصلاح test harness وتحديث assertions، دون تعديل كود التطبيق أو SQL.

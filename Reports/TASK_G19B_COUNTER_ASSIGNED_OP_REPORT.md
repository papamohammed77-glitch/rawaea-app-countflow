# تقرير G19B — إصلاح ظهور العمليات المسندة في Counter
**التاريخ:** 2026-12-31  
**الحالة:** CODE + QA + BOTH CI PASS · Owner CLICK_OK pending  
**الفرع:** `main` فقط  
**البيئة:** `rawaea-staging` · Supabase `hfzznsiprnwkpayskzhu`

## 1. Phase 0 — التشخيص

### مسار Counter الفعلي
- `countflow.html:1204–1255`: boot يطلب `count_my_project_app_memberships('app.counter.access'))، ثم يفعّل العضوية ويحمّل إسناداتها.
- `countflow.html:1096–1109`: قراءة `count_assignments` مقيدة بـ`project_id + member_id` وحالتي `assigned/active`؛ بعدها قراءة `count_sessions` لمعرفات الإسناد وحالات `planned/active/paused/review`.
- `countflow.html:1137–1158`: تفعيل العضوية يحمّل الإسنادات ثم ينادي `renderTodayView()` ويشترك في تحديثات الجلسات/الإسناد.
- السبب في الواجهة قبل الإصلاح: `renderTodayView` كان يضع `planned` في Today فقط إذا كان `startKey===todayKey`، أو Unscheduled إذا لم يوجد موعد. الموعد في يوم آخر لم يكن يدخل أي قسم، فتختفي بطاقة الإسناد رغم نجاح القراءة.

### المقارنة مع Supervisor
- `Countflow-supervisor.html:1429–1447`: Supervisor يقرأ جلسات المشروع المفتوحة ويقصرها على جلسات المشرف المسندة إليه أو غير المسندة؛ لا يحذف الجلسة من قائمته لاختلاف يوم الموعد.
- الاختلاف كان في تصنيف Today لدى Counter، لا في إسناد Supervisor أو مصدر بيانات العضوية.

### SQL / RLS — الحساب الحقيقي
- المستخدم `countflow1@rawaea.com`؛ auth.uid `d85a1474-888d-4e4e-883b-abe245ba7d7a`.
- عضو Counter `4b13d8a1-2f12-4d62-ac8a-d94ff524561a`؛ الدور `counter`، والحساب والعضوية `active`.
- صلاحيات الحساب تتضمن `app.counter.access` و`count.entry.create` وقراءة العملية/الموقع/الكتالوج/المشروع.
- الإسناد `d8bdfcc7-d364-49cd-a486-fbb0ee805e98` بحالة `assigned`؛ الجلسة `53f08400-4f28-4b46-b767-ebf04eeeb58d` بحالة `planned`.
- `SET LOCAL ROLE authenticated` مع JWT claims للحساب أعاد صف العضوية من RPC وصف الإسناد وصف الجلسة من الجداول تحت RLS. لم تظهر فجوة قراءة، ولم نغيّر سياسة.
- سياسات RLS على `count_assignments/count_sessions/count_members` بقيت كما هي. Trigger البث على الجلسات والإسنادات وسياسة Realtime الخاصة موجودة ومفعّلة.

### حدّ إعادة الإنتاج الفعلي
- الموعد المخزن للعينة يساوي 2026-12-31 19:10 بتوقيت القاهرة؛ وهو **اليوم نفسه** وقت أخذ العينة. لذلك هذه العينة وحدها لا تثبت أن بطاقة اليوم كانت مخفية بسبب اختلاف التاريخ؛ المتوقع من المصدر السابق أن تدخل Today.
- كود المشروع الفعلي `CF-CLIENT-CLIENT-000002`، وكود العميل `CLIENT-000002`؛ ليس النص المختصر `CF-CLIENT-000002` الوارد كمثال في الطلب.
- فرع العينة بلا مواقع داخلية فرعية، والمشروع بلا أصناف فعالة، ولا توجد إدخالات سابقة لهذه الجلسة. كما أن الجلسة `planned`؛ لا يمكن تشغيل العد قبل بدء Supervisor لها.
- اختبار الدخول الحي بحساب Counter داخل CI أُضيف، لكنه **SKIP** لعدم ضبط أسرار Counter في بيئة GitHub Actions. إثبات قاعدة البيانات أعلاه حقيقي من بيانات المستخدم مع محاكاة JWT role/claims، وليس جلسة متصفح فعلية.

## 2. Phase 1 — الإصلاح
- الملف: `countflow.html:1027–1063`.
- قبل: buckets = `today / ongoing / unscheduled`؛ الجلسة المخططة بتاريخ آخر لا تضاف إلى أي bucket.
- بعد: buckets = `today / ongoing / upcoming / unscheduled / overdue`.
- كل إسناد `planned` يظهر حسب تاريخه: اليوم، قادم، غير محدد، أو سابق. عدّاد Planned يجمع كل البطاقات المخططة، وعداد Today يبقى خاصًا بعمليات اليوم.
- قفل `planned` محفوظ: `activateAssignedSession` يرفض الجلسة المخططة، والبطاقة تبقى disabled حتى يغيّر Supervisor حالة العملية إلى `active`.
- لم يتغير استعلام الإسناد ولا فلتر المشروع/العضو ولا RLS ولا RPC ولا Realtime. لم تتغير شيفرة Supervisor/Admin ولم تُمسّ طبقات G18.

## 3. Phase 2 — مزامنة G19A
- تم تحديث Card §0 وCURRENT_STATE §0 بنتائج G19A الصحيحة.
- Quality `52890223967` SUCCESS (Browser 84 PASS / 5 SKIP؛ flaky واحد اجتاز retry).
- Counter `52890224008` SUCCESS (Browser 84 PASS / 6 SKIP). Browser E2E اكتمل في المسارين.

## 4. Phase 3 — الاختبارات وQA

### E2E / Unit
- Unit: `tests/unit/countflow-quality.test.mjs:315` — كل حالات تاريخ الجدولة مع الاحتفاظ بقفل Planned.
- E2E: `tests/e2e/smoke.spec.ts:3631` — عمليات مستقبلية وسابقة تظهر على 390×844، أزرار Planned معطلة، ولا يوجد horizontal overflow.
- E2E: `smoke.spec.ts:3711` — Today النشط والمخطط والموعد القادم؛ العملية النشطة تفتح والمخططة تبقى مقفولة.
- G18 regression: `smoke.spec.ts:4338` — اختيار Bin من الشجرة المسندة وحفظ `location_id`.
- Live-auth E2E `smoke.spec.ts:4559`: أُضيف لعرض بطاقة الحساب الحقيقي، لكنه SKIP عند تشغيل CI لعدم توفر `COUNTFLOW_BASE_URL / COUNTFLOW_COUNTER_EMAIL / COUNTFLOW_COUNTER_PASSWORD`.

### Golden QA
- الملف: `tests/QA_G19B_counter_assigned_op_rollback.sql`.
- Staging result: `qa_status=PASS`; `visible_counter_assignments=1`; `session_status=planned`; `qa_g19b_residual_rows=0`.
- نفّذ QA ضمن `BEGIN` وانتهى بـ`ROLLBACK`؛ لا إدخالات QA أو تعديلات بيانات تشغيلية.

### CI النهائي على app/test commit
- Quality run `52897679260` — **SUCCESS**؛ Browser E2E اكتمل: 86 PASS / 6 SKIP.
- Counter run `52897679277` — **SUCCESS**؛ Browser E2E اكتمل: 85 PASS / 7 SKIP.
- Unit/source نجح في كلا المسارين؛ اختبارا G19B للموبايل وToday نجحا في كلا Browser suites. اختبارات الدخول الحي التي تعتمد على الأسرار بقيت SKIP.
- بوابة ما قبل G19B: G19A runs أعلاه كلاهما SUCCESS. بوابة ما بعد G19B: كلا workflowين أعلاه SUCCESS؛ M-01 → M-20 بقيت محفوظة واجتازت regression suite.

## 5. Phase 4 — commits / السجل
1. `bbe16f4c962b2562d3069aca52cf63c1d6deafcf` — diagnosis.
2. `af243b5871598bfd980d47c0717a5461f0b104fe` — Counter fix.
3. `0811169027b422cdc539fe331e6ed66ddc945696` — tests + QA_G19B.
4. docs / DEFERRED_ITEMS / milestones commit الحالي هو G19B docs close.
- M-01 → M-20 لم تُعدّل؛ أُضيف M-21 لسلوك عرض الإسنادات عبر أيام الجدولة.
- تم إغلاق `COUNTER-ASSIGNED-OP` في `DEFERRED_ITEMS.md` على مستوى إصلاح المصدر واختبارات/QA/CI؛ القبول الميداني Owner CLICK_OK ما زال مطلوبًا.

## 6. Rollback / UNKNOWN
- Rollback للكود فقط: Revert commit 3 ثم 2 ثم 1. لا يحتاج DB rollback لأن SQL QA قرأ البيانات فقط وانتهى بـROLLBACK.
- UNKNOWN: جلسة متصفح حقيقية لحساب Counter لم تُنفذ من CI؛ لا أسرار دخول مضبوطة. كما أن عينة Staging الحالية لا تحتوي صنفًا فعالًا أو Shelf/Bin داخليًا، والجلسة ما زالت Planned. لا ندعي حفظ عد فعلي على هذه العينة.
- لا تعديل schema، لا جدول جديد، لا migration، لا تغييرات RLS/GRANT/RPC، ولا حذف بيانات.

## 7. Owner CLICK_OK — أربع خطوات
1. افتح Counter بحساب العداد المعيّن، اختر ملف المشروع الصحيح، وتأكد أن بطاقة العملية تظهر في Today أو في قسم الموعد المناسب.
2. تأكد أن Supervisor بدأ العملية (status = active)، ثم حدّث Today وافتح العملية من بطاقة الإسناد.
3. اختر Shelf/Rack/Bin الداخلي المسند، امسح صنفًا فعليًا، أدخل كمية واحفظ؛ تحقق من وجود `count_entries.location_id` المطابق للموقع.
4. افتح Supervisor للعملية نفسها وتأكد أن إدخال العداد ظاهر تحت الموقع الصحيح وأن expected / counted / variance تتحدث.

**القبول البصري والميداني النهائي:** Owner CLICK_OK بعد إكمال الخطوات الأربع على Staging بجهاز Counter فعلي.

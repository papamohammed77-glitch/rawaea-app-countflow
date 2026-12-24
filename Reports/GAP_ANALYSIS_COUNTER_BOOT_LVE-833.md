# LVE-833 — تشخيص عطل إقلاع مسؤول الجرد عند حجب صف المشروع بواسطة RLS

**التاريخ:** 7 ديسمبر 2026 — Africa/Cairo  
**الحالة:** PHASE 1 DIAGNOSIS COMPLETED؛ PHASE 2 SOURCE FIX NOT STARTED في هذا الـcommit.  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` — `main` فقط.  
**قاعدة البيانات:** `rawaea-staging` / `hfzznsiprnwkpayskzhu`.  
**HEAD عند التشخيص:** `c9ff99fca27b2661ec3e95d67c99ad9ce7fd9e89`.  
**التقرير:** `Reports/GAP_ANALYSIS_COUNTER_BOOT_LVE-833.md`.

## 1. النتيجة التنفيذية

**السبب الجذري مثبت:** يطلب `countflow.html` من قاعدة البيانات صف `count_projects` بعد نجاح `count_my_project_app_memberships`، ويتعامل مع غياب صف المشروع على أنه فشل في العضوية. سياسة `count_projects_read` في قاعدة البيانات تخفي المشروع عن حساب Counter-only ما لم تتوفر له عضوية مشروع مناسبة وإسناد كتالوج تشغيلي نشط عبر `counting_private.has_active_counter_catalog_assignment(id)`. عدم وجود صف مشروع مرئي لا يعني إلغاء عضوية التطبيق، ولا يجوز أن يمنع فتح مساحة العداد الفارغة.

في اللقطة الحية الحالية كانت العضويات 7، لكن الإسنادات 0، والجلسات 0، والإدخالات 0. لذلك فإن عدم ظهور مشروع لمسؤول الجرد الذي لا يملك عملية مسندة متوقع من سياسة الوصول، بينما عرض رسالة «ملف التكليف غير متاح» أو إبقاؤه على شاشة الدخول خطأ في ترتيب الاعتماديات داخل Boot.

## 2. الأدلة

### CODE VERIFIED
- `boot()` يستدعي `count_my_project_app_memberships('app.counter.access')` ثم ينفذ استعلاماً مباشراً إلى `count_projects` ويوقف الإقلاع عند إرجاع صفر صفوف.
- `activateMembership()` لا يحتاج بيانات المشروع الوصفية؛ يحتاج فقط `project.id` لتضييق استعلامات التكليف والمنتج والجلسة والطابور.
- `showApp()` يعرض `project.name` في رأس التطبيق، وهو اعتماد بصري غير ضروري يكشف اسم مساحة العميل بدلاً من عرض التكليف التشغيلي الفعلي.
- تحميل العمليات يعتمد بالفعل على `count_assignments` حيث `member_id` يساوي عضوية المستخدم الحالي، ثم تحميل الجلسات المشار إليها فقط؛ وهذا هو مصدر الحقيقة الصحيح للتكليف.
- مصدر الجلسات كان يقبل `active/paused/review` فقط، مع أن تقرير LVE-832 يذكر أن المهمة `planned` يجب أن تظهر للعداد قبل بدء المشرف. هذا تعارض بين التقرير والكود الحي.
- حالة `planned` غير ممثلة في نص حالة محدد العملية، و`activateAssignedSession()` يستدعي مسارات المواقع والحضور والسجل دون بوابة صريحة لمرحلة ما قبل بدء المهمة.
- `updateCounterSaveState()` كان يعطل الحفظ، لكنه لا يعطل حقول البحث والمسح والكاميرا عند عدم وجود جلسة نشطة أو عند كونها مجدولة.

### DATABASE VERIFIED — READ ONLY
تم الاتصال بمشروع `rawaea-staging` الصحيح وحده، وهو `ACTIVE_HEALTHY`. لم يُنفذ أي DDL أو DML أو تغيير صلاحيات.
- `count_projects`: 1 صف.
- `count_members`: 7 صفوف.
- `count_assignments`: 0 صف.
- `count_sessions`: 0 صف.
- `count_entries`: 0 صف.
- `count_products`: 0 صف.
- `count_locations`: صف واحد.

أُعيدت قراءة السياسات الفعلية:
- `count_projects_read` يسمح للمشرف/المراقب/المالك وفق صلاحياتهم، ويقيد Counter بوجود `has_active_counter_catalog_assignment(id)`.
- `has_active_counter_catalog_assignment` يربط `count_members` بـ`count_assignments` و`count_sessions`؛ ولذلك لا يعيد true عند عدم وجود إسناد تشغيلي.
- `count_my_project_app_memberships` دالة `SECURITY DEFINER` ذات `auth.uid()` صريح، وتتحقق من هوية العضو وصلاحية `app.counter.access` و`count.entry.create`. لا يلزم تغييرها ولا توسيع RLS.
- `count_sessions_read` و`count_assignments_read` يقدمان بالفعل نطاق القراءة المقيد بالعضو والإسناد. يجب إعادة استخدام هذا النطاق بدلاً من تخفيف سياسات القراءة.

### DOCUMENT ONLY
- LVE-829 يقرر أن مصدر العمليات هو إسنادات العضو الحالي فقط، وأن غياب الإسناد يعني عدم وجود عملية وعدم وجود مواقع والحفظ معطل.
- LVE-830 سبق أن أغلق خطأ parsing القديم وبوابات Boot/Playwright؛ خطأ Console الحالي Regression/فجوة عقد بين Boot وRLS وليس عودة لخطأ parsing.
- LVE-831 أغلق تبسيط شاشة العد وبطاقات النتائج والترتيب الخادمي حسب الموقع/الرف. هذا النطاق مكتمل ولا يحتاج إعادة بناء.
- LVE-832 يقرر إظهار المهام المجدولة المسندة مع تعطيل العد قبل Start؛ فحص المصدر الحالي وجد أن تنفيذ هذه الجزئية غير مكتمل كما يوضح القسم أعلاه.

### TEST VERIFIED
- قبل أي تعديل، أُعيد فحص GitHub Actions على HEAD الحالي: Counter Quality run #18 وQuality Gate run #776 كلاهما SUCCESS.
- هذه النتيجة تثبت حالة HEAD السابق فقط، ولا تثبت إصلاح الخطأ الحالي أو اختبار الحساب الحقيقي.

## 3. القرار المعماري

لا نعدل RLS أو RPC أو Schema. لا نقرأ اسم العميل أو ملف المشروع في Counter. عضوية التطبيق تعطي معرف مشروع opaque لاستخدامه كحد استعلام داخلي؛ ثم تحدد `count_assignments` العمليات المرئية للعضو، وتحدد `count_get_assignment_scope` مواقعها.

يجب أن يفتح التطبيق بنجاح عند وجود عضوية Counter صالحة حتى لو لم توجد عملية مسندة. تعرض الواجهة حالة فارغة واضحة «لا توجد عملية جرد مسندة إليك حالياً»، ويبقى الحفظ والمسح والمواقع والحضور والمزامنة التشغيلية غير متاحة. عند وجود مهمة `planned` مسندة، تظهر باسم العملية للمستخدم نفسه لكن تبقى جميع أدوات العد/الكاميرا/الحضور/تحميل المواقع والنتائج معطلة حتى ينقلها المشرف إلى `active`. عند وصول بث تغيير حالة الجلسة، يعاد التحقق ويُفعّل المسار النشط دون إعادة تسجيل الدخول.

## 4. خطة التنفيذ المرحلية

1. **Phase 1 — diagnosis:** مكتملة في هذا التقرير؛ لا تغييرات على المصدر أو قاعدة البيانات.
2. **Phase 2 — source + regression tests:** إزالة اعتماد Boot على صف المشروع؛ إخفاء أي اسم عميل/مشروع من رأس Counter ومحدد العضويات؛ إدراج `planned` في جلسات العضو؛ إضافة حالة ما قبل Start مع حراسة UI وhandlers وPresence وQueue؛ اختبار حالة RLS project-hidden وحالة planned عبر Playwright وUnit.
3. **Phase 3 — validate + close:** تشغيل Counter Quality وQuality Gate على commit الجديد، فحص نتائج CI وdiff/Production parity إن كانت البوابة مهيأة، ثم تقرير نهائي وتحديث CURRENT_STATE.
4. بعد كل مرحلة: اختبار، تحديث CURRENT_STATE، تقرير المرحلة، commit مباشر إلى main مع expected SHA؛ لا فروع ولا بيانات QA دائمة.

## 5. حدود الاختبار الحالية

لا توجد عملية أو إسناد حقيقي في قاعدة البيانات، لذلك لا يمكن اختبار تسجيل عد حقيقي إلى الخادم أو اعتماد جهاز ميداني. ستثبت Playwright فقط عقد الإقلاع وحالات الواجهة بمخازن Mock مؤقتة داخل ذاكرة المتصفح، دون أي كتابة إلى Supabase. سيبقى اختبار التشغيل الميداني OPEN حتى إنشاء مهمة حقيقية وإسنادها من النظام الأم/المشرف.

## توصيات المرحلة التالية وتسليم الاستمرارية

1. **P0 — إصلاح Boot:** الملف `countflow.html`، الدوال `boot/showApp/activateMembership/loadAssignedSessionsForCurrentMember`. أزل قراءة `count_projects` كشرط إقلاع واستخدم `project_id` من عضوية المستخدم كمعرّف نطاق داخلي. القبول: عضوية Counter فعالة + صفر إسنادات + صف مشروع مخفي بواسطة RLS تؤدي إلى دخول مساحة العمل الفارغة دون خطأ Console أو logout، مع منع أي قراءة لمشروع آخر.
2. **P1 — المهمة المجدولة:** الملف `countflow.html`، `loadAssignedSessionsForCurrentMember/activateAssignedSession/updateCounterSaveState/touchPresence/findLocation/findProduct/syncQueue`. أدرج `planned` وحالة عرضها، وامنع الحضور والعد والمسح والكاميرا وقراءة المواقع/السجل حتى Start. القبول: يظهر اسم المهمة المسندة فقط، ولا يحدث أي RPC تشغيلي أو استعلام موقع قبل انتقال الجلسة إلى active.
3. **P1 — اختبارات الانحدار:** `tests/e2e/smoke.spec.ts` و`tests/unit/countflow-quality.test.mjs`. اجعل Mock يستطيع حجب `count_projects` مثل RLS الحقيقي، واختبر حالة no-assignment وحالة planned، وأثبت عدم تسرب اسم Workspace/Client، وعدم استدعاء Presence/assignment-scope قبل Start. القبول: Counter Quality وQuality Gate دون FAIL.
4. **P2 — قبول حقيقي:** بعد إنشاء أول إسناد حقيقي، اختبر حساب العداد والمشرف وجهازاً معتمداً؛ لا تنشئ بيانات تشغيلية لتجاوز خلو بيئة staging.
5. **آخر نقطة مثبتة:** Phase 1 اكتملت؛ Phase 2 لم تبدأ. HEAD `c9ff99fca27b2661ec3e95d67c99ad9ce7fd9e89`؛ الفرع `main`. CI السابق للـHEAD ناجح لكنه لا يغطي هذا التغيير بعد. الملفات التي تغيرت في Phase 1: `CURRENT_STATE.md` و`Reports/GAP_ANALYSIS_COUNTER_BOOT_LVE-833.md`. لم تُنشأ QA data أو ملفات مؤقتة، ولم تُجر أي تغييرات قاعدة بيانات.


## 5. تنفيذ Phase 2 — إغلاق اعتماد Boot على صف المشروع وحراسة المهمة المجدولة

**الحالة:** PHASE 2 SOURCE + REGRESSION TESTS IMPLEMENTED؛ CI VALIDATION PENDING.  
**الملفات:**
- `countflow.html`
- `tests/e2e/smoke.spec.ts`
- `tests/unit/countflow-quality.test.mjs`
- `CURRENT_STATE.md`

### التغييرات المنفذة
- أزيل استعلام `count_projects` بالكامل من Boot. أصبح `project_id` القادم من عضوية المستخدم نطاقاً داخلياً فقط، دون قراءة أو عرض اسم العميل/المشروع.
- رأس التطبيق ومحدد العضويات لم يعودا يعرضان اسم مساحة العميل؛ رأس التطبيق يوضح أن الشاشة تخص مهام العضو المسندة إليه.
- أصبحت جلسات `planned` ضمن استعلام الإسنادات؛ تعرض باسم العملية المسندة مع حالة «مجدولة».
- عند `planned` لا يقرأ التطبيق المواقع أو السجل أو المنتجات أو مهام إعادة العد، ولا يستدعي `count_get_assignment_scope` أو `count_touch_presence` أو مزامنة الطابور؛ تبقى حقول المسح والكاميرا والحفظ والتبويبات غير التشغيلية معطلة.
- أضيفت حراسة داخل معالجات البحث/الكاميرا/الحضور/المزامنة، وليس في DOM فقط. عند وصول Realtime status transition إلى `active` يعاد تفعيل المسار التشغيلي نفسه.
- لم تتغير أي سياسة RLS أو RPC أو migration أو بيانات Supabase.

### اختبارات الانحدار الجديدة
- Mock Playwright أصبح قادراً على تمثيل غياب صف المشروع بسبب RLS وتسجيل استعلامات الجداول.
- اختبار العضوية النشطة دون إسناد يثبت اكتمال Boot رغم أن `count_projects` لا يعيد أي صف، وعدم قراءة مواقع/جلسات/نتائج وعدم استدعاء Presence أو Assignment Scope.
- اختبار المهمة المجدولة يثبت ظهور اسم العملية، وتعطيل أدوات المسح/الكاميرا/الحفظ والتبويبات، وعدم تحميل المواقع/النتائج أو استدعاء Presence قبل Start.
- أضيفت Unit contracts لعدم عودة اعتماد Boot على `count_projects` ولحراسة `planned`.

**القبول في هذه المرحلة:** source/tests مكتملة؛ لا تعتبر بوابات CI مغلقة حتى تظهر نتائج commit هذه المرحلة.


### تصحيح اختبار Unit — نتيجة أول CI

Run Quality Gate `47710233591` وCounter Quality `47710233554` وصلا إلى خطوة Unit. كشفت النتيجة أن assertion واحداً صيغ على أنه `touchPresence(){if(...)` دون السماح بفاصل whitespace، بينما المصدر يضع guard في السطر التالي. هذا خلل في regex الاختبار، لا عطل في التطبيق. تم توسيع regex إلى `\s*`، مع إبقاء شرط `session active/paused` شرطاً إلزامياً. لم تُشغّل Playwright E2E في المحاولة الأولى لأن الـworkflow يتوقف بعد فشل Unit؛ يجب إعادة البوابتين.


### نتائج Unit وإغلاق عقدتين تاريخيتين

في التشغيل الثاني اجتازت Unit اختباري LVE-833 الجديدين، لكن ظهر اختبار أمني تاريخي كان يتوقع أن Counter يقرأ أعمدة المشروع المحدودة، واختبار empty-state يعتمد على النص الحرفي السابق. بما أن إصلاح Boot أزال الحاجة إلى قراءة المشروع كلياً، تم تحديث العقد الأمني ليتحقق من عدم وجود SELECT على `count_projects` من Counter، مع إبقاء اختبارات الأعمدة المسموح بها في Admin/Supervisor/Control. تمت استعادة النص الحرفي لرسالة عدم وجود إسناد. لا تغيير قاعدة بيانات أو صلاحيات.


### Gap review after successful first E2E — cross-operation UI isolation

After successful Counter Quality and Quality Gate, code review found that switching from an active operation to a `planned` one emptied the authorized location arrays but did not rerender the breadcrumb/sibling/child navigation, which could visually retain location labels from the previous operation. The transition now rerenders navigation immediately and clears operation-scoped result/product/image/location/aggregate caches. It does not delete or move the IndexedDB drafts/offline queue. Added Unit regression coverage. Both CI workflows must be rerun on this refinement commit.


---

## الإغلاق النهائي — LVE-833

**الحالة:** **COMPLETED — الهندسة والاختبارات الآلية**.  
**آخر SHA متحقق:** `aa60eb2e7066d01c57e51c2d45ba63ee8d523c2f`.  
**Counter Quality Run #23:** SUCCESS؛ Unit 219/219؛ Playwright 27 passed، 5 skipped، 0 failed.  
**Quality Gate Run #781:** SUCCESS.  
**Cloudflare Pages:** Deploy successful للمعاينة `https://f2e6894f.rawaea-app-countflow.pages.dev`.

### إغلاق المتطلبات
- P0 Boot: CLOSED؛ لم يعد `count_projects` ضمن متطلبات دخول Counter، ونجح E2E مع صف مشروع مخفي بواسطة RLS.
- P1 Assignment scope: CLOSED في المصدر والاختبارات؛ إسنادات العضو الحالي فقط، والمواقع من Assignment Scope.
- P1 Planned state: CLOSED في المصدر والاختبارات؛ إظهار العملية المجدولة مع منع عمليات العد والمواقع والحضور حتى Start.
- P1 Cross-operation leakage: CLOSED؛ مسح caches التشغيلية وإعادة رسم تنقل المواقع عند تغيير العملية.
- P1 POS-style Results: PRESERVED + REGRESSION TESTED؛ فصل تكرار الصنف حسب الموقع/الرف وبطاقات نتائج مستقلة.
- Security/RLS: UNCHANGED؛ لا تخفيف سياسات أو تعديل RPC أو Schema.
- Persistent test data: NONE CREATED؛ لم تنفذ كتابات إلى Supabase.
- Branch governance: main only.

### حدود الإثبات
الاختبارات الآلية تستخدم fixtures/mock ولا تسجل عدّاً في Supabase. أعداد البيئة الحية عند إعادة الفحص: projects=1، members=7، assignments=0، sessions=0، entries=0، products=0، locations=1. لذلك **القبول الميداني بحساب فعلي OPEN**، ويحتاج أول عملية حقيقية مسندة من النظام الأم/المشرف. هذا لا يلغي نجاح الإصلاح الهندسي أو CI.

### توصيات المرحلة التالية وتسليم الاستمرارية
1. بعد إنشاء أول تكليف فعلي، اختبر حساب مندوب واحد فقط، وتأكد أن قائمة العمليات لا تتجاوز إسناده.
2. اختبر انتقال `planned → active` بواسطة المشرف، ثم تحقق من فتح المواقع والحضور والعد بعد Start فقط.
3. كرر الدخول بحساب ثانٍ له نطاق مختلف لاختبار عزل الإسنادات بين المستخدمين.
4. نفذ اختبار كاميرا/باركود على جهاز معتمد بعد بدء جلسة فعلية، ثم تحقق من نتيجة العد حسب الموقع والرف.
5. ابدأ من Commit `aa60eb2e7066d01c57e51c2d45ba63ee8d523c2f` و`CURRENT_STATE.md`; لا تعِد تنفيذ الإصلاحات المغلقة دون دليل Regression جديد.

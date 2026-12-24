# التقرير التنفيذي — LVE-821
## إصلاح دليل العملاء وإدارة الفروع والمواقع

**التاريخ:** 4 ديسمبر 2026 — Africa/Cairo  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` — `main` فقط  
**Supabase:** `rawaea-staging` / `hfzznsiprnwkpayskzhu`  
**الحالة الأولية:** CODE + MOCKED E2E COMMITTED — CI FIRST RUN FOUND A TEST ASSERTION REGEX TYPO (not an application failure); correction committed, rerun pending.

## 1. الهدف والنموذج الصحيح
العميل يملك مساحة بياناته الدائمة. الفروع والمواقع سجلات داخل تلك المساحة: الفرع جذر من نوع `branch`، والموقع/المتجر/المستودع ابن مباشر للفرع، والمستويات الداخلية تتبع موقعاً قائماً. المهمة ترتبط بفرع UUID وموقع اختياري UUID من أبناء الفرع المباشرين. إعادة التسمية لا تغير هوية السجل أو الكود أو الأب؛ لا حذف ولا نقل تاريخي.

## 2. السبب الجذري لفشل الاستجابة
في `openClientLocations` كان تحديث الاسم يرسل `UPDATE` ثم يفحص `error` فقط؛ لا يعيد الصف ولا يثبت أن صفاً واحداً تغير. كما كان submit handler بلا `try/catch/finally`. عند unique conflict (ومنها تغيير اسم فرع إلى اسم مستخدم) يخرج رفض async handler دون feedback داخل النافذة. فحص الاسم المكرر كان يعمل في create فقط وليس edit.
لا يوجد stack trace حي من المتصفح لهذا الحادث بعينه؛ لذلك السبب المؤكد هنا مبني على الكود والعقد الحي، وليس افتراضاً عن رسالة Console غير متاحة.

## 3. الإصلاحات
- أضيف `loadProjectLocations` بصفحات 500 وترتيب `sort_order, created_at, id`، وأعيد استخدامه في دليل الفروع وتحميل مساحة المشروع؛ أزيل حد 2,000.
- فتح الدليل يقرأ `count_projects` فقط ولا يستدعي RPC ذات أثر كتابي. تجهيز Workspace يحدث فقط عند إضافة أول فرع، مع التأكد من ارتباط المشروع بالعميل المختار.
- تعديل الاسم يطلب الصف المعدل بـ `.select(...).maybeSingle()` ويتأكد من عدم رجوع null؛ الإضافة تعيد الصف بـ `.select(...).single()`.
- أخطاء الكتابة محاطة بـ `try/catch/finally`، الزر لا يكرر الإرسال، ويعاد تمكينه عند الفشل. تعارض الاسم/الكود وRLS وتسلسل الأب لها رسائل عملية.
- يفحص الاسم الفريد قبل create/edit، مستثنياً السجل الجاري تحريره.
- تحرير السجلات الحالية يبقى للاسم فقط؛ ID والكود والنوع والأب لا تتغير.
- خيارات الأب للـsite/store/warehouse تقتصر على branch. ويظل اختيار المهمة يعرض المواقع المباشرة للفرع المختار فقط.

## 4. التحقق الحي من العقد
Read-only:
- `count_locations` تحديثه مسموح للمالك، ولغيره عبر `location.manage`.
- قاعدة البيانات تفرض uniqueness لاسم الفرع في المساحة، والكود حسب النوع، وتحمي parent من الخروج عن المشروع والدورات.
- RPC المهمة v3 يتحقق من فرع العميل، وv2 يتحقق من الموقع الابن المباشر.
- الحالة قبل التعديل: client=1, project=1, locations=1, branches=1, sites=0, sessions=0.
لا توجد أي DDL/DML/RLS/GRANT changes.

## 5. الاختبارات المضافة
- Unit regression للتحقق من update returning/no-row، duplicate, catch/finally, pagination, hierarchy.
- Playwright mocked E2E: rename identity-preserving، duplicate rename rejection، and branch-scoped site selector.
- نتيجة CI على هذا الالتزام pending؛ لا يعلن PASS قبل Actions.

## 6. سلامة البيانات
لم يعدل أي فرع حقيقي أو موقع، ولم ينشأ مستخدم أو مشروع أو QA row. لا تغييرات Auth أو Storage أو accounting/stock data. فرع Git وحيد هو main. لم تتغير الهجرات أو RPCs الحالية.

## 7. ما بقي مفتوحاً
- CI على commit الإصلاح.
- Live authenticated browser E2E لم ينفذ؛ أدوات المتصفح المتاحة قراءة فقط.
- اختبار أداء فعلي يتجاوز 2,000 موقع أو 90k سجل لم ينفذ؛ pagination ثابتة ومغطاة مصدرّياً لكن هذا ليس load test.
- لم ينفذ أي rollback-only database DML في هذا التنفيذ.

**الحكم:** معالجة حفظ التعديل، التعارضات، الfeedback، وتحميل واختيار الفروع/المواقع أغلقت في الواجهة ومجموعة الانحدار. العقد الخادمي والحماية التاريخية بقيت كما هي.

**لم أترك أي فرع، أي بيانات تجريبية، أي ملفات مؤقتة.**

## توصيات المرحلة التالية
1. تحقق من CI على SHA الجديد؛ لا تعتمد التنفيذ النهائي قبل نجاح Playwright E2E.
2. بعد إتاحة تفاعل Owner الحقيقي، نفذ اختبار rename في QA قابل للحذف فقط.
3. لا تنفذ migration أو تغييرات صلاحيات؛ لا حاجة مثبتة لها في هذا الإصلاح.

# G19B — Counter Assigned Operation
**الحالة:** DIAGNOSIS COMMITTED · fix/test/CI pending
**Baseline:** main `d796ec85daa0c3a8897b007f544b410a8beeccb5` · 2026-12-31 · Staging `rawaea-staging`

## 1. Phase 0 — التشخيص المثبت

### مسار Counter
- `countflow.html:1200–1251`: يبدأ من `count_my_project_app_memberships('app.counter.access')` ثم يفعّل أول عضوية صالحة.
- `countflow.html:1092–1105`: يقرأ `count_assignments` حسب `project_id + member_id` وحالتي `assigned/active`، ثم يقرأ `count_sessions` حسب معرفات الإسناد وحالات `planned/active/paused/review`.
- `countflow.html:1027–1066`: يوزع العمليات في Today حسب الحالة وتاريخ `planned_start_at` في `schedule_timezone`.
- `countflow.html:2547–2585`: إعادة تحميل الإسنادات عند أحداث `count_sessions/count_assignments` على قناة العضو الخاصة.

### المقارنة مع Supervisor
- `Countflow-supervisor.html:1429–1447`: يقرأ جلسات المشروع المفتوحة ثم يقصرها على جلسات المشرف المسندة إليه أو غير المسندة؛ لا يحذف الجلسة من قائمته بسبب اختلاف يوم الموعد.
- Counter يضيف فلترًا زمنيًا بعد قراءة الإسناد: الجلسة `planned` ذات موعد ليس اليوم لا تدخل أي bucket؛ فتختفي رغم صحة سجل الإسناد وظهور الصف تحت RLS.

### SQL / RLS — الحساب الحقيقي
- الحساب: `countflow1@rawaea.com`; user id `d85a1474-888d-4e4e-883b-abe245ba7d7a`.
- العضوية: `4b13d8a1-2f12-4d62-ac8a-d94ff524561a`; role `counter`; member/account كلاهما `active`.
- grants: `app.counter.access`, `count.entry.create`, `operation.read`, `location.read`, `catalog.read`, `project.read`.
- الإسناد: `d8bdfcc7-d364-49cd-a486-fbb0ee805e98`; `assigned`; الجلسة `53f08400-4f28-4b46-b767-ebf04eeeb58d`.
- الجلسة: `planned`; الفرع `فرع السيوف شماعة`; `branch_location_id` موجود و`site_location_id` فارغ.
- تشغيل استعلامات العضوية/الإسناد/الجلسة تحت `SET ROLE authenticated` مع JWT claims للحساب أعاد صف العضوية وصف الإسناد وصف الجلسة. سياسات RLS مفعلة على الجداول الثلاثة؛ لا دليل على فجوة RLS ولا حاجة لتوسيعها.
- Trigger `countflow_broadcast_changes_trigger` مفعّل على `count_assignments` و`count_sessions`، وسياسة `realtime.countflow_private_topic_read` موجودة.
- اسم المشروع الفعلي `CF-CLIENT-CLIENT-000002`، وكود العميل `CLIENT-000002`؛ هذا يختلف عن الاختصار `CF-CLIENT-000002` الوارد في وصف المهمة.

### حدود إعادة الإنتاج
- الموعد المخزن `2026-12-31 17:10 UTC` = `2026-12-31 19:10 Africa/Cairo`، أي اليوم المحلي عند أخذ العينة؛ لذلك يجب أن تظهر هذه الجلسة في bucket اليوم تحديدًا. الجلسة `planned` وزرها يجب أن يبقى مقفولًا حتى بدء المشرف.
- لم يتم تقديم دخول HTTP حقيقي إلى واجهة العداد لهذا الحساب؛ إثبات SQL أعلاه اختبار RLS بمحاكاة دور authenticated/claims، لا ادعاء جلسة متصفح حقيقية.
- فرع العينة لا يحتوي مواقع داخلية فرعية، والمشروع لا يحتوي أصنافًا فعالة في العينة؛ لذلك لا يمكن إثبات عدّ فعلي بهذه البيانات قبل تهيئة الموقع/الصنف وتفعيل العملية.

## 2. القرار
لا تعديل على RLS/RPC أو Supervisor/Admin. إصلاح Counter يضمن بقاء كل إسناد `planned` مرئيًا مهما كان يوم الموعد (اليوم/قادم/سابق/غير محدد)، مع إبقاء منع فتح جلسة `planned` ومنع الحفظ قبل أن تصبح `active`.

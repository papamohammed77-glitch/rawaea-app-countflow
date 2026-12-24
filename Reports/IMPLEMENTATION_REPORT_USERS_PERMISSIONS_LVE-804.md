# تقرير تنفيذ — المستخدمون والصلاحيات — LVE-804

**الحالة:** IMPLEMENTATION STAGED — VALIDATION PENDING  
**المستودع:** papamohammed77-glitch/rawaea-app-countflow — main فقط  
**الأساس:** 1b960a54eadb816ffe74b69cebaa80769586ead9

## التنفيذ
- دعم دخول project-level admins إلى countflow-admin.html عبر count_my_project_admin_memberships مع قصر المشاريع وشاشات العمليات/الفريق على flags المسترجعة من قاعدة البيانات.
- دخول التطبيقات أصبح permission-driven: app.counter.access لتطبيق العد، app.supervisor.access للمشرف، app.monitoring.access للمراقبة.
- قائمة أعضاء الإسناد في تطبيق المشرف تعتمد count_project_count_capable_members، لا role='counter'.
- واجهة المستخدمين والأدوار أصبحت ضمن شاشة واحدة؛ دليل العضويات يستخدم count_project_member_directory_v2 لعرض البريد وapplication_permissions.
- تغيير الدور عبر count_update_project_member_role، وقائمة الإسناد عبر count_project_assignable_roles.
- إنشاء العضوية يتحقق من count_can_assign_project_role داخل Edge Function قبل إنشاء Auth user أو membership، ما يغلق مسار privilege escalation عبر service role.
- إضافة set_status في Edge Function: صلاحية team.manage، منع تعديل العضوية الذاتية، حماية آخر مسؤول نشط، وتسجيل member.status_changed.
- تعديل الاسم واسم الدخول متاح؛ البريد يظهر للقراءة فقط لأن تغييره يتطلب تأكيد Auth مستقل.
- إخفاء إدارة فرق العمل من التنقل دون حذف بنية الفرق أو إسنادها التشغيلي.
- إضافة اختبارات regression لبوابات التطبيقات، شاشة الإدارة الموحدة، ومنع تصعيد الدور وحماية آخر مسؤول.

## السلامة
- لا DML/DDL ولا إنشاء مستخدمين أو مشاريع أو QA fixtures.
- لا حذف سجلات أو فرق أو بيانات.
- لا فروع جديدة.
- التغيير يحدّث صلاحيات الواجهة فقط مع بقاء RLS/RPC حدود الأمان النهائية.

## اختبارات لازمة قبل الإغلاق
1. Node unit/source tests.
2. Deno check لملف counting-provision-member.
3. Pages allowlist build.
4. Playwright E2E suite؛ الاختبارات المصادق عليها قد تتخطى التشغيل فقط إذا كانت أسرار الحسابات غير متاحة.
5. نشر Edge Function والتحقق من deployed version.
6. Cloudflare Pages commit parity.

**مهم:** لا يوجد حالياً مشروع أو عضوية CountFlow في قاعدة البيانات، لذلك لا يمكن إثبات رحلة تسجيل دخول فعلية لكل دور دون بيانات اختبار مؤقتة معتمدة. لن تُنشأ fixtures دائمة أو مستخدمون تجريبيون.


## تصحيح مراجعة ما قبل الاختبار — LVE-805
- تم ربط select الخاص بتغيير الدور بمعرّف roleSelect-{member_id} الذي يستخدمه handler الحفظ.
- أضيف اختبار regression لهذا الربط حتى لا يظهر زر حفظ دور بلا قيمة مرتبطة.


## LVE-806 — تحديث regression tests
- استبدال توقعات role enums الثابتة باختبارات صلاحيات التطبيقات المستمدة من RPC.
- تثبيت حذف subtab فرق العمل والأدوار مع إبقاء قسم الفرق مخفياً لحماية وظائف الإسناد القائمة.
- تحديث اختبارات شاشة المستخدمين الموحدة وتغيير الدور وحالة العضوية والتنقل، وفصل operation.manage عن team.manage.


## LVE-807 — Playwright regression correction
- 166/166 اختبارات Node نجحت في CI، وDeno type-check نجح.
- فشل Playwright الوحيد كان assertion قديم يتوقع 4 sub-tabs. عدّلنا smoke flow ليتحقق من sub-tabs audit/license فقط، ومن وجود roleManagementPanel وmemberTable داخل members، مع غياب tab-roles وإخفاء tab-teams.
- أعيد تشغيل Playwright على main للتحقق من Pages parity والـ production shell.


## LVE-808 — مراجعة handler وتسمية الدور
- حذف handler قديم مكرر لتغيير الدور كان ينفذ update مباشراً، والإبقاء على RPC واحد محكوم بالخادم.
- إضافة معالجة مفهومة لخطأ منع إزالة آخر مشرف.
- تطبيق المراقبة لم يعد يصف كل دور مخصص بأنه «مراجع»؛ يعرض «دور مخصص» عند عدم وجود enum معروف.
- أضيف اختبار يثبت وجود handler واحد فقط ويمنع العودة للتحديث المباشر.


## LVE-810 — إغلاق مسار المستخدم المكرر وتقييد تفاصيل العملية
- إزالة نموذج «إنشاء حساب وإسناده مباشرة» من تفاصيل العملية، مع handler وحقول role enum الثابتة؛ إنشاء الحسابات صار من تبويب المستخدمين فقط.
- إخفاء عناصر إسناد الأفراد والفرق لغير team.manage، وإخفاء/تعطيل أدوات استيراد الأصناف لغير operation.manage.
- إضافة فحص team.manage داخل operationAssignMember قبل RPC.
- أضيف اختبار regression يمنع عودة مسار إنشاء المستخدم الثابت ويتحقق من فصل team.manage عن operation.manage.


## LVE-811 — إغلاق RLS والصلاحيات الوظيفية
- اكتُشف أن بعض سياسات RLS القديمة كانت لا تزال تعتمد role enum رغم تحويل دخول التطبيقات إلى permission codes.
- أُزيلت role enum checks من `count_presence` و`count_shelf_images` و`can_access_recount_task` و`count_is_supervisor`.
- تم توسيع read-only scopes إلى `team.manage` و`control.read` في سياسات أعضاء الفريق والإسنادات والفرق؛ لا يمنح control.read أي صلاحية كتابة أو ظهور شاشة إدارة الفريق.
- أضيف control.read إلى قراءة صور الرفوف، وأصبح رفع صورة الرف يعتمد count.entry.create بدلاً من role='counter'.
- تم جعل حضور العضوية self-write يعتمد count.entry.create أو team.manage أو control.read أو count.entry.read.
- تم توحيد شروط صلاحيات التطبيقات على الخادم: counter = app.counter.access + count.entry.create؛ supervisor = app.supervisor.access + team.manage + operation.read/operation.manage؛ monitoring = app.monitoring.access + control.read؛ admin = app.admin.access + إحدى صلاحيات الشاشات.
- أُعيد تعريف `count_update_role_permissions` و`count_can_assign_project_role` و`count_my_project_app_memberships` لرفض الأدوار غير المكتملة حتى عند تجاوز الواجهة.
- تحقق SQL: لا سياسات أو دوال تحتوي role enum checks للـ supervisor/counter/auditor؛ ACL للدوال الحساسة لا يمنح anon؛ authenticated فقط.
- لا تغييرات صفوف أو حسابات أو مشاريع، ولا QA fixtures.


## LVE-812 — تصحيح اختبار الواجهة
- تم تعديل assertions لتطابق رسائل الاعتماد التشغيلية الظاهرة للمستخدم بدلاً من رموز أخطاء الخادم الداخلية.


## LVE-813 — مواءمة اختبار نطاق العميل
- تحديث اختبار إنشاء الدور ليتوافق مع متغير roleClientId الموحد؛ لا تغيير إضافي في التنفيذ.


## LVE-814 — عرض نطاق الشاشات في جدول المستخدمين
- تحديث count_project_member_directory_v2 ليعيد صلاحيات شاشات النظام الأم إلى جانب صلاحيات إطلاق التطبيقات.
- أصبح عمود التطبيقات المسموحة يميز بين النظام الأم (العمليات/الفريق/المراقبة) وتطبيق المشرف وتطبيق العد وتطبيق المراقبة.
- لا تغيير في صلاحيات الدخول أو منح الصلاحيات؛ العرض يستند إلى permission codes المخزنة فعلياً.


## LVE-815 — الإغلاق النهائي
- الحالة COMPLETED للتنفيذ والنشر والتحقق الآلي المتاح.
- Node 170/170، Deno check Passed، Playwright 7 passed / 4 skipped، Cloudflare Pages commit parity Passed.
- Edge Function counting-provision-member v9 ACTIVE مع verify_jwt=true.
- main فقط؛ لا QA records؛ لا تغيير في بيانات العملاء/المشاريع/المستخدمين.
- قيد صريح: 4 اختبارات مصادقة تخطت بسبب غياب أسرار COUNTFLOW_* وبيانات المشروع/العضويات. لا ندعي اختبار الدخول الفعلي للحسابات الثلاثة.

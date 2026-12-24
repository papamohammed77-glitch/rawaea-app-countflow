# تحليل الفجوات — المستخدمون والصلاحيات — LVE-803

**التاريخ:** 3 ديسمبر 2026 — Africa/Cairo  
**الحالة:** DIAGNOSIS COMPLETED — لا تغييرات على التطبيق أو قاعدة البيانات في هذه المرحلة.  
**المستودع/الفرع:** papamohammed77-glitch/rawaea-app-countflow / main فقط.  
**HEAD عند التشخيص:** 0fa1b7dbd5c144ab5f14a9a3d891008096c44c5c  
**المصدر:** countflow-admin.html SHA c6052034ca5a45867b77d6b895810f54c4d02759؛ countflow.html SHA 41b1f8c3b1bca427dc73f467e5b4a7e16c74d98a؛ Countflow-supervisor.html SHA b350b93b5ede1d8cda74b73ac4fca71679345c9e؛ countflow-control.html SHA cdcfac96583df67db7087e1ae150b6e8a422fe96.  
**قاعدة البيانات:** rawaea-staging / hfzznsiprnwkpayskzhu — قراءة فقط.

## 1. ما تمت قراءته
- Reports/CONSTITUTION.md كاملاً، بما في ذلك الملحق العربي 2.0 وقواعد الحوكمة والتوثيق والاستمرارية.
- CURRENT_STATE.md كاملاً؛ آخر السجلات المضمنة فيه LVE-801 ثم LVE-800 ثم LVE-799. تمت مراجعة تقرير Operations E2E LVE-797، وتحليل LVE-795، ومخرجات LVE-802 الحية.
- مصدر countflow-admin.html كاملاً، مع مقاطع التنقل وتحميل المستخدمين وإنشاء/تعديل الأدوار وإسناد الدور.
- مصادر countflow.html وCountflow-supervisor.html وcountflow-control.html وcountflow-core.js ذات الصلة بالمصادقة والصلاحيات.
- قاعدة البيانات: تعريفات الجداول والقيود وRLS والسياسات والدوال والصلاحيات وعدد السجلات. لا DML/DDL.

## 2. الحالة الفعلية المثبتة

### قاعدة البيانات — DATABASE VERIFIED
- count_roles: أربعة أدوار نظامية.
- count_permissions: 32 صلاحية.
- count_role_permissions: 57 ربط صلاحية بدور.
- count_projects: صفر، وcount_members: صفر؛ لا توجد بيانات أعمال يمكن بها تنفيذ دخول E2E حقيقي دون إنشاء fixtures.
- count_members.role_id موجود، وقيود الدور تقبل supervisor وcounter وauditor وcustom.
- توجد جداول count_roles وcount_permissions وcount_role_permissions مع نطاقات client/project وحماية الأدوار النظامية.
- الدوال المتاحة تشمل count_my_project_admin_memberships()، وcount_my_project_app_memberships(permission_code)، وcount_project_member_directory_v2(project_ids)، وcount_project_assignable_roles(project_id)، وcount_update_project_member_role(member_id,role_id)، وcount_update_role_permissions(role_id,codes).
- count_my_project_app_memberships يتحقق server-side من permission code المطلوب ومن القدرات التشغيلية المساندة؛ التنفيذ متاح لـauthenticated ومرفوض لـanon.
- count_project_member_directory_v2 يعيد البريد الإلكتروني ومصفوفة application_permissions بعد فحص نطاق الوصول.
- count_update_project_member_role هو مسار تغيير الدور المحكوم server-side؛ لا ينبغي أن تعتمد الواجهة على تحديث count_members مباشرة.
- حسابات Auth: 1,872، بينها مالك واحد مؤكد. لم تُنشأ أو تُعدّل أي هوية.

### الأدوار والصلاحيات — CODE/DATABASE VERIFIED
- يوجد بالفعل محرر أدوار مخصصة داخل countflow-admin.html؛ يحفظ الأدوار في count_roles والصلاحيات عبر count_update_role_permissions.
- الصلاحيات تتضمن مفاتيح دخول التطبيقات: app.admin.access وapp.supervisor.access وapp.counter.access وapp.monitoring.access، إضافة إلى صلاحيات العمليات والفريق والمواقع والمراقبة.
- توجد حماية من تصعيد الصلاحيات عند إسناد دور مخصص، وحماية من إزالة آخر مشرف نشط داخل RPC.
- لكن محرر الأدوار منفصل في section/tab باسم roles، بينما المستخدمون في members؛ وهذا يخالف تجربة المستخدم المطلوبة.

## 3. الفجوات المثبتة

| الأولوية | المسار | الوضع الحالي | المطلوب |
|---|---|---|---|
| P0 | countflow.html | تسجيل الدخول يقرأ count_members ويشترط role='counter' | استخدام count_my_project_app_memberships('app.counter.access') حتى يعمل الدور المخصص |
| P0 | Countflow-supervisor.html | تسجيل الدخول يفرض role='supervisor'؛ قائمة أفراد الإسناد تفرض role='counter' | استخدام app.supervisor.access وcount_project_count_capable_members |
| P0 | countflow-control.html | الدخول يفرض role='auditor' | استخدام app.monitoring.access |
| P0 | countflow-admin.html | bootstrap يدعم مالك المنصة ومدير العميل فقط؛ لا يستهلك count_my_project_admin_memberships() | دعم عضوية المشروع ذات app.admin.access مع قصر المشاريع والشاشات وفق permission flags |
| P0 | countflow-admin.html | تغيير الدور ينفذ UPDATE مباشرًا على count_members في أكثر من handler | توحيد التغيير عبر count_update_project_member_role |
| P1 | countflow-admin.html | جدول المستخدمين لا يعرض البريد؛ أسماء التطبيقات مشتقة من role الثابت | تحميل count_project_member_directory_v2 وعرض البريد وapplication_permissions |
| P1 | countflow-admin.html | تبويبا الأدوار والمستخدمين منفصلان، وجدول توزيع أدوار مكرر | شاشة واحدة: إدارة الأدوار + نموذج المستخدم + جدول عضويات واحد |
| P1 | countflow-admin.html | تبويب فرق العمل ظاهر؛ يوجد قسم وhandlers مستقلة له | إزالة مدخل التبويب وواجهة إدارته من التنقل دون حذف جداول الفرق أو إفساد إسناد العمليات |
| P1 | countflow-admin.html | نموذج المستخدم يفرض اسم مستخدم داخلياً، ولا يوجد محرر اسم/اسم مستخدم من الجدول | تبسيط إنشاء الحساب إلى الاسم والبريد وكلمة المرور والدور؛ إضافة تعديل بيانات العضوية بأمان |
| P1 | التطبيقات | التحقق الحالي من الدور في بعض الصفحات قائم على قيمة enum لا الصلاحيات | جعل إذن دخول التطبيق مستنداً إلى role permissions server-side، مع إبقاء RLS/RPC حدود التنفيذ |
| P2 | اختبارات E2E | لا توجد مشاريع/عضويات أو حسابات اختبار مخصصة؛ Browser الحالي لا يثبت تفاعلاً مصادقاً | اختبارات المصدر وRPC rollback أولاً؛ E2E المصادق يظل OPEN حتى تتوفر جلسة واعتمادات معتمدة |

## 4. التصميم التنفيذي للمرحلة التالية
1. إبقاء الأدوار النظامية الحالية للقراءة فقط، مع دعم الأدوار المخصصة لكل عميل من محرر واحد داخل شاشة المستخدمين والصلاحيات.
2. إظهار صلاحيات التطبيقات كصلاحيات مستقلة قابلة للتحديد، وربطها بأسماء التطبيقات في جدول المستخدمين.
3. اعتماد count_my_project_admin_memberships() لتحديد مشاريع مستخدم النظام الأم وflags كل مشروع؛ لا تحميل كل مشاريع المنصة لمستخدم المشروع.
4. اعتماد count_my_project_app_memberships() في تطبيق العد والمشرف والمراقبة؛ لا مقارنة role enum لتحديد السماح بالدخول.
5. اعتماد count_project_member_directory_v2() لعرض البريد والتطبيقات المسموحة، وcount_project_assignable_roles() لقائمة الأدوار التي يجوز إسنادها، وcount_update_project_member_role() لتغيير الدور.
6. إزالة رابط وقسم إدارة فرق العمل من الواجهة فقط؛ الإبقاء على جداول وRPC ولقطات الفرق اللازمة لتدفق العمليات الحالي.
7. منع المستخدم من رؤية أي شاشة أو تنفيذ أي عملية لم تمنحها صلاحياته؛ إخفاء عناصر UI تحسين UX وليس بديلاً عن RLS/RPC.

## 5. القيود والسلامة
- لا تغيير في قاعدة البيانات أو Edge Function أو Auth في مرحلة التشخيص.
- لا إنشاء بيانات QA أو حسابات جديدة في قاعدة البيانات الفارغة.
- لا حذف فرق أو عضويات أو بيانات تاريخية.
- لا فروع إضافية؛ main فقط.
- نتيجة E2E المصادق: OPEN حتى تتوفر جلسة Browser واعتمادات اختبار آمنة. اختبارات المصدر وقراءة DB لا تُسوّق كبديل عنها.

## توصيات المرحلة التالية وتسليم الاستمرارية
1. **P0 — تطبيق تفويض الدخول في التطبيقات:** countflow.html وCountflow-supervisor.html وcountflow-control.html؛ الحالة المثبتة: فحوص role enum؛ العمل: استبدالها بدوال app-membership المصرح بها مع حفظ session/member context؛ القبول: custom role يحمل permission يدخل التطبيق، والدور الذي لا يحملها يُرفض، وanon يُرفض؛ الاختبار: static regression + SQL function/ACL checks؛ لا بيانات دائمة.
2. **P0 — دعم Admin للمشرف/المراقب:** countflow-admin.html؛ الحالة: bootstrap لا يستوعب project-admin memberships؛ العمل: تحميل count_my_project_admin_memberships() وتقييد المشاريع والوجهات والأزرار حسب flags؛ القبول: المشرف يرى العمليات والفريق فقط، والمراقب يرى شاشة المراقبة فقط، ولا يرى بيانات عميل/تراخيص/أصناف غير مصرح بها؛ الاختبار: source tests + permission matrix.
3. **P1 — دمج شاشة المستخدمين والأدوار:** countflow-admin.html؛ الحالة: قسمان وجداول مستخدم مكررة؛ العمل: شاشة واحدة، جدول عضويات واحد يعرض الاسم والبريد والدور والتطبيقات والحالة مع تحرير آمن؛ القبول: إنشاء/تعديل/تغيير دور/إيقاف واستئناف، مع حفظ قاعدة البيانات؛ الاختبار: unit/DOM tests ثم authenticated E2E عند توافر الاعتمادات.
4. **P1 — إخفاء إدارة فرق العمل:** إزالة navigation/section فقط؛ الإبقاء على team assignment contracts في العمليات؛ القبول: لا وجهة Teams في sidebar، ولا regression في إسناد فريق العملية.
5. **ابدأ من هنا:** HEAD 0fa1b7dbd5c144ab5f14a9a3d891008096c44c5c على main؛ اقرأ هذا التقرير وCURRENT_STATE.md، أعد قراءة المصادر الحية وعقود الدوال المذكورة، وتحقق من HEAD قبل أي كتابة. لا تعاود تنفيذ LVE-801 أو LVE-802.

**المرحلة 1 اكتملت. المرحلة 2 لم تبدأ.**  
**الملفات المعدلة في هذه المرحلة:** CURRENT_STATE.md، Reports/GAP_ANALYSIS_USERS_PERMISSIONS.md فقط.  
**البيانات:** لا توجد QA data أنشئت؛ لا يوجد DML/DDL.  
**الفروع:** main فقط.

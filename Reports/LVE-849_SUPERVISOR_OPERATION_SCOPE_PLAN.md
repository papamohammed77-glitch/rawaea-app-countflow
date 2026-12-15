# LVE-849 — عزل المشرف عن العمليات غير المسندة إليه

**التاريخ:** 15 ديسمبر 2026  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` — `main` فقط  
**قاعدة البيانات:** `rawaea-staging`  
**الحاكم:** Constitution v4.1 §3 يمنع إنشاء جداول جديدة. لن نضيف جدول ربط جديدًا.

## الخلاصة المعمارية بعد فحص المخطط

**لا يوجد حاليًا رابط مشرف-عملية.** `count_sessions` لا يحتوي `supervisor_member_id` أو ما يعادله. ولم يظهر جدول Supervisor/Operation مستقل في `public`. `count_members` عضوية مشروع فقط.

**لا يجوز استخدام `count_assignments` أو `count_session_teams` لربط المشرف.** trigger `counting_private.set_count_assignment_project_id()` يشترط `count.entry.create`، وRPC `count_assign_member_to_session` يختار الأعضاء ذوي `count.entry.create`، وفريق العملية يصنع snapshots للعدادين. هذا يثبت أنها طبقة توزيع العد لا علاقة إشراف.

**الحل المعتمد والمتوافق مع الدستور:** عمود واحد اختياري `count_sessions.supervisor_member_id` يشير إلى `count_members.id`، ويُتحقق خادميًا من تطابق المشروع وصلاحية `app.supervisor.access` والعضوية النشطة. هذا يسمح بمشرف رئيسي واحد لكل عملية. أي احتياج لتعدد المشرفين يجب أن يحسمه Owner قبل التنفيذ، وليس عبر عمود JSON/جدول جديد.

## الأدلة الحالية

- `count_sessions`: لا يوجد حقل مشرف. أعمدة العملية تتضمن id/project_id/status/created_by/site/branch وبقية إعدادات التشغيل فقط.
- `count_assignments`: session_id/member_id/location_id/status/assigned_at/project_id؛ trigger/RPC يطلبان count.entry.create. status: assigned/active/paused/done.
- `count_session_teams`: session_id/team_id/status/assigned_by؛ يرتبط بـcount_teams وsnapshot أعضاء الفريق. مسار إضافة الفريق يفحص count.entry.create لأعضاء الفريق.
- `count_members`: role/role_id/status/user_id/project_id؛ `role='supervisor'` يمثل العضوية بالمشروع ولا يعين العملية.
- Admin `loadOperationTeam()`: قائمة الأفراد مبنية على `memberCanCount()` ثم `count_assign_member_to_session()`. لا يوجد select/زر مشرف مستقل.
- Supervisor `loadSessions()`: يطلب جميع جلسات المشروع. RLS `can_read_count_session` تستخدم `is_supervisor(project_id)`، وهو project-wide.
- Supervisor `subscribe()`: project topic وجلسة محددة؛ trigger `countflow_broadcast_changes()` يرسل تحديثات session إلى project/session وجميع member topics.
- دور Supervisor الحالي: يتضمن app.admin.access/count.entry.create/operation.manage/location.manage/device.manage/export.create/reconciliation.approve وغيرها، وبه 4 عضويات مشروع نشطة. يلزم فصل الوصول الفعلي إلى التطبيق عن صلاحيات الإدارة/العد.

## تصحيح محاولة SQL السابقة

- ملف `database/migrations/20261215190000_countflow_supervisor_operation_assignment_scope_v1.sql` كان تصميمًا خاطئًا لأنه أعاد استخدام `count_assignments` كممثل لمشرف العملية، وحوى أيضًا مرجع `project_id` ملتبسًا.
- تطبيق Supabase فشل بخطأ `42702: column reference "project_id" is ambiguous` أثناء إنشاء سياسة، ولم يظهر الإصدار في `supabase_migrations.schema_migrations`.
- حُذف ملف الترحيل الخاطئ من `main` قبل إعادة المحاولة. تحققنا أن `supervisor_has_session_assignment()` غير موجود وأن `count_sessions.supervisor_member_id` غير موجود؛ لم يتغير المخطط أو سياسات RLS أو دور Supervisor ولم تكتب بيانات.
- لن ننفذ محاكاة JWT أو نضبط `request.jwt.claims` لانتحال Owner. تعديل System Role محصور بمسار Owner-only الفعلي.

## معايير القبول

1. عضوية المشروع وحدها لا تعرض أي عملية في Supervisor.
2. ربط عضو Supervisor بعملية من Admin يعرض هذه العملية فقط عبر REST/RPC/RLS.
3. تغيير/إزالة مشرف العملية ينعكس فورًا في القراءة وRealtime ويحتفظ بسجل التدقيق.
4. `count_assignments` و`count_session_teams` يظلان للعدادين فقط؛ لا يظهر المشرف ضمن فريق العد ولا KPI العد.
5. يظل المشرف قادرًا على إدارة أفراد العد للعملية المسندة إليه (الإضافة/الإراحة/التبديل) دون إدارة عملية أخرى.
6. لا يستطيع المشرف إنشاء/تعديل/إغلاق العملية أو تغيير المواقع/الكتالوج أو الاستيراد/التصدير أو اعتماد التسوية أو حل unknown intake.
7. لا يقرأ المشرف بيانات أعضاء/مواقع/حضور/أجهزة/أدلة/صور/أرصدة/تنبيهات/استثناءات إلا ضمن العملية المسندة، مع إبقاء Monitor/Admin/Owner منفصلين.
8. لا يقدر المشرف على الاشتراك في project topic أو session topic لعملية غير مسندة.
9. حساب المشرف متعدد المشروعات يرى عمليات الربط الفعلية فقط، ولا يُختار افتراضيًا مشروع لا يملك فيه عملية مسندة.
10. اختبارات SQL تنتهي بـROLLBACK، ولا تترك QA rows.

## خطة التنفيذ

### Phase 1 — رابط المشرف على سجل العملية
- إضافة nullable `count_sessions.supervisor_member_id uuid` فقط، مع FK إلى `count_members(id)` (ON DELETE SET NULL).
- trigger تحقق عند تعيين/تغيير العمود: العضوية active، الحساب active، نفس project، role يحتوي app.supervisor.access/team.manage/operation.read، ولا يكون Platform Owner actor.
- RPC `count_set_session_supervisor(p_session_id,p_supervisor_member_id)` (NULL للإلغاء) يقتصر على Owner أو Admin حقيقي بصلاحية team.manage + operation.manage، ويفرض حالة جلسة قابلة للإدارة. يمنع supervisor من تعيين نفسه أو غيره.
- لا تعدل count_assignments trigger أو RPC أو team snapshots للسماح بالمشرف.
- RLS تحديث count_sessions: لا تسمح للمشرف بمسار operation.manage العام؛ RPC وحده ينفذ الربط.
- سجل التغيير في audit من trigger الحالي على count_sessions، مع تفاصيل حقل المشرف.

### Phase 2 — Admin Operation workspace
- استعلام operation يحمّل supervisor_member_id والعضو المرتبط.
- حقل مستقل `operationSupervisorMember` لإسناد/تغيير المشرف، منفصل بصريًا وبيانيًا عن قائمة العدادين.
- `memberCanSuperviseOperation` يتحقق من app.supervisor.access + team.manage + operation.read.
- `memberCanCount` يستبعد أي عضوية لديها app.supervisor.access، حتى لو ظلت صلاحياتها التاريخية غير نظيفة.
- استدعاء `count_set_session_supervisor`; لا تحديث مباشر للعمود من المتصفح.

### Phase 3 — قاعدة الوصول والعمليات
- helper `is_assigned_session_supervisor(session_id)` يقارن session.supervisor_member_id بعضوية المستخدم النشطة في المشروع.
- can_read_count_session: supervisor permission ⇒ helper فقط؛ Admin/Monitor/Owner/Counter تبقى على قواعدهم الخاصة.
- تضييق RLS للعد/المتوقع/الإسناد/الموقع/الأعضاء/الحضور/الأجهزة/الصور/الأدلة/التنبيهات/unknown rows والمهام على session ID.
- تعديل count_session_kpis وcount_operation_member_kpis وcount_session_heatmap كي تستخدم can_read_count_session وتحتسب count-capable members فقط.
- السماح للمشرف المسند بإدارة counter assignments عبر session-bound RLS/RPCs؛ منع count.entries/presence الخاصة به.
- منع Supervisor من pending-intake resolution وrecount review/approval/session lifecycle/import/export/catalog writes.
- مراجعة `count_my_project_admin_memberships()` حتى لا يُعامل role Supervisor كـAdmin لمجرد permission قديمة `app.admin.access`. تحديث System Role الحقيقي نفسه يبقى Owner-only.

### Phase 4 — Realtime + Storage
- رفض project topic لمستخدم لديه app.supervisor.access.
- السماح بقناة العضوية الشخصية، وقناة العملية فقط عند is_assigned_session_supervisor(session_id).
- تعديل broadcast trigger لإرسال session events إلى supervisor member topic فقط عندما supervisor_member_id يطابقه؛ وعدم بث تغييرات مواقع المشروع أو الأجهزة غير المرتبطة إلى supervisor member topic.
- حذف project-channel subscription من Supervisor، وإزالة project-filtered shelf-images subscription واستعمال session channel/RLS.
- قصر Storage signed URL read للأدلة وصور الأرفف على session المربوطة؛ إلغاء صلاحية exports الخاصة بالمشرف.

### Phase 5 — Supervisor UX
- loadProjects يختار فقط المشاريع التي تحتوي جلسات مرئية حسب RLS.
- loadSessions يقرأ sessions المربوطة فقط؛ لا يُنشئ المشرف link من تطبيقه.
- إظهار supervisor كمالك متابعة للعملية فقط، وليس كعضو في قائمة العدادين/KPI.
- استمرار وظائف الدور الحالي للفريق فقط في سياق العملية المسندة.

### Phase 6 — إثبات وتسليم
- SQL tests عبر authenticated role لمشرف مسند وغير مسند، Counter، Monitor/Admin، وOwner؛ مع عمليتين داخل مشروع QA داخل transaction/Rollback.
- Unit/Playwright/CI مع asserts على Admin selection، no-session visibility، realtime channel names، and operation switching.
- get_issues/advisors بعد DDL، وفحص السياسات المتعددة permissive policies (OR semantics) حتى لا تبقى policy توسع الوصول.
- تقارير التنفيذ، CURRENT_STATE، HANDOVER_SNAPSHOT، ثم لاختبار كامل النظام ننتظر اكتمال Monitor.

## بوابات لا يجوز تجاوزها

- لا جداول جديدة، لا branches، لا مشاريع مؤقتة.
- لا تغيير في count_assignments إلى جدول متعدد الأدوار؛ يظل counter-only.
- لا تحذف/تعدل بيانات جلسات أو سجلات عد قائمة لتهيئة الاختبار.
- لا تنفذ Owner-only system role mutation بانتحال JWT؛ إذا لم يوجد Owner session حقيقي تبقى بوابة معلنة.
- لا تعدّل RAWAEA ERP أو SMART ERP.

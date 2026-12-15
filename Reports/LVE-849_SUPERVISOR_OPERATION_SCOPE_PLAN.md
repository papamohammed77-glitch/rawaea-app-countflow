# LVE-849 — خطة عزل تطبيق المشرف حسب ربط العملية

**التاريخ:** 15 ديسمبر 2026
**المستودع:** papamohammed77-glitch/rawaea-app-countflow — main فقط
**قاعدة البيانات:** rawaea-staging
**القرار المعماري:** لا ننشئ جدول ربط جديدًا. سجل المشرف في count_assignments (عضو المشروع + الجلسة + location_id=NULL) هو الربط الصريح الذي ينشئه Owner/Admin من تفاصيل العملية.

## ما تم إثباته قبل التعديل

- العضوية count_members تمنح الوصول إلى مساحة المشروع، ولا تعني ربطًا بكل عمليات المشروع.
- النظام الأم يربط الأشخاص بعملية محددة عبر count_assign_member_to_session(uuid,uuid)، الذي ينشئ count_assignments.
- التطبيق كان يجلب جميع count_sessions للمشروع؛ وسياسة القراءة تستند إلى is_supervisor(project_id) على مستوى المشروع.
- صفحة المشرف كانت تشترك في countflow:project:<project_id>، وسياسة Realtime كانت تسمح للمشرف بقراءة قنوات المشروع والجلسات على مستوى المشروع. كما كانت trigger broadcasts ترسل الجلسات إلى جميع قنوات الأعضاء.
- صلاحيات دور supervisor الحي كانت تتضمن app.admin.access, count.entry.create, operation.manage, location.manage, device.manage, export.create, reconciliation.approve وغيرها؛ وهذا لا يتوافق مع Constitution/ARCHITECTURE.
- لا يحتوي count_sessions على حقل مشرف؛ ولا توجد علاقة بديلة مستقلة. count_assignments متاح ويصلح للربط.
- يجب ألا يتحول رابط المشرف إلى سجل عد: يفصل النظام بين app.supervisor.access وapp.counter.access/count.entry.create.

## معايير القبول

1. المشرف الذي له عضوية مشروع فقط يرى صفر عمليات في ذلك المشروع.
2. بعد ربطه بعملية واحدة من Admin، يرى تلك العملية فقط، ولا يرى عمليات أخرى من المشروع نفسه، حتى عبر REST/RPC/Realtime/Storage.
3. إضافة عملية أخرى للمشرف من Admin تظهرها بعد حدث الإسناد؛ سحب إسناده يخفيها ويوقف بثها.
4. يظل Owner/Admin قادرًا على إدارة كل العمليات وفق صلاحياته، ولا تتغير صلاحيات Monitor/Auditor أو Counter.
5. يستطيع المشرف إدارة إسناد المندوبين داخل العملية المرتبطة، ويرى حضورهم وأجهزتهم ونتائج العد والفروق والاستثناءات لهذه العملية فقط.
6. لا يستطيع المشرف إضافة كمية عد أو تسجيل حضور/جهاز كعداد، أو تغيير دورة حياة العملية، أو تعديل المواقع/كتالوج الأصناف، أو استيراد/تصدير، أو اعتماد تسوية/إعادة عد، أو إدارة دور/حساب.
7. لا تظهر هوية المشرف كرأس فريق عداد ولا تحتسب ضمن مؤشرات أداء العد.
8. لا تصل للمشرف أحداث عمليات غير مرتبطة عبر project/member Realtime topics أو session topics.
9. تبقى بيانات Counter/Monitor/Owner كما هي، وتظل حسابات Supervisor متعددة المشاريع تعمل وفق العضوية الصحيحة لكل مشروع.
10. كل اختبارات QA معاملية تنتهي بـROLLBACK، ولا تترك أي صف QA.

## التنفيذ المرحلي

### Phase 1 — قاعدة البيانات والصلاحيات
- إنشاء counting_private.supervisor_has_session_assignment(p_session_id uuid)، STABLE SECURITY DEFINER، search_path=''، مع التحقق من auth.uid والحساب والعضوية النشطة ودور المشرف وصلاحياته ورابط نشط/مكتمل في count_assignments.
- جعل can_read_count_session وسياسات البيانات المرتبطة بالجلسة تعتمد هذا helper عندما يحمل المستخدم app.supervisor.access، مع إبقاء Owner وMonitor وCounter ومسارات Admin الأخرى.
- تقليص الدور المدمج Supervisor إلى صلاحيات الدخول والقراءة وإدارة الفريق للعملية المرتبطة؛ إزالة Admin/Counter/operation.manage وlocation/device/export/reconciliation/approval.
- تعديل assignment trigger وRPC النظام الأم لقبول Supervisor كهدف ربط (دون count.entry.create)، مع إبقاء Counter شرط count.entry.create.
- تمكين المشرف المرتبط من إدارة إسناد العدّادين داخل الجلسة عبر سياسات/guard محصورة بتلك الجلسة.
- تضييق RLS للجداول والبيانات التي تحمل session_id أو يمكن ربطها به، وسياسات Storage للأدلة/صور الأرفف/التصدير.
- تضييق helper الخاص بقنوات Realtime، ومنع بث session إلى member topic للمشرف غير المرتبط بها.
- رفض count_touch_presence للـSupervisor ما لم يكن له app.counter.access وcount.entry.create (أو control.read لمسار Monitor).

### Phase 2 — واجهات Admin وSupervisor
- Admin: فصل memberCanJoinOperation عن memberCanCount؛ يظهر Supervisor ضمن اختيار إضافة عضو لعملية واحدة فقط، ولا يدخل قائمة العدّادين/فرق العد.
- Supervisor: لا يقرأ إلا الجلسات التي يعيدها RLS؛ يترك project topic ويشترك بقناة عضويته الذاتية وقناة الجلسة المختارة فقط؛ يستقبل event ربط العملية من Admin على member topic.
- Supervisor: إخفاء رابط المشرف من roster وKPI؛ قصر فلتر أعضاء تفاصيل الصنف على العدّادين المسندين للعملية؛ تحديث سجل العضوية عند تغيير المشروع.

### Phase 3 — الإثبات
- SQL rollback fixture: مشرف + عدّادان + عمليتان، إسناد مشرف لعملية واحدة فقط، وبيانات مرتبطة بالعمليتين.
- إثبات SELECT عبر role authenticated: الجلسة المرتبطة تظهر وغير المرتبطة تختفي، وكذلك الإسنادات/العد/المتوقع/الحضور/الأجهزة/التنبيهات/الاستثناءات والصور.
- إثبات رفض RPC/الكتابة: count_record_entry، count_touch_presence، انتقال الجلسة، التصدير، الاستيراد، تعديل المواقع، reconciliation approval.
- إثبات Realtime topics: project denied للمشرف، session linked allowed، session unlinked denied، own member topic allowed، وتصفية broadcast لأحداث الجلسات.
- Unit/Playwright/CI على main، ثم تقرير مع الأدلة.
- QA cleanup/ROLLBACK، مع عدم لمس QA_P3.

### Phase 4 — القبول والتسليم
- تسليم تقارير GitHub وCI والـSHA. قبول المالك الحقيقي يبقى بوابة بشرية منفصلة؛ لا يُستبدل باختبار mock.
- دورة التكامل الكاملة بين التطبيقات تبقى مؤجلة حتى اكتمال Monitor.

## مراجع العمل
- Reports/CONSTITUTION.md (Section 8, 12, 13, 17)
- ARCHITECTURE.md (Supervisor boundary, engagement/session/assignment model)
- Reports/FINAL_EXECUTION_REPORT_LVE-845.md
- Reports/FINAL_EXECUTION_REPORT_LVE-2026-12-10-SUPERVISOR-ASSIGNMENT-SCOPE.md
- Reports/FINAL_EXECUTION_REPORT_LVE-2026-12-10-ASSIGNMENT-SUBTREE-INTEGRATION.md
- Reports/FINAL_EXECUTION_REPORT_LVE-848_SUPERVISOR_UX.md
- Live schema/RLS/function catalog on rawaea-staging, read-only discovery.

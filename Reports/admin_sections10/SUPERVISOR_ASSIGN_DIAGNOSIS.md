# G5 — تشخيص إسناد المشرف وفريق العدادات

**الحالة:** ROOT_CAUSE_CONFIRMED — عيب واجهة Admin في صفحة «تعديل العملية».  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` — الفرع `main`.  
**بيئة الاختبار:** Supabase `rawaea-staging` / `hfzznsiprnwkpayskzhu`.  
**قبل الإصلاح:** `countflow-admin.html` blob `7da8fc2e65ce91ce15bbcea23870e7b7349a6b27`.  
**بعد الإصلاح:** `countflow-admin.html` blob `fb267cf8fef491a319b9d306c3d97a9cb061aa5e`.

## 1) السبب الجذري

1. صفحة `#tab-operation-edit` كانت تعرض العميل والاسم والفرع والتاريخ والفرق والأفراد والخيارات المتقدمة، لكنها **لا تحتوي على حقل لاختيار المشرف**. موضعها: `countflow-admin.html:854–885`.
2. `openOperationEdit` كانت تحمّل العملية والفريق فقط، و`saveOperationEdit` كانت تحفظ بيانات العملية والفريق/الأفراد دون استدعاء RPC إسناد المشرف. المصدر السابق: `countflow-admin.html:4131–4241`.
3. توجد واجهة منفصلة في لوحة تفاصيل العملية (Operation Detail) تحمل `operationSupervisorPanel` وتستدعي `count_set_session_supervisor`. وجودها لا يعالج غياب اختيار المشرف في صفحة Edit نفسها.
4. لذلك الخلل المثبت هو `MISSING_UI` في صفحة Edit، وليس RPC مفقودة أو عمود قاعدة بيانات لا يتحدّث.

## 2) الإصلاح

- أُضيف `operationEditSupervisor` إلى صفحة Edit، مع خيار فارغ لإلغاء التكليف.
- الخيارات تُحمّل من عضويات المشروع نفسه فقط، وتخضع لـ `memberCanSupervise`: عضوية نشطة + `app.supervisor.access` + `team.manage` + `operation.read`.
- إذا تغيّر الاختيار يستدعي الحفظ `count_set_session_supervisor({p_session_id,p_supervisor_member_id})`؛ ولا يستدعيها عند عدم التغيير.
- العضوية الحالية غير المؤهلة تظهر كخيار تاريخي معطّل حتى لا يمحو حفظ غير مقصود التكليف الحالي.
- تُحدّث نسخة العملية في `state.allSessions` و`state.sessions` بعد نجاح الإسناد.
- لم يتغير Supervisor HTML أو Counter HTML أو RPC أو DDL أو RLS أو أي تبويب آخر.

## 3) تدقيق RPC وRLS

- `count_set_session_supervisor(uuid,uuid)`: SECURITY DEFINER؛ ACL للـpostgres وauthenticated. يتحقق من Owner/الإدارة، حالة العملية، والعضوية المؤهلة للمشرف في المشروع، ثم يحدّث `supervisor_member_id`.
- `count_team_assign_to_session(uuid,uuid)`: SECURITY DEFINER؛ يتحقق من الفريق والمشروع وصلاحيات `team.manage` و`operation.manage`، ثم ينسخ أعضاء الفريق إلى إسنادات المهمة.
- `count_assign_member_to_session(uuid,uuid)`: SECURITY DEFINER؛ يحمي إسناد العداد الفردي.
- `count_mission_team_candidates/add/remove`: SECURITY INVOKER wrappers، وعمليات التنفيذ الداخلية SECURITY DEFINER؛ جميعها تتطلب المشرف المعيّن للمهمة.
- `count_rotate_session_member`: SECURITY DEFINER؛ يقبل المشرف المعيّن لإراحة/استئناف/استبدال عداد، ويحفظ تاريخ الإسناد.
- سياسات القراءة: `count_sessions_read` تستعمل `can_read_count_session`، و`count_assignments_read` تستعمل `can_read_count_assignment`. الكتابة للإسنادات محكومة بـ `can_write_counter_assignment`.
- Counter Today يجلب عمليات العضو من `count_assignments` بحالتي `assigned/active` ثم يقرأ الجلسات المرتبطة.
- **لا يوجد عيب RPC أو RLS مثبت؛ لذلك لم تُضف سياسة ولم تُغيّر دالة أو مخطط.**

## 4) إعادة الإنتاج — QA_G5_

أنشئت بيانات اختبار بالبادئة `QA_G5_` واستخدمت حسابات Staging نشطة موجودة؛ لم ينشأ حساب Auth جديد.

| الكيان | القيمة |
|---|---|
| Client | `50100000-0000-4000-8000-000000000001` |
| Project | `50100000-0000-4000-8000-000000000002` |
| Branch | `50100000-0000-4000-8000-000000000003` |
| Session | `50100000-0000-4000-8000-000000000004` |
| Supervisor membership | `50100000-0000-4000-8000-000000000005` |
| Counter A / B | `...0006` / `...0007` |
| Team | `50100000-0000-4000-8000-000000000008` |

**النتائج:**
1. Owner (محاكاة auth subject) نفّذ `count_set_session_supervisor`؛ أصبح `supervisor_member_id=...0005`.
2. Owner نفّذ `count_team_assign_to_session`؛ أُسند Counter A بحالة `assigned` وأنشئ ارتباط الفريق بالمهمة.
3. Supervisor (محاكاة auth subject): `count_my_project_app_memberships('app.supervisor.access')` أعادت عضوية المشروع؛ استعلام `count_sessions` أعاد المهمة (1)، وقراءة إسنادات المهمة أعادت صفاً واحداً.
4. `count_mission_team_candidates` أعادت Counter B؛ و`count_mission_team_add` أضافته بحالة `assigned`.
5. `count_mission_team_remove` أعادت `removed_assignments=1` مع `count_entries_preserved=true` و`member_project_membership_preserved=true`.
6. `count_rotate_session_member(...,'replace',Counter B)` نجحت: Counter A أصبح `paused` وCounter B أصبح `assigned` مع `count_history_preserved=true`.
7. Counter B (محاكاة auth subject): الاستعلام أعاد جلسة واحدة وإسناده الشخصي (1).

**حد الاختبار:** تنفيذ PostgreSQL باستخدام `SET ROLE authenticated` و`request.jwt.claim.sub`؛ هذه محاكاة للهوية وليست HTTP JWT حقيقياً ولا اختبار متصفح حقيقياً.

## 5) التنظيف والاختبارات

- حُذفت QA بترتيب FK-safe، ثم حُذفت سجلات التدقيق المرتبطة بالمشروع والبادئة.
- إثبات الصفر: `count_clients=0`, `count_projects=0`, `count_locations=0`, `count_sessions=0`, `count_members=0`, `count_assignments=0`, `count_teams=0`, `count_team_members=0`, `count_session_teams=0`, `count_session_team_members=0`, `count_audit_log_project=0`, `count_audit_log_QA=0`, `count_user_audit_log_QA=0`, `auth_users_QA=0`.
- اختبارات G5 المصدرية (333 و334) **PASS**.
- CI الكامل على `dcb36cd05cdb75900a64e179b84a7f63fc231ec7`: **331/334 PASS، 3 FAIL**: اختبار تكلفة صنف في Items، اختبار أعمدة هوية المالك، واختبار قديم لتوقع استعلام G2. فشل خطوة الاختبارات منع خطوات E2E من العمل.

## 6) Owner CLICK_OK — اختبار المتصفح الحقيقي

1. افتح Admin > إدارة العمليات > افتح عملية مخططة ثم «تعديل العملية».
2. تأكد أن حقل «المشرف المسؤول عن العملية» يظهر، واختر مشرفاً نشطاً من نفس المشروع ثم احفظ.
3. أعد فتح Edit وتأكد من بقاء الاسم المختار. افتح حساب ذلك المشرف > «اليوم» وتأكد من ظهور العملية.
4. من المشرف افتح «فريق العملية»: أضف عداداً نشطاً ثم أزله، وتأكد من اختفاء التكليف مع بقاء عضوية المشروع.
5. من زر تبديل/إدارة الإسناد اختر عداداً آخر، وأكد الاستبدال؛ يجب أن يظهر القديم متوقفاً والجديد مسنداً.
6. افتح تطبيق العداد البديل > «اليوم» وتأكد من ظهور العملية المسندة. أعد فتح Admin للتحقق من حفظ الفريق والمشرف.
7. عند أي خلل: التقط Console مع اسم الخطأ ولقطة للشاشة قبل إجراء تغييرات أخرى.

**UNKNOWN_BROWSER_E2E:** لا يتوفر في جلسة التنفيذ HTTP JWT للمشرف ولا تحكم تفاعلي بالنقر في المتصفح؛ خطوات CLICK_OK أعلاه تكمل هذا التحقق.

## 7) التراجع

لا توجد تغييرات قاعدة بيانات. يمكن التراجع عن تعديل واجهة Admin بإرجاع commit `d978e855a8dc96b2a585614c7e39da4925c7dd0f`، وعن اختبارات المصدر بإرجاع commit `dcb36cd05cdb75900a64e179b84a7f63fc231ec7`.

# G10 — إصلاح البحث الذكي وإسناد فريق التنفيذ

**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` — `main`  
**Code/Test HEAD:** `595066c05e2b3f7d152a9ca39ad86daf13695812`  
**قاعدة البيانات:** `rawaea-staging` (`hfzznsiprnwkpayskzhu`)  
**الحكم الحالي:** UI + RPC + migration implementation committed; CI: **PENDING / NOT VERIFIED**.

## 1. تعريف الأدوار المعتمد

- **مشرف الجرد:** عضوية مشروع فعالة، role key = `supervisor`، مع صلاحيات `app.supervisor.access` و`team.manage` و`operation.read`. لا يظهر في اختيار مسؤولي الجرد.
- **مسؤول الجرد:** عضوية مشروع فعالة بدور مشروع غير مشرف، مع `count.entry.create`. هذا هو المستخدم الذي يُسند إلى العد ويستخدم `countflow.html`.
- لا يكفي وجود صلاحية دخول تطبيق عامة وحدها لتأهيل المرشح.

## 2. تشخيص الفجوات والإصلاح

1. البحث السابق كان يعتمد على لقطات العضويات المحملة وحدّ أول 500 عضو؛ أصبح تحميل أعضاء المشروع paginated.
2. اختيار المشرف ومسؤولي الجرد بات يعتمد على role + صلاحيات الدور الفعلية.
3. أضيفت إشارة إتاحة غير كاشفة `count.operation.assignable` إلى RPC دليل العضويات الحالي؛ تُظهر أن حساب المستخدم لا يحمل إسناد Counter نشطًا أو Supervisor في عملية مفتوحة بأي مشروع، دون كشف اسم أو تفاصيل أي عملية خارج نطاق الصلاحية.
4. نافذة إدارة المستخدم تعرض العمليات المسندة حاليًا وتتيح الإضافة والإزالة للمشرف أو مسؤول الجرد. الإضافة تستخدم `count_set_session_supervisor` أو `count_assign_member_to_session`، والإزالة تستخدم إلغاء المشرف أو `count_rotate_session_member(... pause)`، مع الاحتفاظ بسجل العد.
5. صفحة تعديل العملية تستبعد من ليس مسؤول جرد فعليًا، وتستبعد الحساب الذي لديه تكليف مفتوح آخر. قوائم المشرفين والفرق تُفلتر وفق الأهلية والإتاحة.
6. تحديث دليل العضويات والعمليات بعد الإضافة/الإزالة يمنع بقاء نتائج «متاح» قديمة.

## 3. سلامة الإسناد على الخادم

التغيير في الدوال القائمة يفرض حساب مستخدم واحد/عملية مفتوحة واحدة عبر عضوياته في المشاريع، ويغطي إسناد المشرف، والعداد الفردي، وربط الفريق، والاستبدال، والاستئناف. الحالات المفتوحة: `planned / active / paused / review`. لا يعتمد منع التكرار على واجهة المتصفح وحدها.

## 4. قاعدة البيانات والحدود

- تم تطبيق migration `20261225001043_countflow_single_active_operation_assignment_v1` لتقوية حواجز RPC القائمة.
- تم تطبيق migration `20261225002245_countflow_member_directory_operation_availability_v1` لإضافة علامة الإتاحة إلى الدليل القائم.
- لا جداول أو أعمدة جديدة، ولا تغييرات RLS/GRANT، ولا إضعاف للصلاحيات.
- إزالة مسؤول الجرد توقف الإسناد وتحتفظ بسجل العد؛ إزالة المشرف تفك رابط المشرف فقط.
- لم تُعد تفعيل العضويات التجريبية التي كانت بحالة `removed`، ولم تُنشأ حسابات أو عضويات أو فرق حقيقية لتجميل نتائج البحث.

## 5. الاختبارات

**GitHub Actions على Code/Test HEAD:**
- CountFlow quality gate: completed / success — run 51657450940 — [Actions](undefined)
- CountFlow Counter Quality: completed / success — run 51657450877 — [Actions](undefined)

**حدود القبول:** اختبارات Browser E2E تستخدم بيئة بيانات ومحاكاة RPC. لا يوجد إثبات لتسجيل دخول Owner أو Supervisor حقيقي ولا Owner CLICK_OK في هذه المهمة. الاختبارات الدائمة لا تنشئ بيانات في Staging.

## 6. ملفات التنفيذ

- `countflow-admin.html`
- `tests/unit/countflow-quality.test.mjs`
- `tests/e2e/smoke.spec.ts`
- `database/migrations/20261225001043_countflow_single_active_operation_assignment_v1.sql`
- `database/migrations/20261225002245_countflow_member_directory_operation_availability_v1.sql`

**QA:** لا تغييرات على QA_P3 أو QA_G8.  
**Last Updated By:** Lead CTO — 2026-12-25.

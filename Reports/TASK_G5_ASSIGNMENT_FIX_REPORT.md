# TASK G5 — تقرير إصلاح إسناد المشرف وفريق العدادات

**الحالة النهائية:** إصلاح واجهة Admin مطبق؛ مسارات الفريق والمشرف اجتازت اختبار SQL المحاكى؛ تأكيد المتصفح الحقيقي بانتظار Owner CLICK_OK.  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` — `main`.  
**Supabase:** `rawaea-staging` / `hfzznsiprnwkpayskzhu`.

## 1. السبب الجذري والإصلاح

- السبب المؤكد: صفحة «تعديل العملية» في Admin كانت بلا حقل لاختيار المشرف ولا استدعاء RPC لتغييره. كانت لوحة التفاصيل المنفصلة تحتوي على تعيين المشرف؛ لكن ذلك لا يتيح إسناده من نموذج Edit.
- الإصلاح في `countflow-admin.html`: إضافة `operationEditSupervisor`، تعبئته بمشرفي المشروع النشطين المؤهلين، تحميل القيمة الحالية، والسماح بإلغاء التكليف بخيار فارغ.
- عند تغيير القيمة فقط، يحفظ النموذج عبر `count_set_session_supervisor(p_session_id,p_supervisor_member_id)`، ويتحقق محلياً من عضوية المشرف وصلاحياته، ثم يحدّث نسخة العملية في الذاكرة.
- لا تغيير في RPC/DDL/RLS، ولا في Supervisor أو Counter app. لا تغييرات خارج Admin Operations وملف اختبار المصدر.

## 2. الملفات والأسطر

| الملف | التغيير |
|---|---|
| `countflow-admin.html:854–865` | حقل المشرف داخل نموذج تعديل العملية. |
| `countflow-admin.html:1386–1400` | قواعد صلاحية المشرف الحالية، دون تغيير. |
| `countflow-admin.html:4132–4270` | تحميل قيمة المشرف والتحقق والحفظ عبر RPC. |
| `tests/unit/countflow-quality.test.mjs` | اختبارا G5 المصدرية (رقما 333 و334). |

Commits:
1. `d978e855a8dc96b2a585614c7e39da4925c7dd0f` — إصلاح حقل المشرف والحفظ في Edit.
2. `dcb36cd05cdb75900a64e179b84a7f63fc231ec7` — اختبارات مصدرية لمسار Admin/المشرف/العداد.
3. `8914cc0e0fb2843dce0ed383cc90fbc1035af582` — تقرير التشخيص ونسخة الكود الحرفية في `Reports/admin_sections10/`.

## 3. تدقيق قاعدة البيانات

- `count_set_session_supervisor(uuid,uuid)`: SECURITY DEFINER، ACL: postgres + authenticated؛ يحدّث `count_sessions.supervisor_member_id` بعد تحقق العضوية والدور.
- `count_team_assign_to_session(uuid,uuid)`: SECURITY DEFINER؛ ينشئ ارتباط الفريق وإسناد أعضائه للمهمة.
- `count_mission_team_candidates/add/remove`: wrappers SECURITY INVOKER، وعمليات التنفيذ الداخلية SECURITY DEFINER؛ جميعها تتطلب المشرف المعيّن للمهمة.
- `count_rotate_session_member(...)`: SECURITY DEFINER؛ يقبل المشرف المعيّن لعمليات pause/resume/replace.
- RLS القراءة: `count_sessions_read → can_read_count_session` و`count_assignments_read → can_read_count_assignment`. القراءة والإسناد الشخصي للعداد تُحددان على مستوى المشروع/المهمة/العضو.
- لم يثبت خلل في RPC أو RLS؛ لا حاجة إلى توسيع صلاحيات قاعدة البيانات.

## 4. سيناريو QA_G5_ ونتائجه

أنشئت عميلة ومشروع وفرع وعملية مخططة وعضوية مشرف وعدادان وفريق. استُخدمت حسابات Staging الموجودة؛ لم يتم إنشاء Auth user جديد.

| الخطوة | النتيجة |
|---|---|
| Owner يربط المشرف بـ `count_set_session_supervisor` | PASS؛ حُفظ `supervisor_member_id`. |
| Owner يسند الفريق بـ `count_team_assign_to_session` | PASS؛ أُنشئ إسناد Counter A وارتباط الفريق. |
| قراءة مهمة المشرف وعضويته | PASS؛ عضوية المشروع ظهرت والاستعلام أعاد المهمة (1). |
| `count_mission_team_candidates` ثم `count_mission_team_add` | PASS؛ ظهر Counter B وأُضيف بحالة assigned. |
| `count_mission_team_remove` | PASS؛ `removed_assignments=1`، سجل العد وعضوية المشروع محفوظان. |
| `count_rotate_session_member` لاستبدال A بـ B | PASS؛ A أصبح paused، وB assigned، وتاريخ العد محفوظ. |
| Counter B يقرأ Today/الإسناد الشخصي | PASS؛ استعلام المهمة أعاد 1 والإسناد الشخصي أعاد 1. |

**نوع الإثبات:** SQL مع `SET ROLE authenticated` و`request.jwt.claim.sub` لمحاكاة Owner وSupervisor وCounter. هذه محاكاة سياق JWT داخل PostgreSQL وليست جلسات HTTP JWT حقيقية أو E2E عبر المتصفح.

## 5. تنظيف QA

أُزيلت بيانات QA بترتيب FK-safe، ثم سجلات التدقيق ذات الصلة. إثبات ما بعد التنظيف:

```text
count_clients=0
count_projects=0
count_locations=0
count_sessions=0
count_members=0
count_assignments=0
count_teams=0
count_team_members=0
count_session_teams=0
count_session_team_members=0
count_audit_log_project=0
count_audit_log_QA=0
count_user_audit_log_QA=0
auth_users_QA=0
```

## 6. الاختبارات وCI

- اختبارات G5 المصدرية الجديدة: **2/2 PASS** (test 333 و334).
- GitHub Actions على `dcb36cd05cdb75900a64e179b84a7f63fc231ec7`: **331 PASS / 3 FAIL من 334** في كل من Quality Gate وCounter Quality.
- الاختبارات الثلاثة الفاشلة: تحرير تكلفة الشراء في Items؛ حماية أعمدة هوية المالك؛ وتأكيد قديم في G2 Edit لصيغة إسقاط بيانات الجلسة. لا تتعلق بإسناد المشرف أو الفريق، ولم تُعدّل المناطق خارج النطاق.
- بسبب فشل مرحلة الاختبارات، لم تنفذ خطوات Browser E2E ضمن CI.

## 7. Owner CLICK_OK — الإتمام عبر المتصفح

1. في Admin > إدارة العمليات، افتح عملية مخططة > «تعديل العملية». تحقق من ظهور حقل «المشرف المسؤول عن العملية».
2. اختر مشرفاً نشطاً من المشروع نفسه، احفظ، ثم أعد فتح Edit وتحقق من بقاء الاختيار.
3. سجّل الدخول بحساب المشرف: يجب أن تظهر العملية في «اليوم» و«العمليات».
4. افتح «فريق العملية»: أضف عداداً نشطاً، ثم أزله. تحقق من اختفاء إسناد المهمة دون إزالة عضوية المشروع أو سجلات العد.
5. نفّذ «تبديل» لعداد بآخر متاح؛ يجب أن يصبح القديم paused والجديد assigned.
6. سجّل الدخول بالعداد البديل: يجب أن تظهر العملية في «اليوم». إذا كانت العملية planned فقط، فظهورها متوقع لكن بدء العد ينتظر تفعيلها من المشرف.
7. أعد فتح Admin وتحقق من بقاء المشرف وفريق العدادات. عند أي خلل، أرسل Screenshot وConsole error.

**UNKNOWN:** لا توجد جلسة Supervisor HTTP JWT أو أداة نقر تفاعلية للمتصفح في بيئة التنفيذ؛ لذا لم أدّعِ إجراء CLICK_OK أو E2E حقيقي.

## 8. التراجع

لا توجد تغييرات DB. يمكن التراجع عن إصلاح الواجهة بإرجاع `d978e855a8dc96b2a585614c7e39da4925c7dd0f`، والاختبار المضاف في `dcb36cd05cdb75900a64e179b84a7f63fc231ec7`. ملفات التقرير والكود تحت `Reports/admin_sections10/` توثيقية.

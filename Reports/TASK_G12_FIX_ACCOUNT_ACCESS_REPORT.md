# تقرير G12-FIX — حالة الحساب، إنشاء المستخدم، الإسناد وتدقيق العلاقات

**التاريخ:** 2026-12-27  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow`  
**الفرع:** `main` فقط  
**نقطة الاستئناف:** `G12-READ` — commit `c2d35de5d74ac4105789f3e6e781e86270910db6`  
**رأس المصدر والاختبارات قبل توثيق هذا التقرير:** `9b449d5740247d2454ff7b8c767e810cc0c893ce`  
**Supabase Staging:** `rawaea-staging` — المشروع `hfzznsiprnwkpayskzhu`

## 1. النتيجة التنفيذية

- **Create flow: PASS** — إنشاء حساب مستقل نشط دون `project_id`، دون خلية ربط للمستخدم الجديد، ودون تحذير/تأكيد يمنع الحفظ. الربط اللاحق من Users → Manage أو Operations → Edit.
- **App access: PASS** — بوابة الدخول تعتمد على وجود سجل حساب نشط. لا تُستخدم عضوية المشروع أو الإسناد كشرط تسجيل دخول. الحساب الموقوف، والحساب الذي يتعذر التحقق من حالته، يُمنعان من فتح مساحة التطبيق.
- **Operations assignment: PASS** — مصدر المرشحين حسابات مؤهلة من دليل الحسابات، لا قائمة عضويات المشروع وحدها. إنشاء/استعادة العضوية والإسناد يتمان في RPC ذري واحد.
- **Removal semantics: PASS** — إزالة الإسناد تحفظ التاريخ، تسجل الحدث، وتعيد الإتاحة عند عدم وجود عمل مفتوح آخر.
- **Tests: PASS** — فحوص المصدر والبناء وEdge TypeScript وPlaywright وSQL rollback اجتازت. تفاصيل الأعداد والتخطي موضحة في §8.
- **QA rows: 0** — لا حسابات أو عضويات أو إسنادات أو سجلات تدقيق بعلامة `QA_G12_` بقيت في Staging.
- **حدود الإثبات:** اختبارات دخول Auth الحقيقية لم تُنفذ؛ مجموعة Playwright تستخدم mock لبوابة Supabase، وبعض اختبارات الدخول الحقيقية/Owner تخطّتها CI لعدم توافر جلسة اعتماد موثقة. لم يُنشأ مستخدم دائم في Staging.

## 2. Phase 0 — تدقيق العلاقات قبل الإصلاح

### 2.1 الحساب مقابل الدخول

**المسار المؤكد في كل تطبيق:**

| التطبيق | فحص حالة الحساب | سلوك الحساب النشط دون عضوية |
|---|---|---|
| Admin | `countflow-admin.html:6800–6814` | يفتح مساحة حساب فارغة؛ لا تُحمّل بيانات مشروع |
| Supervisor | `Countflow-supervisor.html:129–210` | يفتح التطبيق وتظهر تبويبات اليوم/العمليات/الفريق/المؤشرات؛ اليوم فارغ |
| Counter | `countflow.html:1145–1208` | `activateEmptyCounterWorkspace()`؛ اليوم فارغ والكتابة مقفولة |
| Control | `countflow-control.html:107–132` | يحتفظ بالجلسة ويفتح لوحة مراقبة فارغة دون عمليات |

- التطبيقات الأربعة تقرأ صف المستخدم من `count_user_accounts` وتسمح بالمتابعة فقط عندما تكون `status='active'`.
- عند `paused` أو عند غياب صف الحساب أو تعذر قراءة الحالة: لا تُفتح مساحة التطبيق. النص المستخدم للمستخدم هو «هذا الحساب موقوف» عند حالة غير نشطة؛ أما خطأ الاستعلام فيظهر رسالة تعذّر التحقق ولا يسمح بالدخول.
- لا تُستخدم `count_my_project_app_memberships` كشرط مصادقة؛ تستخدم بعد فحص الحساب لتحديد **نطاق البيانات** فقط.
- Supervisor يحتفظ بالتبويبات الأربعة في المساحة الفارغة؛ لا تظهر بيانات مشروع أو عملية دون عضوية/إسناد مخوّل.
- لا يوجد وضع `disabled` صالح في قيد قاعدة البيانات الحالي؛ القيم المسموحة هي `active` و`paused`. أي قيمة غير `active` تُرفض برمجيًا، ويمثل `paused` حالة التعطيل المعتمدة في المخطط الحالي.

### 2.2 SQL علاقة الحسابات والعضويات

استعلامات القراءة المستخدمة:

```sql
select status, count(*) from public.count_user_accounts group by status;

select count(*)
from public.count_members m
left join public.count_user_accounts a on a.user_id=m.user_id
where a.user_id is null
  and not counting_private.is_platform_owner_actor(m.user_id);

select count(*)
from public.count_client_members m
left join public.count_user_accounts a on a.user_id=m.user_id
where a.user_id is null
  and not counting_private.is_platform_owner_actor(m.user_id);

select count(*)
from auth.users u
left join public.count_user_accounts a on a.user_id=u.id
where a.user_id is null
  and not counting_private.is_platform_owner_actor(u.id);
```

**النتائج الفعلية وقت التدقيق:**
- `count_user_accounts`: 2 حساب نشط، 0 حساب موقوف.
- عضويات مشروع بلا ملف حساب لمستخدم غير Owner: **0**.
- عضويات عميل بلا ملف حساب لمستخدم غير Owner: **0**.
- هويات Auth خارج CountFlow بلا ملف حساب: 1,873؛ لا تمثل عضويات CountFlow. فحص العلاقات أكد عدم وجود عضوية مشروع/عميل أو إدخالات/إسنادات CountFlow لهذه الهويات.
- العضويتان القديمتان بلا ملف حساب تخصان هوية مالك المنصة المحمية؛ لم تُحذف ولم يُغيّر تاريخها.
- قيد `count_user_accounts_status_check` يسمح فقط بـ `active` و`paused`.

### 2.3 تصحيح فشل الإغلاق الأمني

كان `counting_private.is_countflow_account_active(uuid)` يعتبر غياب صف الحساب نشطًا ضمنيًا لأنه كان يعتمد على عدم وجود صف بحالة غير نشطة. هذا يخالف P1: غياب سجل الحساب ليس حسابًا نشطًا.

**التصحيح المطبق:**
- الملف: `database/migrations/20261227015147_countflow_g12_strict_active_account_profile_v1.sql:1–24`.
- أصبح الشرط: `p_user_id IS NULL → false`؛ مالك المنصة المحمي فقط له استثناء صريح؛ وكل مستخدم آخر يحتاج صفًا في `count_user_accounts` بحالة `active`.
- لا تغيير لجداول أو أعمدة أو فهارس أو سياسات RLS.
- تحقق بعد التطبيق: حساب نشط → `true`؛ هوية بلا سجل حساب → `false`؛ مالك المنصة → `true`.
- صلاحية تنفيذ المساعد الخاص غير ممنوحة لـ `anon` أو `authenticated` أو `service_role`.

### 2.4 RLS وعزل البيانات

- جداول CountFlow العامة ذات البادئة `count_`: **43 مفعّل عليها RLS، و0 بدون RLS**.
- سياسات القراءة في `count_user_accounts` تسمح للمستخدم بقراءة سجله الذاتي أو للمالك؛ لا تشترط عضوية مشروع لفتح التطبيق.
- سياسات `count_members` و`count_sessions` و`count_assignments` و`count_session_team_members` تظل مسؤولة عن نطاق البيانات وصلاحيات المشروع/العملية. لم تُرخَ لتسهيل تسجيل الدخول.
- ظهرت في المخطط العام المشترك جداول أخرى غير بادئة CountFlow بلا RLS (من وحدات ERP/مشتركة، منها جداول الأصناف والمخزون والمستخدمين). لم تُعدّل ضمن G12 احترامًا لفصل مهام Items/Clients وقيود النطاق؛ يجب تتبعها بمهمة أمن مستقلة، وعدم اعتبارها إصلاحًا منجزًا في هذا التقرير.

## 3. Phase 1 — إنشاء الحساب وإدارة المستخدم

### 3.1 Create modal

- `countflow-admin.html:773–784`: توضيح أن الحساب سيُنشأ نشطًا ويمكنه تسجيل الدخول فورًا.
- `countflow-admin.html:777–778`: حقل المشروع مخفي افتراضيًا ويُستخدم فقط عند إرفاق **حساب موجود**؛ لم يعد خلية ربط إلزامية للمستخدم الجديد.
- `countflow-admin.html:7098–7122`: لا يوجد تحذير أو نافذة تأكيد لعدم الإسناد. عند عدم اختيار مشروع يُرسل الطلب دون `project_id`.
- رسالة النجاح صريحة: الحساب نشط/متاح ويمكنه الدخول فورًا؛ الإسناد يتم لاحقًا من المستخدمين أو تعديل العملية.
- الإسناد في وضع الحساب الموجود لا يزال يتطلب مشروعًا، وهذا هو المسار الصحيح في Users → Manage → «ربط بمشروع».

### 3.2 Backend Edge

- `functions/counting-provision-member/index.ts:407–485`: مسار `action=create` يقبل Account-first للمالك، وينشئ صف `count_user_accounts.status='active'` ويعيد `account_only:true`.
- في مسار الحساب المستقل لا يُنشأ `count_members` أو `count_assignments` حتى يحدث إسناد صريح لاحقًا.
- في مسار الحساب المرتبط بمشروع تُنشأ العضوية بحالة active؛ الإسناد إلى عملية منفصل عن إنشاء الحساب.
- Edge Function `counting-provision-member` موجودة ونشطة في Staging، الإصدار المنشور v18، و`verify_jwt=true`. لم تتغير شيفرة Edge في هذه المهمة لأن دعم Account-first موجود مسبقًا؛ تم تدقيقه واختباره من UI contract وTypeScript.

### 3.3 Users → Manage

- `countflow-admin.html:1930–2050` تقريبًا: النص يعرض حالة الحساب بوضوح: الحساب النشط يمكنه تسجيل الدخول؛ الحساب الموقوف لا يمكنه.
- لا تُعرض رسالة «لا يملك وصولاً تشغيلياً» على أنها منع للدخول؛ غياب الإسناد يعرض مساحة/عضويات فارغة فقط.
- إجراء «ربط بمشروع» يظل مرتبطًا بإدارة حساب موجود ويعيد استخدام هوية Auth نفسها.

## 4. Phase 2 — App access بوابة حالة الحساب

- Supervisor: `Countflow-supervisor.html:129–210`. يتحقق من الحساب أولًا، ثم يستعلم عن عضويات التطبيق. في غياب النتائج أو فشل استعلام العضويات، يفتح مساحة فارغة مع إظهار التبويبات الأربعة وعدم عرض بيانات عملية.
- Counter: `countflow.html:1145–1208`. يفتح مساحة اليوم الفارغة للحساب النشط دون إسناد، مع إزالة هوية العملية والعضوية وتصفير صلاحية الكتابة؛ الحساب الموقوف يمنع قبل استعلام العضويات.
- Control: `countflow-control.html:107–132`. الحالة غير النشطة تمنع الدخول قبل تحميل عضويات المراقبة؛ الحساب النشط دون عضوية يحتفظ بجلسة الدخول ويعرض لوحة خالية.
- Admin: `countflow-admin.html:6800–6814`. حالة الحساب تتحقق أولًا؛ الحساب النشط دون نطاق إداري يفتح حالة «لا يوجد إسناد» دون تحميل مشروع.
- في كل الحالات، فشل قراءة حالة الحساب **يفشل مغلقًا**؛ لا يتم تجاوز حالة الحساب بسبب فشل عضوية المشروع.

## 5. Phase 3 — Operations Edit ومصدر المرشحين والذرّية

### 5.1 مصدر الحسابات المؤهلة

- `countflow-admin.html:1537+`: `operationEditAccountCandidates(roleKey)` يشتق المرشحين من `state.allAccounts`، ويشترط حسابًا نشطًا.
- `countflow-admin.html:3101–3126`: تحميل الدليل يستخدم `count_user_directory()` للمالك و`count_project_assignable_account_directory(p_project_ids)` للمخوّلين بنطاق المشروع.
- المشرف يتطلب `app.supervisor.access` + `team.manage` + `operation.read`.
- العداد يتطلب `app.counter.access` + `count.entry.create`، إضافة إلى كون الحساب نشطًا.
- دليل المشروع لا يعرض حسابًا خارج نطاق إدارة المشروع/المشرف المعيّن. تُستبعد الحسابات المشغولة بإسناد مفتوح آخر وفق حارس G10 C2.
- تسمية تبديل العداد أصبحت «العداد البديل من الحسابات المؤهلة» في `countflow-admin.html:970` بدل الإيحاء بأن المصدر عضويات مشروع فقط.
- `state.allMembers` يظل مصدرًا لقائمة العضويات الحالية وسجل الفريق، وليس مصدر المرشحين الجدد.

### 5.2 RPCs الذرية

- `count_ensure_membership_and_set_supervisor(p_session_id uuid, p_user_id uuid)`.
- `count_ensure_membership_and_assign_member(p_session_id uuid, p_user_id uuid)`.
- `count_ensure_membership_and_replace_counter(p_session_id uuid, p_outgoing_member_id uuid, p_user_id uuid, p_location_ids uuid[])`.
- المهاجرات الأساسية: `20261227000100` و`20261227001400`؛ توسيع المشرف المعيّن: `20261227001800` و`20261227002000` و`20261227013009`.
- هذه RPCs تنفذ ضمن معاملة واحدة: قفل العملية والحساب/الهوية عند الحاجة، التحقق من الحساب النشط والدور والصلاحيات والنطاق والإتاحة، إنشاء/إعادة تنشيط `count_members`، ثم ربط المشرف أو إنشاء/استبدال `count_assignments`، وتسجيل الحدث.
- التنفيذ `SECURITY DEFINER` مقصود للكتابة الذرية عبر RPC ضيق، وليس تجاوزًا مفتوحًا: تُفحص هوية `auth.uid()` وصلاحية المالك/المشرف المعيّن ونطاق العملية والدور والحساب، ويُمنع `anon` من تنفيذ الدوال؛ ACL للمستخدمين المصرح لهم فقط.
- إعادة الإسناد إلى عضوية مشروع paused تعيد تنشيط **نفس صف العضوية** عند الإسناد الصريح فقط؛ لا تعيد تفعيل حساب موقوف ولا تنشئ هوية مكررة. migration: `20261227002200`.

## 6. Phase 4 — الإزالة ودلالة العلاقة (G10-FIX)

**مهم: لا يجوز تغيير `count_assignments.status` إلى `removed`.** هذا يخالف قيد الجدول وعقد G10-FIX المثبت. «removed» حدث علاقة، لا حالة حساب أو عضوية أو سجل إسناد تاريخي.

- إزالة العداد عبر `count_remove_member_from_session`: سجل `count_assignments` التاريخي يتحول إلى `paused`؛ وإذا وُجد صف snapshot في `count_session_team_members` فإنه يصبح `removed` مع `removed_at`؛ ويُكتب audit event `operation.counter.removed`.
- إذا لم يوجد snapshot لفريق العملية، لا ينشأ snapshot وهمي فقط لإظهار كلمة removed؛ يثبت حدث الإزالة في audit log ويحفظ سجل الإسناد.
- إزالة المشرف عبر `count_remove_session_supervisor`: تصفّر `count_sessions.supervisor_member_id` وتسجل `operation.supervisor.removed` مع هوية المشرف السابق.
- لا تتغير حالة حساب المستخدم أو عضويته بسبب إزالة الإسناد. تبقى عضوية المشروع active، وتصبح الإتاحة متاحة فقط إذا لم يبق إسناد مفتوح آخر عالميًا.
- مصدر التنفيذ: `database/migrations/20261227000200_countflow_g12_atomic_removal_audit_v1.sql:1–157`، مع حراسة الصلاحيات في `20261227001400`.
- هذا يحافظ على G10 C2 (منع الإسناد المتزامن عبر عمليات مفتوحة) وG10 C5 (إزالة حدث مع حفظ التاريخ).

## 7. Phase 5 — مصفوفة التحقق النهائي

| السيناريو | النتيجة | طريقة الإثبات |
|---|---|---|
| حساب active بلا عضوية → دخول مساحة فارغة | PASS | E2E للمواقع الأربعة + كود التطبيقات |
| Supervisor بلا عضوية → كل التبويبات، اليوم فارغ | PASS | Playwright + المصدر |
| Counter بلا عضوية → اليوم فارغ والكتابة مقفولة | PASS | Playwright + المصدر |
| Control بلا عضوية → مساحة فارغة دون بيانات مشروع | PASS | Playwright + المصدر |
| حساب paused | PASS | Playwright للتطبيقات الأربعة + بوابة DB |
| غياب سجل حساب عادي | PASS / fail-closed | اختبار SQL للمساعد بعد migration |
| إنشاء مستخدم دون project_id | PASS على UI contract | Playwright يتحقق من body وغياب project_id؛ Edge source v18 |
| إسناد عداد/مشرف من حساب بلا عضوية | PASS | E2E G12 + SQL lifecycle transaction |
| إزالة → available → إعادة إسناد بنفس العضوية | PASS | SQL transaction + E2E G12 |
| الإسناد إلى عملية أخرى مع وجود عمل مفتوح | PASS كحارس | RPCs وG10 C2 guard؛ لم يُنشأ ازدواج إسناد في QA |
| تسجيل دخول Auth فعلي لمستخدم جديد عبر كلمة مرور حقيقية | UNKNOWN | اختبارات الدخول الفعلية متخطاة/لا توجد جلسة اعتماد اختبار موثقة |
| تحديد العملية التي ظهرت في لقطة المالك تحديدًا | UNKNOWN | لم تصل لقطة/معرّف العملية في مادة هذه المهمة؛ لا يجوز استنتاجها من لقطة Staging عامة |

## 8. الاختبارات وQA

### 8.1 CI على commit `9b449d5740247d2454ff7b8c767e810cc0c893ce`

- `CountFlow quality gate` — **PASS**؛ `source-and-streaming-tests` نجح.
- Type-check deployed CountFlow Edge Function sources — PASS.
- Application scripts / streamed XLSX validation — PASS.
- Allowlisted Cloudflare Pages build — PASS.
- Playwright discovery — PASS.
- Public browser E2E — **72 passed, 5 skipped**.
- `CountFlow Counter Quality` — **PASS**؛ unit/source-contract tests — PASS؛ Counter browser E2E — PASS؛ **71 passed, 6 skipped**.
- اختبار `G12 Owner assigns accounts without memberships from Operations, removes them, then reassigns from Users` نجح في المجموعتين.
- اختبار `G12 app access is fail-closed on account status only across Admin, Supervisor, Counter and Control` نجح في unit/source-contract suite.
- الاختبارات المتخطاة تشمل تسجيل Supervisor الحقيقي، تسجيل Counter الحقيقي ومسار مسح ميداني فعلي، وبعض اختبارات Live Owner/بيئة الإنتاج التي تتطلب جلسة/اعتمادات. لذلك لا أصفها بأنها مصادقة Auth حقيقية مكتملة.

### 8.2 SQL lifecycle transaction — Staging

نفذ اختبار داخل `BEGIN … ROLLBACK` باستخدام حسابات اختبار Staging الموجودة، دون إنشاء حسابات دائمة:
1. إنشاء عضوية Counter مؤقتة بحالة paused.
2. RPC تعيد تنشيط نفس العضوية وتُسنِد العداد إلى العملية؛ الحساب يبقى active.
3. إزالة العداد: assignment التاريخي paused، حدث audit موجود، العضوية والحساب يظلان active، والإتاحة global تُستعاد.
4. إعادة الإسناد لنفس `member_id` دون duplicate، ثم الإزالة.
5. إسناد المشرف وإزالته: `supervisor_member_id` يعود NULL، والعضوية والحساب يظلان active، وحدث audit موجود.
6. تحويل الحساب مؤقتًا إلى paused والتحقق من أن المساعد الأمني يرفضه؛ حساب بلا سجل يُرفض؛ Owner exception يبقى صحيحًا.
7. تنفيذ `ROLLBACK` في نهاية الاختبار.

**النتيجة:** PASS. استعلام التحقق بعد rollback أعاد صفرًا في:
- `count_user_accounts` بعلامة QA_G12: 0
- `count_members`: 0
- `count_assignments`: 0
- `count_session_team_members`: 0
- `count_audit_log` بعلامة QA_G12: 0

### 8.3 تدقيق Staging النهائي

- Function status: `counting-provision-member` ACTIVE v18, `verify_jwt=true`.
- Schema migrations: migrations G12 حتى `20261227015147_countflow_g12_strict_active_account_profile_v1` موجودة في Staging.
- لا تغييرات جدول/عمود/قيد/فهارس أو سياسات RLS جديدة في G12 strict profile migration؛ تغييرها الوحيد `CREATE OR REPLACE FUNCTION`.
- RLS CountFlow: 43 جدولًا مفعّل RLS، صفر غير مفعّل.
- لم يتم نشر Edge جديد في هذه المهمة؛ Backend account-first موجود مسبقًا، وتم التحقق من مصدره وإصدار Staging المنشور.

## 9. تغييرات سابقة تم تدقيقها أو تصحيحها

- إزالة تحذير/confirmation Gate وخلية ربط الحساب الجديد: `3dae3c2ee4b5a9f8e27587812cc88799fe67ad00`.
- استعادة Supervisor full shell بلا عضوية: `7f9723a725edc04851eb2e651dfdf6319e6e8b1c`؛ يصحح رجوع restricted shell الذي ظهر في `d1a0d5b`.
- Counter empty workspace: `2188c68ba5b2611d51a8564b29b1189569005449`.
- Account directory candidates: `b46c49997f1dfeae93a7a783c550f94052e32908`.
- Atomic removal/audit: `55086f0ad7cca6fefd17a344fc345e7761be5ea1`.
- Unified assigned-supervisor mission add: `a7a47c8a846b0cd544570100153810be2faa380b`.
- Strict active-account profile helper + migration: `793ab98b3c7ab4386f9c5432d75211a19c83999d`.
- RPC recorder/test mismatch corrected: `c89339b9c163566399880c59aaef4a419ef62240` و`27671841253288b779122fa3a62ebc7e7b2626fe`.
- Create account-first submit E2E: `2b9c623e734150e8c1879db85bc6f485a4fad4e0`.
- G12 app access source-contract assertions: `9b449d5740247d2454ff7b8c767e810cc0c893ce`.
- تسمية حسابات الاستبدال صُححت إلى «الحسابات المؤهلة» في `88e155b3b8412d2737332a121971f23e865c74d1`.

## 10. ما بقي UNKNOWN أو خارج النطاق

1. **Auth E2E حقيقي:** لا توجد جلسة/اعتمادات اختبار موثقة تسمح بإنشاء مستخدم جديد ثم تسجيل دخوله فعليًا في متصفح بحساب كلمة مروره. الموجود مثبت عبر كود Edge، اختبار UI لعقد الطلب، اختبارات بوابة الحالة، وSQL transaction؛ لا يُدّعى أنه تسجيل دخول حقيقي.
2. **معرّف العملية في لقطة المالك:** لم تتوفر لقطة أو اسم/كود العملية ضمن مدخلات المهمة. Staging أظهر جلسة مخططة واحدة بلا مشرف في لقطة سابقة، لكن لا دليل كافٍ لربطها بصورة المالك.
3. **حالة disabled:** المخطط لا يسمح بها كقيمة مستقلة؛ المطلوب حاليًا تمثيله بـ paused. كل قيمة مختلفة عن active تُرفض من التطبيق والمساعد الأمني.
4. **RLS للجداول العامة غير CountFlow:** لم تُعدل هذه المهمة جداول ERP المشتركة التي لا تبدأ بـ `count_`؛ تُسجل كمهمة أمنية منفصلة ولا تختلط بنتيجة G12.

## 11. Rollback / الحماية التشغيلية

- تغييرات الواجهة والاختبارات موثقة بcommits مستقلة على `main`; الرجوع إليها يكون بـ `git revert` للـ commit المعني وليس force-push.
- Migration المساعد الأمني مُسجلة في Staging. عند الحاجة لتغييرها يُستخدم migration تصحيحي forward-only؛ لا يُنصح بإرجاع المنطق القديم الذي اعتبر غياب صف الحساب active.
- لا يوجد تغيير دائم لبيانات QA. كل اختبار SQL لدورة الحياة انتهى بـ ROLLBACK.
- لم تُمس Items أو Clients أو D-01–D-04 أو P1 duplicate-barcode.

## 12. التقييم الذاتي وإغلاق المهمة

- تم التحقق من أخطاء التنفيذ السابقة بدل افتراض نجاحها: سبب فشل assertion في تبديل العداد كان أن الاختبار نقر العضو `…192` ثم توقع `…194`؛ تم تصحيح معرف الصف المتوقع وأعيد CI بنجاح.
- تم تصحيح recorder الاختبار حتى يحتفظ بمعاملات RPC، وإضافة assertions صريحة للبوابة fail-closed.
- لم يُنشأ snapshot وهمي لإزالة تعيين لا يملك snapshot أصلًا؛ استُخدم audit event وعقد G10 كما هو.
- لم تُغير حالة `count_assignments` إلى `removed` لأن هذا يناقض constraint وعقد G10؛ `paused` هو تاريخ الإسناد و`removed` هو حالة snapshot العلاقة عند وجوده.
- **القرار:** تنفيذ G12-FIX مكتمل حسب حدود الإثبات الموثقة. لا توجد QA rows متبقية. المطلوب التالي من المالك هو مراجعة التقرير وتنفيذ CLICK_OK على الواجهة الفعلية؛ يبقى Auth browser acceptance الحقيقي غير مثبت إلى أن تتوفر جلسة اختبار صالحة.

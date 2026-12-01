# تحليل فجوات إدارة العمليات — CountFlow

**LVE:** LVE-795-OPERATIONS-GAP-ANALYSIS  
**التاريخ:** 1 ديسمبر 2026 — Africa/Cairo  
**المستودع:** papamohammed77-glitch/rawaea-app-countflow / `main` فقط  
**قاعدة البيانات:** `rawaea-staging` / `hfzznsiprnwkpayskzhu`  
**Base HEAD:** `85ebe69f9b54ac0a80163b084ca5c8bbf9bdbe97`  
**آخر تحديث:** LVE-796 — إصلاح HTML على `b7781a9115b5530ecae6b6da1df7d742b26027a6`، CI 145/145 وPlaywright 3/3 PASS.  
**مصدر الإدارة:** `countflow-admin.html` — `f0af2b479bd33f99f462f30132ce3ff940a63fa9`

## 1. الحكم التنفيذي

مسار إنشاء المهمة في قاعدة البيانات سليم في العقد والذرية، واختبار SQL الحي نجح مع تراجع كامل. لا يوجد دليل يبرر إعادة بناء نموذج العمليات أو تعديل RPC/ترحيلات Supabase. توجد مشكلة HTML مؤكدة في غلاف قسم العمليات، وفجوات قبول لا يمكن تغطيتها من جلسة المتصفح المتاحة، إضافة إلى عدم اتساق واضح بين عدد مداخل التنقل الفعلية وقاعدة التبويبات الخمسة في الدستور.

**الحالة الإجمالية:** PARTIALLY VERIFIED. لا يجوز إعلان اكتمال E2E التفاعلي أو ملف XLSX الحقيقي.

## 2. أدلة خط الأساس والحوكمة

| البند | النتيجة | تصنيف الدليل |
|---|---|---|
| الدستور | النسخة العربية 2.0 تحسم التفويض الفوري، main فقط، تقارير بعد كل مرحلة، وخمسة مجالات رئيسية | DOCUMENT ONLY |
| رأس main | `85ebe69f9b54ac0a80163b084ca5c8bbf9bdbe97`; التزام تحديث الدستور فقط | CODE VERIFIED |
| آخر مصدر Admin | `f0af2b479bd33f99f462f30132ce3ff940a63fa9` | CODE VERIFIED |
| CI على HEAD | Run 46694002707 — SUCCESS | DATABASE/CI VERIFIED |
| الفروع | `main` فقط | CODE VERIFIED |
| CountFlow DB | `rawaea-staging`, ACTIVE_HEALTHY | DATABASE VERIFIED |

رأس `CURRENT_STATE.md` السابق كان يشير إلى `0017f619...`، وهو SHA أقدم. بعد مطابقة GitHub ثبت أن `85ebe69f...` هو HEAD الحقيقي، وأنه تحديث للدستور دون تغيير مصدر التشغيل. عولج هذا التعارض في سجل المرحلة.

## 3. تحليل التبويبات وتجربة المستخدم

### التبويبات/المجالات الخمسة المطلوبة دستوريًا

| المجال الرئيسي | الموجود في المصدر | الاكتمال المثبت | الفجوة |
|---|---|---|---|
| نظرة عامة | `tab-overview` | مؤشرات المنصة، العمليات، الاتصال، آخر المهام | القبول التفاعلي المصادق غير مثبت |
| العملاء | `tab-clients` | دليل عملاء، حالات، بحث وترقيم صفحات، إنشاء مالك | رحلة مدير العميل وإدارة حسابه تحتاج E2E |
| إدارة العمليات | `tab-operations` | قائمة موحدة، بحث وفلاتر وفرز وترقيم صفحات، إنشاء، تفاصيل، فريق، استيراد، تسوية وتصدير | غلاف HTML غير متوازن؛ إنشاء عبر UI لم يختبر؛ XLSX الحقيقي غير مفحوص |
| الأصناف | `tab-products` | قائمة موحدة ومحرر واستيراد موحد ومسارات حفظ صور موثقة في LVE الأصناف | قبول المالك التفاعلي وملف Excel من بيانات فعلية غير مثبت |
| المستخدمون والصلاحيات | `tab-members`, `tab-roles`, `tab-teams` | عضويات وأدوار وفرق ولقطات إسناد | مصنفة حاليًا كوجهات تنقل منفصلة، لا كتجربة رئيسية موحدة |

### اختلاف التنقل

المصدر يعرض **10 أزرار تنقل**: overview, clients, operations, products, locations, members, teams, roles, license, audit، موزعة على ست مجموعات. الدستور يحدد خمسة تبويبات رئيسية. المضمون الوظيفي للخمسة الأساسية موجود، لكن بنية التنقل لا تمثل الحد الدستوري حرفيًا. المواقع والتراخيص والتدقيق وظائف مساندة، والفرق/الأدوار/المستخدمون أجزاء من مجال المستخدمين والصلاحيات.

**التوصية UX:** الإبقاء على خمس وجهات رئيسية فقط، مع إبقاء الوظائف الإدارية المساندة كأقسام/قوائم سياقية داخل المجال المناسب؛ لا حذف لأي شاشة أو RPC أو جدول. يحتاج هذا Change Set منفصلًا يجرب owner/client-manager/supervisor لأن إظهار بعض الأزرار مشروط بالمالك، ولأن فتح أقسام ثانوية مرتبط بدوال التنقل الحالية. لم يُجر هذا التغيير في LVE-795 حتى لا تتداخل إعادة هيكلة التنقل مع تصحيح مصدر HTML المحدود واختبار إنشاء المهمة.

### نقطة الدخول الموحدة والحقول

- يوجد زر رئيسي واحد `data-tab="operations"` باسم «إدارة العمليات».
- `tab-projects` و`tab-sessions` قديمان، مخفيان بـ`class="section hidden"` ولا توجد لهما أزرار `data-tab`. بقاؤهما في DOM مقصود للتوافق التاريخي. لا يوجد نداء تنقل ظاهر من المستخدم العادي إليهما.
- نموذج إنشاء المهمة يحتوي خمسة حقول أساسية فقط: العميل، اسم المهمة، الفرع، نوع العملية، موعد البداية الإلزامي. الكود والمنطقة الزمنية والنهاية والأولوية وطريقة العد والتعليمات داخل تفاصيل مطوية، وكذلك الإسناد وإعدادات العد.
- النموذج يستخدم `count_create_task_for_client` ولا يستخدم المسار القديم `count_create_session_with_teams` مباشرة.

## 4. سلامة عقد الإنشاء والبيانات

### عقد RPC

الـsignature الحي:

`count_create_task_for_client(uuid,text,text,timestamptz,uuid[],uuid[],text,text,timestamptz,text,smallint,text,boolean,boolean,boolean,boolean,text) -> jsonb`

الواجهة ترسل نفس الوسائط المسماة: `p_client_id`, `p_name`, `p_branch_name`, `p_planned_start_at`, `p_team_ids`, `p_member_ids`, `p_operation_code`, `p_operation_type`, `p_planned_end_at`, `p_timezone`, `p_priority`, `p_counting_mode`, `p_show_expected_quantity`, `p_capture_images`, `p_require_images`, `p_allow_unknown_products`, `p_instructions`.

خصائص الدالة الحية:
- `SECURITY DEFINER` مع `search_path=''`.
- `anon` لا يملك EXECUTE؛ `authenticated` يملك EXECUTE.
- تتحقق من صلاحية العميل والنطاق، وحقول المهمة والتوقيت والمنطقة الزمنية.
- تعيد استخدام مساحة العميل، وتمنع الدمج التلقائي للمساحات المتعددة.
- تنشئ الفرع مع قفل transaction advisory لمنع التكرار، وتنشئ العملية وإسناد الفريق من خلال المسار الذري.
- لا تنشئ حركة مخزون أو قيدًا ماليًا أو كمية عد.

**القرار:** لا خلل عقد RPC مثبت؛ لا ترحيل أو ACL إضافي مطلوب في هذه المرحلة.

### خلل HTML المثبت

في `countflow-admin.html`:
- سطر قسم العمليات يحتوي افتتاحين متداخلين للنص `<section id="tab-operations"` بدل جذر وحيد.
- سطر سجل المهام يفتتح panel/row بعنوان «المهام»، ثم يفتتح panel/row ثانٍ بعنوان «سجل جميع المهام» دون إغلاق الأولين.
- عدّ عناصر `div` في مقطع القسم غير متوازن بفارق عنصرين.

هذا ليس تغييرًا وظيفيًا في عقد البيانات، لكنه قد يجعل حاويات تفاصيل المهمة التالية أبناءً لحاوية صف/لوحة غير مقصودة. الإصلاح المقترح محدود: إزالة افتتاح القسم الزائد، وحذف غلافي panel/row المكررين والإبقاء على لوحة سجل واحدة. يضاف اختبار مصدر يثبت جذرًا واحدًا وتوازن `div` وعدم رجوع العنوان المكرر.

## 5. نتيجة اختبار التكامل الفعلي

تم تنفيذ `tests/operations-task-create-rollback.sql` من main على قاعدة CountFlow:

1. التحقق من وجود Auth owner مؤكد.
2. إنشاء عميل QA داخل معاملة.
3. استدعاء `count_ensure_client_workspace` مرتين وإثبات idempotency.
4. إنشاء مهمتين مختلفتين في مساحة واحدة وفرع واحد.
5. التحقق من صفين في `count_operation_overview`.
6. تنفيذ planned → active → paused → active.
7. إثبات رفض اسم فرع فارغ برمز `INVALID_TASK_CONFIGURATION`.
8. `ROLLBACK` كامل.

النتيجة المعلنة من استعلام التنفيذ: PASS، وكان صف QA واحدًا مرئيًا داخل المعاملة. بعد التنفيذ أثبتت قراءة الجداول صفرًا في: clients/projects/sessions/locations/members/products/catalog_products/client_products/teams/team_members/session_teams/session_team_members/assignments/entries/import_batches/import_rows/expected_balances/reconciliation_runs/exports.

البيانات المرجعية التي لم تُحذف: settings=1، roles=4، permissions=28، role_permissions=52، Auth users=1,872.

## 6. مصفوفة الفجوات

| الأولوية | الفجوة | الحالة | دليل القبول/الإغلاق |
|---|---|---|---|
| P1 | HTML غير متوازن في لوحة العمليات | **CLOSED — LVE-796** | جذر section واحد، divs متوازنة 61/61، اختبار Node regression، وCI أخضر 145/145 |
| P1 | دخول المالك وإنشاء مهمة عبر UI ثم فتحها | OPEN | Playwright owner auth على متصفح حقيقي/سر CI، نجاح إنشاء وفتح المهمة مع تنظيف QA |
| P1 | تعيين فريق/أفراد من الواجهة ومراجعة snapshot | OPEN | حسابات مشرف/مندوب معتمدة، إسناد وعرض snapshot وتحقق DB ثم ROLLBACK |
| P1 | مهمة مكتملة + تسوية معتمدة + XLSX حقيقي | OPEN | Edge response 200، تنزيل ملف فعلي، ZIP integrity، 3 sheets/حقول/صور، ثم rollback وحذف Storage عبر API |
| P1 | orphan Storage image سابق | OPEN | حذف الكائن باستخدام Storage API وإعادة استعلام object key=0 |
| P1 | 65 جدول ERP عام بلا RLS | CONFIRMED خارج CountFlow | خطة سياسات لكل جدول واعتماد التطبيقات المالكة ثم اختبار صلاحيات قبل/بعد؛ لا تفعيل RLS منفردًا |
| P2 | عشرة أزرار تنقل بدل خمسة مجالات رئيسية | CONFIRMED | خريطة five-primary + supporting views دون فقد الوظائف، E2E للأدوار الثلاثة |
| P2 | قبول بصري Owner Desktop/Mobile | OPEN | Playwright authenticated + مراجعة عرض فعلية |
| P2 | اختبار supervisor/counter offline/camera/realtime | OPEN | أسرار حسابات معتمدة + أجهزة/شبكة حقيقية |

## 7. حدود الأثر والتغيير

- لم تُعدل ترحيلات Supabase ولا ACL/RLS ولا RPC؛ لم يوجد خلل عقد مثبت.
- اختبار SQL انتهى بـROLLBACK؛ لا توجد صفوف QA علائقية جديدة.
- إعدادات المنصة والأدوار والصلاحيات والحسابات القائمة حفظت.
- لا حركات مخزون أو تسوية دائمة أو قيود مالية أنشئت.
- لم يُنشأ فرع أو مستودع أو ملف مؤقت.
- كائن Storage اليتيم المذكور سابقًا باقٍ ولم يُنشأ في هذه المهمة.

## 8. نتيجة المرحلة

**COMPLETED:** قراءة الوثائق المطلوبة، مطابقة main والمصدر الحي، تحليل المجالات الخمسة، مراجعة عقد RPC، إعادة اختبار SQL للإنشاء والتراجع، تأكيد عدم بقاء QA rows.

**CLOSED:** إصلاح HTML واختبار الانحدار في LVE-796؛ الجذر واحد وdivs=61/61 وCI 145/145 + Playwright 3/3.  
**OPEN:** تجربة UI المصادقة، إسناد فريق فعلي من الواجهة، تصدير وفحص XLSX حقيقي، حذف Storage orphan، تحويل التنقل إلى خمسة مجالات دون حذف الوظائف، ومعالجة تحذير RLS legacy في نطاق مالكيه.

### توصيات المرحلة التالية وتسليم الاستمرارية

1. **CLOSED — إصلاح HTML:** `countflow-admin.html` و`tests/unit/countflow-quality.test.mjs` في commit `b7781a9115b5530ecae6b6da1df7d742b26027a6`. القبول تحقق: section واحد، div count 61/61، Node 145/145، Deno PASS، Pages PASS، Playwright 3/3.
2. **P1 — لا تغير RPC/DB:** عقد `count_create_task_for_client` حي مطابق؛ لا migration جديدة ما لم يظهر regression جديد بدليل.
3. **P1 — Owner E2E:** يلزم حساب Owner فعال وBrowser/Playwright يتحكم بالمتصفح؛ إنشاء عميل/مهمة QA، فتح المهمة، إسناد فرق/أفراد، ثم rollback أو إزالة QA بعد الاختبار.
4. **P1 — XLSX:** يتطلب جلسة completed وتسوية approved ومصدر صور صالح. نفّذها داخل معاملة/بيانات مؤقتة، ثم نزّل المصنف وافحصه قبل cleanup.
5. **P1 — Storage:** حذف object `f8ef7b0c-fc0f-4fad-a849-880b1e9dab41` عبر Supabase Storage API فقط. لا تستخدم DELETE على `storage.objects` عبر SQL.
6. **P2 — five-tab UX:** صمم تنقلًا رئيسيًا بخمسة مجالات مع subviews ضمنية للمواقع والفرق والأدوار والتراخيص والتدقيق؛ لا تحذف المحتوى أو RPC.
7. **P1 — Legacy RLS:** خارج CountFlow؛ راجع مالك ERP وجميع سياساته وواجهاته قبل التفعيل. لا تطبق سلسلة enable-only على الجداول الـ65.

**نقطة الاستئناف:** اقرأ هذا التقرير ثم قارن HEAD الحالي على main قبل أي كتابة؛ لا تعِد SQL rollback الناجح دون regression جديد. **المرحلة 1 اكتملت. المرحلة 2 اكتملت في LVE-796. المرحلة 3 المصادقة/التصدير الحقيقي ما زالت OPEN.**  
**آخر main قبل LVE-797:** `c135fe6c3ddded51e8c1abff323ebe99d2c3e872`; آخر commit مصدري `b7781a9115b5530ecae6b6da1df7d742b26027a6`.  
**CI المصدري:** run 46698649161 — SUCCESS (145/145 + Deno + Pages + Playwright 3/3).  
**الملفات التي تغيرت في المرحلة الحالية:** `CURRENT_STATE.md`، `Reports/GAP_ANALYSIS_OPERATIONS.md`، `Reports/FINAL_EXECUTION_REPORT_LVE-795-OPERATIONS-GAP-ANALYSIS.md`.  
**المخلفات المفتوحة:** Storage image واحدة قديمة؛ لا QA business rows؛ لا فروع إضافية.  
**ابدأ من هنا:** [تقرير تحليل الفجوات](./GAP_ANALYSIS_OPERATIONS.md) ثم المصدر الحي على `main`.
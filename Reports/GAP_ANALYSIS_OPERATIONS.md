# تحليل فجوات إدارة العمليات — CountFlow

**LVE:** LVE-795-OPERATIONS-GAP-ANALYSIS  
**التاريخ:** 1 ديسمبر 2026 — Africa/Cairo  
**المستودع:** papamohammed77-glitch/rawaea-app-countflow / `main` فقط  
**قاعدة البيانات:** `rawaea-staging` / `hfzznsiprnwkpayskzhu`  
**Base HEAD:** `85ebe69f9b54ac0a80163b084ca5c8bbf9bdbe97`  
**آخر تحديث:** LVE-800 — خمسة مجالات رئيسية، 5 روابط فرعية، فتح سجل التدقيق يعيد تحميل البيانات؛ Node 148/148 وPlaywright 4/4 المنفذة PASS؛ المصادقة الحقيقية وXLSX وStorage orphan ما زالت OPEN.  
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
| P2 | عشرة أزرار تنقل بدل خمسة مجالات رئيسية | **CLOSED — LVE-799** | خمسة data-tab وخمسة data-subtab؛ اختبار Node وPlaywright للمجالات والروابط والقائمة المطوية؛ حفظ IDs/sections/permissions |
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

---

## LVE-798 — إعادة تحقق Operations E2E وتحليل معمارية التنقل

**HEAD المتحقق:** `7f8670d503369bf3d0e13e1746f1cae9d73a4e2d` على `main`؛ SHA `85ebe69f...` في الطلب نقطة تاريخية.  
**مصدر Admin:** blob `32180f62861b8534a57761936ec6376745f884e0`.

### 9.1 خط الأساس — DATABASE VERIFIED
| الكيان | العدد |
|---|---:|
| العملاء / المساحات / المهام | 0 / 0 / 0 |
| المواقع / الأعضاء / الفرق | 0 / 0 / 0 |
| الأصناف / كتالوج الأصناف / أصناف العملاء | 0 / 0 / 0 |
| أعضاء الفرق / فرق المهام / لقطات الأعضاء | 0 / 0 / 0 |
| الإسنادات / أحداث العد | 0 / 0 |
| دفعات الاستيراد / صفوفها | 0 / 0 |
| الأرصدة المتوقعة / التسويات / التصديرات | 0 / 0 / 0 |
| Auth users / المالك المؤكد | 1,872 / 1 |
| إعدادات المنصة / الأدوار / الصلاحيات / ربط الأدوار | 1 / 4 / 28 / 52 |
| كائن Storage السابق | 1 |

### 9.2 المداخل العشرة — CODE VERIFIED
| # | data-tab | التسمية | المجموعة | قيد الظهور |
|---:|---|---|---|---|
| 1 | overview | نظرة عامة | الرئيسية | عام |
| 2 | clients | دليل العملاء | إدارة العملاء | Owner only |
| 3 | operations | إدارة العمليات | العمليات والتكليفات | وفق صلاحية الحساب |
| 4 | products | الأصناف | البيانات المرجعية | وفق صلاحية الحساب |
| 5 | locations | المواقع | البيانات المرجعية | وفق صلاحية الحساب |
| 6 | members | المستخدمون | الفريق والصلاحيات | وفق صلاحية الحساب |
| 7 | teams | فرق العمل | الفريق والصلاحيات | وفق صلاحية الحساب |
| 8 | roles | إدارة أدوار المستخدمين | الفريق والصلاحيات | وفق صلاحية الحساب |
| 9 | license | إدارة التراخيص | الحوكمة والرقابة | Owner only |
| 10 | audit | سجل التدقيق | الحوكمة والرقابة | Owner only |

### 9.3 مراجعة عناصر Operations — CODE VERIFIED
- مدخل واحد ظاهر؛ نموذج إنشاء المهمة خمسة حقول أساسية، والباقي خيارات مطوية.
- `tab-projects` و`tab-sessions` يحملان `hidden` و`aria-hidden=true)، بلا data-tab أو activateTab call أو رابط تنقل. الزر القديم لإنشاء جلسة داخل القسم المخفي فقط.
- لا أزرار ظاهرة بلا handlers. `applyOperationFilters` مخفي وزائد لأن الفلاتر تلقائية؛ P3.
- **مخاطرة تحتاج اختباراً:** `operationCreateMember` ينفذ provisioning ثم assignment في طلبين منفصلين؛ فشل الطلب الثاني قد يترك عضوية بلا إسناد. لم يرصد فشل أو بيانات يتيمة الآن.

### 9.4 P1 blockers
- **UNKNOWN/OPEN:** Browser المتاح للقراءة فقط؛ محاولة قراءة صفحة Admin فشلت بسبب إذن المضيف. لا بيانات اعتماد أو JWT متاحة، ولا توجد بيانات أعمال. لم يتم إنشاء QA.
- **DATABASE VERIFIED:** عقد RPC مطابق؛ اختبار rollback السابق LVE-795 ناجح ولم يُكرر دون regression.
- **CODE VERIFIED:** Edge Function `counting-export-session` v18 و`verify_jwt=true)، تشترط Bearer JWT ومالكاً مؤكداً ومهمة completed وآخر تسوية approved ونتائج معدودة.
- **CODE VERIFIED:** Client Balance يبني ثلاث أوراق: «ملخص المهمة»، «نتائج الأصناف»، «مواضع الجرد». **OPEN:** لا استدعاء أو تنزيل أو فحص XLSX حقيقي بسبب انعدام المهام والتسويات وغياب JWT وأداة invoke/download.
- لم تُنشأ بيانات QA؛ كائن Storage اليتيم السابق لم يُحذف لغياب Storage API action، وحذف metadata عبر SQL ممنوع.

### 9.5 خريطة التجميع المقترحة
| المجال الدستوري | الوجهات الحالية |
|---|---|
| نظرة عامة | overview + audit كعرض نشاط/تدقيق للمالك |
| العملاء | clients + locations داخل تفاصيل العميل/مساحة بياناته |
| إدارة العمليات | operations + تفاصيل المهمة/الفريق/الاستيراد/التسوية/التصدير |
| الأصناف | products |
| المستخدمون والصلاحيات | members + teams + roles |
| إعدادات المنصة | license كصفحة فرعية ضمن إعدادات المالك في Overview |

**المخاطر:** تداخل data-tab وactivateTab وevent handlers، شروط owner-only، تحميل البيانات المشروط باسم الوجهة، projectPicker، واعتماديات Supervisor/Counter أو deep links. لا تخلط إخفاء الواجهة بالتفويض الخادمي.

**التوصية:** خمسة أزرار رئيسية فقط مع subnavigation سياقي، مع الإبقاء على IDs وRPC والجداول والأقسام القديمة أولاً. القبول: خمسة data-tab بالضبط، جميع الوظائف قابلة للوصول، اختبارات Owner/Client Manager/Supervisor، RTL/mobile/keyboard، دون تغيير DB أو ACL/RLS بلا دليل.


### توصيات المرحلة التالية وتسليم الاستمرارية

1. **P1 — Authenticated E2E:** يلزم Browser تفاعلي بصلاحية المضيف أو Playwright runner، مع أسرار Owner/Supervisor/Counter مخزنة في GitHub Actions Secrets. معيار القبول: دخول فعلي، إنشاء QA client/task/team، إسناد، دورة الحالة، اختبار Supervisor/Counter، ثم cleanup والتحقق.
2. **P1 — Client Balance XLSX:** يلزم task مكتمل وآخر reconciliation معتمد ونتائج معدودة وOwner JWT. معيار القبول: Edge 200، ملف XLSX قابل للفتح، الأوراق الثلاث، مطابقة barcode/UOM/quantity/images، اختبار zero مقابل null، عدم تسرب بيانات مهام أخرى، ثم حذف export object/row عبر Storage API وإعادة الاستعلام.
3. **P1 — Storage orphan:** احذف object ID `f8ef7b0c-fc0f-4fad-a849-880b1e9dab41` عبر Storage API/Dashboard بعد فحص المراجع؛ تحقق من اختفاء key. ممنوع حذف metadata عبر SQL.
4. **P1 — partial assignment:** اختبر فشل `count_assign_member_to_session` بعد نجاح `counting-provision-member`؛ الحل المقبول مسار ذري أو retry/compensation idempotent يمنع عضوية بلا إسناد أو حسابات مكررة.
5. **P2 — Five-domain navigation:** نفذ الخريطة في القسم 9.5 كـChange Set مستقل؛ خمسة data-tab، subviews، اختبارات الأدوار وRTL/mobile/keyboard، دون حذف وظائف أو تغيير DB/ACL/RLS.
6. **P3 — زر الفلاتر المخفي:** أزل `applyOperationFilters` أو اجعله مرئياً ومقصوداً؛ الفلاتر تلقائية حالياً.
7. **ابدأ من هنا:** اقرأ هذا التقرير وCURRENT_STATE، تحقق من HEAD على main، أعد قراءة المصدر الحي وEdge Function وRPC، ثم ابدأ P1 Auth عند توافر الأدوات. لا تكرر HTML fix أو SQL rollback المغلقين.


---

## LVE-799 — تنفيذ المجالات الخمسة وإغلاق فجوة التنقل

**HEAD:** `de3c0c488d89a1a5e1e7b5b4ddcdac11875b41b0` — `main` فقط.  
**Commits:** `2b33a4bd0f268740ac4bf32a4ed26d20f00209f4` و`de3c0c488d89a1a5e1e7b5b4ddcdac11875b41b0`.  
**CI:** [run 46714174613 — SUCCESS](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/46714174613).

### 10.1 التنفيذ — P2 CLOSED
أصبحت أزرار `data-tab` خمسة بالضبط:
| المجال | data-tab |
|---|---|
| نظرة عامة | overview |
| العملاء | clients |
| إدارة العمليات | operations |
| الأصناف | products |
| المستخدمون والصلاحيات | members |

الوجهات المساندة روابط `data-subtab`: audit وlicense ضمن Overview (Owner-only)، locations ضمن Clients، وteams وroles ضمن Users & Permissions. لم تتغير معرفات الأقسام أو النماذج أو RPC والجداول. بقي tab-projects وtab-sessions مخفيين للتوافق. حُذف زر applyOperationFilters المخفي فقط؛ الفلاتر ما زالت تعمل تلقائياً.

**إصلاح UX أثناء التنفيذ:** الروابط الفرعية ظلت قابلة للوصول عند طي القائمة باختصارات مرئية وعناوين/أسماء وصول، وتم اختبارها في وضعي الطي والتوسيع.

### 10.2 مرجعية الأنظمة العالمية
- **SAP Fiori:** Spaces مرتبطة بأدوار الأعمال، وتحتوي صفحات، والصفحات تجمع التطبيقات/الروابط في أقسام. [SAP Help — Spaces and Pages](https://help.sap.com/docs/SAP_S4HANA_CLOUD/4fc8d03390c342da8a60f8ee387bca1a/f78a65b96121447e8b276c6dec94d637.html)؛ [SAP Fiori Design — Spaces](https://www.sap.com/design-system/fiori-design-web/v1-148/foundations/integration-and-services/sap-fiori-launchpad/sap-fiori-launchpad-spaces).
- **Microsoft Dynamics 365 / Power Apps:** التنقل يستخدم Areas ثم Groups ثم Pages؛ الصفحات تظهر داخل المجموعات. [Microsoft Learn — App navigation](https://learn.microsoft.com/en-us/power-apps/maker/model-driven-apps/app-navigation).
- **Odoo:** حقوق الوصول ترتبط بالمستخدمين والمجموعات، والمجموعات تحدد قوائم/تطبيقات الوصول؛ إخفاء الرابط لا يعادل تفويض البيانات. [Odoo — Access rights](https://www.odoo.com/documentation/master/applications/general/users/access_rights.html).

**قرار CountFlow:** خمسة مجالات رئيسية مبنية على عمل المستخدم، وروابط فرعية سياقية، مع إبقاء التفويض الحقيقي في RLS/RPC/Edge authorization. لم يُنقل أو يُوسّع أي صلاحية نتيجة إعادة الترتيب.

### 10.3 الاختبارات
- Node: 147/147 PASS؛ Deno PASS؛ Pages build PASS.
- Playwright: 4 PASS / 4 SKIPPED من 8.
- PASS: Admin navigation E2E بجلسة Owner محاكية، المجالات والوجهات الفرعية، sidebar collapsed/expanded؛ Production build-info parity؛ RTL/mobile login shells؛ unauthenticated Admin shell.
- SKIPPED: Owner login الحقيقي، Supervisor login، Counter login، barcode scan؛ أسرار الحسابات وبيانات الموقع/الباركود غير مهيأة. لا يُسجل هذا كنجاح صلاحيات فعلية.

### 10.4 قاعدة البيانات والمخلفات
إعادة الاستعلام أكدت صفر بيانات أعمال في الجداول المقاسة؛ Auth users=1,872 والمالك المؤكد=1. لم تُنشأ QA data ولم يحدث DML/DDL أو تغيير صلاحيات.
كائن Storage اليتيم السابق ما زال موجوداً رغم صفر مراجع حالية؛ لا توجد أداة حذف Storage، وممنوع حذف metadata عبر SQL.

### 10.5 ما بقي OPEN
- P1: Owner/Supervisor/Counter authenticated UI E2E (حالات CI الأربع المتخطاة).
- P1: Client Balance XLSX حقيقي (قاعدة فارغة ولا جلسة JWT أو أداة invoke/download).
- P1: حذف Storage orphan عبر Storage API.
- P1: اختبار تعطل assignment RPC بعد provisioning وإثبات recovery/idempotency من واجهة مصادقة.

**الحكم:** Navigation P2 CLOSED؛ navigation E2E/CI PASS؛ المصادقة الحقيقية وXLSX وStorage cleanup ما زالت OPEN.


### توصيات المرحلة التالية وتسليم الاستمرارية

1. **P1 — إعداد أسرار الاختبار:** COUNTFLOW_OWNER_*, COUNTFLOW_SUPERVISOR_*, COUNTFLOW_COUNTER_* وبيانات fixture كـGitHub Actions Secrets، ثم تحويل الحالات المتخطاة إلى PASS.
2. **P1 — XLSX:** إنشاء سيناريو QA لمهمة completed وآخر reconciliation approved، استدعاء counting-export-session بمالك مصادق، تنزيل XLSX وفحص ZIP والأوراق والباركود والوحدات والكميات والصور وصفر مقابل null، ثم تنظيفه عبر Storage API.
3. **P1 — Storage orphan:** حذف object ID `f8ef7b0c-fc0f-4fad-a849-880b1e9dab41` عبر Storage API فقط وإعادة التحقق من اختفاء key.
4. **P1 — Provisioning/assignment:** حقن فشل RPC الثاني بعد provisioning والتحقق من retry idempotent دون حسابات/عضويات مكررة.
5. **P2 — Navigation:** CLOSED في LVE-799؛ لا تعِد فتحه دون regression جديد.
6. **ابدأ من هنا:** تحقق من HEAD `de3c0c488d89a1a5e1e7b5b4ddcdac11875b41b0` على main؛ استكمل فقط فجوات المصادقة والتصدير والتخزين.


---

## LVE-800 — تحديث سجل التدقيق
**CLOSED — CODE VERIFIED / NODE VERIFIED.**  
فتح الرابط الفرعي `audit` يستدعي الآن `loadAudit()` للـproject الحالي، مع رسالة خطأ صريحة عند الفشل. أصلح ذلك stale-view UX حيث كان السجل يُحمّل عند اختيار مساحة العميل فقط. لم يتغير نطاق الاستعلام أو صلاحياته.

**الاختبارات:** GitHub Actions run 46716616407 SUCCESS؛ Node 148/148، Deno PASS، Pages PASS، Playwright 4 PASS / 4 SKIPPED. الحالات المتخطاة تتطلب أسرار Owner/Supervisor/Counter وبيانات barcode/location.  
**HEAD:** `b2df33d2f5a1243b11c99ed28a0abb971af79b81`.  
**قاعدة البيانات:** لا تغييرات؛ جداول الأعمال ما زالت صفراً؛ Storage orphan القديم باقٍ.



### توصيات المرحلة التالية وتسليم الاستمرارية

1. **P1 — Auth E2E:** إعداد أسرار Owner/Supervisor/Counter وبيانات الموقع/الباركود في Actions Secrets؛ تشغيل الحالات المتخطاة حتى PASS بحسابات اختبار معتمدة.
2. **P1 — XLSX:** توفير سيناريو QA لمهمة completed وآخر reconciliation approved مع نتائج معدودة، ثم استدعاء counting-export-session بجلسة Owner JWT وتنزيل وفحص XLSX، ثم cleanup كامل.
3. **P1 — Storage:** حذف object ID `f8ef7b0c-fc0f-4fad-a849-880b1e9dab41` عبر Storage API/Dashboard فقط بعد فحص المراجع.
4. **P1 — Provisioning/assignment:** اختبار فشل RPC الإسناد بعد provisioning وتأكيد recovery/idempotency من واجهة مصادقة.
5. **ابدأ من HEAD `b2df33d2f5a1243b11c99ed28a0abb971af79b81`؛ P2 navigation وعمليات refresh لسجل التدقيق مغلقة. لا تكرر إصلاحها دون regression جديد.**


---

## LVE-801 — إغلاق فجوات إدارة العمليات والفروع/المواقع واستيراد 50K

**التاريخ:** 2 ديسمبر 2026.  
**Code HEAD:** 345237c634bb3671960fa2bbd23cbc4519307738.  
**CI:** [46793920266 — SUCCESS](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/46793920266).

### قرارات UX المستخلصة عكسياً من رحلة العميل إلى التسليم

1. **الفروع والمواقع ليست مجالاً رئيسياً:** تُدار من تفاصيل العميل، ويختار المستخدم العميل ثم الفرع ثم الموقع الاختياري عند إنشاء المهمة. أُخفيت وجهة locations الجانبية مع الحفاظ على section القديم للتوافق.
2. **الفرع هو هوية مرجعية لا نص حر:** المهمة تحمل branch_location_id، وليس مجرد اسم الفرع. الموقع site_location_id اختياري ومقيد بالمشروع والفرع معاً.
3. **تفاصيل العملية هي مساحة تشغيل ومراقبة:** التقدم، آخر 10 مسحات، دفتر كامل بصفحات، وفريق/KPI لكل عضو.
4. **الكتالوج مشترك، والربط بالعميل منفصل:** نفس الباركود/SKU يعيد استخدام Master item عبر عملاء مختلفين؛ بيانات مواءمة العميل تبقى منفصلة. لا حاجة إلى مسار «كتالوج عالمي» مستقل للمستخدم.

### حالات الفجوات

| الفجوة | الحالة | الدليل |
|---|---|---|
| إدارة الفروع/المواقع داخل العميل | CLOSED | Client modal + SQL rollback E2E |
| اختيار فرع وموقع في المهمة | CLOSED | UUID branch RPC + FK/project + تحقق direct-child |
| منع اختيار موقع من فرع/عميل آخر | CLOSED | SQL rollback PASS |
| تقدم المهمة وآخر 10 مسحات ودفتر العد | CODE + UI E2E PASS | Playwright operation workspace + query scope session_id |
| KPI الفريق لكل عضو | CODE + SQL E2E PASS | count_operation_member_kpis + صلاحية supervisor |
| عدم ظهور إرشادات المطور في UI | CLOSED | static regression test |
| Import 50K عبر زر الواجهة | UI E2E PASS (RPC mock) | 50,000 CSV rows / 100 × 500 / replay |
| Import 50K إلى قاعدة البيانات الفعلية | DATABASE VERIFIED | 100 RPC transactions لكل سيناريو، عميلان وإعادة تشغيل |
| Live browser JWT → Supabase E2E | OPEN P1 | لا أسرار/fixtures Owner حقيقية |
| XLSX فعلي | OPEN P1 | لا مهمة مكتملة/تسوية معتمدة ونتائج عد |
| Storage orphan | OPEN P1 | يتطلب Storage API |
| Provisioning ثم assignment failure injection | OPEN P1 | يحتاج جلسة مصادقة وحقن فشل |

### اختبار استيراد قاعدة البيانات الحقيقي

- Client A: 50,000 صف؛ 49,999 Master جديد و1 مطابق؛ 50,000 client mapping.
- Client B: نفس 50,000 SKU/Barcode؛ 50,000 Master match، 50,000 mapping جديد، ولا Master duplicates.
- Replay Client B: 50,000 Master match و50,000 mapping update؛ لا إنشاء أو تكرار.
- جميع الاستدعاءات 500 صف/دفعة، كل RPC في معاملة مستقلة.
- اختبارات rollback الإضافية: 1,000 صف + مهمتان؛ الفروع والمواقع؛ دورة lifecycle؛ صلاحيات KPI؛ حذف workspace/audit.

**ملاحظة هندسية:** تشغيل 50K/10K RPC calls داخل كتلة DO ومعاملة SQL واحدة استنفد shared lock memory في بيئة الاختبار. هذا لا يمثل مسار المتصفح الذي ينفذ كل RPC في معاملة مستقلة. لذلك تم إثبات السلوك الفعلي عبر 100 استدعاء مستقل لكل عملية، ولم أعتبر فشل harness أحادي المعاملة فشلاً في تدفق المتصفح. اختبار النقر المتصل بجلسة Owner حقيقية ما زال OPEN.

### QA cleanup

تم حذف العميلين والروابط الـ100,000 وMaster rows الـ50,000 ومساحة العمل/عضويتها وسجلات التدقيق التابعة. آخر استعلام أكد صفراً في clients/projects/locations/sessions/catalog_products/client_products/import_batches/import_rows/project_products. لا QA data متبقية.

### Fix إضافي

أضيف migration countflow_project_delete_audit_fk_guard_v1 بعد اكتشاف أن AFTER DELETE trigger يحاول كتابة سجل audit يشير إلى مشروع تم حذفه بالفعل، مع أن FK يتطلب مشروعاً موجوداً. تم تجاوز حدث حذف المشروع وحده لأن سجل التدقيق project-scoped يتبع cascade ولا يمكن الاحتفاظ به بعد حذف الأب. اختباره transaction rollback PASS.

### Quality Gate

- Node 163/163 PASS.
- Deno type-check PASS.
- Pages build PASS.
- Playwright 7 PASS / 4 SKIPPED من 11؛ الحالات الأربع skipped هي Owner/Supervisor/Counter الحقيقية وbarcode/location scan.
- main فقط.

**النتيجة:** P2 الفروع والمواقع مغلق؛ Import 50K/replay/shared identity على قاعدة البيانات مثبت. لا تُغلق P1 live authenticated browser E2E أو XLSX أو Storage أو assignment recovery حتى اختبارها فعلياً.

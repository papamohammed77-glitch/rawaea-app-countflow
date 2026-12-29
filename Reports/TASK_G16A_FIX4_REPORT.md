# تقرير إغلاق G16-A-FIX-4 — E2E + D3 Server + D-WAIVER + Golden QA + CI

**التاريخ:** 29 ديسمبر 2026  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow`  
**الفرع:** `main` فقط  
**بيئة قاعدة البيانات:** `rawaea-staging` — `hfzznsiprnwkpayskzhu`  
**الحالة:** **IMPLEMENTED — GOLDEN QA PASS — CI PASS**  
**رأس التطبيق والاختبارات الذي اجتاز CI:** `fb09fbf583b25960218bd667fa0d39e88c17b09d`

## 1. النتيجة التنفيذية

أُغلقت فجوات G16-A-FIX-4 المحددة: اختباري E2E #1747 و#1827، حظر رفع صور الأرفف الجديدة على الخادم، قصر Waiver على مالك المنصة/إدارة Admin، وتشغيل Golden QA بمعاملة تنتهي بـROLLBACK. اكتمل مسارا CI بنجاح. لا يتضمن هذا الإغلاق قبولًا ميدانيًا فعليًا على هاتف أو اعتماد Owner CLICK_OK.

لم تُنشأ جداول أو أعمدة جديدة، ولم تُحذف بيانات صور تاريخية، ولم يُنفّذ أي عمل من G16-B أو G17. حُفظت قرارات D1–D5 وD-RLS وD-EmptyState وLaw 6 وPrinciple 11.

## 2. Baseline وسلطة الحالة

- Baseline G16-A-FIX-3: `96904ecbeaee8c4fe6a9fc2d47b3312ce4dc0e9a`.
- استرداد التشخيص السابق: `d0632f0062a33730d9ef6038b99edd0f1a397c52`؛ أوصى FIX_PARTIAL، ولم يُجرِ تعديلات تطبيق أو قاعدة بيانات.
- رأس التطبيق/الاختبارات النهائي: `fb09fbf583b25960218bd667fa0d39e88c17b09d`.
- الملفات المرجعية الحالية: `CURRENT_STATE.md`، و`Reports/00_TAKEOVER_CARD.md` §0، و`Reports/DEFERRED_ITEMS.md`.
- الملف المطلوب `tests/g16a-fix4-supervisor-qa-rollback.sql` غير موجود بالاسم المذكور؛ الملف الفعلي والمعتمد هو `tests/QA_G16A4_device_removal_rollback.sql`.

## 3. PHASE 0 — التشخيص والأدلة

**#1747 — CONFIRMED:** في Supervisor كان `runRotation()` يعيد تحميل الإسنادات قبل roster الأعضاء. وبما أن عرض الصفوف يعتمد على roster، كانت القائمة تُرسم ببيانات أعضاء قديمة بعد استبدال العداد. كما أن Mock الإزالة لم ينشئ Snapshot عند غيابه، ولم يكن يطابق helper الإنتاج.

**#1827 — CONFIRMED:** الاختبار القديم كان يطلب أزرار اعتماد الجهاز وWaiver من Supervisor ويستدعي RPCs أُزيلت من عقد الواجهة. هذا تعارض اختبار مع قرار D1، وليس مبررًا لإعادة الأزرار.

**D3 — CONFIRMED:** كانت سياستا INSERT موجودتين في `public.count_shelf_images` و`storage.objects` للـBucket `shelf-images`.

**D-WAIVER — CONFIRMED:** Admin يستدعي `count_waive_device_queue` في `countflow-admin.html`؛ لذلك لم يُحذف RPC. كان فحص الصلاحية يسمح بمسار Supervisor ذي `device.manage`، وكان RPC نفسه يتضمن تجاوزًا مباشرًا لهذا الفحص.

**Golden QA — CONFIRMED:** ملف Rollback موجود؛ لم يكن هناك إثبات تشغيل سابق قبل هذه المهمة. نُفّذ في هذه المهمة فعلًا.

## 4. PHASE 1 — إصلاح E2E #1747 / Symptom A

- تغيّر ترتيب إعادة التحميل بعد التبديل: تحميل roster المعتمد أولًا، ثم تحميل الإسنادات التي تعتمد عليه.
- عُدّل Mock إزالة/استبدال العداد ليحاكي عقد الإنتاج: الإسناد التاريخي يصبح `paused`، وسجل العلاقة يصبح `removed` مع `removed_at` وفق وجود Snapshot سابق أو غيابه.
- تم التحقق من مساري الإنتاج `count_rotate_session_member` و`count_release_member_from_project_operations` من تعريفاتهما الحية في Staging؛ ثم عُدّلت Mocks لكل مسار وفق شروطه الفعلية، لا بإنشاء Snapshots أرشيفية زائدة.
- النتيجة في التشغيلين النهائيين: **E2E #1747 PASS**.

## 5. PHASE 2 — إعادة كتابة E2E #1827 وفق D1

أُزيلت توقعات `data-device-approve` وأزرار Waiver واستدعاءات Supervisor القديمة. أصبح الاختبار يثبت أن:
- Presence/telemetry وطابور المزامنة يظلان ظاهرين.
- لا توجد أزرار اعتماد أو Waiver داخل Supervisor.
- لا يستدعي Supervisor `count_supervisor_set_device_status` أو `count_waive_device_queue`.
- حالة الجهاز لا تعيد بوابة اعتماد تمنع العد.

النتيجة في التشغيلين النهائيين: **E2E #1827 PASS**.

## 6. PHASE 3 — إغلاق D3 على الخادم

المهاجرة: `20261229033408_countflow_g16a_fix4_d3_shelf_upload_policy_close_v1`.

حُذفت السياستان:
- `public.count_shelf_images_insert`
- `storage.shelf_images_counter_upload`

وتم الحفاظ على:
- `public.count_shelf_images_read` — SELECT.
- `storage.shelf_images_counter_read` — SELECT.
- `storage.shelf_images_counter_delete_unregistered_own` — DELETE محدود قائم.
- جدول `count_shelf_images`، والـBucket الخاص `shelf-images`، وأي صفوف/كائنات تاريخية.

**التحقق الحي:** RLS مفعّل على الجدول؛ سياسة metadata الوحيدة المتبقية هي SELECT. وسياسات Bucket الخاصة بالأرفف هي SELECT وDELETE المحدود فقط. الـBucket ما زال `public=false`. عدد صفوف الجدول = 0، وعدد كائنات Bucket = 0.

**التحقق الأمني:** Golden QA حاول INSERT لبيانات الصورة وINSERT لكائن Storage بدور `authenticated`، ورُفضت المحاولتان عبر RLS/صلاحيات PostgreSQL. لم يُرسل طلب HTTP خارجي مباشر إلى REST Storage endpoint؛ لذلك نتيجة الاختبار المثبتة هي رفض الإدراج على مستوى قاعدة البيانات/RLS، لا اختبار HTTP منفصل.

لا توجد بيانات تاريخية فعلية في Staging لاختبار قراءة سجل قديم إيجابيًا؛ وجود سياسات SELECT وبقاء Bucket موثّقان. لم تُحذف بيانات.

## 7. PHASE 4 — إغلاق D-WAIVER

المهاجرة: `20261229033453_countflow_g16a_fix4_device_waiver_owner_admin_only_v1`.

أصبح `counting_private.can_manage_session_device(p_session_id)` يسمح فقط بـ:
- مالك المنصة؛ أو
- حساب يملك معًا `app.admin.access` و`device.manage` للعملية.

وأُزيل التجاوز المباشر لصلاحية `device.manage` من جسم `count_waive_device_queue`؛ أصبح RPC يعتمد على helper نفسه. لا توجد دالة `count_supervisor_set_device_status` في قاعدة البيانات.

**سبب الإبقاء على Waiver RPC:** واجهة Admin ما زالت تستدعي `count_waive_device_queue`؛ لذا أُبقي المسار لـOwner/Admin فقط ولم يُحذف كليًا.

**Golden QA:** بدور `authenticated` اختُبر مشرف معيّن يحمل grant `device.manage`، فرفضه helper وRPC. كما تحقق الاختبار من سماح helper لمالك المنصة. لم يُنفّذ نقر فعلي من جلسة Admin مسجلة في المتصفح.

## 8. PHASE 5 — Golden QA وCI PASS

**Golden QA الفعلي:** `tests/QA_G16A4_device_removal_rollback.sql`
- يبدأ بـ`BEGIN` وينتهي بـ`ROLLBACK`.
- يغطي Snapshots الإزالة، بقاء العد والتاريخ، صلاحيات Waiver، حظر INSERT للأرفف، وسياسات الاحتفاظ والقراءة.
- أُرسل كامل الملف للتنفيذ على Staging؛ اكتملت assertions بنجاح ثم نفّذ ROLLBACK.
- فحص ما بعد التراجع: 13 فئة QA = 0: الحسابات، العضويات، العمليات، الإسنادات، Snapshots، روابط الفرق، فرق الأرشفة الاصطناعية، الأجهزة، Presence، المنتجات، المواقع، قيود العد، وسجلات التدقيق.

**نتائج CI النهائية على رأس التطبيق/الاختبارات أعلاه:**

| Workflow | Run | Unit/Source | Browser E2E | النتيجة |
|---|---:|---:|---:|---|
| CountFlow quality gate | 52444395259 | 387 PASS / 0 FAIL | 77 PASS / 0 FAIL / 5 SKIP | **SUCCESS** |
| CountFlow Counter Quality | 52444395251 | 387 PASS / 0 FAIL | 76 PASS / 0 FAIL / 6 SKIP | **SUCCESS** |

في كلا التشغيلين اجتاز #1747 و#1827، كما اجتاز QA_F2 واختبار Owner Users Manage release. اكتشاف Playwright أظهر 82 اختبارًا في ملف E2E؛ الفروق المتبقية SKIP كما في الجدول.

## 9. PHASE 6 — تقارير الحالة وسجل التأجيل

تمت مزامنة هذا التقرير مع:
- `CURRENT_STATE.md` — أعلى الملف هو حالة G16-A-FIX-4-CLOSE.
- `Reports/00_TAKEOVER_CARD.md` — §0 يطابق حالة الإغلاق والـCI.
- `Reports/DEFERRED_ITEMS.md` — D3 وDEVICE-RPC-CLEANUP مغلقان ضمن حدود القرار؛ التنظيف التاريخي مؤجل لـG17؛ القبول الميداني لا يزال مفتوحًا.

تظل العناصر التالية مسجلة كمفتوحة: PHYSICAL-DEVICE وG16A-CLICKOK، وأي حالات Legacy E2E غير داخلة في الاختبارين المستهدفين.

## 10. PHASE 7 — سجل المهاجرات ونطاق التغيير

المهاجرات السبع المسجلة/المطبقة ذات الصلة:
1. `20261229011403_countflow_g16a_fix4_supervisor_active_roster_and_removal_snapshots_v1`
2. `20261229011807_countflow_g16a_fix4_remove_device_approval_gate_v1`
3. `20261229014043_countflow_g16a_fix4_replace_counter_removal_snapshot_v1`
4. `20261229014810_countflow_g16a_fix4_reuse_archived_history_team_v1`
5. `20261229015740_countflow_g16a_fix4_device_status_not_authorization_v1`
6. `20261229033408_countflow_g16a_fix4_d3_shelf_upload_policy_close_v1`
7. `20261229033453_countflow_g16a_fix4_device_waiver_owner_admin_only_v1`

لم تُضف جداول أو أعمدة. التعديلات الخادمية اقتصرت على السياسات والدوال المسموح بها. لم يتضمن التنفيذ حذف بيانات تاريخية أو تنفيذ G16-B/G17.

## 11. PHASE 8 — Owner CLICK_OK checklist

**الحالة: PENDING — هذه قائمة قبول مرئي يدوية وليست نتيجة أتمتة.**
1. تسجيل دخول Owner فعلي إلى Staging وفتح العملية النشطة الصحيحة.
2. فتح Supervisor بحساب المشرف المعيّن والتحقق من ظهور العملية ومؤشرات KPI.
3. إزالة عداد والتأكد من ظهور «مزال من العملية»، وبقاء سجل الإسناد `paused` وSnapshot `removed` مع `removed_at`، وعدم فقد سجلات العد.
4. تبديل عداد والتأكد من ظهور البديل في roster فورًا، وبقاء سجل السابق في التاريخ.
5. التأكد من قصر المواقع القابلة للإسناد على الموقع التشغيلي المحدد وعدم ظهور الفرع كرف/موقع إسناد نهائي.
6. التأكد من ظهور Presence/Queue للمشرف دون أزرار اعتماد أو Waiver؛ والتحقق من أن حالة الجهاز لا تمنع تسجيل العد.
7. من Admin، التحقق من بقاء مسار Waiver ضمن صلاحيات Owner/Admin فقط، وأن حساب Supervisor لا يستطيع تنفيذه.
8. على هاتف فعلي مدعوم: التحقق من نتيجة `navigator.storage.persist()`، واكتساب Wake Lock عند العمل وإطلاقه عند الإيقاف/إخفاء الصفحة؛ عدم التقاط أو رفع صور أرفف جديدة.

لا يُغلق Owner CLICK_OK ولا قبول الجهاز الفعلي قبل إجراء هذه الخطوات بصريًا على Staging وجهاز حقيقي.

## 12. القيود والنتيجة النهائية

- **CONFIRMED:** E2E #1747/#1827 PASS؛ D3 server policy close PASS؛ D-WAIVER Supervisor deny PASS؛ Golden QA ROLLBACK PASS؛ CI workflowين SUCCESS.
- **UNKNOWN / PENDING:** قبول الهاتف الفعلي، إثبات Device ID على أجهزة فعلية مختلفة، منح Storage Persist فعليًا، Wake Lock فعليًا، Owner CLICK_OK.
- **UNVERIFIED خارجيًا:** طلب REST HTTP مباشر لرفع ملف؛ اختبار SELECT فعلي لسجل تاريخي (لا توجد سجلات/كائنات حاليًا في Staging)؛ نقر Admin فعلي على Waiver.
- **لم يحدث:** حذف صور تاريخية، إزالة Bucket، إنشاء جدول/عمود، أو عمل G16-B/G17.

### سجل الالتزامات الرئيسية

| Commit | الغرض |
|---|---|
| `8f30dc8be2c14a7760fcb0a19e17a32b4196019e` | أول إصلاح Mock لـ#1747؛ توسع لاحقًا لمطابقة دورة الإنتاج |
| `a5ca8fb69470ab2378d6f5f4878836ad11e7ef48` | إعادة كتابة #1827 لعقد D1 |
| `8411b2786c9b65bb0dca167f2cd4393c3b1503f8` | مهاجرة إغلاق D3 |
| `a541951d8ae0aad34a861f811173e278f51f0c81` | تقييد Waiver Owner/Admin |
| `2b51de0b4235bd7110e286772f3841b0488116b9` | Golden QA evidence وتوسعة Rollback tests |
| `c216b0ad9d0d35f09d0ad20fe7b0c68e1eca7a2b` | تحديث roster قبل عرض الإسنادات بعد التبديل |
| `f03d3aa9b8e20cc62b27af9d3a471909e9efdbb8` | محاذاة Mock التاريخ/QA_F2 |
| `fa95ca31b6264208292e5c4ff9841f9001caa7c0` | محاذاة Mock تحرير العضوية |
| `9dca17f652216c73d2ad6d60181a6b648aa559ac` | إنشاء Snapshots في Mock مسار التحرير |
| `d49df622c991a869e7dc5544369831ce86720cf1` | مطابقة وصف فريق الأرشيف |
| `fb09fbf583b25960218bd667fa0d39e88c17b09d` | المحاذاة النهائية لمعاملات إزالة Snapshots مع SQL الإنتاج |
| `d0632f0062a33730d9ef6038b99edd0f1a397c52` | سجل الاسترداد السابق (docs-only) |

**قرار الإغلاق:** G16-A-FIX-4 مكتمل تقنيًا مع Golden QA وCI PASS. القبول الميداني وOwner CLICK_OK فقط هما المتبقيان، ولا يُعاد فتح نطاق G16-A البرمجي بسببهما.

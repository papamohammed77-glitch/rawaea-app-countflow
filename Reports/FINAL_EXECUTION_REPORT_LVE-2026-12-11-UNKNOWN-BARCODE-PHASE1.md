# LVE-2026-12-11-UNKNOWN-BARCODE-PHASE1 — IN PROGRESS
**الحالة:** Phase 1 التشخيص والتسليم الآمن مكتملة. Phase 2 وما بعدها لم تبدأ بسبب تعارض معماري مثبت يحتاج قرار المالك قبل تغيير عقد البيانات.
**التاريخ:** 11 ديسمبر 2026 — Africa/Cairo
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow`
**الفرع:** `main` فقط — تم التحقق من عدم وجود فروع أخرى.
**قاعدة البيانات:** `rawaea-staging` (`hfzznsiprnwkpayskzhu`) — ACTIVE_HEALTHY.
**آخر HEAD للكود والاختبارات قبل commit التوثيق:** `3298fbc6cf773e66826afcdae97ab96cccda34ac`.
**النطاق:** تشخيص فقط. لا تعديل في `countflow.html` أو تطبيق المشرف أو قاعدة البيانات.

## 1. مصادر الاستلام التي تمت مراجعتها

1. `Reports/CONSTITUTION.md` — تمت قراءة الدستور، بما فيه ملحق الاستمرارية وترتيب أولوية الدستور.
2. `CURRENT_STATE.md` — تمت قراءة الحالة الحالية ومراجعة سجل LVE الحديث، وملخص التنفيذ الأخير، ونقاط التسليم السابقة المتعلقة بالمسح والبحث وسجلات المجهول.
3. آخر ثلاثة تقارير تنفيذ زمنياً في `Reports/`:
   - `FINAL_EXECUTION_REPORT_LVE-2026-12-11-PENDING-INTAKE-VISIBILITY.md`
   - `FINAL_EXECUTION_REPORT_LVE-2026-12-10-PENDING-UNKNOWN-INTAKE.md`
   - `FINAL_EXECUTION_REPORT_LVE-2026-12-10-TASK9.md`
4. تقرير البحث والمسح ذو الصلة: `FINAL_EXECUTION_REPORT_LVE-846-COUNTER-SCAN-SMART-SEARCH.md`.
5. تمت مراجعة المصدر الحي `countflow.html`، وواجهة العرض `Countflow-supervisor.html`، وأعمدة قاعدة البيانات والـtriggers والـfunctions ذات الصلة باستعلامات قراءة فقط.

## 2. ملخص ما يوجد وما ينقص وخطوة Phase 2

- يوجد بالفعل حقل باركود موحد مع إدخال يدوي وكاميرا وبحث ذكي، كما يوجد استقبال للفرع/الرف/الصنف المجهول في دفتر مستقل قابل للمزامنة دون رفض المسح.
- توجد واجهة للمشرف تعرض السجلات الميدانية المجهولة، بينما يحتفظ `count_entries` بعقد القيد النهائي ذي الصنف المعتمد.
- ما لا يطابق نص المهمة هو أعمدة `raw_*` والـtriggers المطلوبة على `count_entries`/المنتجات/المواقع، وكذلك زر تبديل البحث 🔍؛ كما أن البحث الحي يستخدم Full-Text Search لا `ILIKE`.
- قبل Phase 2 يجب حسم ما إذا كان دفتر الاستكمال واعتماد المراجع الحالي هو العقد المعتمد، أم أن المالك يطلب صراحة استبداله بنموذج `count_entries` قابل لصفوف مجهولة وتحديث تلقائي؛ لم يُنفذ أي DDL أثناء هذا التشخيص.

## 3. جدول حالة المراحل الخمس

| المرحلة | الحالة | الدليل الحالي |
|---|---|---|
| Phase 1 — Preparation / Safe Handover | **DONE** | تمت قراءة الدستور والحالة وآخر ثلاثة تقارير، وفحص `countflow.html` وواجهة المشرف، وفحص قاعدة البيانات قراءة فقط، وتسجيل هذا الجدول في `CURRENT_STATE.md`. |
| Phase 2 — Database Migration | **PARTIAL** | السلوك الميداني المكافئ موجود في `count_pending_intakes` و`count_pending_intake_resolutions` مع RPCs وقيود append-only؛ لكن أعمدة `raw_barcode`/`raw_shelf_barcode` والـtriggers المسماة في المهمة غير موجودة، ولم تُطبق الهجرة المطلوبة حرفياً. |
| Phase 3 — Camera + Manual + Smart Search | **PARTIAL** | الكاميرا والإدخال اليدوي والبحث الذكي موجودة. لا يوجد زر تبديل بحث 🔍 داخل الحقل؛ البحث يستخدم `textSearch(search_text)`، واختيار الاقتراح يفعّل الصنف مباشرة بدلاً من تعبئة حقل الباركود برمزه. |
| Phase 4 — Accept Unknown Barcodes | **PARTIAL** | الموقع والرف والصنف المجهول تُحفظ كأحداث pending، ويظهر دفتر المجهول للعداد والمشرف؛ لكن لا تُكتب صفوف مجهولة في `count_entries` ولا يوجد auto-backfill trigger، إذ يتم إنشاء القيد النهائي عند اعتماد المراجع. |
| Phase 5 — Test + Final Report | **PARTIAL** | توجد اختبارات SQL rollback وUnit/Playwright سابقة، وبوابتَا CI ناجحتان على HEAD الحالي؛ لكن اختبارات الأعمدة/الـtriggers المقترحة لا تنطبق لعدم وجودها، وقبول كاميرا على جهاز فعلي ما زال UNVERIFIED. |

## 4. أدلة قاعدة البيانات — DATABASE VERIFIED

قاعدة الفحص الفعلية هي `rawaea-staging` (`hfzznsiprnwkpayskzhu`)، وجميع الاستعلامات المنفذة هنا SELECT/قراءة metadata فقط.

### 4.1 الأعمدة

| الكيان | النتيجة |
|---|---|
| `count_entries.product_id` | UUID، `NOT NULL` |
| `count_entries.location_id` | UUID، قابل لـNULL |
| `count_entries.raw_barcode` | غير موجود |
| `count_entries.raw_shelf_barcode` | غير موجود |
| `count_entries.notes` | غير موجود؛ الموجود `note` |
| `count_products.barcode` | TEXT، قابل لـNULL |
| `count_locations.barcode` | غير موجود؛ رمز الموقع الفعلي `count_locations.code` |
| `count_pending_intakes` | موجود؛ يتضمن `scan_kind`, `scan_code`, `product_id` القابل لـNULL، `quantity`, `unit`, `note` وسياق الموقع/الرف والجلسة والعضو والجهاز |
| `count_pending_intake_resolutions` | موجود؛ يتضمن الكيان المحلول، `count_entry_id`، المعتمد، وحدة الاعتماد وملاحظة/وقت الحل |

### 4.2 Triggers وFunctions

- **NOT FOUND:** `trg_resolve_products` و`trg_resolve_locations` غير موجودين.
- **NOT FOUND:** `resolve_pending_product_entries()` و`resolve_pending_location_entries()` غير موجودتين.
- **DATABASE VERIFIED:** `count_pending_intakes_append_only` و`count_pending_intake_resolutions_append_only` يعملان قبل UPDATE/DELETE ويستدعيان `counting_private.reject_pending_intake_mutation()`، التي ترفض تعديل/حذف دفتر الاستكمال.
- **DATABASE VERIFIED:** توجد `count_submit_pending_intake` لإرسال حدث الاستكمال، و`count_resolve_pending_intake` للاعتماد، وRPCs لحل aliases للباركود ضمن المشروع والجلسة.
- `count_locations` محمي أيضاً بـparent-scope guard، و`count_products` عليه guards للكتالوج والصورة والوحدات؛ لا يجوز تجاهل هذه القيود عند تصميم resolver جديد.
- **DATABASE VERIFIED:** أعداد السجلات وقت الفحص: `count_entries = 0`، و`count_pending_intakes = 0`، و`count_pending_intake_resolutions = 0`.

## 5. أدلة واجهة العداد — CODE VERIFIED

- الحقل الموحد: `#unifiedBarcode`، وزر التأكيد اليدوي: `#findUnifiedBtn`; Enter يستدعي مسار الحل الموحد.
- الكاميرا: `#cameraBtn`؛ `cameraStart()` يستخدم `getUserMedia` و`BarcodeDetector`، مع ZXing fallback، ثم يمرر القراءة إلى `handleUnifiedBarcodeEntry`.
- البحث الذكي: `scheduleCounterSmartSearch()` يؤخر البحث 260ms، ويستخدم `count_products.search_text` مع `textSearch` وconfig `simple`، ويقيّد النتائج بالمشروع والصنف النشط ويعرض حتى 20 نتيجة.
- اختيار الاقتراح يستدعي `activateCounterProduct` مباشرة، ولا يملأ حقل الباركود كما طلب النص حرفياً. لا يوجد زر بحث/تبديل 🔍 في markup الحالي.
- `resolveBarcode` يحاول الموقع/alias، باركود الوحدة البديلة، باركود الصنف، alias الصنف، ثم SKU. لا يرفض السجل المجهول نهائياً: `handleUnifiedBarcodeEntry` يحول الموقع/الرف المجهول إلى pending، والصنف المجهول إلى `beginUnknownProductDraft`.
- `savePendingIntakeDraft` يحفظ الكمية والوحدة والملاحظة والسياق مع الحدث المجهول في queue ثم يزامنه عبر RPC pending؛ لا يرسل الصنف غير المعتمد إلى `count_entries`.

## 6. أدلة واجهة المشرف والتقارير السابقة

- **CODE VERIFIED / DOCUMENTED:** `Countflow-supervisor.html` يحتوي قسم سجلات ميدانية للقراءة فقط حسب الجلسة المحددة، مع خلفية صفراء وحد أحمر وتمييز مستقل للتكرار وحالة الاعتماد.
- تقرير Pending Unknown Intake يثبت أن مسار الاعتماد في `countflow-control.html` يتحقق من نطاق الإسناد، ويُنشئ القيد النهائي عند الاعتماد، ويحفظ alias للمسح اللاحق. لا يصف trigger يحدّث `count_entries`.
- تقرير Pending Intake Visibility كان يذكر CI PENDING عند كتابته؛ تم التحقق الآن من أن البوابتين على HEAD الأحدث `3298fbc6cf773e66826afcdae97ab96cccda34ac` انتهتا بالنجاح.

## 7. نتائج CI الفعلية على HEAD الحالي

| Workflow | Run | SHA | النتيجة |
|---|---:|---|---|
| CountFlow Counter Quality | `48686816219` (#222) | `3298fbc6cf773e66826afcdae97ab96cccda34ac` | **SUCCESS** |
| CountFlow quality gate | `48686816370` (#981) | `3298fbc6cf773e66826afcdae97ab96cccda34ac` | **SUCCESS** |

هذا يثبت اجتياز بوابتي CI على HEAD الحالي، ولا يثبت قبول الكاميرا على جهاز حقيقي أو اختبار أعمدة/Triggers غير موجودة.

## 8. التعارض الذي يمنع تنفيذ Phase 2

المهمة الحالية تطلب تخفيف `count_entries.product_id` إلى NULL ثم تحديث صفوف `count_entries` تلقائياً بواسطة triggers عند إنشاء منتج/موقع. أما العقد القائم فيفصل أحداث الالتقاط المجهولة في دفتر pending append-only، ويجعل إنشاء قيد العد النهائي خطوة اعتماد صريحة عبر المراجع.

تشغيل SQL المقترح الآن ينطوي على المخاطر التالية:
1. تغيير نموذج الاعتماد القائم وتجاوز مسار المراجع الذي يتحقق من المشروع والعضوية والإسناد الهرمي ووحدة الاعتماد.
2. trigger المقترح للموقع يشير إلى `NEW.barcode` رغم أن العمود الفعلي هو `count_locations.code`؛ لذلك سيفشل كما هو مكتوب.
3. trigger المنتج المقترح لا يقيّد المطابقة بـ`project_id`، ما يفتح احتمال ربط بين مشاريع مختلفة إذا تكرر الباركود.
4. تحديث قيد موجود عند إنشاء المنتج يتعارض مع مبدأ سجل العد النهائي append-only وآلية التصحيح القائمة على أحداث جديدة.
5. لا يمكن اعتماد التجميع المقترح بـ`COALESCE` على `count_entries` قبل الاتفاق على مكان تخزين أحداث المجهول ومتى تصبح قيوداً معتمدة.

**قرار السلامة:** لم أنفذ Phase 2 أو Phase 3/4 code changes. لم أطبق DDL أو أغير RPC/RLS أو trigger أو بيانات تشغيل. هذا توقف بسبب CONFLICT معماري حقيقي، وليس بسبب تعذر أداة.

## 9. ما تغير في Phase 1

- سيُحدّث `CURRENT_STATE.md` بجدول المراحل الخمس، ونقطة التوقف، والتقرير المرجعي.
- سيُضاف هذا التقرير.
- لا تغييرات في `countflow.html` أو `Countflow-supervisor.html` أو migrations أو أي تطبيق آخر.
- لا branches جديدة؛ الفرع الوحيد `main`.
- لا QA data أو ملفات مؤقتة أُنشئت.

**Last verified point:** Phase 1 completed; Phase 2 not started pending resolution of the architecture conflict.
**Application/test HEAD reviewed:** `3298fbc6cf773e66826afcdae97ab96cccda34ac` on `main`; both current CI workflows SUCCESS.

## توصيات المرحلة التالية وتسليم الاستمرارية

1. **P0 — قرار عقد البيانات قبل أي SQL:** اعتمد صراحةً أحد المسارين:
   - **الموصى به للحفاظ على النظام الحالي:** إبقاء `count_pending_intakes` ودفتر الاعتماد append-only، ثم تعديل نطاق المهمة ليحقق تجربة قبول الباركود المجهول والبحث والكاميرا على هذا العقد؛ لا تُضف أعمدة raw إلى `count_entries` ولا تحديثاً تلقائياً لسجلات العد.
   - **بديل يتطلب موافقة تغيير معماري صريحة:** إلغاء/استبدال اعتماد المراجع بنموذج unknown rows داخل `count_entries`. قبل تنفيذه يجب تصميم قيد فريد/نطاق مشروع ومطابقة `count_locations.code` وسياسة صلاحيات وترحيل قابل للعكس، وإعادة تقييم كل تقارير نتائج الجرد والتصحيح/التجميع. لا تشغّل SQL الوارد في المهمة كما هو.
   **معيار الإغلاق:** قرار موثق يحدد متى تصبح الكمية مجهولة قيداً نهائياً، ومن يملك اعتماد تحويلها، وهل يلزم بقاء سجل مراجعة.
2. **P1 — استكمال Phase 3 دون تراجع وظيفي:** بعد القرار، راجع `countflow.html` واحتفظ بالكاميرا/الإدخال اليدوي/Full-Text Search الحالية. قرر تحديداً هل يلزم زر 🔍 وهل يجب أن يعبئ اقتراح البحث الحقل أم يفعّل المنتج مباشرة. اختبر Enter/Arrow/Escape، النتائج العربية واللاتينية، العزل بالمشروع، وعدم بدء عد من نتيجة غير معتمدة.
3. **P1 — Phase 4 / المشرف:** لا تغيّر `Countflow-supervisor.html` إلا عند ظهور فجوة مثبتة في العرض الحالي. حافظ على العرض read-only، وعلى أصفر/أحمر وشارة التكرار، وعلى أن حل/اعتماد الكيانات يبقى في تطبيق المراجع ما لم يقر المالك تغيير الأدوار.
4. **P1 — Phase 5:** بعد الاتفاق والتنفيذ، شغّل Unit وPlaywright وSQL rollback tests وبوابتي CI على HEAD النهائي. الاختبار اليدوي للكاميرا يتطلب جهازاً فعلياً وHTTPS وإذن الكاميرا؛ دوّن نتيجته منفصلة عن CI.
5. **ابدأ من هنا:** اقرأ `CURRENT_STATE.md` ثم هذا التقرير، وافحص HEAD الفعلي على `main` (نقطة الكود التي دُققت: `3298fbc6cf773e66826afcdae97ab96cccda34ac`)، ثم أعد قراءة `countflow.html` ومخطط `rawaea-staging` قبل أي كتابة. لا تكرر LVE-846 أو LVE-2026-12-10-PENDING-UNKNOWN-INTAKE أو إضافة عرض المشرف إلا عند دليل regression. تحقق من أن Phase 1 لا تزال موثقة قبل أي خطوة تالية.

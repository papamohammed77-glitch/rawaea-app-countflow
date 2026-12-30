# التقرير النهائي — TASK G18: Internal Locations
**التاريخ:** 2026-12-31  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` · **الفرع:** `main` فقط  
**رأس التطبيق والاختبارات:** `f750d8354f33de4880c2f65d68c04d05a14e410e`  
**الحالة:** **PARTIAL** — مسار الجرد الداخلي الأساسي مكتمل ومختبر؛ الأرشفة الناعمة غير ممكنة دون حقل حالة غير موجود، ولم يُستبدل الحذف الناعم بحذف مادي.

## 1. النتيجة التنفيذية
- **Admin — إنشاء/تعديل شجرة المواقع:** PASS. تم توسيع محرر مواقع العميل الحالي؛ لم تُبنَ شاشة بديلة.
- **CSV/XLSX import:** PASS. معاينة، تحقق، ترتيب أب→ابن، upsert آمن حسب الكود والنوع، ورسائل أخطاء.
- **Counter — Shelf/Rack/Bin:** PASS. اختيار من القائمة أو مسح باركود الموقع قبل الصنف؛ `location_id` يصل إلى مسار حفظ العد، وشجرة المواقع تُخزّن في IndexedDB الحالي.
- **Supervisor:** PASS. M-10 محفوظ؛ موقع Bin داخل نطاق العملية يظهر في الإسناد، وفروق المتوقع/المعدود تُعرض لكل موقع.
- **M-01 → M-18:** PASS في مجموعتي الاختبار الكاملتين.
- **Golden QA:** PASS؛ `QA_G18_` residual rows = **0** بعد `ROLLBACK`.
- **CI النهائي على رأس التطبيق/الاختبارات:** Quality `52858636859` SUCCESS — 396/396 Unit/Source، و84 Browser E2E PASS / 0 FAIL / 5 SKIP. Counter `52858636778` SUCCESS — 396/396 Unit/Source، و83 Browser E2E PASS / 0 FAIL / 6 SKIP.
- **لا توجد** جداول أو أعمدة أو migrations أو RPCs أو تغييرات RLS جديدة.

## 2. PHASE 0 — التشخيص المثبت

### 2.1 `count_locations` — الأعمدة الفعلية
| العمود | النوع | Nullable / Default |
|---|---|---|
| `id` | uuid | NO / `gen_random_uuid()` |
| `project_id` | uuid | NO |
| `parent_id` | uuid | YES |
| `location_type` | text | NO |
| `code` | text | NO |
| `name` | text | NO |
| `sort_order` | integer | NO / 0 |
| `created_at` | timestamptz | NO / `now()` |

**CHECK:** `count_locations_location_type_check` يقبل `site, branch, store, warehouse, floor, department, zone, aisle, rack, shelf, bin, role`.  
**Unique:** `(project_id, location_type, code)` — لا يوجد unique على `(code,parent_id)`.  
**Hierarchy:** FK على `parent_id` مع `ON DELETE RESTRICT`، وtrigger `guard_location_parent_scope` يمنع اختلاف المشروع ودورات الأب/الابن.  
**لا يوجد** `is_active` أو `status` أو `deleted_at` أو `archived_at` في الجدول.

### 2.2 RPCs والعقود القائمة
- لا توجد RPC عامة مستقلة لإنشاء/تحديث/قراءة شجرة المواقع. Admin يستخدم `INSERT/UPDATE` مباشرة على `count_locations` تحت RLS.
- `count_get_assignment_scope(p_session_id)`: نطاق المواقع المصرح للعداد.
- `count_resolve_location_barcode_alias(p_session_id,p_barcode)`: حل باركود موقع ضمن العملية.
- `count_operation_live_variance(...)`: ملخص الفروق، ونتيجته تتضمن `counted_by_location`.
- `count_record_entry(...,p_location_id,...)`: حفظ العد المرتبط بالموقع.

### 2.3 Admin / Counter / Supervisor
- Admin: محرر فروع ومواقع العميل موجود أصلًا في `countflow-admin.html`; `openClientLocations` :6073 و`loadProjectLocations` :1404. وسّع G18 أنواع الآباء والتحقق وشاشة الاستيراد.
- Counter: `renderCounterShelves` :1308، cache/restore :1352–1358، `loadLocations` :1366، اختيار القائمة :2722، `saveCount` :1996.
- Supervisor: `assignableLocationsForSession` :981 يسمح بـ`store/warehouse/shelf/bin/rack` مع بقاء جذر العملية ونطاقها كما هما؛ استدعاء الفروق :926.

### 2.4 RLS والميزان المتوقع
- RLS مفعّل على `count_locations`.
- INSERT/UPDATE: `is_platform_owner()` أو `has_project_permission(project_id,'location.manage')`.
- DELETE policy الحالية **حذف مادي** بنفس شرط Owner/`location.manage`; لم تُضف واجهة تستدعيها.
- القراءة: Owner، وSupervisor حسب العملية/الموقع، وCounter عبر `counter_can_read_location` ضمن الإسناد.
- Admin غير المالك لا يفتح محرر العميل إلا للمشروع الذي يملك فيه `location.manage`; RLS يفرض الشرط نفسه.
- `count_entries.location_id` موجود، وكذلك `count_expected_balances.location_id`.
- `count_operation_live_variance` يجمع المتوقع من `count_expected_balances` والمعدود الفعّال على مستوى `(product_id,location_id)` ويعيد لكل موقع `expected_quantity/count/variance` في `counted_by_location`.

## 3. التنفيذ

### PHASE 1 — Admin tree editor
- استُخدم محرر مواقع العميل القائم تحت Clients، مع توسيع المستويات المدعومة: Branch → Store/Warehouse/Site → Floor/Department/Zone/Aisle/Rack/Shelf → Bin.
- التعديل يحافظ على ID والروابط التاريخية ويغيّر الاسم فقط؛ لا يسمح بنقل الموقع القائم إلى أب آخر.
- Owner أو Admin صاحب `location.manage` فقط يستطيع الإضافة/التعديل.
- **الحذف الناعم غير منفذ** — السبب مثبت في §6 أدناه.

### PHASE 2 — CSV/XLSX import
- الأعمدة: `Code | Name | Type | Parent Code`.
- CSV عبر PapaParse، وXLSX عبر SheetJS؛ المعاينة تسبق الحفظ.
- حد الملف 10MB وحد الدفعة 5000 صف.
- التحقق من الكود/الاسم/النوع، الأكواد المكررة، Parent Code المجهول أو الملتبس، نوع الأب، وحالات نقل سجل قائم.
- الترتيب الداخلي للحفظ يحترم علاقة الأب/الابن حتى لو ظهر الابن قبل الأب في الملف؛ اختبار E2E يضع Bin قبل Shelf عمدًا.
- upsert حسب `location_type + code` داخل المشروع. الموجود تحت الأب نفسه يُحدّث اسمه فقط؛ لا ينقل سجلًا قائمًا بين الآباء ولا يكرر ID.
- يُعرض نجاح أو فشل كل دفعة؛ الأخطاء الجزئية لا تُخفى.

### PHASE 3 — Counter shelf/rack/bin
- أضيف اختيار موقع العد من القائمة إلى جانب حقل المسح القائم.
- القائمة لا تعرض إلا المواقع ضمن نطاق الإسناد؛ تعرض المسار الهرمي والكود والنوع.
- مسار مسح الرف يستخدم resolver والنطاق الحاليين، ويمكنه اختيار Bin/Rack/Shelf قبل إدخال الصنف.
- حفظ العد يستمر باستخدام `location_id` في `count_entries`.
- تخزين الشجرة المعتمدة داخل سجل `counter_state` الحالي في IndexedDB، بمفتاح المشروع/العملية/العضو/الجهاز؛ لم يتغير إصدار قاعدة IndexedDB ولم يُمسح طابور العد. الاستعادة المحلية لا تلغي تحقق الخادم عند عودة الاتصال.

### PHASE 4 — Supervisor
- M-10 لم يُعد بناؤه ولم تتغير صلاحياته.
- E2E يثبت ظهور Bin جديد تابع للعملية، ويثبت عدم تسريب رف من فرع آخر.
- مسار الفروق الحالي يطابق المتوقع والمعدود حسب location_id؛ لا حاجة إلى schema/RPC إضافي.

## 4. الاختبارات وGolden QA
- `tests/e2e/smoke.spec.ts:6997`: محرر الفروع/المواقع، إنشاء المستويات الداخلية، CSV import، XLSX update، وتحقق upsert دون مضاعفة الصفوف.
- `tests/e2e/smoke.spec.ts:1494`: Supervisor sees assigned Bin and excludes out-of-scope location.
- `tests/e2e/smoke.spec.ts:4298`: Counter selects Bin, verifies IndexedDB cache, and saves entry with `location_id`.
- `tests/unit/countflow-quality.test.mjs:7043,7060`: source contracts للمحرر والاستيراد وCounter cache/location_id؛ اختبار إضافي لعقد Supervisor location ledger.
- Golden QA: `tests/QA_G18_internal_locations_rollback.sql`، 90 سطرًا؛ يختبر store→rack→shelf→bin، رفض تكرار الكود، وجود location_id، سياسات RLS، ثم ROLLBACK.
- SQL النتيجة: `qa_status=PASS`, `qa_g18_residual_rows=0`, `rls_enabled=true`, `count_entries_location_id=true`, `expected_balances_location_id=true`.
- Regression: M-01 → M-18 بقيت PASS؛ أضيف M-19 لسلوك المواقع الداخلية.
- Quality run `52858636859`: SUCCESS — 396 Unit/Source PASS؛ 84 Browser PASS / 0 FAIL / 5 SKIP.
- Counter run `52858636778`: SUCCESS — 396 Unit/Source PASS؛ 83 Browser PASS / 0 FAIL / 6 SKIP.

## 5. Owner CLICK_OK — قائمة تحقق سريعة
1. الدخول بحساب Owner أو Admin مخوّل بـ`location.manage`، ثم Clients → العميل → «فروع ومواقع».
2. اختيار فرع حقيقي، وإنشاء Store أو Warehouse ثم Rack/Shelf/Bin؛ تأكيد ظهور الكود والمسار الأبوي.
3. استيراد XLSX بالأعمدة الأربعة أعلاه. ضع Bin قبل Shelf في نسخة اختبار للتأكد من أن الاستيراد يرتب العلاقة تلقائيًا؛ راجع المعاينة حتى تصبح الأخطاء صفرًا ثم Commit.
4. افتح عملية Counter مسندة، اختر/امسح Branch ثم Shelf أو Bin ثم Item. تحقق من الموقع في سجل العد ومن بقاء شجرة المواقع محليًا.
5. افتح Supervisor لنفس العملية؛ تحقق من ظهور الموقع ضمن الإسناد ومن قيم Expected / Counted / Variance الخاصة به.
6. سجّل Owner CLICK_OK بعد نجاح الاختبار على فرع حقيقي. لا تعتمد على QA mock وحده لإثبات بيانات عميل حقيقية.

## 6. القيد المتبقي — الحذف الناعم
- الجدول لا يحتوي عمود أرشفة/حالة؛ لا توجد قيمة يمكن تحويلها إلى soft-delete دون تغيير schema أو إنشاء سجل جديد.
- FK يمنع الحذف المادي للعديد من الحالات: `count_expected_balances`, `count_entries`, `count_sessions`, `count_reconciliation_lines`, `count_recount_tasks`, `count_presence`, `count_pending_intakes`, والصُلب الأبوي. بعض المراجع تستخدم RESTRICT.
- لذلك لم أستخدم hard DELETE، ولم أستعمل قيمة `location_type` أو `sort_order` كعلامة حذف مصطنعة.
- **DEFERRED:** إضافة أرشفة ناعمة آمنة تتطلب قرارًا منفصلًا بشأن عمود/آلية أرشفة وربط جميع استعلامات المواقع بها؛ وهذا خارج شرط G18 الحالي «لا schema changes». G18 مسجل PARTIAL وليس CLOSED.

## 7. Rollback / حدود الإثبات
- لا توجد migrations أو تغييرات DB schema أو RLS أو RPC. كود التطبيق قابل للرجوع بـ`git revert` على `main` بترتيب عكسي.
- الرجوع البرمجي لا يحذف مواقع تم استيرادها لاحقًا؛ لا تستخدم حذفًا ماديًا لمعالجة rollback. Golden QA فقط أنشأ صفوفًا مؤقتة داخل transaction وتم التراجع عنها.
- E2E قاعدة بياناته mock للتحقق من الواجهة؛ لم تُضف بيانات دائمة إلى عميل فعلي في Staging. يلزم Owner CLICK_OK باستخدام حساب حقيقي قبل أول جرد عميل.
- **UNKNOWN / MANUAL:** قبول Owner بصريًا على حساب Admin الحقيقي، واختبار جهاز/متصفح ميداني فعلي. سياسات RLS تمت قراءتها والتحقق من وجودها، لكن Golden QA لم ينفذ جلسة JWT فعلية لكل دور.
 
## 8. سجل commits على main
- Admin hierarchy: `26df8d21d9f35ce234e4670de6bb8e92cde55e71`.
- CSV/XLSX import: `50fe8398145149bc3fa8fe965861bd669eb301bf`.
- Counter bin/rack/shelf + cache: `636526ac6623c9234a0d7044ae14f5a3efb1c83d`.
- E2E/Unit tests: `3dddf76a16ae810bd616400a14caa9396e61427e`; test/cache race fix `9b6094ca6bb75b1aeb93460cce08b318fe6c7c5f`.
- Golden QA: `5ec072f5bb5b2e37d13e11a0b64988849d12422f`; XLSX E2E `7f5107cc31201594b8def50b42f6d66e71f781a9`; topological import fix `f750d8354f33de4880c2f65d68c04d05a14e410e`.

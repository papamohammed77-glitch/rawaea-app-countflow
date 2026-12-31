# تقرير G19A — فصل الفروع الجغرافية عن المواقع الداخلية وإتاحة المحرر من العملية

**التاريخ:** 2026-12-31  
**المستودع:** papamohammed77-glitch/rawaea-app-countflow · **الفرع:** main  
**الحالة:** IMPLEMENTED · Golden QA PASS · Owner CLICK_OK PENDING

## 1. خلاصة التنفيذ
- تم فصل المستوى الجغرافي (فرع العميل) عن المواقع التشغيلية الداخلية (متجر/مستودع/دور/منطقة/رف/خانة).
- Clients وOperations Edit يستخدمان محرر G18 نفسه؛ لا توجد نسخة ثانية من منطق الشجرة.
- محرر Operations Edit مقيد بمشروع العملية وفرعها الجغرافي من count_sessions.branch_location_id.
- لم يتغير أي ملف في Supervisor أو Counter.

## 2. Phase 0 — التشخيص بالأدلة

### Clients قبل التعديل
- الدالة القديمة openClientLocations(clientId,options={}) في countflow-admin.html كانت تعرض نموذجًا واحدًا وجدولًا بعنوان «الفروع والمواقع المسجلة».
- القائمة الواحدة كانت تضم branch, site, store, warehouse, floor, department, zone, aisle, rack, shelf, bin, role.
- branchTypes=['site','store','warehouse'] كانت تحدد علاقة بعض المستويات بالفرع، لكن واجهة الإدخال نفسها كانت تقدم «نوع السجل» و«يتبع» في نموذج واحد.
- عرض الجدول كان يسطّح جميع الصفوف في قائمة واحدة مع مسافة حسب العمق؛ لم يكن هناك عنوان/لون/قسم مستقل للفروع الجغرافية مقابل المواقع الداخلية.
- النتيجة: المستخدم يرى «فرع» و«مستودع» و«رف» داخل الشاشة نفسها ولا يعرف أين ينشئ كل مستوى. هذا هو سبب الالتباس المثبت في المصدر.

### مصدر البيانات وRPC
- Staging information_schema: count_locations ما زال 8 أعمدة؛ لا status/is_active/deleted_at/archived_at.
- لم توجد RPC مخصصة لـCreate/Update/Import المواقع؛ G18 كان يستخدم direct INSERT/UPDATE على count_locations تحت RLS. لا CRUD RPC أضيفت في G19A.
- RPCs المرتبطة الموجودة تظل كما هي: count_ensure_client_workspace، count_create_task_for_client_v3، count_update_operation_v1، count_update_operation_settings_v1، count_get_assignment_scope، count_resolve_location_barcode_alias، count_operation_live_variance.
- RLS الحالي لـINSERT/UPDATE يشترط Owner أو location.manage. لم تتغير السياسات.

### Operations Edit قبل التعديل
- tab-operation-edit كان يتضمن بيانات العملية والفرع، فريق التنفيذ، مؤشرات العملية، دورة الجلسة، الاستيراد، التسوية/التصدير، الإعدادات المتقدمة، والإجراء الحساس.
- لم يكن يحتوي قسمًا للمواقع الداخلية.
- مصدر الفرع في العملية هو count_sessions.branch_location_id؛ وsite_location_id اختيار داخلي اختياري. أظهرت قراءة Staging أن الحقلين UUID nullable وproject_id غير nullable.

## 3. بعد التعديل

### Clients
- قسم مستقل: **🌍 الفروع الجغرافية**؛ الفروع المعروضة للقراءة فقط داخل محرر المواقع، بالنص «فروع العميل الجغرافية — لا تُعدّل من هنا».
- إنشاء الفرع الجغرافي له نموذج منفصل وزر «＋ إضافة فرع جغرافي».
- قسم مستقل: **📍 المواقع الداخلية لهذا الفرع**؛ يحدد الفرع أولاً، ثم يعرض شجرة متدرجة قابلة للطي، بأيقونات وألوان مختلفة عن القسم الجغرافي.
- النوع branch غير موجود في قائمة أنواع الموقع الداخلي.
- parent selector لا يعرض إلا الفرع المحدد وأحفاده المسموحين. منع صريح للحفظ إذا كان الأب خارج الفرع.
- CSV/XLSX يبقى داخل قسم المواقع الداخلية؛ المعاينة/upsert تعتمد importScope الخاص بالفرع المحدد فقط.

### Operations Edit
- أضيف قسم «المواقع الداخلية للفرع» تحت بيانات العملية وقبل فريق التنفيذ.
- الدالة المشتركة renderLocationTreeEditor(container,branchId,options) ترسم الشجرة نفسها في Clients وOperations Edit.
- محرر العملية يُفتح عبر openClientLocations(clientId,{forTask:true,projectId,branchId})؛ يتم التحقق من علاقة المشروع بالعميل ومن صلاحية location.manage.
- عند غياب الفرع تظهر «حدد الفرع أولاً» ولا يتم تحميل جميع مواقع المشروع.
- بعد إغلاق المحرر، تُنتظر Promise نافذة SweetAlert ثم يعاد تحميل شجرة العملية؛ لا يسبق التحديث اكتمال الحفظ.

## 4. الملفات والدوال المهمة
- countflow-admin.html:6134 — locationBranchDescendants.
- countflow-admin.html:6141 — renderLocationTreeEditor، renderer مشترك.
- countflow-admin.html:6154 — openClientLocations، يدعم project/branch pinning.
- countflow-admin.html:6192–6204 — فصل القسمين وربط النموذج الجغرافي ومحدد الفرع.
- countflow-admin.html:6303 — استيراد مقيد بأحفاد الفرع.
- countflow-admin.html:977 — Operations Edit panel.
- countflow-admin.html:4730 — operationEditRefreshLocationEditor.
- tests/e2e/smoke.spec.ts:5283 — Clients geographic/internal split.
- tests/e2e/smoke.spec.ts:5133 — Operations Edit shared editor/shelf scenario.
- tests/e2e/smoke.spec.ts:7034 — إنشاء فرع جغرافي ثم G18 internal tree/import.
- tests/e2e/smoke.spec.ts:1494,4298 — Supervisor M-10 + Counter G18 regressions.
- tests/unit/countflow-quality.test.mjs:3478,5939,7039 — source contracts.

## 5. تدفق Supervisor وCounter — ما تم إثباته
- **Supervisor:** assignableLocationsForSession لم يتغير؛ يظل الاختيار من المواقع الداخلية ضمن نطاق العملية، واختبار G18/M-10 الحالي يقيس عدم تسريب مواقع فرع آخر.
- **Counter:** loadLocations وrenderCounterShelves وcacheCounterLocations وsaveCount لم تتغير؛ يظل location_id محفوظًا في العد. اختبار G18 الحالي يثبت اختيار Bin من الشجرة المسندة والحفظ/cache.
- لم تتم كتابة ملفات Supervisor أو Counter في commits G19A. مسار التدفق محفوظ من جهة عقود القراءة والاختبارات؛ إثبات مستخدم حقيقي على جهاز/جلسة ميدانية يدخل ضمن Owner CLICK_OK.

## 6. Golden QA وSchema
- الملف: tests/QA_G19A_internal_locations_branch_scope_rollback.sql.
- Staging: rawaea-staging · project hfzznsiprnwkpayskzhu.
- النتيجة الفعلية: qa_status=PASS، qa_g19a_residual_rows=0، rls_enabled=true، parent_hierarchy_unchanged=true.
- الملف ينشئ Store→Shelf→Bin تحت فرع بلا أبناء سابقين، وفرعًا ثانيًا مستقلاً للتأكد من عدم التسريب، ثم يحذف صفوف QA داخل المعاملة ويعمل ROLLBACK.
- لم تتم إضافة جدول/عمود/trigger/RPC/migration أو تعديل RLS/GRANT. Golden QA يستخدم SQL على Staging؛ لا يدعي اختبار JWT حقيقي لكل دور.

## 7. Tests وCI
- E2E مضافة/محدثة: فصل Clients، نموذج إنشاء الفرع، internal import/edit، Operations Edit يفتح المحرر المقيد، إنشاء Shelf، وفحص 390×844 دون horizontal overflow.
- Unit/source contracts محدثة لتطابق الفصل والـrenderer المشترك ونطاق العملية.
- اختبارات G18 Supervisor وCounter باقية في بوابتي الاختبار.
- CI النهائي على tree التوثيق `d796ec8`: Quality `52890223967` SUCCESS — Browser E2E 84 PASS / 5 SKIP (1 flaky passed on retry)؛ Counter `52890224008` SUCCESS — Browser E2E 84 PASS / 6 SKIP. اكتمل Browser E2E في المسارين.

## 8. Rollback وقيود الإثبات
- Rollback code-only: اعكس commit الاختبارات ثم Operations Edit ثم Clients بالترتيب العكسي.
- Revert لا يحذف أي مواقع حقيقية قد ينشئها Owner بعد النشر. لا تستخدم hard DELETE كوسيلة Rollback.
- Golden QA transaction تراجعت؛ QA_G19A residual = 0.
- **UNKNOWN / PENDING:** Owner/Admin لم ينفذ بعد CLICK_OK مرئيًا بحساب حقيقي على Staging؛ CI mocks لا تعتبر قبولًا بصريًا أو اختبارًا ميدانيًا.

## 9. Owner CLICK_OK — ست خطوات على Staging
1. سجل الدخول بحساب Owner أو Admin يملك location.manage، ثم Clients → العميل → إدارة المواقع.
2. تأكد أن «الفروع الجغرافية» منفصلة، وأن أسماء الفروع لا تظهر كعناصر قابلة لتعديل الاسم في شجرة المواقع الداخلية.
3. أنشئ فرعًا جغرافيًا من النموذج المنفصل؛ ثم اختره في «المواقع الداخلية لهذا الفرع».
4. أنشئ Store أو Warehouse ثم Shelf/Rack/Bin؛ وتأكد أن الأب يقتصر على الفرع المحدد. جرّب CSV/XLSX بعد المعاينة.
5. افتح العملية نفسها في Operations → Edit؛ تأكد أن شجرة العملية تعرض فرعها فقط، وأن إنشاء Shelf من هناك يظهر بعد إغلاق المحرر.
6. عيّن الموقع الداخلي من Supervisor للعملية، ثم افتح Counter واختر Shelf/Bin واحفظ عدًا تجريبيًا قابلًا للإزالة في Staging؛ أكد أن Expected/Counted/Variance تظهر للموقع في Supervisor.

## 10. التقييم الذاتي
- Functional: **4/5** — source/Unit/E2E وGolden QA مثبتة؛ قبول Owner الحقيقي لم يكتمل.
- Visual: **4/5** — فصل واضح وألوان/شجرة؛ لا يوجد Owner screenshot acceptance حتى الآن.
- Competitive: **3/5** — لم تُرفع درجة المقارنة دون مراجعة فعلية؛ ديون G16B المسجلة لم تتغير.

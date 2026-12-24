# CountFlow — تدقيق هوية الصنف والباركود المتكرر

**التاريخ:** 19 ديسمبر 2026 — Africa/Cairo  
**المستودع:** papamohammed77-glitch/rawaea-app-countflow — الفرع main فقط  
**HEAD أثناء التدقيق:** 867e90a258ccd7f5c859d1471f9511d6c171b49a  
**Supabase:** rawaea-staging — hfzznsiprnwkpayskzhu  
**الحالة:** تشخيص P1 مكتمل؛ الإصلاح البنيوي لم يُطبق.

## 1. القرار المعماري

أفاد مالك المنتج بأن باركوداً واحداً قد يظهر فعلياً على صنفين مختلفين. لذلك لا يمكن أن يظل الباركود هو المفتاح الأساسي للصنف أو دليلاً كافياً لربط سجل العد بصف واحد.

**الهوية القطعية هي product_id (UUID). الباركود مُعرّف بحث قد ينتج صفراً أو مرشحاً واحداً أو عدة مرشحين.**

النموذج الموجود يدعم الفصل:
- count_catalog_products: سجل الصنف المركزي للمنصة.
- count_client_products: ربط اختياري للصنف لدى العميل وبياناته المحلية.
- count_products: سجل الصنف المستخدم داخل المشروع/عملية الجرد.
- count_entries.product_id: يجب أن يشير إلى الصنف الذي اختاره المستخدم، لا إلى أول سجل يحمل النص نفسه.

هذا لا يعني السماح بتكرار باركود داخل المنتج الواحد أو إسناد الرمز ذاته لوحدتين بديلتين مختلفتين داخل الصنف نفسه؛ يجب إبقاء هذا النوع من التعارض مرفوضاً.

## 2. أدلة المخطط الحي

قراءة information_schema وpg_indexes وpg_constraint وpg_policies وتعريفات الدوال كانت SELECT فقط.

| النطاق | العنصر الحالي | الأثر |
|---|---|---|
| الكتالوج العام | count_catalog_products_barcode_ci_uq | يمنع صنفين مركزيين بالباركود ذاته |
| معرّفات الكتالوج | count_catalog_identifiers_barcode_global_uq على barcode/gtin/ean/upc | يمنع قيمة المعرّف نفسها بين منتجات مختلفة |
| داخل الصنف | count_catalog_identifiers_product_type_value_uq | يمنع تكرار نفس المعرّف داخل سجل الصنف؛ هذا القيد مطلوب أن يبقى |
| ربط العميل | count_client_products_barcode_uq | يمنع تكرار client_barcode لدى العميل نفسه |
| نطاق المشروع | count_products_project_barcode_uq | يمنع تكرار الباركود بين أصناف المشروع نفسه |
| aliases | المفتاح الأساسي في count_product_barcode_aliases على project_id وnormalized_barcode | لا يسمح إلا بمنتج واحد لكل باركود داخل المشروع |
| حماية موحدة | counting_private.assert_unique_product_barcodes | يرفض التصادم في GLOBAL/CLIENT/PROJECT قبل الحفظ |

الدالة counting_private.sync_item_identity_aliases تسجل الباركود الرئيسي وباركود الوحدات البديلة في count_catalog_product_identifiers. عند تعارض القيمة مع صنف آخر ترفع ITEM_BARCODE_ALREADY_ASSIGNED_SYSTEM_WIDE.

إذن العائق ليس فهرساً واحداً؛ بل عقد هوية موحد فرض التفرد على أكثر من طبقة.

## 3. خريطة المستهلكين

### محرك الهوية الموحد
الدالة counting_private.resolve_item_identity_scoped تجمع المرشحين من الباركود الرئيسي ومعرّفات الكتالوج وSKU وclient SKU وباركود وحدات العميل ومنتج المشروع ووحداته. عند تعدد المرشحين تعيد CONFLICT مع مصفوفة matches.

هذه نقطة بداية جيدة، لكن الواجهة لا تعرض المصفوفة كاختيارات، كما أن قواعد التفرد تمنع إدخال بعض الحالات التي يجب تمثيلها.

الدالة العامة count_resolve_item_identity_scoped تفرض Authentication وصلاحية قراءة الكتالوج/المشروع ثم تستدعي المحرك الداخلي. يجب الحفاظ على هذه الحدود؛ لا يجوز حل الالتباس باستعلام عام يكشف منتجات مشاريع أخرى.

الدالة counting_private.upsert_item_unified تعتمد على resolver الموحد، وترفض CONFLICT، وتستدعي فحوص التفرد الحالية. لذلك لن يكفي تعديل الواجهة وحدها.

### النظام الأم والاستيراد
في countflow-admin.html:
- catalogImportIdentityKeys(row) يجمع canonical SKU والباركود وclient barcode وباركود الوحدات.
- reserveCatalogImportIdentities ترفض الصف إذا اصطدم أي مفتاح سبق استخدامه في دفعة الاستيراد.
- قد يُعامل صفان لهما SKU مختلف لكن باركود واحد كتكرار محلي قبل إرسالهما إلى قاعدة البيانات؛ فيُسقط الصف الثاني حتى لو كانت هويته مستقلة.
- محرر الصنف المفرد يستدعي count_resolve_item_identity_scoped، لكنه عند CONFLICT يعرض تحذيراً عاماً ولا يعرض matches كخيارات قابلة للاختيار.
- count_upsert_items_chunk يستدعي upsert_item_unified؛ وعند CONFLICT يحوله إلى ITEM_IDENTITY_CONFLICT ويلتقطه كخطأ صفّي، فتضيع تفاصيل المرشحين من استجابة الاستيراد.
- توجد أيضاً دالة قديمة count_upsert_client_catalog_chunk. رغم أنها ليست مسار الواجهة الحالي، يجب جرد callers لها قبل أي تغيير على عقد الهوية.

### تطبيق العداد
في countflow.html، دالة resolveBarcode:
1. تبحث أولاً في count_products.units عن باركود وحدة بديلة.
2. إذا وجدت أكثر من وحدة/صنف، تعرض خطأ عاماً ولا تعرض بطاقات مرشحين.
3. إذا وجدت وحدة بديلة واحدة فقط، ترجعها مباشرة قبل فحص الباركود الرئيسي للصنف.
4. بعدها تبحث في count_products.barcode؛ وإذا تعددت النتائج تعرض خطأ عاماً.
5. بعدها تستدعي count_resolve_product_barcode_alias.

هناك خطر منطقي عند السماح بالتكرار: قد يوجد تطابق واحد لباركود وحدة بديلة، وفي الوقت نفسه تطابق آخر لباركود رئيسي لصنف مختلف. الإرجاع المبكر للـunit match سيختار وحدة واحدة دون تجميع كل المرشحين.

Smart Search يعرض منتجات قابلة للاختيار، لكنه لا يشكل حالياً تجربة تفكيك غموض للمسح مع صورة الصنف ونوع الوحدة التي طابقت.

### Alias resolver
الدالة count_resolve_product_barcode_alias:
- تفحص الجلسة والعضوية والإسناد وصلاحية العداد.
- تقرأ count_product_barcode_aliases وتربطه بـcount_products.
- تستخدم LIMIT 1 وتعيد JSON لصنف واحد.

لا يصح الإبقاء على هذا العقد عند السماح بمرشحين؛ يجب أن يعيد مصفوفة نتائج scoped أو يستبدل بواجهة resolver موحدة متعددة المرشحين. لا يمكن تجاوز RLS بقراءة جدول aliases مباشرة من المتصفح؛ السياسة الحالية تمنع الوصول المباشر وتفرض RPC مصرحاً.

### الربط التلقائي لسجلات الجرد — الخطر الأعلى
الدالة counting_private.resolve_count_entry_identifiers تبحث عن count_products المطابق لـraw_barcode، وترتب حسب created_at وid ثم تستخدم LIMIT 1.

عند السماح بمنتجين يحملان الباركود نفسه، سيختار أول منتج حسب التاريخ/المعرف لا المنتج الذي عده العامل. هذا ربط خاطئ صامت محتمل.

الدالة العامة resolve_pending_product_entries تستدعي resolver السابق للسجلات التي product_id فيها NULL عند إدخال منتج جديد؛ لذلك ترث خطر LIMIT 1.

قاعدة الإغلاق:
- صفر مرشحين: يبقى السجل مجهولاً.
- مرشح واحد فقط ضمن المشروع/النطاق: يسمح بالربط التلقائي وفق قواعد الوحدة والإسناد.
- أكثر من مرشح: يبقى product_id = NULL حتى اختيار صريح؛ لا تستخدم ORDER BY ... LIMIT 1.
- السجل المرتبط سابقاً بـproduct_id لا يعاد توجيهه تلقائياً عند إضافة منتج آخر بالرمز نفسه. سجل الجرد التاريخي append-only ويحتفظ بالهوية التي اختيرت عند تسجيله.

### المسار القديم
count_resolve_pending_intake وcount_pending_intakes وcount_product_barcode_aliases ما زالت لها مستهلكات تاريخية في Supervisor/Control. لا يجوز حذفها أو تغيير معناها دون جرد callers واختبارات توافق.

## 4. الفرق بين أنواع التصادم

| الحالة | المعنى | السلوك المطلوب |
|---|---|---|
| PRIMARY | باركود الصنف الرئيسي | مرشح للصنف |
| UNIT | باركود وحدة بديلة | مرشح مع اسم الوحدة ومعامل التحويل |
| CLIENT | باركود محلي للعميل | مرشح داخل نطاق العميل/المشروع |
| ALIAS | alias معتمد للصنف | مرشح مع سبب المطابقة |
| CROSS-IDENTIFIER | الباركود يقود لمنتج وSKU يقود لآخر | تعارض يحتاج اختياراً صريحاً |
| MULTIPLE-PRODUCTS | أكثر من product_id لنفس الرمز | عرض جميع المرشحين وعدم الربط التلقائي |

لا نريد فقط منع الاختيار الخاطئ؛ يجب أن يعرف العداد هل الرمز طابق المنتج الرئيسي أم كرتونة/باكت/وحدة أخرى. وتظل قيود منع تكرار الباركود داخل نفس الصنف مطلوبة.

## 5. التصميم المقترح — دون تغيير قاعدة البيانات في هذه المرحلة

### Phase A — resolver متعدد المرشحين ومتوافق للخلف
عقد قراءة scoped يعيد:
- status: NOT_FOUND | UNIQUE | AMBIGUOUS | IDENTIFIER_CONFLICT
- candidates[] مع product_id والاسم وSKU والباركود الرئيسي وصورة الصنف والوحدة الأساسية والوحدات البديلة وmatched_identifier_type.
- تجميع كل المطابقات primary + units + aliases + client mappings قبل تقرير UNIQUE. لا إرجاع مبكر بعد تطابق واحد.
- الحفاظ على Authentication والجلسة والعضوية والإسناد وRLS.

### Phase B — اختيار صريح في التطبيقات
- Counter: عند أكثر من مرشح يعرض بطاقات صورة/اسم/SKU/الوحدة المطابقة؛ لا يحفظ كمية حتى اختيار واحد. يظل «حفظ كصنف غير معروف لإكماله لاحقاً» خياراً آمناً يحفظ raw barcode وproduct_id=NULL.
- Admin single editor: عرض matches[] بدلاً من التحذير العام، مع تمييز تحديث صنف موجود من إنشاء صنف مستقل يحمل باركوداً متكرراً.
- Excel import: عدم إسقاط صفين مختلفين لمجرد تشابه barcode. تستخدم مفاتيح SKU/هوية الصف/مرجع صريح، ويُرفض فقط التكرار داخل الملف لنفس identity أو SKU مع بيانات متعارضة. تعرض النتائج لكل صف.
- Unit barcode: تجميع primary وalternate-unit matches في resolver واحد قبل اختيار الوحدة.

### Phase C — تعديل القيود والفهارس بعد استكمال callers
المرشح للتغيير هو قيود تفرد الباركود بين المنتجات المختلفة: global barcode/identifier وclient barcode وproject barcode ومفتاح aliases. يجب تعديل assert_unique_product_barcodes وsync_item_identity_aliases للسماح بتصادم بين منتجات مختلفة مع الإبقاء على التحقق داخل المنتج نفسه.

لا يتم حذف canonical SKU/client SKU/project SKU uniqueness بناءً على هذا الطلب؛ الباركود ليس SKU.

### Phase D — الربط التلقائي والسجلات التاريخية
- تعديل resolve_count_entry_identifiers كي يربط فقط إذا وجد مرشحاً واحداً بالضبط.
- تعديل resolve_pending_product_entries وcount_resolve_pending_intake ومسارات aliases التاريخية.
- عدم تغيير product_id لسجل مرتبط سابقاً لمجرد إنشاء منتج آخر بالباركود ذاته.
- أي تصحيح لتاريخ ملتبس يجب أن يكون إجراء Owner append-only واضحاً، لا UPDATE صامتاً.

### Phase E — اختبارات القبول
1. صنفان مختلفان بمعرفي UUID مختلفين وباركود واحد ضمن النطاقات المعتمدة.
2. Resolver يعيد الاثنين ويعرض بياناتهما وصورتيهما.
3. اختيار كل مرشح يحفظ count_entries.product_id الصحيح.
4. تصادم باركود وحدة بديلة مع باركود رئيسي يعرض المرشحين ولا يختار وحدة تلقائياً.
5. تعدد المرشحين يبقي سجل unknown غير مرتبط حتى اختيار المستخدم.
6. إدخال صنف جديد بباركود مشترك لا يعيد ربط السجلات التاريخية بأول match.
7. Admin import يمرر الصفين ولا يسقط الثاني لمجرد الباركود.
8. اختبار JWT/RLS الحقيقي لكل دور.
9. Rollback وGolden QA: إنشاء، تحقق، تنظيف، وإثبات صفر.

## 6. الحالة الفعلية والحدود

- Snapshot staging كان محدوداً جداً: 1 catalog product، 1 project product، 0 client mappings، 0 aliases في snapshot القراءة. لا توجد عينة staging كافية لإثبات حادثة تكرار فعلية؛ هذا لا ينفي الحادثة التشغيلية التي ذكرها المالك.
- لا DDL/DML ولا Migration ولا تعديل فهارس أو سياسات.
- لا جدول جديد أو فرع Git أو سجل QA.
- لا حذف لـcount_pending_intakes أو أي RPC قديم.

## 7. خلاصة CTO

المشكلة ليست أن قاعدة البيانات لا تقبل باركوداً مكرراً فقط. الباركود مستخدم كمفتاح تفرد في عدة طبقات، ومسار اختيار واحد في alias resolver، ومعيار ربط تلقائي لأول نتيجة، ومفتاح dedup في استيراد Excel.

إزالة القيود وحدها ستخلق احتمال ربط عداد بصنف خاطئ. الحل هو فصل هوية الصنف (UUID) عن معرّف البحث (barcode)، وإعادة تصميم resolver والواجهات والـauto-link والاستيراد كوحدة واحدة قابلة للاختبار.

**الحالة: تشخيص P1 مثبت. الإصلاح البنيوي لم يُطبق.**


---

## ADDENDUM — EXPLICIT CANDIDATE SELECTION IS NOT YET SUPPORTED BY THE SAVE CONTRACT — 19 DEC 2026

This is a critical refinement discovered by inspecting the live `counting_private.upsert_item_unified(jsonb)` definition after the initial audit.

### What the current resolver returns
`counting_private.resolve_item_identity_scoped(...)` returns `CONFLICT` with a `matches` JSON array, but each element currently contains only:
- `catalog_product_id` or `project_product_id`
- a coarse `kind` such as `catalog`, `unlinked_project`, `barcode_sku_mismatch`, or `legacy_target`

It does **not** include display-ready product name, image reference, SKU, base unit, or matched identifier kind (primary barcode vs alternate-unit barcode vs client barcode). The UI would need a second scoped fetch for each candidate, or the resolver contract would need to enrich the candidate payload.

### Why the existing ID fields do not implement a user choice
In `upsert_item_unified`:
- `item.candidate_id` becomes `v_candidate_id`, used as the UUID for a newly inserted catalogue row when the resolver returns `NOT_FOUND`. It is **not** an explicit selection of an existing candidate.
- `item.id` becomes `v_item_id` and is passed to the resolver as `p_catalog_product_id`. The resolver adds that ID to its candidate set, but it still returns `CONFLICT` when other barcode/SKU candidates exist.
- The save function handles `CONFLICT` and returns before the later edit-ID reconciliation block. Therefore setting `item.id` to the visually selected candidate does not resolve a multi-candidate match.

Consequently, adding a candidate picker to Counter/Admin without changing and validating the server save contract would be cosmetic: the server would still reject the chosen candidate or could be coaxed into an unsafe identity path.

### Required server contract
Before relaxing uniqueness, the save contract needs a distinct explicit-selection field, e.g. `selected_catalog_product_id` (name to be finalized in implementation), with all of these checks performed server-side:
1. Recompute the scoped candidate set inside the SECURITY DEFINER function; never trust a client-supplied array of candidate IDs.
2. Verify that the selected ID is in the current result set for the supplied barcode/SKU/client/project scope.
3. Verify the selected product and any required active client mapping/project attachment still exist and are authorized for the caller.
4. Reject stale selections if the candidate set changed between display and save; return a structured conflict requiring refresh.
5. Preserve the distinction between an existing selected product and an explicit owner-authorized request to create a separate product that reuses an already assigned barcode.
6. Keep unit conversion validation bound to the selected product's own unit table; never choose a UOM based on barcode alone.

### Revised release gate
Do not implement a UI-only picker. Do not reuse `candidate_id` for selection. Do not treat `item.id` as sufficient. The server-side explicit-selection contract, scoped candidate enrichment, importer behavior, alias resolver, and unique-only auto-link must ship as one coherent and regression-tested change set.

This discovery is read-only; no SQL function, schema, index, policy, data or application code was changed by this addendum.

---


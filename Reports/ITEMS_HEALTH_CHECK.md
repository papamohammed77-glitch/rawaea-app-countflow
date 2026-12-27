# فحص سلامة تبويب الأصناف — TASK E3
**التاريخ:** 2026-12-21  
**النطاق:** قراءة فقط — `main` — لا تعديل كود أو قاعدة بيانات أو QA.  
**الرأس الذي تمت مراجعته:** `c60cb97185509dce47406efd30f454643385feed`  
**قاعدة البيانات:** `rawaea-staging` / `hfzznsiprnwkpayskzhu`

## 1. صحة الاستيراد

### المسارات الفعلية
- استيراد دليل المؤسسة: `commitClientCatalogChunk()` يستدعي `count_upsert_items_chunk` مع `p_client_id` و`p_rows` — `countflow-admin.html:1985–1999`. الدفعات حتى 500 صف — `2045–2087`.
- استيراد أصناف التكليف: إنشاء الدفعة `count_create_import_batch` — `2244–2248`؛ ترحيل الصفوف `count_stage_import_rows` — `2250–2255`؛ الاعتماد `count_commit_import_batch` داخل `commitImportBatchInChunks` — `2190–2202، 2290`. حجم الترحيل 1000 صف — `2267–2288`.
- مستورد العملية يستخدم نفس إنشاء/ترحيل/اعتماد الدفعة — `countflow-admin.html:3657–3677`.
- **Edge import:** غير موجود في المسار. بحثت عن `functions.invoke` داخل معالجات الاستيراد، وراجعت قائمة Edge Functions في المشروع؛ لم أجد دالة استيراد أصناف/كتالوج. استدعاء `counting-export-session` في `3693` خاص بتصدير العملية، وليس استيراد الأصناف.

### مطابقة pg_proc
| RPC | التوقيع الفعلي في PostgreSQL | نتيجة المطابقة |
|---|---|---|
| `count_create_import_batch` | `(uuid, uuid, text, text, text) → uuid` | مطابق للاستدعاء المسمى في `2245` و`3657` |
| `count_stage_import_rows` | `(uuid, jsonb, integer) → jsonb` | مطابق لـ`2252` و`3665` |
| `count_commit_import_batch` | `(uuid) → jsonb` | مطابق لـ`2193` |
| `count_upsert_items_chunk` | `(uuid, jsonb) → jsonb` | مطابق لـ`1987`؛ ويدعم الخادم 1–500 صف |

**CONFIRMED:** الدوال العامة الأربع موجودة في `pg_proc`، وتغلف implementations داخل `counting_private`. لا يوجد اختلاف في أسماء المعاملات أو أنواعها أو عددها.

### عيب مؤكد في امتداد XLS القديم
- حقل الملف يعلن دعم `.xls` — `countflow-admin.html:525`.
- المعاينة تقرأ XLS القديم عبر SheetJS وبحد 8MB — `1816–1828`.
- بعد المعاينة يتحول الامتدادان `.xls/.xlsx` إلى `sourceFormat='xlsx'` — `2183`.
- الاعتماد يرسل الملف إلى `streamXlsxProductRows()` — `2278–2285`، والتي تشترط ZIP و`xl/workbook.xml` — `1785–1804`.
- **CONFLICT:** ملف XLS الثنائي القديم قد ينجح في المعاينة ثم يفشل في الاعتماد لأنه ليس XLSX ZIP. CSV وXLSX لهما مسار مستقل متطابق بنيوياً.

### TODO / تعليق / بتر
- **NOT FOUND:** لا `TODO` أو `FIXME` ولا كتلة تعليق معطّلة داخل نطاق الاستيراد `1660–2380`. التعليق التشغيلي الوحيد في النطاق عند `2090`.
- لم يظهر معالج استيراد مبتور أو ناقص الإغلاق في المقاطع المفحوصة.

## 2. صحة الحفظ وUpsert
- حل الهوية: `count_resolve_item_identity_scoped` — `countflow-admin.html:4252–4259`، باستدعاء 7 معاملات.
- الحفظ الفعلي: `count_upsert_item_unified({p_payload: payload})` — `4315–4351`.
- **pg_proc:** `count_resolve_item_identity_scoped(text,text,text,uuid,uuid,uuid,uuid) → jsonb` و`count_upsert_item_unified(jsonb) → jsonb` موجودتان، والتوقيع مطابق.
- ربط النموذج بالمعالج قائم: `itemEditorForm.submit → saveItemFromEditor` — `4428–4431`؛ وتفعيل الربط عند بدء التطبيق — `5494`.
- استيراد المؤسسة يستخدم فعلياً `count_upsert_items_chunk` عند `1987`؛ ليس مساراً ميتاً. لم يظهر `TODO/FIXME` داخل معالج الحفظ.
- **CONFIRMED:** لا يوجد تعارض توقيع أو مسار حفظ غير مربوط في الحفظ الفردي.

## 3. صحة إدارة الوحدات
- **NOT FOUND:** جدول `count_product_units`؛ تحقق `to_regclass('public.count_product_units') = NULL`.
- التخزين الفعلي: `count_catalog_products.units JSONB`، و`count_client_products.units_override JSONB`، و`count_products.units JSONB`.
- تحميل/بناء صفوف الوحدات: `4210–4229`. إزالة صف من واجهة المحرر تحذف عنصره من DOM؛ وعند الحفظ تُرسل المصفوفة الجديدة كاملة ضمن `item.units` — `4214–4229، 4340–4348`.
- قاعدة البيانات تطبّع وتتحقق من مصفوفة الوحدات في `counting_private.normalize_product_units`، وUpsert يستبدل قيمة JSONB عند التحديث. لذلك: الإضافة = عنصر جديد، التعديل = تحديث العنصر، والحذف = استبعاده من المصفوفة؛ لا يوجد CRUD منفصل لجدول وحدات.
- الحارس `count_products_unit_change_guard` يمنع تغيير وحدة الأساس/الوحدات أثناء جلسة عد مفتوحة مع قيود إدخالات، وهو قيد حماية لا مسار مكسور.
- **ملاحظة هوية:** مشغّل `sync_item_identity_aliases` يضيف باركودات الوحدات إلى `count_catalog_product_identifiers`، ولم يظهر مسار يحذف/يصالح الـ aliases القديمة عند إزالة باركود وحدة. إذا كان المقصود تحرير الباركود المحذوف لإعادة الاستخدام، فهذه فجوة دورة حياة تحتاج قرار Owner؛ لم أفترض أن الاحتفاظ التاريخي خطأ مقصود.

## 4. صحة تفرد الباركود
- حماية قاعدة البيانات **ليست UI-only**:
  - `count_catalog_products_barcode_ci_uq`: UNIQUE على `lower(btrim(barcode))`.
  - `count_catalog_identifiers_barcode_global_uq`: UNIQUE عالمي للمعرّفات من نوع barcode/GTIN/EAN/UPC.
  - `count_client_products_barcode_uq`: UNIQUE داخل العميل.
  - `count_products_project_barcode_uq`: UNIQUE داخل المشروع.
- الحراس `count_catalog_product_master_guard` و`count_client_product_units_guard` و`count_project_product_master_guard` تستدعي تحقق الوحدات/الباركود؛ و`assert_unique_product_barcodes` يفحص الباركود الأساسي وباركودات الوحدات في نطاق GLOBAL/CLIENT/PROJECT.
- **CONFIRMED:** توجد قيود UNIQUE ومشغلات تحقق على مستوى PostgreSQL؛ لا يعتمد منع التكرار على الواجهة وحدها. ملاحظة الـ aliases القديمة موضحة في §3.

## 5. صحة الصور
- الحاوية موجودة: `counting-product-images`، خاصة `public=false`، حد التخزين 5MB. الواجهة وقاعدة البيانات تفرضان 1MB على صورة الدليل الرئيسي.
- المسار الرئيسي: `catalog/products/{catalog_product_id}/{uuid}.jpg|png` — إنشاء ورفع `4360–4365`، ثم `count_set_catalog_product_image` عند `4367–4369`. دالة DB موجودة بتوقيع `(uuid,text) → jsonb` وتتحقق من مالك المنصة والملف وحجمه ونوعه.
- روابط العرض المؤقتة: `createSignedUrl` للمحرر عند `4293–4295` و`5343–5347`؛ و`createSignedUrls` للصور في الجداول عند `1241–1249` و`5306–5315`.
- حذف صورة الدليل الرئيسي موجود: `removeUnusedCatalogImageObject` يفحص مراجع المشروع والعميل ثم يستدعي `remove([path])` — `4304–4314`؛ ويُستدعى بعد تبديل الصورة عند `4371–4378`. سياسة Storage `count_catalog_image_delete` موجودة لمسار الدليل الرئيسي.
- **مسار صور المشروع:** `uploadProductImage()` يبني `{project_id}/products/{uuid}` ويرفع إلى الحاوية عند `4482–4490`، لكن البحث الكامل عن اسم الدالة وجد تعريفها فقط: **لا يوجد call site**. سياسة DELETE لمجلد المشروع **NOT FOUND** في `pg_policies`؛ السياسة الموجودة للحذف تخص `catalog/products/... ` فقط. لذلك مسار الرفع/الحذف الخاص بالمشروع غير مكتمل/غير موصول، بخلاف مسار صور الدليل الرئيسي العامل.

## 6. الحكم النهائي
**Items tab لديه 3 فجوات وظيفية مؤكدة؛ الحفظ وRPCs الأساسية واستيراد CSV/XLSX وصور الدليل الرئيسي سليمة بنيوياً، لكنه ليس سليماً بالكامل.**

الفجوات:
1. استيراد `.xls` القديم: المعاينة تقرأه والاعتماد يمرره إلى قارئ XLSX.
2. التصدير: عنصر `catalogExport` العالمي **NOT FOUND** (بحث `id="catalogExport"`)، وزر `projectCatalogExport` موجود عند `498` لكن **NOT FOUND** ربط `onclick/addEventListener` له؛ دوال التصدير عند `5391–5430` لا تُستدعى من الزرين. كلاهما CSV، لا XLSX.
3. صور المشروع: دالة الرفع غير مستدعاة ولا توجد سياسة حذف لمسارات المشروع.

**Critical issues:** NONE — لا mismatch في توقيع RPC، ولا نقص في دوال الاستيراد/الحفظ الأساسية، ولا بتر مثبت لمعالجاتها.  
**Owner decision required:** استمرار دعم XLS القديم، شكل/صيغة التصدير، وهل باركود وحدة محذوف يجب أن يظل alias تاريخياً، وهل نحتاج مسار رفع/حذف صور مشروع فعلياً.

**حدود الإثبات:** فحص ساكن للمصدر و`pg_proc` والفهارس والمشغلات وStorage metadata/policies؛ لم تُشغّل QA أو E2E، ولم تُكتب بيانات أو تعديلات DB/Edge.

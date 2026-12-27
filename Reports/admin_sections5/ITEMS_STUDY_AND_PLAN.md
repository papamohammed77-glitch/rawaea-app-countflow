# TASK E1 — دراسة وتخطيط تبويب «الأصناف»

**الحالة:** READ-ONLY STUDY — CONFIRMED على `main` بتاريخ 2026-12-21.
**رأس المصدر:** `581a8ccaaadee4f1e918e5054ad7e09b90bf28d9`.
**قاعدة البيانات:** Supabase `rawaea-staging` (`hfzznsiprnwkpayskzhu`).
**الحدود:** لا تعديل على HTML/JS/CSS التطبيق، لا DB writes، لا Edge deployment، لا QA fixtures ولا تشغيل اختبارات.

## 1) ما يوجد الآن

| العنصر | الملف / الأسطر | مصدر البيانات أو RPC |
|---|---|---|
| زر التبويب وShell | `countflow-admin.html:388, 480–535`; تنشيط `5849` | HTML؛ `activateTab('products')` |
| البحث والمرشحات | `483–495`, `5362–5390`, `5431–5450` | `count_catalog_products`; `count_client_products`; وضع العملية `count_products` |
| جدول الدليل العام | `5431–5481`؛ الأعمدة `5455–5465` | `count_catalog_products` + روابط `count_client_products` |
| جدول أصناف العملية | `1201–1282`؛ الرؤوس `1274` | `count_products` حسب `project_id` |
| إضافة/تعديل الصنف | HTML `502–520`; JS `4210–4303`, `4315–4388` | `count_resolve_item_identity_scoped` ثم `count_upsert_item_unified` |
| الاستيراد | HTML `521–535`; JS `1653–2380` | المؤسسة: `count_upsert_items_chunk`; العملية: `count_create_import_batch`, `count_stage_import_rows`, `count_commit_import_batch` |
| التصدير | JS `5391–5429`; زر العملية HTML `498` | دوال CSV؛ ربط الحدث غير مثبت (تفصيل §2) |
| الوحدات | HTML `514`; JS `3888–3942`, `4210–4229`, `4449–4471` | `units` و`units_override` من نوع `jsonb` |
| الباركود | HTML `508`, `515`; JS `3931–3942`, `4000–4053`, `4216–4229`, `4315–4352` | `barcode`, `client_barcode`, باركودات الوحدات؛ `count_catalog_product_identifiers` |
| الصور | HTML `512`; JS `4250–4251`, `4293–4296`, `4334–4382`, `5300–5348` | Storage `counting-product-images`; `image_storage_path` و`image_url` |
| التصنيفات | HTML `511`; JS `3952–3998`, `4238–4241` | نص `category` واقتراحات ثابتة وقيم محفوظة؛ لا جدول تصنيفات مثبت |
| الحالة | JS `5461–5473`, `5483–5490`, `4492–4495` | `count_catalog_products.is_active` أو `count_products.is_active` |
| الحذف | بحث source عن handlers و`.delete()` لجداول الأصناف | **NOT FOUND**؛ الظاهر إيقاف/تفعيل مع الاحتفاظ بالسجل |

### تفاصيل مثبتة للواجهة
- العرض العام هو «كل الأصناف»؛ محدد المؤسسة يضيف حالة ارتباط وبيانات المؤسسة، ووضع العملية يعرض أصناف المشروع. أدوات التصفية داخل `<details>` قابلة للطي.
- أعمدة الجدولين: الصورة، اسم الصنف، الباركود، الوحدة الأساسية/عدد الوحدات البديلة، التصنيف، حالة الارتباط، الحالة والإجراءات.
- محرر الصنف: الاسم، حقل بعنوان «كود الصنف» داخلياً `itemBarcode`، طريقة العد، وحدة الأساس، التصنيف، الصورة، الوحدات البديلة، وحقول المؤسسة الاختيارية.
- SKU الكتالوج في `itemSku` مخفي؛ باركود المؤسسة `itemClientBarcode` مستقل. باركود الصنف مطلوب بالمحرر إلا أن طريقة الوزن تستطيع توليد CFI داخلياً.
- الكاميرا متاحة لمسح باركود الصنف. لكل وحدة بديلة معامل تحويل إلى وحدة الأساس وباركود اختياري، مع منع تكرار الاسم/الباركود في صف الصنف.
- صورة Master: Owner-only؛ يقبل المحرر JPEG/PNG حتى 1MB. Storage bucket خاص وحده 5MB ويسمح JPEG/PNG/WebP. العرض عبر Signed URLs.
- التصنيف نص ضمن اقتراحات ثابتة وقيم محفوظة؛ لا توجد شاشة إدارة فئات أو جدول فئات مثبت.
- الإيقاف يحفظ السجل والروابط التاريخية. لم أعثر على حذف مادي للصنف الرئيسي أو مواءمة المؤسسة أو صنف المشروع.

## 2) الفجوة مقابل رؤية المالك

| الحالي (CONFIRMED) | الهدف | الفجوة |
|---|---|---|
| Master `count_catalog_products` مستقل عن العميل؛ مواءمة اختيارية عبر `count_client_products`. | الأصناف مرتبطة بعميل أو غير مرتبطة دون إظهار مفهوم Global Catalog. | نموذج الارتباط موجود، لكن خلفه Master مشترك؛ يجب تأكيد هل المطلوب إخفاء المصطلح أم منع مشاركة Master بين العملاء. |
| حل الهوية من barcode/SKU/client barcode مع كشف التعارض. | Barcode هو الهوية ولا أصناف مكررة. | منع التكرار مثبت بالفهارس والمشغلات؛ لكن SKU معرف بديل وCFI معرف داخلي، فالهوية ليست باركوداً خارجياً فقط. |
| باركود الصنف + باركود المؤسسة + باركودات الوحدات البديلة. | Branch/Shelf/Item كحقول منفصلة. | Branch/Shelf/Item تخص تطبيق العداد وسياق الموقع؛ لا تُضاف إلى Master Items. |
| تصفية موسعة ومحرر غني يجمع Master والمؤسسة والعملية والاستيراد. | UX بسيط بلا ازدحام. | المطلوب تبسيط عرض المفاهيم مع الحفاظ على محرك البيانات، لا تكرار النماذج. |
| الاستيراد CSV/XLSX للمؤسسة، وCSV/XLSX/XLS للعملية؛ وظائف التصدير CSV فقط وبها مراجع صور. | Excel بدون صور. | لا XLSX export مثبت، لا صور مضمّنة؛ كما أن ربط زرّي التصدير غير مثبت. |

**مرجع البطاقة:** قاعدة «Barcode = item identity» موجودة في §3 رقم 1؛ §3 رقم 10 هو بساطة UX. مضمون الهدف واضح لكن رقم البند في الطلب لا يطابق البطاقة الحالية.

## 3) مصدر البيانات — إثبات

تمت قراءة `information_schema.tables/columns` و`pg_proc` و`pg_trigger` و`pg_policies` و`pg_index` و`storage.buckets` في `rawaea-staging` فقط.

| الجدول | الأعمدة / الدور |
|---|---|
| `count_catalog_products` | `id, canonical_sku, barcode, name, brand, category, base_unit, units, description, image_storage_path, is_active, source_type, source_reference, created_by, updated_by, created_at, updated_at` — سجل الهوية الرئيسي؛ لا يحتوي `client_id`. |
| `count_catalog_product_identifiers` | `id, catalog_product_id, identifier_type, identifier_value, normalized_value, source, created_at` — معرفات بديلة؛ مشغل يزامن باركود الصنف والوحدات إليه. |
| `count_client_products` | `id, client_id, catalog_product_id, client_sku, client_barcode, name_override, category_override, base_unit_override, units_override, image_storage_path_override, is_active, created_by, updated_by, created_at, updated_at` — مواءمة المؤسسة؛ Unique `(client_id,catalog_product_id)`. |
| `count_products` | `id, project_id, sku, barcode, name, category, base_unit, units, expected_qty, image_url, is_active, search_text, created_at, updated_at, catalog_product_id, client_product_id` — نسخة الصنف داخل العملية. |
| `count_product_barcode_aliases` | `project_id, normalized_barcode, barcode, product_id, created_by, created_at` — alias على مستوى العملية؛ RLS يمنع الوصول المباشر، وRPC لحله موجودة؛ لا استخدام مباشر مثبت من Items UI. |
| `count_import_mappings` | `id, project_id, name, source_format, column_mapping, is_default, created_by, created_at, updated_at` — حفظ مواءمة الأعمدة. |
| `count_import_batches` | `project_id, imported_by, source_name/format/checksum, session_id, row_count, accepted/rejected_count, status, metadata, mapping_id, timestamps` — سجل دفعة الاستيراد. |
| `count_import_rows` | `batch_id, project_id, row_number, raw_row, sku, barcode, product_name, category, base_unit, units, expected_quantity, location_code/id, product_id, row_status, error_codes, warning_codes, image_url, cost fields` — staging ونتائج الاستيراد. |
| `count_session_product_costs` | `project_id, session_id, product_id, purchase_unit_cost, currency_code, purchase_unit, unit_factor_to_base, source fields, warning_codes` — لقطة تكلفة للجلسة، ليس Master. |
| `items` | `company_id, item_code, barcode, name, category_id, unit, prices, stock thresholds, image_url, is_active…` — موجود، لكن لا reference له في `countflow-admin.html`؛ ليس مصدر تبويب CountFlow. |

### NOT FOUND في public schema
- `count_products_master` — NOT FOUND.
- `count_product_units` — NOT FOUND؛ الوحدات في JSONB `units` / `units_override`.
- `count_project_products` — NOT FOUND؛ مصدر أصناف المشروع هو `count_products`.
- جدول فئات مستقل مثل `count_product_categories` — NOT FOUND؛ `category` حقل نصي.

### RPCs وقيود الحماية
- حفظ مفرد: `count_upsert_item_unified(p_payload)` يستدعي `counting_private.upsert_item_unified`; قبله `count_resolve_item_identity_scoped(...)` لمنع تعارض الهوية.
- استيراد المؤسسة: `count_upsert_items_chunk(p_client_id,p_rows)` حد 1–500 صف، وينفذ upsert موحداً.
- استيراد العملية: `count_create_import_batch`, `count_stage_import_rows`, `count_commit_import_batch`; كل دورة اعتماد تعالج حتى 1000 صف وقد تنشئ أرصدة متوقعة/لقطات تكلفة لجلسة، دون حركة مخزون فعلية.
- الربط بالعملية: `count_attach_catalog_product(p_project_id,p_client_product_id,p_expected_qty)`؛ يتطلب عملية مرتبطة بمؤسسة ويمنع الربط أثناء جلسة مفتوحة.
- صورة Master: `count_set_catalog_product_image(p_catalog_product_id,p_storage_path)`؛ Owner-only ويزامن مسار الصورة بسجلات المشاريع المرتبطة إذا استوفت الشروط.
- موجودة في DB ولم أجد استدعاءً من Items UI: `count_upsert_catalog_products_chunk`, `count_upsert_client_catalog_chunk`; وكذلك `count_resolve_product_barcode_alias` موجودة لكن لا call لها من تبويب الأصناف.
- Edge Functions: **NOT FOUND** — قائمة المشروع بها 25 وظيفة ولم تظهر وظيفة product/catalog/item/unit. المسارات أعلاه RPC + RLS + Storage.
- RLS: كتابة Master والصورة للمالك؛ مواءمات العميل عبر `catalog.manage`; القراءة وفق `catalog.read` / `can_browse_catalog`; `count_products` وفق صلاحيات المشروع والعضوية والإسناد.
- uniqueness: `count_catalog_products_barcode_ci_uq` و`count_catalog_products_sku_ci_uq`; مشغل `count_catalog_products_identity_sync` يسجل باركود الصنف والوحدات في `count_catalog_product_identifiers`؛ `assert_unique_product_barcodes` ينفذ GLOBAL/CLIENT/PROJECT uniqueness checks.
- الصور: bucket `counting-product-images` خاص؛ حجمه الأقصى 5MB. محرر Master يقيّد JPEG/PNG إلى 1MB. مسار Master `catalog/products/{id}/…` ومسار المشروع `{project_id}/products/…`.

### فجوات UI مؤكدة
- `exportGlobalCatalogCsv()` (`5391–5413`) تشير إلى `catalogExport`؛ لا يوجد عنصر بهذا id في HTML ولا ربط حدث للدالة.
- زر `projectCatalogExport` ظاهر في `498` والدالة `exportProjectCatalogCsv()` في `5415–5429`، لكن لا يوجد `onclick` أو `addEventListener` يربط الزر بالدالة في المصدر المفحوص. حالة التصدير **UNVERIFIED / غير مربوط**.
- الدالتان تنتجان CSV فقط، مع مسارات صور كنصوص لا صور مضمّنة.
- لم أجد زر حذف أو handler حذف أو `.delete()` على جداول الأصناف؛ الموجود toggle للحالة.

## 4) خيارات التنفيذ

### الخيار 1 — تبسيط تدريجي مع إبقاء محرك الهوية
- **الملفات:** `countflow-admin.html`, `tests/unit/countflow-quality.test.mjs`, `tests/e2e/smoke.spec.ts`، ثم التقرير.
- **التغيير التقديري:** حذف/إخفاء 35–60 سطراً من الضوضاء والحقول الثانوية؛ تعديل/إضافة 25–45 سطراً لعرض نطاق «مرتبط/غير مرتبط» وإصلاح التصدير. تقدير تخطيطي لا diff.
- **التنفيذ:** إبقاء البحث والجدول الأساسي؛ توضيح النطاق وحالة الربط؛ نقل الوحدات/باركودات الوحدات/الصورة/الاستيراد للتفاصيل عند الطلب؛ لا تغيير Schema/RPC/uniqueness.
- **المخاطر:** منخفضة–متوسطة؛ احتمال إخفاء حقل لازم أو تغيير scope/permissions دون قصد.
- **QA اللاحق:** Owner/Client/Project؛ linked/unlinked؛ باركود أساسي/مكرر/وحدة؛ SKU/CFI؛ create/edit/toggle؛ استيراد 500+ صف؛ duplicate/rejected؛ التصدير بعد إصلاح الربط؛ عدم تغيير أرصدة/مخزون.
- **Rollback:** revert commit الواجهة والاختبارات على main؛ لا DB rollback.

### الخيار 2 — فصل التدفق إلى «غير مرتبط» و«مؤسسة»
- **الملفات:** `countflow-admin.html` والاختبارات؛ لا تغيير DB ضمن الخطة الأولية.
- **التغيير التقديري:** استبدال/تحريك 100–160 سطراً، وإضافة 120–220 سطراً لتدفقين مستقلين. تقدير أولي.
- **التنفيذ:** واجهة أصناف غير مرتبطة وواجهة المؤسسة؛ تحرير الربط من سياق المؤسسة؛ إبقاء أصناف العملية منفصلة.
- **المخاطر:** متوسطة–مرتفعة؛ ازدواج ظهور المنتج أو اختلاف فلاتر الصلاحيات أو فقد overrides.
- **QA اللاحق:** كل اختبارات الخيار 1 + التنقل بين scopes، الإلغاء/إعادة الربط، مشاريع مرتبطة/غير مرتبطة، تعارض barcode في GLOBAL/CLIENT/PROJECT.
- **Rollback:** revert كامل للـ Commit؛ لا حذف بيانات ولا migration.

## 5) التوصية

**أوصي بالخيار 1.** يحافظ على الهوية والقيود وRPCs المثبتة، ويعالج ازدحام الواجهة دون إعادة بناء دورة الصنف أو تعريض ربط المؤسسة/المشروع للخطر.

## 6) الأسئلة / الغموض

1. هل `count_catalog_products` يبقى Master داخلياً مشتركاً مع إخفاء مفهوم Global Catalog، أم يجب أن تكون بيانات الصنف الرئيسية مستقلة لكل مؤسسة/غير مرتبط؟ هذا يحسم الخيار.
2. قاعدة Barcode identity رقم §3 #1 لا #10 في البطاقة الحالية.
3. هل المطلوب XLSX فعلاً أم CSV يفتح في Excel؟ الوضع الحالي CSV فقط وأزرار التصدير غير مربوطة.
4. هل الفئات نص حر أم قائمة فئات مضبوطة؟ لا يوجد جدول فئات الآن.

## 7) حدود التحقق

- **CONFIRMED:** قراءة المصدر على `main` وتعريفات الجداول والأعمدة والفهارس والمشغلات وRLS وRPCs وStorage.
- **NOT FOUND:** Edge Function، جدول وحدات/فئات مستقل، زر حذف، وربط حدث التصدير.
- **NOT RUN:** QA وPlaywright وUnit tests وفق حدود المهمة.
- **UNCHANGED:** لا تغييرات بكود التطبيق أو قاعدة البيانات أو بيانات QA.
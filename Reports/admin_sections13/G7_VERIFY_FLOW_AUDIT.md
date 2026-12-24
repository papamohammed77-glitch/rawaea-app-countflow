# G7-VERIFY — تدقيق مسارات الاستيراد والتكلفة وExcel والتسوية

**المستودع:** papamohammed77-glitch/rawaea-app-countflow  
**الفرع:** main  
**HEAD قبل هذا التوثيق:** 829728fc66830c97aed4cc7be225e1b2aab68583  
**Admin blob:** 07ecbd978f9305fb162682da5502b7d8083d4296  
**قاعدة البيانات:** Supabase rawaea-staging — PostgreSQL 17.  
**النطاق:** تدقيق Operations فقط؛ قراءة مصدر التطبيق والدوال الحية وRLS وEdge Function. لا تعديلات تطبيق/DB ولا بيانات QA.

## A. الاستيراد داخل Operations

### A1 — عناصر الواجهة
- اختيار الملف: countflow-admin.html:886 — operationImportFile.
- معاينة الملف: :887 — operationPreviewImport.
- اعتماد الاستيراد: :887 — operationCommitImport.
- نتيجة المعاينة/الاعتماد: :888.
- سجل الدفعات والتفاصيل: :889.
- زر «استكمال الاعتماد» يُرسم حسب حالة الدفعة عند :3653–3658.

### A2 — RPCs والتواقيع الحية
المعاينة لا تستدعي RPC؛ تقرأ الملف محلياً وتتحقق من وجود معرف SKU أو باركود (:3752–3771).

الاعتماد:
- count_create_import_batch(p_project_id uuid, p_session_id uuid, p_source_name text, p_source_format text DEFAULT 'csv', p_source_checksum text DEFAULT NULL) RETURNS uuid — :3779–3782.
- count_stage_import_rows(p_batch_id uuid, p_rows jsonb, p_row_offset integer DEFAULT 0) RETURNS jsonb — :3785–3789.
- count_commit_import_batch(p_batch_id uuid) RETURNS jsonb — عبر commitImportBatchInChunks عند :2372–2384؛ الاستدعاء من مسار Operations عند :3794–3796.
- الاستكمال يستعمل نفس count_commit_import_batch حتى حالة committed (:2385–2414).

### A3 — المطابقة أم الإنشاء؟
**مطابقة أولاً ثم تحديث الموجود إذا كان التطابق وحيداً؛ وإن لم يوجد تطابق يُنشأ صف جديد.** الدالة الحية هي counting_private.count_commit_import_batch_impl(p_batch_id uuid).

مقتطف SQL من جسم الدالة الحية:

~~~sql
SELECT coalesce(array_agg(p.id ORDER BY p.id),ARRAY[]::uuid[])
INTO v_match_ids
FROM public.count_products p
WHERE p.project_id=v_batch.project_id
  AND p.barcode IS NOT NULL AND btrim(p.barcode)=v_barcode;
~~~

وعند وجود تطابق وحيد:

~~~sql
UPDATE public.count_products
SET sku=coalesce(v_product.sku,v_sku),
    barcode=coalesce(v_product.barcode,v_barcode),
    name=coalesce(v_name,v_product.name),
    category=coalesce(v_category,v_product.category)
WHERE id=v_product.id;
~~~

وعند عدم وجود تطابق:

~~~sql
INSERT INTO public.count_products(
 project_id,sku,barcode,name,category,base_unit,units,
 image_url,is_active,updated_at
) VALUES (...);
~~~

تطابق أكثر من منتج يُرفض بالرمز PRODUCT_IDENTITY_MATCHES_MULTIPLE_PRODUCTS. ولا يختار النظام أول نتيجة.

### A4 — هل تظهر الأصناف في Items؟
نعم. الكتابة تتم في count_products بنطاق project_id، ودليل الأصناف يقرأ الجدول نفسه:

~~~js
db.from('count_products').select('*',{count:'exact'}).eq('project_id',pid);
~~~

الموضع: :1383–1396. لذلك تظهر أصناف الاستيراد التشغيلي في دليل أصناف التكليف.

### A5 — أعمدة استيراد Operations
من normalizeOperationImportRow (:3661–3677):
sku, barcode, name, category, base_unit, units, expected_qty, location_code, image_url.
توجد aliases متعددة بالعربية والإنجليزية، منها item_code, product_name, expected_quantity, book_qty, location, shelf.

### A6 — هل يقبل استيراد Operations تكلفة؟
**لا.** كائن التطبيع عند :3661–3677 لا يقرأ حقول تكلفة. مستورد الأصناف في تبويب Items مختلف، ويطبّع حقول تكلفة عند :2334–2348.

### A7 — تكرار الباركود داخل الملف
دالة count_stage_import_rows الحية تفحص الصفوف السابقة في نفس batch_id، وتتحقق من تكرار SKU أو الباركود عندما يكون الموقع نفسه. رمز الرفض:
DUPLICATE_PRODUCT_IDENTIFIER_AT_SAME_LOCATION.
كما أن الاعتماد يتحقق من الهوية مقابل count_products، ولا يسمح بتطابق غامض.

### A8 — سجل التدقيق
**نعم.** دالة الاعتماد تضيف count_audit_log بعد إكمال الدفعة:

~~~sql
INSERT INTO public.count_audit_log(
 project_id,actor_id,action,entity_type,entity_id,details
) VALUES (
 v_batch.project_id,(SELECT auth.uid()),
 'import.committed','import_batch',p_batch_id,
 jsonb_build_object(...)
);
~~~

## B. التكلفة وسعر الشراء

### B1 — مكان التخزين (مخرجات information_schema.columns الحية)
| الجدول | العمود | النوع |
|---|---|---|
| count_session_product_costs | purchase_unit_cost | numeric |
| count_session_product_costs | currency_code | text |
| count_session_product_costs | purchase_unit | text |
| count_session_product_costs | unit_factor_to_base | numeric |
| count_session_product_costs | source_type | text |
| count_session_product_costs | source_reference | text |
| count_session_product_costs | source_date | date |

الربط على session_id وproduct_id؛ ليست تكلفة عامة في count_products.

### B2 — طرق إدخال التكلفة
- استيراد Operations: لا يقرأ حقول التكلفة (A6).
- محرر الصنف في Items: لوحة «تكلفة الصنف للعملية» عند :599–617.
- الحفظ: :4898–4913 عبر count_upsert_session_product_cost_v1.
- صفحة Operation Edit الحالية: لا تحتوي محرر تكلفة؛ الموجود فيها بيانات العملية والإسناد والإعدادات عند :905–975.

### B3 — محرر تكلفة الشراء
موجود في محرر الصنف ضمن تبويب Items، ويختار عملية مخططة (:604–613). الاستدعاء:
count_upsert_session_product_cost_v1(p_session_id uuid,p_product_id uuid,p_purchase_unit_cost numeric,p_currency_code text,p_purchase_unit text,p_unit_factor_to_base numeric,p_source_type text,p_source_reference text,p_source_date date,p_clear boolean DEFAULT false).

### B4 — انتقال التكلفة
- previewOperation: لا يقرأ جدول تكلفة العملية ولا يعرض التكلفة؛ :3835–3857.
- Edge Function counting-export-session، إصدار منشور 19: client_balance يقرأ count_session_product_costs عند index.ts:404–414، ويحسب تكلفة الوحدة الأساسية وقيمة الكمية عند :534–557.
- الواجهة تستدعي Edge عند countflow-admin.html:3812–3819.
- نطاق full لا يقرأ count_session_product_costs في مسار تجهيز الأوراق.

### B5 — صلاحيات التكلفة
اللوحة مخفية بـdata-owner-only (:599) ويوقفها فحص state.platformOwner (:4856–4860). سياسات RLS الحية:
- SELECT: is_platform_owner() OR is_supervisor(project_id).
- INSERT: is_platform_owner().
- UPDATE: is_platform_owner().
إذن القراءة ليست Owner-only على مستوى RLS؛ المشرف المعيّن له SELECT. الكتابة وفق السياسات Owner-only. Edge نفسها تتحقق من هوية Owner عند index.ts:333–345.

## C. Excel — مخرجات العميل النهائية

### C1 — المنتج
Edge Function: counting-export-session، ACTIVE، version 19، verify_jwt=true. الاستدعاء من الواجهة :3816.

### C2 — أوراق وأعمدة client_balance
**ورقة «ملخص المهمة»:** البيان، القيمة.

**ورقة «نتائج الأصناف» (بالترتيب):** الصورة، SKU، الباركود، اسم الصنف، التصنيف، الكمية الفعلية المعدودة، الوحدة الأساسية، حالة التغطية، عدد المواضع المعدودة، المواقع المعدودة، سعر الشراء، وحدة الشراء، العملة، معامل التحويل إلى الأساس، تكلفة الوحدة الأساسية، قيمة الكمية المعدودة، حالة الصورة، مرجع الصورة.

**ورقة «مواضع الجرد» (بالترتيب):** SKU، الباركود، اسم الصنف، الفرع / المخزن / الموقع، الكمية المعدودة، الوحدة، نتيجة التسوية.

المصدر المنشور: index.ts:507–515 و:583–587.

### C3 — أعمدة التكلفة/الفرق/الوحدة/الصورة
- التكلفة: نعم؛ سعر الشراء ووحدة الشراء والعملة ومعامل التحويل.
- القيمة الإجمالية للكمية المعدودة: نعم؛ counted base quantity × base unit cost.
- الفرق العددي: لا يوجد كعمود في ورقة نتائج الأصناف؛ ورقة مواضع الجرد تعرض «نتيجة التسوية» فقط.
- الوحدة: نعم.
- الصورة: نعم؛ قد تُضمّن الصورة الفعلية في XLSX عند توفر مرجع Storage صالح ونجاح التحميل.
المواضع: index.ts:507–515, :534–557, :454–505.

### C4 — بوابة الإغلاق
client_balance يشترط session.status === 'completed' ووجود أحدث count_reconciliation_runs بحالة approved؛ index.ts:365–372. الواجهة تعطل زر العميل ما لم تكن الجلسة مكتملة وآخر تسوية معتمدة؛ countflow-admin.html:3828–3831.

### C5 — الصور
**الكود المنشور يضمّن صوراً في client_balance** (index.ts:454–505, :545–587). هذا يتعارض مع مبدأ Card §1 و§12 «No images in Excel» ومع نص زر التصدير الحالي «بدون صور» في countflow-admin.html:892.

### C6 — فرق client_balance وfull
| المحتوى | client_balance | full |
|---|---|---|
| الغرض | مخرجات للعميل | تقرير تشغيلي داخلي |
| شرط completed | نعم | XLSX full فقط |
| أحدث تسوية معتمدة | شرط إلزامي | يضم آخر جولة متاحة |
| التكلفة/قيمة الكمية | نعم | لا |
| صور المنتجات | يضمّن ملفات الصور عند توافرها | لا يضمّن صور المنتجات كورقة نتائج؛ يصدّر أدلة الصور ومرجعها |
| تفاصيل العد | مواضع مجمعة | أحداث عد تفصيلية |
| أوراق إضافية | ملخص المهمة/نتائج الأصناف/مواضع الجرد | عمليات العد، التسوية، سجل التسويات، الأداء، المواقع، التنبيهات، إعادة العد، الاستيراد، أدلة الصور، الأجهزة، سجل التدقيق |

أوراق full معرفة عند index.ts:868–880.

## D. دورة الجلسة مقابل التسوية

### D1 — دورة الجلسة
اللوحة sessionWorkflowPanel داخل مساحة العملية (:878؛ تحميل البيانات :2598–2624). الأزرار التي تُرسم تشمل بدء/إيقاف/استئناف/احتساب التسوية/اعتمادها/الإغلاق/إنشاء إعادة العد؛ :2692–2702. RPCs: count_transition_session, count_reconcile_session, count_approve_reconciliation, count_generate_recount_tasks، ثم count_assign_recount_task, count_review_recount_task, count_set_alert_status, وcount_waive_device_queue عند معالجتها؛ :2748–2815.

### D2 — التسوية
لوحة operationReconciliation عند :895. تعرض آخر Run وملخص أعدادها وخطوط count_reconciliation_lines؛ :3823–3834.

### D3 — هل يقرأ كلاهما count_reconciliation_runs؟
نعم: دورة الجلسة :2611–2613؛ التسوية :3823–3826.

### D4 — الإنشاء مقابل العرض
دورة الجلسة تنشئ Run عبر count_reconcile_session عند :2759–2763. لوحة التسوية تقرأ Runs وخطوطها ولا تنشئها عند :3823–3834.

### D5 — تكرار العرض
نعم، ملخص آخر Run يظهر في اللوحتين: ملخص دورة الجلسة عند :2689–2691، وملخص التسوية عند :3828–3833. جدول الخطوط التفصيلي موجود في لوحة التسوية فقط.

## E. previewOperation القديمة

### E1 — الربط
الزر موجود في :868 والربط الوحيد :6463: $('previewOperation').onclick=previewOperation.

### E2 — مواقع الاستدعاء
تعريف الدالة :3835؛ الاستدعاء من زر الواجهة :6463. لا يظهر استدعاء مباشر آخر في countflow-admin.html.

### E3 — التبعيات
الدالة تقرأ count_session_kpis, count_entries, count_products, count_assignments, count_reconciliation_runs, count_reconciliation_lines, count_members (:3840–3854). لم يظهر اسم previewOperation في ملف tests/e2e/smoke.spec.ts الذي فُحص.

## F. أثر العناصر الموافق على إزالتها

### F1 — التبعيات
- زر previewOperation: ربطه الوحيد عند :6463؛ الوظيفة :3835–3857.
- سجل الأصناف operationEntryLedger: HTML عند :880؛ دالة التحميل تبني operationEntryTable وpagination عند :3601–3648.
- آخر 10 مسحات operationRecentEntries: HTML عند :879؛ استعلامها .limit(10) عند :3607–3609؛ عرضها عند :3645–3647.
- دالة loadOperationRecentEntries مشتركة داخلياً بين الاستعلامين؛ ليست مستعملة خارج منطقة التفاصيل إلا refresh/page controls المرتبطة بها (:6458–6460).

### F2 — الاختبارات
tests/e2e/smoke.spec.ts:4455–4461 يتحقق من وجود operationRecentEntries, operationEntryLedger, operationEntryTable, operationEntriesPrev, operationEntriesNext. لم يظهر previewOperation في هذا الملف عند البحث.

## SQL outputs — live Supabase
1. information_schema.columns:
   - count_session_product_costs.purchase_unit_cost numeric
   - currency_code text, purchase_unit text, unit_factor_to_base numeric, source_type text, source_reference text, source_date date.
2. pg_proc:
   - count_create_import_batch(p_project_id uuid,p_session_id uuid,p_source_name text,p_source_format text,p_source_checksum text) RETURNS uuid.
   - count_stage_import_rows(p_batch_id uuid,p_rows jsonb,p_row_offset integer) RETURNS jsonb.
   - count_commit_import_batch(p_batch_id uuid) RETURNS jsonb.
   - count_reconcile_session(p_session_id uuid) RETURNS uuid.
   - count_approve_reconciliation(p_run_id uuid) RETURNS jsonb.
   - count_upsert_session_product_cost_v1(p_session_id uuid,p_product_id uuid,p_purchase_unit_cost numeric,p_currency_code text,p_purchase_unit text,p_unit_factor_to_base numeric,p_source_type text,p_source_reference text,p_source_date date,p_clear boolean) RETURNS jsonb.
3. pg_policies: SELECT cost Owner/Supervisor; INSERT/UPDATE cost Owner; import batch/rows SELECT Owner/Supervisor; reconciliation runs/lines SELECT Owner or scoped operation/reconciliation/control permissions.
4. Data writes / migrations / QA rows: NONE.

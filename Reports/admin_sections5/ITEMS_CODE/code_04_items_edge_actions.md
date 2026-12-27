# Code 04 — Items Edge Functions

## NOT FOUND

لم أجد Edge Function يستدعيها وظيفة تبويب الأصناف.

**بحث المصدر:** `countflow-admin.html` بحثاً عن `functions.invoke`, `product`, `catalog`, `item`, `unit`, `import` في shell التبويب والتحميل والحفظ والاستيراد والتصدير؛ لم يظهر استدعاء Edge مرتبط بالأصناف في النطاقات الموثقة.

**بحث Supabase:** قائمة Edge Functions في المشروع `rawaea-staging` (25 وظيفة ظاهرة عند المراجعة). لم توجد أسماء تحتوي `product` أو `catalog` أو `item` أو `unit`.

المسارات المثبتة تستخدم PostgreSQL RPC وRLS وStorage، وليست Edge Functions. لا تخلط RPCs مثل `count_upsert_item_unified`, `count_upsert_items_chunk`, `count_create_import_batch`, `count_stage_import_rows`, `count_commit_import_batch`, `count_set_catalog_product_image` مع Edge Functions.

**Search terms tried:** `الأصناف`, `products`, `count_products`, `count_products_master`, `count_product_units`, `count_catalog_products`, `count_client_products`, `count_project_products`, `productForm`, `import`, `functions.invoke`, `product`, `catalog`, `item`, `unit`.

**No applicable Edge source excerpt.**
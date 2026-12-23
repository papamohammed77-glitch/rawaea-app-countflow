# تقرير استعادة محرر تكلفة الصنف وإغلاق فجوة G6 — 24 ديسمبر 2026

**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main`  
**Supabase:** `rawaea-staging` — `hfzznsiprnwkpayskzhu`  
**Base main:** `036d3869add2f73ab6c730c6209be4ccbba62817`

## 1. السبب الجذري
- Test 40 كان يطلب لوحة `itemCostPanel` وحقول تكلفة شراء على مستوى العملية، ودوال تحميل/حفظ، وmigration محددة.
- commit تاريخي `dd6b6baf4c69633b66d5e5611839cb9c30afbcb5` احتوى واجهة المحرر وmigration.
- مقارنة تاريخ Git أثبتت أن الملف `database/migrations/20261222182110_countflow_owner_session_product_cost_editor_v1.sql` والواجهة أزيلا لاحقاً بينما بقي Test 40 وسجل الحالة يصفان الوظيفة بأنها موجودة.
- قاعدة البيانات الحية ما زالت تسجل migration `20261222182110`، والـtable والـRPC وسياسات RLS ما زالت موجودة. لذلك كان الخطأ Regression في مصدر Git/واجهة Admin، وليس migration ناقصة في قاعدة البيانات.

## 2. التنفيذ
- استعادة لوحة التكلفة في محرر الصنف ضمن وضع «أصناف التكليف الحالي» فقط؛ لا توجد تكلفة عامة على الكتالوج.
- تفعيلها للمالك فقط، مع اختيار عملية planned، سعر الشراء، العملة، وحدة الشراء، عامل التحويل، مصدر السعر، مرجع المصدر والتاريخ.
- تحميل اللقطة المحفوظة، إظهار تحذير وحدة قديمة/عامل غير مطابق، ومسح صريح عبر تحديث الحقول إلى NULL مع إبقاء سجل التدقيق.
- الحفظ يتم عبر `count_upsert_session_product_cost_v1` بعد حفظ هوية الصنف، وليس عبر INSERT/UPDATE مباشر إلى الجدول.
- في حالة نجاح حفظ الصنف وفشل حفظ التكلفة يبقى المحرر مفتوحاً ويشرح الحفظ الجزئي لإعادة المحاولة بأمان.
- إصلاح زر مؤشرات الفريق `operationTeamKpiOpen` بربطه بالدالة الموجودة `openOperationTeamKpiModal()`، وإضافة اختبار مصدر يمنع تكرار فقدان الربط.

## 3. تحقق قاعدة البيانات (READ-ONLY)
- المشروع `rawaea-staging` حالته `ACTIVE_HEALTHY`.
- migration `20261222182110_countflow_owner_session_product_cost_editor_v1` موجودة في تاريخ migrations.
- `count_session_product_costs` موجود، RLS مفعّل، وسياسات القراءة/الكتابة موضوعة للمالك أو المشرف في القراءة والمالك للكتابة.
- الدالة العامة `count_upsert_session_product_cost_v1` موجودة SECURITY INVOKER وتستدعي helper خاصاً SECURITY DEFINER.
- الـhelper يفرض Owner، جلسة planned، نفس المشروع، قيمة غير سالبة finite، عملة صالحة، وحدة شراء وعامل تحويل حالي مطابق، ومصدر سعر موثق.
- صلاحية تنفيذ RPC للمستخدم authenticated موجودة؛ anon غير مسموح. الكتابة المباشرة على جدول التكلفة غير ممنوحة.
- لم تُعد migration ولم يتم أي DDL/DML أو إدخال/تعديل صفوف تكلفة أو QA.

## 4. اختبارات هذا التنفيذ
- **PASS:** 20/20 تحققاً لعقد Test 40 والـRPC والـACL وحقول الواجهة.
- **PASS:** تحليل نحوي للـinline JavaScript داخل `countflow-admin.html` (script واحد).
- **PASS:** إضافة source regression test لزر مؤشرات الفريق.
- **FIRST PUSH RESULT:** Quality run 51466010652 and Counter run 51466010651 both executed 338 unit/source tests: 337 PASS, 1 FAIL at test 153 (`Unified item editor delegates reserved unit metadata to the server normalizer`). Test 40 (`Owner can edit an audited purchase-cost snapshot...`) PASS; KPI event regression test 338 PASS.
- **CORRECTION:** The restored editor originally placed `costDraft` on the same declaration line as `units`, so test 153 could not locate the `units` source block. The declaration is now split into two statements in source blob `5a4e73ba9446d4f34313f5c5580f6ad113663e90`; this restores the test's required contract without removing cost handling. Rerun is pending the follow-up push.
- **PENDING:** Successful full `node --test` and Quality/Counter workflows after the follow-up push.
- **SKIPPED ON FIRST PUSH:** Playwright/Counter browser E2E لم يبدأا لأن خطوة unit failed عند test 153؛ سيعاد تشغيلهما بعد نجاح unit. Production browser E2E والقبول المصادق عليه لم ينفذا بعد.
- **PENDING:** تحقق تطابق نشر Cloudflare Pages مع commit الجديد.

## 5. الملفات/الأثر
- تعديل `countflow-admin.html` فقط لإعادة واجهة التكلفة وربط حفظها، وإصلاح KPI handler.
- تعديل `tests/unit/countflow-quality.test.mjs` بإضافة اختبار الربط.
- استعادة migration المصدرية المطابقة للـmigration المطبقة.
- توثيق جرد Operations وتقسيم الشيفرة، وتحديث CURRENT_STATE وTakeover Card.
- لا تغيير في Counter أو Supervisor أو قواعد البيانات الحية أو صلاحياتها.

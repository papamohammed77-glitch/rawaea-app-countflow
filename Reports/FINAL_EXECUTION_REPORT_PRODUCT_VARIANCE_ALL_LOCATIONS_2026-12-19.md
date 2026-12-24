# CountFlow — استكمال الاستلام وتنفيذ عرض الصنف عبر جميع المواقع

**التاريخ:** 19 ديسمبر 2026 — Africa/Cairo  
**المستودع:** papamohammed77-glitch/rawaea-app-countflow  
**الفرع:** main فقط  
**HEAD عند إغلاق الاختبارات:** 340c45ee85de5c5e915f0c0e163ca130928a4211  
**Supabase:** rawaea-staging — hfzznsiprnwkpayskzhu  
**Cloudflare Pages:** https://rawaea-app-countflow.pages.dev

## 1. ملخص التنفيذ

أُغلق مسار عرض بيانات الصنف من منظور الصنف نفسه داخل تطبيق المشرف: من نافذة تفاصيل فرق الموقع، يستطيع المشرف النقر على اسم الصنف لعرض جميع مواقع ظهوره ضمن العملية، مع الرصيد المتوقع والفعلي والفرق لكل موقع، وصورة الصنف. أُبقي مسار Location → Products السابق كما هو.

النافذة للقراءة فقط في هذا التغيير. لا تنشئ إعادة عد ولا تصحيحاً ولا تعدّل سجل الجرد. ولا تعتبر الفرق النهائي مكتملاً إذا بقي موقع ذو رصيد دفتري لم يُعدّ بعد.

**النتيجة:** التغيير منشور، واجتاز CI على أحدث HEAD. لم يحدث أي تعديل على قاعدة البيانات أو بيانات QA.

## 2. ما نُفّذ في Supervisor

الملف: Countflow-supervisor.html

- الاحتفاظ بمعرّف الصنف product_id عند بناء صفوف تفاصيل فرق الموقع.
- إضافة رابط على اسم الصنف لفتح Product → All Locations.
- تحميل count_entries وcount_expected_balances وcount_recount_tasks للصنف المختار ضمن المشروع والجلسة النشطة.
- إعادة استخدام buildEffectiveLocationCountMap، وهي آلية التجميع الفعّال التي تراعي آخر إعادة عد معتمدة، ثم أحداث العد اللاحقة؛ لا تجمع جميع أحداث إعادة العد الخام بطريقة قد تضاعف الكمية.
- عرض المسار الهرمي للموقع من شجرة المواقع المحملة، مع الكميات والوحدة والفرق وحالة الموقع.
- جمع المتوقع والمعدود لجميع المواقع الظاهرة. لا يعرض النظام رقماً نهائياً للفرق قبل استكمال العد في كل موقع ذي رصيد دفتري.
- إذا لم يوجد رصيد دفتري للصنف، تظهر حالة «لا يوجد رصيد دفتري» بدلاً من وصفها خطأً بأنها عجز أو تغطية ناقصة.
- تحميل صورة الصنف من count_products.image_url؛ وللمسارات الخاصة يطلب رابطاً موقّعاً من counting-product-images بدلاً من كشف مسار التخزين. صلاحية الرابط ساعة.

### سيناريو E2E

| الموقع | المتوقع | المعدود | الفرق |
|---|---:|---:|---:|
| رف A1 | 40 | 30 | -10 |
| رف A2 | 30 | 20 | -10 |
| **الإجمالي** | **70** | **50** | **-20** |

أكد اختبار المتصفح فتح تفاصيل فرق الموقع، ثم النقر على الصنف، ثم ظهور الرفين وصورة الصنف والإجمالي -20. الاختبار بياناته محاكاة داخل Playwright؛ لا ينشئ سجلات في Supabase.

## 3. صور الأرفف — ما هو موجود وما لم يُدمج بعد

تم فحص المخطط الحي ووجدت البنية الحالية بالفعل:

- جدول count_shelf_images موجود، ويربط الصورة بالمشروع والجلسة والعضو والموقع ومسار التخزين ونوع الملف والحجم.
- Storage bucket باسم shelf-images موجود وخاص.
- توجد سياسة قراءة تسمح للمالك، والمشرف المعيّن للعملية، والمراجع المصرح، والعضو ضمن نطاق موقعه وفق سياسة RLS.
- تطبيق المشرف يملك بالفعل معرض صور الأرفف في مساحة الفريق، ويقرأ آخر 80 صورة للجلسة ويطلب روابط موقعة لمدة 15 دقيقة. كما يوجد اشتراك Realtime على إدراج صورة جديدة لتحديث معرض الفريق.

**المتبقي:** الصور موجودة في مساحة الفريق، لكنها لم تُربط بعد داخل صف كل موقع في نافذة Product → All Locations. هذا تحسين واجهة تالٍ، وليس نقصاً في جدول أو Storage ولا مبرراً لإنشاء بنية جديدة.

## 4. فهم الباركود المجهول — تفكيك المسارات الثلاثة

المفهوم الصحيح ليس «صنف مجهول» فقط. لدينا ثلاثة أحداث مستقلة:

1. **فرع غير معروف:** يسجل التطبيق سياق الفرع الخام، بكمية صفر وproduct_id فارغاً.
2. **رف غير معروف:** يسجل سياق الفرع والرف الخام، بكمية صفر وproduct_id فارغاً.
3. **صنف غير معروف:** يحفظ الباركود الخام للصنف والكمية والوحدة التي أدخلها العداد، مع سياق الفرع والرف. لا يختلق اسم صنف أو product_id.

اختبار Counter الحالي يثبت في بيئة Playwright محاكية:
- إنشاء أحداث الفرع والرف والصنف الثلاثة دون توقف واجهة العداد.
- الاحتفاظ بكمية صفر لعلامتي الفرع والرف، وعدم تحويلهما إلى حركة مخزون.
- حفظ 7 كراتين للصنف المجهول بالوحدة التي أدخلها المستخدم.
- بقاء أحداث IndexedDB بعد إعادة تحميل التطبيق وهو في وضع Offline.
- إعادة مزامنتها بنفس client_event_id، دون ازدواج، عبر مسار إدراج count_entries المباشر الذي تراقبه المحاكاة.
- ظهور سجلات العداد الحالي فقط في «سجلي»، مع التنسيق الأصفر والأحمر للسجل غير المحلول.

**قيد الاختبار:** هذا E2E يستخدم Mock Supabase؛ هو يختبر سلوك الواجهة والطابور وإصدار PostgREST insert، لكنه لا يثبت بعد نجاح طلب JWT/PostgREST أمام قاعدة Supabase الحية بسياسة RLS الفعلية. لذلك تبقى المصادقة الحقيقية لمسار الإدراج واختبار الجهاز الفعلي Offline/Restart/Reconnect مفتوحين.

## 5. اكتشاف سلامة هوية الباركود

الموديل المركزي مثبت: count_catalog_products هو كتالوج الصنف العام، وcount_client_products يربط الصنف بالعميل عند الحاجة، وcount_products يمثل نسخة الصنف داخل المشروع. هذه طبقات مختلفة وليست ثلاث نسخ مكررة بلا علاقة.

لكن متطلب صاحب المنتج بأن الباركود الواحد قد يعود إلى صنفين مختلفين يتعارض مع القيود والدوال الحية الحالية:
- توجد قيود/فهارس تفرد على الباركود في الكتالوج العالمي وفي نطاق المشروع، وعلى معرّفات الباركود البديلة.
- count_resolve_product_barcode_alias يستخدم LIMIT 1 عند العثور على المنتج.
- counting_private.resolve_count_entry_identifiers يبحث عن أول صنف مشروع مطابق للباركود الخام ويرتبه بحسب created_at ثم LIMIT 1.
- التحقق من التفرد موجود أيضاً في assert_unique_product_barcodes ومزامنة aliases.

**قرار السلامة:** لم تُزل أي قيد تفرد ولم تُعدّل أي دالة هوية. السماح بالتكرار دون إصلاح resolver والـtriggers ومسار الاستيراد قد يربط حدث عدّ بصنف خاطئ بصمت.

التصميم المطلوب قبل أي Migration:
1. product_id هو الهوية القطعية للصنف.
2. الباركود معرّف بحث قد يعيد مرشحاً واحداً أو عدة مرشحين.
3. إذا كان هناك مرشح واحد فقط ضمن نطاق المشروع، يمكن الربط التلقائي.
4. إذا تعددت المرشحات، تبقى count_entries.product_id = NULL ويطلب التطبيق اختياراً صريحاً مع عرض الصورة والاسم والكود والوحدة.
5. يجب توحيد هذا السلوك في الاستيراد، وإدارة الكتالوج، ومسح العداد، ودالة alias resolver، وTriggers الربط التلقائي، وإعادة معالجة السجلات التاريخية.
6. لا تُحذف قيود UNIQUE قبل اختبارات rollback وE2E تثبت أن أي سجل مجهول لا يرتبط بمرشح ملتبس.

## 6. التحقق النهائي على أحدث HEAD

أحدث تغيير قبل هذا التقرير هو زيادة المهلة الكلية لاختبار الباركود المجهول المركّب إلى 60 ثانية بعد تسجيل تعثر واحد بسبب تجاوز 30 ثانية في CI، ثم نجاحه في retry خلال 1.6 ثانية. أبقينا مهل التوقعات الداخلية كما هي.

| التحقق | Run | النتيجة |
|---|---:|---|
| CountFlow Counter Quality | 50524098553 | SUCCESS |
| CountFlow quality gate | 50524098508 | SUCCESS |
| Cloudflare Pages | check على HEAD الحالي | SUCCESS |
| مطابقة Pages مع آخر main | ضمن quality gate | SUCCESS |

التفصيل:
- اختبارات المصدر والوحدات: 308 ناجح، صفر فشل.
- Counter browser E2E: 55 ناجح، 6 skipped بسبب مسارات تتطلب أسرار/حسابات مصادقة غير متاحة في CI.
- Public production browser E2E: 56 ناجح، 5 skipped للسبب نفسه.
- اختبار Product → All Locations نجح في كلا مساري المتصفح.
- اختبار الباركود المجهول المركّب نجح من أول محاولة في هذا التشغيل بعد زيادة المهلة: قرابة ثانيتين.
- Type-check لوظائف Edge، والتحقق من سكربتات التطبيقات واستيراد XLSX، وبناء Pages، واكتشاف Playwright: كلها ناجحة.

مصدر التشغيل:
- https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/50524098553
- https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/50524098508

## 7. ما لم يتغير في البيئة الحية

- لا DDL ولا DML ولا Migration جديدة طُبقت على Supabase.
- كل استعلامات قاعدة البيانات في هذه المرحلة كانت SELECT لقراءة المخطط والسياسات.
- لا سجلات QA جديدة، ولا Auth users أو Storage objects أُنشئت.
- لا جدول أو Bucket أو فرع Git جديد.
- بقيت count_pending_intakes وواجهات Control/Supervisor التاريخية دون حذف؛ لا تزال لها مستهلكات قديمة.
- ملف العميل النهائي Client Balance يظل بلا صور؛ الصور أدوات تشغيلية داخل التطبيقات. لا تخلط بينه وبين Workbook التدقيق الداخلي الذي يحمل مراجع أدلة الصور.

## 8. الفجوات المفتوحة بعد التنفيذ

| الأولوية | الفجوة | بوابة الإغلاق |
|---|---|---|
| P1 | دعم الباركود المتكرر بأمان | تحليل كل callers/constraints ثم resolver متعدد المرشحين واختبار عدم الربط الملتبس |
| P1 | REST/JWT حقيقي لمسار count_entries | اختبار مصادق أمام Supabase RLS على بيئة QA قابلة للتنظيف |
| P1 | Offline حقيقي على جهاز ميداني | إغلاق المتصفح وفتحه دون اتصال ثم reconnect مع إثبات صفر ازدواج |
| P1 | دخول المالك الحقيقي وOwner Cockpit وQA_P3 | رسالة CLICK_OK الحرفية قبل أي تنظيف للـfixture |
| P1 | قبول عزل موظف حقيقي | اختبار صلاحيات المتصفح وdirect RPC/API لكل دور |
| P2 | صور الرف داخل نافذة الصنف | ربط count_shelf_images بالموقع مع رابط موقّع واختبار RLS |
| P2 | أزرار إعادة العد والتصحيح من نافذة الصنف | تفويض server-side، append-only events، واختبار تدفق المراجعة |
| P2 | عرض شامل للمراقب والمالك | توحيد القراءة مع نطاق كل دور؛ لا توسيع Control إلى كل المشاريع دون RBAC صريح |

## 9. نقطة الاستمرار الدقيقة

**تم الإغلاق:** استعادة ملف Migration المفقود من سجل Supabase؛ تنفيذ نافذة Supervisor Product → All Locations؛ اختبارات CI وProduction E2E على HEAD 340c45e ناجحة.

**النقطة التالية ليست إعادة بناء شاشة الفروقات.** الخطوة التالية هندسة هوية الباركود: استكمال خريطة القيود والـtriggers والـRPCs والاستيراد والبحث، ثم كتابة اختبارات تحدد نتيجة تطابق واحد وتطابق متعدد قبل أي تعديل لقواعد التفرد. بعد ذلك يضاف عرض صور الأرفف وربط إجراءات إعادة العد/التصحيح بحسب صلاحيات الخادم.

---


---

## ADDENDUM — INLINE SHELF EVIDENCE NOW INCLUDED — 19 DEC 2026

**App/test HEAD:** `ece21484d4345941472e70cde382132bc850e1cf`  
**Feature commit:** `da33c3cf4dc5cb30dba5626230bd85f92fc65774`  
**Latest test fixture correction:** `ece21484d4345941472e70cde382132bc850e1cf`

The product-first location detail now includes shelf evidence images beneath each location:
- Reads existing `count_shelf_images` rows scoped to the selected project and session; uses the most recent 80 image records for that session.
- Filters the records to the product's displayed locations.
- Signs paths with the existing private `shelf-images` bucket for 900 seconds; raw Storage paths are not rendered as image URLs.
- Displays up to two thumbnails per location, each under its own location row, and opens the signed image in a new tab.
- Shelf-image read/sign failures are isolated and do not prevent expected/counted/variance data from rendering.
- Existing RLS and private bucket are reused; no schema, policy, grant, trigger or bucket was changed.

### Browser test evidence

The Supervisor product variance E2E seeds two mocked shelf-image rows in two locations and verifies the expected signed URL is attached to A1 vs A2, while retaining the product image and expected 70 / counted 50 / variance -20.

The test uses a mocked Supabase/Storage boundary. It proves correct location-to-image association in the deployed browser UI, but does **not** replace real authenticated Storage/RLS acceptance using a supervisor account and actual Storage objects.

### Latest CI on app/test HEAD `ece2148`

| Check | Run | Result |
|---|---:|---|
| CountFlow Counter Quality | 50524973203 | SUCCESS |
| CountFlow quality gate | 50524973240 | SUCCESS |
| Cloudflare Pages deployment | check on `ece2148` | SUCCESS |

Exact test totals:
- Source/unit tests: 308 passed, 0 failed.
- Counter browser E2E: 55 passed, 6 skipped.
- Public production browser E2E: 56 passed, 5 skipped.
- No flaky or retry-marked test in either run.
- Product/all-locations/shelf-image test passed in both browser runs.
- Unknown branch/shelf/item offline-reload-reconnect test passed on first attempt in both runs.

**Remaining:** validate real supervisor Storage reads under RLS with actual shelf-image objects; consider pagination beyond the latest session-wide 80 image records for unusually high-volume sessions. Recount/correction actions remain intentionally absent from this read-only modal.

---


---

## تحديث 19 ديسمبر 2026 — تثبيت CI وفجوة هوية الباركود

- تم إصلاح Supervisor Team no-session reference وتثبيت ترتيب اختبار Offline للباركود المجهول بحيث ينتظر اعتماد الجهاز Online قبل فصل الاتصال.
- HEAD 867e90a258ccd7f5c859d1471f9511d6c171b49a: 309 source/unit PASS؛ 55 Counter E2E PASS / 6 skipped؛ 56 production E2E PASS / 5 skipped؛ Quality Gate/Counter Quality/Pages كلها PASS.
- تدقيق الباركود المتكرر منفصل عن هذا التنفيذ: القيود الحالية والـalias resolver والـauto-link وExcel dedup تمنع أو تهدد السيناريو المطلوب. لم يتم تعديلها. انظر Reports/BARCODE_IDENTITY_DUPLICATE_AUDIT_2026-12-19.md.

---

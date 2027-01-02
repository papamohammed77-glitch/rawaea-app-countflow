# تقرير G20-A3-FINAL — تدفق العدّ الكامل للعداد

**التاريخ:** 2027-01-02 · **البيئة:** rawaea-staging · **الفرع:** main فقط  
**الحساب:** countflow1@rawaea.com · **الجلسة:** 53f08400-4f28-4b46-b767-ebf04eeeb58d  
**الحالة:** تنفيذ الكود والاختبارات المصدرية مكتمل؛ اختبار الصنف المعروف وCLICK_OK الحي متوقفان على بوابة كتالوج المالك.

## [تقييم ذاتي — قبل التسليم]

1. **ما قُرئ فعلياً:** Takeover Card §0 وPrinciple 13/Data Awareness، بداية CURRENT_STATE، DEFERRED_ITEMS، ACCEPTED_MILESTONES حتى M-29، تقرير G20-A3-v3، Counter source، اختبارات Unit/Playwright ذات الصلة، مخطط Staging وقيود/RLS وبيانات العضو والجلسة والإسناد والمواقع والأصناف وسجل العد.
2. **ما لم يُقرأ/يُنفذ:** لم أقرأ كل أرشيف المشروع غير المرتبط. لم أفتح جلسة Counter حقيقية في المتصفح؛ التبويبات المتاحة لم تكن جلسة Counter. لا أدّعي Browser E2E بالحساب الحقيقي.
3. **خطة المالك المعتمدة:** المتجر هو الجذر الدائم؛ رفوف TEST تحت المتجر والمخزن لتجربة التبديل؛ حذف بيانات TEST بعد التحقق؛ عدم تغيير Schema أو تجاوز صلاحيات الكتالوج.
4. **نقطة التنفيذ:** G20-A3-FINAL، Phases 1–4؛ main فقط؛ لا فروع.
5. **دليل القرار:** SQL Staging مباشر، JWT claims لحساب Counter، كود CountFlow، Unit/Source CI، وSQL mock داخل BEGIN/ROLLBACK.
6. **افتراض/تخمين:** لا. لم أعتبر SQL mock بحثاً عن منتج مسجل، ولا اعتبرت مصدر UI بديلاً عن CLICK_OK الحي.
7. **Functional:** 3/5 — اختيار جذر داخلي ورف صحيح وحفظ location_id أثبتت؛ الصنف المعروف لم يثبت لأن الكتالوج يحمي إنشاء Item Master بصلاحية المالك.
8. **Visual / UX:** 3/5 — الحقول أصبحت قوائم ذكية ورسالة الرف الفارغ واضحة، لكن لم يُنفذ قبول بصري على جهاز/جلسة Counter فعلية، ولم يُنفذ G20-D.
9. **Delight:** 3/5 — الانتقال بين Store/Warehouse طبيعي، ومسودة الموقع القديمة لا تعيد نصوص الفرع/الرف، لكن تجربة أول صنف معروف لم تكتمل.
10. **Competitive:** 3/5 — أساس متعدد المواقع، قائمة رفوف هرمية، وتصنيف/وحدات مشتقة من بيانات الصنف؛ لا أرفع التقييم قبل إكمال بيانات العرض وقبول المالك.

## DEFERRED_ITEMS — أعلى ثلاثة 🔴

| البند | الحالة في هذا العمل |
|---|---|
| P1-IDENTITY | لم يُمس — عقد تعارض هوية الباركود ما زال يتطلب قراراً موثقاً. |
| SEC-65-RLS | لم يُمس — لا تغيير في RLS أو صلاحيات الجداول الـ65 أو GRANT. |
| COUNTER-ASSIGNED-OP | لم يُمس — إغلاق G19B محفوظ؛ لا إعادة فتح ولا تغيير لبوابة الجلسات النهائية. |

أُضيف بند 🔴 منفصل G20A3-OWNER-CATALOG-CLICKOK في السجل: إنشاء TEST products من خلال Owner Catalog ثم تنفيذ بحث الباركود وCLICK_OK الحي. السبب الدقيق: trigger counting_private.ensure_project_item_master() أعاد PLATFORM_OWNER_REQUIRED_TO_CREATE_ITEM_MASTER. لم أتجاوز الحماية.

## Phase 1 — إسناد وبيانات Staging الاختبارية

**الإسناد الدائم:** تحديث صف count_assignments الأصلي d8bdfcc7-d364-49cd-a486-fbb0ee805e98 إلى Store f48e83e1-27ff-485b-a903-16a7529c4e60 للعضو 4b13d8a1-2f12-4d62-ac8a-d94ff524561a.

**بيانات مؤقتة أُنشئت ثم حُذفت:**
- TEST-RACK-A3 تحت Store، id c342be46-30c2-447f-b226-4816110f3d1b.
- TEST-WH-RACK-A3 تحت Warehouse، id eb8dc8ca-b8d0-40c3-8294-a6a7e63f76ad.
- إسناد Warehouse المؤقت id 3cd4cc2d-624e-4bd7-9321-71c6f684526d.
- لم تُنشأ TEST-PROD-1/2: محاولة INSERT محكومة بالـtrigger أعلاه؛ لا سجل منتج أو SKU/باركود اختباري حُفظ.

**ملف الاسترداد/التنظيف:** tests/QA_G20A3_final_rollback.sql — يحتوي DELETEs محددة بمعرّفات وصفات TEST ويحتفظ بإسناد Store. التنفيذ الحي للتنظيف انتهى بـCOMMIT بعد معاينة النتائج.

## Phase 2 — إصلاح الجذر والرفوف والمسودات

| الموضع | قبل | بعد |
|---|---|---|
| countflow.html:258 | جذر العد مخفي/مستنتج من نص الفرع | قائمة ظاهرة counterSite لمواقع الإسناد Store/Warehouse |
| 1361–1388 | قبول branch كجذر محتمل | counterIsAllowedRoot يقبل store/warehouse فقط؛ الإسناد أولاً، ثم session.site_location_id، ثم branch_location_id فقط إذا كان نوعه داخلياً صالحاً |
| 1408–1467 | تسلسل المسح يقبل نصوص location قديمة | الحالة تتطلب root id ورفاً نهائياً تابعاً مسجلاً؛ النص الخام لا يصنع سياق موقع |
| 1468–1527 | اختيار رف بنص/سياق ملتبس | قائمة رفوف من الأنواع shelf/rack/bin/zone/floor ضمن الجذر المحدد؛ لا تعرض إلا العقد النهائية القابلة للعد؛ empty state واضح |
| 1529–1582 | حارس يمنع تبديل الموقع بعد اختيار رف | التبديل بين الجذور المسندة مسموح؛ يمنع فقط ترك صنف/مسودة غير محفوظة |
| 1583+ | fallback جغرافي غير صحيح | تحميل كل جذور الإسناد وذريتها وإغلاق آمن عند نقص/عدم صلاحية النطاق |

## Phase 3 — الحقول الذكية

- countflow.html:265 و1760–1785: تصنيف الصنف قائمة من count_products.category للأصناف النشطة؛ التصنيف يفلتر نتائج البحث ولا ينشئ قيمة نصية جديدة.
- 1786+: الوحدة الأساسية والبدائل من count_products.units JSONB، للقراءة والاختيار فقط. جدول count_product_units غير موجود؛ لم يُنشأ جدول أو عمود.
- 2051+ و2145+: البحث/المسح للصنف فقط بعد اختيار الجذر والرف؛ مسار unknown item الخاص بـG19C-1 محفوظ.
- 662+: restoreCounterDraft() يمسح branch/rack raw text القديم، ويتحقق من أن الموقع المحفوظ جذر مسند وأن الرف تابع ونهائي؛ المسودة غير الصالحة تُلغى بدلاً من إعادة «خانة» أو نص حر.
- 2703+ و2755+: سجلي يحتفظ بالتجميع حسب الموقع؛ السجلات غير المرتبطة ترتب حسب مسار الموقع.

## REAL-DATA VERIFICATION — SQL الفعلي

**قبل التغيير وفق التشخيص:** count_assignments.location_id=NULL، وsite_location_id=NULL، وRPC أعادت all_locations=true / location_ids=[]، وعدد الأصناف النشطة = 0، ولا يوجد رف تحت Store أو Warehouse.

**بعد الإسناد، أثناء الاختبار (Counter JWT الفعلي):**
- auth.uid() = d85a1474-888d-4e4e-883b-abe245ba7d7a.
- count_get_assignment_scope() أثناء إسناد Store + Warehouse المؤقت: location_ids=[f48e83e1...,07855f8b...], all_locations=false, has_assignments=true.
- Counter قرأ TEST-RACK-A3 تحت Store وTEST-WH-RACK-A3 تحت Warehouse عبر صلاحياته الفعلية.
- INSERT المنتج رُفض: PLATFORM_OWNER_REQUIRED_TO_CREATE_ITEM_MASTER؛ لا bypass.

**SQL-backed count mock (معاملة واحدة تنتهي ROLLBACK):**
- صف Store: id=968182f7-c9e6-4687-9a65-ee5d04539d36, location_id=c342be46-30c2-447f-b226-4816110f3d1b, الموقع TEST-RACK-A3, quantity 24, product_id=NULL, entry_kind=count.
- صف Warehouse: id=2d69378e-a7f1-4acd-8b75-c9d8b6ddd650, location_id=eb8dc8ca-b8d0-40c3-8294-a6a7e63f76ad, الموقع TEST-WH-RACK-A3, quantity 11, product_id=NULL, entry_kind=count.
- الناتج داخل المعاملة: صف واحد/كمية 24 للموقع الأول وصف واحد/كمية 11 للموقع الثاني. هذا يثبت حراسة RLS وارتباط location_id والتجميع؛ لا يثبت بحث صنف معروف أو حفظاً من Browser، لأن product_id=NULL والباركود raw.

**بعد التنظيف — استعلام Counter JWT (النتيجة الفعلية):**
- scope={"location_ids":["f48e83e1-27ff-485b-a903-16a7529c4e60"],"all_locations":false,"has_assignments":true}.
- صف الإسناد الدائم واحد: d8bdfcc7... → f48e83e1... (المتجر/store).
- any_test_location_names=0, any_test_product_names=0, test_session_entries=0.
- active_product_count=0؛ إسناد Warehouse المؤقت = 0.

## THE LEAP — قبل / بعد

| القياس | قبل | بعد الإثبات |
|---|---|---|
| جذر العد | geographic branch / إسناد داخلي فارغ | Store مسند فعلياً؛ كود يدعم عدة جذور Store/Warehouse |
| الرفوف | صفر | رفّان TEST قُرئا تحت جذريهما ثم نُظفا |
| حفظ الموقع | location_id غير متاح في مسار Counter | SQL JWT mock حفظ 24 على رف Store و11 على رف Warehouse مع location_id الصحيح |
| سجل العد | لا دليل على تبديل المواقع | تجميع الصفوف حسب الرف/الموقع داخل نتيجة SQL؛ الكود الحالي يرتب السجلات غير المرتبطة بمسار الموقع |
| الصنف المعروف | 0 منتج نشط | ما زال 0 — بوابة Owner Catalog تمنع إنشاء test Item Master |

## Quality & Delight

| البعد | الدرجة | الدليل | قبل → بعد |
|---|---:|---|---|
| Functional | 3/5 | JWT scope + صفوف count مرتبطة بموقعي TEST + اختبارات المصدر | 1 → 3 |
| Visual / UX | 3/5 | قوائم root/rack/classification، رسالة empty state، تنظيف المسودة؛ لا قبول بصري حي | 2 → 3 |
| Delight | 3/5 | تبديل طبيعي بين المواقع دون حاجز rack-to-rack؛ بحث الصنف المعروف ينتظر كتالوج المالك | 1 → 3 |
| Competitive | 3/5 | نطاق متعدد المواقع وlocation-aware log؛ رحلة item master لم تُثبت بعد | 2 → 3 |

## CI / Browser E2E

- Unit/Source Contracts على HEAD 30fbfe77f970a1497061a7b3464f10715c0f9598: PASS في مسار Counter Quality.
- Type-check وValidate scripts/XLSX وCloudflare allowlisted build وPlaywright discovery: PASS في Quality Gate.
- Playwright Browser E2E لمساري Counter وQuality كان قيد التشغيل عند تسجيل هذا التقرير؛ تُحدّث النتيجة النهائية في Card وCURRENT_STATE بعد إكمال Actions.
- لا جلسة Browser حقيقية لحساب Counter؛ لا يُسمى SQL mock "Browser E2E". قبول الدخول/DOM الفعلي متروك لقائمة CLICK_OK.

## CLICK_OK — 5 خطوات المالك

1. **الدخول وفتح الجلسة:** إسناد Store للحساب والجلسة PASS في SQL؛ ظهور «المتجر» في DOM لم يُشاهد بعد — Owner verifies.
2. **قائمة الرف:** TEST-RACK-A3 ظهر في قراءة المواقع بصلاحية Counter قبل التنظيف — PASS SQL، Browser click pending.
3. **بحث 7290000000017:** BLOCKED — TEST-PROD-1 لم يُنشأ لأن Item Master يتطلب Platform Owner. لا يمكن إعلان PASS للبحث.
4. **الكمية 24 والحفظ:** PASS SQL-backed mock على location_id لرف Store وROLLBACK؛ حفظ TEST-PROD المعروف من الواجهة غير مثبت.
5. **«سجلي» والتبديل إلى المخزن:** PASS source/SQL mock للتجميع حسب الموقع وكتابة الصف الثاني على رف المخزن؛ Browser visual proof غير منفذ، وبيانات Warehouse المؤقتة نُظفت.

**قرار التسليم:** الكود والاختبارات المصدرية وSQL location/save proof نُفذت؛ الإسناد الدائم Store محفوظ؛ TEST data حُذفت. يبقى مسار الصنف المعروف وCLICK_OK الفعلي مع Owner Catalog + Owner Browser session. لا Schema changes؛ لا Admin/Supervisor/Items/Clients/Control/P1/G17 تغييرات.

## Commits — G20-A3-FINAL

- Data/rollback QA: 3a6accca48275b6f30056b365f21ffcd0ce315fc
- Root/rack/draft/switch fix: 42acf55e979fbe00614580d9ae55e6733bdb30b1
- Smart classification/units: 10b1fabf810c2a17c6d1ef9cf51eab072acc3571
- Fallback validation/log sort/state: cc6fa00865ddad7397a7b6423a99c62fd0178390
- Unit contracts update: 74e7232bda3725c95694050cfa76e128c9608c01
- Legacy picker copy: d9baa91e1d718ad2480a601a28a107a6d3e84b2b
- Root validation test: 52574d3925fa3a227dc44f8c651c804e44859a2e
- Final root contract assertion: 30fbfe77f970a1497061a7b3464f10715c0f9598

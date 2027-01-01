# G20-A — تقرير فتح تبويب العد

**التاريخ:** 2027-01-02 · **المستودع:** `papamohammed77-glitch/rawaea-app-countflow` · **الفرع:** `main` فقط  
**Staging:** `rawaea-staging` · `hfzznsiprnwkpayskzhu`  
**Phase 0 commit:** `d67de0ac06081b8936081b73de174b2e80830960`  
**Phase 1 commit:** `ed7240303e2700b984441bc360443ba022f0a7aa`

## 1. الخلاصة

تم تحديد السبب A وإصلاح قفل الحقول دون إزالة fail-closed أو توسيع صلاحيات قاعدة البيانات.  
العداد يستطيع الآن استخدام **فرع العملية نفسه فقط** كجذر fallback عندما يصرّح RPC بنطاق العملية `all_locations=true`، ثم يمسح باركود الرف والصنف ويحفظ أول إدخال.  
لا تغيير في الجداول أو الأعمدة أو سياسات RLS أو Admin/Supervisor.

## 2. Phase 0 — السبب المثبت والمخرجات الحية

هوية العداد: `countflow1@rawaea.com` · member `4b13d8a1-2f12-4d62-ac8a-d94ff524561a` · `counter` · `active`.

**جلسة العملية — نتيجة SQL حرفية**
```json
[{"id":"53f08400-4f28-4b46-b767-ebf04eeeb58d","name":"جرد يناير 2027 فرع السيوف شماعة","status":"planned","branch_location_id":"65457b2a-a5d5-4c41-90fa-358c21aaf2c1","site_location_id":null,"supervisor_member_id":"57168ee9-2af8-4e93-9862-be71aff5923c"}]
```

**إسناد العداد — نتيجة SQL حرفية**
```json
[
 {"session_id":"53f08400-4f28-4b46-b767-ebf04eeeb58d","member_id":"4b13d8a1-2f12-4d62-ac8a-d94ff524561a","location_id":null,"status":"assigned"},
 {"session_id":"53f08400-4f28-4b46-b767-ebf04eeeb58d","member_id":"06f74391-d9ee-4e43-88bd-0fb677e2b08f","location_id":null,"status":"paused"}
]
```

**مواقع أبناء الفرع الجغرافي — نتيجة SQL حرفية**
```json
[]
```

**RPC تحت JWT العداد — نتيجة SQL حرفية**
```json
[{"authenticated_user":"d85a1474-888d-4e4e-883b-abe245ba7d7a","counter_assignment_scope":{"location_ids":[],"all_locations":true,"has_assignments":true}}]
```

القيم الحاسمة: `site_location_id=NULL`، و`count_assignments.location_id=NULL`، و`location_ids=[]`، ولا توجد مواقع داخلية تحت الفرع. الجذر الوحيد الموجود هو `branch` الجغرافي.

**كود القفل:** `countflow.html:621–624` يضع `counterLocationScopeReady` في شرط حفظ وتعطيل كل حقول الفرع/الرف/الصنف والكمية.  
الحالة ليست دالة؛ `counterHasSelectableInternalLocation()` عند `:1316–1319` لا تصبح true إلا مع جذر Store/Warehouse وورقة داخلية قابلة للاختيار. `loadLocations()` عند `:1453–1478` كان يرفض `all_locations=true` قبل تشغيل تسلسل المسح.  
`planned` ليس السبب: `COUNTER_OPEN_SESSION_STATES` عند `:977–979` يسمح بـplanned/active/paused/review، ويمنع completed/cancelled فقط.

**السبب الأساسي:** **A — لا يوجد جذر داخلي محدد في الإسناد؛ فشل الجاهزية يقفل الحقول، وقفل حقل الفرع أثر لاحق وليس السبب الأصلي.**

التقرير التشخيصي الكامل بما فيه قائمة شروط disabled وحالات التمكين محفوظ في `Reports/G20A_PHASE0_DIAGNOSIS.md`.

## 3. Phase 1 — الإصلاح المحدود

في `countflow.html` داخل `loadLocations()`:

- يُقبل fallback فقط إذا كان `has_assignments=true` و`all_locations=true` و`location_ids=[]` و`site_location_id` فارغاً و`branch_location_id` موجوداً.
- يُحمّل الجذر بالـID المأخوذ حصراً من `session.branch_location_id`، ويُرفض إلا إذا كان هو نفسه تماماً ونوعه `branch`.
- لا تُفتح كل فروع المشروع ولا المواقع الشقيقة. بقية الحالات تظل fail-closed.
- يسمح بتشغيل تسلسل الفرع ← باركود الرف ← الصنف حتى عندما لا توجد أوراق داخلية مسجلة. باركود الرف المجهول يحتفظ بسياق الفرع؛ ويظل قبول الإدخال النهائي خاضعاً لـRLS وTriggers الحالية.
- حفظ cache يشمل علم `all_locations`، والاسترجاع غير المتصل لا يقبل fallback إلا إذا تطابق الجذر المخزن مع فرع الجلسة ونوعه.

**قبل:** `all_locations=true` كان يُرفض؛ `counterLocationScopeReady=false`؛ جميع الحقول معطلة.  
**بعد:** فرع الجلسة المحدد يُتاح للعداد، ويستطيع بدء الإدخال دون اختراع موقع داخلي أو تغيير الصلاحيات.

## 4. SQL + Auto-Active + Rollback

الملف القابل لإعادة التشغيل: `tests/QA_G20A_counting_fallback_rollback.sql`.

نُفذ على Staging تحت JWT العداد داخل `BEGIN/ROLLBACK`:
1. تأكد أن الجلسة `planned` وأن RPC يعيد `has_assignments=true / all_locations=true / location_ids=[]`.
2. أثبت أن فرع العملية يقع داخل `session_location_in_scope` وأن إسناد العداد موجود و`location_id=NULL`.
3. أدرج صف count واحداً بالفرع المحدد وباركود رف غير معروف؛ وتأكد من الصف ومعامل الوحدة والكمية الأساسية.
4. Trigger `count_entries_auto_activate_session_after_first_count` يعمل AFTER INSERT عندما `entry_kind='count'`؛ دالته تغيّر `planned → active` فقط.

**نتيجة التنفيذ:** جميع assertions اكتملت دون خطأ؛ بعد الإدراج كانت الجلسة `active`. بعد `ROLLBACK`: `qa_g20a_residual_count_entries=0` وعادت الجلسة إلى `planned`. لم تبق بيانات QA.

## 5. اختبارات الانحدار

- Unit: يغطي شكل scope operation-wide، تطابق جذر الفرع، إبقاء النطاق المقيد، وحالة cache.
- Browser E2E جديد: يفتح العملية، يتأكد من نشاط الحقول، يختار فرع العملية، يمسح رفاً غير مسجل، يحدد صنفاً، يحفظ صف count واحداً، ويتأكد من ظهوره في «سجلي».
- تصحيح عقد Unit قديم يختبر الآن guard الخاص بـcache بعد أن أصبح fallback مشروطاً بتطابق فرع الجلسة، بدلاً من فرض إسناد مباشر لم يعد يمثل التنفيذ.
- **CI SAME HEAD `18c6ccef7bfa336cbf143d34b778deeb00dc8efd`:** Quality #2040 SUCCESS — 410/410 Unit + 97 Browser PASS / 6 SKIP؛ Counter #1281 SUCCESS — 410/410 Unit + 96 Browser PASS / 7 SKIP. E2E G20-A موجود ضمن Browser suites؛ كلا المسارين SUCCESS.
- **بيانات Staging:** عدد أصناف المشروع النشطة تحت Counter JWT = 0؛ لذلك Golden QA الحي اختبر إدخال صنف مجهول `product_id=NULL` مع `raw_barcode`، بينما Browser E2E اختبر اختيار منتج من fixture معزول. لا أضفت صنفاً إلى Catalog خارج نطاق G20-A.

## 6. THE LEAP

**قبل:** عملية مسندة، لكن الحقول مجمدة بسبب `location_id=NULL` وغياب المواقع الداخلية.  
**بعد:** العداد يفتح فرع العملية المحدد، يمسح الرف والصنف، ويحفظ أول إدخال؛ الجلسة تتنشط بعد الإدخال الحقيقي فقط.

## 7. Quality & Delight Gate

| البعد | 1–5 | الدليل | قبل → بعد |
|---|---:|---|---|
| Functional | 4 | SQL Counter JWT + إدخال count + auto-active + rollback residual 0؛ E2E مضاف للمسار. | 2 → 4 |
| Visual / UX | 4 | حقل الفرع يتحرر برسالة سبب واضحة؛ بقية التسلسل يفتح حسب مرحلته. | 2 → 4 |
| Delight | 4 | لا انتظار لتعديل إسناد داخلي عندما تكون العملية مخولة بنطاق الفرع؛ أول إدخال مباشر. | 1 → 4 |
| Competitive | 3 | تسلسل assignment-first عملي؛ لا توجد دراسة مقارنة مستقلة تدعم 4 أو 5. | 2 → 3 |

## 8. CLICK_OK — المالك

1. يفتح العداد العملية المسندة؛ يتأكد أن الحقول نشطة وليست رمادية.
2. يحدد الفرع، ثم يمسح/يكتب الرف، ثم الصنف والكمية، ويحفظ.
3. يفتح «سجلي» ويتأكد من ظهور الإدخال.

**حدود الإغلاق:** قبول Owner المرئي على الجهاز الحقيقي يظل CLICK_OK يدوياً، ولا يُستنتج من SQL أو CI.

# LVE-847 — استعادة دخول CountFlow Admin وإصلاح بوابة RLS والتحقق من مسؤول العد

**الحالة:** إصلاح الكود والسياسات واختبارات CI مكتمل؛ القبول التشغيلي بحساب حقيقي وعملية جرد فعلية ما زال مفتوحاً بسبب خلو بيئة staging من جلسات/إسنادات/أصناف وعدم توافر أسرار الاختبار المحمية.
**التاريخ:** 8 ديسمبر 2026 — Africa/Cairo  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow`  
**الفرع:** `main` فقط  
**قاعدة البيانات:** `rawaea-staging` — Supabase project `hfzznsiprnwkpayskzhu`  
**SHA التطبيق الذي اجتاز الاختبارات النهائية:** `745adfc275a7a94b2d3e5619d9a0812b4f6f8654`  
**Migration المطبقة:** `20261208040333_countflow_account_active_rls_policy_wrapper_v1`

## 1. ملخص تنفيذي وقرار الإغلاق

تم إصلاح سبب 42501 في سياسات RLS السبع دون كشف الدالة العامة ذات معامل UUID أو توسيع GRANT، وأُصلح مسار دخول Admin كي لا يعيد المستخدم إلى صفحة الدخول بعد نجاح المصادقة بسبب فشل تحميل بيانات لاحق. كما تم تغيير تسجيل الخروج في Admin وCounter إلى النطاق المحلي حتى لا يقوم هذان التطبيقان بإبطال جلسات المستخدم على أجهزة أو متصفحات أخرى.

تم تأكيد أن تعطيل الكاميرا وحقول العد في Counter ليس عطلاً عاماً في عناصر الإدخال: قاعدة staging لا تحتوي حالياً على أي جلسة أو إسناد أو صنف. لذلك يظل الحظر الحالي هو السلوك الآمن الصحيح. أضيف نص يشرح الإجراء المطلوب، واختبار E2E يؤكد تعطيل جميع حقول المسح والبحث والكاميرا في غياب الإسناد.

**القرار:** إغلاق إصلاح المصدر وRLS واختبارات الانحدار. لا أصف القبول التشغيلي الكامل بأنه مكتمل؛ ما زال يتطلب حساباً حقيقياً، وعملية نشطة مسندة، وكتالوجاً، وجهازاً فعلياً. كما رُصد انحراف منفصل في تاريخ ملفات migrations يستلزم استعادة 14 مصدراً مفقوداً من مرجع موثوق قبل أي إعادة بناء تاريخية.

## 2. الاستلام والحوكمة

- تمت مراجعة دستور CountFlow `Reports/CONSTITUTION.md`، و`AGENTS.md`، و`USER_FIRST_ENGINEERING_PROTOCOL.md`، و`CURRENT_STATE.md`، والتقارير ذات الصلة LVE-846 وLVE-845 وLVE-839 قبل التنفيذ والتوثيق.
- بقي النطاق محصوراً في عطل Admin/RLS ومسار Counter المرتبط بالإسناد والكاميرا؛ لم يتم استئناف أو تنفيذ مهمة Operations Task Workflow التاريخية، ولم يتم تعديل تطبيقات ERP أو SMART ERP.
- تم التحقق من HEAD قبل كل كتابة على `main`، وتم تحريك الفرع باستخدام expected-SHA compare-and-swap دون force push.
- جرد GitHub للـbranches أعاد فرعاً واحداً فقط: `main`.
- لم تُنشأ سجلات أعمال أو سجلات QA في Supabase. اختبارات SQL كانت قراءات وEXPLAIN فقط، ولم تُنفذ INSERT/UPDATE/DELETE فعلية على بيانات التشغيل أو Storage.
- **لم أترك أي فرع، أي بيانات تجريبية، أي ملفات مؤقتة.**

## 3. تشخيص Admin وسبب الرجوع إلى شاشة الدخول

### 3.1 خلل السياسات — DATABASE VERIFIED

كانت الدالة:

`counting_private.is_countflow_account_active(uuid)`

مقصودة كدالة مساعدة خاصة تقبل معرف مستخدم محدداً؛ ACL الفعلي يمنع `authenticated` و`anon` من تنفيذها. يوجد بديل آمن مرتبط بالمستخدم الحالي:

`counting_private.is_my_countflow_account_active()`

وله EXECUTE لـ`authenticated` فقط، ولا يملكه `anon`.

إلا أن سبع سياسات RLS كانت تستدعي الدالة الأولى مباشرة، ما جعل استعلامات الجلسات والكتالوج وصور الأرفف وStorage تفشل بـ`42501 permission denied for function is_countflow_account_active` قبل أن يمكنها إرجاع البيانات.

### 3.2 السياسات السبع التي تم إصلاحها

1. `public.count_products` — `count_products_read`
2. `public.count_sessions` — `count_sessions_read`
3. `public.count_shelf_images` — `count_shelf_images_insert`
4. `public.count_shelf_images` — `count_shelf_images_read`
5. `storage.objects` — `shelf_images_counter_delete_unregistered_own`
6. `storage.objects` — `shelf_images_counter_read`
7. `storage.objects` — `shelf_images_counter_upload`

### 3.3 الإصلاح المطبق — DATABASE VERIFIED

- طبقت migration واحدة محدودة: `20261208040333_countflow_account_active_rls_policy_wrapper_v1`.
- استخدمت `ALTER POLICY` لقراءة التعريف الفعلي الحالي من `pg_policies`، واستبدال استدعاء helper فقط بالـwrapper الخاص بالمستخدم الحالي. بقيت أسماء السياسات، والجداول، والأوامر، والأدوار، وبقية شروط USING / WITH CHECK كما كانت في تعريفات قاعدة البيانات وقت التطبيق.
- تتضمن migration شروط توقف صريحة إذا لم تكن السياسات السبع موجودة، أو لم يُعثر على الاستدعاء المتوقع، أو لم ينجح الاستبدال، أو لم يكن ACL للـwrapper صحيحاً.
- لم يُمنح EXECUTE للدالة ذات معامل UUID، ولم تتغير صلاحيات schema أو أي GRANT آخر.
- تم تشغيل نسخة dry-run داخل BEGIN/ROLLBACK قبل التطبيق.

### 3.4 تحقق ما بعد التطبيق — DATABASE VERIFIED

- السياسات السبع كلها تستخدم `is_my_countflow_account_active()`.
- لا توجد سياسة في `pg_policies` ما زالت تشير إلى `is_countflow_account_active(` العامة ذات المعامل.
- `authenticated`: wrapper EXECUTE = true؛ generic UUID helper EXECUTE = false.
- `anon`: wrapper EXECUTE = false؛ generic UUID helper EXECUTE = false.
- `authenticated` لديه USAGE على schema `counting_private`.
- ملف التحقق `tests/countflow_account_active_policy_wrapper.sql` شُغّل على قاعدة staging وأعاد صفوف نتائج فارغة مع نجاح DO assertions.
- تم تنفيذ probe بدور `authenticated` مع request JWT subject لمعرف عضو نشط موجود: استعلامات الجلسات والمنتجات وصور الأرفف وStorage لم تعد ترمي 42501؛ ظهرت صفر صفوف، وهو المتوقع مع خلو الجداول.
- تم تنفيذ EXPLAIN لمسارات INSERT في `count_shelf_images` و`storage.objects` وDELETE في Storage للتحقق من إدخال wrapper وشروط RLS في خطة الاستعلام؛ لم يتم تنفيذ أي DML فعلي.

## 4. إصلاح واجهة Admin والدخول

### 4.1 سلوك الدخول — CODE VERIFIED

كان معالج `loginForm` ينفذ `signInWithPassword`، ويضع `state.user` بعد نجاح المصادقة، ثم يستدعي `bootstrap()`. إذا أخفق استعلام لاحق مثل `count_sessions`، كان catch يعرض شاشة الدخول دائماً، فيبدو للمستخدم أن المصادقة فشلت رغم أن الجلسة قد أُنشئت.

تم تعديل catch:
- عند وجود `state.user`: تبقى واجهة التطبيق ظاهرة، وتُعرض رسالة فشل تحميل قابلة للاسترداد.
- عند عدم وجود مستخدم مصادق: تبقى شاشة الدخول وتظهر رسالة المصادقة المعتادة.
- لا يتم تحويل خطأ تحميل بيانات إلى تسجيل خروج أو محو جلسة صحيحة.

أضيف Playwright E2E يحاكي نجاح المصادقة ثم إرجاع `42501` من استعلام الجلسات؛ الاختبار يثبت بقاء `#appView` ظاهراً واختفاء `#loginView`.

### 4.2 تشخيص refresh token — DATABASE VERIFIED / UNKNOWN

سجلات Auth الحية أظهرت:
- حدث `token_revoked` قبل محاولة التجديد.
- عند 8 ديسمبر 2026 الساعة 03:45:02 UTC أعاد endpoint تجديد الرمز `400 Invalid Refresh Token: Refresh Token Not Found` ورمز `refresh_token_not_found`.
- هذا يثبت أن الرمز الذي أُرسل للتجديد لم يعد موجوداً لدى Auth؛ ولا تثبت السجلات وحدها أي تطبيق أو زر نفّذ الإبطال الأول.

تمت مراجعة مواضع تسجيل الخروج في التطبيقين الواقعين ضمن هذا الإصلاح:
- Admin: جميع مواضع `db.auth.signOut()` الثلاثة أصبحت `db.auth.signOut({scope:'local'})`.
- Counter: موضعا `sb.auth.signOut()` أصبحا `sb.auth.signOut({scope:'local'})`.

بهذا لا يطلب هذان التطبيقان إبطال جلسات الحساب على مستوى جميع الأجهزة عند تسجيل الخروج من هذا التطبيق. إذا كانت نسخة المتصفح الحالية تحتفظ بالفعل برمز قديم غير صالح، فقد يلزم استخدام زر «تبديل الحساب / تسجيل الخروج» مرة واحدة داخل التطبيق ثم تسجيل الدخول مجدداً.

**قيد متبقٍ:** `Countflow-supervisor.html` و`countflow-control.html` ما زالا يحتويان مواضع تسجيل خروج بالنطاق الافتراضي. لم أعدلهما لأنهما تطبيقان منفصلان ولهما مسارات عمل موازية. لذلك لا أزعم أن كل تطبيقات CountFlow أصبحت موحدة في سياسة signOut؛ يلزم إغلاق هذه النقطة بتنسيق مهمة مستقلة.

## 5. تشخيص Counter والكاميرا وحقول الجرد

### 5.1 شروط الإتاحة — CODE VERIFIED

في `countflow.html`:
- `updateCounterSaveState()` لا يتيح حقول العد والمسح إلا عند وجود جلسة نشطة، وعضوية فعالة، وجهاز جاهز، وعدم الإيقاف المحلي.
- `cameraStart()` يشترط وجود جلسة `active` وعضو `active`.
- `loadAssignedSessionsForCurrentMember()` يبدأ من الإسنادات ذات الحالة `assigned/active` ثم يحمّل الجلسات المناسبة للمستخدم.
- فتح عملية الجرد يتم باختيار صريح من بطاقات «عمليات اليوم»؛ لا يتم فتح أول جلسة تلقائياً.
- Realtime عند تغيير أو سحب الإسناد يعيد فحص الجلسات المسندة، ويغلق مساحة العمل الحالية احتياطياً إذا لم يعد الإسناد صالحاً، ولا ينتقل إلى عملية أخرى بصمت.

### 5.2 بيانات بيئة staging — DATABASE VERIFIED

آخر قراءة تجميعية أثناء المهمة أظهرت:

| الكيان | العدد |
|---|---:|
| جلسات الجرد `count_sessions` | 0 |
| الإسنادات `count_assignments` | 0 |
| أصناف التكليف `count_products` | 0 |
| أعضاء بحالة active في `count_members` | 7 |
| صور الأرفف `count_shelf_images` | 0 |

السبعة هي سجلات عضوية نشطة في الجدول وليست إثباتاً لهوية حساب المستخدم الحالي أو لوجود إسناد له. الأهم أن قاعدة البيانات لا تحتوي أي إسناد لأي عضو، ولا جلسة ولا صنف تكليف؛ لذا لا توجد عملية عد صالحة يمكن تشغيل الكاميرا أو الحقول داخلها.

### 5.3 تحسين الرسالة والاختبار — CODE VERIFIED

تم تغيير النص الثابت في `#counterNoSessionHint` ليشرح للمستخدم أن فتح عملية نشطة مسندة إليه من «عمليات اليوم» هو ما يتيح حقول العد والكاميرا.

وتم توسيع E2E الخاص بغياب العملية المسندة ليتحقق من:
- بقاء الوجهات الخمس متاحة.
- ظهور سبب عدم وجود عملية.
- تعطيل `#barcode` و`#locationBarcode` و`#findBtn` و`#findLocationBtn` و`#cameraBtn` و`#locationCameraBtn`.
- بقاء زر حفظ العد معطلاً.

لم يتم فتح الكاميرا الفعلية أو طلب صلاحية جهاز حقيقي؛ هذا اختبار عقد واجهة ومحاكاة، وليس قبولاً للعد على جهاز.

## 6. التكامل والمزامنة اللحظية

### 6.1 قاعدة البيانات وRealtime — DATABASE VERIFIED

- كل جداول CountFlow العامة التي تطابق `count_%`: عددها 39، وجميعها مفعّل عليها RLS (39/39). لا يوجد جدول CountFlow ضمن هذا النطاق مع RLS معطل.
- منشور `supabase_realtime` يحتوي 14 جدولاً عاماً، تشمل `count_sessions` و`count_assignments` و`count_members` و`count_devices` و`count_locations` و`count_shelf_images` وغيرها.
- سياسة `realtime.messages` المسماة `countflow_private_topic_read` تقصر SELECT على `authenticated` وتستخدم `counting_private.can_access_countflow_topic(realtime.topic())`. الدالة SECURITY DEFINER ولها EXECUTE لـauthenticated دون anon.
- توجد triggers بث بعد INSERT/UPDATE/DELETE على `count_sessions` و`count_assignments` و`count_members` و`count_devices` و`count_locations` و`count_recount_tasks` وغيرها.
- دالة `public.countflow_broadcast_changes()` تبث تغييرات الجلسات إلى project/session وعضويات المشروع، وتبث تغييرات الإسناد إلى project/member topic. لذلك تحديث الإسناد يصل إلى قناة العضو الخاصة التي يستمع إليها تطبيق Counter.
- `count_shelf_images` ضمن publication، وتطبيق Supervisor يستخدم `postgres_changes` لإعادة تحميل صور الرف عند INSERT ضمن المشروع المحدد.

### 6.2 تكامل التطبيقات — CODE VERIFIED

- Admin يستخدم `CF_Core.watchPostgresChanges` لمتابعة 8 كيانات تشغيلية، مع debounce، ومراجعة دورية كل 30 ثانية وpolling fallback عند تعذر إنشاء القناة.
- Counter يشترك في قناة خاصة `countflow:member:<member.id>` ويستقبل UPDATE/INSERT/DELETE؛ معالج الرسالة يعيد قراءة الإسنادات والجلسات والمواقع والعضوية والجهاز ومهام إعادة العد بحسب الكيان المتغير.
- Supervisor يتابع قناة المشروع/الجلسة الخاصة، ويستمع إلى صور الأرفف عبر Postgres Changes.
- إصلاح RLS الحالي لم يغير publication أو triggers أو تعريفات البث أو سياسة الموضوع الخاص؛ عالج فقط استدعاء helper غير المسموح من سياسات RLS السبع.

### 6.3 الحد المعروف — DATABASE VERIFIED / CODE VERIFIED

`count_products` غير موجود في publication الحالي. بحث Counter يطلب بيانات الأصناف من قاعدة البيانات وقت البحث، لذلك لا يعتمد مسار البحث الحالي على بث جدول المنتجات. أما تحديث قائمة أصناف مفتوحة لحظياً دون إعادة البحث فليس ضمن هذا الإصلاح ولم يتم اختباره كسلوك متطلب؛ يصنف كتحسين محتمل فقط إذا قرر المنتج أن هذا التحديث الفوري مطلوب.

## 7. انحراف مصدر migrations

**الدليل — DATABASE VERIFIED + CODE VERIFIED:** عند مقارنة سجل migrations المطبق في قاعدة staging بمحتويات `database/migrations/` في المستودع، وُجدت 14 migration مطبقة في قاعدة البيانات بلا ملف SQL مطابق في المستودع:

- `20261206001929_countflow_counter_assignment_scope_guard_lve_832`
- `20261206002102_countflow_counter_app_session_read_scope_lve_832`
- `20261206005947_countflow_counter_catalog_and_idempotency_hardening_lve_833`
- `20261206010220_countflow_counter_catalog_and_image_assignment_scope_lve_834`
- `20261206010242_countflow_counter_global_catalog_read_scope_lve_835`
- `20261206010315_countflow_counter_catalog_member_scope_lve_836`
- `20261206010455_countflow_counter_all_locations_requires_operation_root_lve_837`
- `20261206010926_countflow_counter_account_assignment_all_read_gate_lve_838`
- `20261206011927_countflow_private_shelf_image_assignment_security_lve_839`
- `20261206012229_countflow_private_shelf_image_assignment_security_lve_840`
- `20261206013149_countflow_counter_legacy_rootless_assignment_hardening_lve_842`
- `20261207053245_countflow_counter_history_private_media_realtime_lve_837`
- `20261207054247_countflow_completed_counter_product_image_history_lve_843`
- `20261207054359_countflow_completed_counter_product_image_history_lve_843`

لم أُنشئ ملفات SQL تخمينية لهذه migrations، ولم أعد تشغيلها أو أعكسها. يلزم استعادة محتوى كل ملف من commit تاريخي موثوق أو نسخة migration محفوظة ومقارنة checksum/تعريفاتها قبل إضافتها للمستودع. هذا انحراف مصدر/تاريخ يجب إغلاقه قبل تنفيذ تغييرات مستقبلية واسعة على تلك السياسات.

## 8. الملفات التي تغيرت

### Runtime / migration / tests
- `countflow-admin.html` — الاحتفاظ بواجهة Admin بعد نجاح المصادقة وفشل bootstrap، واستخدام signOut محلي في مواضع الخروج الثلاثة.
- `countflow.html` — signOut محلي في موضعي الخروج، وتوضيح شرط العملية النشطة المسندة.
- `database/migrations/20261208040333_countflow_account_active_rls_policy_wrapper_v1.sql` — إصلاح السياسات السبع مع إبقاء helper العام الخاص.
- `tests/countflow_account_active_policy_wrapper.sql` — verifier لا يكتب بيانات.
- `tests/unit/countflow-quality.test.mjs` — عقود RLS والاحتفاظ بجلسة Admin وتسجيل الخروج المحلي وحقول Counter.
- `tests/e2e/smoke.spec.ts` — E2E لمحاكاة فشل استعلام الجلسات بعد نجاح تسجيل الدخول، وإثبات إغلاق حقول Counter دون إسناد.

### الملفات التي لم تتغير
- لم يتم تغيير `Countflow-supervisor.html` أو `countflow-control.html` أو `countflow-core.js` أو Service Worker أو publication أو triggers أو RPCs أو مفاتيح Storage.
- لم يتم تعديل أي ملف في RAWAEA ERP/SMART ERP.

## 9. الاختبارات وCI

**الـSHA النهائي الذي اختُبر عليه الكود:** `745adfc275a7a94b2d3e5619d9a0812b4f6f8654`

### CountFlow quality gate
- Workflow: [47984891988](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/47984891988) — **SUCCESS**.
- Job: `147202822973`.
- Unit/source contracts: **242 passed / 0 failed / 0 skipped**.
- Playwright: **41 passed / 4 skipped**.
- اختبار تطابق Production `build-info.json` مع SHA أحدث main: **PASS**.
- اختبار الدخول الجديد عند 42501 بعد نجاح المصادقة: **PASS**.
- اختبار Counter دون عملية مسندة والحقول/الكاميرا معطلة: **PASS**.
- Deno type-check، فحص scripts وstreamed XLSX، وبناء Pages allowlist: **PASS**.

### CountFlow Counter Quality
- Workflow: [47984892061](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/47984892061) — **SUCCESS**.
- Job: `147202823056`.
- Unit/source contracts: **242 passed / 0 failed / 0 skipped**.
- Playwright: **40 passed**؛ job انتهى SUCCESS.

### حدود الاختبار
- أسرار الدخول المحمية للمالك والمشرف ومسؤول العد غير متاحة في بيئة CI في هذا التشغيل؛ لذلك لم تُنفذ اختبارات الدخول المصادق على الحساب الحقيقي، وتم تخطي الاختبارات المحمية التي تعتمد على تلك الأسرار.
- E2E الإصلاح الجديد يستخدم mock auth/database ولا يثبت تسجيل الدخول الفعلي لحساب Owner.
- لا توجد جلسة أو منتجات أو إسنادات في staging، ولذلك لم يكن اختبار عد حي أو كاميرا على هاتف فعلي ممكناً.
- نجاح Production parity يثبت أن Cloudflare Pages كان يعرض build-info المطابق لآخر main وقت تشغيل CI؛ لا يثبت قبول العمليات التجارية ببيانات حقيقية.

## 10. حالة البيانات والتنظيف

- لا سجلات QA جديدة على قاعدة staging.
- لا Storage objects أو buckets جديدة.
- لم يتم إدراج/تعديل/حذف أي جلسة أو إسناد أو صنف أو عضو أو صورة.
- اختبارات SQL الخاصة بالتحقق من RLS كانت read-only أو EXPLAIN؛ لا QA rows تحتاج إلى حذف.
- اختبارات Playwright تستخدم بيانات mock داخل ذاكرة المتصفح فقط.
- جرد الفروع النهائي وقت كتابة هذا التقرير: `main` فقط.
- **لم أترك أي فرع، أي بيانات تجريبية، أي ملفات مؤقتة.**

## 11. تقييم اليقين والفجوات المتبقية

| المجال | التصنيف | النتيجة |
|---|---|---|
| إصلاح catch في Admin | CODE VERIFIED | مدمج واجتاز Unit وE2E mock |
| signOut المحلي في Admin/Counter | CODE VERIFIED | جميع 5 مواضع ضمن هذين التطبيقين تغيرت |
| السياسات السبع وACL | DATABASE VERIFIED | wrapper يعمل ولا يوجد generic helper direct reference |
| RLS على جداول CountFlow العامة | DATABASE VERIFIED | 39/39 مفعّل |
| Realtime publication / triggers / policy | DATABASE VERIFIED | سلاسل البث والموضوع الخاص متصلة حسب التعريفات الحية |
| عدم وجود جلسات/إسنادات/أصناف | DATABASE VERIFIED | صفر/صفر/صفر |
| عدم وجود بيانات QA تركناها | DATABASE VERIFIED + CODE VERIFIED | لا كتابة بيانات تشغيلية أو QA تمت |
| 14 migration files غير الموجودة | DATABASE VERIFIED + CODE VERIFIED | اختلاف بين سجل DB وملفات Git؛ أصلها التاريخي لم يستعد بعد |
| سبب exact caller لـtoken_revoked | UNKNOWN | Auth logs لا تحدد التطبيق/التبويب الذي استدعى الإبطال |
| دخول مالك حقيقي بعد التغيير | UNKNOWN | لا بيانات اعتماد محمية متاحة للاختبار |
| كاميرا جهاز حقيقي وعد حي | UNKNOWN | لا تكليف أو منتج أو جهاز فعلي متاح |
| بث تعديل الكتالوج إلى شاشة مفتوحة دون إعادة بحث | UNKNOWN / غير مطلوب حالياً | count_products ليس في publication والبحث يستعلم مباشرة عند الطلب |

**الثقة التقنية في إصلاح RLS والكود: مرتفعة ضمن الأدلة المذكورة. اكتمال القبول التشغيلي: غير مكتمل.**

## توصيات المرحلة التالية وتسليم الاستمرارية

### P1 — استعادة مصادر migrations الأربعة عشر المفقودة
- **الحالة المثبتة:** سجل rawaea-staging يحتوي 14 migration بتاريخ 6–7 ديسمبر 2026 لا يقابلها ملف SQL بالاسم/الإصدار داخل `database/migrations/`.
- **المسار:** `database/migrations/`، وسجل Supabase migration ledger.
- **الإجراء:** استرجاع كل مصدر من Git commit أو artifact موثوق؛ فحص SHA/المحتوى ومقارنته بالحالة المطبقة؛ لا تُنشأ نسخة معاد بناؤها من pg_policies على أنها migration أصلية.
- **المخاطر:** تكرار أو تحريف سياسات RLS حساسة إذا أُعيد تخمين المصدر.
- **القبول:** تطابق كامل واحد-لواحد بين CountFlow migrations المطبقة وملفات المستودع، مع دليل مصدر موثوق لكل ملف.
- **الاختبار والتنظيف:** مقارنة كاملة read-only لسجل migrations؛ لا إعادة تطبيق ولا DDL/DML؛ لا QA data.

### P1 — قبول دخول حي بعد إبطال refresh token
- **الحالة المثبتة:** Auth logs سجلت `refresh_token_not_found` بعد `token_revoked`; إصلاح التطبيقين غيّر signOut إلى local scope.
- **المسار:** `countflow-admin.html`، `countflow.html`؛ الحساب الفعلي دون تخزين بيانات اعتماده في التقرير.
- **الإجراء:** من المتصفح المتأثر استخدم «تبديل الحساب / تسجيل الخروج» مرة واحدة لإزالة الجلسة المحلية القديمة، ثم سجل الدخول. افحص Auth logs بعد المحاولة، وتأكد أن لا 42501 يظهر.
- **المخاطر:** قد يبقى localStorage يحمل refresh token غير صالح إلى أن يُنفذ local signOut؛ كما أن تطبيقات أخرى لم تُوحّد بعد على local scope.
- **القبول:** دخول Owner حقيقي، بقاء `#appView` ظاهراً بعد تحميل البيانات، وعدم وجود refresh_token_not_found أو 42501 في المحاولة الجديدة.
- **الاختبار والتنظيف:** اختبار دخول حي دون إنشاء بيانات؛ لا تطلب/تسجل كلمة المرور في التقرير؛ لا تمس جلسات أجهزة أخرى.

### P1 — اختبار عملية Counter فعلية والكاميرا
- **الحالة المثبتة:** `count_sessions=0`, `count_assignments=0`, `count_products=0`; الحقول والكاميرا مغلقة بأمان دون جلسة.
- **المسار:** `countflow-admin.html` لإنشاء/إسناد عملية عبر مسار العمل الرسمي، ثم `countflow.html` للمستخدم المسند.
- **الإجراء:** بعد إدخال بيانات تشغيل معتمدة من المالك، أنشئ عملية حقيقية، اربط أصنافاً ومواقع، أسند عضواً بصلاحية `count.entry.create`، ووافق الجهاز؛ ثم اختبر اختيار العملية، فتح الكاميرا، الحفظ، ومزامنة السجل.
- **المخاطر:** لا تنشئ بيانات مصطنعة على staging لمجرد إظهار الحقول؛ لا تتجاوز حالة الجهاز أو صلاحيات العضو.
- **القبول:** ظهور العملية للمستخدم الصحيح فقط، تفعيل الحقول بعد العملية النشطة والجهاز الجاهز، قراءة باركود فعلي، حفظ Count Entry مرة واحدة، وتحديثه في المشرف/المراقب عبر Realtime.
- **الاختبار والتنظيف:** بيانات تشغيل معتمدة فقط؛ لو استُخدمت QA fixture منفصلة فتكون موسومة QA_ وتزال كل علاقاتها وأصولها بعد التحقق.

### P2 — توحيد خروج Supervisor وControl
- **الحالة المثبتة:** `Countflow-supervisor.html` و`countflow-control.html` لا يزالان يستخدمان signOut بالنطاق الافتراضي في بعض المواضع، بينما Admin وCounter يستخدمان local scope.
- **الإجراء:** في مهمة مستقلة، راجع كل signOut ومسارات تبديل الحساب/إبطال الوصول في التطبيقين، ثم قرر local/global scope حسب حالة أمان الحساب وليس استبدالاً آلياً أعمى.
- **المخاطر:** توجد مشاركة محتملة لمفتاح auth storage الافتراضي بين التطبيقات في origin نفسه؛ تغيير storageKey يتطلب تصميم انتقال جلسات وتوافق PWA.
- **القبول:** تسجيل الخروج من التطبيق لا يبطل جلسات التطبيقات الأخرى على الأجهزة الأخرى دون قصد، مع بقاء إبطال وصول الحساب المعطل فعالاً عبر الخادم.
- **الاختبار والتنظيف:** Unit/E2E متعدد التطبيقات ومتصفحَي اختبار؛ لا إبطال لجلسات حقيقية في QA.

### P2 — قرار متطلب تحديث كتالوج Counter لحظياً
- **الحالة المثبتة:** `count_products` ليس ضمن publication الحالية؛ بحث Counter يستعلم من قاعدة البيانات وقت تنفيذ البحث.
- **الإجراء:** لا تعدّل Realtime publication الآن. أولاً حدد هل مطلوب أن تتغير نتائج قائمة مفتوحة تلقائياً من دون إعادة البحث؛ إن كان نعم، صمم topic ونطاق مشروع/تكليف دقيقاً واختبر أثر RLS والحمل.
- **القبول:** أي تغيير كتالوج ينعكس للمستخدم المصرح له فقط ضمن التكليف الحالي، دون تسرب منتجات بين العملاء أو المشاريع.
- **الاختبار والتنظيف:** اختبار مستخدمين ومشروعين معزولين وقياس حمل/تكرار الأحداث؛ لا بيانات QA دائمة.

### تسليم الاستمرارية — ابدأ من هنا
1. اقرأ هذا القسم أولاً، ثم `CURRENT_STATE.md` وآخر تقرير LVE-847.
2. تحقق من HEAD والفرع عبر GitHub؛ لا تفترض أن SHA المذكور هنا ما زال HEAD بعد أي تحديث توثيقي لاحق.
3. أعد قراءة تعريفات السياسات السبع والدالة والـACL من rawaea-staging قبل أي كتابة، وتأكد أن migration `20261208040333` ما زالت مطبقة وأن الإصلاح لم يتراجع.
4. راجع الملفات الستة المذكورة في قسم التغييرات واختبارات Workflow IDs أعلاه؛ لا تعِد تنفيذ الإصلاح المغلق دون دليل regression جديد.
5. المرحلة المكتملة: إصلاح RLS وAdmin/Counter source وUnit/Playwright CI على SHA `745adfc275a7a94b2d3e5619d9a0812b4f6f8654`.
6. المرحلة التالية التي لم تبدأ: القبول الحي بالحساب والعملية والكاميرا، واستعادة ملفات migrations الأربعة عشر المفقودة من مصادر موثوقة.
7. آخر runtime-tested commit قبل توثيق هذا التقرير: `745adfc275a7a94b2d3e5619d9a0812b4f6f8654` على `main`. Quality Gate وCounter Quality كلاهما SUCCESS؛ أرقام التشغيل موثقة أعلاه.
8. الملفات المعدلة في مرحلة الإصلاح: `countflow-admin.html`, `countflow.html`, `database/migrations/20261208040333_countflow_account_active_rls_policy_wrapper_v1.sql`, `tests/countflow_account_active_policy_wrapper.sql`, `tests/unit/countflow-quality.test.mjs`, `tests/e2e/smoke.spec.ts`. ملفا التوثيق الحاليان يضافان في commit توثيق منفصل.
9. المخلفات المفتوحة: 14 migration source files غير موجودة، signOut scope في Supervisor/Control، والقبول التشغيلي الفعلي. لا بيانات QA أو Storage objects منشأة من هذه المهمة.
10. الفرع الوحيد المثبت قبل commit التقرير: `main`. لم يتم إنشاء فروع أو ملفات مؤقتة أو سجلات QA.

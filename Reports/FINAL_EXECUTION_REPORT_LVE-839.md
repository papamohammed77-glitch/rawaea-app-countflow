# تقرير التنفيذ LVE-839 — مطابقة CountFlow لتطبيقات ERP التشغيلية والتثبيت من المتصفح

**التاريخ:** 8 ديسمبر 2026  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow`  
**الفرع:** `main` فقط  
**المرجع التصميمي:** `papamohammed77-glitch/erp-frontend/companies/company-1` — قراءة فقط  
**SHA التطبيق المنشور والمختبر:** `6ca9638b0a9d3be3246f81c6e9ba79f46f637965`  
**الحالة:** DEPLOYED + CI VERIFIED — Cloudflare Pages وUnit وPlaywright وQuality Gate كلها SUCCESS.

## 1. منهج الهندسة العكسية

تمت قراءة ملفات التطبيقات المرجعية الفعلية بدلاً من افتراض شكل موحد لكل تطبيق:

- [Picker](https://github.com/papamohammed77-glitch/erp-frontend/blob/main/companies/company-1/warehouse/picker.html): تبويبات أفقية/شرائح داخل سير عمل الالتقاط، والتنقل بينها عبر `App.switchTab()`. هي حالات فرعية في شاشة تشغيلية، وليست شريط وجهات التطبيق الرئيسية.
- [POS](https://github.com/papamohammed77-glitch/erp-frontend/blob/main/companies/company-1/sales/pos.html): شريط سفلي ثابت بخمس وجهات تشغيلية؛ كل عنصر أيقونة وعنوان، وتوزيع متساوٍ وتمييز للعنصر الفعّال.
- [Driver](https://github.com/papamohammed77-glitch/erp-frontend/blob/main/companies/company-1/delivery/driver.html): شريط سفلي بعرض الشاشة، عناصر Flex متساوية، أيقونة مع وصف، لون أزرق/سماوي للفعال ورمادي لغير الفعال، مع مساحة آمنة أسفل الشاشة.
- [ERP manifest](https://github.com/papamohammed77-glitch/erp-frontend/blob/main/companies/company-1/manifest.json)، [app shell](https://github.com/papamohammed77-glitch/erp-frontend/blob/main/companies/company-1/app.html)، [SW registration](https://github.com/papamohammed77-glitch/erp-frontend/blob/main/companies/company-1/register-sw.js)، و[Service Worker](https://github.com/papamohammed77-glitch/erp-frontend/blob/main/companies/company-1/sw.js): manifest بنطاق وبدء مناسبين، standalone، أيقونات، وسوم iOS، وتحديث Service Worker مع الاحتفاظ بملفات الواجهة الثابتة دون بيانات الأعمال.

**القرار المستخلص:** CountFlow يحتاج خمس وجهات أساسية متاحة باستمرار، لذلك النمط الأنسب هو Bottom Navigation من POS/Driver، لا شرائح Picker المحلية. أما التثبيت فيجب أن يظل PWA بمدخل تشغيل خاص بـCountFlow، لا أن يعيد استخدام مدخل ERP العام.

## 2. فجوات CountFlow قبل الإصلاح

- الشريط الخماسي موجود وظيفياً، لكن هيئة سطح المكتب كانت شريطاً عائماً مركزياً؛ هذا يخالف سلوك شريط POS/Driver الكامل والثابت.
- ملفات PWA الأساسية كانت موجودة: manifest مستقل يبدأ بـ`countflow.html`، وضع standalone، أيقونات 180/192/512، وربط Service Worker. النقص كان غياب إجراء تثبيت داخل الواجهة ومعالجة Browser Install Prompt و`appinstalled`، وإرشاد iOS.
- لم يكن رأس الصفحة يضيف مساحة safe-area العلوية اللازمة عند التشغيل standalone على أجهزة ذات notch.
- كان من الضروري تحديث cache version بعد تعديل shell لأن Service Worker يحتفظ بـ`countflow.html` ضمن ملفات الواجهة.

## 3. الإصلاحات المنفذة

### أ. التنقل

- شريط ثابت أسفل الشاشة بعرض الصفحة في الهاتف وسطح المكتب.
- خمس وجهات: اليوم، الجرد، السلة، العمليات المكتملة، حسابي.
- أزرار متساوية العرض، أيقونة فوق العنوان، أزرق للوجهة النشطة ورمادي لغير النشطة، دون كبسولة عائمة على سطح المكتب.
- مساحة safe-area أسفل الشاشة، وتحسينات active/focus.
- تم تأكيد أن أزرار الشريط لا تعترض نوافذ SweetAlert2: يتم تعطيل pointer events للشريط طوال Promise الخاص بـ`Swal.fire` ثم إعادتها بعد الإغلاق.
- إضافة `aria-controls` إلى الوجهات، مع تحديث `aria-current` بواسطة الموجّه الموجود أصلاً.
- الشريط يبقى خارج `#counterWorkbench` وداخل مساحة العمل بعد المصادقة؛ لذلك لا يختفي عند العودة إلى Today وإخفاء workbench.

### ب. التثبيت من المتصفح

- إضافة «تثبيت التطبيق» إلى شاشة الدخول وتبويب حسابي.
- عند توفر `beforeinstallprompt`، يستدعي الزر نافذة التثبيت الأصلية للمتصفح.
- عند اكتمال التثبيت، يتعامل التطبيق مع `appinstalled` ويخفي أزرار التثبيت.
- عند عدم دعم الحدث، تظهر تعليمات من قائمة المتصفح؛ وعلى iOS تكون الخطوات من Safari عبر Share ثم Add to Home Screen.
- كشف standalone عبر `display-mode` و`navigator.standalone`.
- إضافة Apple status-bar meta وضبط safe-area top للهيدر.
- تحديث Service Worker إلى `countflow-sw-20261208-3` لإبطال shell المخزّن مع آخر تغييرات صفحة التشغيل.

### ج. المحافظة على سلوك العمل

لم يُعاد بناء Today أو منطق الإسناد أو دورة الجرد. بقيت الواجهات الخمس ومنطق `paintCounterTab()` و`openCounterTab()` كما هي، مع الحفاظ على إيقاف الكاميرا عند مغادرة تبويب الجرد، والسلة، والعمليات المكتملة، والحساب، وشروط العملية النشطة. لم تتغير قاعدة البيانات أو RPC أو RLS أو Edge Functions.

## 4. الاختبارات والتحقق

أُضيفت/عُدلت الاختبارات التالية:

- Unit contract لمظهر شريط التنقل الكامل، Flex المتساوي، اللون النشط، safe-area وARIA.
- Unit contract لزر التثبيت و`beforeinstallprompt` و`appinstalled` وحالة standalone وإرشادات iOS ومكان ظهور زر التثبيت.
- تحديث فحص الفيديو ليقبل سمات `playsinline` و`muted` و`autoplay` بصرف النظر عن ترتيبها.
- E2E للتحقق من عرض الشريط على 390px وعلى 1280px، وتساوي عروض الأزرار، وتحديث التبويب النشط.
- E2E لمحاكاة Browser Install Prompt والتحقق من استدعاء prompt وإخفاء CTA بعد `appinstalled`.
- الاختبارات الوظيفية السابقة لخمس وجهات وتدفق Today بقيت موجودة.

**التحقق المثبت على SHA التطبيق `6ca9638`:**

| البند | النتيجة |
|---|---|
| Cloudflare Pages deployment | SUCCESS |
| Deno Edge Function type-check | SUCCESS |
| Application scripts / streamed XLSX checks | SUCCESS |
| Allowlisted Pages build | SUCCESS |
| CountFlow Counter Quality Unit/source-contract | SUCCESS |
| CountFlow Counter Quality Playwright E2E | SUCCESS — 34 passed / 5 skipped |
| Node quality suite | SUCCESS — 231 passed / 0 failed |
| Quality Gate Playwright production shell | SUCCESS — 35 passed |
| Deno type-check / scripts / XLSX / Pages build | SUCCESS |

روابط التشغيل:
- [CountFlow Counter Quality #67 — SUCCESS](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/47943358452)
- [CountFlow quality gate #826 — SUCCESS](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/47943358509)

**Cloudflare Preview:** https://65519ab2.rawaea-app-countflow.pages.dev/countflow.html

## 5. حدود التحقق

- نجاح البناء والنشر لا يعادل اختبار تثبيت ميداني. لم يتم التثبيت من جهاز Android أو iPhone حقيقي في هذه المرحلة.
- اجتازت اختبارات E2E على CI: Counter 34 PASS / 5 SKIP، وQuality Gate 35 PASS. الاختبارات محاكية داخل Chromium ولا تعادل قبولاً على أجهزة حقيقية.
- المخرج PWA قابل للتثبيت من المتصفح ويعمل في نافذة standalone حيث يدعمه المتصفح. لم يتم إنشاء APK أصلي؛ لا يوجد مشروع Android/Gradle أو توقيع APK ضمن هذا التنفيذ.
- لا تعديل على مشروع ERP المرجعي؛ استُخدم للتحليل فقط.

## 6. الملفات والتغييرات

- `countflow.html`: شكل Bottom Navigation، safe-area، عناصر التثبيت، browser install flow وARIA.
- `countflow-sw.js`: تحديث cache build إلى `countflow-sw-20261208-3`.
- `tests/unit/countflow-quality.test.mjs`: عقود تنقل وتثبيت وحراسة النوافذ ومزامنة نسخة الكاش وتصحيح فحص سمات الفيديو.
- `tests/e2e/smoke.spec.ts`: اختبار الشريط على الهاتف وسطح المكتب، تثبيت PWA، تعطيل/استعادة تفاعل الشريط مع الحوار، والوجهات الخمس وتدفق الجرد.
- `CURRENT_STATE.md`: تحديث نقطة التسليم وسجل المرحلة.

**كوميتات التطبيق المتسلسلة:**
- `76c5dc83367953d31dfdd9d8b5c555eef72e19c8` — إعادة تصميم التنقل وإضافة واجهة تثبيت المتصفح.
- `5ade4cb069842f77b26ef732b32f71c967efd6d0` — Unit/E2E لعقد ERP والتنصيب وإثبات حالة appinstalled.
- `ca9748f94dbcded9c864043cf1e88e9f39197957` — تحديث نسخة Service Worker لإبطال shell القديم.
- `bdf1faea97fcaad4a5ec2c5cf41f84f3a7c15180` — مزامنة assertions الثلاث الخاصة بنسخة الكاش.
- `f841e85a32066b30616be7b7b5caf7fdad330a2e` — محاولة إصلاح تداخل الحوارات مع شريط التنقل.
- `6ca9638b0a9d3be3246f81c6e9ba79f46f637965` — ربط تأكيدات SweetAlert2 مباشرةً بدورة Promise، وتحديث نسخة Service Worker إلى -3؛ CI النهائي على هذا SHA ناجح.

**الحوكمة:** الفرع `main` فقط. لم يتم تعديل `erp-frontend` أو Supabase أو بيانات المستخدمين/الجرد. لا APK ولا ملفات اختبار تشغيلية دائمة.

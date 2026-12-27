# LVE-2026-12-09-TASK1 — إعادة تسمية «السلة» إلى «سجلي» وإخفاء العرض الفردي

**الحالة:** CODE IMPLEMENTED + STATIC CHECKS PASS + UNIT/SOURCE QUALITY STEP PASS؛ Counter Playwright E2E وGlobal Playwright shell check ما زالا قيد التشغيل، لذلك لا أصف بوابة الجودة بأنها مغلقة بعد.
**التاريخ:** 9 ديسمبر 2026 — Africa/Cairo
**Repository:** papamohammed77-glitch/rawaea-app-countflow
**Branch:** main only
**Starting HEAD:** `99e7240a8751365a6a6cf7cd1ab27df593732973`
**Latest code/test HEAD:** `03f72191ecce6590165de81ef44af7d315308971`

## 1. نطاق المهمة
المهمة 1 من 9 هي تنظيف واجهة فقط: تسمية التبويب الثالث «سجلي»، إزالة واجهة الإدخالات الفردية القديمة، وعرض رسالة مؤقتة للمهمة 2. لا بناء للبطاقات المجمعة في هذه المهمة، ولا تغيير لمنطق العد أو قاعدة البيانات.

## 2. التشخيص العكسي قبل التنفيذ
- CODE VERIFIED: كان التبويب الثالث يستخدم `data-tab="history"` واسم «السلة».
- CODE VERIFIED: محتوى التبويب كان يعرض `counterCart` لإدخالات العد الفردية، بالإضافة إلى `historyList` لبطاقات كل إدخال.
- CODE VERIFIED: كان هناك اعتماد UI على `renderCounterCart()` و`renderCounterResults()`، وروابط تحميل إضافي وربط أحداث لعناصر DOM الخاصة بالعرض القديم.
- CODE VERIFIED: أزرار التحكم في الجلسة كانت تشترك في CSS class باسم `counter-cart-actions` رغم أنها لا تمثل سلة؛ تم فصل اسمها إلى `counter-session-actions`.
- CODE VERIFIED: سبق أن أضيفت إلى main Migration أحداث التصحيح وRPC `count_get_counter_my_log` في commit `9a93a9df37eb75433ee8d6a7df7db6d8ceb870d6`، ثم قيد بيانات التصحيح في commit `99e7240a8751365a6a6cf7cd1ab27df593732973`. لم أعد تنفيذ أو تعديل تلك الأعمال.

## 3. التنفيذ
1. تغيير تسمية التبويب الظاهرة إلى «سجلي» مع إبقاء مفتاح التنقل الداخلي `history` كما هو لتجنب تغيير غير مطلوب في نظام التنقل.
2. حذف HTML القديم الذي يعرض `counterCart` و`counterCartItems` و`historyList` وإحصاءاته وأزرار تحميل الإدخالات.
3. استبدال محتوى التبويب برسالة واحدة: «سيتم بناء البطاقات المجمعة في المهمة 2.»
4. حذف قواعد CSS الخاصة بـ `counter-cart*` و`cart-*`. أُعيدت تسمية فئة أزرار التحكم المستقلة إلى `counter-session-actions` مع الاحتفاظ بتنسيقها.
5. إزالة استدعاءات `renderCounterCart()` و`renderCounterResults()` من مسارات الواجهة، وإزالة ربط الأحداث بالأزرار والعناصر التي حُذفت، وإيقاف استدعاء `loadHistory()` عند فتح التبويب.
6. الاحتفاظ بتعريف الدالتين `renderCounterCart()` و`renderCounterResults()` عمداً دون استدعاء، امتثالاً للتعليمات التي تمنع حذف دالة قد تُستخدم في مرحلة لاحقة.
7. تحديث Unit contracts وPlaywright E2E لاستبدال اختبارات عرض الإدخالات الفردية باختبارات تحقق من placeholder وغياب عناصر العرض القديمة.

## 4. بوابة الجودة والأدلة

### فحوص المصدر
- PASS: التبويب يحمل النص «سجلي».
- PASS: placeholder موجود بالنص المطلوب.
- PASS: لا توجد عناصر DOM باسم `counterCart` أو `counterCartItems` أو `historyList` داخل تطبيق العداد.
- PASS: لا توجد نصوص «السلة» أو «سلة العملية الحالية» في `countflow.html`.
- PASS: لا توجد محددات CSS تبدأ بـ `.counter-cart` أو `.cart-`.
- PASS: تعريف `renderCounterCart()` ما زال موجوداً، ولا توجد استدعاءات عرض له أو لـ `renderCounterResults()`.
- PASS: لا توجد handlers مرتبطة بـ `loadMoreCartBtn` أو `loadMoreHistoryBtn` أو `openFullHistoryBtn` أو `syncBtn` المحذوفة.

### Unit / Source / Build
- Quality Gate run #906 — workflow run ID `48371052601`:
  - Deno Edge Function type-check: PASS.
  - Validate application scripts and streamed XLSX import (يتضمن Unit/source contracts): PASS.
  - Cloudflare Pages allowlisted build: PASS.
  - Playwright test discovery and public production shell: IN PROGRESS عند إعداد هذا التقرير.
- Counter Quality run #147 — workflow run ID `48371053168`:
  - Chromium installation: IN PROGRESS.
  - Unit/source contracts: لم تبدأ بعد في هذا المسار عند إعداد التقرير.
  - Counter browser E2E: لم تبدأ بعد.
- محاولة CI السابقة على commit `0adc572c3603d961646edce249929a772074ffef` كشفت عقدي Unit قديمين يطلبان وجود واجهة `counterCart` ونص إجمالي السلة. تم تصحيح العقدين في commit `03f72191ecce6590165de81ef44af7d315308971`. لا أستخدم نتيجة المحاولة السابقة كقبول نهائي.

## 5. الملفات والكوميتات
- `countflow.html` — commit `f8892cbd364f1e45d4e3dc2af76e6974d87c32d1`.
- `tests/unit/countflow-quality.test.mjs` — commit `efd894414809f1fab61666146e0740f4e2d0a42e`، ثم تصحيح العقود القديمة في `03f72191ecce6590165de81ef44af7d315308971`.
- `tests/e2e/smoke.spec.ts` — commit `0adc572c3603d961646edce249929a772074ffef`.
- `Reports/FINAL_EXECUTION_REPORT_LVE-2026-12-09-TASK1.md`.
- `CURRENT_STATE.md`.

## 6. قاعدة البيانات والبيانات التجريبية
- لم أعدل `count_entries`، ولم أضف أو أعدل أو أحذف أي جدول أو Migration أو RPC.
- لم أجرِ أي DML أو أي اتصال كتابة بقاعدة البيانات.
- اختبارات Playwright تستخدم Mock browser state فقط؛ لم أنشئ سجلات QA في `rawaea-staging`.
- لم أترك أي فرع، أي بيانات تجريبية، أي ملفات مؤقتة.

## 7. التقييم الذاتي
1. هل قرأت CURRENT_STATE والدستور وتقارير الاستمرارية الثلاثة ومصادر الكود ذات الصلة؟ نعم.
2. هل التزمت بنطاق التنظيف فقط دون إعادة بناء المنطق؟ نعم.
3. هل تجنبت إنشاء فرع؟ نعم.
4. هل تركت بيانات QA؟ لا؛ لم أنشئ بيانات QA تشغيلية.
5. هل تركت ملفات مؤقتة؟ لا.
6. هل عدلت `count_entries` أو قاعدة البيانات؟ لا.
7. هل تم تحديث Unit وPlaywright tests؟ نعم.
8. هل أُغلقت جميع بوابات الجودة؟ لا؛ نتائج Playwright النهائية ما زالت قيد التشغيل وقت إعداد التقرير، لذلك الإغلاق النهائي OPEN.

## توصيات المرحلة التالية وتسليم الاستمرارية
1. **P0 — إغلاق تحقق المهمة 1:** الحالة المثبتة: فحوص المصدر وUnit/source/build step نجحت، بينما Quality Gate #906 ما زال في Playwright discovery وCounter Quality #147 ما زال في تثبيت Chromium. الخطوة التالية: إعادة قراءة نتيجة run IDs أعلاه؛ إذا انتهيا بنجاح، حدّث هذا التقرير و`CURRENT_STATE.md` إلى COMPLETED. إذا فشلا، أصلح الفشل المرتبط مباشرة بتغيير المهمة فقط ثم أعد التشغيل. القبول: Quality Gate وCounter Quality SUCCESS، وUnit وCounter E2E PASS مع توثيق skipped tests إن وجدت. لا DB ولا بيانات QA.
2. **P0 — المهمة 2: البطاقات المجمعة في «سجلي».** الحالة الحالية: تبويب «سجلي» placeholder فقط. RPC `count_get_counter_my_log(p_session_id,p_device_id)` موجودة في تغيير سابق على main؛ لا تفترض سلامة schema الحية أو ACL دون قراءة migration وحالة تطبيقها. الخطوة التالية: فحص RPC و`unit_breakdown` و`counted_qty` ونطاق العضو، ثم بناء البطاقة المجمعة لكل صنف+موقع/رف. القبول: لا عرض إدخالات فردية، بطاقة واحدة لكل موضع، لا جمع عبر المواقع، وعدم تسرب سجل عضو آخر. الاختبار: E2E لنفس الصنف بموقعين وعضوين منفصلين. لا تعديل DB قبل دليل فجوة.
3. **ابدأ من هنا:** اقرأ هذا التقرير ثم `CURRENT_STATE.md`، تحقق من HEAD على `main`، اقرأ المصدر الحي والعقود ذات الصلة، ثم تأكد أن المهمة 2 لم تُنفذ بالفعل. لا تعِد Migration أحداث التصحيح أو تغييرات append-only السابقة.
4. **حالة التسليم:** تنفيذ المهمة 1 على مستوى المصدر مكتمل؛ إغلاق بوابة E2E/Global Playwright ما زال OPEN وقت التقرير. المهمة 2 لم تبدأ. آخر SHA للكود والاختبارات: `03f72191ecce6590165de81ef44af7d315308971` على `main`. الفروع: `main` فقط. الملفات المعدلة مدرجة أعلاه. لا توجد بيانات أو ملفات مؤقتة متروكة.

## LVE-819 — إصلاح توقف تهيئة Admin وتعطل التنقل بين التبويبات

**التاريخ:** 4 ديسمبر 2026 — Africa/Cairo.  
**الحالة:** CLOSED — CODE + UNIT + E2E + CI + PRODUCTION/MAIN SHA PARITY PASS.  
**آخر SHA للكود والاختبارات المقبول:** `b01c8c643f8703a4fb06818ecc81ead7bdc7ded6`.  
**CI:** Run `47392849566` (#671) — SUCCESS — 11 Playwright passed / 4 skipped; Node 187/187; Deno PASS; Pages build PASS.  
**الأساس:** main قبل الإصلاح `60ded77469e7f67b66a4eabde460ebf6fb289686`.  
**الحادث:** Console أبلغ `Cannot read properties of null (reading 'addEventListener')` عند `countflow-admin:4543`، مع انتشار خطأ التنفيذ إلى نهاية IIFE عند `4844`.

### التشخيص الجنائي — CODE VERIFIED

- السطر 4543 كان يربط `addEventListener` بعنصر `memberCreateGoClients`؛ لم يوجد أي عنصر HTML يحمل هذا الـID.
- السطر 4544 كان يربط `memberCreateGoOperations`؛ ولا يوجد له عنصر HTML أيضاً.
- دالة `openMemberCreateDialog` كانت تحاول إخفاء العنصرين نفسيهما باستخدام `classList.add` عند فتح نافذة المستخدم؛ أي إن العطل الثاني كان سيظهر حتى بعد تجاوز عطل الإقلاع الأول.
- تغيّر تصميم النافذة في مسار Account-first: أصبحت العضوية اختيارية، والحساب المستقل قابلًا للإنشاء مباشرة. أزيلت أزرار المتطلبات القديمة من الـmarkup، لكن بقيت أربعة مراجع JavaScript يتيمة. هذا هو سبب الانحراف بين DOM والـhandlers.
- عند وقوع الاستثناء المتزامن أثناء تنفيذ IIFE يتوقف بقية كود التهيئة قبل ربط معالجات التنقل في نهاية الملف وقبل استدعاء استعادة الجلسة. لذلك لم تكن المشكلة في `activateTab` أو بيانات التبويبات: الصفحة لم تُكمل الإقلاع أساساً.
- CI السابق على نفس المصدر (`47388407434`) سجل Node 186/186 وDeno وPages PASS، لكنه سجّل 8 إخفاقات Playwright بسبب بقاء `#appView` غير ظاهر؛ وهذا يتفق مع توقف استعادة الجلسة قبل إكمال الإقلاع. كما نجحت 3 اختبارات وتخطت 4.

### مجموعة التعديل الجراحية

| الملف | التعديل | الأثر / التراجع |
|---|---|---|
| `countflow-admin.html` | حذف محاولتي إخفاء الزرين غير الموجودين، وحذف مستمعَي الحدث اليتيمين | لا يغير رحلة الحساب المستقل أو ربط التكليف؛ التراجع بإعادة المراجع الأربعة يعيد العطل |
| `tests/unit/countflow-quality.test.mjs` | اختبار يثبت عدم وجود الـIDs المحذوفة، ويستخرج معالجات الإقلاع ويتحقق أن كل هدف لها موجود في HTML | يمنع تكرار انفصال DOM عن event handlers |
| `tests/e2e/smoke.spec.ts` | تعزيز اختبار التنقل بين المجالات الخمسة بالتقاط أي `pageerror` غير معالج وإلزام عدم وجوده | يثبت أن IIFE اكتمل وأن التبويبات تتنقل في جلسة Owner المعزولة |
| `CURRENT_STATE.md` و`Reports/FINAL_EXECUTION_REPORT_LVE-819.md` | تسجيل التحقيق والإصلاح ونتائج CI بعد تحققها | سجل الاستمرارية |

**ما لم يتغير:** لا DDL/DML، لا تعديل RLS/GRANT/RPC، لا نشر Edge، لا تعديل Service Worker، لا تغيير أدوار أو حسابات أو بيانات جرد. لا حاجة لتغيير العقد الخادمي لمعالجة هذا الخلل الأمامي.

### نتائج CI والتحقق بعد الإصلاح

| Run | SHA المختبر | النتيجة | ما أثبته |
|---|---|---|---|
| `47388407434` (#668) | `60ded774` | FAILURE | Node 186/186 وDeno وPages PASS؛ Playwright توقف بسبب خطأ الإقلاع الأصلي ففشل 8 اختبارات في إظهار `#appView` |
| `47391437933` (#669) | `13dfd3f6` | PARTIAL / Playwright FAILURE | Node/Deno/Pages PASS؛ Playwright 10 passed / 1 failed / 4 skipped. اختبار المالك فحص زر إدارة الأدوار بينما تبويب المستخدمين ما زال مخفياً |
| `47392407958` (#670) | `3189d7f3` | PARTIAL / Playwright FAILURE | تم توحيد تهيئة Mock المالك في script واحد؛ بقي الاختبار يفحص زرّاً داخل تبويب غير مفتوح |
| `47392849566` (#671) | `b01c8c64` | **SUCCESS** | جميع مراحل الجودة ناجحة: Node 187/187، Deno، Pages، Playwright 11 passed / 4 skipped |

Run #671 أثبت بالتحديد:
- اختبار `admin five-domain navigation works end to end with an isolated Owner session` نجح؛ فتح المجالات الخمسة والتبويبين الفرعيين دون أي `pageerror` غير معالج.
- اختبار `platform owner bypasses every Admin permission gate and retains all workflow actions` نجح بعد أن صار الاختبار يفتح `#tab-members` قبل فحص أزراره. سبب الإخفاق في #669/#670 كان أن `#openRoleManagementModal` داخل قسم Members المخفي، بينما الاختبار بقي على Overview؛ لم يكن خللاً في صلاحيات المالك أو في التطبيق.
- اختبارات الحساب المستقل ثم ربط الهوية نفسها بتكليف، واختبار المالك بلا عملاء أو مشاريع، واختبار المراقب فقط، وواجهات العمليات، واستيراد CSV بحجم 50,000 صف كلها PASS.
- اختبار الإنتاج `production login shell deployment matches the latest main source commit` نجح؛ سجل workflow أنه يتحقق من Production ضد SHA `b01c8c643f8703a4fb06818ecc81ead7bdc7ded6`، وهو نفس HEAD على `main` وقت CI.

### اختبارات المصدر والتنظيف

- اختبار المصدر الجديد يحظر عودة IDs المحذوفة، ويقارن كل أهداف `addEventListener` الثابتة في كتلة الإقلاع مع IDs الموجودة في HTML.
- إعادة فحص الملف بعد الإصلاح: 51 هدفاً ثابتاً في كامل الملف، منها 31 في كتلة التهيئة؛ عدد الأهداف التي لا تقابل markup = صفر.
- جميع مراجع `memberCreateGoClients` و`memberCreateGoOperations` اختفت، بما فيها مستمعا الحدث ومحاولتا الإخفاء القديمة.
- لا تتطلب المعالجة اختبار كتابة على Supabase؛ لم تُنشأ سجلات QA أو Auth users أو مشاريع أو عضويات أو عمليات جرد، ولم تُنشأ ملفات مؤقتة أو فروع.

### تصنيف الأدلة

- **CODE VERIFIED:** سبب خطأ Console مؤكد في أربع مراجع إلى عنصرين غير موجودين؛ أزيلت المراجع كلها.
- **CODE VERIFIED:** كل أهداف `addEventListener` الثابتة تقابل عناصر HTML موجودة؛ 51/51 على الملف، و31/31 في كتلة الإقلاع.
- **E2E VERIFIED:** تنقل Admin نجح عبر Playwright، مع `pageerror=[]`، ونجح سيناريو المالك بعد دخول تبويب Members قبل فحص عناصره.
- **CI VERIFIED:** Run #671 SUCCESS؛ Node 187/187، Deno PASS، Pages PASS، Playwright 11 PASS / 4 SKIPPED.
- **PRODUCTION VERIFIED:** اختبار SHA parity أكد أن Production يخدم نسخة `main` المختبرة `b01c8c64...`.
- **DATABASE VERIFIED:** لا تغيير في قاعدة البيانات، ولا DDL/DML/RLS/GRANT/RPC، ولا إعادة نشر Edge.
- **UNKNOWN / NOT CLAIMED:** لم يُنفذ تسجيل دخول يدوي بجلسة مالك حقيقية أو Console من متصفح المستخدم الشخصي؛ القبول هنا Production shell + Playwright mock owner + CI، وليس قبول Auth live بحساب فعلي.

### تصريح المخلفات

لم أترك أي فرع، أي بيانات تجريبية، أي ملفات مؤقتة. المستودع الوحيد هو `rawaea-app-countflow` وقاعدة البيانات الوحيدة المستخدمة هي `rawaea-staging`.

## توصيات المرحلة التالية وتسليم الاستمرارية

1. **P0 — إغلاق عطل الإقلاع والتنقل: CLOSED.**  
   **المصدر:** `countflow-admin.html`، كتلة تهيئة الأحداث.  
   **الدليل:** إزالة المراجع اليتيمة، 51/51 أهداف event listener موجودة، وPlaywright navigation PASS مع عدم وجود page errors.  
   **المخاطر المتبقية:** أي Console issue جديد يجب التحقيق فيه حسب نصه الفعلي؛ لا تعِد إدخال عناصر/معالجات شرطية دون عقد markup.  
   **التنظيف:** لا بيانات QA مطلوبة.

2. **P1 — مطابقة الإنتاج: PASS.**  
   **المصدر:** `build-info.json` وفحص Playwright للإنتاج.  
   **الدليل:** Production/Main SHA parity PASS ضد `b01c8c643f8703a4fb06818ecc81ead7bdc7ded6` في Run #671.  
   **الإجراء للمشغل:** تحديث صفحة Admin بتحميل قسري إذا كانت هناك نسخة قديمة مفتوحة من قبل النشر، ثم التأكد من عدم ظهور الخطأ في Console. لا حاجة لمسح بيانات المتصفح أو تغيير Service Worker.

3. **P2 — إبقاء قاعدة البيانات خارج هذا الإصلاح: CLOSED / NO CHANGE.**  
   **الحالة:** سبب المشكلة DOM/JavaScript بحت؛ لا صلة مثبتة بهجرات الحساب أو الصلاحيات أو Edge.  
   **الإجراء:** لا تنفذ أي migration أو GRANT/RPC/Edge deploy لمعالجة هذا الحادث.  
   **القبول:** لا DDL/DML جديد خلال LVE-819.

**تسليم الاستمرارية:** التحقيق والإصلاح واختبارات الانحدار وCI ومطابقة الإنتاج مكتملة. الكود/الاختبارات المثبتة والمختبرة في `b01c8c643f8703a4fb06818ecc81ead7bdc7ded6`؛ Run #671 SUCCESS. آخر تحديث توثيقي لا يغيّر كود التطبيق. `main` هو الفرع الوحيد؛ لا توجد بيانات اختبار أو ملفات مؤقتة أو فروع إضافية. ابدأ أي مهمة لاحقة من HEAD الفعلي و`CURRENT_STATE.md`، ولا تعِد تنفيذ LVE-819.

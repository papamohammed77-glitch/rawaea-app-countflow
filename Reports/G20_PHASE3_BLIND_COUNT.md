# G20 — Phase 3: Blind Count مفروض على مستوى الخادم

**التاريخ:** 2027-01-01  
**المستودع:** papamohammed77-glitch/rawaea-app-countflow · **الفرع:** main فقط  
**قاعدة Staging:** rawaea-staging · hfzznsiprnwkpayskzhu  
**Migration مطبّقة:** 20270101221956_countflow_g20_blind_count_lockdown_v1

## القرار والنتيجة

**PASS — Blind Count أصبح Server-enforced.** أُزيلت واجهة الرصيد المتوقع من تطبيق Counter ومسارات الـRPC التي تكشفه، وسُحبت صلاحية SELECT على جدول count_products من authenticated ثم مُنحت أعمدة بيانات الصنف الآمنة فقط. بقيت جداول المطابقة وسياسات Owner/Supervisor دون توسيع.

## التغييرات

| السطح | التغيير |
|---|---|
| Counter UI | حذف طلب count_get_counter_expected_balance، وتحويل clearCounterExpectedBalance إلى إخفاء/تصفير دائم للوحة الرصيد. |
| Counter Save | إزالة تأكيد الفروق الذي يعتمد على expected quantity؛ لا يتوقف الحفظ بسبب مقارنة بالرصيد الدفتري. |
| RPC | REVOKE EXECUTE من PUBLIC/anon/authenticated/service_role على public.count_get_counter_expected_balance وcounting_private.count_get_counter_expected_balance_impl. |
| Product Data API | REVOKE SELECT على count_products من authenticated ثم GRANT SELECT للأعمدة اللازمة فقط: الهوية، الوصف، base_unit، units، الصورة والحالة والربط. عمود expected_qty غير ممنوح. |
| Owner Export | نقل تصدير قائمة الأصناف إلى count_owner_export_project_catalog_page؛ الواجهة العامة SECURITY INVOKER، والمنفذ الداخلي SECURITY DEFINER مع auth.uid() وcounting_private.is_platform_owner() وفحص المشروع وحد أقصى 500 صف/طلب. |
| Admin UI | استبدال SELECT * بعرض أعمدة صريح آمن، وتحويل CSV الخاص بالتكليف إلى Owner-only RPC مع pagination. التعديل محصور في الحفاظ على تصدير المالك بعد حجب العمود. |

## تحقق Staging بعد التطبيق

| الاختبار | النتيجة |
|---|---|
| authenticated SELECT على count_products table-level | FALSE |
| authenticated SELECT على count_products.expected_qty | FALSE |
| authenticated SELECT على count_products.id وunits | TRUE |
| authenticated EXECUTE على public.count_get_counter_expected_balance | FALSE |
| authenticated EXECUTE على counting_private.count_get_counter_expected_balance_impl | FALSE |
| authenticated EXECUTE على Owner export wrapper | TRUE |
| Owner export implementation | SECURITY DEFINER + Owner gate |
| Public Owner export wrapper | SECURITY INVOKER |
| count_expected_balances RLS | محفوظ؛ Owner/Supervisor فقط كما كان |
| عدد المنتجات في Staging ذات expected_qty غير NULL | 0؛ لذلك لم ندّع قراءة رصيد حقيقي من عينة Staging |

جميع الدوال الجديدة/المعدلة تستخدم search_path فارغاً. لم تُنشأ جداول أو أعمدة، ولم تتغير سياسات RLS على count_expected_balances.

## Golden QA

الملف: tests/QA_G20_blind_count_rollback.sql

نفذ الاختبار على Staging ضمن BEGIN/ROLLBACK وبـJWT العداد والمالك:
1. أنشأ منتج QA ورصيداً متوقعاً مرتبطاً بالجلسة/الفرع داخل المعاملة.
2. تحقق أن العداد يقرأ بيانات المنتج الآمنة من نطاقه المصرّح.
3. تحقق أن SELECT على expected_qty مرفوض بصلاحية العمود.
4. تحقق أن count_expected_balances لا يعيد صفاً للعداد بفعل RLS.
5. تحقق أن RPC المتوقع العام والخاص غير قابلين للتنفيذ للعداد.
6. تحقق أن محاولة العداد استدعاء Owner export ترفض بـPLATFORM_OWNER_REQUIRED.
7. بدّل الهوية إلى platform owner وتحقق أن التصدير يعيد expected_qty=42.
8. نفذ ROLLBACK.

**Residual rows بعد التنفيذ:** count_products=0، count_expected_balances=0، count_entries=0.

ملف التحقق read-only: tests/countflow_counter_expected_balance_rpc_acl.sql. يغطي ACLs، search_path، security invoker/definer وسياسة RLS.

## الاختبارات والتوافق

- Unit/Source tests استبدلت عقد «الرصيد المتوقع للعداد» بعقد G20 Blind Count، مع إبقاء مصدر الوحدات المسجلة من count_products.base_unit وunits JSONB.
- Counter E2E يغطي وحدة بديلة + حفظ مسودة + تعليق/استئناف محلي مع إخفاء الرصيد وعدم استدعاء RPC.
- اختبارات الكاميرا القديمة عُدلت لتراعي فتح الكاميرا تلقائياً بعد اختيار الرف، بدلاً من الضغط مرة ثانية وإغلاقها.
- أعيد تشغيل CI على commit هذه المرحلة؛ لا يُعلن PASS قبل نتيجة GitHub Actions الفعلية.
- اختبارات Phase 2 السابقة كانت قد فشلت في 3 Browser E2E: اختباران ضغطا زر الكاميرا بعد الفتح التلقائي، والاختبار الجديد كان يستدعي تنبيه فرق الكمية القديم. تحديثات الاختبار الحالية تعالج السببين؛ قبول Phase 2 النهائي يتطلب CI ناجحاً الآن.

## ما لم يتغير

- لا تعديل على مسارات Supervisor أو Control.
- لا تغيير في قاعدة count_expected_balances أو سياسات Owner/Supervisor.
- لا تعديل على هيكل count_products أو count_sessions.
- لا تغيير في قائمة وحدات الصنف أو التحويلات أو صلاحيات كتابة الكتالوج.
- DEFERRED_ITEMS لم يتغير.
- لم تُستخدم بيانات إنتاج أو QA دائمة.

## Phase 3 — Quality & Delight Gate

| البعد | الدرجة | الدليل | قبل → بعد |
|---|---:|---|---|
| Functional | 4/5 | RPC denial + عمود expected_qty محجوب + Counter RLS + Owner export QA ناجح داخل rollback. | حماية واجهة فقط → حماية DB/API. |
| Visual / UX | 4/5 | لا يرى العداد لوحة الرصيد ولا يمر بتنبيه اختلاف مبني على الرصيد المتوقع. | blind UI غير مكتمل → عدّ أعمى متسق. |
| Delight | 4/5 | إزالة مقارنة تربك العداد وتحافظ على تدفق المسح والحفظ. | تنبيه دفتر أثناء العد → تركيز على الكمية المعدودة. |
| Competitive | 3/5 · 🔴 DEFERRED | لم يُقَس أثر blind count على مستخدم فعلي مقارنة بمنصات أخرى. | لا ادعاء تفوق دون دراسة ميدانية. |

**حد القبول:** نتائج Unit/Browser CI على commit هذه المرحلة، ثم Owner CLICK_OK اليدوي. لا تُعد الاختبارات الآلية قبولاً بصرياً على جهاز فعلي.

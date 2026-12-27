# G9 — تقرير تنفيذ وتحقق تعديل العملية (6 تبويبات + فتح آمن)

**التاريخ:** 24 ديسمبر 2026  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` — `main` فقط  
**رأس الكود والاختبارات المثبت:** `5e4d74999ba44012110435e7488941d3ff3fc9a4`  
**Admin source blob:** `0a47f7a1bb6c3d9fb508b659b60add6bc410f1e6` — 6666 سطراً.  
**نطاق G9:** صفحة النظام الأم `إدارة العمليات → تعديل العملية` فقط؛ لا تغيير في Supervisor أو Counter أو Control.

## 1. النتيجة

- تم إنشاء الأقسام الفرعية الستة بالترتيب المعتمد، مع بقاء الرأس والبيانات الأساسية والمشرف وقائمة العدادات الموحدة خارجها.
- تم الحفاظ على معرّفات العناصر القديمة ونداءات RPC الحالية؛ الإضافة عرضية في DOM وطبقة الإيضاح/التوجيه.
- تم علاج عدم تطابق واجهة تدوير العدادات مع عقد RPC القائم: المشرف المسند يستطيع Pause/Replace للعملية المسندة إليه، دون منحه Add Counter أو ربط فريق.
- **18/18** مجموعة حقول بقيت مربوطة بمساراتها الحالية؛ لا حقل تحرير غير مربوط.
- **8/8** أسباب الجمود جرى التعامل معها: سبب واحد بتصحيح إتاحة إجراء يدعمه الخادم، وسبعة بتوضيح القيود المقصودة مع إبقائها دون تخفيف.
- **Deferred RPC/DB debts: 0** ضمن الأسباب الثمانية؛ لم تكن هناك حاجة إلى تغيير خادم لتطبيق G9.

## 2. خريطة التبويبات النهائية

| الموضع | المعرف / القسم | المصدر الحالي |
|---|---|---|
| خارج التبويبات | الرأس + زر التعديل + بيانات العملية | `countflow-admin.html:881–896` |
| خارج التبويبات | المشرف وقائمة العدادات الموحدة وإضافة/تدوير/ربط الفرق | `countflow-admin.html:897–916` |
| شريط التبويبات | `#operationEditSubtabs` | `countflow-admin.html:917–924` |
| 1 — مؤشرات العملية | `#operationEditSubtabPanelKpi` | `countflow-admin.html:925–929` |
| 2 — إدارة دورة الجلسة | `#operationEditSubtabPanelWorkflow` | `countflow-admin.html:930` |
| 3 — استيراد جدول الأصناف | `#operationEditSubtabPanelImport` | `countflow-admin.html:930–936` |
| 4 — ملخص التسوية + التصدير | `#operationEditSubtabPanelReconciliation` | `countflow-admin.html:937–940` |
| 5 — إعدادات تنفيذ الجرد المتقدمة | `#operationEditSubtabPanelAdvanced` | `countflow-admin.html:941–954` |
| 6 — إجراء حساس (حذف العملية) | `#operationEditSubtabPanelDanger` | `countflow-admin.html:955–960` |

- التبويب الافتراضي: **1 — مؤشرات العملية** عند فتح الصفحة.
- أضيفت `role=tablist/tab/tabpanel` و`aria-controls/aria-labelledby`، مع `Left/Right/Home/End` ودعم اتجاه RTL.
- التبويبات غير المتاحة للحساب أو حالة العملية تُعطّل مع سبب مفهوم؛ لا تُعرض عناصر محظورة كأنها قابلة للتنفيذ.

## 3. أسباب الجمود الثمانية — نتيجة التنفيذ

| # | السبب | ما تم | الحالة |
|---:|---|---|---|
| 1 | وضع القراءة افتراضي | أبقينا القراءة الافتراضية؛ زر «تعديل» صار أوضح، ورسالة الوصول تشرح متى يمكن فتح وضع التعديل. | تم — UI clarity |
| 2 | البيانات الأساسية للمالك فقط | بقي الاسم والتعليمات Owner-only؛ أضيف توضيح بجوار الحقول عند تعطيلها. | تم — gate preserved |
| 3 | البنية والتواريخ والإعدادات قبل بدء العملية فقط | بقيت Owner + planned؛ تظهر علة القفل في التلميح ولا يُستدعى حفظ لهذه الحقول بعد بدء العملية. | تم — gate preserved |
| 4 | assignmentOnly لغير المالك | بقيت قيود الدور؛ أضيفت رسالة تشرح أن إدارة الإسناد لا تمنح تحرير البيانات الأساسية أو الاستيراد/التصدير/الحذف. | تم — gate preserved |
| 5 | الإضافة وربط الفرق تتطلب صلاحيات الإدارة | بقي Add Counter وربط الفرق تحت `team.manage + operation.manage`؛ أفعال التدوير فقط اتبعت عقد RPC المنفصل. | تم — gate preserved |
| 6 | الفرع بلا مواقع فرعية | لم ننشئ موقعاً وهمياً؛ النص يوضح أن النطاق يصبح كامل الفرع عندما لا توجد مواقع فرعية معرفة. | تم — clarified |
| 7 | زر التعديل لعملية مغلقة | أخفي زر الدخول إلى وضع التعديل عندما تكون الحالة خارج `planned/active/paused/review` مع رسالة أن العملية مغلقة. | تم — UI fix |
| 8 | UI يمنع تدوير العداد رغم سماح RPC | سمحنا للمشرف المسند فقط بفتح إجراءات Pause/Replace القائمة. إضافة عداد وربط فريق ما زالا ممنوعين دون الصلاحيات الأصلية. | تم — UI/RPC alignment |

### التفريق الحاسم بين إجراءات الفريق

- **Add Counter:** لا يزال يستخدم `count_assign_member_to_session` ويشترط `team.manage` و`operation.manage`.
- **Pause / Resume / Replace:** يستخدم `count_rotate_session_member` الموجود؛ يسمح للمشرف المسند إلى نفس العملية وفق `is_assigned_session_supervisor(session)`.
- **Team link/unlink:** لم يتغير عقد `count_team_assign_to_session` و`count_team_unassign_from_session`.
- **Supervisor assignment:** لم يتغير `count_set_session_supervisor`.
- الحقول الأساسية والحساسة لم تُفتح للمشرف.

## 4. الملفات والتغييرات

| الملف | التغيير |
|---|---|
| `countflow-admin.html` | ستة tabpanels + ARIA + لوحة مفاتيح + رسائل تفسير القيود + محاذاة إتاحة التدوير للمشرف المسند. التبويبات: 917–960؛ helpers: 4013–4110؛ فتح الصفحة وتفسير الوصول: 4223–4353؛ binding: 6494. |
| `tests/unit/countflow-quality.test.mjs` | عقدان جديدان لـG9: بنية/ترتيب التبويبات والحفاظ على IDs؛ وتطابق صلاحيات التدوير دون فتح الإضافة أو التحرير الأساسي. 5957–6003. |
| `tests/e2e/smoke.spec.ts` | اختبار تبويبات Owner والتنقل؛ اختبار مشرف مسند بلا صلاحيات إدارة الفريق/العملية؛ تحديث فحوص Workflow وImport لتنتقل إلى التبويب قبل فحص محتواه. اختبار المشرف: 4449–4520. |
| `Reports/TASK_G9_PHASE0_VERIFICATION.md` | نتائج التحقيق الجنائي وخرائط الحقول/الأسباب الثمانية. |
| `Reports/TASK_G9_OPERATIONS_SUBTABS_REPORT.md` | هذا التقرير. |

**عقود RPC/DB المحفوظة دون تعديل:**  
`count_update_operation_v1`, `count_update_operation_settings_v1`, `count_set_session_supervisor`, `count_team_assign_to_session`, `count_team_unassign_from_session`, `count_assign_member_to_session`, `count_remove_member_from_session`, `count_rotate_session_member`.

## 5. الاختبارات وCI

رأسا الاختبار: `5e4d74999ba44012110435e7488941d3ff3fc9a4`.

| البوابة | Run ID | Unit/Source | Browser E2E | النتيجة |
|---|---:|---:|---:|---|
| CountFlow Counter Quality | `51650115703` | 342 PASS / 0 FAIL / 0 SKIP | 63 PASS / 6 SKIP | **SUCCESS** |
| CountFlow quality gate | `51650115731` | 342 PASS / 0 FAIL / 0 SKIP | 63 PASS / 5 SKIP / 1 Flaky (نجح في Retry) | **SUCCESS** |

روابط التشغيل:
- [CountFlow Counter Quality #51650115703](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/51650115703)
- [CountFlow quality gate #51650115731](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/51650115731)

**السيناريو الجديد للمشرف:** نجح في البوابتين؛ العضوية التجريبية بلا `team.manage` أو `operation.manage` استطاعت تبديل العداد وإيقافه من خلال RPC التدوير، بينما بقيت إضافة العداد وربط الفرق والبيانات الأساسية غير متاحة. هذا Browser E2E بمحاكاة دور/قاعدة البيانات، وليس دخولاً حقيقياً بحساب مشرف إنتاجي.

**ملاحظة Flaky:** في Quality Gate تعثر اختبار سابق غير متعلق بـG9 (`Counter local unit totals`) في محاولته الأولى على انتظار حقل `#location`، ثم نجح في Retry؛ أكمل الـWorkflow بنجاح. لم نغيّر تطبيق العداد أو ذلك الاختبار لأنه خارج نطاق G9.

## 6. حدود التحقق وQA

- **Golden QA: NOT RUN.** لم يُنشأ أي `QA_G9_` في Supabase.
- لم تُحذف أو تُعدّل أي بيانات `QA_P3` أو `QA_G8`.
- لا DDL/DML/Migration/RLS/GRANT/RPC change، ولا كتابة Auth أو Storage.
- لم يُنفّذ Owner CLICK_OK يدوي بحساب حي.
- لم يُثبت دخول حقيقي بحساب Supervisor؛ سيناريو صلاحيات المشرف في Playwright mock-based.
- لا يُغلق G9 هذه الحدود ولا يدّعي اكتمال قبول الإنتاج.
- **G8 remains PARTIAL — G9 does not close G8.**

## 7. ملاحظة استعادة سلامة Git

أثناء نشر تقرير Phase 0 الأول، أُنشئت شجرة commit دون تمرير شجرة الأساس؛ نتج عن ذلك commit `c7621bf4` يحمل التقرير وحده في شجرته. أوقفنا أي تنفيذ لاحق، ثم أُعيد إنشاء شجرة كاملة من الأب `02d5ee67` ونُشرت في commit الاستعادة `3cd6a235`. تحققنا بعدها من عودة `countflow-admin.html` و`CURRENT_STATE.md` وملفات Workflow والتقرير. لا يوجد حذف متبقٍ في رأس `main` الحالي؛ سجل commits يحتفظ بالمحاولة والاستعادة للتدقيق.

## 8. الخلاصة والخطوة التالية

**G9 implementation + automated CI = PASS.** الأسباب الثمانية عولجت على مستوى العرض أو محاذاة الواجهة مع RPC القائم؛ صفر حقل غير مربوط، وصفر تعديل أمني/قاعدة بيانات. الخطوة التالية هي مراجعة المالك البصرية للتبويبات الستة في النظام الأم، مع إبقاء Golden QA وG8 في حالتهما المعلنة.

---

## توصيات المرحلة التالية وتسليم الاستمرارية

1. اطلب Owner CLICK_OK بصرياً على صفحة تعديل العملية: الرأس والبيانات الأساسية والمشرف والعدادون خارج التبويبات؛ الأقسام الستة بالترتيب؛ التبويب الأول افتراضي.
2. راجع بحساب Owner حقيقي: تعديل بيانات عملية `planned`، ثم تحقق من أن العناصر الحساسة لا تظهر إلا وفق قواعدها. لا تستخدم عملية حية للتجربة.
3. راجع بحساب Supervisor فعلي مرتبط بالعملية: Pause/Replace فقط؛ Add Counter وربط الفريق والحقول الأساسية يجب أن تبقى محجوبة. لا تعتبر mock E2E بديلاً عن هذا الدخول.
4. لا تبدأ Golden QA أو تغيّر `QA_P3/QA_G8` دون تكليف منفصل وصريح.
5. G8 يبقى **PARTIAL** حتى استكمال قبول G8 المستقل؛ لا تربط إغلاق G8 بإغلاق G9.

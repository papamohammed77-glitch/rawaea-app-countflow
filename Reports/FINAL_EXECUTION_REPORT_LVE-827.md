# تقرير التنفيذ — LVE-827
## إصلاح سلامة حفظ صلاحيات الدور عند استخدام البحث

**التاريخ:** 5 ديسمبر 2026 — Africa/Cairo  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` — `main` فقط  
**قاعدة البيانات:** `rawaea-staging` — قراءة فقط؛ لم تحدث أي كتابة.  
**الحالة:** Phase 1 diagnosis completed; Phase 2 source and regression coverage committed; CI and production parity pending.

## 1. السبب الجذري

في محرر الدور، يعيد البحث رسم عناصر HTML المطابقة فقط، بينما تحتفظ `state.roleEditorPermissions` بكامل الاختيارات. كان معالج Submit يجمع الصلاحيات من عناصر checkbox الظاهرة في DOM، وبالتالي فإن الحفظ أثناء بقاء مرشح البحث نشطاً يرسل مجموعة جزئية ويمحو صلاحيات مختارة لا تظهر في المرشح الحالي.

## 2. الإصلاح البرمجي

- غُيّر مصدر الصلاحيات المرسلة إلى RPC ليكون `state.roleEditorPermissions`، ثم رُتبت الرموز بـ`sort()` لضمان طلب ثابت.
- بقيت checkboxes مجرد واجهة عرض/تحكم؛ لم تعد مصدراً للحقيقة عند Submit.
- بقيت جميع فحوص اعتماديات التطبيقات والتأكيد للصلاحيات الحساسة كما هي.
- لم يتغير عقد `count_update_system_role_permissions` أو `count_update_custom_project_role` أو قاعدة البيانات أو RLS أو ACL.
- لا يمكن للمستخدم العادي استدعاء تحرير الأدوار النظامية؛ لم يتغير Owner guard أو scope validation.

## 3. اختبارات الانحدار

- تم تعديل Playwright role E2E ليختار `team.read` أثناء البحث عن الفريق، ثم يحوّل المرشح إلى العمليات ويسحب `operation.read`، ويحفظ بينما البحث لا يزال نشطاً.
- يقارن الاختبار مجموعة المنح المحاكية النهائية مع الصلاحيات المقصودة؛ يجب أن تبقى `app.counter.access` و`count.entry.create` و`team.read` وأن تُسحب `operation.read` فقط.
- أضيف Unit contract يمنع عودة استخراج `input:checked` من DOM، ويشترط استخدام المجموعة الكاملة `state.roleEditorPermissions`.
- يواصل E2E التحقق من أن تبويب المستخدمين لا يحتوي محرر الأدوار، وأن الدور `client_admin` لا يدخل قائمة أدوار المشروع، وأن تحرير custom roles منفصل.

## 4. حالة التحقق

- **CODE VERIFIED:** تعديل معالج Submit واختباراته committed.
- **UNIT/E2E:** أضيفت تغطية regression؛ نتيجة التشغيل الفعلية ما زالت تنتظر CI.
- **CI:** PENDING على commit المصدر.
- **Production parity:** PENDING.
- **DATABASE VERIFIED:** لم تُنفذ أي كتابة؛ تبقى قيم الأدوار الحية على حالها.
- **Owner live acceptance:** OPEN؛ لم نغير صلاحيات مستخدم حقيقي.
  
## 5. البيانات والحوكمة

- لا migrations، لا DDL/DML، ولا تغيير RLS/GRANT/RPC/Edge.
- لم ننشئ حساباً أو دوراً أو عضوية أو عميل QA.
- لا فرع جديد ولا ملف مؤقت.
- لم نغير القيم الحية لأدوار counter/supervisor/auditor؛ توجد حسابات مرتبطة بها، وتغييرها كاختبار قد يؤثر على دخول المستخدمين.

**Files changed:** `countflow-admin.html`, `tests/e2e/smoke.spec.ts`, `tests/unit/countflow-quality.test.mjs`, `CURRENT_STATE.md`, `Reports/FINAL_EXECUTION_REPORT_LVE-827.md`.

## 6. التسليم

- Phase 1 — diagnosis and read-only DB/source review: **COMPLETED**.
- Phase 2 — source fix + Unit/Playwright regression: **COMPLETED IN SOURCE; CI PENDING**.
- Phase 3 — CI, production parity, final verification: **NOT STARTED**.
- Current main SHA will be recorded after the source commit is created.
- لم أترك أي فرع، أي بيانات تجريبية، أي ملفات مؤقتة.

## توصيات المرحلة التالية وتسليم الاستمرارية

1. **P1 / CI:** تحقق من Node Unit وDeno وPages build وPlaywright على SHA الجديد. القبول: لا فشل، والاختبار المعدل محفوظ بالصلاحيات الكاملة رغم بقاء المرشح.
2. **P1 / production parity:** تحقق من أن Cloudflare Pages Production يطابق SHA المصدر بعد نجاح CI؛ لا تعلن النشر من حالة build فقط.
3. **P2 / Owner acceptance:** قبول بصري بحساب Owner دون ترك تغيير دائم؛ إن جرى لمس دور حي فيجب حفظ القيم الأصلية واستعادتها والتحقق منها فوراً. لا يوجد هذا الإثبات حالياً.
4. **P2 / active browser sessions:** لم يثبت بعد إبطال واجهة مستخدم مفتوحة في نفس اللحظة عند تغير الدور؛ إعادة تقييم الجلسات القائمة موضوع مستقل، ولا يبرر تغيير Schema قبل تصميم واختبار آمن.
5. **ابدأ من هنا:** اقرأ هذا التقرير وCURRENT_STATE، تحقق من HEAD على main ونتيجة CI، أعد قراءة معالج Submit واختبار role E2E، ولا تكرر إصلاح البحث بعد نجاح regression.

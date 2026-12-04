# تقرير التنفيذ — LVE-827
## إصلاح سلامة حفظ صلاحيات الدور عند استخدام البحث

**التاريخ:** 5 ديسمبر 2026 — Africa/Cairo  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` — `main` فقط  
**قاعدة البيانات:** `rawaea-staging` — قراءة فقط؛ لم تحدث أي كتابة.  
**الحالة:** إصلاح المصدر مكتمل؛ تصحيح توقع E2E بعد أول تشغيل CI؛ إعادة التشغيل معلقة.

## 1. السبب الجذري المثبت

في محرر الدور، يعيد البحث رسم عناصر HTML المطابقة فقط، بينما تحتفظ `state.roleEditorPermissions` بكامل الاختيارات. كان معالج Submit يجمع الصلاحيات من عناصر checkbox الظاهرة في DOM، وبالتالي فإن الحفظ أثناء بقاء مرشح البحث نشطاً يرسل مجموعة جزئية ويمحو صلاحيات مختارة لا تظهر في المرشح الحالي.

## 2. الإصلاح البرمجي

- غُيّر مصدر الصلاحيات المرسلة إلى RPC ليكون `state.roleEditorPermissions`، ثم رُتبت الرموز بـ`sort()` لضمان طلب ثابت.
- بقيت checkboxes مجرد واجهة عرض/تحكم؛ لم تعد مصدراً للحقيقة عند Submit.
- بقيت جميع فحوص اعتماديات التطبيقات والتأكيد للصلاحيات الحساسة كما هي.
- لم يتغير عقد `count_update_system_role_permissions` أو `count_update_custom_project_role` أو قاعدة البيانات أو RLS أو ACL.
- لم يتغير Owner guard أو scope validation.

## 3. تغطية الانحدار

- Playwright E2E يختار `team.read` أثناء البحث عن الفريق، ثم يغيّر المرشح إلى العمليات ويسحب `operation.read`، ويحفظ بينما البحث لا يزال نشطاً.
- المتوقع بعد الحفظ: بقاء `app.counter.access` و`count.entry.create` و`team.read`، وسحب `operation.read` فقط.
- Unit contract يمنع عودة استخراج `input:checked` من DOM ويشترط استخدام المجموعة الكاملة `state.roleEditorPermissions`.
- تم تصحيح assertion في E2E ليطابق النص الفعلي للصلاحية في الدليل: `عرض العمليات`، بعد أن كشف CI اختلاف النص المتوقع فقط.

## 4. نتائج CI الفعلية

**Run #691 — `47446115668` — FAILURE، وليس PASS.**
- Deno Edge Function type-check: **PASS**.
- Node Unit suite: **PASS**.
- Cloudflare Pages build validation: **PASS**.
- Playwright: **12 passed / 4 skipped / 1 failed**؛ الفشل الوحيد من assertion نصي خاطئ في اختبار role regression (`عرض عمليات الجرد` بدلاً من `عرض العمليات`). لا دليل على فشل منطق الحفظ في التطبيق؛ إعادة الاختبار بعد التصحيح لازمة.
- Production login shell parity test داخل Playwright: **PASS** على SHA `3783ba27b9e12fcb26aea9772a656ed82a35a354`.
- CI النهائي بعد إصلاح assertion: **PENDING**.

## 5. الحوكمة والبيانات

- **DATABASE VERIFIED:** لم تنفذ أي كتابة. لا migrations أو DDL/DML أو تغيير RLS/GRANT/RPC/Edge.
- لم ننشئ حساباً أو دوراً أو عضوية أو عميل QA.
- لا فرع جديد ولا ملف مؤقت.
- لم نغير القيم الحية لأدوار counter/supervisor/auditor؛ توجد حسابات مرتبطة بها.
- **Owner live acceptance:** OPEN؛ لم نغير صلاحيات مستخدم حقيقي.

**Files changed:** `countflow-admin.html`, `tests/e2e/smoke.spec.ts`, `tests/unit/countflow-quality.test.mjs`, `CURRENT_STATE.md`, `Reports/FINAL_EXECUTION_REPORT_LVE-827.md`.

## 6. تسليم المراحل

- Phase 1 — diagnosis and read-only DB/source review: **COMPLETED**.
- Phase 2 — source fix + Unit/Playwright regression: **CODE COMPLETED; E2E LABEL ASSERTION CORRECTED; RETEST PENDING**.
- Phase 3 — successful CI and production parity: **NOT COMPLETED**.
- Current main before assertion correction: `3783ba27b9e12fcb26aea9772a656ed82a35a354`.

## توصيات المرحلة التالية وتسليم الاستمرارية

1. **P1 / إعادة CI:** تحقق من Node Unit وDeno وPages build وPlaywright على commit إصلاح assertion. القبول: كل الاختبارات غير المتجاوزة تنجح، والاختبار المعدل يثبت بقاء الصلاحيات المخفية عند الحفظ مع المرشح النشط.
2. **P1 / النشر:** استخدم Production/Main SHA parity من Playwright؛ لا تعلن النشر اعتماداً على نجاح build فقط.
3. **P2 / Owner acceptance:** قبول بصري بحساب Owner دون ترك تغيير دائم؛ لم يتم بعد.
4. **P2 / active browser sessions:** لا يوجد اشتراك realtime على `count_role_permissions` في الصفحات الثلاث؛ الإبطال الكامل للمحتوى المفتوح فوراً ما زال غير مثبت. لا تدّعِ هذا الأثر ولا تضف trigger قبل تصميم واختبار مستقل.
5. **ابدأ من هنا:** اقرأ هذا التقرير وCURRENT_STATE، تحقق من HEAD على main ونتيجة CI الجديدة، أعد قراءة assertion المصحح ومسار Submit، ولا تكرر إصلاح مصدر الحقيقة.

# التقرير التنفيذي — LVE-824
## إدارة الأدوار: فتح المحرر من اسم الدور ومعالجة فشل حفظ الصلاحيات

**التاريخ:** 5 ديسمبر 2026 — Africa/Cairo  
**المستودع:** papamohammed77-glitch/rawaea-app-countflow — main فقط  
**قاعدة البيانات:** rawaea-staging — لا كتابة  
**الحالة:** SOURCE + TESTS COMMITTED; CI PENDING.

## التشخيص
- **CODE VERIFIED:** اسم الدور كان نصاً عادياً؛ زر تعديل منفصل هو المدخل الوحيد للمحرر.
- **CODE VERIFIED:** مستمعان مكرران لـroleClientScope يعيدان تحميل دليل الأدوار.
- **CODE VERIFIED:** تعديل الاسم والوصف يسبق RPC الصلاحيات؛ عند فشل RPC لم يكن هناك rollback للبيانات الوصفية.
- **CODE VERIFIED:** الحذف يفحص الإسناد إلى العضويات وحسابات المستخدمين.
- **UNKNOWN:** لم يتوفر Owner browser تفاعلي مصادق.

## التنفيذ
- جعل اسم الدور المخصص زرّاً accessible يفتح نفس محرر التعديل؛ زر تعديل منفصل باقٍ.
- حذف مستمع change المكرر.
- عند فشل RPC الصلاحيات لدور موجود، يحاول الكود استرجاع الاسم والوصف السابقين، ويظهر خطأ واضحاً إذا فشل rollback.
- إضافة Playwright scenario لإنشاء دور، فتحه من الاسم، التحقق من استعادة القيم والصلاحيات، تعديلها، والتحقق من Mock DB.
- إضافة Unit regression.

## التحقق والحدود
- **CODE VERIFIED:** التعديلات والاختبارات أضيفت إلى المصدر.
- **CI PENDING:** لم يتم التحقق من نتيجة GitHub Actions بعد.
- **LIVE OWNER E2E OPEN:** لا توجد جلسة Owner تفاعلية.
- **ATOMICITY OPEN:** rollback تعويضي best-effort، وليس transaction ذرية.
- لا DDL/DML/RLS/GRANT/RPC/Edge changes؛ لا QA data.

لم أترك أي فرع، أي بيانات تجريبية، أي ملفات مؤقتة.

## توصيات المرحلة التالية وتسليم الاستمرارية
1. **P0 CI:** فحص Actions على commit الحالي؛ الملفات countflow-admin.html وtests/e2e/smoke.spec.ts وtests/unit/countflow-quality.test.mjs. القبول: Node/Deno/Playwright/Pages PASS. أصلح أي فشل مثبت.
2. **P1 Atomic save:** راجع تعريف count_update_role_permissions وقيود count_roles؛ لا migration قبل إثبات الحاجة. القبول: RPC واحدة تحفظ metadata وpermissions داخل transaction واختبار forced failure يثبت عدم partial state.
3. **P1 Delete:** تحقق من FK والحماية الخادمية؛ القبول: منع حذف الدور المسند مع السماح بحذف غير المسند فقط.
4. **P2 Owner E2E:** دور QA مؤقت، تعديل وإعادة تحميل ثم حذف وتأكيد صفر QA leftovers.
5. **ابدأ من هنا:** اقرأ التقرير وCURRENT_STATE، تحقق من HEAD/CI على main، أعد قراءة المصدر الحي قبل أي تعديل.

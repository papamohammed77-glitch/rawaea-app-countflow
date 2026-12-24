# تحليل فجوات إدارة الأدوار والصلاحيات — LVE-824

**المستودع:** papamohammed77-glitch/rawaea-app-countflow — main  
**المرجع:** CURRENT_STATE LVE-823 وتقارير LVE-823/822/821 ومصدر Admin والاختبارات.

## الخلاصة
محرر الأدوار موجود بالفعل؛ الفجوة أن اسم الدور المحفوظ غير تفاعلي، بينما يتطلب الوصول للمحرر الضغط على زر «تعديل» منفصل. كما يوجد مستمعا change متكرران لنطاق الأدوار، وفشل RPC تحديث الصلاحيات بعد تعديل الاسم والوصف قد يترك حفظاً جزئياً.

## الأدلة
- **CODE VERIFIED:** renderCustomRoles يرسم اسم الدور داخل b فقط، وزر تعديل منفصل يحمل data-edit-custom-role.
- **CODE VERIFIED:** handler الحالي يعيد تعبئة customRoleId والاسم والوصف والصلاحيات من state.rolePermissions.
- **CODE VERIFIED:** حفظ الدور يحدث count_roles ثم يستدعي count_update_role_permissions.
- **CODE VERIFIED:** يوجد مستمعان change على roleClientScope.
- **CODE VERIFIED:** الحذف يفحص count_members وcount_user_accounts قبل محاولة حذف الدور.
- **DOCUMENT ONLY:** تقارير LVE-804..815 توثق الأدوار النظامية والمخصصة وحماية الإسناد.
- **UNKNOWN:** لم يتوفر متصفح Owner مصادق تفاعلي لاختبار live role حقيقي.

## الفجوات والإغلاق المنفذ
1. اسم الدور صار زرّاً قابلاً للوحة المفاتيح يشارك handler تعديل الدور الحالي.
2. إزالة مستمع النطاق المكرر.
3. إضافة محاولة rollback للاسم والوصف السابقين عند فشل RPC الصلاحيات لدور موجود؛ فشل rollback يرفع خطأ واضحاً.
4. إضافة Playwright E2E لإنشاء دور، فتحه من الاسم، استعادة القيم والصلاحيات، تعديلها والتحقق من Mock DB.
5. إضافة Unit regression للمدخل التفاعلي ومستمع النطاق وrollback.

## المخاطر المتبقية
- **OPEN:** تحديث بيانات الدور وتحديث الصلاحيات ليسا transaction ذرية؛ rollback واجهة best-effort. لا يضمن الاتساق عند فشل rollback أو انقطاع الشبكة. الإغلاق الكامل يتطلب RPC واحدة بعد مراجعة SQL/RLS/GRANT.
- **OPEN:** لم يثبت بعد CI ولا Owner live E2E.
- لا DDL/DML/RLS/GRANT/RPC/Edge changes ولا بيانات QA.

## توصيات المرحلة التالية وتسليم الاستمرارية
1. **P0 CI:** تحقق من Node/Deno/Playwright/Pages على commit الحالي. القبول: كل checks PASS. لا بيانات اختبار حية مطلوبة.
2. **P1 Atomic save:** راجع count_update_role_permissions وقيود count_roles وسجل التدقيق. صمم RPC موحدة فقط إذا ثبتت الحاجة؛ القبول: transaction واحدة مع forced-failure test وعدم وجود partial state.
3. **P1 Delete guard:** تحقق من FK والحماية الخادمية للحذف؛ القبول: رفض حذف الدور المسند وحذف غير المسند فقط، مع QA cleanup.
4. **P2 Owner acceptance:** اختبار دور QA قابل للحذف من جلسة Owner حقيقية ثم حذفه والتحقق من صفر QA rows.
5. **ابدأ من هنا:** اقرأ CURRENT_STATE وهذا التقرير، تحقق من HEAD وCI على main، ثم أعد قراءة المصدر قبل أي كتابة. لا تكرر ما أُغلق دون regression.

# G9 — Phase 0: التحقق الجنائي من تشخيص تعديل العملية

**التاريخ:** 2026-12-24  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` — `main` فقط  
**HEAD عند التحقق:** `02d5ee67d78b4d7ce5d9f5b88449d86ddbbcee49`  
**مصدر التطبيق:** `countflow-admin.html` — blob `767e5b69f75d6a2f4b6b21cb1759f7dd33bdda2f` — 6,539 سطراً.  
**مرجع التشخيص:** `Reports/admin_sections14/EDIT_TAB_DIAGNOSIS_AND_SUBTABS_PLAN.md` — 134 سطراً.  
**فهرس المصدر:** `Reports/admin_sections14/OPERATIONS_EDIT_CODE/INDEX.md` — 33 سطراً.  
**قاعدة البيانات:** `rawaea-staging` — `hfzznsiprnwkpayskzhu`؛ استعلامات تعريف الدوال SELECT فقط.  
**النطاق:** READ-ONLY. لا تعديل كود أو قاعدة بيانات أو QA في هذه المرحلة.

## 1. نتيجة مطابقة التشخيص

- عدد الحقول/المجموعات القابلة للتعديل التي جرى تتبعها: **18**.
- حقول قابلة للتعديل بلا مسار حفظ/RPC معروف: **0**.
- المشكلة ليست فقدان ربط؛ هي مزيج من وضع قراءة افتراضي، صلاحيات مختلفة بين الأدوار، قيود حالة العملية، نقص بيانات المواقع الفرعية، وعدم تطابق UI مع عقد RPC في تدوير العداد.
- لا يجوز تحويل أي سبب إلى فتح صلاحية عامة. «Safe unlock» يعني جعل الإجراء المتاح فعلاً قابلاً للاستخدام، أو شرح سبب القفل، لا تجاوز الخادم.

## 2. الأسباب الثمانية — الدليل والتصنيف والقرار

| # | السبب | دليل المصدر الحالي | التصنيف | قرار G9 |
|---:|---|---|---|---|
| 1 | وضع القراءة افتراضي | `countflow-admin.html:4112–4228`؛ فتح الصفحة يستدعي `operationEditSetMode(false)`. زر `operationEditMode` يفتح وضع التحرير عند النقر. | `UI_ONLY_FIX` | إبقاء القراءة الافتراضية؛ جعل حالة القراءة وزر «تعديل» أوضح، وعدم تمكين الحقول تلقائياً. |
| 2 | البيانات الأساسية Owner-only | `countflow-admin.html:3987–3990`؛ الاسم والتعليمات تتطلبان `active && owner`. الحفظ الأساسي داخل `saveOperationEdit` عند `4229–4253` يمر عبر `count_update_operation_v1` فقط لمالك المنصة. | `UI_ONLY_FIX` للشرح فقط | إبقاء Owner-only كما هو. توضيح أن صلاحية إدارة الإسناد لا تمنح تعديل الاسم/الفرع/التاريخ/التعليمات. لا فتح لأي حقل لغير المالك. |
| 3 | البنية والتاريخ والإعدادات مقفلة بعد planned | `countflow-admin.html:3987–3991`؛ الحقول البنيوية تتطلب `owner && planned`. الحفظ المتقدم مشروط بـ `session.status==='planned'` في `4239–4253`. | `UI_ONLY_FIX` للشرح فقط | إبقاء القفل بعد بدء العملية/دخولها حالة أخرى. عرض السبب بجوار الحقول وعدم استدعاء RPC عند قفلها. |
| 4 | assignmentOnly لكل غير Owner | `countflow-admin.html:4117–4120` و`4203–4218`؛ `assignmentOnly=!state.platformOwner`، ويُعطّل الاسم والتعليمات ويُخفى الاستيراد والتصدير والأقسام المتقدمة والحذف لغير المالك. | `UI_ONLY_FIX` للشرح فقط | الإبقاء على حد المالك. إضافة نص يشرح نطاق الحساب، وإظهار التبويبات وفق الإتاحة دون كشف أو فتح عناصر Owner-only. |
| 5 | إدارة الفريق تتطلب team.manage + operation.manage | `countflow-admin.html:3984–3995`؛ `operationEditCanAssignTeam` و`operationEditCanManageCounterRows` تقيدان الإضافة/إزالة/التبديل وربط الفرق. `count_assign_member_to_session` في قاعدة البيانات يتحقق من الصلاحيتين معاً. | `UI_ONLY_FIX` للشرح، مع إبقاء البوابة | لا تغيير لمنح المشروع أو RPC إضافة العداد أو ربط الفرق. إظهار الصلاحيات المطلوبة بدقة بدل وصف عام «غير قابل للتعديل». |
| 6 | قائمة الموقع الفرعي فارغة عند عدم وجود أبناء | `countflow-admin.html:4009–4018`؛ القائمة تضم أبناء الفرع من الأنواع `site/store/warehouse`، وتُعطّل إذا لم يوجد أي منها. | `UI_ONLY_FIX` | الإبقاء على التعطيل؛ توضيح أن «كامل الفرع» هو النطاق الفعلي عندما لا توجد مواقع فرعية معرفة، وعدم اختراع موقع. |
| 7 | زر تعديل قد يظهر لعملية مغلقة | `countflow-admin.html:3987–3995`؛ `assignable` يحصر التعديل في planned/active/paused/review، لكن ظهور الزر الحالي يشمل Owner حتى عندما لا تكون الحالة قابلة للتحرير. | `UI_ONLY_FIX` | إخفاء/تعطيل زر وضع التعديل عند completed/cancelled مع رسالة «العملية مغلقة؛ لا يمكن تعديلها». لا تغيير لدورة الحياة أو RPC. |
| 8 | UI يمنع تدوير العداد للمشرف المسند رغم سماح RPC | UI: `countflow-admin.html:3984–3995`، إذ يعتمد `operationEditCanManageCounterRows` على Owner أو team.manage+operation.manage. DB: تعريف `public.count_rotate_session_member(uuid,uuid,uuid,text,uuid)` يسمح أيضاً بـ `counting_private.is_assigned_session_supervisor(p_session_id)`. بالمقابل `count_assign_member_to_session(uuid,uuid)` يشترط team.manage وoperation.manage. | `UI_ONLY_FIX` — مدعوم بعقد DB القائم | السماح للمشرف المسند فقط بإجراءات Pause/Replace التي يقبلها RPC. إبقاء Add Counter وربط الفرق وتعديل المشرف والبيانات الأساسية تحت صلاحياتها الأصلية. لا تعديل RPC/DB. |

## 3. التمييز الحاسم بين إجراءات العدادات

| الإجراء | عقد الخادم الحالي | قرار الواجهة |
|---|---|---|
| إضافة عداد | `count_assign_member_to_session`: `team.manage` و`operation.manage` معاً، مع التحقق من أهلية العداد والحالة. | لا يُفتح للمشرف لمجرد أنه معيّن للعملية. |
| Pause / Resume / Replace | `count_rotate_session_member`: يقبل المشرف المسند للعملية عبر `is_assigned_session_supervisor(session)`، أو مدير الفريق والعملية غير Supervisor. يحتفظ بتاريخ العد. | يُسمح للمشرف المسند بهذه الإجراءات فقط، داخل العملية المسندة. |
| ربط/فك ربط فريق | `count_team_assign_to_session` و`count_team_unassign_from_session` | تبقى تحت بوابة إدارة الفريق والعملية. |
| تعديل المشرف | `count_set_session_supervisor` | يبقى Owner أو مدير عملية حقيقي وفق `canSetOperationSupervisor`. |

**إثبات قاعدة البيانات:** جرى استعراض `pg_get_functiondef` للدالتين `count_rotate_session_member` و`count_assign_member_to_session` على `rawaea-staging` باستخدام SELECT. لم يتم تنفيذ RPC أو INSERT أو UPDATE أو DELETE أو DDL.

## 4. خريطة الأقسام الستة المعتمدة

المنطقة الرئيسية خارج التبويبات: رأس الصفحة والأزرار، بيانات العملية، المشرف، قائمة العدادات الموحدة وربط الفرق — `countflow-admin.html:869–902`.

| # | التبويب | المصدر الحالي | ما سينتقل | ملاحظات المحافظة |
|---:|---|---|---|---|
| 1 | مؤشرات العملية | `#operationEditKpiPanel`، HTML:903–907 | مؤشرات العد والتغطية والتقدم | مودال مؤشرات أفراد الفريق عند HTML:864 يبقى خارج التبويبات. |
| 2 | إدارة دورة الجلسة | `#sessionWorkflowPanel`، HTML:907–908؛ JS:2569–2808 | دورة الجلسة، إعادة العد، التنبيهات والأجهزة | يبقى شرط `canViewSessionWorkflow` وصلاحيات كل إجراء كما هي. |
| 3 | استيراد جدول الأصناف | `#operationImportPanel`، HTML:909–916؛ JS:3551–3705 | اختيار الملف والمعاينة والاستيراد والسجل | لا تغيير في RPCs أو البث المرحلي. |
| 4 | ملخص التسوية + التصدير | `#operationExportPanel`، HTML:917–919؛ `#operationReconciliation`، HTML:920–921؛ JS:3706–3743 | سجل التصدير والأزرار وملخص/تفاصيل التسوية | يجمعهما تبويب واحد، مع بقاء أذونات القراءة/التصدير كما هي. |
| 5 | إعدادات تنفيذ الجرد المتقدمة | `#operationEditoperationCreateAdvanced`، HTML:922–934 | الموقع والنوع والكود والمواعيد والأولوية وطريقة العد والخيارات | Owner + planned فقط. |
| 6 | إجراء حساس (حذف العملية) | `#operationEditDangerZone`، HTML:936–940؛ JS:4295–4312 | التحذير والحذف المشروط | Owner + planned + حواجز قاعدة البيانات؛ لا يتغير عقد الحذف. |

## 5. عقود لا يجوز تغييرها

تبقى IDs والـhandlers والـRPCs التالية كما هي:  
`operationEditMode`, `operationEditSave`, `operationEditBack`, `operationEditForm`, `operationEditBasicSection`, `operationEditTeamManagement`, `operationEditSupervisorSearch`, `operationEditSupervisor`, `operationEditTeamRoster`, `operationEditAddCounter`, `operationEditSwitchSearch`, `operationEditTeamsSearch`, `operationEditKpiPanel`, `sessionWorkflowPanel`, `operationImportPanel`, `operationExportPanel`, `operationReconciliation`, `operationEditoperationCreateAdvanced`, `operationEditDangerZone`.

لا تغيير في: `count_update_operation_v1`, `count_update_operation_settings_v1`, `count_set_session_supervisor`, `count_team_assign_to_session`, `count_team_unassign_from_session`, `count_assign_member_to_session`, `count_remove_member_from_session`, `count_rotate_session_member`.

## 6. حدود الإثبات والحالة

- **CODE VERIFIED:** 18/18 حقلاً لها ربط موثق في المصدر؛ لا حقل تحرير بلا مسار حفظ.
- **DATABASE VERIFIED:** تمييز عقد إضافة العداد عن عقد تدويره؛ RPC التدوير يقبل المشرف المسند؛ RPC الإضافة يتطلب الصلاحيتين.
- **DOCUMENT ONLY:** خطة G9 وترتيب التبويبات قرارا مالك واردان في تكليف التنفيذ الحالي.
- **UNKNOWN:** حفظ البيانات الحي على عملية حقيقية، وصلاحيات حساب مستخدم بعينه، والقبول البصري بحساب Owner حقيقي.
- **NOT RUN:** Golden QA؛ لم تُنشأ أي بيانات QA. QA_P3 وQA_G8 لم تُلمس.
- **G8 remains PARTIAL — not closed by G9.**

## توصيات المرحلة التالية وتسليم الاستمرارية

1. **P1 — Phase 1:** إعادة تنظيم الأقسام الستة داخل ستة tabpanels مع الحفاظ على كل IDs الأصلية والـhandlers والـRPCs. المصدر: `countflow-admin.html:869–943`. القبول: ستة تبويبات بالترتيب المعتمد، الأول افتراضي، ARIA وLeft/Right/Home/End، ولا فقد أو تكرار لأي عنصر.
2. **P1 — Phase 2:** تطبيق إصلاحات العرض الآمنة للأسباب الثمانية. المصدر: `operationEditSetMode`, `operationEditCanManageCounterRows`, `operationEditFillLocations`, `openOperationEdit`. القبول: لا فتح للحقول Owner-only أو planned-only؛ المشرف المسند يستطيع Pause/Replace فقط وفق RPC، ولا يستطيع Add أو ربط فريق دون البوابة الحالية.
3. **P1 — Phase 3:** تحديث Unit وPlaywright: tab navigation، كل pane يظهر/يخفي محتواه، حفظ IDs/handlers، اختبار Supervisor معيّن بلا team.manage/operation.manage (Pause/Replace مسموح، Add/Team link/basic fields ممنوعة)، واختبار Owner/closed/planned/active. ثم تشغيل Workflowين.
4. **سلامة:** لا QA database، لا DDL/DML/RLS/RPC/GRANT، لا فروع، ولا تعديل QA_P3/QA_G8. تبقى Golden QA = NOT RUN.

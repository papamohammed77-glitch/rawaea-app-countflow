# G8-DIAG — تشخيص صفحة تعديل العملية وخطة التبويبات الفرعية

تاريخ الفحص: 2026-12-24  
المستودع: papamohammed77-glitch/rawaea-app-countflow — main فقط  
HEAD الفعلي قبل التوثيق: 0e94471bf9fbb12128abbe2732ca2e6d46f849d6 (امتداد توثيقي بعد كود G8).  
رأس كود G8: 49f1b00fbdfc3d1c70dd67e460db85204b6ca997.  
مصدر التطبيق: countflow-admin.html، blob 767e5b69f75d6a2f4b6b21cb1759f7dd33bdda2f، 6,539 سطراً.  
قاعدة الفحص: rawaea-staging، المشروع hfzznsiprnwkpayskzhu؛ استعلام pg_proc قراءة فقط.  
لا تعديل لكود التطبيق أو قاعدة البيانات؛ لا DML أو QA أو migrations.

## 1 — تشخيص الحقول (18 حقل/مجموعة)

| # | الحقل | Element ID | file:line | شرط التعطيل / التفعيل | RPC وحقل DB | الربط |
|---:|---|---|---|---|---|---|
| 1 | اسم العملية | operationEditsessionName | HTML:877؛ JS:3992,4229–4253 | Disabled افتراضياً؛ Owner + Edit mode + حالة قابلة للإسناد. غير المالك يبقى Disabled. | count_update_operation_v1(p_name) → count_sessions.name | موجود؛ Live write NOT TESTED |
| 2 | الفرع | operationEdittaskBranchLocation | HTML:878؛ JS:3993,4009–4018,4246–4253 | Owner + Edit mode + planned فقط | count_update_operation_v1(p_branch_id) → branch_location_id | موجود |
| 3 | تاريخ البداية | operationEditsessionStart | HTML:879؛ JS:3993,4153,4248–4253 | Owner + Edit mode + planned؛ بعد بدء العد يبقى مقفلاً | count_update_operation_v1(p_start_date) → planned_start_at | موجود؛ SQL يحافظ على الوقت المحلي ويقفل التغيير بعد البدء |
| 4 | تعليمات التنفيذ | operationEditsessionInstructions | HTML:880؛ JS:3992,4160,4235–4253 | Owner + Edit mode؛ لا يلزم planned في الواجهة، لكن العملية المغلقة ترفضها DB | count_update_operation_v1(p_notes) → instructions | موجود؛ p_notes يكتب instructions لا notes |
| 5 | المشرف المسؤول | operationEditSupervisorSearch؛ select خلفي operationEditSupervisor | HTML:887–893؛ JS:3994,4112–4200,4214–4248 | Owner أو canSetOperationSupervisor + حالة قابلة للإسناد + Edit mode | count_set_session_supervisor(p_supervisor_member_id) → supervisor_member_id | موجود؛ RPC عند تغير الاختيار |
| 6 | عداد مباشر: إضافة/إزالة/تبديل | operationEditAddCounter؛ operationEditUnifiedCounterSearch؛ operationEditSwitchSearch؛ operationEditTeamRoster | HTML:897–900؛ JS:3986–3998,4020–4069,6369–6373 | Edit mode + planned/active/paused/review + Owner أو team.manage وoperation.manage معاً | count_assign_member_to_session؛ count_rotate_session_member(pause/replace) → assignments/snapshots | موجود؛ إجراءات فورية خارج زر Save |
| 7 | فرق العدادات | operationEditTeamsSearch؛ select متعدد مخفي operationEditsessionTeams | HTML:901؛ JS:3995,4073–4111,4237–4289,6374 | Edit mode + حالة قابلة للإسناد + Owner أو team.manage وoperation.manage | count_team_assign_to_session وcount_team_unassign_from_session → session_teams/team_members/assignments | موجود؛ diff عند Save |
| 8 | الموقع داخل الفرع | operationEdittaskSiteLocation | HTML:925؛ JS:3993,4009–4018,4257–4265 | Owner + Edit mode + planned؛ Disabled أيضاً إذا لم توجد مواقع فرعية site/store/warehouse تابعة للفرع | count_update_operation_settings_v1(p_site_location_id) → site_location_id | موجود؛ غياب المواقع سبب مستقل للجمود |
| 9 | نوع الجرد | operationEditsessionOperationType | HTML:926؛ JS:3993,4155,4260–4265 | Owner + Edit mode + planned | count_update_operation_settings_v1(p_operation_type) → operation_type | موجود |
| 10 | كود العملية | operationEditsessionOperationCode | HTML:927؛ JS:3993,4156,4257–4265 | Owner + Edit mode + planned | count_update_operation_settings_v1(p_operation_code) → operation_code | موجود |
| 11 | المنطقة الزمنية | operationEditsessionTimezone | HTML:928؛ JS:3993,4157,4262–4265 | Owner + Edit mode + planned | count_update_operation_settings_v1(p_timezone) → schedule_timezone | موجود |
| 12 | موعد النهاية | operationEditsessionEnd | HTML:929؛ JS:3993,4154,4256–4265 | Owner + Edit mode + planned | count_update_operation_settings_v1(p_planned_end_at) → planned_end_at | موجود |
| 13 | الأولوية | operationEditsessionPriority | HTML:930؛ JS:3993,4158,4262–4265 | Owner + Edit mode + planned | count_update_operation_settings_v1(p_priority) → priority | موجود؛ DB تقبل 1–5 |
| 14 | طريقة العد | operationEditsessionMode | HTML:931؛ JS:3993,4159,4263–4265 | Owner + Edit mode + planned | count_update_operation_settings_v1(p_counting_mode) → counting_mode | موجود |
| 15 | إظهار الرصيد المتوقع | operationEditsessionShowExpected | HTML:933؛ JS:3993,4161,4263–4265 | Owner + Edit mode + planned | count_update_operation_settings_v1(p_show_expected_quantity) → show_expected_quantity | موجود |
| 16 | السماح بالصور | operationEditsessionCaptureImages | HTML:933؛ JS:3993,4162,4264–4265 | Owner + Edit mode + planned | count_update_operation_settings_v1(p_capture_images) → capture_images | موجود |
| 17 | إلزام الصور | operationEditsessionRequireImages | HTML:933؛ JS:3993,4163,4264–4265 | Owner + Edit mode + planned | count_update_operation_settings_v1(p_require_images) → require_images | موجود؛ DB تمنع إلزام الصور إذا لم تكن مسموحة |
| 18 | السماح بصنف غير معروف | operationEditsessionAllowUnknown | HTML:933؛ JS:3993,4164,4265 | Owner + Edit mode + planned | count_update_operation_settings_v1(p_allow_unknown_products) → allow_unknown_products | موجود |

اسم العميل في operationEditClientName (HTML:870) للعرض فقط. يمرر Save client_id من المشروع للتحقق من ثبات مساحة العميل. KPIs والتسوية للقراءة؛ Import وExport مساران مستقلان.

## 2 — آلية وضع القراءة والصلاحيات

- state.platformOwner يبدأ false (HTML:1026). isPlatformOwner() (1117–1121) ينادي count_is_platform_owner؛ bootstrap يسند النتيجة قبل showApp (6146–6149). خطأ RPC يرمي خطأ bootstrap؛ لا يتحول بصمت إلى Owner.
- showApp (1122–1126) يخفي data-owner-only عند platformOwner=false.
- openOperationEdit يحدد assignmentOnly = !state.platformOwner. كل غير Owner يدخل مسار الإسناد فقط؛ لا يحرر بيانات العملية الأساسية من هذا النموذج.
- operationEditSetMode(false) يستدعى عند فتح الصفحة؛ زر «تعديل» يشغّل operationEditSetMode(true).
- زر «تعديل» يظهر للـOwner، أو من يحقق canSetOperationSupervisor، أو Supervisor المعيّن إذا كان يستطيع إدارة الفريق والعملية. Monitor الذي يملك قراءة Workflow فقط لا يحصل عليه.
- canSetOperationSupervisor (1451–1458): Owner أو عضو مشروع نشط لديه app.admin.access دون app.supervisor.access، مع team.manage وoperation.manage.
- operationEditCanAssignTeam (3985): Owner أو وجود المشروع في memberManageProjects وoperationManageProjects. operationEditCanManageCounterRows (3986) يضيف Edit mode والحالة القابلة للإسناد.
- الاسم والتعليمات تتطلب active && Owner. الفرع/تاريخ البداية/الإعدادات تتطلب أيضاً planned. Project Admin أو Supervisor قد يظهر له زر «تعديل» لإدارة الإسناد، لكن البيانات الأساسية لا تُفتح له.
- الحالات القابلة للإسناد planned/active/paused/review. بعد بدء العد تبقى branch/start/site/end/advanced مقفلة. في completed/cancelled لا يصبح Edit mode فعالاً؛ قد يظل زر Owner ظاهراً لأن شرط ظهوره يعتمد على Owner، لكن الضغط لا يفعّل الحقول بسبب assignable=false.
- assignmentOnly يخفي Import وExport وAdvanced وDelete، ويعطل الاسم والتعليمات. Workflow مخفي للمشرف المعيّن نفسه؛ يظهر لغيره إذا تحققت canViewSessionWorkflow.
- ثمانية أسباب جمود مثبتة:
  1. وضع القراءة الافتراضي قبل الضغط على «تعديل».
  2. تحرير البيانات الأساسية محصور في Owner حتى لو امتلك المستخدم صلاحيات إسناد المشروع.
  3. الفرع والبداية والإعدادات البنيوية مقفلة بعد الخروج من planned.
  4. assignmentOnly لكل غير Owner يخفي أقساماً ويعطل الاسم والتعليمات.
  5. نقص team.manage أو operation.manage يعطل إدارة الفريق/العدادات؛ وشروط الإدارة تمنع تغيير المشرف.
  6. الموقع الفرعي Disabled إذا لم يوجد موقع تابع من site/store/warehouse.
  7. الحالات المغلقة لا تسمح بتفعيل Edit mode؛ وقد يبقى زر Owner ظاهراً.
  8. عدم تطابق جزئي UI/RPC لتبديل العداد: UI يشترط Owner أو team.manage وoperation.manage معاً؛ count_rotate_session_member يسمح أيضاً للمشرف المعيّن عبر is_assigned_session_supervisor.

## 3 — مسار الحفظ

1. saveOperationEdit يتحقق من Edit mode ووجود session؛ اسم غير فارغ في المسار غير assignmentOnly؛ وأهلية المشرف الجديد عند تغييره. هذه Early returns قبل RPC.
2. للـOwner: count_update_operation_v1 يحفظ الاسم والفرع والبداية والتعليمات؛ client_id يأتي من المشروع ولا يمكن تغيير مساحة العميل.
3. للـOwner وفي planned: count_update_operation_settings_v1 يحفظ الموقع الفرعي والكود والنوع والنهاية والمنطقة الزمنية والأولوية وطريقة العد والخيارات.
4. إذا تغير المشرف: count_set_session_supervisor.
5. إذا تغيرت الفرق: count_team_unassign_from_session لكل فريق محذوف ثم count_team_assign_to_session لكل فريق جديد؛ واحدة بعد الأخرى.
6. نجاح الخطوات يعيد إلى سجل العمليات. أي خطأ يدخل catch مع تحذير أن بعض الخطوات قد تكون حُفظت قبل الخطأ.

Add Counter يستدعي count_assign_member_to_session فوراً؛ Remove وReplace يستدعيان count_rotate_session_member فوراً، وليس عند زر Save. الحفظ الرئيسي متعدد RPC وغير ذري. binding موجود في المصدر وDB، لكن live Save behavior UNKNOWN لأن الفحص READ-ONLY.

صف الأزرار السفلي cf-operation-edit-actions موجود في HTML:935؛ operationEditSetMode يضيف له hidden ولا يظهر في المصدر إزالة لاحقة لهذه الفئة. أزرار الرأس operationEditSave وoperationEditCancelMode هي المسار المرئي الفعلي.

## 4 — قسم الإسناد

- المشرف: بحث ونتائج واختيار واحد في HTML:887–893؛ select خلفي في HTML:891؛ لا يوجد مربع مشرف ثانٍ ظاهر.
- العدادات: جدول واحد operationEditTeamRoster في HTML:897 مع Add/Replace في HTML:898–900. loadOperationTeam (3457–3493) يجمع snapshots والربط المباشر ويزيل التكرار حسب member_id.
- ربط الفرق يظهر كـdetails ثانوي في HTML:901 مع select متعدد مخفي؛ هذا ليس جدول عدادات ثانياً بل تحديد الفرق المصدر.
- Add/Remove/Replace لها RPC فوري. Team link/unlink يستخدمان RPCs عند Save.
- عند فشل RPC فوري يمر الخطأ إلى fail ولا تُحدث القائمة إلا بعد نجاح RPC وإعادة التحميل. Save متعدد الخطوات قد يترك تغييرات أسبق محفوظة عند فشل خطوة لاحقة.

## 5 — خريطة أقسام الصفحة

| القسم | المصدر | الوصف |
|---|---:|---|
| رأس الصفحة + Edit/Save/Back | HTML:870 | معاينة، تعديل، حفظ، إلغاء |
| بيانات العملية | HTML:873–883 | الاسم والفرع والبداية والتعليمات والعميل للعرض |
| فريق التنفيذ والإسناد | HTML:884–902 | مشرف، roster موحد، Add/Replace، ربط فرق |
| مؤشرات العملية | HTML:903–907 | KPIs والتغطية |
| KPI modal | HTML:864 | خارج Edit في DOM؛ يفتح من زر KPI |
| دورة الجلسة | HTML:908؛ JS:2569–2808 | workflow وأعماله |
| استيراد الأصناف | HTML:909–916؛ JS:3551–3705 | معاينة/اعتماد/سجل |
| التصدير | HTML:917–919؛ JS:3706–3724؛ bindings:6396–6398 | Excel/CSV وسجل الملفات |
| ملخص التسوية | HTML:920–921؛ JS:3725–3740 | آخر runs والتفاصيل وتفعيل client balance |
| إعدادات متقدمة | HTML:922–934 | موقع فرعي ونوع وكود ووقت وأولوية وطريقة وخيارات |
| حذف حساس | HTML:936–940؛ JS:4295–4312 | Owner/planned وحواجز DB |
| معاينة العملية | HTML:944 onward؛ JS:3930–3940 | تبويب Preview مستقل |

## 6 — خطة التبويبات الفرعية (Mapping فقط)

يبقى في الواجهة الرئيسية: البيانات الأساسية، اسم العملية، الفرع، تاريخ البداية، تعليمات التنفيذ، وكتلة الإسناد كاملة (المشرف والعدادات وربط الفرق)، ورأس الصفحة وأزرار العودة/المعاينة/التعديل.

| التبويب المطلوب | القسم الحالي | ما ينتقل | UI جديد مطلوب | الترتيب |
|---|---|---|---|---:|
| مؤشرات العملية | operationEditKpiPanel (HTML:903–907) وKPI modal (864) | التغطية، الإحصاءات، شريط التقدم، مؤشرات الأعضاء | زر تبويب وpane؛ modal تبقى مستقلة | 1 |
| إدارة دورة الجلسة | sessionWorkflowPanel (HTML:908؛ JS:2569–2808) | transitions، reconciliation، recount، alerts، presence/devices | زر تبويب وpane؛ الحفاظ على الصلاحيات | 2 |
| استيراد جدول الأصناف | operationImportPanel (HTML:909–916) | file/preview/commit/history/details | زر تبويب وpane؛ لا تغيير لمسار RPC | 3 |
| ملخص التسوية | operationReconciliation (HTML:920–921)؛ يمكن ضم export panel | آخر تسوية وخطوط الفروقات وexports/history (HTML:917–919) | زر تبويب وpane؛ جمع التصدير هنا منطقي لارتباط Client Balance بالاعتماد | 4 |
| إعدادات تنفيذ الجرد المتقدمة | operationEditoperationCreateAdvanced (HTML:922–934) | site/type/code/timezone/end/priority/mode/flags | زر تبويب وpane؛ Owner + planned كما هو | 5 |
| إجراء حساس (حذف العملية) | operationEditDangerZone (HTML:936–940) | تحذير وتأكيد الحذف | زر تبويب وpane؛ Owner/planned وحواجز DB كما هي | 6 |

الخلاصة: المطلوب بنيوياً مكوّن تبويبات داخل Edit (navigation + pane switching + keyboard/ARIA state). الأقسام الستة موجودة كـpanels/details؛ الخطة تنظيم عرضها لا تغيير RPC bindings.

## 7 — تناقض تقرير G8 وActions

- تقرير Reports/TASK_G8_OPERATIONS_MERGE_REPORT.md يذكر في §8 فشل Quality #1509 وCounter #750؛ بينما §10/§12 وCard §0 يذكران PASS #1524/#765.
- Actions يثبت أن #1509 (51497853578) و#750 (51497853574) FAIL على HEAD القديم af56705246e59d2cfa10cfe6b20c963a5f52c0ab.
- #1524 (51503695805) و#765 (51503695753) PASS على G8 code HEAD 49f1b00fbdfc3d1c70dd67e460db85204b6ca997.
- main قبل G8-DIAG هو 0e94471bf9fbb12128abbe2732ca2e6d46f849d6؛ #1526 (51504379586) و#767 (51504379582) PASS على هذا الرأس التوثيقي الأحدث. كود التطبيق موروث دون تغيير من 49f1b00.
- Card §0 كان المرجع الصحيح لإعلان PASS؛ §8 في تقرير G8 بقي نصاً تاريخياً، وهذا هو التناقض.

## 8 — UNKNOWN / NOT FOUND

- حالة Owner الفعلية لحساب المستخدم الذي سيختبر الشاشة: UNKNOWN؛ لم تُفحص هوية أو جلسة شخصية.
- نتيجة حفظ Save على عملية حية: UNKNOWN؛ لم تُنفذ كتابة ضمن هذه المهمة.
- صلاحيات مشروع مستخدم محدد: UNKNOWN؛ فحص DB كان لتعريفات RPC فقط، لا بيانات حساب.
- لم يُعثر على حقل editable بلا وجهة حفظ بين العناصر الـ18.
- موقع العملية الفرعي لا يتاح إن لم توجد مواقع تابعة من الأنواع المحددة.
- Golden QA، real authenticated Supervisor login، وcount QA_G8 records: NOT RUN / UNKNOWN؛ المهمة قراءة فقط.

## 9 — حدود الفحص

- لم يتغير countflow-admin.html أو أي تطبيق آخر.
- لم تُنفذ كتابة على Supabase؛ الاستعلامات SELECT من pg_proc فقط.
- ملفات التقسيم مقتطفات حرفية بنطاقات الأسطر الأصلية.
- لا تنفيذ لخطة التبويبات؛ بانتظار Owner review.

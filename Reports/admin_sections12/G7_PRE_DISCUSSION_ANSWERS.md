# G7-PRE — إجابات أسئلة مناقشة دمج Details وEdit

**المستودع:** papamohammed77-glitch/rawaea-app-countflow  
**الفرع:** main — HEAD عند الفحص: 58e7284b14ecfcdf4c3ca12dcb2981a2edc73f1d  
**مصدر التطبيق:** countflow-admin.html — blob 07ecbd978f9305fb162682da5502b7d8083d4296  
**النطاق:** Operations فقط؛ مع فحص Unit/Playwright وتواقيع RPC الحية. لا تعديل للتطبيق أو قاعدة البيانات.

## A. «تفاصيل» الحالية (Details)

**A1 — مكان العرض:** مودال داخل tab-operations، وليس صفحة مستقلة. countflow-admin.html:864–900.

~~~html
864: <div id="operationDetailModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" ...
865: <div class="dialog-card cf-modal-wide cf-operation-detail-dialog">
866: <div id="operationDetail">
~~~

**A2 — كل الأقسام:**
- الرأس والبيانات التعريفية والأزرار: 868.
- مؤشرات العد والأفراد والأصناف والتغطية: 869؛ تقدم الأصناف: 870.
- الفرع والموعد والمشرف وفرق العدادات: 871–876.
- دورة الجلسة: 878.
- آخر 10 مسحات: 879؛ سجل الأصناف وترقيمه: 880.
- مجموعة الاستيراد والتقارير والتسوية: 881–896؛ الاستيراد 883–890، التصدير 891–894، التسوية 895.
- مودال KPI مستقل بجوار Details ويفتح من رأسه: 900.

**A3 — مصدر البيانات:**

| القسم | المصدر | الموضع |
|---|---|---|
| الرأس/العميل/الحالة/الفرع/الموعد | state.allSessions/state.sessions، state.projects، state.clients، خرائط المواقع | selectOperation: 3475–3492؛ loadProjectData: 1346–1368 |
| المشرف والفرق والأفراد | count_assignments، count_session_teams، count_team_overview، count_session_team_members | loadOperationTeam: 3523–3547 |
| العد والتغطية | count_entries، count_products، RPC count_session_kpis | loadOperationMetrics: 3548–3563 |
| KPI الفردي | RPC count_operation_member_kpis وcount_session_kpis | loadOperationMemberKpis: 3574–3593 |
| المسحات وسجل الأصناف | count_entries، وإثراء من count_products/count_members/count_locations | loadOperationRecentEntries: 3601–3648 |
| دورة الجلسة | count_reconciliation_runs، count_recount_tasks، count_alerts، count_presence، count_devices | loadSessionWorkflow: 2598–2630 |
| الاستيراد | count_import_batches؛ تفاصيل الصفوف من count_import_rows | 3649–3661؛ showProductImportDetails: 2546–2580 |
| التصدير | count_exports وروابط Storage الموقعة من counting-exports | loadOperationExportHistory: 3804–3812 |
| التسوية | count_reconciliation_runs وcount_reconciliation_lines | loadOperationReconciliation: 3823–3834 |

مقتطفات المصدر (كل مقتطف أقل من 5 أسطر):
~~~javascript
3526: loadScopedOperationRows('count_assignments',...,'session_id',s.id,'assigned_at'),
3527: db.from('count_session_teams').select(...).eq('project_id',s.project_id).eq('session_id',s.id),
3528: db.from('count_team_overview').select(...).eq('project_id',s.project_id)
~~~
~~~javascript
3551: db.from('count_entries').select('id',{count:'exact',head:true}).eq('session_id',s.id),
3552: db.from('count_products').select('id',{count:'exact',head:true}).eq('project_id',s.project_id).eq('is_active',true),
3553: db.rpc('count_session_kpis',{p_session_id:s.id})
~~~
~~~javascript
3608: db.from('count_entries').select(columns).eq('session_id',s.id).order('counted_at',{ascending:false}).limit(10),
3609: db.from('count_entries').select(columns,{count:'exact'}).eq('session_id',s.id).order('counted_at',{ascending:false}).range(offset,offset+state.operationEntryPageSize-1)
~~~

**A4 — الأزرار والروابط:**
- إغلاق operationDetailClose، فتح Edit operationEditAssignmentOpen، فتح KPI operationTeamKpiOpen، معاينة/طباعة previewOperation: جميعها عند 868.
- تحديث المسحات refreshOperationRecent: 879؛ السابق/التالي operationEntriesPrev/Next: 880.
- اختيار ملف الاستيراد operationImportFile، معاينة operationPreviewImport، اعتماد operationCommitImport: 886–889.
- تفاصيل دفعة الاستيراد واستكمال دفعة committing المؤهلة: 3653–3661.
- تصدير XLSX/رصيد العميل/CSV: 892؛ تنزيلات سابقة بروابط موقعة: 3808–3812.
- أزرار Workflow الديناميكية: 2690–2746.

**A5 — الفتح والإغلاق:** زر data-operation-details في السجل 3340 وربطه 3348 يستدعي openOperationDetails عند 3507–3509 ثم selectOperation. الفتح عند 3481؛ الإغلاق بالزر أو الخلفية أو Escape عند 6440–6448.
~~~javascript
3480: try{await loadProjectData();}catch(e){fail('تعذر تحميل ملف التكليف',e);return;}
3481: activateTab('operations');$('operationDetailModal').classList.remove('hidden');$('operationDetailModal').setAttribute('aria-hidden','false');
~~~
~~~javascript
6446: $('operationDetailClose').onclick=closeOperationDetailModal;
6447: $('operationDetailModal').addEventListener('click',event=>{if(event.target===$('operationDetailModal'))closeOperationDetailModal();});
6448: document.addEventListener('keydown',event=>{if(event.key==='Escape'&&!$('operationDetailModal').classList.contains('hidden'))closeOperationDetailModal();});
~~~

## B. صفحة «تعديل» الحالية (Edit)

**B1 — المكان:** صفحة مستقلة tab-operation-edit، وليست مودالاً؛ countflow-admin.html:905–975.
~~~html
905: <section id="tab-operation-edit" class="section">
906: <div class="headrow"><div><h2 id="operationEditTitle">تعديل العملية</h2>...
907: <form id="operationEditForm" class="cf-operation-edit-form">
~~~

**B2 — الأقسام:** الرأس/عودة 906؛ الملاحظة 908؛ البيانات الأساسية 909–919؛ المشرف 922–930؛ فرق العدادات 931–939؛ roster أعضاء الفرق 940–944؛ العدادات المباشرون 945–952؛ المتقدم 955–967؛ حفظ/إلغاء 968؛ الحذف 969–973.

**B3 — الحقول:**
| الحقل | الموضع | حالة التحرير |
|---|---|---|
| العميل | 912 | disabled بعد التحميل؛ غير قابل للتحرير (4214). |
| اسم العملية | 913 | المالك؛ يُقفل في assignmentOnly. |
| الفرع والبداية | 914–915 | planned فقط؛ يُقفلان بعد البدء أو في assignmentOnly. |
| تعليمات التنفيذ | 916 | المالك؛ تُقفل في assignmentOnly. |
| المشرف | 923–929 | اختيار/إزالة حسب الصلاحية والحالة. |
| فرق العدادات | 933–938 | ربط أو فصل فريق عن العملية. |
| أعضاء الفرق | 941–944 | جدول عرض؛ ليس محرر عضوية. |
| العدادات المباشرون | 946–951 | إضافة/إزالة إسناد مباشر. |
| الموقع/النوع/الكود/المنطقة الزمنية/النهاية/الأولوية/طريقة العد | 958–964 | planned فقط. |
| إظهار المتوقع/الصور/صنف غير معروف | 966 | planned فقط. |

**B4 — الأزرار:** عودة operationEditBack عند 906؛ مسح المشرف operationEditClearSupervisor عند 928؛ حفظ submit وإلغاء والعودة عند 968؛ حذف operationEditDelete عند 972؛ ربط submit والإلغاء والحذف عند 6467–6473. أزرار × للـChips ديناميكية عند 4147–4154.

**B5 — RPCs الحفظ وتواقيعها الحية من pg_proc:**
| RPC | التوقيع | موضع الاستدعاء |
|---|---|---|
| count_update_operation_v1 | p_session_id uuid, p_name text, p_branch_id uuid, p_client_id uuid, p_start_date date, p_notes text | 4324–4328 |
| count_update_operation_settings_v1 | p_session_id uuid, p_site_location_id uuid, p_operation_code text, p_operation_type text, p_planned_end_at timestamptz, p_timezone text, p_priority smallint, p_counting_mode text, p_show_expected_quantity boolean, p_capture_images boolean, p_require_images boolean, p_allow_unknown_products boolean | 4332–4342 |
| count_set_session_supervisor | p_session_id uuid, p_supervisor_member_id uuid | 4345–4348 |
| count_team_unassign_from_session / count_team_assign_to_session | p_team_id uuid, p_session_id uuid | 4358–4363 |
| count_remove_member_from_session / count_assign_member_to_session | p_session_id uuid, p_member_id uuid | 4364–4369 |
توقيعات الدوال قُرئت من pg_proc؛ حذف العملية منفصل: count_delete_operation_v1(p_session_id uuid) عند 4382.

**B6 — الترتيب والفشل:** تحقق المدخلات ← تحديث الأساس إذا !assignmentOnly ← الإعدادات إذا planned والمالك ← المشرف عند التغيير ← إزالة الفرق القديمة ثم إضافة الجديدة ← إزالة العدادات المباشرين القدامى ثم إضافة الجدد. مقتطف countflow-admin.html:4320–4328 يحتوي if(!assignmentOnly) ثم count_update_operation_v1. الحفظ تتابعي وليس transaction واحدة؛ عند الفشل يعرض التطبيق أن بعض الخطوات قد تكون حُفظت ويطلب إعادة فتح العملية للمراجعة؛ 4373–4374.

## C. إسناد المشرف

**C1:** واجهته 922–929.
~~~html
923: <label for="operationEditSupervisorSearch">المشرف المسؤول عن العملية</label>
924: <input id="operationEditSupervisorSearch" type="search" ...
925: <div id="operationEditSupervisorSelected" class="cf-assignment-selected" ...
926: <div id="operationEditSupervisorResults" class="cf-assignment-results" ...
927: <select id="operationEditSupervisor" hidden aria-hidden="true">...
~~~

**C2:** المشرف الحالي يظهر Chip في operationEditSupervisorSelected؛ الرندر عند 4140–4154؛ القيمة الحالية تُحمّل في hidden select عند 4253.

**C3:** اختيار radio يغيّر المشرف؛ زر operationEditClearSupervisor عند 928 يمسحه؛ × على Chip عند 4147–4154 يزيل الاختيار.

**C4:** RPC count_set_session_supervisor عند 4345–4347؛ الإزالة تمرر p_supervisor_member_id=null.

**C5:** خيار فارغ «لا يوجد مشرف محدد» عند 4252؛ وحالة Edit «لا يوجد مشرف محدد لهذه العملية.» عند 4261. إذا لم يعد المشرف السابق مؤهلاً يظهر خيار disabled عند 4250–4251. أهلية المشرف: عضو نشط وصلاحيات app.supervisor.access وteam.manage وoperation.read؛ memberCanSupervise عند 1476–1483. صلاحية الفاعل غير المالك في canSetOperationSupervisor عند 1484–1490.

## D. فريق العدادات

**D1:** الواجهة 931–952.
~~~html
933: <label for="operationEditTeamsSearch">فرق العدادات المرتبطة بالعملية</label>
934: <input id="operationEditTeamsSearch" type="search" ...
937: <select id="operationEditsessionTeams" class="cf-team-select" multiple hidden ...
941: <label>أعضاء الفرق المرتبطة حالياً</label>
942: <div id="operationEditTeamRoster" class="tablewrap ...
~~~

**D2:** الفرق/العدادون يعرضون في نتائج متعددة الاختيار وChips؛ roster جدول الفريق/العداد/الدور/الحالة/مصدر الإسناد عند 942، ورندره 4126–4138. العدادات المباشرون لهم بحث مستقل 946–951.

**D3:** الإضافة باختيار checkbox من operationEditTeamsResults أو operationEditCountersResults؛ رندر الخيارات 4155–4173 وتعبئة القوائم 4175–4192. لا يوجد زر ثابت باسم «إضافة».

**D4:** الإزالة بإلغاء checkbox أو × على Chip؛ data-assignment-remove عند 4147–4154. إزالة الفريق تفصل ربطه بالعملية فقط (النص 938)؛ إزالة العداد تفصل الإسناد المباشر فقط ولا تمس عضويته أو سجلاته أو أعضاء الفرق (النص 951).

**D5 — switch/rotate:** NOT FOUND كإجراء مستقل داخل Admin Edit. بحثت: count_rotate_session_member، operationRotate، rotateCounter، switchCounter، «تبديل العداد»، «تناوب العداد». الموجود إزالة عنصر وإضافة غيره، ثم تنفذ RPC الفصل والربط عند الحفظ.

**D6 — RPCs:** فصل فريق count_team_unassign_from_session وإضافة فريق count_team_assign_to_session عند 4358–4363؛ إزالة عداد مباشر count_remove_member_from_session وإضافة count_assign_member_to_session عند 4364–4369. لا RPC تدوير في Admin Edit.

**D7 — النطاق:** قائمة العدادات من أعضاء المشروع الحالي فقط، لا كل المنصة. loadProjectData يقرأ count_members مع eq('project_id',pid) عند 1353؛ operationEditPopulateSelectableRows يرشح state.members عبر memberCanCount عند 4179–4188؛ والأهلية active وغير supervisor مع صلاحية counter أو count.entry.create عند 1466–1474. الاختيارات التاريخية الحالية وحدها تضاف للعرض من state.allMembers عند 4182–4186.

## E. assignmentOnly

**E1:** يُفعّل لكل غير مالك المنصة: assignmentOnly=!state.platformOwner عند 4199. يجب أن ينجح المستخدم في canSetOperationSupervisor عند 4199–4200؛ ويُرفض غير المالك في الحالات المغلقة عند 4201.

**E2:** يخفي Basic عند 4279، Advanced عند 4281، Danger Zone عند 4282؛ ويبقي Team Management. مقتطف: operationEditBasicSection.classList.toggle('hidden',assignmentOnly) عند 4279.

**E3:** تبقى حقول المشرف والفرق والعدادين المباشرين قابلة للتعديل للحالات planned/active/paused/review؛ الاسم والتعليمات disabled، والحقول البنيوية والمتقدمة مخفية أو disabled عند 4284–4296. العميل disabled دائماً عند 4214.

**E4:** لا يستدعي count_update_operation_v1 أو count_update_operation_settings_v1 بسبب شرط !assignmentOnly عند 4320 و4330. RPCs المتبقية عند حدوث تغيير: count_set_session_supervisor، count_team_unassign_from_session، count_team_assign_to_session، count_remove_member_from_session، count_assign_member_to_session؛ 4344–4369. لا حذف.

## F. التداخل بين Details وEdit

**F1 — عناصر مشتركة:**
| العنصر | Details | Edit |
|---|---|---|
| اسم العملية | العنوان 868,3482 | الاسم 913 |
| العميل | الرأس 3483,3487 | select disabled 912,4214 |
| الحالة | الرأس 3487 | status/meta 906,4277–4294 |
| الفرع | 872,3484,3488 | select 914 |
| الموعد | schedule 873,3486,3489 | البداية/النهاية 915,962 |
| المشرف | نص 874,3491–3492,3543–3546 | search/chip/clear 923–929,4253–4262 |
| الفرق | أسماء/عدد 875,3541–3545 | search/chips/roster 933–943 |
| عدد الأفراد | مؤشر 869,3544 | roster/عدادون مباشرون 941–951 |

**F2 — Details فقط:** مؤشرات العد والتغطية والتقدم 869–870؛ Workflow 878؛ المسحات وسجل الأصناف 879–880؛ KPI 900؛ الاستيراد/التصدير/التسوية 881–896؛ معاينة/طباعة 868.

**F3 — Edit فقط:** تعليمات التنفيذ 916؛ بحث المشرف وشرائحه وclear 923–929؛ بحث الفرق وربطها 933–938؛ roster 940–944؛ العدادات المباشرون 945–952؛ Advanced 955–967؛ Save/Cancel/Delete 968–973.

## G. KPIs / Imports / Exports / Log

**G1:** KPI في Details فقط: مؤشرات العملية 869–870 ومودال أعضاء الفريق 900؛ لا KPI في Edit 905–975.

**G2:** سجل الاستيراد operationImportHistory عند 889؛ مصدره count_import_batches عند 3651؛ التفاصيل من count_import_rows عبر showProductImportDetails عند 2546–2580.

**G3:** أزرار التصدير والسجل 892–893؛ count_exports وروابط Storage الموقعة 3804–3812؛ إنشاء التصدير عبر Edge function counting-export-session عند 3814–3823.

**G4:** سجل العد موجود: آخر 10 مسحات وسجل الأصناف 879–880 من count_entries عند 3607–3609. NOT FOUND كسجل تدقيق خاص بالعملية داخل Details. بحثت operationAudit وsessionAudit وcount_audit. count_audit_log عند 4391 ضمن loadAudit على مستوى المشروع وخارج مودال العملية.

**G5:** KPI والمسحات والسجل والتسوية عروض قراءة (مع refresh/page/download). الاستيراد يتضمن Preview/Commit/Resume عند 886–890 و3653–3661؛ التصدير ينشئ ملفات عند 892 و3814–3823؛ Workflow يحتوي تغييرات الحالة وإعادة العد والتنبيهات والأجهزة عند 2690–2746 و2748–2829.

## H. مسارات تحميل البيانات

**H1 — Details:** selectOperation عند 3475 ينادي loadProjectData ثم سبعة loaders متوازية عند 3505: الفريق، metrics، entries، import، export، reconciliation، workflow. openOperationDetails wrapper عند 3507–3509.
~~~javascript
3505: await Promise.all([loadOperationTeam(),loadOperationMetrics(),loadOperationRecentEntries(),loadOperationImportHistory(),loadOperationExportHistory(),loadOperationReconciliation(),loadSessionWorkflow(s.id)]);
3507: async function openOperationDetails(sessionId){
3508: await selectOperation(sessionId);
~~~

**H2 — Edit:** openOperationEdit عند 4194؛ ينادي loadProjectData وloadTeams(project.id)، ثم يقرأ count_session_teams وcount_assignments وcount_session_team_members عند 4208–4218.

**H3:** مساران منفصلان؛ المشترك فقط loadProjectData (Details 3480؛ Edit 4205). لا يوجد loader واحد مشترك لواجهة Details وEdit.

**H4:** لا توجد RPC من RPCs حفظ Edit السبع مشتركة مع مسار حفظ Edit في Details. count_session_kpis يتكرر داخل Metrics وTeam KPI في Details (3553 و3579–3580)، ولا يستعمله Edit.

## I. الاختبارات الحالية

**I1 — Unit/Source للتفاصيل:** tests/unit/countflow-quality.test.mjs:869–889 (فصل تفاصيل الفريق عن Preview/Edit)، و2891–2908 (أزرار Details/Preview/Edit وWorkflow).

**I2 — Unit/Source لـEdit:** tests/unit/countflow-quality.test.mjs:5640–5651 (الفورم وRPCs)، و5691–5713 (مساحة إسناد واحدة)، و5727–5740 (تفرّد Edit وربط submit).

**I3 — Unit/Source للإسناد:** tests/unit/countflow-quality.test.mjs:5279–5297 (صلاحية المشرف)، 5653–5673 (clear/roster/RPCs)، 5676–5688 (pickers)، 5854–5871 (تعيين/مسح المشرف).

**I4 — Playwright:** tests/e2e/smoke.spec.ts:3163–3190 (أدوات Details)، 3451–3720 (Overview وفتح/إغلاق Details)، 4219–4258 (المراقب)، 4467–4496 (KPI)، 4497–4530 (QA_F2 والانتقال Edit ثم Cancel)، 4806–4865 (السجل والفلاتر).

**I5 — الاختبارات التي تتأثر بالدمج:** Unit 869–889 و2891–2908 و5640–5651 و5691–5713 و5727–5740 تعتمد على الفصل الحالي. Playwright 3163–3190 و3451–3720 و4219–4258 و4497–4530 ينتظر Details ثم Edit منفصلين؛ QA_F2 يختبر الانتقال إلى Edit ثم Cancel والعودة.

## J. الكود القديم

**J1 — previewOperation:** ما زالت مستخدمة: الزر 868، الدالة 3835، وربط الحدث 6463. تفتح window.open('_blank') وتنتج تقرير طباعة؛ مختلفة عن data-operation-preview في السجل عند 3340 و3349 التي تفتح صفحة Preview.
~~~javascript
3835: async function previewOperation(){
3836: const s=state.selectedSession,p=state.project;if(!s||!p)return;
3837: const win=window.open('','_blank');if(!win)return notify('اسمح بالنوافذ المنبثقة لمعاينة وطباعة التقرير.',true);
~~~

**J2 — بقايا غير مستخدمة مؤكدة:** state.operationEditCurrentTeams وstate.operationEditCurrentManualMembers وstate.operationEditCurrentMembers تُهيأ عند 1201 وتُكتب عند 4222–4224 ولا توجد قراءات أخرى لها. كما أن canManageTeam المحلي يُحسب في selectOperation() عند 3494 ولا يُستخدم لاحقاً داخل الدالة. لم يظهر تعريف آخر من دوال Details/Edit بلا مرجع UI ضمن البحث عن openOperationDetails/openOperationEdit/saveOperationEdit/previewOperation.

## ملخص NOT FOUND / UNKNOWN

- **NOT FOUND: 2** — إجراء switch/rotate مستقل في Admin Edit (D5)، وسجل تدقيق خاص بالعملية داخل مودال Details (G4). سجل العد count_entries موجود.
- **UNKNOWN: 0** — لا توجد إجابة غير محسومة في النطاق الذي فُحص.

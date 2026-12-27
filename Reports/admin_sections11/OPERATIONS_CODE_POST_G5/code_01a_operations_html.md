# Operation Create modal + Operations register + details entry

**Source:** `countflow-admin.html` — lines 811–990.

```html
000811 |     <div id="operationCreateModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="operationCreateTitle">
000812 |      <div class="dialog-card cf-modal-wide">
000813 |       <div class="headrow"><div><h3 id="operationCreateTitle">إنشاء مهمة جرد</h3></div><button id="closeOperationCreateModalTop" type="button" class="soft">إغلاق</button></div>
000814 |       <div class="panel"><form id="sessionForm">
000815 |        <div class="fields cf-operation-create-essential">
000816 |         <div class="field"><label for="taskClient">العميل</label><select id="taskClient" required></select></div>
000817 |         <div class="field"><label for="sessionName">اسم العملية</label><input id="sessionName" required maxlength="160" placeholder="مثال: جرد يناير 2027 - فرع المعادي"></div>
000818 |         <div class="field"><label for="taskBranchLocation">الفرع</label><select id="taskBranchLocation" required><option value="">اختر الفرع</option></select><button id="manageTaskClientLocations" type="button" class="soft">إدارة فروع العميل</button></div>
000819 |         <div class="field"><label for="sessionStart">تاريخ البداية</label><input id="sessionStart" type="datetime-local" required></div>
000820 |         <div class="field"><label for="sessionTeams">الفريق</label><select id="sessionTeams" class="cf-team-select" multiple size="3"></select><small class="hint">اختر فريقاً واحداً أو أكثر. يمكنك إسناد أفراد إضافيين من الخيارات المتقدمة.</small></div>
000821 |        </div>
000822 |        <p id="taskWorkspaceNotice" class="hint" role="status" aria-live="polite">اختر فرعاً مسجلاً للعميل قبل حفظ المهمة.</p>
000823 |               <details class="cf-operation-extra" id="operationCreateAdvanced">
000824 |         <summary>خيارات متقدمة</summary>
000825 |         <div class="fields">
000826 |          <div class="field"><label for="taskSiteLocation">الموقع داخل الفرع (اختياري)</label><select id="taskSiteLocation" disabled><option value="">بدون تحديد — كامل الفرع</option></select><small class="hint" id="taskSiteHint">اختر فرعاً قائماً أولاً لعرض المواقع التابعة له.</small></div>
000827 |          <div class="field"><label for="sessionOperationType">نوع الجرد</label><select id="sessionOperationType"><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي / مفاجئ</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق ومراجعة</option><option value="other">أخرى</option></select></div>
000828 |          <div class="field"><label for="sessionOperationCode">كود العملية</label><input id="sessionOperationCode" maxlength="40" pattern="[A-Za-z0-9_-]{2,40}"></div>
000829 |          <div class="field"><label for="sessionTimezone">المنطقة الزمنية</label><select id="sessionTimezone"><option value="Africa/Cairo">القاهرة</option><option value="Asia/Riyadh">الرياض</option><option value="Asia/Dubai">دبي</option><option value="UTC">UTC</option></select></div>
000830 |          <div class="field"><label for="sessionEnd">موعد النهاية (اختياري)</label><input id="sessionEnd" type="datetime-local"></div>
000831 |          <div class="field"><label for="sessionPriority">الأولوية</label><select id="sessionPriority"><option value="1">حرجة</option><option value="2">عالية</option><option value="3" selected>عادية</option><option value="4">منخفضة</option><option value="5">لاحقاً</option></select></div>
000832 |          <div class="field"><label for="sessionMode">طريقة العد</label><select id="sessionMode"><option value="barcode">باركود</option><option value="mixed" selected>مختلط</option><option value="manual">يدوي</option></select></div>
000833 |          <div class="field full"><label for="sessionInstructions">تعليمات العملية</label><input id="sessionInstructions" maxlength="2000" placeholder="تعليمات مختصرة لفريق التنفيذ"></div>
000834 |         </div>
000835 |         <div class="cf-grid-2"><label><input id="sessionShowExpected" type="checkbox"> إظهار الرصيد الدفتري للمصرح لهم</label><label><input id="sessionCaptureImages" type="checkbox" checked> السماح بالصور</label><label><input id="sessionRequireImages" type="checkbox"> إلزام الصور</label><label><input id="sessionAllowUnknown" type="checkbox" checked> السماح بصنف غير معروف</label></div>
000836 |        </details>
000837 |        <details class="cf-operation-assignment" id="operationAdditionalMembers"><summary>إسناد أفراد إضافيين (اختياري)</summary>
000838 |         <div class="field full"><label for="sessionTeam">أفراد إضافيون</label><select id="sessionTeam" class="cf-team-select" multiple size="4"></select></div>
000839 |        </details>
000840 |        <div class="actions"><button class="primary" type="submit">إنشاء المهمة</button><button id="closeOperationCreateModal" class="soft" type="button">إلغاء</button></div>
000841 |        <p class="hint">إنشاء المهمة لا يسجل كميات ولا يرحّل مخزوناً أو قيوداً مالية.</p>
000842 |       </form></div>
000843 |      </div>
000844 |     </div>
000845 |     <section id="tab-operations" class="section">
000846 |      <div class="headrow"><div><h2>إدارة العمليات</h2></div><div class="actions"><button id="newOperationButton" data-operation-manage class="primary" type="button"><i class="fa-solid fa-plus" aria-hidden="true"></i> مهمة جديدة</button><button id="refreshOperations" class="soft" type="button">تحديث</button></div></div>
000847 |      
000848 |      <div class="panel cf-operation-filters">
000849 |       <div class="fields cf-operation-inline-filters">
000850 |        <div class="field"><label for="operationSearch">بحث في العمليات</label><input id="operationSearch" type="search" autocomplete="off" placeholder="اسم العملية أو العميل أو الفرع أو الكود…"></div>
000851 |        <div class="field"><label for="operationStatus">الحالة</label><select id="operationStatus"><option value="">كل الحالات</option><option value="planned">مخططة</option><option value="active">قيد التنفيذ</option><option value="paused">متوقفة مؤقتاً</option><option value="review">قيد المراجعة</option><option value="completed">مكتملة</option><option value="cancelled">ملغاة</option></select></div>
000852 |        <div class="field"><button id="resetOperationFilters" type="button" class="soft">مسح البحث والمرشحات</button></div>
000853 |       </div>
000854 |       <details class="cf-operation-filter-advanced">
000855 |        <summary>مرشحات إضافية</summary>
000856 |        <div class="fields cf-operation-filter-advanced-fields">
000857 |         <div class="field"><label for="operationTypeFilter">نوع الجرد</label><select id="operationTypeFilter"><option value="">كل الأنواع</option><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق</option><option value="other">أخرى</option></select></div>
000858 |         <div class="field"><label for="operationFrom">من تاريخ البداية</label><input id="operationFrom" type="date"></div>
000859 |         <div class="field"><label for="operationTo">إلى تاريخ البداية</label><input id="operationTo" type="date"></div>
000860 |        </div>
000861 |       </details>
000862 |      </div>
000863 | <div class="panel"><div class="row"><h3 class="grow">العمليات</h3><span class="pill" id="operationResultCount">0 مهمة</span></div><p id="operationQaExclusionNotice" class="hint" aria-live="polite"></p><div id="operationsTable" class="tablewrap"><div class="empty">جار تحميل سجل العمليات…</div></div><div id="operationsPager" class="actions"></div></div>
000864 |      <div id="operationDetailModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-hidden="true" aria-labelledby="operationDetailTitle">
000865 |      <div class="dialog-card cf-modal-wide cf-operation-detail-dialog">
000866 |       <div id="operationDetail">
000867 |       <div class="panel">
000868 |        <div class="headrow"><div><h3 id="operationDetailTitle">تفاصيل المهمة</h3><div class="hint" id="operationDetailMeta"></div></div><div class="actions"><button id="operationDetailClose" type="button" class="soft">إغلاق</button><button id="operationEditAssignmentOpen" type="button" class="primary">تعديل الإسناد</button><button id="operationTeamKpiOpen" type="button" class="soft" hidden>مؤشرات الفريق</button><button id="previewOperation" type="button" class="soft">معاينة / طباعة</button></div></div>
000869 |        <div class="grid"><div class="stat"><small>عمليات العد</small><strong id="operationEntryCount">0</strong></div><div class="stat"><small>أفراد المهمة</small><strong id="operationTeamCount">0</strong></div><div class="stat"><small>الأصناف النشطة</small><strong id="operationProductCount">0</strong></div><div class="stat"><small>تغطية الأصناف</small><strong id="operationCoverage">—</strong></div></div>
000870 |        <div class="cf-operation-progress" aria-live="polite"><div class="headrow"><strong>تقدم الأصناف</strong><span id="operationProgressLabel">—</span></div><div class="cf-operation-progress-track"><span id="operationProgressBar" style="width:0%"></span></div><small id="operationProgressCaption">يظهر تقدم التغطية بعد تحميل الأصناف أو الأرصدة المرجعية.</small></div>
000871 |        <div class="cf-operation-detail-facts">
000872 |         <div><small>الفرع</small><strong id="operationDetailBranch">—</strong></div>
000873 |         <div><small>المواعيد</small><strong id="operationDetailSchedule">—</strong></div>
000874 |         <div><small>المشرف</small><strong id="operationDetailSupervisor">جار تحميل البيانات…</strong></div>
000875 |         <div><small>فرق العدادات</small><strong id="operationDetailTeam">جار تحميل بيانات الفريق…</strong></div>
000876 |        </div>
000877 |       </div>
000878 |       <div class="panel hidden" id="sessionWorkflowPanel"><div id="sessionWorkflowContent"></div></div>
000879 |       <div class="panel" id="operationRecentPanel"><div class="headrow"><div><h3>آخر 10 عمليات مسح</h3></div><button id="refreshOperationRecent" type="button" class="soft">تحديث المسحات</button></div><div id="operationRecentEntries" class="tablewrap" aria-live="polite"><div class="empty">اختر مهمة لعرض أحدث المسحات.</div></div></div>
000880 |       <div class="panel" id="operationEntryLedger"><div class="headrow"><div><h3>سجل الأصناف التي تم جردها</h3></div><span class="pill" id="operationEntryPageLabel">لا توجد سجلات</span></div><div id="operationEntryTable" class="tablewrap" aria-live="polite"><div class="empty">اختر مهمة لعرض الأصناف.</div></div><div class="actions"><button id="operationEntriesPrev" type="button" class="soft" disabled>السابق</button><button id="operationEntriesNext" type="button" class="soft" disabled>التالي</button></div></div>
000881 |       <details class="cf-operation-detail-group" id="operationManagementDetails">
000882 |        <summary>الاستيراد والتقارير والتسوية</summary>
000883 |        <div class="panel" id="operationImportPanel">
000884 |         <h3>استيراد جدول الأصناف</h3>
000885 |         <p class="hint">يرتبط الرصيد المرجعي بالعملية المحددة فقط ولا ينشئ حركة مخزون.</p>
000886 |         <input id="operationImportFile" type="file" accept=".csv,.xlsx,.xls,text/csv">
000887 |         <div class="actions"><button id="operationPreviewImport" type="button" class="soft">معاينة الملف</button><button id="operationCommitImport" type="button" class="primary" disabled>اعتماد الاستيراد</button></div>
000888 |         <div id="operationImportPreview" class="hint" style="margin-top:10px"></div><div id="operationImportResult" class="hint"></div>
000889 |         <div id="operationImportHistory" class="tablewrap" style="margin-top:12px"></div><div id="operationImportDetails" style="margin-top:10px"></div>
000890 |        </div>
000891 |        <div class="panel" data-owner-only><h3>ملفات التصدير السابقة</h3>
000892 |         <div class="actions"><button id="exportOperationXlsx" data-owner-only type="button" class="soft">تقرير تشغيلي Excel</button><button id="exportClientBalance" data-owner-only type="button" class="primary" disabled>نتائج الجرد للعميل (Excel — بدون صور)</button><button id="exportOperationCsv" data-owner-only type="button" class="soft">تصدير CSV</button></div>
000893 |         <div id="operationExportHistory" class="tablewrap" style="margin-top:12px"><div class="empty">لا توجد ملفات تصدير بعد.</div></div>
000894 |        </div>
000895 |        <div class="panel"><h3>ملخص التسوية ونتائج الجرد</h3><div id="operationReconciliation" class="tablewrap"><div class="empty">لم يتم احتساب تسوية بعد.</div></div></div>
000896 |       </details>
000897 |      </div>
000898 |      </div>
000899 |     </div>
000900 |      <div id="operationTeamKpiModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="operationTeamKpiTitle"><div class="dialog-card cf-modal-wide"><div class="headrow"><div><h3 id="operationTeamKpiTitle">مؤشرات أداء فريق المهمة</h3></div><button id="closeOperationTeamKpiModal" type="button" class="soft">إغلاق</button></div><div id="operationTeamKpiStats" class="cf-operation-team-stats"></div><div id="operationTeamKpiTable" class="tablewrap"><div class="empty">اختر مؤشرات الفريق لتحميل البيانات.</div></div></div></div>
000901 | 
000902 |     </section>
000903 |     
000904 |     
000905 |     <section id="tab-operation-edit" class="section">
000906 |      <div class="headrow"><div><h2 id="operationEditTitle">تعديل العملية</h2><p id="operationEditMeta" class="hint">بيانات العملية وإسناد فريق التنفيذ.</p></div><div class="actions"><button id="operationEditBack" type="button" class="soft">← العودة إلى العمليات</button></div></div>
000907 |      <form id="operationEditForm" class="cf-operation-edit-form">
000908 |       <p id="operationEditNotice" class="cf-operation-edit-notice" role="status" aria-live="polite"></p>
000909 |       <section id="operationEditBasicSection" class="panel cf-operation-edit-section">
000910 |        <div class="headrow"><div><h3>بيانات العملية</h3><p class="hint">المعلومات الأساسية التي تحدد نطاق ومواعيد المهمة.</p></div><span id="operationEditStatus" class="pill">—</span></div>
000911 |        <div class="fields cf-operation-create-essential">
000912 |         <div class="field"><label for="operationEdittaskClient">العميل</label><select id="operationEdittaskClient" required></select></div>
000913 |         <div class="field"><label for="operationEditsessionName">اسم العملية</label><input id="operationEditsessionName" required maxlength="160" placeholder="مثال: جرد يناير 2027 - فرع المعادي"></div>
000914 |         <div class="field"><label for="operationEdittaskBranchLocation">الفرع</label><select id="operationEdittaskBranchLocation" required><option value="">اختر الفرع</option></select></div>
000915 |         <div class="field"><label for="operationEditsessionStart">تاريخ البداية</label><input id="operationEditsessionStart" type="date" required></div>
000916 |         <div class="field full"><label for="operationEditsessionInstructions">تعليمات فريق التنفيذ</label><input id="operationEditsessionInstructions" maxlength="2000" placeholder="تعليمات مختصرة وواضحة لفريق التنفيذ"></div>
000917 |        </div>
000918 |        <p id="operationEdittaskWorkspaceNotice" class="hint" role="status" aria-live="polite">نطاق العميل والفرع يحددان بيانات هذه العملية.</p>
000919 |       </section>
000920 |       <section id="operationEditTeamManagement" class="panel cf-operation-edit-section cf-operation-edit-team-management">
000921 |        <div class="headrow"><div><h3>فريق التنفيذ والإسناد</h3><p class="hint">حدد مشرفاً مسؤولاً، ثم اربط الفرق وأضف العدادات المباشرين عند الحاجة.</p></div></div>
000922 |        <div class="field full cf-operation-edit-supervisor">
000923 |         <label for="operationEditSupervisorSearch">المشرف المسؤول عن العملية</label>
000924 |         <input id="operationEditSupervisorSearch" type="search" autocomplete="off" placeholder="ابحث باسم المشرف أو اسم المستخدم…">
000925 |         <div id="operationEditSupervisorSelected" class="cf-assignment-selected" aria-live="polite"></div>
000926 |         <div id="operationEditSupervisorResults" class="cf-assignment-results" role="radiogroup" aria-label="المشرفون المؤهلون"></div>
000927 |         <select id="operationEditSupervisor" hidden aria-hidden="true"><option value="">لا يوجد مشرف محدد</option></select>
000928 |         <div class="actions"><button id="operationEditClearSupervisor" type="button" class="soft">إلغاء تكليف المشرف</button></div>
000929 |         <small id="operationEditSupervisorStatus" class="hint" role="status" aria-live="polite">اختر مشرفاً نشطاً أو اترك الاختيار فارغاً لإلغاء التكليف عند الحفظ.</small>
000930 |        </div>
000931 |        <div class="cf-operation-edit-assignment-grid">
000932 |         <div class="field">
000933 |          <label for="operationEditTeamsSearch">فرق العدادات المرتبطة بالعملية</label>
000934 |          <input id="operationEditTeamsSearch" type="search" autocomplete="off" placeholder="ابحث باسم الفريق أو الكود…">
000935 |          <div id="operationEditTeamsSelected" class="cf-assignment-selected" aria-live="polite"></div>
000936 |          <div id="operationEditTeamsResults" class="cf-assignment-results" role="group" aria-label="فرق العدادات"></div>
000937 |          <select id="operationEditsessionTeams" class="cf-team-select" multiple hidden aria-hidden="true"></select>
000938 |          <small class="hint">يمكن ربط أكثر من فريق. إزالة الاختيار تفصل الفريق عن هذه العملية فقط.</small>
000939 |         </div>
000940 |         <div class="field">
000941 |          <label>أعضاء الفرق المرتبطة حالياً</label>
000942 |          <div id="operationEditTeamRoster" class="tablewrap cf-operation-edit-roster" aria-live="polite"><div class="empty">جار تحميل أعضاء الفرق المرتبطة…</div></div>
000943 |          <small class="hint">العدّادون هنا يتبعون فرقهم؛ لا يُدار إسنادهم الفردي من هذه القائمة.</small>
000944 |         </div>
000945 |         <div class="field full">
000946 |          <label for="operationEditCountersSearch">العدادون المسندون مباشرة إلى العملية (خارج الفرق)</label>
000947 |          <input id="operationEditCountersSearch" type="search" autocomplete="off" placeholder="ابحث باسم العداد أو اسم المستخدم…">
000948 |          <div id="operationEditCountersSelected" class="cf-assignment-selected" aria-live="polite"></div>
000949 |          <div id="operationEditCountersResults" class="cf-assignment-results" role="group" aria-label="العدادون المسندون مباشرة"></div>
000950 |          <select id="operationEditsessionTeam" class="cf-team-select" multiple hidden aria-hidden="true"></select>
000951 |          <small class="hint">إزالة عداد من هنا تفصل إسناده المباشر فقط، ولا تمس عضويته أو سجلاته أو أعضاء الفرق.</small>
000952 |         </div>
000953 |        </div>
000954 |       </section>
000955 |       <details class="cf-operation-extra cf-operation-edit-advanced" id="operationEditoperationCreateAdvanced">
000956 |        <summary>إعدادات تنفيذ الجرد المتقدمة</summary>
000957 |        <div class="fields">
000958 |         <div class="field"><label for="operationEdittaskSiteLocation">الموقع داخل الفرع (اختياري)</label><select id="operationEdittaskSiteLocation" disabled><option value="">كامل الفرع</option></select><small class="hint" id="operationEdittaskSiteHint">اختر فرعاً قائماً أولاً لعرض المواقع التابعة له.</small></div>
000959 |         <div class="field"><label for="operationEditsessionOperationType">نوع الجرد</label><select id="operationEditsessionOperationType"><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي / مفاجئ</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق ومراجعة</option><option value="other">أخرى</option></select></div>
000960 |         <div class="field"><label for="operationEditsessionOperationCode">كود العملية</label><input id="operationEditsessionOperationCode" maxlength="40" pattern="[A-Za-z0-9_-]{2,40}"></div>
000961 |         <div class="field"><label for="operationEditsessionTimezone">المنطقة الزمنية</label><select id="operationEditsessionTimezone"><option value="Africa/Cairo">القاهرة</option><option value="Asia/Riyadh">الرياض</option><option value="Asia/Dubai">دبي</option><option value="UTC">UTC</option></select></div>
000962 |         <div class="field"><label for="operationEditsessionEnd">موعد النهاية (اختياري)</label><input id="operationEditsessionEnd" type="datetime-local"></div>
000963 |         <div class="field"><label for="operationEditsessionPriority">الأولوية</label><select id="operationEditsessionPriority"><option value="1">حرجة</option><option value="2">عالية</option><option value="3" selected>عادية</option><option value="4">منخفضة</option><option value="5">لاحقاً</option></select></div>
000964 |         <div class="field"><label for="operationEditsessionMode">طريقة العد</label><select id="operationEditsessionMode"><option value="barcode">باركود</option><option value="mixed" selected>مختلط</option><option value="manual">يدوي</option></select></div>
000965 |        </div>
000966 |        <div class="cf-grid-2"><label><input id="operationEditsessionShowExpected" type="checkbox"> إظهار الرصيد الدفتري للمصرح لهم</label><label><input id="operationEditsessionCaptureImages" type="checkbox" checked> السماح بالصور</label><label><input id="operationEditsessionRequireImages" type="checkbox"> إلزام الصور</label><label><input id="operationEditsessionAllowUnknown" type="checkbox" checked> السماح بصنف غير معروف</label></div>
000967 |       </details>
000968 |       <div class="actions cf-operation-edit-actions"><button class="primary" type="submit">حفظ التعديلات</button><button id="operationEditCancel" class="soft" type="button">إلغاء والعودة</button></div>
000969 |       <details id="operationEditDangerZone" class="cf-operation-danger-zone hidden">
000970 |        <summary>إجراء حساس</summary>
000971 |        <p class="hint">حذف العملية متاح للمالك فقط، وللعملية المخططة الخالية من السجلات المرتبطة.</p>
000972 |        <button id="operationEditDelete" type="button" class="danger">حذف العملية</button>
000973 |       </details>
000974 |       <p class="hint">التعديل لا يغيّر سجل العد السابق ولا يرحّل مخزوناً أو قيوداً مالية.</p>
000975 |      </form>
000976 |     </section>
000977 | <section id="tab-operation-preview" class="section">
000978 |      <div class="headrow"><div><h2>سجل العد والفروقات</h2><p class="hint" id="operationPreviewMeta">صف واحد لكل صنف · الرصيد الدفتري للصنف · العدّ الفعلي حسب نطاق الفلترة.</p></div><button id="operationPreviewBack" type="button" class="soft">← العودة إلى العمليات</button></div>
000979 |      <div class="panel cf-operation-preview-toolbar">
000980 |       <div class="cf-operation-preview-topbar">
000981 |        <div class="field grow"><label for="operationPreviewSearch">بحث ذكي بالباركود أو اسم الصنف</label><input id="operationPreviewSearch" type="search" autocomplete="off" placeholder="امسح الباركود أو اكتب اسم الصنف…"></div>
000982 |        <button id="operationPreviewCamera" type="button" class="soft">📷 كاميرا</button>
000983 |        <button id="operationPreviewCloseSession" data-owner-only type="button" class="danger">إغلاق الجلسة نهائياً</button>
000984 |        <button id="operationPreviewExcel" data-owner-only type="button" class="primary" disabled>Excel</button>
000985 |       </div>
000986 |       <div id="operationPreviewCameraPanel" class="cf-operation-preview-camera hidden">
000987 |        <div id="operationPreviewScannerMount" class="cf-operation-preview-scanner-mount"></div>
000988 |        <video id="operationPreviewCameraVideo" playsinline muted class="hidden"></video>
000989 |        <div class="actions"><span id="operationPreviewCameraStatus" class="hint" aria-live="polite">الكاميرا غير نشطة.</span><button id="operationPreviewCameraStop" type="button" class="soft">إيقاف الكاميرا</button></div>
000990 |       </div>
```

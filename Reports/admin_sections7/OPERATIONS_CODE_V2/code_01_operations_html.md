# code_01_operations_html.md

Source: countflow-admin.html:724-856 (verbatim; 133 lines)

```html
    <div id="operationCreateModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="operationCreateTitle">
     <div class="dialog-card cf-modal-wide">
      <div class="headrow"><div><h3 id="operationCreateTitle">إنشاء مهمة جرد</h3></div><button id="closeOperationCreateModalTop" type="button" class="soft">إغلاق</button></div>
      <div class="panel"><form id="sessionForm">
       <div class="fields cf-operation-create-essential">
        <div class="field"><label for="taskClient">العميل</label><select id="taskClient" required></select></div>
        <div class="field"><label for="sessionName">اسم العملية</label><input id="sessionName" required maxlength="160" placeholder="مثال: جرد يناير 2027 - فرع المعادي"></div>
        <div class="field"><label for="taskBranchLocation">الفرع</label><select id="taskBranchLocation" required><option value="">اختر الفرع</option></select><button id="manageTaskClientLocations" type="button" class="soft">إدارة فروع العميل</button></div>
        <div class="field"><label for="sessionStart">تاريخ البداية</label><input id="sessionStart" type="datetime-local" required></div>
        <div class="field"><label for="sessionTeams">الفريق</label><select id="sessionTeams" class="cf-team-select" multiple size="3"></select><small class="hint">اختر فريقاً واحداً أو أكثر. يمكنك إسناد أفراد إضافيين من الخيارات المتقدمة.</small></div>
       </div>
       <p id="taskWorkspaceNotice" class="hint" role="status" aria-live="polite">اختر فرعاً مسجلاً للعميل قبل حفظ المهمة.</p>
              <details class="cf-operation-extra" id="operationCreateAdvanced">
        <summary>خيارات متقدمة</summary>
        <div class="fields">
         <div class="field"><label for="taskSiteLocation">الموقع داخل الفرع (اختياري)</label><select id="taskSiteLocation" disabled><option value="">بدون تحديد — كامل الفرع</option></select><small class="hint" id="taskSiteHint">اختر فرعاً قائماً أولاً لعرض المواقع التابعة له.</small></div>
         <div class="field"><label for="sessionOperationType">نوع الجرد</label><select id="sessionOperationType"><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي / مفاجئ</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق ومراجعة</option><option value="other">أخرى</option></select></div>
         <div class="field"><label for="sessionOperationCode">كود العملية</label><input id="sessionOperationCode" maxlength="40" pattern="[A-Za-z0-9_-]{2,40}"></div>
         <div class="field"><label for="sessionTimezone">المنطقة الزمنية</label><select id="sessionTimezone"><option value="Africa/Cairo">القاهرة</option><option value="Asia/Riyadh">الرياض</option><option value="Asia/Dubai">دبي</option><option value="UTC">UTC</option></select></div>
         <div class="field"><label for="sessionEnd">موعد النهاية (اختياري)</label><input id="sessionEnd" type="datetime-local"></div>
         <div class="field"><label for="sessionPriority">الأولوية</label><select id="sessionPriority"><option value="1">حرجة</option><option value="2">عالية</option><option value="3" selected>عادية</option><option value="4">منخفضة</option><option value="5">لاحقاً</option></select></div>
         <div class="field"><label for="sessionMode">طريقة العد</label><select id="sessionMode"><option value="barcode">باركود</option><option value="mixed" selected>مختلط</option><option value="manual">يدوي</option></select></div>
         <div class="field full"><label for="sessionInstructions">تعليمات العملية</label><input id="sessionInstructions" maxlength="2000" placeholder="تعليمات مختصرة لفريق التنفيذ"></div>
        </div>
        <div class="cf-grid-2"><label><input id="sessionShowExpected" type="checkbox"> إظهار الرصيد الدفتري للمصرح لهم</label><label><input id="sessionCaptureImages" type="checkbox" checked> السماح بالصور</label><label><input id="sessionRequireImages" type="checkbox"> إلزام الصور</label><label><input id="sessionAllowUnknown" type="checkbox"> السماح بصنف غير معروف</label></div>
       </details>
       <details class="cf-operation-assignment" id="operationAdditionalMembers"><summary>إسناد أفراد إضافيين (اختياري)</summary>
        <div class="field full"><label for="sessionTeam">أفراد إضافيون</label><select id="sessionTeam" class="cf-team-select" multiple size="4"></select></div>
       </details>
       <div class="actions"><button class="primary" type="submit">إنشاء المهمة</button><button id="closeOperationCreateModal" class="soft" type="button">إلغاء</button></div>
       <p class="hint">إنشاء المهمة لا يسجل كميات ولا يرحّل مخزوناً أو قيوداً مالية.</p>
      </form></div>
     </div>
    </div>
    <section id="tab-operations" class="section">
     <div class="headrow"><div><h2>إدارة العمليات</h2></div><div class="actions"><button id="newOperationButton" data-operation-manage class="primary" type="button"><i class="fa-solid fa-plus" aria-hidden="true"></i> مهمة جديدة</button><button id="refreshOperations" class="soft" type="button">تحديث</button></div></div>
     <div class="grid"><div class="stat"><small>قيد التنفيذ</small><strong id="kActiveOperations">0</strong></div><div class="stat"><small>مخططة / متوقفة</small><strong id="kPendingOperations">0</strong></div><div class="stat"><small>قيد المراجعة</small><strong id="kReviewOperations">0</strong></div><div class="stat"><small>إجمالي المهام</small><strong id="kAllOperations">0</strong></div></div>
     <div class="panel cf-operation-filters">
      <div class="fields cf-operation-primary-filters">
       <div class="field"><label for="operationSearch">بحث بالعميل أو الفرع أو اسم المهمة أو الكود</label><input id="operationSearch" type="search" autocomplete="off" placeholder="اكتب اسم العميل أو المهمة أو الفرع…"></div>
       <div class="field"><label for="operationStatus">حالة المهمة</label><select id="operationStatus"><option value="">كل الحالات</option><option value="planned">مخططة</option><option value="active">قيد التنفيذ</option><option value="paused">متوقفة مؤقتاً</option><option value="review">قيد المراجعة</option><option value="completed">مكتملة</option><option value="cancelled">ملغاة</option></select></div>
      </div>
      <details class="cf-operation-advanced"><summary>تصفية متقدمة</summary>
       <div class="fields">
        <div class="field"><label for="operationTypeFilter">نوع الجرد</label><select id="operationTypeFilter"><option value="">كل الأنواع</option><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق</option><option value="other">أخرى</option></select></div>
        <div class="field"><label for="operationFrom">من تاريخ الإنشاء</label><input id="operationFrom" type="date"></div>
        <div class="field"><label for="operationTo">إلى تاريخ الإنشاء</label><input id="operationTo" type="date"></div>
       </div><div class="actions"><button id="resetOperationFilters" type="button" class="soft">مسح المرشحات</button></div>
      </details>
     </div>
     <div class="panel"><div class="row"><h3 class="grow">سجل جميع المهام</h3><span class="pill" id="operationResultCount">0 مهمة</span></div><p id="operationQaExclusionNotice" class="hint" aria-live="polite"></p><div id="operationsTable" class="tablewrap"><div class="empty">جار تحميل سجل العمليات…</div></div><div id="operationsPager" class="actions"></div></div>
     <div id="operationDetailModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-hidden="true" aria-labelledby="operationDetailTitle">
     <div class="dialog-card cf-modal-wide cf-operation-detail-dialog">
      <div id="operationDetail">
      <div class="panel">
       <div class="headrow"><div><h3 id="operationDetailTitle">تفاصيل المهمة</h3><div class="hint" id="operationDetailMeta"></div></div><div class="actions"><button id="operationDetailClose" type="button" class="soft">إغلاق</button><button id="operationTeamManageOpen" type="button" class="soft">إدارة الفريق</button><button id="operationTeamKpiOpen" type="button" class="soft" hidden>مؤشرات الفريق</button><button id="previewOperation" type="button" class="soft">معاينة / طباعة</button><button id="exportOperationXlsx" data-owner-only type="button" class="soft">تقرير تشغيلي Excel</button><button id="exportClientBalance" data-owner-only type="button" class="primary" disabled>نتائج الجرد للعميل (Excel — بدون صور)</button><button id="exportOperationCsv" data-owner-only type="button" class="soft">CSV</button></div></div>
       <div class="grid"><div class="stat"><small>عمليات العد</small><strong id="operationEntryCount">0</strong></div><div class="stat"><small>أفراد المهمة</small><strong id="operationTeamCount">0</strong></div><div class="stat"><small>الأصناف النشطة</small><strong id="operationProductCount">0</strong></div><div class="stat"><small>تغطية الأصناف</small><strong id="operationCoverage">—</strong></div></div>
       <div class="cf-operation-progress" aria-live="polite"><div class="headrow"><strong>تقدم الأصناف</strong><span id="operationProgressLabel">—</span></div><div class="cf-operation-progress-track"><span id="operationProgressBar" style="width:0%"></span></div><small id="operationProgressCaption">يظهر تقدم التغطية بعد تحميل الأصناف أو الأرصدة المرجعية.</small></div>
       <div class="cf-operation-detail-facts">
        <div><small>الفرع</small><strong id="operationDetailBranch">—</strong></div>
        <div><small>المواعيد</small><strong id="operationDetailSchedule">—</strong></div>
        <div><small>الفريق</small><strong id="operationDetailTeam">جار تحميل بيانات الفريق…</strong></div>
       </div>
      </div>
      <div class="panel hidden" id="sessionWorkflowPanel"><div id="sessionWorkflowContent"></div></div>
      <div class="panel" id="operationRecentPanel"><div class="headrow"><div><h3>آخر 10 عمليات مسح</h3></div><button id="refreshOperationRecent" type="button" class="soft">تحديث المسحات</button></div><div id="operationRecentEntries" class="tablewrap" aria-live="polite"><div class="empty">اختر مهمة لعرض أحدث المسحات.</div></div></div>
      <div class="panel" id="operationEntryLedger"><div class="headrow"><div><h3>سجل الأصناف التي تم جردها</h3></div><span class="pill" id="operationEntryPageLabel">لا توجد سجلات</span></div><div id="operationEntryTable" class="tablewrap" aria-live="polite"><div class="empty">اختر مهمة لعرض الأصناف.</div></div><div class="actions"><button id="operationEntriesPrev" type="button" class="soft" disabled>السابق</button><button id="operationEntriesNext" type="button" class="soft" disabled>التالي</button></div></div>
      <details class="cf-operation-detail-group" id="operationManagementDetails"><summary>الفريق والاستيراد وإعدادات المهمة</summary>
       <div class="split">
       <div class="panel" id="operationSupervisorPanel">
        <h3>المشرف المسؤول عن العملية</h3>
        <div class="field"><label for="operationAddSupervisor">مشرف مرتبط بهذا التكليف</label><select id="operationAddSupervisor"><option value="">لا يوجد مشرف محدد</option></select></div>
        <div class="actions"><button id="operationAssignSupervisor" type="button" class="primary">حفظ تكليف المشرف</button><button id="operationClearSupervisor" type="button" class="soft">إلغاء تكليف المشرف</button></div>
        <div id="operationSupervisorStatus" class="hint" style="margin-top:8px" aria-live="polite">لا يوجد مشرف محدد لهذه العملية.</div>
       </div>
       <div class="panel">
        <h3>الفرق المسندة لهذه العملية</h3>
        <div class="field"><label for="operationAddTeam">إضافة فريق جاهز</label><select id="operationAddTeam"><option value="">اختر فريقاً</option></select></div>
        <button id="operationAssignTeam" type="button" class="primary">إسناد الفريق إلى العملية</button>
        <div id="operationTeamAssignments" class="tablewrap" style="margin-top:12px"><div class="empty">لا توجد فرق مسندة.</div></div>
        <hr style="margin:16px 0;border-color:var(--line)">
        <h3>إسناد أفراد إضافيين</h3>
        <div class="field"><label>إضافة مستخدم مسجل في التكليف</label><select id="operationAddMember"><option value="">اختر المستخدم</option></select></div>
        <button id="operationAssignMember" type="button" class="soft">إضافة إلى العملية</button>
        <div id="operationTeamList" class="tablewrap" style="margin-top:12px"><div class="empty">لا يوجد فريق مسند بعد.</div></div>
       </div>
       <div class="panel">
        <h3>استيراد جدول الأصناف</h3>
        <p class="hint">يرتبط الرصيد المرجعي بالعملية المحددة فقط ولا ينشئ حركة مخزون.</p>
        <input id="operationImportFile" type="file" accept=".csv,.xlsx,.xls,text/csv">
        <div class="actions"><button id="operationPreviewImport" type="button" class="soft">معاينة الملف</button><button id="operationCommitImport" type="button" class="primary" disabled>اعتماد الاستيراد</button></div>
        <div id="operationImportPreview" class="hint" style="margin-top:10px"></div><div id="operationImportResult" class="hint"></div>
        <div id="operationImportHistory" class="tablewrap" style="margin-top:12px"></div><div id="operationImportDetails" style="margin-top:10px"></div>
       </div>
      </div>
      <div class="panel" data-owner-only><h3>ملفات التصدير السابقة</h3><div id="operationExportHistory" class="tablewrap"><div class="empty">لا توجد ملفات تصدير بعد.</div></div></div>
      <div class="panel"><h3>ملخص التسوية ونتائج الجرد</h3><div id="operationReconciliation" class="tablewrap"><div class="empty">لم يتم احتساب تسوية بعد.</div></div></div>
       </details>
     </div>
     </div>
    </div>
     <div id="operationTeamKpiModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="operationTeamKpiTitle"><div class="dialog-card cf-modal-wide"><div class="headrow"><div><h3 id="operationTeamKpiTitle">مؤشرات أداء فريق المهمة</h3></div><button id="closeOperationTeamKpiModal" type="button" class="soft">إغلاق</button></div><div id="operationTeamKpiStats" class="cf-operation-team-stats"></div><div id="operationTeamKpiTable" class="tablewrap"><div class="empty">اختر مؤشرات الفريق لتحميل البيانات.</div></div></div></div>
<details id="ownerOperationsTools" class="panel cf-owner-operations-tools" data-owner-only>
     <summary>سجل العد والفروقات</summary>
     <div class="cf-owner-operations-content">
     <div class="headrow"><div><h3>إدارة سجلات العد</h3></div>
      <div class="actions" style="margin-top:0"><span id="ownerCockpitSecurityState" class="pill ok">تم التحقق من هوية المالك</span><button id="ownerCockpitRefresh" type="button" class="soft">تحديث اللوحة</button></div>
     </div>
     <div class="cf-owner-cockpit-kpis">
      <div class="stat"><small>إجمالي سجلات العد</small><strong id="ownerCockpitTotalCount">—</strong><span class="hint">كل العمليات المسجلة</span></div>
      <div class="stat"><small>سجلات بدون صنف مرتبط</small><strong id="ownerCockpitUnknownCount">—</strong><span class="hint">باركود غير معروف أو سياق غير محلول</span></div>
      <div class="stat"><small>ملفات التكليف</small><strong id="ownerCockpitProjectCount">—</strong><span class="hint">ضمن المنصة</span></div>
      <div class="stat"><small>عمليات الجرد</small><strong id="ownerCockpitSessionCount">—</strong><span class="hint">ضمن المنصة</span></div>
     </div>
     <div class="panel">
      <div class="headrow"><div><h3>سجل العد المركزي</h3></div><span id="ownerCockpitPageLabel" class="pill">—</span></div>
      <div class="cf-owner-cockpit-filters">
       <div class="field"><label for="ownerCockpitProjectFilter">ملف التكليف</label><select id="ownerCockpitProjectFilter"><option value="">كل الملفات</option></select></div>
       <div class="field"><label for="ownerCockpitSessionFilter">عملية الجرد</label><select id="ownerCockpitSessionFilter"><option value="">كل العمليات</option></select></div>
       <div class="field"><label for="ownerCockpitSearch">بحث بالباركود</label><input id="ownerCockpitSearch" type="search" maxlength="100" placeholder="باركود الصنف أو الباركود الخام"></div>
       <button id="ownerCockpitApplyFilters" type="button" class="primary">تطبيق</button><button id="ownerCockpitClearFilters" type="button" class="soft">مسح الفلاتر</button>
      </div>
      
      <span id="ownerCockpitLedgerStatus" class="sr-only" role="status" aria-live="polite">لم يبدأ تحميل سجل العد.</span>
      <div id="ownerCockpitTable" class="tablewrap cf-owner-cockpit-ledger" aria-live="polite"><div class="empty">جارٍ تحميل سجل العد عند فتح اللوحة.</div></div>
      <div class="cf-owner-cockpit-pager"><div><button id="ownerCockpitPrev" type="button" class="soft" disabled>السابق</button><button id="ownerCockpitNext" type="button" class="soft" disabled>التالي</button><span id="ownerCockpitPagerLabel" class="hint">—</span></div><span class="hint">50 سجلاً في الصفحة</span></div>
     </div>
     <div class="panel">
      <div class="headrow"><div><h3>لوحة فروقات الرصيد المتوقع</h3></div>
       <div class="field" style="min-width:min(360px,100%)"><label for="ownerCockpitVarianceSession">عملية الجرد</label><select id="ownerCockpitVarianceSession"><option value="">اختر عملية لعرض الفروقات</option></select></div></div>
      <div id="ownerCockpitVarianceSummary" class="cf-owner-cockpit-variance-kpis"><div class="stat"><small>المتوقع</small><strong>—</strong></div><div class="stat"><small>المعدود</small><strong>—</strong></div><div class="stat"><small>الفرق</small><strong>—</strong></div><div class="stat"><small>التغطية</small><strong>—</strong></div></div>
      <div class="cf-owner-cockpit-note">الرصيد المتوقع Snapshot محمي بعد بدء العد أو التسوية. لا توجد أوامر تعديل للأرصدة المرجعية في لوحة المالك؛ تعديل سجل العد لا يغيّر ملف الرصيد المتوقع.</div>
      <div id="ownerCockpitVarianceTable" class="tablewrap" style="margin-top:12px"><div class="empty">اختر عملية جرد لعرض فروقات المواقع.</div></div>
```


# HTML — Operations Edit post-G8

## KPI modal tied to Edit
Source: `countflow-admin.html:864-864`

```html
     <div id="operationTeamKpiModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="operationTeamKpiTitle"><div class="dialog-card cf-modal-wide"><div class="headrow"><div><h3 id="operationTeamKpiTitle">مؤشرات أداء فريق المهمة</h3></div><button id="closeOperationTeamKpiModal" type="button" class="soft">إغلاق</button></div><div id="operationTeamKpiStats" class="cf-operation-team-stats"></div><div id="operationTeamKpiTable" class="tablewrap"><div class="empty">اختر مؤشرات الفريق لتحميل البيانات.</div></div></div></div>
```

## Complete tab-operation-edit section
Source: `countflow-admin.html:869-943`

```html
    <section id="tab-operation-edit" class="section">
     <div class="headrow cf-operation-edit-header"><div><h2 id="operationEditTitle">العملية</h2><p id="operationEditClientName" class="hint">العميل: —</p><p id="operationEditMeta" class="hint">بيانات العملية وإسناد فريق التنفيذ.</p></div><div class="actions"><button id="operationEditPreview" type="button" class="soft">👁 معاينة</button><button id="operationEditMode" type="button" class="primary">تعديل</button><button id="operationEditSave" type="submit" form="operationEditForm" class="primary hidden">حفظ</button><button id="operationEditCancelMode" type="button" class="soft hidden">إلغاء</button><button id="operationEditBack" type="button" class="soft">← العودة إلى العمليات</button></div></div>
     <form id="operationEditForm" class="cf-operation-edit-form">
      <p id="operationEditNotice" class="cf-operation-edit-notice" role="status" aria-live="polite"></p>
      <section id="operationEditBasicSection" class="panel cf-operation-edit-section">
       <div class="headrow"><div><h3>بيانات العملية</h3><p class="hint">المعلومات الأساسية التي تحدد نطاق ومواعيد المهمة.</p></div><span id="operationEditStatus" class="pill">—</span></div>
       <div class="fields cf-operation-create-essential">
        
        <div class="field"><label for="operationEditsessionName">اسم العملية</label><input id="operationEditsessionName" required maxlength="160" placeholder="مثال: جرد يناير 2027 - فرع المعادي"></div>
        <div class="field"><label for="operationEdittaskBranchLocation">الفرع</label><select id="operationEdittaskBranchLocation" required><option value="">اختر الفرع</option></select></div>
        <div class="field"><label for="operationEditsessionStart">تاريخ البداية</label><input id="operationEditsessionStart" type="date" required></div>
        <div class="field full"><label for="operationEditsessionInstructions">تعليمات فريق التنفيذ</label><input id="operationEditsessionInstructions" maxlength="2000" placeholder="تعليمات مختصرة وواضحة لفريق التنفيذ"></div>
       </div>
       <p id="operationEdittaskWorkspaceNotice" class="hint" role="status" aria-live="polite">نطاق العميل والفرع يحددان بيانات هذه العملية.</p>
      </section>
      <section id="operationEditTeamManagement" class="panel cf-operation-edit-section cf-operation-edit-team-management">
       <div class="headrow"><div><h3>فريق التنفيذ والإسناد</h3><p class="hint">حدد مشرفاً مسؤولاً، ثم اربط الفرق وأضف العدادات المباشرين عند الحاجة.</p></div></div>
       <div class="field full cf-operation-edit-supervisor">
        <label for="operationEditSupervisorSearch">المشرف المسؤول عن العملية</label>
        <input id="operationEditSupervisorSearch" type="search" autocomplete="off" placeholder="ابحث باسم المشرف أو اسم المستخدم…">
        <div id="operationEditSupervisorSelected" class="cf-assignment-selected" aria-live="polite"></div>
        <div id="operationEditSupervisorResults" class="cf-assignment-results" role="radiogroup" aria-label="المشرفون المؤهلون"></div>
        <select id="operationEditSupervisor" hidden aria-hidden="true"><option value="">لا يوجد مشرف محدد</option></select>
        <div class="actions"><button id="operationEditClearSupervisor" type="button" class="soft">إلغاء تكليف المشرف</button></div>
        <small id="operationEditSupervisorStatus" class="hint" role="status" aria-live="polite">اختر مشرفاً نشطاً أو اترك الاختيار فارغاً لإلغاء التكليف عند الحفظ.</small>
       </div>
       <div class="cf-operation-unified-counters">
<div class="headrow"><div><h3>العدادون المسندون للعملية</h3><p class="hint">قائمة واحدة تجمع العدادات القادمة من الفرق والإسناد المباشر.</p></div><span id="operationEditUnifiedCounterCount" class="pill">0</span></div>
<div id="operationEditTeamRoster" class="tablewrap cf-operation-edit-roster" aria-live="polite"><div class="empty">جار تحميل قائمة العدادات الموحدة…</div></div>
<div class="actions"><button id="operationEditAddCounter" type="button" class="soft">+ إضافة عداد</button></div>
<div id="operationEditAddCounterPanel" class="panel hidden" style="margin-top:10px"><div class="field"><label for="operationEditUnifiedCounterSearch">البحث بين عدادات المشروع المؤهلين</label><input id="operationEditUnifiedCounterSearch" type="search" autocomplete="off" placeholder="اسم العداد أو اسم المستخدم…"></div><div id="operationEditUnifiedCounterResults" class="cf-assignment-results"></div></div>
<div id="operationEditSwitchPanel" class="panel hidden" style="margin-top:10px"><div class="headrow"><div><h4>تبديل العداد</h4><p id="operationEditSwitchCurrent" class="hint"></p></div><button id="operationEditSwitchCancel" type="button" class="soft">إلغاء</button></div><div class="field"><label for="operationEditSwitchSearch">العداد البديل من عضويات المشروع</label><input id="operationEditSwitchSearch" type="search" autocomplete="off" placeholder="ابحث عن عداد بديل…"></div><div id="operationEditSwitchResults" class="cf-assignment-results"></div></div>
<details id="operationEditTeamLinkTools" class="cf-operation-extra" style="margin-top:12px"><summary>+ ربط فريق عدادات</summary><div class="field"><label for="operationEditTeamsSearch">فرق العدادات المتاحة في المشروع</label><input id="operationEditTeamsSearch" type="search" autocomplete="off" placeholder="ابحث باسم الفريق أو الكود…"></div><div id="operationEditTeamsSelected" class="cf-assignment-selected" aria-live="polite"></div><div id="operationEditTeamsResults" class="cf-assignment-results" role="group" aria-label="فرق العدادات"></div><select id="operationEditsessionTeams" class="cf-team-select" multiple hidden aria-hidden="true"></select><small class="hint">أفراد الفرق المرتبطة يظهرون تلقائياً في القائمة الموحدة.</small></details>
</div>
</section><section id="operationEditKpiPanel" class="panel cf-operation-edit-section">
<div class="headrow"><div><h3>مؤشرات العملية</h3><p class="hint">مؤشرات قراءة فقط وفق بيانات الجلسة.</p></div><button id="operationTeamKpiOpen" type="button" class="soft" hidden>مؤشرات كل عداد</button></div>
<div class="grid"><div class="stat"><small>عمليات العد</small><strong id="operationEntryCount">0</strong></div><div class="stat"><small>أفراد العملية</small><strong id="operationTeamCount">0</strong></div><div class="stat"><small>الأصناف النشطة</small><strong id="operationProductCount">0</strong></div><div class="stat"><small>تغطية الأصناف</small><strong id="operationCoverage">—</strong></div></div>
<div class="cf-operation-progress" aria-live="polite"><div class="headrow"><strong>تقدم الأصناف</strong><span id="operationProgressLabel">—</span></div><div class="cf-operation-progress-track"><span id="operationProgressBar" style="width:0%"></span></div><small id="operationProgressCaption">يظهر تقدم التغطية بعد تحميل الأصناف أو الأرصدة المرجعية.</small></div>
</section><div class="panel hidden" id="sessionWorkflowPanel"><div id="sessionWorkflowContent"></div></div>
       
       <div class="panel" id="operationImportPanel">
        <h3>استيراد جدول الأصناف</h3>
        <p class="hint">يرتبط الرصيد المرجعي بالعملية المحددة فقط ولا ينشئ حركة مخزون.</p>
        <input id="operationImportFile" type="file" accept=".csv,.xlsx,.xls,text/csv">
        <div class="actions"><button id="operationPreviewImport" type="button" class="soft">معاينة الملف</button><button id="operationCommitImport" type="button" class="primary" disabled>اعتماد الاستيراد</button></div>
        <div id="operationImportPreview" class="hint" style="margin-top:10px"></div><div id="operationImportResult" class="hint"></div>
        <div id="operationImportHistory" class="tablewrap" style="margin-top:12px"></div><div id="operationImportDetails" style="margin-top:10px"></div>
       </div>
       <div class="panel" id="operationExportPanel" data-owner-only><h3>ملفات التصدير السابقة</h3>
        <div class="actions"><button id="exportOperationXlsx" data-owner-only type="button" class="soft">تقرير تشغيلي Excel</button><button id="exportClientBalance" data-owner-only type="button" class="primary" disabled>نتائج الجرد للعميل (Excel — بدون صور)</button><button id="exportOperationCsv" data-owner-only type="button" class="soft">تصدير CSV</button></div>
        <div id="operationExportHistory" class="tablewrap" style="margin-top:12px"><div class="empty">لا توجد ملفات تصدير بعد.</div></div>
       </div>
       <div class="panel"><h3>ملخص التسوية ونتائج الجرد</h3><div id="operationReconciliation" class="tablewrap"><div class="empty">لم يتم احتساب تسوية بعد.</div></div></div>
      <details class="cf-operation-extra cf-operation-edit-advanced" id="operationEditoperationCreateAdvanced">
       <summary>إعدادات تنفيذ الجرد المتقدمة</summary>
       <div class="fields">
        <div class="field"><label for="operationEdittaskSiteLocation">الموقع داخل الفرع (اختياري)</label><select id="operationEdittaskSiteLocation" disabled><option value="">كامل الفرع</option></select><small class="hint" id="operationEdittaskSiteHint">اختر فرعاً قائماً أولاً لعرض المواقع التابعة له.</small></div>
        <div class="field"><label for="operationEditsessionOperationType">نوع الجرد</label><select id="operationEditsessionOperationType"><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي / مفاجئ</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق ومراجعة</option><option value="other">أخرى</option></select></div>
        <div class="field"><label for="operationEditsessionOperationCode">كود العملية</label><input id="operationEditsessionOperationCode" maxlength="40" pattern="[A-Za-z0-9_-]{2,40}"></div>
        <div class="field"><label for="operationEditsessionTimezone">المنطقة الزمنية</label><select id="operationEditsessionTimezone"><option value="Africa/Cairo">القاهرة</option><option value="Asia/Riyadh">الرياض</option><option value="Asia/Dubai">دبي</option><option value="UTC">UTC</option></select></div>
        <div class="field"><label for="operationEditsessionEnd">موعد النهاية (اختياري)</label><input id="operationEditsessionEnd" type="datetime-local"></div>
        <div class="field"><label for="operationEditsessionPriority">الأولوية</label><select id="operationEditsessionPriority"><option value="1">حرجة</option><option value="2">عالية</option><option value="3" selected>عادية</option><option value="4">منخفضة</option><option value="5">لاحقاً</option></select></div>
        <div class="field"><label for="operationEditsessionMode">طريقة العد</label><select id="operationEditsessionMode"><option value="barcode">باركود</option><option value="mixed" selected>مختلط</option><option value="manual">يدوي</option></select></div>
       </div>
       <div class="cf-grid-2"><label><input id="operationEditsessionShowExpected" type="checkbox"> إظهار الرصيد الدفتري للمصرح لهم</label><label><input id="operationEditsessionCaptureImages" type="checkbox" checked> السماح بالصور</label><label><input id="operationEditsessionRequireImages" type="checkbox"> إلزام الصور</label><label><input id="operationEditsessionAllowUnknown" type="checkbox" checked> السماح بصنف غير معروف</label></div>
      </details>
      <div class="actions cf-operation-edit-actions"><button class="primary" type="submit">حفظ التعديلات</button><button id="operationEditCancel" class="soft" type="button">إلغاء والعودة</button></div>
      <details id="operationEditDangerZone" class="cf-operation-danger-zone hidden">
       <summary>إجراء حساس</summary>
       <p class="hint">حذف العملية متاح للمالك فقط، وللعملية المخططة الخالية من السجلات المرتبطة.</p>
       <button id="operationEditDelete" type="button" class="danger">حذف العملية</button>
      </details>
      <p class="hint">التعديل لا يغيّر سجل العد السابق ولا يرحّل مخزوناً أو قيوداً مالية.</p>
     </form>
    </section>
```

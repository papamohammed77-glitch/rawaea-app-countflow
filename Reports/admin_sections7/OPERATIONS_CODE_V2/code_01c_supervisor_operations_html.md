# code_01c_supervisor_operations_html.md

Source: Countflow-supervisor.html:43-65 (verbatim; 23 lines)

```html
<div class="tabs nav-tabs" role="tablist" aria-label="أقسام مشرف الجرد" aria-orientation="horizontal"><button class="active" id="tabBtn-today" data-tab="today" role="tab" aria-selected="true" aria-controls="tab-today" tabindex="0"><i class="fa-solid fa-calendar-day" aria-hidden="true"></i> اليوم</button><button id="tabBtn-operations" data-tab="operations" role="tab" aria-selected="false" aria-controls="tab-operations" tabindex="-1"><i class="fa-solid fa-list-check" aria-hidden="true"></i> العمليات</button><button id="tabBtn-team" data-tab="team" role="tab" aria-selected="false" aria-controls="tab-team" tabindex="-1"><i class="fa-solid fa-people-group" aria-hidden="true"></i> الفريق</button><button id="tabBtn-kpis" data-tab="kpis" role="tab" aria-selected="false" aria-controls="tab-kpis" tabindex="-1"><i class="fa-solid fa-chart-line" aria-hidden="true"></i> مؤشرات الأداء</button></div>
<div id="tab-today" role="tabpanel" aria-labelledby="tabBtn-today" tabindex="0">
 <div class="panel"><div class="row"><b class="grow">العملية المحددة</b><span class="pill" id="selectedOperationStatus">لا توجد عملية</span></div><div id="selectedOperationSummary" class="muted mini">لا توجد عملية محددة.</div></div>
 <div class="panel"><div class="row"><b class="grow"><i class="fa-solid fa-calendar-day" aria-hidden="true"></i> عمليات اليوم والجارية</b><span class="pill" id="todayCount">0</span></div><div id="todayOperations" class="op-grid"><div class="heat-empty">لا توجد عمليات اليوم أو عمليات جارية.</div></div></div>
 <div class="panel"><div class="row"><b class="grow">تقدم العملية</b><strong id="progressText">0 / 0</strong></div><div class="bar"><i id="progressBar" style="width:0%"></i></div><small class="muted" id="progressHint"></small></div>
 <div class="panel" id="heatmapPanel">
  <div class="row"><b class="grow"><i class="fa-solid fa-map-location-dot" aria-hidden="true"></i> تغطية المواقع</b><span class="pill" id="heatmapSummary">بانتظار الجلسة</span><button class="soft" id="refreshHeatmap" type="button">تحديث</button></div>
  <div class="heat-toolbar"><input id="heatmapSearch" placeholder="بحث عن موقع"><select id="heatmapFilter" aria-label="حالة تغطية المواقع"><option value="all">كل الحالات</option><option value="complete">مكتمل</option><option value="in_progress">قيد التنفيذ</option><option value="not_started">لم يبدأ</option><option value="unexpected">أصناف غير متوقعة</option><option value="no_baseline">بلا رصيد دفتري</option></select><button class="soft hidden" id="heatmapClear" type="button">إلغاء التصفية</button></div>
  <div id="heatmapGrid" class="heatmap-grid"><div class="heat-empty">لا توجد بيانات تغطية.</div></div>
 </div>
</div>
<div id="tab-operations" class="hidden" role="tabpanel" aria-labelledby="tabBtn-operations" tabindex="0">
 <div class="panel"><div class="row"><b class="grow">العمليات</b><span class="pill" id="operationCount">0</span></div><div class="heat-toolbar"><input id="operationSearch" type="search" placeholder="بحث باسم العملية أو الكود أو الموقع"><select id="operationStatusFilter" aria-label="حالة العملية"><option value="all">كل الحالات</option><option value="planned">مخططة</option><option value="active">قيد التنفيذ</option><option value="paused">متوقفة مؤقتاً</option><option value="review">قيد المراجعة</option><option value="completed">مكتملة</option><option value="cancelled">ملغاة</option></select></div><div id="operationsList" class="op-grid"><div class="heat-empty">لا توجد عمليات.</div></div></div>
</div>
<div id="tab-team" class="hidden" role="tabpanel" aria-labelledby="tabBtn-team" tabindex="0">
 <div class="panel"><div class="row"><b class="grow">الفريق في العملية المحددة</b><span class="pill" id="teamSessionStatus">لا توجد عملية</span></div><div id="assignmentList" class="muted mini">لا توجد عملية محددة.</div></div>
 <div class="split">
  <div class="panel"><h3>إسناد عضو</h3><div class="field"><label>المندوب</label><select id="assignMember"></select></div><div class="field"><label>الموقع / الرف</label><select id="assignLocation" disabled></select><small id="assignLocationScopeHint" class="muted">اختر عملية لعرض المواقع ضمن نطاقها.</small></div><button class="primary" id="assignTask" disabled>إسناد للعملية</button></div>
  <div class="panel"><h3>أعضاء التكليف</h3><div id="membersList"></div></div>
 </div>
 <div class="panel"><b>حضور الفريق والأجهزة</b><div id="teamPulse" class="scroll"></div></div>
 <div class="panel" id="shelfImagesPanel"><div class="row"><b class="grow"><i class="fa-solid fa-camera" aria-hidden="true"></i> صور الأرفف</b><button class="soft" id="refreshShelfImages" type="button">تحديث</button></div><div id="shelfImagesList" class="shelf-images-grid" aria-live="polite"><div class="heat-empty">لا توجد عملية محددة.</div></div></div>
 <div class="panel" id="pendingIntakesPanel" aria-live="polite">
```


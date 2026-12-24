# Supervisor HTML — verbatim markup

Source: Countflow-supervisor.html lines 1–2, 24, 34–91 and 1199. Inline JS and CSS are in separate verbatim files.

~~~html
<!doctype html>
<html lang="ar" dir="rtl"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="theme-color" content="#111827"><link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin><link href="https://fonts.googleapis.com/css2?family=Cairo:wght@400;500;600;700;800;900&display=swap" rel="stylesheet"><link rel="manifest" href="./countflow-supervisor.webmanifest"><meta name="apple-mobile-web-app-capable" content="yes"><meta name="apple-mobile-web-app-status-bar-style" content="black-translucent"><link rel="apple-touch-icon" href="./countflow-counter-180.png"><title>CountFlow Supervisor | مشرف الجرد</title><link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/7.3.1/css/all.min.css"><link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/sweetalert2@11.26.25/dist/sweetalert2.min.css"><script>
</script><script src="https://cdn.jsdelivr.net/npm/sweetalert2@11.26.25/dist/sweetalert2.all.min.js"></script><script src="./countflow-core.js"></script>
</style></head><body>
<header><div><b><i class="fa-solid fa-tower-broadcast" aria-hidden="true"></i> CountFlow Supervisor</b></div><div style="text-align:left"><div id="who">غير متصل</div><small id="connection">● انتظار الاتصال</small><br><button id="installApp" class="soft" type="button" style="display:inline-flex;margin-top:7px"><i class="fa-solid fa-download" aria-hidden="true"></i> تثبيت التطبيق</button><button id="logout" class="soft" style="display:none;margin-top:7px">تسجيل الخروج</button></div></header>
<main>
<section id="login" class="panel login"><h2>دخول مشرف الجرد</h2><div class="field"><label>البريد الإلكتروني</label><input id="email" type="email" autocomplete="username"></div><div class="field"><label>كلمة المرور</label><input id="password" type="password" autocomplete="current-password"></div><button class="primary" id="loginBtn" style="width:100%">تسجيل الدخول</button><button id="loginLogoutBtn" type="button" class="soft" style="display:none;width:100%;margin-top:8px">تبديل الحساب / تسجيل الخروج</button><p class="muted" id="loginError" role="alert" aria-live="assertive"></p></section>
<!-- Developer architecture: project identity is the security boundary; a session becomes active only after explicit selection. -->
 <section id="app" class="hidden">
<div id="supervisorNoMembership" class="panel hidden" role="status" aria-live="polite"><p>لا توجد مهام مسندة إليك حالياً.</p></div>
<div class="panel"><div class="row"><div class="grow"><small class="muted">مشروع الجرد</small><h2 id="projectTitle" style="margin:3px 0">—</h2><small id="projectCode" class="muted"></small></div><select id="projectSelect" style="max-width:260px;padding:10px;border:1px solid var(--line);border-radius:10px"></select><select id="monitorSessionSelect" aria-label="جلسة المتابعة" style="max-width:260px;padding:10px;border:1px solid var(--line);border-radius:10px"><option value="">لا توجد عملية محددة</option></select></div></div>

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
  <div class="row"><b class="grow"><i class="fa-solid fa-triangle-exclamation" aria-hidden="true"></i> سجلات ميدانية تحتاج استكمال</b><span class="pill" id="pendingIntakeCount">0</span><button class="soft" id="refreshPendingIntakes" type="button">تحديث</button></div>
  <!-- LEGACY CAPTURE PATH: count_pending_intakes is still resolved by the Control app. Keep this supervisor view read-only until old intake records are migrated/reconciled and every dependency is verified. New Counter unknown entries are stored directly in count_entries. -->
  <p class="pending-field-note">لن تدخل هذه السجلات الرصيد المعتمد قبل استكمالها من تطبيق المراقبة.</p>
  <div id="pendingIntakesRows"><div class="heat-empty">اختر عملية لعرض سجلاتها.</div></div>
 </div>
 <section id="unknownCountEntriesPanel" class="panel" aria-labelledby="unknownCountEntriesTitle"><div class="row"><b class="grow" id="unknownCountEntriesTitle">باركودات غير معروفة</b><span id="unknownCountEntriesCount" class="pill">0</span></div><div id="unknownCountEntriesRows" aria-live="polite"><div class="muted">جارٍ تحميل السجلات…</div></div></section>
</div>
<div id="tab-kpis" class="hidden" role="tabpanel" aria-labelledby="tabBtn-kpis" tabindex="0">
 <div class="panel"><b>ملخص المشروع</b><div class="grid" style="margin-top:12px"><div class="stat"><small>أعضاء نشطون</small><b id="activeMembers">0</b></div><div class="stat"><small>أصناف المشروع</small><b id="productTotal">0</b></div><div class="stat"><small>مواقع المشروع</small><b id="locationTotal">0</b></div></div></div>
 <div class="panel"><div class="row"><b class="grow">مؤشرات العملية</b><button class="soft" id="refreshKpis" type="button">تحديث</button></div><div id="kpiSummary" class="kpi-grid"><div class="heat-empty">لا توجد عملية محددة.</div></div></div>
 <div class="panel"><div class="row"><b class="grow">نشاط العد</b><span class="pill" id="liveBadge">مزامنة دورية</span><button class="soft" id="refreshLive" type="button">تحديث النشاط</button></div><div class="grid" style="grid-template-columns:repeat(2,minmax(0,1fr));margin-top:10px"><div class="stat"><small>عمليات اليوم</small><b id="liveToday">0</b></div><div class="stat"><small>آخر دقيقة</small><b id="liveMinute">0</b></div></div></div>
 <div class="panel"><b>أداء أعضاء الفريق</b><div id="memberKpiTable" class="scroll"><div class="heat-empty">لا توجد بيانات أداء.</div></div></div>
 <div class="panel"><div class="row"><b class="grow">آخر عمليات العد</b></div><div class="scroll"><table><thead><tr><th>الوقت</th><th>المندوب</th><th>الصنف</th><th>الموقع</th><th>الكمية</th><th>الوحدة</th><th>الحالة</th><th>الدليل</th></tr></thead><tbody id="liveRows"></tbody></table></div></div>
 <div class="panel"><div class="row"><b class="grow">التنبيهات</b></div><div id="alertsList" class="scroll muted">لا توجد تنبيهات.</div></div>
</div>


</section></main><div id="entryDetailModal" class="cf-modal hidden" role="dialog" aria-modal="true" aria-labelledby="entryDetailTitle">
 <section class="cf-modal-card">
  <div class="cf-modal-head"><div class="grow"><h2 id="entryDetailTitle" style="margin:0">تفاصيل الصنف في العملية</h2><small id="entryDetailMeta" class="muted">بيانات العد المسجلة لهذه العملية</small></div><button type="button" class="soft" id="closeEntryDetails">إغلاق</button></div>
  <div class="cf-detail-filters"><input id="entryDetailSearch" type="search" placeholder="بحث في الباركود أو الملاحظات"><select id="entryDetailLocation"><option value="">كل المواقع</option></select><select id="entryDetailMember"><option value="">كل أفراد الفريق</option></select><button type="button" class="soft" id="refreshEntryDetails">تحديث</button></div>
  <div id="entryDetailTable" class="cf-detail-scroll" aria-live="polite"><div class="heat-empty">لا توجد تفاصيل محددة.</div></div>
  <div class="row" style="justify-content:space-between;margin-top:12px"><small id="entryDetailPageInfo" class="muted">—</small><div class="row"><button type="button" class="soft" id="entryDetailPrev" disabled>السابق</button><button type="button" class="soft" id="entryDetailNext" disabled>التالي</button></div></div>
 </section>
</div>
<div id="rotationModal" class="cf-modal hidden" role="dialog" aria-modal="true" aria-labelledby="rotationTitle"><section class="cf-modal-card" style="max-width:520px"><div class="cf-modal-head"><div class="grow"><h2 id="rotationTitle" style="margin:0">إراحة أو تبديل عضو</h2><small id="rotationMemberMeta" class="muted"></small></div><button type="button" class="soft" id="closeRotation">إغلاق</button></div><div class="field"><label>العضو البديل</label><select id="replacementMember"></select></div><div class="row"><button type="button" class="primary" id="confirmRotation">تبديل العضو</button><button type="button" class="soft" id="pauseOnly">إراحة فقط</button></div></section></div><div id="toast" class="toast hidden" role="status" aria-live="polite"></div>
</script></body></html>
~~~

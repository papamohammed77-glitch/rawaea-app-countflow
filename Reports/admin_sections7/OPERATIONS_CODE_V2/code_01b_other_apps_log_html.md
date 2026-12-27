# code_01b_other_apps_log_html.md

Source: countflow.html:311-355 (verbatim; 45 lines)

```html
 <div class="row"><b class="grow">سجلي</b><button type="button" class="soft" id="refreshMyLogBtn">تحديث</button></div>
 <div id="myLogUnknownSummary"></div><div id="myLogCards" class="my-log-groups" aria-live="polite"><div class="my-log-empty">لا توجد نتائج جرد محفوظة لهذه العملية بعد.</div></div>
</div></div>
<div id="myLogDetailModal" class="my-log-modal hidden" role="presentation"><section class="my-log-dialog" role="dialog" aria-modal="true" aria-labelledby="myLogDetailTitle">
 <div class="my-log-dialog-head"><strong id="myLogDetailTitle">تفاصيل الصنف</strong><button type="button" class="soft" id="myLogDetailClose" aria-label="إغلاق التفاصيل">إغلاق</button></div>
 <div id="myLogDetailContent"></div><div class="my-log-dialog-foot"><small id="myLogDraftStatus" class="my-log-draft-status" role="status" aria-live="polite">اختر إجراءً؛ سيُنشأ حدث تصحيح مستقل.</small></div>
</section></div>
 <div id="tab-completed" class="hidden">
 <div id="completedOperationsPanel" class="panel">
  <div class="row"><b class="grow">العمليات التي أُغلقت وأُنجزت وكانت مسندة إليك</b><button type="button" class="soft" id="refreshCompletedOperations">تحديث</button></div>
  <div id="completedOperationsList" class="completed-operations-list" aria-live="polite"><div class="muted">جارٍ تحميل العمليات المكتملة…</div></div>
 </div>
 <div id="completedResultsPanel" class="panel hidden">
  <div class="row"><button type="button" class="soft" id="completedResultsBackBtn">العودة للعمليات المكتملة</button><b class="grow" id="completedResultsTitle">نتائج العملية</b></div>
  <p class="muted" id="completedResultsSummary">عرض تاريخي للقراءة فقط.</p>
  <div id="completedResultsList" class="counter-results" aria-live="polite"><div class="muted">اختر عملية لعرض نتائجها.</div></div>
  <div class="counter-results-footer"><small class="muted" id="completedResultsRangeLabel">لا توجد إدخالات</small><button type="button" class="soft" id="completedLoadMoreBtn" disabled>تحميل نتائج أخرى</button></div>
 </div>
</div>
<div id="tab-account" class="hidden">
 <div class="panel">
  <div class="row"><b class="grow">حسابي</b><span class="pill">ملف شخصي</span></div>
  <div class="account-profile-grid">
   <div><small>الاسم</small><strong id="accountName">—</strong></div>
   <div><small>البريد الإلكتروني</small><strong id="accountEmail">—</strong></div>
   <div><small>الدور</small><strong id="accountRole">—</strong></div>
   <div><small>حالة العضوية</small><strong id="accountMembershipStatus">—</strong></div>
   <div><small>المشروع</small><strong id="accountProject">—</strong></div>
   <div><small>حالة الجهاز</small><strong id="accountDevice">—</strong></div>
   <div><small>الاتصال</small><strong id="accountConnection">—</strong></div>
   <div><small>آخر مزامنة ناجحة على هذا الجهاز</small><strong id="accountLastSync">—</strong></div>
   <div><small>عمليات تنتظر المزامنة</small><strong id="accountPendingQueue">0</strong></div>
   <div><small>العملية المفتوحة</small><strong id="accountCurrentOperation">—</strong></div>
  </div>
  
  <div class="counter-install-card"><strong>تثبيت التطبيق على هذا الجهاز</strong><button type="button" class="counter-install-action" data-counter-install><i class="fa-solid fa-download" aria-hidden="true"></i><span>تثبيت التطبيق</span></button><small class="counter-install-note hidden" data-counter-install-note role="status" aria-live="polite"></small></div>
  <button type="button" class="danger" id="accountLogoutBtn">تسجيل الخروج</button>
 </div>
</div>
</div><!-- /#counterWorkbench -->
<nav id="counterBottomNav" class="counter-bottom-nav hidden" aria-label="التنقل الرئيسي لمسؤول الجرد">
 <button type="button" class="active" data-tab="today" aria-controls="todayView" aria-current="page"><i class="fa-solid fa-calendar-day" aria-hidden="true"></i><span>اليوم</span></button>
 <button type="button" data-tab="count" aria-controls="tab-count"><i class="fa-solid fa-barcode" aria-hidden="true"></i><span>الجرد</span></button>
 <button type="button" data-tab="history" aria-controls="tab-history"><i class="fa-solid fa-clipboard-list" aria-hidden="true"></i><span>سجلي</span></button>
 <button type="button" data-tab="completed" aria-controls="tab-completed"><i class="fa-solid fa-circle-check" aria-hidden="true"></i><span>العمليات المكتملة</span></button>
```


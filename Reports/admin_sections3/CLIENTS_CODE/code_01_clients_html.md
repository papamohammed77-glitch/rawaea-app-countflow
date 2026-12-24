# Clients tab — HTML

**Source:** `countflow-admin.html`  
**Source blob:** `5d8a574127e323e63b8f761ab913a95459606563`

## Owner-only navigation trigger

**Source line:** `368`

```html
     <button class="nav" data-tab="clients" data-short="عم" data-icon="building" data-owner-only type="button">دليل العملاء</button>
```

## Tab shell, summary, filters, list host and pagination host

**Source lines:** `428-452`

```html
<section id="tab-clients" class="section" data-owner-only>
 <div class="headrow">
  <div><h2>دليل العملاء</h2></div>
  <div class="actions">
   <button id="clientRefresh" class="soft" type="button"><i class="fa-solid fa-rotate" aria-hidden="true"></i> تحديث</button>
   <button id="clientAdd" class="primary" type="button"><i class="fa-solid fa-plus" aria-hidden="true"></i> عميل جديد</button>
  </div>
 </div>
 <div class="cf-client-summary" aria-label="ملخص دليل العملاء">
  <article><small>إجمالي العملاء</small><strong id="clientSummaryTotal">0</strong><span>جميع الحالات</span></article>
  <article><small>عملاء نشطون</small><strong id="clientSummaryActive">0</strong><span>متاحون للتكليفات الجديدة</span></article>
  <article><small>موقوفون</small><strong id="clientSummarySuspended">0</strong><span>محفوظون دون حذف</span></article>
  <article><small>مديرو عملاء نشطون</small><strong id="clientSummaryManagers">0</strong><span>حسابات إدارية مرتبطة</span></article>
 </div>
 <div class="panel cf-client-directory">
  <div class="cf-client-toolbar">
   <div class="field"><label for="clientSearch">البحث الذكي</label><input id="clientSearch" type="search" inputmode="search" autocomplete="off" maxlength="80" placeholder="اسم العميل، الكود، النشاط، الهاتف، البريد أو اسم المدير…"></div>
   <div class="field"><label for="clientStatusFilter">حالة العميل</label><select id="clientStatusFilter"><option value="all">كل الحالات</option><option value="active">نشط</option><option value="suspended">موقوف</option><option value="archived">مؤرشف</option></select></div>
   <div class="cf-client-filter-actions"><button id="clientClearFilters" class="soft" type="button">مسح البحث والمرشحات</button></div>
  </div>
  <div class="cf-client-list-meta"><span id="clientResultCount" class="hint" aria-live="polite">جار تحميل دليل العملاء…</span></div>
  <div id="clientList" class="tablewrap" aria-live="polite" aria-busy="false"></div>
  <div id="clientPagination" class="cf-client-pagination"></div>
 </div>
</section>
```

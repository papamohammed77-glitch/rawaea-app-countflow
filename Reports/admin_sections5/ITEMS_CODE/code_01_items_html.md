# Code 01 — Items tab HTML
> Verbatim source excerpts from main; no app source edits.
### countflow-admin.html:388-388

```html
     <button class="nav" data-tab="products" data-short="صن" data-icon="boxes-stacked" type="button">الأصناف</button>
```

### countflow-admin.html:480-535

```html
    <section id="tab-products" class="section"><div class="headrow"><div><h2>دليل الأصناف</h2></div></div><div id="itemsListWorkspace"><div class="panel cf-catalog-toolbar">
 <div class="cf-catalog-primary-actions"><div><b>إدارة الأصناف</b></div>
 <div class="actions"><button id="catalogImportOpen" type="button" class="primary">استيراد</button><button id="catalogAddProduct" class="soft" type="button">إضافة صنف</button></div></div>
 <div class="cf-catalog-search-row">
  <div class="field full"><label for="catalogSearch">بحث بالاسم أو كود الصنف أو الباركود</label><input id="catalogSearch" type="search" autocomplete="off" maxlength="100" placeholder="اكتب اسم الصنف أو كوده أو امسح الباركود…"></div>
 </div>
 <details id="catalogWorkspaceSelector" class="cf-catalog-tools cf-catalog-search-manager" style="margin-top:8px">
  <summary><span>إدارة البحث والتصفية<small id="catalogFilterSummary" aria-live="polite">كل الأصناف · بيانات المؤسسة المحددة · الأصناف النشطة</small></span></summary>
  <div class="cf-catalog-tools-content cf-catalog-search-row">
   <div class="field"><label for="catalogClientScope">المؤسسة</label><select id="catalogClientScope"><option value="">بدون تحديد مؤسسة</option></select></div>
   <div class="field"><label for="catalogMode">عرض الأصناف</label><select id="catalogMode"><option value="global">كل الأصناف</option><option value="project">أصناف التكليف الحالي</option></select></div>
   <div class="field"><label for="catalogCategoryFilter">التصنيف</label><input id="catalogCategoryFilter" placeholder="كل التصنيفات"></div>
   <div class="field"><label for="catalogStatusFilter">الحالة</label><select id="catalogStatusFilter"><option value="active">النشطة</option><option value="all">الكل</option><option value="inactive">الموقوفة</option></select></div>
  </div>
 </details>
 <div class="row cf-catalog-actions"><span id="catalogResultCount" class="hint grow" aria-live="polite">جار تحميل الأصناف…</span><button id="catalogResetFilters" class="soft" type="button">إعادة ضبط</button><button id="catalogRefresh" class="soft" type="button">تحديث</button></div>
</div><div class="panel"><div id="itemsTable" class="tablewrap"><div class="empty">جار تحميل الأصناف…</div></div><div id="itemsPagination" class="row" style="justify-content:space-between;margin-top:12px"></div></div><div id="catalogGlobalView"></div><!-- ENGINEERING INVARIANT: project catalog products are durable master records. Closing a count session must never delete them; each count session remains a separate operation over the retained project catalog. -->
<div id="projectProductsView" class="hidden"><div id="projectProductScopeNotice" class="empty hidden" role="status">اختر ملف تكليف من المحدد أعلى النظام لعرض أصنافه واستيرادها أو تحريرها.</div><div id="projectProductsContent">
     <div class="headrow"><div><p class="hint">أصناف ملف التكليف المحدد.</p></div><div class="actions"><span class="pill" id="productCount">0 صنف</span><button id="projectCatalogExport" type="button" class="soft">تصدير CSV</button></div></div>
     
     
     
    </div></div></div><div id="catalogProductEditor" class="hidden">
 <div class="headrow"><div><h2 id="itemEditorTitle">إضافة صنف</h2></div><button id="itemEditorClose" class="soft" type="button">العودة إلى القائمة</button></div>
 <form id="itemEditorForm">
  <input id="itemId" type="hidden"><input id="itemProjectProductId" type="hidden"><input id="itemSku" type="hidden"><input id="itemImagePath" type="hidden">
  <div class="panel cf-catalog-editor-panel"><div class="fields">
   <div class="field full"><label for="itemName">اسم الصنف *</label><input id="itemName" required maxlength="240" autocomplete="off"></div>
   <div class="field full cf-catalog-barcode-field"><label for="itemBarcode">كود الصنف *</label><div class="cf-catalog-barcode-entry"><input id="itemBarcode" required inputmode="text" maxlength="120" autocomplete="off" placeholder="كود الصنف"><div class="cf-catalog-barcode-actions"><button id="itemCameraOpen" type="button" class="soft cf-camera-icon-button" aria-label="فتح كاميرا كود الصنف"><i class="fa-solid fa-camera" aria-hidden="true"></i></button></div></div><div id="itemBarcodeStatus" class="cf-catalog-barcode-status" data-state="empty" role="status" aria-live="polite"></div></div>
   <div class="field"><label for="itemCountingMethod">طريقة العد *</label><select id="itemCountingMethod" required><option value="count">عدد</option><option value="mass">وزن</option><option value="volume">حجم</option></select></div>
   <div class="field"><label for="itemBaseUnit">وحدة الأساس *</label><select id="itemBaseUnit" required><option value="">اختر وحدة الأساس</option></select></div>
   <div class="field full"><label for="itemCategory">التصنيف</label><select id="itemCategory"><option value="">بدون تصنيف</option></select></div>
   <div class="field full"><label for="itemImageFile">صورة الصنف (اختياري)</label><input id="itemImageFile" type="file" accept="image/jpeg,image/png"><div id="itemImagePreview" class="product-image-preview hidden"><img id="itemImagePreviewImg" alt="معاينة صورة الصنف"><div class="grow"><b id="itemImagePreviewTitle">صورة الصنف</b><p id="itemImagePreviewNote" class="hint sr-only">ستحفظ الصورة في مساحة CountFlow الخاصة.</p><button id="itemImageClear" type="button" class="danger">إزالة الصورة</button></div></div></div>
  </div></div>
  <div class="panel cf-catalog-editor-panel"><h3>الوحدات البديلة (اختياري)</h3><!-- UNIT INVARIANT: factor_to_base is the count of base units represented by one alternative unit. --><div id="itemUnitsEditor" class="product-unit-list"></div><button id="itemAddUnit" type="button" class="soft">إضافة وحدة بديلة</button></div>
  <div id="itemClientFields" class="panel hidden"><h3>بيانات المؤسسة (اختياري)</h3><div class="fields"><div class="field"><label for="itemClientSku">كود الصنف لدى المؤسسة</label><input id="itemClientSku" maxlength="100"></div><div class="field"><label for="itemClientBarcode">باركود المؤسسة</label><input id="itemClientBarcode" inputmode="text" maxlength="120"></div><div class="field full"><label for="itemClientName">اسم الصنف لدى المؤسسة</label><input id="itemClientName" maxlength="240"></div></div></div>
  <div class="panel"><div class="actions"><button id="itemSaveButton" class="primary" type="submit">حفظ الصنف</button><button id="itemCancelButton" class="soft" type="button">إلغاء</button></div></div>
 </form>
</div>
<div id="itemCameraModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="itemCameraTitle"><div class="dialog-card cf-modal-wide"><div class="headrow"><div><h3 id="itemCameraTitle">مسح الباركود</h3><p id="itemCameraStatus" class="hint sr-only" role="status" aria-live="polite"></p></div><button id="itemCameraClose" class="soft" type="button">إغلاق</button></div><video id="itemCameraVideo" playsinline muted aria-label="معاينة مسح كود الصنف" style="width:100%;max-height:60vh;background:#111;border-radius:12px"></video></div></div>
</section>
<div id="itemsImportModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="itemsImportTitle"><div class="dialog-card cf-modal-wide"><div class="headrow"><div><h3 id="itemsImportTitle">استيراد الأصناف</h3><p id="itemsImportContext" class="hint">حدد العميل قبل بدء الاستيراد.</p></div><button id="itemsImportClose" type="button" class="soft">إغلاق</button></div><div id="itemsImportModalContent"><div id="clientCatalogImportContext" class="hidden"><details class="cf-catalog-tools" id="clientCatalogImportTools" data-owner-only><summary><span>استيراد الأصناف <small>مواءمة أصناف المؤسسة بالكتالوج العام</small></span></summary><div class="cf-catalog-tools-content"><div class="panel"><h3>استيراد الأصناف</h3><p id="clientCatalogImportTarget" class="hint">الصنف المطابق يُربط دون تعديل بياناته العامة؛ الصنف الناقص يُنشأ ثم يُربط بالمؤسسة.</p><div class="fields"><div class="field"><label for="clientCatalogImportFile">ملف أصناف المؤسسة (CSV / XLSX)</label><input id="clientCatalogImportFile" type="file" accept=".csv,.xlsx,text/csv,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"></div></div><div class="actions"><button id="clientCatalogImportPreview" type="button" class="soft">قراءة الملف ومعاينة الأعمدة</button><button id="clientCatalogImportCommit" type="button" class="primary" disabled>استيراد وربط الأصناف</button><button id="clientCatalogImportReset" type="button" class="soft">إلغاء الملف</button></div><div id="clientCatalogImportMapping" class="hidden" style="margin-top:12px"></div><div id="clientCatalogImportPreviewText" class="hint" style="margin-top:10px"></div><div id="clientCatalogImportProgress" class="hint" style="margin-top:10px" aria-live="polite">لم يبدأ الاستيراد</div><div style="height:8px;background:#e8edf3;border-radius:99px;overflow:hidden;margin-top:6px"><div id="clientCatalogImportProgressFill" style="height:100%;width:0%;background:#2563eb;transition:width .15s"></div></div><div id="clientCatalogImportSummary" class="cf-catalog-import-summary"></div><div id="clientCatalogImportErrors" class="tablewrap" style="margin-top:10px"></div></div></div></details></div><div id="projectProductImportContext" class="hidden"><details class="cf-catalog-tools" id="projectProductImportTools"><summary><span>استيراد أصناف من ملف <small>CSV / XLSX / XLS · مطابقة الحقول ومعاينة النتائج وسجل الدفعات</small></span></summary><div class="cf-catalog-tools-content"><div class="panel">
      <h3>استيراد الأصناف من Excel / CSV</h3>
      <p class="hint">استيراد بيانات الأصناف لا ينشئ حركات مخزون.</p>
      <div class="fields">
       <div class="field"><label for="productImportFile">ملف الأصناف</label><input id="productImportFile" type="file" accept=".xlsx,.xls,.csv,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet,application/vnd.ms-excel,text/csv"></div>
       <div class="field"><label for="productImportSession">جلسة ربط الكميات والمواقع المرجعية (اختياري)</label><select id="productImportSession"><option value="">بيانات الأصناف فقط</option></select></div>
      </div>
      <div class="actions"><button id="productImportPreviewBtn" type="button" class="soft">قراءة الملف ومعاينة الأعمدة</button><button id="productImportCommitBtn" type="button" class="primary" disabled>اعتماد الاستيراد</button><button id="productImportResetBtn" type="button" class="soft">إلغاء الملف الحالي</button></div>
      <div id="productImportMapping" class="hidden" style="margin-top:12px"></div>
      <div id="productImportPreview" class="hint" style="margin-top:12px"></div>
      <div id="productImportResult" class="hint" style="margin-top:10px"></div>
      <div id="productImportHistory" class="tablewrap" style="margin-top:14px"><div class="empty">اختر تكليفاً لعرض سجل الاستيراد.</div></div>
      <div id="productImportDetails" class="tablewrap" style="margin-top:10px"></div>
     </div>
     </div></details></div></div></div></div>
```

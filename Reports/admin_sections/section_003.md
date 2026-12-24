# Lines 499-747 (Total 249)
499:       <summary><i class="fa-solid fa-chart-column" aria-hidden="true"></i> عرض تفاصيل إضافية</summary>
500:       <div class="cf-overview-more-content">
501:        <div class="cf-overview-section-heading"><div><h3>مؤشرات إضافية للمنصة</h3></div></div>
502:        <div class="cf-overview-secondary-kpis">
503:         <article><span class="cf-secondary-icon"><i class="fa-solid fa-check-double" aria-hidden="true"></i></span><div><small>عمليات مكتملة</small><strong id="overviewCompletedTotal">0</strong></div></article>
504:         <article><span class="cf-secondary-icon"><i class="fa-solid fa-users-gear" aria-hidden="true"></i></span><div><small>إسنادات نشطة</small><strong id="overviewAssignmentsTotal">0</strong></div></article>
505:         <article><span class="cf-secondary-icon"><i class="fa-solid fa-location-dot" aria-hidden="true"></i></span><div><small>تغطية المواقع</small><strong id="overviewLocationCoverage">—</strong></div></article>
506:         <article><span class="cf-secondary-icon"><i class="fa-solid fa-user-check" aria-hidden="true"></i></span><div><small>أفراد مسندون لعمليات نشطة</small><strong id="overviewAssignedPeople">0</strong></div></article>
507:         <article><span class="cf-secondary-icon"><i class="fa-solid fa-clock" aria-hidden="true"></i></span><div><small>آخر نشاط عدّ</small><strong id="overviewLastActivity">—</strong></div></article>
508:        </div>
509: 
510:        <div class="cf-overview-section-heading cf-overview-project-heading"><div><h3>تفاصيل مساحة العمل النشطة</h3></div></div>
511:        <div class="cf-overview-project-kpis">
512:         <article><small>ملفات التكليف ضمن نطاقك</small><strong id="kProjects">0</strong></article>
513:         <article><small>أصناف مساحة العمل النشطة</small><strong id="kProducts">0</strong></article>
514:         <article><small>أعضاء مساحة العمل النشطة</small><strong id="kMembers">0</strong></article>
515:         <article><small>مهام مساحة العمل النشطة</small><strong id="kSessions">0</strong></article>
516:        </div>
517: 
518:        <section class="panel cf-overview-performance-panel">
519:         <div class="cf-overview-panel-heading"><div><h3>أداء المهام وتغطية الأصناف حسب التصفية</h3></div><span class="cf-overview-panel-icon"><i class="fa-solid fa-chart-column" aria-hidden="true"></i></span></div>
520:         <div id="overviewPerformanceChart" class="cf-overview-performance-table" aria-live="polite"><div class="empty">جارٍ تحميل بيانات الأداء…</div></div>
521:        </section>
522: 
523:        <div class="cf-overview-project-details">
524:         <section class="panel"><div class="cf-overview-panel-heading"><div><h3>ملخص مساحة العمل النشطة</h3></div></div><div id="projectSummary" class="empty">اختر ملف تكليف لعرض ملخصه.</div></section>
525:         <section class="panel"><div class="cf-overview-panel-heading"><div><h3>آخر المهام في مساحة العمل النشطة</h3></div></div><div id="recentSessions" class="empty">لا توجد جلسات بعد.</div></section>
526:        </div>
527: 
528:        <section class="panel cf-overview-quicklinks">
529:         <div class="cf-overview-panel-heading"><div><h3>التطبيقات المرتبطة</h3></div></div>
530:         <div class="cf-overview-links">
531:          <a class="link" href="./Countflow-supervisor.html"><i class="fa-solid fa-people-group" aria-hidden="true"></i> المشرف</a>
532:          <a class="link" href="./countflow.html"><i class="fa-solid fa-barcode" aria-hidden="true"></i> العد الميداني</a>
533:          <a class="link" href="./countflow-control.html"><i class="fa-solid fa-tower-broadcast" aria-hidden="true"></i> المراقبة والمراجعة</a>
534:         </div>
535:        </section>
536:       </div>
537:      </details>
538:     </section>
539: <section id="tab-clients" class="section" data-owner-only>
540:  <div class="headrow">
541:   <div><h2>دليل العملاء</h2></div>
542:   <div class="actions">
543:    <button id="clientRefresh" class="soft" type="button"><i class="fa-solid fa-rotate" aria-hidden="true"></i> تحديث</button>
544:    <button id="clientAdd" class="primary" type="button"><i class="fa-solid fa-plus" aria-hidden="true"></i> عميل جديد</button>
545:   </div>
546:  </div>
547:  <div class="cf-client-summary" aria-label="ملخص دليل العملاء">
548:   <article><small>إجمالي العملاء</small><strong id="clientSummaryTotal">0</strong><span>جميع الحالات</span></article>
549:   <article><small>عملاء نشطون</small><strong id="clientSummaryActive">0</strong><span>متاحون للتكليفات الجديدة</span></article>
550:   <article><small>موقوفون</small><strong id="clientSummarySuspended">0</strong><span>محفوظون دون حذف</span></article>
551:   <article><small>مديرو عملاء نشطون</small><strong id="clientSummaryManagers">0</strong><span>حسابات إدارية مرتبطة</span></article>
552:  </div>
553:  <div class="panel cf-client-directory">
554:   <div class="cf-client-toolbar">
555:    <div class="field"><label for="clientSearch">البحث الذكي</label><input id="clientSearch" type="search" inputmode="search" autocomplete="off" maxlength="80" placeholder="اسم العميل، الكود، النشاط، الهاتف، البريد أو اسم المدير…"></div>
556:    <div class="field"><label for="clientStatusFilter">حالة العميل</label><select id="clientStatusFilter"><option value="all">كل الحالات</option><option value="active">نشط</option><option value="suspended">موقوف</option><option value="archived">مؤرشف</option></select></div>
557:    <div class="cf-client-filter-actions"><button id="clientClearFilters" class="soft" type="button">مسح البحث والمرشحات</button></div>
558:   </div>
559:   <div class="cf-client-list-meta"><span id="clientResultCount" class="hint" aria-live="polite">جار تحميل دليل العملاء…</span></div>
560:   <div id="clientList" class="tablewrap" aria-live="polite" aria-busy="false"></div>
561:   <div id="clientPagination" class="cf-client-pagination"></div>
562:  </div>
563: </section>
564: <section id="tab-projects" class="section hidden" aria-hidden="true"><div class="headrow"><div><h2>ملفات التكليف ومشاريع العملاء</h2></div></div>
565:      <div class="split"><div class="panel"><h3>إنشاء ملف تكليف والعملية الأولى</h3><form id="projectForm">
566:       <div class="field" data-owner-only><label for="projectClient">العميل</label><select id="projectClient" required><option value="">اختر العميل</option></select></div>
567:       <div class="fields">
568:        <div class="field"><label for="projectName">اسم المشروع</label><input id="projectName" required maxlength="160"></div><div class="field"><label for="projectCode">كود المشروع</label><input id="projectCode" required maxlength="40" pattern="[A-Za-z0-9_-]{2,40}"></div>
569:        <div class="field"><label for="operationName">اسم العملية</label><input id="operationName" required maxlength="160"></div><div class="field"><label for="operationCode">كود العملية</label><input id="operationCode" maxlength="40" pattern="[A-Za-z0-9_-]{2,40}"></div>
570:        <div class="field"><label for="operationType">نوع العملية</label><select id="operationType"><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي / مفاجئ</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق ومراجعة</option><option value="other">أخرى</option></select></div>
571:        <div class="field"><label for="branchName">الفرع / الموقع الرئيسي</label><input id="branchName" required maxlength="120"></div><div class="field"><label for="branchCode">كود الفرع</label><input id="branchCode" required maxlength="40"></div>
572:        <div class="field"><label for="operationStart">بداية التنفيذ</label><input id="operationStart" type="datetime-local"></div><div class="field"><label for="operationEnd">نهاية التنفيذ</label><input id="operationEnd" type="datetime-local"></div>
573:        <div class="field"><label for="operationTimezone">المنطقة الزمنية</label><select id="operationTimezone"><option value="Africa/Cairo">القاهرة</option><option value="Asia/Riyadh">الرياض</option><option value="Asia/Dubai">دبي</option><option value="UTC">UTC</option></select></div>
574:        <div class="field"><label for="operationPriority">الأولوية</label><select id="operationPriority"><option value="1">حرجة</option><option value="2">عالية</option><option value="3" selected>عادية</option><option value="4">منخفضة</option><option value="5">لاحقاً</option></select></div>
575:        <div class="field"><label for="operationMode">طريقة العد</label><select id="operationMode"><option value="barcode">باركود</option><option value="mixed" selected>مختلط</option><option value="manual">يدوي</option></select></div>
576:        <div class="field"><label for="operationInstructions">تعليمات الفريق</label><input id="operationInstructions" maxlength="2000"></div>
577:       </div>
578:       <div class="cf-grid-2"><label><input id="showExpectedQuantity" type="checkbox"> إظهار الرصيد الدفتري</label><label><input id="captureImages" type="checkbox" checked> السماح بالصور</label><label><input id="requireImages" type="checkbox"> إلزام الصور</label><label><input id="allowUnknownProducts" type="checkbox"> قبول الأصناف غير المعروفة</label></div>
579:       <div class="actions"><button class="primary">إنشاء ملف التكليف والعملية الأولى</button></div><p class="hint">إنشاء العملية لا يسجل كميات ولا ينشئ حركة مخزون.</p>
580:      </form></div><div class="panel"><h3>ملفات التكليف</h3><div id="projectList" class="empty">جار التحميل…</div></div></div></section>
581:     <section id="tab-products" class="section"><div class="headrow"><div><h2>دليل الأصناف</h2></div></div><div id="itemsListWorkspace"><div class="panel cf-catalog-toolbar">
582:  <div class="cf-catalog-primary-actions"><div><b>إدارة الأصناف</b></div>
583:  <div class="actions"><button id="catalogImportOpen" type="button" class="primary">استيراد</button><button id="catalogAddProduct" class="soft" type="button">إضافة صنف</button></div></div>
584:  <div class="cf-catalog-search-row">
585:   <div class="field full"><label for="catalogSearch">بحث بالاسم أو كود الصنف أو الباركود</label><input id="catalogSearch" type="search" autocomplete="off" maxlength="100" placeholder="اكتب اسم الصنف أو كوده أو امسح الباركود…"></div>
586:  </div>
587:  <details id="catalogWorkspaceSelector" class="cf-catalog-tools cf-catalog-search-manager" style="margin-top:8px">
588:   <summary><span>إدارة البحث والتصفية<small id="catalogFilterSummary" aria-live="polite">كل الأصناف · بيانات المؤسسة المحددة · الأصناف النشطة</small></span></summary>
589:   <div class="cf-catalog-tools-content cf-catalog-search-row">
590:    <div class="field"><label for="catalogClientScope">المؤسسة</label><select id="catalogClientScope"><option value="">بدون تحديد مؤسسة</option></select></div>
591:    <div class="field"><label for="catalogMode">عرض الأصناف</label><select id="catalogMode"><option value="global">كل الأصناف</option><option value="project">أصناف التكليف الحالي</option></select></div>
592:    <div class="field"><label for="catalogCategoryFilter">التصنيف</label><input id="catalogCategoryFilter" placeholder="كل التصنيفات"></div>
593:    <div class="field"><label for="catalogStatusFilter">الحالة</label><select id="catalogStatusFilter"><option value="active">النشطة</option><option value="all">الكل</option><option value="inactive">الموقوفة</option></select></div>
594:   </div>
595:  </details>
596:  <div class="row cf-catalog-actions"><span id="catalogResultCount" class="hint grow" aria-live="polite">جار تحميل الأصناف…</span><button id="catalogResetFilters" class="soft" type="button">إعادة ضبط</button><button id="catalogRefresh" class="soft" type="button">تحديث</button></div>
597: </div><div class="panel"><div id="itemsTable" class="tablewrap"><div class="empty">جار تحميل الأصناف…</div></div><div id="itemsPagination" class="row" style="justify-content:space-between;margin-top:12px"></div></div><div id="catalogGlobalView"></div><!-- ENGINEERING INVARIANT: project catalog products are durable master records. Closing a count session must never delete them; each count session remains a separate operation over the retained project catalog. -->
598: <div id="projectProductsView" class="hidden"><div id="projectProductScopeNotice" class="empty hidden" role="status">اختر ملف تكليف من المحدد أعلى النظام لعرض أصنافه واستيرادها أو تحريرها.</div><div id="projectProductsContent">
599:      <div class="headrow"><div><p class="hint">أصناف ملف التكليف المحدد.</p></div><div class="actions"><span class="pill" id="productCount">0 صنف</span><button id="projectCatalogExport" type="button" class="soft">تصدير CSV</button></div></div>
600:      
601:      
602:      
603:     </div></div></div><div id="catalogProductEditor" class="hidden">
604:  <div class="headrow"><div><h2 id="itemEditorTitle">إضافة صنف</h2></div><button id="itemEditorClose" class="soft" type="button">العودة إلى القائمة</button></div>
605:  <form id="itemEditorForm">
606:   <input id="itemId" type="hidden"><input id="itemProjectProductId" type="hidden"><input id="itemSku" type="hidden"><input id="itemImagePath" type="hidden">
607:   <div class="panel cf-catalog-editor-panel"><div class="fields">
608:    <div class="field full"><label for="itemName">اسم الصنف *</label><input id="itemName" required maxlength="240" autocomplete="off"></div>
609:    <div class="field full cf-catalog-barcode-field"><label for="itemBarcode">كود الصنف *</label><div class="cf-catalog-barcode-entry"><input id="itemBarcode" required inputmode="text" maxlength="120" autocomplete="off" placeholder="كود الصنف"><div class="cf-catalog-barcode-actions"><button id="itemCameraOpen" type="button" class="soft cf-camera-icon-button" aria-label="فتح كاميرا كود الصنف"><i class="fa-solid fa-camera" aria-hidden="true"></i></button></div></div><div id="itemBarcodeStatus" class="cf-catalog-barcode-status" data-state="empty" role="status" aria-live="polite"></div></div>
610:    <div class="field"><label for="itemCountingMethod">طريقة العد *</label><select id="itemCountingMethod" required><option value="count">عدد</option><option value="mass">وزن</option><option value="volume">حجم</option></select></div>
611:    <div class="field"><label for="itemBaseUnit">وحدة الأساس *</label><select id="itemBaseUnit" required><option value="">اختر وحدة الأساس</option></select></div>
612:    <div class="field full"><label for="itemCategory">التصنيف</label><select id="itemCategory"><option value="">بدون تصنيف</option></select></div>
613:    <div class="field full"><label for="itemImageFile">صورة الصنف (اختياري)</label><input id="itemImageFile" type="file" accept="image/jpeg,image/png"><div id="itemImagePreview" class="product-image-preview hidden"><img id="itemImagePreviewImg" alt="معاينة صورة الصنف"><div class="grow"><b id="itemImagePreviewTitle">صورة الصنف</b><p id="itemImagePreviewNote" class="hint sr-only">ستحفظ الصورة في مساحة CountFlow الخاصة.</p><button id="itemImageClear" type="button" class="danger">إزالة الصورة</button></div></div></div>
614:   </div></div>
615:   <div class="panel cf-catalog-editor-panel"><h3>الوحدات البديلة (اختياري)</h3><!-- UNIT INVARIANT: factor_to_base is the count of base units represented by one alternative unit. --><div id="itemUnitsEditor" class="product-unit-list"></div><button id="itemAddUnit" type="button" class="soft">إضافة وحدة بديلة</button></div>
616:   <div id="itemClientFields" class="panel hidden"><h3>بيانات المؤسسة (اختياري)</h3><div class="fields"><div class="field"><label for="itemClientSku">كود الصنف لدى المؤسسة</label><input id="itemClientSku" maxlength="100"></div><div class="field"><label for="itemClientBarcode">باركود المؤسسة</label><input id="itemClientBarcode" inputmode="text" maxlength="120"></div><div class="field full"><label for="itemClientName">اسم الصنف لدى المؤسسة</label><input id="itemClientName" maxlength="240"></div></div></div>
617:   <div class="panel"><div class="actions"><button id="itemSaveButton" class="primary" type="submit">حفظ الصنف</button><button id="itemCancelButton" class="soft" type="button">إلغاء</button></div></div>
618:  </form>
619: </div>
620: <div id="itemCameraModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="itemCameraTitle"><div class="dialog-card cf-modal-wide"><div class="headrow"><div><h3 id="itemCameraTitle">مسح الباركود</h3><p id="itemCameraStatus" class="hint sr-only" role="status" aria-live="polite"></p></div><button id="itemCameraClose" class="soft" type="button">إغلاق</button></div><video id="itemCameraVideo" playsinline muted aria-label="معاينة مسح كود الصنف" style="width:100%;max-height:60vh;background:#111;border-radius:12px"></video></div></div>
621: </section>
622: <div id="itemsImportModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="itemsImportTitle"><div class="dialog-card cf-modal-wide"><div class="headrow"><div><h3 id="itemsImportTitle">استيراد الأصناف</h3><p id="itemsImportContext" class="hint">حدد العميل قبل بدء الاستيراد.</p></div><button id="itemsImportClose" type="button" class="soft">إغلاق</button></div><div id="itemsImportModalContent"><div id="clientCatalogImportContext" class="hidden"><details class="cf-catalog-tools" id="clientCatalogImportTools" data-owner-only><summary><span>استيراد الأصناف <small>مواءمة أصناف المؤسسة بالكتالوج العام</small></span></summary><div class="cf-catalog-tools-content"><div class="panel"><h3>استيراد الأصناف</h3><p id="clientCatalogImportTarget" class="hint">الصنف المطابق يُربط دون تعديل بياناته العامة؛ الصنف الناقص يُنشأ ثم يُربط بالمؤسسة.</p><div class="fields"><div class="field"><label for="clientCatalogImportFile">ملف أصناف المؤسسة (CSV / XLSX)</label><input id="clientCatalogImportFile" type="file" accept=".csv,.xlsx,text/csv,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"></div></div><div class="actions"><button id="clientCatalogImportPreview" type="button" class="soft">قراءة الملف ومعاينة الأعمدة</button><button id="clientCatalogImportCommit" type="button" class="primary" disabled>استيراد وربط الأصناف</button><button id="clientCatalogImportReset" type="button" class="soft">إلغاء الملف</button></div><div id="clientCatalogImportMapping" class="hidden" style="margin-top:12px"></div><div id="clientCatalogImportPreviewText" class="hint" style="margin-top:10px"></div><div id="clientCatalogImportProgress" class="hint" style="margin-top:10px" aria-live="polite">لم يبدأ الاستيراد</div><div style="height:8px;background:#e8edf3;border-radius:99px;overflow:hidden;margin-top:6px"><div id="clientCatalogImportProgressFill" style="height:100%;width:0%;background:#2563eb;transition:width .15s"></div></div><div id="clientCatalogImportSummary" class="cf-catalog-import-summary"></div><div id="clientCatalogImportErrors" class="tablewrap" style="margin-top:10px"></div></div></div></details></div><div id="projectProductImportContext" class="hidden"><details class="cf-catalog-tools" id="projectProductImportTools"><summary><span>استيراد أصناف من ملف <small>CSV / XLSX / XLS · مطابقة الحقول ومعاينة النتائج وسجل الدفعات</small></span></summary><div class="cf-catalog-tools-content"><div class="panel">
623:       <h3>استيراد الأصناف من Excel / CSV</h3>
624:       <p class="hint">استيراد بيانات الأصناف لا ينشئ حركات مخزون.</p>
625:       <div class="fields">
626:        <div class="field"><label for="productImportFile">ملف الأصناف</label><input id="productImportFile" type="file" accept=".xlsx,.xls,.csv,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet,application/vnd.ms-excel,text/csv"></div>
627:        <div class="field"><label for="productImportSession">جلسة ربط الكميات والمواقع المرجعية (اختياري)</label><select id="productImportSession"><option value="">بيانات الأصناف فقط</option></select></div>
628:       </div>
629:       <div class="actions"><button id="productImportPreviewBtn" type="button" class="soft">قراءة الملف ومعاينة الأعمدة</button><button id="productImportCommitBtn" type="button" class="primary" disabled>اعتماد الاستيراد</button><button id="productImportResetBtn" type="button" class="soft">إلغاء الملف الحالي</button></div>
630:       <div id="productImportMapping" class="hidden" style="margin-top:12px"></div>
631:       <div id="productImportPreview" class="hint" style="margin-top:12px"></div>
632:       <div id="productImportResult" class="hint" style="margin-top:10px"></div>
633:       <div id="productImportHistory" class="tablewrap" style="margin-top:14px"><div class="empty">اختر تكليفاً لعرض سجل الاستيراد.</div></div>
634:       <div id="productImportDetails" class="tablewrap" style="margin-top:10px"></div>
635:      </div>
636:      </div></details></div></div></div></div>
637:     <section id="tab-roles" class="section">
638:      <div class="headrow">
639:       <div><h2>الأدوار والصلاحيات</h2></div>
640:       <div class="actions"><button id="roleCreateOpen" class="primary" type="button" aria-haspopup="dialog" aria-controls="roleManagementPanel">دور جديد</button></div>
641:      </div>
642:      <div class="panel" data-owner-only>
643:       <h3>نطاق الأدوار المخصصة</h3>
644:       <div class="field"><label for="roleClientScope">العميل</label><select id="roleClientScope"><option value="">عام — لجميع العملاء والتكليفات</option></select></div>
645:      </div>
646:      <div class="cf-role-stat-grid">
647:       <div class="stat"><small>الأدوار الوظيفية</small><strong id="roleSystemCount">0</strong></div>
648:       <div class="stat"><small>الأدوار المخصصة</small><strong id="roleCustomCount">0</strong></div>
649:       <div class="stat"><small>الأدوار المخصصة المسندة</small><strong id="roleUsedCount">0</strong></div>
650:       <div class="stat"><small>الأدوار المخصصة غير المستخدمة</small><strong id="roleUnusedCount">0</strong></div>
651:      </div>
652:      <div class="panel">
653:       <div class="headrow"><div><h3>الأدوار الوظيفية</h3></div></div>
654:       <!-- Role rows open the editor on activation; the interaction is discoverable through keyboard and pointer semantics. --><div class="cf-role-catalog-tools"><input id="roleSearch" type="search" autocomplete="off" placeholder="بحث باسم الدور أو وصفه"></div>
655:       <div id="systemRoleList" class="tablewrap"></div>
656:      </div>
657:      <div class="panel">
658:       <div class="headrow"><div><h3>الأدوار المخصصة</h3></div></div>
659:       <div class="toolbar"><input id="customRoleSearch" placeholder="بحث في الأدوار المخصصة بالاسم أو المفتاح"></div>
660:       <div id="customRoleList" class="tablewrap"></div>
661:      </div>
662:     </section>
663:     <section id="tab-members" class="section">
664: <div class="headrow">
665:       <div><h2>المستخدمون والصلاحيات</h2></div>
666:       <div class="actions">
667:        <button id="memberCreateOpen" class="primary hidden" type="button" aria-haspopup="dialog" aria-controls="memberCreateModal"><i class="fa-solid fa-user-plus" aria-hidden="true"></i> مستخدم جديد</button>
668:       </div>
669:      </div>
670:      <div class="cf-member-stat-grid"><div class="stat"><small>إجمالي المستخدمين</small><strong id="memberTotalCount">0</strong></div><div class="stat"><small>حسابات نشطة</small><strong id="memberActiveCount">0</strong></div><div class="stat"><small>حسابات متوقفة</small><strong id="memberPausedCount">0</strong></div><div class="stat"><small>حسابات بأدوار مخصصة</small><strong id="memberCustomCount">0</strong></div></div>
671: <div class="panel cf-member-directory">
672:       <div class="headrow"><div><h3>دليل المستخدمين</h3></div></div>
673:       <div class="cf-filter-grid"><input id="memberSearch" placeholder="بحث بالاسم أو البريد أو الدور أو التكليف"><select id="memberProjectFilter"><option value="">كل ملفات التكليف / غير المرتبط</option><option value="__unlinked__">غير مرتبط بأي تكليف</option></select><select id="memberStatusFilter"><option value="">كل الحالات</option><option value="active">نشط</option><option value="paused">متوقف</option><option value="removed">مسحوب</option></select></div>
674:       <div id="memberTable" class="tablewrap"><div class="empty">لا يوجد أعضاء بعد.</div></div>
675:      </div>
676:         </section>
677: 
678:     <div id="roleManagementPanel" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-hidden="true" aria-labelledby="roleManagementTitle" tabindex="-1">
679:      <div class="dialog-card cf-role-dialog">
680:       <div class="headrow"><div><h3 id="roleManagementTitle">محرر الدور والصلاحيات</h3></div><button id="closeRoleManagementModal" type="button" class="soft">إغلاق</button></div>
681:       <div class="cf-role-management">
682:        <div id="roleEditorModeNotice" class="cf-role-editor-notice" role="status" aria-live="polite">اختر صلاحيات الدور ثم احفظ التغييرات.</div>
683:        <form id="customRoleForm">
684:         <input id="customRoleId" type="hidden"><input id="customRoleKey" type="hidden">
685:         <div class="fields">
686:          <div class="field"><label for="customRoleName">اسم الدور</label><input id="customRoleName" required maxlength="80"></div>
687:          <div class="field full"><label for="customRoleDescription">الوصف</label><input id="customRoleDescription" maxlength="500"></div>
688:         </div>
689:         <div id="rolePermissionOptions" class="cf-role-editor" tabindex="-1">
690:          <div class="cf-role-editor-toolbar">
691:           <div class="cf-role-editor-metrics" aria-live="polite">
692:            <div class="cf-role-editor-metric"><strong id="rolePermissionSelectedCount">0</strong><span>صلاحيات ممنوحة للدور</span></div>
693:            <div class="cf-role-editor-metric"><strong id="rolePermissionAddCount">0</strong><span>صلاحيات متاحة للإضافة</span></div>
694:           </div>
695:           <div class="cf-role-editor-search"><label for="rolePermissionSearch">ابحث في التبويبات والصلاحيات</label><input id="rolePermissionSearch" type="search" autocomplete="off" placeholder="اسم التبويب أو الصلاحية…"></div>
696:          </div>
697:          <section class="cf-role-permission-section" aria-labelledby="rolePermissionAppsTitle">
698:           <div class="cf-role-permission-section-head"><div><h4 id="rolePermissionAppsTitle">التبويبات والتطبيقات المسموح بفتحها</h4></div><span id="rolePermissionAppCount" class="cf-role-permission-count">0 / 0</span></div>
699:           <div id="rolePermissionApps" class="cf-role-app-grid"></div>
700:          </section>
701:          <div class="cf-role-permission-dual">
702:           <section class="cf-role-permission-section" aria-labelledby="rolePermissionGrantedTitle">
703:            <div class="cf-role-permission-section-head"><div><h4 id="rolePermissionGrantedTitle">الصلاحيات الممنوحة حالياً</h4></div><span id="rolePermissionGrantedBoxCount" class="cf-role-permission-count">0</span></div>
704:            <div id="rolePermissionGranted" class="cf-role-permission-list"></div>
705:           </section>
706:           <section class="cf-role-permission-section" aria-labelledby="rolePermissionAvailableTitle">
707:            <div class="cf-role-permission-section-head"><div><h4 id="rolePermissionAvailableTitle">صلاحيات متاحة للإضافة</h4></div><span id="rolePermissionAvailableBoxCount" class="cf-role-permission-count">0</span></div>
708:            <div id="rolePermissionAvailable" class="cf-role-permission-list"></div>
709:           </section>
710:          </div>
711:          <p class="cf-role-editor-footnote">سيؤثر الحفظ في جميع المستخدمين المسند إليهم هذا الدور. بعض التطبيقات تتطلب صلاحيات تشغيل مساندة؛ سيتحقق النظام من هذه المتطلبات قبل الحفظ. الصلاحيات الحساسة تتطلب تأكيداً إضافياً.</p>
712:         </div>
713:         <div class="actions"><button id="saveCustomRole" class="primary" type="submit">حفظ الصلاحيات</button><button id="resetCustomRole" class="soft" type="button">دور جديد</button><button id="deleteCustomRoleFromEditor" class="danger hidden" type="button">حذف الدور المخصص</button></div>
714:        </form>
715:       </div>
716:      </div>
717:     </div>
718:     <div id="memberCreateModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-hidden="true" aria-labelledby="memberCreateTitle" tabindex="-1">
719:      <div id="memberCreatePanel" class="dialog-card cf-member-dialog">
720:       <div class="headrow"><div><h3 id="memberCreateTitle">مستخدم جديد</h3><p id="memberCreateProjectScope" class="hint">اختر ملف التكليف الذي ستُنشأ فيه العضوية.</p></div><button id="closeMemberCreateModal" type="button" class="soft">إغلاق</button></div>
721:       <form id="memberForm">
722:        <div class="field full"><label for="memberCreateProject">ربط بتكليف (اختياري)</label><select id="memberCreateProject"><option value="">إنشاء الحساب دون ربط حالي</option></select><!-- The optional project selector controls whether account creation also creates a project membership. --><small id="memberCreateProjectHelp" class="hint sr-only">الحساب مستقل عند ترك التكليف فارغاً؛ اختيار تكليف ينشئ العضوية معه.</small></div>
723:        <div id="memberCreatePrerequisite" class="panel cf-member-prerequisite hidden" role="status" aria-live="polite"><p id="memberCreatePrerequisiteText">سيُنشأ الحساب دون عضوية تشغيلية حتى يتم ربطه لاحقاً.</p></div>
724:        <div id="memberCreateFields" class="cf-member-create-fields">
725:         <div class="fields">
726:          <div class="field full"><label for="memberName">الاسم الظاهر</label><input id="memberName" required maxlength="120"></div>
727:          <div class="field"><label for="memberEmail">البريد الإلكتروني (لتسجيل الدخول)</label><input id="memberEmail" type="email" required autocomplete="email"></div>
728:          <div class="field"><label for="memberPassword">كلمة المرور الأولية (للحساب الجديد فقط)</label><input id="memberPassword" type="password" minlength="10" autocomplete="new-password"></div>
729:          <div class="field full"><label for="memberRole">الدور</label><select id="memberRole" required><option value="">جار تحميل الأدوار العامة…</option></select><!-- Global and client-scoped role assignment is enforced by the role catalog RPC. --><small id="memberRoleHelp" class="hint sr-only">الأدوار العامة مستقلة عن نطاق العميل والعملية.</small></div>
730:         </div>
731:         
732:        </div>
733:        <div class="actions"><button id="memberCreateSubmit" class="primary" type="submit" disabled>إنشاء الحساب</button></div>
734:       </form>
735:      </div>
736:     </div>
737: 
738: 
739:     <section id="tab-teams" class="section hidden" hidden aria-hidden="true">
740:      <div class="headrow">
741:       <div><h2>إدارة فرق العمل</h2></div>
742:       <button id="teamsRefresh" type="button" class="soft">تحديث الفرق</button>
743:      </div>
744:      <div class="cf-team-kpis">
745:       <article class="stat"><small>إجمالي الفرق</small><strong id="teamsTotalCount">0</strong></article>
746:       <article class="stat"><small>فرق نشطة</small><strong id="teamsActiveCount">0</strong></article>
747:       <article class="stat"><small>عمليات نشطة ضمن الفرق</small><strong id="teamsActiveOperations">0</strong></article>
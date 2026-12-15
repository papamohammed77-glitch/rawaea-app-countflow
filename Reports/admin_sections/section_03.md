# Section 3: Catalog, Item and Operation Forms

**Line Range:** Lines 601 to 900 (Total: 300 lines)
**Purpose:** Defines the Admin workspace forms and dialogs for catalog items, item editing, imports, and operation workflows.
**Contents:**
- Catalog/item editor form and fields, including `catalogProductEditor`, `itemEditorForm`, `itemSku`, `itemImagePath`, and `itemName`.
- Alternate-unit, organization, barcode-scanning, and item-import interface elements.
- Reusable catalog editor layout classes such as `.cf-catalog-editor-panel`, `.fields`, and `.field`.

---

## Verbatim Code

```text
0601 |     
0602 |     
0603 |    </div></div></div><div id="catalogProductEditor" class="hidden">
0604 | <div class="headrow"><div><h2 id="itemEditorTitle">إضافة صنف</h2></div><button id="itemEditorClose" class="soft" type="button">العودة إلى القائمة</button></div>
0605 | <form id="itemEditorForm">
0606 |  <input id="itemId" type="hidden"><input id="itemProjectProductId" type="hidden"><input id="itemSku" type="hidden"><input id="itemImagePath" type="hidden">
0607 |  <div class="panel cf-catalog-editor-panel"><div class="fields">
0608 |   <div class="field full"><label for="itemName">اسم الصنف *</label><input id="itemName" required maxlength="240" autocomplete="off"></div>
0609 |   <div class="field full cf-catalog-barcode-field"><label for="itemBarcode">كود الصنف *</label><div class="cf-catalog-barcode-entry"><input id="itemBarcode" required inputmode="text" maxlength="120" autocomplete="off" placeholder="كود الصنف"><div class="cf-catalog-barcode-actions"><button id="itemCameraOpen" type="button" class="soft cf-camera-icon-button" aria-label="فتح كاميرا كود الصنف"><i class="fa-solid fa-camera" aria-hidden="true"></i></button></div></div><div id="itemBarcodeStatus" class="cf-catalog-barcode-status" data-state="empty" role="status" aria-live="polite"></div></div>
0610 |   <div class="field"><label for="itemCountingMethod">طريقة العد *</label><select id="itemCountingMethod" required><option value="count">عدد</option><option value="mass">وزن</option><option value="volume">حجم</option></select></div>
0611 |   <div class="field"><label for="itemBaseUnit">وحدة الأساس *</label><select id="itemBaseUnit" required><option value="">اختر وحدة الأساس</option></select></div>
0612 |   <div class="field full"><label for="itemCategory">التصنيف</label><select id="itemCategory"><option value="">بدون تصنيف</option></select></div>
0613 |   <div class="field full"><label for="itemImageFile">صورة الصنف (اختياري)</label><input id="itemImageFile" type="file" accept="image/jpeg,image/png"><div id="itemImagePreview" class="product-image-preview hidden"><img id="itemImagePreviewImg" alt="معاينة صورة الصنف"><div class="grow"><b id="itemImagePreviewTitle">صورة الصنف</b><p id="itemImagePreviewNote" class="hint sr-only">ستحفظ الصورة في مساحة CountFlow الخاصة.</p><button id="itemImageClear" type="button" class="danger">إزالة الصورة</button></div></div></div>
0614 |  </div></div>
0615 |  <div class="panel cf-catalog-editor-panel"><h3>الوحدات البديلة (اختياري)</h3><!-- UNIT INVARIANT: factor_to_base is the count of base units represented by one alternative unit. --><div id="itemUnitsEditor" class="product-unit-list"></div><button id="itemAddUnit" type="button" class="soft">إضافة وحدة بديلة</button></div>
0616 |  <div id="itemClientFields" class="panel hidden"><h3>بيانات المؤسسة (اختياري)</h3><div class="fields"><div class="field"><label for="itemClientSku">كود الصنف لدى المؤسسة</label><input id="itemClientSku" maxlength="100"></div><div class="field"><label for="itemClientBarcode">باركود المؤسسة</label><input id="itemClientBarcode" inputmode="text" maxlength="120"></div><div class="field full"><label for="itemClientName">اسم الصنف لدى المؤسسة</label><input id="itemClientName" maxlength="240"></div></div></div>
0617 |  <div class="panel"><div class="actions"><button id="itemSaveButton" class="primary" type="submit">حفظ الصنف</button><button id="itemCancelButton" class="soft" type="button">إلغاء</button></div></div>
0618 | </form>
0619 |</div>
0620 |<div id="itemCameraModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="itemCameraTitle"><div class="dialog-card cf-modal-wide"><div class="headrow"><div><h3 id="itemCameraTitle">مسح الباركود</h3><p id="itemCameraStatus" class="hint sr-only" role="status" aria-live="polite"></p></div><button id="itemCameraClose" class="soft" type="button">إغلاق</button></div><video id="itemCameraVideo" playsinline muted aria-label="معاينة مسح كود الصنف" style="width:100%;max-height:60vh;background:#111;border-radius:12px"></video></div></div>
0621 |</section>
0622 |<div id="itemsImportModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="itemsImportTitle"><div class="dialog-card cf-modal-wide"><div class="headrow"><div><h3 id="itemsImportTitle">استيراد الأصناف</h3><p id="itemsImportContext" class="hint">حدد العميل قبل بدء الاستيراد.</p></div><button id="itemsImportClose" type="button" class="soft">إغلاق</button></div><div id="itemsImportModalContent"><div id="clientCatalogImportContext" class="hidden"><details class="cf-catalog-tools" id="clientCatalogImportTools" data-owner-only><summary><span>استيراد الأصناف <small>مواءمة أصناف المؤسسة بالكتالوج العام</small></span></summary><div class="cf-catalog-tools-content"><div class="panel"><h3>استيراد الأصناف</h3><p id="clientCatalogImportTarget" class="hint">الصنف المطابق يُربط دون تعديل بياناته العامة؛ الصنف الناقص يُنشأ ثم يُربط بالمؤسسة.</p><div class="fields"><div class="field"><label for="clientCatalogImportFile">ملف أصناف المؤسسة (CSV / XLSX)</label><input id="clientCatalogImportFile" type="file" accept=".csv,.xlsx,text/csv,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"></div></div><div class="actions"><button id="clientCatalogImportPreview" type="button" class="soft">قراءة الملف ومعاينة الأعمدة</button><button id="clientCatalogImportCommit" type="button" class="primary" disabled>استيراد وربط الأصناف</button><button id="clientCatalogImportReset" type="button" class="soft">إلغاء الملف</button></div><div id="clientCatalogImportMapping" class="hidden" style="margin-top:12px"></div><div id="clientCatalogImportPreviewText" class="hint" style="margin-top:10px"></div><div id="clientCatalogImportProgress" class="hint" style="margin-top:10px" aria-live="polite">لم يبدأ الاستيراد</div><div style="height:8px;background:#e8edf3;border-radius:99px;overflow:hidden;margin-top:6px"><div id="clientCatalogImportProgressFill" style="height:100%;width:0%;background:#2563eb;transition:width .15s"></div></div><div id="clientCatalogImportSummary" class="cf-catalog-import-summary"></div><div id="clientCatalogImportErrors" class="tablewrap" style="margin-top:10px"></div></div></div></details></div><div id="projectProductImportContext" class="hidden"><details class="cf-catalog-tools" id="projectProductImportTools"><summary><span>استيراد أصناف من ملف <small>CSV / XLSX / XLS · مطابقة الحقول ومعاينة النتائج وسجل الدفعات</small></span></summary><div class="cf-catalog-tools-content"><div class="panel">
0623 |      <h3>استيراد الأصناف من Excel / CSV</h3>
0624 |      <p class="hint">استيراد بيانات الأصناف لا ينشئ حركات مخزون.</p>
0625 |      <div class="fields">
0626 |       <div class="field"><label for="productImportFile">ملف الأصناف</label><input id="productImportFile" type="file" accept=".xlsx,.xls,.csv,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet,application/vnd.ms-excel,text/csv"></div>
0627 |       <div class="field"><label for="productImportSession">جلسة ربط الكميات والمواقع المرجعية (اختياري)</label><select id="productImportSession"><option value="">بيانات الأصناف فقط</option></select></div>
0628 |      </div>
0629 |      <div class="actions"><button id="productImportPreviewBtn" type="button" class="soft">قراءة الملف ومعاينة الأعمدة</button><button id="productImportCommitBtn" type="button" class="primary" disabled>اعتماد الاستيراد</button><button id="productImportResetBtn" type="button" class="soft">إلغاء الملف الحالي</button></div>
0630 |      <div id="productImportMapping" class="hidden" style="margin-top:12px"></div>
0631 |      <div id="productImportPreview" class="hint" style="margin-top:12px"></div>
0632 |      <div id="productImportResult" class="hint" style="margin-top:10px"></div>
0633 |      <div id="productImportHistory" class="tablewrap" style="margin-top:14px"><div class="empty">اختر تكليفاً لعرض سجل الاستيراد.</div></div>
0634 |      <div id="productImportDetails" class="tablewrap" style="margin-top:10px"></div>
0635 |     </div>
0636 |     </div></details></div></div></div></div>
0637 |    <section id="tab-roles" class="section">
0638 |     <div class="headrow">
0639 |      <div><h2>الأدوار والصلاحيات</h2></div>
0640 |      <div class="actions"><button id="roleCreateOpen" class="primary" type="button" aria-haspopup="dialog" aria-controls="roleManagementPanel">دور جديد</button></div>
0641 |     </div>
0642 |     <div class="panel" data-owner-only>
0643 |      <h3>نطاق الأدوار المخصصة</h3>
0644 |      <div class="field"><label for="roleClientScope">العميل</label><select id="roleClientScope"><option value="">عام — لجميع العملاء والتكليفات</option></select></div>
0645 |     </div>
0646 |     <div class="cf-role-stat-grid">
0647 |      <div class="stat"><small>الأدوار الوظيفية</small><strong id="roleSystemCount">0</strong></div>
0648 |      <div class="stat"><small>الأدوار المخصصة</small><strong id="roleCustomCount">0</strong></div>
0649 |      <div class="stat"><small>الأدوار المخصصة المسندة</small><strong id="roleUsedCount">0</strong></div>
0650 |      <div class="stat"><small>الأدوار المخصصة غير المستخدمة</small><strong id="roleUnusedCount">0</strong></div>
0651 |     </div>
0652 |     <div class="panel">
0653 |      <div class="headrow"><div><h3>الأدوار الوظيفية</h3></div></div>
0654 |      <!-- Role rows open the editor on activation; the interaction is discoverable through keyboard and pointer semantics. --><div class="cf-role-catalog-tools"><input id="roleSearch" type="search" autocomplete="off" placeholder="بحث باسم الدور أو وصفه"></div>
0655 |      <div id="systemRoleList" class="tablewrap"></div>
0656 |     </div>
0657 |     <div class="panel">
0658 |      <div class="headrow"><div><h3>الأدوار المخصصة</h3></div></div>
0659 |      <div class="toolbar"><input id="customRoleSearch" placeholder="بحث في الأدوار المخصصة بالاسم أو المفتاح"></div>
0660 |      <div id="customRoleList" class="tablewrap"></div>
0661 |     </div>
0662 |    </section>
0663 |    <section id="tab-members" class="section">
0664 |<div class="headrow">
0665 |      <div><h2>المستخدمون والصلاحيات</h2></div>
0666 |      <div class="actions">
0667 |       <button id="memberCreateOpen" class="primary hidden" type="button" aria-haspopup="dialog" aria-controls="memberCreateModal"><i class="fa-solid fa-user-plus" aria-hidden="true"></i> مستخدم جديد</button>
0668 |      </div>
0669 |     </div>
0670 |     <div class="cf-member-stat-grid"><div class="stat"><small>إجمالي المستخدمين</small><strong id="memberTotalCount">0</strong></div><div class="stat"><small>حسابات نشطة</small><strong id="memberActiveCount">0</strong></div><div class="stat"><small>حسابات متوقفة</small><strong id="memberPausedCount">0</strong></div><div class="stat"><small>حسابات بأدوار مخصصة</small><strong id="memberCustomCount">0</strong></div></div>
0671 |<div class="panel cf-member-directory">
0672 |      <div class="headrow"><div><h3>دليل المستخدمين</h3></div></div>
0673 |      <div class="cf-filter-grid"><input id="memberSearch" placeholder="بحث بالاسم أو البريد أو الدور أو التكليف"><select id="memberProjectFilter"><option value="">كل ملفات التكليف / غير المرتبط</option><option value="__unlinked__">غير مرتبط بأي تكليف</option></select><select id="memberStatusFilter"><option value="">كل الحالات</option><option value="active">نشط</option><option value="paused">متوقف</option><option value="removed">مسحوب</option></select></div>
0674 |      <div id="memberTable" class="tablewrap"><div class="empty">لا يوجد أعضاء بعد.</div></div>
0675 |     </div>
0676 |        </section>
0677 |
0678 |    <div id="roleManagementPanel" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-hidden="true" aria-labelledby="roleManagementTitle" tabindex="-1">
0679 |     <div class="dialog-card cf-role-dialog">
0680 |      <div class="headrow"><div><h3 id="roleManagementTitle">محرر الدور والصلاحيات</h3></div><button id="closeRoleManagementModal" type="button" class="soft">إغلاق</button></div>
0681 |      <div class="cf-role-management">
0682 |       <div id="roleEditorModeNotice" class="cf-role-editor-notice" role="status" aria-live="polite">اختر صلاحيات الدور ثم احفظ التغييرات.</div>
0683 |       <form id="customRoleForm">
0684 |        <input id="customRoleId" type="hidden"><input id="customRoleKey" type="hidden">
0685 |        <div class="fields">
0686 |         <div class="field"><label for="customRoleName">اسم الدور</label><input id="customRoleName" required maxlength="80"></div>
0687 |         <div class="field full"><label for="customRoleDescription">الوصف</label><input id="customRoleDescription" maxlength="500"></div>
0688 |        </div>
0689 |        <div id="rolePermissionOptions" class="cf-role-editor" tabindex="-1">
0690 |         <div class="cf-role-editor-toolbar">
0691 |          <div class="cf-role-editor-metrics" aria-live="polite">
0692 |           <div class="cf-role-editor-metric"><strong id="rolePermissionSelectedCount">0</strong><span>صلاحيات ممنوحة للدور</span></div>
0693 |           <div class="cf-role-editor-metric"><strong id="rolePermissionAddCount">0</strong><span>صلاحيات متاحة للإضافة</span></div>
0694 |          </div>
0695 |          <div class="cf-role-editor-search"><label for="rolePermissionSearch">ابحث في التبويبات والصلاحيات</label><input id="rolePermissionSearch" type="search" autocomplete="off" placeholder="اسم التبويب أو الصلاحية…"></div>
0696 |         </div>
0697 |         <section class="cf-role-permission-section" aria-labelledby="rolePermissionAppsTitle">
0698 |          <div class="cf-role-permission-section-head"><div><h4 id="rolePermissionAppsTitle">التبويبات والتطبيقات المسموح بفتحها</h4></div><span id="rolePermissionAppCount" class="cf-role-permission-count">0 / 0</span></div>
0699 |          <div id="rolePermissionApps" class="cf-role-app-grid"></div>
0700 |         </section>
0701 |         <div class="cf-role-permission-dual">
0702 |          <section class="cf-role-permission-section" aria-labelledby="rolePermissionGrantedTitle">
0703 |           <div class="cf-role-permission-section-head"><div><h4 id="rolePermissionGrantedTitle">الصلاحيات الممنوحة حالياً</h4></div><span id="rolePermissionGrantedBoxCount" class="cf-role-permission-count">0</span></div>
0704 |           <div id="rolePermissionGranted" class="cf-role-permission-list"></div>
0705 |          </section>
0706 |          <section class="cf-role-permission-section" aria-labelledby="rolePermissionAvailableTitle">
0707 |           <div class="cf-role-permission-section-head"><div><h4 id="rolePermissionAvailableTitle">صلاحيات متاحة للإضافة</h4></div><span id="rolePermissionAvailableBoxCount" class="cf-role-permission-count">0</span></div>
0708 |           <div id="rolePermissionAvailable" class="cf-role-permission-list"></div>
0709 |          </section>
0710 |         </div>
0711 |         <p class="cf-role-editor-footnote">سيؤثر الحفظ في جميع المستخدمين المسند إليهم هذا الدور. بعض التطبيقات تتطلب صلاحيات تشغيل مساندة؛ سيتحقق النظام من هذه المتطلبات قبل الحفظ. الصلاحيات الحساسة تتطلب تأكيداً إضافياً.</p>
0712 |        </div>
0713 |        <div class="actions"><button id="saveCustomRole" class="primary" type="submit">حفظ الصلاحيات</button><button id="resetCustomRole" class="soft" type="button">دور جديد</button><button id="deleteCustomRoleFromEditor" class="danger hidden" type="button">حذف الدور المخصص</button></div>
0714 |       </form>
0715 |      </div>
0716 |     </div>
0717 |    </div>
0718 |    <div id="memberCreateModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-hidden="true" aria-labelledby="memberCreateTitle" tabindex="-1">
0719 |     <div id="memberCreatePanel" class="dialog-card cf-member-dialog">
0720 |      <div class="headrow"><div><h3 id="memberCreateTitle">مستخدم جديد</h3><p id="memberCreateProjectScope" class="hint">اختر ملف التكليف الذي ستُنشأ فيه العضوية.</p></div><button id="closeMemberCreateModal" type="button" class="soft">إغلاق</button></div>
0721 |      <form id="memberForm">
0722 |       <div class="field full"><label for="memberCreateProject">ربط بتكليف (اختياري)</label><select id="memberCreateProject"><option value="">إنشاء الحساب دون ربط حالي</option></select><!-- The optional project selector controls whether account creation also creates a project membership. --><small id="memberCreateProjectHelp" class="hint sr-only">الحساب مستقل عند ترك التكليف فارغاً؛ اختيار تكليف ينشئ العضوية معه.</small></div>
0723 |       <div id="memberCreatePrerequisite" class="panel cf-member-prerequisite hidden" role="status" aria-live="polite"><p id="memberCreatePrerequisiteText">سيُنشأ الحساب دون عضوية تشغيلية حتى يتم ربطه لاحقاً.</p></div>
0724 |       <div id="memberCreateFields" class="cf-member-create-fields">
0725 |        <div class="fields">
0726 |         <div class="field full"><label for="memberName">الاسم الظاهر</label><input id="memberName" required maxlength="120"></div>
0727 |         <div class="field"><label for="memberEmail">البريد الإلكتروني (لتسجيل الدخول)</label><input id="memberEmail" type="email" required autocomplete="email"></div>
0728 |         <div class="field"><label for="memberPassword">كلمة المرور الأولية (للحساب الجديد فقط)</label><input id="memberPassword" type="password" minlength="10" autocomplete="new-password"></div>
0729 |         <div class="field full"><label for="memberRole">الدور</label><select id="memberRole" required><option value="">جار تحميل الأدوار العامة…</option></select><!-- Global and client-scoped role assignment is enforced by the role catalog RPC. --><small id="memberRoleHelp" class="hint sr-only">الأدوار العامة مستقلة عن نطاق العميل والعملية.</small></div>
0730 |        </div>
0731 |        
0732 |       </div>
0733 |       <div class="actions"><button id="memberCreateSubmit" class="primary" type="submit" disabled>إنشاء الحساب</button></div>
0734 |      </form>
0735 |     </div>
0736 |    </div>
0737 |
0738 |
0739 |    <section id="tab-teams" class="section hidden" hidden aria-hidden="true">
0740 |     <div class="headrow">
0741 |      <div><h2>إدارة فرق العمل</h2></div>
0742 |      <button id="teamsRefresh" type="button" class="soft">تحديث الفرق</button>
0743 |     </div>
0744 |     <div class="cf-team-kpis">
0745 |      <article class="stat"><small>إجمالي الفرق</small><strong id="teamsTotalCount">0</strong></article>
0746 |      <article class="stat"><small>فرق نشطة</small><strong id="teamsActiveCount">0</strong></article>
0747 |      <article class="stat"><small>عمليات نشطة ضمن الفرق</small><strong id="teamsActiveOperations">0</strong></article>
0748 |      <article class="stat"><small>أعضاء مؤهلون للعد</small><strong id="teamsActiveMembers">0</strong></article>
0749 |     </div>
0750 |     <div class="split">
0751 |      <div class="panel">
0752 |       <h3>إنشاء فريق جديد</h3>
0753 |       <form id="teamForm">
0754 |        <div class="field"><label for="teamProject">ملف التكليف</label><select id="teamProject" required></select></div>
0755 |        <div class="field"><label for="teamName">اسم الفريق</label><input id="teamName" required minlength="2" maxlength="120" placeholder="مثال: فريق الجرد الرئيسي"></div>
0756 |        <div class="field"><label for="teamDescription">وصف الفريق (اختياري)</label><textarea id="teamDescription" rows="3" maxlength="1000" placeholder="نطاق العمل أو التخصص"></textarea></div>
0757 |        <div class="actions"><button type="submit" class="primary">إنشاء الفريق</button></div>
0758 |        
0759 |       </form>
0760 |      </div>
0761 |      <div class="panel">
0762 |       <h3>سجل الفرق وأداؤها</h3>
0763 |       <div class="cf-filter-grid">
0764 |        <select id="teamProjectFilter"><option value="">كل ملفات التكليف</option></select>
0765 |        <select id="teamStatusFilter"><option value="">كل الحالات</option><option value="active">نشط</option><option value="paused">متوقف مؤقتاً</option><option value="archived">مؤرشف</option></select>
0766 |        <input id="teamSearch" placeholder="بحث باسم الفريق أو الكود">
0767 |       </div>
0768 |       <div id="teamTable" class="tablewrap"><div class="empty">جار تحميل الفرق…</div></div>
0769 |      </div>
0770 |     </div>
0771 |     <div id="teamDetailPanel" class="panel hidden">
0772 |      <div class="headrow">
0773 |       <div><h3 id="teamDetailTitle">أعضاء الفريق</h3><p id="teamDetailMeta" class="hint"></p></div>
0774 |       <div class="actions"><button id="teamPauseButton" type="button" class="soft">إيقاف مؤقت</button><button id="teamArchiveButton" type="button" class="danger">أرشفة الفريق</button><button id="teamDetailClose" type="button" class="soft">إغلاق</button></div>
0775 |      </div>
0776 |      <div class="cf-team-detail-grid">
0777 |       <article><small>أعضاء مؤهلون ونشطون</small><strong id="teamDetailMembers">0</strong></article>
0778 |       <article><small>عمليات مسندة</small><strong id="teamDetailAssignedOperations">0</strong></article>
0779 |       <article><small>عمليات قيد التنفيذ</small><strong id="teamDetailActiveOperations">0</strong></article>
0780 |       <article><small>أحداث العد المسجلة</small><strong id="teamDetailEntries">0</strong></article>
0781 |      </div>
0782 |      <div class="field">
0783 |       <label for="teamMemberSelect">إضافة أعضاء مؤهلين للعد</label>
0784 |       <select id="teamMemberSelect" class="cf-team-select" multiple size="7"></select>
0785 |       <div class="actions"><button id="teamAddMembers" type="button" class="primary">إضافة إلى الفريق</button></div>
0786 |       
0787 |      </div>
0788 |      <div id="teamRosterTable" class="tablewrap"><div class="empty">اختر فريقاً لعرض أعضائه.</div></div>
0789 |     </div>
0790 |    </section>
0791 |
0792 |    <section id="tab-locations" class="section hidden" aria-hidden="true">
0793 |     <div class="headrow"><h2>الهيكل المكاني للجرد</h2></div>
0794 |     <div class="split">
0795 |      <div class="panel"><h3>إضافة موقع</h3><form id="locationForm"><div class="fields">
0796 |       <div class="field"><label>نوع الموقع</label><select id="locationType"><option value="site">موقع عام</option><option value="branch">فرع</option><option value="store">متجر</option><option value="warehouse">مستودع</option><option value="floor">دور</option><option value="department">قسم</option><option value="zone">منطقة</option><option value="aisle">ممر</option><option value="rack">رف تخزين</option><option value="shelf">رف</option><option value="bin">خانة</option><option value="role">موقع مخصص</option></select></div>
0797 |       <div class="field"><label>الموقع الأب</label><select id="locationParent"><option value="">بدون أب (جذر)</option></select></div>
0798 |       <div class="field"><label>الكود</label><input id="locationCode" required maxlength="80"></div><div class="field"><label>الاسم</label><input id="locationName" required maxlength="150"></div>
0799 |      </div><div class="actions"><button class="primary">إضافة الموقع</button></div></form></div>
0800 |      <div class="panel"><h3>المواقع المسجلة</h3><div id="locationTable" class="tablewrap"><div class="empty">لا توجد مواقع بعد.</div></div></div>
0801 |     </div>
0802 |    </section>
0803 |    <section id="tab-sessions" class="section hidden" aria-hidden="true">
0804 |     <div class="headrow"><div><h2>جلسات الجرد داخل ملف التكليف المحدد</h2></div><button id="openSessionCreateFromTab" class="primary" type="button">إنشاء جلسة جرد</button></div>
0805 |     <div class="panel"><div id="sessionTable" class="tablewrap"><div class="empty">لا توجد جلسات.</div></div></div>
0806 |    </section>
0807 |    
0808 |    <div id="operationCreateModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="operationCreateTitle">
0809 |     <div class="dialog-card cf-modal-wide">
0810 |      <div class="headrow"><div><h3 id="operationCreateTitle">إنشاء مهمة جرد</h3></div><button id="closeOperationCreateModalTop" type="button" class="soft">إغلاق</button></div>
0811 |      <div class="panel"><form id="sessionForm">
0812 |       <div class="fields">
0813 |        <div class="field"><label for="taskClient">العميل</label><select id="taskClient" required></select></div>
0814 |        <div class="field"><label for="sessionName">اسم المهمة</label><input id="sessionName" required maxlength="160" placeholder="مثال: جرد يناير 2027 - فرع المعادي"></div>
0815 |        <div class="field"><label for="taskBranchLocation">الفرع</label><select id="taskBranchLocation" required><option value="">اختر الفرع</option></select><button id="manageTaskClientLocations" type="button" class="soft">إدارة فروع العميل</button></div>
0816 |        <div class="field"><label for="taskSiteLocation">الموقع داخل الفرع (اختياري)</label><select id="taskSiteLocation" disabled><option value="">بدون تحديد — كامل الفرع</option></select><small class="hint" id="taskSiteHint">اختر فرعاً قائماً أولاً لعرض المواقع التابعة له.</small></div>
0817 |        <div class="field"><label for="sessionOperationType">نوع الجرد</label><select id="sessionOperationType"><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي / مفاجئ</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق ومراجعة</option><option value="other">أخرى</option></select></div>
0818 |        <div class="field"><label for="sessionStart">موعد البداية</label><input id="sessionStart" type="datetime-local" required></div>
0819 |       </div>
0820 |       <p id="taskWorkspaceNotice" class="hint" role="status" aria-live="polite">اختر فرعاً مسجلاً للعميل قبل حفظ المهمة.</p>
0821 |       <details class="cf-operation-extra" id="operationCreateAdvanced">
0822 |        <summary>خيارات إضافية (اختياري)</summary>
0823 |        <div class="fields">
0824 |         <div class="field"><label for="sessionOperationCode">كود المهمة</label><input id="sessionOperationCode" maxlength="40" pattern="[A-Za-z0-9_-]{2,40}"></div>
0825 |         <div class="field"><label for="sessionTimezone">المنطقة الزمنية</label><select id="sessionTimezone"><option value="Africa/Cairo">القاهرة</option><option value="Asia/Riyadh">الرياض</option><option value="Asia/Dubai">دبي</option><option value="UTC">UTC</option></select></div>
0826 |         <div class="field"><label for="sessionEnd">موعد النهاية (اختياري)</label><input id="sessionEnd" type="datetime-local"></div>
0827 |         <div class="field"><label for="sessionPriority">الأولوية</label><select id="sessionPriority"><option value="1">حرجة</option><option value="2">عالية</option><option value="3" selected>عادية</option><option value="4">منخفضة</option><option value="5">لاحقاً</option></select></div>
0828 |         <div class="field"><label for="sessionMode">طريقة العد</label><select id="sessionMode"><option value="barcode">باركود</option><option value="mixed" selected>مختلط</option><option value="manual">يدوي</option></select></div>
0829 |         <div class="field full"><label for="sessionInstructions">تعليمات المهمة</label><input id="sessionInstructions" maxlength="2000" placeholder="تعليمات مختصرة لفريق التنفيذ"></div>
0830 |        </div>
0831 |       </details>
0832 |       <details class="cf-operation-assignment"><summary>إسناد الفرق والأفراد (اختياري)</summary>
0833 |        <div class="field full"><label for="sessionTeams">الفرق الجاهزة</label><select id="sessionTeams" class="cf-team-select" multiple size="4"></select></div>
0834 |        <div class="field full"><label for="sessionTeam">أفراد إضافيون</label><select id="sessionTeam" class="cf-team-select" multiple size="4"></select></div>
0835 |       </details>
0836 |       <details class="cf-operation-assignment"><summary>إعدادات العد الإضافية</summary>
0837 |        <div class="cf-grid-2"><label><input id="sessionShowExpected" type="checkbox"> إظهار الرصيد الدفتري للمصرح لهم</label><label><input id="sessionCaptureImages" type="checkbox" checked> السماح بالصور</label><label><input id="sessionRequireImages" type="checkbox"> إلزام الصور</label><label><input id="sessionAllowUnknown" type="checkbox"> السماح بصنف غير معروف</label></div>
0838 |       </details>
0839 |       <div class="actions"><button class="primary" type="submit">إنشاء المهمة</button><button id="closeOperationCreateModal" class="soft" type="button">إلغاء</button></div>
0840 |       <p class="hint">إنشاء المهمة لا يسجل كميات ولا يرحّل مخزوناً أو قيوداً مالية.</p>
0841 |      </form></div>
0842 |     </div>
0843 |    </div>
0844 |    <section id="tab-operations" class="section">
0845 |     <div class="headrow"><div><h2>إدارة العمليات</h2></div><div class="actions"><button id="newOperationButton" data-operation-manage class="primary" type="button"><i class="fa-solid fa-plus" aria-hidden="true"></i> مهمة جديدة</button><button id="refreshOperations" class="soft" type="button">تحديث</button></div></div>
0846 |     <div class="grid"><div class="stat"><small>قيد التنفيذ</small><strong id="kActiveOperations">0</strong></div><div class="stat"><small>مخططة / متوقفة</small><strong id="kPendingOperations">0</strong></div><div class="stat"><small>قيد المراجعة</small><strong id="kReviewOperations">0</strong></div><div class="stat"><small>إجمالي المهام</small><strong id="kAllOperations">0</strong></div></div>
0847 |     <div class="panel cf-operation-filters">
0848 |      <div class="fields cf-operation-primary-filters">
0849 |       <div class="field"><label for="operationSearch">بحث بالعميل أو الفرع أو اسم المهمة أو الكود</label><input id="operationSearch" type="search" autocomplete="off" placeholder="اكتب اسم العميل أو المهمة أو الفرع…"></div>
0850 |       <div class="field"><label for="operationStatus">حالة المهمة</label><select id="operationStatus"><option value="">كل الحالات</option><option value="planned">مخططة</option><option value="active">قيد التنفيذ</option><option value="paused">متوقفة مؤقتاً</option><option value="review">قيد المراجعة</option><option value="completed">مكتملة</option><option value="cancelled">ملغاة</option></select></div>
0851 |      </div>
0852 |      <details class="cf-operation-advanced"><summary>تصفية متقدمة</summary>
0853 |       <div class="fields">
0854 |        <div class="field"><label for="operationTypeFilter">نوع الجرد</label><select id="operationTypeFilter"><option value="">كل الأنواع</option><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق</option><option value="other">أخرى</option></select></div>
0855 |        <div class="field"><label for="operationFrom">من تاريخ الإنشاء</label><input id="operationFrom" type="date"></div>
0856 |        <div class="field"><label for="operationTo">إلى تاريخ الإنشاء</label><input id="operationTo" type="date"></div>
0857 |       </div><div class="actions"><button id="resetOperationFilters" type="button" class="soft">مسح المرشحات</button></div>
0858 |      </details>
0859 |     </div>
0860 |     <div class="panel"><div class="row"><h3 class="grow">سجل جميع المهام</h3><span class="pill" id="operationResultCount">0 مهمة</span></div><div id="operationsTable" class="tablewrap"><div class="empty">جار تحميل سجل العمليات…</div></div><div id="operationsPager" class="actions"></div></div>
0861 |     <div id="operationDetail" class="hidden">
0862 |      <div class="panel">
0863 |       <div class="headrow"><div><h3 id="operationDetailTitle">تفاصيل المهمة</h3><div class="hint" id="operationDetailMeta"></div></div><div class="actions"><button id="operationDetailClose" type="button" class="soft">إغلاق التفاصيل</button><button id="operationTeamKpiOpen" type="button" class="soft" hidden>مؤشرات الفريق</button><button id="previewOperation" type="button" class="soft">معاينة / طباعة</button><button id="exportOperationXlsx" data-owner-only type="button" class="soft">تقرير تشغيلي Excel</button><button id="exportClientBalance" data-owner-only type="button" class="primary" disabled>نتائج الجرد للعميل (Excel — بدون صور)</button><button id="exportOperationCsv" data-owner-only type="button" class="soft">CSV</button></div></div>
0864 |       <div class="grid"><div class="stat"><small>عمليات العد</small><strong id="operationEntryCount">0</strong></div><div class="stat"><small>أفراد المهمة</small><strong id="operationTeamCount">0</strong></div><div class="stat"><small>الأصناف النشطة</small><strong id="operationProductCount">0</strong></div><div class="stat"><small>تغطية الأصناف</small><strong id="operationCoverage">—</strong></div></div>
0865 |       <div class="cf-operation-progress" aria-live="polite"><div class="headrow"><strong>تقدم الأصناف</strong><span id="operationProgressLabel">—</span></div><div class="cf-operation-progress-track"><span id="operationProgressBar" style="width:0%"></span></div><small id="operationProgressCaption">يظهر تقدم التغطية بعد تحميل الأصناف أو الأرصدة المرجعية.</small></div>
0866 |      </div>
0867 |      <div class="panel hidden" id="sessionWorkflowPanel"><div id="sessionWorkflowContent"></div></div>
0868 |      <div class="panel" id="operationRecentPanel"><div class="headrow"><div><h3>آخر 10 عمليات مسح</h3></div><button id="refreshOperationRecent" type="button" class="soft">تحديث المسحات</button></div><div id="operationRecentEntries" class="tablewrap" aria-live="polite"><div class="empty">اختر مهمة لعرض أحدث المسحات.</div></div></div>
0869 |      <div class="panel" id="operationEntryLedger"><div class="headrow"><div><h3>سجل الأصناف التي تم جردها</h3></div><span class="pill" id="operationEntryPageLabel">لا توجد سجلات</span></div><div id="operationEntryTable" class="tablewrap" aria-live="polite"><div class="empty">اختر مهمة لعرض الأصناف.</div></div><div class="actions"><button id="operationEntriesPrev" type="button" class="soft" disabled>السابق</button><button id="operationEntriesNext" type="button" class="soft" disabled>التالي</button></div></div>
0870 |      <details class="cf-operation-detail-group"><summary>الفريق والاستيراد وإعدادات المهمة</summary>
0871 |       <div class="split">
0872 |       <div class="panel" id="operationSupervisorPanel">
0873 |        <h3>المشرف المسؤول عن العملية</h3>
0874 |        <div class="field"><label for="operationAddSupervisor">مشرف مرتبط بهذا التكليف</label><select id="operationAddSupervisor"><option value="">لا يوجد مشرف محدد</option></select></div>
0875 |        <div class="actions"><button id="operationAssignSupervisor" type="button" class="primary">حفظ تكليف المشرف</button><button id="operationClearSupervisor" type="button" class="soft">إلغاء تكليف المشرف</button></div>
0876 |        <div id="operationSupervisorStatus" class="hint" style="margin-top:8px" aria-live="polite">لا يوجد مشرف محدد لهذه العملية.</div>
0877 |       </div>
0878 |       <div class="panel">
0879 |        <h3>الفرق المسندة لهذه العملية</h3>
0880 |        <div class="field"><label for="operationAddTeam">إضافة فريق جاهز</label><select id="operationAddTeam"><option value="">اختر فريقاً</option></select></div>
0881 |        <button id="operationAssignTeam" type="button" class="primary">إسناد الفريق إلى العملية</button>
0882 |        <div id="operationTeamAssignments" class="tablewrap" style="margin-top:12px"><div class="empty">لا توجد فرق مسندة.</div></div>
0883 |        <hr style="margin:16px 0;border-color:var(--line)">
0884 |        <h3>إسناد أفراد إضافيين</h3>
0885 |        <div class="field"><label>إضافة مستخدم مسجل في التكليف</label><select id="operationAddMember"><option value="">اختر المستخدم</option></select></div>
0886 |        <button id="operationAssignMember" type="button" class="soft">إضافة إلى العملية</button>
0887 |        <div id="operationTeamList" class="tablewrap" style="margin-top:12px"><div class="empty">لا يوجد فريق مسند بعد.</div></div>
0888 |       </div>
0889 |       <div class="panel">
0890 |        <h3>استيراد جدول الأصناف</h3>
0891 |        <p class="hint">يرتبط الرصيد المرجعي بالعملية المحددة فقط ولا ينشئ حركة مخزون.</p>
0892 |        <input id="operationImportFile" type="file" accept=".csv,.xlsx,.xls,text/csv">
0893 |        <div class="actions"><button id="operationPreviewImport" type="button" class="soft">معاينة الملف</button><button id="operationCommitImport" type="button" class="primary" disabled>اعتماد الاستيراد</button></div>
0894 |        <div id="operationImportPreview" class="hint" style="margin-top:10px"></div><div id="operationImportResult" class="hint"></div>
0895 |        <div id="operationImportHistory" class="tablewrap" style="margin-top:12px"></div><div id="operationImportDetails" style="margin-top:10px"></div>
0896 |       </div>
0897 |      </div>
0898 |      <div class="panel" data-owner-only><h3>ملفات التصدير السابقة</h3><div id="operationExportHistory" class="tablewrap"><div class="empty">لا توجد ملفات تصدير بعد.</div></div></div>
0899 |      <div class="panel"><h3>ملخص التسوية ونتائج الجرد</h3><div id="operationReconciliation" class="tablewrap"><div class="empty">لم يتم احتساب تسوية بعد.</div></div></div>
0900 |       </details>
```

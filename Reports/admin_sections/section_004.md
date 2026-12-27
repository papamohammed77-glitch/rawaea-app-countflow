# Lines 748-996 (Total 249)
748:       <article class="stat"><small>أعضاء مؤهلون للعد</small><strong id="teamsActiveMembers">0</strong></article>
749:      </div>
750:      <div class="split">
751:       <div class="panel">
752:        <h3>إنشاء فريق جديد</h3>
753:        <form id="teamForm">
754:         <div class="field"><label for="teamProject">ملف التكليف</label><select id="teamProject" required></select></div>
755:         <div class="field"><label for="teamName">اسم الفريق</label><input id="teamName" required minlength="2" maxlength="120" placeholder="مثال: فريق الجرد الرئيسي"></div>
756:         <div class="field"><label for="teamDescription">وصف الفريق (اختياري)</label><textarea id="teamDescription" rows="3" maxlength="1000" placeholder="نطاق العمل أو التخصص"></textarea></div>
757:         <div class="actions"><button type="submit" class="primary">إنشاء الفريق</button></div>
758:         
759:        </form>
760:       </div>
761:       <div class="panel">
762:        <h3>سجل الفرق وأداؤها</h3>
763:        <div class="cf-filter-grid">
764:         <select id="teamProjectFilter"><option value="">كل ملفات التكليف</option></select>
765:         <select id="teamStatusFilter"><option value="">كل الحالات</option><option value="active">نشط</option><option value="paused">متوقف مؤقتاً</option><option value="archived">مؤرشف</option></select>
766:         <input id="teamSearch" placeholder="بحث باسم الفريق أو الكود">
767:        </div>
768:        <div id="teamTable" class="tablewrap"><div class="empty">جار تحميل الفرق…</div></div>
769:       </div>
770:      </div>
771:      <div id="teamDetailPanel" class="panel hidden">
772:       <div class="headrow">
773:        <div><h3 id="teamDetailTitle">أعضاء الفريق</h3><p id="teamDetailMeta" class="hint"></p></div>
774:        <div class="actions"><button id="teamPauseButton" type="button" class="soft">إيقاف مؤقت</button><button id="teamArchiveButton" type="button" class="danger">أرشفة الفريق</button><button id="teamDetailClose" type="button" class="soft">إغلاق</button></div>
775:       </div>
776:       <div class="cf-team-detail-grid">
777:        <article><small>أعضاء مؤهلون ونشطون</small><strong id="teamDetailMembers">0</strong></article>
778:        <article><small>عمليات مسندة</small><strong id="teamDetailAssignedOperations">0</strong></article>
779:        <article><small>عمليات قيد التنفيذ</small><strong id="teamDetailActiveOperations">0</strong></article>
780:        <article><small>أحداث العد المسجلة</small><strong id="teamDetailEntries">0</strong></article>
781:       </div>
782:       <div class="field">
783:        <label for="teamMemberSelect">إضافة أعضاء مؤهلين للعد</label>
784:        <select id="teamMemberSelect" class="cf-team-select" multiple size="7"></select>
785:        <div class="actions"><button id="teamAddMembers" type="button" class="primary">إضافة إلى الفريق</button></div>
786:        
787:       </div>
788:       <div id="teamRosterTable" class="tablewrap"><div class="empty">اختر فريقاً لعرض أعضائه.</div></div>
789:      </div>
790:     </section>
791: 
792:     <section id="tab-locations" class="section hidden" aria-hidden="true">
793:      <div class="headrow"><h2>الهيكل المكاني للجرد</h2></div>
794:      <div class="split">
795:       <div class="panel"><h3>إضافة موقع</h3><form id="locationForm"><div class="fields">
796:        <div class="field"><label>نوع الموقع</label><select id="locationType"><option value="site">موقع عام</option><option value="branch">فرع</option><option value="store">متجر</option><option value="warehouse">مستودع</option><option value="floor">دور</option><option value="department">قسم</option><option value="zone">منطقة</option><option value="aisle">ممر</option><option value="rack">رف تخزين</option><option value="shelf">رف</option><option value="bin">خانة</option><option value="role">موقع مخصص</option></select></div>
797:        <div class="field"><label>الموقع الأب</label><select id="locationParent"><option value="">بدون أب (جذر)</option></select></div>
798:        <div class="field"><label>الكود</label><input id="locationCode" required maxlength="80"></div><div class="field"><label>الاسم</label><input id="locationName" required maxlength="150"></div>
799:       </div><div class="actions"><button class="primary">إضافة الموقع</button></div></form></div>
800:       <div class="panel"><h3>المواقع المسجلة</h3><div id="locationTable" class="tablewrap"><div class="empty">لا توجد مواقع بعد.</div></div></div>
801:      </div>
802:     </section>
803:     <section id="tab-sessions" class="section hidden" aria-hidden="true">
804:      <div class="headrow"><div><h2>جلسات الجرد داخل ملف التكليف المحدد</h2></div><button id="openSessionCreateFromTab" class="primary" type="button">إنشاء جلسة جرد</button></div>
805:      <div class="panel"><div id="sessionTable" class="tablewrap"><div class="empty">لا توجد جلسات.</div></div></div>
806:     </section>
807:     
808:     <div id="operationCreateModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="operationCreateTitle">
809:      <div class="dialog-card cf-modal-wide">
810:       <div class="headrow"><div><h3 id="operationCreateTitle">إنشاء مهمة جرد</h3></div><button id="closeOperationCreateModalTop" type="button" class="soft">إغلاق</button></div>
811:       <div class="panel"><form id="sessionForm">
812:        <div class="fields">
813:         <div class="field"><label for="taskClient">العميل</label><select id="taskClient" required></select></div>
814:         <div class="field"><label for="sessionName">اسم المهمة</label><input id="sessionName" required maxlength="160" placeholder="مثال: جرد يناير 2027 - فرع المعادي"></div>
815:         <div class="field"><label for="taskBranchLocation">الفرع</label><select id="taskBranchLocation" required><option value="">اختر الفرع</option></select><button id="manageTaskClientLocations" type="button" class="soft">إدارة فروع العميل</button></div>
816:         <div class="field"><label for="taskSiteLocation">الموقع داخل الفرع (اختياري)</label><select id="taskSiteLocation" disabled><option value="">بدون تحديد — كامل الفرع</option></select><small class="hint" id="taskSiteHint">اختر فرعاً قائماً أولاً لعرض المواقع التابعة له.</small></div>
817:         <div class="field"><label for="sessionOperationType">نوع الجرد</label><select id="sessionOperationType"><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي / مفاجئ</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق ومراجعة</option><option value="other">أخرى</option></select></div>
818:         <div class="field"><label for="sessionStart">موعد البداية</label><input id="sessionStart" type="datetime-local" required></div>
819:        </div>
820:        <p id="taskWorkspaceNotice" class="hint" role="status" aria-live="polite">اختر فرعاً مسجلاً للعميل قبل حفظ المهمة.</p>
821:        <details class="cf-operation-extra" id="operationCreateAdvanced">
822:         <summary>خيارات إضافية (اختياري)</summary>
823:         <div class="fields">
824:          <div class="field"><label for="sessionOperationCode">كود المهمة</label><input id="sessionOperationCode" maxlength="40" pattern="[A-Za-z0-9_-]{2,40}"></div>
825:          <div class="field"><label for="sessionTimezone">المنطقة الزمنية</label><select id="sessionTimezone"><option value="Africa/Cairo">القاهرة</option><option value="Asia/Riyadh">الرياض</option><option value="Asia/Dubai">دبي</option><option value="UTC">UTC</option></select></div>
826:          <div class="field"><label for="sessionEnd">موعد النهاية (اختياري)</label><input id="sessionEnd" type="datetime-local"></div>
827:          <div class="field"><label for="sessionPriority">الأولوية</label><select id="sessionPriority"><option value="1">حرجة</option><option value="2">عالية</option><option value="3" selected>عادية</option><option value="4">منخفضة</option><option value="5">لاحقاً</option></select></div>
828:          <div class="field"><label for="sessionMode">طريقة العد</label><select id="sessionMode"><option value="barcode">باركود</option><option value="mixed" selected>مختلط</option><option value="manual">يدوي</option></select></div>
829:          <div class="field full"><label for="sessionInstructions">تعليمات المهمة</label><input id="sessionInstructions" maxlength="2000" placeholder="تعليمات مختصرة لفريق التنفيذ"></div>
830:         </div>
831:        </details>
832:        <details class="cf-operation-assignment"><summary>إسناد الفرق والأفراد (اختياري)</summary>
833:         <div class="field full"><label for="sessionTeams">الفرق الجاهزة</label><select id="sessionTeams" class="cf-team-select" multiple size="4"></select></div>
834:         <div class="field full"><label for="sessionTeam">أفراد إضافيون</label><select id="sessionTeam" class="cf-team-select" multiple size="4"></select></div>
835:        </details>
836:        <details class="cf-operation-assignment"><summary>إعدادات العد الإضافية</summary>
837:         <div class="cf-grid-2"><label><input id="sessionShowExpected" type="checkbox"> إظهار الرصيد الدفتري للمصرح لهم</label><label><input id="sessionCaptureImages" type="checkbox" checked> السماح بالصور</label><label><input id="sessionRequireImages" type="checkbox"> إلزام الصور</label><label><input id="sessionAllowUnknown" type="checkbox"> السماح بصنف غير معروف</label></div>
838:        </details>
839:        <div class="actions"><button class="primary" type="submit">إنشاء المهمة</button><button id="closeOperationCreateModal" class="soft" type="button">إلغاء</button></div>
840:        <p class="hint">إنشاء المهمة لا يسجل كميات ولا يرحّل مخزوناً أو قيوداً مالية.</p>
841:       </form></div>
842:      </div>
843:     </div>
844:     <section id="tab-operations" class="section">
845:      <div class="headrow"><div><h2>إدارة العمليات</h2></div><div class="actions"><button id="newOperationButton" data-operation-manage class="primary" type="button"><i class="fa-solid fa-plus" aria-hidden="true"></i> مهمة جديدة</button><button id="refreshOperations" class="soft" type="button">تحديث</button></div></div>
846:      <div class="grid"><div class="stat"><small>قيد التنفيذ</small><strong id="kActiveOperations">0</strong></div><div class="stat"><small>مخططة / متوقفة</small><strong id="kPendingOperations">0</strong></div><div class="stat"><small>قيد المراجعة</small><strong id="kReviewOperations">0</strong></div><div class="stat"><small>إجمالي المهام</small><strong id="kAllOperations">0</strong></div></div>
847:      <div class="panel cf-operation-filters">
848:       <div class="fields cf-operation-primary-filters">
849:        <div class="field"><label for="operationSearch">بحث بالعميل أو الفرع أو اسم المهمة أو الكود</label><input id="operationSearch" type="search" autocomplete="off" placeholder="اكتب اسم العميل أو المهمة أو الفرع…"></div>
850:        <div class="field"><label for="operationStatus">حالة المهمة</label><select id="operationStatus"><option value="">كل الحالات</option><option value="planned">مخططة</option><option value="active">قيد التنفيذ</option><option value="paused">متوقفة مؤقتاً</option><option value="review">قيد المراجعة</option><option value="completed">مكتملة</option><option value="cancelled">ملغاة</option></select></div>
851:       </div>
852:       <details class="cf-operation-advanced"><summary>تصفية متقدمة</summary>
853:        <div class="fields">
854:         <div class="field"><label for="operationTypeFilter">نوع الجرد</label><select id="operationTypeFilter"><option value="">كل الأنواع</option><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق</option><option value="other">أخرى</option></select></div>
855:         <div class="field"><label for="operationFrom">من تاريخ الإنشاء</label><input id="operationFrom" type="date"></div>
856:         <div class="field"><label for="operationTo">إلى تاريخ الإنشاء</label><input id="operationTo" type="date"></div>
857:        </div><div class="actions"><button id="resetOperationFilters" type="button" class="soft">مسح المرشحات</button></div>
858:       </details>
859:      </div>
860:      <div class="panel"><div class="row"><h3 class="grow">سجل جميع المهام</h3><span class="pill" id="operationResultCount">0 مهمة</span></div><div id="operationsTable" class="tablewrap"><div class="empty">جار تحميل سجل العمليات…</div></div><div id="operationsPager" class="actions"></div></div>
861:      <div id="operationDetail" class="hidden">
862:       <div class="panel">
863:        <div class="headrow"><div><h3 id="operationDetailTitle">تفاصيل المهمة</h3><div class="hint" id="operationDetailMeta"></div></div><div class="actions"><button id="operationDetailClose" type="button" class="soft">إغلاق التفاصيل</button><button id="operationTeamKpiOpen" type="button" class="soft" hidden>مؤشرات الفريق</button><button id="previewOperation" type="button" class="soft">معاينة / طباعة</button><button id="exportOperationXlsx" data-owner-only type="button" class="soft">تقرير تشغيلي Excel</button><button id="exportClientBalance" data-owner-only type="button" class="primary" disabled>نتائج الجرد للعميل (Excel — بدون صور)</button><button id="exportOperationCsv" data-owner-only type="button" class="soft">CSV</button></div></div>
864:        <div class="grid"><div class="stat"><small>عمليات العد</small><strong id="operationEntryCount">0</strong></div><div class="stat"><small>أفراد المهمة</small><strong id="operationTeamCount">0</strong></div><div class="stat"><small>الأصناف النشطة</small><strong id="operationProductCount">0</strong></div><div class="stat"><small>تغطية الأصناف</small><strong id="operationCoverage">—</strong></div></div>
865:        <div class="cf-operation-progress" aria-live="polite"><div class="headrow"><strong>تقدم الأصناف</strong><span id="operationProgressLabel">—</span></div><div class="cf-operation-progress-track"><span id="operationProgressBar" style="width:0%"></span></div><small id="operationProgressCaption">يظهر تقدم التغطية بعد تحميل الأصناف أو الأرصدة المرجعية.</small></div>
866:       </div>
867:       <div class="panel hidden" id="sessionWorkflowPanel"><div id="sessionWorkflowContent"></div></div>
868:       <div class="panel" id="operationRecentPanel"><div class="headrow"><div><h3>آخر 10 عمليات مسح</h3></div><button id="refreshOperationRecent" type="button" class="soft">تحديث المسحات</button></div><div id="operationRecentEntries" class="tablewrap" aria-live="polite"><div class="empty">اختر مهمة لعرض أحدث المسحات.</div></div></div>
869:       <div class="panel" id="operationEntryLedger"><div class="headrow"><div><h3>سجل الأصناف التي تم جردها</h3></div><span class="pill" id="operationEntryPageLabel">لا توجد سجلات</span></div><div id="operationEntryTable" class="tablewrap" aria-live="polite"><div class="empty">اختر مهمة لعرض الأصناف.</div></div><div class="actions"><button id="operationEntriesPrev" type="button" class="soft" disabled>السابق</button><button id="operationEntriesNext" type="button" class="soft" disabled>التالي</button></div></div>
870:       <details class="cf-operation-detail-group"><summary>الفريق والاستيراد وإعدادات المهمة</summary>
871:        <div class="split">
872:        <div class="panel" id="operationSupervisorPanel">
873:         <h3>المشرف المسؤول عن العملية</h3>
874:         <div class="field"><label for="operationAddSupervisor">مشرف مرتبط بهذا التكليف</label><select id="operationAddSupervisor"><option value="">لا يوجد مشرف محدد</option></select></div>
875:         <div class="actions"><button id="operationAssignSupervisor" type="button" class="primary">حفظ تكليف المشرف</button><button id="operationClearSupervisor" type="button" class="soft">إلغاء تكليف المشرف</button></div>
876:         <div id="operationSupervisorStatus" class="hint" style="margin-top:8px" aria-live="polite">لا يوجد مشرف محدد لهذه العملية.</div>
877:        </div>
878:        <div class="panel">
879:         <h3>الفرق المسندة لهذه العملية</h3>
880:         <div class="field"><label for="operationAddTeam">إضافة فريق جاهز</label><select id="operationAddTeam"><option value="">اختر فريقاً</option></select></div>
881:         <button id="operationAssignTeam" type="button" class="primary">إسناد الفريق إلى العملية</button>
882:         <div id="operationTeamAssignments" class="tablewrap" style="margin-top:12px"><div class="empty">لا توجد فرق مسندة.</div></div>
883:         <hr style="margin:16px 0;border-color:var(--line)">
884:         <h3>إسناد أفراد إضافيين</h3>
885:         <div class="field"><label>إضافة مستخدم مسجل في التكليف</label><select id="operationAddMember"><option value="">اختر المستخدم</option></select></div>
886:         <button id="operationAssignMember" type="button" class="soft">إضافة إلى العملية</button>
887:         <div id="operationTeamList" class="tablewrap" style="margin-top:12px"><div class="empty">لا يوجد فريق مسند بعد.</div></div>
888:        </div>
889:        <div class="panel">
890:         <h3>استيراد جدول الأصناف</h3>
891:         <p class="hint">يرتبط الرصيد المرجعي بالعملية المحددة فقط ولا ينشئ حركة مخزون.</p>
892:         <input id="operationImportFile" type="file" accept=".csv,.xlsx,.xls,text/csv">
893:         <div class="actions"><button id="operationPreviewImport" type="button" class="soft">معاينة الملف</button><button id="operationCommitImport" type="button" class="primary" disabled>اعتماد الاستيراد</button></div>
894:         <div id="operationImportPreview" class="hint" style="margin-top:10px"></div><div id="operationImportResult" class="hint"></div>
895:         <div id="operationImportHistory" class="tablewrap" style="margin-top:12px"></div><div id="operationImportDetails" style="margin-top:10px"></div>
896:        </div>
897:       </div>
898:       <div class="panel" data-owner-only><h3>ملفات التصدير السابقة</h3><div id="operationExportHistory" class="tablewrap"><div class="empty">لا توجد ملفات تصدير بعد.</div></div></div>
899:       <div class="panel"><h3>ملخص التسوية ونتائج الجرد</h3><div id="operationReconciliation" class="tablewrap"><div class="empty">لم يتم احتساب تسوية بعد.</div></div></div>
900:        </details>
901:      </div>
902:      <div id="operationTeamKpiModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="operationTeamKpiTitle"><div class="dialog-card cf-modal-wide"><div class="headrow"><div><h3 id="operationTeamKpiTitle">مؤشرات أداء فريق المهمة</h3></div><button id="closeOperationTeamKpiModal" type="button" class="soft">إغلاق</button></div><div id="operationTeamKpiStats" class="cf-operation-team-stats"></div><div id="operationTeamKpiTable" class="tablewrap"><div class="empty">اختر مؤشرات الفريق لتحميل البيانات.</div></div></div></div>
903: <details id="ownerOperationsTools" class="panel cf-owner-operations-tools" data-owner-only>
904:      <summary>سجل العد والفروقات</summary>
905:      <div class="cf-owner-operations-content">
906:      <div class="headrow"><div><h3>إدارة سجلات العد</h3></div>
907:       <div class="actions" style="margin-top:0"><span id="ownerCockpitSecurityState" class="pill ok">تم التحقق من هوية المالك</span><button id="ownerCockpitRefresh" type="button" class="soft">تحديث اللوحة</button></div>
908:      </div>
909:      <div class="cf-owner-cockpit-kpis">
910:       <div class="stat"><small>إجمالي سجلات العد</small><strong id="ownerCockpitTotalCount">—</strong><span class="hint">كل العمليات المسجلة</span></div>
911:       <div class="stat"><small>سجلات بدون صنف مرتبط</small><strong id="ownerCockpitUnknownCount">—</strong><span class="hint">باركود غير معروف أو سياق غير محلول</span></div>
912:       <div class="stat"><small>ملفات التكليف</small><strong id="ownerCockpitProjectCount">—</strong><span class="hint">ضمن المنصة</span></div>
913:       <div class="stat"><small>عمليات الجرد</small><strong id="ownerCockpitSessionCount">—</strong><span class="hint">ضمن المنصة</span></div>
914:      </div>
915:      <div class="panel">
916:       <div class="headrow"><div><h3>سجل العد المركزي</h3></div><span id="ownerCockpitPageLabel" class="pill">—</span></div>
917:       <div class="cf-owner-cockpit-filters">
918:        <div class="field"><label for="ownerCockpitProjectFilter">ملف التكليف</label><select id="ownerCockpitProjectFilter"><option value="">كل الملفات</option></select></div>
919:        <div class="field"><label for="ownerCockpitSessionFilter">عملية الجرد</label><select id="ownerCockpitSessionFilter"><option value="">كل العمليات</option></select></div>
920:        <div class="field"><label for="ownerCockpitSearch">بحث بالباركود</label><input id="ownerCockpitSearch" type="search" maxlength="100" placeholder="باركود الصنف أو الباركود الخام"></div>
921:        <button id="ownerCockpitApplyFilters" type="button" class="primary">تطبيق</button><button id="ownerCockpitClearFilters" type="button" class="soft">مسح الفلاتر</button>
922:       </div>
923:       
924:       <span id="ownerCockpitLedgerStatus" class="sr-only" role="status" aria-live="polite">لم يبدأ تحميل سجل العد.</span>
925:       <div id="ownerCockpitTable" class="tablewrap cf-owner-cockpit-ledger" aria-live="polite"><div class="empty">جارٍ تحميل سجل العد عند فتح اللوحة.</div></div>
926:       <div class="cf-owner-cockpit-pager"><div><button id="ownerCockpitPrev" type="button" class="soft" disabled>السابق</button><button id="ownerCockpitNext" type="button" class="soft" disabled>التالي</button><span id="ownerCockpitPagerLabel" class="hint">—</span></div><span class="hint">50 سجلاً في الصفحة</span></div>
927:      </div>
928:      <div class="panel">
929:       <div class="headrow"><div><h3>لوحة فروقات الرصيد المتوقع</h3></div>
930:        <div class="field" style="min-width:min(360px,100%)"><label for="ownerCockpitVarianceSession">عملية الجرد</label><select id="ownerCockpitVarianceSession"><option value="">اختر عملية لعرض الفروقات</option></select></div></div>
931:       <div id="ownerCockpitVarianceSummary" class="cf-owner-cockpit-variance-kpis"><div class="stat"><small>المتوقع</small><strong>—</strong></div><div class="stat"><small>المعدود</small><strong>—</strong></div><div class="stat"><small>الفرق</small><strong>—</strong></div><div class="stat"><small>التغطية</small><strong>—</strong></div></div>
932:       <div class="cf-owner-cockpit-note">الرصيد المتوقع Snapshot محمي بعد بدء العد أو التسوية. لا توجد أوامر تعديل للأرصدة المرجعية في لوحة المالك؛ تعديل سجل العد لا يغيّر ملف الرصيد المتوقع.</div>
933:       <div id="ownerCockpitVarianceTable" class="tablewrap" style="margin-top:12px"><div class="empty">اختر عملية جرد لعرض فروقات المواقع.</div></div>
934:      </div>
935:      <div class="cf-owner-cockpit-note">تتطلب عمليات التعديل والحذف سبباً وتأكيداً. سياسة الهوية الحالية تسقط إدخالات تدقيق مالك المنصة عمداً، لذلك لا تُنشأ سجلات count_audit_log لهذه الإجراءات، والسبب لا يُحفظ في سجل التدقيق. قد تمنع قيود الارتباط حذف سجل مرتبط بتنبيه أو صورة أو حلّ باركود أو حدث لاحق؛ لا تحذف اللوحة هذه الأدلة تلقائياً.</div>
936:      </div>
937:     </details>
938:     </section>
939:     <section id="tab-license" class="section" data-owner-only>
940:      <div class="headrow"><h2>إعدادات المالك والتراخيص</h2></div>
941:      <div class="panel">
942:       <h3>بيانات دخول مالك CountFlow</h3>
943:       <div class="field"><label for="ownerCurrentEmail">البريد الحالي المعتمد</label><input id="ownerCurrentEmail" type="email" readonly></div>
944:       <p class="hint">تغيير البريد لا يغيّر هوية المالك الثابتة. سيُرسل رابط تأكيد إلى البريد الجديد، ويظل البريد الحالي فعالاً حتى إتمام التأكيد. إعادة تعيين بيانات دخول المالك متاحة من هذه الشاشة وحدها.</p>
945:       <div class="field"><label for="ownerCurrentPassword">كلمة المرور الحالية للتأكيد</label><input id="ownerCurrentPassword" type="password" autocomplete="current-password" required></div>
946:       <div class="field"><label for="ownerNewEmail">البريد الإلكتروني الجديد (اختياري)</label><input id="ownerNewEmail" type="email" autocomplete="email" placeholder="name@example.com"></div>
947:       <div class="field"><label for="ownerNewPassword">كلمة المرور الجديدة (اختياري، 12 حرفاً على الأقل)</label><input id="ownerNewPassword" type="password" minlength="12" autocomplete="new-password"></div>
948:       <div class="field"><label for="ownerNewPasswordConfirm">تأكيد كلمة المرور الجديدة</label><input id="ownerNewPasswordConfirm" type="password" minlength="12" autocomplete="new-password"></div>
949:       <div class="actions"><button id="saveOwnerCredentials" class="primary" type="button">حفظ بيانات الدخول</button></div>
950:       <div id="ownerCredentialsStatus" class="hint" role="status" aria-live="polite" style="margin-top:10px"></div>
951:      </div>
952:      <div class="panel">
953:       <h3>عناوين البريد المرتبطة بالتراخيص والإشعارات</h3>
954:       <p class="hint">أضف أي عدد من عناوين البريد، عنواناً في كل سطر.  تُحفظ هذه القائمة في إعدادات CountFlow ولا تُستخدم لمنح صلاحية دخول أو مالك.</p>
955:       <div class="field"><label for="licenseEmails">قائمة عناوين البريد</label><textarea id="licenseEmails" rows="9" style="width:100%;padding:12px;border:1px solid var(--line);border-radius:10px;font:inherit;resize:vertical" placeholder="owner@rawaea.com&#10;accounts@example.com"></textarea></div>
956:       <div class="actions"><button id="saveLicenseEmails" class="primary" type="button">حفظ قائمة البريد</button><button id="reloadLicenseEmails" class="soft" type="button">إعادة تحميل</button></div>
957:       <div id="licenseEmailStatus" class="hint" style="margin-top:10px"></div>
958:      </div>
959:     </section>
960:     <section id="tab-audit" class="section" data-owner-only>
961:      <div class="headrow"><h2>سجل التدقيق</h2></div><div class="panel"><div id="auditTable" class="tablewrap"><div class="empty">لا توجد أحداث تدقيق بعد.</div></div></div>
962:     </section>
963: 
964:     
965:    </main>
966:   </div>
967:  </div>
968: </div>
969: <div id="memberPasswordModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="memberPasswordTitle">
970:  <form id="memberPasswordForm" class="dialog-card">
971:   <div class="headrow"><h3 id="memberPasswordTitle">تعيين كلمة مرور جديدة</h3><button type="button" id="closeMemberPasswordModal" class="soft">إغلاق</button></div>
972:   <p id="memberPasswordTarget" class="hint">تغيير كلمة المرور لحساب المستخدم المحدد.</p>
973:   <div class="field"><label for="memberNewPassword">كلمة المرور الجديدة (10 أحرف على الأقل)</label><input id="memberNewPassword" type="password" minlength="10" autocomplete="new-password" required></div>
974:   <div class="field"><label for="memberNewPasswordConfirm">تأكيد كلمة المرور</label><input id="memberNewPasswordConfirm" type="password" minlength="10" autocomplete="new-password" required></div>
975:   <p class="hint">سيؤثر التغيير على حساب الدخول نفسه في جميع التكليفات المرتبطة بهذا المستخدم. أبلغ المستخدم بكلمة المرور الجديدة عبر قناة آمنة.</p>
976:   <div class="actions"><button type="submit" id="saveMemberPassword" class="primary">حفظ كلمة المرور</button><button type="button" id="cancelMemberPasswordModal" class="soft">إلغاء</button></div>
977:   <div id="memberPasswordStatus" class="hint" role="status" aria-live="polite"></div>
978:  </form>
979: </div>
980: <div id="toast" class="toast hidden" role="status" aria-live="polite"></div>
981: <script>
982: (()=> {
983:  'use strict';
984:  const SUPABASE_URL=window.CF_Core.SUPABASE_URL;
985:  const SUPABASE_PUBLISHABLE_KEY=window.CF_Core.PUBLISHABLE_KEY;
986:  const db=window.CF_Core.createClient({auth:{persistSession:true,autoRefreshToken:true,detectSessionInUrl:true}});
987:  const $=id=>document.getElementById(id);
988:  const state={user:null,platformOwner:false,projectRoleMode:null,projectAdminMemberships:[],projectModeAccess:new Map(),canManageRoles:false,allowedApplicationCodes:new Set(),roleClientId:null,clientId:null,clientRole:null,clients:[],clientDirectoryRows:[],clientDirectoryManagers:[],clientDirectoryPage:1,clientDirectoryPageSize:25,clientDirectoryTotal:0,clientSort:'created_at',clientSortAsc:false,clientSearchTimer:null,roles:[],permissions:[],roleMap:new Map(),rolePermissions:new Map(),catalogProducts:[],catalogPage:1,catalogTotal:0,catalogSort:'name',catalogSortAsc:true,catalogImageUrls:new Map(),catalogImageToken:0,catalogRequestToken:0,catalogEditorImageToken:0,catalogSearchTimer:null,globalImagePreviewObjectUrl:null,globalImageCleared:false,catalogClientId:null,catalogOptionProducts:[],catalogClientRows:[],catalogView:'global',canManageClientCatalog:false,overviewRows:[],overviewLoadedAt:null,overviewRequestToken:0,overviewError:null,overviewRealtimeStatus:'CONNECTING',platformKpis:{},teamRows:[],teamRosterRows:[],teamSelectedId:null,project:null,projects:[],products:[],members:[],locations:[],sessions:[],allMembers:[],allAccounts:[],allSessions:[],operationBranches:new Map(),operationSites:new Map(),operationManageProjects:new Set(),assignmentCounts:{},operationRecentRequestToken:0,operationMemberKpisRequestToken:0,operationEntryPage:0,operationEntryPageSize:50,ownerCockpitRows:[],ownerCockpitPage:1,ownerCockpitPageSize:50,ownerCockpitTotal:0,ownerCockpitUnknownTotal:0,ownerCockpitRequestToken:0,ownerCockpitProducts:new Map(),ownerCockpitLocations:new Map(),ownerCockpitMembers:new Map(),ownerCockpitSearch:'',productImageUrls:new Map(),productImageToken:0,editingProductImageRef:null,productImageCleared:false,productImagePreviewObjectUrl:null,passwordResetMemberId:null,selectedSession:null,workflowSessionId:null,workflowData:null,operationImportRows:[],operationImportRowCount:0,operationImportFormat:'csv',clientCatalogImport:{file:null,count:0,headers:[],sample:[],mapping:{},busy:false,checksum:'',sourceFormat:'',stats:{processed:0,catalogInserted:0,catalogMatched:0,clientInserted:0,clientUpdated:0,duplicates:0,rejected:0,errors:[]}},productImportChecksum:'',productImportRows:[],productImportRowCount:0,productImportHeaders:[],productImportMapping:{},productImportMappingId:null,productImportSourceFormat:'csv',productImportFileName:'',productPage:1,productTotal:0,productQuery:'',productScrollTop:0,operationSort:'created_at',operationSortAsc:false,operationPage:1,globalChannel:null,globalRefreshTimer:null,globalPollTimer:null,busy:false};
989:  const IMPORT_DETAIL_PAGE_SIZE=500,MAX_PRODUCT_IMAGE_BYTES=1024*1024;let importDetailBatchId=null,importDetailTargetId='productImportDetails',importDetailOffsets={errors:0,warnings:0},importDetailTotals={errors:0,warnings:0};
990:  const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
991:  const notify=(msg,bad=false)=>{const el=$('toast');el.textContent=msg;el.style.background=bad?'#8f2630':'var(--navy)';el.classList.remove('hidden');clearTimeout(notify.timer);notify.timer=setTimeout(()=>el.classList.add('hidden'),3600)};
992:  let tableSkeletonSequence=0;
993:  function renderTableSkeleton(targetId,rowCount=5,columnCount=5){
994:   const host=$(targetId);if(!host)return null;
995:   const token=String(++tableSkeletonSequence);host.dataset.cfSkeletonToken=token;host.setAttribute('aria-busy','true');
996:   const headers=Array.from({length:columnCount},()=>'<th><span class="cf-skeleton-line"></span></th>').join('');
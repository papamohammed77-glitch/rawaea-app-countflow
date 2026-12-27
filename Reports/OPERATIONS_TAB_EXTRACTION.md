# CountFlow — Operations Tab Extraction

**Date:** 2026-12-01 (Africa/Cairo)  
**Source:** [countflow-admin.html — main raw](https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/main/countflow-admin.html)  
**Source SHA:** `539d8cd6e1c24f062abdaca3413013aae7d9e6c1`  
**Branch at extraction:** `main`  
**Source lines:** 4056  
**Extracted source lines (HTML + JS + handlers + structures; repeated lines are counted in each requested extract):** 753

> Extraction is verbatim from the source SHA above. Line labels are added as `L#### |`; content after the separator preserves the original source line. No application source was modified.

## 1. HTML Structure

**Terminology check:** the navigation does not contain the exact tab label «إدارة العمليات»; its actual label is «سجل العمليات». «ملفات التكليف ومشاريع العملاء» is the separate project/engagement view. «جلسات الجرد» and «المواقع» are separate views.

### ملفات التكليف / إنشاء المشروع والعملية الأولى

Source lines 470-486

```html
L0470 | <section id="tab-projects" class="section"><div class="headrow"><div><h2>ملفات التكليف ومشاريع العملاء</h2><p class="hint">ملف التكليف مساحة دائمة لأصناف العميل ومواقعه وأعضائه؛ تنشأ بداخله عمليات جرد متكررة دون إعادة إدخال الأصناف.</p></div></div>
L0471 |      <div class="split"><div class="panel"><h3>إنشاء ملف تكليف والعملية الأولى</h3><form id="projectForm">
L0472 |       <div class="field" data-owner-only><label for="projectClient">العميل</label><select id="projectClient" required><option value="">اختر العميل</option></select></div>
L0473 |       <div class="fields">
L0474 |        <div class="field"><label for="projectName">اسم المشروع</label><input id="projectName" required maxlength="160"></div><div class="field"><label for="projectCode">كود المشروع</label><input id="projectCode" required maxlength="40" pattern="[A-Za-z0-9_-]{2,40}"></div>
L0475 |        <div class="field"><label for="operationName">اسم العملية</label><input id="operationName" required maxlength="160"></div><div class="field"><label for="operationCode">كود العملية</label><input id="operationCode" maxlength="40" pattern="[A-Za-z0-9_-]{2,40}"></div>
L0476 |        <div class="field"><label for="operationType">نوع العملية</label><select id="operationType"><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي / مفاجئ</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق ومراجعة</option><option value="other">أخرى</option></select></div>
L0477 |        <div class="field"><label for="branchName">الفرع / الموقع الرئيسي</label><input id="branchName" required maxlength="120"></div><div class="field"><label for="branchCode">كود الفرع</label><input id="branchCode" required maxlength="40"></div>
L0478 |        <div class="field"><label for="operationStart">بداية التنفيذ</label><input id="operationStart" type="datetime-local"></div><div class="field"><label for="operationEnd">نهاية التنفيذ</label><input id="operationEnd" type="datetime-local"></div>
L0479 |        <div class="field"><label for="operationTimezone">المنطقة الزمنية</label><select id="operationTimezone"><option value="Africa/Cairo">القاهرة</option><option value="Asia/Riyadh">الرياض</option><option value="Asia/Dubai">دبي</option><option value="UTC">UTC</option></select></div>
L0480 |        <div class="field"><label for="operationPriority">الأولوية</label><select id="operationPriority"><option value="1">حرجة</option><option value="2">عالية</option><option value="3" selected>عادية</option><option value="4">منخفضة</option><option value="5">لاحقاً</option></select></div>
L0481 |        <div class="field"><label for="operationMode">طريقة العد</label><select id="operationMode"><option value="barcode">باركود</option><option value="mixed" selected>مختلط</option><option value="manual">يدوي</option></select></div>
L0482 |        <div class="field"><label for="operationInstructions">تعليمات الفريق</label><input id="operationInstructions" maxlength="2000"></div>
L0483 |       </div>
L0484 |       <div class="cf-grid-2"><label><input id="showExpectedQuantity" type="checkbox"> إظهار الرصيد الدفتري</label><label><input id="captureImages" type="checkbox" checked> السماح بالصور</label><label><input id="requireImages" type="checkbox"> إلزام الصور</label><label><input id="allowUnknownProducts" type="checkbox"> قبول الأصناف غير المعروفة</label></div>
L0485 |       <div class="actions"><button class="primary">إنشاء ملف التكليف والعملية الأولى</button></div><p class="hint">إنشاء العملية لا يسجل كميات ولا ينشئ حركة مخزون.</p>
L0486 |      </form></div><div class="panel"><h3>ملفات التكليف</h3><div id="projectList" class="empty">جار التحميل…</div></div></div></section>
```

### إدارة فرق العمل المرتبطة بالتكليف والعملية

Source lines 560-611

```html
L0560 | <section id="tab-teams" class="section">
L0561 |      <div class="headrow">
L0562 |       <div><h2>إدارة فرق العمل</h2><p class="hint">كوّن فرقاً ثابتة قابلة لإعادة الاستخدام عبر عمليات الجرد، مع حفظ لقطة مستقلة لأعضاء كل عملية عند الإسناد.</p></div>
L0563 |       <button id="teamsRefresh" type="button" class="soft">تحديث الفرق</button>
L0564 |      </div>
L0565 |      <div class="cf-team-kpis">
L0566 |       <article class="stat"><small>إجمالي الفرق</small><strong id="teamsTotalCount">0</strong></article>
L0567 |       <article class="stat"><small>فرق نشطة</small><strong id="teamsActiveCount">0</strong></article>
L0568 |       <article class="stat"><small>عمليات نشطة ضمن الفرق</small><strong id="teamsActiveOperations">0</strong></article>
L0569 |       <article class="stat"><small>أعضاء مؤهلون للعد</small><strong id="teamsActiveMembers">0</strong></article>
L0570 |      </div>
L0571 |      <div class="split">
L0572 |       <div class="panel">
L0573 |        <h3>إنشاء فريق جديد</h3>
L0574 |        <form id="teamForm">
L0575 |         <div class="field"><label for="teamProject">ملف التكليف</label><select id="teamProject" required></select></div>
L0576 |         <div class="field"><label for="teamName">اسم الفريق</label><input id="teamName" required minlength="2" maxlength="120" placeholder="مثال: فريق الجرد الرئيسي"></div>
L0577 |         <div class="field"><label for="teamDescription">وصف الفريق (اختياري)</label><textarea id="teamDescription" rows="3" maxlength="1000" placeholder="نطاق العمل أو التخصص"></textarea></div>
L0578 |         <div class="actions"><button type="submit" class="primary">إنشاء الفريق</button></div>
L0579 |         <p class="hint">لا يتم إنشاء حسابات أو تغيير صلاحيات المستخدمين من هنا. أضف فقط أعضاء التكليف النشطين الذين لديهم صلاحية تسجيل العد.</p>
L0580 |        </form>
L0581 |       </div>
L0582 |       <div class="panel">
L0583 |        <h3>سجل الفرق وأداؤها</h3>
L0584 |        <div class="cf-filter-grid">
L0585 |         <select id="teamProjectFilter"><option value="">كل ملفات التكليف</option></select>
L0586 |         <select id="teamStatusFilter"><option value="">كل الحالات</option><option value="active">نشط</option><option value="paused">متوقف مؤقتاً</option><option value="archived">مؤرشف</option></select>
L0587 |         <input id="teamSearch" placeholder="بحث باسم الفريق أو الكود">
L0588 |        </div>
L0589 |        <div id="teamTable" class="tablewrap"><div class="empty">جار تحميل الفرق…</div></div>
L0590 |       </div>
L0591 |      </div>
L0592 |      <div id="teamDetailPanel" class="panel hidden">
L0593 |       <div class="headrow">
L0594 |        <div><h3 id="teamDetailTitle">أعضاء الفريق</h3><p id="teamDetailMeta" class="hint"></p></div>
L0595 |        <div class="actions"><button id="teamPauseButton" type="button" class="soft">إيقاف مؤقت</button><button id="teamArchiveButton" type="button" class="danger">أرشفة الفريق</button><button id="teamDetailClose" type="button" class="soft">إغلاق</button></div>
L0596 |       </div>
L0597 |       <div class="cf-team-detail-grid">
L0598 |        <article><small>أعضاء مؤهلون ونشطون</small><strong id="teamDetailMembers">0</strong></article>
L0599 |        <article><small>عمليات مسندة</small><strong id="teamDetailAssignedOperations">0</strong></article>
L0600 |        <article><small>عمليات قيد التنفيذ</small><strong id="teamDetailActiveOperations">0</strong></article>
L0601 |        <article><small>أحداث العد المسجلة</small><strong id="teamDetailEntries">0</strong></article>
L0602 |       </div>
L0603 |       <div class="field">
L0604 |        <label for="teamMemberSelect">إضافة أعضاء مؤهلين للعد</label>
L0605 |        <select id="teamMemberSelect" class="cf-team-select" multiple size="7"></select>
L0606 |        <div class="actions"><button id="teamAddMembers" type="button" class="primary">إضافة إلى الفريق</button></div>
L0607 |        <p class="hint">المستخدم الذي لا يحمل صلاحية count.entry.create لن يظهر هنا ولن تقبل قاعدة البيانات إضافته، حتى لو كان دوره يحمل اسماً تشغيلياً.</p>
L0608 |       </div>
L0609 |       <div id="teamRosterTable" class="tablewrap"><div class="empty">اختر فريقاً لعرض أعضائه.</div></div>
L0610 |      </div>
L0611 |     </section>
```

### المواقع والهيكل المكاني

Source lines 613-623

```html
L0613 | <section id="tab-locations" class="section">
L0614 |      <div class="headrow"><h2>الهيكل المكاني للجرد</h2></div>
L0615 |      <div class="split">
L0616 |       <div class="panel"><h3>إضافة موقع</h3><form id="locationForm"><div class="fields">
L0617 |        <div class="field"><label>نوع الموقع</label><select id="locationType"><option value="site">موقع عام</option><option value="branch">فرع</option><option value="store">متجر</option><option value="warehouse">مستودع</option><option value="floor">دور</option><option value="department">قسم</option><option value="zone">منطقة</option><option value="aisle">ممر</option><option value="rack">رف تخزين</option><option value="shelf">رف</option><option value="bin">خانة</option><option value="role">موقع مخصص</option></select></div>
L0618 |        <div class="field"><label>الموقع الأب</label><select id="locationParent"><option value="">بدون أب (جذر)</option></select></div>
L0619 |        <div class="field"><label>الكود</label><input id="locationCode" required maxlength="80"></div><div class="field"><label>الاسم</label><input id="locationName" required maxlength="150"></div>
L0620 |       </div><div class="actions"><button class="primary">إضافة الموقع</button></div></form></div>
L0621 |       <div class="panel"><h3>المواقع المسجلة</h3><div id="locationTable" class="tablewrap"><div class="empty">لا توجد مواقع بعد.</div></div></div>
L0622 |      </div>
L0623 |     </section>
```

### جلسات الجرد وسير عمل الجلسة

Source lines 624-628

```html
L0624 | <section id="tab-sessions" class="section">
L0625 |      <div class="headrow"><div><h2>جلسات الجرد داخل ملف التكليف المحدد</h2><p class="hint">هذا عرض تفصيلي لجلسات الملف المختار فقط. سجل العمليات يعرض جميع الملفات المسموح بها.</p></div><button id="openSessionCreateFromTab" class="primary" type="button">إنشاء جلسة جرد</button></div>
L0626 |      <div class="panel"><div id="sessionTable" class="tablewrap"><div class="empty">لا توجد جلسات.</div></div></div>
L0627 |      <div class="panel hidden" id="sessionWorkflowPanel"><div id="sessionWorkflowContent"></div></div>
L0628 |     </section>
```

### نافذة إنشاء عملية/جلسة جديدة

Source lines 630-639

```html
L0630 | <div id="operationCreateModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="operationCreateTitle"><div class="dialog-card cf-modal-wide"><div class="headrow"><div><h3 id="operationCreateTitle">إنشاء عملية جرد جديدة</h3><p class="hint">حدد ملف التكليف وفريق التنفيذ وإعدادات الجرد قبل إنشاء العملية.</p></div><button id="closeOperationCreateModalTop" type="button" class="soft">إغلاق</button></div><div class="panel"><h3>إنشاء جلسة جديدة</h3><form id="sessionForm"><div class="field"><label for="sessionProject">ملف التكليف</label><select id="sessionProject" required></select></div><div class="fields">
L0631 |       <div class="field"><label for="sessionName">اسم العملية</label><input id="sessionName" required maxlength="160"></div><div class="field"><label for="sessionOperationCode">كود العملية</label><input id="sessionOperationCode" maxlength="40"></div>
L0632 |       <div class="field"><label for="sessionOperationType">نوع العملية</label><select id="sessionOperationType"><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي / مفاجئ</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق ومراجعة</option><option value="other">أخرى</option></select></div>
L0633 |       <div class="field"><label for="sessionBranch">الفرع / النطاق الرئيسي (اختياري)</label><select id="sessionBranch"><option value="">بدون تحديد فرع</option></select></div><div class="field"><label for="sessionTimezone">المنطقة الزمنية</label><select id="sessionTimezone"><option value="Africa/Cairo">القاهرة</option><option value="Asia/Riyadh">الرياض</option><option value="Asia/Dubai">دبي</option><option value="UTC">UTC</option></select></div>
L0634 |       <div class="field"><label for="sessionStart">البداية</label><input id="sessionStart" type="datetime-local"></div><div class="field"><label for="sessionEnd">النهاية</label><input id="sessionEnd" type="datetime-local"></div>
L0635 |       <div class="field"><label for="sessionPriority">الأولوية</label><select id="sessionPriority"><option value="1">حرجة</option><option value="2">عالية</option><option value="3" selected>عادية</option><option value="4">منخفضة</option><option value="5">لاحقاً</option></select></div><div class="field"><label for="sessionMode">طريقة العد</label><select id="sessionMode"><option value="barcode">باركود</option><option value="mixed" selected>مختلط</option><option value="manual">يدوي</option></select></div>
L0636 |       <div class="field full"><label for="sessionInstructions">تعليمات</label><input id="sessionInstructions" maxlength="2000"></div></div>
L0637 |       <div class="field full" style="margin:4px 0 12px"><label for="sessionTeams">الفرق الجاهزة لهذه العملية</label><select id="sessionTeams" class="cf-team-select" multiple size="5"></select><p class="hint">يمكن اختيار فريق أو أكثر، وسيتم تثبيت أعضائه وقت إنشاء العملية. يمكنك إعادة استخدام الفريق نفسه في عمليات أخرى.</p></div>
L0638 |       <div class="field full" style="margin:4px 0 12px"><label for="sessionTeam">أفراد إضافيون (اختياري)</label><select id="sessionTeam" class="cf-team-select" multiple size="5"></select><p class="hint">اختر أفراداً إضافيين عند الحاجة. إذا كان الفرد موجوداً ضمن فريق محدد فلن تنشأ له إسنادات مكررة.</p></div><div class="cf-grid-2"><label><input id="sessionShowExpected" type="checkbox"> إظهار الرصيد الدفتري</label><label><input id="sessionCaptureImages" type="checkbox" checked> السماح بالصور</label><label><input id="sessionRequireImages" type="checkbox"> إلزام الصور</label><label><input id="sessionAllowUnknown" type="checkbox"> السماح بصنف غير معروف</label></div>
L0639 |       <div class="actions"><button class="primary" type="submit">إنشاء العملية وإسناد الفريق</button><button id="closeOperationCreateModal" class="soft" type="button">إلغاء</button></div><p class="hint">لا تنشأ قيود كمية بمجرد إنشاء العملية.</p></form></div></div></div>
```

### سجل العمليات وتفاصيل العملية والتعيين والتصدير

Source lines 640-695

```html
L0640 | <section id="tab-operations" class="section">
L0641 |      <div class="headrow"><div><h2>سجل عمليات الجرد — جميع ملفات التكليف</h2><p class="hint">السجل الإداري الشامل. افتح أي عملية لمراجعة الفريق والتقدم والتسوية والمزامنة والتصدير.</p></div><div class="actions"><button id="newOperationButton" class="primary" type="button"><i class="fa-solid fa-plus" aria-hidden="true"></i> إنشاء عملية جرد جديدة</button><button id="refreshOperations" class="soft" type="button">تحديث الآن</button></div></div>
L0642 |      <div class="grid"><div class="stat"><small>قيد التنفيذ</small><strong id="kActiveOperations">0</strong></div><div class="stat"><small>مخططة / متوقفة</small><strong id="kPendingOperations">0</strong></div><div class="stat"><small>قيد المراجعة</small><strong id="kReviewOperations">0</strong></div><div class="stat"><small>إجمالي العمليات</small><strong id="kAllOperations">0</strong></div></div>
L0643 |      <div class="panel">
L0644 |       <h3>البحث والتصفية</h3>
L0645 |       <div class="fields">
L0646 |        <div class="field"><label>اسم الجهة أو العملية أو رقم التكليف</label><input id="operationSearch" placeholder="كارفور، جرد يناير، CF-202701"></div>
L0647 |        <div class="field"><label>حالة العملية</label><select id="operationStatus"><option value="">كل الحالات</option><option value="planned">مخططة</option><option value="active">قيد التنفيذ</option><option value="paused">متوقفة مؤقتاً</option><option value="review">قيد المراجعة</option><option value="completed">مكتملة</option><option value="cancelled">ملغاة</option></select></div>
L0648 |        <div class="field"><label>نوع العملية</label><select id="operationTypeFilter"><option value="">كل الأنواع</option><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي / مفاجئ</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق ومراجعة</option><option value="other">أخرى</option></select></div>
L0649 |        <div class="field"><label>من تاريخ الإنشاء</label><input id="operationFrom" type="date"></div>
L0650 |        <div class="field"><label>إلى تاريخ الإنشاء</label><input id="operationTo" type="date"></div>
L0651 |       </div>
L0652 |       <div class="actions"><button id="applyOperationFilters" type="button" class="soft">تطبيق الفلاتر</button><button id="resetOperationFilters" type="button" class="soft">إعادة تعيين</button></div>
L0653 |      </div>
L0654 |      <div class="panel"><div class="row"><h3 class="grow">سجل جميع العمليات</h3><span class="pill" id="operationResultCount">0 عملية</span></div><div id="operationsTable" class="tablewrap"><div class="empty">جار تحميل سجل العمليات…</div></div><div id="operationsPager" class="actions"></div></div>
L0655 |      <div id="operationDetail" class="hidden">
L0656 |       <div class="panel">
L0657 |        <div class="headrow"><div><h3 id="operationDetailTitle">تفاصيل العملية</h3><div class="hint" id="operationDetailMeta"></div></div><div class="actions"><button id="previewOperation" type="button" class="soft">معاينة / طباعة</button><button id="exportOperationXlsx" type="button" class="soft">تصدير Excel التشغيلي</button><button id="exportClientBalance" type="button" class="primary">تسليم رصيد العميل (Excel + صور)</button><button id="exportOperationCsv" type="button" class="soft">تصدير CSV</button></div></div>
L0658 |        <div class="grid"><div class="stat"><small>عمليات العد</small><strong id="operationEntryCount">0</strong></div><div class="stat"><small>أفراد العملية</small><strong id="operationTeamCount">0</strong></div><div class="stat"><small>الأصناف النشطة</small><strong id="operationProductCount">0</strong></div><div class="stat"><small>التغطية</small><strong id="operationCoverage">—</strong></div></div>
L0659 |       </div>
L0660 |       <div class="split">
L0661 |        <div class="panel">
L0662 |         <h3>الفرق المسندة لهذه العملية</h3>
L0663 |         <div class="field"><label for="operationAddTeam">إضافة فريق جاهز</label><select id="operationAddTeam"><option value="">اختر فريقاً</option></select></div>
L0664 |         <button id="operationAssignTeam" type="button" class="primary">إسناد الفريق إلى العملية</button>
L0665 |         <div id="operationTeamAssignments" class="tablewrap" style="margin-top:12px"><div class="empty">لا توجد فرق مسندة.</div></div>
L0666 |         <hr style="margin:16px 0;border-color:var(--line)">
L0667 |         <h3>إسناد أفراد إضافيين</h3>
L0668 |         <div class="field"><label>إضافة مستخدم مسجل في التكليف</label><select id="operationAddMember"><option value="">اختر المستخدم</option></select></div>
L0669 |         <button id="operationAssignMember" type="button" class="soft">إضافة إلى العملية</button>
L0670 |         <div id="operationTeamList" class="tablewrap" style="margin-top:12px"><div class="empty">لا يوجد فريق مسند بعد.</div></div>
L0671 |         <hr style="margin:16px 0;border-color:var(--line)">
L0672 |         <h3>إنشاء حساب وإسناده مباشرة</h3>
L0673 |         <div class="fields">
L0674 |          <div class="field"><label>الاسم الظاهر</label><input id="operationNewName" maxlength="120"></div>
L0675 |          <div class="field"><label>اسم المستخدم</label><input id="operationNewUsername" maxlength="80"></div>
L0676 |          <div class="field"><label>البريد الإلكتروني</label><input id="operationNewEmail" type="email"></div>
L0677 |          <div class="field"><label>كلمة مرور أولية للحساب الجديد (اختيارية للحساب الموجود)</label><input id="operationNewPassword" type="password" autocomplete="new-password" placeholder="اتركها فارغة لربط حساب مؤكد موجود"></div>
L0678 |          <div class="field full"><label>الدور</label><select id="operationNewRole"><option value="counter">مسؤول جرد / مندوب عدّ</option><option value="supervisor">مشرف جرد</option></select></div>
L0679 |         </div>
L0680 |         <button id="operationCreateMember" type="button" class="primary">إنشاء الحساب وإضافته للعملية</button>
L0681 |         <p class="hint">البريد المؤكد الموجود يُعاد استخدامه دون تغيير كلمة المرور. الحساب الجديد يحتاج كلمة مرور أولية لا تقل عن 10 أحرف؛ البريد غير المؤكد أو العضوية غير النشطة لا يتم تجاوزها تلقائياً. إخراج المستخدم من العملية يحذف الإسناد لهذه العملية فقط ولا يحذف حسابه أو بيانات العد.</p>
L0682 |        </div>
L0683 |        <div class="panel">
L0684 |         <h3>استيراد جدول الأصناف</h3>
L0685 |         <p class="hint">يدعم CSV وExcel. الحقول: SKU، barcode، name، category، base_unit، units، expected_qty، location_code، image_url. الكميات المرجعية ترتبط بهذه العملية فقط ولا تُنشئ حركات مخزون.</p>
L0686 |         <input id="operationImportFile" type="file" accept=".csv,.xlsx,.xls,text/csv">
L0687 |         <div class="actions"><button id="operationPreviewImport" type="button" class="soft">معاينة الملف</button><button id="operationCommitImport" type="button" class="primary" disabled>اعتماد الاستيراد</button></div>
L0688 |         <div id="operationImportPreview" class="hint" style="margin-top:10px"></div><div id="operationImportResult" class="hint"></div>
L0689 |         <div id="operationImportHistory" class="tablewrap" style="margin-top:12px"></div><div id="operationImportDetails" style="margin-top:10px"></div>
L0690 |        </div>
L0691 |       </div>
L0692 |       <div class="panel"><h3>ملفات التصدير السابقة</h3><div id="operationExportHistory" class="tablewrap"><div class="empty">لا توجد ملفات تصدير بعد.</div></div></div>
L0693 |       <div class="panel"><h3>ملخص التسوية ونتائج الجرد</h3><div id="operationReconciliation" class="tablewrap"><div class="empty">لم يتم احتساب تسوية بعد.</div></div></div>
L0694 |      </div>
L0695 |     </section>
```

## 2. JavaScript Functions

Functions below are copied verbatim from the source. Related form-submit handlers are included separately because they contain the create-project/create-operation and location/session creation payloads.

### `loadProjects` — lines 805-819

```javascript
L0805 | async function loadProjects(){
L0806 |   return withTableSkeletons([['projectList',4,4]],async()=>{
L0807 |    const rows=[];let offset=0,pageSize=500;
L0808 |    while(true){const {data,error}=await db.from('count_projects').select('id,client_id,name,code,status,created_at,updated_at').order('created_at',{ascending:false}).range(offset,offset+pageSize-1);if(error)throw error;const page=data||[];rows.push(...page);if(page.length<pageSize)break;offset+=pageSize;}
L0809 |    state.projects=rows;
L0810 |    if($('memberProjectFilter')){const keepProjectFilter=$('memberProjectFilter').value;$('memberProjectFilter').innerHTML='<option value="">كل ملفات التكليف</option>'+rows.map(p=>'<option value="'+esc(p.id)+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');if(rows.some(p=>p.id===keepProjectFilter))$('memberProjectFilter').value=keepProjectFilter;}
L0811 |    if($('overviewProjectFilter')){const keepOverviewFilter=$('overviewProjectFilter').value;$('overviewProjectFilter').innerHTML='<option value="">جميع ملفات التكليف المتاحة</option>'+rows.map(p=>'<option value="'+esc(p.id)+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');if(rows.some(p=>p.id===keepOverviewFilter))$('overviewProjectFilter').value=keepOverviewFilter;}
L0812 |    $('projectPicker').innerHTML=state.projects.map(p=>'<option value="'+p.id+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');
L0813 |    $('projectList').innerHTML=state.projects.length?'<div class="tablewrap"><table><thead><tr><th>التكليف</th><th>الكود</th><th>الحالة</th><th>تاريخ الإنشاء</th></tr></thead><tbody>'+state.projects.map(p=>'<tr><td>'+esc(p.name)+'</td><td>'+esc(p.code)+'</td><td>'+statusPill(p.status)+'</td><td>'+date(p.created_at)+'</td></tr>').join('')+'</tbody></table></div>':'<div class="empty">لا توجد تكليفات مرتبطة بهذا الحساب. سجّل تكليفاً من النموذج.</div>';
L0814 |    $('kProjects').textContent=state.projects.length;
L0815 |    if(!state.projects.length){state.project=null;$('projectPicker').innerHTML='<option value="">لا توجد جهة</option>';clearProjectViews();state.allMembers=[];state.allSessions=[];renderMembers();renderRoles();renderGlobalOperations();subscribeGlobalRealtime();return;}
L0816 |    const keep=state.project&&state.projects.some(p=>p.id===state.project.id)?state.project.id:state.projects[0].id;
L0817 |    $('projectPicker').value=keep;state.project=state.projects.find(p=>p.id===keep);await loadProjectData();await loadGlobalOperations();subscribeGlobalRealtime();
L0818 |   });
L0819 |  }
```

### `loadProjectData` — lines 830-846

```javascript
L0830 | async function loadProjectData(){
L0831 |   if(!state.project){clearProjectViews();return;}
L0832 |   return withTableSkeletons([['memberTable',5,6],['roleTable',5,6],['locationTable',5,4],['sessionTable',5,6]],async()=>{
L0833 |    const pid=state.project.id;
L0834 |    const [members,locations,sessions]=await Promise.all([
L0835 |     db.from('count_members').select('id,user_id,display_name,username,role,role_id,status,last_seen_at,created_at').eq('project_id',pid).order('created_at',{ascending:false}).limit(500),
L0836 |     db.from('count_locations').select('*').eq('project_id',pid).order('sort_order').limit(2000),
L0837 |     db.from('count_sessions').select('id,project_id,name,status,started_at,closed_at,created_at,updated_at,sync_barrier_version,queue_barrier_action,queue_barrier_run_id,queue_barrier_requested_at').eq('project_id',pid).order('created_at',{ascending:false}).limit(200)
L0838 |    ]);
L0839 |    for(const [label,res] of [['الأعضاء',members],['المواقع',locations],['الجلسات',sessions]])if(res.error)throw new Error(label+': '+res.error.message);
L0840 |    state.products=[];state.productTotal=0;state.members=members.data||[];state.locations=locations.data||[];state.sessions=sessions.data||[];
L0841 |    state.productPage=1;state.productQuery=$('catalogSearch').value.trim();state.productScrollTop=0;
L0842 |    renderProject();
L0843 |    await Promise.all([loadProductsPage(1,state.productQuery),loadAudit(),loadProductImportHistory()]);
L0844 |    if(state.workflowSessionId&&state.sessions.some(x=>x.id===state.workflowSessionId))await loadSessionWorkflow(state.workflowSessionId);
L0845 |   });
L0846 |  }
```

### `renderProject` — lines 855-859

```javascript
L0855 | function renderProject(){
L0856 |   const p=state.project;$('welcomeTitle').textContent=p.name;$('projectSummary').innerHTML='<b>'+esc(p.name)+'</b><p class="muted">الكود: '+esc(p.code)+'</p><p>الحالة: '+statusPill(p.status)+'</p><p class="hint">تم الإنشاء '+date(p.created_at)+'</p>';
L0857 |   $('kProducts').textContent=state.productTotal;$('kMembers').textContent=state.members.filter(x=>x.status==='active').length;$('kSessions').textContent=state.sessions.length;
L0858 |   $('productCount').textContent=state.productTotal+' صنف';renderProductImportSessions();renderProducts();renderMembers();renderRoles();renderLocations();renderSessions();renderRecent();
L0859 |  }
```

### `loadTeams` — lines 952-976

```javascript
L0952 | async function loadTeams(preferredProjectId=null){
L0953 |   const ids=state.projects.map(p=>p.id).filter(Boolean);
L0954 |   if(!ids.length){state.teamRows=[];renderTeams();return;}
L0955 |   const rows=[];let offset=0,pageSize=500;
L0956 |   while(true){
L0957 |    const {data,error}=await db.from('count_team_overview').select('*').in('project_id',ids).order('created_at',{ascending:false}).range(offset,offset+pageSize-1);
L0958 |    if(error)throw error;
L0959 |    const page=data||[];rows.push(...page);if(page.length<pageSize)break;offset+=pageSize;
L0960 |   }
L0961 |   state.teamRows=rows;
L0962 |   const projectOptions='<option value="">كل ملفات التكليف</option>'+state.projects.map(p=>'<option value="'+esc(p.id)+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');
L0963 |   const currentFilter=$('teamProjectFilter')?.value||'';
L0964 |   if($('teamProjectFilter')){$('teamProjectFilter').innerHTML=projectOptions;if(ids.includes(currentFilter))$('teamProjectFilter').value=currentFilter;else if(preferredProjectId&&ids.includes(preferredProjectId))$('teamProjectFilter').value=preferredProjectId;}
L0965 |   if($('teamProject')){$('teamProject').innerHTML='<option value="">اختر ملف التكليف</option>'+state.projects.map(p=>'<option value="'+esc(p.id)+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');const p=preferredProjectId||state.project?.id;if(p&&ids.includes(p))$('teamProject').value=p;}
L0966 |   const projectForKpi=$('teamProjectFilter')?.value||null;
L0967 |   const {data:kpiData,error:kpiError}=await db.rpc('count_admin_platform_kpis',{p_project_id:projectForKpi});
L0968 |   if(kpiError)console.warn('[CountFlow Admin] team KPI query failed',kpiError);
L0969 |   const kpi=Array.isArray(kpiData)?(kpiData[0]||{}):(kpiData||{});
L0970 |   $('teamsTotalCount').textContent=rows.length.toLocaleString('ar-EG');
L0971 |   $('teamsActiveCount').textContent=rows.filter(x=>x.status==='active').length.toLocaleString('ar-EG');
L0972 |   $('teamsActiveOperations').textContent=rows.reduce((n,x)=>n+Number(x.active_operations||0),0).toLocaleString('ar-EG');
L0973 |   $('teamsActiveMembers').textContent=Number(kpi.active_team_people??0).toLocaleString('ar-EG');
L0974 |   renderTeams();
L0975 |   if(state.teamSelectedId&&rows.some(x=>x.team_id===state.teamSelectedId))await loadTeamDetail(state.teamSelectedId);
L0976 |  }
```

### `renderTeams` — lines 977-993

```javascript
L0977 | function renderTeams(){
L0978 |   if(!$('teamTable'))return;
L0979 |   const projectId=$('teamProjectFilter')?.value||'',status=$('teamStatusFilter')?.value||'',q=($('teamSearch')?.value||'').trim().toLowerCase();
L0980 |   const rows=(state.teamRows||[]).filter(t=>{
L0981 |    const p=state.projects.find(x=>x.id===t.project_id);
L0982 |    return (!projectId||t.project_id===projectId)&&(!status||t.status===status)&&(!q||[t.team_name,t.team_code,p?.name,p?.code].some(v=>String(v||'').toLowerCase().includes(q)));
L0983 |   });
L0984 |   $('teamTable').innerHTML=rows.length?'<table><thead><tr><th>الفريق</th><th>ملف التكليف</th><th>الأعضاء المؤهلون</th><th>العمليات النشطة</th><th>العمليات المكتملة</th><th>أحداث العد</th><th>الحالة</th><th>إدارة</th></tr></thead><tbody>'+rows.map(t=>{
L0985 |    const p=state.projects.find(x=>x.id===t.project_id);
L0986 |    const canManage=state.memberManageProjects?.has(t.project_id);
L0987 |    const actions='<div class="cf-team-table-actions"><button type="button" class="soft" data-open-team="'+esc(t.team_id)+'">الأعضاء والأداء</button>'+(canManage&&t.status==='active'?'<button type="button" class="soft" data-pause-team="'+esc(t.team_id)+'">إيقاف</button>':'')+(canManage&&t.status!=='archived'?'<button type="button" class="danger" data-archive-team="'+esc(t.team_id)+'">أرشفة</button>':'')+'</div>';
L0988 |    return '<tr><td><b>'+esc(t.team_name)+'</b><span class="sub">'+esc(t.team_code)+'</span></td><td>'+esc(p?.name||'—')+'</td><td>'+Number(t.active_members||0).toLocaleString('ar-EG')+'</td><td>'+Number(t.active_operations||0).toLocaleString('ar-EG')+'</td><td>'+Number(t.completed_operations||0).toLocaleString('ar-EG')+'</td><td>'+Number(t.entry_events||0).toLocaleString('ar-EG')+'</td><td>'+statusPill(t.status==='active'?'active':t.status==='paused'?'paused':'completed')+' <small>'+esc(teamStatusName(t.status))+'</small></td><td>'+actions+'</td></tr>';
L0989 |   }).join('')+'</tbody></table>':'<div class="empty">لا توجد فرق تطابق المرشحات. أنشئ فريقاً أو غيّر نطاق البحث.</div>';
L0990 |   $('teamTable').querySelectorAll('[data-open-team]').forEach(b=>b.onclick=()=>loadTeamDetail(b.dataset.openTeam).catch(e=>fail('تعذر تحميل أعضاء الفريق',e)));
L0991 |   $('teamTable').querySelectorAll('[data-pause-team]').forEach(b=>b.onclick=()=>setTeamStatus(b.dataset.pauseTeam,'paused'));
L0992 |   $('teamTable').querySelectorAll('[data-archive-team]').forEach(b=>b.onclick=()=>setTeamStatus(b.dataset.archiveTeam,'archived'));
L0993 |  }
```

### `loadTeamDetail` — lines 994-1036

```javascript
L0994 | async function loadTeamDetail(teamId){
L0995 |   const team=state.teamRows.find(x=>x.team_id===teamId);if(!team)return notify('الفريق غير موجود في النطاق الحالي.',true);
L0996 |   state.teamSelectedId=teamId;
L0997 |   const {data,error}=await db.from('count_team_members').select('id,member_id,team_role,status,created_at,updated_at').eq('team_id',teamId).order('created_at',{ascending:true});
L0998 |   if(error)throw error;
L0999 |   state.teamRosterRows=data||[];
L1000 |   const project=state.projects.find(p=>p.id===team.project_id);
L1001 |   $('teamDetailPanel').classList.remove('hidden');
L1002 |   $('teamDetailTitle').textContent=team.team_name;
L1003 |   $('teamDetailMeta').textContent=team.team_code+' · '+(project?.name||'ملف التكليف')+' · '+teamStatusName(team.status);
L1004 |   $('teamDetailMembers').textContent=Number(team.active_members||0).toLocaleString('ar-EG');
L1005 |   $('teamDetailAssignedOperations').textContent=Number(team.assigned_operations||0).toLocaleString('ar-EG');
L1006 |   $('teamDetailActiveOperations').textContent=Number(team.active_operations||0).toLocaleString('ar-EG');
L1007 |   $('teamDetailEntries').textContent=Number(team.entry_events||0).toLocaleString('ar-EG');
L1008 |   const activeMemberIds=new Set(state.teamRosterRows.filter(x=>x.status==='active').map(x=>x.member_id));
L1009 |   const options=(state.allMembers||[]).filter(m=>m.project_id===team.project_id&&memberCanCount(m)&&!activeMemberIds.has(m.id));
L1010 |   $('teamMemberSelect').innerHTML=options.length?options.map(m=>'<option value="'+esc(m.id)+'">'+esc(m.display_name)+' · '+esc(m.username)+' · '+esc(roleName(m.role,m.role_id))+'</option>').join(''):'<option value="" disabled>لا يوجد أعضاء مؤهلون جدد للإضافة</option>';
L1011 |   const map=new Map((state.allMembers||[]).map(m=>[m.id,m]));
L1012 |   $('teamRosterTable').innerHTML=state.teamRosterRows.length?'<table><thead><tr><th>المستخدم</th><th>الدور في الفريق</th><th>حالة العضوية</th><th>تاريخ الإضافة</th><th>إجراء</th></tr></thead><tbody>'+state.teamRosterRows.map(tm=>{
L1013 |    const m=map.get(tm.member_id)||{};
L1014 |    const canManage=state.memberManageProjects?.has(team.project_id);
L1015 |    const roleControl=canManage&&tm.status==='active'?'<select class="cf-team-roster-role" data-team-member-role="'+esc(tm.member_id)+'"><option value="member" '+(tm.team_role==='member'?'selected':'')+'>عضو</option><option value="leader" '+(tm.team_role==='leader'?'selected':'')+'>قائد فريق</option></select>':esc(tm.team_role==='leader'?'قائد فريق':'عضو');
L1016 |    const action=canManage&&tm.status==='active'?'<button type="button" class="danger" data-remove-team-member="'+esc(tm.member_id)+'">إزالة من الفريق</button>': '—';
L1017 |    return '<tr><td><b>'+esc(m.display_name||'عضو غير معروف')+'</b><span class="sub">'+esc(m.username||'')+' · '+esc(roleName(m.role,m.role_id))+'</span></td><td>'+roleControl+'</td><td>'+statusPill(tm.status==='active'?'active':'paused')+' <small>'+esc(tm.status)+'</small></td><td>'+date(tm.created_at)+'</td><td>'+action+'</td></tr>';
L1018 |   }).join('')+'</tbody></table>':'<div class="empty">لم تتم إضافة أعضاء لهذا الفريق بعد.</div>';
L1019 |   $('teamMemberSelect').disabled=!state.memberManageProjects?.has(team.project_id)||team.status!=='active';
L1020 |   $('teamAddMembers').disabled=!state.memberManageProjects?.has(team.project_id)||team.status!=='active';
L1021 |   $('teamPauseButton').disabled=!state.memberManageProjects?.has(team.project_id)||team.status!=='active';
L1022 |   $('teamArchiveButton').disabled=!state.memberManageProjects?.has(team.project_id)||team.status==='archived';
L1023 |   $('teamPauseButton').textContent=team.status==='paused'?'الفريق متوقف':'إيقاف مؤقت';
L1024 |   $('teamPauseButton').disabled=team.status!=='active'||!state.memberManageProjects?.has(team.project_id);
L1025 |   $('teamArchiveButton').disabled=team.status==='archived'||!state.memberManageProjects?.has(team.project_id);
L1026 |   $('teamRosterTable').querySelectorAll('[data-team-member-role]').forEach(sel=>sel.onchange=async()=>{
L1027 |    try{const {error}=await db.rpc('count_team_set_member_role',{p_team_id:teamId,p_member_id:sel.dataset.teamMemberRole,p_team_role:sel.value});if(error)throw error;notify('تم تحديث دور العضو داخل الفريق.');await loadTeams(team.project_id);}
L1028 |    catch(e){fail('تعذر تحديث دور العضو',e);await loadTeamDetail(teamId);}
L1029 |   });
L1030 |   $('teamRosterTable').querySelectorAll('[data-remove-team-member]').forEach(btn=>btn.onclick=async()=>{
L1031 |    if(!await confirmAction('إزالة هذا العضو من قائمة الفريق المستقبلية؟ لن تتغير لقطة العضوية في العمليات السابقة.',{title:'إزالة عضو من الفريق',confirmText:'إزالة'}))return;
L1032 |    try{const {error}=await db.rpc('count_team_remove_member',{p_team_id:teamId,p_member_id:btn.dataset.removeTeamMember});if(error)throw error;notify('تمت إزالة العضو من الفريق مع الحفاظ على سجلات العمليات السابقة.');await loadTeams(team.project_id);}
L1033 |    catch(e){fail('تعذر إزالة العضو من الفريق',e);}
L1034 |   });
L1035 |   $('teamDetailPanel').scrollIntoView({behavior:'smooth',block:'nearest'});
L1036 |  }
```

### `setTeamStatus` — lines 1037-1043

```javascript
L1037 | async function setTeamStatus(teamId,status){
L1038 |   const team=state.teamRows.find(x=>x.team_id===teamId);if(!team)return;
L1039 |   const label=status==='archived'?'أرشفة الفريق':'إيقاف الفريق مؤقتاً';
L1040 |   if(!await confirmAction((status==='archived'?'أرشفة':'إيقاف')+' "'+team.team_name+'"؟ سيتم الحفاظ على العضويات والعمليات السابقة ولن تُحذف البيانات.',{title:label,confirmText:status==='archived'?'أرشفة':'إيقاف'}))return;
L1041 |   try{const {error}=await db.rpc('count_team_set_status',{p_team_id:teamId,p_status:status});if(error)throw error;notify(status==='archived'?'تمت أرشفة الفريق دون حذف تاريخه.':'تم إيقاف الفريق مؤقتاً.');await loadTeams(team.project_id);}
L1042 |   catch(e){fail('تعذر تغيير حالة الفريق',e);}
L1043 |  }
```

### `createTeamFromForm` — lines 1044-1052

```javascript
L1044 | async function createTeamFromForm(e){
L1045 |   e.preventDefault();const projectId=$('teamProject').value,name=$('teamName').value.trim(),description=$('teamDescription').value.trim();
L1046 |   if(!projectId||!name)return notify('اختر ملف التكليف واكتب اسم الفريق.',true);
L1047 |   if(!state.memberManageProjects?.has(projectId))return notify('لا تملك صلاحية إدارة فرق هذا الملف.',true);
L1048 |   const form=e.currentTarget;setBusy(form,true);
L1049 |   try{const {data,error}=await db.rpc('count_team_create',{p_project_id:projectId,p_name:name,p_description:description||null});if(error)throw error;
L1050 |    form.reset();$('teamProject').value=projectId;notify('تم إنشاء الفريق '+(data?.code||'')+' بنجاح.');await loadTeams(projectId);if(data?.id)await loadTeamDetail(data.id);
L1051 |   }catch(err){fail('تعذر إنشاء الفريق',err);}finally{setBusy(form,false);}
L1052 |  }
```

### `addMembersToTeam` — lines 1053-1059

```javascript
L1053 | async function addMembersToTeam(){
L1054 |   const team=state.teamRows.find(x=>x.team_id===state.teamSelectedId);if(!team)return;
L1055 |   const memberIds=[...$('teamMemberSelect').selectedOptions].map(o=>o.value).filter(Boolean);
L1056 |   if(!memberIds.length)return notify('اختر عضواً واحداً على الأقل.',true);
L1057 |   try{const {data,error}=await db.rpc('count_team_add_members',{p_team_id:team.team_id,p_member_ids:memberIds});if(error)throw error;notify('تمت إضافة '+Number(data?.added_or_reactivated||memberIds.length)+' عضو إلى الفريق.');await loadTeams(team.project_id);}
L1058 |   catch(e){fail('تعذر إضافة أعضاء الفريق',e);}
L1059 |  }
```

### `renderLocations` — lines 1879-1883

```javascript
L1879 | function renderLocations(){
L1880 |   $('locationParent').innerHTML='<option value="">بدون أب (جذر)</option>'+state.locations.map(x=>'<option value="'+x.id+'">'+esc(x.code)+' · '+esc(x.name)+'</option>').join('');if($('sessionBranch'))$('sessionBranch').innerHTML='<option value="">بدون تحديد فرع</option>'+state.locations.filter(x=>['branch','site','store','warehouse'].includes(x.location_type)&&!x.parent_id).map(x=>'<option value="'+esc(x.id)+'">'+esc(x.code)+' · '+esc(x.name)+'</option>').join('');
L1881 |   if($('sessionProject'))renderOperationCreateOptions();
L1882 |   $('locationTable').innerHTML=state.locations.length?'<table><thead><tr><th>الموقع</th><th>النوع</th><th>الكود</th><th>الموقع الأب</th></tr></thead><tbody>'+state.locations.map(x=>{const parent=state.locations.find(p=>p.id===x.parent_id);return '<tr><td>'+esc(x.name)+'</td><td>'+esc(locationTypeName(x.location_type))+'</td><td>'+esc(x.code)+'</td><td>'+esc(parent?.name||'جذر')+'</td></tr>';}).join('')+'</tbody></table>':'<div class="empty">لم تُعرّف مواقع بعد.</div>';
L1883 |  }
```

### `renderSessions` — lines 1884-1895

```javascript
L1884 | function renderSessions(){
L1885 |   $('sessionTable').innerHTML=state.sessions.length?'<table><thead><tr><th>الجلسة</th><th>الحالة</th><th>تاريخ الإنشاء</th><th>بدء التنفيذ</th><th>الإغلاق</th><th>تحكم المالك</th></tr></thead><tbody>'+state.sessions.map(x=>{
L1886 |    let actions='<button type="button" class="soft" data-session-action="view" data-session-id="'+x.id+'">فتح دورة الجلسة</button>';
L1887 |    if(x.status==='planned')actions='<button type="button" class="primary" data-session-action="start" data-session-id="'+x.id+'">بدء</button> '+actions;
L1888 |    else if(x.status==='active')actions='<button type="button" class="soft" data-session-action="pause" data-session-id="'+x.id+'">إيقاف مؤقت</button> <button type="button" class="soft" data-session-action="reconcile" data-session-id="'+x.id+'">احتساب التسوية</button> '+actions;
L1889 |    else if(x.status==='paused')actions='<button type="button" class="primary" data-session-action="resume" data-session-id="'+x.id+'">استئناف</button> <button type="button" class="soft" data-session-action="reconcile" data-session-id="'+x.id+'">احتساب التسوية</button> '+actions;
L1890 |    else if(x.status==='review')actions='<button type="button" class="primary" data-session-action="view" data-session-id="'+x.id+'">مراجعة الإغلاق</button>';
L1891 |    return '<tr><td>'+esc(x.name)+'</td><td>'+statusPill(x.status)+'</td><td>'+date(x.created_at)+'</td><td>'+date(x.started_at)+'</td><td>'+date(x.closed_at)+'</td><td><div class="actions">'+actions+'</div></td></tr>';
L1892 |   }).join('')+'</tbody></table>':'<div class="empty">لا توجد جلسات جرد.</div>';
L1893 |   $('sessionTable').querySelectorAll('[data-session-action]').forEach(b=>b.onclick=()=>runSessionAction(b.dataset.sessionId,b.dataset.sessionAction).catch(e=>fail('تعذر تنفيذ دورة الجلسة',e)));
L1894 |   if(state.workflowSessionId&&state.sessions.some(x=>x.id===state.workflowSessionId))renderSessionWorkflow();
L1895 |  }
```

### `loadSessionWorkflow` — lines 1896-1912

```javascript
L1896 | async function loadSessionWorkflow(sessionId){
L1897 |   const session=state.sessions.find(x=>x.id===sessionId);
L1898 |   if(!session)return notify('جلسة الجرد لم تعد ضمن التكليف المحدد.',true);
L1899 |   state.workflowSessionId=sessionId;
L1900 |   $('sessionWorkflowPanel').classList.remove('hidden');
L1901 |   $('sessionWorkflowContent').innerHTML='<div class="empty">جار تحميل التسوية وإعادة العد والتنبيهات وحالة أجهزة المندوبين…</div>';
L1902 |   const [run,tasks,alerts,presence,devices]=await Promise.all([
L1903 |    db.from('count_reconciliation_runs').select('id,project_id,session_id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted,created_at,computed_at,approved_at,entry_count_snapshot').eq('session_id',sessionId).order('run_number',{ascending:false}).limit(1).maybeSingle(),
L1904 |    db.from('count_recount_tasks').select('id,product_id,location_id,assigned_member_id,status,reason,first_count_quantity,second_count_quantity,variance_percent,created_at,assigned_at,started_at,completed_at,reviewed_at,notes').eq('session_id',sessionId).order('created_at',{ascending:false}).limit(500),
L1905 |    db.from('count_alerts').select('id,alert_type,severity,status,title,details,created_at,acknowledged_at,resolved_at').eq('session_id',sessionId).order('created_at',{ascending:false}).limit(500),
L1906 |    db.from('count_presence').select('member_id,device_id,presence_state,last_seen_at,pending_queue_count,pending_queue_digest,queue_reported_at,acknowledged_lifecycle_version,queue_resolution,queue_resolution_reason,queue_resolved_at').eq('session_id',sessionId).order('last_seen_at',{ascending:false}).limit(500),
L1907 |    db.from('count_devices').select('member_id,device_id,device_label,platform,app_version,status,last_seen_at,revoked_at').eq('project_id',session.project_id).limit(1000)
L1908 |   ]);
L1909 |   for(const [label,res] of [['آخر تسوية',run],['مهام إعادة العد',tasks],['التنبيهات',alerts],['أجهزة الجلسة',presence],['سجل الأجهزة',devices]])if(res.error)throw new Error(label+': '+res.error.message);
L1910 |   state.workflowData={session,run:run.data||null,tasks:tasks.data||[],alerts:alerts.data||[],presence:presence.data||[],devices:devices.data||[]};
L1911 |   renderSessionWorkflow();
L1912 |  }
```

### `renderSessionWorkflow` — lines 1959-2006

```javascript
L1959 | function renderSessionWorkflow(){
L1960 |   const w=state.workflowData;
L1961 |   if(!w||!state.sessions.some(x=>x.id===w.session.id)){$('sessionWorkflowPanel').classList.add('hidden');return;}
L1962 |   $('sessionWorkflowPanel').classList.remove('hidden');
L1963 |   const {session,run,tasks,alerts,presence,devices}=w;
L1964 |   const activeCounters=state.members.filter(m=>m.role==='counter'&&m.status==='active');
L1965 |   const openTasks=tasks.filter(t=>!['reviewed','cancelled'].includes(t.status));
L1966 |   const criticalAlerts=alerts.filter(a=>a.severity==='critical'&&['open','acknowledged'].includes(a.status));
L1967 |   const deviceMap=new Map(devices.map(d=>[d.member_id+'|'+d.device_id,d]));
L1968 |   const runHtml=run?'<div class="grid"><div class="stat"><small>جولة التسوية</small><b>#'+Number(run.run_number)+'</b><small>'+statusPill(run.status)+'</small></div><div class="stat"><small>مواقع دفترية</small><b>'+Number(run.expected_rows||0).toLocaleString('en-US')+'</b></div><div class="stat"><small>معدود</small><b>'+Number(run.counted_rows||0).toLocaleString('en-US')+'</b></div><div class="stat"><small>فروقات / غير معدود</small><b>'+Number(run.variance_rows||0)+' / '+Number(run.uncounted_rows||0)+'</b></div></div><p class="hint">أُنشئت '+date(run.created_at)+' · آخر احتساب '+date(run.computed_at)+' · الاعتماد '+date(run.approved_at)+'</p>':'<div class="empty">لم تُحتسب تسوية لهذه الجلسة بعد.</div>';
L1969 |   const controls=[];
L1970 |   if(session.status==='active')controls.push('<button type="button" class="soft" data-session-action="pause" data-session-id="'+session.id+'">إيقاف الجلسة مؤقتاً قبل الاعتماد</button>');
L1971 |   else if(session.status==='paused')controls.push('<button type="button" class="soft" data-session-action="resume" data-session-id="'+session.id+'">استئناف الجلسة</button>');
L1972 |   if(session.status==='active'||session.status==='paused')controls.push('<button type="button" class="soft" data-session-action="reconcile" data-session-id="'+session.id+'">احتساب جولة تسوية جديدة</button>');
L1973 |   if(run?.status==='computed'&&session.status!=='completed')controls.push('<button type="button" class="primary" data-session-action="generate-recounts" data-session-id="'+session.id+'">إنشاء مهام إعادة العد للفروقات</button>');
L1974 |   if(run?.status==='computed'&&session.status==='paused')controls.push('<button type="button" class="primary" data-session-action="approve" data-session-id="'+session.id+'">اعتماد التسوية وتجميد العد بعد إقرار الأجهزة</button>');
L1975 |   else if(run?.status==='computed'&&session.status==='active')controls.push('<span class="hint">يجب إيقاف الجلسة مؤقتاً أولاً، ثم إقرار طوابير كل أجهزة المندوبين قبل اعتماد التسوية.</span>');
L1976 |   if(session.status==='review'&&run?.status==='approved')controls.push('<button type="button" class="danger" data-session-action="complete" data-session-id="'+session.id+'">إغلاق الجلسة نهائياً</button>');
L1977 |   const taskHtml=tasks.length?'<div class="tablewrap"><table><thead><tr><th>الصنف / الموقع</th><th>الحالة</th><th>السبب</th><th>المندوب</th><th>الأعداد</th><th>الإجراء</th></tr></thead><tbody>'+tasks.map(t=>{
L1978 |    const assignOptions='<select id="workflowTaskAssignee-'+t.id+'"><option value="">اختر مندوباً</option>'+activeCounters.map(m=>'<option value="'+m.id+'" '+(m.id===t.assigned_member_id?'selected':'')+'>'+esc(m.display_name)+'</option>').join('')+'</select>';
L1979 |    let action='';
L1980 |    if(['pending','assigned','escalated'].includes(t.status))action=assignOptions+' <button type="button" class="soft" data-task-assign="'+t.id+'">إسناد / تغيير المندوب</button>';
L1981 |    else if(t.status==='completed')action='<button type="button" class="soft" data-task-review="'+t.id+'" data-decision="accept">قبول</button> <button type="button" class="soft" data-task-review="'+t.id+'" data-decision="repeat">إعادة</button> <button type="button" class="danger" data-task-review="'+t.id+'" data-decision="cancel">إلغاء</button>';
L1982 |    else action='<span class="hint">لا يوجد إجراء</span>';
L1983 |    const loc=state.locations.find(l=>l.id===t.location_id);
L1984 |    return '<tr><td>'+esc(state.products.find(p=>p.id===t.product_id)?.name||state.products.find(p=>p.id===t.product_id)?.sku||'صنف')+'<span class="sub">'+esc((loc?.code||'')+' · '+(loc?.name||'موقع غير معروف'))+'</span></td><td>'+statusPill(t.status)+'</td><td>'+esc(t.reason)+'</td><td>'+esc(workflowMemberName(t.assigned_member_id))+'</td><td>'+esc(t.first_count_quantity??'—')+' / '+esc(t.second_count_quantity??'—')+'</td><td><div class="actions">'+action+'</div></td></tr>';
L1985 |   }).join('')+'</tbody></table></div>':'<div class="empty">لا توجد مهام إعادة عد بعد.</div>';
L1986 |   const alertHtml=alerts.length?'<div class="tablewrap"><table><thead><tr><th>التنبيه</th><th>الخطورة</th><th>الحالة</th><th>التوقيت</th><th>الإجراء</th></tr></thead><tbody>'+alerts.map(a=>{
L1987 |    let action='';
L1988 |    if(a.status==='open')action='<button type="button" class="soft" data-alert-action="'+a.id+'" data-target="acknowledged">إقرار بالاطلاع</button> ';
L1989 |    if(['open','acknowledged'].includes(a.status))action+='<button type="button" class="danger" data-alert-action="'+a.id+'" data-target="resolved">حل التنبيه</button>';
L1990 |    return '<tr><td>'+esc(a.title)+'<span class="sub">'+esc(alertTypeLabel(a.alert_type))+' · '+esc(alertDetailsSummary(a))+'</span></td><td>'+statusPill(a.severity)+'</td><td>'+statusPill(a.status)+'</td><td>'+date(a.created_at)+'</td><td>'+action+'</td></tr>';
L1991 |   }).join('')+'</tbody></table></div>':'<div class="empty">لا توجد تنبيهات مسجلة.</div>';
L1992 |   const deviceHtml=presence.length?'<div class="tablewrap"><table><thead><tr><th>المندوب / الجهاز</th><th>الحضور</th><th>عمليات لم تتم مزامنتها</th><th>حالة المزامنة</th><th>قرار المالك</th></tr></thead><tbody>'+presence.map(p=>{
L1993 |    const d=deviceMap.get(p.member_id+'|'+p.device_id)||{},ack=Number(p.pending_queue_count)===0&&Number(p.acknowledged_lifecycle_version)===Number(session.sync_barrier_version),waived=p.queue_resolution==='waived';
L1994 |    const stateLabel=waived?'تجاوز موثق':ack?'مؤكد وخالٍ':'ينتظر المزامنة / التأكيد';
L1995 |    const action=!ack&&!waived?'<button type="button" class="danger" data-device-waive="'+p.member_id+'" data-device-id="'+esc(p.device_id)+'">تجاوز موثق (قد تفقد عمليات)</button>':'';
L1996 |     return `<tr><td>${esc(workflowMemberName(p.member_id))}<span class="sub">${esc(d.device_label||'جهاز المندوب')} · ${esc(devicePlatformLabel(d.platform))} · ${esc(statusName(d.status))}</span></td><td>${esc(statusName(p.presence_state))}<span class="sub">${date(p.last_seen_at)}</span></td><td>${Number(p.pending_queue_count||0)} عملية<span class="sub">آخر تحديث ${date(p.queue_reported_at)}</span></td><td>${statusPill(stateLabel)}</td><td>${action}${waived?'<small class="sub">'+esc(p.queue_resolution_reason||'')+'</small>':''}</td></tr>`;
L1997 |   }).join('')+'</tbody></table></div>':'<div class="empty">لا توجد أجهزة أبلغت عن حضور لهذه الجلسة. أي جهاز ظهر في عمليات العد يجب أن يقر بطابوره قبل الاعتماد والإغلاق.</div>';
L1998 |   const generateControls=run?.status==='computed'&&session.status!=='completed'?'<div class="fields"><div class="field"><label>إسناد المهام الجديدة إلى (اختياري)</label><select id="workflowGenerateAssignee"><option value="">تركها دون إسناد</option>'+activeCounters.map(m=>'<option value="'+m.id+'">'+esc(m.display_name)+'</option>').join('')+'</select></div><div class="field"><label>أقل نسبة فرق لإعادة العد (%)</label><input id="workflowMinVariance" type="number" min="0" step="0.01" value="0"></div></div>':'';
L1999 |   $('sessionWorkflowContent').innerHTML='<div class="headrow"><div><h3>إدارة دورة الجلسة: '+esc(session.name)+'</h3><p class="hint">إدارة المالك فقط · حالة الجلسة '+statusPill(session.status)+'</p></div><button type="button" class="soft" id="refreshSessionWorkflow">تحديث البيانات</button></div>'+runHtml+'<div class="actions">'+controls.join(' ')+'</div>'+generateControls+'<div class="divider"></div><div class="panel"><h3>مهام إعادة العد ('+openTasks.length+' مفتوحة)</h3>'+taskHtml+'</div><div class="panel"><h3>التنبيهات ('+criticalAlerts.length+' حرجة مفتوحة / مُقَر بها)</h3>'+alertHtml+'</div><div class="panel"><h3>مزامنة أجهزة المندوبين قبل اعتماد التسوية والإغلاق</h3><p class="hint">لا تُعتمد التسوية ولا تُغلق الجلسة حتى يؤكد كل جهاز إتمام مزامنة عملياته بعد آخر تحديث للجلسة. تجاوز جهاز لا يستجيب يتطلب سبباً موثقاً من المالك، وقد يؤدي إلى فقد عمليات لم تصل بعد؛ وتظل تلك العمليات محفوظة على الجهاز.</p>'+deviceHtml+'</div>';
L2000 |   $('refreshSessionWorkflow').onclick=()=>loadSessionWorkflow(session.id).catch(e=>fail('تعذر تحديث دورة الجلسة',e));
L2001 |   $('sessionWorkflowContent').querySelectorAll('[data-session-action]').forEach(b=>b.onclick=()=>runSessionAction(b.dataset.sessionId,b.dataset.sessionAction).catch(e=>fail('تعذر تنفيذ الإجراء',e)));
L2002 |   $('sessionWorkflowContent').querySelectorAll('[data-task-assign]').forEach(b=>b.onclick=()=>assignRecountTask(b.dataset.taskAssign).catch(e=>fail('تعذر إسناد إعادة العد',e)));
L2003 |   $('sessionWorkflowContent').querySelectorAll('[data-task-review]').forEach(b=>b.onclick=()=>reviewRecountTask(b.dataset.taskReview,b.dataset.decision).catch(e=>fail('تعذر مراجعة إعادة العد',e)));
L2004 |   $('sessionWorkflowContent').querySelectorAll('[data-alert-action]').forEach(b=>b.onclick=()=>setAlertStatus(b.dataset.alertAction,b.dataset.target).catch(e=>fail('تعذر تحديث التنبيه',e)));
L2005 |   $('sessionWorkflowContent').querySelectorAll('[data-device-waive]').forEach(b=>b.onclick=()=>waiveDeviceQueue(session.id,b.dataset.deviceWaive,b.dataset.deviceId).catch(e=>fail('تعذر تسجيل تجاوز طابور الجهاز',e)));
L2006 |  }
```

### `runSessionAction` — lines 2007-2041

```javascript
L2007 | async function runSessionAction(sessionId,action){
L2008 |   const s=state.sessions.find(x=>x.id===sessionId);if(!s)return notify('جلسة الجرد غير موجودة.',true);
L2009 |   if(action==='view')return loadSessionWorkflow(sessionId);
L2010 |   if(action==='start'||action==='pause'||action==='resume'||action==='complete'){
L2011 |    const target={start:'active',pause:'paused',resume:'active',complete:'completed'}[action];
L2012 |    const messages={start:'بدء الجرد سيفتح التسجيل للمندوبين المصرح لهم. متابعة؟',pause:'إيقاف الجلسة سيمنع تسجيل العد الجديد مؤقتاً ويطلب تأكيد طوابير الأجهزة. متابعة؟',resume:'استئناف الجلسة سيفتح التسجيل مجدداً ويزيد إصدار حاجز المزامنة. متابعة؟',complete:'الإغلاق نهائي ويمنع إدخال أي عد جديد. لا يمكن التراجع عنه من التطبيق. هل تأكدت من التسوية وأجهزة المندوبين؟'};
L2013 |    if(!await confirmAction(messages[action],{title:'تأكيد تغيير حالة الجلسة',confirmText:'متابعة'}))return;
L2014 |    const {data,error}=await db.rpc('count_transition_session',{p_session_id:sessionId,p_target_status:target});
L2015 |    if(error)throw error;
L2016 |    notify('تم تحديث حالة الجلسة إلى '+statusName(target)+'.');
L2017 |   }else if(action==='reconcile'){
L2018 |    if(!await confirmAction('سيتم إنشاء جولة تسوية جديدة من بيانات العد الحالية دون ترحيل مخزون أو قيود محاسبية. متابعة؟',{title:'تأكيد احتساب التسوية',confirmText:'احتساب التسوية'}))return;
L2019 |    const {data,error}=await db.rpc('count_reconcile_session',{p_session_id:sessionId});
L2020 |    if(error)throw error;
L2021 |    notify('اكتمل احتساب جولة التسوية: '+data);
L2022 |   }else if(action==='approve'){
L2023 |    const w=state.workflowData;if(!w?.run)return notify('لا توجد جولة تسوية للاعتماد.',true);
L2024 |    if(!await confirmAction('سيتم اعتماد آخر تسوية وتجميد العد. يشترط اكتمال المواقع ومراجعة مهام إعادة العد والتنبيهات وإقرار طوابير الأجهزة. متابعة؟',{title:'اعتماد التسوية وتجميد العد',confirmText:'اعتماد التسوية'}))return;
L2025 |    const {data,error}=await db.rpc('count_approve_reconciliation',{p_run_id:w.run.id});
L2026 |    if(error)throw error;
L2027 |    notify('تم اعتماد التسوية والدخول إلى مرحلة المراجعة النهائية.');
L2028 |   }else if(action==='generate-recounts'){
L2029 |    const w=state.workflowData;if(!w?.run||w.run.status!=='computed')return notify('يجب أن تكون أحدث تسوية محسوبة وغير معتمدة.',true);
L2030 |    const selected=$('workflowGenerateAssignee')?.value||null;
L2031 |    const threshold=Number($('workflowMinVariance')?.value||0);
L2032 |    if(!Number.isFinite(threshold)||threshold<0)return notify('أدخل نسبة فرق صحيحة.',true);
L2033 |    if(!await confirmAction('إنشاء مهام إعادة العد للصفوف ذات الفروقات أو غير المعدودة؟',{title:'إنشاء مهام إعادة العد',confirmText:'إنشاء المهام'}))return;
L2034 |    const {data,error}=await db.rpc('count_generate_recount_tasks',{p_run_id:w.run.id,p_assigned_member_id:selected,p_min_variance_percent:threshold});
L2035 |    if(error)throw error;
L2036 |    notify('تم إنشاء مهام إعادة العد: '+Number(data?.created_tasks||0));
L2037 |   }
L2038 |   await loadProjectData();
L2039 |   if(state.sessions.some(x=>x.id===sessionId))await loadSessionWorkflow(sessionId);
L2040 |   await loadGlobalOperations();
L2041 |  }
```

### `assignRecountTask` — lines 2042-2049

```javascript
L2042 | async function assignRecountTask(taskId){
L2043 |   const select=$('workflowTaskAssignee-'+taskId),memberId=select?.value;
L2044 |   if(!memberId)return notify('اختر مندوباً نشطاً لإسناد إعادة العد.',true);
L2045 |   const {error}=await db.rpc('count_assign_recount_task',{p_task_id:taskId,p_member_id:memberId});
L2046 |   if(error)throw error;
L2047 |   notify('تم إسناد مهمة إعادة العد إلى المندوب المحدد.');
L2048 |   await loadSessionWorkflow(state.workflowSessionId);
L2049 |  }
```

### `loadGlobalOperations` — lines 2091-2125

```javascript
L2091 | async function loadGlobalOperations(){
L2092 |   return withTableSkeletons([['memberTable',5,6],['roleTable',5,6],['operationsTable',6,9]],async()=>{
L2093 |    const ids=state.projects.map(p=>p.id);
L2094 |    if(!ids.length){
L2095 |     state.allMembers=[];state.allSessions=[];state.assignmentCounts={};state.memberManageProjects=new Set();
L2096 |     renderMembers();renderRoles();renderCustomRoles();renderGlobalOperations();
L2097 |     await loadAdminOverview().catch(e=>console.warn('[CountFlow Admin] dashboard refresh failed',e));
L2098 |     return;
L2099 |    }
L2100 |    const [members,sessions]=await Promise.all([
L2101 |     loadGlobalRows('count_members','id,project_id,user_id,display_name,username,role,role_id,status,last_seen_at,created_at',ids,'created_at'),
L2102 |     loadGlobalRows('count_sessions','id,project_id,name,status,operation_type,created_at,started_at,closed_at',ids,'created_at')
L2103 |    ]);
L2104 |    state.allMembers=members;state.allSessions=sessions;state.assignmentCounts={};
L2105 |    const permissionChecks=await Promise.all(state.projects.map(async project=>{const check=await db.rpc('count_can_manage_project_members',{p_project_id:project.id});if(check.error){console.warn('[CountFlow Admin] team-management permission check failed',project.id,check.error);return [project.id,false];}return [project.id,check.data===true];}));
L2106 |    state.memberManageProjects=new Set(permissionChecks.filter(([,allowed])=>allowed).map(([projectId])=>projectId));
L2107 |    const sessionIds=sessions.map(x=>x.id);
L2108 |    for(let i=0;i<sessionIds.length;i+=80){
L2109 |     const chunk=sessionIds.slice(i,i+80);let offset=0;
L2110 |     while(true){
L2111 |      const {data,error}=await db.from('count_assignments').select('session_id,member_id,status').in('session_id',chunk).range(offset,offset+999);
L2112 |      if(error)throw error;const page=data||[];
L2113 |      for(const a of page){if(a.status==='done')continue;state.assignmentCounts[a.session_id]??=new Set();state.assignmentCounts[a.session_id].add(a.member_id);}
L2114 |      if(page.length<1000)break;offset+=1000;
L2115 |     }
L2116 |    }
L2117 |    for(const id of Object.keys(state.assignmentCounts))state.assignmentCounts[id]=state.assignmentCounts[id].size;
L2118 |    $('kMembers').textContent=members.filter(x=>x.status==='active').length;
L2119 |    $('kSessions').textContent=sessions.length;
L2120 |    renderMembers();renderRoles();renderCustomRoles();renderGlobalOperations();
L2121 |    if($('tab-teams')?.classList.contains('active'))await loadTeams().catch(e=>console.warn('[CountFlow Admin] team list refresh failed',e));
L2122 |    if(state.selectedSession&&$('operationDetail')&&!$('operationDetail').classList.contains('hidden'))await loadOperationTeam().catch(e=>console.warn('[CountFlow Admin] operation team refresh failed',e));
L2123 |    await loadAdminOverview().catch(e=>console.warn('[CountFlow Admin] dashboard query failed',e));
L2124 |   });
L2125 |  }
```

### `renderGlobalOperations` — lines 2247-2274

```javascript
L2247 | function renderGlobalOperations(){
L2248 | 
L2249 |   const all=state.allSessions||[];
L2250 |   $('kActiveOperations').textContent=all.filter(x=>x.status==='active').length;
L2251 |   $('kPendingOperations').textContent=all.filter(x=>['planned','paused'].includes(x.status)).length;
L2252 |   $('kReviewOperations').textContent=all.filter(x=>x.status==='review').length;
L2253 |   $('kAllOperations').textContent=all.length;
L2254 |   const q=($('operationSearch')?.value||'').trim().toLowerCase();
L2255 |   const status=$('operationStatus')?.value||'',typeFilter=$('operationTypeFilter')?.value||'',from=$('operationFrom')?.value||'',to=$('operationTo')?.value||'';
L2256 |   const rows=all.filter(x=>{
L2257 |    const p=state.projects.find(v=>v.id===x.project_id)||{},hay=[p.name,p.code,x.name].join(' ').toLowerCase(),day=String(x.created_at||'').slice(0,10);
L2258 |    return (!q||hay.includes(q))&&(!status||x.status===status)&&(!typeFilter||x.operation_type===typeFilter)&&(!from||day>=from)&&(!to||day<=to);
L2259 |   });
L2260 |   const operationSortValue=(x,key)=>{if(key==='client'||key==='code'){const p=state.projects.find(v=>v.id===x.project_id)||{};return key==='client'?(p.name||''):(p.code||'');}if(key==='team')return Number(state.assignmentCounts[x.id]||0);return x[key]??'';};
L2261 |   rows.sort((a,b)=>{const av=operationSortValue(a,state.operationSort),bv=operationSortValue(b,state.operationSort);let cmp;if(state.operationSort==='team')cmp=Number(av)-Number(bv);else if(['created_at','started_at','closed_at'].includes(state.operationSort))cmp=new Date(av||0)-new Date(bv||0);else cmp=String(av).localeCompare(String(bv),'ar',{numeric:true,sensitivity:'base'});return state.operationSortAsc?cmp:-cmp;});
L2262 |   $('operationResultCount').textContent=rows.length+' عملية';
L2263 |   const pageSize=50,totalPages=Math.max(1,Math.ceil(rows.length/pageSize));state.operationPage=Math.min(state.operationPage,totalPages);
L2264 |   const page=rows.slice((state.operationPage-1)*pageSize,state.operationPage*pageSize);
L2265 |   const cols=[['created_at','تاريخ الإنشاء'],['client','الجهة المتعاقدة'],['code','رقم التكليف'],['name','اسم العملية'],['operation_type','نوع العملية'],['status','الحالة'],['team','أفراد مسندون'],['started_at','بدء التنفيذ'],['closed_at','الإغلاق']];
L2266 |   const head='<thead><tr>'+cols.map(([k,label])=>'<th><button type="button" class="link" data-sort-operation="'+k+'">'+label+(state.operationSort===k?(state.operationSortAsc?' ↑':' ↓'):'')+'</button></th>').join('')+'<th>إجراء</th></tr></thead>';
L2267 |   const body=page.map(x=>{const p=state.projects.find(v=>v.id===x.project_id)||{},type=({full_inventory:'جرد شامل',cycle_count:'جرد دوري',spot_check:'جرد جزئي',recount:'إعادة جرد',audit:'تدقيق',other:'أخرى'})[x.operation_type]||'غير مصنف';return '<tr><td>'+date(x.created_at)+'</td><td><b>'+esc(p.name||'—')+'</b></td><td>'+esc(p.code||'—')+'</td><td><b>'+esc(x.name)+'</b></td><td>'+type+'</td><td>'+statusPill(x.status)+'</td><td>'+Number(state.assignmentCounts[x.id]||0)+'</td><td>'+date(x.started_at)+'</td><td>'+date(x.closed_at)+'</td><td><button type="button" class="soft" data-open-operation="'+x.id+'">فتح / معاينة</button></td></tr>';}).join('');
L2268 |   $('operationsTable').innerHTML=rows.length?'<table>'+head+'<tbody>'+body+'</tbody></table>':'<div class="empty">لا توجد عمليات تطابق معايير البحث.</div>';
L2269 |   $('operationsPager').innerHTML='<span class="hint">صفحة '+state.operationPage+' من '+totalPages+' · '+rows.length+' عملية</span><button class="soft" type="button" id="operationPrev" '+(state.operationPage<=1?'disabled':'')+'>السابق</button><button class="soft" type="button" id="operationNext" '+(state.operationPage>=totalPages?'disabled':'')+'>التالي</button>';
L2270 |   document.querySelectorAll('[data-sort-operation]').forEach(b=>b.onclick=()=>{const k=b.dataset.sortOperation;if(state.operationSort===k)state.operationSortAsc=!state.operationSortAsc;else{state.operationSort=k;state.operationSortAsc=true;}renderGlobalOperations();});
L2271 |   document.querySelectorAll('[data-open-operation]').forEach(b=>b.onclick=()=>selectOperation(b.dataset.openOperation));
L2272 |   $('operationPrev').onclick=()=>{state.operationPage=Math.max(1,state.operationPage-1);renderGlobalOperations();};
L2273 |   $('operationNext').onclick=()=>{state.operationPage=Math.min(totalPages,state.operationPage+1);renderGlobalOperations();};
L2274 |  }
```

### `selectOperation` — lines 2332-2346

```javascript
L2332 | async function selectOperation(sessionId){
L2333 |   const s=state.allSessions.find(x=>x.id===sessionId)||state.sessions.find(x=>x.id===sessionId);if(!s)return notify('العملية غير موجودة',true);
L2334 |   state.selectedSession=s;state.project=state.projects.find(p=>p.id===s.project_id)||null;
L2335 |   if(!state.project)return notify('تعذر تحديد ملف التكليف',true);
L2336 |   $('projectPicker').value=state.project.id;
L2337 |   try{await loadProjectData();}catch(e){fail('تعذر تحميل ملف التكليف',e);return;}
L2338 |   activateTab('operations');$('operationDetail').classList.remove('hidden');
L2339 |   $('operationDetailTitle').textContent=s.name;
L2340 |   const operationTypeLabel=({full_inventory:'جرد شامل',cycle_count:'جرد دوري',spot_check:'جرد جزئي / مفاجئ',recount:'إعادة جرد',audit:'تدقيق ومراجعة',other:'أخرى'})[s.operation_type]||'غير مصنف';
L2341 |   $('operationDetailMeta').textContent=state.project.name+' · '+state.project.code+' · '+operationTypeLabel+' · '+statusName(s.status)+' · أنشئت '+date(s.created_at);
L2342 |   const editable=['planned','active','paused','review'].includes(s.status);
L2343 |   ['operationAddMember','operationAssignMember','operationAddTeam','operationAssignTeam','operationCreateMember','operationImportFile','operationPreviewImport','operationCommitImport'].forEach(id=>{$(id).disabled=!editable;});
L2344 |   $('operationDetail').scrollIntoView({behavior:'smooth',block:'start'});
L2345 |   await Promise.all([loadOperationTeam(),loadOperationMetrics(),loadOperationImportHistory(),loadOperationExportHistory(),loadOperationReconciliation()]);
L2346 |  }
```

### `loadScopedOperationRows` — lines 2347-2357

```javascript
L2347 | async function loadScopedOperationRows(table,columns,filterColumn,filterValue,orderColumn='id'){
L2348 |   const pageSize=1000,maxRows=200000;let all=[],offset=0;
L2349 |   while(offset<maxRows){
L2350 |    let q=db.from(table).select(columns).eq(filterColumn,filterValue).order(orderColumn,{ascending:true}).range(offset,offset+pageSize-1);
L2351 |    const {data,error}=await q;if(error)throw error;
L2352 |    const page=data||[];all.push(...page);if(page.length<pageSize)return all;offset+=pageSize;
L2353 |   }
L2354 |   const {count,error}=await db.from(table).select('id',{count:'exact',head:true}).eq(filterColumn,filterValue);
L2355 |   if(error)throw error;if((count||0)>maxRows)throw new Error('تعذر تحميل جميع بيانات العملية المطلوبة دفعة واحدة. ضيّق نطاق العرض ثم أعد المحاولة.');
L2356 |   return all;
L2357 |  }
```

### `loadOperationTeam` — lines 2359-2404

```javascript
L2359 | async function loadOperationTeam(){
L2360 |   const s=state.selectedSession;if(!s)return;
L2361 |   const [assignments,members,links,teamResult]=await Promise.all([
L2362 |    loadScopedOperationRows('count_assignments','id,member_id,location_id,status,assigned_at','session_id',s.id,'assigned_at'),
L2363 |    loadScopedOperationRows('count_members','id,display_name,username,role,role_id,status','project_id',s.project_id,'display_name'),
L2364 |    db.from('count_session_teams').select('id,team_id,status,created_at,removed_at').eq('project_id',s.project_id).eq('session_id',s.id).order('created_at',{ascending:false}),
L2365 |    db.from('count_team_overview').select('*').eq('project_id',s.project_id).order('team_name')
L2366 |   ]);
L2367 |   if(links.error)throw links.error;if(teamResult.error)throw teamResult.error;
L2368 |   const linkIds=(links.data||[]).map(x=>x.id);
L2369 |   const snapshotResult=linkIds.length?await db.from('count_session_team_members').select('session_team_id,member_id,status').in('session_team_id',linkIds):{data:[],error:null};
L2370 |   if(snapshotResult.error)throw snapshotResult.error;
L2371 |   const snapshotCounts=new Map();
L2372 |   (snapshotResult.data||[]).forEach(x=>snapshotCounts.set(x.session_team_id,(snapshotCounts.get(x.session_team_id)||0)+1));
L2373 |   assignments.sort((a,b)=>String(b.assigned_at||'').localeCompare(String(a.assigned_at||'')));
L2374 |   const map=Object.fromEntries(members.map(x=>[x.id,x])),used=new Set(assignments.map(x=>x.member_id));
L2375 |   const canManage=Boolean(state.memberManageProjects?.has(s.project_id));
L2376 |   $('operationAddMember').innerHTML='<option value="">اختر مستخدماً متاحاً</option>'+members.filter(m=>memberCanCount(m)&&!used.has(m.id)).map(m=>'<option value="'+esc(m.id)+'">'+esc(m.display_name)+' · '+esc(m.username)+' · '+esc(roleName(m.role,m.role_id))+'</option>').join('');
L2377 |   $('operationAddMember').disabled=!canManage||!['planned','active','paused','review'].includes(s.status);
L2378 |   $('operationAssignMember').disabled=!canManage||!['planned','active','paused','review'].includes(s.status);
L2379 |   $('operationTeamCount').textContent=used.size.toLocaleString('ar-EG');
L2380 |   const teams=teamResult.data||[];
L2381 |   const activeLinks=(links.data||[]).filter(x=>x.status==='active');
L2382 |   const assignedTeamIds=new Set(activeLinks.map(x=>x.team_id));
L2383 |   $('operationAddTeam').innerHTML='<option value="">اختر فريقاً</option>'+teams.filter(t=>t.status==='active'&&!assignedTeamIds.has(t.team_id)).map(t=>'<option value="'+esc(t.team_id)+'">'+esc(t.team_name)+' · '+esc(t.team_code)+' · '+Number(t.active_members||0)+' عضو</option>').join('');
L2384 |   $('operationAddTeam').disabled=!canManage||!['planned','active','paused','review'].includes(s.status);
L2385 |   $('operationAssignTeam').disabled=!canManage||!['planned','active','paused','review'].includes(s.status);
L2386 |   $('operationTeamAssignments').innerHTML=(links.data||[]).length?'<table><thead><tr><th>الفريق</th><th>أعضاء لقطة الإسناد</th><th>عمليات نشطة للفريق</th><th>حالة الإسناد</th><th>تاريخ الإسناد</th><th>الإجراء</th></tr></thead><tbody>'+(links.data||[]).map(link=>{
L2387 |    const t=teams.find(x=>x.team_id===link.team_id)||{};
L2388 |    const action=canManage&&link.status==='active'&&['planned','active','paused','review'].includes(s.status)?'<button type="button" class="danger" data-unassign-operation-team="'+esc(link.team_id)+'">فصل الفريق</button>':'—';
L2389 |    return '<tr><td><b>'+esc(t.team_name||link.team_id)+'</b><span class="sub">'+esc(t.team_code||'')+'</span></td><td>'+Number(snapshotCounts.get(link.id)||0)+'</td><td>'+Number(t.active_operations||0)+'</td><td>'+statusPill(link.status==='active'?'active':'paused')+' <small>'+esc(link.status==='active'?'مسند':'مفصول')+'</small></td><td>'+date(link.created_at)+'</td><td>'+action+'</td></tr>';
L2390 |   }).join('')+'</tbody></table>':'<div class="empty">لا توجد فرق مسندة لهذه العملية.</div>';
L2391 |   $('operationTeamAssignments').querySelectorAll('[data-unassign-operation-team]').forEach(btn=>btn.onclick=async()=>{
L2392 |    if(!await confirmAction('فصل الفريق عن هذه العملية؟ سيظل سجل العد محفوظاً، ولن يُحذف الفريق أو أعضاؤه.',{title:'فصل فريق عن العملية',confirmText:'فصل الفريق'}))return;
L2393 |    try{const {error}=await db.rpc('count_team_unassign_from_session',{p_team_id:btn.dataset.unassignOperationTeam,p_session_id:s.id});if(error)throw error;notify('تم فصل الفريق وحفظ سجل العملية.');await loadOperationTeam();await loadGlobalOperations();}
L2394 |    catch(e){fail('تعذر فصل الفريق عن العملية',e);}
L2395 |   });
L2396 |   $('operationTeamList').innerHTML=assignments.length?'<table><thead><tr><th>المستخدم</th><th>الدور</th><th>نطاق الإسناد</th><th>الحالة</th><th>تاريخ الإسناد</th><th>إجراء</th></tr></thead><tbody>'+assignments.map(a=>{const m=map[a.member_id]||{},loc=state.locations.find(x=>x.id===a.location_id);const action=canManage&&a.status!=='done'?'<button type="button" class="danger" data-remove-operation-member="'+esc(a.member_id)+'">إزالة من العملية</button>':'—';return '<tr><td><b>'+esc(m.display_name||'عضو')+'</b><span class="sub">'+esc(m.username||'')+'</span></td><td>'+esc(roleName(m.role,m.role_id))+'</td><td>'+esc(loc?.name||'كل المواقع')+'</td><td>'+statusPill(a.status)+'</td><td>'+date(a.assigned_at)+'</td><td>'+action+'</td></tr>';}).join('')+'</tbody></table>':'<div class="empty">لم يتم إسناد أفراد لهذه العملية بعد.</div>';
L2397 |   $('operationTeamList').querySelectorAll('[data-remove-operation-member]').forEach(b=>b.onclick=async()=>{
L2398 |    const current=state.selectedSession;if(!current||!['planned','active','paused','review'].includes(current.status))return notify('العملية غير قابلة لتعديل الفريق في حالتها الحالية.',true);
L2399 |    if(!await confirmAction('إخراج المستخدم من هذه العملية فقط؟ سيبقى حسابه وعضويته وسجل العد السابق محفوظاً.',{title:'إخراج عضو من العملية',confirmText:'إخراج من العملية'}))return;
L2400 |    const {error}=await db.rpc('count_remove_member_from_session',{p_session_id:current.id,p_member_id:b.dataset.removeOperationMember});
L2401 |    if(error)return fail('تعذر إخراج المستخدم',error);
L2402 |    notify('تم إخراج المستخدم من هذه العملية فقط.');await loadOperationTeam();await loadGlobalOperations();
L2403 |   });
L2404 |  }
```

### `operationAssignTeam` — lines 2405-2412

```javascript
L2405 | async function operationAssignTeam(){
L2406 |   const s=state.selectedSession,teamId=$('operationAddTeam').value;
L2407 |   if(!s||!teamId)return notify('اختر فريقاً نشطاً أولاً.',true);
L2408 |   if(!state.memberManageProjects?.has(s.project_id))return notify('لا تملك صلاحية إسناد فرق لهذا الملف.',true);
L2409 |   if(!['planned','active','paused','review'].includes(s.status))return notify('لا يمكن إسناد فرق إلى عملية مغلقة.',true);
L2410 |   try{const {data,error}=await db.rpc('count_team_assign_to_session',{p_team_id:teamId,p_session_id:s.id});if(error)throw error;notify('تم إسناد الفريق ('+Number(data?.member_count||0)+' عضو) إلى العملية.');await loadOperationTeam();await loadGlobalOperations();}
L2411 |   catch(e){fail('تعذر إسناد الفريق إلى العملية',e);}
L2412 |  }
```

### `operationAssignMember` — lines 2414-2421

```javascript
L2414 | async function operationAssignMember(){
L2415 |   const s=state.selectedSession,memberId=$('operationAddMember').value;
L2416 |   if(!s||!memberId)return notify('اختر مستخدماً متاحاً أولاً.',true);
L2417 |   if(!['planned','active','paused','review'].includes(s.status))return notify('لا يمكن إضافة أعضاء إلى عملية مكتملة أو ملغاة.',true);
L2418 |   const {error}=await db.rpc('count_assign_member_to_session',{p_session_id:s.id,p_member_id:memberId});
L2419 |   if(error)return fail('تعذر إضافة المستخدم للعملية',error);
L2420 |   notify('تمت إضافة المستخدم إلى العملية.');await loadOperationTeam();await loadGlobalOperations();
L2421 |  }
```

### `operationCreateMember` — lines 2422-2437

```javascript
L2422 | async function operationCreateMember(){
L2423 |   const s=state.selectedSession,p=state.project;if(!s||!p)return;
L2424 |   const payload={action:'create',project_id:p.id,email:$('operationNewEmail').value.trim(),password:$('operationNewPassword').value,display_name:$('operationNewName').value.trim(),username:$('operationNewUsername').value.trim(),role:$('operationNewRole').value};
L2425 |   if(!payload.email||!payload.display_name||!payload.username||(payload.password&&payload.password.length<10))return notify('أكمل البريد والاسم واسم المستخدم؛ كلمة المرور مطلوبة للحساب الجديد فقط (10 أحرف على الأقل).',true);
L2426 |   const b=$('operationCreateMember');b.disabled=true;
L2427 |   try{
L2428 |    const {data,error}=await db.functions.invoke('counting-provision-member',{body:payload});
L2429 |    if(error)throw error;if(data?.error)throw new Error(data.message||data.error);if(!data?.ok||!data.member_id)throw new Error('استجابة إنشاء الحساب غير مكتملة.');
L2430 |    const {error:assignmentError}=await db.rpc('count_assign_member_to_session',{p_session_id:s.id,p_member_id:data.member_id});
L2431 |    $('operationNewName').value='';$('operationNewUsername').value='';$('operationNewEmail').value='';$('operationNewPassword').value='';
L2432 |    if(assignmentError)notify('أُنشئ الحساب وعضويته، لكن تعذر إسناده إلى العملية. أعد محاولة الإسناد من شاشة الفريق.',true);
L2433 |    else notify((data.account_reused?'تم ربط حساب Auth الموجود دون تغيير كلمة مروره':'تم إنشاء حساب Auth جديد')+'؛ '+(data.membership_reused?'العضوية النشطة كانت موجودة بالفعل.':'تم إنشاء عضوية التكليف.')+' تمت معالجة الإسناد للعملية.');
L2434 |    await loadProjectData();await loadOperationTeam();await loadGlobalOperations();
L2435 |   }catch(e){fail('تعذر إنشاء الحساب وإسناده',e);}
L2436 |   finally{b.disabled=false;}
L2437 |  }
```

### `loadOperationMetrics` — lines 2438-2450

```javascript
L2438 | async function loadOperationMetrics(){
L2439 |   const s=state.selectedSession;if(!s)return;
L2440 |   const [ec,pc,k]=await Promise.all([
L2441 |    db.from('count_entries').select('id',{count:'exact',head:true}).eq('session_id',s.id),
L2442 |    db.from('count_products').select('id',{count:'exact',head:true}).eq('project_id',s.project_id).eq('is_active',true),
L2443 |    db.rpc('count_session_kpis',{p_session_id:s.id})
L2444 |   ]);
L2445 |   if(ec.error||pc.error||k.error)throw(ec.error||pc.error||k.error);
L2446 |   $('operationEntryCount').textContent=ec.count||0;$('operationProductCount').textContent=pc.count||0;
L2447 |   const kpi=k.data||{},expected=Number(kpi.expected_positions||0),counted=Number(kpi.counted_positions||0),totalProducts=Number(kpi.total_products||pc.count||0),countedProducts=Number(kpi.counted_products||0);
L2448 |   const coverage=expected>0?counted/expected*100:(totalProducts>0?countedProducts/totalProducts*100:null);
L2449 |   $('operationCoverage').textContent=coverage==null?'—':coverage.toFixed(1)+'%';
L2450 |  }
```

### `loadOperationImportHistory` — lines 2451-2461

```javascript
L2451 | async function loadOperationImportHistory(){
L2452 |   const s=state.selectedSession;if(!s)return;
L2453 |   const {data,error}=await db.from('count_import_batches').select('id,source_name,source_format,row_count,accepted_count,rejected_count,status,created_at,metadata').eq('session_id',s.id).order('created_at',{ascending:false}).limit(30);
L2454 |   if(error){$('operationImportHistory').textContent='تعذر تحميل سجل الاستيراد. حاول تحديث الصفحة.';return;}
L2455 |   $('operationImportHistory').innerHTML=(data||[]).length?'<table><thead><tr><th>الملف</th><th>الحالة</th><th>صفوف</th><th>مقبول</th><th>مرفوض</th><th>التاريخ</th><th>الإجراء</th></tr></thead><tbody>'+(data||[]).map(x=>{
L2456 |    const canResume=x.status==='committing'&&x.metadata?.import_surface!=='countflow-admin';
L2457 |    return '<tr><td>'+esc(x.source_name)+'</td><td>'+statusPill(x.status)+'</td><td>'+x.row_count+'</td><td>'+x.accepted_count+'</td><td>'+x.rejected_count+'</td><td>'+date(x.created_at)+'</td><td><div class="actions">'+(canResume?'<button type="button" class="primary" data-resume-operation-import="'+x.id+'">استكمال الاعتماد</button>':'')+'<button type="button" class="soft" data-operation-import-detail="'+x.id+'">تفاصيل النتائج</button></div></td></tr>';
L2458 |   }).join('')+'</tbody></table>':'<div class="empty">لا توجد دفعات استيراد لهذه العملية.</div>';
L2459 |   $('operationImportHistory').querySelectorAll('[data-operation-import-detail]').forEach(b=>b.onclick=()=>showProductImportDetails(b.dataset.operationImportDetail,'operationImportDetails'));
L2460 |   $('operationImportHistory').querySelectorAll('[data-resume-operation-import]').forEach(b=>b.onclick=()=>resumeImportBatchFromHistory(b.dataset.resumeOperationImport,'operation',b));
L2461 |  }
```

### `loadOperationExportHistory` — lines 2606-2613

```javascript
L2606 | async function loadOperationExportHistory(){
L2607 |   const s=state.selectedSession;if(!s)return;
L2608 |   const {data,error}=await db.from('count_exports').select('id,export_format,export_scope,status,storage_path,row_count,file_size_bytes,sha256,created_at').eq('session_id',s.id).eq('status','ready').order('created_at',{ascending:false}).limit(30);
L2609 |   if(error){$('operationExportHistory').textContent='تعذر تحميل سجل التصدير. حاول تحديث الصفحة.';return;}
L2610 |   const paths=(data||[]).map(x=>x.storage_path).filter(Boolean);let signed={};
L2611 |   if(paths.length){const {data:urls}=await db.storage.from('counting-exports').createSignedUrls(paths,600);for(const u of urls||[])signed[u.path]=u.signedUrl;}
L2612 |   $('operationExportHistory').innerHTML=(data||[]).length?(data||[]).map(x=>'<div class="row" style="padding:8px 0;border-bottom:1px solid var(--line)"><div class="grow"><b>'+esc(exportFormatLabel(x.export_format))+' · '+esc(exportScopeLabel(x.export_scope))+'</b><span class="sub">'+date(x.created_at)+' · '+Number(x.row_count||0)+' صف · '+Math.round((x.file_size_bytes||0)/1024)+' KB</span></div>'+(signed[x.storage_path]?'<a class="link" href="'+esc(signed[x.storage_path])+'" target="_blank" rel="noopener">تنزيل</a>':'<span class="pill">الرابط غير متاح</span>')+'</div>').join(''):'<div class="empty">لا توجد ملفات تصدير محفوظة.</div>';
L2613 |  }
```

### `downloadOperationExport` — lines 2614-2624

```javascript
L2614 | async function downloadOperationExport(format,scope='full'){
L2615 |   const s=state.selectedSession;if(!s)return notify('اختر عملية جرد أولاً.',true);
L2616 |   const button=$(scope==='client_balance'?'exportClientBalance':format==='xlsx'?'exportOperationXlsx':'exportOperationCsv');button.disabled=true;
L2617 |   try{
L2618 |    const {data,error}=await db.functions.invoke('counting-export-session',{body:{session_id:s.id,format,scope}});
L2619 |    if(error)throw error;if(!data?.signed_url)throw new Error(data?.error||'تعذر تجهيز ملف التصدير');
L2620 |    const a=document.createElement('a');a.href=data.signed_url;a.download=data.file_name||('CountFlow_'+s.id+'.'+format);a.rel='noopener';document.body.appendChild(a);a.click();a.remove();
L2621 |    notify(scope==='client_balance'?'تم إنشاء ملف رصيد العميل؛ راجع ورقة استكمالات البيانات للتنبيهات':'اكتمل تصدير ملف '+(format==='xlsx'?'Excel':'CSV')+'.');await loadOperationExportHistory();
L2622 |   }catch(e){fail(scope==='client_balance'?'تعذر تسليم رصيد العميل':'تعذر تصدير عملية الجرد',e);}
L2623 |   finally{button.disabled=false;}
L2624 |  }
```

### `loadOperationReconciliation` — lines 2625-2633

```javascript
L2625 | async function loadOperationReconciliation(){
L2626 |   const s=state.selectedSession;if(!s)return;
L2627 |   const {data:runs,error}=await db.from('count_reconciliation_runs').select('id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted,computed_at').eq('session_id',s.id).order('run_number',{ascending:false}).limit(10);
L2628 |   if(error){$('operationReconciliation').textContent='تعذر تحميل نتائج التسوية. حاول تحديث الصفحة.';return;}
L2629 |   if(!(runs||[]).length){$('operationReconciliation').innerHTML='<div class="empty">لم يتم احتساب تسوية لهذه العملية بعد.</div>';return;}
L2630 |   const latest=runs[0],{data:lines,error:lineError}=await db.from('count_reconciliation_lines').select('product_sku,product_name,location_path,unit,expected_quantity,counted_quantity,variance_quantity,variance_percent,result_status').eq('run_id',latest.id).order('product_sku').limit(5000);
L2631 |   if(lineError){$('operationReconciliation').textContent='تعذر تحميل تفاصيل التسوية. حاول تحديث الصفحة.';return;}
L2632 |   $('operationReconciliation').innerHTML='<div class="toolbar"><span class="pill">التسوية رقم '+latest.run_number+' · '+esc(statusName(latest.status))+'</span><span>متوقع '+latest.expected_rows+'</span><span>معدود '+latest.counted_rows+'</span><span>متطابق '+latest.matched_rows+'</span><span>فروقات '+latest.variance_rows+'</span><span>غير معدود '+latest.uncounted_rows+'</span></div><div class="tablewrap"><table><thead><tr><th>كود الصنف</th><th>الصنف</th><th>الموقع</th><th>الوحدة</th><th>المتوقع</th><th>المعدود</th><th>الفرق</th><th>النتيجة</th></tr></thead><tbody>'+(lines||[]).map(x=>'<tr><td>'+esc(x.product_sku)+'</td><td>'+esc(x.product_name)+'</td><td>'+esc(x.location_path)+'</td><td>'+esc(x.unit)+'</td><td>'+x.expected_quantity+'</td><td>'+x.counted_quantity+'</td><td>'+x.variance_quantity+'</td><td>'+esc(resultStatusLabel(x.result_status))+'</td></tr>').join('')+'</tbody></table></div>';
L2633 |  }
```

### `previewOperation` — lines 2634-2656

```javascript
L2634 | async function previewOperation(){
L2635 |   const s=state.selectedSession,p=state.project;if(!s||!p)return;
L2636 |   const win=window.open('','_blank');if(!win)return notify('اسمح بالنوافذ المنبثقة لمعاينة وطباعة التقرير.',true);
L2637 |   win.document.write('<!doctype html><html lang="ar" dir="rtl"><meta charset="utf-8"><title>تقرير '+esc(s.name)+'</title><body style="font-family:Arial;padding:24px">جار تجهيز التقرير…</body></html>');win.document.close();
L2638 |   try{
L2639 |    const [k,ec,pc,assign,runs]=await Promise.all([
L2640 |     db.rpc('count_session_kpis',{p_session_id:s.id}),
L2641 |     db.from('count_entries').select('id',{count:'exact',head:true}).eq('session_id',s.id),
L2642 |     db.from('count_products').select('id',{count:'exact',head:true}).eq('project_id',p.id).eq('is_active',true),
L2643 |     db.from('count_assignments').select('member_id,status,location_id').eq('session_id',s.id),
L2644 |     db.from('count_reconciliation_runs').select('id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted').eq('session_id',s.id).order('run_number',{ascending:false}).limit(1)
L2645 |    ]);
L2646 |    for(const x of [k,ec,pc,assign,runs])if(x.error)throw x.error;
L2647 |    const latest=runs.data?.[0]||null;let lines=[];
L2648 |    if(latest){const q=await db.from('count_reconciliation_lines').select('product_sku,product_name,location_path,unit,expected_quantity,counted_quantity,variance_quantity,variance_percent,result_status').eq('run_id',latest.id).order('product_sku').limit(5000);if(q.error)throw q.error;lines=q.data||[];}
L2649 |    const memberIds=[...new Set((assign.data||[]).map(x=>x.member_id))],mr=memberIds.length?await db.from('count_members').select('id,display_name,username,role').in('id',memberIds):{data:[],error:null};if(mr.error)throw mr.error;
L2650 |    const mm=Object.fromEntries((mr.data||[]).map(x=>[x.id,x]));
L2651 |    const kpi=k.data||{},expected=Number(kpi.expected_positions||0),counted=Number(kpi.counted_positions||0),totalProducts=Number(kpi.total_products||pc.count||0),countedProducts=Number(kpi.counted_products||0),coveragePct=expected>0?counted/expected*100:(totalProducts>0?countedProducts/totalProducts*100:null);
L2652 |    const css='body{font-family:Arial,sans-serif;color:#172d3d;margin:24px}table{width:100%;border-collapse:collapse;margin-top:14px}th,td{border:1px solid #ccd6dc;padding:7px;text-align:right;font-size:12px}th{background:#eef3f5}.meta{color:#52616b;margin:12px 0}.stats{display:flex;gap:10px;flex-wrap:wrap;margin:16px 0}.stats div{border:1px solid #ccd6dc;padding:12px;min-width:120px}.stats b{display:block;font-size:20px;margin-top:5px}@media print{.print-actions{display:none}body{margin:10mm}}';
L2653 |    const html='<!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><title>'+esc(s.name)+'</title><style>'+css+'</style></head><body><div class="print-actions"><button onclick="window.print()">طباعة / حفظ PDF</button></div><h1>تقرير عملية الجرد</h1><h2>'+esc(p.name)+' · '+esc(s.name)+'</h2><div class="meta">رقم التكليف: '+esc(p.code)+' · الحالة: '+esc(statusName(s.status))+' · الإنشاء: '+esc(date(s.created_at))+' · البدء: '+esc(date(s.started_at))+' · الإغلاق: '+esc(date(s.closed_at))+'</div><div class="stats"><div>عمليات العد<b>'+(ec.count||0)+'</b></div><div>الأصناف<b>'+(pc.count||0)+'</b></div><div>أعضاء العملية<b>'+memberIds.length+'</b></div><div>التغطية<b>'+(coveragePct==null?'—':coveragePct.toFixed(1)+'%')+'</b></div></div><h2>الفريق</h2><table><thead><tr><th>المستخدم</th><th>اسم المستخدم</th><th>الدور</th></tr></thead><tbody>'+(mr.data||[]).map(x=>'<tr><td>'+esc(x.display_name)+'</td><td>'+esc(x.username)+'</td><td>'+esc(roleName(x.role))+'</td></tr>').join('')+'</tbody></table><h2 style="margin-top:22px">نتائج التسوية '+(latest?'رقم '+latest.run_number+' · '+esc(statusName(latest.status)):'—')+'</h2>'+(latest?'<p>متوقع '+latest.expected_rows+' · معدود '+latest.counted_rows+' · مطابق '+latest.matched_rows+' · فروقات '+latest.variance_rows+' · غير معدود '+latest.uncounted_rows+'</p>':'<p>لم يتم احتساب تسوية بعد.</p>')+(lines.length?'<table><thead><tr><th>SKU</th><th>الصنف</th><th>الموقع</th><th>الوحدة</th><th>المتوقع</th><th>المعدود</th><th>الفرق</th><th>٪</th><th>النتيجة</th></tr></thead><tbody>'+lines.map(x=>'<tr><td>'+esc(x.product_sku)+'</td><td>'+esc(x.product_name)+'</td><td>'+esc(x.location_path)+'</td><td>'+esc(x.unit)+'</td><td>'+x.expected_quantity+'</td><td>'+x.counted_quantity+'</td><td>'+x.variance_quantity+'</td><td>'+x.variance_percent+'</td><td>'+esc(x.result_status)+'</td></tr>').join('')+'</tbody></table>':'');
L2654 |    win.document.open();win.document.write(html);win.document.close();
L2655 |   }catch(e){console.error('Operation report preview failed',e);win.document.body.textContent='تعذر تجهيز التقرير. أعد تحميل بيانات العملية ثم حاول مرة أخرى.';fail('تعذر تجهيز التقرير',e);}
L2656 |  }
```

### `renderOperationCreateOptions` — lines 3894-3909

```javascript
L3894 | function renderOperationCreateOptions(){
L3895 |   if(!$('sessionProject'))return;
L3896 |   const projectOptions=state.projects.map(p=>'<option value="'+esc(p.id)+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');
L3897 |   $('sessionProject').innerHTML=projectOptions||'<option value="">لا يوجد ملف تكليف متاح</option>';
L3898 |   if(state.project&&state.projects.some(p=>p.id===state.project.id))$('sessionProject').value=state.project.id;
L3899 |   const branches=state.locations.filter(x=>['branch','site','store','warehouse'].includes(x.location_type)&&!x.parent_id);
L3900 |   $('sessionBranch').innerHTML='<option value="">بدون تحديد فرع</option>'+branches.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.code)+' · '+esc(x.name)+'</option>').join('');
L3901 |   const keepMembers=[...($('sessionTeam').selectedOptions||[])].map(x=>x.value);
L3902 |   const members=(state.members||[]).filter(m=>memberCanCount(m));
L3903 |   $('sessionTeam').innerHTML=members.length?members.map(m=>'<option value="'+esc(m.id)+'" '+(keepMembers.includes(m.id)?'selected':'')+'>'+esc(m.display_name)+' · '+esc(m.username)+' · '+esc(roleName(m.role,m.role_id))+'</option>').join():'<option value="" disabled>لا يوجد أعضاء نشطون لديهم صلاحية العد</option>';
L3904 |   const keepTeams=[...($('sessionTeams').selectedOptions||[])].map(x=>x.value);
L3905 |   const teams=(state.teamRows||[]).filter(t=>t.project_id===state.project?.id&&t.status==='active');
L3906 |   $('sessionTeams').innerHTML=teams.length?teams.map(t=>'<option value="'+esc(t.team_id)+'" '+(keepTeams.includes(t.team_id)?'selected':'')+'>'+esc(t.team_name)+' · '+esc(t.team_code)+' · '+Number(t.active_members||0)+' عضو</option>').join():'<option value="" disabled>لا توجد فرق نشطة في ملف التكليف</option>';
L3907 |   $('sessionTeams').disabled=!state.memberManageProjects?.has(state.project?.id);
L3908 |   $('sessionTeam').disabled=!state.memberManageProjects?.has(state.project?.id);
L3909 |  }
```

### `openOperationCreateModal` — lines 3911-3920

```javascript
L3911 | async function openOperationCreateModal(){
L3912 |   if(!state.projects.length){notify('لا يوجد ملف تكليف متاح لإنشاء عملية داخله.',true);activateTab('projects');return;}
L3913 |   if(!state.project||!state.projects.some(p=>p.id===state.project.id))state.project=state.projects[0];
L3914 |   $('projectPicker').value=state.project.id;
L3915 |   try{await loadProjectData();await loadTeams(state.project.id);renderOperationCreateOptions();}
L3916 |   catch(e){fail('تعذر تحميل فريق ملف التكليف',e);return;}
L3917 |   $('sessionProject').value=state.project.id;
L3918 |   $('operationCreateModal').classList.remove('hidden');
L3919 |   $('sessionName').focus({preventScroll:true});
L3920 |  }
```

### `closeOperationCreateModal` — lines 3921-3923

```javascript
L3921 | function closeOperationCreateModal(){
L3922 |   $('operationCreateModal').classList.add('hidden');
L3923 |  }
```

### `projectForm submit handler` — lines 3846-3853

```javascript
L3846 | $('projectForm').addEventListener('submit',async e=>{e.preventDefault();const f=e.currentTarget;setBusy(f,true);try{
L3847 |   const clientId=state.platformOwner?$('projectClient').value:state.clientId;if(!clientId)throw new Error('اختر العميل أولاً.');const toIso=id=>$(id).value?new Date($(id).value).toISOString():null;
L3848 |   const payload={p_client_id:clientId,p_project_name:$('projectName').value.trim(),p_project_code:$('projectCode').value.trim().toUpperCase(),p_operation_name:$('operationName').value.trim(),p_operation_code:$('operationCode').value.trim().toUpperCase()||null,p_branch_name:$('branchName').value.trim(),p_branch_code:$('branchCode').value.trim().toUpperCase(),p_planned_start_at:toIso('operationStart'),p_planned_end_at:toIso('operationEnd'),p_timezone:$('operationTimezone').value,p_priority:Number($('operationPriority').value),p_counting_mode:$('operationMode').value,p_show_expected_quantity:$('showExpectedQuantity').checked,p_capture_images:$('captureImages').checked,p_require_images:$('requireImages').checked,p_allow_unknown_products:$('allowUnknownProducts').checked,p_instructions:$('operationInstructions').value.trim()||null};
L3849 |   payload.p_operation_type=$('operationType').value;
L3850 |   const {data,error}=await db.rpc('count_create_operation_with_teams',{...payload,p_operation_type:payload.p_operation_type,p_team_ids:[]});if(error)throw error;const projectId=data.project_id,sessionId=data.session_id;
L3851 |   notify('تم إنشاء المشروع والعملية والفرع في معاملة واحدة.');f.reset();$('captureImages').checked=true;$('operationMode').value='mixed';$('operationTimezone').value='Africa/Cairo';$('operationPriority').value='3';$('operationType').value='full_inventory';
L3852 |   state.project=null;state.selectedSession=null;await loadProjects();state.project=state.projects.find(p=>p.id===projectId)||state.project;$('projectPicker').value=state.project?.id||'';await loadProjectData();await loadGlobalOperations();await selectOperation(sessionId);
L3853 |  }catch(err){fail('تعذر إنشاء المشروع والعملية',err);}finally{setBusy(f,false);}});
```

### `locationForm submit handler` — lines 3971-3974

```javascript
L3971 | $('locationForm').addEventListener('submit',async e=>{e.preventDefault();if(!state.project)return notify('سجّل تكليفاً أولاً',true);const f=e.currentTarget;setBusy(f,true);try{
L3972 |   const row={project_id:state.project.id,parent_id:$('locationParent').value||null,location_type:$('locationType').value,code:$('locationCode').value.trim(),name:$('locationName').value.trim(),sort_order:state.locations.length};
L3973 |   const {error}=await db.from('count_locations').insert(row);if(error)throw error;notify('تم إضافة الموقع');f.reset();await loadProjectData();
L3974 |  }catch(err){fail('تعذر إضافة الموقع',err);}finally{setBusy(f,false);}});
```

### `sessionForm submit handler` — lines 3975-4018

```javascript
L3975 | $('sessionForm').addEventListener('submit',async e=>{
L3976 |   e.preventDefault();
L3977 |   const project=state.projects.find(p=>p.id===$('sessionProject').value);
L3978 |   if(!project)return notify('اختر ملف تكليف صالحاً أولاً.',true);
L3979 |   state.project=project;$('projectPicker').value=project.id;
L3980 |   const f=e.currentTarget;setBusy(f,true);
L3981 |   try{
L3982 |    const toIso=id=>$(id).value?new Date($(id).value).toISOString():null;
L3983 |    const selectedMemberIds=[...$('sessionTeam').selectedOptions].map(o=>o.value).filter(Boolean);
L3984 |    const selectedTeamIds=[...$('sessionTeams').selectedOptions].map(o=>o.value).filter(Boolean);
L3985 |    const startValue=$('sessionStart').value,endValue=$('sessionEnd').value;
L3986 |    if(endValue&&!startValue)throw new Error('حدد بداية العملية قبل تحديد نهايتها.');
L3987 |    if(startValue&&endValue&&new Date(endValue)<=new Date(startValue))throw new Error('وقت نهاية العملية يجب أن يكون بعد وقت البداية.');
L3988 |    if(selectedMemberIds.some(id=>!memberCanCount(state.members.find(m=>m.id===id))))throw new Error('يتضمن الاختيار مستخدماً لا يملك صلاحية تسجيل العد.');
L3989 |    const payload={
L3990 |     p_project_id:project.id,
L3991 |     p_name:$('sessionName').value.trim(),
L3992 |     p_operation_code:$('sessionOperationCode').value.trim().toUpperCase()||null,
L3993 |     p_operation_type:$('sessionOperationType').value,
L3994 |     p_branch_location_id:$('sessionBranch').value||null,
L3995 |     p_planned_start_at:toIso('sessionStart'),
L3996 |     p_planned_end_at:toIso('sessionEnd'),
L3997 |     p_timezone:$('sessionTimezone').value,
L3998 |     p_priority:Number($('sessionPriority').value),
L3999 |     p_counting_mode:$('sessionMode').value,
L4000 |     p_show_expected_quantity:$('sessionShowExpected').checked,
L4001 |     p_capture_images:$('sessionCaptureImages').checked,
L4002 |     p_require_images:$('sessionRequireImages').checked,
L4003 |     p_allow_unknown_products:$('sessionAllowUnknown').checked,
L4004 |     p_instructions:$('sessionInstructions').value.trim()||null,
L4005 |     p_member_ids:selectedMemberIds,
L4006 |     p_team_ids:selectedTeamIds
L4007 |    };
L4008 |    const {data,error}=await db.rpc('count_create_session_with_teams',payload);
L4009 |    if(error)throw error;
L4010 |    const sessionId=data?.session_id;
L4011 |    if(!sessionId)throw new Error('لم تُرجع قاعدة البيانات معرف العملية المنشأة.');
L4012 |    f.reset();$('sessionCaptureImages').checked=true;$('sessionMode').value='mixed';$('sessionTimezone').value='Africa/Cairo';$('sessionPriority').value='3';$('sessionOperationType').value='full_inventory';
L4013 |    closeOperationCreateModal();
L4014 |    await loadProjectData();await loadGlobalOperations();await loadTeams(project.id);await selectOperation(sessionId);
L4015 |    notify('تم إنشاء العملية وإسناد الفرق والأفراد في معاملة واحدة. لم تُسجل أي كميات أو حركة مخزون.');
L4016 |   }catch(err){fail('تعذر إنشاء العملية وإسناد الفريق',err);}
L4017 |   finally{setBusy(f,false);}
L4018 |  });
```

## 3. Database Calls

The browser client is named `db` in this file. The entries below list every direct `db.from(...)`, `db.rpc(...)`, and `db.functions.invoke(...)` line found inside the extracted operation/project/team/location/session functions and form handlers. Dynamic table access is listed separately.

### EDGE FUNCTION: counting-export-session

- `L2618` — `downloadOperationExport`

```javascript
L2618 |    const {data,error}=await db.functions.invoke('counting-export-session',{body:{session_id:s.id,format,scope}});
```

### EDGE FUNCTION: counting-provision-member

- `L2428` — `operationCreateMember`

```javascript
L2428 |    const {data,error}=await db.functions.invoke('counting-provision-member',{body:payload});
```

### RPC: count_admin_platform_kpis

- `L967` — `loadTeams`

```javascript
L0967 |   const {data:kpiData,error:kpiError}=await db.rpc('count_admin_platform_kpis',{p_project_id:projectForKpi});
```

### RPC: count_approve_reconciliation

- `L2025` — `runSessionAction`

```javascript
L2025 |    const {data,error}=await db.rpc('count_approve_reconciliation',{p_run_id:w.run.id});
```

### RPC: count_assign_member_to_session

- `L2418` — `operationAssignMember`

```javascript
L2418 |   const {error}=await db.rpc('count_assign_member_to_session',{p_session_id:s.id,p_member_id:memberId});
```

- `L2430` — `operationCreateMember`

```javascript
L2430 |    const {error:assignmentError}=await db.rpc('count_assign_member_to_session',{p_session_id:s.id,p_member_id:data.member_id});
```

### RPC: count_assign_recount_task

- `L2045` — `assignRecountTask`

```javascript
L2045 |   const {error}=await db.rpc('count_assign_recount_task',{p_task_id:taskId,p_member_id:memberId});
```

### RPC: count_can_manage_project_members

- `L2105` — `loadGlobalOperations`

```javascript
L2105 |    const permissionChecks=await Promise.all(state.projects.map(async project=>{const check=await db.rpc('count_can_manage_project_members',{p_project_id:project.id});if(check.error){console.warn('[CountFlow Admin] team-management permission check failed',project.id,check.error);return [project.id,false];}return [project.id,check.data===true];}));
```

### RPC: count_create_operation_with_teams

- `L3850` — `projectForm submit handler`

```javascript
L3850 |   const {data,error}=await db.rpc('count_create_operation_with_teams',{...payload,p_operation_type:payload.p_operation_type,p_team_ids:[]});if(error)throw error;const projectId=data.project_id,sessionId=data.session_id;
```

### RPC: count_create_session_with_teams

- `L4008` — `sessionForm submit handler`

```javascript
L4008 |    const {data,error}=await db.rpc('count_create_session_with_teams',payload);
```

### RPC: count_generate_recount_tasks

- `L2034` — `runSessionAction`

```javascript
L2034 |    const {data,error}=await db.rpc('count_generate_recount_tasks',{p_run_id:w.run.id,p_assigned_member_id:selected,p_min_variance_percent:threshold});
```

### RPC: count_reconcile_session

- `L2019` — `runSessionAction`

```javascript
L2019 |    const {data,error}=await db.rpc('count_reconcile_session',{p_session_id:sessionId});
```

### RPC: count_remove_member_from_session

- `L2400` — `loadOperationTeam`

```javascript
L2400 |    const {error}=await db.rpc('count_remove_member_from_session',{p_session_id:current.id,p_member_id:b.dataset.removeOperationMember});
```

### RPC: count_session_kpis

- `L2443` — `loadOperationMetrics`

```javascript
L2443 |    db.rpc('count_session_kpis',{p_session_id:s.id})
```

- `L2640` — `previewOperation`

```javascript
L2640 |     db.rpc('count_session_kpis',{p_session_id:s.id}),
```

### RPC: count_team_add_members

- `L1057` — `addMembersToTeam`

```javascript
L1057 |   try{const {data,error}=await db.rpc('count_team_add_members',{p_team_id:team.team_id,p_member_ids:memberIds});if(error)throw error;notify('تمت إضافة '+Number(data?.added_or_reactivated||memberIds.length)+' عضو إلى الفريق.');await loadTeams(team.project_id);}
```

### RPC: count_team_assign_to_session

- `L2410` — `operationAssignTeam`

```javascript
L2410 |   try{const {data,error}=await db.rpc('count_team_assign_to_session',{p_team_id:teamId,p_session_id:s.id});if(error)throw error;notify('تم إسناد الفريق ('+Number(data?.member_count||0)+' عضو) إلى العملية.');await loadOperationTeam();await loadGlobalOperations();}
```

### RPC: count_team_create

- `L1049` — `createTeamFromForm`

```javascript
L1049 |   try{const {data,error}=await db.rpc('count_team_create',{p_project_id:projectId,p_name:name,p_description:description||null});if(error)throw error;
```

### RPC: count_team_remove_member

- `L1032` — `loadTeamDetail`

```javascript
L1032 |    try{const {error}=await db.rpc('count_team_remove_member',{p_team_id:teamId,p_member_id:btn.dataset.removeTeamMember});if(error)throw error;notify('تمت إزالة العضو من الفريق مع الحفاظ على سجلات العمليات السابقة.');await loadTeams(team.project_id);}
```

### RPC: count_team_set_member_role

- `L1027` — `loadTeamDetail`

```javascript
L1027 |    try{const {error}=await db.rpc('count_team_set_member_role',{p_team_id:teamId,p_member_id:sel.dataset.teamMemberRole,p_team_role:sel.value});if(error)throw error;notify('تم تحديث دور العضو داخل الفريق.');await loadTeams(team.project_id);}
```

### RPC: count_team_set_status

- `L1041` — `setTeamStatus`

```javascript
L1041 |   try{const {error}=await db.rpc('count_team_set_status',{p_team_id:teamId,p_status:status});if(error)throw error;notify(status==='archived'?'تمت أرشفة الفريق دون حذف تاريخه.':'تم إيقاف الفريق مؤقتاً.');await loadTeams(team.project_id);}
```

### RPC: count_team_unassign_from_session

- `L2393` — `loadOperationTeam`

```javascript
L2393 |    try{const {error}=await db.rpc('count_team_unassign_from_session',{p_team_id:btn.dataset.unassignOperationTeam,p_session_id:s.id});if(error)throw error;notify('تم فصل الفريق وحفظ سجل العملية.');await loadOperationTeam();await loadGlobalOperations();}
```

### RPC: count_transition_session

- `L2014` — `runSessionAction`

```javascript
L2014 |    const {data,error}=await db.rpc('count_transition_session',{p_session_id:sessionId,p_target_status:target});
```

### TABLE: count_alerts

- `L1905` — `loadSessionWorkflow`

```javascript
L1905 |    db.from('count_alerts').select('id,alert_type,severity,status,title,details,created_at,acknowledged_at,resolved_at').eq('session_id',sessionId).order('created_at',{ascending:false}).limit(500),
```

### TABLE: count_assignments

- `L2111` — `loadGlobalOperations`

```javascript
L2111 |      const {data,error}=await db.from('count_assignments').select('session_id,member_id,status').in('session_id',chunk).range(offset,offset+999);
```

- `L2643` — `previewOperation`

```javascript
L2643 |     db.from('count_assignments').select('member_id,status,location_id').eq('session_id',s.id),
```

### TABLE: count_devices

- `L1907` — `loadSessionWorkflow`

```javascript
L1907 |    db.from('count_devices').select('member_id,device_id,device_label,platform,app_version,status,last_seen_at,revoked_at').eq('project_id',session.project_id).limit(1000)
```

### TABLE: count_entries

- `L2441` — `loadOperationMetrics`

```javascript
L2441 |    db.from('count_entries').select('id',{count:'exact',head:true}).eq('session_id',s.id),
```

- `L2641` — `previewOperation`

```javascript
L2641 |     db.from('count_entries').select('id',{count:'exact',head:true}).eq('session_id',s.id),
```

### TABLE: count_exports

- `L2608` — `loadOperationExportHistory`

```javascript
L2608 |   const {data,error}=await db.from('count_exports').select('id,export_format,export_scope,status,storage_path,row_count,file_size_bytes,sha256,created_at').eq('session_id',s.id).eq('status','ready').order('created_at',{ascending:false}).limit(30);
```

### TABLE: count_import_batches

- `L2453` — `loadOperationImportHistory`

```javascript
L2453 |   const {data,error}=await db.from('count_import_batches').select('id,source_name,source_format,row_count,accepted_count,rejected_count,status,created_at,metadata').eq('session_id',s.id).order('created_at',{ascending:false}).limit(30);
```

### TABLE: count_locations

- `L836` — `loadProjectData`

```javascript
L0836 |     db.from('count_locations').select('*').eq('project_id',pid).order('sort_order').limit(2000),
```

- `L3973` — `locationForm submit handler`

```javascript
L3973 |   const {error}=await db.from('count_locations').insert(row);if(error)throw error;notify('تم إضافة الموقع');f.reset();await loadProjectData();
```

### TABLE: count_members

- `L835` — `loadProjectData`

```javascript
L0835 |     db.from('count_members').select('id,user_id,display_name,username,role,role_id,status,last_seen_at,created_at').eq('project_id',pid).order('created_at',{ascending:false}).limit(500),
```

- `L2649` — `previewOperation`

```javascript
L2649 |    const memberIds=[...new Set((assign.data||[]).map(x=>x.member_id))],mr=memberIds.length?await db.from('count_members').select('id,display_name,username,role').in('id',memberIds):{data:[],error:null};if(mr.error)throw mr.error;
```

### TABLE: count_presence

- `L1906` — `loadSessionWorkflow`

```javascript
L1906 |    db.from('count_presence').select('member_id,device_id,presence_state,last_seen_at,pending_queue_count,pending_queue_digest,queue_reported_at,acknowledged_lifecycle_version,queue_resolution,queue_resolution_reason,queue_resolved_at').eq('session_id',sessionId).order('last_seen_at',{ascending:false}).limit(500),
```

### TABLE: count_products

- `L2442` — `loadOperationMetrics`

```javascript
L2442 |    db.from('count_products').select('id',{count:'exact',head:true}).eq('project_id',s.project_id).eq('is_active',true),
```

- `L2642` — `previewOperation`

```javascript
L2642 |     db.from('count_products').select('id',{count:'exact',head:true}).eq('project_id',p.id).eq('is_active',true),
```

### TABLE: count_projects

- `L808` — `loadProjects`

```javascript
L0808 |    while(true){const {data,error}=await db.from('count_projects').select('id,client_id,name,code,status,created_at,updated_at').order('created_at',{ascending:false}).range(offset,offset+pageSize-1);if(error)throw error;const page=data||[];rows.push(...page);if(page.length<pageSize)break;offset+=pageSize;}
```

### TABLE: count_reconciliation_lines

- `L2630` — `loadOperationReconciliation`

```javascript
L2630 |   const latest=runs[0],{data:lines,error:lineError}=await db.from('count_reconciliation_lines').select('product_sku,product_name,location_path,unit,expected_quantity,counted_quantity,variance_quantity,variance_percent,result_status').eq('run_id',latest.id).order('product_sku').limit(5000);
```

- `L2648` — `previewOperation`

```javascript
L2648 |    if(latest){const q=await db.from('count_reconciliation_lines').select('product_sku,product_name,location_path,unit,expected_quantity,counted_quantity,variance_quantity,variance_percent,result_status').eq('run_id',latest.id).order('product_sku').limit(5000);if(q.error)throw q.error;lines=q.data||[];}
```

### TABLE: count_reconciliation_runs

- `L1903` — `loadSessionWorkflow`

```javascript
L1903 |    db.from('count_reconciliation_runs').select('id,project_id,session_id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted,created_at,computed_at,approved_at,entry_count_snapshot').eq('session_id',sessionId).order('run_number',{ascending:false}).limit(1).maybeSingle(),
```

- `L2627` — `loadOperationReconciliation`

```javascript
L2627 |   const {data:runs,error}=await db.from('count_reconciliation_runs').select('id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted,computed_at').eq('session_id',s.id).order('run_number',{ascending:false}).limit(10);
```

- `L2644` — `previewOperation`

```javascript
L2644 |     db.from('count_reconciliation_runs').select('id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted').eq('session_id',s.id).order('run_number',{ascending:false}).limit(1)
```

### TABLE: count_recount_tasks

- `L1904` — `loadSessionWorkflow`

```javascript
L1904 |    db.from('count_recount_tasks').select('id,product_id,location_id,assigned_member_id,status,reason,first_count_quantity,second_count_quantity,variance_percent,created_at,assigned_at,started_at,completed_at,reviewed_at,notes').eq('session_id',sessionId).order('created_at',{ascending:false}).limit(500),
```

### TABLE: count_session_team_members

- `L2369` — `loadOperationTeam`

```javascript
L2369 |   const snapshotResult=linkIds.length?await db.from('count_session_team_members').select('session_team_id,member_id,status').in('session_team_id',linkIds):{data:[],error:null};
```

### TABLE: count_session_teams

- `L2364` — `loadOperationTeam`

```javascript
L2364 |    db.from('count_session_teams').select('id,team_id,status,created_at,removed_at').eq('project_id',s.project_id).eq('session_id',s.id).order('created_at',{ascending:false}),
```

### TABLE: count_sessions

- `L837` — `loadProjectData`

```javascript
L0837 |     db.from('count_sessions').select('id,project_id,name,status,started_at,closed_at,created_at,updated_at,sync_barrier_version,queue_barrier_action,queue_barrier_run_id,queue_barrier_requested_at').eq('project_id',pid).order('created_at',{ascending:false}).limit(200)
```

### TABLE: count_team_members

- `L997` — `loadTeamDetail`

```javascript
L0997 |   const {data,error}=await db.from('count_team_members').select('id,member_id,team_role,status,created_at,updated_at').eq('team_id',teamId).order('created_at',{ascending:true});
```

### TABLE: count_team_overview

- `L957` — `loadTeams`

```javascript
L0957 |    const {data,error}=await db.from('count_team_overview').select('*').in('project_id',ids).order('created_at',{ascending:false}).range(offset,offset+pageSize-1);
```

- `L2365` — `loadOperationTeam`

```javascript
L2365 |    db.from('count_team_overview').select('*').eq('project_id',s.project_id).order('team_name')
```

### TABLE: dynamic table parameter

- `L2350` — `loadScopedOperationRows`

```javascript
L2350 |    let q=db.from(table).select(columns).eq(filterColumn,filterValue).order(orderColumn,{ascending:true}).range(offset,offset+pageSize-1);
```

- `L2354` — `loadScopedOperationRows`

```javascript
L2354 |   const {count,error}=await db.from(table).select('id',{count:'exact',head:true}).eq(filterColumn,filterValue);
```

## 4. Data Structures

### state

Source line 737

```javascript
L0737 |  const state={user:null,platformOwner:false,clientId:null,clientRole:null,clients:[],clientDirectoryRows:[],clientDirectoryManagers:[],clientDirectoryPage:1,clientDirectoryPageSize:25,clientDirectoryTotal:0,clientSort:'created_at',clientSortAsc:false,clientSearchTimer:null,roles:[],permissions:[],roleMap:new Map(),rolePermissions:new Map(),catalogProducts:[],catalogPage:1,catalogTotal:0,catalogSort:'name',catalogSortAsc:true,catalogImageUrls:new Map(),catalogImageToken:0,catalogRequestToken:0,catalogEditorImageToken:0,catalogSearchTimer:null,globalImagePreviewObjectUrl:null,globalImageCleared:false,catalogClientId:null,catalogOptionProducts:[],catalogClientRows:[],catalogView:'global',canManageClientCatalog:false,overviewRows:[],overviewLoadedAt:null,overviewRequestToken:0,overviewError:null,overviewRealtimeStatus:'CONNECTING',platformKpis:{},teamRows:[],teamRosterRows:[],teamSelectedId:null,project:null,projects:[],products:[],members:[],locations:[],sessions:[],allMembers:[],allSessions:[],assignmentCounts:{},productImageUrls:new Map(),productImageToken:0,editingProductImageRef:null,productImageCleared:false,productImagePreviewObjectUrl:null,passwordResetMemberId:null,selectedSession:null,workflowSessionId:null,workflowData:null,operationImportRows:[],operationImportRowCount:0,operationImportFormat:'csv',clientCatalogImport:{file:null,count:0,headers:[],sample:[],mapping:{},busy:false,checksum:'',sourceFormat:'',stats:{processed:0,catalogInserted:0,catalogMatched:0,clientInserted:0,clientUpdated:0,duplicates:0,rejected:0,errors:[]}},productImportChecksum:'',productImportRows:[],productImportRowCount:0,productImportHeaders:[],productImportMapping:{},productImportMappingId:null,productImportSourceFormat:'csv',productImportFileName:'',productPage:1,productTotal:0,productQuery:'',productScrollTop:0,operationSort:'created_at',operationSortAsc:false,operationPage:1,globalChannel:null,globalRefreshTimer:null,globalPollTimer:null,busy:false};
```

### statusName

Source line 822

```javascript
L0822 | function statusName(s){const key=String(s||'').toLowerCase(),labels={active:'قيد التنفيذ',ready:'جاهز',completed:'مكتمل',paused:'متوقف مؤقتاً',review:'قيد المراجعة',planned:'مخطط',draft:'مسودة',closed:'مغلق',archived:'مؤرشف',cancelled:'ملغى',removed:'موقوف',open:'مفتوح',acknowledged:'تم الاطلاع',resolved:'تم الحل',dismissed:'مستبعد',committed:'تم الاعتماد',committing:'قيد الاعتماد',failed:'لم يكتمل',processing:'جارٍ الفحص',staged:'قيد الفحص',pending:'بانتظار الاعتماد',assigned:'مسند',in_progress:'قيد التنفيذ',online:'متصل',idle:'غير نشط',offline:'غير متصل',revoked:'موقوف',waived:'تم التجاوز بتوثيق',critical:'حرج',high:'مرتفع',medium:'متوسط',low:'منخفض',info:'معلومات',computed:'تم الاحتساب',approved:'معتمد',matched:'متطابق',variance:'يوجد فرق',uncounted:'غير معدود',unexpected:'غير متوقع','نشط':'نشط','موقوف':'موقوف'};return labels[key]||'غير محدد';}
```

### operationSortValue

Source line 2260

```javascript
L2260 |   const operationSortValue=(x,key)=>{if(key==='client'||key==='code'){const p=state.projects.find(v=>v.id===x.project_id)||{};return key==='client'?(p.name||''):(p.code||'');}if(key==='team')return Number(state.assignmentCounts[x.id]||0);return x[key]??'';};
```

### operationTypeLabel

Source line 2340

```javascript
L2340 |   const operationTypeLabel=({full_inventory:'جرد شامل',cycle_count:'جرد دوري',spot_check:'جرد جزئي / مفاجئ',recount:'إعادة جرد',audit:'تدقيق ومراجعة',other:'أخرى'})[s.operation_type]||'غير مصنف';
```

### db client initialization

Source line 735

```javascript
L0735 |  const db=window.CF_Core.createClient({auth:{persistSession:true,autoRefreshToken:true,detectSessionInUrl:true}});
```

### Operation type and status values visible in the HTML
- Operation types: `full_inventory`, `cycle_count`, `spot_check`, `recount`, `audit`, `other`.
- Operation/session statuses filtered in the log: `planned`, `active`, `paused`, `review`, `completed`, `cancelled`.
- Lifecycle actions in `runSessionAction`: `start → active`, `pause → paused`, `resume → active`, `complete → completed`; separate workflow actions include `reconcile`, `approve`, and `generate-recounts`.
- Project fields, session fields, team/member identifiers, and options are represented in the verbatim HTML forms, handlers, and `state` object above.

## 5. Current Concepts (How tasks/projects/sessions/locations are related?)

- A client is selected when creating a durable project/engagement (`count_projects`); the project is the parent workspace for products, people, teams, and locations.
- A project can contain multiple inventory sessions (`count_sessions`). The Operations log aggregates sessions across accessible projects; the Sessions view is scoped to the currently selected project.
- The project-creation form creates a project, its first operation/session, and its initial branch through `count_create_operation_with_teams`. Later operations are created through `count_create_session_with_teams`.
- Teams are reusable within a project. When assigned to a session, the system stores a session-specific team/member snapshot; additional members can also be assigned directly to a session.
- Locations are hierarchical project records (`project_id`, `parent_id`, `location_type`). A session may be associated with a main branch/location. Exports are requested with the selected session ID, not merely the project ID.

## 6. Gaps (What's missing compared to the simple story?)

- **Naming/model ambiguity:** the exact «إدارة العمليات» tab name is NOT FOUND. The UI labels it «سجل العمليات», while «ملفات التكليف ومشاريع العملاء» is another view. The code model is project + session, not a single task object.
- **Two creation paths:** initial setup bundles client + project + first operation + branch in `projectForm`/ `count_create_operation_with_teams`; later work uses a separate modal/session form and `count_create_session_with_teams`. Their field sets differ, and the initial project form submits `p_team_ids: []`, so it does not assign a team at creation.
- **Project list is read-only in this view:** `loadProjects` renders project name, code, status, and created date as table cells; no project edit/archive/delete action is rendered here. Project selection is handled separately by the project picker.
- **Lifecycle controls are split across views:** the global Operations log exposes search, status/type/date filters, detail opening, and export controls; start/pause/resume/complete are implemented in the session workflow via `runSessionAction`, rather than as direct controls on the global list rows. This requires the user to enter the session workflow to perform the lifecycle action.
- **Export scope is already present:** `downloadOperationExport` sends `session_id: s.id` to `counting-export-session`, with `format` and `scope`; this part of the requested task-only export flow is CODE VERIFIED, not a missing feature. Actual downloaded-file acceptance is outside this extraction and remains untested here.

## 7. توصيات المرحلة التالية وتسليم الاستمرارية

- **P0 — Preserve the current data model during UX work.** Evidence: CODE VERIFIED. Keep `count_projects` as the durable client engagement and `count_sessions` as each inventory operation unless schema/RLS dependencies are mapped first. Acceptance: no change to project/session ownership or export scope; verify with source and SQL contract tests.
- **P1 — Unify the user journey, not the underlying records by assumption.** Evidence: CODE VERIFIED for the two create paths. Before changing UI, decide whether the user should see one guided flow for first and later operations while preserving the two server contracts. Acceptance: first and subsequent operation forms expose the same essential fields and team assignment behavior; run a create/assign/start/pause/resume/complete rollback E2E.
- **P1 — Make project management actions explicit.** Evidence: CODE VERIFIED that the project list is display-only. Determine whether project edit/archive actions belong in this view; do not add hard delete without lifecycle and FK/RLS review. Acceptance: owner/client permission matrix tested; archive/edit operations audit logged.
- **P1 — Keep export bound to the selected operation.** Evidence: CODE VERIFIED in `downloadOperationExport`. Acceptance: confirm the export Edge Function validates access to the selected session and produces a file scoped to that session; test XLSX and CSV without cross-session rows.
- **Handover:** source file `countflow-admin.html` was not modified. The next task should begin by checking the live `main` SHA, then reviewing this extraction before proposing any UI/schema changes. No QA data or Storage objects were created by this extraction.

**Phase status:** extraction completed; operations UX redesign not started.  
**Files changed in this commit:** `Reports/OPERATIONS_TAB_EXTRACTION.md` and `CURRENT_STATE.md`.  
**Branch:** `main`.  
**Last verified HEAD before commit:** `a14e34c6a1a911e32008429dbfaebf85000e828d`.


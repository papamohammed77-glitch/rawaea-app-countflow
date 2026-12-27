# Users/Members tab — HTML

**Source:** `countflow-admin.html`  
**Source blob:** `5d8a574127e323e63b8f761ab913a95459606563`  
**All source excerpts below are verbatim from `main`; line ranges are original source line numbers. No application source was edited.

## Top-level navigation: Roles and Members are separate nav items

**Source lines:** `378-388`

```html
     <button class="nav" data-tab="products" data-short="صن" data-icon="boxes-stacked" type="button">الأصناف</button>
    </div>
    <div class="nav-group" aria-label="الأدوار والصلاحيات">
     <div class="nav-group-title">الأدوار والصلاحيات</div>
     <button id="rolesNav" class="nav hidden" data-tab="roles" data-role-management data-short="أد" data-icon="user-shield" type="button">الأدوار والصلاحيات</button>
    </div>
    <div class="nav-group" aria-label="المستخدمون">
     <div class="nav-group-title">إدارة المستخدمين</div>
     <button class="nav" data-tab="members" data-short="م" data-icon="users" type="button">المستخدمون</button>
     <div class="nav-subnav" aria-label="إدارة الفرق"><button class="nav-sub" data-subtab="teams" data-short="فر" title="إدارة فرق العمل" aria-label="إدارة فرق العمل" type="button">إدارة فرق العمل</button></div>
    </div>
```

## Roles section and Members section (filters, KPIs and table host)

**Source lines:** `526-565`

```html
    <section id="tab-roles" class="section">
     <div class="headrow">
      <div><h2>الأدوار والصلاحيات</h2></div>
      <div class="actions"><button id="roleCreateOpen" class="primary" type="button" aria-haspopup="dialog" aria-controls="roleManagementPanel">دور جديد</button></div>
     </div>
     <div class="panel" data-owner-only>
      <h3>نطاق الأدوار المخصصة</h3>
      <div class="field"><label for="roleClientScope">العميل</label><select id="roleClientScope"><option value="">عام — لجميع العملاء والتكليفات</option></select></div>
     </div>
     <div class="cf-role-stat-grid">
      <div class="stat"><small>الأدوار الوظيفية</small><strong id="roleSystemCount">0</strong></div>
      <div class="stat"><small>الأدوار المخصصة</small><strong id="roleCustomCount">0</strong></div>
      <div class="stat"><small>الأدوار المخصصة المسندة</small><strong id="roleUsedCount">0</strong></div>
      <div class="stat"><small>الأدوار المخصصة غير المستخدمة</small><strong id="roleUnusedCount">0</strong></div>
     </div>
     <div class="panel">
      <div class="headrow"><div><h3>الأدوار الوظيفية</h3></div></div>
      <!-- Role rows open the editor on activation; the interaction is discoverable through keyboard and pointer semantics. --><div class="cf-role-catalog-tools"><input id="roleSearch" type="search" autocomplete="off" placeholder="بحث باسم الدور أو وصفه"></div>
      <div id="systemRoleList" class="tablewrap"></div>
     </div>
     <div class="panel">
      <div class="headrow"><div><h3>الأدوار المخصصة</h3></div></div>
      <div class="toolbar"><input id="customRoleSearch" placeholder="بحث في الأدوار المخصصة بالاسم أو المفتاح"></div>
      <div id="customRoleList" class="tablewrap"></div>
     </div>
    </section>
    <section id="tab-members" class="section">
<div class="headrow">
      <div><h2>المستخدمون والصلاحيات</h2></div>
      <div class="actions">
       <button id="memberCreateOpen" class="primary hidden" type="button" aria-haspopup="dialog" aria-controls="memberCreateModal"><i class="fa-solid fa-user-plus" aria-hidden="true"></i> مستخدم جديد</button>
      </div>
     </div>
     <div class="cf-member-stat-grid"><div class="stat"><small>إجمالي المستخدمين</small><strong id="memberTotalCount">0</strong></div><div class="stat"><small>حسابات نشطة</small><strong id="memberActiveCount">0</strong></div><div class="stat"><small>حسابات متوقفة</small><strong id="memberPausedCount">0</strong></div><div class="stat"><small>حسابات بأدوار مخصصة</small><strong id="memberCustomCount">0</strong></div></div>
<div class="panel cf-member-directory">
      <div class="headrow"><div><h3>دليل المستخدمين</h3></div></div>
      <div class="cf-filter-grid"><input id="memberSearch" placeholder="بحث بالاسم أو البريد أو الدور أو التكليف"><select id="memberProjectFilter"><option value="">كل ملفات التكليف / غير المرتبط</option><option value="__unlinked__">غير مرتبط بأي تكليف</option></select><select id="memberStatusFilter"><option value="">كل الحالات</option><option value="active">نشط</option><option value="paused">متوقف</option><option value="removed">مسحوب</option></select></div>
      <div id="memberTable" class="tablewrap"><div class="empty">لا يوجد أعضاء بعد.</div></div>
     </div>
        </section>
```

## Role editor and account/project-membership creation modals

**Source lines:** `567-624`

```html
    <div id="roleManagementPanel" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-hidden="true" aria-labelledby="roleManagementTitle" tabindex="-1">
     <div class="dialog-card cf-role-dialog">
      <div class="headrow"><div><h3 id="roleManagementTitle">محرر الدور والصلاحيات</h3></div><button id="closeRoleManagementModal" type="button" class="soft">إغلاق</button></div>
      <div class="cf-role-management">
       <div id="roleEditorModeNotice" class="cf-role-editor-notice" role="status" aria-live="polite">اختر صلاحيات الدور ثم احفظ التغييرات.</div>
       <form id="customRoleForm">
        <input id="customRoleId" type="hidden"><input id="customRoleKey" type="hidden">
        <div class="fields">
         <div class="field"><label for="customRoleName">اسم الدور</label><input id="customRoleName" required maxlength="80"></div>
         <div class="field full"><label for="customRoleDescription">الوصف</label><input id="customRoleDescription" maxlength="500"></div>
        </div>
        <div id="rolePermissionOptions" class="cf-role-editor" tabindex="-1">
         <div class="cf-role-editor-toolbar">
          <div class="cf-role-editor-metrics" aria-live="polite">
           <div class="cf-role-editor-metric"><strong id="rolePermissionSelectedCount">0</strong><span>صلاحيات ممنوحة للدور</span></div>
           <div class="cf-role-editor-metric"><strong id="rolePermissionAddCount">0</strong><span>صلاحيات متاحة للإضافة</span></div>
          </div>
          <div class="cf-role-editor-search"><label for="rolePermissionSearch">ابحث في التبويبات والصلاحيات</label><input id="rolePermissionSearch" type="search" autocomplete="off" placeholder="اسم التبويب أو الصلاحية…"></div>
         </div>
         <section class="cf-role-permission-section" aria-labelledby="rolePermissionAppsTitle">
          <div class="cf-role-permission-section-head"><div><h4 id="rolePermissionAppsTitle">التبويبات والتطبيقات المسموح بفتحها</h4></div><span id="rolePermissionAppCount" class="cf-role-permission-count">0 / 0</span></div>
          <div id="rolePermissionApps" class="cf-role-app-grid"></div>
         </section>
         <div class="cf-role-permission-dual">
          <section class="cf-role-permission-section" aria-labelledby="rolePermissionGrantedTitle">
           <div class="cf-role-permission-section-head"><div><h4 id="rolePermissionGrantedTitle">الصلاحيات الممنوحة حالياً</h4></div><span id="rolePermissionGrantedBoxCount" class="cf-role-permission-count">0</span></div>
           <div id="rolePermissionGranted" class="cf-role-permission-list"></div>
          </section>
          <section class="cf-role-permission-section" aria-labelledby="rolePermissionAvailableTitle">
           <div class="cf-role-permission-section-head"><div><h4 id="rolePermissionAvailableTitle">صلاحيات متاحة للإضافة</h4></div><span id="rolePermissionAvailableBoxCount" class="cf-role-permission-count">0</span></div>
           <div id="rolePermissionAvailable" class="cf-role-permission-list"></div>
          </section>
         </div>
         <p class="cf-role-editor-footnote">سيؤثر الحفظ في جميع المستخدمين المسند إليهم هذا الدور. بعض التطبيقات تتطلب صلاحيات تشغيل مساندة؛ سيتحقق النظام من هذه المتطلبات قبل الحفظ. الصلاحيات الحساسة تتطلب تأكيداً إضافياً.</p>
        </div>
        <div class="actions"><button id="saveCustomRole" class="primary" type="submit">حفظ الصلاحيات</button><button id="resetCustomRole" class="soft" type="button">دور جديد</button><button id="deleteCustomRoleFromEditor" class="danger hidden" type="button">حذف الدور المخصص</button></div>
       </form>
      </div>
     </div>
    </div>
    <div id="memberCreateModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-hidden="true" aria-labelledby="memberCreateTitle" tabindex="-1">
     <div id="memberCreatePanel" class="dialog-card cf-member-dialog">
      <div class="headrow"><div><h3 id="memberCreateTitle">مستخدم جديد</h3><p id="memberCreateProjectScope" class="hint">اختر ملف التكليف الذي ستُنشأ فيه العضوية.</p></div><button id="closeMemberCreateModal" type="button" class="soft">إغلاق</button></div>
      <form id="memberForm">
       <div class="field full"><label for="memberCreateProject">ربط بتكليف (اختياري)</label><select id="memberCreateProject"><option value="">إنشاء الحساب دون ربط حالي</option></select><!-- The optional project selector controls whether account creation also creates a project membership. --><small id="memberCreateProjectHelp" class="hint sr-only">الحساب مستقل عند ترك التكليف فارغاً؛ اختيار تكليف ينشئ العضوية معه.</small></div>
       <div id="memberCreatePrerequisite" class="panel cf-member-prerequisite hidden" role="status" aria-live="polite"><p id="memberCreatePrerequisiteText">سيُنشأ الحساب دون عضوية تشغيلية حتى يتم ربطه لاحقاً.</p></div>
       <div id="memberCreateFields" class="cf-member-create-fields">
        <div class="fields">
         <div class="field full"><label for="memberName">الاسم الظاهر</label><input id="memberName" required maxlength="120"></div>
         <div class="field"><label for="memberEmail">البريد الإلكتروني (لتسجيل الدخول)</label><input id="memberEmail" type="email" required autocomplete="email"></div>
         <div class="field"><label for="memberPassword">كلمة المرور الأولية (للحساب الجديد فقط)</label><input id="memberPassword" type="password" minlength="10" autocomplete="new-password"></div>
         <div class="field full"><label for="memberRole">الدور</label><select id="memberRole" required><option value="">جار تحميل الأدوار العامة…</option></select><!-- Global and client-scoped role assignment is enforced by the role catalog RPC. --><small id="memberRoleHelp" class="hint sr-only">الأدوار العامة مستقلة عن نطاق العميل والعملية.</small></div>
        </div>
        
       </div>
       <div class="actions"><button id="memberCreateSubmit" class="primary" type="submit" disabled>إنشاء الحساب</button></div>
      </form>
     </div>
```

## Password reset dialog

**Source lines:** `858-868`

```html
<div id="memberPasswordModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="memberPasswordTitle">
 <form id="memberPasswordForm" class="dialog-card">
  <div class="headrow"><h3 id="memberPasswordTitle">تعيين كلمة مرور جديدة</h3><button type="button" id="closeMemberPasswordModal" class="soft">إغلاق</button></div>
  <p id="memberPasswordTarget" class="hint">تغيير كلمة المرور لحساب المستخدم المحدد.</p>
  <div class="field"><label for="memberNewPassword">كلمة المرور الجديدة (10 أحرف على الأقل)</label><input id="memberNewPassword" type="password" minlength="10" autocomplete="new-password" required></div>
  <div class="field"><label for="memberNewPasswordConfirm">تأكيد كلمة المرور</label><input id="memberNewPasswordConfirm" type="password" minlength="10" autocomplete="new-password" required></div>
  <p class="hint">سيؤثر التغيير على حساب الدخول نفسه في جميع التكليفات المرتبطة بهذا المستخدم. أبلغ المستخدم بكلمة المرور الجديدة عبر قناة آمنة.</p>
  <div class="actions"><button type="submit" id="saveMemberPassword" class="primary">حفظ كلمة المرور</button><button type="button" id="cancelMemberPasswordModal" class="soft">إلغاء</button></div>
  <div id="memberPasswordStatus" class="hint" role="status" aria-live="polite"></div>
 </form>
</div>
```

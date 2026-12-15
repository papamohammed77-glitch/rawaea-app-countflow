# Section 2: Admin Shell, Navigation and Overview Markup

**Line Range:** Lines 301 to 600 (Total: 300 lines)
**Purpose:** Completes shared navigation and Owner-panel styling, then defines the login screen and main Admin application shell.
**Contents:**
- Login and application-shell elements: `loginView`, `loginForm`, `loginBtn`, `appView`, `identity`, and `refreshBtn`.
- Primary navigation, sub-navigation, platform Overview, and metrics markup.
- Shared styles include `.nav-subnav`, `.nav-sub`, `.cf-owner-cockpit-kpis`, and related Owner-view components.

---

## Verbatim Code

```text
0301 |.cf-operation-extra>summary{cursor:pointer;font-weight:700;color:var(--navy);padding:4px 2px}
0302 |.cf-operation-extra[open]>summary{margin-bottom:12px}
0303 |.cf-operation-detail-group>summary,.cf-operation-assignment>summary,.cf-operation-advanced>summary{cursor:pointer;font-weight:700;color:var(--navy);padding:4px 2px}
0304 |.cf-operation-detail-group[open]>summary,.cf-operation-assignment[open]>summary{margin-bottom:14px}
0305 |.cf-operation-assignment{margin:12px 0}
0306 |.cf-operation-filters .cf-operation-primary-filters{grid-template-columns:minmax(0,2fr) minmax(180px,1fr);align-items:end}
0307 |.cf-operation-advanced{margin-top:12px;border-top:1px solid var(--line);padding-top:10px}
0308 |.cf-operation-advanced .fields{margin-top:12px}
0309 |#operationDetailClose{margin-inline-start:auto}
0310 |@media(max-width:650px){.cf-operation-filters .cf-operation-primary-filters{grid-template-columns:1fr}}
0311 |#itemsTable tbody tr[data-open-project-product]{cursor:pointer}
0312 |#itemsTable tbody tr[data-open-project-product]:hover{background:rgba(37,99,235,.045)}
0313 |#itemsTable tbody tr[data-open-project-product]:focus-visible{outline:2px solid var(--teal);outline-offset:-2px}
0314 |
0315 |.cf-catalog-search-manager>summary{align-items:flex-start}
0316 |.cf-catalog-search-manager>summary>span{display:grid;gap:3px;min-width:0}
0317 |.cf-catalog-search-manager>summary #catalogFilterSummary{font-size:11px;line-height:1.55;font-weight:500;color:var(--muted);overflow-wrap:anywhere}
0318 |.cf-catalog-search-manager .cf-catalog-search-row{grid-template-columns:repeat(4,minmax(0,1fr));gap:12px;align-items:start}
0319 |.cf-catalog-search-manager .field label{font-size:12px}
0320 |.cf-catalog-search-manager .field>small{display:block;line-height:1.55}
0321 |.cf-catalog-search-manager #catalogClientScope:disabled{background:#f8fafc;color:#64748b;cursor:not-allowed}
0322 |@media(max-width:900px){.cf-catalog-search-manager .cf-catalog-search-row{grid-template-columns:repeat(2,minmax(0,1fr))}}
0323 |@media(max-width:540px){.cf-catalog-search-manager .cf-catalog-search-row{grid-template-columns:minmax(0,1fr)}}
0324 |
0325 |/* Five constitutional domains with contextual secondary destinations. */
0326 |.nav-subnav{display:grid;gap:3px;padding:2px 6px 5px}
0327 |.nav-sub{width:100%;display:flex;align-items:center;justify-content:flex-start;gap:8px;min-height:34px;padding:7px 10px;margin:0;border-radius:9px;background:transparent;color:var(--muted);font-size:11px;font-weight:700;text-align:right}
0328 |.nav-sub:hover{background:#f8fafc;color:var(--ink)}
0329 |.nav-sub.active{background:#f1f5f9;color:var(--teal);box-shadow:inset -2px 0 0 var(--teal)}
0330 |.nav-sub.has-icon{justify-content:flex-start}
0331 |.nav-sub .cf-button-icon{display:none}
0332 |.layout.cf-sidebar-collapsed .side .nav-subnav{display:grid;gap:2px;padding:3px 0 6px}
0333 |.layout.cf-sidebar-collapsed .side .nav-sub{font-size:0;justify-content:center;padding:6px 0;min-height:30px}
0334 |.layout.cf-sidebar-collapsed .side .nav-sub::after{content:attr(data-short);font-size:11px;font-weight:850;color:var(--muted)}
0335 |.layout.cf-sidebar-collapsed .side .nav-sub.active::after{color:var(--teal)}
0336 |@media(max-width:680px){.nav-subnav{display:flex;align-items:center;gap:4px;flex-wrap:wrap;padding:0 4px 5px}.nav-sub{width:auto;min-height:30px;padding:5px 7px;font-size:10px;white-space:nowrap}}
0337 |
0338 |
0339 |.cf-owner-cockpit-kpis{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin-bottom:14px}
0340 |.cf-owner-cockpit-kpis .stat{min-width:0;padding:14px}
0341 |.cf-owner-cockpit-kpis .stat strong{font-size:23px;overflow-wrap:anywhere}
0342 |.cf-owner-cockpit-filters{display:grid;grid-template-columns:minmax(160px,1fr) minmax(180px,1.2fr) minmax(180px,1.4fr) auto auto;gap:9px;align-items:end}
0343 |.cf-owner-cockpit-filters .field input,.cf-owner-cockpit-filters .field select{min-width:0}
0344 |.cf-owner-cockpit-ledger table{min-width:1250px}
0345 |.cf-owner-cockpit-ledger td{vertical-align:middle}
0346 |.cf-owner-cockpit-ledger .cf-owner-entry-id{font:11px ui-monospace,monospace;direction:ltr;display:inline-block;max-width:116px;overflow:hidden;text-overflow:ellipsis;vertical-align:bottom}
0347 |.cf-owner-cockpit-ledger .cf-owner-entry-main{font-weight:850;white-space:normal;min-width:140px;max-width:220px}
0348 |.cf-owner-cockpit-ledger .cf-owner-entry-sub{display:block;color:var(--muted);font-size:11px;white-space:normal;max-width:220px}
0349 |.cf-owner-cockpit-ledger .cf-owner-row-actions{display:flex;gap:5px;align-items:center}
0350 |.cf-owner-cockpit-ledger .cf-owner-row-actions button{padding:6px 9px;font-size:11px;border-radius:8px}
0351 |.cf-owner-cockpit-pager{display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap;margin-top:10px}
0352 |.cf-owner-cockpit-pager .hint{margin-inline:4px}
0353 |.cf-owner-cockpit-variance-kpis{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin:10px 0}
0354 |.cf-owner-cockpit-variance-kpis .stat{padding:12px}
0355 |.cf-owner-cockpit-variance-kpis .stat strong{font-size:21px}
0356 |.cf-owner-cockpit-note{padding:11px 13px;border-radius:12px;background:#f8fafc;border:1px solid var(--line);font-size:12px;color:var(--muted);line-height:1.75}
0357 |.cf-owner-cockpit-edit-form{display:grid;gap:12px;text-align:right}
0358 |.cf-owner-cockpit-edit-form .field{min-width:0}
0359 |.cf-owner-cockpit-edit-form input,.cf-owner-cockpit-edit-form select{width:100%;padding:10px 12px;border:1px solid var(--line);border-radius:10px;background:#fff}
0360 |@media(max-width:1100px){.cf-owner-cockpit-filters{grid-template-columns:repeat(2,minmax(0,1fr))}.cf-owner-cockpit-kpis,.cf-owner-cockpit-variance-kpis{grid-template-columns:repeat(2,minmax(0,1fr))}}
0361 |@media(max-width:600px){.cf-owner-cockpit-filters{grid-template-columns:minmax(0,1fr)}.cf-owner-cockpit-kpis,.cf-owner-cockpit-variance-kpis{grid-template-columns:repeat(2,minmax(0,1fr))}.cf-owner-cockpit-kpis .stat strong,.cf-owner-cockpit-variance-kpis .stat strong{font-size:18px}}
0362 |
0363 |.cf-operation-progress{margin-top:16px;padding:14px;border:1px solid var(--line);border-radius:12px;background:#fbfdff}
0364 |.cf-operation-progress .headrow{margin-bottom:9px;align-items:center}
0365 |.cf-operation-progress-track{height:10px;border-radius:999px;background:#e8edf3;overflow:hidden}
0366 |.cf-operation-progress-track>span{display:block;height:100%;border-radius:inherit;background:var(--teal);transition:width .25s ease}
0367 |.cf-operation-progress small{display:block;margin-top:8px;color:var(--muted)}
0368 |.cf-operation-team-stats{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin:14px 0}
0369 |.cf-operation-team-stats .stat{min-width:0}
0370 |@media(max-width:760px){.cf-operation-team-stats{grid-template-columns:repeat(2,minmax(0,1fr))}}
0371 |
0372 |.cf-client-location-manager{max-height:78vh;overflow:auto;text-align:right}
0373 |.cf-client-location-form{padding:14px;border:1px solid var(--line);border-radius:14px;background:#f8fafc;margin:12px 0}
0374 |.cf-client-location-list{margin-top:14px}
0375 |.cf-client-row-actions{display:flex;gap:6px;flex-wrap:wrap}
0376 |</style>
0377 |</head>
0378 |<body>
0379 |<!-- Owner and employee accounts share this login surface; role scope is resolved by the server. Keep copy role-neutral. -->
0380 |<section id="loginView" class="auth">
0381 | <div class="auth-card">
0382 |  <div class="brand"><div class="mark">CF</div><div><h1>CountFlow</h1><p>النظام الأم · إدارة منظومة الجرد المستقلة</p></div></div>
0383 |  <h2 style="margin-top:24px">تسجيل الدخول</h2>
0384 |  <p>إدارة ومتابعة عمليات الجرد وفق الصلاحيات الممنوحة للحساب.</p>
0385 |  <form id="loginForm">
0386 |   <div class="field"><label for="email">البريد الإلكتروني</label><input id="email" type="email" autocomplete="username" placeholder="البريد الإلكتروني" required></div>
0387 |   <div class="field"><label for="password">كلمة المرور</label><input id="password" type="password" autocomplete="current-password" required></div>
0388 |   <button class="primary" id="loginBtn" type="submit">تسجيل الدخول</button>\n
0389 |  </form>
0390 |  <div id="loginError" class="hint" role="alert" aria-live="assertive" style="color:var(--red);margin-top:10px"></div>
0391 | </div>
0392 |</section>
0393 |<!-- UX simplification policy: routine onboarding/explanatory paragraphs are intentionally omitted from the rendered interface. Keep field labels, validation, live status, operational safety warnings, access boundaries, and accessibility text. Detailed behavior is retained in engineering reports and source comments. -->
0394 |<div id="appView" class="hidden">
0395 | <div class="wrap">
0396 |  <header class="top">
0397 |   <div class="brand"><div class="mark">CF</div><div><h1>CountFlow · النظام الأم</h1><p>إدارة مهام الجرد والبيانات المرجعية وفرق العمل</p></div></div>
0398 |   <div class="top-actions"><span id="identity" class="statusline"></span><button id="refreshBtn" class="soft">تحديث البيانات</button><button id="logoutBtn" class="dark">خروج</button></div>
0399 |  </header>
0400 |  <div class="layout">
0401 |   <aside class="side" aria-label="التنقل الرئيسي"><button id="sideToggle" type="button" aria-expanded="true">طي القائمة الجانبية ◂</button>
0402 |    <div class="nav-group" aria-label="نظرة عامة">
0403 |     <div class="nav-group-title">نظرة عامة</div>
0404 |     <button class="nav active" data-tab="overview" data-short="نظ" data-icon="gauge-high" type="button">نظرة عامة</button>
0405 |     <div class="nav-subnav" aria-label="حوكمة المنصة">
0406 |      <button class="nav-sub" data-subtab="audit" data-short="تد" title="سجل التدقيق" aria-label="سجل التدقيق" data-owner-only type="button">سجل التدقيق</button>
0407 |      <button class="nav-sub" data-subtab="license" data-short="تر" title="إدارة التراخيص" aria-label="إدارة التراخيص" data-owner-only type="button">إدارة التراخيص</button>
0408 |     </div>
0409 |    </div>
0410 |    <div class="nav-group" aria-label="العملاء">
0411 |     <div class="nav-group-title">العملاء</div>
0412 |     <button class="nav" data-tab="clients" data-short="عم" data-icon="building" data-owner-only type="button">دليل العملاء</button>
0413 |     <div class="nav-subnav" aria-label="إدارة المواقع">
0414 |     </div>
0415 |    </div>
0416 |    <div class="nav-group" aria-label="إدارة العمليات">
0417 |     <div class="nav-group-title">إدارة العمليات</div>
0418 |     <button class="nav" data-tab="operations" data-short="عم" data-icon="clipboard-list" type="button">إدارة العمليات</button>
0419 |    </div>
0420 |    <div class="nav-group" aria-label="الأصناف">
0421 |     <div class="nav-group-title">الأصناف</div>
0422 |     <button class="nav" data-tab="products" data-short="صن" data-icon="boxes-stacked" type="button">الأصناف</button>
0423 |    </div>
0424 |    <div class="nav-group" aria-label="الأدوار والصلاحيات">
0425 |     <div class="nav-group-title">الأدوار والصلاحيات</div>
0426 |     <button id="rolesNav" class="nav hidden" data-tab="roles" data-role-management data-short="أد" data-icon="user-shield" type="button">الأدوار والصلاحيات</button>
0427 |    </div>
0428 |    <div class="nav-group" aria-label="المستخدمون">
0429 |     <div class="nav-group-title">إدارة المستخدمين</div>
0430 |     <button class="nav" data-tab="members" data-short="م" data-icon="users" type="button">المستخدمون</button>
0431 |    </div>
0432 |    <div style="border-top:1px solid var(--line);margin-top:10px;padding-top:12px">
0433 |     <div class="field"><label for="projectPicker">مساحة بيانات العميل</label><select id="projectPicker"></select></div>
0434 |     
0435 |     <a id="supervisorAppLink" class="link" href="./Countflow-supervisor.html">فتح تطبيق المشرف ←</a><br><a id="counterAppLink" class="link" href="./countflow.html">فتح تطبيق العد ←</a><br><a id="monitoringAppLink" class="link" href="./countflow-control.html">فتح شاشة المراقبة ←</a>
0436 |    </div>
0437 |   </aside>
0438 |   <main class="content">
0439 |    
0440 |    <section id="tab-overview" class="section active cf-overview">
0441 |     <div class="cf-overview-hero">
0442 |      <div class="cf-overview-brand">
0443 |       <span class="cf-overview-eyebrow"><i class="fa-solid fa-chart-line" aria-hidden="true"></i> لوحة التحكم</span>
0444 |       <h2 id="welcomeTitle">نظرة عامة على المنصة</h2>
0445 |       <p>مؤشرات CountFlow لجميع العملاء وملفات التكليف ضمن نطاق صلاحياتك، مع إمكانية تحليل التفاصيل حسب العميل والحالة والتاريخ.</p>
0446 |       <div class="cf-overview-meta">
0447 |        <span class="cf-overview-live"><i class="cf-live-dot" aria-hidden="true"></i><span id="overviewConnectionState">جارٍ تحديث البيانات</span></span>
0448 |        <span id="overviewLastUpdated">آخر تحديث —</span>
0449 |       </div>
0450 |      </div>
0451 |      <div class="cf-overview-hero-actions">
0452 |       <button id="overviewNewOperation" data-operation-manage class="cf-overview-hero-button" type="button"><i class="fa-solid fa-plus" aria-hidden="true"></i> إنشاء مهمة جرد</button>
0453 |       <button id="overviewRefresh" class="cf-overview-hero-refresh" type="button" aria-label="تحديث المؤشرات" title="تحديث المؤشرات"><i class="fa-solid fa-rotate" aria-hidden="true"></i><span>تحديث</span></button>
0454 |      </div>
0455 |     </div>
0456 |
0457 |     <div class="cf-overview-filter-panel">
0458 |      <div class="cf-overview-primary-filter">
0459 |       <div class="field">
0460 |        <label for="overviewProjectFilter">تصفية التحليل حسب مساحة العميل</label>
0461 |        <select id="overviewProjectFilter"><option value="">جميع العملاء وملفات التكليف</option></select>
0462 |       </div>
0463 |       <button id="overviewReset" class="cf-overview-reset" type="button"><i class="fa-solid fa-filter-circle-xmark" aria-hidden="true"></i> مسح التصفية</button>
0464 |      </div>
0465 |      
0466 |      <details class="cf-overview-advanced" id="overviewAdvancedFilters">
0467 |       <summary><i class="fa-solid fa-sliders" aria-hidden="true"></i> تصفية متقدمة <span>اختياري</span></summary>
0468 |       <div class="cf-overview-advanced-fields">
0469 |        <div class="field"><label for="overviewStatusFilter">حالة المهمة</label><select id="overviewStatusFilter"><option value="">جميع الحالات</option><option value="planned">مخططة</option><option value="active">قيد التنفيذ</option><option value="paused">متوقفة مؤقتاً</option><option value="review">قيد المراجعة</option><option value="completed">مكتملة</option><option value="cancelled">ملغاة</option></select></div>
0470 |        <div class="field"><label for="overviewFrom">من تاريخ البداية</label><input id="overviewFrom" type="date"></div>
0471 |        <div class="field"><label for="overviewTo">إلى تاريخ البداية</label><input id="overviewTo" type="date"></div>
0472 |       </div>
0473 |      </details>
0474 |     </div>
0475 |
0476 |     <div class="cf-overview-section-heading"><div><h3>مؤشرات المنصة</h3><p class="hint">جميع العملاء وملفات التكليف المتاحة ضمن صلاحيات حسابك</p></div><span class="cf-overview-unit">نطاق النظام</span></div>
0477 |     <div class="cf-overview-kpis">
0478 |      <article class="cf-overview-kpi tone-blue"><div class="cf-kpi-top"><span>إجمالي المهام</span><i class="fa-solid fa-clipboard-list" aria-hidden="true"></i></div><strong id="overviewTotalOperations">0</strong></article>
0479 |      <article class="cf-overview-kpi tone-green"><div class="cf-kpi-top"><span>قيد التنفيذ</span><i class="fa-solid fa-play-circle" aria-hidden="true"></i></div><strong id="overviewActiveOperations">0</strong></article>
0480 |      <article class="cf-overview-kpi tone-violet"><div class="cf-kpi-top"><span>أحداث العد</span><i class="fa-solid fa-barcode" aria-hidden="true"></i></div><strong id="overviewEntryEvents">0</strong></article>
0481 |      <article class="cf-overview-kpi tone-teal"><div class="cf-kpi-top"><span>تغطية الأصناف</span><i class="fa-solid fa-bullseye" aria-hidden="true"></i></div><strong id="overviewCoverage">—</strong><small id="overviewCoverageCaption">نسبة الأصناف التي سُجل لها عدّ</small></article>
0482 |      <article class="cf-overview-kpi tone-blue"><div class="cf-kpi-top"><span>مهام هذا الشهر</span><i class="fa-solid fa-calendar-check" aria-hidden="true"></i></div><strong id="overviewOperationsThisMonth">0</strong><small>تاريخ الإنشاء حسب توقيت القاهرة</small></article>
0483 |      <article class="cf-overview-kpi tone-green"><div class="cf-kpi-top"><span>فرق نشطة</span><i class="fa-solid fa-people-group" aria-hidden="true"></i></div><strong id="overviewActiveTeams">0</strong></article>
0484 |      <article class="cf-overview-kpi tone-violet"><div class="cf-kpi-top"><span>أفراد الفرق النشطة</span><i class="fa-solid fa-users" aria-hidden="true"></i></div><strong id="overviewActiveTeamPeople">0</strong></article>
0485 |     </div>
0486 |
0487 |     <div class="cf-overview-analytics-grid">
0488 |      <section class="panel cf-overview-chart-panel">
0489 |       <div class="cf-overview-panel-heading"><div><h3>تحليل حالة المهام حسب التصفية</h3></div><span class="cf-overview-panel-icon"><i class="fa-solid fa-chart-pie" aria-hidden="true"></i></span></div>
0490 |       <div id="overviewStatusChart" class="cf-overview-status-chart" aria-live="polite"><div class="empty">جارٍ تحميل البيانات…</div></div>
0491 |      </section>
0492 |      <section class="panel cf-overview-chart-panel">
0493 |       <div class="cf-overview-panel-heading"><div><h3>آخر نشاط ضمن التصفية</h3></div><span class="cf-overview-panel-icon"><i class="fa-solid fa-wave-square" aria-hidden="true"></i></span></div>
0494 |       <div id="overviewRecentActivity" class="cf-overview-activity-list" aria-live="polite"><div class="empty">جارٍ تحميل النشاط…</div></div>
0495 |      </section>
0496 |     </div>
0497 |
0498 |     <details class="cf-overview-more" id="overviewMoreDetails">
0499 |      <summary><i class="fa-solid fa-chart-column" aria-hidden="true"></i> عرض تفاصيل إضافية</summary>
0500 |      <div class="cf-overview-more-content">
0501 |       <div class="cf-overview-section-heading"><div><h3>مؤشرات إضافية للمنصة</h3></div></div>
0502 |       <div class="cf-overview-secondary-kpis">
0503 |        <article><span class="cf-secondary-icon"><i class="fa-solid fa-check-double" aria-hidden="true"></i></span><div><small>عمليات مكتملة</small><strong id="overviewCompletedTotal">0</strong></div></article>
0504 |        <article><span class="cf-secondary-icon"><i class="fa-solid fa-users-gear" aria-hidden="true"></i></span><div><small>إسنادات نشطة</small><strong id="overviewAssignmentsTotal">0</strong></div></article>
0505 |        <article><span class="cf-secondary-icon"><i class="fa-solid fa-location-dot" aria-hidden="true"></i></span><div><small>تغطية المواقع</small><strong id="overviewLocationCoverage">—</strong></div></article>
0506 |        <article><span class="cf-secondary-icon"><i class="fa-solid fa-user-check" aria-hidden="true"></i></span><div><small>أفراد مسندون لعمليات نشطة</small><strong id="overviewAssignedPeople">0</strong></div></article>
0507 |        <article><span class="cf-secondary-icon"><i class="fa-solid fa-clock" aria-hidden="true"></i></span><div><small>آخر نشاط عدّ</small><strong id="overviewLastActivity">—</strong></div></article>
0508 |       </div>
0509 |
0510 |       <div class="cf-overview-section-heading cf-overview-project-heading"><div><h3>تفاصيل مساحة العمل النشطة</h3></div></div>
0511 |       <div class="cf-overview-project-kpis">
0512 |        <article><small>ملفات التكليف ضمن نطاقك</small><strong id="kProjects">0</strong></article>
0513 |        <article><small>أصناف مساحة العمل النشطة</small><strong id="kProducts">0</strong></article>
0514 |        <article><small>أعضاء مساحة العمل النشطة</small><strong id="kMembers">0</strong></article>
0515 |        <article><small>مهام مساحة العمل النشطة</small><strong id="kSessions">0</strong></article>
0516 |       </div>
0517 |
0518 |       <section class="panel cf-overview-performance-panel">
0519 |        <div class="cf-overview-panel-heading"><div><h3>أداء المهام وتغطية الأصناف حسب التصفية</h3></div><span class="cf-overview-panel-icon"><i class="fa-solid fa-chart-column" aria-hidden="true"></i></span></div>
0520 |        <div id="overviewPerformanceChart" class="cf-overview-performance-table" aria-live="polite"><div class="empty">جارٍ تحميل بيانات الأداء…</div></div>
0521 |       </section>
0522 |
0523 |       <div class="cf-overview-project-details">
0524 |        <section class="panel"><div class="cf-overview-panel-heading"><div><h3>ملخص مساحة العمل النشطة</h3></div></div><div id="projectSummary" class="empty">اختر ملف تكليف لعرض ملخصه.</div></section>
0525 |        <section class="panel"><div class="cf-overview-panel-heading"><div><h3>آخر المهام في مساحة العمل النشطة</h3></div></div><div id="recentSessions" class="empty">لا توجد جلسات بعد.</div></section>
0526 |       </div>
0527 |
0528 |       <section class="panel cf-overview-quicklinks">
0529 |        <div class="cf-overview-panel-heading"><div><h3>التطبيقات المرتبطة</h3></div></div>
0530 |        <div class="cf-overview-links">
0531 |         <a class="link" href="./Countflow-supervisor.html"><i class="fa-solid fa-people-group" aria-hidden="true"></i> المشرف</a>
0532 |         <a class="link" href="./countflow.html"><i class="fa-solid fa-barcode" aria-hidden="true"></i> العد الميداني</a>
0533 |         <a class="link" href="./countflow-control.html"><i class="fa-solid fa-tower-broadcast" aria-hidden="true"></i> المراقبة والمراجعة</a>
0534 |        </div>
0535 |       </section>
0536 |      </div>
0537 |     </details>
0538 |    </section>
0539 |<section id="tab-clients" class="section" data-owner-only>
0540 | <div class="headrow">
0541 |  <div><h2>دليل العملاء</h2></div>
0542 |  <div class="actions">
0543 |   <button id="clientRefresh" class="soft" type="button"><i class="fa-solid fa-rotate" aria-hidden="true"></i> تحديث</button>
0544 |   <button id="clientAdd" class="primary" type="button"><i class="fa-solid fa-plus" aria-hidden="true"></i> عميل جديد</button>
0545 |  </div>
0546 | </div>
0547 | <div class="cf-client-summary" aria-label="ملخص دليل العملاء">
0548 |  <article><small>إجمالي العملاء</small><strong id="clientSummaryTotal">0</strong><span>جميع الحالات</span></article>
0549 |  <article><small>عملاء نشطون</small><strong id="clientSummaryActive">0</strong><span>متاحون للتكليفات الجديدة</span></article>
0550 |  <article><small>موقوفون</small><strong id="clientSummarySuspended">0</strong><span>محفوظون دون حذف</span></article>
0551 |  <article><small>مديرو عملاء نشطون</small><strong id="clientSummaryManagers">0</strong><span>حسابات إدارية مرتبطة</span></article>
0552 | </div>
0553 | <div class="panel cf-client-directory">
0554 |  <div class="cf-client-toolbar">
0555 |   <div class="field"><label for="clientSearch">البحث الذكي</label><input id="clientSearch" type="search" inputmode="search" autocomplete="off" maxlength="80" placeholder="اسم العميل، الكود، النشاط، الهاتف، البريد أو اسم المدير…"></div>
0556 |   <div class="field"><label for="clientStatusFilter">حالة العميل</label><select id="clientStatusFilter"><option value="all">كل الحالات</option><option value="active">نشط</option><option value="suspended">موقوف</option><option value="archived">مؤرشف</option></select></div>
0557 |   <div class="cf-client-filter-actions"><button id="clientClearFilters" class="soft" type="button">مسح البحث والمرشحات</button></div>
0558 |  </div>
0559 |  <div class="cf-client-list-meta"><span id="clientResultCount" class="hint" aria-live="polite">جار تحميل دليل العملاء…</span></div>
0560 |  <div id="clientList" class="tablewrap" aria-live="polite" aria-busy="false"></div>
0561 |  <div id="clientPagination" class="cf-client-pagination"></div>
0562 | </div>
0563 |</section>
0564 |<section id="tab-projects" class="section hidden" aria-hidden="true"><div class="headrow"><div><h2>ملفات التكليف ومشاريع العملاء</h2></div></div>
0565 |     <div class="split"><div class="panel"><h3>إنشاء ملف تكليف والعملية الأولى</h3><form id="projectForm">
0566 |      <div class="field" data-owner-only><label for="projectClient">العميل</label><select id="projectClient" required><option value="">اختر العميل</option></select></div>
0567 |      <div class="fields">
0568 |       <div class="field"><label for="projectName">اسم المشروع</label><input id="projectName" required maxlength="160"></div><div class="field"><label for="projectCode">كود المشروع</label><input id="projectCode" required maxlength="40" pattern="[A-Za-z0-9_-]{2,40}"></div>
0569 |       <div class="field"><label for="operationName">اسم العملية</label><input id="operationName" required maxlength="160"></div><div class="field"><label for="operationCode">كود العملية</label><input id="operationCode" maxlength="40" pattern="[A-Za-z0-9_-]{2,40}"></div>
0570 |       <div class="field"><label for="operationType">نوع العملية</label><select id="operationType"><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي / مفاجئ</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق ومراجعة</option><option value="other">أخرى</option></select></div>
0571 |       <div class="field"><label for="branchName">الفرع / الموقع الرئيسي</label><input id="branchName" required maxlength="120"></div><div class="field"><label for="branchCode">كود الفرع</label><input id="branchCode" required maxlength="40"></div>
0572 |       <div class="field"><label for="operationStart">بداية التنفيذ</label><input id="operationStart" type="datetime-local"></div><div class="field"><label for="operationEnd">نهاية التنفيذ</label><input id="operationEnd" type="datetime-local"></div>
0573 |       <div class="field"><label for="operationTimezone">المنطقة الزمنية</label><select id="operationTimezone"><option value="Africa/Cairo">القاهرة</option><option value="Asia/Riyadh">الرياض</option><option value="Asia/Dubai">دبي</option><option value="UTC">UTC</option></select></div>
0574 |       <div class="field"><label for="operationPriority">الأولوية</label><select id="operationPriority"><option value="1">حرجة</option><option value="2">عالية</option><option value="3" selected>عادية</option><option value="4">منخفضة</option><option value="5">لاحقاً</option></select></div>
0575 |       <div class="field"><label for="operationMode">طريقة العد</label><select id="operationMode"><option value="barcode">باركود</option><option value="mixed" selected>مختلط</option><option value="manual">يدوي</option></select></div>
0576 |       <div class="field"><label for="operationInstructions">تعليمات الفريق</label><input id="operationInstructions" maxlength="2000"></div>
0577 |      </div>
0578 |      <div class="cf-grid-2"><label><input id="showExpectedQuantity" type="checkbox"> إظهار الرصيد الدفتري</label><label><input id="captureImages" type="checkbox" checked> السماح بالصور</label><label><input id="requireImages" type="checkbox"> إلزام الصور</label><label><input id="allowUnknownProducts" type="checkbox"> قبول الأصناف غير المعروفة</label></div>
0579 |      <div class="actions"><button class="primary">إنشاء ملف التكليف والعملية الأولى</button></div><p class="hint">إنشاء العملية لا يسجل كميات ولا ينشئ حركة مخزون.</p>
0580 |     </form></div><div class="panel"><h3>ملفات التكليف</h3><div id="projectList" class="empty">جار التحميل…</div></div></div></section>
0581 |    <section id="tab-products" class="section"><div class="headrow"><div><h2>دليل الأصناف</h2></div></div><div id="itemsListWorkspace"><div class="panel cf-catalog-toolbar">
0582 | <div class="cf-catalog-primary-actions"><div><b>إدارة الأصناف</b></div>
0583 | <div class="actions"><button id="catalogImportOpen" type="button" class="primary">استيراد</button><button id="catalogAddProduct" class="soft" type="button">إضافة صنف</button></div></div>
0584 | <div class="cf-catalog-search-row">
0585 |  <div class="field full"><label for="catalogSearch">بحث بالاسم أو كود الصنف أو الباركود</label><input id="catalogSearch" type="search" autocomplete="off" maxlength="100" placeholder="اكتب اسم الصنف أو كوده أو امسح الباركود…"></div>
0586 | </div>
0587 | <details id="catalogWorkspaceSelector" class="cf-catalog-tools cf-catalog-search-manager" style="margin-top:8px">
0588 |  <summary><span>إدارة البحث والتصفية<small id="catalogFilterSummary" aria-live="polite">كل الأصناف · بيانات المؤسسة المحددة · الأصناف النشطة</small></span></summary>
0589 |  <div class="cf-catalog-tools-content cf-catalog-search-row">
0590 |   <div class="field"><label for="catalogClientScope">المؤسسة</label><select id="catalogClientScope"><option value="">بدون تحديد مؤسسة</option></select></div>
0591 |   <div class="field"><label for="catalogMode">عرض الأصناف</label><select id="catalogMode"><option value="global">كل الأصناف</option><option value="project">أصناف التكليف الحالي</option></select></div>
0592 |   <div class="field"><label for="catalogCategoryFilter">التصنيف</label><input id="catalogCategoryFilter" placeholder="كل التصنيفات"></div>
0593 |   <div class="field"><label for="catalogStatusFilter">الحالة</label><select id="catalogStatusFilter"><option value="active">النشطة</option><option value="all">الكل</option><option value="inactive">الموقوفة</option></select></div>
0594 |  </div>
0595 | </details>
0596 | <div class="row cf-catalog-actions"><span id="catalogResultCount" class="hint grow" aria-live="polite">جار تحميل الأصناف…</span><button id="catalogResetFilters" class="soft" type="button">إعادة ضبط</button><button id="catalogRefresh" class="soft" type="button">تحديث</button></div>
0597 |</div><div class="panel"><div id="itemsTable" class="tablewrap"><div class="empty">جار تحميل الأصناف…</div></div><div id="itemsPagination" class="row" style="justify-content:space-between;margin-top:12px"></div></div><div id="catalogGlobalView"></div><!-- ENGINEERING INVARIANT: project catalog products are durable master records. Closing a count session must never delete them; each count session remains a separate operation over the retained project catalog. -->
0598 |<div id="projectProductsView" class="hidden"><div id="projectProductScopeNotice" class="empty hidden" role="status">اختر ملف تكليف من المحدد أعلى النظام لعرض أصنافه واستيرادها أو تحريرها.</div><div id="projectProductsContent">
0599 |     <div class="headrow"><div><p class="hint">أصناف ملف التكليف المحدد.</p></div><div class="actions"><span class="pill" id="productCount">0 صنف</span><button id="projectCatalogExport" type="button" class="soft">تصدير CSV</button></div></div>
0600 |     
```

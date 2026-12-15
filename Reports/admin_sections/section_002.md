# Lines 250-498 (Total 249)
250: .cf-catalog-view-heading h3{margin:0}
251: .cf-catalog-list-tools{display:flex;align-items:center;justify-content:space-between;gap:10px;flex-wrap:wrap;margin-bottom:10px}
252: .cf-catalog-list-tools .toolbar{margin:0;flex:1}
253: .cf-catalog-table{min-width:820px}
254: .cf-catalog-table tbody tr{transition:background .15s ease}
255: .cf-catalog-table tbody tr:hover{background:#f8fbff}
256: .cf-catalog-sort{padding:4px 0;background:transparent;color:inherit;font-size:inherit}
257: .cf-catalog-sort:hover{transform:none;color:#2563eb}
258: .cf-catalog-image-button{display:inline-grid;place-items:center;padding:0;width:48px;height:48px;border:1px solid #e2e8f0;border-radius:12px;background:#f8fafc;overflow:hidden;cursor:zoom-in}
259: .cf-catalog-image-button:hover{transform:none;border-color:#93c5fd}
260: .cf-catalog-thumb{display:block;width:48px;height:48px;object-fit:cover}
261: .cf-catalog-image-empty{width:48px;height:48px;display:grid;place-items:center;border:1px dashed #cbd5e1;border-radius:12px;background:#f8fafc;color:#94a3b8;font-size:17px}
262: .cf-catalog-editor-preview{min-height:92px}
263: .cf-catalog-editor-preview img{width:104px;height:104px;object-fit:contain;background:#fff}
264: .cf-catalog-export-note{font-size:11px;color:var(--muted)}
265: #projectProductWorkspace:not(.cf-catalog-editor-open){grid-template-columns:minmax(0,1fr)}
266: .split:has(>#projectProductEditorPanel.hidden){grid-template-columns:minmax(0,1fr)}
267: 
268: @media(max-width:760px){.cf-catalog-tools>summary{align-items:flex-start;padding:12px}.cf-catalog-tools-content{padding:0 8px 8px}.cf-catalog-table{min-width:760px}.cf-catalog-list-tools{align-items:stretch}.cf-catalog-list-tools .toolbar{min-width:100%}.cf-catalog-view-heading{align-items:flex-start}}
269: 
270: .cf-catalog-tabs{display:flex;gap:8px;flex-wrap:wrap;margin:0 0 12px;padding:6px;background:#f1f5f9;border:1px solid var(--line);border-radius:14px}
271: .cf-catalog-tab{flex:1 1 145px;background:#fff;color:var(--muted);border:1px solid var(--line);padding:10px 12px}
272: .cf-catalog-tab[aria-selected="true"]{background:var(--navy);color:#fff;border-color:var(--navy)}
273: .cf-catalog-tab:focus-visible{outline:3px solid #93c5fd;outline-offset:2px}
274: .cf-catalog-image-panel{margin-top:12px}
275: .cf-catalog-barcode-field{padding:14px;border:1px solid var(--line);border-radius:14px;background:linear-gradient(180deg,#fff,#f8fafc)}
276: .cf-catalog-barcode-entry{display:grid;grid-template-columns:minmax(0,1fr) auto;gap:8px;align-items:center}
277: .cf-catalog-barcode-entry input{min-width:0;width:100%;padding:12px 13px;border:1px solid var(--line);border-radius:10px;background:#fff;font-variant-numeric:tabular-nums;letter-spacing:.04em}
278: .cf-catalog-barcode-actions{display:flex;gap:7px;flex-wrap:wrap}
279: .cf-catalog-barcode-actions button{min-height:42px;white-space:nowrap}.cf-catalog-barcode-actions .cf-camera-icon-button{display:grid;place-items:center;width:44px;min-width:44px;height:44px;padding:0;font-size:18px}
280: .cf-catalog-barcode-actions button:disabled{opacity:.5;cursor:not-allowed}
281: .cf-catalog-barcode-status{display:flex;align-items:flex-start;gap:8px;margin-top:10px;padding:10px 12px;border:1px solid var(--line);border-radius:10px;background:#f8fafc;color:var(--muted);font-size:12px;line-height:1.7}.cf-catalog-barcode-status:empty{display:none}
282: .cf-catalog-barcode-status[data-state="restricted"]{border-color:#fed7aa;background:#fff7ed;color:#9a3412}
283: .cf-catalog-barcode-status[data-state="valid"]{border-color:#bbf7d0;background:#f0fdf4;color:#166534}
284: .cf-catalog-barcode-status[data-state="internal"]{border-color:#bfdbfe;background:#eff6ff;color:#1d4ed8}
285: .cf-catalog-barcode-status[data-state="invalid"]{border-color:#fecaca;background:#fef2f2;color:#b91c1c}
286: @media(max-width:600px){.cf-catalog-tabs{display:grid;grid-template-columns:1fr}.cf-catalog-tab{width:100%;text-align:center}.cf-catalog-barcode-entry{grid-template-columns:1fr}.cf-catalog-barcode-actions{display:grid;grid-template-columns:1fr 1fr}.cf-catalog-barcode-actions button{width:100%}}
287: 
288: /* Enterprise team management — responsive and keyboard-accessible */
289: .cf-team-kpis,.cf-team-detail-grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px;margin:14px 0 18px}
290: .cf-team-kpis .stat,.cf-team-detail-grid article{min-width:0;border:1px solid var(--line);border-radius:14px;padding:14px;background:var(--panel)}
291: .cf-team-kpis .stat strong,.cf-team-detail-grid strong{display:block;font-size:clamp(22px,3vw,30px);line-height:1.2;margin-top:8px}
292: .cf-team-detail-grid article small{display:block;color:var(--muted)}
293: .cf-team-select{min-height:112px;width:100%;padding:10px;border:1px solid var(--line);border-radius:10px;background:var(--panel);font:inherit}
294: .cf-team-table-actions{display:flex;flex-wrap:wrap;gap:6px}
295: .cf-team-table-actions button{white-space:nowrap}
296: .cf-team-roster-role{min-width:120px}
297: @media(max-width:900px){.cf-team-kpis,.cf-team-detail-grid{grid-template-columns:repeat(2,minmax(0,1fr))}}
298: @media(max-width:560px){.cf-team-kpis,.cf-team-detail-grid{grid-template-columns:1fr 1fr}.cf-team-table-actions button{font-size:12px;padding:7px}}
299: .cf-operation-detail-group,.cf-operation-assignment{border:1px solid var(--line);border-radius:14px;background:var(--panel);padding:14px;margin:14px 0}
300: .cf-operation-extra{border:1px solid var(--line);border-radius:14px;background:var(--panel);padding:12px 14px;margin:12px 0}
301: .cf-operation-extra>summary{cursor:pointer;font-weight:700;color:var(--navy);padding:4px 2px}
302: .cf-operation-extra[open]>summary{margin-bottom:12px}
303: .cf-operation-detail-group>summary,.cf-operation-assignment>summary,.cf-operation-advanced>summary{cursor:pointer;font-weight:700;color:var(--navy);padding:4px 2px}
304: .cf-operation-detail-group[open]>summary,.cf-operation-assignment[open]>summary{margin-bottom:14px}
305: .cf-operation-assignment{margin:12px 0}
306: .cf-operation-filters .cf-operation-primary-filters{grid-template-columns:minmax(0,2fr) minmax(180px,1fr);align-items:end}
307: .cf-operation-advanced{margin-top:12px;border-top:1px solid var(--line);padding-top:10px}
308: .cf-operation-advanced .fields{margin-top:12px}
309: #operationDetailClose{margin-inline-start:auto}
310: @media(max-width:650px){.cf-operation-filters .cf-operation-primary-filters{grid-template-columns:1fr}}
311: #itemsTable tbody tr[data-open-project-product]{cursor:pointer}
312: #itemsTable tbody tr[data-open-project-product]:hover{background:rgba(37,99,235,.045)}
313: #itemsTable tbody tr[data-open-project-product]:focus-visible{outline:2px solid var(--teal);outline-offset:-2px}
314: 
315: .cf-catalog-search-manager>summary{align-items:flex-start}
316: .cf-catalog-search-manager>summary>span{display:grid;gap:3px;min-width:0}
317: .cf-catalog-search-manager>summary #catalogFilterSummary{font-size:11px;line-height:1.55;font-weight:500;color:var(--muted);overflow-wrap:anywhere}
318: .cf-catalog-search-manager .cf-catalog-search-row{grid-template-columns:repeat(4,minmax(0,1fr));gap:12px;align-items:start}
319: .cf-catalog-search-manager .field label{font-size:12px}
320: .cf-catalog-search-manager .field>small{display:block;line-height:1.55}
321: .cf-catalog-search-manager #catalogClientScope:disabled{background:#f8fafc;color:#64748b;cursor:not-allowed}
322: @media(max-width:900px){.cf-catalog-search-manager .cf-catalog-search-row{grid-template-columns:repeat(2,minmax(0,1fr))}}
323: @media(max-width:540px){.cf-catalog-search-manager .cf-catalog-search-row{grid-template-columns:minmax(0,1fr)}}
324: 
325: /* Five constitutional domains with contextual secondary destinations. */
326: .nav-subnav{display:grid;gap:3px;padding:2px 6px 5px}
327: .nav-sub{width:100%;display:flex;align-items:center;justify-content:flex-start;gap:8px;min-height:34px;padding:7px 10px;margin:0;border-radius:9px;background:transparent;color:var(--muted);font-size:11px;font-weight:700;text-align:right}
328: .nav-sub:hover{background:#f8fafc;color:var(--ink)}
329: .nav-sub.active{background:#f1f5f9;color:var(--teal);box-shadow:inset -2px 0 0 var(--teal)}
330: .nav-sub.has-icon{justify-content:flex-start}
331: .nav-sub .cf-button-icon{display:none}
332: .layout.cf-sidebar-collapsed .side .nav-subnav{display:grid;gap:2px;padding:3px 0 6px}
333: .layout.cf-sidebar-collapsed .side .nav-sub{font-size:0;justify-content:center;padding:6px 0;min-height:30px}
334: .layout.cf-sidebar-collapsed .side .nav-sub::after{content:attr(data-short);font-size:11px;font-weight:850;color:var(--muted)}
335: .layout.cf-sidebar-collapsed .side .nav-sub.active::after{color:var(--teal)}
336: @media(max-width:680px){.nav-subnav{display:flex;align-items:center;gap:4px;flex-wrap:wrap;padding:0 4px 5px}.nav-sub{width:auto;min-height:30px;padding:5px 7px;font-size:10px;white-space:nowrap}}
337: 
338: 
339: .cf-owner-cockpit-kpis{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin-bottom:14px}
340: .cf-owner-cockpit-kpis .stat{min-width:0;padding:14px}
341: .cf-owner-cockpit-kpis .stat strong{font-size:23px;overflow-wrap:anywhere}
342: .cf-owner-cockpit-filters{display:grid;grid-template-columns:minmax(160px,1fr) minmax(180px,1.2fr) minmax(180px,1.4fr) auto auto;gap:9px;align-items:end}
343: .cf-owner-cockpit-filters .field input,.cf-owner-cockpit-filters .field select{min-width:0}
344: .cf-owner-cockpit-ledger table{min-width:1250px}
345: .cf-owner-cockpit-ledger td{vertical-align:middle}
346: .cf-owner-cockpit-ledger .cf-owner-entry-id{font:11px ui-monospace,monospace;direction:ltr;display:inline-block;max-width:116px;overflow:hidden;text-overflow:ellipsis;vertical-align:bottom}
347: .cf-owner-cockpit-ledger .cf-owner-entry-main{font-weight:850;white-space:normal;min-width:140px;max-width:220px}
348: .cf-owner-cockpit-ledger .cf-owner-entry-sub{display:block;color:var(--muted);font-size:11px;white-space:normal;max-width:220px}
349: .cf-owner-cockpit-ledger .cf-owner-row-actions{display:flex;gap:5px;align-items:center}
350: .cf-owner-cockpit-ledger .cf-owner-row-actions button{padding:6px 9px;font-size:11px;border-radius:8px}
351: .cf-owner-cockpit-pager{display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap;margin-top:10px}
352: .cf-owner-cockpit-pager .hint{margin-inline:4px}
353: .cf-owner-cockpit-variance-kpis{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin:10px 0}
354: .cf-owner-cockpit-variance-kpis .stat{padding:12px}
355: .cf-owner-cockpit-variance-kpis .stat strong{font-size:21px}
356: .cf-owner-cockpit-note{padding:11px 13px;border-radius:12px;background:#f8fafc;border:1px solid var(--line);font-size:12px;color:var(--muted);line-height:1.75}
357: .cf-owner-cockpit-edit-form{display:grid;gap:12px;text-align:right}
358: .cf-owner-cockpit-edit-form .field{min-width:0}
359: .cf-owner-cockpit-edit-form input,.cf-owner-cockpit-edit-form select{width:100%;padding:10px 12px;border:1px solid var(--line);border-radius:10px;background:#fff}
360: @media(max-width:1100px){.cf-owner-cockpit-filters{grid-template-columns:repeat(2,minmax(0,1fr))}.cf-owner-cockpit-kpis,.cf-owner-cockpit-variance-kpis{grid-template-columns:repeat(2,minmax(0,1fr))}}
361: @media(max-width:600px){.cf-owner-cockpit-filters{grid-template-columns:minmax(0,1fr)}.cf-owner-cockpit-kpis,.cf-owner-cockpit-variance-kpis{grid-template-columns:repeat(2,minmax(0,1fr))}.cf-owner-cockpit-kpis .stat strong,.cf-owner-cockpit-variance-kpis .stat strong{font-size:18px}}
362: 
363: .cf-operation-progress{margin-top:16px;padding:14px;border:1px solid var(--line);border-radius:12px;background:#fbfdff}
364: .cf-operation-progress .headrow{margin-bottom:9px;align-items:center}
365: .cf-operation-progress-track{height:10px;border-radius:999px;background:#e8edf3;overflow:hidden}
366: .cf-operation-progress-track>span{display:block;height:100%;border-radius:inherit;background:var(--teal);transition:width .25s ease}
367: .cf-operation-progress small{display:block;margin-top:8px;color:var(--muted)}
368: .cf-operation-team-stats{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin:14px 0}
369: .cf-operation-team-stats .stat{min-width:0}
370: @media(max-width:760px){.cf-operation-team-stats{grid-template-columns:repeat(2,minmax(0,1fr))}}
371: 
372: .cf-client-location-manager{max-height:78vh;overflow:auto;text-align:right}
373: .cf-client-location-form{padding:14px;border:1px solid var(--line);border-radius:14px;background:#f8fafc;margin:12px 0}
374: .cf-client-location-list{margin-top:14px}
375: .cf-client-row-actions{display:flex;gap:6px;flex-wrap:wrap}
376: </style>
377: </head>
378: <body>
379: <!-- Owner and employee accounts share this login surface; role scope is resolved by the server. Keep copy role-neutral. -->
380: <section id="loginView" class="auth">
381:  <div class="auth-card">
382:   <div class="brand"><div class="mark">CF</div><div><h1>CountFlow</h1><p>النظام الأم · إدارة منظومة الجرد المستقلة</p></div></div>
383:   <h2 style="margin-top:24px">تسجيل الدخول</h2>
384:   <p>إدارة ومتابعة عمليات الجرد وفق الصلاحيات الممنوحة للحساب.</p>
385:   <form id="loginForm">
386:    <div class="field"><label for="email">البريد الإلكتروني</label><input id="email" type="email" autocomplete="username" placeholder="البريد الإلكتروني" required></div>
387:    <div class="field"><label for="password">كلمة المرور</label><input id="password" type="password" autocomplete="current-password" required></div>
388:    <button class="primary" id="loginBtn" type="submit">تسجيل الدخول</button>\n
389:   </form>
390:   <div id="loginError" class="hint" role="alert" aria-live="assertive" style="color:var(--red);margin-top:10px"></div>
391:  </div>
392: </section>
393: <!-- UX simplification policy: routine onboarding/explanatory paragraphs are intentionally omitted from the rendered interface. Keep field labels, validation, live status, operational safety warnings, access boundaries, and accessibility text. Detailed behavior is retained in engineering reports and source comments. -->
394: <div id="appView" class="hidden">
395:  <div class="wrap">
396:   <header class="top">
397:    <div class="brand"><div class="mark">CF</div><div><h1>CountFlow · النظام الأم</h1><p>إدارة مهام الجرد والبيانات المرجعية وفرق العمل</p></div></div>
398:    <div class="top-actions"><span id="identity" class="statusline"></span><button id="refreshBtn" class="soft">تحديث البيانات</button><button id="logoutBtn" class="dark">خروج</button></div>
399:   </header>
400:   <div class="layout">
401:    <aside class="side" aria-label="التنقل الرئيسي"><button id="sideToggle" type="button" aria-expanded="true">طي القائمة الجانبية ◂</button>
402:     <div class="nav-group" aria-label="نظرة عامة">
403:      <div class="nav-group-title">نظرة عامة</div>
404:      <button class="nav active" data-tab="overview" data-short="نظ" data-icon="gauge-high" type="button">نظرة عامة</button>
405:      <div class="nav-subnav" aria-label="حوكمة المنصة">
406:       <button class="nav-sub" data-subtab="audit" data-short="تد" title="سجل التدقيق" aria-label="سجل التدقيق" data-owner-only type="button">سجل التدقيق</button>
407:       <button class="nav-sub" data-subtab="license" data-short="تر" title="إدارة التراخيص" aria-label="إدارة التراخيص" data-owner-only type="button">إدارة التراخيص</button>
408:      </div>
409:     </div>
410:     <div class="nav-group" aria-label="العملاء">
411:      <div class="nav-group-title">العملاء</div>
412:      <button class="nav" data-tab="clients" data-short="عم" data-icon="building" data-owner-only type="button">دليل العملاء</button>
413:      <div class="nav-subnav" aria-label="إدارة المواقع">
414:      </div>
415:     </div>
416:     <div class="nav-group" aria-label="إدارة العمليات">
417:      <div class="nav-group-title">إدارة العمليات</div>
418:      <button class="nav" data-tab="operations" data-short="عم" data-icon="clipboard-list" type="button">إدارة العمليات</button>
419:     </div>
420:     <div class="nav-group" aria-label="الأصناف">
421:      <div class="nav-group-title">الأصناف</div>
422:      <button class="nav" data-tab="products" data-short="صن" data-icon="boxes-stacked" type="button">الأصناف</button>
423:     </div>
424:     <div class="nav-group" aria-label="الأدوار والصلاحيات">
425:      <div class="nav-group-title">الأدوار والصلاحيات</div>
426:      <button id="rolesNav" class="nav hidden" data-tab="roles" data-role-management data-short="أد" data-icon="user-shield" type="button">الأدوار والصلاحيات</button>
427:     </div>
428:     <div class="nav-group" aria-label="المستخدمون">
429:      <div class="nav-group-title">إدارة المستخدمين</div>
430:      <button class="nav" data-tab="members" data-short="م" data-icon="users" type="button">المستخدمون</button>
431:     </div>
432:     <div style="border-top:1px solid var(--line);margin-top:10px;padding-top:12px">
433:      <div class="field"><label for="projectPicker">مساحة بيانات العميل</label><select id="projectPicker"></select></div>
434:      
435:      <a id="supervisorAppLink" class="link" href="./Countflow-supervisor.html">فتح تطبيق المشرف ←</a><br><a id="counterAppLink" class="link" href="./countflow.html">فتح تطبيق العد ←</a><br><a id="monitoringAppLink" class="link" href="./countflow-control.html">فتح شاشة المراقبة ←</a>
436:     </div>
437:    </aside>
438:    <main class="content">
439:     
440:     <section id="tab-overview" class="section active cf-overview">
441:      <div class="cf-overview-hero">
442:       <div class="cf-overview-brand">
443:        <span class="cf-overview-eyebrow"><i class="fa-solid fa-chart-line" aria-hidden="true"></i> لوحة التحكم</span>
444:        <h2 id="welcomeTitle">نظرة عامة على المنصة</h2>
445:        <p>مؤشرات CountFlow لجميع العملاء وملفات التكليف ضمن نطاق صلاحياتك، مع إمكانية تحليل التفاصيل حسب العميل والحالة والتاريخ.</p>
446:        <div class="cf-overview-meta">
447:         <span class="cf-overview-live"><i class="cf-live-dot" aria-hidden="true"></i><span id="overviewConnectionState">جارٍ تحديث البيانات</span></span>
448:         <span id="overviewLastUpdated">آخر تحديث —</span>
449:        </div>
450:       </div>
451:       <div class="cf-overview-hero-actions">
452:        <button id="overviewNewOperation" data-operation-manage class="cf-overview-hero-button" type="button"><i class="fa-solid fa-plus" aria-hidden="true"></i> إنشاء مهمة جرد</button>
453:        <button id="overviewRefresh" class="cf-overview-hero-refresh" type="button" aria-label="تحديث المؤشرات" title="تحديث المؤشرات"><i class="fa-solid fa-rotate" aria-hidden="true"></i><span>تحديث</span></button>
454:       </div>
455:      </div>
456: 
457:      <div class="cf-overview-filter-panel">
458:       <div class="cf-overview-primary-filter">
459:        <div class="field">
460:         <label for="overviewProjectFilter">تصفية التحليل حسب مساحة العميل</label>
461:         <select id="overviewProjectFilter"><option value="">جميع العملاء وملفات التكليف</option></select>
462:        </div>
463:        <button id="overviewReset" class="cf-overview-reset" type="button"><i class="fa-solid fa-filter-circle-xmark" aria-hidden="true"></i> مسح التصفية</button>
464:       </div>
465:       
466:       <details class="cf-overview-advanced" id="overviewAdvancedFilters">
467:        <summary><i class="fa-solid fa-sliders" aria-hidden="true"></i> تصفية متقدمة <span>اختياري</span></summary>
468:        <div class="cf-overview-advanced-fields">
469:         <div class="field"><label for="overviewStatusFilter">حالة المهمة</label><select id="overviewStatusFilter"><option value="">جميع الحالات</option><option value="planned">مخططة</option><option value="active">قيد التنفيذ</option><option value="paused">متوقفة مؤقتاً</option><option value="review">قيد المراجعة</option><option value="completed">مكتملة</option><option value="cancelled">ملغاة</option></select></div>
470:         <div class="field"><label for="overviewFrom">من تاريخ البداية</label><input id="overviewFrom" type="date"></div>
471:         <div class="field"><label for="overviewTo">إلى تاريخ البداية</label><input id="overviewTo" type="date"></div>
472:        </div>
473:       </details>
474:      </div>
475: 
476:      <div class="cf-overview-section-heading"><div><h3>مؤشرات المنصة</h3><p class="hint">جميع العملاء وملفات التكليف المتاحة ضمن صلاحيات حسابك</p></div><span class="cf-overview-unit">نطاق النظام</span></div>
477:      <div class="cf-overview-kpis">
478:       <article class="cf-overview-kpi tone-blue"><div class="cf-kpi-top"><span>إجمالي المهام</span><i class="fa-solid fa-clipboard-list" aria-hidden="true"></i></div><strong id="overviewTotalOperations">0</strong></article>
479:       <article class="cf-overview-kpi tone-green"><div class="cf-kpi-top"><span>قيد التنفيذ</span><i class="fa-solid fa-play-circle" aria-hidden="true"></i></div><strong id="overviewActiveOperations">0</strong></article>
480:       <article class="cf-overview-kpi tone-violet"><div class="cf-kpi-top"><span>أحداث العد</span><i class="fa-solid fa-barcode" aria-hidden="true"></i></div><strong id="overviewEntryEvents">0</strong></article>
481:       <article class="cf-overview-kpi tone-teal"><div class="cf-kpi-top"><span>تغطية الأصناف</span><i class="fa-solid fa-bullseye" aria-hidden="true"></i></div><strong id="overviewCoverage">—</strong><small id="overviewCoverageCaption">نسبة الأصناف التي سُجل لها عدّ</small></article>
482:       <article class="cf-overview-kpi tone-blue"><div class="cf-kpi-top"><span>مهام هذا الشهر</span><i class="fa-solid fa-calendar-check" aria-hidden="true"></i></div><strong id="overviewOperationsThisMonth">0</strong><small>تاريخ الإنشاء حسب توقيت القاهرة</small></article>
483:       <article class="cf-overview-kpi tone-green"><div class="cf-kpi-top"><span>فرق نشطة</span><i class="fa-solid fa-people-group" aria-hidden="true"></i></div><strong id="overviewActiveTeams">0</strong></article>
484:       <article class="cf-overview-kpi tone-violet"><div class="cf-kpi-top"><span>أفراد الفرق النشطة</span><i class="fa-solid fa-users" aria-hidden="true"></i></div><strong id="overviewActiveTeamPeople">0</strong></article>
485:      </div>
486: 
487:      <div class="cf-overview-analytics-grid">
488:       <section class="panel cf-overview-chart-panel">
489:        <div class="cf-overview-panel-heading"><div><h3>تحليل حالة المهام حسب التصفية</h3></div><span class="cf-overview-panel-icon"><i class="fa-solid fa-chart-pie" aria-hidden="true"></i></span></div>
490:        <div id="overviewStatusChart" class="cf-overview-status-chart" aria-live="polite"><div class="empty">جارٍ تحميل البيانات…</div></div>
491:       </section>
492:       <section class="panel cf-overview-chart-panel">
493:        <div class="cf-overview-panel-heading"><div><h3>آخر نشاط ضمن التصفية</h3></div><span class="cf-overview-panel-icon"><i class="fa-solid fa-wave-square" aria-hidden="true"></i></span></div>
494:        <div id="overviewRecentActivity" class="cf-overview-activity-list" aria-live="polite"><div class="empty">جارٍ تحميل النشاط…</div></div>
495:       </section>
496:      </div>
497: 
498:      <details class="cf-overview-more" id="overviewMoreDetails">
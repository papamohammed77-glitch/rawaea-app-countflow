# Section 1: Document Head and Shared CSS

**Line Range:** Lines 1 to 300 (Total: 300 lines)
**Purpose:** Defines the HTML document head and foundational shared styling for catalog, member, and operation components.
**Contents:**
- Document declaration and shared style foundation.
- Reusable product image, unit editor, dialog, member-dialog, and operation-extra styles.
- Key selectors include `.product-thumb`, `.product-image-preview`, `.product-unit-row`, `.dialog-backdrop`, `.dialog-card`, `.cf-member-dialog`, and `.cf-operation-extra`.

---

## Verbatim Code

```text
0001 |<!doctype html>
0002 |<html lang="ar" dir="rtl">
0003 |<head>
0004 |<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
0005 |<meta name="theme-color" content="#111827">
0006 |<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin><link href="https://fonts.googleapis.com/css2?family=Cairo:wght@400;500;600;700;800;900&display=swap" rel="stylesheet"><link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/7.3.1/css/all.min.css"><link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/sweetalert2@11.26.25/dist/sweetalert2.min.css"><link rel="manifest" href="./manifest.webmanifest"><title>CountFlow | النظام الأم</title>
0007 |<script src="https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2"></script><script src="https://cdn.jsdelivr.net/npm/papaparse@5.4.1/papaparse.min.js"></script><script src="https://cdn.jsdelivr.net/npm/xlsx@0.18.5/dist/xlsx.full.min.js"></script><script src="https://cdn.jsdelivr.net/npm/sweetalert2@11.26.25/dist/sweetalert2.all.min.js"></script><script src="./countflow-core.js"></script>
0008 |<style>
0009 |:root{--navy:#111827;--teal:#2563eb;--mint:#eff6ff;--ink:#111827;--muted:#64748b;--line:#e5e7eb;--bg:#f8fafc;--red:#dc2626;--amber:#b45309;--green:#059669;--shadow:0 8px 30px rgba(15,23,42,.05)}
0010 |*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--ink);font-family:"Cairo",system-ui,-apple-system,"Segoe UI",sans-serif}button,input,select{font:inherit}button{border:0;border-radius:12px;padding:11px 15px;font-weight:750;cursor:pointer;transition:background-color .18s ease,color .18s ease,box-shadow .18s ease,transform .18s ease}button:hover{transform:translateY(-1px)}button:disabled{opacity:.55;cursor:not-allowed;transform:none}button:focus-visible,input:focus-visible,select:focus-visible,textarea:focus-visible,a:focus-visible{outline:3px solid #93c5fd;outline-offset:2px}.primary{background:var(--teal);color:#fff}.dark{background:var(--navy);color:#fff}.soft{background:var(--mint);color:var(--teal)}.danger{background:#fff0f0;color:var(--red)}.muted{color:var(--muted)}.hidden{display:none!important}.sr-only{position:absolute!important;width:1px;height:1px;padding:0;margin:-1px;overflow:hidden;clip:rect(0,0,0,0);white-space:nowrap;border:0}.wrap{max-width:1500px;margin:auto;padding:20px}.top{display:flex;align-items:center;justify-content:space-between;gap:15px;margin-bottom:18px}.brand{display:flex;align-items:center;gap:12px}.mark{width:46px;height:46px;border-radius:15px;background:var(--navy);color:#fff;display:grid;place-items:center;font-weight:900;font-size:20px}.brand h1{font-size:20px;margin:0}.brand p{font-size:12px;color:var(--muted);margin:3px 0}.top-actions{display:flex;gap:8px;align-items:center;flex-wrap:wrap}.layout{display:grid;grid-template-columns:225px minmax(0,1fr);gap:16px}.side,.panel,.stat,.auth-card{background:#fff;border:1px solid var(--line);border-radius:22px;box-shadow:var(--shadow)}.side{padding:12px;height:max-content;position:sticky;top:14px}.nav-group{display:grid;gap:3px;margin:0 0 10px}.nav-group:last-of-type{margin-bottom:4px}.nav-group-title{padding:8px 10px 3px;color:var(--muted);font-size:10px;font-weight:900;letter-spacing:.02em}.nav{width:100%;display:flex;align-items:center;justify-content:flex-start;gap:10px;min-height:42px;text-align:right;background:transparent;color:var(--ink);margin:1px 0;padding:10px 12px}.nav.active{background:var(--mint);color:var(--teal)}.cf-button-icon{width:1.1em;flex:0 0 1.1em;text-align:center;font-size:.95em;line-height:1}.nav .cf-button-icon{color:var(--muted)}.nav.active .cf-button-icon{color:var(--teal)}button.has-icon{display:inline-flex;align-items:center;justify-content:center;gap:8px}.nav.has-icon{justify-content:flex-start}.nav-group-title{user-select:none}.content{min-width:0}.headrow{display:flex;justify-content:space-between;align-items:center;gap:12px;flex-wrap:wrap;margin:4px 0 15px}.headrow h2{margin:0;font-size:21px}.grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px;margin-bottom:15px}.stat{padding:17px}.stat small{color:var(--muted)}.stat strong{display:block;font-size:27px;margin-top:7px;font-variant-numeric:tabular-nums}.panel{padding:17px;margin-bottom:14px;min-width:0}.panel h3{margin:0 0 13px;font-size:16px}.split{display:grid;grid-template-columns:minmax(280px,.8fr) minmax(0,1.4fr);gap:14px}.fields{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px}.field{display:flex;flex-direction:column;gap:5px}.field.full{grid-column:1/-1}.field label{font-size:12px;color:var(--muted);font-weight:700}.field input,.field select{width:100%;padding:11px 12px;border:1px solid var(--line);border-radius:10px;background:#fff;color:var(--ink);min-width:0}.actions{display:flex;gap:8px;flex-wrap:wrap;margin-top:12px}.tablewrap{overflow:auto;max-height:min(68vh,760px);overscroll-behavior:contain}table{width:100%;border-collapse:separate;border-spacing:0;min-width:650px}th,td{text-align:right;padding:11px 9px;border-bottom:1px solid var(--line);font-size:13px;white-space:nowrap}th{color:var(--muted);font-weight:750;background:#fafcfd}.tablewrap thead th{position:sticky;top:0;z-index:8;background:#f8fafc;box-shadow:0 1px 0 var(--line)}#memberTable,#roleTable,#locationTable,#sessionTable,#operationsTable,#auditTable,#operationImportHistory{max-height:min(68vh,760px);overflow:auto;overscroll-behavior:contain}#memberTable thead th,#locationTable thead th,#sessionTable thead th,#operationsTable thead th,#auditTable thead th,#operationImportHistory thead th,#productVirtualScroller thead th{position:sticky;top:0;z-index:8;background:#f8fafc;box-shadow:0 1px 0 var(--line)}.tablewrap table{isolation:isolate}.cf-skeleton-table{width:100%;min-width:650px;table-layout:fixed}.cf-skeleton-table th,.cf-skeleton-table td{padding:13px 10px}.cf-skeleton-line{display:block;width:var(--skeleton-width,70%);height:12px;border-radius:999px;background:linear-gradient(90deg,#edf1f5 25%,#f8fafc 42%,#edf1f5 63%);background-size:400% 100%;animation:cf-skeleton-shimmer 1.35s ease-in-out infinite}.cf-skeleton-table th .cf-skeleton-line{height:10px;width:74%}@keyframes cf-skeleton-shimmer{0%{background-position:100% 0}100%{background-position:0 0}}@media(prefers-reduced-motion:reduce){.cf-skeleton-line{animation:none}}.cf-swal-popup{font-family:"Cairo",system-ui,sans-serif!important;direction:rtl}.cf-swal-popup .swal2-html-container{line-height:1.8}td .sub{display:block;font-size:11px;color:var(--muted);margin-top:3px}.pill{display:inline-block;border-radius:99px;padding:4px 9px;background:#eef3f5;font-size:11px}.pill.ok{background:#e7f5ef;color:var(--green)}.pill.warn{background:#fff4df;color:var(--amber)}.pill.off{background:#fceced;color:var(--red)}.toolbar{display:flex;gap:8px;align-items:center;flex-wrap:wrap;margin-bottom:12px}.toolbar input{padding:9px 11px;border:1px solid var(--line);border-radius:10px;min-width:200px}.empty{padding:22px;text-align:center;color:var(--muted)}.toast{position:fixed;bottom:18px;left:18px;z-index:20;background:var(--navy);color:#fff;padding:12px 16px;border-radius:12px;max-width:min(500px,calc(100vw - 36px));box-shadow:var(--shadow)}.auth{min-height:100vh;display:grid;place-items:center;padding:20px}.auth-card{width:min(430px,100%);padding:25px}.auth-card h2{margin:0 0 5px}.auth-card p{color:var(--muted);font-size:13px;line-height:1.7}.auth-card .field{margin:13px 0}.auth-card button{width:100%;margin-top:7px}.hint{font-size:12px;color:var(--muted);line-height:1.7}.link{color:var(--teal);text-decoration:none;font-weight:700}.section{display:none}.section.active{display:block}.statusline{display:flex;align-items:center;gap:7px;color:var(--muted);font-size:12px}.dot{width:8px;height:8px;border-radius:50%;background:var(--green)}.row{display:flex;align-items:center;gap:12px;flex-wrap:wrap}.grow{flex:1;min-width:0}
0011 |.product-thumb{display:block}.product-image-link{display:inline-flex;line-height:0;border-radius:13px;text-decoration:none;cursor:zoom-in}.product-image-link:focus-visible{outline:3px solid #93c5fd;outline-offset:3px}.product-image-placeholder{width:52px;height:52px;flex:0 0 52px;border-radius:13px;border:1px solid var(--line);background:#f1f5f9;object-fit:cover;display:grid;place-items:center;color:var(--muted);font-size:10px;text-align:center;overflow:hidden}
0012 |.product-image-preview{display:flex;align-items:center;gap:12px;flex-wrap:wrap;margin-top:8px;padding:10px;border:1px solid var(--line);border-radius:14px;background:#f8fafc}
0013 |.product-image-preview img{width:84px;height:84px;object-fit:cover;border-radius:12px;border:1px solid var(--line);background:#fff}
0014 |.product-unit-list{display:grid;gap:8px;margin-top:8px}
0015 |.product-unit-row{display:grid;grid-template-columns:minmax(0,1fr) minmax(130px,.55fr) auto;gap:8px;align-items:center;padding:9px;border:1px solid var(--line);border-radius:13px;background:#fbfdff}
0016 |.product-unit-row input{width:100%;min-width:0;padding:9px 10px;border:1px solid var(--line);border-radius:9px;background:#fff}
0017 |.dialog-backdrop{position:fixed;inset:0;z-index:50;display:grid;place-items:center;padding:18px;background:rgba(15,23,42,.48);backdrop-filter:blur(4px)}
0018 |.dialog-card{width:min(480px,100%);padding:22px;background:#fff;border:1px solid var(--line);border-radius:20px;box-shadow:0 24px 80px rgba(15,23,42,.2)}
0019 |.dialog-card h3{margin:0;font-size:18px}
0020 |.cf-role-dialog,.cf-member-dialog{width:min(1080px,100%);max-height:min(92vh,920px);overflow:auto;overscroll-behavior:contain}
0021 |.cf-role-dialog .headrow,.cf-member-dialog .headrow{position:sticky;top:-22px;z-index:5;padding:10px 0;background:#fff;border-bottom:1px solid var(--line)}
0022 |.cf-role-dialog .cf-role-management{display:grid;gap:14px}
0023 |.cf-role-dialog .cf-role-management>.panel{margin:0}
0024 |.cf-role-dialog .cf-role-permissions{max-height:300px;overflow:auto;padding:2px}
0025 |.cf-role-dialog .cf-role-stat-grid{position:relative}
0026 |.cf-member-dialog{width:min(680px,100%)}
0027 |.cf-member-dialog form{padding-top:12px}
0028 |.cf-member-dialog .fields{grid-template-columns:repeat(2,minmax(0,1fr))}
0029 |.cf-member-dialog .field.full{grid-column:1/-1}
0030 |.cf-member-prerequisite{margin:10px 0 14px}
0031 |.cf-member-prerequisite h4{margin:0 0 6px}
0032 |.cf-member-prerequisite p{margin:0 0 10px}
0033 |.cf-member-create-fields{display:block}
0034 |.cf-member-create-fields.hidden{display:none}
0035 |@media(max-width:680px){.dialog-backdrop{padding:8px}.cf-role-dialog,.cf-member-dialog{max-height:96vh;padding:16px}.cf-role-dialog .headrow,.cf-member-dialog .headrow{top:-16px}.cf-member-dialog .fields{grid-template-columns:1fr}.cf-member-dialog .field.full{grid-column:auto}}
0036 |.dialog-card .field{margin:13px 0}
0037 |.dialog-card input{width:100%;padding:11px 12px;border:1px solid var(--line);border-radius:10px}
0038 |.operation-client{display:grid;gap:2px;min-width:140px}
0039 |@media(max-width:950px){.grid{grid-template-columns:repeat(2,minmax(0,1fr))}.split{grid-template-columns:1fr}}@media(max-width:680px){.wrap{padding:12px}.layout{grid-template-columns:1fr}.side{position:static;display:flex;align-items:stretch;overflow-x:auto;overflow-y:hidden;gap:10px;padding:9px;scroll-snap-type:x proximity}.nav-group{flex:0 0 auto;min-width:148px;padding:0 5px;border-inline-end:1px solid var(--line);scroll-snap-align:start}.nav-group-title{padding:5px 8px 2px}.nav{white-space:nowrap;width:100%;font-size:12px;min-height:38px;padding:8px 9px}.top{align-items:flex-start}.brand h1{font-size:17px}.grid{gap:8px}.stat{padding:13px}.stat strong{font-size:23px}.fields{grid-template-columns:1fr}.field.full{grid-column:auto}.headrow h2{font-size:18px}}
0040 |
0041 |.layout.cf-sidebar-collapsed .side{width:76px;min-width:76px;padding-inline:10px}.layout.cf-sidebar-collapsed .side .nav-group-title,.layout.cf-sidebar-collapsed .side .field,.layout.cf-sidebar-collapsed .side p,.layout.cf-sidebar-collapsed .side .link{display:none}.layout.cf-sidebar-collapsed .side .nav{font-size:0;justify-content:center;padding:12px 8px}.layout.cf-sidebar-collapsed .side .nav::after{content:attr(data-short);font-size:15px;font-weight:800}#sideToggle{width:100%;margin:0 0 10px;padding:9px;border:1px solid var(--line);border-radius:10px;background:#fff;color:var(--navy);font-weight:700}.cf-grid-2{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px}.cf-role-permissions{display:grid;grid-template-columns:repeat(auto-fit,minmax(210px,1fr));gap:8px;margin-top:10px}.cf-role-permissions label{display:flex;gap:8px;align-items:flex-start;padding:9px;border:1px solid var(--line);border-radius:9px;background:#fff}
0042 |#systemRoleList tr[data-edit-system-role]{cursor:pointer;transition:background .15s ease}
0043 |#systemRoleList tr[data-edit-system-role]:hover{background:#eff6ff}
0044 |#systemRoleList tr[data-edit-system-role]:focus-visible{outline:3px solid #93c5fd;outline-offset:-3px}
0045 |.cf-role-catalog-tools{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap;margin-bottom:12px}
0046 |.cf-role-catalog-tools input{min-width:min(320px,100%);padding:10px 12px;border:1px solid var(--line);border-radius:10px;background:#fff}
0047 |.cf-role-editor-notice{padding:11px 13px;border:1px solid #bfdbfe;border-radius:12px;background:#eff6ff;color:#1e40af;font-size:12px;line-height:1.7;margin-bottom:12px}
0048 |.cf-role-dialog .cf-role-management{gap:12px}
0049 |@media(max-width:680px){.cf-role-catalog-tools{align-items:stretch}.cf-role-catalog-tools input{width:100%;min-width:0}.cf-role-dialog .cf-role-permissions{grid-template-columns:1fr}}@media(max-width:760px){.cf-grid-2{grid-template-columns:1fr}.layout.cf-sidebar-collapsed .side{width:54px;min-width:54px}}
0050 |
0051 |.cf-hero{background:linear-gradient(120deg,#0f172a,#1d4ed8);color:#fff;border-radius:24px;padding:22px 24px;margin:4px 0 16px;box-shadow:0 18px 45px rgba(15,23,42,.13);display:flex;align-items:flex-start;justify-content:space-between;gap:18px;flex-wrap:wrap}
0052 |.cf-hero h2{font-size:24px;line-height:1.4;margin:0 0 5px}.cf-hero p{margin:0;color:rgba(255,255,255,.78);font-size:13px}
0053 |.cf-analytics-grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px;margin:0 0 15px}
0054 |.cf-analytics-card{background:#fff;border:1px solid var(--line);border-radius:18px;padding:17px;box-shadow:var(--shadow);min-width:0}
0055 |.cf-analytics-card small{color:var(--muted);font-weight:700}.cf-analytics-card strong{display:block;margin-top:8px;font-size:27px;font-weight:900;font-variant-numeric:tabular-nums}.cf-analytics-card .sub{font-size:11px;color:var(--muted);margin-top:5px}
0056 |.cf-analytics-toolbar{display:flex;align-items:end;gap:10px;flex-wrap:wrap;margin:0 0 14px;padding:13px;background:#fff;border:1px solid var(--line);border-radius:16px}
0057 |.cf-analytics-toolbar .field{min-width:150px;flex:1}.cf-analytics-toolbar .field input,.cf-analytics-toolbar .field select{width:100%;padding:9px 10px;border:1px solid var(--line);border-radius:10px;background:#fff}
0058 |.cf-chart-row{display:grid;grid-template-columns:minmax(250px,.8fr) minmax(0,1.2fr);gap:14px}
0059 |.cf-chart-list{display:grid;gap:12px}.cf-chart-item{display:grid;grid-template-columns:minmax(105px,1fr) minmax(90px,2fr) 40px;gap:9px;align-items:center;font-size:12px}
0060 |.cf-bar-track{height:10px;background:#edf2f7;border-radius:99px;overflow:hidden}.cf-bar-fill{height:100%;border-radius:99px;background:linear-gradient(90deg,#2563eb,#10b981)}
0061 |.cf-progress{height:8px;background:#edf2f7;border-radius:99px;overflow:hidden;min-width:90px}.cf-progress>span{display:block;height:100%;border-radius:99px;background:#2563eb}
0062 |.cf-modal-wide{width:min(820px,100%);max-height:calc(100vh - 36px);overflow:auto}.cf-modal-wide .panel{box-shadow:none;margin:0;padding:0;border:0}
0063 |.cf-modal-wide .fields{grid-template-columns:repeat(2,minmax(0,1fr))}
0064 |.cf-team-select{min-height:150px;max-height:220px;overflow:auto}
0065 |.cf-role-stat-grid,.cf-member-stat-grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin-bottom:13px}
0066 |.cf-role-stat-grid .stat,.cf-member-stat-grid .stat{padding:13px;border-radius:15px}.cf-role-stat-grid strong,.cf-member-stat-grid strong{font-size:23px}
0067 |.cf-filter-grid{display:grid;grid-template-columns:minmax(180px,1fr) minmax(150px,.55fr) minmax(140px,.45fr);gap:8px;margin-bottom:11px}
0068 |.cf-filter-grid input,.cf-filter-grid select{width:100%;min-width:0;padding:9px 11px;border:1px solid var(--line);border-radius:10px;background:#fff}
0069 |@media(max-width:900px){.cf-analytics-grid{grid-template-columns:repeat(2,minmax(0,1fr))}.cf-chart-row{grid-template-columns:1fr}.cf-role-stat-grid,.cf-member-stat-grid{grid-template-columns:repeat(2,minmax(0,1fr))}}
0070 |@media(max-width:620px){.cf-analytics-grid{grid-template-columns:1fr 1fr}.cf-modal-wide .fields{grid-template-columns:1fr}.cf-filter-grid{grid-template-columns:1fr}.cf-chart-item{grid-template-columns:minmax(85px,1fr) minmax(70px,1.4fr) 34px}}
0071 |
0072 |/* LVE-772 — Admin overview executive dashboard */
0073 |.cf-overview{--cf-blue:#2563eb;--cf-green:#059669;--cf-violet:#7c3aed;--cf-teal:#0f766e;--cf-slate:#475569}
0074 |.cf-overview-hero{display:flex;justify-content:space-between;align-items:flex-end;gap:22px;flex-wrap:wrap;padding:26px 28px;margin:4px 0 16px;border-radius:24px;background:radial-gradient(circle at 8% 12%,rgba(96,165,250,.23),transparent 30%),linear-gradient(118deg,#0f172a 0%,#172554 55%,#1d4ed8 100%);color:#fff;box-shadow:0 18px 48px rgba(15,23,42,.14)}
0075 |.cf-overview-brand{min-width:260px;flex:1}.cf-overview-eyebrow{display:inline-flex;align-items:center;gap:8px;color:#bfdbfe;font-size:10px;font-weight:900;letter-spacing:.12em}.cf-overview-hero h2{margin:9px 0 5px;font-size:clamp(20px,2.2vw,27px);font-weight:900;line-height:1.5}.cf-overview-hero p{max-width:740px;margin:0;color:#dbeafe;font-size:13px;line-height:1.9}
0076 |.cf-overview-meta{display:flex;gap:15px;align-items:center;flex-wrap:wrap;margin-top:16px;color:#bfdbfe;font-size:11px}.cf-overview-live{display:inline-flex;gap:7px;align-items:center}.cf-live-dot{width:8px;height:8px;border-radius:50%;background:#4ade80;box-shadow:0 0 0 4px rgba(74,222,128,.14)}
0077 |.cf-overview-hero-actions{display:flex;gap:8px;flex-wrap:wrap}.cf-overview-hero-actions button{display:inline-flex;align-items:center;gap:8px;min-height:42px;padding:10px 14px;border-radius:12px;font-size:12px}.cf-overview-hero-button{background:#fff;color:#1d4ed8}.cf-overview-hero-refresh{background:rgba(255,255,255,.12);color:#fff;border:1px solid rgba(255,255,255,.23)}
0078 |.cf-overview-filter-note{margin:8px 3px 0;line-height:1.7}.cf-overview-filter-panel{padding:13px 15px 10px;margin-bottom:16px;border:1px solid var(--line);border-radius:18px;background:#fff;box-shadow:var(--shadow)}.cf-overview-filter-heading{display:flex;align-items:center;justify-content:space-between;gap:12px}.cf-overview-filter-heading b{display:block;font-size:13px}.cf-overview-filter-heading small{display:block;color:var(--muted);font-size:10px;margin-top:2px}.cf-overview-reset{padding:7px 10px;background:#f1f5f9;color:#475569;font-size:11px;border-radius:9px}.cf-overview-filter-panel .cf-analytics-toolbar{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;border:0;background:transparent;padding:10px 0 0;margin:0}.cf-overview-filter-panel .field{min-width:0;margin:0}.cf-overview-filter-panel .field label{font-size:11px}.cf-overview-filter-panel .field input,.cf-overview-filter-panel .field select{width:100%;padding:9px 10px;font-size:12px}
0079 |.cf-overview-section-heading{display:flex;justify-content:space-between;align-items:flex-end;gap:12px;flex-wrap:wrap;margin:18px 2px 10px}.cf-overview-section-heading h3{font-size:16px;margin:0;font-weight:900}.cf-overview-section-heading p{font-size:11px;color:var(--muted);margin:3px 0 0}.cf-overview-unit{font-size:10px;color:#475569;background:#f1f5f9;padding:6px 9px;border-radius:999px}
0080 |.cf-overview-kpis{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px}.cf-overview-kpi{min-width:0;position:relative;overflow:hidden;background:#fff;border:1px solid var(--line);border-radius:18px;padding:16px 17px;box-shadow:var(--shadow)}.cf-overview-kpi:after{content:"";position:absolute;width:82px;height:82px;left:-22px;bottom:-40px;border-radius:50%;background:var(--tone,#2563eb);opacity:.07}.cf-overview-kpi .cf-kpi-top{display:flex;justify-content:space-between;align-items:center;gap:10px;color:var(--muted);font-size:11px;font-weight:800}.cf-overview-kpi .cf-kpi-top i{display:grid;place-items:center;width:34px;height:34px;border-radius:11px;background:var(--tone-bg,#eff6ff);color:var(--tone,#2563eb);font-size:15px}.cf-overview-kpi strong{display:block;font-size:30px;line-height:1.3;margin:10px 0 3px;font-weight:950;font-variant-numeric:tabular-nums;color:#111827}.cf-overview-kpi small{font-size:10px;color:#64748b}.cf-overview-kpi.tone-blue{--tone:#2563eb;--tone-bg:#eff6ff}.cf-overview-kpi.tone-green{--tone:#059669;--tone-bg:#ecfdf5}.cf-overview-kpi.tone-violet{--tone:#7c3aed;--tone-bg:#f5f3ff}.cf-overview-kpi.tone-teal{--tone:#0f766e;--tone-bg:#f0fdfa}
0081 |.cf-overview-secondary-kpis{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin-top:10px}.cf-overview-secondary-kpis article{display:flex;align-items:center;gap:10px;min-width:0;background:#fff;border:1px solid var(--line);border-radius:14px;padding:11px 13px}.cf-secondary-icon{width:34px;height:34px;flex:0 0 34px;display:grid;place-items:center;border-radius:10px;background:#f1f5f9;color:#475569}.cf-overview-secondary-kpis small{display:block;font-size:10px;color:var(--muted)}.cf-overview-secondary-kpis strong{display:block;margin-top:3px;font-size:18px;font-weight:900;color:#172033;font-variant-numeric:tabular-nums}
0082 |.cf-overview-project-heading{margin-top:20px}.cf-overview-project-kpis{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:9px}.cf-overview-project-kpis article{padding:10px 13px;background:#f8fafc;border:1px solid #e9eef4;border-radius:13px}.cf-overview-project-kpis small{display:block;font-size:10px;color:var(--muted)}.cf-overview-project-kpis strong{display:block;font-size:20px;margin-top:3px;font-weight:900}
0083 |.cf-overview-analytics-grid{display:grid;grid-template-columns:minmax(0,.9fr) minmax(0,1.1fr);gap:13px;margin-top:14px}.cf-overview-chart-panel{min-width:0;margin:0;padding:16px}.cf-overview-panel-heading{display:flex;justify-content:space-between;align-items:flex-start;gap:12px;margin-bottom:14px}.cf-overview-panel-heading h3{font-size:14px;margin:0;font-weight:900}.cf-overview-panel-heading small{display:block;margin-top:3px;color:var(--muted);font-size:10px;line-height:1.7}.cf-overview-panel-icon{display:grid;place-items:center;width:34px;height:34px;flex:0 0 34px;border-radius:11px;background:#eff6ff;color:#2563eb}
0084 |.cf-overview-status-chart{display:flex;align-items:center;justify-content:center;gap:22px;min-height:175px}.cf-overview-donut{width:156px;height:156px;flex:0 0 156px;border-radius:50%;display:grid;place-items:center;position:relative}.cf-overview-donut:before{content:"";position:absolute;inset:15px;border-radius:50%;background:#fff}.cf-overview-donut-center{position:relative;z-index:1;text-align:center}.cf-overview-donut-center strong{display:block;font-size:27px;font-weight:950;line-height:1.15}.cf-overview-donut-center small{font-size:10px;color:var(--muted)}.cf-overview-legend{display:grid;gap:9px;min-width:125px;flex:1}.cf-overview-legend-item{display:flex;align-items:center;justify-content:space-between;gap:10px;font-size:11px}.cf-overview-legend-label{display:flex;align-items:center;gap:7px;color:#475569}.cf-overview-swatch{width:9px;height:9px;flex:0 0 9px;border-radius:3px}.cf-overview-legend-item b{font-size:11px;font-variant-numeric:tabular-nums}
0085 |.cf-overview-activity-list{display:grid;gap:0}.cf-overview-activity-item{display:grid;grid-template-columns:32px minmax(0,1fr) auto;gap:10px;align-items:center;padding:9px 0;border-bottom:1px solid #eef2f6}.cf-overview-activity-item:last-child{border-bottom:0}.cf-overview-activity-icon{display:grid;place-items:center;width:30px;height:30px;border-radius:10px;background:#eff6ff;color:#2563eb}.cf-overview-activity-main{min-width:0}.cf-overview-activity-main b{display:block;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;font-size:11px}.cf-overview-activity-main small{display:block;margin-top:3px;color:var(--muted);font-size:10px}.cf-overview-activity-meta{text-align:left;font-size:10px;color:#475569;white-space:nowrap}.cf-overview-activity-meta b{display:block;font-size:12px;color:#172033}
0086 |.cf-overview-performance-panel{margin-top:13px;padding:16px;min-width:0}.cf-overview-performance-table{min-width:0}.cf-overview-performance-table .tablewrap{max-height:430px}.cf-overview-performance-table table{min-width:760px}.cf-overview-performance-table thead th{position:sticky;top:0;background:#f8fafc;z-index:2}.cf-overview-operation-button{background:#eff6ff;color:#1d4ed8;padding:6px 9px;font-size:10px;border-radius:8px;font-weight:900}.cf-overview-progress-cell{display:flex;align-items:center;gap:8px;min-width:130px}.cf-overview-progress-track{height:8px;flex:1;min-width:55px;background:#e8eef5;border-radius:99px;overflow:hidden}.cf-overview-progress-track span{display:block;height:100%;border-radius:99px;background:linear-gradient(90deg,#2563eb,#10b981)}.cf-overview-progress-cell b{min-width:43px;font-size:11px;font-variant-numeric:tabular-nums}
0087 |.cf-overview-project-details{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:13px;margin-top:13px}.cf-overview-project-details>.panel{margin:0;padding:15px}.cf-overview-quicklinks{margin-top:13px;padding:15px}.cf-overview-links{display:flex;gap:9px;flex-wrap:wrap}.cf-overview-links a{display:inline-flex;align-items:center;gap:7px;padding:9px 11px;border-radius:10px;background:#f8fafc;border:1px solid #e8edf3;font-size:11px}
0088 |@media(max-width:1050px){.cf-overview-kpis{grid-template-columns:repeat(2,minmax(0,1fr))}.cf-overview-filter-panel .cf-analytics-toolbar{grid-template-columns:repeat(2,minmax(0,1fr))}.cf-overview-secondary-kpis{grid-template-columns:repeat(2,minmax(0,1fr))}}
0089 |@media(max-width:760px){.cf-overview-hero{padding:19px}.cf-overview-analytics-grid,.cf-overview-project-details{grid-template-columns:1fr}.cf-overview-status-chart{justify-content:flex-start;gap:18px}.cf-overview-donut{width:132px;height:132px;flex-basis:132px}.cf-overview-donut:before{inset:13px}.cf-overview-donut-center strong{font-size:23px}}
0090 |@media(max-width:520px){.cf-overview-hero{align-items:stretch}.cf-overview-hero-actions{display:grid;grid-template-columns:1fr 1fr}.cf-overview-filter-panel .cf-analytics-toolbar{grid-template-columns:1fr 1fr}.cf-overview-kpis{gap:8px}.cf-overview-kpi{padding:13px}.cf-overview-kpi strong{font-size:25px}.cf-overview-secondary-kpis{gap:7px}.cf-overview-secondary-kpis article{padding:9px}.cf-overview-project-kpis{gap:7px}.cf-overview-project-kpis article{padding:9px}.cf-overview-status-chart{gap:10px}.cf-overview-donut{width:112px;height:112px;flex-basis:112px}.cf-overview-donut:before{inset:11px}.cf-overview-legend{gap:7px}.cf-overview-legend-item{font-size:10px}.cf-overview-links a{width:100%}}
0091 |
0092 |
0093 |/* LVE-775 — calmer overview: essentials first, detail on demand */
0094 |.cf-overview-hero{align-items:center;padding:18px 20px;margin:4px 0 12px;border:1px solid var(--line);border-radius:18px;background:#fff;color:var(--ink);box-shadow:var(--shadow)}
0095 |.cf-overview-eyebrow{color:#2563eb;letter-spacing:0;font-size:11px}
0096 |.cf-overview-hero h2{margin:4px 0;font-size:21px;color:var(--ink)}
0097 |.cf-overview-hero p{margin:0;color:var(--muted);font-size:13px;line-height:1.7}
0098 |.cf-overview-meta{gap:10px;margin-top:9px;color:var(--muted);font-size:10px}
0099 |.cf-overview-live{gap:6px;padding:4px 8px;border-radius:99px;background:#f0fdf4;color:#166534}
0100 |.cf-live-dot{width:7px;height:7px;box-shadow:none}
0101 |.cf-overview-hero-actions{gap:7px}
0102 |.cf-overview-hero-actions button{min-height:38px;padding:8px 12px;font-size:12px}
0103 |.cf-overview-hero-button{background:#2563eb;color:#fff}
0104 |.cf-overview-hero-refresh{background:#f1f5f9;color:#334155;border:1px solid #e2e8f0}
0105 |.cf-overview-filter-panel{padding:12px 14px;margin-bottom:11px;border-radius:15px;box-shadow:none}
0106 |.cf-overview-primary-filter{display:flex;align-items:flex-end;gap:10px}
0107 |.cf-overview-primary-filter .field{flex:1;min-width:0;max-width:440px}
0108 |.cf-overview-primary-filter .field label{font-size:11px}
0109 |.cf-overview-primary-filter .field select{width:100%;padding:9px 11px;border:1px solid var(--line);border-radius:10px;background:#fff}
0110 |.cf-overview-reset{min-height:38px;padding:8px 11px;white-space:nowrap}
0111 |.cf-overview-advanced{margin-top:9px;padding-top:8px;border-top:1px solid #eef2f6}
0112 |.cf-overview-advanced>summary,.cf-overview-more>summary{display:flex;align-items:center;gap:8px;cursor:pointer;list-style:none;color:#475569;font-size:12px;font-weight:800;user-select:none}
0113 |.cf-overview-advanced>summary::-webkit-details-marker,.cf-overview-more>summary::-webkit-details-marker{display:none}
0114 |.cf-overview-advanced>summary span{margin-inline-start:auto;color:#94a3b8;font-size:10px;font-weight:600}
0115 |.cf-overview-advanced[open]>summary,.cf-overview-more[open]>summary{color:#1d4ed8}
0116 |.cf-overview-advanced-fields{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:10px;padding:10px 0 2px}
0117 |.cf-overview-advanced-fields .field{min-width:0}
0118 |.cf-overview-advanced-fields input,.cf-overview-advanced-fields select{width:100%;min-width:0;padding:9px 10px;border:1px solid var(--line);border-radius:10px;background:#fff}
0119 |.cf-overview-section-heading{margin:14px 2px 8px}
0120 |.cf-overview-section-heading h3{font-size:15px}
0121 |.cf-overview-kpis{gap:10px}
0122 |.cf-overview-kpi{padding:14px 15px;border-radius:15px;box-shadow:none}
0123 |.cf-overview-kpi .cf-kpi-top{font-size:11px}
0124 |.cf-overview-kpi .cf-kpi-top i{width:30px;height:30px;border-radius:9px}
0125 |.cf-overview-kpi strong{font-size:27px;margin:8px 0 0}
0126 |.cf-overview-kpi small{display:block;margin-top:4px;font-size:10px;line-height:1.5}
0127 |.cf-overview-analytics-grid{gap:10px;margin-top:11px}
0128 |.cf-overview-chart-panel{padding:14px;border-radius:15px;box-shadow:none}
0129 |.cf-overview-panel-heading{align-items:center;margin-bottom:9px}
0130 |.cf-overview-panel-heading h3{font-size:13px}
0131 |.cf-overview-panel-icon{width:30px;height:30px;border-radius:9px}
0132 |.cf-overview-status-chart{min-height:145px;gap:16px}
0133 |.cf-overview-donut{width:132px;height:132px;flex-basis:132px}
0134 |.cf-overview-more{margin-top:12px;padding:12px 14px;border:1px solid var(--line);border-radius:15px;background:#fff}
0135 |.cf-overview-more-content{padding-top:5px}
0136 |.cf-overview-more-content>.cf-overview-section-heading{margin-top:13px}
0137 |.cf-overview-more-content>.panel{box-shadow:none}
0138 |.cf-overview-more .cf-overview-quicklinks{margin-top:12px;padding:12px}
0139 |.cf-overview-more .cf-overview-links a{padding:8px 10px}
0140 |@media(max-width:760px){
0141 | .cf-overview-hero{align-items:flex-start;padding:15px}
0142 | .cf-overview-hero-actions{width:100%}
0143 | .cf-overview-hero-actions button{flex:1}
0144 | .cf-overview-primary-filter{align-items:stretch}
0145 | .cf-overview-primary-filter .field{max-width:none}
0146 | .cf-overview-advanced-fields{grid-template-columns:1fr}
0147 | .cf-overview-analytics-grid{grid-template-columns:1fr}
0148 |}
0149 |@media(max-width:520px){
0150 | .cf-overview-hero-actions{display:flex;grid-template-columns:none}
0151 | .cf-overview-hero-actions button{justify-content:center}
0152 | .cf-overview-primary-filter{flex-direction:column}
0153 | .cf-overview-reset{align-self:flex-start}
0154 | .cf-overview-kpis{grid-template-columns:repeat(2,minmax(0,1fr))}
0155 | .cf-overview-kpi{padding:11px}
0156 | .cf-overview-kpi strong{font-size:23px}
0157 | .cf-overview-status-chart{min-height:125px;gap:12px}
0158 | .cf-overview-donut{width:112px;height:112px;flex-basis:112px}
0159 |}
0160 |
0161 |
0162 |/* LVE-776 permanent catalog UI */
0163 |.cf-catalog-tabs,.cf-catalog-editor-tabs{display:flex;gap:8px;flex-wrap:wrap;margin:0 0 12px;padding:8px;background:#fff;border:1px solid var(--line);border-radius:14px}
0164 |.cf-catalog-tab,.cf-catalog-editor-tabs button{background:#f8fafc;color:#475569;border:1px solid #e8edf3;padding:9px 13px;font-size:12px;border-radius:10px}
0165 |.cf-catalog-tab.active,.cf-catalog-editor-tabs button.active{background:#2563eb;border-color:#2563eb;color:#fff}
0166 |.cf-catalog-toolbar{box-shadow:none;padding:14px}
0167 |.cf-catalog-primary-actions{display:flex;align-items:center;justify-content:space-between;gap:14px;flex-wrap:wrap;padding:2px 0 13px;border-bottom:1px solid var(--line);margin-bottom:13px}
0168 |.cf-catalog-primary-actions>div:first-child{display:grid;gap:3px}.cf-catalog-primary-actions b{font-size:14px;color:var(--navy)}.cf-catalog-primary-actions small{font-size:11px;color:var(--muted);line-height:1.6}
0169 |.cf-catalog-primary-actions .actions{margin:0;display:flex;gap:8px;flex-wrap:wrap}
0170 |.cf-catalog-search-row{display:grid;grid-template-columns:minmax(220px,1.4fr) minmax(150px,.7fr) minmax(140px,.6fr);gap:10px;align-items:end}
0171 |.cf-catalog-search-row .field{min-width:0}.cf-catalog-search-row input,.cf-catalog-search-row select{width:100%;padding:10px;border:1px solid var(--line);border-radius:10px;background:#fff}
0172 |.cf-catalog-actions{margin-top:10px}.cf-catalog-table{min-width:880px}.cf-catalog-table thead th{position:sticky;top:0;background:#f8fafc;z-index:4}
0173 |.cf-catalog-import-summary{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;margin-top:10px}
0174 |.cf-catalog-import-summary span{display:block;padding:9px 10px;background:#f8fafc;border:1px solid var(--line);border-radius:9px;font-size:11px;line-height:1.5}
0175 |.cf-catalog-import-summary b{display:block;font-size:17px;color:var(--navy);font-variant-numeric:tabular-nums}
0176 |@media(max-width:760px){
0177 | .cf-catalog-primary-actions{align-items:stretch}
0178 | .cf-catalog-primary-actions>div:first-child{flex:1 1 100%}
0179 | .cf-catalog-primary-actions .actions{width:100%}
0180 | .cf-catalog-primary-actions .actions button{flex:1 1 145px}
0181 |  .cf-catalog-import-summary{grid-template-columns:repeat(2,minmax(0,1fr))}
0182 |}
0183 |@media(max-width:420px){
0184 | .cf-catalog-primary-actions .actions button{flex-basis:100%}
0185 | .cf-catalog-import-summary{grid-template-columns:1fr 1fr;gap:6px}
0186 |}
0187 |
0188 |.cf-catalog-sort{padding:0;background:transparent;color:inherit;font-weight:800;border-radius:0}.cf-catalog-sort:hover{transform:none;color:#2563eb}
0189 |.cf-catalog-scope-panel{display:grid;grid-template-columns:minmax(220px,360px) minmax(0,1fr);align-items:end;gap:12px;box-shadow:none}.cf-catalog-scope-panel select{width:100%;padding:10px;border:1px solid var(--line);border-radius:10px;background:#fff}
0190 |.cf-catalog-custom-units{margin-top:12px;padding:12px;border:1px solid var(--line);border-radius:12px;background:#f8fafc}.cf-checkline{display:flex;gap:9px;align-items:flex-start;font-size:12px;font-weight:800}.cf-catalog-editor-panel{min-height:220px}
0191 |#globalProductPanel-image input{width:100%;padding:10px;border:1px solid var(--line);border-radius:10px;background:#fff}
0192 |@media(max-width:780px){.cf-catalog-search-row{grid-template-columns:1fr 1fr}.cf-catalog-search-row .field:first-child{grid-column:1/-1}.cf-catalog-scope-panel{grid-template-columns:1fr}}
0193 |@media(max-width:520px){.cf-catalog-search-row{grid-template-columns:1fr}.cf-catalog-search-row .field:first-child{grid-column:auto}.cf-catalog-tabs{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:5px}.cf-catalog-tab{padding:8px 5px;font-size:11px}.cf-catalog-editor-tabs{display:grid;grid-template-columns:1fr 1fr}}
0194 |
0195 |
0196 |/* Client directory — searchable, paginated and responsive */
0197 |.cf-client-summary{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:11px;margin:0 0 14px}
0198 |.cf-client-summary article{min-width:0;padding:14px 16px;background:#fff;border:1px solid var(--line);border-radius:16px;box-shadow:var(--shadow)}
0199 |.cf-client-summary small,.cf-client-summary span{display:block;color:var(--muted);font-size:11px;line-height:1.7}
0200 |.cf-client-summary strong{display:block;margin:5px 0 1px;color:var(--navy);font-size:25px;font-variant-numeric:tabular-nums}
0201 |.cf-client-directory{padding:15px}
0202 |.cf-client-toolbar{display:grid;grid-template-columns:minmax(240px,1.5fr) minmax(160px,.65fr) auto;align-items:end;gap:10px;margin-bottom:12px}
0203 |.cf-client-toolbar .field{min-width:0}
0204 |.cf-client-toolbar input,.cf-client-toolbar select{width:100%;min-width:0;padding:10px 12px;border:1px solid var(--line);border-radius:10px;background:#fff;color:var(--ink)}
0205 |.cf-client-filter-actions{display:flex;align-items:end}
0206 |.cf-client-filter-actions button{white-space:nowrap}
0207 |.cf-client-list-meta{display:flex;justify-content:space-between;align-items:center;gap:12px;flex-wrap:wrap;padding:2px 1px 10px}
0208 |.cf-client-table{min-width:1120px}
0209 |.cf-client-table thead th{position:sticky;top:0;z-index:5;background:#f8fafc}
0210 |.cf-client-sort{padding:0;background:transparent;color:inherit;font-size:12px;font-weight:850;border-radius:0}
0211 |.cf-client-sort:hover{transform:none;color:#2563eb}
0212 |.cf-client-manager-cell{max-width:230px;white-space:normal;line-height:1.55}
0213 |.cf-client-manager-cell b{display:block;font-size:12px}
0214 |.cf-client-manager-cell .sub{overflow-wrap:anywhere}
0215 |.cf-client-row-actions{display:flex;align-items:center;gap:6px;flex-wrap:wrap}
0216 |.cf-client-row-actions button{padding:7px 9px;border-radius:9px;font-size:11px}
0217 |.cf-client-pagination{display:flex;justify-content:space-between;align-items:center;gap:10px;flex-wrap:wrap;padding-top:13px}
0218 |.cf-client-pagination .actions{margin:0}
0219 |.cf-client-modal{direction:rtl;text-align:right;color:var(--ink)}
0220 |.cf-client-modal .cf-client-modal-head{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:13px 15px;margin:-4px -4px 15px;border:1px solid var(--line);border-radius:13px;background:#f8fafc}
0221 |.cf-client-modal .cf-client-modal-head b{font-size:15px}
0222 |.cf-client-modal .cf-client-modal-head small{display:block;color:var(--muted);font-size:11px}
0223 |.cf-client-modal .fields{gap:12px}
0224 |.cf-client-modal .field input,.cf-client-modal .field select{width:100%;min-width:0;padding:10px 11px;border:1px solid var(--line);border-radius:10px;background:#fff;color:var(--ink)}
0225 |.cf-client-modal .field textarea{width:100%;min-height:78px;padding:10px 11px;border:1px solid var(--line);border-radius:10px}
0226 |.cf-client-modal .hint{margin-top:3px}
0227 |.cf-client-manager-list{max-height:44vh;overflow:auto;border:1px solid var(--line);border-radius:12px}
0228 |.cf-client-manager-list table{min-width:650px}
0229 |.cf-client-manager-list th{position:sticky;top:0;z-index:2}
0230 |.cf-client-manager-actions{display:flex;gap:5px;flex-wrap:wrap}
0231 |.cf-client-manager-actions button{padding:6px 8px;font-size:10px;border-radius:8px}
0232 |.cf-client-manager-add{display:flex;justify-content:space-between;align-items:center;gap:10px;flex-wrap:wrap;margin:0 0 11px}
0233 |.cf-client-readonly-note{padding:9px 11px;border-radius:10px;background:#f8fafc;color:var(--muted);font-size:11px;line-height:1.7}
0234 |.cf-client-directory .empty{padding:30px 16px}
0235 |@media(max-width:900px){.cf-client-summary{grid-template-columns:repeat(2,minmax(0,1fr))}.cf-client-toolbar{grid-template-columns:minmax(0,1fr) minmax(150px,.6fr)}.cf-client-filter-actions{grid-column:1/-1}.cf-client-filter-actions button{width:100%}}
0236 |@media(max-width:560px){.cf-client-summary{gap:8px}.cf-client-summary article{padding:11px}.cf-client-summary strong{font-size:22px}.cf-client-toolbar{grid-template-columns:1fr}.cf-client-filter-actions{grid-column:auto}.cf-client-list-meta{align-items:flex-start}.cf-client-pagination{align-items:stretch}.cf-client-pagination .actions{width:100%}.cf-client-pagination .actions button{flex:1}}
0237 |
0238 |
0239 |/* LVE-785 — Admin catalogue workspace */
0240 |.cf-catalog-tools{margin:0 0 14px;border:1px solid var(--line);border-radius:18px;background:#fff;box-shadow:var(--shadow);overflow:hidden}
0241 |.cf-catalog-tools>summary{display:flex;align-items:center;justify-content:space-between;gap:12px;cursor:pointer;list-style:none;padding:14px 17px;font-size:13px;font-weight:850;color:#1e293b}
0242 |.cf-catalog-tools>summary::-webkit-details-marker{display:none}
0243 |.cf-catalog-tools>summary:after{content:"＋";display:grid;place-items:center;width:28px;height:28px;border-radius:9px;background:#eff6ff;color:#2563eb;font-size:17px}
0244 |.cf-catalog-tools[open]>summary:after{content:"−"}
0245 |.cf-catalog-tools>summary small{display:block;font-size:10px;font-weight:500;color:var(--muted);margin-top:2px}
0246 |.cf-catalog-tools-content{padding:0 12px 12px}
0247 |.cf-catalog-tools-content>.panel{margin:0;box-shadow:none;border:0;padding:7px}
0248 |.cf-catalog-workspace{display:grid;grid-template-columns:minmax(0,1fr);gap:12px}
0249 |.cf-catalog-view-heading{display:flex;align-items:center;gap:10px;flex-wrap:wrap}
0250 |.cf-catalog-view-heading h3{margin:0}
0251 |.cf-catalog-list-tools{display:flex;align-items:center;justify-content:space-between;gap:10px;flex-wrap:wrap;margin-bottom:10px}
0252 |.cf-catalog-list-tools .toolbar{margin:0;flex:1}
0253 |.cf-catalog-table{min-width:820px}
0254 |.cf-catalog-table tbody tr{transition:background .15s ease}
0255 |.cf-catalog-table tbody tr:hover{background:#f8fbff}
0256 |.cf-catalog-sort{padding:4px 0;background:transparent;color:inherit;font-size:inherit}
0257 |.cf-catalog-sort:hover{transform:none;color:#2563eb}
0258 |.cf-catalog-image-button{display:inline-grid;place-items:center;padding:0;width:48px;height:48px;border:1px solid #e2e8f0;border-radius:12px;background:#f8fafc;overflow:hidden;cursor:zoom-in}
0259 |.cf-catalog-image-button:hover{transform:none;border-color:#93c5fd}
0260 |.cf-catalog-thumb{display:block;width:48px;height:48px;object-fit:cover}
0261 |.cf-catalog-image-empty{width:48px;height:48px;display:grid;place-items:center;border:1px dashed #cbd5e1;border-radius:12px;background:#f8fafc;color:#94a3b8;font-size:17px}
0262 |.cf-catalog-editor-preview{min-height:92px}
0263 |.cf-catalog-editor-preview img{width:104px;height:104px;object-fit:contain;background:#fff}
0264 |.cf-catalog-export-note{font-size:11px;color:var(--muted)}
0265 |#projectProductWorkspace:not(.cf-catalog-editor-open){grid-template-columns:minmax(0,1fr)}
0266 |.split:has(>#projectProductEditorPanel.hidden){grid-template-columns:minmax(0,1fr)}
0267 |
0268 |@media(max-width:760px){.cf-catalog-tools>summary{align-items:flex-start;padding:12px}.cf-catalog-tools-content{padding:0 8px 8px}.cf-catalog-table{min-width:760px}.cf-catalog-list-tools{align-items:stretch}.cf-catalog-list-tools .toolbar{min-width:100%}.cf-catalog-view-heading{align-items:flex-start}}
0269 |
0270 |.cf-catalog-tabs{display:flex;gap:8px;flex-wrap:wrap;margin:0 0 12px;padding:6px;background:#f1f5f9;border:1px solid var(--line);border-radius:14px}
0271 |.cf-catalog-tab{flex:1 1 145px;background:#fff;color:var(--muted);border:1px solid var(--line);padding:10px 12px}
0272 |.cf-catalog-tab[aria-selected="true"]{background:var(--navy);color:#fff;border-color:var(--navy)}
0273 |.cf-catalog-tab:focus-visible{outline:3px solid #93c5fd;outline-offset:2px}
0274 |.cf-catalog-image-panel{margin-top:12px}
0275 |.cf-catalog-barcode-field{padding:14px;border:1px solid var(--line);border-radius:14px;background:linear-gradient(180deg,#fff,#f8fafc)}
0276 |.cf-catalog-barcode-entry{display:grid;grid-template-columns:minmax(0,1fr) auto;gap:8px;align-items:center}
0277 |.cf-catalog-barcode-entry input{min-width:0;width:100%;padding:12px 13px;border:1px solid var(--line);border-radius:10px;background:#fff;font-variant-numeric:tabular-nums;letter-spacing:.04em}
0278 |.cf-catalog-barcode-actions{display:flex;gap:7px;flex-wrap:wrap}
0279 |.cf-catalog-barcode-actions button{min-height:42px;white-space:nowrap}.cf-catalog-barcode-actions .cf-camera-icon-button{display:grid;place-items:center;width:44px;min-width:44px;height:44px;padding:0;font-size:18px}
0280 |.cf-catalog-barcode-actions button:disabled{opacity:.5;cursor:not-allowed}
0281 |.cf-catalog-barcode-status{display:flex;align-items:flex-start;gap:8px;margin-top:10px;padding:10px 12px;border:1px solid var(--line);border-radius:10px;background:#f8fafc;color:var(--muted);font-size:12px;line-height:1.7}.cf-catalog-barcode-status:empty{display:none}
0282 |.cf-catalog-barcode-status[data-state="restricted"]{border-color:#fed7aa;background:#fff7ed;color:#9a3412}
0283 |.cf-catalog-barcode-status[data-state="valid"]{border-color:#bbf7d0;background:#f0fdf4;color:#166534}
0284 |.cf-catalog-barcode-status[data-state="internal"]{border-color:#bfdbfe;background:#eff6ff;color:#1d4ed8}
0285 |.cf-catalog-barcode-status[data-state="invalid"]{border-color:#fecaca;background:#fef2f2;color:#b91c1c}
0286 |@media(max-width:600px){.cf-catalog-tabs{display:grid;grid-template-columns:1fr}.cf-catalog-tab{width:100%;text-align:center}.cf-catalog-barcode-entry{grid-template-columns:1fr}.cf-catalog-barcode-actions{display:grid;grid-template-columns:1fr 1fr}.cf-catalog-barcode-actions button{width:100%}}
0287 |
0288 |/* Enterprise team management — responsive and keyboard-accessible */
0289 |.cf-team-kpis,.cf-team-detail-grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px;margin:14px 0 18px}
0290 |.cf-team-kpis .stat,.cf-team-detail-grid article{min-width:0;border:1px solid var(--line);border-radius:14px;padding:14px;background:var(--panel)}
0291 |.cf-team-kpis .stat strong,.cf-team-detail-grid strong{display:block;font-size:clamp(22px,3vw,30px);line-height:1.2;margin-top:8px}
0292 |.cf-team-detail-grid article small{display:block;color:var(--muted)}
0293 |.cf-team-select{min-height:112px;width:100%;padding:10px;border:1px solid var(--line);border-radius:10px;background:var(--panel);font:inherit}
0294 |.cf-team-table-actions{display:flex;flex-wrap:wrap;gap:6px}
0295 |.cf-team-table-actions button{white-space:nowrap}
0296 |.cf-team-roster-role{min-width:120px}
0297 |@media(max-width:900px){.cf-team-kpis,.cf-team-detail-grid{grid-template-columns:repeat(2,minmax(0,1fr))}}
0298 |@media(max-width:560px){.cf-team-kpis,.cf-team-detail-grid{grid-template-columns:1fr 1fr}.cf-team-table-actions button{font-size:12px;padding:7px}}
0299 |.cf-operation-detail-group,.cf-operation-assignment{border:1px solid var(--line);border-radius:14px;background:var(--panel);padding:14px;margin:14px 0}
0300 |.cf-operation-extra{border:1px solid var(--line);border-radius:14px;background:var(--panel);padding:12px 14px;margin:12px 0}
```

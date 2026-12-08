Section 1: Document Head, Global Styles & Initial Layout
Line Range: Lines 1 to 300 (Total: 300 lines)
Purpose: Contains the verbatim source lines 1–300 from countflow.html, preserving their original order.
Contents:
- HTML/CSS/JavaScript source in this contiguous range
- HTML IDs: userLabel, syncState, login, email, password, loginBtn, loginLogoutBtn, loginError, workspace, projectName, projectSwitchLabel, projectSwitch
- CSS classes/selectors: googleapis, gstatic, cloudflare, min, jsdelivr, all, primary, dark, soft, danger, muted, hidden
- JavaScript functions: counterIsStandalone, counterIsIOS, updateCounterInstallControls

Verbatim Code
```text
1: <!doctype html>
2: <html lang="ar" dir="rtl">
3: <head>
4: <meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
5: <meta name="theme-color" content="#102b3f"><link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin><link href="https://fonts.googleapis.com/css2?family=Cairo:wght@400;500;600;700;800;900&display=swap" rel="stylesheet"><link rel="manifest" href="./countflow-counter.webmanifest"><link rel="apple-touch-icon" href="./countflow-counter-180.png"><meta name="apple-mobile-web-app-capable" content="yes"><meta name="apple-mobile-web-app-status-bar-style" content="black-translucent"><meta name="apple-mobile-web-app-title" content="CountFlow"><title>CountFlow | مندوب الجرد</title>
6: <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/7.3.1/css/all.min.css"><link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/sweetalert2@11.26.25/dist/sweetalert2.min.css"><script src="https://cdn.jsdelivr.net/npm/sweetalert2@11.26.25/dist/sweetalert2.all.min.js"></script><script src="https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2"></script><script src="./countflow-core.js"></script>
7: <style>
8: :root{--navy:#111827;--teal:#2563eb;--mint:#eff6ff;--ink:#111827;--muted:#64748b;--line:#e5e7eb;--bg:#f8fafc;--white:#fff;--red:#dc2626;--amber:#b45309;--shadow:0 8px 30px rgba(15,23,42,.05)}
9: *{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--ink);font-family:"Cairo",system-ui,-apple-system,"Segoe UI",sans-serif}button,input,select{font:inherit}button{cursor:pointer;border:0;border-radius:13px;padding:12px 16px;font-weight:700;transition:background-color .18s ease,color .18s ease,box-shadow .18s ease,transform .18s ease}button:hover{transform:translateY(-1px)}button:disabled{opacity:.55;cursor:not-allowed;transform:none}button:focus-visible,input:focus-visible,select:focus-visible,textarea:focus-visible,a:focus-visible{outline:3px solid #93c5fd;outline-offset:2px}.primary{background:var(--teal);color:white}.dark{background:var(--navy);color:white}.soft{background:var(--mint);color:var(--teal)}.danger{background:#fff0f0;color:var(--red)}.muted{color:var(--muted)}.hidden{display:none!important}.sr-only{position:absolute!important;width:1px;height:1px;padding:0;margin:-1px;overflow:hidden;clip:rect(0,0,0,0);white-space:nowrap;border:0}
10: header{background:linear-gradient(120deg,#111827,#1e40af);color:white;padding:calc(17px + env(safe-area-inset-top)) max(16px,calc((100vw - 1080px)/2)) 17px;display:flex;align-items:center;justify-content:space-between;gap:12px;}header small{opacity:.7}main{max-width:1080px;margin:auto;padding:18px 14px calc(124px + env(safe-area-inset-bottom))}.panel{background:white;border:1px solid var(--line);border-radius:22px;padding:18px;box-shadow:var(--shadow);margin-bottom:14px}.login{max-width:420px;margin:9vh auto}.field{display:grid;gap:6px;margin:12px 0}.field label{font-size:13px;color:var(--muted);font-weight:700}.field input,.field select{width:100%;padding:13px;border:1px solid var(--line);border-radius:12px;background:#fff;min-width:0}.row{display:flex;align-items:center;gap:10px;flex-wrap:wrap}.grow{flex:1}.statgrid{display:grid;grid-template-columns:repeat(3,1fr);gap:10px}.stat{background:#f6fafb;border-radius:14px;padding:13px}.stat b{display:block;font-size:22px}.tabs{display:flex;gap:8px;overflow:auto;margin-bottom:14px}.tabs button{white-space:nowrap;background:#e8eef1;color:#4d626f}.tabs button.active{background:var(--navy);color:white}.scanbox{background:linear-gradient(120deg,#111827 0%,#172554 56%,#1e40af 100%);border:1px solid rgba(255,255,255,.08);border-radius:22px;padding:17px;color:#fff;box-shadow:0 12px 34px rgba(15,23,42,.12)}
11: .scanbox-header{align-items:center;gap:12px}.scanbox-header b{display:block;font-size:16px;font-weight:900}.scanbox-header small{display:block;margin-top:3px;color:#dbeafe;font-size:11px;line-height:1.7}
12: .scanbox .scan-input-wrap{display:grid;grid-template-columns:minmax(0,1fr) auto;gap:8px;align-items:stretch}.scanbox .scan-input-wrap input{min-width:0;background:#fff;border:1px solid #dbeafe;border-radius:12px;padding:13px 14px;width:100%;font-size:17px;color:#111827}
13: .camera-toggle{display:inline-grid;place-items:center;flex:0 0 44px;width:44px;min-width:44px;height:44px;padding:0;background:#fff;color:#1d4ed8;border:1px solid rgba(255,255,255,.65);font-size:18px}.camera-toggle[aria-expanded="true"]{background:#dbeafe;color:#1e3a8a}.camera-toggle:disabled{opacity:.7}
14: .camera-stage{position:relative;overflow:hidden;margin-top:13px;border:1px solid rgba(255,255,255,.2);border-radius:16px;background:#081923;min-height:120px}
15: .camera-stage .camera{display:block;width:100%;max-height:min(54vh,380px);aspect-ratio:16/9;object-fit:cover;background:#081923}
16: .camera-frame{position:absolute;inset:20% 20%;border:2px solid rgba(255,255,255,.85);border-radius:14px;box-shadow:0 0 0 999px rgba(8,25,35,.12);pointer-events:none}
17: .camera-status{display:flex;align-items:flex-start;gap:8px;min-height:35px;margin:11px 0 0;padding:9px 11px;border:1px solid rgba(219,234,254,.22);border-radius:12px;background:rgba(255,255,255,.08);color:#e2e8f0;font-size:11px;line-height:1.7}
18: .camera-status:before{content:"";display:block;flex:0 0 8px;width:8px;height:8px;margin-top:5px;border-radius:50%;background:#94a3b8}
19: .camera-status[data-state="active"]:before{background:#4ade80;box-shadow:0 0 0 4px rgba(74,222,128,.14)}
20: .camera-status[data-state="starting"]:before{background:#fbbf24}
21: .camera-status[data-state="error"]:before,.camera-status[data-state="unsupported"]:before{background:#fca5a5}
22: .scan-input-row{display:grid;gap:7px;margin-top:12px}.scan-input-row label{font-size:11px;font-weight:800;color:#dbeafe}
23: @media(max-width:600px){.scanbox{padding:14px;border-radius:18px}.scanbox-header{align-items:flex-start}.scanbox-header b{font-size:14px}.scanbox .scan-input-wrap input{font-size:16px;padding:12px}.camera-toggle{padding:0;font-size:18px}.camera-frame{inset:23% 12%}}
24: @media(prefers-reduced-motion:reduce){.camera-stage,.camera-toggle{transition:none}}.product{display:flex;gap:12px;align-items:center;border-bottom:1px solid var(--line);padding:12px 0}.product img{width:58px;height:58px;object-fit:cover;border-radius:12px;background:#edf2f4}.qty{display:flex;gap:8px;align-items:center}.qty input{width:115px;text-align:center;font-size:24px;font-weight:800;padding:10px;border:1px solid var(--line);border-radius:12px}.toast{position:fixed;bottom:calc(88px + env(safe-area-inset-bottom));left:50%;transform:translateX(-50%);background:#102b3f;color:white;padding:12px 18px;border-radius:30px;z-index:20;box-shadow:var(--shadow);max-width:90vw}.sync{font-size:12px;color:#c8e8df}.sync.off{color:#ffd8a1}.camera{width:100%;max-height:290px;background:#081923;border-radius:14px;object-fit:cover}.itemtitle{font-weight:800}.tag{font-size:11px;padding:4px 8px;border-radius:20px;background:#eaf5f2;color:#087e80}
25: @media(max-width:600px){main{padding:12px 10px calc(124px + env(safe-area-inset-bottom))}.panel{padding:14px;border-radius:16px}.statgrid{grid-template-columns:repeat(3,1fr)}.stat b{font-size:18px}header{padding:calc(13px + env(safe-area-inset-top)) 13px 13px}.qty input{width:90px}}
26: .loc-nav{margin-top:10px;padding:10px 12px;border:1px solid var(--line);border-radius:14px;background:var(--white)}.loc-nav-top{display:flex;flex-direction:column;gap:4px}.loc-nav-label{font-size:10px;color:var(--muted);font-weight:800;margin-top:7px}.loc-nav-path{font-size:12px;font-weight:900;line-height:1.8;overflow-wrap:anywhere}.loc-chips{display:flex;gap:6px;overflow-x:auto;padding:6px 0 2px}.loc-chip{border:1px solid var(--line);border-radius:999px;padding:7px 11px;background:var(--white);font-size:11px;font-weight:800;white-space:nowrap;color:var(--text)}.loc-chip.active{border-color:var(--teal);background:var(--mint);color:var(--teal)}.loc-empty{font-size:11px;color:var(--muted);padding:5px 0}.gamification-summary{border-color:#dbeafe;background:linear-gradient(135deg,#fff 0%,#f8fbff 100%);padding:16px}
27: .gamification-heading{display:flex;align-items:center;gap:12px}
28: .gamification-trophy{width:44px;height:44px;display:grid;place-items:center;border-radius:14px;background:#eff6ff;font-size:23px}
29: .gamification-points{display:flex;align-items:baseline;gap:5px;background:#eff6ff;border:1px solid #dbeafe;border-radius:13px;padding:7px 12px;color:#1d4ed8}
30: .gamification-points b{font-size:23px;line-height:1}
31: .gamification-points small{font-size:11px;font-weight:800}
32: .gamification-progress{margin-top:15px}
33: .gamification-progress-track{height:11px;background:#e2e8f0;border-radius:999px;overflow:hidden}
34: .gamification-progress-fill{height:100%;width:0;background:linear-gradient(90deg,#2563eb,#60a5fa);border-radius:999px;transition:width .35s ease}
35: .gamification-meta{display:flex;justify-content:space-between;gap:8px;flex-wrap:wrap;margin-top:7px;font-size:11px;color:var(--muted)}
36: .gamification-cards{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px}
37: .gamification-mini{border:1px solid var(--line);border-radius:14px;padding:12px;background:#fbfdff}
38: .gamification-mini small{display:block;color:var(--muted);font-size:11px}
39: .gamification-mini b{font-size:20px}
40: .leaderboard-list{display:grid;gap:8px}
41: .leaderboard-row{display:flex;align-items:center;gap:10px;padding:10px 12px;border:1px solid var(--line);border-radius:13px;background:#fff}
42: .leaderboard-row.is-me{border-color:#93c5fd;background:#eff6ff}
43: .leaderboard-rank{flex:0 0 30px;height:30px;display:grid;place-items:center;border-radius:10px;background:#f1f5f9;font-weight:900;color:#334155}
44: .leaderboard-row .leaderboard-name{flex:1;min-width:0}
45: .leaderboard-row .leaderboard-name strong{display:block;overflow-wrap:anywhere}
46: .leaderboard-row .leaderboard-name small{display:block;color:var(--muted);font-size:10px}
47: .leaderboard-score{white-space:nowrap;font-size:12px;font-weight:900;color:#1d4ed8}
48: .badge-list{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:9px}
49: .achievement-badge{border:1px solid var(--line);border-radius:13px;padding:10px;background:#f8fafc}
50: .achievement-badge.earned{border-color:#bfdbfe;background:#eff6ff}
51: .achievement-badge strong{display:block;font-size:12px}
52: .achievement-badge small{display:block;color:var(--muted);font-size:10px;line-height:1.7;margin-top:3px}
53: .achievement-badge .badge-state{font-size:10px;font-weight:800;color:#64748b;margin-top:5px}
54: .achievement-badge.earned .badge-state{color:#1d4ed8}
55: @media(max-width:600px){.gamification-summary{padding:13px}.gamification-cards,.badge-list{grid-template-columns:repeat(2,minmax(0,1fr))}.leaderboard-row{padding:9px}.leaderboard-score{font-size:11px}}
56: @media(prefers-reduced-motion:reduce){.gamification-progress-fill{transition:none}}
57: /* LVE-765 shelf camera MVP */
58: .shelf-camera{margin-top:14px;padding:15px;background:#f8fafc;border:2px dashed #cbd5e1;border-radius:14px;text-align:center}
59: 
60: 
61: 
62: 
63: .shelf-camera-open,.shelf-camera-save{background:#2563eb;color:#fff;padding:11px 20px;border-radius:10px;font-size:14px}
64: .shelf-camera-open{display:grid;place-items:center;width:44px;min-width:44px;height:44px;padding:0;font-size:18px}
65: .shelf-camera-open:disabled,.shelf-camera-save:disabled{opacity:.45;cursor:not-allowed;transform:none}
66: .shelf-camera-hint,.shelf-camera-status{display:block;margin-top:8px;color:#64748b;font-size:11px;line-height:1.7}
67: .shelf-camera-preview{margin-top:13px;text-align:right}
68: .shelf-camera-preview img{display:block;width:100%;max-height:360px;object-fit:contain;background:#0f172a;border-radius:10px}
69: .shelf-image-file-info{padding:7px 2px;color:#475569;font-size:11px;overflow-wrap:anywhere}
70: .shelf-camera-actions{display:grid;grid-template-columns:1fr auto;gap:8px}
71: .shelf-camera-save{background:#059669}
72: .shelf-camera-cancel{background:#e2e8f0;color:#334155;padding:10px 14px;border-radius:10px}
73: @media(max-width:420px){.shelf-camera{padding:12px}.shelf-camera-heading h3{font-size:15px}}
74: 
75: .counter-layout{display:grid;grid-template-columns:minmax(0,1fr);gap:14px;align-items:start}.counter-main{min-width:0}.counter-cart{position:static;max-height:none;overflow:visible}.counter-cart-head{display:flex;align-items:center;gap:8px;justify-content:space-between}.counter-cart-stats{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;margin:12px 0}.counter-cart-stat{background:#f1f5f9;border-radius:12px;padding:10px}.counter-cart-stat small{display:block;color:var(--muted);font-size:10px}.counter-cart-stat b{font-size:20px}.counter-cart-actions{display:grid;grid-template-columns:1fr 1fr;gap:7px}.counter-cart-actions button{padding:9px 10px;font-size:12px}.counter-cart-items{display:grid;gap:8px;margin-top:12px}.counter-cart-item{border:1px solid var(--line);border-radius:12px;padding:10px;background:#fff}.counter-cart-item strong{display:block;font-size:12px;line-height:1.7}.counter-cart-item small{display:block;color:var(--muted);font-size:10px;line-height:1.7}.counter-cart-item .cart-qty{font-weight:900;color:#1d4ed8;white-space:nowrap}.counter-cart-item.pending{border-color:#fcd34d;background:#fffbeb}.counter-cart-item.draft{border-color:#93c5fd;background:#eff6ff}.counter-cart-foot{display:flex;justify-content:space-between;gap:8px;align-items:center;margin-top:10px}.counter-cart-foot button{padding:8px 10px;font-size:11px}.counter-paused-note{padding:10px;border:1px solid #fcd34d;background:#fffbeb;color:#92400e;border-radius:12px;font-size:12px;margin-top:9px}.counter-expected{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:11px 12px;border:1px solid #bfdbfe;border-radius:13px;background:#eff6ff;margin:10px 0}.counter-expected small{display:block;color:#1e40af;font-size:11px}.counter-expected strong{font-size:18px;color:#1e3a8a}.counter-expected button{padding:8px 11px;font-size:11px;white-space:nowrap}.fast-mode-row{display:flex;align-items:center;gap:8px;font-size:12px;font-weight:800;margin-top:12px}.fast-mode-row input{width:18px;height:18px;accent-color:#2563eb}.counter-cart-item.expected{border-color:#bfdbfe;background:#eff6ff}.location-scan-state{font-size:11px;color:#dbeafe;margin-top:3px}.scanbox .scan-input-wrap.location-scan-wrap{grid-template-columns:minmax(0,1fr) auto auto}.scanbox .scan-input-wrap.location-scan-wrap button{white-space:nowrap;padding:9px 12px}@media(max-width:900px){.counter-layout{grid-template-columns:minmax(0,1fr)}.counter-cart{position:static;max-height:none;overflow:visible}}@media(max-width:520px){.scanbox .scan-input-wrap.location-scan-wrap{grid-template-columns:minmax(0,1fr) auto}.scanbox .scan-input-wrap.location-scan-wrap #locationCameraBtn{grid-column:1/-1}}
76:  .counter-optional-fields{margin-top:10px}.counter-optional-fields>summary{cursor:pointer;color:var(--teal);font-size:12px;font-weight:800;padding:8px 2px}
77:  .counter-cart-group-title{font-weight:900;font-size:12px;padding:10px 12px;background:var(--soft);border-radius:10px;margin:10px 0 6px}.counter-cart-location-heading{display:flex;justify-content:space-between;gap:12px;align-items:center;padding:9px 11px;background:var(--surface-2,#edf3f5);border-inline-start:3px solid var(--teal);border-radius:8px;margin:10px 0 5px;font-size:12px}.counter-cart-location-heading span{font-size:10px;opacity:.7}.counter-cart-item{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:9px 11px;border-bottom:1px solid var(--line);font-size:12px}.counter-cart-item>strong{flex:1}.counter-cart-item small{display:block;color:var(--muted);font-size:10px}.counter-cart-item .cart-qty{font-weight:900;white-space:nowrap}.counter-cart-item.pending{opacity:.78}.counter-cart-item.draft{border:1px dashed var(--line);border-radius:8px}
78: .loc-nav-more{margin-top:8px;border-top:1px solid var(--line);padding-top:7px}.loc-nav-more>summary{cursor:pointer;font-size:11px;font-weight:800;color:var(--teal);padding:5px 2px}.loc-nav-more[open]>summary{margin-bottom:7px}
79: .counter-results{display:grid;gap:14px;margin-top:14px}.counter-result-group{display:grid;gap:8px;min-width:0}.counter-result-group-head{display:flex;align-items:center;justify-content:space-between;gap:9px;padding:9px 11px;background:#f1f5f9;border-inline-start:3px solid var(--teal);border-radius:10px}.counter-result-group-head strong{font-size:12px;line-height:1.7;overflow-wrap:anywhere}.counter-result-group-head small{flex:none;color:var(--muted);font-size:10px}.counter-result-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,310px),1fr));gap:9px}.counter-result-card{display:grid;grid-template-columns:84px minmax(0,1fr);gap:11px;align-items:center;min-width:0;border:1px solid var(--line);border-radius:14px;padding:10px;background:#fff;box-shadow:0 2px 10px rgba(15,23,42,.035)}.counter-result-media{width:84px;height:84px;display:grid;place-items:center;overflow:hidden;border-radius:11px;background:#f1f5f9}.counter-result-media img{display:block;width:100%;height:100%;object-fit:cover}.counter-result-body{display:grid;gap:4px;min-width:0}.counter-result-name{font-size:13px;font-weight:900;line-height:1.65;overflow-wrap:anywhere}.counter-result-code{font-size:10px;color:var(--muted);line-height:1.7;overflow-wrap:anywhere;word-break:break-word}.counter-result-meta{display:flex;flex-wrap:wrap;gap:4px 9px;font-size:10px;color:var(--muted)}.counter-result-qty{display:flex;align-items:baseline;justify-content:space-between;gap:8px;margin-top:3px;padding-top:6px;border-top:1px solid #eef2f7}.counter-result-qty strong{font-size:18px;font-weight:900;color:#1d4ed8;white-space:nowrap}.counter-result-qty span{font-size:11px;font-weight:800;color:#475569;overflow-wrap:anywhere;text-align:left}.counter-result-time{font-size:9px;color:#94a3b8}.counter-results-footer{display:flex;justify-content:space-between;align-items:center;gap:9px;margin-top:12px;padding-top:10px;border-top:1px solid var(--line)}.counter-results-footer button{padding:8px 12px;font-size:11px;white-space:nowrap}
80: @media(max-width:520px){.counter-result-grid{grid-template-columns:minmax(0,1fr)}.counter-result-card{grid-template-columns:68px minmax(0,1fr);gap:9px;padding:9px}.counter-result-media{width:68px;height:68px}.counter-result-name{font-size:12px}.counter-result-qty strong{font-size:17px}.counter-results-footer{align-items:flex-start;flex-direction:column}.counter-results-footer button{width:100%}}
81: 
82: .today-view{display:grid;gap:14px}
83: .today-hero{display:grid;grid-template-columns:minmax(0,1fr) auto;gap:16px;align-items:center;padding:21px;border-radius:22px;background:linear-gradient(125deg,#111827 0%,#172554 58%,#1e40af 100%);color:#fff;box-shadow:0 16px 36px rgba(15,23,42,.13);border:1px solid rgba(255,255,255,.1)}
84: .today-kicker{font-size:10px;font-weight:900;letter-spacing:.12em;color:#f4d58a}
85: .today-hero h1{font-size:25px;line-height:1.4;margin:4px 0 3px;font-weight:900}
86: .today-hero p{margin:0;color:#dbeafe;font-size:12px;line-height:1.9;max-width:620px}
87: .today-stats{display:grid;grid-template-columns:repeat(3,minmax(72px,1fr));gap:8px}
88: .today-stat{min-width:72px;padding:10px 12px;border:1px solid rgba(255,255,255,.16);border-radius:14px;background:rgba(255,255,255,.08);text-align:center}
89: .today-stat small{display:block;color:#dbeafe;font-size:10px;font-weight:700}.today-stat b{display:block;color:#fff;font-size:23px;line-height:1.4}
90: .today-membership-label{display:block;margin-top:8px;color:#64748b;font-size:11px;font-weight:800}
91: .today-message{min-height:0;color:#64748b;font-size:12px}
92: .today-sections{display:grid;gap:15px}.today-section{display:grid;gap:9px}
93: .today-section-head{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:0 3px}
94: .today-section-head h2{margin:0;font-size:15px;font-weight:900;color:#111827}.today-section-head span{font-size:11px;color:#64748b}
95: .today-cards{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px}
96: .today-card{position:relative;display:grid;gap:10px;min-width:0;padding:15px;border-radius:18px;background:#fff;border:1px solid #e2e8f0;box-shadow:0 5px 18px rgba(15,23,42,.035);overflow:hidden}
97: .today-card:before{content:"";position:absolute;inset:0 auto 0 0;width:3px;background:#d4a94e}
98: .today-card.is-ongoing:before{background:#2563eb}.today-card.is-planned{background:#fbfcfe}
99: .today-card-top{display:flex;justify-content:space-between;align-items:center;gap:8px}
100: .today-card-status{display:inline-flex;align-items:center;gap:5px;padding:4px 9px;border-radius:999px;background:#eff6ff;color:#1d4ed8;font-size:10px;font-weight:900}
101: .today-card-status.is-planned{background:#fff7e6;color:#9a6700}.today-card-status.is-paused{background:#fff7ed;color:#9a3412}.today-card-status.is-review{background:#f1f5f9;color:#475569}
102: .today-card h3{margin:0;font-size:16px;font-weight:900;line-height:1.6;overflow-wrap:anywhere;color:#111827}
103: .today-card-meta{display:flex;flex-wrap:wrap;gap:5px 12px;color:#64748b;font-size:11px;line-height:1.8}.today-card-meta span{display:inline-flex;align-items:center;gap:5px}
104: .today-card-action{width:100%;padding:10px 13px;background:#111827;color:#fff;border-radius:12px;font-size:12px}
105: .today-card-action.is-ready{background:linear-gradient(110deg,#1e3a8a,#2563eb)}.today-card-action.is-locked{background:#f1f5f9;color:#64748b}
106: .today-empty{padding:28px 18px;text-align:center;border:1px dashed #cbd5e1;border-radius:18px;background:#fff;color:#64748b}
107: .today-empty strong{display:block;color:#334155;font-size:14px;margin-bottom:5px}
108: .counter-workbench-toolbar{display:flex;align-items:center;justify-content:space-between;gap:10px;margin-bottom:12px}
109: .counter-workbench-toolbar button{padding:9px 12px;font-size:12px}
110: .counter-workbench-name{font-size:12px;color:#64748b;font-weight:800;overflow-wrap:anywhere;text-align:left}
111: @media(max-width:700px){.today-hero{grid-template-columns:1fr;padding:17px}.today-hero h1{font-size:22px}.today-stats{grid-template-columns:repeat(3,minmax(0,1fr))}.today-card{padding:13px}.today-cards{grid-template-columns:1fr}}
112: @media(max-width:380px){.today-stat{padding:8px 5px}.today-stat b{font-size:19px}.today-card h3{font-size:14px}}
113: @media(prefers-reduced-motion:reduce){.today-card,.today-card-action{transition:none}}
114: 
115: .tabs{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:8px}.tabs button{min-width:0;white-space:normal;line-height:1.4}
116: .counter-recount-disclosure{margin:12px 0;border:1px solid var(--line);border-radius:14px;background:var(--white);padding:12px}.counter-recount-disclosure>summary{cursor:pointer;font-weight:700;color:var(--navy);list-style:none}.counter-recount-disclosure>summary::-webkit-details-marker{display:none}.counter-recount-disclosure[open]>summary{margin-bottom:10px}
117: .today-completed-link{margin-top:12px}.completed-operations-list{display:grid;gap:10px;margin-top:12px}.completed-operation-card{display:flex;gap:12px;align-items:center;width:100%;text-align:right;padding:14px;border:1px solid var(--line);border-radius:14px;background:#fff;cursor:pointer}.completed-operation-card:hover{border-color:#c6a45c;background:#fffdf8}.completed-operation-card strong{display:block;color:var(--navy)}.completed-operation-card small{display:block;color:var(--muted);margin-top:4px;line-height:1.6}.completed-operation-mark{width:38px;height:38px;display:grid;place-items:center;border-radius:12px;background:#f8f2e3;color:#9b7a32;flex:0 0 auto}
118: .account-profile-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px;margin:16px 0}.account-profile-grid>div{padding:12px;border:1px solid var(--line);border-radius:12px;min-width:0}.account-profile-grid small{display:block;color:var(--muted);font-size:11px;margin-bottom:6px}.account-profile-grid strong{display:block;overflow-wrap:anywhere;color:var(--navy)}
119: @media(max-width:560px){.tabs{grid-template-columns:repeat(2,minmax(0,1fr))}.account-profile-grid{grid-template-columns:1fr}}
120: 
121: /* ERP operational-app navigation contract: persistent, equal-width, icon-first bottom tabs. */
122: .counter-bottom-nav{position:fixed;inset-inline:0;bottom:0;z-index:30;display:flex;align-items:center;justify-content:space-around;gap:0;min-height:64px;padding:4px 4px max(10px,env(safe-area-inset-bottom));border-top:1px solid #f1f5f9;background:#fff;box-shadow:0 -4px 16px rgba(15,23,42,.06)}
123: .counter-bottom-nav button{flex:1 1 0;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:3px;min-width:0;min-height:58px;padding:6px 1px;border:0;border-radius:0;background:transparent;color:#94a3b8;font-size:10px;font-weight:800;line-height:1.2;transition:color .18s ease,transform .18s ease}
124: .counter-bottom-nav button i{font-size:19px;line-height:1}
125: .counter-bottom-nav button span{display:block;max-width:100%;text-align:center;white-space:normal;overflow-wrap:anywhere}
126: .counter-bottom-nav button.active{background:transparent;color:#2563eb}
127: /* Keep modal dialogs above the operational navigation. */
128: .swal2-container{z-index:1200!important}
129: .counter-bottom-nav button:active{transform:scale(.96)}
130: .counter-bottom-nav button:focus-visible{outline:2px solid #2563eb;outline-offset:-2px}
131: @media(max-width:380px){.counter-bottom-nav button{font-size:9px}.counter-bottom-nav button i{font-size:16px}}
132: .counter-install-card{margin-top:14px;padding:14px;border:1px solid #dbeafe;border-radius:16px;background:linear-gradient(135deg,#fff 0%,#f8fbff 100%)}
133: .counter-install-card strong{display:block;font-size:13px;color:#1e3a8a}
134: .counter-install-action{display:flex;align-items:center;justify-content:center;gap:9px;width:100%;margin-top:10px;padding:12px 14px;border:1px solid #1d4ed8;border-radius:12px;background:#2563eb;color:#fff;box-shadow:0 6px 16px rgba(37,99,235,.16)}
135: .counter-install-action i{font-size:16px}
136: .counter-install-action:active{transform:scale(.98)}
137: .counter-install-note{display:block;margin:8px 0 0;color:#64748b;font-size:11px;line-height:1.8}
138: 
139: /* LVE-846: compact, keyboard-accessible product search suggestions. */
140: .counter-search-results{display:grid;gap:6px;margin-top:7px;max-height:260px;overflow:auto;overscroll-behavior:contain;border:1px solid var(--line);border-radius:12px;padding:6px;background:var(--white,#fff)}
141: .counter-search-result{display:flex;align-items:center;justify-content:space-between;gap:10px;width:100%;min-width:0;text-align:right;padding:10px 11px;border:1px solid transparent;border-radius:9px;background:#f8fafc;color:var(--text,#172033);cursor:pointer}
142: .counter-search-result:hover,.counter-search-result:focus-visible{border-color:#93c5fd;background:#eff6ff;outline:2px solid transparent}
143: .counter-search-result-main{display:grid;gap:3px;min-width:0}
144: .counter-search-result-main strong,.counter-search-result-main small{overflow-wrap:anywhere;word-break:break-word}
145: .counter-search-result-main strong{font-size:12px;line-height:1.6}
146: .counter-search-result-main small{font-size:10px;color:var(--muted,#64748b);line-height:1.5}
147: .counter-search-result-unit{flex:none;max-width:90px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;font-size:10px}
148: .counter-search-status{display:block;margin-top:5px;color:var(--muted,#64748b);font-size:10px;line-height:1.6}
149: @media(prefers-reduced-motion:reduce){.counter-search-result{scroll-behavior:auto}}
150: 
151: </style></head>
152: <body>
153: <header><div><b>CountFlow</b><br><small>محطة الجرد الميداني</small></div><div style="text-align:left"><div id="userLabel">غير متصل</div><div class="sync" id="syncState">● اتصال مباشر</div></div></header>
154: <main>
155: <section id="login" class="panel login"><h2>تسجيل دخول المندوب</h2><div class="field"><label>اسم المستخدم / البريد</label><input id="email" autocomplete="username" placeholder="البريد الإلكتروني"></div><div class="field"><label>كلمة المرور</label><input id="password" type="password" autocomplete="current-password"></div><button class="primary" style="width:100%" id="loginBtn">دخول آمن</button><div class="counter-install-card"><strong>تثبيت تطبيق CountFlow على الجهاز</strong><button type="button" class="counter-install-action" data-counter-install><i class="fa-solid fa-download" aria-hidden="true"></i><span>تثبيت التطبيق</span></button><small class="counter-install-note hidden" data-counter-install-note role="status" aria-live="polite"></small></div><button id="loginLogoutBtn" type="button" class="soft hidden" style="width:100%;margin-top:8px">تبديل الحساب / تسجيل الخروج</button><p class="muted" id="loginError" role="alert" aria-live="assertive"></p></section>
156: <section id="workspace" class="hidden">
157: <div class="panel"><div class="row"><div class="grow"><div class="muted">مساحة العمل</div><b id="projectName">—</b><label id="projectSwitchLabel" class="today-membership-label hidden" for="projectSwitch">ملف التكليف</label><select id="projectSwitch" class="hidden" aria-label="اختيار ملف التكليف" style="max-width:260px;padding:7px;border:1px solid var(--line);border-radius:10px;margin-top:7px"></select><div class="muted" id="sessionName">لا توجد عملية محددة</div><div id="operationSwitchWrap" class="hidden" style="margin-top:8px"><label for="operationSwitch" class="muted">العملية المسندة إليك</label><select id="operationSwitch" aria-label="العملية المسندة إليك" style="max-width:100%;padding:8px;border:1px solid var(--line);border-radius:10px"></select></div></div><div class="row" style="align-items:center"><span class="tag" id="sessionStatus">بانتظار الإسناد</span><button type="button" class="danger" id="headerLogoutBtn">خروج</button></div></div>
158:  <div class="statgrid" style="margin-top:14px"><div class="stat"><small>عملياتي</small><b id="myCount">0</b></div><div class="stat"><small>قيد المزامنة</small><b id="queueCount">0</b></div><div class="stat"><small>زمن الاستجابة</small><b id="latency">—</b></div></div></div>
159: 
160: <section id="todayView" class="today-view hidden" aria-labelledby="todayTitle">
161:  <div class="today-hero">
162:   <div><span class="today-kicker">COUNTFLOW · WORKSPACE</span><h1 id="todayTitle">عمليات اليوم</h1></div>
163:   <div class="today-stats" aria-label="ملخص عملياتك"><div class="today-stat"><small>اليوم</small><b id="todayCount">0</b></div><div class="today-stat"><small>مستمرة</small><b id="ongoingCount">0</b></div><div class="today-stat"><small>بانتظار البدء</small><b id="plannedCount">0</b></div></div>
164:  </div>
165:  <p id="todayMessage" class="today-message" role="status" aria-live="polite"></p>
166:  <div id="todaySections" class="today-sections"></div><button type="button" id="openCompletedFromTodayBtn" class="soft today-completed-link">العمليات المكتملة</button>
167:  <div id="todayEmpty" class="today-empty hidden"><strong>لا توجد عملية مسندة تبدأ اليوم</strong></div>
168: </section>
169: <!-- Developer note: the count ledger is append-only; corrections are new recount events, and local draft operations never delete queued or committed entries. -->
170:  <div id="counterWorkbench" class="hidden">
171:  <div class="counter-workbench-toolbar"><button type="button" id="backToTodayBtn" class="soft"><i class="fa-solid fa-arrow-right" aria-hidden="true"></i> عمليات اليوم</button><div id="workbenchOperationLabel" class="counter-workbench-name"></div></div>
172: 
173: <div id="tab-count"><div id="counterNoSessionHint" class="panel hidden">لا توجد عملية محددة. افتح عملية نشطة مسندة إليك من «عمليات اليوم» لتمكين حقول العد والكاميرا.</div><div class="counter-layout"><div class="counter-main">
174: <div class="scanbox" aria-labelledby="scanHeading">
175:  <div class="row scanbox-header">
176:   <div class="grow"><b id="scanHeading">المسح الفوري</b></div>
177:   <button class="camera-toggle" id="cameraBtn" type="button" aria-label="فتح كاميرا كود الصنف" aria-controls="video" aria-expanded="false"><i class="fa-solid fa-camera" aria-hidden="true"></i></button>
178:  </div>
179:  <div class="camera-stage hidden" id="cameraStage">
180:   <video id="video" class="camera" playsinline muted autoplay aria-label="معاينة كاميرا قراءة الباركود"></video>
181:   <span class="camera-frame" aria-hidden="true"></span>
182:  </div>
183:  <p class="camera-status hidden" id="cameraStatus" data-state="idle" role="status" aria-live="polite"></p>
184:  <div class="scan-input-row">
185:   <label for="locationBarcode">كود الموقع / الرف</label>
186:   <div class="scan-input-wrap location-scan-wrap"><input id="locationBarcode" placeholder="كود الموقع" autocomplete="off" inputmode="text"><button class="primary" id="findLocationBtn" type="button">تحديد الموقع</button><button class="camera-toggle" id="locationCameraBtn" type="button" aria-label="فتح كاميرا كود الموقع" aria-controls="video" aria-expanded="false"><i class="fa-solid fa-camera" aria-hidden="true"></i></button></div>
187:   <small id="locationScanState" class="location-scan-state" role="status" aria-live="polite"></small>
188:  </div>
189:  <div class="scan-input-row">
190:   <label for="barcode">باركود أو اسم الصنف / SKU</label>
191:   <div class="scan-input-wrap"><input id="barcode" placeholder="امسح باركود أو اكتب اسم الصنف أو SKU" autocomplete="off" inputmode="text" aria-controls="productSearchResults" aria-expanded="false"><button class="primary" id="findBtn" type="button">بحث الصنف</button></div>
192:   <div id="productSearchResults" class="counter-search-results hidden" role="group" aria-label="نتائج البحث عن الأصناف" aria-busy="false"></div>
193:   <small id="productSearchStatus" class="counter-search-status hidden" role="status" aria-live="polite"></small>
194:  </div>
195:  <details class="counter-optional-fields"><summary><i class="fa-solid fa-camera" aria-hidden="true"></i> صورة الرف (اختياري)</summary><section id="shelf-camera-container" class="shelf-camera" aria-labelledby="shelf-camera-title">
196:  <div class="shelf-camera-heading">
197:   <div><h3 id="shelf-camera-title" class="sr-only">صورة الرف</h3></div>
198:   
199:  </div>
200:  <input type="file" id="shelf-image-input" accept="image/*" capture="environment" hidden>
201:  <button type="button" id="shelf-camera-button" class="shelf-camera-open" aria-label="التقاط صورة للرف"><i class="fa-solid fa-camera" aria-hidden="true"></i></button>
202:  <small id="shelf-camera-hint" class="sr-only shelf-camera-hint" aria-live="polite"></small>
203:  <div id="shelf-camera-preview" class="shelf-camera-preview hidden">
204:   <img id="shelf-preview-image" alt="معاينة صورة الرف المختارة">
205:   <div id="shelf-image-file-info" class="shelf-image-file-info"></div>
206:   <div class="shelf-camera-actions">
207:    <button type="button" id="shelf-upload-button" class="shelf-camera-save" disabled>تأكيد وحفظ الصورة</button>
208:    <button type="button" id="shelf-cancel-button" class="shelf-camera-cancel">إلغاء</button>
209:   </div>
210:  </div>
211:  <p class="shelf-camera-privacy" role="note">تنبيه خصوصية: صور الرف محفوظة في مخزن خاص، ويشاهدها المشرف المخوّل عبر رابط مؤقت. لا تلتقط صور أشخاص أو مستندات أو بيانات حساسة.</p>
212:  <p id="shelf-camera-status" class="shelf-camera-status" role="status" aria-live="polite"></p>
213: </section></details>
214: 
215: <div class="loc-nav">
216:  <div class="loc-nav-top"><span class="loc-nav-label">الموقع النشط</span><strong id="locBreadcrumb" class="loc-nav-path">لم يتم تحديد موقع</strong></div>
217:  <details class="loc-nav-more">
218:   <summary>تغيير الموقع من القائمة</summary>
219:   <span class="loc-nav-label">المواقع في المستوى نفسه</span><div id="locSiblings" class="loc-chips"><span class="loc-empty">لا توجد مواقع مجاورة</span></div>
220:   <span class="loc-nav-label">المواقع الفرعية</span><div id="locChildren" class="loc-chips"><span class="loc-empty">لا توجد مواقع فرعية محددة</span></div>
221:  </details>
222: </div></div>
223: <div class="panel" id="productPanel"><div class="muted">الصنف المحدد</div><div class="muted" style="padding:22px 0;text-align:center" id="emptyProduct">لا يوجد صنف محدد.</div><div id="productInfo" class="hidden"><div class="product"><img id="productImage" alt=""><div class="grow"><div class="itemtitle" id="productName"></div><small class="muted" id="productMeta"></small></div><span class="tag" id="productUnit"></span></div><div class="field hidden" aria-hidden="true"><label>موقع الجرد (الرف / القسم)</label><select id="location" tabindex="-1"></select></div><div class="field"><label>الوحدة التي يتم العد بها</label><select id="unit"></select><small id="unitConversionHint" class="muted hidden" aria-hidden="true"></small></div><div id="expectedPanel" class="counter-expected hidden" aria-live="polite"><div><small>الرصيد المتوقع (للمراجعة فقط)</small><strong id="expectedValue">—</strong></div></div><div class="field"><label>الكمية المعدودة</label><div class="qty"><button class="soft" id="minus">−</button><input id="quantity" type="number" inputmode="decimal" min="0" step="any" value="1"><button class="soft" id="plus">+</button></div></div><details class="counter-optional-fields"><summary>تفاصيل إضافية (اختياري)</summary><div class="field"><label>ملاحظة</label><input id="note" placeholder="حالة العبوة أو ملاحظة..."></div><div class="field"><label>صورة دليل العد (حتى 5MB)</label><input id="evidenceFile" type="file" accept="image/jpeg,image/png,image/webp" capture="environment"></div></details><button class="primary" style="width:100%;padding:16px" id="saveBtn">تسجيل الكمية ومتابعة الصنف التالي</button></div></div>
224: <div class="panel"><div class="row"><b class="grow">حالة الإسناد</b><span class="tag">لا يتم تعديل المخزون</span></div><p class="muted" id="assignmentHint">—</p><small class="muted" id="queueBarrierState" style="display:block;margin-top:8px">بانتظار تأكيد اكتمال مزامنة عمليات هذا الجهاز.</small></div><div class="panel counter-session-controls"><div class="row"><b class="grow">التحكم في جلسة العد</b><span class="tag">هذا الجهاز</span></div><div class="fast-mode-row"><input id="fastMode" type="checkbox"><label for="fastMode">وضع الإدخال السريع</label></div>
225: <div id="counterPausedNote" class="counter-paused-note hidden" role="status">الإدخال متوقف على هذا الجهاز. لن تُسجل كميات جديدة حتى الاستئناف.</div>
226: <div class="counter-cart-actions" style="margin-top:10px"><button type="button" class="dark" id="pauseCounterBtn">إيقاف مؤقت</button><button type="button" class="primary hidden" id="resumeCounterBtn">استئناف</button><button type="button" class="danger" id="clearCounterDraftBtn">مسح المسودة</button><button type="button" class="soft" id="openFullHistoryBtn">السجل الكامل</button></div>
227: </div>
228: </div>
229: </div>
230: </div>
231: <details id="recountTasksDisclosure" class="counter-recount-disclosure"><summary>مهام إعادة العد المسندة إليّ</summary><div id="tab-recounts"><div class="panel"><div class="row"><b class="grow">مهام إعادة العد المسندة إليّ</b><button class="soft" id="refreshRecounts">تحديث</button></div><div id="recountTaskList" class="muted">جارٍ تحميل المهام…</div></div></div></details>
232: <div id="tab-history" class="hidden"><aside class="panel counter-cart" id="counterCart" aria-labelledby="counterCartTitle">
233:  <div class="counter-cart-head"><b id="counterCartTitle">سلة العملية الحالية</b><span class="tag" id="counterCartStatus">متصل بالعملية</span></div>
234:  
235:  <div class="counter-cart-stats"><div class="counter-cart-stat"><small>إدخالات محفوظة</small><b id="cartSavedCount">0</b></div><div class="counter-cart-stat"><small>بانتظار المزامنة</small><b id="cartPendingCount">0</b></div></div>
236:  <div class="counter-cart-stat"><small>إجمالي الجلسة بوحدات الأساس</small><b id="cartQuantitySummary">—</b><small id="cartTotalsState">—</small></div>
237:  <div class="counter-cart-items" id="counterCartItems"><div class="muted" style="font-size:12px;text-align:center;padding:16px">لم يتم تسجيل عمليات في هذه الجلسة بعد.</div></div>
238:  <div class="counter-cart-foot"><small class="muted" id="cartRangeLabel">لا توجد إدخالات بعد</small><button type="button" class="soft" id="loadMoreCartBtn" disabled>تحميل الأقدم</button></div>
239:  
240:  
241:  
242: </aside><div class="panel"><div class="row"><b class="grow">نتائج الجرد المحفوظة</b><button class="soft" id="syncBtn">مزامنة الآن</button></div><div id="historyList" class="counter-results" aria-live="polite"><div class="muted">لا توجد عمليات بعد.</div></div><div class="counter-results-footer"><small class="muted" id="historyRangeLabel">لا توجد إدخالات بعد</small><button type="button" class="soft" id="loadMoreHistoryBtn" disabled>تحميل نتائج أخرى</button></div><div id="queueIssues" class="muted" style="margin-top:12px"></div></div></div>
243: <div id="tab-completed" class="hidden">
244:  <div id="completedOperationsPanel" class="panel">
245:   <div class="row"><b class="grow">العمليات التي أُغلقت وأُنجزت وكانت مسندة إليك</b><button type="button" class="soft" id="refreshCompletedOperations">تحديث</button></div>
246:   <div id="completedOperationsList" class="completed-operations-list" aria-live="polite"><div class="muted">جارٍ تحميل العمليات المكتملة…</div></div>
247:  </div>
248:  <div id="completedResultsPanel" class="panel hidden">
249:   <div class="row"><button type="button" class="soft" id="completedResultsBackBtn">العودة للعمليات المكتملة</button><b class="grow" id="completedResultsTitle">نتائج العملية</b></div>
250:   <p class="muted" id="completedResultsSummary">عرض تاريخي للقراءة فقط.</p>
251:   <div id="completedResultsList" class="counter-results" aria-live="polite"><div class="muted">اختر عملية لعرض نتائجها.</div></div>
252:   <div class="counter-results-footer"><small class="muted" id="completedResultsRangeLabel">لا توجد إدخالات</small><button type="button" class="soft" id="completedLoadMoreBtn" disabled>تحميل نتائج أخرى</button></div>
253:  </div>
254: </div>
255: <div id="tab-account" class="hidden">
256:  <div class="panel">
257:   <div class="row"><b class="grow">حسابي</b><span class="pill">ملف شخصي</span></div>
258:   <div class="account-profile-grid">
259:    <div><small>الاسم</small><strong id="accountName">—</strong></div>
260:    <div><small>البريد الإلكتروني</small><strong id="accountEmail">—</strong></div>
261:    <div><small>الدور</small><strong id="accountRole">—</strong></div>
262:    <div><small>حالة العضوية</small><strong id="accountMembershipStatus">—</strong></div>
263:    <div><small>المشروع</small><strong id="accountProject">—</strong></div>
264:    <div><small>حالة الجهاز</small><strong id="accountDevice">—</strong></div>
265:    <div><small>الاتصال</small><strong id="accountConnection">—</strong></div>
266:    <div><small>آخر مزامنة ناجحة على هذا الجهاز</small><strong id="accountLastSync">—</strong></div>
267:    <div><small>عمليات تنتظر المزامنة</small><strong id="accountPendingQueue">0</strong></div>
268:    <div><small>العملية المفتوحة</small><strong id="accountCurrentOperation">—</strong></div>
269:   </div>
270:   
271:   <div class="counter-install-card"><strong>تثبيت التطبيق على هذا الجهاز</strong><button type="button" class="counter-install-action" data-counter-install><i class="fa-solid fa-download" aria-hidden="true"></i><span>تثبيت التطبيق</span></button><small class="counter-install-note hidden" data-counter-install-note role="status" aria-live="polite"></small></div>
272:   <button type="button" class="danger" id="accountLogoutBtn">تسجيل الخروج</button>
273:  </div>
274: </div>
275: </div><!-- /#counterWorkbench -->
276: <nav id="counterBottomNav" class="counter-bottom-nav hidden" aria-label="التنقل الرئيسي لمسؤول الجرد">
277:  <button type="button" class="active" data-tab="today" aria-controls="todayView" aria-current="page"><i class="fa-solid fa-calendar-day" aria-hidden="true"></i><span>اليوم</span></button>
278:  <button type="button" data-tab="count" aria-controls="tab-count"><i class="fa-solid fa-barcode" aria-hidden="true"></i><span>الجرد</span></button>
279:  <button type="button" data-tab="history" aria-controls="tab-history"><i class="fa-solid fa-basket-shopping" aria-hidden="true"></i><span>السلة</span></button>
280:  <button type="button" data-tab="completed" aria-controls="tab-completed"><i class="fa-solid fa-circle-check" aria-hidden="true"></i><span>العمليات المكتملة</span></button>
281:  <button type="button" data-tab="account" aria-controls="tab-account"><i class="fa-solid fa-user" aria-hidden="true"></i><span>حسابي</span></button>
282: </nav>
283: </section></main><div id="toast" class="toast hidden" role="status" aria-live="polite"></div>
284: <script>
285: (() => {
286: const URL=window.CF_Core.SUPABASE_URL;
287: const KEY=window.CF_Core.PUBLISHABLE_KEY;
288: const sb=window.CF_Core.createClient({auth:{persistSession:true,autoRefreshToken:true,detectSessionInUrl:true}});
289: const $=id=>document.getElementById(id);
290: let deferredCounterInstallPrompt=null;
291: let counterInstallConfirmed=false;
292: function counterIsStandalone(){
293:  return counterInstallConfirmed||!!((window.matchMedia&&window.matchMedia('(display-mode: standalone)').matches)||window.navigator.standalone===true);
294: }
295: function counterIsIOS(){
296:  const ua=window.navigator.userAgent||'';
297:  return /iPad|iPhone|iPod/.test(ua)||(window.navigator.platform==='MacIntel'&&window.navigator.maxTouchPoints>1);
298: }
299: function updateCounterInstallControls(){
300:  const installed=counterIsStandalone(),ios=counterIsIOS();
```

# Section 1: Document Bootstrap, Design System & Counter Workbench Markup

**Line Range:** Lines 1 to 300 (Total: 300 lines)
**Purpose:** Defines the HTML document shell, shared visual system, responsive styles, and the upper counter workbench interface.
**Contents:**
- HTML IDs: `#appHeader`, `#login`, `#email`, `#password`, `#loginBtn`, `#loginLogoutBtn`, `#loginError`, `#workspace`, `#counterThinShell`, `#counterShellOperationName`
- HTML/CSS classes: `.panel`, `.login`, `.field`, `.primary`, `.counter-install-card`, `.counter-install-action`, `.fa-solid`, `.fa-download`, `.counter-install-note`, `.hidden`
- CSS selectors: .scanbox-header, .camera-toggle, .camera-stage, .camera-frame, .camera-status, .scan-input-row, .loc-nav, .gamification-heading

---

## Verbatim Code

`````text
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
75: .counter-layout{display:grid;grid-template-columns:minmax(0,1fr);gap:14px;align-items:start}.counter-main{min-width:0}.counter-session-actions{display:grid;grid-template-columns:1fr 1fr;gap:7px}.counter-session-actions button{padding:9px 10px;font-size:12px}.counter-paused-note{padding:10px;border:1px solid #fcd34d;background:#fffbeb;color:#92400e;border-radius:12px;font-size:12px;margin-top:9px}.counter-expected{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:11px 12px;border:1px solid #bfdbfe;border-radius:13px;background:#eff6ff;margin:10px 0}.counter-expected small{display:block;color:#1e40af;font-size:11px}.counter-expected strong{font-size:18px;color:#1e3a8a}.counter-expected button{padding:8px 11px;font-size:11px;white-space:nowrap}.fast-mode-row{display:flex;align-items:center;gap:8px;font-size:12px;font-weight:800;margin-top:12px}.fast-mode-row input{width:18px;height:18px;accent-color:#2563eb}.fast-mode-badge{display:inline-flex;align-items:center;padding:4px 9px;border-radius:999px;background:#dcfce7;color:#166534;font-size:10px;font-weight:900;letter-spacing:.02em}.fast-mode-badge[data-mode="off"]{background:#e2e8f0;color:#475569}.fast-mode-hint{display:block;margin-top:5px;color:#dbeafe;font-size:10px;line-height:1.7}.location-scan-state{font-size:11px;color:#dbeafe;margin-top:3px}.counter-sequence-actions{display:flex;gap:8px;flex-wrap:wrap;margin-top:8px}.counter-sequence-actions button{padding:8px 12px;font-size:11px}@media(max-width:900px){.counter-layout{grid-template-columns:minmax(0,1fr)}}
76:  .counter-optional-fields{margin-top:10px}.counter-optional-fields>summary{cursor:pointer;color:var(--teal);font-size:12px;font-weight:800;padding:8px 2px}
77:  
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
108: 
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
127: /* SweetAlert confirmations must layer above My Log detail dialogs and bottom navigation. */
128: .swal2-container{z-index:1300!important}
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
151: .my-log-groups{display:grid;gap:14px}.my-log-group{display:grid;gap:10px;min-width:0}.my-log-group-head{display:flex;justify-content:space-between;align-items:center;gap:8px;padding:9px 11px;color:#1e293b;background:#f1f5f9;border-inline-start:3px solid #2563eb;border-radius:10px;font-size:12px;font-weight:900}.my-log-group-head small{font-size:10px;font-weight:700;color:#64748b}
152: .my-log-shelf-group{display:grid;gap:8px;padding-inline:9px;min-width:0}.my-log-shelf-head{display:flex;justify-content:space-between;align-items:center;gap:8px;padding:4px 3px;color:#475569;font-size:11px;font-weight:900}.my-log-shelf-head small{font-size:10px;font-weight:700;color:#94a3b8}
153: .my-log-cards{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:9px}.my-log-card{display:grid;grid-template-columns:64px minmax(0,1fr);align-items:center;gap:10px;min-width:0;width:100%;padding:10px;border:1px solid #e2e8f0;border-radius:15px;background:#fff;text-align:right;color:#172033;cursor:pointer}.my-log-card img{width:64px;height:64px;border-radius:11px;object-fit:cover;background:#f1f5f9}.my-log-card-main{display:grid;gap:4px;min-width:0}.my-log-card-main strong{font-size:12px;line-height:1.5;overflow-wrap:anywhere}
154: .my-log-card-main small{font-size:10px;color:#64748b;line-height:1.5;overflow-wrap:anywhere}.my-log-card-location{font-size:10px;color:#64748b;line-height:1.6;overflow-wrap:anywhere}.my-log-card-total{font-size:17px;font-weight:900;color:#0f172a;font-variant-numeric:tabular-nums}.my-log-card-breakdown{font-size:10px;color:#475569;line-height:1.6}
155: .my-log-card.duplicate-card{background-color:#fef3c7;border:2px solid #dc2626}.my-log-warning{display:inline-block;margin-inline-start:5px;color:#b91c1c;font-size:1.15em;line-height:1;vertical-align:middle}
156: .my-log-pending{padding:8px 10px;border-radius:10px;background:#fff7ed;color:#9a3412;font-size:11px}
157: .my-log-unknown-list{display:grid;gap:7px;margin:9px 0}
158: .my-log-unknown-row{padding:10px;border:1px solid #dc2626;border-inline-start:4px solid #dc2626;border-radius:11px;background:#fff7cc;color:#7f1d1d}
159: .my-log-unknown-row.is-resolved{background:#f0fdf4;border-color:#15803d;border-inline-start-color:#15803d;color:#166534}
160: .my-log-unknown-code{font-weight:900;color:#991b1b;overflow-wrap:anywhere}
161: .my-log-unknown-row.is-resolved .my-log-unknown-code{color:#166534}
162: .my-log-unknown-meta{display:flex;gap:7px;flex-wrap:wrap;margin-top:4px;font-size:10px;line-height:1.7}
163: .my-log-unknown-state{display:inline-flex;padding:2px 7px;border-radius:99px;background:#fee2e2;color:#991b1b;font-size:10px;font-weight:900}
164: .my-log-unknown-row.is-resolved .my-log-unknown-state{background:#dcfce7;color:#166534}
165: .my-log-unknown-warning{font-weight:900;color:#991b1b}.my-log-empty{padding:28px 14px;text-align:center;color:#64748b;border:1px dashed #cbd5e1;border-radius:15px;background:#fff}
166: .my-log-modal{position:fixed;inset:0;z-index:1250;display:grid;place-items:center;padding:12px;background:rgba(15,23,42,.55)}.my-log-modal.hidden{display:none}.my-log-dialog{width:min(620px,100%);max-height:min(88dvh,820px);overflow:auto;border-radius:18px;background:#fff;box-shadow:0 24px 70px rgba(15,23,42,.3);padding:15px}
167: .my-log-dialog-head{display:flex;justify-content:space-between;align-items:center;gap:10px;padding-bottom:10px;border-bottom:1px solid #e2e8f0}.my-log-detail-product{display:grid;grid-template-columns:94px minmax(0,1fr);gap:12px;align-items:center;margin:12px 0}
168: .my-log-detail-product img{width:94px;height:94px;object-fit:cover;border-radius:13px;background:#f1f5f9}.my-log-detail-product strong{display:block;font-size:15px;line-height:1.6}.my-log-detail-product small{display:block;color:#64748b;font-size:11px;line-height:1.8;overflow-wrap:anywhere}
169: .my-log-unit-table{width:100%;border-collapse:collapse;font-size:11px;margin:10px 0}.my-log-unit-table th,.my-log-unit-table td{padding:8px 5px;border-bottom:1px solid #e2e8f0;text-align:right}.my-log-unit-table th{background:#f8fafc;color:#475569}
170: .my-log-action-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:9px;margin-top:12px}.my-log-action{display:grid;gap:7px;padding:11px;border:1px solid #e2e8f0;border-radius:12px;background:#fff}
171: .my-log-action label{font-size:11px;font-weight:800;color:#334155}.my-log-action input,.my-log-action select{width:100%;min-width:0;padding:9px;border:1px solid #cbd5e1;border-radius:9px;background:#fff}
172: .my-log-dialog-foot{display:flex;justify-content:space-between;align-items:center;gap:10px;margin-top:13px;padding-top:10px;border-top:1px solid #e2e8f0}.my-log-draft-status{font-size:10px;color:#64748b}.my-log-readonly{padding:8px 10px;border-radius:10px;background:#f8fafc;color:#64748b;font-size:11px}
173: @media(max-width:520px){.my-log-cards{grid-template-columns:1fr}.my-log-action-grid{grid-template-columns:1fr}.my-log-dialog-foot{align-items:stretch;flex-direction:column}}
174: 
175: 
176: /* LVE-2026-12-10-TASK8: compact counter shell and one central status bar. */
177: .counter-thin-shell{position:sticky;top:0;z-index:28;margin:0 0 12px;padding:10px 12px;border:1px solid var(--line);border-radius:15px;background:rgba(255,255,255,.97);box-shadow:0 5px 18px rgba(15,23,42,.055);backdrop-filter:blur(10px)}
178: .counter-shell-main{display:flex;align-items:center;gap:12px;min-width:0}
179: .counter-shell-context{display:grid;gap:1px;min-width:0;flex:1}
180: .counter-shell-context small{color:var(--muted);font-size:10px;font-weight:800}
181: .counter-shell-context strong{font-size:13px;font-weight:900;line-height:1.45;overflow-wrap:anywhere}
182: .counter-shell-controls{display:flex;align-items:center;gap:6px;flex:none}
183: .counter-shell-controls select{max-width:150px;min-width:100px;padding:7px;border:1px solid var(--line);border-radius:9px;background:#fff;font-size:11px}
184: .counter-shell-button,.counter-shell-logout{padding:8px 11px;font-size:11px;white-space:nowrap}
185: .counter-status-bar{display:flex;align-items:center;gap:14px;flex-wrap:wrap;margin-top:8px;padding-top:7px;border-top:1px solid #eef2f7;font-size:11px}
186: .counter-status-item{display:inline-flex;align-items:center;gap:6px;color:#475569;white-space:nowrap}
187: .counter-status-item b{padding:2px 8px;border-radius:999px;font-size:10px;font-weight:900;background:#f1f5f9;color:#334155}
188: .counter-status-dot{width:8px;height:8px;flex:0 0 8px;border-radius:50%;background:#dc2626;box-shadow:0 0 0 3px rgba(220,38,38,.10)}
189: .counter-status-dot.is-online{background:#16a34a;box-shadow:0 0 0 3px rgba(22,163,74,.12)}
190: .counter-status-dot.is-offline{background:#dc2626;box-shadow:0 0 0 3px rgba(220,38,38,.10)}
191: #counterSyncLabel[data-status="Draft"]{background:#dbeafe;color:#1d4ed8}
192: #counterSyncLabel[data-status="Queued"]{background:#fef3c7;color:#92400e}
193: #counterSyncLabel[data-status="Committed"]{background:#dcfce7;color:#166534}
194: #counterSyncLabel[data-status="Rejected"]{background:#fee2e2;color:#991b1b}
195: #counterSessionLabel[data-status="ready"]{background:#dcfce7;color:#166534}
196: #counterSessionLabel[data-status="busy"]{background:#dbeafe;color:#1d4ed8}
197: #counterSessionLabel[data-status="paused"]{background:#fef3c7;color:#92400e}
198: .counter-session-controls{display:block;margin:10px 0;padding:10px 12px;border:1px solid var(--line);border-radius:12px;background:#fff}
199: .counter-session-controls>summary{cursor:pointer;color:var(--navy);font-size:12px;font-weight:900;list-style:none}
200: .counter-session-controls>summary::-webkit-details-marker{display:none}
201: .counter-session-controls[open]>summary{margin-bottom:10px}
202: .counter-session-controls .counter-session-actions{display:flex;flex-wrap:wrap;gap:8px;margin-top:10px!important}
203: @media(max-width:620px){.counter-thin-shell{padding:9px}.counter-shell-main{align-items:flex-start;flex-wrap:wrap;gap:8px}.counter-shell-context{flex:1 1 calc(50% - 8px)}.counter-shell-controls{width:100%;justify-content:flex-end}.counter-shell-controls select{max-width:130px}.counter-status-bar{gap:10px 13px}.counter-shell-context strong{font-size:12px}}
204: @media(prefers-reduced-motion:reduce){.counter-thin-shell{backdrop-filter:none}}
205: .cf-unknown-intake{margin:10px 0;padding:10px 12px;border:1px solid #dc2626;border-inline-start:4px solid #dc2626;border-radius:11px;background:#fff7cc;color:#991b1b;font-size:12px;font-weight:900;line-height:1.8}.cf-unknown-intake small{display:block;color:#991b1b;font-weight:700}.cf-unknown-intake input,#pendingIntakeUnit{border-color:#dc2626!important;color:#991b1b!important;background:#fffdf2!important}.cf-unknown-product{padding:10px;border:1px solid #dc2626;border-radius:12px;background:#fff7cc}.cf-unknown-product #productName{color:#991b1b}.cf-pending-save{background:#991b1b!important;color:#fff!important}
206: </style></head>
207: <body>
208: <header id="appHeader"><div><b>CountFlow</b><br><small>محطة الجرد الميداني</small></div></header>
209: <main>
210: <section id="login" class="panel login"><h2>تسجيل دخول المندوب</h2><div class="field"><label>اسم المستخدم / البريد</label><input id="email" autocomplete="username" placeholder="البريد الإلكتروني"></div><div class="field"><label>كلمة المرور</label><input id="password" type="password" autocomplete="current-password"></div><button class="primary" style="width:100%" id="loginBtn">دخول آمن</button><div class="counter-install-card"><strong>تثبيت تطبيق CountFlow على الجهاز</strong><button type="button" class="counter-install-action" data-counter-install><i class="fa-solid fa-download" aria-hidden="true"></i><span>تثبيت التطبيق</span></button><small class="counter-install-note hidden" data-counter-install-note role="status" aria-live="polite"></small></div><button id="loginLogoutBtn" type="button" class="soft hidden" style="width:100%;margin-top:8px">تبديل الحساب / تسجيل الخروج</button><p class="muted" id="loginError" role="alert" aria-live="assertive"></p></section>
211: <section id="workspace" class="hidden">
212: <div id="counterThinShell" class="counter-thin-shell">
213:  <div class="counter-shell-main">
214:   <div class="counter-shell-context"><small>العملية</small><strong id="counterShellOperationName">لا توجد عملية محددة</strong></div>
215:   <div class="counter-shell-context"><small>الموقع · الرف</small><strong id="counterShellLocation">لم يحدد الموقع</strong></div>
216:   <div class="counter-shell-controls">
217:    <label id="projectSwitchLabel" class="today-membership-label hidden" for="projectSwitch">ملف التكليف</label>
218:    <select id="projectSwitch" class="hidden" aria-label="اختيار ملف التكليف"></select>
219:    <div id="operationSwitchWrap" class="hidden"><label for="operationSwitch" class="muted">العملية المسندة إليك</label><select id="operationSwitch" aria-label="العملية المسندة إليك"></select></div>
220:    <button type="button" class="soft counter-shell-button" id="openTodayBtn">عملياتي</button>
221:    <button type="button" class="danger counter-shell-logout" id="headerLogoutBtn" aria-label="تسجيل الخروج">خروج</button>
222:   </div>
223:  </div>
224:  <div id="counterStatusBar" class="counter-status-bar" role="status" aria-live="polite" aria-label="حالة التطبيق">
225:   <span class="counter-status-item counter-connection"><span id="counterConnectionDot" class="counter-status-dot is-offline" aria-hidden="true"></span><span id="counterConnectionLabel">غير متصل</span></span>
226:   <span class="counter-status-item"><span>المزامنة</span><b id="counterSyncLabel" data-status="Committed">Committed</b></span>
227:   <span class="counter-status-item"><span>الجلسة</span><b id="counterSessionLabel" data-status="paused">متوقف</b></span>
228:  </div>
229:  <div class="hidden" aria-hidden="true">
230:   <span id="assignmentHint"></span><span id="queueBarrierState"></span><span id="userLabel"></span><span id="syncState"></span>
231:   <span id="projectName"></span><span id="sessionName"></span><span id="sessionStatus"></span><span id="workbenchOperationLabel"></span>
232:   <span id="myCount">0</span><span id="queueCount">0</span><span id="latency">—</span><span id="todayCount">0</span><span id="ongoingCount">0</span><span id="plannedCount">0</span>
233:   <button type="button" id="backToTodayBtn" tabindex="-1">عملياتي</button>
234:  </div>
235: </div>
236: 
237: <section id="todayView" class="today-view hidden" aria-labelledby="todayTitle">
238:  <div class="today-hero">
239:   <div><span class="today-kicker">COUNTFLOW · WORKSPACE</span><h1 id="todayTitle">عملياتي</h1></div>
240: 
241:  </div>
242:  <p id="todayMessage" class="today-message" role="status" aria-live="polite"></p>
243:  <div id="todaySections" class="today-sections"></div><button type="button" id="openCompletedFromTodayBtn" class="soft today-completed-link">العمليات المكتملة</button>
244:  <div id="todayEmpty" class="today-empty hidden"><strong>لا توجد عملية مسندة تبدأ اليوم</strong></div>
245: </section>
246: <!-- Developer note: the count ledger is append-only; corrections are new recount events, and local draft operations never delete queued or committed entries. -->
247:  <div id="counterWorkbench" class="hidden">
248: 
249: 
250: <div id="tab-count"><div id="counterNoSessionHint" class="panel hidden">اختر عملية من «عملياتي» لبدء الجرد.</div><div class="counter-layout"><div class="counter-main">
251: <div class="scanbox" aria-labelledby="scanHeading">
252:  <div class="row scanbox-header"><div class="grow"><b id="scanHeading">المسح الفوري</b></div></div>
253:  <label class="fast-mode-row" for="fastMode"><input id="fastMode" type="checkbox" checked><span>Fast Scan</span><span id="fastModeBadge" class="fast-mode-badge" data-mode="on" role="status" aria-live="polite">ON · BASE UNIT ONLY</span></label>
254:  <small id="fastModeHint" class="fast-mode-hint" role="note">العد بالوحدة الأساسية؛ الوحدات الأخرى من «سجلي».</small>
255:  <div class="camera-stage hidden" id="cameraStage"><video id="video" class="camera" playsinline muted autoplay aria-label="معاينة كاميرا قراءة الباركود"></video><span class="camera-frame" aria-hidden="true"></span></div>
256:  <p class="camera-status sr-only" id="cameraStatus" data-state="idle" role="status" aria-live="polite"></p>
257:  <div class="hidden" aria-hidden="true"><input type="hidden" id="counterSite" value=""><input type="hidden" id="location" value=""></div>
258:  <div class="scan-input-row counter-scan-field" data-scan-stage="branch"><label for="branchBarcodeInput">الفرع (الماركت/المخزن)</label>
259:   <div class="scan-input-wrap"><input id="branchBarcodeInput" type="text" placeholder="امسح باركود الفرع أو اكتب اسمه" autocomplete="off" inputmode="text" aria-label="الفرع (الماركت/المخزن)" aria-controls="branchSearchResults" aria-expanded="false"><button class="camera-toggle" id="branchCameraBtn" type="button" aria-label="فتح كاميرا الفرع" aria-controls="video" aria-expanded="false"><i class="fa-solid fa-camera" aria-hidden="true"></i></button><button class="primary" id="branchFindBtn" type="button">تحديد الفرع</button></div>
260:   <div id="branchSearchResults" class="counter-search-results hidden" role="group" aria-label="اقتراحات الفروع المسندة" aria-busy="false"></div><small id="branchSearchStatus" class="counter-search-status hidden" role="status" aria-live="polite"></small></div>
261:  <div class="scan-input-row counter-scan-field" data-scan-stage="shelf"><label for="shelfBarcodeInput">الرف</label>
262:   <div class="scan-input-wrap"><input id="shelfBarcodeInput" type="text" placeholder="امسح باركود الرف" autocomplete="off" inputmode="text" aria-label="الرف" disabled><button class="camera-toggle" id="shelfCameraBtn" type="button" aria-label="فتح كاميرا الرف" aria-controls="video" aria-expanded="false" disabled><i class="fa-solid fa-camera" aria-hidden="true"></i></button><button class="primary" id="shelfFindBtn" type="button" disabled>تحديد الرف</button></div></div>
263:  <div class="scan-input-row counter-scan-field" data-scan-stage="item"><label for="itemBarcodeInput">الصنف</label>
264:   <div class="scan-input-wrap"><input id="itemBarcodeInput" type="text" placeholder="امسح باركود الصنف أو اكتب اسمه" autocomplete="off" inputmode="text" aria-label="الصنف" aria-controls="itemSearchResults" aria-expanded="false" disabled><button class="camera-toggle" id="itemCameraBtn" type="button" aria-label="فتح كاميرا الصنف" aria-controls="video" aria-expanded="false" disabled><i class="fa-solid fa-camera" aria-hidden="true"></i></button><button class="primary" id="itemFindBtn" type="button" disabled>تأكيد الصنف</button></div>
265:   <div id="itemSearchResults" class="counter-search-results hidden" role="group" aria-label="نتائج البحث عن الأصناف" aria-busy="false"></div><small id="itemSearchStatus" class="counter-search-status hidden" role="status" aria-live="polite"></small>
266:   <small id="locationScanState" class="location-scan-state hidden" aria-hidden="true">اختر الفرع ثم الرف قبل الصنف</small><div id="unknownIntakeBadge" class="cf-unknown-intake hidden" role="status" aria-live="polite"></div><div class="counter-sequence-actions"><button type="button" id="finishShelfBtn" class="soft hidden" disabled>إنهاء الرف</button><button type="button" id="changeLocationBtn" class="danger hidden" disabled>تغيير الموقع</button></div></div>
267:  <details class="counter-optional-fields"><summary><i class="fa-solid fa-camera" aria-hidden="true"></i> صورة الرف (اختياري)</summary><section id="shelf-camera-container" class="shelf-camera" aria-labelledby="shelf-camera-title">
268:  <div class="shelf-camera-heading">
269:   <div><h3 id="shelf-camera-title" class="sr-only">صورة الرف</h3></div>
270:   
271:  </div>
272:  <input type="file" id="shelf-image-input" accept="image/*" capture="environment" hidden>
273:  <button type="button" id="shelf-camera-button" class="shelf-camera-open" aria-label="التقاط صورة للرف"><i class="fa-solid fa-camera" aria-hidden="true"></i></button>
274:  <small id="shelf-camera-hint" class="sr-only shelf-camera-hint" aria-live="polite"></small>
275:  <div id="shelf-camera-preview" class="shelf-camera-preview hidden">
276:   <img id="shelf-preview-image" alt="معاينة صورة الرف المختارة">
277:   <div id="shelf-image-file-info" class="shelf-image-file-info"></div>
278:   <div class="shelf-camera-actions">
279:    <button type="button" id="shelf-upload-button" class="shelf-camera-save" disabled>تأكيد وحفظ الصورة</button>
280:    <button type="button" id="shelf-cancel-button" class="shelf-camera-cancel">إلغاء</button>
281:   </div>
282:  </div>
283:  <p class="shelf-camera-privacy" role="note">تنبيه خصوصية: صور الرف محفوظة في مخزن خاص، ويشاهدها المشرف المخوّل عبر رابط مؤقت. لا تلتقط صور أشخاص أو مستندات أو بيانات حساسة.</p>
284:  <p id="shelf-camera-status" class="shelf-camera-status" role="status" aria-live="polite"></p>
285: </section></details>
286: 
287: <div class="loc-nav">
288:  <div class="loc-nav-top hidden" aria-hidden="true"><span class="loc-nav-label">الموقع النشط</span><strong id="locBreadcrumb" class="loc-nav-path">لم يتم تحديد موقع</strong></div>
289:  <details class="loc-nav-more">
290:   <summary>تغيير الموقع من القائمة</summary>
291:   <span class="loc-nav-label">المواقع في المستوى نفسه</span><div id="locSiblings" class="loc-chips"><span class="loc-empty">لا توجد مواقع مجاورة</span></div>
292:   <span class="loc-nav-label">المواقع الفرعية</span><div id="locChildren" class="loc-chips"><span class="loc-empty">لا توجد مواقع فرعية محددة</span></div>
293:  </details>
294: </div></div>
295: <div class="panel" id="productPanel"><div class="muted">الصنف المحدد</div><div class="muted" style="padding:22px 0;text-align:center" id="emptyProduct">لا يوجد صنف محدد.</div><div id="productInfo" class="hidden"><div class="product"><img id="productImage" alt=""><div class="grow"><div class="itemtitle" id="productName"></div><small class="muted" id="productMeta"></small></div><span class="tag" id="productUnit"></span></div><div class="field" id="unitField"><label for="unit">وحدة العد</label><select id="unit" aria-label="وحدة العد"></select><small id="unitConversionHint" class="muted" role="status" aria-live="polite"></small></div><div class="field hidden cf-unknown-intake" id="pendingUnitField"><label for="pendingIntakeUnit">الوحدة الميدانية (تستكمل إداريًا)</label><input id="pendingIntakeUnit" maxlength="40" placeholder="مثال: قطعة، كرتونة، كيلو" autocomplete="off"><small>يُحفظ النص كما أدخله العداد، ولا يدخل الرصيد المعتمد قبل اعتماد الصنف.</small></div><div id="expectedPanel" class="counter-expected hidden" aria-live="polite"><div><small>الرصيد المتوقع (للمراجعة فقط)</small><strong id="expectedValue">—</strong></div></div><div class="field"><label>الكمية المعدودة</label><div class="qty"><button class="soft" id="minus">−</button><input id="quantity" type="number" inputmode="decimal" min="0" step="any" value="1"><button class="soft" id="plus">+</button></div></div><details class="counter-optional-fields"><summary>تفاصيل إضافية (اختياري)</summary><div class="field"><label>ملاحظة</label><input id="note" placeholder="حالة العبوة أو ملاحظة..."></div><div class="field"><label>صورة دليل العد (حتى 5MB)</label><input id="evidenceFile" type="file" accept="image/jpeg,image/png,image/webp" capture="environment"></div></details><button class="primary" style="width:100%;padding:16px" id="saveBtn">تسجيل الكمية ومتابعة الصنف التالي</button></div></div>
296: <details class="counter-session-controls">
297:  <summary>إدارة الجلسة</summary>
298:  <div id="counterPausedNote" class="counter-paused-note hidden" role="status">الإدخال متوقف مؤقتاً.</div>
299:  <div class="counter-session-actions">
300:   <button type="button" class="dark" id="pauseCounterBtn">إيقاف مؤقت</button>
`````

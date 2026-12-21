# code_03_operations_css.md

Source: countflow-admin.html:265-288 (verbatim; 24 lines)

```css
.cf-operation-detail-group,.cf-operation-assignment{border:1px solid var(--line);border-radius:14px;background:var(--panel);padding:14px;margin:14px 0}
.cf-operation-extra{border:1px solid var(--line);border-radius:14px;background:var(--panel);padding:12px 14px;margin:12px 0}
.cf-operation-extra>summary{cursor:pointer;font-weight:700;color:var(--navy);padding:4px 2px}
.cf-operation-extra[open]>summary{margin-bottom:12px}
.cf-operation-detail-group>summary,.cf-operation-assignment>summary,.cf-operation-advanced>summary{cursor:pointer;font-weight:700;color:var(--navy);padding:4px 2px}
.cf-operation-detail-group[open]>summary,.cf-operation-assignment[open]>summary{margin-bottom:14px}
.cf-operation-assignment{margin:12px 0}
.cf-operation-filters .cf-operation-primary-filters{grid-template-columns:minmax(0,2fr) minmax(180px,1fr);align-items:end}
.cf-operation-advanced{margin-top:12px;border-top:1px solid var(--line);padding-top:10px}
.cf-operation-advanced .fields{margin-top:12px}
#operationDetailClose{margin-inline-start:auto}
.cf-operation-detail-dialog{width:min(1180px,calc(100vw - 24px));max-width:1180px;max-height:calc(100dvh - 24px);overflow:auto;overscroll-behavior:contain}
#operationDetail{display:grid;gap:12px}
#operationDetail .panel{margin:0}
.cf-operation-detail-facts{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:10px;margin-top:14px}
.cf-operation-detail-facts>div{display:grid;gap:4px;min-width:0;padding:10px 12px;border:1px solid var(--line);border-radius:10px;background:var(--surface-soft,var(--panel))}
.cf-operation-detail-facts small{font-size:11px;color:var(--muted)}
.cf-operation-detail-facts strong{font-size:13px;overflow-wrap:anywhere}
.cf-operation-row{cursor:pointer}
.cf-operation-row:hover{background:rgba(37,99,235,.045)}
.cf-operation-row:focus-visible{outline:2px solid var(--teal);outline-offset:-2px}
.cf-operation-progress-cell{display:grid;gap:4px;min-width:105px}
.cf-operation-progress-cell strong{font-size:12px;font-variant-numeric:tabular-nums}
.cf-operation-progress-cell small{font-size:10px;color:var(--muted)}
```

Source: countflow-admin.html:327-344 (verbatim; 18 lines)

```css
.cf-owner-cockpit-ledger table{min-width:1250px}
.cf-owner-cockpit-ledger td{vertical-align:middle}
.cf-owner-cockpit-ledger .cf-owner-entry-id{font:11px ui-monospace,monospace;direction:ltr;display:inline-block;max-width:116px;overflow:hidden;text-overflow:ellipsis;vertical-align:bottom}
.cf-owner-cockpit-ledger .cf-owner-entry-main{font-weight:850;white-space:normal;min-width:140px;max-width:220px}
.cf-owner-cockpit-ledger .cf-owner-entry-sub{display:block;color:var(--muted);font-size:11px;white-space:normal;max-width:220px}
.cf-owner-cockpit-ledger .cf-owner-row-actions{display:flex;gap:5px;align-items:center}
.cf-owner-cockpit-ledger .cf-owner-row-actions button{padding:6px 9px;font-size:11px;border-radius:8px}
.cf-owner-cockpit-pager{display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap;margin-top:10px}
.cf-owner-cockpit-pager .hint{margin-inline:4px}
.cf-owner-cockpit-variance-kpis{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin:10px 0}
.cf-owner-cockpit-variance-kpis .stat{padding:12px}
.cf-owner-cockpit-variance-kpis .stat strong{font-size:21px}
.cf-owner-cockpit-note{padding:11px 13px;border-radius:12px;background:#f8fafc;border:1px solid var(--line);font-size:12px;color:var(--muted);line-height:1.75}
.cf-owner-cockpit-edit-form{display:grid;gap:12px;text-align:right}
.cf-owner-cockpit-edit-form .field{min-width:0}
.cf-owner-cockpit-edit-form input,.cf-owner-cockpit-edit-form select{width:100%;padding:10px 12px;border:1px solid var(--line);border-radius:10px;background:#fff}
@media(max-width:1100px){.cf-owner-cockpit-filters{grid-template-columns:repeat(2,minmax(0,1fr))}.cf-owner-cockpit-kpis,.cf-owner-cockpit-variance-kpis{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:600px){.cf-owner-cockpit-filters{grid-template-columns:minmax(0,1fr)}.cf-owner-cockpit-kpis,.cf-owner-cockpit-variance-kpis{grid-template-columns:repeat(2,minmax(0,1fr))}.cf-owner-cockpit-kpis .stat strong,.cf-owner-cockpit-variance-kpis .stat strong{font-size:18px}}
```

Source: countflow-admin.html:346-365 (verbatim; 20 lines)

```css
.cf-operation-progress{margin-top:16px;padding:14px;border:1px solid var(--line);border-radius:12px;background:#fbfdff}
.cf-operation-progress .headrow{margin-bottom:9px;align-items:center}
.cf-operation-progress-track{height:10px;border-radius:999px;background:#e8edf3;overflow:hidden}
.cf-operation-progress-track>span{display:block;height:100%;border-radius:inherit;background:var(--teal);transition:width .25s ease}
.cf-operation-progress small{display:block;margin-top:8px;color:var(--muted)}
.cf-operation-team-stats{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin:14px 0}
.cf-operation-team-stats .stat{min-width:0}
@media(max-width:760px){.cf-operation-team-stats{grid-template-columns:repeat(2,minmax(0,1fr))}}

.cf-client-location-manager{max-height:78vh;overflow:auto;text-align:right}
.cf-client-location-form{padding:14px;border:1px solid var(--line);border-radius:14px;background:#f8fafc;margin:12px 0}
.cf-client-location-list{margin-top:14px}
.cf-client-row-actions{display:flex;gap:6px;flex-wrap:wrap}
</style>
</head>
<body>
<!-- Owner and employee accounts share this login surface; role scope is resolved by the server. Keep copy role-neutral. -->
<section id="loginView" class="auth">
 <div class="auth-card">
  <div class="brand"><div class="mark">CF</div><div><h1>CountFlow</h1><p>النظام الأم · إدارة منظومة الجرد المستقلة</p></div></div>
```


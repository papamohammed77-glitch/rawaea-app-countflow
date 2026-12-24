# CSS — Edit-only and Edit-used styles

## Shared team select
Source: `countflow-admin.html:70-70`

```css
.cf-team-select{min-height:150px;max-height:220px;overflow:auto}
```

## Edit form/sections/supervisor/roster/actions/danger/responsive
Source: `countflow-admin.html:259-296`

```css
.cf-team-select{min-height:112px;width:100%;padding:10px;border:1px solid var(--line);border-radius:10px;background:var(--panel);font:inherit}
.cf-team-table-actions{display:flex;flex-wrap:wrap;gap:6px}
.cf-team-table-actions button{white-space:nowrap}
.cf-team-roster-role{min-width:120px}
@media(max-width:900px){.cf-team-kpis,.cf-team-detail-grid{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:560px){.cf-team-kpis,.cf-team-detail-grid{grid-template-columns:1fr 1fr}.cf-team-table-actions button{font-size:12px;padding:7px}}
.cf-operation-detail-group,.cf-operation-assignment{border:1px solid var(--line);border-radius:14px;background:var(--panel);padding:14px;margin:14px 0}
.cf-operation-extra{border:1px solid var(--line);border-radius:14px;background:var(--panel);padding:12px 14px;margin:12px 0}
.cf-operation-extra>summary{cursor:pointer;font-weight:700;color:var(--navy);padding:4px 2px}
.cf-operation-extra[open]>summary{margin-bottom:12px}
.cf-operation-detail-group>summary,.cf-operation-assignment>summary,.cf-operation-advanced>summary{cursor:pointer;font-weight:700;color:var(--navy);padding:4px 2px}
.cf-operation-detail-group[open]>summary,.cf-operation-assignment[open]>summary{margin-bottom:14px}
.cf-operation-assignment{margin:12px 0}
.cf-operation-filters .cf-operation-inline-filters{display:grid;grid-template-columns:minmax(240px,2fr) minmax(150px,.8fr) auto;gap:10px;align-items:end}
.cf-operation-inline-filters .field{min-width:0}
.cf-operation-inline-filters button{white-space:nowrap}
.cf-operation-filter-advanced{margin-top:10px;padding-top:10px;border-top:1px solid var(--line)}
.cf-operation-filter-advanced>summary{cursor:pointer;color:var(--muted);font-size:12px;font-weight:800}
.cf-operation-filter-advanced-fields{margin-top:10px;grid-template-columns:repeat(3,minmax(0,1fr))}
.cf-operation-row-actions{display:flex;align-items:center;gap:6px;flex-wrap:wrap}
.cf-operation-row-actions button{padding:7px 10px;font-size:11px;white-space:nowrap}
.cf-operation-edit-form{display:grid;gap:14px}
.cf-operation-edit-section{margin:0}
.cf-operation-edit-section .headrow{margin:0 0 14px}
.cf-operation-edit-section .headrow h3{margin:0}
.cf-operation-edit-notice{margin:0;padding:11px 14px;border:1px solid var(--primary,#bfdbfe);border-radius:12px;background:var(--primary-soft,#eff6ff);color:var(--primary,#1e40af);font-size:12px;line-height:1.8}
.cf-operation-edit-assignment-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px;margin-top:12px}
.cf-operation-edit-assignment-grid>.field{min-width:0;padding:12px;border:1px solid var(--line);border-radius:13px;background:var(--surface-soft,var(--panel))}
.cf-operation-edit-supervisor{padding:12px;border:1px solid var(--line);border-radius:13px;background:var(--surface-soft,var(--panel))}
.cf-operation-edit-roster{max-height:260px;overscroll-behavior:contain}
.cf-operation-edit-actions{position:sticky;bottom:8px;z-index:10;justify-content:flex-start;margin:0;padding:10px;border:1px solid var(--line);border-radius:14px;background:var(--panel,rgba(255,255,255,.96));backdrop-filter:blur(8px);box-shadow:0 8px 28px rgba(15,23,42,.1)}
.cf-operation-danger-zone{padding:12px 14px;border:1px solid var(--red,#fecaca);border-radius:13px;background:var(--panel)}
.cf-operation-danger-zone>summary{cursor:pointer;color:var(--red);font-weight:800}
.cf-operation-danger-zone[open]>summary{margin-bottom:10px}
.cf-operation-danger-zone p{margin:0 0 10px}
@media(max-width:1050px){.cf-operation-filters .cf-operation-inline-filters{grid-template-columns:minmax(0,1fr) minmax(140px,.65fr) auto}}
@media(max-width:760px){.cf-operation-detail-facts{grid-template-columns:repeat(2,minmax(0,1fr))}.cf-operation-edit-assignment-grid{grid-template-columns:1fr}.cf-operation-filter-advanced-fields{grid-template-columns:1fr}}
@media(max-width:650px){.cf-operation-filters .cf-operation-inline-filters{grid-template-columns:1fr}.cf-operation-row-actions{min-width:210px}.cf-operation-row-actions button{flex:1}.cf-operation-edit-actions button{flex:1}}
```

## Progress display
Source: `countflow-admin.html:368-372`

```css
.cf-operation-progress{margin-top:16px;padding:14px;border:1px solid var(--line);border-radius:12px;background:#fbfdff}
.cf-operation-progress .headrow{margin-bottom:9px;align-items:center}
.cf-operation-progress-track{height:10px;border-radius:999px;background:#e8edf3;overflow:hidden}
.cf-operation-progress-track>span{display:block;height:100%;border-radius:inherit;background:var(--teal);transition:width .25s ease}
.cf-operation-progress small{display:block;margin-top:8px;color:var(--muted)}
```

## Assignment picker/chips styles
Source: `countflow-admin.html:411-425`

```css
.cf-assignment-results{display:grid;gap:8px;max-height:260px;overflow:auto;padding:8px;border:1px solid var(--border,#d7dee8);border-radius:12px;background:var(--surface,#fff)}
.cf-assignment-option{display:flex;align-items:center;gap:10px;padding:10px 12px;border:1px solid var(--border,#d7dee8);border-radius:9px;cursor:pointer;background:var(--card,#fff)}
.cf-assignment-option:has(input:checked){border-color:var(--primary,#2563eb);background:var(--primary-soft,#eff6ff)}
.cf-assignment-option input{width:18px;height:18px;flex:0 0 auto}
.cf-assignment-option-main{display:flex;flex-direction:column;gap:2px;min-width:0}
.cf-assignment-option-main strong{font-size:14px}
.cf-assignment-option-main small{color:var(--muted,#64748b)}
.cf-assignment-selected{display:flex;flex-wrap:wrap;gap:6px;min-height:4px;margin:7px 0}
.cf-assignment-chip{display:inline-flex;align-items:center;gap:7px;padding:5px 9px;border:1px solid var(--primary,#bfdbfe);border-radius:999px;background:var(--primary-soft,#eff6ff);color:var(--primary,#1d4ed8);font-size:12px;cursor:pointer}
.cf-assignment-chip:hover{background:var(--primary-soft,#dbeafe);transform:none}
.cf-assignment-chip:focus-visible{outline:2px solid var(--primary,#2563eb);outline-offset:2px}
.cf-assignment-chip [aria-hidden="true"]{font-size:15px;font-weight:900}
.cf-assignment-results{max-height:230px}
.cf-assignment-empty{padding:12px;color:var(--muted,#64748b);text-align:center}
.cf-assignment-readonly{padding:12px;border:1px dashed var(--border,#cbd5e1);border-radius:10px;color:var(--muted,#64748b)}
```

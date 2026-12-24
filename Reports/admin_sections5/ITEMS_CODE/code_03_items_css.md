# Code 03 — Items-only CSS
> Relevant tab-specific rules only; shared generic dialog styles are intentionally excluded.
### countflow-admin.html:11-16

```css
.product-thumb{display:block}.product-image-link{display:inline-flex;line-height:0;border-radius:13px;text-decoration:none;cursor:zoom-in}.product-image-link:focus-visible{outline:3px solid #93c5fd;outline-offset:3px}.product-image-placeholder{width:52px;height:52px;flex:0 0 52px;border-radius:13px;border:1px solid var(--line);background:#f1f5f9;object-fit:cover;display:grid;place-items:center;color:var(--muted);font-size:10px;text-align:center;overflow:hidden}
.product-image-preview{display:flex;align-items:center;gap:12px;flex-wrap:wrap;margin-top:8px;padding:10px;border:1px solid var(--line);border-radius:14px;background:#f8fafc}
.product-image-preview img{width:84px;height:84px;object-fit:cover;border-radius:12px;border:1px solid var(--line);background:#fff}
.product-unit-list{display:grid;gap:8px;margin-top:8px}
.product-unit-row{display:grid;grid-template-columns:minmax(0,1fr) minmax(130px,.55fr) auto;gap:8px;align-items:center;padding:9px;border:1px solid var(--line);border-radius:13px;background:#fbfdff}
.product-unit-row input{width:100%;min-width:0;padding:9px 10px;border:1px solid var(--line);border-radius:9px;background:#fff}
```

### countflow-admin.html:127-158

```css
/* LVE-776 permanent catalog UI */
.cf-catalog-tabs,.cf-catalog-editor-tabs{display:flex;gap:8px;flex-wrap:wrap;margin:0 0 12px;padding:8px;background:#fff;border:1px solid var(--line);border-radius:14px}
.cf-catalog-tab,.cf-catalog-editor-tabs button{background:#f8fafc;color:#475569;border:1px solid #e8edf3;padding:9px 13px;font-size:12px;border-radius:10px}
.cf-catalog-tab.active,.cf-catalog-editor-tabs button.active{background:#2563eb;border-color:#2563eb;color:#fff}
.cf-catalog-toolbar{box-shadow:none;padding:14px}
.cf-catalog-primary-actions{display:flex;align-items:center;justify-content:space-between;gap:14px;flex-wrap:wrap;padding:2px 0 13px;border-bottom:1px solid var(--line);margin-bottom:13px}
.cf-catalog-primary-actions>div:first-child{display:grid;gap:3px}.cf-catalog-primary-actions b{font-size:14px;color:var(--navy)}.cf-catalog-primary-actions small{font-size:11px;color:var(--muted);line-height:1.6}
.cf-catalog-primary-actions .actions{margin:0;display:flex;gap:8px;flex-wrap:wrap}
.cf-catalog-search-row{display:grid;grid-template-columns:minmax(220px,1.4fr) minmax(150px,.7fr) minmax(140px,.6fr);gap:10px;align-items:end}
.cf-catalog-search-row .field{min-width:0}.cf-catalog-search-row input,.cf-catalog-search-row select{width:100%;padding:10px;border:1px solid var(--line);border-radius:10px;background:#fff}
.cf-catalog-actions{margin-top:10px}.cf-catalog-table{min-width:880px}.cf-catalog-table thead th{position:sticky;top:0;background:#f8fafc;z-index:4}
.cf-catalog-import-summary{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;margin-top:10px}
.cf-catalog-import-summary span{display:block;padding:9px 10px;background:#f8fafc;border:1px solid var(--line);border-radius:9px;font-size:11px;line-height:1.5}
.cf-catalog-import-summary b{display:block;font-size:17px;color:var(--navy);font-variant-numeric:tabular-nums}
@media(max-width:760px){
 .cf-catalog-primary-actions{align-items:stretch}
 .cf-catalog-primary-actions>div:first-child{flex:1 1 100%}
 .cf-catalog-primary-actions .actions{width:100%}
 .cf-catalog-primary-actions .actions button{flex:1 1 145px}
  .cf-catalog-import-summary{grid-template-columns:repeat(2,minmax(0,1fr))}
}
@media(max-width:420px){
 .cf-catalog-primary-actions .actions button{flex-basis:100%}
 .cf-catalog-import-summary{grid-template-columns:1fr 1fr;gap:6px}
}

.cf-catalog-sort{padding:0;background:transparent;color:inherit;font-weight:800;border-radius:0}.cf-catalog-sort:hover{transform:none;color:#2563eb}
.cf-catalog-scope-panel{display:grid;grid-template-columns:minmax(220px,360px) minmax(0,1fr);align-items:end;gap:12px;box-shadow:none}.cf-catalog-scope-panel select{width:100%;padding:10px;border:1px solid var(--line);border-radius:10px;background:#fff}
.cf-catalog-custom-units{margin-top:12px;padding:12px;border:1px solid var(--line);border-radius:12px;background:#f8fafc}.cf-checkline{display:flex;gap:9px;align-items:flex-start;font-size:12px;font-weight:800}.cf-catalog-editor-panel{min-height:220px}
#globalProductPanel-image input{width:100%;padding:10px;border:1px solid var(--line);border-radius:10px;background:#fff}
@media(max-width:780px){.cf-catalog-search-row{grid-template-columns:1fr 1fr}.cf-catalog-search-row .field:first-child{grid-column:1/-1}.cf-catalog-scope-panel{grid-template-columns:1fr}}
@media(max-width:520px){.cf-catalog-search-row{grid-template-columns:1fr}.cf-catalog-search-row .field:first-child{grid-column:auto}.cf-catalog-tabs{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:5px}.cf-catalog-tab{padding:8px 5px;font-size:11px}.cf-catalog-editor-tabs{display:grid;grid-template-columns:1fr 1fr}}
```

### countflow-admin.html:205-234

```css
/* LVE-785 — Admin catalogue workspace */
.cf-catalog-tools{margin:0 0 14px;border:1px solid var(--line);border-radius:18px;background:#fff;box-shadow:var(--shadow);overflow:hidden}
.cf-catalog-tools>summary{display:flex;align-items:center;justify-content:space-between;gap:12px;cursor:pointer;list-style:none;padding:14px 17px;font-size:13px;font-weight:850;color:#1e293b}
.cf-catalog-tools>summary::-webkit-details-marker{display:none}
.cf-catalog-tools>summary:after{content:"＋";display:grid;place-items:center;width:28px;height:28px;border-radius:9px;background:#eff6ff;color:#2563eb;font-size:17px}
.cf-catalog-tools[open]>summary:after{content:"−"}
.cf-catalog-tools>summary small{display:block;font-size:10px;font-weight:500;color:var(--muted);margin-top:2px}
.cf-catalog-tools-content{padding:0 12px 12px}
.cf-catalog-tools-content>.panel{margin:0;box-shadow:none;border:0;padding:7px}
.cf-catalog-workspace{display:grid;grid-template-columns:minmax(0,1fr);gap:12px}
.cf-catalog-view-heading{display:flex;align-items:center;gap:10px;flex-wrap:wrap}
.cf-catalog-view-heading h3{margin:0}
.cf-catalog-list-tools{display:flex;align-items:center;justify-content:space-between;gap:10px;flex-wrap:wrap;margin-bottom:10px}
.cf-catalog-list-tools .toolbar{margin:0;flex:1}
.cf-catalog-table{min-width:820px}
.cf-catalog-table tbody tr{transition:background .15s ease}
.cf-catalog-table tbody tr:hover{background:#f8fbff}
.cf-catalog-sort{padding:4px 0;background:transparent;color:inherit;font-size:inherit}
.cf-catalog-sort:hover{transform:none;color:#2563eb}
.cf-catalog-image-button{display:inline-grid;place-items:center;padding:0;width:48px;height:48px;border:1px solid #e2e8f0;border-radius:12px;background:#f8fafc;overflow:hidden;cursor:zoom-in}
.cf-catalog-image-button:hover{transform:none;border-color:#93c5fd}
.cf-catalog-thumb{display:block;width:48px;height:48px;object-fit:cover}
.cf-catalog-image-empty{width:48px;height:48px;display:grid;place-items:center;border:1px dashed #cbd5e1;border-radius:12px;background:#f8fafc;color:#94a3b8;font-size:17px}
.cf-catalog-editor-preview{min-height:92px}
.cf-catalog-editor-preview img{width:104px;height:104px;object-fit:contain;background:#fff}
.cf-catalog-export-note{font-size:11px;color:var(--muted)}
#projectProductWorkspace:not(.cf-catalog-editor-open){grid-template-columns:minmax(0,1fr)}
.split:has(>#projectProductEditorPanel.hidden){grid-template-columns:minmax(0,1fr)}

@media(max-width:760px){.cf-catalog-tools>summary{align-items:flex-start;padding:12px}.cf-catalog-tools-content{padding:0 8px 8px}.cf-catalog-table{min-width:760px}.cf-catalog-list-tools{align-items:stretch}.cf-catalog-list-tools .toolbar{min-width:100%}.cf-catalog-view-heading{align-items:flex-start}}
```

### countflow-admin.html:277-279

```css
#itemsTable tbody tr[data-open-project-product]{cursor:pointer}
#itemsTable tbody tr[data-open-project-product]:hover{background:rgba(37,99,235,.045)}
#itemsTable tbody tr[data-open-project-product]:focus-visible{outline:2px solid var(--teal);outline-offset:-2px}
```

### countflow-admin.html:281-290

```css
.cf-catalog-search-manager>summary{align-items:flex-start}
.cf-catalog-search-manager>summary>span{display:grid;gap:3px;min-width:0}
.cf-catalog-search-manager>summary #catalogFilterSummary{font-size:11px;line-height:1.55;font-weight:500;color:var(--muted);overflow-wrap:anywhere}
.cf-catalog-search-manager .cf-catalog-search-row{grid-template-columns:repeat(4,minmax(0,1fr));gap:12px;align-items:start}
.cf-catalog-search-manager .field label{font-size:12px}
.cf-catalog-search-manager .field>small{display:block;line-height:1.55}
.cf-catalog-search-manager #catalogClientScope:disabled{background:#f8fafc;color:#64748b;cursor:not-allowed}
@media(max-width:900px){.cf-catalog-search-manager .cf-catalog-search-row{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:540px){.cf-catalog-search-manager .cf-catalog-search-row{grid-template-columns:minmax(0,1fr)}}

```

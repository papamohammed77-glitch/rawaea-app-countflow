# Clients tab — dedicated CSS

**Source:** `countflow-admin.html`  
**Source blob:** `5d8a574127e323e63b8f761ab913a95459606563`

## Client directory, table, manager dialogs and responsive rules

**Source lines:** `151-192`

```css
/* Client directory — searchable, paginated and responsive */
.cf-client-summary{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:11px;margin:0 0 14px}
.cf-client-summary article{min-width:0;padding:14px 16px;background:#fff;border:1px solid var(--line);border-radius:16px;box-shadow:var(--shadow)}
.cf-client-summary small,.cf-client-summary span{display:block;color:var(--muted);font-size:11px;line-height:1.7}
.cf-client-summary strong{display:block;margin:5px 0 1px;color:var(--navy);font-size:25px;font-variant-numeric:tabular-nums}
.cf-client-directory{padding:15px}
.cf-client-toolbar{display:grid;grid-template-columns:minmax(240px,1.5fr) minmax(160px,.65fr) auto;align-items:end;gap:10px;margin-bottom:12px}
.cf-client-toolbar .field{min-width:0}
.cf-client-toolbar input,.cf-client-toolbar select{width:100%;min-width:0;padding:10px 12px;border:1px solid var(--line);border-radius:10px;background:#fff;color:var(--ink)}
.cf-client-filter-actions{display:flex;align-items:end}
.cf-client-filter-actions button{white-space:nowrap}
.cf-client-list-meta{display:flex;justify-content:space-between;align-items:center;gap:12px;flex-wrap:wrap;padding:2px 1px 10px}
.cf-client-table{min-width:1120px}
.cf-client-table thead th{position:sticky;top:0;z-index:5;background:#f8fafc}
.cf-client-sort{padding:0;background:transparent;color:inherit;font-size:12px;font-weight:850;border-radius:0}
.cf-client-sort:hover{transform:none;color:#2563eb}
.cf-client-manager-cell{max-width:230px;white-space:normal;line-height:1.55}
.cf-client-manager-cell b{display:block;font-size:12px}
.cf-client-manager-cell .sub{overflow-wrap:anywhere}
.cf-client-row-actions{display:flex;align-items:center;gap:6px;flex-wrap:wrap}
.cf-client-row-actions button{padding:7px 9px;border-radius:9px;font-size:11px}
.cf-client-pagination{display:flex;justify-content:space-between;align-items:center;gap:10px;flex-wrap:wrap;padding-top:13px}
.cf-client-pagination .actions{margin:0}
.cf-client-modal{direction:rtl;text-align:right;color:var(--ink)}
.cf-client-modal .cf-client-modal-head{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:13px 15px;margin:-4px -4px 15px;border:1px solid var(--line);border-radius:13px;background:#f8fafc}
.cf-client-modal .cf-client-modal-head b{font-size:15px}
.cf-client-modal .cf-client-modal-head small{display:block;color:var(--muted);font-size:11px}
.cf-client-modal .fields{gap:12px}
.cf-client-modal .field input,.cf-client-modal .field select{width:100%;min-width:0;padding:10px 11px;border:1px solid var(--line);border-radius:10px;background:#fff;color:var(--ink)}
.cf-client-modal .field textarea{width:100%;min-height:78px;padding:10px 11px;border:1px solid var(--line);border-radius:10px}
.cf-client-modal .hint{margin-top:3px}
.cf-client-manager-list{max-height:44vh;overflow:auto;border:1px solid var(--line);border-radius:12px}
.cf-client-manager-list table{min-width:650px}
.cf-client-manager-list th{position:sticky;top:0;z-index:2}
.cf-client-manager-actions{display:flex;gap:5px;flex-wrap:wrap}
.cf-client-manager-actions button{padding:6px 8px;font-size:10px;border-radius:8px}
.cf-client-manager-add{display:flex;justify-content:space-between;align-items:center;gap:10px;flex-wrap:wrap;margin:0 0 11px}
.cf-client-readonly-note{padding:9px 11px;border-radius:10px;background:#f8fafc;color:var(--muted);font-size:11px;line-height:1.7}
.cf-client-location-summary{padding:12px;border:1px solid var(--line);border-radius:12px;background:#f8fafc;line-height:1.7;font-size:12px}.cf-client-location-summary-metrics{display:flex;gap:7px;flex-wrap:wrap;margin:8px 0}.cf-client-location-summary-metrics span{padding:4px 8px;border-radius:8px;background:#fff;border:1px solid var(--line);font-size:11px;font-weight:750}.cf-client-location-summary ul{margin:7px 0 0;padding-inline-start:20px}.cf-client-location-summary li{margin:5px 0}.cf-client-location-summary li .sub{display:block;font-size:10px}
.cf-client-directory .empty{padding:30px 16px}
@media(max-width:900px){.cf-client-summary{grid-template-columns:repeat(2,minmax(0,1fr))}.cf-client-toolbar{grid-template-columns:minmax(0,1fr) minmax(150px,.6fr)}.cf-client-filter-actions{grid-column:1/-1}.cf-client-filter-actions button{width:100%}}
@media(max-width:560px){.cf-client-summary{gap:8px}.cf-client-summary article{padding:11px}.cf-client-summary strong{font-size:22px}.cf-client-toolbar{grid-template-columns:1fr}.cf-client-filter-actions{grid-column:auto}.cf-client-list-meta{align-items:flex-start}.cf-client-pagination{align-items:stretch}.cf-client-pagination .actions{width:100%}.cf-client-pagination .actions button{flex:1}}
```

## Branch/location manager styling and repeated row-action rule

**Source lines:** `328-331`

```css
.cf-client-location-manager{max-height:78vh;overflow:auto;text-align:right}
.cf-client-location-form{padding:14px;border:1px solid var(--line);border-radius:14px;background:#f8fafc;margin:12px 0}
.cf-client-location-list{margin-top:14px}
.cf-client-row-actions{display:flex;gap:6px;flex-wrap:wrap}
```

## Shared style dependencies — intentionally not duplicated

The Clients tab also consumes shared selectors such as `.panel`, `.headrow`, `.actions`, `.field`, `.fields`, `.tablewrap`, `.empty`, `.pill`, `.hint`, and `.sub`. Those rules are shared across Admin tabs and are therefore not reproduced here. SweetAlert base styling is also shared; the client dialogs add the `cf-client-swal` custom class.

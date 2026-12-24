# Users/Members tab — dedicated CSS excerpts

**Source:** `countflow-admin.html`  
**Source blob:** `5d8a574127e323e63b8f761ab913a95459606563`

## Role/member dialogs and responsive rules

**Source lines:** `20-35`

```css
.cf-role-dialog,.cf-member-dialog{width:min(1080px,100%);max-height:min(92vh,920px);overflow:auto;overscroll-behavior:contain}
.cf-role-dialog .headrow,.cf-member-dialog .headrow{position:sticky;top:-22px;z-index:5;padding:10px 0;background:#fff;border-bottom:1px solid var(--line)}
.cf-role-dialog .cf-role-management{display:grid;gap:14px}
.cf-role-dialog .cf-role-management>.panel{margin:0}
.cf-role-dialog .cf-role-permissions{max-height:300px;overflow:auto;padding:2px}
.cf-role-dialog .cf-role-stat-grid{position:relative}
.cf-member-dialog{width:min(680px,100%)}
.cf-member-dialog form{padding-top:12px}
.cf-member-dialog .fields{grid-template-columns:repeat(2,minmax(0,1fr))}
.cf-member-dialog .field.full{grid-column:1/-1}
.cf-member-prerequisite{margin:10px 0 14px}
.cf-member-prerequisite h4{margin:0 0 6px}
.cf-member-prerequisite p{margin:0 0 10px}
.cf-member-create-fields{display:block}
.cf-member-create-fields.hidden{display:none}
@media(max-width:680px){.dialog-backdrop{padding:8px}.cf-role-dialog,.cf-member-dialog{max-height:96vh;padding:16px}.cf-role-dialog .headrow,.cf-member-dialog .headrow{top:-16px}.cf-member-dialog .fields{grid-template-columns:1fr}.cf-member-dialog .field.full{grid-column:auto}}
```

## Role/member KPI cards and filters

**Source lines:** `65-69`

```css
.cf-role-stat-grid,.cf-member-stat-grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin-bottom:13px}
.cf-role-stat-grid .stat,.cf-member-stat-grid .stat{padding:13px;border-radius:15px}.cf-role-stat-grid strong,.cf-member-stat-grid strong{font-size:23px}
.cf-filter-grid{display:grid;grid-template-columns:minmax(180px,1fr) minmax(150px,.55fr) minmax(140px,.45fr);gap:8px;margin-bottom:11px}
.cf-filter-grid input,.cf-filter-grid select{width:100%;min-width:0;padding:9px 11px;border:1px solid var(--line);border-radius:10px;background:#fff}
@media(max-width:900px){.cf-analytics-grid{grid-template-columns:repeat(2,minmax(0,1fr))}.cf-chart-row{grid-template-columns:1fr}.cf-role-stat-grid,.cf-member-stat-grid{grid-template-columns:repeat(2,minmax(0,1fr))}}
```

## Shared selectors not duplicated

The Users and Roles views also use shared base selectors: `.nav`, `.section`, `.panel`, `.headrow`, `.actions`, `.dialog-backdrop`, `.dialog-card`, `.fields`, `.field`, `.tablewrap`, `.stat`, `.pill`, `.hint`, `.sub`, and `.cf-inline-actions`. Their generic styles serve other Admin tabs and are not copied into this file. SweetAlert2 input styles are shared as well.

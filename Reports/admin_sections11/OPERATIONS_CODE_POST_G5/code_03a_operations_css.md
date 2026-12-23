# Operations — countflow-admin.html lines 265-315

```css
000265 | .cf-operation-detail-group,.cf-operation-assignment{border:1px solid var(--line);border-radius:14px;background:var(--panel);padding:14px;margin:14px 0}
000266 | .cf-operation-extra{border:1px solid var(--line);border-radius:14px;background:var(--panel);padding:12px 14px;margin:12px 0}
000267 | .cf-operation-extra>summary{cursor:pointer;font-weight:700;color:var(--navy);padding:4px 2px}
000268 | .cf-operation-extra[open]>summary{margin-bottom:12px}
000269 | .cf-operation-detail-group>summary,.cf-operation-assignment>summary,.cf-operation-advanced>summary{cursor:pointer;font-weight:700;color:var(--navy);padding:4px 2px}
000270 | .cf-operation-detail-group[open]>summary,.cf-operation-assignment[open]>summary{margin-bottom:14px}
000271 | .cf-operation-assignment{margin:12px 0}
000272 | .cf-operation-filters .cf-operation-inline-filters{display:grid;grid-template-columns:minmax(240px,2fr) minmax(150px,.8fr) auto;gap:10px;align-items:end}
000273 | .cf-operation-inline-filters .field{min-width:0}
000274 | .cf-operation-inline-filters button{white-space:nowrap}
000275 | .cf-operation-filter-advanced{margin-top:10px;padding-top:10px;border-top:1px solid var(--line)}
000276 | .cf-operation-filter-advanced>summary{cursor:pointer;color:var(--muted);font-size:12px;font-weight:800}
000277 | .cf-operation-filter-advanced-fields{margin-top:10px;grid-template-columns:repeat(3,minmax(0,1fr))}
000278 | .cf-operation-row-actions{display:flex;align-items:center;gap:6px;flex-wrap:wrap}
000279 | .cf-operation-row-actions button{padding:7px 10px;font-size:11px;white-space:nowrap}
000280 | .cf-operation-edit-form{display:grid;gap:14px}
000281 | .cf-operation-edit-section{margin:0}
000282 | .cf-operation-edit-section .headrow{margin:0 0 14px}
000283 | .cf-operation-edit-section .headrow h3{margin:0}
000284 | .cf-operation-edit-notice{margin:0;padding:11px 14px;border:1px solid var(--primary,#bfdbfe);border-radius:12px;background:var(--primary-soft,#eff6ff);color:var(--primary,#1e40af);font-size:12px;line-height:1.8}
000285 | .cf-operation-edit-assignment-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px;margin-top:12px}
000286 | .cf-operation-edit-assignment-grid>.field{min-width:0;padding:12px;border:1px solid var(--line);border-radius:13px;background:var(--surface-soft,var(--panel))}
000287 | .cf-operation-edit-supervisor{padding:12px;border:1px solid var(--line);border-radius:13px;background:var(--surface-soft,var(--panel))}
000288 | .cf-operation-edit-roster{max-height:260px;overscroll-behavior:contain}
000289 | .cf-operation-edit-actions{position:sticky;bottom:8px;z-index:10;justify-content:flex-start;margin:0;padding:10px;border:1px solid var(--line);border-radius:14px;background:var(--panel,rgba(255,255,255,.96));backdrop-filter:blur(8px);box-shadow:0 8px 28px rgba(15,23,42,.1)}
000290 | .cf-operation-danger-zone{padding:12px 14px;border:1px solid var(--red,#fecaca);border-radius:13px;background:var(--panel)}
000291 | .cf-operation-danger-zone>summary{cursor:pointer;color:var(--red);font-weight:800}
000292 | .cf-operation-danger-zone[open]>summary{margin-bottom:10px}
000293 | .cf-operation-danger-zone p{margin:0 0 10px}
000294 | @media(max-width:1050px){.cf-operation-filters .cf-operation-inline-filters{grid-template-columns:minmax(0,1fr) minmax(140px,.65fr) auto}}
000295 | @media(max-width:760px){.cf-operation-detail-facts{grid-template-columns:repeat(2,minmax(0,1fr))}.cf-operation-edit-assignment-grid{grid-template-columns:1fr}.cf-operation-filter-advanced-fields{grid-template-columns:1fr}}
000296 | @media(max-width:650px){.cf-operation-filters .cf-operation-inline-filters{grid-template-columns:1fr}.cf-operation-row-actions{min-width:210px}.cf-operation-row-actions button{flex:1}.cf-operation-edit-actions button{flex:1}}
000297 | #operationDetailClose{margin-inline-start:auto}
000298 | .cf-operation-detail-dialog{width:min(1180px,calc(100vw - 24px));max-width:1180px;max-height:calc(100dvh - 24px);overflow:auto;overscroll-behavior:contain}
000299 | #operationDetail{display:grid;gap:12px}
000300 | #operationDetail .panel{margin:0}
000301 | .cf-operation-detail-facts{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin-top:14px}
000302 | .cf-operation-detail-facts>div{display:grid;gap:4px;min-width:0;padding:10px 12px;border:1px solid var(--line);border-radius:10px;background:var(--surface-soft,var(--panel))}
000303 | .cf-operation-detail-facts small{font-size:11px;color:var(--muted)}
000304 | .cf-operation-detail-facts strong{font-size:13px;overflow-wrap:anywhere}
000305 | .cf-operation-row:hover{background:rgba(37,99,235,.025)}
000306 | .cf-operation-action{min-width:38px;padding:7px 9px;font-size:15px;line-height:1}
000307 | .cf-operation-progress-cell{display:grid;gap:4px;min-width:105px}
000308 | .cf-operation-progress-cell strong{font-size:12px;font-variant-numeric:tabular-nums}
000309 | .cf-operation-progress-cell small{font-size:10px;color:var(--muted)}
000310 | .cf-operation-progress-cell .track{height:5px;border-radius:99px;background:var(--line);overflow:hidden}
000311 | .cf-operation-progress-cell .track span{display:block;height:100%;background:var(--teal);border-radius:inherit}
000312 | .cf-operation-create-essential .field{min-width:0}
000313 | @media(max-width:760px){.cf-operation-detail-facts{grid-template-columns:1fr}.cf-operation-detail-dialog{width:calc(100vw - 16px);max-height:calc(100dvh - 16px)}}
000314 | @media(max-width:1050px){.cf-operation-filters .cf-operation-inline-filters{grid-template-columns:minmax(0,1fr) minmax(140px,.65fr) auto}}
000315 | @media(max-width:650px){.cf-operation-filters .cf-operation-inline-filters{grid-template-columns:1fr}}
```

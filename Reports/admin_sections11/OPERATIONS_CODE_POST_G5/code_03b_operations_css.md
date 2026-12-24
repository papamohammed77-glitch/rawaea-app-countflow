# Operations — countflow-admin.html lines 368-407

```css
000368 | .cf-operation-progress{margin-top:16px;padding:14px;border:1px solid var(--line);border-radius:12px;background:#fbfdff}
000369 | .cf-operation-progress .headrow{margin-bottom:9px;align-items:center}
000370 | .cf-operation-progress-track{height:10px;border-radius:999px;background:#e8edf3;overflow:hidden}
000371 | .cf-operation-progress-track>span{display:block;height:100%;border-radius:inherit;background:var(--teal);transition:width .25s ease}
000372 | .cf-operation-progress small{display:block;margin-top:8px;color:var(--muted)}
000373 | .cf-operation-team-stats{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin:14px 0}
000374 | .cf-operation-team-stats .stat{min-width:0}
000375 | @media(max-width:760px){.cf-operation-team-stats{grid-template-columns:repeat(2,minmax(0,1fr))}}
000376 | 
000377 | .cf-client-location-manager{max-height:78vh;overflow:auto;text-align:right}
000378 | .cf-client-location-form{padding:14px;border:1px solid var(--line);border-radius:14px;background:#f8fafc;margin:12px 0}
000379 | .cf-client-location-list{margin-top:14px}
000380 | .cf-client-row-actions{display:flex;gap:6px;flex-wrap:wrap}
000381 | 
000382 | .cf-operation-preview-toolbar{display:grid;gap:14px}
000383 | .cf-operation-preview-topbar{display:grid;grid-template-columns:minmax(240px,1fr) auto auto auto;gap:10px;align-items:end}
000384 | .cf-operation-preview-topbar .field{min-width:0}
000385 | .cf-operation-preview-filters{display:grid;grid-template-columns:minmax(160px,1fr) minmax(160px,1fr) minmax(260px,2fr);gap:12px;align-items:start;margin-top:12px}
000386 | .cf-operation-preview-tree{max-height:210px;overflow:auto;border:1px solid var(--line);border-radius:10px;padding:8px;display:grid;gap:4px}
000387 | .cf-operation-preview-tree button{width:100%;text-align:right;background:transparent;border:0;border-radius:7px;padding:5px 8px;color:var(--ink);font-size:12px}
000388 | .cf-operation-preview-tree button:hover,.cf-operation-preview-tree button.active{background:#edf6f7;color:var(--teal)}
000389 | .cf-operation-preview-tree .cf-preview-child{padding-inline-start:calc(10px + var(--depth,0)*14px)}
000390 | .cf-operation-preview-table{min-width:1240px}
000391 | .cf-operation-preview-table .cf-preview-empty td{text-align:center;padding:28px 14px;color:var(--muted);white-space:normal}
000392 | .cf-operation-preview-table .cf-preview-total-hint{display:block;margin-top:4px;color:var(--muted);font-size:11px}
000393 | .cf-operation-preview-table th button{font:inherit;font-weight:800;color:inherit;background:transparent;border:0;padding:0;white-space:nowrap}
000394 | .cf-operation-preview-table th button:hover{color:var(--teal)}
000395 | .cf-operation-preview-table td{vertical-align:middle}
000396 | .cf-operation-preview-table .cf-preview-item-image{width:48px;height:48px;object-fit:contain;border:1px solid var(--line);border-radius:8px;background:#fff}
000397 | .cf-operation-preview-table .cf-preview-duplicate{background:#fff3cd;border-left:4px solid #dc3545}
000398 | .cf-operation-preview-table .cf-operation-preview-location-badge{display:inline-block;background:#f8d7da;color:#842029;border-radius:20px;padding:3px 7px;font-size:11px;font-weight:800;white-space:nowrap}
000399 | .cf-operation-preview-table .cf-preview-expanded td{background:#fff9e8;padding:10px 18px}
000400 | .cf-operation-preview-table .cf-preview-location-list{display:flex;gap:8px;flex-wrap:wrap}
000401 | .cf-operation-preview-table .cf-preview-location-list span{border:1px solid #e6d39b;border-radius:8px;padding:5px 9px;font-size:12px}
000402 | .cf-operation-preview-pager{justify-content:space-between;margin-top:12px}
000403 | .cf-operation-preview-camera{border:1px dashed var(--line);border-radius:10px;padding:12px;margin-top:10px}
000404 | .cf-operation-preview-scanner-mount{max-width:520px;min-height:8px}
000405 | .cf-operation-preview-scanner-mount video{width:100%;max-height:300px;object-fit:cover}
000406 | @media(max-width:1000px){.cf-operation-preview-topbar{grid-template-columns:1fr 1fr}.cf-operation-preview-filters{grid-template-columns:1fr 1fr}.cf-operation-preview-filters>.field:last-child{grid-column:1/-1}}
000407 | @media(max-width:620px){.cf-operation-preview-topbar,.cf-operation-preview-filters{grid-template-columns:1fr}.cf-operation-preview-filters>.field:last-child{grid-column:auto}}
```

# Operations — countflow-admin.html lines 410-426

```css
000410 | <style id="cf-operation-assignment-picker-styles">
000411 | .cf-assignment-results{display:grid;gap:8px;max-height:260px;overflow:auto;padding:8px;border:1px solid var(--border,#d7dee8);border-radius:12px;background:var(--surface,#fff)}
000412 | .cf-assignment-option{display:flex;align-items:center;gap:10px;padding:10px 12px;border:1px solid var(--border,#d7dee8);border-radius:9px;cursor:pointer;background:var(--card,#fff)}
000413 | .cf-assignment-option:has(input:checked){border-color:var(--primary,#2563eb);background:var(--primary-soft,#eff6ff)}
000414 | .cf-assignment-option input{width:18px;height:18px;flex:0 0 auto}
000415 | .cf-assignment-option-main{display:flex;flex-direction:column;gap:2px;min-width:0}
000416 | .cf-assignment-option-main strong{font-size:14px}
000417 | .cf-assignment-option-main small{color:var(--muted,#64748b)}
000418 | .cf-assignment-selected{display:flex;flex-wrap:wrap;gap:6px;min-height:4px;margin:7px 0}
000419 | .cf-assignment-chip{display:inline-flex;align-items:center;gap:7px;padding:5px 9px;border:1px solid var(--primary,#bfdbfe);border-radius:999px;background:var(--primary-soft,#eff6ff);color:var(--primary,#1d4ed8);font-size:12px;cursor:pointer}
000420 | .cf-assignment-chip:hover{background:var(--primary-soft,#dbeafe);transform:none}
000421 | .cf-assignment-chip:focus-visible{outline:2px solid var(--primary,#2563eb);outline-offset:2px}
000422 | .cf-assignment-chip [aria-hidden="true"]{font-size:15px;font-weight:900}
000423 | .cf-assignment-results{max-height:230px}
000424 | .cf-assignment-empty{padding:12px;color:var(--muted,#64748b);text-align:center}
000425 | .cf-assignment-readonly{padding:12px;border:1px dashed var(--border,#cbd5e1);border-radius:10px;color:var(--muted,#64748b)}
000426 | </style>
```

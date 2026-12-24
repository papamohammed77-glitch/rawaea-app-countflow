# Operations CSS — selectors الخاصة بالتبويب
المصدر `countflow-admin.html`، الرأس 3d61a598b0af5601887159415f80e9eebbee6094.

### مجموعات التفاصيل والفلاتر — L265–L276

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
@media(max-width:650px){.cf-operation-filters .cf-operation-primary-filters{grid-template-columns:1fr}}
```
### التقدم ومؤشرات الفريق — L329–L336

```css
.cf-operation-progress{margin-top:16px;padding:14px;border:1px solid var(--line);border-radius:12px;background:#fbfdff}
.cf-operation-progress .headrow{margin-bottom:9px;align-items:center}
.cf-operation-progress-track{height:10px;border-radius:999px;background:#e8edf3;overflow:hidden}
.cf-operation-progress-track>span{display:block;height:100%;border-radius:inherit;background:var(--teal);transition:width .25s ease}
.cf-operation-progress small{display:block;margin-top:8px;color:var(--muted)}
.cf-operation-team-stats{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px;margin:14px 0}
.cf-operation-team-stats .stat{min-width:0}
@media(max-width:760px){.cf-operation-team-stats{grid-template-columns:repeat(2,minmax(0,1fr))}}
```

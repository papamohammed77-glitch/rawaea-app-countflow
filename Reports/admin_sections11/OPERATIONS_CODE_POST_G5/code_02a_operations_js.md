# Project-role navigation for Operations

**Source:** `countflow-admin.html` — lines 1163–1180.

```javascript
001163 |  function applyProjectRoleNavigation(){
001164 |   const a=[...(state.projectModeAccess?.values?.()||[])];
001165 |   const team=state.platformOwner||a.some(x=>x.teamRead||x.teamManage);
001166 |   document.querySelector('.nav-sub[data-subtab="teams"]')?.classList.toggle('hidden',!team);
001167 |   if(!state.projectRoleMode||state.platformOwner)return;
001168 |   const hasOperationScope=a.some(x=>x.operationRead||x.operationManage),monitorOnly=a.some(x=>x.controlRead)&&!hasOperationScope,ops=hasOperationScope||monitorOnly;
001169 |   document.querySelectorAll('.nav[data-tab]').forEach(b=>{const ok=b.dataset.tab==='operations'?ops:b.dataset.tab==='members'?team:false;b.classList.toggle('hidden',!ok);b.disabled=!ok;});
001170 |   const operationsNav=document.querySelector('.nav[data-tab="operations"]'),operationsLabel=monitorOnly?'المراقبة اللحظية':'إدارة العمليات';
001171 |   if(operationsNav){const labelNode=[...operationsNav.childNodes].reverse().find(node=>node.nodeType===3&&String(node.textContent||'').trim());if(labelNode)labelNode.textContent=operationsLabel;else operationsNav.append(document.createTextNode(operationsLabel));operationsNav.setAttribute('aria-label',operationsLabel);}
001172 |   const operationsSection=$('tab-operations'),operationsHeading=operationsSection?.querySelector('.headrow h2'),operationsDescription=operationsSection?.querySelector('.headrow .hint');
001173 |   if(operationsHeading)operationsHeading.textContent=operationsLabel;
001174 |   if(operationsDescription)operationsDescription.textContent=monitorOnly?'عرض المهام وحالة الجرد ونتائج المتابعة للقراءة فقط. لا تتضمن هذه الشاشة إدارة الفريق أو تعديل العمليات.':'كل صف يمثل مهمة جرد مرتبطة بعميل وفرع. افتح المهمة لمتابعة التنفيذ والفريق والنتائج.';
001175 |   $('rolesNav')?.classList.add('hidden');
001176 |   $('supervisorAppLink')?.classList.toggle('hidden',!state.allowedApplicationCodes.has('app.supervisor.access'));
001177 |   $('counterAppLink')?.classList.toggle('hidden',!state.allowedApplicationCodes.has('app.counter.access'));
001178 |   $('monitoringAppLink')?.classList.toggle('hidden',!state.allowedApplicationCodes.has('app.monitoring.access'));
001179 |   if(ops)activateTab('operations');else if(team)activateTab('members');
001180 |  }
```

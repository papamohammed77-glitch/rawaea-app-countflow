# Operations JS — renderer
المصدر `countflow-admin.html`، الرأس 3d61a598b0af5601887159415f80e9eebbee6094.

### المؤشرات والفلاتر والجدول — L3097–L3166

```js
 function renderGlobalOperations(){
  const rawSessions=state.allSessions||[];
  const qaProjectIds=new Set((state.projects||[]).filter(isOverviewQaProject).map(project=>project.id));
  const excludedQaOperations=rawSessions.filter(session=>qaProjectIds.has(session.project_id)).length;
  const all=rawSessions.filter(session=>!qaProjectIds.has(session.project_id));
  $('operationQaExclusionNotice').textContent=excludedQaOperations
   ?'تم استبعاد '+excludedQaOperations.toLocaleString('ar-EG')+' مهمة اختبار من سجلات التشغيل؛ بيانات QA لا تظهر كعمليات عملاء.'
   :'';
  $('kActiveOperations').textContent=all.filter(x=>x.status==='active').length;
  $('kPendingOperations').textContent=all.filter(x=>['planned','paused'].includes(x.status)).length;
  $('kReviewOperations').textContent=all.filter(x=>x.status==='review').length;
  $('kAllOperations').textContent=all.length;
  const q=($('operationSearch')?.value||'').trim().toLowerCase();
  const status=$('operationStatus')?.value||'',typeFilter=$('operationTypeFilter')?.value||'',from=$('operationFrom')?.value||'',to=$('operationTo')?.value||'';
  const rows=all.filter(x=>{
   if(state.operationOverviewSessionIds&&!state.operationOverviewSessionIds.has(x.id))return false;
   const p=state.projects.find(v=>v.id===x.project_id)||{};
   const client=state.clients.find(c=>c.id===p.client_id)||{};
   const branch=state.operationBranches?.get(x.branch_location_id)||{},site=state.operationSites?.get(x.site_location_id)||{};
   const hay=[client.name,client.code,p.name,p.code,x.name,x.operation_code,branch.name,branch.code,site.name,site.code].join(' ').toLowerCase();
   const day=String(x.created_at||'').slice(0,10);
   return (!q||hay.includes(q))&&(!status||x.status===status)&&(!typeFilter||x.operation_type===typeFilter)&&(!from||day>=from)&&(!to||day<=to);
  });
  const sortValue=(x,key)=>{
   const p=state.projects.find(v=>v.id===x.project_id)||{};
   const client=state.clients.find(c=>c.id===p.client_id)||{};
   const branch=state.operationBranches?.get(x.branch_location_id)||{};
   if(key==='client')return client.name||p.name||'';
   if(key==='branch')return branch.name||'';
   if(key==='site')return state.operationSites?.get(x.site_location_id)?.name||'';
   if(key==='team')return Number(state.assignmentCounts[x.id]||0);
   return x[key]??'';
  };
  rows.sort((a,b)=>{
   const av=sortValue(a,state.operationSort),bv=sortValue(b,state.operationSort);
   let cmp;
   if(state.operationSort==='team')cmp=Number(av)-Number(bv);
   else if(['created_at','started_at','closed_at'].includes(state.operationSort))cmp=new Date(av||0)-new Date(bv||0);
   else cmp=String(av).localeCompare(String(bv),'ar',{numeric:true,sensitivity:'base'});
   return state.operationSortAsc?cmp:-cmp;
  });
  $('operationResultCount').textContent=rows.length.toLocaleString('ar-EG')+' مهمة';
  const pageSize=50,totalPages=Math.max(1,Math.ceil(rows.length/pageSize));
  state.operationPage=Math.min(state.operationPage,totalPages);
  const page=rows.slice((state.operationPage-1)*pageSize,state.operationPage*pageSize);
  const cols=[['client','العميل'],['branch','الفرع'],['site','الموقع'],['name','المهمة'],['status','الحالة'],['operation_type','نوع الجرد'],['team','الأفراد المسندون'],['created_at','تاريخ الإنشاء'],['closed_at','تاريخ الإغلاق']];
  const head='<thead><tr>'+cols.map(([k,label])=>'<th><button type="button" class="link" data-sort-operation="'+k+'">'+label+(state.operationSort===k?(state.operationSortAsc?' ↑':' ↓'):'')+'</button></th>').join('')+'<th>إجراء</th></tr></thead>';
  const body=page.map(x=>{
   const p=state.projects.find(v=>v.id===x.project_id)||{};
   const client=state.clients.find(c=>c.id===p.client_id)||{};
   const branch=state.operationBranches?.get(x.branch_location_id)||{},site=state.operationSites?.get(x.site_location_id)||{};
   const type=({full_inventory:'جرد شامل',cycle_count:'جرد دوري',spot_check:'جرد جزئي',recount:'إعادة جرد',audit:'تدقيق',other:'أخرى'})[x.operation_type]||'غير مصنف';
   return '<tr><td><b>'+esc(client.name||p.name||'—')+'</b><span class="sub">'+esc(client.code||'')+'</span></td><td>'+esc(branch.name||'—')+(branch.code?'<span class="sub">'+esc(branch.code)+'</span>':'')+'</td><td>'+esc(site.name||'—')+(site.code?'<span class="sub">'+esc(site.code)+'</span>':'')+'</td><td><b>'+esc(x.name)+'</b><span class="sub">'+esc(x.operation_code||'')+'</span></td><td>'+statusPill(x.status)+'</td><td>'+type+'</td><td>'+Number(state.assignmentCounts[x.id]||0).toLocaleString('ar-EG')+'</td><td>'+date(x.created_at)+'</td><td>'+date(x.closed_at)+'</td><td><button type="button" class="soft" data-open-operation="'+x.id+'">فتح المهمة</button></td></tr>';
  }).join('');
  const hasExplicitFilters=Boolean(q||status||typeFilter||from||to||state.operationOverviewSessionIds);
  const emptyMessage=!all.length
   ?(excludedQaOperations?'لا توجد مهام عملاء مسجلة ضمن مساحات البيانات الحالية. توجد '+excludedQaOperations.toLocaleString('ar-EG')+' مهمة QA مستبعدة من هذا السجل.':'لا توجد مهام مسجلة ضمن مساحات البيانات الحالية. يمكنك إنشاء أول مهمة من زر «مهمة جديدة».')
   :(hasExplicitFilters?'لا توجد مهام تطابق المرشحات الحالية. امسح المرشحات لعرض السجل الكامل.':'لا توجد مهام ضمن نطاق الصلاحيات الحالي.');
  $('operationsTable').innerHTML=rows.length?'<table>'+head+'<tbody>'+body+'</tbody></table>':'<div class="empty">'+emptyMessage+'</div>';
  $('operationsPager').innerHTML='<span class="hint">صفحة '+state.operationPage+' من '+totalPages+' · '+rows.length.toLocaleString('ar-EG')+' مهمة</span><button class="soft" type="button" id="operationPrev" '+(state.operationPage<=1?'disabled':'')+'>السابق</button><button class="soft" type="button" id="operationNext" '+(state.operationPage>=totalPages?'disabled':'')+'>التالي</button>';
  document.querySelectorAll('[data-sort-operation]').forEach(b=>b.onclick=()=>{
   const key=b.dataset.sortOperation;
   if(state.operationSort===key)state.operationSortAsc=!state.operationSortAsc;
   else{state.operationSort=key;state.operationSortAsc=true;}
   renderGlobalOperations();
  });
  document.querySelectorAll('[data-open-operation]').forEach(b=>b.onclick=()=>selectOperation(b.dataset.openOperation));
  $('operationPrev').onclick=()=>{state.operationPage=Math.max(1,state.operationPage-1);renderGlobalOperations();};
  $('operationNext').onclick=()=>{state.operationPage=Math.min(totalPages,state.operationPage+1);renderGlobalOperations();};
 }
```

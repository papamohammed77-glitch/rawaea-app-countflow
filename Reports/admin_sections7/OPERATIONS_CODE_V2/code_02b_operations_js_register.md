# code_02b_operations_js_register.md

Source: countflow-admin.html:3126-3207 (verbatim; 82 lines)

```javascript
function renderGlobalOperations(){
  const rawSessions=state.allSessions||[];
  const qaProjectIds=new Set((state.projects||[]).filter(isOverviewQaProject).map(project=>project.id));
  const excludedQaOperations=rawSessions.filter(session=>qaProjectIds.has(session.project_id)).length;
  const all=rawSessions.filter(session=>!qaProjectIds.has(session.project_id));
  const overviewBySessionId=new Map((state.overviewRows||[]).map(row=>[row.session_id,row]));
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
   const day=String(x.planned_start_at||x.created_at||'').slice(0,10);
   return (!q||hay.includes(q))&&(!status||x.status===status)&&(!typeFilter||x.operation_type===typeFilter)&&(!from||day>=from)&&(!to||day<=to);
  });
  const teamCountFor=x=>(state.teamScopeProjectIds||[]).includes(x.project_id)?Number(state.operationTeamCounts?.[x.id]||0):null;
  const progressFor=x=>{
   const row=overviewBySessionId.get(x.id);
   const total=Number(row?.active_products||0),counted=Number(row?.counted_products||0);
   return total>0?{total,counted,pct:Math.min(100,Math.max(0,counted/total*100))}:null;
  };
  const sortValue=(x,key)=>{
   const p=state.projects.find(v=>v.id===x.project_id)||{};
   const client=state.clients.find(c=>c.id===p.client_id)||{};
   if(key==='client')return client.name||p.name||'';
   if(key==='team')return teamCountFor(x)??-1;
   if(key==='progress')return progressFor(x)?.pct??-1;
   if(key==='date'||key==='created_at')return x.planned_start_at||x.created_at||'';
   return x[key]??'';
  };
  rows.sort((a,b)=>{
   const av=sortValue(a,state.operationSort),bv=sortValue(b,state.operationSort);
   let cmp;
   if(['team','progress'].includes(state.operationSort))cmp=Number(av)-Number(bv);
   else if(['date','created_at','started_at','closed_at'].includes(state.operationSort))cmp=new Date(av||0)-new Date(bv||0);
   else cmp=String(av).localeCompare(String(bv),'ar',{numeric:true,sensitivity:'base'});
   return state.operationSortAsc?cmp:-cmp;
  });
  $('operationResultCount').textContent=rows.length.toLocaleString('ar-EG')+' مهمة';
  const pageSize=50,totalPages=Math.max(1,Math.ceil(rows.length/pageSize));
  state.operationPage=Math.min(state.operationPage,totalPages);
  const page=rows.slice((state.operationPage-1)*pageSize,state.operationPage*pageSize);
  const cols=[['name','اسم العملية'],['client','العميل'],['status','الحالة'],['progress','التقدم'],['team','الفريق'],['date','التاريخ']];
  const head='<thead><tr>'+cols.map(([k,label])=>'<th><button type="button" class="link" data-sort-operation="'+k+'">'+label+(state.operationSort===k?(state.operationSortAsc?' ↑':' ↓'):'')+'</button></th>').join('')+'</tr></thead>';
  const body=page.map(x=>{
   const p=state.projects.find(v=>v.id===x.project_id)||{};
   const client=state.clients.find(c=>c.id===p.client_id)||{};
   const progress=progressFor(x),teamCount=teamCountFor(x);
   const progressMarkup=progress
    ?'<div class="cf-operation-progress-cell"><strong>'+progress.pct.toFixed(1)+'%</strong><span class="track" role="progressbar" aria-label="تقدم '+esc(x.name)+'" aria-valuemin="0" aria-valuemax="100" aria-valuenow="'+progress.pct.toFixed(1)+'"><span style="width:'+progress.pct.toFixed(1)+'%"></span></span><small>'+progress.counted.toLocaleString('ar-EG')+' / '+progress.total.toLocaleString('ar-EG')+' صنف</small></div>'
    :'<span class="hint" title="بيانات التقدم غير متاحة ضمن النطاق الحالي">—</span>';
   return '<tr class="cf-operation-row" data-open-operation="'+esc(x.id)+'" tabindex="0" role="button" aria-label="فتح تفاصيل العملية: '+esc(x.name)+'"><td><b>'+esc(x.name||'عملية بدون اسم')+'</b></td><td>'+esc(client.name||p.name||'—')+'</td><td>'+statusPill(x.status)+'</td><td>'+progressMarkup+'</td><td>'+(teamCount===null?'—':teamCount.toLocaleString('ar-EG'))+'</td><td>'+date(x.planned_start_at||x.created_at)+'</td></tr>';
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
  document.querySelectorAll('#operationsTable tbody tr[data-open-operation]').forEach(row=>{
   const open=()=>selectOperation(row.dataset.openOperation).catch(error=>fail('تعذر فتح تفاصيل العملية',error));
   row.onclick=open;
   row.onkeydown=event=>{if(event.key==='Enter'||event.key===' '){event.preventDefault();open();}};
  });
  $('operationPrev').onclick=()=>{state.operationPage=Math.max(1,state.operationPage-1);renderGlobalOperations();};
  $('operationNext').onclick=()=>{state.operationPage=Math.min(totalPages,state.operationPage+1);renderGlobalOperations();};
 }
```


# Operations register rendering, filtering and live updates

**Source:** `countflow-admin.html` — lines 3284–3398.

```javascript
003284 | function renderGlobalOperations(){
003285 |   const rawSessions=state.allSessions||[];
003286 |   const qaProjectIds=new Set((state.projects||[]).filter(isOverviewQaProject).map(project=>project.id));
003287 |   const excludedQaOperations=rawSessions.filter(session=>qaProjectIds.has(session.project_id)).length;
003288 |   const all=rawSessions.filter(session=>!qaProjectIds.has(session.project_id));
003289 |   const overviewBySessionId=new Map((state.overviewRows||[]).map(row=>[row.session_id,row]));
003290 |   $('operationQaExclusionNotice').textContent=excludedQaOperations
003291 |    ?'تم استبعاد '+excludedQaOperations.toLocaleString('ar-EG')+' مهمة اختبار من سجلات التشغيل؛ بيانات QA لا تظهر كعمليات عملاء.'
003292 |    :'';
003293 |   const q=($('operationSearch')?.value||'').trim().toLowerCase();
003294 |   const status=$('operationStatus')?.value||'',typeFilter=$('operationTypeFilter')?.value||'',from=$('operationFrom')?.value||'',to=$('operationTo')?.value||'';
003295 |   const rows=all.filter(x=>{
003296 |    if(state.operationOverviewSessionIds&&!state.operationOverviewSessionIds.has(x.id))return false;
003297 |    const p=state.projects.find(v=>v.id===x.project_id)||{};
003298 |    const client=state.clients.find(c=>c.id===p.client_id)||{};
003299 |    const branch=state.operationBranches?.get(x.branch_location_id)||{},site=state.operationSites?.get(x.site_location_id)||{};
003300 |    const hay=[client.name,client.code,p.name,p.code,x.name,x.operation_code,branch.name,branch.code,site.name,site.code].join(' ').toLowerCase();
003301 |    const day=String(x.planned_start_at||x.created_at||'').slice(0,10);
003302 |    return (!q||hay.includes(q))&&(!status||x.status===status)&&(!typeFilter||x.operation_type===typeFilter)&&(!from||day>=from)&&(!to||day<=to);
003303 |   });
003304 |   const teamCountFor=x=>(state.teamScopeProjectIds||[]).includes(x.project_id)?Number(state.operationTeamCounts?.[x.id]||0):null;
003305 |   const progressFor=x=>{
003306 |    const row=overviewBySessionId.get(x.id);
003307 |    const total=Number(row?.active_products||0),counted=Number(row?.counted_products||0);
003308 |    return total>0?{total,counted,pct:Math.min(100,Math.max(0,counted/total*100))}:null;
003309 |   };
003310 |   const sortValue=(x,key)=>{
003311 |    const p=state.projects.find(v=>v.id===x.project_id)||{};
003312 |    const client=state.clients.find(c=>c.id===p.client_id)||{};
003313 |    if(key==='client')return client.name||p.name||'';
003314 |    if(key==='team')return teamCountFor(x)??-1;
003315 |    if(key==='progress')return progressFor(x)?.pct??-1;
003316 |    if(key==='date'||key==='created_at')return x.planned_start_at||x.created_at||'';
003317 |    return x[key]??'';
003318 |   };
003319 |   rows.sort((a,b)=>{
003320 |    const av=sortValue(a,state.operationSort),bv=sortValue(b,state.operationSort);
003321 |    let cmp;
003322 |    if(['team','progress'].includes(state.operationSort))cmp=Number(av)-Number(bv);
003323 |    else if(['date','created_at','started_at','closed_at'].includes(state.operationSort))cmp=new Date(av||0)-new Date(bv||0);
003324 |    else cmp=String(av).localeCompare(String(bv),'ar',{numeric:true,sensitivity:'base'});
003325 |    return state.operationSortAsc?cmp:-cmp;
003326 |   });
003327 |   $('operationResultCount').textContent=rows.length.toLocaleString('ar-EG')+' مهمة';
003328 |   const pageSize=50,totalPages=Math.max(1,Math.ceil(rows.length/pageSize));
003329 |   state.operationPage=Math.min(state.operationPage,totalPages);
003330 |   const page=rows.slice((state.operationPage-1)*pageSize,state.operationPage*pageSize);
003331 |   const cols=[['name','العملية'],['client','العميل'],['status','الحالة'],['progress','التقدم'],['team','الفرق'],['date','تاريخ البداية']];
003332 |   const head='<thead><tr>'+cols.map(([k,label])=>'<th><button type="button" class="link" data-sort-operation="'+k+'">'+label+(state.operationSort===k?(state.operationSortAsc?' ↑':' ↓'):'')+'</button></th>').join('')+'<th>الإجراءات</th></tr></thead>';
003333 |   const body=page.map(x=>{
003334 |    const p=state.projects.find(v=>v.id===x.project_id)||{};
003335 |    const client=state.clients.find(c=>c.id===p.client_id)||{};
003336 |    const progress=progressFor(x),teamCount=teamCountFor(x);
003337 |    const progressMarkup=progress
003338 |     ?'<div class="cf-operation-progress-cell"><strong>'+progress.pct.toFixed(1)+'%</strong><span class="track" role="progressbar" aria-label="تقدم '+esc(x.name)+'" aria-valuemin="0" aria-valuemax="100" aria-valuenow="'+progress.pct.toFixed(1)+'"><span style="width:'+progress.pct.toFixed(1)+'%"></span></span><small>'+progress.counted.toLocaleString('ar-EG')+' / '+progress.total.toLocaleString('ar-EG')+' صنف</small></div>'
003339 |     :'<span class="hint" title="بيانات التقدم غير متاحة ضمن النطاق الحالي">—</span>';
003340 |    return '<tr class="cf-operation-row"><td><b>'+esc(x.name||'عملية بدون اسم')+'</b>'+(x.operation_code?'<span class="sub">كود: '+esc(x.operation_code)+'</span>':'')+'</td><td>'+esc(client.name||p.name||'—')+'</td><td>'+statusPill(x.status)+'</td><td>'+progressMarkup+'</td><td>'+(teamCount===null?'—':teamCount.toLocaleString('ar-EG'))+'</td><td>'+date(x.planned_start_at||x.created_at)+'</td><td><div class="cf-operation-row-actions"><button type="button" class="soft" data-operation-details="'+esc(x.id)+'" aria-label="تفاصيل العملية">التفاصيل</button><button type="button" class="soft" data-operation-preview="'+esc(x.id)+'" aria-label="نتائج الجرد">النتائج</button><button type="button" class="primary" data-operation-edit="'+esc(x.id)+'" aria-label="تعديل العملية">تعديل</button></div></td></tr>';
003341 |   }).join('');
003342 |   const hasExplicitFilters=Boolean(q||status||typeFilter||from||to||state.operationOverviewSessionIds);
003343 |   const emptyMessage=!all.length
003344 |    ?(excludedQaOperations?'لا توجد مهام عملاء مسجلة ضمن مساحات البيانات الحالية. توجد '+excludedQaOperations.toLocaleString('ar-EG')+' مهمة QA مستبعدة من هذا السجل.':'لا توجد مهام مسجلة ضمن مساحات البيانات الحالية. يمكنك إنشاء أول مهمة من زر «مهمة جديدة».')
003345 |    :(hasExplicitFilters?'لا توجد مهام تطابق المرشحات الحالية. امسح المرشحات لعرض السجل الكامل.':'لا توجد مهام ضمن نطاق الصلاحيات الحالي.');
003346 |   $('operationsTable').innerHTML=rows.length?'<table>'+head+'<tbody>'+body+'</tbody></table>':'<div class="empty">'+emptyMessage+'</div>';
003347 |   $('operationsPager').innerHTML='<span class="hint">صفحة '+state.operationPage+' من '+totalPages+' · '+rows.length.toLocaleString('ar-EG')+' مهمة</span><button class="soft" type="button" id="operationPrev" '+(state.operationPage<=1?'disabled':'')+'>السابق</button><button class="soft" type="button" id="operationNext" '+(state.operationPage>=totalPages?'disabled':'')+'>التالي</button>';
003348 |      document.querySelectorAll('#operationsTable [data-operation-details]').forEach(button=>button.onclick=()=>openOperationDetails(button.dataset.operationDetails).catch(error=>fail('تعذر فتح تفاصيل العملية وفريقها',error)));
003349 |      document.querySelectorAll('#operationsTable [data-operation-preview]').forEach(button=>button.onclick=()=>openOperationPreview(button.dataset.operationPreview).catch(error=>fail('تعذر فتح سجل العد والفروقات',error)));
003350 |    document.querySelectorAll('#operationsTable [data-operation-edit]').forEach(button=>button.onclick=()=>openOperationEdit(button.dataset.operationEdit).catch(error=>fail('تعذر فتح صفحة تعديل العملية',error)));
003351 | document.querySelectorAll('[data-sort-operation]').forEach(b=>b.onclick=()=>{
003352 |    const key=b.dataset.sortOperation;
003353 |    if(state.operationSort===key)state.operationSortAsc=!state.operationSortAsc;
003354 |    else{state.operationSort=key;state.operationSortAsc=true;}
003355 |    renderGlobalOperations();
003356 |   });
003357 |   $('operationPrev').onclick=()=>{state.operationPage=Math.max(1,state.operationPage-1);renderGlobalOperations();};
003358 |   $('operationNext').onclick=()=>{state.operationPage=Math.min(totalPages,state.operationPage+1);renderGlobalOperations();};
003359 |  }
003360 |  
003361 |  function stopGlobalRealtime(){
003362 |   if(state.globalChannel){if(typeof state.globalChannel.stop==='function')state.globalChannel.stop();else db.removeChannel(state.globalChannel).catch(()=>{});state.globalChannel=null;}
003363 |   if(state.globalPollTimer){clearInterval(state.globalPollTimer);state.globalPollTimer=null;}
003364 |   if(state.globalRefreshTimer){clearTimeout(state.globalRefreshTimer);state.globalRefreshTimer=null;}
003365 |  }
003366 |  function handleGlobalRefreshFailure(error){
003367 |   console.warn('[CountFlow Admin] background global refresh failed; the last successful snapshot remains visible',error);
003368 |   if(state.globalOperationsLoaded){
003369 |    const label=$('overviewConnectionState');
003370 |    if(label)label.textContent='تعذر تحديث البيانات؛ يعرض النظام آخر لقطة ناجحة دون مسح السجلات.';
003371 |    return;
003372 |   }
003373 |   fail('تعذر تحميل العمليات العامة',error);
003374 |  }
003375 |  function scheduleGlobalRefresh(){
003376 |   clearTimeout(state.globalRefreshTimer);state.globalRefreshTimer=setTimeout(()=>loadGlobalOperations().catch(handleGlobalRefreshFailure),450);
003377 |  }
003378 |  function subscribeGlobalRealtime(){
003379 |   stopGlobalRealtime();
003380 |   if(!state.projects.length||!state.user){state.overviewRealtimeStatus='IDLE';return;}
003381 |   const filters=[];state.projects.forEach(p=>['count_sessions','count_members','count_entries','count_assignments','count_teams','count_team_members','count_session_teams','count_session_team_members'].forEach(table=>filters.push({table,filter:'project_id=eq.'+p.id,event:'*'})));
003382 |   state.globalChannel=window.CF_Core.watchPostgresChanges(db,{
003383 |    channelName:'countflow-admin-global-'+state.user.id,
003384 |    filters,onInvalidate:scheduleGlobalRefresh,reconcileMs:30000,
003385 |    onStatus:status=>{
003386 |     state.overviewRealtimeStatus=status;
003387 |     const label=$('overviewConnectionState');
003388 |     if(label&&!state.overviewError){
003389 |      label.textContent=status==='SUBSCRIBED'?'مزامنة آنية متصلة · مراجعة دورية كل 30 ثانية':(status==='CHANNEL_ERROR'||status==='TIMED_OUT'||status==='CLOSED'?'القناة الآنية غير متصلة · المراجعة الدورية مستمرة':'جارٍ الاتصال بالمزامنة الآنية…');
003390 |     }
003391 |     // Initial global data is loaded before subscribing; do not immediately blank and reload the Operations table.
003392 |    }
003393 |   });
003394 |   if(!state.globalChannel){
003395 |    state.overviewRealtimeStatus='POLLING';
003396 |    state.globalPollTimer=setInterval(()=>{if(!document.hidden)loadGlobalOperations().catch(handleGlobalRefreshFailure);},30000);
003397 |   }
003398 |  }
```

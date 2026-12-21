# code_02d_operations_js_metrics_and_entry_ledger.md

Source: countflow-admin.html:3474-3583 (verbatim; 110 lines)

```javascript
 async function loadOperationMetrics(){
  const s=state.selectedSession;if(!s)return;
  const [ec,pc,k]=await Promise.all([
   db.from('count_entries').select('id',{count:'exact',head:true}).eq('session_id',s.id),
   db.from('count_products').select('id',{count:'exact',head:true}).eq('project_id',s.project_id).eq('is_active',true),
   db.rpc('count_session_kpis',{p_session_id:s.id})
  ]);
  if(ec.error||pc.error||k.error)throw(ec.error||pc.error||k.error);
  $('operationEntryCount').textContent=ec.count||0;$('operationProductCount').textContent=pc.count||0;
  const kpi=Array.isArray(k.data)?(k.data[0]||{}):(k.data||{}),expected=Number(kpi.expected_positions||0),counted=Number(kpi.counted_positions||0),totalProducts=Number(kpi.total_products||pc.count||0),countedProducts=Number(kpi.counted_products||0);
  const coverage=totalProducts>0?Math.min(100,countedProducts/totalProducts*100):(expected>0?Math.min(100,counted/expected*100):null);
  $('operationCoverage').textContent=coverage==null?'—':coverage.toFixed(1)+'%';
  $('operationProgressLabel').textContent=totalProducts>0?countedProducts.toLocaleString('ar-EG')+' من '+totalProducts.toLocaleString('ar-EG')+' صنف':(expected>0?counted.toLocaleString('ar-EG')+' من '+expected.toLocaleString('ar-EG')+' موضع':'لا توجد قاعدة أصناف/أرصدة مرجعية بعد');
  $('operationProgressBar').style.width=(coverage==null?0:coverage)+'%';
  $('operationProgressCaption').textContent=coverage==null?'يظهر تقدم التغطية بعد تحميل الأصناف أو الأرصدة المرجعية.':(coverage.toFixed(1)+'% من أصناف المهمة لها نتائج عد مسجلة.');
 }
 async function openOperationTeamKpiModal(){
  const s=state.selectedSession;
  if(!s||!(state.platformOwner||state.memberManageProjects?.has(s.project_id)||state.operationManageProjects?.has(s.project_id)))return notify('لا تملك صلاحية عرض مؤشرات فريق هذه المهمة.',true);
  $('operationTeamKpiModal').classList.remove('hidden');
  await loadOperationMemberKpis();
 }
 function closeOperationTeamKpiModal(){
  if(!$('operationTeamKpiModal'))return;
  $('operationTeamKpiModal').classList.add('hidden');state.operationMemberKpisRequestToken++;
 }
 async function loadOperationMemberKpis(){
  const s=state.selectedSession;if(!s)return;
  const token=++state.operationMemberKpisRequestToken;
  $('operationTeamKpiTable').innerHTML='<div class="empty">جار تحميل مؤشرات أعضاء الفريق…</div>';
  const [members,kpi]=await Promise.all([
   db.rpc('count_operation_member_kpis',{p_session_id:s.id}),
   db.rpc('count_session_kpis',{p_session_id:s.id})
  ]);
  if(members.error||kpi.error)throw(members.error||kpi.error);
  if(token!==state.operationMemberKpisRequestToken||state.selectedSession?.id!==s.id)return;
  const rows=Array.isArray(members.data)?members.data:[],summary=Array.isArray(kpi.data)?(kpi.data[0]||{}):(kpi.data||{});
  const events=rows.reduce((sum,x)=>sum+Number(x.count_events||0),0);
  $('operationTeamKpiStats').innerHTML=[
   ['أعضاء لهم إسناد أو نشاط',rows.length],
   ['أحداث المسح',events.toLocaleString('ar-EG')],
   ['أصناف معدودة فريدة للمهمة',Number(summary.counted_products||0).toLocaleString('ar-EG')],
   ['أعضاء متصلون',Number(summary.online_members||0).toLocaleString('ar-EG')]
  ].map(([label,value])=>'<article class="stat"><small>'+label+'</small><strong>'+value+'</strong></article>').join('');
  $('operationTeamKpiTable').innerHTML=rows.length?'<table><thead><tr><th>عضو الفريق</th><th>الدور</th><th>حالة الإسناد</th><th>الأصناف الفريدة</th><th>عمليات المسح</th><th>المواقع</th><th>آخر نشاط</th></tr></thead><tbody>'+rows.map(x=>'<tr><td><b>'+esc(x.display_name)+'</b><span class="sub">'+esc(x.username||'')+'</span></td><td>'+esc(roleName(x.member_role))+'</td><td>'+statusPill(x.assignment_status)+'</td><td><strong>'+Number(x.counted_products||0).toLocaleString('ar-EG')+'</strong></td><td>'+Number(x.count_events||0).toLocaleString('ar-EG')+'</td><td>'+Number(x.counted_locations||0).toLocaleString('ar-EG')+'</td><td>'+date(x.last_counted_at)+'</td></tr>').join('')+'</tbody></table>':'<div class="empty">لم يُسند أعضاء إلى هذه المهمة أو لم يبدأ أي عضو تسجيل العد بعد.</div>';
 }
 function operationLocationContext(locationId,locationMap){
  const trail=[];let current=locationMap.get(locationId),guard=0;
  while(current&&guard++<12){trail.push(current);current=current.parent_id?locationMap.get(current.parent_id):null;}
  const department=trail.find(x=>x.location_type==='department');
  const shelf=trail.find(x=>['shelf','aisle','bin','rack','zone'].includes(x.location_type));
  return {department:department?.name||'—',shelf:shelf?.name||(trail[0]?.name||'—')};
 }
 async function loadOperationRecentEntries(){
  const s=state.selectedSession;if(!s)return;
  const token=++state.operationRecentRequestToken,columns='id,product_id,location_id,member_id,quantity,unit,scan_code,counted_at';
  const offset=state.operationEntryPage*state.operationEntryPageSize;
  $('operationRecentEntries').innerHTML='<div class="empty">جار تحميل أحدث عمليات المسح…</div>';
  $('operationEntryTable').innerHTML='<div class="empty">جار تحميل سجل الأصناف…</div>';
  const [recentResult,pageResult]=await Promise.all([
   db.from('count_entries').select(columns).eq('session_id',s.id).order('counted_at',{ascending:false}).limit(10),
   db.from('count_entries').select(columns,{count:'exact'}).eq('session_id',s.id).order('counted_at',{ascending:false}).range(offset,offset+state.operationEntryPageSize-1)
  ]);
  if(recentResult.error||pageResult.error)throw(recentResult.error||pageResult.error);
  if(token!==state.operationRecentRequestToken||state.selectedSession?.id!==s.id)return;
  const recentRows=recentResult.data||[],pageRows=pageResult.data||[],total=Number(pageResult.count||0);
  const pageCount=Math.max(1,Math.ceil(total/state.operationEntryPageSize));
  if(state.operationEntryPage>=pageCount&&state.operationEntryPage>0){state.operationEntryPage=pageCount-1;return loadOperationRecentEntries();}
  $('operationEntryPageLabel').textContent=total?('صفحة '+(state.operationEntryPage+1).toLocaleString('ar-EG')+' من '+pageCount.toLocaleString('ar-EG')+' · '+total.toLocaleString('ar-EG')+' سجل'):'لا توجد سجلات';
  $('operationEntriesPrev').disabled=state.operationEntryPage<=0;
  $('operationEntriesNext').disabled=state.operationEntryPage>=pageCount-1||total===0;
  const rows=[...new Map([...recentRows,...pageRows].map(x=>[x.id,x])).values()];
  if(!rows.length){
   $('operationRecentEntries').innerHTML='<div class="empty">لم تُسجل عمليات مسح لهذه المهمة بعد.</div>';
   $('operationEntryTable').innerHTML='<div class="empty">ستظهر الأصناف هنا بعد أول عملية عد.</div>';
   return;
  }
  const productIds=[...new Set(rows.map(x=>x.product_id).filter(Boolean))],memberIds=[...new Set(rows.map(x=>x.member_id).filter(Boolean))],locationIds=[...new Set(rows.map(x=>x.location_id).filter(Boolean))];
  const [products,members]=await Promise.all([
   productIds.length?db.from('count_products').select('id,name,sku,barcode').eq('project_id',s.project_id).in('id',productIds):Promise.resolve({data:[],error:null}),
   memberIds.length?db.from('count_members').select('id,display_name,username').eq('project_id',s.project_id).in('id',memberIds):Promise.resolve({data:[],error:null})
  ]);
  if(products.error||members.error)throw(products.error||members.error);
  const locationMap=new Map((state.locations||[]).map(x=>[x.id,x]));
  let pending=locationIds.filter(id=>!locationMap.has(id)),depth=0;
  while(pending.length&&depth++<12){
   const {data,error:locationError}=await db.from('count_locations').select('id,parent_id,location_type,name,code').eq('project_id',s.project_id).in('id',pending);
   if(locationError)throw locationError;
   const next=[];(data||[]).forEach(x=>{locationMap.set(x.id,x);if(x.parent_id&&!locationMap.has(x.parent_id))next.push(x.parent_id);});
   pending=[...new Set(next)];
  }
  const productMap=new Map((products.data||[]).map(x=>[x.id,x])),memberMap=new Map((members.data||[]).map(x=>[x.id,x]));
  if(token!==state.operationRecentRequestToken||state.selectedSession?.id!==s.id)return;
  const rowHtml=items=>items.map(x=>{
   const product=productMap.get(x.product_id)||{},member=memberMap.get(x.member_id)||{},loc=operationLocationContext(x.location_id,locationMap);
   return '<tr><td>'+esc(loc.department)+'</td><td>'+esc(loc.shelf)+'</td><td><b>'+esc(product.name||product.sku||'صنف غير معروف')+'</b></td><td>'+esc(x.scan_code||product.barcode||product.sku||'—')+'</td><td>'+esc(x.unit||'—')+'</td><td><strong>'+esc(x.quantity)+'</strong></td><td>'+esc(member.display_name||member.username||'—')+'</td><td>'+date(x.counted_at)+'</td></tr>';
  }).join('');
  const headers='<thead><tr><th>القسم</th><th>الرف / الموقع</th><th>الصنف</th><th>الباركود</th><th>الوحدة</th><th>الكمية</th><th>مسؤول الجرد</th><th>وقت المسح</th></tr></thead>';
  $('operationRecentEntries').innerHTML=recentRows.length?'<table>'+headers+'<tbody>'+rowHtml(recentRows)+'</tbody></table>':'<div class="empty">لم تُسجل عمليات مسح لهذه المهمة بعد.</div>';
  $('operationEntryTable').innerHTML=pageRows.length?'<table>'+headers+'<tbody>'+rowHtml(pageRows)+'</tbody></table>':'<div class="empty">لا توجد نتائج في هذه الصفحة.</div>';
 }
 async function loadOperationImportHistory(){
  const s=state.selectedSession;if(!s)return;
  const {data,error}=await db.from('count_import_batches').select('id,source_name,source_format,row_count,accepted_count,rejected_count,status,created_at,metadata').eq('session_id',s.id).order('created_at',{ascending:false}).limit(30);
  if(error){$('operationImportHistory').textContent='تعذر تحميل سجل الاستيراد. حاول تحديث الصفحة.';return;}
  $('operationImportHistory').innerHTML=(data||[]).length?'<table><thead><tr><th>الملف</th><th>الحالة</th><th>صفوف</th><th>مقبول</th><th>مرفوض</th><th>التاريخ</th><th>الإجراء</th></tr></thead><tbody>'+(data||[]).map(x=>{
   const canResume=x.status==='committing'&&x.metadata?.import_surface!=='countflow-admin';
   return '<tr><td>'+esc(x.source_name)+'</td><td>'+statusPill(x.status)+'</td><td>'+x.row_count+'</td><td>'+x.accepted_count+'</td><td>'+x.rejected_count+'</td><td>'+date(x.created_at)+'</td><td><div class="actions">'+(canResume?'<button type="button" class="primary" data-resume-operation-import="'+x.id+'">استكمال الاعتماد</button>':'')+'<button type="button" class="soft" data-operation-import-detail="'+x.id+'">تفاصيل النتائج</button></div></td></tr>';
  }).join('')+'</tbody></table>':'<div class="empty">لا توجد دفعات استيراد لهذه العملية.</div>';
  $('operationImportHistory').querySelectorAll('[data-operation-import-detail]').forEach(b=>b.onclick=()=>showProductImportDetails(b.dataset.operationImportDetail,'operationImportDetails'));
```


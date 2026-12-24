# Supervisor JavaScript — 641–830

Source range: Countflow-supervisor.html 641–830 (verbatim).

~~~javascript
 panel.classList.remove('hidden');
 rowsEl.innerHTML='<div class="muted">جارٍ تحميل سجلات الباركود غير المعروفة…</div>';
 const escapeUnknownValue=value=>String(value??'').replace(/[&<>"']/g,ch=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[ch]));
 try{
  const {data,error}=await sb.from('count_entries')
   .select('id,member_id,product_id,location_id,branch_location_id,raw_barcode,raw_shelf_barcode,raw_branch_barcode,quantity,unit,scan_code,counted_at')
   .eq('project_id',projectId).eq('session_id',sessionId)
   .or('product_id.is.null,location_id.is.null,branch_location_id.is.null')
   .order('counted_at',{ascending:false}).limit(200);
  if(error)throw error;
  if(token!==unknownCountEntriesRequest||project?.id!==projectId||session?.id!==sessionId)return;
  const rows=(data||[]).filter(row=>
   (!row.product_id&&!!row.raw_barcode)||
   (!row.location_id&&!!row.raw_shelf_barcode)||
   (!row.branch_location_id&&!!row.raw_branch_barcode)
  );
  countEl.textContent=rows.length.toLocaleString('ar-EG');
  if(!rows.length){rowsEl.innerHTML='<div class="muted">لا توجد سجلات جرد غير معروفة في هذه العملية.</div>';return}
  const productIds=[...new Set(rows.map(row=>row.product_id).filter(Boolean))];
  const locationIds=[...new Set(rows.flatMap(row=>[row.location_id,row.branch_location_id]).filter(Boolean))];
  const productNames=new Map(),locationNames=new Map();
  for(let i=0;i<productIds.length;i+=100){
   const result=await sb.from('count_products').select('id,name,barcode').in('id',productIds.slice(i,i+100)).eq('project_id',projectId);
   if(result.error)throw result.error;
   for(const item of result.data||[])productNames.set(item.id,item.name||item.barcode||'صنف معروف');
  }
  for(let i=0;i<locationIds.length;i+=100){
   const result=await sb.from('count_locations').select('id,name,code').in('id',locationIds.slice(i,i+100)).eq('project_id',projectId);
   if(result.error)throw result.error;
   for(const item of result.data||[])locationNames.set(item.id,item.name||item.code||'موقع معروف');
  }
  if(token!==unknownCountEntriesRequest||project?.id!==projectId||session?.id!==sessionId)return;
  rowsEl.innerHTML=rows.map(row=>{
   const unknownProduct=!row.product_id&&!!row.raw_barcode;
   const unknownShelf=!row.location_id&&!!row.raw_shelf_barcode;
   const unknownBranch=!row.branch_location_id&&!!row.raw_branch_barcode;
   const unknownKind=unknownProduct?'صنف غير معروف':unknownShelf?'رف غير معروف':unknownBranch?'فرع غير معروف':'بيانات غير مكتملة';
   const badges=[
    row.raw_barcode?'<span>باركود الصنف: '+escapeUnknownValue(row.raw_barcode)+(row.product_id?' · '+escapeUnknownValue(productNames.get(row.product_id)||'صنف مربوط'):' · غير معروف')+'</span>':'',
    row.raw_branch_barcode?'<span>باركود الفرع: '+escapeUnknownValue(row.raw_branch_barcode)+(row.branch_location_id?' · '+escapeUnknownValue(locationNames.get(row.branch_location_id)||'فرع مربوط'):' · غير معروف')+'</span>':'',
    row.raw_shelf_barcode?'<span>باركود الرف: '+escapeUnknownValue(row.raw_shelf_barcode)+(row.location_id?' · '+escapeUnknownValue(locationNames.get(row.location_id)||'رف مربوط'):' · غير معروف')+'</span>':''
   ].filter(Boolean).join('');
   const time=row.counted_at?new Date(row.counted_at).toLocaleString('ar-EG'):'—';
   const badge=unknownProduct||unknownShelf||unknownBranch?'<span class="unknown-badge">غير معروف</span>':'<span class="unknown-badge">سياق غير مكتمل</span>';
   return '<article class="unknown-count-entry-card"><div style="display:flex;justify-content:space-between;gap:8px;align-items:center"><strong>'+unknownKind+'</strong>'+badge+'</div><div class="unknown-code">'+badges+'</div><div class="unknown-meta"><span>الكمية: '+escapeUnknownValue(Number(row.quantity).toLocaleString('ar-EG',{maximumFractionDigits:6}))+' '+escapeUnknownValue(row.unit||'وحدة')+'</span><span>العداد: '+escapeUnknownValue(row.member_id||'—')+'</span><span>'+escapeUnknownValue(time)+'</span></div></article>';
  }).join('');
 }catch(error){
  if(token!==unknownCountEntriesRequest)return;
  console.error('Supervisor unknown count entries load failed',error);
  rowsEl.innerHTML='<div class="muted" role="status">تعذر تحميل سجلات الجرد غير المعروفة. أعد التحديث؛ لم يتم تغيير أي سجل.</div>';
 }
}
async function loadPendingIntakes(){
 const token=++supervisorPendingRequest,sessionId=session?.id||null,projectId=project?.id||null;
 if(!sessionId||!projectId){supervisorPendingIntakes=[];supervisorPendingResolutions=[];renderPendingIntakes();return}
 const box=$('pendingIntakesRows');if(box)box.innerHTML='<div class="heat-empty">جارٍ تحميل السجلات الميدانية…</div>';
 try{
  const {data,error}=await sb.from('count_pending_intakes')
   .select('id,project_id,session_id,member_id,device_id,scan_kind,scan_code,site_parent_location_id,site_location_id,site_intake_id,shelf_location_id,shelf_intake_id,product_id,quantity,unit,counted_at,created_at')
   .eq('project_id',projectId).eq('session_id',sessionId).order('created_at',{ascending:false}).limit(500);
  if(error)throw error;
  const rows=data||[],ids=rows.map(row=>row.id);let resolutions=[];
  if(ids.length){
   const response=await sb.from('count_pending_intake_resolutions')
    .select('intake_id,resolved_location_id,resolved_product_id,count_entry_id,approved_unit,resolved_at')
    .in('intake_id',ids);
   if(response.error)throw response.error;resolutions=response.data||[];
  }
  if(token!==supervisorPendingRequest||session?.id!==sessionId||project?.id!==projectId)return;
  supervisorPendingIntakes=rows;supervisorPendingResolutions=resolutions;renderPendingIntakes();
 }catch(error){
  if(token!==supervisorPendingRequest)return;
  console.warn('[CountFlow Supervisor] pending intake read failed:',error);
  supervisorPendingIntakes=[];supervisorPendingResolutions=[];
  if(box)box.innerHTML='<div class="heat-empty">تعذر تحميل السجلات الميدانية. تحقق من صلاحية عرض الفريق والاتصال ثم أعد المحاولة.</div>';
  $('pendingIntakeCount').textContent='—';
 }
}

 await loadUnknownCountEntries();

async function loadLive(){
 const setText=(id,value)=>{const element=$(id);if(element)element.textContent=value};
 if(!session){
  const emptyMessage=(!project||!sessionRows.length)?'لا توجد مهام مسندة إليك حالياً.':'اختر عملية لعرض نشاط العد.';
  $('liveRows').innerHTML='<tr><td colspan="8">'+emptyMessage+'</td></tr>';
  setText('liveToday','0');setText('liveMinute','0');setText('progressText','0 / 0');setText('progressHint','');
  const progressBar=$('progressBar');if(progressBar)progressBar.style.width='0%';
  heatmapData=null;renderHeatmap(null);return;
 }let entryQuery=sb.from('count_entries').select('id,quantity,unit,scan_code,counted_at,member_id,product_id,location_id').eq('project_id',project.id).eq('session_id',session.id);if(heatmapLocationFilter!==undefined)entryQuery=heatmapLocationFilter?entryQuery.eq('location_id',heatmapLocationFilter):entryQuery.is('location_id',null);const {data,error}=await entryQuery.order('counted_at',{ascending:false}).limit(150);if(error){console.warn('Supervisor entries load failed',error);toast('تعذر تحميل عمليات الجرد. حاول مرة أخرى.');return}const rows=data||[];const ids=[...new Set(rows.map(x=>x.product_id).filter(Boolean))],locIds=[...new Set(rows.map(x=>x.location_id).filter(Boolean))],entryIds=rows.map(x=>x.id);const liveMemberIds=[...new Set(rows.map(x=>x.member_id).filter(Boolean))];const [m,p,l,k,e]=await Promise.all([liveMemberIds.length?sb.from('count_members').select('id,display_name').eq('project_id',project.id).in('id',liveMemberIds):Promise.resolve({data:[]}),ids.length?sb.from('count_products').select('id,name,sku,image_url,base_unit,catalog_product_id').eq('project_id',project.id).in('id',ids):Promise.resolve({data:[]}),locIds.length?sb.from('count_locations').select('id,name').eq('project_id',project.id).in('id',locIds):Promise.resolve({data:[]}),sb.rpc('count_session_kpis',{p_session_id:session.id}),entryIds.length?sb.from('count_entry_images').select('entry_id,storage_path').eq('project_id',project.id).in('entry_id',entryIds):Promise.resolve({data:[]})]);if(k.error)console.warn('session kpis',k.error.message);const mm=Object.fromEntries((m.data||[]).map(x=>[x.id,x.display_name])),pp=Object.fromEntries((p.data||[]).map(x=>[x.id,x])),ll=Object.fromEntries((l.data||[]).map(x=>[x.id,x.name]));const paths=[...new Set((p.data||[]).filter(x=>{
  const value=String(x.image_url||'');if(!value||/^https:\/\//i.test(value))return false;
  const projectPrefix=project.id+'/products/',catalogPrefix=x.catalog_product_id?'catalog/products/'+x.catalog_product_id+'/':'';
  const prefix=value.startsWith(projectPrefix)?projectPrefix:value.startsWith(catalogPrefix)?catalogPrefix:'';
  if(!prefix)return false;const filename=value.slice(prefix.length);
  return prefix===projectPrefix?/^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$/.test(filename)&&/\.(jpg|jpeg|png)$/i.test(filename):/^[A-Za-z0-9][A-Za-z0-9._-]{0,180}$/.test(filename)&&/\.(jpg|jpeg|png)$/i.test(filename);
 }).map(x=>x.image_url))];let signed={};if(paths.length){const {data:urls}=await sb.storage.from('counting-product-images').createSignedUrls(paths,3600);for(const u of urls||[])signed[u.path]=u.signedUrl}const evPaths=[...new Set((e.data||[]).map(v=>v.storage_path))];let evSigned={};if(evPaths.length){const {data:urls}=await sb.storage.from('counting-evidence').createSignedUrls(evPaths,3600);for(const u of urls||[])evSigned[u.path]=u.signedUrl}const evByEntry={};for(const ev of e.data||[])(evByEntry[ev.entry_id]??=[]).push(ev);const imageFor=v=>!v?'':/^https:\/\//i.test(v)?v:(signed[v]||'');$('liveRows').innerHTML=rows.map(x=>{const prod=pp[x.product_id]||{},src=imageFor(prod.image_url),proof=evByEntry[x.id]||[],proofUrl=proof[0]?evSigned[proof[0].storage_path]:null;return '<tr data-entry-product="'+esc(x.product_id)+'" data-entry-name="'+esc(prod.name||x.scan_code||'صنف')+'" class="cf-entry-row" tabindex="0" role="button" aria-label="تفاصيل الصنف"> <td>'+new Date(x.counted_at).toLocaleTimeString('ar-EG')+'</td><td>'+esc(mm[x.member_id]||'—')+'</td><td><div style="display:flex;align-items:center;gap:8px">'+(src?'<img src="'+esc(src)+'" alt="'+esc(prod.name||'صنف')+'" style="width:42px;height:42px;object-fit:contain;border-radius:8px;background:#f3f6f8">':'<span style="width:42px;height:42px;display:inline-grid;place-items:center;background:#f3f6f8;border-radius:8px">📦</span>')+'<span>'+esc(prod.name||x.scan_code||'—')+'<br><small class="muted">'+esc(prod.sku||'')+'</small></span></div></td><td>'+esc(ll[x.location_id]||'—')+'</td><td><b>'+x.quantity+'</b></td><td>'+esc(x.unit||prod.base_unit||'')+'</td><td><span class="pill">مسجل</span></td><td>'+(proofUrl?'<a href="'+esc(proofUrl)+'" target="_blank" rel="noopener">عرض ('+proof.length+')</a>':'—')+'</td></tr>'}).join('')||'<tr><td colspan="8">لا توجد عمليات عد حتى الآن.</td></tr>';const v=k.data||{};sessionKpiData=v;setText('liveToday',v.events_today??0);setText('liveMinute',v.events_last_minute??0);const done=Number(v.expected_positions||0)>0?Number(v.counted_positions||0):Number(v.counted_products||0),total=Number(v.expected_positions||0)>0?Number(v.expected_positions||0):Number(v.total_products||0);setText('progressText',done+' / '+total);setText('progressHint',Number(v.expected_positions||0)>0?'تقدم تغطية مواقع الأصناف ذات الأرصدة الدفترية':'تقدم تغطية الأصناف النشطة (دون أرصدة دفترية)');const progressBar=$('progressBar');if(progressBar)progressBar.style.width=Math.min(100,total?done/total*100:0)+'%';if(activeSupervisorTab()==='today')await refreshHeatmapAuthoritatively()}
// KPIs use permission-checked server projections, not browser-side ledger aggregation.
 async function loadKpis(){
 if(!session){sessionKpiData=null;memberKpiRows=[];$('kpiSummary').innerHTML='<div class="heat-empty">لا توجد مهام مسندة إليك حالياً.</div>';$('memberKpiTable').innerHTML='<div class="heat-empty">لا توجد بيانات أداء.</div>';return}
 const sessionId=session.id;
 try{
  const [summary,members]=await Promise.all([sb.rpc('count_session_kpis',{p_session_id:sessionId}),sb.rpc('count_operation_member_kpis',{p_session_id:sessionId})]);
  if(summary.error)throw summary.error;if(members.error)throw members.error;if(session?.id!==sessionId)return;
  sessionKpiData=summary.data||{};memberKpiRows=members.data||[];const v=sessionKpiData,total=Number(v.expected_positions||0),done=Number(v.counted_positions||0),coverage=total>0?done/total*100:(Number(v.total_products||0)>0?Number(v.counted_products||0)/Number(v.total_products)*100:0);
  const metrics=[['تغطية العملية',coverage.toFixed(1)+'%'],['مواضع معدودة',done.toLocaleString('ar-EG')+' / '+total.toLocaleString('ar-EG')],['أصناف معدودة',Number(v.counted_products||0).toLocaleString('ar-EG')],['مواقع مغطاة',Number(v.counted_locations||0).toLocaleString('ar-EG')],['عمليات العد',Number(v.count_events||0).toLocaleString('ar-EG')],['آخر دقيقة',Number(v.events_last_minute||0).toLocaleString('ar-EG')],['أفراد متصلون',Number(v.online_members||0).toLocaleString('ar-EG')],['أفراد بدأوا العد',Number(v.members_with_activity||0).toLocaleString('ar-EG')]];
  $('kpiSummary').innerHTML=metrics.map(x=>'<div class="kpi-card"><small class="muted">'+esc(x[0])+'</small><strong>'+esc(x[1])+'</strong></div>').join('');
  $('memberKpiTable').innerHTML=memberKpiRows.length?'<table><thead><tr><th>عضو الفريق</th><th>حالة الإسناد</th><th>عمليات العد</th><th>أصناف</th><th>مواقع</th><th>آخر نشاط</th></tr></thead><tbody>'+memberKpiRows.map(x=>'<tr><td>'+esc(x.display_name||x.username||'عضو')+'</td><td>'+esc(x.assignment_status==='غير مسند'?'غير مسند':statusLabel(x.assignment_status))+'</td><td>'+Number(x.count_events||0).toLocaleString('ar-EG')+'</td><td>'+Number(x.counted_products||0).toLocaleString('ar-EG')+'</td><td>'+Number(x.counted_locations||0).toLocaleString('ar-EG')+'</td><td>'+esc(x.last_counted_at?new Date(x.last_counted_at).toLocaleString('ar-EG'):'—')+'</td></tr>').join('')+'</tbody></table>':'<div class="heat-empty">لا توجد بيانات أداء لأعضاء هذه العملية.</div>';
 }catch(error){console.warn('Supervisor KPI load failed',error);$('kpiSummary').innerHTML='<div class="heat-empty">تعذر تحميل مؤشرات العملية.</div>';$('memberKpiTable').innerHTML='<div class="heat-empty">تعذر تحميل أداء الفريق.</div>'}
}
function renderHeatmap(data){heatmapData=data||null;const rows=heatmapData?.locations||[];if(!heatmapData){const emptyMessage=(!project||!sessionRows.length)?'لا توجد مهام مسندة إليك حالياً.':'لا توجد جلسة محددة.';$('heatmapSummary').textContent='بانتظار المهمة';$('heatmapGrid').innerHTML='<div class="heat-empty">'+emptyMessage+'</div>';return}const total=Number(heatmapData.expected_positions_total||0),done=Number(heatmapData.counted_positions_total||0),coverage=Number(heatmapData.coverage_percent_total||0);$('heatmapSummary').textContent=coverage.toFixed(1)+'% · '+done+'/'+total+' موضع';const q=($('heatmapSearch').value||'').trim().toLowerCase(),filter=$('heatmapFilter').value||'all';const filtered=rows.filter(r=>(filter==='all'||r.status===filter)&&(!q||[r.code,r.name,r.path].some(v=>String(v||'').toLowerCase().includes(q))));const labels={complete:'مكتمل',in_progress:'قيد التنفيذ',not_started:'لم يبدأ',unexpected:'أصناف غير متوقعة',no_baseline:'بلا رصيد دفتري'};$('heatmapGrid').innerHTML=filtered.map(r=>{const pct=Number(r.coverage_percent||0),width=Math.max(0,Math.min(100,pct)),id=r.location_id||'__unassigned__';return '<div class="heat-card '+esc(r.status)+'" data-heatmap-location="'+esc(id)+'" role="button" tabindex="0" title="اضغط لعرض تفاصيل فرق الأصناف"><div class="heat-card-title">'+esc(r.code||'')+' · '+esc(r.name||'غير محدد')+'</div><div class="heat-card-path">'+esc(r.path||'')+'</div><div class="heat-meter"><i style="width:'+width+'%"></i></div><div class="heat-card-stats"><span>'+Number(r.counted_positions||0)+' / '+Number(r.expected_positions||0)+' موضع</span><b>'+pct.toFixed(1)+'%</b></div><div class="heat-card-foot"><span>'+esc(labels[r.status]||r.status)+'</span><span>فرق: '+Number(r.variance_quantity||0).toLocaleString('ar-EG')+'</span></div><div class="heat-card-foot"><span>عمليات: '+Number(r.count_events||0)+'</span><span>'+(r.last_count_at?new Date(r.last_count_at).toLocaleTimeString('ar-EG'):'—')+'</span></div></div>'}).join('')||'<div class="heat-empty">لا توجد مواقع تطابق البحث أو الحالة المحددة.</div>'}
async function refreshHeatmapAuthoritatively(){if(!session||heatmapPollBusy)return;heatmapPollBusy=true;try{const {data,error}=await sb.rpc('count_session_heatmap',{p_session_id:session.id});if(error){console.warn('Supervisor coverage map failed',error);$('heatmapGrid').innerHTML='<div class="heat-empty">تعذر تحديث خريطة التغطية. أعد المحاولة بعد قليل.</div>';return}renderHeatmap(data)}finally{heatmapPollBusy=false}}

async function fetchLocationScopeRows(table,columns,projectId,sessionId,locationId){
 const pageSize=1000,maxRows=200000;let rows=[],offset=0;
 while(offset<maxRows){
  let q=sb.from(table).select(columns).eq('project_id',projectId).eq('session_id',sessionId);
  q=locationId?q.eq('location_id',locationId):q.is('location_id',null);
  const {data,error}=await q.order('id',{ascending:true}).range(offset,offset+pageSize-1);
  if(error)throw error;
  const page=data||[];rows=rows.concat(page);
  if(page.length<pageSize)return rows;
  offset+=pageSize;
 }
 throw new Error('LOCATION_DETAIL_ROW_LIMIT_REACHED:'+table+':'+maxRows);
}

async function fetchProductScopeRows(table,columns,projectId,sessionId,productId){
 const pageSize=1000,maxRows=200000;let rows=[],offset=0;
 while(offset<maxRows){
  const {data,error}=await sb.from(table).select(columns).eq('project_id',projectId).eq('session_id',sessionId).eq('product_id',productId)
   .order('id',{ascending:true}).range(offset,offset+pageSize-1);
  if(error)throw error;
  const page=data||[];rows=rows.concat(page);
  if(page.length<pageSize)return rows;
  offset+=pageSize;
 }
 throw new Error('PRODUCT_DETAIL_ROW_LIMIT_REACHED:'+table+':'+maxRows);
}
function supervisorProductImageReference(product,projectId){
 const value=String(product?.image_url||'');
 if(/^https:\/\//i.test(value))return value;
 const projectPrefix=String(projectId||'')+'/products/';
 const catalogPrefix=product?.catalog_product_id?'catalog/products/'+product.catalog_product_id+'/':'';
 const prefix=value.startsWith(projectPrefix)?projectPrefix:catalogPrefix&&value.startsWith(catalogPrefix)?catalogPrefix:'';
 if(!prefix)return null;
 const filename=value.slice(prefix.length);
 return /^[A-Za-z0-9][A-Za-z0-9._-]{0,180}\.(jpg|jpeg|png|webp)$/i.test(filename)?value:null;
}
function supervisorLocationLabel(locationId){
 if(!locationId)return 'موقع غير محدد / لم يكتمل ربط الموقع';
 const byId=new Map(locationRows.map(row=>[String(row.id),row]));
 const chain=[],seen=new Set();let row=byId.get(String(locationId));
 while(row&&!seen.has(String(row.id))){
  seen.add(String(row.id));chain.unshift(row);row=row.parent_id?byId.get(String(row.parent_id)):null;
 }
 return chain.map(item=>(item.code?item.code+' · ':'')+item.name).join(' / ')||'موقع غير معروف';
}
async function openProductVarianceDetails(productId,productName){
 if(!project||!session||!productId)return toast('اختر عملية وصنفاً قبل عرض أماكن التواجد.',true);
 if(!window.Swal||typeof window.Swal.fire!=='function')return toast('تعذر تحميل نافذة أماكن تواجد الصنف.',true);
 const token=++productVarianceRequest,projectId=project.id,sessionId=session.id;
 window.Swal.fire({title:'جاري تحميل أماكن تواجد الصنف',html:'<div style="padding:18px;color:#64748b">يتم جمع الأرصدة والعدود لكل مواقع العملية…</div>',width:'min(1100px, 96vw)',showConfirmButton:false,allowOutsideClick:false,allowEscapeKey:true,didOpen:()=>window.Swal.showLoading()});
 try{
  const [entries,expectedRows,tasks,productResult]=await Promise.all([
   fetchProductScopeRows('count_entries','id,project_id,session_id,product_id,location_id,base_quantity,counted_at,recount_task_id',projectId,sessionId,productId),
   fetchProductScopeRows('count_expected_balances','id,project_id,session_id,product_id,location_id,expected_quantity,unit',projectId,sessionId,productId),
   fetchProductScopeRows('count_recount_tasks','id,project_id,session_id,product_id,location_id,status,second_count_quantity,reviewed_at,created_at',projectId,sessionId,productId),
   sb.from('count_products').select('id,name,sku,barcode,base_unit,image_url,catalog_product_id').eq('project_id',projectId).eq('id',productId).maybeSingle()
  ]);
  if(productResult.error)throw productResult.error;
  const product=productResult.data;
  if(!product)throw new Error('PRODUCT_NOT_FOUND_IN_SELECTED_PROJECT');
  if(token!==productVarianceRequest||project?.id!==projectId||session?.id!==sessionId){if(token===productVarianceRequest&&window.Swal.isVisible())window.Swal.close();return}
  const expectedByLocation=new Map();
  for(const row of expectedRows||[]){
   const key=row.location_id||'__unassigned__',value=row.expected_quantity===null?null:Number(row.expected_quantity),old=expectedByLocation.get(key);
   if(!old)expectedByLocation.set(key,{value,unit:row.unit||''});
   else if(value!==null)old.value=old.value===null?value:old.value+value;
  }
  const locations=new Set([
   ...expectedByLocation.keys(),
   ...(entries||[]).map(row=>row.location_id||'__unassigned__'),
   ...(tasks||[]).map(row=>row.location_id||'__unassigned__')
  ]);
  const rows=[...locations].map(key=>{
   const locationId=key==='__unassigned__'?null:key;
   const locationEntries=(entries||[]).filter(row=>(row.location_id||'__unassigned__')===key);
   const locationTasks=(tasks||[]).filter(row=>(row.location_id||'__unassigned__')===key);
   const effective=buildEffectiveLocationCountMap(locationEntries,locationTasks),hasCount=effective.has(productId);
   const counted=hasCount?effective.get(productId):null,expected=expectedByLocation.get(key),exp=expected?expected.value:null;
~~~

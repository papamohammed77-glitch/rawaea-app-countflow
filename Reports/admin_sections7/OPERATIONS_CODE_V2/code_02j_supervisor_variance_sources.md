# code_02j_supervisor_variance_sources.md

Source: Countflow-supervisor.html:560-575 (verbatim; 16 lines)

```javascript
  const shelf=locationRows.find(item=>item.id===shelfLocationId)?.name||shelfRow?.scan_code||(row.scan_kind==='site'?'—':'غير مكتمل');
  const who=projectMembers.find(item=>item.id===row.member_id);
  const memberName=who?.display_name||who?.username||row.member_id||'—';
  const time=row.counted_at||row.created_at;
  const stamp=time?new Date(time).toLocaleString('ar-EG'):'—';
  const quantity=row.scan_kind==='product'?(row.quantity??'—'):'—';
  const status=resolved?(resolution.count_entry_id?'معتمد · أضيف إلى سجل العد':'تم ربط الكيان'):'معلق · بانتظار المراجع';
  const approvedUnit=resolved&&resolution.approved_unit?' · وحدة الاعتماد: '+esc(resolution.approved_unit):'';
  return '<article class="pending-field-card '+(resolved?'is-resolved':'')+'"><div style="display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap"><b>'+esc(kind)+'</b><span>'+duplicate+'<span class="pending-field-state">'+esc(status)+'</span></span></div><div class="pending-field-code">الباركود: '+esc(row.scan_code||'—')+'</div><div class="pending-field-meta"><span>الكمية: '+esc(quantity)+'</span><span>الوحدة الميدانية: '+esc(row.unit||'—')+'</span><span>العداد: '+esc(memberName)+'</span><span>الجهاز: '+esc(row.device_id||'—')+'</span><span>التوقيت: '+esc(stamp)+'</span></div><div class="pending-field-meta"><span>الموقع: '+esc(site)+'</span><span>الرف: '+esc(shelf)+'</span>'+approvedUnit+'</div></article>';
 }).join('');
}

async function loadUnknownCountEntries(){
 const panel=document.getElementById('unknownCountEntriesPanel');
 const rowsEl=document.getElementById('unknownCountEntriesRows');
 const countEl=document.getElementById('unknownCountEntriesCount');
```

Source: Countflow-supervisor.html:687-832 (verbatim; 146 lines)

```javascript
function renderHeatmap(data){heatmapData=data||null;const rows=heatmapData?.locations||[];if(!heatmapData){$('heatmapSummary').textContent='بانتظار الجلسة';$('heatmapGrid').innerHTML='<div class="heat-empty">لا توجد جلسة محددة.</div>';return}const total=Number(heatmapData.expected_positions_total||0),done=Number(heatmapData.counted_positions_total||0),coverage=Number(heatmapData.coverage_percent_total||0);$('heatmapSummary').textContent=coverage.toFixed(1)+'% · '+done+'/'+total+' موضع';const q=($('heatmapSearch').value||'').trim().toLowerCase(),filter=$('heatmapFilter').value||'all';const filtered=rows.filter(r=>(filter==='all'||r.status===filter)&&(!q||[r.code,r.name,r.path].some(v=>String(v||'').toLowerCase().includes(q))));const labels={complete:'مكتمل',in_progress:'قيد التنفيذ',not_started:'لم يبدأ',unexpected:'أصناف غير متوقعة',no_baseline:'بلا رصيد دفتري'};$('heatmapGrid').innerHTML=filtered.map(r=>{const pct=Number(r.coverage_percent||0),width=Math.max(0,Math.min(100,pct)),id=r.location_id||'__unassigned__';return '<div class="heat-card '+esc(r.status)+'" data-heatmap-location="'+esc(id)+'" role="button" tabindex="0" title="اضغط لعرض تفاصيل فرق الأصناف"><div class="heat-card-title">'+esc(r.code||'')+' · '+esc(r.name||'غير محدد')+'</div><div class="heat-card-path">'+esc(r.path||'')+'</div><div class="heat-meter"><i style="width:'+width+'%"></i></div><div class="heat-card-stats"><span>'+Number(r.counted_positions||0)+' / '+Number(r.expected_positions||0)+' موضع</span><b>'+pct.toFixed(1)+'%</b></div><div class="heat-card-foot"><span>'+esc(labels[r.status]||r.status)+'</span><span>فرق: '+Number(r.variance_quantity||0).toLocaleString('ar-EG')+'</span></div><div class="heat-card-foot"><span>عمليات: '+Number(r.count_events||0)+'</span><span>'+(r.last_count_at?new Date(r.last_count_at).toLocaleTimeString('ar-EG'):'—')+'</span></div></div>'}).join('')||'<div class="heat-empty">لا توجد مواقع تطابق البحث أو الحالة المحددة.</div>'}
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
   const variance=exp===null||!hasCount?null:counted-exp;
   return {locationId,label:supervisorLocationLabel(locationId),expected:exp,counted,hasCount,variance,unit:product.base_unit||expected?.unit||''};
  }).sort((a,b)=>a.label.localeCompare(b.label,'ar'));
  const expectedTotal=rows.reduce((sum,row)=>sum+(row.expected===null?0:row.expected),0);
  const countedTotal=rows.reduce((sum,row)=>sum+(row.hasCount?row.counted:0),0);
  const expectedLocations=rows.filter(row=>row.expected!==null);
  const hasExpected=expectedLocations.length>0;
  const fullyCounted=hasExpected&&expectedLocations.every(row=>row.hasCount);
  const varianceTotal=fullyCounted?countedTotal-expectedTotal:null;
  const incomplete=hasExpected&&!fullyCounted;
  const varianceSummary=!hasExpected?'لا يوجد رصيد دفتري':fullyCounted?varianceNumber(varianceTotal):'غير نهائي — توجد مواقع لم يكتمل عدها';
  const coverageNote=!hasExpected?'لا توجد مواقع ذات أرصدة دفترية لهذا الصنف في العملية.':incomplete?'التجميع مؤقت؛ لا يُحتسب فرق نهائي قبل استكمال العد في كل المواقع ذات الرصيد الدفتري.':'تم استكمال العد في كل المواقع ذات الرصيد الدفتري.';
  let imageUrl=supervisorProductImageReference(product,projectId);
  if(imageUrl&&!/^https:\/\//i.test(imageUrl)){
   const {data,error}=await sb.storage.from('counting-product-images').createSignedUrl(imageUrl,3600);
   if(error)console.warn('[CountFlow Supervisor] product image signing failed',error);
   imageUrl=data?.signedUrl||null;
  }
  // Reuse the existing per-session shelf evidence table and private bucket; do not expose raw paths.
  const locationIds=rows.map(row=>row.locationId).filter(Boolean),locationIdSet=new Set(locationIds);
  const shelfImagesByLocation=new Map();
  if(locationIdSet.size){
   try{
    const {data:shelfRows,error:shelfError}=await sb.from('count_shelf_images')
     .select('id,location_id,storage_path,created_at')
     .eq('project_id',projectId).eq('session_id',sessionId)
     .order('created_at',{ascending:false}).limit(80);
    if(shelfError)throw shelfError;
    const relevant=(shelfRows||[]).filter(row=>locationIdSet.has(String(row.location_id)));
    const paths=[...new Set(relevant.map(row=>row.storage_path).filter(Boolean))];
    const signed=paths.length?await sb.storage.from('shelf-images').createSignedUrls(paths,900):{data:[],error:null};
    if(signed.error)console.warn('[CountFlow Supervisor] shelf evidence signing failed',signed.error);
    const signedByPath=new Map((signed.data||[]).filter(item=>item.path&&item.signedUrl).map(item=>[item.path,item.signedUrl]));
    for(const shelfRow of relevant){
     const url=signedByPath.get(shelfRow.storage_path);if(!url)continue;
     const photos=shelfImagesByLocation.get(String(shelfRow.location_id))||[];
     if(photos.length<2)photos.push({url,createdAt:shelfRow.created_at});
     shelfImagesByLocation.set(String(shelfRow.location_id),photos);
    }
   }catch(shelfImageError){
    // Shelf imagery is supplemental evidence; keep variance data usable if image RLS or Storage is unavailable.
    console.warn('[CountFlow Supervisor] shelf images could not be loaded for product detail',shelfImageError);
   }
  }
  if(token!==productVarianceRequest||project?.id!==projectId||session?.id!==sessionId){if(token===productVarianceRequest&&window.Swal.isVisible())window.Swal.close();return}
  for(const row of rows)row.shelfImages=shelfImagesByLocation.get(String(row.locationId||''))||[];
  const stateLabel=row=>row.expected===null?'بلا رصيد دفتري':!row.hasCount?'لم يكتمل العد':row.variance<0?'عجز':row.variance>0?'زيادة':'مطابق';
  const rowHtml=rows.map(row=>{
   const color=row.variance===null?'#64748b':row.variance<0?'#dc2626':row.variance>0?'#16a34a':'#475569';
   const shelfImagesHtml=row.shelfImages?.length
    ?'<div style="display:flex;gap:7px;flex-wrap:wrap;margin-top:8px">'+row.shelfImages.map(photo=>'<a href="'+esc(photo.url)+'" target="_blank" rel="noopener noreferrer" aria-label="فتح صورة الرف"><img data-shelf-image-location="'+esc(row.locationId||'')+'" src="'+esc(photo.url)+'" alt="صورة رف '+esc(row.label)+'" style="width:62px;height:48px;object-fit:cover;border-radius:8px;border:1px solid #cbd5e1" loading="lazy"></a>').join('')+'</div>'
    :'<small style="display:block;color:#94a3b8;margin-top:7px">لا توجد صورة رف حديثة مسجلة لهذا الموقع.</small>';
   return '<tr style="border-bottom:1px solid #e2e8f0"><td style="padding:10px;text-align:right"><b>'+esc(row.label)+'</b><small style="display:block;color:#64748b">'+esc(row.unit)+'</small>'+shelfImagesHtml+'</td><td style="padding:10px;text-align:center">'+(row.expected===null?'—':varianceNumber(row.expected))+'</td><td style="padding:10px;text-align:center">'+(row.hasCount?varianceNumber(row.counted):'—')+'</td><td style="padding:10px;text-align:center;color:'+color+';font-weight:800">'+(row.variance===null?'—':(row.variance>0?'+':'')+varianceNumber(row.variance))+'<small style="display:block;font-weight:600">'+stateLabel(row)+'</small></td></tr>';
  }).join('')||'<tr><td colspan="4" style="padding:24px;text-align:center;color:#64748b">لا يوجد رصيد متوقع أو حدث عدّ لهذا الصنف في مواقع العملية.</td></tr>';
  const image=imageUrl?'<img src="'+esc(imageUrl)+'" alt="صورة '+esc(product.name||productName||'الصنف')+'" style="width:76px;height:76px;object-fit:contain;border-radius:12px;border:1px solid #e2e8f0;background:#fff" loading="lazy">':'<div aria-label="لا توجد صورة للصنف" style="width:76px;height:76px;border-radius:12px;background:#f1f5f9;display:grid;place-items:center;color:#64748b">لا توجد صورة</div>';
  const html='<div style="text-align:right;margin-bottom:12px;color:#64748b;font-size:13px">'+esc(project.name||'')+' · '+esc(session.name||'')+'</div>'+
   '<div style="display:flex;align-items:center;gap:12px;margin-bottom:14px">'+image+'<div style="min-width:0"><b style="font-size:16px">'+esc(product.name||productName||'صنف بدون اسم')+'</b><div style="color:#64748b;font-size:12px">الباركود: '+esc(product.barcode||'—')+' · الكود: '+esc(product.sku||'—')+' · الوحدة: '+esc(product.base_unit||'—')+'</div></div></div>'+
   '<div style="display:flex;gap:8px;flex-wrap:wrap;margin:0 0 12px"><span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">أماكن التواجد: '+rows.length+'</span><span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">المتوقع: '+varianceNumber(expectedTotal)+'</span><span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">المعدود: '+varianceNumber(countedTotal)+'</span><span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">الفرق: '+varianceSummary+'</span></div>'+
   '<div style="max-height:55vh;overflow:auto;border:1px solid #e2e8f0;border-radius:10px"><table style="width:100%;border-collapse:collapse;font-size:13px"><thead><tr style="position:sticky;top:0;background:#f8fafc;z-index:1"><th style="padding:11px;text-align:right">الموقع / الرف</th><th style="padding:11px">المتوقع</th><th style="padding:11px">المعدود</th><th style="padding:11px">الفرق / الحالة</th></tr></thead><tbody>'+rowHtml+'</tbody></table></div>'+
   '<div style="margin-top:9px;color:#64748b;font-size:11px">'+coverageNote+'</div>';
  if(!window.Swal.isVisible())return;
  window.Swal.hideLoading();window.Swal.update({title:'أماكن تواجد الصنف وفروقه',html,icon:'info',showConfirmButton:true,confirmButtonText:'إغلاق',confirmButtonColor:'#0f766e',allowOutsideClick:true,allowEscapeKey:true});
 }catch(error){
  console.warn('[CountFlow Supervisor] product variance detail failed',error);
  if(token!==productVarianceRequest||!window.Swal.isVisible())return;
```

Source: Countflow-supervisor.html:866-919 (verbatim; 54 lines)

```javascript
function varianceNumber(value){return Number(value||0).toLocaleString('ar-EG',{maximumFractionDigits:3})}
async function openLocationVarianceDetails(locationId,locationLabel){
 if(!project||!session)return toast('اختر عملية قبل عرض تفاصيل فرق الموقع.',true);
 if(!window.Swal||typeof window.Swal.fire!=='function')return toast('تعذر تحميل نافذة تفاصيل الفرق.',true);
 const token=++locationVarianceRequest,projectId=project.id,sessionId=session.id;
 window.Swal.fire({title:'جاري تحميل تفاصيل فرق الجرد',html:'<div style="padding:18px;color:#64748b">يتم تحميل الأرصدة والعدود الفعلية للموقع المحدد…</div>',width:'min(980px, 96vw)',showConfirmButton:false,allowOutsideClick:false,allowEscapeKey:true,didOpen:()=>window.Swal.showLoading()});
 try{
  const [entries,expectedRows,tasks]=await Promise.all([
   fetchLocationScopeRows('count_entries','id,project_id,session_id,product_id,location_id,base_quantity,counted_at,recount_task_id',projectId,sessionId,locationId),
   fetchLocationScopeRows('count_expected_balances','id,project_id,session_id,product_id,location_id,expected_quantity,unit',projectId,sessionId,locationId),
   fetchLocationScopeRows('count_recount_tasks','id,project_id,session_id,product_id,location_id,status,second_count_quantity,reviewed_at,created_at',projectId,sessionId,locationId)
  ]);
  if(token!==locationVarianceRequest||project?.id!==projectId||session?.id!==sessionId){if(token===locationVarianceRequest&&window.Swal.isVisible())window.Swal.close();return}
  const actual=buildEffectiveLocationCountMap(entries,tasks),expected=new Map();
  for(const item of expectedRows||[]){
   if(!item.product_id)continue;
   const value=item.expected_quantity===null?null:Number(item.expected_quantity),old=expected.get(item.product_id);
   if(!old)expected.set(item.product_id,{value,unit:item.unit||''});
   else if(value!==null)old.value=old.value===null?value:old.value+value;
  }
  const ids=[...new Set([...expected.keys(),...actual.keys()])],products=[];
  for(let i=0;i<ids.length;i+=100){
   const {data,error}=await sb.from('count_products').select('id,name,sku,base_unit').eq('project_id',projectId).in('id',ids.slice(i,i+100));
   if(error)throw error;products.push(...(data||[]));
  }
  if(token!==locationVarianceRequest||project?.id!==projectId||session?.id!==sessionId){if(token===locationVarianceRequest&&window.Swal.isVisible())window.Swal.close();return}
  const productMap=new Map(products.map(p=>[p.id,p]));
  const rows=ids.map(id=>{
   const p=productMap.get(id)||{},e=expected.get(id),hasCount=actual.has(id),counted=hasCount?actual.get(id):0,exp=e?e.value:null;
   return {id,name:p.name||p.sku||'صنف بدون اسم',unit:p.base_unit||e?.unit||'',expected:exp,counted,hasCount,variance:exp===null?null:counted-exp};
  }).sort((a,b)=>String(a.name).localeCompare(String(b.name),'ar'));
  const expTotal=rows.reduce((n,r)=>n+(r.expected===null?0:r.expected),0),countTotal=rows.reduce((n,r)=>n+(r.hasCount?r.counted:0),0),varianceTotal=rows.reduce((n,r)=>n+(r.variance===null?0:r.variance),0);
  const body=rows.length?rows.map(r=>{
   const color=r.variance===null?'#64748b':r.variance<0?'#dc2626':r.variance>0?'#16a34a':'#475569';
   const label=r.variance===null?'بلا رصيد دفتري':r.variance<0?'عجز':r.variance>0?'زيادة':'مطابق';
   return '<tr style="border-bottom:1px solid #e2e8f0"><td style="padding:10px;text-align:right"><button type="button" class="cf-product-variance-link" data-product-variance-detail="'+esc(r.id)+'" data-product-variance-name="'+esc(r.name)+'" style="background:transparent;color:#0f766e;padding:0;text-align:right;text-decoration:underline"><b>'+esc(r.name)+'</b></button><small style="display:block;color:#64748b">'+esc(r.unit)+'</small><small style="display:block;color:#64748b">عرض أماكن تواجد الصنف</small></td><td style="padding:10px;text-align:center">'+(r.expected===null?'—':varianceNumber(r.expected))+'</td><td style="padding:10px;text-align:center">'+varianceNumber(r.counted)+'</td><td style="padding:10px;text-align:center;color:'+color+';font-weight:800">'+(r.variance===null?'—':(r.variance>0?'+':'')+varianceNumber(r.variance))+'<small style="display:block;font-weight:600">'+label+'</small></td></tr>';
  }).join(''):'<tr><td colspan="4" style="padding:24px;text-align:center;color:#64748b">لا توجد أصناف لها رصيد أو حركة عدّ في هذا الموقع.</td></tr>';
  const html='<div style="text-align:right;margin-bottom:12px;color:#64748b;font-size:13px">'+esc(project.name||'')+' · '+esc(session.name||'')+' · '+esc(locationLabel||'الموقع المحدد')+'</div>'+
   '<div style="display:flex;gap:8px;flex-wrap:wrap;margin:0 0 12px"><span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">الأصناف: '+rows.length+'</span><span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">المتوقع: '+varianceNumber(expTotal)+'</span><span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">المعدود: '+varianceNumber(countTotal)+'</span><span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">الفرق: '+varianceNumber(varianceTotal)+'</span></div>'+
   '<div style="max-height:55vh;overflow:auto;border:1px solid #e2e8f0;border-radius:10px"><table style="width:100%;border-collapse:collapse;font-size:13px"><thead><tr style="position:sticky;top:0;background:#f8fafc;z-index:1"><th style="padding:11px;text-align:right">الصنف</th><th style="padding:11px">المتوقع</th><th style="padding:11px">المعدود</th><th style="padding:11px">الفرق</th></tr></thead><tbody>'+body+'</tbody></table></div>';
  if(!window.Swal.isVisible())return;
  window.Swal.hideLoading();window.Swal.update({title:'تفاصيل فرق الجرد',html,icon:'info',showConfirmButton:true,confirmButtonText:'إغلاق',confirmButtonColor:'#0f766e',allowOutsideClick:true,allowEscapeKey:true});
 }catch(error){
  console.warn('[CountFlow Supervisor] location variance detail failed',error);
  if(token!==locationVarianceRequest||!window.Swal.isVisible())return;
  window.Swal.hideLoading();window.Swal.update({title:'تعذر تحميل تفاصيل الفرق',html:'<div style="padding:12px;color:#b91c1c">'+esc(friendlyErrorMessage(error))+'</div>',icon:'error',showConfirmButton:true,confirmButtonText:'إغلاق',confirmButtonColor:'#64748b',allowOutsideClick:true,allowEscapeKey:true});
 }
}
function handleHeatmapClick(event){
 const card=event.target.closest('[data-heatmap-location]');if(!card)return;
 const raw=card.dataset.heatmapLocation,locationId=raw==='__unassigned__'?null:raw;
 const location=heatmapData?.locations?.find(row=>(row.location_id||'__unassigned__')===raw);
 const label=location?.path||location?.name||card.querySelector('.heat-card-title')?.textContent||'الموقع المحدد';
 heatmapLocationFilter=locationId;$('heatmapClear').classList.remove('hidden');loadLive();openLocationVarianceDetails(locationId,label);
```


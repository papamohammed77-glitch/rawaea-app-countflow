# Supervisor JavaScript — 831–1020

Source range: Countflow-supervisor.html 831–1020 (verbatim).

~~~javascript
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
   '<div style="display:flex;gap:8px;flex-wrap:wrap;margin:0 0 12px"><span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">أماكن التواجد: '+rows.length+'</span><span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">المتوقع: '+varianceNumber(expectedTotal)+'</span><span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">المعدود: '+varianceNumber(countedTotal)+'</span><span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">الفرق: '+varianceLabel+'</span></div>'+
   '<div style="max-height:55vh;overflow:auto;border:1px solid #e2e8f0;border-radius:10px"><table style="width:100%;border-collapse:collapse;font-size:13px"><thead><tr style="position:sticky;top:0;background:#f8fafc;z-index:1"><th style="padding:11px;text-align:right">الموقع / الرف</th><th style="padding:11px">المتوقع</th><th style="padding:11px">المعدود</th><th style="padding:11px">الفرق / الحالة</th></tr></thead><tbody>'+rowHtml+'</tbody></table></div>'+
   '<div style="margin-top:9px;color:#64748b;font-size:11px">'+coverageNote+'</div>';
  if(!window.Swal.isVisible())return;
  window.Swal.hideLoading();window.Swal.update({title:'أماكن تواجد الصنف وفروقه',html,icon:'info',showConfirmButton:true,confirmButtonText:'إغلاق',confirmButtonColor:'#0f766e',allowOutsideClick:true,allowEscapeKey:true});
 }catch(error){
  console.warn('[CountFlow Supervisor] product variance detail failed',error);
  if(token!==productVarianceRequest||!window.Swal.isVisible())return;
  window.Swal.hideLoading();window.Swal.update({title:'تعذر تحميل أماكن تواجد الصنف',html:'<div style="padding:12px;color:#b91c1c">'+esc(friendlyErrorMessage(error))+'</div>',icon:'error',showConfirmButton:true,confirmButtonText:'إغلاق',confirmButtonColor:'#64748b',allowOutsideClick:true,allowEscapeKey:true});
 }
}

function detailTimestamp(value){const n=Date.parse(value||'');return Number.isFinite(n)?n:0}
function buildEffectiveLocationCountMap(entries,tasks){
 const recountEntries=new Map(),normal=new Map(),latest=new Map();
 for(const e of entries||[]){
  if(!e.product_id)continue;
  if(e.recount_task_id){
   const p=recountEntries.get(e.recount_task_id);
   if(!p||detailTimestamp(e.counted_at)>detailTimestamp(p.counted_at)||(detailTimestamp(e.counted_at)===detailTimestamp(p.counted_at)&&String(e.id)>String(p.id)))recountEntries.set(e.recount_task_id,e);
  }else{if(!normal.has(e.product_id))normal.set(e.product_id,[]);normal.get(e.product_id).push(e)}
 }
 // SQL's LATERAL join excludes reviewed recount tasks with no saved recount entry before DISTINCT ON.
 const reviewed=(tasks||[]).filter(t=>t.status==='reviewed'&&t.second_count_quantity!==null&&t.second_count_quantity!==undefined&&t.product_id&&recountEntries.has(t.id))
  .sort((a,b)=>{
   const ar=a.reviewed_at?detailTimestamp(a.reviewed_at):null,br=b.reviewed_at?detailTimestamp(b.reviewed_at):null;
   if(ar===null&&br!==null)return 1;if(ar!==null&&br===null)return -1;
   if(ar!==br)return (br||0)-(ar||0);
   const created=detailTimestamp(b.created_at)-detailTimestamp(a.created_at);
   return created||String(b.id||'').localeCompare(String(a.id||''));
  });
 for(const t of reviewed)if(!latest.has(t.product_id))latest.set(t.product_id,t);
 const ids=new Set([...normal.keys(),...([...latest.values()].map(t=>t.product_id))]),result=new Map();
 for(const id of ids){
  const task=latest.get(id),baseline=task?recountEntries.get(task.id):null,baselineAt=baseline?detailTimestamp(baseline.counted_at):null;
  let total=baseline?Number(baseline.base_quantity||0):0,hasCount=!!baseline;
  for(const e of normal.get(id)||[]){if(baseline&&detailTimestamp(e.counted_at)<=baselineAt)continue;total+=Number(e.base_quantity||0);hasCount=true}
  if(hasCount)result.set(id,Number.isFinite(total)?total:0);
 }
 return result;
}
function varianceNumber(value){return Number(value||0).toLocaleString('ar-EG',{maximumFractionDigits:3})}
function summarizeLocationVarianceRows(rows){
 const expectedProductRows=(rows||[]).filter(row=>row.expected!==null);
 const hasExpected=expectedProductRows.length>0;
 const fullyCounted=hasExpected&&expectedProductRows.every(row=>row.hasCount===true);
 const incomplete=hasExpected&&!fullyCounted;
 const expTotal=expectedProductRows.reduce((sum,row)=>sum+Number(row.expected||0),0);
 const countTotal=expectedProductRows.filter(row=>row.hasCount===true).reduce((sum,row)=>sum+Number(row.counted||0),0);
 const unbaselinedCountTotal=(rows||[]).filter(row=>row.expected===null&&row.hasCount===true).reduce((sum,row)=>sum+Number(row.counted||0),0);
 const varianceTotal=fullyCounted?countTotal-expTotal:null;
 const varianceSummary=!hasExpected?'لا يوجد رصيد دفتري':fullyCounted?varianceNumber(varianceTotal):'غير مكتمل';
 return {hasExpected,fullyCounted,incomplete,expTotal,countTotal,unbaselinedCountTotal,varianceTotal,varianceSummary};
}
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
   const p=productMap.get(id)||{},e=expected.get(id),hasCount=actual.has(id),counted=hasCount?actual.get(id):null,exp=e?e.value:null;
   return {id,name:p.name||p.sku||'صنف بدون اسم',unit:p.base_unit||e?.unit||'',expected:exp,counted,hasCount,variance:exp===null||!hasCount?null:counted-exp};
  }).sort((a,b)=>String(a.name).localeCompare(String(b.name),'ar'));
  const summary=summarizeLocationVarianceRows(rows);
  const {hasExpected,fullyCounted,incomplete,expTotal,countTotal,unbaselinedCountTotal,varianceTotal}=summary;
  const varianceLabel=summary.varianceSummary;
  const coverageNote=!hasExpected?'لا يوجد رصيد دفتري لهذا الموقع؛ الكميات المسجلة بلا رصيد مرجعي لا تُحوّل إلى عجز.':incomplete?'غير مكتمل: لا يُعرض فرق إجمالي حتى يُستكمل عد جميع الأصناف ذات الرصيد الدفتري.':'اكتمل عد جميع الأصناف ذات الرصيد الدفتري؛ الأصناف بلا رصيد لا تدخل في حساب الفرق.';
  const body=rows.length?rows.map(r=>{
   const color=r.variance===null?'#64748b':r.variance<0?'#dc2626':r.variance>0?'#16a34a':'#475569';
   const label=r.expected===null?'بلا رصيد دفتري':!r.hasCount?'لم يُعدّ':r.variance<0?'عجز':r.variance>0?'زيادة':'مطابق';
   return '<tr style="border-bottom:1px solid #e2e8f0"><td style="padding:10px;text-align:right"><button type="button" class="cf-product-variance-link" data-product-variance-detail="'+esc(r.id)+'" data-product-variance-name="'+esc(r.name)+'" style="background:transparent;color:#0f766e;padding:0;text-align:right;text-decoration:underline"><b>'+esc(r.name)+'</b></button><small style="display:block;color:#64748b">'+esc(r.unit)+'</small><small style="display:block;color:#64748b">عرض أماكن تواجد الصنف</small></td><td style="padding:10px;text-align:center">'+(r.expected===null?'—':varianceNumber(r.expected))+'</td><td style="padding:10px;text-align:center">'+(r.hasCount?varianceNumber(r.counted):'—')+'</td><td style="padding:10px;text-align:center;color:'+color+';font-weight:800">'+(r.variance===null?'—':(r.variance>0?'+':'')+varianceNumber(r.variance))+'<small style="display:block;font-weight:600">'+label+'</small></td></tr>';
  }).join(''):'<tr><td colspan="4" style="padding:24px;text-align:center;color:#64748b">لا توجد أصناف لها رصيد أو حركة عدّ في هذا الموقع.</td></tr>';
  const html='<div style="text-align:right;margin-bottom:12px;color:#64748b;font-size:13px">'+esc(project.name||'')+' · '+esc(session.name||'')+' · '+esc(locationLabel||'الموقع المحدد')+'</div>'+
   '<div style="display:flex;gap:8px;flex-wrap:wrap;margin:0 0 12px"><span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">الأصناف: '+rows.length+'</span><span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">المتوقع: '+varianceNumber(expTotal)+'</span><span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">المعدود للأصناف ذات الرصيد: '+varianceNumber(countTotal)+'</span>'+(unbaselinedCountTotal!==0?'<span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">عدّ بلا رصيد: '+varianceNumber(unbaselinedCountTotal)+'</span>':'')+'<span style="padding:7px 10px;border-radius:9px;background:#f1f5f9">الفرق: '+varianceLabel+'</span></div>'+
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
}
function handleHeatmapKeydown(event){
 if(event.key!=='Enter'&&event.key!==' ')return;
 const card=event.target.closest?.('[data-heatmap-location]');if(!card)return;
 event.preventDefault();handleHeatmapClick({target:card});
}

async function loadAlerts(){
 if(!session){$('alertsList').textContent='لا توجد مهام مسندة إليك حالياً.';return}
 const {data,error}=await sb.from('count_alerts').select('id,title,severity,status,details,created_at,alert_type').eq('project_id',project.id).eq('session_id',session.id).order('created_at',{ascending:false}).limit(100);
 if(error){console.warn('Supervisor alerts load failed',error);$('alertsList').textContent='تعذر تحميل التنبيهات. حاول تحديث الصفحة.';return}
 $('alertsList').innerHTML=(data||[]).map(a=>'<div class="row" style="padding:8px;border-bottom:1px solid var(--line)"><div class="grow"><b>'+esc(a.title)+'</b><br><small class="muted">'+esc(statusLabel(a.severity))+' · '+esc(alertTypeLabel(a.alert_type))+' · '+new Date(a.created_at).toLocaleString('ar-EG')+'</small><br><small>'+esc(alertDetailsSummary(a.details))+'</small></div><span class="pill">'+esc(statusLabel(a.status))+'</span></div>').join('')||'لا توجد تنبيهات.';
}
async function loadPresence(){
 const assignedIds=[...new Set(assignmentRows.map(x=>x.member_id).filter(Boolean))];
 if(!session||!assignedIds.length){$('teamPulse').innerHTML='<div class="heat-empty">لا يوجد فريق مسند لهذه العملية.</div>';return}
 const [presence,team,devices]=await Promise.all([
  sb.from('count_presence').select('member_id,presence_state,current_location_id,last_seen_at,device_id').eq('project_id',project.id).eq('session_id',session.id).order('last_seen_at',{ascending:false}).limit(500),
  sb.from('count_members').select('id,display_name,role,status').eq('project_id',project.id).in('id',assignedIds),
  sb.from('count_devices').select('id,member_id,device_id,device_label,platform,app_version,status,last_seen_at,revoked_at').eq('project_id',project.id).in('member_id',assignedIds).order('last_seen_at',{ascending:false}).limit(200)
 ]);
 if(presence.error){console.warn('Supervisor presence load failed',presence.error);$('teamPulse').textContent='تعذر تحميل حالة حضور الفريق. حاول تحديث الصفحة.';return}
 if(devices.error){console.warn('Supervisor devices load failed',devices.error);$('teamPulse').textContent='تعذر تحميل حالة أجهزة الفريق. حاول تحديث الصفحة.';return}
~~~

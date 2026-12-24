# code_02k_control_reconciliation_sources.md

Source: countflow-control.html:210-270 (verbatim; 61 lines)

```javascript
   if(imageError)console.warn('Control evidence metadata unavailable',imageError);evidence=images||[];
   const paths=[...new Set(evidence.map(x=>x.storage_path).filter(Boolean))];
   if(paths.length){const {data:urls,error:urlError}=await sb.storage.from('counting-evidence').createSignedUrls(paths,3600);if(urlError)console.warn('Evidence signing failed',urlError);for(const x of urls||[])if(x.path&&x.signedUrl)signedEvidence[x.path]=x.signedUrl}
   const productPaths=[...new Set((products.data||[]).filter(x=>isControlProjectImagePath(x.image_url,projectId,x.catalog_product_id)).map(x=>x.image_url))];
   if(productPaths.length){const {data:urls,error:urlError}=await sb.storage.from('counting-product-images').createSignedUrls(productPaths,3600);if(urlError)console.warn('Product image signing failed',urlError);for(const x of urls||[])if(x.path&&x.signedUrl)signedProduct[x.path]=x.signedUrl}
  }
  if(token!==state.requestToken||state.session?.id!==sessionId)return;
  const proofMap={};for(const x of evidence)(proofMap[x.entry_id]??=[]).push(x);
  const locationPath=id=>{if(!id)return 'موقع غير محدد';const chain=[],seen=new Set();let node=locationMap[id];while(node&&!seen.has(node.id)){seen.add(node.id);chain.unshift(node);node=node.parent_id?locationMap[node.parent_id]:null}return chain.map(x=>(x.code?x.code+' · ':'')+x.name).join(' / ')||'موقع'};
  $('entryRows').innerHTML=entries.length?entries.map(e=>{
   const p=productMap[e.product_id]||{},m=memberMap[e.member_id]||{},photos=proofMap[e.id]||[],proof=photos.map(x=>signedEvidence[x.storage_path]?'<a class="link" target="_blank" rel="noopener" href="'+esc(signedEvidence[x.storage_path])+'">عرض الدليل</a>':'').filter(Boolean).join(' · ')||'—';
   const pic=signedProduct[p.image_url]?'<a target="_blank" rel="noopener" href="'+esc(signedProduct[p.image_url])+'"><img class="thumb" src="'+esc(signedProduct[p.image_url])+'" alt="صورة الصنف"></a>':(p.image_url&&/^https:\/\//i.test(p.image_url)?'<a class="link" target="_blank" rel="noopener" href="'+esc(p.image_url)+'">صورة الصنف</a>':'—');
   return '<tr><td>'+new Date(e.counted_at).toLocaleString('ar-EG')+'</td><td><div style="display:flex;gap:8px;align-items:center">'+pic+'<div><b>'+esc(p.name||'صنف بدون اسم')+'</b><div class="muted small">'+esc(p.category||'بدون تصنيف')+' · '+esc(p.base_unit||e.unit)+'</div></div></div></td><td>'+esc(p.barcode||e.scan_code||'—')+'<div class="muted small">'+esc(p.sku||'')+'</div></td><td>'+esc(locationPath(e.location_id))+'</td><td>'+esc(m.display_name||'—')+'</td><td><b>'+Number(e.quantity).toLocaleString('ar-EG')+'</b></td><td>'+esc(e.unit)+'</td><td>'+((e.base_quantity===null||e.base_quantity===undefined)?'—':Number(e.base_quantity).toLocaleString('ar-EG'))+'</td><td>'+Number(e.count_round||1)+' / '+Number(e.revision||1)+'</td><td>'+proof+'</td><td>'+esc(e.note||'—')+'</td></tr>';
  }).join(''):'<tr><td colspan="11" class="empty">لا توجد نتائج عد مطابقة للفلاتر.</td></tr>';
  const pages=Math.max(1,Math.ceil(state.totalEntries/state.pageSize));$('entryPageInfo').textContent='صفحة '+(state.entryPage+1)+' من '+pages+' · '+state.totalEntries.toLocaleString('ar-EG')+' نتيجة';$('entryPrev').disabled=state.entryPage<=0;$('entryNext').disabled=state.entryPage+1>=pages;
 }
 async function loadReconciliation(){
  if(!state.session)return;
  const sessionId=state.session.id,projectId=state.project.id;
  const {data:runs,error}=await sb.from('count_control_reconciliation_runs')
   .select('id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted,created_at,computed_at,approved_at,entry_count_snapshot')
   .eq('session_id',sessionId).eq('project_id',projectId)
   .order('run_number',{ascending:false}).limit(1);
  if(error)throw error;
  if(state.session?.id!==sessionId)return;
  state.reconRun=(runs||[])[0]||null;state.reconPage=0;
  if(!state.reconRun){
   $('reconMeta').textContent='لم تُنشأ جولة تسوية لهذه العملية بعد.';
   $('reconStatus').textContent='لا توجد جولة';
   ['reconExpected','reconCounted','reconVariance','reconUncounted'].forEach(id=>$(id).textContent='—');
   $('reconRows').innerHTML='<tr><td colspan="11" class="empty">ستظهر نتائج التسوية هنا بعد تنفيذها من النظام الأم.</td></tr>';
   $('reconPageInfo').textContent='—';$('reconPrev').disabled=true;$('reconNext').disabled=true;return;
  }
  const run=state.reconRun;
  $('reconMeta').textContent='الجولة رقم '+run.run_number+' · احتساب '+(run.computed_at?new Date(run.computed_at).toLocaleString('ar-EG'):'—')+' · '+(run.approved_at?'اعتماد '+new Date(run.approved_at).toLocaleString('ar-EG'):'لم تعتمد بعد');
  $('reconStatus').textContent=status(run.status);
  $('reconExpected').textContent=Number(run.expected_rows||0).toLocaleString('ar-EG');
  $('reconCounted').textContent=Number(run.counted_rows||0).toLocaleString('ar-EG');
  $('reconVariance').textContent=Number(run.variance_rows||0).toLocaleString('ar-EG');
  $('reconUncounted').textContent=Number(run.uncounted_rows||0).toLocaleString('ar-EG');
  await loadReconciliationLines();
 }
 async function loadReconciliationLines(){
  if(!state.reconRun||!state.session)return;
  const sessionId=state.session.id,runId=state.reconRun.id,from=state.reconPage*state.pageSize;
  let q=sb.from('count_control_reconciliation_lines')
   .select('id,product_id,location_id,product_sku,product_name,location_path,unit,expected_quantity,counted_quantity,variance_quantity,variance_percent,counted_events,counter_count,result_status,expected_scope',{count:'exact'})
   .eq('run_id',runId).eq('session_id',sessionId).order('location_path',{ascending:true});
  if($('locationFilter').value)q=q.eq('location_id',$('locationFilter').value);
  const {data,error,count}=await q.range(from,from+state.pageSize-1);if(error)throw error;
  if(state.session?.id!==sessionId||state.reconRun?.id!==runId)return;
  const lines=data||[];state.totalReconLines=Number(count||0);
  const statusLabel=v=>({matched:'مطابق',variance:'فرق',not_counted:'غير معدود',unexpected:'غير متوقع',pending:'قيد المراجعة'})[v]||v||'—';
  $('reconRows').innerHTML=lines.length?lines.map(x=>{
   return '<tr><td>'+esc(x.product_sku||'—')+'</td><td><b>'+esc(x.product_name||'—')+'</b></td><td>'+esc(x.location_path||'موقع غير محدد')+'</td><td>'+esc(x.unit||'—')+'</td><td>'+((x.expected_quantity===null||x.expected_quantity===undefined)?'—':Number(x.expected_quantity).toLocaleString('ar-EG'))+'</td><td>'+((x.counted_quantity===null||x.counted_quantity===undefined)?'—':Number(x.counted_quantity).toLocaleString('ar-EG'))+'</td><td><b>'+((x.variance_quantity===null||x.variance_quantity===undefined)?'—':Number(x.variance_quantity).toLocaleString('ar-EG'))+'</b></td><td>'+((x.variance_percent===null||x.variance_percent===undefined)?'—':Number(x.variance_percent).toLocaleString('ar-EG',{maximumFractionDigits:2})+'%')+'</td><td>'+Number(x.counted_events||0).toLocaleString('ar-EG')+'</td><td>'+Number(x.counter_count||0).toLocaleString('ar-EG')+'</td><td><span class="pill">'+esc(statusLabel(x.result_status))+'</span></td></tr>';
  }).join(''):'<tr><td colspan="11" class="empty">لا توجد أسطر تسوية مطابقة.</td></tr>';
  const pages=Math.max(1,Math.ceil(state.totalReconLines/state.pageSize));
  $('reconPageInfo').textContent='صفحة '+(state.reconPage+1)+' من '+pages+' · '+state.totalReconLines.toLocaleString('ar-EG')+' موقع';
  $('reconPrev').disabled=state.reconPage<=0;$('reconNext').disabled=state.reconPage+1>=pages;
 }
 async function loadSessionTeam(){
```


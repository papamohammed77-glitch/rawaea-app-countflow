# code_02l_counter_my_log_view_sources.md

Source: countflow.html:2330-2458 (verbatim; 129 lines)

```javascript
function myLogLocationPath(locationId){
 const byId=new Map((allLocations||[]).map(row=>[row.id,row]));
 const chain=[],visited=new Set();let current=byId.get(locationId);
 while(current&&!visited.has(current.id)&&chain.length<24){
  visited.add(current.id);const rank=Math.trunc(Number(current.sort_order)||0)+2147483648;
  chain.push({id:current.id,parent_id:current.parent_id,location_type:current.location_type,name:current.name||current.code||'موقع',key:String(rank).padStart(10,'0')+':'+String(current.code||'').toLowerCase()+':'+current.id});
  current=byId.get(current.parent_id);
 }
 chain.reverse();
 const siteTypes=new Set(['site','branch','store','warehouse','market','hypermarket']),knownSites=new Set((counterSites||[]).map(row=>row.id));
 let siteIndex=chain.findIndex(row=>knownSites.has(row.id));
 if(siteIndex<0)siteIndex=chain.findIndex(row=>siteTypes.has(String(row.location_type||'').toLowerCase()));
 if(siteIndex<0&&chain.length>1)siteIndex=0;
 const site=siteIndex>=0?chain[siteIndex]:null,shelfNodes=siteIndex>=0?chain.slice(siteIndex+1):chain.slice(-1);
 return {label:chain.map(row=>row.name).join(' / ')||'موقع غير محدد',siteLabel:site?.name||'موقع غير محدد',shelfLabel:shelfNodes.map(row=>row.name).filter(Boolean).join(' / ')||'رف غير محدد'};
}
async function hydrateMyLogProducts(rows){
 const ids=[...new Set((rows||[]).map(row=>row.product_id).filter(Boolean))];
 for(let offset=0;offset<ids.length;offset+=200){const {data,error}=await sb.from('count_products').select('id,project_id,sku,name,barcode,base_unit,units,image_url,catalog_product_id').eq('project_id',project.id).in('id',ids.slice(offset,offset+200));if(error)throw error;for(const item of data||[])myLogProducts[item.id]=item}
 const paths=new Map();
 for(const id of ids){const item=myLogProducts[id];if(!item||Object.prototype.hasOwnProperty.call(myLogImageUrls,id))continue;const ref=String(item.image_url||'').trim();if(!ref){myLogImageUrls[id]='';continue}const ext=safeExternalProductImageUrl(ref);if(ext){myLogImageUrls[id]=ext;continue}if(!isProjectProductImagePath(ref,project?.id,item.catalog_product_id)){myLogImageUrls[id]='';continue}if(!paths.has(ref))paths.set(ref,[]);paths.get(ref).push(id)}
 const all=[...paths.keys()];
 for(let offset=0;offset<all.length;offset+=50){const batch=all.slice(offset,offset+50);try{const {data,error}=await sb.storage.from('counting-product-images').createSignedUrls(batch,3600);if(error)throw error;const map=new Map((data||[]).filter(row=>row?.path).map(row=>[String(row.path),row.signedUrl||row.signedURL||'']));for(const path of batch)for(const id of paths.get(path)||[])myLogImageUrls[id]=map.get(path)||''}catch(error){console.warn('My Log image resolution failed',error);for(const path of batch)for(const id of paths.get(path)||[])myLogImageUrls[id]=''}}
}
function buildMyLogViewModel(rows,productsById,locationRows,siteRows){
 const byId=new Map((locationRows||[]).filter(row=>row?.id).map(row=>[row.id,row]));
 const siteIds=new Set((siteRows||[]).filter(row=>row?.id).map(row=>row.id));
 const siteTypes=new Set(['site','branch','store','warehouse','market','hypermarket']);
 const token=row=>String(Math.trunc(Number(row?.sort_order)||0)+2147483648).padStart(10,'0')+':'+String(row?.code||'').toLowerCase()+':'+String(row?.id||'');
 const describe=locationId=>{
  const chain=[],visited=new Set();let node=byId.get(locationId);
  while(node&&!visited.has(node.id)&&chain.length<24){visited.add(node.id);chain.push({id:node.id,parent_id:node.parent_id,location_type:node.location_type,name:node.name||node.code||'موقع',key:token(node)});node=byId.get(node.parent_id)}
  chain.reverse();
  let siteIndex=chain.findIndex(row=>siteIds.has(row.id));
  if(siteIndex<0)siteIndex=chain.findIndex(row=>siteTypes.has(String(row.location_type||'').toLowerCase()));
  if(siteIndex<0&&chain.length>1)siteIndex=0;
  const site=siteIndex>=0?chain[siteIndex]:null;
  const shelfNodes=siteIndex>=0?chain.slice(siteIndex+1):chain.slice(-1);
  const siteLabel=site?.name||site?.code||'موقع غير محدد';
  const shelfLabel=shelfNodes.map(row=>row.name||row.code).filter(Boolean).join(' / ')||'رف غير محدد';
  return {siteId:site?.id||'__unknown_site__',siteLabel,siteKey:site?chain.slice(0,siteIndex+1).map(row=>row.key).join('/'):'~:'+siteLabel,shelfId:locationId||'__unknown_shelf__',shelfLabel,shelfKey:shelfNodes.map(row=>row.key).join('/')||String(locationId||'~')};
 };
 const siteMap=new Map(),seenCards=new Set();
 for(const row of Array.isArray(rows)?rows:[]){
  if(!row?.product_id)continue;
  const effectiveTotal=Number(row.counted_qty);
  if(row.counted_qty!==null&&row.counted_qty!==undefined&&Number.isFinite(effectiveTotal)&&effectiveTotal<=0)continue;
  const place=describe(row.location_id),siteKey=place.siteId+'|'+place.siteKey;
  let site=siteMap.get(siteKey);
  if(!site){site={siteId:place.siteId,siteLabel:place.siteLabel,key:place.siteKey,shelves:[],shelfMap:new Map()};siteMap.set(siteKey,site)}
  let shelf=site.shelfMap.get(place.shelfId);
  if(!shelf){shelf={shelfId:place.shelfId,shelfLabel:place.shelfLabel,key:place.shelfKey,cards:[]};site.shelfMap.set(place.shelfId,shelf);site.shelves.push(shelf)}
  const cardKey=String(row.product_id)+'|'+String(row.location_id||'');
  if(seenCards.has(cardKey))continue;
  seenCards.add(cardKey);
  const item=(productsById||{})[row.product_id]||{};
  shelf.cards.push({row,item,place,name:item.name||item.sku||'صنف بدون اسم'});
 }
 const collate=(a,b)=>a.key.localeCompare(b.key)||String(a.siteLabel||a.shelfLabel||'').localeCompare(String(b.siteLabel||b.shelfLabel||''),'ar');
 const groups=[...siteMap.values()].sort(collate);
 for(const site of groups){site.shelves.sort(collate);for(const shelf of site.shelves)shelf.cards.sort((a,b)=>String(a.name||'').localeCompare(String(b.name||''),'ar')||String(a.row.product_id).localeCompare(String(b.row.product_id)))}
 return groups;
}
function myLogUnitBreakdownText(row){
 let units=row?.unit_breakdown||[];if(typeof units==='string'){try{units=JSON.parse(units)}catch(_){units=[]}}if(!Array.isArray(units))units=[];
 return units.map(unit=>{
  const quantity=Number(unit?.quantity||0),factor=Number(unit?.factor_to_base||1),baseQuantity=Number(unit?.base_quantity||0);
  if(!Number.isFinite(quantity)||!Number.isFinite(baseQuantity))return '';
  return quantity.toLocaleString('ar-EG',{maximumFractionDigits:6})+' '+String(unit?.unit||'وحدة')+' × '+(Number.isFinite(factor)?factor:1).toLocaleString('ar-EG',{maximumFractionDigits:6})+' = '+baseQuantity.toLocaleString('ar-EG',{maximumFractionDigits:6})+' '+String(row?.base_unit||'وحدة')+(unit?.entry_kind==='correction'?' · تصحيح':'');
 }).filter(Boolean).join(' + ')||'لا يوجد تفصيل وحدات';
}
function renderMyLog(){
 const box=$('myLogCards');if(!box)return;if(!session||!member){box.innerHTML='<div class="my-log-empty">افتح عملية جرد مسندة إليك لعرض سجلك.</div>';return}
 const groups=buildMyLogViewModel(myLogRows,myLogProducts,allLocations,counterSites);
 const duplicateProductCounts=new Map();for(const site of groups)for(const shelf of site.shelves)for(const card of shelf.cards){const productId=String(card.row.product_id);duplicateProductCounts.set(productId,(duplicateProductCounts.get(productId)||0)+1)}
 box.innerHTML=groups.length?groups.map(site=>'<section class="my-log-group" data-site-id="'+esc(site.siteId)+'"><div class="my-log-group-head"><span>الموقع: '+esc(site.siteLabel)+'</span><small>'+site.shelves.length.toLocaleString('ar-EG')+' رفوف · '+site.shelves.reduce((sum,shelf)=>sum+shelf.cards.length,0).toLocaleString('ar-EG')+' صنف</small></div>'+site.shelves.map(shelf=>'<section class="my-log-shelf-group" data-shelf-id="'+esc(shelf.shelfId)+'"><div class="my-log-shelf-head"><span>الرف: '+esc(shelf.shelfLabel)+'</span><small>'+shelf.cards.length.toLocaleString('ar-EG')+' صنف</small></div><div class="my-log-cards">'+shelf.cards.map(card=>{
  const {row,item,place}=card,duplicate=(duplicateProductCounts.get(String(row.product_id))||0)>1,total=Number(row.counted_qty||0),base=String(row.base_unit||item.base_unit||'وحدة'),image=myLogImageUrls[item.id]||PRODUCT_IMAGE_FALLBACK,summary=myLogUnitBreakdownText({...row,base_unit:base});
  return '<button type="button" class="my-log-card'+(duplicate?' duplicate-card':'')+'" data-mylog-product="'+esc(row.product_id)+'" data-mylog-location="'+esc(row.location_id)+'" data-product-id="'+esc(row.product_id)+'" data-location-id="'+esc(row.location_id)+'" data-shelf-id="'+esc(place.shelfId)+'"><img src="'+esc(image)+'" alt="'+esc(card.name)+'" loading="lazy"><span class="my-log-card-main"><strong>'+esc(card.name)+(duplicate?'<span class="my-log-warning" role="img" aria-label="الصنف موجود في أكثر من موقع أو رف" title="الصنف موجود في أكثر من موقع أو رف">⚠️</span>':'')+'</strong><small>'+esc(item.barcode||'بدون باركود')+'</small><small class="my-log-card-location">الموقع: '+esc(place.siteLabel)+' · الرف: '+esc(place.shelfLabel)+'</small><span class="my-log-card-total">'+(Number.isFinite(total)?total.toLocaleString('ar-EG',{maximumFractionDigits:6}):'—')+' '+esc(base)+'</span><small class="my-log-card-breakdown">التفصيل: '+esc(summary)+'</small></span></button>';
 }).join('')+'</div></section>').join('')+'</section>').join(''):'<div class="my-log-empty">لا توجد نتائج جرد محفوظة لهذه العملية بعد.</div>';
}
async function renderMyLogUnknownEntries(){
 const box=$('myLogUnknownSummary');if(!box)return;if(!session||!member||!project){box.innerHTML='';return}
 const parts=[],localUnknownRows=[];let localQueueCount=0,serverRows=[];
 try{
  const all=await queueAll(),local=all.filter(row=>row.session_id===session.id&&row.member_id===member.id&&row.project_id===project.id&&row.device_id===deviceId);
  localQueueCount=local.filter(row=>!row.sync_error).length;
  localUnknownRows.push(...local.filter(row=>row.entry_kind==='unknown_count_entry'&&!row.product_id&&!!row.raw_barcode));
  if(localQueueCount)parts.push('<div class="my-log-pending" role="status">'+localQueueCount.toLocaleString('ar-EG')+' عملية محفوظة محلياً تنتظر المزامنة.</div>');
 }catch(error){console.warn('My Log local queue read failed',error)}
 try{
  const {data,error}=await sb.from('count_entries')
   .select('id,client_event_id,product_id,location_id,branch_location_id,quantity,unit,scan_code,raw_barcode,raw_shelf_barcode,raw_branch_barcode,device_id,counted_at,note')
   .eq('project_id',project.id).eq('session_id',session.id).eq('member_id',member.id).eq('device_id',deviceId)
   .or('product_id.is.null,location_id.is.null,raw_branch_barcode.not.is.null,raw_shelf_barcode.not.is.null')
   .order('counted_at',{ascending:false}).limit(200);
  if(error)throw error;
  serverRows=(data||[]).filter(row=>(!row.product_id&&!!row.raw_barcode)||(!row.location_id&&!!row.raw_shelf_barcode)||(!row.branch_location_id&&!!row.raw_branch_barcode));
 }catch(error){
  console.warn('My Log unresolved count entry read failed',error);
  parts.push('<div class="my-log-pending" role="status">تعذر تحديث سجلات الباركود غير المرتبطة؛ القيود المحلية أو المرسلة لم تُحذف.</div>');
 }
 const committedEventIds=new Set(serverRows.map(row=>row.client_event_id).filter(Boolean));
 const queuedUnknownRows=localUnknownRows.filter(row=>!committedEventIds.has(row.client_event_id)).map(row=>({...row,id:'local:'+row.client_event_id,counted_at:row.created_at,_local:true}));
 const rows=[...serverRows,...queuedUnknownRows];
 if(rows.length){
  const duplicateCounts=new Map();
  for(const row of rows){const key=[row.raw_barcode||row.scan_code||'',row.raw_branch_barcode||row.branch_location_id||'',row.raw_shelf_barcode||row.location_id||''].join('|');duplicateCounts.set(key,(duplicateCounts.get(key)||0)+1)}
  const cards=rows.map(row=>{
   const key=[row.raw_barcode||row.scan_code||'',row.raw_branch_barcode||row.branch_location_id||'',row.raw_shelf_barcode||row.location_id||''].join('|');
   const duplicate=duplicateCounts.get(key)>1?'<span class="my-log-warning" title="مسح مكرر">مكرر ×'+duplicateCounts.get(key)+'</span>':'';
   const site=counterSites.find(item=>item.id===row.branch_location_id)?.name||allLocations.find(item=>item.id===row.branch_location_id)?.name||row.raw_branch_barcode||'—';
   const shelf=allLocations.find(item=>item.id===row.location_id)?.name||row.raw_shelf_barcode||'—';
   const unknownProduct=!row.product_id&&!!row.raw_barcode;
   const item=row.product_id?(myLogProducts[row.product_id]?.name||'صنف مربوط'):(row.raw_barcode||row.raw_branch_barcode||row.raw_shelf_barcode||row.scan_code||'باركود غير متاح');
   const quantity=Number(row.quantity??0).toLocaleString('ar-EG',{maximumFractionDigits:6}),stamp=row.counted_at?new Date(row.counted_at).toLocaleString('ar-EG'):'—';
   const ids=[row.raw_barcode?'<span>باركود الصنف: '+esc(row.raw_barcode)+'</span>':'',
    row.raw_branch_barcode&&!row.branch_location_id?'<span>باركود الفرع: '+esc(row.raw_branch_barcode)+'</span>':'',
    row.raw_shelf_barcode&&!row.location_id?'<span>باركود الرف: '+esc(row.raw_shelf_barcode)+'</span>':''].filter(Boolean).join('');
   const note=row.note?'<span>ملاحظة: '+esc(row.note)+'</span>':'';
   const state=row._local?(row.sync_error?'محفوظ محلياً · تعذر الإرسال: '+friendlyErrorMessage(row.sync_error):'محفوظ محلياً · ينتظر المزامنة'):(unknownProduct?'غير معروف · بانتظار ربط الباركود':'بيانات غير مكتملة · بانتظار الربط');
   const title=unknownProduct?'⚠️ غير معروف — صنف غير مسجل':'⚠️ بيانات لم تُربط بعد تلقائياً';
   return '<article class="my-log-unknown-row"><div style="display:flex;align-items:center;justify-content:space-between;gap:6px;flex-wrap:wrap"><b>'+title+'</b><span>'+duplicate+'</span></div><div class="my-log-unknown-code">'+esc(item)+'</div><div class="my-log-unknown-meta"><span>الكمية: '+esc(quantity)+'</span><span>الوحدة: '+esc(row.unit||'—')+'</span><span>الفرع: '+esc(site)+'</span><span>الرف: '+esc(shelf)+'</span>'+ids+note+'<span>'+esc(state)+'</span><span>'+esc(stamp)+'</span></div></article>';
  }).join('');
  parts.push('<section class="my-log-unknown-list" aria-label="سجلات الباركود غير المرتبطة"><div class="row"><b class="grow">سجلات تحتاج ربطاً تلقائياً</b><span class="pill">'+rows.length.toLocaleString('ar-EG')+' غير مكتمل</span></div>'+cards+'<small class="muted">هذه القيود محفوظة بالفعل في سجل الجرد أو في طابور الجهاز، وتُربط تلقائياً عند إضافة بيانات الباركود المطابقة.</small></section>');
 }
 box.innerHTML=parts.join('');
}
async function loadMyLog(force=false){
 const box=$('myLogCards');if(!box)return;if(!session||!member||!deviceId){myLogRows=[];myLogLoadedFor=null;renderMyLog();return}
```


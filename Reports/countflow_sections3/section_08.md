# Section 8: My Log Aggregation, Corrections & Realtime Updates

**Line Range:** Lines 2101 to 2400 (Total: 300 lines)
**Purpose:** Builds the member-scoped My Log view, item details and correction actions, and realtime member/session event handling.
**Contents:**
- HTML IDs: `#myLogBulkQuantity`, `#myLogPieceQuantity`, `#myLogExtraUnit`, `#myLogExtraQuantity`
- HTML/CSS classes: `.my-log-empty`, `.my-log-group`, `.my-log-group-head`, `.my-log-shelf-group`, `.my-log-shelf-head`, `.my-log-cards`, `.my-log-card`, `.my-log-card-main`, `.my-log-warning`, `.my-log-card-location`
- JavaScript functions: `myLogLocationPath()`, `hydrateMyLogProducts()`, `buildMyLogViewModel()`, `myLogUnitBreakdownText()`, `renderMyLog()`, `renderMyLogPending()`, `loadMyLog()`, `closeMyLogDetail()`, `renderMyLogDetail()`, `buildMyLogCorrectionQueueEvent()`
- Supabase RPC calls: `count_get_counter_my_log`

---

## Verbatim Code

`````text
2101:  });
2102:  if(error){
2103:   console.warn('Counter ordered cart page failed',error);toast('تعذر تحميل المزيد حسب ترتيب الموقع.',true);
2104:   buttons.forEach(button=>{button.disabled=false;button.textContent='إعادة المحاولة'});return;
2105:  }
2106:  const rows=data||[];
2107:  if(!rows.length){counterCartCursor=null;counterCartTotal=counterCartRows.length;return}
2108:  const loaded=new Set(counterCartRows.map(x=>x.id));
2109:  if(rows.some(x=>loaded.has(x.id))){
2110:   toast('توقف تحميل الصفحة لمنع تكرار نتيجة الجرد.',true);
2111:   buttons.forEach(button=>{button.disabled=false;button.textContent='إعادة المحاولة'});return;
2112:  }
2113:  const last=rows[rows.length-1];counterCartRows.push(...rows);counterCartOffset=counterCartRows.length;
2114:  await hydrateCounterCartDetails(rows,false);
2115: }
2116: 
2117: function myLogLocationPath(locationId){
2118:  const byId=new Map((allLocations||[]).map(row=>[row.id,row]));
2119:  const chain=[],visited=new Set();let current=byId.get(locationId);
2120:  while(current&&!visited.has(current.id)&&chain.length<24){
2121:   visited.add(current.id);const rank=Math.trunc(Number(current.sort_order)||0)+2147483648;
2122:   chain.push({id:current.id,parent_id:current.parent_id,location_type:current.location_type,name:current.name||current.code||'موقع',key:String(rank).padStart(10,'0')+':'+String(current.code||'').toLowerCase()+':'+current.id});
2123:   current=byId.get(current.parent_id);
2124:  }
2125:  chain.reverse();
2126:  const siteTypes=new Set(['site','branch','store','warehouse','market','hypermarket']),knownSites=new Set((counterSites||[]).map(row=>row.id));
2127:  let siteIndex=chain.findIndex(row=>knownSites.has(row.id));
2128:  if(siteIndex<0)siteIndex=chain.findIndex(row=>siteTypes.has(String(row.location_type||'').toLowerCase()));
2129:  if(siteIndex<0&&chain.length>1)siteIndex=0;
2130:  const site=siteIndex>=0?chain[siteIndex]:null,shelfNodes=siteIndex>=0?chain.slice(siteIndex+1):chain.slice(-1);
2131:  return {label:chain.map(row=>row.name).join(' / ')||'موقع غير محدد',siteLabel:site?.name||'موقع غير محدد',shelfLabel:shelfNodes.map(row=>row.name).filter(Boolean).join(' / ')||'رف غير محدد'};
2132: }
2133: async function hydrateMyLogProducts(rows){
2134:  const ids=[...new Set((rows||[]).map(row=>row.product_id).filter(Boolean))];
2135:  for(let offset=0;offset<ids.length;offset+=200){const {data,error}=await sb.from('count_products').select('id,project_id,sku,name,barcode,base_unit,units,image_url,catalog_product_id').eq('project_id',project.id).in('id',ids.slice(offset,offset+200));if(error)throw error;for(const item of data||[])myLogProducts[item.id]=item}
2136:  const paths=new Map();
2137:  for(const id of ids){const item=myLogProducts[id];if(!item||Object.prototype.hasOwnProperty.call(myLogImageUrls,id))continue;const ref=String(item.image_url||'').trim();if(!ref){myLogImageUrls[id]='';continue}const ext=safeExternalProductImageUrl(ref);if(ext){myLogImageUrls[id]=ext;continue}if(!isProjectProductImagePath(ref,project?.id,item.catalog_product_id)){myLogImageUrls[id]='';continue}if(!paths.has(ref))paths.set(ref,[]);paths.get(ref).push(id)}
2138:  const all=[...paths.keys()];
2139:  for(let offset=0;offset<all.length;offset+=50){const batch=all.slice(offset,offset+50);try{const {data,error}=await sb.storage.from('counting-product-images').createSignedUrls(batch,3600);if(error)throw error;const map=new Map((data||[]).filter(row=>row?.path).map(row=>[String(row.path),row.signedUrl||row.signedURL||'']));for(const path of batch)for(const id of paths.get(path)||[])myLogImageUrls[id]=map.get(path)||''}catch(error){console.warn('My Log image resolution failed',error);for(const path of batch)for(const id of paths.get(path)||[])myLogImageUrls[id]=''}}
2140: }
2141: function buildMyLogViewModel(rows,productsById,locationRows,siteRows){
2142:  const byId=new Map((locationRows||[]).filter(row=>row?.id).map(row=>[row.id,row]));
2143:  const siteIds=new Set((siteRows||[]).filter(row=>row?.id).map(row=>row.id));
2144:  const siteTypes=new Set(['site','branch','store','warehouse','market','hypermarket']);
2145:  const token=row=>String(Math.trunc(Number(row?.sort_order)||0)+2147483648).padStart(10,'0')+':'+String(row?.code||'').toLowerCase()+':'+String(row?.id||'');
2146:  const describe=locationId=>{
2147:   const chain=[],visited=new Set();let node=byId.get(locationId);
2148:   while(node&&!visited.has(node.id)&&chain.length<24){visited.add(node.id);chain.push({id:node.id,parent_id:node.parent_id,location_type:node.location_type,name:node.name||node.code||'موقع',key:token(node)});node=byId.get(node.parent_id)}
2149:   chain.reverse();
2150:   let siteIndex=chain.findIndex(row=>siteIds.has(row.id));
2151:   if(siteIndex<0)siteIndex=chain.findIndex(row=>siteTypes.has(String(row.location_type||'').toLowerCase()));
2152:   if(siteIndex<0&&chain.length>1)siteIndex=0;
2153:   const site=siteIndex>=0?chain[siteIndex]:null;
2154:   const shelfNodes=siteIndex>=0?chain.slice(siteIndex+1):chain.slice(-1);
2155:   const siteLabel=site?.name||site?.code||'موقع غير محدد';
2156:   const shelfLabel=shelfNodes.map(row=>row.name||row.code).filter(Boolean).join(' / ')||'رف غير محدد';
2157:   return {siteId:site?.id||'__unknown_site__',siteLabel,siteKey:site?chain.slice(0,siteIndex+1).map(row=>row.key).join('/'):'~:'+siteLabel,shelfId:locationId||'__unknown_shelf__',shelfLabel,shelfKey:shelfNodes.map(row=>row.key).join('/')||String(locationId||'~')};
2158:  };
2159:  const siteMap=new Map(),seenCards=new Set();
2160:  for(const row of Array.isArray(rows)?rows:[]){
2161:   if(!row?.product_id)continue;
2162:   const effectiveTotal=Number(row.counted_qty);
2163:   if(row.counted_qty!==null&&row.counted_qty!==undefined&&Number.isFinite(effectiveTotal)&&effectiveTotal<=0)continue;
2164:   const place=describe(row.location_id),siteKey=place.siteId+'|'+place.siteKey;
2165:   let site=siteMap.get(siteKey);
2166:   if(!site){site={siteId:place.siteId,siteLabel:place.siteLabel,key:place.siteKey,shelves:[],shelfMap:new Map()};siteMap.set(siteKey,site)}
2167:   let shelf=site.shelfMap.get(place.shelfId);
2168:   if(!shelf){shelf={shelfId:place.shelfId,shelfLabel:place.shelfLabel,key:place.shelfKey,cards:[]};site.shelfMap.set(place.shelfId,shelf);site.shelves.push(shelf)}
2169:   const cardKey=String(row.product_id)+'|'+String(row.location_id||'');
2170:   if(seenCards.has(cardKey))continue;
2171:   seenCards.add(cardKey);
2172:   const item=(productsById||{})[row.product_id]||{};
2173:   shelf.cards.push({row,item,place,name:item.name||item.sku||'صنف بدون اسم'});
2174:  }
2175:  const collate=(a,b)=>a.key.localeCompare(b.key)||String(a.siteLabel||a.shelfLabel||'').localeCompare(String(b.siteLabel||b.shelfLabel||''),'ar');
2176:  const groups=[...siteMap.values()].sort(collate);
2177:  for(const site of groups){site.shelves.sort(collate);for(const shelf of site.shelves)shelf.cards.sort((a,b)=>String(a.name||'').localeCompare(String(b.name||''),'ar')||String(a.row.product_id).localeCompare(String(b.row.product_id)))}
2178:  return groups;
2179: }
2180: function myLogUnitBreakdownText(row){
2181:  let units=row?.unit_breakdown||[];if(typeof units==='string'){try{units=JSON.parse(units)}catch(_){units=[]}}if(!Array.isArray(units))units=[];
2182:  return units.map(unit=>{
2183:   const quantity=Number(unit?.quantity||0),factor=Number(unit?.factor_to_base||1),baseQuantity=Number(unit?.base_quantity||0);
2184:   if(!Number.isFinite(quantity)||!Number.isFinite(baseQuantity))return '';
2185:   return quantity.toLocaleString('ar-EG',{maximumFractionDigits:6})+' '+String(unit?.unit||'وحدة')+' × '+(Number.isFinite(factor)?factor:1).toLocaleString('ar-EG',{maximumFractionDigits:6})+' = '+baseQuantity.toLocaleString('ar-EG',{maximumFractionDigits:6})+' '+String(row?.base_unit||'وحدة')+(unit?.entry_kind==='correction'?' · تصحيح':'');
2186:  }).filter(Boolean).join(' + ')||'لا يوجد تفصيل وحدات';
2187: }
2188: function renderMyLog(){
2189:  const box=$('myLogCards');if(!box)return;if(!session||!member){box.innerHTML='<div class="my-log-empty">افتح عملية جرد مسندة إليك لعرض سجلك.</div>';return}
2190:  const groups=buildMyLogViewModel(myLogRows,myLogProducts,allLocations,counterSites);
2191:  const duplicateProductCounts=new Map();for(const site of groups)for(const shelf of site.shelves)for(const card of shelf.cards){const productId=String(card.row.product_id);duplicateProductCounts.set(productId,(duplicateProductCounts.get(productId)||0)+1)}
2192:  box.innerHTML=groups.length?groups.map(site=>'<section class="my-log-group" data-site-id="'+esc(site.siteId)+'"><div class="my-log-group-head"><span>الموقع: '+esc(site.siteLabel)+'</span><small>'+site.shelves.length.toLocaleString('ar-EG')+' رفوف · '+site.shelves.reduce((sum,shelf)=>sum+shelf.cards.length,0).toLocaleString('ar-EG')+' صنف</small></div>'+site.shelves.map(shelf=>'<section class="my-log-shelf-group" data-shelf-id="'+esc(shelf.shelfId)+'"><div class="my-log-shelf-head"><span>الرف: '+esc(shelf.shelfLabel)+'</span><small>'+shelf.cards.length.toLocaleString('ar-EG')+' صنف</small></div><div class="my-log-cards">'+shelf.cards.map(card=>{
2193:   const {row,item,place}=card,duplicate=(duplicateProductCounts.get(String(row.product_id))||0)>1,total=Number(row.counted_qty||0),base=String(row.base_unit||item.base_unit||'وحدة'),image=myLogImageUrls[item.id]||PRODUCT_IMAGE_FALLBACK,summary=myLogUnitBreakdownText({...row,base_unit:base});
2194:   return '<button type="button" class="my-log-card'+(duplicate?' duplicate-card':'')+'" data-mylog-product="'+esc(row.product_id)+'" data-mylog-location="'+esc(row.location_id)+'" data-product-id="'+esc(row.product_id)+'" data-location-id="'+esc(row.location_id)+'" data-shelf-id="'+esc(place.shelfId)+'"><img src="'+esc(image)+'" alt="'+esc(card.name)+'" loading="lazy"><span class="my-log-card-main"><strong>'+esc(card.name)+(duplicate?'<span class="my-log-warning" role="img" aria-label="الصنف موجود في أكثر من موقع أو رف" title="الصنف موجود في أكثر من موقع أو رف">⚠️</span>':'')+'</strong><small>'+esc(item.barcode||'بدون باركود')+'</small><small class="my-log-card-location">الموقع: '+esc(place.siteLabel)+' · الرف: '+esc(place.shelfLabel)+'</small><span class="my-log-card-total">'+(Number.isFinite(total)?total.toLocaleString('ar-EG',{maximumFractionDigits:6}):'—')+' '+esc(base)+'</span><small class="my-log-card-breakdown">التفصيل: '+esc(summary)+'</small></span></button>';
2195:  }).join('')+'</div></section>').join('')+'</section>').join(''):'<div class="my-log-empty">لا توجد نتائج جرد محفوظة لهذه العملية بعد.</div>';
2196: }
2197: async function renderMyLogPending(){
2198:  const box=$('myLogPendingSummary');if(!box)return;
2199:  if(!session||!member||!project){box.innerHTML='';return}
2200:  const parts=[];
2201:  try{
2202:   const all=await queueAll();
2203:   const local=all.filter(row=>row.session_id===session.id&&row.member_id===member.id&&row.project_id===project.id&&row.device_id===deviceId&&!row.sync_error);
2204:   if(local.length)parts.push('<div class="my-log-pending" role="status">'+local.length.toLocaleString('ar-EG')+' عملية محلية تنتظر المزامنة ولا تدخل في الإجمالي المثبت.</div>');
2205:  }catch(error){console.warn('My Log pending queue read failed',error)}
2206:  try{
2207:   const {data,error}=await sb.from('count_pending_intakes')
2208:    .select('id,scan_kind,scan_code,site_location_id,site_intake_id,shelf_location_id,shelf_intake_id,quantity,unit,counted_at,created_at')
2209:    .eq('project_id',project.id).eq('session_id',session.id).eq('member_id',member.id)
2210:    .order('created_at',{ascending:false}).limit(200);
2211:   if(error)throw error;
2212:   const rows=data||[],ids=rows.map(row=>row.id);let resolutions=[];
2213:   if(ids.length){
2214:    const result=await sb.from('count_pending_intake_resolutions')
2215:     .select('intake_id,resolved_location_id,resolved_product_id,count_entry_id,approved_unit,resolved_at')
2216:     .in('intake_id',ids);
2217:    if(result.error)throw result.error;resolutions=result.data||[];
2218:   }
2219:   const resolutionMap=new Map(resolutions.map(row=>[row.intake_id,row]));
2220:   const duplicateCounts=new Map();
2221:   for(const row of rows){
2222:    const key=[row.scan_kind,String(row.scan_code||'').trim().toLocaleLowerCase(),row.site_location_id||row.site_intake_id||'',row.shelf_location_id||row.shelf_intake_id||''].join('|');
2223:    duplicateCounts.set(key,(duplicateCounts.get(key)||0)+1);
2224:   }
2225:   const unresolved=rows.filter(row=>!resolutionMap.has(row.id)).length;
2226:   if(rows.length){
2227:    const cards=rows.map(row=>{
2228:     const resolution=resolutionMap.get(row.id),resolved=!!resolution;
2229:     const key=[row.scan_kind,String(row.scan_code||'').trim().toLocaleLowerCase(),row.site_location_id||row.site_intake_id||'',row.shelf_location_id||row.shelf_intake_id||''].join('|');
2230:     const duplicate=duplicateCounts.get(key)>1?'<span class="my-log-warning" title="مسح مكرر"><i class="fa-solid fa-copy" aria-hidden="true"></i> مكرر ×'+duplicateCounts.get(key)+'</span>':'';
2231:     const kind=row.scan_kind==='site'?'فرع / موقع':row.scan_kind==='shelf'?'رف': 'صنف';
2232:     const siteLocationId=row.site_location_id||resolutionMap.get(row.site_intake_id)?.resolved_location_id||(row.scan_kind==='site'?resolution?.resolved_location_id:null);
2233:     const shelfLocationId=row.shelf_location_id||resolutionMap.get(row.shelf_intake_id)?.resolved_location_id||(row.scan_kind==='shelf'?resolution?.resolved_location_id:null);
2234:     const site=counterSites.find(item=>item.id===siteLocationId)?.name||allLocations.find(item=>item.id===siteLocationId)?.name||rows.find(item=>item.id===row.site_intake_id)?.scan_code||'غير مكتمل';
2235:     const shelf=allLocations.find(item=>item.id===shelfLocationId)?.name||rows.find(item=>item.id===row.shelf_intake_id)?.scan_code||(row.scan_kind==='site'?'—':'غير مكتمل');
2236:     const quantity=row.quantity===null||row.quantity===undefined?'—':Number(row.quantity).toLocaleString('ar-EG',{maximumFractionDigits:6});
2237:     const stamp=row.counted_at||row.created_at;
2238:     const time=stamp?new Date(stamp).toLocaleString('ar-EG'):'—';
2239:     const status=resolved?(resolution.count_entry_id?'تم الاعتماد وإضافة الكمية لسجل الجرد':'تم ربط الكيان'):'بانتظار المراجعة والاعتماد';
2240:     const approved=resolved&&resolution.approved_unit?' · وحدة الاعتماد: '+esc(resolution.approved_unit):'';
2241:     return '<article class="my-log-unknown-row '+(resolved?'is-resolved':'')+'"><div style="display:flex;align-items:center;justify-content:space-between;gap:6px;flex-wrap:wrap"><b>⚠️ '+esc(kind)+' غير معروف وقت المسح</b><span>'+duplicate+' <span class="my-log-unknown-state">'+esc(status)+'</span></span></div><div class="my-log-unknown-code">'+esc(row.scan_code||'—')+'</div><div class="my-log-unknown-meta"><span>الكمية: '+esc(quantity)+'</span><span>الوحدة الميدانية: '+esc(row.unit||'—')+'</span><span>الموقع: '+esc(site)+'</span><span>الرف: '+esc(shelf)+'</span><span>'+esc(time)+'</span>'+approved+'</div></article>';
2242:    }).join('');
2243:    parts.push('<section class="my-log-unknown-list" aria-label="سجلات الاستكمال الميداني"><div class="row"><b class="grow">سجلات المجهول التي أرسلتها</b><span class="pill">'+unresolved.toLocaleString('ar-EG')+' معلّق</span></div>'+cards+'<small class="muted">هذه السجلات محفوظة للمراجعة؛ لا تُضاف إلى إجمالي الجرد المعتمد إلا بعد استكمالها واعتمادها.</small></section>');
2244:   }
2245:  }catch(error){console.warn('My Log server pending intake read failed',error);parts.push('<div class="my-log-pending" role="status">تعذر تحديث حالة سجلات الاستكمال الميداني؛ السجلات المحلية محفوظة ويمكن إعادة المحاولة من زر التحديث.</div>')}
2246:  box.innerHTML=parts.join('');
2247: }
2248: async function loadMyLog(force=false){
2249:  const box=$('myLogCards');if(!box)return;if(!session||!member||!deviceId){myLogRows=[];myLogLoadedFor=null;renderMyLog();return}
2250:  const key=[project.id,session.id,member.id,deviceId].join(':');if(myLogLoadedFor===key&&!force){renderMyLog();await renderMyLogPending();return}
2251:  box.innerHTML='<div class="my-log-empty">جارٍ تحميل سجلك…</div>';
2252:  // Member-scoped effective aggregate: the session-wide RPC includes other counters and is not a personal log.
2253:  const {data,error}=await sb.rpc('count_get_counter_my_log',{p_session_id:session.id,p_device_id:deviceId});
2254:  if(error){console.warn('count_get_counter_my_log failed',error);box.innerHTML='<div class="my-log-empty">تعذر تحميل السجل المجمّع. لم يتم عرض الإدخالات الفردية بديلاً عنه.</div>';toast('تعذر تحديث سجلك. تحقق من الاتصال.',true);await renderMyLogPending();return}
2255:  myLogRows=Array.isArray(data)?data:[];myLogLoadedFor=key;await hydrateMyLogProducts(myLogRows);renderMyLog();await renderMyLogPending();
2256: }
2257: function closeMyLogDetail(force=false){
2258:  if(myLogActionInFlight&&!force)return;
2259:  $('myLogDetailModal').classList.add('hidden');myLogSelected=null;
2260:  $('myLogDraftStatus').textContent='لا توجد تعديلات معلقة.';
2261: }
2262: function renderMyLogDetail(){
2263:  if(!myLogSelected)return;
2264:  const {row,item}=myLogSelected,box=$('myLogDetailContent'),alternates=counterUnitRows(item).filter(unit=>!unit.isBase);
2265:  let rows=row.unit_breakdown||[];
2266:  if(typeof rows==='string'){try{rows=JSON.parse(rows)}catch(_){rows=[]}}
2267:  if(!Array.isArray(rows))rows=[];
2268:  const tbody=rows.map(unit=>'<tr><td>'+esc(unit.unit||'وحدة')+(unit.entry_kind==='correction'?' · تصحيح '+esc(unit.correction_action||''):'')+'</td><td>'+Number(unit.quantity||0).toLocaleString('ar-EG',{maximumFractionDigits:6})+'</td><td>'+Number(unit.factor_to_base||1).toLocaleString('ar-EG',{maximumFractionDigits:6})+'</td><td>'+Number(unit.base_quantity||0).toLocaleString('ar-EG',{maximumFractionDigits:6})+'</td></tr>').join('');
2269:  const editable=session?.status==='active'&&member?.status==='active'&&deviceReady&&!localPaused&&!!row.location_id,place=myLogLocationPath(row.location_id),total=Number(row.counted_qty||0),base=String(row.base_unit||item.base_unit||'');
2270:  const precision=counterProductDecimalPrecision(item),step=precision===0?'1':String(1/Math.pow(10,precision));
2271:  box.innerHTML='<div class="my-log-detail-product"><img src="'+esc(myLogImageUrls[item.id]||PRODUCT_IMAGE_FALLBACK)+'" alt="'+esc(item.name||'صورة الصنف')+'"><div><strong>'+esc(item.name||item.sku||'صنف')+'</strong><small>الباركود: '+esc(item.barcode||'—')+'</small><small>الوحدة الأساسية: '+esc(base||'—')+'</small><small>الموقع: '+esc(place.siteLabel)+'</small><small>الرف: '+esc(place.shelfLabel)+'</small></div></div>'+
2272:  '<table class="my-log-unit-table"><thead><tr><th>الوحدة / الحدث</th><th>الكمية</th><th>المعامل</th><th>الإجمالي بالأساس</th></tr></thead><tbody>'+(tbody||'<tr><td colspan="4">لا توجد تفاصيل وحدات.</td></tr>')+'</tbody></table>'+
2273:  '<div class="my-log-readonly">الإجمالي النهائي: <b>'+total.toLocaleString('ar-EG',{maximumFractionDigits:6})+' '+esc(base)+'</b></div>'+
2274:  (editable?'<div class="my-log-action-grid">'+
2275:  '<div class="my-log-action"><label for="myLogBulkQuantity">استبدال الإجمالي (Bulk)</label><input id="myLogBulkQuantity" type="number" min="0" max="999999999" step="'+step+'" value="'+esc(String(total))+'"><button type="button" class="soft" data-mylog-action="bulk">تطبيق</button></div>'+
2276:  '<div class="my-log-action"><label for="myLogPieceQuantity">إضافة بالقطعة ('+esc(base)+')</label><input id="myLogPieceQuantity" type="number" min="'+step+'" max="999999999" step="'+step+'" value="1"><button type="button" class="soft" data-mylog-action="piece">إضافة</button></div>'+
2277:  '<div class="my-log-action"><label for="myLogExtraUnit">إضافة وحدة مسجلة</label><select id="myLogExtraUnit">'+(alternates.length?alternates.map(unit=>'<option value="'+esc(unit.name)+'">'+esc(unit.name)+' × '+Number(unit.factor_to_base).toLocaleString('ar-EG',{maximumFractionDigits:6})+'</option>').join(''):'<option value="">لا توجد وحدات مسجلة</option>')+'</select><input id="myLogExtraQuantity" type="number" min="'+step+'" max="999999999" step="'+step+'" value="1"><button type="button" class="soft" data-mylog-action="unit" '+(!alternates.length?'disabled':'')+'>إضافة</button></div>'+
2278:  '<div class="my-log-action"><label>حذف البطاقة</label><small class="muted">سيُسجل تصحيح إلى صفر، دون حذف الأحداث السابقة.</small><button type="button" class="danger" data-mylog-action="delete">حذف البطاقة</button></div></div>':
2279:  '<div class="my-log-readonly">السجل للقراءة فقط في هذه الحالة أو لأن الموقع غير محدد.</div>');
2280: }
2281: function buildMyLogCorrectionQueueEvent(data){
2282:  const actions={BULK_EDIT:'bulk_replace',ADD_PIECE:'add_piece',ADD_UNIT:'add_unit',DELETE_CARD:'delete_card'},action=actions[data.reason];
2283:  if(!action)throw new Error('INVALID_MY_LOG_CORRECTION_REASON');
2284:  const addition=action==='add_piece'||action==='add_unit',targetAction=!addition;
2285:  const delta=Number(data.quantityDelta),target=Number(data.targetQuantity),inputQuantity=Number(data.inputQuantity);
2286:  const baseUnit=String(data.baseUnit||'').trim(),inputUnit=String(data.inputUnit||'').trim();
2287:  if(!Number.isFinite(delta))throw new Error('INVALID_MY_LOG_CORRECTION_DELTA');
2288:  if(!baseUnit)throw new Error('BASE_UNIT_REQUIRED');
2289:  if(targetAction&&(!Number.isFinite(target)||target<0||target>999999999))throw new Error('INVALID_MY_LOG_TARGET');
2290:  if(data.reason==='DELETE_CARD'&&target!==0)throw new Error('DELETE_CARD_TARGET_MUST_BE_ZERO');
2291:  if(addition&&(!Number.isFinite(inputQuantity)||inputQuantity<=0||inputQuantity>999999999||!inputUnit))throw new Error('INVALID_MY_LOG_ADDITION');
2292:  if(data.reason==='ADD_PIECE'&&(inputUnit!==baseUnit||Math.abs(delta-inputQuantity)>1e-7))throw new Error('ADD_PIECE_MUST_USE_BASE_UNIT');
2293:  if(data.reason==='ADD_UNIT'){
2294:   const factor=Number(data.factorToBase);
2295:   if(inputUnit===baseUnit||!Number.isFinite(factor)||factor<=0||Math.abs(delta-inputQuantity*factor)>1e-7)throw new Error('ADD_UNIT_FACTOR_MISMATCH');
2296:  }
2297:  return {client_event_id:data.clientEventId,project_id:data.projectId,member_id:data.memberId,session_id:data.sessionId,product_id:data.productId,location_id:data.locationId,device_id:data.deviceId,scan_code:data.scanCode||null,created_at:data.createdAt,entry_kind:'correction',correction_action:action,correction_target_quantity:targetAction?target:null,correction_input_quantity:addition?inputQuantity:null,correction_input_unit:addition?inputUnit:null,quantity:addition?inputQuantity:delta,unit:addition?inputUnit:baseUnit,note:'CountFlow My Log correction: '+data.reason};
2298: }
2299: async function createCorrectionEvent(productId,locationId,shelfId,quantityDelta,reason,details={}){
2300:  if(!myLogSelected||myLogSelected.item.id!==productId||myLogSelected.row.location_id!==locationId)throw new Error('MY_LOG_CARD_CONTEXT_CHANGED');
2301:  if(!locationId||String(shelfId)!==String(locationId))throw new Error('MY_LOG_SHELF_LOCATION_MISMATCH');
2302:  if(!project||!session||session.status!=='active'||!member||member.status!=='active'||!deviceId||!deviceReady||localPaused)throw new Error('COUNTER_CORRECTION_NOT_ALLOWED');
2303:  const item=myLogSelected.item,row=myLogSelected.row,baseUnit=String(item.base_unit||'').trim();
2304:  if(!baseUnit)throw new Error('BASE_UNIT_REQUIRED');
2305:  const precision=counterProductDecimalPrecision(item),scale=Math.pow(10,precision),current=Number(row.counted_qty||0),delta=Number(quantityDelta);
2306:  if(!Number.isFinite(delta)||Math.abs(delta*scale-Math.round(delta*scale))>1e-7)throw new Error('QUANTITY_PRECISION_EXCEEDED');
2307:  let factorToBase=1,inputUnit=baseUnit,inputQuantity=null,targetQuantity=null;
2308:  if(reason==='BULK_EDIT'){
2309:   targetQuantity=Number(details.targetQuantity);
2310:   if(!Number.isFinite(targetQuantity)||targetQuantity<0||targetQuantity>999999999||Math.abs((targetQuantity-current)-delta)>1e-7)throw new Error('INVALID_BULK_TARGET');
2311:  }else if(reason==='DELETE_CARD'){targetQuantity=0;if(Math.abs(delta+current)>1e-7)throw new Error('INVALID_DELETE_CARD_DELTA')}
2312:  else if(reason==='ADD_PIECE'){inputQuantity=Number(details.inputQuantity);if(!Number.isFinite(inputQuantity)||inputQuantity<=0||Math.abs(delta-inputQuantity)>1e-7)throw new Error('INVALID_PIECE_QUANTITY')}
2313:  else if(reason==='ADD_UNIT'){
2314:   inputQuantity=Number(details.inputQuantity);inputUnit=String(details.inputUnit||'').trim();
2315:   const registered=counterUnitRows(item).find(unit=>!unit.isBase&&unit.name===inputUnit);
2316:   if(!registered)throw new Error('UNIT_NOT_REGISTERED_FOR_PRODUCT');
2317:   factorToBase=Number(registered.factor_to_base);
2318:   if(!Number.isFinite(inputQuantity)||inputQuantity<=0||!Number.isFinite(factorToBase)||factorToBase<=0||Math.abs(delta-inputQuantity*factorToBase)>1e-7)throw new Error('INVALID_REGISTERED_UNIT_QUANTITY');
2319:  }else throw new Error('INVALID_MY_LOG_CORRECTION_REASON');
2320:  if(inputQuantity!==null&&Math.abs(inputQuantity*scale-Math.round(inputQuantity*scale))>1e-7)throw new Error('QUANTITY_PRECISION_EXCEEDED');
2321:  const event=buildMyLogCorrectionQueueEvent({clientEventId:id(),createdAt:new Date().toISOString(),projectId:project.id,memberId:member.id,sessionId:session.id,deviceId,productId,locationId,quantityDelta:delta,reason,baseUnit,targetQuantity,inputQuantity,inputUnit,factorToBase,scanCode:item.barcode||item.sku||null});
2322:  await queuePut(event);await syncQueue();
2323:  const remaining=(await queueAll()).find(entry=>entry.client_event_id===event.client_event_id);
2324:  if(remaining?.sync_error)throw new Error(remaining.sync_error);
2325:  await queueCount();
2326:  return {synced:!remaining,queued:!!remaining,eventId:event.client_event_id};
2327: }
2328: async function myLogStageAction(action){
2329:  if(!myLogSelected||myLogActionInFlight)return;
2330:  if(session?.status!=='active'||member?.status!=='active'||!deviceReady||localPaused){toast('التعديل يتطلب عملية نشطة وجهازاً معتمداً.',true);return}
2331:  const {row,item}=myLogSelected,productId=item.id,locationId=row.location_id,shelfId=locationId,base=String(item.base_unit||'').trim(),current=Number(row.counted_qty||0);
2332:  if(!base||!Number.isFinite(current)||current<0){toast('بيانات الوحدة أو الإجمالي غير صالحة.',true);return}
2333:  const precision=counterProductDecimalPrecision(item),scale=Math.pow(10,precision),validPrecision=value=>Number.isFinite(value)&&Math.abs(value*scale-Math.round(value*scale))<=1e-7;
2334:  let reason='',delta=0,details={};
2335:  if(action==='bulk'){
2336:   const target=Number($('myLogBulkQuantity').value);
2337:   if(!Number.isFinite(target)||target<0||target>999999999||!validPrecision(target)){toast('أدخل إجمالياً صحيحاً ضمن دقة الصنف.',true);return}
2338:   delta=target-current;if(Math.abs(delta)<1e-9){toast('الإجمالي لم يتغير؛ لم يتم إنشاء حدث تصحيح.');return}
2339:   reason='BULK_EDIT';details={targetQuantity:target};
2340:  }else if(action==='piece'){
2341:   const quantity=Number($('myLogPieceQuantity').value);
2342:   if(!Number.isFinite(quantity)||quantity<=0||quantity>999999999||!validPrecision(quantity)){toast('أدخل كمية إضافة صحيحة بالوحدة الأساسية.',true);return}
2343:   reason='ADD_PIECE';delta=quantity;details={inputQuantity:quantity,inputUnit:base};
2344:  }else if(action==='unit'){
2345:   const quantity=Number($('myLogExtraQuantity').value),unitName=$('myLogExtraUnit').value,registered=counterUnitRows(item).find(unit=>!unit.isBase&&unit.name===unitName);
2346:   if(!registered){toast('اختر وحدة بديلة مسجلة لهذا الصنف.',true);return}
2347:   const factor=Number(registered.factor_to_base);
2348:   if(!Number.isFinite(quantity)||quantity<=0||quantity>999999999||!validPrecision(quantity)||!Number.isFinite(factor)||factor<=0){toast('أدخل كمية صحيحة بالوحدة المسجلة.',true);return}
2349:   reason='ADD_UNIT';delta=quantity*factor;details={inputQuantity:quantity,inputUnit:registered.name,factorToBase:factor};
2350:  }else if(action==='delete'){
2351:   if(!await confirmCounterAction({icon:'warning',title:'حذف البطاقة من سجلك؟',text:'ستبقى كل الأحداث السابقة وسيُسجل تصحيح سالب يعادل الإجمالي الحالي.',confirmButtonText:'تأكيد الحذف',cancelButtonText:'رجوع'}))return;
2352:   reason='DELETE_CARD';delta=-current;details={targetQuantity:0};
2353:  }else return;
2354:  if(!locationId){toast('لا يمكن تصحيح بطاقة دون موقع/رف محدد.',true);return}
2355:  myLogActionInFlight=true;
2356:  const controls=[...$('myLogDetailContent').querySelectorAll('[data-mylog-action]')];controls.forEach(button=>button.disabled=true);$('myLogDetailClose').disabled=true;
2357:  $('myLogDraftStatus').textContent='جارٍ حفظ حدث التصحيح ومزامنته…';
2358:  try{
2359:   const result=await createCorrectionEvent(productId,locationId,shelfId,delta,reason,details);
2360:   closeMyLogDetail(true);await loadMyLog(true);
2361:   toast(result.synced?'تم تطبيق التصحيح وتحديث الإجمالي.':'حُفظ التصحيح على الجهاز؛ سيُحدّث الإجمالي بعد المزامنة.');
2362:  }catch(error){
2363:   $('myLogDraftStatus').textContent='تعذر حفظ التصحيح؛ لم نغلق التفاصيل.';toast(friendlyErrorMessage(error),true);throw error;
2364:  }finally{
2365:   myLogActionInFlight=false;$('myLogDetailClose').disabled=false;
2366:   if(!$('myLogDetailModal').classList.contains('hidden'))$('myLogDetailContent').querySelectorAll('[data-mylog-action]').forEach(button=>button.disabled=false);
2367:  }
2368: }
2369: async function openMyLogDetail(productId,locationId,shelfId){
2370:  const row=myLogRows.find(entry=>entry.product_id===productId&&entry.location_id===locationId),item=myLogProducts[productId];
2371:  if(!row||!item)return;
2372:  myLogSelected={row,item,shelfId:shelfId||locationId};renderMyLogDetail();
2373:  $('myLogDraftStatus').textContent='اختر إجراءً؛ سيُنشأ حدث تصحيح مستقل.';
2374:  $('myLogDetailModal').classList.remove('hidden');$('myLogDetailClose').focus();
2375: }
2376: async function loadHistory(){return loadMyLog(true)}
2377: 
2378: async function handleMemberBroadcast(msg){
2379:  const p=msg.payload||msg,table=p.table||p.data?.table,row=p.record||p.new||p.data?.record||p.old||p.data?.old;
2380:  if(!row)return;
2381:  if((table==='count_sessions'||table==='count_assignments')&&row.project_id===project?.id){
2382:   try{
2383:    const currentId=session?.id||null;
2384:    assignedSessions=await loadAssignedSessionsForCurrentMember();renderOperationSwitcher();
2385:    const current=currentId?assignedSessions.find(item=>item.id===currentId):null;
2386:    if(currentId&&!current){
2387:     await returnToToday('تم تغيير أو سحب إسناد العملية الحالية. راجع قائمة اليوم لاختيار مهمة مسندة أخرى.');
2388:     toast('لم يعد إسناد العملية الحالية نشطاً؛ لم ننتقل إلى عملية أخرى تلقائياً.',true);
2389:    }else if(currentId&&current&&table==='count_sessions'&&row.id===currentId){
2390:     if(current.status==='planned')await returnToToday('أصبحت العملية مجدولة وتنتظر بدء المشرف.');
2391:     else{await persistCounterDraft(localPaused);await activateAssignedSession(current)}
2392:    }else renderTodayView();if(!$('tab-completed').classList.contains('hidden'))await loadCompletedOperations();
2393:   }catch(error){
2394:    console.warn('Counter assignment refresh failed',error);
2395:    if(session)await returnToToday('تعذر التحقق من الإسناد؛ أوقفنا مساحة العمل احتياطياً حتى نجاح التحقق.');
2396:    else renderTodayView('تعذر تحديث قائمة الإسنادات. لم يتم فتح عملية أخرى.');
2397:    toast('تعذر التحقق من إسناداتك. أُوقفت العملية مؤقتاً.',true);
2398:   }
2399:   return;
2400:  }
`````

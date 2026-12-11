# Section 8: My Log Aggregation & Unknown Entry History

**Line Range:** Lines 2101 to 2400 (Total: 300 lines)
**Purpose:** Contains the My Log aggregation model, unit breakdown rendering, regular count cards and unresolved unknown-entry history.
**Contents:**
- Location hierarchy paths used by My Log
- Product hydration and aggregate view model
- Unit breakdown and My Log rendering
- Direct unknown count_entries view and historical pending-intake display

---

## Verbatim Code

```text
2101:  $('cartSavedCount').textContent=Number(counterCartTotal||0).toLocaleString('ar-EG');
2102:  $('cartPendingCount').textContent=String(pending.length);
2103:  $('cartQuantitySummary').textContent=Object.keys(units).length?Object.entries(units).sort(([a],[b])=>a.localeCompare(b)).map(([u,q])=>Number(q).toLocaleString('ar-EG',{maximumFractionDigits:14})+' '+u).join(' · '):'—';
2104:  $('cartTotalsState').textContent=counterCartTotalsError?'تعذر تحديث إجمالي السجلات المثبتة؛ المعروض حالياً يشمل الطابور والمسودة فقط.':counterCartLocalConversionError?'تعذر تحويل عملية محلية أو مسودة إلى وحدة الأساس؛ راجع بيانات وحدة الصنف قبل الاعتماد.':counterCartTotalsLoadedAt?'كل السجلات المثبتة والطابور المحلي والمسودة الحالية معروضة بوحدة الأساس لكل صنف.':'لا توجد إجماليات مثبتة محملة لهذه الجلسة بعد.';
2105:  $('cartRangeLabel').textContent=counterCartTotal?'عرض '+counterCartRows.length+' من '+counterCartTotal+' إدخال':'لا توجد إدخالات بعد';
2106:  $('loadMoreCartBtn').disabled=!counterCartCursor||counterCartRows.length>=counterCartTotal;
2107:  $('loadMoreCartBtn').textContent=counterCartRows.length>=counterCartTotal?'تم تحميل الكل':'تحميل المزيد حسب الموقع';
2108: }
2109: 
2110: async function loadMoreCounterCart(){
2111:  if(!counterCartCursor||counterCartRows.length>=counterCartTotal||!session||!member)return;
2112:  const buttons=[$('loadMoreCartBtn'),$('loadMoreHistoryBtn')].filter(Boolean);
2113:  buttons.forEach(button=>{button.disabled=true;button.textContent='جارٍ التحميل…'});
2114:  const cursor=counterCartCursor;
2115:  const {data,error}=await sb.rpc('count_get_counter_cart_page',{
2116:   p_session_id:session.id,p_device_id:deviceId,p_after_location_order_key:cursor.location_order_key,
2117:   p_after_counted_at:cursor.counted_at,p_after_entry_id:cursor.id,p_limit:40
2118:  });
2119:  if(error){
2120:   console.warn('Counter ordered cart page failed',error);toast('تعذر تحميل المزيد حسب ترتيب الموقع.',true);
2121:   buttons.forEach(button=>{button.disabled=false;button.textContent='إعادة المحاولة'});return;
2122:  }
2123:  const rows=data||[];
2124:  if(!rows.length){counterCartCursor=null;counterCartTotal=counterCartRows.length;return}
2125:  const loaded=new Set(counterCartRows.map(x=>x.id));
2126:  if(rows.some(x=>loaded.has(x.id))){
2127:   toast('توقف تحميل الصفحة لمنع تكرار نتيجة الجرد.',true);
2128:   buttons.forEach(button=>{button.disabled=false;button.textContent='إعادة المحاولة'});return;
2129:  }
2130:  const last=rows[rows.length-1];counterCartRows.push(...rows);counterCartOffset=counterCartRows.length;
2131:  await hydrateCounterCartDetails(rows,false);
2132: }
2133: 
2134: function myLogLocationPath(locationId){
2135:  const byId=new Map((allLocations||[]).map(row=>[row.id,row]));
2136:  const chain=[],visited=new Set();let current=byId.get(locationId);
2137:  while(current&&!visited.has(current.id)&&chain.length<24){
2138:   visited.add(current.id);const rank=Math.trunc(Number(current.sort_order)||0)+2147483648;
2139:   chain.push({id:current.id,parent_id:current.parent_id,location_type:current.location_type,name:current.name||current.code||'موقع',key:String(rank).padStart(10,'0')+':'+String(current.code||'').toLowerCase()+':'+current.id});
2140:   current=byId.get(current.parent_id);
2141:  }
2142:  chain.reverse();
2143:  const siteTypes=new Set(['site','branch','store','warehouse','market','hypermarket']),knownSites=new Set((counterSites||[]).map(row=>row.id));
2144:  let siteIndex=chain.findIndex(row=>knownSites.has(row.id));
2145:  if(siteIndex<0)siteIndex=chain.findIndex(row=>siteTypes.has(String(row.location_type||'').toLowerCase()));
2146:  if(siteIndex<0&&chain.length>1)siteIndex=0;
2147:  const site=siteIndex>=0?chain[siteIndex]:null,shelfNodes=siteIndex>=0?chain.slice(siteIndex+1):chain.slice(-1);
2148:  return {label:chain.map(row=>row.name).join(' / ')||'موقع غير محدد',siteLabel:site?.name||'موقع غير محدد',shelfLabel:shelfNodes.map(row=>row.name).filter(Boolean).join(' / ')||'رف غير محدد'};
2149: }
2150: async function hydrateMyLogProducts(rows){
2151:  const ids=[...new Set((rows||[]).map(row=>row.product_id).filter(Boolean))];
2152:  for(let offset=0;offset<ids.length;offset+=200){const {data,error}=await sb.from('count_products').select('id,project_id,sku,name,barcode,base_unit,units,image_url,catalog_product_id').eq('project_id',project.id).in('id',ids.slice(offset,offset+200));if(error)throw error;for(const item of data||[])myLogProducts[item.id]=item}
2153:  const paths=new Map();
2154:  for(const id of ids){const item=myLogProducts[id];if(!item||Object.prototype.hasOwnProperty.call(myLogImageUrls,id))continue;const ref=String(item.image_url||'').trim();if(!ref){myLogImageUrls[id]='';continue}const ext=safeExternalProductImageUrl(ref);if(ext){myLogImageUrls[id]=ext;continue}if(!isProjectProductImagePath(ref,project?.id,item.catalog_product_id)){myLogImageUrls[id]='';continue}if(!paths.has(ref))paths.set(ref,[]);paths.get(ref).push(id)}
2155:  const all=[...paths.keys()];
2156:  for(let offset=0;offset<all.length;offset+=50){const batch=all.slice(offset,offset+50);try{const {data,error}=await sb.storage.from('counting-product-images').createSignedUrls(batch,3600);if(error)throw error;const map=new Map((data||[]).filter(row=>row?.path).map(row=>[String(row.path),row.signedUrl||row.signedURL||'']));for(const path of batch)for(const id of paths.get(path)||[])myLogImageUrls[id]=map.get(path)||''}catch(error){console.warn('My Log image resolution failed',error);for(const path of batch)for(const id of paths.get(path)||[])myLogImageUrls[id]=''}}
2157: }
2158: function buildMyLogViewModel(rows,productsById,locationRows,siteRows){
2159:  const byId=new Map((locationRows||[]).filter(row=>row?.id).map(row=>[row.id,row]));
2160:  const siteIds=new Set((siteRows||[]).filter(row=>row?.id).map(row=>row.id));
2161:  const siteTypes=new Set(['site','branch','store','warehouse','market','hypermarket']);
2162:  const token=row=>String(Math.trunc(Number(row?.sort_order)||0)+2147483648).padStart(10,'0')+':'+String(row?.code||'').toLowerCase()+':'+String(row?.id||'');
2163:  const describe=locationId=>{
2164:   const chain=[],visited=new Set();let node=byId.get(locationId);
2165:   while(node&&!visited.has(node.id)&&chain.length<24){visited.add(node.id);chain.push({id:node.id,parent_id:node.parent_id,location_type:node.location_type,name:node.name||node.code||'موقع',key:token(node)});node=byId.get(node.parent_id)}
2166:   chain.reverse();
2167:   let siteIndex=chain.findIndex(row=>siteIds.has(row.id));
2168:   if(siteIndex<0)siteIndex=chain.findIndex(row=>siteTypes.has(String(row.location_type||'').toLowerCase()));
2169:   if(siteIndex<0&&chain.length>1)siteIndex=0;
2170:   const site=siteIndex>=0?chain[siteIndex]:null;
2171:   const shelfNodes=siteIndex>=0?chain.slice(siteIndex+1):chain.slice(-1);
2172:   const siteLabel=site?.name||site?.code||'موقع غير محدد';
2173:   const shelfLabel=shelfNodes.map(row=>row.name||row.code).filter(Boolean).join(' / ')||'رف غير محدد';
2174:   return {siteId:site?.id||'__unknown_site__',siteLabel,siteKey:site?chain.slice(0,siteIndex+1).map(row=>row.key).join('/'):'~:'+siteLabel,shelfId:locationId||'__unknown_shelf__',shelfLabel,shelfKey:shelfNodes.map(row=>row.key).join('/')||String(locationId||'~')};
2175:  };
2176:  const siteMap=new Map(),seenCards=new Set();
2177:  for(const row of Array.isArray(rows)?rows:[]){
2178:   if(!row?.product_id)continue;
2179:   const effectiveTotal=Number(row.counted_qty);
2180:   if(row.counted_qty!==null&&row.counted_qty!==undefined&&Number.isFinite(effectiveTotal)&&effectiveTotal<=0)continue;
2181:   const place=describe(row.location_id),siteKey=place.siteId+'|'+place.siteKey;
2182:   let site=siteMap.get(siteKey);
2183:   if(!site){site={siteId:place.siteId,siteLabel:place.siteLabel,key:place.siteKey,shelves:[],shelfMap:new Map()};siteMap.set(siteKey,site)}
2184:   let shelf=site.shelfMap.get(place.shelfId);
2185:   if(!shelf){shelf={shelfId:place.shelfId,shelfLabel:place.shelfLabel,key:place.shelfKey,cards:[]};site.shelfMap.set(place.shelfId,shelf);site.shelves.push(shelf)}
2186:   const cardKey=String(row.product_id)+'|'+String(row.location_id||'');
2187:   if(seenCards.has(cardKey))continue;
2188:   seenCards.add(cardKey);
2189:   const item=(productsById||{})[row.product_id]||{};
2190:   shelf.cards.push({row,item,place,name:item.name||item.sku||'صنف بدون اسم'});
2191:  }
2192:  const collate=(a,b)=>a.key.localeCompare(b.key)||String(a.siteLabel||a.shelfLabel||'').localeCompare(String(b.siteLabel||b.shelfLabel||''),'ar');
2193:  const groups=[...siteMap.values()].sort(collate);
2194:  for(const site of groups){site.shelves.sort(collate);for(const shelf of site.shelves)shelf.cards.sort((a,b)=>String(a.name||'').localeCompare(String(b.name||''),'ar')||String(a.row.product_id).localeCompare(String(b.row.product_id)))}
2195:  return groups;
2196: }
2197: function myLogUnitBreakdownText(row){
2198:  let units=row?.unit_breakdown||[];if(typeof units==='string'){try{units=JSON.parse(units)}catch(_){units=[]}}if(!Array.isArray(units))units=[];
2199:  return units.map(unit=>{
2200:   const quantity=Number(unit?.quantity||0),factor=Number(unit?.factor_to_base||1),baseQuantity=Number(unit?.base_quantity||0);
2201:   if(!Number.isFinite(quantity)||!Number.isFinite(baseQuantity))return '';
2202:   return quantity.toLocaleString('ar-EG',{maximumFractionDigits:6})+' '+String(unit?.unit||'وحدة')+' × '+(Number.isFinite(factor)?factor:1).toLocaleString('ar-EG',{maximumFractionDigits:6})+' = '+baseQuantity.toLocaleString('ar-EG',{maximumFractionDigits:6})+' '+String(row?.base_unit||'وحدة')+(unit?.entry_kind==='correction'?' · تصحيح':'');
2203:  }).filter(Boolean).join(' + ')||'لا يوجد تفصيل وحدات';
2204: }
2205: function renderMyLog(){
2206:  const box=$('myLogCards');if(!box)return;if(!session||!member){box.innerHTML='<div class="my-log-empty">افتح عملية جرد مسندة إليك لعرض سجلك.</div>';return}
2207:  const groups=buildMyLogViewModel(myLogRows,myLogProducts,allLocations,counterSites);
2208:  const duplicateProductCounts=new Map();for(const site of groups)for(const shelf of site.shelves)for(const card of shelf.cards){const productId=String(card.row.product_id);duplicateProductCounts.set(productId,(duplicateProductCounts.get(productId)||0)+1)}
2209:  box.innerHTML=groups.length?groups.map(site=>'<section class="my-log-group" data-site-id="'+esc(site.siteId)+'"><div class="my-log-group-head"><span>الموقع: '+esc(site.siteLabel)+'</span><small>'+site.shelves.length.toLocaleString('ar-EG')+' رفوف · '+site.shelves.reduce((sum,shelf)=>sum+shelf.cards.length,0).toLocaleString('ar-EG')+' صنف</small></div>'+site.shelves.map(shelf=>'<section class="my-log-shelf-group" data-shelf-id="'+esc(shelf.shelfId)+'"><div class="my-log-shelf-head"><span>الرف: '+esc(shelf.shelfLabel)+'</span><small>'+shelf.cards.length.toLocaleString('ar-EG')+' صنف</small></div><div class="my-log-cards">'+shelf.cards.map(card=>{
2210:   const {row,item,place}=card,duplicate=(duplicateProductCounts.get(String(row.product_id))||0)>1,total=Number(row.counted_qty||0),base=String(row.base_unit||item.base_unit||'وحدة'),image=myLogImageUrls[item.id]||PRODUCT_IMAGE_FALLBACK,summary=myLogUnitBreakdownText({...row,base_unit:base});
2211:   return '<button type="button" class="my-log-card'+(duplicate?' duplicate-card':'')+'" data-mylog-product="'+esc(row.product_id)+'" data-mylog-location="'+esc(row.location_id)+'" data-product-id="'+esc(row.product_id)+'" data-location-id="'+esc(row.location_id)+'" data-shelf-id="'+esc(place.shelfId)+'"><img src="'+esc(image)+'" alt="'+esc(card.name)+'" loading="lazy"><span class="my-log-card-main"><strong>'+esc(card.name)+(duplicate?'<span class="my-log-warning" role="img" aria-label="الصنف موجود في أكثر من موقع أو رف" title="الصنف موجود في أكثر من موقع أو رف">⚠️</span>':'')+'</strong><small>'+esc(item.barcode||'بدون باركود')+'</small><small class="my-log-card-location">الموقع: '+esc(place.siteLabel)+' · الرف: '+esc(place.shelfLabel)+'</small><span class="my-log-card-total">'+(Number.isFinite(total)?total.toLocaleString('ar-EG',{maximumFractionDigits:6}):'—')+' '+esc(base)+'</span><small class="my-log-card-breakdown">التفصيل: '+esc(summary)+'</small></span></button>';
2212:  }).join('')+'</div></section>').join('')+'</section>').join(''):'<div class="my-log-empty">لا توجد نتائج جرد محفوظة لهذه العملية بعد.</div>';
2213: }
2214: async function renderMyLogPending(){
2215:  const box=$('myLogPendingSummary');if(!box)return;
2216:  if(!session||!member||!project){box.innerHTML='';return}
2217:  const parts=[];
2218:  try{
2219:   const all=await queueAll();
2220:   const local=all.filter(row=>row.session_id===session.id&&row.member_id===member.id&&row.project_id===project.id&&row.device_id===deviceId&&!row.sync_error);
2221:   if(local.length)parts.push('<div class="my-log-pending" role="status">'+local.length.toLocaleString('ar-EG')+' عملية محلية تنتظر المزامنة ولا تدخل في الإجمالي المثبت.</div>');
2222:  }catch(error){console.warn('My Log pending queue read failed',error)}
2223:  try{
2224:   const {data,error}=await sb.from('count_pending_intakes')
2225:    .select('id,scan_kind,scan_code,site_location_id,site_intake_id,shelf_location_id,shelf_intake_id,quantity,unit,counted_at,created_at')
2226:    .eq('project_id',project.id).eq('session_id',session.id).eq('member_id',member.id)
2227:    .order('created_at',{ascending:false}).limit(200);
2228:   if(error)throw error;
2229:   const rows=data||[],ids=rows.map(row=>row.id);let resolutions=[];
2230:   if(ids.length){
2231:    const result=await sb.from('count_pending_intake_resolutions')
2232:     .select('intake_id,resolved_location_id,resolved_product_id,count_entry_id,approved_unit,resolved_at')
2233:     .in('intake_id',ids);
2234:    if(result.error)throw result.error;resolutions=result.data||[];
2235:   }
2236:   const resolutionMap=new Map(resolutions.map(row=>[row.intake_id,row]));
2237:   const duplicateCounts=new Map();
2238:   for(const row of rows){
2239:    const key=[row.scan_kind,String(row.scan_code||'').trim().toLocaleLowerCase(),row.site_location_id||row.site_intake_id||'',row.shelf_location_id||row.shelf_intake_id||''].join('|');
2240:    duplicateCounts.set(key,(duplicateCounts.get(key)||0)+1);
2241:   }
2242:   const unresolved=rows.filter(row=>!resolutionMap.has(row.id)).length;
2243:   if(rows.length){
2244:    const cards=rows.map(row=>{
2245:     const resolution=resolutionMap.get(row.id),resolved=!!resolution;
2246:     const key=[row.scan_kind,String(row.scan_code||'').trim().toLocaleLowerCase(),row.site_location_id||row.site_intake_id||'',row.shelf_location_id||row.shelf_intake_id||''].join('|');
2247:     const duplicate=duplicateCounts.get(key)>1?'<span class="my-log-warning" title="مسح مكرر"><i class="fa-solid fa-copy" aria-hidden="true"></i> مكرر ×'+duplicateCounts.get(key)+'</span>':'';
2248:     const kind=row.scan_kind==='site'?'فرع / موقع':row.scan_kind==='shelf'?'رف': 'صنف';
2249:     const siteLocationId=row.site_location_id||resolutionMap.get(row.site_intake_id)?.resolved_location_id||(row.scan_kind==='site'?resolution?.resolved_location_id:null);
2250:     const shelfLocationId=row.shelf_location_id||resolutionMap.get(row.shelf_intake_id)?.resolved_location_id||(row.scan_kind==='shelf'?resolution?.resolved_location_id:null);
2251:     const site=counterSites.find(item=>item.id===siteLocationId)?.name||allLocations.find(item=>item.id===siteLocationId)?.name||rows.find(item=>item.id===row.site_intake_id)?.scan_code||'غير مكتمل';
2252:     const shelf=allLocations.find(item=>item.id===shelfLocationId)?.name||rows.find(item=>item.id===row.shelf_intake_id)?.scan_code||(row.scan_kind==='site'?'—':'غير مكتمل');
2253:     const quantity=row.quantity===null||row.quantity===undefined?'—':Number(row.quantity).toLocaleString('ar-EG',{maximumFractionDigits:6});
2254:     const stamp=row.counted_at||row.created_at;
2255:     const time=stamp?new Date(stamp).toLocaleString('ar-EG'):'—';
2256:     const status=resolved?(resolution.count_entry_id?'تم الاعتماد وإضافة الكمية لسجل الجرد':'تم ربط الكيان'):'بانتظار المراجعة والاعتماد';
2257:     const approved=resolved&&resolution.approved_unit?' · وحدة الاعتماد: '+esc(resolution.approved_unit):'';
2258:     return '<article class="my-log-unknown-row '+(resolved?'is-resolved':'')+'"><div style="display:flex;align-items:center;justify-content:space-between;gap:6px;flex-wrap:wrap"><b>⚠️ '+esc(kind)+' غير معروف وقت المسح</b><span>'+duplicate+' <span class="my-log-unknown-state">'+esc(status)+'</span></span></div><div class="my-log-unknown-code">'+esc(row.scan_code||'—')+'</div><div class="my-log-unknown-meta"><span>الكمية: '+esc(quantity)+'</span><span>الوحدة الميدانية: '+esc(row.unit||'—')+'</span><span>الموقع: '+esc(site)+'</span><span>الرف: '+esc(shelf)+'</span><span>'+esc(time)+'</span>'+approved+'</div></article>';
2259:    }).join('');
2260:    parts.push('<section class="my-log-unknown-list" aria-label="سجلات الاستكمال الميداني"><div class="row"><b class="grow">سجلات المجهول التي أرسلتها</b><span class="pill">'+unresolved.toLocaleString('ar-EG')+' معلّق</span></div>'+cards+'<small class="muted">هذه السجلات محفوظة للمراجعة؛ لا تُضاف إلى إجمالي الجرد المعتمد إلا بعد استكمالها واعتمادها.</small></section>');
2261:   }
2262:  }catch(error){console.warn('My Log server pending intake read failed',error);parts.push('<div class="my-log-pending" role="status">تعذر تحديث حالة سجلات الاستكمال الميداني؛ السجلات المحلية محفوظة ويمكن إعادة المحاولة من زر التحديث.</div>')}
2263:  box.innerHTML=parts.join('');
2264: }
2265: async function loadMyLog(force=false){
2266:  const box=$('myLogCards');if(!box)return;if(!session||!member||!deviceId){myLogRows=[];myLogLoadedFor=null;renderMyLog();return}
2267:  const key=[project.id,session.id,member.id,deviceId].join(':');if(myLogLoadedFor===key&&!force){renderMyLog();await renderMyLogPending();return}
2268:  box.innerHTML='<div class="my-log-empty">جارٍ تحميل سجلك…</div>';
2269:  // Member-scoped effective aggregate: the session-wide RPC includes other counters and is not a personal log.
2270:  const {data,error}=await sb.rpc('count_get_counter_my_log',{p_session_id:session.id,p_device_id:deviceId});
2271:  if(error){console.warn('count_get_counter_my_log failed',error);box.innerHTML='<div class="my-log-empty">تعذر تحميل السجل المجمّع. لم يتم عرض الإدخالات الفردية بديلاً عنه.</div>';toast('تعذر تحديث سجلك. تحقق من الاتصال.',true);await renderMyLogPending();return}
2272:  myLogRows=Array.isArray(data)?data:[];myLogLoadedFor=key;await hydrateMyLogProducts(myLogRows);renderMyLog();await renderMyLogPending();
2273: }
2274: function closeMyLogDetail(force=false){
2275:  if(myLogActionInFlight&&!force)return;
2276:  $('myLogDetailModal').classList.add('hidden');myLogSelected=null;
2277:  $('myLogDraftStatus').textContent='لا توجد تعديلات معلقة.';
2278: }
2279: function renderMyLogDetail(){
2280:  if(!myLogSelected)return;
2281:  const {row,item}=myLogSelected,box=$('myLogDetailContent'),alternates=counterUnitRows(item).filter(unit=>!unit.isBase);
2282:  let rows=row.unit_breakdown||[];
2283:  if(typeof rows==='string'){try{rows=JSON.parse(rows)}catch(_){rows=[]}}
2284:  if(!Array.isArray(rows))rows=[];
2285:  const tbody=rows.map(unit=>'<tr><td>'+esc(unit.unit||'وحدة')+(unit.entry_kind==='correction'?' · تصحيح '+esc(unit.correction_action||''):'')+'</td><td>'+Number(unit.quantity||0).toLocaleString('ar-EG',{maximumFractionDigits:6})+'</td><td>'+Number(unit.factor_to_base||1).toLocaleString('ar-EG',{maximumFractionDigits:6})+'</td><td>'+Number(unit.base_quantity||0).toLocaleString('ar-EG',{maximumFractionDigits:6})+'</td></tr>').join('');
2286:  const editable=session?.status==='active'&&member?.status==='active'&&deviceReady&&!localPaused&&!!row.location_id,place=myLogLocationPath(row.location_id),total=Number(row.counted_qty||0),base=String(row.base_unit||item.base_unit||'');
2287:  const precision=counterProductDecimalPrecision(item),step=precision===0?'1':String(1/Math.pow(10,precision));
2288:  box.innerHTML='<div class="my-log-detail-product"><img src="'+esc(myLogImageUrls[item.id]||PRODUCT_IMAGE_FALLBACK)+'" alt="'+esc(item.name||'صورة الصنف')+'"><div><strong>'+esc(item.name||item.sku||'صنف')+'</strong><small>الباركود: '+esc(item.barcode||'—')+'</small><small>الوحدة الأساسية: '+esc(base||'—')+'</small><small>الموقع: '+esc(place.siteLabel)+'</small><small>الرف: '+esc(place.shelfLabel)+'</small></div></div>'+
2289:  '<table class="my-log-unit-table"><thead><tr><th>الوحدة / الحدث</th><th>الكمية</th><th>المعامل</th><th>الإجمالي بالأساس</th></tr></thead><tbody>'+(tbody||'<tr><td colspan="4">لا توجد تفاصيل وحدات.</td></tr>')+'</tbody></table>'+
2290:  '<div class="my-log-readonly">الإجمالي النهائي: <b>'+total.toLocaleString('ar-EG',{maximumFractionDigits:6})+' '+esc(base)+'</b></div>'+
2291:  (editable?'<div class="my-log-action-grid">'+
2292:  '<div class="my-log-action"><label for="myLogBulkQuantity">استبدال الإجمالي (Bulk)</label><input id="myLogBulkQuantity" type="number" min="0" max="999999999" step="'+step+'" value="'+esc(String(total))+'"><button type="button" class="soft" data-mylog-action="bulk">تطبيق</button></div>'+
2293:  '<div class="my-log-action"><label for="myLogPieceQuantity">إضافة بالقطعة ('+esc(base)+')</label><input id="myLogPieceQuantity" type="number" min="'+step+'" max="999999999" step="'+step+'" value="1"><button type="button" class="soft" data-mylog-action="piece">إضافة</button></div>'+
2294:  '<div class="my-log-action"><label for="myLogExtraUnit">إضافة وحدة مسجلة</label><select id="myLogExtraUnit">'+(alternates.length?alternates.map(unit=>'<option value="'+esc(unit.name)+'">'+esc(unit.name)+' × '+Number(unit.factor_to_base).toLocaleString('ar-EG',{maximumFractionDigits:6})+'</option>').join(''):'<option value="">لا توجد وحدات مسجلة</option>')+'</select><input id="myLogExtraQuantity" type="number" min="'+step+'" max="999999999" step="'+step+'" value="1"><button type="button" class="soft" data-mylog-action="unit" '+(!alternates.length?'disabled':'')+'>إضافة</button></div>'+
2295:  '<div class="my-log-action"><label>حذف البطاقة</label><small class="muted">سيُسجل تصحيح إلى صفر، دون حذف الأحداث السابقة.</small><button type="button" class="danger" data-mylog-action="delete">حذف البطاقة</button></div></div>':
2296:  '<div class="my-log-readonly">السجل للقراءة فقط في هذه الحالة أو لأن الموقع غير محدد.</div>');
2297: }
2298: function buildMyLogCorrectionQueueEvent(data){
2299:  const actions={BULK_EDIT:'bulk_replace',ADD_PIECE:'add_piece',ADD_UNIT:'add_unit',DELETE_CARD:'delete_card'},action=actions[data.reason];
2300:  if(!action)throw new Error('INVALID_MY_LOG_CORRECTION_REASON');
2301:  const addition=action==='add_piece'||action==='add_unit',targetAction=!addition;
2302:  const delta=Number(data.quantityDelta),target=Number(data.targetQuantity),inputQuantity=Number(data.inputQuantity);
2303:  const baseUnit=String(data.baseUnit||'').trim(),inputUnit=String(data.inputUnit||'').trim();
2304:  if(!Number.isFinite(delta))throw new Error('INVALID_MY_LOG_CORRECTION_DELTA');
2305:  if(!baseUnit)throw new Error('BASE_UNIT_REQUIRED');
2306:  if(targetAction&&(!Number.isFinite(target)||target<0||target>999999999))throw new Error('INVALID_MY_LOG_TARGET');
2307:  if(data.reason==='DELETE_CARD'&&target!==0)throw new Error('DELETE_CARD_TARGET_MUST_BE_ZERO');
2308:  if(addition&&(!Number.isFinite(inputQuantity)||inputQuantity<=0||inputQuantity>999999999||!inputUnit))throw new Error('INVALID_MY_LOG_ADDITION');
2309:  if(data.reason==='ADD_PIECE'&&(inputUnit!==baseUnit||Math.abs(delta-inputQuantity)>1e-7))throw new Error('ADD_PIECE_MUST_USE_BASE_UNIT');
2310:  if(data.reason==='ADD_UNIT'){
2311:   const factor=Number(data.factorToBase);
2312:   if(inputUnit===baseUnit||!Number.isFinite(factor)||factor<=0||Math.abs(delta-inputQuantity*factor)>1e-7)throw new Error('ADD_UNIT_FACTOR_MISMATCH');
2313:  }
2314:  return {client_event_id:data.clientEventId,project_id:data.projectId,member_id:data.memberId,session_id:data.sessionId,product_id:data.productId,location_id:data.locationId,device_id:data.deviceId,scan_code:data.scanCode||null,created_at:data.createdAt,entry_kind:'correction',correction_action:action,correction_target_quantity:targetAction?target:null,correction_input_quantity:addition?inputQuantity:null,correction_input_unit:addition?inputUnit:null,quantity:addition?inputQuantity:delta,unit:addition?inputUnit:baseUnit,note:'CountFlow My Log correction: '+data.reason};
2315: }
2316: async function createCorrectionEvent(productId,locationId,shelfId,quantityDelta,reason,details={}){
2317:  if(!myLogSelected||myLogSelected.item.id!==productId||myLogSelected.row.location_id!==locationId)throw new Error('MY_LOG_CARD_CONTEXT_CHANGED');
2318:  if(!locationId||String(shelfId)!==String(locationId))throw new Error('MY_LOG_SHELF_LOCATION_MISMATCH');
2319:  if(!project||!session||session.status!=='active'||!member||member.status!=='active'||!deviceId||!deviceReady||localPaused)throw new Error('COUNTER_CORRECTION_NOT_ALLOWED');
2320:  const item=myLogSelected.item,row=myLogSelected.row,baseUnit=String(item.base_unit||'').trim();
2321:  if(!baseUnit)throw new Error('BASE_UNIT_REQUIRED');
2322:  const precision=counterProductDecimalPrecision(item),scale=Math.pow(10,precision),current=Number(row.counted_qty||0),delta=Number(quantityDelta);
2323:  if(!Number.isFinite(delta)||Math.abs(delta*scale-Math.round(delta*scale))>1e-7)throw new Error('QUANTITY_PRECISION_EXCEEDED');
2324:  let factorToBase=1,inputUnit=baseUnit,inputQuantity=null,targetQuantity=null;
2325:  if(reason==='BULK_EDIT'){
2326:   targetQuantity=Number(details.targetQuantity);
2327:   if(!Number.isFinite(targetQuantity)||targetQuantity<0||targetQuantity>999999999||Math.abs((targetQuantity-current)-delta)>1e-7)throw new Error('INVALID_BULK_TARGET');
2328:  }else if(reason==='DELETE_CARD'){targetQuantity=0;if(Math.abs(delta+current)>1e-7)throw new Error('INVALID_DELETE_CARD_DELTA')}
2329:  else if(reason==='ADD_PIECE'){inputQuantity=Number(details.inputQuantity);if(!Number.isFinite(inputQuantity)||inputQuantity<=0||Math.abs(delta-inputQuantity)>1e-7)throw new Error('INVALID_PIECE_QUANTITY')}
2330:  else if(reason==='ADD_UNIT'){
2331:   inputQuantity=Number(details.inputQuantity);inputUnit=String(details.inputUnit||'').trim();
2332:   const registered=counterUnitRows(item).find(unit=>!unit.isBase&&unit.name===inputUnit);
2333:   if(!registered)throw new Error('UNIT_NOT_REGISTERED_FOR_PRODUCT');
2334:   factorToBase=Number(registered.factor_to_base);
2335:   if(!Number.isFinite(inputQuantity)||inputQuantity<=0||!Number.isFinite(factorToBase)||factorToBase<=0||Math.abs(delta-inputQuantity*factorToBase)>1e-7)throw new Error('INVALID_REGISTERED_UNIT_QUANTITY');
2336:  }else throw new Error('INVALID_MY_LOG_CORRECTION_REASON');
2337:  if(inputQuantity!==null&&Math.abs(inputQuantity*scale-Math.round(inputQuantity*scale))>1e-7)throw new Error('QUANTITY_PRECISION_EXCEEDED');
2338:  const event=buildMyLogCorrectionQueueEvent({clientEventId:id(),createdAt:new Date().toISOString(),projectId:project.id,memberId:member.id,sessionId:session.id,deviceId,productId,locationId,quantityDelta:delta,reason,baseUnit,targetQuantity,inputQuantity,inputUnit,factorToBase,scanCode:item.barcode||item.sku||null});
2339:  await queuePut(event);await syncQueue();
2340:  const remaining=(await queueAll()).find(entry=>entry.client_event_id===event.client_event_id);
2341:  if(remaining?.sync_error)throw new Error(remaining.sync_error);
2342:  await queueCount();
2343:  return {synced:!remaining,queued:!!remaining,eventId:event.client_event_id};
2344: }
2345: async function myLogStageAction(action){
2346:  if(!myLogSelected||myLogActionInFlight)return;
2347:  if(session?.status!=='active'||member?.status!=='active'||!deviceReady||localPaused){toast('التعديل يتطلب عملية نشطة وجهازاً معتمداً.',true);return}
2348:  const {row,item}=myLogSelected,productId=item.id,locationId=row.location_id,shelfId=locationId,base=String(item.base_unit||'').trim(),current=Number(row.counted_qty||0);
2349:  if(!base||!Number.isFinite(current)||current<0){toast('بيانات الوحدة أو الإجمالي غير صالحة.',true);return}
2350:  const precision=counterProductDecimalPrecision(item),scale=Math.pow(10,precision),validPrecision=value=>Number.isFinite(value)&&Math.abs(value*scale-Math.round(value*scale))<=1e-7;
2351:  let reason='',delta=0,details={};
2352:  if(action==='bulk'){
2353:   const target=Number($('myLogBulkQuantity').value);
2354:   if(!Number.isFinite(target)||target<0||target>999999999||!validPrecision(target)){toast('أدخل إجمالياً صحيحاً ضمن دقة الصنف.',true);return}
2355:   delta=target-current;if(Math.abs(delta)<1e-9){toast('الإجمالي لم يتغير؛ لم يتم إنشاء حدث تصحيح.');return}
2356:   reason='BULK_EDIT';details={targetQuantity:target};
2357:  }else if(action==='piece'){
2358:   const quantity=Number($('myLogPieceQuantity').value);
2359:   if(!Number.isFinite(quantity)||quantity<=0||quantity>999999999||!validPrecision(quantity)){toast('أدخل كمية إضافة صحيحة بالوحدة الأساسية.',true);return}
2360:   reason='ADD_PIECE';delta=quantity;details={inputQuantity:quantity,inputUnit:base};
2361:  }else if(action==='unit'){
2362:   const quantity=Number($('myLogExtraQuantity').value),unitName=$('myLogExtraUnit').value,registered=counterUnitRows(item).find(unit=>!unit.isBase&&unit.name===unitName);
2363:   if(!registered){toast('اختر وحدة بديلة مسجلة لهذا الصنف.',true);return}
2364:   const factor=Number(registered.factor_to_base);
2365:   if(!Number.isFinite(quantity)||quantity<=0||quantity>999999999||!validPrecision(quantity)||!Number.isFinite(factor)||factor<=0){toast('أدخل كمية صحيحة بالوحدة المسجلة.',true);return}
2366:   reason='ADD_UNIT';delta=quantity*factor;details={inputQuantity:quantity,inputUnit:registered.name,factorToBase:factor};
2367:  }else if(action==='delete'){
2368:   if(!await confirmCounterAction({icon:'warning',title:'حذف البطاقة من سجلك؟',text:'ستبقى كل الأحداث السابقة وسيُسجل تصحيح سالب يعادل الإجمالي الحالي.',confirmButtonText:'تأكيد الحذف',cancelButtonText:'رجوع'}))return;
2369:   reason='DELETE_CARD';delta=-current;details={targetQuantity:0};
2370:  }else return;
2371:  if(!locationId){toast('لا يمكن تصحيح بطاقة دون موقع/رف محدد.',true);return}
2372:  myLogActionInFlight=true;
2373:  const controls=[...$('myLogDetailContent').querySelectorAll('[data-mylog-action]')];controls.forEach(button=>button.disabled=true);$('myLogDetailClose').disabled=true;
2374:  $('myLogDraftStatus').textContent='جارٍ حفظ حدث التصحيح ومزامنته…';
2375:  try{
2376:   const result=await createCorrectionEvent(productId,locationId,shelfId,delta,reason,details);
2377:   closeMyLogDetail(true);await loadMyLog(true);
2378:   toast(result.synced?'تم تطبيق التصحيح وتحديث الإجمالي.':'حُفظ التصحيح على الجهاز؛ سيُحدّث الإجمالي بعد المزامنة.');
2379:  }catch(error){
2380:   $('myLogDraftStatus').textContent='تعذر حفظ التصحيح؛ لم نغلق التفاصيل.';toast(friendlyErrorMessage(error),true);throw error;
2381:  }finally{
2382:   myLogActionInFlight=false;$('myLogDetailClose').disabled=false;
2383:   if(!$('myLogDetailModal').classList.contains('hidden'))$('myLogDetailContent').querySelectorAll('[data-mylog-action]').forEach(button=>button.disabled=false);
2384:  }
2385: }
2386: async function openMyLogDetail(productId,locationId,shelfId){
2387:  const row=myLogRows.find(entry=>entry.product_id===productId&&entry.location_id===locationId),item=myLogProducts[productId];
2388:  if(!row||!item)return;
2389:  myLogSelected={row,item,shelfId:shelfId||locationId};renderMyLogDetail();
2390:  $('myLogDraftStatus').textContent='اختر إجراءً؛ سيُنشأ حدث تصحيح مستقل.';
2391:  $('myLogDetailModal').classList.remove('hidden');$('myLogDetailClose').focus();
2392: }
2393: async function loadHistory(){return loadMyLog(true)}
2394: 
2395: async function handleMemberBroadcast(msg){
2396:  const p=msg.payload||msg,table=p.table||p.data?.table,row=p.record||p.new||p.data?.record||p.old||p.data?.old;
2397:  if(!row)return;
2398:  if((table==='count_sessions'||table==='count_assignments')&&row.project_id===project?.id){
2399:   try{
2400:    const currentId=session?.id||null;
```

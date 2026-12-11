# Section 7: Product Selection, Count Saving & Completed History

**Line Range:** Lines 1801 to 2100 (Total: 300 lines)
**Purpose:** Contains product selection, save and recount paths, along with completed-operation and historical-result rendering.
**Contents:**
- HTML/CSS classes: `.product`, `.grow`, `.muted`, `.primary`, `.completed-operation-card`, `.completed-operation-mark`, `.fa-solid`, `.fa-check`, `.fa-chevron-left`, `.counter-result-card`
- JavaScript functions: `selectCounterSearchProduct()`, `saveCount()`, `loadRecountTasks()`, `completedLocationPath()`, `renderCompletedOperations()`, `loadCompletedOperations()`, `hydrateCompletedResultDetails()`, `renderCompletedResults()`, `loadCompletedResultsPage()`, `openCompletedResults()`
- Supabase RPC calls: `count_get_counter_cart_page`, `count_get_counter_cart_totals`

---

## Verbatim Code

`````text
1801:  await showProductImage(product.image_url,product.id,project.id,product.catalog_product_id);
1802:  renderCounterProductUnits(product,fastMode?product.base_unit:(matchedUnit?.name||product.base_unit));
1803:  $('pendingUnitField').classList.add('hidden');$('unitField').classList.remove('hidden');$('productInfo').classList.remove('cf-unknown-product');$('saveBtn').classList.remove('cf-pending-save');
1804:  $('quantity').value=1;$('note').value='';updateCounterFastScanUI(product);
1805:  await persistCounterDraft();if(!pendingSiteIntakeId&&!pendingShelfIntakeId)await loadCounterExpectedBalance();
1806:  if(!stream){if(fastMode)$('quantity').focus();else activeBarcodeInput()?.focus()}
1807:  return true;
1808: }
1809: async function selectCounterSearchProduct(productId){
1810:  if(String(productId).startsWith('site:')){
1811:   const siteId=String(productId).slice(5);clearCounterSmartSearch();
1812:   if(getCounterScanSequenceState()!==0||product){toast('لا يمكن تغيير الفرع في هذه المرحلة.',true);return}
1813:   await chooseCounterSite(siteId,{silent:true});if(!stream)activeBarcodeInput()?.focus();return;
1814:  }
1815:  const matched=counterSearchMatches.find(row=>String(row.id)===String(productId));
1816:  if(!matched)return;
1817:  if(getCounterScanSequenceState()!==2){toast(getCounterScanSequenceState()===0?'Please select a location first.':'Please scan a shelf barcode first.',true);clearCounterSmartSearch();return}
1818:  if(!session||session.status!=='active'||member?.status!=='active'||product){clearCounterSmartSearch();toast('تعذر اختيار الصنف؛ تحقق من حالة عملية الجرد.',true);return}
1819:  await activateCounterProduct(matched,null,null);
1820: }
1821: 
1822: async function saveCount(){if(pendingIntakeDraft)return savePendingIntakeDraft();if(!product||!session)return;if(localPaused){toast('الإدخال متوقف مؤقتاً على هذا الجهاز. استأنف أولاً.',true);return}if(session.status!=='active'||member?.status!=='active'||!deviceReady){$('saveBtn').disabled=true;toast('لا يمكن تسجيل عد جديد؛ تأكد أن الجلسة نشطة وعضويتك فعالة.');return}const qty=Number($('quantity').value),loc=$('location').value,file=$('evidenceFile').files[0],selectedUnit=String($('unit').value||'').trim(),baseUnit=String(product.base_unit||'').trim(),unitToSave=fastMode?baseUnit:selectedUnit,precision=counterProductDecimalPrecision(product),scaled=qty*Math.pow(10,precision);if(fastMode&&(!baseUnit||selectedUnit.toLocaleLowerCase()!==baseUnit.toLocaleLowerCase())){toast('Fast Scan يسمح بالوحدة الأساسية فقط. اختر الوحدة الأساسية أو أوقف Fast Scan قبل الحفظ.',true);return}if(!Number.isFinite(qty)||qty<0){toast('أدخل كمية صحيحة');return}if(Math.abs(scaled-Math.round(scaled))>1e-7){toast(precision===0?'هذا الصنف لا يقبل الكسور؛ أدخل عدداً صحيحاً.':'الكمية تتجاوز دقة الصنف المسموح بها ('+precision+' منازل عشرية).');return}if(!activeRecountTask&&getCounterScanSequenceState()!==2){toast(getCounterScanSequenceState()===0?'Please select a location first.':'Please scan a shelf barcode first.',true);return}if(!activeRecountTask&&!loc){toast('حدد موقع الجرد أولاً');return}if(!activeRecountTask&&!await confirmCounterDiscrepancy(qty))return;if(activeRecountTask&&!navigator.onLine){toast('إعادة العد تحتاج اتصالاً لإقفال المهمة بأمان؛ أعد المحاولة عند عودة الشبكة');return}if(file&&(!navigator.onLine||!['image/jpeg','image/png','image/webp'].includes(file.type)||file.size>5242880)){toast('الدليل يتطلب اتصالاً وصورة JPEG أو PNG أو WebP لا تتجاوز 5MB');return}const event={client_event_id:id(),project_id:project.id,member_id:member.id,session_id:session.id,product_id:product.id,location_id:activeRecountTask?activeRecountTask.location_id:loc,quantity:qty,unit:unitToSave,scan_code:scannedProductCode||product.barcode||product.sku,device_id:deviceId,note:$('note').value||null,...(activeRecountTask?{recount_task_id:activeRecountTask.id}:{})};setCounterBusy('save',true);$('saveBtn').disabled=true;try{const isRecount=!!activeRecountTask;let evidenceWarning='';if(file){const args=isRecount?{p_task_id:activeRecountTask.id,p_quantity:qty,p_unit:event.unit,p_client_event_id:event.client_event_id,p_scan_code:event.scan_code,p_device_id:deviceId,p_note:event.note}:{p_session_id:session.id,p_product_id:product.id,p_location_id:event.location_id,p_quantity:qty,p_unit:event.unit,p_client_event_id:event.client_event_id,p_scan_code:event.scan_code,p_device_id:deviceId,p_note:event.note};const {data:entry,error}=await sb.rpc(isRecount?'count_record_recount_entry':'count_record_entry',args);if(error)throw error;const ext=file.type==='image/png'?'png':file.type==='image/webp'?'webp':'jpg',storagePath=project.id+'/'+session.id+'/'+entry.id+'/'+crypto.randomUUID()+'.'+ext;const {error:uploadError}=await sb.storage.from('counting-evidence').upload(storagePath,file,{upsert:false,contentType:file.type});if(uploadError){console.warn('Counter evidence upload failed',uploadError);evidenceWarning='تم تسجيل العد، لكن تعذر إرفاق الصورة حالياً.';}else{const {error:metaError}=await sb.from('count_entry_images').insert({project_id:project.id,entry_id:entry.id,storage_path:storagePath,mime_type:file.type,size_bytes:file.size,caption:$('note').value||null,uploaded_by:user.id});if(metaError){await sb.storage.from('counting-evidence').remove([storagePath]);console.warn('Counter evidence metadata failed',metaError);evidenceWarning='تم تسجيل العد، لكن تعذر حفظ صورة الدليل مع العملية.'}}}else{await queuePut(event);const syncOk=await syncQueue();const pending=await queueAll();const stillPending=pending.some(v=>v.client_event_id===event.client_event_id);if(isRecount&&stillPending)throw new Error('لم تصل إعادة العد إلى الخادم بعد؛ بقيت المهمة مفتوحة ولم يتم إغلاقها.');if(evidenceWarning)toast(evidenceWarning);else toast(isRecount?'تم إرسال إعادة العد وإغلاق المهمة':(!stillPending?'تم حفظ العد ومزامنته':(!navigator.onLine?'تم حفظ العد محلياً وسيزامن عند عودة الاتصال':session?.status==='active'?'تم حفظ العد محلياً؛ تعذرت المزامنة مؤقتاً ولم تُحذف العملية':'تم حفظ العد محلياً؛ الجلسة ليست نشطة، فحافظنا على العملية ولم نرسلها')))}if(file&&evidenceWarning)toast(evidenceWarning);else if(file)toast('تم تسجيل العد وإرفاق صورة الدليل');entries.unshift({...event,product_name:product.name,local:true});$('myCount').textContent=Number($('myCount').textContent)+1;product=null;scannedProductCode=null;productLocationId=null;activeRecountTask=null;expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');$('quantity').value='1';$('evidenceFile').value='';await persistCounterDraft(false);$('saveBtn').textContent='تسجيل الكمية ومتابعة الصنف التالي';$('productInfo').classList.add('hidden');$('emptyProduct').classList.remove('hidden');updateCounterScanSequenceUI();activeBarcodeInput()?.focus();await loadHistory();await loadRecountTasks();}catch(e){console.warn('Counter save failed',e);toast(friendlyErrorMessage(e),true)}finally{$('saveBtn').disabled=session?.status!=='active'||member?.status!=='active'||!deviceReady||localPaused}setCounterBusy('save',false)}
1823: async function loadRecountTasks(){if(!session||!member){$('recountTaskList').textContent='لا توجد جلسة نشطة.';return}const {data:tasks,error}=await sb.from('count_recount_tasks').select('id,product_id,location_id,reason,status,created_at').eq('session_id',session.id).eq('assigned_member_id',member.id).in('status',['assigned','in_progress']).order('created_at');if(error){console.warn('Counter recount list failed',error);$('recountTaskList').textContent='تعذر تحميل مهام إعادة العد. حاول تحديث القائمة.';return}const rows=tasks||[];if(!rows.length){$('recountTaskList').textContent='لا توجد مهام إعادة عد مسندة إليك حالياً.';return}const pids=[...new Set(rows.map(t=>t.product_id))],lids=[...new Set(rows.map(t=>t.location_id).filter(Boolean))];const [p,l]=await Promise.all([sb.from('count_products').select('id,sku,name,barcode,base_unit,units,image_url,catalog_product_id').in('id',pids),lids.length?sb.from('count_locations').select('id,name,code').in('id',lids):Promise.resolve({data:[]})]);const pm=Object.fromEntries((p.data||[]).map(v=>[v.id,v])),lm=Object.fromEntries((l.data||[]).map(v=>[v.id,v]));$('recountTaskList').innerHTML=rows.map(t=>{const item=pm[t.product_id]||{},loc=lm[t.location_id]||{};return '<div class="product" style="padding:12px;border-bottom:1px solid var(--line)"><div class="grow"><b>'+esc(item.name||item.sku||'صنف')+'</b><br><small class="muted">'+esc(item.sku||'')+' · '+esc(loc.name||'موقع غير محدد')+' · '+esc(t.reason||'مطلوب إعادة العد')+'</small></div><button class="primary" data-recount="'+t.id+'">ابدأ إعادة العد</button></div>'}).join('');document.querySelectorAll('[data-recount]').forEach(b=>b.onclick=async()=>{const task=rows.find(t=>t.id===b.dataset.recount),item=pm[task.product_id],loc=lm[task.location_id];if(!item)return toast('تعذر تحميل الصنف');activeRecountTask=task;product=item;productLocationId=task.location_id||null;expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');applyCounterProductPrecision(product);if(task.location_id&&!locations.some(v=>v.id===task.location_id)){const {data:taskLoc}=await sb.from('count_locations').select('id,name,code,location_type,parent_id').eq('id',task.location_id).maybeSingle();if(taskLoc){locations.push(taskLoc);if(!locations.some(row=>row.id===taskLoc.id))locations.push(taskLoc);if(!allLocations.some(row=>row.id===taskLoc.id))allLocations.push(taskLoc);$('shelfBarcodeInput').value=taskLoc.code||taskLoc.name||''}}$('emptyProduct').classList.add('hidden');$('productInfo').classList.remove('hidden');$('productName').textContent=item.name||item.sku||item.barcode||'صنف بدون اسم';$('productMeta').textContent=item.sku+' · إعادة عد مستقلة';$('productUnit').textContent=item.base_unit;await showProductImage(item.image_url,item.id,project.id,item.catalog_product_id);scannedProductCode=null;renderCounterProductUnits(item,item.base_unit);$('location').value=task.location_id||'';$('saveBtn').textContent='حفظ نتيجة إعادة العد';$('quantity').value=1;$('note').value='';$('assignmentHint').textContent='إعادة عد مستقلة: لا تعرض الكمية السابقة. سيُحفظ هذا التسجيل كجولة جديدة مرتبطة بمهمة المراجعة.';document.querySelector('[data-tab="count"]').click();$('quantity').focus()})}
1824: function completedLocationPath(locationId){
1825:  const chain=[],visited=new Set();let current=completedLocations[locationId];
1826:  while(current&&!visited.has(current.id)&&chain.length<24){visited.add(current.id);const order=Math.trunc(Number(current.sort_order)||0)+2147483648;chain.push({key:String(order).padStart(10,'0')+':'+String(current.code||'').toLowerCase()+':'+current.id,name:current.name||current.code||'موقع'});current=completedLocations[current.parent_id]}
1827:  chain.reverse();return {key:chain.map(x=>x.key).join('/'),label:chain.map(x=>x.name).join(' / ')||'موقع غير محدد'};
1828: }
1829: function renderCompletedOperations(){
1830:  const box=$('completedOperationsList');if(!box)return;
1831:  if(!completedOperations.length){box.innerHTML='<div class="muted">لا توجد عمليات مكتملة مسندة إليك حتى الآن.</div>';return}
1832:  box.innerHTML=completedOperations.map(item=>{
1833:   const date=item.closed_at||item.updated_at||item.created_at;
1834:   const dateLabel=date?new Date(date).toLocaleString('ar-EG'):'—';
1835:   const code=item.operation_code?(' · '+item.operation_code):'';
1836:   const type=item.operation_type?(' · '+item.operation_type):'';
1837:   return '<button type="button" class="completed-operation-card" data-completed-session="'+esc(item.id)+'"><span class="completed-operation-mark"><i class="fa-solid fa-check" aria-hidden="true"></i></span><span class="grow"><strong>'+esc(item.name||'عملية جرد مكتملة')+'</strong><small>'+esc(dateLabel)+esc(code)+esc(type)+'</small></span><i class="fa-solid fa-chevron-left" aria-hidden="true"></i></button>';
1838:  }).join('');
1839: }
1840: async function loadCompletedOperations(){
1841:  const box=$('completedOperationsList');if(!box)return;
1842:  if(!member?.id||!project?.id){box.textContent='تعذر تحديد عضوية المشروع الحالية.';return}
1843:  box.innerHTML='<div class="muted">جارٍ تحميل العمليات المكتملة…</div>';
1844:  try{
1845:   const {data:assignments,error}=await sb.from('count_assignments').select('session_id').eq('project_id',project.id).eq('member_id',member.id).eq('status','done').limit(1000);
1846:   if(error)throw error;
1847:   const ids=[...new Set((assignments||[]).map(x=>x.session_id).filter(Boolean))];
1848:   if(!ids.length){completedOperations=[];renderCompletedOperations();return}
1849:   const {data:sessions,error:sessionError}=await sb.from('count_sessions').select('id,project_id,name,status,started_at,closed_at,created_at,operation_code,operation_type,branch_location_id,site_location_id').eq('project_id',project.id).eq('status','completed').in('id',ids).order('closed_at',{ascending:false}).limit(1000);
1850:   if(sessionError)throw sessionError;
1851:   completedOperations=sessions||[];renderCompletedOperations();
1852:  }catch(error){console.warn('Counter completed operations load failed',error);box.innerHTML='<div class="muted">تعذر تحميل العمليات المكتملة. تحقق من الاتصال ثم أعد المحاولة.</div>';toast('تعذر تحميل سجل العمليات المكتملة.',true)}
1853: }
1854: async function hydrateCompletedResultDetails(rows){
1855:  const pids=[...new Set((rows||[]).map(x=>x.product_id).filter(id=>id&&!completedProducts[id]))];
1856:  for(let offset=0;offset<pids.length;offset+=200){
1857:   const {data,error}=await sb.from('count_products').select('id,sku,name,barcode,base_unit,image_url,catalog_product_id').in('id',pids.slice(offset,offset+200));
1858:   if(error)throw error;for(const item of data||[])completedProducts[item.id]=item;
1859:  }
1860:  const owners=new Map();
1861:  for(const id of [...new Set((rows||[]).map(x=>x.product_id).filter(Boolean))]){
1862:   const item=completedProducts[id];if(!item||Object.prototype.hasOwnProperty.call(completedImageUrls,id))continue;
1863:   const reference=String(item.image_url||'').trim();if(!reference){completedImageUrls[id]='';continue}
1864:   const external=safeExternalProductImageUrl(reference);if(external){completedImageUrls[id]=external;continue}
1865:   if(!isProjectProductImagePath(reference,project?.id,item.catalog_product_id)){completedImageUrls[id]='';continue}
1866:   if(!owners.has(reference))owners.set(reference,[]);owners.get(reference).push(id);
1867:  }
1868:  const paths=[...owners.keys()];
1869:  for(let offset=0;offset<paths.length;offset+=50){
1870:   const batch=paths.slice(offset,offset+50),{data,error}=await sb.storage.from('counting-product-images').createSignedUrls(batch,3600);
1871:   if(error)throw error;const signed=new Map((data||[]).filter(x=>x?.path).map(x=>[x.path,x.signedUrl||x.signedURL||'']));
1872:   for(const path of batch)for(const id of owners.get(path)||[])completedImageUrls[id]=signed.get(path)||'';
1873:  }
1874:  let frontier=[...new Set((rows||[]).map(x=>x.location_id).filter(id=>id&&!completedLocations[id]))];
1875:  for(let depth=0;frontier.length&&depth<24;depth++){
1876:   const next=[];
1877:   for(let offset=0;offset<frontier.length;offset+=200){
1878:    const {data,error}=await sb.from('count_locations').select('id,code,name,sort_order,parent_id').eq('project_id',project.id).in('id',frontier.slice(offset,offset+200));
1879:    if(error)throw error;
1880:    for(const place of data||[]){completedLocations[place.id]=place;if(place.parent_id&&!completedLocations[place.parent_id])next.push(place.parent_id)}
1881:   }
1882:   frontier=[...new Set(next)];
1883:  }
1884: }
1885: function renderCompletedResults(){
1886:  const box=$('completedResultsList');if(!box)return;
1887:  const groups=[];let active=null;
1888:  for(const row of completedRows){
1889:   const place=completedLocationPath(row.location_id),key=String(row.location_order_key||place.key||row.location_id||'~');
1890:   if(!active||active.key!==key){active={key,label:place.label,cards:[]};groups.push(active)}
1891:   const item=completedProducts[row.product_id]||{},name=item.name||item.sku||row.scan_code||'صنف بدون اسم';
1892:   const image=completedImageUrls[item.id]||PRODUCT_IMAGE_FALLBACK,barcode=item.barcode||row.scan_code||'—';
1893:   const scanned=row.scan_code&&row.scan_code!==barcode&&row.scan_code!==item.sku?row.scan_code:'';
1894:   const quantity=Number(row.quantity),qtyText=Number.isFinite(quantity)?quantity.toLocaleString('ar-EG',{maximumFractionDigits:6}):'—';
1895:   const date=row.counted_at?new Date(row.counted_at):null,time=date&&!Number.isNaN(date.getTime())?date.toLocaleString('ar-EG'):'—';
1896:   active.cards.push('<article class="counter-result-card" data-entry-id="'+esc(row.id)+'"><div class="counter-result-media"><img src="'+esc(image)+'" alt="'+esc(name)+'" loading="lazy" decoding="async"></div><div class="counter-result-body"><strong class="counter-result-name">'+esc(name)+'</strong><div class="counter-result-code">الباركود: '+esc(barcode)+'</div>'+(item.sku?'<div class="counter-result-code">SKU: '+esc(item.sku)+'</div>':'')+(scanned?'<div class="counter-result-code">رمز المسح: '+esc(scanned)+'</div>':'')+'<div class="counter-result-meta"><span>الوحدة: '+esc(row.unit||item.base_unit||'غير محددة')+'</span></div><div class="counter-result-qty"><strong>'+qtyText+'</strong><span>'+esc(row.unit||item.base_unit||'وحدة')+'</span></div><small class="counter-result-time">'+time+'</small></div></article>');
1897:  }
1898:  box.innerHTML=groups.length?groups.map(group=>'<section class="counter-result-group"><div class="counter-result-group-head"><strong>'+esc(group.label)+'</strong><small>'+group.cards.length.toLocaleString('ar-EG')+' نتيجة</small></div><div class="counter-result-grid">'+group.cards.join('')+'</div></section>').join(''):'<div class="muted">لا توجد إدخالات محفوظة في هذه العملية.</div>';
1899:  const loaded=completedRows.length,total=completedTotal;
1900:  $('completedResultsRangeLabel').textContent=total?'عرض '+loaded.toLocaleString('ar-EG')+' من '+total.toLocaleString('ar-EG')+' إدخال':'لا توجد إدخالات';
1901:  $('completedLoadMoreBtn').disabled=!completedCursor||loaded>=total;
1902:  $('completedLoadMoreBtn').textContent=loaded>=total?'تم تحميل النتائج':'تحميل نتائج أخرى';
1903: }
1904: async function loadCompletedResultsPage(reset=true){
1905:  const selected=completedSelectedSession;if(!selected||!member||!project)return;
1906:  if(reset){completedRows=[];completedCursor=null;completedTotal=0;completedProducts={};completedImageUrls={};completedLocations={};$('completedResultsList').innerHTML='<div class="muted">جارٍ تحميل النتائج المحفوظة…</div>'}
1907:  const cursor=reset?null:completedCursor;
1908:  $('completedLoadMoreBtn').disabled=true;$('completedResultsRangeLabel').textContent='جارٍ تحميل النتائج…';
1909:  try{
1910:   const [page,total,unitTotals]=await Promise.all([
1911:    sb.rpc('count_get_counter_cart_page',{p_session_id:selected.id,p_device_id:deviceId||bindDeviceIdentity(member,project),p_after_location_order_key:cursor?.location_order_key||null,p_after_counted_at:cursor?.counted_at||null,p_after_entry_id:cursor?.id||null,p_limit:40}),
1912:    sb.from('count_entries').select('id',{count:'exact',head:true}).eq('session_id',selected.id).eq('member_id',member.id),
1913:    sb.rpc('count_get_counter_cart_totals',{p_session_id:selected.id,p_device_id:deviceId||bindDeviceIdentity(member,project)})
1914:   ]);
1915:   if(page.error)throw page.error;
1916:   if(total.error)console.warn('Completed entry count unavailable',total.error);
1917:   if(unitTotals.error)console.warn('Completed unit totals unavailable',unitTotals.error);
1918:   const rows=page.data||[];await hydrateCompletedResultDetails(rows);completedRows.push(...rows);
1919:   completedTotal=Number(total.count??completedRows.length);
1920:   completedCursor=rows.length?{location_order_key:rows[rows.length-1].location_order_key,counted_at:rows[rows.length-1].counted_at,id:rows[rows.length-1].id}:null;
1921:   const totalsText=(unitTotals.data||[]).map(x=>Number(x.quantity_total||0).toLocaleString('ar-EG',{maximumFractionDigits:6})+' '+x.unit+' · '+Number(x.entry_count||0).toLocaleString('ar-EG')+' سجل').join('، ');
1922:   $('completedResultsSummary').textContent='عملية مكتملة · عرض للقراءة فقط · '+completedTotal.toLocaleString('ar-EG')+' سجل'+(totalsText?' · الإجمالي: '+totalsText:'');
1923:   renderCompletedResults();
1924:  }catch(error){console.warn('Completed counter results failed',error);$('completedResultsList').innerHTML='<div class="muted">تعذر تحميل النتائج المحفوظة. لم نعرض ترتيباً محلياً بديلاً عن ترتيب الخادم.</div>';$('completedResultsRangeLabel').textContent='تعذر تحميل النتائج';toast('تعذر تحميل نتائج العملية المكتملة.',true)}
1925: }
1926: async function openCompletedResults(sessionId){
1927:  const selected=completedOperations.find(x=>x.id===sessionId);if(!selected)return;
1928:  completedSelectedSession=selected;$('completedOperationsPanel').classList.add('hidden');$('completedResultsPanel').classList.remove('hidden');
1929:  $('completedResultsTitle').textContent=selected.name||'نتائج العملية المكتملة';
1930:  await loadCompletedResultsPage(true);
1931: }
1932: function renderCounterAccount(){
1933:  if(!$('accountName'))return;
1934:  $('accountName').textContent=member?.display_name||user?.user_metadata?.full_name||user?.email||'—';
1935:  $('accountEmail').textContent=user?.email||'—';$('accountRole').textContent=roleLabel(member?.role||'counter');
1936:  $('accountMembershipStatus').textContent=member?.status||'—';$('accountProject').textContent=project?.name||'—';
1937:  $('accountDevice').textContent=session?(deviceReady?'معتمد لهذه العملية':'لم يتم اعتماد الجهاز لهذه العملية'):'لا توجد عملية مفتوحة';
1938:  $('accountConnection').textContent=navigator.onLine?'متصل بالإنترنت':'دون اتصال';
1939:  const approvalKey='countflow-device-approved:'+project?.id+':'+member?.id+':'+deviceId;
1940:  $('accountDevice').textContent=session?(deviceReady?'معتمد لهذه العملية':'غير معتمد أو لم يتم التحقق'):(localStorage.getItem(approvalKey)==='1'?'سبق اعتماد هذا الجهاز؛ سيعاد التحقق عند بدء العملية':'لم يتم اعتماد الجهاز أو لم يتم التحقق');
1941:  const syncKey='countflow-last-successful-sync:'+project?.id+':'+member?.id+':'+deviceId,syncAt=Number(localStorage.getItem(syncKey)||0);
1942:  $('accountLastSync').textContent=syncAt?new Date(syncAt).toLocaleString('ar-EG'):'لم تتم مزامنة عمليات على هذا الجهاز بعد';
1943:  $('accountCurrentOperation').textContent=session?.name||'لا توجد عملية مفتوحة';
1944:  queueAll().then(rows=>{$('accountPendingQueue').textContent=String((rows||[]).filter(x=>x.project_id===project?.id&&x.member_id===member?.id).length)}).catch(()=>{$('accountPendingQueue').textContent='—'});
1945: }
1946: async function openCompletedWorkspace(){
1947:  if(!member||!project){toast('تعذر تحديد عضوية المشروع الحالية.',true);return}
1948:  deviceId=deviceId||bindDeviceIdentity(member,project);session=null;deviceReady=false;localPaused=false;
1949:  $('sessionName').textContent='سجل العمليات المكتملة';$('sessionStatus').textContent='قراءة فقط';$('workbenchOperationLabel').textContent='سجل عملياتك المكتملة';
1950:  updateCounterSaveState();return openCounterTab('completed');
1951: }
1952: 
1953: /* Retained legacy render helpers: intentionally dormant because their cart DOM was removed. */
1954: async function hydrateCounterCartDetails(rows,reset=false){
1955:  if(reset){counterCartProducts={};counterCartImageUrls={};counterCartLocations={...Object.fromEntries((allLocations||[]).map(x=>[x.id,x]))}}
1956:  const pids=[...new Set((rows||[]).map(x=>x.product_id).filter(id=>id&&!counterCartProducts[id]))];
1957:  for(let offset=0;offset<pids.length;offset+=200){
1958:   const {data,error}=await sb.from('count_products').select('id,sku,name,barcode,base_unit,units,image_url,catalog_product_id').in('id',pids.slice(offset,offset+200));
1959:   if(error)throw error;
1960:   for(const item of data||[])counterCartProducts[item.id]=item;
1961:  }
1962:  await hydrateCounterCartImageUrls([...new Set((rows||[]).map(x=>x.product_id).filter(Boolean))]);
1963:  let frontier=[...new Set((rows||[]).map(x=>x.location_id).filter(id=>id&&!counterCartLocations[id]))];
1964:  for(let depth=0;frontier.length&&depth<24;depth++){
1965:   const next=[];
1966:   for(let offset=0;offset<frontier.length;offset+=200){
1967:    const {data,error}=await sb.from('count_locations').select('id,code,name,sort_order,parent_id')
1968:     .eq('project_id',project.id).in('id',frontier.slice(offset,offset+200));
1969:    if(error)throw error;
1970:    for(const place of data||[]){
1971:     if(!counterCartLocations[place.id])counterCartLocations[place.id]=place;
1972:     if(place.parent_id&&!counterCartLocations[place.parent_id])next.push(place.parent_id);
1973:    }
1974:   }
1975:   frontier=[...new Set(next)];
1976:  }
1977: }
1978: 
1979: async function hydrateCounterCartImageUrls(productIds){
1980:  const ownersByPath=new Map();
1981:  for(const productId of [...new Set(productIds||[])]){
1982:   const item=counterCartProducts[productId];
1983:   if(!item||Object.prototype.hasOwnProperty.call(counterCartImageUrls,productId))continue;
1984:   const reference=String(item.image_url||'').trim();
1985:   if(!reference){counterCartImageUrls[productId]='';continue}
1986:   const external=safeExternalProductImageUrl(reference);
1987:   if(external){counterCartImageUrls[productId]=external;continue}
1988:   if(!isProjectProductImagePath(reference,project?.id,item.catalog_product_id)){counterCartImageUrls[productId]='';continue}
1989:   if(!ownersByPath.has(reference))ownersByPath.set(reference,[]);
1990:   ownersByPath.get(reference).push(productId);
1991:  }
1992:  const paths=[...ownersByPath.keys()];
1993:  for(let offset=0;offset<paths.length;offset+=50){
1994:   const batch=paths.slice(offset,offset+50);
1995:   try{
1996:    const {data,error}=await sb.storage.from('counting-product-images').createSignedUrls(batch,3600);
1997:    if(error)throw error;
1998:    const signedRows=Array.isArray(data)?data:[];
1999:    const byPath=new Map(signedRows.filter(x=>x?.path).map(x=>[String(x.path),x]));
2000:    batch.forEach((path,index)=>{
2001:     const signed=byPath.get(path)||signedRows[index],url=String(signed?.signedUrl||signed?.signedURL||'');
2002:     for(const id of ownersByPath.get(path)||[])counterCartImageUrls[id]=url;
2003:    });
2004:   }catch(error){
2005:    console.warn('Counter result image signing failed',error);
2006:    for(const path of batch)for(const id of ownersByPath.get(path)||[])counterCartImageUrls[id]='';
2007:   }
2008:  }
2009: }
2010: 
2011: function renderCounterResults(){
2012:  const box=$('historyList');if(!box)return;
2013:  const groups=[];let active=null;
2014:  for(const row of counterCartRows||[]){
2015:   const place=counterLocationPath(row.location_id);
2016:   const key=String(row.location_order_key||place.key||row.location_id||'~');
2017:   if(!active||active.key!==key){active={key,label:place.label||'موقع غير محدد',cards:[]};groups.push(active)}
2018:   const item=counterCartProducts[row.product_id]||{},name=item.name||item.sku||row.scan_code||'صنف بدون اسم';
2019:   const image=counterCartImageUrls[item.id]||PRODUCT_IMAGE_FALLBACK;
2020:   const barcode=item.barcode||row.scan_code||'—';
2021:   const scanned=row.scan_code&&row.scan_code!==barcode&&row.scan_code!==item.sku?row.scan_code:'';
2022:   const quantity=Number(row.quantity);
2023:   const qtyText=Number.isFinite(quantity)?quantity.toLocaleString('ar-EG',{maximumFractionDigits:6}):'—';
2024:   const countedDate=row.counted_at?new Date(row.counted_at):null;
2025:   const countedAt=countedDate&&!Number.isNaN(countedDate.getTime())?countedDate.toLocaleString('ar-EG'):'—';
2026:   active.cards.push(
2027:    '<article class="counter-result-card" data-entry-id="'+esc(row.id)+'" data-product-id="'+esc(row.product_id)+'" data-location-id="'+esc(row.location_id||'')+'">'+
2028:     '<div class="counter-result-media"><img src="'+esc(image)+'" alt="'+esc(name)+'" loading="lazy" decoding="async"></div>'+
2029:     '<div class="counter-result-body"><strong class="counter-result-name">'+esc(name)+'</strong>'+
2030:      '<div class="counter-result-code">الباركود: '+esc(barcode)+'</div>'+
2031:      (item.sku?'<div class="counter-result-code">SKU: '+esc(item.sku)+'</div>':'')+
2032:      (scanned?'<div class="counter-result-code">رمز المسح: '+esc(scanned)+'</div>':'')+
2033:      '<div class="counter-result-meta"><span>الوحدة: '+esc(row.unit||item.base_unit||'غير محددة')+'</span></div>'+
2034:      '<div class="counter-result-qty"><strong>'+qtyText+'</strong><span>'+esc(row.unit||item.base_unit||'وحدة')+'</span></div>'+
2035:      '<small class="counter-result-time">'+countedAt+'</small></div></article>'
2036:   );
2037:  }
2038:  box.innerHTML=groups.length?groups.map(group=>
2039:   '<section class="counter-result-group" data-location-group="'+esc(group.key)+'">'+
2040:    '<div class="counter-result-group-head"><strong>'+esc(group.label)+'</strong><small>'+group.cards.length.toLocaleString('ar-EG')+' نتيجة</small></div>'+
2041:    '<div class="counter-result-grid">'+group.cards.join('')+'</div></section>'
2042:  ).join(''):(!session||!member?'<div class="muted" style="font-size:12px;text-align:center;padding:18px">لا توجد عملية جرد لعرض السجل.</div>':'<div class="muted" style="font-size:12px;text-align:center;padding:18px">لا توجد نتائج جرد محفوظة لهذه العملية بعد.</div>');
2043:  const loaded=counterCartRows?.length||0,total=Number(counterCartTotal||0);
2044:  $('historyRangeLabel').textContent=total?'عرض '+String(loaded)+' من '+String(total)+' إدخال':'لا توجد إدخالات بعد';
2045:  const button=$('loadMoreHistoryBtn');
2046:  if(button){button.disabled=!counterCartCursor||loaded>=total;button.textContent=loaded>=total?'تم تحميل النتائج':'تحميل نتائج أخرى'}
2047: }
2048: 
2049: async function renderCounterCart(){
2050:  const box=$('counterCartItems');if(!box)return;
2051:  const all=await queueAll().catch(()=>[]);
2052:  const pending=session&&member?all.filter(x=>x.project_id===project.id&&x.member_id===member.id&&x.device_id===deviceId&&x.session_id===session.id):[];
2053:  await hydrateCounterCartDetails(pending,false);
2054:  const html=[];
2055:  if(product){
2056:   const selected=locations.find(x=>x.id===$('location').value),place=counterLocationPath(selected?.id);
2057:   html.push('<div class="counter-cart-group-title draft-group">المسودة الحالية</div>');
2058:   html.push('<div class="counter-cart-item draft"><strong>'+esc(product.name||product.sku||'صنف')+'</strong><small>'+esc(place.label||'لم يحدد الموقع')+' · '+esc($('unit').value||product.base_unit)+'</small><div class="cart-qty">'+Number($('quantity').value||0).toLocaleString('ar-EG')+' '+esc($('unit').value||product.base_unit)+'</div></div>');
2059:  }
2060:  const pendingSorted=[...pending].sort((a,b)=>counterLocationPath(a.location_id).key.localeCompare(counterLocationPath(b.location_id).key)||String(a.created_at||'').localeCompare(String(b.created_at||''))||String(a.client_event_id||'').localeCompare(String(b.client_event_id||'')));
2061:  if(pendingSorted.length){
2062:   html.push('<div class="counter-cart-group-title pending-group">بانتظار المزامنة</div>');
2063:   let pendingKey=null;
2064:   for(const row of pendingSorted){
2065:    const place=counterLocationPath(row.location_id);
2066:    if(place.key!==pendingKey){html.push('<div class="counter-cart-location-heading"><span>الموقع / الرف</span><strong>'+esc(place.label)+'</strong></div>');pendingKey=place.key}
2067:    const item=counterCartProducts[row.product_id]||{};
2068:    html.push('<div class="counter-cart-item pending"><strong>'+esc(item.name||item.sku||row.scan_code||'عملية عد محلية')+'</strong><small>بانتظار المزامنة · '+esc(row.unit||'وحدة')+'</small><div class="cart-qty">'+Number(row.quantity||0).toLocaleString('ar-EG')+' '+esc(row.unit||'وحدة')+'</div></div>');
2069:   }
2070:  }
2071:  let savedKey=null;
2072:  for(const row of counterCartRows){
2073:   const place=counterLocationPath(row.location_id),groupKey=row.location_order_key||place.key||String(row.location_id||'~');
2074:   if(groupKey!==savedKey){html.push('<div class="counter-cart-location-heading"><span>الموقع / الرف</span><strong>'+esc(place.label)+'</strong></div>');savedKey=groupKey}
2075:   const item=counterCartProducts[row.product_id]||{};
2076:   html.push('<div class="counter-cart-item"><strong>'+esc(item.name||row.scan_code||'صنف')+'</strong><small>'+esc(item.sku||row.scan_code||'')+' · '+new Date(row.counted_at).toLocaleString('ar-EG')+'</small><div class="cart-qty">'+Number(row.quantity||0).toLocaleString('ar-EG')+' '+esc(row.unit||'وحدة')+'</div></div>');
2077:  }
2078:  box.innerHTML=html.join('')||'<div class="muted" style="font-size:12px;text-align:center;padding:16px">لم يتم تسجيل عمليات في هذه الجلسة بعد.</div>';
2079:  const units={...counterCartServerTotalsByUnit};let localConversionError=false;
2080:  const localRows=pending.map(row=>({row,item:counterCartProducts[row.product_id]}));
2081:  if(product)localRows.push({row:{quantity:$('quantity').value,unit:$('unit').value||product.base_unit},item:product});
2082:  for(const entry of localRows){const converted=counterQuantityToBaseUnit(entry.row,entry.item);if(!converted){localConversionError=true;continue}units[converted.unit]=(units[converted.unit]||0)+converted.quantity}
2083:  counterCartLocalConversionError=localConversionError;
2084:  $('cartSavedCount').textContent=Number(counterCartTotal||0).toLocaleString('ar-EG');
2085:  $('cartPendingCount').textContent=String(pending.length);
2086:  $('cartQuantitySummary').textContent=Object.keys(units).length?Object.entries(units).sort(([a],[b])=>a.localeCompare(b)).map(([u,q])=>Number(q).toLocaleString('ar-EG',{maximumFractionDigits:14})+' '+u).join(' · '):'—';
2087:  $('cartTotalsState').textContent=counterCartTotalsError?'تعذر تحديث إجمالي السجلات المثبتة؛ المعروض حالياً يشمل الطابور والمسودة فقط.':counterCartLocalConversionError?'تعذر تحويل عملية محلية أو مسودة إلى وحدة الأساس؛ راجع بيانات وحدة الصنف قبل الاعتماد.':counterCartTotalsLoadedAt?'كل السجلات المثبتة والطابور المحلي والمسودة الحالية معروضة بوحدة الأساس لكل صنف.':'لا توجد إجماليات مثبتة محملة لهذه الجلسة بعد.';
2088:  $('cartRangeLabel').textContent=counterCartTotal?'عرض '+counterCartRows.length+' من '+counterCartTotal+' إدخال':'لا توجد إدخالات بعد';
2089:  $('loadMoreCartBtn').disabled=!counterCartCursor||counterCartRows.length>=counterCartTotal;
2090:  $('loadMoreCartBtn').textContent=counterCartRows.length>=counterCartTotal?'تم تحميل الكل':'تحميل المزيد حسب الموقع';
2091: }
2092: 
2093: async function loadMoreCounterCart(){
2094:  if(!counterCartCursor||counterCartRows.length>=counterCartTotal||!session||!member)return;
2095:  const buttons=[$('loadMoreCartBtn'),$('loadMoreHistoryBtn')].filter(Boolean);
2096:  buttons.forEach(button=>{button.disabled=true;button.textContent='جارٍ التحميل…'});
2097:  const cursor=counterCartCursor;
2098:  const {data,error}=await sb.rpc('count_get_counter_cart_page',{
2099:   p_session_id:session.id,p_device_id:deviceId,p_after_location_order_key:cursor.location_order_key,
2100:   p_after_counted_at:cursor.counted_at,p_after_entry_id:cursor.id,p_limit:40
`````

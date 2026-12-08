Section 2: Application Shell, Navigation & Core Views
Line Range: Lines 301 to 600 (Total: 300 lines)
Purpose: Contains the verbatim source lines 301–600 from countflow.html, preserving their original order.
Contents:
- HTML/CSS/JavaScript source in this contiguous range
- CSS classes/selectors: classList, Swal, style, options, objectStoreNames, id, value, product, items, image_url, Object, prototype
- JavaScript functions: requestCounterInstall, showCounterInstallInstructions, initCounterModalNavigationGuard, initCounterInstall, bindDeviceIdentity, friendlyErrorMessage, roleLabel, confirmCounterAction, toast, id, db, queuePut

Verbatim Code
```text
301:  const label=deferredCounterInstallPrompt?'تثبيت CountFlow':(ios?'إضافة إلى الشاشة الرئيسية':'طريقة التثبيت من المتصفح');
302:  let hint='من قائمة المتصفح اختر «تثبيت التطبيق» أو «إضافة إلى الشاشة الرئيسية».';
303:  if(ios)hint='على iPhone أو iPad: افتح قائمة المشاركة في Safari ثم اختر «إضافة إلى الشاشة الرئيسية».';
304:  if(deferredCounterInstallPrompt)hint='يمكنك تثبيت CountFlow مباشرة من المتصفح.';
305:  if(installed)hint='التطبيق مثبت ويعمل في نافذة مستقلة على هذا الجهاز.';
306:  document.querySelectorAll('[data-counter-install]').forEach(button=>{
307:   button.classList.toggle('hidden',installed);
308:   const span=button.querySelector('span');
309:   const icon=button.querySelector('i');
310:   if(span)span.textContent=label;
311:   if(icon)icon.className='fa-solid '+(deferredCounterInstallPrompt?'fa-download':'fa-mobile-screen-button');
312:  });
313:  document.querySelectorAll('[data-counter-install-note]').forEach(note=>{note.textContent=hint});
314: }
315: async function requestCounterInstall(){
316:  if(counterIsStandalone()){updateCounterInstallControls();return}
317:  if(deferredCounterInstallPrompt){
318:   const installEvent=deferredCounterInstallPrompt;
319:   deferredCounterInstallPrompt=null;
320:   updateCounterInstallControls();
321:   try{
322:    await installEvent.prompt();
323:    const choice=await installEvent.userChoice;
324:    toast(choice&&choice.outcome==='accepted'?'تم إرسال طلب تثبيت CountFlow.':'تم إلغاء التثبيت؛ يمكنك المحاولة من قائمة المتصفح.');
325:   }catch(error){
326:    console.warn('[CountFlow PWA] install prompt failed:',error);
327:    showCounterInstallInstructions();
328:   }
329:   updateCounterInstallControls();
330:   return;
331:  }
332:  showCounterInstallInstructions();
333: }
334: function showCounterInstallInstructions(){
335:  const ios=counterIsIOS();
336:  const title='تثبيت CountFlow من المتصفح';
337:  const html=ios
338:   ?'<ol dir="rtl" style="text-align:right;line-height:2;padding-inline-start:22px"><li>افتح الصفحة في متصفح Safari.</li><li>اضغط زر المشاركة.</li><li>اختر «إضافة إلى الشاشة الرئيسية» ثم «إضافة».</li></ol>'
339:   :'<p dir="rtl" style="text-align:right;line-height:2">افتح قائمة المتصفح ثم اختر «تثبيت التطبيق» أو «إضافة إلى الشاشة الرئيسية». في Chrome قد يظهر خيار التثبيت أيضاً بجوار شريط العنوان.</p>';
340:  if(window.Swal&&typeof window.Swal.fire==='function'){
341:   window.Swal.fire({title:title,html:html,icon:'info',confirmButtonText:'حسناً',customClass:{popup:'!rounded-3xl',confirmButton:'!rounded-xl !bg-blue-600 !px-8'}});
342:  }else{
343:   window.alert(ios?'في Safari: مشاركة ← إضافة إلى الشاشة الرئيسية.':'من قائمة المتصفح اختر تثبيت التطبيق أو إضافة إلى الشاشة الرئيسية.');
344:  }
345: }
346: let activeCounterModalCount=0;
347: function initCounterModalNavigationGuard(){
348:  const swal=window.Swal;
349:  if(!swal||typeof swal.fire!=='function'||swal.__counterBottomNavGuard)return;
350:  const originalFire=swal.fire;
351:  swal.fire=function(...args){
352:   const nav=$('counterBottomNav');
353:   activeCounterModalCount++;
354:   if(nav)nav.style.setProperty('pointer-events','none','important');
355:   const release=()=>{
356:    activeCounterModalCount=Math.max(0,activeCounterModalCount-1);
357:    if(nav&&activeCounterModalCount===0)nav.style.removeProperty('pointer-events');
358:   };
359:   let result;
360:   try{result=originalFire.apply(this,args)}
361:   catch(error){release();throw error}
362:   if(result&&typeof result.finally==='function')return result.finally(release);
363:   release();
364:   return result;
365:  };
366:  Object.defineProperty(swal,'__counterBottomNavGuard',{value:true});
367: }
368: function initCounterInstall(){
369:  initCounterModalNavigationGuard();
370:  updateCounterInstallControls();
371:  window.addEventListener('beforeinstallprompt',event=>{
372:   event.preventDefault();
373:   deferredCounterInstallPrompt=event;
374:   updateCounterInstallControls();
375:  });
376:  window.addEventListener('appinstalled',()=>{
377:   counterInstallConfirmed=true;
378:   deferredCounterInstallPrompt=null;
379:   updateCounterInstallControls();
380:   toast('تم تثبيت CountFlow على الجهاز.');
381:  });
382:  document.addEventListener('click',event=>{
383:   const target=event.target;
384:   const button=target&&target.closest?target.closest('[data-counter-install]'):null;
385:   if(button){event.preventDefault();requestCounterInstall()}
386:  });
387: }
388: let user=null,member=null,project=null,session=null,product=null,scannedProductCode=null,productLocationId=null,locations=[],allLocations=[],entries=[],stream=null,detector=null,fallbackReader=null,zxingLoaderPromise=null,activeRecountTask=null,availableMemberships=[],assignedSessions=[],appTimersStarted=false,deviceId=null,deviceReady=false,localPaused=false,cameraTarget='product',counterCartRows=[],counterCartOffset=0,counterCartCursor=null,counterCartTotal=0,counterCartProducts={},counterCartImageUrls={},counterCartLocations={},counterCartServerTotalsByUnit={},counterCartTotalsLoadedAt=null,counterCartTotalsError=false,counterCartLocalConversionError=false,fastMode=false,expectedSnapshot=null,expectedRequestSeq=0,counterSearchTimer=null,counterSearchRequestSeq=0,counterSearchMatches=[],fastSavePending=false,completedOperations=[],completedSelectedSession=null,completedRows=[],completedCursor=null,completedTotal=0,completedProducts={},completedImageUrls={},completedLocations={};
389: function bindDeviceIdentity(m,p){const key='countflow-device-id:'+p.id+':'+m.id;let id=localStorage.getItem(key);if(!id){const legacy=localStorage.getItem('countflow-device-id');id=legacy||crypto.randomUUID();localStorage.setItem(key,id);if(legacy)localStorage.removeItem('countflow-device-id')}return id;}
390: const DB='countflow-offline-v1';
391: let queueReportPromise=null,queueReportRequested=false;
392: function friendlyErrorMessage(error){
393:  const raw=String(error?.message||error||'');
394:  if(/invalid login credentials|invalid credentials/i.test(raw))return 'بيانات الدخول غير صحيحة. راجع اسم المستخدم وكلمة المرور.';
395:  if(/SESSION_HAS_UNACKNOWLEDGED_DEVICE_QUEUES/i.test(raw))return 'لم تكتمل مزامنة جميع أجهزة العد بعد. افتح التطبيق عند توفر الاتصال ثم أعد المزامنة.';
396:  if(/SESSION_NOT_ACTIVE|SESSION_NOT_FOUND|session.+not.+active/i.test(raw))return 'جلسة الجرد غير نشطة حالياً. تواصل مع المشرف لمعالجة الجلسة.';
397:  if(/DEVICE_NOT_APPROVED|ACTIVE_APPROVED_DEVICE_REQUIRED|device.+(pending|revoked)/i.test(raw))return 'هذا الجهاز غير معتمد حالياً. تواصل مع المشرف لاعتماده.';
398:  if(/ASSIGNMENT_REQUIRED|LOCATION_NOT_ASSIGNED/i.test(raw))return 'هذا الموقع غير مسند إليك. اختر موقعاً من المواقع المتاحة أو تواصل مع المشرف.';
399:  if(/PRODUCT_NOT_FOUND|UNKNOWN_PRODUCT/i.test(raw))return 'لم يتم العثور على الصنف. تحقق من الباركود أو الكود ثم أعد المحاولة.';
400:  if(/network|fetch|timeout|503|502/i.test(raw))return 'تعذر الاتصال بالخدمة حالياً. احتفظنا بالعمليات على الجهاز؛ أعد المحاولة عند عودة الاتصال.';
401:  return 'تعذر إتمام العملية. راجع البيانات وحاول مرة أخرى.';
402: }
403: function roleLabel(role){return ({counter:'مندوب الجرد',supervisor:'مشرف الجرد',auditor:'مراجع / مدقق'})[role]||'عضو الفريق';}
404:  async function confirmCounterAction(options){if(!window.Swal?.fire)return false;const result=await window.Swal.fire({...options,showCancelButton:true,reverseButtons:true,focusCancel:true});return !!result.isConfirmed}
405: function toast(s,bad=false){$('toast').textContent=s;$('toast').classList.toggle('bad',!!bad);$('toast').classList.remove('hidden');setTimeout(()=>$('toast').classList.add('hidden'),3200)}
406: function id(){return crypto.randomUUID()}
407: function db(){return new Promise((resolve,reject)=>{const r=indexedDB.open(DB,2);r.onupgradeneeded=()=>{const d=r.result;if(!d.objectStoreNames.contains('queue'))d.createObjectStore('queue',{keyPath:'client_event_id'});if(!d.objectStoreNames.contains('counter_state'))d.createObjectStore('counter_state',{keyPath:'key'})};r.onsuccess=()=>resolve(r.result);r.onerror=()=>reject(r.error)})}
408: async function queuePut(x){const d=await db();await new Promise((ok,no)=>{const t=d.transaction('queue','readwrite');t.objectStore('queue').put(x);t.oncomplete=ok;t.onerror=()=>no(t.error)});d.close();await queueCount()}
409: async function queueAll(){const d=await db();const a=await new Promise((ok,no)=>{const r=d.transaction('queue').objectStore('queue').getAll();r.onsuccess=()=>ok(r.result);r.onerror=()=>no(r.error)});d.close();return a}
410: async function queueDelete(key){const d=await db();await new Promise(ok=>{const t=d.transaction('queue','readwrite');t.objectStore('queue').delete(key);t.oncomplete=ok});d.close()}
411: function counterStateKey(){return project?.id&&session?.id&&member?.id&&deviceId?[project.id,session.id,member.id,deviceId].join(':'):null}
412: async function counterStateGet(){const key=counterStateKey();if(!key)return null;const d=await db();const value=await new Promise((ok,no)=>{const r=d.transaction('counter_state').objectStore('counter_state').get(key);r.onsuccess=()=>ok(r.result||null);r.onerror=()=>no(r.error)});d.close();return value}
413: async function counterStatePut(value){const key=counterStateKey();if(!key)return;const d=await db();await new Promise((ok,no)=>{const t=d.transaction('counter_state','readwrite');t.objectStore('counter_state').put({...value,key,project_id:project.id,session_id:session.id,member_id:member.id,device_id:deviceId,updated_at:new Date().toISOString()});t.oncomplete=ok;t.onerror=()=>no(t.error)});d.close()}
414: async function counterStateDelete(){const key=counterStateKey();if(!key)return;const d=await db();await new Promise((ok,no)=>{const t=d.transaction('counter_state','readwrite');t.objectStore('counter_state').delete(key);t.oncomplete=ok;t.onerror=()=>no(t.error)});d.close()}
415: function updateCounterSaveState(){const paused=!!localPaused,allowed=session?.status==='active'&&member?.status==='active'&&deviceReady&&!paused;
416:  if($('counterNoSessionHint'))$('counterNoSessionHint').classList.toggle('hidden',!!session);
417:  if($('recountTasksDisclosure'))$('recountTasksDisclosure').classList.toggle('hidden',document.querySelector('#counterBottomNav button[data-tab="count"]')?.classList.contains('active')!==true);
418:  $('saveBtn').disabled=!allowed;
419:  const workflowBlocked=!session||session.status!=='active'||member?.status!=='active'||paused;
420:  ['barcode','locationBarcode','findBtn','findLocationBtn','locationCameraBtn','cameraBtn','location','unit','quantity','note','plus','minus','evidenceFile'].forEach(key=>{const node=$(key);if(node)node.disabled=workflowBlocked});
421:  const beforeStart=session?.status==='planned';
422:  // Planned operations keep every navigation destination available, but all count-entry controls remain locked.
423:  if(beforeStart)$('saveBtn').disabled=true;
424:  $('pauseCounterBtn').classList.toggle('hidden',paused);
425:  $('resumeCounterBtn').classList.toggle('hidden',!paused);
426:  $('counterPausedNote').classList.toggle('hidden',!paused);
427:  $('counterCartStatus').textContent=!session?'لا توجد عملية':paused?'متوقف على هذا الجهاز':'متصل بالعملية';
428:  $('pauseCounterBtn').disabled=!session||session.status!=='active'||member?.status!=='active'||!deviceReady;
429:  $('resumeCounterBtn').disabled=!session||session.status!=='active'||member?.status!=='active'||!deviceReady;
430: }
431: async function persistCounterDraft(paused=localPaused){if(!counterStateKey())return;const file=$('evidenceFile')?.files?.[0]||null;await counterStatePut({paused:!!paused,fast_mode:!!fastMode,product:product?JSON.parse(JSON.stringify(product)):null,scanned_product_code:scannedProductCode,product_location_id:productLocationId,location_id:$('location')?.value||null,unit:$('unit')?.value||null,quantity:$('quantity')?.value||'1',note:$('note')?.value||'',evidence_file:file})}
432: async function restoreCounterDraft(){const saved=await counterStateGet();if(!saved){localPaused=false;fastMode=false;$('fastMode').checked=false;productLocationId=null;clearCounterExpectedBalance();updateCounterSaveState();return}fastMode=!!saved.fast_mode;$('fastMode').checked=fastMode;if(saved.location_id&&locations.some(v=>v.id===saved.location_id))$('location').value=saved.location_id;const activeLocation=locations.find(v=>v.id===$('location').value);$('locationBarcode').value=activeLocation?.code||'';if(activeLocation)$('locationScanState').textContent='الموقع النشط: '+activeLocation.name+' · '+activeLocation.code;renderLocationNavigation();if(saved.product&&saved.product.id){product=saved.product;productLocationId=saved.product_location_id||saved.location_id||null;counterCartProducts[product.id]=product;scannedProductCode=saved.scanned_product_code||null;$('emptyProduct').classList.add('hidden');$('productInfo').classList.remove('hidden');$('productName').textContent=product.name||product.sku||product.barcode||'صنف بدون اسم';$('productMeta').textContent=(product.sku||'بدون SKU')+' · '+(product.barcode||'بدون باركود')+' · '+(product.category||'');$('productUnit').textContent=product.base_unit;applyCounterProductPrecision(product);renderCounterProductUnits(product,saved.unit||product.base_unit);$('quantity').value=saved.quantity??'1';$('note').value=saved.note||'';if(saved.evidence_file&&window.DataTransfer){try{const transfer=new DataTransfer();transfer.items.add(saved.evidence_file);$('evidenceFile').files=transfer.files}catch(_){$('assignmentHint').textContent='تمت استعادة مسودة العد؛ أعد اختيار صورة الدليل قبل الحفظ.'}}await showProductImage(product.image_url,product.id,project.id,product.catalog_product_id)}localPaused=!!saved.paused;expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');updateCounterSaveState();renderLocationNavigation();await renderCounterCart()}
433: // Pause is device-local; persist local work and stop entry without changing the server session lifecycle.
434:  async function pauseCounter(){if(!session||session.status!=='active'||member?.status!=='active'||!deviceReady){toast('لا يمكن إيقاف الإدخال مؤقتاً قبل اعتماد الجلسة والجهاز.',true);return}if(shelfUploadInProgress){toast('انتظر اكتمال حفظ صورة الرف قبل إيقاف الإدخال.',true);return}await persistCounterDraft(true);localPaused=true;expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');cameraStop('توقفت الكاميرا مؤقتاً.');updateCounterSaveState();toast('تم حفظ المسودة وإيقاف الإدخال على هذا الجهاز.')}
435: async function resumeCounter(){if(!session||session.status!=='active'||member?.status!=='active'||!deviceReady){toast('الجلسة أو العضوية أو الجهاز غير نشط؛ لا يمكن استئناف الإدخال.',true);return}await restoreCounterDraft();localPaused=false;await persistCounterDraft(false);updateCounterSaveState();await loadCounterExpectedBalance();toast('تم استئناف الإدخال على هذا الجهاز.');if(product)$('quantity').focus();else $('barcode').focus()}
436: // Clear only the unsaved IndexedDB draft; leave queued and server-committed entries untouched.
437:  async function clearCounterDraft(){if(!product&&!localPaused){toast('لا توجد مسودة حالية لمسحها.');return}if(!await confirmCounterAction({icon:'warning',title:'مسح المسودة الحالية؟',text:'سيتم إلغاء السطر غير المحفوظ فقط. لن يتم حذف أي عملية محفوظة أو بانتظار المزامنة.',confirmButtonText:'مسح المسودة',cancelButtonText:'رجوع'}))return;product=null;scannedProductCode=null;productLocationId=null;activeRecountTask=null;expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');$('productInfo').classList.add('hidden');$('emptyProduct').classList.remove('hidden');$('quantity').value='1';$('note').value='';$('evidenceFile').value='';$('saveBtn').textContent='تسجيل الكمية ومتابعة الصنف التالي';localPaused=false;await persistCounterDraft(false);updateCounterSaveState();await renderCounterCart();$('barcode').focus();toast('تم مسح المسودة الحالية فقط.')}
438: function counterLocationPath(locationId){
439:  const byId=new Map([...(allLocations||[]),...Object.values(counterCartLocations||{})].map(row=>[row.id,row]));
440:  const chain=[],visited=new Set();let current=byId.get(locationId);
441:  while(current&&!visited.has(current.id)&&chain.length<24){
442:   visited.add(current.id);
443:   const order=Math.trunc(Number(current.sort_order)||0)+2147483648;
444:   chain.push({key:String(order).padStart(10,'0')+':'+String(current.code||'').toLowerCase()+':'+current.id,name:current.name||current.code||'موقع'});
445:   current=byId.get(current.parent_id);
446:  }
447:  chain.reverse();
448:  return {key:chain.map(x=>x.key).join('/'),label:chain.map(x=>x.name).join(' / ')||byId.get(locationId)?.name||'موقع غير محدد'};
449: }
450: async function hydrateCounterCartDetails(rows,reset=false){
451:  if(reset){counterCartProducts={};counterCartImageUrls={};counterCartLocations={...Object.fromEntries((allLocations||[]).map(x=>[x.id,x]))}}
452:  const pids=[...new Set((rows||[]).map(x=>x.product_id).filter(id=>id&&!counterCartProducts[id]))];
453:  for(let offset=0;offset<pids.length;offset+=200){
454:   const {data,error}=await sb.from('count_products').select('id,sku,name,barcode,base_unit,units,image_url,catalog_product_id').in('id',pids.slice(offset,offset+200));
455:   if(error)throw error;
456:   for(const item of data||[])counterCartProducts[item.id]=item;
457:  }
458:  await hydrateCounterCartImageUrls([...new Set((rows||[]).map(x=>x.product_id).filter(Boolean))]);
459:  let frontier=[...new Set((rows||[]).map(x=>x.location_id).filter(id=>id&&!counterCartLocations[id]))];
460:  for(let depth=0;frontier.length&&depth<24;depth++){
461:   const next=[];
462:   for(let offset=0;offset<frontier.length;offset+=200){
463:    const {data,error}=await sb.from('count_locations').select('id,code,name,sort_order,parent_id')
464:     .eq('project_id',project.id).in('id',frontier.slice(offset,offset+200));
465:    if(error)throw error;
466:    for(const place of data||[]){
467:     if(!counterCartLocations[place.id])counterCartLocations[place.id]=place;
468:     if(place.parent_id&&!counterCartLocations[place.parent_id])next.push(place.parent_id);
469:    }
470:   }
471:   frontier=[...new Set(next)];
472:  }
473: }
474: 
475: async function hydrateCounterCartImageUrls(productIds){
476:  const ownersByPath=new Map();
477:  for(const productId of [...new Set(productIds||[])]){
478:   const item=counterCartProducts[productId];
479:   if(!item||Object.prototype.hasOwnProperty.call(counterCartImageUrls,productId))continue;
480:   const reference=String(item.image_url||'').trim();
481:   if(!reference){counterCartImageUrls[productId]='';continue}
482:   const external=safeExternalProductImageUrl(reference);
483:   if(external){counterCartImageUrls[productId]=external;continue}
484:   if(!isProjectProductImagePath(reference,project?.id,item.catalog_product_id)){counterCartImageUrls[productId]='';continue}
485:   if(!ownersByPath.has(reference))ownersByPath.set(reference,[]);
486:   ownersByPath.get(reference).push(productId);
487:  }
488:  const paths=[...ownersByPath.keys()];
489:  for(let offset=0;offset<paths.length;offset+=50){
490:   const batch=paths.slice(offset,offset+50);
491:   try{
492:    const {data,error}=await sb.storage.from('counting-product-images').createSignedUrls(batch,3600);
493:    if(error)throw error;
494:    const signedRows=Array.isArray(data)?data:[];
495:    const byPath=new Map(signedRows.filter(x=>x?.path).map(x=>[String(x.path),x]));
496:    batch.forEach((path,index)=>{
497:     const signed=byPath.get(path)||signedRows[index],url=String(signed?.signedUrl||signed?.signedURL||'');
498:     for(const id of ownersByPath.get(path)||[])counterCartImageUrls[id]=url;
499:    });
500:   }catch(error){
501:    console.warn('Counter result image signing failed',error);
502:    for(const path of batch)for(const id of ownersByPath.get(path)||[])counterCartImageUrls[id]='';
503:   }
504:  }
505: }
506: function renderCounterResults(){
507:  const box=$('historyList');if(!box)return;
508:  const groups=[];let active=null;
509:  for(const row of counterCartRows||[]){
510:   const place=counterLocationPath(row.location_id);
511:   const key=String(row.location_order_key||place.key||row.location_id||'~');
512:   if(!active||active.key!==key){active={key,label:place.label||'موقع غير محدد',cards:[]};groups.push(active)}
513:   const item=counterCartProducts[row.product_id]||{},name=item.name||item.sku||row.scan_code||'صنف بدون اسم';
514:   const image=counterCartImageUrls[item.id]||PRODUCT_IMAGE_FALLBACK;
515:   const barcode=item.barcode||row.scan_code||'—';
516:   const scanned=row.scan_code&&row.scan_code!==barcode&&row.scan_code!==item.sku?row.scan_code:'';
517:   const quantity=Number(row.quantity);
518:   const qtyText=Number.isFinite(quantity)?quantity.toLocaleString('ar-EG',{maximumFractionDigits:6}):'—';
519:   const countedDate=row.counted_at?new Date(row.counted_at):null;
520:   const countedAt=countedDate&&!Number.isNaN(countedDate.getTime())?countedDate.toLocaleString('ar-EG'):'—';
521:   active.cards.push(
522:    '<article class="counter-result-card" data-entry-id="'+esc(row.id)+'" data-product-id="'+esc(row.product_id)+'" data-location-id="'+esc(row.location_id||'')+'">'+
523:     '<div class="counter-result-media"><img src="'+esc(image)+'" alt="'+esc(name)+'" loading="lazy" decoding="async" onerror="this.onerror=null;this.src=\''+PRODUCT_IMAGE_FALLBACK+'\'"></div>'+
524:     '<div class="counter-result-body"><strong class="counter-result-name">'+esc(name)+'</strong>'+
525:      '<div class="counter-result-code">الباركود: '+esc(barcode)+'</div>'+
526:      (item.sku?'<div class="counter-result-code">SKU: '+esc(item.sku)+'</div>':'')+
527:      (scanned?'<div class="counter-result-code">رمز المسح: '+esc(scanned)+'</div>':'')+
528:      '<div class="counter-result-meta"><span>الوحدة: '+esc(row.unit||item.base_unit||'غير محددة')+'</span></div>'+
529:      '<div class="counter-result-qty"><strong>'+qtyText+'</strong><span>'+esc(row.unit||item.base_unit||'وحدة')+'</span></div>'+
530:      '<small class="counter-result-time">'+countedAt+'</small></div></article>'
531:   );
532:  }
533:  box.innerHTML=groups.length?groups.map(group=>
534:   '<section class="counter-result-group" data-location-group="'+esc(group.key)+'">'+
535:    '<div class="counter-result-group-head"><strong>'+esc(group.label)+'</strong><small>'+group.cards.length.toLocaleString('ar-EG')+' نتيجة</small></div>'+
536:    '<div class="counter-result-grid">'+group.cards.join('')+'</div></section>'
537:  ).join(''):(!session||!member?'<div class="muted" style="font-size:12px;text-align:center;padding:18px">لا توجد عملية جرد لعرض السجل.</div>':'<div class="muted" style="font-size:12px;text-align:center;padding:18px">لا توجد نتائج جرد محفوظة لهذه العملية بعد.</div>');
538:  const loaded=counterCartRows?.length||0,total=Number(counterCartTotal||0);
539:  $('historyRangeLabel').textContent=total?'عرض '+String(loaded)+' من '+String(total)+' إدخال':'لا توجد إدخالات بعد';
540:  const button=$('loadMoreHistoryBtn');
541:  if(button){button.disabled=!counterCartCursor||loaded>=total;button.textContent=loaded>=total?'تم تحميل النتائج':'تحميل نتائج أخرى'}
542: }
543: 
544: async function renderCounterCart(){
545:  const box=$('counterCartItems');if(!box)return;
546:  const all=await queueAll().catch(()=>[]);
547:  const pending=session&&member?all.filter(x=>x.project_id===project.id&&x.member_id===member.id&&x.device_id===deviceId&&x.session_id===session.id):[];
548:  await hydrateCounterCartDetails(pending,false);
549:  const html=[];
550:  if(product){
551:   const selected=locations.find(x=>x.id===$('location').value),place=counterLocationPath(selected?.id);
552:   html.push('<div class="counter-cart-group-title draft-group">المسودة الحالية</div>');
553:   html.push('<div class="counter-cart-item draft"><strong>'+esc(product.name||product.sku||'صنف')+'</strong><small>'+esc(place.label||'لم يحدد الموقع')+' · '+esc($('unit').value||product.base_unit)+'</small><div class="cart-qty">'+Number($('quantity').value||0).toLocaleString('ar-EG')+' '+esc($('unit').value||product.base_unit)+'</div></div>');
554:  }
555:  const pendingSorted=[...pending].sort((a,b)=>counterLocationPath(a.location_id).key.localeCompare(counterLocationPath(b.location_id).key)||String(a.created_at||'').localeCompare(String(b.created_at||''))||String(a.client_event_id||'').localeCompare(String(b.client_event_id||'')));
556:  if(pendingSorted.length){
557:   html.push('<div class="counter-cart-group-title pending-group">بانتظار المزامنة</div>');
558:   let pendingKey=null;
559:   for(const row of pendingSorted){
560:    const place=counterLocationPath(row.location_id);
561:    if(place.key!==pendingKey){html.push('<div class="counter-cart-location-heading"><span>الموقع / الرف</span><strong>'+esc(place.label)+'</strong></div>');pendingKey=place.key}
562:    const item=counterCartProducts[row.product_id]||{};
563:    html.push('<div class="counter-cart-item pending"><strong>'+esc(item.name||item.sku||row.scan_code||'عملية عد محلية')+'</strong><small>بانتظار المزامنة · '+esc(row.unit||'وحدة')+'</small><div class="cart-qty">'+Number(row.quantity||0).toLocaleString('ar-EG')+' '+esc(row.unit||'وحدة')+'</div></div>');
564:   }
565:  }
566:  let savedKey=null;
567:  for(const row of counterCartRows){
568:   const place=counterLocationPath(row.location_id),groupKey=row.location_order_key||place.key||String(row.location_id||'~');
569:   if(groupKey!==savedKey){html.push('<div class="counter-cart-location-heading"><span>الموقع / الرف</span><strong>'+esc(place.label)+'</strong></div>');savedKey=groupKey}
570:   const item=counterCartProducts[row.product_id]||{};
571:   html.push('<div class="counter-cart-item"><strong>'+esc(item.name||row.scan_code||'صنف')+'</strong><small>'+esc(item.sku||row.scan_code||'')+' · '+new Date(row.counted_at).toLocaleString('ar-EG')+'</small><div class="cart-qty">'+Number(row.quantity||0).toLocaleString('ar-EG')+' '+esc(row.unit||'وحدة')+'</div></div>');
572:  }
573:  box.innerHTML=html.join('')||'<div class="muted" style="font-size:12px;text-align:center;padding:16px">لم يتم تسجيل عمليات في هذه الجلسة بعد.</div>';
574:  const units={...counterCartServerTotalsByUnit};let localConversionError=false;
575:  const localRows=pending.map(row=>({row,item:counterCartProducts[row.product_id]}));
576:  if(product)localRows.push({row:{quantity:$('quantity').value,unit:$('unit').value||product.base_unit},item:product});
577:  for(const entry of localRows){const converted=counterQuantityToBaseUnit(entry.row,entry.item);if(!converted){localConversionError=true;continue}units[converted.unit]=(units[converted.unit]||0)+converted.quantity}
578:  counterCartLocalConversionError=localConversionError;
579:  $('cartSavedCount').textContent=Number(counterCartTotal||0).toLocaleString('ar-EG');
580:  $('cartPendingCount').textContent=String(pending.length);
581:  $('cartQuantitySummary').textContent=Object.keys(units).length?Object.entries(units).sort(([a],[b])=>a.localeCompare(b)).map(([u,q])=>Number(q).toLocaleString('ar-EG',{maximumFractionDigits:14})+' '+u).join(' · '):'—';
582:  $('cartTotalsState').textContent=counterCartTotalsError?'تعذر تحديث إجمالي السجلات المثبتة؛ المعروض حالياً يشمل الطابور والمسودة فقط.':counterCartLocalConversionError?'تعذر تحويل عملية محلية أو مسودة إلى وحدة الأساس؛ راجع بيانات وحدة الصنف قبل الاعتماد.':counterCartTotalsLoadedAt?'كل السجلات المثبتة والطابور المحلي والمسودة الحالية معروضة بوحدة الأساس لكل صنف.':'لا توجد إجماليات مثبتة محملة لهذه الجلسة بعد.';
583:  $('cartRangeLabel').textContent=counterCartTotal?'عرض '+counterCartRows.length+' من '+counterCartTotal+' إدخال':'لا توجد إدخالات بعد';
584:  $('loadMoreCartBtn').disabled=!counterCartCursor||counterCartRows.length>=counterCartTotal;
585:  $('loadMoreCartBtn').textContent=counterCartRows.length>=counterCartTotal?'تم تحميل الكل':'تحميل المزيد حسب الموقع';
586: }
587: 
588: async function loadMoreCounterCart(){
589:  if(!counterCartCursor||counterCartRows.length>=counterCartTotal||!session||!member)return;
590:  const buttons=[$('loadMoreCartBtn'),$('loadMoreHistoryBtn')].filter(Boolean);
591:  buttons.forEach(button=>{button.disabled=true;button.textContent='جارٍ التحميل…'});
592:  const cursor=counterCartCursor;
593:  const {data,error}=await sb.rpc('count_get_counter_cart_page',{
594:   p_session_id:session.id,p_device_id:deviceId,p_after_location_order_key:cursor.location_order_key,
595:   p_after_counted_at:cursor.counted_at,p_after_entry_id:cursor.id,p_limit:40
596:  });
597:  if(error){
598:   console.warn('Counter ordered cart page failed',error);toast('تعذر تحميل المزيد حسب ترتيب الموقع.',true);
599:   buttons.forEach(button=>{button.disabled=false;button.textContent='إعادة المحاولة'});return;
600:  }
```

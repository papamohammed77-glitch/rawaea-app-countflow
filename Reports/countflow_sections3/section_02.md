# Section 2: Counter Markup, Today Workspace & Installation Helpers

**Line Range:** Lines 301 to 600 (Total: 300 lines)
**Purpose:** Continues the counter's operational markup and introduces client-side state, installation controls, and device setup helpers.
**Contents:**
- HTML IDs: `#resumeCounterBtn`, `#clearCounterDraftBtn`, `#recountTasksDisclosure`, `#tab-recounts`, `#refreshRecounts`, `#recountTaskList`, `#tab-history`, `#refreshMyLogBtn`, `#myLogPendingSummary`, `#myLogCards`
- HTML/CSS classes: `.primary`, `.hidden`, `.danger`, `.counter-recount-disclosure`, `.panel`, `.row`, `.grow`, `.soft`, `.muted`, `.my-log-groups`
- JavaScript functions: `counterIsStandalone()`, `counterIsIOS()`, `updateCounterInstallControls()`, `requestCounterInstall()`, `showCounterInstallInstructions()`, `initCounterModalNavigationGuard()`, `initCounterInstall()`, `bindDeviceIdentity()`, `friendlyErrorMessage()`, `roleLabel()`

---

## Verbatim Code

`````text
301:   <button type="button" class="primary hidden" id="resumeCounterBtn">استئناف</button>
302:   <button type="button" class="danger" id="clearCounterDraftBtn">مسح المسودة</button>
303:  </div>
304: </details>
305: </div>
306: </div>
307: </div>
308: <details id="recountTasksDisclosure" class="counter-recount-disclosure"><summary>مهام إعادة العد المسندة إليّ</summary><div id="tab-recounts"><div class="panel"><div class="row"><b class="grow">مهام إعادة العد المسندة إليّ</b><button class="soft" id="refreshRecounts">تحديث</button></div><div id="recountTaskList" class="muted">جارٍ تحميل المهام…</div></div></div></details>
309: <div id="tab-history" class="hidden"><div class="panel">
310:  <div class="row"><b class="grow">سجلي</b><button type="button" class="soft" id="refreshMyLogBtn">تحديث</button></div>
311:  <div id="myLogPendingSummary"></div><div id="myLogCards" class="my-log-groups" aria-live="polite"><div class="my-log-empty">لا توجد نتائج جرد محفوظة لهذه العملية بعد.</div></div>
312: </div></div>
313: <div id="myLogDetailModal" class="my-log-modal hidden" role="presentation"><section class="my-log-dialog" role="dialog" aria-modal="true" aria-labelledby="myLogDetailTitle">
314:  <div class="my-log-dialog-head"><strong id="myLogDetailTitle">تفاصيل الصنف</strong><button type="button" class="soft" id="myLogDetailClose" aria-label="إغلاق التفاصيل">إغلاق</button></div>
315:  <div id="myLogDetailContent"></div><div class="my-log-dialog-foot"><small id="myLogDraftStatus" class="my-log-draft-status" role="status" aria-live="polite">اختر إجراءً؛ سيُنشأ حدث تصحيح مستقل.</small></div>
316: </section></div>
317:  <div id="tab-completed" class="hidden">
318:  <div id="completedOperationsPanel" class="panel">
319:   <div class="row"><b class="grow">العمليات التي أُغلقت وأُنجزت وكانت مسندة إليك</b><button type="button" class="soft" id="refreshCompletedOperations">تحديث</button></div>
320:   <div id="completedOperationsList" class="completed-operations-list" aria-live="polite"><div class="muted">جارٍ تحميل العمليات المكتملة…</div></div>
321:  </div>
322:  <div id="completedResultsPanel" class="panel hidden">
323:   <div class="row"><button type="button" class="soft" id="completedResultsBackBtn">العودة للعمليات المكتملة</button><b class="grow" id="completedResultsTitle">نتائج العملية</b></div>
324:   <p class="muted" id="completedResultsSummary">عرض تاريخي للقراءة فقط.</p>
325:   <div id="completedResultsList" class="counter-results" aria-live="polite"><div class="muted">اختر عملية لعرض نتائجها.</div></div>
326:   <div class="counter-results-footer"><small class="muted" id="completedResultsRangeLabel">لا توجد إدخالات</small><button type="button" class="soft" id="completedLoadMoreBtn" disabled>تحميل نتائج أخرى</button></div>
327:  </div>
328: </div>
329: <div id="tab-account" class="hidden">
330:  <div class="panel">
331:   <div class="row"><b class="grow">حسابي</b><span class="pill">ملف شخصي</span></div>
332:   <div class="account-profile-grid">
333:    <div><small>الاسم</small><strong id="accountName">—</strong></div>
334:    <div><small>البريد الإلكتروني</small><strong id="accountEmail">—</strong></div>
335:    <div><small>الدور</small><strong id="accountRole">—</strong></div>
336:    <div><small>حالة العضوية</small><strong id="accountMembershipStatus">—</strong></div>
337:    <div><small>المشروع</small><strong id="accountProject">—</strong></div>
338:    <div><small>حالة الجهاز</small><strong id="accountDevice">—</strong></div>
339:    <div><small>الاتصال</small><strong id="accountConnection">—</strong></div>
340:    <div><small>آخر مزامنة ناجحة على هذا الجهاز</small><strong id="accountLastSync">—</strong></div>
341:    <div><small>عمليات تنتظر المزامنة</small><strong id="accountPendingQueue">0</strong></div>
342:    <div><small>العملية المفتوحة</small><strong id="accountCurrentOperation">—</strong></div>
343:   </div>
344:   
345:   <div class="counter-install-card"><strong>تثبيت التطبيق على هذا الجهاز</strong><button type="button" class="counter-install-action" data-counter-install><i class="fa-solid fa-download" aria-hidden="true"></i><span>تثبيت التطبيق</span></button><small class="counter-install-note hidden" data-counter-install-note role="status" aria-live="polite"></small></div>
346:   <button type="button" class="danger" id="accountLogoutBtn">تسجيل الخروج</button>
347:  </div>
348: </div>
349: </div><!-- /#counterWorkbench -->
350: <nav id="counterBottomNav" class="counter-bottom-nav hidden" aria-label="التنقل الرئيسي لمسؤول الجرد">
351:  <button type="button" class="active" data-tab="today" aria-controls="todayView" aria-current="page"><i class="fa-solid fa-calendar-day" aria-hidden="true"></i><span>اليوم</span></button>
352:  <button type="button" data-tab="count" aria-controls="tab-count"><i class="fa-solid fa-barcode" aria-hidden="true"></i><span>الجرد</span></button>
353:  <button type="button" data-tab="history" aria-controls="tab-history"><i class="fa-solid fa-clipboard-list" aria-hidden="true"></i><span>سجلي</span></button>
354:  <button type="button" data-tab="completed" aria-controls="tab-completed"><i class="fa-solid fa-circle-check" aria-hidden="true"></i><span>العمليات المكتملة</span></button>
355:  <button type="button" data-tab="account" aria-controls="tab-account"><i class="fa-solid fa-user" aria-hidden="true"></i><span>حسابي</span></button>
356: </nav>
357: </section></main><div id="toast" class="toast hidden" role="status" aria-live="polite"></div>
358: <script>
359: (() => {
360: const URL=window.CF_Core.SUPABASE_URL;
361: const KEY=window.CF_Core.PUBLISHABLE_KEY;
362: const sb=window.CF_Core.createClient({auth:{persistSession:true,autoRefreshToken:true,detectSessionInUrl:true}});
363: const $=id=>document.getElementById(id);
364: let deferredCounterInstallPrompt=null;
365: let counterInstallConfirmed=false;
366: function counterIsStandalone(){
367:  return counterInstallConfirmed||!!((window.matchMedia&&window.matchMedia('(display-mode: standalone)').matches)||window.navigator.standalone===true);
368: }
369: function counterIsIOS(){
370:  const ua=window.navigator.userAgent||'';
371:  return /iPad|iPhone|iPod/.test(ua)||(window.navigator.platform==='MacIntel'&&window.navigator.maxTouchPoints>1);
372: }
373: function updateCounterInstallControls(){
374:  const installed=counterIsStandalone(),ios=counterIsIOS();
375:  const label=deferredCounterInstallPrompt?'تثبيت CountFlow':(ios?'إضافة إلى الشاشة الرئيسية':'طريقة التثبيت من المتصفح');
376:  let hint='من قائمة المتصفح اختر «تثبيت التطبيق» أو «إضافة إلى الشاشة الرئيسية».';
377:  if(ios)hint='على iPhone أو iPad: افتح قائمة المشاركة في Safari ثم اختر «إضافة إلى الشاشة الرئيسية».';
378:  if(deferredCounterInstallPrompt)hint='يمكنك تثبيت CountFlow مباشرة من المتصفح.';
379:  if(installed)hint='التطبيق مثبت ويعمل في نافذة مستقلة على هذا الجهاز.';
380:  document.querySelectorAll('[data-counter-install]').forEach(button=>{
381:   button.classList.toggle('hidden',installed);
382:   const span=button.querySelector('span');
383:   const icon=button.querySelector('i');
384:   if(span)span.textContent=label;
385:   if(icon)icon.className='fa-solid '+(deferredCounterInstallPrompt?'fa-download':'fa-mobile-screen-button');
386:  });
387:  document.querySelectorAll('[data-counter-install-note]').forEach(note=>{note.textContent=hint});
388: }
389: async function requestCounterInstall(){
390:  if(counterIsStandalone()){updateCounterInstallControls();return}
391:  if(deferredCounterInstallPrompt){
392:   const installEvent=deferredCounterInstallPrompt;
393:   deferredCounterInstallPrompt=null;
394:   updateCounterInstallControls();
395:   try{
396:    await installEvent.prompt();
397:    const choice=await installEvent.userChoice;
398:    toast(choice&&choice.outcome==='accepted'?'تم إرسال طلب تثبيت CountFlow.':'تم إلغاء التثبيت؛ يمكنك المحاولة من قائمة المتصفح.');
399:   }catch(error){
400:    console.warn('[CountFlow PWA] install prompt failed:',error);
401:    showCounterInstallInstructions();
402:   }
403:   updateCounterInstallControls();
404:   return;
405:  }
406:  showCounterInstallInstructions();
407: }
408: function showCounterInstallInstructions(){
409:  const ios=counterIsIOS();
410:  const title='تثبيت CountFlow من المتصفح';
411:  const html=ios
412:   ?'<ol dir="rtl" style="text-align:right;line-height:2;padding-inline-start:22px"><li>افتح الصفحة في متصفح Safari.</li><li>اضغط زر المشاركة.</li><li>اختر «إضافة إلى الشاشة الرئيسية» ثم «إضافة».</li></ol>'
413:   :'<p dir="rtl" style="text-align:right;line-height:2">افتح قائمة المتصفح ثم اختر «تثبيت التطبيق» أو «إضافة إلى الشاشة الرئيسية». في Chrome قد يظهر خيار التثبيت أيضاً بجوار شريط العنوان.</p>';
414:  if(window.Swal&&typeof window.Swal.fire==='function'){
415:   window.Swal.fire({title:title,html:html,icon:'info',confirmButtonText:'حسناً',customClass:{popup:'!rounded-3xl',confirmButton:'!rounded-xl !bg-blue-600 !px-8'}});
416:  }else{
417:   window.alert(ios?'في Safari: مشاركة ← إضافة إلى الشاشة الرئيسية.':'من قائمة المتصفح اختر تثبيت التطبيق أو إضافة إلى الشاشة الرئيسية.');
418:  }
419: }
420: let activeCounterModalCount=0;
421: function initCounterModalNavigationGuard(){
422:  const swal=window.Swal;
423:  if(!swal||typeof swal.fire!=='function'||swal.__counterBottomNavGuard)return;
424:  const originalFire=swal.fire;
425:  swal.fire=function(...args){
426:   const nav=$('counterBottomNav');
427:   activeCounterModalCount++;
428:   if(nav)nav.style.setProperty('pointer-events','none','important');
429:   const release=()=>{
430:    activeCounterModalCount=Math.max(0,activeCounterModalCount-1);
431:    if(nav&&activeCounterModalCount===0)nav.style.removeProperty('pointer-events');
432:   };
433:   let result;
434:   try{result=originalFire.apply(this,args)}
435:   catch(error){release();throw error}
436:   if(result&&typeof result.finally==='function')return result.finally(release);
437:   release();
438:   return result;
439:  };
440:  Object.defineProperty(swal,'__counterBottomNavGuard',{value:true});
441: }
442: function initCounterInstall(){
443:  initCounterModalNavigationGuard();
444:  updateCounterInstallControls();
445:  window.addEventListener('beforeinstallprompt',event=>{
446:   event.preventDefault();
447:   deferredCounterInstallPrompt=event;
448:   updateCounterInstallControls();
449:  });
450:  window.addEventListener('appinstalled',()=>{
451:   counterInstallConfirmed=true;
452:   deferredCounterInstallPrompt=null;
453:   updateCounterInstallControls();
454:   toast('تم تثبيت CountFlow على الجهاز.');
455:  });
456:  document.addEventListener('click',event=>{
457:   const target=event.target;
458:   const button=target&&target.closest?target.closest('[data-counter-install]'):null;
459:   if(button){event.preventDefault();requestCounterInstall()}
460:  });
461: }
462: let user=null,member=null,project=null,session=null,product=null,scannedProductCode=null,productLocationId=null,pendingSiteIntakeId=null,pendingShelfIntakeId=null,pendingIntakeDraft=null,locations=[],allLocations=[],counterSites=[],selectedCounterSiteId=null,activeCounterShelfId=null,entries=[],stream=null,cameraTarget='branch',detector=null,fallbackReader=null,zxingLoaderPromise=null,activeRecountTask=null,availableMemberships=[],assignedSessions=[],appTimersStarted=false,deviceId=null,deviceReady=false,localPaused=false,counterCartRows=[],counterCartOffset=0,counterCartCursor=null,counterCartTotal=0,counterCartProducts={},counterCartImageUrls={},counterCartLocations={},counterCartServerTotalsByUnit={},counterCartTotalsLoadedAt=null,counterCartTotalsError=false,counterCartLocalConversionError=false,fastMode=true,myLogRows=[],myLogProducts={},myLogImageUrls={},myLogLoadedFor=null,myLogSelected=null,myLogActionInFlight=false,expectedSnapshot=null,expectedRequestSeq=0,counterSearchTimer=null,counterSearchRequestSeq=0,counterSearchMatches=[],fastSavePending=false,completedOperations=[],completedSelectedSession=null,completedRows=[],completedCursor=null,completedTotal=0,completedProducts={},completedImageUrls={},completedLocations={},counterQueuePendingCount=0,counterQueueRejectedCount=0,counterBusyReasons=new Set();
463: function bindDeviceIdentity(m,p){const key='countflow-device-id:'+p.id+':'+m.id;let id=localStorage.getItem(key);if(!id){const legacy=localStorage.getItem('countflow-device-id');id=legacy||crypto.randomUUID();localStorage.setItem(key,id);if(legacy)localStorage.removeItem('countflow-device-id')}return id;}
464: const DB='countflow-offline-v1';
465: let queueReportPromise=null,queueReportRequested=false;
466: function friendlyErrorMessage(error){
467:  const raw=String(error?.message||error||'');
468:  if(/invalid login credentials|invalid credentials/i.test(raw))return 'بيانات الدخول غير صحيحة. راجع اسم المستخدم وكلمة المرور.';
469:  if(/SESSION_HAS_UNACKNOWLEDGED_DEVICE_QUEUES/i.test(raw))return 'لم تكتمل مزامنة جميع أجهزة العد بعد. افتح التطبيق عند توفر الاتصال ثم أعد المزامنة.';
470:  if(/SESSION_NOT_ACTIVE|SESSION_NOT_FOUND|session.+not.+active/i.test(raw))return 'جلسة الجرد غير نشطة حالياً. تواصل مع المشرف لمعالجة الجلسة.';
471:  if(/DEVICE_NOT_APPROVED|ACTIVE_APPROVED_DEVICE_REQUIRED|device.+(pending|revoked)/i.test(raw))return 'هذا الجهاز غير معتمد حالياً. تواصل مع المشرف لاعتماده.';
472:  if(/ASSIGNMENT_REQUIRED|LOCATION_NOT_ASSIGNED/i.test(raw))return 'هذا الموقع غير مسند إليك. اختر موقعاً من المواقع المتاحة أو تواصل مع المشرف.';
473:  if(/PRODUCT_NOT_FOUND|UNKNOWN_PRODUCT/i.test(raw))return 'لم يتم العثور على الصنف. تحقق من الباركود أو الكود ثم أعد المحاولة.';
474:  if(/network|fetch|timeout|503|502/i.test(raw))return 'تعذر الاتصال بالخدمة حالياً. احتفظنا بالعمليات على الجهاز؛ أعد المحاولة عند عودة الاتصال.';
475:  return 'تعذر إتمام العملية. راجع البيانات وحاول مرة أخرى.';
476: }
477: function roleLabel(role){return ({counter:'مندوب الجرد',supervisor:'مشرف الجرد',auditor:'مراجع / مدقق'})[role]||'عضو الفريق';}
478:  async function confirmCounterAction(options){if(!window.Swal?.fire)return false;const result=await window.Swal.fire({...options,showCancelButton:true,reverseButtons:true,focusCancel:true});return !!result.isConfirmed}
479: function toast(s,bad=false){$('toast').textContent=s;$('toast').classList.toggle('bad',!!bad);$('toast').classList.remove('hidden');setTimeout(()=>$('toast').classList.add('hidden'),3200)}
480: function id(){return crypto.randomUUID()}
481: function setCounterBusy(reason,active){if(active)counterBusyReasons.add(reason);else counterBusyReasons.delete(reason);renderCounterStatus()}
482: function renderCounterStatus(state={}){
483:  const bar=$('counterStatusBar');if(!bar)return;
484:  const online=typeof state.online==='boolean'?state.online:!!navigator.onLine;
485:  const pending=Number.isFinite(state.pending)?state.pending:counterQueuePendingCount;
486:  const rejected=Number.isFinite(state.rejected)?state.rejected:counterQueueRejectedCount;
487:  const hasDraft=typeof state.draft==='boolean'?state.draft:!!product;
488:  const syncStatus=rejected>0?'Rejected':pending>0?'Queued':hasDraft?'Draft':'Committed';
489:  const busy=counterBusyReasons.size>0||!!fastSavePending||!!cameraStarting||!!cameraLookupBusy;
490:  const paused=!!localPaused||!session||session.status!=='active'||member?.status!=='active'||!deviceReady;
491:  const sessionStatus=paused?'paused':busy?'busy':'ready';
492:  const dot=$('counterConnectionDot'),connection=$('counterConnectionLabel'),sync=$('counterSyncLabel'),sessionLabel=$('counterSessionLabel');
493:  if(dot){dot.classList.toggle('is-online',online);dot.classList.toggle('is-offline',!online)}
494:  if(connection)connection.textContent=online?'متصل':'غير متصل';
495:  if(sync){sync.textContent=syncStatus;sync.dataset.status=syncStatus}
496:  if(sessionLabel){sessionLabel.textContent=sessionStatus==='ready'?'جاهز':sessionStatus==='busy'?'مشغول':'متوقف';sessionLabel.dataset.status=sessionStatus}
497:  bar.dataset.connection=online?'online':'offline';bar.dataset.sync=syncStatus;bar.dataset.session=sessionStatus;
498:  const tab=document.querySelector('#counterBottomNav button.active')?.dataset.tab,operation=$('counterShellOperationName');
499:  if(operation)operation.textContent=tab==='completed'&&!session?'العمليات المكتملة':tab==='account'&&!session?'حسابي':(session?.name||'لا توجد عملية محددة');
500:  const site=session?counterSites.find(row=>row.id===(selectedCounterSiteId||$('counterSite')?.value||'')):null;
501:  const shelf=session?locations.find(row=>row.id===(activeCounterShelfId||$('location')?.value||'')):null;
502:  const place=$('counterShellLocation');
503:  if(place){const parts=[site?.name||site?.code,shelf?.name||shelf?.code].filter(Boolean);place.textContent=parts.join(' · ')||'لم يحدد الموقع'}
504: }
505: 
506: function db(){return new Promise((resolve,reject)=>{const r=indexedDB.open(DB,3);r.onupgradeneeded=()=>{const d=r.result;if(!d.objectStoreNames.contains('queue'))d.createObjectStore('queue',{keyPath:'client_event_id'});if(!d.objectStoreNames.contains('counter_state'))d.createObjectStore('counter_state',{keyPath:'key'});if(!d.objectStoreNames.contains('queue_meta'))d.createObjectStore('queue_meta',{keyPath:'key'})};r.onsuccess=()=>resolve(r.result);r.onerror=()=>reject(r.error)})}
507: async function queuePut(x){const value={...x,created_at:x.created_at||new Date().toISOString()};const d=await db();await new Promise((ok,no)=>{const t=d.transaction(['queue','queue_meta'],'readwrite'),meta=t.objectStore('queue_meta'),request=meta.get('queue-order');request.onsuccess=()=>{const current=Math.max(0,Number(request.result?.value)||0),prior=Math.max(0,Number(value.queue_order)||0),order=prior||current+1;meta.put({key:'queue-order',value:Math.max(current,order)});t.objectStore('queue').put({...value,queue_order:order})};request.onerror=()=>no(request.error);t.oncomplete=ok;t.onerror=()=>no(t.error)});d.close();await queueCount()}
508: async function queueAll(){const d=await db();const a=await new Promise((ok,no)=>{const r=d.transaction('queue').objectStore('queue').getAll();r.onsuccess=()=>ok(r.result);r.onerror=()=>no(r.error)});d.close();return a}
509: async function queueDelete(key){const d=await db();await new Promise(ok=>{const t=d.transaction('queue','readwrite');t.objectStore('queue').delete(key);t.oncomplete=ok});d.close()}
510: function counterStateKey(){return project?.id&&session?.id&&member?.id&&deviceId?[project.id,session.id,member.id,deviceId].join(':'):null}
511: async function counterStateGet(){const key=counterStateKey();if(!key)return null;const d=await db();const value=await new Promise((ok,no)=>{const r=d.transaction('counter_state').objectStore('counter_state').get(key);r.onsuccess=()=>ok(r.result||null);r.onerror=()=>no(r.error)});d.close();return value}
512: async function counterStatePut(value){const key=counterStateKey();if(!key)return;const d=await db();await new Promise((ok,no)=>{const t=d.transaction('counter_state','readwrite');t.objectStore('counter_state').put({...value,key,project_id:project.id,session_id:session.id,member_id:member.id,device_id:deviceId,updated_at:new Date().toISOString()});t.oncomplete=ok;t.onerror=()=>no(t.error)});d.close()}
513: async function counterStateDelete(){const key=counterStateKey();if(!key)return;const d=await db();await new Promise((ok,no)=>{const t=d.transaction('counter_state','readwrite');t.objectStore('counter_state').delete(key);t.oncomplete=ok;t.onerror=()=>no(t.error)});d.close()}
514: function updateCounterSaveState(){const paused=!!localPaused,allowed=session?.status==='active'&&member?.status==='active'&&deviceReady&&!paused;
515:  if($('counterNoSessionHint'))$('counterNoSessionHint').classList.toggle('hidden',!!session);
516:  if($('recountTasksDisclosure'))$('recountTasksDisclosure').classList.toggle('hidden',document.querySelector('#counterBottomNav button[data-tab="count"]')?.classList.contains('active')!==true);
517:  $('saveBtn').disabled=!allowed;
518:  const workflowBlocked=!session||session.status!=='active'||member?.status!=='active'||paused;
519:  ['counterSite','branchBarcodeInput','branchFindBtn','branchCameraBtn','shelfBarcodeInput','shelfFindBtn','shelfCameraBtn','itemBarcodeInput','itemFindBtn','itemCameraBtn','fastMode','location','unit','pendingIntakeUnit','quantity','note','plus','minus','evidenceFile'].forEach(key=>{const node=$(key);if(node)node.disabled=workflowBlocked});
520:  updateCounterFastScanUI();updateCounterScanSequenceUI();
521:  const beforeStart=session?.status==='planned';
522:  // Planned operations keep every navigation destination available, but all count-entry controls remain locked.
523:  if(beforeStart)$('saveBtn').disabled=true;
524:  $('pauseCounterBtn').classList.toggle('hidden',paused);
525:  $('resumeCounterBtn').classList.toggle('hidden',!paused);
526:  $('counterPausedNote').classList.add('hidden');
527:  // LVE-2026-12-09: removed stale reference to the deleted cart-only status node.
528:  $('pauseCounterBtn').disabled=!session||session.status!=='active'||member?.status!=='active'||!deviceReady;
529:  $('resumeCounterBtn').disabled=!session||session.status!=='active'||member?.status!=='active'||!deviceReady;
530:  renderCounterStatus();
531: }
532: async function persistCounterDraft(paused=localPaused){
533:  if(!counterStateKey()){renderCounterStatus();return}
534:  const file=$('evidenceFile')?.files?.[0]||null;
535:  await counterStatePut({paused:!!paused,fast_mode:!!fastMode,product:product?JSON.parse(JSON.stringify(product)):null,scanned_product_code:scannedProductCode,product_location_id:productLocationId,
536:   location_id:$('location')?.value||null,site_location_id:selectedCounterSiteId||$('counterSite')?.value||null,
537:   branch_barcode_value:$('branchBarcodeInput')?.value||'',shelf_barcode_value:$('shelfBarcodeInput')?.value||'',item_barcode_value:$('itemBarcodeInput')?.value||'',
538:   unit:$('unit')?.value||null,quantity:$('quantity')?.value||'1',note:$('note')?.value||'',evidence_file:file,
539:   pending_site_intake_id:pendingSiteIntakeId,pending_shelf_intake_id:pendingShelfIntakeId,pending_intake_draft:pendingIntakeDraft?JSON.parse(JSON.stringify(pendingIntakeDraft)):null,pending_intake_unit:$('pendingIntakeUnit')?.value||''});
540:  renderCounterStatus();
541: }
542: async function restoreCounterDraft(){
543:  const saved=await counterStateGet();
544:  if(!saved){localPaused=false;fastMode=true;productLocationId=null;activeCounterShelfId=null;pendingSiteIntakeId=null;pendingShelfIntakeId=null;pendingIntakeDraft=null;clearCounterExpectedBalance();updateCounterSaveState();updateCounterScanSequenceUI();return}
545:  pendingSiteIntakeId=saved.pending_site_intake_id||null;pendingShelfIntakeId=saved.pending_shelf_intake_id||null;pendingIntakeDraft=saved.pending_intake_draft?JSON.parse(JSON.stringify(saved.pending_intake_draft)):null;fastMode=saved.fast_mode!==false;
546:  $('branchBarcodeInput').value=saved.branch_barcode_value||'';$('shelfBarcodeInput').value=saved.shelf_barcode_value||'';$('itemBarcodeInput').value=saved.item_barcode_value||'';
547:  const savedSite=counterSites.find(row=>row.id===(saved.site_location_id||''));
548:  if(savedSite){selectedCounterSiteId=savedSite.id;$('counterSite').value=savedSite.id;if(!$('branchBarcodeInput').value)$('branchBarcodeInput').value=savedSite.code||savedSite.name||'';renderCounterShelves()}
549:  const savedLocation=locations.find(row=>row.id===saved.location_id);
550:  if(savedLocation){const site=counterSites.find(row=>counterIsDescendantOf(savedLocation.id,row.id));if(site){selectedCounterSiteId=site.id;$('counterSite').value=site.id;if(!$('branchBarcodeInput').value)$('branchBarcodeInput').value=site.code||site.name||'';renderCounterShelves(savedLocation.id);$('location').value=savedLocation.id;activeCounterShelfId=savedLocation.id;if(!$('shelfBarcodeInput').value)$('shelfBarcodeInput').value=savedLocation.code||savedLocation.name||''}}
551:  if(saved.product&&saved.product.id&&getCounterScanSequenceState()===2){
552:   product=saved.product;productLocationId=saved.product_location_id||saved.location_id||null;scannedProductCode=saved.scanned_product_code||null;
553:   const savedUnit=String(saved.unit||product.base_unit||'').trim(),baseUnit=String(product.base_unit||'').trim();
554:   if(fastMode&&savedUnit&&baseUnit&&savedUnit.toLocaleLowerCase()!==baseUnit.toLocaleLowerCase()){fastMode=false;$('assignmentHint').textContent='تم استرجاع مسودة قديمة بوحدة بديلة؛ أوقفنا Fast Scan لهذه المسودة للحفاظ على معنى الكمية. أكملها أو امسحها قبل العودة إلى المسح السريع.'}
555:   $('emptyProduct').classList.add('hidden');$('productInfo').classList.remove('hidden');$('productName').textContent=product.name||product.sku||product.barcode||'صنف بدون اسم';
556:   $('productMeta').textContent=(product.sku||'بدون SKU')+' · '+(product.barcode||'بدون باركود')+' · '+(product.category||'');$('productUnit').textContent=product.base_unit;applyCounterProductPrecision(product);renderCounterProductUnits(product,fastMode?baseUnit:savedUnit);
557:   $('quantity').value=saved.quantity??'1';$('note').value=saved.note||'';
558:   if(saved.evidence_file&&window.DataTransfer){try{const transfer=new DataTransfer();transfer.items.add(saved.evidence_file);$('evidenceFile').files=transfer.files}catch(_){$('assignmentHint').textContent='تمت استعادة مسودة العد؛ أعد اختيار صورة الدليل قبل الحفظ.'}}
559:   await showProductImage(product.image_url,product.id,project.id,product.catalog_product_id);
560:  }else if(saved.pending_intake_draft){
561:   product=saved.product||{id:null,name:'صنف غير معروف',barcode:saved.pending_intake_draft.scan_code,base_unit:'',units:[],category:'غير مسجل'};
562:   renderPendingIntakeDraft(saved.pending_intake_draft);$('quantity').value=saved.quantity??saved.pending_intake_draft.quantity??'1';$('note').value=saved.note||saved.pending_intake_draft.note||'';$('pendingIntakeUnit').value=saved.pending_intake_unit||saved.pending_intake_draft.unit||'وحدة';
563:  }else if(saved.product?.id){$('assignmentHint').textContent='تم العثور على مسودة صنف دون سياق موقع ورف صالحين ضمن الإسناد الحالي. أكمل اختيار الموقع والرف قبل استعادتها.'}
564:  if(saved.pending_intake_draft&&saved.product?.id){renderPendingIntakeDraft(saved.pending_intake_draft);$('quantity').value=saved.quantity??saved.pending_intake_draft.quantity??'1';$('note').value=saved.note||saved.pending_intake_draft.note||''}
565:  localPaused=!!saved.paused;expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');updateCounterSaveState();updateCounterFastScanUI(product);updateCounterScanSequenceUI();renderLocationNavigation();
566: }
567: // Pause is device-local; persist local work and stop entry without changing the server session lifecycle.
568:  async function pauseCounter(){if(!session||session.status!=='active'||member?.status!=='active'||!deviceReady){toast('لا يمكن إيقاف الإدخال مؤقتاً قبل اعتماد الجلسة والجهاز.',true);return}if(shelfUploadInProgress){toast('انتظر اكتمال حفظ صورة الرف قبل إيقاف الإدخال.',true);return}await persistCounterDraft(true);localPaused=true;expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');cameraStop('توقفت الكاميرا مؤقتاً.');updateCounterSaveState();toast('تم حفظ المسودة وإيقاف الإدخال على هذا الجهاز.')}
569: async function resumeCounter(){if(!session||session.status!=='active'||member?.status!=='active'||!deviceReady){toast('الجلسة أو العضوية أو الجهاز غير نشط؛ لا يمكن استئناف الإدخال.',true);return}await restoreCounterDraft();localPaused=false;await persistCounterDraft(false);updateCounterSaveState();await loadCounterExpectedBalance();toast('تم استئناف الإدخال على هذا الجهاز.');if(product)$('quantity').focus();else activeBarcodeInput()?.focus()}
570: // Clear only the unsaved IndexedDB draft; leave queued and server-committed entries untouched.
571:  async function clearCounterDraft(){if(!product&&!localPaused&&!pendingIntakeDraft){toast('لا توجد مسودة حالية لمسحها.');return}if(!await confirmCounterAction({icon:'warning',title:'مسح المسودة الحالية؟',text:'سيتم إلغاء السطر غير المحفوظ فقط. لن يتم حذف أي طلب مجهول محفوظ أو عملية بانتظار المزامنة.',confirmButtonText:'مسح المسودة',cancelButtonText:'رجوع'}))return;product=null;pendingIntakeDraft=null;scannedProductCode=null;productLocationId=null;activeRecountTask=null;expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');$('productInfo').classList.add('hidden');$('productInfo').classList.remove('cf-unknown-product');$('emptyProduct').classList.remove('hidden');$('pendingUnitField').classList.add('hidden');$('unitField').classList.remove('hidden');$('quantity').value='1';$('note').value='';$('pendingIntakeUnit').value='';$('evidenceFile').value='';$('saveBtn').textContent='تسجيل الكمية ومتابعة الصنف التالي';$('saveBtn').classList.remove('cf-pending-save');localPaused=false;await persistCounterDraft(false);updateCounterSaveState();activeBarcodeInput()?.focus();toast('تم مسح المسودة الحالية فقط.')}
572: async function finishCounterShelf(){
573:  if(getCounterScanSequenceState()!==2)return false;if(product||pendingIntakeDraft){toast('احفظ الصنف الحالي أو امسح مسودته قبل إنهاء الرف.',true);return false}if(shelfUploadInProgress){toast('انتظر اكتمال حفظ صورة الرف قبل إنهاء الرف.',true);return false}
574:  $('location').value='';activeCounterShelfId=null;productLocationId=null;pendingShelfIntakeId=null;$('shelfBarcodeInput').value='';$('itemBarcodeInput').value='';clearCounterExpectedBalance();clearCounterSmartSearch();renderCounterShelves();updateCounterScanSequenceUI();renderLocationNavigation();updateShelfCameraAvailability();await persistCounterDraft();toast('Finished shelf. Scan the next shelf barcode.');if(!stream)activeBarcodeInput()?.focus();return true;
575: }
576: async function changeCounterLocation(){
577:  if(getCounterScanSequenceState()===0)return false;if(product||pendingIntakeDraft){toast('احفظ الصنف الحالي أو امسح مسودته قبل تغيير الموقع.',true);return false}if(shelfUploadInProgress){toast('انتظر اكتمال حفظ صورة الرف قبل تغيير الموقع.',true);return false}
578:  $('counterSite').value='';selectedCounterSiteId=null;$('location').value='';activeCounterShelfId=null;productLocationId=null;pendingSiteIntakeId=null;pendingShelfIntakeId=null;$('branchBarcodeInput').value='';$('shelfBarcodeInput').value='';$('itemBarcodeInput').value='';clearCounterExpectedBalance();clearCounterSmartSearch();renderCounterShelves();updateCounterScanSequenceUI();renderLocationNavigation();updateShelfCameraAvailability();await persistCounterDraft();toast('Location cleared. Scan a location barcode.');if(!stream)activeBarcodeInput()?.focus();return true;
579: }
580: function counterLocationPath(locationId){
581:  const byId=new Map((allLocations||[]).map(row=>[row.id,row]));
582:  const chain=[],visited=new Set();let current=byId.get(locationId);
583:  while(current&&!visited.has(current.id)&&chain.length<24){
584:   visited.add(current.id);const rank=Math.trunc(Number(current.sort_order)||0)+2147483648;
585:   chain.push({key:String(rank).padStart(10,'0')+':'+String(current.code||'').toLowerCase()+':'+current.id,name:current.name||current.code||'موقع'});
586:   current=byId.get(current.parent_id);
587:  }
588:  chain.reverse();return {key:chain.map(row=>row.key).join('/'),label:chain.map(row=>row.name).join(' / ')||'موقع غير محدد'};
589: }
590: function deviceQueueRows(all){
591:  if(!member||!project)return all;
592:  return all.filter(x=>x.project_id===project.id&&x.member_id===member.id&&x.device_id===deviceId);
593: }
594: async function reportDeviceQueue(){
595:  if(!navigator.onLine||!session||!member||!project||!deviceId||!['active','paused','review'].includes(session.status))return null;
596:  queueReportRequested=true;
597:  if(queueReportPromise)return queueReportPromise;
598:  queueReportPromise=(async()=>{
599:   let latest=null;
600:   while(queueReportRequested){
`````

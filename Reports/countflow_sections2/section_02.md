# Section 2: Counter Markup, Navigation & Install Controls

**Line Range:** Lines 301 to 600 (Total: 300 lines)
**Purpose:** Contains the remaining counter navigation markup and the opening JavaScript for install, modal and device setup.
**Contents:**
- Counter tabs and bottom navigation markup
- Script initialization and application globals
- PWA install detection, prompts and install controls
- Modal navigation guard and install event handling

---

## Verbatim Code

```text
301:  <div class="loc-nav-top hidden" aria-hidden="true"><span class="loc-nav-label">الموقع النشط</span><strong id="locBreadcrumb" class="loc-nav-path">لم يتم تحديد موقع</strong></div>
302:  <details class="loc-nav-more">
303:   <summary>تغيير الموقع من القائمة</summary>
304:   <span class="loc-nav-label">المواقع في المستوى نفسه</span><div id="locSiblings" class="loc-chips"><span class="loc-empty">لا توجد مواقع مجاورة</span></div>
305:   <span class="loc-nav-label">المواقع الفرعية</span><div id="locChildren" class="loc-chips"><span class="loc-empty">لا توجد مواقع فرعية محددة</span></div>
306:  </details>
307: </div></div>
308: <div class="panel" id="productPanel"><div class="muted">الصنف المحدد</div><div class="muted" style="padding:22px 0;text-align:center" id="emptyProduct">لا يوجد صنف محدد.</div><div id="productInfo" class="hidden"><div class="product"><img id="productImage" alt=""><div class="grow"><div class="itemtitle" id="productName"></div><small class="muted" id="productMeta"></small></div><span class="tag" id="productUnit"></span></div><div class="field" id="unitField"><label for="unit">وحدة العد</label><select id="unit" aria-label="وحدة العد"></select><small id="unitConversionHint" class="muted" role="status" aria-live="polite"></small></div><div class="field hidden cf-unknown-intake" id="pendingUnitField"><label for="pendingIntakeUnit">الوحدة الميدانية (تستكمل إداريًا)</label><input id="pendingIntakeUnit" maxlength="40" placeholder="مثال: قطعة، كرتونة، كيلو" autocomplete="off"><small>يُحفظ النص كما أدخله العداد، ولا يدخل الرصيد المعتمد قبل اعتماد الصنف.</small></div><div id="expectedPanel" class="counter-expected hidden" aria-live="polite"><div><small>الرصيد المتوقع (للمراجعة فقط)</small><strong id="expectedValue">—</strong></div></div><div class="field"><label>الكمية المعدودة</label><div class="qty"><button class="soft" id="minus">−</button><input id="quantity" type="number" inputmode="decimal" min="0" step="any" value="1"><button class="soft" id="plus">+</button></div></div><details class="counter-optional-fields"><summary>تفاصيل إضافية (اختياري)</summary><div class="field"><label>ملاحظة</label><input id="note" placeholder="حالة العبوة أو ملاحظة..."></div><div class="field"><label>صورة دليل العد (حتى 5MB)</label><input id="evidenceFile" type="file" accept="image/jpeg,image/png,image/webp" capture="environment"></div></details><button class="primary" style="width:100%;padding:16px" id="saveBtn">تسجيل الكمية ومتابعة الصنف التالي</button></div></div>
309: <details class="counter-session-controls">
310:  <summary>إدارة الجلسة</summary>
311:  <div id="counterPausedNote" class="counter-paused-note hidden" role="status">الإدخال متوقف مؤقتاً.</div>
312:  <div class="counter-session-actions">
313:   <button type="button" class="dark" id="pauseCounterBtn">إيقاف مؤقت</button>
314:   <button type="button" class="primary hidden" id="resumeCounterBtn">استئناف</button>
315:   <button type="button" class="danger" id="clearCounterDraftBtn">مسح المسودة</button>
316:  </div>
317: </details>
318: </div>
319: </div>
320: </div>
321: <details id="recountTasksDisclosure" class="counter-recount-disclosure"><summary>مهام إعادة العد المسندة إليّ</summary><div id="tab-recounts"><div class="panel"><div class="row"><b class="grow">مهام إعادة العد المسندة إليّ</b><button class="soft" id="refreshRecounts">تحديث</button></div><div id="recountTaskList" class="muted">جارٍ تحميل المهام…</div></div></div></details>
322: <div id="tab-history" class="hidden"><div class="panel">
323:  <div class="row"><b class="grow">سجلي</b><button type="button" class="soft" id="refreshMyLogBtn">تحديث</button></div>
324:  <div id="myLogPendingSummary"></div><div id="myLogCards" class="my-log-groups" aria-live="polite"><div class="my-log-empty">لا توجد نتائج جرد محفوظة لهذه العملية بعد.</div></div>
325: </div></div>
326: <div id="myLogDetailModal" class="my-log-modal hidden" role="presentation"><section class="my-log-dialog" role="dialog" aria-modal="true" aria-labelledby="myLogDetailTitle">
327:  <div class="my-log-dialog-head"><strong id="myLogDetailTitle">تفاصيل الصنف</strong><button type="button" class="soft" id="myLogDetailClose" aria-label="إغلاق التفاصيل">إغلاق</button></div>
328:  <div id="myLogDetailContent"></div><div class="my-log-dialog-foot"><small id="myLogDraftStatus" class="my-log-draft-status" role="status" aria-live="polite">اختر إجراءً؛ سيُنشأ حدث تصحيح مستقل.</small></div>
329: </section></div>
330:  <div id="tab-completed" class="hidden">
331:  <div id="completedOperationsPanel" class="panel">
332:   <div class="row"><b class="grow">العمليات التي أُغلقت وأُنجزت وكانت مسندة إليك</b><button type="button" class="soft" id="refreshCompletedOperations">تحديث</button></div>
333:   <div id="completedOperationsList" class="completed-operations-list" aria-live="polite"><div class="muted">جارٍ تحميل العمليات المكتملة…</div></div>
334:  </div>
335:  <div id="completedResultsPanel" class="panel hidden">
336:   <div class="row"><button type="button" class="soft" id="completedResultsBackBtn">العودة للعمليات المكتملة</button><b class="grow" id="completedResultsTitle">نتائج العملية</b></div>
337:   <p class="muted" id="completedResultsSummary">عرض تاريخي للقراءة فقط.</p>
338:   <div id="completedResultsList" class="counter-results" aria-live="polite"><div class="muted">اختر عملية لعرض نتائجها.</div></div>
339:   <div class="counter-results-footer"><small class="muted" id="completedResultsRangeLabel">لا توجد إدخالات</small><button type="button" class="soft" id="completedLoadMoreBtn" disabled>تحميل نتائج أخرى</button></div>
340:  </div>
341: </div>
342: <div id="tab-account" class="hidden">
343:  <div class="panel">
344:   <div class="row"><b class="grow">حسابي</b><span class="pill">ملف شخصي</span></div>
345:   <div class="account-profile-grid">
346:    <div><small>الاسم</small><strong id="accountName">—</strong></div>
347:    <div><small>البريد الإلكتروني</small><strong id="accountEmail">—</strong></div>
348:    <div><small>الدور</small><strong id="accountRole">—</strong></div>
349:    <div><small>حالة العضوية</small><strong id="accountMembershipStatus">—</strong></div>
350:    <div><small>المشروع</small><strong id="accountProject">—</strong></div>
351:    <div><small>حالة الجهاز</small><strong id="accountDevice">—</strong></div>
352:    <div><small>الاتصال</small><strong id="accountConnection">—</strong></div>
353:    <div><small>آخر مزامنة ناجحة على هذا الجهاز</small><strong id="accountLastSync">—</strong></div>
354:    <div><small>عمليات تنتظر المزامنة</small><strong id="accountPendingQueue">0</strong></div>
355:    <div><small>العملية المفتوحة</small><strong id="accountCurrentOperation">—</strong></div>
356:   </div>
357:   
358:   <div class="counter-install-card"><strong>تثبيت التطبيق على هذا الجهاز</strong><button type="button" class="counter-install-action" data-counter-install><i class="fa-solid fa-download" aria-hidden="true"></i><span>تثبيت التطبيق</span></button><small class="counter-install-note hidden" data-counter-install-note role="status" aria-live="polite"></small></div>
359:   <button type="button" class="danger" id="accountLogoutBtn">تسجيل الخروج</button>
360:  </div>
361: </div>
362: </div><!-- /#counterWorkbench -->
363: <nav id="counterBottomNav" class="counter-bottom-nav hidden" aria-label="التنقل الرئيسي لمسؤول الجرد">
364:  <button type="button" class="active" data-tab="today" aria-controls="todayView" aria-current="page"><i class="fa-solid fa-calendar-day" aria-hidden="true"></i><span>اليوم</span></button>
365:  <button type="button" data-tab="count" aria-controls="tab-count"><i class="fa-solid fa-barcode" aria-hidden="true"></i><span>الجرد</span></button>
366:  <button type="button" data-tab="history" aria-controls="tab-history"><i class="fa-solid fa-clipboard-list" aria-hidden="true"></i><span>سجلي</span></button>
367:  <button type="button" data-tab="completed" aria-controls="tab-completed"><i class="fa-solid fa-circle-check" aria-hidden="true"></i><span>العمليات المكتملة</span></button>
368:  <button type="button" data-tab="account" aria-controls="tab-account"><i class="fa-solid fa-user" aria-hidden="true"></i><span>حسابي</span></button>
369: </nav>
370: </section></main><div id="toast" class="toast hidden" role="status" aria-live="polite"></div>
371: <script>
372: (() => {
373: const URL=window.CF_Core.SUPABASE_URL;
374: const KEY=window.CF_Core.PUBLISHABLE_KEY;
375: const sb=window.CF_Core.createClient({auth:{persistSession:true,autoRefreshToken:true,detectSessionInUrl:true}});
376: const $=id=>document.getElementById(id);
377: let deferredCounterInstallPrompt=null;
378: let counterInstallConfirmed=false;
379: function counterIsStandalone(){
380:  return counterInstallConfirmed||!!((window.matchMedia&&window.matchMedia('(display-mode: standalone)').matches)||window.navigator.standalone===true);
381: }
382: function counterIsIOS(){
383:  const ua=window.navigator.userAgent||'';
384:  return /iPad|iPhone|iPod/.test(ua)||(window.navigator.platform==='MacIntel'&&window.navigator.maxTouchPoints>1);
385: }
386: function updateCounterInstallControls(){
387:  const installed=counterIsStandalone(),ios=counterIsIOS();
388:  const label=deferredCounterInstallPrompt?'تثبيت CountFlow':(ios?'إضافة إلى الشاشة الرئيسية':'طريقة التثبيت من المتصفح');
389:  let hint='من قائمة المتصفح اختر «تثبيت التطبيق» أو «إضافة إلى الشاشة الرئيسية».';
390:  if(ios)hint='على iPhone أو iPad: افتح قائمة المشاركة في Safari ثم اختر «إضافة إلى الشاشة الرئيسية».';
391:  if(deferredCounterInstallPrompt)hint='يمكنك تثبيت CountFlow مباشرة من المتصفح.';
392:  if(installed)hint='التطبيق مثبت ويعمل في نافذة مستقلة على هذا الجهاز.';
393:  document.querySelectorAll('[data-counter-install]').forEach(button=>{
394:   button.classList.toggle('hidden',installed);
395:   const span=button.querySelector('span');
396:   const icon=button.querySelector('i');
397:   if(span)span.textContent=label;
398:   if(icon)icon.className='fa-solid '+(deferredCounterInstallPrompt?'fa-download':'fa-mobile-screen-button');
399:  });
400:  document.querySelectorAll('[data-counter-install-note]').forEach(note=>{note.textContent=hint});
401: }
402: async function requestCounterInstall(){
403:  if(counterIsStandalone()){updateCounterInstallControls();return}
404:  if(deferredCounterInstallPrompt){
405:   const installEvent=deferredCounterInstallPrompt;
406:   deferredCounterInstallPrompt=null;
407:   updateCounterInstallControls();
408:   try{
409:    await installEvent.prompt();
410:    const choice=await installEvent.userChoice;
411:    toast(choice&&choice.outcome==='accepted'?'تم إرسال طلب تثبيت CountFlow.':'تم إلغاء التثبيت؛ يمكنك المحاولة من قائمة المتصفح.');
412:   }catch(error){
413:    console.warn('[CountFlow PWA] install prompt failed:',error);
414:    showCounterInstallInstructions();
415:   }
416:   updateCounterInstallControls();
417:   return;
418:  }
419:  showCounterInstallInstructions();
420: }
421: function showCounterInstallInstructions(){
422:  const ios=counterIsIOS();
423:  const title='تثبيت CountFlow من المتصفح';
424:  const html=ios
425:   ?'<ol dir="rtl" style="text-align:right;line-height:2;padding-inline-start:22px"><li>افتح الصفحة في متصفح Safari.</li><li>اضغط زر المشاركة.</li><li>اختر «إضافة إلى الشاشة الرئيسية» ثم «إضافة».</li></ol>'
426:   :'<p dir="rtl" style="text-align:right;line-height:2">افتح قائمة المتصفح ثم اختر «تثبيت التطبيق» أو «إضافة إلى الشاشة الرئيسية». في Chrome قد يظهر خيار التثبيت أيضاً بجوار شريط العنوان.</p>';
427:  if(window.Swal&&typeof window.Swal.fire==='function'){
428:   window.Swal.fire({title:title,html:html,icon:'info',confirmButtonText:'حسناً',customClass:{popup:'!rounded-3xl',confirmButton:'!rounded-xl !bg-blue-600 !px-8'}});
429:  }else{
430:   window.alert(ios?'في Safari: مشاركة ← إضافة إلى الشاشة الرئيسية.':'من قائمة المتصفح اختر تثبيت التطبيق أو إضافة إلى الشاشة الرئيسية.');
431:  }
432: }
433: let activeCounterModalCount=0;
434: function initCounterModalNavigationGuard(){
435:  const swal=window.Swal;
436:  if(!swal||typeof swal.fire!=='function'||swal.__counterBottomNavGuard)return;
437:  const originalFire=swal.fire;
438:  swal.fire=function(...args){
439:   const nav=$('counterBottomNav');
440:   activeCounterModalCount++;
441:   if(nav)nav.style.setProperty('pointer-events','none','important');
442:   const release=()=>{
443:    activeCounterModalCount=Math.max(0,activeCounterModalCount-1);
444:    if(nav&&activeCounterModalCount===0)nav.style.removeProperty('pointer-events');
445:   };
446:   let result;
447:   try{result=originalFire.apply(this,args)}
448:   catch(error){release();throw error}
449:   if(result&&typeof result.finally==='function')return result.finally(release);
450:   release();
451:   return result;
452:  };
453:  Object.defineProperty(swal,'__counterBottomNavGuard',{value:true});
454: }
455: function initCounterInstall(){
456:  initCounterModalNavigationGuard();
457:  updateCounterInstallControls();
458:  window.addEventListener('beforeinstallprompt',event=>{
459:   event.preventDefault();
460:   deferredCounterInstallPrompt=event;
461:   updateCounterInstallControls();
462:  });
463:  window.addEventListener('appinstalled',()=>{
464:   counterInstallConfirmed=true;
465:   deferredCounterInstallPrompt=null;
466:   updateCounterInstallControls();
467:   toast('تم تثبيت CountFlow على الجهاز.');
468:  });
469:  document.addEventListener('click',event=>{
470:   const target=event.target;
471:   const button=target&&target.closest?target.closest('[data-counter-install]'):null;
472:   if(button){event.preventDefault();requestCounterInstall()}
473:  });
474: }
475: let user=null,member=null,project=null,session=null,product=null,scannedProductCode=null,productLocationId=null,pendingSiteIntakeId=null,pendingShelfIntakeId=null,pendingIntakeDraft=null,locations=[],allLocations=[],counterSites=[],selectedCounterSiteId=null,activeCounterShelfId=null,entries=[],stream=null,detector=null,fallbackReader=null,zxingLoaderPromise=null,activeRecountTask=null,availableMemberships=[],assignedSessions=[],appTimersStarted=false,deviceId=null,deviceReady=false,localPaused=false,counterCartRows=[],counterCartOffset=0,counterCartCursor=null,counterCartTotal=0,counterCartProducts={},counterCartImageUrls={},counterCartLocations={},counterCartServerTotalsByUnit={},counterCartTotalsLoadedAt=null,counterCartTotalsError=false,counterCartLocalConversionError=false,fastMode=true,myLogRows=[],myLogProducts={},myLogImageUrls={},myLogLoadedFor=null,myLogSelected=null,myLogActionInFlight=false,expectedSnapshot=null,expectedRequestSeq=0,counterSearchTimer=null,counterSearchRequestSeq=0,counterSearchMatches=[],fastSavePending=false,completedOperations=[],completedSelectedSession=null,completedRows=[],completedCursor=null,completedTotal=0,completedProducts={},completedImageUrls={},completedLocations={},counterQueuePendingCount=0,counterQueueRejectedCount=0,counterBusyReasons=new Set();
476: function bindDeviceIdentity(m,p){const key='countflow-device-id:'+p.id+':'+m.id;let id=localStorage.getItem(key);if(!id){const legacy=localStorage.getItem('countflow-device-id');id=legacy||crypto.randomUUID();localStorage.setItem(key,id);if(legacy)localStorage.removeItem('countflow-device-id')}return id;}
477: const DB='countflow-offline-v1';
478: let queueReportPromise=null,queueReportRequested=false;
479: function friendlyErrorMessage(error){
480:  const raw=String(error?.message||error||'');
481:  if(/invalid login credentials|invalid credentials/i.test(raw))return 'بيانات الدخول غير صحيحة. راجع اسم المستخدم وكلمة المرور.';
482:  if(/SESSION_HAS_UNACKNOWLEDGED_DEVICE_QUEUES/i.test(raw))return 'لم تكتمل مزامنة جميع أجهزة العد بعد. افتح التطبيق عند توفر الاتصال ثم أعد المزامنة.';
483:  if(/SESSION_NOT_ACTIVE|SESSION_NOT_FOUND|session.+not.+active/i.test(raw))return 'جلسة الجرد غير نشطة حالياً. تواصل مع المشرف لمعالجة الجلسة.';
484:  if(/DEVICE_NOT_APPROVED|ACTIVE_APPROVED_DEVICE_REQUIRED|device.+(pending|revoked)/i.test(raw))return 'هذا الجهاز غير معتمد حالياً. تواصل مع المشرف لاعتماده.';
485:  if(/ASSIGNMENT_REQUIRED|LOCATION_NOT_ASSIGNED/i.test(raw))return 'هذا الموقع غير مسند إليك. اختر موقعاً من المواقع المتاحة أو تواصل مع المشرف.';
486:  if(/PRODUCT_NOT_FOUND|UNKNOWN_PRODUCT/i.test(raw))return 'لم يتم العثور على الصنف. تحقق من الباركود أو الكود ثم أعد المحاولة.';
487:  if(/network|fetch|timeout|503|502/i.test(raw))return 'تعذر الاتصال بالخدمة حالياً. احتفظنا بالعمليات على الجهاز؛ أعد المحاولة عند عودة الاتصال.';
488:  return 'تعذر إتمام العملية. راجع البيانات وحاول مرة أخرى.';
489: }
490: function roleLabel(role){return ({counter:'مندوب الجرد',supervisor:'مشرف الجرد',auditor:'مراجع / مدقق'})[role]||'عضو الفريق';}
491:  async function confirmCounterAction(options){if(!window.Swal?.fire)return false;const result=await window.Swal.fire({...options,showCancelButton:true,reverseButtons:true,focusCancel:true});return !!result.isConfirmed}
492: function toast(s,bad=false){$('toast').textContent=s;$('toast').classList.toggle('bad',!!bad);$('toast').classList.remove('hidden');setTimeout(()=>$('toast').classList.add('hidden'),3200)}
493: function id(){return crypto.randomUUID()}
494: function setCounterBusy(reason,active){if(active)counterBusyReasons.add(reason);else counterBusyReasons.delete(reason);renderCounterStatus()}
495: function renderCounterStatus(state={}){
496:  const bar=$('counterStatusBar');if(!bar)return;
497:  const online=typeof state.online==='boolean'?state.online:!!navigator.onLine;
498:  const pending=Number.isFinite(state.pending)?state.pending:counterQueuePendingCount;
499:  const rejected=Number.isFinite(state.rejected)?state.rejected:counterQueueRejectedCount;
500:  const hasDraft=typeof state.draft==='boolean'?state.draft:!!product;
501:  const syncStatus=rejected>0?'Rejected':pending>0?'Queued':hasDraft?'Draft':'Committed';
502:  const busy=counterBusyReasons.size>0||!!fastSavePending||!!cameraStarting||!!cameraLookupBusy;
503:  const paused=!!localPaused||!session||session.status!=='active'||member?.status!=='active'||!deviceReady;
504:  const sessionStatus=paused?'paused':busy?'busy':'ready';
505:  const dot=$('counterConnectionDot'),connection=$('counterConnectionLabel'),sync=$('counterSyncLabel'),sessionLabel=$('counterSessionLabel');
506:  if(dot){dot.classList.toggle('is-online',online);dot.classList.toggle('is-offline',!online)}
507:  if(connection)connection.textContent=online?'متصل':'غير متصل';
508:  if(sync){sync.textContent=syncStatus;sync.dataset.status=syncStatus}
509:  if(sessionLabel){sessionLabel.textContent=sessionStatus==='ready'?'جاهز':sessionStatus==='busy'?'مشغول':'متوقف';sessionLabel.dataset.status=sessionStatus}
510:  bar.dataset.connection=online?'online':'offline';bar.dataset.sync=syncStatus;bar.dataset.session=sessionStatus;
511:  const tab=document.querySelector('#counterBottomNav button.active')?.dataset.tab,operation=$('counterShellOperationName');
512:  if(operation)operation.textContent=tab==='completed'&&!session?'العمليات المكتملة':tab==='account'&&!session?'حسابي':(session?.name||'لا توجد عملية محددة');
513:  const site=session?counterSites.find(row=>row.id===(selectedCounterSiteId||$('counterSite')?.value||'')):null;
514:  const shelf=session?locations.find(row=>row.id===(activeCounterShelfId||$('location')?.value||'')):null;
515:  const place=$('counterShellLocation');
516:  if(place){const parts=[site?.name||site?.code,shelf?.name||shelf?.code].filter(Boolean);place.textContent=parts.join(' · ')||'لم يحدد الموقع'}
517: }
518: 
519: function db(){return new Promise((resolve,reject)=>{const r=indexedDB.open(DB,3);r.onupgradeneeded=()=>{const d=r.result;if(!d.objectStoreNames.contains('queue'))d.createObjectStore('queue',{keyPath:'client_event_id'});if(!d.objectStoreNames.contains('counter_state'))d.createObjectStore('counter_state',{keyPath:'key'});if(!d.objectStoreNames.contains('queue_meta'))d.createObjectStore('queue_meta',{keyPath:'key'})};r.onsuccess=()=>resolve(r.result);r.onerror=()=>reject(r.error)})}
520: async function queuePut(x){const value={...x,created_at:x.created_at||new Date().toISOString()};const d=await db();await new Promise((ok,no)=>{const t=d.transaction(['queue','queue_meta'],'readwrite'),meta=t.objectStore('queue_meta'),request=meta.get('queue-order');request.onsuccess=()=>{const current=Math.max(0,Number(request.result?.value)||0),prior=Math.max(0,Number(value.queue_order)||0),order=prior||current+1;meta.put({key:'queue-order',value:Math.max(current,order)});t.objectStore('queue').put({...value,queue_order:order})};request.onerror=()=>no(request.error);t.oncomplete=ok;t.onerror=()=>no(t.error)});d.close();await queueCount()}
521: async function queueAll(){const d=await db();const a=await new Promise((ok,no)=>{const r=d.transaction('queue').objectStore('queue').getAll();r.onsuccess=()=>ok(r.result);r.onerror=()=>no(r.error)});d.close();return a}
522: async function queueDelete(key){const d=await db();await new Promise(ok=>{const t=d.transaction('queue','readwrite');t.objectStore('queue').delete(key);t.oncomplete=ok});d.close()}
523: function counterStateKey(){return project?.id&&session?.id&&member?.id&&deviceId?[project.id,session.id,member.id,deviceId].join(':'):null}
524: async function counterStateGet(){const key=counterStateKey();if(!key)return null;const d=await db();const value=await new Promise((ok,no)=>{const r=d.transaction('counter_state').objectStore('counter_state').get(key);r.onsuccess=()=>ok(r.result||null);r.onerror=()=>no(r.error)});d.close();return value}
525: async function counterStatePut(value){const key=counterStateKey();if(!key)return;const d=await db();await new Promise((ok,no)=>{const t=d.transaction('counter_state','readwrite');t.objectStore('counter_state').put({...value,key,project_id:project.id,session_id:session.id,member_id:member.id,device_id:deviceId,updated_at:new Date().toISOString()});t.oncomplete=ok;t.onerror=()=>no(t.error)});d.close()}
526: async function counterStateDelete(){const key=counterStateKey();if(!key)return;const d=await db();await new Promise((ok,no)=>{const t=d.transaction('counter_state','readwrite');t.objectStore('counter_state').delete(key);t.oncomplete=ok;t.onerror=()=>no(t.error)});d.close()}
527: function updateCounterSaveState(){const paused=!!localPaused,allowed=session?.status==='active'&&member?.status==='active'&&deviceReady&&!paused;
528:  if($('counterNoSessionHint'))$('counterNoSessionHint').classList.toggle('hidden',!!session);
529:  if($('recountTasksDisclosure'))$('recountTasksDisclosure').classList.toggle('hidden',document.querySelector('#counterBottomNav button[data-tab="count"]')?.classList.contains('active')!==true);
530:  $('saveBtn').disabled=!allowed;
531:  const workflowBlocked=!session||session.status!=='active'||member?.status!=='active'||paused;
532:  ['counterSite','unifiedBarcode','findUnifiedBtn','cameraBtn','fastMode','location','unit','pendingIntakeUnit','quantity','note','plus','minus','evidenceFile'].forEach(key=>{const node=$(key);if(node)node.disabled=workflowBlocked});
533:  updateCounterFastScanUI();updateCounterScanSequenceUI();
534:  const beforeStart=session?.status==='planned';
535:  // Planned operations keep every navigation destination available, but all count-entry controls remain locked.
536:  if(beforeStart)$('saveBtn').disabled=true;
537:  $('pauseCounterBtn').classList.toggle('hidden',paused);
538:  $('resumeCounterBtn').classList.toggle('hidden',!paused);
539:  $('counterPausedNote').classList.add('hidden');
540:  // LVE-2026-12-09: removed stale reference to the deleted cart-only status node.
541:  $('pauseCounterBtn').disabled=!session||session.status!=='active'||member?.status!=='active'||!deviceReady;
542:  $('resumeCounterBtn').disabled=!session||session.status!=='active'||member?.status!=='active'||!deviceReady;
543:  renderCounterStatus();
544: }
545: async function persistCounterDraft(paused=localPaused){if(!counterStateKey()){renderCounterStatus();return}const file=$('evidenceFile')?.files?.[0]||null;await counterStatePut({paused:!!paused,fast_mode:!!fastMode,product:product?JSON.parse(JSON.stringify(product)):null,scanned_product_code:scannedProductCode,product_location_id:productLocationId,location_id:$('location')?.value||null,unit:$('unit')?.value||null,quantity:$('quantity')?.value||'1',note:$('note')?.value||'',evidence_file:file,pending_site_intake_id:pendingSiteIntakeId,pending_shelf_intake_id:pendingShelfIntakeId,pending_intake_draft:pendingIntakeDraft?JSON.parse(JSON.stringify(pendingIntakeDraft)):null,pending_intake_unit:$('pendingIntakeUnit')?.value||''});renderCounterStatus()}
546: async function restoreCounterDraft(){
547:  const saved=await counterStateGet();
548:  if(!saved){localPaused=false;fastMode=true;productLocationId=null;activeCounterShelfId=null;pendingSiteIntakeId=null;pendingShelfIntakeId=null;pendingIntakeDraft=null;clearCounterExpectedBalance();updateCounterSaveState();return}
549:  pendingSiteIntakeId=saved.pending_site_intake_id||null;pendingShelfIntakeId=saved.pending_shelf_intake_id||null;pendingIntakeDraft=saved.pending_intake_draft?JSON.parse(JSON.stringify(saved.pending_intake_draft)):null;
550:  fastMode=saved.fast_mode!==false;
551:  const savedLocation=locations.find(row=>row.id===saved.location_id);
552:  if(savedLocation){const site=counterSites.find(row=>counterIsDescendantOf(savedLocation.id,row.id));if(site){selectedCounterSiteId=site.id;$('counterSite').value=site.id;renderCounterShelves(savedLocation.id);$('location').value=savedLocation.id;activeCounterShelfId=savedLocation.id;}}
553:  const activeLocation=locations.find(v=>v.id===$('location').value);if(activeLocation)$('unifiedBarcode').value='';
554:  if(saved.product&&saved.product.id&&getCounterScanSequenceState()===2){
555:   product=saved.product;productLocationId=saved.product_location_id||saved.location_id||null;scannedProductCode=saved.scanned_product_code||null;
556:   const savedUnit=String(saved.unit||product.base_unit||'').trim(),baseUnit=String(product.base_unit||'').trim();
557:   if(fastMode&&savedUnit&&baseUnit&&savedUnit.toLocaleLowerCase()!==baseUnit.toLocaleLowerCase()){
558:    // Earlier releases persisted fast_mode=true while still allowing alternate-unit drafts. Preserve that draft's meaning.
559:    fastMode=false;$('assignmentHint').textContent='تم استرجاع مسودة قديمة بوحدة بديلة؛ أوقفنا Fast Scan لهذه المسودة للحفاظ على معنى الكمية. أكملها أو امسحها قبل العودة إلى المسح السريع.';
560:   }
561:   $('emptyProduct').classList.add('hidden');$('productInfo').classList.remove('hidden');$('productName').textContent=product.name||product.sku||product.barcode||'صنف بدون اسم';$('productMeta').textContent=(product.sku||'بدون SKU')+' · '+(product.barcode||'بدون باركود')+' · '+(product.category||'');$('productUnit').textContent=product.base_unit;applyCounterProductPrecision(product);renderCounterProductUnits(product,fastMode?baseUnit:savedUnit);$('quantity').value=saved.quantity??'1';$('note').value=saved.note||'';
562:   if(saved.evidence_file&&window.DataTransfer){try{const transfer=new DataTransfer();transfer.items.add(saved.evidence_file);$('evidenceFile').files=transfer.files}catch(_){$('assignmentHint').textContent='تمت استعادة مسودة العد؛ أعد اختيار صورة الدليل قبل الحفظ.'}}
563:   await showProductImage(product.image_url,product.id,project.id,product.catalog_product_id);
564:  }else if(saved.pending_intake_draft){product=saved.product||{id:null,name:'صنف غير معروف',barcode:saved.pending_intake_draft.scan_code,base_unit:'',units:[],category:'غير مسجل'};renderPendingIntakeDraft(saved.pending_intake_draft);$('quantity').value=saved.quantity??saved.pending_intake_draft.quantity??'1';$('note').value=saved.note||saved.pending_intake_draft.note||'';$('pendingIntakeUnit').value=saved.pending_intake_unit||saved.pending_intake_draft.unit||'وحدة'}else if(saved.product?.id){$('assignmentHint').textContent='تم العثور على مسودة صنف دون سياق موقع ورف صالحين ضمن الإسناد الحالي. أكمل اختيار الموقع والرف قبل استعادتها.'}
565:  if(saved.pending_intake_draft&&saved.product?.id){renderPendingIntakeDraft(saved.pending_intake_draft);$('quantity').value=saved.quantity??saved.pending_intake_draft.quantity??'1';$('note').value=saved.note||saved.pending_intake_draft.note||''}
566:  localPaused=!!saved.paused;expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');updateCounterSaveState();updateCounterFastScanUI(product);updateCounterScanSequenceUI();renderLocationNavigation();
567: }
568: // Pause is device-local; persist local work and stop entry without changing the server session lifecycle.
569:  async function pauseCounter(){if(!session||session.status!=='active'||member?.status!=='active'||!deviceReady){toast('لا يمكن إيقاف الإدخال مؤقتاً قبل اعتماد الجلسة والجهاز.',true);return}if(shelfUploadInProgress){toast('انتظر اكتمال حفظ صورة الرف قبل إيقاف الإدخال.',true);return}await persistCounterDraft(true);localPaused=true;expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');cameraStop('توقفت الكاميرا مؤقتاً.');updateCounterSaveState();toast('تم حفظ المسودة وإيقاف الإدخال على هذا الجهاز.')}
570: async function resumeCounter(){if(!session||session.status!=='active'||member?.status!=='active'||!deviceReady){toast('الجلسة أو العضوية أو الجهاز غير نشط؛ لا يمكن استئناف الإدخال.',true);return}await restoreCounterDraft();localPaused=false;await persistCounterDraft(false);updateCounterSaveState();await loadCounterExpectedBalance();toast('تم استئناف الإدخال على هذا الجهاز.');if(product)$('quantity').focus();else $('unifiedBarcode').focus()}
571: // Clear only the unsaved IndexedDB draft; leave queued and server-committed entries untouched.
572:  async function clearCounterDraft(){if(!product&&!localPaused&&!pendingIntakeDraft){toast('لا توجد مسودة حالية لمسحها.');return}if(!await confirmCounterAction({icon:'warning',title:'مسح المسودة الحالية؟',text:'سيتم إلغاء السطر غير المحفوظ فقط. لن يتم حذف أي طلب مجهول محفوظ أو عملية بانتظار المزامنة.',confirmButtonText:'مسح المسودة',cancelButtonText:'رجوع'}))return;product=null;pendingIntakeDraft=null;scannedProductCode=null;productLocationId=null;activeRecountTask=null;expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');$('productInfo').classList.add('hidden');$('productInfo').classList.remove('cf-unknown-product');$('emptyProduct').classList.remove('hidden');$('pendingUnitField').classList.add('hidden');$('unitField').classList.remove('hidden');$('quantity').value='1';$('note').value='';$('pendingIntakeUnit').value='';$('evidenceFile').value='';$('saveBtn').textContent='تسجيل الكمية ومتابعة الصنف التالي';$('saveBtn').classList.remove('cf-pending-save');localPaused=false;await persistCounterDraft(false);updateCounterSaveState();$('unifiedBarcode').focus();toast('تم مسح المسودة الحالية فقط.')}
573: async function finishCounterShelf(){
574:  if(getCounterScanSequenceState()!==2)return false;if(product||pendingIntakeDraft){toast('احفظ الصنف الحالي أو امسح مسودته قبل إنهاء الرف.',true);return false}if(shelfUploadInProgress){toast('انتظر اكتمال حفظ صورة الرف قبل إنهاء الرف.',true);return false}
575:  $('location').value='';activeCounterShelfId=null;productLocationId=null;pendingShelfIntakeId=null;clearCounterExpectedBalance();$('unifiedBarcode').value='';clearCounterSmartSearch();renderCounterShelves();updateCounterScanSequenceUI();renderLocationNavigation();updateShelfCameraAvailability();await persistCounterDraft();toast('Finished shelf. Scan the next shelf barcode.');if(!stream)$('unifiedBarcode').focus();return true;
576: }
577: async function changeCounterLocation(){
578:  if(getCounterScanSequenceState()===0)return false;if(product||pendingIntakeDraft){toast('احفظ الصنف الحالي أو امسح مسودته قبل تغيير الموقع.',true);return false}if(shelfUploadInProgress){toast('انتظر اكتمال حفظ صورة الرف قبل تغيير الموقع.',true);return false}
579:  $('counterSite').value='';selectedCounterSiteId=null;$('location').value='';activeCounterShelfId=null;productLocationId=null;pendingSiteIntakeId=null;pendingShelfIntakeId=null;clearCounterExpectedBalance();$('unifiedBarcode').value='';clearCounterSmartSearch();renderCounterShelves();updateCounterScanSequenceUI();renderLocationNavigation();updateShelfCameraAvailability();await persistCounterDraft();toast('Location cleared. Scan a location barcode.');if(!stream)$('unifiedBarcode').focus();return true;
580: }
581: function counterLocationPath(locationId){
582:  const byId=new Map((allLocations||[]).map(row=>[row.id,row]));
583:  const chain=[],visited=new Set();let current=byId.get(locationId);
584:  while(current&&!visited.has(current.id)&&chain.length<24){
585:   visited.add(current.id);const rank=Math.trunc(Number(current.sort_order)||0)+2147483648;
586:   chain.push({key:String(rank).padStart(10,'0')+':'+String(current.code||'').toLowerCase()+':'+current.id,name:current.name||current.code||'موقع'});
587:   current=byId.get(current.parent_id);
588:  }
589:  chain.reverse();return {key:chain.map(row=>row.key).join('/'),label:chain.map(row=>row.name).join(' / ')||'موقع غير محدد'};
590: }
591: function deviceQueueRows(all){
592:  if(!member||!project)return all;
593:  return all.filter(x=>x.project_id===project.id&&x.member_id===member.id&&x.device_id===deviceId);
594: }
595: async function reportDeviceQueue(){
596:  if(!navigator.onLine||!session||!member||!project||!deviceId||!['active','paused','review'].includes(session.status))return null;
597:  queueReportRequested=true;
598:  if(queueReportPromise)return queueReportPromise;
599:  queueReportPromise=(async()=>{
600:   let latest=null;
```

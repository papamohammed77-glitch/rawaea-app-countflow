# Section 9: Camera Reader, Event Bindings & Application Startup

**Line Range:** Lines 2401 to 2584 (Total: 184 lines)
**Purpose:** Initializes barcode camera scanning, camera lifecycle management, field event bindings, network listeners, and application startup.
**Contents:**
- JavaScript functions: `subscribe()`, `setCameraState()`, `toggleCameraFor()`, `cameraErrorMessage()`, `ensureZXingReader()`, `handleCameraCode()`, `cameraStart()`, `scanFrame()`, `cameraStop()`

---

## Verbatim Code

`````text
2401:  if(table==='count_locations'&&row.project_id===project?.id){if(session)await loadLocations();return}
2402:  if(table==='count_members'&&row.id===member?.id){
2403:   member=row;if(row.status!=='active'){deviceReady=false;clearCounterExpectedBalance()}
2404:   $('saveBtn').disabled=row.status!=='active'||session?.status!=='active'||!deviceReady||localPaused;
2405:   if(row.status==='active'&&session)touchPresence('online').then(ok=>{if(ok)queueCount()});
2406:   toast(row.status==='active'?'تم استئناف حسابك':'تم إيقاف حسابك مؤقتاً بواسطة المشرف');return;
2407:  }
2408:  if(table==='count_recount_tasks'){if(session)await loadRecountTasks();return}
2409:  if(table==='count_devices'&&row.device_id===deviceId){
2410:   if(row.status==='revoked'||row.status==='pending'){deviceReady=false;clearCounterExpectedBalance();localStorage.removeItem('countflow-device-approved:'+project.id+':'+member.id+':'+deviceId);$('saveBtn').disabled=true;$('assignmentHint').textContent=row.status==='pending'?'هذا الجهاز ينتظر موافقة المشرف.':'تم إبطال هذا الجهاز بواسطة المشرف.';toast(row.status==='pending'?'الجهاز في انتظار الاعتماد':'تم إبطال الجهاز الحالي')}
2411:   else if(row.status==='active'&&session?.status==='active'&&member?.status==='active'){localStorage.setItem('countflow-device-approved:'+project.id+':'+member.id+':'+deviceId,'1');touchPresence('online').then(ok=>{if(ok)queueCount()});$('assignmentHint').textContent='تم اعتماد الجهاز بواسطة المشرف. جارٍ تأكيد الهوية مع الخادم.'}
2412:  }
2413:  updateShelfCameraAvailability();
2414: }
2415: const handleMemberBroadcastCore=handleMemberBroadcast;
2416: handleMemberBroadcast=async function(...args){
2417:  try{return await handleMemberBroadcastCore(...args)}
2418:  finally{renderCounterStatus()}
2419: };
2420: 
2421: let memberChannel=null;async function subscribe(){await sb.realtime.setAuth();if(memberChannel)await sb.removeChannel(memberChannel);memberChannel=sb.channel('countflow:member:'+member.id,{config:{private:true}}).on('broadcast',{event:'UPDATE'},handleMemberBroadcast).on('broadcast',{event:'INSERT'},handleMemberBroadcast).on('broadcast',{event:'DELETE'},handleMemberBroadcast).subscribe(()=>renderCounterStatus())}
2422: let scanning=false,lastCameraCode='',lastCameraSeen=0,lastScanFrameAt=0,cameraStarting=false,cameraAttemptId=0,cameraScanErrors=0,cameraLookupBusy=false;
2423: function setCameraState(state,message){
2424:  const stage=getCounterScanSequenceState(),expected=stage===0?'branch':stage===1?'shelf':'item';
2425:  for(const [id,target] of [['branchCameraBtn','branch'],['shelfCameraBtn','shelf'],['itemCameraBtn','item']]){
2426:   const btn=$(id);if(!btn)continue;const active=target===cameraTarget&&state==='active',action=active?'إيقاف':state==='error'?'إعادة المحاولة':'فتح';
2427:   btn.setAttribute('aria-label',action+' كاميرا '+(target==='branch'?'الفرع':target==='shelf'?'الرف':'الصنف'));
2428:   btn.disabled=state==='starting'||target!==expected||!session||session.status!=='active'||member?.status!=='active'||localPaused;btn.setAttribute('aria-expanded',String(active));
2429:  }
2430:  const status=$('cameraStatus');if(status){status.dataset.state=state;status.textContent=message||'';status.classList.toggle('hidden',!message)}
2431:  if(state==='error'&&message)toast(message,true);renderCounterStatus();
2432: }
2433: function toggleCameraFor(target){
2434:  const stage=getCounterScanSequenceState(),expected=stage===0?'branch':stage===1?'shelf':'item';
2435:  if(target!==expected){toast('استخدم كاميرا الحقل النشط حسب ترتيب الفرع ثم الرف ثم الصنف.',true);return}
2436:  if(stream||cameraStarting){if(cameraTarget===target){cameraStop();return}cameraStop()}
2437:  cameraTarget=target;cameraStart();
2438: }
2439: function cameraErrorMessage(error){
2440:  const name=String(error?.name||'');
2441:  if(['NotAllowedError','PermissionDeniedError','SecurityError'].includes(name))return 'إذن الكاميرا غير متاح.';
2442:  if(['NotFoundError','DevicesNotFoundError'].includes(name))return 'لا توجد كاميرا متاحة.';
2443:  if(['NotReadableError','TrackStartError','AbortError'].includes(name))return 'الكاميرا قيد الاستخدام أو تعذر تشغيلها.';
2444:  if(['OverconstrainedError','ConstraintNotSatisfiedError'].includes(name))return 'تعذر تشغيل الكاميرا الخلفية.';
2445:  if(name==='NotSupportedError')return 'المتصفح لا يدعم قراءة الباركود بالكاميرا.';
2446:  if(name==='TypeError')return 'تعذر تهيئة تدفق الكاميرا؛ تحقق من دعم المتصفح وإذن الوصول.';
2447:  return 'تعذر تشغيل الكاميرا.';
2448: }
2449: async function ensureZXingReader(){
2450:  if(typeof window.ZXing?.BrowserMultiFormatReader==='function')return true;
2451:  if(zxingLoaderPromise)return zxingLoaderPromise;
2452:  zxingLoaderPromise=new Promise(resolve=>{
2453:   const script=document.createElement('script');script.src='https://cdn.jsdelivr.net/npm/@zxing/library@0.23.0/umd/index.min.js';script.crossOrigin='anonymous';
2454:   script.onload=()=>resolve(typeof window.ZXing?.BrowserMultiFormatReader==='function');
2455:   script.onerror=()=>resolve(false);document.head.appendChild(script);
2456:  }).finally(()=>{if(typeof window.ZXing?.BrowserMultiFormatReader!=='function')zxingLoaderPromise=null});
2457:  return zxingLoaderPromise;
2458: }
2459: async function handleCameraCode(raw){
2460:  const code=String(raw||'').trim(),now=Date.now();if(!code)return;lastCameraSeen=now;
2461:  if(cameraLookupBusy||code===lastCameraCode)return;lastCameraCode=code;
2462:  const attempt=cameraAttemptId,stage=getCounterScanSequenceState(),target=stage===0?'branch':stage===1?'shelf':'item';
2463:  const input=$(target==='branch'?'branchBarcodeInput':target==='shelf'?'shelfBarcodeInput':'itemBarcodeInput');
2464:  cameraTarget=target;cameraLookupBusy=true;renderCounterStatus();
2465:  try{input.value=code;await handleCounterBarcodeEntry({source:'camera',stage,code,isCurrent:()=>attempt===cameraAttemptId&&!!stream});
2466:   if(attempt===cameraAttemptId&&stream){const next=getCounterScanSequenceState();cameraTarget=next===0?'branch':next===1?'shelf':'item';setCameraState('active','كاميرا '+(cameraTarget==='branch'?'الفرع':cameraTarget==='shelf'?'الرف':'الصنف')+' جاهزة للمسح.')}}
2467:  catch(error){console.warn('Camera barcode lookup failed',error)}
2468:  finally{if(attempt===cameraAttemptId)cameraLookupBusy=false;renderCounterStatus()}
2469: }
2470: async function cameraStart(){
2471:  if(!session||session.status!=='active'||member?.status!=='active'){setCameraState('error','الكاميرا متاحة داخل عملية نشطة فقط.');return}
2472:  if(stream||cameraStarting)return;
2473:  if(!window.isSecureContext){setCameraState('error','اتصال HTTPS مطلوب لتشغيل الكاميرا.');return}
2474:  if(!navigator.mediaDevices||typeof navigator.mediaDevices.getUserMedia!=='function'){setCameraState('error','الوصول إلى الكاميرا غير متاح على هذا الجهاز.');return}
2475:  cameraStarting=true;const attempt=++cameraAttemptId;cameraScanErrors=0;setCameraState('starting','جارٍ طلب إذن الكاميرا…');renderCounterStatus();
2476:  let openedStream=null;
2477:  try{
2478:   // Request access from the user's click before loading any remote decoder.
2479:   openedStream=await navigator.mediaDevices.getUserMedia({video:{facingMode:{ideal:'environment'},width:{ideal:1280},height:{ideal:720}},audio:false});
2480:   if(attempt!==cameraAttemptId||document.hidden){openedStream.getTracks().forEach(track=>track.stop());return}
2481:   stream=openedStream;
2482:   const video=$('video');video.autoplay=true;video.muted=true;video.playsInline=true;video.srcObject=stream;
2483:   $('cameraStage').classList.remove('hidden');await video.play();
2484:   if(attempt!==cameraAttemptId||document.hidden){cameraStop('تم إيقاف الكاميرا لأن التطبيق لم يعد في الواجهة.');return}
2485:   setCameraState('active','تم فتح كاميرا الحقل النشط. جارٍ تهيئة القارئ…');
2486:   detector=null;
2487:   if(typeof window.BarcodeDetector==='function'){
2488:    try{
2489:     const requested=['ean_13','ean_8','upc_a','upc_e','code_128','code_39','itf','qr_code'];let formats=requested;
2490:     if(typeof window.BarcodeDetector.getSupportedFormats==='function'){
2491:      const supported=await window.BarcodeDetector.getSupportedFormats();
2492:      if(Array.isArray(supported))formats=requested.filter(x=>supported.includes(x));
2493:     }
2494:     if(formats.length)detector=new window.BarcodeDetector({formats});
2495:    }catch(error){console.info('Native BarcodeDetector unavailable; trying ZXing.',error);detector=null}
2496:   }
2497:   if(attempt!==cameraAttemptId||!stream)return;
2498:   if(!detector&&!(await ensureZXingReader())){
2499:    if(attempt===cameraAttemptId&&stream)setCameraState('active','الكاميرا تعمل، لكن قارئ الباركود غير متاح حالياً. أدخل الرمز يدوياً أو أعد المحاولة.');
2500:    return;
2501:   }
2502:   if(attempt!==cameraAttemptId||!stream)return;
2503:   if(detector){setCameraState('active','الكاميرا تعمل. وجّهها نحو باركود الرف أو الصنف أو الوحدة.');scanFrame();return}
2504:   const Reader=window.ZXing?.BrowserMultiFormatReader;
2505:   if(typeof Reader!=='function'){setCameraState('active','الكاميرا تعمل، لكن قارئ الباركود غير متاح حالياً. أدخل الرمز يدوياً أو أعد المحاولة.');return}
2506:   fallbackReader=new Reader();const reader=fallbackReader;setCameraState('active','الكاميرا تعمل بقارئ متوافق مع المتصفح.');
2507:   Promise.resolve(reader.decodeFromVideoElementContinuously(video,(result,error)=>{
2508:    if(attempt!==cameraAttemptId||!stream)return;
2509:    if(result){const value=typeof result.getText==='function'?result.getText():result.text;handleCameraCode(value)}
2510:    else if(lastCameraCode&&Date.now()-lastCameraSeen>900)lastCameraCode='';
2511:    if(error&&!['NotFoundException','ChecksumException','FormatException'].includes(error.name)){cameraScanErrors++;if(cameraScanErrors===3)console.warn('ZXing scan warning',error)}else cameraScanErrors=0;
2512:   })).catch(error=>{if(attempt!==cameraAttemptId||!stream)return;console.warn('ZXing scanner stopped unexpectedly',error);const message=cameraErrorMessage(error);cameraStop(message);setCameraState('error',message)});
2513:  }catch(error){
2514:   if(attempt!==cameraAttemptId){if(openedStream&&stream!==openedStream)openedStream.getTracks().forEach(track=>track.stop());return}
2515:   const message=cameraErrorMessage(error);console.warn('Counter camera failed',error);cameraStop(message);setCameraState('error',message);
2516:  }finally{
2517:   if(attempt===cameraAttemptId){cameraStarting=false;if(!stream&&$('cameraStatus')?.dataset.state==='starting')setCameraState('idle','تعذر بدء الكاميرا. يمكنك إعادة المحاولة.');renderCounterStatus()}
2518:  }
2519: }
2520: async function scanFrame(){
2521:  if(!stream||!detector||scanning||document.hidden)return;
2522:  const now=Date.now();if(now-lastScanFrameAt<200){requestAnimationFrame(scanFrame);return}lastScanFrameAt=now;scanning=true;
2523:  try{const codes=await detector.detect($('video'));cameraScanErrors=0;if(codes.length)handleCameraCode(codes[0].rawValue);else if(lastCameraCode&&now-lastCameraSeen>900)lastCameraCode=''}
2524:  catch(error){cameraScanErrors++;if(cameraScanErrors===3){console.warn('Counter barcode detection failed',error);setCameraState('active','تعذرت قراءة الباركود حالياً.')}}
2525:  finally{scanning=false;if(stream&&detector&&!document.hidden)requestAnimationFrame(scanFrame)}
2526: }
2527: function cameraStop(message='تم إيقاف الكاميرا.'){
2528:  cameraAttemptId++;
2529:  cameraStarting=false;
2530:  cameraLookupBusy=false;
2531:  scanning=false;
2532:  const activeStream=stream;
2533:  stream=null;
2534:  if(activeStream)activeStream.getTracks().forEach(track=>track.stop());
2535:  const video=$('video');
2536:  if(video){video.pause();video.srcObject=null}
2537:  $('cameraStage').classList.add('hidden');
2538:  if(fallbackReader){try{fallbackReader.stopContinuousDecode?.();fallbackReader.reset?.()}catch(error){console.warn('ZXing cleanup failed',error)}fallbackReader=null}
2539:  detector=null;
2540:  lastCameraCode='';lastCameraSeen=0;lastScanFrameAt=0;cameraScanErrors=0;
2541:  setCameraState('idle',message);
2542: }
2543: $('todaySections').addEventListener('click',event=>{const button=event.target.closest('[data-open-session]');if(!button||button.disabled)return;openAssignedSession(button.dataset.openSession).catch(showCounterBootFailure)});$('openTodayBtn').onclick=()=>openCounterTab('today');
2544: $('loginBtn').onclick=async()=>{const button=$('loginBtn');button.disabled=true;$('loginError').textContent='';try{const {data,error}=await sb.auth.signInWithPassword({email:$('email').value.trim(),password:$('password').value});if(error)throw error;user=data.user;await boot()}catch(error){showCounterBootFailure(error)}finally{button.disabled=false}};$('loginLogoutBtn').onclick=async()=>{const {error}=await sb.auth.signOut({scope:'local'});if(error){$('loginError').textContent=friendlyErrorMessage(error);return}user=null;$('loginError').textContent='';$('loginLogoutBtn').classList.add('hidden')};
2545: $('branchFindBtn').onclick=()=>handleCounterBarcodeEntry({stage:0}).catch(error=>{console.warn('Branch barcode lookup failed',error);toast('تعذر تحديد الفرع.',true)});
2546: $('shelfFindBtn').onclick=()=>handleCounterBarcodeEntry({stage:1}).catch(error=>{console.warn('Shelf barcode lookup failed',error);toast('تعذر تحديد الرف.',true)});
2547: $('itemFindBtn').onclick=()=>handleCounterBarcodeEntry({stage:2}).catch(error=>{console.warn('Item barcode lookup failed',error);toast('تعذر قراءة الصنف.',true)});
2548: const bindCounterBarcodeField=(inputId,stage,searchField)=>{
2549:  const input=$(inputId);input.addEventListener('change',()=>persistCounterDraft());
2550:  if(searchField)input.addEventListener('input',()=>scheduleCounterSmartSearch(searchField));
2551:  input.addEventListener('keydown',event=>{
2552:   if(event.key==='Escape'){clearCounterSmartSearch();return}
2553:   if(event.key==='ArrowDown'&&searchField){const first=counterSearchBox(stage)?.querySelector('[data-product-search-id]');if(first){event.preventDefault();first.focus()}return}
2554:   if(event.key==='Enter'){event.preventDefault();handleCounterBarcodeEntry({stage}).catch(error=>{console.warn('Barcode field lookup failed',error);toast('تعذر قراءة الباركود.',true)})}
2555:  });
2556: };
2557: bindCounterBarcodeField('branchBarcodeInput',0,'branch');bindCounterBarcodeField('shelfBarcodeInput',1,null);bindCounterBarcodeField('itemBarcodeInput',2,'item');
2558: const bindCounterSearchResults=(boxId,stage)=>{
2559:  const box=$(boxId);
2560:  box.addEventListener('click',event=>{const button=event.target.closest('[data-product-search-id]');if(button)selectCounterSearchProduct(button.dataset.productSearchId).catch(error=>{console.warn('Counter smart search selection failed',error);toast('تعذر اختيار النتيجة.',true)})});
2561:  box.addEventListener('keydown',event=>{
2562:   if(event.key!=='ArrowDown'&&event.key!=='ArrowUp'&&event.key!=='Escape')return;
2563:   const options=[...box.querySelectorAll('[data-product-search-id]')],index=options.indexOf(document.activeElement);
2564:   if(event.key==='Escape'){event.preventDefault();clearCounterSmartSearch();(stage===0?$('branchBarcodeInput'):$('itemBarcodeInput')).focus();return}
2565:   if(!options.length)return;event.preventDefault();const next=event.key==='ArrowDown'?Math.min(options.length-1,index+1):index<=0?-1:index-1;
2566:   if(next<0)(stage===0?$('branchBarcodeInput'):$('itemBarcodeInput')).focus();else options[next].focus();
2567:  });
2568: };
2569: bindCounterSearchResults('branchSearchResults',0);bindCounterSearchResults('itemSearchResults',2);
2570: $('branchCameraBtn').onclick=()=>toggleCameraFor('branch');$('shelfCameraBtn').onclick=()=>toggleCameraFor('shelf');$('itemCameraBtn').onclick=()=>toggleCameraFor('item');
2571: $('fastMode').addEventListener('change',()=>handleCounterFastModeChange().catch(error=>{console.warn('Fast Scan mode change failed',error);toast('تعذر تغيير وضع المسح.',true)}));$('finishShelfBtn').onclick=finishCounterShelf;$('changeLocationBtn').onclick=changeCounterLocation;activeBarcodeInput().addEventListener('change',()=>persistCounterDraft());$('quantity').addEventListener('input',async()=>{await persistCounterDraft();});$('quantity').addEventListener('keydown',async event=>{if(event.key!=='Enter'||!fastMode)return;event.preventDefault();if(!product){toast('امسح صنفاً أولاً قبل الإدخال السريع.',true);activeBarcodeInput()?.focus();return}if(fastSavePending||$('saveBtn').disabled)return;fastSavePending=true;const productId=product.id,savedName=product.name||product.sku||product.barcode||'الصنف',savedQuantity=Number($('quantity').value),savedUnit=$('unit').value;try{await saveCount();if(!product||product.id!==productId){toast('تم تسجيل: '+savedName+' '+savedQuantity.toLocaleString('ar-EG')+' '+savedUnit);$('quantity').value='1';activeBarcodeInput()?.focus()}}finally{fastSavePending=false;renderCounterStatus()}});$('note').addEventListener('input',()=>persistCounterDraft());$('unit').addEventListener('change',async()=>{await persistCounterDraft();await loadCounterExpectedBalance()});$('evidenceFile').addEventListener('change',()=>persistCounterDraft());$('pauseCounterBtn').onclick=pauseCounter;$('resumeCounterBtn').onclick=resumeCounter;$('clearCounterDraftBtn').onclick=clearCounterDraft;$('locSiblings').addEventListener('click',handleLocationNavClick);$('locChildren').addEventListener('click',handleLocationNavClick);$('saveBtn').onclick=saveCount;$('shelf-camera-button').onclick=()=>{const context=shelfCameraContext();if(!context.ok){$('shelf-camera-status').textContent=context.message;toast(context.message,true);return}$('shelf-camera-status').textContent='جارٍ فتح الكاميرا لالتقاط صورة الرف.';$('shelf-image-input').click()};$('shelf-image-input').addEventListener('change',handleShelfImageSelection);$('shelf-upload-button').onclick=uploadShelfImage;$('shelf-cancel-button').onclick=resetShelfPhotoDraft;$('minus').onclick=async()=>{$('quantity').value=Math.max(0,Number($('quantity').value)-1);await persistCounterDraft();};$('plus').onclick=async()=>{$('quantity').value=Number($('quantity').value)+1;await persistCounterDraft();};$('headerLogoutBtn').onclick=async()=>{cameraStop();resetShelfPhotoDraft();await sb.auth.signOut({scope:'local'});location.reload()};
2572: document.addEventListener('visibilitychange',async()=>{if(document.hidden&&(stream||cameraStarting))cameraStop('تم إيقاف الكاميرا تلقائياً عند إخفاء التطبيق.');const ok=await touchPresence(document.hidden?'idle':'online');if(ok)await queueCount()});window.addEventListener('pagehide',()=>{cameraStop('تم إيقاف الكاميرا عند مغادرة التطبيق.');resetShelfPhotoDraft()});window.addEventListener('online',()=>{renderCounterStatus({online:true});updateShelfCameraAvailability();touchPresence('online').then(async ok=>{if(ok){await queueCount();await syncQueue();if(session?.status==='active'&&member?.status==='active'&&!localPaused)$('saveBtn').disabled=false}})});window.addEventListener('offline',()=>{renderCounterStatus({online:false});updateShelfCameraAvailability()});
2573: document.querySelectorAll('#counterBottomNav button[data-tab]').forEach(button=>button.addEventListener('click',()=>openCounterTab(button.dataset.tab)));
2574: $('refreshMyLogBtn').onclick=()=>loadMyLog(true);
2575: $('myLogCards').addEventListener('click',event=>{const card=event.target.closest('.my-log-card[data-mylog-product]');if(!card)return;openMyLogDetail(card.dataset.mylogProduct,card.dataset.mylogLocation,card.dataset.shelfId).catch(error=>{console.warn('My Log detail open failed',error);toast('تعذر فتح تفاصيل البطاقة.',true)})});
2576: $('myLogDetailClose').onclick=()=>closeMyLogDetail();
2577: $('myLogDetailModal').addEventListener('click',event=>{if(event.target===$('myLogDetailModal')){closeMyLogDetail();return}const button=event.target.closest('[data-mylog-action]');if(button)myLogStageAction(button.dataset.mylogAction).catch(error=>{console.warn('My Log correction failed',error);toast(friendlyErrorMessage(error),true)})});
2578: document.addEventListener('keydown',event=>{if(event.key==='Escape'&&!myLogActionInFlight&&!$('myLogDetailModal').classList.contains('hidden'))closeMyLogDetail()});
2579: 
2580: $('refreshRecounts').onclick=loadRecountTasks;$('recountTasksDisclosure').addEventListener('toggle',()=>{if($('recountTasksDisclosure').open)loadRecountTasks()});$('openCompletedFromTodayBtn').onclick=openCompletedWorkspace;$('refreshCompletedOperations').onclick=loadCompletedOperations;$('completedOperationsList').addEventListener('click',event=>{const button=event.target.closest('[data-completed-session]');if(button)openCompletedResults(button.dataset.completedSession)});$('completedResultsBackBtn').onclick=()=>{$('completedResultsPanel').classList.add('hidden');$('completedOperationsPanel').classList.remove('hidden');completedSelectedSession=null};$('completedLoadMoreBtn').onclick=()=>loadCompletedResultsPage(false);$('accountLogoutBtn').onclick=()=>$('headerLogoutBtn').click();
2581: initCounterInstall();
2582: boot().catch(showCounterBootFailure);
2583: })();
2584: </script></body></html>
`````

# Section 9: Realtime, Camera Scanner & Final Event Wiring

**Line Range:** Lines 2401 to 2567 (Total: 167 lines)
**Purpose:** Contains realtime membership updates, camera/decoder lifecycle, continuous frame scanning and final application event wiring.
**Contents:**
- Realtime channel setup and member broadcasts
- Camera state, permissions and decoder setup
- Barcode frame processing, camera stop and error handling
- Final scan event listeners and application boot invocation

---

## Verbatim Code

```text
2401:    assignedSessions=await loadAssignedSessionsForCurrentMember();renderOperationSwitcher();
2402:    const current=currentId?assignedSessions.find(item=>item.id===currentId):null;
2403:    if(currentId&&!current){
2404:     await returnToToday('تم تغيير أو سحب إسناد العملية الحالية. راجع قائمة اليوم لاختيار مهمة مسندة أخرى.');
2405:     toast('لم يعد إسناد العملية الحالية نشطاً؛ لم ننتقل إلى عملية أخرى تلقائياً.',true);
2406:    }else if(currentId&&current&&table==='count_sessions'&&row.id===currentId){
2407:     if(current.status==='planned')await returnToToday('أصبحت العملية مجدولة وتنتظر بدء المشرف.');
2408:     else{await persistCounterDraft(localPaused);await activateAssignedSession(current)}
2409:    }else renderTodayView();if(!$('tab-completed').classList.contains('hidden'))await loadCompletedOperations();
2410:   }catch(error){
2411:    console.warn('Counter assignment refresh failed',error);
2412:    if(session)await returnToToday('تعذر التحقق من الإسناد؛ أوقفنا مساحة العمل احتياطياً حتى نجاح التحقق.');
2413:    else renderTodayView('تعذر تحديث قائمة الإسنادات. لم يتم فتح عملية أخرى.');
2414:    toast('تعذر التحقق من إسناداتك. أُوقفت العملية مؤقتاً.',true);
2415:   }
2416:   return;
2417:  }
2418:  if(table==='count_locations'&&row.project_id===project?.id){if(session)await loadLocations();return}
2419:  if(table==='count_members'&&row.id===member?.id){
2420:   member=row;if(row.status!=='active'){deviceReady=false;clearCounterExpectedBalance()}
2421:   $('saveBtn').disabled=row.status!=='active'||session?.status!=='active'||!deviceReady||localPaused;
2422:   if(row.status==='active'&&session)touchPresence('online').then(ok=>{if(ok)queueCount()});
2423:   toast(row.status==='active'?'تم استئناف حسابك':'تم إيقاف حسابك مؤقتاً بواسطة المشرف');return;
2424:  }
2425:  if(table==='count_recount_tasks'){if(session)await loadRecountTasks();return}
2426:  if(table==='count_devices'&&row.device_id===deviceId){
2427:   if(row.status==='revoked'||row.status==='pending'){deviceReady=false;clearCounterExpectedBalance();localStorage.removeItem('countflow-device-approved:'+project.id+':'+member.id+':'+deviceId);$('saveBtn').disabled=true;$('assignmentHint').textContent=row.status==='pending'?'هذا الجهاز ينتظر موافقة المشرف.':'تم إبطال هذا الجهاز بواسطة المشرف.';toast(row.status==='pending'?'الجهاز في انتظار الاعتماد':'تم إبطال الجهاز الحالي')}
2428:   else if(row.status==='active'&&session?.status==='active'&&member?.status==='active'){localStorage.setItem('countflow-device-approved:'+project.id+':'+member.id+':'+deviceId,'1');touchPresence('online').then(ok=>{if(ok)queueCount()});$('assignmentHint').textContent='تم اعتماد الجهاز بواسطة المشرف. جارٍ تأكيد الهوية مع الخادم.'}
2429:  }
2430:  updateShelfCameraAvailability();
2431: }
2432: const handleMemberBroadcastCore=handleMemberBroadcast;
2433: handleMemberBroadcast=async function(...args){
2434:  try{return await handleMemberBroadcastCore(...args)}
2435:  finally{renderCounterStatus()}
2436: };
2437: 
2438: let memberChannel=null;async function subscribe(){await sb.realtime.setAuth();if(memberChannel)await sb.removeChannel(memberChannel);memberChannel=sb.channel('countflow:member:'+member.id,{config:{private:true}}).on('broadcast',{event:'UPDATE'},handleMemberBroadcast).on('broadcast',{event:'INSERT'},handleMemberBroadcast).on('broadcast',{event:'DELETE'},handleMemberBroadcast).subscribe(()=>renderCounterStatus())}
2439: let scanning=false,lastCameraCode='',lastCameraSeen=0,lastScanFrameAt=0,cameraStarting=false,cameraAttemptId=0,cameraScanErrors=0,cameraLookupBusy=false;
2440: function setCameraState(state,message){
2441:  const btn=$('cameraBtn'),status=$('cameraStatus');
2442:  const action=state==='active'?'إيقاف':state==='error'?'إعادة المحاولة':state==='unsupported'?'كاميرا غير متاحة':'فتح';
2443:  if(btn){btn.setAttribute('aria-label',action+' كاميرا الباركود الموحد');btn.disabled=state==='starting';btn.setAttribute('aria-expanded',String(state==='active'))}
2444:  if(status){status.dataset.state=state;status.textContent=message||'';status.classList.toggle('hidden',!message)}
2445:  if(state==='error'&&message)toast(message,true);
2446:  renderCounterStatus();
2447: }
2448: function toggleCameraFor(){if(stream||cameraStarting){cameraStop();return}cameraStart()}
2449: function cameraErrorMessage(error){
2450:  const name=String(error?.name||'');
2451:  if(['NotAllowedError','PermissionDeniedError','SecurityError'].includes(name))return 'إذن الكاميرا غير متاح.';
2452:  if(['NotFoundError','DevicesNotFoundError'].includes(name))return 'لا توجد كاميرا متاحة.';
2453:  if(['NotReadableError','TrackStartError','AbortError'].includes(name))return 'الكاميرا قيد الاستخدام أو تعذر تشغيلها.';
2454:  if(['OverconstrainedError','ConstraintNotSatisfiedError'].includes(name))return 'تعذر تشغيل الكاميرا الخلفية.';
2455:  if(name==='NotSupportedError')return 'المتصفح لا يدعم قراءة الباركود بالكاميرا.';
2456:  if(name==='TypeError')return 'تعذر تهيئة تدفق الكاميرا؛ تحقق من دعم المتصفح وإذن الوصول.';
2457:  return 'تعذر تشغيل الكاميرا.';
2458: }
2459: async function ensureZXingReader(){
2460:  if(typeof window.ZXing?.BrowserMultiFormatReader==='function')return true;
2461:  if(zxingLoaderPromise)return zxingLoaderPromise;
2462:  zxingLoaderPromise=new Promise(resolve=>{
2463:   const script=document.createElement('script');script.src='https://cdn.jsdelivr.net/npm/@zxing/library@0.23.0/umd/index.min.js';script.crossOrigin='anonymous';
2464:   script.onload=()=>resolve(typeof window.ZXing?.BrowserMultiFormatReader==='function');
2465:   script.onerror=()=>resolve(false);document.head.appendChild(script);
2466:  }).finally(()=>{if(typeof window.ZXing?.BrowserMultiFormatReader!=='function')zxingLoaderPromise=null});
2467:  return zxingLoaderPromise;
2468: }
2469: async function handleCameraCode(raw){
2470:  const code=String(raw||'').trim(),now=Date.now();if(!code)return;
2471:  lastCameraSeen=now;if(cameraLookupBusy||code===lastCameraCode)return;lastCameraCode=code;
2472:  const attempt=cameraAttemptId;cameraLookupBusy=true;renderCounterStatus();
2473:  try{
2474:   $('unifiedBarcode').value=code;
2475:   await handleUnifiedBarcodeEntry({source:'camera',code,isCurrent:()=>attempt===cameraAttemptId&&!!stream});
2476:  }catch(error){console.warn('Camera barcode lookup failed',error)}
2477:  finally{if(attempt===cameraAttemptId)cameraLookupBusy=false;renderCounterStatus()}
2478: }
2479: async function cameraStart(){
2480:  if(!session||session.status!=='active'||member?.status!=='active'){setCameraState('error','الكاميرا متاحة داخل عملية نشطة فقط.');return}
2481:  if(stream||cameraStarting)return;
2482:  if(!window.isSecureContext){setCameraState('error','اتصال HTTPS مطلوب لتشغيل الكاميرا.');return}
2483:  if(!navigator.mediaDevices||typeof navigator.mediaDevices.getUserMedia!=='function'){setCameraState('error','الوصول إلى الكاميرا غير متاح على هذا الجهاز.');return}
2484:  cameraStarting=true;const attempt=++cameraAttemptId;cameraScanErrors=0;setCameraState('starting','جارٍ طلب إذن الكاميرا…');renderCounterStatus();
2485:  let openedStream=null;
2486:  try{
2487:   // Request access from the user's click before loading any remote decoder.
2488:   openedStream=await navigator.mediaDevices.getUserMedia({video:{facingMode:{ideal:'environment'},width:{ideal:1280},height:{ideal:720}},audio:false});
2489:   if(attempt!==cameraAttemptId||document.hidden){openedStream.getTracks().forEach(track=>track.stop());return}
2490:   stream=openedStream;
2491:   const video=$('video');video.autoplay=true;video.muted=true;video.playsInline=true;video.srcObject=stream;
2492:   $('cameraStage').classList.remove('hidden');await video.play();
2493:   if(attempt!==cameraAttemptId||document.hidden){cameraStop('تم إيقاف الكاميرا لأن التطبيق لم يعد في الواجهة.');return}
2494:   setCameraState('active','تم فتح كاميرا الباركود الموحد. جارٍ تهيئة القارئ…');
2495:   detector=null;
2496:   if(typeof window.BarcodeDetector==='function'){
2497:    try{
2498:     const requested=['ean_13','ean_8','upc_a','upc_e','code_128','code_39','itf','qr_code'];let formats=requested;
2499:     if(typeof window.BarcodeDetector.getSupportedFormats==='function'){
2500:      const supported=await window.BarcodeDetector.getSupportedFormats();
2501:      if(Array.isArray(supported))formats=requested.filter(x=>supported.includes(x));
2502:     }
2503:     if(formats.length)detector=new window.BarcodeDetector({formats});
2504:    }catch(error){console.info('Native BarcodeDetector unavailable; trying ZXing.',error);detector=null}
2505:   }
2506:   if(attempt!==cameraAttemptId||!stream)return;
2507:   if(!detector&&!(await ensureZXingReader())){
2508:    if(attempt===cameraAttemptId&&stream)setCameraState('active','الكاميرا تعمل، لكن قارئ الباركود غير متاح حالياً. أدخل الرمز يدوياً أو أعد المحاولة.');
2509:    return;
2510:   }
2511:   if(attempt!==cameraAttemptId||!stream)return;
2512:   if(detector){setCameraState('active','الكاميرا تعمل. وجّهها نحو باركود الرف أو الصنف أو الوحدة.');scanFrame();return}
2513:   const Reader=window.ZXing?.BrowserMultiFormatReader;
2514:   if(typeof Reader!=='function'){setCameraState('active','الكاميرا تعمل، لكن قارئ الباركود غير متاح حالياً. أدخل الرمز يدوياً أو أعد المحاولة.');return}
2515:   fallbackReader=new Reader();const reader=fallbackReader;setCameraState('active','الكاميرا تعمل بقارئ متوافق مع المتصفح.');
2516:   Promise.resolve(reader.decodeFromVideoElementContinuously(video,(result,error)=>{
2517:    if(attempt!==cameraAttemptId||!stream)return;
2518:    if(result){const value=typeof result.getText==='function'?result.getText():result.text;handleCameraCode(value)}
2519:    else if(lastCameraCode&&Date.now()-lastCameraSeen>900)lastCameraCode='';
2520:    if(error&&!['NotFoundException','ChecksumException','FormatException'].includes(error.name)){cameraScanErrors++;if(cameraScanErrors===3)console.warn('ZXing scan warning',error)}else cameraScanErrors=0;
2521:   })).catch(error=>{if(attempt!==cameraAttemptId||!stream)return;console.warn('ZXing scanner stopped unexpectedly',error);const message=cameraErrorMessage(error);cameraStop(message);setCameraState('error',message)});
2522:  }catch(error){
2523:   if(attempt!==cameraAttemptId){if(openedStream&&stream!==openedStream)openedStream.getTracks().forEach(track=>track.stop());return}
2524:   const message=cameraErrorMessage(error);console.warn('Counter camera failed',error);cameraStop(message);setCameraState('error',message);
2525:  }finally{
2526:   if(attempt===cameraAttemptId){cameraStarting=false;if(!stream&&$('cameraStatus')?.dataset.state==='starting')setCameraState('idle','تعذر بدء الكاميرا. يمكنك إعادة المحاولة.');renderCounterStatus()}
2527:  }
2528: }
2529: async function scanFrame(){
2530:  if(!stream||!detector||scanning||document.hidden)return;
2531:  const now=Date.now();if(now-lastScanFrameAt<200){requestAnimationFrame(scanFrame);return}lastScanFrameAt=now;scanning=true;
2532:  try{const codes=await detector.detect($('video'));cameraScanErrors=0;if(codes.length)handleCameraCode(codes[0].rawValue);else if(lastCameraCode&&now-lastCameraSeen>900)lastCameraCode=''}
2533:  catch(error){cameraScanErrors++;if(cameraScanErrors===3){console.warn('Counter barcode detection failed',error);setCameraState('active','تعذرت قراءة الباركود حالياً.')}}
2534:  finally{scanning=false;if(stream&&detector&&!document.hidden)requestAnimationFrame(scanFrame)}
2535: }
2536: function cameraStop(message='تم إيقاف الكاميرا.'){
2537:  cameraAttemptId++;
2538:  cameraStarting=false;
2539:  cameraLookupBusy=false;
2540:  scanning=false;
2541:  const activeStream=stream;
2542:  stream=null;
2543:  if(activeStream)activeStream.getTracks().forEach(track=>track.stop());
2544:  const video=$('video');
2545:  if(video){video.pause();video.srcObject=null}
2546:  $('cameraStage').classList.add('hidden');
2547:  if(fallbackReader){try{fallbackReader.stopContinuousDecode?.();fallbackReader.reset?.()}catch(error){console.warn('ZXing cleanup failed',error)}fallbackReader=null}
2548:  detector=null;
2549:  lastCameraCode='';lastCameraSeen=0;lastScanFrameAt=0;cameraScanErrors=0;
2550:  setCameraState('idle',message);
2551: }
2552: $('todaySections').addEventListener('click',event=>{const button=event.target.closest('[data-open-session]');if(!button||button.disabled)return;openAssignedSession(button.dataset.openSession).catch(showCounterBootFailure)});$('openTodayBtn').onclick=()=>openCounterTab('today');
2553: $('loginBtn').onclick=async()=>{const button=$('loginBtn');button.disabled=true;$('loginError').textContent='';try{const {data,error}=await sb.auth.signInWithPassword({email:$('email').value.trim(),password:$('password').value});if(error)throw error;user=data.user;await boot()}catch(error){showCounterBootFailure(error)}finally{button.disabled=false}};$('loginLogoutBtn').onclick=async()=>{const {error}=await sb.auth.signOut({scope:'local'});if(error){$('loginError').textContent=friendlyErrorMessage(error);return}user=null;$('loginError').textContent='';$('loginLogoutBtn').classList.add('hidden')};
2554: $('findUnifiedBtn').onclick=()=>handleUnifiedBarcodeEntry().catch(error=>{console.warn('Unified barcode resolver failed',error);toast('تعذر قراءة الباركود. حاول مرة أخرى.',true)});$('fastMode').addEventListener('change',()=>handleCounterFastModeChange().catch(error=>{console.warn('Fast Scan mode change failed',error);toast('تعذر تغيير وضع المسح.',true)}));$('finishShelfBtn').onclick=finishCounterShelf;$('changeLocationBtn').onclick=changeCounterLocation;$('unifiedBarcode').addEventListener('change',()=>persistCounterDraft());$('quantity').addEventListener('input',async()=>{await persistCounterDraft();});$('quantity').addEventListener('keydown',async event=>{if(event.key!=='Enter'||!fastMode)return;event.preventDefault();if(!product){toast('امسح صنفاً أولاً قبل الإدخال السريع.',true);$('unifiedBarcode').focus();return}if(fastSavePending||$('saveBtn').disabled)return;fastSavePending=true;const productId=product.id,savedName=product.name||product.sku||product.barcode||'الصنف',savedQuantity=Number($('quantity').value),savedUnit=$('unit').value;try{await saveCount();if(!product||product.id!==productId){toast('تم تسجيل: '+savedName+' '+savedQuantity.toLocaleString('ar-EG')+' '+savedUnit);$('quantity').value='1';$('unifiedBarcode').focus()}}finally{fastSavePending=false;renderCounterStatus()}});$('note').addEventListener('input',()=>persistCounterDraft());$('unit').addEventListener('change',async()=>{await persistCounterDraft();await loadCounterExpectedBalance()});$('evidenceFile').addEventListener('change',()=>persistCounterDraft());$('pauseCounterBtn').onclick=pauseCounter;$('resumeCounterBtn').onclick=resumeCounter;$('clearCounterDraftBtn').onclick=clearCounterDraft;$('locSiblings').addEventListener('click',handleLocationNavClick);$('locChildren').addEventListener('click',handleLocationNavClick);$('counterSite').addEventListener('change',()=>chooseCounterSite($('counterSite').value).catch(error=>{console.warn('Counter site selection failed',error);toast('تعذر تحديد الموقع.',true)}));$('location').addEventListener('change',async()=>{const nextId=$('location').value;if(!nextId){if(product&&productLocationId){$('location').value=productLocationId;toast('احفظ الصنف الحالي أو امسح مسودته قبل إلغاء موقعه.',true);renderLocationNavigation();return}productLocationId=null;activeCounterShelfId=null;$('unifiedBarcode').value='';updateCounterScanSequenceUI();renderLocationNavigation();updateShelfCameraAvailability();await persistCounterDraft();await loadCounterExpectedBalance();return}await applyCounterLocation(nextId)});$('unifiedBarcode').addEventListener('input',scheduleCounterSmartSearch);$('unifiedBarcode').addEventListener('keydown',e=>{if(e.key==='Escape'){clearCounterSmartSearch();return}if(e.key==='ArrowDown'){const first=$('productSearchResults').querySelector('[data-product-search-id]');if(first){e.preventDefault();first.focus()}return}if(e.key==='Enter'){e.preventDefault();handleUnifiedBarcodeEntry().catch(error=>{console.warn('Unified barcode resolver failed',error);toast('تعذر قراءة الباركود. حاول مرة أخرى.',true)})}});$('productSearchResults').addEventListener('click',event=>{const button=event.target.closest('[data-product-search-id]');if(button)selectCounterSearchProduct(button.dataset.productSearchId).catch(error=>{console.warn('Counter smart search selection failed',error);toast('تعذر اختيار الصنف. حاول مرة أخرى.',true)})});$('productSearchResults').addEventListener('keydown',event=>{if(event.key!=='ArrowDown'&&event.key!=='ArrowUp'&&event.key!=='Escape')return;const options=[...$('productSearchResults').querySelectorAll('[data-product-search-id]')],index=options.indexOf(document.activeElement);if(event.key==='Escape'){event.preventDefault();clearCounterSmartSearch();$('unifiedBarcode').focus();return}if(!options.length)return;event.preventDefault();const next=event.key==='ArrowDown'?Math.min(options.length-1,index+1):index<=0?-1:index-1;if(next<0)$('unifiedBarcode').focus();else options[next].focus()});$('saveBtn').onclick=saveCount;$('cameraBtn').onclick=()=>toggleCameraFor();$('shelf-camera-button').onclick=()=>{const context=shelfCameraContext();if(!context.ok){$('shelf-camera-status').textContent=context.message;toast(context.message,true);return}$('shelf-camera-status').textContent='جارٍ فتح الكاميرا لالتقاط صورة الرف.';$('shelf-image-input').click()};$('shelf-image-input').addEventListener('change',handleShelfImageSelection);$('shelf-upload-button').onclick=uploadShelfImage;$('shelf-cancel-button').onclick=resetShelfPhotoDraft;$('minus').onclick=async()=>{$('quantity').value=Math.max(0,Number($('quantity').value)-1);await persistCounterDraft();};$('plus').onclick=async()=>{$('quantity').value=Number($('quantity').value)+1;await persistCounterDraft();};$('headerLogoutBtn').onclick=async()=>{cameraStop();resetShelfPhotoDraft();await sb.auth.signOut({scope:'local'});location.reload()};
2555: document.addEventListener('visibilitychange',async()=>{if(document.hidden&&(stream||cameraStarting))cameraStop('تم إيقاف الكاميرا تلقائياً عند إخفاء التطبيق.');const ok=await touchPresence(document.hidden?'idle':'online');if(ok)await queueCount()});window.addEventListener('pagehide',()=>{cameraStop('تم إيقاف الكاميرا عند مغادرة التطبيق.');resetShelfPhotoDraft()});window.addEventListener('online',()=>{renderCounterStatus({online:true});updateShelfCameraAvailability();touchPresence('online').then(async ok=>{if(ok){await queueCount();await syncQueue();if(session?.status==='active'&&member?.status==='active'&&!localPaused)$('saveBtn').disabled=false}})});window.addEventListener('offline',()=>{renderCounterStatus({online:false});updateShelfCameraAvailability()});
2556: document.querySelectorAll('#counterBottomNav button[data-tab]').forEach(button=>button.addEventListener('click',()=>openCounterTab(button.dataset.tab)));
2557: $('refreshMyLogBtn').onclick=()=>loadMyLog(true);
2558: $('myLogCards').addEventListener('click',event=>{const card=event.target.closest('.my-log-card[data-mylog-product]');if(!card)return;openMyLogDetail(card.dataset.mylogProduct,card.dataset.mylogLocation,card.dataset.shelfId).catch(error=>{console.warn('My Log detail open failed',error);toast('تعذر فتح تفاصيل البطاقة.',true)})});
2559: $('myLogDetailClose').onclick=()=>closeMyLogDetail();
2560: $('myLogDetailModal').addEventListener('click',event=>{if(event.target===$('myLogDetailModal')){closeMyLogDetail();return}const button=event.target.closest('[data-mylog-action]');if(button)myLogStageAction(button.dataset.mylogAction).catch(error=>{console.warn('My Log correction failed',error);toast(friendlyErrorMessage(error),true)})});
2561: document.addEventListener('keydown',event=>{if(event.key==='Escape'&&!myLogActionInFlight&&!$('myLogDetailModal').classList.contains('hidden'))closeMyLogDetail()});
2562: 
2563: $('refreshRecounts').onclick=loadRecountTasks;$('recountTasksDisclosure').addEventListener('toggle',()=>{if($('recountTasksDisclosure').open)loadRecountTasks()});$('openCompletedFromTodayBtn').onclick=openCompletedWorkspace;$('refreshCompletedOperations').onclick=loadCompletedOperations;$('completedOperationsList').addEventListener('click',event=>{const button=event.target.closest('[data-completed-session]');if(button)openCompletedResults(button.dataset.completedSession)});$('completedResultsBackBtn').onclick=()=>{$('completedResultsPanel').classList.add('hidden');$('completedOperationsPanel').classList.remove('hidden');completedSelectedSession=null};$('completedLoadMoreBtn').onclick=()=>loadCompletedResultsPage(false);$('accountLogoutBtn').onclick=()=>$('headerLogoutBtn').click();
2564: initCounterInstall();
2565: boot().catch(showCounterBootFailure);
2566: })();
2567: </script></body></html>
```

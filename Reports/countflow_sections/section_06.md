Section 6: Runtime Initialization & Counter Boot
Line Range: Lines 1501 to 1800 (Total: 300 lines)
Purpose: Contains the verbatim source lines 1501–1800 from countflow.html, preserving their original order.
Contents:
- HTML/CSS/JavaScript source in this contiguous range
- CSS classes/selectors: prototype, id, owners, storage, path, label, scan_code, cards, length, location_order_key, counted_at, classList
- JavaScript functions: loadCompletedOperations, hydrateCompletedResultDetails, renderCompletedResults, loadCompletedResultsPage, openCompletedResults, renderCounterAccount, openCompletedWorkspace, loadHistory, handleMemberBroadcast, subscribe, setCameraState, toggleCameraFor

Verbatim Code
```text
1501:  const box=$('completedOperationsList');if(!box)return;
1502:  if(!completedOperations.length){box.innerHTML='<div class="muted">لا توجد عمليات مكتملة مسندة إليك حتى الآن.</div>';return}
1503:  box.innerHTML=completedOperations.map(item=>{
1504:   const date=item.closed_at||item.updated_at||item.created_at;
1505:   const dateLabel=date?new Date(date).toLocaleString('ar-EG'):'—';
1506:   const code=item.operation_code?(' · '+item.operation_code):'';
1507:   const type=item.operation_type?(' · '+item.operation_type):'';
1508:   return '<button type="button" class="completed-operation-card" data-completed-session="'+esc(item.id)+'"><span class="completed-operation-mark"><i class="fa-solid fa-check" aria-hidden="true"></i></span><span class="grow"><strong>'+esc(item.name||'عملية جرد مكتملة')+'</strong><small>'+esc(dateLabel)+esc(code)+esc(type)+'</small></span><i class="fa-solid fa-chevron-left" aria-hidden="true"></i></button>';
1509:  }).join('');
1510: }
1511: async function loadCompletedOperations(){
1512:  const box=$('completedOperationsList');if(!box)return;
1513:  if(!member?.id||!project?.id){box.textContent='تعذر تحديد عضوية المشروع الحالية.';return}
1514:  box.innerHTML='<div class="muted">جارٍ تحميل العمليات المكتملة…</div>';
1515:  try{
1516:   const {data:assignments,error}=await sb.from('count_assignments').select('session_id').eq('project_id',project.id).eq('member_id',member.id).eq('status','done').limit(1000);
1517:   if(error)throw error;
1518:   const ids=[...new Set((assignments||[]).map(x=>x.session_id).filter(Boolean))];
1519:   if(!ids.length){completedOperations=[];renderCompletedOperations();return}
1520:   const {data:sessions,error:sessionError}=await sb.from('count_sessions').select('id,project_id,name,status,started_at,closed_at,created_at,operation_code,operation_type,branch_location_id,site_location_id').eq('project_id',project.id).eq('status','completed').in('id',ids).order('closed_at',{ascending:false}).limit(1000);
1521:   if(sessionError)throw sessionError;
1522:   completedOperations=sessions||[];renderCompletedOperations();
1523:  }catch(error){console.warn('Counter completed operations load failed',error);box.innerHTML='<div class="muted">تعذر تحميل العمليات المكتملة. تحقق من الاتصال ثم أعد المحاولة.</div>';toast('تعذر تحميل سجل العمليات المكتملة.',true)}
1524: }
1525: async function hydrateCompletedResultDetails(rows){
1526:  const pids=[...new Set((rows||[]).map(x=>x.product_id).filter(id=>id&&!completedProducts[id]))];
1527:  for(let offset=0;offset<pids.length;offset+=200){
1528:   const {data,error}=await sb.from('count_products').select('id,sku,name,barcode,base_unit,image_url,catalog_product_id').in('id',pids.slice(offset,offset+200));
1529:   if(error)throw error;for(const item of data||[])completedProducts[item.id]=item;
1530:  }
1531:  const owners=new Map();
1532:  for(const id of [...new Set((rows||[]).map(x=>x.product_id).filter(Boolean))]){
1533:   const item=completedProducts[id];if(!item||Object.prototype.hasOwnProperty.call(completedImageUrls,id))continue;
1534:   const reference=String(item.image_url||'').trim();if(!reference){completedImageUrls[id]='';continue}
1535:   const external=safeExternalProductImageUrl(reference);if(external){completedImageUrls[id]=external;continue}
1536:   if(!isProjectProductImagePath(reference,project?.id,item.catalog_product_id)){completedImageUrls[id]='';continue}
1537:   if(!owners.has(reference))owners.set(reference,[]);owners.get(reference).push(id);
1538:  }
1539:  const paths=[...owners.keys()];
1540:  for(let offset=0;offset<paths.length;offset+=50){
1541:   const batch=paths.slice(offset,offset+50),{data,error}=await sb.storage.from('counting-product-images').createSignedUrls(batch,3600);
1542:   if(error)throw error;const signed=new Map((data||[]).filter(x=>x?.path).map(x=>[x.path,x.signedUrl||x.signedURL||'']));
1543:   for(const path of batch)for(const id of owners.get(path)||[])completedImageUrls[id]=signed.get(path)||'';
1544:  }
1545:  let frontier=[...new Set((rows||[]).map(x=>x.location_id).filter(id=>id&&!completedLocations[id]))];
1546:  for(let depth=0;frontier.length&&depth<24;depth++){
1547:   const next=[];
1548:   for(let offset=0;offset<frontier.length;offset+=200){
1549:    const {data,error}=await sb.from('count_locations').select('id,code,name,sort_order,parent_id').eq('project_id',project.id).in('id',frontier.slice(offset,offset+200));
1550:    if(error)throw error;
1551:    for(const place of data||[]){completedLocations[place.id]=place;if(place.parent_id&&!completedLocations[place.parent_id])next.push(place.parent_id)}
1552:   }
1553:   frontier=[...new Set(next)];
1554:  }
1555: }
1556: function renderCompletedResults(){
1557:  const box=$('completedResultsList');if(!box)return;
1558:  const groups=[];let active=null;
1559:  for(const row of completedRows){
1560:   const place=completedLocationPath(row.location_id),key=String(row.location_order_key||place.key||row.location_id||'~');
1561:   if(!active||active.key!==key){active={key,label:place.label,cards:[]};groups.push(active)}
1562:   const item=completedProducts[row.product_id]||{},name=item.name||item.sku||row.scan_code||'صنف بدون اسم';
1563:   const image=completedImageUrls[item.id]||PRODUCT_IMAGE_FALLBACK,barcode=item.barcode||row.scan_code||'—';
1564:   const scanned=row.scan_code&&row.scan_code!==barcode&&row.scan_code!==item.sku?row.scan_code:'';
1565:   const quantity=Number(row.quantity),qtyText=Number.isFinite(quantity)?quantity.toLocaleString('ar-EG',{maximumFractionDigits:6}):'—';
1566:   const date=row.counted_at?new Date(row.counted_at):null,time=date&&!Number.isNaN(date.getTime())?date.toLocaleString('ar-EG'):'—';
1567:   active.cards.push('<article class="counter-result-card" data-entry-id="'+esc(row.id)+'"><div class="counter-result-media"><img src="'+esc(image)+'" alt="'+esc(name)+'" loading="lazy" decoding="async" onerror="this.onerror=null;this.src=\''+PRODUCT_IMAGE_FALLBACK+'\'"></div><div class="counter-result-body"><strong class="counter-result-name">'+esc(name)+'</strong><div class="counter-result-code">الباركود: '+esc(barcode)+'</div>'+(item.sku?'<div class="counter-result-code">SKU: '+esc(item.sku)+'</div>':'')+(scanned?'<div class="counter-result-code">رمز المسح: '+esc(scanned)+'</div>':'')+'<div class="counter-result-meta"><span>الوحدة: '+esc(row.unit||item.base_unit||'غير محددة')+'</span></div><div class="counter-result-qty"><strong>'+qtyText+'</strong><span>'+esc(row.unit||item.base_unit||'وحدة')+'</span></div><small class="counter-result-time">'+time+'</small></div></article>');
1568:  }
1569:  box.innerHTML=groups.length?groups.map(group=>'<section class="counter-result-group"><div class="counter-result-group-head"><strong>'+esc(group.label)+'</strong><small>'+group.cards.length.toLocaleString('ar-EG')+' نتيجة</small></div><div class="counter-result-grid">'+group.cards.join('')+'</div></section>').join(''):'<div class="muted">لا توجد إدخالات محفوظة في هذه العملية.</div>';
1570:  const loaded=completedRows.length,total=completedTotal;
1571:  $('completedResultsRangeLabel').textContent=total?'عرض '+loaded.toLocaleString('ar-EG')+' من '+total.toLocaleString('ar-EG')+' إدخال':'لا توجد إدخالات';
1572:  $('completedLoadMoreBtn').disabled=!completedCursor||loaded>=total;
1573:  $('completedLoadMoreBtn').textContent=loaded>=total?'تم تحميل النتائج':'تحميل نتائج أخرى';
1574: }
1575: async function loadCompletedResultsPage(reset=true){
1576:  const selected=completedSelectedSession;if(!selected||!member||!project)return;
1577:  if(reset){completedRows=[];completedCursor=null;completedTotal=0;completedProducts={};completedImageUrls={};completedLocations={};$('completedResultsList').innerHTML='<div class="muted">جارٍ تحميل النتائج المحفوظة…</div>'}
1578:  const cursor=reset?null:completedCursor;
1579:  $('completedLoadMoreBtn').disabled=true;$('completedResultsRangeLabel').textContent='جارٍ تحميل النتائج…';
1580:  try{
1581:   const [page,total,unitTotals]=await Promise.all([
1582:    sb.rpc('count_get_counter_cart_page',{p_session_id:selected.id,p_device_id:deviceId||bindDeviceIdentity(member,project),p_after_location_order_key:cursor?.location_order_key||null,p_after_counted_at:cursor?.counted_at||null,p_after_entry_id:cursor?.id||null,p_limit:40}),
1583:    sb.from('count_entries').select('id',{count:'exact',head:true}).eq('session_id',selected.id).eq('member_id',member.id),
1584:    sb.rpc('count_get_counter_cart_totals',{p_session_id:selected.id,p_device_id:deviceId||bindDeviceIdentity(member,project)})
1585:   ]);
1586:   if(page.error)throw page.error;
1587:   if(total.error)console.warn('Completed entry count unavailable',total.error);
1588:   if(unitTotals.error)console.warn('Completed unit totals unavailable',unitTotals.error);
1589:   const rows=page.data||[];await hydrateCompletedResultDetails(rows);completedRows.push(...rows);
1590:   completedTotal=Number(total.count??completedRows.length);
1591:   completedCursor=rows.length?{location_order_key:rows[rows.length-1].location_order_key,counted_at:rows[rows.length-1].counted_at,id:rows[rows.length-1].id}:null;
1592:   const totalsText=(unitTotals.data||[]).map(x=>Number(x.quantity_total||0).toLocaleString('ar-EG',{maximumFractionDigits:6})+' '+x.unit+' · '+Number(x.entry_count||0).toLocaleString('ar-EG')+' سجل').join('، ');
1593:   $('completedResultsSummary').textContent='عملية مكتملة · عرض للقراءة فقط · '+completedTotal.toLocaleString('ar-EG')+' سجل'+(totalsText?' · الإجمالي: '+totalsText:'');
1594:   renderCompletedResults();
1595:  }catch(error){console.warn('Completed counter results failed',error);$('completedResultsList').innerHTML='<div class="muted">تعذر تحميل النتائج المحفوظة. لم نعرض ترتيباً محلياً بديلاً عن ترتيب الخادم.</div>';$('completedResultsRangeLabel').textContent='تعذر تحميل النتائج';toast('تعذر تحميل نتائج العملية المكتملة.',true)}
1596: }
1597: async function openCompletedResults(sessionId){
1598:  const selected=completedOperations.find(x=>x.id===sessionId);if(!selected)return;
1599:  completedSelectedSession=selected;$('completedOperationsPanel').classList.add('hidden');$('completedResultsPanel').classList.remove('hidden');
1600:  $('completedResultsTitle').textContent=selected.name||'نتائج العملية المكتملة';
1601:  await loadCompletedResultsPage(true);
1602: }
1603: function renderCounterAccount(){
1604:  if(!$('accountName'))return;
1605:  $('accountName').textContent=member?.display_name||user?.user_metadata?.full_name||user?.email||'—';
1606:  $('accountEmail').textContent=user?.email||'—';$('accountRole').textContent=roleLabel(member?.role||'counter');
1607:  $('accountMembershipStatus').textContent=member?.status||'—';$('accountProject').textContent=project?.name||'—';
1608:  $('accountDevice').textContent=session?(deviceReady?'معتمد لهذه العملية':'لم يتم اعتماد الجهاز لهذه العملية'):'لا توجد عملية مفتوحة';
1609:  $('accountConnection').textContent=navigator.onLine?'متصل بالإنترنت':'دون اتصال';
1610:  const approvalKey='countflow-device-approved:'+project?.id+':'+member?.id+':'+deviceId;
1611:  $('accountDevice').textContent=session?(deviceReady?'معتمد لهذه العملية':'غير معتمد أو لم يتم التحقق'):(localStorage.getItem(approvalKey)==='1'?'سبق اعتماد هذا الجهاز؛ سيعاد التحقق عند بدء العملية':'لم يتم اعتماد الجهاز أو لم يتم التحقق');
1612:  const syncKey='countflow-last-successful-sync:'+project?.id+':'+member?.id+':'+deviceId,syncAt=Number(localStorage.getItem(syncKey)||0);
1613:  $('accountLastSync').textContent=syncAt?new Date(syncAt).toLocaleString('ar-EG'):'لم تتم مزامنة عمليات على هذا الجهاز بعد';
1614:  $('accountCurrentOperation').textContent=session?.name||'لا توجد عملية مفتوحة';
1615:  queueAll().then(rows=>{$('accountPendingQueue').textContent=String((rows||[]).filter(x=>x.project_id===project?.id&&x.member_id===member?.id).length)}).catch(()=>{$('accountPendingQueue').textContent='—'});
1616: }
1617: async function openCompletedWorkspace(){
1618:  if(!member||!project){toast('تعذر تحديد عضوية المشروع الحالية.',true);return}
1619:  deviceId=deviceId||bindDeviceIdentity(member,project);session=null;deviceReady=false;localPaused=false;
1620:  $('sessionName').textContent='سجل العمليات المكتملة';$('sessionStatus').textContent='قراءة فقط';$('workbenchOperationLabel').textContent='سجل عملياتك المكتملة';
1621:  updateCounterSaveState();return openCounterTab('completed');
1622: }
1623: async function loadHistory(){
1624:  if(!session||!member){
1625:   $('myCount').textContent='0';$('historyList').textContent='لا توجد عملية جرد لعرض السجل.';
1626:   counterCartRows=[];counterCartOffset=0;counterCartCursor=null;counterCartTotal=0;
1627:   counterCartProducts={};counterCartImageUrls={};counterCartLocations={...Object.fromEntries((allLocations||[]).map(x=>[x.id,x]))};
1628:   counterCartServerTotalsByUnit={};counterCartTotalsLoadedAt=null;counterCartTotalsError=false;counterCartLocalConversionError=false;
1629:   renderCounterResults();await renderCounterCart();return;
1630:  }
1631:  const filters=q=>q.eq('session_id',session.id).eq('member_id',member.id);
1632:  const [total,cartTotals,page]=await Promise.all([
1633:   filters(sb.from('count_entries').select('id',{count:'exact',head:true})),
1634:   sb.rpc('count_get_counter_cart_totals',{p_session_id:session.id,p_device_id:deviceId}),
1635:   sb.rpc('count_get_counter_cart_page',{p_session_id:session.id,p_device_id:deviceId,p_after_location_order_key:null,p_after_counted_at:null,p_after_entry_id:null,p_limit:40})
1636:  ]);
1637:  counterCartServerTotalsByUnit={};counterCartTotalsError=!!cartTotals.error;counterCartTotalsLoadedAt=null;
1638:  if(cartTotals.error)console.warn('Counter cart aggregate failed',cartTotals.error);
1639:  else{
1640:   for(const row of cartTotals.data||[]){const unit=String(row.unit||'وحدة'),amount=Number(row.quantity_total);if(Number.isFinite(amount))counterCartServerTotalsByUnit[unit]=amount}
1641:   counterCartTotalsLoadedAt=new Date().toISOString();
1642:  }
1643:  if(total.error){console.warn('Counter count total failed',total.error);toast('تعذر تحديث إجمالي عملياتك. حاول مرة أخرى.',true);$('myCount').textContent='—'}
1644:  else $('myCount').textContent=Number(total.count||0).toLocaleString('ar-EG');
1645:  if(page.error){
1646:   console.warn('Counter ordered cart page failed',page.error);
1647:   $('historyList').textContent='تعذر تحميل نتيجة الجرد المرتبة. حاول تحديث الصفحة.';$('historyRangeLabel').textContent='تعذر تحميل النتائج';$('loadMoreHistoryBtn').disabled=true;
1648:   toast('تعذر تحميل نتيجة الجرد المرتبة؛ لم نعرض ترتيباً بديلاً غير مضمون.',true);
1649:   counterCartRows=[];counterCartOffset=0;counterCartCursor=null;counterCartTotal=Number(total.count||0);
1650:   await renderCounterCart();return;
1651:  }
1652:  const rows=page.data||[];counterCartRows=rows;counterCartOffset=rows.length;counterCartTotal=Number(total.count??rows.length);
1653:  const last=rows[rows.length-1];
1654:  counterCartCursor=last?{location_order_key:last.location_order_key,counted_at:last.counted_at,id:last.id}:null;
1655:  await hydrateCounterCartDetails(rows,true);
1656:  renderCounterResults();
1657:  await renderCounterCart();
1658: }
1659: 
1660: async function handleMemberBroadcast(msg){
1661:  const p=msg.payload||msg,table=p.table||p.data?.table,row=p.record||p.new||p.data?.record||p.old||p.data?.old;
1662:  if(!row)return;
1663:  if((table==='count_sessions'||table==='count_assignments')&&row.project_id===project?.id){
1664:   try{
1665:    const currentId=session?.id||null;
1666:    assignedSessions=await loadAssignedSessionsForCurrentMember();renderOperationSwitcher();
1667:    const current=currentId?assignedSessions.find(item=>item.id===currentId):null;
1668:    if(currentId&&!current){
1669:     await returnToToday('تم تغيير أو سحب إسناد العملية الحالية. راجع قائمة اليوم لاختيار مهمة مسندة أخرى.');
1670:     toast('لم يعد إسناد العملية الحالية نشطاً؛ لم ننتقل إلى عملية أخرى تلقائياً.',true);
1671:    }else if(currentId&&current&&table==='count_sessions'&&row.id===currentId){
1672:     if(current.status==='planned')await returnToToday('أصبحت العملية مجدولة وتنتظر بدء المشرف.');
1673:     else{await persistCounterDraft(localPaused);await activateAssignedSession(current)}
1674:    }else renderTodayView();if(!$('tab-completed').classList.contains('hidden'))await loadCompletedOperations();
1675:   }catch(error){
1676:    console.warn('Counter assignment refresh failed',error);
1677:    if(session)await returnToToday('تعذر التحقق من الإسناد؛ أوقفنا مساحة العمل احتياطياً حتى نجاح التحقق.');
1678:    else renderTodayView('تعذر تحديث قائمة الإسنادات. لم يتم فتح عملية أخرى.');
1679:    toast('تعذر التحقق من إسناداتك. أُوقفت العملية مؤقتاً.',true);
1680:   }
1681:   return;
1682:  }
1683:  if(table==='count_locations'&&row.project_id===project?.id){if(session)await loadLocations();return}
1684:  if(table==='count_members'&&row.id===member?.id){
1685:   member=row;if(row.status!=='active'){deviceReady=false;clearCounterExpectedBalance()}
1686:   $('saveBtn').disabled=row.status!=='active'||session?.status!=='active'||!deviceReady||localPaused;
1687:   if(row.status==='active'&&session)touchPresence('online').then(ok=>{if(ok)queueCount()});
1688:   toast(row.status==='active'?'تم استئناف حسابك':'تم إيقاف حسابك مؤقتاً بواسطة المشرف');return;
1689:  }
1690:  if(table==='count_recount_tasks'){if(session)await loadRecountTasks();return}
1691:  if(table==='count_devices'&&row.device_id===deviceId){
1692:   if(row.status==='revoked'||row.status==='pending'){deviceReady=false;clearCounterExpectedBalance();localStorage.removeItem('countflow-device-approved:'+project.id+':'+member.id+':'+deviceId);$('saveBtn').disabled=true;$('assignmentHint').textContent=row.status==='pending'?'هذا الجهاز ينتظر موافقة المشرف.':'تم إبطال هذا الجهاز بواسطة المشرف.';toast(row.status==='pending'?'الجهاز في انتظار الاعتماد':'تم إبطال الجهاز الحالي')}
1693:   else if(row.status==='active'&&session?.status==='active'&&member?.status==='active'){localStorage.setItem('countflow-device-approved:'+project.id+':'+member.id+':'+deviceId,'1');touchPresence('online').then(ok=>{if(ok)queueCount()});$('assignmentHint').textContent='تم اعتماد الجهاز بواسطة المشرف. جارٍ تأكيد الهوية مع الخادم.'}
1694:  }
1695:  updateShelfCameraAvailability();
1696: }
1697: let memberChannel=null;async function subscribe(){await sb.realtime.setAuth();if(memberChannel)await sb.removeChannel(memberChannel);memberChannel=sb.channel('countflow:member:'+member.id,{config:{private:true}}).on('broadcast',{event:'UPDATE'},handleMemberBroadcast).on('broadcast',{event:'INSERT'},handleMemberBroadcast).on('broadcast',{event:'DELETE'},handleMemberBroadcast).subscribe(s=>{$('syncState').textContent=s==='SUBSCRIBED'?'● اتصال مستقر':'● جارٍ استعادة الاتصال';$('syncState').classList.toggle('off',s!=='SUBSCRIBED')})}
1698: let scanning=false,lastCameraCode='',lastCameraSeen=0,lastScanFrameAt=0,cameraStarting=false,cameraAttemptId=0,cameraScanErrors=0,cameraLookupBusy=false;
1699: function setCameraState(state,message){
1700:  const active=cameraTarget==='location'?'locationCameraBtn':'cameraBtn',other=cameraTarget==='location'?'cameraBtn':'locationCameraBtn',btn=$(active),otherBtn=$(other),status=$('cameraStatus');
1701:  const activeTarget=cameraTarget==='location'?'كود الموقع':'كود الصنف',otherTarget=cameraTarget==='location'?'كود الصنف':'كود الموقع';
1702:  const action=state==='active'?'إيقاف':state==='error'?'إعادة المحاولة':state==='unsupported'?'كاميرا غير متاحة':'فتح';
1703:  if(btn){btn.setAttribute('aria-label',action+' كاميرا '+activeTarget);btn.disabled=state==='starting';btn.setAttribute('aria-expanded',String(state==='active'))}
1704:  if(otherBtn){otherBtn.setAttribute('aria-label','فتح كاميرا '+otherTarget);otherBtn.disabled=state==='starting'||state==='active';otherBtn.setAttribute('aria-expanded','false')}
1705:  if(status){status.dataset.state=state;status.textContent=message||'';status.classList.toggle('hidden',!message)}
1706: }
1707: function toggleCameraFor(target){if(stream||cameraStarting){if(cameraTarget===target){cameraStop();return}cameraStop()}cameraTarget=target;cameraStart()}
1708: function cameraErrorMessage(error){
1709:  const name=String(error?.name||'');
1710:  if(['NotAllowedError','PermissionDeniedError','SecurityError'].includes(name))return 'إذن الكاميرا غير متاح.';
1711:  if(['NotFoundError','DevicesNotFoundError'].includes(name))return 'لا توجد كاميرا متاحة.';
1712:  if(['NotReadableError','TrackStartError','AbortError'].includes(name))return 'الكاميرا قيد الاستخدام أو تعذر تشغيلها.';
1713:  if(['OverconstrainedError','ConstraintNotSatisfiedError'].includes(name))return 'تعذر تشغيل الكاميرا الخلفية.';
1714:  if(name==='NotSupportedError')return 'المتصفح لا يدعم قراءة الباركود بالكاميرا.';
1715:  if(name==='TypeError')return 'تعذر تهيئة تدفق الكاميرا؛ تحقق من دعم المتصفح وإذن الوصول.';
1716:  return 'تعذر تشغيل الكاميرا.';
1717: }
1718: async function ensureZXingReader(){
1719:  if(typeof window.ZXing?.BrowserMultiFormatReader==='function')return true;
1720:  if(zxingLoaderPromise)return zxingLoaderPromise;
1721:  zxingLoaderPromise=new Promise(resolve=>{
1722:   const script=document.createElement('script');script.src='https://cdn.jsdelivr.net/npm/@zxing/library@0.23.0/umd/index.min.js';script.crossOrigin='anonymous';
1723:   script.onload=()=>resolve(typeof window.ZXing?.BrowserMultiFormatReader==='function');
1724:   script.onerror=()=>resolve(false);document.head.appendChild(script);
1725:  }).finally(()=>{if(typeof window.ZXing?.BrowserMultiFormatReader!=='function')zxingLoaderPromise=null});
1726:  return zxingLoaderPromise;
1727: }
1728: async function handleCameraCode(raw){
1729:  const code=String(raw||'').trim(),now=Date.now();if(!code)return;
1730:  lastCameraSeen=now;if(cameraLookupBusy||code===lastCameraCode)return;lastCameraCode=code;
1731:  const attempt=cameraAttemptId;cameraLookupBusy=true;
1732:  try{
1733:   if(cameraTarget==='location'){$('locationBarcode').value=code;await findLocation()}
1734:   else{$('barcode').value=code;await findProduct({source:'camera',isCurrent:()=>attempt===cameraAttemptId&&!!stream})}
1735:  }catch(error){console.warn('Camera barcode lookup failed',error)}
1736:  finally{if(attempt===cameraAttemptId)cameraLookupBusy=false}
1737: }
1738: async function cameraStart(){
1739:  if(!session||session.status!=='active'||member?.status!=='active'){setCameraState('error','الكاميرا متاحة داخل عملية نشطة فقط.');return}
1740:  if(stream||cameraStarting)return;
1741:  if(!window.isSecureContext){setCameraState('error','اتصال HTTPS مطلوب لتشغيل الكاميرا.');return}
1742:  if(!navigator.mediaDevices||typeof navigator.mediaDevices.getUserMedia!=='function'){setCameraState('error','الوصول إلى الكاميرا غير متاح على هذا الجهاز.');return}
1743:  cameraStarting=true;const attempt=++cameraAttemptId;cameraScanErrors=0;setCameraState('starting','جارٍ طلب إذن الكاميرا…');
1744:  let openedStream=null;
1745:  try{
1746:   // Request access from the user's click before loading any remote decoder.
1747:   openedStream=await navigator.mediaDevices.getUserMedia({video:{facingMode:{ideal:'environment'},width:{ideal:1280},height:{ideal:720}},audio:false});
1748:   if(attempt!==cameraAttemptId||document.hidden){openedStream.getTracks().forEach(track=>track.stop());return}
1749:   stream=openedStream;
1750:   const video=$('video');video.autoplay=true;video.muted=true;video.playsInline=true;video.srcObject=stream;
1751:   $('cameraStage').classList.remove('hidden');await video.play();
1752:   if(attempt!==cameraAttemptId||document.hidden){cameraStop('تم إيقاف الكاميرا لأن التطبيق لم يعد في الواجهة.');return}
1753:   setCameraState('active','تم فتح الكاميرا. جارٍ تهيئة قارئ الباركود…');
1754:   detector=null;
1755:   if(typeof window.BarcodeDetector==='function'){
1756:    try{
1757:     const requested=['ean_13','ean_8','upc_a','upc_e','code_128','code_39','itf','qr_code'];let formats=requested;
1758:     if(typeof window.BarcodeDetector.getSupportedFormats==='function'){
1759:      const supported=await window.BarcodeDetector.getSupportedFormats();
1760:      if(Array.isArray(supported))formats=requested.filter(x=>supported.includes(x));
1761:     }
1762:     if(formats.length)detector=new window.BarcodeDetector({formats});
1763:    }catch(error){console.info('Native BarcodeDetector unavailable; trying ZXing.',error);detector=null}
1764:   }
1765:   if(attempt!==cameraAttemptId||!stream)return;
1766:   if(!detector&&!(await ensureZXingReader())){
1767:    if(attempt===cameraAttemptId&&stream)setCameraState('active','الكاميرا تعمل، لكن قارئ الباركود غير متاح حالياً. أدخل الرمز يدوياً أو أعد المحاولة.');
1768:    return;
1769:   }
1770:   if(attempt!==cameraAttemptId||!stream)return;
1771:   if(detector){setCameraState('active','الكاميرا تعمل. وجّهها نحو باركود الصنف أو الموقع.');scanFrame();return}
1772:   const Reader=window.ZXing?.BrowserMultiFormatReader;
1773:   if(typeof Reader!=='function'){setCameraState('active','الكاميرا تعمل، لكن قارئ الباركود غير متاح حالياً. أدخل الرمز يدوياً أو أعد المحاولة.');return}
1774:   fallbackReader=new Reader();const reader=fallbackReader;setCameraState('active','الكاميرا تعمل بقارئ متوافق مع المتصفح.');
1775:   Promise.resolve(reader.decodeFromVideoElementContinuously(video,(result,error)=>{
1776:    if(attempt!==cameraAttemptId||!stream)return;
1777:    if(result){const value=typeof result.getText==='function'?result.getText():result.text;handleCameraCode(value)}
1778:    else if(lastCameraCode&&Date.now()-lastCameraSeen>900)lastCameraCode='';
1779:    if(error&&!['NotFoundException','ChecksumException','FormatException'].includes(error.name)){cameraScanErrors++;if(cameraScanErrors===3)console.warn('ZXing scan warning',error)}else cameraScanErrors=0;
1780:   })).catch(error=>{if(attempt!==cameraAttemptId||!stream)return;console.warn('ZXing scanner stopped unexpectedly',error);const message=cameraErrorMessage(error);cameraStop(message);setCameraState('error',message);toast(message,true)});
1781:  }catch(error){
1782:   if(attempt!==cameraAttemptId){if(openedStream&&stream!==openedStream)openedStream.getTracks().forEach(track=>track.stop());return}
1783:   const message=cameraErrorMessage(error);console.warn('Counter camera failed',error);cameraStop(message);setCameraState('error',message);toast(message,true);
1784:  }finally{
1785:   if(attempt===cameraAttemptId){cameraStarting=false;if(!stream&&$('cameraStatus').dataset.state==='starting')setCameraState('idle','تعذر بدء الكاميرا. يمكنك إعادة المحاولة أو إدخال الباركود يدوياً.')}
1786:  }
1787: }
1788: async function scanFrame(){
1789:  if(!stream||!detector||scanning||document.hidden)return;
1790:  const now=Date.now();if(now-lastScanFrameAt<200){requestAnimationFrame(scanFrame);return}lastScanFrameAt=now;scanning=true;
1791:  try{const codes=await detector.detect($('video'));cameraScanErrors=0;if(codes.length)handleCameraCode(codes[0].rawValue);else if(lastCameraCode&&now-lastCameraSeen>900)lastCameraCode=''}
1792:  catch(error){cameraScanErrors++;if(cameraScanErrors===3){console.warn('Counter barcode detection failed',error);setCameraState('active','تعذرت قراءة الباركود حالياً.')}}
1793:  finally{scanning=false;if(stream&&detector&&!document.hidden)requestAnimationFrame(scanFrame)}
1794: }
1795: function cameraStop(message='تم إيقاف الكاميرا.'){
1796:  cameraAttemptId++;
1797:  cameraStarting=false;
1798:  cameraLookupBusy=false;
1799:  scanning=false;
1800:  const activeStream=stream;
```

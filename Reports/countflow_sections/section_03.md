Section 3: Operational UI, Forms & Data Rendering
Line Range: Lines 601 to 900 (Total: 300 lines)
Purpose: Contains the verbatim source lines 601–900 from countflow.html, preserving their original order.
Contents:
- HTML/CSS/JavaScript source in this contiguous range
- HTML IDs: retryQueueBtn
- CSS classes/selectors: client_event_id, subtle, id, length, x, recount_task_id, quantity, unit, scan_code, device_id, session_id, product_id
- JavaScript functions: deviceQueueRows, reportDeviceQueue, queueCount, renderQueueIssues, syncQueue, touchPresence, counterSessionStatusLabel, paintCounterTab, openCounterTab, showApp, counterTimeZone, counterDateKeyInZone

Verbatim Code
```text
601:  const rows=data||[];
602:  if(!rows.length){counterCartCursor=null;counterCartTotal=counterCartRows.length;renderCounterResults();await renderCounterCart();return}
603:  const loaded=new Set(counterCartRows.map(x=>x.id));
604:  if(rows.some(x=>loaded.has(x.id))){
605:   toast('توقف تحميل الصفحة لمنع تكرار نتيجة الجرد.',true);
606:   buttons.forEach(button=>{button.disabled=false;button.textContent='إعادة المحاولة'});return;
607:  }
608:  const last=rows[rows.length-1];counterCartRows.push(...rows);counterCartOffset=counterCartRows.length;
609:  await hydrateCounterCartDetails(rows,false);renderCounterResults();await renderCounterCart();
610: }
611: 
612: function deviceQueueRows(all){
613:  if(!member||!project)return all;
614:  return all.filter(x=>x.project_id===project.id&&x.member_id===member.id&&x.device_id===deviceId);
615: }
616: async function reportDeviceQueue(){
617:  if(!navigator.onLine||!session||!member||!project||!deviceId||!['active','paused','review'].includes(session.status))return null;
618:  queueReportRequested=true;
619:  if(queueReportPromise)return queueReportPromise;
620:  queueReportPromise=(async()=>{
621:   let latest=null;
622:   while(queueReportRequested){
623:    queueReportRequested=false;
624:    const rows=(await queueAll()).filter(x=>x.project_id===project.id&&x.member_id===member.id&&x.device_id===deviceId&&x.session_id===session.id);
625:    const canonicalQueue=rows.map(x=>({
626:     client_event_id:String(x.client_event_id||''),
627:     project_id:String(x.project_id||''),
628:     session_id:String(x.session_id||''),
629:     member_id:String(x.member_id||''),
630:     device_id:String(x.device_id||''),
631:     product_id:String(x.product_id||''),
632:     location_id:String(x.location_id||''),
633:     recount_task_id:String(x.recount_task_id||''),
634:     quantity:String(x.quantity??''),
635:     unit:String(x.unit??''),
636:     scan_code:String(x.scan_code||''),
637:     note:String(x.note||'')
638:    })).sort((a,b)=>a.client_event_id.localeCompare(b.client_event_id));
639:    const digest=canonicalQueue.length?Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(JSON.stringify(canonicalQueue)))),v=>v.toString(16).padStart(2,'0')).join(''):null;
640:    const {data,error}=await sb.rpc('count_report_device_queue',{p_session_id:session.id,p_device_id:deviceId,p_pending_count:rows.length,p_queue_digest:digest});
641:    if(error){
642:     $('assignmentHint').textContent='تعذر تأكيد مزامنة هذا الجهاز حالياً. ستبقى العمليات محفوظة ولن يتم اعتماد الجلسة حتى يكتمل التأكيد.';
643:     $('saveBtn').disabled=true;
644:     queueReportRequested=false;
645:     return null;
646:    }
647:    if(data?.session_status)session.status=data.session_status;
648:    if(session.status!=='active')clearCounterExpectedBalance();
649:    $('sessionStatus').textContent=session.status==='active'?'جلسة نشطة':session.status==='paused'?'الجلسة متوقفة مؤقتاً':session.status==='review'?'قيد المراجعة':'غير نشطة';
650:    $('saveBtn').disabled=session.status!=='active'||member.status!=='active'||!deviceReady||localPaused;
651:    const ack=$('queueBarrierState');
652:    if(ack)ack.textContent='حالة المزامنة: '+Number(data?.pending_queue_count||0)+' عملية بانتظار الإرسال';
653:    latest=data;
654:   }
655:   return latest;
656:  })().finally(()=>{queueReportPromise=null;if(queueReportRequested)reportDeviceQueue()});
657:  return queueReportPromise;
658: }
659: async function queueCount(){
660:  const all=await queueAll(),mine=deviceQueueRows(all);
661:  $('queueCount').textContent=mine.length;
662:  await reportDeviceQueue();
663:  await renderQueueIssues();
664: }
665: async function renderQueueIssues(){
666:  const box=$('queueIssues');if(!box)return;
667:  const all=await queueAll(),mine=deviceQueueRows(all);
668:  const failed=mine.filter(x=>x.sync_error);
669:  const queued=mine.filter(x=>!x.sync_error);
670:  const currentSessionId=session?.id||null;
671:  const held=queued.filter(x=>!currentSessionId||x.session_id!==currentSessionId||session?.status!=='active');
672:  const retryable=failed.filter(x=>currentSessionId&&x.session_id===currentSessionId&&session?.status==='active');
673:  const sections=[];
674:  if(held.length){
675:   sections.push('<div style="padding:9px 0;border-top:1px solid var(--line)"><b>عمليات محفوظة تنتظر استئناف الجلسة ('+held.length+')</b><p class="muted">حافظنا على هذه العمليات دون حذف أو نقل. لن تتم مزامنتها حتى تصبح جلستها نفسها نشطة؛ تواصل مع المشرف لمعالجة الجلسة قبل اعتماد التقرير.</p>'+held.slice(0,6).map(x=>'<div><small>'+esc(x.scan_code||'عملية عد')+' · محفوظة لجلسة سابقة'+'</small></div>').join('')+'</div>');
676:  }
677:  if(failed.length){
678:   sections.push('<div style="padding:9px 0;border-top:1px solid var(--line)"><b>عمليات تحتاج إلى مراجعة ('+failed.length+')</b><p class="muted">حافظنا على هذه العمليات. راجع سبب عدم اكتمالها؛ ويمكن إعادة المحاولة للعمليات التابعة للجلسة النشطة الحالية فقط.</p>'+failed.slice(0,8).map(x=>'<div style="padding:6px 0"><b>'+esc(x.scan_code||'عملية عد')+'</b><small class="muted" style="display:block">'+esc(friendlyErrorMessage(x.sync_error))+'</small></div>').join('')+(failed.length>8?'<small class="muted">و '+(failed.length-8)+' عمليات أخرى…</small>':'')+(retryable.length?'<button id="retryQueueBtn" class="soft" style="margin-top:10px">إعادة محاولة '+retryable.length+' عملية للجلسة الحالية</button>':'')+'</div>');
679:  }
680:  box.innerHTML=sections.length?'<div class="panel" style="border-color:#f0c7a4;background:#fffaf5"><b>حالة مزامنة العمليات</b>'+sections.join('')+'</div>':'';
681:  if(retryable.length){
682:   $('retryQueueBtn').onclick=async()=>{
683:    const current=await queueAll();
684:    const ids=new Set(retryable.map(x=>x.client_event_id));
685:    for(const x of current){
686:     if(ids.has(x.client_event_id)&&x.project_id===project?.id&&x.member_id===member?.id&&x.device_id===deviceId&&x.session_id===session?.id){
687:      await queuePut({...x,sync_error:null,failed_at:null});
688:     }
689:    }
690:    await syncQueue();await renderQueueIssues();
691:   };
692:  }
693: }
694: async function syncQueue(){
695:  if(!navigator.onLine||!session||!member||!project||session.status==='planned')return false;
696:  const sessionId=session.id,projectId=project.id,memberId=member.id,device=deviceId;
697:  const all=await queueAll();
698:  const deviceRows=all.filter(x=>x.project_id===projectId&&x.member_id===memberId&&x.device_id===device);
699:  const currentRows=deviceRows.filter(x=>x.session_id===sessionId);
700:  const pending=currentRows.filter(x=>!x.sync_error);
701:  if(!pending.length){await queueCount();return true;}
702:  const {data:serverSession,error:sessionError}=await sb.from('count_sessions').select('status').eq('id',sessionId).eq('project_id',projectId).maybeSingle();
703:  if(sessionError||!serverSession){
704:   $('assignmentHint').textContent='تعذر التحقق من حالة الجلسة؛ أبقينا عمليات العد في الجهاز ولم نرسلها.';
705:   await queueCount();return false;
706:  }
707:  session.status=serverSession.status;
708:  if(session.status!=='active'){
709:   $('assignmentHint').textContent='توجد '+currentRows.length+' عمليات محفوظة محلياً لهذه الجلسة. الجلسة ليست نشطة؛ لم نرسل العمليات ولم نحذفها. اطلب من المشرف استئناف الجلسة أو معالجة الطابور قبل الاعتماد.';
710:   await queueCount();return false;
711:  }
712:  let synced=0;
713:  for(const x of pending){
714:   const args=x.recount_task_id?{p_task_id:x.recount_task_id,p_quantity:x.quantity,p_unit:x.unit,p_client_event_id:x.client_event_id,p_scan_code:x.scan_code,p_device_id:x.device_id,p_note:x.note}:{p_session_id:x.session_id,p_product_id:x.product_id,p_location_id:x.location_id,p_quantity:x.quantity,p_unit:x.unit,p_client_event_id:x.client_event_id,p_scan_code:x.scan_code,p_device_id:x.device_id,p_note:x.note};
715:   const {error}=await sb.rpc(x.recount_task_id?'count_record_recount_entry':'count_record_entry',args);
716:   if(error){
717:    console.warn('count sync',error);
718:    const transient=!error.status||error.status===0||error.status===401||error.status>=500||/network|fetch|timeout/i.test(error.message||'');
719:    if(transient)break;
720:    await queuePut({...x,sync_error:friendlyErrorMessage(error),failed_at:new Date().toISOString()});
721:    continue;
722:   }
723:   await queueDelete(x.client_event_id);synced++;
724:  }
725:  await queueCount();
726:  if(synced){try{localStorage.setItem('countflow-last-successful-sync:'+projectId+':'+memberId+':'+device,String(Date.now()))}catch(_){}toast('تمت مزامنة '+synced+' عملية');await loadHistory();await loadRecountTasks();}
727:  return synced===pending.length;
728: }
729: async function touchPresence(state){
730:  if(!member||!project||!session||!['active','paused'].includes(session.status)||member.status!=='active'){deviceReady=false;clearCounterExpectedBalance();$('saveBtn').disabled=true;return false}
731:  const approvalKey='countflow-device-approved:'+project.id+':'+member.id+':'+deviceId;
732:  if(!navigator.onLine){
733:   clearCounterExpectedBalance();
734:   deviceReady=localStorage.getItem(approvalKey)==='1'&&session?.status==='active'&&member?.status==='active';
735:   $('saveBtn').disabled=!deviceReady||localPaused;
736:   return deviceReady;
737:  }
738:  const {data:memberState,error:memberCheckError}=await sb.from('count_members').select('status').eq('id',member.id).maybeSingle();
739:  if(!memberCheckError&&(!memberState||memberState.status!=='active')){
740:   deviceReady=false;clearCounterExpectedBalance();localStorage.removeItem(approvalKey);member.status=memberState?.status||'removed';
741:   $('saveBtn').disabled=true;$('assignmentHint').textContent='تم إيقاف عضويتك أو سحبها بواسطة المشرف. تواصل معه لاستعادة صلاحية العد.';
742:   return false;
743:  }
744:  if(!session){deviceReady=false;clearCounterExpectedBalance();$('saveBtn').disabled=true;return false}
745:  const {data:presence,error}=await sb.rpc('count_touch_presence',{
746:   p_session_id:session.id,p_device_id:deviceId,p_device_label:(navigator.userAgent||'جهاز ويب').slice(0,120),
747:   p_platform:(navigator.platform||'web').slice(0,60),p_app_version:'countflow-counter-1.0',
748:   p_state:state||(document.hidden?'idle':'online'),p_location_id:$('location')?.value||null
749:  });
750:  if(error){
751:   deviceReady=false;clearCounterExpectedBalance();console.warn('presence heartbeat',error.message);localStorage.removeItem(approvalKey);
752:   $('saveBtn').disabled=true;$('assignmentHint').textContent='تعذر التحقق من اعتماد الجهاز حالياً. تحقق من الاتصال وحاول مرة أخرى.';
753:   return false;
754:  }
755:  if(!presence?.ok){
756:   deviceReady=false;clearCounterExpectedBalance();localStorage.removeItem(approvalKey);$('saveBtn').disabled=true;
757:   $('assignmentHint').textContent=presence?.device_status==='pending'?'هذا جهاز جديد وينتظر اعتماد المشرف قبل السماح بالعد.':'هذا الجهاز مبطل؛ اطلب من المشرف إعادة تفعيله.';
758:   return false;
759:  }
760:  deviceReady=true;localStorage.setItem(approvalKey,'1');
761:  if(presence.session_status)session.status=presence.session_status;
762:  if(session.status!=='active')clearCounterExpectedBalance();
763:  updateCounterSaveState();
764:  $('sessionStatus').textContent=session.status==='active'?'جلسة نشطة':session.status==='paused'?'الجلسة متوقفة مؤقتاً':session.status==='review'?'قيد المراجعة':'غير نشطة';
765:  $('saveBtn').disabled=session.status!=='active'||member.status!=='active'||!deviceReady||localPaused;
766:  return true;
767: }
768: function counterSessionStatusLabel(status){return ({planned:'مجدولة',active:'نشطة',paused:'متوقفة مؤقتاً',review:'قيد المراجعة'})[status]||'غير نشطة'}
769: function paintCounterTab(tab){
770:  if(!['today','count','history','completed','account'].includes(tab))return;
771:  const isToday=tab==='today';
772:  $('todayView').classList.toggle('hidden',!isToday);
773:  $('counterWorkbench').classList.toggle('hidden',isToday);
774:  for(const name of ['count','history','completed','account']){
775:   const panel=$('tab-'+name);
776:   if(panel)panel.classList.toggle('hidden',name!==tab);
777:  }
778:  document.querySelectorAll('#counterBottomNav button[data-tab]').forEach(button=>{
779:   const active=button.dataset.tab===tab;
780:   button.classList.toggle('active',active);
781:   if(active)button.setAttribute('aria-current','page');else button.removeAttribute('aria-current');
782:  });
783:  if($('recountTasksDisclosure'))$('recountTasksDisclosure').classList.toggle('hidden',tab!=='count');
784: }
785: async function openCounterTab(tab){
786:  if(!['today','count','history','completed','account'].includes(tab))return;
787:  if(tab==='today'){await returnToToday();return}
788:  if(tab!=='count'&&(stream||cameraStarting))cameraStop('تم إيقاف الكاميرا عند مغادرة تبويب الجرد.');
789:  paintCounterTab(tab);updateCounterSaveState();
790:  try{
791:   if(tab==='history')await loadHistory();
792:   if(tab==='completed')await loadCompletedOperations();
793:   if(tab==='account')renderCounterAccount();
794:  }catch(error){console.error('[CountFlow Counter] tab load failed',error);toast('تعذر تحميل محتوى التبويب. تحقق من الاتصال ثم أعد المحاولة.',true)}
795: }
796: function showApp(){
797:  $('login').classList.add('hidden');$('workspace').classList.remove('hidden');
798:  $('counterBottomNav').classList.remove('hidden');
799:  $('userLabel').textContent=member?.display_name||'مندوب الجرد';$('projectName').textContent='CountFlow';
800:  paintCounterTab('today');
801:  $('projectSwitch').classList.toggle('hidden',availableMemberships.length<2);
802:  $('sessionName').textContent='لا توجد عملية محددة';$('sessionStatus').textContent='لم يتم اختيار عملية';
803:  updateCounterSaveState();
804: }
805: 
806: function counterTimeZone(value){
807:  const zone=String(value||'Africa/Cairo').trim()||'Africa/Cairo';
808:  try{new Intl.DateTimeFormat('en-US',{timeZone:zone}).format(new Date());return zone}
809:  catch(_){return 'Africa/Cairo'}
810: }
811: function counterDateKeyInZone(value,timeZone){
812:  const date=value instanceof Date?value:new Date(value);
813:  if(Number.isNaN(date.getTime()))return null;
814:  const parts=new Intl.DateTimeFormat('en-US',{timeZone:counterTimeZone(timeZone),year:'numeric',month:'2-digit',day:'2-digit'}).formatToParts(date);
815:  const part=name=>parts.find(item=>item.type===name)?.value||'';
816:  const year=part('year'),month=part('month'),day=part('day');
817:  return year&&month&&day?year+'-'+month+'-'+day:null;
818: }
819: function counterScheduleLabel(item){
820:  if(!item?.planned_start_at)return 'موعد غير محدد';
821:  const zone=counterTimeZone(item.schedule_timezone),options={timeZone:zone,day:'numeric',month:'short',hour:'2-digit',minute:'2-digit'};
822:  const start=new Date(item.planned_start_at);
823:  if(Number.isNaN(start.getTime()))return 'موعد غير محدد';
824:  const formatter=new Intl.DateTimeFormat('ar-EG',options),startLabel=formatter.format(start);
825:  if(!item.planned_end_at)return startLabel;
826:  const end=new Date(item.planned_end_at);
827:  return Number.isNaN(end.getTime())?startLabel:startLabel+' – '+formatter.format(end);
828: }
829: function counterOperationTypeLabel(value){
830:  const labels={full_inventory:'جرد شامل',cycle_count:'جرد دوري',spot_check:'جرد جزئي',recount:'إعادة جرد',stock_check:'مراجعة مخزون'};
831:  return labels[String(value||'').toLowerCase()]||'عملية جرد';
832: }
833: function renderTodaySection(title,items,kind){
834:  if(!items.length)return '';
835:  const cards=items.map(item=>{
836:   const status=item.status||'planned',planned=status==='planned',paused=status==='paused',review=status==='review';
837:   const statusClass=planned?'is-planned':paused?'is-paused':review?'is-review':'';
838:   const action=planned?'بانتظار بدء المشرف':paused?'فتح العملية المتوقفة':review?'عرض نتائج العملية':'فتح مساحة الجرد';
839:   const actionClass=planned?'is-locked':'is-ready';
840:   const meta=[counterScheduleLabel(item),item.operation_code?('كود '+item.operation_code):'',counterOperationTypeLabel(item.operation_type)].filter(Boolean);
841:   return '<article class="today-card '+(kind==='ongoing'?'is-ongoing':'')+(planned?' is-planned':'')+'" data-session-id="'+esc(item.id)+'">'+
842:    '<div class="today-card-top"><span class="today-card-status '+statusClass+'">'+esc(counterSessionStatusLabel(status))+'</span><span class="muted" style="font-size:10px">عملية مستقلة</span></div>'+
843:    '<h3>'+esc(item.name||'عملية جرد')+'</h3>'+
844:    '<div class="today-card-meta">'+meta.map(value=>'<span>'+esc(value)+'</span>').join('')+'</div>'+
845:    '<button type="button" class="today-card-action '+actionClass+'" data-open-session="'+esc(item.id)+'" '+(planned?'disabled aria-disabled="true"':'')+'>'+action+'</button>'+
846:   '</article>';
847:  }).join('');
848:  return '<section class="today-section" data-today-section="'+kind+'"><div class="today-section-head"><h2>'+title+'</h2><span>'+items.length.toLocaleString('ar-EG')+' عملية</span></div><div class="today-cards">'+cards+'</div></section>';
849: }
850: function renderTodayView(message){
851:  const sections=$('todaySections'),empty=$('todayEmpty');if(!sections||!empty)return;
852:  const now=new Date(),buckets={today:[],ongoing:[],unscheduled:[]};
853:  for(const item of assignedSessions||[]){
854:   const status=String(item.status||'').toLowerCase(),scheduled=!!item.planned_start_at,zone=counterTimeZone(item.schedule_timezone);
855:   const startKey=scheduled?counterDateKeyInZone(item.planned_start_at,zone):null,todayKey=counterDateKeyInZone(now,zone);
856:   if(status==='planned'){
857:    if(!scheduled)buckets.unscheduled.push(item);
858:    else if(startKey===todayKey)buckets.today.push(item);
859:    continue;
860:   }
861:   if(['active','paused','review'].includes(status)){
862:    if(!scheduled||!startKey||startKey<todayKey)buckets.ongoing.push(item);
863:    else buckets.today.push(item);
864:   }
865:  }
866:  const order=(a,b)=>{
867:   const priority={active:0,planned:1,paused:2,review:3};
868:   return (priority[a.status]??9)-(priority[b.status]??9)||
869:    String(a.planned_start_at||'9999').localeCompare(String(b.planned_start_at||'9999'))||
870:    String(a.id||'').localeCompare(String(b.id||''));
871:  };
872:  Object.values(buckets).forEach(rows=>rows.sort(order));
873:  $('todayCount').textContent=String(buckets.today.length);
874:  $('ongoingCount').textContent=String(buckets.ongoing.length);
875:  $('plannedCount').textContent=String(buckets.today.filter(item=>item.status==='planned').length+buckets.unscheduled.length);
876:  sections.innerHTML=[
877:   renderTodaySection('عمليات اليوم',buckets.today,'today'),
878:   renderTodaySection('عمليات مستمرة من أيام سابقة',buckets.ongoing,'ongoing'),
879:   renderTodaySection('عمليات بموعد غير محدد',buckets.unscheduled,'unscheduled')
880:  ].filter(Boolean).join('');
881:  const visibleCount=buckets.today.length+buckets.ongoing.length+buckets.unscheduled.length;
882:  empty.classList.toggle('hidden',visibleCount>0);
883:  if(!visibleCount){
884:   const hasAssigned=(assignedSessions||[]).length>0;
885:   empty.querySelector('strong').textContent=hasAssigned?'لا توجد عملية مسندة تبدأ اليوم':'لا توجد عمليات جرد مسندة إليك حالياً';
886:   // The empty-state heading is sufficient; no secondary coaching paragraph is rendered.
887:  }
888:  $('todayMessage').textContent=message||'';
889: }
890: async function openAssignedSession(sessionId){
891:  const item=(assignedSessions||[]).find(row=>row.id===sessionId);
892:  if(!item){toast('لم يعد هذا التكليف متاحاً. حدّث قائمة عمليات اليوم.',true);return}
893:  if(item.status==='planned'){toast('هذه العملية مجدولة وتنتظر بدء المشرف.',true);return}
894:  if(!['active','paused','review'].includes(item.status)){toast('حالة العملية لا تسمح بفتحها حالياً.',true);return}
895:  await activateAssignedSession(item);
896: }
897: async function returnToToday(message){
898:  if(session){
899:   try{await persistCounterDraft(localPaused)}catch(error){console.warn('Counter draft preservation before Today navigation failed',error)}
900:   if(['active','paused'].includes(session.status)){
```

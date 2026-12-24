# Section 3: Offline Queue, Device Status & Today Operations

**Line Range:** Lines 601 to 900 (Total: 300 lines)
**Purpose:** Implements local queue visibility, retry and synchronization behavior, device presence, and the Today operations view.
**Contents:**
- HTML IDs: `#retryQueueBtn`
- HTML/CSS classes: `.muted`, `.soft`, `.panel`, `.today-card`, `.today-card-top`, `.today-card-status`, `.today-card-meta`, `.today-card-action`, `.today-section`, `.today-section-head`
- JavaScript functions: `queueCount()`, `renderQueueIssues()`, `syncQueue()`, `touchPresence()`, `counterSessionStatusLabel()`, `paintCounterTab()`, `openCounterTab()`, `showApp()`, `counterTimeZone()`, `counterDateKeyInZone()`
- Supabase RPC calls: `count_report_device_queue`, `count_touch_presence`

---

## Verbatim Code

`````text
601:    queueReportRequested=false;
602:    const rows=(await queueAll()).filter(x=>x.project_id===project.id&&x.member_id===member.id&&x.device_id===deviceId&&x.session_id===session.id);
603:    const canonicalQueue=rows.map(x=>({
604:     client_event_id:String(x.client_event_id||''),
605:     project_id:String(x.project_id||''),
606:     session_id:String(x.session_id||''),
607:     member_id:String(x.member_id||''),
608:     device_id:String(x.device_id||''),
609:     product_id:String(x.product_id||''),
610:     location_id:String(x.location_id||''),
611:     recount_task_id:String(x.recount_task_id||''),
612:     quantity:String(x.quantity??''),
613:     unit:String(x.unit??''),
614:     scan_code:String(x.scan_code||''),
615:     note:String(x.note||''),
616:     entry_kind:String(x.entry_kind||'count'),
617:     correction_action:String(x.correction_action||''),
618:     correction_target_quantity:String(x.correction_target_quantity??'')
619:    })).sort((a,b)=>a.client_event_id.localeCompare(b.client_event_id));
620:    const digest=canonicalQueue.length?Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(JSON.stringify(canonicalQueue)))),v=>v.toString(16).padStart(2,'0')).join(''):null;
621:    const {data,error}=await sb.rpc('count_report_device_queue',{p_session_id:session.id,p_device_id:deviceId,p_pending_count:rows.length,p_queue_digest:digest});
622:    if(error){
623:     $('assignmentHint').textContent='تعذر تأكيد مزامنة هذا الجهاز حالياً. ستبقى العمليات محفوظة ولن يتم اعتماد الجلسة حتى يكتمل التأكيد.';
624:     $('saveBtn').disabled=true;
625:     queueReportRequested=false;
626:     return null;
627:    }
628:    if(data?.session_status)session.status=data.session_status;
629:    if(session.status!=='active')clearCounterExpectedBalance();
630:    $('sessionStatus').textContent=session.status==='active'?'جلسة نشطة':session.status==='paused'?'الجلسة متوقفة مؤقتاً':session.status==='review'?'قيد المراجعة':'غير نشطة';
631:    $('saveBtn').disabled=session.status!=='active'||member.status!=='active'||!deviceReady||localPaused;
632:    const ack=$('queueBarrierState');
633:    if(ack)ack.textContent='حالة المزامنة: '+Number(data?.pending_queue_count||0)+' عملية بانتظار الإرسال';
634:    renderCounterStatus();
635:    latest=data;
636:   }
637:   return latest;
638:  })().finally(()=>{queueReportPromise=null;if(queueReportRequested)reportDeviceQueue()});
639:  return queueReportPromise;
640: }
641: async function queueCount(){
642:  const all=await queueAll(),mine=deviceQueueRows(all);
643:  $('queueCount').textContent=mine.length;
644:  counterQueuePendingCount=mine.filter(row=>!row.sync_error).length;
645:  counterQueueRejectedCount=mine.filter(row=>!!row.sync_error).length;
646:  renderCounterStatus();
647:  await reportDeviceQueue();
648:  await renderQueueIssues();
649:  renderCounterStatus();
650: }
651: async function renderQueueIssues(){
652:  const box=$('queueIssues');if(!box)return;
653:  const all=await queueAll(),mine=deviceQueueRows(all);
654:  const failed=mine.filter(x=>x.sync_error);
655:  const queued=mine.filter(x=>!x.sync_error);
656:  const currentSessionId=session?.id||null;
657:  const held=queued.filter(x=>!currentSessionId||x.session_id!==currentSessionId||session?.status!=='active');
658:  const retryable=failed.filter(x=>currentSessionId&&x.session_id===currentSessionId&&session?.status==='active');
659:  const sections=[];
660:  if(held.length){
661:   sections.push('<div style="padding:9px 0;border-top:1px solid var(--line)"><b>عمليات محفوظة تنتظر استئناف الجلسة ('+held.length+')</b><p class="muted">حافظنا على هذه العمليات دون حذف أو نقل. لن تتم مزامنتها حتى تصبح جلستها نفسها نشطة؛ تواصل مع المشرف لمعالجة الجلسة قبل اعتماد التقرير.</p>'+held.slice(0,6).map(x=>'<div><small>'+esc(x.scan_code||'عملية عد')+' · محفوظة لجلسة سابقة'+'</small></div>').join('')+'</div>');
662:  }
663:  if(failed.length){
664:   sections.push('<div style="padding:9px 0;border-top:1px solid var(--line)"><b>عمليات تحتاج إلى مراجعة ('+failed.length+')</b><p class="muted">حافظنا على هذه العمليات. راجع سبب عدم اكتمالها؛ ويمكن إعادة المحاولة للعمليات التابعة للجلسة النشطة الحالية فقط.</p>'+failed.slice(0,8).map(x=>'<div style="padding:6px 0"><b>'+esc(x.scan_code||'عملية عد')+'</b><small class="muted" style="display:block">'+esc(friendlyErrorMessage(x.sync_error))+'</small></div>').join('')+(failed.length>8?'<small class="muted">و '+(failed.length-8)+' عمليات أخرى…</small>':'')+(retryable.length?'<button id="retryQueueBtn" class="soft" style="margin-top:10px">إعادة محاولة '+retryable.length+' عملية للجلسة الحالية</button>':'')+'</div>');
665:  }
666:  box.innerHTML=sections.length?'<div class="panel" style="border-color:#f0c7a4;background:#fffaf5"><b>حالة مزامنة العمليات</b>'+sections.join('')+'</div>':'';
667:  if(retryable.length){
668:   $('retryQueueBtn').onclick=async()=>{
669:    const current=await queueAll();
670:    const ids=new Set(retryable.map(x=>x.client_event_id));
671:    for(const x of current){
672:     if(ids.has(x.client_event_id)&&x.project_id===project?.id&&x.member_id===member?.id&&x.device_id===deviceId&&x.session_id===session?.id){
673:      await queuePut({...x,sync_error:null,failed_at:null});
674:     }
675:    }
676:    await syncQueue();await renderQueueIssues();
677:   };
678:  }
679: }
680: async function syncQueue(){
681:  if(!navigator.onLine||!session||!member||!project||session.status==='planned')return false;
682:  const sessionId=session.id,projectId=project.id,memberId=member.id,device=deviceId;
683:  const all=await queueAll();
684:  const deviceRows=all.filter(x=>x.project_id===projectId&&x.member_id===memberId&&x.device_id===device);
685:  const currentRows=deviceRows.filter(x=>x.session_id===sessionId);
686:  const pending=currentRows.filter(x=>!x.sync_error).sort((a,b)=>String(a.created_at||'').localeCompare(String(b.created_at||''))||Number(a.queue_order||0)-Number(b.queue_order||0)||String(a.client_event_id||'').localeCompare(String(b.client_event_id||'')));
687:  if(!pending.length){await queueCount();return true;}
688:  const {data:serverSession,error:sessionError}=await sb.from('count_sessions').select('status').eq('id',sessionId).eq('project_id',projectId).maybeSingle();
689:  if(sessionError||!serverSession){
690:   $('assignmentHint').textContent='تعذر التحقق من حالة الجلسة؛ أبقينا عمليات العد في الجهاز ولم نرسلها.';
691:   await queueCount();return false;
692:  }
693:  session.status=serverSession.status;
694:  if(session.status!=='active'){
695:   $('assignmentHint').textContent='توجد '+currentRows.length+' عمليات محفوظة محلياً لهذه الجلسة. الجلسة ليست نشطة؛ لم نرسل العمليات ولم نحذفها. اطلب من المشرف استئناف الجلسة أو معالجة الطابور قبل الاعتماد.';
696:   await queueCount();return false;
697:  }
698:  let synced=0;
699:  for(const x of pending){
700:   let rpcName,args;
701:   if(x.entry_kind==='correction'||x.correction_action){
702:    rpcName='count_record_correction_entry';
703:    args={p_session_id:x.session_id,p_product_id:x.product_id,p_location_id:x.location_id,p_target_quantity:x.correction_target_quantity===null||x.correction_target_quantity===undefined?null:Number(x.correction_target_quantity),p_correction_action:x.correction_action,p_client_event_id:x.client_event_id,p_device_id:x.device_id,p_input_quantity:x.correction_input_quantity===null||x.correction_input_quantity===undefined?null:Number(x.correction_input_quantity),p_input_unit:x.correction_input_unit||null};
704:   }else if(x.entry_kind==='pending_intake'){
705:    rpcName='count_submit_pending_intake';args=x.pending_intake_args||{};
706:   }else{
707:    rpcName=x.recount_task_id?'count_record_recount_entry':'count_record_entry';
708:    args=x.recount_task_id?{p_task_id:x.recount_task_id,p_quantity:x.quantity,p_unit:x.unit,p_client_event_id:x.client_event_id,p_scan_code:x.scan_code,p_device_id:x.device_id,p_note:x.note}:{p_session_id:x.session_id,p_product_id:x.product_id,p_location_id:x.location_id,p_quantity:x.quantity,p_unit:x.unit,p_client_event_id:x.client_event_id,p_scan_code:x.scan_code,p_device_id:x.device_id,p_note:x.note};
709:   }
710:   const {error}=await sb.rpc(rpcName,args);
711:   if(error){
712:    console.warn('count sync',error);
713:    const transient=!error.status||error.status===0||error.status===401||error.status>=500||/network|fetch|timeout/i.test(error.message||'');
714:    if(transient)break;
715:    await queuePut({...x,sync_error:friendlyErrorMessage(error),failed_at:new Date().toISOString()});
716:    continue;
717:   }
718:   await queueDelete(x.client_event_id);synced++;
719:  }
720:  await queueCount();
721:  if(synced){try{localStorage.setItem('countflow-last-successful-sync:'+projectId+':'+memberId+':'+device,String(Date.now()))}catch(_){}toast('تمت مزامنة '+synced+' عملية');await loadHistory();await loadRecountTasks();}
722:  return synced===pending.length;
723: }
724: let syncQueueInFlight=null;
725: const syncQueueCore=syncQueue;
726: syncQueue=async function(...args){
727:  if(syncQueueInFlight)return syncQueueInFlight;
728:  setCounterBusy('sync',true);
729:  const running=(async()=>syncQueueCore(...args))();
730:  syncQueueInFlight=running;
731:  try{return await running}
732:  finally{
733:   if(syncQueueInFlight===running)syncQueueInFlight=null;
734:   setCounterBusy('sync',false);
735:  }
736: };
737: 
738: async function touchPresence(state){
739:  if(!member||!project||!session||!['active','paused'].includes(session.status)||member.status!=='active'){deviceReady=false;clearCounterExpectedBalance();$('saveBtn').disabled=true;return false}
740:  const approvalKey='countflow-device-approved:'+project.id+':'+member.id+':'+deviceId;
741:  if(!navigator.onLine){
742:   clearCounterExpectedBalance();
743:   deviceReady=localStorage.getItem(approvalKey)==='1'&&session?.status==='active'&&member?.status==='active';
744:   $('saveBtn').disabled=!deviceReady||localPaused;
745:   return deviceReady;
746:  }
747:  const {data:memberState,error:memberCheckError}=await sb.from('count_members').select('status').eq('id',member.id).maybeSingle();
748:  if(!memberCheckError&&(!memberState||memberState.status!=='active')){
749:   deviceReady=false;clearCounterExpectedBalance();localStorage.removeItem(approvalKey);member.status=memberState?.status||'removed';
750:   $('saveBtn').disabled=true;$('assignmentHint').textContent='تم إيقاف عضويتك أو سحبها بواسطة المشرف. تواصل معه لاستعادة صلاحية العد.';
751:   return false;
752:  }
753:  if(!session){deviceReady=false;clearCounterExpectedBalance();$('saveBtn').disabled=true;return false}
754:  const {data:presence,error}=await sb.rpc('count_touch_presence',{
755:   p_session_id:session.id,p_device_id:deviceId,p_device_label:(navigator.userAgent||'جهاز ويب').slice(0,120),
756:   p_platform:(navigator.platform||'web').slice(0,60),p_app_version:'countflow-counter-1.0',
757:   p_state:state||(document.hidden?'idle':'online'),p_location_id:$('location')?.value||null
758:  });
759:  if(error){
760:   deviceReady=false;clearCounterExpectedBalance();console.warn('presence heartbeat',error.message);localStorage.removeItem(approvalKey);
761:   $('saveBtn').disabled=true;$('assignmentHint').textContent='تعذر التحقق من اعتماد الجهاز حالياً. تحقق من الاتصال وحاول مرة أخرى.';
762:   return false;
763:  }
764:  if(!presence?.ok){
765:   deviceReady=false;clearCounterExpectedBalance();localStorage.removeItem(approvalKey);$('saveBtn').disabled=true;
766:   $('assignmentHint').textContent=presence?.device_status==='pending'?'هذا جهاز جديد وينتظر اعتماد المشرف قبل السماح بالعد.':'هذا الجهاز مبطل؛ اطلب من المشرف إعادة تفعيله.';
767:   return false;
768:  }
769:  deviceReady=true;localStorage.setItem(approvalKey,'1');
770:  if(presence.session_status)session.status=presence.session_status;
771:  if(session.status!=='active')clearCounterExpectedBalance();
772:  updateCounterSaveState();
773:  $('sessionStatus').textContent=session.status==='active'?'جلسة نشطة':session.status==='paused'?'الجلسة متوقفة مؤقتاً':session.status==='review'?'قيد المراجعة':'غير نشطة';
774:  $('saveBtn').disabled=session.status!=='active'||member.status!=='active'||!deviceReady||localPaused;
775:  return true;
776: }
777: const touchPresenceCore=touchPresence;
778: touchPresence=async function(...args){
779:  try{return await touchPresenceCore(...args)}
780:  finally{renderCounterStatus()}
781: };
782: 
783: function counterSessionStatusLabel(status){return ({planned:'مجدولة',active:'نشطة',paused:'متوقفة مؤقتاً',review:'قيد المراجعة'})[status]||'غير نشطة'}
784: function paintCounterTab(tab){
785:  if(!['today','count','history','completed','account'].includes(tab))return;
786:  const isToday=tab==='today';
787:  $('todayView').classList.toggle('hidden',!isToday);
788:  $('counterWorkbench').classList.toggle('hidden',isToday);
789:  for(const name of ['count','history','completed','account']){
790:   const panel=$('tab-'+name);
791:   if(panel)panel.classList.toggle('hidden',name!==tab);
792:  }
793:  document.querySelectorAll('#counterBottomNav button[data-tab]').forEach(button=>{
794:   const active=button.dataset.tab===tab;
795:   button.classList.toggle('active',active);
796:   if(active)button.setAttribute('aria-current','page');else button.removeAttribute('aria-current');
797:  });
798:  if($('recountTasksDisclosure'))$('recountTasksDisclosure').classList.toggle('hidden',tab!=='count');
799:  renderCounterStatus();
800: }
801: async function openCounterTab(tab){
802:  if(!['today','count','history','completed','account'].includes(tab))return;
803:  if(tab==='today'){await returnToToday();return}
804:  if(tab!=='count'&&(stream||cameraStarting))cameraStop('تم إيقاف الكاميرا عند مغادرة تبويب الجرد.');
805:  paintCounterTab(tab);updateCounterSaveState();
806:  try{if(tab==='history')await loadMyLog(true);if(tab==='completed')await loadCompletedOperations();if(tab==='account')renderCounterAccount()}
807:  catch(error){console.error('[CountFlow Counter] tab load failed',error);toast('تعذر تحميل محتوى التبويب. تحقق من الاتصال ثم أعد المحاولة.',true)}
808: }
809: function showApp(){
810:  $('login').classList.add('hidden');$('workspace').classList.remove('hidden');
811:  $('counterBottomNav').classList.remove('hidden');$('appHeader').classList.add('hidden');
812:  $('userLabel').textContent=member?.display_name||'مندوب الجرد';$('projectName').textContent='CountFlow';
813:  paintCounterTab('today');
814:  $('projectSwitch').classList.toggle('hidden',availableMemberships.length<2);$('projectSwitchLabel').classList.toggle('hidden',availableMemberships.length<2);
815:  updateCounterSaveState();renderCounterStatus();
816: }
817: 
818: function counterTimeZone(value){
819:  const zone=String(value||'Africa/Cairo').trim()||'Africa/Cairo';
820:  try{new Intl.DateTimeFormat('en-US',{timeZone:zone}).format(new Date());return zone}
821:  catch(_){return 'Africa/Cairo'}
822: }
823: function counterDateKeyInZone(value,timeZone){
824:  const date=value instanceof Date?value:new Date(value);
825:  if(Number.isNaN(date.getTime()))return null;
826:  const parts=new Intl.DateTimeFormat('en-US',{timeZone:counterTimeZone(timeZone),year:'numeric',month:'2-digit',day:'2-digit'}).formatToParts(date);
827:  const part=name=>parts.find(item=>item.type===name)?.value||'';
828:  const year=part('year'),month=part('month'),day=part('day');
829:  return year&&month&&day?year+'-'+month+'-'+day:null;
830: }
831: function counterScheduleLabel(item){
832:  if(!item?.planned_start_at)return 'موعد غير محدد';
833:  const zone=counterTimeZone(item.schedule_timezone),options={timeZone:zone,day:'numeric',month:'short',hour:'2-digit',minute:'2-digit'};
834:  const start=new Date(item.planned_start_at);
835:  if(Number.isNaN(start.getTime()))return 'موعد غير محدد';
836:  const formatter=new Intl.DateTimeFormat('ar-EG',options),startLabel=formatter.format(start);
837:  if(!item.planned_end_at)return startLabel;
838:  const end=new Date(item.planned_end_at);
839:  return Number.isNaN(end.getTime())?startLabel:startLabel+' – '+formatter.format(end);
840: }
841: function counterOperationTypeLabel(value){
842:  const labels={full_inventory:'جرد شامل',cycle_count:'جرد دوري',spot_check:'جرد جزئي',recount:'إعادة جرد',stock_check:'مراجعة مخزون'};
843:  return labels[String(value||'').toLowerCase()]||'عملية جرد';
844: }
845: function renderTodaySection(title,items,kind){
846:  if(!items.length)return '';
847:  const cards=items.map(item=>{
848:   const status=item.status||'planned',planned=status==='planned',paused=status==='paused',review=status==='review';
849:   const statusClass=planned?'is-planned':paused?'is-paused':review?'is-review':'';
850:   const action=planned?'بانتظار بدء المشرف':paused?'فتح العملية المتوقفة':review?'عرض نتائج العملية':'فتح مساحة الجرد';
851:   const actionClass=planned?'is-locked':'is-ready';
852:   const meta=[counterScheduleLabel(item),item.operation_code?('كود '+item.operation_code):'',counterOperationTypeLabel(item.operation_type)].filter(Boolean);
853:   return '<article class="today-card '+(kind==='ongoing'?'is-ongoing':'')+(planned?' is-planned':'')+'" data-session-id="'+esc(item.id)+'">'+
854:    '<div class="today-card-top"><span class="today-card-status '+statusClass+'">'+esc(counterSessionStatusLabel(status))+'</span><span class="muted" style="font-size:10px">عملية مستقلة</span></div>'+
855:    '<h3>'+esc(item.name||'عملية جرد')+'</h3>'+
856:    '<div class="today-card-meta">'+meta.map(value=>'<span>'+esc(value)+'</span>').join('')+'</div>'+
857:    '<button type="button" class="today-card-action '+actionClass+'" data-open-session="'+esc(item.id)+'" '+(planned?'disabled aria-disabled="true"':'')+'>'+action+'</button>'+
858:   '</article>';
859:  }).join('');
860:  return '<section class="today-section" data-today-section="'+kind+'"><div class="today-section-head"><h2>'+title+'</h2><span>'+items.length.toLocaleString('ar-EG')+' عملية</span></div><div class="today-cards">'+cards+'</div></section>';
861: }
862: function renderTodayView(message){
863:  const sections=$('todaySections'),empty=$('todayEmpty');if(!sections||!empty)return;
864:  const now=new Date(),buckets={today:[],ongoing:[],unscheduled:[]};
865:  for(const item of assignedSessions||[]){
866:   const status=String(item.status||'').toLowerCase(),scheduled=!!item.planned_start_at,zone=counterTimeZone(item.schedule_timezone);
867:   const startKey=scheduled?counterDateKeyInZone(item.planned_start_at,zone):null,todayKey=counterDateKeyInZone(now,zone);
868:   if(status==='planned'){
869:    if(!scheduled)buckets.unscheduled.push(item);
870:    else if(startKey===todayKey)buckets.today.push(item);
871:    continue;
872:   }
873:   if(['active','paused','review'].includes(status)){
874:    if(!scheduled||!startKey||startKey<todayKey)buckets.ongoing.push(item);
875:    else buckets.today.push(item);
876:   }
877:  }
878:  const order=(a,b)=>{
879:   const priority={active:0,planned:1,paused:2,review:3};
880:   return (priority[a.status]??9)-(priority[b.status]??9)||
881:    String(a.planned_start_at||'9999').localeCompare(String(b.planned_start_at||'9999'))||
882:    String(a.id||'').localeCompare(String(b.id||''));
883:  };
884:  Object.values(buckets).forEach(rows=>rows.sort(order));
885:  $('todayCount').textContent=String(buckets.today.length);
886:  $('ongoingCount').textContent=String(buckets.ongoing.length);
887:  $('plannedCount').textContent=String(buckets.today.filter(item=>item.status==='planned').length+buckets.unscheduled.length);
888:  sections.innerHTML=[
889:   renderTodaySection('عمليات اليوم',buckets.today,'today'),
890:   renderTodaySection('عمليات مستمرة من أيام سابقة',buckets.ongoing,'ongoing'),
891:   renderTodaySection('عمليات بموعد غير محدد',buckets.unscheduled,'unscheduled')
892:  ].filter(Boolean).join('');
893:  const visibleCount=buckets.today.length+buckets.ongoing.length+buckets.unscheduled.length;
894:  empty.classList.toggle('hidden',visibleCount>0);
895:  if(!visibleCount){
896:   const hasAssigned=(assignedSessions||[]).length>0;
897:   empty.querySelector('strong').textContent=hasAssigned?'لا توجد عملية مسندة تبدأ اليوم':'لا توجد عمليات جرد مسندة إليك حالياً';
898:   // The empty-state heading is sufficient; no secondary coaching paragraph is rendered.
899:  }
900:  $('todayMessage').textContent=message||'';
`````

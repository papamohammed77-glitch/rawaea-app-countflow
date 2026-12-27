# Section 3: Local Queue, Offline Sync & Core Navigation

**Line Range:** Lines 601 to 900 (Total: 300 lines)
**Purpose:** Contains device-local queue management, queued event synchronization, presence updates and shared navigation/date helpers.
**Contents:**
- IndexedDB/local queue reads and writes
- Queue status, retry handling and syncQueue flow
- Device presence and session status labels
- Tab navigation, app shell visibility and date/time helpers

---

## Verbatim Code

```text
601:   while(queueReportRequested){
602:    queueReportRequested=false;
603:    const rows=(await queueAll()).filter(x=>x.project_id===project.id&&x.member_id===member.id&&x.device_id===deviceId&&x.session_id===session.id);
604:    const canonicalQueue=rows.map(x=>({
605:     client_event_id:String(x.client_event_id||''),
606:     project_id:String(x.project_id||''),
607:     session_id:String(x.session_id||''),
608:     member_id:String(x.member_id||''),
609:     device_id:String(x.device_id||''),
610:     product_id:String(x.product_id||''),
611:     location_id:String(x.location_id||''),
612:     recount_task_id:String(x.recount_task_id||''),
613:     quantity:String(x.quantity??''),
614:     unit:String(x.unit??''),
615:     scan_code:String(x.scan_code||''),
616:     note:String(x.note||''),
617:     entry_kind:String(x.entry_kind||'count'),
618:     correction_action:String(x.correction_action||''),
619:     correction_target_quantity:String(x.correction_target_quantity??'')
620:    })).sort((a,b)=>a.client_event_id.localeCompare(b.client_event_id));
621:    const digest=canonicalQueue.length?Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(JSON.stringify(canonicalQueue)))),v=>v.toString(16).padStart(2,'0')).join(''):null;
622:    const {data,error}=await sb.rpc('count_report_device_queue',{p_session_id:session.id,p_device_id:deviceId,p_pending_count:rows.length,p_queue_digest:digest});
623:    if(error){
624:     $('assignmentHint').textContent='تعذر تأكيد مزامنة هذا الجهاز حالياً. ستبقى العمليات محفوظة ولن يتم اعتماد الجلسة حتى يكتمل التأكيد.';
625:     $('saveBtn').disabled=true;
626:     queueReportRequested=false;
627:     return null;
628:    }
629:    if(data?.session_status)session.status=data.session_status;
630:    if(session.status!=='active')clearCounterExpectedBalance();
631:    $('sessionStatus').textContent=session.status==='active'?'جلسة نشطة':session.status==='paused'?'الجلسة متوقفة مؤقتاً':session.status==='review'?'قيد المراجعة':'غير نشطة';
632:    $('saveBtn').disabled=session.status!=='active'||member.status!=='active'||!deviceReady||localPaused;
633:    const ack=$('queueBarrierState');
634:    if(ack)ack.textContent='حالة المزامنة: '+Number(data?.pending_queue_count||0)+' عملية بانتظار الإرسال';
635:    renderCounterStatus();
636:    latest=data;
637:   }
638:   return latest;
639:  })().finally(()=>{queueReportPromise=null;if(queueReportRequested)reportDeviceQueue()});
640:  return queueReportPromise;
641: }
642: async function queueCount(){
643:  const all=await queueAll(),mine=deviceQueueRows(all);
644:  $('queueCount').textContent=mine.length;
645:  counterQueuePendingCount=mine.filter(row=>!row.sync_error).length;
646:  counterQueueRejectedCount=mine.filter(row=>!!row.sync_error).length;
647:  renderCounterStatus();
648:  await reportDeviceQueue();
649:  await renderQueueIssues();
650:  renderCounterStatus();
651: }
652: async function renderQueueIssues(){
653:  const box=$('queueIssues');if(!box)return;
654:  const all=await queueAll(),mine=deviceQueueRows(all);
655:  const failed=mine.filter(x=>x.sync_error);
656:  const queued=mine.filter(x=>!x.sync_error);
657:  const currentSessionId=session?.id||null;
658:  const held=queued.filter(x=>!currentSessionId||x.session_id!==currentSessionId||session?.status!=='active');
659:  const retryable=failed.filter(x=>currentSessionId&&x.session_id===currentSessionId&&session?.status==='active');
660:  const sections=[];
661:  if(held.length){
662:   sections.push('<div style="padding:9px 0;border-top:1px solid var(--line)"><b>عمليات محفوظة تنتظر استئناف الجلسة ('+held.length+')</b><p class="muted">حافظنا على هذه العمليات دون حذف أو نقل. لن تتم مزامنتها حتى تصبح جلستها نفسها نشطة؛ تواصل مع المشرف لمعالجة الجلسة قبل اعتماد التقرير.</p>'+held.slice(0,6).map(x=>'<div><small>'+esc(x.scan_code||'عملية عد')+' · محفوظة لجلسة سابقة'+'</small></div>').join('')+'</div>');
663:  }
664:  if(failed.length){
665:   sections.push('<div style="padding:9px 0;border-top:1px solid var(--line)"><b>عمليات تحتاج إلى مراجعة ('+failed.length+')</b><p class="muted">حافظنا على هذه العمليات. راجع سبب عدم اكتمالها؛ ويمكن إعادة المحاولة للعمليات التابعة للجلسة النشطة الحالية فقط.</p>'+failed.slice(0,8).map(x=>'<div style="padding:6px 0"><b>'+esc(x.scan_code||'عملية عد')+'</b><small class="muted" style="display:block">'+esc(friendlyErrorMessage(x.sync_error))+'</small></div>').join('')+(failed.length>8?'<small class="muted">و '+(failed.length-8)+' عمليات أخرى…</small>':'')+(retryable.length?'<button id="retryQueueBtn" class="soft" style="margin-top:10px">إعادة محاولة '+retryable.length+' عملية للجلسة الحالية</button>':'')+'</div>');
666:  }
667:  box.innerHTML=sections.length?'<div class="panel" style="border-color:#f0c7a4;background:#fffaf5"><b>حالة مزامنة العمليات</b>'+sections.join('')+'</div>':'';
668:  if(retryable.length){
669:   $('retryQueueBtn').onclick=async()=>{
670:    const current=await queueAll();
671:    const ids=new Set(retryable.map(x=>x.client_event_id));
672:    for(const x of current){
673:     if(ids.has(x.client_event_id)&&x.project_id===project?.id&&x.member_id===member?.id&&x.device_id===deviceId&&x.session_id===session?.id){
674:      await queuePut({...x,sync_error:null,failed_at:null});
675:     }
676:    }
677:    await syncQueue();await renderQueueIssues();
678:   };
679:  }
680: }
681: async function syncQueue(){
682:  if(!navigator.onLine||!session||!member||!project||session.status==='planned')return false;
683:  const sessionId=session.id,projectId=project.id,memberId=member.id,device=deviceId;
684:  const all=await queueAll();
685:  const deviceRows=all.filter(x=>x.project_id===projectId&&x.member_id===memberId&&x.device_id===device);
686:  const currentRows=deviceRows.filter(x=>x.session_id===sessionId);
687:  const pending=currentRows.filter(x=>!x.sync_error).sort((a,b)=>String(a.created_at||'').localeCompare(String(b.created_at||''))||Number(a.queue_order||0)-Number(b.queue_order||0)||String(a.client_event_id||'').localeCompare(String(b.client_event_id||'')));
688:  if(!pending.length){await queueCount();return true;}
689:  const {data:serverSession,error:sessionError}=await sb.from('count_sessions').select('status').eq('id',sessionId).eq('project_id',projectId).maybeSingle();
690:  if(sessionError||!serverSession){
691:   $('assignmentHint').textContent='تعذر التحقق من حالة الجلسة؛ أبقينا عمليات العد في الجهاز ولم نرسلها.';
692:   await queueCount();return false;
693:  }
694:  session.status=serverSession.status;
695:  if(session.status!=='active'){
696:   $('assignmentHint').textContent='توجد '+currentRows.length+' عمليات محفوظة محلياً لهذه الجلسة. الجلسة ليست نشطة؛ لم نرسل العمليات ولم نحذفها. اطلب من المشرف استئناف الجلسة أو معالجة الطابور قبل الاعتماد.';
697:   await queueCount();return false;
698:  }
699:  let synced=0;
700:  for(const x of pending){
701:   let rpcName,args;
702:   if(x.entry_kind==='correction'||x.correction_action){
703:    rpcName='count_record_correction_entry';
704:    args={p_session_id:x.session_id,p_product_id:x.product_id,p_location_id:x.location_id,p_target_quantity:x.correction_target_quantity===null||x.correction_target_quantity===undefined?null:Number(x.correction_target_quantity),p_correction_action:x.correction_action,p_client_event_id:x.client_event_id,p_device_id:x.device_id,p_input_quantity:x.correction_input_quantity===null||x.correction_input_quantity===undefined?null:Number(x.correction_input_quantity),p_input_unit:x.correction_input_unit||null};
705:   }else if(x.entry_kind==='pending_intake'){
706:    rpcName='count_submit_pending_intake';args=x.pending_intake_args||{};
707:   }else{
708:    rpcName=x.recount_task_id?'count_record_recount_entry':'count_record_entry';
709:    args=x.recount_task_id?{p_task_id:x.recount_task_id,p_quantity:x.quantity,p_unit:x.unit,p_client_event_id:x.client_event_id,p_scan_code:x.scan_code,p_device_id:x.device_id,p_note:x.note}:{p_session_id:x.session_id,p_product_id:x.product_id,p_location_id:x.location_id,p_quantity:x.quantity,p_unit:x.unit,p_client_event_id:x.client_event_id,p_scan_code:x.scan_code,p_device_id:x.device_id,p_note:x.note};
710:   }
711:   const {error}=await sb.rpc(rpcName,args);
712:   if(error){
713:    console.warn('count sync',error);
714:    const transient=!error.status||error.status===0||error.status===401||error.status>=500||/network|fetch|timeout/i.test(error.message||'');
715:    if(transient)break;
716:    await queuePut({...x,sync_error:friendlyErrorMessage(error),failed_at:new Date().toISOString()});
717:    continue;
718:   }
719:   await queueDelete(x.client_event_id);synced++;
720:  }
721:  await queueCount();
722:  if(synced){try{localStorage.setItem('countflow-last-successful-sync:'+projectId+':'+memberId+':'+device,String(Date.now()))}catch(_){}toast('تمت مزامنة '+synced+' عملية');await loadHistory();await loadRecountTasks();}
723:  return synced===pending.length;
724: }
725: let syncQueueInFlight=null;
726: const syncQueueCore=syncQueue;
727: syncQueue=async function(...args){
728:  if(syncQueueInFlight)return syncQueueInFlight;
729:  setCounterBusy('sync',true);
730:  const running=(async()=>syncQueueCore(...args))();
731:  syncQueueInFlight=running;
732:  try{return await running}
733:  finally{
734:   if(syncQueueInFlight===running)syncQueueInFlight=null;
735:   setCounterBusy('sync',false);
736:  }
737: };
738: 
739: async function touchPresence(state){
740:  if(!member||!project||!session||!['active','paused'].includes(session.status)||member.status!=='active'){deviceReady=false;clearCounterExpectedBalance();$('saveBtn').disabled=true;return false}
741:  const approvalKey='countflow-device-approved:'+project.id+':'+member.id+':'+deviceId;
742:  if(!navigator.onLine){
743:   clearCounterExpectedBalance();
744:   deviceReady=localStorage.getItem(approvalKey)==='1'&&session?.status==='active'&&member?.status==='active';
745:   $('saveBtn').disabled=!deviceReady||localPaused;
746:   return deviceReady;
747:  }
748:  const {data:memberState,error:memberCheckError}=await sb.from('count_members').select('status').eq('id',member.id).maybeSingle();
749:  if(!memberCheckError&&(!memberState||memberState.status!=='active')){
750:   deviceReady=false;clearCounterExpectedBalance();localStorage.removeItem(approvalKey);member.status=memberState?.status||'removed';
751:   $('saveBtn').disabled=true;$('assignmentHint').textContent='تم إيقاف عضويتك أو سحبها بواسطة المشرف. تواصل معه لاستعادة صلاحية العد.';
752:   return false;
753:  }
754:  if(!session){deviceReady=false;clearCounterExpectedBalance();$('saveBtn').disabled=true;return false}
755:  const {data:presence,error}=await sb.rpc('count_touch_presence',{
756:   p_session_id:session.id,p_device_id:deviceId,p_device_label:(navigator.userAgent||'جهاز ويب').slice(0,120),
757:   p_platform:(navigator.platform||'web').slice(0,60),p_app_version:'countflow-counter-1.0',
758:   p_state:state||(document.hidden?'idle':'online'),p_location_id:$('location')?.value||null
759:  });
760:  if(error){
761:   deviceReady=false;clearCounterExpectedBalance();console.warn('presence heartbeat',error.message);localStorage.removeItem(approvalKey);
762:   $('saveBtn').disabled=true;$('assignmentHint').textContent='تعذر التحقق من اعتماد الجهاز حالياً. تحقق من الاتصال وحاول مرة أخرى.';
763:   return false;
764:  }
765:  if(!presence?.ok){
766:   deviceReady=false;clearCounterExpectedBalance();localStorage.removeItem(approvalKey);$('saveBtn').disabled=true;
767:   $('assignmentHint').textContent=presence?.device_status==='pending'?'هذا جهاز جديد وينتظر اعتماد المشرف قبل السماح بالعد.':'هذا الجهاز مبطل؛ اطلب من المشرف إعادة تفعيله.';
768:   return false;
769:  }
770:  deviceReady=true;localStorage.setItem(approvalKey,'1');
771:  if(presence.session_status)session.status=presence.session_status;
772:  if(session.status!=='active')clearCounterExpectedBalance();
773:  updateCounterSaveState();
774:  $('sessionStatus').textContent=session.status==='active'?'جلسة نشطة':session.status==='paused'?'الجلسة متوقفة مؤقتاً':session.status==='review'?'قيد المراجعة':'غير نشطة';
775:  $('saveBtn').disabled=session.status!=='active'||member.status!=='active'||!deviceReady||localPaused;
776:  return true;
777: }
778: const touchPresenceCore=touchPresence;
779: touchPresence=async function(...args){
780:  try{return await touchPresenceCore(...args)}
781:  finally{renderCounterStatus()}
782: };
783: 
784: function counterSessionStatusLabel(status){return ({planned:'مجدولة',active:'نشطة',paused:'متوقفة مؤقتاً',review:'قيد المراجعة'})[status]||'غير نشطة'}
785: function paintCounterTab(tab){
786:  if(!['today','count','history','completed','account'].includes(tab))return;
787:  const isToday=tab==='today';
788:  $('todayView').classList.toggle('hidden',!isToday);
789:  $('counterWorkbench').classList.toggle('hidden',isToday);
790:  for(const name of ['count','history','completed','account']){
791:   const panel=$('tab-'+name);
792:   if(panel)panel.classList.toggle('hidden',name!==tab);
793:  }
794:  document.querySelectorAll('#counterBottomNav button[data-tab]').forEach(button=>{
795:   const active=button.dataset.tab===tab;
796:   button.classList.toggle('active',active);
797:   if(active)button.setAttribute('aria-current','page');else button.removeAttribute('aria-current');
798:  });
799:  if($('recountTasksDisclosure'))$('recountTasksDisclosure').classList.toggle('hidden',tab!=='count');
800:  renderCounterStatus();
801: }
802: async function openCounterTab(tab){
803:  if(!['today','count','history','completed','account'].includes(tab))return;
804:  if(tab==='today'){await returnToToday();return}
805:  if(tab!=='count'&&(stream||cameraStarting))cameraStop('تم إيقاف الكاميرا عند مغادرة تبويب الجرد.');
806:  paintCounterTab(tab);updateCounterSaveState();
807:  try{if(tab==='history')await loadMyLog(true);if(tab==='completed')await loadCompletedOperations();if(tab==='account')renderCounterAccount()}
808:  catch(error){console.error('[CountFlow Counter] tab load failed',error);toast('تعذر تحميل محتوى التبويب. تحقق من الاتصال ثم أعد المحاولة.',true)}
809: }
810: function showApp(){
811:  $('login').classList.add('hidden');$('workspace').classList.remove('hidden');
812:  $('counterBottomNav').classList.remove('hidden');$('appHeader').classList.add('hidden');
813:  $('userLabel').textContent=member?.display_name||'مندوب الجرد';$('projectName').textContent='CountFlow';
814:  paintCounterTab('today');
815:  $('projectSwitch').classList.toggle('hidden',availableMemberships.length<2);$('projectSwitchLabel').classList.toggle('hidden',availableMemberships.length<2);
816:  updateCounterSaveState();renderCounterStatus();
817: }
818: 
819: function counterTimeZone(value){
820:  const zone=String(value||'Africa/Cairo').trim()||'Africa/Cairo';
821:  try{new Intl.DateTimeFormat('en-US',{timeZone:zone}).format(new Date());return zone}
822:  catch(_){return 'Africa/Cairo'}
823: }
824: function counterDateKeyInZone(value,timeZone){
825:  const date=value instanceof Date?value:new Date(value);
826:  if(Number.isNaN(date.getTime()))return null;
827:  const parts=new Intl.DateTimeFormat('en-US',{timeZone:counterTimeZone(timeZone),year:'numeric',month:'2-digit',day:'2-digit'}).formatToParts(date);
828:  const part=name=>parts.find(item=>item.type===name)?.value||'';
829:  const year=part('year'),month=part('month'),day=part('day');
830:  return year&&month&&day?year+'-'+month+'-'+day:null;
831: }
832: function counterScheduleLabel(item){
833:  if(!item?.planned_start_at)return 'موعد غير محدد';
834:  const zone=counterTimeZone(item.schedule_timezone),options={timeZone:zone,day:'numeric',month:'short',hour:'2-digit',minute:'2-digit'};
835:  const start=new Date(item.planned_start_at);
836:  if(Number.isNaN(start.getTime()))return 'موعد غير محدد';
837:  const formatter=new Intl.DateTimeFormat('ar-EG',options),startLabel=formatter.format(start);
838:  if(!item.planned_end_at)return startLabel;
839:  const end=new Date(item.planned_end_at);
840:  return Number.isNaN(end.getTime())?startLabel:startLabel+' – '+formatter.format(end);
841: }
842: function counterOperationTypeLabel(value){
843:  const labels={full_inventory:'جرد شامل',cycle_count:'جرد دوري',spot_check:'جرد جزئي',recount:'إعادة جرد',stock_check:'مراجعة مخزون'};
844:  return labels[String(value||'').toLowerCase()]||'عملية جرد';
845: }
846: function renderTodaySection(title,items,kind){
847:  if(!items.length)return '';
848:  const cards=items.map(item=>{
849:   const status=item.status||'planned',planned=status==='planned',paused=status==='paused',review=status==='review';
850:   const statusClass=planned?'is-planned':paused?'is-paused':review?'is-review':'';
851:   const action=planned?'بانتظار بدء المشرف':paused?'فتح العملية المتوقفة':review?'عرض نتائج العملية':'فتح مساحة الجرد';
852:   const actionClass=planned?'is-locked':'is-ready';
853:   const meta=[counterScheduleLabel(item),item.operation_code?('كود '+item.operation_code):'',counterOperationTypeLabel(item.operation_type)].filter(Boolean);
854:   return '<article class="today-card '+(kind==='ongoing'?'is-ongoing':'')+(planned?' is-planned':'')+'" data-session-id="'+esc(item.id)+'">'+
855:    '<div class="today-card-top"><span class="today-card-status '+statusClass+'">'+esc(counterSessionStatusLabel(status))+'</span><span class="muted" style="font-size:10px">عملية مستقلة</span></div>'+
856:    '<h3>'+esc(item.name||'عملية جرد')+'</h3>'+
857:    '<div class="today-card-meta">'+meta.map(value=>'<span>'+esc(value)+'</span>').join('')+'</div>'+
858:    '<button type="button" class="today-card-action '+actionClass+'" data-open-session="'+esc(item.id)+'" '+(planned?'disabled aria-disabled="true"':'')+'>'+action+'</button>'+
859:   '</article>';
860:  }).join('');
861:  return '<section class="today-section" data-today-section="'+kind+'"><div class="today-section-head"><h2>'+title+'</h2><span>'+items.length.toLocaleString('ar-EG')+' عملية</span></div><div class="today-cards">'+cards+'</div></section>';
862: }
863: function renderTodayView(message){
864:  const sections=$('todaySections'),empty=$('todayEmpty');if(!sections||!empty)return;
865:  const now=new Date(),buckets={today:[],ongoing:[],unscheduled:[]};
866:  for(const item of assignedSessions||[]){
867:   const status=String(item.status||'').toLowerCase(),scheduled=!!item.planned_start_at,zone=counterTimeZone(item.schedule_timezone);
868:   const startKey=scheduled?counterDateKeyInZone(item.planned_start_at,zone):null,todayKey=counterDateKeyInZone(now,zone);
869:   if(status==='planned'){
870:    if(!scheduled)buckets.unscheduled.push(item);
871:    else if(startKey===todayKey)buckets.today.push(item);
872:    continue;
873:   }
874:   if(['active','paused','review'].includes(status)){
875:    if(!scheduled||!startKey||startKey<todayKey)buckets.ongoing.push(item);
876:    else buckets.today.push(item);
877:   }
878:  }
879:  const order=(a,b)=>{
880:   const priority={active:0,planned:1,paused:2,review:3};
881:   return (priority[a.status]??9)-(priority[b.status]??9)||
882:    String(a.planned_start_at||'9999').localeCompare(String(b.planned_start_at||'9999'))||
883:    String(a.id||'').localeCompare(String(b.id||''));
884:  };
885:  Object.values(buckets).forEach(rows=>rows.sort(order));
886:  $('todayCount').textContent=String(buckets.today.length);
887:  $('ongoingCount').textContent=String(buckets.ongoing.length);
888:  $('plannedCount').textContent=String(buckets.today.filter(item=>item.status==='planned').length+buckets.unscheduled.length);
889:  sections.innerHTML=[
890:   renderTodaySection('عمليات اليوم',buckets.today,'today'),
891:   renderTodaySection('عمليات مستمرة من أيام سابقة',buckets.ongoing,'ongoing'),
892:   renderTodaySection('عمليات بموعد غير محدد',buckets.unscheduled,'unscheduled')
893:  ].filter(Boolean).join('');
894:  const visibleCount=buckets.today.length+buckets.ongoing.length+buckets.unscheduled.length;
895:  empty.classList.toggle('hidden',visibleCount>0);
896:  if(!visibleCount){
897:   const hasAssigned=(assignedSessions||[]).length>0;
898:   empty.querySelector('strong').textContent=hasAssigned?'لا توجد عملية مسندة تبدأ اليوم':'لا توجد عمليات جرد مسندة إليك حالياً';
899:   // The empty-state heading is sufficient; no secondary coaching paragraph is rendered.
900:  }
```

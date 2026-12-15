# Lines 2491-2739 (Total 249)
2491:   const generateControls=canApprove&&run?.status==='computed'&&session.status!=='completed'
2492:    ?'<div class="fields">'+(canManageTeam?'<div class="field"><label>إسناد المهام الجديدة إلى (اختياري)</label><select id="workflowGenerateAssignee"><option value="">تركها دون إسناد</option>'+activeCounters.map(member=>'<option value="'+member.id+'">'+esc(member.display_name)+'</option>').join('')+'</select></div>':'')+'<div class="field"><label>أقل نسبة فرق لإعادة العد (%)</label><input id="workflowMinVariance" type="number" min="0" step="0.01" value="0"></div></div>':'';
2493:   const writeScopes=[];
2494:   if(canManageOperation)writeScopes.push('إدارة العملية');
2495:   if(canManageTeam)writeScopes.push('إدارة الفريق');
2496:   if(canApprove)writeScopes.push('اعتماد المطابقة وإعادة العد');
2497:   if(canManageAlerts)writeScopes.push('إدارة التنبيهات');
2498:   if(canManageDevices)writeScopes.push('إدارة الأجهزة');
2499:   const hasAnyWrite=writeScopes.length>0;
2500:   const workflowHeading=hasAnyWrite?'إدارة دورة الجلسة':'مراقبة دورة الجلسة';
2501:   const workflowPermission=hasAnyWrite?'الصلاحيات المتاحة: '+writeScopes.join(' · ')+'.':'وضع القراءة فقط · لا توجد صلاحيات كتابة ممنوحة لهذا المستخدم في هذه المهمة.';
2502:   const deviceBarrierNote=canManageDevices?'تجاوز جهاز لا يستجيب يتطلب سبباً موثقاً وقد يؤدي إلى فقد عمليات لم تصل بعد.':'يجب إقرار طوابير جميع أجهزة العد قبل اعتماد التسوية وإغلاق الجلسة.';
2503:   $('sessionWorkflowContent').innerHTML='<div class="headrow"><div><h3>'+workflowHeading+': '+esc(session.name)+'</h3><p class="hint">'+workflowPermission+' · حالة الجلسة '+statusPill(session.status)+'</p></div><button type="button" class="soft" id="refreshSessionWorkflow">تحديث البيانات</button></div>'+runHtml+'<div class="actions">'+controls.join(' ')+'</div>'+generateControls+'<div class="divider"></div><div class="panel"><h3>مهام إعادة العد ('+(canReadTasks?openTasks.length:'—')+' مفتوحة)</h3>'+taskHtml+'</div><div class="panel"><h3>التنبيهات ('+(canReadAlerts?criticalAlerts.length:'—')+' حرجة مفتوحة / مُقَر بها)</h3>'+alertHtml+'</div><div class="panel"><h3>مزامنة أجهزة المندوبين قبل اعتماد التسوية والإغلاق</h3><p class="hint">لا تُعتمد التسوية ولا تُغلق الجلسة حتى يؤكد كل جهاز إتمام مزامنة عملياته بعد آخر تحديث للجلسة. '+deviceBarrierNote+'</p>'+deviceHtml+'</div>';
2504:   $('refreshSessionWorkflow').onclick=()=>loadSessionWorkflow(session.id).catch(error=>fail('تعذر تحديث دورة الجلسة',error));
2505:   $('sessionWorkflowContent').querySelectorAll('[data-session-action]').forEach(button=>button.onclick=()=>runSessionAction(button.dataset.sessionId,button.dataset.sessionAction).catch(error=>fail('تعذر تنفيذ الإجراء',error)));
2506:   $('sessionWorkflowContent').querySelectorAll('[data-task-assign]').forEach(button=>button.onclick=()=>assignRecountTask(button.dataset.taskAssign).catch(error=>fail('تعذر إسناد إعادة العد',error)));
2507:   $('sessionWorkflowContent').querySelectorAll('[data-task-review]').forEach(button=>button.onclick=()=>reviewRecountTask(button.dataset.taskReview,button.dataset.decision).catch(error=>fail('تعذر مراجعة إعادة العد',error)));
2508:   $('sessionWorkflowContent').querySelectorAll('[data-alert-action]').forEach(button=>button.onclick=()=>setAlertStatus(button.dataset.alertAction,button.dataset.target).catch(error=>fail('تعذر تحديث التنبيه',error)));
2509:   $('sessionWorkflowContent').querySelectorAll('[data-device-waive]').forEach(button=>button.onclick=()=>waiveDeviceQueue(session.id,button.dataset.deviceWaive,button.dataset.deviceId).catch(error=>fail('تعذر تسجيل تجاوز طابور الجهاز',error)));
2510:  }
2511:  async function runSessionAction(sessionId,action){
2512:   const s=state.sessions.find(x=>x.id===sessionId);if(!s)return notify('جلسة الجرد غير موجودة.',true);
2513:   if(action==='view')return loadSessionWorkflow(sessionId);
2514:   if(!canManageSessionAction(s.project_id,action))return notify('لا تملك الصلاحية اللازمة لتنفيذ هذا الإجراء.',true);
2515:   if(action==='start'||action==='pause'||action==='resume'||action==='complete'){
2516:    const target={start:'active',pause:'paused',resume:'active',complete:'completed'}[action];
2517:    const messages={start:'بدء الجرد سيفتح التسجيل للمندوبين المصرح لهم. متابعة؟',pause:'إيقاف الجلسة سيمنع تسجيل العد الجديد مؤقتاً ويطلب تأكيد طوابير الأجهزة. متابعة؟',resume:'استئناف الجلسة سيفتح التسجيل مجدداً ويزيد إصدار حاجز المزامنة. متابعة؟',complete:'الإغلاق نهائي ويمنع إدخال أي عد جديد. لا يمكن التراجع عنه من التطبيق. هل تأكدت من التسوية وأجهزة المندوبين؟'};
2518:    if(!await confirmAction(messages[action],{title:'تأكيد تغيير حالة الجلسة',confirmText:'متابعة'}))return;
2519:    const {data,error}=await db.rpc('count_transition_session',{p_session_id:sessionId,p_target_status:target});
2520:    if(error)throw error;
2521:    notify('تم تحديث حالة الجلسة إلى '+statusName(target)+'.');
2522:   }else if(action==='reconcile'){
2523:    if(!await confirmAction('سيتم إنشاء جولة تسوية جديدة من بيانات العد الحالية دون ترحيل مخزون أو قيود محاسبية. متابعة؟',{title:'تأكيد احتساب التسوية',confirmText:'احتساب التسوية'}))return;
2524:    const {data,error}=await db.rpc('count_reconcile_session',{p_session_id:sessionId});
2525:    if(error)throw error;
2526:    notify('اكتمل احتساب جولة التسوية: '+data);
2527:   }else if(action==='approve'){
2528:    const w=state.workflowData;if(!w?.run)return notify('لا توجد جولة تسوية للاعتماد.',true);
2529:    if(!await confirmAction('سيتم اعتماد آخر تسوية وتجميد العد. يشترط اكتمال المواقع ومراجعة مهام إعادة العد والتنبيهات وإقرار طوابير الأجهزة. متابعة؟',{title:'اعتماد التسوية وتجميد العد',confirmText:'اعتماد التسوية'}))return;
2530:    const {data,error}=await db.rpc('count_approve_reconciliation',{p_run_id:w.run.id});
2531:    if(error)throw error;
2532:    notify('تم اعتماد التسوية والدخول إلى مرحلة المراجعة النهائية.');
2533:   }else if(action==='generate-recounts'){
2534:    const w=state.workflowData;if(!w?.run||w.run.status!=='computed')return notify('يجب أن تكون أحدث تسوية محسوبة وغير معتمدة.',true);
2535:    const selected=$('workflowGenerateAssignee')?.value||null;
2536:    const threshold=Number($('workflowMinVariance')?.value||0);
2537:    if(!Number.isFinite(threshold)||threshold<0)return notify('أدخل نسبة فرق صحيحة.',true);
2538:    if(!await confirmAction('إنشاء مهام إعادة العد للصفوف ذات الفروقات أو غير المعدودة؟',{title:'إنشاء مهام إعادة العد',confirmText:'إنشاء المهام'}))return;
2539:    const {data,error}=await db.rpc('count_generate_recount_tasks',{p_run_id:w.run.id,p_assigned_member_id:selected,p_min_variance_percent:threshold});
2540:    if(error)throw error;
2541:    notify('تم إنشاء مهام إعادة العد: '+Number(data?.created_tasks||0));
2542:   }
2543:   await loadProjectData();
2544:   await loadGlobalOperations();
2545:   if(state.allSessions.some(x=>x.id===sessionId))await selectOperation(sessionId);
2546:  }
2547:  async function assignRecountTask(taskId){
2548:   if(!hasProjectPermission(state.workflowData?.session?.project_id,'team.manage'))return notify('لا تملك صلاحية إسناد مهام إعادة العد.',true);
2549:   const select=$('workflowTaskAssignee-'+taskId),memberId=select?.value;
2550:   if(!memberId)return notify('اختر مندوباً نشطاً لإسناد إعادة العد.',true);
2551:   const {error}=await db.rpc('count_assign_recount_task',{p_task_id:taskId,p_member_id:memberId});
2552:   if(error)throw error;
2553:   notify('تم إسناد مهمة إعادة العد إلى المندوب المحدد.');
2554:   await loadSessionWorkflow(state.workflowSessionId);
2555:  }
2556:  async function reviewRecountTask(taskId,decision){
2557:   if(!hasProjectPermission(state.workflowData?.session?.project_id,'reconciliation.approve'))return notify('لا تملك صلاحية مراجعة مهام إعادة العد.',true);
2558:   const notes=await promptReason('اكتب سبب قرار مراجعة إعادة العد (10 أحرف على الأقل):',{title:'سبب قرار مراجعة إعادة العد'});
2559:   if(notes===null)return;
2560:   if(notes.trim().length<10)return notify('سبب المراجعة يجب ألا يقل عن 10 أحرف.',true);
2561:   const labels={accept:'قبول نتيجة إعادة العد',repeat:'طلب إعادة عد جديدة',cancel:'إلغاء مهمة إعادة العد'};
2562:   if(!await confirmAction('تأكيد '+labels[decision]+'؟',{title:'مراجعة إعادة العد',confirmText:'تأكيد القرار'}))return;
2563:   const {data,error}=await db.rpc('count_review_recount_task',{p_task_id:taskId,p_decision:decision,p_note:notes.trim()});
2564:   if(error)throw error;
2565:   notify('تم تحديث نتيجة مراجعة إعادة العد.');
2566:   await loadSessionWorkflow(state.workflowSessionId);
2567:  }
2568:  async function setAlertStatus(alertId,target){
2569:   if(!hasProjectPermission(state.workflowData?.session?.project_id,'alerts.manage'))return notify('لا تملك صلاحية تحديث التنبيهات.',true);
2570:   let note=null;
2571:   if(target==='resolved'){
2572:    note=await promptReason('اكتب سبب حل التنبيه (10 أحرف على الأقل):',{title:'سبب حل التنبيه'});
2573:    if(note===null)return;
2574:    if(note.trim().length<10)return notify('سبب الحل يجب ألا يقل عن 10 أحرف.',true);
2575:    if(!await confirmAction('هل تؤكد حل التنبيه؟',{title:'تأكيد حل التنبيه',confirmText:'حل التنبيه'}))return;
2576:   }
2577:   const {data,error}=await db.rpc('count_set_alert_status',{p_alert_id:alertId,p_target_status:target,p_note:note});
2578:   if(error)throw error;
2579:   notify(target==='resolved'?'تم حل التنبيه وتسجيل السبب.':'تم الإقرار بالاطلاع على التنبيه.');
2580:   await loadSessionWorkflow(state.workflowSessionId);
2581:  }
2582:  async function waiveDeviceQueue(sessionId,memberId,deviceId){
2583:   const session=state.sessions.find(item=>item.id===sessionId);
2584:   if(!session||!hasProjectPermission(session.project_id,'device.manage'))return notify('لا تملك صلاحية تجاوز مزامنة أجهزة الجرد.',true);
2585:   const reason=await promptReason('تجاوز طابور الجهاز قد يعني فقد عمليات عد لم تصل إلى الخادم. اكتب سبباً موثقاً (10 أحرف على الأقل):',{title:'سبب تجاوز طابور الجهاز'});
2586:   if(reason===null)return;
2587:   if(reason.trim().length<10)return notify('سبب التجاوز يجب ألا يقل عن 10 أحرف.',true);
2588:   if(!await confirmAction('تحذير: هذا لا يستعيد العمليات المحلية ولا يحذفها. إنه يسجل قرار المستخدم المخوّل بقبول خطر فقد عمليات لم تصل بعد. تأكيد؟',{title:'تجاوز حاجز مزامنة الجهاز',confirmText:'تسجيل التجاوز'}))return;
2589:   const {data,error}=await db.rpc('count_waive_device_queue',{p_session_id:sessionId,p_member_id:memberId,p_device_id:deviceId,p_reason:reason.trim()});
2590:   if(error)throw error;
2591:   notify('تم تسجيل التجاوز في سجل التدقيق مع إبقاء عدد وبصمة الطابور.');
2592:   await loadSessionWorkflow(sessionId);
2593:  }
2594:  async function loadGlobalRows(table,columns,projectIds,orderColumn){
2595:   const result=[];const chunkSize=80,pageSize=500;
2596:   for(let i=0;i<projectIds.length;i+=chunkSize){const ids=projectIds.slice(i,i+chunkSize);let offset=0;
2597:    while(true){const {data,error}=await db.from(table).select(columns).in('project_id',ids).order(orderColumn,{ascending:false}).range(offset,offset+pageSize-1);if(error)throw error;const page=data||[];result.push(...page);if(page.length<pageSize)break;offset+=pageSize;}
2598:   }
2599:   return result;
2600:  }
2601:  async function loadGlobalOperations(){
2602:   return withTableSkeletons([['memberTable',5,6],['operationsTable',6,9]],async()=>{
2603:    const ids=state.projects.map(p=>p.id);
2604:    const accountRequest=state.platformOwner
2605:     ?db.rpc('count_user_directory').then(r=>{if(r.error)throw r.error;return r.data||[];})
2606:     :Promise.resolve([]);
2607:    if(!ids.length){
2608:     state.allAccounts=await accountRequest;state.allMembers=[];state.allSessions=[];state.operationBranches=new Map();state.operationSites=new Map();state.operationManageProjects=new Set();state.assignmentCounts={};state.memberManageProjects=new Set();
2609:     applyPermissionVisibility();renderMembers();renderRoles();renderCustomRoles();renderGlobalOperations();
2610:     if(!state.projectRoleMode)await loadAdminOverview().catch(e=>console.warn('[CountFlow Admin] dashboard refresh failed',e));
2611:     return;
2612:    }
2613:    const [members,sessions,accounts]=await Promise.all([
2614:     (async()=>{const permittedIds=state.projectRoleMode?ids.filter(id=>{const a=state.projectModeAccess.get(id);return a?.teamRead||a?.teamManage;}):ids;if(!permittedIds.length)return [];const result=await db.rpc('count_project_member_directory_v2',{p_project_ids:permittedIds});if(result.error)throw result.error;return result.data||[];})(),
2615:     loadGlobalRows('count_sessions','id,project_id,name,status,supervisor_member_id,operation_type,operation_code,branch_location_id,site_location_id,planned_start_at,planned_end_at,schedule_timezone,priority,counting_mode,created_at,started_at,closed_at',ids,'created_at'),
2616:     accountRequest
2617:    ]);
2618:    state.allAccounts=accounts;state.allMembers=members;state.allSessions=sessions;state.assignmentCounts={};
2619:    const branchIds=[...new Set(sessions.map(x=>x.branch_location_id).filter(Boolean))];
2620:    const siteIds=[...new Set(sessions.map(x=>x.site_location_id).filter(Boolean))];
2621:    const permittedLocationProjects=Boolean(state.projectRoleMode)?new Set(ids.filter(id=>{const access=state.projectModeAccess.get(id);return Boolean(access&&(access.locationRead||access.locationManage));})):new Set(ids);
2622:    const permittedLocationIds=new Set(sessions.filter(x=>permittedLocationProjects.has(x.project_id)).flatMap(x=>[x.branch_location_id,x.site_location_id]).filter(Boolean));
2623:    const locationIds=[...new Set([...branchIds,...siteIds])].filter(id=>permittedLocationIds.has(id)),locationRows=[];
2624:    for(let i=0;i<locationIds.length;i+=100){
2625:     const {data,error}=await db.from('count_locations').select('id,project_id,parent_id,location_type,name,code').in('id',locationIds.slice(i,i+100));
2626:     if(error)throw error;locationRows.push(...(data||[]));
2627:    }
2628:    state.operationBranches=new Map(locationRows.filter(x=>branchIds.includes(x.id)).map(x=>[x.id,x]));
2629:    state.operationSites=new Map(locationRows.filter(x=>siteIds.includes(x.id)).map(x=>[x.id,x]));
2630:    state.memberManageProjects=new Set(state.projects.filter(project=>hasProjectPermission(project.id,'team.manage')).map(project=>project.id));
2631:    state.operationManageProjects=new Set(state.projects.filter(project=>hasProjectPermission(project.id,'operation.manage')).map(project=>project.id));
2632:    applyPermissionVisibility();applyProjectRoleNavigation();
2633:    const sessionIds=sessions.filter(x=>!state.projectRoleMode||state.projectModeAccess.get(x.project_id)?.teamRead||state.projectModeAccess.get(x.project_id)?.teamManage).map(x=>x.id);
2634:    for(let i=0;i<sessionIds.length;i+=80){
2635:     const chunk=sessionIds.slice(i,i+80);let offset=0;
2636:     while(true){
2637:      const {data,error}=await db.from('count_assignments').select('session_id,member_id,status').in('session_id',chunk).range(offset,offset+999);
2638:      if(error)throw error;const page=data||[];
2639:      for(const a of page){if(a.status==='done')continue;state.assignmentCounts[a.session_id]??=new Set();state.assignmentCounts[a.session_id].add(a.member_id);}
2640:      if(page.length<1000)break;offset+=1000;
2641:     }
2642:    }
2643:    for(const id of Object.keys(state.assignmentCounts))state.assignmentCounts[id]=state.assignmentCounts[id].size;
2644:    $('kMembers').textContent=members.filter(x=>x.status==='active').length;
2645:    $('kSessions').textContent=sessions.length;
2646:    renderMembers();renderRoles();renderCustomRoles();renderGlobalOperations();
2647:    if($('tab-teams')?.classList.contains('active'))await loadTeams().catch(e=>console.warn('[CountFlow Admin] team list refresh failed',e));
2648:    if(state.selectedSession&&$('operationDetail')&&!$('operationDetail').classList.contains('hidden')){
2649:     await Promise.all([loadOperationTeam(),loadOperationMetrics(),loadOperationRecentEntries()].map(p=>p.catch(e=>console.warn('[CountFlow Admin] operation detail refresh failed',e))));
2650:     if(!$('operationTeamKpiModal').classList.contains('hidden'))await loadOperationMemberKpis().catch(e=>console.warn('[CountFlow Admin] member KPI refresh failed',e));
2651:    }
2652:    if(!state.projectRoleMode)await loadAdminOverview().catch(e=>console.warn('[CountFlow Admin] dashboard query failed',e));
2653:   });
2654:  }
2655: 
2656:  async function loadAdminOverview(){
2657:   const requestToken=(state.overviewRequestToken||0)+1;state.overviewRequestToken=requestToken;
2658:   const projectIds=state.projects.map(p=>p.id).filter(Boolean);
2659:   if(!projectIds.length){
2660:    state.overviewRows=[];state.platformKpis={total_operations:0,operations_this_month:0,active_operations:0,completed_operations:0,active_teams:0,active_team_people:0,active_assigned_people:0};state.overviewLoadedAt=Date.now();state.overviewError=null;
2661:    renderAdminOverview();return;
2662:   }
2663:   try{
2664:    const [{data:kpiData,error:kpiError},{count:totalOperations,error:countError}]=await Promise.all([
2665:     db.rpc('count_admin_platform_kpis',{p_project_id:null}),
2666:     db.from('count_sessions').select('id',{count:'exact',head:true}).in('project_id',projectIds)
2667:    ]);
2668:    if(kpiError)throw kpiError;
2669:    if(countError)throw countError;
2670:    const platformKpis=Array.isArray(kpiData)?(kpiData[0]||{}):(kpiData||{});
2671:    platformKpis.total_operations=Number(totalOperations||0);
2672:    if(requestToken!==state.overviewRequestToken)return;
2673:    state.platformKpis=platformKpis;
2674:    const rows=[];let offset=0;const pageSize=500,maxRows=10000;
2675:    while(true){
2676:     const {data,error}=await db.from('count_operation_overview')
2677:      .select('project_id,project_name,project_code,project_status,session_id,operation_name,operation_code,operation_status,planned_start_at,planned_end_at,schedule_timezone,priority,counting_mode,active_products,entry_events,counted_products,counted_locations,active_counters,assigned_members,active_assignments,location_count,last_counted_at,operation_created_at,operation_type,active_teams,active_team_members')
2678:      .in('project_id',projectIds).order('planned_start_at',{ascending:false}).range(offset,offset+pageSize-1);
2679:     if(error)throw error;
2680:     const page=data||[];rows.push(...page);
2681:     if(rows.length>maxRows)throw new Error('تجاوز عدد العمليات حد القراءة الآمن 10,000 صف؛ لم تُعرض قراءة جزئية للمؤشرات. يلزم تحسين التجميع الخادمي قبل تجاوز هذا الحد.');
2682:     if(page.length<pageSize)break;
2683:     offset+=pageSize;
2684:    }
2685:    if(requestToken!==state.overviewRequestToken)return;
2686:    state.platformKpis=platformKpis;
2687:    state.overviewRows=rows;state.overviewLoadedAt=Date.now();state.overviewError=null;
2688:    renderAdminOverview();
2689:   }catch(error){
2690:    if(requestToken===state.overviewRequestToken){state.overviewError=String(error?.message||error||'تعذر تحميل المؤشرات');renderAdminOverview();}
2691:    throw error;
2692:   }
2693:  }
2694:  function renderAdminOverview(){
2695:   const statusNames={active:'قيد التنفيذ',planned:'مخططة',paused:'متوقفة مؤقتاً',review:'قيد المراجعة',completed:'مكتملة',cancelled:'ملغاة',other:'حالات أخرى'};
2696:   const statusColors={active:'#16a34a',planned:'#2563eb',paused:'#d97706',review:'#7c3aed',completed:'#0f766e',cancelled:'#dc2626',other:'#64748b'};
2697:   const projectFilter=$('overviewProjectFilter')?.value||'',statusFilter=$('overviewStatusFilter')?.value||'';
2698:   const from=$('overviewFrom')?.value||'',to=$('overviewTo')?.value||'';
2699:   const platformRows=state.overviewRows||[];
2700:   const rows=platformRows.filter(item=>{
2701:    const plannedDay=String(item.planned_start_at||'').slice(0,10);
2702:    return (!projectFilter||item.project_id===projectFilter)&&(!statusFilter||item.operation_status===statusFilter)&&(!from||(plannedDay&&plannedDay>=from))&&(!to||(plannedDay&&plannedDay<=to));
2703:   });
2704:   const number=value=>Number.isFinite(Number(value))?Number(value):0;
2705:   const fmt=value=>number(value).toLocaleString('ar-EG');
2706:   const percent=value=>value==null?'—':number(value).toFixed(1)+'%';
2707:   const sum=(list,key)=>list.reduce((total,item)=>total+number(item[key]),0);
2708:   const platformKpis=state.platformKpis||{};
2709:   const detailMetricsAvailable=!state.overviewError||platformRows.length>0;
2710:   const countedProductTotal=sum(platformRows,'counted_products');
2711:   const activeProductTotal=sum(platformRows,'active_products');
2712:   const countedLocationTotal=sum(platformRows,'counted_locations');
2713:   const totalLocationPositions=sum(platformRows,'location_count');
2714:   const productCoverage=activeProductTotal>0?Math.min(100,countedProductTotal/activeProductTotal*100):null;
2715:   const locationCoverage=totalLocationPositions>0?Math.min(100,countedLocationTotal/totalLocationPositions*100):null;
2716:   const totalEntries=sum(platformRows,'entry_events');
2717:   const activeOperations=number(platformKpis.active_operations);
2718:   const completedOperations=number(platformKpis.completed_operations);
2719:   const activeAssignments=sum(platformRows,'active_assignments');
2720:   $('overviewOperationsThisMonth').textContent=fmt(platformKpis.operations_this_month);
2721:   $('overviewActiveTeams').textContent=fmt(platformKpis.active_teams);
2722:   $('overviewActiveTeamPeople').textContent=fmt(platformKpis.active_team_people);
2723:   $('overviewAssignedPeople').textContent=fmt(platformKpis.active_assigned_people);
2724:   $('overviewTotalOperations').textContent=fmt(platformKpis.total_operations);
2725:   $('overviewActiveOperations').textContent=fmt(activeOperations);
2726:   $('overviewEntryEvents').textContent=detailMetricsAvailable?fmt(totalEntries):'—';
2727:   $('overviewCoverage').textContent=detailMetricsAvailable?percent(productCoverage):'—';
2728:   $('overviewCoverageCaption').textContent=!detailMetricsAvailable?'تعذر تحميل تفاصيل تغطية الأصناف.':activeProductTotal>0?fmt(countedProductTotal)+' من '+fmt(activeProductTotal)+' صنفاً عبر جميع العمليات ضمن نطاقك':'لا توجد قائمة أصناف نشطة تسمح بحساب التغطية';
2729:   $('overviewCompletedTotal').textContent=fmt(completedOperations);
2730:   $('overviewAssignmentsTotal').textContent=detailMetricsAvailable?fmt(activeAssignments):'—';
2731:   $('overviewLocationCoverage').textContent=detailMetricsAvailable?percent(locationCoverage):'—';
2732:   const lastActivity=platformRows.map(x=>x.last_counted_at).filter(Boolean).sort((a,b)=>new Date(b)-new Date(a))[0]||null;
2733:   $('overviewLastActivity').textContent=lastActivity?new Date(lastActivity).toLocaleTimeString('ar-EG',{hour:'2-digit',minute:'2-digit'}):'—';
2734:   $('overviewLastActivity').title=lastActivity?new Date(lastActivity).toLocaleString('ar-EG'):'لا يوجد نشاط عدّ مسجل';
2735:   $('overviewLastUpdated').textContent=state.overviewLoadedAt?'آخر تحديث: '+new Date(state.overviewLoadedAt).toLocaleString('ar-EG'):'لم يتم تحديث المؤشرات بعد';
2736: 
2737:   const statusOrder=['active','planned','paused','review','completed','cancelled'];
2738:   const statusCounts=statusOrder.map(key=>({key,label:statusNames[key],count:rows.filter(x=>x.operation_status===key).length})).filter(x=>x.count>0);
2739:   const knownCount=statusCounts.reduce((total,item)=>total+item.count,0);
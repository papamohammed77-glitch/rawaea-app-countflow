# Operation workflow, reconciliation, recount and alert actions

**Source:** `countflow-admin.html` — lines 2671–2837.

```javascript
002671 |  function renderSessionWorkflow(){
002672 |   const workflow=state.workflowData;
002673 |   if(!workflow||!state.sessions.some(item=>item.id===workflow.session.id)){$('sessionWorkflowPanel').classList.add('hidden');return;}
002674 |   $('sessionWorkflowPanel').classList.remove('hidden');
002675 |   const {session,run,tasks,alerts,presence,devices,permissions}=workflow;
002676 |   const canManageOperation=hasProjectPermission(session.project_id,'operation.manage');
002677 |   const canManageTeam=hasProjectPermission(session.project_id,'team.manage');
002678 |   const canApprove=hasProjectPermission(session.project_id,'reconciliation.approve');
002679 |   const canManageAlerts=hasProjectPermission(session.project_id,'alerts.manage');
002680 |   const canManageDevices=hasProjectPermission(session.project_id,'device.manage');
002681 |   const canReadReconciliation=permissions?.canReadReconciliation===true;
002682 |   const canReadTasks=permissions?.canReadTasks===true;
002683 |   const canReadAlerts=permissions?.canReadAlerts===true;
002684 |   const canReadDevices=permissions?.canReadDevices===true;
002685 |   const activeCounters=state.members.filter(member=>memberCanCount(member));
002686 |   const openTasks=tasks.filter(task=>!['reviewed','cancelled'].includes(task.status));
002687 |   const criticalAlerts=alerts.filter(alert=>alert.severity==='critical'&&['open','acknowledged'].includes(alert.status));
002688 |   const deviceMap=new Map(devices.map(device=>[device.member_id+'|'+device.device_id,device]));
002689 |   const runHtml=!canReadReconciliation?'<div class="empty">لا تتضمن صلاحيات هذا المستخدم عرض بيانات التسوية.</div>':run
002690 |    ?'<div class="grid"><div class="stat"><small>جولة التسوية</small><b>#'+Number(run.run_number)+'</b><small>'+statusPill(run.status)+'</small></div><div class="stat"><small>مواقع دفترية</small><b>'+Number(run.expected_rows||0).toLocaleString('en-US')+'</b></div><div class="stat"><small>معدود</small><b>'+Number(run.counted_rows||0).toLocaleString('en-US')+'</b></div><div class="stat"><small>فروقات / غير معدود</small><b>'+Number(run.variance_rows||0)+' / '+Number(run.uncounted_rows||0)+'</b></div></div><p class="hint">أُنشئت '+date(run.created_at)+' · آخر احتساب '+date(run.computed_at)+' · الاعتماد '+date(run.approved_at)+'</p>'
002691 |    :'<div class="empty">لم تُحتسب تسوية لهذه الجلسة بعد.</div>';
002692 |   const controls=[];
002693 |   if(canManageOperation){
002694 |    if(session.status==='planned')controls.push('<button type="button" class="primary" data-session-action="start" data-session-id="'+session.id+'">بدء الجرد</button>');
002695 |    if(session.status==='active')controls.push('<button type="button" class="soft" data-session-action="pause" data-session-id="'+session.id+'">إيقاف الجلسة مؤقتاً</button>');
002696 |    else if(session.status==='paused')controls.push('<button type="button" class="soft" data-session-action="resume" data-session-id="'+session.id+'">استئناف الجلسة</button>');
002697 |    if(session.status==='active'||session.status==='paused')controls.push('<button type="button" class="soft" data-session-action="reconcile" data-session-id="'+session.id+'">احتساب جولة تسوية</button>');
002698 |    if(session.status==='review'&&run?.status==='approved')controls.push('<button type="button" class="danger" data-session-action="complete" data-session-id="'+session.id+'">إغلاق الجلسة نهائياً</button>');
002699 |   }
002700 |   if(canApprove&&run?.status==='computed'&&session.status!=='completed')controls.push('<button type="button" class="soft" data-session-action="generate-recounts" data-session-id="'+session.id+'">إنشاء مهام إعادة العد للفروقات</button>');
002701 |   if(canApprove&&run?.status==='computed'&&session.status==='paused')controls.push('<button type="button" class="primary" data-session-action="approve" data-session-id="'+session.id+'">اعتماد التسوية وتجميد العد</button>');
002702 |   else if(canApprove&&run?.status==='computed'&&session.status==='active')controls.push('<span class="hint">يجب إيقاف الجلسة مؤقتاً وإتمام إقرار طوابير الأجهزة قبل اعتماد التسوية.</span>');
002703 |   const taskHtml=!canReadTasks?'<div class="empty">لا تتضمن صلاحيات هذا المستخدم عرض مهام إعادة العد.</div>':tasks.length?'<div class="tablewrap"><table><thead><tr><th>الصنف / الموقع</th><th>الحالة</th><th>السبب</th><th>المندوب</th><th>الأعداد</th><th>الإجراء</th></tr></thead><tbody>'+tasks.map(task=>{
002704 |    const assignOptions=canManageTeam?'<select id="workflowTaskAssignee-'+task.id+'"><option value="">اختر مندوباً</option>'+activeCounters.map(member=>'<option value="'+member.id+'" '+(member.id===task.assigned_member_id?'selected':'')+'>'+esc(member.display_name)+'</option>').join('')+'</select>':'';
002705 |    let action='';
002706 |    if(['pending','assigned','escalated'].includes(task.status)&&canManageTeam)action=assignOptions+' <button type="button" class="soft" data-task-assign="'+task.id+'">إسناد / تغيير المندوب</button>';
002707 |    else if(task.status==='completed'&&canApprove)action='<button type="button" class="soft" data-task-review="'+task.id+'" data-decision="accept">قبول</button> <button type="button" class="soft" data-task-review="'+task.id+'" data-decision="repeat">إعادة</button> <button type="button" class="danger" data-task-review="'+task.id+'" data-decision="cancel">إلغاء</button>';
002708 |    else action='<span class="hint">'+((canManageTeam||canApprove)?'لا يوجد إجراء متاح لهذه الحالة':'عرض فقط')+'</span>';
002709 |    const product=state.products.find(item=>item.id===task.product_id);
002710 |    const location=state.locations.find(item=>item.id===task.location_id);
002711 |    return '<tr><td>'+esc(product?.name||product?.sku||'صنف')+'<span class="sub">'+esc((location?.code||'')+' · '+(location?.name||'موقع غير معروف'))+'</span></td><td>'+statusPill(task.status)+'</td><td>'+esc(task.reason)+'</td><td>'+esc(workflowMemberName(task.assigned_member_id))+'</td><td>'+esc(task.first_count_quantity??'—')+' / '+esc(task.second_count_quantity??'—')+'</td><td><div class="actions">'+action+'</div></td></tr>';
002712 |   }).join('')+'</tbody></table></div>':'<div class="empty">لا توجد مهام إعادة عد بعد.</div>';
002713 |   const alertHtml=!canReadAlerts?'<div class="empty">لا تتضمن صلاحيات هذا المستخدم عرض التنبيهات.</div>':alerts.length?'<div class="tablewrap"><table><thead><tr><th>التنبيه</th><th>الخطورة</th><th>الحالة</th><th>التوقيت</th><th>الإجراء</th></tr></thead><tbody>'+alerts.map(alert=>{
002714 |    let action='';
002715 |    if(alert.status==='open'&&canManageAlerts)action='<button type="button" class="soft" data-alert-action="'+alert.id+'" data-target="acknowledged">إقرار بالاطلاع</button> ';
002716 |    if(['open','acknowledged'].includes(alert.status)&&canManageAlerts)action+='<button type="button" class="danger" data-alert-action="'+alert.id+'" data-target="resolved">حل التنبيه</button>';
002717 |    if(!action)action='<span class="hint">'+(canManageAlerts?'لا يوجد إجراء':'عرض فقط')+'</span>';
002718 |    return '<tr><td>'+esc(alert.title)+'<span class="sub">'+esc(alertTypeLabel(alert.alert_type))+' · '+esc(alertDetailsSummary(alert))+'</span></td><td>'+statusPill(alert.severity)+'</td><td>'+statusPill(alert.status)+'</td><td>'+date(alert.created_at)+'</td><td>'+action+'</td></tr>';
002719 |   }).join('')+'</tbody></table></div>':'<div class="empty">لا توجد تنبيهات مسجلة.</div>';
002720 |   const deviceHtml=!canReadDevices?'<div class="empty">لا تتضمن صلاحيات هذا المستخدم عرض حالة الأجهزة.</div>':presence.length?'<div class="tablewrap"><table><thead><tr><th>المندوب / الجهاز</th><th>الحضور</th><th>عمليات لم تتم مزامنتها</th><th>حالة المزامنة</th><th>قرار المعالجة</th></tr></thead><tbody>'+presence.map(person=>{
002721 |    const device=deviceMap.get(person.member_id+'|'+person.device_id)||{};
002722 |    const ack=Number(person.pending_queue_count)===0&&Number(person.acknowledged_lifecycle_version)===Number(session.sync_barrier_version);
002723 |    const waived=person.queue_resolution==='waived';
002724 |    const stateLabel=waived?'تجاوز موثق':ack?'مؤكد وخالٍ':'ينتظر المزامنة / التأكيد';
002725 |    const action=canManageDevices&&!ack&&!waived?'<button type="button" class="danger" data-device-waive="'+person.member_id+'" data-device-id="'+esc(person.device_id)+'">تجاوز موثق (قد تفقد عمليات)</button>':'';
002726 |    return '<tr><td>'+esc(workflowMemberName(person.member_id))+'<span class="sub">'+esc(device.device_label||'جهاز المندوب')+' · '+esc(devicePlatformLabel(device.platform))+' · '+esc(statusName(device.status))+'</span></td><td>'+esc(statusName(person.presence_state))+'<span class="sub">'+date(person.last_seen_at)+'</span></td><td>'+Number(person.pending_queue_count||0)+' عملية<span class="sub">آخر تحديث '+date(person.queue_reported_at)+'</span></td><td>'+statusPill(stateLabel)+'</td><td>'+action+(waived?'<small class="sub">'+esc(person.queue_resolution_reason||'')+'</small>':'')+'</td></tr>';
002727 |   }).join('')+'</tbody></table></div>':'<div class="empty">لا توجد أجهزة أبلغت عن حضور لهذه الجلسة. أي جهاز شارك في عمليات العد يجب أن يقر بطابوره قبل الإغلاق.</div>';
002728 |   const generateControls=canApprove&&run?.status==='computed'&&session.status!=='completed'
002729 |    ?'<div class="fields">'+(canManageTeam?'<div class="field"><label>إسناد المهام الجديدة إلى (اختياري)</label><select id="workflowGenerateAssignee"><option value="">تركها دون إسناد</option>'+activeCounters.map(member=>'<option value="'+member.id+'">'+esc(member.display_name)+'</option>').join('')+'</select></div>':'')+'<div class="field"><label>أقل نسبة فرق لإعادة العد (%)</label><input id="workflowMinVariance" type="number" min="0" step="0.01" value="0"></div></div>':'';
002730 |   const writeScopes=[];
002731 |   if(canManageOperation)writeScopes.push('إدارة العملية');
002732 |   if(canManageTeam)writeScopes.push('إدارة الفريق');
002733 |   if(canApprove)writeScopes.push('اعتماد المطابقة وإعادة العد');
002734 |   if(canManageAlerts)writeScopes.push('إدارة التنبيهات');
002735 |   if(canManageDevices)writeScopes.push('إدارة الأجهزة');
002736 |   const hasAnyWrite=writeScopes.length>0;
002737 |   const workflowHeading=hasAnyWrite?'إدارة دورة الجلسة':'مراقبة دورة الجلسة';
002738 |   const workflowPermission=hasAnyWrite?'الصلاحيات المتاحة: '+writeScopes.join(' · ')+'.':'وضع القراءة فقط · لا توجد صلاحيات كتابة ممنوحة لهذا المستخدم في هذه المهمة.';
002739 |   const deviceBarrierNote=canManageDevices?'تجاوز جهاز لا يستجيب يتطلب سبباً موثقاً وقد يؤدي إلى فقد عمليات لم تصل بعد.':'يجب إقرار طوابير جميع أجهزة العد قبل اعتماد التسوية وإغلاق الجلسة.';
002740 |   $('sessionWorkflowContent').innerHTML='<div class="headrow"><div><h3>'+workflowHeading+': '+esc(session.name)+'</h3><p class="hint">'+workflowPermission+' · حالة الجلسة '+statusPill(session.status)+'</p></div><button type="button" class="soft" id="refreshSessionWorkflow">تحديث البيانات</button></div>'+runHtml+'<div class="actions">'+controls.join(' ')+'</div>'+generateControls+'<div class="divider"></div><div class="panel"><h3>مهام إعادة العد ('+(canReadTasks?openTasks.length:'—')+' مفتوحة)</h3>'+taskHtml+'</div><div class="panel"><h3>التنبيهات ('+(canReadAlerts?criticalAlerts.length:'—')+' حرجة مفتوحة / مُقَر بها)</h3>'+alertHtml+'</div><div class="panel"><h3>مزامنة أجهزة المندوبين قبل اعتماد التسوية والإغلاق</h3><p class="hint">لا تُعتمد التسوية ولا تُغلق الجلسة حتى يؤكد كل جهاز إتمام مزامنة عملياته بعد آخر تحديث للجلسة. '+deviceBarrierNote+'</p>'+deviceHtml+'</div>';
002741 |   $('refreshSessionWorkflow').onclick=()=>loadSessionWorkflow(session.id).catch(error=>fail('تعذر تحديث دورة الجلسة',error));
002742 |   $('sessionWorkflowContent').querySelectorAll('[data-session-action]').forEach(button=>button.onclick=()=>runSessionAction(button.dataset.sessionId,button.dataset.sessionAction).catch(error=>fail('تعذر تنفيذ الإجراء',error)));
002743 |   $('sessionWorkflowContent').querySelectorAll('[data-task-assign]').forEach(button=>button.onclick=()=>assignRecountTask(button.dataset.taskAssign).catch(error=>fail('تعذر إسناد إعادة العد',error)));
002744 |   $('sessionWorkflowContent').querySelectorAll('[data-task-review]').forEach(button=>button.onclick=()=>reviewRecountTask(button.dataset.taskReview,button.dataset.decision).catch(error=>fail('تعذر مراجعة إعادة العد',error)));
002745 |   $('sessionWorkflowContent').querySelectorAll('[data-alert-action]').forEach(button=>button.onclick=()=>setAlertStatus(button.dataset.alertAction,button.dataset.target).catch(error=>fail('تعذر تحديث التنبيه',error)));
002746 |   $('sessionWorkflowContent').querySelectorAll('[data-device-waive]').forEach(button=>button.onclick=()=>waiveDeviceQueue(session.id,button.dataset.deviceWaive,button.dataset.deviceId).catch(error=>fail('تعذر تسجيل تجاوز طابور الجهاز',error)));
002747 |  }
002748 |  async function runSessionAction(sessionId,action){
002749 |   const s=state.sessions.find(x=>x.id===sessionId);if(!s)return notify('جلسة الجرد غير موجودة.',true);
002750 |   if(action==='view')return loadSessionWorkflow(sessionId);
002751 |   if(!canManageSessionAction(s.project_id,action))return notify('لا تملك الصلاحية اللازمة لتنفيذ هذا الإجراء.',true);
002752 |   if(action==='start'||action==='pause'||action==='resume'||action==='complete'){
002753 |    const target={start:'active',pause:'paused',resume:'active',complete:'completed'}[action];
002754 |    const messages={start:'بدء الجرد سيفتح التسجيل للمندوبين المصرح لهم. متابعة؟',pause:'إيقاف الجلسة سيمنع تسجيل العد الجديد مؤقتاً ويطلب تأكيد طوابير الأجهزة. متابعة؟',resume:'استئناف الجلسة سيفتح التسجيل مجدداً ويزيد إصدار حاجز المزامنة. متابعة؟',complete:'الإغلاق نهائي ويمنع إدخال أي عد جديد. لا يمكن التراجع عنه من التطبيق. هل تأكدت من التسوية وأجهزة المندوبين؟'};
002755 |    if(!await confirmAction(messages[action],{title:'تأكيد تغيير حالة الجلسة',confirmText:'متابعة'}))return;
002756 |    const {data,error}=await db.rpc('count_transition_session',{p_session_id:sessionId,p_target_status:target});
002757 |    if(error)throw error;
002758 |    notify('تم تحديث حالة الجلسة إلى '+statusName(target)+'.');
002759 |   }else if(action==='reconcile'){
002760 |    if(!await confirmAction('سيتم إنشاء جولة تسوية جديدة من بيانات العد الحالية دون ترحيل مخزون أو قيود محاسبية. متابعة؟',{title:'تأكيد احتساب التسوية',confirmText:'احتساب التسوية'}))return;
002761 |    const {data,error}=await db.rpc('count_reconcile_session',{p_session_id:sessionId});
002762 |    if(error)throw error;
002763 |    notify('اكتمل احتساب جولة التسوية: '+data);
002764 |   }else if(action==='approve'){
002765 |    const w=state.workflowData;if(!w?.run)return notify('لا توجد جولة تسوية للاعتماد.',true);
002766 |    if(!await confirmAction('سيتم اعتماد آخر تسوية وتجميد العد. يشترط اكتمال المواقع ومراجعة مهام إعادة العد والتنبيهات وإقرار طوابير الأجهزة. متابعة؟',{title:'اعتماد التسوية وتجميد العد',confirmText:'اعتماد التسوية'}))return;
002767 |    const {data,error}=await db.rpc('count_approve_reconciliation',{p_run_id:w.run.id});
002768 |    if(error)throw error;
002769 |    notify('تم اعتماد التسوية والدخول إلى مرحلة المراجعة النهائية.');
002770 |   }else if(action==='generate-recounts'){
002771 |    const w=state.workflowData;if(!w?.run||w.run.status!=='computed')return notify('يجب أن تكون أحدث تسوية محسوبة وغير معتمدة.',true);
002772 |    const selected=$('workflowGenerateAssignee')?.value||null;
002773 |    const threshold=Number($('workflowMinVariance')?.value||0);
002774 |    if(!Number.isFinite(threshold)||threshold<0)return notify('أدخل نسبة فرق صحيحة.',true);
002775 |    if(!await confirmAction('إنشاء مهام إعادة العد للصفوف ذات الفروقات أو غير المعدودة؟',{title:'إنشاء مهام إعادة العد',confirmText:'إنشاء المهام'}))return;
002776 |    const {data,error}=await db.rpc('count_generate_recount_tasks',{p_run_id:w.run.id,p_assigned_member_id:selected,p_min_variance_percent:threshold});
002777 |    if(error)throw error;
002778 |    notify('تم إنشاء مهام إعادة العد: '+Number(data?.created_tasks||0));
002779 |   }
002780 |   await loadProjectData();
002781 |   await loadGlobalOperations();
002782 |   if(state.allSessions.some(x=>x.id===sessionId))await selectOperation(sessionId);
002783 |  }
002784 |  async function assignRecountTask(taskId){
002785 |   if(!hasProjectPermission(state.workflowData?.session?.project_id,'team.manage'))return notify('لا تملك صلاحية إسناد مهام إعادة العد.',true);
002786 |   const select=$('workflowTaskAssignee-'+taskId),memberId=select?.value;
002787 |   if(!memberId)return notify('اختر مندوباً نشطاً لإسناد إعادة العد.',true);
002788 |   const {error}=await db.rpc('count_assign_recount_task',{p_task_id:taskId,p_member_id:memberId});
002789 |   if(error)throw error;
002790 |   notify('تم إسناد مهمة إعادة العد إلى المندوب المحدد.');
002791 |   await loadSessionWorkflow(state.workflowSessionId);
002792 |  }
002793 |  async function reviewRecountTask(taskId,decision){
002794 |   if(!hasProjectPermission(state.workflowData?.session?.project_id,'reconciliation.approve'))return notify('لا تملك صلاحية مراجعة مهام إعادة العد.',true);
002795 |   const notes=await promptReason('اكتب سبب قرار مراجعة إعادة العد (10 أحرف على الأقل):',{title:'سبب قرار مراجعة إعادة العد'});
002796 |   if(notes===null)return;
002797 |   if(notes.trim().length<10)return notify('سبب المراجعة يجب ألا يقل عن 10 أحرف.',true);
002798 |   const labels={accept:'قبول نتيجة إعادة العد',repeat:'طلب إعادة عد جديدة',cancel:'إلغاء مهمة إعادة العد'};
002799 |   if(!await confirmAction('تأكيد '+labels[decision]+'؟',{title:'مراجعة إعادة العد',confirmText:'تأكيد القرار'}))return;
002800 |   const {data,error}=await db.rpc('count_review_recount_task',{p_task_id:taskId,p_decision:decision,p_note:notes.trim()});
002801 |   if(error)throw error;
002802 |   notify('تم تحديث نتيجة مراجعة إعادة العد.');
002803 |   await loadSessionWorkflow(state.workflowSessionId);
002804 |  }
002805 |  async function setAlertStatus(alertId,target){
002806 |   if(!hasProjectPermission(state.workflowData?.session?.project_id,'alerts.manage'))return notify('لا تملك صلاحية تحديث التنبيهات.',true);
002807 |   let note=null;
002808 |   if(target==='resolved'){
002809 |    note=await promptReason('اكتب سبب حل التنبيه (10 أحرف على الأقل):',{title:'سبب حل التنبيه'});
002810 |    if(note===null)return;
002811 |    if(note.trim().length<10)return notify('سبب الحل يجب ألا يقل عن 10 أحرف.',true);
002812 |    if(!await confirmAction('هل تؤكد حل التنبيه؟',{title:'تأكيد حل التنبيه',confirmText:'حل التنبيه'}))return;
002813 |   }
002814 |   const {data,error}=await db.rpc('count_set_alert_status',{p_alert_id:alertId,p_target_status:target,p_note:note});
002815 |   if(error)throw error;
002816 |   notify(target==='resolved'?'تم حل التنبيه وتسجيل السبب.':'تم الإقرار بالاطلاع على التنبيه.');
002817 |   await loadSessionWorkflow(state.workflowSessionId);
002818 |  }
002819 |  async function waiveDeviceQueue(sessionId,memberId,deviceId){
002820 |   const session=state.sessions.find(item=>item.id===sessionId);
002821 |   if(!session||!hasProjectPermission(session.project_id,'device.manage'))return notify('لا تملك صلاحية تجاوز مزامنة أجهزة الجرد.',true);
002822 |   const reason=await promptReason('تجاوز طابور الجهاز قد يعني فقد عمليات عد لم تصل إلى الخادم. اكتب سبباً موثقاً (10 أحرف على الأقل):',{title:'سبب تجاوز طابور الجهاز'});
002823 |   if(reason===null)return;
002824 |   if(reason.trim().length<10)return notify('سبب التجاوز يجب ألا يقل عن 10 أحرف.',true);
002825 |   if(!await confirmAction('تحذير: هذا لا يستعيد العمليات المحلية ولا يحذفها. إنه يسجل قرار المستخدم المخوّل بقبول خطر فقد عمليات لم تصل بعد. تأكيد؟',{title:'تجاوز حاجز مزامنة الجهاز',confirmText:'تسجيل التجاوز'}))return;
002826 |   const {data,error}=await db.rpc('count_waive_device_queue',{p_session_id:sessionId,p_member_id:memberId,p_device_id:deviceId,p_reason:reason.trim()});
002827 |   if(error)throw error;
002828 |   notify('تم تسجيل التجاوز في سجل التدقيق مع إبقاء عدد وبصمة الطابور.');
002829 |   await loadSessionWorkflow(sessionId);
002830 |  }
002831 |  async function loadGlobalRows(table,columns,projectIds,orderColumn){
002832 |   const result=[];const chunkSize=80,pageSize=500;
002833 |   for(let i=0;i<projectIds.length;i+=chunkSize){const ids=projectIds.slice(i,i+chunkSize);let offset=0;
002834 |    while(true){const {data,error}=await db.from(table).select(columns).in('project_id',ids).order(orderColumn,{ascending:false}).order('id',{ascending:true}).range(offset,offset+pageSize-1);if(error)throw error;const page=data||[];result.push(...page);if(page.length<pageSize)break;offset+=pageSize;}
002835 |   }
002836 |   return result;
002837 |  }
```

# Section 9: Audit Labels and Session Workflow Controls

**Line Range:** Lines 2401 to 2700 (Total: 300 lines)
**Purpose:** Defines audit labels and the operation-session workflow controls for tasks, alerts, device readiness, and recount assignment.
**Contents:**
- Audit action/entity labels and audit detail summaries.
- Session workflow rendering and action handlers: `renderSessionWorkflow`, `runSessionAction`, and `assignRecountTask`.
- Workflow controls include `workflowTaskAssignee`, `workflowGenerateAssignee`, `workflowMinVariance`, and `refreshSessionWorkflow`.

---

## Verbatim Code

```text
2401 | function auditActionLabel(action){
2402 |  const labels={
2403 |   'device.queue_waived':'توثيق تجاوز مزامنة جهاز',
2404 |   'session.device_queue_barrier_requested':'بدء التحقق من مزامنة الأجهزة',
2405 |   'session.device_queue_barrier_cancelled':'إلغاء التحقق من مزامنة الأجهزة',
2406 |   'reconciliation.approved':'اعتماد التسوية',
2407 |   'export.client_balance.ready':'تجهيز ملف الرصيد النهائي',
2408 |   'export.ready':'تجهيز ملف نتائج الجرد',
2409 |   'alert.acknowledged':'الإقرار بالاطلاع على تنبيه',
2410 |   'alert.resolved':'حل تنبيه'
2411 |  };
2412 |  return labels[action]||'حدث تشغيلي مسجل';
2413 | }
2414 | function auditEntityLabel(type){
2415 |  const labels={count_session:'جلسة جرد',count_device_queue:'جهاز',reconciliation_run:'تسوية',count_export:'ملف تصدير',count_alert:'تنبيه',count_member:'عضو',count_product:'صنف'};
2416 |  return labels[type]||'سجل';
2417 | }
2418 | function auditDetailsSummary(details){
2419 |  const d=details&&typeof details==='object'?details:{},parts=[];
2420 |  if(d.reason)parts.push('السبب: '+d.reason);
2421 |  if(d.status)parts.push('الحالة: '+statusName(d.status));
2422 |  if(d.pending_queue_count!==undefined)parts.push('عمليات معلقة: '+d.pending_queue_count);
2423 |  if(d.products!==undefined)parts.push('أصناف: '+d.products);
2424 |  if(d.count_events!==undefined)parts.push('عمليات عد: '+d.count_events);
2425 |  if(Number(d.images_embedded)>0)parts.push('صور مضمنة: '+d.images_embedded);
2426 |  if(d.images_not_embedded!==undefined)parts.push('صور لم تُضمّن: '+d.images_not_embedded);
2427 |  if(d.rows!==undefined)parts.push('صفوف: '+d.rows);
2428 |  if(d.accepted_rows!==undefined)parts.push('مقبول: '+d.accepted_rows);
2429 |  if(d.rejected_rows!==undefined)parts.push('مرفوض: '+d.rejected_rows);
2430 |  return parts.join(' · ')||'تم حفظ تفاصيل الحدث في سجل التدقيق.';
2431 | }
2432 | function devicePlatformLabel(platform){if(platform==='android')return 'هاتف Android';if(platform==='ios')return 'هاتف iPhone';if(platform)return 'جهاز كمبيوتر';return 'جهاز غير محدد';}
2433 | function workflowMemberName(id){const m=(state.members||[]).find(x=>x.id===id);return m?.display_name||'عضو غير موجود في القائمة الحالية';}
2434 | function renderSessionWorkflow(){
2435 |  const workflow=state.workflowData;
2436 |  if(!workflow||!state.sessions.some(item=>item.id===workflow.session.id)){$('sessionWorkflowPanel').classList.add('hidden');return;}
2437 |  $('sessionWorkflowPanel').classList.remove('hidden');
2438 |  const {session,run,tasks,alerts,presence,devices,permissions}=workflow;
2439 |  const canManageOperation=hasProjectPermission(session.project_id,'operation.manage');
2440 |  const canManageTeam=hasProjectPermission(session.project_id,'team.manage');
2441 |  const canApprove=hasProjectPermission(session.project_id,'reconciliation.approve');
2442 |  const canManageAlerts=hasProjectPermission(session.project_id,'alerts.manage');
2443 |  const canManageDevices=hasProjectPermission(session.project_id,'device.manage');
2444 |  const canReadReconciliation=permissions?.canReadReconciliation===true;
2445 |  const canReadTasks=permissions?.canReadTasks===true;
2446 |  const canReadAlerts=permissions?.canReadAlerts===true;
2447 |  const canReadDevices=permissions?.canReadDevices===true;
2448 |  const activeCounters=state.members.filter(member=>memberCanCount(member));
2449 |  const openTasks=tasks.filter(task=>!['reviewed','cancelled'].includes(task.status));
2450 |  const criticalAlerts=alerts.filter(alert=>alert.severity==='critical'&&['open','acknowledged'].includes(alert.status));
2451 |  const deviceMap=new Map(devices.map(device=>[device.member_id+'|'+device.device_id,device]));
2452 |  const runHtml=!canReadReconciliation?'<div class="empty">لا تتضمن صلاحيات هذا المستخدم عرض بيانات التسوية.</div>':run
2453 |   ?'<div class="grid"><div class="stat"><small>جولة التسوية</small><b>#'+Number(run.run_number)+'</b><small>'+statusPill(run.status)+'</small></div><div class="stat"><small>مواقع دفترية</small><b>'+Number(run.expected_rows||0).toLocaleString('en-US')+'</b></div><div class="stat"><small>معدود</small><b>'+Number(run.counted_rows||0).toLocaleString('en-US')+'</b></div><div class="stat"><small>فروقات / غير معدود</small><b>'+Number(run.variance_rows||0)+' / '+Number(run.uncounted_rows||0)+'</b></div></div><p class="hint">أُنشئت '+date(run.created_at)+' · آخر احتساب '+date(run.computed_at)+' · الاعتماد '+date(run.approved_at)+'</p>'
2454 |   :'<div class="empty">لم تُحتسب تسوية لهذه الجلسة بعد.</div>';
2455 |  const controls=[];
2456 |  if(canManageOperation){
2457 |   if(session.status==='planned')controls.push('<button type="button" class="primary" data-session-action="start" data-session-id="'+session.id+'">بدء الجرد</button>');
2458 |   if(session.status==='active')controls.push('<button type="button" class="soft" data-session-action="pause" data-session-id="'+session.id+'">إيقاف الجلسة مؤقتاً</button>');
2459 |   else if(session.status==='paused')controls.push('<button type="button" class="soft" data-session-action="resume" data-session-id="'+session.id+'">استئناف الجلسة</button>');
2460 |   if(session.status==='active'||session.status==='paused')controls.push('<button type="button" class="soft" data-session-action="reconcile" data-session-id="'+session.id+'">احتساب جولة تسوية</button>');
2461 |   if(session.status==='review'&&run?.status==='approved')controls.push('<button type="button" class="danger" data-session-action="complete" data-session-id="'+session.id+'">إغلاق الجلسة نهائياً</button>');
2462 |  }
2463 |  if(canApprove&&run?.status==='computed'&&session.status!=='completed')controls.push('<button type="button" class="soft" data-session-action="generate-recounts" data-session-id="'+session.id+'">إنشاء مهام إعادة العد للفروقات</button>');
2464 |  if(canApprove&&run?.status==='computed'&&session.status==='paused')controls.push('<button type="button" class="primary" data-session-action="approve" data-session-id="'+session.id+'">اعتماد التسوية وتجميد العد</button>');
2465 |  else if(canApprove&&run?.status==='computed'&&session.status==='active')controls.push('<span class="hint">يجب إيقاف الجلسة مؤقتاً وإتمام إقرار طوابير الأجهزة قبل اعتماد التسوية.</span>');
2466 |  const taskHtml=!canReadTasks?'<div class="empty">لا تتضمن صلاحيات هذا المستخدم عرض مهام إعادة العد.</div>':tasks.length?'<div class="tablewrap"><table><thead><tr><th>الصنف / الموقع</th><th>الحالة</th><th>السبب</th><th>المندوب</th><th>الأعداد</th><th>الإجراء</th></tr></thead><tbody>'+tasks.map(task=>{
2467 |   const assignOptions=canManageTeam?'<select id="workflowTaskAssignee-'+task.id+'"><option value="">اختر مندوباً</option>'+activeCounters.map(member=>'<option value="'+member.id+'" '+(member.id===task.assigned_member_id?'selected':'')+'>'+esc(member.display_name)+'</option>').join('')+'</select>':'';
2468 |   let action='';
2469 |   if(['pending','assigned','escalated'].includes(task.status)&&canManageTeam)action=assignOptions+' <button type="button" class="soft" data-task-assign="'+task.id+'">إسناد / تغيير المندوب</button>';
2470 |   else if(task.status==='completed'&&canApprove)action='<button type="button" class="soft" data-task-review="'+task.id+'" data-decision="accept">قبول</button> <button type="button" class="soft" data-task-review="'+task.id+'" data-decision="repeat">إعادة</button> <button type="button" class="danger" data-task-review="'+task.id+'" data-decision="cancel">إلغاء</button>';
2471 |   else action='<span class="hint">'+((canManageTeam||canApprove)?'لا يوجد إجراء متاح لهذه الحالة':'عرض فقط')+'</span>';
2472 |   const product=state.products.find(item=>item.id===task.product_id);
2473 |   const location=state.locations.find(item=>item.id===task.location_id);
2474 |   return '<tr><td>'+esc(product?.name||product?.sku||'صنف')+'<span class="sub">'+esc((location?.code||'')+' · '+(location?.name||'موقع غير معروف'))+'</span></td><td>'+statusPill(task.status)+'</td><td>'+esc(task.reason)+'</td><td>'+esc(workflowMemberName(task.assigned_member_id))+'</td><td>'+esc(task.first_count_quantity??'—')+' / '+esc(task.second_count_quantity??'—')+'</td><td><div class="actions">'+action+'</div></td></tr>';
2475 |  }).join('')+'</tbody></table></div>':'<div class="empty">لا توجد مهام إعادة عد بعد.</div>';
2476 |  const alertHtml=!canReadAlerts?'<div class="empty">لا تتضمن صلاحيات هذا المستخدم عرض التنبيهات.</div>':alerts.length?'<div class="tablewrap"><table><thead><tr><th>التنبيه</th><th>الخطورة</th><th>الحالة</th><th>التوقيت</th><th>الإجراء</th></tr></thead><tbody>'+alerts.map(alert=>{
2477 |   let action='';
2478 |   if(alert.status==='open'&&canManageAlerts)action='<button type="button" class="soft" data-alert-action="'+alert.id+'" data-target="acknowledged">إقرار بالاطلاع</button> ';
2479 |   if(['open','acknowledged'].includes(alert.status)&&canManageAlerts)action+='<button type="button" class="danger" data-alert-action="'+alert.id+'" data-target="resolved">حل التنبيه</button>';
2480 |   if(!action)action='<span class="hint">'+(canManageAlerts?'لا يوجد إجراء':'عرض فقط')+'</span>';
2481 |   return '<tr><td>'+esc(alert.title)+'<span class="sub">'+esc(alertTypeLabel(alert.alert_type))+' · '+esc(alertDetailsSummary(alert))+'</span></td><td>'+statusPill(alert.severity)+'</td><td>'+statusPill(alert.status)+'</td><td>'+date(alert.created_at)+'</td><td>'+action+'</td></tr>';
2482 |  }).join('')+'</tbody></table></div>':'<div class="empty">لا توجد تنبيهات مسجلة.</div>';
2483 |  const deviceHtml=!canReadDevices?'<div class="empty">لا تتضمن صلاحيات هذا المستخدم عرض حالة الأجهزة.</div>':presence.length?'<div class="tablewrap"><table><thead><tr><th>المندوب / الجهاز</th><th>الحضور</th><th>عمليات لم تتم مزامنتها</th><th>حالة المزامنة</th><th>قرار المعالجة</th></tr></thead><tbody>'+presence.map(person=>{
2484 |   const device=deviceMap.get(person.member_id+'|'+person.device_id)||{};
2485 |   const ack=Number(person.pending_queue_count)===0&&Number(person.acknowledged_lifecycle_version)===Number(session.sync_barrier_version);
2486 |   const waived=person.queue_resolution==='waived';
2487 |   const stateLabel=waived?'تجاوز موثق':ack?'مؤكد وخالٍ':'ينتظر المزامنة / التأكيد';
2488 |   const action=canManageDevices&&!ack&&!waived?'<button type="button" class="danger" data-device-waive="'+person.member_id+'" data-device-id="'+esc(person.device_id)+'">تجاوز موثق (قد تفقد عمليات)</button>':'';
2489 |   return '<tr><td>'+esc(workflowMemberName(person.member_id))+'<span class="sub">'+esc(device.device_label||'جهاز المندوب')+' · '+esc(devicePlatformLabel(device.platform))+' · '+esc(statusName(device.status))+'</span></td><td>'+esc(statusName(person.presence_state))+'<span class="sub">'+date(person.last_seen_at)+'</span></td><td>'+Number(person.pending_queue_count||0)+' عملية<span class="sub">آخر تحديث '+date(person.queue_reported_at)+'</span></td><td>'+statusPill(stateLabel)+'</td><td>'+action+(waived?'<small class="sub">'+esc(person.queue_resolution_reason||'')+'</small>':'')+'</td></tr>';
2490 |  }).join('')+'</tbody></table></div>':'<div class="empty">لا توجد أجهزة أبلغت عن حضور لهذه الجلسة. أي جهاز شارك في عمليات العد يجب أن يقر بطابوره قبل الإغلاق.</div>';
2491 |  const generateControls=canApprove&&run?.status==='computed'&&session.status!=='completed'
2492 |   ?'<div class="fields">'+(canManageTeam?'<div class="field"><label>إسناد المهام الجديدة إلى (اختياري)</label><select id="workflowGenerateAssignee"><option value="">تركها دون إسناد</option>'+activeCounters.map(member=>'<option value="'+member.id+'">'+esc(member.display_name)+'</option>').join('')+'</select></div>':'')+'<div class="field"><label>أقل نسبة فرق لإعادة العد (%)</label><input id="workflowMinVariance" type="number" min="0" step="0.01" value="0"></div></div>':'';
2493 |  const writeScopes=[];
2494 |  if(canManageOperation)writeScopes.push('إدارة العملية');
2495 |  if(canManageTeam)writeScopes.push('إدارة الفريق');
2496 |  if(canApprove)writeScopes.push('اعتماد المطابقة وإعادة العد');
2497 |  if(canManageAlerts)writeScopes.push('إدارة التنبيهات');
2498 |  if(canManageDevices)writeScopes.push('إدارة الأجهزة');
2499 |  const hasAnyWrite=writeScopes.length>0;
2500 |  const workflowHeading=hasAnyWrite?'إدارة دورة الجلسة':'مراقبة دورة الجلسة';
2501 |  const workflowPermission=hasAnyWrite?'الصلاحيات المتاحة: '+writeScopes.join(' · ')+'.':'وضع القراءة فقط · لا توجد صلاحيات كتابة ممنوحة لهذا المستخدم في هذه المهمة.';
2502 |  const deviceBarrierNote=canManageDevices?'تجاوز جهاز لا يستجيب يتطلب سبباً موثقاً وقد يؤدي إلى فقد عمليات لم تصل بعد.':'يجب إقرار طوابير جميع أجهزة العد قبل اعتماد التسوية وإغلاق الجلسة.';
2503 |  $('sessionWorkflowContent').innerHTML='<div class="headrow"><div><h3>'+workflowHeading+': '+esc(session.name)+'</h3><p class="hint">'+workflowPermission+' · حالة الجلسة '+statusPill(session.status)+'</p></div><button type="button" class="soft" id="refreshSessionWorkflow">تحديث البيانات</button></div>'+runHtml+'<div class="actions">'+controls.join(' ')+'</div>'+generateControls+'<div class="divider"></div><div class="panel"><h3>مهام إعادة العد ('+(canReadTasks?openTasks.length:'—')+' مفتوحة)</h3>'+taskHtml+'</div><div class="panel"><h3>التنبيهات ('+(canReadAlerts?criticalAlerts.length:'—')+' حرجة مفتوحة / مُقَر بها)</h3>'+alertHtml+'</div><div class="panel"><h3>مزامنة أجهزة المندوبين قبل اعتماد التسوية والإغلاق</h3><p class="hint">لا تُعتمد التسوية ولا تُغلق الجلسة حتى يؤكد كل جهاز إتمام مزامنة عملياته بعد آخر تحديث للجلسة. '+deviceBarrierNote+'</p>'+deviceHtml+'</div>';
2504 |  $('refreshSessionWorkflow').onclick=()=>loadSessionWorkflow(session.id).catch(error=>fail('تعذر تحديث دورة الجلسة',error));
2505 |  $('sessionWorkflowContent').querySelectorAll('[data-session-action]').forEach(button=>button.onclick=()=>runSessionAction(button.dataset.sessionId,button.dataset.sessionAction).catch(error=>fail('تعذر تنفيذ الإجراء',error)));
2506 |  $('sessionWorkflowContent').querySelectorAll('[data-task-assign]').forEach(button=>button.onclick=()=>assignRecountTask(button.dataset.taskAssign).catch(error=>fail('تعذر إسناد إعادة العد',error)));
2507 |  $('sessionWorkflowContent').querySelectorAll('[data-task-review]').forEach(button=>button.onclick=()=>reviewRecountTask(button.dataset.taskReview,button.dataset.decision).catch(error=>fail('تعذر مراجعة إعادة العد',error)));
2508 |  $('sessionWorkflowContent').querySelectorAll('[data-alert-action]').forEach(button=>button.onclick=()=>setAlertStatus(button.dataset.alertAction,button.dataset.target).catch(error=>fail('تعذر تحديث التنبيه',error)));
2509 |  $('sessionWorkflowContent').querySelectorAll('[data-device-waive]').forEach(button=>button.onclick=()=>waiveDeviceQueue(session.id,button.dataset.deviceWaive,button.dataset.deviceId).catch(error=>fail('تعذر تسجيل تجاوز طابور الجهاز',error)));
2510 | }
2511 | async function runSessionAction(sessionId,action){
2512 |  const s=state.sessions.find(x=>x.id===sessionId);if(!s)return notify('جلسة الجرد غير موجودة.',true);
2513 |  if(action==='view')return loadSessionWorkflow(sessionId);
2514 |  if(!canManageSessionAction(s.project_id,action))return notify('لا تملك الصلاحية اللازمة لتنفيذ هذا الإجراء.',true);
2515 |  if(action==='start'||action==='pause'||action==='resume'||action==='complete'){
2516 |   const target={start:'active',pause:'paused',resume:'active',complete:'completed'}[action];
2517 |   const messages={start:'بدء الجرد سيفتح التسجيل للمندوبين المصرح لهم. متابعة؟',pause:'إيقاف الجلسة سيمنع تسجيل العد الجديد مؤقتاً ويطلب تأكيد طوابير الأجهزة. متابعة؟',resume:'استئناف الجلسة سيفتح التسجيل مجدداً ويزيد إصدار حاجز المزامنة. متابعة؟',complete:'الإغلاق نهائي ويمنع إدخال أي عد جديد. لا يمكن التراجع عنه من التطبيق. هل تأكدت من التسوية وأجهزة المندوبين؟'};
2518 |   if(!await confirmAction(messages[action],{title:'تأكيد تغيير حالة الجلسة',confirmText:'متابعة'}))return;
2519 |   const {data,error}=await db.rpc('count_transition_session',{p_session_id:sessionId,p_target_status:target});
2520 |   if(error)throw error;
2521 |   notify('تم تحديث حالة الجلسة إلى '+statusName(target)+'.');
2522 |  }else if(action==='reconcile'){
2523 |   if(!await confirmAction('سيتم إنشاء جولة تسوية جديدة من بيانات العد الحالية دون ترحيل مخزون أو قيود محاسبية. متابعة؟',{title:'تأكيد احتساب التسوية',confirmText:'احتساب التسوية'}))return;
2524 |   const {data,error}=await db.rpc('count_reconcile_session',{p_session_id:sessionId});
2525 |   if(error)throw error;
2526 |   notify('اكتمل احتساب جولة التسوية: '+data);
2527 |  }else if(action==='approve'){
2528 |   const w=state.workflowData;if(!w?.run)return notify('لا توجد جولة تسوية للاعتماد.',true);
2529 |   if(!await confirmAction('سيتم اعتماد آخر تسوية وتجميد العد. يشترط اكتمال المواقع ومراجعة مهام إعادة العد والتنبيهات وإقرار طوابير الأجهزة. متابعة؟',{title:'اعتماد التسوية وتجميد العد',confirmText:'اعتماد التسوية'}))return;
2530 |   const {data,error}=await db.rpc('count_approve_reconciliation',{p_run_id:w.run.id});
2531 |   if(error)throw error;
2532 |   notify('تم اعتماد التسوية والدخول إلى مرحلة المراجعة النهائية.');
2533 |  }else if(action==='generate-recounts'){
2534 |   const w=state.workflowData;if(!w?.run||w.run.status!=='computed')return notify('يجب أن تكون أحدث تسوية محسوبة وغير معتمدة.',true);
2535 |   const selected=$('workflowGenerateAssignee')?.value||null;
2536 |   const threshold=Number($('workflowMinVariance')?.value||0);
2537 |   if(!Number.isFinite(threshold)||threshold<0)return notify('أدخل نسبة فرق صحيحة.',true);
2538 |   if(!await confirmAction('إنشاء مهام إعادة العد للصفوف ذات الفروقات أو غير المعدودة؟',{title:'إنشاء مهام إعادة العد',confirmText:'إنشاء المهام'}))return;
2539 |   const {data,error}=await db.rpc('count_generate_recount_tasks',{p_run_id:w.run.id,p_assigned_member_id:selected,p_min_variance_percent:threshold});
2540 |   if(error)throw error;
2541 |   notify('تم إنشاء مهام إعادة العد: '+Number(data?.created_tasks||0));
2542 |  }
2543 |  await loadProjectData();
2544 |  await loadGlobalOperations();
2545 |  if(state.allSessions.some(x=>x.id===sessionId))await selectOperation(sessionId);
2546 | }
2547 | async function assignRecountTask(taskId){
2548 |  if(!hasProjectPermission(state.workflowData?.session?.project_id,'team.manage'))return notify('لا تملك صلاحية إسناد مهام إعادة العد.',true);
2549 |  const select=$('workflowTaskAssignee-'+taskId),memberId=select?.value;
2550 |  if(!memberId)return notify('اختر مندوباً نشطاً لإسناد إعادة العد.',true);
2551 |  const {error}=await db.rpc('count_assign_recount_task',{p_task_id:taskId,p_member_id:memberId});
2552 |  if(error)throw error;
2553 |  notify('تم إسناد مهمة إعادة العد إلى المندوب المحدد.');
2554 |  await loadSessionWorkflow(state.workflowSessionId);
2555 | }
2556 | async function reviewRecountTask(taskId,decision){
2557 |  if(!hasProjectPermission(state.workflowData?.session?.project_id,'reconciliation.approve'))return notify('لا تملك صلاحية مراجعة مهام إعادة العد.',true);
2558 |  const notes=await promptReason('اكتب سبب قرار مراجعة إعادة العد (10 أحرف على الأقل):',{title:'سبب قرار مراجعة إعادة العد'});
2559 |  if(notes===null)return;
2560 |  if(notes.trim().length<10)return notify('سبب المراجعة يجب ألا يقل عن 10 أحرف.',true);
2561 |  const labels={accept:'قبول نتيجة إعادة العد',repeat:'طلب إعادة عد جديدة',cancel:'إلغاء مهمة إعادة العد'};
2562 |  if(!await confirmAction('تأكيد '+labels[decision]+'؟',{title:'مراجعة إعادة العد',confirmText:'تأكيد القرار'}))return;
2563 |  const {data,error}=await db.rpc('count_review_recount_task',{p_task_id:taskId,p_decision:decision,p_note:notes.trim()});
2564 |  if(error)throw error;
2565 |  notify('تم تحديث نتيجة مراجعة إعادة العد.');
2566 |  await loadSessionWorkflow(state.workflowSessionId);
2567 | }
2568 | async function setAlertStatus(alertId,target){
2569 |  if(!hasProjectPermission(state.workflowData?.session?.project_id,'alerts.manage'))return notify('لا تملك صلاحية تحديث التنبيهات.',true);
2570 |  let note=null;
2571 |  if(target==='resolved'){
2572 |   note=await promptReason('اكتب سبب حل التنبيه (10 أحرف على الأقل):',{title:'سبب حل التنبيه'});
2573 |   if(note===null)return;
2574 |   if(note.trim().length<10)return notify('سبب الحل يجب ألا يقل عن 10 أحرف.',true);
2575 |   if(!await confirmAction('هل تؤكد حل التنبيه؟',{title:'تأكيد حل التنبيه',confirmText:'حل التنبيه'}))return;
2576 |  }
2577 |  const {data,error}=await db.rpc('count_set_alert_status',{p_alert_id:alertId,p_target_status:target,p_note:note});
2578 |  if(error)throw error;
2579 |  notify(target==='resolved'?'تم حل التنبيه وتسجيل السبب.':'تم الإقرار بالاطلاع على التنبيه.');
2580 |  await loadSessionWorkflow(state.workflowSessionId);
2581 | }
2582 | async function waiveDeviceQueue(sessionId,memberId,deviceId){
2583 |  const session=state.sessions.find(item=>item.id===sessionId);
2584 |  if(!session||!hasProjectPermission(session.project_id,'device.manage'))return notify('لا تملك صلاحية تجاوز مزامنة أجهزة الجرد.',true);
2585 |  const reason=await promptReason('تجاوز طابور الجهاز قد يعني فقد عمليات عد لم تصل إلى الخادم. اكتب سبباً موثقاً (10 أحرف على الأقل):',{title:'سبب تجاوز طابور الجهاز'});
2586 |  if(reason===null)return;
2587 |  if(reason.trim().length<10)return notify('سبب التجاوز يجب ألا يقل عن 10 أحرف.',true);
2588 |  if(!await confirmAction('تحذير: هذا لا يستعيد العمليات المحلية ولا يحذفها. إنه يسجل قرار المستخدم المخوّل بقبول خطر فقد عمليات لم تصل بعد. تأكيد؟',{title:'تجاوز حاجز مزامنة الجهاز',confirmText:'تسجيل التجاوز'}))return;
2589 |  const {data,error}=await db.rpc('count_waive_device_queue',{p_session_id:sessionId,p_member_id:memberId,p_device_id:deviceId,p_reason:reason.trim()});
2590 |  if(error)throw error;
2591 |  notify('تم تسجيل التجاوز في سجل التدقيق مع إبقاء عدد وبصمة الطابور.');
2592 |  await loadSessionWorkflow(sessionId);
2593 | }
2594 | async function loadGlobalRows(table,columns,projectIds,orderColumn){
2595 |  const result=[];const chunkSize=80,pageSize=500;
2596 |  for(let i=0;i<projectIds.length;i+=chunkSize){const ids=projectIds.slice(i,i+chunkSize);let offset=0;
2597 |   while(true){const {data,error}=await db.from(table).select(columns).in('project_id',ids).order(orderColumn,{ascending:false}).range(offset,offset+pageSize-1);if(error)throw error;const page=data||[];result.push(...page);if(page.length<pageSize)break;offset+=pageSize;}
2598 |  }
2599 |  return result;
2600 | }
2601 | async function loadGlobalOperations(){
2602 |  return withTableSkeletons([['memberTable',5,6],['operationsTable',6,9]],async()=>{
2603 |   const ids=state.projects.map(p=>p.id);
2604 |   const accountRequest=state.platformOwner
2605 |    ?db.rpc('count_user_directory').then(r=>{if(r.error)throw r.error;return r.data||[];})
2606 |    :Promise.resolve([]);
2607 |   if(!ids.length){
2608 |    state.allAccounts=await accountRequest;state.allMembers=[];state.allSessions=[];state.operationBranches=new Map();state.operationSites=new Map();state.operationManageProjects=new Set();state.assignmentCounts={};state.memberManageProjects=new Set();
2609 |    applyPermissionVisibility();renderMembers();renderRoles();renderCustomRoles();renderGlobalOperations();
2610 |    if(!state.projectRoleMode)await loadAdminOverview().catch(e=>console.warn('[CountFlow Admin] dashboard refresh failed',e));
2611 |    return;
2612 |   }
2613 |   const [members,sessions,accounts]=await Promise.all([
2614 |    (async()=>{const permittedIds=state.projectRoleMode?ids.filter(id=>{const a=state.projectModeAccess.get(id);return a?.teamRead||a?.teamManage;}):ids;if(!permittedIds.length)return [];const result=await db.rpc('count_project_member_directory_v2',{p_project_ids:permittedIds});if(result.error)throw result.error;return result.data||[];})(),
2615 |    loadGlobalRows('count_sessions','id,project_id,name,status,supervisor_member_id,operation_type,operation_code,branch_location_id,site_location_id,planned_start_at,planned_end_at,schedule_timezone,priority,counting_mode,created_at,started_at,closed_at',ids,'created_at'),
2616 |    accountRequest
2617 |   ]);
2618 |   state.allAccounts=accounts;state.allMembers=members;state.allSessions=sessions;state.assignmentCounts={};
2619 |   const branchIds=[...new Set(sessions.map(x=>x.branch_location_id).filter(Boolean))];
2620 |   const siteIds=[...new Set(sessions.map(x=>x.site_location_id).filter(Boolean))];
2621 |   const permittedLocationProjects=Boolean(state.projectRoleMode)?new Set(ids.filter(id=>{const access=state.projectModeAccess.get(id);return Boolean(access&&(access.locationRead||access.locationManage));})):new Set(ids);
2622 |   const permittedLocationIds=new Set(sessions.filter(x=>permittedLocationProjects.has(x.project_id)).flatMap(x=>[x.branch_location_id,x.site_location_id]).filter(Boolean));
2623 |   const locationIds=[...new Set([...branchIds,...siteIds])].filter(id=>permittedLocationIds.has(id)),locationRows=[];
2624 |   for(let i=0;i<locationIds.length;i+=100){
2625 |    const {data,error}=await db.from('count_locations').select('id,project_id,parent_id,location_type,name,code').in('id',locationIds.slice(i,i+100));
2626 |    if(error)throw error;locationRows.push(...(data||[]));
2627 |   }
2628 |   state.operationBranches=new Map(locationRows.filter(x=>branchIds.includes(x.id)).map(x=>[x.id,x]));
2629 |   state.operationSites=new Map(locationRows.filter(x=>siteIds.includes(x.id)).map(x=>[x.id,x]));
2630 |   state.memberManageProjects=new Set(state.projects.filter(project=>hasProjectPermission(project.id,'team.manage')).map(project=>project.id));
2631 |   state.operationManageProjects=new Set(state.projects.filter(project=>hasProjectPermission(project.id,'operation.manage')).map(project=>project.id));
2632 |   applyPermissionVisibility();applyProjectRoleNavigation();
2633 |   const sessionIds=sessions.filter(x=>!state.projectRoleMode||state.projectModeAccess.get(x.project_id)?.teamRead||state.projectModeAccess.get(x.project_id)?.teamManage).map(x=>x.id);
2634 |   for(let i=0;i<sessionIds.length;i+=80){
2635 |    const chunk=sessionIds.slice(i,i+80);let offset=0;
2636 |    while(true){
2637 |     const {data,error}=await db.from('count_assignments').select('session_id,member_id,status').in('session_id',chunk).range(offset,offset+999);
2638 |     if(error)throw error;const page=data||[];
2639 |     for(const a of page){if(a.status==='done')continue;state.assignmentCounts[a.session_id]??=new Set();state.assignmentCounts[a.session_id].add(a.member_id);}
2640 |     if(page.length<1000)break;offset+=1000;
2641 |    }
2642 |   }
2643 |   for(const id of Object.keys(state.assignmentCounts))state.assignmentCounts[id]=state.assignmentCounts[id].size;
2644 |   $('kMembers').textContent=members.filter(x=>x.status==='active').length;
2645 |   $('kSessions').textContent=sessions.length;
2646 |   renderMembers();renderRoles();renderCustomRoles();renderGlobalOperations();
2647 |   if($('tab-teams')?.classList.contains('active'))await loadTeams().catch(e=>console.warn('[CountFlow Admin] team list refresh failed',e));
2648 |   if(state.selectedSession&&$('operationDetail')&&!$('operationDetail').classList.contains('hidden')){
2649 |    await Promise.all([loadOperationTeam(),loadOperationMetrics(),loadOperationRecentEntries()].map(p=>p.catch(e=>console.warn('[CountFlow Admin] operation detail refresh failed',e))));
2650 |    if(!$('operationTeamKpiModal').classList.contains('hidden'))await loadOperationMemberKpis().catch(e=>console.warn('[CountFlow Admin] member KPI refresh failed',e));
2651 |   }
2652 |   if(!state.projectRoleMode)await loadAdminOverview().catch(e=>console.warn('[CountFlow Admin] dashboard query failed',e));
2653 |  });
2654 | }
2655 |
2656 | async function loadAdminOverview(){
2657 |  const requestToken=(state.overviewRequestToken||0)+1;state.overviewRequestToken=requestToken;
2658 |  const projectIds=state.projects.map(p=>p.id).filter(Boolean);
2659 |  if(!projectIds.length){
2660 |   state.overviewRows=[];state.platformKpis={total_operations:0,operations_this_month:0,active_operations:0,completed_operations:0,active_teams:0,active_team_people:0,active_assigned_people:0};state.overviewLoadedAt=Date.now();state.overviewError=null;
2661 |   renderAdminOverview();return;
2662 |  }
2663 |  try{
2664 |   const [{data:kpiData,error:kpiError},{count:totalOperations,error:countError}]=await Promise.all([
2665 |    db.rpc('count_admin_platform_kpis',{p_project_id:null}),
2666 |    db.from('count_sessions').select('id',{count:'exact',head:true}).in('project_id',projectIds)
2667 |   ]);
2668 |   if(kpiError)throw kpiError;
2669 |   if(countError)throw countError;
2670 |   const platformKpis=Array.isArray(kpiData)?(kpiData[0]||{}):(kpiData||{});
2671 |   platformKpis.total_operations=Number(totalOperations||0);
2672 |   if(requestToken!==state.overviewRequestToken)return;
2673 |   state.platformKpis=platformKpis;
2674 |   const rows=[];let offset=0;const pageSize=500,maxRows=10000;
2675 |   while(true){
2676 |    const {data,error}=await db.from('count_operation_overview')
2677 |     .select('project_id,project_name,project_code,project_status,session_id,operation_name,operation_code,operation_status,planned_start_at,planned_end_at,schedule_timezone,priority,counting_mode,active_products,entry_events,counted_products,counted_locations,active_counters,assigned_members,active_assignments,location_count,last_counted_at,operation_created_at,operation_type,active_teams,active_team_members')
2678 |     .in('project_id',projectIds).order('planned_start_at',{ascending:false}).range(offset,offset+pageSize-1);
2679 |    if(error)throw error;
2680 |    const page=data||[];rows.push(...page);
2681 |    if(rows.length>maxRows)throw new Error('تجاوز عدد العمليات حد القراءة الآمن 10,000 صف؛ لم تُعرض قراءة جزئية للمؤشرات. يلزم تحسين التجميع الخادمي قبل تجاوز هذا الحد.');
2682 |    if(page.length<pageSize)break;
2683 |    offset+=pageSize;
2684 |   }
2685 |   if(requestToken!==state.overviewRequestToken)return;
2686 |   state.platformKpis=platformKpis;
2687 |   state.overviewRows=rows;state.overviewLoadedAt=Date.now();state.overviewError=null;
2688 |   renderAdminOverview();
2689 |  }catch(error){
2690 |   if(requestToken===state.overviewRequestToken){state.overviewError=String(error?.message||error||'تعذر تحميل المؤشرات');renderAdminOverview();}
2691 |   throw error;
2692 |  }
2693 | }
2694 | function renderAdminOverview(){
2695 |  const statusNames={active:'قيد التنفيذ',planned:'مخططة',paused:'متوقفة مؤقتاً',review:'قيد المراجعة',completed:'مكتملة',cancelled:'ملغاة',other:'حالات أخرى'};
2696 |  const statusColors={active:'#16a34a',planned:'#2563eb',paused:'#d97706',review:'#7c3aed',completed:'#0f766e',cancelled:'#dc2626',other:'#64748b'};
2697 |  const projectFilter=$('overviewProjectFilter')?.value||'',statusFilter=$('overviewStatusFilter')?.value||'';
2698 |  const from=$('overviewFrom')?.value||'',to=$('overviewTo')?.value||'';
2699 |  const platformRows=state.overviewRows||[];
2700 |  const rows=platformRows.filter(item=>{
```

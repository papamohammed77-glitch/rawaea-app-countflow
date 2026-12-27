# Operations JS — lifecycle
المصدر `countflow-admin.html`، الرأس 3d61a598b0af5601887159415f80e9eebbee6094.

### الصلاحيات ودورة الحالة والتسوية — L2387–L2601

```js
 function canViewSessionWorkflow(projectId){
  return state.platformOwner||[
   'operation.read','operation.manage','team.read','team.manage','control.read',
   'reconciliation.read','reconciliation.approve','alerts.manage','device.manage'
  ].some(code=>hasProjectPermission(projectId,code));
 }
 function canManageSessionAction(projectId,action){
  if(state.platformOwner)return true;
  const code=({
   start:'operation.manage',pause:'operation.manage',resume:'operation.manage',complete:'operation.manage',reconcile:'operation.manage',
   approve:'reconciliation.approve','generate-recounts':'reconciliation.approve'
  })[action];
  return Boolean(code&&hasProjectPermission(projectId,code));
 }
 function renderSessions(){
  $('sessionTable').innerHTML=state.sessions.length?'<table><thead><tr><th>الجلسة</th><th>الحالة</th><th>تاريخ الإنشاء</th><th>بدء التنفيذ</th><th>الإغلاق</th><th>الإجراءات المتاحة</th></tr></thead><tbody>'+state.sessions.map(session=>{
   const canView=canViewSessionWorkflow(session.project_id),canOperate=hasProjectPermission(session.project_id,'operation.manage');
   let actions=canView?'<button type="button" class="soft" data-session-action="view" data-session-id="'+session.id+'">فتح دورة الجلسة</button>':'—';
   if(canOperate){
    if(session.status==='planned')actions='<button type="button" class="primary" data-session-action="start" data-session-id="'+session.id+'">بدء</button> '+actions;
    else if(session.status==='active')actions='<button type="button" class="soft" data-session-action="pause" data-session-id="'+session.id+'">إيقاف مؤقت</button> <button type="button" class="soft" data-session-action="reconcile" data-session-id="'+session.id+'">احتساب التسوية</button> '+actions;
    else if(session.status==='paused')actions='<button type="button" class="primary" data-session-action="resume" data-session-id="'+session.id+'">استئناف</button> <button type="button" class="soft" data-session-action="reconcile" data-session-id="'+session.id+'">احتساب التسوية</button> '+actions;
    else if(session.status==='review')actions='<button type="button" class="danger" data-session-action="complete" data-session-id="'+session.id+'">إغلاق الجلسة</button> '+actions;
   }
   return '<tr><td>'+esc(session.name)+'</td><td>'+statusPill(session.status)+'</td><td>'+date(session.created_at)+'</td><td>'+date(session.started_at)+'</td><td>'+date(session.closed_at)+'</td><td><div class="actions">'+actions+'</div></td></tr>';
  }).join('')+'</tbody></table>':'<div class="empty">لا توجد جلسات جرد.</div>';
  $('sessionTable').querySelectorAll('[data-session-action]').forEach(button=>button.onclick=()=>runSessionAction(button.dataset.sessionId,button.dataset.sessionAction).catch(error=>fail('تعذر تنفيذ دورة الجلسة',error)));
  if(state.workflowSessionId&&state.sessions.some(session=>session.id===state.workflowSessionId))renderSessionWorkflow();
 }
 async function loadSessionWorkflow(sessionId){
  const session=state.sessions.find(item=>item.id===sessionId);
  if(!session)return notify('جلسة الجرد لم تعد ضمن التكليف المحدد.',true);
  if(!canViewSessionWorkflow(session.project_id))return notify('لا تملك صلاحية عرض هذه الجلسة.',true);
  const flags=projectWorkflowFlags(session.project_id);
  const canReadReconciliation=Boolean(state.platformOwner||flags.operationManage||flags.reconciliationRead||flags.reconciliationApprove||flags.controlRead);
  const canReadTasks=Boolean(state.platformOwner||flags.reconciliationRead||flags.reconciliationApprove||flags.teamManage||flags.controlRead);
  const canReadAlerts=Boolean(state.platformOwner||flags.alertsManage||flags.controlRead);
  const canReadDevices=Boolean(state.platformOwner||flags.deviceManage||flags.teamRead||flags.teamManage||flags.controlRead);
  state.workflowSessionId=sessionId;
  $('sessionWorkflowPanel').classList.remove('hidden');
  $('sessionWorkflowContent').innerHTML='<div class="empty">جار تحميل بيانات دورة الجلسة وفق صلاحيات الحساب…</div>';
  const noRows={data:[],error:null},noRun={data:null,error:null};
  const [run,tasks,alerts,presence,devices]=await Promise.all([
   canReadReconciliation?db.from('count_reconciliation_runs').select('id,project_id,session_id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted,created_at,computed_at,approved_at,entry_count_snapshot').eq('session_id',sessionId).order('run_number',{ascending:false}).limit(1).maybeSingle():Promise.resolve(noRun),
   canReadTasks?db.from('count_recount_tasks').select('id,product_id,location_id,assigned_member_id,status,reason,first_count_quantity,second_count_quantity,variance_percent,created_at,assigned_at,started_at,completed_at,reviewed_at,notes').eq('session_id',sessionId).order('created_at',{ascending:false}).limit(500):Promise.resolve(noRows),
   canReadAlerts?db.from('count_alerts').select('id,alert_type,severity,status,title,details,created_at,acknowledged_at,resolved_at').eq('session_id',sessionId).order('created_at',{ascending:false}).limit(500):Promise.resolve(noRows),
   canReadDevices?db.from('count_presence').select('member_id,device_id,presence_state,last_seen_at,pending_queue_count,pending_queue_digest,queue_reported_at,acknowledged_lifecycle_version,queue_resolution,queue_resolution_reason,queue_resolved_at').eq('session_id',sessionId).order('last_seen_at',{ascending:false}).limit(500):Promise.resolve(noRows),
   canReadDevices?db.from('count_devices').select('member_id,device_id,device_label,platform,app_version,status,last_seen_at,revoked_at').eq('project_id',session.project_id).limit(1000):Promise.resolve(noRows)
  ]);
  for(const [label,result] of [['آخر تسوية',run],['مهام إعادة العد',tasks],['التنبيهات',alerts],['حضور الأجهزة',presence],['سجل الأجهزة',devices]])if(result.error)throw new Error(label+': '+result.error.message);
  state.workflowData={
   session,run:run.data||null,tasks:tasks.data||[],alerts:alerts.data||[],presence:presence.data||[],devices:devices.data||[],
   permissions:{canReadReconciliation,canReadTasks,canReadAlerts,canReadDevices}
  };
  renderSessionWorkflow();
 }
 function alertDetailsSummary(alert){
  const d=alert?.details&&typeof alert.details==='object'?alert.details:{};
  const parts=[];
  const product=d.product_name||d.item_name;
  const location=d.location_name||d.location_code;
  if(product)parts.push('الصنف: '+product);
  if(location)parts.push('الموقع: '+location);
  if(d.quantity!==undefined)parts.push('الكمية: '+d.quantity);
  if(d.threshold!==undefined)parts.push('الحد: '+d.threshold);
  if(d.pending_queue_count!==undefined)parts.push('عمليات تنتظر المزامنة: '+d.pending_queue_count);
  if(d.reason)parts.push('السبب: '+d.reason);
  return parts.join(' · ')||'تفاصيل التنبيه محفوظة في سجل الأحداث.';
 }
 function auditActionLabel(action){
  const labels={
   'device.queue_waived':'توثيق تجاوز مزامنة جهاز',
   'session.device_queue_barrier_requested':'بدء التحقق من مزامنة الأجهزة',
   'session.device_queue_barrier_cancelled':'إلغاء التحقق من مزامنة الأجهزة',
   'reconciliation.approved':'اعتماد التسوية',
   'export.client_balance.ready':'تجهيز ملف الرصيد النهائي',
   'export.ready':'تجهيز ملف نتائج الجرد',
   'alert.acknowledged':'الإقرار بالاطلاع على تنبيه',
   'alert.resolved':'حل تنبيه'
  };
  return labels[action]||'حدث تشغيلي مسجل';
 }
 function auditEntityLabel(type){
  const labels={count_session:'جلسة جرد',count_device_queue:'جهاز',reconciliation_run:'تسوية',count_export:'ملف تصدير',count_alert:'تنبيه',count_member:'عضو',count_product:'صنف'};
  return labels[type]||'سجل';
 }
 function auditDetailsSummary(details){
  const d=details&&typeof details==='object'?details:{},parts=[];
  if(d.reason)parts.push('السبب: '+d.reason);
  if(d.status)parts.push('الحالة: '+statusName(d.status));
  if(d.pending_queue_count!==undefined)parts.push('عمليات معلقة: '+d.pending_queue_count);
  if(d.products!==undefined)parts.push('أصناف: '+d.products);
  if(d.count_events!==undefined)parts.push('عمليات عد: '+d.count_events);
  if(Number(d.images_embedded)>0)parts.push('صور مضمنة: '+d.images_embedded);
  if(d.images_not_embedded!==undefined)parts.push('صور لم تُضمّن: '+d.images_not_embedded);
  if(d.rows!==undefined)parts.push('صفوف: '+d.rows);
  if(d.accepted_rows!==undefined)parts.push('مقبول: '+d.accepted_rows);
  if(d.rejected_rows!==undefined)parts.push('مرفوض: '+d.rejected_rows);
  return parts.join(' · ')||'تم حفظ تفاصيل الحدث في سجل التدقيق.';
 }
 function devicePlatformLabel(platform){if(platform==='android')return 'هاتف Android';if(platform==='ios')return 'هاتف iPhone';if(platform)return 'جهاز كمبيوتر';return 'جهاز غير محدد';}
 function workflowMemberName(id){const m=(state.members||[]).find(x=>x.id===id);return m?.display_name||'عضو غير موجود في القائمة الحالية';}
 function renderSessionWorkflow(){
  const workflow=state.workflowData;
  if(!workflow||!state.sessions.some(item=>item.id===workflow.session.id)){$('sessionWorkflowPanel').classList.add('hidden');return;}
  $('sessionWorkflowPanel').classList.remove('hidden');
  const {session,run,tasks,alerts,presence,devices,permissions}=workflow;
  const canManageOperation=hasProjectPermission(session.project_id,'operation.manage');
  const canManageTeam=hasProjectPermission(session.project_id,'team.manage');
  const canApprove=hasProjectPermission(session.project_id,'reconciliation.approve');
  const canManageAlerts=hasProjectPermission(session.project_id,'alerts.manage');
  const canManageDevices=hasProjectPermission(session.project_id,'device.manage');
  const canReadReconciliation=permissions?.canReadReconciliation===true;
  const canReadTasks=permissions?.canReadTasks===true;
  const canReadAlerts=permissions?.canReadAlerts===true;
  const canReadDevices=permissions?.canReadDevices===true;
  const activeCounters=state.members.filter(member=>memberCanCount(member));
  const openTasks=tasks.filter(task=>!['reviewed','cancelled'].includes(task.status));
  const criticalAlerts=alerts.filter(alert=>alert.severity==='critical'&&['open','acknowledged'].includes(alert.status));
  const deviceMap=new Map(devices.map(device=>[device.member_id+'|'+device.device_id,device]));
  const runHtml=!canReadReconciliation?'<div class="empty">لا تتضمن صلاحيات هذا المستخدم عرض بيانات التسوية.</div>':run
   ?'<div class="grid"><div class="stat"><small>جولة التسوية</small><b>#'+Number(run.run_number)+'</b><small>'+statusPill(run.status)+'</small></div><div class="stat"><small>مواقع دفترية</small><b>'+Number(run.expected_rows||0).toLocaleString('en-US')+'</b></div><div class="stat"><small>معدود</small><b>'+Number(run.counted_rows||0).toLocaleString('en-US')+'</b></div><div class="stat"><small>فروقات / غير معدود</small><b>'+Number(run.variance_rows||0)+' / '+Number(run.uncounted_rows||0)+'</b></div></div><p class="hint">أُنشئت '+date(run.created_at)+' · آخر احتساب '+date(run.computed_at)+' · الاعتماد '+date(run.approved_at)+'</p>'
   :'<div class="empty">لم تُحتسب تسوية لهذه الجلسة بعد.</div>';
  const controls=[];
  if(canManageOperation){
   if(session.status==='planned')controls.push('<button type="button" class="primary" data-session-action="start" data-session-id="'+session.id+'">بدء الجرد</button>');
   if(session.status==='active')controls.push('<button type="button" class="soft" data-session-action="pause" data-session-id="'+session.id+'">إيقاف الجلسة مؤقتاً</button>');
   else if(session.status==='paused')controls.push('<button type="button" class="soft" data-session-action="resume" data-session-id="'+session.id+'">استئناف الجلسة</button>');
   if(session.status==='active'||session.status==='paused')controls.push('<button type="button" class="soft" data-session-action="reconcile" data-session-id="'+session.id+'">احتساب جولة تسوية</button>');
   if(session.status==='review'&&run?.status==='approved')controls.push('<button type="button" class="danger" data-session-action="complete" data-session-id="'+session.id+'">إغلاق الجلسة نهائياً</button>');
  }
  if(canApprove&&run?.status==='computed'&&session.status!=='completed')controls.push('<button type="button" class="soft" data-session-action="generate-recounts" data-session-id="'+session.id+'">إنشاء مهام إعادة العد للفروقات</button>');
  if(canApprove&&run?.status==='computed'&&session.status==='paused')controls.push('<button type="button" class="primary" data-session-action="approve" data-session-id="'+session.id+'">اعتماد التسوية وتجميد العد</button>');
  else if(canApprove&&run?.status==='computed'&&session.status==='active')controls.push('<span class="hint">يجب إيقاف الجلسة مؤقتاً وإتمام إقرار طوابير الأجهزة قبل اعتماد التسوية.</span>');
  const taskHtml=!canReadTasks?'<div class="empty">لا تتضمن صلاحيات هذا المستخدم عرض مهام إعادة العد.</div>':tasks.length?'<div class="tablewrap"><table><thead><tr><th>الصنف / الموقع</th><th>الحالة</th><th>السبب</th><th>المندوب</th><th>الأعداد</th><th>الإجراء</th></tr></thead><tbody>'+tasks.map(task=>{
   const assignOptions=canManageTeam?'<select id="workflowTaskAssignee-'+task.id+'"><option value="">اختر مندوباً</option>'+activeCounters.map(member=>'<option value="'+member.id+'" '+(member.id===task.assigned_member_id?'selected':'')+'>'+esc(member.display_name)+'</option>').join('')+'</select>':'';
   let action='';
   if(['pending','assigned','escalated'].includes(task.status)&&canManageTeam)action=assignOptions+' <button type="button" class="soft" data-task-assign="'+task.id+'">إسناد / تغيير المندوب</button>';
   else if(task.status==='completed'&&canApprove)action='<button type="button" class="soft" data-task-review="'+task.id+'" data-decision="accept">قبول</button> <button type="button" class="soft" data-task-review="'+task.id+'" data-decision="repeat">إعادة</button> <button type="button" class="danger" data-task-review="'+task.id+'" data-decision="cancel">إلغاء</button>';
   else action='<span class="hint">'+((canManageTeam||canApprove)?'لا يوجد إجراء متاح لهذه الحالة':'عرض فقط')+'</span>';
   const product=state.products.find(item=>item.id===task.product_id);
   const location=state.locations.find(item=>item.id===task.location_id);
   return '<tr><td>'+esc(product?.name||product?.sku||'صنف')+'<span class="sub">'+esc((location?.code||'')+' · '+(location?.name||'موقع غير معروف'))+'</span></td><td>'+statusPill(task.status)+'</td><td>'+esc(task.reason)+'</td><td>'+esc(workflowMemberName(task.assigned_member_id))+'</td><td>'+esc(task.first_count_quantity??'—')+' / '+esc(task.second_count_quantity??'—')+'</td><td><div class="actions">'+action+'</div></td></tr>';
  }).join('')+'</tbody></table></div>':'<div class="empty">لا توجد مهام إعادة عد بعد.</div>';
  const alertHtml=!canReadAlerts?'<div class="empty">لا تتضمن صلاحيات هذا المستخدم عرض التنبيهات.</div>':alerts.length?'<div class="tablewrap"><table><thead><tr><th>التنبيه</th><th>الخطورة</th><th>الحالة</th><th>التوقيت</th><th>الإجراء</th></tr></thead><tbody>'+alerts.map(alert=>{
   let action='';
   if(alert.status==='open'&&canManageAlerts)action='<button type="button" class="soft" data-alert-action="'+alert.id+'" data-target="acknowledged">إقرار بالاطلاع</button> ';
   if(['open','acknowledged'].includes(alert.status)&&canManageAlerts)action+='<button type="button" class="danger" data-alert-action="'+alert.id+'" data-target="resolved">حل التنبيه</button>';
   if(!action)action='<span class="hint">'+(canManageAlerts?'لا يوجد إجراء':'عرض فقط')+'</span>';
   return '<tr><td>'+esc(alert.title)+'<span class="sub">'+esc(alertTypeLabel(alert.alert_type))+' · '+esc(alertDetailsSummary(alert))+'</span></td><td>'+statusPill(alert.severity)+'</td><td>'+statusPill(alert.status)+'</td><td>'+date(alert.created_at)+'</td><td>'+action+'</td></tr>';
  }).join('')+'</tbody></table></div>':'<div class="empty">لا توجد تنبيهات مسجلة.</div>';
  const deviceHtml=!canReadDevices?'<div class="empty">لا تتضمن صلاحيات هذا المستخدم عرض حالة الأجهزة.</div>':presence.length?'<div class="tablewrap"><table><thead><tr><th>المندوب / الجهاز</th><th>الحضور</th><th>عمليات لم تتم مزامنتها</th><th>حالة المزامنة</th><th>قرار المعالجة</th></tr></thead><tbody>'+presence.map(person=>{
   const device=deviceMap.get(person.member_id+'|'+person.device_id)||{};
   const ack=Number(person.pending_queue_count)===0&&Number(person.acknowledged_lifecycle_version)===Number(session.sync_barrier_version);
   const waived=person.queue_resolution==='waived';
   const stateLabel=waived?'تجاوز موثق':ack?'مؤكد وخالٍ':'ينتظر المزامنة / التأكيد';
   const action=canManageDevices&&!ack&&!waived?'<button type="button" class="danger" data-device-waive="'+person.member_id+'" data-device-id="'+esc(person.device_id)+'">تجاوز موثق (قد تفقد عمليات)</button>':'';
   return '<tr><td>'+esc(workflowMemberName(person.member_id))+'<span class="sub">'+esc(device.device_label||'جهاز المندوب')+' · '+esc(devicePlatformLabel(device.platform))+' · '+esc(statusName(device.status))+'</span></td><td>'+esc(statusName(person.presence_state))+'<span class="sub">'+date(person.last_seen_at)+'</span></td><td>'+Number(person.pending_queue_count||0)+' عملية<span class="sub">آخر تحديث '+date(person.queue_reported_at)+'</span></td><td>'+statusPill(stateLabel)+'</td><td>'+action+(waived?'<small class="sub">'+esc(person.queue_resolution_reason||'')+'</small>':'')+'</td></tr>';
  }).join('')+'</tbody></table></div>':'<div class="empty">لا توجد أجهزة أبلغت عن حضور لهذه الجلسة. أي جهاز شارك في عمليات العد يجب أن يقر بطابوره قبل الإغلاق.</div>';
  const generateControls=canApprove&&run?.status==='computed'&&session.status!=='completed'
   ?'<div class="fields">'+(canManageTeam?'<div class="field"><label>إسناد المهام الجديدة إلى (اختياري)</label><select id="workflowGenerateAssignee"><option value="">تركها دون إسناد</option>'+activeCounters.map(member=>'<option value="'+member.id+'">'+esc(member.display_name)+'</option>').join('')+'</select></div>':'')+'<div class="field"><label>أقل نسبة فرق لإعادة العد (%)</label><input id="workflowMinVariance" type="number" min="0" step="0.01" value="0"></div></div>':'';
  const writeScopes=[];
  if(canManageOperation)writeScopes.push('إدارة العملية');
  if(canManageTeam)writeScopes.push('إدارة الفريق');
  if(canApprove)writeScopes.push('اعتماد المطابقة وإعادة العد');
  if(canManageAlerts)writeScopes.push('إدارة التنبيهات');
  if(canManageDevices)writeScopes.push('إدارة الأجهزة');
  const hasAnyWrite=writeScopes.length>0;
  const workflowHeading=hasAnyWrite?'إدارة دورة الجلسة':'مراقبة دورة الجلسة';
  const workflowPermission=hasAnyWrite?'الصلاحيات المتاحة: '+writeScopes.join(' · ')+'.':'وضع القراءة فقط · لا توجد صلاحيات كتابة ممنوحة لهذا المستخدم في هذه المهمة.';
  const deviceBarrierNote=canManageDevices?'تجاوز جهاز لا يستجيب يتطلب سبباً موثقاً وقد يؤدي إلى فقد عمليات لم تصل بعد.':'يجب إقرار طوابير جميع أجهزة العد قبل اعتماد التسوية وإغلاق الجلسة.';
  $('sessionWorkflowContent').innerHTML='<div class="headrow"><div><h3>'+workflowHeading+': '+esc(session.name)+'</h3><p class="hint">'+workflowPermission+' · حالة الجلسة '+statusPill(session.status)+'</p></div><button type="button" class="soft" id="refreshSessionWorkflow">تحديث البيانات</button></div>'+runHtml+'<div class="actions">'+controls.join(' ')+'</div>'+generateControls+'<div class="divider"></div><div class="panel"><h3>مهام إعادة العد ('+(canReadTasks?openTasks.length:'—')+' مفتوحة)</h3>'+taskHtml+'</div><div class="panel"><h3>التنبيهات ('+(canReadAlerts?criticalAlerts.length:'—')+' حرجة مفتوحة / مُقَر بها)</h3>'+alertHtml+'</div><div class="panel"><h3>مزامنة أجهزة المندوبين قبل اعتماد التسوية والإغلاق</h3><p class="hint">لا تُعتمد التسوية ولا تُغلق الجلسة حتى يؤكد كل جهاز إتمام مزامنة عملياته بعد آخر تحديث للجلسة. '+deviceBarrierNote+'</p>'+deviceHtml+'</div>';
  $('refreshSessionWorkflow').onclick=()=>loadSessionWorkflow(session.id).catch(error=>fail('تعذر تحديث دورة الجلسة',error));
  $('sessionWorkflowContent').querySelectorAll('[data-session-action]').forEach(button=>button.onclick=()=>runSessionAction(button.dataset.sessionId,button.dataset.sessionAction).catch(error=>fail('تعذر تنفيذ الإجراء',error)));
  $('sessionWorkflowContent').querySelectorAll('[data-task-assign]').forEach(button=>button.onclick=()=>assignRecountTask(button.dataset.taskAssign).catch(error=>fail('تعذر إسناد إعادة العد',error)));
  $('sessionWorkflowContent').querySelectorAll('[data-task-review]').forEach(button=>button.onclick=()=>reviewRecountTask(button.dataset.taskReview,button.dataset.decision).catch(error=>fail('تعذر مراجعة إعادة العد',error)));
  $('sessionWorkflowContent').querySelectorAll('[data-alert-action]').forEach(button=>button.onclick=()=>setAlertStatus(button.dataset.alertAction,button.dataset.target).catch(error=>fail('تعذر تحديث التنبيه',error)));
  $('sessionWorkflowContent').querySelectorAll('[data-device-waive]').forEach(button=>button.onclick=()=>waiveDeviceQueue(session.id,button.dataset.deviceWaive,button.dataset.deviceId).catch(error=>fail('تعذر تسجيل تجاوز طابور الجهاز',error)));
 }
 async function runSessionAction(sessionId,action){
  const s=state.sessions.find(x=>x.id===sessionId);if(!s)return notify('جلسة الجرد غير موجودة.',true);
  if(action==='view')return loadSessionWorkflow(sessionId);
  if(!canManageSessionAction(s.project_id,action))return notify('لا تملك الصلاحية اللازمة لتنفيذ هذا الإجراء.',true);
  if(action==='start'||action==='pause'||action==='resume'||action==='complete'){
   const target={start:'active',pause:'paused',resume:'active',complete:'completed'}[action];
   const messages={start:'بدء الجرد سيفتح التسجيل للمندوبين المصرح لهم. متابعة؟',pause:'إيقاف الجلسة سيمنع تسجيل العد الجديد مؤقتاً ويطلب تأكيد طوابير الأجهزة. متابعة؟',resume:'استئناف الجلسة سيفتح التسجيل مجدداً ويزيد إصدار حاجز المزامنة. متابعة؟',complete:'الإغلاق نهائي ويمنع إدخال أي عد جديد. لا يمكن التراجع عنه من التطبيق. هل تأكدت من التسوية وأجهزة المندوبين؟'};
   if(!await confirmAction(messages[action],{title:'تأكيد تغيير حالة الجلسة',confirmText:'متابعة'}))return;
   const {data,error}=await db.rpc('count_transition_session',{p_session_id:sessionId,p_target_status:target});
   if(error)throw error;
   notify('تم تحديث حالة الجلسة إلى '+statusName(target)+'.');
  }else if(action==='reconcile'){
   if(!await confirmAction('سيتم إنشاء جولة تسوية جديدة من بيانات العد الحالية دون ترحيل مخزون أو قيود محاسبية. متابعة؟',{title:'تأكيد احتساب التسوية',confirmText:'احتساب التسوية'}))return;
   const {data,error}=await db.rpc('count_reconcile_session',{p_session_id:sessionId});
   if(error)throw error;
   notify('اكتمل احتساب جولة التسوية: '+data);
  }else if(action==='approve'){
   const w=state.workflowData;if(!w?.run)return notify('لا توجد جولة تسوية للاعتماد.',true);
   if(!await confirmAction('سيتم اعتماد آخر تسوية وتجميد العد. يشترط اكتمال المواقع ومراجعة مهام إعادة العد والتنبيهات وإقرار طوابير الأجهزة. متابعة؟',{title:'اعتماد التسوية وتجميد العد',confirmText:'اعتماد التسوية'}))return;
   const {data,error}=await db.rpc('count_approve_reconciliation',{p_run_id:w.run.id});
   if(error)throw error;
   notify('تم اعتماد التسوية والدخول إلى مرحلة المراجعة النهائية.');
  }else if(action==='generate-recounts'){
   const w=state.workflowData;if(!w?.run||w.run.status!=='computed')return notify('يجب أن تكون أحدث تسوية محسوبة وغير معتمدة.',true);
   const selected=$('workflowGenerateAssignee')?.value||null;
   const threshold=Number($('workflowMinVariance')?.value||0);
   if(!Number.isFinite(threshold)||threshold<0)return notify('أدخل نسبة فرق صحيحة.',true);
   if(!await confirmAction('إنشاء مهام إعادة العد للصفوف ذات الفروقات أو غير المعدودة؟',{title:'إنشاء مهام إعادة العد',confirmText:'إنشاء المهام'}))return;
   const {data,error}=await db.rpc('count_generate_recount_tasks',{p_run_id:w.run.id,p_assigned_member_id:selected,p_min_variance_percent:threshold});
   if(error)throw error;
   notify('تم إنشاء مهام إعادة العد: '+Number(data?.created_tasks||0));
  }
  await loadProjectData();
  await loadGlobalOperations();
  if(state.allSessions.some(x=>x.id===sessionId))await selectOperation(sessionId);
 }
```

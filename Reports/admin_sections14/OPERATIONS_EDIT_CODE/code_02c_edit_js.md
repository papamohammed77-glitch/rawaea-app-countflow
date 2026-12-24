# JavaScript — workflow action handlers

## Transitions, reconciliation, recount, alert/device actions
Source: `countflow-admin.html:2719-2808`

```javascript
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
  if(state.allSessions.some(x=>x.id===sessionId))await openOperationEdit(sessionId);
 }
 async function assignRecountTask(taskId){
  if(!hasProjectPermission(state.workflowData?.session?.project_id,'team.manage'))return notify('لا تملك صلاحية إسناد مهام إعادة العد.',true);
  const select=$('workflowTaskAssignee-'+taskId),memberId=select?.value;
  if(!memberId)return notify('اختر مندوباً نشطاً لإسناد إعادة العد.',true);
  const {error}=await db.rpc('count_assign_recount_task',{p_task_id:taskId,p_member_id:memberId});
  if(error)throw error;
  notify('تم إسناد مهمة إعادة العد إلى المندوب المحدد.');
  await loadSessionWorkflow(state.workflowSessionId);
 }
 async function reviewRecountTask(taskId,decision){
  if(!hasProjectPermission(state.workflowData?.session?.project_id,'reconciliation.approve'))return notify('لا تملك صلاحية مراجعة مهام إعادة العد.',true);
  const notes=await promptReason('اكتب سبب قرار مراجعة إعادة العد (10 أحرف على الأقل):',{title:'سبب قرار مراجعة إعادة العد'});
  if(notes===null)return;
  if(notes.trim().length<10)return notify('سبب المراجعة يجب ألا يقل عن 10 أحرف.',true);
  const labels={accept:'قبول نتيجة إعادة العد',repeat:'طلب إعادة عد جديدة',cancel:'إلغاء مهمة إعادة العد'};
  if(!await confirmAction('تأكيد '+labels[decision]+'؟',{title:'مراجعة إعادة العد',confirmText:'تأكيد القرار'}))return;
  const {data,error}=await db.rpc('count_review_recount_task',{p_task_id:taskId,p_decision:decision,p_note:notes.trim()});
  if(error)throw error;
  notify('تم تحديث نتيجة مراجعة إعادة العد.');
  await loadSessionWorkflow(state.workflowSessionId);
 }
 async function setAlertStatus(alertId,target){
  if(!hasProjectPermission(state.workflowData?.session?.project_id,'alerts.manage'))return notify('لا تملك صلاحية تحديث التنبيهات.',true);
  let note=null;
  if(target==='resolved'){
   note=await promptReason('اكتب سبب حل التنبيه (10 أحرف على الأقل):',{title:'سبب حل التنبيه'});
   if(note===null)return;
   if(note.trim().length<10)return notify('سبب الحل يجب ألا يقل عن 10 أحرف.',true);
   if(!await confirmAction('هل تؤكد حل التنبيه؟',{title:'تأكيد حل التنبيه',confirmText:'حل التنبيه'}))return;
  }
  const {data,error}=await db.rpc('count_set_alert_status',{p_alert_id:alertId,p_target_status:target,p_note:note});
  if(error)throw error;
  notify(target==='resolved'?'تم حل التنبيه وتسجيل السبب.':'تم الإقرار بالاطلاع على التنبيه.');
  await loadSessionWorkflow(state.workflowSessionId);
 }
 async function waiveDeviceQueue(sessionId,memberId,deviceId){
  const session=state.sessions.find(item=>item.id===sessionId);
  if(!session||!hasProjectPermission(session.project_id,'device.manage'))return notify('لا تملك صلاحية تجاوز مزامنة أجهزة الجرد.',true);
  const reason=await promptReason('تجاوز طابور الجهاز قد يعني فقد عمليات عد لم تصل إلى الخادم. اكتب سبباً موثقاً (10 أحرف على الأقل):',{title:'سبب تجاوز طابور الجهاز'});
  if(reason===null)return;
  if(reason.trim().length<10)return notify('سبب التجاوز يجب ألا يقل عن 10 أحرف.',true);
  if(!await confirmAction('تحذير: هذا لا يستعيد العمليات المحلية ولا يحذفها. إنه يسجل قرار المستخدم المخوّل بقبول خطر فقد عمليات لم تصل بعد. تأكيد؟',{title:'تجاوز حاجز مزامنة الجهاز',confirmText:'تسجيل التجاوز'}))return;
  const {data,error}=await db.rpc('count_waive_device_queue',{p_session_id:sessionId,p_member_id:memberId,p_device_id:deviceId,p_reason:reason.trim()});
  if(error)throw error;
  notify('تم تسجيل التجاوز في سجل التدقيق مع إبقاء عدد وبصمة الطابور.');
  await loadSessionWorkflow(sessionId);
 }
 async function loadGlobalRows(table,columns,projectIds,orderColumn){
  const result=[];const chunkSize=80,pageSize=500;
  for(let i=0;i<projectIds.length;i+=chunkSize){const ids=projectIds.slice(i,i+chunkSize);let offset=0;
   while(true){const {data,error}=await db.from(table).select(columns).in('project_id',ids).order(orderColumn,{ascending:false}).order('id',{ascending:true}).range(offset,offset+pageSize-1);if(error)throw error;const page=data||[];result.push(...page);if(page.length<pageSize)break;offset+=pageSize;}
  }
  return result;
 }
```

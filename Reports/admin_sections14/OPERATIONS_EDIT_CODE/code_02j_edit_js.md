# JavaScript — saveOperationEdit and deleteOperationEdit

## Sequential Save path
Source: `countflow-admin.html:4229-4294`

```javascript
 async function saveOperationEdit(event){
  event.preventDefault();
  if(!state.operationEditMode)return notify('اضغط «تعديل» أولاً قبل حفظ التغييرات.',true);
  const session=state.operationEditSession;if(!session)return notify('لا توجد عملية محددة للتعديل.',true);
  const assignmentOnly=!state.platformOwner;
  if(assignmentOnly&&!canSetOperationSupervisor(session.project_id)&&!state.operationEditAssignedSupervisor)return notify('لا تملك صلاحية إدارة إسناد هذه العملية.',true);
  const form=event.currentTarget,name=assignmentOnly?session.name:$('operationEditsessionName').value.trim(),notes=assignmentOnly?(session.instructions||''):$('operationEditsessionInstructions').value.trim();
  if(!assignmentOnly&&!name)return notify('اسم العملية مطلوب.',true);
  const selectedTeams=new Set([...$('operationEditsessionTeams').selectedOptions].map(option=>option.value).filter(Boolean));
  const selectedSupervisorMemberId=$('operationEditSupervisor').value||null;
  const canChangeSupervisor=state.platformOwner||canSetOperationSupervisor(session.project_id);
   const supervisorChanged=canChangeSupervisor&&(session.supervisor_member_id||null)!==selectedSupervisorMemberId;
  if(supervisorChanged&&selectedSupervisorMemberId&&!((state.allMembers||[]).some(member=>member.id===selectedSupervisorMemberId&&member.project_id===session.project_id&&memberCanSupervise(member))))
   return notify('المشرف المحدد ليس عضوية مشرف نشطة وصالحة لهذا المشروع.',true);
  setBusy(form,true);
  try{
   if(!assignmentOnly){
    const branchId=$('operationEdittaskBranchLocation').value||session.branch_location_id;
    const clientId=(state.projects||[]).find(row=>row.id===session.project_id)?.client_id;
    const startDate=$('operationEditsessionStart').value||operationEditFormatLocalDate(session.planned_start_at);
    const {error:baseError}=await db.rpc('count_update_operation_v1',{
     p_session_id:session.id,p_name:name,p_branch_id:branchId,p_client_id:clientId,
     p_start_date:startDate,p_notes:notes||null
    });
    if(baseError)throw baseError;
   }
   if(!assignmentOnly&&session.status==='planned'){
    const endValue=$('operationEditsessionEnd').value;
    const {error:settingsError}=await db.rpc('count_update_operation_settings_v1',{
     p_session_id:session.id,p_site_location_id:$('operationEdittaskSiteLocation').value||null,
     p_operation_code:$('operationEditsessionOperationCode').value.trim().toUpperCase()||null,
     p_operation_type:$('operationEditsessionOperationType').value,
     p_planned_end_at:endValue?new Date(endValue).toISOString():null,
     p_timezone:$('operationEditsessionTimezone').value,p_priority:Number($('operationEditsessionPriority').value),
     p_counting_mode:$('operationEditsessionMode').value,p_show_expected_quantity:$('operationEditsessionShowExpected').checked,
     p_capture_images:$('operationEditsessionCaptureImages').checked,p_require_images:$('operationEditsessionRequireImages').checked,
     p_allow_unknown_products:$('operationEditsessionAllowUnknown').checked
    });
    if(settingsError)throw settingsError;
   }
   if(supervisorChanged){
    const {data:supervisorResult,error:supervisorError}=await db.rpc('count_set_session_supervisor',{
     p_session_id:session.id,p_supervisor_member_id:selectedSupervisorMemberId
    });
    if(supervisorError)throw supervisorError;
    session.supervisor_member_id=supervisorResult?.supervisor_member_id??selectedSupervisorMemberId;
    for(const row of [state.allSessions,state.sessions]){
     const cached=(row||[]).find(item=>item.id===session.id);
     if(cached)cached.supervisor_member_id=session.supervisor_member_id;
    }
    if(state.selectedSession?.id===session.id)state.selectedSession.supervisor_member_id=session.supervisor_member_id;
   }
   const canManage=operationEditCanAssignTeam(session.project_id);
   if(canManage&&['planned','active','paused','review'].includes(session.status)){
    for(const id of state.operationEditTeamSnapshot)if(!selectedTeams.has(id)){
     const result=await db.rpc('count_team_unassign_from_session',{p_team_id:id,p_session_id:session.id});if(result.error)throw result.error;
    }
    for(const id of selectedTeams)if(!state.operationEditTeamSnapshot.has(id)){
     const result=await db.rpc('count_team_assign_to_session',{p_team_id:id,p_session_id:session.id});if(result.error)throw result.error;
    }
   }
   notify('تم حفظ تعديلات العملية والفريق.');state.operationEditSession=null;
   activateTab('operations');await loadGlobalOperations();
  }catch(error){fail('تعذر حفظ كل التغييرات. قد تكون بعض الخطوات قد حُفظت قبل الخطأ؛ أعد فتح العملية لمراجعة الحالة قبل إعادة المحاولة.',error);}
  finally{setBusy(form,false);}
 }
```

## Guarded delete
Source: `countflow-admin.html:4295-4312`

```javascript
 async function deleteOperationEdit(){
  const session=state.operationEditSession;if(!session)return;
  if(!state.platformOwner)return notify('حذف العملية متاح لمالك المنصة فقط.',true);
  if(session.status!=='planned')return notify('لا يمكن حذف عملية بدأت أو أُغلقت.',true);
  if(!await confirmAction('سيتم حذف العملية المخططة فقط إذا لم يكن لها أي سجل عد أو رصيد متوقع أو فريق أو بيانات مرتبطة. لا يمكن حذف العمليات ذات التاريخ التشغيلي.',{title:'حذف العملية',confirmText:'حذف العملية'}))return;
  try{
   const {data,error}=await db.rpc('count_delete_operation_v1',{p_session_id:session.id});if(error)throw error;
   notify(data?.deleted?'تم حذف العملية المخططة الخالية من السجلات.':'لم تؤكد قاعدة البيانات حذف العملية.');
   if(data?.deleted){state.operationEditSession=null;activateTab('operations');await loadGlobalOperations();}
  }catch(error){fail('رفضت قاعدة البيانات الحذف لحماية السجلات المرتبطة',error);}
 }

 async function loadAudit(){
  if(!state.project)return;
  return withTableSkeletons([['auditTable',5,5]],async()=>{
   const {data,error}=await db.from('count_audit_log').select('id,actor_id,action,entity_type,entity_id,details,created_at').eq('project_id',state.project.id).order('created_at',{ascending:false}).limit(100);
   if(error){$('auditTable').innerHTML='<div class="empty">تعذر تحميل سجل الأحداث. حاول تحديث الصفحة.</div>';return;}
   $('auditTable').innerHTML=(data||[]).length?'<table><thead><tr><th>التوقيت</th><th>الحدث</th><th>الكيان</th><th>تفاصيل</th><th>المنفذ</th></tr></thead><tbody>'+data.map(x=>'<tr><td>'+date(x.created_at)+'</td><td>'+esc(auditActionLabel(x.action))+'</td><td>'+esc(auditEntityLabel(x.entity_type))+'<span class="sub">—</span></td><td>'+esc(auditDetailsSummary(x.details))+'</td><td>مستخدم مخوّل</td></tr>').join('')+'</tbody></table>':'<div class="empty">لا توجد أحداث مسجلة.</div>';
```

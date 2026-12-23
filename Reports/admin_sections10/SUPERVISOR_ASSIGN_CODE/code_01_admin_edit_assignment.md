# Admin — Operation Edit assignment path

Source `countflow-admin.html`, blob `fb267cf8fef491a319b9d306c3d97a9cb061aa5e`.

## Edit form lines 854–865

```html
    <section id="tab-operation-edit" class="section">
     <div class="headrow"><div><h2>تعديل العملية</h2><p id="operationEditMeta" class="hint">تعديل بيانات العملية وإسناد فرقها وأفرادها.</p></div><div class="actions"><button id="operationEditBack" type="button" class="soft">← العودة إلى العمليات</button><button id="operationEditDelete" type="button" class="danger">حذف العملية</button></div></div>
     <div class="panel"><p id="operationEditNotice" class="hint" role="status" aria-live="polite"></p><form id="operationEditForm">
       <div class="fields cf-operation-create-essential">
        <div class="field"><label for="operationEdittaskClient">العميل</label><select id="operationEdittaskClient" required></select></div>
        <div class="field"><label for="operationEditsessionName">اسم العملية</label><input id="operationEditsessionName" required maxlength="160" placeholder="مثال: جرد يناير 2027 - فرع المعادي"></div>
        <div class="field"><label for="operationEdittaskBranchLocation">الفرع</label><select id="operationEdittaskBranchLocation" required><option value="">اختر الفرع</option></select></div>
        <div class="field"><label for="operationEditsessionStart">تاريخ البداية</label><input id="operationEditsessionStart" type="date" required></div>
        <div class="field"><label for="operationEditsessionTeams">الفريق</label><select id="operationEditsessionTeams" class="cf-team-select" multiple size="3"></select><small class="hint">اختر فريقاً واحداً أو أكثر. يمكنك إسناد أفراد إضافيين من الخيارات المتقدمة.</small></div>
        <div class="field"><label for="operationEditSupervisor">المشرف المسؤول عن العملية</label><select id="operationEditSupervisor"><option value="">لا يوجد مشرف محدد</option></select><small class="hint">اختر مشرفاً نشطاً من عضويات هذا المشروع؛ سيظهر له التكليف في تطبيق المشرف بعد حفظ التعديلات.</small></div>
       </div>
       <p id="operationEdittaskWorkspaceNotice" class="hint" role="status" aria-live="polite">اختر فرعاً مسجلاً للعميل قبل حفظ المهمة.</p>
```

## Eligibility helpers lines 1386–1400

```javascript
 function memberCanSupervise(member){
  if(!member||member.status!=='active')return false;
  const full=(state.allMembers||[]).find(x=>x.id===member.id)||member;
  const permissions=new Set(full.application_permissions||[]);
  return permissions.has('app.supervisor.access')
    &&permissions.has('team.manage')
    &&permissions.has('operation.read');
 }
 function canSetOperationSupervisor(projectId){
  if(state.platformOwner)return true;
  const actor=(state.allMembers||[]).find(x=>x.project_id===projectId&&x.user_id===state.user?.id&&x.status==='active');
  const permissions=new Set(actor?.application_permissions||[]);
  return Boolean(actor&&permissions.has('app.admin.access')&&!permissions.has('app.supervisor.access')
    &&state.memberManageProjects?.has(projectId)&&state.operationManageProjects?.has(projectId));
 }
```

## Open/save operation Edit lines 4132–4270

```javascript
 async function openOperationEdit(sessionId){
  if(!state.platformOwner)return notify('تعديل العمليات متاح لمالك المنصة فقط.',true);
  const session=(state.allSessions||[]).find(row=>row.id===sessionId)||(state.sessions||[]).find(row=>row.id===sessionId);
  if(!session)return notify('العملية غير موجودة في النطاق الحالي.',true);
  const project=(state.projects||[]).find(row=>row.id===session.project_id);
  if(!project)return notify('تعذر تحديد مساحة بيانات العملية.',true);
  state.project=project;if($('projectPicker'))$('projectPicker').value=project.id;
  try{await loadProjectData();await loadTeams(project.id);}catch(error){fail('تعذر تحميل بيانات العملية والفريق',error);return;}
  const [links,assignments]=await Promise.all([
   db.from('count_session_teams').select('id,team_id,status').eq('project_id',project.id).eq('session_id',session.id),
   db.from('count_assignments').select('id,member_id,location_id,status').eq('session_id',session.id).is('location_id',null)
  ]);
  if(links.error)throw links.error;if(assignments.error)throw assignments.error;
  const teamLinks=(links.data||[]).filter(row=>row.status==='active');
  const linkIds=teamLinks.map(row=>row.id);
  const snapshots=linkIds.length?await db.from('count_session_team_members').select('assignment_id,member_id,assignment_origin,status').in('session_team_id',linkIds):{data:[],error:null};
  if(snapshots.error)throw snapshots.error;
  const teamAssignmentIds=new Set((snapshots.data||[]).filter(row=>row.assignment_origin==='team_created').map(row=>row.assignment_id).filter(Boolean));
  const currentTeams=new Set(teamLinks.map(row=>row.team_id));
  const currentMembers=new Set((assignments.data||[]).filter(row=>!teamAssignmentIds.has(row.id)&&['assigned','active'].includes(row.status)).map(row=>row.member_id));
  state.operationEditSession=session;
  state.operationEditCurrentTeams=new Set(currentTeams);
  state.operationEditCurrentManualMembers=new Set(currentMembers);
  state.operationEditCurrentMembers=new Set(currentMembers);
  state.operationEditTeamSnapshot=new Set(currentTeams);
  state.operationEditMemberSnapshot=new Set(currentMembers);
  const client=(state.clients||[]).find(row=>row.id===project.client_id);
  $('operationEdittaskClient').innerHTML='<option value="'+esc(project.client_id)+'">'+esc(client?.name||project.name)+' · '+esc(client?.code||project.code||'')+'</option>';
  $('operationEdittaskClient').value=project.client_id||'';
  $('operationEdittaskClient').disabled=true;
  operationEditSetField('operationEditsessionName',session.name||'');
  operationEditFillLocations(session.branch_location_id,session.site_location_id);
  operationEditSetField('operationEditsessionStart',operationEditFormatLocalDate(session.planned_start_at));
  operationEditSetField('operationEditsessionEnd',session.planned_end_at?operationEditFormatLocalDate(session.planned_end_at)+'T'+new Date(session.planned_end_at).toISOString().slice(11,16):'');
  operationEditSetField('operationEditsessionOperationType',session.operation_type||'full_inventory');
  operationEditSetField('operationEditsessionOperationCode',session.operation_code||'');
  operationEditSetField('operationEditsessionTimezone',session.schedule_timezone||'Africa/Cairo');
  operationEditSetField('operationEditsessionPriority',String(session.priority??3));
  operationEditSetField('operationEditsessionMode',session.counting_mode||'mixed');
  operationEditSetField('operationEditsessionInstructions',session.instructions||'');
  operationEditSetField('operationEditsessionShowExpected',session.show_expected_quantity===true);
  operationEditSetField('operationEditsessionCaptureImages',session.capture_images!==false);
  operationEditSetField('operationEditsessionRequireImages',session.require_images===true);
  operationEditSetField('operationEditsessionAllowUnknown',session.allow_unknown_products===true);
  operationEditPopulateSelectableRows(project.id,currentTeams,currentMembers);
  const supervisorSelect=$('operationEditSupervisor');
  const supervisorCandidates=(state.allMembers||[]).filter(member=>member.project_id===project.id&&memberCanSupervise(member));
  const hasCurrentSupervisor=supervisorCandidates.some(member=>member.id===session.supervisor_member_id);
  const unavailableCurrentSupervisor=session.supervisor_member_id&&!hasCurrentSupervisor
   ?'<option value="'+esc(session.supervisor_member_id)+'" disabled>المشرف الحالي غير متاح أو لم تعد عضويته مؤهلة</option>':'';
  supervisorSelect.innerHTML='<option value="">لا يوجد مشرف محدد</option>'+unavailableCurrentSupervisor+supervisorCandidates.map(member=>'<option value="'+esc(member.id)+'">'+esc(member.display_name||member.username||'مشرف')+' · '+esc(member.username||'')+'</option>').join('');
  supervisorSelect.value=session.supervisor_member_id||'';
  supervisorSelect.disabled=!canSetOperationSupervisor(project.id)||!['planned','active','paused','review'].includes(session.status);
  const canEditSettings=session.status==='planned';
  $('operationEditMeta').textContent=(session.name||'عملية')+' · '+operationPreviewStatusLabel(session.status)+' · '+(canEditSettings?'كل الحقول المتاحة قابلة للتحرير':'بدأ العد؛ الحقول البنيوية والإعدادات مقفلة للحفاظ على سجل العد');
  $('operationEditNotice').textContent=canEditSettings
   ?'العميل ومساحة بياناته ثابتان. يمكن تحديث بيانات العملية وإسناد الفرق والأفراد.'
   :'بدأت هذه العملية بالفعل. يمكن تعديل الاسم والتعليمات فقط؛ الفرع وموعد البداية والإعدادات لا تتغير بعد بدء العد. يمكن مراجعة الفريق وفق الصلاحيات الحالية.';
  $('operationEditDelete').disabled=session.status!=='planned';
  const lockIds=['operationEdittaskBranchLocation','operationEdittaskSiteLocation','operationEditsessionStart','operationEditsessionEnd',
   'operationEditsessionOperationType','operationEditsessionOperationCode','operationEditsessionTimezone','operationEditsessionPriority',
   'operationEditsessionMode','operationEditsessionShowExpected','operationEditsessionCaptureImages','operationEditsessionRequireImages','operationEditsessionAllowUnknown'];
  lockIds.forEach(id=>{if($(id))$(id).disabled=!canEditSettings;});
  if(!canEditSettings){$('operationEditsessionTeams').disabled=true;$('operationEditsessionTeam').disabled=true;}
  $('operationEdittaskBranchLocation').addEventListener('change',()=>operationEditFillLocations($('operationEdittaskBranchLocation').value,''));
  activateTab('operation-edit');
 }
 async function saveOperationEdit(event){
  event.preventDefault();
  if(!state.platformOwner)return notify('حفظ تعديل العملية متاح لمالك المنصة فقط.',true);
  const session=state.operationEditSession;if(!session)return notify('لا توجد عملية محددة للتعديل.',true);
  const form=event.currentTarget,name=$('operationEditsessionName').value.trim(),notes=$('operationEditsessionInstructions').value.trim();
  if(!name)return notify('اسم العملية مطلوب.',true);
  const selectedTeams=new Set([...$('operationEditsessionTeams').selectedOptions].map(option=>option.value).filter(Boolean));
  const selectedMembers=new Set([...$('operationEditsessionTeam').selectedOptions].map(option=>option.value).filter(Boolean));
  const selectedSupervisorMemberId=$('operationEditSupervisor').value||null;
  const supervisorChanged=(session.supervisor_member_id||null)!==selectedSupervisorMemberId;
  if(supervisorChanged&&selectedSupervisorMemberId&&!((state.allMembers||[]).some(member=>member.id===selectedSupervisorMemberId&&member.project_id===session.project_id&&memberCanSupervise(member))))
   return notify('المشرف المحدد ليس عضوية مشرف نشطة وصالحة لهذا المشروع.',true);
  for(const id of selectedMembers){
   const member=(state.members||[]).find(row=>row.id===id);
   if(member&&!memberCanCount(member))return notify('أحد الأفراد المحددين لا يملك صلاحية تسجيل العد.',true);
  }
  setBusy(form,true);
  try{
   const branchId=$('operationEdittaskBranchLocation').value||session.branch_location_id;
   const clientId=(state.projects||[]).find(row=>row.id===session.project_id)?.client_id;
   const startDate=$('operationEditsessionStart').value||operationEditFormatLocalDate(session.planned_start_at);
   const {error:baseError}=await db.rpc('count_update_operation_v1',{
    p_session_id:session.id,p_name:name,p_branch_id:branchId,p_client_id:clientId,
    p_start_date:startDate,p_notes:notes||null
   });
   if(baseError)throw baseError;
   if(session.status==='planned'){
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
   const canManage=Boolean(state.platformOwner||state.memberManageProjects?.has(session.project_id));
   if(canManage&&['planned','active','paused','review'].includes(session.status)){
    for(const id of state.operationEditTeamSnapshot)if(!selectedTeams.has(id)){
     const result=await db.rpc('count_team_unassign_from_session',{p_team_id:id,p_session_id:session.id});if(result.error)throw result.error;
    }
    for(const id of selectedTeams)if(!state.operationEditTeamSnapshot.has(id)){
     const result=await db.rpc('count_team_assign_to_session',{p_team_id:id,p_session_id:session.id});if(result.error)throw result.error;
    }
    for(const id of state.operationEditMemberSnapshot)if(!selectedMembers.has(id)){
     const result=await db.rpc('count_remove_member_from_session',{p_session_id:session.id,p_member_id:id});if(result.error)throw result.error;
    }
    for(const id of selectedMembers)if(!state.operationEditMemberSnapshot.has(id)){
     const result=await db.rpc('count_assign_member_to_session',{p_session_id:session.id,p_member_id:id});if(result.error)throw result.error;
    }
   }
   notify('تم حفظ تعديلات العملية والفريق.');state.operationEditSession=null;
   activateTab('operations');await loadGlobalOperations();
  }catch(error){fail('تعذر حفظ التعديلات كاملة؛ راجع سجل العملية قبل إعادة المحاولة',error);}
  finally{setBusy(form,false);}
 }
```

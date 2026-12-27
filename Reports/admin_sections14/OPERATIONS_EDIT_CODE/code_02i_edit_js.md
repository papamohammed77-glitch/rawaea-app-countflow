# JavaScript — openOperationEdit

## Load, permission gates, field population and Edit page composition
Source: `countflow-admin.html:4112-4228`

```javascript
async function openOperationEdit(sessionId){
  let session=(state.allSessions||[]).find(row=>row.id===sessionId)||(state.sessions||[]).find(row=>row.id===sessionId);
  if(!session)return notify('العملية غير موجودة في النطاق الحالي.',true);
  const project=(state.projects||[]).find(row=>row.id===session.project_id);
  if(!project)return notify('تعذر تحديد مساحة بيانات العملية.',true);
  const assignmentOnly=!state.platformOwner;
  const actor=(state.allMembers||[]).find(member=>member.project_id===project.id&&member.user_id===state.user?.id&&member.status==='active');
  const assignedSupervisor=Boolean(actor&&actor.id===session.supervisor_member_id);
  if(assignmentOnly&&!canSetOperationSupervisor(project.id)&&!assignedSupervisor&&!canViewSessionWorkflow(project.id))return notify('لا تملك صلاحية فتح هذه العملية؛ يلزم إسناد المشرف أو صلاحية المراقبة.',true);
  if(!['planned','active','paused','review'].includes(session.status)&&assignmentOnly)return notify('هذه العملية مغلقة ولا تقبل تعديل الإسناد.',true);
  state.operationEditAssignedSupervisor=assignedSupervisor;
  state.project=project;if($('projectPicker'))$('projectPicker').value=project.id;
  try{
   await loadProjectData();await loadTeams(project.id,{skipPlatformKpi:true});
   const refreshedSession=(state.sessions||[]).find(row=>row.id===session.id);
   if(!refreshedSession)throw new Error('OPERATION_REFRESH_NOT_FOUND');
   session={...session,...refreshedSession};
  }catch(error){fail('تعذر تحميل بيانات العملية والفريق',error);return;}
  const [links,assignments]=await Promise.all([
   db.from('count_session_teams').select('id,team_id,status').eq('project_id',project.id).eq('session_id',session.id),
   db.from('count_assignments').select('id,member_id,location_id,status').eq('session_id',session.id).is('location_id',null)
  ]);
  if(links.error)throw links.error;if(assignments.error)throw assignments.error;
  const teamLinks=(links.data||[]).filter(row=>row.status==='active');
  const linkIds=teamLinks.map(row=>row.id);
  const snapshots=linkIds.length?await db.from('count_session_team_members').select('session_team_id,assignment_id,member_id,assignment_origin,status').in('session_team_id',linkIds):{data:[],error:null};
  if(snapshots.error)throw snapshots.error;
  const teamAssignmentIds=new Set((snapshots.data||[]).filter(row=>['assigned','active','paused'].includes(row.status)).map(row=>row.assignment_id).filter(Boolean));
  const currentTeams=new Set(teamLinks.map(row=>row.team_id));
  const currentMembers=new Set((assignments.data||[]).filter(row=>!teamAssignmentIds.has(row.id)&&['assigned','active'].includes(row.status)).map(row=>row.member_id));
  state.operationEditSession=session;
   state.operationEditAssignedSupervisor=Boolean(actor&&actor.id===session.supervisor_member_id);
  state.operationEditCurrentTeams=new Set(currentTeams);
  state.operationEditCurrentManualMembers=new Set(currentMembers);
  state.operationEditCurrentMembers=new Set(currentMembers);
  state.operationEditTeamSnapshot=new Set(currentTeams);
  state.operationEditMemberSnapshot=new Set(currentMembers);
   const client=(state.clients||[]).find(row=>row.id===project.client_id);
   $('operationEditClientName').textContent='العميل: '+(client?.name||project.name||'—')+(client?.code?' · '+client.code:'');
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
  operationEditSetField('operationEditsessionAllowUnknown',session.allow_unknown_products!==false);
  operationEditPopulateSelectableRows(project.id,currentTeams);
  const supervisorSelect=$('operationEditSupervisor');
  const supervisorCandidates=(state.allMembers||[]).filter(member=>member.project_id===project.id&&memberCanSupervise(member));
  const hasCurrentSupervisor=supervisorCandidates.some(member=>member.id===session.supervisor_member_id);
  const unavailableCurrentSupervisor=session.supervisor_member_id&&!hasCurrentSupervisor
   ?'<option value="'+esc(session.supervisor_member_id)+'" disabled>المشرف الحالي غير متاح أو لم تعد عضويته مؤهلة</option>':'';
  supervisorSelect.innerHTML='<option value="">لا يوجد مشرف محدد</option>'+unavailableCurrentSupervisor+supervisorCandidates.map(member=>'<option value="'+esc(member.id)+'">'+esc(member.display_name||member.username||'مشرف')+' · '+esc(member.username||'')+'</option>').join('');
  supervisorSelect.value=session.supervisor_member_id||'';
  const canEditAssignments=['planned','active','paused','review'].includes(session.status);
  supervisorSelect.disabled=!canSetOperationSupervisor(project.id)||!canEditAssignments;
  const updateSupervisorEditStatus=()=>{
   const selectedId=supervisorSelect.value||null;
   const selectedMember=(state.allMembers||[]).find(member=>member.id===selectedId);
   $('operationEditSupervisorStatus').textContent=selectedId
    ?'سيتم إسناد العملية إلى: '+(selectedMember?.display_name||selectedMember?.username||'المشرف المحدد')+' عند حفظ التعديلات.'
    :(session.supervisor_member_id?'سيتم إلغاء تكليف المشرف الحالي عند حفظ التعديلات.':'لا يوجد مشرف محدد لهذه العملية.');
   $('operationEditClearSupervisor').disabled=!canSetOperationSupervisor(project.id)||!canEditAssignments||!selectedId;
  };
  supervisorSelect.onchange=updateSupervisorEditStatus;
  $('operationEditClearSupervisor').onclick=()=>{supervisorSelect.value='';updateSupervisorEditStatus();};
  updateSupervisorEditStatus();
  operationEditRenderAllSmartPickers();
  const canManageTeam=Boolean(state.platformOwner||state.memberManageProjects?.has(project.id));
  $('operationEditsessionTeams').disabled=!canManageTeam||!canEditAssignments;
  const canEditSettings=session.status==='planned';
  $('operationEditMeta').textContent=(session.name||'عملية')+' · '+operationPreviewStatusLabel(session.status)+' · '+(canEditSettings?'كل الحقول المتاحة قابلة للتحرير':'بدأ العد؛ الحقول البنيوية والإعدادات مقفلة للحفاظ على سجل العد');
  $('operationEditNotice').textContent=canEditSettings
   ?'العميل ومساحة بياناته ثابتان. يمكن تحديث بيانات العملية وإسناد الفرق والأفراد.'
   :'بدأت هذه العملية بالفعل. الحقول البنيوية والإعدادات مقفلة، لكن يمكنك إدارة المشرف وفريق العدادات ما دامت العملية قابلة للإسناد.';
  const statusText=operationPreviewStatusLabel(session.status);
  $('operationEditTitle').textContent=assignmentOnly?'إدارة العملية':'تعديل العملية';
  $('operationEditStatus').textContent=statusText;
  $('operationEditBasicSection').classList.toggle('hidden',false);
  ['operationEditsessionName','operationEdittaskBranchLocation','operationEditsessionStart'].forEach(id=>{const el=$(id);if(el)el.required=!assignmentOnly;});
  $('operationEditoperationCreateAdvanced').classList.toggle('hidden',assignmentOnly||!canEditSettings);
  $('operationEditDangerZone').classList.toggle('hidden',assignmentOnly||session.status!=='planned');
  $('operationEditDelete').classList.toggle('hidden',assignmentOnly||session.status!=='planned');
  const lockIds=['operationEdittaskBranchLocation','operationEdittaskSiteLocation','operationEditsessionStart','operationEditsessionEnd',
   'operationEditsessionOperationType','operationEditsessionOperationCode','operationEditsessionTimezone','operationEditsessionPriority',
   'operationEditsessionMode','operationEditsessionShowExpected','operationEditsessionCaptureImages','operationEditsessionRequireImages','operationEditsessionAllowUnknown'];
  lockIds.forEach(id=>{if($(id))$(id).disabled=!canEditSettings||assignmentOnly;});
  if(assignmentOnly){
   ['operationEditsessionName','operationEditsessionInstructions'].forEach(id=>{if($(id))$(id).disabled=true;});
   $('operationEditNotice').textContent='صلاحيتك الحالية تسمح بإدارة الإسناد فقط. بيانات العملية وإعداداتها غير قابلة للتعديل من هذا الحساب.';
  }else $('operationEditNotice').textContent=canEditSettings
   ?'يمكنك تعديل بيانات العملية، ثم تنظيم فريق التنفيذ. الإعدادات المتقدمة اختيارية.'
   :'بدأت العملية أو دخلت المراجعة؛ بياناتها البنيوية المقفلة لا تتغير، ويظل مسموحاً تعديل الاسم والتعليمات والإسناد وفق الصلاحيات.';
  $('operationEditMeta').textContent=(session.name||'عملية')+' · '+statusText;
  if(!canEditAssignments){$('operationEditsessionTeams').disabled=true;$('operationEditClearSupervisor').disabled=true;}
  ['operationEditSupervisorSearch','operationEditTeamsSearch'].forEach(id=>{if($(id))$(id).disabled=!canEditAssignments||(!state.platformOwner&&!canManageTeam);});
  state.operationEditAssignmentOnly=assignmentOnly;
   state.selectedSession=session;state.workflowSessionId=session.id;
   $('operationEditPreview').onclick=()=>openOperationPreview(session.id).catch(error=>fail('تعذر فتح معاينة العملية',error));
   $('operationEdittaskBranchLocation').onchange=()=>operationEditFillLocations($('operationEdittaskBranchLocation').value,'');
   const canReadKpi=Boolean(state.platformOwner||state.memberManageProjects?.has(project.id)||state.operationManageProjects?.has(project.id)||state.operationEditAssignedSupervisor);
   $('operationTeamKpiOpen').hidden=!canReadKpi;
   const showWorkflow=!state.operationEditAssignedSupervisor&&canViewSessionWorkflow(project.id);
    $('sessionWorkflowPanel').classList.toggle('hidden',!showWorkflow);
   $('operationImportPanel').classList.toggle('hidden',assignmentOnly);
   $('operationExportPanel').classList.toggle('hidden',assignmentOnly);
   activateTab('operation-edit');
   operationEditSetMode(false);
   await Promise.all([loadOperationTeam(),loadOperationMetrics(),loadOperationImportHistory(),loadOperationExportHistory(),loadOperationReconciliation(),showWorkflow?loadSessionWorkflow(session.id):Promise.resolve()]);
  }
```

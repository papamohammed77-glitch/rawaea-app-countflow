# Operations JS — creation forms and bindings
المصدر `countflow-admin.html`، الرأس 3d61a598b0af5601887159415f80e9eebbee6094.

### تهيئة أول مشروع/عملية — L5537–L5544

```js
 $('projectForm').addEventListener('submit',async e=>{e.preventDefault();const f=e.currentTarget;setBusy(f,true);try{
  const clientId=state.platformOwner?$('projectClient').value:state.clientId;if(!clientId)throw new Error('اختر العميل أولاً.');const toIso=id=>$(id).value?new Date($(id).value).toISOString():null;
  const payload={p_client_id:clientId,p_project_name:$('projectName').value.trim(),p_project_code:$('projectCode').value.trim().toUpperCase(),p_operation_name:$('operationName').value.trim(),p_operation_code:$('operationCode').value.trim().toUpperCase()||null,p_branch_name:$('branchName').value.trim(),p_branch_code:$('branchCode').value.trim().toUpperCase(),p_planned_start_at:toIso('operationStart'),p_planned_end_at:toIso('operationEnd'),p_timezone:$('operationTimezone').value,p_priority:Number($('operationPriority').value),p_counting_mode:$('operationMode').value,p_show_expected_quantity:$('showExpectedQuantity').checked,p_capture_images:$('captureImages').checked,p_require_images:$('requireImages').checked,p_allow_unknown_products:$('allowUnknownProducts').checked,p_instructions:$('operationInstructions').value.trim()||null};
  payload.p_operation_type=$('operationType').value;
  const {data,error}=await db.rpc('count_create_operation_with_teams',{...payload,p_operation_type:payload.p_operation_type,p_team_ids:[]});if(error)throw error;const projectId=data.project_id,sessionId=data.session_id;
  notify('تم إنشاء المشروع والعملية والفرع في معاملة واحدة.');f.reset();$('captureImages').checked=true;$('operationMode').value='mixed';$('operationTimezone').value='Africa/Cairo';$('operationPriority').value='3';$('operationType').value='full_inventory';
  state.project=null;state.selectedSession=null;await loadProjects();state.project=state.projects.find(p=>p.id===projectId)||state.project;$('projectPicker').value=state.project?.id||'';await loadProjectData();await loadGlobalOperations();await selectOperation(sessionId);
 }catch(err){fail('تعذر إنشاء المشروع والعملية',err);}finally{setBusy(f,false);}});
```
### خيارات العميل والفرع والفريق وفتح المودال — L5642–L5705

```js
 function renderOperationCreateOptions(){
  const clientId=$('taskClient')?.value||state.clientId;
  const workspace=resolveClientWorkspace(clientId);
  if(workspace){state.project=workspace;$('projectPicker').value=workspace.id;}
  renderTaskLocationOptions();
  const members=(state.members||[]).filter(m=>memberCanCount(m));
  const keepMembers=[...($('sessionTeam').selectedOptions||[])].map(x=>x.value);
  $('sessionTeam').innerHTML=members.length?members.map(m=>'<option value="'+esc(m.id)+'" '+(keepMembers.includes(m.id)?'selected':'')+'>'+esc(m.display_name)+' · '+esc(m.username)+' · '+esc(roleName(m.role,m.role_id))+'</option>').join():'<option value="" disabled>لا يوجد أفراد جاهزون بعد</option>';
  const keepTeams=[...($('sessionTeams').selectedOptions||[])].map(x=>x.value);
  const teams=(state.teamRows||[]).filter(t=>t.project_id===workspace?.id&&t.status==='active');
  $('sessionTeams').innerHTML=teams.length?teams.map(t=>'<option value="'+esc(t.team_id)+'" '+(keepTeams.includes(t.team_id)?'selected':'')+'>'+esc(t.team_name)+' · '+esc(t.team_code)+' · '+Number(t.active_members||0)+' عضو</option>').join():'<option value="" disabled>لا توجد فرق جاهزة لهذه المساحة</option>';
  const canManage=Boolean(workspace&&state.memberManageProjects?.has(workspace.id));
  $('sessionTeams').disabled=!canManage;$('sessionTeam').disabled=!canManage;
  const notice=$('taskWorkspaceNotice');
  if(clientHasAmbiguousWorkspaces(clientId)){
   notice.textContent='لدى هذا العميل أكثر من مساحة بيانات تاريخية. لم ندمجها أو نغيّرها؛ يلزم تحديد المساحة الأساسية قبل إنشاء مهام جديدة.';
   notice.dataset.state='warning';
  }else if(workspace){
   notice.textContent='ستُستخدم مساحة بيانات العميل الحالية وأصنافها ومواقعها؛ لن تُنشأ نسخة جديدة من الأصناف، ويمكن إسناد الفرق الحالية.';
   notice.dataset.state='ready';
  }else{
   notice.textContent='هذه أول مهمة للعميل؛ ستُنشأ مساحة بياناته معها. بعد الحفظ يمكنك إنشاء الفرق وإسناد أعضائها للمهمة. لا تُنشأ بيانات عند إغلاق النافذة.';
   notice.dataset.state='info';
  }
 }
 async function openOperationCreateModal(){
  const activeClients=state.clients.filter(c=>c.status==='active');
  if(!activeClients.length){
   notify(state.platformOwner?'أنشئ عميلاً نشطاً من دليل العملاء أولاً.':'لا يوجد عميل نشط مرتبط بهذا الحساب.',true);
   if(state.platformOwner)activateTab('clients');
   return;
  }
  const preferredClientId=state.platformOwner
    ?(activeClients.some(c=>c.id===state.clientId)?state.clientId:activeClients[0].id)
    :state.clientId;
  if(!preferredClientId||!activeClients.some(c=>c.id===preferredClientId))return notify('لا يوجد عميل نشط متاح لإنشاء مهمة.',true);
  $('taskClient').innerHTML=activeClients.map(c=>'<option value="'+esc(c.id)+'">'+esc(c.name)+' · '+esc(c.code)+'</option>').join();
  $('taskClient').value=preferredClientId;
  $('taskClient').disabled=!state.platformOwner;
  const workspace=resolveClientWorkspace(preferredClientId);
  state.project=workspace||null;
  if(workspace){
   $('projectPicker').value=workspace.id;
   try{await loadProjectData();await loadTeams(workspace.id);}
   catch(e){fail('تعذر تحميل بيانات العميل وفريقه',e);return;}
  }else{
   clearProjectViews();state.project=null;
   await loadTeams().catch(e=>console.warn('[CountFlow Admin] team options not loaded',e));
  }
  renderOperationCreateOptions();
  $('operationCreateModal').classList.remove('hidden');
  $('sessionName').focus({preventScroll:true});
 }
 function closeOperationCreateModal(){$('operationCreateModal').classList.add('hidden');}
 $('closeOperationCreateModalTop').onclick=closeOperationCreateModal;
 $('closeOperationCreateModal').onclick=closeOperationCreateModal;
 $('openSessionCreateFromTab').onclick=openOperationCreateModal;
 $('operationCreateModal').addEventListener('click',e=>{if(e.target===$('operationCreateModal'))closeOperationCreateModal();});
 $('taskBranchLocation').addEventListener('change',renderTaskLocationOptions);
 $('manageTaskClientLocations').onclick=async()=>{const clientId=$('taskClient').value;closeOperationCreateModal();try{await openClientLocations(clientId,{forTask:true});await openOperationCreateModal();}catch(error){fail('تعذر إدارة فروع العميل',error);}};
 $('taskClient').addEventListener('change',async()=>{
  const workspace=resolveClientWorkspace($('taskClient').value);
  state.project=workspace||null;
  try{
```
### أزرار الإنشاء والتحديث والتفاصيل والتصدير — L5712–L5745

```js
  $('newOperationButton').onclick=()=>{state.operationOverviewSessionIds=null;activateTab('operations');renderGlobalOperations();openOperationCreateModal();};

 $('overviewNewOperation').onclick=()=>{state.operationOverviewSessionIds=null;activateTab('operations');renderGlobalOperations();openOperationCreateModal();};
 
 
 $('overviewTeamDetailsClose').onclick=()=>{
  const dialog=$('overviewTeamDetailsModal');dialog.classList.add('hidden');dialog.setAttribute('aria-hidden','true');$('overviewTeamDetails').focus();
 };
 $('overviewTeamDetailsModal').addEventListener('click',event=>{
  if(event.target===$('overviewTeamDetailsModal'))$('overviewTeamDetailsClose').click();
 });
 document.addEventListener('keydown',event=>{
  const dialog=$('overviewTeamDetailsModal');
  if(event.key==='Escape'&&!dialog.classList.contains('hidden'))$('overviewTeamDetailsClose').click();
 });
 $('overviewMonth').addEventListener('change',renderAdminOverview);
 $('refreshOperations').onclick=()=>loadGlobalOperations().then(()=>notify('تم تحديث جميع عمليات الجرد والمستخدمين')).catch(e=>fail('تعذر التحديث',e));
 ['operationTypeFilter','operationFrom','operationTo'].forEach(id=>$(id).addEventListener('change',()=>{state.operationOverviewSessionIds=null;state.operationPage=1;renderGlobalOperations();}));
 $('resetOperationFilters').onclick=()=>{state.operationOverviewSessionIds=null;['operationSearch','operationStatus','operationTypeFilter','operationFrom','operationTo'].forEach(id=>$(id).value='');state.operationPage=1;renderGlobalOperations();};
 $('operationSearch').addEventListener('input',()=>{state.operationOverviewSessionIds=null;state.operationPage=1;renderGlobalOperations();});
 $('operationStatus').addEventListener('change',()=>{state.operationOverviewSessionIds=null;state.operationPage=1;renderGlobalOperations();});
 $('operationDetailClose').onclick=()=>{state.operationRecentRequestToken++;state.operationMemberKpisRequestToken++;closeOperationTeamKpiModal();state.selectedSession=null;state.workflowSessionId=null;state.workflowData=null;$('operationDetail').classList.add('hidden');$('sessionWorkflowPanel').classList.add('hidden');};
 $('refreshOperationRecent').onclick=()=>loadOperationRecentEntries().catch(e=>fail('تعذر تحديث سجل العد',e));
 $('operationEntriesPrev').onclick=()=>{if(state.operationEntryPage>0){state.operationEntryPage--;loadOperationRecentEntries().catch(e=>fail('تعذر تحميل صفحة الأصناف',e));}};
 $('operationEntriesNext').onclick=()=>{state.operationEntryPage++;loadOperationRecentEntries().catch(e=>fail('تعذر تحميل صفحة الأصناف',e));};
 $('operationAssignMember').onclick=operationAssignMember;
 $('operationAssignTeam').onclick=operationAssignTeam;
 $('operationAssignSupervisor').onclick=operationAssignSupervisor;
 $('operationClearSupervisor').onclick=operationClearSupervisor;
 
 $('previewOperation').onclick=previewOperation;
 $('exportOperationXlsx').onclick=()=>downloadOperationExport('xlsx');
 $('exportClientBalance').onclick=()=>{if(!state.selectedSession||state.selectedSession.status!=='completed')return notify('تصدير نتائج العميل متاح بعد إغلاق المهمة واعتماد التسوية.',true);downloadOperationExport('xlsx','client_balance');};
 $('exportOperationCsv').onclick=()=>downloadOperationExport('csv');
```
### اعتماد نموذج المهمة — L5793–L5835

```js
 $('sessionForm').addEventListener('submit',async e=>{
  e.preventDefault();
  const clientId=$('taskClient').value;
  const client=state.clients.find(c=>c.id===clientId&&c.status==='active');
  if(!client)return notify('اختر عميلاً نشطاً صالحاً.',true);
  if(clientHasAmbiguousWorkspaces(clientId))return notify('لا يمكن إنشاء المهمة حتى تُحدد مساحة البيانات الأساسية للعميل؛ لم ندمج المساحات القديمة.',true);
  const startValue=$('sessionStart').value,endValue=$('sessionEnd').value;
  if(!startValue)return notify('حدد موعد بداية المهمة.',true);
  if(endValue&&new Date(endValue)<=new Date(startValue))return notify('موعد النهاية يجب أن يكون بعد موعد البداية.',true);
  const selectedMemberIds=[...$('sessionTeam').selectedOptions].map(o=>o.value).filter(Boolean);
  const selectedTeamIds=[...$('sessionTeams').selectedOptions].map(o=>o.value).filter(Boolean);
  if(selectedMemberIds.some(id=>!memberCanCount(state.members.find(m=>m.id===id))))return notify('يتضمن الاختيار فرداً لا يملك صلاحية تسجيل العد.',true);
  const form=e.currentTarget;setBusy(form,true);
  try{
   const toIso=id=>$(id).value?new Date($(id).value).toISOString():null;
   const payload={
    p_client_id:clientId,p_name:$('sessionName').value.trim(),p_branch_location_id:$('taskBranchLocation').value,p_site_location_id:$('taskSiteLocation').value||null,
    p_planned_start_at:toIso('sessionStart'),p_team_ids:selectedTeamIds,p_member_ids:selectedMemberIds,
    p_operation_code:$('sessionOperationCode').value.trim().toUpperCase()||null,p_operation_type:$('sessionOperationType').value,
    p_planned_end_at:toIso('sessionEnd'),p_timezone:$('sessionTimezone').value,p_priority:Number($('sessionPriority').value),
    p_counting_mode:$('sessionMode').value,p_show_expected_quantity:$('sessionShowExpected').checked,
    p_capture_images:$('sessionCaptureImages').checked,p_require_images:$('sessionRequireImages').checked,
    p_allow_unknown_products:$('sessionAllowUnknown').checked,p_instructions:$('sessionInstructions').value.trim()||null
   };
   const {data,error}=await db.rpc('count_create_task_for_client_v3',payload);
   if(error)throw error;
   const created=Array.isArray(data)?(data[0]||{}):(data||{});
   const sessionId=created.session_id,projectId=created.project_id;
   if(!sessionId||!projectId)throw new Error('لم تُرجع قاعدة البيانات معرف المهمة ومساحة العميل المنشأة.');
   form.reset();
   $('sessionCaptureImages').checked=true;$('sessionMode').value='mixed';$('sessionTimezone').value='Africa/Cairo';$('sessionPriority').value='3';$('sessionOperationType').value='full_inventory';
   closeOperationCreateModal();
   await loadClients();await loadProjects();
   state.project=state.projects.find(p=>p.id===projectId)||null;
   if(state.project){$('projectPicker').value=projectId;await loadProjectData();await loadTeams(projectId);}
   await loadGlobalOperations();await selectOperation(sessionId);
   const available=Number(created.client_products_available||0),attached=Number(created.client_products_attached||0),backfilled=Number(created.client_products_backfilled||0),already=Number(created.client_products_already_linked||0);
   const catalogSummary=available
    ? ' تم تجهيز '+available.toLocaleString('ar-EG')+' صنف من دليل العميل ('+(attached+backfilled).toLocaleString('ar-EG')+' ربط جديد، '+already.toLocaleString('ar-EG')+' موجود مسبقاً).'
    : ' لا توجد أصناف نشطة مرتبطة بالعميل بعد؛ يمكن استيرادها من تبويب الأصناف.';
   notify('تم إنشاء المهمة والفرع وإسناد الفريق داخل معاملة واحدة.'+catalogSummary+' لم تُسجل أي كميات أو حركة مخزون.');
  }catch(err){fail('تعذر إنشاء المهمة',err);}
  finally{setBusy(form,false);}
```

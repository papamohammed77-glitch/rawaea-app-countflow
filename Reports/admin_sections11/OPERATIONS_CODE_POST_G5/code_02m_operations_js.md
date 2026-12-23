# Operation create options, modal and launch actions

**Source:** `countflow-admin.html` — lines 6320–6428.

```javascript
006320 |   const workspaces=state.projects.filter(p=>p.client_id===clientId);
006321 |   if(workspaces.length===1)return workspaces[0];
006322 |   if(!client||!workspaces.length)return null;
006323 |   const canonical=('CF-CLIENT-'+String(client.code||'CLIENT').replace(/[^A-Za-z0-9_-]/g,'').toUpperCase()).slice(0,40);
006324 |   return workspaces.find(p=>p.code===canonical)||null;
006325 |  }
006326 |  function clientHasAmbiguousWorkspaces(clientId){
006327 |   const client=state.clients.find(c=>c.id===clientId);
006328 |   const workspaces=state.projects.filter(p=>p.client_id===clientId);
006329 |   if(workspaces.length<=1)return false;
006330 |   const canonical=('CF-CLIENT-'+String(client?.code||'CLIENT').replace(/[^A-Za-z0-9_-]/g,'').toUpperCase()).slice(0,40);
006331 |   return !workspaces.some(p=>p.code===canonical);
006332 |  }
006333 |  function renderTaskLocationOptions(){
006334 |   const branchInput=$('taskBranchLocation'),siteSelect=$('taskSiteLocation'),hint=$('taskSiteHint');
006335 |   if(!branchInput||!siteSelect||!hint)return;
006336 |   const locations=state.locations||[],branches=locations.filter(x=>x.location_type==='branch');
006337 |   const previous=branchInput.value,selectedSite=siteSelect.value;
006338 |   branchInput.innerHTML='<option value="">اختر الفرع</option>'+branches.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.name)+(x.code?' · '+esc(x.code):'')+'</option>').join('');
006339 |   if(branches.some(x=>x.id===previous))branchInput.value=previous;
006340 |   const branch=branches.find(x=>x.id===branchInput.value);
006341 |   siteSelect.innerHTML='<option value="">كامل الفرع</option>';
006342 |   if(!branch){siteSelect.disabled=true;hint.textContent=branches.length?'اختر الفرع أولاً.':'لا توجد فروع مسجلة لهذا العميل؛ أضف فرعاً من تبويب العملاء.';return;}
006343 |   const children=locations.filter(x=>x.parent_id===branch.id&&['site','store','warehouse'].includes(x.location_type));
006344 |   siteSelect.innerHTML='<option value="">كامل الفرع</option>'+children.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.name)+' · '+esc(locationTypeName(x.location_type))+(x.code?' · '+esc(x.code):'')+'</option>').join('');
006345 |   siteSelect.disabled=!children.length;if(children.some(x=>x.id===selectedSite))siteSelect.value=selectedSite;
006346 |   hint.textContent=children.length?'يمكن تحديد موقع داخل الفرع أو تنفيذ الجرد على مستوى الفرع بالكامل.':'لا توجد مواقع فرعية لهذا الفرع؛ سيشمل التكليف الفرع بالكامل.';
006347 |  }
006348 |  function renderOperationCreateOptions(){
006349 |   const clientId=$('taskClient')?.value||state.clientId;
006350 |   const workspace=resolveClientWorkspace(clientId);
006351 |   if(workspace){state.project=workspace;$('projectPicker').value=workspace.id;}
006352 |   renderTaskLocationOptions();
006353 |   const members=(state.members||[]).filter(m=>memberCanCount(m));
006354 |   const keepMembers=[...($('sessionTeam').selectedOptions||[])].map(x=>x.value);
006355 |   $('sessionTeam').innerHTML=members.length?members.map(m=>'<option value="'+esc(m.id)+'" '+(keepMembers.includes(m.id)?'selected':'')+'>'+esc(m.display_name)+' · '+esc(m.username)+' · '+esc(roleName(m.role,m.role_id))+'</option>').join():'<option value="" disabled>لا يوجد أفراد جاهزون بعد</option>';
006356 |   const keepTeams=[...($('sessionTeams').selectedOptions||[])].map(x=>x.value);
006357 |   const teams=(state.teamRows||[]).filter(t=>t.project_id===workspace?.id&&t.status==='active');
006358 |   $('sessionTeams').innerHTML=teams.length?teams.map(t=>'<option value="'+esc(t.team_id)+'" '+(keepTeams.includes(t.team_id)?'selected':'')+'>'+esc(t.team_name)+' · '+esc(t.team_code)+' · '+Number(t.active_members||0)+' عضو</option>').join():'<option value="" disabled>لا توجد فرق جاهزة لهذه المساحة</option>';
006359 |   const canManage=Boolean(workspace&&state.memberManageProjects?.has(workspace.id));
006360 |   $('sessionTeams').disabled=!canManage;$('sessionTeam').disabled=!canManage;
006361 |   const notice=$('taskWorkspaceNotice');
006362 |   if(clientHasAmbiguousWorkspaces(clientId)){
006363 |    notice.textContent='لدى هذا العميل أكثر من مساحة بيانات تاريخية. لم ندمجها أو نغيّرها؛ يلزم تحديد المساحة الأساسية قبل إنشاء مهام جديدة.';
006364 |    notice.dataset.state='warning';
006365 |   }else if(workspace){
006366 |    notice.textContent='ستُستخدم مساحة بيانات العميل الحالية وأصنافها ومواقعها؛ لن تُنشأ نسخة جديدة من الأصناف، ويمكن إسناد الفرق الحالية.';
006367 |    notice.dataset.state='ready';
006368 |   }else{
006369 |    notice.textContent='هذه أول مهمة للعميل؛ ستُنشأ مساحة بياناته معها. بعد الحفظ يمكنك إنشاء الفرق وإسناد أعضائها للمهمة. لا تُنشأ بيانات عند إغلاق النافذة.';
006370 |    notice.dataset.state='info';
006371 |   }
006372 |  }
006373 |  async function openOperationCreateModal(){
006374 |   const activeClients=state.clients.filter(c=>c.status==='active');
006375 |   if(!activeClients.length){
006376 |    notify(state.platformOwner?'أنشئ عميلاً نشطاً من دليل العملاء أولاً.':'لا يوجد عميل نشط مرتبط بهذا الحساب.',true);
006377 |    if(state.platformOwner)activateTab('clients');
006378 |    return;
006379 |   }
006380 |   const preferredClientId=state.platformOwner
006381 |     ?(activeClients.some(c=>c.id===state.clientId)?state.clientId:activeClients[0].id)
006382 |     :state.clientId;
006383 |   if(!preferredClientId||!activeClients.some(c=>c.id===preferredClientId))return notify('لا يوجد عميل نشط متاح لإنشاء مهمة.',true);
006384 |   $('taskClient').innerHTML=activeClients.map(c=>'<option value="'+esc(c.id)+'">'+esc(c.name)+' · '+esc(c.code)+'</option>').join();
006385 |   $('taskClient').value=preferredClientId;
006386 |   $('taskClient').disabled=!state.platformOwner;
006387 |   const workspace=resolveClientWorkspace(preferredClientId);
006388 |   state.project=workspace||null;
006389 |   if(workspace){
006390 |    $('projectPicker').value=workspace.id;
006391 |    try{await loadProjectData();await loadTeams(workspace.id);}
006392 |    catch(e){fail('تعذر تحميل بيانات العميل وفريقه',e);return;}
006393 |   }else{
006394 |    clearProjectViews();state.project=null;
006395 |    await loadTeams().catch(e=>console.warn('[CountFlow Admin] team options not loaded',e));
006396 |   }
006397 |   renderOperationCreateOptions();
006398 |   $('operationCreateModal').classList.remove('hidden');
006399 |   $('sessionName').focus({preventScroll:true});
006400 |  }
006401 |  function closeOperationCreateModal(){$('operationCreateModal').classList.add('hidden');}
006402 |  $('closeOperationCreateModalTop').onclick=closeOperationCreateModal;
006403 |  $('closeOperationCreateModal').onclick=closeOperationCreateModal;
006404 |  $('openSessionCreateFromTab').onclick=openOperationCreateModal;
006405 |  $('operationCreateModal').addEventListener('click',e=>{if(e.target===$('operationCreateModal'))closeOperationCreateModal();});
006406 |  $('taskBranchLocation').addEventListener('change',renderTaskLocationOptions);
006407 |  $('manageTaskClientLocations').onclick=async()=>{const clientId=$('taskClient').value;closeOperationCreateModal();try{await openClientLocations(clientId,{forTask:true});await openOperationCreateModal();}catch(error){fail('تعذر إدارة فروع العميل',error);}};
006408 |  $('taskClient').addEventListener('change',async()=>{
006409 |   const workspace=resolveClientWorkspace($('taskClient').value);
006410 |   state.project=workspace||null;
006411 |   try{
006412 |    if(workspace){$('projectPicker').value=workspace.id;await loadProjectData();await loadTeams(workspace.id);}
006413 |    else{clearProjectViews();await loadTeams().catch(()=>{});}
006414 |    renderOperationCreateOptions();
006415 |   }catch(e){fail('تعذر تحميل مساحة العميل وفريقه',e);}
006416 |  });
006417 | 
006418 |   $('newOperationButton').onclick=()=>{state.operationOverviewSessionIds=null;activateTab('operations');renderGlobalOperations();openOperationCreateModal();};
006419 | 
006420 |  $('overviewNewOperation').onclick=()=>{state.operationOverviewSessionIds=null;activateTab('operations');renderGlobalOperations();openOperationCreateModal();};
006421 |  
006422 |  
006423 |  $('overviewTeamDetailsClose').onclick=()=>{
006424 |   const dialog=$('overviewTeamDetailsModal');dialog.classList.add('hidden');dialog.setAttribute('aria-hidden','true');$('overviewTeamDetails').focus();
006425 |  };
006426 |  $('overviewTeamDetailsModal').addEventListener('click',event=>{
006427 |   if(event.target===$('overviewTeamDetailsModal'))$('overviewTeamDetailsClose').click();
006428 |  });
```

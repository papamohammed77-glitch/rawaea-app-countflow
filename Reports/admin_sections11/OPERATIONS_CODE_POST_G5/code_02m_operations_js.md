# Operation create options, modal and launch actions

**Source:** `countflow-admin.html` — lines 6321–6429.

```javascript
006321 |   const workspaces=state.projects.filter(p=>p.client_id===clientId);
006322 |   if(workspaces.length===1)return workspaces[0];
006323 |   if(!client||!workspaces.length)return null;
006324 |   const canonical=('CF-CLIENT-'+String(client.code||'CLIENT').replace(/[^A-Za-z0-9_-]/g,'').toUpperCase()).slice(0,40);
006325 |   return workspaces.find(p=>p.code===canonical)||null;
006326 |  }
006327 |  function clientHasAmbiguousWorkspaces(clientId){
006328 |   const client=state.clients.find(c=>c.id===clientId);
006329 |   const workspaces=state.projects.filter(p=>p.client_id===clientId);
006330 |   if(workspaces.length<=1)return false;
006331 |   const canonical=('CF-CLIENT-'+String(client?.code||'CLIENT').replace(/[^A-Za-z0-9_-]/g,'').toUpperCase()).slice(0,40);
006332 |   return !workspaces.some(p=>p.code===canonical);
006333 |  }
006334 |  function renderTaskLocationOptions(){
006335 |   const branchInput=$('taskBranchLocation'),siteSelect=$('taskSiteLocation'),hint=$('taskSiteHint');
006336 |   if(!branchInput||!siteSelect||!hint)return;
006337 |   const locations=state.locations||[],branches=locations.filter(x=>x.location_type==='branch');
006338 |   const previous=branchInput.value,selectedSite=siteSelect.value;
006339 |   branchInput.innerHTML='<option value="">اختر الفرع</option>'+branches.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.name)+(x.code?' · '+esc(x.code):'')+'</option>').join('');
006340 |   if(branches.some(x=>x.id===previous))branchInput.value=previous;
006341 |   const branch=branches.find(x=>x.id===branchInput.value);
006342 |   siteSelect.innerHTML='<option value="">كامل الفرع</option>';
006343 |   if(!branch){siteSelect.disabled=true;hint.textContent=branches.length?'اختر الفرع أولاً.':'لا توجد فروع مسجلة لهذا العميل؛ أضف فرعاً من تبويب العملاء.';return;}
006344 |   const children=locations.filter(x=>x.parent_id===branch.id&&['site','store','warehouse'].includes(x.location_type));
006345 |   siteSelect.innerHTML='<option value="">كامل الفرع</option>'+children.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.name)+' · '+esc(locationTypeName(x.location_type))+(x.code?' · '+esc(x.code):'')+'</option>').join('');
006346 |   siteSelect.disabled=!children.length;if(children.some(x=>x.id===selectedSite))siteSelect.value=selectedSite;
006347 |   hint.textContent=children.length?'يمكن تحديد موقع داخل الفرع أو تنفيذ الجرد على مستوى الفرع بالكامل.':'لا توجد مواقع فرعية لهذا الفرع؛ سيشمل التكليف الفرع بالكامل.';
006348 |  }
006349 |  function renderOperationCreateOptions(){
006350 |   const clientId=$('taskClient')?.value||state.clientId;
006351 |   const workspace=resolveClientWorkspace(clientId);
006352 |   if(workspace){state.project=workspace;$('projectPicker').value=workspace.id;}
006353 |   renderTaskLocationOptions();
006354 |   const members=(state.members||[]).filter(m=>memberCanCount(m));
006355 |   const keepMembers=[...($('sessionTeam').selectedOptions||[])].map(x=>x.value);
006356 |   $('sessionTeam').innerHTML=members.length?members.map(m=>'<option value="'+esc(m.id)+'" '+(keepMembers.includes(m.id)?'selected':'')+'>'+esc(m.display_name)+' · '+esc(m.username)+' · '+esc(roleName(m.role,m.role_id))+'</option>').join():'<option value="" disabled>لا يوجد أفراد جاهزون بعد</option>';
006357 |   const keepTeams=[...($('sessionTeams').selectedOptions||[])].map(x=>x.value);
006358 |   const teams=(state.teamRows||[]).filter(t=>t.project_id===workspace?.id&&t.status==='active');
006359 |   $('sessionTeams').innerHTML=teams.length?teams.map(t=>'<option value="'+esc(t.team_id)+'" '+(keepTeams.includes(t.team_id)?'selected':'')+'>'+esc(t.team_name)+' · '+esc(t.team_code)+' · '+Number(t.active_members||0)+' عضو</option>').join():'<option value="" disabled>لا توجد فرق جاهزة لهذه المساحة</option>';
006360 |   const canManage=Boolean(workspace&&state.memberManageProjects?.has(workspace.id));
006361 |   $('sessionTeams').disabled=!canManage;$('sessionTeam').disabled=!canManage;
006362 |   const notice=$('taskWorkspaceNotice');
006363 |   if(clientHasAmbiguousWorkspaces(clientId)){
006364 |    notice.textContent='لدى هذا العميل أكثر من مساحة بيانات تاريخية. لم ندمجها أو نغيّرها؛ يلزم تحديد المساحة الأساسية قبل إنشاء مهام جديدة.';
006365 |    notice.dataset.state='warning';
006366 |   }else if(workspace){
006367 |    notice.textContent='ستُستخدم مساحة بيانات العميل الحالية وأصنافها ومواقعها؛ لن تُنشأ نسخة جديدة من الأصناف، ويمكن إسناد الفرق الحالية.';
006368 |    notice.dataset.state='ready';
006369 |   }else{
006370 |    notice.textContent='هذه أول مهمة للعميل؛ ستُنشأ مساحة بياناته معها. بعد الحفظ يمكنك إنشاء الفرق وإسناد أعضائها للمهمة. لا تُنشأ بيانات عند إغلاق النافذة.';
006371 |    notice.dataset.state='info';
006372 |   }
006373 |  }
006374 |  async function openOperationCreateModal(){
006375 |   const activeClients=state.clients.filter(c=>c.status==='active');
006376 |   if(!activeClients.length){
006377 |    notify(state.platformOwner?'أنشئ عميلاً نشطاً من دليل العملاء أولاً.':'لا يوجد عميل نشط مرتبط بهذا الحساب.',true);
006378 |    if(state.platformOwner)activateTab('clients');
006379 |    return;
006380 |   }
006381 |   const preferredClientId=state.platformOwner
006382 |     ?(activeClients.some(c=>c.id===state.clientId)?state.clientId:activeClients[0].id)
006383 |     :state.clientId;
006384 |   if(!preferredClientId||!activeClients.some(c=>c.id===preferredClientId))return notify('لا يوجد عميل نشط متاح لإنشاء مهمة.',true);
006385 |   $('taskClient').innerHTML=activeClients.map(c=>'<option value="'+esc(c.id)+'">'+esc(c.name)+' · '+esc(c.code)+'</option>').join();
006386 |   $('taskClient').value=preferredClientId;
006387 |   $('taskClient').disabled=!state.platformOwner;
006388 |   const workspace=resolveClientWorkspace(preferredClientId);
006389 |   state.project=workspace||null;
006390 |   if(workspace){
006391 |    $('projectPicker').value=workspace.id;
006392 |    try{await loadProjectData();await loadTeams(workspace.id);}
006393 |    catch(e){fail('تعذر تحميل بيانات العميل وفريقه',e);return;}
006394 |   }else{
006395 |    clearProjectViews();state.project=null;
006396 |    await loadTeams().catch(e=>console.warn('[CountFlow Admin] team options not loaded',e));
006397 |   }
006398 |   renderOperationCreateOptions();
006399 |   $('operationCreateModal').classList.remove('hidden');
006400 |   $('sessionName').focus({preventScroll:true});
006401 |  }
006402 |  function closeOperationCreateModal(){$('operationCreateModal').classList.add('hidden');}
006403 |  $('closeOperationCreateModalTop').onclick=closeOperationCreateModal;
006404 |  $('closeOperationCreateModal').onclick=closeOperationCreateModal;
006405 |  $('openSessionCreateFromTab').onclick=openOperationCreateModal;
006406 |  $('operationCreateModal').addEventListener('click',e=>{if(e.target===$('operationCreateModal'))closeOperationCreateModal();});
006407 |  $('taskBranchLocation').addEventListener('change',renderTaskLocationOptions);
006408 |  $('manageTaskClientLocations').onclick=async()=>{const clientId=$('taskClient').value;closeOperationCreateModal();try{await openClientLocations(clientId,{forTask:true});await openOperationCreateModal();}catch(error){fail('تعذر إدارة فروع العميل',error);}};
006409 |  $('taskClient').addEventListener('change',async()=>{
006410 |   const workspace=resolveClientWorkspace($('taskClient').value);
006411 |   state.project=workspace||null;
006412 |   try{
006413 |    if(workspace){$('projectPicker').value=workspace.id;await loadProjectData();await loadTeams(workspace.id);}
006414 |    else{clearProjectViews();await loadTeams().catch(()=>{});}
006415 |    renderOperationCreateOptions();
006416 |   }catch(e){fail('تعذر تحميل مساحة العميل وفريقه',e);}
006417 |  });
006418 | 
006419 |   $('newOperationButton').onclick=()=>{state.operationOverviewSessionIds=null;activateTab('operations');renderGlobalOperations();openOperationCreateModal();};
006420 | 
006421 |  $('overviewNewOperation').onclick=()=>{state.operationOverviewSessionIds=null;activateTab('operations');renderGlobalOperations();openOperationCreateModal();};
006422 |  
006423 |  
006424 |  $('overviewTeamDetailsClose').onclick=()=>{
006425 |   const dialog=$('overviewTeamDetailsModal');dialog.classList.add('hidden');dialog.setAttribute('aria-hidden','true');$('overviewTeamDetails').focus();
006426 |  };
006427 |  $('overviewTeamDetailsModal').addEventListener('click',event=>{
006428 |   if(event.target===$('overviewTeamDetailsModal'))$('overviewTeamDetailsClose').click();
006429 |  });
```

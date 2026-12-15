# Section 18: Admin Event Wiring, Workspace Resolution and Bootstrap

**Line Range:** Lines 5101 to 5400 (Total: 300 lines)
**Purpose:** Wires Admin controls and events, resolves client workspaces, constructs task/location choices, and initializes the application.
**Contents:**
- Project/client change handlers and Admin bootstrap sequence.
- Workspace and task UI helpers: `resolveClientWorkspace`, `clientHasAmbiguousWorkspaces`, `renderTaskLocationOptions`, and `renderOperationCreateOptions`.
- Final startup coordination and operation selection.

---

## Verbatim Code

```text
5101 |$('projectClient').addEventListener('change',async()=>{if(state.platformOwner){state.clientId=$('projectClient').value||null;state.catalogClientId=state.clientId;if($('catalogClientScope'))$('catalogClientScope').value=state.catalogClientId||'';syncCatalogScopeControls();try{await loadRoleCatalog();await refreshClientCatalogPermission();if(state.catalogView==='global')await loadCatalog();}catch(e){fail('تعذر تحميل العميل المحدد',e);}}});
5102 | $('sideToggle').onclick=()=>{const layout=document.querySelector('.layout'),v=layout.classList.toggle('cf-sidebar-collapsed');$('sideToggle').textContent=v?'توسيع القائمة ▸':'طي القائمة الجانبية ◂';$('sideToggle').setAttribute('aria-expanded',String(!v));};
5103 |
5104 | async function bootstrap(){
5105 |  const {data:{user},error}=await db.auth.getUser();if(error)throw error;state.user=user||null;if(!state.user){showLogin();return;}
5106 |  state.platformOwner=await isPlatformOwner();
5107 |  if(state.platformOwner){state.canManageRoles=true;state.clientId=null;state.clientRole='platform_owner';showApp();await loadClients();state.roleClientId=null;state.catalogClientId=state.clientId||state.clients[0]?.id||null;if($('catalogClientScope'))$('catalogClientScope').value=state.catalogClientId||'';await loadProjects();syncCatalogScopeControls();await loadRoleCatalog();await refreshClientCatalogPermission();await loadCatalog().catch(error=>fail('تعذر تحميل دليل الأصناف الموحد',error));return;}
5108 |  const {data:members,error:memberError}=await db.from('count_client_members').select('id,client_id,role_id,display_name,username,status,count_roles(role_key,scope)').eq('user_id',state.user.id).eq('status','active').limit(10);
5109 |  if(memberError)throw memberError;const membership=(members||[]).find(x=>x.count_roles?.scope==='client');
5110 |  if(!membership){const {data:projectMemberships,error:projectMembershipError}=await db.rpc('count_my_project_admin_memberships');if(projectMembershipError)throw projectMembershipError;if(!projectMemberships?.length){await db.auth.signOut({scope:'local'});state.user=null;showLogin('لا توجد عضوية نشطة تسمح بدخول النظام الأم.');return;}
5111 |   state.projectRoleMode='project';state.projectAdminMemberships=projectMemberships;state.projectModeAccess=new Map(projectMemberships.map(m=>[m.project_id,{operationRead:m.operation_read===true,operationManage:m.operation_manage===true,teamRead:m.team_read===true,teamManage:m.team_manage===true,locationRead:m.location_read===true,locationManage:m.location_manage===true,controlRead:m.control_read===true}]));
5112 |   state.clientId=projectMemberships[0].client_id||null;state.clientRole='project_member';state.catalogClientId=state.clientId;const appCodes=['app.supervisor.access','app.counter.access','app.monitoring.access'];const appChecks=await Promise.all(appCodes.map(code=>db.rpc('count_my_project_app_memberships',{p_permission_code:code})));
5113 |   state.allowedApplicationCodes=new Set(['app.admin.access']);appChecks.forEach((r,i)=>{if(!r.error&&(r.data||[]).length)state.allowedApplicationCodes.add(appCodes[i]);});
5114 |   showApp();await loadProjects();await loadRoleCatalog();applyProjectRoleNavigation();applyPermissionVisibility();return;}
5115 |  state.clientId=membership.client_id;state.clientRole=membership.count_roles?.role_key||'client_admin';state.catalogClientId=state.clientId;state.roleClientId=state.clientId;
5116 |  const {data:canRead,error:permError}=await db.rpc('count_has_client_permission',{p_client_id:state.clientId,p_permission_code:'client.read'});if(permError||canRead!==true){await db.auth.signOut({scope:'local'});state.user=null;showLogin('الدور الحالي لا يملك صلاحية الدخول إلى مساحة العميل.');return;}
5117 |  const {data:canManageRoles,error:roleManageError}=await db.rpc('count_has_client_permission',{p_client_id:state.clientId,p_permission_code:'role.manage'});if(roleManageError)throw roleManageError;state.canManageRoles=canManageRoles===true;
5118 |  showApp();await loadClients();await loadProjects();syncCatalogScopeControls();await loadRoleCatalog();await refreshClientCatalogPermission();await loadCatalog().catch(error=>fail('تعذر تحميل دليل الأصناف الموحد',error));
5119 | }
5120 |
5121 | $('projectForm').addEventListener('submit',async e=>{e.preventDefault();const f=e.currentTarget;setBusy(f,true);try{
5122 |  const clientId=state.platformOwner?$('projectClient').value:state.clientId;if(!clientId)throw new Error('اختر العميل أولاً.');const toIso=id=>$(id).value?new Date($(id).value).toISOString():null;
5123 |  const payload={p_client_id:clientId,p_project_name:$('projectName').value.trim(),p_project_code:$('projectCode').value.trim().toUpperCase(),p_operation_name:$('operationName').value.trim(),p_operation_code:$('operationCode').value.trim().toUpperCase()||null,p_branch_name:$('branchName').value.trim(),p_branch_code:$('branchCode').value.trim().toUpperCase(),p_planned_start_at:toIso('operationStart'),p_planned_end_at:toIso('operationEnd'),p_timezone:$('operationTimezone').value,p_priority:Number($('operationPriority').value),p_counting_mode:$('operationMode').value,p_show_expected_quantity:$('showExpectedQuantity').checked,p_capture_images:$('captureImages').checked,p_require_images:$('requireImages').checked,p_allow_unknown_products:$('allowUnknownProducts').checked,p_instructions:$('operationInstructions').value.trim()||null};
5124 |  payload.p_operation_type=$('operationType').value;
5125 |  const {data,error}=await db.rpc('count_create_operation_with_teams',{...payload,p_operation_type:payload.p_operation_type,p_team_ids:[]});if(error)throw error;const projectId=data.project_id,sessionId=data.session_id;
5126 |  notify('تم إنشاء المشروع والعملية والفرع في معاملة واحدة.');f.reset();$('captureImages').checked=true;$('operationMode').value='mixed';$('operationTimezone').value='Africa/Cairo';$('operationPriority').value='3';$('operationType').value='full_inventory';
5127 |  state.project=null;state.selectedSession=null;await loadProjects();state.project=state.projects.find(p=>p.id===projectId)||state.project;$('projectPicker').value=state.project?.id||'';await loadProjectData();await loadGlobalOperations();await selectOperation(sessionId);
5128 | }catch(err){fail('تعذر إنشاء المشروع والعملية',err);}finally{setBusy(f,false);}});
5129 | $('projectPicker').addEventListener('change',async()=>{resetProductForm();resetProductImport();$('productImportDetails').innerHTML='';state.project=state.projects.find(p=>p.id===$('projectPicker').value)||null;if(state.platformOwner){const previousRoleClientId=state.roleClientId;state.roleClientId=state.project?.client_id||null;if(previousRoleClientId!==state.roleClientId)resetCustomRole();if(state.project?.client_id){state.catalogClientId=state.project.client_id;if($('catalogClientScope'))$('catalogClientScope').value=state.catalogClientId;}}syncCatalogScopeControls();try{await loadProjectData();await loadRoleCatalog();applyPermissionVisibility();}catch(e){fail('تعذر تحميل المشروع',e);}});
5130 | $('roleClientScope')?.addEventListener('change',async()=>{const nextClientId=$('roleClientScope').value||null;if(nextClientId!==state.roleClientId)resetCustomRole();state.roleClientId=nextClientId;try{await loadRoleCatalog();}catch(e){fail('تعذر تحميل أدوار العميل المحدد',e);}});
5131 | $('roleCreateOpen').addEventListener('click',openRoleManagementDialog);
5132 | $('rolePermissionSearch').addEventListener('input',()=>renderRolePermissions([...(state.roleEditorPermissions||[])]));
5133 | $('rolePermissionOptions').addEventListener('change',event=>{
5134 |  const input=event.target.closest('input[data-role-permission]');
5135 |  if(!input)return;
5136 |  const next=new Set(state.roleEditorPermissions||[]);
5137 |  if(input.checked)next.add(input.value);else next.delete(input.value);
5138 |  state.roleEditorPermissions=next;
5139 |  renderRolePermissions([...next]);
5140 |  const active=[...$('rolePermissionOptions').querySelectorAll('input[data-role-permission]')].find(item=>item.value===input.value);
5141 |  if(active)active.focus();
5142 | });
5143 | $('closeRoleManagementModal').addEventListener('click',()=>{closeWorkspaceDialog('roleManagementPanel');resetCustomRole();});
5144 | $('memberCreateOpen').addEventListener('click',()=>openMemberCreateDialog().catch(error=>fail('تعذر فتح نموذج المستخدم الجديد',error)));
5145 | $('memberCreateProject').addEventListener('change',()=>loadMemberCreateAssignableRoles().catch(error=>fail('تعذر تحميل الأدوار العامة',error)));
5146 | $('memberRole').addEventListener('change',syncMemberCreateSubmit);
5147 | ['memberName','memberEmail','memberPassword'].forEach(id=>$(id).addEventListener('input',syncMemberCreateSubmit));
5148 | $('closeMemberCreateModal').addEventListener('click',()=>closeWorkspaceDialog('memberCreateModal'));
5149 | ['roleManagementPanel','memberCreateModal'].forEach(id=>$(id).addEventListener('mousedown',event=>{if(event.target===event.currentTarget){closeWorkspaceDialog(id);if(id==='roleManagementPanel')resetCustomRole();}}));
5150 | $('productImportFile').addEventListener('change',()=>{state.productImportRows=[];state.productImportRowCount=0;state.productImportHeaders=[];state.productImportMapping={};state.productImportMappingId=null;$('productImportPreview').textContent='';$('productImportResult').textContent='';$('productImportMapping').classList.add('hidden');$('productImportCommitBtn').disabled=true;});
5151 | $('productImportPreviewBtn').onclick=previewProductImport;$('productImportCommitBtn').onclick=commitProductImport;$('productImportResetBtn').onclick=resetProductImport;
5152 | $('roleSearch')?.addEventListener('input',renderRoles);
5153 | $('customRoleSearch').addEventListener('input',renderCustomRoles);
5154 | $('memberSearch').addEventListener('input',renderMembers);
5155 | $('memberProjectFilter').addEventListener('change',renderMembers);
5156 | $('memberStatusFilter').addEventListener('change',renderMembers);
5157 |
5158 | function closeMemberPasswordDialog(){
5159 |  state.passwordResetMemberId=null;accountPasswordUserId=null;$('memberPasswordForm').reset();$('memberPasswordStatus').textContent='';$('memberPasswordModal').classList.add('hidden');
5160 | }
5161 | function openMemberPasswordDialog(memberId){
5162 |  const member=(state.allMembers||[]).find(x=>x.id===memberId);
5163 |  if(!member)return notify('المستخدم غير موجود في قائمة التكليفات.',true);
5164 |  if(member.user_id===state.user?.id)return notify('لا يمكن تغيير كلمة مرور الحساب الحالي من هذه الشاشة.',true);
5165 |  state.passwordResetMemberId=member.id;$('memberPasswordForm').reset();
5166 |  $('memberPasswordTarget').textContent='المستخدم: '+member.display_name+' · '+member.username+' · '+roleName(member.role);
5167 |  $('memberPasswordStatus').textContent='سيتم تسجيل عملية تغيير كلمة المرور في سجل تدقيق التكليف.';
5168 |  $('memberPasswordModal').classList.remove('hidden');$('memberNewPassword').focus();
5169 | }
5170 | $('closeMemberPasswordModal').onclick=closeMemberPasswordDialog;
5171 | $('cancelMemberPasswordModal').onclick=closeMemberPasswordDialog;
5172 | $('memberPasswordModal').addEventListener('click',e=>{if(e.target===$('memberPasswordModal'))closeMemberPasswordDialog();});
5173 | $('memberPasswordForm').addEventListener('submit',async e=>{
5174 |  e.preventDefault();
5175 |  const password=$('memberNewPassword').value,confirmation=$('memberNewPasswordConfirm').value;
5176 |  if(password.length<10)return notify('كلمة المرور يجب ألا تقل عن 10 أحرف.',true);
5177 |  if(password!==confirmation)return notify('تأكيد كلمة المرور غير مطابق.',true);
5178 |  const button=$('saveMemberPassword');button.disabled=true;$('memberPasswordStatus').textContent='جار تحديث كلمة المرور وتسجيل العملية…';
5179 |  try{
5180 |   let body;
5181 |   if(accountPasswordUserId)body={action:'reset_password',member_type:'account',user_id:accountPasswordUserId,member_id:accountPasswordUserId,new_password:password};
5182 |   else{
5183 |    const member=(state.allMembers||[]).find(x=>x.id===state.passwordResetMemberId);
5184 |    if(!member)return closeMemberPasswordDialog();
5185 |    body={action:'reset_password',project_id:member.project_id,member_id:member.id,new_password:password};
5186 |   }
5187 |   const {data,error}=await db.functions.invoke('counting-provision-member',{body});
5188 |   if(error)throw error;if(!data?.ok)throw new Error(data?.message||data?.error||'تعذر تحديث كلمة المرور.');
5189 |   closeMemberPasswordDialog();
5190 |   if(data.audit_warning){notify('تم تغيير كلمة المرور، لكن تعذر تأكيد تسجيل حدث التدقيق. راجع سجل الأحداث.',true);}
5191 |   else{notify('تم تغيير كلمة المرور بنجاح وتسجيل الحدث.');}
5192 |  }catch(error){console.warn('Member password reset failed',error);$('memberPasswordStatus').textContent='تعذر تغيير كلمة المرور. تحقق من الاتصال والصلاحية ثم أعد المحاولة.';}
5193 |  finally{button.disabled=false;}
5194 | });
5195 | function resolveClientWorkspace(clientId){
5196 |  const client=state.clients.find(c=>c.id===clientId);
5197 |  const workspaces=state.projects.filter(p=>p.client_id===clientId);
5198 |  if(workspaces.length===1)return workspaces[0];
5199 |  if(!client||!workspaces.length)return null;
5200 |  const canonical=('CF-CLIENT-'+String(client.code||'CLIENT').replace(/[^A-Za-z0-9_-]/g,'').toUpperCase()).slice(0,40);
5201 |  return workspaces.find(p=>p.code===canonical)||null;
5202 | }
5203 | function clientHasAmbiguousWorkspaces(clientId){
5204 |  const client=state.clients.find(c=>c.id===clientId);
5205 |  const workspaces=state.projects.filter(p=>p.client_id===clientId);
5206 |  if(workspaces.length<=1)return false;
5207 |  const canonical=('CF-CLIENT-'+String(client?.code||'CLIENT').replace(/[^A-Za-z0-9_-]/g,'').toUpperCase()).slice(0,40);
5208 |  return !workspaces.some(p=>p.code===canonical);
5209 | }
5210 | function renderTaskLocationOptions(){
5211 |  const branchInput=$('taskBranchLocation'),siteSelect=$('taskSiteLocation'),hint=$('taskSiteHint');
5212 |  if(!branchInput||!siteSelect||!hint)return;
5213 |  const locations=state.locations||[],branches=locations.filter(x=>x.location_type==='branch');
5214 |  const previous=branchInput.value,selectedSite=siteSelect.value;
5215 |  branchInput.innerHTML='<option value="">اختر الفرع</option>'+branches.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.name)+(x.code?' · '+esc(x.code):'')+'</option>').join('');
5216 |  if(branches.some(x=>x.id===previous))branchInput.value=previous;
5217 |  const branch=branches.find(x=>x.id===branchInput.value);
5218 |  siteSelect.innerHTML='<option value="">كامل الفرع</option>';
5219 |  if(!branch){siteSelect.disabled=true;hint.textContent=branches.length?'اختر الفرع أولاً.':'لا توجد فروع مسجلة لهذا العميل؛ أضف فرعاً من تبويب العملاء.';return;}
5220 |  const children=locations.filter(x=>x.parent_id===branch.id&&['site','store','warehouse'].includes(x.location_type));
5221 |  siteSelect.innerHTML='<option value="">كامل الفرع</option>'+children.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.name)+' · '+esc(locationTypeName(x.location_type))+(x.code?' · '+esc(x.code):'')+'</option>').join('');
5222 |  siteSelect.disabled=!children.length;if(children.some(x=>x.id===selectedSite))siteSelect.value=selectedSite;
5223 |  hint.textContent=children.length?'يمكن تحديد موقع داخل الفرع أو تنفيذ الجرد على مستوى الفرع بالكامل.':'لا توجد مواقع فرعية لهذا الفرع؛ سيشمل التكليف الفرع بالكامل.';
5224 | }
5225 | function renderOperationCreateOptions(){
5226 |  const clientId=$('taskClient')?.value||state.clientId;
5227 |  const workspace=resolveClientWorkspace(clientId);
5228 |  if(workspace){state.project=workspace;$('projectPicker').value=workspace.id;}
5229 |  renderTaskLocationOptions();
5230 |  const members=(state.members||[]).filter(m=>memberCanCount(m));
5231 |  const keepMembers=[...($('sessionTeam').selectedOptions||[])].map(x=>x.value);
5232 |  $('sessionTeam').innerHTML=members.length?members.map(m=>'<option value="'+esc(m.id)+'" '+(keepMembers.includes(m.id)?'selected':'')+'>'+esc(m.display_name)+' · '+esc(m.username)+' · '+esc(roleName(m.role,m.role_id))+'</option>').join():'<option value="" disabled>لا يوجد أفراد جاهزون بعد</option>';
5233 |  const keepTeams=[...($('sessionTeams').selectedOptions||[])].map(x=>x.value);
5234 |  const teams=(state.teamRows||[]).filter(t=>t.project_id===workspace?.id&&t.status==='active');
5235 |  $('sessionTeams').innerHTML=teams.length?teams.map(t=>'<option value="'+esc(t.team_id)+'" '+(keepTeams.includes(t.team_id)?'selected':'')+'>'+esc(t.team_name)+' · '+esc(t.team_code)+' · '+Number(t.active_members||0)+' عضو</option>').join():'<option value="" disabled>لا توجد فرق جاهزة لهذه المساحة</option>';
5236 |  const canManage=Boolean(workspace&&state.memberManageProjects?.has(workspace.id));
5237 |  $('sessionTeams').disabled=!canManage;$('sessionTeam').disabled=!canManage;
5238 |  const notice=$('taskWorkspaceNotice');
5239 |  if(clientHasAmbiguousWorkspaces(clientId)){
5240 |   notice.textContent='لدى هذا العميل أكثر من مساحة بيانات تاريخية. لم ندمجها أو نغيّرها؛ يلزم تحديد المساحة الأساسية قبل إنشاء مهام جديدة.';
5241 |   notice.dataset.state='warning';
5242 |  }else if(workspace){
5243 |   notice.textContent='ستُستخدم مساحة بيانات العميل الحالية وأصنافها ومواقعها؛ لن تُنشأ نسخة جديدة من الأصناف، ويمكن إسناد الفرق الحالية.';
5244 |   notice.dataset.state='ready';
5245 |  }else{
5246 |   notice.textContent='هذه أول مهمة للعميل؛ ستُنشأ مساحة بياناته معها. بعد الحفظ يمكنك إنشاء الفرق وإسناد أعضائها للمهمة. لا تُنشأ بيانات عند إغلاق النافذة.';
5247 |   notice.dataset.state='info';
5248 |  }
5249 | }
5250 | async function openOperationCreateModal(){
5251 |  const activeClients=state.clients.filter(c=>c.status==='active');
5252 |  if(!activeClients.length){
5253 |   notify(state.platformOwner?'أنشئ عميلاً نشطاً من دليل العملاء أولاً.':'لا يوجد عميل نشط مرتبط بهذا الحساب.',true);
5254 |   if(state.platformOwner)activateTab('clients');
5255 |   return;
5256 |  }
5257 |  const preferredClientId=state.platformOwner
5258 |    ?(activeClients.some(c=>c.id===state.clientId)?state.clientId:activeClients[0].id)
5259 |    :state.clientId;
5260 |  if(!preferredClientId||!activeClients.some(c=>c.id===preferredClientId))return notify('لا يوجد عميل نشط متاح لإنشاء مهمة.',true);
5261 |  $('taskClient').innerHTML=activeClients.map(c=>'<option value="'+esc(c.id)+'">'+esc(c.name)+' · '+esc(c.code)+'</option>').join();
5262 |  $('taskClient').value=preferredClientId;
5263 |  $('taskClient').disabled=!state.platformOwner;
5264 |  const workspace=resolveClientWorkspace(preferredClientId);
5265 |  state.project=workspace||null;
5266 |  if(workspace){
5267 |   $('projectPicker').value=workspace.id;
5268 |   try{await loadProjectData();await loadTeams(workspace.id);}
5269 |   catch(e){fail('تعذر تحميل بيانات العميل وفريقه',e);return;}
5270 |  }else{
5271 |   clearProjectViews();state.project=null;
5272 |   await loadTeams().catch(e=>console.warn('[CountFlow Admin] team options not loaded',e));
5273 |  }
5274 |  renderOperationCreateOptions();
5275 |  $('operationCreateModal').classList.remove('hidden');
5276 |  $('sessionName').focus({preventScroll:true});
5277 | }
5278 | function closeOperationCreateModal(){$('operationCreateModal').classList.add('hidden');}
5279 | $('closeOperationCreateModalTop').onclick=closeOperationCreateModal;
5280 | $('closeOperationCreateModal').onclick=closeOperationCreateModal;
5281 | $('openSessionCreateFromTab').onclick=openOperationCreateModal;
5282 | $('operationCreateModal').addEventListener('click',e=>{if(e.target===$('operationCreateModal'))closeOperationCreateModal();});
5283 | $('taskBranchLocation').addEventListener('change',renderTaskLocationOptions);
5284 | $('manageTaskClientLocations').onclick=async()=>{const clientId=$('taskClient').value;closeOperationCreateModal();try{await openClientLocations(clientId,{forTask:true});await openOperationCreateModal();}catch(error){fail('تعذر إدارة فروع العميل',error);}};
5285 | $('taskClient').addEventListener('change',async()=>{
5286 |  const workspace=resolveClientWorkspace($('taskClient').value);
5287 |  state.project=workspace||null;
5288 |  try{
5289 |   if(workspace){$('projectPicker').value=workspace.id;await loadProjectData();await loadTeams(workspace.id);}
5290 |   else{clearProjectViews();await loadTeams().catch(()=>{});}
5291 |   renderOperationCreateOptions();
5292 |  }catch(e){fail('تعذر تحميل مساحة العميل وفريقه',e);}
5293 | });
5294 |
5295 |  $('newOperationButton').onclick=()=>{activateTab('operations');openOperationCreateModal();};
5296 |$('overviewRefresh').onclick=()=>loadAdminOverview().then(()=>notify('تم تحديث مؤشرات الأداء')).catch(e=>fail('تعذر تحديث لوحة المؤشرات',e));
5297 | $('overviewNewOperation').onclick=()=>{activateTab('operations');openOperationCreateModal();};
5298 | $('overviewProjectFilter').addEventListener('change',()=>loadAdminOverview().catch(e=>fail('تعذر تحديث مؤشرات ملف التكليف',e)));
5299 | ['overviewStatusFilter','overviewFrom','overviewTo'].forEach(id=>$(id).addEventListener('change',renderAdminOverview));
5300 | $('overviewReset').onclick=()=>{['overviewProjectFilter','overviewStatusFilter','overviewFrom','overviewTo'].forEach(id=>$(id).value='');loadAdminOverview().catch(e=>fail('تعذر تحديث لوحة المؤشرات',e));};
5301 | $('refreshOperations').onclick=()=>loadGlobalOperations().then(()=>notify('تم تحديث جميع عمليات الجرد والمستخدمين')).catch(e=>fail('تعذر التحديث',e));
5302 | ['operationTypeFilter','operationFrom','operationTo'].forEach(id=>$(id).addEventListener('change',()=>{state.operationPage=1;renderGlobalOperations();}));
5303 | $('resetOperationFilters').onclick=()=>{['operationSearch','operationStatus','operationTypeFilter','operationFrom','operationTo'].forEach(id=>$(id).value='');state.operationPage=1;renderGlobalOperations();};
5304 | $('operationSearch').addEventListener('input',()=>{state.operationPage=1;renderGlobalOperations();});
5305 | $('operationStatus').addEventListener('change',()=>{state.operationPage=1;renderGlobalOperations();});
5306 | $('operationDetailClose').onclick=()=>{state.operationRecentRequestToken++;state.operationMemberKpisRequestToken++;closeOperationTeamKpiModal();state.selectedSession=null;state.workflowSessionId=null;state.workflowData=null;$('operationDetail').classList.add('hidden');$('sessionWorkflowPanel').classList.add('hidden');};
5307 | $('refreshOperationRecent').onclick=()=>loadOperationRecentEntries().catch(e=>fail('تعذر تحديث سجل العد',e));
5308 | $('operationEntriesPrev').onclick=()=>{if(state.operationEntryPage>0){state.operationEntryPage--;loadOperationRecentEntries().catch(e=>fail('تعذر تحميل صفحة الأصناف',e));}};
5309 | $('operationEntriesNext').onclick=()=>{state.operationEntryPage++;loadOperationRecentEntries().catch(e=>fail('تعذر تحميل صفحة الأصناف',e));};
5310 | $('operationAssignMember').onclick=operationAssignMember;
5311 | $('operationAssignTeam').onclick=operationAssignTeam;
5312 | $('operationAssignSupervisor').onclick=operationAssignSupervisor;
5313 | $('operationClearSupervisor').onclick=operationClearSupervisor;
5314 | 
5315 | $('previewOperation').onclick=previewOperation;
5316 | $('exportOperationXlsx').onclick=()=>downloadOperationExport('xlsx');
5317 | $('exportClientBalance').onclick=()=>{if(!state.selectedSession||state.selectedSession.status!=='completed')return notify('تصدير نتائج العميل متاح بعد إغلاق المهمة واعتماد التسوية.',true);downloadOperationExport('xlsx','client_balance');};
5318 | $('exportOperationCsv').onclick=()=>downloadOperationExport('csv');
5319 |
5320 | document.addEventListener('visibilitychange',()=>{if(!document.hidden&&state.user)loadGlobalOperations().catch(e=>console.warn('[CountFlow Admin] visibility refresh failed',e));});
5321 | $('teamForm').addEventListener('submit',createTeamFromForm);
5322 | $('teamAddMembers').addEventListener('click',addMembersToTeam);
5323 | $('teamDetailClose').addEventListener('click',()=>{$('teamDetailPanel').classList.add('hidden');state.teamSelectedId=null;});
5324 | $('teamsRefresh').addEventListener('click',()=>loadTeams().then(()=>notify('تم تحديث فرق العمل')).catch(e=>fail('تعذر تحديث الفرق',e)));
5325 | $('teamProjectFilter').addEventListener('change',()=>loadTeams().catch(e=>fail('تعذر تصفية الفرق',e)));
5326 | $('teamStatusFilter').addEventListener('change',renderTeams);
5327 | $('teamSearch').addEventListener('input',renderTeams);
5328 | $('teamProject').addEventListener('change',()=>{const project=state.projects.find(p=>p.id===$('teamProject').value);if(project)state.project=project;});
5329 | $('memberForm').addEventListener('submit',async e=>{
5330 |  e.preventDefault();
5331 |  const targetProjectId=$('memberCreateProject').value||null;
5332 |  const targetProject=targetProjectId?memberCreationProjects().find(p=>p.id===targetProjectId):null;
5333 |  if(targetProjectId&&!targetProject)return notify('التكليف المحدد غير متاح ضمن صلاحياتك.',true);
5334 |  if(!targetProjectId&&!state.platformOwner)return notify('إنشاء حساب مستقل دون تكليف متاح لمالك المنصة فقط.',true);
5335 |  if(targetProject&&!state.platformOwner&&!state.memberManageProjects?.has(targetProject.id))return notify('لا تملك صلاحية إضافة مستخدمين إلى التكليف المحدد.',true);
5336 |  const f=e.currentTarget;setBusy(f,true);
5337 |  try{
5338 |   const selectedRole=memberCreateAssignableRoles.find(r=>r.id===$('memberRole').value);
5339 |   if(!selectedRole||selectedRole.scope!=='project'||selectedRole.is_active!==true)throw new Error('اختر دوراً نشطاً قابلاً للإسناد.');
5340 |   if(memberCreateExistingAccount&&!targetProjectId)throw new Error('اختر ملف التكليف لربط الحساب الموجود بعضوية تشغيلية.');
5341 |   if(state.platformOwner&&(!targetProject?selectedRole.client_id!==null:(selectedRole.client_id!==null&&selectedRole.client_id!==targetProject.client_id)))throw new Error('اختر دوراً عاماً أو دوراً مخصصاً لنفس عميل التكليف.');
5342 |   if(!state.platformOwner&&(!targetProject||(!selectedRole.is_system&&selectedRole.client_id!==targetProject.client_id)))throw new Error('الدور المختار لا ينتمي إلى العميل المرتبط بالتكليف.');
5343 |   if(!targetProject&&!memberCreateExistingAccount){
5344 |    const rolePermissions=state.rolePermissions.get(selectedRole.id)||new Set();
5345 |    const operationalApps=['app.counter.access','app.supervisor.access','app.monitoring.access'].filter(code=>rolePermissions.has(code));
5346 |    if(operationalApps.length&&!await confirmAction('سيُنشأ حساب دخول مستقل دون عضوية في أي ملف تكليف. لن يستطيع هذا المستخدم فتح تطبيق العد أو المشرف أو المراقبة، حتى لو كان الدور يتضمن صلاحيات التطبيق، إلا بعد ربطه لاحقاً بعضوية مشروع نشطة. هل تريد إنشاء حساب مستقل فعلاً؟',{title:'الحساب لن يستطيع دخول التطبيقات',confirmText:'إنشاء حساب مستقل'}))return;
5347 |   }
5348 |   const email=(memberCreateExistingAccount?.email||$('memberEmail').value).trim().toLowerCase();
5349 |   const body={action:'create',...(targetProjectId?{project_id:targetProjectId}:{}),email,password:$('memberPassword').value,display_name:$('memberName').value.trim(),username:email,role:selectedRole.role_key,role_id:selectedRole.id};
5350 |   const {data,error}=await db.functions.invoke('counting-provision-member',{body});
5351 |   if(error){let serverMessage='';try{const payload=await error.context?.clone?.().json();serverMessage=payload?.error||payload?.message||'';}catch(_){}throw new Error(serverMessage||error.message||'تعذر إنشاء الحساب.');}
5352 |   if(data?.error)throw new Error(data.error);if(!data?.ok)throw new Error('استجابة إنشاء الحساب غير مكتملة');
5353 |   const successMessage=data.account_only
5354 |    ?(data.account_reused?'تم تحديث بيانات الحساب المستقل دون تغيير كلمة المرور أو ربطه بتكليف. لا يستطيع دخول التطبيقات التشغيلية حتى ربطه بعضوية مشروع نشطة.':'تم إنشاء الحساب المستقل. لا يستطيع دخول تطبيق العد أو المشرف أو المراقبة قبل ربطه بعضوية مشروع نشطة؛ استخدم «ربط بتكليف» من دليل المستخدمين.')
5355 |    :data.membership_reused?'العضوية موجودة بالفعل في التكليف ولم يتم تغيير دورها. تحقق من صلاحيات دور العضوية نفسه.':data.account_reused?'تم ربط الحساب الموجود بالتكليف دون تغيير كلمة مروره.':'تم إنشاء الحساب وربطه بالتكليف بنجاح.';
5356 |   notify(data.audit_warning?successMessage+' مع تحذير في سجل التدقيق.':successMessage);
5357 |   f.reset();memberCreateExistingAccount=null;$('memberPassword').disabled=false;$('memberEmail').disabled=false;$('memberCreateTitle').textContent='مستخدم جديد';$('memberCreateSubmit').textContent='إنشاء الحساب';closeWorkspaceDialog('memberCreateModal');
5358 |   if(targetProjectId)await reloadMemberViews(targetProjectId);else await loadGlobalOperations();
5359 |  }catch(err){fail('تعذر حفظ المستخدم',err);}
5360 |  finally{setBusy(f,false);syncMemberCreateSubmit();}
5361 | });
5362 | $('locationForm').addEventListener('submit',async e=>{e.preventDefault();if(!state.project)return notify('سجّل تكليفاً أولاً',true);const f=e.currentTarget;setBusy(f,true);try{
5363 |  const row={project_id:state.project.id,parent_id:$('locationParent').value||null,location_type:$('locationType').value,code:$('locationCode').value.trim(),name:$('locationName').value.trim(),sort_order:state.locations.length};
5364 |  const {error}=await db.from('count_locations').insert(row);if(error)throw error;notify('تم إضافة الموقع');f.reset();await loadProjectData();
5365 | }catch(err){fail('تعذر إضافة الموقع',err);}finally{setBusy(f,false);}});
5366 | $('sessionForm').addEventListener('submit',async e=>{
5367 |  e.preventDefault();
5368 |  const clientId=$('taskClient').value;
5369 |  const client=state.clients.find(c=>c.id===clientId&&c.status==='active');
5370 |  if(!client)return notify('اختر عميلاً نشطاً صالحاً.',true);
5371 |  if(clientHasAmbiguousWorkspaces(clientId))return notify('لا يمكن إنشاء المهمة حتى تُحدد مساحة البيانات الأساسية للعميل؛ لم ندمج المساحات القديمة.',true);
5372 |  const startValue=$('sessionStart').value,endValue=$('sessionEnd').value;
5373 |  if(!startValue)return notify('حدد موعد بداية المهمة.',true);
5374 |  if(endValue&&new Date(endValue)<=new Date(startValue))return notify('موعد النهاية يجب أن يكون بعد موعد البداية.',true);
5375 |  const selectedMemberIds=[...$('sessionTeam').selectedOptions].map(o=>o.value).filter(Boolean);
5376 |  const selectedTeamIds=[...$('sessionTeams').selectedOptions].map(o=>o.value).filter(Boolean);
5377 |  if(selectedMemberIds.some(id=>!memberCanCount(state.members.find(m=>m.id===id))))return notify('يتضمن الاختيار فرداً لا يملك صلاحية تسجيل العد.',true);
5378 |  const form=e.currentTarget;setBusy(form,true);
5379 |  try{
5380 |   const toIso=id=>$(id).value?new Date($(id).value).toISOString():null;
5381 |   const payload={
5382 |    p_client_id:clientId,p_name:$('sessionName').value.trim(),p_branch_location_id:$('taskBranchLocation').value,p_site_location_id:$('taskSiteLocation').value||null,
5383 |    p_planned_start_at:toIso('sessionStart'),p_team_ids:selectedTeamIds,p_member_ids:selectedMemberIds,
5384 |    p_operation_code:$('sessionOperationCode').value.trim().toUpperCase()||null,p_operation_type:$('sessionOperationType').value,
5385 |    p_planned_end_at:toIso('sessionEnd'),p_timezone:$('sessionTimezone').value,p_priority:Number($('sessionPriority').value),
5386 |    p_counting_mode:$('sessionMode').value,p_show_expected_quantity:$('sessionShowExpected').checked,
5387 |    p_capture_images:$('sessionCaptureImages').checked,p_require_images:$('sessionRequireImages').checked,
5388 |    p_allow_unknown_products:$('sessionAllowUnknown').checked,p_instructions:$('sessionInstructions').value.trim()||null
5389 |   };
5390 |   const {data,error}=await db.rpc('count_create_task_for_client_v3',payload);
5391 |   if(error)throw error;
5392 |   const created=Array.isArray(data)?(data[0]||{}):(data||{});
5393 |   const sessionId=created.session_id,projectId=created.project_id;
5394 |   if(!sessionId||!projectId)throw new Error('لم تُرجع قاعدة البيانات معرف المهمة ومساحة العميل المنشأة.');
5395 |   form.reset();
5396 |   $('sessionCaptureImages').checked=true;$('sessionMode').value='mixed';$('sessionTimezone').value='Africa/Cairo';$('sessionPriority').value='3';$('sessionOperationType').value='full_inventory';
5397 |   closeOperationCreateModal();
5398 |   await loadClients();await loadProjects();
5399 |   state.project=state.projects.find(p=>p.id===projectId)||null;
5400 |   if(state.project){$('projectPicker').value=projectId;await loadProjectData();await loadTeams(projectId);}
```

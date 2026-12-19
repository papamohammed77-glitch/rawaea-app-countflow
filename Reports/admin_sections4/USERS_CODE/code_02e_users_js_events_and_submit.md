# Users — UI events, password reset, form submit and tab activation

**Source:** `countflow-admin.html`  
**Source blob:** `5d8a574127e323e63b8f761ab913a95459606563`  
**All source excerpts below are verbatim from `main`; line ranges are original source line numbers. No application source was edited.

## Role/member dialog events, filters and password reset form

**Source lines:** `5360-5443`

```javascript
  const clientId=state.platformOwner?$('projectClient').value:state.clientId;if(!clientId)throw new Error('اختر العميل أولاً.');const toIso=id=>$(id).value?new Date($(id).value).toISOString():null;
  const payload={p_client_id:clientId,p_project_name:$('projectName').value.trim(),p_project_code:$('projectCode').value.trim().toUpperCase(),p_operation_name:$('operationName').value.trim(),p_operation_code:$('operationCode').value.trim().toUpperCase()||null,p_branch_name:$('branchName').value.trim(),p_branch_code:$('branchCode').value.trim().toUpperCase(),p_planned_start_at:toIso('operationStart'),p_planned_end_at:toIso('operationEnd'),p_timezone:$('operationTimezone').value,p_priority:Number($('operationPriority').value),p_counting_mode:$('operationMode').value,p_show_expected_quantity:$('showExpectedQuantity').checked,p_capture_images:$('captureImages').checked,p_require_images:$('requireImages').checked,p_allow_unknown_products:$('allowUnknownProducts').checked,p_instructions:$('operationInstructions').value.trim()||null};
  payload.p_operation_type=$('operationType').value;
  const {data,error}=await db.rpc('count_create_operation_with_teams',{...payload,p_operation_type:payload.p_operation_type,p_team_ids:[]});if(error)throw error;const projectId=data.project_id,sessionId=data.session_id;
  notify('تم إنشاء المشروع والعملية والفرع في معاملة واحدة.');f.reset();$('captureImages').checked=true;$('operationMode').value='mixed';$('operationTimezone').value='Africa/Cairo';$('operationPriority').value='3';$('operationType').value='full_inventory';
  state.project=null;state.selectedSession=null;await loadProjects();state.project=state.projects.find(p=>p.id===projectId)||state.project;$('projectPicker').value=state.project?.id||'';await loadProjectData();await loadGlobalOperations();await selectOperation(sessionId);
 }catch(err){fail('تعذر إنشاء المشروع والعملية',err);}finally{setBusy(f,false);}});
 $('projectPicker').addEventListener('change',async()=>{resetProductForm();resetProductImport();$('productImportDetails').innerHTML='';state.project=state.projects.find(p=>p.id===$('projectPicker').value)||null;if(state.platformOwner){const previousRoleClientId=state.roleClientId;state.roleClientId=state.project?.client_id||null;if(previousRoleClientId!==state.roleClientId)resetCustomRole();if(state.project?.client_id){state.catalogClientId=state.project.client_id;if($('catalogClientScope'))$('catalogClientScope').value=state.catalogClientId;}}syncCatalogScopeControls();try{await loadProjectData();await loadRoleCatalog();applyPermissionVisibility();}catch(e){fail('تعذر تحميل المشروع',e);}});
 $('roleClientScope')?.addEventListener('change',async()=>{const nextClientId=$('roleClientScope').value||null;if(nextClientId!==state.roleClientId)resetCustomRole();state.roleClientId=nextClientId;try{await loadRoleCatalog();}catch(e){fail('تعذر تحميل أدوار العميل المحدد',e);}});
 $('roleCreateOpen').addEventListener('click',openRoleManagementDialog);
 $('rolePermissionSearch').addEventListener('input',()=>renderRolePermissions([...(state.roleEditorPermissions||[])]));
 $('rolePermissionOptions').addEventListener('change',event=>{
  const input=event.target.closest('input[data-role-permission]');
  if(!input)return;
  const next=new Set(state.roleEditorPermissions||[]);
  if(input.checked)next.add(input.value);else next.delete(input.value);
  state.roleEditorPermissions=next;
  renderRolePermissions([...next]);
  const active=[...$('rolePermissionOptions').querySelectorAll('input[data-role-permission]')].find(item=>item.value===input.value);
  if(active)active.focus();
 });
 $('closeRoleManagementModal').addEventListener('click',()=>{closeWorkspaceDialog('roleManagementPanel');resetCustomRole();});
 $('memberCreateOpen').addEventListener('click',()=>openMemberCreateDialog().catch(error=>fail('تعذر فتح نموذج المستخدم الجديد',error)));
 $('memberCreateProject').addEventListener('change',()=>loadMemberCreateAssignableRoles().catch(error=>fail('تعذر تحميل الأدوار العامة',error)));
 $('memberRole').addEventListener('change',syncMemberCreateSubmit);
 ['memberName','memberEmail','memberPassword'].forEach(id=>$(id).addEventListener('input',syncMemberCreateSubmit));
 $('closeMemberCreateModal').addEventListener('click',()=>closeWorkspaceDialog('memberCreateModal'));
 ['roleManagementPanel','memberCreateModal'].forEach(id=>$(id).addEventListener('mousedown',event=>{if(event.target===event.currentTarget){closeWorkspaceDialog(id);if(id==='roleManagementPanel')resetCustomRole();}}));
 $('productImportFile').addEventListener('change',()=>{state.productImportRows=[];state.productImportRowCount=0;state.productImportHeaders=[];state.productImportMapping={};state.productImportMappingId=null;$('productImportPreview').textContent='';$('productImportResult').textContent='';$('productImportMapping').classList.add('hidden');$('productImportCommitBtn').disabled=true;});
 $('productImportPreviewBtn').onclick=previewProductImport;$('productImportCommitBtn').onclick=commitProductImport;$('productImportResetBtn').onclick=resetProductImport;
 $('roleSearch')?.addEventListener('input',renderRoles);
 $('customRoleSearch').addEventListener('input',renderCustomRoles);
 $('memberSearch').addEventListener('input',renderMembers);
 $('memberProjectFilter').addEventListener('change',renderMembers);
 $('memberStatusFilter').addEventListener('change',renderMembers);

 function closeMemberPasswordDialog(){
  state.passwordResetMemberId=null;accountPasswordUserId=null;$('memberPasswordForm').reset();$('memberPasswordStatus').textContent='';$('memberPasswordModal').classList.add('hidden');
 }
 function openMemberPasswordDialog(memberId){
  const member=(state.allMembers||[]).find(x=>x.id===memberId);
  if(!member)return notify('المستخدم غير موجود في قائمة التكليفات.',true);
  if(member.user_id===state.user?.id)return notify('لا يمكن تغيير كلمة مرور الحساب الحالي من هذه الشاشة.',true);
  state.passwordResetMemberId=member.id;$('memberPasswordForm').reset();
  $('memberPasswordTarget').textContent='المستخدم: '+member.display_name+' · '+member.username+' · '+roleName(member.role);
  $('memberPasswordStatus').textContent='سيتم تسجيل عملية تغيير كلمة المرور في سجل تدقيق التكليف.';
  $('memberPasswordModal').classList.remove('hidden');$('memberNewPassword').focus();
 }
 $('closeMemberPasswordModal').onclick=closeMemberPasswordDialog;
 $('cancelMemberPasswordModal').onclick=closeMemberPasswordDialog;
 $('memberPasswordModal').addEventListener('click',e=>{if(e.target===$('memberPasswordModal'))closeMemberPasswordDialog();});
 $('memberPasswordForm').addEventListener('submit',async e=>{
  e.preventDefault();
  const password=$('memberNewPassword').value,confirmation=$('memberNewPasswordConfirm').value;
  if(password.length<10)return notify('كلمة المرور يجب ألا تقل عن 10 أحرف.',true);
  if(password!==confirmation)return notify('تأكيد كلمة المرور غير مطابق.',true);
  const button=$('saveMemberPassword');button.disabled=true;$('memberPasswordStatus').textContent='جار تحديث كلمة المرور وتسجيل العملية…';
  try{
   let body;
   if(accountPasswordUserId)body={action:'reset_password',member_type:'account',user_id:accountPasswordUserId,member_id:accountPasswordUserId,new_password:password};
   else{
    const member=(state.allMembers||[]).find(x=>x.id===state.passwordResetMemberId);
    if(!member)return closeMemberPasswordDialog();
    body={action:'reset_password',project_id:member.project_id,member_id:member.id,new_password:password};
   }
   const {data,error}=await db.functions.invoke('counting-provision-member',{body});
   if(error)throw error;if(!data?.ok)throw new Error(data?.message||data?.error||'تعذر تحديث كلمة المرور.');
   closeMemberPasswordDialog();
   if(data.audit_warning){notify('تم تغيير كلمة المرور، لكن تعذر تأكيد تسجيل حدث التدقيق. راجع سجل الأحداث.',true);}
   else{notify('تم تغيير كلمة المرور بنجاح وتسجيل الحدث.');}
  }catch(error){console.warn('Member password reset failed',error);$('memberPasswordStatus').textContent='تعذر تغيير كلمة المرور. تحقق من الاتصال والصلاحية ثم أعد المحاولة.';}
  finally{button.disabled=false;}
 });
 function resolveClientWorkspace(clientId){
  const client=state.clients.find(c=>c.id===clientId);
  const workspaces=state.projects.filter(p=>p.client_id===clientId);
  if(workspaces.length===1)return workspaces[0];
  if(!client||!workspaces.length)return null;
  const canonical=('CF-CLIENT-'+String(client.code||'CLIENT').replace(/[^A-Za-z0-9_-]/g,'').toUpperCase()).slice(0,40);
  return workspaces.find(p=>p.code===canonical)||null;
 }
 function clientHasAmbiguousWorkspaces(clientId){
  const client=state.clients.find(c=>c.id===clientId);
  const workspaces=state.projects.filter(p=>p.client_id===clientId);
```

## Account/project-membership create submit handler

**Source lines:** `5577-5618`

```javascript
 $('memberForm').addEventListener('submit',async e=>{
  e.preventDefault();
  const targetProjectId=$('memberCreateProject').value||null;
  const targetProject=targetProjectId?memberCreationProjects().find(p=>p.id===targetProjectId):null;
  if(targetProjectId&&!targetProject)return notify('التكليف المحدد غير متاح ضمن صلاحياتك.',true);
  if(!targetProjectId&&!state.platformOwner)return notify('إنشاء حساب مستقل دون تكليف متاح لمالك المنصة فقط.',true);
  if(targetProject&&!state.platformOwner&&!state.memberManageProjects?.has(targetProject.id))return notify('لا تملك صلاحية إضافة مستخدمين إلى التكليف المحدد.',true);
  const f=e.currentTarget;setBusy(f,true);
  try{
   const selectedRole=memberCreateAssignableRoles.find(r=>r.id===$('memberRole').value);
   if(!selectedRole||selectedRole.scope!=='project'||selectedRole.is_active!==true)throw new Error('اختر دوراً نشطاً قابلاً للإسناد.');
   if(memberCreateExistingAccount&&!targetProjectId)throw new Error('اختر ملف التكليف لربط الحساب الموجود بعضوية تشغيلية.');
   if(state.platformOwner&&(!targetProject?selectedRole.client_id!==null:(selectedRole.client_id!==null&&selectedRole.client_id!==targetProject.client_id)))throw new Error('اختر دوراً عاماً أو دوراً مخصصاً لنفس عميل التكليف.');
   if(!state.platformOwner&&(!targetProject||(!selectedRole.is_system&&selectedRole.client_id!==targetProject.client_id)))throw new Error('الدور المختار لا ينتمي إلى العميل المرتبط بالتكليف.');
   if(!targetProject&&!memberCreateExistingAccount){
    const rolePermissions=state.rolePermissions.get(selectedRole.id)||new Set();
    const operationalApps=['app.counter.access','app.supervisor.access','app.monitoring.access'].filter(code=>rolePermissions.has(code));
    if(operationalApps.length&&!await confirmAction('سيُنشأ حساب دخول مستقل دون عضوية في أي ملف تكليف. لن يستطيع هذا المستخدم فتح تطبيق العد أو المشرف أو المراقبة، حتى لو كان الدور يتضمن صلاحيات التطبيق، إلا بعد ربطه لاحقاً بعضوية مشروع نشطة. هل تريد إنشاء حساب مستقل فعلاً؟',{title:'الحساب لن يستطيع دخول التطبيقات',confirmText:'إنشاء حساب مستقل'}))return;
   }
   const email=(memberCreateExistingAccount?.email||$('memberEmail').value).trim().toLowerCase();
   const body={action:'create',...(targetProjectId?{project_id:targetProjectId}:{}),email,password:$('memberPassword').value,display_name:$('memberName').value.trim(),username:email,role:selectedRole.role_key,role_id:selectedRole.id};
   const {data,error}=await db.functions.invoke('counting-provision-member',{body});
   if(error){let serverMessage='';try{const payload=await error.context?.clone?.().json();serverMessage=payload?.error||payload?.message||'';}catch(_){}throw new Error(serverMessage||error.message||'تعذر إنشاء الحساب.');}
   if(data?.error)throw new Error(data.error);if(!data?.ok)throw new Error('استجابة إنشاء الحساب غير مكتملة');
   const successMessage=data.account_only
    ?(data.account_reused?'تم تحديث بيانات الحساب المستقل دون تغيير كلمة المرور أو ربطه بتكليف. لا يستطيع دخول التطبيقات التشغيلية حتى ربطه بعضوية مشروع نشطة.':'تم إنشاء الحساب المستقل. لا يستطيع دخول تطبيق العد أو المشرف أو المراقبة قبل ربطه بعضوية مشروع نشطة؛ استخدم «ربط بتكليف» من دليل المستخدمين.')
    :data.membership_reused?'العضوية موجودة بالفعل في التكليف ولم يتم تغيير دورها. تحقق من صلاحيات دور العضوية نفسه.':data.account_reused?'تم ربط الحساب الموجود بالتكليف دون تغيير كلمة مروره.':'تم إنشاء الحساب وربطه بالتكليف بنجاح.';
   notify(data.audit_warning?successMessage+' مع تحذير في سجل التدقيق.':successMessage);
   f.reset();memberCreateExistingAccount=null;$('memberPassword').disabled=false;$('memberEmail').disabled=false;$('memberCreateTitle').textContent='مستخدم جديد';$('memberCreateSubmit').textContent='إنشاء الحساب';closeWorkspaceDialog('memberCreateModal');
   if(targetProjectId)await reloadMemberViews(targetProjectId);else await loadGlobalOperations();
  }catch(err){fail('تعذر حفظ المستخدم',err);}
  finally{setBusy(f,false);syncMemberCreateSubmit();}
 });
 $('locationForm').addEventListener('submit',async e=>{e.preventDefault();if(!state.project)return notify('سجّل تكليفاً أولاً',true);const f=e.currentTarget;setBusy(f,true);try{
  const row={project_id:state.project.id,parent_id:$('locationParent').value||null,location_type:$('locationType').value,code:$('locationCode').value.trim(),name:$('locationName').value.trim(),sort_order:state.locations.length};
  const {error}=await db.from('count_locations').insert(row);if(error)throw error;notify('تم إضافة الموقع');f.reset();await loadProjectData();
 }catch(err){fail('تعذر إضافة الموقع',err);}finally{setBusy(f,false);}});
 $('sessionForm').addEventListener('submit',async e=>{
  e.preventDefault();
  const clientId=$('taskClient').value;
  const client=state.clients.find(c=>c.id===clientId&&c.status==='active');
  if(!client)return notify('اختر عميلاً نشطاً صالحاً.',true);
```

## Admin tab activation and Users/Roles render/load routing

**Source lines:** `5660-5670`

```javascript
  document.querySelectorAll('.nav[data-tab],.nav-sub[data-subtab]').forEach(button=>button.addEventListener('click',()=>{
   const tab=button.dataset.tab||button.dataset.subtab;
   if(tab==='operations'){state.operationOverviewSessionIds=null;state.operationPage=1;renderGlobalOperations();}
   activateTab(tab);
   if(tab==='audit')loadAudit().catch(e=>fail('تعذر تحديث سجل التدقيق',e));
   if(tab==='license'&&state.platformOwner)loadLicenseSettings();
   if(tab==='clients'&&state.platformOwner)loadClients();
   if(tab==='roles'){renderRoles();loadRoleCatalog().catch(e=>fail('تعذر تحميل دليل الأدوار',e));}
   if(tab==='members')renderMembers();
   if(tab==='teams')loadTeams().catch(e=>fail('تعذر تحميل فرق العمل',e));
   if(tab==='products')switchCatalogView(state.catalogView||'global');
```

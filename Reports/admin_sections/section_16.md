# Section 16: Client Manager and Role Administration

**Line Range:** Lines 4501 to 4800 (Total: 300 lines)
**Purpose:** Implements client-manager administration and custom role editing and permissions-management dialogs.
**Contents:**
- Client manager editing, status toggling, password reset, and event binding.
- Custom role editing and role-management dialogs: `resetCustomRole`, `openRoleEditor`, and `openRoleManagementDialog`.
- Client-manager fields include `cfManagerName`, `cfManagerUsername`, `cfManagerEmail`, and `cfManagerPassword`.

---

## Verbatim Code

```text
4501 |   document.querySelectorAll('[data-client-manager-reset]').forEach(b=>b.onclick=()=>{const m=managers.find(x=>x.id===b.dataset.clientManagerReset);if(m){window.Swal.close();resetClientManagerPassword(client,m);}});
4502 |  }});
4503 | }
4504 | function openClientManagerForm(clientId,manager=null){
4505 |  const client=clientById(clientId);if(!client)return notify('تعذر العثور على العميل.',true);
4506 |  const edit=!!manager;
4507 |  const html='<div class="cf-client-modal"><div class="cf-client-modal-head"><div><b>'+(edit?'تعديل بيانات المدير':'إضافة أو ربط مدير عميل')+'</b><small>'+esc(client.name)+' · '+esc(client.code)+'</small></div></div>'+
4508 |   '<form id="cfClientManagerForm" class="fields" autocomplete="off">'+
4509 |   '<div class="field full"><label for="cfManagerName">الاسم الظاهر *</label><input id="cfManagerName" required minlength="2" maxlength="120" value="'+esc(manager?.display_name||'')+'"></div>'+
4510 |   '<div class="field"><label for="cfManagerUsername">اسم المستخدم *</label><input id="cfManagerUsername" required minlength="2" maxlength="100" value="'+esc(manager?.username||'')+'"></div>'+
4511 |   (edit?'<div class="field"><label>حالة العضوية</label><input value="'+esc(clientStatusLabel(manager.status))+'" disabled></div>':'<div class="field"><label for="cfManagerEmail">البريد الإلكتروني *</label><input id="cfManagerEmail" required type="email" maxlength="254" autocomplete="off" placeholder="name@company.com"></div>'+
4512 |    '<div class="field full"><label for="cfManagerPassword">كلمة المرور الأولية (للحساب الجديد فقط)</label><input id="cfManagerPassword" type="password" minlength="10" autocomplete="new-password" placeholder="اتركها فارغة عند ربط حساب موجود"><small class="hint">الحساب الموجود يجب أن يكون مؤكداً؛ لن تتغير كلمة مروره.</small></div>')+
4513 |   '<div class="field full actions"><button id="cfManagerCancel" class="soft" type="button">إلغاء</button><button class="primary" type="submit">'+(edit?'حفظ بيانات المدير':'إنشاء / ربط المدير')+'</button></div></form></div>';
4514 |  window.Swal.fire({html,width:700,showConfirmButton:false,showCancelButton:false,allowOutsideClick:false,customClass:{popup:'cf-swal-popup cf-client-swal'},didOpen:()=>{
4515 |   $('cfManagerCancel').onclick=()=>window.Swal.close();
4516 |   $('cfClientManagerForm').addEventListener('submit',async e=>{
4517 |    e.preventDefault();const form=e.currentTarget;setBusy(form,true);
4518 |    try{
4519 |     const displayName=$('cfManagerName').value.trim(),username=$('cfManagerUsername').value.trim();
4520 |     if(displayName.length<2||username.length<2)throw new Error('أدخل اسماً واسم مستخدم صالحين.');
4521 |     if(edit){
4522 |      const result=await db.from('count_client_members').update({display_name:displayName,username}).eq('id',manager.id).eq('client_id',clientId);
4523 |      if(result.error)throw result.error;
4524 |      const auditError=await writeClientAudit(clientId,'client_manager.updated','client_member',manager.id,{changed_fields:['display_name','username']});
4525 |      window.Swal.close();await loadClients();notify('تم تحديث بيانات مدير العميل.');if(auditError)notify('تم التحديث، لكن تعذر تسجيل حدث التدقيق.',true);
4526 |     }else{
4527 |      const email=$('cfManagerEmail').value.trim().toLowerCase(),password=$('cfManagerPassword').value;
4528 |      if(!email)throw new Error('البريد الإلكتروني مطلوب.');
4529 |      const {data,error}=await db.functions.invoke('counting-provision-member',{body:{action:'create_client_admin',client_id:clientId,email,password,display_name:displayName,username}});
4530 |      if(error)throw error;if(!data?.ok)throw new Error(data?.error||'تعذر إنشاء أو ربط مدير العميل.');
4531 |      window.Swal.close();await loadClients();
4532 |      notify(data.membership_reused?'الحساب مرتبط بالفعل بهذا العميل.':data.account_reused?'تم ربط الحساب الموجود دون تغيير كلمة مروره.':'تم إنشاء حساب مدير العميل وربطه بنجاح.');
4533 |     }
4534 |     openClientManagers(clientId);
4535 |    }catch(error){fail(edit?'تعذر تحديث مدير العميل':'تعذر إنشاء / ربط مدير العميل',error);}
4536 |    finally{setBusy(form,false);}
4537 |   });
4538 |  }});
4539 | }
4540 | async function toggleClientManagerStatus(client,manager){
4541 |  if(!state.platformOwner||manager.status==='removed')return;
4542 |  const next=manager.status==='active'?'paused':'active';
4543 |  if(!await confirmAction(next==='paused'?'سيتم إيقاف دخول المدير إلى مساحة هذا العميل مع الاحتفاظ بعضويته وسجلها.':'سيتم إعادة تفعيل عضوية المدير في مساحة العميل. هل تريد المتابعة؟',{title:next==='paused'?'إيقاف مدير العميل':'إعادة تفعيل مدير العميل',confirmText:next==='paused'?'إيقاف العضوية':'إعادة التفعيل'}))return;
4544 |  const {error}=await db.from('count_client_members').update({status:next}).eq('id',manager.id).eq('client_id',client.id);
4545 |  if(error)return fail('تعذر تغيير حالة مدير العميل',error);
4546 |  const auditError=await writeClientAudit(client.id,next==='paused'?'client_manager.paused':'client_manager.reactivated','client_member',manager.id,{previous_status:manager.status,status:next});
4547 |  await loadClients();notify(next==='paused'?'تم إيقاف عضوية المدير دون حذفها.':'تمت إعادة تفعيل عضوية المدير.');
4548 |  if(auditError)notify('تم تغيير الحالة، لكن تعذر تسجيل حدث التدقيق.',true);
4549 |  openClientManagers(client.id);
4550 | }
4551 | async function resetClientManagerPassword(client,manager){
4552 |  const result=await window.Swal.fire({title:'إعادة تعيين كلمة المرور',text:'سيتم تغيير كلمة مرور حساب الدخول المرتبط بالمدير؛ لن يتغير البريد أو اسم المستخدم.',input:'password',inputLabel:'كلمة المرور الجديدة',inputAttributes:{autocomplete:'new-password',minlength:'10',maxlength:'128'},showCancelButton:true,confirmButtonText:'تغيير كلمة المرور',cancelButtonText:'إلغاء',reverseButtons:true,focusCancel:true,customClass:{popup:'cf-swal-popup'},inputValidator:value=>String(value||'').length<10?'كلمة المرور يجب ألا تقل عن 10 أحرف.':undefined});
4553 |  if(!result.isConfirmed)return;
4554 |  try{
4555 |   const {data,error}=await db.functions.invoke('counting-provision-member',{body:{action:'reset_password',member_type:'client',client_id:client.id,member_id:manager.id,new_password:String(result.value||'')}});
4556 |   if(error)throw error;if(!data?.ok)throw new Error(data?.error||'تعذر إعادة تعيين كلمة المرور.');
4557 |   notify('تم تغيير كلمة مرور مدير العميل بنجاح.');
4558 |  }catch(error){fail('تعذر إعادة تعيين كلمة المرور',error);}
4559 | }
4560 | function bindClientDirectoryEvents(){
4561 |  $('clientAdd').onclick=()=>openClientModal(null);
4562 |  $('clientRefresh').onclick=()=>Promise.all([loadClientDirectorySummary(),loadClientDirectory()]).catch(e=>fail('تعذر تحديث دليل العملاء',e));
4563 |  $('clientStatusFilter').onchange=()=>{state.clientDirectoryPage=1;loadClientDirectory().catch(e=>fail('تعذر تطبيق حالة العميل',e));};
4564 |  $('clientSearch').oninput=()=>{clearTimeout(state.clientSearchTimer);state.clientSearchTimer=setTimeout(()=>{state.clientDirectoryPage=1;loadClientDirectory().catch(e=>fail('تعذر البحث في العملاء',e));},260);};
4565 |  $('clientClearFilters').onclick=()=>{$('clientSearch').value='';$('clientStatusFilter').value='all';state.clientDirectoryPage=1;loadClientDirectory().catch(e=>fail('تعذر مسح المرشحات',e));};
4566 | }
4567 | bindClientDirectoryEvents();
4568 |
4569 | function syncRoleScopeGuidance(){
4570 |  const roleClientId=state.platformOwner?state.roleClientId:(state.clientId||state.project?.client_id||null);
4571 |  const roleId=$('customRoleId')?.value||'',currentRole=roleId?state.roleMap?.get(roleId):null;
4572 |  const isSystemRole=Boolean(currentRole?.is_system),available=Boolean(state.platformOwner||roleClientId);
4573 |  const hint=$('roleScopeHint'),notice=$('roleEditorModeNotice');
4574 |  if(hint)hint.textContent=state.platformOwner
4575 |   ?(roleClientId?'تظهر هنا الأدوار المخصصة لهذا العميل فقط، إلى جانب الأدوار الوظيفية الأساسية.':'الدور عام ومستقل عن أي عميل أو تكليف؛ تظهر الأدوار الوظيفية الأساسية والأدوار المخصصة العامة القابلة لإعادة الاستخدام.')
4576 |   :'تظهر الأدوار المخصصة التابعة للعميل المرتبط بحسابك فقط.';
4577 |  if(notice)notice.textContent=isSystemRole
4578 |   ?'أنت تعدّل صلاحيات الدور الوظيفي «'+currentRole.name+'». اسم الدور ومفتاحه ثابتان؛ التغيير هنا يحدّث صلاحيات جميع المستخدمين المسند إليهم هذا الدور.'
4579 |   :roleId
4580 |    ?'أنت تعدّل دوراً مخصصاً محفوظاً. ستُحفظ بيانات الدور ومربعات الصلاحيات معاً في معاملة واحدة.'
4581 |    :'أنشئ دوراً مخصصاً ثم اختر التبويبات والصلاحيات التي يحتاجها.';
4582 |  if($('roleManagementTitle'))$('roleManagementTitle').textContent=isSystemRole?'صلاحيات الدور الوظيفي: '+currentRole.name:roleId?'تعديل الدور المخصص':'إنشاء دور مخصص';
4583 |  if($('customRoleName'))$('customRoleName').disabled=!available||isSystemRole;
4584 |  if($('customRoleDescription'))$('customRoleDescription').disabled=!available||isSystemRole;
4585 |  if($('customRoleKey'))$('customRoleKey').disabled=Boolean(roleId);
4586 |  if($('saveCustomRole')){$('saveCustomRole').disabled=!available||Boolean(isSystemRole&&!state.platformOwner);$('saveCustomRole').textContent=isSystemRole?'حفظ صلاحيات الدور الوظيفي':roleId?'حفظ تعديلات الدور':'إنشاء الدور والصلاحيات';}
4587 |  if($('resetCustomRole'))$('resetCustomRole').disabled=!available;
4588 |  if($('deleteCustomRoleFromEditor')){
4589 |   const deletable=Boolean(currentRole&&!currentRole.is_system&&currentRole.scope==='project'&&(state.platformOwner||(!state.projectRoleMode&&state.canManageRoles&&currentRole.client_id===roleClientId)));
4590 |   $('deleteCustomRoleFromEditor').classList.toggle('hidden',!deletable);
4591 |   $('deleteCustomRoleFromEditor').disabled=!deletable;
4592 |  }
4593 |  $('rolePermissionOptions')?.querySelectorAll('input').forEach(input=>input.disabled=!available||Boolean(isSystemRole&&!state.platformOwner));
4594 |}
4595 |function resetCustomRole(){
4596 |  $('customRoleForm').reset();$('customRoleId').value='';$('customRoleKey').value='';
4597 |  $('customRoleKey').disabled=false;$('customRoleName').disabled=false;$('customRoleDescription').disabled=false;
4598 |  $('roleManagementTitle').textContent='إنشاء دور مخصص';
4599 |  renderRolePermissions([]);syncRoleScopeGuidance();
4600 |}
4601 |function openRoleEditor(role,mode='custom',initialPermissions=null){
4602 |  if(mode==='system'&&(!state.platformOwner||!role?.is_system||role.client_id!==null||role.scope!=='project'))return notify('هذا الدور الوظيفي غير متاح للتعديل.',true);
4603 |  if(mode!=='system'&&!state.platformOwner&&(!state.canManageRoles||state.projectRoleMode))return notify('لا تملك صلاحية إدارة الأدوار.',true);
4604 |  resetCustomRole();
4605 |  if(role){$('customRoleId').value=role.id;$('customRoleKey').value=role.role_key||'';$('customRoleName').value=role.name||'';$('customRoleDescription').value=role.description||'';}
4606 |  const selected=initialPermissions||[...(state.rolePermissions.get(role?.id)||[])];
4607 |  renderRolePermissions(selected);syncRoleScopeGuidance();
4608 |  openWorkspaceDialog('roleManagementPanel',mode==='system'?'rolePermissionOptions':'customRoleName');
4609 |}
4610 |function openRoleManagementDialog(){
4611 |  if(!state.platformOwner&&(!state.canManageRoles||state.projectRoleMode))return notify('لا تملك صلاحية إدارة الأدوار.',true);
4612 |  openRoleEditor(null,'custom',[]);
4613 |}
4614 |let memberCreateAssignableRoles=[],memberCreateRoleRequestToken=0,memberCreateExistingAccount=null;
4615 | function syncMemberCreateSubmit(){
4616 |  const projectId=$('memberCreateProject')?.value||'';
4617 |  const roleId=$('memberRole')?.value||'';
4618 |  const role=memberCreateAssignableRoles.find(r=>r.id===roleId);
4619 |  const project=projectId?memberCreationProjects().find(p=>p.id===projectId):null;
4620 |  const projectAllowed=!projectId?Boolean(state.platformOwner&&!memberCreateExistingAccount):Boolean(project&&(state.platformOwner||state.memberManageProjects?.has(project.id)));
4621 |  const roleAllowed=Boolean(role&&role.scope==='project'&&role.is_active&&(state.platformOwner?(role.client_id===null||Boolean(project&&role.client_id===project.client_id)):Boolean(project&&(role.is_system||role.client_id===project.client_id))));
4622 |  const displayName=$('memberName')?.value.trim()||'';
4623 |  const email=$('memberEmail')?.value.trim()||'';
4624 |  const password=$('memberPassword')?.value||'';
4625 |  const passwordReady=Boolean(memberCreateExistingAccount)||!password||password.length>=10;
4626 |  $('memberCreateSubmit').disabled=!(displayName.length>=2&&email.includes('@')&&roleAllowed&&projectAllowed&&passwordReady);
4627 | }
4628 | async function loadMemberCreateAssignableRoles(){
4629 |  const requestToken=++memberCreateRoleRequestToken;
4630 |  if(!state.roles?.length)await loadRoleCatalog();
4631 |  if(requestToken!==memberCreateRoleRequestToken)return;
4632 |  const projectId=$('memberCreateProject')?.value||'';
4633 |  const project=projectId?memberCreationProjects().find(p=>p.id===projectId):null;
4634 |  const candidates=(state.roles||[]).filter(role=>role.scope==='project'&&role.is_active);
4635 |  if(state.platformOwner&&project){
4636 |   // Server RPC returns active global roles and client roles eligible for this exact project.
4637 |   const {data,error}=await db.rpc('count_project_assignable_roles',{p_project_id:project.id});
4638 |   if(error)throw error;
4639 |   if(requestToken!==memberCreateRoleRequestToken)return;
4640 |   memberCreateAssignableRoles=(data||[]).map(role=>({...role,is_active:true}));
4641 |  }else if(state.platformOwner){
4642 |   // Standalone account creation has no client context; only reusable global roles are eligible.
4643 |   memberCreateAssignableRoles=candidates.filter(role=>role.client_id===null);
4644 |  }else{
4645 |   memberCreateAssignableRoles=candidates.filter(role=>project&&(role.is_system||role.client_id===project.client_id));
4646 |  }
4647 |  $('memberRole').innerHTML='<option value="">اختر الدور</option>'+memberCreateAssignableRoles.map(role=>'<option value="'+esc(role.id)+'">'+esc(role.name)+(role.is_system?' · نظامي':role.client_id?' · مخصص للعميل':' · عام')+'</option>').join('');
4648 |  $('memberRole').disabled=!memberCreateAssignableRoles.length;
4649 |  $('memberRoleHelp').textContent=memberCreateAssignableRoles.length
4650 |   ?(project?'سيُنشأ الحساب ويرتبط بعضوية هذا التكليف فوراً. صلاحيات دخول التطبيقات تُحسب من دور العضوية في هذا التكليف.':'هذا الدور الافتراضي لا يمنح دخولاً فعلياً لتطبيقات الجرد قبل ربط الحساب بعضوية مشروع نشطة.')
4651 |   :'لا توجد أدوار مناسبة لهذا النطاق؛ أنشئ دوراً عاماً أولاً أو راجع صلاحية إدارة التكليف.';
4652 |  if(memberCreateExistingAccount?.role_id&&memberCreateAssignableRoles.some(role=>role.id===memberCreateExistingAccount.role_id))$('memberRole').value=memberCreateExistingAccount.role_id;
4653 |  if(project){
4654 |   const client=state.clients.find(x=>x.id===project.client_id);
4655 |   $('memberCreateProjectScope').textContent='سيُنشأ الحساب ويرتبط بعضوية تشغيلية في هذا التكليف: '+project.name+' · '+project.code+' — '+(client?.name||'العميل')+'. صلاحيات التطبيق ستُقرأ من دور هذه العضوية.';
4656 |  }else{
4657 |   $('memberCreateProjectScope').textContent='حساب مستقل بلا عضوية مشروع. لن يستطيع دخول أي تطبيق تشغيلي حتى يتم ربطه لاحقاً بعضوية نشطة.';
4658 |  }
4659 |  syncMemberCreateSubmit();
4660 | }
4661 | async function openMemberCreateDialog(accountId=null){
4662 |  $('memberForm').reset();
4663 |  memberCreateRoleRequestToken++;
4664 |  memberCreateExistingAccount=accountId?(state.allAccounts||[]).find(x=>x.user_id===accountId)||null:null;
4665 |  const projects=memberCreationProjects();
4666 |  const emptyProjectOption=memberCreateExistingAccount
4667 |   ?'<option value="">اختر التكليف لربط هذا الحساب</option>'
4668 |   :'<option value="">حساب مستقل — لا يتيح دخول التطبيقات حتى الربط</option>';
4669 |  $('memberCreateProject').innerHTML=emptyProjectOption+projects.map(project=>{
4670 |   const client=state.clients.find(x=>x.id===project.client_id);
4671 |   return '<option value="'+esc(project.id)+'">'+esc(project.name)+' · '+esc(project.code)+' — '+esc(client?.name||'العميل')+'</option>';
4672 |  }).join('');
4673 |  const activeProjects=projects.filter(project=>project.status==='active');
4674 |  if(activeProjects.length===1)$('memberCreateProject').value=activeProjects[0].id;
4675 |  $('memberCreateProject').disabled=!state.platformOwner&&!projects.length;
4676 |  $('memberCreateFields').classList.remove('hidden');
4677 |  $('memberCreatePrerequisite').classList.add('hidden');
4678 |  $('memberCreateTitle').textContent=memberCreateExistingAccount?'ربط المستخدم بتكليف':'مستخدم جديد';
4679 |  $('memberCreateSubmit').textContent=memberCreateExistingAccount?'ربط المستخدم بالتكليف':'إنشاء الحساب';
4680 |  if(memberCreateExistingAccount){
4681 |   $('memberName').value=memberCreateExistingAccount.display_name||'';
4682 |   $('memberEmail').value=memberCreateExistingAccount.email||'';
4683 |   $('memberEmail').disabled=true;
4684 |   $('memberPassword').value='';
4685 |   $('memberPassword').disabled=true;
4686 |   $('memberCreateProject').value='';
4687 |  }else{
4688 |   $('memberEmail').disabled=false;
4689 |   $('memberPassword').disabled=false;
4690 |  }
4691 |  $('memberCreateProjectHelp').textContent=memberCreateExistingAccount
4692 |   ?'اختر ملف التكليف لإنشاء عضوية لهذا الحساب الموجود. لن تُنشأ هوية جديدة أو تتغير كلمة المرور.'
4693 |   :'اختر ملف التكليف لربط الحساب بعضوية تشغيلية من البداية. ترك الاختيار على «حساب مستقل» ينشئ هوية الدخول فقط؛ لا يستطيع الحساب دخول تطبيق العد أو المشرف أو المراقبة قبل ربطه بعضوية مشروع نشطة.';
4694 |  await loadMemberCreateAssignableRoles();
4695 |  openWorkspaceDialog('memberCreateModal','memberName');
4696 | }
4697 | async function loadRoleCatalog(){
4698 |  if(!state.user)return;
4699 |  if(state.platformOwner&&$('roleClientScope')){$('roleClientScope').innerHTML='<option value="">عام — لجميع العملاء والتكليفات</option>'+(state.clients||[]).map(c=>'<option value="'+esc(c.id)+'">'+esc(c.name)+' · '+esc(c.code)+'</option>').join('');$('roleClientScope').value=state.roleClientId||'';}
4700 |  if(!state.platformOwner&&(state.projectRoleMode||!state.canManageRoles)){const projects=(state.projects||[]).filter(p=>state.projectRoleMode?state.projectModeAccess.get(p.id)?.teamManage:state.memberManageProjects?.has(p.id)),rows=[];for(const p of projects){const r=await db.rpc('count_project_assignable_roles',{p_project_id:p.id});if(r.error)throw r.error;rows.push(...(r.data||[]).map(x=>({...x,is_active:true})));}state.roles=[...new Map(rows.map(x=>[x.id,x])).values()];state.permissions=[];state.roleMap=new Map(state.roles.map(x=>[x.id,x]));state.rolePermissions=new Map();if($('memberRole'))$('memberRole').innerHTML='<option value="">اختر الدور</option>'+state.roles.filter(r=>r.scope==='project'&&r.is_active).map(r=>'<option value="'+esc(r.id)+'">'+esc(r.name)+'</option>').join('');renderMembers();return;}
4701 |  const roleClientId=state.platformOwner?state.roleClientId:state.clientId;
4702 |  const [systemResult,globalRoleResult,customResult,permissionResult]=await Promise.all([
4703 |   db.from('count_roles').select('id,client_id,role_key,name,description,scope,is_system,is_active').eq('is_system',true).order('name'),
4704 |   state.platformOwner
4705 |    ?db.from('count_roles').select('id,client_id,role_key,name,description,scope,is_system,is_active').is('client_id',null).eq('is_system',false).eq('scope','project').order('name')
4706 |    :Promise.resolve({data:[],error:null}),
4707 |   roleClientId
4708 |    ?db.from('count_roles').select('id,client_id,role_key,name,description,scope,is_system,is_active').eq('client_id',roleClientId).eq('is_system',false).order('name')
4709 |    :Promise.resolve({data:[],error:null}),
4710 |   db.from('count_permissions').select('code,name,permission_group,scope,description,is_sensitive').eq('scope','project').order('permission_group').order('name')
4711 |  ]);
4712 |  if(systemResult.error)throw systemResult.error;if(globalRoleResult.error)throw globalRoleResult.error;if(customResult.error)throw customResult.error;if(permissionResult.error)throw permissionResult.error;
4713 |  state.roles=[...(systemResult.data||[]),...(globalRoleResult.data||[]),...(customResult.data||[])];state.permissions=permissionResult.data||[];state.roleMap=new Map(state.roles.map(x=>[x.id,x]));
4714 |  if($('memberRole'))$('memberRole').innerHTML='<option value="">اختر الدور</option>'+state.roles.filter(r=>r.scope==='project'&&r.is_active&&(r.is_system||r.client_id===null)).map(r=>'<option value="'+esc(r.id)+'">'+esc(r.name)+(r.is_system?' · نظامي':' · عام')+'</option>').join('');
4715 |  const selectedPermissions=[...(state.roleEditorPermissions||new Set([...$('rolePermissionOptions').querySelectorAll('input:checked')].map(input=>input.value)))];
4716 |  const ids=state.roles.map(x=>x.id);let grants=[];for(let i=0;i<ids.length;i+=100){const g=await db.from('count_role_permissions').select('role_id,permission_code').in('role_id',ids.slice(i,i+100));if(g.error)throw g.error;grants.push(...(g.data||[]));}
4717 |  state.rolePermissions=new Map();for(const g of grants){if(!state.rolePermissions.has(g.role_id))state.rolePermissions.set(g.role_id,new Set());state.rolePermissions.get(g.role_id).add(g.permission_code);}
4718 |  renderRolePermissions(selectedPermissions);syncRoleScopeGuidance();renderCustomRoles();renderMembers();
4719 | } function rolePermissionGroupLabel(group){
4720 |   return ({
4721 |    alerts:'التنبيهات',catalog:'الأصناف ودليل المنتجات',control:'المراقبة والرقابة',
4722 |    counting:'العد الميداني',devices:'أجهزة الجرد',exports:'التصدير والتقارير',
4723 |    locations:'الفروع والمواقع',operations:'العمليات',projects:'ملفات التكليف',
4724 |    reconciliation:'المطابقة والمراجعة',team:'فرق العمل'
4725 |   })[group]||'صلاحيات أخرى';
4726 |  }
4727 |  function rolePermissionOptionMarkup(permission,checked,isApp=false){
4728 |   const details={
4729 |    'app.admin.access':'الدخول إلى مساحة الإدارة المحدودة وفق الصلاحيات التشغيلية الممنوحة',
4730 |    'app.counter.access':'فتح تطبيق العد الميداني وتسجيل كميات الأصناف',
4731 |    'app.supervisor.access':'فتح تطبيق المشرف لمتابعة الفريق وإدارة عمليات الجرد',
4732 |    'app.monitoring.access':'فتح شاشة المراقبة ومراجعة سير الجرد'
4733 |   };
4734 |   const description=details[permission.code]||permission.description||('ضمن مجموعة '+rolePermissionGroupLabel(permission.permission_group));
4735 |   return '<label class="cf-role-option'+(isApp?' cf-role-app-option':'')+'"><input type="checkbox" data-role-permission value="'+esc(permission.code)+'" '+(checked?'checked':'')+'><span class="cf-role-option-copy"><strong>'+esc(permission.name)+'</strong><small>'+esc(description)+'</small></span>'+(permission.is_sensitive?'<span class="cf-role-option-tag">حساسة</span>':'')+'</label>';
4736 |  }
4737 |  function renderRolePermissionGroups(targetId,permissions,selectedSet,query,emptyMessage){
4738 |   const target=$(targetId),matching=permissions.filter(permission=>{
4739 |    const groupLabel=rolePermissionGroupLabel(permission.permission_group);
4740 |    return !query||[permission.name,permission.code,permission.description,groupLabel].some(value=>String(value||'').toLowerCase().includes(query));
4741 |   });
4742 |   if(!matching.length){target.innerHTML='<div class="cf-role-permission-empty">'+esc(emptyMessage)+'</div>';return;}
4743 |   const groups=new Map();
4744 |   for(const permission of matching){
4745 |    const key=permission.permission_group||'other';
4746 |    if(!groups.has(key))groups.set(key,[]);
4747 |    groups.get(key).push(permission);
4748 |   }
4749 |   target.innerHTML=[...groups.entries()].map(([group,items])=>'<section class="cf-role-permission-group"><h5 class="cf-role-permission-group-title">'+esc(rolePermissionGroupLabel(group))+'</h5>'+items.map(permission=>rolePermissionOptionMarkup(permission,selectedSet.has(permission.code))).join('')+'</section>').join('');
4750 |  }
4751 |  function renderRolePermissions(selected=[]){
4752 |   const set=new Set(selected);
4753 |   state.roleEditorPermissions=set;
4754 |   const query=String($('rolePermissionSearch')?.value||'').trim().toLowerCase();
4755 |   const selectable=state.permissions.filter(permission=>permission.scope==='project'&&permission.code!=='platform.license.manage'&&(state.platformOwner||!['role.manage','client.members.manage','client.manage'].includes(permission.code)));
4756 |   const apps=selectable.filter(permission=>permission.code.startsWith('app.'));
4757 |   const operational=selectable.filter(permission=>!permission.code.startsWith('app.'));
4758 |   const appSelected=apps.filter(permission=>set.has(permission.code)).length;
4759 |   $('rolePermissionSelectedCount').textContent=set.size.toLocaleString('ar-EG');
4760 |   $('rolePermissionAddCount').textContent=Math.max(0,selectable.length-set.size).toLocaleString('ar-EG');
4761 |   $('rolePermissionAppCount').textContent=appSelected.toLocaleString('ar-EG')+' / '+apps.length.toLocaleString('ar-EG');
4762 |   $('rolePermissionGrantedBoxCount').textContent=operational.filter(permission=>set.has(permission.code)).length.toLocaleString('ar-EG');
4763 |   $('rolePermissionAvailableBoxCount').textContent=operational.filter(permission=>!set.has(permission.code)).length.toLocaleString('ar-EG');
4764 |   const appLabels={'app.admin.access':'مساحة الإدارة','app.counter.access':'تطبيق العد','app.supervisor.access':'تطبيق المشرف','app.monitoring.access':'شاشة المراقبة'};
4765 |   const matchingApps=apps.filter(permission=>!query||[permission.name,permission.code,appLabels[permission.code]].some(value=>String(value||'').toLowerCase().includes(query)));
4766 |   $('rolePermissionApps').innerHTML=matchingApps.length
4767 |    ?matchingApps.map(permission=>rolePermissionOptionMarkup(permission,set.has(permission.code),true)).join('')
4768 |    :'<div class="cf-role-permission-empty">لا توجد تطبيقات أو تبويبات مطابقة للبحث.</div>';
4769 |   renderRolePermissionGroups('rolePermissionGranted',operational.filter(permission=>set.has(permission.code)),set,query,'لا توجد صلاحيات تشغيلية ممنوحة تطابق البحث.');
4770 |   renderRolePermissionGroups('rolePermissionAvailable',operational.filter(permission=>!set.has(permission.code)),set,query,'لا توجد صلاحيات إضافية مطابقة للبحث.');
4771 |   syncRoleScopeGuidance();
4772 |  }
4773 | async function deleteCustomProjectRole(id,{fromEditor=false}={}){
4774 |  const role=state.roleMap?.get(id),roleClientId=state.clientId||state.project?.client_id||null;
4775 |  const canManageRole=Boolean(state.platformOwner||(!state.projectRoleMode&&state.canManageRoles&&role?.client_id===roleClientId));
4776 |  if(!canManageRole||!role||role.is_system||role.scope!=='project')return notify('لا يمكن حذف هذا الدور؛ تحقق من النطاق والصلاحيات. الأدوار الوظيفية الأساسية محمية.',true);
4777 |  try{
4778 |   const [memberUsage,accountUsage,clientUsage]=await Promise.all([
4779 |    db.from('count_members').select('id',{count:'exact',head:true}).eq('role_id',id),
4780 |    db.from('count_user_accounts').select('user_id',{count:'exact',head:true}).eq('default_role_id',id),
4781 |    db.from('count_client_members').select('id',{count:'exact',head:true}).eq('role_id',id)
4782 |   ]);
4783 |   if(memberUsage.error)throw memberUsage.error;
4784 |   if(accountUsage.error)throw accountUsage.error;
4785 |   if(clientUsage.error)throw clientUsage.error;
4786 |   if(memberUsage.count||accountUsage.count||clientUsage.count)return notify('لا يمكن حذف الدور لأنه مسند إلى حساب أو عضوية (مشروع أو عميل). أعد إسناد المستخدمين أولاً.');
4787 |   if(!await confirmAction('سيُحذف الدور المخصص وصلاحياته نهائياً. لا يمكن التراجع عن الحذف.',{title:'حذف الدور المخصص',confirmText:'حذف الدور'}))return;
4788 |   const result=await db.from('count_roles').delete().eq('id',id);
4789 |   if(result.error)throw result.error;
4790 |   if(fromEditor){closeWorkspaceDialog('roleManagementPanel');resetCustomRole();}
4791 |   await loadRoleCatalog();
4792 |   notify('تم حذف الدور المخصص غير المستخدم وصلاحياته.');
4793 |  }catch(error){fail('تعذر حذف الدور المخصص',error);}
4794 | }
4795 | function renderCustomRoles(){
4796 |  const customList=$('customRoleList'),systemList=$('systemRoleList');
4797 |  if(!customList||!systemList)return;
4798 |  const systemRoles=state.roles.filter(r=>r.is_system&&r.client_id===null&&r.scope==='project');
4799 |  const custom=state.roles.filter(r=>r.scope==='project'&&!r.is_system&&r.client_id===(state.platformOwner?state.roleClientId:(state.clientId||state.project?.client_id||null)));
4800 |  const usedIds=new Set([...(state.allMembers||[]),...(state.allAccounts||[]).map(account=>({role_id:account.default_role_id}))].filter(row=>row.role_id).map(row=>row.role_id));
```

# Users — assignable roles and account-first creation

**Source:** `countflow-admin.html`  
**Source blob:** `5d8a574127e323e63b8f761ab913a95459606563`  
**All source excerpts below are verbatim from `main`; line ranges are original source line numbers. No application source was edited.

## Role editor scope checks; member creation project/role validation; eligible roles RPC; new account / attach existing account dialog

**Source lines:** `4807-4934`

```javascript
 function syncRoleScopeGuidance(){
  const roleClientId=state.platformOwner?state.roleClientId:(state.clientId||state.project?.client_id||null);
  const roleId=$('customRoleId')?.value||'',currentRole=roleId?state.roleMap?.get(roleId):null;
  const isSystemRole=Boolean(currentRole?.is_system),available=Boolean(state.platformOwner||roleClientId);
  const hint=$('roleScopeHint'),notice=$('roleEditorModeNotice');
  if(hint)hint.textContent=state.platformOwner
   ?(roleClientId?'تظهر هنا الأدوار المخصصة لهذا العميل فقط، إلى جانب الأدوار الوظيفية الأساسية.':'الدور عام ومستقل عن أي عميل أو تكليف؛ تظهر الأدوار الوظيفية الأساسية والأدوار المخصصة العامة القابلة لإعادة الاستخدام.')
   :'تظهر الأدوار المخصصة التابعة للعميل المرتبط بحسابك فقط.';
  if(notice)notice.textContent=isSystemRole
   ?'أنت تعدّل صلاحيات الدور الوظيفي «'+currentRole.name+'». اسم الدور ومفتاحه ثابتان؛ التغيير هنا يحدّث صلاحيات جميع المستخدمين المسند إليهم هذا الدور.'
   :roleId
    ?'أنت تعدّل دوراً مخصصاً محفوظاً. ستُحفظ بيانات الدور ومربعات الصلاحيات معاً في معاملة واحدة.'
    :'أنشئ دوراً مخصصاً ثم اختر التبويبات والصلاحيات التي يحتاجها.';
  if($('roleManagementTitle'))$('roleManagementTitle').textContent=isSystemRole?'صلاحيات الدور الوظيفي: '+currentRole.name:roleId?'تعديل الدور المخصص':'إنشاء دور مخصص';
  if($('customRoleName'))$('customRoleName').disabled=!available||isSystemRole;
  if($('customRoleDescription'))$('customRoleDescription').disabled=!available||isSystemRole;
  if($('customRoleKey'))$('customRoleKey').disabled=Boolean(roleId);
  if($('saveCustomRole')){$('saveCustomRole').disabled=!available||Boolean(isSystemRole&&!state.platformOwner);$('saveCustomRole').textContent=isSystemRole?'حفظ صلاحيات الدور الوظيفي':roleId?'حفظ تعديلات الدور':'إنشاء الدور والصلاحيات';}
  if($('resetCustomRole'))$('resetCustomRole').disabled=!available;
  if($('deleteCustomRoleFromEditor')){
   const deletable=Boolean(currentRole&&!currentRole.is_system&&currentRole.scope==='project'&&(state.platformOwner||(!state.projectRoleMode&&state.canManageRoles&&currentRole.client_id===roleClientId)));
   $('deleteCustomRoleFromEditor').classList.toggle('hidden',!deletable);
   $('deleteCustomRoleFromEditor').disabled=!deletable;
  }
  $('rolePermissionOptions')?.querySelectorAll('input').forEach(input=>input.disabled=!available||Boolean(isSystemRole&&!state.platformOwner));
}
function resetCustomRole(){
  $('customRoleForm').reset();$('customRoleId').value='';$('customRoleKey').value='';
  $('customRoleKey').disabled=false;$('customRoleName').disabled=false;$('customRoleDescription').disabled=false;
  $('roleManagementTitle').textContent='إنشاء دور مخصص';
  renderRolePermissions([]);syncRoleScopeGuidance();
}
function openRoleEditor(role,mode='custom',initialPermissions=null){
  if(mode==='system'&&(!state.platformOwner||!role?.is_system||role.client_id!==null||role.scope!=='project'))return notify('هذا الدور الوظيفي غير متاح للتعديل.',true);
  if(mode!=='system'&&!state.platformOwner&&(!state.canManageRoles||state.projectRoleMode))return notify('لا تملك صلاحية إدارة الأدوار.',true);
  resetCustomRole();
  if(role){$('customRoleId').value=role.id;$('customRoleKey').value=role.role_key||'';$('customRoleName').value=role.name||'';$('customRoleDescription').value=role.description||'';}
  const selected=initialPermissions||[...(state.rolePermissions.get(role?.id)||[])];
  renderRolePermissions(selected);syncRoleScopeGuidance();
  openWorkspaceDialog('roleManagementPanel',mode==='system'?'rolePermissionOptions':'customRoleName');
}
function openRoleManagementDialog(){
  if(!state.platformOwner&&(!state.canManageRoles||state.projectRoleMode))return notify('لا تملك صلاحية إدارة الأدوار.',true);
  openRoleEditor(null,'custom',[]);
}
let memberCreateAssignableRoles=[],memberCreateRoleRequestToken=0,memberCreateExistingAccount=null;
 function syncMemberCreateSubmit(){
  const projectId=$('memberCreateProject')?.value||'';
  const roleId=$('memberRole')?.value||'';
  const role=memberCreateAssignableRoles.find(r=>r.id===roleId);
  const project=projectId?memberCreationProjects().find(p=>p.id===projectId):null;
  const projectAllowed=!projectId?Boolean(state.platformOwner&&!memberCreateExistingAccount):Boolean(project&&(state.platformOwner||state.memberManageProjects?.has(project.id)));
  const roleAllowed=Boolean(role&&role.scope==='project'&&role.is_active&&(state.platformOwner?(role.client_id===null||Boolean(project&&role.client_id===project.client_id)):Boolean(project&&(role.is_system||role.client_id===project.client_id))));
  const displayName=$('memberName')?.value.trim()||'';
  const email=$('memberEmail')?.value.trim()||'';
  const password=$('memberPassword')?.value||'';
  const passwordReady=Boolean(memberCreateExistingAccount)||!password||password.length>=10;
  $('memberCreateSubmit').disabled=!(displayName.length>=2&&email.includes('@')&&roleAllowed&&projectAllowed&&passwordReady);
 }
 async function loadMemberCreateAssignableRoles(){
  const requestToken=++memberCreateRoleRequestToken;
  if(!state.roles?.length)await loadRoleCatalog();
  if(requestToken!==memberCreateRoleRequestToken)return;
  const projectId=$('memberCreateProject')?.value||'';
  const project=projectId?memberCreationProjects().find(p=>p.id===projectId):null;
  const candidates=(state.roles||[]).filter(role=>role.scope==='project'&&role.is_active);
  if(state.platformOwner&&project){
   // Server RPC returns active global roles and client roles eligible for this exact project.
   const {data,error}=await db.rpc('count_project_assignable_roles',{p_project_id:project.id});
   if(error)throw error;
   if(requestToken!==memberCreateRoleRequestToken)return;
   memberCreateAssignableRoles=(data||[]).map(role=>({...role,is_active:true}));
  }else if(state.platformOwner){
   // Standalone account creation has no client context; only reusable global roles are eligible.
   memberCreateAssignableRoles=candidates.filter(role=>role.client_id===null);
  }else{
   memberCreateAssignableRoles=candidates.filter(role=>project&&(role.is_system||role.client_id===project.client_id));
  }
  $('memberRole').innerHTML='<option value="">اختر الدور</option>'+memberCreateAssignableRoles.map(role=>'<option value="'+esc(role.id)+'">'+esc(role.name)+(role.is_system?' · نظامي':role.client_id?' · مخصص للعميل':' · عام')+'</option>').join('');
  $('memberRole').disabled=!memberCreateAssignableRoles.length;
  $('memberRoleHelp').textContent=memberCreateAssignableRoles.length
   ?(project?'سيُنشأ الحساب ويرتبط بعضوية هذا التكليف فوراً. صلاحيات دخول التطبيقات تُحسب من دور العضوية في هذا التكليف.':'هذا الدور الافتراضي لا يمنح دخولاً فعلياً لتطبيقات الجرد قبل ربط الحساب بعضوية مشروع نشطة.')
   :'لا توجد أدوار مناسبة لهذا النطاق؛ أنشئ دوراً عاماً أولاً أو راجع صلاحية إدارة التكليف.';
  if(memberCreateExistingAccount?.role_id&&memberCreateAssignableRoles.some(role=>role.id===memberCreateExistingAccount.role_id))$('memberRole').value=memberCreateExistingAccount.role_id;
  if(project){
   const client=state.clients.find(x=>x.id===project.client_id);
   $('memberCreateProjectScope').textContent='سيُنشأ الحساب ويرتبط بعضوية تشغيلية في هذا التكليف: '+project.name+' · '+project.code+' — '+(client?.name||'العميل')+'. صلاحيات التطبيق ستُقرأ من دور هذه العضوية.';
  }else{
   $('memberCreateProjectScope').textContent='حساب مستقل بلا عضوية مشروع. لن يستطيع دخول أي تطبيق تشغيلي حتى يتم ربطه لاحقاً بعضوية نشطة.';
  }
  syncMemberCreateSubmit();
 }
 async function openMemberCreateDialog(accountId=null){
  $('memberForm').reset();
  memberCreateRoleRequestToken++;
  memberCreateExistingAccount=accountId?(state.allAccounts||[]).find(x=>x.user_id===accountId)||null:null;
  const projects=memberCreationProjects();
  const emptyProjectOption=memberCreateExistingAccount
   ?'<option value="">اختر التكليف لربط هذا الحساب</option>'
   :'<option value="">حساب مستقل — لا يتيح دخول التطبيقات حتى الربط</option>';
  $('memberCreateProject').innerHTML=emptyProjectOption+projects.map(project=>{
   const client=state.clients.find(x=>x.id===project.client_id);
   return '<option value="'+esc(project.id)+'">'+esc(project.name)+' · '+esc(project.code)+' — '+esc(client?.name||'العميل')+'</option>';
  }).join('');
  const activeProjects=projects.filter(project=>project.status==='active');
  if(activeProjects.length===1)$('memberCreateProject').value=activeProjects[0].id;
  $('memberCreateProject').disabled=!state.platformOwner&&!projects.length;
  $('memberCreateFields').classList.remove('hidden');
  $('memberCreatePrerequisite').classList.add('hidden');
  $('memberCreateTitle').textContent=memberCreateExistingAccount?'ربط المستخدم بتكليف':'مستخدم جديد';
  $('memberCreateSubmit').textContent=memberCreateExistingAccount?'ربط المستخدم بالتكليف':'إنشاء الحساب';
  if(memberCreateExistingAccount){
   $('memberName').value=memberCreateExistingAccount.display_name||'';
   $('memberEmail').value=memberCreateExistingAccount.email||'';
   $('memberEmail').disabled=true;
   $('memberPassword').value='';
   $('memberPassword').disabled=true;
   $('memberCreateProject').value='';
  }else{
   $('memberEmail').disabled=false;
   $('memberPassword').disabled=false;
  }
  $('memberCreateProjectHelp').textContent=memberCreateExistingAccount
   ?'اختر ملف التكليف لإنشاء عضوية لهذا الحساب الموجود. لن تُنشأ هوية جديدة أو تتغير كلمة المرور.'
   :'اختر ملف التكليف لربط الحساب بعضوية تشغيلية من البداية. ترك الاختيار على «حساب مستقل» ينشئ هوية الدخول فقط؛ لا يستطيع الحساب دخول تطبيق العد أو المشرف أو المراقبة قبل ربطه بعضوية مشروع نشطة.';
  await loadMemberCreateAssignableRoles();
  openWorkspaceDialog('memberCreateModal','memberName');
 }
```

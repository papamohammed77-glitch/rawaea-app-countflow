# Users — role catalog, permission renderer and role save handlers

**Source:** `countflow-admin.html`  
**Source blob:** `5d8a574127e323e63b8f761ab913a95459606563`  
**All source excerpts below are verbatim from `main`; line ranges are original source line numbers. No application source was edited.

## Role catalog loaders, permissions, system/custom role renderer and role create/update/delete/save contract

**Source lines:** `4935-5120`

```javascript
 async function loadRoleCatalog(){
  if(!state.user)return;
  if(state.platformOwner&&$('roleClientScope')){$('roleClientScope').innerHTML='<option value="">عام — لجميع العملاء والتكليفات</option>'+(state.clients||[]).map(c=>'<option value="'+esc(c.id)+'">'+esc(c.name)+' · '+esc(c.code)+'</option>').join('');$('roleClientScope').value=state.roleClientId||'';}
  if(!state.platformOwner&&(state.projectRoleMode||!state.canManageRoles)){const projects=(state.projects||[]).filter(p=>state.projectRoleMode?state.projectModeAccess.get(p.id)?.teamManage:state.memberManageProjects?.has(p.id)),rows=[];for(const p of projects){const r=await db.rpc('count_project_assignable_roles',{p_project_id:p.id});if(r.error)throw r.error;rows.push(...(r.data||[]).map(x=>({...x,is_active:true})));}state.roles=[...new Map(rows.map(x=>[x.id,x])).values()];state.permissions=[];state.roleMap=new Map(state.roles.map(x=>[x.id,x]));state.rolePermissions=new Map();if($('memberRole'))$('memberRole').innerHTML='<option value="">اختر الدور</option>'+state.roles.filter(r=>r.scope==='project'&&r.is_active).map(r=>'<option value="'+esc(r.id)+'">'+esc(r.name)+'</option>').join('');renderMembers();if(state.teamOverviewReady===true)renderAdminOverview();return;}
  const roleClientId=state.platformOwner?state.roleClientId:state.clientId;
  const [systemResult,globalRoleResult,customResult,permissionResult]=await Promise.all([
   db.from('count_roles').select('id,client_id,role_key,name,description,scope,is_system,is_active').eq('is_system',true).order('name'),
   state.platformOwner
    ?db.from('count_roles').select('id,client_id,role_key,name,description,scope,is_system,is_active').is('client_id',null).eq('is_system',false).eq('scope','project').order('name')
    :Promise.resolve({data:[],error:null}),
   roleClientId
    ?db.from('count_roles').select('id,client_id,role_key,name,description,scope,is_system,is_active').eq('client_id',roleClientId).eq('is_system',false).order('name')
    :Promise.resolve({data:[],error:null}),
   db.from('count_permissions').select('code,name,permission_group,scope,description,is_sensitive').eq('scope','project').order('permission_group').order('name')
  ]);
  if(systemResult.error)throw systemResult.error;if(globalRoleResult.error)throw globalRoleResult.error;if(customResult.error)throw customResult.error;if(permissionResult.error)throw permissionResult.error;
  state.roles=[...(systemResult.data||[]),...(globalRoleResult.data||[]),...(customResult.data||[])];state.permissions=permissionResult.data||[];state.roleMap=new Map(state.roles.map(x=>[x.id,x]));
  if($('memberRole'))$('memberRole').innerHTML='<option value="">اختر الدور</option>'+state.roles.filter(r=>r.scope==='project'&&r.is_active&&(r.is_system||r.client_id===null)).map(r=>'<option value="'+esc(r.id)+'">'+esc(r.name)+(r.is_system?' · نظامي':' · عام')+'</option>').join('');
  const selectedPermissions=[...(state.roleEditorPermissions||new Set([...$('rolePermissionOptions').querySelectorAll('input:checked')].map(input=>input.value)))];
  const ids=state.roles.map(x=>x.id);let grants=[];for(let i=0;i<ids.length;i+=100){const g=await db.from('count_role_permissions').select('role_id,permission_code').in('role_id',ids.slice(i,i+100));if(g.error)throw g.error;grants.push(...(g.data||[]));}
  state.rolePermissions=new Map();for(const g of grants){if(!state.rolePermissions.has(g.role_id))state.rolePermissions.set(g.role_id,new Set());state.rolePermissions.get(g.role_id).add(g.permission_code);}
  renderRolePermissions(selectedPermissions);syncRoleScopeGuidance();renderCustomRoles();renderMembers();if(state.teamOverviewReady===true)renderAdminOverview();
 } function rolePermissionGroupLabel(group){
   return ({
    alerts:'التنبيهات',catalog:'الأصناف ودليل المنتجات',control:'المراقبة والرقابة',
    counting:'العد الميداني',devices:'أجهزة الجرد',exports:'التصدير والتقارير',
    locations:'الفروع والمواقع',operations:'العمليات',projects:'ملفات التكليف',
    reconciliation:'المطابقة والمراجعة',team:'فرق العمل'
   })[group]||'صلاحيات أخرى';
  }
  function rolePermissionOptionMarkup(permission,checked,isApp=false){
   const details={
    'app.admin.access':'الدخول إلى مساحة الإدارة المحدودة وفق الصلاحيات التشغيلية الممنوحة',
    'app.counter.access':'فتح تطبيق العد الميداني وتسجيل كميات الأصناف',
    'app.supervisor.access':'فتح تطبيق المشرف لمتابعة الفريق وإدارة عمليات الجرد',
    'app.monitoring.access':'فتح شاشة المراقبة ومراجعة سير الجرد'
   };
   const description=details[permission.code]||permission.description||('ضمن مجموعة '+rolePermissionGroupLabel(permission.permission_group));
   return '<label class="cf-role-option'+(isApp?' cf-role-app-option':'')+'"><input type="checkbox" data-role-permission value="'+esc(permission.code)+'" '+(checked?'checked':'')+'><span class="cf-role-option-copy"><strong>'+esc(permission.name)+'</strong><small>'+esc(description)+'</small></span>'+(permission.is_sensitive?'<span class="cf-role-option-tag">حساسة</span>':'')+'</label>';
  }
  function renderRolePermissionGroups(targetId,permissions,selectedSet,query,emptyMessage){
   const target=$(targetId),matching=permissions.filter(permission=>{
    const groupLabel=rolePermissionGroupLabel(permission.permission_group);
    return !query||[permission.name,permission.code,permission.description,groupLabel].some(value=>String(value||'').toLowerCase().includes(query));
   });
   if(!matching.length){target.innerHTML='<div class="cf-role-permission-empty">'+esc(emptyMessage)+'</div>';return;}
   const groups=new Map();
   for(const permission of matching){
    const key=permission.permission_group||'other';
    if(!groups.has(key))groups.set(key,[]);
    groups.get(key).push(permission);
   }
   target.innerHTML=[...groups.entries()].map(([group,items])=>'<section class="cf-role-permission-group"><h5 class="cf-role-permission-group-title">'+esc(rolePermissionGroupLabel(group))+'</h5>'+items.map(permission=>rolePermissionOptionMarkup(permission,selectedSet.has(permission.code))).join('')+'</section>').join('');
  }
  function renderRolePermissions(selected=[]){
   const set=new Set(selected);
   state.roleEditorPermissions=set;
   const query=String($('rolePermissionSearch')?.value||'').trim().toLowerCase();
   const selectable=state.permissions.filter(permission=>permission.scope==='project'&&permission.code!=='platform.license.manage'&&(state.platformOwner||!['role.manage','client.members.manage','client.manage'].includes(permission.code)));
   const apps=selectable.filter(permission=>permission.code.startsWith('app.'));
   const operational=selectable.filter(permission=>!permission.code.startsWith('app.'));
   const appSelected=apps.filter(permission=>set.has(permission.code)).length;
   $('rolePermissionSelectedCount').textContent=set.size.toLocaleString('ar-EG');
   $('rolePermissionAddCount').textContent=Math.max(0,selectable.length-set.size).toLocaleString('ar-EG');
   $('rolePermissionAppCount').textContent=appSelected.toLocaleString('ar-EG')+' / '+apps.length.toLocaleString('ar-EG');
   $('rolePermissionGrantedBoxCount').textContent=operational.filter(permission=>set.has(permission.code)).length.toLocaleString('ar-EG');
   $('rolePermissionAvailableBoxCount').textContent=operational.filter(permission=>!set.has(permission.code)).length.toLocaleString('ar-EG');
   const appLabels={'app.admin.access':'مساحة الإدارة','app.counter.access':'تطبيق العد','app.supervisor.access':'تطبيق المشرف','app.monitoring.access':'شاشة المراقبة'};
   const matchingApps=apps.filter(permission=>!query||[permission.name,permission.code,appLabels[permission.code]].some(value=>String(value||'').toLowerCase().includes(query)));
   $('rolePermissionApps').innerHTML=matchingApps.length
    ?matchingApps.map(permission=>rolePermissionOptionMarkup(permission,set.has(permission.code),true)).join('')
    :'<div class="cf-role-permission-empty">لا توجد تطبيقات أو تبويبات مطابقة للبحث.</div>';
   renderRolePermissionGroups('rolePermissionGranted',operational.filter(permission=>set.has(permission.code)),set,query,'لا توجد صلاحيات تشغيلية ممنوحة تطابق البحث.');
   renderRolePermissionGroups('rolePermissionAvailable',operational.filter(permission=>!set.has(permission.code)),set,query,'لا توجد صلاحيات إضافية مطابقة للبحث.');
   syncRoleScopeGuidance();
  }
 async function deleteCustomProjectRole(id,{fromEditor=false}={}){
  const role=state.roleMap?.get(id),roleClientId=state.clientId||state.project?.client_id||null;
  const canManageRole=Boolean(state.platformOwner||(!state.projectRoleMode&&state.canManageRoles&&role?.client_id===roleClientId));
  if(!canManageRole||!role||role.is_system||role.scope!=='project')return notify('لا يمكن حذف هذا الدور؛ تحقق من النطاق والصلاحيات. الأدوار الوظيفية الأساسية محمية.',true);
  try{
   const [memberUsage,accountUsage,clientUsage]=await Promise.all([
    db.from('count_members').select('id',{count:'exact',head:true}).eq('role_id',id),
    db.from('count_user_accounts').select('user_id',{count:'exact',head:true}).eq('default_role_id',id),
    db.from('count_client_members').select('id',{count:'exact',head:true}).eq('role_id',id)
   ]);
   if(memberUsage.error)throw memberUsage.error;
   if(accountUsage.error)throw accountUsage.error;
   if(clientUsage.error)throw clientUsage.error;
   if(memberUsage.count||accountUsage.count||clientUsage.count)return notify('لا يمكن حذف الدور لأنه مسند إلى حساب أو عضوية (مشروع أو عميل). أعد إسناد المستخدمين أولاً.');
   if(!await confirmAction('سيُحذف الدور المخصص وصلاحياته نهائياً. لا يمكن التراجع عن الحذف.',{title:'حذف الدور المخصص',confirmText:'حذف الدور'}))return;
   const result=await db.from('count_roles').delete().eq('id',id);
   if(result.error)throw result.error;
   if(fromEditor){closeWorkspaceDialog('roleManagementPanel');resetCustomRole();}
   await loadRoleCatalog();
   notify('تم حذف الدور المخصص غير المستخدم وصلاحياته.');
  }catch(error){fail('تعذر حذف الدور المخصص',error);}
 }
 function renderCustomRoles(){
  const customList=$('customRoleList'),systemList=$('systemRoleList');
  if(!customList||!systemList)return;
  const systemRoles=state.roles.filter(r=>r.is_system&&r.client_id===null&&r.scope==='project');
  const custom=state.roles.filter(r=>r.scope==='project'&&!r.is_system&&r.client_id===(state.platformOwner?state.roleClientId:(state.clientId||state.project?.client_id||null)));
  const usedIds=new Set([...(state.allMembers||[]),...(state.allAccounts||[]).map(account=>({role_id:account.default_role_id}))].filter(row=>row.role_id).map(row=>row.role_id));
  const roleUsers=id=>new Set([
   ...(state.allMembers||[]).filter(m=>m.role_id===id).map(m=>m.user_id),
   ...(state.allAccounts||[]).filter(account=>account.default_role_id===id).map(account=>account.user_id)
  ]).size;
  $('roleSystemCount').textContent=systemRoles.length;$('roleCustomCount').textContent=custom.length;
  $('roleUsedCount').textContent=custom.filter(r=>usedIds.has(r.id)).length;$('roleUnusedCount').textContent=custom.filter(r=>!usedIds.has(r.id)).length;
  const systemQuery=($('roleSearch')?.value||'').trim().toLowerCase();
  const visibleSystemRoles=systemRoles.filter(r=>[r.name,r.role_key,r.description].some(v=>String(v||'').toLowerCase().includes(systemQuery)));
  systemList.innerHTML=visibleSystemRoles.length?'<table><thead><tr><th>الدور الوظيفي</th><th>المفتاح</th><th>الصلاحيات</th><th>مستخدمون مسندون</th><th>الحالة</th><th>الإجراء</th></tr></thead><tbody>'+visibleSystemRoles.map(r=>{
   const use=roleUsers(r.id),editable=Boolean(state.platformOwner);
   return '<tr'+(editable?' data-edit-system-role="'+esc(r.id)+'" tabindex="0" aria-label="فتح صلاحيات الدور '+esc(r.name)+'"':'')+'><td><b>'+esc(r.name)+'</b><span class="sub">'+esc(r.description||'دور وظيفي أساسي')+'</span></td><td>'+esc(r.role_key)+'</td><td>'+(state.rolePermissions.get(r.id)?.size||0)+'</td><td>'+use+'</td><td>'+statusPill(r.is_active?'active':'paused')+'</td><td>'+(editable?'<span class="pill ok">اضغط لفتح الصلاحيات</span>':'<span class="pill">دور وظيفي محفوظ</span>')+'</td></tr>';
  }).join('')+'</tbody></table>':'<div class="empty">لا توجد أدوار وظيفية تطابق البحث.</div>';
  systemList.querySelectorAll('[data-edit-system-role]').forEach(row=>{
   const open=()=>{const role=state.roles.find(x=>x.id===row.dataset.editSystemRole);if(role)openRoleEditor(role,'system');};
   row.addEventListener('click',open);
   row.addEventListener('keydown',event=>{if(event.key==='Enter'||event.key===' '){event.preventDefault();open();}});
  });
  const q=($('customRoleSearch')?.value||'').trim().toLowerCase();
  const rows=custom.filter(r=>[r.name,r.role_key,r.description].some(v=>String(v||'').toLowerCase().includes(q)));
  customList.innerHTML=rows.length?'<table><thead><tr><th>الدور المخصص</th><th>الصلاحيات</th><th>مستخدمون مسندون</th><th>الحالة</th><th>الإدارة</th></tr></thead><tbody>'+rows.map(r=>{
   const use=roleUsers(r.id);
   return '<tr><td><button type="button" class="soft cf-role-name-link" data-edit-custom-role="'+esc(r.id)+'" aria-label="تعديل الدور '+esc(r.name)+'">'+esc(r.name)+'</button><span class="sub">'+esc(r.role_key)+' · '+esc(r.description||'بدون وصف')+'</span></td><td>'+(state.rolePermissions.get(r.id)?.size||0)+'</td><td>'+use+'</td><td>'+statusPill(r.is_active?'active':'paused')+'</td><td><div class="cf-inline-actions"><button type="button" class="soft" data-edit-custom-role="'+esc(r.id)+'">تعديل</button><button type="button" class="soft" data-clone-custom-role="'+esc(r.id)+'">نسخ الدور</button><button type="button" class="danger" data-delete-custom-role="'+esc(r.id)+'">حذف</button></div></td></tr>';
  }).join('')+'</tbody></table>':'<div class="empty">لا توجد أدوار مخصصة تطابق البحث في النطاق المحدد.</div>';
  customList.querySelectorAll('[data-edit-custom-role]').forEach(button=>{
   button.onclick=()=>{const role=state.roles.find(x=>x.id===button.dataset.editCustomRole);if(role)openRoleEditor(role,'custom');};
  });
  customList.querySelectorAll('[data-clone-custom-role]').forEach(button=>button.onclick=()=>{
   const role=state.roles.find(x=>x.id===button.dataset.cloneCustomRole);if(!role)return;
   const copyKey=(role.role_key.slice(0,49)+'_copy_'+Date.now().toString().slice(-6)).slice(0,64);
   resetCustomRole();$('customRoleKey').value=copyKey;$('customRoleName').value=('نسخة من '+role.name).slice(0,80);$('customRoleDescription').value=role.description||'';
   renderRolePermissions([...(state.rolePermissions.get(role.id)||[])]);syncRoleScopeGuidance();
   openWorkspaceDialog('roleManagementPanel','customRoleName');notify('تم تجهيز نسخة قابلة للتعديل؛ لن تُحفظ قبل الضغط على إنشاء الدور والصلاحيات.');
  });
  customList.querySelectorAll('[data-delete-custom-role]').forEach(button=>button.onclick=()=>deleteCustomProjectRole(button.dataset.deleteCustomRole));
}
$('customRoleForm').addEventListener('submit',async e=>{
  e.preventDefault();
  const form=e.currentTarget,id=$('customRoleId').value.trim(),existingRole=id?state.roleMap.get(id):null,isSystemRole=Boolean(existingRole?.is_system);
  const roleClientId=state.platformOwner?state.roleClientId:(state.clientId||state.project?.client_id||null);
  if(!isSystemRole&&!roleClientId&&!state.platformOwner)return notify('لا تملك صلاحية إنشاء دور عام.',true);
  if(id&&!existingRole)return notify('تعذر العثور على الدور الحالي؛ أعد تحميل قائمة الأدوار.',true);
  if(isSystemRole&&(!state.platformOwner||existingRole.client_id!==null||existingRole.scope!=='project'))return notify('لا تملك صلاحية تعديل هذا الدور الوظيفي.',true);
  setBusy(form,true);
  try{
   const codes=[...(state.roleEditorPermissions||[])].sort(),has=code=>codes.includes(code);
   if(has('app.counter.access')&&!has('count.entry.create'))throw new Error('تطبيق العد يتطلب أيضاً صلاحية تسجيل عمليات العد count.entry.create.');
   if(has('app.supervisor.access')&&(!has('team.manage')||!(has('operation.read')||has('operation.manage'))))throw new Error('تطبيق المشرف يتطلب إدارة الفريق team.manage وعرض العمليات أو إدارتها.');
   if(has('app.monitoring.access')&&!has('control.read'))throw new Error('تطبيق المراقبة يتطلب صلاحية control.read.');
   if(has('app.admin.access')&&!['operation.read','operation.manage','team.read','team.manage','control.read'].some(has))throw new Error('النظام الأم يتطلب صلاحية شاشة واحدة على الأقل.');
   const sensitive=codes.filter(code=>state.permissions.find(p=>p.code===code)?.is_sensitive||code.startsWith('app.'));
   if(sensitive.length&&!await confirmAction('يتضمن الدور صلاحيات حساسة أو صلاحيات دخول إلى تطبيقات. راجع الاختيارات قبل الحفظ.',{title:'تأكيد الصلاحيات الحساسة',confirmText:'حفظ'}))return;
   if(isSystemRole){
    const rpc=await db.rpc('count_update_system_role_permissions',{p_role_id:id,p_permission_codes:codes});
    if(rpc.error)throw rpc.error;
    closeWorkspaceDialog('roleManagementPanel');resetCustomRole();await loadRoleCatalog();
    notify('تم تحديث صلاحيات الدور الوظيفي؛ سيُطبق التغيير على جميع المستخدمين المسند إليهم هذا الدور.');
    return;
   }
   if(id){
    const rpc=await db.rpc('count_update_custom_project_role',{p_role_id:id,p_name:$('customRoleName').value.trim(),p_description:$('customRoleDescription').value.trim(),p_permission_codes:codes});
    if(rpc.error)throw rpc.error;
   }else{
    const payload={client_id:roleClientId||null,role_key:$('customRoleKey').value.trim()||('custom_'+crypto.randomUUID().replace(/-/g,'')),name:$('customRoleName').value.trim(),description:$('customRoleDescription').value.trim(),scope:'project',is_system:false,is_active:true,created_by:state.user.id};
    if(payload.name.length<2)throw new Error('اسم الدور يجب ألا يقل عن حرفين.');
    const reservedOwnerNames=new Set(['owner','platform owner','platform_owner','مالك المنصة','مالك countflow','مالك كاونت فلو']);
    if(reservedOwnerNames.has(payload.name.toLowerCase()))throw new Error('اسم المالك محجوز؛ لا يمكن إنشاء دور بهذا الاسم.');
    if(['owner','platform_owner'].includes(payload.role_key.toLowerCase()))throw new Error('مفتاح دور المالك محجوز ولا يمكن إنشاؤه.');
    const insert=await db.from('count_roles').insert(payload).select('id').single();if(insert.error)throw insert.error;
    const createdRoleId=insert.data.id;
    const permissionSave=await db.rpc('count_update_role_permissions',{p_role_id:createdRoleId,p_permission_codes:codes});
    if(permissionSave.error){
     const cleanup=await db.from('count_roles').delete().eq('id',createdRoleId);
     if(cleanup.error)console.error('New role cleanup failed after permission validation:',cleanup.error);
     throw permissionSave.error;
    }
   }
   closeWorkspaceDialog('roleManagementPanel');resetCustomRole();await loadRoleCatalog();
   notify(id?'تم حفظ بيانات الدور المخصص وصلاحياته في معاملة واحدة.':'تم إنشاء الدور المخصص وحفظ صلاحياته.');
  }catch(err){fail(isSystemRole?'تعذر حفظ صلاحيات الدور الوظيفي':'تعذر حفظ الدور المخصص',err);}
  finally{setBusy(form,false);}
 });
 $('resetCustomRole').onclick=()=>{resetCustomRole();$('customRoleName').focus();};
```

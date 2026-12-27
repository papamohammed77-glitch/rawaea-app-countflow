# Users — account and project-membership renderer/actions

**Source:** `countflow-admin.html`  
**Source blob:** `5d8a574127e323e63b8f761ab913a95459606563`  
**All source excerpts below are verbatim from `main`; line ranges are original source line numbers. No application source was edited.

## Owner account directory, non-owner membership table and all row actions (edit, attach, account role, pause/reactivate, member role, membership status, edit)

**Source lines:** `1426-1550`

```javascript
 function renderAccountDirectory(){
  const all=state.allAccounts||[],q=$('memberSearch')?.value.trim().toLowerCase()||'';
  const projectFilter=$('memberProjectFilter')?.value||'',statusFilter=$('memberStatusFilter')?.value||'';
  $('memberTotalCount').textContent=all.length;
  $('memberActiveCount').textContent=all.filter(x=>x.status==='active').length;
  $('memberPausedCount').textContent=all.filter(x=>x.status==='paused').length;
  $('memberCustomCount').textContent=all.filter(x=>x.role_id&&!state.roles.some(r=>r.id===x.role_id&&r.is_system)).length;
  const rows=all.filter(account=>{
   const assignments=Array.isArray(account.project_assignments)?account.project_assignments:[];
   const projectMatch=!projectFilter||(projectFilter==='__unlinked__'?!assignments.length:assignments.some(p=>p.project_id===projectFilter));
   const textMatch=[account.display_name,account.email,account.role_name,account.role_key].some(v=>String(v||'').toLowerCase().includes(q))
    ||assignments.some(p=>[p.project_name,p.project_code].some(v=>String(v||'').toLowerCase().includes(q)));
   return projectMatch&&textMatch&&(!statusFilter||account.status===statusFilter);
  });
  const globalRoles=(state.roles||[]).filter(r=>r.scope==='project'&&r.client_id===null&&r.is_active);
  $('memberTable').innerHTML=rows.length?'<table><thead><tr><th>الاسم</th><th>البريد الإلكتروني</th><th>الدور</th><th>التطبيقات المسموحة</th><th>العمليات المرتبط بها</th><th>الحالة</th><th>إدارة الحساب</th></tr></thead><tbody>'+rows.map(account=>{
   const assignments=Array.isArray(account.project_assignments)?account.project_assignments:[];
   const activeMemberships=assignments.filter(p=>p.membership_status==='active');
   const associations=assignments.length?assignments.map(p=>'<div><b>'+esc(p.project_name||'تكليف')+'</b><span class="sub">'+esc(p.project_code||'')+' · '+esc(p.membership_status==='active'?'عضوية نشطة':p.membership_status==='paused'?'عضوية متوقفة':'عضوية')+' · '+Number(p.operation_count||0)+' عملية</span></div>').join(''):'<span class="muted">حساب مستقل غير مرتبط بأي تكليف؛ لا يملك وصولاً تشغيلياً للتطبيقات حتى إنشاء عضوية مشروع.</span>';
   const defaultRole=state.roles.find(r=>r.id===account.role_id);
   const supervisorEntryOnly=account.status==='active'&&defaultRole?.is_active&&defaultRole.scope==='project'&&defaultRole.client_id===null&&state.rolePermissions.get(defaultRole.id)?.has('app.supervisor.access');
   const appAccessDisplay=account.status==='active'&&(activeMemberships.length||supervisorEntryOnly)
    ?(accountAppLinks(account))
    :'<span class="muted">'+(account.status==='active'?'لا يوجد دخول تشغيلي: اربط الحساب بعضوية مشروع نشطة أولاً.':'الحساب متوقف؛ لا يتاح دخول التطبيقات.')+'</span>';
   const roleCell=account.user_id!==state.user?.id&&globalRoles.length
    ?'<div class="cf-inline-actions"><select data-account-role="'+esc(account.user_id)+'"><option value="" '+(!account.role_id?'selected':'')+'>اختر الدور الافتراضي</option>'+globalRoles.map(r=>'<option value="'+esc(r.id)+'" '+(r.id===account.role_id?'selected':'')+'>'+esc(r.name)+'</option>').join('')+'</select><button type="button" class="soft" data-save-account-role="'+esc(account.user_id)+'" disabled>حفظ الدور</button></div>'
    :esc(account.role_name||assignments[0]?.membership_role_name||'—');
   const actions=account.user_id===state.user?.id?'الحساب الحالي':'<div class="cf-inline-actions"><button type="button" class="soft" data-account-edit="'+esc(account.user_id)+'">تعديل الاسم</button><button type="button" class="soft" data-account-attach="'+esc(account.user_id)+'">ربط بتكليف</button><button type="button" class="soft" data-account-password="'+esc(account.user_id)+'">كلمة المرور</button><button type="button" class="'+(account.status==='active'?'danger':'soft')+'" data-account-status="'+esc(account.user_id)+'">'+(account.status==='active'?'إيقاف الحساب':'استئناف الحساب')+'</button></div>';
   return '<tr><td><b>'+esc(account.display_name)+'</b></td><td>'+esc(account.email||'—')+'</td><td>'+roleCell+'</td><td>'+appAccessDisplay+'</td><td>'+associations+'</td><td>'+statusPill(account.status)+'</td><td>'+actions+'</td></tr>';
  }).join('')+'</tbody></table>':'<div class="empty">لا توجد حسابات مستخدمين تطابق البحث أو المرشحات. إنشاء الحساب لا يتطلب وجود عميل أو عملية.</div>';
  $('memberTable').querySelectorAll('[data-account-role]').forEach(select=>{
   const save=$('memberTable').querySelector('[data-save-account-role="'+select.dataset.accountRole+'"]');
   select.onchange=()=>{if(save)save.disabled=!select.value||select.value===(all.find(x=>x.user_id===select.dataset.accountRole)?.role_id||'');};
  });
  $('memberTable').querySelectorAll('[data-save-account-role]').forEach(b=>b.onclick=()=>saveAccountRole(b.dataset.saveAccountRole));
  $('memberTable').querySelectorAll('[data-account-edit]').forEach(b=>b.onclick=()=>openAccountEditDialog(b.dataset.accountEdit));
  $('memberTable').querySelectorAll('[data-account-attach]').forEach(b=>b.onclick=()=>openMemberCreateDialog(b.dataset.accountAttach).catch(error=>fail('تعذر ربط الحساب بالتكليف',error)));
  $('memberTable').querySelectorAll('[data-account-password]').forEach(b=>b.onclick=()=>openAccountPasswordDialog(b.dataset.accountPassword));
  $('memberTable').querySelectorAll('[data-account-status]').forEach(b=>b.onclick=()=>changeAccountStatus(b.dataset.accountStatus));
 }
 function renderMembers(){
  if(state.platformOwner){renderAccountDirectory();return;}
  const all=state.allMembers||[],q=$('memberSearch')?.value.trim().toLowerCase()||'',projectFilter=$('memberProjectFilter')?.value||'',statusFilter=$('memberStatusFilter')?.value||'';
  $('memberTotalCount').textContent=all.length;$('memberActiveCount').textContent=all.filter(x=>x.status==='active').length;$('memberPausedCount').textContent=all.filter(x=>x.status==='paused').length;$('memberCustomCount').textContent=all.filter(x=>x.role==='custom').length;
  const rows=all.filter(x=>{const p=state.projects.find(v=>v.id===x.project_id);return [x.display_name,x.email,x.username,x.role,x.role_name,p?.name,p?.code].some(v=>String(v||'').toLowerCase().includes(q))&&(!projectFilter||x.project_id===projectFilter)&&(!statusFilter||x.status===statusFilter);});
  const apps=x=>accountAppLinks({application_permissions:x.application_permissions||[]});
  $('memberTable').innerHTML=rows.length?'<table><thead><tr><th>الاسم</th><th>البريد الإلكتروني</th><th>الدور</th><th>التطبيقات المسموحة</th><th>الحالة</th><th>إدارة العضوية</th></tr></thead><tbody>'+rows.map(x=>{const p=state.projects.find(v=>v.id===x.project_id),self=state.user?.id===x.user_id,manage=Boolean(state.memberManageProjects?.has(x.project_id)&&!self&&x.status!=='removed'),allowed=state.roles.filter(r=>r.scope==='project'&&r.is_active&&(r.is_system||r.client_id===p?.client_id));const roleCell=manage&&allowed.length?'<div class="cf-inline-actions"><select id="roleSelect-'+x.id+'" data-member-role="'+x.id+'">'+allowed.map(r=>'<option value="'+esc(r.id)+'" '+(r.id===x.role_id?'selected':'')+'>'+esc(r.name)+'</option>').join('')+'</select><button type="button" class="soft" data-save-member-role="'+x.id+'">حفظ الدور</button></div>':esc(x.role_name||roleName(x.role,x.role_id));const actions=self?'الحساب الحالي':x.status==='removed'?'عضوية مسحوبة':manage?'<div class="cf-inline-actions"><button type="button" class="soft" data-member-edit="'+x.id+'">تعديل</button><button type="button" class="soft" data-member-reset-password="'+x.id+'">كلمة المرور</button><button type="button" class="'+(x.status==='active'?'danger':'soft')+'" data-member-state="'+x.id+'">'+(x.status==='active'?'إيقاف':'استئناف')+'</button></div>':'—';return '<tr><td><b>'+esc(x.display_name)+'</b></td><td>'+esc(x.email||'—')+'</td><td>'+roleCell+'</td><td>'+apps(x)+'</td><td>'+statusPill(x.status)+'</td><td>'+actions+'</td></tr>';}).join('')+'</tbody></table>':'<div class="empty">لا توجد عضويات ضمن نطاق الصلاحيات الحالي.</div>';
  $('memberTable').querySelectorAll('[data-member-state]').forEach(b=>b.onclick=()=>changeMemberStatus(b.dataset.memberState));$('memberTable').querySelectorAll('[data-save-member-role]').forEach(b=>b.onclick=()=>saveMemberRole(b.dataset.saveMemberRole));$('memberTable').querySelectorAll('[data-member-reset-password]').forEach(b=>b.onclick=()=>openMemberPasswordDialog(b.dataset.memberResetPassword));$('memberTable').querySelectorAll('[data-member-edit]').forEach(b=>b.onclick=()=>openMemberEditDialog(b.dataset.memberEdit));
 }
 async function saveAccountRole(userId){
  const account=(state.allAccounts||[]).find(x=>x.user_id===userId),select=$('memberTable').querySelector('[data-account-role="'+userId+'"]');
  if(!account||!select||!select.value||userId===state.user?.id)return notify('اختر دوراً عاماً صالحاً قبل الحفظ.',true);
  try{
   const {data,error}=await db.rpc('count_set_user_default_role',{p_user_id:userId,p_role_id:select.value});
   if(error){const message=String(error.message||'');if(message.includes('CANNOT_REMOVE_LAST_ACTIVE_PROJECT_SUPERVISOR'))throw new Error('لا يمكن تغيير الدور لأن المستخدم هو آخر مشرف نشط في أحد التكليفات.');throw error;}
   notify('تم حفظ الدور الافتراضي للحساب. أدوار عضوياته تظل مستقلة حسب كل تكليف.');
   await loadGlobalOperations();
  }catch(error){fail('تعذر حفظ دور الحساب',error);}
 }
 async function openAccountEditDialog(userId){
  const account=(state.allAccounts||[]).find(x=>x.user_id===userId);
  if(!account||userId===state.user?.id)return notify('لا يمكن تعديل هذا الحساب من هذه الشاشة.',true);
  const result=await window.Swal.fire({title:'تعديل بيانات الحساب',html:'<label>الاسم</label><input id="cfEditAccountName" class="swal2-input" value="'+esc(account.display_name||'')+'"><p>البريد الإلكتروني: '+esc(account.email||'—')+' — تغييره يتطلب تحققاً مستقلاً.</p>',showCancelButton:true,confirmButtonText:'حفظ',cancelButtonText:'إلغاء',preConfirm:()=>{const displayName=$('cfEditAccountName').value.trim();if(displayName.length<2){window.Swal.showValidationMessage('أدخل اسماً صحيحاً.');return false;}return displayName;}});
  if(!result.isConfirmed||!result.value)return;
  try{const {error}=await db.rpc('count_update_user_account',{p_user_id:userId,p_display_name:result.value});if(error)throw error;notify('تم تحديث بيانات الحساب');await loadGlobalOperations();}catch(error){fail('تعذر تحديث بيانات الحساب',error);}
 }
 async function changeAccountStatus(userId){
  const account=(state.allAccounts||[]).find(x=>x.user_id===userId);
  if(!account||userId===state.user?.id)return notify('لا يمكن تغيير حالة هذا الحساب.',true);
  const next=account.status==='active'?'paused':'active';
  if(!await confirmAction(next==='paused'?'سيتم إيقاف حساب المستخدم في CountFlow وجميع التطبيقات. هل تريد المتابعة؟':'سيتم استئناف حساب المستخدم. هل تريد المتابعة؟',{title:'تأكيد حالة الحساب'}))return;
  try{
   const {data,error}=await db.functions.invoke('counting-provision-member',{body:{action:'set_account_status',user_id:userId,status:next}});
   if(error)throw error;if(!data?.ok)throw new Error(data?.error||'تعذر تحديث حالة الحساب.');
   notify(next==='paused'?'تم إيقاف الحساب.':'تم استئناف الحساب.');await loadGlobalOperations();
  }catch(error){fail('تعذر تحديث حالة الحساب',error);}
 }
 let accountPasswordUserId=null;
 async function openAccountPasswordDialog(userId){
  const account=(state.allAccounts||[]).find(x=>x.user_id===userId);
  if(!account||userId===state.user?.id)return notify('لا يمكن تغيير كلمة مرور هذا الحساب.',true);
  accountPasswordUserId=userId;$('memberPasswordForm').reset();
  $('memberPasswordTarget').textContent='الحساب: '+account.display_name+' · '+account.email;
  $('memberPasswordStatus').textContent='سيتم تسجيل العملية في سجل تدقيق الحساب.';
  $('memberPasswordModal').classList.remove('hidden');$('memberNewPassword').focus();
 }
 function roleName(r,id=null){return state.roleMap.get(id)?.name||(state.allMembers||[]).find(x=>x.role_id===id)?.role_name||({supervisor:'مشرف الجرد',counter:'مسؤول الجرد',auditor:'مراقب / مراجع',custom:'دور مخصص'})[r]||'عضو';}
 function renderRoles(){renderCustomRoles();}
 async function reloadMemberViews(projectId){
  await loadGlobalOperations();
  if(state.project?.id===projectId)await loadProjectData();
 }
 async function saveMemberRole(memberId){
  const member=(state.allMembers||[]).find(x=>x.id===memberId),select=$('memberTable').querySelector('[data-member-role="'+memberId+'"]');
  if(!member||!select)return notify('تعذر العثور على العضوية أو قائمة الأدوار.',true);
  if(!state.memberManageProjects?.has(member.project_id))return notify('لا تملك صلاحية إدارة فريق هذا المشروع.',true);
  if(member.user_id===state.user?.id)return notify('لا يمكن تغيير دور حسابك الحالي من هذه الشاشة.',true);
  const role=state.roleMap.get(select.value),project=state.projects.find(p=>p.id===member.project_id);
  if(!role||role.scope!=='project'||!role.is_active||(!role.is_system&&role.client_id!==project?.client_id))return notify('الدور المحدد غير صالح لهذا المشروع أو العميل.',true);
  if(role.id===member.role_id)return notify('الدور المحدد هو الدور الحالي بالفعل.');
  if(!await confirmAction('سيتم تغيير دور '+member.display_name+' إلى '+role.name+'؛ ستتغير صلاحياته التشغيلية وفق إعدادات الدور. هل تريد المتابعة؟',{title:'تغيير دور العضوية',confirmText:'حفظ الدور'}))return;
  try{
   const {data,error}=await db.rpc('count_update_project_member_role',{p_member_id:member.id,p_role_id:role.id});
   if(error){if(String(error.message||'').includes('CANNOT_REMOVE_LAST_ACTIVE_PROJECT_SUPERVISOR'))throw new Error('لا يمكن خفض دور آخر مشرف نشط في هذا التكليف.');throw error;}
   notify('تم تحديث دور العضوية.');await reloadMemberViews(member.project_id);
  }catch(err){fail('تعذر تغيير دور العضوية',err);}
 }
 
 async function changeMemberStatus(memberId){
  const m=(state.allMembers||[]).find(x=>x.id===memberId);if(!m||m.user_id===state.user?.id)return notify('لا يمكن تغيير حالة هذا الحساب.',true);if(!state.memberManageProjects?.has(m.project_id))return notify('لا تملك صلاحية إدارة هذا التكليف.',true);if(!['active','paused'].includes(m.status))return;
  const next=m.status==='active'?'paused':'active';if(!await confirmAction(next==='paused'?'سيتم إيقاف العضوية مؤقتاً. هل تريد المتابعة؟':'سيتم استئناف العضوية. هل تريد المتابعة؟',{title:'تأكيد حالة العضوية'}))return;
  try{const {data,error}=await db.functions.invoke('counting-provision-member',{body:{action:'set_status',project_id:m.project_id,member_id:m.id,status:next}});if(error){let code='';try{code=(await error.context?.clone?.().json())?.error||'';}catch(_){}if(code==='LAST_ACTIVE_PROJECT_SUPERVISOR')throw new Error('لا يمكن إيقاف آخر مسؤول نشط لهذا التكليف.');throw error;}if(!data?.ok)throw new Error(data?.error||'تعذر تغيير الحالة.');notify('تم تحديث حالة العضوية.');await reloadMemberViews(m.project_id);}catch(error){fail('تعذر تحديث حالة العضوية',error);}
 }
 async function openMemberEditDialog(memberId){const m=(state.allMembers||[]).find(x=>x.id===memberId);if(!m||m.user_id===state.user?.id||!state.memberManageProjects?.has(m.project_id))return notify('لا تملك صلاحية تعديل هذا المستخدم.',true);const result=await window.Swal.fire({title:'تعديل بيانات المستخدم',html:'<label>الاسم</label><input id="cfEditMemberName" class="swal2-input" value="'+esc(m.display_name||'')+'"><label>اسم الدخول الداخلي</label><input id="cfEditMemberUsername" class="swal2-input" value="'+esc(m.username||'')+'"><p>البريد: '+esc(m.email||'—')+' (تغييره يتطلب تحققاً مستقلاً)</p>',showCancelButton:true,confirmButtonText:'حفظ',cancelButtonText:'إلغاء',preConfirm:()=>{const display_name=$('cfEditMemberName').value.trim(),username=$('cfEditMemberUsername').value.trim();if(!display_name||!username){window.Swal.showValidationMessage('أدخل الاسم واسم الدخول.');return false;}return {display_name,username};}});if(!result.isConfirmed||!result.value)return;try{const {error}=await db.from('count_members').update(result.value).eq('id',m.id).eq('project_id',m.project_id);if(error)throw error;notify('تم حفظ بيانات المستخدم.');await reloadMemberViews(m.project_id);}catch(error){fail('تعذر تعديل بيانات المستخدم',error);}}
 const productImportFields=[
  {key:'sku',label:'كود الصنف SKU',aliases:['sku','code','item_code','product_code','كود الصنف','كود','رمز الصنف']},
  {key:'barcode',label:'الباركود',aliases:['barcode','bar_code','ean','upc','باركود','الباركود']},
  {key:'name',label:'اسم الصنف',aliases:['name','item_name','product_name','اسم الصنف','الصنف','الاسم']},
  {key:'category',label:'الفئة / التصنيف',aliases:['category','group','الفئة','التصنيف']},
  {key:'base_unit',label:'الوحدة الأساسية (مطلوبة للصنف الجديد)',aliases:['base_unit','unit','uom','الوحدة','وحدة القياس']},
  {key:'units',label:'الوحدات والتحويلات',aliases:['units','unit_options','الوحدات']},
  {key:'unit_class',label:'فئة وحدة القياس',aliases:['unit_class','measurement_class','فئة الوحدة','نوع القياس']},
  {key:'decimal_precision',label:'دقة الكمية',aliases:['decimal_precision','quantity_precision','دقة الكمية','المنازل العشرية']},
  {key:'expected_qty',label:'الكمية الدفترية المرجعية (تتطلب جلسة)',aliases:['expected_qty','expected_quantity','book_qty','الكمية الدفترية','الرصيد الدفتري']},
  {key:'location_code',label:'كود الموقع (يتطلب جلسة)',aliases:['location_code','location','bin','shelf','الموقع','كود الموقع']},
```

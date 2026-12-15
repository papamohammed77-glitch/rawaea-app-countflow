# Lines 4732-4980 (Total 249)
4732:     'app.monitoring.access':'فتح شاشة المراقبة ومراجعة سير الجرد'
4733:    };
4734:    const description=details[permission.code]||permission.description||('ضمن مجموعة '+rolePermissionGroupLabel(permission.permission_group));
4735:    return '<label class="cf-role-option'+(isApp?' cf-role-app-option':'')+'"><input type="checkbox" data-role-permission value="'+esc(permission.code)+'" '+(checked?'checked':'')+'><span class="cf-role-option-copy"><strong>'+esc(permission.name)+'</strong><small>'+esc(description)+'</small></span>'+(permission.is_sensitive?'<span class="cf-role-option-tag">حساسة</span>':'')+'</label>';
4736:   }
4737:   function renderRolePermissionGroups(targetId,permissions,selectedSet,query,emptyMessage){
4738:    const target=$(targetId),matching=permissions.filter(permission=>{
4739:     const groupLabel=rolePermissionGroupLabel(permission.permission_group);
4740:     return !query||[permission.name,permission.code,permission.description,groupLabel].some(value=>String(value||'').toLowerCase().includes(query));
4741:    });
4742:    if(!matching.length){target.innerHTML='<div class="cf-role-permission-empty">'+esc(emptyMessage)+'</div>';return;}
4743:    const groups=new Map();
4744:    for(const permission of matching){
4745:     const key=permission.permission_group||'other';
4746:     if(!groups.has(key))groups.set(key,[]);
4747:     groups.get(key).push(permission);
4748:    }
4749:    target.innerHTML=[...groups.entries()].map(([group,items])=>'<section class="cf-role-permission-group"><h5 class="cf-role-permission-group-title">'+esc(rolePermissionGroupLabel(group))+'</h5>'+items.map(permission=>rolePermissionOptionMarkup(permission,selectedSet.has(permission.code))).join('')+'</section>').join('');
4750:   }
4751:   function renderRolePermissions(selected=[]){
4752:    const set=new Set(selected);
4753:    state.roleEditorPermissions=set;
4754:    const query=String($('rolePermissionSearch')?.value||'').trim().toLowerCase();
4755:    const selectable=state.permissions.filter(permission=>permission.scope==='project'&&permission.code!=='platform.license.manage'&&(state.platformOwner||!['role.manage','client.members.manage','client.manage'].includes(permission.code)));
4756:    const apps=selectable.filter(permission=>permission.code.startsWith('app.'));
4757:    const operational=selectable.filter(permission=>!permission.code.startsWith('app.'));
4758:    const appSelected=apps.filter(permission=>set.has(permission.code)).length;
4759:    $('rolePermissionSelectedCount').textContent=set.size.toLocaleString('ar-EG');
4760:    $('rolePermissionAddCount').textContent=Math.max(0,selectable.length-set.size).toLocaleString('ar-EG');
4761:    $('rolePermissionAppCount').textContent=appSelected.toLocaleString('ar-EG')+' / '+apps.length.toLocaleString('ar-EG');
4762:    $('rolePermissionGrantedBoxCount').textContent=operational.filter(permission=>set.has(permission.code)).length.toLocaleString('ar-EG');
4763:    $('rolePermissionAvailableBoxCount').textContent=operational.filter(permission=>!set.has(permission.code)).length.toLocaleString('ar-EG');
4764:    const appLabels={'app.admin.access':'مساحة الإدارة','app.counter.access':'تطبيق العد','app.supervisor.access':'تطبيق المشرف','app.monitoring.access':'شاشة المراقبة'};
4765:    const matchingApps=apps.filter(permission=>!query||[permission.name,permission.code,appLabels[permission.code]].some(value=>String(value||'').toLowerCase().includes(query)));
4766:    $('rolePermissionApps').innerHTML=matchingApps.length
4767:     ?matchingApps.map(permission=>rolePermissionOptionMarkup(permission,set.has(permission.code),true)).join('')
4768:     :'<div class="cf-role-permission-empty">لا توجد تطبيقات أو تبويبات مطابقة للبحث.</div>';
4769:    renderRolePermissionGroups('rolePermissionGranted',operational.filter(permission=>set.has(permission.code)),set,query,'لا توجد صلاحيات تشغيلية ممنوحة تطابق البحث.');
4770:    renderRolePermissionGroups('rolePermissionAvailable',operational.filter(permission=>!set.has(permission.code)),set,query,'لا توجد صلاحيات إضافية مطابقة للبحث.');
4771:    syncRoleScopeGuidance();
4772:   }
4773:  async function deleteCustomProjectRole(id,{fromEditor=false}={}){
4774:   const role=state.roleMap?.get(id),roleClientId=state.clientId||state.project?.client_id||null;
4775:   const canManageRole=Boolean(state.platformOwner||(!state.projectRoleMode&&state.canManageRoles&&role?.client_id===roleClientId));
4776:   if(!canManageRole||!role||role.is_system||role.scope!=='project')return notify('لا يمكن حذف هذا الدور؛ تحقق من النطاق والصلاحيات. الأدوار الوظيفية الأساسية محمية.',true);
4777:   try{
4778:    const [memberUsage,accountUsage,clientUsage]=await Promise.all([
4779:     db.from('count_members').select('id',{count:'exact',head:true}).eq('role_id',id),
4780:     db.from('count_user_accounts').select('user_id',{count:'exact',head:true}).eq('default_role_id',id),
4781:     db.from('count_client_members').select('id',{count:'exact',head:true}).eq('role_id',id)
4782:    ]);
4783:    if(memberUsage.error)throw memberUsage.error;
4784:    if(accountUsage.error)throw accountUsage.error;
4785:    if(clientUsage.error)throw clientUsage.error;
4786:    if(memberUsage.count||accountUsage.count||clientUsage.count)return notify('لا يمكن حذف الدور لأنه مسند إلى حساب أو عضوية (مشروع أو عميل). أعد إسناد المستخدمين أولاً.');
4787:    if(!await confirmAction('سيُحذف الدور المخصص وصلاحياته نهائياً. لا يمكن التراجع عن الحذف.',{title:'حذف الدور المخصص',confirmText:'حذف الدور'}))return;
4788:    const result=await db.from('count_roles').delete().eq('id',id);
4789:    if(result.error)throw result.error;
4790:    if(fromEditor){closeWorkspaceDialog('roleManagementPanel');resetCustomRole();}
4791:    await loadRoleCatalog();
4792:    notify('تم حذف الدور المخصص غير المستخدم وصلاحياته.');
4793:   }catch(error){fail('تعذر حذف الدور المخصص',error);}
4794:  }
4795:  function renderCustomRoles(){
4796:   const customList=$('customRoleList'),systemList=$('systemRoleList');
4797:   if(!customList||!systemList)return;
4798:   const systemRoles=state.roles.filter(r=>r.is_system&&r.client_id===null&&r.scope==='project');
4799:   const custom=state.roles.filter(r=>r.scope==='project'&&!r.is_system&&r.client_id===(state.platformOwner?state.roleClientId:(state.clientId||state.project?.client_id||null)));
4800:   const usedIds=new Set([...(state.allMembers||[]),...(state.allAccounts||[]).map(account=>({role_id:account.default_role_id}))].filter(row=>row.role_id).map(row=>row.role_id));
4801:   const roleUsers=id=>new Set([
4802:    ...(state.allMembers||[]).filter(m=>m.role_id===id).map(m=>m.user_id),
4803:    ...(state.allAccounts||[]).filter(account=>account.default_role_id===id).map(account=>account.user_id)
4804:   ]).size;
4805:   $('roleSystemCount').textContent=systemRoles.length;$('roleCustomCount').textContent=custom.length;
4806:   $('roleUsedCount').textContent=custom.filter(r=>usedIds.has(r.id)).length;$('roleUnusedCount').textContent=custom.filter(r=>!usedIds.has(r.id)).length;
4807:   const systemQuery=($('roleSearch')?.value||'').trim().toLowerCase();
4808:   const visibleSystemRoles=systemRoles.filter(r=>[r.name,r.role_key,r.description].some(v=>String(v||'').toLowerCase().includes(systemQuery)));
4809:   systemList.innerHTML=visibleSystemRoles.length?'<table><thead><tr><th>الدور الوظيفي</th><th>المفتاح</th><th>الصلاحيات</th><th>مستخدمون مسندون</th><th>الحالة</th><th>الإجراء</th></tr></thead><tbody>'+visibleSystemRoles.map(r=>{
4810:    const use=roleUsers(r.id),editable=Boolean(state.platformOwner);
4811:    return '<tr'+(editable?' data-edit-system-role="'+esc(r.id)+'" tabindex="0" aria-label="فتح صلاحيات الدور '+esc(r.name)+'"':'')+'><td><b>'+esc(r.name)+'</b><span class="sub">'+esc(r.description||'دور وظيفي أساسي')+'</span></td><td>'+esc(r.role_key)+'</td><td>'+(state.rolePermissions.get(r.id)?.size||0)+'</td><td>'+use+'</td><td>'+statusPill(r.is_active?'active':'paused')+'</td><td>'+(editable?'<span class="pill ok">اضغط لفتح الصلاحيات</span>':'<span class="pill">دور وظيفي محفوظ</span>')+'</td></tr>';
4812:   }).join('')+'</tbody></table>':'<div class="empty">لا توجد أدوار وظيفية تطابق البحث.</div>';
4813:   systemList.querySelectorAll('[data-edit-system-role]').forEach(row=>{
4814:    const open=()=>{const role=state.roles.find(x=>x.id===row.dataset.editSystemRole);if(role)openRoleEditor(role,'system');};
4815:    row.addEventListener('click',open);
4816:    row.addEventListener('keydown',event=>{if(event.key==='Enter'||event.key===' '){event.preventDefault();open();}});
4817:   });
4818:   const q=($('customRoleSearch')?.value||'').trim().toLowerCase();
4819:   const rows=custom.filter(r=>[r.name,r.role_key,r.description].some(v=>String(v||'').toLowerCase().includes(q)));
4820:   customList.innerHTML=rows.length?'<table><thead><tr><th>الدور المخصص</th><th>الصلاحيات</th><th>مستخدمون مسندون</th><th>الحالة</th><th>الإدارة</th></tr></thead><tbody>'+rows.map(r=>{
4821:    const use=roleUsers(r.id);
4822:    return '<tr><td><button type="button" class="soft cf-role-name-link" data-edit-custom-role="'+esc(r.id)+'" aria-label="تعديل الدور '+esc(r.name)+'">'+esc(r.name)+'</button><span class="sub">'+esc(r.role_key)+' · '+esc(r.description||'بدون وصف')+'</span></td><td>'+(state.rolePermissions.get(r.id)?.size||0)+'</td><td>'+use+'</td><td>'+statusPill(r.is_active?'active':'paused')+'</td><td><div class="cf-inline-actions"><button type="button" class="soft" data-edit-custom-role="'+esc(r.id)+'">تعديل</button><button type="button" class="soft" data-clone-custom-role="'+esc(r.id)+'">نسخ الدور</button><button type="button" class="danger" data-delete-custom-role="'+esc(r.id)+'">حذف</button></div></td></tr>';
4823:   }).join('')+'</tbody></table>':'<div class="empty">لا توجد أدوار مخصصة تطابق البحث في النطاق المحدد.</div>';
4824:   customList.querySelectorAll('[data-edit-custom-role]').forEach(button=>{
4825:    button.onclick=()=>{const role=state.roles.find(x=>x.id===button.dataset.editCustomRole);if(role)openRoleEditor(role,'custom');};
4826:   });
4827:   customList.querySelectorAll('[data-clone-custom-role]').forEach(button=>button.onclick=()=>{
4828:    const role=state.roles.find(x=>x.id===button.dataset.cloneCustomRole);if(!role)return;
4829:    const copyKey=(role.role_key.slice(0,49)+'_copy_'+Date.now().toString().slice(-6)).slice(0,64);
4830:    resetCustomRole();$('customRoleKey').value=copyKey;$('customRoleName').value=('نسخة من '+role.name).slice(0,80);$('customRoleDescription').value=role.description||'';
4831:    renderRolePermissions([...(state.rolePermissions.get(role.id)||[])]);syncRoleScopeGuidance();
4832:    openWorkspaceDialog('roleManagementPanel','customRoleName');notify('تم تجهيز نسخة قابلة للتعديل؛ لن تُحفظ قبل الضغط على إنشاء الدور والصلاحيات.');
4833:   });
4834:   customList.querySelectorAll('[data-delete-custom-role]').forEach(button=>button.onclick=()=>deleteCustomProjectRole(button.dataset.deleteCustomRole));
4835: }
4836: $('customRoleForm').addEventListener('submit',async e=>{
4837:   e.preventDefault();
4838:   const form=e.currentTarget,id=$('customRoleId').value.trim(),existingRole=id?state.roleMap.get(id):null,isSystemRole=Boolean(existingRole?.is_system);
4839:   const roleClientId=state.platformOwner?state.roleClientId:(state.clientId||state.project?.client_id||null);
4840:   if(!isSystemRole&&!roleClientId&&!state.platformOwner)return notify('لا تملك صلاحية إنشاء دور عام.',true);
4841:   if(id&&!existingRole)return notify('تعذر العثور على الدور الحالي؛ أعد تحميل قائمة الأدوار.',true);
4842:   if(isSystemRole&&(!state.platformOwner||existingRole.client_id!==null||existingRole.scope!=='project'))return notify('لا تملك صلاحية تعديل هذا الدور الوظيفي.',true);
4843:   setBusy(form,true);
4844:   try{
4845:    const codes=[...(state.roleEditorPermissions||[])].sort(),has=code=>codes.includes(code);
4846:    if(has('app.counter.access')&&!has('count.entry.create'))throw new Error('تطبيق العد يتطلب أيضاً صلاحية تسجيل عمليات العد count.entry.create.');
4847:    if(has('app.supervisor.access')&&(!has('team.manage')||!(has('operation.read')||has('operation.manage'))))throw new Error('تطبيق المشرف يتطلب إدارة الفريق team.manage وعرض العمليات أو إدارتها.');
4848:    if(has('app.monitoring.access')&&!has('control.read'))throw new Error('تطبيق المراقبة يتطلب صلاحية control.read.');
4849:    if(has('app.admin.access')&&!['operation.read','operation.manage','team.read','team.manage','control.read'].some(has))throw new Error('النظام الأم يتطلب صلاحية شاشة واحدة على الأقل.');
4850:    const sensitive=codes.filter(code=>state.permissions.find(p=>p.code===code)?.is_sensitive||code.startsWith('app.'));
4851:    if(sensitive.length&&!await confirmAction('يتضمن الدور صلاحيات حساسة أو صلاحيات دخول إلى تطبيقات. راجع الاختيارات قبل الحفظ.',{title:'تأكيد الصلاحيات الحساسة',confirmText:'حفظ'}))return;
4852:    if(isSystemRole){
4853:     const rpc=await db.rpc('count_update_system_role_permissions',{p_role_id:id,p_permission_codes:codes});
4854:     if(rpc.error)throw rpc.error;
4855:     closeWorkspaceDialog('roleManagementPanel');resetCustomRole();await loadRoleCatalog();
4856:     notify('تم تحديث صلاحيات الدور الوظيفي؛ سيُطبق التغيير على جميع المستخدمين المسند إليهم هذا الدور.');
4857:     return;
4858:    }
4859:    if(id){
4860:     const rpc=await db.rpc('count_update_custom_project_role',{p_role_id:id,p_name:$('customRoleName').value.trim(),p_description:$('customRoleDescription').value.trim(),p_permission_codes:codes});
4861:     if(rpc.error)throw rpc.error;
4862:    }else{
4863:     const payload={client_id:roleClientId||null,role_key:$('customRoleKey').value.trim()||('custom_'+crypto.randomUUID().replace(/-/g,'')),name:$('customRoleName').value.trim(),description:$('customRoleDescription').value.trim(),scope:'project',is_system:false,is_active:true,created_by:state.user.id};
4864:     if(payload.name.length<2)throw new Error('اسم الدور يجب ألا يقل عن حرفين.');
4865:     const reservedOwnerNames=new Set(['owner','platform owner','platform_owner','مالك المنصة','مالك countflow','مالك كاونت فلو']);
4866:     if(reservedOwnerNames.has(payload.name.toLowerCase()))throw new Error('اسم المالك محجوز؛ لا يمكن إنشاء دور بهذا الاسم.');
4867:     if(['owner','platform_owner'].includes(payload.role_key.toLowerCase()))throw new Error('مفتاح دور المالك محجوز ولا يمكن إنشاؤه.');
4868:     const insert=await db.from('count_roles').insert(payload).select('id').single();if(insert.error)throw insert.error;
4869:     const createdRoleId=insert.data.id;
4870:     const permissionSave=await db.rpc('count_update_role_permissions',{p_role_id:createdRoleId,p_permission_codes:codes});
4871:     if(permissionSave.error){
4872:      const cleanup=await db.from('count_roles').delete().eq('id',createdRoleId);
4873:      if(cleanup.error)console.error('New role cleanup failed after permission validation:',cleanup.error);
4874:      throw permissionSave.error;
4875:     }
4876:    }
4877:    closeWorkspaceDialog('roleManagementPanel');resetCustomRole();await loadRoleCatalog();
4878:    notify(id?'تم حفظ بيانات الدور المخصص وصلاحياته في معاملة واحدة.':'تم إنشاء الدور المخصص وحفظ صلاحياته.');
4879:   }catch(err){fail(isSystemRole?'تعذر حفظ صلاحيات الدور الوظيفي':'تعذر حفظ الدور المخصص',err);}
4880:   finally{setBusy(form,false);}
4881:  });
4882:  $('resetCustomRole').onclick=()=>{resetCustomRole();$('customRoleName').focus();};
4883:  $('deleteCustomRoleFromEditor').onclick=()=>deleteCustomProjectRole($('customRoleId').value.trim(),{fromEditor:true});
4884: function safeCatalogProductImagePath(product){
4885:  const id=String(product?.id||''),path=String(product?.image_storage_path||'');
4886:  if(!id||!path.startsWith('catalog/products/'+id+'/'))return '';
4887:  const name=path.slice(('catalog/products/'+id+'/').length);
4888:  return /^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$/.test(name)?path:'';
4889: }
4890: async function loadCatalogImageUrls(rows,requestToken){
4891:  const paths=[...new Set((rows||[]).filter(p=>p.is_active).map(safeCatalogProductImagePath).filter(Boolean))];
4892:  state.catalogImageUrls=new Map();
4893:  if(!paths.length||requestToken!==state.catalogRequestToken)return;
4894:  try{
4895:   const result=await db.storage.from('counting-product-images').createSignedUrls(paths,3600);
4896:   if(result.error)throw result.error;
4897:   if(requestToken!==state.catalogRequestToken)return;
4898:   for(const item of result.data||[])if(item.path&&item.signedUrl)state.catalogImageUrls.set(item.path,item.signedUrl);
4899:  }catch(error){console.warn('Catalogue image preview URLs unavailable',error);}
4900: }
4901: function catalogImageMarkup(product){
4902:  const path=safeCatalogProductImagePath(product),url=path?state.catalogImageUrls.get(path):'';
4903:  if(url)return '<button type="button" class="cf-catalog-image-button" data-preview-catalog-image="'+esc(product.id)+'" aria-label="معاينة صورة '+esc(product.name||'الصنف')+'"><img class="cf-catalog-thumb" src="'+esc(url)+'" alt="" loading="lazy"></button>';
4904:  const hint=product.image_storage_path?(product.is_active?'تعذر تحميل الصورة':'الصورة غير متاحة للصنف الموقوف'):'لا توجد صورة';
4905:  return '<span class="cf-catalog-image-empty" title="'+esc(hint)+'" aria-label="'+esc(hint)+'"><i class="fa-regular fa-image" aria-hidden="true"></i></span>';
4906: }
4907: function openCatalogImage(product){
4908:  const path=safeCatalogProductImagePath(product),url=path?state.catalogImageUrls.get(path):'';
4909:  if(!url)return notify('صورة هذا الصنف غير متاحة للعرض حالياً.',true);
4910:  if(window.Swal?.fire)window.Swal.fire({title:product.name||'صورة الصنف',imageUrl:url,imageAlt:product.name||'صورة الصنف',imageWidth:720,showConfirmButton:false,showCloseButton:true,customClass:{popup:'cf-swal-popup'}});
4911: }
4912: function resetGlobalImagePreview(){
4913:  state.catalogEditorImageToken=(state.catalogEditorImageToken||0)+1;
4914:  if(state.globalImagePreviewObjectUrl){URL.revokeObjectURL(state.globalImagePreviewObjectUrl);state.globalImagePreviewObjectUrl=null;}
4915:  $('globalImagePreview').classList.add('hidden');$('globalImagePreviewImg').removeAttribute('src');$('globalImageFile').value='';
4916: }
4917: function showGlobalImagePreview(url,title,note){
4918:  if(!url)return;
4919:  $('globalImagePreviewImg').src=url;$('globalImagePreviewTitle').textContent=title||'صورة الصنف';$('globalImagePreviewNote').textContent=note||'تُحفظ الصورة داخل مساحة CountFlow الخاصة.';$('globalImagePreview').classList.remove('hidden');
4920: }
4921: async function loadGlobalProductImagePreview(product){
4922:  resetGlobalImagePreview();
4923:  const token=state.catalogEditorImageToken,path=safeCatalogProductImagePath(product);
4924:  if(!path){$('globalImageCurrent').textContent='لا توجد صورة مرتبطة بهذا الصنف.';return;}
4925:  $('globalImageCurrent').textContent='جار تحميل معاينة الصورة المحفوظة…';
4926:  try{
4927:   const result=await db.storage.from('counting-product-images').createSignedUrl(path,3600);
4928:   if(token!==state.catalogEditorImageToken)return;
4929:   if(result.error||!result.data?.signedUrl)throw result.error||new Error('Signed image URL unavailable');
4930:   $('globalImageCurrent').textContent='الصورة الحالية محفوظة في مساحة CountFlow الخاصة.';
4931:   showGlobalImagePreview(result.data.signedUrl,'الصورة الحالية للصنف','رابط عرض مؤقت؛ لا يُحفظ الرابط داخل سجل الصنف.');
4932:  }catch(error){if(token===state.catalogEditorImageToken)$('globalImageCurrent').textContent='تعذر عرض الصورة الحالية؛ سيظل سجل الصنف محفوظاً.';console.warn('Global catalogue image preview failed',error);}
4933: }
4934: function csvCell(value){
4935:  let text=value===null||value===undefined?'':(typeof value==='object'?JSON.stringify(value):String(value));
4936:  if(typeof value==='string'&&/^[=+@-]/.test(text.trimStart()))text="'"+text;
4937:  return '"'+text.replace(/"/g,'""')+'"';
4938: }
4939: function downloadCatalogCsv(filename,headers,rows){
4940:  const content='\uFEFF'+[headers,...rows].map(row=>row.map(csvCell).join(',')).join('\r\n');
4941:  const blob=new Blob([content],{type:'text/csv;charset=utf-8;'});
4942:  const url=URL.createObjectURL(blob),anchor=document.createElement('a');
4943:  anchor.href=url;anchor.download=filename;anchor.style.display='none';document.body.appendChild(anchor);anchor.click();anchor.remove();
4944:  setTimeout(()=>URL.revokeObjectURL(url),1500);
4945: }
4946: function currentCatalogFilters(){
4947:  return {status:$('catalogStatusFilter')?.value||'active',category:$('catalogCategoryFilter')?.value.trim()||'',term:$('catalogSearch')?.value.trim().replace(/[%,()."'\\]/g,' ').replace(/\s+/g,' ').slice(0,90)||'',sort:['name','canonical_sku','barcode','category','base_unit'].includes(state.catalogSort)?state.catalogSort:'name',ascending:!!state.catalogSortAsc};
4948: }
4949: function applyCatalogFilters(query,filters){
4950:  if(filters.status==='active')query=query.eq('is_active',true);else if(filters.status==='inactive')query=query.eq('is_active',false);
4951:  if(filters.category)query=query.ilike('category','%'+filters.category+'%');
4952:  if(filters.term)query=query.or(['name','canonical_sku','barcode'].map(k=>k+'.ilike.%'+filters.term+'%').join(','));
4953:  return query;
4954: }
4955: async function applyUnifiedCatalogFilters(query,filters,clientId){
4956:  query=applyCatalogFilters(query,{...filters,term:''});
4957:  if(!filters.term)return {query};
4958:  const value=filters.term,conditions=['name','canonical_sku','barcode'].map(k=>k+'.ilike.%'+value+'%');
4959:  if(clientId){
4960:   const ids=[];let offset=0,pageSize=500;
4961:   while(true){
4962:    const result=await db.from('count_client_products').select('catalog_product_id').eq('client_id',clientId)
4963:     .or(['client_sku','client_barcode','name_override','category_override'].map(k=>k+'.ilike.%'+value+'%').join(','))
4964:     .order('catalog_product_id',{ascending:true}).range(offset,offset+pageSize-1);
4965:    if(result.error)throw result.error;
4966:    const page=result.data||[];ids.push(...page.map(x=>x.catalog_product_id).filter(Boolean));
4967:    if(page.length<pageSize)break;offset+=pageSize;
4968:    if(ids.length>CF_MAX_ITEM_ROWS)throw new Error('نتائج البحث كثيرة. أضف كلمة أكثر تحديداً ثم أعد المحاولة.');
4969:   }
4970:   const unique=[...new Set(ids)];
4971:   if(unique.length)conditions.push('id.in.('+unique.join(',')+')');
4972:  }
4973:  return {query:query.or(conditions.join(','))};
4974: }
4975: async function exportGlobalCatalogCsv(){
4976:  if(!state.user)return notify('سجّل الدخول أولاً.',true);
4977:  const button=$('catalogExport');button.disabled=true;
4978:  try{
4979:   const f=currentCatalogFilters(),rows=[],clientRows=new Map(),pageSize=500,clientId=state.catalogClientId;let offset=0;
4980:   while(true){
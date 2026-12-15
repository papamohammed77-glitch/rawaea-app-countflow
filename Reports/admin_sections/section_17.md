# Section 17: Role Membership and Global Catalog Image Utilities

**Line Range:** Lines 4801 to 5100 (Total: 300 lines)
**Purpose:** Implements role-to-user relationships and shared catalog-product image path, URL loading, rendering, and preview helpers.
**Contents:**
- Role-to-user mapping and membership helpers.
- Catalog image safety and loading: `safeCatalogProductImagePath` and `loadCatalogImageUrls`.
- Catalog image markup and preview helpers: `catalogImageMarkup`, `openCatalogImage`, `resetGlobalImagePreview`, and `showGlobalImagePreview`.

---

## Verbatim Code

```text
4801 |  const roleUsers=id=>new Set([
4802 |   ...(state.allMembers||[]).filter(m=>m.role_id===id).map(m=>m.user_id),
4803 |   ...(state.allAccounts||[]).filter(account=>account.default_role_id===id).map(account=>account.user_id)
4804 |  ]).size;
4805 |  $('roleSystemCount').textContent=systemRoles.length;$('roleCustomCount').textContent=custom.length;
4806 |  $('roleUsedCount').textContent=custom.filter(r=>usedIds.has(r.id)).length;$('roleUnusedCount').textContent=custom.filter(r=>!usedIds.has(r.id)).length;
4807 |  const systemQuery=($('roleSearch')?.value||'').trim().toLowerCase();
4808 |  const visibleSystemRoles=systemRoles.filter(r=>[r.name,r.role_key,r.description].some(v=>String(v||'').toLowerCase().includes(systemQuery)));
4809 |  systemList.innerHTML=visibleSystemRoles.length?'<table><thead><tr><th>الدور الوظيفي</th><th>المفتاح</th><th>الصلاحيات</th><th>مستخدمون مسندون</th><th>الحالة</th><th>الإجراء</th></tr></thead><tbody>'+visibleSystemRoles.map(r=>{
4810 |   const use=roleUsers(r.id),editable=Boolean(state.platformOwner);
4811 |   return '<tr'+(editable?' data-edit-system-role="'+esc(r.id)+'" tabindex="0" aria-label="فتح صلاحيات الدور '+esc(r.name)+'"':'')+'><td><b>'+esc(r.name)+'</b><span class="sub">'+esc(r.description||'دور وظيفي أساسي')+'</span></td><td>'+esc(r.role_key)+'</td><td>'+(state.rolePermissions.get(r.id)?.size||0)+'</td><td>'+use+'</td><td>'+statusPill(r.is_active?'active':'paused')+'</td><td>'+(editable?'<span class="pill ok">اضغط لفتح الصلاحيات</span>':'<span class="pill">دور وظيفي محفوظ</span>')+'</td></tr>';
4812 |  }).join('')+'</tbody></table>':'<div class="empty">لا توجد أدوار وظيفية تطابق البحث.</div>';
4813 |  systemList.querySelectorAll('[data-edit-system-role]').forEach(row=>{
4814 |   const open=()=>{const role=state.roles.find(x=>x.id===row.dataset.editSystemRole);if(role)openRoleEditor(role,'system');};
4815 |   row.addEventListener('click',open);
4816 |   row.addEventListener('keydown',event=>{if(event.key==='Enter'||event.key===' '){event.preventDefault();open();}});
4817 |  });
4818 |  const q=($('customRoleSearch')?.value||'').trim().toLowerCase();
4819 |  const rows=custom.filter(r=>[r.name,r.role_key,r.description].some(v=>String(v||'').toLowerCase().includes(q)));
4820 |  customList.innerHTML=rows.length?'<table><thead><tr><th>الدور المخصص</th><th>الصلاحيات</th><th>مستخدمون مسندون</th><th>الحالة</th><th>الإدارة</th></tr></thead><tbody>'+rows.map(r=>{
4821 |   const use=roleUsers(r.id);
4822 |   return '<tr><td><button type="button" class="soft cf-role-name-link" data-edit-custom-role="'+esc(r.id)+'" aria-label="تعديل الدور '+esc(r.name)+'">'+esc(r.name)+'</button><span class="sub">'+esc(r.role_key)+' · '+esc(r.description||'بدون وصف')+'</span></td><td>'+(state.rolePermissions.get(r.id)?.size||0)+'</td><td>'+use+'</td><td>'+statusPill(r.is_active?'active':'paused')+'</td><td><div class="cf-inline-actions"><button type="button" class="soft" data-edit-custom-role="'+esc(r.id)+'">تعديل</button><button type="button" class="soft" data-clone-custom-role="'+esc(r.id)+'">نسخ الدور</button><button type="button" class="danger" data-delete-custom-role="'+esc(r.id)+'">حذف</button></div></td></tr>';
4823 |  }).join('')+'</tbody></table>':'<div class="empty">لا توجد أدوار مخصصة تطابق البحث في النطاق المحدد.</div>';
4824 |  customList.querySelectorAll('[data-edit-custom-role]').forEach(button=>{
4825 |   button.onclick=()=>{const role=state.roles.find(x=>x.id===button.dataset.editCustomRole);if(role)openRoleEditor(role,'custom');};
4826 |  });
4827 |  customList.querySelectorAll('[data-clone-custom-role]').forEach(button=>button.onclick=()=>{
4828 |   const role=state.roles.find(x=>x.id===button.dataset.cloneCustomRole);if(!role)return;
4829 |   const copyKey=(role.role_key.slice(0,49)+'_copy_'+Date.now().toString().slice(-6)).slice(0,64);
4830 |   resetCustomRole();$('customRoleKey').value=copyKey;$('customRoleName').value=('نسخة من '+role.name).slice(0,80);$('customRoleDescription').value=role.description||'';
4831 |   renderRolePermissions([...(state.rolePermissions.get(role.id)||[])]);syncRoleScopeGuidance();
4832 |   openWorkspaceDialog('roleManagementPanel','customRoleName');notify('تم تجهيز نسخة قابلة للتعديل؛ لن تُحفظ قبل الضغط على إنشاء الدور والصلاحيات.');
4833 |  });
4834 |  customList.querySelectorAll('[data-delete-custom-role]').forEach(button=>button.onclick=()=>deleteCustomProjectRole(button.dataset.deleteCustomRole));
4835 |}
4836 |$('customRoleForm').addEventListener('submit',async e=>{
4837 |  e.preventDefault();
4838 |  const form=e.currentTarget,id=$('customRoleId').value.trim(),existingRole=id?state.roleMap.get(id):null,isSystemRole=Boolean(existingRole?.is_system);
4839 |  const roleClientId=state.platformOwner?state.roleClientId:(state.clientId||state.project?.client_id||null);
4840 |  if(!isSystemRole&&!roleClientId&&!state.platformOwner)return notify('لا تملك صلاحية إنشاء دور عام.',true);
4841 |  if(id&&!existingRole)return notify('تعذر العثور على الدور الحالي؛ أعد تحميل قائمة الأدوار.',true);
4842 |  if(isSystemRole&&(!state.platformOwner||existingRole.client_id!==null||existingRole.scope!=='project'))return notify('لا تملك صلاحية تعديل هذا الدور الوظيفي.',true);
4843 |  setBusy(form,true);
4844 |  try{
4845 |   const codes=[...(state.roleEditorPermissions||[])].sort(),has=code=>codes.includes(code);
4846 |   if(has('app.counter.access')&&!has('count.entry.create'))throw new Error('تطبيق العد يتطلب أيضاً صلاحية تسجيل عمليات العد count.entry.create.');
4847 |   if(has('app.supervisor.access')&&(!has('team.manage')||!(has('operation.read')||has('operation.manage'))))throw new Error('تطبيق المشرف يتطلب إدارة الفريق team.manage وعرض العمليات أو إدارتها.');
4848 |   if(has('app.monitoring.access')&&!has('control.read'))throw new Error('تطبيق المراقبة يتطلب صلاحية control.read.');
4849 |   if(has('app.admin.access')&&!['operation.read','operation.manage','team.read','team.manage','control.read'].some(has))throw new Error('النظام الأم يتطلب صلاحية شاشة واحدة على الأقل.');
4850 |   const sensitive=codes.filter(code=>state.permissions.find(p=>p.code===code)?.is_sensitive||code.startsWith('app.'));
4851 |   if(sensitive.length&&!await confirmAction('يتضمن الدور صلاحيات حساسة أو صلاحيات دخول إلى تطبيقات. راجع الاختيارات قبل الحفظ.',{title:'تأكيد الصلاحيات الحساسة',confirmText:'حفظ'}))return;
4852 |   if(isSystemRole){
4853 |    const rpc=await db.rpc('count_update_system_role_permissions',{p_role_id:id,p_permission_codes:codes});
4854 |    if(rpc.error)throw rpc.error;
4855 |    closeWorkspaceDialog('roleManagementPanel');resetCustomRole();await loadRoleCatalog();
4856 |    notify('تم تحديث صلاحيات الدور الوظيفي؛ سيُطبق التغيير على جميع المستخدمين المسند إليهم هذا الدور.');
4857 |    return;
4858 |   }
4859 |   if(id){
4860 |    const rpc=await db.rpc('count_update_custom_project_role',{p_role_id:id,p_name:$('customRoleName').value.trim(),p_description:$('customRoleDescription').value.trim(),p_permission_codes:codes});
4861 |    if(rpc.error)throw rpc.error;
4862 |   }else{
4863 |    const payload={client_id:roleClientId||null,role_key:$('customRoleKey').value.trim()||('custom_'+crypto.randomUUID().replace(/-/g,'')),name:$('customRoleName').value.trim(),description:$('customRoleDescription').value.trim(),scope:'project',is_system:false,is_active:true,created_by:state.user.id};
4864 |    if(payload.name.length<2)throw new Error('اسم الدور يجب ألا يقل عن حرفين.');
4865 |    const reservedOwnerNames=new Set(['owner','platform owner','platform_owner','مالك المنصة','مالك countflow','مالك كاونت فلو']);
4866 |    if(reservedOwnerNames.has(payload.name.toLowerCase()))throw new Error('اسم المالك محجوز؛ لا يمكن إنشاء دور بهذا الاسم.');
4867 |    if(['owner','platform_owner'].includes(payload.role_key.toLowerCase()))throw new Error('مفتاح دور المالك محجوز ولا يمكن إنشاؤه.');
4868 |    const insert=await db.from('count_roles').insert(payload).select('id').single();if(insert.error)throw insert.error;
4869 |    const createdRoleId=insert.data.id;
4870 |    const permissionSave=await db.rpc('count_update_role_permissions',{p_role_id:createdRoleId,p_permission_codes:codes});
4871 |    if(permissionSave.error){
4872 |     const cleanup=await db.from('count_roles').delete().eq('id',createdRoleId);
4873 |     if(cleanup.error)console.error('New role cleanup failed after permission validation:',cleanup.error);
4874 |     throw permissionSave.error;
4875 |    }
4876 |   }
4877 |   closeWorkspaceDialog('roleManagementPanel');resetCustomRole();await loadRoleCatalog();
4878 |   notify(id?'تم حفظ بيانات الدور المخصص وصلاحياته في معاملة واحدة.':'تم إنشاء الدور المخصص وحفظ صلاحياته.');
4879 |  }catch(err){fail(isSystemRole?'تعذر حفظ صلاحيات الدور الوظيفي':'تعذر حفظ الدور المخصص',err);}
4880 |  finally{setBusy(form,false);}
4881 | });
4882 | $('resetCustomRole').onclick=()=>{resetCustomRole();$('customRoleName').focus();};
4883 | $('deleteCustomRoleFromEditor').onclick=()=>deleteCustomProjectRole($('customRoleId').value.trim(),{fromEditor:true});
4884 |function safeCatalogProductImagePath(product){
4885 | const id=String(product?.id||''),path=String(product?.image_storage_path||'');
4886 | if(!id||!path.startsWith('catalog/products/'+id+'/'))return '';
4887 | const name=path.slice(('catalog/products/'+id+'/').length);
4888 | return /^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$/.test(name)?path:'';
4889 |}
4890 |async function loadCatalogImageUrls(rows,requestToken){
4891 | const paths=[...new Set((rows||[]).filter(p=>p.is_active).map(safeCatalogProductImagePath).filter(Boolean))];
4892 | state.catalogImageUrls=new Map();
4893 | if(!paths.length||requestToken!==state.catalogRequestToken)return;
4894 | try{
4895 |  const result=await db.storage.from('counting-product-images').createSignedUrls(paths,3600);
4896 |  if(result.error)throw result.error;
4897 |  if(requestToken!==state.catalogRequestToken)return;
4898 |  for(const item of result.data||[])if(item.path&&item.signedUrl)state.catalogImageUrls.set(item.path,item.signedUrl);
4899 | }catch(error){console.warn('Catalogue image preview URLs unavailable',error);}
4900 |}
4901 |function catalogImageMarkup(product){
4902 | const path=safeCatalogProductImagePath(product),url=path?state.catalogImageUrls.get(path):'';
4903 | if(url)return '<button type="button" class="cf-catalog-image-button" data-preview-catalog-image="'+esc(product.id)+'" aria-label="معاينة صورة '+esc(product.name||'الصنف')+'"><img class="cf-catalog-thumb" src="'+esc(url)+'" alt="" loading="lazy"></button>';
4904 | const hint=product.image_storage_path?(product.is_active?'تعذر تحميل الصورة':'الصورة غير متاحة للصنف الموقوف'):'لا توجد صورة';
4905 | return '<span class="cf-catalog-image-empty" title="'+esc(hint)+'" aria-label="'+esc(hint)+'"><i class="fa-regular fa-image" aria-hidden="true"></i></span>';
4906 |}
4907 |function openCatalogImage(product){
4908 | const path=safeCatalogProductImagePath(product),url=path?state.catalogImageUrls.get(path):'';
4909 | if(!url)return notify('صورة هذا الصنف غير متاحة للعرض حالياً.',true);
4910 | if(window.Swal?.fire)window.Swal.fire({title:product.name||'صورة الصنف',imageUrl:url,imageAlt:product.name||'صورة الصنف',imageWidth:720,showConfirmButton:false,showCloseButton:true,customClass:{popup:'cf-swal-popup'}});
4911 |}
4912 |function resetGlobalImagePreview(){
4913 | state.catalogEditorImageToken=(state.catalogEditorImageToken||0)+1;
4914 | if(state.globalImagePreviewObjectUrl){URL.revokeObjectURL(state.globalImagePreviewObjectUrl);state.globalImagePreviewObjectUrl=null;}
4915 | $('globalImagePreview').classList.add('hidden');$('globalImagePreviewImg').removeAttribute('src');$('globalImageFile').value='';
4916 |}
4917 |function showGlobalImagePreview(url,title,note){
4918 | if(!url)return;
4919 | $('globalImagePreviewImg').src=url;$('globalImagePreviewTitle').textContent=title||'صورة الصنف';$('globalImagePreviewNote').textContent=note||'تُحفظ الصورة داخل مساحة CountFlow الخاصة.';$('globalImagePreview').classList.remove('hidden');
4920 |}
4921 |async function loadGlobalProductImagePreview(product){
4922 | resetGlobalImagePreview();
4923 | const token=state.catalogEditorImageToken,path=safeCatalogProductImagePath(product);
4924 | if(!path){$('globalImageCurrent').textContent='لا توجد صورة مرتبطة بهذا الصنف.';return;}
4925 | $('globalImageCurrent').textContent='جار تحميل معاينة الصورة المحفوظة…';
4926 | try{
4927 |  const result=await db.storage.from('counting-product-images').createSignedUrl(path,3600);
4928 |  if(token!==state.catalogEditorImageToken)return;
4929 |  if(result.error||!result.data?.signedUrl)throw result.error||new Error('Signed image URL unavailable');
4930 |  $('globalImageCurrent').textContent='الصورة الحالية محفوظة في مساحة CountFlow الخاصة.';
4931 |  showGlobalImagePreview(result.data.signedUrl,'الصورة الحالية للصنف','رابط عرض مؤقت؛ لا يُحفظ الرابط داخل سجل الصنف.');
4932 | }catch(error){if(token===state.catalogEditorImageToken)$('globalImageCurrent').textContent='تعذر عرض الصورة الحالية؛ سيظل سجل الصنف محفوظاً.';console.warn('Global catalogue image preview failed',error);}
4933 |}
4934 |function csvCell(value){
4935 | let text=value===null||value===undefined?'':(typeof value==='object'?JSON.stringify(value):String(value));
4936 | if(typeof value==='string'&&/^[=+@-]/.test(text.trimStart()))text="'"+text;
4937 | return '"'+text.replace(/"/g,'""')+'"';
4938 |}
4939 |function downloadCatalogCsv(filename,headers,rows){
4940 | const content='\uFEFF'+[headers,...rows].map(row=>row.map(csvCell).join(',')).join('\r\n');
4941 | const blob=new Blob([content],{type:'text/csv;charset=utf-8;'});
4942 | const url=URL.createObjectURL(blob),anchor=document.createElement('a');
4943 | anchor.href=url;anchor.download=filename;anchor.style.display='none';document.body.appendChild(anchor);anchor.click();anchor.remove();
4944 | setTimeout(()=>URL.revokeObjectURL(url),1500);
4945 |}
4946 |function currentCatalogFilters(){
4947 | return {status:$('catalogStatusFilter')?.value||'active',category:$('catalogCategoryFilter')?.value.trim()||'',term:$('catalogSearch')?.value.trim().replace(/[%,()."'\\]/g,' ').replace(/\s+/g,' ').slice(0,90)||'',sort:['name','canonical_sku','barcode','category','base_unit'].includes(state.catalogSort)?state.catalogSort:'name',ascending:!!state.catalogSortAsc};
4948 |}
4949 |function applyCatalogFilters(query,filters){
4950 | if(filters.status==='active')query=query.eq('is_active',true);else if(filters.status==='inactive')query=query.eq('is_active',false);
4951 | if(filters.category)query=query.ilike('category','%'+filters.category+'%');
4952 | if(filters.term)query=query.or(['name','canonical_sku','barcode'].map(k=>k+'.ilike.%'+filters.term+'%').join(','));
4953 | return query;
4954 |}
4955 |async function applyUnifiedCatalogFilters(query,filters,clientId){
4956 | query=applyCatalogFilters(query,{...filters,term:''});
4957 | if(!filters.term)return {query};
4958 | const value=filters.term,conditions=['name','canonical_sku','barcode'].map(k=>k+'.ilike.%'+value+'%');
4959 | if(clientId){
4960 |  const ids=[];let offset=0,pageSize=500;
4961 |  while(true){
4962 |   const result=await db.from('count_client_products').select('catalog_product_id').eq('client_id',clientId)
4963 |    .or(['client_sku','client_barcode','name_override','category_override'].map(k=>k+'.ilike.%'+value+'%').join(','))
4964 |    .order('catalog_product_id',{ascending:true}).range(offset,offset+pageSize-1);
4965 |   if(result.error)throw result.error;
4966 |   const page=result.data||[];ids.push(...page.map(x=>x.catalog_product_id).filter(Boolean));
4967 |   if(page.length<pageSize)break;offset+=pageSize;
4968 |   if(ids.length>CF_MAX_ITEM_ROWS)throw new Error('نتائج البحث كثيرة. أضف كلمة أكثر تحديداً ثم أعد المحاولة.');
4969 |  }
4970 |  const unique=[...new Set(ids)];
4971 |  if(unique.length)conditions.push('id.in.('+unique.join(',')+')');
4972 | }
4973 | return {query:query.or(conditions.join(','))};
4974 |}
4975 |async function exportGlobalCatalogCsv(){
4976 | if(!state.user)return notify('سجّل الدخول أولاً.',true);
4977 | const button=$('catalogExport');button.disabled=true;
4978 | try{
4979 |  const f=currentCatalogFilters(),rows=[],clientRows=new Map(),pageSize=500,clientId=state.catalogClientId;let offset=0;
4980 |  while(true){
4981 |   let q=db.from('count_catalog_products').select('id,canonical_sku,barcode,name,category,base_unit,units,is_active,image_storage_path').order(f.sort,{ascending:f.ascending}).order('id',{ascending:true});
4982 |   const filtered=await applyUnifiedCatalogFilters(q,f,clientId);q=filtered.query.range(offset,offset+pageSize-1);
4983 |   const result=await q;if(result.error)throw result.error;
4984 |   const page=result.data||[];
4985 |   if(clientId&&page.length){
4986 |    const local=await db.from('count_client_products').select('catalog_product_id,client_sku,client_barcode,name_override,category_override,base_unit_override,units_override,image_storage_path_override,is_active').eq('client_id',clientId).in('catalog_product_id',page.map(p=>p.id));
4987 |    if(local.error)throw local.error;
4988 |    for(const item of local.data||[])clientRows.set(item.catalog_product_id,item);
4989 |   }
4990 |   rows.push(...page);if(page.length<pageSize)break;offset+=pageSize;
4991 |   if(rows.length>CF_MAX_ITEM_ROWS)throw new Error('نتائج التصدير كثيرة. حدّد نطاقاً أصغر أو استخدم بحثاً أكثر تحديداً.');
4992 |  }
4993 |  downloadCatalogCsv('CountFlow-unified-catalog-'+new Date().toISOString().slice(0,10)+'.csv',
4994 |   ['كود الصنف','الباركود','اسم الصنف','التصنيف','وحدة الأساس','الوحدات البديلة JSON','SKU المؤسسة','باركود المؤسسة','اسم المؤسسة','حالة الصنف','حالة الارتباط','مسار الصورة'],
4995 |   rows.map(p=>{const local=clientRows.get(p.id);return [p.canonical_sku,p.barcode,p.name,p.category,p.base_unit,p.units,local?.client_sku,local?.client_barcode,local?.name_override,p.is_active?'نشط':'موقوف',local?(local.is_active?'مرتبط':'موقوف'):'غير مرتبط',p.image_storage_path];}));
4996 |  notify('تم تصدير '+rows.length.toLocaleString('ar-EG')+' صنفاً مع حقول المؤسسة المختارة.');
4997 | }catch(error){fail('تعذر تصدير دليل الأصناف الموحد',error);}finally{button.disabled=false;}
4998 |}
4999 |async function exportProjectCatalogCsv(){
5000 | const project=state.project;if(!project)return notify('اختر ملف تكليف أولاً.',true);
5001 | const button=$('projectCatalogExport');button.disabled=true;
5002 | try{
5003 |  const rows=[],pageSize=500;let offset=0;
5004 |  while(true){
5005 |   const result=await db.from('count_products').select('sku,barcode,name,category,base_unit,units,expected_qty,image_url,is_active').eq('project_id',project.id).order('name',{ascending:true}).order('id',{ascending:true}).range(offset,offset+pageSize-1);
5006 |   if(result.error)throw result.error;const page=result.data||[];rows.push(...page);if(page.length<pageSize)break;offset+=pageSize;
5007 |   if(rows.length>=200000)throw new Error('ملف التصدير كبير جداً. ضيّق نطاق الأصناف ثم أعد المحاولة.');
5008 |  }
5009 |  downloadCatalogCsv('CountFlow-project-products-'+String(project.project_code||project.id).replace(/[^A-Za-z0-9_-]/g,'-')+'-'+new Date().toISOString().slice(0,10)+'.csv',
5010 |   ['SKU','الباركود','اسم الصنف','التصنيف','وحدة الأساس','الوحدات JSON','الكمية المرجعية','مرجع الصورة','الحالة'],
5011 |   rows.map(p=>[p.sku,p.barcode,p.name,p.category,p.base_unit,p.units,p.expected_qty,p.image_url,p.is_active?'نشط':'موقوف']));
5012 |  notify('تم تصدير '+rows.length.toLocaleString('ar-EG')+' صنفاً من التكليف المحدد.');
5013 | }catch(error){fail('تعذر تصدير أصناف التكليف',error);}finally{button.disabled=false;}
5014 |}
5015 |async function loadCatalog(){
5016 | if(!state.user)return;
5017 | const requestToken=state.catalogRequestToken=(state.catalogRequestToken||0)+1;
5018 | const filters=currentCatalogFilters(),sort=filters.sort,table=$('itemsTable');
5019 | table?.setAttribute('aria-busy','true');
5020 | try{
5021 |  let q=db.from('count_catalog_products').select('id,canonical_sku,barcode,name,category,base_unit,units,is_active,image_storage_path',{count:'exact'}).order(sort,{ascending:state.catalogSortAsc}).order('id',{ascending:true});
5022 |  const filtered=await applyUnifiedCatalogFilters(q,filters,state.catalogClientId);
5023 |  const size=50,page=Math.max(1,Number(state.catalogPage)||1);q=filtered.query.range((page-1)*size,page*size-1);
5024 |  const x=await q;if(x.error)throw x.error;if(requestToken!==state.catalogRequestToken)return;
5025 |  state.catalogProducts=x.data||[];state.catalogTotal=Number(x.count||0);
5026 |  const scopedClient=state.catalogClientId,productIds=state.catalogProducts.map(p=>p.id);
5027 |  state.catalogClientRows=[];
5028 |  state.catalogLinkRows=[];
5029 |  if(productIds.length){const links=await db.from('count_client_products').select('catalog_product_id,client_id').in('catalog_product_id',productIds);if(links.error)throw links.error;state.catalogLinkRows=links.data||[];}
5030 |  if(scopedClient&&productIds.length){
5031 |   const local=await db.from('count_client_products').select('id,client_id,catalog_product_id,client_sku,client_barcode,name_override,category_override,base_unit_override,units_override,image_storage_path_override,is_active').eq('client_id',scopedClient).in('catalog_product_id',productIds);
5032 |   if(local.error)throw local.error;state.catalogClientRows=local.data||[];
5033 |  }
5034 |  await loadCatalogImageUrls(state.catalogProducts,requestToken);if(requestToken!==state.catalogRequestToken)return;
5035 |  $('catalogResultCount').textContent=state.catalogTotal.toLocaleString('ar-EG')+' صنفاً في الدليل'+(scopedClient?' · مع بيانات المؤسسة المختارة':'');
5036 |  const localByProduct=new Map((state.catalogClientRows||[]).map(r=>[r.catalog_product_id,r]));
5037 |  const linksByProduct=new Map();
5038 |  for(const link of state.catalogLinkRows||[]){if(!linksByProduct.has(link.catalog_product_id))linksByProduct.set(link.catalog_product_id,[]);linksByProduct.get(link.catalog_product_id).push(link);}
5039 |  table.innerHTML=state.catalogProducts.length?'<table class="cf-catalog-table"><thead><tr><th>الصورة</th><th><button type="button" class="table-sort" data-sort-catalog="canonical_sku">اسم الصنف</button></th><th>الباركود</th><th>الوحدة</th><th>التصنيف</th><th>حالة الارتباط</th><th>الحالة</th></tr></thead><tbody>'+state.catalogProducts.map(p=>{
5040 |   const units=productUnitRows(Array.isArray(p.units)?p.units:[]),m=localByProduct.get(p.id),name=m?.name_override||p.name,barcode=p.barcode,unit=p.base_unit,category=p.category,unitSummary=units.length?units.length+' وحدات بديلة':'';
5041 |   const links=linksByProduct.get(p.id)||[],linkNames=[...new Set(links.map(x=>state.clients.find(c=>c.id===x.client_id)?.name||'مؤسسة'))];
5042 |   const linkStatus=linkNames.length===0?'غير مرتبط':linkNames.length===1?'مرتبط بـ '+linkNames[0]:'مرتبط بعدة مؤسسات';
5043 |   const canAttach=Boolean(state.project?.id&&state.project.client_id===scopedClient&&m?.id&&state.canManageClientCatalog);
5044 |   const attachmentBlocked=(state.sessions||[]).some(item=>['active','paused','review'].includes(item.status));
5045 |   const actions=(state.platformOwner?'<button class="soft" type="button" data-edit-catalog="'+esc(p.id)+'">تعديل</button><button class="'+(p.is_active?'danger':'soft')+'" type="button" data-catalog-state="'+esc(p.id)+'">'+(p.is_active?'إيقاف':'تفعيل')+'</button>':'')+
5046 |    (state.canManageClientCatalog&&scopedClient?'<button class="soft" type="button" data-edit-client-map="'+esc(p.id)+'">'+(m?'بيانات المؤسسة':'إضافة بيانات المؤسسة')+'</button>':'')+
5047 |    (canAttach?'<button class="soft" type="button" data-attach-client-catalog-product="'+esc(m.id)+'" '+(attachmentBlocked?'disabled':'')+'>إضافة للتكليف</button>':'');
5048 |   return '<tr tabindex="0" data-open-catalog-item="'+esc(p.id)+'" aria-label="فتح تفاصيل '+esc(name)+'"><td>'+catalogImageMarkup(p)+'</td><td><b>'+esc(name)+'</b></td><td><span dir="ltr">'+esc(barcode||'—')+'</span></td><td>'+esc(unit||'—')+(unitSummary?'<span class="sub">'+esc(unitSummary)+'</span>':'')+'</td><td>'+esc(category||'—')+'</td><td>'+esc(linkStatus)+'</td><td>'+statusPill(p.is_active?'active':'paused')+'<div class="cf-inline-actions">'+actions+'</div></td></tr>';
5049 |  }).join('')+'</tbody></table>':'<div class="empty">لا توجد أصناف مطابقة للبحث والمرشحات الحالية.</div>';
5050 |  table.querySelectorAll('[data-preview-catalog-image]').forEach(b=>b.onclick=e=>{e.stopPropagation();const p=state.catalogProducts.find(x=>x.id===b.dataset.previewCatalogImage);if(p)openCatalogImage(p);});
5051 |  table.querySelectorAll('[data-sort-catalog]').forEach(b=>b.onclick=e=>{e.stopPropagation();const k=b.dataset.sortCatalog;if(state.catalogSort===k)state.catalogSortAsc=!state.catalogSortAsc;else{state.catalogSort=k;state.catalogSortAsc=true;}state.catalogPage=1;loadCatalog().catch(e=>fail('تعذر ترتيب الأصناف',e));});
5052 |  table.querySelectorAll('[data-open-catalog-item]').forEach(row=>{const open=()=>{const p=state.catalogProducts.find(x=>x.id===row.dataset.openCatalogItem);if(p)openUnifiedCatalogItem(p).catch(e=>fail('تعذر فتح تفاصيل الصنف',e));};row.addEventListener('click',e=>{if(e.target.closest('button'))return;open();});row.addEventListener('keydown',e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();open();}});});
5053 |  table.querySelectorAll('[data-edit-catalog]').forEach(b=>b.onclick=e=>{e.stopPropagation();const p=state.catalogProducts.find(x=>x.id===b.dataset.editCatalog);if(p)openUnifiedCatalogItem(p).catch(err=>fail('تعذر فتح الصنف',err));});
5054 |  table.querySelectorAll('[data-edit-client-map]').forEach(b=>b.onclick=e=>{e.stopPropagation();const p=state.catalogProducts.find(x=>x.id===b.dataset.editClientMap);if(p)openUnifiedCatalogItem(p).catch(err=>fail('تعذر فتح بيانات المؤسسة',err));});
5055 |  table.querySelectorAll('[data-attach-client-catalog-product]').forEach(b=>b.onclick=e=>{e.stopPropagation();attachClientCatalogProductToProject(b.dataset.attachClientCatalogProduct,b);});
5056 |  table.querySelectorAll('[data-catalog-state]').forEach(b=>b.onclick=e=>{e.stopPropagation();toggleCatalogProduct(b.dataset.catalogState);});
5057 |  const pages=Math.max(1,Math.ceil(state.catalogTotal/size));$('itemsPagination').innerHTML='<span class="hint">عرض '+(state.catalogTotal?(page-1)*size+1:0)+'–'+Math.min(page*size,state.catalogTotal)+' من '+state.catalogTotal+' · الصفحة '+page+' / '+pages+'</span><div class="actions"><button id="catalogPrev" class="soft" type="button" '+(page<=1?'disabled':'')+'>السابق</button><button id="catalogNext" class="soft" type="button" '+(page>=pages?'disabled':'')+'>التالي</button></div>';$('catalogPrev').onclick=()=>{if(state.catalogPage>1){state.catalogPage--;loadCatalog().catch(e=>fail('تعذر تحميل الصفحة',e));}};$('catalogNext').onclick=()=>{if(state.catalogPage<pages){state.catalogPage++;loadCatalog().catch(e=>fail('تعذر تحميل الصفحة',e));}};
5058 | }catch(error){
5059 |  if(requestToken===state.catalogRequestToken){
5060 |   if(table)table.innerHTML='<div class="empty" role="alert">تعذر تحميل دليل الأصناف الآن. بقي تسجيل الدخول محفوظاً؛ تحقق من الاتصال أو الصلاحية ثم اضغط «تحديث» لإعادة المحاولة.</div>';
5061 |   const count=$('catalogResultCount');if(count)count.textContent='تعذر تحديث نتائج الدليل';
5062 |   const pagination=$('itemsPagination');if(pagination)pagination.innerHTML='';
5063 |  }
5064 |  throw error;
5065 | }finally{if(requestToken===state.catalogRequestToken)table?.removeAttribute('aria-busy');}
5066 |}
5067 |async function toggleCatalogProduct(id){
5068 |  if(!state.platformOwner)return notify('تعديل الأصناف متاح لمالك المنصة فقط.',true);
5069 |  const p=state.catalogProducts.find(x=>x.id===id);if(!p)return;
5070 |  if(p.is_active&&!await confirmAction('سيتم إيقاف الصنف عن الاستخدام في عمليات الجرد الجديدة. ستظل بياناته وروابطه التاريخية محفوظة. هل تريد المتابعة؟',{title:'إيقاف صنف',confirmText:'إيقاف الصنف'}))return;
5071 |  const {error}=await db.from('count_catalog_products').update({is_active:!p.is_active,updated_by:state.user.id,updated_at:new Date().toISOString()}).eq('id',id);
5072 |  if(error)throw error;
5073 |  notify(p.is_active?'تم إيقاف الصنف مع الاحتفاظ بسجله وروابطه.':'تمت إعادة تفعيل الصنف.');
5074 |  await loadCatalog();
5075 | }
5076 | function resetGlobalProductForm(){closeItemEditor();}
5077 |
5078 |  bindItemEditorEvents();
5079 |bindCatalogImportActions();
5080 |$('catalogAddProduct').onclick=()=>openItemEditor(null,null);
5081 |$('catalogImportOpen').onclick=openItemsImportModal;
5082 |$('catalogMode').addEventListener('change',()=>switchCatalogView($('catalogMode').value));
5083 |$('catalogResetFilters').onclick=()=>{
5084 | $('catalogSearch').value='';$('catalogCategoryFilter').value='';$('catalogStatusFilter').value='active';state.catalogPage=1;updateCatalogFilterSummary();
5085 | if(state.catalogView==='project')loadProductsPage(1,'').catch(e=>fail('تعذر إعادة ضبط المرشحات',e));else loadCatalog().catch(e=>fail('تعذر إعادة ضبط المرشحات',e));
5086 |};
5087 |function scheduleCatalogReload(){updateCatalogFilterSummary();clearTimeout(state.catalogSearchTimer);state.catalogSearchTimer=setTimeout(()=>{
5088 | if(state.catalogView==='project')loadProductsPage(1,$('catalogSearch').value).catch(e=>fail('تعذر تحديث نتائج البحث',e));
5089 | else{state.catalogPage=1;loadCatalog().catch(e=>fail('تعذر تحديث نتائج البحث',e));}
5090 |},260);}
5091 |$('catalogSearch').oninput=scheduleCatalogReload;$('catalogCategoryFilter').oninput=scheduleCatalogReload;$('catalogStatusFilter').onchange=scheduleCatalogReload;
5092 |$('catalogRefresh').onclick=()=>{if(state.catalogView==='project')loadProductsPage(1,$('catalogSearch').value).catch(e=>fail('تعذر التحديث',e));else loadCatalog().catch(e=>fail('تعذر التحديث',e));};
5093 |$('catalogClientScope').addEventListener('change',async()=>{
5094 | if(state.catalogView==='project'){syncCatalogScopeControls();return;}
5095 | if(state.clientCatalogImport?.busy){$('catalogClientScope').value=state.catalogClientId||'';updateCatalogFilterSummary();return notify('لا يمكن تغيير النطاق أثناء الاستيراد.',true);}
5096 | if(state.clientCatalogImport?.file)resetClientCatalogImport();
5097 | state.catalogClientId=$('catalogClientScope').value||null;updateCatalogFilterSummary();updateCatalogImportActions();
5098 | try{await refreshClientCatalogPermission();state.catalogPage=1;await loadCatalog();}
5099 | catch(e){fail('تعذر تغيير نطاق الأصناف',e);}
5100 |});
```

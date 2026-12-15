# Lines 4981-5229 (Total 249)
4981:    let q=db.from('count_catalog_products').select('id,canonical_sku,barcode,name,category,base_unit,units,is_active,image_storage_path').order(f.sort,{ascending:f.ascending}).order('id',{ascending:true});
4982:    const filtered=await applyUnifiedCatalogFilters(q,f,clientId);q=filtered.query.range(offset,offset+pageSize-1);
4983:    const result=await q;if(result.error)throw result.error;
4984:    const page=result.data||[];
4985:    if(clientId&&page.length){
4986:     const local=await db.from('count_client_products').select('catalog_product_id,client_sku,client_barcode,name_override,category_override,base_unit_override,units_override,image_storage_path_override,is_active').eq('client_id',clientId).in('catalog_product_id',page.map(p=>p.id));
4987:     if(local.error)throw local.error;
4988:     for(const item of local.data||[])clientRows.set(item.catalog_product_id,item);
4989:    }
4990:    rows.push(...page);if(page.length<pageSize)break;offset+=pageSize;
4991:    if(rows.length>CF_MAX_ITEM_ROWS)throw new Error('نتائج التصدير كثيرة. حدّد نطاقاً أصغر أو استخدم بحثاً أكثر تحديداً.');
4992:   }
4993:   downloadCatalogCsv('CountFlow-unified-catalog-'+new Date().toISOString().slice(0,10)+'.csv',
4994:    ['كود الصنف','الباركود','اسم الصنف','التصنيف','وحدة الأساس','الوحدات البديلة JSON','SKU المؤسسة','باركود المؤسسة','اسم المؤسسة','حالة الصنف','حالة الارتباط','مسار الصورة'],
4995:    rows.map(p=>{const local=clientRows.get(p.id);return [p.canonical_sku,p.barcode,p.name,p.category,p.base_unit,p.units,local?.client_sku,local?.client_barcode,local?.name_override,p.is_active?'نشط':'موقوف',local?(local.is_active?'مرتبط':'موقوف'):'غير مرتبط',p.image_storage_path];}));
4996:   notify('تم تصدير '+rows.length.toLocaleString('ar-EG')+' صنفاً مع حقول المؤسسة المختارة.');
4997:  }catch(error){fail('تعذر تصدير دليل الأصناف الموحد',error);}finally{button.disabled=false;}
4998: }
4999: async function exportProjectCatalogCsv(){
5000:  const project=state.project;if(!project)return notify('اختر ملف تكليف أولاً.',true);
5001:  const button=$('projectCatalogExport');button.disabled=true;
5002:  try{
5003:   const rows=[],pageSize=500;let offset=0;
5004:   while(true){
5005:    const result=await db.from('count_products').select('sku,barcode,name,category,base_unit,units,expected_qty,image_url,is_active').eq('project_id',project.id).order('name',{ascending:true}).order('id',{ascending:true}).range(offset,offset+pageSize-1);
5006:    if(result.error)throw result.error;const page=result.data||[];rows.push(...page);if(page.length<pageSize)break;offset+=pageSize;
5007:    if(rows.length>=200000)throw new Error('ملف التصدير كبير جداً. ضيّق نطاق الأصناف ثم أعد المحاولة.');
5008:   }
5009:   downloadCatalogCsv('CountFlow-project-products-'+String(project.project_code||project.id).replace(/[^A-Za-z0-9_-]/g,'-')+'-'+new Date().toISOString().slice(0,10)+'.csv',
5010:    ['SKU','الباركود','اسم الصنف','التصنيف','وحدة الأساس','الوحدات JSON','الكمية المرجعية','مرجع الصورة','الحالة'],
5011:    rows.map(p=>[p.sku,p.barcode,p.name,p.category,p.base_unit,p.units,p.expected_qty,p.image_url,p.is_active?'نشط':'موقوف']));
5012:   notify('تم تصدير '+rows.length.toLocaleString('ar-EG')+' صنفاً من التكليف المحدد.');
5013:  }catch(error){fail('تعذر تصدير أصناف التكليف',error);}finally{button.disabled=false;}
5014: }
5015: async function loadCatalog(){
5016:  if(!state.user)return;
5017:  const requestToken=state.catalogRequestToken=(state.catalogRequestToken||0)+1;
5018:  const filters=currentCatalogFilters(),sort=filters.sort,table=$('itemsTable');
5019:  table?.setAttribute('aria-busy','true');
5020:  try{
5021:   let q=db.from('count_catalog_products').select('id,canonical_sku,barcode,name,category,base_unit,units,is_active,image_storage_path',{count:'exact'}).order(sort,{ascending:state.catalogSortAsc}).order('id',{ascending:true});
5022:   const filtered=await applyUnifiedCatalogFilters(q,filters,state.catalogClientId);
5023:   const size=50,page=Math.max(1,Number(state.catalogPage)||1);q=filtered.query.range((page-1)*size,page*size-1);
5024:   const x=await q;if(x.error)throw x.error;if(requestToken!==state.catalogRequestToken)return;
5025:   state.catalogProducts=x.data||[];state.catalogTotal=Number(x.count||0);
5026:   const scopedClient=state.catalogClientId,productIds=state.catalogProducts.map(p=>p.id);
5027:   state.catalogClientRows=[];
5028:   state.catalogLinkRows=[];
5029:   if(productIds.length){const links=await db.from('count_client_products').select('catalog_product_id,client_id').in('catalog_product_id',productIds);if(links.error)throw links.error;state.catalogLinkRows=links.data||[];}
5030:   if(scopedClient&&productIds.length){
5031:    const local=await db.from('count_client_products').select('id,client_id,catalog_product_id,client_sku,client_barcode,name_override,category_override,base_unit_override,units_override,image_storage_path_override,is_active').eq('client_id',scopedClient).in('catalog_product_id',productIds);
5032:    if(local.error)throw local.error;state.catalogClientRows=local.data||[];
5033:   }
5034:   await loadCatalogImageUrls(state.catalogProducts,requestToken);if(requestToken!==state.catalogRequestToken)return;
5035:   $('catalogResultCount').textContent=state.catalogTotal.toLocaleString('ar-EG')+' صنفاً في الدليل'+(scopedClient?' · مع بيانات المؤسسة المختارة':'');
5036:   const localByProduct=new Map((state.catalogClientRows||[]).map(r=>[r.catalog_product_id,r]));
5037:   const linksByProduct=new Map();
5038:   for(const link of state.catalogLinkRows||[]){if(!linksByProduct.has(link.catalog_product_id))linksByProduct.set(link.catalog_product_id,[]);linksByProduct.get(link.catalog_product_id).push(link);}
5039:   table.innerHTML=state.catalogProducts.length?'<table class="cf-catalog-table"><thead><tr><th>الصورة</th><th><button type="button" class="table-sort" data-sort-catalog="canonical_sku">اسم الصنف</button></th><th>الباركود</th><th>الوحدة</th><th>التصنيف</th><th>حالة الارتباط</th><th>الحالة</th></tr></thead><tbody>'+state.catalogProducts.map(p=>{
5040:    const units=productUnitRows(Array.isArray(p.units)?p.units:[]),m=localByProduct.get(p.id),name=m?.name_override||p.name,barcode=p.barcode,unit=p.base_unit,category=p.category,unitSummary=units.length?units.length+' وحدات بديلة':'';
5041:    const links=linksByProduct.get(p.id)||[],linkNames=[...new Set(links.map(x=>state.clients.find(c=>c.id===x.client_id)?.name||'مؤسسة'))];
5042:    const linkStatus=linkNames.length===0?'غير مرتبط':linkNames.length===1?'مرتبط بـ '+linkNames[0]:'مرتبط بعدة مؤسسات';
5043:    const canAttach=Boolean(state.project?.id&&state.project.client_id===scopedClient&&m?.id&&state.canManageClientCatalog);
5044:    const attachmentBlocked=(state.sessions||[]).some(item=>['active','paused','review'].includes(item.status));
5045:    const actions=(state.platformOwner?'<button class="soft" type="button" data-edit-catalog="'+esc(p.id)+'">تعديل</button><button class="'+(p.is_active?'danger':'soft')+'" type="button" data-catalog-state="'+esc(p.id)+'">'+(p.is_active?'إيقاف':'تفعيل')+'</button>':'')+
5046:     (state.canManageClientCatalog&&scopedClient?'<button class="soft" type="button" data-edit-client-map="'+esc(p.id)+'">'+(m?'بيانات المؤسسة':'إضافة بيانات المؤسسة')+'</button>':'')+
5047:     (canAttach?'<button class="soft" type="button" data-attach-client-catalog-product="'+esc(m.id)+'" '+(attachmentBlocked?'disabled':'')+'>إضافة للتكليف</button>':'');
5048:    return '<tr tabindex="0" data-open-catalog-item="'+esc(p.id)+'" aria-label="فتح تفاصيل '+esc(name)+'"><td>'+catalogImageMarkup(p)+'</td><td><b>'+esc(name)+'</b></td><td><span dir="ltr">'+esc(barcode||'—')+'</span></td><td>'+esc(unit||'—')+(unitSummary?'<span class="sub">'+esc(unitSummary)+'</span>':'')+'</td><td>'+esc(category||'—')+'</td><td>'+esc(linkStatus)+'</td><td>'+statusPill(p.is_active?'active':'paused')+'<div class="cf-inline-actions">'+actions+'</div></td></tr>';
5049:   }).join('')+'</tbody></table>':'<div class="empty">لا توجد أصناف مطابقة للبحث والمرشحات الحالية.</div>';
5050:   table.querySelectorAll('[data-preview-catalog-image]').forEach(b=>b.onclick=e=>{e.stopPropagation();const p=state.catalogProducts.find(x=>x.id===b.dataset.previewCatalogImage);if(p)openCatalogImage(p);});
5051:   table.querySelectorAll('[data-sort-catalog]').forEach(b=>b.onclick=e=>{e.stopPropagation();const k=b.dataset.sortCatalog;if(state.catalogSort===k)state.catalogSortAsc=!state.catalogSortAsc;else{state.catalogSort=k;state.catalogSortAsc=true;}state.catalogPage=1;loadCatalog().catch(e=>fail('تعذر ترتيب الأصناف',e));});
5052:   table.querySelectorAll('[data-open-catalog-item]').forEach(row=>{const open=()=>{const p=state.catalogProducts.find(x=>x.id===row.dataset.openCatalogItem);if(p)openUnifiedCatalogItem(p).catch(e=>fail('تعذر فتح تفاصيل الصنف',e));};row.addEventListener('click',e=>{if(e.target.closest('button'))return;open();});row.addEventListener('keydown',e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();open();}});});
5053:   table.querySelectorAll('[data-edit-catalog]').forEach(b=>b.onclick=e=>{e.stopPropagation();const p=state.catalogProducts.find(x=>x.id===b.dataset.editCatalog);if(p)openUnifiedCatalogItem(p).catch(err=>fail('تعذر فتح الصنف',err));});
5054:   table.querySelectorAll('[data-edit-client-map]').forEach(b=>b.onclick=e=>{e.stopPropagation();const p=state.catalogProducts.find(x=>x.id===b.dataset.editClientMap);if(p)openUnifiedCatalogItem(p).catch(err=>fail('تعذر فتح بيانات المؤسسة',err));});
5055:   table.querySelectorAll('[data-attach-client-catalog-product]').forEach(b=>b.onclick=e=>{e.stopPropagation();attachClientCatalogProductToProject(b.dataset.attachClientCatalogProduct,b);});
5056:   table.querySelectorAll('[data-catalog-state]').forEach(b=>b.onclick=e=>{e.stopPropagation();toggleCatalogProduct(b.dataset.catalogState);});
5057:   const pages=Math.max(1,Math.ceil(state.catalogTotal/size));$('itemsPagination').innerHTML='<span class="hint">عرض '+(state.catalogTotal?(page-1)*size+1:0)+'–'+Math.min(page*size,state.catalogTotal)+' من '+state.catalogTotal+' · الصفحة '+page+' / '+pages+'</span><div class="actions"><button id="catalogPrev" class="soft" type="button" '+(page<=1?'disabled':'')+'>السابق</button><button id="catalogNext" class="soft" type="button" '+(page>=pages?'disabled':'')+'>التالي</button></div>';$('catalogPrev').onclick=()=>{if(state.catalogPage>1){state.catalogPage--;loadCatalog().catch(e=>fail('تعذر تحميل الصفحة',e));}};$('catalogNext').onclick=()=>{if(state.catalogPage<pages){state.catalogPage++;loadCatalog().catch(e=>fail('تعذر تحميل الصفحة',e));}};
5058:  }catch(error){
5059:   if(requestToken===state.catalogRequestToken){
5060:    if(table)table.innerHTML='<div class="empty" role="alert">تعذر تحميل دليل الأصناف الآن. بقي تسجيل الدخول محفوظاً؛ تحقق من الاتصال أو الصلاحية ثم اضغط «تحديث» لإعادة المحاولة.</div>';
5061:    const count=$('catalogResultCount');if(count)count.textContent='تعذر تحديث نتائج الدليل';
5062:    const pagination=$('itemsPagination');if(pagination)pagination.innerHTML='';
5063:   }
5064:   throw error;
5065:  }finally{if(requestToken===state.catalogRequestToken)table?.removeAttribute('aria-busy');}
5066: }
5067: async function toggleCatalogProduct(id){
5068:   if(!state.platformOwner)return notify('تعديل الأصناف متاح لمالك المنصة فقط.',true);
5069:   const p=state.catalogProducts.find(x=>x.id===id);if(!p)return;
5070:   if(p.is_active&&!await confirmAction('سيتم إيقاف الصنف عن الاستخدام في عمليات الجرد الجديدة. ستظل بياناته وروابطه التاريخية محفوظة. هل تريد المتابعة؟',{title:'إيقاف صنف',confirmText:'إيقاف الصنف'}))return;
5071:   const {error}=await db.from('count_catalog_products').update({is_active:!p.is_active,updated_by:state.user.id,updated_at:new Date().toISOString()}).eq('id',id);
5072:   if(error)throw error;
5073:   notify(p.is_active?'تم إيقاف الصنف مع الاحتفاظ بسجله وروابطه.':'تمت إعادة تفعيل الصنف.');
5074:   await loadCatalog();
5075:  }
5076:  function resetGlobalProductForm(){closeItemEditor();}
5077: 
5078:   bindItemEditorEvents();
5079: bindCatalogImportActions();
5080: $('catalogAddProduct').onclick=()=>openItemEditor(null,null);
5081: $('catalogImportOpen').onclick=openItemsImportModal;
5082: $('catalogMode').addEventListener('change',()=>switchCatalogView($('catalogMode').value));
5083: $('catalogResetFilters').onclick=()=>{
5084:  $('catalogSearch').value='';$('catalogCategoryFilter').value='';$('catalogStatusFilter').value='active';state.catalogPage=1;updateCatalogFilterSummary();
5085:  if(state.catalogView==='project')loadProductsPage(1,'').catch(e=>fail('تعذر إعادة ضبط المرشحات',e));else loadCatalog().catch(e=>fail('تعذر إعادة ضبط المرشحات',e));
5086: };
5087: function scheduleCatalogReload(){updateCatalogFilterSummary();clearTimeout(state.catalogSearchTimer);state.catalogSearchTimer=setTimeout(()=>{
5088:  if(state.catalogView==='project')loadProductsPage(1,$('catalogSearch').value).catch(e=>fail('تعذر تحديث نتائج البحث',e));
5089:  else{state.catalogPage=1;loadCatalog().catch(e=>fail('تعذر تحديث نتائج البحث',e));}
5090: },260);}
5091: $('catalogSearch').oninput=scheduleCatalogReload;$('catalogCategoryFilter').oninput=scheduleCatalogReload;$('catalogStatusFilter').onchange=scheduleCatalogReload;
5092: $('catalogRefresh').onclick=()=>{if(state.catalogView==='project')loadProductsPage(1,$('catalogSearch').value).catch(e=>fail('تعذر التحديث',e));else loadCatalog().catch(e=>fail('تعذر التحديث',e));};
5093: $('catalogClientScope').addEventListener('change',async()=>{
5094:  if(state.catalogView==='project'){syncCatalogScopeControls();return;}
5095:  if(state.clientCatalogImport?.busy){$('catalogClientScope').value=state.catalogClientId||'';updateCatalogFilterSummary();return notify('لا يمكن تغيير النطاق أثناء الاستيراد.',true);}
5096:  if(state.clientCatalogImport?.file)resetClientCatalogImport();
5097:  state.catalogClientId=$('catalogClientScope').value||null;updateCatalogFilterSummary();updateCatalogImportActions();
5098:  try{await refreshClientCatalogPermission();state.catalogPage=1;await loadCatalog();}
5099:  catch(e){fail('تعذر تغيير نطاق الأصناف',e);}
5100: });
5101: $('projectClient').addEventListener('change',async()=>{if(state.platformOwner){state.clientId=$('projectClient').value||null;state.catalogClientId=state.clientId;if($('catalogClientScope'))$('catalogClientScope').value=state.catalogClientId||'';syncCatalogScopeControls();try{await loadRoleCatalog();await refreshClientCatalogPermission();if(state.catalogView==='global')await loadCatalog();}catch(e){fail('تعذر تحميل العميل المحدد',e);}}});
5102:  $('sideToggle').onclick=()=>{const layout=document.querySelector('.layout'),v=layout.classList.toggle('cf-sidebar-collapsed');$('sideToggle').textContent=v?'توسيع القائمة ▸':'طي القائمة الجانبية ◂';$('sideToggle').setAttribute('aria-expanded',String(!v));};
5103: 
5104:  async function bootstrap(){
5105:   const {data:{user},error}=await db.auth.getUser();if(error)throw error;state.user=user||null;if(!state.user){showLogin();return;}
5106:   state.platformOwner=await isPlatformOwner();
5107:   if(state.platformOwner){state.canManageRoles=true;state.clientId=null;state.clientRole='platform_owner';showApp();await loadClients();state.roleClientId=null;state.catalogClientId=state.clientId||state.clients[0]?.id||null;if($('catalogClientScope'))$('catalogClientScope').value=state.catalogClientId||'';await loadProjects();syncCatalogScopeControls();await loadRoleCatalog();await refreshClientCatalogPermission();await loadCatalog().catch(error=>fail('تعذر تحميل دليل الأصناف الموحد',error));return;}
5108:   const {data:members,error:memberError}=await db.from('count_client_members').select('id,client_id,role_id,display_name,username,status,count_roles(role_key,scope)').eq('user_id',state.user.id).eq('status','active').limit(10);
5109:   if(memberError)throw memberError;const membership=(members||[]).find(x=>x.count_roles?.scope==='client');
5110:   if(!membership){const {data:projectMemberships,error:projectMembershipError}=await db.rpc('count_my_project_admin_memberships');if(projectMembershipError)throw projectMembershipError;if(!projectMemberships?.length){await db.auth.signOut({scope:'local'});state.user=null;showLogin('لا توجد عضوية نشطة تسمح بدخول النظام الأم.');return;}
5111:    state.projectRoleMode='project';state.projectAdminMemberships=projectMemberships;state.projectModeAccess=new Map(projectMemberships.map(m=>[m.project_id,{operationRead:m.operation_read===true,operationManage:m.operation_manage===true,teamRead:m.team_read===true,teamManage:m.team_manage===true,locationRead:m.location_read===true,locationManage:m.location_manage===true,controlRead:m.control_read===true}]));
5112:    state.clientId=projectMemberships[0].client_id||null;state.clientRole='project_member';state.catalogClientId=state.clientId;const appCodes=['app.supervisor.access','app.counter.access','app.monitoring.access'];const appChecks=await Promise.all(appCodes.map(code=>db.rpc('count_my_project_app_memberships',{p_permission_code:code})));
5113:    state.allowedApplicationCodes=new Set(['app.admin.access']);appChecks.forEach((r,i)=>{if(!r.error&&(r.data||[]).length)state.allowedApplicationCodes.add(appCodes[i]);});
5114:    showApp();await loadProjects();await loadRoleCatalog();applyProjectRoleNavigation();applyPermissionVisibility();return;}
5115:   state.clientId=membership.client_id;state.clientRole=membership.count_roles?.role_key||'client_admin';state.catalogClientId=state.clientId;state.roleClientId=state.clientId;
5116:   const {data:canRead,error:permError}=await db.rpc('count_has_client_permission',{p_client_id:state.clientId,p_permission_code:'client.read'});if(permError||canRead!==true){await db.auth.signOut({scope:'local'});state.user=null;showLogin('الدور الحالي لا يملك صلاحية الدخول إلى مساحة العميل.');return;}
5117:   const {data:canManageRoles,error:roleManageError}=await db.rpc('count_has_client_permission',{p_client_id:state.clientId,p_permission_code:'role.manage'});if(roleManageError)throw roleManageError;state.canManageRoles=canManageRoles===true;
5118:   showApp();await loadClients();await loadProjects();syncCatalogScopeControls();await loadRoleCatalog();await refreshClientCatalogPermission();await loadCatalog().catch(error=>fail('تعذر تحميل دليل الأصناف الموحد',error));
5119:  }
5120: 
5121:  $('projectForm').addEventListener('submit',async e=>{e.preventDefault();const f=e.currentTarget;setBusy(f,true);try{
5122:   const clientId=state.platformOwner?$('projectClient').value:state.clientId;if(!clientId)throw new Error('اختر العميل أولاً.');const toIso=id=>$(id).value?new Date($(id).value).toISOString():null;
5123:   const payload={p_client_id:clientId,p_project_name:$('projectName').value.trim(),p_project_code:$('projectCode').value.trim().toUpperCase(),p_operation_name:$('operationName').value.trim(),p_operation_code:$('operationCode').value.trim().toUpperCase()||null,p_branch_name:$('branchName').value.trim(),p_branch_code:$('branchCode').value.trim().toUpperCase(),p_planned_start_at:toIso('operationStart'),p_planned_end_at:toIso('operationEnd'),p_timezone:$('operationTimezone').value,p_priority:Number($('operationPriority').value),p_counting_mode:$('operationMode').value,p_show_expected_quantity:$('showExpectedQuantity').checked,p_capture_images:$('captureImages').checked,p_require_images:$('requireImages').checked,p_allow_unknown_products:$('allowUnknownProducts').checked,p_instructions:$('operationInstructions').value.trim()||null};
5124:   payload.p_operation_type=$('operationType').value;
5125:   const {data,error}=await db.rpc('count_create_operation_with_teams',{...payload,p_operation_type:payload.p_operation_type,p_team_ids:[]});if(error)throw error;const projectId=data.project_id,sessionId=data.session_id;
5126:   notify('تم إنشاء المشروع والعملية والفرع في معاملة واحدة.');f.reset();$('captureImages').checked=true;$('operationMode').value='mixed';$('operationTimezone').value='Africa/Cairo';$('operationPriority').value='3';$('operationType').value='full_inventory';
5127:   state.project=null;state.selectedSession=null;await loadProjects();state.project=state.projects.find(p=>p.id===projectId)||state.project;$('projectPicker').value=state.project?.id||'';await loadProjectData();await loadGlobalOperations();await selectOperation(sessionId);
5128:  }catch(err){fail('تعذر إنشاء المشروع والعملية',err);}finally{setBusy(f,false);}});
5129:  $('projectPicker').addEventListener('change',async()=>{resetProductForm();resetProductImport();$('productImportDetails').innerHTML='';state.project=state.projects.find(p=>p.id===$('projectPicker').value)||null;if(state.platformOwner){const previousRoleClientId=state.roleClientId;state.roleClientId=state.project?.client_id||null;if(previousRoleClientId!==state.roleClientId)resetCustomRole();if(state.project?.client_id){state.catalogClientId=state.project.client_id;if($('catalogClientScope'))$('catalogClientScope').value=state.catalogClientId;}}syncCatalogScopeControls();try{await loadProjectData();await loadRoleCatalog();applyPermissionVisibility();}catch(e){fail('تعذر تحميل المشروع',e);}});
5130:  $('roleClientScope')?.addEventListener('change',async()=>{const nextClientId=$('roleClientScope').value||null;if(nextClientId!==state.roleClientId)resetCustomRole();state.roleClientId=nextClientId;try{await loadRoleCatalog();}catch(e){fail('تعذر تحميل أدوار العميل المحدد',e);}});
5131:  $('roleCreateOpen').addEventListener('click',openRoleManagementDialog);
5132:  $('rolePermissionSearch').addEventListener('input',()=>renderRolePermissions([...(state.roleEditorPermissions||[])]));
5133:  $('rolePermissionOptions').addEventListener('change',event=>{
5134:   const input=event.target.closest('input[data-role-permission]');
5135:   if(!input)return;
5136:   const next=new Set(state.roleEditorPermissions||[]);
5137:   if(input.checked)next.add(input.value);else next.delete(input.value);
5138:   state.roleEditorPermissions=next;
5139:   renderRolePermissions([...next]);
5140:   const active=[...$('rolePermissionOptions').querySelectorAll('input[data-role-permission]')].find(item=>item.value===input.value);
5141:   if(active)active.focus();
5142:  });
5143:  $('closeRoleManagementModal').addEventListener('click',()=>{closeWorkspaceDialog('roleManagementPanel');resetCustomRole();});
5144:  $('memberCreateOpen').addEventListener('click',()=>openMemberCreateDialog().catch(error=>fail('تعذر فتح نموذج المستخدم الجديد',error)));
5145:  $('memberCreateProject').addEventListener('change',()=>loadMemberCreateAssignableRoles().catch(error=>fail('تعذر تحميل الأدوار العامة',error)));
5146:  $('memberRole').addEventListener('change',syncMemberCreateSubmit);
5147:  ['memberName','memberEmail','memberPassword'].forEach(id=>$(id).addEventListener('input',syncMemberCreateSubmit));
5148:  $('closeMemberCreateModal').addEventListener('click',()=>closeWorkspaceDialog('memberCreateModal'));
5149:  ['roleManagementPanel','memberCreateModal'].forEach(id=>$(id).addEventListener('mousedown',event=>{if(event.target===event.currentTarget){closeWorkspaceDialog(id);if(id==='roleManagementPanel')resetCustomRole();}}));
5150:  $('productImportFile').addEventListener('change',()=>{state.productImportRows=[];state.productImportRowCount=0;state.productImportHeaders=[];state.productImportMapping={};state.productImportMappingId=null;$('productImportPreview').textContent='';$('productImportResult').textContent='';$('productImportMapping').classList.add('hidden');$('productImportCommitBtn').disabled=true;});
5151:  $('productImportPreviewBtn').onclick=previewProductImport;$('productImportCommitBtn').onclick=commitProductImport;$('productImportResetBtn').onclick=resetProductImport;
5152:  $('roleSearch')?.addEventListener('input',renderRoles);
5153:  $('customRoleSearch').addEventListener('input',renderCustomRoles);
5154:  $('memberSearch').addEventListener('input',renderMembers);
5155:  $('memberProjectFilter').addEventListener('change',renderMembers);
5156:  $('memberStatusFilter').addEventListener('change',renderMembers);
5157: 
5158:  function closeMemberPasswordDialog(){
5159:   state.passwordResetMemberId=null;accountPasswordUserId=null;$('memberPasswordForm').reset();$('memberPasswordStatus').textContent='';$('memberPasswordModal').classList.add('hidden');
5160:  }
5161:  function openMemberPasswordDialog(memberId){
5162:   const member=(state.allMembers||[]).find(x=>x.id===memberId);
5163:   if(!member)return notify('المستخدم غير موجود في قائمة التكليفات.',true);
5164:   if(member.user_id===state.user?.id)return notify('لا يمكن تغيير كلمة مرور الحساب الحالي من هذه الشاشة.',true);
5165:   state.passwordResetMemberId=member.id;$('memberPasswordForm').reset();
5166:   $('memberPasswordTarget').textContent='المستخدم: '+member.display_name+' · '+member.username+' · '+roleName(member.role);
5167:   $('memberPasswordStatus').textContent='سيتم تسجيل عملية تغيير كلمة المرور في سجل تدقيق التكليف.';
5168:   $('memberPasswordModal').classList.remove('hidden');$('memberNewPassword').focus();
5169:  }
5170:  $('closeMemberPasswordModal').onclick=closeMemberPasswordDialog;
5171:  $('cancelMemberPasswordModal').onclick=closeMemberPasswordDialog;
5172:  $('memberPasswordModal').addEventListener('click',e=>{if(e.target===$('memberPasswordModal'))closeMemberPasswordDialog();});
5173:  $('memberPasswordForm').addEventListener('submit',async e=>{
5174:   e.preventDefault();
5175:   const password=$('memberNewPassword').value,confirmation=$('memberNewPasswordConfirm').value;
5176:   if(password.length<10)return notify('كلمة المرور يجب ألا تقل عن 10 أحرف.',true);
5177:   if(password!==confirmation)return notify('تأكيد كلمة المرور غير مطابق.',true);
5178:   const button=$('saveMemberPassword');button.disabled=true;$('memberPasswordStatus').textContent='جار تحديث كلمة المرور وتسجيل العملية…';
5179:   try{
5180:    let body;
5181:    if(accountPasswordUserId)body={action:'reset_password',member_type:'account',user_id:accountPasswordUserId,member_id:accountPasswordUserId,new_password:password};
5182:    else{
5183:     const member=(state.allMembers||[]).find(x=>x.id===state.passwordResetMemberId);
5184:     if(!member)return closeMemberPasswordDialog();
5185:     body={action:'reset_password',project_id:member.project_id,member_id:member.id,new_password:password};
5186:    }
5187:    const {data,error}=await db.functions.invoke('counting-provision-member',{body});
5188:    if(error)throw error;if(!data?.ok)throw new Error(data?.message||data?.error||'تعذر تحديث كلمة المرور.');
5189:    closeMemberPasswordDialog();
5190:    if(data.audit_warning){notify('تم تغيير كلمة المرور، لكن تعذر تأكيد تسجيل حدث التدقيق. راجع سجل الأحداث.',true);}
5191:    else{notify('تم تغيير كلمة المرور بنجاح وتسجيل الحدث.');}
5192:   }catch(error){console.warn('Member password reset failed',error);$('memberPasswordStatus').textContent='تعذر تغيير كلمة المرور. تحقق من الاتصال والصلاحية ثم أعد المحاولة.';}
5193:   finally{button.disabled=false;}
5194:  });
5195:  function resolveClientWorkspace(clientId){
5196:   const client=state.clients.find(c=>c.id===clientId);
5197:   const workspaces=state.projects.filter(p=>p.client_id===clientId);
5198:   if(workspaces.length===1)return workspaces[0];
5199:   if(!client||!workspaces.length)return null;
5200:   const canonical=('CF-CLIENT-'+String(client.code||'CLIENT').replace(/[^A-Za-z0-9_-]/g,'').toUpperCase()).slice(0,40);
5201:   return workspaces.find(p=>p.code===canonical)||null;
5202:  }
5203:  function clientHasAmbiguousWorkspaces(clientId){
5204:   const client=state.clients.find(c=>c.id===clientId);
5205:   const workspaces=state.projects.filter(p=>p.client_id===clientId);
5206:   if(workspaces.length<=1)return false;
5207:   const canonical=('CF-CLIENT-'+String(client?.code||'CLIENT').replace(/[^A-Za-z0-9_-]/g,'').toUpperCase()).slice(0,40);
5208:   return !workspaces.some(p=>p.code===canonical);
5209:  }
5210:  function renderTaskLocationOptions(){
5211:   const branchInput=$('taskBranchLocation'),siteSelect=$('taskSiteLocation'),hint=$('taskSiteHint');
5212:   if(!branchInput||!siteSelect||!hint)return;
5213:   const locations=state.locations||[],branches=locations.filter(x=>x.location_type==='branch');
5214:   const previous=branchInput.value,selectedSite=siteSelect.value;
5215:   branchInput.innerHTML='<option value="">اختر الفرع</option>'+branches.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.name)+(x.code?' · '+esc(x.code):'')+'</option>').join('');
5216:   if(branches.some(x=>x.id===previous))branchInput.value=previous;
5217:   const branch=branches.find(x=>x.id===branchInput.value);
5218:   siteSelect.innerHTML='<option value="">كامل الفرع</option>';
5219:   if(!branch){siteSelect.disabled=true;hint.textContent=branches.length?'اختر الفرع أولاً.':'لا توجد فروع مسجلة لهذا العميل؛ أضف فرعاً من تبويب العملاء.';return;}
5220:   const children=locations.filter(x=>x.parent_id===branch.id&&['site','store','warehouse'].includes(x.location_type));
5221:   siteSelect.innerHTML='<option value="">كامل الفرع</option>'+children.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.name)+' · '+esc(locationTypeName(x.location_type))+(x.code?' · '+esc(x.code):'')+'</option>').join('');
5222:   siteSelect.disabled=!children.length;if(children.some(x=>x.id===selectedSite))siteSelect.value=selectedSite;
5223:   hint.textContent=children.length?'يمكن تحديد موقع داخل الفرع أو تنفيذ الجرد على مستوى الفرع بالكامل.':'لا توجد مواقع فرعية لهذا الفرع؛ سيشمل التكليف الفرع بالكامل.';
5224:  }
5225:  function renderOperationCreateOptions(){
5226:   const clientId=$('taskClient')?.value||state.clientId;
5227:   const workspace=resolveClientWorkspace(clientId);
5228:   if(workspace){state.project=workspace;$('projectPicker').value=workspace.id;}
5229:   renderTaskLocationOptions();
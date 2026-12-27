# Catalog scope, filters, attach-to-project and editor opening
> Verbatim source excerpts from main; no app source edits.
### countflow-admin.html:4107-4303

```javascript
function updateCatalogFilterSummary(){
 const summary=$('catalogFilterSummary');if(!summary)return;
 const view=state.catalogView==='project'?'أصناف التكليف الحالي':'كل الأصناف';
 const client=$('catalogClientScope');
 const clientName=client?.selectedOptions?.[0]?.textContent?.trim()||'غير محددة';
 const statusLabels={active:'النشطة',inactive:'الموقوفة',all:'كل الحالات'};
 const status=statusLabels[$('catalogStatusFilter')?.value||'active']||'النشطة';
 const category=String($('catalogCategoryFilter')?.value||'').trim();
 const term=String($('catalogSearch')?.value||'').trim();
 const parts=[view];
 if(state.catalogView==='global')parts.push('بيانات المؤسسة: '+clientName);
 else if(state.project?.client_id)parts.push('المؤسسة المرتبطة: '+clientName);
 parts.push('الحالة: '+status);
 if(category)parts.push('التصنيف: '+category);
 if(term)parts.push('بحث: '+term.slice(0,28)+(term.length>28?'…':''));
 summary.textContent=parts.join(' · ');
}
function syncCatalogScopeControls(){
 const select=$('catalogClientScope');if(!select)return;
 const projectMode=state.catalogView==='project';
 if(projectMode){
  const projectClient=state.project?.client_id||'';
  select.value=projectClient;
  state.catalogClientId=projectClient||null;
 }else if(state.catalogClientId!==undefined){
  select.value=state.catalogClientId||'';
 }
 select.disabled=projectMode;
 // The client-scope selector remains fully functional; helper prose is intentionally not rendered.
 updateCatalogFilterSummary();
}
function switchCatalogView(view){
  const allowed=['global','project'];state.catalogView=allowed.includes(view)?view:'global';
  syncCatalogScopeControls();
  $('catalogGlobalView').classList.toggle('hidden',state.catalogView!=='global');
  $('projectProductsView').classList.toggle('hidden',state.catalogView!=='project');
  $('itemsListWorkspace').classList.remove('hidden');
  $('projectProductScopeNotice').classList.toggle('hidden',!!state.project);
  $('projectProductsContent').classList.toggle('hidden',!state.project);
  $('catalogProductEditor').classList.add('hidden');
  if($('catalogMode'))$('catalogMode').value=state.catalogView;
  if(state.catalogView==='project'){
   renderProductImportSessions();
   if(state.project)loadProductsPage(1,$('catalogSearch')?.value.trim()||'').catch(e=>fail('تعذر تحميل أصناف ملف التكليف',e));
  }else{
   refreshClientCatalogPermission().then(()=>loadCatalog()).catch(e=>fail('تعذر تحميل دليل الأصناف الموحد',e));
  }
 }
 async function attachClientCatalogProductToProject(clientProductId,button=null){
 const project=state.project,clientId=state.catalogClientId;
 if(!project?.id||!project.client_id)return notify('ملف التكليف الحالي غير مرتبط بمؤسسة؛ لا يمكن ربط أصناف دليل المؤسسة به.',true);
 if(clientId!==project.client_id)return notify('اختر نفس المؤسسة المرتبطة بملف التكليف قبل الإضافة.',true);
 if(!state.platformOwner&&!state.canManageClientCatalog)return notify('لا تملك صلاحية إدارة دليل المؤسسة.',true);
 if((state.sessions||[]).some(item=>['active','paused','review'].includes(item.status)))return notify('قائمة الأصناف مقفلة أثناء جلسة جرد نشطة أو متوقفة أو قيد المراجعة. أتمم الجلسة أولاً.',true);
 const mapping=(state.catalogClientRows||[]).find(item=>item.id===clientProductId&&item.is_active);
 if(!mapping)return notify('مواءمة المؤسسة غير نشطة أو لم تعد متاحة. حدّث الدليل ثم أعد المحاولة.',true);
 const product=(state.catalogProducts||[]).find(item=>item.id===mapping.catalog_product_id);
 if(!product||!product.is_active)return notify('الصنف غير نشط أو لم يعد متاحاً.',true);
 const projectId=project.id;
 if(button)button.disabled=true;
 try{
  const {data,error}=await db.rpc('count_attach_catalog_product',{
   p_project_id:projectId,p_client_product_id:clientProductId,p_expected_qty:null
  });
  if(error)throw error;
  if(state.project?.id!==projectId)return;
  await loadProductsPage(1,state.productQuery||'');

  notify(data?.already_linked
   ?'هذا الصنف مرتبط بالفعل بملف التكليف؛ لم يُنشأ سجل مكرر.'
   :'تم إضافة الصنف ونسخ وحدته الأساسية ووحداته البديلة وباركوداتها إلى أصناف التكليف. لم يُنشأ رصيد مرجعي أو حركة جرد.');
 }catch(error){
  fail('تعذر ربط صنف المؤسسة بملف التكليف',error);
 }finally{if(button)button.disabled=false;}
}
function updateCatalogImportActions(){
 const client=state.catalogClientId?state.clients.find(item=>item.id===state.catalogClientId&&item.status==='active'):null;
 const target=$('clientCatalogImportTarget');if(target)target.textContent=client?'وجهة الاستيراد: '+client.name+' · مطابقة أو إنشاء وربط تلقائي.':'وجهة الاستيراد: غير مرتبط بمؤسسة.';
}
function bindCatalogImportActions(){
 $('clientCatalogImportPreview').onclick=previewClientCatalogImport;$('clientCatalogImportCommit').onclick=commitClientCatalogImport;$('clientCatalogImportReset').onclick=resetClientCatalogImport;
}
function openItemsImportModal(){
 const modal=$('itemsImportModal');
 if(state.catalogView==='project'){
  if(!state.project)return notify('اختر ملف التكليف أولاً.',true);
  $('clientCatalogImportContext').classList.add('hidden');$('projectProductImportContext').classList.remove('hidden');
  $('itemsImportContext').textContent='الوجهة: التكليف الحالي؛ الكمية المرجعية والموقع والجلسة تبقى في مسار الاستيراد التشغيلي.';
  modal.classList.remove('hidden');$('projectProductImportTools').open=true;$('productImportFile').focus();return;
 }
 if(!state.platformOwner)return notify('استيراد الأصناف متاح لمالك المنصة فقط.',true);
 const client=state.catalogClientId?state.clients.find(item=>item.id===state.catalogClientId&&item.status==='active'):null;
 if(state.catalogClientId&&!client)return notify('المؤسسة المحددة غير نشطة. غيّر النطاق إلى غير مرتبط أو اختر مؤسسة نشطة.',true);
 if(client&&!state.canManageClientCatalog)return notify('لا تملك صلاحية إدارة أصناف المؤسسة.',true);
 $('projectProductImportContext').classList.add('hidden');$('clientCatalogImportContext').classList.remove('hidden');
 $('clientCatalogImportTarget').textContent=client?'وجهة الاستيراد: '+client.name+'.':'وجهة الاستيراد: غير مرتبط بمؤسسة.';
 $('itemsImportContext').textContent=client?'الوجهة: '+client.name+'؛ تتم مطابقة الصنف أو إنشاؤه ثم ربطه.':'الوجهة: غير مرتبط؛ تتم مطابقة الصنف أو إنشاؤه دون مواءمة مؤسسة.';
 modal.classList.remove('hidden');$('clientCatalogImportTools').open=true;$('clientCatalogImportFile').focus();
}
function closeItemsImportModal(){$('itemsImportModal').classList.add('hidden');}
$('catalogImportOpen').onclick=openItemsImportModal;
$('itemsImportClose').onclick=closeItemsImportModal;
$('itemsImportModal').addEventListener('click',event=>{if(event.target===$('itemsImportModal'))closeItemsImportModal();});
function resetItemUnitsEditor(units=[]){
 const host=$('itemUnitsEditor');if(!host)return;
 const rows=productUnitRows(Array.isArray(units)?units:[]).map(u=>({name:String(u?.name||''),factor:String(u?.factor_to_base??u?.conversion_factor??u?.factor??''),barcode:String(u?.barcode||'')}));
 host.innerHTML=(rows.length?rows:[{name:'',factor:'',barcode:''}]).map(u=>'<div class="product-unit-row" data-item-unit-row><div class="field"><label>اسم الوحدة</label><input data-item-unit-name maxlength="40" value="'+esc(u.name)+'"></div><div class="field"><label>معامل التحويل</label><input data-item-unit-factor type="number" min="0.000001" step="0.000001" value="'+esc(u.factor)+'"></div><div class="field"><label>باركود الوحدة (اختياري)</label><input data-item-unit-barcode maxlength="120" value="'+esc(u.barcode)+'"></div><button type="button" class="danger" data-item-unit-remove>إزالة</button></div>').join('');
 host.querySelectorAll('[data-item-unit-remove]').forEach(b=>b.onclick=()=>{b.closest('[data-item-unit-row]')?.remove();if(!host.querySelector('[data-item-unit-row]'))resetItemUnitsEditor([]);});
}
function readItemUnits(baseUnit,primaryBarcode){
 const host=$('itemUnitsEditor'),units=[],names=new Set(),codes=new Set([String(primaryBarcode||'').toLowerCase()]);
 for(const row of host.querySelectorAll('[data-item-unit-row]')){
  const name=row.querySelector('[data-item-unit-name]').value.trim(),raw=row.querySelector('[data-item-unit-factor]').value.trim(),barcode=row.querySelector('[data-item-unit-barcode]').value.trim();
  if(!name&&!raw&&!barcode)continue;
  if(!name||!raw)throw new Error('أكمل اسم الوحدة ومعامل التحويل.');
  const key=normalizeUnitName(name),factor=Number(raw);
  if(key===normalizeUnitName(baseUnit)||names.has(key))throw new Error('الوحدة البديلة مكررة أو تطابق وحدة الأساس.');
  if(!Number.isFinite(factor)||factor<=0||factor>1000000000)throw new Error('معامل التحويل غير صالح.');
  const item={name,factor_to_base:factor};
  if(barcode){const normalized=barcode.toLowerCase();if(codes.has(normalized))throw new Error('لا يمكن تكرار الباركود بين الصنف ووحداته.');item.barcode=barcode;item.barcode_type=cfResolveBarcodeType(barcode,'AUTO');codes.add(normalized);}
  names.add(key);units.push(item);
 }
 return units;
}
function renderItemBaseUnits(current='',method=null){
 const type=method||$('itemCountingMethod')?.value||'count',choices=CF_BASE_UNIT_SUGGESTIONS[type]||CF_BASE_UNIT_SUGGESTIONS.count,select=$('itemBaseUnit');
 if(!select)return;
 const value=String(current||'').trim(),legacy=value&&!choices.includes(value);
 select.innerHTML='<option value="">اختر وحدة الأساس</option>'+choices.map(x=>'<option value="'+esc(x)+'">'+esc(x)+'</option>').join('')+(legacy?'<option value="'+esc(value)+'" data-legacy="true">'+esc(value)+' — وحدة محفوظة سابقاً</option>':'');
 select.value=value||'';
}
function renderItemCategories(current=''){
 const select=$('itemCategory');if(!select)return;
 const values=[...new Set([...(CF_PRODUCT_CATEGORY_SUGGESTIONS||[]),...(state.catalogProducts||[]).map(x=>x?.category).filter(Boolean),current].filter(Boolean))].sort((a,b)=>a.localeCompare(b,'ar'));
 select.innerHTML='<option value="">بدون تصنيف</option>'+values.map(x=>'<option value="'+esc(x)+'">'+esc(x)+'</option>').join('');select.value=current||'';
}
function generateInternalItemBarcode(){const bytes=new Uint8Array(16);crypto.getRandomValues(bytes);return 'CFI-'+Array.from(bytes,x=>x.toString(16).padStart(2,'0')).join('').toUpperCase();}
function setItemBarcodeStatus(){
 const code=String($('itemBarcode')?.value||'').trim(),status=$('itemBarcodeStatus');if(!status)return;
 if(!code){status.dataset.state='empty';status.textContent='';return;}
 try{const type=cfResolveBarcodeType(code,'AUTO');status.dataset.state=type==='INTERNAL'?'internal':'valid';status.textContent=type==='INTERNAL'?'معرّف CountFlow داخلي.':'تم التحقق من صيغة الباركود ورقم التحقق عند الحاجة.';}
 catch(error){status.dataset.state='invalid';status.textContent='الباركود غير صالح: '+String(error?.message||error);}
}
function resetItemImagePreview(){if(state.itemImagePreviewUrl){URL.revokeObjectURL(state.itemImagePreviewUrl);state.itemImagePreviewUrl=null;}$('itemImagePreview').classList.add('hidden');$('itemImagePreviewImg').removeAttribute('src');$('itemImageFile').value='';}
function showItemImagePreview(url,title,note){if(!url)return;$('itemImagePreviewImg').src=url;$('itemImagePreviewTitle').textContent=title||'صورة الصنف';$('itemImagePreviewNote').textContent=note||'ستحفظ الصورة في مساحة CountFlow الخاصة.';$('itemImagePreview').classList.remove('hidden');}
async function resolveItemIdentity(barcode,name,clientId,projectId,projectProductId=null,catalogProductId=null,sku=null,clientSku=null){
 const {data,error}=await db.rpc('count_resolve_item_identity_scoped',{
  p_barcode:barcode||null,p_sku:sku||null,p_client_sku:clientSku||null,
  p_client_id:clientId||null,p_project_id:projectId||null,
  p_project_product_id:projectProductId||null,p_catalog_product_id:catalogProductId||null
 });
 if(error)throw error;return data||{status:'NOT_FOUND',matches:[]};
}
async function showItemIdentityConflict(){
 const message='تعذر تحديد سجل واحد مطابق لهذا الصنف. لم يتم الحفظ لتجنب إنشاء نسخة أو تعديل سجل غير محدد. ارجع إلى قائمة الأصناف وابحث بالباركود أو كود الصنف، ثم افتح السجل الموجود للتعديل. إذا استمر التعارض، اطلب مراجعة مسؤول النظام.';
 if(window.Swal?.fire)await Swal.fire({icon:'warning',title:'تعذر تحديد الصنف',text:message,confirmButtonText:'حسناً'});
 else notify(message,true);
}
async function openItemEditor(product=null,projectProduct=null){
 if(projectProduct&&projectProduct.catalog_product_id&&!product){
  const loaded=await db.from('count_catalog_products').select('id,canonical_sku,barcode,name,category,base_unit,units,is_active,image_storage_path').eq('id',projectProduct.catalog_product_id).maybeSingle();
  if(loaded.error)throw loaded.error;product=loaded.data||null;
 }
 const projectMode=state.catalogView==='project'&&!!state.project?.id,projectId=projectMode?state.project.id:null;
 const requestedClient=projectMode?(state.project?.client_id||null):(state.catalogClientId||null);
 let mapping=null,canEditClient=false;
 if(requestedClient){
  if(state.platformOwner)canEditClient=true;
  else{const perm=await db.rpc('count_has_client_permission',{p_client_id:requestedClient,p_permission_code:'catalog.manage'});if(perm.error)throw perm.error;canEditClient=perm.data===true;}
  if(product){const m=await db.from('count_client_products').select('id,client_id,catalog_product_id,client_sku,client_barcode,name_override,is_active').eq('client_id',requestedClient).eq('catalog_product_id',product.id).maybeSingle();if(m.error)throw m.error;mapping=m.data||null;}
 }
 state.itemEditorContext={clientId:canEditClient?requestedClient:null,projectId,projectProductId:projectProduct?.id||null,canEditClient};
 state.itemMethodTouched=false;state.itemImageCleared=false;state.itemLegacyUnitClass=null;
 $('itemId').value=product?.id||'';$('itemProjectProductId').value=projectProduct?.id||'';
 $('itemSku').value=product?.canonical_sku||projectProduct?.sku||'';
 $('itemName').value=product?.name||projectProduct?.name||'';
 $('itemBarcode').value=product?.barcode||projectProduct?.barcode||'';
 $('itemClientSku').value=mapping?.client_sku||'';$('itemClientBarcode').value=mapping?.client_barcode||'';$('itemClientName').value=mapping?.name_override||'';
 const units=product?.units||projectProduct?.units||[],baseUnit=product?.base_unit||projectProduct?.base_unit||'',meta=readProductUnitMeta(units,baseUnit),stored=meta.unit_class||'count';
 if(!['count','mass','volume'].includes(stored))state.itemLegacyUnitClass=stored;
 $('itemCountingMethod').value=['count','mass','volume'].includes(stored)?stored:'count';
 renderItemBaseUnits(baseUnit,state.itemLegacyUnitClass||$('itemCountingMethod').value);renderItemCategories(product?.category||projectProduct?.category||'');
 resetItemUnitsEditor(units);$('itemImagePath').value=product?.image_storage_path||'';
 $('itemClientFields').classList.toggle('hidden',!state.itemEditorContext.clientId);
 $('itemBarcodeStatus').dataset.state=$('itemBarcode').value?'valid':'empty';$('itemBarcodeStatus').textContent='';
 resetItemImagePreview();
 if(product?.image_storage_path&&String(product.image_storage_path).startsWith('catalog/products/'+product.id+'/')){
  const image=await db.storage.from('counting-product-images').createSignedUrl(product.image_storage_path,3600);
  if(!image.error&&image.data?.signedUrl)showItemImagePreview(image.data.signedUrl,'الصورة الحالية للصنف','صورة محفوظة في مساحة CountFlow الخاصة.');
 }
 $('itemEditorTitle').textContent=product||projectProduct?'تعديل الصنف':'إضافة صنف';
 $('itemsListWorkspace').classList.add('hidden');$('catalogProductEditor').classList.remove('hidden');window.scrollTo({top:0,behavior:'smooth'});
}
function closeItemEditor(){stopItemBarcodeCamera();$('catalogProductEditor').classList.add('hidden');$('itemsListWorkspace').classList.remove('hidden');resetItemImagePreview();}
function resetProductForm(){closeItemEditor();}
async function openUnifiedCatalogItem(product){if(product)await openItemEditor(product,null);}
async function editProduct(id){const p=(state.products||[]).find(x=>x.id===id);if(p)await openItemEditor(null,p);}
```

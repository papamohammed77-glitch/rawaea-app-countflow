# Catalog images, export functions, filters, renderer, loader and bindings
> Verbatim source excerpts from main; no app source edits.
### countflow-admin.html:5300-5515

```javascript
function safeCatalogProductImagePath(product){
 const id=String(product?.id||''),path=String(product?.image_storage_path||'');
 if(!id||!path.startsWith('catalog/products/'+id+'/'))return '';
 const name=path.slice(('catalog/products/'+id+'/').length);
 return /^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$/.test(name)?path:'';
}
async function loadCatalogImageUrls(rows,requestToken){
 const paths=[...new Set((rows||[]).filter(p=>p.is_active).map(safeCatalogProductImagePath).filter(Boolean))];
 state.catalogImageUrls=new Map();
 if(!paths.length||requestToken!==state.catalogRequestToken)return;
 try{
  const result=await db.storage.from('counting-product-images').createSignedUrls(paths,3600);
  if(result.error)throw result.error;
  if(requestToken!==state.catalogRequestToken)return;
  for(const item of result.data||[])if(item.path&&item.signedUrl)state.catalogImageUrls.set(item.path,item.signedUrl);
 }catch(error){console.warn('Catalogue image preview URLs unavailable',error);}
}
function catalogImageMarkup(product){
 const path=safeCatalogProductImagePath(product),url=path?state.catalogImageUrls.get(path):'';
 if(url)return '<button type="button" class="cf-catalog-image-button" data-preview-catalog-image="'+esc(product.id)+'" aria-label="معاينة صورة '+esc(product.name||'الصنف')+'"><img class="cf-catalog-thumb" src="'+esc(url)+'" alt="" loading="lazy"></button>';
 const hint=product.image_storage_path?(product.is_active?'تعذر تحميل الصورة':'الصورة غير متاحة للصنف الموقوف'):'لا توجد صورة';
 return '<span class="cf-catalog-image-empty" title="'+esc(hint)+'" aria-label="'+esc(hint)+'"><i class="fa-regular fa-image" aria-hidden="true"></i></span>';
}
function openCatalogImage(product){
 const path=safeCatalogProductImagePath(product),url=path?state.catalogImageUrls.get(path):'';
 if(!url)return notify('صورة هذا الصنف غير متاحة للعرض حالياً.',true);
 if(window.Swal?.fire)window.Swal.fire({title:product.name||'صورة الصنف',imageUrl:url,imageAlt:product.name||'صورة الصنف',imageWidth:720,showConfirmButton:false,showCloseButton:true,customClass:{popup:'cf-swal-popup'}});
}
function resetGlobalImagePreview(){
 state.catalogEditorImageToken=(state.catalogEditorImageToken||0)+1;
 if(state.globalImagePreviewObjectUrl){URL.revokeObjectURL(state.globalImagePreviewObjectUrl);state.globalImagePreviewObjectUrl=null;}
 $('globalImagePreview').classList.add('hidden');$('globalImagePreviewImg').removeAttribute('src');$('globalImageFile').value='';
}
function showGlobalImagePreview(url,title,note){
 if(!url)return;
 $('globalImagePreviewImg').src=url;$('globalImagePreviewTitle').textContent=title||'صورة الصنف';$('globalImagePreviewNote').textContent=note||'تُحفظ الصورة داخل مساحة CountFlow الخاصة.';$('globalImagePreview').classList.remove('hidden');
}
async function loadGlobalProductImagePreview(product){
 resetGlobalImagePreview();
 const token=state.catalogEditorImageToken,path=safeCatalogProductImagePath(product);
 if(!path){$('globalImageCurrent').textContent='لا توجد صورة مرتبطة بهذا الصنف.';return;}
 $('globalImageCurrent').textContent='جار تحميل معاينة الصورة المحفوظة…';
 try{
  const result=await db.storage.from('counting-product-images').createSignedUrl(path,3600);
  if(token!==state.catalogEditorImageToken)return;
  if(result.error||!result.data?.signedUrl)throw result.error||new Error('Signed image URL unavailable');
  $('globalImageCurrent').textContent='الصورة الحالية محفوظة في مساحة CountFlow الخاصة.';
  showGlobalImagePreview(result.data.signedUrl,'الصورة الحالية للصنف','رابط عرض مؤقت؛ لا يُحفظ الرابط داخل سجل الصنف.');
 }catch(error){if(token===state.catalogEditorImageToken)$('globalImageCurrent').textContent='تعذر عرض الصورة الحالية؛ سيظل سجل الصنف محفوظاً.';console.warn('Global catalogue image preview failed',error);}
}
function csvCell(value){
 let text=value===null||value===undefined?'':(typeof value==='object'?JSON.stringify(value):String(value));
 if(typeof value==='string'&&/^[=+@-]/.test(text.trimStart()))text="'"+text;
 return '"'+text.replace(/"/g,'""')+'"';
}
function downloadCatalogCsv(filename,headers,rows){
 const content='\uFEFF'+[headers,...rows].map(row=>row.map(csvCell).join(',')).join('\r\n');
 const blob=new Blob([content],{type:'text/csv;charset=utf-8;'});
 const url=URL.createObjectURL(blob),anchor=document.createElement('a');
 anchor.href=url;anchor.download=filename;anchor.style.display='none';document.body.appendChild(anchor);anchor.click();anchor.remove();
 setTimeout(()=>URL.revokeObjectURL(url),1500);
}
function currentCatalogFilters(){
 return {status:$('catalogStatusFilter')?.value||'active',category:$('catalogCategoryFilter')?.value.trim()||'',term:$('catalogSearch')?.value.trim().replace(/[%,()."'\\]/g,' ').replace(/\s+/g,' ').slice(0,90)||'',sort:['name','canonical_sku','barcode','category','base_unit'].includes(state.catalogSort)?state.catalogSort:'name',ascending:!!state.catalogSortAsc};
}
function applyCatalogFilters(query,filters){
 if(filters.status==='active')query=query.eq('is_active',true);else if(filters.status==='inactive')query=query.eq('is_active',false);
 if(filters.category)query=query.ilike('category','%'+filters.category+'%');
 if(filters.term)query=query.or(['name','canonical_sku','barcode'].map(k=>k+'.ilike.%'+filters.term+'%').join(','));
 return query;
}
async function applyUnifiedCatalogFilters(query,filters,clientId){
 query=applyCatalogFilters(query,{...filters,term:''});
 if(!filters.term)return {query};
 const value=filters.term,conditions=['name','canonical_sku','barcode'].map(k=>k+'.ilike.%'+value+'%');
 if(clientId){
  const ids=[];let offset=0,pageSize=500;
  while(true){
   const result=await db.from('count_client_products').select('catalog_product_id').eq('client_id',clientId)
    .or(['client_sku','client_barcode','name_override','category_override'].map(k=>k+'.ilike.%'+value+'%').join(','))
    .order('catalog_product_id',{ascending:true}).range(offset,offset+pageSize-1);
   if(result.error)throw result.error;
   const page=result.data||[];ids.push(...page.map(x=>x.catalog_product_id).filter(Boolean));
   if(page.length<pageSize)break;offset+=pageSize;
   if(ids.length>CF_MAX_ITEM_ROWS)throw new Error('نتائج البحث كثيرة. أضف كلمة أكثر تحديداً ثم أعد المحاولة.');
  }
  const unique=[...new Set(ids)];
  if(unique.length)conditions.push('id.in.('+unique.join(',')+')');
 }
 return {query:query.or(conditions.join(','))};
}
async function exportGlobalCatalogCsv(){
 if(!state.user)return notify('سجّل الدخول أولاً.',true);
 const button=$('catalogExport');button.disabled=true;
 try{
  const f=currentCatalogFilters(),rows=[],clientRows=new Map(),pageSize=500,clientId=state.catalogClientId;let offset=0;
  while(true){
   let q=db.from('count_catalog_products').select('id,canonical_sku,barcode,name,category,base_unit,units,is_active,image_storage_path').order(f.sort,{ascending:f.ascending}).order('id',{ascending:true});
   const filtered=await applyUnifiedCatalogFilters(q,f,clientId);q=filtered.query.range(offset,offset+pageSize-1);
   const result=await q;if(result.error)throw result.error;
   const page=result.data||[];
   if(clientId&&page.length){
    const local=await db.from('count_client_products').select('catalog_product_id,client_sku,client_barcode,name_override,category_override,base_unit_override,units_override,image_storage_path_override,is_active').eq('client_id',clientId).in('catalog_product_id',page.map(p=>p.id));
    if(local.error)throw local.error;
    for(const item of local.data||[])clientRows.set(item.catalog_product_id,item);
   }
   rows.push(...page);if(page.length<pageSize)break;offset+=pageSize;
   if(rows.length>CF_MAX_ITEM_ROWS)throw new Error('نتائج التصدير كثيرة. حدّد نطاقاً أصغر أو استخدم بحثاً أكثر تحديداً.');
  }
  downloadCatalogCsv('CountFlow-unified-catalog-'+new Date().toISOString().slice(0,10)+'.csv',
   ['كود الصنف','الباركود','اسم الصنف','التصنيف','وحدة الأساس','الوحدات البديلة JSON','SKU المؤسسة','باركود المؤسسة','اسم المؤسسة','حالة الصنف','حالة الارتباط','مسار الصورة'],
   rows.map(p=>{const local=clientRows.get(p.id);return [p.canonical_sku,p.barcode,p.name,p.category,p.base_unit,p.units,local?.client_sku,local?.client_barcode,local?.name_override,p.is_active?'نشط':'موقوف',local?(local.is_active?'مرتبط':'موقوف'):'غير مرتبط',p.image_storage_path];}));
  notify('تم تصدير '+rows.length.toLocaleString('ar-EG')+' صنفاً مع حقول المؤسسة المختارة.');
 }catch(error){fail('تعذر تصدير دليل الأصناف الموحد',error);}finally{button.disabled=false;}
}
async function exportProjectCatalogCsv(){
 const project=state.project;if(!project)return notify('اختر ملف تكليف أولاً.',true);
 const button=$('projectCatalogExport');button.disabled=true;
 try{
  const rows=[],pageSize=500;let offset=0;
  while(true){
   const result=await db.from('count_products').select('sku,barcode,name,category,base_unit,units,expected_qty,image_url,is_active').eq('project_id',project.id).order('name',{ascending:true}).order('id',{ascending:true}).range(offset,offset+pageSize-1);
   if(result.error)throw result.error;const page=result.data||[];rows.push(...page);if(page.length<pageSize)break;offset+=pageSize;
   if(rows.length>=200000)throw new Error('ملف التصدير كبير جداً. ضيّق نطاق الأصناف ثم أعد المحاولة.');
  }
  downloadCatalogCsv('CountFlow-project-products-'+String(project.project_code||project.id).replace(/[^A-Za-z0-9_-]/g,'-')+'-'+new Date().toISOString().slice(0,10)+'.csv',
   ['SKU','الباركود','اسم الصنف','التصنيف','وحدة الأساس','الوحدات JSON','الكمية المرجعية','مرجع الصورة','الحالة'],
   rows.map(p=>[p.sku,p.barcode,p.name,p.category,p.base_unit,p.units,p.expected_qty,p.image_url,p.is_active?'نشط':'موقوف']));
  notify('تم تصدير '+rows.length.toLocaleString('ar-EG')+' صنفاً من التكليف المحدد.');
 }catch(error){fail('تعذر تصدير أصناف التكليف',error);}finally{button.disabled=false;}
}
async function loadCatalog(){
 if(!state.user)return;
 const requestToken=state.catalogRequestToken=(state.catalogRequestToken||0)+1;
 const filters=currentCatalogFilters(),sort=filters.sort,table=$('itemsTable');
 table?.setAttribute('aria-busy','true');
 try{
  let q=db.from('count_catalog_products').select('id,canonical_sku,barcode,name,category,base_unit,units,is_active,image_storage_path',{count:'exact'}).order(sort,{ascending:state.catalogSortAsc}).order('id',{ascending:true});
  const filtered=await applyUnifiedCatalogFilters(q,filters,state.catalogClientId);
  const size=50,page=Math.max(1,Number(state.catalogPage)||1);q=filtered.query.range((page-1)*size,page*size-1);
  const x=await q;if(x.error)throw x.error;if(requestToken!==state.catalogRequestToken)return;
  state.catalogProducts=x.data||[];state.catalogTotal=Number(x.count||0);
  const scopedClient=state.catalogClientId,productIds=state.catalogProducts.map(p=>p.id);
  state.catalogClientRows=[];
  state.catalogLinkRows=[];
  if(productIds.length){const links=await db.from('count_client_products').select('catalog_product_id,client_id').in('catalog_product_id',productIds);if(links.error)throw links.error;state.catalogLinkRows=links.data||[];}
  if(scopedClient&&productIds.length){
   const local=await db.from('count_client_products').select('id,client_id,catalog_product_id,client_sku,client_barcode,name_override,category_override,base_unit_override,units_override,image_storage_path_override,is_active').eq('client_id',scopedClient).in('catalog_product_id',productIds);
   if(local.error)throw local.error;state.catalogClientRows=local.data||[];
  }
  await loadCatalogImageUrls(state.catalogProducts,requestToken);if(requestToken!==state.catalogRequestToken)return;
  $('catalogResultCount').textContent=state.catalogTotal.toLocaleString('ar-EG')+' صنفاً في الدليل'+(scopedClient?' · مع بيانات المؤسسة المختارة':'');
  const localByProduct=new Map((state.catalogClientRows||[]).map(r=>[r.catalog_product_id,r]));
  const linksByProduct=new Map();
  for(const link of state.catalogLinkRows||[]){if(!linksByProduct.has(link.catalog_product_id))linksByProduct.set(link.catalog_product_id,[]);linksByProduct.get(link.catalog_product_id).push(link);}
  table.innerHTML=state.catalogProducts.length?'<table class="cf-catalog-table"><thead><tr><th>الصورة</th><th><button type="button" class="table-sort" data-sort-catalog="canonical_sku">اسم الصنف</button></th><th>الباركود</th><th>الوحدة</th><th>التصنيف</th><th>حالة الارتباط</th><th>الحالة</th></tr></thead><tbody>'+state.catalogProducts.map(p=>{
   const units=productUnitRows(Array.isArray(p.units)?p.units:[]),m=localByProduct.get(p.id),name=m?.name_override||p.name,barcode=p.barcode,unit=p.base_unit,category=p.category,unitSummary=units.length?units.length+' وحدات بديلة':'';
   const links=linksByProduct.get(p.id)||[],linkNames=[...new Set(links.map(x=>state.clients.find(c=>c.id===x.client_id)?.name||'مؤسسة'))];
   const linkStatus=linkNames.length===0?'غير مرتبط':linkNames.length===1?'مرتبط بـ '+linkNames[0]:'مرتبط بعدة مؤسسات';
   const canAttach=Boolean(state.project?.id&&state.project.client_id===scopedClient&&m?.id&&state.canManageClientCatalog);
   const attachmentBlocked=(state.sessions||[]).some(item=>['active','paused','review'].includes(item.status));
   const actions=(state.platformOwner?'<button class="soft" type="button" data-edit-catalog="'+esc(p.id)+'">تعديل</button><button class="'+(p.is_active?'danger':'soft')+'" type="button" data-catalog-state="'+esc(p.id)+'">'+(p.is_active?'إيقاف':'تفعيل')+'</button>':'')+
    (state.canManageClientCatalog&&scopedClient?'<button class="soft" type="button" data-edit-client-map="'+esc(p.id)+'">'+(m?'بيانات المؤسسة':'إضافة بيانات المؤسسة')+'</button>':'')+
    (canAttach?'<button class="soft" type="button" data-attach-client-catalog-product="'+esc(m.id)+'" '+(attachmentBlocked?'disabled':'')+'>إضافة للتكليف</button>':'');
   return '<tr tabindex="0" data-open-catalog-item="'+esc(p.id)+'" aria-label="فتح تفاصيل '+esc(name)+'"><td>'+catalogImageMarkup(p)+'</td><td><b>'+esc(name)+'</b></td><td><span dir="ltr">'+esc(barcode||'—')+'</span></td><td>'+esc(unit||'—')+(unitSummary?'<span class="sub">'+esc(unitSummary)+'</span>':'')+'</td><td>'+esc(category||'—')+'</td><td>'+esc(linkStatus)+'</td><td>'+statusPill(p.is_active?'active':'paused')+'<div class="cf-inline-actions">'+actions+'</div></td></tr>';
  }).join('')+'</tbody></table>':'<div class="empty">لا توجد أصناف مطابقة للبحث والمرشحات الحالية.</div>';
  table.querySelectorAll('[data-preview-catalog-image]').forEach(b=>b.onclick=e=>{e.stopPropagation();const p=state.catalogProducts.find(x=>x.id===b.dataset.previewCatalogImage);if(p)openCatalogImage(p);});
  table.querySelectorAll('[data-sort-catalog]').forEach(b=>b.onclick=e=>{e.stopPropagation();const k=b.dataset.sortCatalog;if(state.catalogSort===k)state.catalogSortAsc=!state.catalogSortAsc;else{state.catalogSort=k;state.catalogSortAsc=true;}state.catalogPage=1;loadCatalog().catch(e=>fail('تعذر ترتيب الأصناف',e));});
  table.querySelectorAll('[data-open-catalog-item]').forEach(row=>{const open=()=>{const p=state.catalogProducts.find(x=>x.id===row.dataset.openCatalogItem);if(p)openUnifiedCatalogItem(p).catch(e=>fail('تعذر فتح تفاصيل الصنف',e));};row.addEventListener('click',e=>{if(e.target.closest('button'))return;open();});row.addEventListener('keydown',e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();open();}});});
  table.querySelectorAll('[data-edit-catalog]').forEach(b=>b.onclick=e=>{e.stopPropagation();const p=state.catalogProducts.find(x=>x.id===b.dataset.editCatalog);if(p)openUnifiedCatalogItem(p).catch(err=>fail('تعذر فتح الصنف',err));});
  table.querySelectorAll('[data-edit-client-map]').forEach(b=>b.onclick=e=>{e.stopPropagation();const p=state.catalogProducts.find(x=>x.id===b.dataset.editClientMap);if(p)openUnifiedCatalogItem(p).catch(err=>fail('تعذر فتح بيانات المؤسسة',err));});
  table.querySelectorAll('[data-attach-client-catalog-product]').forEach(b=>b.onclick=e=>{e.stopPropagation();attachClientCatalogProductToProject(b.dataset.attachClientCatalogProduct,b);});
  table.querySelectorAll('[data-catalog-state]').forEach(b=>b.onclick=e=>{e.stopPropagation();toggleCatalogProduct(b.dataset.catalogState);});
  const pages=Math.max(1,Math.ceil(state.catalogTotal/size));$('itemsPagination').innerHTML='<span class="hint">عرض '+(state.catalogTotal?(page-1)*size+1:0)+'–'+Math.min(page*size,state.catalogTotal)+' من '+state.catalogTotal+' · الصفحة '+page+' / '+pages+'</span><div class="actions"><button id="catalogPrev" class="soft" type="button" '+(page<=1?'disabled':'')+'>السابق</button><button id="catalogNext" class="soft" type="button" '+(page>=pages?'disabled':'')+'>التالي</button></div>';$('catalogPrev').onclick=()=>{if(state.catalogPage>1){state.catalogPage--;loadCatalog().catch(e=>fail('تعذر تحميل الصفحة',e));}};$('catalogNext').onclick=()=>{if(state.catalogPage<pages){state.catalogPage++;loadCatalog().catch(e=>fail('تعذر تحميل الصفحة',e));}};
 }catch(error){
  if(requestToken===state.catalogRequestToken){
   if(table)table.innerHTML='<div class="empty" role="alert">تعذر تحميل دليل الأصناف الآن. بقي تسجيل الدخول محفوظاً؛ تحقق من الاتصال أو الصلاحية ثم اضغط «تحديث» لإعادة المحاولة.</div>';
   const count=$('catalogResultCount');if(count)count.textContent='تعذر تحديث نتائج الدليل';
   const pagination=$('itemsPagination');if(pagination)pagination.innerHTML='';
  }
  throw error;
 }finally{if(requestToken===state.catalogRequestToken)table?.removeAttribute('aria-busy');}
}
async function toggleCatalogProduct(id){
  if(!state.platformOwner)return notify('تعديل الأصناف متاح لمالك المنصة فقط.',true);
  const p=state.catalogProducts.find(x=>x.id===id);if(!p)return;
  if(p.is_active&&!await confirmAction('سيتم إيقاف الصنف عن الاستخدام في عمليات الجرد الجديدة. ستظل بياناته وروابطه التاريخية محفوظة. هل تريد المتابعة؟',{title:'إيقاف صنف',confirmText:'إيقاف الصنف'}))return;
  const {error}=await db.from('count_catalog_products').update({is_active:!p.is_active,updated_by:state.user.id,updated_at:new Date().toISOString()}).eq('id',id);
  if(error)throw error;
  notify(p.is_active?'تم إيقاف الصنف مع الاحتفاظ بسجله وروابطه.':'تمت إعادة تفعيل الصنف.');
  await loadCatalog();
 }
 function resetGlobalProductForm(){closeItemEditor();}

  bindItemEditorEvents();
bindCatalogImportActions();
$('catalogAddProduct').onclick=()=>openItemEditor(null,null);
$('catalogImportOpen').onclick=openItemsImportModal;
$('catalogMode').addEventListener('change',()=>switchCatalogView($('catalogMode').value));
$('catalogResetFilters').onclick=()=>{
 $('catalogSearch').value='';$('catalogCategoryFilter').value='';$('catalogStatusFilter').value='active';state.catalogPage=1;updateCatalogFilterSummary();
 if(state.catalogView==='project')loadProductsPage(1,'').catch(e=>fail('تعذر إعادة ضبط المرشحات',e));else loadCatalog().catch(e=>fail('تعذر إعادة ضبط المرشحات',e));
};
function scheduleCatalogReload(){updateCatalogFilterSummary();clearTimeout(state.catalogSearchTimer);state.catalogSearchTimer=setTimeout(()=>{
 if(state.catalogView==='project')loadProductsPage(1,$('catalogSearch').value).catch(e=>fail('تعذر تحديث نتائج البحث',e));
 else{state.catalogPage=1;loadCatalog().catch(e=>fail('تعذر تحديث نتائج البحث',e));}
},260);}
$('catalogSearch').oninput=scheduleCatalogReload;$('catalogCategoryFilter').oninput=scheduleCatalogReload;$('catalogStatusFilter').onchange=scheduleCatalogReload;
$('catalogRefresh').onclick=()=>{if(state.catalogView==='project')loadProductsPage(1,$('catalogSearch').value).catch(e=>fail('تعذر التحديث',e));else loadCatalog().catch(e=>fail('تعذر التحديث',e));};
$('catalogClientScope').addEventListener('change',async()=>{
 if(state.catalogView==='project'){syncCatalogScopeControls();return;}
 if(state.clientCatalogImport?.busy){$('catalogClientScope').value=state.catalogClientId||'';updateCatalogFilterSummary();return notify('لا يمكن تغيير النطاق أثناء الاستيراد.',true);}
 if(state.clientCatalogImport?.file)resetClientCatalogImport();
 state.catalogClientId=$('catalogClientScope').value||null;updateCatalogFilterSummary();updateCatalogImportActions();
 try{await refreshClientCatalogPermission();state.catalogPage=1;await loadCatalog();}
 catch(e){fail('تعذر تغيير نطاق الأصناف',e);}
```

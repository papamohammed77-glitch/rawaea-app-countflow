# Project unit/image helpers and active-status toggle
> Verbatim source excerpts from main; no app source edits.
### countflow-admin.html:4441-4496

```javascript
function appendCatalogUnitRow(id){const el=$(id);if(!el)return;const row=document.createElement('div');row.className='product-unit-row';row.dataset.catalogUnitRow='';row.innerHTML='<div class="field"><label>اسم الوحدة البديلة</label><input data-catalog-unit-name maxlength="40"></div><div class="field"><label>كم تعادل من وحدة الأساس؟</label><input data-catalog-unit-factor type="number" min="0.000001" step="0.000001"></div><div class="field"><label>باركود الوحدة (اختياري)</label><input data-catalog-unit-barcode maxlength="120"></div><button type="button" class="danger" data-catalog-unit-remove>إزالة</button>';el.appendChild(row);row.querySelector('[data-catalog-unit-remove]').onclick=()=>{row.remove();if(!el.querySelector('[data-catalog-unit-row]'))renderCatalogUnitEditor(id,[]);};}
 function refreshClientCatalogPermission(){
 const id=state.catalogClientId,shell=$('clientCatalogEditorShell'),panel=$('clientProductEditorPanel');
 if(!id){state.canManageClientCatalog=false;panel?.classList.add('hidden');shell?.classList.add('hidden');return Promise.resolve(false);}
 const apply=allowed=>{state.canManageClientCatalog=!!allowed;panel?.classList.toggle('hidden',!allowed);if(!allowed)shell?.classList.add('hidden');return state.canManageClientCatalog;};
 if(state.platformOwner)return Promise.resolve(apply(true));
 return db.rpc('count_has_client_permission',{p_client_id:id,p_permission_code:'catalog.manage'}).then(({data,error})=>apply(!error&&data===true));
}
function renderProductUnitEditor(units=[]){
  const container=$('productUnitsEditor');if(!container)return;
  const rows=productUnitRows(units).map(u=>({name:String(u?.name||''),factor_to_base:String(u?.factor_to_base??u?.conversion_factor??u?.factor??''),barcode:String(u?.barcode||''),barcode_type:String(u?.barcode_type||'AUTO')}));
  container.innerHTML=(rows.length?rows:[{name:'',factor_to_base:'',barcode:'',barcode_type:'AUTO'}]).map((u,i)=>'<div class="product-unit-row" data-product-unit-row><div class="field"><label>اسم الوحدة البديلة</label><input data-unit-name value="'+esc(u.name)+'" maxlength="40" placeholder="مثال: كرتونة"></div><div class="field"><label>كم تعادل من الوحدة الأساسية؟</label><input data-unit-factor type="number" min="0.000001" step="0.000001" value="'+esc(u.factor_to_base)+'" placeholder="مثال: 12"></div><div class="field"><label>باركود الوحدة (اختياري)</label><input data-unit-barcode value="'+esc(u.barcode)+'" maxlength="120"></div><button type="button" class="danger" data-remove-product-unit aria-label="إزالة الوحدة">إزالة</button></div>').join('');
  container.querySelectorAll('[data-remove-product-unit]').forEach(button=>button.onclick=()=>{
   button.closest('[data-product-unit-row]')?.remove();
   if(!container.querySelector('[data-product-unit-row]'))renderProductUnitEditor([]);
  });
 }
 function readProductUnits(baseUnit,primaryBarcode=null){
  const rows=[...$('productUnitsEditor').querySelectorAll('[data-product-unit-row]')],units=[],seen=new Set(),codes=new Set(),base=String(baseUnit||'').trim().toLocaleLowerCase();if(primaryBarcode)codes.add(String(primaryBarcode).trim().toLowerCase());
  for(const row of rows){
   const name=row.querySelector('[data-unit-name]').value.trim(),raw=row.querySelector('[data-unit-factor]').value.trim(),barcode=row.querySelector('[data-unit-barcode]')?.value.trim()||'',requested=row.querySelector('[data-unit-barcode-type-legacy]')?.value||'AUTO';
   if(!name&&!raw&&!barcode)continue;
   if(!name||!raw)throw new Error('أكمل اسم الوحدة البديلة ومعامل التحويل معاً.');
   const key=name.toLocaleLowerCase(),factor=Number(raw);
   if(key===base)throw new Error('الوحدة البديلة يجب أن تختلف عن الوحدة الأساسية.');
   if(seen.has(key))throw new Error('لا تكرر اسم الوحدة البديلة في الصنف نفسه.');
   if(!Number.isFinite(factor)||factor<=0||factor>1000000000)throw new Error('معامل التحويل يجب أن يكون رقماً موجباً وصالحاً.');
   const unit={name,factor_to_base:factor};if(barcode){const type=cfResolveBarcodeType(barcode,requested);if(codes.has(barcode.toLowerCase()))throw new Error('لا يمكن تكرار باركود الصنف أو وحداته.');codes.add(barcode.toLowerCase());unit.barcode=barcode;unit.barcode_type=type;}seen.add(key);units.push(unit);
  }
  return units;
 }
 function showProductImagePreview(source,title,note=''){
  const box=$('productImagePreview');if(!box)return;
  if(!source){box.classList.add('hidden');$('productImagePreviewImg').removeAttribute('src');return;}
  $('productImagePreviewImg').src=source;$('productImagePreviewTitle').textContent=title||'صورة الصنف';$('productImagePreviewNote').textContent=note||'تُحفظ الصورة داخل مساحة CountFlow الخاصة بهذا التكليف.';box.classList.remove('hidden');
  $('clearProductImage').hidden=false;
 }
 function resetProductImagePreview(){
  if(state.productImagePreviewObjectUrl){URL.revokeObjectURL(state.productImagePreviewObjectUrl);state.productImagePreviewObjectUrl=null;}
  $('productImageFile').value='';$('imageUrl').value='';$('productImagePreview').classList.add('hidden');$('productImagePreviewImg').removeAttribute('src');$('clearProductImage').hidden=true;
 }
 async function uploadProductImage(file,projectId){
  const extensions={'image/jpeg':'jpg','image/png':'png'};
  const extension=extensions[file?.type];
  if(!file||!extension)throw new Error('اختر صورة JPEG أو PNG؛ هذه الصيغ فقط مدعومة للتضمين في ملف Excel.');
  if(file.size<=0||file.size>MAX_PRODUCT_IMAGE_BYTES)throw new Error('حجم الصورة يجب ألا يتجاوز 1MiB حتى يمكن تضمينها في ملف Excel.');
  const path=projectId+'/products/'+crypto.randomUUID()+'.'+extension;
  const {error}=await db.storage.from('counting-product-images').upload(path,file,{cacheControl:'3600',contentType:file.type,upsert:false});
  if(error){console.warn('Product image upload failed',error);throw new Error('تعذر رفع الصورة. تحقق من اتصالك وصلاحية العضوية ثم أعد المحاولة.');}
  return path;
 }
async function toggleProduct(id){
  const p=state.products.find(x=>x.id===id);if(!p)return;
  const {error}=await db.from('count_products').update({is_active:!p.is_active,updated_at:new Date().toISOString()}).eq('id',id).eq('project_id',state.project.id);
  if(error)return fail('تعذر تحديث حالة الصنف',error);notify(p.is_active?'تم إيقاف الصنف':'تم تفعيل الصنف');await loadProjectData();
 }
```

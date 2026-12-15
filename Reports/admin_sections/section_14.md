# Section 14: Catalog Item Editor, Identity and Image Handling

**Line Range:** Lines 3901 to 4200 (Total: 300 lines)
**Purpose:** Implements catalog item editor behavior, product identity resolution, barcode status, and item-image preview handling.
**Contents:**
- Catalog category and item barcode helpers: `renderItemCategories`, `generateInternalItemBarcode`, and `setItemBarcodeStatus`.
- Item image preview and identity validation: `resetItemImagePreview`, `showItemImagePreview`, `resolveItemIdentity`, and `showItemIdentityConflict`.
- Item editor entry point: `openItemEditor`.

---

## Verbatim Code

```text
3901 | if(!select)return;
3902 | const value=String(current||'').trim(),legacy=value&&!choices.includes(value);
3903 | select.innerHTML='<option value="">اختر وحدة الأساس</option>'+choices.map(x=>'<option value="'+esc(x)+'">'+esc(x)+'</option>').join('')+(legacy?'<option value="'+esc(value)+'" data-legacy="true">'+esc(value)+' — وحدة محفوظة سابقاً</option>':'');
3904 | select.value=value||'';
3905 |}
3906 |function renderItemCategories(current=''){
3907 | const select=$('itemCategory');if(!select)return;
3908 | const values=[...new Set([...(CF_PRODUCT_CATEGORY_SUGGESTIONS||[]),...(state.catalogProducts||[]).map(x=>x?.category).filter(Boolean),current].filter(Boolean))].sort((a,b)=>a.localeCompare(b,'ar'));
3909 | select.innerHTML='<option value="">بدون تصنيف</option>'+values.map(x=>'<option value="'+esc(x)+'">'+esc(x)+'</option>').join('');select.value=current||'';
3910 |}
3911 |function generateInternalItemBarcode(){const bytes=new Uint8Array(16);crypto.getRandomValues(bytes);return 'CFI-'+Array.from(bytes,x=>x.toString(16).padStart(2,'0')).join('').toUpperCase();}
3912 |function setItemBarcodeStatus(){
3913 | const code=String($('itemBarcode')?.value||'').trim(),status=$('itemBarcodeStatus');if(!status)return;
3914 | if(!code){status.dataset.state='empty';status.textContent='';return;}
3915 | try{const type=cfResolveBarcodeType(code,'AUTO');status.dataset.state=type==='INTERNAL'?'internal':'valid';status.textContent=type==='INTERNAL'?'معرّف CountFlow داخلي.':'تم التحقق من صيغة الباركود ورقم التحقق عند الحاجة.';}
3916 | catch(error){status.dataset.state='invalid';status.textContent='الباركود غير صالح: '+String(error?.message||error);}
3917 |}
3918 |function resetItemImagePreview(){if(state.itemImagePreviewUrl){URL.revokeObjectURL(state.itemImagePreviewUrl);state.itemImagePreviewUrl=null;}$('itemImagePreview').classList.add('hidden');$('itemImagePreviewImg').removeAttribute('src');$('itemImageFile').value='';}
3919 |function showItemImagePreview(url,title,note){if(!url)return;$('itemImagePreviewImg').src=url;$('itemImagePreviewTitle').textContent=title||'صورة الصنف';$('itemImagePreviewNote').textContent=note||'ستحفظ الصورة في مساحة CountFlow الخاصة.';$('itemImagePreview').classList.remove('hidden');}
3920 |async function resolveItemIdentity(barcode,name,clientId,projectId,projectProductId=null,catalogProductId=null,sku=null,clientSku=null){
3921 | const {data,error}=await db.rpc('count_resolve_item_identity_scoped',{
3922 |  p_barcode:barcode||null,p_sku:sku||null,p_client_sku:clientSku||null,
3923 |  p_client_id:clientId||null,p_project_id:projectId||null,
3924 |  p_project_product_id:projectProductId||null,p_catalog_product_id:catalogProductId||null
3925 | });
3926 | if(error)throw error;return data||{status:'NOT_FOUND',matches:[]};
3927 |}
3928 |async function showItemIdentityConflict(){
3929 | const message='تعذر تحديد سجل واحد مطابق لهذا الصنف. لم يتم الحفظ لتجنب إنشاء نسخة أو تعديل سجل غير محدد. ارجع إلى قائمة الأصناف وابحث بالباركود أو كود الصنف، ثم افتح السجل الموجود للتعديل. إذا استمر التعارض، اطلب مراجعة مسؤول النظام.';
3930 | if(window.Swal?.fire)await Swal.fire({icon:'warning',title:'تعذر تحديد الصنف',text:message,confirmButtonText:'حسناً'});
3931 | else notify(message,true);
3932 |}
3933 |async function openItemEditor(product=null,projectProduct=null){
3934 | if(projectProduct&&projectProduct.catalog_product_id&&!product){
3935 |  const loaded=await db.from('count_catalog_products').select('id,canonical_sku,barcode,name,category,base_unit,units,is_active,image_storage_path').eq('id',projectProduct.catalog_product_id).maybeSingle();
3936 |  if(loaded.error)throw loaded.error;product=loaded.data||null;
3937 | }
3938 | const projectMode=state.catalogView==='project'&&!!state.project?.id,projectId=projectMode?state.project.id:null;
3939 | const requestedClient=projectMode?(state.project?.client_id||null):(state.catalogClientId||null);
3940 | let mapping=null,canEditClient=false;
3941 | if(requestedClient){
3942 |  if(state.platformOwner)canEditClient=true;
3943 |  else{const perm=await db.rpc('count_has_client_permission',{p_client_id:requestedClient,p_permission_code:'catalog.manage'});if(perm.error)throw perm.error;canEditClient=perm.data===true;}
3944 |  if(product){const m=await db.from('count_client_products').select('id,client_id,catalog_product_id,client_sku,client_barcode,name_override,is_active').eq('client_id',requestedClient).eq('catalog_product_id',product.id).maybeSingle();if(m.error)throw m.error;mapping=m.data||null;}
3945 | }
3946 | state.itemEditorContext={clientId:canEditClient?requestedClient:null,projectId,projectProductId:projectProduct?.id||null,canEditClient};
3947 | state.itemMethodTouched=false;state.itemImageCleared=false;state.itemLegacyUnitClass=null;
3948 | $('itemId').value=product?.id||'';$('itemProjectProductId').value=projectProduct?.id||'';
3949 | $('itemSku').value=product?.canonical_sku||projectProduct?.sku||'';
3950 | $('itemName').value=product?.name||projectProduct?.name||'';
3951 | $('itemBarcode').value=product?.barcode||projectProduct?.barcode||'';
3952 | $('itemClientSku').value=mapping?.client_sku||'';$('itemClientBarcode').value=mapping?.client_barcode||'';$('itemClientName').value=mapping?.name_override||'';
3953 | const units=product?.units||projectProduct?.units||[],baseUnit=product?.base_unit||projectProduct?.base_unit||'',meta=readProductUnitMeta(units,baseUnit),stored=meta.unit_class||'count';
3954 | if(!['count','mass','volume'].includes(stored))state.itemLegacyUnitClass=stored;
3955 | $('itemCountingMethod').value=['count','mass','volume'].includes(stored)?stored:'count';
3956 | renderItemBaseUnits(baseUnit,state.itemLegacyUnitClass||$('itemCountingMethod').value);renderItemCategories(product?.category||projectProduct?.category||'');
3957 | resetItemUnitsEditor(units);$('itemImagePath').value=product?.image_storage_path||'';
3958 | $('itemClientFields').classList.toggle('hidden',!state.itemEditorContext.clientId);
3959 | $('itemBarcodeStatus').dataset.state=$('itemBarcode').value?'valid':'empty';$('itemBarcodeStatus').textContent='';
3960 | resetItemImagePreview();
3961 | if(product?.image_storage_path&&String(product.image_storage_path).startsWith('catalog/products/'+product.id+'/')){
3962 |  const image=await db.storage.from('counting-product-images').createSignedUrl(product.image_storage_path,3600);
3963 |  if(!image.error&&image.data?.signedUrl)showItemImagePreview(image.data.signedUrl,'الصورة الحالية للصنف','صورة محفوظة في مساحة CountFlow الخاصة.');
3964 | }
3965 | $('itemEditorTitle').textContent=product||projectProduct?'تعديل الصنف':'إضافة صنف';
3966 | $('itemsListWorkspace').classList.add('hidden');$('catalogProductEditor').classList.remove('hidden');window.scrollTo({top:0,behavior:'smooth'});
3967 |}
3968 |function closeItemEditor(){stopItemBarcodeCamera();$('catalogProductEditor').classList.add('hidden');$('itemsListWorkspace').classList.remove('hidden');resetItemImagePreview();}
3969 |function resetProductForm(){closeItemEditor();}
3970 |async function openUnifiedCatalogItem(product){if(product)await openItemEditor(product,null);}
3971 |async function editProduct(id){const p=(state.products||[]).find(x=>x.id===id);if(p)await openItemEditor(null,p);}
3972 |async function removeUnusedCatalogImageObject(path,catalogProductId){
3973 | if(!path||!catalogProductId||!String(path).startsWith('catalog/products/'+catalogProductId+'/'))return;
3974 | const [projectRefs,clientRefs]=await Promise.all([
3975 |  db.from('count_products').select('id',{count:'exact',head:true}).eq('image_url',path),
3976 |  db.from('count_client_products').select('id',{count:'exact',head:true}).eq('image_storage_path_override',path)
3977 | ]);
3978 | if(projectRefs.error||clientRefs.error){console.warn('Old catalogue image retained because references could not be verified',projectRefs.error||clientRefs.error);return;}
3979 | if(Number(projectRefs.count||0)>0||Number(clientRefs.count||0)>0)return;
3980 | const removed=await db.storage.from('counting-product-images').remove([path]);
3981 | if(removed.error)console.warn('Old catalogue image cleanup needs review',removed.error);
3982 |}
3983 |async function saveItemFromEditor(event){
3984 | event?.preventDefault();const form=$('itemEditorForm');if(!form)return;setBusy(form,true);
3985 | try{
3986 |  const selected=$('itemCountingMethod').value,method=state.itemLegacyUnitClass&&!state.itemMethodTouched?state.itemLegacyUnitClass:selected;
3987 |  let barcode=String($('itemBarcode').value||'').trim();
3988 |  const name=$('itemName').value.trim(),baseUnit=$('itemBaseUnit').value.trim();
3989 |  const clientId=state.itemEditorContext?.clientId||null,projectId=state.itemEditorContext?.projectId||null;
3990 |  const projectProductId=$('itemProjectProductId').value||null,catalogId=$('itemId').value||null;
3991 |  const sku=$('itemSku').value.trim()||null;
3992 |  const clientSku=clientId?String($('itemClientSku').value||'').trim()||null:null;
3993 |  const clientBarcode=clientId?String($('itemClientBarcode').value||'').trim()||null:null;
3994 |  if(!barcode&&method==='mass'){barcode=generateInternalItemBarcode();$('itemBarcode').value=barcode;}
3995 |  if(!barcode)throw new Error('الباركود مطلوب. اختر طريقة العد «وزن» لتوليد باركود داخلي تلقائياً.');
3996 |  if(!name||!baseUnit)throw new Error('اسم الصنف ووحدة الأساس مطلوبان.');
3997 |
3998 |  const resolution=await resolveItemIdentity(barcode||clientBarcode,name,clientId,projectId,projectProductId,catalogId,sku,clientSku);
3999 |  if(resolution.status==='CONFLICT'){await showItemIdentityConflict();return;}
4000 |  const candidateId=resolution.catalog_product_id||catalogId||crypto.randomUUID();
4001 |  const units=readItemUnits(baseUnit,barcode);
4002 |  const file=$('itemImageFile').files?.[0]||null,currentImagePath=$('itemImagePath').value||null;
4003 |  const clearImage=!!state.itemImageCleared&&!file;
4004 |  if(file&&!state.platformOwner)throw new Error('رفع صورة الدليل العام متاح لمالك المنصة فقط.');
4005 |  if(file&&(!['image/jpeg','image/png'].includes(file.type)||file.size<=0||file.size>1024*1024))
4006 |   throw new Error('اختر صورة JPEG أو PNG بحجم لا يتجاوز 1MB حتى تعمل في التطبيقات وملف Excel النهائي.');
4007 |
4008 |  const payload={
4009 |   item:{id:catalogId,candidate_id:candidateId,canonical_sku:sku,barcode:barcode||null,name,counting_method:method,
4010 |    base_unit:baseUnit,category:$('itemCategory').value||null,units,
4011 |    image_storage_path:(file||clearImage)?null:currentImagePath,
4012 |    clear_image:false,update_master:!!state.platformOwner},
4013 |   client:clientId?{client_id:clientId,client_sku:clientSku,client_barcode:clientBarcode,name_override:$('itemClientName').value.trim()||null}:{},
4014 |   project:projectId?{project_id:projectId,product_id:projectProductId}:{}
4015 |  };
4016 |  const {data,error}=await db.rpc('count_upsert_item_unified',{p_payload:payload});
4017 |  if(error)throw error;
4018 |  if(data?.status==='CONFLICT'){await showItemIdentityConflict();return;}
4019 |  if(data?.status!=='SAVED')throw new Error('استجابة حفظ الصنف غير متوقعة.');
4020 |
4021 |  // Persist catalogue identity before upload; Storage policies require an existing master row.
4022 |  let desiredImagePath=clearImage?null:currentImagePath,imageWarning='';
4023 |  if(state.platformOwner&&(file||clearImage)){
4024 |   let uploadedPath=null;
4025 |   try{
4026 |    if(file){
4027 |     const ext=file.type==='image/png'?'png':'jpg';
4028 |     uploadedPath='catalog/products/'+data.catalog_product_id+'/'+crypto.randomUUID()+'.'+ext;
4029 |     const upload=await db.storage.from('counting-product-images').upload(uploadedPath,file,{
4030 |      cacheControl:'3600',contentType:file.type,upsert:false
4031 |     });
4032 |     if(upload.error)throw upload.error;
4033 |     desiredImagePath=uploadedPath;
4034 |    }
4035 |    const imageUpdate=await db.rpc('count_set_catalog_product_image',{
4036 |     p_catalog_product_id:data.catalog_product_id,p_storage_path:desiredImagePath
4037 |    });
4038 |    if(imageUpdate.error)throw imageUpdate.error;
4039 |    const oldPath=imageUpdate.data?.old_path||null;
4040 |    uploadedPath=null;
4041 |    if(oldPath&&oldPath!==desiredImagePath)await removeUnusedCatalogImageObject(oldPath,data.catalog_product_id);
4042 |    $('itemImagePath').value=desiredImagePath||'';
4043 |   }catch(imageError){
4044 |    if(uploadedPath){
4045 |     const cleanup=await db.storage.from('counting-product-images').remove([uploadedPath]);
4046 |     if(cleanup.error)console.warn('New catalogue image cleanup needs review',cleanup.error);
4047 |    }
4048 |    imageWarning='تم حفظ بيانات الصنف، لكن تعذر حفظ الصورة أو مزامنتها. الصورة السابقة لم تُستبدل؛ أعد رفع الصورة بعد التحقق من الاتصال.';
4049 |    console.warn('Catalogue image update failed after item save',imageError);
4050 |   }
4051 |  }
4052 |  state.itemImageCleared=false;
4053 |  if(imageWarning)notify(imageWarning,true);
4054 |  else notify('تم حفظ الصنف ومزامنة بياناته وصورته مع التكليفات المرتبطة.');
4055 |  closeItemEditor();
4056 |  if(state.catalogView==='project')await loadProjectData();else{state.catalogPage=1;await loadCatalog();}
4057 | }catch(error){
4058 |  fail('تعذر حفظ الصنف',error);
4059 | }finally{setBusy(form,false);}
4060 |}
4061 |function setItemMethod(method){
4062 | state.itemMethodTouched=true;renderItemBaseUnits(method==='mass'?'كجم':method==='volume'?'لتر':'قطعة',method);
4063 | if(method==='mass'&&!String($('itemBarcode').value||'').trim()){$('itemBarcode').value=generateInternalItemBarcode();setItemBarcodeStatus();}
4064 |}
4065 |async function ensureAdminZXingReader(){
4066 | if(typeof window.ZXing?.BrowserMultiFormatReader==='function')return true;
4067 | if(state.itemCameraLoader)return state.itemCameraLoader;
4068 | state.itemCameraLoader=new Promise(resolve=>{const script=document.createElement('script');script.src='https://cdn.jsdelivr.net/npm/@zxing/library@0.23.0/umd/index.min.js';script.crossOrigin='anonymous';script.onload=()=>resolve(typeof window.ZXing?.BrowserMultiFormatReader==='function');script.onerror=()=>resolve(false);document.head.appendChild(script)}).finally(()=>{if(typeof window.ZXing?.BrowserMultiFormatReader!=='function')state.itemCameraLoader=null});
4069 | return state.itemCameraLoader;
4070 |}
4071 |async function startItemBarcodeCamera(){
4072 | const modal=$('itemCameraModal'),video=$('itemCameraVideo'),status=$('itemCameraStatus');
4073 | if(!navigator.mediaDevices?.getUserMedia){notify('الوصول إلى الكاميرا غير متاح على هذا الجهاز.',true);return}
4074 | try{
4075 |  let detector=null;
4076 |  if(typeof window.BarcodeDetector==='function'){try{const allowed=['ean_13','ean_8','upc_a','upc_e','code_128','itf'],supported=typeof BarcodeDetector.getSupportedFormats==='function'?await BarcodeDetector.getSupportedFormats():allowed,formats=allowed.filter(x=>supported.includes(x));if(formats.length)detector=new BarcodeDetector({formats})}catch(error){console.info('Admin native BarcodeDetector unavailable; trying ZXing.',error)}}
4077 |  if(!detector&&!(await ensureAdminZXingReader()))throw new Error('BARCODE_DECODER_UNAVAILABLE');
4078 |  state.itemCameraActive=true;modal.classList.remove('hidden');status.textContent='جارٍ تشغيل الكاميرا…';
4079 |  state.itemCameraStream=await navigator.mediaDevices.getUserMedia({video:{facingMode:{ideal:'environment'}},audio:false});
4080 |  video.srcObject=state.itemCameraStream;await video.play();status.textContent='';
4081 |  if(detector){
4082 |   const scan=async()=>{if(!state.itemCameraActive)return;try{const found=await detector.detect(video);if(found?.length){$('itemBarcode').value=found[0].rawValue||'';setItemBarcodeStatus();stopItemBarcodeCamera();$('itemBarcode').focus();notify('تم التقاط الباركود من الكاميرا.');return}}catch(_){status.textContent='تعذرت قراءة الرمز الحالي.'}if(state.itemCameraActive)state.itemCameraFrame=requestAnimationFrame(scan)};
4083 |   state.itemCameraFrame=requestAnimationFrame(scan);
4084 |  }else{
4085 |   const reader=new window.ZXing.BrowserMultiFormatReader();state.itemCameraReader=reader;
4086 |   Promise.resolve(reader.decodeFromVideoElementContinuously(video,(result,error)=>{if(!state.itemCameraActive||!result)return;const value=typeof result.getText==='function'?result.getText():result.text;if(!value)return;$('itemBarcode').value=String(value);setItemBarcodeStatus();stopItemBarcodeCamera();$('itemBarcode').focus();notify('تم التقاط الباركود من الكاميرا.')})).catch(error=>{if(state.itemCameraActive){console.warn('Admin ZXing scanner failed',error);status.textContent='تعذر قراءة الباركود بالكاميرا.'}});
4087 |  }
4088 | }catch(error){stopItemBarcodeCamera();notify(error?.name==='NotAllowedError'?'إذن الكاميرا غير متاح.':error?.message==='BARCODE_DECODER_UNAVAILABLE'?'تعذر تحميل قارئ الباركود. تحقق من الاتصال ثم أعد المحاولة.':'تعذر تشغيل الكاميرا. تحقق من إذن الكاميرا ومن اتصال HTTPS.',true)}
4089 |}
4090 |function stopItemBarcodeCamera(){
4091 | state.itemCameraActive=false;if(state.itemCameraFrame)cancelAnimationFrame(state.itemCameraFrame);state.itemCameraFrame=null;
4092 | if(state.itemCameraReader){try{state.itemCameraReader.stopContinuousDecode?.();state.itemCameraReader.reset?.()}catch(error){console.warn('Admin ZXing cleanup failed',error)}state.itemCameraReader=null;}
4093 | if(state.itemCameraStream){for(const track of state.itemCameraStream.getTracks())track.stop();state.itemCameraStream=null;}
4094 | const video=$('itemCameraVideo');if(video){video.pause();video.srcObject=null;}$('itemCameraModal')?.classList.add('hidden');
4095 |}
4096 |function bindItemEditorEvents(){
4097 | $('itemEditorClose').onclick=closeItemEditor;$('itemCancelButton').onclick=closeItemEditor;
4098 | $('itemEditorForm').addEventListener('submit',saveItemFromEditor);
4099 | $('itemCountingMethod').addEventListener('change',()=>setItemMethod($('itemCountingMethod').value));
4100 | $('itemBarcode').addEventListener('input',setItemBarcodeStatus);
4101 | $('itemCameraOpen').onclick=startItemBarcodeCamera;$('itemCameraClose').onclick=stopItemBarcodeCamera;
4102 | $('itemCameraModal').addEventListener('click',e=>{if(e.target===$('itemCameraModal'))stopItemBarcodeCamera();});
4103 | document.addEventListener('visibilitychange',()=>{if(document.hidden)stopItemBarcodeCamera();});
4104 | window.addEventListener('pagehide',stopItemBarcodeCamera);
4105 | $('itemAddUnit').onclick=()=>{const host=$('itemUnitsEditor'),row=document.createElement('div');row.className='product-unit-row';row.dataset.itemUnitRow='';row.innerHTML='<div class="field"><label>اسم الوحدة</label><input data-item-unit-name maxlength="40"></div><div class="field"><label>معامل التحويل</label><input data-item-unit-factor type="number" min="0.000001" step="0.000001"></div><div class="field"><label>باركود الوحدة (اختياري)</label><input data-item-unit-barcode maxlength="120"></div><button type="button" class="danger" data-item-unit-remove>إزالة</button>';host.appendChild(row);row.querySelector('[data-item-unit-remove]').onclick=()=>{row.remove();if(!host.querySelector('[data-item-unit-row]'))resetItemUnitsEditor([]);};};
4106 | $('itemImageFile').addEventListener('change',()=>{const file=$('itemImageFile').files?.[0];if(!file)return;if(!['image/jpeg','image/png'].includes(file.type)||file.size<=0||file.size>1024*1024){$('itemImageFile').value='';notify('اختر صورة JPEG أو PNG بحجم لا يتجاوز 1MB.',true);return;}if(state.itemImagePreviewUrl)URL.revokeObjectURL(state.itemImagePreviewUrl);state.itemImagePreviewUrl=URL.createObjectURL(file);state.itemImageCleared=false;showItemImagePreview(state.itemImagePreviewUrl,file.name,'سترفع الصورة بعد حفظ بيانات الصنف ثم تُزامن مع التطبيقات المرتبطة.');});
4107 | $('itemImageClear').onclick=()=>{state.itemImageCleared=true;$('itemImagePath').value='';resetItemImagePreview();};
4108 |}
4109 |function appendCatalogUnitRow(id){const el=$(id);if(!el)return;const row=document.createElement('div');row.className='product-unit-row';row.dataset.catalogUnitRow='';row.innerHTML='<div class="field"><label>اسم الوحدة البديلة</label><input data-catalog-unit-name maxlength="40"></div><div class="field"><label>كم تعادل من وحدة الأساس؟</label><input data-catalog-unit-factor type="number" min="0.000001" step="0.000001"></div><div class="field"><label>باركود الوحدة (اختياري)</label><input data-catalog-unit-barcode maxlength="120"></div><button type="button" class="danger" data-catalog-unit-remove>إزالة</button>';el.appendChild(row);row.querySelector('[data-catalog-unit-remove]').onclick=()=>{row.remove();if(!el.querySelector('[data-catalog-unit-row]'))renderCatalogUnitEditor(id,[]);};}
4110 | function refreshClientCatalogPermission(){
4111 | const id=state.catalogClientId,shell=$('clientCatalogEditorShell'),panel=$('clientProductEditorPanel');
4112 | if(!id){state.canManageClientCatalog=false;panel?.classList.add('hidden');shell?.classList.add('hidden');return Promise.resolve(false);}
4113 | const apply=allowed=>{state.canManageClientCatalog=!!allowed;panel?.classList.toggle('hidden',!allowed);if(!allowed)shell?.classList.add('hidden');return state.canManageClientCatalog;};
4114 | if(state.platformOwner)return Promise.resolve(apply(true));
4115 | return db.rpc('count_has_client_permission',{p_client_id:id,p_permission_code:'catalog.manage'}).then(({data,error})=>apply(!error&&data===true));
4116 |}
4117 |function renderProductUnitEditor(units=[]){
4118 |  const container=$('productUnitsEditor');if(!container)return;
4119 |  const rows=productUnitRows(units).map(u=>({name:String(u?.name||''),factor_to_base:String(u?.factor_to_base??u?.conversion_factor??u?.factor??''),barcode:String(u?.barcode||''),barcode_type:String(u?.barcode_type||'AUTO')}));
4120 |  container.innerHTML=(rows.length?rows:[{name:'',factor_to_base:'',barcode:'',barcode_type:'AUTO'}]).map((u,i)=>'<div class="product-unit-row" data-product-unit-row><div class="field"><label>اسم الوحدة البديلة</label><input data-unit-name value="'+esc(u.name)+'" maxlength="40" placeholder="مثال: كرتونة"></div><div class="field"><label>كم تعادل من الوحدة الأساسية؟</label><input data-unit-factor type="number" min="0.000001" step="0.000001" value="'+esc(u.factor_to_base)+'" placeholder="مثال: 12"></div><div class="field"><label>باركود الوحدة (اختياري)</label><input data-unit-barcode value="'+esc(u.barcode)+'" maxlength="120"></div><button type="button" class="danger" data-remove-product-unit aria-label="إزالة الوحدة">إزالة</button></div>').join('');
4121 |  container.querySelectorAll('[data-remove-product-unit]').forEach(button=>button.onclick=()=>{
4122 |   button.closest('[data-product-unit-row]')?.remove();
4123 |   if(!container.querySelector('[data-product-unit-row]'))renderProductUnitEditor([]);
4124 |  });
4125 | }
4126 | function readProductUnits(baseUnit,primaryBarcode=null){
4127 |  const rows=[...$('productUnitsEditor').querySelectorAll('[data-product-unit-row]')],units=[],seen=new Set(),codes=new Set(),base=String(baseUnit||'').trim().toLocaleLowerCase();if(primaryBarcode)codes.add(String(primaryBarcode).trim().toLowerCase());
4128 |  for(const row of rows){
4129 |   const name=row.querySelector('[data-unit-name]').value.trim(),raw=row.querySelector('[data-unit-factor]').value.trim(),barcode=row.querySelector('[data-unit-barcode]')?.value.trim()||'',requested=row.querySelector('[data-unit-barcode-type-legacy]')?.value||'AUTO';
4130 |   if(!name&&!raw&&!barcode)continue;
4131 |   if(!name||!raw)throw new Error('أكمل اسم الوحدة البديلة ومعامل التحويل معاً.');
4132 |   const key=name.toLocaleLowerCase(),factor=Number(raw);
4133 |   if(key===base)throw new Error('الوحدة البديلة يجب أن تختلف عن الوحدة الأساسية.');
4134 |   if(seen.has(key))throw new Error('لا تكرر اسم الوحدة البديلة في الصنف نفسه.');
4135 |   if(!Number.isFinite(factor)||factor<=0||factor>1000000000)throw new Error('معامل التحويل يجب أن يكون رقماً موجباً وصالحاً.');
4136 |   const unit={name,factor_to_base:factor};if(barcode){const type=cfResolveBarcodeType(barcode,requested);if(codes.has(barcode.toLowerCase()))throw new Error('لا يمكن تكرار باركود الصنف أو وحداته.');codes.add(barcode.toLowerCase());unit.barcode=barcode;unit.barcode_type=type;}seen.add(key);units.push(unit);
4137 |  }
4138 |  return units;
4139 | }
4140 | function showProductImagePreview(source,title,note=''){
4141 |  const box=$('productImagePreview');if(!box)return;
4142 |  if(!source){box.classList.add('hidden');$('productImagePreviewImg').removeAttribute('src');return;}
4143 |  $('productImagePreviewImg').src=source;$('productImagePreviewTitle').textContent=title||'صورة الصنف';$('productImagePreviewNote').textContent=note||'تُحفظ الصورة داخل مساحة CountFlow الخاصة بهذا التكليف.';box.classList.remove('hidden');
4144 |  $('clearProductImage').hidden=false;
4145 | }
4146 | function resetProductImagePreview(){
4147 |  if(state.productImagePreviewObjectUrl){URL.revokeObjectURL(state.productImagePreviewObjectUrl);state.productImagePreviewObjectUrl=null;}
4148 |  $('productImageFile').value='';$('imageUrl').value='';$('productImagePreview').classList.add('hidden');$('productImagePreviewImg').removeAttribute('src');$('clearProductImage').hidden=true;
4149 | }
4150 | async function uploadProductImage(file,projectId){
4151 |  const extensions={'image/jpeg':'jpg','image/png':'png'};
4152 |  const extension=extensions[file?.type];
4153 |  if(!file||!extension)throw new Error('اختر صورة JPEG أو PNG؛ هذه الصيغ فقط مدعومة للتضمين في ملف Excel.');
4154 |  if(file.size<=0||file.size>MAX_PRODUCT_IMAGE_BYTES)throw new Error('حجم الصورة يجب ألا يتجاوز 1MiB حتى يمكن تضمينها في ملف Excel.');
4155 |  const path=projectId+'/products/'+crypto.randomUUID()+'.'+extension;
4156 |  const {error}=await db.storage.from('counting-product-images').upload(path,file,{cacheControl:'3600',contentType:file.type,upsert:false});
4157 |  if(error){console.warn('Product image upload failed',error);throw new Error('تعذر رفع الصورة. تحقق من اتصالك وصلاحية العضوية ثم أعد المحاولة.');}
4158 |  return path;
4159 | }
4160 |async function toggleProduct(id){
4161 |  const p=state.products.find(x=>x.id===id);if(!p)return;
4162 |  const {error}=await db.from('count_products').update({is_active:!p.is_active,updated_at:new Date().toISOString()}).eq('id',id).eq('project_id',state.project.id);
4163 |  if(error)return fail('تعذر تحديث حالة الصنف',error);notify(p.is_active?'تم إيقاف الصنف':'تم تفعيل الصنف');await loadProjectData();
4164 | }
4165 | $('loginForm').addEventListener('submit',async e=>{e.preventDefault();const f=e.currentTarget;setBusy(f,true);$('loginError').textContent='';try{const {data,error}=await db.auth.signInWithPassword({email:$('email').value.trim(),password:$('password').value});if(error)throw error;state.user=data.user;await bootstrap();}catch(err){console.error('Admin sign-in failed',err);if(state.user){showApp();fail('تعذر تحميل بعض بيانات النظام. تم الاحتفاظ بجلسة الدخول؛ أعد المحاولة من القسم المطلوب.',err);}else showLogin(friendlyErrorMessage(err));}finally{setBusy(f,false);}});
4166 | 
4167 | async function loadClients(){
4168 |  if(!state.user)return;
4169 |  const rows=[];let offset=0;const pageSize=500;
4170 |  while(true){
4171 |   let q=db.from('count_clients').select('id,code,name,industry,contact_name,contact_email,contact_phone,default_timezone,default_currency,status,created_at').order('created_at',{ascending:false}).order('id',{ascending:true}).range(offset,offset+pageSize-1);
4172 |   if(!state.platformOwner&&state.clientId)q=q.eq('id',state.clientId);
4173 |   const {data,error}=await q;if(error)throw error;
4174 |   const page=data||[];rows.push(...page);if(page.length<pageSize)break;offset+=pageSize;
4175 |  }
4176 |  state.clients=rows;
4177 |  if(!state.clientId&&state.platformOwner&&state.clients.length)state.clientId=state.clients[0].id;
4178 |  const activeClients=state.clients.filter(c=>c.status==='active');
4179 |  if($('projectClient'))$('projectClient').innerHTML='<option value="">اختر العميل</option>'+activeClients.map(c=>'<option value="'+esc(c.id)+'" '+(c.id===state.clientId?'selected':'')+'>'+esc(c.name)+' · '+esc(c.code)+'</option>').join('');
4180 |  if(!state.catalogClientId)state.catalogClientId=state.clientId||state.clients[0]?.id||null;
4181 |  if($('catalogClientScope')){$('catalogClientScope').innerHTML='<option value="">بدون تحديد مؤسسة</option>'+state.clients.map(c=>'<option value="'+esc(c.id)+'">'+esc(c.name)+' · '+esc(c.code)+'</option>').join('');if(state.catalogClientId)$('catalogClientScope').value=state.catalogClientId;}
4182 |  updateCatalogImportActions();
4183 |  if($('clientList')&&state.platformOwner){await loadClientDirectorySummary();await loadClientDirectory();}
4184 | }
4185 | function clientById(id){return state.clients.find(c=>c.id===id)||state.clientDirectoryRows.find(c=>c.id===id)||null;}
4186 | function clientStatusLabel(status){return ({active:'نشط',suspended:'موقوف',archived:'مؤرشف',paused:'معلق',removed:'أزيل'})[String(status||'').toLowerCase()]||statusName(status);}
4187 | function clientStatusPill(status){const key=String(status||'').toLowerCase(),cls=key==='active'?'ok':(['suspended','archived','removed'].includes(key)?'off':key==='paused'?'warn':'');return '<span class="pill '+cls+'">'+esc(clientStatusLabel(key))+'</span>';}
4188 | async function writeClientAudit(clientId,action,entityType,entityId,details={}){
4189 |  const {error}=await db.from('count_client_audit_log').insert({client_id:clientId,actor_id:state.user.id,action,entity_type:entityType,entity_id:entityId||null,details});
4190 |  return error||null;
4191 | }
4192 | async function loadClientDirectorySummary(){
4193 |  const [all,active,suspended,managerRows]=await Promise.all([
4194 |   db.from('count_clients').select('id',{count:'exact',head:true}),
4195 |   db.from('count_clients').select('id',{count:'exact',head:true}).eq('status','active'),
4196 |   db.from('count_clients').select('id',{count:'exact',head:true}).eq('status','suspended'),
4197 |   db.from('count_client_members').select('id,count_roles!inner(role_key,scope)',{count:'exact',head:true}).eq('status','active').eq('count_roles.role_key','client_admin').eq('count_roles.scope','client')
4198 |  ]);
4199 |  for(const [label,result] of [['العملاء',all],['العملاء النشطون',active],['العملاء الموقوفون',suspended],['مديرو العملاء',managerRows]])if(result.error)throw new Error(label+': '+result.error.message);
4200 |  $('clientSummaryTotal').textContent=Number(all.count||0).toLocaleString('ar-EG');
```

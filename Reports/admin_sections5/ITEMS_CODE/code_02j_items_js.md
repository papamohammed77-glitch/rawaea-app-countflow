# Editor save, image upload, barcode camera and event bindings
> Verbatim source excerpts from main; no app source edits.
### countflow-admin.html:4304-4440

```javascript
async function removeUnusedCatalogImageObject(path,catalogProductId){
 if(!path||!catalogProductId||!String(path).startsWith('catalog/products/'+catalogProductId+'/'))return;
 const [projectRefs,clientRefs]=await Promise.all([
  db.from('count_products').select('id',{count:'exact',head:true}).eq('image_url',path),
  db.from('count_client_products').select('id',{count:'exact',head:true}).eq('image_storage_path_override',path)
 ]);
 if(projectRefs.error||clientRefs.error){console.warn('Old catalogue image retained because references could not be verified',projectRefs.error||clientRefs.error);return;}
 if(Number(projectRefs.count||0)>0||Number(clientRefs.count||0)>0)return;
 const removed=await db.storage.from('counting-product-images').remove([path]);
 if(removed.error)console.warn('Old catalogue image cleanup needs review',removed.error);
}
async function saveItemFromEditor(event){
 event?.preventDefault();const form=$('itemEditorForm');if(!form)return;setBusy(form,true);
 try{
  const selected=$('itemCountingMethod').value,method=state.itemLegacyUnitClass&&!state.itemMethodTouched?state.itemLegacyUnitClass:selected;
  let barcode=String($('itemBarcode').value||'').trim();
  const name=$('itemName').value.trim(),baseUnit=$('itemBaseUnit').value.trim();
  const clientId=state.itemEditorContext?.clientId||null,projectId=state.itemEditorContext?.projectId||null;
  const projectProductId=$('itemProjectProductId').value||null,catalogId=$('itemId').value||null;
  const sku=$('itemSku').value.trim()||null;
  const clientSku=clientId?String($('itemClientSku').value||'').trim()||null:null;
  const clientBarcode=clientId?String($('itemClientBarcode').value||'').trim()||null:null;
  if(!barcode&&method==='mass'){barcode=generateInternalItemBarcode();$('itemBarcode').value=barcode;}
  if(!barcode)throw new Error('الباركود مطلوب. اختر طريقة العد «وزن» لتوليد باركود داخلي تلقائياً.');
  if(!name||!baseUnit)throw new Error('اسم الصنف ووحدة الأساس مطلوبان.');

  const resolution=await resolveItemIdentity(barcode||clientBarcode,name,clientId,projectId,projectProductId,catalogId,sku,clientSku);
  if(resolution.status==='CONFLICT'){await showItemIdentityConflict();return;}
  const candidateId=resolution.catalog_product_id||catalogId||crypto.randomUUID();
  const units=readItemUnits(baseUnit,barcode);
  const file=$('itemImageFile').files?.[0]||null,currentImagePath=$('itemImagePath').value||null;
  const clearImage=!!state.itemImageCleared&&!file;
  if(file&&!state.platformOwner)throw new Error('رفع صورة الدليل العام متاح لمالك المنصة فقط.');
  if(file&&(!['image/jpeg','image/png'].includes(file.type)||file.size<=0||file.size>1024*1024))
   throw new Error('اختر صورة JPEG أو PNG بحجم لا يتجاوز 1MB حتى تعمل في التطبيقات وملف Excel النهائي.');

  const payload={
   item:{id:catalogId,candidate_id:candidateId,canonical_sku:sku,barcode:barcode||null,name,counting_method:method,
    base_unit:baseUnit,category:$('itemCategory').value||null,units,
    image_storage_path:(file||clearImage)?null:currentImagePath,
    clear_image:false,update_master:!!state.platformOwner},
   client:clientId?{client_id:clientId,client_sku:clientSku,client_barcode:clientBarcode,name_override:$('itemClientName').value.trim()||null}:{},
   project:projectId?{project_id:projectId,product_id:projectProductId}:{}
  };
  const {data,error}=await db.rpc('count_upsert_item_unified',{p_payload:payload});
  if(error)throw error;
  if(data?.status==='CONFLICT'){await showItemIdentityConflict();return;}
  if(data?.status!=='SAVED')throw new Error('استجابة حفظ الصنف غير متوقعة.');

  // Persist catalogue identity before upload; Storage policies require an existing master row.
  let desiredImagePath=clearImage?null:currentImagePath,imageWarning='';
  if(state.platformOwner&&(file||clearImage)){
   let uploadedPath=null;
   try{
    if(file){
     const ext=file.type==='image/png'?'png':'jpg';
     uploadedPath='catalog/products/'+data.catalog_product_id+'/'+crypto.randomUUID()+'.'+ext;
     const upload=await db.storage.from('counting-product-images').upload(uploadedPath,file,{
      cacheControl:'3600',contentType:file.type,upsert:false
     });
     if(upload.error)throw upload.error;
     desiredImagePath=uploadedPath;
    }
    const imageUpdate=await db.rpc('count_set_catalog_product_image',{
     p_catalog_product_id:data.catalog_product_id,p_storage_path:desiredImagePath
    });
    if(imageUpdate.error)throw imageUpdate.error;
    const oldPath=imageUpdate.data?.old_path||null;
    uploadedPath=null;
    if(oldPath&&oldPath!==desiredImagePath)await removeUnusedCatalogImageObject(oldPath,data.catalog_product_id);
    $('itemImagePath').value=desiredImagePath||'';
   }catch(imageError){
    if(uploadedPath){
     const cleanup=await db.storage.from('counting-product-images').remove([uploadedPath]);
     if(cleanup.error)console.warn('New catalogue image cleanup needs review',cleanup.error);
    }
    imageWarning='تم حفظ بيانات الصنف، لكن تعذر حفظ الصورة أو مزامنتها. الصورة السابقة لم تُستبدل؛ أعد رفع الصورة بعد التحقق من الاتصال.';
    console.warn('Catalogue image update failed after item save',imageError);
   }
  }
  state.itemImageCleared=false;
  if(imageWarning)notify(imageWarning,true);
  else notify('تم حفظ الصنف ومزامنة بياناته وصورته مع التكليفات المرتبطة.');
  closeItemEditor();
  if(state.catalogView==='project')await loadProjectData();else{state.catalogPage=1;await loadCatalog();}
 }catch(error){
  fail('تعذر حفظ الصنف',error);
 }finally{setBusy(form,false);}
}
function setItemMethod(method){
 state.itemMethodTouched=true;renderItemBaseUnits(method==='mass'?'كجم':method==='volume'?'لتر':'قطعة',method);
 if(method==='mass'&&!String($('itemBarcode').value||'').trim()){$('itemBarcode').value=generateInternalItemBarcode();setItemBarcodeStatus();}
}
async function ensureAdminZXingReader(){
 if(typeof window.ZXing?.BrowserMultiFormatReader==='function')return true;
 if(state.itemCameraLoader)return state.itemCameraLoader;
 state.itemCameraLoader=new Promise(resolve=>{const script=document.createElement('script');script.src='https://cdn.jsdelivr.net/npm/@zxing/library@0.23.0/umd/index.min.js';script.crossOrigin='anonymous';script.onload=()=>resolve(typeof window.ZXing?.BrowserMultiFormatReader==='function');script.onerror=()=>resolve(false);document.head.appendChild(script)}).finally(()=>{if(typeof window.ZXing?.BrowserMultiFormatReader!=='function')state.itemCameraLoader=null});
 return state.itemCameraLoader;
}
async function startItemBarcodeCamera(){
 const modal=$('itemCameraModal'),video=$('itemCameraVideo'),status=$('itemCameraStatus');
 if(!navigator.mediaDevices?.getUserMedia){notify('الوصول إلى الكاميرا غير متاح على هذا الجهاز.',true);return}
 try{
  let detector=null;
  if(typeof window.BarcodeDetector==='function'){try{const allowed=['ean_13','ean_8','upc_a','upc_e','code_128','itf'],supported=typeof BarcodeDetector.getSupportedFormats==='function'?await BarcodeDetector.getSupportedFormats():allowed,formats=allowed.filter(x=>supported.includes(x));if(formats.length)detector=new BarcodeDetector({formats})}catch(error){console.info('Admin native BarcodeDetector unavailable; trying ZXing.',error)}}
  if(!detector&&!(await ensureAdminZXingReader()))throw new Error('BARCODE_DECODER_UNAVAILABLE');
  state.itemCameraActive=true;modal.classList.remove('hidden');status.textContent='جارٍ تشغيل الكاميرا…';
  state.itemCameraStream=await navigator.mediaDevices.getUserMedia({video:{facingMode:{ideal:'environment'}},audio:false});
  video.srcObject=state.itemCameraStream;await video.play();status.textContent='';
  if(detector){
   const scan=async()=>{if(!state.itemCameraActive)return;try{const found=await detector.detect(video);if(found?.length){$('itemBarcode').value=found[0].rawValue||'';setItemBarcodeStatus();stopItemBarcodeCamera();$('itemBarcode').focus();notify('تم التقاط الباركود من الكاميرا.');return}}catch(_){status.textContent='تعذرت قراءة الرمز الحالي.'}if(state.itemCameraActive)state.itemCameraFrame=requestAnimationFrame(scan)};
   state.itemCameraFrame=requestAnimationFrame(scan);
  }else{
   const reader=new window.ZXing.BrowserMultiFormatReader();state.itemCameraReader=reader;
   Promise.resolve(reader.decodeFromVideoElementContinuously(video,(result,error)=>{if(!state.itemCameraActive||!result)return;const value=typeof result.getText==='function'?result.getText():result.text;if(!value)return;$('itemBarcode').value=String(value);setItemBarcodeStatus();stopItemBarcodeCamera();$('itemBarcode').focus();notify('تم التقاط الباركود من الكاميرا.')})).catch(error=>{if(state.itemCameraActive){console.warn('Admin ZXing scanner failed',error);status.textContent='تعذر قراءة الباركود بالكاميرا.'}});
  }
 }catch(error){stopItemBarcodeCamera();notify(error?.name==='NotAllowedError'?'إذن الكاميرا غير متاح.':error?.message==='BARCODE_DECODER_UNAVAILABLE'?'تعذر تحميل قارئ الباركود. تحقق من الاتصال ثم أعد المحاولة.':'تعذر تشغيل الكاميرا. تحقق من إذن الكاميرا ومن اتصال HTTPS.',true)}
}
function stopItemBarcodeCamera(){
 state.itemCameraActive=false;if(state.itemCameraFrame)cancelAnimationFrame(state.itemCameraFrame);state.itemCameraFrame=null;
 if(state.itemCameraReader){try{state.itemCameraReader.stopContinuousDecode?.();state.itemCameraReader.reset?.()}catch(error){console.warn('Admin ZXing cleanup failed',error)}state.itemCameraReader=null;}
 if(state.itemCameraStream){for(const track of state.itemCameraStream.getTracks())track.stop();state.itemCameraStream=null;}
 const video=$('itemCameraVideo');if(video){video.pause();video.srcObject=null;}$('itemCameraModal')?.classList.add('hidden');
}
function bindItemEditorEvents(){
 $('itemEditorClose').onclick=closeItemEditor;$('itemCancelButton').onclick=closeItemEditor;
 $('itemEditorForm').addEventListener('submit',saveItemFromEditor);
 $('itemCountingMethod').addEventListener('change',()=>setItemMethod($('itemCountingMethod').value));
 $('itemBarcode').addEventListener('input',setItemBarcodeStatus);
 $('itemCameraOpen').onclick=startItemBarcodeCamera;$('itemCameraClose').onclick=stopItemBarcodeCamera;
 $('itemCameraModal').addEventListener('click',e=>{if(e.target===$('itemCameraModal'))stopItemBarcodeCamera();});
 document.addEventListener('visibilitychange',()=>{if(document.hidden)stopItemBarcodeCamera();});
 window.addEventListener('pagehide',stopItemBarcodeCamera);
 $('itemAddUnit').onclick=()=>{const host=$('itemUnitsEditor'),row=document.createElement('div');row.className='product-unit-row';row.dataset.itemUnitRow='';row.innerHTML='<div class="field"><label>اسم الوحدة</label><input data-item-unit-name maxlength="40"></div><div class="field"><label>معامل التحويل</label><input data-item-unit-factor type="number" min="0.000001" step="0.000001"></div><div class="field"><label>باركود الوحدة (اختياري)</label><input data-item-unit-barcode maxlength="120"></div><button type="button" class="danger" data-item-unit-remove>إزالة</button>';host.appendChild(row);row.querySelector('[data-item-unit-remove]').onclick=()=>{row.remove();if(!host.querySelector('[data-item-unit-row]'))resetItemUnitsEditor([]);};};
 $('itemImageFile').addEventListener('change',()=>{const file=$('itemImageFile').files?.[0];if(!file)return;if(!['image/jpeg','image/png'].includes(file.type)||file.size<=0||file.size>1024*1024){$('itemImageFile').value='';notify('اختر صورة JPEG أو PNG بحجم لا يتجاوز 1MB.',true);return;}if(state.itemImagePreviewUrl)URL.revokeObjectURL(state.itemImagePreviewUrl);state.itemImagePreviewUrl=URL.createObjectURL(file);state.itemImageCleared=false;showItemImagePreview(state.itemImagePreviewUrl,file.name,'سترفع الصورة بعد حفظ بيانات الصنف ثم تُزامن مع التطبيقات المرتبطة.');});
 $('itemImageClear').onclick=()=>{state.itemImageCleared=true;$('itemImagePath').value='';resetItemImagePreview();};
}
```

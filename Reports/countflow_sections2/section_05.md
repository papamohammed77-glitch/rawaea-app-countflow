# Section 5: Shelf Evidence, Product Images & Quantity Utilities

**Line Range:** Lines 1201 to 1500 (Total: 300 lines)
**Purpose:** Contains shelf-image capture/upload, safe product-image resolution and product quantity/unit precision utilities.
**Contents:**
- Shelf photo capture and upload path
- Escaping and safe image-path validation
- Product image URL resolution and rendering
- Product decimal precision, quantity step and unit-row helpers

---

## Verbatim Code

```text
1201:  const context=shelfCameraContext();
1202:  if(!context.ok){resetShelfPhotoDraft();toast(context.message,true);return;}
1203:  if(!Object.prototype.hasOwnProperty.call(SHELF_IMAGE_EXTENSIONS,file.type)){resetShelfPhotoDraft();toast('صيغة الصورة غير مدعومة. استخدم JPEG أو PNG أو WebP.',true);return;}
1204:  if(!Number.isFinite(file.size)||file.size<=0||file.size>SHELF_IMAGE_MAX_BYTES){resetShelfPhotoDraft();toast('حجم الصورة يجب أن يكون أكبر من صفر ولا يتجاوز 10 MiB.',true);return;}
1205:  if(shelfPreviewObjectUrl)URL.revokeObjectURL(shelfPreviewObjectUrl);
1206:  shelfImageFile=file;shelfImageContextSnapshot={projectId:context.projectId,sessionId:context.sessionId,memberId:context.memberId,locationId:context.locationId};
1207:  shelfPreviewObjectUrl=URL.createObjectURL(file);$('shelf-preview-image').src=shelfPreviewObjectUrl;
1208:  $('shelf-image-file-info').textContent=esc(file.name||'صورة الرف')+' · '+shelfFileSizeLabel(file.size)+' · '+esc(file.type);
1209:  $('shelf-camera-preview').classList.remove('hidden');$('shelf-upload-button').disabled=false;
1210:  $('shelf-camera-status').textContent='راجع الصورة قبل الحفظ. سيتم رفع الملف الأصلي دون ضغط أو إعادة تحجيم.';
1211:  updateShelfCameraAvailability();
1212: }
1213: async function uploadShelfImage(){
1214:  if(shelfUploadInProgress)return;
1215:  const context=shelfCameraContext();
1216:  if(!context.ok){toast(context.message,true);updateShelfCameraAvailability();return;}
1217:  const file=shelfImageFile,snapshot=shelfImageContextSnapshot;
1218:  if(!file||!snapshot){toast('التقط صورة الرف أولاً.',true);return;}
1219:  if(snapshot.projectId!==context.projectId||snapshot.sessionId!==context.sessionId||snapshot.memberId!==context.memberId||snapshot.locationId!==context.locationId){resetShelfPhotoDraft();toast('تغير المشروع أو الجلسة أو الموقع. التقط الصورة مرة أخرى بعد تحديد الموقع.',true);return;}
1220:  const extension=SHELF_IMAGE_EXTENSIONS[file.type];
1221:  if(!extension||file.size<=0||file.size>SHELF_IMAGE_MAX_BYTES){toast('ملف الصورة لم يعد صالحاً للرفع.',true);return;}
1222:  const fileName='shelf-'+Date.now()+'-'+crypto.randomUUID()+'.'+extension;
1223:  const storagePath=[context.projectId,context.sessionId,context.memberId,context.locationId,fileName].join('/');
1224:  const uploadButton=$('shelf-upload-button');
1225:  shelfUploadInProgress=true;uploadButton.disabled=true;uploadButton.textContent='جاري حفظ الصورة...';
1226:  $('shelf-camera-button').disabled=true;$('projectSwitch').disabled=true;$('location').disabled=true;
1227:  $('shelf-camera-status').textContent='جارٍ رفع الصورة الأصلية ثم تسجيل بياناتها للمراجعة.';
1228:  let uploaded=false;
1229:  try{
1230:   const {error:uploadError}=await sb.storage.from('shelf-images').upload(storagePath,file,{contentType:file.type,cacheControl:'3600',upsert:false});
1231:   if(uploadError)throw uploadError;uploaded=true;
1232:   const latest=shelfCameraContext();
1233:   if(!latest.ok||latest.projectId!==context.projectId||latest.sessionId!==context.sessionId||latest.memberId!==context.memberId||latest.locationId!==context.locationId){
1234:    const {error:cleanupError}=await sb.storage.from('shelf-images').remove([storagePath]);
1235:    if(cleanupError)console.error('Shelf image context-change cleanup failed',storagePath,cleanupError);else uploaded=false;
1236:    throw new Error('SHELF_IMAGE_CONTEXT_CHANGED');
1237:   }
1238:   const {error:recordError}=await sb.from('count_shelf_images').insert({
1239:    project_id:context.projectId,session_id:context.sessionId,member_id:context.memberId,location_id:context.locationId,
1240:    storage_path:storagePath,mime_type:file.type,size_bytes:file.size
1241:   });
1242:   if(recordError){
1243:    const {error:cleanupError}=await sb.storage.from('shelf-images').remove([storagePath]);
1244:    if(cleanupError)console.error('Shelf image rollback failed; retain this path for manual reconciliation:',storagePath,cleanupError);else uploaded=false;
1245:    throw recordError;
1246:   }
1247:   // Do not print public object URLs or storage paths to the browser console.
1248:   toast('تم حفظ صورة الرف وربطها بالمشروع والجلسة والموقع بنجاح.');resetShelfPhotoDraft();
1249:  }catch(error){
1250:   console.error('Shelf image upload failed',error,uploaded?{storagePath}:null);
1251:   $('shelf-camera-status').textContent=uploaded?'تعذر إكمال تسجيل الصورة؛ راجع سجل المتصفح قبل إعادة المحاولة.':'تعذر حفظ صورة الرف. راجع الاتصال وصلاحية الجلسة ثم أعد المحاولة.';
1252:   toast(error?.message==='SHELF_IMAGE_CONTEXT_CHANGED'?'تغير سياق الجرد أثناء الرفع؛ لم يتم اعتماد الصورة.':'تعذر حفظ الصورة. تحقق من الجلسة والاتصال.',true);
1253:  }finally{
1254:   shelfUploadInProgress=false;uploadButton.textContent='تأكيد وحفظ الصورة';$('projectSwitch').disabled=false;$('location').disabled=false;
1255:   updateShelfCameraAvailability();
1256:  }
1257: }
1258: 
1259: 
1260: function esc(s){return String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]))}
1261: const PRODUCT_IMAGE_FALLBACK='data:image/svg+xml,%3Csvg xmlns="http://www.w3.org/2000/svg" width="80" height="80"%3E%3Crect width="100%25" height="100%25" rx="12" fill="%23edf2f4"/%3E%3C/svg%3E';
1262: function isCatalogProductImagePath(reference,catalogProductId){
1263:  const value=String(reference??''),prefix='catalog/products/'+String(catalogProductId||'')+'/';
1264:  if(!catalogProductId||!value.startsWith(prefix))return false;
1265:  const filename=value.slice(prefix.length);
1266:  return /^[A-Za-z0-9][A-Za-z0-9._-]{0,180}$/.test(filename)&&/\.(jpg|jpeg|png)$/i.test(filename);
1267: }
1268: function isProjectProductImagePath(reference,projectId,catalogProductId=null){
1269:  const value=String(reference??''),prefix=String(projectId||'')+'/products/';
1270:  if(projectId&&value.startsWith(prefix)){
1271:   const filename=value.slice(prefix.length);
1272:   return /^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$/.test(filename)&&/\.(jpg|jpeg|png)$/i.test(filename);
1273:  }
1274:  return isCatalogProductImagePath(value,catalogProductId);
1275: }
1276: function safeExternalProductImageUrl(reference){
1277:  const value=String(reference??'').trim();
1278:  try{
1279:   const url=new URL(value);
1280:   if(url.protocol!=='https:'||!url.hostname||url.username||url.password||/[\\\s]/.test(value)
1281:      ||/\/storage\/v1\/object\/sign\//i.test(url.pathname)||url.searchParams.has('token')||url.searchParams.has('expiresIn'))return '';
1282:   return url.href;
1283:  }catch(_){return ''}
1284: }
1285: async function resolveProductImageUrl(reference,projectId,catalogProductId=null){
1286:  const externalUrl=safeExternalProductImageUrl(reference);
1287:  if(externalUrl)return externalUrl;
1288:  if(!isProjectProductImagePath(reference,projectId,catalogProductId))return '';
1289:  try{
1290:   const {data,error}=await sb.storage.from('counting-product-images').createSignedUrl(reference,3600);
1291:   if(error){console.warn('Counter product image signing failed',error);return ''}
1292:   return data?.signedUrl||'';
1293:  }catch(error){console.warn('Counter product image resolution failed',error);return ''}
1294: }
1295: async function showProductImage(reference,productId,projectId,catalogProductId=null){
1296:  const image=$('productImage');
1297:  image.onerror=()=>{image.onerror=null;image.src=PRODUCT_IMAGE_FALLBACK};
1298:  image.src=PRODUCT_IMAGE_FALLBACK;
1299:  image.alt='صورة '+String(product?.id===productId?(product.name||product.sku||'الصنف'):'الصنف');
1300:  const resolvedUrl=await resolveProductImageUrl(reference,projectId,catalogProductId);
1301:  if(!resolvedUrl||project?.id!==projectId||product?.id!==productId)return;
1302:  image.src=resolvedUrl;
1303: }
1304: function counterProductDecimalPrecision(product){
1305:  const units=Array.isArray(product?.units)?product.units:[],meta=units.find(row=>row&&typeof row==='object'&&row.__countflow_unit_meta===true);
1306:  const value=Number(meta?.decimal_precision);
1307:  if(Number.isInteger(value)&&value>=0&&value<=6)return value;
1308:  const unit=String(product?.base_unit||'').normalize('NFKC').trim().toLocaleLowerCase().replace(/[ًٌٍَُِّْـ]/g,'');
1309:  if(['each','ea','pc','pcs','piece','pieces','unit','units','عدد','قطعة','وحدة','حبة'].includes(unit))return 0;
1310:  return 3;
1311: }
1312: function counterProductQuantityStep(product){
1313:  const precision=counterProductDecimalPrecision(product);
1314:  return precision===0?'1':'0.'+'0'.repeat(Math.max(0,precision-1))+'1';
1315: }
1316: function applyCounterProductPrecision(product){
1317:  const precision=counterProductDecimalPrecision(product),input=$('quantity');
1318:  input.step=counterProductQuantityStep(product);input.inputMode='decimal';
1319:  let hint=$('quantityPrecisionHint');
1320:  if(!hint){hint=document.createElement('small');hint.id='quantityPrecisionHint';hint.className='muted';$('quantity').closest('.qty').insertAdjacentElement('afterend',hint);}
1321:  hint.textContent=precision===0?'هذا الصنف يُعد بأعداد صحيحة دون كسور.':'يسمح حتى '+precision+' منازل عشرية لهذا الصنف.';
1322: }
1323: 
1324: function counterUnitRows(product){
1325:  const base=String(product?.base_unit||'').trim(),rows=[{name:base,factor_to_base:1,isBase:true,barcode:String(product?.barcode||'').trim()}],seen=new Set([base.toLocaleLowerCase()]);
1326:  for(const unit of Array.isArray(product?.units)?product.units:[]){
1327:   if(!unit||typeof unit!=='object'||typeof unit.name!=='string')continue;
1328:   const name=unit.name.trim(),factor=Number(unit.factor_to_base??unit.conversion_factor??unit.factor);
1329:   if(!name||!Number.isFinite(factor)||factor<=0||factor>1000000000||seen.has(name.toLocaleLowerCase()))continue;
1330:   seen.add(name.toLocaleLowerCase());rows.push({name,factor_to_base:factor,barcode:String(unit.barcode||'').trim()});
1331:  }
1332:  return rows;
1333: }
1334: function counterQuantityToBaseUnit(row,item){
1335:  const quantity=Number(row?.quantity),enteredUnit=String(row?.unit||'').trim().toLocaleLowerCase();
1336:  if(!item?.base_unit||!Number.isFinite(quantity)||quantity<0||!enteredUnit)return null;
1337:  const selected=counterUnitRows(item).find(unit=>unit.name.toLocaleLowerCase()===enteredUnit);
1338:  if(!selected)return null;
1339:  const baseQuantity=quantity*selected.factor_to_base;
1340:  if(!Number.isFinite(baseQuantity)||baseQuantity<0)return null;
1341:  return {unit:item.base_unit,quantity:baseQuantity};
1342: }
1343: function counterUnitByBarcode(product,code){
1344:  const normalized=String(code||'').trim().toLocaleLowerCase();
1345:  if(!normalized)return null;
1346:  return counterUnitRows(product).find(unit=>!unit.isBase&&unit.barcode&&unit.barcode.toLocaleLowerCase()===normalized)||null;
1347: }
1348: function renderCounterProductUnits(product,selectedUnit=null){
1349:  const rows=counterUnitRows(product),select=$('unit');
1350:  select.innerHTML=rows.map(unit=>{
1351:   const label=unit.isBase
1352:    ?unit.name+' — الوحدة الأساسية'+(unit.barcode?' · باركود: '+unit.barcode:'')
1353:    :unit.name+' — 1 '+unit.name+' = '+unit.factor_to_base+' '+product.base_unit+(unit.barcode?' · باركود: '+unit.barcode:'');
1354:   return '<option value="'+esc(unit.name)+'" '+(unit.name===selectedUnit?'selected':'')+'>'+esc(label)+'</option>';
1355:  }).join('');
1356:  const selected=fastMode?product.base_unit:(rows.some(unit=>unit.name===selectedUnit)?selectedUnit:product.base_unit);
1357:  select.value=selected;select.disabled=!!(fastMode||rows.length<=1||!session||session.status!=='active'||member?.status!=='active'||localPaused);
1358:  updateCounterUnitHint(product);select.onchange=()=>updateCounterUnitHint(product);updateCounterFastScanUI(product);
1359: }
1360: function updateCounterUnitHint(product){
1361:  const unit=$('unit').value,selected=counterUnitRows(product).find(item=>item.name===unit),hint=$('unitConversionHint');
1362:  if(!hint)return;
1363:  hint.textContent=selected&&!selected.isBase
1364:   ?'1 '+selected.name+' = '+selected.factor_to_base+' '+product.base_unit+(selected.barcode?' · باركود الوحدة: '+selected.barcode:'')+'؛ يحسب الخادم التحويل عند الحفظ.'
1365:   :'الوحدة الأساسية: '+product.base_unit+(selected?.barcode?' · الباركود الأساسي: '+selected.barcode:'')+'؛ تسجل الكمية كما أدخلتها دون تحويل داخل الجهاز.';
1366: }
1367: function updateCounterFastScanUI(item=product){
1368:  const enabled=!!fastMode,toggle=$('fastMode'),badge=$('fastModeBadge'),hint=$('fastModeHint'),field=$('unitField'),select=$('unit');
1369:  if(toggle)toggle.checked=enabled;
1370:  if(badge){badge.dataset.mode=enabled?'on':'off';badge.textContent=enabled?'ON · BASE UNIT ONLY':'OFF · UNIT SELECTION';}
1371:  if(field)field.classList.toggle('hidden',enabled);
1372:  if(select){
1373:   const rows=item?counterUnitRows(item):[];
1374:   if(enabled&&item?.base_unit)select.value=item.base_unit;
1375:   select.disabled=!!(enabled||!item||rows.length<=1||!session||session.status!=='active'||member?.status!=='active'||localPaused);
1376:  }
1377:  if(hint)hint.textContent=enabled
1378:   ?'العد بالوحدة الأساسية؛ الوحدات الأخرى من «سجلي».'
1379:   :'الوضع الاختياري: اختر وحدة مسجلة لهذا العد؛ وتظل «سجلي» متاحة لتصحيح الكميات لاحقاً.';
1380:  return enabled;
1381: }
1382: async function handleCounterFastModeChange(){
1383:  const requested=!!$('fastMode')?.checked,base=String(product?.base_unit||'').trim(),selected=String($('unit')?.value||'').trim();
1384:  if(requested&&product&&selected&&base&&selected.toLocaleLowerCase()!==base.toLocaleLowerCase()){
1385:   fastMode=false;$('fastMode').checked=false;updateCounterFastScanUI(product);
1386:   await showCounterBarcodeAlert('Save or clear the current alternative-unit draft, or select its base unit, before enabling Fast Scan. The current quantity was not converted.','Finish current unit first','warning');
1387:   return false;
1388:  }
1389:  fastMode=requested;
1390:  if(product)renderCounterProductUnits(product,fastMode?product.base_unit:$('unit').value);
1391:  updateCounterFastScanUI(product);await persistCounterDraft();
1392:  if(product)await loadCounterExpectedBalance();
1393:  return true;
1394: }
1395: function counterExpectedQuantityInSelectedUnit(row,item,selectedUnitName){
1396:  if(!row||!item||row.expected_quantity==null)return null;
1397:  const units=counterUnitRows(item),expectedUnit=units.find(unit=>unit.name.toLocaleLowerCase()===String(row.unit||'').trim().toLocaleLowerCase()),selectedUnit=units.find(unit=>unit.name===selectedUnitName);
1398:  if(!expectedUnit||!selectedUnit)return null;
1399:  const quantity=Number(row.expected_quantity);
1400:  if(!Number.isFinite(quantity)||quantity<0)return null;
1401:  const converted=quantity*expectedUnit.factor_to_base/selectedUnit.factor_to_base;
1402:  const precision=counterProductDecimalPrecision(item),scaled=converted*Math.pow(10,precision);
1403:  if(!Number.isFinite(converted)||Math.abs(scaled-Math.round(scaled))>1e-7)return null;
1404:  return converted;
1405: }
1406: function counterDiscrepancyExceedsThreshold(actual,expected){
1407:  const a=Number(actual),e=Number(expected);
1408:  if(!Number.isFinite(a)||!Number.isFinite(e)||a<0||e<0)return false;
1409:  return e===0?a>0:Math.abs(a-e)>Math.abs(e)*0.2;
1410: }
1411: async function loadCounterExpectedBalance(){
1412:  const request=++expectedRequestSeq,requestedProduct=product?.id||null,requestedLocation=$('location').value||null,requestedUnit=$('unit').value||null,requestedSession=session?.id||null;
1413:  expectedSnapshot=null;$('expectedPanel').classList.add('hidden');$('expectedValue').textContent='—';
1414:  if(!session||session.status!=='active'||!session.show_expected_quantity||!product||activeRecountTask||!requestedLocation||!deviceReady||localPaused)return;
1415:  const {data,error}=await sb.rpc('count_get_counter_expected_balance',{
1416:   p_session_id:requestedSession,p_product_id:requestedProduct,p_location_id:requestedLocation,p_device_id:deviceId
1417:  });
1418:  if(request!==expectedRequestSeq||product?.id!==requestedProduct||$('location').value!==requestedLocation||$('unit').value!==requestedUnit||session?.id!==requestedSession)return;
1419:  if(error){console.warn('Counter expected balance lookup failed',error);return}
1420:  const row=Array.isArray(data)?data[0]:data;
1421:  if(!row)return;
1422:  const quantity=counterExpectedQuantityInSelectedUnit(row,product,requestedUnit);
1423:  if(quantity===null)return;
1424:  expectedSnapshot={quantity,unit:requestedUnit,source_unit:row.unit,product_id:requestedProduct,location_id:requestedLocation,session_id:requestedSession};
1425:  $('expectedValue').textContent=quantity.toLocaleString('ar-EG',{maximumFractionDigits:6})+' '+requestedUnit;
1426:  $('expectedPanel').classList.remove('hidden');
1427: }
1428: function clearCounterExpectedBalance(){expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel')?.classList.add('hidden');$('expectedValue').textContent='—'}
1429: async function confirmCounterDiscrepancy(quantity){
1430:  const snapshot=expectedSnapshot;
1431:  if(!snapshot||snapshot.product_id!==product?.id||snapshot.location_id!==$('location').value||snapshot.session_id!==session?.id||snapshot.unit!==$('unit').value)return true;
1432:  if(!counterDiscrepancyExceedsThreshold(quantity,snapshot.quantity))return true;
1433:  const actual=Number(quantity),expected=Number(snapshot.quantity),message='أدخلت '+actual.toLocaleString('ar-EG')+' '+snapshot.unit+'، بينما الرصيد المتوقع '+expected.toLocaleString('ar-EG')+' '+snapshot.unit+'. هل تريد تأكيد هذا الفرق؟';
1434:  if(window.Swal?.fire){
1435:   const result=await window.Swal.fire({icon:'warning',title:'تنبيه فرق في الكمية',text:message,showCancelButton:true,confirmButtonText:'تأكيد وحفظ',cancelButtonText:'مراجعة الكمية',reverseButtons:true,focusCancel:true});
1436:   return !!result.isConfirmed;
1437:  }
1438:  return confirmCounterAction({icon:'warning',title:'تنبيه فرق في الكمية',text:message,showCancelButton:true,confirmButtonText:'تأكيد وحفظ',cancelButtonText:'مراجعة الكمية',reverseButtons:true,focusCancel:true});
1439: }
1440: 
1441: async function applyCounterLocation(locationId,{allowPendingBranch=false}={}){
1442:  const selected=locations.find(row=>row.id===locationId);if(!selected){toast('الرف المحدد غير متاح ضمن مواقع الجرد المصرح بها.',true);return false}
1443:  let siteId=selectedCounterSiteId||$('counterSite').value||'';
1444:  if(!siteId)siteId=counterSites.find(site=>counterIsDescendantOf(selected.id,site.id))?.id||'';
1445:  const branchUnresolved=!!pendingSiteIntakeId;
1446:  if(!siteId&&!allowPendingBranch&&!branchUnresolved){await showCounterBarcodeAlert('امسح باركود الفرع أولاً.','الفرع مطلوب','warning');return false}
1447:  if((siteId&&!counterIsDescendantOf(selected.id,siteId))||counterIsSiteLocation(selected)){toast('الرف غير تابع للفرع المحدد أو غير متاح ضمن إسنادك.',true);return false}
1448:  if(siteId){selectedCounterSiteId=siteId;$('counterSite').value=siteId;renderCounterShelves(selected.id)}
1449:  if((allLocations||[]).some(row=>row.parent_id===selected.id)){await showCounterBarcodeAlert('هذا مستوى تجميعي وليس رفاً نهائياً. امسح باركود الرف التابع له.','اختر رفاً نهائياً','warning');return false}
1450:  if(activeCounterShelfId&&activeCounterShelfId!==selected.id){$('location').value=activeCounterShelfId;updateCounterScanSequenceUI();toast('Finish Shelf before scanning or selecting another shelf.',true);return false}
1451:  if(product&&productLocationId&&productLocationId!==selected.id){$('location').value=productLocationId;const original=locations.find(row=>row.id===productLocationId);$('locationScanState').textContent=original?'الرف النشط: '+original.name+' · '+original.code:'يوجد صنف غير محفوظ على رف آخر';renderLocationNavigation();toast('يوجد صنف غير محفوظ على رف آخر. احفظه أو امسح المسودة قبل تغيير الرف.',true);return false}
1452:  $('location').value=selected.id;activeCounterShelfId=selected.id;if(product&&!productLocationId)productLocationId=selected.id;$('unifiedBarcode').value='';updateCounterScanSequenceUI();renderLocationNavigation();updateShelfCameraAvailability();await persistCounterDraft();await loadCounterExpectedBalance();toast('تم تحديد الرف: '+selected.name);return true;
1453: }
1454: 
1455: 
1456: 
1457: function buildCounterPendingIntakeQueueEvent(scanKind,scanCode,context={}){
1458:  const eventId=id(),countedAt=new Date().toISOString();
1459:  const args={p_intake_id:eventId,p_session_id:session.id,p_device_id:deviceId,p_scan_kind:scanKind,p_scan_code:String(scanCode||'').trim(),p_counted_at:countedAt};
1460:  for(const key of ['p_site_parent_location_id','p_site_location_id','p_site_intake_id','p_shelf_location_id','p_shelf_intake_id','p_product_id','p_quantity','p_unit','p_note'])args[key]=context[key]??null;
1461:  return {client_event_id:eventId,project_id:project.id,member_id:member.id,session_id:session.id,device_id:deviceId,scan_code:args.p_scan_code,entry_kind:'pending_intake',pending_intake_args:args,created_at:countedAt};
1462: }
1463: async function queuePendingIntake(scanKind,scanCode,context={}){
1464:  const event=buildCounterPendingIntakeQueueEvent(scanKind,scanCode,context);
1465:  await queuePut(event);await syncQueue();
1466:  const retained=(await queueAll()).some(row=>row.client_event_id===event.client_event_id);
1467:  return {id:event.client_event_id,queued:retained};
1468: }
1469: function renderPendingIntakeDraft(draft){
1470:  pendingIntakeDraft=draft;
1471:  const known=!!draft.product_id;
1472:  if(!known){
1473:   product={id:null,sku:null,barcode:draft.scan_code,name:'صنف غير معروف',base_unit:'',units:[],category:'غير مسجل'};
1474:   $('productName').textContent='صنف غير معروف';$('productMeta').textContent='الباركود '+(draft.scan_code||'—')+' · يحتاج استكمال إداري';
1475:   $('productUnit').textContent='وحدة ميدانية';$('productImage').removeAttribute('src');
1476:   $('productInfo').classList.add('cf-unknown-product');$('unitField').classList.add('hidden');$('pendingUnitField').classList.remove('hidden');
1477:   $('pendingIntakeUnit').value=draft.unit||'وحدة';
1478:  }else{
1479:   $('productInfo').classList.remove('cf-unknown-product');$('pendingUnitField').classList.add('hidden');$('unitField').classList.remove('hidden');
1480:  }
1481:  $('emptyProduct').classList.add('hidden');$('productInfo').classList.remove('hidden');
1482:  $('saveBtn').textContent='حفظ السجل المعلّق والمتابعة';$('saveBtn').classList.add('cf-pending-save');
1483:  updateCounterSaveState();
1484: }
1485: async function captureUnknownLocationBarcode(code,sequence){
1486:  if(sequence!==0&&sequence!==1)return false;
1487:  if(sequence===0){
1488:   const parent=session?.site_location_id||session?.branch_location_id||null;
1489:   const result=await queuePendingIntake('site',code,{p_site_parent_location_id:parent});
1490:   pendingSiteIntakeId=result.id;pendingShelfIntakeId=null;await persistCounterDraft();
1491:   toast(result.queued?'حُفظ طلب الموقع المجهول على الجهاز؛ ستتم مزامنته عند استقرار الاتصال.':'تم حفظ طلب الموقع المجهول وإرساله للمراجعة.');
1492:  }else{
1493:   const siteId=selectedCounterSiteId||$('counterSite').value||null,siteIntakeId=pendingSiteIntakeId||null;
1494:   if(!siteId&&!siteIntakeId){await showCounterBarcodeAlert('سياق الموقع غير متاح. امسح باركود الموقع أولاً.','الموقع مطلوب','warning');return false}
1495:   const result=await queuePendingIntake('shelf',code,{p_site_location_id:siteId,p_site_intake_id:siteIntakeId});
1496:   pendingShelfIntakeId=result.id;await persistCounterDraft();
1497:   toast(result.queued?'حُفظ طلب الرف المجهول على الجهاز؛ ستتم مزامنته عند استقرار الاتصال.':'تم حفظ طلب الرف المجهول وإرساله للمراجعة.');
1498:  }
1499:  $('unifiedBarcode').value='';clearCounterSmartSearch();updateCounterScanSequenceUI();renderLocationNavigation();
1500:  if(!stream)$('unifiedBarcode').focus();return true;
```

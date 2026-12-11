# Section 5: Shelf Evidence, Product Images & Location Resolution

**Line Range:** Lines 1201 to 1500 (Total: 300 lines)
**Purpose:** Contains shelf-photo handling, product-image resolution, and the location context and barcode intake helpers.
**Contents:**
- HTML IDs: `#quantityPrecisionHint`
- JavaScript functions: `shelfFileSizeLabel()`, `handleShelfImageSelection()`, `uploadShelfImage()`, `esc()`, `isCatalogProductImagePath()`, `isProjectProductImagePath()`, `safeExternalProductImageUrl()`, `resolveProductImageUrl()`, `showProductImage()`, `counterProductDecimalPrecision()`
- Supabase RPC calls: `count_get_counter_expected_balance`

---

## Verbatim Code

`````text
1201:  $('shelf-camera-preview').classList.add('hidden');$('shelf-upload-button').disabled=true;$('shelf-camera-status').textContent='';
1202:  updateShelfCameraAvailability();
1203: }
1204: function shelfFileSizeLabel(bytes){return bytes>=1048576?(bytes/1048576).toFixed(2)+' MiB':Math.ceil(bytes/1024)+' KiB'}
1205: function handleShelfImageSelection(event){
1206:  const file=event.target.files?.[0];if(!file)return;
1207:  const context=shelfCameraContext();
1208:  if(!context.ok){resetShelfPhotoDraft();toast(context.message,true);return;}
1209:  if(!Object.prototype.hasOwnProperty.call(SHELF_IMAGE_EXTENSIONS,file.type)){resetShelfPhotoDraft();toast('صيغة الصورة غير مدعومة. استخدم JPEG أو PNG أو WebP.',true);return;}
1210:  if(!Number.isFinite(file.size)||file.size<=0||file.size>SHELF_IMAGE_MAX_BYTES){resetShelfPhotoDraft();toast('حجم الصورة يجب أن يكون أكبر من صفر ولا يتجاوز 10 MiB.',true);return;}
1211:  if(shelfPreviewObjectUrl)URL.revokeObjectURL(shelfPreviewObjectUrl);
1212:  shelfImageFile=file;shelfImageContextSnapshot={projectId:context.projectId,sessionId:context.sessionId,memberId:context.memberId,locationId:context.locationId};
1213:  shelfPreviewObjectUrl=URL.createObjectURL(file);$('shelf-preview-image').src=shelfPreviewObjectUrl;
1214:  $('shelf-image-file-info').textContent=esc(file.name||'صورة الرف')+' · '+shelfFileSizeLabel(file.size)+' · '+esc(file.type);
1215:  $('shelf-camera-preview').classList.remove('hidden');$('shelf-upload-button').disabled=false;
1216:  $('shelf-camera-status').textContent='راجع الصورة قبل الحفظ. سيتم رفع الملف الأصلي دون ضغط أو إعادة تحجيم.';
1217:  updateShelfCameraAvailability();
1218: }
1219: async function uploadShelfImage(){
1220:  if(shelfUploadInProgress)return;
1221:  const context=shelfCameraContext();
1222:  if(!context.ok){toast(context.message,true);updateShelfCameraAvailability();return;}
1223:  const file=shelfImageFile,snapshot=shelfImageContextSnapshot;
1224:  if(!file||!snapshot){toast('التقط صورة الرف أولاً.',true);return;}
1225:  if(snapshot.projectId!==context.projectId||snapshot.sessionId!==context.sessionId||snapshot.memberId!==context.memberId||snapshot.locationId!==context.locationId){resetShelfPhotoDraft();toast('تغير المشروع أو الجلسة أو الموقع. التقط الصورة مرة أخرى بعد تحديد الموقع.',true);return;}
1226:  const extension=SHELF_IMAGE_EXTENSIONS[file.type];
1227:  if(!extension||file.size<=0||file.size>SHELF_IMAGE_MAX_BYTES){toast('ملف الصورة لم يعد صالحاً للرفع.',true);return;}
1228:  const fileName='shelf-'+Date.now()+'-'+crypto.randomUUID()+'.'+extension;
1229:  const storagePath=[context.projectId,context.sessionId,context.memberId,context.locationId,fileName].join('/');
1230:  const uploadButton=$('shelf-upload-button');
1231:  shelfUploadInProgress=true;uploadButton.disabled=true;uploadButton.textContent='جاري حفظ الصورة...';
1232:  $('shelf-camera-button').disabled=true;$('projectSwitch').disabled=true;$('location').disabled=true;
1233:  $('shelf-camera-status').textContent='جارٍ رفع الصورة الأصلية ثم تسجيل بياناتها للمراجعة.';
1234:  let uploaded=false;
1235:  try{
1236:   const {error:uploadError}=await sb.storage.from('shelf-images').upload(storagePath,file,{contentType:file.type,cacheControl:'3600',upsert:false});
1237:   if(uploadError)throw uploadError;uploaded=true;
1238:   const latest=shelfCameraContext();
1239:   if(!latest.ok||latest.projectId!==context.projectId||latest.sessionId!==context.sessionId||latest.memberId!==context.memberId||latest.locationId!==context.locationId){
1240:    const {error:cleanupError}=await sb.storage.from('shelf-images').remove([storagePath]);
1241:    if(cleanupError)console.error('Shelf image context-change cleanup failed',storagePath,cleanupError);else uploaded=false;
1242:    throw new Error('SHELF_IMAGE_CONTEXT_CHANGED');
1243:   }
1244:   const {error:recordError}=await sb.from('count_shelf_images').insert({
1245:    project_id:context.projectId,session_id:context.sessionId,member_id:context.memberId,location_id:context.locationId,
1246:    storage_path:storagePath,mime_type:file.type,size_bytes:file.size
1247:   });
1248:   if(recordError){
1249:    const {error:cleanupError}=await sb.storage.from('shelf-images').remove([storagePath]);
1250:    if(cleanupError)console.error('Shelf image rollback failed; retain this path for manual reconciliation:',storagePath,cleanupError);else uploaded=false;
1251:    throw recordError;
1252:   }
1253:   // Do not print public object URLs or storage paths to the browser console.
1254:   toast('تم حفظ صورة الرف وربطها بالمشروع والجلسة والموقع بنجاح.');resetShelfPhotoDraft();
1255:  }catch(error){
1256:   console.error('Shelf image upload failed',error,uploaded?{storagePath}:null);
1257:   $('shelf-camera-status').textContent=uploaded?'تعذر إكمال تسجيل الصورة؛ راجع سجل المتصفح قبل إعادة المحاولة.':'تعذر حفظ صورة الرف. راجع الاتصال وصلاحية الجلسة ثم أعد المحاولة.';
1258:   toast(error?.message==='SHELF_IMAGE_CONTEXT_CHANGED'?'تغير سياق الجرد أثناء الرفع؛ لم يتم اعتماد الصورة.':'تعذر حفظ الصورة. تحقق من الجلسة والاتصال.',true);
1259:  }finally{
1260:   shelfUploadInProgress=false;uploadButton.textContent='تأكيد وحفظ الصورة';$('projectSwitch').disabled=false;$('location').disabled=false;
1261:   updateShelfCameraAvailability();
1262:  }
1263: }
1264: 
1265: 
1266: function esc(s){return String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]))}
1267: const PRODUCT_IMAGE_FALLBACK='data:image/svg+xml,%3Csvg xmlns="http://www.w3.org/2000/svg" width="80" height="80"%3E%3Crect width="100%25" height="100%25" rx="12" fill="%23edf2f4"/%3E%3C/svg%3E';
1268: function isCatalogProductImagePath(reference,catalogProductId){
1269:  const value=String(reference??''),prefix='catalog/products/'+String(catalogProductId||'')+'/';
1270:  if(!catalogProductId||!value.startsWith(prefix))return false;
1271:  const filename=value.slice(prefix.length);
1272:  return /^[A-Za-z0-9][A-Za-z0-9._-]{0,180}$/.test(filename)&&/\.(jpg|jpeg|png)$/i.test(filename);
1273: }
1274: function isProjectProductImagePath(reference,projectId,catalogProductId=null){
1275:  const value=String(reference??''),prefix=String(projectId||'')+'/products/';
1276:  if(projectId&&value.startsWith(prefix)){
1277:   const filename=value.slice(prefix.length);
1278:   return /^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$/.test(filename)&&/\.(jpg|jpeg|png)$/i.test(filename);
1279:  }
1280:  return isCatalogProductImagePath(value,catalogProductId);
1281: }
1282: function safeExternalProductImageUrl(reference){
1283:  const value=String(reference??'').trim();
1284:  try{
1285:   const url=new URL(value);
1286:   if(url.protocol!=='https:'||!url.hostname||url.username||url.password||/[\\\s]/.test(value)
1287:      ||/\/storage\/v1\/object\/sign\//i.test(url.pathname)||url.searchParams.has('token')||url.searchParams.has('expiresIn'))return '';
1288:   return url.href;
1289:  }catch(_){return ''}
1290: }
1291: async function resolveProductImageUrl(reference,projectId,catalogProductId=null){
1292:  const externalUrl=safeExternalProductImageUrl(reference);
1293:  if(externalUrl)return externalUrl;
1294:  if(!isProjectProductImagePath(reference,projectId,catalogProductId))return '';
1295:  try{
1296:   const {data,error}=await sb.storage.from('counting-product-images').createSignedUrl(reference,3600);
1297:   if(error){console.warn('Counter product image signing failed',error);return ''}
1298:   return data?.signedUrl||'';
1299:  }catch(error){console.warn('Counter product image resolution failed',error);return ''}
1300: }
1301: async function showProductImage(reference,productId,projectId,catalogProductId=null){
1302:  const image=$('productImage');
1303:  image.onerror=()=>{image.onerror=null;image.src=PRODUCT_IMAGE_FALLBACK};
1304:  image.src=PRODUCT_IMAGE_FALLBACK;
1305:  image.alt='صورة '+String(product?.id===productId?(product.name||product.sku||'الصنف'):'الصنف');
1306:  const resolvedUrl=await resolveProductImageUrl(reference,projectId,catalogProductId);
1307:  if(!resolvedUrl||project?.id!==projectId||product?.id!==productId)return;
1308:  image.src=resolvedUrl;
1309: }
1310: function counterProductDecimalPrecision(product){
1311:  const units=Array.isArray(product?.units)?product.units:[],meta=units.find(row=>row&&typeof row==='object'&&row.__countflow_unit_meta===true);
1312:  const value=Number(meta?.decimal_precision);
1313:  if(Number.isInteger(value)&&value>=0&&value<=6)return value;
1314:  const unit=String(product?.base_unit||'').normalize('NFKC').trim().toLocaleLowerCase().replace(/[ًٌٍَُِّْـ]/g,'');
1315:  if(['each','ea','pc','pcs','piece','pieces','unit','units','عدد','قطعة','وحدة','حبة'].includes(unit))return 0;
1316:  return 3;
1317: }
1318: function counterProductQuantityStep(product){
1319:  const precision=counterProductDecimalPrecision(product);
1320:  return precision===0?'1':'0.'+'0'.repeat(Math.max(0,precision-1))+'1';
1321: }
1322: function applyCounterProductPrecision(product){
1323:  const precision=counterProductDecimalPrecision(product),input=$('quantity');
1324:  input.step=counterProductQuantityStep(product);input.inputMode='decimal';
1325:  let hint=$('quantityPrecisionHint');
1326:  if(!hint){hint=document.createElement('small');hint.id='quantityPrecisionHint';hint.className='muted';$('quantity').closest('.qty').insertAdjacentElement('afterend',hint);}
1327:  hint.textContent=precision===0?'هذا الصنف يُعد بأعداد صحيحة دون كسور.':'يسمح حتى '+precision+' منازل عشرية لهذا الصنف.';
1328: }
1329: 
1330: function counterUnitRows(product){
1331:  const base=String(product?.base_unit||'').trim(),rows=[{name:base,factor_to_base:1,isBase:true,barcode:String(product?.barcode||'').trim()}],seen=new Set([base.toLocaleLowerCase()]);
1332:  for(const unit of Array.isArray(product?.units)?product.units:[]){
1333:   if(!unit||typeof unit!=='object'||typeof unit.name!=='string')continue;
1334:   const name=unit.name.trim(),factor=Number(unit.factor_to_base??unit.conversion_factor??unit.factor);
1335:   if(!name||!Number.isFinite(factor)||factor<=0||factor>1000000000||seen.has(name.toLocaleLowerCase()))continue;
1336:   seen.add(name.toLocaleLowerCase());rows.push({name,factor_to_base:factor,barcode:String(unit.barcode||'').trim()});
1337:  }
1338:  return rows;
1339: }
1340: function counterQuantityToBaseUnit(row,item){
1341:  const quantity=Number(row?.quantity),enteredUnit=String(row?.unit||'').trim().toLocaleLowerCase();
1342:  if(!item?.base_unit||!Number.isFinite(quantity)||quantity<0||!enteredUnit)return null;
1343:  const selected=counterUnitRows(item).find(unit=>unit.name.toLocaleLowerCase()===enteredUnit);
1344:  if(!selected)return null;
1345:  const baseQuantity=quantity*selected.factor_to_base;
1346:  if(!Number.isFinite(baseQuantity)||baseQuantity<0)return null;
1347:  return {unit:item.base_unit,quantity:baseQuantity};
1348: }
1349: function counterUnitByBarcode(product,code){
1350:  const normalized=String(code||'').trim().toLocaleLowerCase();
1351:  if(!normalized)return null;
1352:  return counterUnitRows(product).find(unit=>!unit.isBase&&unit.barcode&&unit.barcode.toLocaleLowerCase()===normalized)||null;
1353: }
1354: function renderCounterProductUnits(product,selectedUnit=null){
1355:  const rows=counterUnitRows(product),select=$('unit');
1356:  select.innerHTML=rows.map(unit=>{
1357:   const label=unit.isBase
1358:    ?unit.name+' — الوحدة الأساسية'+(unit.barcode?' · باركود: '+unit.barcode:'')
1359:    :unit.name+' — 1 '+unit.name+' = '+unit.factor_to_base+' '+product.base_unit+(unit.barcode?' · باركود: '+unit.barcode:'');
1360:   return '<option value="'+esc(unit.name)+'" '+(unit.name===selectedUnit?'selected':'')+'>'+esc(label)+'</option>';
1361:  }).join('');
1362:  const selected=fastMode?product.base_unit:(rows.some(unit=>unit.name===selectedUnit)?selectedUnit:product.base_unit);
1363:  select.value=selected;select.disabled=!!(fastMode||rows.length<=1||!session||session.status!=='active'||member?.status!=='active'||localPaused);
1364:  updateCounterUnitHint(product);select.onchange=()=>updateCounterUnitHint(product);updateCounterFastScanUI(product);
1365: }
1366: function updateCounterUnitHint(product){
1367:  const unit=$('unit').value,selected=counterUnitRows(product).find(item=>item.name===unit),hint=$('unitConversionHint');
1368:  if(!hint)return;
1369:  hint.textContent=selected&&!selected.isBase
1370:   ?'1 '+selected.name+' = '+selected.factor_to_base+' '+product.base_unit+(selected.barcode?' · باركود الوحدة: '+selected.barcode:'')+'؛ يحسب الخادم التحويل عند الحفظ.'
1371:   :'الوحدة الأساسية: '+product.base_unit+(selected?.barcode?' · الباركود الأساسي: '+selected.barcode:'')+'؛ تسجل الكمية كما أدخلتها دون تحويل داخل الجهاز.';
1372: }
1373: function updateCounterFastScanUI(item=product){
1374:  const enabled=!!fastMode,toggle=$('fastMode'),badge=$('fastModeBadge'),hint=$('fastModeHint'),field=$('unitField'),select=$('unit');
1375:  if(toggle)toggle.checked=enabled;
1376:  if(badge){badge.dataset.mode=enabled?'on':'off';badge.textContent=enabled?'ON · BASE UNIT ONLY':'OFF · UNIT SELECTION';}
1377:  if(field)field.classList.toggle('hidden',enabled);
1378:  if(select){
1379:   const rows=item?counterUnitRows(item):[];
1380:   if(enabled&&item?.base_unit)select.value=item.base_unit;
1381:   select.disabled=!!(enabled||!item||rows.length<=1||!session||session.status!=='active'||member?.status!=='active'||localPaused);
1382:  }
1383:  if(hint)hint.textContent=enabled
1384:   ?'العد بالوحدة الأساسية؛ الوحدات الأخرى من «سجلي».'
1385:   :'الوضع الاختياري: اختر وحدة مسجلة لهذا العد؛ وتظل «سجلي» متاحة لتصحيح الكميات لاحقاً.';
1386:  return enabled;
1387: }
1388: async function handleCounterFastModeChange(){
1389:  const requested=!!$('fastMode')?.checked,base=String(product?.base_unit||'').trim(),selected=String($('unit')?.value||'').trim();
1390:  if(requested&&product&&selected&&base&&selected.toLocaleLowerCase()!==base.toLocaleLowerCase()){
1391:   fastMode=false;$('fastMode').checked=false;updateCounterFastScanUI(product);
1392:   await showCounterBarcodeAlert('Save or clear the current alternative-unit draft, or select its base unit, before enabling Fast Scan. The current quantity was not converted.','Finish current unit first','warning');
1393:   return false;
1394:  }
1395:  fastMode=requested;
1396:  if(product)renderCounterProductUnits(product,fastMode?product.base_unit:$('unit').value);
1397:  updateCounterFastScanUI(product);await persistCounterDraft();
1398:  if(product)await loadCounterExpectedBalance();
1399:  return true;
1400: }
1401: function counterExpectedQuantityInSelectedUnit(row,item,selectedUnitName){
1402:  if(!row||!item||row.expected_quantity==null)return null;
1403:  const units=counterUnitRows(item),expectedUnit=units.find(unit=>unit.name.toLocaleLowerCase()===String(row.unit||'').trim().toLocaleLowerCase()),selectedUnit=units.find(unit=>unit.name===selectedUnitName);
1404:  if(!expectedUnit||!selectedUnit)return null;
1405:  const quantity=Number(row.expected_quantity);
1406:  if(!Number.isFinite(quantity)||quantity<0)return null;
1407:  const converted=quantity*expectedUnit.factor_to_base/selectedUnit.factor_to_base;
1408:  const precision=counterProductDecimalPrecision(item),scaled=converted*Math.pow(10,precision);
1409:  if(!Number.isFinite(converted)||Math.abs(scaled-Math.round(scaled))>1e-7)return null;
1410:  return converted;
1411: }
1412: function counterDiscrepancyExceedsThreshold(actual,expected){
1413:  const a=Number(actual),e=Number(expected);
1414:  if(!Number.isFinite(a)||!Number.isFinite(e)||a<0||e<0)return false;
1415:  return e===0?a>0:Math.abs(a-e)>Math.abs(e)*0.2;
1416: }
1417: async function loadCounterExpectedBalance(){
1418:  const request=++expectedRequestSeq,requestedProduct=product?.id||null,requestedLocation=$('location').value||null,requestedUnit=$('unit').value||null,requestedSession=session?.id||null;
1419:  expectedSnapshot=null;$('expectedPanel').classList.add('hidden');$('expectedValue').textContent='—';
1420:  if(!session||session.status!=='active'||!session.show_expected_quantity||!product||activeRecountTask||!requestedLocation||!deviceReady||localPaused)return;
1421:  const {data,error}=await sb.rpc('count_get_counter_expected_balance',{
1422:   p_session_id:requestedSession,p_product_id:requestedProduct,p_location_id:requestedLocation,p_device_id:deviceId
1423:  });
1424:  if(request!==expectedRequestSeq||product?.id!==requestedProduct||$('location').value!==requestedLocation||$('unit').value!==requestedUnit||session?.id!==requestedSession)return;
1425:  if(error){console.warn('Counter expected balance lookup failed',error);return}
1426:  const row=Array.isArray(data)?data[0]:data;
1427:  if(!row)return;
1428:  const quantity=counterExpectedQuantityInSelectedUnit(row,product,requestedUnit);
1429:  if(quantity===null)return;
1430:  expectedSnapshot={quantity,unit:requestedUnit,source_unit:row.unit,product_id:requestedProduct,location_id:requestedLocation,session_id:requestedSession};
1431:  $('expectedValue').textContent=quantity.toLocaleString('ar-EG',{maximumFractionDigits:6})+' '+requestedUnit;
1432:  $('expectedPanel').classList.remove('hidden');
1433: }
1434: function clearCounterExpectedBalance(){expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel')?.classList.add('hidden');$('expectedValue').textContent='—'}
1435: async function confirmCounterDiscrepancy(quantity){
1436:  const snapshot=expectedSnapshot;
1437:  if(!snapshot||snapshot.product_id!==product?.id||snapshot.location_id!==$('location').value||snapshot.session_id!==session?.id||snapshot.unit!==$('unit').value)return true;
1438:  if(!counterDiscrepancyExceedsThreshold(quantity,snapshot.quantity))return true;
1439:  const actual=Number(quantity),expected=Number(snapshot.quantity),message='أدخلت '+actual.toLocaleString('ar-EG')+' '+snapshot.unit+'، بينما الرصيد المتوقع '+expected.toLocaleString('ar-EG')+' '+snapshot.unit+'. هل تريد تأكيد هذا الفرق؟';
1440:  if(window.Swal?.fire){
1441:   const result=await window.Swal.fire({icon:'warning',title:'تنبيه فرق في الكمية',text:message,showCancelButton:true,confirmButtonText:'تأكيد وحفظ',cancelButtonText:'مراجعة الكمية',reverseButtons:true,focusCancel:true});
1442:   return !!result.isConfirmed;
1443:  }
1444:  return confirmCounterAction({icon:'warning',title:'تنبيه فرق في الكمية',text:message,showCancelButton:true,confirmButtonText:'تأكيد وحفظ',cancelButtonText:'مراجعة الكمية',reverseButtons:true,focusCancel:true});
1445: }
1446: 
1447: async function applyCounterLocation(locationId,{allowPendingBranch=false}={}){
1448:  const selected=locations.find(row=>row.id===locationId);if(!selected){toast('الرف المحدد غير متاح ضمن مواقع الجرد المصرح بها.',true);return false}
1449:  let siteId=selectedCounterSiteId||$('counterSite').value||'';
1450:  if(!siteId)siteId=counterSites.find(site=>counterIsDescendantOf(selected.id,site.id))?.id||'';
1451:  const branchUnresolved=!!pendingSiteIntakeId;
1452:  if(!siteId&&!allowPendingBranch&&!branchUnresolved){await showCounterBarcodeAlert('امسح باركود الفرع أولاً.','الفرع مطلوب','warning');return false}
1453:  if((siteId&&!counterIsDescendantOf(selected.id,siteId))||counterIsSiteLocation(selected)){toast('الرف غير تابع للفرع المحدد أو غير متاح ضمن إسنادك.',true);return false}
1454:  if(siteId){selectedCounterSiteId=siteId;$('counterSite').value=siteId;renderCounterShelves(selected.id)}
1455:  if((allLocations||[]).some(row=>row.parent_id===selected.id)){await showCounterBarcodeAlert('هذا مستوى تجميعي وليس رفاً نهائياً. امسح باركود الرف التابع له.','اختر رفاً نهائياً','warning');return false}
1456:  if(activeCounterShelfId&&activeCounterShelfId!==selected.id){$('location').value=activeCounterShelfId;updateCounterScanSequenceUI();toast('Finish Shelf before scanning or selecting another shelf.',true);return false}
1457:  if(product&&productLocationId&&productLocationId!==selected.id){$('location').value=productLocationId;const original=locations.find(row=>row.id===productLocationId);$('locationScanState').textContent=original?'الرف النشط: '+original.name+' · '+original.code:'يوجد صنف غير محفوظ على رف آخر';renderLocationNavigation();toast('يوجد صنف غير محفوظ على رف آخر. احفظه أو امسح المسودة قبل تغيير الرف.',true);return false}
1458:  $('location').value=selected.id;activeCounterShelfId=selected.id;$('shelfBarcodeInput').value=selected.code||selected.name||'';if(product&&!productLocationId)productLocationId=selected.id;$('itemBarcodeInput').value='';updateCounterScanSequenceUI();renderLocationNavigation();updateShelfCameraAvailability();await persistCounterDraft();await loadCounterExpectedBalance();toast('تم تحديد الرف: '+selected.name);return true;
1459: }
1460: 
1461: 
1462: 
1463: function buildCounterPendingIntakeQueueEvent(scanKind,scanCode,context={}){
1464:  const eventId=id(),countedAt=new Date().toISOString();
1465:  const args={p_intake_id:eventId,p_session_id:session.id,p_device_id:deviceId,p_scan_kind:scanKind,p_scan_code:String(scanCode||'').trim(),p_counted_at:countedAt};
1466:  for(const key of ['p_site_parent_location_id','p_site_location_id','p_site_intake_id','p_shelf_location_id','p_shelf_intake_id','p_product_id','p_quantity','p_unit','p_note'])args[key]=context[key]??null;
1467:  return {client_event_id:eventId,project_id:project.id,member_id:member.id,session_id:session.id,device_id:deviceId,scan_code:args.p_scan_code,entry_kind:'pending_intake',pending_intake_args:args,created_at:countedAt};
1468: }
1469: async function queuePendingIntake(scanKind,scanCode,context={}){
1470:  const event=buildCounterPendingIntakeQueueEvent(scanKind,scanCode,context);
1471:  await queuePut(event);await syncQueue();
1472:  const retained=(await queueAll()).some(row=>row.client_event_id===event.client_event_id);
1473:  return {id:event.client_event_id,queued:retained};
1474: }
1475: function renderPendingIntakeDraft(draft){
1476:  pendingIntakeDraft=draft;
1477:  const known=!!draft.product_id;
1478:  if(!known){
1479:   product={id:null,sku:null,barcode:draft.scan_code,name:'صنف غير معروف',base_unit:'',units:[],category:'غير مسجل'};
1480:   $('productName').textContent='صنف غير معروف';$('productMeta').textContent='الباركود '+(draft.scan_code||'—')+' · يحتاج استكمال إداري';
1481:   $('productUnit').textContent='وحدة ميدانية';$('productImage').removeAttribute('src');
1482:   $('productInfo').classList.add('cf-unknown-product');$('unitField').classList.add('hidden');$('pendingUnitField').classList.remove('hidden');
1483:   $('pendingIntakeUnit').value=draft.unit||'وحدة';
1484:  }else{
1485:   $('productInfo').classList.remove('cf-unknown-product');$('pendingUnitField').classList.add('hidden');$('unitField').classList.remove('hidden');
1486:  }
1487:  $('emptyProduct').classList.add('hidden');$('productInfo').classList.remove('hidden');
1488:  $('saveBtn').textContent='حفظ السجل المعلّق والمتابعة';$('saveBtn').classList.add('cf-pending-save');
1489:  updateCounterSaveState();
1490: }
1491: async function captureUnknownLocationBarcode(code,sequence){
1492:  if(sequence!==0&&sequence!==1)return false;
1493:  if(sequence===0){
1494:   const parent=session?.site_location_id||session?.branch_location_id||null;
1495:   const result=await queuePendingIntake('site',code,{p_site_parent_location_id:parent});
1496:   pendingSiteIntakeId=result.id;pendingShelfIntakeId=null;await persistCounterDraft();
1497:   toast(result.queued?'حُفظ طلب الموقع المجهول على الجهاز؛ ستتم مزامنته عند استقرار الاتصال.':'تم حفظ طلب الموقع المجهول وإرساله للمراجعة.');
1498:  }else{
1499:   const siteId=selectedCounterSiteId||$('counterSite').value||null,siteIntakeId=pendingSiteIntakeId||null;
1500:   if(!siteId&&!siteIntakeId){await showCounterBarcodeAlert('سياق الموقع غير متاح. امسح باركود الموقع أولاً.','الموقع مطلوب','warning');return false}
`````

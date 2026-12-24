Section 5: Data Access, Workflow & User Interactions
Line Range: Lines 1201 to 1500 (Total: 300 lines)
Purpose: Contains the verbatim source lines 1201–1500 from countflow.html, preserving their original order.
Contents:
- HTML/CSS/JavaScript source in this contiguous range
- CSS classes/selectors: units, name, base_unit, barcode, value, classList, unit, Swal, code, score-a, index-b, sku
- JavaScript functions: counterUnitRows, counterQuantityToBaseUnit, counterUnitByBarcode, renderCounterProductUnits, updateCounterUnitHint, counterExpectedQuantityInSelectedUnit, counterDiscrepancyExceedsThreshold, loadCounterExpectedBalance, clearCounterExpectedBalance, confirmCounterDiscrepancy, applyCounterLocation, findLocation

Verbatim Code
```text
1201: }
1202: 
1203: function counterUnitRows(product){
1204:  const base=String(product?.base_unit||'').trim(),rows=[{name:base,factor_to_base:1,isBase:true,barcode:String(product?.barcode||'').trim()}],seen=new Set([base.toLocaleLowerCase()]);
1205:  for(const unit of Array.isArray(product?.units)?product.units:[]){
1206:   if(!unit||typeof unit!=='object'||typeof unit.name!=='string')continue;
1207:   const name=unit.name.trim(),factor=Number(unit.factor_to_base??unit.conversion_factor??unit.factor);
1208:   if(!name||!Number.isFinite(factor)||factor<=0||factor>1000000000||seen.has(name.toLocaleLowerCase()))continue;
1209:   seen.add(name.toLocaleLowerCase());rows.push({name,factor_to_base:factor,barcode:String(unit.barcode||'').trim()});
1210:  }
1211:  return rows;
1212: }
1213: function counterQuantityToBaseUnit(row,item){
1214:  const quantity=Number(row?.quantity),enteredUnit=String(row?.unit||'').trim().toLocaleLowerCase();
1215:  if(!item?.base_unit||!Number.isFinite(quantity)||quantity<0||!enteredUnit)return null;
1216:  const selected=counterUnitRows(item).find(unit=>unit.name.toLocaleLowerCase()===enteredUnit);
1217:  if(!selected)return null;
1218:  const baseQuantity=quantity*selected.factor_to_base;
1219:  if(!Number.isFinite(baseQuantity)||baseQuantity<0)return null;
1220:  return {unit:item.base_unit,quantity:baseQuantity};
1221: }
1222: function counterUnitByBarcode(product,code){
1223:  const normalized=String(code||'').trim().toLocaleLowerCase();
1224:  if(!normalized)return null;
1225:  return counterUnitRows(product).find(unit=>!unit.isBase&&unit.barcode&&unit.barcode.toLocaleLowerCase()===normalized)||null;
1226: }
1227: function renderCounterProductUnits(product,selectedUnit=null){
1228:  const rows=counterUnitRows(product),select=$('unit');
1229:  select.innerHTML=rows.map(unit=>{
1230:   const label=unit.isBase
1231:    ?unit.name+' — الوحدة الأساسية'+(unit.barcode?' · باركود: '+unit.barcode:'')
1232:    :unit.name+' — 1 '+unit.name+' = '+unit.factor_to_base+' '+product.base_unit+(unit.barcode?' · باركود: '+unit.barcode:'');
1233:   return '<option value="'+esc(unit.name)+'" '+(unit.name===selectedUnit?'selected':'')+'>'+esc(label)+'</option>';
1234:  }).join('');
1235:  if(!selectedUnit||!rows.some(unit=>unit.name===selectedUnit))select.value=product.base_unit;
1236:  updateCounterUnitHint(product);
1237:  select.onchange=()=>updateCounterUnitHint(product);
1238: }
1239: function updateCounterUnitHint(product){
1240:  const unit=$('unit').value,selected=counterUnitRows(product).find(item=>item.name===unit),hint=$('unitConversionHint');
1241:  if(!hint)return;
1242:  hint.textContent=selected&&!selected.isBase
1243:   ?'1 '+selected.name+' = '+selected.factor_to_base+' '+product.base_unit+(selected.barcode?' · باركود الوحدة: '+selected.barcode:'')+'؛ يحسب الخادم التحويل عند الحفظ.'
1244:   :'الوحدة الأساسية: '+product.base_unit+(selected?.barcode?' · الباركود الأساسي: '+selected.barcode:'')+'؛ تسجل الكمية كما أدخلتها دون تحويل داخل الجهاز.';
1245: }
1246: function counterExpectedQuantityInSelectedUnit(row,item,selectedUnitName){
1247:  if(!row||!item||row.expected_quantity==null)return null;
1248:  const units=counterUnitRows(item),expectedUnit=units.find(unit=>unit.name.toLocaleLowerCase()===String(row.unit||'').trim().toLocaleLowerCase()),selectedUnit=units.find(unit=>unit.name===selectedUnitName);
1249:  if(!expectedUnit||!selectedUnit)return null;
1250:  const quantity=Number(row.expected_quantity);
1251:  if(!Number.isFinite(quantity)||quantity<0)return null;
1252:  const converted=quantity*expectedUnit.factor_to_base/selectedUnit.factor_to_base;
1253:  const precision=counterProductDecimalPrecision(item),scaled=converted*Math.pow(10,precision);
1254:  if(!Number.isFinite(converted)||Math.abs(scaled-Math.round(scaled))>1e-7)return null;
1255:  return converted;
1256: }
1257: function counterDiscrepancyExceedsThreshold(actual,expected){
1258:  const a=Number(actual),e=Number(expected);
1259:  if(!Number.isFinite(a)||!Number.isFinite(e)||a<0||e<0)return false;
1260:  return e===0?a>0:Math.abs(a-e)>Math.abs(e)*0.2;
1261: }
1262: async function loadCounterExpectedBalance(){
1263:  const request=++expectedRequestSeq,requestedProduct=product?.id||null,requestedLocation=$('location').value||null,requestedUnit=$('unit').value||null,requestedSession=session?.id||null;
1264:  expectedSnapshot=null;$('expectedPanel').classList.add('hidden');$('expectedValue').textContent='—';
1265:  if(!session||session.status!=='active'||!session.show_expected_quantity||!product||activeRecountTask||!requestedLocation||!deviceReady||localPaused)return;
1266:  const {data,error}=await sb.rpc('count_get_counter_expected_balance',{
1267:   p_session_id:requestedSession,p_product_id:requestedProduct,p_location_id:requestedLocation,p_device_id:deviceId
1268:  });
1269:  if(request!==expectedRequestSeq||product?.id!==requestedProduct||$('location').value!==requestedLocation||$('unit').value!==requestedUnit||session?.id!==requestedSession)return;
1270:  if(error){console.warn('Counter expected balance lookup failed',error);return}
1271:  const row=Array.isArray(data)?data[0]:data;
1272:  if(!row)return;
1273:  const quantity=counterExpectedQuantityInSelectedUnit(row,product,requestedUnit);
1274:  if(quantity===null)return;
1275:  expectedSnapshot={quantity,unit:requestedUnit,source_unit:row.unit,product_id:requestedProduct,location_id:requestedLocation,session_id:requestedSession};
1276:  $('expectedValue').textContent=quantity.toLocaleString('ar-EG',{maximumFractionDigits:6})+' '+requestedUnit;
1277:  $('expectedPanel').classList.remove('hidden');
1278: }
1279: function clearCounterExpectedBalance(){expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel')?.classList.add('hidden');$('expectedValue').textContent='—'}
1280: async function confirmCounterDiscrepancy(quantity){
1281:  const snapshot=expectedSnapshot;
1282:  if(!snapshot||snapshot.product_id!==product?.id||snapshot.location_id!==$('location').value||snapshot.session_id!==session?.id||snapshot.unit!==$('unit').value)return true;
1283:  if(!counterDiscrepancyExceedsThreshold(quantity,snapshot.quantity))return true;
1284:  const actual=Number(quantity),expected=Number(snapshot.quantity),message='أدخلت '+actual.toLocaleString('ar-EG')+' '+snapshot.unit+'، بينما الرصيد المتوقع '+expected.toLocaleString('ar-EG')+' '+snapshot.unit+'. هل تريد تأكيد هذا الفرق؟';
1285:  if(window.Swal?.fire){
1286:   const result=await window.Swal.fire({icon:'warning',title:'تنبيه فرق في الكمية',text:message,showCancelButton:true,confirmButtonText:'تأكيد وحفظ',cancelButtonText:'مراجعة الكمية',reverseButtons:true,focusCancel:true});
1287:   return !!result.isConfirmed;
1288:  }
1289:  return confirmCounterAction({icon:'warning',title:'تنبيه فرق في الكمية',text:message,showCancelButton:true,confirmButtonText:'تأكيد وحفظ',cancelButtonText:'مراجعة الكمية',reverseButtons:true,focusCancel:true});
1290: }
1291: async function applyCounterLocation(locationId){
1292:  const selected=locations.find(row=>row.id===locationId);
1293:  if(!selected){toast('الموقع المحدد غير متاح ضمن مواقع الجرد المصرح بها.',true);return false}
1294:  if(product&&productLocationId&&productLocationId!==selected.id){
1295:   $('location').value=productLocationId;
1296:   const original=locations.find(row=>row.id===productLocationId);
1297:   $('locationBarcode').value=original?.code||'';
1298:   $('locationScanState').textContent=original?'الموقع النشط: '+original.name+' · '+original.code:'يوجد صنف غير محفوظ على موقع آخر';
1299:   renderLocationNavigation();
1300:   toast('يوجد صنف غير محفوظ على موقع آخر. احفظه أو امسح المسودة قبل تغيير الموقع.',true);
1301:   return false;
1302:  }
1303:  $('location').value=selected.id;
1304:  if(product&&!productLocationId)productLocationId=selected.id;
1305:  $('locationBarcode').value=selected.code||'';
1306:  $('locationScanState').textContent='الموقع النشط: '+selected.name+' · '+selected.code;
1307:  renderLocationNavigation();updateShelfCameraAvailability();
1308:  await persistCounterDraft();await loadCounterExpectedBalance();await renderCounterCart();
1309:  toast('تم تحديد موقع الجرد: '+selected.name);
1310:  return true;
1311: }
1312: async function findLocation(){
1313:  if(!session||session.status!=='active'||member?.status!=='active'){toast('يظهر المسح بعد بدء العملية واعتماد عضويتك.',true);return}
1314:  const code=$('locationBarcode').value.trim();if(!code)return;
1315:  const normalized=code.toLocaleLowerCase(),matches=(locations||[]).filter(row=>String(row.code||'').trim().toLocaleLowerCase()===normalized);
1316:  if(!matches.length){$('locationScanState').textContent='لم يتم العثور على هذا الموقع. تحقق من الكود أو اطلب من المشرف إسناد الموقع.';toast('كود الموقع غير معروف ضمن المواقع المسموح بها؛ استخدم كوداً صحيحاً.',true);return}
1317:  if(matches.length>1){$('locationScanState').textContent='كود الموقع غير فريد ضمن نطاقك. أوقف المسح واطلب تصحيح ترميز المواقع.';toast('كود الموقع مكرر؛ لن نختار موقعاً بالتخمين.',true);return}
1318:  await applyCounterLocation(matches[0].id);
1319:  if(!stream)$('barcode').focus();
1320: }
1321: function counterSearchTokens(value){
1322:  const source=String(value??'').normalize('NFKC');
1323:  const tokens=source.match(/[\p{L}\p{N}]+/gu)||[];
1324:  return [...new Set(tokens.map(token=>token.toLocaleLowerCase()))].filter(token=>Array.from(token).length>=2).slice(0,6);
1325: }
1326: function buildCounterSearchTsQuery(value){
1327:  return counterSearchTokens(value).map(token=>token.replace(/[^\p{L}\p{N}]/gu,'')).filter(token=>Array.from(token).length>=2).map(token=>token+':*').join(' & ');
1328: }
1329: function normalizeCounterSearchText(value){
1330:  return String(value??'').normalize('NFKC').toLocaleLowerCase()
1331:   .replace(/[\u064B-\u065F\u0670\u0640]/gu,'')
1332:   .replace(/[أإآٱ]/gu,'ا').replace(/ى/gu,'ي').replace(/ة/gu,'ه')
1333:   .replace(/[^\p{L}\p{N}]+/gu,' ').trim();
1334: }
1335: function rankCounterSearchProducts(rows,query){
1336:  const normalizedQuery=normalizeCounterSearchText(query),tokens=counterSearchTokens(query).map(normalizeCounterSearchText).filter(Boolean);
1337:  return (rows||[]).map((row,index)=>{
1338:   const name=normalizeCounterSearchText(row?.name),sku=normalizeCounterSearchText(row?.sku),barcode=normalizeCounterSearchText(row?.barcode);
1339:   const fields=[name,sku,barcode].filter(Boolean),words=fields.flatMap(field=>field.split(' '));
1340:   let score=0;
1341:   if(normalizedQuery&&(sku===normalizedQuery||barcode===normalizedQuery))score+=180;
1342:   if(normalizedQuery&&name===normalizedQuery)score+=160;
1343:   if(normalizedQuery&&[name,sku,barcode].some(field=>field.startsWith(normalizedQuery)))score+=80;
1344:   for(const token of tokens){
1345:    if(barcode.split(' ').some(word=>word.startsWith(token)))score+=32;
1346:    else if(sku.split(' ').some(word=>word.startsWith(token)))score+=24;
1347:    else if(name.split(' ').some(word=>word.startsWith(token)))score+=16;
1348:    else if(words.some(word=>word.includes(token)))score+=5;
1349:   }
1350:   return {row,score,index};
1351:  }).sort((a,b)=>b.score-a.score||String(a.row?.name||'').localeCompare(String(b.row?.name||''),'ar')||a.index-b.index).map(item=>item.row);
1352: }
1353: function clearCounterSmartSearch(){
1354:  if(counterSearchTimer){clearTimeout(counterSearchTimer);counterSearchTimer=null}
1355:  counterSearchRequestSeq++;counterSearchMatches=[];
1356:  const box=$('productSearchResults'),status=$('productSearchStatus'),input=$('barcode');
1357:  if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','false')}
1358:  if(status){status.textContent='';status.classList.add('hidden')}
1359:  if(input)input.setAttribute('aria-expanded','false');
1360: }
1361: function renderCounterSmartSearch(rows){
1362:  const box=$('productSearchResults'),status=$('productSearchStatus');
1363:  if(!box||!status)return;
1364:  counterSearchMatches=rows||[];
1365:  box.innerHTML=counterSearchMatches.map(row=>{
1366:   const name=row.name||row.sku||row.barcode||'صنف بدون اسم';
1367:   const meta=[row.sku?'SKU: '+row.sku:'',row.barcode?'باركود: '+row.barcode:'',row.category||''].filter(Boolean).join(' · ');
1368:   return '<button type="button" class="counter-search-result" data-product-search-id="'+esc(row.id)+'" aria-label="اختيار '+esc(name)+'"><span class="counter-search-result-main"><strong>'+esc(name)+'</strong><small>'+esc(meta||'لا توجد بيانات إضافية')+'</small></span><span class="tag counter-search-result-unit">'+esc(row.base_unit||'وحدة')+'</span></button>';
1369:  }).join('');
1370:  const hasRows=counterSearchMatches.length>0;
1371:  box.classList.toggle('hidden',!hasRows);box.setAttribute('aria-busy','false');
1372:  $('barcode').setAttribute('aria-expanded',String(hasRows));
1373:  status.textContent=hasRows?'نتائج مطابقة: '+counterSearchMatches.length.toLocaleString('ar-EG'):'لا توجد أصناف مطابقة';
1374:  status.classList.remove('hidden');
1375: }
1376: async function runCounterSmartSearch(value,{quiet=false,requestSeq=null}={}){
1377:  const sequence=requestSeq===null?++counterSearchRequestSeq:requestSeq;
1378:  if(sequence!==counterSearchRequestSeq)return [];
1379:  const query=String(value||'').trim(),tsQuery=buildCounterSearchTsQuery(query);
1380:  const box=$('productSearchResults'),status=$('productSearchStatus');
1381:  if(!tsQuery||!session||session.status!=='active'||member?.status!=='active'||!project||product||(!activeRecountTask&&!$('location').value)){
1382:   if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','false')}
1383:   if(status){status.textContent='';status.classList.add('hidden')}
1384:   $('barcode').setAttribute('aria-expanded','false');
1385:   return [];
1386:  }
1387:  const projectId=project.id,sessionId=session.id,memberId=member.id,started=performance.now();
1388:  if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','true')}
1389:  if(status){status.textContent='جارٍ البحث عن الأصناف…';status.classList.remove('hidden')}
1390:  try{
1391:   const {data,error}=await sb.from('count_products')
1392:    .select('id,sku,barcode,name,category,base_unit,units,image_url,catalog_product_id')
1393:    .eq('project_id',projectId).eq('is_active',true)
1394:    .textSearch('search_text',tsQuery,{config:'simple'}).limit(20);
1395:   if(sequence!==counterSearchRequestSeq||project?.id!==projectId||session?.id!==sessionId||member?.id!==memberId||product)return [];
1396:   if(error)throw error;
1397:   const rows=rankCounterSearchProducts(data||[],query);
1398:   $('latency').textContent=Math.round(performance.now()-started)+'ms';
1399:   renderCounterSmartSearch(rows);
1400:   return rows;
1401:  }catch(error){
1402:   if(sequence!==counterSearchRequestSeq||project?.id!==projectId||session?.id!==sessionId||member?.id!==memberId)return [];
1403:   console.warn('Counter smart product search failed',error);
1404:   if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','false')}
1405:   $('barcode').setAttribute('aria-expanded','false');
1406:   if(status){status.textContent='تعذر إكمال البحث عن الأصناف. أعد المحاولة.';status.classList.remove('hidden')}
1407:   if(!quiet)toast('تعذر البحث عن اسم الصنف حالياً. تحقق من الاتصال ثم أعد المحاولة.',true);
1408:   return [];
1409:  }
1410: }
1411: function scheduleCounterSmartSearch(){
1412:  if(counterSearchTimer){clearTimeout(counterSearchTimer);counterSearchTimer=null}
1413:  const sequence=++counterSearchRequestSeq,query=$('barcode').value.trim();
1414:  counterSearchMatches=[];
1415:  const box=$('productSearchResults'),status=$('productSearchStatus');
1416:  if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','false')}
1417:  if(status){status.textContent='';status.classList.add('hidden')}
1418:  $('barcode').setAttribute('aria-expanded','false');
1419:  if(!query||counterSearchTokens(query).length===0||!session||session.status!=='active'||member?.status!=='active'||!project||product||(!activeRecountTask&&!$('location').value))return;
1420:  counterSearchTimer=setTimeout(()=>{counterSearchTimer=null;runCounterSmartSearch(query,{quiet:true,requestSeq:sequence})},260);
1421: }
1422: async function activateCounterProduct(matched,matchedUnit=null,scanCode=null,isCurrent=()=>true){
1423:  if(!matched||!isCurrent())return false;
1424:  clearCounterSmartSearch();
1425:  product=matched;productLocationId=$('location').value||null;expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');
1426:  counterCartProducts[product.id]=product;scannedProductCode=scanCode||null;applyCounterProductPrecision(product);
1427:  $('emptyProduct').classList.add('hidden');$('productInfo').classList.remove('hidden');
1428:  $('productName').textContent=product.name||product.sku||product.barcode||'صنف بدون اسم';
1429:  $('productMeta').textContent=(product.sku||'بدون SKU')+' · '+(product.barcode||'بدون باركود')+' · '+(product.category||'');
1430:  $('productUnit').textContent=product.base_unit;$('barcode').value='';
1431:  await showProductImage(product.image_url,product.id,project.id,product.catalog_product_id);
1432:  renderCounterProductUnits(product,matchedUnit?.name||product.base_unit);
1433:  $('quantity').value=1;$('note').value='';
1434:  await persistCounterDraft();await loadCounterExpectedBalance();await renderCounterCart();
1435:  if(!stream){if(fastMode)$('quantity').focus();else $('barcode').focus()}
1436:  return true;
1437: }
1438: async function selectCounterSearchProduct(productId){
1439:  const matched=counterSearchMatches.find(row=>String(row.id)===String(productId));
1440:  if(!matched)return;
1441:  if(!session||session.status!=='active'||member?.status!=='active'||product||(!activeRecountTask&&!$('location').value)){clearCounterSmartSearch();toast('تعذر اختيار الصنف؛ تحقق من حالة عملية الجرد والموقع النشط.',true);return}
1442:  await activateCounterProduct(matched,null,null);
1443: }
1444: 
1445: async function findProduct(options={}){
1446:  const source=options.source||'manual',isCurrent=typeof options.isCurrent==='function'?options.isCurrent:()=>true;
1447:  clearCounterSmartSearch();
1448:  const code=$('barcode').value.trim();if(!code)return;
1449:  if(!session||session.status!=='active'||member?.status!=='active'){toast('يظهر مسح الأصناف بعد بدء العملية واعتماد عضويتك.',true);return}
1450:  if(!activeRecountTask&&!$('location').value){toast('حدد موقع الرف أولاً ثم امسح الصنف.',true);$('locationBarcode').focus();return}
1451:  if(!isCurrent())return;
1452:  if(product){
1453:   let scannedUnit=null;
1454:   if(code.toLocaleLowerCase()===String(product.barcode||'').toLocaleLowerCase()||code.toLocaleLowerCase()===String(product.sku||'').toLocaleLowerCase())scannedUnit={name:product.base_unit,isBase:true};
1455:   else scannedUnit=counterUnitByBarcode(product,code);
1456:   if(!scannedUnit){$('barcode').value='';toast('لم يطابق الرمز الصنف أو إحدى وحداته. احفظ السطر الحالي قبل الانتقال إلى صنف آخر.',true);return}
1457:   const currentUnit=$('unit').value;
1458:   if(currentUnit!==scannedUnit.name){$('barcode').value='';toast('الباركود يخص وحدة «'+scannedUnit.name+'» بينما السطر الحالي بوحدة «'+currentUnit+'». احفظ السطر الحالي أولاً حتى لا تختلط الوحدات.',true);return}
1459:   $('quantity').value=Number($('quantity').value||0)+1;scannedProductCode=code;$('barcode').value='';$('barcode').focus();await persistCounterDraft();await renderCounterCart();
1460:   toast('تم التعرف على '+(scannedUnit.isBase?'الصنف':'وحدة '+scannedUnit.name)+' وإضافة وحدة واحدة');return;
1461:  }
1462:  const started=performance.now(),projection='id,sku,barcode,name,category,base_unit,units,image_url,catalog_product_id';
1463:  let result=await sb.from('count_products').select(projection).eq('project_id',project.id).eq('is_active',true).eq('barcode',code).limit(2);
1464:  if(!isCurrent())return;
1465:  if(result.error){console.warn('Counter primary barcode lookup failed',result.error);toast('تعذر البحث عن الباركود. تحقق من الاتصال ثم أعد المحاولة.',true);return}
1466:  let matched=null,matchedUnit=null;
1467:  if((result.data||[]).length>1){toast('هذا الباركود مرتبط بأكثر من سجل؛ أوقف المسح واطلب مراجعة الدليل.',true);return}
1468:  if(result.data?.length)matched=result.data[0];
1469:  if(!matched){
1470:   result=await sb.from('count_products').select(projection).eq('project_id',project.id).eq('is_active',true).eq('sku',code).limit(2);
1471:   if(!isCurrent())return;
1472:   if(result.error){console.warn('Counter SKU lookup failed',result.error);toast('تعذر البحث عن كود الصنف. حاول مرة أخرى.',true);return}
1473:   if((result.data||[]).length>1){toast('كود الصنف غير فريد داخل هذا التكليف؛ راجع الدليل.',true);return}
1474:   if(result.data?.length)matched=result.data[0];
1475:  }
1476:  if(!matched){
1477:   result=await sb.from('count_products').select(projection).eq('project_id',project.id).eq('is_active',true).contains('units',[{barcode:code}]).limit(3);
1478:   if(!isCurrent())return;
1479:   if(result.error){console.warn('Counter alternate-unit barcode lookup failed',result.error);toast('تعذر البحث عن باركود الوحدة البديلة. تحقق من الاتصال ثم أعد المحاولة.',true);return}
1480:   const rows=result.data||[];
1481:   if(rows.length>1){toast('باركود الوحدة مرتبط بأكثر من صنف داخل هذا التكليف؛ لا يمكن تخمين الصنف.',true);return}
1482:   if(rows.length===1){matched=rows[0];matchedUnit=counterUnitByBarcode(matched,code);if(!matchedUnit){matched=null;toast('لم يتم التحقق من باركود الوحدة داخل سجل الصنف.',true);return}}
1483:  }
1484:  $('latency').textContent=Math.round(performance.now()-started)+'ms';
1485:  if(!isCurrent())return;
1486:  if(!matched){
1487:   if(source==='camera'){toast('لم يتم العثور على الصنف بهذا الباركود. تحقق من الرمز أو استخدم البحث بالاسم.',true);return}
1488:   await runCounterSmartSearch(code,{quiet:false});
1489:   return;
1490:  }
1491:  await activateCounterProduct(matched,matchedUnit,code,isCurrent);
1492: }
1493: async function saveCount(){if(!product||!session)return;if(localPaused){toast('الإدخال متوقف مؤقتاً على هذا الجهاز. استأنف أولاً.',true);return}if(session.status!=='active'||member?.status!=='active'||!deviceReady){$('saveBtn').disabled=true;toast('لا يمكن تسجيل عد جديد؛ تأكد أن الجلسة نشطة وعضويتك فعالة.');return}const qty=Number($('quantity').value),loc=$('location').value,file=$('evidenceFile').files[0],precision=counterProductDecimalPrecision(product),scaled=qty*Math.pow(10,precision);if(!Number.isFinite(qty)||qty<0){toast('أدخل كمية صحيحة');return}if(Math.abs(scaled-Math.round(scaled))>1e-7){toast(precision===0?'هذا الصنف لا يقبل الكسور؛ أدخل عدداً صحيحاً.':'الكمية تتجاوز دقة الصنف المسموح بها ('+precision+' منازل عشرية).');return}if(!activeRecountTask&&!loc){toast('حدد موقع الجرد أولاً');return}if(!activeRecountTask&&!await confirmCounterDiscrepancy(qty))return;if(activeRecountTask&&!navigator.onLine){toast('إعادة العد تحتاج اتصالاً لإقفال المهمة بأمان؛ أعد المحاولة عند عودة الشبكة');return}if(file&&(!navigator.onLine||!['image/jpeg','image/png','image/webp'].includes(file.type)||file.size>5242880)){toast('الدليل يتطلب اتصالاً وصورة JPEG أو PNG أو WebP لا تتجاوز 5MB');return}const event={client_event_id:id(),project_id:project.id,member_id:member.id,session_id:session.id,product_id:product.id,location_id:activeRecountTask?activeRecountTask.location_id:loc,quantity:qty,unit:$('unit').value,scan_code:scannedProductCode||product.barcode||product.sku,device_id:deviceId,note:$('note').value||null,...(activeRecountTask?{recount_task_id:activeRecountTask.id}:{})};$('saveBtn').disabled=true;try{const isRecount=!!activeRecountTask;let evidenceWarning='';if(file){const args=isRecount?{p_task_id:activeRecountTask.id,p_quantity:qty,p_unit:event.unit,p_client_event_id:event.client_event_id,p_scan_code:event.scan_code,p_device_id:deviceId,p_note:event.note}:{p_session_id:session.id,p_product_id:product.id,p_location_id:event.location_id,p_quantity:qty,p_unit:event.unit,p_client_event_id:event.client_event_id,p_scan_code:event.scan_code,p_device_id:deviceId,p_note:event.note};const {data:entry,error}=await sb.rpc(isRecount?'count_record_recount_entry':'count_record_entry',args);if(error)throw error;const ext=file.type==='image/png'?'png':file.type==='image/webp'?'webp':'jpg',storagePath=project.id+'/'+session.id+'/'+entry.id+'/'+crypto.randomUUID()+'.'+ext;const {error:uploadError}=await sb.storage.from('counting-evidence').upload(storagePath,file,{upsert:false,contentType:file.type});if(uploadError){console.warn('Counter evidence upload failed',uploadError);evidenceWarning='تم تسجيل العد، لكن تعذر إرفاق الصورة حالياً.';}else{const {error:metaError}=await sb.from('count_entry_images').insert({project_id:project.id,entry_id:entry.id,storage_path:storagePath,mime_type:file.type,size_bytes:file.size,caption:$('note').value||null,uploaded_by:user.id});if(metaError){await sb.storage.from('counting-evidence').remove([storagePath]);console.warn('Counter evidence metadata failed',metaError);evidenceWarning='تم تسجيل العد، لكن تعذر حفظ صورة الدليل مع العملية.'}}}else{await queuePut(event);const syncOk=await syncQueue();const pending=await queueAll();const stillPending=pending.some(v=>v.client_event_id===event.client_event_id);if(isRecount&&stillPending)throw new Error('لم تصل إعادة العد إلى الخادم بعد؛ بقيت المهمة مفتوحة ولم يتم إغلاقها.');if(evidenceWarning)toast(evidenceWarning);else toast(isRecount?'تم إرسال إعادة العد وإغلاق المهمة':(!stillPending?'تم حفظ العد ومزامنته':(!navigator.onLine?'تم حفظ العد محلياً وسيزامن عند عودة الاتصال':session?.status==='active'?'تم حفظ العد محلياً؛ تعذرت المزامنة مؤقتاً ولم تُحذف العملية':'تم حفظ العد محلياً؛ الجلسة ليست نشطة، فحافظنا على العملية ولم نرسلها')))}if(file&&evidenceWarning)toast(evidenceWarning);else if(file)toast('تم تسجيل العد وإرفاق صورة الدليل');entries.unshift({...event,product_name:product.name,local:true});$('myCount').textContent=Number($('myCount').textContent)+1;product=null;scannedProductCode=null;productLocationId=null;activeRecountTask=null;expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');$('quantity').value='1';$('evidenceFile').value='';await persistCounterDraft(false);$('saveBtn').textContent='تسجيل الكمية ومتابعة الصنف التالي';$('productInfo').classList.add('hidden');$('emptyProduct').classList.remove('hidden');$('barcode').focus();await loadHistory();await loadRecountTasks();}catch(e){console.warn('Counter save failed',e);toast(friendlyErrorMessage(e),true)}finally{$('saveBtn').disabled=session?.status!=='active'||member?.status!=='active'||!deviceReady||localPaused}}
1494: async function loadRecountTasks(){if(!session||!member){$('recountTaskList').textContent='لا توجد جلسة نشطة.';return}const {data:tasks,error}=await sb.from('count_recount_tasks').select('id,product_id,location_id,reason,status,created_at').eq('session_id',session.id).eq('assigned_member_id',member.id).in('status',['assigned','in_progress']).order('created_at');if(error){console.warn('Counter recount list failed',error);$('recountTaskList').textContent='تعذر تحميل مهام إعادة العد. حاول تحديث القائمة.';return}const rows=tasks||[];if(!rows.length){$('recountTaskList').textContent='لا توجد مهام إعادة عد مسندة إليك حالياً.';return}const pids=[...new Set(rows.map(t=>t.product_id))],lids=[...new Set(rows.map(t=>t.location_id).filter(Boolean))];const [p,l]=await Promise.all([sb.from('count_products').select('id,sku,name,barcode,base_unit,units,image_url,catalog_product_id').in('id',pids),lids.length?sb.from('count_locations').select('id,name,code').in('id',lids):Promise.resolve({data:[]})]);const pm=Object.fromEntries((p.data||[]).map(v=>[v.id,v])),lm=Object.fromEntries((l.data||[]).map(v=>[v.id,v]));$('recountTaskList').innerHTML=rows.map(t=>{const item=pm[t.product_id]||{},loc=lm[t.location_id]||{};return '<div class="product" style="padding:12px;border-bottom:1px solid var(--line)"><div class="grow"><b>'+esc(item.name||item.sku||'صنف')+'</b><br><small class="muted">'+esc(item.sku||'')+' · '+esc(loc.name||'موقع غير محدد')+' · '+esc(t.reason||'مطلوب إعادة العد')+'</small></div><button class="primary" data-recount="'+t.id+'">ابدأ إعادة العد</button></div>'}).join('');document.querySelectorAll('[data-recount]').forEach(b=>b.onclick=async()=>{const task=rows.find(t=>t.id===b.dataset.recount),item=pm[task.product_id],loc=lm[task.location_id];if(!item)return toast('تعذر تحميل الصنف');activeRecountTask=task;product=item;productLocationId=task.location_id||null;expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');applyCounterProductPrecision(product);if(task.location_id&&!locations.some(v=>v.id===task.location_id)){const {data:taskLoc}=await sb.from('count_locations').select('id,name,code,location_type,parent_id').eq('id',task.location_id).maybeSingle();if(taskLoc){locations.push(taskLoc);$('location').insertAdjacentHTML('beforeend','<option value="'+taskLoc.id+'">'+esc(taskLoc.name)+' · '+esc(taskLoc.code)+'</option>')}}$('emptyProduct').classList.add('hidden');$('productInfo').classList.remove('hidden');$('productName').textContent=item.name||item.sku||item.barcode||'صنف بدون اسم';$('productMeta').textContent=item.sku+' · إعادة عد مستقلة';$('productUnit').textContent=item.base_unit;await showProductImage(item.image_url,item.id,project.id,item.catalog_product_id);scannedProductCode=null;renderCounterProductUnits(item,item.base_unit);$('location').value=task.location_id||'';$('saveBtn').textContent='حفظ نتيجة إعادة العد';$('quantity').value=1;$('note').value='';$('assignmentHint').textContent='إعادة عد مستقلة: لا تعرض الكمية السابقة. سيُحفظ هذا التسجيل كجولة جديدة مرتبطة بمهمة المراجعة.';document.querySelector('[data-tab="count"]').click();$('quantity').focus()})}
1495: function completedLocationPath(locationId){
1496:  const chain=[],visited=new Set();let current=completedLocations[locationId];
1497:  while(current&&!visited.has(current.id)&&chain.length<24){visited.add(current.id);const order=Math.trunc(Number(current.sort_order)||0)+2147483648;chain.push({key:String(order).padStart(10,'0')+':'+String(current.code||'').toLowerCase()+':'+current.id,name:current.name||current.code||'موقع'});current=completedLocations[current.parent_id]}
1498:  chain.reverse();return {key:chain.map(x=>x.key).join('/'),label:chain.map(x=>x.name).join(' / ')||'موقع غير محدد'};
1499: }
1500: function renderCompletedOperations(){
```

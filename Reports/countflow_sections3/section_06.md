# Section 6: Unknown Barcode Drafts, Resolution & Smart Search

**Line Range:** Lines 1501 to 1800 (Total: 300 lines)
**Purpose:** Implements unknown item and location drafts, barcode classification, branch and item suggestion search, and scan-sequence handling.
**Contents:**
- HTML IDs: `#site:`
- HTML/CSS classes: `.counter-search-result`, `.counter-search-result-main`, `.tag`, `.counter-search-result-unit`
- JavaScript functions: `beginUnknownProductDraft()`, `savePendingIntakeDraft()`, `normalizeCounterBarcode()`, `resolveBarcode()`, `showCounterBarcodeAlert()`, `applyResolvedCounterLocation()`, `handleCounterBarcodeEntry()`, `findProduct()`, `counterSearchTokens()`, `buildCounterSearchTsQuery()`
- Supabase RPC calls: `count_resolve_location_barcode_alias`, `count_resolve_product_barcode_alias`

---

## Verbatim Code

`````text
1501:   const result=await queuePendingIntake('shelf',code,{p_site_location_id:siteId,p_site_intake_id:siteIntakeId});
1502:   pendingShelfIntakeId=result.id;await persistCounterDraft();
1503:   toast(result.queued?'حُفظ طلب الرف المجهول على الجهاز؛ ستتم مزامنته عند استقرار الاتصال.':'تم حفظ طلب الرف المجهول وإرساله للمراجعة.');
1504:  }
1505:  activeBarcodeInput().value='';clearCounterSmartSearch();updateCounterScanSequenceUI();renderLocationNavigation();
1506:  if(!stream)activeBarcodeInput()?.focus();return true;
1507: }
1508: async function beginUnknownProductDraft(code){
1509:  const context={product_id:null,scan_code:String(code).trim(),quantity:1,unit:'وحدة',
1510:   site_location_id:selectedCounterSiteId||$('counterSite').value||null,site_intake_id:pendingSiteIntakeId||null,
1511:   shelf_location_id:activeCounterShelfId||$('location').value||null,shelf_intake_id:pendingShelfIntakeId||null,note:''};
1512:  if((!context.site_location_id&&!context.site_intake_id)||(!context.shelf_location_id&&!context.shelf_intake_id)){
1513:   await showCounterBarcodeAlert('احفظ الصنف بعد تحديد سياق الموقع والرف.','الموقع والرف مطلوبان','warning');return false;
1514:  }
1515:  productLocationId=context.shelf_location_id;scannedProductCode=code;renderPendingIntakeDraft(context);
1516:  $('quantity').value='1';$('note').value='';activeBarcodeInput().value='';
1517:  await persistCounterDraft();if(!stream)$('quantity').focus();
1518:  toast('صنف غير معروف: أدخل الكمية والوحدة ثم احفظه كسجل معلّق.');return true;
1519: }
1520: async function savePendingIntakeDraft(){
1521:  if(!pendingIntakeDraft||!session||!product)return;
1522:  if(localPaused||session.status!=='active'||member?.status!=='active'||!deviceReady){toast('لا يمكن حفظ السجل الميداني قبل تفعيل الجلسة والجهاز.',true);return}
1523:  const qty=Number($('quantity').value),unknown=!pendingIntakeDraft.product_id;
1524:  const unit=unknown?String($('pendingIntakeUnit').value||'').trim():(fastMode?String(product.base_unit||'').trim():String($('unit').value||'').trim());
1525:  if(!Number.isFinite(qty)||qty<0){toast('أدخل كمية صحيحة أو صفراً للصنف غير المتوفر.',true);return}
1526:  if(!unit||unit.length>40){toast('أدخل وحدة العد الميدانية (حتى 40 حرفاً).',true);$('pendingIntakeUnit').focus();return}
1527:  const event=buildCounterPendingIntakeQueueEvent('product',pendingIntakeDraft.scan_code,{
1528:   p_site_location_id:pendingIntakeDraft.site_location_id,p_site_intake_id:pendingIntakeDraft.site_intake_id,
1529:   p_shelf_location_id:pendingIntakeDraft.shelf_location_id,p_shelf_intake_id:pendingIntakeDraft.shelf_intake_id,
1530:   p_product_id:pendingIntakeDraft.product_id,p_quantity:qty,p_unit:unit,p_note:String($('note').value||'').trim()||null
1531:  });
1532:  setCounterBusy('save',true);$('saveBtn').disabled=true;
1533:  try{
1534:   await queuePut(event);const syncOk=await syncQueue();const retained=(await queueAll()).some(row=>row.client_event_id===event.client_event_id);
1535:   toast(retained?'تم حفظ الكمية محلياً في قائمة الاستكمال؛ لم تدخل الرصيد المعتمد وستتم إعادة مزامنتها.':'تم حفظ السجل الميداني المعلّق. لا يدخل الرصيد المعتمد قبل ربط الصنف والموقع.');
1536:   product=null;pendingIntakeDraft=null;scannedProductCode=null;productLocationId=null;activeRecountTask=null;
1537:   expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');$('quantity').value='1';$('note').value='';$('pendingIntakeUnit').value='';$('evidenceFile').value='';
1538:   $('productInfo').classList.add('hidden');$('productInfo').classList.remove('cf-unknown-product');
1539:   $('pendingUnitField').classList.add('hidden');$('unitField').classList.remove('hidden');$('emptyProduct').classList.remove('hidden');
1540:   $('saveBtn').textContent='تسجيل الكمية ومتابعة الصنف التالي';$('saveBtn').classList.remove('cf-pending-save');
1541:   await persistCounterDraft(false);updateCounterScanSequenceUI();updateCounterSaveState();activeBarcodeInput()?.focus();
1542:   if(retained&&!syncOk)await renderQueueIssues();return !retained;
1543:  }catch(error){console.warn('Pending intake save failed',error);toast(friendlyErrorMessage(error),true);return false}
1544:  finally{setCounterBusy('save',false);$('saveBtn').disabled=session?.status!=='active'||member?.status!=='active'||!deviceReady||!!localPaused}
1545: }
1546: 
1547: function normalizeCounterBarcode(code){
1548:  return String(code??'').normalize('NFKC').trim().toLocaleLowerCase();
1549: }
1550: async function resolveBarcode(code,options={}){
1551:  const normalized=normalizeCounterBarcode(code),raw=String(code??'').trim();
1552:  if(!normalized)return {error:'أدخل باركوداً أولاً'};
1553:  if(!session||session.status!=='active'||member?.status!=='active'||!project?.id)return {error:'يظهر المسح بعد بدء العملية واعتماد عضويتك.'};
1554:  const isCurrent=typeof options.isCurrent==='function'?options.isCurrent:()=>true;
1555:  if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1556:  const stage=getCounterScanSequenceState();
1557:  const projection='id,sku,barcode,name,category,base_unit,units,image_url,catalog_product_id';
1558:  if(stage===0||stage===1){
1559:   const selectedSiteId=selectedCounterSiteId||$('counterSite')?.value||'';
1560:   let candidates=stage===0?[...(counterSites||[])]:[...(locations||[])].filter(row=>
1561:     !counterIsSiteLocation(row)&&(!selectedSiteId||counterIsDescendantOf(row.id,selectedSiteId)));
1562:   if(stage===1)candidates=candidates.filter(row=>!(allLocations||[]).some(child=>child.parent_id===row.id));
1563:   const matches=candidates.filter(row=>normalizeCounterBarcode(row.code)===normalized);
1564:   if(matches.length>1)return {error:stage===0?'باركود الفرع مكرر ضمن نطاق إسنادك؛ اختر الفرع بالاسم من الاقتراحات.':'باركود الرف مكرر ضمن نطاق إسنادك؛ لا يمكن الاختيار بالتخمين.'};
1565:   if(matches.length===1)return {type:'location',data:{location:matches[0],kind:stage===0?'site':'shelf',scanCode:raw}};
1566:   if(stage===0){
1567:    const named=(counterSites||[]).filter(row=>normalizeCounterSearchText(row.name)===normalizeCounterSearchText(raw));
1568:    if(named.length>1)return {error:'اسم الفرع مكرر؛ اختر الفرع الصحيح من نتائج البحث.'};
1569:    if(named.length===1)return {type:'location',data:{location:named[0],kind:'site',scanCode:raw}};
1570:   }
1571:   if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1572:   if(navigator.onLine){
1573:    const aliasResult=await sb.rpc('count_resolve_location_barcode_alias',{p_session_id:session.id,p_barcode:raw});
1574:    if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1575:    if(!aliasResult.error&&aliasResult.data?.id){
1576:     const row=aliasResult.data,isSite=counterIsSiteLocation(row);
1577:     const valid=stage===0?isSite:!isSite&&(!selectedSiteId||counterIsDescendantOf(row.id,selectedSiteId));
1578:     if(valid){
1579:      const list=stage===0?counterSites:locations;
1580:      if(!list.some(item=>item.id===row.id))list.push(row);
1581:      if(!allLocations.some(item=>item.id===row.id))allLocations.push(row);
1582:      return {type:'location',data:{location:row,kind:stage===0?'site':'shelf',scanCode:raw}};
1583:     }
1584:    }
1585:   }
1586:   return {type:'unknown',kind:stage===0?'branch':'shelf',scanCode:raw};
1587:  }
1588:  // Item stage: branch and shelf identifiers are no longer resolved here.
1589:  if(navigator.onLine){
1590:   const unitResult=await sb.from('count_products').select(projection)
1591:    .eq('project_id',project.id).eq('is_active',true)
1592:    .contains('units',[{barcode:raw}]).limit(3);
1593:   if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1594:   if(!unitResult.error){
1595:    const unitMatches=[];
1596:    for(const item of unitResult.data||[]){
1597:     const units=counterUnitRows(item).filter(unit=>!unit.isBase&&normalizeCounterBarcode(unit.barcode)===normalized);
1598:     for(const unit of units)unitMatches.push({product:item,unit});
1599:    }
1600:    if(unitMatches.length>1)return {error:'باركود الوحدة مرتبط بأكثر من وحدة أو صنف؛ لا يمكن الاختيار بالتخمين.'};
1601:    if(unitMatches.length===1)return {type:'unit',data:unitMatches[0]};
1602:   }
1603:   if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1604:   const productResult=await sb.from('count_products').select(projection)
1605:    .eq('project_id',project.id).eq('is_active',true).eq('barcode',raw).limit(3);
1606:   if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1607:   if(!productResult.error){
1608:    const rows=productResult.data||[];
1609:    if(rows.length>1)return {error:'باركود الصنف مرتبط بأكثر من صنف داخل هذا التكليف؛ راجع الدليل.'};
1610:    if(rows.length===1)return {type:'product',data:{product:rows[0]}};
1611:   }
1612:   if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1613:   const alias=await sb.rpc('count_resolve_product_barcode_alias',{p_session_id:session.id,p_barcode:raw});
1614:   if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1615:   if(!alias.error&&alias.data?.id)return {type:'product',data:{product:alias.data,matchedBy:'barcode-alias'}};
1616:   const sku=await sb.from('count_products').select(projection)
1617:    .eq('project_id',project.id).eq('is_active',true).eq('sku',raw).limit(3);
1618:   if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1619:   if(!sku.error){
1620:    const rows=sku.data||[];
1621:    if(rows.length>1)return {error:'كود الصنف غير فريد داخل هذا التكليف؛ راجع الدليل.'};
1622:    if(rows.length===1)return {type:'product',data:{product:rows[0],matchedBy:'sku'}};
1623:   }
1624:  }
1625:  return {type:'unknown',kind:'product',scanCode:raw};
1626: }
1627: async function showCounterBarcodeAlert(message,title='تعذر التعرف على الباركود',icon='error'){
1628:  if(window.Swal?.fire)await window.Swal.fire({icon,title,text:message,confirmButtonText:'حسناً'});
1629:  else toast(message,true);
1630: }
1631: async function applyResolvedCounterLocation(data){
1632:  const location=data?.location;if(!location?.id)return false;const state=getCounterScanSequenceState(),siteId=selectedCounterSiteId||'';
1633:  if(data.kind==='site'){
1634:   if(state!==0){if(siteId===location.id){toast(state===1?'Please scan a shelf barcode first.':'Finish Shelf or use Change Location before changing location.',true);return false}await showCounterBarcodeAlert('Use Change Location before selecting a different location.','Change location first','warning');return false}
1635:   const selected=await chooseCounterSite(location.id,{silent:true});if(!selected)return false;activeBarcodeInput().value='';updateCounterScanSequenceUI();if(!stream)activeBarcodeInput()?.focus();return true;
1636:  }
1637:  if(state===0){await showCounterBarcodeAlert('Please select a location first.','Location required','warning');return false}
1638:  if(state===1&&pendingSiteIntakeId&&!siteId){return applyCounterLocation(location.id,{allowPendingBranch:true})}
1639:  if(state===2){if(activeCounterShelfId===location.id)return true;await showCounterBarcodeAlert('Finish Shelf before scanning another shelf barcode.','Finish current shelf','warning');return false}
1640:  if(!siteId||!counterIsDescendantOf(location.id,siteId)||counterIsSiteLocation(location)){await showCounterBarcodeAlert('This shelf is not under the selected location or is outside your assignment.','Shelf not assigned','warning');return false}
1641:  const applied=await applyCounterLocation(location.id);if(applied&&!stream)activeBarcodeInput()?.focus();return applied;
1642: }
1643: async function handleCounterBarcodeEntry(options={}){
1644:  const sourceType=options.source||'manual',isCurrent=typeof options.isCurrent==='function'?options.isCurrent:()=>true,stage=Number.isInteger(options.stage)?options.stage:getCounterScanSequenceState();
1645:  const input=$(stage===0?'branchBarcodeInput':stage===1?'shelfBarcodeInput':'itemBarcodeInput');
1646:  if(stage!==getCounterScanSequenceState()){toast('هذا الحقل غير نشط بعد؛ أكمل الفرع والرف بالترتيب.',true);return}
1647:  const code=String(options.code??input?.value??'').trim();if(!code)return;
1648:  if(!session||session.status!=='active'||member?.status!=='active'){toast('يظهر المسح بعد بدء العملية واعتماد عضويتك.',true);return}
1649:  if(!isCurrent())return;
1650:  const sequenceAtStart=getCounterScanSequenceState(),siteAtStart=selectedCounterSiteId||'',shelfAtStart=activeCounterShelfId||'';
1651:  clearCounterSmartSearch();if(input)input.value=code;setCounterBusy('scan',true);
1652:  try{
1653:   const resolved=await resolveBarcode(code,{isCurrent});if(!isCurrent())return;
1654:   if(sequenceAtStart!==getCounterScanSequenceState()||siteAtStart!==(selectedCounterSiteId||'')||shelfAtStart!==(activeCounterShelfId||'')){await showCounterBarcodeAlert('تغير الفرع أو الرف أثناء التحقق؛ أعد المسح ضمن الموقع الحالي.','تغير سياق المسح','warning');return}
1655:   if(resolved?.type==='unknown'){if(sequenceAtStart<2){await captureUnknownLocationBarcode(code,sequenceAtStart);return}await beginUnknownProductDraft(code);return}
1656:   if(resolved?.error){
1657:    if(resolved.error==='PENDING_UNRESOLVED_OFFLINE'||resolved.error==='الباركود غير معروف'){if(sequenceAtStart<2){await captureUnknownLocationBarcode(code,sequenceAtStart);return}if(sourceType==='manual'){const suggestions=await runCounterSmartSearch(code,{quiet:true});if(suggestions.length)return}await beginUnknownProductDraft(code);return}
1658:    await showCounterBarcodeAlert(resolved.error,'تعذر قراءة الرمز','warning');return;
1659:   }
1660:   if(resolved.type==='location'){await applyResolvedCounterLocation(resolved.data);return}
1661:   const matched=resolved.data?.product,matchedUnit=resolved.type==='unit'?resolved.data.unit:null;
1662:   if(!matched?.id){await beginUnknownProductDraft(code);return}
1663:   if(getCounterScanSequenceState()!==2){await showCounterBarcodeAlert('أكمل مسح الفرع والرف أولاً.','تسلسل الجرد','warning');return}
1664:   if(fastMode&&resolved.type==='unit'){$('itemBarcodeInput').value='';clearCounterSmartSearch();await showCounterBarcodeAlert('Fast Scan يسمح بالوحدة الأساسية فقط. أوقفه لاختيار وحدة بديلة.','Fast Scan: Base Unit Only','error');if(!stream)$('itemBarcodeInput').focus();return}
1665:   if(product){
1666:    if(product.id!==matched.id){await showCounterBarcodeAlert('يوجد صنف غير محفوظ حالياً. احفظه أو امسح المسودة قبل مسح صنف آخر.','أكمل الصنف الحالي','warning');return}
1667:    const scanUnit=matchedUnit||counterUnitRows(product).find(unit=>unit.isBase);
1668:    if(!scanUnit||$('unit').value!==scanUnit.name){await showCounterBarcodeAlert('الباركود يخص وحدة مختلفة. احفظ السطر الحالي قبل تغيير وحدة العد.','وحدة مختلفة','warning');return}
1669:    $('quantity').value=Number($('quantity').value||0)+1;scannedProductCode=code;$('itemBarcodeInput').value='';if(!stream)$('itemBarcodeInput').focus();await persistCounterDraft();toast('تم التعرف على '+(matchedUnit?'الوحدة '+matchedUnit.name:'الصنف')+' وإضافة وحدة واحدة');return;
1670:   }
1671:   await activateCounterProduct(matched,matchedUnit,code,isCurrent);
1672:   if(product&&(pendingSiteIntakeId||pendingShelfIntakeId)){pendingIntakeDraft={product_id:matched.id,scan_code:code,quantity:1,unit:matchedUnit?.name||matched.base_unit||'',site_location_id:selectedCounterSiteId||$('counterSite').value||null,site_intake_id:pendingSiteIntakeId||null,shelf_location_id:activeCounterShelfId||$('location').value||null,shelf_intake_id:pendingShelfIntakeId||null,note:''};$('saveBtn').textContent='حفظ السجل الميداني والمتابعة';$('saveBtn').classList.add('cf-pending-save');$('expectedPanel').classList.add('hidden');await persistCounterDraft()}
1673:  }finally{setCounterBusy('scan',false)}
1674: }
1675: async function findProduct(options={}){return handleCounterBarcodeEntry(options)}
1676: function counterSearchTokens(value){
1677:  const source=String(value??'').normalize('NFKC');
1678:  const tokens=source.match(/[\p{L}\p{N}]+/gu)||[];
1679:  return [...new Set(tokens.map(token=>token.toLocaleLowerCase()))].filter(token=>Array.from(token).length>=2).slice(0,6);
1680: }
1681: function buildCounterSearchTsQuery(value){
1682:  return counterSearchTokens(value).map(token=>token.replace(/[^\p{L}\p{N}]/gu,'')).filter(token=>Array.from(token).length>=2).map(token=>token+':*').join(' & ');
1683: }
1684: function normalizeCounterSearchText(value){
1685:  return String(value??'').normalize('NFKC').toLocaleLowerCase()
1686:   .replace(/[\u064B-\u065F\u0670\u0640]/gu,'')
1687:   .replace(/[أإآٱ]/gu,'ا').replace(/ى/gu,'ي').replace(/ة/gu,'ه')
1688:   .replace(/[^\p{L}\p{N}]+/gu,' ').trim();
1689: }
1690: function rankCounterSearchProducts(rows,query){
1691:  const normalizedQuery=normalizeCounterSearchText(query),tokens=counterSearchTokens(query).map(normalizeCounterSearchText).filter(Boolean);
1692:  return (rows||[]).map((row,index)=>{
1693:   const name=normalizeCounterSearchText(row?.name),sku=normalizeCounterSearchText(row?.sku),barcode=normalizeCounterSearchText(row?.barcode);
1694:   const fields=[name,sku,barcode].filter(Boolean),words=fields.flatMap(field=>field.split(' '));
1695:   let score=0;
1696:   if(normalizedQuery&&(sku===normalizedQuery||barcode===normalizedQuery))score+=180;
1697:   if(normalizedQuery&&name===normalizedQuery)score+=160;
1698:   if(normalizedQuery&&[name,sku,barcode].some(field=>field.startsWith(normalizedQuery)))score+=80;
1699:   for(const token of tokens){
1700:    if(barcode.split(' ').some(word=>word.startsWith(token)))score+=32;
1701:    else if(sku.split(' ').some(word=>word.startsWith(token)))score+=24;
1702:    else if(name.split(' ').some(word=>word.startsWith(token)))score+=16;
1703:    else if(words.some(word=>word.includes(token)))score+=5;
1704:   }
1705:   return {row,score,index};
1706:  }).sort((a,b)=>b.score-a.score||String(a.row?.name||'').localeCompare(String(b.row?.name||''),'ar')||a.index-b.index).map(item=>item.row);
1707: }
1708: function clearCounterSmartSearch(){
1709:  if(counterSearchTimer){clearTimeout(counterSearchTimer);counterSearchTimer=null}counterSearchRequestSeq++;counterSearchMatches=[];
1710:  for(const id of ['branchSearchResults','itemSearchResults']){const box=$(id);if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','false')}}
1711:  for(const id of ['branchSearchStatus','itemSearchStatus']){const status=$(id);if(status){status.textContent='';status.classList.add('hidden')}}
1712:  for(const id of ['branchBarcodeInput','itemBarcodeInput'])$(id)?.setAttribute('aria-expanded','false');
1713: }
1714: function renderCounterSmartSearch(rows){
1715:  const stage=getCounterScanSequenceState(),box=counterSearchBox(stage),status=counterSearchStatus(stage),input=stage===0?$('branchBarcodeInput'):$('itemBarcodeInput');
1716:  if(!box||!status)return;counterSearchMatches=rows||[];
1717:  box.innerHTML=counterSearchMatches.map(row=>{
1718:   const name=row.name||row.sku||row.barcode||'صنف بدون اسم';
1719:   const meta=stage===0?'فرع / مخزن · '+(row.code||''):[row.sku?'SKU: '+row.sku:'',row.barcode?'باركود: '+row.barcode:'',row.category||''].filter(Boolean).join(' · ');
1720:   const key=stage===0?'site:'+row.id:row.id;
1721:   return '<button type="button" class="counter-search-result" data-product-search-id="'+esc(key)+'"><span class="counter-search-result-main"><strong>'+esc(name)+'</strong><small>'+esc(meta||'لا توجد بيانات إضافية')+'</small></span><span class="tag counter-search-result-unit">'+(stage===0?'فرع':esc(row.base_unit||'وحدة'))+'</span></button>';
1722:  }).join('');
1723:  const hasRows=counterSearchMatches.length>0;box.classList.toggle('hidden',!hasRows);box.setAttribute('aria-busy','false');
1724:  if(input)input.setAttribute('aria-expanded',String(hasRows));
1725:  status.textContent=hasRows?(stage===0?'فروع مطابقة: ':'نتائج مطابقة: ')+counterSearchMatches.length.toLocaleString('ar-EG'):(stage===0?'لا توجد فروع مطابقة':'لا توجد أصناف مطابقة');status.classList.remove('hidden');
1726: }
1727: async function runCounterSmartSearch(value,{quiet=false,requestSeq=null}={}){
1728:  const sequence=requestSeq===null?++counterSearchRequestSeq:requestSeq;
1729:  if(sequence!==counterSearchRequestSeq)return [];
1730:  const query=String(value||'').trim(),stage=getCounterScanSequenceState(),box=counterSearchBox(stage),status=counterSearchStatus(stage);
1731:  if(!session||session.status!=='active'||member?.status!=='active'||!project||product){
1732:   if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','false')}
1733:   if(status){status.textContent='';status.classList.add('hidden')}
1734:   activeBarcodeInput().setAttribute('aria-expanded','false');return [];
1735:  }
1736:  if(stage===0){
1737:   const normalized=normalizeCounterSearchText(query);
1738:   if(Array.from(normalized).length<2){
1739:    if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','false')}
1740:    if(status){status.textContent='';status.classList.add('hidden')}
1741:    activeBarcodeInput().setAttribute('aria-expanded','false');return [];
1742:   }
1743:   const projectId=project.id,sessionId=session.id,memberId=member.id;
1744:   const rows=(counterSites||[]).map(row=>{
1745:    const name=normalizeCounterSearchText(row.name),code=normalizeCounterSearchText(row.code);
1746:    const score=(name===normalized?100:name.startsWith(normalized)?80:name.includes(normalized)?50:0)+(code===normalized?90:code.startsWith(normalized)?60:code.includes(normalized)?20:0);
1747:    return {row,score};
1748:   }).filter(x=>x.score>0).sort((a,b)=>b.score-a.score||String(a.row.name||'').localeCompare(String(b.row.name||''),'ar')).slice(0,12).map(x=>x.row);
1749:   if(sequence!==counterSearchRequestSeq||project?.id!==projectId||session?.id!==sessionId||member?.id!==memberId)return [];
1750:   counterSearchMatches=rows;
1751:   box.innerHTML=rows.map(row=>'<button type="button" class="counter-search-result" data-product-search-id="site:'+esc(row.id)+'" aria-label="اختيار الفرع '+esc(row.name)+'"><span class="counter-search-result-main"><strong>'+esc(row.name||row.code||'فرع')+'</strong><small>فرع / مخزن · '+esc(row.code||'')+'</small></span><span class="tag counter-search-result-unit">فرع</span></button>').join('');
1752:   box.classList.toggle('hidden',!rows.length);box.setAttribute('aria-busy','false');
1753:   activeBarcodeInput().setAttribute('aria-expanded',String(rows.length>0));
1754:   status.textContent=rows.length?'فروع مطابقة: '+rows.length.toLocaleString('ar-EG'):'لا توجد فروع مطابقة';
1755:   status.classList.remove('hidden');return rows;
1756:  }
1757:  if(stage!==2||!buildCounterSearchTsQuery(query)){
1758:   if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','false')}
1759:   if(status){status.textContent='';status.classList.add('hidden')}
1760:   activeBarcodeInput().setAttribute('aria-expanded','false');return [];
1761:  }
1762:  const tsQuery=buildCounterSearchTsQuery(query),projectId=project.id,sessionId=session.id,memberId=member.id;
1763:  if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','true')}
1764:  if(status){status.textContent='جارٍ البحث عن الأصناف…';status.classList.remove('hidden')}
1765:  try{
1766:   const {data,error}=await sb.from('count_products').select('id,sku,barcode,name,category,base_unit,units,image_url,catalog_product_id')
1767:    .eq('project_id',projectId).eq('is_active',true).textSearch('search_text',tsQuery,{config:'simple'}).limit(20);
1768:   if(sequence!==counterSearchRequestSeq||project?.id!==projectId||session?.id!==sessionId||member?.id!==memberId||product)return [];
1769:   if(error)throw error;
1770:   const rows=rankCounterSearchProducts(data||[],query);renderCounterSmartSearch(rows);return rows;
1771:  }catch(error){
1772:   if(sequence!==counterSearchRequestSeq||project?.id!==projectId||session?.id!==sessionId||member?.id!==memberId)return [];
1773:   console.warn('Counter smart search failed',error);
1774:   if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','false')}
1775:   activeBarcodeInput().setAttribute('aria-expanded','false');
1776:   if(status){status.textContent='تعذر إكمال البحث. أعد المحاولة.';status.classList.remove('hidden')}
1777:   if(!quiet)toast('تعذر البحث حالياً. تحقق من الاتصال ثم أعد المحاولة.',true);return [];
1778:  }
1779: }
1780: function scheduleCounterSmartSearch(field='item'){
1781:  if(counterSearchTimer){clearTimeout(counterSearchTimer);counterSearchTimer=null}
1782:  const stage=field==='branch'?0:2,input=$(field==='branch'?'branchBarcodeInput':'itemBarcodeInput'),sequence=++counterSearchRequestSeq,query=input.value.trim();
1783:  counterSearchMatches=[];const box=counterSearchBox(stage),status=counterSearchStatus(stage);
1784:  if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','false')}if(status){status.textContent='';status.classList.add('hidden')}input.setAttribute('aria-expanded','false');
1785:  const tokens=counterSearchTokens(query);
1786:  if(getCounterScanSequenceState()!==stage||!query||!tokens.length||!session||session.status!=='active'||member?.status!=='active'||!project||(stage===2&&product))return;
1787:  if(stage===0&&Array.from(normalizeCounterSearchText(query)).length<2)return;
1788:  counterSearchTimer=setTimeout(()=>{counterSearchTimer=null;runCounterSmartSearch(query,{quiet:true,requestSeq:sequence})},180);
1789: }
1790: async function activateCounterProduct(matched,matchedUnit=null,scanCode=null,isCurrent=()=>true){
1791:  if(!matched||!isCurrent())return false;
1792:  if(fastMode&&matchedUnit&&!matchedUnit.isBase){await showCounterBarcodeAlert("In Fast Scan mode, only base unit items can be scanned. Use 'سجلي' to add alternative units.","Fast Scan: Base Unit Only","error");return false}
1793:  if(!activeRecountTask&&getCounterScanSequenceState()!==2){await showCounterBarcodeAlert(getCounterScanSequenceState()===0?'Please select a location first.':'Please scan a shelf barcode first.','Scan sequence required','warning');return false}
1794:  clearCounterSmartSearch();
1795:  product=matched;productLocationId=$('location').value||null;expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');updateCounterScanSequenceUI();
1796:  scannedProductCode=scanCode||null;applyCounterProductPrecision(product);
1797:  $('emptyProduct').classList.add('hidden');$('productInfo').classList.remove('hidden');
1798:  $('productName').textContent=product.name||product.sku||product.barcode||'صنف بدون اسم';
1799:  $('productMeta').textContent=(product.sku||'بدون SKU')+' · '+(product.barcode||'بدون باركود')+' · '+(product.category||'');
1800:  $('productUnit').textContent=product.base_unit;activeBarcodeInput().value='';
`````

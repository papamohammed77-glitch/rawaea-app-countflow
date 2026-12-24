# Section 6: Unknown Capture, Barcode Resolution & Smart Search

**Line Range:** Lines 1501 to 1800 (Total: 300 lines)
**Purpose:** Contains unknown-product draft/save handling, the stage-aware unified barcode resolver and smart-search query helpers.
**Contents:**
- Unknown branch/shelf context and unknown-product drafts
- Direct unknown-entry save preparation
- Barcode normalization and stage-locked resolution
- Unified barcode handling, product/unit/SKU resolution and smart-search helpers

---

## Verbatim Code

```text
1501: }
1502: async function beginUnknownProductDraft(code){
1503:  const context={product_id:null,scan_code:String(code).trim(),quantity:1,unit:'وحدة',
1504:   site_location_id:selectedCounterSiteId||$('counterSite').value||null,site_intake_id:pendingSiteIntakeId||null,
1505:   shelf_location_id:activeCounterShelfId||$('location').value||null,shelf_intake_id:pendingShelfIntakeId||null,note:''};
1506:  if((!context.site_location_id&&!context.site_intake_id)||(!context.shelf_location_id&&!context.shelf_intake_id)){
1507:   await showCounterBarcodeAlert('احفظ الصنف بعد تحديد سياق الموقع والرف.','الموقع والرف مطلوبان','warning');return false;
1508:  }
1509:  productLocationId=context.shelf_location_id;scannedProductCode=code;renderPendingIntakeDraft(context);
1510:  $('quantity').value='1';$('note').value='';$('unifiedBarcode').value='';
1511:  await persistCounterDraft();if(!stream)$('quantity').focus();
1512:  toast('صنف غير معروف: أدخل الكمية والوحدة ثم احفظه كسجل معلّق.');return true;
1513: }
1514: async function savePendingIntakeDraft(){
1515:  if(!pendingIntakeDraft||!session||!product)return;
1516:  if(localPaused||session.status!=='active'||member?.status!=='active'||!deviceReady){toast('لا يمكن حفظ السجل الميداني قبل تفعيل الجلسة والجهاز.',true);return}
1517:  const qty=Number($('quantity').value),unknown=!pendingIntakeDraft.product_id;
1518:  const unit=unknown?String($('pendingIntakeUnit').value||'').trim():(fastMode?String(product.base_unit||'').trim():String($('unit').value||'').trim());
1519:  if(!Number.isFinite(qty)||qty<0){toast('أدخل كمية صحيحة أو صفراً للصنف غير المتوفر.',true);return}
1520:  if(!unit||unit.length>40){toast('أدخل وحدة العد الميدانية (حتى 40 حرفاً).',true);$('pendingIntakeUnit').focus();return}
1521:  const event=buildCounterPendingIntakeQueueEvent('product',pendingIntakeDraft.scan_code,{
1522:   p_site_location_id:pendingIntakeDraft.site_location_id,p_site_intake_id:pendingIntakeDraft.site_intake_id,
1523:   p_shelf_location_id:pendingIntakeDraft.shelf_location_id,p_shelf_intake_id:pendingIntakeDraft.shelf_intake_id,
1524:   p_product_id:pendingIntakeDraft.product_id,p_quantity:qty,p_unit:unit,p_note:String($('note').value||'').trim()||null
1525:  });
1526:  setCounterBusy('save',true);$('saveBtn').disabled=true;
1527:  try{
1528:   await queuePut(event);const syncOk=await syncQueue();const retained=(await queueAll()).some(row=>row.client_event_id===event.client_event_id);
1529:   toast(retained?'تم حفظ الكمية محلياً في قائمة الاستكمال؛ لم تدخل الرصيد المعتمد وستتم إعادة مزامنتها.':'تم حفظ السجل الميداني المعلّق. لا يدخل الرصيد المعتمد قبل ربط الصنف والموقع.');
1530:   product=null;pendingIntakeDraft=null;scannedProductCode=null;productLocationId=null;activeRecountTask=null;
1531:   expectedSnapshot=null;expectedRequestSeq++;$('expectedPanel').classList.add('hidden');$('quantity').value='1';$('note').value='';$('pendingIntakeUnit').value='';$('evidenceFile').value='';
1532:   $('productInfo').classList.add('hidden');$('productInfo').classList.remove('cf-unknown-product');
1533:   $('pendingUnitField').classList.add('hidden');$('unitField').classList.remove('hidden');$('emptyProduct').classList.remove('hidden');
1534:   $('saveBtn').textContent='تسجيل الكمية ومتابعة الصنف التالي';$('saveBtn').classList.remove('cf-pending-save');
1535:   await persistCounterDraft(false);updateCounterScanSequenceUI();updateCounterSaveState();$('unifiedBarcode').focus();
1536:   if(retained&&!syncOk)await renderQueueIssues();return !retained;
1537:  }catch(error){console.warn('Pending intake save failed',error);toast(friendlyErrorMessage(error),true);return false}
1538:  finally{setCounterBusy('save',false);$('saveBtn').disabled=session?.status!=='active'||member?.status!=='active'||!deviceReady||!!localPaused}
1539: }
1540: 
1541: function normalizeCounterBarcode(code){
1542:  return String(code??'').normalize('NFKC').trim().toLocaleLowerCase();
1543: }
1544: async function resolveBarcode(code,options={}){
1545:  const normalized=normalizeCounterBarcode(code),raw=String(code??'').trim();
1546:  if(!normalized)return {error:'أدخل باركوداً أولاً'};
1547:  if(!session||session.status!=='active'||member?.status!=='active'||!project?.id)return {error:'يظهر المسح بعد بدء العملية واعتماد عضويتك.'};
1548:  const isCurrent=typeof options.isCurrent==='function'?options.isCurrent:()=>true;
1549:  if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1550:  const stage=getCounterScanSequenceState();
1551:  const projection='id,sku,barcode,name,category,base_unit,units,image_url,catalog_product_id';
1552:  if(stage===0||stage===1){
1553:   const selectedSiteId=selectedCounterSiteId||$('counterSite')?.value||'';
1554:   let candidates=stage===0?[...(counterSites||[])]:[...(locations||[])].filter(row=>
1555:     !counterIsSiteLocation(row)&&(!selectedSiteId||counterIsDescendantOf(row.id,selectedSiteId)));
1556:   if(stage===1)candidates=candidates.filter(row=>!(allLocations||[]).some(child=>child.parent_id===row.id));
1557:   const matches=candidates.filter(row=>normalizeCounterBarcode(row.code)===normalized);
1558:   if(matches.length>1)return {error:stage===0?'باركود الفرع مكرر ضمن نطاق إسنادك؛ اختر الفرع بالاسم من الاقتراحات.':'باركود الرف مكرر ضمن نطاق إسنادك؛ لا يمكن الاختيار بالتخمين.'};
1559:   if(matches.length===1)return {type:'location',data:{location:matches[0],kind:stage===0?'site':'shelf',scanCode:raw}};
1560:   if(stage===0){
1561:    const named=(counterSites||[]).filter(row=>normalizeCounterSearchText(row.name)===normalizeCounterSearchText(raw));
1562:    if(named.length>1)return {error:'اسم الفرع مكرر؛ اختر الفرع الصحيح من نتائج البحث.'};
1563:    if(named.length===1)return {type:'location',data:{location:named[0],kind:'site',scanCode:raw}};
1564:   }
1565:   if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1566:   if(navigator.onLine){
1567:    const aliasResult=await sb.rpc('count_resolve_location_barcode_alias',{p_session_id:session.id,p_barcode:raw});
1568:    if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1569:    if(!aliasResult.error&&aliasResult.data?.id){
1570:     const row=aliasResult.data,isSite=counterIsSiteLocation(row);
1571:     const valid=stage===0?isSite:!isSite&&(!selectedSiteId||counterIsDescendantOf(row.id,selectedSiteId));
1572:     if(valid){
1573:      const list=stage===0?counterSites:locations;
1574:      if(!list.some(item=>item.id===row.id))list.push(row);
1575:      if(!allLocations.some(item=>item.id===row.id))allLocations.push(row);
1576:      return {type:'location',data:{location:row,kind:stage===0?'site':'shelf',scanCode:raw}};
1577:     }
1578:    }
1579:   }
1580:   return {type:'unknown',kind:stage===0?'branch':'shelf',scanCode:raw};
1581:  }
1582:  // Item stage: branch and shelf identifiers are no longer resolved here.
1583:  if(navigator.onLine){
1584:   const unitResult=await sb.from('count_products').select(projection)
1585:    .eq('project_id',project.id).eq('is_active',true)
1586:    .contains('units',[{barcode:raw}]).limit(3);
1587:   if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1588:   if(!unitResult.error){
1589:    const unitMatches=[];
1590:    for(const item of unitResult.data||[]){
1591:     const units=counterUnitRows(item).filter(unit=>!unit.isBase&&normalizeCounterBarcode(unit.barcode)===normalized);
1592:     for(const unit of units)unitMatches.push({product:item,unit});
1593:    }
1594:    if(unitMatches.length>1)return {error:'باركود الوحدة مرتبط بأكثر من وحدة أو صنف؛ لا يمكن الاختيار بالتخمين.'};
1595:    if(unitMatches.length===1)return {type:'unit',data:unitMatches[0]};
1596:   }
1597:   if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1598:   const productResult=await sb.from('count_products').select(projection)
1599:    .eq('project_id',project.id).eq('is_active',true).eq('barcode',raw).limit(3);
1600:   if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1601:   if(!productResult.error){
1602:    const rows=productResult.data||[];
1603:    if(rows.length>1)return {error:'باركود الصنف مرتبط بأكثر من صنف داخل هذا التكليف؛ راجع الدليل.'};
1604:    if(rows.length===1)return {type:'product',data:{product:rows[0]}};
1605:   }
1606:   if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1607:   const alias=await sb.rpc('count_resolve_product_barcode_alias',{p_session_id:session.id,p_barcode:raw});
1608:   if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1609:   if(!alias.error&&alias.data?.id)return {type:'product',data:{product:alias.data,matchedBy:'barcode-alias'}};
1610:   const sku=await sb.from('count_products').select(projection)
1611:    .eq('project_id',project.id).eq('is_active',true).eq('sku',raw).limit(3);
1612:   if(!isCurrent())return {error:'تم إلغاء عملية البحث.'};
1613:   if(!sku.error){
1614:    const rows=sku.data||[];
1615:    if(rows.length>1)return {error:'كود الصنف غير فريد داخل هذا التكليف؛ راجع الدليل.'};
1616:    if(rows.length===1)return {type:'product',data:{product:rows[0],matchedBy:'sku'}};
1617:   }
1618:  }
1619:  return {type:'unknown',kind:'product',scanCode:raw};
1620: }
1621: async function showCounterBarcodeAlert(message,title='تعذر التعرف على الباركود',icon='error'){
1622:  if(window.Swal?.fire)await window.Swal.fire({icon,title,text:message,confirmButtonText:'حسناً'});
1623:  else toast(message,true);
1624: }
1625: async function applyResolvedCounterLocation(data){
1626:  const location=data?.location;if(!location?.id)return false;const state=getCounterScanSequenceState(),siteId=selectedCounterSiteId||'';
1627:  if(data.kind==='site'){
1628:   if(state!==0){if(siteId===location.id){toast(state===1?'Please scan a shelf barcode first.':'Finish Shelf or use Change Location before changing location.',true);return false}await showCounterBarcodeAlert('Use Change Location before selecting a different location.','Change location first','warning');return false}
1629:   const selected=await chooseCounterSite(location.id,{silent:true});if(!selected)return false;$('unifiedBarcode').value='';updateCounterScanSequenceUI();if(!stream)$('unifiedBarcode').focus();return true;
1630:  }
1631:  if(state===0){await showCounterBarcodeAlert('Please select a location first.','Location required','warning');return false}
1632:  if(state===1&&pendingSiteIntakeId&&!siteId){return applyCounterLocation(location.id,{allowPendingBranch:true})}
1633:  if(state===2){if(activeCounterShelfId===location.id)return true;await showCounterBarcodeAlert('Finish Shelf before scanning another shelf barcode.','Finish current shelf','warning');return false}
1634:  if(!siteId||!counterIsDescendantOf(location.id,siteId)||counterIsSiteLocation(location)){await showCounterBarcodeAlert('This shelf is not under the selected location or is outside your assignment.','Shelf not assigned','warning');return false}
1635:  const applied=await applyCounterLocation(location.id);if(applied&&!stream)$('unifiedBarcode').focus();return applied;
1636: }
1637: async function handleUnifiedBarcodeEntry(options={}){
1638:  const sourceType=options.source||'manual',isCurrent=typeof options.isCurrent==='function'?options.isCurrent:()=>true;
1639:  const code=String(options.code??$('unifiedBarcode').value??'').trim();if(!code)return;
1640:  if(!session||session.status!=='active'||member?.status!=='active'){toast('يظهر المسح بعد بدء العملية واعتماد عضويتك.',true);return}
1641:  if(!isCurrent())return;
1642:  const sequenceAtStart=getCounterScanSequenceState(),siteAtStart=selectedCounterSiteId||'',shelfAtStart=activeCounterShelfId||'';
1643:  clearCounterSmartSearch();$('unifiedBarcode').value=code;setCounterBusy('scan',true);
1644:  try{
1645:   const resolved=await resolveBarcode(code,{isCurrent});if(!isCurrent())return;
1646:   if(sequenceAtStart!==getCounterScanSequenceState()||siteAtStart!==(selectedCounterSiteId||'')||shelfAtStart!==(activeCounterShelfId||'')){
1647:    await showCounterBarcodeAlert('تغير الفرع أو الرف أثناء التحقق؛ أعد المسح ضمن الموقع الحالي.','تغير سياق المسح','warning');return;
1648:   }
1649:   if(resolved?.type==='unknown'){
1650:    if(sequenceAtStart<2){await captureUnknownLocationBarcode(code,sequenceAtStart);return}
1651:    await beginUnknownProductDraft(code);return;
1652:   }
1653:   if(resolved?.error){
1654:    if(resolved.error==='PENDING_UNRESOLVED_OFFLINE'||resolved.error==='الباركود غير معروف'){
1655:     if(sequenceAtStart<2){await captureUnknownLocationBarcode(code,sequenceAtStart);return}
1656:     if(sourceType==='manual'){const suggestions=await runCounterSmartSearch(code,{quiet:true});if(suggestions.length)return}
1657:     await beginUnknownProductDraft(code);return;
1658:    }
1659:    await showCounterBarcodeAlert(resolved.error,'تعذر قراءة الرمز','warning');return;
1660:   }
1661:   if(resolved.type==='location'){await applyResolvedCounterLocation(resolved.data);return}
1662:   const matched=resolved.data?.product,matchedUnit=resolved.type==='unit'?resolved.data.unit:null;
1663:   if(!matched?.id){await beginUnknownProductDraft(code);return}
1664:   if(getCounterScanSequenceState()!==2){await showCounterBarcodeAlert('أكمل مسح الفرع والرف أولاً.','تسلسل الجرد','warning');return}
1665:   if(fastMode&&resolved.type==='unit'){
1666:    $('unifiedBarcode').value='';clearCounterSmartSearch();
1667:    await showCounterBarcodeAlert('Fast Scan يسمح بالوحدة الأساسية فقط. أوقفه لاختيار وحدة بديلة.','Fast Scan: Base Unit Only','error');
1668:    if(!stream)$('unifiedBarcode').focus();return;
1669:   }
1670:   if(product){
1671:    if(product.id!==matched.id){await showCounterBarcodeAlert('يوجد صنف غير محفوظ حالياً. احفظه أو امسح المسودة قبل مسح صنف آخر.','أكمل الصنف الحالي','warning');return}
1672:    const scanUnit=matchedUnit||counterUnitRows(product).find(unit=>unit.isBase);
1673:    if(!scanUnit||$('unit').value!==scanUnit.name){await showCounterBarcodeAlert('الباركود يخص وحدة مختلفة. احفظ السطر الحالي قبل تغيير وحدة العد.','وحدة مختلفة','warning');return}
1674:    $('quantity').value=Number($('quantity').value||0)+1;scannedProductCode=code;$('unifiedBarcode').value='';
1675:    if(!stream)$('unifiedBarcode').focus();await persistCounterDraft();toast('تم التعرف على '+(matchedUnit?'الوحدة '+matchedUnit.name:'الصنف')+' وإضافة وحدة واحدة');return;
1676:   }
1677:   await activateCounterProduct(matched,matchedUnit,code,isCurrent);
1678:   if(product&&(pendingSiteIntakeId||pendingShelfIntakeId)){
1679:    pendingIntakeDraft={product_id:matched.id,scan_code:code,quantity:1,unit:matchedUnit?.name||matched.base_unit||'',site_location_id:selectedCounterSiteId||$('counterSite').value||null,site_intake_id:pendingSiteIntakeId||null,shelf_location_id:activeCounterShelfId||$('location').value||null,shelf_intake_id:pendingShelfIntakeId||null,note:''};
1680:    $('saveBtn').textContent='حفظ السجل الميداني والمتابعة';$('saveBtn').classList.add('cf-pending-save');$('expectedPanel').classList.add('hidden');await persistCounterDraft();
1681:   }
1682:  }finally{setCounterBusy('scan',false)}
1683: }
1684: async function findProduct(options={}){return handleUnifiedBarcodeEntry(options)}
1685: 
1686: function counterSearchTokens(value){
1687:  const source=String(value??'').normalize('NFKC');
1688:  const tokens=source.match(/[\p{L}\p{N}]+/gu)||[];
1689:  return [...new Set(tokens.map(token=>token.toLocaleLowerCase()))].filter(token=>Array.from(token).length>=2).slice(0,6);
1690: }
1691: function buildCounterSearchTsQuery(value){
1692:  return counterSearchTokens(value).map(token=>token.replace(/[^\p{L}\p{N}]/gu,'')).filter(token=>Array.from(token).length>=2).map(token=>token+':*').join(' & ');
1693: }
1694: function normalizeCounterSearchText(value){
1695:  return String(value??'').normalize('NFKC').toLocaleLowerCase()
1696:   .replace(/[\u064B-\u065F\u0670\u0640]/gu,'')
1697:   .replace(/[أإآٱ]/gu,'ا').replace(/ى/gu,'ي').replace(/ة/gu,'ه')
1698:   .replace(/[^\p{L}\p{N}]+/gu,' ').trim();
1699: }
1700: function rankCounterSearchProducts(rows,query){
1701:  const normalizedQuery=normalizeCounterSearchText(query),tokens=counterSearchTokens(query).map(normalizeCounterSearchText).filter(Boolean);
1702:  return (rows||[]).map((row,index)=>{
1703:   const name=normalizeCounterSearchText(row?.name),sku=normalizeCounterSearchText(row?.sku),barcode=normalizeCounterSearchText(row?.barcode);
1704:   const fields=[name,sku,barcode].filter(Boolean),words=fields.flatMap(field=>field.split(' '));
1705:   let score=0;
1706:   if(normalizedQuery&&(sku===normalizedQuery||barcode===normalizedQuery))score+=180;
1707:   if(normalizedQuery&&name===normalizedQuery)score+=160;
1708:   if(normalizedQuery&&[name,sku,barcode].some(field=>field.startsWith(normalizedQuery)))score+=80;
1709:   for(const token of tokens){
1710:    if(barcode.split(' ').some(word=>word.startsWith(token)))score+=32;
1711:    else if(sku.split(' ').some(word=>word.startsWith(token)))score+=24;
1712:    else if(name.split(' ').some(word=>word.startsWith(token)))score+=16;
1713:    else if(words.some(word=>word.includes(token)))score+=5;
1714:   }
1715:   return {row,score,index};
1716:  }).sort((a,b)=>b.score-a.score||String(a.row?.name||'').localeCompare(String(b.row?.name||''),'ar')||a.index-b.index).map(item=>item.row);
1717: }
1718: function clearCounterSmartSearch(){
1719:  if(counterSearchTimer){clearTimeout(counterSearchTimer);counterSearchTimer=null}
1720:  counterSearchRequestSeq++;counterSearchMatches=[];
1721:  const box=$('productSearchResults'),status=$('productSearchStatus'),input=$('unifiedBarcode');
1722:  if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','false')}
1723:  if(status){status.textContent='';status.classList.add('hidden')}
1724:  if(input)input.setAttribute('aria-expanded','false');
1725: }
1726: function renderCounterSmartSearch(rows){
1727:  const box=$('productSearchResults'),status=$('productSearchStatus');
1728:  if(!box||!status)return;
1729:  counterSearchMatches=rows||[];
1730:  box.innerHTML=counterSearchMatches.map(row=>{
1731:   const name=row.name||row.sku||row.barcode||'صنف بدون اسم';
1732:   const meta=[row.sku?'SKU: '+row.sku:'',row.barcode?'باركود: '+row.barcode:'',row.category||''].filter(Boolean).join(' · ');
1733:   return '<button type="button" class="counter-search-result" data-product-search-id="'+esc(row.id)+'" aria-label="اختيار '+esc(name)+'"><span class="counter-search-result-main"><strong>'+esc(name)+'</strong><small>'+esc(meta||'لا توجد بيانات إضافية')+'</small></span><span class="tag counter-search-result-unit">'+esc(row.base_unit||'وحدة')+'</span></button>';
1734:  }).join('');
1735:  const hasRows=counterSearchMatches.length>0;
1736:  box.classList.toggle('hidden',!hasRows);box.setAttribute('aria-busy','false');
1737:  $('unifiedBarcode').setAttribute('aria-expanded',String(hasRows));
1738:  status.textContent=hasRows?'نتائج مطابقة: '+counterSearchMatches.length.toLocaleString('ar-EG'):'لا توجد أصناف مطابقة';
1739:  status.classList.remove('hidden');
1740: }
1741: async function runCounterSmartSearch(value,{quiet=false,requestSeq=null}={}){
1742:  const sequence=requestSeq===null?++counterSearchRequestSeq:requestSeq;
1743:  if(sequence!==counterSearchRequestSeq)return [];
1744:  const query=String(value||'').trim(),stage=getCounterScanSequenceState(),box=$('productSearchResults'),status=$('productSearchStatus');
1745:  if(!session||session.status!=='active'||member?.status!=='active'||!project||product){
1746:   if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','false')}
1747:   if(status){status.textContent='';status.classList.add('hidden')}
1748:   $('unifiedBarcode').setAttribute('aria-expanded','false');return [];
1749:  }
1750:  if(stage===0){
1751:   const normalized=normalizeCounterSearchText(query);
1752:   if(Array.from(normalized).length<2){
1753:    if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','false')}
1754:    if(status){status.textContent='';status.classList.add('hidden')}
1755:    $('unifiedBarcode').setAttribute('aria-expanded','false');return [];
1756:   }
1757:   const projectId=project.id,sessionId=session.id,memberId=member.id;
1758:   const rows=(counterSites||[]).map(row=>{
1759:    const name=normalizeCounterSearchText(row.name),code=normalizeCounterSearchText(row.code);
1760:    const score=(name===normalized?100:name.startsWith(normalized)?80:name.includes(normalized)?50:0)+(code===normalized?90:code.startsWith(normalized)?60:code.includes(normalized)?20:0);
1761:    return {row,score};
1762:   }).filter(x=>x.score>0).sort((a,b)=>b.score-a.score||String(a.row.name||'').localeCompare(String(b.row.name||''),'ar')).slice(0,12).map(x=>x.row);
1763:   if(sequence!==counterSearchRequestSeq||project?.id!==projectId||session?.id!==sessionId||member?.id!==memberId)return [];
1764:   counterSearchMatches=rows;
1765:   box.innerHTML=rows.map(row=>'<button type="button" class="counter-search-result" data-product-search-id="site:'+esc(row.id)+'" aria-label="اختيار الفرع '+esc(row.name)+'"><span class="counter-search-result-main"><strong>'+esc(row.name||row.code||'فرع')+'</strong><small>فرع / مخزن · '+esc(row.code||'')+'</small></span><span class="tag counter-search-result-unit">فرع</span></button>').join('');
1766:   box.classList.toggle('hidden',!rows.length);box.setAttribute('aria-busy','false');
1767:   $('unifiedBarcode').setAttribute('aria-expanded',String(rows.length>0));
1768:   status.textContent=rows.length?'فروع مطابقة: '+rows.length.toLocaleString('ar-EG'):'لا توجد فروع مطابقة';
1769:   status.classList.remove('hidden');return rows;
1770:  }
1771:  if(stage!==2||!buildCounterSearchTsQuery(query)){
1772:   if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','false')}
1773:   if(status){status.textContent='';status.classList.add('hidden')}
1774:   $('unifiedBarcode').setAttribute('aria-expanded','false');return [];
1775:  }
1776:  const tsQuery=buildCounterSearchTsQuery(query),projectId=project.id,sessionId=session.id,memberId=member.id;
1777:  if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','true')}
1778:  if(status){status.textContent='جارٍ البحث عن الأصناف…';status.classList.remove('hidden')}
1779:  try{
1780:   const {data,error}=await sb.from('count_products').select('id,sku,barcode,name,category,base_unit,units,image_url,catalog_product_id')
1781:    .eq('project_id',projectId).eq('is_active',true).textSearch('search_text',tsQuery,{config:'simple'}).limit(20);
1782:   if(sequence!==counterSearchRequestSeq||project?.id!==projectId||session?.id!==sessionId||member?.id!==memberId||product)return [];
1783:   if(error)throw error;
1784:   const rows=rankCounterSearchProducts(data||[],query);renderCounterSmartSearch(rows);return rows;
1785:  }catch(error){
1786:   if(sequence!==counterSearchRequestSeq||project?.id!==projectId||session?.id!==sessionId||member?.id!==memberId)return [];
1787:   console.warn('Counter smart search failed',error);
1788:   if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','false')}
1789:   $('unifiedBarcode').setAttribute('aria-expanded','false');
1790:   if(status){status.textContent='تعذر إكمال البحث. أعد المحاولة.';status.classList.remove('hidden')}
1791:   if(!quiet)toast('تعذر البحث حالياً. تحقق من الاتصال ثم أعد المحاولة.',true);return [];
1792:  }
1793: }
1794: function scheduleCounterSmartSearch(){
1795:  if(counterSearchTimer){clearTimeout(counterSearchTimer);counterSearchTimer=null}
1796:  const sequence=++counterSearchRequestSeq,query=$('unifiedBarcode').value.trim(),stage=getCounterScanSequenceState();
1797:  counterSearchMatches=[];
1798:  const box=$('productSearchResults'),status=$('productSearchStatus');
1799:  if(box){box.innerHTML='';box.classList.add('hidden');box.setAttribute('aria-busy','false')}
1800:  if(status){status.textContent='';status.classList.add('hidden')}
```

# Lines 3487-3735 (Total 249)
3487:    const changeUnit=row.entry_kind==='count'&&Boolean(product)&&allowed.length>1;
3488:    const unitMarkup=changeUnit?'<div class="field"><label for="ownerCockpitEditUnit">الوحدة</label><select id="ownerCockpitEditUnit">'+allowed.map(x=>'<option value="'+esc(x.name)+'" '+(x.name===row.unit?'selected':'')+'>'+esc(x.name)+'</option>').join('')+'</select></div>':'<div class="field"><label>الوحدة</label><input value="'+esc(row.unit||'')+'" disabled></div>';
3489:    const step=product&&readProductUnitMeta(product.units,product.base_unit).decimal_precision===0?'1':'any';
3490:    const result=await window.Swal.fire({title:'تعديل سجل العد',html:'<div class="cf-owner-cockpit-edit-form" dir="rtl"><div class="field"><label for="ownerCockpitEditQuantity">الكمية المسجلة</label><input id="ownerCockpitEditQuantity" type="number" step="'+step+'" value="'+esc(row.quantity)+'"></div>'+unitMarkup+'<p class="hint">حقول هوية السجل والعملية والعداد والموقع والباركود ثابتة.</p></div>',showCancelButton:true,confirmButtonText:'حفظ التعديل',cancelButtonText:'إلغاء',reverseButtons:true,focusConfirm:false,allowOutsideClick:false,customClass:{popup:'cf-swal-popup'},
3491:     preConfirm:()=>{const input=$('ownerCockpitEditQuantity'),raw=String(input?.value||'').trim(),quantity=Number(raw);if(!raw||!Number.isFinite(quantity)){window.Swal.showValidationMessage('أدخل كمية رقمية صالحة.');return false;}if(row.entry_kind==='count'&&quantity<0){window.Swal.showValidationMessage('كمية العد لا يمكن أن تكون سالبة.');return false;}if((action==='add_piece'||action==='add_unit')&&quantity<=0){window.Swal.showValidationMessage('الإضافة يجب أن تكون كمية موجبة.');return false;}if(action==='delete_card'&&quantity>=0){window.Swal.showValidationMessage('حدث حذف البطاقة يجب أن يبقى كمية سالبة.');return false;}const unit=changeUnit?String($('ownerCockpitEditUnit')?.value||''):String(row.unit||'');if(product&&!options.some(x=>x.name===unit)){window.Swal.showValidationMessage('الوحدة غير مسجلة لهذا الصنف.');return false;}return {quantity,unit};}
3492:    });
3493:    if(!result.isConfirmed||!result.value)return;const quantity=Number(result.value.quantity),unit=String(result.value.unit||row.unit||''),chosen=options.find(x=>x.name===unit);
3494:    if(product&&!chosen)throw new Error('الوحدة غير موجودة في دليل وحدات الصنف.');
3495:    const payload={quantity};if(changeUnit)payload.unit=unit;
3496:    if(row.entry_kind==='correction'){const oldBase=Number(row.base_quantity??Number(row.quantity)*Number(row.unit_factor_to_base||1)),newBase=quantity*(chosen?.factor??Number(row.unit_factor_to_base||1));if(action==='delete_card')payload.correction_target_quantity=0;else{const target=Number(row.correction_target_quantity)-oldBase+newBase;if(!Number.isFinite(target)||target<0)throw new Error('الكمية الجديدة تتجاوز الرصيد المستهدف.');payload.correction_target_quantity=target;}}
3497:    if(!await confirmAction('سيتم تحديث سجل العد المحدد فقط مع إعادة حساب كمية الأساس. السبب (للتأكيد فقط وغير محفوظ): '+reason,{title:'تأكيد تعديل سجل العد',confirmText:'تأكيد التعديل'}))return;
3498:    const {data,error}=await db.from('count_entries').update(payload).eq('id',row.id).eq('project_id',row.project_id).select('id,quantity,unit,base_quantity,correction_target_quantity').maybeSingle();
3499:    if(error)throw error;if(!data){notify('لم يتم تعديل سجل مطابق أو لا توجد صلاحية للوصول إليه.',true);return;}
3500:    notify('تم تعديل السجل المحدد؛ لم تتغير هوية السجل أو العملية أو الموقع أو الرصيد المتوقع.');await loadOwnerCockpitPage(state.ownerCockpitPage);
3501:   }
3502:   async function deleteOwnerCockpitEntry(entryId){
3503:    if(!await ownerCockpitAssertOwner())return;const row=state.ownerCockpitRows.find(x=>x.id===entryId);if(!row){notify('السجل غير موجود في الصفحة الحالية. أعد تحميل البيانات.',true);return;}
3504:    const reason=await promptReason('اكتب سبباً للتأكيد. تنبيه: سياسة النظام الحالية تمنع حفظ أحداث تدقيق المالك؛ هذا السبب لن يُحفظ في قاعدة البيانات، وسيظهر فقط في نافذة التأكيد التالية.',{title:'سبب حذف سجل العد'});if(!reason)return;
3505:    const impact=row.entry_kind==='correction'?'حذف سجل التصحيح سيعكس أثره ويعيد احتساب الإجمالي من الأحداث المتبقية. ':'حذف سجل العد سيزيل أثر هذه الحركة من الإجمالي. ';
3506:    if(!await confirmAction(impact+'حذف سجل العد '+ownerCockpitShortId(row.id)+'؟ قد تمنع علاقة بتنبيه أو صورة أو حلّ باركود أو حدث لاحق التنفيذ. السبب (للتأكيد فقط وغير محفوظ): '+reason,{title:'تأكيد حذف سجل العد',confirmText:'حذف السجل'}))return;
3507:    const {data,error}=await db.from('count_entries').delete().eq('id',row.id).eq('project_id',row.project_id).select('id').maybeSingle();
3508:    if(error){if(error.code==='23503'||/foreign key|violates.*constraint|still referenced/i.test(String(error.message||''))){notify('قاعدة البيانات منعت الحذف لحماية تنبيه أو صورة أو حلّ باركود أو حدث لاحق. لم تُحذف أي بيانات تابعة.',true);return;}throw error;}
3509:    if(!data){notify('لم يتم حذف سجل مطابق أو لا توجد صلاحية للوصول إليه.',true);return;}
3510:    notify('تم حذف السجل المحدد فقط؛ لم تُحذف أي سجلات مرتبطة تلقائياً.');
3511:    const left=Math.max(0,Number(state.ownerCockpitTotalFiltered||0)-1),pages=Math.max(1,Math.ceil(left/state.ownerCockpitPageSize));await loadOwnerCockpitPage(Math.min(state.ownerCockpitPage,pages));
3512:   }
3513:   function renderOwnerCockpitVariance(data){
3514:    const rows=Array.isArray(data?.locations)?data.locations:[],variance=Number(data?.counted_quantity_total||0)-Number(data?.expected_quantity_total||0);
3515:    const values=[['المتوقع',ownerCockpitFormat(data?.expected_quantity_total)],['المعدود',ownerCockpitFormat(data?.counted_quantity_total)],['الفرق',ownerCockpitFormat(variance)],['التغطية',Number.isFinite(Number(data?.coverage_percent_total))?ownerCockpitFormat(data.coverage_percent_total)+'%':'—']];
3516:    $('ownerCockpitVarianceSummary').innerHTML=values.map((x,i)=>'<div class="stat"><small>'+esc(x[0])+'</small><strong'+(i===2&&variance<0?' style="color:var(--red)"':i===2&&variance>0?' style="color:var(--amber)"':'')+'>'+esc(x[1])+'</strong></div>').join('');
3517:    if(!rows.length){$('ownerCockpitVarianceTable').innerHTML='<div class="empty">لا توجد أرصدة متوقعة أو سجلات معدودة لهذه العملية.</div>';return;}
3518:    $('ownerCockpitVarianceTable').innerHTML='<table><thead><tr><th>الموقع</th><th>المتوقع</th><th>المعدود</th><th>الفرق</th><th>التغطية</th><th>الحالة</th></tr></thead><tbody>'+rows.map(row=>{const v=Number(row.variance_quantity||0);return '<tr><td><b>'+esc(row.path||row.name||'غير محدد')+'</b></td><td>'+esc(ownerCockpitFormat(row.expected_quantity))+'</td><td>'+esc(ownerCockpitFormat(row.counted_quantity))+'</td><td><b'+(v<0?' style="color:var(--red)"':v>0?' style="color:var(--amber)"':'')+'>'+esc(ownerCockpitFormat(v))+'</b></td><td>'+esc(ownerCockpitFormat(row.coverage_percent))+'%</td><td>'+esc(statusName(row.status))+'</td></tr>';}).join('')+'</tbody></table>';
3519:   }
3520:   async function loadOwnerCockpitVariance(sessionId){
3521:    if(!await ownerCockpitAssertOwner())return;
3522:    if(!sessionId){$('ownerCockpitVarianceSummary').innerHTML='<div class="stat"><small>المتوقع</small><strong>—</strong></div><div class="stat"><small>المعدود</small><strong>—</strong></div><div class="stat"><small>الفرق</small><strong>—</strong></div><div class="stat"><small>التغطية</small><strong>—</strong></div>';$('ownerCockpitVarianceTable').innerHTML='<div class="empty">اختر عملية جرد لعرض فروقات المواقع.</div>';return;}
3523:    $('ownerCockpitVarianceTable').innerHTML='<div class="empty">جارٍ احتساب الفروقات من محرك التسوية…</div>';
3524:    const {data,error}=await db.rpc('count_session_heatmap',{p_session_id:sessionId});if(error)throw error;renderOwnerCockpitVariance(Array.isArray(data)?(data[0]||{}):(data||{}));
3525:   }
3526:   async function loadOwnerCockpit(){
3527:    if(!await ownerCockpitAssertOwner())return;ownerCockpitPopulateFilters();$('ownerCockpitSearch').value=state.ownerCockpitSearch||'';
3528:    $('ownerCockpitVarianceSession').onchange=()=>loadOwnerCockpitVariance($('ownerCockpitVarianceSession').value).catch(e=>fail('تعذر تحميل الفروقات',e));
3529:    $('ownerCockpitProjectFilter').onchange=()=>{ownerCockpitPopulateFilters();loadOwnerCockpitPage(1).catch(e=>fail('تعذر تحميل السجلات',e));};
3530:    $('ownerCockpitSessionFilter').onchange=()=>loadOwnerCockpitPage(1).catch(e=>fail('تعذر تحميل السجلات',e));
3531:    $('ownerCockpitApplyFilters').onclick=()=>{state.ownerCockpitSearch=String($('ownerCockpitSearch').value||'').trim();loadOwnerCockpitPage(1).catch(e=>fail('تعذر تطبيق الفلاتر',e));};
3532:    $('ownerCockpitClearFilters').onclick=()=>{$('ownerCockpitProjectFilter').value='';$('ownerCockpitSessionFilter').value='';$('ownerCockpitSearch').value='';state.ownerCockpitSearch='';ownerCockpitPopulateFilters();loadOwnerCockpitPage(1).catch(e=>fail('تعذر مسح الفلاتر',e));};
3533:    $('ownerCockpitPrev').onclick=()=>loadOwnerCockpitPage(state.ownerCockpitPage-1).catch(e=>fail('تعذر تحميل الصفحة السابقة',e));
3534:    $('ownerCockpitNext').onclick=()=>loadOwnerCockpitPage(state.ownerCockpitPage+1).catch(e=>fail('تعذر تحميل الصفحة التالية',e));
3535:    $('ownerCockpitRefresh').onclick=()=>loadOwnerCockpit().catch(e=>fail('تعذر تحديث اللوحة',e));
3536:    await loadOwnerCockpitPage(1);if($('ownerCockpitVarianceSession').value)await loadOwnerCockpitVariance($('ownerCockpitVarianceSession').value);
3537:   }
3538: 
3539:  async function loadAudit(){
3540:   if(!state.project)return;
3541:   return withTableSkeletons([['auditTable',5,5]],async()=>{
3542:    const {data,error}=await db.from('count_audit_log').select('id,actor_id,action,entity_type,entity_id,details,created_at').eq('project_id',state.project.id).order('created_at',{ascending:false}).limit(100);
3543:    if(error){$('auditTable').innerHTML='<div class="empty">تعذر تحميل سجل الأحداث. حاول تحديث الصفحة.</div>';return;}
3544:    $('auditTable').innerHTML=(data||[]).length?'<table><thead><tr><th>التوقيت</th><th>الحدث</th><th>الكيان</th><th>تفاصيل</th><th>المنفذ</th></tr></thead><tbody>'+data.map(x=>'<tr><td>'+date(x.created_at)+'</td><td>'+esc(auditActionLabel(x.action))+'</td><td>'+esc(auditEntityLabel(x.entity_type))+'<span class="sub">—</span></td><td>'+esc(auditDetailsSummary(x.details))+'</td><td>مستخدم مخوّل</td></tr>').join('')+'</tbody></table>':'<div class="empty">لا توجد أحداث مسجلة.</div>';
3545:   });
3546:  }
3547: 
3548: 
3549: const CF_MAX_ITEM_ROWS=250000;
3550: const CF_UNIT_CLASSES=[
3551:  {value:'count',label:'عدد / قطعة',precision:0,aliases:['each','ea','pc','pcs','piece','pieces','unit','units','dozen','dz','box','boxes','carton','cartons','case','cases','pack','packet','عدد','قطعة','وحدة','حبة','علبة','كرتونة','كرتون','عبوة','باكيت','دستة']},
3552:  {value:'mass',label:'وزن / كتلة',precision:3,aliases:['kg','kgs','kilogram','kilograms','g','gm','gram','grams','mg','milligram','milligrams','oz','ounce','ounces','ton','tons','tonne','tonnes','lb','lbs','pound','pounds','كجم','كيلوجرام','كيلوغرام','كيلو جرام','كيلو','جم','جرام','غرام','مجم','ملجم','مليجرام','طن','أطنان','رطل']},
3553:  {value:'volume',label:'حجم / سعة',precision:3,aliases:['l','lt','liter','litre','liters','litres','ml','milliliter','millilitre','m3','cm3','لتر','مل','مليلتر','ملي لتر','متر مكعب','سم مكعب']},
3554:  {value:'length',label:'طول',precision:3,aliases:['m','meter','metre','meters','metres','cm','centimeter','centimetre','mm','millimeter','millimetre','km','inch','in','inches','ft','foot','feet','كيلومتر','متر','سم','سنتيمتر','مم','ملليمتر']},
3555:  {value:'area',label:'مساحة',precision:3,aliases:['m2','sqm','cm2','sqft','ft2','square meter','square metre','متر مربع','سم مربع','متر²','سم²']},
3556:  {value:'other',label:'وحدة خاصة / تعبئة',precision:3,aliases:[]}
3557: ];
3558: const CF_UNIT_META_FLAG='__countflow_unit_meta';
3559: function normalizeUnitName(value){
3560:  return String(value??'').normalize('NFKC').trim().toLocaleLowerCase()
3561:   .replace(/[ًٌٍَُِّْـ]/g,'').replace(/[.\s_-]+/g,' ');
3562: }
3563: function inferProductUnitClass(unitName){
3564:  const normalized=normalizeUnitName(unitName),compact=normalized.replace(/\s+/g,'');
3565:  for(const cls of CF_UNIT_CLASSES){
3566:   if(cls.value==='other')continue;
3567:   if(cls.aliases.some(alias=>normalizeUnitName(alias)===normalized||normalizeUnitName(alias).replace(/\s+/g,'')===compact))return cls.value;
3568:  }
3569:  return 'other';
3570: }
3571: function defaultProductUnitPrecision(unitClass){
3572:  const entry=CF_UNIT_CLASSES.find(x=>x.value===unitClass);return entry?entry.precision:3;
3573: }
3574: function deriveItemMetadata(barcode,unitClass='count'){
3575:  const selected=CF_UNIT_CLASSES.some(item=>item.value===unitClass)?unitClass:'other';
3576:  const code=String(barcode??'').trim(),barcodeType=code?cfResolveBarcodeType(code,'AUTO'):'INTERNAL';
3577:  return {unit_class:selected,decimal_precision:defaultProductUnitPrecision(selected),item_kind:selected==='mass'?'WEIGHED':(code?(barcodeType==='INTERNAL'?'NO_BARCODE':'BARCODED'):'NO_BARCODE'),barcode_type:barcodeType};
3578: }
3579: function applyDerivedItemMetadata(prefix='global'){
3580:  const barcodeInput=$(prefix==='global'?'globalBarcode':prefix==='unit'?'barcode':'clientProductBarcode');
3581:  const classInput=$(prefix+'UnitClass'),metadata=deriveItemMetadata(barcodeInput?.value||'',classInput?.value||'count');
3582:  const hint=$(prefix==='global'?'globalBarcodeHint':'barcodeHint');
3583:  if(hint)hint.textContent='نوع الباركود ودقة الكمية يحددهما النظام تلقائياً من طول الرمز وطريقة العد.';
3584:  return metadata;
3585: }
3586: function setProjectBaseUnit(value='',preserveExisting=true){
3587:  const select=$('baseUnit');if(!select)return;
3588:  const unitClass=$('unitClass')?.value||'count',choices=CF_BASE_UNIT_SUGGESTIONS[unitClass]||CF_BASE_UNIT_SUGGESTIONS.count;
3589:  const current=String(value||'').trim(),legacy=!!(preserveExisting&&current&&!choices.includes(current));
3590:  select.innerHTML='<option value="">اختر الوحدة الأساسية</option>'+choices.map(item=>'<option value="'+esc(item)+'">'+esc(item)+'</option>').join('')+(legacy?'<option value="'+esc(current)+'">'+esc(current)+' — وحدة محفوظة</option>':'');
3591:  select.value=current&&(choices.includes(current)||legacy)?current:'';
3592: }
3593: 
3594: function productUnitRows(units){
3595:  return Array.isArray(units)?units.filter(row=>!(row&&typeof row==='object'&&row[CF_UNIT_META_FLAG]===true)):[];
3596: }
3597: function cfGs1CheckDigit(payload){const code=String(payload||'');if(!/^[0-9]+$/.test(code))return null;let sum=0,weight=3;for(let i=code.length-1;i>=0;i--){sum+=Number(code[i])*weight;weight=weight===3?1:3;}return (10-(sum%10))%10;}
3598: function cfIsValidGtin(code){const value=String(code||'');if(!/^[0-9]+$/.test(value)||![8,12,13,14].includes(value.length))return false;return Number(value.slice(-1))===cfGs1CheckDigit(value.slice(0,-1));}
3599: function cfResolveBarcodeType(code,requested='AUTO'){const value=String(code??'').trim(),kind=String(requested||'AUTO').toUpperCase();if(!value)return null;if(value!==String(code)||/[\u0000-\u001f\u007f]/.test(value))throw new Error('الباركود يحتوي مسافات طرفية أو رموز تحكم غير مسموحة.');if(kind==='AUTO'||kind==='UNKNOWN'){if(/^[0-9]+$/.test(value)&&[8,12,13,14].includes(value.length)){if(!cfIsValidGtin(value))throw new Error('رقم GTIN غير صحيح: راجع الطول ورقم التحقق GS1.');return ({8:'EAN8',12:'UPC_A',13:'EAN13',14:'GTIN14'})[value.length];}if(/^CFI-[A-F0-9-]{8,48}$/.test(value))return 'INTERNAL';if(!/^[ -~]{1,48}$/.test(value))throw new Error('Code 128 يقبل 1 إلى 48 حرفاً قابلاً للطباعة.');return 'CODE128';}if(['EAN8','UPC_A','EAN13','GTIN14'].includes(kind)){const lengths={EAN8:8,UPC_A:12,EAN13:13,GTIN14:14};if(value.length!==lengths[kind]||!cfIsValidGtin(value))throw new Error('الباركود '+kind+' غير صحيح أو رقم التحقق GS1 غير مطابق.');return kind;}if(kind==='INTERNAL'){if(!/^CFI-[A-F0-9-]{8,48}$/.test(value))throw new Error('المعرف الداخلي يجب أن يبدأ بـ CFI-.');return 'INTERNAL';}if(kind==='CODE128'){if(!/^[ -~]{1,48}$/.test(value))throw new Error('قيمة Code 128 يجب أن تكون 1 إلى 48 حرفاً قابلاً للطباعة.');return 'CODE128';}throw new Error('نوع الباركود المحدد غير مدعوم.');}
3600: function cfIsRestrictedCirculationBarcode(code){const value=String(code||'');return /^2[0-9]\d{11}$/.test(value)&&cfIsValidGtin(value);}
3601: function cfGenerateInternalBarcode(){const digits=[];while(digits.length<10){const bytes=new Uint8Array(20);crypto.getRandomValues(bytes);for(const byte of bytes){if(byte<250&&digits.length<10)digits.push(String(byte%10));}}const payload='20'+digits.join('');return payload+String(cfGs1CheckDigit(payload));}
3602: function cfParseUnitRows(value){if(Array.isArray(value))return value;const raw=String(value??'').trim();if(!raw)return [];try{const parsed=JSON.parse(raw);if(Array.isArray(parsed))return parsed;}catch(_){}return raw.split('|').map(part=>{const bits=part.trim().split(/[:=]/);if(bits.length<2)return null;const factor=Number(bits[1]);return bits[0].trim()&&Number.isFinite(factor)?{name:bits[0].trim(),factor_to_base:factor}:null;}).filter(Boolean);}
3603: function readProductUnitMeta(units,baseUnit){const meta=Array.isArray(units)?units.find(row=>row&&typeof row==='object'&&row[CF_UNIT_META_FLAG]===true):null,allowed=CF_UNIT_CLASSES.map(x=>x.value),validClass=meta&&allowed.includes(meta.unit_class),unitClass=validClass?meta.unit_class:inferProductUnitClass(baseUnit),precision=Number(meta?.decimal_precision);return {unit_class:unitClass,decimal_precision:Number.isInteger(precision)&&precision>=0&&precision<=6?precision:defaultProductUnitPrecision(unitClass),item_kind:['BARCODED','WEIGHED','NO_BARCODE'].includes(meta?.item_kind)?meta.item_kind:(unitClass==='mass'?'WEIGHED':'BARCODED'),barcode_type:['EAN8','UPC_A','EAN13','GTIN14','CODE128','INTERNAL'].includes(meta?.barcode_type)?meta.barcode_type:'AUTO',inferred:!validClass};}
3604: function withProductUnitMeta(units,unitClass,decimalPrecision,extra={}){const selected=CF_UNIT_CLASSES.some(x=>x.value===unitClass)?unitClass:'other',precision=Number(decimalPrecision);if(!Number.isInteger(precision)||precision<0||precision>6)throw new Error('دقة الكسور يجب أن تكون من صفر إلى 6 منازل عشرية.');const itemKind=['BARCODED','WEIGHED','NO_BARCODE'].includes(extra.item_kind)?extra.item_kind:null,barcodeType=['EAN8','UPC_A','EAN13','GTIN14','CODE128','INTERNAL'].includes(extra.barcode_type)?extra.barcode_type:null;return [...productUnitRows(units),{[CF_UNIT_META_FLAG]:true,unit_class:selected,decimal_precision:precision,...(itemKind?{item_kind:itemKind}:{}),...(barcodeType?{barcode_type:barcodeType}:{})}];}
3605: 
3606: function setUnitMetaFields(prefix,units,baseUnit){const meta=readProductUnitMeta(units,baseUnit),cls=$(prefix+'UnitClass');if(cls){if(!Array.from(cls.options).some(option=>option.value===meta.unit_class)){const legacy=document.createElement('option');legacy.value=meta.unit_class;legacy.textContent='وحدة محفوظة من سجل سابق';legacy.dataset.legacy='true';cls.appendChild(legacy);}cls.value=meta.unit_class;}}
3607: function getUnitMetaFields(prefix,units,extra={}){const cls=$(prefix+'UnitClass'),barcode=$(prefix==='global'?'globalBarcode':prefix==='unit'?'barcode':'clientProductBarcode'),unitClass=cls?.value||'count',derived=deriveItemMetadata(barcode?.value||'',unitClass);return withProductUnitMeta(units,unitClass,derived.decimal_precision,{item_kind:extra.item_kind||derived.item_kind,barcode_type:extra.barcode_type||derived.barcode_type});}
3608: 
3609:  function renderCatalogUnitEditor(containerId,units=[]){const el=$(containerId);if(!el)return;const list=productUnitRows(units).map(u=>({name:String(u?.name||''),factor_to_base:String(u?.factor_to_base??u?.conversion_factor??u?.factor??''),barcode:String(u?.barcode||''),barcode_type:String(u?.barcode_type||'AUTO')}));el.innerHTML=(list.length?list:[{name:'',factor_to_base:'',barcode:'',barcode_type:'AUTO'}]).map(u=>'<div class="product-unit-row" data-catalog-unit-row><div class="field"><label>اسم الوحدة البديلة</label><input data-catalog-unit-name value="'+esc(u.name)+'" maxlength="40"></div><div class="field"><label>تعادل من وحدة الأساس</label><input data-catalog-unit-factor type="number" min="0.000001" step="0.000001" value="'+esc(u.factor_to_base)+'"></div><div class="field"><label>باركود الوحدة (اختياري)</label><input data-catalog-unit-barcode value="'+esc(u.barcode)+'" maxlength="120" inputmode="text"></div><button type="button" class="danger" data-catalog-unit-remove>إزالة</button></div>').join('');el.querySelectorAll('[data-catalog-unit-remove]').forEach(b=>b.onclick=()=>{b.closest('[data-catalog-unit-row]')?.remove();if(!el.querySelector('[data-catalog-unit-row]'))renderCatalogUnitEditor(containerId,[]);});}
3610:  function readCatalogUnits(containerId,baseUnit,primaryBarcode=null){const el=$(containerId);if(!el)throw new Error('محرر الوحدات غير متاح.');const out=[],seen=new Set(),codes=new Set(),base=String(baseUnit||'').trim().toLocaleLowerCase();if(primaryBarcode)codes.add(String(primaryBarcode).trim().toLowerCase());for(const row of el.querySelectorAll('[data-catalog-unit-row]')){const name=row.querySelector('[data-catalog-unit-name]').value.trim(),raw=row.querySelector('[data-catalog-unit-factor]').value.trim(),barcode=row.querySelector('[data-catalog-unit-barcode]')?.value.trim()||'',requested=row.querySelector('[data-catalog-unit-barcode-type-legacy]')?.value||'AUTO';if(!name&&!raw&&!barcode)continue;if(!name||!raw)throw new Error('أكمل اسم الوحدة البديلة ومعامل التحويل معاً.');const key=name.toLocaleLowerCase(),factor=Number(raw);if(key===base)throw new Error('الوحدة البديلة يجب أن تختلف عن وحدة الأساس.');if(seen.has(key))throw new Error('لا تكرر اسم الوحدة البديلة.');if(!Number.isFinite(factor)||factor<=0||factor>1000000000)throw new Error('معامل التحويل يجب أن يكون رقماً موجباً وصالحاً.');const unit={name,factor_to_base:factor};if(barcode){const type=cfResolveBarcodeType(barcode,requested);if(codes.has(barcode.toLowerCase()))throw new Error('لا يمكن تكرار الباركود بين الصنف ووحداته أو داخل الوحدات.');codes.add(barcode.toLowerCase());unit.barcode=barcode;unit.barcode_type=type;}seen.add(key);out.push(unit);}return out;}
3611:  
3612: const CF_BASE_UNIT_SUGGESTIONS={
3613:  count:['قطعة','حبة','عدد','وحدة','علبة','كرتونة','كرتون','عبوة','باكيت','دستة','each','ea','piece','pc','pcs','unit','dozen','dz'],
3614:  mass:['كجم','جرام','جم','ملجم','طن','kilogram','kg','gram','g','mg','oz','ounce','lb','رطل'],
3615:  volume:['لتر','مليلتر','ملليلتر','متر مكعب','liter','litre','l','ml'],
3616:  length:['متر','سم','مم','كيلومتر','بوصة','قدم','meter','metre','m','cm','mm','km','inch','in','ft'],
3617:  area:['متر مربع','سم مربع','m2','sqm','sqft','ft2'],
3618:  other:['وحدة','عبوة']
3619: };
3620: const CF_PRODUCT_CATEGORY_SUGGESTIONS=[
3621:  'مواد غذائية','أغذية جافة','مشروبات','ألبان وأجبان','مخبوزات','لحوم ودواجن',
3622:  'أسماك ومأكولات بحرية','خضروات وفاكهة','مجمدات','حلويات وتسالي','منظفات',
3623:  'عناية شخصية','ورقيات ومناديل','مستلزمات منزلية','أدوات ومعدات',
3624:  'ملابس ومنسوجات','إلكترونيات','قطع غيار','مواد خام','مواد تعبئة وتغليف','مستلزمات تشغيل'
3625: ];
3626: function getCatalogCategoryChoices(){
3627:  const saved=[
3628:   ...(Array.isArray(state.catalogProducts)?state.catalogProducts.map(row=>row?.category):[]),
3629:   ...(Array.isArray(state.catalogClientRows)?state.catalogClientRows.map(row=>row?.category_override):[])
3630:  ];
3631:  const unique=new Map();
3632:  [...CF_PRODUCT_CATEGORY_SUGGESTIONS,...saved].forEach(raw=>{
3633:   const value=String(raw??'').trim();
3634:   if(value&&value.length<=120&&!unique.has(value.toLocaleLowerCase()))unique.set(value.toLocaleLowerCase(),value);
3635:  });
3636:  return [...unique.values()].sort((a,b)=>a.localeCompare(b,'ar'));
3637: }
3638: function setCatalogCategoryPicker(prefix,value=''){
3639:  const select=$(prefix+'CategoryChoice'),backing=$(prefix+'Category'),custom=$(prefix+'CategoryCustom');
3640:  if(!select||!backing||!custom)return;
3641:  const current=String(value??'').trim(),choices=getCatalogCategoryChoices();
3642:  const known=choices.find(item=>item.toLocaleLowerCase()===current.toLocaleLowerCase());
3643:  const legacy=current&&!known?current:'';
3644:  select.innerHTML='<option value="">بدون تصنيف</option>'
3645:   +choices.map(item=>'<option value="'+esc(item)+'">'+esc(item)+'</option>').join('')
3646:   +(legacy?'<option value="'+esc(legacy)+'" data-legacy="true">'+esc(legacy)+' — تصنيف محفوظ</option>':'')
3647:   +'<option value="__cf_add_category__">+ إضافة تصنيف جديد</option>';
3648:  select.value=known||legacy||'';
3649:  backing.value=current;
3650:  custom.value='';
3651:  custom.classList.add('hidden');
3652: }
3653: function bindCatalogCategoryPickers(){
3654:  ['global','client'].forEach(prefix=>{
3655:   const select=$(prefix+'CategoryChoice'),backing=$(prefix+'Category'),custom=$(prefix+'CategoryCustom');
3656:   if(!select||!backing||!custom||select.dataset.bound==='true')return;
3657:   select.dataset.bound='true';
3658:   select.addEventListener('change',()=>{
3659:    if(select.value==='__cf_add_category__'){
3660:     custom.classList.remove('hidden');custom.value='';backing.value='';custom.focus();return;
3661:    }
3662:    custom.classList.add('hidden');custom.value='';backing.value=select.value||'';
3663:   });
3664:   custom.addEventListener('input',()=>{backing.value=custom.value.trim();});
3665:   custom.addEventListener('blur',()=>{custom.value=custom.value.trim();backing.value=custom.value;});
3666:  });
3667: }
3668: function renderGlobalBarcodeStatus(){
3669:  const input=$('globalBarcode'),status=$('globalBarcodeStatus'),hint=$('globalBarcodeHint'),copy=$('globalBarcodeCopy');
3670:  if(!input||!status)return;
3671:  const code=String(input.value||'').trim();
3672:  if(copy)copy.disabled=!code;
3673:  if(!code){status.dataset.state='empty';status.textContent='لم يُدخل باركود بعد.';if(hint)hint.textContent='يمكنك إدخال باركود المورد أو توليد نمط RCN-13 محلي يبدأ بـ 20 مع رقم تحقق. التوليد لا يعني تخصيص البادئة أو اعتمادها من GS1.';return;}
3674:  try{
3675:   const type=cfResolveBarcodeType(code,'AUTO');
3676:   if(cfIsRestrictedCirculationBarcode(code)){
3677:    status.dataset.state='restricted';
3678:    status.textContent='نمط RCN-13 محلي مقيّد · رقم تحقق Mod-10 صحيح · ليس GTIN عالمياً.';
3679:    if(hint)hint.textContent='هذا تحقق شكلي فقط؛ لا يثبت تخصيص نطاق من GS1. استخدمه داخل بيئة مقيدة، وبعد اعتماد منظمة GS1 المحلية عند الحاجة.';
3680:   }else if(type==='INTERNAL'){
3681:    status.dataset.state='internal';status.textContent='معرف CountFlow داخلي CFI؛ ليس باركود EAN/UPC.';
3682:    if(hint)hint.textContent='يظل معرف CFI متاحاً للسجلات القديمة وللأصناف التي لا تحمل باركوداً خارجياً.';
3683:   }else{
3684:    status.dataset.state='valid';status.textContent='باركود '+type+' · الطول ورقم التحقق صحيحان.';
3685:    if(hint)hint.textContent='تم التحقق من صيغة الرمز ورقم التحقق قبل الحفظ؛ سيعيد الخادم التحقق عند الكتابة.';
3686:   }
3687:  }catch(error){
3688:   status.dataset.state='invalid';status.textContent='الرمز غير صالح: '+String(error?.message||error);
3689:   if(hint)hint.textContent='راجع عدد الأرقام ونوع الرمز ورقم التحقق، ثم أعد المحاولة.';
3690:  }
3691: }
3692: async function generateUniqueGlobalRestrictedBarcode(){
3693:  for(let attempt=0;attempt<8;attempt++){
3694:   const candidate=cfGenerateInternalBarcode();
3695:   const [primary,alternate,aliases]=await Promise.all([
3696:    db.from('count_catalog_products').select('id').ilike('barcode',candidate).limit(1),
3697:    db.from('count_catalog_products').select('id').contains('units',[{barcode:candidate}]).limit(1),
3698:    db.from('count_catalog_product_identifiers').select('id').or('normalized_value.eq.'+candidate+',identifier_value.eq.'+candidate).limit(1)
3699:   ]);
3700:   if(primary.error)throw primary.error;
3701:   if(alternate.error)throw alternate.error;
3702:   if(aliases.error)throw aliases.error;
3703:   if(!(primary.data||[]).length&&!(alternate.data||[]).length&&!(aliases.data||[]).length)return candidate;
3704:  }
3705:  throw new Error('تعذر توليد رمز غير مستخدم بعد عدة محاولات؛ أعد المحاولة.');
3706: }
3707: async function handleGenerateGlobalBarcode(){
3708:  const button=$('globalGenerateBarcode');if(button.disabled)return;
3709:  button.disabled=true;
3710:  try{
3711:   const code=await generateUniqueGlobalRestrictedBarcode();
3712:   $('globalBarcode').value=code;
3713:   
3714:   
3715:   renderGlobalBarcodeStatus();
3716:   $('globalBarcode').focus();$('globalBarcode').select();
3717:   notify('تم توليد نمط RCN-13 بالبادئة 20 ورقم تحقق صحيح؛ يلزم اعتماد GS1 المحلي للتداول المقيد الرسمي.');
3718:  }catch(error){fail('تعذر توليد الرمز المحلي',error);}
3719:  finally{button.disabled=false;}
3720: }
3721: async function copyGlobalBarcode(){
3722:  const code=String($('globalBarcode')?.value||'').trim();
3723:  if(!code)return notify('لا يوجد رمز لنسخه.',true);
3724:  try{
3725:   if(!navigator.clipboard?.writeText)throw new Error('CLIPBOARD_UNAVAILABLE');
3726:   await navigator.clipboard.writeText(code);
3727:   notify('تم نسخ الباركود.');
3728:  }catch(_){
3729:   $('globalBarcode').focus();$('globalBarcode').select();
3730:   notify('تم تحديد الرمز؛ انسخه باستخدام Ctrl+C أو أمر النسخ في جهازك.',true);
3731:  }
3732: }
3733: function getGlobalBaseUnitValue(){
3734:  const select=$('globalBaseUnitChoice'),backing=$('globalBaseUnit');
3735:  const value=String(select?.value||'').trim();
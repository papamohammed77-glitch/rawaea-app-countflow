# Section 13: Product Units, Barcode Generation and Unit Metadata

**Line Range:** Lines 3601 to 3900 (Total: 300 lines)
**Purpose:** Implements internal barcode generation and product-unit metadata parsing, normalization, and catalog unit editors.
**Contents:**
- Internal barcode generation: `cfGenerateInternalBarcode`.
- Unit metadata read/write and editor helpers: `cfParseUnitRows`, `readProductUnitMeta`, `withProductUnitMeta`, `setUnitMetaFields`, and `getUnitMetaFields`.
- Catalog unit editor functions include `renderCatalogUnitEditor` and `readCatalogUnits`.

---

## Verbatim Code

```text
3601 |function cfGenerateInternalBarcode(){const digits=[];while(digits.length<10){const bytes=new Uint8Array(20);crypto.getRandomValues(bytes);for(const byte of bytes){if(byte<250&&digits.length<10)digits.push(String(byte%10));}}const payload='20'+digits.join('');return payload+String(cfGs1CheckDigit(payload));}
3602 |function cfParseUnitRows(value){if(Array.isArray(value))return value;const raw=String(value??'').trim();if(!raw)return [];try{const parsed=JSON.parse(raw);if(Array.isArray(parsed))return parsed;}catch(_){}return raw.split('|').map(part=>{const bits=part.trim().split(/[:=]/);if(bits.length<2)return null;const factor=Number(bits[1]);return bits[0].trim()&&Number.isFinite(factor)?{name:bits[0].trim(),factor_to_base:factor}:null;}).filter(Boolean);}
3603 |function readProductUnitMeta(units,baseUnit){const meta=Array.isArray(units)?units.find(row=>row&&typeof row==='object'&&row[CF_UNIT_META_FLAG]===true):null,allowed=CF_UNIT_CLASSES.map(x=>x.value),validClass=meta&&allowed.includes(meta.unit_class),unitClass=validClass?meta.unit_class:inferProductUnitClass(baseUnit),precision=Number(meta?.decimal_precision);return {unit_class:unitClass,decimal_precision:Number.isInteger(precision)&&precision>=0&&precision<=6?precision:defaultProductUnitPrecision(unitClass),item_kind:['BARCODED','WEIGHED','NO_BARCODE'].includes(meta?.item_kind)?meta.item_kind:(unitClass==='mass'?'WEIGHED':'BARCODED'),barcode_type:['EAN8','UPC_A','EAN13','GTIN14','CODE128','INTERNAL'].includes(meta?.barcode_type)?meta.barcode_type:'AUTO',inferred:!validClass};}
3604 |function withProductUnitMeta(units,unitClass,decimalPrecision,extra={}){const selected=CF_UNIT_CLASSES.some(x=>x.value===unitClass)?unitClass:'other',precision=Number(decimalPrecision);if(!Number.isInteger(precision)||precision<0||precision>6)throw new Error('دقة الكسور يجب أن تكون من صفر إلى 6 منازل عشرية.');const itemKind=['BARCODED','WEIGHED','NO_BARCODE'].includes(extra.item_kind)?extra.item_kind:null,barcodeType=['EAN8','UPC_A','EAN13','GTIN14','CODE128','INTERNAL'].includes(extra.barcode_type)?extra.barcode_type:null;return [...productUnitRows(units),{[CF_UNIT_META_FLAG]:true,unit_class:selected,decimal_precision:precision,...(itemKind?{item_kind:itemKind}:{}),...(barcodeType?{barcode_type:barcodeType}:{})}];}
3605 |
3606 |function setUnitMetaFields(prefix,units,baseUnit){const meta=readProductUnitMeta(units,baseUnit),cls=$(prefix+'UnitClass');if(cls){if(!Array.from(cls.options).some(option=>option.value===meta.unit_class)){const legacy=document.createElement('option');legacy.value=meta.unit_class;legacy.textContent='وحدة محفوظة من سجل سابق';legacy.dataset.legacy='true';cls.appendChild(legacy);}cls.value=meta.unit_class;}}
3607 |function getUnitMetaFields(prefix,units,extra={}){const cls=$(prefix+'UnitClass'),barcode=$(prefix==='global'?'globalBarcode':prefix==='unit'?'barcode':'clientProductBarcode'),unitClass=cls?.value||'count',derived=deriveItemMetadata(barcode?.value||'',unitClass);return withProductUnitMeta(units,unitClass,derived.decimal_precision,{item_kind:extra.item_kind||derived.item_kind,barcode_type:extra.barcode_type||derived.barcode_type});}
3608 |
3609 | function renderCatalogUnitEditor(containerId,units=[]){const el=$(containerId);if(!el)return;const list=productUnitRows(units).map(u=>({name:String(u?.name||''),factor_to_base:String(u?.factor_to_base??u?.conversion_factor??u?.factor??''),barcode:String(u?.barcode||''),barcode_type:String(u?.barcode_type||'AUTO')}));el.innerHTML=(list.length?list:[{name:'',factor_to_base:'',barcode:'',barcode_type:'AUTO'}]).map(u=>'<div class="product-unit-row" data-catalog-unit-row><div class="field"><label>اسم الوحدة البديلة</label><input data-catalog-unit-name value="'+esc(u.name)+'" maxlength="40"></div><div class="field"><label>تعادل من وحدة الأساس</label><input data-catalog-unit-factor type="number" min="0.000001" step="0.000001" value="'+esc(u.factor_to_base)+'"></div><div class="field"><label>باركود الوحدة (اختياري)</label><input data-catalog-unit-barcode value="'+esc(u.barcode)+'" maxlength="120" inputmode="text"></div><button type="button" class="danger" data-catalog-unit-remove>إزالة</button></div>').join('');el.querySelectorAll('[data-catalog-unit-remove]').forEach(b=>b.onclick=()=>{b.closest('[data-catalog-unit-row]')?.remove();if(!el.querySelector('[data-catalog-unit-row]'))renderCatalogUnitEditor(containerId,[]);});}
3610 | function readCatalogUnits(containerId,baseUnit,primaryBarcode=null){const el=$(containerId);if(!el)throw new Error('محرر الوحدات غير متاح.');const out=[],seen=new Set(),codes=new Set(),base=String(baseUnit||'').trim().toLocaleLowerCase();if(primaryBarcode)codes.add(String(primaryBarcode).trim().toLowerCase());for(const row of el.querySelectorAll('[data-catalog-unit-row]')){const name=row.querySelector('[data-catalog-unit-name]').value.trim(),raw=row.querySelector('[data-catalog-unit-factor]').value.trim(),barcode=row.querySelector('[data-catalog-unit-barcode]')?.value.trim()||'',requested=row.querySelector('[data-catalog-unit-barcode-type-legacy]')?.value||'AUTO';if(!name&&!raw&&!barcode)continue;if(!name||!raw)throw new Error('أكمل اسم الوحدة البديلة ومعامل التحويل معاً.');const key=name.toLocaleLowerCase(),factor=Number(raw);if(key===base)throw new Error('الوحدة البديلة يجب أن تختلف عن وحدة الأساس.');if(seen.has(key))throw new Error('لا تكرر اسم الوحدة البديلة.');if(!Number.isFinite(factor)||factor<=0||factor>1000000000)throw new Error('معامل التحويل يجب أن يكون رقماً موجباً وصالحاً.');const unit={name,factor_to_base:factor};if(barcode){const type=cfResolveBarcodeType(barcode,requested);if(codes.has(barcode.toLowerCase()))throw new Error('لا يمكن تكرار الباركود بين الصنف ووحداته أو داخل الوحدات.');codes.add(barcode.toLowerCase());unit.barcode=barcode;unit.barcode_type=type;}seen.add(key);out.push(unit);}return out;}
3611 | 
3612 |const CF_BASE_UNIT_SUGGESTIONS={
3613 | count:['قطعة','حبة','عدد','وحدة','علبة','كرتونة','كرتون','عبوة','باكيت','دستة','each','ea','piece','pc','pcs','unit','dozen','dz'],
3614 | mass:['كجم','جرام','جم','ملجم','طن','kilogram','kg','gram','g','mg','oz','ounce','lb','رطل'],
3615 | volume:['لتر','مليلتر','ملليلتر','متر مكعب','liter','litre','l','ml'],
3616 | length:['متر','سم','مم','كيلومتر','بوصة','قدم','meter','metre','m','cm','mm','km','inch','in','ft'],
3617 | area:['متر مربع','سم مربع','m2','sqm','sqft','ft2'],
3618 | other:['وحدة','عبوة']
3619 |};
3620 |const CF_PRODUCT_CATEGORY_SUGGESTIONS=[
3621 | 'مواد غذائية','أغذية جافة','مشروبات','ألبان وأجبان','مخبوزات','لحوم ودواجن',
3622 | 'أسماك ومأكولات بحرية','خضروات وفاكهة','مجمدات','حلويات وتسالي','منظفات',
3623 | 'عناية شخصية','ورقيات ومناديل','مستلزمات منزلية','أدوات ومعدات',
3624 | 'ملابس ومنسوجات','إلكترونيات','قطع غيار','مواد خام','مواد تعبئة وتغليف','مستلزمات تشغيل'
3625 |];
3626 |function getCatalogCategoryChoices(){
3627 | const saved=[
3628 |  ...(Array.isArray(state.catalogProducts)?state.catalogProducts.map(row=>row?.category):[]),
3629 |  ...(Array.isArray(state.catalogClientRows)?state.catalogClientRows.map(row=>row?.category_override):[])
3630 | ];
3631 | const unique=new Map();
3632 | [...CF_PRODUCT_CATEGORY_SUGGESTIONS,...saved].forEach(raw=>{
3633 |  const value=String(raw??'').trim();
3634 |  if(value&&value.length<=120&&!unique.has(value.toLocaleLowerCase()))unique.set(value.toLocaleLowerCase(),value);
3635 | });
3636 | return [...unique.values()].sort((a,b)=>a.localeCompare(b,'ar'));
3637 |}
3638 |function setCatalogCategoryPicker(prefix,value=''){
3639 | const select=$(prefix+'CategoryChoice'),backing=$(prefix+'Category'),custom=$(prefix+'CategoryCustom');
3640 | if(!select||!backing||!custom)return;
3641 | const current=String(value??'').trim(),choices=getCatalogCategoryChoices();
3642 | const known=choices.find(item=>item.toLocaleLowerCase()===current.toLocaleLowerCase());
3643 | const legacy=current&&!known?current:'';
3644 | select.innerHTML='<option value="">بدون تصنيف</option>'
3645 |  +choices.map(item=>'<option value="'+esc(item)+'">'+esc(item)+'</option>').join('')
3646 |  +(legacy?'<option value="'+esc(legacy)+'" data-legacy="true">'+esc(legacy)+' — تصنيف محفوظ</option>':'')
3647 |  +'<option value="__cf_add_category__">+ إضافة تصنيف جديد</option>';
3648 | select.value=known||legacy||'';
3649 | backing.value=current;
3650 | custom.value='';
3651 | custom.classList.add('hidden');
3652 |}
3653 |function bindCatalogCategoryPickers(){
3654 | ['global','client'].forEach(prefix=>{
3655 |  const select=$(prefix+'CategoryChoice'),backing=$(prefix+'Category'),custom=$(prefix+'CategoryCustom');
3656 |  if(!select||!backing||!custom||select.dataset.bound==='true')return;
3657 |  select.dataset.bound='true';
3658 |  select.addEventListener('change',()=>{
3659 |   if(select.value==='__cf_add_category__'){
3660 |    custom.classList.remove('hidden');custom.value='';backing.value='';custom.focus();return;
3661 |   }
3662 |   custom.classList.add('hidden');custom.value='';backing.value=select.value||'';
3663 |  });
3664 |  custom.addEventListener('input',()=>{backing.value=custom.value.trim();});
3665 |  custom.addEventListener('blur',()=>{custom.value=custom.value.trim();backing.value=custom.value;});
3666 | });
3667 |}
3668 |function renderGlobalBarcodeStatus(){
3669 | const input=$('globalBarcode'),status=$('globalBarcodeStatus'),hint=$('globalBarcodeHint'),copy=$('globalBarcodeCopy');
3670 | if(!input||!status)return;
3671 | const code=String(input.value||'').trim();
3672 | if(copy)copy.disabled=!code;
3673 | if(!code){status.dataset.state='empty';status.textContent='لم يُدخل باركود بعد.';if(hint)hint.textContent='يمكنك إدخال باركود المورد أو توليد نمط RCN-13 محلي يبدأ بـ 20 مع رقم تحقق. التوليد لا يعني تخصيص البادئة أو اعتمادها من GS1.';return;}
3674 | try{
3675 |  const type=cfResolveBarcodeType(code,'AUTO');
3676 |  if(cfIsRestrictedCirculationBarcode(code)){
3677 |   status.dataset.state='restricted';
3678 |   status.textContent='نمط RCN-13 محلي مقيّد · رقم تحقق Mod-10 صحيح · ليس GTIN عالمياً.';
3679 |   if(hint)hint.textContent='هذا تحقق شكلي فقط؛ لا يثبت تخصيص نطاق من GS1. استخدمه داخل بيئة مقيدة، وبعد اعتماد منظمة GS1 المحلية عند الحاجة.';
3680 |  }else if(type==='INTERNAL'){
3681 |   status.dataset.state='internal';status.textContent='معرف CountFlow داخلي CFI؛ ليس باركود EAN/UPC.';
3682 |   if(hint)hint.textContent='يظل معرف CFI متاحاً للسجلات القديمة وللأصناف التي لا تحمل باركوداً خارجياً.';
3683 |  }else{
3684 |   status.dataset.state='valid';status.textContent='باركود '+type+' · الطول ورقم التحقق صحيحان.';
3685 |   if(hint)hint.textContent='تم التحقق من صيغة الرمز ورقم التحقق قبل الحفظ؛ سيعيد الخادم التحقق عند الكتابة.';
3686 |  }
3687 | }catch(error){
3688 |  status.dataset.state='invalid';status.textContent='الرمز غير صالح: '+String(error?.message||error);
3689 |  if(hint)hint.textContent='راجع عدد الأرقام ونوع الرمز ورقم التحقق، ثم أعد المحاولة.';
3690 | }
3691 |}
3692 |async function generateUniqueGlobalRestrictedBarcode(){
3693 | for(let attempt=0;attempt<8;attempt++){
3694 |  const candidate=cfGenerateInternalBarcode();
3695 |  const [primary,alternate,aliases]=await Promise.all([
3696 |   db.from('count_catalog_products').select('id').ilike('barcode',candidate).limit(1),
3697 |   db.from('count_catalog_products').select('id').contains('units',[{barcode:candidate}]).limit(1),
3698 |   db.from('count_catalog_product_identifiers').select('id').or('normalized_value.eq.'+candidate+',identifier_value.eq.'+candidate).limit(1)
3699 |  ]);
3700 |  if(primary.error)throw primary.error;
3701 |  if(alternate.error)throw alternate.error;
3702 |  if(aliases.error)throw aliases.error;
3703 |  if(!(primary.data||[]).length&&!(alternate.data||[]).length&&!(aliases.data||[]).length)return candidate;
3704 | }
3705 | throw new Error('تعذر توليد رمز غير مستخدم بعد عدة محاولات؛ أعد المحاولة.');
3706 |}
3707 |async function handleGenerateGlobalBarcode(){
3708 | const button=$('globalGenerateBarcode');if(button.disabled)return;
3709 | button.disabled=true;
3710 | try{
3711 |  const code=await generateUniqueGlobalRestrictedBarcode();
3712 |  $('globalBarcode').value=code;
3713 |  
3714 |  
3715 |  renderGlobalBarcodeStatus();
3716 |  $('globalBarcode').focus();$('globalBarcode').select();
3717 |  notify('تم توليد نمط RCN-13 بالبادئة 20 ورقم تحقق صحيح؛ يلزم اعتماد GS1 المحلي للتداول المقيد الرسمي.');
3718 | }catch(error){fail('تعذر توليد الرمز المحلي',error);}
3719 | finally{button.disabled=false;}
3720 |}
3721 |async function copyGlobalBarcode(){
3722 | const code=String($('globalBarcode')?.value||'').trim();
3723 | if(!code)return notify('لا يوجد رمز لنسخه.',true);
3724 | try{
3725 |  if(!navigator.clipboard?.writeText)throw new Error('CLIPBOARD_UNAVAILABLE');
3726 |  await navigator.clipboard.writeText(code);
3727 |  notify('تم نسخ الباركود.');
3728 | }catch(_){
3729 |  $('globalBarcode').focus();$('globalBarcode').select();
3730 |  notify('تم تحديد الرمز؛ انسخه باستخدام Ctrl+C أو أمر النسخ في جهازك.',true);
3731 | }
3732 |}
3733 |function getGlobalBaseUnitValue(){
3734 | const select=$('globalBaseUnitChoice'),backing=$('globalBaseUnit');
3735 | const value=String(select?.value||'').trim();
3736 | if(backing)backing.value=value;
3737 | return value;
3738 |}
3739 |function setGlobalBaseUnit(value='',preserveExisting=true){
3740 | const select=$('globalBaseUnitChoice'),backing=$('globalBaseUnit');
3741 | if(!select||!backing)return;
3742 | const current=String(value||'').trim(),unitClass=$('globalUnitClass')?.value||'other';
3743 | const choices=CF_BASE_UNIT_SUGGESTIONS[unitClass]||[];
3744 | const legacy=!!(preserveExisting&&current&&!choices.includes(current));
3745 | select.innerHTML='<option value="">اختر الوحدة الأساسية</option>'+choices.map(item=>'<option value="'+esc(item)+'">'+esc(item)+'</option>').join('')+(legacy?'<option value="'+esc(current)+'" data-legacy="true">'+esc(current)+' — وحدة محفوظة من سجل سابق</option>':'');
3746 | select.value=current&&(choices.includes(current)||legacy)?current:'';
3747 | backing.value=select.value;
3748 | const hint=$('globalBaseUnitHint');
3749 | if(hint)hint.textContent=unitClass==='mass'?'وحدات الكتلة المتاحة: كجم، جرام، ملجم، طن، رطل وغيرها من الوحدات المعتمدة.':unitClass==='count'?'وحدات العدد المتاحة: قطعة، علبة، كرتونة، عبوة وغيرها.':'اختر وحدة من القائمة المقيدة حسب نمط القياس؛ القيم القديمة تظهر للقراءة والتحرير فقط.';
3750 |}
3751 |function setClientBaseUnit(value='',preserveExisting=true){
3752 | const select=$('clientProductUnit');if(!select)return;
3753 | const current=String(value||'').trim(),unitClass=$('clientUnitClass')?.value||'other';
3754 | const choices=CF_BASE_UNIT_SUGGESTIONS[unitClass]||[];
3755 | const legacy=!!(preserveExisting&&current&&!choices.includes(current));
3756 | select.innerHTML='<option value="">اختر الوحدة الأساسية</option>'+choices.map(item=>'<option value="'+esc(item)+'">'+esc(item)+'</option>').join('')+(legacy?'<option value="'+esc(current)+'" data-legacy="true">'+esc(current)+' — وحدة محفوظة</option>':'');
3757 | select.value=current&&(choices.includes(current)||legacy)?current:'';
3758 |}
3759 |function bindGlobalBaseUnitSelector(){
3760 | const select=$('globalBaseUnitChoice'),unitClass=$('globalUnitClass'),clientUnitClass=$('clientUnitClass');
3761 | if(!select||select.dataset.bound==='true')return;
3762 | select.dataset.bound='true';
3763 | select.addEventListener('change',()=>getGlobalBaseUnitValue());
3764 | unitClass?.addEventListener('change',()=>{
3765 |  const current=getGlobalBaseUnitValue(),dimension=inferProductUnitClass(current);
3766 |  const keep=current&&(CF_BASE_UNIT_SUGGESTIONS[unitClass.value]||[]).includes(current);
3767 |  setGlobalBaseUnit(keep?current:(unitClass.value==='mass'?'كجم':''),false);
3768 | });
3769 | clientUnitClass?.addEventListener('change',()=>{
3770 |  const current=$('clientProductUnit')?.value||'';
3771 |  const choices=CF_BASE_UNIT_SUGGESTIONS[clientUnitClass.value]||[];
3772 |  setClientBaseUnit(choices.includes(current)?current:'',false);
3773 | });
3774 |}
3775 |function updateCatalogFilterSummary(){
3776 | const summary=$('catalogFilterSummary');if(!summary)return;
3777 | const view=state.catalogView==='project'?'أصناف التكليف الحالي':'كل الأصناف';
3778 | const client=$('catalogClientScope');
3779 | const clientName=client?.selectedOptions?.[0]?.textContent?.trim()||'غير محددة';
3780 | const statusLabels={active:'النشطة',inactive:'الموقوفة',all:'كل الحالات'};
3781 | const status=statusLabels[$('catalogStatusFilter')?.value||'active']||'النشطة';
3782 | const category=String($('catalogCategoryFilter')?.value||'').trim();
3783 | const term=String($('catalogSearch')?.value||'').trim();
3784 | const parts=[view];
3785 | if(state.catalogView==='global')parts.push('بيانات المؤسسة: '+clientName);
3786 | else if(state.project?.client_id)parts.push('المؤسسة المرتبطة: '+clientName);
3787 | parts.push('الحالة: '+status);
3788 | if(category)parts.push('التصنيف: '+category);
3789 | if(term)parts.push('بحث: '+term.slice(0,28)+(term.length>28?'…':''));
3790 | summary.textContent=parts.join(' · ');
3791 |}
3792 |function syncCatalogScopeControls(){
3793 | const select=$('catalogClientScope');if(!select)return;
3794 | const projectMode=state.catalogView==='project';
3795 | if(projectMode){
3796 |  const projectClient=state.project?.client_id||'';
3797 |  select.value=projectClient;
3798 |  state.catalogClientId=projectClient||null;
3799 | }else if(state.catalogClientId!==undefined){
3800 |  select.value=state.catalogClientId||'';
3801 | }
3802 | select.disabled=projectMode;
3803 | // The client-scope selector remains fully functional; helper prose is intentionally not rendered.
3804 | updateCatalogFilterSummary();
3805 |}
3806 |function switchCatalogView(view){
3807 |  const allowed=['global','project'];state.catalogView=allowed.includes(view)?view:'global';
3808 |  syncCatalogScopeControls();
3809 |  $('catalogGlobalView').classList.toggle('hidden',state.catalogView!=='global');
3810 |  $('projectProductsView').classList.toggle('hidden',state.catalogView!=='project');
3811 |  $('itemsListWorkspace').classList.remove('hidden');
3812 |  $('projectProductScopeNotice').classList.toggle('hidden',!!state.project);
3813 |  $('projectProductsContent').classList.toggle('hidden',!state.project);
3814 |  $('catalogProductEditor').classList.add('hidden');
3815 |  if($('catalogMode'))$('catalogMode').value=state.catalogView;
3816 |  if(state.catalogView==='project'){
3817 |   renderProductImportSessions();
3818 |   if(state.project)loadProductsPage(1,$('catalogSearch')?.value.trim()||'').catch(e=>fail('تعذر تحميل أصناف ملف التكليف',e));
3819 |  }else{
3820 |   refreshClientCatalogPermission().then(()=>loadCatalog()).catch(e=>fail('تعذر تحميل دليل الأصناف الموحد',e));
3821 |  }
3822 | }
3823 | async function attachClientCatalogProductToProject(clientProductId,button=null){
3824 | const project=state.project,clientId=state.catalogClientId;
3825 | if(!project?.id||!project.client_id)return notify('ملف التكليف الحالي غير مرتبط بمؤسسة؛ لا يمكن ربط أصناف دليل المؤسسة به.',true);
3826 | if(clientId!==project.client_id)return notify('اختر نفس المؤسسة المرتبطة بملف التكليف قبل الإضافة.',true);
3827 | if(!state.platformOwner&&!state.canManageClientCatalog)return notify('لا تملك صلاحية إدارة دليل المؤسسة.',true);
3828 | if((state.sessions||[]).some(item=>['active','paused','review'].includes(item.status)))return notify('قائمة الأصناف مقفلة أثناء جلسة جرد نشطة أو متوقفة أو قيد المراجعة. أتمم الجلسة أولاً.',true);
3829 | const mapping=(state.catalogClientRows||[]).find(item=>item.id===clientProductId&&item.is_active);
3830 | if(!mapping)return notify('مواءمة المؤسسة غير نشطة أو لم تعد متاحة. حدّث الدليل ثم أعد المحاولة.',true);
3831 | const product=(state.catalogProducts||[]).find(item=>item.id===mapping.catalog_product_id);
3832 | if(!product||!product.is_active)return notify('الصنف غير نشط أو لم يعد متاحاً.',true);
3833 | const projectId=project.id;
3834 | if(button)button.disabled=true;
3835 | try{
3836 |  const {data,error}=await db.rpc('count_attach_catalog_product',{
3837 |   p_project_id:projectId,p_client_product_id:clientProductId,p_expected_qty:null
3838 |  });
3839 |  if(error)throw error;
3840 |  if(state.project?.id!==projectId)return;
3841 |  await loadProductsPage(1,state.productQuery||'');
3842 |  $('kProducts').textContent=String(state.productTotal||0);
3843 |  notify(data?.already_linked
3844 |   ?'هذا الصنف مرتبط بالفعل بملف التكليف؛ لم يُنشأ سجل مكرر.'
3845 |   :'تم إضافة الصنف ونسخ وحدته الأساسية ووحداته البديلة وباركوداتها إلى أصناف التكليف. لم يُنشأ رصيد مرجعي أو حركة جرد.');
3846 | }catch(error){
3847 |  fail('تعذر ربط صنف المؤسسة بملف التكليف',error);
3848 | }finally{if(button)button.disabled=false;}
3849 |}
3850 |function updateCatalogImportActions(){
3851 | const client=state.catalogClientId?state.clients.find(item=>item.id===state.catalogClientId&&item.status==='active'):null;
3852 | const target=$('clientCatalogImportTarget');if(target)target.textContent=client?'وجهة الاستيراد: '+client.name+' · مطابقة أو إنشاء وربط تلقائي.':'وجهة الاستيراد: غير مرتبط بمؤسسة.';
3853 |}
3854 |function bindCatalogImportActions(){
3855 | $('clientCatalogImportPreview').onclick=previewClientCatalogImport;$('clientCatalogImportCommit').onclick=commitClientCatalogImport;$('clientCatalogImportReset').onclick=resetClientCatalogImport;
3856 |}
3857 |function openItemsImportModal(){
3858 | const modal=$('itemsImportModal');
3859 | if(state.catalogView==='project'){
3860 |  if(!state.project)return notify('اختر ملف التكليف أولاً.',true);
3861 |  $('clientCatalogImportContext').classList.add('hidden');$('projectProductImportContext').classList.remove('hidden');
3862 |  $('itemsImportContext').textContent='الوجهة: التكليف الحالي؛ الكمية المرجعية والموقع والجلسة تبقى في مسار الاستيراد التشغيلي.';
3863 |  modal.classList.remove('hidden');$('projectProductImportTools').open=true;$('productImportFile').focus();return;
3864 | }
3865 | if(!state.platformOwner)return notify('استيراد الأصناف متاح لمالك المنصة فقط.',true);
3866 | const client=state.catalogClientId?state.clients.find(item=>item.id===state.catalogClientId&&item.status==='active'):null;
3867 | if(state.catalogClientId&&!client)return notify('المؤسسة المحددة غير نشطة. غيّر النطاق إلى غير مرتبط أو اختر مؤسسة نشطة.',true);
3868 | if(client&&!state.canManageClientCatalog)return notify('لا تملك صلاحية إدارة أصناف المؤسسة.',true);
3869 | $('projectProductImportContext').classList.add('hidden');$('clientCatalogImportContext').classList.remove('hidden');
3870 | $('clientCatalogImportTarget').textContent=client?'وجهة الاستيراد: '+client.name+'.':'وجهة الاستيراد: غير مرتبط بمؤسسة.';
3871 | $('itemsImportContext').textContent=client?'الوجهة: '+client.name+'؛ تتم مطابقة الصنف أو إنشاؤه ثم ربطه.':'الوجهة: غير مرتبط؛ تتم مطابقة الصنف أو إنشاؤه دون مواءمة مؤسسة.';
3872 | modal.classList.remove('hidden');$('clientCatalogImportTools').open=true;$('clientCatalogImportFile').focus();
3873 |}
3874 |function closeItemsImportModal(){$('itemsImportModal').classList.add('hidden');}
3875 |$('catalogImportOpen').onclick=openItemsImportModal;
3876 |$('itemsImportClose').onclick=closeItemsImportModal;
3877 |$('itemsImportModal').addEventListener('click',event=>{if(event.target===$('itemsImportModal'))closeItemsImportModal();});
3878 |function resetItemUnitsEditor(units=[]){
3879 | const host=$('itemUnitsEditor');if(!host)return;
3880 | const rows=productUnitRows(Array.isArray(units)?units:[]).map(u=>({name:String(u?.name||''),factor:String(u?.factor_to_base??u?.conversion_factor??u?.factor??''),barcode:String(u?.barcode||'')}));
3881 | host.innerHTML=(rows.length?rows:[{name:'',factor:'',barcode:''}]).map(u=>'<div class="product-unit-row" data-item-unit-row><div class="field"><label>اسم الوحدة</label><input data-item-unit-name maxlength="40" value="'+esc(u.name)+'"></div><div class="field"><label>معامل التحويل</label><input data-item-unit-factor type="number" min="0.000001" step="0.000001" value="'+esc(u.factor)+'"></div><div class="field"><label>باركود الوحدة (اختياري)</label><input data-item-unit-barcode maxlength="120" value="'+esc(u.barcode)+'"></div><button type="button" class="danger" data-item-unit-remove>إزالة</button></div>').join('');
3882 | host.querySelectorAll('[data-item-unit-remove]').forEach(b=>b.onclick=()=>{b.closest('[data-item-unit-row]')?.remove();if(!host.querySelector('[data-item-unit-row]'))resetItemUnitsEditor([]);});
3883 |}
3884 |function readItemUnits(baseUnit,primaryBarcode){
3885 | const host=$('itemUnitsEditor'),units=[],names=new Set(),codes=new Set([String(primaryBarcode||'').toLowerCase()]);
3886 | for(const row of host.querySelectorAll('[data-item-unit-row]')){
3887 |  const name=row.querySelector('[data-item-unit-name]').value.trim(),raw=row.querySelector('[data-item-unit-factor]').value.trim(),barcode=row.querySelector('[data-item-unit-barcode]').value.trim();
3888 |  if(!name&&!raw&&!barcode)continue;
3889 |  if(!name||!raw)throw new Error('أكمل اسم الوحدة ومعامل التحويل.');
3890 |  const key=normalizeUnitName(name),factor=Number(raw);
3891 |  if(key===normalizeUnitName(baseUnit)||names.has(key))throw new Error('الوحدة البديلة مكررة أو تطابق وحدة الأساس.');
3892 |  if(!Number.isFinite(factor)||factor<=0||factor>1000000000)throw new Error('معامل التحويل غير صالح.');
3893 |  const item={name,factor_to_base:factor};
3894 |  if(barcode){const normalized=barcode.toLowerCase();if(codes.has(normalized))throw new Error('لا يمكن تكرار الباركود بين الصنف ووحداته.');item.barcode=barcode;item.barcode_type=cfResolveBarcodeType(barcode,'AUTO');codes.add(normalized);}
3895 |  names.add(key);units.push(item);
3896 | }
3897 | return units;
3898 |}
3899 |function renderItemBaseUnits(current='',method=null){
3900 | const type=method||$('itemCountingMethod')?.value||'count',choices=CF_BASE_UNIT_SUGGESTIONS[type]||CF_BASE_UNIT_SUGGESTIONS.count,select=$('itemBaseUnit');
```

# Units, barcode validation, metadata and category choices
> Verbatim source excerpts from main; no app source edits.
### countflow-admin.html:3888-4106

```javascript
 {value:'other',label:'وحدة خاصة / تعبئة',precision:3,aliases:[]}
];
const CF_UNIT_META_FLAG='__countflow_unit_meta';
function normalizeUnitName(value){
 return String(value??'').normalize('NFKC').trim().toLocaleLowerCase()
  .replace(/[ًٌٍَُِّْـ]/g,'').replace(/[.\s_-]+/g,' ');
}
function inferProductUnitClass(unitName){
 const normalized=normalizeUnitName(unitName),compact=normalized.replace(/\s+/g,'');
 for(const cls of CF_UNIT_CLASSES){
  if(cls.value==='other')continue;
  if(cls.aliases.some(alias=>normalizeUnitName(alias)===normalized||normalizeUnitName(alias).replace(/\s+/g,'')===compact))return cls.value;
 }
 return 'other';
}
function defaultProductUnitPrecision(unitClass){
 const entry=CF_UNIT_CLASSES.find(x=>x.value===unitClass);return entry?entry.precision:3;
}
function deriveItemMetadata(barcode,unitClass='count'){
 const selected=CF_UNIT_CLASSES.some(item=>item.value===unitClass)?unitClass:'other';
 const code=String(barcode??'').trim(),barcodeType=code?cfResolveBarcodeType(code,'AUTO'):'INTERNAL';
 return {unit_class:selected,decimal_precision:defaultProductUnitPrecision(selected),item_kind:selected==='mass'?'WEIGHED':(code?(barcodeType==='INTERNAL'?'NO_BARCODE':'BARCODED'):'NO_BARCODE'),barcode_type:barcodeType};
}
function applyDerivedItemMetadata(prefix='global'){
 const barcodeInput=$(prefix==='global'?'globalBarcode':prefix==='unit'?'barcode':'clientProductBarcode');
 const classInput=$(prefix+'UnitClass'),metadata=deriveItemMetadata(barcodeInput?.value||'',classInput?.value||'count');
 const hint=$(prefix==='global'?'globalBarcodeHint':'barcodeHint');
 if(hint)hint.textContent='نوع الباركود ودقة الكمية يحددهما النظام تلقائياً من طول الرمز وطريقة العد.';
 return metadata;
}
function setProjectBaseUnit(value='',preserveExisting=true){
 const select=$('baseUnit');if(!select)return;
 const unitClass=$('unitClass')?.value||'count',choices=CF_BASE_UNIT_SUGGESTIONS[unitClass]||CF_BASE_UNIT_SUGGESTIONS.count;
 const current=String(value||'').trim(),legacy=!!(preserveExisting&&current&&!choices.includes(current));
 select.innerHTML='<option value="">اختر الوحدة الأساسية</option>'+choices.map(item=>'<option value="'+esc(item)+'">'+esc(item)+'</option>').join('')+(legacy?'<option value="'+esc(current)+'">'+esc(current)+' — وحدة محفوظة</option>':'');
 select.value=current&&(choices.includes(current)||legacy)?current:'';
}

function productUnitRows(units){
 return Array.isArray(units)?units.filter(row=>!(row&&typeof row==='object'&&row[CF_UNIT_META_FLAG]===true)):[];
}
function cfGs1CheckDigit(payload){const code=String(payload||'');if(!/^[0-9]+$/.test(code))return null;let sum=0,weight=3;for(let i=code.length-1;i>=0;i--){sum+=Number(code[i])*weight;weight=weight===3?1:3;}return (10-(sum%10))%10;}
function cfIsValidGtin(code){const value=String(code||'');if(!/^[0-9]+$/.test(value)||![8,12,13,14].includes(value.length))return false;return Number(value.slice(-1))===cfGs1CheckDigit(value.slice(0,-1));}
function cfResolveBarcodeType(code,requested='AUTO'){const value=String(code??'').trim(),kind=String(requested||'AUTO').toUpperCase();if(!value)return null;if(value!==String(code)||/[\u0000-\u001f\u007f]/.test(value))throw new Error('الباركود يحتوي مسافات طرفية أو رموز تحكم غير مسموحة.');if(kind==='AUTO'||kind==='UNKNOWN'){if(/^[0-9]+$/.test(value)&&[8,12,13,14].includes(value.length)){if(!cfIsValidGtin(value))throw new Error('رقم GTIN غير صحيح: راجع الطول ورقم التحقق GS1.');return ({8:'EAN8',12:'UPC_A',13:'EAN13',14:'GTIN14'})[value.length];}if(/^CFI-[A-F0-9-]{8,48}$/.test(value))return 'INTERNAL';if(!/^[ -~]{1,48}$/.test(value))throw new Error('Code 128 يقبل 1 إلى 48 حرفاً قابلاً للطباعة.');return 'CODE128';}if(['EAN8','UPC_A','EAN13','GTIN14'].includes(kind)){const lengths={EAN8:8,UPC_A:12,EAN13:13,GTIN14:14};if(value.length!==lengths[kind]||!cfIsValidGtin(value))throw new Error('الباركود '+kind+' غير صحيح أو رقم التحقق GS1 غير مطابق.');return kind;}if(kind==='INTERNAL'){if(!/^CFI-[A-F0-9-]{8,48}$/.test(value))throw new Error('المعرف الداخلي يجب أن يبدأ بـ CFI-.');return 'INTERNAL';}if(kind==='CODE128'){if(!/^[ -~]{1,48}$/.test(value))throw new Error('قيمة Code 128 يجب أن تكون 1 إلى 48 حرفاً قابلاً للطباعة.');return 'CODE128';}throw new Error('نوع الباركود المحدد غير مدعوم.');}
function cfIsRestrictedCirculationBarcode(code){const value=String(code||'');return /^2[0-9]\d{11}$/.test(value)&&cfIsValidGtin(value);}
function cfGenerateInternalBarcode(){const digits=[];while(digits.length<10){const bytes=new Uint8Array(20);crypto.getRandomValues(bytes);for(const byte of bytes){if(byte<250&&digits.length<10)digits.push(String(byte%10));}}const payload='20'+digits.join('');return payload+String(cfGs1CheckDigit(payload));}
function cfParseUnitRows(value){if(Array.isArray(value))return value;const raw=String(value??'').trim();if(!raw)return [];try{const parsed=JSON.parse(raw);if(Array.isArray(parsed))return parsed;}catch(_){}return raw.split('|').map(part=>{const bits=part.trim().split(/[:=]/);if(bits.length<2)return null;const factor=Number(bits[1]);return bits[0].trim()&&Number.isFinite(factor)?{name:bits[0].trim(),factor_to_base:factor}:null;}).filter(Boolean);}
function readProductUnitMeta(units,baseUnit){const meta=Array.isArray(units)?units.find(row=>row&&typeof row==='object'&&row[CF_UNIT_META_FLAG]===true):null,allowed=CF_UNIT_CLASSES.map(x=>x.value),validClass=meta&&allowed.includes(meta.unit_class),unitClass=validClass?meta.unit_class:inferProductUnitClass(baseUnit),precision=Number(meta?.decimal_precision);return {unit_class:unitClass,decimal_precision:Number.isInteger(precision)&&precision>=0&&precision<=6?precision:defaultProductUnitPrecision(unitClass),item_kind:['BARCODED','WEIGHED','NO_BARCODE'].includes(meta?.item_kind)?meta.item_kind:(unitClass==='mass'?'WEIGHED':'BARCODED'),barcode_type:['EAN8','UPC_A','EAN13','GTIN14','CODE128','INTERNAL'].includes(meta?.barcode_type)?meta.barcode_type:'AUTO',inferred:!validClass};}
function withProductUnitMeta(units,unitClass,decimalPrecision,extra={}){const selected=CF_UNIT_CLASSES.some(x=>x.value===unitClass)?unitClass:'other',precision=Number(decimalPrecision);if(!Number.isInteger(precision)||precision<0||precision>6)throw new Error('دقة الكسور يجب أن تكون من صفر إلى 6 منازل عشرية.');const itemKind=['BARCODED','WEIGHED','NO_BARCODE'].includes(extra.item_kind)?extra.item_kind:null,barcodeType=['EAN8','UPC_A','EAN13','GTIN14','CODE128','INTERNAL'].includes(extra.barcode_type)?extra.barcode_type:null;return [...productUnitRows(units),{[CF_UNIT_META_FLAG]:true,unit_class:selected,decimal_precision:precision,...(itemKind?{item_kind:itemKind}:{}),...(barcodeType?{barcode_type:barcodeType}:{})}];}

function setUnitMetaFields(prefix,units,baseUnit){const meta=readProductUnitMeta(units,baseUnit),cls=$(prefix+'UnitClass');if(cls){if(!Array.from(cls.options).some(option=>option.value===meta.unit_class)){const legacy=document.createElement('option');legacy.value=meta.unit_class;legacy.textContent='وحدة محفوظة من سجل سابق';legacy.dataset.legacy='true';cls.appendChild(legacy);}cls.value=meta.unit_class;}}
function getUnitMetaFields(prefix,units,extra={}){const cls=$(prefix+'UnitClass'),barcode=$(prefix==='global'?'globalBarcode':prefix==='unit'?'barcode':'clientProductBarcode'),unitClass=cls?.value||'count',derived=deriveItemMetadata(barcode?.value||'',unitClass);return withProductUnitMeta(units,unitClass,derived.decimal_precision,{item_kind:extra.item_kind||derived.item_kind,barcode_type:extra.barcode_type||derived.barcode_type});}

 function renderCatalogUnitEditor(containerId,units=[]){const el=$(containerId);if(!el)return;const list=productUnitRows(units).map(u=>({name:String(u?.name||''),factor_to_base:String(u?.factor_to_base??u?.conversion_factor??u?.factor??''),barcode:String(u?.barcode||''),barcode_type:String(u?.barcode_type||'AUTO')}));el.innerHTML=(list.length?list:[{name:'',factor_to_base:'',barcode:'',barcode_type:'AUTO'}]).map(u=>'<div class="product-unit-row" data-catalog-unit-row><div class="field"><label>اسم الوحدة البديلة</label><input data-catalog-unit-name value="'+esc(u.name)+'" maxlength="40"></div><div class="field"><label>تعادل من وحدة الأساس</label><input data-catalog-unit-factor type="number" min="0.000001" step="0.000001" value="'+esc(u.factor_to_base)+'"></div><div class="field"><label>باركود الوحدة (اختياري)</label><input data-catalog-unit-barcode value="'+esc(u.barcode)+'" maxlength="120" inputmode="text"></div><button type="button" class="danger" data-catalog-unit-remove>إزالة</button></div>').join('');el.querySelectorAll('[data-catalog-unit-remove]').forEach(b=>b.onclick=()=>{b.closest('[data-catalog-unit-row]')?.remove();if(!el.querySelector('[data-catalog-unit-row]'))renderCatalogUnitEditor(containerId,[]);});}
 function readCatalogUnits(containerId,baseUnit,primaryBarcode=null){const el=$(containerId);if(!el)throw new Error('محرر الوحدات غير متاح.');const out=[],seen=new Set(),codes=new Set(),base=String(baseUnit||'').trim().toLocaleLowerCase();if(primaryBarcode)codes.add(String(primaryBarcode).trim().toLowerCase());for(const row of el.querySelectorAll('[data-catalog-unit-row]')){const name=row.querySelector('[data-catalog-unit-name]').value.trim(),raw=row.querySelector('[data-catalog-unit-factor]').value.trim(),barcode=row.querySelector('[data-catalog-unit-barcode]')?.value.trim()||'',requested=row.querySelector('[data-catalog-unit-barcode-type-legacy]')?.value||'AUTO';if(!name&&!raw&&!barcode)continue;if(!name||!raw)throw new Error('أكمل اسم الوحدة البديلة ومعامل التحويل معاً.');const key=name.toLocaleLowerCase(),factor=Number(raw);if(key===base)throw new Error('الوحدة البديلة يجب أن تختلف عن وحدة الأساس.');if(seen.has(key))throw new Error('لا تكرر اسم الوحدة البديلة.');if(!Number.isFinite(factor)||factor<=0||factor>1000000000)throw new Error('معامل التحويل يجب أن يكون رقماً موجباً وصالحاً.');const unit={name,factor_to_base:factor};if(barcode){const type=cfResolveBarcodeType(barcode,requested);if(codes.has(barcode.toLowerCase()))throw new Error('لا يمكن تكرار الباركود بين الصنف ووحداته أو داخل الوحدات.');codes.add(barcode.toLowerCase());unit.barcode=barcode;unit.barcode_type=type;}seen.add(key);out.push(unit);}return out;}
 
const CF_BASE_UNIT_SUGGESTIONS={
 count:['قطعة','حبة','عدد','وحدة','علبة','كرتونة','كرتون','عبوة','باكيت','دستة','each','ea','piece','pc','pcs','unit','dozen','dz'],
 mass:['كجم','جرام','جم','ملجم','طن','kilogram','kg','gram','g','mg','oz','ounce','lb','رطل'],
 volume:['لتر','مليلتر','ملليلتر','متر مكعب','liter','litre','l','ml'],
 length:['متر','سم','مم','كيلومتر','بوصة','قدم','meter','metre','m','cm','mm','km','inch','in','ft'],
 area:['متر مربع','سم مربع','m2','sqm','sqft','ft2'],
 other:['وحدة','عبوة']
};
const CF_PRODUCT_CATEGORY_SUGGESTIONS=[
 'مواد غذائية','أغذية جافة','مشروبات','ألبان وأجبان','مخبوزات','لحوم ودواجن',
 'أسماك ومأكولات بحرية','خضروات وفاكهة','مجمدات','حلويات وتسالي','منظفات',
 'عناية شخصية','ورقيات ومناديل','مستلزمات منزلية','أدوات ومعدات',
 'ملابس ومنسوجات','إلكترونيات','قطع غيار','مواد خام','مواد تعبئة وتغليف','مستلزمات تشغيل'
];
function getCatalogCategoryChoices(){
 const saved=[
  ...(Array.isArray(state.catalogProducts)?state.catalogProducts.map(row=>row?.category):[]),
  ...(Array.isArray(state.catalogClientRows)?state.catalogClientRows.map(row=>row?.category_override):[])
 ];
 const unique=new Map();
 [...CF_PRODUCT_CATEGORY_SUGGESTIONS,...saved].forEach(raw=>{
  const value=String(raw??'').trim();
  if(value&&value.length<=120&&!unique.has(value.toLocaleLowerCase()))unique.set(value.toLocaleLowerCase(),value);
 });
 return [...unique.values()].sort((a,b)=>a.localeCompare(b,'ar'));
}
function setCatalogCategoryPicker(prefix,value=''){
 const select=$(prefix+'CategoryChoice'),backing=$(prefix+'Category'),custom=$(prefix+'CategoryCustom');
 if(!select||!backing||!custom)return;
 const current=String(value??'').trim(),choices=getCatalogCategoryChoices();
 const known=choices.find(item=>item.toLocaleLowerCase()===current.toLocaleLowerCase());
 const legacy=current&&!known?current:'';
 select.innerHTML='<option value="">بدون تصنيف</option>'
  +choices.map(item=>'<option value="'+esc(item)+'">'+esc(item)+'</option>').join('')
  +(legacy?'<option value="'+esc(legacy)+'" data-legacy="true">'+esc(legacy)+' — تصنيف محفوظ</option>':'')
  +'<option value="__cf_add_category__">+ إضافة تصنيف جديد</option>';
 select.value=known||legacy||'';
 backing.value=current;
 custom.value='';
 custom.classList.add('hidden');
}
function bindCatalogCategoryPickers(){
 ['global','client'].forEach(prefix=>{
  const select=$(prefix+'CategoryChoice'),backing=$(prefix+'Category'),custom=$(prefix+'CategoryCustom');
  if(!select||!backing||!custom||select.dataset.bound==='true')return;
  select.dataset.bound='true';
  select.addEventListener('change',()=>{
   if(select.value==='__cf_add_category__'){
    custom.classList.remove('hidden');custom.value='';backing.value='';custom.focus();return;
   }
   custom.classList.add('hidden');custom.value='';backing.value=select.value||'';
  });
  custom.addEventListener('input',()=>{backing.value=custom.value.trim();});
  custom.addEventListener('blur',()=>{custom.value=custom.value.trim();backing.value=custom.value;});
 });
}
function renderGlobalBarcodeStatus(){
 const input=$('globalBarcode'),status=$('globalBarcodeStatus'),hint=$('globalBarcodeHint'),copy=$('globalBarcodeCopy');
 if(!input||!status)return;
 const code=String(input.value||'').trim();
 if(copy)copy.disabled=!code;
 if(!code){status.dataset.state='empty';status.textContent='لم يُدخل باركود بعد.';if(hint)hint.textContent='يمكنك إدخال باركود المورد أو توليد نمط RCN-13 محلي يبدأ بـ 20 مع رقم تحقق. التوليد لا يعني تخصيص البادئة أو اعتمادها من GS1.';return;}
 try{
  const type=cfResolveBarcodeType(code,'AUTO');
  if(cfIsRestrictedCirculationBarcode(code)){
   status.dataset.state='restricted';
   status.textContent='نمط RCN-13 محلي مقيّد · رقم تحقق Mod-10 صحيح · ليس GTIN عالمياً.';
   if(hint)hint.textContent='هذا تحقق شكلي فقط؛ لا يثبت تخصيص نطاق من GS1. استخدمه داخل بيئة مقيدة، وبعد اعتماد منظمة GS1 المحلية عند الحاجة.';
  }else if(type==='INTERNAL'){
   status.dataset.state='internal';status.textContent='معرف CountFlow داخلي CFI؛ ليس باركود EAN/UPC.';
   if(hint)hint.textContent='يظل معرف CFI متاحاً للسجلات القديمة وللأصناف التي لا تحمل باركوداً خارجياً.';
  }else{
   status.dataset.state='valid';status.textContent='باركود '+type+' · الطول ورقم التحقق صحيحان.';
   if(hint)hint.textContent='تم التحقق من صيغة الرمز ورقم التحقق قبل الحفظ؛ سيعيد الخادم التحقق عند الكتابة.';
  }
 }catch(error){
  status.dataset.state='invalid';status.textContent='الرمز غير صالح: '+String(error?.message||error);
  if(hint)hint.textContent='راجع عدد الأرقام ونوع الرمز ورقم التحقق، ثم أعد المحاولة.';
 }
}
async function generateUniqueGlobalRestrictedBarcode(){
 for(let attempt=0;attempt<8;attempt++){
  const candidate=cfGenerateInternalBarcode();
  const [primary,alternate,aliases]=await Promise.all([
   db.from('count_catalog_products').select('id').ilike('barcode',candidate).limit(1),
   db.from('count_catalog_products').select('id').contains('units',[{barcode:candidate}]).limit(1),
   db.from('count_catalog_product_identifiers').select('id').or('normalized_value.eq.'+candidate+',identifier_value.eq.'+candidate).limit(1)
  ]);
  if(primary.error)throw primary.error;
  if(alternate.error)throw alternate.error;
  if(aliases.error)throw aliases.error;
  if(!(primary.data||[]).length&&!(alternate.data||[]).length&&!(aliases.data||[]).length)return candidate;
 }
 throw new Error('تعذر توليد رمز غير مستخدم بعد عدة محاولات؛ أعد المحاولة.');
}
async function handleGenerateGlobalBarcode(){
 const button=$('globalGenerateBarcode');if(button.disabled)return;
 button.disabled=true;
 try{
  const code=await generateUniqueGlobalRestrictedBarcode();
  $('globalBarcode').value=code;
  
  
  renderGlobalBarcodeStatus();
  $('globalBarcode').focus();$('globalBarcode').select();
  notify('تم توليد نمط RCN-13 بالبادئة 20 ورقم تحقق صحيح؛ يلزم اعتماد GS1 المحلي للتداول المقيد الرسمي.');
 }catch(error){fail('تعذر توليد الرمز المحلي',error);}
 finally{button.disabled=false;}
}
async function copyGlobalBarcode(){
 const code=String($('globalBarcode')?.value||'').trim();
 if(!code)return notify('لا يوجد رمز لنسخه.',true);
 try{
  if(!navigator.clipboard?.writeText)throw new Error('CLIPBOARD_UNAVAILABLE');
  await navigator.clipboard.writeText(code);
  notify('تم نسخ الباركود.');
 }catch(_){
  $('globalBarcode').focus();$('globalBarcode').select();
  notify('تم تحديد الرمز؛ انسخه باستخدام Ctrl+C أو أمر النسخ في جهازك.',true);
 }
}
function getGlobalBaseUnitValue(){
 const select=$('globalBaseUnitChoice'),backing=$('globalBaseUnit');
 const value=String(select?.value||'').trim();
 if(backing)backing.value=value;
 return value;
}
function setGlobalBaseUnit(value='',preserveExisting=true){
 const select=$('globalBaseUnitChoice'),backing=$('globalBaseUnit');
 if(!select||!backing)return;
 const current=String(value||'').trim(),unitClass=$('globalUnitClass')?.value||'other';
 const choices=CF_BASE_UNIT_SUGGESTIONS[unitClass]||[];
 const legacy=!!(preserveExisting&&current&&!choices.includes(current));
 select.innerHTML='<option value="">اختر الوحدة الأساسية</option>'+choices.map(item=>'<option value="'+esc(item)+'">'+esc(item)+'</option>').join('')+(legacy?'<option value="'+esc(current)+'" data-legacy="true">'+esc(current)+' — وحدة محفوظة من سجل سابق</option>':'');
 select.value=current&&(choices.includes(current)||legacy)?current:'';
 backing.value=select.value;
 const hint=$('globalBaseUnitHint');
 if(hint)hint.textContent=unitClass==='mass'?'وحدات الكتلة المتاحة: كجم، جرام، ملجم، طن، رطل وغيرها من الوحدات المعتمدة.':unitClass==='count'?'وحدات العدد المتاحة: قطعة، علبة، كرتونة، عبوة وغيرها.':'اختر وحدة من القائمة المقيدة حسب نمط القياس؛ القيم القديمة تظهر للقراءة والتحرير فقط.';
}
function setClientBaseUnit(value='',preserveExisting=true){
 const select=$('clientProductUnit');if(!select)return;
 const current=String(value||'').trim(),unitClass=$('clientUnitClass')?.value||'other';
 const choices=CF_BASE_UNIT_SUGGESTIONS[unitClass]||[];
 const legacy=!!(preserveExisting&&current&&!choices.includes(current));
 select.innerHTML='<option value="">اختر الوحدة الأساسية</option>'+choices.map(item=>'<option value="'+esc(item)+'">'+esc(item)+'</option>').join('')+(legacy?'<option value="'+esc(current)+'" data-legacy="true">'+esc(current)+' — وحدة محفوظة</option>':'');
 select.value=current&&(choices.includes(current)||legacy)?current:'';
}
function bindGlobalBaseUnitSelector(){
 const select=$('globalBaseUnitChoice'),unitClass=$('globalUnitClass'),clientUnitClass=$('clientUnitClass');
 if(!select||select.dataset.bound==='true')return;
 select.dataset.bound='true';
 select.addEventListener('change',()=>getGlobalBaseUnitValue());
 unitClass?.addEventListener('change',()=>{
  const current=getGlobalBaseUnitValue(),dimension=inferProductUnitClass(current);
  const keep=current&&(CF_BASE_UNIT_SUGGESTIONS[unitClass.value]||[]).includes(current);
  setGlobalBaseUnit(keep?current:(unitClass.value==='mass'?'كجم':''),false);
 });
 clientUnitClass?.addEventListener('change',()=>{
  const current=$('clientProductUnit')?.value||'';
  const choices=CF_BASE_UNIT_SUGGESTIONS[clientUnitClass.value]||[];
  setClientBaseUnit(choices.includes(current)?current:'',false);
 });
}
```

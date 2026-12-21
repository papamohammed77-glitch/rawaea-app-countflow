# Global import normalization and client-import field map
> Verbatim source excerpts from main; no app source edits.
### countflow-admin.html:1850-1926

```javascript
 function importRowValue(row,key,mapping={}){
  const header=mapping?.[key];
  return header&&Object.prototype.hasOwnProperty.call(row,header)?row[header]:'';
 }
 function normalizeGlobalCatalogImportRow(row,index,sourceRowNumber=null,checksum='',mapping={},allowMissingBaseUnit=false){
  const value=key=>String(importRowValue(row,key,mapping)??'').trim();
  const rowNumber=Number(sourceRowNumber||row.__countflowRowNumber||index+2);
  const name=value('name'),baseUnit=value('base_unit');
  if(!name)throw new Error('اسم الصنف مطلوب.');
  if(name.length>240)throw new Error('اسم الصنف يتجاوز 240 حرفاً.');
  if(!baseUnit&&!allowMissingBaseUnit)throw new Error('وحدة الأساس مطلوبة.');
  if(baseUnit.length>40)throw new Error('اسم وحدة الأساس يتجاوز 40 حرفاً.');
  let sku=value('sku')||null,barcode=value('barcode')||null;
  if(sku&&sku.length>100)throw new Error('SKU يتجاوز 100 حرف.');
  if(barcode&&barcode.length>120)throw new Error('الباركود يتجاوز 120 حرفاً.');
  const unitClassRaw=value('unit_class'),unitClass=['count','mass','volume','length','area','other'].includes(unitClassRaw)?unitClassRaw:inferProductUnitClass(baseUnit);
  const precisionRaw=value('decimal_precision'),decimalPrecision=precisionRaw===''?defaultProductUnitPrecision(unitClass):Number(precisionRaw);
  let itemKind=value('item_kind').toUpperCase(),barcodeType=barcode?cfResolveBarcodeType(barcode,value('barcode_type')||'AUTO'):'INTERNAL';
  const deterministic='CFI-'+String(checksum||'IMPORT').replace(/[^A-F0-9]/gi,'').slice(-12).toUpperCase().padStart(12,'0')+'-'+String(rowNumber).padStart(7,'0');
  if(!sku)sku=deterministic;
  if(!itemKind)itemKind=unitClass==='mass'?'WEIGHED':(barcode?'BARCODED':'NO_BARCODE');
  if(!['BARCODED','WEIGHED','NO_BARCODE'].includes(itemKind))throw new Error('نوع الصنف غير مدعوم.');
  if(itemKind==='WEIGHED'&&unitClass!=='mass'&&!allowMissingBaseUnit)throw new Error('الصنف الوزني يجب أن يستخدم فئة قياس الوزن.');
  if(itemKind==='BARCODED'&&(!barcode||barcodeType==='INTERNAL')&&!allowMissingBaseUnit)throw new Error('الصنف المحدد كصنف بباركود يحتاج باركوداً خارجياً صالحاً.');
  if(itemKind==='NO_BARCODE'&&barcode&&barcodeType!=='INTERNAL')throw new Error('الصنف بدون باركود لا يقبل رمزاً خارجياً.');
  const parsedUnits=cfParseUnitRows(value('units'));
  if(!Array.isArray(parsedUnits)||parsedUnits.length>50)throw new Error('عدد الوحدات البديلة يجب ألا يتجاوز 50 وحدة.');
  const seenNames=new Set(),seenCodes=new Set();if(barcode)seenCodes.add(barcode.toLocaleLowerCase());
  const units=parsedUnits.map(entry=>{
   if(!entry||typeof entry!=='object'||Array.isArray(entry))throw new Error('صيغة إحدى الوحدات البديلة غير صحيحة.');
   const unitName=String(entry.name??'').trim(),factor=Number(entry.factor_to_base??entry.conversion_factor??entry.factor);
   if(!unitName||unitName.length>40)throw new Error('اسم الوحدة البديلة مطلوب ولا يتجاوز 40 حرفاً.');
   const key=normalizeUnitName(unitName);
   if(key===normalizeUnitName(baseUnit)||seenNames.has(key))throw new Error('الوحدة البديلة مكررة أو تطابق وحدة الأساس.');
   if(!Number.isFinite(factor)||factor<=0||factor>1000000000)throw new Error('معامل تحويل الوحدة البديلة غير صالح.');
   const unit={name:unitName,factor_to_base:factor},unitBarcode=String(entry.barcode??'').trim();
   if(unitBarcode){
    if(unitBarcode.length>120)throw new Error('باركود الوحدة البديلة أطول من الحد المسموح.');
    const codeKey=unitBarcode.toLocaleLowerCase();
    if(seenCodes.has(codeKey))throw new Error('باركود الصنف أو إحدى وحداته مكرر.');
    seenCodes.add(codeKey);unit.barcode=unitBarcode;unit.barcode_type=cfResolveBarcodeType(unitBarcode,entry.barcode_type||'AUTO');
   }
   seenNames.add(key);return unit;
  });
  const brand=value('brand'),category=value('category');
  if(brand.length>120)throw new Error('اسم العلامة التجارية يتجاوز 120 حرفاً.');
  if(category.length>120)throw new Error('اسم التصنيف يتجاوز 120 حرفاً.');
  return {_row_number:rowNumber,canonical_sku:sku,barcode:barcode||null,name,brand:brand||null,category:category||null,base_unit:baseUnit,units:withProductUnitMeta(units,unitClass,decimalPrecision,{item_kind:itemKind,barcode_type:barcodeType})};
 }
 function catalogImportIdentityKeys(row){
 const keys=[],add=(kind,value)=>{const normalized=String(value||'').trim().toLocaleLowerCase();if(normalized)keys.push(kind+':'+normalized);};
 add('sku',row?.canonical_sku);add('sku',row?.sku);add('client-sku',row?.client_sku);
 add('barcode',row?.barcode);add('barcode',row?.client_barcode);add('client-sku',row?.client_sku);
 for(const unit of Array.isArray(row?.units)?row.units:[])add('barcode',unit?.barcode);
 for(const unit of [...(Array.isArray(row?.client_units)?row.client_units:[]),...(Array.isArray(row?.client_units_override)?row.client_units_override:[])])add('barcode',unit?.barcode);
 return [...new Set(keys)];
}
function reserveCatalogImportIdentities(row,seen){
 const keys=catalogImportIdentityKeys(row);
 if(keys.some(key=>seen.has(key)))return false;
 keys.forEach(key=>seen.add(key));return true;
}
 const clientCatalogImportFields=[
 {key:'sku',label:'كود الصنف (اختياري)',aliases:['sku','code','item_code','product_code','canonical_sku','كود الصنف','كود','رمز الصنف']},
 {key:'barcode',label:'الباركود',aliases:['barcode','bar_code','ean','upc','gtin','باركود','الباركود']},
 {key:'name',label:'اسم الصنف (مطلوب)',aliases:['name','item_name','product_name','اسم الصنف','الصنف','الاسم']},
 {key:'category',label:'التصنيف',aliases:['category','group','الفئة','التصنيف']},
 {key:'base_unit',label:'وحدة الأساس (مطلوبة)',aliases:['base_unit','unit','uom','الواحدة','الوحدة','وحدة القياس']},
 {key:'units',label:'الوحدات البديلة ومعاملاتها',aliases:['units','unit_options','الوحدات','وحدات التعبئة']},
 {key:'unit_class',label:'طريقة العد (اختياري)',aliases:['unit_class','measurement_class','فئة الوحدة','نمط القياس','نوع القياس']},
 {key:'client_sku',label:'كود المؤسسة (اختياري)',aliases:['client_sku','tenant_sku','organization_sku','كود المؤسسة','sku المؤسسة']},
 {key:'client_barcode',label:'باركود المؤسسة (اختياري)',aliases:['client_barcode','tenant_barcode','organization_barcode','باركود المؤسسة']},
 {key:'client_name_override',label:'اسم المؤسسة (اختياري)',aliases:['client_name','client_name_override','tenant_name','اسم المؤسسة']}
];
function clientCatalogImportValue(row,key,mapping=state.clientCatalogImport.mapping){
 const header=mapping?.[key];return header&&Object.prototype.hasOwnProperty.call(row,header)?row[header]:'';
}
```

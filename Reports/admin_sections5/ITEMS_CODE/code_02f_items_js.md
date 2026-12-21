# Project items import mapping and preview
> Verbatim source excerpts from main; no app source edits.
### countflow-admin.html:2111-2190

```javascript
  g.busy=false;$('clientCatalogImportFile').disabled=false;controls.forEach(id=>$(id).disabled=false);
  $('clientCatalogImportCommit').disabled=!g.count||!g.mapping?.name||!g.mapping?.base_unit;
 }
}
 function resetProductImport(){
  state.productImportRows=[];state.productImportRowCount=0;state.productImportHeaders=[];state.productImportMapping={};state.productImportMappingId=null;state.productImportFileName='';
  $('productImportFile').value='';$('productImportMapping').classList.add('hidden');$('productImportMapping').innerHTML='';
  $('productImportPreview').textContent='';$('productImportResult').textContent='';$('productImportCommitBtn').disabled=true;
  $('productImportDetails').innerHTML='';
 }
 async function renderProductImportMapping(){
  const headers=Object.keys(state.productImportRows[0]||{});if(!headers.length)throw new Error('لم يتم العثور على عناوين أعمدة في الصف الأول.');
  const {data:saved,error}=await db.from('count_import_mappings').select('id,name,column_mapping,is_default').eq('project_id',state.project.id).eq('source_format',state.productImportSourceFormat).eq('is_default',true).order('created_at',{ascending:false}).limit(1).maybeSingle();
  if(error)throw error;
  state.productImportMappingId=saved?.id||null;state.productImportMapping={};
  for(const f of productImportFields){const candidate=saved?.column_mapping?.[f.key];state.productImportMapping[f.key]=headers.includes(candidate)?candidate:guessProductImportHeader(headers,f.key);}
  $('productImportMapping').classList.remove('hidden');
  $('productImportMapping').innerHTML='<div class="panel" style="box-shadow:none;margin:0;padding:12px"><b>مطابقة أعمدة الملف مع بيانات CountFlow</b><p class="hint">يجب ربط SKU أو الباركود والوحدة الأساسية. لا تُنشئ عمليات الاستيراد وحدات تحويل أو تكلفة غير موجودة في الملف.</p><div class="fields">'+productImportFields.map(f=>'<div class="field"><label>'+f.label+'</label><select data-product-import-map="'+f.key+'"><option value="">— تجاهل الحقل —</option>'+headers.map(h=>'<option value="'+esc(h)+'" '+(state.productImportMapping[f.key]===h?'selected':'')+'>'+esc(h)+'</option>').join('')+'</select></div>').join('')+'</div><div class="actions"><input id="productImportMappingName" placeholder="اسم تخطيط الأعمدة" value="'+esc(saved?.name||'')+'" style="min-width:180px;padding:9px;border:1px solid var(--line);border-radius:10px"><label class="hint"><input id="productImportMappingDefault" type="checkbox" '+(saved?.is_default?'checked':'')+'> جعله التخطيط الافتراضي لهذا النوع من الملفات</label><button type="button" id="saveProductImportMapping" class="soft">حفظ تخطيط الأعمدة</button></div></div>';
  $('productImportMapping').querySelectorAll('[data-product-import-map]').forEach(s=>s.onchange=()=>{state.productImportMapping[s.dataset.productImportMap]=s.value;state.productImportMappingId=null;});
  $('saveProductImportMapping').onclick=saveProductImportMapping;
 }
 async function saveProductImportMapping(){
  if(!state.project)return notify('اختر تكليفاً أولاً.',true);
  const mapping=state.productImportMapping;
  if(!mapping.name)return notify('اربط عمود اسم الصنف.',true);
  if(!mapping.base_unit)return notify('اربط عمود الوحدة الأساسية.',true);
  const name=$('productImportMappingName').value.trim()||('تخطيط '+exportFormatLabel(state.productImportSourceFormat));
  const makeDefault=$('productImportMappingDefault').checked;
  try{
   if(makeDefault){
    const {error}=await db.from('count_import_mappings').update({is_default:false}).eq('project_id',state.project.id).eq('source_format',state.productImportSourceFormat);
    if(error)throw error;
   }
   const {data,error}=await db.from('count_import_mappings').upsert({project_id:state.project.id,name,source_format:state.productImportSourceFormat,column_mapping:mapping,is_default:makeDefault,created_by:state.user.id},{onConflict:'project_id,name'}).select('id').single();
   if(error)throw error;state.productImportMappingId=data.id;notify('تم حفظ تخطيط الأعمدة وإعادة استخدامه لهذا التكليف.');
  }catch(err){fail('تعذر حفظ تخطيط الأعمدة',err);}
 }
 function productImportValue(row,key){
  const header=state.productImportMapping[key];
  return header&&Object.prototype.hasOwnProperty.call(row,header)?row[header]:'';
 }
 function normalizeProductImportRow(row,index,sourceRowNumber=null){
  const value=key=>String(productImportValue(row,key)??'').trim(),rowNumber=Number(sourceRowNumber||row.__countflowRowNumber||index+2);
  let units=cfParseUnitRows(productImportValue(row,'units'));
  const baseUnit=value('base_unit'),rawClass=value('unit_class'),rawPrecision=value('decimal_precision');
  const unitClass=CF_UNIT_CLASSES.some(x=>x.value===rawClass)?rawClass:inferProductUnitClass(baseUnit),decimalPrecision=rawPrecision===''?defaultProductUnitPrecision(unitClass):Number(rawPrecision);
  if(!['count','mass','volume'].includes(unitClass))throw new Error('طريقة العد يجب أن تكون عدد أو وزن أو حجم.');
  let barcode=value('barcode')||'',sku=value('sku')||'',itemKind=value('item_kind').toUpperCase(),requestedType=value('barcode_type')||'AUTO';
  const deterministic='CFI-'+String(state.productImportChecksum||'IMPORT').replace(/[^A-F0-9]/gi,'').slice(-12).toUpperCase().padStart(12,'0')+'-'+String(rowNumber).padStart(7,'0');
  if(!barcode){if(unitClass!=='mass')throw new Error('الباركود مطلوب؛ التوليد التلقائي متاح للأصناف الوزنية فقط.');barcode=deterministic;if(!itemKind)itemKind='WEIGHED';requestedType='INTERNAL';}
  else{requestedType=cfResolveBarcodeType(barcode,requestedType);if(!itemKind)itemKind=unitClass==='mass'?'WEIGHED':'BARCODED';}
  if(itemKind==='BARCODED'&&requestedType==='INTERNAL')throw new Error('الصنف المحدد كصنف بباركود يحتاج باركوداً خارجياً صالحاً.');
  if(!sku)sku=deterministic;
  units=withProductUnitMeta(units,unitClass,decimalPrecision,{item_kind:itemKind,barcode_type:requestedType});
  return {_row_number:rowNumber,_source_row:row,sku,barcode,name:value('name')||null,category:value('category')||null,base_unit:baseUnit,units,expected_qty:value('expected_qty'),location_code:value('location_code'),image_url:value('image_url')||null,purchase_unit_cost:value('purchase_unit_cost')||null,currency_code:value('currency_code').toUpperCase()||null,purchase_unit:value('purchase_unit')||null,unit_factor_to_base:value('unit_factor_to_base')||null,cost_source_type:value('cost_source_type')||null,cost_source_reference:value('cost_source_reference')||null,cost_source_date:value('cost_source_date')||null};
 }
 function renderProductImportPreview(){
  const headers=Object.keys(state.productImportRows[0]||{}),rows=state.productImportRows.slice(0,8);
  const sample=rows.length?'<div class="tablewrap"><table><thead><tr>'+headers.slice(0,8).map(h=>'<th>'+esc(h)+'</th>').join('')+'</tr></thead><tbody>'+rows.map(r=>'<tr>'+headers.slice(0,8).map(h=>'<td>'+esc(String(r[h]??'').slice(0,80))+'</td>').join('')+'</tr>').join('')+'</tbody></table></div>':'';
  $('productImportPreview').innerHTML='<b>معاينة الملف: '+state.productImportRowCount.toLocaleString('en-US')+' صف بيانات</b><span class="sub"> أول ورقة في الملف · عينة من '+rows.length+' صفوف · '+headers.length+' عمود</span>'+sample;
  $('productImportCommitBtn').disabled=!state.productImportRows.length||!state.productImportMapping.name||!state.productImportMapping.base_unit;
 }
 async function previewProductImport(){
  const file=$('productImportFile').files[0];if(!file)return notify('اختر ملف Excel أو CSV أولاً.',true);
  if(!state.project)return notify('اختر تكليفاً أولاً.',true);
  const projectId=state.project.id;
  $('productImportPreviewBtn').disabled=true;$('productImportCommitBtn').disabled=true;$('projectPicker').disabled=true;$('productImportFile').disabled=true;$('productImportSession').disabled=true;$('productImportResetBtn').disabled=true;$('productImportResult').textContent='جار قراءة الملف تدريجياً ومعاينة أول الصفوف…';
  try{
   const parsed=await parseProductImportFile(file);
   if(!parsed.count)throw new Error('لا توجد صفوف بيانات قابلة للقراءة.');
   if(parsed.count>CF_MAX_ITEM_ROWS)throw new Error('ملف الأصناف كبير جداً لمعالجته دفعة واحدة. قسّمه إلى ملفات أصغر ثم أعد المحاولة.');
   state.productImportRows=parsed.rows||parsed.sample||[];state.productImportRowCount=parsed.count;state.productImportHeaders=parsed.headers||Object.keys(state.productImportRows[0]||{});state.productImportFileName=file.name;
   const ext=(file.name.split('.').pop()||'').toLowerCase();state.productImportSourceFormat=ext==='xls'||ext==='xlsx'?'xlsx':'csv';
   await renderProductImportMapping();renderProductImportPreview();
   $('productImportResult').textContent=parsed.streaming?(state.productImportSourceFormat==='xlsx'?'تمت قراءة XLSX على مستوى سجلات XML مع التحقق من CRC دون تحميل ورقة العمل كاملة.':'تمت معاينة CSV باستخدام step دون الاحتفاظ بجميع الصفوف؛ سيُعاد قراءته أثناء الاعتماد على دفعات.'):'تمت قراءة ملف XLS القديم ضمن حد ذاكرة صارم؛ يوصى بتحويل الملفات الكبيرة إلى XLSX.';
   if(parsed.parseErrors)$('productImportResult').textContent+=' · أخطاء تحليل CSV المتجاوزة: '+parsed.parseErrors;
  }catch(err){state.productImportRows=[];state.productImportRowCount=0;$('productImportPreview').textContent='';$('productImportCommitBtn').disabled=true;fail('تعذر معاينة ملف الأصناف',err);}
  finally{$('productImportPreviewBtn').disabled=false;$('projectPicker').disabled=false;$('productImportFile').disabled=false;$('productImportSession').disabled=false;$('productImportResetBtn').disabled=false;}
 }
 async function commitImportBatchInChunks(batchId,onProgress){
```

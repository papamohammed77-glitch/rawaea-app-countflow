# Client catalogue import mapping, preview and chunk commit
> Verbatim source excerpts from main; no app source edits.
### countflow-admin.html:1927-2011

```javascript
function renderClientCatalogImportMapping(){
 const g=state.clientCatalogImport,host=$('clientCatalogImportMapping'),headers=g.headers||[];
 if(!headers.length)throw new Error('لم يتم العثور على عناوين أعمدة في ملف المؤسسة.');
 g.mapping=g.mapping||{};
 for(const field of clientCatalogImportFields){
  if(!Object.prototype.hasOwnProperty.call(g.mapping,field.key)){
   const aliases=field.aliases.map(x=>String(x).trim().toLocaleLowerCase());
   g.mapping[field.key]=headers.find(h=>aliases.includes(String(h).trim().toLocaleLowerCase()))||'';
  }
 }
 host.classList.remove('hidden');
 host.innerHTML='<div class="panel" style="box-shadow:none;margin:0;padding:12px"><b>مطابقة أعمدة ملف المؤسسة</b><p class="hint">اسم الصنف ومعرّف SKU أو باركود مطلوب. وحدة الأساس مطلوبة، والباركود نفسه يحدد هوية الصنف في جميع النطاقات.</p><div class="fields">'+clientCatalogImportFields.map(f=>'<div class="field"><label>'+esc(f.label)+'</label><select data-client-catalog-import-map="'+f.key+'"><option value="">— تجاهل الحقل —</option>'+headers.map(h=>'<option value="'+esc(h)+'" '+(g.mapping[f.key]===h?'selected':'')+'>'+esc(h)+'</option>').join('')+'</select></div>').join('')+'</div></div>';
 host.querySelectorAll('[data-client-catalog-import-map]').forEach(select=>select.onchange=()=>{
  g.mapping[select.dataset.clientCatalogImportMap]=select.value;
  $('clientCatalogImportCommit').disabled=!!g.busy||!g.mapping.name||!g.mapping.base_unit;
 });
 $('clientCatalogImportCommit').disabled=!!g.busy||!g.mapping.name||!g.mapping.base_unit;
}
function renderClientCatalogImportPreview(){
 const g=state.clientCatalogImport,headers=g.headers||[],rows=(g.sample||[]).slice(0,8);
 const sample=rows.length?'<div class="tablewrap"><table><thead><tr>'+headers.slice(0,8).map(h=>'<th>'+esc(h)+'</th>').join('')+'</tr></thead><tbody>'+rows.map(r=>'<tr>'+headers.slice(0,8).map(h=>'<td>'+esc(String(r[h]??'').slice(0,80))+'</td>').join('')+'</tr>').join('')+'</tbody></table></div>':'';
 $('clientCatalogImportPreviewText').innerHTML='<b>معاينة الملف: '+Number(g.count||0).toLocaleString('en-US')+' صف</b><span class="sub"> أول 8 صفوف · '+headers.length+' عمود</span>'+sample;
}
function renderClientCatalogImportErrors(){
 const errors=state.clientCatalogImport?.stats?.errors||[];
 $('clientCatalogImportErrors').innerHTML=errors.length?'<table><thead><tr><th>صف الملف</th><th>SKU</th><th>الباركود</th><th>سبب الرفض</th></tr></thead><tbody>'+errors.map(e=>'<tr><td>'+Number(e.row_number||0)+'</td><td>'+esc(e.sku||'')+'</td><td>'+esc(e.barcode||'')+'</td><td>'+esc(e.error||'تعذر قبول الصف')+'</td></tr>').join('')+'</tbody></table>':'';
}
function updateClientCatalogImportProgress(){
 const g=state.clientCatalogImport,stats=g.stats||{},total=Math.max(0,Number(g.count||0)),processed=Math.min(total,Number(stats.processed||0)),percent=total?Math.min(100,Math.round(processed/total*100)):0;
 $('clientCatalogImportProgressFill').style.width=percent+'%';
 $('clientCatalogImportProgress').textContent='المعالجة '+processed.toLocaleString('en-US')+' / '+total.toLocaleString('en-US')+' · أصناف جديدة '+Number(stats.catalogInserted||0).toLocaleString('en-US')+' · مطابقة مع الأصناف الموجودة '+Number(stats.catalogMatched||0).toLocaleString('en-US')+' · ربط جديد '+Number(stats.clientInserted||0).toLocaleString('en-US')+' · مواءمات محدثة '+Number(stats.clientUpdated||0).toLocaleString('en-US')+' · مكرر متجاهل '+Number(stats.duplicates||0).toLocaleString('en-US')+' · مرفوض '+Number(stats.rejected||0).toLocaleString('en-US');
 renderClientCatalogImportErrors();
}
function normalizeClientCatalogImportRow(row,index,sourceRowNumber,checksum,mapping){
 const value=key=>String(importRowValue(row,key,mapping)??'').trim();
 const source=normalizeGlobalCatalogImportRow(row,index,sourceRowNumber,checksum,mapping,false);
 const meta=(source.units||[]).find(x=>x&&x[CF_UNIT_META_FLAG]===true);
 const unitClass=meta?.unit_class||inferProductUnitClass(source.base_unit);
 if(!source.base_unit)throw new Error('وحدة الأساس مطلوبة لكل صنف.');
 if(!['count','mass','volume'].includes(unitClass))throw new Error('طريقة العد يجب أن تكون عدد أو وزن أو حجم.');
 if(!value('sku'))source.canonical_sku=null;
 const localSku=value('client_sku')||null,localBarcode=value('client_barcode')||null,localName=value('client_name_override')||null;
 const incomingBarcode=value('barcode')||null;
 let primaryBarcode=incomingBarcode;
 if(!primaryBarcode&&!localBarcode&&!value('sku')&&!localSku){
  if(unitClass!=='mass')throw new Error('يجب توفير SKU أو باركود للصنف أو المؤسسة. التوليد التلقائي متاح للصنف الوزني.');
  const token=String(checksum||'WEIGHT').replace(/[^A-F0-9]/gi,'').slice(-12).toUpperCase().padStart(12,'0');
  primaryBarcode='CFI-'+token+'-'+String(sourceRowNumber||index+2).padStart(7,'0');
 }
 source.barcode=primaryBarcode||null;source.unit_class=unitClass;
 if(!primaryBarcode){
  source.units=withProductUnitMeta(productUnitRows(source.units),unitClass,unitClass==='count'?0:3,{item_kind:unitClass==='mass'?'WEIGHED':'NO_BARCODE',barcode_type:'INTERNAL'});
 }
 if(localSku&&localSku.length>100)throw new Error('SKU المؤسسة يتجاوز 100 حرف.');
 if(localBarcode){if(localBarcode.length>120)throw new Error('باركود المؤسسة يتجاوز 120 حرفاً.');cfResolveBarcodeType(localBarcode,'AUTO');}
 if(localName&&localName.length>240)throw new Error('اسم المؤسسة يتجاوز 240 حرفاً.');
 return {...source,client_sku:localSku,client_barcode:localBarcode,client_name_override:localName};
}
async function commitClientCatalogChunk(rows,clientId){
 if(!rows.length)return;
 const {data,error}=await db.rpc('count_upsert_items_chunk',{p_client_id:clientId||null,p_rows:rows});
 if(error)throw error;
 if(!data||typeof data!=='object')throw new Error('استجابة ربط أصناف المؤسسة غير صالحة.');
 const stats=state.clientCatalogImport.stats;
 stats.processed+=rows.length;
 stats.catalogInserted+=Number(data.catalog_inserted||0);
 stats.catalogMatched+=Number(data.catalog_matched||0);
 stats.clientInserted+=Number(data.client_inserted||0);
 stats.clientUpdated+=Number(data.client_updated||0);
 stats.duplicates+=Number(data.duplicates||0);
 stats.rejected+=Number(data.rejected||0);
 for(const item of Array.isArray(data.errors)?data.errors:[]){
  if(stats.errors.length>=120)break;
  stats.errors.push({row_number:item.row_number,sku:item.sku,barcode:item.barcode,error:item.error||'رفض الخادم الصف'});
 }
 updateClientCatalogImportProgress();
}
function resetClientCatalogImport(){
 const g=state.clientCatalogImport;if(g?.busy)return notify('لا يمكن إلغاء الملف أثناء تنفيذ دفعة؛ انتظر اكتمال الاستدعاء الحالي.',true);
 state.clientCatalogImport={file:null,count:0,headers:[],sample:[],mapping:{},busy:false,checksum:'',sourceFormat:'',stats:{processed:0,catalogInserted:0,catalogMatched:0,clientInserted:0,clientUpdated:0,duplicates:0,rejected:0,errors:[]}};
 $('clientCatalogImportFile').value='';$('clientCatalogImportMapping').classList.add('hidden');$('clientCatalogImportMapping').innerHTML='';
 $('clientCatalogImportPreviewText').textContent='';$('clientCatalogImportProgress').textContent='لم يبدأ الاستيراد';
 $('clientCatalogImportProgressFill').style.width='0%';$('clientCatalogImportErrors').innerHTML='';$('clientCatalogImportSummary').innerHTML='';
 $('clientCatalogImportPreview').disabled=false;$('clientCatalogImportCommit').disabled=true;$('clientCatalogImportReset').disabled=false;
}
```

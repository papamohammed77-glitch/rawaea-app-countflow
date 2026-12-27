# Client catalogue import preview / commit handlers
> Verbatim source excerpts from main; no app source edits.
### countflow-admin.html:2012-2110

```javascript
async function previewClientCatalogImport(){
 if(!state.platformOwner)return notify('استيراد الأصناف متاح لمالك المنصة فقط.',true);
 const client=state.clients.find(item=>item.id===state.catalogClientId&&item.status==='active');
 if(state.catalogClientId&&!client)return notify('المؤسسة المحددة غير نشطة. اجعل النطاق غير مرتبط أو اختر مؤسسة نشطة.',true);
 const file=$('clientCatalogImportFile').files?.[0];if(!file)return notify('اختر ملف أصناف المؤسسة أولاً.',true);
 if(state.clientCatalogImport?.busy)return;
 const preview=$('clientCatalogImportPreview'),commit=$('clientCatalogImportCommit'),reset=$('clientCatalogImportReset');
 preview.disabled=true;commit.disabled=true;reset.disabled=true;
 $('clientCatalogImportTarget').textContent=client?'وجهة الاستيراد: '+client.name+' · '+client.code+'.':'وجهة الاستيراد: غير مرتبط بمؤسسة.';
 $('clientCatalogImportProgress').textContent='جار فحص الملف وقراءة عينة من الصفوف…';$('clientCatalogImportErrors').innerHTML='';
 try{
  const parsed=await parseProductImportFile(file),ext=(file.name.split('.').pop()||'').toLowerCase();
  if(!parsed.count)throw new Error('لا توجد صفوف بيانات قابلة للقراءة.');
  if(parsed.count>CF_MAX_ITEM_ROWS)throw new Error('ملف الأصناف كبير جداً لمعالجته دفعة واحدة. قسّمه إلى ملفات أصغر ثم أعد المحاولة.');
  if(!['csv','xlsx'].includes(ext))throw new Error('يدعم الاستيراد CSV وXLSX فقط.');
  state.clientCatalogImport={file,clientId:client?.id||null,count:parsed.count,headers:parsed.headers||Object.keys((parsed.sample||parsed.rows||[])[0]||{}),sample:parsed.sample||parsed.rows||[],mapping:{},busy:false,checksum:'',sourceFormat:ext,stats:{processed:0,catalogInserted:0,catalogMatched:0,clientInserted:0,clientUpdated:0,duplicates:0,rejected:0,errors:[]}};
  renderClientCatalogImportMapping();renderClientCatalogImportPreview();
  $('clientCatalogImportProgress').textContent=(parsed.streaming?'تمت معاينة الملف بالقراءة المتدفقة. ':'تمت قراءة الملف. ')+parsed.count.toLocaleString('en-US')+' صف؛ راجع مطابقة الأعمدة قبل التنفيذ.';
 }catch(error){
  resetClientCatalogImport();$('clientCatalogImportProgress').textContent='تعذرت معاينة الملف: '+friendlyErrorMessage(error);fail('تعذرت معاينة ملف المؤسسة',error);
 }finally{
  preview.disabled=false;reset.disabled=false;
  commit.disabled=!state.clientCatalogImport.count||!state.clientCatalogImport.mapping?.name||!state.clientCatalogImport.mapping?.base_unit;
 }
}
async function commitClientCatalogImport(){
 if(!state.platformOwner)return notify('استيراد الأصناف متاح لمالك المنصة فقط.',true);
 const g=state.clientCatalogImport,file=$('clientCatalogImportFile').files?.[0],client=state.catalogClientId?state.clients.find(item=>item.id===state.catalogClientId&&item.status==='active'):null;
 if(g.busy)return;
 if((g.clientId||null)!==(client?.id||null)||(state.catalogClientId&&!client))return notify('تغير نطاق الاستيراد. أعد معاينة الملف قبل التنفيذ.',true);
 if(!g.file||!file||file!==g.file)return notify('الملف الحالي تغير؛ أعد معاينته قبل الاستيراد.',true);
 if(!g.mapping?.name)return notify('اربط عمود اسم الصنف أولاً.',true);if(!g.mapping.base_unit)return notify('اربط عمود وحدة الأساس أولاً.',true);
 if(g.count<1||g.count>CF_MAX_ITEM_ROWS)return notify('حجم ملف الاستيراد غير مناسب. اختر ملفاً أصغر أو قسّمه إلى دفعات.',true);
 g.busy=true;g.stats={processed:0,catalogInserted:0,catalogMatched:0,clientInserted:0,clientUpdated:0,duplicates:0,rejected:0,errors:[]};
 const controls=['clientCatalogImportPreview','clientCatalogImportCommit','clientCatalogImportReset'];controls.forEach(id=>$(id).disabled=true);
 $('clientCatalogImportFile').disabled=true;$('clientCatalogImportErrors').innerHTML='';
 $('clientCatalogImportProgress').textContent='جار حساب بصمة الملف وتجهيز دفعات المؤسسة…';
 let pending=[],rowIndex=0,parseErrors=0,importRowsCommitted=false;const seenIdentities=new Set();
 const recordError=(row,rowNumber,error)=>{
  const stats=state.clientCatalogImport.stats;stats.processed++;stats.rejected++;
  if(stats.errors.length<120)stats.errors.push({row_number:rowNumber,sku:String(importRowValue(row,'sku',g.mapping)||''),barcode:String(importRowValue(row,'barcode',g.mapping)||''),error:error?.message||String(error)});
  updateClientCatalogImportProgress();
 };
 const acceptRow=(row,rowNumber)=>{
  try{
   const normalized=normalizeClientCatalogImportRow(row,rowIndex,rowNumber,g.checksum,g.mapping);
   if(!reserveCatalogImportIdentities(normalized,seenIdentities)){
    const stats=state.clientCatalogImport.stats;stats.processed++;stats.duplicates++;updateClientCatalogImportProgress();
   }else pending.push(normalized);
  }catch(error){recordError(row,rowNumber,error);}
  rowIndex++;
 };
 const flush=async()=>{if(!pending.length)return;const chunk=pending;pending=[];await commitClientCatalogChunk(chunk,client?.id||null);};
 try{
  g.checksum=await hashFileInChunks(file);
  if(g.sourceFormat==='csv'){
   await new Promise((resolve,reject)=>{
    let chain=Promise.resolve(),sourceRow=2,settled=false;
    const failParse=error=>{if(settled)return;settled=true;reject(error);};
    Papa.parse(file,{header:true,skipEmptyLines:'greedy',dynamicTyping:false,transformHeader:x=>String(x||'').trim(),
     step:(result,parser)=>{
      const current=sourceRow++;
      if(result.errors?.length){parseErrors+=result.errors.length;recordError(result.data||{},current,new Error('تعذر تحليل صف CSV: '+result.errors.map(x=>x.message).join('، ')));return;}
      const row=result.data||{};if(!Object.keys(row).some(k=>String(row[k]??'').trim()!==''))return;
      acceptRow(row,current);
      if(pending.length>=500){parser.pause();const chunk=pending;pending=[];chain=chain.then(()=>commitClientCatalogChunk(chunk,client?.id||null)).then(()=>parser.resume()).catch(error=>{parser.abort();failParse(error);});}
     },
     complete:async()=>{if(settled)return;try{await chain;await flush();if(!rowIndex&&!state.clientCatalogImport.stats.rejected)throw new Error('لم يتم العثور على صفوف بيانات قابلة للقراءة.');settled=true;resolve();}catch(error){failParse(error);}},
     error:failParse
    });
   });
  }else{
   const parsed=await streamXlsxProductRows(file,async row=>{
    const number=Number(row.__countflowRowNumber||rowIndex+2);acceptRow(row,number);if(pending.length>=500)await flush();
   });
   if(parsed.count!==g.count)throw new Error('تغير عدد صفوف XLSX بعد المعاينة؛ أعد معاينة الملف.');await flush();
  }
  if(rowIndex>g.count)throw new Error('عدد صفوف الاستيراد تجاوز العدد الذي تمت معاينته.');
  // From this point every valid chunk has a successful server response. A catalog refresh failure is not an import failure.
  importRowsCommitted=true;
  const s=g.stats;
  $('clientCatalogImportProgressFill').style.width='100%';
  $('clientCatalogImportProgress').textContent='اكتمل الاستيراد بعد معالجة '+s.processed.toLocaleString('en-US')+' صف.';
  $('clientCatalogImportSummary').innerHTML=[
   ['أصناف جديدة',s.catalogInserted],['أصناف موجودة',s.catalogMatched],
   ['مواءمات مؤسسة جديدة',s.clientInserted],['مواءمات محدثة',s.clientUpdated],
   ['صفوف مكررة تم تجاهلها',s.duplicates],['صفوف مرفوضة',s.rejected]
  ].map(([label,value])=>'<span>'+label+'<b>'+Number(value||0).toLocaleString('en-US')+'</b></span>').join('');
  renderClientCatalogImportErrors();notify(client?'اكتمل استيراد وربط أصناف مؤسسة '+client.name+'.':'اكتمل استيراد الأصناف غير المرتبطة بمؤسسة.');
  state.catalogPage=1;await loadCatalog();
 }catch(error){
  if(importRowsCommitted){
   $('clientCatalogImportProgress').textContent='اكتمل حفظ بيانات الاستيراد. تعذر تحديث عرض الدليل فقط؛ اضغط «تحديث» لقراءة النتيجة المحفوظة دون إعادة الاستيراد.';
   fail('اكتمل الاستيراد لكن تعذر تحديث عرض الدليل',error);
  }else{
   $('clientCatalogImportProgress').textContent='توقف الاستيراد عند '+Number(g.stats.processed||0).toLocaleString('en-US')+' صف. الدفعات الناجحة محفوظة، ويمكن إعادة تشغيل الملف نفسه بصورة آمنة. '+friendlyErrorMessage(error);
   fail('تعذر استكمال استيراد الأصناف',error);
  }
 }finally{
```

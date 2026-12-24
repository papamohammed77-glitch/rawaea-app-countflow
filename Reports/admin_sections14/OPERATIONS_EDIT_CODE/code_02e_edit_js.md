# JavaScript — import history and file parsing/preview

## Import history and import parsing/normalization
Source: `countflow-admin.html:3551-3650`

```javascript
 async function loadOperationImportHistory(){
  const s=state.selectedSession;if(!s)return;
  const {data,error}=await db.from('count_import_batches').select('id,source_name,source_format,row_count,accepted_count,rejected_count,status,created_at,metadata').eq('session_id',s.id).order('created_at',{ascending:false}).limit(30);
  if(error){$('operationImportHistory').textContent='تعذر تحميل سجل الاستيراد. حاول تحديث الصفحة.';return;}
  $('operationImportHistory').innerHTML=(data||[]).length?'<table><thead><tr><th>الملف</th><th>الحالة</th><th>صفوف</th><th>مقبول</th><th>مرفوض</th><th>التاريخ</th><th>الإجراء</th></tr></thead><tbody>'+(data||[]).map(x=>{
   const canResume=x.status==='committing'&&x.metadata?.import_surface!=='countflow-admin';
   return '<tr><td>'+esc(x.source_name)+'</td><td>'+statusPill(x.status)+'</td><td>'+x.row_count+'</td><td>'+x.accepted_count+'</td><td>'+x.rejected_count+'</td><td>'+date(x.created_at)+'</td><td><div class="actions">'+(canResume?'<button type="button" class="primary" data-resume-operation-import="'+x.id+'">استكمال الاعتماد</button>':'')+'<button type="button" class="soft" data-operation-import-detail="'+x.id+'">تفاصيل النتائج</button></div></td></tr>';
  }).join('')+'</tbody></table>':'<div class="empty">لا توجد دفعات استيراد لهذه العملية.</div>';
  $('operationImportHistory').querySelectorAll('[data-operation-import-detail]').forEach(b=>b.onclick=()=>showProductImportDetails(b.dataset.operationImportDetail,'operationImportDetails'));
  $('operationImportHistory').querySelectorAll('[data-resume-operation-import]').forEach(b=>b.onclick=()=>resumeImportBatchFromHistory(b.dataset.resumeOperationImport,'operation',b));
 }
 function operationValue(row,aliases){const keys=Object.keys(row||{});for(const alias of aliases){const key=keys.find(k=>String(k).trim().toLowerCase()===alias.toLowerCase());if(key!==undefined)return row[key];}return '';}
  function normalizeOperationImportRow(row,rowNumber){
   let units=operationValue(row,['units','unit_options','الوحدات']);
   if(typeof units==='string'&&units.trim()){try{units=JSON.parse(units);}catch(_){units=[];}}
   if(!Array.isArray(units))units=[];
   const value=aliases=>String(operationValue(row,aliases)??'').trim();
   return {
    _row_number:Number(rowNumber)||2,_source_row:row,
    sku:value(['sku','item_code','code','كود الصنف'])||null,
    barcode:value(['barcode','bar_code','ean','upc','باركود'])||null,
    name:value(['name','product_name','item_name','اسم الصنف'])||null,
    category:value(['category','group','الفئة','التصنيف'])||null,
    base_unit:value(['base_unit','unit','uom','الوحدة','وحدة القياس'])||null,
    units,
    expected_qty:value(['expected_qty','expected_quantity','book_qty','الكمية الدفترية','الرصيد الدفتري']),
    location_code:value(['location_code','location','bin','shelf','الموقع','كود الموقع']),
    image_url:value(['image_url','image','photo','رابط الصورة'])||null
   };
  }
  async function streamOperationImportChunks(file,onChunk){
   const ext=(file.name.split('.').pop()||'').toLowerCase();
   if(ext==='xlsx'){
    let pending=[],count=0;
    const parsed=await streamXlsxProductRows(file,async row=>{
     count++;pending.push({row,rowNumber:Number(row.__countflowRowNumber)||count+1});
     if(pending.length>=1000){const chunk=pending;pending=[];await onChunk(chunk);}
    });
    if(pending.length)await onChunk(pending);
    if(parsed.count!==count)throw new Error('تغير عدد سجلات XLSX أثناء الاستيراد.');
    return {count,parseErrors:0};
   }
   if(ext==='csv'){
    if(!window.Papa)throw new Error('مكتبة قراءة CSV غير متاحة. أعد تحميل الصفحة ثم حاول مرة أخرى.');
    return await new Promise((resolve,reject)=>{
     let pending=[],count=0,parseErrors=0,sourceRowNumber=2,chain=Promise.resolve(),settled=false;
     const failParse=error=>{if(settled)return;settled=true;reject(error);};
     Papa.parse(file,{header:true,skipEmptyLines:false,dynamicTyping:false,transformHeader:x=>String(x||'').trim(),
      step:(result,parser)=>{
       const currentSourceRow=sourceRowNumber++;
       if(result.errors?.length){parseErrors+=result.errors.length;return;}
       const row=result.data||{};
       if(!Object.keys(row).some(k=>String(row[k]??'').trim()!==''))return;
       count++;pending.push({row,rowNumber:currentSourceRow});
       if(pending.length>=1000){
        parser.pause();const chunk=pending;pending=[];
        chain=chain.then(()=>onChunk(chunk)).then(()=>{if(!settled)parser.resume();}).catch(error=>{parser.abort();failParse(error);});
       }
      },
      complete:()=>{
       if(settled)return;
       chain.then(async()=>{
        if(pending.length)await onChunk(pending);
        if(!count)throw new Error('لم يتم العثور على صفوف بيانات صالحة في CSV.');
        settled=true;resolve({count,parseErrors});
       }).catch(failParse);
      },
      error:failParse
     });
    });
   }
   if(ext==='xls'){
    const parsed=await parseProductImportFile(file),rows=parsed.rows||[];
    if(!rows.length)throw new Error('لم يتم العثور على صفوف بيانات صالحة في XLS.');
    for(let offset=0;offset<rows.length;offset+=1000){
     const chunk=rows.slice(offset,offset+1000).map((row,index)=>({row,rowNumber:offset+index+2}));
     await onChunk(chunk);
    }
    return {count:rows.length,parseErrors:0};
   }
   throw new Error('امتداد الملف غير مدعوم. استخدم XLSX أو CSV أو XLS حتى 8MB.');
  }
  $('operationImportFile').addEventListener('change',()=>{
   state.operationImportRows=[];state.operationImportRowCount=0;
   $('operationImportPreview').textContent='';$('operationImportResult').textContent='';
   $('operationCommitImport').disabled=true;
  });
  function operationImportSampleSummary(row){
  const value=aliases=>String(operationValue(row,aliases)||'').trim();
  const name=value(['name','product_name','item_name','اسم الصنف']);
  const sku=value(['sku','item_code','code','كود الصنف']);
  const barcode=value(['barcode','bar_code','ean','upc','باركود']);
  const unit=value(['base_unit','unit','uom','الوحدة','وحدة القياس']);
  const quantity=value(['expected_qty','expected_quantity','book_qty','الكمية الدفترية','الرصيد الدفتري']);
  const location=value(['location_code','location','bin','shelf','الموقع','كود الموقع']);
  const parts=['الصنف: '+(name||'اسم غير متاح')];
  if(sku)parts.push('الكود: '+sku);
  if(barcode)parts.push('الباركود: '+barcode);
  if(unit)parts.push('الوحدة: '+unit);
  if(quantity)parts.push('الرصيد المرجعي: '+quantity);
```

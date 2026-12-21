# code_02e_operations_js_import_history.md

Source: countflow-admin.html:3577-3737 (verbatim; 161 lines)

```javascript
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
  if(location)parts.push('الموقع: '+location);
  return parts.join(' · ');
 }
 $('operationPreviewImport').addEventListener('click',async()=>{
   const file=$('operationImportFile').files[0];if(!file)return notify('اختر ملف CSV أو Excel أولاً.',true);
   const button=$('operationPreviewImport');button.disabled=true;
   try{
    const parsed=await parseProductImportFile(file);
    const rows=(parsed.rows||parsed.sample||[]),headers=parsed.headers||Object.keys(rows[0]||[]);
    if(!parsed.count)throw new Error('الملف لا يحتوي على صفوف بيانات.');
    if(parsed.count>CF_MAX_ITEM_ROWS)throw new Error('ملف الأصناف كبير جداً لمعالجته دفعة واحدة. قسّمه إلى ملفات أصغر ثم أعد المحاولة.');
    const identifierAliases=['sku','item_code','code','كود الصنف','barcode','bar_code','ean','upc','باركود'];
    if(!headers.some(h=>identifierAliases.includes(String(h).trim().toLowerCase())))throw new Error('يلزم وجود عمود SKU أو باركود؛ تُرفض الصفوف التي لا تحتوي معرفاً على حدة دون إيقاف الدفعة.');
    state.operationImportRows=rows.slice(0,20);state.operationImportRowCount=parsed.count;
    const ext=(file.name.split('.').pop()||'').toLowerCase();state.operationImportFormat=['xlsx','xls'].includes(ext)?'xlsx':'csv';
    $('operationImportPreview').textContent='تمت معاينة '+parsed.count.toLocaleString('ar-EG')+' صفاً. '+operationImportSampleSummary(state.operationImportRows[0]||{})+(parsed.parseErrors?' · صفوف متجاوزة بسبب تنسيق غير صحيح '+parsed.parseErrors:'');
    $('operationImportResult').textContent='سيعاد تحليل الملف أثناء الاعتماد وإرسال كل 1,000 صف إلى فحص الخادم؛ الصفوف الناقصة أو ذات البيانات غير الصحيحة تسجل كمرفوضة ولا توقف بقية الدفعة.';
    $('operationCommitImport').disabled=false;
   }catch(e){
    state.operationImportRows=[];state.operationImportRowCount=0;
    console.warn('Operation import preview failed',e);$('operationImportPreview').textContent='تعذر قراءة الملف. تحقق من صيغة الأعمدة والملف ثم أعد المحاولة.';
    $('operationCommitImport').disabled=true;
   }finally{button.disabled=false;}
  });
  $('operationCommitImport').addEventListener('click',async()=>{
   const s=state.selectedSession,p=state.project,file=$('operationImportFile').files[0];
   if(!s||!p||!file||!state.operationImportRowCount)return notify('عاين ملف الأصناف أولاً.',true);
   if(!['planned','active','paused','review'].includes(s.status))return notify('لا يمكن الاستيراد إلى عملية مكتملة أو ملغاة.',true);
   const btn=$('operationCommitImport');btn.disabled=true;
   try{
    const checksum=await hashFileInChunks(file);
    const {data:batchId,error:createError}=await db.rpc('count_create_import_batch',{
     p_project_id:p.id,p_session_id:s.id,p_source_name:file.name,p_source_format:state.operationImportFormat,p_source_checksum:checksum
    });
    if(createError)throw createError;
    let stagedAccepted=0,stagedRejected=0,processed=0;
    const stage=async items=>{
     if(!items.length)return;
     const normalized=items.map(item=>normalizeOperationImportRow(item.row,item.rowNumber));
     const {data,error}=await db.rpc('count_stage_import_rows',{p_batch_id:batchId,p_rows:normalized,p_row_offset:processed});
     if(error){console.warn('Operation import staging failed',error);throw new Error('تعذر فحص الصفوف ابتداءً من الصف '+(normalized[0]?._row_number||processed+2)+'. راجع بيانات هذا الصف ثم أعد المحاولة.');}
     processed+=normalized.length;
     stagedAccepted+=Number(data?.accepted_rows||0);stagedRejected+=Number(data?.rejected_rows||0);
     $('operationImportResult').textContent='فحص الاستيراد · '+processed.toLocaleString('ar-EG')+' / '+state.operationImportRowCount.toLocaleString('ar-EG')+' صف · مقبول '+stagedAccepted+' · مرفوض '+stagedRejected;
    };
    const parsed=await streamOperationImportChunks(file,stage);
    if(parsed.count!==state.operationImportRowCount)throw new Error('تغير عدد صفوف الملف بعد المعاينة. أعد المعاينة قبل الاعتماد.');
    const committed=await commitImportBatchInChunks(batchId,progress=>{$('operationImportResult').textContent='اعتماد دفعة العملية · مقبول '+Number(progress.accepted_rows||0)+' · مرفوض '+Number(progress.rejected_rows||0)+' · متبقٍ '+Number(progress.remaining_rows||0);});
    $('operationImportResult').textContent='اكتمل الاستيراد · صفوف معالجة '+processed+' · مقبول '+Number(committed?.accepted_rows??stagedAccepted)+' · مرفوض '+Number(committed?.rejected_rows??stagedRejected)+' · صفوف متجاوزة بسبب تنسيق غير صحيح '+Number(parsed.parseErrors||0);
    notify('تم استيراد أصناف العملية عبر دفعات خادمية.');
    state.operationImportRows=[];state.operationImportRowCount=0;$('operationImportFile').value='';$('operationImportPreview').textContent='';
    await loadOperationImportHistory();await loadProjectData();await loadOperationMetrics();
   }catch(e){$('operationImportResult').textContent='لم يكتمل استيراد أصناف العملية. راجع حالة الدفعة وأعد المحاولة. '+friendlyErrorMessage(e);fail('تعذر استيراد الأصناف',e);}
   finally{btn.disabled=!state.operationImportRowCount;}
  });
  async function loadOperationExportHistory(){
  const s=state.selectedSession;if(!s)return;
  const {data,error}=await db.from('count_exports').select('id,export_format,export_scope,status,storage_path,row_count,file_size_bytes,sha256,created_at').eq('session_id',s.id).eq('status','ready').order('created_at',{ascending:false}).limit(30);
  if(error){$('operationExportHistory').textContent='تعذر تحميل سجل التصدير. حاول تحديث الصفحة.';return;}
  const paths=(data||[]).map(x=>x.storage_path).filter(Boolean);let signed={};
  if(paths.length){const {data:urls}=await db.storage.from('counting-exports').createSignedUrls(paths,600);for(const u of urls||[])signed[u.path]=u.signedUrl;}
  $('operationExportHistory').innerHTML=(data||[]).length?(data||[]).map(x=>'<div class="row" style="padding:8px 0;border-bottom:1px solid var(--line)"><div class="grow"><b>'+esc(exportFormatLabel(x.export_format))+' · '+esc(exportScopeLabel(x.export_scope))+'</b><span class="sub">'+date(x.created_at)+' · '+Number(x.row_count||0)+' صف · '+Math.round((x.file_size_bytes||0)/1024)+' KB</span></div>'+(signed[x.storage_path]?'<a class="link" href="'+esc(signed[x.storage_path])+'" target="_blank" rel="noopener">تنزيل</a>':'<span class="pill">الرابط غير متاح</span>')+'</div>').join(''):'<div class="empty">لا توجد ملفات تصدير محفوظة.</div>';
 }
```


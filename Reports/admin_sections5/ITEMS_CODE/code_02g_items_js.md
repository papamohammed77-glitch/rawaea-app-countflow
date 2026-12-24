# Project import batch commit, history and issue details
> Verbatim source excerpts from main; no app source edits.
### countflow-admin.html:2190-2380

```javascript
 async function commitImportBatchInChunks(batchId,onProgress){
  let result=null,attempt=0;
  while(attempt++<10000){
   const {data,error}=await db.rpc('count_commit_import_batch',{p_batch_id:batchId});
   if(error){console.warn('CountFlow import commit chunk failed',error);throw new Error('تعذر اعتماد جزء من الاستيراد حالياً. بقيت الدفعة محفوظة ويمكن استئنافها بعد التحقق من الاتصال.');}
   result=data||{};
   if(result.status==='committed')return result;
   if(result.status!=='committing'){console.warn('Unexpected CountFlow import commit status',result.status);throw new Error('تعذر استكمال اعتماد الاستيراد. أعد المحاولة أو راجع سجل الاستيراد.');}
   if(!Number.isInteger(Number(result.remaining_rows))||Number(result.remaining_rows)<1)throw new Error('استجابة اعتماد الدفعة لا تتضمن عدد الصفوف المتبقية بصورة صحيحة.');
   if(typeof onProgress==='function')onProgress(result);
  }
  throw new Error('تجاوز اعتماد الدفعة الحد الأقصى لعدد الأجزاء. بقيت الدفعة محفوظة ويمكن استئنافها.');
 }
 async function resumeImportBatchFromHistory(batchId,scope,button){
  if(!batchId||!['product','operation'].includes(scope))return;
  const original=button?.textContent||'استكمال الاعتماد';
  if(button){button.disabled=true;button.textContent='جار استكمال الاعتماد…';}
  try{
   const committed=await commitImportBatchInChunks(batchId,progress=>{
    if(button)button.textContent='متبقٍ '+Number(progress.remaining_rows||0).toLocaleString('ar-EG')+' صف';
   });
   if(committed?.status!=='committed')throw new Error('لم تكتمل دفعة الاستيراد بعد. يمكنك استئنافها من السجل.');
   notify('اكتمل استكمال دفعة الاستيراد · مقبول '+Number(committed.accepted_rows||0)+' · مرفوض '+Number(committed.rejected_rows||0));
   try{
    if(scope==='product'){
     await loadProjectData();
    }else{
     await loadOperationImportHistory();
     await loadProjectData();
     await loadOperationMetrics();
    }
   }catch(refreshError){
    fail('اكتمل اعتماد الدفعة لكن تعذر تحديث العرض',refreshError);
    if(scope==='product')await loadProductImportHistory();
    else await loadOperationImportHistory();
   }
  }catch(error){
   fail('تعذر استكمال دفعة الاستيراد',error);
   if(scope==='product')await loadProductImportHistory();
   else await loadOperationImportHistory();
  }finally{
   if(button&&button.isConnected){button.disabled=false;button.textContent=original;}
  }
 }
 async function commitProductImport(){
  if(!state.project||!state.productImportRowCount)return notify('عاين الملف واختر تكليفاً قبل الاعتماد.',true);
  if(!state.productImportMapping.name)return notify('اربط عمود اسم الصنف.',true);
  if(!state.productImportMapping.base_unit)return notify('اربط عمود الوحدة الأساسية.',true);
  const projectId=state.project.id,sessionId=$('productImportSession').value||null,session=sessionId?state.sessions.find(s=>s.id===sessionId):null;
  if(sessionId&&!session)return notify('جلسة الربط لم تعد ضمن قائمة الجلسات المتاحة. حدّث البيانات.',true);
  if(session&&!['planned','active','paused','review'].includes(session.status))return notify('لا يمكن ربط الاستيراد بهذه الجلسة بسبب حالتها الحالية.',true);
  const file=$('productImportFile').files[0];if(!file)return notify('أعد اختيار ملف الاستيراد.',true);
  const btn=$('productImportCommitBtn');btn.disabled=true;const oldText=btn.textContent;btn.textContent='جار تجهيز الدفعة…';$('projectPicker').disabled=true;$('productImportFile').disabled=true;$('productImportSession').disabled=true;$('productImportPreviewBtn').disabled=true;$('productImportResetBtn').disabled=true;
  try{
   const checksum=await hashFileInChunks(file);state.productImportChecksum=checksum;
   const {data:batchId,error:createError}=await db.rpc('count_create_import_batch',{p_project_id:projectId,p_session_id:sessionId,p_source_name:file.name,p_source_format:state.productImportSourceFormat,p_source_checksum:checksum});
   if(createError)throw createError;
   const {error:mappingError}=await db.from('count_import_batches').update({mapping_id:state.productImportMappingId,metadata:{column_mapping:state.productImportMapping,headers:state.productImportHeaders,import_surface:'countflow-admin',checksum_algorithm:'sha256-chain-v1'}}).eq('id',batchId).eq('project_id',projectId);
   if(mappingError)throw mappingError;
   let stagedAccepted=0,stagedRejected=0,processed=0,parseErrors=0;
   const stage=async(chunk,offset)=>{
    if(!chunk.length)return;
    const {data:staged,error}=await db.rpc('count_stage_import_rows',{p_batch_id:batchId,p_rows:chunk,p_row_offset:offset});
    if(error){console.warn('CountFlow product import staging failed',error);throw new Error('تعذر فحص بيانات الملف بدءاً من الصف '+(offset+2)+'. راجع هذا الصف ثم أعد المحاولة.');}
    stagedAccepted+=Number(staged?.accepted_rows||0);stagedRejected+=Number(staged?.rejected_rows||0);processed+=chunk.length;
    $('productImportResult').textContent='فحص الأصناف · '+processed.toLocaleString('en-US')+' / '+state.productImportRowCount.toLocaleString('en-US')+' صف · مقبول '+stagedAccepted+' · مرفوض '+stagedRejected;
   };
   if(state.productImportSourceFormat==='csv'){
    await new Promise((resolve,reject)=>{
     let pending=[],rowIndex=0,sourceRowNumber=2,chain=Promise.resolve(),settled=false;
     const failParse=err=>{if(settled)return;settled=true;reject(err);};
     Papa.parse(file,{header:true,skipEmptyLines:false,dynamicTyping:false,transformHeader:x=>String(x||'').trim(),
      step:(r,parser)=>{
       const currentSourceRow=sourceRowNumber++;
       if(r.errors?.length){parseErrors+=r.errors.length;return;}
       const row=r.data||{};if(!Object.keys(row).some(k=>String(row[k]??'').trim()!==''))return;
       pending.push(normalizeProductImportRow(row,rowIndex,currentSourceRow));rowIndex++;
       if(pending.length>=1000){
        parser.pause();const chunk=pending;pending=[];
        chain=chain.then(()=>stage(chunk,rowIndex-chunk.length)).then(()=>parser.resume()).catch(err=>{parser.abort();failParse(err);});
       }
      },
      complete:async()=>{
       if(settled)return;
       try{await chain;await stage(pending,rowIndex-pending.length);if(!rowIndex)throw new Error('لم يتم العثور على صفوف بيانات صالحة.');settled=true;resolve();}
       catch(err){failParse(err);}
      },error:failParse});
    });
   }else if(state.productImportSourceFormat==='xlsx'){
    let pending=[],rowIndex=0;
    const parsed=await streamXlsxProductRows(file,async row=>{
     pending.push(normalizeProductImportRow(row,rowIndex));rowIndex++;
     if(pending.length>=1000){const chunk=pending;pending=[];await stage(chunk,rowIndex-chunk.length);}
    });
    if(parsed.count!==state.productImportRowCount)throw new Error('تغير عدد صفوف ملف XLSX بعد المعاينة. أعد المعاينة قبل الاعتماد.');
    await stage(pending,rowIndex-pending.length);
   }else{
    const rows=state.productImportRows||[];
    for(let i=0;i<rows.length;i+=1000)await stage(rows.slice(i,i+1000).map((r,j)=>normalizeProductImportRow(r,i+j)),i);
   }
   const committed=await commitImportBatchInChunks(batchId,progress=>{$('productImportResult').textContent='اعتماد الدفعة · مقبول '+Number(progress.accepted_rows||0)+' · مرفوض '+Number(progress.rejected_rows||0)+' · متبقٍ '+Number(progress.remaining_rows||0);});
   const successMessage='اكتمل الاستيراد · صفوف معالجة '+processed+' · مقبول '+Number(committed?.accepted_rows??stagedAccepted)+' · مرفوض '+Number(committed?.rejected_rows??stagedRejected)+' · أرصدة مرجعية '+Number(committed?.expected_balance_rows||0)+' · تم حفظ النتيجة في السجل'+(parseErrors?' · صفوف متجاوزة بسبب تنسيق غير صحيح '+parseErrors:'');
   notify('اكتمل استيراد الأصناف من خلال مسار CountFlow الآمن.');
   resetProductImport();$('productImportResult').textContent=successMessage;
   try{if(state.project?.id===projectId)await loadProjectData();}catch(reloadError){fail('تم اعتماد الاستيراد لكن تعذر تحديث عرض الكتالوج',reloadError);await loadProductImportHistory();}
  }catch(err){
   $('productImportResult').textContent='لم يكتمل اعتماد الدفعة. بقي سجلها متاحاً للمراجعة؛ لم يتم تجاوز فحص الخادم. '+friendlyErrorMessage(err);
   fail('فشل استيراد الأصناف',err);await loadProductImportHistory();
  }finally{btn.disabled=!state.productImportRowCount;btn.textContent=oldText;$('projectPicker').disabled=false;$('productImportFile').disabled=false;$('productImportSession').disabled=false;$('productImportPreviewBtn').disabled=false;$('productImportResetBtn').disabled=false;}
 }
 async function loadProductImportHistory(){
  $('productImportDetails').innerHTML='';
  if(!state.project){$('productImportHistory').innerHTML='<div class="empty">اختر تكليفاً لعرض سجل الاستيراد.</div>';return;}
  const {data,error}=await db.from('count_import_batches').select('id,source_name,source_format,row_count,accepted_count,rejected_count,status,error_report,created_at,session_id,metadata').eq('project_id',state.project.id).order('created_at',{ascending:false}).limit(20);
  if(error){$('productImportHistory').textContent='تعذر تحميل سجل الاستيراد. حاول تحديث الصفحة.';return;}
  $('productImportHistory').innerHTML='<b>سجل دفعات الاستيراد لهذا التكليف</b>'+(data||[]).map(b=>{
   const canResume=b.status==='committing'&&b.metadata?.import_surface==='countflow-admin';
   return '<div class="row" style="padding:8px 0;border-bottom:1px solid var(--line)"><div style="flex:1;min-width:180px"><b>'+esc(b.source_name)+'</b><span class="sub">'+date(b.created_at)+' · '+esc(exportFormatLabel(b.source_format))+' · '+esc(statusName(b.status))+' · إجمالي '+Number(b.row_count||0)+' · مقبول '+Number(b.accepted_count||0)+' · مرفوض '+Number(b.rejected_count||0)+' · أرصدة مرجعية '+Number(b.error_report?.expected_balance_rows||0)+' · تحذيرات '+Number(b.error_report?.warning_count||0)+'</span></div><div class="actions">'+(canResume?'<button type="button" class="primary" data-resume-product-import="'+b.id+'">استكمال الاعتماد</button>':'')+'<button type="button" class="soft" data-product-import-detail="'+b.id+'">تفاصيل النتائج</button></div></div>';
  }).join('')||'<p class="hint">لا توجد دفعات استيراد سابقة لهذا التكليف.</p>';
  $('productImportHistory').querySelectorAll('[data-product-import-detail]').forEach(b=>b.onclick=()=>showProductImportDetails(b.dataset.productImportDetail));
  $('productImportHistory').querySelectorAll('[data-resume-product-import]').forEach(b=>b.onclick=()=>resumeImportBatchFromHistory(b.dataset.resumeProductImport,'product',b));
 }
 function importIssueLabel(code,kind='error'){
  const errors={
   INVALID_ROW_SHAPE:'تنسيق الصف غير مفهوم',
   MISSING_PRODUCT_IDENTIFIER:'أدخل كود الصنف أو الباركود',
   SKU_TOO_LONG:'كود الصنف أطول من الحد المسموح',
   BARCODE_TOO_LONG:'الباركود أطول من الحد المسموح',
   PRODUCT_NAME_TOO_LONG:'اسم الصنف أطول من الحد المسموح',
   MISSING_BASE_UNIT:'وحدة القياس الأساسية مطلوبة',
   BASE_UNIT_TOO_LONG:'اسم الوحدة الأساسية طويل',
   CATEGORY_TOO_LONG:'اسم التصنيف أطول من الحد المسموح',
   INVALID_IMAGE_REFERENCE:'رابط أو مرجع صورة الصنف غير صالح',
   INVALID_EXPECTED_QUANTITY:'الرصيد المرجعي ليس رقماً صالحاً',
   NEGATIVE_EXPECTED_QUANTITY:'الرصيد المرجعي لا يقبل قيمة سالبة',
   SESSION_REQUIRED_FOR_EXPECTED_QTY:'اختر عملية جرد عند استيراد أرصدة مرجعية',
   LOCATION_REQUIRED_FOR_EXPECTED_QUANTITY:'حدد موقع الرصيد المرجعي',
   UNKNOWN_LOCATION_CODE:'كود الموقع غير موجود في هذا التكليف',
   AMBIGUOUS_LOCATION_CODE:'كود الموقع يشير إلى أكثر من موقع',
   DUPLICATE_PRODUCT_IDENTIFIER_AT_SAME_LOCATION:'الصنف مكرر للموقع نفسه داخل الملف',
   PRODUCT_IDENTITY_MATCHES_MULTIPLE_PRODUCTS:'الكود أو الباركود يطابق أكثر من صنف'
  };
  const warnings={
   INVALID_PURCHASE_UNIT_COST:'سعر وحدة الشراء غير صالح',
   INVALID_CURRENCY_CODE:'رمز العملة غير صالح',
   INVALID_UNIT_FACTOR:'معامل تحويل وحدة الشراء غير صالح',
   INVALID_COST_SOURCE_DATE:'تاريخ مصدر التكلفة غير صالح',
   COST_DATA_INCOMPLETE:'بيانات تكلفة الشراء غير مكتملة',
   COST_REQUIRES_OPERATION_SCOPE:'بيانات التكلفة تتطلب ربط الملف بعملية جرد'
  };
  const labels=kind==='warning'?warnings:errors;
  return labels[String(code||'').toUpperCase()]||'تحتاج بيانات هذا الصف إلى مراجعة';
 }
 function importIssueRowsHtml(rows,key,kind){
  return rows.map(r=>'<tr><td>'+Number(r.row_number||0)+'</td><td>'+esc(r.sku||'')+'</td><td>'+esc(r.barcode||'')+'</td><td>'+esc(r.product_name||'')+'</td><td>'+esc((r[key]||[]).map(code=>importIssueLabel(code,kind)).join('، '))+'</td></tr>').join('');
 }
 async function loadMoreProductImportDetails(kind){
  if(!importDetailBatchId||!['errors','warnings'].includes(kind))return;
  const target=$(importDetailTargetId);if(!target)return;
  const offset=importDetailOffsets[kind],key=kind==='errors'?'error_codes':'warning_codes';
  let query=db.from('count_import_rows').select('row_number,sku,barcode,product_name,'+key,{count:'exact'})
   .eq('batch_id',importDetailBatchId).order('row_number').range(offset,offset+IMPORT_DETAIL_PAGE_SIZE-1);
  query=kind==='errors'?query.eq('row_status','rejected'):query.not('warning_codes','eq','{}');
  const {data,error,count}=await query;
  if(error){console.warn('Import detail page load failed',error);notify('تعذر تحميل بقية النتائج. حاول مرة أخرى.',true);return;}
  const rows=data||[];
  const body=$(importDetailTargetId+'-'+kind);
  if(body&&rows.length)body.insertAdjacentHTML('beforeend',importIssueRowsHtml(rows,key,kind));
  importDetailOffsets[kind]+=rows.length;
  const counter=$(importDetailTargetId+'-'+kind+'-count');
  if(counter)counter.textContent=importDetailOffsets[kind]+' من '+Number(importDetailTotals[kind]||count||0);
  const button=$(importDetailTargetId+'-'+kind+'-more');
  if(button)button.hidden=importDetailOffsets[kind]>=Number(importDetailTotals[kind]||count||0)||rows.length===0;
 }
 async function showProductImportDetails(batchId,targetId='productImportDetails'){
  importDetailBatchId=batchId;importDetailTargetId=targetId;importDetailOffsets={errors:0,warnings:0};importDetailTotals={errors:0,warnings:0};
  const [rejected,warnings]=await Promise.all([
   db.from('count_import_rows').select('row_number,sku,barcode,product_name,error_codes',{count:'exact'}).eq('batch_id',batchId).eq('row_status','rejected').order('row_number').range(0,IMPORT_DETAIL_PAGE_SIZE-1),
   db.from('count_import_rows').select('row_number,sku,barcode,product_name,warning_codes',{count:'exact'}).eq('batch_id',batchId).not('warning_codes','eq','{}').order('row_number').range(0,IMPORT_DETAIL_PAGE_SIZE-1)
  ]);
  if(rejected.error||warnings.error)return fail('تعذر قراءة تفاصيل الاستيراد',rejected.error||warnings.error);
  const errRows=rejected.data||[],warnRows=warnings.data||[];
  importDetailOffsets.errors=errRows.length;importDetailOffsets.warnings=warnRows.length;
  importDetailTotals.errors=Number(rejected.count||0);importDetailTotals.warnings=Number(warnings.count||0);
  const table=(rows,key,title,kind,total)=>'<section class="panel"><div class="headrow"><h4>'+title+'</h4><span class="hint" id="'+targetId+'-'+kind+'-count">'+rows.length+' من '+total+'</span></div><div class="tablewrap"><table><thead><tr><th>الصف</th><th>كود الصنف</th><th>باركود</th><th>اسم الصنف</th><th>النتيجة</th></tr></thead><tbody id="'+targetId+'-'+kind+'">'+(rows.length?importIssueRowsHtml(rows,key,kind):'<tr><td colspan="5">لا توجد سجلات في هذه الفئة.</td></tr>')+'</tbody></table></div><button type="button" class="soft" id="'+targetId+'-'+kind+'-more" '+(rows.length>=total?'hidden':'')+'>عرض 500 نتيجة أخرى</button></section>';
  const container=$(targetId);if(!container)return;
  const closeId=targetId+'-close';
  container.innerHTML='<div class="panel"><div class="headrow"><h3>تفاصيل نتائج الاستيراد</h3><button type="button" class="soft" id="'+closeId+'">إغلاق التفاصيل</button></div>'+table(errRows,'error_codes','الصفوف المرفوضة','errors',importDetailTotals.errors)+table(warnRows,'warning_codes','ملاحظات استكمال البيانات','warnings',importDetailTotals.warnings)+'</div>';
  $(closeId).onclick=()=>{container.innerHTML='';importDetailBatchId=null;};
  $(targetId+'-errors-more').onclick=()=>loadMoreProductImportDetails('errors');
  $(targetId+'-warnings-more').onclick=()=>loadMoreProductImportDetails('warnings');
```

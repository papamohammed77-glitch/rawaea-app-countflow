# JavaScript — import commit, export and reconciliation

## Import commit/stream, export history/download, reconciliation
Source: `countflow-admin.html:3651-3743`

```javascript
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
 async function downloadOperationExport(format,scope='full'){
  const s=state.selectedSession;if(!s)return notify('اختر عملية جرد أولاً.',true);if(format==='xlsx'&&scope==='full'&&s.status!=='completed')return notify('ملف Excel الكامل متاح بعد إغلاق الجلسة نهائياً.',true);
  const button=$(scope==='client_balance'?'exportClientBalance':format==='xlsx'?'exportOperationXlsx':'exportOperationCsv');button.disabled=true;
  try{
   const {data,error}=await db.functions.invoke('counting-export-session',{body:{session_id:s.id,format,scope}});
   if(error)throw error;if(!data?.signed_url)throw new Error(data?.error||'تعذر تجهيز ملف التصدير');
   const a=document.createElement('a');a.href=data.signed_url;a.download=data.file_name||('CountFlow_'+s.id+'.'+format);a.rel='noopener';document.body.appendChild(a);a.click();a.remove();
   notify(scope==='client_balance'?'تم إنشاء ملف رصيد العميل؛ راجع ورقة استكمالات البيانات للتنبيهات':'اكتمل تصدير ملف '+(format==='xlsx'?'Excel':'CSV')+'.');await loadOperationExportHistory();
  }catch(e){fail(scope==='client_balance'?'تعذر تسليم رصيد العميل':'تعذر تصدير عملية الجرد',e);}
  finally{button.disabled=false;}
 }
 async function loadOperationReconciliation(){
  const s=state.selectedSession;if(!s)return;
  const {data:runs,error}=await db.from('count_reconciliation_runs').select('id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted,computed_at').eq('session_id',s.id).order('run_number',{ascending:false}).limit(10);
  if(error){$('operationReconciliation').textContent='تعذر تحميل نتائج التسوية. حاول تحديث الصفحة.';return;}
  if(!(runs||[]).length){$('operationReconciliation').innerHTML='<div class="empty">لم يتم احتساب تسوية لهذه العملية بعد.</div>';$('exportClientBalance').disabled=true;$('exportClientBalance').title='لا توجد تسوية معتمدة بعد';return;}
  const latest=runs[0],selected=state.selectedSession;
  $('exportClientBalance').disabled=!(selected?.status==='completed'&&latest.status==='approved');
  $('exportClientBalance').title=$('exportClientBalance').disabled?'أغلق المهمة واعتمد آخر تسوية أولاً':'تصدير نتائج هذه المهمة فقط';
  const {data:lines,error:lineError}=await db.from('count_reconciliation_lines').select('product_sku,product_name,location_path,unit,expected_quantity,counted_quantity,variance_quantity,variance_percent,result_status').eq('run_id',latest.id).order('product_sku').limit(5000);
  if(lineError){$('operationReconciliation').textContent='تعذر تحميل تفاصيل التسوية. حاول تحديث الصفحة.';return;}
  $('operationReconciliation').innerHTML='<div class="toolbar"><span class="pill">التسوية رقم '+latest.run_number+' · '+esc(statusName(latest.status))+'</span><span>متوقع '+latest.expected_rows+'</span><span>معدود '+latest.counted_rows+'</span><span>متطابق '+latest.matched_rows+'</span><span>فروقات '+latest.variance_rows+'</span><span>غير معدود '+latest.uncounted_rows+'</span></div><div class="tablewrap"><table><thead><tr><th>كود الصنف</th><th>الصنف</th><th>الموقع</th><th>الوحدة</th><th>المتوقع</th><th>المعدود</th><th>الفرق</th><th>النتيجة</th></tr></thead><tbody>'+(lines||[]).map(x=>'<tr><td>'+esc(x.product_sku)+'</td><td>'+esc(x.product_name)+'</td><td>'+esc(x.location_path)+'</td><td>'+esc(x.unit)+'</td><td>'+x.expected_quantity+'</td><td>'+x.counted_quantity+'</td><td>'+x.variance_quantity+'</td><td>'+esc(resultStatusLabel(x.result_status))+'</td></tr>').join('')+'</tbody></table></div>';
 }
 function operationPreviewFormatNumber(value){
  if(value===null||value===undefined||value==='')return '—';const number=Number(value);
  return Number.isFinite(number)?number.toLocaleString('ar-EG',{maximumFractionDigits:3}):'—';
 }
 function operationPreviewStatusLabel(status){
  return ({planned:'مخططة',active:'قيد التنفيذ',paused:'متوقفة مؤقتاً',review:'قيد المراجعة',completed:'مكتملة',cancelled:'ملغاة'})[status]||status||'—';
 }
```

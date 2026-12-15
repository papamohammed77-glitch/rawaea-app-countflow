# Lines 3238-3486 (Total 249)
3238:     return await new Promise((resolve,reject)=>{
3239:      let pending=[],count=0,parseErrors=0,sourceRowNumber=2,chain=Promise.resolve(),settled=false;
3240:      const failParse=error=>{if(settled)return;settled=true;reject(error);};
3241:      Papa.parse(file,{header:true,skipEmptyLines:false,dynamicTyping:false,transformHeader:x=>String(x||'').trim(),
3242:       step:(result,parser)=>{
3243:        const currentSourceRow=sourceRowNumber++;
3244:        if(result.errors?.length){parseErrors+=result.errors.length;return;}
3245:        const row=result.data||{};
3246:        if(!Object.keys(row).some(k=>String(row[k]??'').trim()!==''))return;
3247:        count++;pending.push({row,rowNumber:currentSourceRow});
3248:        if(pending.length>=1000){
3249:         parser.pause();const chunk=pending;pending=[];
3250:         chain=chain.then(()=>onChunk(chunk)).then(()=>{if(!settled)parser.resume();}).catch(error=>{parser.abort();failParse(error);});
3251:        }
3252:       },
3253:       complete:()=>{
3254:        if(settled)return;
3255:        chain.then(async()=>{
3256:         if(pending.length)await onChunk(pending);
3257:         if(!count)throw new Error('لم يتم العثور على صفوف بيانات صالحة في CSV.');
3258:         settled=true;resolve({count,parseErrors});
3259:        }).catch(failParse);
3260:       },
3261:       error:failParse
3262:      });
3263:     });
3264:    }
3265:    if(ext==='xls'){
3266:     const parsed=await parseProductImportFile(file),rows=parsed.rows||[];
3267:     if(!rows.length)throw new Error('لم يتم العثور على صفوف بيانات صالحة في XLS.');
3268:     for(let offset=0;offset<rows.length;offset+=1000){
3269:      const chunk=rows.slice(offset,offset+1000).map((row,index)=>({row,rowNumber:offset+index+2}));
3270:      await onChunk(chunk);
3271:     }
3272:     return {count:rows.length,parseErrors:0};
3273:    }
3274:    throw new Error('امتداد الملف غير مدعوم. استخدم XLSX أو CSV أو XLS حتى 8MB.');
3275:   }
3276:   $('operationImportFile').addEventListener('change',()=>{
3277:    state.operationImportRows=[];state.operationImportRowCount=0;
3278:    $('operationImportPreview').textContent='';$('operationImportResult').textContent='';
3279:    $('operationCommitImport').disabled=true;
3280:   });
3281:   function operationImportSampleSummary(row){
3282:   const value=aliases=>String(operationValue(row,aliases)||'').trim();
3283:   const name=value(['name','product_name','item_name','اسم الصنف']);
3284:   const sku=value(['sku','item_code','code','كود الصنف']);
3285:   const barcode=value(['barcode','bar_code','ean','upc','باركود']);
3286:   const unit=value(['base_unit','unit','uom','الوحدة','وحدة القياس']);
3287:   const quantity=value(['expected_qty','expected_quantity','book_qty','الكمية الدفترية','الرصيد الدفتري']);
3288:   const location=value(['location_code','location','bin','shelf','الموقع','كود الموقع']);
3289:   const parts=['الصنف: '+(name||'اسم غير متاح')];
3290:   if(sku)parts.push('الكود: '+sku);
3291:   if(barcode)parts.push('الباركود: '+barcode);
3292:   if(unit)parts.push('الوحدة: '+unit);
3293:   if(quantity)parts.push('الرصيد المرجعي: '+quantity);
3294:   if(location)parts.push('الموقع: '+location);
3295:   return parts.join(' · ');
3296:  }
3297:  $('operationPreviewImport').addEventListener('click',async()=>{
3298:    const file=$('operationImportFile').files[0];if(!file)return notify('اختر ملف CSV أو Excel أولاً.',true);
3299:    const button=$('operationPreviewImport');button.disabled=true;
3300:    try{
3301:     const parsed=await parseProductImportFile(file);
3302:     const rows=(parsed.rows||parsed.sample||[]),headers=parsed.headers||Object.keys(rows[0]||[]);
3303:     if(!parsed.count)throw new Error('الملف لا يحتوي على صفوف بيانات.');
3304:     if(parsed.count>CF_MAX_ITEM_ROWS)throw new Error('ملف الأصناف كبير جداً لمعالجته دفعة واحدة. قسّمه إلى ملفات أصغر ثم أعد المحاولة.');
3305:     const identifierAliases=['sku','item_code','code','كود الصنف','barcode','bar_code','ean','upc','باركود'];
3306:     if(!headers.some(h=>identifierAliases.includes(String(h).trim().toLowerCase())))throw new Error('يلزم وجود عمود SKU أو باركود؛ تُرفض الصفوف التي لا تحتوي معرفاً على حدة دون إيقاف الدفعة.');
3307:     state.operationImportRows=rows.slice(0,20);state.operationImportRowCount=parsed.count;
3308:     const ext=(file.name.split('.').pop()||'').toLowerCase();state.operationImportFormat=['xlsx','xls'].includes(ext)?'xlsx':'csv';
3309:     $('operationImportPreview').textContent='تمت معاينة '+parsed.count.toLocaleString('ar-EG')+' صفاً. '+operationImportSampleSummary(state.operationImportRows[0]||{})+(parsed.parseErrors?' · صفوف متجاوزة بسبب تنسيق غير صحيح '+parsed.parseErrors:'');
3310:     $('operationImportResult').textContent='سيعاد تحليل الملف أثناء الاعتماد وإرسال كل 1,000 صف إلى فحص الخادم؛ الصفوف الناقصة أو ذات البيانات غير الصحيحة تسجل كمرفوضة ولا توقف بقية الدفعة.';
3311:     $('operationCommitImport').disabled=false;
3312:    }catch(e){
3313:     state.operationImportRows=[];state.operationImportRowCount=0;
3314:     console.warn('Operation import preview failed',e);$('operationImportPreview').textContent='تعذر قراءة الملف. تحقق من صيغة الأعمدة والملف ثم أعد المحاولة.';
3315:     $('operationCommitImport').disabled=true;
3316:    }finally{button.disabled=false;}
3317:   });
3318:   $('operationCommitImport').addEventListener('click',async()=>{
3319:    const s=state.selectedSession,p=state.project,file=$('operationImportFile').files[0];
3320:    if(!s||!p||!file||!state.operationImportRowCount)return notify('عاين ملف الأصناف أولاً.',true);
3321:    if(!['planned','active','paused','review'].includes(s.status))return notify('لا يمكن الاستيراد إلى عملية مكتملة أو ملغاة.',true);
3322:    const btn=$('operationCommitImport');btn.disabled=true;
3323:    try{
3324:     const checksum=await hashFileInChunks(file);
3325:     const {data:batchId,error:createError}=await db.rpc('count_create_import_batch',{
3326:      p_project_id:p.id,p_session_id:s.id,p_source_name:file.name,p_source_format:state.operationImportFormat,p_source_checksum:checksum
3327:     });
3328:     if(createError)throw createError;
3329:     let stagedAccepted=0,stagedRejected=0,processed=0;
3330:     const stage=async items=>{
3331:      if(!items.length)return;
3332:      const normalized=items.map(item=>normalizeOperationImportRow(item.row,item.rowNumber));
3333:      const {data,error}=await db.rpc('count_stage_import_rows',{p_batch_id:batchId,p_rows:normalized,p_row_offset:processed});
3334:      if(error){console.warn('Operation import staging failed',error);throw new Error('تعذر فحص الصفوف ابتداءً من الصف '+(normalized[0]?._row_number||processed+2)+'. راجع بيانات هذا الصف ثم أعد المحاولة.');}
3335:      processed+=normalized.length;
3336:      stagedAccepted+=Number(data?.accepted_rows||0);stagedRejected+=Number(data?.rejected_rows||0);
3337:      $('operationImportResult').textContent='فحص الاستيراد · '+processed.toLocaleString('ar-EG')+' / '+state.operationImportRowCount.toLocaleString('ar-EG')+' صف · مقبول '+stagedAccepted+' · مرفوض '+stagedRejected;
3338:     };
3339:     const parsed=await streamOperationImportChunks(file,stage);
3340:     if(parsed.count!==state.operationImportRowCount)throw new Error('تغير عدد صفوف الملف بعد المعاينة. أعد المعاينة قبل الاعتماد.');
3341:     const committed=await commitImportBatchInChunks(batchId,progress=>{$('operationImportResult').textContent='اعتماد دفعة العملية · مقبول '+Number(progress.accepted_rows||0)+' · مرفوض '+Number(progress.rejected_rows||0)+' · متبقٍ '+Number(progress.remaining_rows||0);});
3342:     $('operationImportResult').textContent='اكتمل الاستيراد · صفوف معالجة '+processed+' · مقبول '+Number(committed?.accepted_rows??stagedAccepted)+' · مرفوض '+Number(committed?.rejected_rows??stagedRejected)+' · صفوف متجاوزة بسبب تنسيق غير صحيح '+Number(parsed.parseErrors||0);
3343:     notify('تم استيراد أصناف العملية عبر دفعات خادمية.');
3344:     state.operationImportRows=[];state.operationImportRowCount=0;$('operationImportFile').value='';$('operationImportPreview').textContent='';
3345:     await loadOperationImportHistory();await loadProjectData();await loadOperationMetrics();
3346:    }catch(e){$('operationImportResult').textContent='لم يكتمل استيراد أصناف العملية. راجع حالة الدفعة وأعد المحاولة. '+friendlyErrorMessage(e);fail('تعذر استيراد الأصناف',e);}
3347:    finally{btn.disabled=!state.operationImportRowCount;}
3348:   });
3349:   async function loadOperationExportHistory(){
3350:   const s=state.selectedSession;if(!s)return;
3351:   const {data,error}=await db.from('count_exports').select('id,export_format,export_scope,status,storage_path,row_count,file_size_bytes,sha256,created_at').eq('session_id',s.id).eq('status','ready').order('created_at',{ascending:false}).limit(30);
3352:   if(error){$('operationExportHistory').textContent='تعذر تحميل سجل التصدير. حاول تحديث الصفحة.';return;}
3353:   const paths=(data||[]).map(x=>x.storage_path).filter(Boolean);let signed={};
3354:   if(paths.length){const {data:urls}=await db.storage.from('counting-exports').createSignedUrls(paths,600);for(const u of urls||[])signed[u.path]=u.signedUrl;}
3355:   $('operationExportHistory').innerHTML=(data||[]).length?(data||[]).map(x=>'<div class="row" style="padding:8px 0;border-bottom:1px solid var(--line)"><div class="grow"><b>'+esc(exportFormatLabel(x.export_format))+' · '+esc(exportScopeLabel(x.export_scope))+'</b><span class="sub">'+date(x.created_at)+' · '+Number(x.row_count||0)+' صف · '+Math.round((x.file_size_bytes||0)/1024)+' KB</span></div>'+(signed[x.storage_path]?'<a class="link" href="'+esc(signed[x.storage_path])+'" target="_blank" rel="noopener">تنزيل</a>':'<span class="pill">الرابط غير متاح</span>')+'</div>').join(''):'<div class="empty">لا توجد ملفات تصدير محفوظة.</div>';
3356:  }
3357:  async function downloadOperationExport(format,scope='full'){
3358:   const s=state.selectedSession;if(!s)return notify('اختر عملية جرد أولاً.',true);
3359:   const button=$(scope==='client_balance'?'exportClientBalance':format==='xlsx'?'exportOperationXlsx':'exportOperationCsv');button.disabled=true;
3360:   try{
3361:    const {data,error}=await db.functions.invoke('counting-export-session',{body:{session_id:s.id,format,scope}});
3362:    if(error)throw error;if(!data?.signed_url)throw new Error(data?.error||'تعذر تجهيز ملف التصدير');
3363:    const a=document.createElement('a');a.href=data.signed_url;a.download=data.file_name||('CountFlow_'+s.id+'.'+format);a.rel='noopener';document.body.appendChild(a);a.click();a.remove();
3364:    notify(scope==='client_balance'?'تم إنشاء ملف رصيد العميل؛ راجع ورقة استكمالات البيانات للتنبيهات':'اكتمل تصدير ملف '+(format==='xlsx'?'Excel':'CSV')+'.');await loadOperationExportHistory();
3365:   }catch(e){fail(scope==='client_balance'?'تعذر تسليم رصيد العميل':'تعذر تصدير عملية الجرد',e);}
3366:   finally{button.disabled=false;}
3367:  }
3368:  async function loadOperationReconciliation(){
3369:   const s=state.selectedSession;if(!s)return;
3370:   const {data:runs,error}=await db.from('count_reconciliation_runs').select('id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted,computed_at').eq('session_id',s.id).order('run_number',{ascending:false}).limit(10);
3371:   if(error){$('operationReconciliation').textContent='تعذر تحميل نتائج التسوية. حاول تحديث الصفحة.';return;}
3372:   if(!(runs||[]).length){$('operationReconciliation').innerHTML='<div class="empty">لم يتم احتساب تسوية لهذه العملية بعد.</div>';$('exportClientBalance').disabled=true;$('exportClientBalance').title='لا توجد تسوية معتمدة بعد';return;}
3373:   const latest=runs[0],selected=state.selectedSession;
3374:   $('exportClientBalance').disabled=!(selected?.status==='completed'&&latest.status==='approved');
3375:   $('exportClientBalance').title=$('exportClientBalance').disabled?'أغلق المهمة واعتمد آخر تسوية أولاً':'تصدير نتائج هذه المهمة فقط';
3376:   const {data:lines,error:lineError}=await db.from('count_reconciliation_lines').select('product_sku,product_name,location_path,unit,expected_quantity,counted_quantity,variance_quantity,variance_percent,result_status').eq('run_id',latest.id).order('product_sku').limit(5000);
3377:   if(lineError){$('operationReconciliation').textContent='تعذر تحميل تفاصيل التسوية. حاول تحديث الصفحة.';return;}
3378:   $('operationReconciliation').innerHTML='<div class="toolbar"><span class="pill">التسوية رقم '+latest.run_number+' · '+esc(statusName(latest.status))+'</span><span>متوقع '+latest.expected_rows+'</span><span>معدود '+latest.counted_rows+'</span><span>متطابق '+latest.matched_rows+'</span><span>فروقات '+latest.variance_rows+'</span><span>غير معدود '+latest.uncounted_rows+'</span></div><div class="tablewrap"><table><thead><tr><th>كود الصنف</th><th>الصنف</th><th>الموقع</th><th>الوحدة</th><th>المتوقع</th><th>المعدود</th><th>الفرق</th><th>النتيجة</th></tr></thead><tbody>'+(lines||[]).map(x=>'<tr><td>'+esc(x.product_sku)+'</td><td>'+esc(x.product_name)+'</td><td>'+esc(x.location_path)+'</td><td>'+esc(x.unit)+'</td><td>'+x.expected_quantity+'</td><td>'+x.counted_quantity+'</td><td>'+x.variance_quantity+'</td><td>'+esc(resultStatusLabel(x.result_status))+'</td></tr>').join('')+'</tbody></table></div>';
3379:  }
3380:  async function previewOperation(){
3381:   const s=state.selectedSession,p=state.project;if(!s||!p)return;
3382:   const win=window.open('','_blank');if(!win)return notify('اسمح بالنوافذ المنبثقة لمعاينة وطباعة التقرير.',true);
3383:   win.document.write('<!doctype html><html lang="ar" dir="rtl"><meta charset="utf-8"><title>تقرير '+esc(s.name)+'</title><body style="font-family:Arial;padding:24px">جار تجهيز التقرير…</body></html>');win.document.close();
3384:   try{
3385:    const [k,ec,pc,assign,runs]=await Promise.all([
3386:     db.rpc('count_session_kpis',{p_session_id:s.id}),
3387:     db.from('count_entries').select('id',{count:'exact',head:true}).eq('session_id',s.id),
3388:     db.from('count_products').select('id',{count:'exact',head:true}).eq('project_id',p.id).eq('is_active',true),
3389:     db.from('count_assignments').select('member_id,status,location_id').eq('session_id',s.id),
3390:     db.from('count_reconciliation_runs').select('id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted').eq('session_id',s.id).order('run_number',{ascending:false}).limit(1)
3391:    ]);
3392:    for(const x of [k,ec,pc,assign,runs])if(x.error)throw x.error;
3393:    const latest=runs.data?.[0]||null;let lines=[];
3394:    if(latest){const q=await db.from('count_reconciliation_lines').select('product_sku,product_name,location_path,unit,expected_quantity,counted_quantity,variance_quantity,variance_percent,result_status').eq('run_id',latest.id).order('product_sku').limit(5000);if(q.error)throw q.error;lines=q.data||[];}
3395:    const memberIds=[...new Set((assign.data||[]).map(x=>x.member_id))],mr=memberIds.length?await db.from('count_members').select('id,display_name,username,role').in('id',memberIds):{data:[],error:null};if(mr.error)throw mr.error;
3396:    const mm=Object.fromEntries((mr.data||[]).map(x=>[x.id,x]));
3397:    const kpi=k.data||{},expected=Number(kpi.expected_positions||0),counted=Number(kpi.counted_positions||0),totalProducts=Number(kpi.total_products||pc.count||0),countedProducts=Number(kpi.counted_products||0),coveragePct=expected>0?counted/expected*100:(totalProducts>0?countedProducts/totalProducts*100:null);
3398:    const css='body{font-family:Arial,sans-serif;color:#172d3d;margin:24px}table{width:100%;border-collapse:collapse;margin-top:14px}th,td{border:1px solid #ccd6dc;padding:7px;text-align:right;font-size:12px}th{background:#eef3f5}.meta{color:#52616b;margin:12px 0}.stats{display:flex;gap:10px;flex-wrap:wrap;margin:16px 0}.stats div{border:1px solid #ccd6dc;padding:12px;min-width:120px}.stats b{display:block;font-size:20px;margin-top:5px}@media print{.print-actions{display:none}body{margin:10mm}}';
3399:    const html='<!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><title>'+esc(s.name)+'</title><style>'+css+'</style></head><body><div class="print-actions"><button onclick="window.print()">طباعة / حفظ PDF</button></div><h1>تقرير عملية الجرد</h1><h2>'+esc(p.name)+' · '+esc(s.name)+'</h2><div class="meta">رقم التكليف: '+esc(p.code)+' · الحالة: '+esc(statusName(s.status))+' · الإنشاء: '+esc(date(s.created_at))+' · البدء: '+esc(date(s.started_at))+' · الإغلاق: '+esc(date(s.closed_at))+'</div><div class="stats"><div>عمليات العد<b>'+(ec.count||0)+'</b></div><div>الأصناف<b>'+(pc.count||0)+'</b></div><div>أعضاء العملية<b>'+memberIds.length+'</b></div><div>التغطية<b>'+(coveragePct==null?'—':coveragePct.toFixed(1)+'%')+'</b></div></div><h2>الفريق</h2><table><thead><tr><th>المستخدم</th><th>اسم المستخدم</th><th>الدور</th></tr></thead><tbody>'+(mr.data||[]).map(x=>'<tr><td>'+esc(x.display_name)+'</td><td>'+esc(x.username)+'</td><td>'+esc(roleName(x.role))+'</td></tr>').join('')+'</tbody></table><h2 style="margin-top:22px">نتائج التسوية '+(latest?'رقم '+latest.run_number+' · '+esc(statusName(latest.status)):'—')+'</h2>'+(latest?'<p>متوقع '+latest.expected_rows+' · معدود '+latest.counted_rows+' · مطابق '+latest.matched_rows+' · فروقات '+latest.variance_rows+' · غير معدود '+latest.uncounted_rows+'</p>':'<p>لم يتم احتساب تسوية بعد.</p>')+(lines.length?'<table><thead><tr><th>SKU</th><th>الصنف</th><th>الموقع</th><th>الوحدة</th><th>المتوقع</th><th>المعدود</th><th>الفرق</th><th>٪</th><th>النتيجة</th></tr></thead><tbody>'+lines.map(x=>'<tr><td>'+esc(x.product_sku)+'</td><td>'+esc(x.product_name)+'</td><td>'+esc(x.location_path)+'</td><td>'+esc(x.unit)+'</td><td>'+x.expected_quantity+'</td><td>'+x.counted_quantity+'</td><td>'+x.variance_quantity+'</td><td>'+x.variance_percent+'</td><td>'+esc(x.result_status)+'</td></tr>').join('')+'</tbody></table>':'');
3400:    win.document.open();win.document.write(html);win.document.close();
3401:   }catch(e){console.error('Operation report preview failed',e);win.document.body.textContent='تعذر تجهيز التقرير. أعد تحميل بيانات العملية ثم حاول مرة أخرى.';fail('تعذر تجهيز التقرير',e);}
3402:  }
3403: 
3404: 
3405:   function ownerCockpitFormat(value){const n=Number(value);return Number.isFinite(n)?n.toLocaleString('ar-EG',{maximumFractionDigits:6}):'—';}
3406:   function ownerCockpitShortId(value){const v=String(value||'');return v.length>18?v.slice(0,8)+'…'+v.slice(-6):v||'—';}
3407:   async function ownerCockpitAssertOwner(){
3408:    const owner=await isPlatformOwner();
3409:    if(!owner){state.platformOwner=false;document.querySelectorAll('[data-owner-only]').forEach(el=>el.classList.add('hidden'));activateTab('overview');$('ownerCockpitSecurityState').textContent='تم رفض الوصول';$('ownerCockpitSecurityState').className='pill off';notify('تم رفض الوصول: هذه الشاشة متاحة لمالك المنصة فقط.',true);return false;}
3410:    state.platformOwner=true;$('ownerCockpitSecurityState').textContent='تم التحقق من هوية المالك';$('ownerCockpitSecurityState').className='pill ok';return true;
3411:   }
3412:   function ownerCockpitPopulateFilters(){
3413:    const project=$('ownerCockpitProjectFilter'),session=$('ownerCockpitSessionFilter'),variance=$('ownerCockpitVarianceSession'),keepProject=project.value,keepSession=session.value,keepVariance=variance.value;
3414:    project.innerHTML='<option value="">كل ملفات التكليف</option>'+(state.projects||[]).map(p=>'<option value="'+esc(p.id)+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');
3415:    if((state.projects||[]).some(p=>p.id===keepProject))project.value=keepProject;
3416:    const scoped=(state.allSessions||[]).filter(s=>!project.value||s.project_id===project.value);
3417:    session.innerHTML='<option value="">كل العمليات</option>'+scoped.map(s=>'<option value="'+esc(s.id)+'">'+esc(s.name)+' · '+esc((state.projects||[]).find(p=>p.id===s.project_id)?.name||'ملف غير معروف')+'</option>').join('');
3418:    if(scoped.some(s=>s.id===keepSession))session.value=keepSession;
3419:    const all=state.allSessions||[];
3420:    variance.innerHTML='<option value="">اختر عملية لعرض الفروقات</option>'+all.map(s=>'<option value="'+esc(s.id)+'">'+esc(s.name)+' · '+esc((state.projects||[]).find(p=>p.id===s.project_id)?.name||'ملف غير معروف')+'</option>').join('');if(all.some(s=>s.id===keepVariance))variance.value=keepVariance;
3421:    $('ownerCockpitProjectCount').textContent=ownerCockpitFormat((state.projects||[]).length);$('ownerCockpitSessionCount').textContent=ownerCockpitFormat(all.length);
3422:   }
3423:   async function ownerCockpitLoadLookups(rows){
3424:    const productIds=[...new Set(rows.map(x=>x.product_id).filter(Boolean))],locationIds=[...new Set(rows.flatMap(x=>[x.location_id,x.branch_location_id]).filter(Boolean))],memberIds=[...new Set(rows.map(x=>x.member_id).filter(Boolean))];
3425:    const fetchIds=async(table,columns,ids)=>{const out=[];for(let i=0;i<ids.length;i+=100){const {data,error}=await db.from(table).select(columns).in('id',ids.slice(i,i+100));if(error)throw error;out.push(...(data||[]));}return out;};
3426:    const [p,l,m]=await Promise.all([fetchIds('count_products','id,project_id,name,barcode,sku,base_unit,units',productIds),fetchIds('count_locations','id,project_id,parent_id,location_type,code,name',locationIds),fetchIds('count_members','id,project_id,display_name,username,role',memberIds)]);
3427:    state.ownerCockpitProducts=new Map(p.map(x=>[x.id,x]));state.ownerCockpitLocations=new Map(l.map(x=>[x.id,x]));state.ownerCockpitMembers=new Map(m.map(x=>[x.id,x]));
3428:   }
3429:   function ownerCockpitEntryIsContextMarker(row){return !row.product_id&&!String(row.raw_barcode||'').trim()&&Number(row.quantity||0)===0&&Boolean(row.raw_branch_barcode||row.raw_shelf_barcode);}
3430:   function ownerCockpitUnitOptions(product){
3431:    if(!product)return [];const base=String(product.base_unit||'').trim();if(!base)return [];
3432:    const out=[{name:base,factor:1,base:true}];
3433:    for(const u of productUnitRows(Array.isArray(product.units)?product.units:[])){const name=String(u?.name||'').trim(),factor=Number(u?.factor_to_base??u?.conversion_factor??u?.factor);if(name&&Number.isFinite(factor)&&factor>0&&!out.some(x=>x.name.toLowerCase()===name.toLowerCase()))out.push({name,factor,base:false});}
3434:    return out;
3435:   }
3436:   function ownerCockpitCanEdit(row){
3437:    if(ownerCockpitEntryIsContextMarker(row)||!['count','correction'].includes(String(row.entry_kind||'count')))return false;
3438:    if(row.entry_kind==='correction'){
3439:     if(!row.correction_action||row.correction_action==='delete_card')return false;
3440:     const opts=ownerCockpitUnitOptions(state.ownerCockpitProducts.get(row.product_id));
3441:     if(row.correction_action==='add_unit')return opts.some(x=>!x.base&&x.name===row.unit);
3442:     return opts.some(x=>x.base&&x.name===row.unit);
3443:    }
3444:    if(row.product_id)return ownerCockpitUnitOptions(state.ownerCockpitProducts.get(row.product_id)).some(x=>x.name===row.unit);
3445:    return Boolean(String(row.raw_barcode||'').trim());
3446:   }
3447:   function renderOwnerCockpitRows(){
3448:    const host=$('ownerCockpitTable'),rows=state.ownerCockpitRows||[];if(!rows.length){host.innerHTML='<div class="empty">لا توجد سجلات مطابقة للفلاتر الحالية.</div>';return;}
3449:    const sessions=new Map((state.allSessions||[]).map(x=>[x.id,x])),projects=new Map((state.projects||[]).map(x=>[x.id,x]));
3450:    host.innerHTML='<table><thead><tr><th>معرّف السجل</th><th>ملف التكليف / العملية</th><th>الصنف والباركود</th><th>الكمية المسجلة</th><th>كمية الأساس</th><th>الفرع / الرف</th><th>العداد</th><th>توقيت العد</th><th>الإجراءات</th></tr></thead><tbody>'+rows.map(row=>{
3451:     const p=state.ownerCockpitProducts.get(row.product_id),l=state.ownerCockpitLocations.get(row.location_id),b=state.ownerCockpitLocations.get(row.branch_location_id),m=state.ownerCockpitMembers.get(row.member_id),s=sessions.get(row.session_id),project=projects.get(row.project_id);
3452:     const marker=ownerCockpitEntryIsContextMarker(row),unknown=!row.product_id&&!marker,name=p?.name||(unknown?'صنف غير مربوط':'علامة سياق موقع'),barcode=p?.barcode||p?.sku||row.raw_barcode||row.scan_code||row.raw_shelf_barcode||row.raw_branch_barcode||'—',place=[b?.name||b?.code,l?.name||l?.code].filter(Boolean).join(' / ')||'—';
3453:     const disabled=!ownerCockpitCanEdit(row),editReason=marker?'علامة سياق وليست كمية':row.correction_action==='delete_card'?'تصحيح حذف بكمية مستهدفة صفر؛ لا يمكن تغيير أثره':'نوع السجل أو وحدة الصنف لا يقبل التعديل المباشر',kind=row.entry_kind==='correction'?'تصحيح: '+(row.correction_action||''):marker?'سياق غير معروف':unknown?'باركود غير مربوط':'عد';
3454:     return '<tr data-owner-entry-row="'+esc(row.id)+'"><td><span class="cf-owner-entry-id" title="'+esc(row.id)+'">'+esc(ownerCockpitShortId(row.id))+'</span><span class="cf-owner-entry-sub">'+esc(kind)+'</span></td><td><b>'+esc(project?.name||ownerCockpitShortId(row.project_id))+'</b><span class="cf-owner-entry-sub">'+esc(s?.name||ownerCockpitShortId(row.session_id))+'</span></td><td><div class="cf-owner-entry-main">'+esc(name)+'</div><span class="cf-owner-entry-sub" dir="ltr">'+esc(barcode)+'</span></td><td><b>'+esc(ownerCockpitFormat(row.quantity))+'</b> '+esc(row.unit||'')+'</td><td>'+esc(ownerCockpitFormat(row.base_quantity))+'</td><td>'+esc(place)+'</td><td>'+esc(m?.display_name||m?.username||ownerCockpitShortId(row.member_id))+'</td><td>'+esc(date(row.counted_at))+'</td><td><div class="cf-owner-row-actions"><button type="button" class="soft" data-owner-entry-edit="'+esc(row.id)+'" '+(disabled?'disabled title="'+esc(editReason)+'"':'')+'>تعديل</button><button type="button" class="danger" data-owner-entry-delete="'+esc(row.id)+'">حذف</button></div></td></tr>';
3455:    }).join('')+'</tbody></table>';
3456:    host.querySelectorAll('[data-owner-entry-edit]').forEach(b=>b.addEventListener('click',()=>editOwnerCockpitEntry(b.dataset.ownerEntryEdit).catch(e=>fail('تعذر تعديل سجل العد',e))));
3457:    host.querySelectorAll('[data-owner-entry-delete]').forEach(b=>b.addEventListener('click',()=>deleteOwnerCockpitEntry(b.dataset.ownerEntryDelete).catch(e=>fail('تعذر حذف سجل العد',e))));
3458:   }
3459:   async function ownerCockpitLoadStats(){
3460:    const [all,unknown]=await Promise.all([db.from('count_entries').select('id',{count:'exact',head:true}),db.from('count_entries').select('id',{count:'exact',head:true}).is('product_id',null)]);
3461:    if(all.error)throw all.error;if(unknown.error)throw unknown.error;
3462:    state.ownerCockpitTotal=Number(all.count||0);state.ownerCockpitUnknownTotal=Number(unknown.count||0);$('ownerCockpitTotalCount').textContent=ownerCockpitFormat(state.ownerCockpitTotal);$('ownerCockpitUnknownCount').textContent=ownerCockpitFormat(state.ownerCockpitUnknownTotal);
3463:   }
3464:   async function loadOwnerCockpitPage(page=1){
3465:    if(!await ownerCockpitAssertOwner())return;
3466:    const token=++state.ownerCockpitRequestToken;state.ownerCockpitPage=Math.max(1,Number(page)||1);$('ownerCockpitLedgerStatus').textContent='جارٍ تحميل الصفحة من قاعدة البيانات…';$('ownerCockpitTable').setAttribute('aria-busy','true');
3467:    try{
3468:     const start=(state.ownerCockpitPage-1)*state.ownerCockpitPageSize,end=start+state.ownerCockpitPageSize-1;
3469:     let q=db.from('count_entries').select('id,project_id,session_id,product_id,raw_barcode,raw_shelf_barcode,raw_branch_barcode,quantity,unit,unit_factor_to_base,base_quantity,location_id,branch_location_id,member_id,counted_at,entry_kind,correction_action,correction_target_quantity,scan_code,note,revision,supersedes_id',{count:'exact'});
3470:     const project=$('ownerCockpitProjectFilter').value,session=$('ownerCockpitSessionFilter').value,search=String($('ownerCockpitSearch').value||'').trim().replace(/[^\p{L}\p{N}-]/gu,'').slice(0,100);
3471:     if(project)q=q.eq('project_id',project);if(session)q=q.eq('session_id',session);if(search)q=q.or('raw_barcode.ilike.%'+search+'%,scan_code.ilike.%'+search+'%');
3472:     const {data,error,count}=await q.order('counted_at',{ascending:false}).order('id',{ascending:false}).range(start,end);if(error)throw error;if(token!==state.ownerCockpitRequestToken)return;
3473:     state.ownerCockpitRows=data||[];state.ownerCockpitTotalFiltered=Number(count||0);await ownerCockpitLoadLookups(state.ownerCockpitRows);if(token!==state.ownerCockpitRequestToken)return;
3474:     renderOwnerCockpitRows();const pages=Math.max(1,Math.ceil(state.ownerCockpitTotalFiltered/state.ownerCockpitPageSize));
3475:     $('ownerCockpitPageLabel').textContent=ownerCockpitFormat(state.ownerCockpitTotalFiltered)+' سجل';$('ownerCockpitPagerLabel').textContent='صفحة '+ownerCockpitFormat(state.ownerCockpitPage)+' من '+ownerCockpitFormat(pages);
3476:     $('ownerCockpitPrev').disabled=state.ownerCockpitPage<=1;$('ownerCockpitNext').disabled=state.ownerCockpitPage>=pages;$('ownerCockpitLedgerStatus').textContent='تم تحميل '+ownerCockpitFormat(state.ownerCockpitRows.length)+' سجل من '+ownerCockpitFormat(state.ownerCockpitTotalFiltered)+' سجل مطابق.';
3477:     await ownerCockpitLoadStats();
3478:    }catch(error){if(token!==state.ownerCockpitRequestToken)return;$('ownerCockpitTable').innerHTML='<div class="empty">تعذر تحميل سجل العد. راجع الاتصال ثم أعد المحاولة.</div>';$('ownerCockpitLedgerStatus').textContent=friendlyErrorMessage(error);throw error;}
3479:    finally{if(token===state.ownerCockpitRequestToken)$('ownerCockpitTable').removeAttribute('aria-busy');}
3480:   }
3481:   async function editOwnerCockpitEntry(entryId){
3482:    if(!await ownerCockpitAssertOwner())return;const row=state.ownerCockpitRows.find(x=>x.id===entryId);
3483:    if(!row||!ownerCockpitCanEdit(row)){notify('هذا السجل لا يقبل التعديل المباشر.',true);return;}
3484:    const reason=await promptReason('اكتب سبباً للتأكيد. تنبيه: سياسة النظام الحالية تمنع حفظ أحداث تدقيق المالك؛ هذا السبب لن يُحفظ في قاعدة البيانات، وسيظهر فقط في نافذة التأكيد التالية.',{title:'سبب تعديل سجل العد'});if(!reason)return;
3485:    const product=row.product_id?state.ownerCockpitProducts.get(row.product_id):null,options=product?ownerCockpitUnitOptions(product):[],action=String(row.correction_action||'');
3486:    let allowed=options;if(row.entry_kind==='correction'&&action!=='add_unit')allowed=options.filter(x=>x.base);if(row.entry_kind==='correction'&&action==='add_unit')allowed=options.filter(x=>!x.base);
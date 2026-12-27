# Operation import, export and reconciliation tools

**Source:** `countflow-admin.html` — lines 3659–3834.

```javascript
003659 |  }
003660 |  function operationValue(row,aliases){const keys=Object.keys(row||{});for(const alias of aliases){const key=keys.find(k=>String(k).trim().toLowerCase()===alias.toLowerCase());if(key!==undefined)return row[key];}return '';}
003661 |   function normalizeOperationImportRow(row,rowNumber){
003662 |    let units=operationValue(row,['units','unit_options','الوحدات']);
003663 |    if(typeof units==='string'&&units.trim()){try{units=JSON.parse(units);}catch(_){units=[];}}
003664 |    if(!Array.isArray(units))units=[];
003665 |    const value=aliases=>String(operationValue(row,aliases)??'').trim();
003666 |    return {
003667 |     _row_number:Number(rowNumber)||2,_source_row:row,
003668 |     sku:value(['sku','item_code','code','كود الصنف'])||null,
003669 |     barcode:value(['barcode','bar_code','ean','upc','باركود'])||null,
003670 |     name:value(['name','product_name','item_name','اسم الصنف'])||null,
003671 |     category:value(['category','group','الفئة','التصنيف'])||null,
003672 |     base_unit:value(['base_unit','unit','uom','الوحدة','وحدة القياس'])||null,
003673 |     units,
003674 |     expected_qty:value(['expected_qty','expected_quantity','book_qty','الكمية الدفترية','الرصيد الدفتري']),
003675 |     location_code:value(['location_code','location','bin','shelf','الموقع','كود الموقع']),
003676 |     image_url:value(['image_url','image','photo','رابط الصورة'])||null
003677 |    };
003678 |   }
003679 |   async function streamOperationImportChunks(file,onChunk){
003680 |    const ext=(file.name.split('.').pop()||'').toLowerCase();
003681 |    if(ext==='xlsx'){
003682 |     let pending=[],count=0;
003683 |     const parsed=await streamXlsxProductRows(file,async row=>{
003684 |      count++;pending.push({row,rowNumber:Number(row.__countflowRowNumber)||count+1});
003685 |      if(pending.length>=1000){const chunk=pending;pending=[];await onChunk(chunk);}
003686 |     });
003687 |     if(pending.length)await onChunk(pending);
003688 |     if(parsed.count!==count)throw new Error('تغير عدد سجلات XLSX أثناء الاستيراد.');
003689 |     return {count,parseErrors:0};
003690 |    }
003691 |    if(ext==='csv'){
003692 |     if(!window.Papa)throw new Error('مكتبة قراءة CSV غير متاحة. أعد تحميل الصفحة ثم حاول مرة أخرى.');
003693 |     return await new Promise((resolve,reject)=>{
003694 |      let pending=[],count=0,parseErrors=0,sourceRowNumber=2,chain=Promise.resolve(),settled=false;
003695 |      const failParse=error=>{if(settled)return;settled=true;reject(error);};
003696 |      Papa.parse(file,{header:true,skipEmptyLines:false,dynamicTyping:false,transformHeader:x=>String(x||'').trim(),
003697 |       step:(result,parser)=>{
003698 |        const currentSourceRow=sourceRowNumber++;
003699 |        if(result.errors?.length){parseErrors+=result.errors.length;return;}
003700 |        const row=result.data||{};
003701 |        if(!Object.keys(row).some(k=>String(row[k]??'').trim()!==''))return;
003702 |        count++;pending.push({row,rowNumber:currentSourceRow});
003703 |        if(pending.length>=1000){
003704 |         parser.pause();const chunk=pending;pending=[];
003705 |         chain=chain.then(()=>onChunk(chunk)).then(()=>{if(!settled)parser.resume();}).catch(error=>{parser.abort();failParse(error);});
003706 |        }
003707 |       },
003708 |       complete:()=>{
003709 |        if(settled)return;
003710 |        chain.then(async()=>{
003711 |         if(pending.length)await onChunk(pending);
003712 |         if(!count)throw new Error('لم يتم العثور على صفوف بيانات صالحة في CSV.');
003713 |         settled=true;resolve({count,parseErrors});
003714 |        }).catch(failParse);
003715 |       },
003716 |       error:failParse
003717 |      });
003718 |     });
003719 |    }
003720 |    if(ext==='xls'){
003721 |     const parsed=await parseProductImportFile(file),rows=parsed.rows||[];
003722 |     if(!rows.length)throw new Error('لم يتم العثور على صفوف بيانات صالحة في XLS.');
003723 |     for(let offset=0;offset<rows.length;offset+=1000){
003724 |      const chunk=rows.slice(offset,offset+1000).map((row,index)=>({row,rowNumber:offset+index+2}));
003725 |      await onChunk(chunk);
003726 |     }
003727 |     return {count:rows.length,parseErrors:0};
003728 |    }
003729 |    throw new Error('امتداد الملف غير مدعوم. استخدم XLSX أو CSV أو XLS حتى 8MB.');
003730 |   }
003731 |   $('operationImportFile').addEventListener('change',()=>{
003732 |    state.operationImportRows=[];state.operationImportRowCount=0;
003733 |    $('operationImportPreview').textContent='';$('operationImportResult').textContent='';
003734 |    $('operationCommitImport').disabled=true;
003735 |   });
003736 |   function operationImportSampleSummary(row){
003737 |   const value=aliases=>String(operationValue(row,aliases)||'').trim();
003738 |   const name=value(['name','product_name','item_name','اسم الصنف']);
003739 |   const sku=value(['sku','item_code','code','كود الصنف']);
003740 |   const barcode=value(['barcode','bar_code','ean','upc','باركود']);
003741 |   const unit=value(['base_unit','unit','uom','الوحدة','وحدة القياس']);
003742 |   const quantity=value(['expected_qty','expected_quantity','book_qty','الكمية الدفترية','الرصيد الدفتري']);
003743 |   const location=value(['location_code','location','bin','shelf','الموقع','كود الموقع']);
003744 |   const parts=['الصنف: '+(name||'اسم غير متاح')];
003745 |   if(sku)parts.push('الكود: '+sku);
003746 |   if(barcode)parts.push('الباركود: '+barcode);
003747 |   if(unit)parts.push('الوحدة: '+unit);
003748 |   if(quantity)parts.push('الرصيد المرجعي: '+quantity);
003749 |   if(location)parts.push('الموقع: '+location);
003750 |   return parts.join(' · ');
003751 |  }
003752 |  $('operationPreviewImport').addEventListener('click',async()=>{
003753 |    const file=$('operationImportFile').files[0];if(!file)return notify('اختر ملف CSV أو Excel أولاً.',true);
003754 |    const button=$('operationPreviewImport');button.disabled=true;
003755 |    try{
003756 |     const parsed=await parseProductImportFile(file);
003757 |     const rows=(parsed.rows||parsed.sample||[]),headers=parsed.headers||Object.keys(rows[0]||[]);
003758 |     if(!parsed.count)throw new Error('الملف لا يحتوي على صفوف بيانات.');
003759 |     if(parsed.count>CF_MAX_ITEM_ROWS)throw new Error('ملف الأصناف كبير جداً لمعالجته دفعة واحدة. قسّمه إلى ملفات أصغر ثم أعد المحاولة.');
003760 |     const identifierAliases=['sku','item_code','code','كود الصنف','barcode','bar_code','ean','upc','باركود'];
003761 |     if(!headers.some(h=>identifierAliases.includes(String(h).trim().toLowerCase())))throw new Error('يلزم وجود عمود SKU أو باركود؛ تُرفض الصفوف التي لا تحتوي معرفاً على حدة دون إيقاف الدفعة.');
003762 |     state.operationImportRows=rows.slice(0,20);state.operationImportRowCount=parsed.count;
003763 |     const ext=(file.name.split('.').pop()||'').toLowerCase();state.operationImportFormat=['xlsx','xls'].includes(ext)?'xlsx':'csv';
003764 |     $('operationImportPreview').textContent='تمت معاينة '+parsed.count.toLocaleString('ar-EG')+' صفاً. '+operationImportSampleSummary(state.operationImportRows[0]||{})+(parsed.parseErrors?' · صفوف متجاوزة بسبب تنسيق غير صحيح '+parsed.parseErrors:'');
003765 |     $('operationImportResult').textContent='سيعاد تحليل الملف أثناء الاعتماد وإرسال كل 1,000 صف إلى فحص الخادم؛ الصفوف الناقصة أو ذات البيانات غير الصحيحة تسجل كمرفوضة ولا توقف بقية الدفعة.';
003766 |     $('operationCommitImport').disabled=false;
003767 |    }catch(e){
003768 |     state.operationImportRows=[];state.operationImportRowCount=0;
003769 |     console.warn('Operation import preview failed',e);$('operationImportPreview').textContent='تعذر قراءة الملف. تحقق من صيغة الأعمدة والملف ثم أعد المحاولة.';
003770 |     $('operationCommitImport').disabled=true;
003771 |    }finally{button.disabled=false;}
003772 |   });
003773 |   $('operationCommitImport').addEventListener('click',async()=>{
003774 |    const s=state.selectedSession,p=state.project,file=$('operationImportFile').files[0];
003775 |    if(!s||!p||!file||!state.operationImportRowCount)return notify('عاين ملف الأصناف أولاً.',true);
003776 |    if(!['planned','active','paused','review'].includes(s.status))return notify('لا يمكن الاستيراد إلى عملية مكتملة أو ملغاة.',true);
003777 |    const btn=$('operationCommitImport');btn.disabled=true;
003778 |    try{
003779 |     const checksum=await hashFileInChunks(file);
003780 |     const {data:batchId,error:createError}=await db.rpc('count_create_import_batch',{
003781 |      p_project_id:p.id,p_session_id:s.id,p_source_name:file.name,p_source_format:state.operationImportFormat,p_source_checksum:checksum
003782 |     });
003783 |     if(createError)throw createError;
003784 |     let stagedAccepted=0,stagedRejected=0,processed=0;
003785 |     const stage=async items=>{
003786 |      if(!items.length)return;
003787 |      const normalized=items.map(item=>normalizeOperationImportRow(item.row,item.rowNumber));
003788 |      const {data,error}=await db.rpc('count_stage_import_rows',{p_batch_id:batchId,p_rows:normalized,p_row_offset:processed});
003789 |      if(error){console.warn('Operation import staging failed',error);throw new Error('تعذر فحص الصفوف ابتداءً من الصف '+(normalized[0]?._row_number||processed+2)+'. راجع بيانات هذا الصف ثم أعد المحاولة.');}
003790 |      processed+=normalized.length;
003791 |      stagedAccepted+=Number(data?.accepted_rows||0);stagedRejected+=Number(data?.rejected_rows||0);
003792 |      $('operationImportResult').textContent='فحص الاستيراد · '+processed.toLocaleString('ar-EG')+' / '+state.operationImportRowCount.toLocaleString('ar-EG')+' صف · مقبول '+stagedAccepted+' · مرفوض '+stagedRejected;
003793 |     };
003794 |     const parsed=await streamOperationImportChunks(file,stage);
003795 |     if(parsed.count!==state.operationImportRowCount)throw new Error('تغير عدد صفوف الملف بعد المعاينة. أعد المعاينة قبل الاعتماد.');
003796 |     const committed=await commitImportBatchInChunks(batchId,progress=>{$('operationImportResult').textContent='اعتماد دفعة العملية · مقبول '+Number(progress.accepted_rows||0)+' · مرفوض '+Number(progress.rejected_rows||0)+' · متبقٍ '+Number(progress.remaining_rows||0);});
003797 |     $('operationImportResult').textContent='اكتمل الاستيراد · صفوف معالجة '+processed+' · مقبول '+Number(committed?.accepted_rows??stagedAccepted)+' · مرفوض '+Number(committed?.rejected_rows??stagedRejected)+' · صفوف متجاوزة بسبب تنسيق غير صحيح '+Number(parsed.parseErrors||0);
003798 |     notify('تم استيراد أصناف العملية عبر دفعات خادمية.');
003799 |     state.operationImportRows=[];state.operationImportRowCount=0;$('operationImportFile').value='';$('operationImportPreview').textContent='';
003800 |     await loadOperationImportHistory();await loadProjectData();await loadOperationMetrics();
003801 |    }catch(e){$('operationImportResult').textContent='لم يكتمل استيراد أصناف العملية. راجع حالة الدفعة وأعد المحاولة. '+friendlyErrorMessage(e);fail('تعذر استيراد الأصناف',e);}
003802 |    finally{btn.disabled=!state.operationImportRowCount;}
003803 |   });
003804 |   async function loadOperationExportHistory(){
003805 |   const s=state.selectedSession;if(!s)return;
003806 |   const {data,error}=await db.from('count_exports').select('id,export_format,export_scope,status,storage_path,row_count,file_size_bytes,sha256,created_at').eq('session_id',s.id).eq('status','ready').order('created_at',{ascending:false}).limit(30);
003807 |   if(error){$('operationExportHistory').textContent='تعذر تحميل سجل التصدير. حاول تحديث الصفحة.';return;}
003808 |   const paths=(data||[]).map(x=>x.storage_path).filter(Boolean);let signed={};
003809 |   if(paths.length){const {data:urls}=await db.storage.from('counting-exports').createSignedUrls(paths,600);for(const u of urls||[])signed[u.path]=u.signedUrl;}
003810 |   $('operationExportHistory').innerHTML=(data||[]).length?(data||[]).map(x=>'<div class="row" style="padding:8px 0;border-bottom:1px solid var(--line)"><div class="grow"><b>'+esc(exportFormatLabel(x.export_format))+' · '+esc(exportScopeLabel(x.export_scope))+'</b><span class="sub">'+date(x.created_at)+' · '+Number(x.row_count||0)+' صف · '+Math.round((x.file_size_bytes||0)/1024)+' KB</span></div>'+(signed[x.storage_path]?'<a class="link" href="'+esc(signed[x.storage_path])+'" target="_blank" rel="noopener">تنزيل</a>':'<span class="pill">الرابط غير متاح</span>')+'</div>').join(''):'<div class="empty">لا توجد ملفات تصدير محفوظة.</div>';
003811 |  }
003812 |  async function downloadOperationExport(format,scope='full'){
003813 |   const s=state.selectedSession;if(!s)return notify('اختر عملية جرد أولاً.',true);if(format==='xlsx'&&scope==='full'&&s.status!=='completed')return notify('ملف Excel الكامل متاح بعد إغلاق الجلسة نهائياً.',true);
003814 |   const button=$(scope==='client_balance'?'exportClientBalance':format==='xlsx'?'exportOperationXlsx':'exportOperationCsv');button.disabled=true;
003815 |   try{
003816 |    const {data,error}=await db.functions.invoke('counting-export-session',{body:{session_id:s.id,format,scope}});
003817 |    if(error)throw error;if(!data?.signed_url)throw new Error(data?.error||'تعذر تجهيز ملف التصدير');
003818 |    const a=document.createElement('a');a.href=data.signed_url;a.download=data.file_name||('CountFlow_'+s.id+'.'+format);a.rel='noopener';document.body.appendChild(a);a.click();a.remove();
003819 |    notify(scope==='client_balance'?'تم إنشاء ملف رصيد العميل؛ راجع ورقة استكمالات البيانات للتنبيهات':'اكتمل تصدير ملف '+(format==='xlsx'?'Excel':'CSV')+'.');await loadOperationExportHistory();
003820 |   }catch(e){fail(scope==='client_balance'?'تعذر تسليم رصيد العميل':'تعذر تصدير عملية الجرد',e);}
003821 |   finally{button.disabled=false;}
003822 |  }
003823 |  async function loadOperationReconciliation(){
003824 |   const s=state.selectedSession;if(!s)return;
003825 |   const {data:runs,error}=await db.from('count_reconciliation_runs').select('id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted,computed_at').eq('session_id',s.id).order('run_number',{ascending:false}).limit(10);
003826 |   if(error){$('operationReconciliation').textContent='تعذر تحميل نتائج التسوية. حاول تحديث الصفحة.';return;}
003827 |   if(!(runs||[]).length){$('operationReconciliation').innerHTML='<div class="empty">لم يتم احتساب تسوية لهذه العملية بعد.</div>';$('exportClientBalance').disabled=true;$('exportClientBalance').title='لا توجد تسوية معتمدة بعد';return;}
003828 |   const latest=runs[0],selected=state.selectedSession;
003829 |   $('exportClientBalance').disabled=!(selected?.status==='completed'&&latest.status==='approved');
003830 |   $('exportClientBalance').title=$('exportClientBalance').disabled?'أغلق المهمة واعتمد آخر تسوية أولاً':'تصدير نتائج هذه المهمة فقط';
003831 |   const {data:lines,error:lineError}=await db.from('count_reconciliation_lines').select('product_sku,product_name,location_path,unit,expected_quantity,counted_quantity,variance_quantity,variance_percent,result_status').eq('run_id',latest.id).order('product_sku').limit(5000);
003832 |   if(lineError){$('operationReconciliation').textContent='تعذر تحميل تفاصيل التسوية. حاول تحديث الصفحة.';return;}
003833 |   $('operationReconciliation').innerHTML='<div class="toolbar"><span class="pill">التسوية رقم '+latest.run_number+' · '+esc(statusName(latest.status))+'</span><span>متوقع '+latest.expected_rows+'</span><span>معدود '+latest.counted_rows+'</span><span>متطابق '+latest.matched_rows+'</span><span>فروقات '+latest.variance_rows+'</span><span>غير معدود '+latest.uncounted_rows+'</span></div><div class="tablewrap"><table><thead><tr><th>كود الصنف</th><th>الصنف</th><th>الموقع</th><th>الوحدة</th><th>المتوقع</th><th>المعدود</th><th>الفرق</th><th>النتيجة</th></tr></thead><tbody>'+(lines||[]).map(x=>'<tr><td>'+esc(x.product_sku)+'</td><td>'+esc(x.product_name)+'</td><td>'+esc(x.location_path)+'</td><td>'+esc(x.unit)+'</td><td>'+x.expected_quantity+'</td><td>'+x.counted_quantity+'</td><td>'+x.variance_quantity+'</td><td>'+esc(resultStatusLabel(x.result_status))+'</td></tr>').join('')+'</tbody></table></div>';
003834 |  }
```

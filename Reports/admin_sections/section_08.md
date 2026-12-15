# Section 8: Product Import Validation, Commit and History

**Line Range:** Lines 2101 to 2400 (Total: 300 lines)
**Purpose:** Implements product-import preview, validation, chunked persistence, resume behavior, and import-history handling.
**Contents:**
- Product import preview and source-row normalization.
- Chunked import commit, resume-from-history, and import orchestration functions: `commitImportBatchInChunks`, `resumeImportBatchFromHistory`, and `commitProductImport`.
- Product import history and detail rendering.

---

## Verbatim Code

```text
2101 |  const unitClass=CF_UNIT_CLASSES.some(x=>x.value===rawClass)?rawClass:inferProductUnitClass(baseUnit),decimalPrecision=rawPrecision===''?defaultProductUnitPrecision(unitClass):Number(rawPrecision);
2102 |  if(!['count','mass','volume'].includes(unitClass))throw new Error('طريقة العد يجب أن تكون عدد أو وزن أو حجم.');
2103 |  let barcode=value('barcode')||'',sku=value('sku')||'',itemKind=value('item_kind').toUpperCase(),requestedType=value('barcode_type')||'AUTO';
2104 |  const deterministic='CFI-'+String(state.productImportChecksum||'IMPORT').replace(/[^A-F0-9]/gi,'').slice(-12).toUpperCase().padStart(12,'0')+'-'+String(rowNumber).padStart(7,'0');
2105 |  if(!barcode){if(unitClass!=='mass')throw new Error('الباركود مطلوب؛ التوليد التلقائي متاح للأصناف الوزنية فقط.');barcode=deterministic;if(!itemKind)itemKind='WEIGHED';requestedType='INTERNAL';}
2106 |  else{requestedType=cfResolveBarcodeType(barcode,requestedType);if(!itemKind)itemKind=unitClass==='mass'?'WEIGHED':'BARCODED';}
2107 |  if(itemKind==='BARCODED'&&requestedType==='INTERNAL')throw new Error('الصنف المحدد كصنف بباركود يحتاج باركوداً خارجياً صالحاً.');
2108 |  if(!sku)sku=deterministic;
2109 |  units=withProductUnitMeta(units,unitClass,decimalPrecision,{item_kind:itemKind,barcode_type:requestedType});
2110 |  return {_row_number:rowNumber,_source_row:row,sku,barcode,name:value('name')||null,category:value('category')||null,base_unit:baseUnit,units,expected_qty:value('expected_qty'),location_code:value('location_code'),image_url:value('image_url')||null,purchase_unit_cost:value('purchase_unit_cost')||null,currency_code:value('currency_code').toUpperCase()||null,purchase_unit:value('purchase_unit')||null,unit_factor_to_base:value('unit_factor_to_base')||null,cost_source_type:value('cost_source_type')||null,cost_source_reference:value('cost_source_reference')||null,cost_source_date:value('cost_source_date')||null};
2111 | }
2112 | function renderProductImportPreview(){
2113 |  const headers=Object.keys(state.productImportRows[0]||{}),rows=state.productImportRows.slice(0,8);
2114 |  const sample=rows.length?'<div class="tablewrap"><table><thead><tr>'+headers.slice(0,8).map(h=>'<th>'+esc(h)+'</th>').join('')+'</tr></thead><tbody>'+rows.map(r=>'<tr>'+headers.slice(0,8).map(h=>'<td>'+esc(String(r[h]??'').slice(0,80))+'</td>').join('')+'</tr>').join('')+'</tbody></table></div>':'';
2115 |  $('productImportPreview').innerHTML='<b>معاينة الملف: '+state.productImportRowCount.toLocaleString('en-US')+' صف بيانات</b><span class="sub"> أول ورقة في الملف · عينة من '+rows.length+' صفوف · '+headers.length+' عمود</span>'+sample;
2116 |  $('productImportCommitBtn').disabled=!state.productImportRows.length||!state.productImportMapping.name||!state.productImportMapping.base_unit;
2117 | }
2118 | async function previewProductImport(){
2119 |  const file=$('productImportFile').files[0];if(!file)return notify('اختر ملف Excel أو CSV أولاً.',true);
2120 |  if(!state.project)return notify('اختر تكليفاً أولاً.',true);
2121 |  const projectId=state.project.id;
2122 |  $('productImportPreviewBtn').disabled=true;$('productImportCommitBtn').disabled=true;$('projectPicker').disabled=true;$('productImportFile').disabled=true;$('productImportSession').disabled=true;$('productImportResetBtn').disabled=true;$('productImportResult').textContent='جار قراءة الملف تدريجياً ومعاينة أول الصفوف…';
2123 |  try{
2124 |   const parsed=await parseProductImportFile(file);
2125 |   if(!parsed.count)throw new Error('لا توجد صفوف بيانات قابلة للقراءة.');
2126 |   if(parsed.count>CF_MAX_ITEM_ROWS)throw new Error('ملف الأصناف كبير جداً لمعالجته دفعة واحدة. قسّمه إلى ملفات أصغر ثم أعد المحاولة.');
2127 |   state.productImportRows=parsed.rows||parsed.sample||[];state.productImportRowCount=parsed.count;state.productImportHeaders=parsed.headers||Object.keys(state.productImportRows[0]||{});state.productImportFileName=file.name;
2128 |   const ext=(file.name.split('.').pop()||'').toLowerCase();state.productImportSourceFormat=ext==='xls'||ext==='xlsx'?'xlsx':'csv';
2129 |   await renderProductImportMapping();renderProductImportPreview();
2130 |   $('productImportResult').textContent=parsed.streaming?(state.productImportSourceFormat==='xlsx'?'تمت قراءة XLSX على مستوى سجلات XML مع التحقق من CRC دون تحميل ورقة العمل كاملة.':'تمت معاينة CSV باستخدام step دون الاحتفاظ بجميع الصفوف؛ سيُعاد قراءته أثناء الاعتماد على دفعات.'):'تمت قراءة ملف XLS القديم ضمن حد ذاكرة صارم؛ يوصى بتحويل الملفات الكبيرة إلى XLSX.';
2131 |   if(parsed.parseErrors)$('productImportResult').textContent+=' · أخطاء تحليل CSV المتجاوزة: '+parsed.parseErrors;
2132 |  }catch(err){state.productImportRows=[];state.productImportRowCount=0;$('productImportPreview').textContent='';$('productImportCommitBtn').disabled=true;fail('تعذر معاينة ملف الأصناف',err);}
2133 |  finally{$('productImportPreviewBtn').disabled=false;$('projectPicker').disabled=false;$('productImportFile').disabled=false;$('productImportSession').disabled=false;$('productImportResetBtn').disabled=false;}
2134 | }
2135 | async function commitImportBatchInChunks(batchId,onProgress){
2136 |  let result=null,attempt=0;
2137 |  while(attempt++<10000){
2138 |   const {data,error}=await db.rpc('count_commit_import_batch',{p_batch_id:batchId});
2139 |   if(error){console.warn('CountFlow import commit chunk failed',error);throw new Error('تعذر اعتماد جزء من الاستيراد حالياً. بقيت الدفعة محفوظة ويمكن استئنافها بعد التحقق من الاتصال.');}
2140 |   result=data||{};
2141 |   if(result.status==='committed')return result;
2142 |   if(result.status!=='committing'){console.warn('Unexpected CountFlow import commit status',result.status);throw new Error('تعذر استكمال اعتماد الاستيراد. أعد المحاولة أو راجع سجل الاستيراد.');}
2143 |   if(!Number.isInteger(Number(result.remaining_rows))||Number(result.remaining_rows)<1)throw new Error('استجابة اعتماد الدفعة لا تتضمن عدد الصفوف المتبقية بصورة صحيحة.');
2144 |   if(typeof onProgress==='function')onProgress(result);
2145 |  }
2146 |  throw new Error('تجاوز اعتماد الدفعة الحد الأقصى لعدد الأجزاء. بقيت الدفعة محفوظة ويمكن استئنافها.');
2147 | }
2148 | async function resumeImportBatchFromHistory(batchId,scope,button){
2149 |  if(!batchId||!['product','operation'].includes(scope))return;
2150 |  const original=button?.textContent||'استكمال الاعتماد';
2151 |  if(button){button.disabled=true;button.textContent='جار استكمال الاعتماد…';}
2152 |  try{
2153 |   const committed=await commitImportBatchInChunks(batchId,progress=>{
2154 |    if(button)button.textContent='متبقٍ '+Number(progress.remaining_rows||0).toLocaleString('ar-EG')+' صف';
2155 |   });
2156 |   if(committed?.status!=='committed')throw new Error('لم تكتمل دفعة الاستيراد بعد. يمكنك استئنافها من السجل.');
2157 |   notify('اكتمل استكمال دفعة الاستيراد · مقبول '+Number(committed.accepted_rows||0)+' · مرفوض '+Number(committed.rejected_rows||0));
2158 |   try{
2159 |    if(scope==='product'){
2160 |     await loadProjectData();
2161 |    }else{
2162 |     await loadOperationImportHistory();
2163 |     await loadProjectData();
2164 |     await loadOperationMetrics();
2165 |    }
2166 |   }catch(refreshError){
2167 |    fail('اكتمل اعتماد الدفعة لكن تعذر تحديث العرض',refreshError);
2168 |    if(scope==='product')await loadProductImportHistory();
2169 |    else await loadOperationImportHistory();
2170 |   }
2171 |  }catch(error){
2172 |   fail('تعذر استكمال دفعة الاستيراد',error);
2173 |   if(scope==='product')await loadProductImportHistory();
2174 |   else await loadOperationImportHistory();
2175 |  }finally{
2176 |   if(button&&button.isConnected){button.disabled=false;button.textContent=original;}
2177 |  }
2178 | }
2179 | async function commitProductImport(){
2180 |  if(!state.project||!state.productImportRowCount)return notify('عاين الملف واختر تكليفاً قبل الاعتماد.',true);
2181 |  if(!state.productImportMapping.name)return notify('اربط عمود اسم الصنف.',true);
2182 |  if(!state.productImportMapping.base_unit)return notify('اربط عمود الوحدة الأساسية.',true);
2183 |  const projectId=state.project.id,sessionId=$('productImportSession').value||null,session=sessionId?state.sessions.find(s=>s.id===sessionId):null;
2184 |  if(sessionId&&!session)return notify('جلسة الربط لم تعد ضمن قائمة الجلسات المتاحة. حدّث البيانات.',true);
2185 |  if(session&&!['planned','active','paused','review'].includes(session.status))return notify('لا يمكن ربط الاستيراد بهذه الجلسة بسبب حالتها الحالية.',true);
2186 |  const file=$('productImportFile').files[0];if(!file)return notify('أعد اختيار ملف الاستيراد.',true);
2187 |  const btn=$('productImportCommitBtn');btn.disabled=true;const oldText=btn.textContent;btn.textContent='جار تجهيز الدفعة…';$('projectPicker').disabled=true;$('productImportFile').disabled=true;$('productImportSession').disabled=true;$('productImportPreviewBtn').disabled=true;$('productImportResetBtn').disabled=true;
2188 |  try{
2189 |   const checksum=await hashFileInChunks(file);state.productImportChecksum=checksum;
2190 |   const {data:batchId,error:createError}=await db.rpc('count_create_import_batch',{p_project_id:projectId,p_session_id:sessionId,p_source_name:file.name,p_source_format:state.productImportSourceFormat,p_source_checksum:checksum});
2191 |   if(createError)throw createError;
2192 |   const {error:mappingError}=await db.from('count_import_batches').update({mapping_id:state.productImportMappingId,metadata:{column_mapping:state.productImportMapping,headers:state.productImportHeaders,import_surface:'countflow-admin',checksum_algorithm:'sha256-chain-v1'}}).eq('id',batchId).eq('project_id',projectId);
2193 |   if(mappingError)throw mappingError;
2194 |   let stagedAccepted=0,stagedRejected=0,processed=0,parseErrors=0;
2195 |   const stage=async(chunk,offset)=>{
2196 |    if(!chunk.length)return;
2197 |    const {data:staged,error}=await db.rpc('count_stage_import_rows',{p_batch_id:batchId,p_rows:chunk,p_row_offset:offset});
2198 |    if(error){console.warn('CountFlow product import staging failed',error);throw new Error('تعذر فحص بيانات الملف بدءاً من الصف '+(offset+2)+'. راجع هذا الصف ثم أعد المحاولة.');}
2199 |    stagedAccepted+=Number(staged?.accepted_rows||0);stagedRejected+=Number(staged?.rejected_rows||0);processed+=chunk.length;
2200 |    $('productImportResult').textContent='فحص الأصناف · '+processed.toLocaleString('en-US')+' / '+state.productImportRowCount.toLocaleString('en-US')+' صف · مقبول '+stagedAccepted+' · مرفوض '+stagedRejected;
2201 |   };
2202 |   if(state.productImportSourceFormat==='csv'){
2203 |    await new Promise((resolve,reject)=>{
2204 |     let pending=[],rowIndex=0,sourceRowNumber=2,chain=Promise.resolve(),settled=false;
2205 |     const failParse=err=>{if(settled)return;settled=true;reject(err);};
2206 |     Papa.parse(file,{header:true,skipEmptyLines:false,dynamicTyping:false,transformHeader:x=>String(x||'').trim(),
2207 |      step:(r,parser)=>{
2208 |       const currentSourceRow=sourceRowNumber++;
2209 |       if(r.errors?.length){parseErrors+=r.errors.length;return;}
2210 |       const row=r.data||{};if(!Object.keys(row).some(k=>String(row[k]??'').trim()!==''))return;
2211 |       pending.push(normalizeProductImportRow(row,rowIndex,currentSourceRow));rowIndex++;
2212 |       if(pending.length>=1000){
2213 |        parser.pause();const chunk=pending;pending=[];
2214 |        chain=chain.then(()=>stage(chunk,rowIndex-chunk.length)).then(()=>parser.resume()).catch(err=>{parser.abort();failParse(err);});
2215 |       }
2216 |      },
2217 |      complete:async()=>{
2218 |       if(settled)return;
2219 |       try{await chain;await stage(pending,rowIndex-pending.length);if(!rowIndex)throw new Error('لم يتم العثور على صفوف بيانات صالحة.');settled=true;resolve();}
2220 |       catch(err){failParse(err);}
2221 |      },error:failParse});
2222 |    });
2223 |   }else if(state.productImportSourceFormat==='xlsx'){
2224 |    let pending=[],rowIndex=0;
2225 |    const parsed=await streamXlsxProductRows(file,async row=>{
2226 |     pending.push(normalizeProductImportRow(row,rowIndex));rowIndex++;
2227 |     if(pending.length>=1000){const chunk=pending;pending=[];await stage(chunk,rowIndex-chunk.length);}
2228 |    });
2229 |    if(parsed.count!==state.productImportRowCount)throw new Error('تغير عدد صفوف ملف XLSX بعد المعاينة. أعد المعاينة قبل الاعتماد.');
2230 |    await stage(pending,rowIndex-pending.length);
2231 |   }else{
2232 |    const rows=state.productImportRows||[];
2233 |    for(let i=0;i<rows.length;i+=1000)await stage(rows.slice(i,i+1000).map((r,j)=>normalizeProductImportRow(r,i+j)),i);
2234 |   }
2235 |   const committed=await commitImportBatchInChunks(batchId,progress=>{$('productImportResult').textContent='اعتماد الدفعة · مقبول '+Number(progress.accepted_rows||0)+' · مرفوض '+Number(progress.rejected_rows||0)+' · متبقٍ '+Number(progress.remaining_rows||0);});
2236 |   const successMessage='اكتمل الاستيراد · صفوف معالجة '+processed+' · مقبول '+Number(committed?.accepted_rows??stagedAccepted)+' · مرفوض '+Number(committed?.rejected_rows??stagedRejected)+' · أرصدة مرجعية '+Number(committed?.expected_balance_rows||0)+' · تم حفظ النتيجة في السجل'+(parseErrors?' · صفوف متجاوزة بسبب تنسيق غير صحيح '+parseErrors:'');
2237 |   notify('اكتمل استيراد الأصناف من خلال مسار CountFlow الآمن.');
2238 |   resetProductImport();$('productImportResult').textContent=successMessage;
2239 |   try{if(state.project?.id===projectId)await loadProjectData();}catch(reloadError){fail('تم اعتماد الاستيراد لكن تعذر تحديث عرض الكتالوج',reloadError);await loadProductImportHistory();}
2240 |  }catch(err){
2241 |   $('productImportResult').textContent='لم يكتمل اعتماد الدفعة. بقي سجلها متاحاً للمراجعة؛ لم يتم تجاوز فحص الخادم. '+friendlyErrorMessage(err);
2242 |   fail('فشل استيراد الأصناف',err);await loadProductImportHistory();
2243 |  }finally{btn.disabled=!state.productImportRowCount;btn.textContent=oldText;$('projectPicker').disabled=false;$('productImportFile').disabled=false;$('productImportSession').disabled=false;$('productImportPreviewBtn').disabled=false;$('productImportResetBtn').disabled=false;}
2244 | }
2245 | async function loadProductImportHistory(){
2246 |  $('productImportDetails').innerHTML='';
2247 |  if(!state.project){$('productImportHistory').innerHTML='<div class="empty">اختر تكليفاً لعرض سجل الاستيراد.</div>';return;}
2248 |  const {data,error}=await db.from('count_import_batches').select('id,source_name,source_format,row_count,accepted_count,rejected_count,status,error_report,created_at,session_id,metadata').eq('project_id',state.project.id).order('created_at',{ascending:false}).limit(20);
2249 |  if(error){$('productImportHistory').textContent='تعذر تحميل سجل الاستيراد. حاول تحديث الصفحة.';return;}
2250 |  $('productImportHistory').innerHTML='<b>سجل دفعات الاستيراد لهذا التكليف</b>'+(data||[]).map(b=>{
2251 |   const canResume=b.status==='committing'&&b.metadata?.import_surface==='countflow-admin';
2252 |   return '<div class="row" style="padding:8px 0;border-bottom:1px solid var(--line)"><div style="flex:1;min-width:180px"><b>'+esc(b.source_name)+'</b><span class="sub">'+date(b.created_at)+' · '+esc(exportFormatLabel(b.source_format))+' · '+esc(statusName(b.status))+' · إجمالي '+Number(b.row_count||0)+' · مقبول '+Number(b.accepted_count||0)+' · مرفوض '+Number(b.rejected_count||0)+' · أرصدة مرجعية '+Number(b.error_report?.expected_balance_rows||0)+' · تحذيرات '+Number(b.error_report?.warning_count||0)+'</span></div><div class="actions">'+(canResume?'<button type="button" class="primary" data-resume-product-import="'+b.id+'">استكمال الاعتماد</button>':'')+'<button type="button" class="soft" data-product-import-detail="'+b.id+'">تفاصيل النتائج</button></div></div>';
2253 |  }).join('')||'<p class="hint">لا توجد دفعات استيراد سابقة لهذا التكليف.</p>';
2254 |  $('productImportHistory').querySelectorAll('[data-product-import-detail]').forEach(b=>b.onclick=()=>showProductImportDetails(b.dataset.productImportDetail));
2255 |  $('productImportHistory').querySelectorAll('[data-resume-product-import]').forEach(b=>b.onclick=()=>resumeImportBatchFromHistory(b.dataset.resumeProductImport,'product',b));
2256 | }
2257 | function importIssueLabel(code,kind='error'){
2258 |  const errors={
2259 |   INVALID_ROW_SHAPE:'تنسيق الصف غير مفهوم',
2260 |   MISSING_PRODUCT_IDENTIFIER:'أدخل كود الصنف أو الباركود',
2261 |   SKU_TOO_LONG:'كود الصنف أطول من الحد المسموح',
2262 |   BARCODE_TOO_LONG:'الباركود أطول من الحد المسموح',
2263 |   PRODUCT_NAME_TOO_LONG:'اسم الصنف أطول من الحد المسموح',
2264 |   MISSING_BASE_UNIT:'وحدة القياس الأساسية مطلوبة',
2265 |   BASE_UNIT_TOO_LONG:'اسم الوحدة الأساسية طويل',
2266 |   CATEGORY_TOO_LONG:'اسم التصنيف أطول من الحد المسموح',
2267 |   INVALID_IMAGE_REFERENCE:'رابط أو مرجع صورة الصنف غير صالح',
2268 |   INVALID_EXPECTED_QUANTITY:'الرصيد المرجعي ليس رقماً صالحاً',
2269 |   NEGATIVE_EXPECTED_QUANTITY:'الرصيد المرجعي لا يقبل قيمة سالبة',
2270 |   SESSION_REQUIRED_FOR_EXPECTED_QTY:'اختر عملية جرد عند استيراد أرصدة مرجعية',
2271 |   LOCATION_REQUIRED_FOR_EXPECTED_QUANTITY:'حدد موقع الرصيد المرجعي',
2272 |   UNKNOWN_LOCATION_CODE:'كود الموقع غير موجود في هذا التكليف',
2273 |   AMBIGUOUS_LOCATION_CODE:'كود الموقع يشير إلى أكثر من موقع',
2274 |   DUPLICATE_PRODUCT_IDENTIFIER_AT_SAME_LOCATION:'الصنف مكرر للموقع نفسه داخل الملف',
2275 |   PRODUCT_IDENTITY_MATCHES_MULTIPLE_PRODUCTS:'الكود أو الباركود يطابق أكثر من صنف'
2276 |  };
2277 |  const warnings={
2278 |   INVALID_PURCHASE_UNIT_COST:'سعر وحدة الشراء غير صالح',
2279 |   INVALID_CURRENCY_CODE:'رمز العملة غير صالح',
2280 |   INVALID_UNIT_FACTOR:'معامل تحويل وحدة الشراء غير صالح',
2281 |   INVALID_COST_SOURCE_DATE:'تاريخ مصدر التكلفة غير صالح',
2282 |   COST_DATA_INCOMPLETE:'بيانات تكلفة الشراء غير مكتملة',
2283 |   COST_REQUIRES_OPERATION_SCOPE:'بيانات التكلفة تتطلب ربط الملف بعملية جرد'
2284 |  };
2285 |  const labels=kind==='warning'?warnings:errors;
2286 |  return labels[String(code||'').toUpperCase()]||'تحتاج بيانات هذا الصف إلى مراجعة';
2287 | }
2288 | function importIssueRowsHtml(rows,key,kind){
2289 |  return rows.map(r=>'<tr><td>'+Number(r.row_number||0)+'</td><td>'+esc(r.sku||'')+'</td><td>'+esc(r.barcode||'')+'</td><td>'+esc(r.product_name||'')+'</td><td>'+esc((r[key]||[]).map(code=>importIssueLabel(code,kind)).join('، '))+'</td></tr>').join('');
2290 | }
2291 | async function loadMoreProductImportDetails(kind){
2292 |  if(!importDetailBatchId||!['errors','warnings'].includes(kind))return;
2293 |  const target=$(importDetailTargetId);if(!target)return;
2294 |  const offset=importDetailOffsets[kind],key=kind==='errors'?'error_codes':'warning_codes';
2295 |  let query=db.from('count_import_rows').select('row_number,sku,barcode,product_name,'+key,{count:'exact'})
2296 |   .eq('batch_id',importDetailBatchId).order('row_number').range(offset,offset+IMPORT_DETAIL_PAGE_SIZE-1);
2297 |  query=kind==='errors'?query.eq('row_status','rejected'):query.not('warning_codes','eq','{}');
2298 |  const {data,error,count}=await query;
2299 |  if(error){console.warn('Import detail page load failed',error);notify('تعذر تحميل بقية النتائج. حاول مرة أخرى.',true);return;}
2300 |  const rows=data||[];
2301 |  const body=$(importDetailTargetId+'-'+kind);
2302 |  if(body&&rows.length)body.insertAdjacentHTML('beforeend',importIssueRowsHtml(rows,key,kind));
2303 |  importDetailOffsets[kind]+=rows.length;
2304 |  const counter=$(importDetailTargetId+'-'+kind+'-count');
2305 |  if(counter)counter.textContent=importDetailOffsets[kind]+' من '+Number(importDetailTotals[kind]||count||0);
2306 |  const button=$(importDetailTargetId+'-'+kind+'-more');
2307 |  if(button)button.hidden=importDetailOffsets[kind]>=Number(importDetailTotals[kind]||count||0)||rows.length===0;
2308 | }
2309 | async function showProductImportDetails(batchId,targetId='productImportDetails'){
2310 |  importDetailBatchId=batchId;importDetailTargetId=targetId;importDetailOffsets={errors:0,warnings:0};importDetailTotals={errors:0,warnings:0};
2311 |  const [rejected,warnings]=await Promise.all([
2312 |   db.from('count_import_rows').select('row_number,sku,barcode,product_name,error_codes',{count:'exact'}).eq('batch_id',batchId).eq('row_status','rejected').order('row_number').range(0,IMPORT_DETAIL_PAGE_SIZE-1),
2313 |   db.from('count_import_rows').select('row_number,sku,barcode,product_name,warning_codes',{count:'exact'}).eq('batch_id',batchId).not('warning_codes','eq','{}').order('row_number').range(0,IMPORT_DETAIL_PAGE_SIZE-1)
2314 |  ]);
2315 |  if(rejected.error||warnings.error)return fail('تعذر قراءة تفاصيل الاستيراد',rejected.error||warnings.error);
2316 |  const errRows=rejected.data||[],warnRows=warnings.data||[];
2317 |  importDetailOffsets.errors=errRows.length;importDetailOffsets.warnings=warnRows.length;
2318 |  importDetailTotals.errors=Number(rejected.count||0);importDetailTotals.warnings=Number(warnings.count||0);
2319 |  const table=(rows,key,title,kind,total)=>'<section class="panel"><div class="headrow"><h4>'+title+'</h4><span class="hint" id="'+targetId+'-'+kind+'-count">'+rows.length+' من '+total+'</span></div><div class="tablewrap"><table><thead><tr><th>الصف</th><th>كود الصنف</th><th>باركود</th><th>اسم الصنف</th><th>النتيجة</th></tr></thead><tbody id="'+targetId+'-'+kind+'">'+(rows.length?importIssueRowsHtml(rows,key,kind):'<tr><td colspan="5">لا توجد سجلات في هذه الفئة.</td></tr>')+'</tbody></table></div><button type="button" class="soft" id="'+targetId+'-'+kind+'-more" '+(rows.length>=total?'hidden':'')+'>عرض 500 نتيجة أخرى</button></section>';
2320 |  const container=$(targetId);if(!container)return;
2321 |  const closeId=targetId+'-close';
2322 |  container.innerHTML='<div class="panel"><div class="headrow"><h3>تفاصيل نتائج الاستيراد</h3><button type="button" class="soft" id="'+closeId+'">إغلاق التفاصيل</button></div>'+table(errRows,'error_codes','الصفوف المرفوضة','errors',importDetailTotals.errors)+table(warnRows,'warning_codes','ملاحظات استكمال البيانات','warnings',importDetailTotals.warnings)+'</div>';
2323 |  $(closeId).onclick=()=>{container.innerHTML='';importDetailBatchId=null;};
2324 |  $(targetId+'-errors-more').onclick=()=>loadMoreProductImportDetails('errors');
2325 |  $(targetId+'-warnings-more').onclick=()=>loadMoreProductImportDetails('warnings');
2326 | }
2327 | function renderLocations(){
2328 |  $('locationParent').innerHTML='<option value="">بدون أب (جذر)</option>'+state.locations.map(x=>'<option value="'+x.id+'">'+esc(x.code)+' · '+esc(x.name)+'</option>').join('');if($('sessionBranch'))$('sessionBranch').innerHTML='<option value="">بدون تحديد فرع</option>'+state.locations.filter(x=>['branch','site','store','warehouse'].includes(x.location_type)&&!x.parent_id).map(x=>'<option value="'+esc(x.id)+'">'+esc(x.code)+' · '+esc(x.name)+'</option>').join('');
2329 |  if($('sessionProject'))renderOperationCreateOptions();
2330 |  $('locationTable').innerHTML=state.locations.length?'<table><thead><tr><th>الموقع</th><th>النوع</th><th>الكود</th><th>الموقع الأب</th></tr></thead><tbody>'+state.locations.map(x=>{const parent=state.locations.find(p=>p.id===x.parent_id);return '<tr><td>'+esc(x.name)+'</td><td>'+esc(locationTypeName(x.location_type))+'</td><td>'+esc(x.code)+'</td><td>'+esc(parent?.name||'جذر')+'</td></tr>';}).join('')+'</tbody></table>':'<div class="empty">لم تُعرّف مواقع بعد.</div>';
2331 | }
2332 | function canViewSessionWorkflow(projectId){
2333 |  return state.platformOwner||[
2334 |   'operation.read','operation.manage','team.read','team.manage','control.read',
2335 |   'reconciliation.read','reconciliation.approve','alerts.manage','device.manage'
2336 |  ].some(code=>hasProjectPermission(projectId,code));
2337 | }
2338 | function canManageSessionAction(projectId,action){
2339 |  if(state.platformOwner)return true;
2340 |  const code=({
2341 |   start:'operation.manage',pause:'operation.manage',resume:'operation.manage',complete:'operation.manage',reconcile:'operation.manage',
2342 |   approve:'reconciliation.approve','generate-recounts':'reconciliation.approve'
2343 |  })[action];
2344 |  return Boolean(code&&hasProjectPermission(projectId,code));
2345 | }
2346 | function renderSessions(){
2347 |  $('sessionTable').innerHTML=state.sessions.length?'<table><thead><tr><th>الجلسة</th><th>الحالة</th><th>تاريخ الإنشاء</th><th>بدء التنفيذ</th><th>الإغلاق</th><th>الإجراءات المتاحة</th></tr></thead><tbody>'+state.sessions.map(session=>{
2348 |   const canView=canViewSessionWorkflow(session.project_id),canOperate=hasProjectPermission(session.project_id,'operation.manage');
2349 |   let actions=canView?'<button type="button" class="soft" data-session-action="view" data-session-id="'+session.id+'">فتح دورة الجلسة</button>':'—';
2350 |   if(canOperate){
2351 |    if(session.status==='planned')actions='<button type="button" class="primary" data-session-action="start" data-session-id="'+session.id+'">بدء</button> '+actions;
2352 |    else if(session.status==='active')actions='<button type="button" class="soft" data-session-action="pause" data-session-id="'+session.id+'">إيقاف مؤقت</button> <button type="button" class="soft" data-session-action="reconcile" data-session-id="'+session.id+'">احتساب التسوية</button> '+actions;
2353 |    else if(session.status==='paused')actions='<button type="button" class="primary" data-session-action="resume" data-session-id="'+session.id+'">استئناف</button> <button type="button" class="soft" data-session-action="reconcile" data-session-id="'+session.id+'">احتساب التسوية</button> '+actions;
2354 |    else if(session.status==='review')actions='<button type="button" class="danger" data-session-action="complete" data-session-id="'+session.id+'">إغلاق الجلسة</button> '+actions;
2355 |   }
2356 |   return '<tr><td>'+esc(session.name)+'</td><td>'+statusPill(session.status)+'</td><td>'+date(session.created_at)+'</td><td>'+date(session.started_at)+'</td><td>'+date(session.closed_at)+'</td><td><div class="actions">'+actions+'</div></td></tr>';
2357 |  }).join('')+'</tbody></table>':'<div class="empty">لا توجد جلسات جرد.</div>';
2358 |  $('sessionTable').querySelectorAll('[data-session-action]').forEach(button=>button.onclick=()=>runSessionAction(button.dataset.sessionId,button.dataset.sessionAction).catch(error=>fail('تعذر تنفيذ دورة الجلسة',error)));
2359 |  if(state.workflowSessionId&&state.sessions.some(session=>session.id===state.workflowSessionId))renderSessionWorkflow();
2360 | }
2361 | async function loadSessionWorkflow(sessionId){
2362 |  const session=state.sessions.find(item=>item.id===sessionId);
2363 |  if(!session)return notify('جلسة الجرد لم تعد ضمن التكليف المحدد.',true);
2364 |  if(!canViewSessionWorkflow(session.project_id))return notify('لا تملك صلاحية عرض هذه الجلسة.',true);
2365 |  const flags=projectWorkflowFlags(session.project_id);
2366 |  const canReadReconciliation=Boolean(state.platformOwner||flags.operationManage||flags.reconciliationRead||flags.reconciliationApprove||flags.controlRead);
2367 |  const canReadTasks=Boolean(state.platformOwner||flags.reconciliationRead||flags.reconciliationApprove||flags.teamManage||flags.controlRead);
2368 |  const canReadAlerts=Boolean(state.platformOwner||flags.alertsManage||flags.controlRead);
2369 |  const canReadDevices=Boolean(state.platformOwner||flags.deviceManage||flags.teamRead||flags.teamManage||flags.controlRead);
2370 |  state.workflowSessionId=sessionId;
2371 |  $('sessionWorkflowPanel').classList.remove('hidden');
2372 |  $('sessionWorkflowContent').innerHTML='<div class="empty">جار تحميل بيانات دورة الجلسة وفق صلاحيات الحساب…</div>';
2373 |  const noRows={data:[],error:null},noRun={data:null,error:null};
2374 |  const [run,tasks,alerts,presence,devices]=await Promise.all([
2375 |   canReadReconciliation?db.from('count_reconciliation_runs').select('id,project_id,session_id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted,created_at,computed_at,approved_at,entry_count_snapshot').eq('session_id',sessionId).order('run_number',{ascending:false}).limit(1).maybeSingle():Promise.resolve(noRun),
2376 |   canReadTasks?db.from('count_recount_tasks').select('id,product_id,location_id,assigned_member_id,status,reason,first_count_quantity,second_count_quantity,variance_percent,created_at,assigned_at,started_at,completed_at,reviewed_at,notes').eq('session_id',sessionId).order('created_at',{ascending:false}).limit(500):Promise.resolve(noRows),
2377 |   canReadAlerts?db.from('count_alerts').select('id,alert_type,severity,status,title,details,created_at,acknowledged_at,resolved_at').eq('session_id',sessionId).order('created_at',{ascending:false}).limit(500):Promise.resolve(noRows),
2378 |   canReadDevices?db.from('count_presence').select('member_id,device_id,presence_state,last_seen_at,pending_queue_count,pending_queue_digest,queue_reported_at,acknowledged_lifecycle_version,queue_resolution,queue_resolution_reason,queue_resolved_at').eq('session_id',sessionId).order('last_seen_at',{ascending:false}).limit(500):Promise.resolve(noRows),
2379 |   canReadDevices?db.from('count_devices').select('member_id,device_id,device_label,platform,app_version,status,last_seen_at,revoked_at').eq('project_id',session.project_id).limit(1000):Promise.resolve(noRows)
2380 |  ]);
2381 |  for(const [label,result] of [['آخر تسوية',run],['مهام إعادة العد',tasks],['التنبيهات',alerts],['حضور الأجهزة',presence],['سجل الأجهزة',devices]])if(result.error)throw new Error(label+': '+result.error.message);
2382 |  state.workflowData={
2383 |   session,run:run.data||null,tasks:tasks.data||[],alerts:alerts.data||[],presence:presence.data||[],devices:devices.data||[],
2384 |   permissions:{canReadReconciliation,canReadTasks,canReadAlerts,canReadDevices}
2385 |  };
2386 |  renderSessionWorkflow();
2387 | }
2388 | function alertDetailsSummary(alert){
2389 |  const d=alert?.details&&typeof alert.details==='object'?alert.details:{};
2390 |  const parts=[];
2391 |  const product=d.product_name||d.item_name;
2392 |  const location=d.location_name||d.location_code;
2393 |  if(product)parts.push('الصنف: '+product);
2394 |  if(location)parts.push('الموقع: '+location);
2395 |  if(d.quantity!==undefined)parts.push('الكمية: '+d.quantity);
2396 |  if(d.threshold!==undefined)parts.push('الحد: '+d.threshold);
2397 |  if(d.pending_queue_count!==undefined)parts.push('عمليات تنتظر المزامنة: '+d.pending_queue_count);
2398 |  if(d.reason)parts.push('السبب: '+d.reason);
2399 |  return parts.join(' · ')||'تفاصيل التنبيه محفوظة في سجل الأحداث.';
2400 | }
```

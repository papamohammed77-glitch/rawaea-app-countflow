# Lines 1993-2241 (Total 249)
1993:  $('clientCatalogImportProgress').textContent='جار حساب بصمة الملف وتجهيز دفعات المؤسسة…';
1994:  let pending=[],rowIndex=0,parseErrors=0,importRowsCommitted=false;const seenIdentities=new Set();
1995:  const recordError=(row,rowNumber,error)=>{
1996:   const stats=state.clientCatalogImport.stats;stats.processed++;stats.rejected++;
1997:   if(stats.errors.length<120)stats.errors.push({row_number:rowNumber,sku:String(importRowValue(row,'sku',g.mapping)||''),barcode:String(importRowValue(row,'barcode',g.mapping)||''),error:error?.message||String(error)});
1998:   updateClientCatalogImportProgress();
1999:  };
2000:  const acceptRow=(row,rowNumber)=>{
2001:   try{
2002:    const normalized=normalizeClientCatalogImportRow(row,rowIndex,rowNumber,g.checksum,g.mapping);
2003:    if(!reserveCatalogImportIdentities(normalized,seenIdentities)){
2004:     const stats=state.clientCatalogImport.stats;stats.processed++;stats.duplicates++;updateClientCatalogImportProgress();
2005:    }else pending.push(normalized);
2006:   }catch(error){recordError(row,rowNumber,error);}
2007:   rowIndex++;
2008:  };
2009:  const flush=async()=>{if(!pending.length)return;const chunk=pending;pending=[];await commitClientCatalogChunk(chunk,client?.id||null);};
2010:  try{
2011:   g.checksum=await hashFileInChunks(file);
2012:   if(g.sourceFormat==='csv'){
2013:    await new Promise((resolve,reject)=>{
2014:     let chain=Promise.resolve(),sourceRow=2,settled=false;
2015:     const failParse=error=>{if(settled)return;settled=true;reject(error);};
2016:     Papa.parse(file,{header:true,skipEmptyLines:'greedy',dynamicTyping:false,transformHeader:x=>String(x||'').trim(),
2017:      step:(result,parser)=>{
2018:       const current=sourceRow++;
2019:       if(result.errors?.length){parseErrors+=result.errors.length;recordError(result.data||{},current,new Error('تعذر تحليل صف CSV: '+result.errors.map(x=>x.message).join('، ')));return;}
2020:       const row=result.data||{};if(!Object.keys(row).some(k=>String(row[k]??'').trim()!==''))return;
2021:       acceptRow(row,current);
2022:       if(pending.length>=500){parser.pause();const chunk=pending;pending=[];chain=chain.then(()=>commitClientCatalogChunk(chunk,client?.id||null)).then(()=>parser.resume()).catch(error=>{parser.abort();failParse(error);});}
2023:      },
2024:      complete:async()=>{if(settled)return;try{await chain;await flush();if(!rowIndex&&!state.clientCatalogImport.stats.rejected)throw new Error('لم يتم العثور على صفوف بيانات قابلة للقراءة.');settled=true;resolve();}catch(error){failParse(error);}},
2025:      error:failParse
2026:     });
2027:    });
2028:   }else{
2029:    const parsed=await streamXlsxProductRows(file,async row=>{
2030:     const number=Number(row.__countflowRowNumber||rowIndex+2);acceptRow(row,number);if(pending.length>=500)await flush();
2031:    });
2032:    if(parsed.count!==g.count)throw new Error('تغير عدد صفوف XLSX بعد المعاينة؛ أعد معاينة الملف.');await flush();
2033:   }
2034:   if(rowIndex>g.count)throw new Error('عدد صفوف الاستيراد تجاوز العدد الذي تمت معاينته.');
2035:   // From this point every valid chunk has a successful server response. A catalog refresh failure is not an import failure.
2036:   importRowsCommitted=true;
2037:   const s=g.stats;
2038:   $('clientCatalogImportProgressFill').style.width='100%';
2039:   $('clientCatalogImportProgress').textContent='اكتمل الاستيراد بعد معالجة '+s.processed.toLocaleString('en-US')+' صف.';
2040:   $('clientCatalogImportSummary').innerHTML=[
2041:    ['أصناف جديدة',s.catalogInserted],['أصناف موجودة',s.catalogMatched],
2042:    ['مواءمات مؤسسة جديدة',s.clientInserted],['مواءمات محدثة',s.clientUpdated],
2043:    ['صفوف مكررة تم تجاهلها',s.duplicates],['صفوف مرفوضة',s.rejected]
2044:   ].map(([label,value])=>'<span>'+label+'<b>'+Number(value||0).toLocaleString('en-US')+'</b></span>').join('');
2045:   renderClientCatalogImportErrors();notify(client?'اكتمل استيراد وربط أصناف مؤسسة '+client.name+'.':'اكتمل استيراد الأصناف غير المرتبطة بمؤسسة.');
2046:   state.catalogPage=1;await loadCatalog();
2047:  }catch(error){
2048:   if(importRowsCommitted){
2049:    $('clientCatalogImportProgress').textContent='اكتمل حفظ بيانات الاستيراد. تعذر تحديث عرض الدليل فقط؛ اضغط «تحديث» لقراءة النتيجة المحفوظة دون إعادة الاستيراد.';
2050:    fail('اكتمل الاستيراد لكن تعذر تحديث عرض الدليل',error);
2051:   }else{
2052:    $('clientCatalogImportProgress').textContent='توقف الاستيراد عند '+Number(g.stats.processed||0).toLocaleString('en-US')+' صف. الدفعات الناجحة محفوظة، ويمكن إعادة تشغيل الملف نفسه بصورة آمنة. '+friendlyErrorMessage(error);
2053:    fail('تعذر استكمال استيراد الأصناف',error);
2054:   }
2055:  }finally{
2056:   g.busy=false;$('clientCatalogImportFile').disabled=false;controls.forEach(id=>$(id).disabled=false);
2057:   $('clientCatalogImportCommit').disabled=!g.count||!g.mapping?.name||!g.mapping?.base_unit;
2058:  }
2059: }
2060:  function resetProductImport(){
2061:   state.productImportRows=[];state.productImportRowCount=0;state.productImportHeaders=[];state.productImportMapping={};state.productImportMappingId=null;state.productImportFileName='';
2062:   $('productImportFile').value='';$('productImportMapping').classList.add('hidden');$('productImportMapping').innerHTML='';
2063:   $('productImportPreview').textContent='';$('productImportResult').textContent='';$('productImportCommitBtn').disabled=true;
2064:   $('productImportDetails').innerHTML='';
2065:  }
2066:  async function renderProductImportMapping(){
2067:   const headers=Object.keys(state.productImportRows[0]||{});if(!headers.length)throw new Error('لم يتم العثور على عناوين أعمدة في الصف الأول.');
2068:   const {data:saved,error}=await db.from('count_import_mappings').select('id,name,column_mapping,is_default').eq('project_id',state.project.id).eq('source_format',state.productImportSourceFormat).eq('is_default',true).order('created_at',{ascending:false}).limit(1).maybeSingle();
2069:   if(error)throw error;
2070:   state.productImportMappingId=saved?.id||null;state.productImportMapping={};
2071:   for(const f of productImportFields){const candidate=saved?.column_mapping?.[f.key];state.productImportMapping[f.key]=headers.includes(candidate)?candidate:guessProductImportHeader(headers,f.key);}
2072:   $('productImportMapping').classList.remove('hidden');
2073:   $('productImportMapping').innerHTML='<div class="panel" style="box-shadow:none;margin:0;padding:12px"><b>مطابقة أعمدة الملف مع بيانات CountFlow</b><p class="hint">يجب ربط SKU أو الباركود والوحدة الأساسية. لا تُنشئ عمليات الاستيراد وحدات تحويل أو تكلفة غير موجودة في الملف.</p><div class="fields">'+productImportFields.map(f=>'<div class="field"><label>'+f.label+'</label><select data-product-import-map="'+f.key+'"><option value="">— تجاهل الحقل —</option>'+headers.map(h=>'<option value="'+esc(h)+'" '+(state.productImportMapping[f.key]===h?'selected':'')+'>'+esc(h)+'</option>').join('')+'</select></div>').join('')+'</div><div class="actions"><input id="productImportMappingName" placeholder="اسم تخطيط الأعمدة" value="'+esc(saved?.name||'')+'" style="min-width:180px;padding:9px;border:1px solid var(--line);border-radius:10px"><label class="hint"><input id="productImportMappingDefault" type="checkbox" '+(saved?.is_default?'checked':'')+'> جعله التخطيط الافتراضي لهذا النوع من الملفات</label><button type="button" id="saveProductImportMapping" class="soft">حفظ تخطيط الأعمدة</button></div></div>';
2074:   $('productImportMapping').querySelectorAll('[data-product-import-map]').forEach(s=>s.onchange=()=>{state.productImportMapping[s.dataset.productImportMap]=s.value;state.productImportMappingId=null;});
2075:   $('saveProductImportMapping').onclick=saveProductImportMapping;
2076:  }
2077:  async function saveProductImportMapping(){
2078:   if(!state.project)return notify('اختر تكليفاً أولاً.',true);
2079:   const mapping=state.productImportMapping;
2080:   if(!mapping.name)return notify('اربط عمود اسم الصنف.',true);
2081:   if(!mapping.base_unit)return notify('اربط عمود الوحدة الأساسية.',true);
2082:   const name=$('productImportMappingName').value.trim()||('تخطيط '+exportFormatLabel(state.productImportSourceFormat));
2083:   const makeDefault=$('productImportMappingDefault').checked;
2084:   try{
2085:    if(makeDefault){
2086:     const {error}=await db.from('count_import_mappings').update({is_default:false}).eq('project_id',state.project.id).eq('source_format',state.productImportSourceFormat);
2087:     if(error)throw error;
2088:    }
2089:    const {data,error}=await db.from('count_import_mappings').upsert({project_id:state.project.id,name,source_format:state.productImportSourceFormat,column_mapping:mapping,is_default:makeDefault,created_by:state.user.id},{onConflict:'project_id,name'}).select('id').single();
2090:    if(error)throw error;state.productImportMappingId=data.id;notify('تم حفظ تخطيط الأعمدة وإعادة استخدامه لهذا التكليف.');
2091:   }catch(err){fail('تعذر حفظ تخطيط الأعمدة',err);}
2092:  }
2093:  function productImportValue(row,key){
2094:   const header=state.productImportMapping[key];
2095:   return header&&Object.prototype.hasOwnProperty.call(row,header)?row[header]:'';
2096:  }
2097:  function normalizeProductImportRow(row,index,sourceRowNumber=null){
2098:   const value=key=>String(productImportValue(row,key)??'').trim(),rowNumber=Number(sourceRowNumber||row.__countflowRowNumber||index+2);
2099:   let units=cfParseUnitRows(productImportValue(row,'units'));
2100:   const baseUnit=value('base_unit'),rawClass=value('unit_class'),rawPrecision=value('decimal_precision');
2101:   const unitClass=CF_UNIT_CLASSES.some(x=>x.value===rawClass)?rawClass:inferProductUnitClass(baseUnit),decimalPrecision=rawPrecision===''?defaultProductUnitPrecision(unitClass):Number(rawPrecision);
2102:   if(!['count','mass','volume'].includes(unitClass))throw new Error('طريقة العد يجب أن تكون عدد أو وزن أو حجم.');
2103:   let barcode=value('barcode')||'',sku=value('sku')||'',itemKind=value('item_kind').toUpperCase(),requestedType=value('barcode_type')||'AUTO';
2104:   const deterministic='CFI-'+String(state.productImportChecksum||'IMPORT').replace(/[^A-F0-9]/gi,'').slice(-12).toUpperCase().padStart(12,'0')+'-'+String(rowNumber).padStart(7,'0');
2105:   if(!barcode){if(unitClass!=='mass')throw new Error('الباركود مطلوب؛ التوليد التلقائي متاح للأصناف الوزنية فقط.');barcode=deterministic;if(!itemKind)itemKind='WEIGHED';requestedType='INTERNAL';}
2106:   else{requestedType=cfResolveBarcodeType(barcode,requestedType);if(!itemKind)itemKind=unitClass==='mass'?'WEIGHED':'BARCODED';}
2107:   if(itemKind==='BARCODED'&&requestedType==='INTERNAL')throw new Error('الصنف المحدد كصنف بباركود يحتاج باركوداً خارجياً صالحاً.');
2108:   if(!sku)sku=deterministic;
2109:   units=withProductUnitMeta(units,unitClass,decimalPrecision,{item_kind:itemKind,barcode_type:requestedType});
2110:   return {_row_number:rowNumber,_source_row:row,sku,barcode,name:value('name')||null,category:value('category')||null,base_unit:baseUnit,units,expected_qty:value('expected_qty'),location_code:value('location_code'),image_url:value('image_url')||null,purchase_unit_cost:value('purchase_unit_cost')||null,currency_code:value('currency_code').toUpperCase()||null,purchase_unit:value('purchase_unit')||null,unit_factor_to_base:value('unit_factor_to_base')||null,cost_source_type:value('cost_source_type')||null,cost_source_reference:value('cost_source_reference')||null,cost_source_date:value('cost_source_date')||null};
2111:  }
2112:  function renderProductImportPreview(){
2113:   const headers=Object.keys(state.productImportRows[0]||{}),rows=state.productImportRows.slice(0,8);
2114:   const sample=rows.length?'<div class="tablewrap"><table><thead><tr>'+headers.slice(0,8).map(h=>'<th>'+esc(h)+'</th>').join('')+'</tr></thead><tbody>'+rows.map(r=>'<tr>'+headers.slice(0,8).map(h=>'<td>'+esc(String(r[h]??'').slice(0,80))+'</td>').join('')+'</tr>').join('')+'</tbody></table></div>':'';
2115:   $('productImportPreview').innerHTML='<b>معاينة الملف: '+state.productImportRowCount.toLocaleString('en-US')+' صف بيانات</b><span class="sub"> أول ورقة في الملف · عينة من '+rows.length+' صفوف · '+headers.length+' عمود</span>'+sample;
2116:   $('productImportCommitBtn').disabled=!state.productImportRows.length||!state.productImportMapping.name||!state.productImportMapping.base_unit;
2117:  }
2118:  async function previewProductImport(){
2119:   const file=$('productImportFile').files[0];if(!file)return notify('اختر ملف Excel أو CSV أولاً.',true);
2120:   if(!state.project)return notify('اختر تكليفاً أولاً.',true);
2121:   const projectId=state.project.id;
2122:   $('productImportPreviewBtn').disabled=true;$('productImportCommitBtn').disabled=true;$('projectPicker').disabled=true;$('productImportFile').disabled=true;$('productImportSession').disabled=true;$('productImportResetBtn').disabled=true;$('productImportResult').textContent='جار قراءة الملف تدريجياً ومعاينة أول الصفوف…';
2123:   try{
2124:    const parsed=await parseProductImportFile(file);
2125:    if(!parsed.count)throw new Error('لا توجد صفوف بيانات قابلة للقراءة.');
2126:    if(parsed.count>CF_MAX_ITEM_ROWS)throw new Error('ملف الأصناف كبير جداً لمعالجته دفعة واحدة. قسّمه إلى ملفات أصغر ثم أعد المحاولة.');
2127:    state.productImportRows=parsed.rows||parsed.sample||[];state.productImportRowCount=parsed.count;state.productImportHeaders=parsed.headers||Object.keys(state.productImportRows[0]||{});state.productImportFileName=file.name;
2128:    const ext=(file.name.split('.').pop()||'').toLowerCase();state.productImportSourceFormat=ext==='xls'||ext==='xlsx'?'xlsx':'csv';
2129:    await renderProductImportMapping();renderProductImportPreview();
2130:    $('productImportResult').textContent=parsed.streaming?(state.productImportSourceFormat==='xlsx'?'تمت قراءة XLSX على مستوى سجلات XML مع التحقق من CRC دون تحميل ورقة العمل كاملة.':'تمت معاينة CSV باستخدام step دون الاحتفاظ بجميع الصفوف؛ سيُعاد قراءته أثناء الاعتماد على دفعات.'):'تمت قراءة ملف XLS القديم ضمن حد ذاكرة صارم؛ يوصى بتحويل الملفات الكبيرة إلى XLSX.';
2131:    if(parsed.parseErrors)$('productImportResult').textContent+=' · أخطاء تحليل CSV المتجاوزة: '+parsed.parseErrors;
2132:   }catch(err){state.productImportRows=[];state.productImportRowCount=0;$('productImportPreview').textContent='';$('productImportCommitBtn').disabled=true;fail('تعذر معاينة ملف الأصناف',err);}
2133:   finally{$('productImportPreviewBtn').disabled=false;$('projectPicker').disabled=false;$('productImportFile').disabled=false;$('productImportSession').disabled=false;$('productImportResetBtn').disabled=false;}
2134:  }
2135:  async function commitImportBatchInChunks(batchId,onProgress){
2136:   let result=null,attempt=0;
2137:   while(attempt++<10000){
2138:    const {data,error}=await db.rpc('count_commit_import_batch',{p_batch_id:batchId});
2139:    if(error){console.warn('CountFlow import commit chunk failed',error);throw new Error('تعذر اعتماد جزء من الاستيراد حالياً. بقيت الدفعة محفوظة ويمكن استئنافها بعد التحقق من الاتصال.');}
2140:    result=data||{};
2141:    if(result.status==='committed')return result;
2142:    if(result.status!=='committing'){console.warn('Unexpected CountFlow import commit status',result.status);throw new Error('تعذر استكمال اعتماد الاستيراد. أعد المحاولة أو راجع سجل الاستيراد.');}
2143:    if(!Number.isInteger(Number(result.remaining_rows))||Number(result.remaining_rows)<1)throw new Error('استجابة اعتماد الدفعة لا تتضمن عدد الصفوف المتبقية بصورة صحيحة.');
2144:    if(typeof onProgress==='function')onProgress(result);
2145:   }
2146:   throw new Error('تجاوز اعتماد الدفعة الحد الأقصى لعدد الأجزاء. بقيت الدفعة محفوظة ويمكن استئنافها.');
2147:  }
2148:  async function resumeImportBatchFromHistory(batchId,scope,button){
2149:   if(!batchId||!['product','operation'].includes(scope))return;
2150:   const original=button?.textContent||'استكمال الاعتماد';
2151:   if(button){button.disabled=true;button.textContent='جار استكمال الاعتماد…';}
2152:   try{
2153:    const committed=await commitImportBatchInChunks(batchId,progress=>{
2154:     if(button)button.textContent='متبقٍ '+Number(progress.remaining_rows||0).toLocaleString('ar-EG')+' صف';
2155:    });
2156:    if(committed?.status!=='committed')throw new Error('لم تكتمل دفعة الاستيراد بعد. يمكنك استئنافها من السجل.');
2157:    notify('اكتمل استكمال دفعة الاستيراد · مقبول '+Number(committed.accepted_rows||0)+' · مرفوض '+Number(committed.rejected_rows||0));
2158:    try{
2159:     if(scope==='product'){
2160:      await loadProjectData();
2161:     }else{
2162:      await loadOperationImportHistory();
2163:      await loadProjectData();
2164:      await loadOperationMetrics();
2165:     }
2166:    }catch(refreshError){
2167:     fail('اكتمل اعتماد الدفعة لكن تعذر تحديث العرض',refreshError);
2168:     if(scope==='product')await loadProductImportHistory();
2169:     else await loadOperationImportHistory();
2170:    }
2171:   }catch(error){
2172:    fail('تعذر استكمال دفعة الاستيراد',error);
2173:    if(scope==='product')await loadProductImportHistory();
2174:    else await loadOperationImportHistory();
2175:   }finally{
2176:    if(button&&button.isConnected){button.disabled=false;button.textContent=original;}
2177:   }
2178:  }
2179:  async function commitProductImport(){
2180:   if(!state.project||!state.productImportRowCount)return notify('عاين الملف واختر تكليفاً قبل الاعتماد.',true);
2181:   if(!state.productImportMapping.name)return notify('اربط عمود اسم الصنف.',true);
2182:   if(!state.productImportMapping.base_unit)return notify('اربط عمود الوحدة الأساسية.',true);
2183:   const projectId=state.project.id,sessionId=$('productImportSession').value||null,session=sessionId?state.sessions.find(s=>s.id===sessionId):null;
2184:   if(sessionId&&!session)return notify('جلسة الربط لم تعد ضمن قائمة الجلسات المتاحة. حدّث البيانات.',true);
2185:   if(session&&!['planned','active','paused','review'].includes(session.status))return notify('لا يمكن ربط الاستيراد بهذه الجلسة بسبب حالتها الحالية.',true);
2186:   const file=$('productImportFile').files[0];if(!file)return notify('أعد اختيار ملف الاستيراد.',true);
2187:   const btn=$('productImportCommitBtn');btn.disabled=true;const oldText=btn.textContent;btn.textContent='جار تجهيز الدفعة…';$('projectPicker').disabled=true;$('productImportFile').disabled=true;$('productImportSession').disabled=true;$('productImportPreviewBtn').disabled=true;$('productImportResetBtn').disabled=true;
2188:   try{
2189:    const checksum=await hashFileInChunks(file);state.productImportChecksum=checksum;
2190:    const {data:batchId,error:createError}=await db.rpc('count_create_import_batch',{p_project_id:projectId,p_session_id:sessionId,p_source_name:file.name,p_source_format:state.productImportSourceFormat,p_source_checksum:checksum});
2191:    if(createError)throw createError;
2192:    const {error:mappingError}=await db.from('count_import_batches').update({mapping_id:state.productImportMappingId,metadata:{column_mapping:state.productImportMapping,headers:state.productImportHeaders,import_surface:'countflow-admin',checksum_algorithm:'sha256-chain-v1'}}).eq('id',batchId).eq('project_id',projectId);
2193:    if(mappingError)throw mappingError;
2194:    let stagedAccepted=0,stagedRejected=0,processed=0,parseErrors=0;
2195:    const stage=async(chunk,offset)=>{
2196:     if(!chunk.length)return;
2197:     const {data:staged,error}=await db.rpc('count_stage_import_rows',{p_batch_id:batchId,p_rows:chunk,p_row_offset:offset});
2198:     if(error){console.warn('CountFlow product import staging failed',error);throw new Error('تعذر فحص بيانات الملف بدءاً من الصف '+(offset+2)+'. راجع هذا الصف ثم أعد المحاولة.');}
2199:     stagedAccepted+=Number(staged?.accepted_rows||0);stagedRejected+=Number(staged?.rejected_rows||0);processed+=chunk.length;
2200:     $('productImportResult').textContent='فحص الأصناف · '+processed.toLocaleString('en-US')+' / '+state.productImportRowCount.toLocaleString('en-US')+' صف · مقبول '+stagedAccepted+' · مرفوض '+stagedRejected;
2201:    };
2202:    if(state.productImportSourceFormat==='csv'){
2203:     await new Promise((resolve,reject)=>{
2204:      let pending=[],rowIndex=0,sourceRowNumber=2,chain=Promise.resolve(),settled=false;
2205:      const failParse=err=>{if(settled)return;settled=true;reject(err);};
2206:      Papa.parse(file,{header:true,skipEmptyLines:false,dynamicTyping:false,transformHeader:x=>String(x||'').trim(),
2207:       step:(r,parser)=>{
2208:        const currentSourceRow=sourceRowNumber++;
2209:        if(r.errors?.length){parseErrors+=r.errors.length;return;}
2210:        const row=r.data||{};if(!Object.keys(row).some(k=>String(row[k]??'').trim()!==''))return;
2211:        pending.push(normalizeProductImportRow(row,rowIndex,currentSourceRow));rowIndex++;
2212:        if(pending.length>=1000){
2213:         parser.pause();const chunk=pending;pending=[];
2214:         chain=chain.then(()=>stage(chunk,rowIndex-chunk.length)).then(()=>parser.resume()).catch(err=>{parser.abort();failParse(err);});
2215:        }
2216:       },
2217:       complete:async()=>{
2218:        if(settled)return;
2219:        try{await chain;await stage(pending,rowIndex-pending.length);if(!rowIndex)throw new Error('لم يتم العثور على صفوف بيانات صالحة.');settled=true;resolve();}
2220:        catch(err){failParse(err);}
2221:       },error:failParse});
2222:     });
2223:    }else if(state.productImportSourceFormat==='xlsx'){
2224:     let pending=[],rowIndex=0;
2225:     const parsed=await streamXlsxProductRows(file,async row=>{
2226:      pending.push(normalizeProductImportRow(row,rowIndex));rowIndex++;
2227:      if(pending.length>=1000){const chunk=pending;pending=[];await stage(chunk,rowIndex-chunk.length);}
2228:     });
2229:     if(parsed.count!==state.productImportRowCount)throw new Error('تغير عدد صفوف ملف XLSX بعد المعاينة. أعد المعاينة قبل الاعتماد.');
2230:     await stage(pending,rowIndex-pending.length);
2231:    }else{
2232:     const rows=state.productImportRows||[];
2233:     for(let i=0;i<rows.length;i+=1000)await stage(rows.slice(i,i+1000).map((r,j)=>normalizeProductImportRow(r,i+j)),i);
2234:    }
2235:    const committed=await commitImportBatchInChunks(batchId,progress=>{$('productImportResult').textContent='اعتماد الدفعة · مقبول '+Number(progress.accepted_rows||0)+' · مرفوض '+Number(progress.rejected_rows||0)+' · متبقٍ '+Number(progress.remaining_rows||0);});
2236:    const successMessage='اكتمل الاستيراد · صفوف معالجة '+processed+' · مقبول '+Number(committed?.accepted_rows??stagedAccepted)+' · مرفوض '+Number(committed?.rejected_rows??stagedRejected)+' · أرصدة مرجعية '+Number(committed?.expected_balance_rows||0)+' · تم حفظ النتيجة في السجل'+(parseErrors?' · صفوف متجاوزة بسبب تنسيق غير صحيح '+parseErrors:'');
2237:    notify('اكتمل استيراد الأصناف من خلال مسار CountFlow الآمن.');
2238:    resetProductImport();$('productImportResult').textContent=successMessage;
2239:    try{if(state.project?.id===projectId)await loadProjectData();}catch(reloadError){fail('تم اعتماد الاستيراد لكن تعذر تحديث عرض الكتالوج',reloadError);await loadProductImportHistory();}
2240:   }catch(err){
2241:    $('productImportResult').textContent='لم يكتمل اعتماد الدفعة. بقي سجلها متاحاً للمراجعة؛ لم يتم تجاوز فحص الخادم. '+friendlyErrorMessage(err);
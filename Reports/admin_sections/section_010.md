# Lines 2242-2490 (Total 249)
2242:    fail('فشل استيراد الأصناف',err);await loadProductImportHistory();
2243:   }finally{btn.disabled=!state.productImportRowCount;btn.textContent=oldText;$('projectPicker').disabled=false;$('productImportFile').disabled=false;$('productImportSession').disabled=false;$('productImportPreviewBtn').disabled=false;$('productImportResetBtn').disabled=false;}
2244:  }
2245:  async function loadProductImportHistory(){
2246:   $('productImportDetails').innerHTML='';
2247:   if(!state.project){$('productImportHistory').innerHTML='<div class="empty">اختر تكليفاً لعرض سجل الاستيراد.</div>';return;}
2248:   const {data,error}=await db.from('count_import_batches').select('id,source_name,source_format,row_count,accepted_count,rejected_count,status,error_report,created_at,session_id,metadata').eq('project_id',state.project.id).order('created_at',{ascending:false}).limit(20);
2249:   if(error){$('productImportHistory').textContent='تعذر تحميل سجل الاستيراد. حاول تحديث الصفحة.';return;}
2250:   $('productImportHistory').innerHTML='<b>سجل دفعات الاستيراد لهذا التكليف</b>'+(data||[]).map(b=>{
2251:    const canResume=b.status==='committing'&&b.metadata?.import_surface==='countflow-admin';
2252:    return '<div class="row" style="padding:8px 0;border-bottom:1px solid var(--line)"><div style="flex:1;min-width:180px"><b>'+esc(b.source_name)+'</b><span class="sub">'+date(b.created_at)+' · '+esc(exportFormatLabel(b.source_format))+' · '+esc(statusName(b.status))+' · إجمالي '+Number(b.row_count||0)+' · مقبول '+Number(b.accepted_count||0)+' · مرفوض '+Number(b.rejected_count||0)+' · أرصدة مرجعية '+Number(b.error_report?.expected_balance_rows||0)+' · تحذيرات '+Number(b.error_report?.warning_count||0)+'</span></div><div class="actions">'+(canResume?'<button type="button" class="primary" data-resume-product-import="'+b.id+'">استكمال الاعتماد</button>':'')+'<button type="button" class="soft" data-product-import-detail="'+b.id+'">تفاصيل النتائج</button></div></div>';
2253:   }).join('')||'<p class="hint">لا توجد دفعات استيراد سابقة لهذا التكليف.</p>';
2254:   $('productImportHistory').querySelectorAll('[data-product-import-detail]').forEach(b=>b.onclick=()=>showProductImportDetails(b.dataset.productImportDetail));
2255:   $('productImportHistory').querySelectorAll('[data-resume-product-import]').forEach(b=>b.onclick=()=>resumeImportBatchFromHistory(b.dataset.resumeProductImport,'product',b));
2256:  }
2257:  function importIssueLabel(code,kind='error'){
2258:   const errors={
2259:    INVALID_ROW_SHAPE:'تنسيق الصف غير مفهوم',
2260:    MISSING_PRODUCT_IDENTIFIER:'أدخل كود الصنف أو الباركود',
2261:    SKU_TOO_LONG:'كود الصنف أطول من الحد المسموح',
2262:    BARCODE_TOO_LONG:'الباركود أطول من الحد المسموح',
2263:    PRODUCT_NAME_TOO_LONG:'اسم الصنف أطول من الحد المسموح',
2264:    MISSING_BASE_UNIT:'وحدة القياس الأساسية مطلوبة',
2265:    BASE_UNIT_TOO_LONG:'اسم الوحدة الأساسية طويل',
2266:    CATEGORY_TOO_LONG:'اسم التصنيف أطول من الحد المسموح',
2267:    INVALID_IMAGE_REFERENCE:'رابط أو مرجع صورة الصنف غير صالح',
2268:    INVALID_EXPECTED_QUANTITY:'الرصيد المرجعي ليس رقماً صالحاً',
2269:    NEGATIVE_EXPECTED_QUANTITY:'الرصيد المرجعي لا يقبل قيمة سالبة',
2270:    SESSION_REQUIRED_FOR_EXPECTED_QTY:'اختر عملية جرد عند استيراد أرصدة مرجعية',
2271:    LOCATION_REQUIRED_FOR_EXPECTED_QUANTITY:'حدد موقع الرصيد المرجعي',
2272:    UNKNOWN_LOCATION_CODE:'كود الموقع غير موجود في هذا التكليف',
2273:    AMBIGUOUS_LOCATION_CODE:'كود الموقع يشير إلى أكثر من موقع',
2274:    DUPLICATE_PRODUCT_IDENTIFIER_AT_SAME_LOCATION:'الصنف مكرر للموقع نفسه داخل الملف',
2275:    PRODUCT_IDENTITY_MATCHES_MULTIPLE_PRODUCTS:'الكود أو الباركود يطابق أكثر من صنف'
2276:   };
2277:   const warnings={
2278:    INVALID_PURCHASE_UNIT_COST:'سعر وحدة الشراء غير صالح',
2279:    INVALID_CURRENCY_CODE:'رمز العملة غير صالح',
2280:    INVALID_UNIT_FACTOR:'معامل تحويل وحدة الشراء غير صالح',
2281:    INVALID_COST_SOURCE_DATE:'تاريخ مصدر التكلفة غير صالح',
2282:    COST_DATA_INCOMPLETE:'بيانات تكلفة الشراء غير مكتملة',
2283:    COST_REQUIRES_OPERATION_SCOPE:'بيانات التكلفة تتطلب ربط الملف بعملية جرد'
2284:   };
2285:   const labels=kind==='warning'?warnings:errors;
2286:   return labels[String(code||'').toUpperCase()]||'تحتاج بيانات هذا الصف إلى مراجعة';
2287:  }
2288:  function importIssueRowsHtml(rows,key,kind){
2289:   return rows.map(r=>'<tr><td>'+Number(r.row_number||0)+'</td><td>'+esc(r.sku||'')+'</td><td>'+esc(r.barcode||'')+'</td><td>'+esc(r.product_name||'')+'</td><td>'+esc((r[key]||[]).map(code=>importIssueLabel(code,kind)).join('، '))+'</td></tr>').join('');
2290:  }
2291:  async function loadMoreProductImportDetails(kind){
2292:   if(!importDetailBatchId||!['errors','warnings'].includes(kind))return;
2293:   const target=$(importDetailTargetId);if(!target)return;
2294:   const offset=importDetailOffsets[kind],key=kind==='errors'?'error_codes':'warning_codes';
2295:   let query=db.from('count_import_rows').select('row_number,sku,barcode,product_name,'+key,{count:'exact'})
2296:    .eq('batch_id',importDetailBatchId).order('row_number').range(offset,offset+IMPORT_DETAIL_PAGE_SIZE-1);
2297:   query=kind==='errors'?query.eq('row_status','rejected'):query.not('warning_codes','eq','{}');
2298:   const {data,error,count}=await query;
2299:   if(error){console.warn('Import detail page load failed',error);notify('تعذر تحميل بقية النتائج. حاول مرة أخرى.',true);return;}
2300:   const rows=data||[];
2301:   const body=$(importDetailTargetId+'-'+kind);
2302:   if(body&&rows.length)body.insertAdjacentHTML('beforeend',importIssueRowsHtml(rows,key,kind));
2303:   importDetailOffsets[kind]+=rows.length;
2304:   const counter=$(importDetailTargetId+'-'+kind+'-count');
2305:   if(counter)counter.textContent=importDetailOffsets[kind]+' من '+Number(importDetailTotals[kind]||count||0);
2306:   const button=$(importDetailTargetId+'-'+kind+'-more');
2307:   if(button)button.hidden=importDetailOffsets[kind]>=Number(importDetailTotals[kind]||count||0)||rows.length===0;
2308:  }
2309:  async function showProductImportDetails(batchId,targetId='productImportDetails'){
2310:   importDetailBatchId=batchId;importDetailTargetId=targetId;importDetailOffsets={errors:0,warnings:0};importDetailTotals={errors:0,warnings:0};
2311:   const [rejected,warnings]=await Promise.all([
2312:    db.from('count_import_rows').select('row_number,sku,barcode,product_name,error_codes',{count:'exact'}).eq('batch_id',batchId).eq('row_status','rejected').order('row_number').range(0,IMPORT_DETAIL_PAGE_SIZE-1),
2313:    db.from('count_import_rows').select('row_number,sku,barcode,product_name,warning_codes',{count:'exact'}).eq('batch_id',batchId).not('warning_codes','eq','{}').order('row_number').range(0,IMPORT_DETAIL_PAGE_SIZE-1)
2314:   ]);
2315:   if(rejected.error||warnings.error)return fail('تعذر قراءة تفاصيل الاستيراد',rejected.error||warnings.error);
2316:   const errRows=rejected.data||[],warnRows=warnings.data||[];
2317:   importDetailOffsets.errors=errRows.length;importDetailOffsets.warnings=warnRows.length;
2318:   importDetailTotals.errors=Number(rejected.count||0);importDetailTotals.warnings=Number(warnings.count||0);
2319:   const table=(rows,key,title,kind,total)=>'<section class="panel"><div class="headrow"><h4>'+title+'</h4><span class="hint" id="'+targetId+'-'+kind+'-count">'+rows.length+' من '+total+'</span></div><div class="tablewrap"><table><thead><tr><th>الصف</th><th>كود الصنف</th><th>باركود</th><th>اسم الصنف</th><th>النتيجة</th></tr></thead><tbody id="'+targetId+'-'+kind+'">'+(rows.length?importIssueRowsHtml(rows,key,kind):'<tr><td colspan="5">لا توجد سجلات في هذه الفئة.</td></tr>')+'</tbody></table></div><button type="button" class="soft" id="'+targetId+'-'+kind+'-more" '+(rows.length>=total?'hidden':'')+'>عرض 500 نتيجة أخرى</button></section>';
2320:   const container=$(targetId);if(!container)return;
2321:   const closeId=targetId+'-close';
2322:   container.innerHTML='<div class="panel"><div class="headrow"><h3>تفاصيل نتائج الاستيراد</h3><button type="button" class="soft" id="'+closeId+'">إغلاق التفاصيل</button></div>'+table(errRows,'error_codes','الصفوف المرفوضة','errors',importDetailTotals.errors)+table(warnRows,'warning_codes','ملاحظات استكمال البيانات','warnings',importDetailTotals.warnings)+'</div>';
2323:   $(closeId).onclick=()=>{container.innerHTML='';importDetailBatchId=null;};
2324:   $(targetId+'-errors-more').onclick=()=>loadMoreProductImportDetails('errors');
2325:   $(targetId+'-warnings-more').onclick=()=>loadMoreProductImportDetails('warnings');
2326:  }
2327:  function renderLocations(){
2328:   $('locationParent').innerHTML='<option value="">بدون أب (جذر)</option>'+state.locations.map(x=>'<option value="'+x.id+'">'+esc(x.code)+' · '+esc(x.name)+'</option>').join('');if($('sessionBranch'))$('sessionBranch').innerHTML='<option value="">بدون تحديد فرع</option>'+state.locations.filter(x=>['branch','site','store','warehouse'].includes(x.location_type)&&!x.parent_id).map(x=>'<option value="'+esc(x.id)+'">'+esc(x.code)+' · '+esc(x.name)+'</option>').join('');
2329:   if($('sessionProject'))renderOperationCreateOptions();
2330:   $('locationTable').innerHTML=state.locations.length?'<table><thead><tr><th>الموقع</th><th>النوع</th><th>الكود</th><th>الموقع الأب</th></tr></thead><tbody>'+state.locations.map(x=>{const parent=state.locations.find(p=>p.id===x.parent_id);return '<tr><td>'+esc(x.name)+'</td><td>'+esc(locationTypeName(x.location_type))+'</td><td>'+esc(x.code)+'</td><td>'+esc(parent?.name||'جذر')+'</td></tr>';}).join('')+'</tbody></table>':'<div class="empty">لم تُعرّف مواقع بعد.</div>';
2331:  }
2332:  function canViewSessionWorkflow(projectId){
2333:   return state.platformOwner||[
2334:    'operation.read','operation.manage','team.read','team.manage','control.read',
2335:    'reconciliation.read','reconciliation.approve','alerts.manage','device.manage'
2336:   ].some(code=>hasProjectPermission(projectId,code));
2337:  }
2338:  function canManageSessionAction(projectId,action){
2339:   if(state.platformOwner)return true;
2340:   const code=({
2341:    start:'operation.manage',pause:'operation.manage',resume:'operation.manage',complete:'operation.manage',reconcile:'operation.manage',
2342:    approve:'reconciliation.approve','generate-recounts':'reconciliation.approve'
2343:   })[action];
2344:   return Boolean(code&&hasProjectPermission(projectId,code));
2345:  }
2346:  function renderSessions(){
2347:   $('sessionTable').innerHTML=state.sessions.length?'<table><thead><tr><th>الجلسة</th><th>الحالة</th><th>تاريخ الإنشاء</th><th>بدء التنفيذ</th><th>الإغلاق</th><th>الإجراءات المتاحة</th></tr></thead><tbody>'+state.sessions.map(session=>{
2348:    const canView=canViewSessionWorkflow(session.project_id),canOperate=hasProjectPermission(session.project_id,'operation.manage');
2349:    let actions=canView?'<button type="button" class="soft" data-session-action="view" data-session-id="'+session.id+'">فتح دورة الجلسة</button>':'—';
2350:    if(canOperate){
2351:     if(session.status==='planned')actions='<button type="button" class="primary" data-session-action="start" data-session-id="'+session.id+'">بدء</button> '+actions;
2352:     else if(session.status==='active')actions='<button type="button" class="soft" data-session-action="pause" data-session-id="'+session.id+'">إيقاف مؤقت</button> <button type="button" class="soft" data-session-action="reconcile" data-session-id="'+session.id+'">احتساب التسوية</button> '+actions;
2353:     else if(session.status==='paused')actions='<button type="button" class="primary" data-session-action="resume" data-session-id="'+session.id+'">استئناف</button> <button type="button" class="soft" data-session-action="reconcile" data-session-id="'+session.id+'">احتساب التسوية</button> '+actions;
2354:     else if(session.status==='review')actions='<button type="button" class="danger" data-session-action="complete" data-session-id="'+session.id+'">إغلاق الجلسة</button> '+actions;
2355:    }
2356:    return '<tr><td>'+esc(session.name)+'</td><td>'+statusPill(session.status)+'</td><td>'+date(session.created_at)+'</td><td>'+date(session.started_at)+'</td><td>'+date(session.closed_at)+'</td><td><div class="actions">'+actions+'</div></td></tr>';
2357:   }).join('')+'</tbody></table>':'<div class="empty">لا توجد جلسات جرد.</div>';
2358:   $('sessionTable').querySelectorAll('[data-session-action]').forEach(button=>button.onclick=()=>runSessionAction(button.dataset.sessionId,button.dataset.sessionAction).catch(error=>fail('تعذر تنفيذ دورة الجلسة',error)));
2359:   if(state.workflowSessionId&&state.sessions.some(session=>session.id===state.workflowSessionId))renderSessionWorkflow();
2360:  }
2361:  async function loadSessionWorkflow(sessionId){
2362:   const session=state.sessions.find(item=>item.id===sessionId);
2363:   if(!session)return notify('جلسة الجرد لم تعد ضمن التكليف المحدد.',true);
2364:   if(!canViewSessionWorkflow(session.project_id))return notify('لا تملك صلاحية عرض هذه الجلسة.',true);
2365:   const flags=projectWorkflowFlags(session.project_id);
2366:   const canReadReconciliation=Boolean(state.platformOwner||flags.operationManage||flags.reconciliationRead||flags.reconciliationApprove||flags.controlRead);
2367:   const canReadTasks=Boolean(state.platformOwner||flags.reconciliationRead||flags.reconciliationApprove||flags.teamManage||flags.controlRead);
2368:   const canReadAlerts=Boolean(state.platformOwner||flags.alertsManage||flags.controlRead);
2369:   const canReadDevices=Boolean(state.platformOwner||flags.deviceManage||flags.teamRead||flags.teamManage||flags.controlRead);
2370:   state.workflowSessionId=sessionId;
2371:   $('sessionWorkflowPanel').classList.remove('hidden');
2372:   $('sessionWorkflowContent').innerHTML='<div class="empty">جار تحميل بيانات دورة الجلسة وفق صلاحيات الحساب…</div>';
2373:   const noRows={data:[],error:null},noRun={data:null,error:null};
2374:   const [run,tasks,alerts,presence,devices]=await Promise.all([
2375:    canReadReconciliation?db.from('count_reconciliation_runs').select('id,project_id,session_id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted,created_at,computed_at,approved_at,entry_count_snapshot').eq('session_id',sessionId).order('run_number',{ascending:false}).limit(1).maybeSingle():Promise.resolve(noRun),
2376:    canReadTasks?db.from('count_recount_tasks').select('id,product_id,location_id,assigned_member_id,status,reason,first_count_quantity,second_count_quantity,variance_percent,created_at,assigned_at,started_at,completed_at,reviewed_at,notes').eq('session_id',sessionId).order('created_at',{ascending:false}).limit(500):Promise.resolve(noRows),
2377:    canReadAlerts?db.from('count_alerts').select('id,alert_type,severity,status,title,details,created_at,acknowledged_at,resolved_at').eq('session_id',sessionId).order('created_at',{ascending:false}).limit(500):Promise.resolve(noRows),
2378:    canReadDevices?db.from('count_presence').select('member_id,device_id,presence_state,last_seen_at,pending_queue_count,pending_queue_digest,queue_reported_at,acknowledged_lifecycle_version,queue_resolution,queue_resolution_reason,queue_resolved_at').eq('session_id',sessionId).order('last_seen_at',{ascending:false}).limit(500):Promise.resolve(noRows),
2379:    canReadDevices?db.from('count_devices').select('member_id,device_id,device_label,platform,app_version,status,last_seen_at,revoked_at').eq('project_id',session.project_id).limit(1000):Promise.resolve(noRows)
2380:   ]);
2381:   for(const [label,result] of [['آخر تسوية',run],['مهام إعادة العد',tasks],['التنبيهات',alerts],['حضور الأجهزة',presence],['سجل الأجهزة',devices]])if(result.error)throw new Error(label+': '+result.error.message);
2382:   state.workflowData={
2383:    session,run:run.data||null,tasks:tasks.data||[],alerts:alerts.data||[],presence:presence.data||[],devices:devices.data||[],
2384:    permissions:{canReadReconciliation,canReadTasks,canReadAlerts,canReadDevices}
2385:   };
2386:   renderSessionWorkflow();
2387:  }
2388:  function alertDetailsSummary(alert){
2389:   const d=alert?.details&&typeof alert.details==='object'?alert.details:{};
2390:   const parts=[];
2391:   const product=d.product_name||d.item_name;
2392:   const location=d.location_name||d.location_code;
2393:   if(product)parts.push('الصنف: '+product);
2394:   if(location)parts.push('الموقع: '+location);
2395:   if(d.quantity!==undefined)parts.push('الكمية: '+d.quantity);
2396:   if(d.threshold!==undefined)parts.push('الحد: '+d.threshold);
2397:   if(d.pending_queue_count!==undefined)parts.push('عمليات تنتظر المزامنة: '+d.pending_queue_count);
2398:   if(d.reason)parts.push('السبب: '+d.reason);
2399:   return parts.join(' · ')||'تفاصيل التنبيه محفوظة في سجل الأحداث.';
2400:  }
2401:  function auditActionLabel(action){
2402:   const labels={
2403:    'device.queue_waived':'توثيق تجاوز مزامنة جهاز',
2404:    'session.device_queue_barrier_requested':'بدء التحقق من مزامنة الأجهزة',
2405:    'session.device_queue_barrier_cancelled':'إلغاء التحقق من مزامنة الأجهزة',
2406:    'reconciliation.approved':'اعتماد التسوية',
2407:    'export.client_balance.ready':'تجهيز ملف الرصيد النهائي',
2408:    'export.ready':'تجهيز ملف نتائج الجرد',
2409:    'alert.acknowledged':'الإقرار بالاطلاع على تنبيه',
2410:    'alert.resolved':'حل تنبيه'
2411:   };
2412:   return labels[action]||'حدث تشغيلي مسجل';
2413:  }
2414:  function auditEntityLabel(type){
2415:   const labels={count_session:'جلسة جرد',count_device_queue:'جهاز',reconciliation_run:'تسوية',count_export:'ملف تصدير',count_alert:'تنبيه',count_member:'عضو',count_product:'صنف'};
2416:   return labels[type]||'سجل';
2417:  }
2418:  function auditDetailsSummary(details){
2419:   const d=details&&typeof details==='object'?details:{},parts=[];
2420:   if(d.reason)parts.push('السبب: '+d.reason);
2421:   if(d.status)parts.push('الحالة: '+statusName(d.status));
2422:   if(d.pending_queue_count!==undefined)parts.push('عمليات معلقة: '+d.pending_queue_count);
2423:   if(d.products!==undefined)parts.push('أصناف: '+d.products);
2424:   if(d.count_events!==undefined)parts.push('عمليات عد: '+d.count_events);
2425:   if(Number(d.images_embedded)>0)parts.push('صور مضمنة: '+d.images_embedded);
2426:   if(d.images_not_embedded!==undefined)parts.push('صور لم تُضمّن: '+d.images_not_embedded);
2427:   if(d.rows!==undefined)parts.push('صفوف: '+d.rows);
2428:   if(d.accepted_rows!==undefined)parts.push('مقبول: '+d.accepted_rows);
2429:   if(d.rejected_rows!==undefined)parts.push('مرفوض: '+d.rejected_rows);
2430:   return parts.join(' · ')||'تم حفظ تفاصيل الحدث في سجل التدقيق.';
2431:  }
2432:  function devicePlatformLabel(platform){if(platform==='android')return 'هاتف Android';if(platform==='ios')return 'هاتف iPhone';if(platform)return 'جهاز كمبيوتر';return 'جهاز غير محدد';}
2433:  function workflowMemberName(id){const m=(state.members||[]).find(x=>x.id===id);return m?.display_name||'عضو غير موجود في القائمة الحالية';}
2434:  function renderSessionWorkflow(){
2435:   const workflow=state.workflowData;
2436:   if(!workflow||!state.sessions.some(item=>item.id===workflow.session.id)){$('sessionWorkflowPanel').classList.add('hidden');return;}
2437:   $('sessionWorkflowPanel').classList.remove('hidden');
2438:   const {session,run,tasks,alerts,presence,devices,permissions}=workflow;
2439:   const canManageOperation=hasProjectPermission(session.project_id,'operation.manage');
2440:   const canManageTeam=hasProjectPermission(session.project_id,'team.manage');
2441:   const canApprove=hasProjectPermission(session.project_id,'reconciliation.approve');
2442:   const canManageAlerts=hasProjectPermission(session.project_id,'alerts.manage');
2443:   const canManageDevices=hasProjectPermission(session.project_id,'device.manage');
2444:   const canReadReconciliation=permissions?.canReadReconciliation===true;
2445:   const canReadTasks=permissions?.canReadTasks===true;
2446:   const canReadAlerts=permissions?.canReadAlerts===true;
2447:   const canReadDevices=permissions?.canReadDevices===true;
2448:   const activeCounters=state.members.filter(member=>memberCanCount(member));
2449:   const openTasks=tasks.filter(task=>!['reviewed','cancelled'].includes(task.status));
2450:   const criticalAlerts=alerts.filter(alert=>alert.severity==='critical'&&['open','acknowledged'].includes(alert.status));
2451:   const deviceMap=new Map(devices.map(device=>[device.member_id+'|'+device.device_id,device]));
2452:   const runHtml=!canReadReconciliation?'<div class="empty">لا تتضمن صلاحيات هذا المستخدم عرض بيانات التسوية.</div>':run
2453:    ?'<div class="grid"><div class="stat"><small>جولة التسوية</small><b>#'+Number(run.run_number)+'</b><small>'+statusPill(run.status)+'</small></div><div class="stat"><small>مواقع دفترية</small><b>'+Number(run.expected_rows||0).toLocaleString('en-US')+'</b></div><div class="stat"><small>معدود</small><b>'+Number(run.counted_rows||0).toLocaleString('en-US')+'</b></div><div class="stat"><small>فروقات / غير معدود</small><b>'+Number(run.variance_rows||0)+' / '+Number(run.uncounted_rows||0)+'</b></div></div><p class="hint">أُنشئت '+date(run.created_at)+' · آخر احتساب '+date(run.computed_at)+' · الاعتماد '+date(run.approved_at)+'</p>'
2454:    :'<div class="empty">لم تُحتسب تسوية لهذه الجلسة بعد.</div>';
2455:   const controls=[];
2456:   if(canManageOperation){
2457:    if(session.status==='planned')controls.push('<button type="button" class="primary" data-session-action="start" data-session-id="'+session.id+'">بدء الجرد</button>');
2458:    if(session.status==='active')controls.push('<button type="button" class="soft" data-session-action="pause" data-session-id="'+session.id+'">إيقاف الجلسة مؤقتاً</button>');
2459:    else if(session.status==='paused')controls.push('<button type="button" class="soft" data-session-action="resume" data-session-id="'+session.id+'">استئناف الجلسة</button>');
2460:    if(session.status==='active'||session.status==='paused')controls.push('<button type="button" class="soft" data-session-action="reconcile" data-session-id="'+session.id+'">احتساب جولة تسوية</button>');
2461:    if(session.status==='review'&&run?.status==='approved')controls.push('<button type="button" class="danger" data-session-action="complete" data-session-id="'+session.id+'">إغلاق الجلسة نهائياً</button>');
2462:   }
2463:   if(canApprove&&run?.status==='computed'&&session.status!=='completed')controls.push('<button type="button" class="soft" data-session-action="generate-recounts" data-session-id="'+session.id+'">إنشاء مهام إعادة العد للفروقات</button>');
2464:   if(canApprove&&run?.status==='computed'&&session.status==='paused')controls.push('<button type="button" class="primary" data-session-action="approve" data-session-id="'+session.id+'">اعتماد التسوية وتجميد العد</button>');
2465:   else if(canApprove&&run?.status==='computed'&&session.status==='active')controls.push('<span class="hint">يجب إيقاف الجلسة مؤقتاً وإتمام إقرار طوابير الأجهزة قبل اعتماد التسوية.</span>');
2466:   const taskHtml=!canReadTasks?'<div class="empty">لا تتضمن صلاحيات هذا المستخدم عرض مهام إعادة العد.</div>':tasks.length?'<div class="tablewrap"><table><thead><tr><th>الصنف / الموقع</th><th>الحالة</th><th>السبب</th><th>المندوب</th><th>الأعداد</th><th>الإجراء</th></tr></thead><tbody>'+tasks.map(task=>{
2467:    const assignOptions=canManageTeam?'<select id="workflowTaskAssignee-'+task.id+'"><option value="">اختر مندوباً</option>'+activeCounters.map(member=>'<option value="'+member.id+'" '+(member.id===task.assigned_member_id?'selected':'')+'>'+esc(member.display_name)+'</option>').join('')+'</select>':'';
2468:    let action='';
2469:    if(['pending','assigned','escalated'].includes(task.status)&&canManageTeam)action=assignOptions+' <button type="button" class="soft" data-task-assign="'+task.id+'">إسناد / تغيير المندوب</button>';
2470:    else if(task.status==='completed'&&canApprove)action='<button type="button" class="soft" data-task-review="'+task.id+'" data-decision="accept">قبول</button> <button type="button" class="soft" data-task-review="'+task.id+'" data-decision="repeat">إعادة</button> <button type="button" class="danger" data-task-review="'+task.id+'" data-decision="cancel">إلغاء</button>';
2471:    else action='<span class="hint">'+((canManageTeam||canApprove)?'لا يوجد إجراء متاح لهذه الحالة':'عرض فقط')+'</span>';
2472:    const product=state.products.find(item=>item.id===task.product_id);
2473:    const location=state.locations.find(item=>item.id===task.location_id);
2474:    return '<tr><td>'+esc(product?.name||product?.sku||'صنف')+'<span class="sub">'+esc((location?.code||'')+' · '+(location?.name||'موقع غير معروف'))+'</span></td><td>'+statusPill(task.status)+'</td><td>'+esc(task.reason)+'</td><td>'+esc(workflowMemberName(task.assigned_member_id))+'</td><td>'+esc(task.first_count_quantity??'—')+' / '+esc(task.second_count_quantity??'—')+'</td><td><div class="actions">'+action+'</div></td></tr>';
2475:   }).join('')+'</tbody></table></div>':'<div class="empty">لا توجد مهام إعادة عد بعد.</div>';
2476:   const alertHtml=!canReadAlerts?'<div class="empty">لا تتضمن صلاحيات هذا المستخدم عرض التنبيهات.</div>':alerts.length?'<div class="tablewrap"><table><thead><tr><th>التنبيه</th><th>الخطورة</th><th>الحالة</th><th>التوقيت</th><th>الإجراء</th></tr></thead><tbody>'+alerts.map(alert=>{
2477:    let action='';
2478:    if(alert.status==='open'&&canManageAlerts)action='<button type="button" class="soft" data-alert-action="'+alert.id+'" data-target="acknowledged">إقرار بالاطلاع</button> ';
2479:    if(['open','acknowledged'].includes(alert.status)&&canManageAlerts)action+='<button type="button" class="danger" data-alert-action="'+alert.id+'" data-target="resolved">حل التنبيه</button>';
2480:    if(!action)action='<span class="hint">'+(canManageAlerts?'لا يوجد إجراء':'عرض فقط')+'</span>';
2481:    return '<tr><td>'+esc(alert.title)+'<span class="sub">'+esc(alertTypeLabel(alert.alert_type))+' · '+esc(alertDetailsSummary(alert))+'</span></td><td>'+statusPill(alert.severity)+'</td><td>'+statusPill(alert.status)+'</td><td>'+date(alert.created_at)+'</td><td>'+action+'</td></tr>';
2482:   }).join('')+'</tbody></table></div>':'<div class="empty">لا توجد تنبيهات مسجلة.</div>';
2483:   const deviceHtml=!canReadDevices?'<div class="empty">لا تتضمن صلاحيات هذا المستخدم عرض حالة الأجهزة.</div>':presence.length?'<div class="tablewrap"><table><thead><tr><th>المندوب / الجهاز</th><th>الحضور</th><th>عمليات لم تتم مزامنتها</th><th>حالة المزامنة</th><th>قرار المعالجة</th></tr></thead><tbody>'+presence.map(person=>{
2484:    const device=deviceMap.get(person.member_id+'|'+person.device_id)||{};
2485:    const ack=Number(person.pending_queue_count)===0&&Number(person.acknowledged_lifecycle_version)===Number(session.sync_barrier_version);
2486:    const waived=person.queue_resolution==='waived';
2487:    const stateLabel=waived?'تجاوز موثق':ack?'مؤكد وخالٍ':'ينتظر المزامنة / التأكيد';
2488:    const action=canManageDevices&&!ack&&!waived?'<button type="button" class="danger" data-device-waive="'+person.member_id+'" data-device-id="'+esc(person.device_id)+'">تجاوز موثق (قد تفقد عمليات)</button>':'';
2489:    return '<tr><td>'+esc(workflowMemberName(person.member_id))+'<span class="sub">'+esc(device.device_label||'جهاز المندوب')+' · '+esc(devicePlatformLabel(device.platform))+' · '+esc(statusName(device.status))+'</span></td><td>'+esc(statusName(person.presence_state))+'<span class="sub">'+date(person.last_seen_at)+'</span></td><td>'+Number(person.pending_queue_count||0)+' عملية<span class="sub">آخر تحديث '+date(person.queue_reported_at)+'</span></td><td>'+statusPill(stateLabel)+'</td><td>'+action+(waived?'<small class="sub">'+esc(person.queue_resolution_reason||'')+'</small>':'')+'</td></tr>';
2490:   }).join('')+'</tbody></table></div>':'<div class="empty">لا توجد أجهزة أبلغت عن حضور لهذه الجلسة. أي جهاز شارك في عمليات العد يجب أن يقر بطابوره قبل الإغلاق.</div>';
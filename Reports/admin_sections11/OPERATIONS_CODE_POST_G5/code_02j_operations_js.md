# Operation Preview render, close and Excel flow

**Source:** `countflow-admin.html` — lines 4011–4103.

```javascript
004011 |     const totalHint=opts.shelfId?'<small class="cf-preview-total-hint">إجمالي كل المواقع: '+operationPreviewFormatNumber(totalAcrossLocations)+'</small>':'';
004012 |     let item='<tr class="'+(duplicate?'cf-preview-duplicate':'')+'" data-preview-product="'+esc(row.product_id)+'"><td>'+esc(row.barcode||'—')+'</td><td><b>'+esc(row.product_name||'—')+'</b></td><td>'+image+'</td><td>'+esc(row.unit_name||'—')+'</td><td>'+operationPreviewFormatNumber(row.expected)+'</td><td>'+operationPreviewFormatNumber(row.counted_total)+totalHint+'</td><td>'+operationPreviewFormatNumber(row.variance)+'</td>';
004013 |     if(owner)item+='<td>'+operationPreviewFormatNumber(row.unit_cost)+'</td><td>'+operationPreviewFormatNumber(row.total_cost)+'</td>';
004014 |     item+='<td>'+badge+'</td><td>'+esc(row.notes||'—')+'</td></tr>';
004015 |     if(duplicate&&expandedRow){
004016 |      const detail=locations.map(location=>'<span>'+esc(location.location_name||location.location_code||'موقع')+' : <b>'+operationPreviewFormatNumber(location.quantity)+'</b></span>').join('');
004017 |      item+='<tr class="cf-preview-expanded"><td colspan="'+columns.length+'"><div class="cf-preview-location-list">'+(detail||'<span>لا توجد تفاصيل موقع متاحة.</span>')+'</div></td></tr>';
004018 |     }
004019 |     return item;
004020 |    }).join('');
004021 |    const emptyMessage=opts.search
004022 |     ?'لا توجد أصناف تطابق الباركود أو الاسم في نطاق الفلترة.'
004023 |     :opts.shelfId
004024 |      ?'لا توجد أصناف مسجلة أو معدودة في هذا الرف حتى الآن.'
004025 |      :opts.branchId
004026 |       ?'لا توجد أصناف متوقعة أو معدودة في هذا الفرع حتى الآن.'
004027 |       :'لا توجد أصناف مرتبطة بهذه العملية بعد. أضف الرصيد الدفتري أو سجّل أول عملية عدّ لظهور الأصناف هنا.';
004028 |    const emptyRow='<tr class="cf-preview-empty"><td colspan="'+columns.length+'">'+emptyMessage+'</td></tr>';
004029 |    table.innerHTML='<table class="cf-operation-preview-table" aria-label="سجل العد والفروقات">'+head+'<tbody>'+(body||emptyRow)+'</tbody></table>';
004030 |    table.scrollTop=scrollTop;
004031 |    table.querySelectorAll('[data-preview-sort]').forEach(button=>button.onclick=()=>{
004032 |     const key=button.dataset.previewSort;
004033 |     if(state.operationPreviewSort===key)state.operationPreviewSortAsc=!state.operationPreviewSortAsc;
004034 |     else{state.operationPreviewSort=key;state.operationPreviewSortAsc=true;}
004035 |     loadOperationPreviewRows(true).catch(error=>fail('تعذر ترتيب سجل العد',error));
004036 |    });
004037 |    table.querySelectorAll('[data-preview-expand]').forEach(button=>button.onclick=()=>{
004038 |     const id=button.dataset.previewExpand;
004039 |     if(expanded.has(id))expanded.delete(id);else expanded.add(id);
004040 |     loadOperationPreviewRows(true).catch(error=>fail('تعذر عرض مواقع الصنف',error));
004041 |    });
004042 |    $('operationPreviewCount').textContent=rows.length+' صنف في هذه الصفحة';
004043 |    $('operationPreviewPageLabel').textContent='الصفحة '+(state.operationPreviewPage+1);
004044 |    $('operationPreviewPrev').disabled=state.operationPreviewPage===0;
004045 |    $('operationPreviewNext').disabled=rows.length<state.operationPreviewLimit;
004046 |    const finalSnapshot=['completed','cancelled'].includes(session.status);
004047 |    $('operationPreviewLive').textContent=finalSnapshot
004048 |     ?(session.status==='completed'?'لقطة نهائية ثابتة':'لقطة ثابتة · عملية ملغاة')
004049 |     :'تحديث تلقائي كل 3 ثوانٍ';
004050 |    $('operationPreviewMeta').textContent=(session.name||'عملية جرد')+' · '+operationPreviewStatusLabel(session.status)+' · '+(finalSnapshot?'بيانات نهائية':'صف واحد لكل صنف · بيانات تشغيلية حية');
004051 |    $('operationPreviewExcel').disabled=session.status!=='completed';
004052 |    $('operationPreviewCloseSession').disabled=finalSnapshot;
004053 |   }
004054 | async function openOperationPreview(sessionId){
004055 |   let session=(state.allSessions||[]).find(row=>row.id===sessionId)||(state.sessions||[]).find(row=>row.id===sessionId);
004056 |   if(!session)return notify('لم تعد العملية موجودة ضمن نطاق الحساب.',true);
004057 |   const project=(state.projects||[]).find(row=>row.id===session.project_id);if(!project)return notify('مساحة بيانات العملية غير متاحة لهذا الحساب.',true);
004058 |   if(state.project?.id!==project.id){state.project=project;if($('projectPicker'))$('projectPicker').value=project.id;await loadProjectData();}
004059 |   session=(state.allSessions||[]).find(row=>row.id===sessionId)||(state.sessions||[]).find(row=>row.id===sessionId)||session;
004060 |   state.selectedSession=session;state.operationPreviewSessionId=sessionId;state.operationPreviewPage=0;state.operationPreviewBranchId='';state.operationPreviewShelfId='';state.operationPreviewExpanded.clear();
004061 |   $('operationPreviewSearch').value='';$('operationPreviewStatus').value='all';activateTab('operation-preview');
004062 |   await loadOperationPreviewLocations();await loadOperationPreviewRows(false);startOperationPreviewPolling();
004063 |  }
004064 |  async function completeOperationPreviewSession(){
004065 |   if(!state.platformOwner)return notify('إغلاق الجلسة النهائية متاح لمالك المنصة فقط.',true);
004066 |   let session=(state.allSessions||[]).find(row=>row.id===state.operationPreviewSessionId)||state.selectedSession;if(!session)return notify('لا توجد جلسة محددة.',true);
004067 |   if(session.status==='completed'){$('operationPreviewExcelModal').classList.remove('hidden');$('operationPreviewExcelModal').setAttribute('aria-hidden','false');return;}
004068 |   if(!await confirmAction('سيتم إيقاف الجلسة أولاً، ثم احتساب التسوية واعتمادها، وبعد نجاح جميع حواجز النظام تُغلق نهائياً. لن يتم تجاوز طوابير أجهزة العد أو مهام إعادة العد أو التنبيهات الحرجة. متابعة؟',{title:'إغلاق الجلسة نهائياً',confirmText:'احتساب واعتماد ثم إغلاق'}))return;
004069 |   const sessionId=session.id;
004070 |   try{
004071 |    $('operationPreviewCloseSession').disabled=true;
004072 |    if(session.status==='active'){const paused=await db.rpc('count_transition_session',{p_session_id:sessionId,p_target_status:'paused'});if(paused.error)throw paused.error;session={...session,status:'paused'};}
004073 |    if(session.status==='paused'){
004074 |     const latestResult=await db.from('count_reconciliation_runs').select('id,run_number,status').eq('session_id',sessionId).order('run_number',{ascending:false}).limit(1).maybeSingle();
004075 |     if(latestResult.error)throw latestResult.error;let latest=latestResult.data;
004076 |     if(!latest||latest.status!=='computed'){
004077 |      if(latest?.status==='building')throw new Error('جولة التسوية السابقة لا تزال قيد المعالجة؛ لا يمكن إنشاء جولة متزامنة.');
004078 |      if(latest?.status==='approved')throw new Error('التسوية معتمدة بالفعل؛ حدّث حالة الجلسة قبل إعادة المحاولة.');
004079 |      const computed=await db.rpc('count_reconcile_session',{p_session_id:sessionId});if(computed.error)throw computed.error;latest={id:computed.data,status:'computed'};
004080 |     }
004081 |     const approved=await db.rpc('count_approve_reconciliation',{p_run_id:latest.id});if(approved.error)throw approved.error;session={...session,status:'review'};
004082 |    }else if(session.status==='review'){
004083 |     const latest=await db.from('count_reconciliation_runs').select('id,status').eq('session_id',sessionId).order('run_number',{ascending:false}).limit(1).maybeSingle();
004084 |     if(latest.error)throw latest.error;if(latest.data?.status!=='approved')throw new Error('حالة المراجعة لا تحتوي تسوية معتمدة أخيرة؛ لا يمكن تجاوز مسار الاعتماد.');
004085 |    }else throw new Error('لا يمكن إغلاق عملية لم تبدأ أو تم إلغاؤها.');
004086 |    const completed=await db.rpc('count_transition_session',{p_session_id:sessionId,p_target_status:'completed'});if(completed.error)throw completed.error;
004087 |    const finalRow={...session,status:'completed',closed_at:completed.data?.closed_at||new Date().toISOString()};
004088 |    state.selectedSession=finalRow;state.allSessions=(state.allSessions||[]).map(row=>row.id===sessionId?finalRow:row);state.sessions=(state.sessions||[]).map(row=>row.id===sessionId?finalRow:row);
004089 |    await loadGlobalOperations();state.selectedSession={...(state.allSessions||[]).find(row=>row.id===sessionId)||finalRow,status:'completed'};
004090 |    await loadOperationPreviewRows(true);stopOperationPreviewPolling();
004091 |    $('operationPreviewExcelModal').classList.remove('hidden');$('operationPreviewExcelModal').setAttribute('aria-hidden','false');notify('اكتمل اعتماد التسوية وإغلاق الجلسة. أصبح ملف Excel متاحاً.');
004092 |   }catch(error){
004093 |    fail('تعذر إغلاق الجلسة؛ بقيت حواجز النظام محفوظة',error);
004094 |    const current=(state.allSessions||[]).find(row=>row.id===sessionId);if(current)state.selectedSession=current;
004095 |    await loadGlobalOperations().catch(()=>{});await loadOperationPreviewRows(true).catch(()=>{});
004096 |   }finally{
004097 |    const current=state.allSessions?.find(row=>row.id===sessionId)||state.selectedSession;
004098 |    $('operationPreviewCloseSession').disabled=!current||['completed','cancelled'].includes(current.status);
004099 |   }
004100 |  }
004101 |  function closeOperationPreviewExcelModal(){$('operationPreviewExcelModal').classList.add('hidden');$('operationPreviewExcelModal').setAttribute('aria-hidden','true');}
004102 | 
004103 |  
```

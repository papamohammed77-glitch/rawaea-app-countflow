# code_02f_operations_js_exports_and_print_preview.md

Source: countflow-admin.html:3738-3790 (verbatim; 53 lines)

```javascript
 async function downloadOperationExport(format,scope='full'){
  const s=state.selectedSession;if(!s)return notify('اختر عملية جرد أولاً.',true);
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
 async function previewOperation(){
  const s=state.selectedSession,p=state.project;if(!s||!p)return;
  const win=window.open('','_blank');if(!win)return notify('اسمح بالنوافذ المنبثقة لمعاينة وطباعة التقرير.',true);
  win.document.write('<!doctype html><html lang="ar" dir="rtl"><meta charset="utf-8"><title>تقرير '+esc(s.name)+'</title><body style="font-family:Arial;padding:24px">جار تجهيز التقرير…</body></html>');win.document.close();
  try{
   const [k,ec,pc,assign,runs]=await Promise.all([
    db.rpc('count_session_kpis',{p_session_id:s.id}),
    db.from('count_entries').select('id',{count:'exact',head:true}).eq('session_id',s.id),
    db.from('count_products').select('id',{count:'exact',head:true}).eq('project_id',p.id).eq('is_active',true),
    db.from('count_assignments').select('member_id,status,location_id').eq('session_id',s.id),
    db.from('count_reconciliation_runs').select('id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted').eq('session_id',s.id).order('run_number',{ascending:false}).limit(1)
   ]);
   for(const x of [k,ec,pc,assign,runs])if(x.error)throw x.error;
   const latest=runs.data?.[0]||null;let lines=[];
   if(latest){const q=await db.from('count_reconciliation_lines').select('product_sku,product_name,location_path,unit,expected_quantity,counted_quantity,variance_quantity,variance_percent,result_status').eq('run_id',latest.id).order('product_sku').limit(5000);if(q.error)throw q.error;lines=q.data||[];}
   const memberIds=[...new Set((assign.data||[]).map(x=>x.member_id))],mr=memberIds.length?await db.from('count_members').select('id,display_name,username,role').in('id',memberIds):{data:[],error:null};if(mr.error)throw mr.error;
   const mm=Object.fromEntries((mr.data||[]).map(x=>[x.id,x]));
   const kpi=k.data||{},expected=Number(kpi.expected_positions||0),counted=Number(kpi.counted_positions||0),totalProducts=Number(kpi.total_products||pc.count||0),countedProducts=Number(kpi.counted_products||0),coveragePct=expected>0?counted/expected*100:(totalProducts>0?countedProducts/totalProducts*100:null);
   const css='body{font-family:Arial,sans-serif;color:#172d3d;margin:24px}table{width:100%;border-collapse:collapse;margin-top:14px}th,td{border:1px solid #ccd6dc;padding:7px;text-align:right;font-size:12px}th{background:#eef3f5}.meta{color:#52616b;margin:12px 0}.stats{display:flex;gap:10px;flex-wrap:wrap;margin:16px 0}.stats div{border:1px solid #ccd6dc;padding:12px;min-width:120px}.stats b{display:block;font-size:20px;margin-top:5px}@media print{.print-actions{display:none}body{margin:10mm}}';
   const html='<!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><title>'+esc(s.name)+'</title><style>'+css+'</style></head><body><div class="print-actions"><button onclick="window.print()">طباعة / حفظ PDF</button></div><h1>تقرير عملية الجرد</h1><h2>'+esc(p.name)+' · '+esc(s.name)+'</h2><div class="meta">رقم التكليف: '+esc(p.code)+' · الحالة: '+esc(statusName(s.status))+' · الإنشاء: '+esc(date(s.created_at))+' · البدء: '+esc(date(s.started_at))+' · الإغلاق: '+esc(date(s.closed_at))+'</div><div class="stats"><div>عمليات العد<b>'+(ec.count||0)+'</b></div><div>الأصناف<b>'+(pc.count||0)+'</b></div><div>أعضاء العملية<b>'+memberIds.length+'</b></div><div>التغطية<b>'+(coveragePct==null?'—':coveragePct.toFixed(1)+'%')+'</b></div></div><h2>الفريق</h2><table><thead><tr><th>المستخدم</th><th>اسم المستخدم</th><th>الدور</th></tr></thead><tbody>'+(mr.data||[]).map(x=>'<tr><td>'+esc(x.display_name)+'</td><td>'+esc(x.username)+'</td><td>'+esc(roleName(x.role))+'</td></tr>').join('')+'</tbody></table><h2 style="margin-top:22px">نتائج التسوية '+(latest?'رقم '+latest.run_number+' · '+esc(statusName(latest.status)):'—')+'</h2>'+(latest?'<p>متوقع '+latest.expected_rows+' · معدود '+latest.counted_rows+' · مطابق '+latest.matched_rows+' · فروقات '+latest.variance_rows+' · غير معدود '+latest.uncounted_rows+'</p>':'<p>لم يتم احتساب تسوية بعد.</p>')+(lines.length?'<table><thead><tr><th>SKU</th><th>الصنف</th><th>الموقع</th><th>الوحدة</th><th>المتوقع</th><th>المعدود</th><th>الفرق</th><th>٪</th><th>النتيجة</th></tr></thead><tbody>'+lines.map(x=>'<tr><td>'+esc(x.product_sku)+'</td><td>'+esc(x.product_name)+'</td><td>'+esc(x.location_path)+'</td><td>'+esc(x.unit)+'</td><td>'+x.expected_quantity+'</td><td>'+x.counted_quantity+'</td><td>'+x.variance_quantity+'</td><td>'+x.variance_percent+'</td><td>'+esc(x.result_status)+'</td></tr>').join('')+'</tbody></table>':'');
   win.document.open();win.document.write(html);win.document.close();
  }catch(e){console.error('Operation report preview failed',e);win.document.body.textContent='تعذر تجهيز التقرير. أعد تحميل بيانات العملية ثم حاول مرة أخرى.';fail('تعذر تجهيز التقرير',e);}
 }


  function ownerCockpitFormat(value){const n=Number(value);return Number.isFinite(n)?n.toLocaleString('ar-EG',{maximumFractionDigits:6}):'—';}
  function ownerCockpitShortId(value){const v=String(value||'');return v.length>18?v.slice(0,8)+'…'+v.slice(-6):v||'—';}
  async function ownerCockpitAssertOwner(){
   const owner=await isPlatformOwner();
   if(!owner){state.platformOwner=false;document.querySelectorAll('[data-owner-only]').forEach(el=>el.classList.add('hidden'));activateTab('overview');$('ownerCockpitSecurityState').textContent='تم رفض الوصول';$('ownerCockpitSecurityState').className='pill off';notify('تم رفض الوصول: هذه الشاشة متاحة لمالك المنصة فقط.',true);return false;}
```


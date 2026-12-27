# code_02h_operations_js_owner_global_ledger.md

Source: countflow-admin.html:3790-3920 (verbatim; 131 lines)

```javascript
   if(!owner){state.platformOwner=false;document.querySelectorAll('[data-owner-only]').forEach(el=>el.classList.add('hidden'));activateTab('overview');$('ownerCockpitSecurityState').textContent='تم رفض الوصول';$('ownerCockpitSecurityState').className='pill off';notify('تم رفض الوصول: هذه الشاشة متاحة لمالك المنصة فقط.',true);return false;}
   state.platformOwner=true;$('ownerCockpitSecurityState').textContent='تم التحقق من هوية المالك';$('ownerCockpitSecurityState').className='pill ok';return true;
  }
  function ownerCockpitPopulateFilters(){
   const project=$('ownerCockpitProjectFilter'),session=$('ownerCockpitSessionFilter'),variance=$('ownerCockpitVarianceSession'),keepProject=project.value,keepSession=session.value,keepVariance=variance.value;
   project.innerHTML='<option value="">كل ملفات التكليف</option>'+(state.projects||[]).map(p=>'<option value="'+esc(p.id)+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');
   if((state.projects||[]).some(p=>p.id===keepProject))project.value=keepProject;
   const scoped=(state.allSessions||[]).filter(s=>!project.value||s.project_id===project.value);
   session.innerHTML='<option value="">كل العمليات</option>'+scoped.map(s=>'<option value="'+esc(s.id)+'">'+esc(s.name)+' · '+esc((state.projects||[]).find(p=>p.id===s.project_id)?.name||'ملف غير معروف')+'</option>').join('');
   if(scoped.some(s=>s.id===keepSession))session.value=keepSession;
   const all=state.allSessions||[];
   variance.innerHTML='<option value="">اختر عملية لعرض الفروقات</option>'+all.map(s=>'<option value="'+esc(s.id)+'">'+esc(s.name)+' · '+esc((state.projects||[]).find(p=>p.id===s.project_id)?.name||'ملف غير معروف')+'</option>').join('');if(all.some(s=>s.id===keepVariance))variance.value=keepVariance;
   $('ownerCockpitProjectCount').textContent=ownerCockpitFormat((state.projects||[]).length);$('ownerCockpitSessionCount').textContent=ownerCockpitFormat(all.length);
  }
  async function ownerCockpitLoadLookups(rows){
   const productIds=[...new Set(rows.map(x=>x.product_id).filter(Boolean))],locationIds=[...new Set(rows.flatMap(x=>[x.location_id,x.branch_location_id]).filter(Boolean))],memberIds=[...new Set(rows.map(x=>x.member_id).filter(Boolean))];
   const fetchIds=async(table,columns,ids)=>{const out=[];for(let i=0;i<ids.length;i+=100){const {data,error}=await db.from(table).select(columns).in('id',ids.slice(i,i+100));if(error)throw error;out.push(...(data||[]));}return out;};
   const [p,l,m]=await Promise.all([fetchIds('count_products','id,project_id,name,barcode,sku,base_unit,units',productIds),fetchIds('count_locations','id,project_id,parent_id,location_type,code,name',locationIds),fetchIds('count_members','id,project_id,display_name,username,role',memberIds)]);
   state.ownerCockpitProducts=new Map(p.map(x=>[x.id,x]));state.ownerCockpitLocations=new Map(l.map(x=>[x.id,x]));state.ownerCockpitMembers=new Map(m.map(x=>[x.id,x]));
  }
  function ownerCockpitEntryIsContextMarker(row){return !row.product_id&&!String(row.raw_barcode||'').trim()&&Number(row.quantity||0)===0&&Boolean(row.raw_branch_barcode||row.raw_shelf_barcode);}
  function ownerCockpitUnitOptions(product){
   if(!product)return [];const base=String(product.base_unit||'').trim();if(!base)return [];
   const out=[{name:base,factor:1,base:true}];
   for(const u of productUnitRows(Array.isArray(product.units)?product.units:[])){const name=String(u?.name||'').trim(),factor=Number(u?.factor_to_base??u?.conversion_factor??u?.factor);if(name&&Number.isFinite(factor)&&factor>0&&!out.some(x=>x.name.toLowerCase()===name.toLowerCase()))out.push({name,factor,base:false});}
   return out;
  }
  function ownerCockpitCanEdit(row){
   if(ownerCockpitEntryIsContextMarker(row)||!['count','correction'].includes(String(row.entry_kind||'count')))return false;
   if(row.entry_kind==='correction'){
    if(!row.correction_action||row.correction_action==='delete_card')return false;
    const opts=ownerCockpitUnitOptions(state.ownerCockpitProducts.get(row.product_id));
    if(row.correction_action==='add_unit')return opts.some(x=>!x.base&&x.name===row.unit);
    return opts.some(x=>x.base&&x.name===row.unit);
   }
   if(row.product_id)return ownerCockpitUnitOptions(state.ownerCockpitProducts.get(row.product_id)).some(x=>x.name===row.unit);
   return Boolean(String(row.raw_barcode||'').trim());
  }
  function renderOwnerCockpitRows(){
   const host=$('ownerCockpitTable'),rows=state.ownerCockpitRows||[];if(!rows.length){host.innerHTML='<div class="empty">لا توجد سجلات مطابقة للفلاتر الحالية.</div>';return;}
   const sessions=new Map((state.allSessions||[]).map(x=>[x.id,x])),projects=new Map((state.projects||[]).map(x=>[x.id,x]));
   host.innerHTML='<table><thead><tr><th>معرّف السجل</th><th>ملف التكليف / العملية</th><th>الصنف والباركود</th><th>الكمية المسجلة</th><th>كمية الأساس</th><th>الفرع / الرف</th><th>العداد</th><th>توقيت العد</th><th>الإجراءات</th></tr></thead><tbody>'+rows.map(row=>{
    const p=state.ownerCockpitProducts.get(row.product_id),l=state.ownerCockpitLocations.get(row.location_id),b=state.ownerCockpitLocations.get(row.branch_location_id),m=state.ownerCockpitMembers.get(row.member_id),s=sessions.get(row.session_id),project=projects.get(row.project_id);
    const marker=ownerCockpitEntryIsContextMarker(row),unknown=!row.product_id&&!marker,name=p?.name||(unknown?'صنف غير مربوط':'علامة سياق موقع'),barcode=p?.barcode||p?.sku||row.raw_barcode||row.scan_code||row.raw_shelf_barcode||row.raw_branch_barcode||'—',place=[b?.name||b?.code,l?.name||l?.code].filter(Boolean).join(' / ')||'—';
    const disabled=!ownerCockpitCanEdit(row),editReason=marker?'علامة سياق وليست كمية':row.correction_action==='delete_card'?'تصحيح حذف بكمية مستهدفة صفر؛ لا يمكن تغيير أثره':'نوع السجل أو وحدة الصنف لا يقبل التعديل المباشر',kind=row.entry_kind==='correction'?'تصحيح: '+(row.correction_action||''):marker?'سياق غير معروف':unknown?'باركود غير مربوط':'عد';
    return '<tr data-owner-entry-row="'+esc(row.id)+'"><td><span class="cf-owner-entry-id" title="'+esc(row.id)+'">'+esc(ownerCockpitShortId(row.id))+'</span><span class="cf-owner-entry-sub">'+esc(kind)+'</span></td><td><b>'+esc(project?.name||ownerCockpitShortId(row.project_id))+'</b><span class="cf-owner-entry-sub">'+esc(s?.name||ownerCockpitShortId(row.session_id))+'</span></td><td><div class="cf-owner-entry-main">'+esc(name)+'</div><span class="cf-owner-entry-sub" dir="ltr">'+esc(barcode)+'</span></td><td><b>'+esc(ownerCockpitFormat(row.quantity))+'</b> '+esc(row.unit||'')+'</td><td>'+esc(ownerCockpitFormat(row.base_quantity))+'</td><td>'+esc(place)+'</td><td>'+esc(m?.display_name||m?.username||ownerCockpitShortId(row.member_id))+'</td><td>'+esc(date(row.counted_at))+'</td><td><div class="cf-owner-row-actions"><button type="button" class="soft" data-owner-entry-edit="'+esc(row.id)+'" '+(disabled?'disabled title="'+esc(editReason)+'"':'')+'>تعديل</button><button type="button" class="danger" data-owner-entry-delete="'+esc(row.id)+'">حذف</button></div></td></tr>';
   }).join('')+'</tbody></table>';
   host.querySelectorAll('[data-owner-entry-edit]').forEach(b=>b.addEventListener('click',()=>editOwnerCockpitEntry(b.dataset.ownerEntryEdit).catch(e=>fail('تعذر تعديل سجل العد',e))));
   host.querySelectorAll('[data-owner-entry-delete]').forEach(b=>b.addEventListener('click',()=>deleteOwnerCockpitEntry(b.dataset.ownerEntryDelete).catch(e=>fail('تعذر حذف سجل العد',e))));
  }
  async function ownerCockpitLoadStats(){
   const [all,unknown]=await Promise.all([db.from('count_entries').select('id',{count:'exact',head:true}),db.from('count_entries').select('id',{count:'exact',head:true}).is('product_id',null)]);
   if(all.error)throw all.error;if(unknown.error)throw unknown.error;
   state.ownerCockpitTotal=Number(all.count||0);state.ownerCockpitUnknownTotal=Number(unknown.count||0);$('ownerCockpitTotalCount').textContent=ownerCockpitFormat(state.ownerCockpitTotal);$('ownerCockpitUnknownCount').textContent=ownerCockpitFormat(state.ownerCockpitUnknownTotal);
  }
  async function loadOwnerCockpitPage(page=1){
   if(!await ownerCockpitAssertOwner())return;
   const token=++state.ownerCockpitRequestToken;state.ownerCockpitPage=Math.max(1,Number(page)||1);$('ownerCockpitLedgerStatus').textContent='جارٍ تحميل الصفحة من قاعدة البيانات…';$('ownerCockpitTable').setAttribute('aria-busy','true');
   try{
    const start=(state.ownerCockpitPage-1)*state.ownerCockpitPageSize,end=start+state.ownerCockpitPageSize-1;
    let q=db.from('count_entries').select('id,project_id,session_id,product_id,raw_barcode,raw_shelf_barcode,raw_branch_barcode,quantity,unit,unit_factor_to_base,base_quantity,location_id,branch_location_id,member_id,counted_at,entry_kind,correction_action,correction_target_quantity,scan_code,note,revision,supersedes_id',{count:'exact'});
    const project=$('ownerCockpitProjectFilter').value,session=$('ownerCockpitSessionFilter').value,search=String($('ownerCockpitSearch').value||'').trim().replace(/[^\p{L}\p{N}-]/gu,'').slice(0,100);
    if(project)q=q.eq('project_id',project);if(session)q=q.eq('session_id',session);if(search)q=q.or('raw_barcode.ilike.%'+search+'%,scan_code.ilike.%'+search+'%');
    const {data,error,count}=await q.order('counted_at',{ascending:false}).order('id',{ascending:false}).range(start,end);if(error)throw error;if(token!==state.ownerCockpitRequestToken)return;
    state.ownerCockpitRows=data||[];state.ownerCockpitTotalFiltered=Number(count||0);await ownerCockpitLoadLookups(state.ownerCockpitRows);if(token!==state.ownerCockpitRequestToken)return;
    renderOwnerCockpitRows();const pages=Math.max(1,Math.ceil(state.ownerCockpitTotalFiltered/state.ownerCockpitPageSize));
    $('ownerCockpitPageLabel').textContent=ownerCockpitFormat(state.ownerCockpitTotalFiltered)+' سجل';$('ownerCockpitPagerLabel').textContent='صفحة '+ownerCockpitFormat(state.ownerCockpitPage)+' من '+ownerCockpitFormat(pages);
    $('ownerCockpitPrev').disabled=state.ownerCockpitPage<=1;$('ownerCockpitNext').disabled=state.ownerCockpitPage>=pages;$('ownerCockpitLedgerStatus').textContent='تم تحميل '+ownerCockpitFormat(state.ownerCockpitRows.length)+' سجل من '+ownerCockpitFormat(state.ownerCockpitTotalFiltered)+' سجل مطابق.';
    await ownerCockpitLoadStats();
   }catch(error){if(token!==state.ownerCockpitRequestToken)return;$('ownerCockpitTable').innerHTML='<div class="empty">تعذر تحميل سجل العد. راجع الاتصال ثم أعد المحاولة.</div>';$('ownerCockpitLedgerStatus').textContent=friendlyErrorMessage(error);throw error;}
   finally{if(token===state.ownerCockpitRequestToken)$('ownerCockpitTable').removeAttribute('aria-busy');}
  }
  async function editOwnerCockpitEntry(entryId){
   if(!await ownerCockpitAssertOwner())return;const row=state.ownerCockpitRows.find(x=>x.id===entryId);
   if(!row||!ownerCockpitCanEdit(row)){notify('هذا السجل لا يقبل التعديل المباشر.',true);return;}
   const reason=await promptReason('اكتب سبباً للتأكيد. تنبيه: سياسة النظام الحالية تمنع حفظ أحداث تدقيق المالك؛ هذا السبب لن يُحفظ في قاعدة البيانات، وسيظهر فقط في نافذة التأكيد التالية.',{title:'سبب تعديل سجل العد'});if(!reason)return;
   const product=row.product_id?state.ownerCockpitProducts.get(row.product_id):null,options=product?ownerCockpitUnitOptions(product):[],action=String(row.correction_action||'');
   let allowed=options;if(row.entry_kind==='correction'&&action!=='add_unit')allowed=options.filter(x=>x.base);if(row.entry_kind==='correction'&&action==='add_unit')allowed=options.filter(x=>!x.base);
   const changeUnit=row.entry_kind==='count'&&Boolean(product)&&allowed.length>1;
   const unitMarkup=changeUnit?'<div class="field"><label for="ownerCockpitEditUnit">الوحدة</label><select id="ownerCockpitEditUnit">'+allowed.map(x=>'<option value="'+esc(x.name)+'" '+(x.name===row.unit?'selected':'')+'>'+esc(x.name)+'</option>').join('')+'</select></div>':'<div class="field"><label>الوحدة</label><input value="'+esc(row.unit||'')+'" disabled></div>';
   const step=product&&readProductUnitMeta(product.units,product.base_unit).decimal_precision===0?'1':'any';
   const result=await window.Swal.fire({title:'تعديل سجل العد',html:'<div class="cf-owner-cockpit-edit-form" dir="rtl"><div class="field"><label for="ownerCockpitEditQuantity">الكمية المسجلة</label><input id="ownerCockpitEditQuantity" type="number" step="'+step+'" value="'+esc(row.quantity)+'"></div>'+unitMarkup+'<p class="hint">حقول هوية السجل والعملية والعداد والموقع والباركود ثابتة.</p></div>',showCancelButton:true,confirmButtonText:'حفظ التعديل',cancelButtonText:'إلغاء',reverseButtons:true,focusConfirm:false,allowOutsideClick:false,customClass:{popup:'cf-swal-popup'},
    preConfirm:()=>{const input=$('ownerCockpitEditQuantity'),raw=String(input?.value||'').trim(),quantity=Number(raw);if(!raw||!Number.isFinite(quantity)){window.Swal.showValidationMessage('أدخل كمية رقمية صالحة.');return false;}if(row.entry_kind==='count'&&quantity<0){window.Swal.showValidationMessage('كمية العد لا يمكن أن تكون سالبة.');return false;}if((action==='add_piece'||action==='add_unit')&&quantity<=0){window.Swal.showValidationMessage('الإضافة يجب أن تكون كمية موجبة.');return false;}if(action==='delete_card'&&quantity>=0){window.Swal.showValidationMessage('حدث حذف البطاقة يجب أن يبقى كمية سالبة.');return false;}const unit=changeUnit?String($('ownerCockpitEditUnit')?.value||''):String(row.unit||'');if(product&&!options.some(x=>x.name===unit)){window.Swal.showValidationMessage('الوحدة غير مسجلة لهذا الصنف.');return false;}return {quantity,unit};}
   });
   if(!result.isConfirmed||!result.value)return;const quantity=Number(result.value.quantity),unit=String(result.value.unit||row.unit||''),chosen=options.find(x=>x.name===unit);
   if(product&&!chosen)throw new Error('الوحدة غير موجودة في دليل وحدات الصنف.');
   const payload={quantity};if(changeUnit)payload.unit=unit;
   if(row.entry_kind==='correction'){const oldBase=Number(row.base_quantity??Number(row.quantity)*Number(row.unit_factor_to_base||1)),newBase=quantity*(chosen?.factor??Number(row.unit_factor_to_base||1));if(action==='delete_card')payload.correction_target_quantity=0;else{const target=Number(row.correction_target_quantity)-oldBase+newBase;if(!Number.isFinite(target)||target<0)throw new Error('الكمية الجديدة تتجاوز الرصيد المستهدف.');payload.correction_target_quantity=target;}}
   if(!await confirmAction('سيتم تحديث سجل العد المحدد فقط مع إعادة حساب كمية الأساس. السبب (للتأكيد فقط وغير محفوظ): '+reason,{title:'تأكيد تعديل سجل العد',confirmText:'تأكيد التعديل'}))return;
   const {data,error}=await db.from('count_entries').update(payload).eq('id',row.id).eq('project_id',row.project_id).select('id,quantity,unit,base_quantity,correction_target_quantity').maybeSingle();
   if(error)throw error;if(!data){notify('لم يتم تعديل سجل مطابق أو لا توجد صلاحية للوصول إليه.',true);return;}
   notify('تم تعديل السجل المحدد؛ لم تتغير هوية السجل أو العملية أو الموقع أو الرصيد المتوقع.');await loadOwnerCockpitPage(state.ownerCockpitPage);
  }
  async function deleteOwnerCockpitEntry(entryId){
   if(!await ownerCockpitAssertOwner())return;const row=state.ownerCockpitRows.find(x=>x.id===entryId);if(!row){notify('السجل غير موجود في الصفحة الحالية. أعد تحميل البيانات.',true);return;}
   const reason=await promptReason('اكتب سبباً للتأكيد. تنبيه: سياسة النظام الحالية تمنع حفظ أحداث تدقيق المالك؛ هذا السبب لن يُحفظ في قاعدة البيانات، وسيظهر فقط في نافذة التأكيد التالية.',{title:'سبب حذف سجل العد'});if(!reason)return;
   const impact=row.entry_kind==='correction'?'حذف سجل التصحيح سيعكس أثره ويعيد احتساب الإجمالي من الأحداث المتبقية. ':'حذف سجل العد سيزيل أثر هذه الحركة من الإجمالي. ';
   if(!await confirmAction(impact+'حذف سجل العد '+ownerCockpitShortId(row.id)+'؟ قد تمنع علاقة بتنبيه أو صورة أو حلّ باركود أو حدث لاحق التنفيذ. السبب (للتأكيد فقط وغير محفوظ): '+reason,{title:'تأكيد حذف سجل العد',confirmText:'حذف السجل'}))return;
   const {data,error}=await db.from('count_entries').delete().eq('id',row.id).eq('project_id',row.project_id).select('id').maybeSingle();
   if(error){if(error.code==='23503'||/foreign key|violates.*constraint|still referenced/i.test(String(error.message||''))){notify('قاعدة البيانات منعت الحذف لحماية تنبيه أو صورة أو حلّ باركود أو حدث لاحق. لم تُحذف أي بيانات تابعة.',true);return;}throw error;}
   if(!data){notify('لم يتم حذف سجل مطابق أو لا توجد صلاحية للوصول إليه.',true);return;}
   notify('تم حذف السجل المحدد فقط؛ لم تُحذف أي سجلات مرتبطة تلقائياً.');
   const left=Math.max(0,Number(state.ownerCockpitTotalFiltered||0)-1),pages=Math.max(1,Math.ceil(left/state.ownerCockpitPageSize));await loadOwnerCockpitPage(Math.min(state.ownerCockpitPage,pages));
  }
  function renderOwnerCockpitVariance(data){
   const rows=Array.isArray(data?.locations)?data.locations:[],variance=Number(data?.counted_quantity_total||0)-Number(data?.expected_quantity_total||0);
   const values=[['المتوقع',ownerCockpitFormat(data?.expected_quantity_total)],['المعدود',ownerCockpitFormat(data?.counted_quantity_total)],['الفرق',ownerCockpitFormat(variance)],['التغطية',Number.isFinite(Number(data?.coverage_percent_total))?ownerCockpitFormat(data.coverage_percent_total)+'%':'—']];
   $('ownerCockpitVarianceSummary').innerHTML=values.map((x,i)=>'<div class="stat"><small>'+esc(x[0])+'</small><strong'+(i===2&&variance<0?' style="color:var(--red)"':i===2&&variance>0?' style="color:var(--amber)"':'')+'>'+esc(x[1])+'</strong></div>').join('');
   if(!rows.length){$('ownerCockpitVarianceTable').innerHTML='<div class="empty">لا توجد أرصدة متوقعة أو سجلات معدودة لهذه العملية.</div>';return;}
   $('ownerCockpitVarianceTable').innerHTML='<table><thead><tr><th>الموقع</th><th>المتوقع</th><th>المعدود</th><th>الفرق</th><th>التغطية</th><th>الحالة</th></tr></thead><tbody>'+rows.map(row=>{const v=Number(row.variance_quantity||0);return '<tr><td><b>'+esc(row.path||row.name||'غير محدد')+'</b></td><td>'+esc(ownerCockpitFormat(row.expected_quantity))+'</td><td>'+esc(ownerCockpitFormat(row.counted_quantity))+'</td><td><b'+(v<0?' style="color:var(--red)"':v>0?' style="color:var(--amber)"':'')+'>'+esc(ownerCockpitFormat(v))+'</b></td><td>'+esc(ownerCockpitFormat(row.coverage_percent))+'%</td><td>'+esc(statusName(row.status))+'</td></tr>';}).join('')+'</tbody></table>';
  }
  async function loadOwnerCockpitVariance(sessionId){
   if(!await ownerCockpitAssertOwner())return;
   if(!sessionId){$('ownerCockpitVarianceSummary').innerHTML='<div class="stat"><small>المتوقع</small><strong>—</strong></div><div class="stat"><small>المعدود</small><strong>—</strong></div><div class="stat"><small>الفرق</small><strong>—</strong></div><div class="stat"><small>التغطية</small><strong>—</strong></div>';$('ownerCockpitVarianceTable').innerHTML='<div class="empty">اختر عملية جرد لعرض فروقات المواقع.</div>';return;}
   $('ownerCockpitVarianceTable').innerHTML='<div class="empty">جارٍ احتساب الفروقات من محرك التسوية…</div>';
   const {data,error}=await db.rpc('count_session_heatmap',{p_session_id:sessionId});if(error)throw error;renderOwnerCockpitVariance(Array.isArray(data)?(data[0]||{}):(data||{}));
  }
  async function loadOwnerCockpit(){
   if(!await ownerCockpitAssertOwner())return;ownerCockpitPopulateFilters();$('ownerCockpitSearch').value=state.ownerCockpitSearch||'';
   $('ownerCockpitVarianceSession').onchange=()=>loadOwnerCockpitVariance($('ownerCockpitVarianceSession').value).catch(e=>fail('تعذر تحميل الفروقات',e));
   $('ownerCockpitProjectFilter').onchange=()=>{ownerCockpitPopulateFilters();loadOwnerCockpitPage(1).catch(e=>fail('تعذر تحميل السجلات',e));};
   $('ownerCockpitSessionFilter').onchange=()=>loadOwnerCockpitPage(1).catch(e=>fail('تعذر تحميل السجلات',e));
   $('ownerCockpitApplyFilters').onclick=()=>{state.ownerCockpitSearch=String($('ownerCockpitSearch').value||'').trim();loadOwnerCockpitPage(1).catch(e=>fail('تعذر تطبيق الفلاتر',e));};
   $('ownerCockpitClearFilters').onclick=()=>{$('ownerCockpitProjectFilter').value='';$('ownerCockpitSessionFilter').value='';$('ownerCockpitSearch').value='';state.ownerCockpitSearch='';ownerCockpitPopulateFilters();loadOwnerCockpitPage(1).catch(e=>fail('تعذر مسح الفلاتر',e));};
   $('ownerCockpitPrev').onclick=()=>loadOwnerCockpitPage(state.ownerCockpitPage-1).catch(e=>fail('تعذر تحميل الصفحة السابقة',e));
   $('ownerCockpitNext').onclick=()=>loadOwnerCockpitPage(state.ownerCockpitPage+1).catch(e=>fail('تعذر تحميل الصفحة التالية',e));
   $('ownerCockpitRefresh').onclick=()=>loadOwnerCockpit().catch(e=>fail('تعذر تحديث اللوحة',e));
   await loadOwnerCockpitPage(1);if($('ownerCockpitVarianceSession').value)await loadOwnerCockpitVariance($('ownerCockpitVarianceSession').value);
  }

 async function loadAudit(){
```


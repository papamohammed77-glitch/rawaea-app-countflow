# code_02m_counter_my_log_actions_sources.md

Source: countflow.html:2459-2587 (verbatim; 129 lines)

```javascript
 const key=[project.id,session.id,member.id,deviceId].join(':');if(myLogLoadedFor===key&&!force){renderMyLog();await renderMyLogUnknownEntries();return}
 box.innerHTML='<div class="my-log-empty">جارٍ تحميل سجلك…</div>';
 // Member-scoped effective aggregate: the session-wide RPC includes other counters and is not a personal log.
 const {data,error}=await sb.rpc('count_get_counter_my_log',{p_session_id:session.id,p_device_id:deviceId});
 if(error){console.warn('count_get_counter_my_log failed',error);box.innerHTML='<div class="my-log-empty">تعذر تحميل السجل المجمّع. لم يتم عرض الإدخالات الفردية بديلاً عنه.</div>';toast('تعذر تحديث سجلك. تحقق من الاتصال.',true);await renderMyLogUnknownEntries();return}
 myLogRows=Array.isArray(data)?data:[];myLogLoadedFor=key;await hydrateMyLogProducts(myLogRows);renderMyLog();await renderMyLogUnknownEntries();
}
function closeMyLogDetail(force=false){
 if(myLogActionInFlight&&!force)return;
 $('myLogDetailModal').classList.add('hidden');myLogSelected=null;
 $('myLogDraftStatus').textContent='لا توجد تعديلات معلقة.';
}
function renderMyLogDetail(){
 if(!myLogSelected)return;
 const {row,item}=myLogSelected,box=$('myLogDetailContent'),alternates=counterUnitRows(item).filter(unit=>!unit.isBase);
 let rows=row.unit_breakdown||[];
 if(typeof rows==='string'){try{rows=JSON.parse(rows)}catch(_){rows=[]}}
 if(!Array.isArray(rows))rows=[];
 const tbody=rows.map(unit=>'<tr><td>'+esc(unit.unit||'وحدة')+(unit.entry_kind==='correction'?' · تصحيح '+esc(unit.correction_action||''):'')+'</td><td>'+Number(unit.quantity||0).toLocaleString('ar-EG',{maximumFractionDigits:6})+'</td><td>'+Number(unit.factor_to_base||1).toLocaleString('ar-EG',{maximumFractionDigits:6})+'</td><td>'+Number(unit.base_quantity||0).toLocaleString('ar-EG',{maximumFractionDigits:6})+'</td></tr>').join('');
 const editable=session?.status==='active'&&member?.status==='active'&&deviceReady&&!localPaused&&!!row.location_id,place=myLogLocationPath(row.location_id),total=Number(row.counted_qty||0),base=String(row.base_unit||item.base_unit||'');
 const precision=counterProductDecimalPrecision(item),step=precision===0?'1':String(1/Math.pow(10,precision));
 box.innerHTML='<div class="my-log-detail-product"><img src="'+esc(myLogImageUrls[item.id]||PRODUCT_IMAGE_FALLBACK)+'" alt="'+esc(item.name||'صورة الصنف')+'"><div><strong>'+esc(item.name||item.sku||'صنف')+'</strong><small>الباركود: '+esc(item.barcode||'—')+'</small><small>الوحدة الأساسية: '+esc(base||'—')+'</small><small>الموقع: '+esc(place.siteLabel)+'</small><small>الرف: '+esc(place.shelfLabel)+'</small></div></div>'+
 '<table class="my-log-unit-table"><thead><tr><th>الوحدة / الحدث</th><th>الكمية</th><th>المعامل</th><th>الإجمالي بالأساس</th></tr></thead><tbody>'+(tbody||'<tr><td colspan="4">لا توجد تفاصيل وحدات.</td></tr>')+'</tbody></table>'+
 '<div class="my-log-readonly">الإجمالي النهائي: <b>'+total.toLocaleString('ar-EG',{maximumFractionDigits:6})+' '+esc(base)+'</b></div>'+
 (editable?'<div class="my-log-action-grid">'+
 '<div class="my-log-action"><label for="myLogBulkQuantity">استبدال الإجمالي (Bulk)</label><input id="myLogBulkQuantity" type="number" min="0" max="999999999" step="'+step+'" value="'+esc(String(total))+'"><button type="button" class="soft" data-mylog-action="bulk">تطبيق</button></div>'+
 '<div class="my-log-action"><label for="myLogPieceQuantity">إضافة بالقطعة ('+esc(base)+')</label><input id="myLogPieceQuantity" type="number" min="'+step+'" max="999999999" step="'+step+'" value="1"><button type="button" class="soft" data-mylog-action="piece">إضافة</button></div>'+
 '<div class="my-log-action"><label for="myLogExtraUnit">إضافة وحدة مسجلة</label><select id="myLogExtraUnit">'+(alternates.length?alternates.map(unit=>'<option value="'+esc(unit.name)+'">'+esc(unit.name)+' × '+Number(unit.factor_to_base).toLocaleString('ar-EG',{maximumFractionDigits:6})+'</option>').join(''):'<option value="">لا توجد وحدات مسجلة</option>')+'</select><input id="myLogExtraQuantity" type="number" min="'+step+'" max="999999999" step="'+step+'" value="1"><button type="button" class="soft" data-mylog-action="unit" '+(!alternates.length?'disabled':'')+'>إضافة</button></div>'+
 '<div class="my-log-action"><label>حذف البطاقة</label><small class="muted">سيُسجل تصحيح إلى صفر، دون حذف الأحداث السابقة.</small><button type="button" class="danger" data-mylog-action="delete">حذف البطاقة</button></div></div>':
 '<div class="my-log-readonly">السجل للقراءة فقط في هذه الحالة أو لأن الموقع غير محدد.</div>');
}
function buildMyLogCorrectionQueueEvent(data){
 const actions={BULK_EDIT:'bulk_replace',ADD_PIECE:'add_piece',ADD_UNIT:'add_unit',DELETE_CARD:'delete_card'},action=actions[data.reason];
 if(!action)throw new Error('INVALID_MY_LOG_CORRECTION_REASON');
 const addition=action==='add_piece'||action==='add_unit',targetAction=!addition;
 const delta=Number(data.quantityDelta),target=Number(data.targetQuantity),inputQuantity=Number(data.inputQuantity);
 const baseUnit=String(data.baseUnit||'').trim(),inputUnit=String(data.inputUnit||'').trim();
 if(!Number.isFinite(delta))throw new Error('INVALID_MY_LOG_CORRECTION_DELTA');
 if(!baseUnit)throw new Error('BASE_UNIT_REQUIRED');
 if(targetAction&&(!Number.isFinite(target)||target<0||target>999999999))throw new Error('INVALID_MY_LOG_TARGET');
 if(data.reason==='DELETE_CARD'&&target!==0)throw new Error('DELETE_CARD_TARGET_MUST_BE_ZERO');
 if(addition&&(!Number.isFinite(inputQuantity)||inputQuantity<=0||inputQuantity>999999999||!inputUnit))throw new Error('INVALID_MY_LOG_ADDITION');
 if(data.reason==='ADD_PIECE'&&(inputUnit!==baseUnit||Math.abs(delta-inputQuantity)>1e-7))throw new Error('ADD_PIECE_MUST_USE_BASE_UNIT');
 if(data.reason==='ADD_UNIT'){
  const factor=Number(data.factorToBase);
  if(inputUnit===baseUnit||!Number.isFinite(factor)||factor<=0||Math.abs(delta-inputQuantity*factor)>1e-7)throw new Error('ADD_UNIT_FACTOR_MISMATCH');
 }
 return {client_event_id:data.clientEventId,project_id:data.projectId,member_id:data.memberId,session_id:data.sessionId,product_id:data.productId,location_id:data.locationId,device_id:data.deviceId,scan_code:data.scanCode||null,created_at:data.createdAt,entry_kind:'correction',correction_action:action,correction_target_quantity:targetAction?target:null,correction_input_quantity:addition?inputQuantity:null,correction_input_unit:addition?inputUnit:null,quantity:addition?inputQuantity:delta,unit:addition?inputUnit:baseUnit,note:'CountFlow My Log correction: '+data.reason};
}
async function createCorrectionEvent(productId,locationId,shelfId,quantityDelta,reason,details={}){
 if(!myLogSelected||myLogSelected.item.id!==productId||myLogSelected.row.location_id!==locationId)throw new Error('MY_LOG_CARD_CONTEXT_CHANGED');
 if(!locationId||String(shelfId)!==String(locationId))throw new Error('MY_LOG_SHELF_LOCATION_MISMATCH');
 if(!project||!session||session.status!=='active'||!member||member.status!=='active'||!deviceId||!deviceReady||localPaused)throw new Error('COUNTER_CORRECTION_NOT_ALLOWED');
 const item=myLogSelected.item,row=myLogSelected.row,baseUnit=String(item.base_unit||'').trim();
 if(!baseUnit)throw new Error('BASE_UNIT_REQUIRED');
 const precision=counterProductDecimalPrecision(item),scale=Math.pow(10,precision),current=Number(row.counted_qty||0),delta=Number(quantityDelta);
 if(!Number.isFinite(delta)||Math.abs(delta*scale-Math.round(delta*scale))>1e-7)throw new Error('QUANTITY_PRECISION_EXCEEDED');
 let factorToBase=1,inputUnit=baseUnit,inputQuantity=null,targetQuantity=null;
 if(reason==='BULK_EDIT'){
  targetQuantity=Number(details.targetQuantity);
  if(!Number.isFinite(targetQuantity)||targetQuantity<0||targetQuantity>999999999||Math.abs((targetQuantity-current)-delta)>1e-7)throw new Error('INVALID_BULK_TARGET');
 }else if(reason==='DELETE_CARD'){targetQuantity=0;if(Math.abs(delta+current)>1e-7)throw new Error('INVALID_DELETE_CARD_DELTA')}
 else if(reason==='ADD_PIECE'){inputQuantity=Number(details.inputQuantity);if(!Number.isFinite(inputQuantity)||inputQuantity<=0||Math.abs(delta-inputQuantity)>1e-7)throw new Error('INVALID_PIECE_QUANTITY')}
 else if(reason==='ADD_UNIT'){
  inputQuantity=Number(details.inputQuantity);inputUnit=String(details.inputUnit||'').trim();
  const registered=counterUnitRows(item).find(unit=>!unit.isBase&&unit.name===inputUnit);
  if(!registered)throw new Error('UNIT_NOT_REGISTERED_FOR_PRODUCT');
  factorToBase=Number(registered.factor_to_base);
  if(!Number.isFinite(inputQuantity)||inputQuantity<=0||!Number.isFinite(factorToBase)||factorToBase<=0||Math.abs(delta-inputQuantity*factorToBase)>1e-7)throw new Error('INVALID_REGISTERED_UNIT_QUANTITY');
 }else throw new Error('INVALID_MY_LOG_CORRECTION_REASON');
 if(inputQuantity!==null&&Math.abs(inputQuantity*scale-Math.round(inputQuantity*scale))>1e-7)throw new Error('QUANTITY_PRECISION_EXCEEDED');
 const event=buildMyLogCorrectionQueueEvent({clientEventId:id(),createdAt:new Date().toISOString(),projectId:project.id,memberId:member.id,sessionId:session.id,deviceId,productId,locationId,quantityDelta:delta,reason,baseUnit,targetQuantity,inputQuantity,inputUnit,factorToBase,scanCode:item.barcode||item.sku||null});
 await queuePut(event);await syncQueue();
 const remaining=(await queueAll()).find(entry=>entry.client_event_id===event.client_event_id);
 if(remaining?.sync_error)throw new Error(remaining.sync_error);
 await queueCount();
 return {synced:!remaining,queued:!!remaining,eventId:event.client_event_id};
}
async function myLogStageAction(action){
 if(!myLogSelected||myLogActionInFlight)return;
 if(session?.status!=='active'||member?.status!=='active'||!deviceReady||localPaused){toast('التعديل يتطلب عملية نشطة وجهازاً معتمداً.',true);return}
 const {row,item}=myLogSelected,productId=item.id,locationId=row.location_id,shelfId=locationId,base=String(item.base_unit||'').trim(),current=Number(row.counted_qty||0);
 if(!base||!Number.isFinite(current)||current<0){toast('بيانات الوحدة أو الإجمالي غير صالحة.',true);return}
 const precision=counterProductDecimalPrecision(item),scale=Math.pow(10,precision),validPrecision=value=>Number.isFinite(value)&&Math.abs(value*scale-Math.round(value*scale))<=1e-7;
 let reason='',delta=0,details={};
 if(action==='bulk'){
  const target=Number($('myLogBulkQuantity').value);
  if(!Number.isFinite(target)||target<0||target>999999999||!validPrecision(target)){toast('أدخل إجمالياً صحيحاً ضمن دقة الصنف.',true);return}
  delta=target-current;if(Math.abs(delta)<1e-9){toast('الإجمالي لم يتغير؛ لم يتم إنشاء حدث تصحيح.');return}
  reason='BULK_EDIT';details={targetQuantity:target};
 }else if(action==='piece'){
  const quantity=Number($('myLogPieceQuantity').value);
  if(!Number.isFinite(quantity)||quantity<=0||quantity>999999999||!validPrecision(quantity)){toast('أدخل كمية إضافة صحيحة بالوحدة الأساسية.',true);return}
  reason='ADD_PIECE';delta=quantity;details={inputQuantity:quantity,inputUnit:base};
 }else if(action==='unit'){
  const quantity=Number($('myLogExtraQuantity').value),unitName=$('myLogExtraUnit').value,registered=counterUnitRows(item).find(unit=>!unit.isBase&&unit.name===unitName);
  if(!registered){toast('اختر وحدة بديلة مسجلة لهذا الصنف.',true);return}
  const factor=Number(registered.factor_to_base);
  if(!Number.isFinite(quantity)||quantity<=0||quantity>999999999||!validPrecision(quantity)||!Number.isFinite(factor)||factor<=0){toast('أدخل كمية صحيحة بالوحدة المسجلة.',true);return}
  reason='ADD_UNIT';delta=quantity*factor;details={inputQuantity:quantity,inputUnit:registered.name,factorToBase:factor};
 }else if(action==='delete'){
  if(!await confirmCounterAction({icon:'warning',title:'حذف البطاقة من سجلك؟',text:'ستبقى كل الأحداث السابقة وسيُسجل تصحيح سالب يعادل الإجمالي الحالي.',confirmButtonText:'تأكيد الحذف',cancelButtonText:'رجوع'}))return;
  reason='DELETE_CARD';delta=-current;details={targetQuantity:0};
 }else return;
 if(!locationId){toast('لا يمكن تصحيح بطاقة دون موقع/رف محدد.',true);return}
 myLogActionInFlight=true;
 const controls=[...$('myLogDetailContent').querySelectorAll('[data-mylog-action]')];controls.forEach(button=>button.disabled=true);$('myLogDetailClose').disabled=true;
 $('myLogDraftStatus').textContent='جارٍ حفظ حدث التصحيح ومزامنته…';
 try{
  const result=await createCorrectionEvent(productId,locationId,shelfId,delta,reason,details);
  closeMyLogDetail(true);await loadMyLog(true);
  toast(result.synced?'تم تطبيق التصحيح وتحديث الإجمالي.':'حُفظ التصحيح على الجهاز؛ سيُحدّث الإجمالي بعد المزامنة.');
 }catch(error){
  $('myLogDraftStatus').textContent='تعذر حفظ التصحيح؛ لم نغلق التفاصيل.';toast(friendlyErrorMessage(error),true);throw error;
 }finally{
  myLogActionInFlight=false;$('myLogDetailClose').disabled=false;
  if(!$('myLogDetailModal').classList.contains('hidden'))$('myLogDetailContent').querySelectorAll('[data-mylog-action]').forEach(button=>button.disabled=false);
 }
}
async function openMyLogDetail(productId,locationId,shelfId){
 const row=myLogRows.find(entry=>entry.product_id===productId&&entry.location_id===locationId),item=myLogProducts[productId];
 if(!row||!item)return;
 myLogSelected={row,item,shelfId:shelfId||locationId};renderMyLogDetail();
 $('myLogDraftStatus').textContent='اختر إجراءً؛ سيُنشأ حدث تصحيح مستقل.';
 $('myLogDetailModal').classList.remove('hidden');$('myLogDetailClose').focus();
}
async function loadHistory(){return loadMyLog(true)}

async function handleMemberBroadcast(msg){
```


# Clients tab — JavaScript client and manager forms/actions

**Source:** `countflow-admin.html`  
**Source blob:** `5d8a574127e323e63b8f761ab913a95459606563`  
**Rule:** verbatim excerpts from `main`; source line ranges are preserved in this header. No application code was edited.

## Client add/edit modal and save handler

**Source lines:** `4659-4726`

```javascript
  async function openClientModal(client=null){
  if(!state.platformOwner)return notify('إدارة العملاء للمالك فقط.',true);
  if(!window.Swal||typeof window.Swal.fire!=='function')return notify('تعذر تحميل نافذة العميل الآمنة؛ لم يتم فتح نموذج التعديل.',true);
  let proposedCode=client?.code||'';
  if(!client){try{proposedCode=await generateNextClientCode();}catch(error){return fail('تعذر تجهيز كود العميل التلقائي',error);}}
  const edit=!!client, currency=client?.default_currency||'EGP',timezone=client?.default_timezone||'Africa/Cairo',status=client?.status||'active';
  const option=(value,label,current)=>'<option value="'+value+'" '+(current===value?'selected':'')+'>'+label+'</option>';
  const html='<div class="cf-client-modal"><div class="cf-client-modal-head"><div><b>'+(edit?'تعديل بيانات العميل':'إضافة عميل جديد')+'</b><small>'+(edit?'تحديث بيانات الجهة دون تغيير سجلها أو علاقاتها.':'إنشاء سجل جهة دائم يمكن ربط ملفات تكليف متعددة به.')+'</small></div>'+(edit?'<button id="cfClientLocations" type="button" class="soft">إدارة الفروع والمواقع</button>':'')+'<span class="pill">'+(edit?'تحرير':'سجل جديد')+'</span></div>'+
   '<form id="cfClientForm" class="fields" autocomplete="off">'+
    // CLIENT CODE INVARIANT: system-generated sequential read-only code; collision checked by saveClientModal.
   '<div class="field"><label for="cfClientCode">كود العميل (تلقائي)</label><input id="cfClientCode" readonly required maxlength="40" value="'+esc(proposedCode)+'" dir="ltr"></div>'+
    '<div class="field"><label for="cfClientName">اسم العميل *</label><input id="cfClientName" required minlength="2" maxlength="160" value="'+esc(client?.name||'')+'" placeholder="اسم المؤسسة أو الشركة"></div>'+
    '<div class="field"><label for="cfClientIndustry">النشاط</label><input id="cfClientIndustry" maxlength="120" value="'+esc(client?.industry||'')+'" placeholder="توزيع، تجزئة، تصنيع…"></div>'+
    '<div class="field"><label for="cfClientContact">مسؤول التواصل</label><input id="cfClientContact" maxlength="120" value="'+esc(client?.contact_name||'')+'"></div>'+
    '<div class="field"><label for="cfClientEmail">بريد التواصل</label><input id="cfClientEmail" type="email" maxlength="254" value="'+esc(client?.contact_email||'')+'"></div>'+
    '<div class="field"><label for="cfClientPhone">هاتف التواصل</label><input id="cfClientPhone" type="tel" maxlength="40" value="'+esc(client?.contact_phone||'')+'"></div>'+
    '<div class="field"><label for="cfClientCurrency">العملة الافتراضية</label><select id="cfClientCurrency">'+option('EGP','EGP — جنيه مصري',currency)+option('SAR','SAR — ريال سعودي',currency)+option('AED','AED — درهم إماراتي',currency)+option('USD','USD — دولار أمريكي',currency)+'</select></div>'+
    '<div class="field"><label for="cfClientTimezone">المنطقة الزمنية</label><select id="cfClientTimezone">'+option('Africa/Cairo','القاهرة',timezone)+option('Asia/Riyadh','الرياض',timezone)+option('Asia/Dubai','دبي',timezone)+option('UTC','UTC',timezone)+'</select></div>'+
    '<div class="field '+(edit?'':'hidden')+'"><label for="cfClientStatus">حالة العميل</label><select id="cfClientStatus">'+option('active','نشط',status)+option('suspended','موقوف',status)+option('archived','مؤرشف',status)+'</select><small class="hint">الإيقاف والأرشفة لا يحذفان سجل العميل أو التكليفات السابقة.</small></div>'+
    '<div class="field full cf-client-readonly-note">لن تتغير بيانات الأصناف أو التكليفات أو الجلسات المرتبطة بالعميل عند تحديث بياناته. لا يوجد حذف مادي من هذه الشاشة.</div>'+
    '<div id="cfClientLocationSummary" class="field full" aria-live="polite">'+(edit?'جار تحميل الفروع والمواقع المسجلة…':'سجّل العميل أولاً ثم أضف فروعه ومواقعه.')+'</div>'+
    '<div class="field full actions"><button type="button" class="soft" id="cfClientCancel">إلغاء</button><button type="submit" class="primary" id="cfClientSave">'+(edit?'حفظ التعديلات':'حفظ العميل')+'</button></div>'+
   '</form></div>';
  window.Swal.fire({html,width:820,showConfirmButton:false,showCancelButton:false,allowOutsideClick:false,customClass:{popup:'cf-swal-popup cf-client-swal'},didOpen:popup=>{
   popup.querySelector('#cfClientCancel').onclick=()=>window.Swal.close();
   if(edit){popup.querySelector('#cfClientLocations').onclick=()=>{window.Swal.close();openClientLocations(client.id).catch(e=>fail('تعذر فتح فروع العميل ومواقعه',e));};renderClientLocationSummary(client.id,popup);}
   popup.querySelector('#cfClientForm').addEventListener('submit',e=>saveClientModal(e,client));
  }});
 }
 async function saveClientModal(event,client){
  event.preventDefault();if(!state.platformOwner)return notify('إدارة العملاء للمالك فقط.',true);
  const form=event.currentTarget;setBusy(form,true);
  try{
   const name=$('cfClientName').value.trim();
   if(name.length<2)throw new Error('اسم العميل يجب ألا يقل عن حرفين.');
   const payload={name,industry:$('cfClientIndustry').value.trim()||null,contact_name:$('cfClientContact').value.trim()||null,contact_email:$('cfClientEmail').value.trim()||null,contact_phone:$('cfClientPhone').value.trim()||null,default_timezone:$('cfClientTimezone').value,default_currency:$('cfClientCurrency').value};
   let clientId=client?.id||null,code=client?.code||'';
   if(client){
    payload.status=$('cfClientStatus').value;
    const result=await db.from('count_clients').update(payload).eq('id',client.id).select('id').single();if(result.error)throw result.error;
   }else{
    payload.status='active';payload.created_by=state.user.id;
    let created=null,lastError=null;
    if(!/^CLIENT-[0-9]{6,}$/i.test(String($('cfClientCode').value||'')))code='';
    else code=String($('cfClientCode').value).trim().toUpperCase();
    for(let attempt=0;attempt<5;attempt++){
     if(!code)code=await generateNextClientCode();
     $('cfClientCode').value=code;payload.code=code;
     const result=await db.from('count_clients').insert(payload).select('id').single();
     if(!result.error){created=result.data;break;}
     lastError=result.error;
     if(!isClientCodeUniqueConflict(result.error))throw result.error;
     code='';
     if(attempt<4){code=await generateNextClientCode();$('cfClientCode').value=code;}
    }
    if(!created)throw new Error('تعذر تخصيص كود عميل فريد بعد عدة محاولات متزامنة. أعد الحفظ مرة أخرى. '+(lastError?.message||''));
    clientId=created.id;
    state.clientId=clientId;state.roleClientId=clientId;state.catalogClientId=clientId;
   }
   const auditError=await writeClientAudit(clientId,client?'client.updated':'client.created','client',clientId,{code,changed_fields:Object.keys(payload).filter(k=>k!=='created_by')});
   window.Swal.close();
   await loadClients();
   if(!client){await loadRoleCatalog();if($('roleClientScope'))$('roleClientScope').value=clientId;await loadCatalog();}
   notify(client?'تم تحديث بيانات العميل مع الاحتفاظ بعلاقاته.':'تم إنشاء العميل. يمكنك الآن ربط مدير العميل.');
   if(auditError)notify('تم حفظ العميل، لكن تعذر تسجيل حدث التدقيق: '+friendlyErrorMessage(auditError),true);
  }catch(error){fail('تعذر حفظ بيانات العميل',error);}
  finally{setBusy(form,false);}
 }
```

## Client-manager listing, link/create form, status toggle, password reset and directory event bindings

**Source lines:** `4727-4804`

```javascript
 async function openClientManagers(clientId){
  const client=clientById(clientId);if(!client)return notify('تعذر العثور على سجل العميل الحالي.',true);
  const managers=state.clientDirectoryManagers.filter(m=>m.client_id===clientId);
  const rows=managers.length?managers.map(m=>'<tr><td><b>'+esc(m.display_name||'مدير دون اسم')+'</b><span class="sub" dir="auto">@'+esc(m.username||'—')+'</span></td><td>'+clientStatusPill(m.status)+'</td><td>'+date(m.created_at)+'</td><td><div class="cf-client-manager-actions"><button class="soft" type="button" data-client-manager-edit="'+esc(m.id)+'">تعديل الاسم</button>'+(m.status==='removed'?'':'<button class="soft" type="button" data-client-manager-toggle="'+esc(m.id)+'">'+(m.status==='active'?'إيقاف':'إعادة تفعيل')+'</button><button class="danger" type="button" data-client-manager-reset="'+esc(m.id)+'">كلمة المرور</button>')+'</div></td></tr>').join(''):'<tr><td colspan="4" class="empty">لم يُربط مدير لهذا العميل بعد.</td></tr>';
  const html='<div class="cf-client-modal"><div class="cf-client-modal-head"><div><b>مديرو العميل</b><small>'+esc(client.name)+' · '+esc(client.code)+'</small></div><span class="pill">'+managers.length+' مدير</span></div>'+
   '<div class="cf-client-manager-add"><span class="hint">يمكن ربط حساب دخول موجود أو إنشاء حساب جديد.</span><button id="cfAddClientManager" class="primary" type="button">إضافة / ربط مدير</button></div>'+
   '<div class="cf-client-manager-list"><table><thead><tr><th>المدير واسم المستخدم</th><th>الحالة</th><th>تاريخ الربط</th><th>الإجراءات</th></tr></thead><tbody>'+rows+'</tbody></table></div>'+
   '<p class="hint">إيقاف العضوية يمنع الدخول إلى مساحة العميل مع الاحتفاظ بالسجل. إعادة تعيين كلمة المرور تغيّر كلمة مرور الحساب المحدد.</p></div>';
  window.Swal.fire({html,width:850,showConfirmButton:false,showCancelButton:false,customClass:{popup:'cf-swal-popup cf-client-swal'},didOpen:()=>{
   $('cfAddClientManager').onclick=()=>{window.Swal.close();openClientManagerForm(clientId,null);};
   document.querySelectorAll('[data-client-manager-edit]').forEach(b=>b.onclick=()=>{const m=managers.find(x=>x.id===b.dataset.clientManagerEdit);if(m){window.Swal.close();openClientManagerForm(clientId,m);}});
   document.querySelectorAll('[data-client-manager-toggle]').forEach(b=>b.onclick=()=>{const m=managers.find(x=>x.id===b.dataset.clientManagerToggle);if(m){window.Swal.close();toggleClientManagerStatus(client,m);}});
   document.querySelectorAll('[data-client-manager-reset]').forEach(b=>b.onclick=()=>{const m=managers.find(x=>x.id===b.dataset.clientManagerReset);if(m){window.Swal.close();resetClientManagerPassword(client,m);}});
  }});
 }
 function openClientManagerForm(clientId,manager=null){
  const client=clientById(clientId);if(!client)return notify('تعذر العثور على العميل.',true);
  const edit=!!manager;
  const html='<div class="cf-client-modal"><div class="cf-client-modal-head"><div><b>'+(edit?'تعديل بيانات المدير':'إضافة أو ربط مدير عميل')+'</b><small>'+esc(client.name)+' · '+esc(client.code)+'</small></div></div>'+
   '<form id="cfClientManagerForm" class="fields" autocomplete="off">'+
   '<div class="field full"><label for="cfManagerName">الاسم الظاهر *</label><input id="cfManagerName" required minlength="2" maxlength="120" value="'+esc(manager?.display_name||'')+'"></div>'+
   '<div class="field"><label for="cfManagerUsername">اسم المستخدم *</label><input id="cfManagerUsername" required minlength="2" maxlength="100" value="'+esc(manager?.username||'')+'"></div>'+
   (edit?'<div class="field"><label>حالة العضوية</label><input value="'+esc(clientStatusLabel(manager.status))+'" disabled></div>':'<div class="field"><label for="cfManagerEmail">البريد الإلكتروني *</label><input id="cfManagerEmail" required type="email" maxlength="254" autocomplete="off" placeholder="name@company.com"></div>'+
    '<div class="field full"><label for="cfManagerPassword">كلمة المرور الأولية (للحساب الجديد فقط)</label><input id="cfManagerPassword" type="password" minlength="10" autocomplete="new-password" placeholder="اتركها فارغة عند ربط حساب موجود"><small class="hint">الحساب الموجود يجب أن يكون مؤكداً؛ لن تتغير كلمة مروره.</small></div>')+
   '<div class="field full actions"><button id="cfManagerCancel" class="soft" type="button">إلغاء</button><button class="primary" type="submit">'+(edit?'حفظ بيانات المدير':'إنشاء / ربط المدير')+'</button></div></form></div>';
  window.Swal.fire({html,width:700,showConfirmButton:false,showCancelButton:false,allowOutsideClick:false,customClass:{popup:'cf-swal-popup cf-client-swal'},didOpen:()=>{
   $('cfManagerCancel').onclick=()=>window.Swal.close();
   $('cfClientManagerForm').addEventListener('submit',async e=>{
    e.preventDefault();const form=e.currentTarget;setBusy(form,true);
    try{
     const displayName=$('cfManagerName').value.trim(),username=$('cfManagerUsername').value.trim();
     if(displayName.length<2||username.length<2)throw new Error('أدخل اسماً واسم مستخدم صالحين.');
     if(edit){
      const result=await db.from('count_client_members').update({display_name:displayName,username}).eq('id',manager.id).eq('client_id',clientId);
      if(result.error)throw result.error;
      const auditError=await writeClientAudit(clientId,'client_manager.updated','client_member',manager.id,{changed_fields:['display_name','username']});
      window.Swal.close();await loadClients();notify('تم تحديث بيانات مدير العميل.');if(auditError)notify('تم التحديث، لكن تعذر تسجيل حدث التدقيق.',true);
     }else{
      const email=$('cfManagerEmail').value.trim().toLowerCase(),password=$('cfManagerPassword').value;
      if(!email)throw new Error('البريد الإلكتروني مطلوب.');
      const {data,error}=await db.functions.invoke('counting-provision-member',{body:{action:'create_client_admin',client_id:clientId,email,password,display_name:displayName,username}});
      if(error)throw error;if(!data?.ok)throw new Error(data?.error||'تعذر إنشاء أو ربط مدير العميل.');
      window.Swal.close();await loadClients();
      notify(data.membership_reused?'الحساب مرتبط بالفعل بهذا العميل.':data.account_reused?'تم ربط الحساب الموجود دون تغيير كلمة مروره.':'تم إنشاء حساب مدير العميل وربطه بنجاح.');
     }
     openClientManagers(clientId);
    }catch(error){fail(edit?'تعذر تحديث مدير العميل':'تعذر إنشاء / ربط مدير العميل',error);}
    finally{setBusy(form,false);}
   });
  }});
 }
 async function toggleClientManagerStatus(client,manager){
  if(!state.platformOwner||manager.status==='removed')return;
  const next=manager.status==='active'?'paused':'active';
  if(!await confirmAction(next==='paused'?'سيتم إيقاف دخول المدير إلى مساحة هذا العميل مع الاحتفاظ بعضويته وسجلها.':'سيتم إعادة تفعيل عضوية المدير في مساحة العميل. هل تريد المتابعة؟',{title:next==='paused'?'إيقاف مدير العميل':'إعادة تفعيل مدير العميل',confirmText:next==='paused'?'إيقاف العضوية':'إعادة التفعيل'}))return;
  const {error}=await db.from('count_client_members').update({status:next}).eq('id',manager.id).eq('client_id',client.id);
  if(error)return fail('تعذر تغيير حالة مدير العميل',error);
  const auditError=await writeClientAudit(client.id,next==='paused'?'client_manager.paused':'client_manager.reactivated','client_member',manager.id,{previous_status:manager.status,status:next});
  await loadClients();notify(next==='paused'?'تم إيقاف عضوية المدير دون حذفها.':'تمت إعادة تفعيل عضوية المدير.');
  if(auditError)notify('تم تغيير الحالة، لكن تعذر تسجيل حدث التدقيق.',true);
  openClientManagers(client.id);
 }
 async function resetClientManagerPassword(client,manager){
  const result=await window.Swal.fire({title:'إعادة تعيين كلمة المرور',text:'سيتم تغيير كلمة مرور حساب الدخول المرتبط بالمدير؛ لن يتغير البريد أو اسم المستخدم.',input:'password',inputLabel:'كلمة المرور الجديدة',inputAttributes:{autocomplete:'new-password',minlength:'10',maxlength:'128'},showCancelButton:true,confirmButtonText:'تغيير كلمة المرور',cancelButtonText:'إلغاء',reverseButtons:true,focusCancel:true,customClass:{popup:'cf-swal-popup'},inputValidator:value=>String(value||'').length<10?'كلمة المرور يجب ألا تقل عن 10 أحرف.':undefined});
  if(!result.isConfirmed)return;
  try{
   const {data,error}=await db.functions.invoke('counting-provision-member',{body:{action:'reset_password',member_type:'client',client_id:client.id,member_id:manager.id,new_password:String(result.value||'')}});
   if(error)throw error;if(!data?.ok)throw new Error(data?.error||'تعذر إعادة تعيين كلمة المرور.');
   notify('تم تغيير كلمة مرور مدير العميل بنجاح.');
  }catch(error){fail('تعذر إعادة تعيين كلمة المرور',error);}
 }
 function bindClientDirectoryEvents(){
  $('clientAdd').onclick=()=>openClientModal(null);
  $('clientRefresh').onclick=()=>Promise.all([loadClientDirectorySummary(),loadClientDirectory()]).catch(e=>fail('تعذر تحديث دليل العملاء',e));
  $('clientStatusFilter').onchange=()=>{state.clientDirectoryPage=1;loadClientDirectory().catch(e=>fail('تعذر تطبيق حالة العميل',e));};
  $('clientSearch').oninput=()=>{clearTimeout(state.clientSearchTimer);state.clientSearchTimer=setTimeout(()=>{state.clientDirectoryPage=1;loadClientDirectory().catch(e=>fail('تعذر البحث في العملاء',e));},260);};
  $('clientClearFilters').onclick=()=>{$('clientSearch').value='';$('clientStatusFilter').value='all';state.clientDirectoryPage=1;loadClientDirectory().catch(e=>fail('تعذر مسح المرشحات',e));};
 }
```

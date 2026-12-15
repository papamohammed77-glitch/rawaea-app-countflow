# Section 6: Team Members, Accounts and Role Rendering

**Line Range:** Lines 1501 to 1800 (Total: 300 lines)
**Purpose:** Implements account, membership, and role presentation and the related account editing and status workflows.
**Contents:**
- Membership and account rendering/edit flows: `renderMembers`, `saveAccountRole`, `openAccountEditDialog`, `changeAccountStatus`, and `openAccountPasswordDialog`.
- Role rendering and labels: `roleName` and `renderRoles`.
- Account editor fields include `cfEditAccountName`, `cfEditMemberName`, and `cfEditMemberUsername`.

---

## Verbatim Code

```text
1501 |   const activeMemberships=assignments.filter(p=>p.membership_status==='active');
1502 |   const associations=assignments.length?assignments.map(p=>'<div><b>'+esc(p.project_name||'تكليف')+'</b><span class="sub">'+esc(p.project_code||'')+' · '+esc(p.membership_status==='active'?'عضوية نشطة':p.membership_status==='paused'?'عضوية متوقفة':'عضوية')+' · '+Number(p.operation_count||0)+' عملية</span></div>').join(''):'<span class="muted">حساب مستقل غير مرتبط بأي تكليف؛ لا يملك وصولاً تشغيلياً للتطبيقات حتى إنشاء عضوية مشروع.</span>';
1503 |   const defaultRole=state.roles.find(r=>r.id===account.role_id);
1504 |   const supervisorEntryOnly=account.status==='active'&&defaultRole?.is_active&&defaultRole.scope==='project'&&defaultRole.client_id===null&&state.rolePermissions.get(defaultRole.id)?.has('app.supervisor.access');
1505 |   const appAccessDisplay=account.status==='active'&&(activeMemberships.length||supervisorEntryOnly)
1506 |    ?(accountAppLinks(account))
1507 |    :'<span class="muted">'+(account.status==='active'?'لا يوجد دخول تشغيلي: اربط الحساب بعضوية مشروع نشطة أولاً.':'الحساب متوقف؛ لا يتاح دخول التطبيقات.')+'</span>';
1508 |   const roleCell=account.user_id!==state.user?.id&&globalRoles.length
1509 |    ?'<div class="cf-inline-actions"><select data-account-role="'+esc(account.user_id)+'"><option value="" '+(!account.role_id?'selected':'')+'>اختر الدور الافتراضي</option>'+globalRoles.map(r=>'<option value="'+esc(r.id)+'" '+(r.id===account.role_id?'selected':'')+'>'+esc(r.name)+'</option>').join('')+'</select><button type="button" class="soft" data-save-account-role="'+esc(account.user_id)+'" disabled>حفظ الدور</button></div>'
1510 |    :esc(account.role_name||assignments[0]?.membership_role_name||'—');
1511 |   const actions=account.user_id===state.user?.id?'الحساب الحالي':'<div class="cf-inline-actions"><button type="button" class="soft" data-account-edit="'+esc(account.user_id)+'">تعديل الاسم</button><button type="button" class="soft" data-account-attach="'+esc(account.user_id)+'">ربط بتكليف</button><button type="button" class="soft" data-account-password="'+esc(account.user_id)+'">كلمة المرور</button><button type="button" class="'+(account.status==='active'?'danger':'soft')+'" data-account-status="'+esc(account.user_id)+'">'+(account.status==='active'?'إيقاف الحساب':'استئناف الحساب')+'</button></div>';
1512 |   return '<tr><td><b>'+esc(account.display_name)+'</b></td><td>'+esc(account.email||'—')+'</td><td>'+roleCell+'</td><td>'+appAccessDisplay+'</td><td>'+associations+'</td><td>'+statusPill(account.status)+'</td><td>'+actions+'</td></tr>';
1513 |  }).join('')+'</tbody></table>':'<div class="empty">لا توجد حسابات مستخدمين تطابق البحث أو المرشحات. إنشاء الحساب لا يتطلب وجود عميل أو عملية.</div>';
1514 |  $('memberTable').querySelectorAll('[data-account-role]').forEach(select=>{
1515 |   const save=$('memberTable').querySelector('[data-save-account-role="'+select.dataset.accountRole+'"]');
1516 |   select.onchange=()=>{if(save)save.disabled=!select.value||select.value===(all.find(x=>x.user_id===select.dataset.accountRole)?.role_id||'');};
1517 |  });
1518 |  $('memberTable').querySelectorAll('[data-save-account-role]').forEach(b=>b.onclick=()=>saveAccountRole(b.dataset.saveAccountRole));
1519 |  $('memberTable').querySelectorAll('[data-account-edit]').forEach(b=>b.onclick=()=>openAccountEditDialog(b.dataset.accountEdit));
1520 |  $('memberTable').querySelectorAll('[data-account-attach]').forEach(b=>b.onclick=()=>openMemberCreateDialog(b.dataset.accountAttach).catch(error=>fail('تعذر ربط الحساب بالتكليف',error)));
1521 |  $('memberTable').querySelectorAll('[data-account-password]').forEach(b=>b.onclick=()=>openAccountPasswordDialog(b.dataset.accountPassword));
1522 |  $('memberTable').querySelectorAll('[data-account-status]').forEach(b=>b.onclick=()=>changeAccountStatus(b.dataset.accountStatus));
1523 | }
1524 | function renderMembers(){
1525 |  if(state.platformOwner){renderAccountDirectory();return;}
1526 |  const all=state.allMembers||[],q=$('memberSearch')?.value.trim().toLowerCase()||'',projectFilter=$('memberProjectFilter')?.value||'',statusFilter=$('memberStatusFilter')?.value||'';
1527 |  $('memberTotalCount').textContent=all.length;$('memberActiveCount').textContent=all.filter(x=>x.status==='active').length;$('memberPausedCount').textContent=all.filter(x=>x.status==='paused').length;$('memberCustomCount').textContent=all.filter(x=>x.role==='custom').length;
1528 |  const rows=all.filter(x=>{const p=state.projects.find(v=>v.id===x.project_id);return [x.display_name,x.email,x.username,x.role,x.role_name,p?.name,p?.code].some(v=>String(v||'').toLowerCase().includes(q))&&(!projectFilter||x.project_id===projectFilter)&&(!statusFilter||x.status===statusFilter);});
1529 |  const apps=x=>accountAppLinks({application_permissions:x.application_permissions||[]});
1530 |  $('memberTable').innerHTML=rows.length?'<table><thead><tr><th>الاسم</th><th>البريد الإلكتروني</th><th>الدور</th><th>التطبيقات المسموحة</th><th>الحالة</th><th>إدارة العضوية</th></tr></thead><tbody>'+rows.map(x=>{const p=state.projects.find(v=>v.id===x.project_id),self=state.user?.id===x.user_id,manage=Boolean(state.memberManageProjects?.has(x.project_id)&&!self&&x.status!=='removed'),allowed=state.roles.filter(r=>r.scope==='project'&&r.is_active&&(r.is_system||r.client_id===p?.client_id));const roleCell=manage&&allowed.length?'<div class="cf-inline-actions"><select id="roleSelect-'+x.id+'" data-member-role="'+x.id+'">'+allowed.map(r=>'<option value="'+esc(r.id)+'" '+(r.id===x.role_id?'selected':'')+'>'+esc(r.name)+'</option>').join('')+'</select><button type="button" class="soft" data-save-member-role="'+x.id+'">حفظ الدور</button></div>':esc(x.role_name||roleName(x.role,x.role_id));const actions=self?'الحساب الحالي':x.status==='removed'?'عضوية مسحوبة':manage?'<div class="cf-inline-actions"><button type="button" class="soft" data-member-edit="'+x.id+'">تعديل</button><button type="button" class="soft" data-member-reset-password="'+x.id+'">كلمة المرور</button><button type="button" class="'+(x.status==='active'?'danger':'soft')+'" data-member-state="'+x.id+'">'+(x.status==='active'?'إيقاف':'استئناف')+'</button></div>':'—';return '<tr><td><b>'+esc(x.display_name)+'</b></td><td>'+esc(x.email||'—')+'</td><td>'+roleCell+'</td><td>'+apps(x)+'</td><td>'+statusPill(x.status)+'</td><td>'+actions+'</td></tr>';}).join('')+'</tbody></table>':'<div class="empty">لا توجد عضويات ضمن نطاق الصلاحيات الحالي.</div>';
1531 |  $('memberTable').querySelectorAll('[data-member-state]').forEach(b=>b.onclick=()=>changeMemberStatus(b.dataset.memberState));$('memberTable').querySelectorAll('[data-save-member-role]').forEach(b=>b.onclick=()=>saveMemberRole(b.dataset.saveMemberRole));$('memberTable').querySelectorAll('[data-member-reset-password]').forEach(b=>b.onclick=()=>openMemberPasswordDialog(b.dataset.memberResetPassword));$('memberTable').querySelectorAll('[data-member-edit]').forEach(b=>b.onclick=()=>openMemberEditDialog(b.dataset.memberEdit));
1532 | }
1533 | async function saveAccountRole(userId){
1534 |  const account=(state.allAccounts||[]).find(x=>x.user_id===userId),select=$('memberTable').querySelector('[data-account-role="'+userId+'"]');
1535 |  if(!account||!select||!select.value||userId===state.user?.id)return notify('اختر دوراً عاماً صالحاً قبل الحفظ.',true);
1536 |  try{
1537 |   const {data,error}=await db.rpc('count_set_user_default_role',{p_user_id:userId,p_role_id:select.value});
1538 |   if(error){const message=String(error.message||'');if(message.includes('CANNOT_REMOVE_LAST_ACTIVE_PROJECT_SUPERVISOR'))throw new Error('لا يمكن تغيير الدور لأن المستخدم هو آخر مشرف نشط في أحد التكليفات.');throw error;}
1539 |   notify('تم حفظ الدور الافتراضي للحساب. أدوار عضوياته تظل مستقلة حسب كل تكليف.');
1540 |   await loadGlobalOperations();
1541 |  }catch(error){fail('تعذر حفظ دور الحساب',error);}
1542 | }
1543 | async function openAccountEditDialog(userId){
1544 |  const account=(state.allAccounts||[]).find(x=>x.user_id===userId);
1545 |  if(!account||userId===state.user?.id)return notify('لا يمكن تعديل هذا الحساب من هذه الشاشة.',true);
1546 |  const result=await window.Swal.fire({title:'تعديل بيانات الحساب',html:'<label>الاسم</label><input id="cfEditAccountName" class="swal2-input" value="'+esc(account.display_name||'')+'"><p>البريد الإلكتروني: '+esc(account.email||'—')+' — تغييره يتطلب تحققاً مستقلاً.</p>',showCancelButton:true,confirmButtonText:'حفظ',cancelButtonText:'إلغاء',preConfirm:()=>{const displayName=$('cfEditAccountName').value.trim();if(displayName.length<2){window.Swal.showValidationMessage('أدخل اسماً صحيحاً.');return false;}return displayName;}});
1547 |  if(!result.isConfirmed||!result.value)return;
1548 |  try{const {error}=await db.rpc('count_update_user_account',{p_user_id:userId,p_display_name:result.value});if(error)throw error;notify('تم تحديث بيانات الحساب');await loadGlobalOperations();}catch(error){fail('تعذر تحديث بيانات الحساب',error);}
1549 | }
1550 | async function changeAccountStatus(userId){
1551 |  const account=(state.allAccounts||[]).find(x=>x.user_id===userId);
1552 |  if(!account||userId===state.user?.id)return notify('لا يمكن تغيير حالة هذا الحساب.',true);
1553 |  const next=account.status==='active'?'paused':'active';
1554 |  if(!await confirmAction(next==='paused'?'سيتم إيقاف حساب المستخدم في CountFlow وجميع التطبيقات. هل تريد المتابعة؟':'سيتم استئناف حساب المستخدم. هل تريد المتابعة؟',{title:'تأكيد حالة الحساب'}))return;
1555 |  try{
1556 |   const {data,error}=await db.functions.invoke('counting-provision-member',{body:{action:'set_account_status',user_id:userId,status:next}});
1557 |   if(error)throw error;if(!data?.ok)throw new Error(data?.error||'تعذر تحديث حالة الحساب.');
1558 |   notify(next==='paused'?'تم إيقاف الحساب.':'تم استئناف الحساب.');await loadGlobalOperations();
1559 |  }catch(error){fail('تعذر تحديث حالة الحساب',error);}
1560 | }
1561 | let accountPasswordUserId=null;
1562 | async function openAccountPasswordDialog(userId){
1563 |  const account=(state.allAccounts||[]).find(x=>x.user_id===userId);
1564 |  if(!account||userId===state.user?.id)return notify('لا يمكن تغيير كلمة مرور هذا الحساب.',true);
1565 |  accountPasswordUserId=userId;$('memberPasswordForm').reset();
1566 |  $('memberPasswordTarget').textContent='الحساب: '+account.display_name+' · '+account.email;
1567 |  $('memberPasswordStatus').textContent='سيتم تسجيل العملية في سجل تدقيق الحساب.';
1568 |  $('memberPasswordModal').classList.remove('hidden');$('memberNewPassword').focus();
1569 | }
1570 | function roleName(r,id=null){return state.roleMap.get(id)?.name||(state.allMembers||[]).find(x=>x.role_id===id)?.role_name||({supervisor:'مشرف الجرد',counter:'مسؤول الجرد',auditor:'مراقب / مراجع',custom:'دور مخصص'})[r]||'عضو';}
1571 | function renderRoles(){renderCustomRoles();}
1572 | async function reloadMemberViews(projectId){
1573 |  await loadGlobalOperations();
1574 |  if(state.project?.id===projectId)await loadProjectData();
1575 | }
1576 | async function saveMemberRole(memberId){
1577 |  const member=(state.allMembers||[]).find(x=>x.id===memberId),select=$('memberTable').querySelector('[data-member-role="'+memberId+'"]');
1578 |  if(!member||!select)return notify('تعذر العثور على العضوية أو قائمة الأدوار.',true);
1579 |  if(!state.memberManageProjects?.has(member.project_id))return notify('لا تملك صلاحية إدارة فريق هذا المشروع.',true);
1580 |  if(member.user_id===state.user?.id)return notify('لا يمكن تغيير دور حسابك الحالي من هذه الشاشة.',true);
1581 |  const role=state.roleMap.get(select.value),project=state.projects.find(p=>p.id===member.project_id);
1582 |  if(!role||role.scope!=='project'||!role.is_active||(!role.is_system&&role.client_id!==project?.client_id))return notify('الدور المحدد غير صالح لهذا المشروع أو العميل.',true);
1583 |  if(role.id===member.role_id)return notify('الدور المحدد هو الدور الحالي بالفعل.');
1584 |  if(!await confirmAction('سيتم تغيير دور '+member.display_name+' إلى '+role.name+'؛ ستتغير صلاحياته التشغيلية وفق إعدادات الدور. هل تريد المتابعة؟',{title:'تغيير دور العضوية',confirmText:'حفظ الدور'}))return;
1585 |  try{
1586 |   const {data,error}=await db.rpc('count_update_project_member_role',{p_member_id:member.id,p_role_id:role.id});
1587 |   if(error){if(String(error.message||'').includes('CANNOT_REMOVE_LAST_ACTIVE_PROJECT_SUPERVISOR'))throw new Error('لا يمكن خفض دور آخر مشرف نشط في هذا التكليف.');throw error;}
1588 |   notify('تم تحديث دور العضوية.');await reloadMemberViews(member.project_id);
1589 |  }catch(err){fail('تعذر تغيير دور العضوية',err);}
1590 | }
1591 | 
1592 | async function changeMemberStatus(memberId){
1593 |  const m=(state.allMembers||[]).find(x=>x.id===memberId);if(!m||m.user_id===state.user?.id)return notify('لا يمكن تغيير حالة هذا الحساب.',true);if(!state.memberManageProjects?.has(m.project_id))return notify('لا تملك صلاحية إدارة هذا التكليف.',true);if(!['active','paused'].includes(m.status))return;
1594 |  const next=m.status==='active'?'paused':'active';if(!await confirmAction(next==='paused'?'سيتم إيقاف العضوية مؤقتاً. هل تريد المتابعة؟':'سيتم استئناف العضوية. هل تريد المتابعة؟',{title:'تأكيد حالة العضوية'}))return;
1595 |  try{const {data,error}=await db.functions.invoke('counting-provision-member',{body:{action:'set_status',project_id:m.project_id,member_id:m.id,status:next}});if(error){let code='';try{code=(await error.context?.clone?.().json())?.error||'';}catch(_){}if(code==='LAST_ACTIVE_PROJECT_SUPERVISOR')throw new Error('لا يمكن إيقاف آخر مسؤول نشط لهذا التكليف.');throw error;}if(!data?.ok)throw new Error(data?.error||'تعذر تغيير الحالة.');notify('تم تحديث حالة العضوية.');await reloadMemberViews(m.project_id);}catch(error){fail('تعذر تحديث حالة العضوية',error);}
1596 | }
1597 | async function openMemberEditDialog(memberId){const m=(state.allMembers||[]).find(x=>x.id===memberId);if(!m||m.user_id===state.user?.id||!state.memberManageProjects?.has(m.project_id))return notify('لا تملك صلاحية تعديل هذا المستخدم.',true);const result=await window.Swal.fire({title:'تعديل بيانات المستخدم',html:'<label>الاسم</label><input id="cfEditMemberName" class="swal2-input" value="'+esc(m.display_name||'')+'"><label>اسم الدخول الداخلي</label><input id="cfEditMemberUsername" class="swal2-input" value="'+esc(m.username||'')+'"><p>البريد: '+esc(m.email||'—')+' (تغييره يتطلب تحققاً مستقلاً)</p>',showCancelButton:true,confirmButtonText:'حفظ',cancelButtonText:'إلغاء',preConfirm:()=>{const display_name=$('cfEditMemberName').value.trim(),username=$('cfEditMemberUsername').value.trim();if(!display_name||!username){window.Swal.showValidationMessage('أدخل الاسم واسم الدخول.');return false;}return {display_name,username};}});if(!result.isConfirmed||!result.value)return;try{const {error}=await db.from('count_members').update(result.value).eq('id',m.id).eq('project_id',m.project_id);if(error)throw error;notify('تم حفظ بيانات المستخدم.');await reloadMemberViews(m.project_id);}catch(error){fail('تعذر تعديل بيانات المستخدم',error);}}
1598 | const productImportFields=[
1599 |  {key:'sku',label:'كود الصنف SKU',aliases:['sku','code','item_code','product_code','كود الصنف','كود','رمز الصنف']},
1600 |  {key:'barcode',label:'الباركود',aliases:['barcode','bar_code','ean','upc','باركود','الباركود']},
1601 |  {key:'name',label:'اسم الصنف',aliases:['name','item_name','product_name','اسم الصنف','الصنف','الاسم']},
1602 |  {key:'category',label:'الفئة / التصنيف',aliases:['category','group','الفئة','التصنيف']},
1603 |  {key:'base_unit',label:'الوحدة الأساسية (مطلوبة للصنف الجديد)',aliases:['base_unit','unit','uom','الوحدة','وحدة القياس']},
1604 |  {key:'units',label:'الوحدات والتحويلات',aliases:['units','unit_options','الوحدات']},
1605 |  {key:'unit_class',label:'فئة وحدة القياس',aliases:['unit_class','measurement_class','فئة الوحدة','نوع القياس']},
1606 |  {key:'decimal_precision',label:'دقة الكمية',aliases:['decimal_precision','quantity_precision','دقة الكمية','المنازل العشرية']},
1607 |  {key:'expected_qty',label:'الكمية الدفترية المرجعية (تتطلب جلسة)',aliases:['expected_qty','expected_quantity','book_qty','الكمية الدفترية','الرصيد الدفتري']},
1608 |  {key:'location_code',label:'كود الموقع (يتطلب جلسة)',aliases:['location_code','location','bin','shelf','الموقع','كود الموقع']},
1609 |  {key:'image_url',label:'رابط الصورة HTTPS',aliases:['image_url','image','photo','رابط الصورة']},
1610 |  {key:'purchase_unit_cost',label:'سعر شراء الوحدة (اختياري)',aliases:['purchase_unit_cost','purchase_price','unit_cost','price','سعر الشراء','سعر الشراء للوحدة']},
1611 |  {key:'currency_code',label:'العملة',aliases:['currency_code','currency','العملة','عملة السعر']},
1612 |  {key:'purchase_unit',label:'وحدة الشراء',aliases:['purchase_unit','purchase_uom','unit_of_purchase','وحدة الشراء','وحدة سعر الشراء']},
1613 |  {key:'unit_factor_to_base',label:'معامل التحويل للوحدة الأساسية',aliases:['unit_factor_to_base','purchase_unit_factor_to_base','conversion_factor_to_base','معامل التحويل للوحدة الأساسية']},
1614 |  {key:'cost_source_type',label:'نوع مصدر السعر',aliases:['cost_source_type','price_source','source_type','مصدر السعر']},
1615 |  {key:'cost_source_reference',label:'مرجع مصدر السعر',aliases:['cost_source_reference','invoice_reference','price_reference','مرجع السعر']},
1616 |  {key:'cost_source_date',label:'تاريخ السعر',aliases:['cost_source_date','price_date','تاريخ السعر']}
1617 | ];
1618 | function guessProductImportHeader(headers,key){
1619 |  const field=productImportFields.find(x=>x.key===key);
1620 |  return headers.find(h=>field.aliases.includes(String(h).trim().toLowerCase()))||'';
1621 | }
1622 | function zipRead16(view,offset){return view.getUint16(offset,true);}
1623 | function zipRead32(view,offset){return view.getUint32(offset,true);}
1624 | async function openXlsxZip(file){
1625 |  if(!file||typeof file.slice!=='function'||!file.stream)throw new Error('المتصفح لا يدعم قراءة ملفات Excel المتدفقة.');
1626 |  if(file.size>256*1024*1024)throw new Error('حجم ملف XLSX يتجاوز الحد الآمن 256MB. قسّم الملف إلى أجزاء أصغر.');
1627 |  const tailSize=Math.min(file.size,65557),tail=new Uint8Array(await file.slice(file.size-tailSize).arrayBuffer()),tailView=new DataView(tail.buffer,tail.byteOffset,tail.byteLength);
1628 |  let eocd=-1;for(let i=tail.length-22;i>=0;i--){if(zipRead32(tailView,i)===0x06054b50){eocd=i;break;}}
1629 |  if(eocd<0)throw new Error('ملف XLSX غير صالح أو لا يحتوي على ZIP directory.');
1630 |  if(zipRead16(tailView,eocd+4)!==0||zipRead16(tailView,eocd+6)!==0)throw new Error('ملفات Excel متعددة الأقراص غير مدعومة.');
1631 |  const entries=zipRead16(tailView,eocd+10),entriesOnDisk=zipRead16(tailView,eocd+8),directorySize=zipRead32(tailView,eocd+12),directoryOffset=zipRead32(tailView,eocd+16),commentLength=zipRead16(tailView,eocd+20);
1632 |  const eocdAbsolute=file.size-tailSize+eocd;
1633 |  if(entries!==entriesOnDisk||entries===0xffff||directorySize===0xffffffff||directoryOffset===0xffffffff||eocd+22+commentLength!==tail.length)throw new Error('صيغة XLSX ZIP64 أو بنية أرشيف غير مدعومة.');
1634 |  if(entries>10000||directorySize>32*1024*1024||directoryOffset+directorySize>eocdAbsolute)throw new Error('بيانات فهرس XLSX تتجاوز الحدود الآمنة.');
1635 |  const directory=new Uint8Array(await file.slice(directoryOffset,directoryOffset+directorySize).arrayBuffer()),view=new DataView(directory.buffer,directory.byteOffset,directory.byteLength),map=new Map();let offset=0;
1636 |  for(let i=0;i<entries;i++){
1637 |   if(offset+46>directory.length||zipRead32(view,offset)!==0x02014b50)throw new Error('فهرس XLSX المركزي تالف.');
1638 |   const flags=zipRead16(view,offset+8),method=zipRead16(view,offset+10),crc32=zipRead32(view,offset+16),compressedSize=zipRead32(view,offset+20),uncompressedSize=zipRead32(view,offset+24),nameLength=zipRead16(view,offset+28),extraLength=zipRead16(view,offset+30),comment=zipRead16(view,offset+32),disk=zipRead16(view,offset+34),localOffset=zipRead32(view,offset+42);
1639 |   if(disk!==0||(flags&1)||(flags&0x40)||![0,8].includes(method)||compressedSize===0xffffffff||uncompressedSize===0xffffffff||localOffset===0xffffffff)throw new Error('ملف XLSX يحتوي على تشفير أو ضغط أو امتداد ZIP غير مدعوم.');
1640 |   if(offset+46+nameLength+extraLength+comment>directory.length)throw new Error('بيانات اسم ملف داخل XLSX غير مكتملة.');
1641 |   const name=new TextDecoder('utf-8').decode(directory.slice(offset+46,offset+46+nameLength)).replace(/\\/g,'/');
1642 |   if(name.startsWith('/')||name.split('/').includes('..'))throw new Error('مسار داخلي غير صالح في ملف XLSX.');
1643 |   if(map.has(name))throw new Error('أرشيف XLSX يحتوي على اسم عنصر مكرر.');
1644 |   map.set(name,{name,flags,method,crc32,compressedSize,uncompressedSize,localOffset});
1645 |   offset+=46+nameLength+extraLength+comment;
1646 |  }
1647 |  if(offset!==directory.length)throw new Error('حجم فهرس ZIP لا يطابق عدد عناصر XLSX.');
1648 |  if(!map.has('xl/workbook.xml'))throw new Error('لم يتم العثور على xl/workbook.xml؛ الملف ليس XLSX صالحاً.');
1649 |  return map;
1650 | }
1651 | const xlsxCrcTable=(()=>{const table=new Uint32Array(256);for(let n=0;n<256;n++){let c=n;for(let k=0;k<8;k++)c=(c&1)?(0xedb88320^(c>>>1)):(c>>>1);table[n]=c>>>0;}return table;})();
1652 | async function streamZipEntry(file,entry,maxBytes,onChunk){
1653 |  if(!entry)throw new Error('عنصر مطلوب غير موجود داخل ملف XLSX.');
1654 |  if(entry.uncompressedSize>maxBytes)throw new Error('ورقة Excel أو جدول النصوص يتجاوز حد القراءة الآمن ('+Math.round(maxBytes/1024/1024)+'MB). قسّم الملف.');
1655 |  const header=new DataView(await file.slice(entry.localOffset,entry.localOffset+30).arrayBuffer());
1656 |  if(header.byteLength<30||zipRead32(header,0)!==0x04034b50)throw new Error('رأس عنصر XLSX المحلي غير صالح.');
1657 |  const nameLength=zipRead16(header,26),extraLength=zipRead16(header,28),dataStart=entry.localOffset+30+nameLength+extraLength,dataEnd=dataStart+entry.compressedSize;
1658 |  if(dataEnd>file.size)throw new Error('بيانات عنصر XLSX تتجاوز نهاية الملف.');
1659 |  let stream=file.slice(dataStart,dataEnd).stream();
1660 |  if(entry.method===8){
1661 |   if(typeof DecompressionStream!=='function')throw new Error('هذا المتصفح لا يدعم فك ضغط XLSX المتدفق. استخدم متصفحاً حديثاً أو صدّر الملف CSV.');
1662 |   try{stream=stream.pipeThrough(new DecompressionStream('deflate-raw'));}catch(e){throw new Error('تعذر تهيئة فك ضغط XLSX المتدفق: '+(e?.message||e));}
1663 |  }
1664 |  const reader=stream.getReader();let total=0,crc=0xffffffff;
1665 |  try{
1666 |   while(true){
1667 |    const {value,done}=await reader.read();if(done)break;if(!value)continue;
1668 |    total+=value.byteLength;if(total>maxBytes||total>entry.uncompressedSize){await reader.cancel();throw new Error('حجم المحتوى المفكوك في XLSX يتجاوز الحدود المعلنة.');}
1669 |    for(let i=0;i<value.length;i++)crc=xlsxCrcTable[(crc^value[i])&255]^(crc>>>8);
1670 |    await onChunk(value);
1671 |   }
1672 |  }catch(error){try{await reader.cancel(error);}catch(_){}throw error;}finally{reader.releaseLock();}
1673 |  if(total!==entry.uncompressedSize)throw new Error('حجم عنصر XLSX بعد فك الضغط لا يطابق الفهرس.');
1674 |  if(((crc^0xffffffff)>>>0)!==(entry.crc32>>>0))throw new Error('فشل التحقق من سلامة CRC لبيانات XLSX.');
1675 | }
1676 | async function readXlsxEntryText(file,entry,maxBytes){
1677 |  const decoder=new TextDecoder('utf-8',{fatal:false});let text='';
1678 |  await streamZipEntry(file,entry,maxBytes,chunk=>{text+=decoder.decode(chunk,{stream:true});if(text.length>maxBytes)throw new Error('ملف XML داخل XLSX أكبر من الحد الآمن.');});
1679 |  text+=decoder.decode();return text;
1680 | }
1681 | function xmlAttr(source,name){
1682 |  const doubleQuoted=new RegExp('\\b'+name+'\\s*=\\s*"([^"]*)"','i').exec(source||'');
1683 |  if(doubleQuoted)return doubleQuoted[1];
1684 |  const singleQuoted=new RegExp("\\b"+name+"\\s*=\\s*'([^']*)'","i").exec(source||'');
1685 |  return singleQuoted?singleQuoted[1]:'';
1686 | }
1687 | function xmlText(value){return String(value??'').replace(/&#x([0-9a-f]+);/gi,(_,h)=>String.fromCodePoint(parseInt(h,16))).replace(/&#([0-9]+);/g,(_,n)=>String.fromCodePoint(parseInt(n,10))).replace(/&lt;/g,'<').replace(/&gt;/g,'>').replace(/&quot;/g,'"').replace(/&apos;/g,"'").replace(/&amp;/g,'&');}
1688 | async function streamXmlRecords(file,entry,tag,maxBytes,maxRecordBytes,onRecord){
1689 |  const decoder=new TextDecoder('utf-8',{fatal:false}),startRe=new RegExp('<'+tag+'\\b[^>]*>','i'),close='</'+tag+'>';let pending='';
1690 |  const drain=async()=>{
1691 |   while(true){
1692 |    const start=pending.search(startRe);if(start<0){pending=pending.slice(-64);return;}
1693 |    if(start>0)pending=pending.slice(start);
1694 |    const openEnd=pending.indexOf('>');if(openEnd<0)return;
1695 |    if(pending[openEnd-1]==='/'){pending=pending.slice(openEnd+1);continue;}
1696 |    const closeAt=pending.indexOf(close,openEnd+1);if(closeAt<0)return;
1697 |    const record=pending.slice(0,closeAt+close.length);pending=pending.slice(closeAt+close.length);
1698 |    if(record.length>maxRecordBytes)throw new Error('صف Excel واحد يتجاوز حد الحجم الآمن.');
1699 |    await onRecord(record);
1700 |   }
1701 |  };
1702 |  await streamZipEntry(file,entry,maxBytes,async chunk=>{pending+=decoder.decode(chunk,{stream:true});await drain();if(pending.length>maxRecordBytes+128)throw new Error('سجل XML في XLSX أكبر من الحد الآمن.');});
1703 |  pending+=decoder.decode();await drain();
1704 |  if(pending.includes('<'+tag))throw new Error('انتهى ملف XLSX داخل سجل XML غير مكتمل.');
1705 | }
1706 | function parseXlsxSharedString(record){let result='';for(const m of record.matchAll(/<t\b[^>]*>([\s\S]*?)<\/t>/g))result+=xmlText(m[1]);return result;}
1707 | function parseXlsxStyles(xml){
1708 |  const custom=new Map(),formats=/<numFmts\b[^>]*>([\s\S]*?)<\/numFmts>/i.exec(xml||'');
1709 |  for(const m of (formats?.[1]||'').matchAll(/<numFmt\b([^>]*)\/?>/gi))custom.set(Number(xmlAttr(m[1],'numFmtId')),xmlAttr(m[1],'formatCode'));
1710 |  const block=/<cellXfs\b[^>]*>([\s\S]*?)<\/cellXfs>/i.exec(xml||''),result=[],builtin=new Set([14,15,16,17,18,19,20,21,22,27,28,29,30,31,32,33,34,35,36,45,46,47,50,51,52,53,54,55,56,57,58]);
1711 |  for(const m of (block?.[1]||'').matchAll(/<xf\b([^>]*)\/?>/gi)){const id=Number(xmlAttr(m[1],'numFmtId')||0),fmt=String(custom.get(id)||'').replace(/"[^"]*"/g,'').replace(/\\./g,'').replace(/\[[^\]]*\]/g,'');result.push(builtin.has(id)||(/[ymdhs]/i.test(fmt)&&id>=164));}
1712 |  return result;
1713 | }
1714 | function excelColumnIndex(reference){const letters=/^[A-Z]+/i.exec(reference||'')?.[0]?.toUpperCase()||'';let n=0;for(const c of letters)n=n*26+c.charCodeAt(0)-64;return n?n-1:-1;}
1715 | function excelSerialDate(serial,date1904){const base=date1904?Date.UTC(1904,0,1):Date.UTC(1899,11,30),d=new Date(base+Number(serial)*86400000);return Number.isNaN(d.getTime())?'':(Number(serial)%1?d.toISOString():d.toISOString().slice(0,10));}
1716 | function xlsxCellValue(cellXml,attrs,shared,styles,date1904){
1717 |  const type=xmlAttr(attrs,'t'),style=Number(xmlAttr(attrs,'s')||0);
1718 |  if(type==='inlineStr'){let text='';for(const m of cellXml.matchAll(/<t\b[^>]*>([\s\S]*?)<\/t>/g))text+=xmlText(m[1]);return text;}
1719 |  const v=/<v\b[^>]*>([\s\S]*?)<\/v>/i.exec(cellXml)?.[1];if(v===undefined)return '';
1720 |  const raw=xmlText(v);
1721 |  if(type==='s'){const i=Number(raw);if(!Number.isInteger(i)||i<0||i>=shared.length)throw new Error('مرجع shared string غير صالح في XLSX.');return shared[i];}
1722 |  if(type==='b')return raw==='1'?'TRUE':'FALSE';
1723 |  if(type==='e'||type==='d')return raw;
1724 |  if(styles[style]&&raw!==''&&Number.isFinite(Number(raw)))return excelSerialDate(raw,date1904);
1725 |  return raw;
1726 | }
1727 | function makeUniqueXlsxHeaders(values){
1728 |  const used=new Set();return values.map((v,i)=>{const base=String(v??'').trim()||('Column '+(i+1));let name=base,n=2;while(used.has(name.toLowerCase()))name=base+' ('+(n++)+')';used.add(name.toLowerCase());return name;});
1729 | }
1730 | async function streamXlsxProductRows(file,onRow){
1731 |  const zip=await openXlsxZip(file),workbook=await readXlsxEntryText(file,zip.get('xl/workbook.xml'),4*1024*1024),rels=await readXlsxEntryText(file,zip.get('xl/_rels/workbook.xml.rels'),4*1024*1024);
1732 |  const firstSheet=/<sheet\b([^>]*)\/?>/i.exec(workbook)?.[1];if(!firstSheet)throw new Error('لا توجد ورقة عمل داخل ملف XLSX.');
1733 |  const rid=xmlAttr(firstSheet,'r:id');if(!rid)throw new Error('تعذر تحديد علاقة ورقة العمل الأولى.');
1734 |  let target='';for(const m of rels.matchAll(/<Relationship\b([^>]*)\/?>/gi)){if(xmlAttr(m[1],'Id')===rid){if(/TargetMode\s*=\s*["']External/i.test(m[1]))throw new Error('رابط خارجي لورقة العمل غير مسموح.');target=xmlAttr(m[1],'Target');break;}}
1735 |  if(!target)throw new Error('مسار ورقة العمل الأولى غير موجود في علاقات XLSX.');
1736 |  const rawTarget=target.startsWith('/')?target.slice(1):'xl/'+target,parts=[];
1737 |  for(const part of rawTarget.split('/')){if(part==='.'||!part)continue;if(part==='..'){if(!parts.length)throw new Error('مسار ورقة عمل غير آمن.');parts.pop();}else parts.push(part);}
1738 |  const sheetPath=parts.join('/'),sheet=zip.get(sheetPath);if(!sheet)throw new Error('ملف XML الخاص بورقة العمل الأولى غير موجود: '+sheetPath);
1739 |  let shared=[];const sharedEntry=zip.get('xl/sharedStrings.xml');
1740 |  if(sharedEntry){let totalChars=0;await streamXmlRecords(file,sharedEntry,'si',64*1024*1024,1024*1024,record=>{const value=parseXlsxSharedString(record);totalChars+=value.length;if(shared.length>=300000||totalChars>48*1024*1024)throw new Error('جدول النصوص المشتركة في Excel يتجاوز الحد الآمن. قسّم الملف.');shared.push(value);});}
1741 |  let styles=[];const stylesEntry=zip.get('xl/styles.xml');if(stylesEntry)styles=parseXlsxStyles(await readXlsxEntryText(file,stylesEntry,8*1024*1024));
1742 |  const date1904=/\<workbookPr\b[^>]*date1904\s*=\s*["'](?:1|true)["']/i.test(workbook);
1743 |  let headers=null,headerRowNumber=0,count=0;
1744 |  await streamXmlRecords(file,sheet,'row',384*1024*1024,2*1024*1024,async record=>{
1745 |   const rowAttrs=/<row\b([^>]*)>/i.exec(record)?.[1]||'',rowNumber=Number(xmlAttr(rowAttrs,'r'))||0,cells=new Map();let highest=-1;
1746 |   for(const m of record.matchAll(/<c\b([^>]*)>([\s\S]*?)<\/c>|<c\b([^>]*)\/>/g)){
1747 |    const attrs=m[1]||m[3]||'',body=m[2]||'',index=excelColumnIndex(xmlAttr(attrs,'r'));if(index<0)continue;
1748 |    if(index>255)throw new Error('ورقة Excel تحتوي على أكثر من 256 عموداً في سجل واحد.');
1749 |    cells.set(index,xlsxCellValue(body,attrs,shared,styles,date1904));if(index>highest)highest=index;
1750 |   }
1751 |   if(highest<0)return;
1752 |   if(!headers){headers=makeUniqueXlsxHeaders(Array.from({length:highest+1},(_,i)=>cells.get(i)??''));headerRowNumber=rowNumber||1;return;}
1753 |   const recordRow={};headers.forEach((h,i)=>recordRow[h]=cells.get(i)??'');
1754 |   if(!headers.some(h=>String(recordRow[h]??'').trim()!==''))return;
1755 |   Object.defineProperty(recordRow,'__countflowRowNumber',{value:rowNumber||headerRowNumber+count+1,enumerable:false});
1756 |   count++;if(onRow)await onRow(recordRow);
1757 |  });
1758 |  if(!headers)throw new Error('لم يتم العثور على صف عناوين في ورقة Excel الأولى.');
1759 |  return {headers,count};
1760 | }
1761 | async function parseProductImportFile(file){
1762 |  const ext=(file.name.split('.').pop()||'').toLowerCase();
1763 |  if(ext==='xlsx'){
1764 |   const sample=[],parsed=await streamXlsxProductRows(file,row=>{if(sample.length<20)sample.push(row);});
1765 |   return {rows:null,sample,count:parsed.count,headers:parsed.headers,streaming:true};
1766 |  }
1767 |  if(ext==='xls'){
1768 |   if(file.size>8*1024*1024)throw new Error('ملفات XLS الثنائية القديمة محدودة بـ8MB لتجنب استهلاك الذاكرة. احفظ الملف بصيغة XLSX ثم أعد المحاولة.');
1769 |   if(!window.XLSX)throw new Error('مكتبة قراءة ملفات XLS القديمة غير متاحة.');
1770 |   const book=XLSX.read(await file.arrayBuffer(),{type:'array',cellDates:false});
1771 |   if(!book.SheetNames?.length)throw new Error('ملف XLS لا يحتوي على أوراق عمل.');
1772 |   const rows=XLSX.utils.sheet_to_json(book.Sheets[book.SheetNames[0]],{defval:'',raw:false,blankrows:false});
1773 |   return {rows,sample:rows.slice(0,20),count:rows.length,headers:Object.keys(rows[0]||{}),streaming:false,legacyBinary:true};
1774 |  }
1775 |  if(ext==='csv'){
1776 |   if(!window.Papa)throw new Error('مكتبة قراءة CSV غير متاحة. أعد تحميل الصفحة ثم حاول مرة أخرى.');
1777 |   return await new Promise((resolve,reject)=>{
1778 |    const sample=[],headers=[];let count=0,parseErrors=0;
1779 |    Papa.parse(file,{header:true,skipEmptyLines:'greedy',dynamicTyping:false,transformHeader:x=>String(x||'').trim(),
1780 |     step:r=>{if(r.errors?.length){parseErrors+=r.errors.length;return;}const row=r.data||{};if(!Object.keys(row).some(k=>String(row[k]??'').trim()!==''))return;if(!headers.length)headers.push(...(r.meta?.fields||Object.keys(row)));count++;if(sample.length<20)sample.push(row);},
1781 |     complete:()=>resolve({rows:null,sample,count,headers,streaming:true,parseErrors}),error:reject});
1782 |   });
1783 |  }
1784 |  throw new Error('امتداد الملف غير مدعوم. استخدم XLSX أو CSV أو XLS صغيراً حتى 8MB.');
1785 | }
1786 | async function hashFileInChunks(file){
1787 |  let previous=new Uint8Array(32),offset=0;const chunkSize=1024*1024;
1788 |  while(offset<file.size){
1789 |   const part=new Uint8Array(await file.slice(offset,Math.min(file.size,offset+chunkSize)).arrayBuffer());
1790 |   const input=new Uint8Array(previous.length+part.length);input.set(previous);input.set(part,previous.length);
1791 |   previous=new Uint8Array(await crypto.subtle.digest('SHA-256',input));offset+=part.length;
1792 |  }
1793 |  return 'sha256-chain-v1:'+Array.from(previous,v=>v.toString(16).padStart(2,'0')).join('');
1794 | }
1795 | function importRowValue(row,key,mapping={}){
1796 |  const header=mapping?.[key];
1797 |  return header&&Object.prototype.hasOwnProperty.call(row,header)?row[header]:'';
1798 | }
1799 | function normalizeGlobalCatalogImportRow(row,index,sourceRowNumber=null,checksum='',mapping={},allowMissingBaseUnit=false){
1800 |  const value=key=>String(importRowValue(row,key,mapping)??'').trim();
```

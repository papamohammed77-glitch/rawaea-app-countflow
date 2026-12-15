# Section 15: Client Directory, Locations and Customer Summary

**Line Range:** Lines 4201 to 4500 (Total: 300 lines)
**Purpose:** Implements client summaries, paginated client directory behavior, and hierarchical client location management.
**Contents:**
- Client directory loading and rendering: `loadClientDirectory`.
- Hierarchical client-location editor: `openClientLocations`, `depthOf`, `renderParents`, and `resetEditor`.
- Location and paging controls include `clientPagePrev`, `clientPageNext`, `cfClientLocationsClose`, and `cfClientLocationForm`.

---

## Verbatim Code

```text
4201 |  $('clientSummaryActive').textContent=Number(active.count||0).toLocaleString('ar-EG');
4202 |  $('clientSummarySuspended').textContent=Number(suspended.count||0).toLocaleString('ar-EG');
4203 |  $('clientSummaryManagers').textContent=Number(managerRows.count||0).toLocaleString('ar-EG');
4204 | }
4205 | async function loadClientDirectory(){
4206 |  if(!state.user||!state.platformOwner)return;
4207 |  const host=$('clientList');if(!host)return;
4208 |  host.setAttribute('aria-busy','true');
4209 |  try{
4210 |   const rawTerm=$('clientSearch')?.value||'';
4211 |   const term=rawTerm.trim().replace(/[%,().]/g,' ').replace(/["'\\]/g,' ').replace(/\s+/g,' ').slice(0,80).trim();
4212 |   const status=$('clientStatusFilter')?.value||'all';
4213 |   const sortKeys=['created_at','code','name','industry','status'];const sort=sortKeys.includes(state.clientSort)?state.clientSort:'created_at';
4214 |   let managerClientIds=[];
4215 |   if(term){
4216 |    const matchedClientIds=new Set();let managerOffset=0;const managerPageSize=500;
4217 |    while(true){
4218 |     const managers=await db.from('count_client_members').select('client_id,count_roles!inner(role_key,scope)').eq('count_roles.role_key','client_admin').eq('count_roles.scope','client').or('display_name.ilike.%'+term+'%,username.ilike.%'+term+'%').order('client_id',{ascending:true}).order('id',{ascending:true}).range(managerOffset,managerOffset+managerPageSize-1);
4219 |     if(managers.error)throw managers.error;
4220 |     const managerPage=managers.data||[];for(const m of managerPage)if(m.client_id)matchedClientIds.add(m.client_id);
4221 |     if(managerPage.length<managerPageSize)break;managerOffset+=managerPageSize;
4222 |    }
4223 |    managerClientIds=[...matchedClientIds];
4224 |   }
4225 |   let q=db.from('count_clients').select('id,code,name,industry,contact_name,contact_email,contact_phone,default_timezone,default_currency,status,created_at',{count:'exact'}).order(sort,{ascending:state.clientSortAsc}).order('id',{ascending:true});
4226 |   if(status!=='all')q=q.eq('status',status);
4227 |   if(term){
4228 |    const clientFields=['name','code','industry','contact_name','contact_email','contact_phone'].map(k=>k+'.ilike.%'+term+'%').join(',');
4229 |    const filters=managerClientIds.length?[clientFields,'id.in.('+managerClientIds.join(',')+')'].join(','):clientFields;
4230 |    q=q.or(filters);
4231 |   }
4232 |   const page=Math.max(1,Number(state.clientDirectoryPage)||1),size=state.clientDirectoryPageSize||25;
4233 |   const {data,error,count}=await q.range((page-1)*size,page*size-1);if(error)throw error;
4234 |   state.clientDirectoryRows=data||[];state.clientDirectoryTotal=Number(count||0);
4235 |   const clientIds=state.clientDirectoryRows.map(c=>c.id);
4236 |   if(clientIds.length){
4237 |    const managerRows=[];let managerOffset=0;const managerPageSize=500;
4238 |    while(true){
4239 |     const m=await db.from('count_client_members').select('id,client_id,user_id,role_id,display_name,username,status,created_at,count_roles!inner(role_key,name,scope)').in('client_id',clientIds).eq('count_roles.role_key','client_admin').eq('count_roles.scope','client').order('created_at',{ascending:false}).order('id',{ascending:true}).range(managerOffset,managerOffset+managerPageSize-1);
4240 |     if(m.error)throw m.error;
4241 |     const managerPage=m.data||[];managerRows.push(...managerPage);
4242 |     if(managerPage.length<managerPageSize)break;managerOffset+=managerPageSize;
4243 |    }
4244 |    state.clientDirectoryManagers=managerRows;
4245 |   }else state.clientDirectoryManagers=[];
4246 |   const managerByClient=new Map();
4247 |   for(const m of state.clientDirectoryManagers){if(!managerByClient.has(m.client_id))managerByClient.set(m.client_id,[]);managerByClient.get(m.client_id).push(m);}
4248 |   const headers=[['code','الكود'],['name','اسم العميل'],['industry','النشاط'],['contact_name','مسؤول التواصل'],['status','الحالة'],['created_at','تاريخ التسجيل']];
4249 |   const headerHtml=headers.map(([key,label])=>'<th><button type="button" class="cf-client-sort" data-client-sort="'+key+'">'+label+(sort===key?(state.clientSortAsc?' ↑':' ↓'):' ↕')+'</button></th>').join('');
4250 |   host.innerHTML=state.clientDirectoryRows.length
4251 |    ?'<table class="cf-client-table"><thead><tr>'+headerHtml+'<th>مدير العميل</th><th>التواصل والتهيئة</th><th>إجراءات</th></tr></thead><tbody>'+state.clientDirectoryRows.map(c=>{
4252 |      const managers=managerByClient.get(c.id)||[];
4253 |      const managerHtml=managers.length?managers.map(m=>'<div><b>'+esc(m.display_name||'مدير دون اسم')+'</b><span class="sub" dir="auto">@'+esc(m.username||'—')+' · '+esc(clientStatusLabel(m.status))+'</span></div>').join(''):'<span class="pill warn">لم يُعيّن مدير</span>';
4254 |      const contact=[c.contact_email,c.contact_phone].filter(Boolean).map(esc).join('<br>');
4255 |      const actions='<div class="cf-client-row-actions"><button type="button" class="soft" data-client-edit="'+esc(c.id)+'">فتح / تعديل</button><button type="button" class="soft" data-client-locations="'+esc(c.id)+'">الفروع والمواقع</button><button type="button" class="primary" data-client-managers="'+esc(c.id)+'">المديرون ('+managers.length+')</button></div>';
4256 |      return '<tr><td><b>'+esc(c.code)+'</b></td><td><b>'+esc(c.name)+'</b><span class="sub">'+esc(c.default_currency||'EGP')+' · '+esc(c.default_timezone||'—')+'</span></td><td>'+esc(c.industry||'—')+'</td><td>'+esc(c.contact_name||'—')+'</td><td>'+clientStatusPill(c.status)+'</td><td>'+date(c.created_at)+'</td><td class="cf-client-manager-cell">'+managerHtml+'</td><td>'+(contact||'<span class="muted">غير مسجل</span>')+'</td><td>'+actions+'</td></tr>';
4257 |     }).join('')+'</tbody></table>'
4258 |    :'<div class="empty"><b>لا توجد نتائج مطابقة</b></div>';
4259 |   host.querySelectorAll('[data-client-sort]').forEach(b=>b.onclick=()=>{const key=b.dataset.clientSort;if(state.clientSort===key)state.clientSortAsc=!state.clientSortAsc;else{state.clientSort=key;state.clientSortAsc=true;}state.clientDirectoryPage=1;loadClientDirectory().catch(e=>fail('تعذر ترتيب دليل العملاء',e));});
4260 |   host.querySelectorAll('[data-client-edit]').forEach(b=>b.onclick=()=>{const c=state.clientDirectoryRows.find(x=>x.id===b.dataset.clientEdit);if(c)openClientModal(c);});
4261 |   host.querySelectorAll('[data-client-locations]').forEach(b=>b.onclick=()=>openClientLocations(b.dataset.clientLocations).catch(e=>fail('تعذر فتح فروع العميل ومواقعه',e)));
4262 |   host.querySelectorAll('[data-client-managers]').forEach(b=>b.onclick=()=>openClientManagers(b.dataset.clientManagers));
4263 |   const pages=Math.max(1,Math.ceil(state.clientDirectoryTotal/size));
4264 |   $('clientResultCount').textContent='عرض '+(state.clientDirectoryTotal?(page-1)*size+1:0)+'–'+Math.min(page*size,state.clientDirectoryTotal)+' من '+state.clientDirectoryTotal.toLocaleString('ar-EG')+' عميل';
4265 |   $('clientPagination').innerHTML='<span class="hint">الصفحة '+page+' من '+pages+' · '+size+' سجلاً في الصفحة</span><div class="actions"><button id="clientPagePrev" class="soft" type="button" '+(page<=1?'disabled':'')+'>السابق</button><button id="clientPageNext" class="soft" type="button" '+(page>=pages?'disabled':'')+'>التالي</button></div>';
4266 |   $('clientPagePrev').onclick=()=>{if(state.clientDirectoryPage>1){state.clientDirectoryPage--;loadClientDirectory().catch(e=>fail('تعذر تحميل صفحة العملاء',e));}};
4267 |   $('clientPageNext').onclick=()=>{if(state.clientDirectoryPage<pages){state.clientDirectoryPage++;loadClientDirectory().catch(e=>fail('تعذر تحميل صفحة العملاء',e));}};
4268 |  }finally{host.removeAttribute('aria-busy');}
4269 | }
4270 | async function generateNextClientCode(){
4271 |  if(!state.platformOwner)throw new Error('توليد أكواد العملاء متاح لمالك المنصة فقط.');
4272 |  const existing=new Set();let offset=0;const size=500;
4273 |  while(true){
4274 |   const {data,error}=await db.from('count_clients').select('code').order('code',{ascending:true}).range(offset,offset+size-1);
4275 |   if(error)throw error;
4276 |   const rows=data||[];
4277 |   for(const row of rows){const code=String(row.code||'').trim();if(/^CLIENT-[0-9]+$/i.test(code))existing.add(code.toUpperCase());}
4278 |   if(rows.length<size)break;offset+=size;
4279 |  }
4280 |  let max=0;
4281 |  for(const code of existing){const match=code.match(/^CLIENT-([0-9]+)$/);if(match)max=Math.max(max,Number(match[1])||0);}
4282 |  let next=max+1,candidate='';
4283 |  do{candidate='CLIENT-'+String(next++).padStart(6,'0');}while(existing.has(candidate));
4284 |  return candidate;
4285 |}
4286 |function isClientCodeUniqueConflict(error){
4287 |  if(!error||String(error.code||'')!=='23505')return false;
4288 |  const detail=[error.message,error.details,error.hint,error.constraint].filter(Boolean).join(' ').toLowerCase();
4289 |  return detail.includes('count_clients_code_uq')||detail.includes('count_clients.code')||/key\s*\(code\)/.test(detail);
4290 |}
4291 |
4292 |/* INTERNAL ENGINEERING CONTEXT — NEVER RENDER AS USER-FACING COPY.
4293 | * CountClient is the tenant boundary; its persistent workspace is count_projects.client_id.
4294 | * count_locations belongs to that workspace: branch is a root node; site/store/warehouse are
4295 | * direct branch children; departments/aisles/racks/shelves/bins remain deeper descendants.
4296 | * A task must bind to an existing branch identity and may bind only a direct child site.
4297 | * Never delete or reparent historical locations from this manager; rename only, preserving IDs.
4298 | * Branch names are unique per workspace because the compatible task RPC resolves by branch name.
4299 | * Client item import is a single client-scoped flow: file parse -> preview -> 500-row
4300 | * count_upsert_items_chunk calls -> persistent catalogue identity + client mapping. Replays
4301 | * must be idempotent. Do not expose internal RPC, Auth, database, or batch implementation notes.
4302 | */
4303 |async function openClientLocations(clientId,options={}){
4304 |  if(!state.platformOwner)return notify('إدارة فروع العملاء متاحة لمالك المنصة فقط.',true);
4305 |  const client=clientById(clientId);if(!client)return notify('تعذر العثور على العميل.',true);
4306 |  const previousProjectId=state.project?.id||null;
4307 |  const canonicalCode=('CF-CLIENT-'+String(client.code||'CLIENT').replace(/[^A-Z0-9_-]/gi,'').toUpperCase()).slice(0,40);
4308 |  const {data:workspaceRows,error:workspaceLookupError}=await db.from('count_projects').select('id,client_id,name,code,status,created_at').eq('client_id',clientId).order('created_at',{ascending:true}).order('id',{ascending:true}).limit(1000);
4309 |  if(workspaceLookupError)throw workspaceLookupError;
4310 |  const workspaces=workspaceRows||[];
4311 |  const workspace=workspaces.find(x=>x.code===canonicalCode)||(workspaces.length===1?workspaces[0]:null);
4312 |  if(workspaces.length>1&&!workspaces.some(x=>x.code===canonicalCode))throw new Error('لدى العميل أكثر من مساحة بيانات تاريخية دون مساحة أساسية معتمدة. لم يتم دمجها أو تعديلها.');
4313 |  let projectId=workspace?.id||null;
4314 |  let locations=[],renderLocationRows=()=>{};
4315 |  const canAddLocations=client.status==='active';
4316 |  const refresh=async()=>{
4317 |   locations=projectId?await loadProjectLocations(projectId):[];
4318 |   if(state.project?.id===projectId&&projectId){state.locations=locations;renderLocations();renderTaskLocationOptions();}
4319 |   renderLocationRows();
4320 |  };
4321 |  const locationTypeOptions=Object.entries({branch:'فرع',site:'موقع',store:'متجر',warehouse:'مستودع',floor:'دور',department:'قسم',zone:'منطقة',aisle:'ممر',rack:'رف تخزين',shelf:'رف',bin:'خانة',role:'موقع مخصص'}).map(([v,l])=>'<option value="'+v+'">'+l+'</option>').join('');
4322 |  const html='<div class="cf-client-location-manager" dir="rtl"><div class="cf-client-modal-head"><div><b>فروع ومواقع '+esc(client.name)+'</b><small>'+esc(client.code)+'</small></div><button id="cfClientLocationsClose" type="button" class="soft">إغلاق</button></div><div class="cf-client-location-form"><form id="cfClientLocationForm" class="fields"><input id="cfClientLocationEditId" type="hidden"><div class="field"><label for="cfClientLocationType">نوع السجل</label><select id="cfClientLocationType" '+(canAddLocations?'':'disabled')+'>'+locationTypeOptions+'</select></div><div class="field"><label for="cfClientLocationParent">يتبع</label><select id="cfClientLocationParent" '+(canAddLocations?'':'disabled')+'><option value="">مستوى العميل — فرع رئيسي</option></select></div><div class="field"><label for="cfClientLocationCode">الكود</label><input id="cfClientLocationCode" maxlength="80" dir="ltr" placeholder="يُنشأ تلقائياً عند تركه فارغاً" '+(canAddLocations?'':'disabled')+'></div><div class="field"><label for="cfClientLocationName">الاسم</label><input id="cfClientLocationName" required maxlength="150" placeholder="مثال: سيتي سنتر الإسكندرية" '+(canAddLocations?'':'disabled')+'></div><div class="field full actions"><button id="cfClientLocationCancelEdit" class="soft" type="button" hidden>إلغاء التعديل</button><button type="submit" id="cfClientLocationSave" class="primary" '+(canAddLocations?'':'disabled')+'>'+(canAddLocations?'إضافة':'العميل غير نشط؛ لا يمكن إضافة فروع')+'</button></div></form><p id="cfClientLocationFeedback" class="hint" role="status" aria-live="polite"></p></div><div class="cf-client-location-list"><div class="headrow"><h4>الفروع والمواقع المسجلة</h4><span id="cfClientLocationCount" class="hint"></span></div><div id="cfClientLocationRows" class="tablewrap" aria-live="polite"></div></div><p class="hint">التعديل يغيّر الاسم فقط ويحافظ على هوية الفرع والموقع والعمليات السابقة المرتبطة به. لا يمكن حذف أو نقل المواقع التاريخية من هذه الشاشة.</p></div>';
4323 |  window.Swal.fire({html,width:1050,showConfirmButton:false,showCancelButton:false,allowOutsideClick:false,customClass:{popup:'cf-swal-popup cf-client-swal'},didOpen:()=>{
4324 |   const type=$('cfClientLocationType'),parent=$('cfClientLocationParent'),form=$('cfClientLocationForm'),code=$('cfClientLocationCode'),name=$('cfClientLocationName'),editId=$('cfClientLocationEditId'),save=$('cfClientLocationSave'),cancel=$('cfClientLocationCancelEdit');
4325 |   const branchTypes=['site','store','warehouse'];
4326 |   const depthOf=x=>{let depth=0,current=x,guard=0;while(current?.parent_id&&guard++<12){depth++;current=locations.find(y=>y.id===current.parent_id);}return depth;};
4327 |   const renderParents=()=>{
4328 |    const kind=type.value,previous=parent.value;
4329 |    const candidates=kind==='branch'?[]:branchTypes.includes(kind)?locations.filter(x=>x.location_type==='branch'):[...locations];
4330 |    const placeholder=kind==='branch'?'مستوى العميل — فرع رئيسي':'اختر الموقع الأب';
4331 |    parent.innerHTML='<option value="">'+placeholder+'</option>'+candidates.map(x=>'<option value="'+esc(x.id)+'">'+('　'.repeat(Math.min(depthOf(x),8)))+esc(x.name)+' · '+esc(locationTypeName(x.location_type))+'</option>').join('');
4332 |    if(candidates.some(x=>x.id===previous))parent.value=previous;
4333 |    parent.disabled=kind==='branch'||!canAddLocations||Boolean(editId.value);
4334 |   };
4335 |   const resetEditor=()=>{
4336 |    form.reset();editId.value='';if($('cfClientLocationFeedback'))$('cfClientLocationFeedback').textContent='';type.disabled=!canAddLocations;code.disabled=!canAddLocations;name.disabled=!canAddLocations;
4337 |    cancel.hidden=true;save.textContent=canAddLocations?'إضافة':'العميل غير نشط؛ لا يمكن إضافة فروع';save.disabled=!canAddLocations;renderParents();
4338 |   };
4339 |   const render=()=>{
4340 |    const sorted=[...locations].sort((x,y)=>depthOf(x)-depthOf(y)||Number(x.sort_order||0)-Number(y.sort_order||0)||String(x.name).localeCompare(String(y.name),'ar'));
4341 |    $('cfClientLocationCount').textContent=locations.length.toLocaleString('ar-EG')+' سجل';
4342 |    $('cfClientLocationRows').innerHTML=sorted.length?'<table><thead><tr><th>الفرع / الموقع</th><th>النوع</th><th>الكود</th><th>يتبع</th><th>إجراء</th></tr></thead><tbody>'+sorted.map(x=>{const p=locations.find(y=>y.id===x.parent_id);return '<tr><td>'+('　'.repeat(Math.min(depthOf(x),8)))+'<b>'+esc(x.name)+'</b></td><td>'+esc(locationTypeName(x.location_type))+'</td><td dir="ltr">'+esc(x.code)+'</td><td>'+esc(p?.name||'—')+'</td><td><button type="button" class="soft" data-client-location-edit="'+esc(x.id)+'">تعديل الاسم</button></td></tr>';}).join('')+'</tbody></table>':'<div class="empty">لا توجد فروع بعد. أضف الفرع الرئيسي الأول للعميل.</div>';
4343 |    $('cfClientLocationRows').querySelectorAll('[data-client-location-edit]').forEach(button=>button.onclick=()=>{
4344 |     const row=locations.find(x=>x.id===button.dataset.clientLocationEdit);if(!row)return;
4345 |     editId.value=row.id;type.value=row.location_type;renderParents();type.disabled=true;parent.value=row.parent_id||'';parent.disabled=true;code.value=row.code;code.disabled=true;name.value=row.name;name.disabled=false;save.disabled=false;save.textContent='حفظ الاسم';cancel.hidden=false;$('cfClientLocationFeedback').textContent='تحرير اسم السجل المحدد. لن تتغير هويته أو ارتباطاته التاريخية.';name.focus();
4346 |    });
4347 |   };
4348 |   renderLocationRows=render;$('cfClientLocationsClose').onclick=()=>window.Swal.close();type.onchange=renderParents;cancel.onclick=resetEditor;resetEditor();
4349 |   form.addEventListener('submit',async event=>{
4350 |    event.preventDefault();if(form.dataset.saving==='true')return;
4351 |    const title=name.value.trim();if(title.length<2){const message='أدخل اسماً صحيحاً من حرفين على الأقل.';$('cfClientLocationFeedback').textContent=message;return notify(message,true);}
4352 |    const editing=Boolean(editId.value),kind=type.value,parentId=parent.value||null,parentRow=locations.find(x=>x.id===parentId);
4353 |    if(!editing){
4354 |     if(!canAddLocations)return notify('لا يمكن إضافة فروع جديدة إلى عميل غير نشط.',true);
4355 |     if(kind==='branch'&&parentId)return notify('الفرع الرئيسي لا يتبع فرعاً آخر.',true);
4356 |     if(branchTypes.includes(kind)&&(!parentRow||parentRow.location_type!=='branch'))return notify('اختر فرعاً رئيسياً من القائمة.',true);
4357 |     if(!['branch',...branchTypes].includes(kind)&&(!parentRow||!locations.some(x=>x.id===parentRow.id)))return notify('اختر الموقع الأب لهذا المستوى.',true);
4358 |    }
4359 |    const normalizeName=value=>String(value||'').trim().toLocaleLowerCase('ar');
4360 |    if(kind==='branch'&&locations.some(x=>x.location_type==='branch'&&x.id!==(editId.value||null)&&normalizeName(x.name)===normalizeName(title))){const message='اسم الفرع مستخدم بالفعل لدى هذا العميل. اختر اسماً مختلفاً.';$('cfClientLocationFeedback').textContent=message;return notify(message,true);}
4361 |    const submitLabel=save.textContent;form.dataset.saving='true';save.disabled=true;save.textContent=editing?'جار حفظ الاسم…':'جار حفظ الفرع / الموقع…';$('cfClientLocationFeedback').textContent=editing?'جار حفظ التعديل والتحقق من ارتباط السجل بالعميل…':'جار حفظ الفرع أو الموقع وتسجيله ضمن هيكل العميل…';
4362 |    try{
4363 |     let targetProjectId=projectId;
4364 |     if(!targetProjectId){
4365 |      if(client.status!=='active')throw new Error('العميل غير نشط ولا يمكن إنشاء مساحة فروع جديدة.');
4366 |      const {data:workspaceData,error:workspaceError}=await db.rpc('count_ensure_client_workspace',{p_client_id:clientId});
4367 |      if(workspaceError)throw workspaceError;
4368 |      const resolved=Array.isArray(workspaceData)?(workspaceData[0]||{}):(workspaceData||{});targetProjectId=resolved.project_id||null;
4369 |      if(!targetProjectId)throw new Error('تعذر تجهيز مساحة بيانات العميل لإضافة الفرع.');
4370 |      const {data:verifiedWorkspace,error:verifyError}=await db.from('count_projects').select('id,client_id,code').eq('id',targetProjectId).eq('client_id',clientId).maybeSingle();
4371 |      if(verifyError)throw verifyError;if(!verifiedWorkspace)throw new Error('مساحة البيانات التي أعادها النظام لا تتبع العميل المحدد.');
4372 |     }
4373 |     if(editing){
4374 |      const previousName=locations.find(x=>x.id===editId.value)?.name||'';
4375 |      const {data,error}=await db.from('count_locations').update({name:title}).eq('id',editId.value).eq('project_id',targetProjectId).select('id,project_id,parent_id,location_type,code,name,sort_order,created_at').maybeSingle();
4376 |      if(error)throw error;if(!data)throw new Error('لم يتم العثور على سجل الفرع أو الموقع داخل مساحة هذا العميل؛ لم تُحفظ أي تغييرات.');
4377 |      let auditError=null;try{auditError=await writeClientAudit(clientId,'location.renamed','location',data.id,{project_id:targetProjectId,location_type:data.location_type,code:data.code,previous_name:previousName,name:data.name});}catch(auditFailure){auditError=auditFailure;}
4378 |      locations=locations.map(x=>x.id===data.id?data:x);render();resetEditor();
4379 |      const successMessage=data.location_type==='branch'?'تم حفظ اسم الفرع بنجاح مع الاحتفاظ بارتباطاته.':'تم حفظ اسم الموقع بنجاح مع الاحتفاظ بارتباطاته.';
4380 |      $('cfClientLocationFeedback').textContent=successMessage;notify(successMessage);
4381 |      if(auditError){const warning='تم حفظ الاسم، لكن تعذر تسجيل حدث التدقيق.';$('cfClientLocationFeedback').textContent+=' '+warning;notify(warning,true);}
4382 |     }else{
4383 |      const generated='CF-'+kind.toUpperCase()+'-'+(crypto.randomUUID?crypto.randomUUID().replace(/-/g,'').slice(0,16).toUpperCase():String(Date.now()));
4384 |      const locationCode=code.value.trim()||generated;
4385 |      if(locations.some(x=>x.location_type===kind&&String(x.code||'').toLowerCase()===locationCode.toLowerCase()))throw new Error('كود '+locationTypeName(kind)+' مستخدم بالفعل داخل العميل.');
4386 |      const {data,error}=await db.from('count_locations').insert({project_id:targetProjectId,parent_id:parentId,location_type:kind,code:locationCode,name:title,sort_order:locations.length}).select('id,project_id,parent_id,location_type,code,name,sort_order,created_at').single();
4387 |      if(error)throw error;if(!data)throw new Error('لم يُرجع النظام سجل الموقع بعد الحفظ.');
4388 |      let auditError=null;try{auditError=await writeClientAudit(clientId,'location.created','location',data.id,{project_id:targetProjectId,parent_id:data.parent_id,location_type:data.location_type,code:data.code,name:data.name});}catch(auditFailure){auditError=auditFailure;}
4389 |      projectId=targetProjectId;locations.push(data);render();resetEditor();
4390 |      const successMessage=kind==='branch'?'تم إضافة الفرع بنجاح.':'تم إضافة الموقع داخل الفرع بنجاح.';
4391 |      $('cfClientLocationFeedback').textContent=successMessage;notify(successMessage);
4392 |      if(auditError){const warning='تم حفظ السجل، لكن تعذر تسجيل حدث التدقيق.';$('cfClientLocationFeedback').textContent+=' '+warning;notify(warning,true);}
4393 |     }
4394 |     if(state.project?.id===targetProjectId){state.locations=[...locations];renderLocations();renderTaskLocationOptions();}
4395 |     try{await refresh();}catch(refreshError){console.warn('[CountFlow] location saved but refresh failed',refreshError);notify('تم الحفظ، لكن تعذر تحديث القائمة بالكامل. استخدم تحديث البيانات للمراجعة.',true);}
4396 |    }catch(error){
4397 |     const detail=[error?.constraint,error?.message,error?.details,error?.hint].filter(Boolean).join(' ').toLowerCase();
4398 |     console.warn('[CountFlow] client branch/location save failed',{code:error?.code||null,message:error?.message||String(error)});
4399 |     let message='';
4400 |     if(String(error?.code||'')==='23505')message=detail.includes('branch_name')?'اسم الفرع مستخدم بالفعل لدى هذا العميل.':'الكود أو الاسم يتعارض مع سجل موجود لدى هذا العميل.';
4401 |     else if(String(error?.code||'')==='42501')message='لا تملك الصلاحية المطلوبة لتنفيذ هذا التعديل.';
4402 |     else if(detail.includes('location_parent_must_belong_to_same_project'))message='الموقع الأب يجب أن يكون تابعاً للعميل نفسه.';
4403 |     else if(detail.includes('location_parent_cycle'))message='لا يمكن إنشاء تسلسل مواقع دائري.';
4404 |     else if(detail.includes('client_has_multiple_workspaces'))message='للعميل أكثر من مساحة بيانات تاريخية؛ يلزم تحديد المساحة الأساسية.';
4405 |     else message=(editing?'تعذر حفظ الاسم':'تعذر إضافة الفرع أو الموقع')+'. '+(error?.message==='Failed to fetch'?'تحقق من الاتصال ثم أعد المحاولة.':'يرجى مراجعة البيانات وإعادة المحاولة.');
4406 |     $('cfClientLocationFeedback').textContent=message;notify(message,true);
4407 |    }finally{
4408 |     delete form.dataset.saving;save.disabled=Boolean(editId.value?false:!canAddLocations);
4409 |     if(editId.value)save.textContent=submitLabel||'حفظ الاسم';else save.textContent=canAddLocations?'إضافة':'العميل غير نشط؛ لا يمكن إضافة فروع';
4410 |    }
4411 |   });
4412 |   refresh().catch(error=>fail('تعذر تحميل الفروع والمواقع',error));
4413 |  }}).then(async()=>{
4414 |   await loadProjects();
4415 |   const desiredProjectId=options.forTask?projectId:previousProjectId;
4416 |   const project=desiredProjectId?state.projects.find(p=>p.id===desiredProjectId)||null:null;
4417 |   if(project){state.project=project;$('projectPicker').value=project.id;}
4418 |   else if(!previousProjectId){state.project=null;clearProjectViews();}
4419 |   if($('operationCreateModal')&&!$('operationCreateModal').classList.contains('hidden')&&$('taskClient').value===clientId)renderTaskLocationOptions();
4420 |  });
4421 | }
4422 |  async function openClientModal(client=null){
4423 |  if(!state.platformOwner)return notify('إدارة العملاء للمالك فقط.',true);
4424 |  if(!window.Swal||typeof window.Swal.fire!=='function')return notify('تعذر تحميل نافذة العميل الآمنة؛ لم يتم فتح نموذج التعديل.',true);
4425 |  let proposedCode=client?.code||'';
4426 |  if(!client){try{proposedCode=await generateNextClientCode();}catch(error){return fail('تعذر تجهيز كود العميل التلقائي',error);}}
4427 |  const edit=!!client, currency=client?.default_currency||'EGP',timezone=client?.default_timezone||'Africa/Cairo',status=client?.status||'active';
4428 |  const option=(value,label,current)=>'<option value="'+value+'" '+(current===value?'selected':'')+'>'+label+'</option>';
4429 |  const html='<div class="cf-client-modal"><div class="cf-client-modal-head"><div><b>'+(edit?'تعديل بيانات العميل':'إضافة عميل جديد')+'</b><small>'+(edit?'تحديث بيانات الجهة دون تغيير سجلها أو علاقاتها.':'إنشاء سجل جهة دائم يمكن ربط ملفات تكليف متعددة به.')+'</small></div>'+(edit?'<button id="cfClientLocations" type="button" class="soft">إدارة الفروع والمواقع</button>':'')+'<span class="pill">'+(edit?'تحرير':'سجل جديد')+'</span></div>'+
4430 |   '<form id="cfClientForm" class="fields" autocomplete="off">'+
4431 |    // CLIENT CODE INVARIANT: system-generated sequential read-only code; collision checked by saveClientModal.
4432 |   '<div class="field"><label for="cfClientCode">كود العميل (تلقائي)</label><input id="cfClientCode" readonly required maxlength="40" value="'+esc(proposedCode)+'" dir="ltr"></div>'+
4433 |    '<div class="field"><label for="cfClientName">اسم العميل *</label><input id="cfClientName" required minlength="2" maxlength="160" value="'+esc(client?.name||'')+'" placeholder="اسم المؤسسة أو الشركة"></div>'+
4434 |    '<div class="field"><label for="cfClientIndustry">النشاط</label><input id="cfClientIndustry" maxlength="120" value="'+esc(client?.industry||'')+'" placeholder="توزيع، تجزئة، تصنيع…"></div>'+
4435 |    '<div class="field"><label for="cfClientContact">مسؤول التواصل</label><input id="cfClientContact" maxlength="120" value="'+esc(client?.contact_name||'')+'"></div>'+
4436 |    '<div class="field"><label for="cfClientEmail">بريد التواصل</label><input id="cfClientEmail" type="email" maxlength="254" value="'+esc(client?.contact_email||'')+'"></div>'+
4437 |    '<div class="field"><label for="cfClientPhone">هاتف التواصل</label><input id="cfClientPhone" type="tel" maxlength="40" value="'+esc(client?.contact_phone||'')+'"></div>'+
4438 |    '<div class="field"><label for="cfClientCurrency">العملة الافتراضية</label><select id="cfClientCurrency">'+option('EGP','EGP — جنيه مصري',currency)+option('SAR','SAR — ريال سعودي',currency)+option('AED','AED — درهم إماراتي',currency)+option('USD','USD — دولار أمريكي',currency)+'</select></div>'+
4439 |    '<div class="field"><label for="cfClientTimezone">المنطقة الزمنية</label><select id="cfClientTimezone">'+option('Africa/Cairo','القاهرة',timezone)+option('Asia/Riyadh','الرياض',timezone)+option('Asia/Dubai','دبي',timezone)+option('UTC','UTC',timezone)+'</select></div>'+
4440 |    '<div class="field '+(edit?'':'hidden')+'"><label for="cfClientStatus">حالة العميل</label><select id="cfClientStatus">'+option('active','نشط',status)+option('suspended','موقوف',status)+option('archived','مؤرشف',status)+'</select><small class="hint">الإيقاف والأرشفة لا يحذفان سجل العميل أو التكليفات السابقة.</small></div>'+
4441 |    '<div class="field full cf-client-readonly-note">لن تتغير بيانات الأصناف أو التكليفات أو الجلسات المرتبطة بالعميل عند تحديث بياناته. لا يوجد حذف مادي من هذه الشاشة.</div>'+
4442 |    '<div class="field full actions"><button type="button" class="soft" id="cfClientCancel">إلغاء</button><button type="submit" class="primary" id="cfClientSave">'+(edit?'حفظ التعديلات':'حفظ العميل')+'</button></div>'+
4443 |   '</form></div>';
4444 |  window.Swal.fire({html,width:820,showConfirmButton:false,showCancelButton:false,allowOutsideClick:false,customClass:{popup:'cf-swal-popup cf-client-swal'},didOpen:()=>{
4445 |   $('cfClientCancel').onclick=()=>window.Swal.close();
4446 |   if(edit)$('cfClientLocations').onclick=()=>{window.Swal.close();openClientLocations(client.id).catch(e=>fail('تعذر فتح فروع العميل ومواقعه',e));};
4447 |   $('cfClientForm').addEventListener('submit',e=>saveClientModal(e,client));
4448 |  }});
4449 | }
4450 | async function saveClientModal(event,client){
4451 |  event.preventDefault();if(!state.platformOwner)return notify('إدارة العملاء للمالك فقط.',true);
4452 |  const form=event.currentTarget;setBusy(form,true);
4453 |  try{
4454 |   const name=$('cfClientName').value.trim();
4455 |   if(name.length<2)throw new Error('اسم العميل يجب ألا يقل عن حرفين.');
4456 |   const payload={name,industry:$('cfClientIndustry').value.trim()||null,contact_name:$('cfClientContact').value.trim()||null,contact_email:$('cfClientEmail').value.trim()||null,contact_phone:$('cfClientPhone').value.trim()||null,default_timezone:$('cfClientTimezone').value,default_currency:$('cfClientCurrency').value};
4457 |   let clientId=client?.id||null,code=client?.code||'';
4458 |   if(client){
4459 |    payload.status=$('cfClientStatus').value;
4460 |    const result=await db.from('count_clients').update(payload).eq('id',client.id).select('id').single();if(result.error)throw result.error;
4461 |   }else{
4462 |    payload.status='active';payload.created_by=state.user.id;
4463 |    let created=null,lastError=null;
4464 |    if(!/^CLIENT-[0-9]{6,}$/i.test(String($('cfClientCode').value||'')))code='';
4465 |    else code=String($('cfClientCode').value).trim().toUpperCase();
4466 |    for(let attempt=0;attempt<5;attempt++){
4467 |     if(!code)code=await generateNextClientCode();
4468 |     $('cfClientCode').value=code;payload.code=code;
4469 |     const result=await db.from('count_clients').insert(payload).select('id').single();
4470 |     if(!result.error){created=result.data;break;}
4471 |     lastError=result.error;
4472 |     if(!isClientCodeUniqueConflict(result.error))throw result.error;
4473 |     code='';
4474 |     if(attempt<4){code=await generateNextClientCode();$('cfClientCode').value=code;}
4475 |    }
4476 |    if(!created)throw new Error('تعذر تخصيص كود عميل فريد بعد عدة محاولات متزامنة. أعد الحفظ مرة أخرى. '+(lastError?.message||''));
4477 |    clientId=created.id;
4478 |    state.clientId=clientId;state.roleClientId=clientId;state.catalogClientId=clientId;
4479 |   }
4480 |   const auditError=await writeClientAudit(clientId,client?'client.updated':'client.created','client',clientId,{code,changed_fields:Object.keys(payload).filter(k=>k!=='created_by')});
4481 |   window.Swal.close();
4482 |   await loadClients();
4483 |   if(!client){await loadRoleCatalog();if($('roleClientScope'))$('roleClientScope').value=clientId;await loadCatalog();}
4484 |   notify(client?'تم تحديث بيانات العميل مع الاحتفاظ بعلاقاته.':'تم إنشاء العميل. يمكنك الآن ربط مدير العميل.');
4485 |   if(auditError)notify('تم حفظ العميل، لكن تعذر تسجيل حدث التدقيق: '+friendlyErrorMessage(auditError),true);
4486 |  }catch(error){fail('تعذر حفظ بيانات العميل',error);}
4487 |  finally{setBusy(form,false);}
4488 | }
4489 | async function openClientManagers(clientId){
4490 |  const client=clientById(clientId);if(!client)return notify('تعذر العثور على سجل العميل الحالي.',true);
4491 |  const managers=state.clientDirectoryManagers.filter(m=>m.client_id===clientId);
4492 |  const rows=managers.length?managers.map(m=>'<tr><td><b>'+esc(m.display_name||'مدير دون اسم')+'</b><span class="sub" dir="auto">@'+esc(m.username||'—')+'</span></td><td>'+clientStatusPill(m.status)+'</td><td>'+date(m.created_at)+'</td><td><div class="cf-client-manager-actions"><button class="soft" type="button" data-client-manager-edit="'+esc(m.id)+'">تعديل الاسم</button>'+(m.status==='removed'?'':'<button class="soft" type="button" data-client-manager-toggle="'+esc(m.id)+'">'+(m.status==='active'?'إيقاف':'إعادة تفعيل')+'</button><button class="danger" type="button" data-client-manager-reset="'+esc(m.id)+'">كلمة المرور</button>')+'</div></td></tr>').join(''):'<tr><td colspan="4" class="empty">لم يُربط مدير لهذا العميل بعد.</td></tr>';
4493 |  const html='<div class="cf-client-modal"><div class="cf-client-modal-head"><div><b>مديرو العميل</b><small>'+esc(client.name)+' · '+esc(client.code)+'</small></div><span class="pill">'+managers.length+' مدير</span></div>'+
4494 |   '<div class="cf-client-manager-add"><span class="hint">يمكن ربط حساب دخول موجود أو إنشاء حساب جديد.</span><button id="cfAddClientManager" class="primary" type="button">إضافة / ربط مدير</button></div>'+
4495 |   '<div class="cf-client-manager-list"><table><thead><tr><th>المدير واسم المستخدم</th><th>الحالة</th><th>تاريخ الربط</th><th>الإجراءات</th></tr></thead><tbody>'+rows+'</tbody></table></div>'+
4496 |   '<p class="hint">إيقاف العضوية يمنع الدخول إلى مساحة العميل مع الاحتفاظ بالسجل. إعادة تعيين كلمة المرور تغيّر كلمة مرور الحساب المحدد.</p></div>';
4497 |  window.Swal.fire({html,width:850,showConfirmButton:false,showCancelButton:false,customClass:{popup:'cf-swal-popup cf-client-swal'},didOpen:()=>{
4498 |   $('cfAddClientManager').onclick=()=>{window.Swal.close();openClientManagerForm(clientId,null);};
4499 |   document.querySelectorAll('[data-client-manager-edit]').forEach(b=>b.onclick=()=>{const m=managers.find(x=>x.id===b.dataset.clientManagerEdit);if(m){window.Swal.close();openClientManagerForm(clientId,m);}});
4500 |   document.querySelectorAll('[data-client-manager-toggle]').forEach(b=>b.onclick=()=>{const m=managers.find(x=>x.id===b.dataset.clientManagerToggle);if(m){window.Swal.close();toggleClientManagerStatus(client,m);}});
```

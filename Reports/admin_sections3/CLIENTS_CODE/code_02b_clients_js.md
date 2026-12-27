# Clients tab — JavaScript code generation and locations

**Source:** `countflow-admin.html`  
**Source blob:** `5d8a574127e323e63b8f761ab913a95459606563`  
**Rule:** verbatim excerpts from `main`; source line ranges are preserved in this header. No application code was edited.

## Sequential client-code generation and uniqueness-conflict detection

**Source lines:** `4460-4498`

```javascript
  }finally{
   // A stale request must never clear the busy state owned by a newer request.
   if(isCurrent())host.removeAttribute('aria-busy');
  }
 }
 
 async function generateNextClientCode(){
  if(!state.platformOwner)throw new Error('توليد أكواد العملاء متاح لمالك المنصة فقط.');
  const existing=new Set();let offset=0;const size=500;
  while(true){
   const {data,error}=await db.from('count_clients').select('code').order('code',{ascending:true}).range(offset,offset+size-1);
   if(error)throw error;
   const rows=data||[];
   for(const row of rows){const code=String(row.code||'').trim();if(/^CLIENT-[0-9]+$/i.test(code))existing.add(code.toUpperCase());}
   if(rows.length<size)break;offset+=size;
  }
  let max=0;
  for(const code of existing){const match=code.match(/^CLIENT-([0-9]+)$/);if(match)max=Math.max(max,Number(match[1])||0);}
  let next=max+1,candidate='';
  do{candidate='CLIENT-'+String(next++).padStart(6,'0');}while(existing.has(candidate));
  return candidate;
}
function isClientCodeUniqueConflict(error){
  if(!error||String(error.code||'')!=='23505')return false;
  const detail=[error.message,error.details,error.hint,error.constraint].filter(Boolean).join(' ').toLowerCase();
  return detail.includes('count_clients_code_uq')||detail.includes('count_clients.code')||/key\s*\(code\)/.test(detail);
}

/* INTERNAL ENGINEERING CONTEXT — NEVER RENDER AS USER-FACING COPY.
 * CountClient is the tenant boundary; its persistent workspace is count_projects.client_id.
 * count_locations belongs to that workspace: branch is a root node; site/store/warehouse are
 * direct branch children; departments/aisles/racks/shelves/bins remain deeper descendants.
 * A task must bind to an existing branch identity and may bind only a direct child site.
 * Never delete or reparent historical locations from this manager; rename only, preserving IDs.
 * Branch names are unique per workspace because the compatible task RPC resolves by branch name.
 * Client item import is a single client-scoped flow: file parse -> preview -> 500-row
 * count_upsert_items_chunk calls -> persistent catalogue identity + client mapping. Replays
 * must be idempotent. Do not expose internal RPC, Auth, database, or batch implementation notes.
 */
```

## Client workspace and branch/location manager, rename/add flow, summary renderer

**Source lines:** `4499-4658`

```javascript
async function openClientLocations(clientId,options={}){
  if(!state.platformOwner)return notify('إدارة فروع العملاء متاحة لمالك المنصة فقط.',true);
  const client=clientById(clientId);if(!client)return notify('تعذر العثور على العميل.',true);
  const previousProjectId=state.project?.id||null;
  const canonicalCode=('CF-CLIENT-'+String(client.code||'CLIENT').replace(/[^A-Z0-9_-]/gi,'').toUpperCase()).slice(0,40);
  const {data:workspaceRows,error:workspaceLookupError}=await db.from('count_projects').select('id,client_id,name,code,status,created_at').eq('client_id',clientId).order('created_at',{ascending:true}).order('id',{ascending:true}).limit(1000);
  if(workspaceLookupError)throw workspaceLookupError;
  const workspaces=workspaceRows||[];
  const workspace=workspaces.find(x=>x.code===canonicalCode)||(workspaces.length===1?workspaces[0]:null);
  if(workspaces.length>1&&!workspaces.some(x=>x.code===canonicalCode))throw new Error('لدى العميل أكثر من مساحة بيانات تاريخية دون مساحة أساسية معتمدة. لم يتم دمجها أو تعديلها.');
  let projectId=workspace?.id||null;
  let locations=[],renderLocationRows=()=>{},managerOpen=true;
  const locationRequestToken=(state.clientLocationRequestToken||0)+1;state.clientLocationRequestToken=locationRequestToken;
  const canAddLocations=client.status==='active';
  const refresh=async()=>{
   const refreshed=projectId?await loadProjectLocations(projectId):[];
   if(!managerOpen||state.clientLocationRequestToken!==locationRequestToken)return;
   locations=refreshed;
   if(state.project?.id===projectId&&projectId){state.locations=locations;renderLocations();renderTaskLocationOptions();}
   renderLocationRows();
  };
  const locationTypeOptions=Object.entries({branch:'فرع',site:'موقع',store:'متجر',warehouse:'مستودع',floor:'دور',department:'قسم',zone:'منطقة',aisle:'ممر',rack:'رف تخزين',shelf:'رف',bin:'خانة',role:'موقع مخصص'}).map(([v,l])=>'<option value="'+v+'">'+l+'</option>').join('');
  const html='<div class="cf-client-location-manager" dir="rtl"><div class="cf-client-modal-head"><div><b>فروع ومواقع '+esc(client.name)+'</b><small>'+esc(client.code)+'</small></div><button id="cfClientLocationsClose" type="button" class="soft">إغلاق</button></div><div class="cf-client-location-form"><form id="cfClientLocationForm" class="fields"><input id="cfClientLocationEditId" type="hidden"><div class="field"><label for="cfClientLocationType">نوع السجل</label><select id="cfClientLocationType" '+(canAddLocations?'':'disabled')+'>'+locationTypeOptions+'</select></div><div class="field"><label for="cfClientLocationParent">يتبع</label><select id="cfClientLocationParent" '+(canAddLocations?'':'disabled')+'><option value="">مستوى العميل — فرع رئيسي</option></select></div><div class="field"><label for="cfClientLocationCode">الكود</label><input id="cfClientLocationCode" maxlength="80" dir="ltr" placeholder="يُنشأ تلقائياً عند تركه فارغاً" '+(canAddLocations?'':'disabled')+'></div><div class="field"><label for="cfClientLocationName">الاسم</label><input id="cfClientLocationName" required maxlength="150" placeholder="مثال: سيتي سنتر الإسكندرية" '+(canAddLocations?'':'disabled')+'></div><div class="field full actions"><button id="cfClientLocationCancelEdit" class="soft" type="button" hidden>إلغاء التعديل</button><button type="submit" id="cfClientLocationSave" class="primary" '+(canAddLocations?'':'disabled')+'>'+(canAddLocations?'إضافة':'العميل غير نشط؛ لا يمكن إضافة فروع')+'</button></div></form><p id="cfClientLocationFeedback" class="hint" role="status" aria-live="polite"></p></div><div class="cf-client-location-list"><div class="headrow"><h4>الفروع والمواقع المسجلة</h4><span id="cfClientLocationCount" class="hint"></span></div><div id="cfClientLocationRows" class="tablewrap" aria-live="polite"></div></div><p class="hint">التعديل يغيّر الاسم فقط ويحافظ على هوية الفرع والموقع والعمليات السابقة المرتبطة به. لا يمكن حذف أو نقل المواقع التاريخية من هذه الشاشة.</p></div>';
  window.Swal.fire({html,width:1050,showConfirmButton:false,showCancelButton:false,allowOutsideClick:false,customClass:{popup:'cf-swal-popup cf-client-swal'},didClose:()=>{managerOpen=false;renderLocationRows=()=>{};},didOpen:popup=>{
   // Scope modal lookups to this popup; async refreshes may finish after it closes.
   const popupElement=id=>popup?.querySelector('#'+id)||null;
   const feedback=popupElement('cfClientLocationFeedback'),locationCount=popupElement('cfClientLocationCount'),locationRows=popupElement('cfClientLocationRows');
   const type=popupElement('cfClientLocationType'),parent=popupElement('cfClientLocationParent'),form=popupElement('cfClientLocationForm'),code=popupElement('cfClientLocationCode'),name=popupElement('cfClientLocationName'),editId=popupElement('cfClientLocationEditId'),save=popupElement('cfClientLocationSave'),cancel=popupElement('cfClientLocationCancelEdit');
   if(!popup||!type||!parent||!form||!code||!name||!editId||!save||!cancel||!feedback||!locationCount||!locationRows)return;
   const branchTypes=['site','store','warehouse'];
   const depthOf=x=>{let depth=0,current=x,guard=0;while(current?.parent_id&&guard++<12){depth++;current=locations.find(y=>y.id===current.parent_id);}return depth;};
   const renderParents=()=>{
    if(!managerOpen||!type?.isConnected||!parent?.isConnected)return;
    const kind=type.value,previous=parent.value;
    const candidates=kind==='branch'?[]:branchTypes.includes(kind)?locations.filter(x=>x.location_type==='branch'):[...locations];
    const placeholder=kind==='branch'?'مستوى العميل — فرع رئيسي':'اختر الموقع الأب';
    parent.innerHTML='<option value="">'+placeholder+'</option>'+candidates.map(x=>'<option value="'+esc(x.id)+'">'+('　'.repeat(Math.min(depthOf(x),8)))+esc(x.name)+' · '+esc(locationTypeName(x.location_type))+'</option>').join('');
    if(candidates.some(x=>x.id===previous))parent.value=previous;
    parent.disabled=kind==='branch'||!canAddLocations||Boolean(editId.value);
   };
   const resetEditor=()=>{
    if(!managerOpen||!form?.isConnected)return;
    form.reset();editId.value='';if(feedback?.isConnected)feedback.textContent='';type.disabled=!canAddLocations;code.disabled=!canAddLocations;name.disabled=!canAddLocations;
    cancel.hidden=true;save.textContent=canAddLocations?'إضافة':'العميل غير نشط؛ لا يمكن إضافة فروع';save.disabled=!canAddLocations;renderParents();
   };
   const render=()=>{
    if(!managerOpen||!popup?.isConnected)return;
    const currentCount=popup.querySelector('#cfClientLocationCount'),currentRows=popup.querySelector('#cfClientLocationRows');
    if(!currentCount||!currentRows||currentCount!==locationCount||currentRows!==locationRows||!currentCount.isConnected||!currentRows.isConnected)return;
    const sorted=[...locations].sort((x,y)=>depthOf(x)-depthOf(y)||Number(x.sort_order||0)-Number(y.sort_order||0)||String(x.name).localeCompare(String(y.name),'ar'));
    currentCount.textContent=locations.length.toLocaleString('ar-EG')+' سجل';
    currentRows.innerHTML=sorted.length?'<table><thead><tr><th>الفرع / الموقع</th><th>النوع</th><th>الكود</th><th>يتبع</th><th>إجراء</th></tr></thead><tbody>'+sorted.map(x=>{const p=locations.find(y=>y.id===x.parent_id);return '<tr><td>'+('　'.repeat(Math.min(depthOf(x),8)))+'<b>'+esc(x.name)+'</b></td><td>'+esc(locationTypeName(x.location_type))+'</td><td dir="ltr">'+esc(x.code)+'</td><td>'+esc(p?.name||'—')+'</td><td><button type="button" class="soft" data-client-location-edit="'+esc(x.id)+'">تعديل الاسم</button></td></tr>';}).join('')+'</tbody></table>':'<div class="empty">لا توجد فروع بعد. أضف الفرع الرئيسي الأول للعميل.</div>';
    currentRows.querySelectorAll('[data-client-location-edit]').forEach(button=>button.onclick=()=>{
     if(!managerOpen||!form?.isConnected)return;
     const row=locations.find(x=>x.id===button.dataset.clientLocationEdit);if(!row)return;
     editId.value=row.id;type.value=row.location_type;renderParents();type.disabled=true;parent.value=row.parent_id||'';parent.disabled=true;code.value=row.code;code.disabled=true;name.value=row.name;name.disabled=false;save.disabled=false;save.textContent='حفظ الاسم';cancel.hidden=false;if(feedback?.isConnected)feedback.textContent='تحرير اسم السجل المحدد. لن تتغير هويته أو ارتباطاته التاريخية.';name.focus();
    });
   };
   renderLocationRows=render;$('cfClientLocationsClose').onclick=()=>window.Swal.close();type.onchange=renderParents;cancel.onclick=resetEditor;resetEditor();
   form.addEventListener('submit',async event=>{
    event.preventDefault();if(!managerOpen||!form.isConnected||form.dataset.saving==='true')return;
    const title=name.value.trim();if(title.length<2){const message='أدخل اسماً صحيحاً من حرفين على الأقل.';feedback.textContent=message;return notify(message,true);}
    const editing=Boolean(editId.value),kind=type.value,parentId=parent.value||null,parentRow=locations.find(x=>x.id===parentId);
    if(!editing){
     if(!canAddLocations)return notify('لا يمكن إضافة فروع جديدة إلى عميل غير نشط.',true);
     if(kind==='branch'&&parentId)return notify('الفرع الرئيسي لا يتبع فرعاً آخر.',true);
     if(branchTypes.includes(kind)&&(!parentRow||parentRow.location_type!=='branch'))return notify('اختر فرعاً رئيسياً من القائمة.',true);
     if(!['branch',...branchTypes].includes(kind)&&(!parentRow||!locations.some(x=>x.id===parentRow.id)))return notify('اختر الموقع الأب لهذا المستوى.',true);
    }
    const normalizeName=value=>String(value||'').trim().toLocaleLowerCase('ar');
    if(kind==='branch'&&locations.some(x=>x.location_type==='branch'&&x.id!==(editId.value||null)&&normalizeName(x.name)===normalizeName(title))){const message='اسم الفرع مستخدم بالفعل لدى هذا العميل. اختر اسماً مختلفاً.';feedback.textContent=message;return notify(message,true);}
    const submitLabel=save.textContent;form.dataset.saving='true';save.disabled=true;save.textContent=editing?'جار حفظ الاسم…':'جار حفظ الفرع / الموقع…';feedback.textContent=editing?'جار حفظ التعديل والتحقق من ارتباط السجل بالعميل…':'جار حفظ الفرع أو الموقع وتسجيله ضمن هيكل العميل…';
    try{
     let targetProjectId=projectId;
     if(!targetProjectId){
      if(client.status!=='active')throw new Error('العميل غير نشط ولا يمكن إنشاء مساحة فروع جديدة.');
      const {data:workspaceData,error:workspaceError}=await db.rpc('count_ensure_client_workspace',{p_client_id:clientId});
      if(workspaceError)throw workspaceError;
      const resolved=Array.isArray(workspaceData)?(workspaceData[0]||{}):(workspaceData||{});targetProjectId=resolved.project_id||null;
      if(!targetProjectId)throw new Error('تعذر تجهيز مساحة بيانات العميل لإضافة الفرع.');
      const {data:verifiedWorkspace,error:verifyError}=await db.from('count_projects').select('id,client_id,code').eq('id',targetProjectId).eq('client_id',clientId).maybeSingle();
      if(verifyError)throw verifyError;if(!verifiedWorkspace)throw new Error('مساحة البيانات التي أعادها النظام لا تتبع العميل المحدد.');
     }
     if(editing){
      const previousName=locations.find(x=>x.id===editId.value)?.name||'';
      const {data,error}=await db.from('count_locations').update({name:title}).eq('id',editId.value).eq('project_id',targetProjectId).select('id,project_id,parent_id,location_type,code,name,sort_order,created_at').maybeSingle();
      if(error)throw error;if(!data)throw new Error('لم يتم العثور على سجل الفرع أو الموقع داخل مساحة هذا العميل؛ لم تُحفظ أي تغييرات.');
      let auditError=null;try{auditError=await writeClientAudit(clientId,'location.renamed','location',data.id,{project_id:targetProjectId,location_type:data.location_type,code:data.code,previous_name:previousName,name:data.name});}catch(auditFailure){auditError=auditFailure;}
      locations=locations.map(x=>x.id===data.id?data:x);render();resetEditor();
      const successMessage=data.location_type==='branch'?'تم حفظ اسم الفرع بنجاح مع الاحتفاظ بارتباطاته.':'تم حفظ اسم الموقع بنجاح مع الاحتفاظ بارتباطاته.';
      feedback.textContent=successMessage;notify(successMessage);
      if(auditError){const warning='تم حفظ الاسم، لكن تعذر تسجيل حدث التدقيق.';feedback.textContent+=' '+warning;notify(warning,true);}
     }else{
      const generated='CF-'+kind.toUpperCase()+'-'+(crypto.randomUUID?crypto.randomUUID().replace(/-/g,'').slice(0,16).toUpperCase():String(Date.now()));
      const locationCode=code.value.trim()||generated;
      if(locations.some(x=>x.location_type===kind&&String(x.code||'').toLowerCase()===locationCode.toLowerCase()))throw new Error('كود '+locationTypeName(kind)+' مستخدم بالفعل داخل العميل.');
      const {data,error}=await db.from('count_locations').insert({project_id:targetProjectId,parent_id:parentId,location_type:kind,code:locationCode,name:title,sort_order:locations.length}).select('id,project_id,parent_id,location_type,code,name,sort_order,created_at').single();
      if(error)throw error;if(!data)throw new Error('لم يُرجع النظام سجل الموقع بعد الحفظ.');
      let auditError=null;try{auditError=await writeClientAudit(clientId,'location.created','location',data.id,{project_id:targetProjectId,parent_id:data.parent_id,location_type:data.location_type,code:data.code,name:data.name});}catch(auditFailure){auditError=auditFailure;}
      projectId=targetProjectId;locations.push(data);render();resetEditor();
      const successMessage=kind==='branch'?'تم إضافة الفرع بنجاح.':'تم إضافة الموقع داخل الفرع بنجاح.';
      feedback.textContent=successMessage;notify(successMessage);
      if(auditError){const warning='تم حفظ السجل، لكن تعذر تسجيل حدث التدقيق.';feedback.textContent+=' '+warning;notify(warning,true);}
     }
     if(state.project?.id===targetProjectId&&state.clientLocationRequestToken===locationRequestToken){state.locations=[...locations];renderLocations();renderTaskLocationOptions();}
     try{await refresh();}catch(refreshError){console.warn('[CountFlow] location saved but refresh failed',refreshError);if(managerOpen)notify('تم الحفظ، لكن تعذر تحديث القائمة بالكامل. استخدم تحديث البيانات للمراجعة.',true);}
    }catch(error){
     const detail=[error?.constraint,error?.message,error?.details,error?.hint].filter(Boolean).join(' ').toLowerCase();
     console.warn('[CountFlow] client branch/location save failed',{code:error?.code||null,message:error?.message||String(error)});
     let message='';
     if(String(error?.code||'')==='23505')message=detail.includes('branch_name')?'اسم الفرع مستخدم بالفعل لدى هذا العميل.':'الكود أو الاسم يتعارض مع سجل موجود لدى هذا العميل.';
     else if(String(error?.code||'')==='42501')message='لا تملك الصلاحية المطلوبة لتنفيذ هذا التعديل.';
     else if(detail.includes('location_parent_must_belong_to_same_project'))message='الموقع الأب يجب أن يكون تابعاً للعميل نفسه.';
     else if(detail.includes('location_parent_cycle'))message='لا يمكن إنشاء تسلسل مواقع دائري.';
     else if(detail.includes('client_has_multiple_workspaces'))message='للعميل أكثر من مساحة بيانات تاريخية؛ يلزم تحديد المساحة الأساسية.';
     else message=(editing?'تعذر حفظ الاسم':'تعذر إضافة الفرع أو الموقع')+'. '+(error?.message==='Failed to fetch'?'تحقق من الاتصال ثم أعد المحاولة.':'يرجى مراجعة البيانات وإعادة المحاولة.');
     if(managerOpen&&feedback?.isConnected)feedback.textContent=message;notify(message,true);
    }finally{
     delete form.dataset.saving;
     if(managerOpen&&save?.isConnected){
      save.disabled=Boolean(editId.value?false:!canAddLocations);
      if(editId.value)save.textContent=submitLabel||'حفظ الاسم';else save.textContent=canAddLocations?'إضافة':'العميل غير نشط؛ لا يمكن إضافة فروع';
     }
    }
   });
   refresh().catch(error=>{if(managerOpen&&state.clientLocationRequestToken===locationRequestToken)fail('تعذر تحميل الفروع والمواقع',error);});
  }}).then(async()=>{
   await loadProjects();
   const desiredProjectId=options.forTask?projectId:previousProjectId;
   const project=desiredProjectId?state.projects.find(p=>p.id===desiredProjectId)||null:null;
   if(project){state.project=project;$('projectPicker').value=project.id;}
   else if(!previousProjectId){state.project=null;clearProjectViews();}
   if($('operationCreateModal')&&!$('operationCreateModal').classList.contains('hidden')&&$('taskClient').value===clientId)renderTaskLocationOptions();
  });
 }
  async function renderClientLocationSummary(clientId,popup){
   const host=popup?.querySelector('#cfClientLocationSummary');if(!host)return;
   const isCurrent=()=>Boolean(popup?.isConnected&&host.isConnected);
   try{
    const {data:workspaceRows,error}=await db.from('count_projects').select('id,client_id,name,code,status,created_at').eq('client_id',clientId).order('created_at',{ascending:true}).order('id',{ascending:true}).limit(1000);
    if(error)throw error;if(!isCurrent())return;
    const client=clientById(clientId),canonicalCode=('CF-CLIENT-'+String(client?.code||'CLIENT').replace(/[^A-Z0-9_-]/gi,'').toUpperCase()).slice(0,40),workspaces=workspaceRows||[];
    const workspace=workspaces.find(x=>x.code===canonicalCode)||(workspaces.length===1?workspaces[0]:null);
    if(workspaces.length>1&&!workspaces.some(x=>x.code===canonicalCode))throw new Error('client_has_multiple_workspaces');
    if(!workspace){host.textContent='لا توجد فروع أو مواقع مسجلة لهذا العميل حتى الآن.';return;}
    const locations=await loadProjectLocations(workspace.id);if(!isCurrent())return;
    const branches=locations.filter(x=>x.location_type==='branch');
    const stores=locations.filter(x=>x.location_type==='store');
    const warehouses=locations.filter(x=>x.location_type==='warehouse');
    const branchRows=branches.length?'<ul>'+branches.map(branch=>{
     const children=locations.filter(x=>x.parent_id===branch.id);
     const childLabels=children.length?children.map(x=>locationTypeName(x.location_type)+': '+x.name).join('، '):'لا توجد مواقع فرعية مسجلة';
     return '<li><b>'+esc(branch.name)+'</b><span class="sub">'+esc(childLabels)+'</span></li>';
    }).join('')+'</ul>':'<p class="hint">لا توجد فروع رئيسية مسجلة.</p>';
    host.innerHTML='<div class="cf-client-location-summary"><b>الفروع والمواقع المسجلة</b><div class="cf-client-location-summary-metrics"><span>الفروع: '+branches.length.toLocaleString('ar-EG')+'</span><span>المتاجر: '+stores.length.toLocaleString('ar-EG')+'</span><span>المستودعات: '+warehouses.length.toLocaleString('ar-EG')+'</span><span>إجمالي المواقع: '+locations.length.toLocaleString('ar-EG')+'</span></div>'+branchRows+'</div>';
   }catch(error){
    if(isCurrent())host.textContent='تعذر تحميل الفروع والمواقع المسجلة. افتح إدارة الفروع لإعادة المحاولة.';
    console.warn('[CountFlow] client location summary failed',{clientId,message:error?.message||String(error)});
   }
  }
```

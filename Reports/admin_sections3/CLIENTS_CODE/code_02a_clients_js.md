# Clients tab — JavaScript loaders and directory renderer

**Source:** `countflow-admin.html`  
**Source blob:** `5d8a574127e323e63b8f761ab913a95459606563`  
**Rule:** verbatim excerpts from `main`; source line ranges are preserved in this header. No application code was edited.

## Load client snapshot, summary counters, search, sort, paginated directory renderer and row actions

**Source lines:** `4321-4459`

```javascript
 async function loadClients(){
  const requestToken=++state.clientsRequestToken;
  const userId=state.user?.id||null;
  const isCurrent=()=>requestToken===state.clientsRequestToken&&Boolean(userId)&&state.user?.id===userId;
  if(!userId)return false;
  // Invalidate a directory query that began against the previous client snapshot.
  state.clientDirectoryRequestToken++;
  state.clientSummaryRequestToken++;
  const rows=[];let offset=0;const pageSize=500;
  while(true){
   let q=db.from('count_clients').select('id,code,name,industry,contact_name,contact_email,contact_phone,default_timezone,default_currency,status,created_at').order('created_at',{ascending:false}).order('id',{ascending:true}).range(offset,offset+pageSize-1);
   if(!state.platformOwner&&state.clientId)q=q.eq('id',state.clientId);
   const {data,error}=await q;
   if(!isCurrent())return false;
   if(error)throw error;
   const page=data||[];rows.push(...page);if(page.length<pageSize)break;offset+=pageSize;
  }
  if(!isCurrent())return false;
  state.clients=rows;
  if(state.platformOwner&&state.clientId&&!rows.some(client=>client.id===state.clientId))state.clientId=rows[0]?.id||null;
  if(!state.clientId&&state.platformOwner&&state.clients.length)state.clientId=state.clients[0].id;
  const activeClients=state.clients.filter(client=>client.status==='active');
  if($('projectClient'))$('projectClient').innerHTML='<option value="">اختر العميل</option>'+activeClients.map(client=>'<option value="'+esc(client.id)+'" '+(client.id===state.clientId?'selected':'')+'>'+esc(client.name)+' · '+esc(client.code)+'</option>').join('');
  if(!state.catalogClientId||!rows.some(client=>client.id===state.catalogClientId))state.catalogClientId=state.clientId||state.clients[0]?.id||null;
  if($('catalogClientScope')){$('catalogClientScope').innerHTML='<option value="">بدون تحديد مؤسسة</option>'+state.clients.map(client=>'<option value="'+esc(client.id)+'">'+esc(client.name)+' · '+esc(client.code)+'</option>').join('');if(state.catalogClientId)$('catalogClientScope').value=state.catalogClientId;}
  updateCatalogImportActions();
  if($('clientList')&&state.platformOwner){
   await loadClientDirectorySummary();
   if(!isCurrent())return false;
   await loadClientDirectory();
  }
  return isCurrent();
 }
 
 function clientById(id){return state.clients.find(c=>c.id===id)||state.clientDirectoryRows.find(c=>c.id===id)||null;}
 function clientStatusLabel(status){return ({active:'نشط',suspended:'موقوف',archived:'مؤرشف',paused:'معلق',removed:'أزيل'})[String(status||'').toLowerCase()]||statusName(status);}
 function clientStatusPill(status){const key=String(status||'').toLowerCase(),cls=key==='active'?'ok':(['suspended','archived','removed'].includes(key)?'off':key==='paused'?'warn':'');return '<span class="pill '+cls+'">'+esc(clientStatusLabel(key))+'</span>';}
 async function writeClientAudit(clientId,action,entityType,entityId,details={}){
  const {error}=await db.from('count_client_audit_log').insert({client_id:clientId,actor_id:state.user.id,action,entity_type:entityType,entity_id:entityId||null,details});
  return error||null;
 }
 async function loadClientDirectorySummary(){
  const requestToken=++state.clientSummaryRequestToken,userId=state.user?.id||null;
  const [all,active,suspended,managerRows]=await Promise.all([
   db.from('count_clients').select('id',{count:'exact',head:true}),
   db.from('count_clients').select('id',{count:'exact',head:true}).eq('status','active'),
   db.from('count_clients').select('id',{count:'exact',head:true}).eq('status','suspended'),
   db.from('count_client_members').select('id,count_roles!inner(role_key,scope)',{count:'exact',head:true}).eq('status','active').eq('count_roles.role_key','client_admin').eq('count_roles.scope','client')
  ]);
  if(requestToken!==state.clientSummaryRequestToken||!state.platformOwner||state.user?.id!==userId)return false;
  for(const [label,result] of [['العملاء',all],['العملاء النشطون',active],['العملاء الموقوفون',suspended],['مديرو العملاء',managerRows]])if(result.error)throw new Error(label+': '+result.error.message);
  $('clientSummaryTotal').textContent=Number(all.count||0).toLocaleString('ar-EG');
  $('clientSummaryActive').textContent=Number(active.count||0).toLocaleString('ar-EG');
  $('clientSummarySuspended').textContent=Number(suspended.count||0).toLocaleString('ar-EG');
  $('clientSummaryManagers').textContent=Number(managerRows.count||0).toLocaleString('ar-EG');
  return true;
 }
 
 async function loadClientDirectory(){
  if(!state.user||!state.platformOwner)return false;
  const host=$('clientList');if(!host)return false;
  const requestToken=++state.clientDirectoryRequestToken,userId=state.user.id;
  const isCurrent=()=>requestToken===state.clientDirectoryRequestToken&&state.platformOwner===true&&state.user?.id===userId;
  host.setAttribute('aria-busy','true');
  try{
   // Snapshot every filter at request start. A later search/sort/page request supersedes this one.
   const rawTerm=$('clientSearch')?.value||'';
   const term=rawTerm.trim().replace(/[%,().]/g,' ').replace(/["'\\]/g,' ').replace(/\s+/g,' ').slice(0,80).trim();
   const status=$('clientStatusFilter')?.value||'all';
   const sortKeys=['created_at','code','name','industry','status'];
   const sort=sortKeys.includes(state.clientSort)?state.clientSort:'created_at';
   const ascending=Boolean(state.clientSortAsc);
   const page=Math.max(1,Number(state.clientDirectoryPage)||1),size=Math.max(1,Number(state.clientDirectoryPageSize)||25);
   let managerClientIds=[];
   if(term){
    const matchedClientIds=new Set();let managerOffset=0;const managerPageSize=500;
    while(true){
     const managers=await db.from('count_client_members').select('client_id,count_roles!inner(role_key,scope)').eq('count_roles.role_key','client_admin').eq('count_roles.scope','client').or('display_name.ilike.%'+term+'%,username.ilike.%'+term+'%').order('client_id',{ascending:true}).order('id',{ascending:true}).range(managerOffset,managerOffset+managerPageSize-1);
     if(!isCurrent())return false;
     if(managers.error)throw managers.error;
     const managerPage=managers.data||[];for(const member of managerPage)if(member.client_id)matchedClientIds.add(member.client_id);
     if(managerPage.length<managerPageSize)break;managerOffset+=managerPageSize;
    }
    managerClientIds=[...matchedClientIds];
   }
   let q=db.from('count_clients').select('id,code,name,industry,contact_name,contact_email,contact_phone,default_timezone,default_currency,status,created_at',{count:'exact'}).order(sort,{ascending}).order('id',{ascending:true});
   if(status!=='all')q=q.eq('status',status);
   if(term){
    const clientFields=['name','code','industry','contact_name','contact_email','contact_phone'].map(key=>key+'.ilike.%'+term+'%').join(',');
    const filters=managerClientIds.length?[clientFields,'id.in.('+managerClientIds.join(',')+')'].join(','):clientFields;
    q=q.or(filters);
   }
   const {data,error,count}=await q.range((page-1)*size,page*size-1);
   if(!isCurrent())return false;
   if(error)throw error;
   const clientRows=data||[],clientIds=clientRows.map(client=>client.id);
   const managerRows=[];
   if(clientIds.length){
    let managerOffset=0;const managerPageSize=500;
    while(true){
     const result=await db.from('count_client_members').select('id,client_id,user_id,role_id,display_name,username,status,created_at,count_roles!inner(role_key,name,scope)').in('client_id',clientIds).eq('count_roles.role_key','client_admin').eq('count_roles.scope','client').order('created_at',{ascending:false}).order('id',{ascending:true}).range(managerOffset,managerOffset+managerPageSize-1);
     if(!isCurrent())return false;
     if(result.error)throw result.error;
     const managerPage=result.data||[];managerRows.push(...managerPage);
     if(managerPage.length<managerPageSize)break;managerOffset+=managerPageSize;
    }
   }
   if(!isCurrent())return false;
   const total=Number(count||0),pages=Math.max(1,Math.ceil(total/size));
   // Commit the row snapshot only after the client query and every manager relation page succeed.
   state.clientDirectoryRows=clientRows;
   state.clientDirectoryManagers=managerRows;
   state.clientDirectoryTotal=total;
   const managerByClient=new Map();
   for(const member of managerRows){if(!managerByClient.has(member.client_id))managerByClient.set(member.client_id,[]);managerByClient.get(member.client_id).push(member);}
   const headers=[['code','الكود'],['name','اسم العميل'],['industry','النشاط'],['contact_name','مسؤول التواصل'],['status','الحالة'],['created_at','تاريخ التسجيل']];
   const headerHtml=headers.map(([key,label])=>'<th><button type="button" class="cf-client-sort" data-client-sort="'+key+'">'+label+(sort===key?(ascending?' ↑':' ↓'):' ↕')+'</button></th>').join('');
   host.innerHTML=clientRows.length
    ?'<table class="cf-client-table"><thead><tr>'+headerHtml+'<th>مدير العميل</th><th>التواصل والتهيئة</th><th>إجراءات</th></tr></thead><tbody>'+clientRows.map(client=>{
      const managers=managerByClient.get(client.id)||[];
      const managerHtml=managers.length?managers.map(member=>'<div><b>'+esc(member.display_name||'مدير دون اسم')+'</b><span class="sub" dir="auto">@'+esc(member.username||'—')+' · '+esc(clientStatusLabel(member.status))+'</span></div>').join(''):'<span class="pill warn">لم يُعيّن مدير عميل</span>';
      const contact=[client.contact_email,client.contact_phone].filter(Boolean).map(esc).join('<br>');
      const actions='<div class="cf-client-row-actions"><button type="button" class="soft" data-client-edit="'+esc(client.id)+'">فتح / تعديل</button><button type="button" class="soft" data-client-locations="'+esc(client.id)+'">الفروع والمواقع</button><button type="button" class="primary" data-client-managers="'+esc(client.id)+'">المديرون ('+managers.length+')</button></div>';
      return '<tr><td><b>'+esc(client.code)+'</b></td><td><b>'+esc(client.name)+'</b><span class="sub">'+esc(client.default_currency||'EGP')+' · '+esc(client.default_timezone||'—')+'</span></td><td>'+esc(client.industry||'—')+'</td><td>'+esc(client.contact_name||'—')+'</td><td>'+clientStatusPill(client.status)+'</td><td>'+date(client.created_at)+'</td><td class="cf-client-manager-cell">'+managerHtml+'</td><td>'+(contact||'<span class="muted">غير مسجل</span>')+'</td><td>'+actions+'</td></tr>';
     }).join('')+'</tbody></table>'
    :'<div class="empty"><b>لا توجد نتائج مطابقة</b></div>';
   host.querySelectorAll('[data-client-sort]').forEach(button=>button.onclick=()=>{
    const key=button.dataset.clientSort;
    if(state.clientSort===key)state.clientSortAsc=!state.clientSortAsc;else{state.clientSort=key;state.clientSortAsc=true;}
    state.clientDirectoryPage=1;loadClientDirectory().catch(error=>fail('تعذر ترتيب دليل العملاء',error));
   });
   host.querySelectorAll('[data-client-edit]').forEach(button=>button.onclick=()=>{const client=state.clientDirectoryRows.find(row=>row.id===button.dataset.clientEdit);if(client)openClientModal(client);});
   host.querySelectorAll('[data-client-locations]').forEach(button=>button.onclick=()=>openClientLocations(button.dataset.clientLocations).catch(error=>fail('تعذر فتح فروع العميل ومواقعه',error)));
   host.querySelectorAll('[data-client-managers]').forEach(button=>button.onclick=()=>openClientManagers(button.dataset.clientManagers));
   $('clientResultCount').textContent='عرض '+(total?(page-1)*size+1:0)+'–'+Math.min(page*size,total)+' من '+total.toLocaleString('ar-EG')+' عميل';
   $('clientPagination').innerHTML='<span class="hint">الصفحة '+page+' من '+pages+' · '+size+' سجلاً في الصفحة</span><div class="actions"><button id="clientPagePrev" class="soft" type="button" '+(page<=1?'disabled':'')+'>السابق</button><button id="clientPageNext" class="soft" type="button" '+(page>=pages?'disabled':'')+'>التالي</button></div>';
   $('clientPagePrev').onclick=()=>{if(state.clientDirectoryPage>1){state.clientDirectoryPage--;loadClientDirectory().catch(error=>fail('تعذر تحميل صفحة العملاء',error));}};
   $('clientPageNext').onclick=()=>{if(state.clientDirectoryPage<pages){state.clientDirectoryPage++;loadClientDirectory().catch(error=>fail('تعذر تحميل صفحة العملاء',error));}};
   return true;
```

## Tab activation: reload the Clients directory when the owner opens the tab

**Source lines:** `5666-5666`

```javascript
   if(tab==='clients'&&state.platformOwner)loadClients();
```

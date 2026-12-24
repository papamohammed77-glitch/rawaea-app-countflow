# Supervisor JavaScript — 451–640

Source range: Countflow-supervisor.html 451–640 (verbatim).

~~~javascript
  root.oninput=event=>{if(event.target?.id!=='missionTeamSearch')return;const select=root.querySelector('#missionTeamCandidate'),term=event.target.value.trim().toLowerCase(),selected=select.value;select.innerHTML='<option value="">اختر عدّاداً نشطاً</option>'+candidates.filter(row=>String(row.display_name||'').toLowerCase().includes(term)).map(row=>'<option value="'+esc(row.user_id)+'">'+esc(row.display_name||'عداد')+'</option>').join('');if(candidates.some(row=>String(row.user_id)===selected&&String(row.display_name||'').toLowerCase().includes(term)))select.value=selected};
 }catch(error){console.warn('[CountFlow Supervisor] mission team load failed',error);root.innerHTML='<div class="heat-empty">تعذر تحميل فريق العملية. '+esc(friendlyErrorMessage(error))+'</div>'}
}
async function openMissionTeamManager(sessionId){
 if(!window.Swal||typeof window.Swal.fire!=='function')return toast('تعذر فتح إدارة فريق العملية.',true);
 const operation=(sessionRows||[]).find(row=>String(row.id)===String(sessionId));if(!operation)return toast('العملية غير متاحة في قائمة تكليفاتك.',true);
 await window.Swal.fire({title:'فريق العملية',html:'<div id="missionTeamDialog"><div class="heat-empty">جار تحميل فريق العملية…</div></div>',width:'min(760px,96vw)',showConfirmButton:false,showCancelButton:true,cancelButtonText:'إغلاق',allowOutsideClick:true,allowEscapeKey:true,didOpen:()=>populateMissionTeamDialog(sessionId,window.Swal.getHtmlContainer()?.querySelector('#missionTeamDialog'))});
}
function renderSelectedOperationSummary(){
 if(!session){$('selectedOperationStatus').textContent='لا توجد عملية';$('selectedOperationSummary').textContent='لا توجد عملية محددة.';return}
 const loc=locationRows.find(x=>x.id===(session.site_location_id||session.branch_location_id));$('selectedOperationStatus').textContent=statusLabel(session.status);
 $('selectedOperationSummary').textContent=[session.name,session.operation_code||'',loc?.name||'',operationScheduleLabel(session)].filter(Boolean).join(' · ');
}
function renderOperationLists(){
 const todayRows=sessionRows.filter(x=>['today','ongoing','unscheduled'].includes(operationBucket(x)));
 todayRows.sort((a,b)=>Number(['active','paused','review'].includes(b.status))-Number(['active','paused','review'].includes(a.status))||String(a.planned_start_at||a.created_at||'').localeCompare(String(b.planned_start_at||b.created_at||'')));
 $('todayCount').textContent=String(todayRows.length);$('todayOperations').innerHTML=todayRows.map(row=>renderOperationCard(row,true)).join('')||(sessionRows.length?'<div class="heat-empty">لا توجد عمليات لليوم.</div>':'<div class="heat-empty">لا توجد مهام مسندة إليك حالياً.</div>');
 const term=String($('operationSearch')?.value||'').trim().toLowerCase(),status=$('operationStatusFilter')?.value||'all';
 const filtered=sessionRows.filter(x=>(status==='all'||x.status===status)&&(!term||[x.name,x.operation_code,x.operation_type,locationRows.find(l=>l.id===(x.site_location_id||x.branch_location_id))?.name].some(v=>String(v||'').toLowerCase().includes(term))));
 $('operationCount').textContent=String(filtered.length);$('operationsList').innerHTML=filtered.map(row=>renderOperationCard(row,false)).join('')||(sessionRows.length?'<div class="heat-empty">لا توجد عمليات مطابقة.</div>':'<div class="heat-empty">لا توجد مهام مسندة إليك حالياً.</div>');renderSelectedOperationSummary();
}
// Preserve the chosen operation on refresh; never infer or auto-select a session.
 async function selectSession(sessionId){
 const next=sessionRows.find(x=>x.id===sessionId);if(!next)return;
 if(session?.id!==next.id){if(!$('entryDetailModal').classList.contains('hidden'))closeEntryDetails();if(!$('rotationModal').classList.contains('hidden'))closeRotationModal()}
 session=next;$('monitorSessionSelect').value=next.id;$('assignLocation').value='';renderAssignmentLocationOptions();renderOperationLists();
 await Promise.all([loadSupervisorTab(),loadProducts()]);await subscribe();
}
async function loadSessions(){
 if(!project||!member?.id){
  sessionRows=[];session=null;$('monitorSessionSelect').innerHTML='<option value="">لا توجد مهام مسندة إليك حالياً</option>';$('monitorSessionSelect').value='';$('monitorSessionSelect').disabled=true;
  renderOperationLists();renderAssignmentLocationOptions();return;
 }
 const {data,error}=await sb.from('count_sessions').select('id,project_id,name,status,supervisor_member_id,created_at,started_at,closed_at,planned_start_at,planned_end_at,schedule_timezone,operation_code,operation_type,branch_location_id,site_location_id').eq('project_id',project.id).eq('supervisor_member_id',member.id).order('created_at',{ascending:false}).limit(500);
 if(error){console.warn('Supervisor sessions load failed',error);toast('تعذر تحميل جلسات المتابعة. حاول مرة أخرى.');return}
 sessionRows=data||[];session=sessionRows.find(x=>x.id===session?.id)||null;
 $('monitorSessionSelect').innerHTML='<option value="">اختر عملية</option>'+sessionRows.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.name)+' · '+esc(statusLabel(x.status))+'</option>').join('');$('monitorSessionSelect').value=session?.id||'';
 if(!$('monitorSessionSelect').dataset.bound){$('monitorSessionSelect').addEventListener('change',e=>{if(e.target.value)selectSession(e.target.value);else{session=null;$('assignLocation').value='';renderAssignmentLocationOptions();renderOperationLists();loadSupervisorTab()}});$('monitorSessionSelect').dataset.bound='1'}
 renderOperationLists();renderAssignmentLocationOptions();
}async function loadSessionCounterMembers(sessionId){
 const projectId=project?.id||null;if(!projectId||!sessionId)return [];
 const {data:assignments,error:assignmentError}=await sb.from('count_assignments').select('member_id').eq('project_id',projectId).eq('session_id',sessionId).in('status',['assigned','active','paused','done']);
 if(assignmentError)throw assignmentError;
 const ids=[...new Set((assignments||[]).map(x=>x.member_id).filter(Boolean))];
 if(!ids.length)return [];
 const {data,error}=await sb.from('count_members').select('id,user_id,display_name,username,role,status,last_seen_at,created_at').eq('project_id',projectId).in('id',ids).order('display_name',{ascending:true});
 if(error)throw error;
 return data||[];
}
async function openEntryDetails(productId,productName){
 if(!session||!productId)return;
 entryDetailState={productId,productName:productName||'تفاصيل الصنف',page:0,pageSize:50,total:0,busy:false,requestToken:0,locationId:'',memberId:'',search:''};
 $('entryDetailTitle').textContent=entryDetailState.productName;
 $('entryDetailMeta').textContent=(project?.name||'')+' · '+(session?.name||'')+' · نتائج العد المسجلة حسب الصنف والموقع والعضو';
 $('entryDetailSearch').value='';
 $('entryDetailLocation').innerHTML='<option value="">كل المواقع</option>'+locationRows.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.code||'')+' · '+esc(x.name)+'</option>').join('');
 try{entryDetailMembers=(await loadSessionCounterMembers(session.id)).map(({id,display_name,username})=>({id,display_name,username}));}
 catch(error){console.warn('Supervisor detail members failed',error);toast('تعذر تحميل أسماء الفريق في شاشة التفاصيل.',true);return}
 $('entryDetailMember').innerHTML='<option value="">كل أفراد الفريق</option>'+entryDetailMembers.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.display_name)+' · '+esc(x.username||'')+'</option>').join('');
 $('entryDetailModal').classList.remove('hidden');
 $('entryDetailModal').setAttribute('aria-hidden','false');
 await loadEntryDetailPage();
 $('closeEntryDetails').focus();
}
async function loadEntryDetailPage(quiet=false){
 if(!session||!entryDetailState.productId)return;
 const requestToken=++entryDetailState.requestToken,sessionId=session.id,productId=entryDetailState.productId,page=entryDetailState.page;
 entryDetailState.busy=true;
 $('entryDetailTable').innerHTML='<div class="heat-empty">جار تحميل تفاصيل العد...</div>';
 try{
  const from=page*entryDetailState.pageSize;
  let q=sb.from('count_entries').select('id,quantity,unit,scan_code,counted_at,member_id,product_id,location_id,note,base_quantity,count_round,revision',{count:'exact'})
   .eq('project_id',project.id).eq('session_id',sessionId).eq('product_id',productId).order('counted_at',{ascending:false});
  if(entryDetailState.locationId)q=q.eq('location_id',entryDetailState.locationId);
  if(entryDetailState.memberId)q=q.eq('member_id',entryDetailState.memberId);
  const term=String(entryDetailState.search||'').replace(/[%,().]/g,' ').trim().slice(0,80);
  if(term)q=q.or('scan_code.ilike.%'+term+'%,note.ilike.%'+term+'%');
  const {data,error,count}=await q.range(from,from+entryDetailState.pageSize-1);
  if(error)throw error;
  if(session?.id!==sessionId||entryDetailState.productId!==productId||requestToken!==entryDetailState.requestToken)return;
  const rows=data||[];entryDetailState.total=Number(count||0);
  const memberMap=Object.fromEntries(entryDetailMembers.map(x=>[x.id,x.display_name||x.username||'عضو']));
  const locationMap=Object.fromEntries(locationRows.map(x=>[x.id,(x.code?x.code+' · ':'')+x.name]));
  const ids=rows.map(x=>x.id);let evidence=[];
  if(ids.length){
   const {data:images,error:imageError}=await sb.from('count_entry_images').select('entry_id,storage_path').eq('project_id',project.id).in('entry_id',ids);
   if(imageError)console.warn('Supervisor detail evidence metadata failed',imageError);
   evidence=images||[];
  }
  const paths=[...new Set(evidence.map(x=>x.storage_path).filter(Boolean))];let signed={};
  if(paths.length){const {data:urls,error:urlError}=await sb.storage.from('counting-evidence').createSignedUrls(paths,3600);if(urlError)console.warn('Supervisor detail evidence URLs failed',urlError);for(const x of urls||[])if(x.path&&x.signedUrl)signed[x.path]=x.signedUrl;}
  const evidenceByEntry={};for(const x of evidence)(evidenceByEntry[x.entry_id]??=[]).push(x);
  if(session?.id!==sessionId||entryDetailState.productId!==productId||requestToken!==entryDetailState.requestToken)return;
  $('entryDetailTable').innerHTML=rows.length?'<table><thead><tr><th>تاريخ ووقت العد</th><th>المندوب</th><th>الموقع / الرف</th><th>الكمية المدخلة</th><th>الوحدة</th><th>كمية الأساس</th><th>الجولة / المراجعة</th><th>ملاحظة</th><th>الدليل</th></tr></thead><tbody>'+rows.map(x=>{
   const proofs=evidenceByEntry[x.id]||[],url=proofs[0]?signed[proofs[0].storage_path]:null;
   return '<tr><td>'+new Date(x.counted_at).toLocaleString('ar-EG')+'</td><td>'+esc(memberMap[x.member_id]||'—')+'</td><td>'+esc(locationMap[x.location_id]||'بدون موقع')+'</td><td><b>'+Number(x.quantity).toLocaleString('ar-EG')+'</b></td><td>'+esc(x.unit||'—')+'</td><td>'+((x.base_quantity===null||x.base_quantity===undefined)?'—':Number(x.base_quantity).toLocaleString('ar-EG'))+'</td><td>'+Number(x.count_round||1)+' / '+Number(x.revision||1)+'</td><td>'+esc(x.note||'—')+'</td><td>'+(url?'<a href="'+esc(url)+'" target="_blank" rel="noopener">عرض الصورة</a>':(proofs.length?'تعذر إنشاء الرابط':'—'))+'</td></tr>';
  }).join('')+'</tbody></table>':'<div class="heat-empty">لا توجد عمليات عد تطابق هذه الفلاتر.</div>';
  const pages=Math.max(1,Math.ceil(entryDetailState.total/entryDetailState.pageSize));
  $('entryDetailPageInfo').textContent='صفحة '+(page+1)+' من '+pages+' · '+entryDetailState.total.toLocaleString('ar-EG')+' عملية عد';
  $('entryDetailPrev').disabled=page<=0;$('entryDetailNext').disabled=(page+1)>=pages;
 }catch(error){
  console.warn('Supervisor entry details failed',error);
  $('entryDetailTable').innerHTML='<div class="heat-empty">تعذر تحميل التفاصيل. تحقق من الاتصال ثم أعد المحاولة.</div>';
  if(!quiet)toast('تعذر تحميل تفاصيل الصنف.',true);
 }finally{if(entryDetailState.productId===productId&&requestToken===entryDetailState.requestToken)entryDetailState.busy=false;}
}
function closeEntryDetails(){
 $('entryDetailModal').classList.add('hidden');$('entryDetailModal').setAttribute('aria-hidden','true');
 entryDetailState.productId=null;entryDetailState.requestToken++;entryDetailState.busy=false;clearTimeout(entryDetailSearchTimer);
}
let shelfImageRequestToken=0;
async function loadShelfImages(){
 const box=$('shelfImagesList');if(!box)return;
 if(!session||!project){box.innerHTML='<div class="heat-empty">لا توجد عملية محددة.</div>';return}
 const token=++shelfImageRequestToken,sessionId=session.id,projectId=project.id;
 box.innerHTML='<div class="heat-empty">جارٍ تحميل صور الأرفف…</div>';
 try{
  const {data:rows,error}=await sb.from('count_shelf_images').select('id,project_id,session_id,member_id,location_id,storage_path,mime_type,size_bytes,created_at').eq('project_id',projectId).eq('session_id',sessionId).order('created_at',{ascending:false}).limit(80);
  if(error)throw error;
  if(token!==shelfImageRequestToken||session?.id!==sessionId||project?.id!==projectId)return;
  if(!rows?.length){box.innerHTML='<div class="heat-empty">لا توجد صور أرفف مسجلة لهذه الجلسة حتى الآن.</div>';return}
  const memberIds=[...new Set(rows.map(x=>x.member_id).filter(Boolean))],locationIds=[...new Set(rows.map(x=>x.location_id).filter(Boolean))],paths=[...new Set(rows.map(x=>x.storage_path).filter(Boolean))];
  const [members,locations,signed]=await Promise.all([
   memberIds.length?sb.from('count_members').select('id,display_name,username').eq('project_id',projectId).in('id',memberIds):Promise.resolve({data:[],error:null}),
   locationIds.length?sb.from('count_locations').select('id,name,code').eq('project_id',projectId).in('id',locationIds):Promise.resolve({data:[],error:null}),
   paths.length?sb.storage.from('shelf-images').createSignedUrls(paths,900):Promise.resolve({data:[],error:null})
  ]);
  if(token!==shelfImageRequestToken||session?.id!==sessionId||project?.id!==projectId)return;
  if(members.error)throw members.error;if(locations.error)throw locations.error;
  if(signed.error)console.warn('Supervisor shelf image signing failed',signed.error);
  const memberMap=Object.fromEntries((members.data||[]).map(x=>[x.id,x.display_name||x.username||'مندوب']));
  const locationMap=Object.fromEntries((locations.data||[]).map(x=>[x.id,(x.code?x.code+' · ':'')+x.name]));
  const urlMap=Object.fromEntries((signed.data||[]).filter(x=>x.path&&x.signedUrl).map(x=>[x.path,x.signedUrl]));
  box.innerHTML=rows.map(row=>{
   const url=urlMap[row.storage_path],location=locationMap[row.location_id]||'موقع غير محدد';
   const date=row.created_at?new Date(row.created_at).toLocaleString('ar-EG'):'—',size=(Number(row.size_bytes||0)/1024).toFixed(0)+' KB';
   return '<article class="shelf-image-card">'+(url?'<a href="'+esc(url)+'" target="_blank" rel="noopener noreferrer" aria-label="فتح صورة الرف"><img src="'+esc(url)+'" alt="صورة الرف في '+esc(location)+'" loading="lazy" decoding="async"></a>':'<div class="heat-empty">تعذر إنشاء رابط الصورة</div>')+'<strong>'+esc(location)+'</strong><small>'+esc(memberMap[row.member_id]||'مندوب')+' · '+esc(date)+'</small><small>'+esc(size)+' · '+esc(row.mime_type)+'</small></article>';
  }).join('');
 }catch(error){if(token!==shelfImageRequestToken)return;console.warn('Supervisor shelf images load failed',error);box.innerHTML='<div class="heat-empty">تعذر تحميل صور الأرفف. تحقق من صلاحية القراءة والاتصال ثم أعد المحاولة.</div>'}
}

function pendingFieldKindLabel(kind){return kind==='site'?'فرع / موقع':kind==='shelf'?'رف':'صنف'}
function renderPendingIntakes(){
 const box=$('pendingIntakesRows');if(!box)return;
 if(!session){$('pendingIntakeCount').textContent='0';box.innerHTML='<div class="heat-empty">اختر عملية لعرض سجلاتها.</div>';return}
 const rows=supervisorPendingIntakes||[];
 const resolutionMap=new Map((supervisorPendingResolutions||[]).map(row=>[row.intake_id,row]));
 const intakeById=new Map(rows.map(row=>[row.id,row]));
 const duplicateCounts=new Map();
 for(const row of rows){
  const key=[row.scan_kind,String(row.scan_code||'').trim().toLocaleLowerCase(),
   row.site_parent_location_id||row.site_location_id||row.site_intake_id||'',
   row.shelf_location_id||row.shelf_intake_id||''].join('|');
  duplicateCounts.set(key,(duplicateCounts.get(key)||0)+1);
 }
 const unresolved=rows.filter(row=>!resolutionMap.has(row.id));
 $('pendingIntakeCount').textContent=unresolved.length.toLocaleString('ar-EG');
 if(!rows.length){box.innerHTML='<div class="heat-empty">لا توجد سجلات ميدانية مجهولة لهذه العملية.</div>';return}
 box.innerHTML=rows.map(row=>{
  const resolution=resolutionMap.get(row.id),resolved=!!resolution;
  const duplicateKey=[row.scan_kind,String(row.scan_code||'').trim().toLocaleLowerCase(),
   row.site_parent_location_id||row.site_location_id||row.site_intake_id||'',
   row.shelf_location_id||row.shelf_intake_id||''].join('|');
  const duplicateCount=duplicateCounts.get(duplicateKey)||0;
  const duplicate=duplicateCount>1?'<span class="pending-field-duplicate"><i class="fa-solid fa-copy" aria-hidden="true"></i> مكرر ×'+duplicateCount+'</span>':'';
  const kind=row.scan_kind==='product'&&row.product_id?'صنف معروف · يحتاج استكمال سياق الموقع':pendingFieldKindLabel(row.scan_kind)+' غير معروف';
  const siteRow=row.site_intake_id?intakeById.get(row.site_intake_id):null;
  const shelfRow=row.shelf_intake_id?intakeById.get(row.shelf_intake_id):null;
  const siteLocationId=row.site_location_id||resolutionMap.get(row.site_intake_id)?.resolved_location_id||(row.scan_kind==='site'?resolution?.resolved_location_id:null);
  const site=locationRows.find(item=>item.id===siteLocationId)?.name||siteRow?.scan_code||'غير مكتمل';
  const shelfLocationId=row.shelf_location_id||resolutionMap.get(row.shelf_intake_id)?.resolved_location_id||(row.scan_kind==='shelf'?resolution?.resolved_location_id:null);
  const shelf=locationRows.find(item=>item.id===shelfLocationId)?.name||shelfRow?.scan_code||(row.scan_kind==='site'?'—':'غير مكتمل');
  const who=projectMembers.find(item=>item.id===row.member_id);
  const memberName=who?.display_name||who?.username||row.member_id||'—';
  const time=row.counted_at||row.created_at;
  const stamp=time?new Date(time).toLocaleString('ar-EG'):'—';
  const quantity=row.scan_kind==='product'?(row.quantity??'—'):'—';
  const status=resolved?(resolution.count_entry_id?'معتمد · أضيف إلى سجل العد':'تم ربط الكيان'):'معلق · بانتظار المراجع';
  const approvedUnit=resolved&&resolution.approved_unit?' · وحدة الاعتماد: '+esc(resolution.approved_unit):'';
  return '<article class="pending-field-card '+(resolved?'is-resolved':'')+'"><div style="display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap"><b>'+esc(kind)+'</b><span>'+duplicate+'<span class="pending-field-state">'+esc(status)+'</span></span></div><div class="pending-field-code">الباركود: '+esc(row.scan_code||'—')+'</div><div class="pending-field-meta"><span>الكمية: '+esc(quantity)+'</span><span>الوحدة الميدانية: '+esc(row.unit||'—')+'</span><span>العداد: '+esc(memberName)+'</span><span>الجهاز: '+esc(row.device_id||'—')+'</span><span>التوقيت: '+esc(stamp)+'</span></div><div class="pending-field-meta"><span>الموقع: '+esc(site)+'</span><span>الرف: '+esc(shelf)+'</span>'+approvedUnit+'</div></article>';
 }).join('');
}

async function loadUnknownCountEntries(){
 const panel=document.getElementById('unknownCountEntriesPanel');
 const rowsEl=document.getElementById('unknownCountEntriesRows');
 const countEl=document.getElementById('unknownCountEntriesCount');
 if(!panel||!rowsEl||!countEl)return;
 const token=++unknownCountEntriesRequest,projectId=project?.id||null,sessionId=session?.id||null;
 if(!projectId||!sessionId){panel.classList.add('hidden');rowsEl.innerHTML='';countEl.textContent='0';return}
~~~

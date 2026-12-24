# code_02b — Supervisor JavaScript

Source: `Countflow-supervisor.html` lines 261–430. Verbatim.

```javascript
  const parentId=String(row.parent_id||'');
  if(!children.has(parentId))children.set(parentId,[]);
  children.get(parentId).push(row);
 }
 for(const rows of children.values())rows.sort((a,b)=>Number(a.sort_order||0)-Number(b.sort_order||0)||String(a.name||'').localeCompare(String(b.name||''),'ar'));
 const ordered=[],visited=new Set(),queue=[String(rootId)];
 for(let cursor=0;cursor<queue.length;cursor++){
  const id=queue[cursor];if(visited.has(id))continue;visited.add(id);
  const row=byId.get(id);if(row)ordered.push(row);
  for(const child of children.get(id)||[])if(!visited.has(String(child.id)))queue.push(String(child.id));
 }
 return ordered;
}
function assignmentLocationOptionLabel(row,byId){
 const path=[],seen=new Set();let current=row;
 while(current&&!seen.has(String(current.id))){
  seen.add(String(current.id));
  path.unshift([current.code,current.name].filter(Boolean).join(' · ')||'موقع');
  current=byId.get(String(current.parent_id||''));
 }
 return path.join(' › ');
}
function renderAssignmentLocationOptions(){
 const select=$('assignLocation'),hint=$('assignLocationScopeHint');if(!select)return;
 const previous=select.value;
 if(!session){
  select.innerHTML='<option value="">اختر عملية أولاً</option>';select.value='';select.disabled=true;
  if(hint)hint.textContent='اختر عملية أولاً لعرض مواقعها وأرففها فقط.';
  return;
 }
 const allowed=assignableLocationsForSession(),byId=new Map(locationRows.map(row=>[String(row.id),row]));
 const rootId=session.site_location_id||session.branch_location_id||null,root=rootId?byId.get(String(rootId)):null;
 select.innerHTML='<option value="">كل مواقع العملية</option>'+allowed.map(row=>'<option value="'+esc(row.id)+'">'+esc(assignmentLocationOptionLabel(row,byId))+'</option>').join('');
 select.value=allowed.some(row=>String(row.id)===String(previous))?previous:'';
 const canEdit=['planned','active','paused','review'].includes(session.status);
 select.disabled=!canEdit;
 if(hint)hint.textContent=root?'النطاق: '+(root.name||root.code||'الموقع المحدد')+'؛ الخيارات محصورة في هذا الموقع والمواقع التابعة له.':'هذه عملية قديمة بلا موقع محدد؛ تظهر مواقع المشروع المتاحة وفق صلاحيات المشرف.';
}
async function loadLocations(){
 locationRows=[];renderAssignmentLocationOptions();
 try{locationRows=await fetchAllRows('count_locations','id,code,name,location_type,parent_id,sort_order',[{op:'eq',key:'project_id',value:project.id}]);}
 catch(e){console.warn('Supervisor locations load failed',e);toast('تعذر تحميل المواقع. حاول مرة أخرى.',true);renderAssignmentLocationOptions();return}
 renderAssignmentLocationOptions();$('locationTotal').textContent=locationRows.length;
}async function loadAssignments(){
 assignmentRows=[];if(!session){$('assignmentList').textContent='لا توجد عملية محددة.';$('teamSessionStatus').textContent='لا توجد عملية';$('assignTask').disabled=true;$('assignMember').disabled=true;renderAssignmentLocationOptions();renderAssignedRoster();return}
 $('teamSessionStatus').textContent=statusLabel(session.status);const canEdit=['planned','active','paused','review'].includes(session.status),canAssign=canEdit&&countCapableMembers.length>0;
 $('assignTask').disabled=!canAssign;$('assignMember').disabled=!canAssign;renderAssignmentLocationOptions();
 try{const {data,error}=await sb.from('count_assignments').select('id,project_id,session_id,member_id,location_id,status,assigned_at').eq('project_id',project.id).eq('session_id',session.id).order('assigned_at',{ascending:false}).limit(2000);if(error)throw error;assignmentRows=data||[]}
 catch(e){console.warn('Supervisor assignments load failed',e);$('assignmentList').textContent='تعذر تحميل توزيع الفريق. حاول تحديث القائمة.';return}
 const assignedCounterIds=new Set(assignmentRows.filter(x=>['assigned','active','paused','done'].includes(x.status)).map(x=>String(x.member_id)));
 $('activeMembers').textContent=assignedCounterIds.size.toLocaleString('ar-EG');
 const mm=Object.fromEntries(projectMembers.map(x=>[x.id,x])),locationById=new Map(locationRows.map(x=>[String(x.id),x]));
 $('assignmentList').innerHTML=assignmentRows.map(x=>{
  const state=x.status==='paused'?'راحة':statusLabel(x.status),location=locationById.get(String(x.location_id||'')),scope=location?assignmentLocationOptionLabel(location,locationById):'كل المواقع';
  const action=canEdit&&['assigned','active'].includes(x.status)?'<button class="soft" data-rotate-assignment="'+esc(x.member_id)+'" data-location-id="'+esc(x.location_id||'')+'">إراحة / تبديل</button>':canEdit&&x.status==='paused'?'<button class="primary" data-resume-assignment="'+esc(x.member_id)+'" data-location-id="'+esc(x.location_id||'')+'">استئناف</button>':'<span class="pill">سجل محفوظ</span>';
  return '<div class="assignment-card"><div class="grow"><b>'+esc(mm[x.member_id]?.display_name||'مندوب')+'</b><br><small class="muted">'+esc(mm[x.member_id]?.username||'')+' · '+esc(scope)+' · '+esc(state)+'</small></div>'+action+'</div>';
 }).join('')||'<div class="heat-empty">لا توجد إسنادات لهذه العملية.</div>';
 renderAssignedRoster();
}
function renderAssignedRoster(){
 if(!$('membersList'))return;
 if(!session){$('membersList').textContent='لا توجد عملية محددة.';return}
 const grouped=new Map(),locationById=new Map(locationRows.map(x=>[String(x.id),x]));
 assignmentRows.forEach(a=>{
  const m=projectMembers.find(x=>x.id===a.member_id);if(!m)return;
  if(!grouped.has(m.id))grouped.set(m.id,{member:m,scopes:[]});
  const location=locationById.get(String(a.location_id||'')),scope=location?assignmentLocationOptionLabel(location,locationById):'كل المواقع';
  grouped.get(m.id).scopes.push(scope+' · '+(a.status==='paused'?'راحة':statusLabel(a.status)));
 });
 const rows=[...grouped.values()];
 $('membersList').innerHTML=rows.map(x=>'<div class="row" style="padding:9px 0;border-bottom:1px solid var(--line)"><div class="grow"><b>'+esc(x.member.display_name||x.member.username||'عضو')+'</b><br><small class="muted">'+esc(roleLabel(x.member.role))+' · '+esc(x.scopes.join(' / '))+'</small></div></div>').join('')||'<div class="heat-empty">لا يوجد أعضاء مسندون لهذه العملية.</div>';
}
function supervisorLocationDescendantOrSelf(locationId,ancestorId){
 if(!locationId||!ancestorId)return false;
 const byId=new Map(locationRows.map(row=>[String(row.id),row]));
 let current=byId.get(String(locationId));const visited=new Set();
 while(current&&!visited.has(String(current.id))){
  if(String(current.id)===String(ancestorId))return true;
  visited.add(String(current.id));current=byId.get(String(current.parent_id||''))||null;
 }
 return false;
}
function supervisorAssignmentScopesOverlap(leftId,rightId){
 if(!leftId||!rightId)return true;
 return supervisorLocationDescendantOrSelf(leftId,rightId)||supervisorLocationDescendantOrSelf(rightId,leftId);
}
function replacementCandidates(memberId,locationId){
 return countCapableMembers.filter(candidate=>candidate.id!==memberId&&!assignmentRows.some(a=>
  a.member_id===candidate.id&&['assigned','active','paused','done'].includes(a.status)
  &&supervisorAssignmentScopesOverlap(locationId||null,a.location_id||null)));
}
function openRotationModal(memberId,locationId){
 if(!session||!['planned','active','paused','review'].includes(session.status))return toast('لا يمكن تعديل فريق عملية مكتملة أو ملغاة.',true);
 const current=projectMembers.find(x=>x.id===memberId);rotationContext={memberId,locationId:locationId||null};
 const candidates=replacementCandidates(memberId,locationId),locationById=new Map(locationRows.map(x=>[String(x.id),x])),location=locationById.get(String(locationId||'')),scope=location?assignmentLocationOptionLabel(location,locationById):'كل المواقع';
 $('rotationMemberMeta').textContent=(current?.display_name||'عضو')+' · '+scope;
 $('replacementMember').innerHTML='<option value="">اختر البديل</option>'+candidates.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.display_name||x.username||'عضو')+'</option>').join('');
 $('confirmRotation').disabled=!candidates.length;$('rotationModal').classList.remove('hidden');$('rotationModal').setAttribute('aria-hidden','false');$('replacementMember').focus();
}
function closeRotationModal(){$('rotationModal').classList.add('hidden');$('rotationModal').setAttribute('aria-hidden','true');rotationContext=null}
// Pause, resume and replace are server-owned transitions; never delete assignments or append-only count entries from this UI.
 async function runRotation(action){
 if(!session||!rotationContext)return;const replacement=action==='replace'?$('replacementMember').value:null;if(action==='replace'&&!replacement)return toast('اختر العضو البديل.',true);
 const labels={pause:'إراحة العضو مع الاحتفاظ بسجل الإسناد والعد؟',resume:'استئناف إسناد هذا العضو؟',replace:'إراحة العضو الحالي وإسناد البديل إلى النطاق نفسه؟'};
 if(!await confirmSupervisorAction(labels[action]))return;
 const {error}=await sb.rpc('count_rotate_session_member',{p_session_id:session.id,p_member_id:rotationContext.memberId,p_location_id:rotationContext.locationId,p_action:action,p_replacement_member_id:replacement});
 if(error){console.warn('Supervisor rotation failed',error);return toast(friendlyErrorMessage(error),true)}
 closeRotationModal();toast(action==='replace'?'تم تبديل العضو مع حفظ السجل.':action==='pause'?'تمت إراحة العضو.':'تم استئناف الإسناد.');
 await loadAssignments();await Promise.all([loadPresence(),loadKpis()]);
}async function loadProducts(){
 if(!session){$('productTotal').textContent='0';return}
 const {data,error}=await sb.rpc('count_session_kpis',{p_session_id:session.id});
 if(error){console.warn('Supervisor operation product KPI failed',error);$('productTotal').textContent='—';return}
 $('productTotal').textContent=Number(data?.total_products||0).toLocaleString('ar-EG');
}
function operationDayKey(value,timezone){
 if(!value)return '';
 try{const parts=new Intl.DateTimeFormat('en-CA',{timeZone:timezone||'Africa/Cairo',year:'numeric',month:'2-digit',day:'2-digit'}).formatToParts(new Date(value));const part=k=>parts.find(x=>x.type===k)?.value||'';return part('year')+'-'+part('month')+'-'+part('day')}
 catch(_){return new Date(value).toISOString().slice(0,10)}
}
function operationBucket(row){
 const tz=row.schedule_timezone||'Africa/Cairo',today=operationDayKey(new Date(),tz),start=row.planned_start_at||row.started_at||null,end=row.planned_end_at||row.closed_at||null;
 const startDay=operationDayKey(start,tz),endDay=operationDayKey(end,tz);
 if(['active','paused','review'].includes(row.status)&&(!startDay||startDay<today))return 'ongoing';
 if(startDay===today||endDay===today)return 'today';
 if(row.status==='planned'&&!row.planned_start_at)return 'unscheduled';
 if(['active','paused','review'].includes(row.status))return 'ongoing';
 if(row.status==='completed'||row.status==='cancelled')return 'past';
 return 'future';
}
function operationScheduleLabel(row){
 const value=row.planned_start_at||row.started_at||((['active','paused','review','completed'].includes(row.status))?row.created_at:null);if(!value)return 'موعد غير محدد';
 try{return new Intl.DateTimeFormat('ar-EG',{dateStyle:'medium',timeStyle:'short',timeZone:row.schedule_timezone||'Africa/Cairo'}).format(new Date(value))}
 catch(_){return new Date(value).toLocaleString('ar-EG')}
}
function renderOperationCard(row){
 const selected=session?.id===row.id,loc=locationRows.find(x=>x.id===(row.site_location_id||row.branch_location_id)),bucket=operationBucket(row),label=bucket==='ongoing'?'مستمرة':bucket==='unscheduled'?'غير محددة الموعد':statusLabel(row.status);
 return '<button type="button" class="op-card'+(selected?' selected':'')+'" data-open-session="'+esc(row.id)+'" aria-pressed="'+(selected?'true':'false')+'"><strong>'+esc(row.name)+'</strong><small>'+esc(row.operation_code||'')+' · '+esc(statusLabel(row.status))+'</small><small>'+esc(operationScheduleLabel(row))+'</small><small>'+esc(loc?.name||'الموقع غير محدد')+' · '+esc(label)+'</small></button>';
}
function renderSelectedOperationSummary(){
 if(!session){$('selectedOperationStatus').textContent='لا توجد عملية';$('selectedOperationSummary').textContent='لا توجد عملية محددة.';return}
 const loc=locationRows.find(x=>x.id===(session.site_location_id||session.branch_location_id));$('selectedOperationStatus').textContent=statusLabel(session.status);
 $('selectedOperationSummary').textContent=[session.name,session.operation_code||'',loc?.name||'',operationScheduleLabel(session)].filter(Boolean).join(' · ');
}
function renderOperationLists(){
 const todayRows=sessionRows.filter(x=>['today','ongoing','unscheduled'].includes(operationBucket(x)));
 todayRows.sort((a,b)=>Number(['active','paused','review'].includes(b.status))-Number(['active','paused','review'].includes(a.status))||String(a.planned_start_at||a.created_at||'').localeCompare(String(b.planned_start_at||b.created_at||'')));
 $('todayCount').textContent=String(todayRows.length);$('todayOperations').innerHTML=todayRows.map(renderOperationCard).join('')||'<div class="heat-empty">لا توجد عمليات لليوم.</div>';
 const term=String($('operationSearch')?.value||'').trim().toLowerCase(),status=$('operationStatusFilter')?.value||'all';
 const filtered=sessionRows.filter(x=>(status==='all'||x.status===status)&&(!term||[x.name,x.operation_code,x.operation_type,locationRows.find(l=>l.id===(x.site_location_id||x.branch_location_id))?.name].some(v=>String(v||'').toLowerCase().includes(term))));
 $('operationCount').textContent=String(filtered.length);$('operationsList').innerHTML=filtered.map(renderOperationCard).join('')||'<div class="heat-empty">لا توجد عمليات مطابقة.</div>';renderSelectedOperationSummary();
}
// Preserve the chosen operation on refresh; never infer or auto-select a session.
 async function selectSession(sessionId){
 const next=sessionRows.find(x=>x.id===sessionId);if(!next)return;
 if(session?.id!==next.id){if(!$('entryDetailModal').classList.contains('hidden'))closeEntryDetails();if(!$('rotationModal').classList.contains('hidden'))closeRotationModal()}
 session=next;$('monitorSessionSelect').value=next.id;$('assignLocation').value='';renderAssignmentLocationOptions();renderOperationLists();
 await Promise.all([loadSupervisorTab(),loadProducts()]);await subscribe();
}
async function loadSessions(){
 if(!member?.id){sessionRows=[];session=null;return}
 const {data,error}=await sb.from('count_sessions').select('id,project_id,name,status,supervisor_member_id,created_at,started_at,closed_at,planned_start_at,planned_end_at,schedule_timezone,operation_code,operation_type,branch_location_id,site_location_id').eq('project_id',project.id).eq('supervisor_member_id',member.id).order('created_at',{ascending:false}).limit(500);
 if(error){console.warn('Supervisor sessions load failed',error);toast('تعذر تحميل جلسات المتابعة. حاول مرة أخرى.');return}
 sessionRows=data||[];session=sessionRows.find(x=>x.id===session?.id)||null;
 $('monitorSessionSelect').innerHTML='<option value="">اختر عملية</option>'+sessionRows.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.name)+' · '+esc(statusLabel(x.status))+'</option>').join('');$('monitorSessionSelect').value=session?.id||'';
 if(!$('monitorSessionSelect').dataset.bound){$('monitorSessionSelect').addEventListener('change',e=>{if(e.target.value)selectSession(e.target.value);else{session=null;$('assignLocation').value='';renderAssignmentLocationOptions();renderOperationLists();loadSupervisorTab()}});$('monitorSessionSelect').dataset.bound='1'}
 renderOperationLists();renderAssignmentLocationOptions();
}async function loadSessionCounterMembers(sessionId){
 const projectId=project?.id||null;if(!projectId||!sessionId)return [];
 const {data:assignments,error:assignmentError}=await sb.from('count_assignments').select('member_id').eq('project_id',projectId).eq('session_id',sessionId).in('status',['assigned','active','paused','done']);
```

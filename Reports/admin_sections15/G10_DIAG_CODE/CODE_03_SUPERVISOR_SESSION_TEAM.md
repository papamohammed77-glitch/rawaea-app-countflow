# Supervisor session and team roster — source evidence

## loadSessions / loadSessionCounterMembers
Source: `Countflow-supervisor.html:489-512` at main HEAD `1dd53b6f84eefabe01b3645a453bbd6c5cd80c02`.

```text
489: async function loadSessions(){
490:  if(!project||!member?.id){
491:   sessionRows=[];session=null;$('monitorSessionSelect').innerHTML='<option value="">لا توجد مهام مسندة إليك حالياً</option>';$('monitorSessionSelect').value='';$('monitorSessionSelect').disabled=true;
492:   renderOperationLists();renderAssignmentLocationOptions();return;
493:  }
494:  const {data,error}=await sb.from('count_sessions').select('id,project_id,name,status,supervisor_member_id,created_at,started_at,closed_at,planned_start_at,planned_end_at,schedule_timezone,operation_code,operation_type,branch_location_id,site_location_id').eq('project_id',project.id).eq('supervisor_member_id',member.id).order('created_at',{ascending:false}).limit(500);
495:  if(error){console.warn('Supervisor sessions load failed',error);toast('تعذر تحميل جلسات المتابعة. حاول مرة أخرى.');return}
496:  sessionRows=data||[];session=sessionRows.find(x=>x.id===session?.id)||null;
497:  $('monitorSessionSelect').innerHTML='<option value="">اختر عملية</option>'+sessionRows.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.name)+' · '+esc(statusLabel(x.status))+'</option>').join('');$('monitorSessionSelect').value=session?.id||'';
498:  if(!$('monitorSessionSelect').dataset.bound){$('monitorSessionSelect').addEventListener('change',e=>{if(e.target.value)selectSession(e.target.value);else{session=null;$('assignLocation').value='';renderAssignmentLocationOptions();renderOperationLists();loadSupervisorTab()}});$('monitorSessionSelect').dataset.bound='1'}
499:  renderOperationLists();renderAssignmentLocationOptions();
500: }async function loadSessionCounterMembers(sessionId){
501:  const projectId=project?.id||null;if(!projectId||!sessionId)return [];
502:  const {data:assignments,error:assignmentError}=await sb.from('count_assignments').select('member_id').eq('project_id',projectId).eq('session_id',sessionId).in('status',['assigned','active','paused','done']);
503:  if(assignmentError)throw assignmentError;
504:  const ids=[...new Set((assignments||[]).map(x=>x.member_id).filter(Boolean))];
505:  if(!ids.length)return [];
506:  const {data,error}=await sb.from('count_members').select('id,user_id,display_name,username,role,status,last_seen_at,created_at').eq('project_id',projectId).in('id',ids).order('display_name',{ascending:true});
507:  if(error)throw error;
508:  return data||[];
509: }
510: async function openEntryDetails(productId,productName){
511:  if(!session||!productId)return;
512:  entryDetailState={productId,productName:productName||'تفاصيل الصنف',page:0,pageSize:50,total:0,busy:false,requestToken:0,locationId:'',memberId:'',search:''};
```

## loadAssignments / renderAssignedRoster
Source: `Countflow-supervisor.html:342-399` at main HEAD `1dd53b6f84eefabe01b3645a453bbd6c5cd80c02`.

```text
342: }async function loadAssignments(){
343:  assignmentRows=[];if(!session){$('assignmentList').textContent='لا توجد عملية محددة.';$('teamSessionStatus').textContent='لا توجد عملية';$('assignTask').disabled=true;$('assignMember').disabled=true;renderAssignmentLocationOptions();renderAssignedRoster();return}
344:  $('teamSessionStatus').textContent=statusLabel(session.status);const canEdit=['planned','active','paused','review'].includes(session.status),canAssign=canEdit&&countCapableMembers.length>0;
345:  $('assignTask').disabled=!canAssign;$('assignMember').disabled=!canAssign;renderAssignmentLocationOptions();
346:  try{const {data,error}=await sb.from('count_assignments').select('id,project_id,session_id,member_id,location_id,status,assigned_at').eq('project_id',project.id).eq('session_id',session.id).order('assigned_at',{ascending:false}).limit(2000);if(error)throw error;assignmentRows=data||[]}
347:  catch(e){console.warn('Supervisor assignments load failed',e);$('assignmentList').textContent='تعذر تحميل توزيع الفريق. حاول تحديث القائمة.';return}
348:  const assignedCounterIds=new Set(assignmentRows.filter(x=>['assigned','active','paused','done'].includes(x.status)).map(x=>String(x.member_id)));
349:  $('activeMembers').textContent=assignedCounterIds.size.toLocaleString('ar-EG');
350:  const mm=Object.fromEntries(projectMembers.map(x=>[x.id,x])),locationById=new Map(locationRows.map(x=>[String(x.id),x]));
351:  $('assignmentList').innerHTML=assignmentRows.map(x=>{
352:   const state=x.status==='paused'?'راحة':statusLabel(x.status),location=locationById.get(String(x.location_id||'')),scope=location?assignmentLocationOptionLabel(location,locationById):'كل المواقع';
353:   const action=canEdit&&['assigned','active'].includes(x.status)?'<button class="soft" data-rotate-assignment="'+esc(x.member_id)+'" data-location-id="'+esc(x.location_id||'')+'">إراحة / تبديل</button>':canEdit&&x.status==='paused'?'<button class="primary" data-resume-assignment="'+esc(x.member_id)+'" data-location-id="'+esc(x.location_id||'')+'">استئناف</button>':'<span class="pill">سجل محفوظ</span>';
354:   return '<div class="assignment-card"><div class="grow"><b>'+esc(mm[x.member_id]?.display_name||'مندوب')+'</b><br><small class="muted">'+esc(mm[x.member_id]?.username||'')+' · '+esc(scope)+' · '+esc(state)+'</small></div>'+action+'</div>';
355:  }).join('')||'<div class="heat-empty">لا توجد إسنادات لهذه العملية.</div>';
356:  renderAssignedRoster();
357: }
358: function renderAssignedRoster(){
359:  if(!$('membersList'))return;
360:  if(!session){$('membersList').textContent='لا توجد عملية محددة.';return}
361:  const grouped=new Map(),locationById=new Map(locationRows.map(x=>[String(x.id),x]));
362:  assignmentRows.forEach(a=>{
363:   const m=projectMembers.find(x=>x.id===a.member_id);if(!m)return;
364:   if(!grouped.has(m.id))grouped.set(m.id,{member:m,scopes:[]});
365:   const location=locationById.get(String(a.location_id||'')),scope=location?assignmentLocationOptionLabel(location,locationById):'كل المواقع';
366:   grouped.get(m.id).scopes.push(scope+' · '+(a.status==='paused'?'راحة':statusLabel(a.status)));
367:  });
368:  const rows=[...grouped.values()];
369:  $('membersList').innerHTML=rows.map(x=>'<div class="row" style="padding:9px 0;border-bottom:1px solid var(--line)"><div class="grow"><b>'+esc(x.member.display_name||x.member.username||'عضو')+'</b><br><small class="muted">'+esc(roleLabel(x.member.role))+' · '+esc(x.scopes.join(' / '))+'</small></div></div>').join('')||'<div class="heat-empty">لا يوجد أعضاء مسندون لهذه العملية.</div>';
370: }
371: function supervisorLocationDescendantOrSelf(locationId,ancestorId){
372:  if(!locationId||!ancestorId)return false;
373:  const byId=new Map(locationRows.map(row=>[String(row.id),row]));
374:  let current=byId.get(String(locationId));const visited=new Set();
375:  while(current&&!visited.has(String(current.id))){
376:   if(String(current.id)===String(ancestorId))return true;
377:   visited.add(String(current.id));current=byId.get(String(current.parent_id||''))||null;
378:  }
379:  return false;
380: }
381: function supervisorAssignmentScopesOverlap(leftId,rightId){
382:  if(!leftId||!rightId)return true;
383:  return supervisorLocationDescendantOrSelf(leftId,rightId)||supervisorLocationDescendantOrSelf(rightId,leftId);
384: }
385: function replacementCandidates(memberId,locationId){
386:  return countCapableMembers.filter(candidate=>candidate.id!==memberId&&!assignmentRows.some(a=>
387:   a.member_id===candidate.id&&['assigned','active','paused','done'].includes(a.status)
388:   &&supervisorAssignmentScopesOverlap(locationId||null,a.location_id||null)));
389: }
390: function openRotationModal(memberId,locationId){
391:  if(!session||!['planned','active','paused','review'].includes(session.status))return toast('لا يمكن تعديل فريق عملية مكتملة أو ملغاة.',true);
392:  const current=projectMembers.find(x=>x.id===memberId);rotationContext={memberId,locationId:locationId||null};
393:  const candidates=replacementCandidates(memberId,locationId),locationById=new Map(locationRows.map(x=>[String(x.id),x])),location=locationById.get(String(locationId||'')),scope=location?assignmentLocationOptionLabel(location,locationById):'كل المواقع';
394:  $('rotationMemberMeta').textContent=(current?.display_name||'عضو')+' · '+scope;
395:  $('replacementMember').innerHTML='<option value="">اختر البديل</option>'+candidates.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.display_name||x.username||'عضو')+'</option>').join('');
396:  $('confirmRotation').disabled=!candidates.length;$('rotationModal').classList.remove('hidden');$('rotationModal').setAttribute('aria-hidden','false');$('replacementMember').focus();
397: }
398: function closeRotationModal(){$('rotationModal').classList.add('hidden');$('rotationModal').setAttribute('aria-hidden','true');rotationContext=null}
399: // Pause, resume and replace are server-owned transitions; never delete assignments or append-only count entries from this UI.
```


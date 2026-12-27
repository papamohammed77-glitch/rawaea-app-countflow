# Supervisor mission assignment and team controls

Source `Countflow-supervisor.html`, blob `d976ec44bc4922e93eba769338e54e81ca498a64`.  
Counter source `countflow.html`, blob `e490827c7354d8000623c76574ac1c47238a0ce2`.

## Supervisor rotation modal and RPC lines 375–398

```javascript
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
}
```

## Supervisor mission team modal lines 429–458

```javascript
async function populateMissionTeamDialog(sessionId,root){
 if(!root)return;root.innerHTML='<div class="heat-empty">جار تحميل فريق العملية والعدادين النشطين…</div>';
 try{
  const operation=(sessionRows||[]).find(row=>String(row.id)===String(sessionId));if(!operation)throw new Error('SESSION_NOT_FOUND');
  const [assignmentResult,candidateResult]=await Promise.all([sb.from('count_assignments').select('id,member_id,location_id,status,assigned_at').eq('project_id',operation.project_id||project?.id).eq('session_id',sessionId).order('assigned_at',{ascending:true}).limit(2000),sb.rpc('count_mission_team_candidates',{p_session_id:sessionId})]);
  if(assignmentResult.error)throw assignmentResult.error;if(candidateResult.error)throw candidateResult.error;
  const assignments=assignmentResult.data||[],ids=[...new Set(assignments.map(row=>row.member_id).filter(Boolean))];
  const members=ids.length?await sb.from('count_members').select('id,display_name,username,role,status').eq('project_id',operation.project_id||project?.id).in('id',ids):{data:[],error:null};if(members.error)throw members.error;
  const byId=new Map((members.data||[]).map(row=>[String(row.id),row])),locationById=new Map((locationRows||[]).map(row=>[String(row.id),row])),grouped=new Map();
  for(const a of assignments){const key=String(a.member_id);if(!grouped.has(key))grouped.set(key,{member:byId.get(key)||{id:key,display_name:'عداد',role:'counter'},scopes:[],statuses:[]});const g=grouped.get(key),loc=locationById.get(String(a.location_id||'')),scope=loc?assignmentLocationOptionLabel(loc,locationById):'كل مواقع العملية';if(!g.scopes.includes(scope))g.scopes.push(scope);if(!g.statuses.includes(a.status))g.statuses.push(a.status)}
  const canEdit=['planned','active','paused','review'].includes(operation.status);
  const teamHtml=[...grouped.entries()].map(([id,item])=>'<div class="mission-team-row" data-mission-member-row="'+esc(id)+'"><div class="grow"><b>'+esc(item.member.display_name||item.member.username||'عداد')+'</b><small class="muted" style="display:block">'+esc(roleLabel(item.member.role||'counter'))+' · '+esc(item.scopes.join(' / '))+' · '+esc(item.statuses.map(statusLabel).join(' / '))+'</small></div>'+(canEdit?'<button type="button" class="danger" data-request-mission-remove="'+esc(id)+'">إزالة</button><div class="mission-team-confirm hidden" data-mission-remove-confirm-panel>إزالة العضو من هذه العملية مع حفظ سجل العد؟ <button type="button" class="danger" data-confirm-mission-remove="'+esc(id)+'">تأكيد الإزالة</button><button type="button" class="soft" data-cancel-mission-remove>إلغاء</button></div>':'')+'</div>').join('')||'<div class="heat-empty">لا يوجد عدّادون مسندون إلى هذه العملية حالياً.</div>';
  const candidates=candidateResult.data||[],options=candidates.map(row=>'<option value="'+esc(row.user_id)+'">'+esc(row.display_name||'عداد')+'</option>').join('');
  root.innerHTML='<div class="mission-team-dialog"><div class="row"><b class="grow">'+esc(operation.name)+'</b><span class="pill">'+grouped.size+' أعضاء</span></div><div class="mission-team-list">'+teamHtml+'</div>'+(canEdit?'<div class="field"><label for="missionTeamSearch">البحث بين العدّادين النشطين على مستوى المنصة</label><input id="missionTeamSearch" type="search" placeholder="ابحث بالاسم"></div><div class="mission-team-controls"><select id="missionTeamCandidate"><option value="">اختر عدّاداً نشطاً</option>'+options+'</select><button type="button" class="primary" data-request-mission-add>إضافة</button></div><div class="mission-team-confirm hidden" id="missionTeamAddConfirm">إضافة العدّاد المختار إلى هذه العملية؟ <button type="button" class="primary" data-confirm-mission-add>تأكيد الإضافة</button><button type="button" class="soft" data-cancel-mission-add>إلغاء</button></div>':'<div class="notice">العملية مغلقة؛ عرض الفريق فقط.</div>')+(!candidates.length&&canEdit?'<div class="heat-empty">لا يوجد عدّاد نشط متاح للإضافة حالياً.</div>':'')+'<div class="mission-team-feedback" id="missionTeamFeedback" role="status" aria-live="polite"></div></div>';
  root.onclick=async event=>{
   if(event.target.closest('[data-request-mission-add]')){if(!root.querySelector('#missionTeamCandidate')?.value){root.querySelector('#missionTeamFeedback').textContent='اختر عدّاداً أولاً.';return}root.querySelector('#missionTeamAddConfirm')?.classList.remove('hidden');return}
   if(event.target.closest('[data-cancel-mission-add]')){root.querySelector('#missionTeamAddConfirm')?.classList.add('hidden');return}
   if(event.target.closest('[data-confirm-mission-add]')){const userId=root.querySelector('#missionTeamCandidate')?.value,button=event.target.closest('[data-confirm-mission-add]');if(!userId)return;button.disabled=true;const result=await sb.rpc('count_mission_team_add',{p_session_id:sessionId,p_user_id:userId});if(result.error){root.querySelector('#missionTeamFeedback').textContent=friendlyErrorMessage(result.error);button.disabled=false;return}toast('تمت إضافة العدّاد إلى فريق العملية.');if(session?.id===sessionId&&activeSupervisorTab()==='team')await loadSupervisorTab('team');await populateMissionTeamDialog(sessionId,root);return}
   const requestRemove=event.target.closest('[data-request-mission-remove]');if(requestRemove){requestRemove.closest('[data-mission-member-row]')?.querySelector('[data-mission-remove-confirm-panel]')?.classList.remove('hidden');return}
   if(event.target.closest('[data-cancel-mission-remove]')){event.target.closest('[data-mission-member-row]')?.querySelector('[data-mission-remove-confirm-panel]')?.classList.add('hidden');return}
   const remove=event.target.closest('[data-confirm-mission-remove]');if(remove){const memberId=remove.dataset.confirmMissionRemove;remove.disabled=true;const result=await sb.rpc('count_mission_team_remove',{p_session_id:sessionId,p_member_id:memberId});if(result.error){root.querySelector('#missionTeamFeedback').textContent=friendlyErrorMessage(result.error);remove.disabled=false;return}toast('تمت إزالة العضو مع الاحتفاظ بسجل العد.');if(session?.id===sessionId&&activeSupervisorTab()==='team')await loadSupervisorTab('team');await populateMissionTeamDialog(sessionId,root)}
  };
  root.oninput=event=>{if(event.target?.id!=='missionTeamSearch')return;const select=root.querySelector('#missionTeamCandidate'),term=event.target.value.trim().toLowerCase(),selected=select.value;select.innerHTML='<option value="">اختر عدّاداً نشطاً</option>'+candidates.filter(row=>String(row.display_name||'').toLowerCase().includes(term)).map(row=>'<option value="'+esc(row.user_id)+'">'+esc(row.display_name||'عداد')+'</option>').join('');if(candidates.some(row=>String(row.user_id)===selected&&String(row.display_name||'').toLowerCase().includes(term)))select.value=selected};
 }catch(error){console.warn('[CountFlow Supervisor] mission team load failed',error);root.innerHTML='<div class="heat-empty">تعذر تحميل فريق العملية. '+esc(friendlyErrorMessage(error))+'</div>'}
}
async function openMissionTeamManager(sessionId){
 if(!window.Swal||typeof window.Swal.fire!=='function')return toast('تعذر فتح إدارة فريق العملية.',true);
 const operation=(sessionRows||[]).find(row=>String(row.id)===String(sessionId));if(!operation)return toast('العملية غير متاحة في قائمة تكليفاتك.',true);
 await window.Swal.fire({title:'فريق العملية',html:'<div id="missionTeamDialog"><div class="heat-empty">جار تحميل فريق العملية…</div></div>',width:'min(760px,96vw)',showConfirmButton:false,showCancelButton:true,cancelButtonText:'إغلاق',allowOutsideClick:true,allowEscapeKey:true,didOpen:()=>populateMissionTeamDialog(sessionId,window.Swal.getHtmlContainer()?.querySelector('#missionTeamDialog'))});
}
```

## Supervisor Today mission loader lines 479–490

```javascript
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
}
```

## Counter Today assigned-session loader lines 1077–1091

```javascript
async function loadAssignedSessionsForCurrentMember(){
 if(!member?.id||!project?.id)return [];
 const assignments=[];
 for(let offset=0;offset<20000;offset+=1000){
  const {data,error}=await sb.from('count_assignments').select('session_id,status,location_id').eq('project_id',project.id).eq('member_id',member.id).in('status',['assigned','active']).range(offset,offset+999);
  if(error)throw error;assignments.push(...(data||[]));if((data||[]).length<1000)break;
 }
 const ids=[...new Set(assignments.map(x=>x.session_id).filter(Boolean))];if(!ids.length)return [];
 const sessions=[];
 for(let offset=0;offset<ids.length;offset+=100){
  const {data,error}=await sb.from('count_sessions').select('id,project_id,name,status,started_at,closed_at,created_at,updated_at,operation_code,operation_type,planned_start_at,planned_end_at,schedule_timezone,branch_location_id,site_location_id,sync_barrier_version,queue_barrier_action,queue_barrier_run_id,queue_barrier_requested_at,show_expected_quantity').eq('project_id',project.id).in('id',ids.slice(offset,offset+100)).in('status',['planned','active','paused','review']);
  if(error)throw error;sessions.push(...(data||[]));
 }
 return sessions.sort((a,b)=>String(a.planned_start_at||'9999').localeCompare(String(b.planned_start_at||'9999'))||String(a.id).localeCompare(String(b.id)));
}
```

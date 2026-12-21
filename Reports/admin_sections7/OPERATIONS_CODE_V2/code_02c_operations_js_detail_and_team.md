# code_02c_operations_js_detail_and_team.md

Source: countflow-admin.html:3323-3474 (verbatim; 152 lines)

```javascript
 async function selectOperation(sessionId){
  const s=state.allSessions.find(x=>x.id===sessionId)||state.sessions.find(x=>x.id===sessionId);if(!s)return notify('العملية غير موجودة',true);
  state.operationRecentRequestToken++;state.operationMemberKpisRequestToken++;state.operationEntryPage=0;closeOperationTeamKpiModal();state.selectedSession=s;state.project=state.projects.find(p=>p.id===s.project_id)||null;
  if(!state.project)return notify('تعذر تحديد ملف التكليف',true);
  $('projectPicker').value=state.project.id;
  try{await loadProjectData();}catch(e){fail('تعذر تحميل ملف التكليف',e);return;}
  activateTab('operations');$('operationDetailModal').classList.remove('hidden');$('operationDetailModal').setAttribute('aria-hidden','false');
  $('operationDetailTitle').textContent=s.name;
  const client=state.clients.find(c=>c.id===state.project.client_id)||{};
  const branch=state.operationBranches?.get(s.branch_location_id)||{};
  const site=state.operationSites?.get(s.site_location_id)||state.locations.find(x=>x.id===s.site_location_id)||{};
  const schedule=[s.planned_start_at?date(s.planned_start_at):null,s.planned_end_at?date(s.planned_end_at):null].filter(Boolean).join(' — ')||'موعد البداية غير محدد';
  $('operationDetailMeta').textContent=[client.name||state.project.name,statusName(s.status),schedule].filter(Boolean).join(' · ');
  $('operationDetailBranch').textContent=[branch.name||'فرع غير محدد',site.name||'كامل الفرع'].join(' · ');
  $('operationDetailSchedule').textContent=schedule;
  $('operationDetailTeam').textContent='جار تحميل بيانات الفريق…';
  $('operationManagementDetails').open=false;
  $('operationTeamKpiOpen').hidden=!Boolean(state.platformOwner||state.memberManageProjects?.has(s.project_id)||state.operationManageProjects?.has(s.project_id));
  $('operationSupervisorPanel').classList.toggle('hidden',!canSetOperationSupervisor(s.project_id));
  const editable=['planned','active','paused','review'].includes(s.status);
  const canManageTeam=Boolean(state.platformOwner||state.memberManageProjects?.has(s.project_id)),canManageOperation=Boolean(state.platformOwner||state.operationManageProjects?.has(s.project_id));
  ['operationAddMember','operationAssignMember','operationAddTeam','operationAssignTeam'].forEach(id=>{const el=$(id);if(!el)return;el.disabled=!editable||!canManageTeam;el.classList.toggle('hidden',!canManageTeam);});
  $('operationAddMember')?.closest('.field')?.classList.toggle('hidden',!canManageTeam);$('operationAddTeam')?.closest('.field')?.classList.toggle('hidden',!canManageTeam);
  ['operationImportFile','operationPreviewImport','operationCommitImport'].forEach(id=>{const el=$(id);if(!el)return;el.disabled=!editable||!canManageOperation;el.classList.toggle('hidden',!canManageOperation);});
  $('operationPreviewImport')?.closest('.actions')?.classList.toggle('hidden',!canManageOperation);
  $('exportClientBalance').disabled=s.status!=='completed';
  $('exportClientBalance').title=s.status==='completed'?'متاح بعد اعتماد التسوية النهائية':'يتاح بعد إغلاق المهمة واعتماد التسوية';
  $('operationDetailClose').focus({preventScroll:true});
  await Promise.all([loadOperationTeam(),loadOperationMetrics(),loadOperationRecentEntries(),loadOperationImportHistory(),loadOperationExportHistory(),loadOperationReconciliation(),loadSessionWorkflow(s.id)]);
 }
 async function loadScopedOperationRows(table,columns,filterColumn,filterValue,orderColumn='id'){
  const pageSize=1000,maxRows=200000;let all=[],offset=0;
  while(offset<maxRows){
   let q=db.from(table).select(columns).eq(filterColumn,filterValue).order(orderColumn,{ascending:true}).range(offset,offset+pageSize-1);
   const {data,error}=await q;if(error)throw error;
   const page=data||[];all.push(...page);if(page.length<pageSize)return all;offset+=pageSize;
  }
  const {count,error}=await db.from(table).select('id',{count:'exact',head:true}).eq(filterColumn,filterValue);
  if(error)throw error;if((count||0)>maxRows)throw new Error('تعذر تحميل جميع بيانات العملية المطلوبة دفعة واحدة. ضيّق نطاق العرض ثم أعد المحاولة.');
  return all;
 }

 async function loadOperationTeam(){
  const s=state.selectedSession;if(!s)return;
  const [assignments,members,links,teamResult]=await Promise.all([
   loadScopedOperationRows('count_assignments','id,member_id,location_id,status,assigned_at','session_id',s.id,'assigned_at'),
   loadScopedOperationRows('count_members','id,display_name,username,role,role_id,status','project_id',s.project_id,'display_name'),
   db.from('count_session_teams').select('id,team_id,status,created_at,removed_at').eq('project_id',s.project_id).eq('session_id',s.id).order('created_at',{ascending:false}),
   db.from('count_team_overview').select('*').eq('project_id',s.project_id).order('team_name')
  ]);
  if(links.error)throw links.error;if(teamResult.error)throw teamResult.error;
  const linkIds=(links.data||[]).map(x=>x.id);
  const snapshotResult=linkIds.length?await db.from('count_session_team_members').select('session_team_id,member_id,status').in('session_team_id',linkIds):{data:[],error:null};
  if(snapshotResult.error)throw snapshotResult.error;
  const snapshotCounts=new Map();
  (snapshotResult.data||[]).forEach(x=>snapshotCounts.set(x.session_team_id,(snapshotCounts.get(x.session_team_id)||0)+1));
  assignments.sort((a,b)=>String(b.assigned_at||'').localeCompare(String(a.assigned_at||'')));
  const map=Object.fromEntries(members.map(x=>[x.id,x])),used=new Set(assignments.map(x=>x.member_id));
  const canManage=Boolean(state.memberManageProjects?.has(s.project_id));
  const canSetSupervisor=canSetOperationSupervisor(s.project_id);
  const supervisorCandidates=(state.allMembers||[]).filter(m=>m.project_id===s.project_id&&memberCanSupervise(m));
  $('operationAddSupervisor').innerHTML='<option value="">لا يوجد مشرف محدد</option>'+supervisorCandidates.map(m=>'<option value="'+esc(m.id)+'">'+esc(m.display_name||m.username||'مشرف')+' · '+esc(m.username||'')+'</option>').join('');
  $('operationAddSupervisor').value=supervisorCandidates.some(m=>m.id===s.supervisor_member_id)?s.supervisor_member_id:'';
  $('operationAddSupervisor').disabled=!canSetSupervisor||!['planned','active','paused','review'].includes(s.status);
  $('operationAssignSupervisor').disabled=!canSetSupervisor||!['planned','active','paused','review'].includes(s.status);
  $('operationClearSupervisor').disabled=!canSetSupervisor||!s.supervisor_member_id||!['planned','active','paused','review'].includes(s.status);
  const currentSupervisor=supervisorCandidates.find(m=>m.id===s.supervisor_member_id);
  $('operationSupervisorStatus').textContent=currentSupervisor
    ?'المشرف الحالي: '+(currentSupervisor.display_name||currentSupervisor.username||'مشرف')
    :(s.supervisor_member_id?'المشرف الحالي غير موجود ضمن العضويات النشطة.':'لا يوجد مشرف محدد لهذه العملية.');
  $('operationAddMember').innerHTML='<option value="">اختر مستخدماً متاحاً</option>'+members.filter(m=>memberCanCount(m)&&!used.has(m.id)).map(m=>'<option value="'+esc(m.id)+'">'+esc(m.display_name)+' · '+esc(m.username)+' · '+esc(roleName(m.role,m.role_id))+'</option>').join('');
  $('operationAddMember').disabled=!canManage||!['planned','active','paused','review'].includes(s.status);
  $('operationAssignMember').disabled=!canManage||!['planned','active','paused','review'].includes(s.status);
  $('operationTeamCount').textContent=used.size.toLocaleString('ar-EG');
  const overviewTeams=teamResult.data||[];
  const teams=overviewTeams.length?overviewTeams:(state.allTeams||[]).filter(team=>team.project_id===s.project_id).map(team=>({team_id:team.id,team_name:team.name,team_code:team.code,active_members:0,active_operations:0}));
  const activeLinks=(links.data||[]).filter(x=>x.status==='active');
  const assignedTeamIds=new Set(activeLinks.map(x=>x.team_id));
  const activeTeamNames=activeLinks.map(link=>teams.find(team=>team.team_id===link.team_id)?.team_name).filter(Boolean);
  $('operationDetailTeam').textContent=activeTeamNames.length
   ?activeTeamNames.join('، ')+' · '+activeTeamNames.length.toLocaleString('ar-EG')+' فريق'
   :'لا توجد فرق مسندة لهذه العملية.';
  $('operationAddTeam').innerHTML='<option value="">اختر فريقاً</option>'+teams.filter(t=>t.status==='active'&&!assignedTeamIds.has(t.team_id)).map(t=>'<option value="'+esc(t.team_id)+'">'+esc(t.team_name)+' · '+esc(t.team_code)+' · '+Number(t.active_members||0)+' عضو</option>').join('');
  $('operationAddTeam').disabled=!canManage||!['planned','active','paused','review'].includes(s.status);
  $('operationAssignTeam').disabled=!canManage||!['planned','active','paused','review'].includes(s.status);
  $('operationTeamAssignments').innerHTML=(links.data||[]).length?'<table><thead><tr><th>الفريق</th><th>أعضاء لقطة الإسناد</th><th>عمليات نشطة للفريق</th><th>حالة الإسناد</th><th>تاريخ الإسناد</th><th>الإجراء</th></tr></thead><tbody>'+(links.data||[]).map(link=>{
   const t=teams.find(x=>x.team_id===link.team_id)||{};
   const action=canManage&&link.status==='active'&&['planned','active','paused','review'].includes(s.status)?'<button type="button" class="danger" data-unassign-operation-team="'+esc(link.team_id)+'">فصل الفريق</button>':'—';
   return '<tr><td><b>'+esc(t.team_name||link.team_id)+'</b><span class="sub">'+esc(t.team_code||'')+'</span></td><td>'+Number(snapshotCounts.get(link.id)||0)+'</td><td>'+Number(t.active_operations||0)+'</td><td>'+statusPill(link.status==='active'?'active':'paused')+' <small>'+esc(link.status==='active'?'مسند':'مفصول')+'</small></td><td>'+date(link.created_at)+'</td><td>'+action+'</td></tr>';
  }).join('')+'</tbody></table>':'<div class="empty">لا توجد فرق مسندة لهذه العملية.</div>';
  $('operationTeamAssignments').querySelectorAll('[data-unassign-operation-team]').forEach(btn=>btn.onclick=async()=>{
   if(!await confirmAction('فصل الفريق عن هذه العملية؟ سيظل سجل العد محفوظاً، ولن يُحذف الفريق أو أعضاؤه.',{title:'فصل فريق عن العملية',confirmText:'فصل الفريق'}))return;
   try{const {error}=await db.rpc('count_team_unassign_from_session',{p_team_id:btn.dataset.unassignOperationTeam,p_session_id:s.id});if(error)throw error;notify('تم فصل الفريق وحفظ سجل العملية.');await loadOperationTeam();await loadGlobalOperations();}
   catch(e){fail('تعذر فصل الفريق عن العملية',e);}
  });
  $('operationTeamList').innerHTML=assignments.length?'<table><thead><tr><th>المستخدم</th><th>الدور</th><th>نطاق الإسناد</th><th>الحالة</th><th>تاريخ الإسناد</th><th>إجراء</th></tr></thead><tbody>'+assignments.map(a=>{const m=map[a.member_id]||{},loc=state.locations.find(x=>x.id===a.location_id);const action=canManage&&a.status!=='done'?'<button type="button" class="danger" data-remove-operation-member="'+esc(a.member_id)+'">إزالة من العملية</button>':'—';return '<tr><td><b>'+esc(m.display_name||'عضو')+'</b><span class="sub">'+esc(m.username||'')+'</span></td><td>'+esc(roleName(m.role,m.role_id))+'</td><td>'+esc(loc?.name||'كل المواقع')+'</td><td>'+statusPill(a.status)+'</td><td>'+date(a.assigned_at)+'</td><td>'+action+'</td></tr>';}).join('')+'</tbody></table>':'<div class="empty">لم يتم إسناد أفراد لهذه العملية بعد.</div>';
  $('operationTeamList').querySelectorAll('[data-remove-operation-member]').forEach(b=>b.onclick=async()=>{
   const current=state.selectedSession;if(!current||!['planned','active','paused','review'].includes(current.status))return notify('العملية غير قابلة لتعديل الفريق في حالتها الحالية.',true);
   if(!await confirmAction('إخراج المستخدم من هذه العملية فقط؟ سيبقى حسابه وعضويته وسجل العد السابق محفوظاً.',{title:'إخراج عضو من العملية',confirmText:'إخراج من العملية'}))return;
   const {error}=await db.rpc('count_remove_member_from_session',{p_session_id:current.id,p_member_id:b.dataset.removeOperationMember});
   if(error)return fail('تعذر إخراج المستخدم',error);
   notify('تم إخراج المستخدم من هذه العملية فقط.');await loadOperationTeam();await loadGlobalOperations();
  });
 }
 async function saveOperationSupervisor(supervisorMemberId){
  const s=state.selectedSession;
  if(!s||!canSetOperationSupervisor(s.project_id))return notify('لا تملك صلاحية تعيين مشرف لهذه العملية.',true);
  if(!['planned','active','paused','review'].includes(s.status))return notify('لا يمكن تغيير تكليف المشرف بعد إغلاق العملية.',true);
  if(supervisorMemberId&&!((state.allMembers||[]).some(m=>m.id===supervisorMemberId&&m.project_id===s.project_id&&memberCanSupervise(m))))
   return notify('المستخدم المحدد ليس عضوية مشرف نشطة وصالحة لهذا التكليف.',true);
  const action=supervisorMemberId?'تعيين هذا المشرف للعملية؟':'إلغاء تكليف المشرف عن هذه العملية؟';
  if(!await confirmAction(action,{title:'تكليف مشرف العملية',confirmText:'تأكيد'}))return;
  try{
   const {data,error}=await db.rpc('count_set_session_supervisor',{p_session_id:s.id,p_supervisor_member_id:supervisorMemberId||null});
   if(error)throw error;
   s.supervisor_member_id=supervisorMemberId||null;
   const globalSession=(state.allSessions||[]).find(x=>x.id===s.id);if(globalSession)globalSession.supervisor_member_id=s.supervisor_member_id;
   const projectSession=(state.sessions||[]).find(x=>x.id===s.id);if(projectSession)projectSession.supervisor_member_id=s.supervisor_member_id;
   notify(supervisorMemberId?'تم تعيين مشرف العملية.':'تم إلغاء تكليف المشرف.');
   await loadOperationTeam();
   return data;
  }catch(error){fail('تعذر تحديث تكليف مشرف العملية',error);return null}
 }
 async function operationAssignSupervisor(){
  const supervisorMemberId=$('operationAddSupervisor').value||null;
  if(!supervisorMemberId)return notify('اختر مشرفاً أولاً أو استخدم إلغاء التكليف.',true);
  await saveOperationSupervisor(supervisorMemberId);
 }
 async function operationClearSupervisor(){
  if(!state.selectedSession?.supervisor_member_id)return notify('لا يوجد مشرف مرتبط بهذه العملية.');
  await saveOperationSupervisor(null);
 }

 async function operationAssignTeam(){
  const s=state.selectedSession,teamId=$('operationAddTeam').value;
  if(!s||!teamId)return notify('اختر فريقاً نشطاً أولاً.',true);
  if(!state.memberManageProjects?.has(s.project_id))return notify('لا تملك صلاحية إسناد فرق لهذا الملف.',true);
  if(!['planned','active','paused','review'].includes(s.status))return notify('لا يمكن إسناد فرق إلى عملية مغلقة.',true);
  try{const {data,error}=await db.rpc('count_team_assign_to_session',{p_team_id:teamId,p_session_id:s.id});if(error)throw error;notify('تم إسناد الفريق ('+Number(data?.member_count||0)+' عضو) إلى العملية.');await loadOperationTeam();await loadGlobalOperations();}
  catch(e){fail('تعذر إسناد الفريق إلى العملية',e);}
 }

 async function operationAssignMember(){
  const s=state.selectedSession,memberId=$('operationAddMember').value;
  if(!s||!memberId)return notify('اختر مستخدماً متاحاً أولاً.',true);
  if(!state.memberManageProjects?.has(s.project_id))return notify('لا تملك صلاحية إدارة فريق هذا المشروع.',true);
  if(!['planned','active','paused','review'].includes(s.status))return notify('لا يمكن إضافة أعضاء إلى عملية مكتملة أو ملغاة.',true);
  const {error}=await db.rpc('count_assign_member_to_session',{p_session_id:s.id,p_member_id:memberId});
  if(error)return fail('تعذر إضافة المستخدم للعملية',error);
  notify('تمت إضافة المستخدم إلى العملية.');await loadOperationTeam();await loadGlobalOperations();
 }
 async function loadOperationMetrics(){
```


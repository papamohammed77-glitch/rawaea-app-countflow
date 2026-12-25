# Admin operation-team roster — source evidence

## loadOperationTeam
Source: `countflow-admin.html:3725-3762` at main HEAD `1dd53b6f84eefabe01b3645a453bbd6c5cd80c02`.

```text
3725:  async function loadOperationTeam(){
3726:   const s=state.selectedSession;if(!s)return;
3727:   const [assignments,links,teamResult]=await Promise.all([
3728:    loadScopedOperationRows('count_assignments','id,member_id,location_id,status,assigned_at','session_id',s.id,'assigned_at'),
3729:    db.from('count_session_teams').select('id,team_id,status,created_at').eq('project_id',s.project_id).eq('session_id',s.id).order('created_at',{ascending:false}),
3730:    db.from('count_team_overview').select('team_id,team_name,team_code,status,active_members,active_operations').eq('project_id',s.project_id).order('team_name')
3731:   ]);
3732:   if(links.error)throw links.error;if(teamResult.error)throw teamResult.error;
3733:   const activeLinks=(links.data||[]).filter(row=>row.status==='active');
3734:   const linkIds=activeLinks.map(row=>row.id);
3735:   const snapshotResult=linkIds.length?await db.from('count_session_team_members').select('session_team_id,assignment_id,member_id,status').in('session_team_id',linkIds):{data:[],error:null};
3736:   if(snapshotResult.error)throw snapshotResult.error;
3737:   const snapshots=snapshotResult.data||[];
3738:   const assignmentById=new Map((assignments||[]).map(row=>[row.id,row]));
3739:   const teamAssignmentIds=new Set(snapshots.filter(row=>['assigned','active','paused'].includes(row.status)).map(row=>row.assignment_id).filter(Boolean));
3740:   const teams=teamResult.data?.length?teamResult.data:(state.allTeams||[]).filter(team=>team.project_id===s.project_id).map(team=>({team_id:team.id,team_name:team.name,team_code:team.code,status:team.status}));
3741:   const teamByLink=new Map(activeLinks.map(link=>[link.id,teams.find(team=>team.team_id===link.team_id)||{}]));
3742:   const memberById=new Map([...(state.members||[]),...(state.allMembers||[])].filter(member=>member.project_id===s.project_id).map(member=>[member.id,member]));
3743:   const byMember=new Map();
3744:   for(const snapshot of snapshots.filter(row=>['assigned','active'].includes(row.status))){
3745:    const member=memberById.get(snapshot.member_id)||{display_name:'عضو غير متاح'};
3746:    const source='فريق '+(teamByLink.get(snapshot.session_team_id)?.team_name||'غير معروف');
3747:    const current=byMember.get(snapshot.member_id);
3748:    if(current){if(!current.sources.includes(source))current.sources.push(source);}
3749:    else byMember.set(snapshot.member_id,{member_id:snapshot.member_id,assignment_id:snapshot.assignment_id||null,location_id:assignmentById.get(snapshot.assignment_id)?.location_id||null,display_name:member.display_name||member.username||'عداد',username:member.username||'',sources:[source],status_label:snapshot.status==='active'?'يعمل':'مسند'});
3750:   }
3751:   for(const assignment of (assignments||[]).filter(row=>!teamAssignmentIds.has(row.id)&&['assigned','active'].includes(row.status))){
3752:    const member=memberById.get(assignment.member_id)||{display_name:'عضو غير متاح'};
3753:    const current=byMember.get(assignment.member_id);
3754:    if(current){if(!current.sources.includes('مباشر'))current.sources.push('مباشر');}
3755:    else byMember.set(assignment.member_id,{member_id:assignment.member_id,assignment_id:assignment.id,location_id:assignment.location_id,display_name:member.display_name||member.username||'عداد',username:member.username||'',sources:['مباشر'],status_label:assignment.status==='active'?'يعمل':'مسند'});
3756:   }
3757:   const rows=[...byMember.values()].map(row=>({...row,source_label:row.sources.join(' + ')})).sort((a,b)=>String(a.display_name).localeCompare(String(b.display_name),'ar',{numeric:true,sensitivity:'base'}));
3758:   state.operationUnifiedCounterRows=rows;
3759:   $('operationTeamCount').textContent=rows.length.toLocaleString('ar-EG');
3760:   $('operationEditUnifiedCounterCount').textContent=rows.length.toLocaleString('ar-EG');
3761:   operationEditRenderUnifiedCounters(rows);
3762: }
```

## Team selectable options
Source: `countflow-admin.html:4530-4532` at main HEAD `1dd53b6f84eefabe01b3645a453bbd6c5cd80c02`.

```text
4530:  function operationEditPopulateSelectableRows(projectId,selectedTeams){
4531:  const teams=(state.teamRows||[]).filter(row=>row.project_id===projectId),available=teams.filter(row=>row.status==='active'||selectedTeams.has(row.team_id));
4532:  $('operationEditsessionTeams').innerHTML=available.length?available.map(row=>'<option value="'+esc(row.team_id)+'" '+(selectedTeams.has(row.team_id)?'selected':'')+'>'+esc(row.team_name)+' · '+esc(row.team_code||'')+' · '+Number(row.active_members||0)+' عضو'+(row.status==='active'?'':' · تاريخي')+'</option>').join():'<option value="" disabled>لا توجد فرق متاحة</option>';
```

## Supervisor candidates
Source: `countflow-admin.html:4588-4600` at main HEAD `1dd53b6f84eefabe01b3645a453bbd6c5cd80c02`.

```text
4588:   operationEditPopulateSelectableRows(project.id,currentTeams);
4589:   const supervisorSelect=$('operationEditSupervisor');
4590:   const supervisorCandidates=(state.allMembers||[]).filter(member=>member.project_id===project.id&&memberCanSupervise(member));
4591:   const hasCurrentSupervisor=supervisorCandidates.some(member=>member.id===session.supervisor_member_id);
4592:   const unavailableCurrentSupervisor=session.supervisor_member_id&&!hasCurrentSupervisor
4593:    ?'<option value="'+esc(session.supervisor_member_id)+'" disabled>المشرف الحالي غير متاح أو لم تعد عضويته مؤهلة</option>':'';
4594:   supervisorSelect.innerHTML='<option value="">لا يوجد مشرف محدد</option>'+unavailableCurrentSupervisor+supervisorCandidates.map(member=>'<option value="'+esc(member.id)+'">'+esc(member.display_name||member.username||'مشرف')+' · '+esc(member.username||'')+'</option>').join('');
4595:   supervisorSelect.value=session.supervisor_member_id||'';
4596:   const canEditAssignments=['planned','active','paused','review'].includes(session.status);
4597:   supervisorSelect.disabled=!canSetOperationSupervisor(project.id)||!canEditAssignments;
4598:   const updateSupervisorEditStatus=()=>{
4599:    const selectedId=supervisorSelect.value||null;
4600:    const selectedMember=(state.allMembers||[]).find(member=>member.id===selectedId);
```

## Operation assignment actions
Source: `countflow-admin.html:1740-1752` at main HEAD `1dd53b6f84eefabe01b3645a453bbd6c5cd80c02`.

```text
1740:  async function assignUserMembershipToOperation(memberId,sessionId){
1741:   const member=(state.allMembers||[]).find(row=>row.id===memberId),session=(state.allSessions||[]).find(row=>row.id===sessionId);
1742:   if(!member||!session||member.project_id!==session.project_id||!OPEN_OPERATION_STATES.has(session.status))throw new Error('MEMBER_OR_OPEN_OPERATION_NOT_FOUND');
1743:   if(member.status!=='active'||getAccountOpenOperationAssignments(member.user_id).length||!memberHasOperationAvailability(member))throw new Error('ACCOUNT_OR_MEMBERSHIP_NOT_AVAILABLE');
1744:   if(memberHasSupervisorRole(member)){
1745:    if(!canSetOperationSupervisor(session.project_id))throw new Error('SUPERVISOR_ASSIGNMENT_PERMISSION_REQUIRED');
1746:    const {error}=await db.rpc('count_set_session_supervisor',{p_session_id:session.id,p_supervisor_member_id:member.id});if(error)throw error;notify('تم إسناد مشرف الجرد إلى العملية.');
1747:   }else if(memberHasCounterRole(member)){
1748:    if(!operationEditCanAssignTeam(session.project_id))throw new Error('COUNTER_ASSIGNMENT_PERMISSION_REQUIRED');
1749:    const {error}=await db.rpc('count_assign_member_to_session',{p_session_id:session.id,p_member_id:member.id});if(error)throw error;notify('تم إسناد مسؤول الجرد إلى العملية.');
1750:   }else throw new Error('MEMBER_ROLE_OR_ACCOUNT_AVAILABILITY_INVALID');
1751:   await loadGlobalOperations();
1752:  }
```


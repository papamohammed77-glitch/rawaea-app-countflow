# Admin Edit — Load and persist Supervisor/team/counter assignments (verbatim)

**Source:** `countflow-admin.html`  
**Source blob:** `70592469dda9609acaf762192484ab935ea0f8fe`  
**Main code SHA:** `1d8c563767fc30cb2cffe9fde78e621d5452de7a`

## 1. Team roster renderer (source lines 4144–4157)

```javascript
 function operationEditRenderTeamRoster(projectId,teamLinks,snapshots){
  const teamIds=new Set((teamLinks||[]).map(link=>link.id));
  const teamById=new Map((state.teamRows||[]).filter(row=>row.project_id===projectId).map(row=>[row.team_id,row]));
  const memberById=new Map((state.members||[]).map(row=>[row.id,row]));
  const rows=(snapshots||[]).filter(row=>teamIds.has(row.session_team_id)&&['assigned','active','paused','done'].includes(row.status));
  $('operationEditTeamRoster').innerHTML=rows.length
   ?'<table><thead><tr><th>الفريق</th><th>العداد</th><th>الدور</th><th>الحالة</th><th>مصدر الإسناد</th></tr></thead><tbody>'+rows.map(row=>{
     const team=teamById.get((teamLinks.find(link=>link.id===row.session_team_id)||{}).team_id)||{};
     const member=memberById.get(row.member_id)||{};
     const label={assigned:'مسند',active:'يعمل',paused:'موقوف مؤقتاً',done:'مكتمل'}[row.status]||row.status;
     return '<tr><td>'+esc(team.team_name||'فريق')+'</td><td><b>'+esc(member.display_name||member.username||'عضو')+'</b><span class="sub">'+esc(member.username||'')+'</span></td><td>'+esc(roleName(member.role,member.role_id))+'</td><td>'+esc(label)+'</td><td>'+esc(row.assignment_origin==='team_created'?'أنشأه إسناد الفريق':'إسناد سابق مرتبط بالفريق')+'</td></tr>';
    }).join('')+'</tbody></table>'
   :'<div class="empty">لا يوجد أعضاء حاليون ضمن الفرق المرتبطة بهذه العملية.</div>';
 }
```

## 2. Distinguish team-owned snapshots from direct assignment (source lines 4190–4207)

```javascript
  const [links,assignments]=await Promise.all([
   db.from('count_session_teams').select('id,team_id,status').eq('project_id',project.id).eq('session_id',session.id),
   db.from('count_assignments').select('id,member_id,location_id,status').eq('session_id',session.id).is('location_id',null)
  ]);
  if(links.error)throw links.error;if(assignments.error)throw assignments.error;
  const teamLinks=(links.data||[]).filter(row=>row.status==='active');
  const linkIds=teamLinks.map(row=>row.id);
  const snapshots=linkIds.length?await db.from('count_session_team_members').select('session_team_id,assignment_id,member_id,assignment_origin,status').in('session_team_id',linkIds):{data:[],error:null};
  if(snapshots.error)throw snapshots.error;
  const teamAssignmentIds=new Set((snapshots.data||[]).filter(row=>['assigned','active','paused'].includes(row.status)).map(row=>row.assignment_id).filter(Boolean));
  const currentTeams=new Set(teamLinks.map(row=>row.team_id));
  const currentMembers=new Set((assignments.data||[]).filter(row=>!teamAssignmentIds.has(row.id)&&['assigned','active'].includes(row.status)).map(row=>row.member_id));
  state.operationEditSession=session;
  state.operationEditCurrentTeams=new Set(currentTeams);
  state.operationEditCurrentManualMembers=new Set(currentMembers);
  state.operationEditCurrentMembers=new Set(currentMembers);
  state.operationEditTeamSnapshot=new Set(currentTeams);
  state.operationEditMemberSnapshot=new Set(currentMembers);
```

## 3. Supervisor selection/clear and team editability (source lines 4233–4251)

```javascript
  supervisorSelect.innerHTML='<option value="">لا يوجد مشرف محدد</option>'+unavailableCurrentSupervisor+supervisorCandidates.map(member=>'<option value="'+esc(member.id)+'">'+esc(member.display_name||member.username||'مشرف')+' · '+esc(member.username||'')+'</option>').join('');
  supervisorSelect.value=session.supervisor_member_id||'';
  const canEditAssignments=['planned','active','paused','review'].includes(session.status);
  supervisorSelect.disabled=!canSetOperationSupervisor(project.id)||!canEditAssignments;
  const updateSupervisorEditStatus=()=>{
   const selectedId=supervisorSelect.value||null;
   const selectedMember=(state.allMembers||[]).find(member=>member.id===selectedId);
   $('operationEditSupervisorStatus').textContent=selectedId
    ?'سيتم إسناد العملية إلى: '+(selectedMember?.display_name||selectedMember?.username||'المشرف المحدد')+' عند حفظ التعديلات.'
    :(session.supervisor_member_id?'سيتم إلغاء تكليف المشرف الحالي عند حفظ التعديلات.':'لا يوجد مشرف محدد لهذه العملية.');
   $('operationEditClearSupervisor').disabled=!canSetOperationSupervisor(project.id)||!canEditAssignments||!selectedId;
  };
  supervisorSelect.onchange=updateSupervisorEditStatus;
  $('operationEditClearSupervisor').onclick=()=>{supervisorSelect.value='';updateSupervisorEditStatus();};
  updateSupervisorEditStatus();
  const canManageTeam=Boolean(state.platformOwner||state.memberManageProjects?.has(project.id));
  $('operationEditsessionTeams').disabled=!canManageTeam||!canEditAssignments;
  $('operationEditsessionTeam').disabled=!canManageTeam||!canEditAssignments;
```

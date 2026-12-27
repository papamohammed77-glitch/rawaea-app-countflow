# JavaScript — operation roster and KPIs

## Roster and operation metrics
Source: `countflow-admin.html:3457-3510`

```javascript
 async function loadOperationTeam(){
  const s=state.selectedSession;if(!s)return;
  const [assignments,links,teamResult]=await Promise.all([
   loadScopedOperationRows('count_assignments','id,member_id,location_id,status,assigned_at','session_id',s.id,'assigned_at'),
   db.from('count_session_teams').select('id,team_id,status,created_at').eq('project_id',s.project_id).eq('session_id',s.id).order('created_at',{ascending:false}),
   db.from('count_team_overview').select('team_id,team_name,team_code,status,active_members,active_operations').eq('project_id',s.project_id).order('team_name')
  ]);
  if(links.error)throw links.error;if(teamResult.error)throw teamResult.error;
  const activeLinks=(links.data||[]).filter(row=>row.status==='active');
  const linkIds=activeLinks.map(row=>row.id);
  const snapshotResult=linkIds.length?await db.from('count_session_team_members').select('session_team_id,assignment_id,member_id,status').in('session_team_id',linkIds):{data:[],error:null};
  if(snapshotResult.error)throw snapshotResult.error;
  const snapshots=snapshotResult.data||[];
  const assignmentById=new Map((assignments||[]).map(row=>[row.id,row]));
  const teamAssignmentIds=new Set(snapshots.filter(row=>['assigned','active','paused'].includes(row.status)).map(row=>row.assignment_id).filter(Boolean));
  const teams=teamResult.data?.length?teamResult.data:(state.allTeams||[]).filter(team=>team.project_id===s.project_id).map(team=>({team_id:team.id,team_name:team.name,team_code:team.code,status:team.status}));
  const teamByLink=new Map(activeLinks.map(link=>[link.id,teams.find(team=>team.team_id===link.team_id)||{}]));
  const memberById=new Map([...(state.members||[]),...(state.allMembers||[])].filter(member=>member.project_id===s.project_id).map(member=>[member.id,member]));
  const byMember=new Map();
  for(const snapshot of snapshots.filter(row=>['assigned','active'].includes(row.status))){
   const member=memberById.get(snapshot.member_id)||{display_name:'عضو غير متاح'};
   const source='فريق '+(teamByLink.get(snapshot.session_team_id)?.team_name||'غير معروف');
   const current=byMember.get(snapshot.member_id);
   if(current){if(!current.sources.includes(source))current.sources.push(source);}
   else byMember.set(snapshot.member_id,{member_id:snapshot.member_id,assignment_id:snapshot.assignment_id||null,location_id:assignmentById.get(snapshot.assignment_id)?.location_id||null,display_name:member.display_name||member.username||'عداد',username:member.username||'',sources:[source],status_label:snapshot.status==='active'?'يعمل':'مسند'});
  }
  for(const assignment of (assignments||[]).filter(row=>!teamAssignmentIds.has(row.id)&&['assigned','active'].includes(row.status))){
   const member=memberById.get(assignment.member_id)||{display_name:'عضو غير متاح'};
   const current=byMember.get(assignment.member_id);
   if(current){if(!current.sources.includes('مباشر'))current.sources.push('مباشر');}
   else byMember.set(assignment.member_id,{member_id:assignment.member_id,assignment_id:assignment.id,location_id:assignment.location_id,display_name:member.display_name||member.username||'عداد',username:member.username||'',sources:['مباشر'],status_label:assignment.status==='active'?'يعمل':'مسند'});
  }
  const rows=[...byMember.values()].map(row=>({...row,source_label:row.sources.join(' + ')})).sort((a,b)=>String(a.display_name).localeCompare(String(b.display_name),'ar',{numeric:true,sensitivity:'base'}));
  state.operationUnifiedCounterRows=rows;
  $('operationTeamCount').textContent=rows.length.toLocaleString('ar-EG');
  $('operationEditUnifiedCounterCount').textContent=rows.length.toLocaleString('ar-EG');
  operationEditRenderUnifiedCounters(rows);
}
async function loadOperationMetrics(){
  const s=state.selectedSession;if(!s)return;
  const [ec,pc,k]=await Promise.all([
   db.from('count_entries').select('id',{count:'exact',head:true}).eq('session_id',s.id),
   db.from('count_products').select('id',{count:'exact',head:true}).eq('project_id',s.project_id).eq('is_active',true),
   db.rpc('count_session_kpis',{p_session_id:s.id})
  ]);
  if(ec.error||pc.error||k.error)throw(ec.error||pc.error||k.error);
  $('operationEntryCount').textContent=ec.count||0;$('operationProductCount').textContent=pc.count||0;
  const kpi=Array.isArray(k.data)?(k.data[0]||{}):(k.data||{}),expected=Number(kpi.expected_positions||0),counted=Number(kpi.counted_positions||0),totalProducts=Number(kpi.total_products||pc.count||0),countedProducts=Number(kpi.counted_products||0);
  const coverage=totalProducts>0?Math.min(100,countedProducts/totalProducts*100):(expected>0?Math.min(100,counted/expected*100):null);
  $('operationCoverage').textContent=coverage==null?'—':coverage.toFixed(1)+'%';
  $('operationProgressLabel').textContent=totalProducts>0?countedProducts.toLocaleString('ar-EG')+' من '+totalProducts.toLocaleString('ar-EG')+' صنف':(expected>0?counted.toLocaleString('ar-EG')+' من '+expected.toLocaleString('ar-EG')+' موضع':'لا توجد قاعدة أصناف/أرصدة مرجعية بعد');
  $('operationProgressBar').style.width=(coverage==null?0:coverage)+'%';
  $('operationProgressCaption').textContent=coverage==null?'يظهر تقدم التغطية بعد تحميل الأصناف أو الأرصدة المرجعية.':(coverage.toFixed(1)+'% من أصناف المهمة لها نتائج عد مسجلة.');
 }
```

## Member KPI dialog and metrics
Source: `countflow-admin.html:3511-3550`

```javascript
 async function openOperationTeamKpiModal(){
  const s=state.operationEditSession||state.selectedSession;
  if(!s||!(state.platformOwner||state.memberManageProjects?.has(s.project_id)||state.operationManageProjects?.has(s.project_id)||state.operationEditAssignedSupervisor))return notify('لا تملك صلاحية عرض مؤشرات فريق هذه المهمة.',true);
  state.selectedSession=s;
  const modal=$('operationTeamKpiModal');
  if(modal.parentElement!==document.body)document.body.appendChild(modal);
  modal.classList.remove('hidden');
  await loadOperationMemberKpis();
 }
 function closeOperationTeamKpiModal(){
  if(!$('operationTeamKpiModal'))return;
  $('operationTeamKpiModal').classList.add('hidden');state.operationMemberKpisRequestToken++;
 }
 async function loadOperationMemberKpis(){
  const s=state.selectedSession;if(!s)return;
  const token=++state.operationMemberKpisRequestToken;
  $('operationTeamKpiTable').innerHTML='<div class="empty">جار تحميل مؤشرات أعضاء الفريق…</div>';
  const [members,kpi]=await Promise.all([
   db.rpc('count_operation_member_kpis',{p_session_id:s.id}),
   db.rpc('count_session_kpis',{p_session_id:s.id})
  ]);
  if(members.error||kpi.error)throw(members.error||kpi.error);
  if(token!==state.operationMemberKpisRequestToken||state.selectedSession?.id!==s.id)return;
  const rows=Array.isArray(members.data)?members.data:[],summary=Array.isArray(kpi.data)?(kpi.data[0]||{}):(kpi.data||{});
  const events=rows.reduce((sum,x)=>sum+Number(x.count_events||0),0);
  $('operationTeamKpiStats').innerHTML=[
   ['أعضاء لهم إسناد أو نشاط',rows.length],
   ['أحداث المسح',events.toLocaleString('ar-EG')],
   ['أصناف معدودة فريدة للمهمة',Number(summary.counted_products||0).toLocaleString('ar-EG')],
   ['أعضاء متصلون',Number(summary.online_members||0).toLocaleString('ar-EG')]
  ].map(([label,value])=>'<article class="stat"><small>'+label+'</small><strong>'+value+'</strong></article>').join('');
  $('operationTeamKpiTable').innerHTML=rows.length?'<table><thead><tr><th>عضو الفريق</th><th>الدور</th><th>حالة الإسناد</th><th>الأصناف الفريدة</th><th>عمليات المسح</th><th>المواقع</th><th>آخر نشاط</th></tr></thead><tbody>'+rows.map(x=>'<tr><td><b>'+esc(x.display_name)+'</b><span class="sub">'+esc(x.username||'')+'</span></td><td>'+esc(roleName(x.member_role))+'</td><td>'+statusPill(x.assignment_status)+'</td><td><strong>'+Number(x.counted_products||0).toLocaleString('ar-EG')+'</strong></td><td>'+Number(x.count_events||0).toLocaleString('ar-EG')+'</td><td>'+Number(x.counted_locations||0).toLocaleString('ar-EG')+'</td><td>'+date(x.last_counted_at)+'</td></tr>').join('')+'</tbody></table>':'<div class="empty">لم يُسند أعضاء إلى هذه المهمة أو لم يبدأ أي عضو تسجيل العد بعد.</div>';
 }
 function operationLocationContext(locationId,locationMap){
  const trail=[];let current=locationMap.get(locationId),guard=0;
  while(current&&guard++<12){trail.push(current);current=current.parent_id?locationMap.get(current.parent_id):null;}
  const department=trail.find(x=>x.location_type==='department');
  const shelf=trail.find(x=>['shelf','aisle','bin','rack','zone'].includes(x.location_type));
  return {department:department?.name||'—',shelf:shelf?.name||(trail[0]?.name||'—')};
 }
```

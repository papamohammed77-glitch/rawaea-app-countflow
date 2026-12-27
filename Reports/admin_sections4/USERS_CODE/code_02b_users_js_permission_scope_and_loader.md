# Users — project scope, navigation visibility and data loader

**Source:** `countflow-admin.html`  
**Source blob:** `5d8a574127e323e63b8f761ab913a95459606563`  
**All source excerpts below are verbatim from `main`; line ranges are original source line numbers. No application source was edited.

## Project-role navigation and permission-dependent visibility

**Source lines:** `987-1010`

```javascript
  document.querySelectorAll('.nav[data-tab]').forEach(b=>{const ok=b.dataset.tab==='operations'?ops:b.dataset.tab==='members'?team:false;b.classList.toggle('hidden',!ok);b.disabled=!ok;});
  const operationsNav=document.querySelector('.nav[data-tab="operations"]'),operationsLabel=monitorOnly?'المراقبة اللحظية':'إدارة العمليات';
  if(operationsNav){const labelNode=[...operationsNav.childNodes].reverse().find(node=>node.nodeType===3&&String(node.textContent||'').trim());if(labelNode)labelNode.textContent=operationsLabel;else operationsNav.append(document.createTextNode(operationsLabel));operationsNav.setAttribute('aria-label',operationsLabel);}
  const operationsSection=$('tab-operations'),operationsHeading=operationsSection?.querySelector('.headrow h2'),operationsDescription=operationsSection?.querySelector('.headrow .hint');
  if(operationsHeading)operationsHeading.textContent=operationsLabel;
  if(operationsDescription)operationsDescription.textContent=monitorOnly?'عرض المهام وحالة الجرد ونتائج المتابعة للقراءة فقط. لا تتضمن هذه الشاشة إدارة الفريق أو تعديل العمليات.':'كل صف يمثل مهمة جرد مرتبطة بعميل وفرع. افتح المهمة لمتابعة التنفيذ والفريق والنتائج.';
  $('rolesNav')?.classList.add('hidden');
  $('supervisorAppLink')?.classList.toggle('hidden',!state.allowedApplicationCodes.has('app.supervisor.access'));
  $('counterAppLink')?.classList.toggle('hidden',!state.allowedApplicationCodes.has('app.counter.access'));
  $('monitoringAppLink')?.classList.toggle('hidden',!state.allowedApplicationCodes.has('app.monitoring.access'));
  if(ops)activateTab('operations');else if(team)activateTab('members');
 }
 function memberCreationProjects(){const rows=state.projects||[];return state.platformOwner?rows:rows.filter(project=>state.memberManageProjects?.has(project.id));}
 function applyPermissionVisibility(){
  const id=state.project?.id,canManageAnyTeam=Boolean(state.platformOwner||memberCreationProjects().length>0);
  $('memberCreateOpen')?.classList.toggle('hidden',!canManageAnyTeam);
  const canManageRoles=Boolean(state.platformOwner||(!state.projectRoleMode&&state.canManageRoles));
  $('rolesNav')?.classList.toggle('hidden',!canManageRoles);
  if(state.projectRoleMode&&!state.platformOwner){
   $('newOperationButton')?.classList.toggle('hidden',!Boolean(id&&state.operationManageProjects?.has(id)));
   $('overviewNewOperation')?.classList.toggle('hidden',!Boolean(id&&state.operationManageProjects?.has(id)));
  }
 }
 const TAB_PRIMARY_FOR_VIEW=Object.freeze({
```

## Owner account directory RPC plus project membership RPC and project-scoped snapshot assembly

**Source lines:** `2558-2647`

```javascript
  }
  try{
   const loadSnapshot=async()=>{
    const accountRequest=platformOwner
     ?db.rpc('count_user_directory').then(result=>{
       if(result.error)return {rows:state.allAccounts||[],ready:false,error:result.error};
       return {rows:result.data||[],ready:true,error:null};
      }).catch(error=>({rows:state.allAccounts||[],ready:false,error}))
     :Promise.resolve({rows:[],ready:false,error:null});
    if(!ids.length){
     const accountResult=await accountRequest;
     if(!isCurrent())return false;
     state.allAccounts=accountResult.rows;state.accountDirectoryReady=accountResult.ready;
     state.allMembers=[];state.allSessions=[];state.allTeams=[];state.allTeamMembers=[];
     state.teamRosterScopeReady=true;state.teamScopeProjectIds=[];
     state.operationBranches=new Map();state.operationSites=new Map();
     state.operationManageProjects=new Set();state.memberManageProjects=new Set();
     state.assignmentCounts={};state.allAssignments=[];state.teamOverviewReady=true;state.globalOperationsLoaded=true;
     applyPermissionVisibility();renderMembers();renderRoles();renderCustomRoles();renderGlobalOperations();
     if(!isCurrent())return false;
     if(!projectRoleMode)await loadAdminOverview().catch(error=>console.warn('[CountFlow Admin] dashboard refresh failed',error));
     return isCurrent();
    }
    const hasWorkflowPermission=projectId=>{
     if(platformOwner)return true;
     const access=projectModeAccess.get(projectId)||{};
     return access.teamRead===true||access.teamManage===true||access.controlRead===true;
    };
    const teamProjectIds=platformOwner?ids:ids.filter(hasWorkflowPermission);
    const memberProjectIds=projectRoleMode?teamProjectIds:ids;
    const [memberRows,sessions,accountResult,teams,teamMembers]=await Promise.all([
     (async()=>{if(!memberProjectIds.length)return [];const result=await db.rpc('count_project_member_directory_v2',{p_project_ids:memberProjectIds});if(result.error)throw result.error;return result.data||[];})(),
     loadGlobalRows('count_sessions','id,project_id,name,status,supervisor_member_id,operation_type,operation_code,branch_location_id,site_location_id,planned_start_at,planned_end_at,schedule_timezone,priority,counting_mode,created_at,started_at,closed_at',ids,'created_at'),
     accountRequest,
     loadGlobalRows('count_teams','id,project_id,code,name,status,created_at',teamProjectIds,'created_at'),
     loadGlobalRows('count_team_members','id,project_id,team_id,member_id,team_role,status,created_at,updated_at',teamProjectIds,'created_at')
    ]);
    if(!isCurrent())return false;
    const branchIds=[...new Set(sessions.map(session=>session.branch_location_id).filter(Boolean))];
    const siteIds=[...new Set(sessions.map(session=>session.site_location_id).filter(Boolean))];
    const permittedLocationProjects=projectRoleMode?new Set(ids.filter(projectId=>{
     const access=projectModeAccess.get(projectId);return Boolean(access&&(access.locationRead||access.locationManage));
    })):new Set(ids);
    const permittedLocationIds=new Set(sessions.filter(session=>permittedLocationProjects.has(session.project_id)).flatMap(session=>[session.branch_location_id,session.site_location_id]).filter(Boolean));
    const locationIds=[...new Set([...branchIds,...siteIds])].filter(id=>permittedLocationIds.has(id)),locationRows=[];
    for(let i=0;i<locationIds.length;i+=100){
     if(!isCurrent())return false;
     const {data,error}=await db.from('count_locations').select('id,project_id,parent_id,location_type,name,code').in('id',locationIds.slice(i,i+100));
     if(!isCurrent())return false;
     if(error)throw error;locationRows.push(...(data||[]));
    }
    const nextBranches=new Map(locationRows.filter(row=>branchIds.includes(row.id)).map(row=>[row.id,row]));
    const nextSites=new Map(locationRows.filter(row=>siteIds.includes(row.id)).map(row=>[row.id,row]));
    const sessionIds=sessions.filter(session=>teamProjectIds.includes(session.project_id)).map(session=>session.id);
    const nextAssignments=[],nextAssignmentCounts={};
    for(let i=0;i<sessionIds.length;i+=80){
     const chunk=sessionIds.slice(i,i+80);let offset=0;
     while(true){
      if(!isCurrent())return false;
      const {data,error}=await db.from('count_assignments').select('id,session_id,member_id,status,project_id').in('session_id',chunk).order('id',{ascending:true}).range(offset,offset+999);
      if(!isCurrent())return false;
      if(error)throw error;const page=data||[];
      nextAssignments.push(...page);
      for(const assignment of page){
       if(assignment.status==='done')continue;
       nextAssignmentCounts[assignment.session_id]??=new Set();nextAssignmentCounts[assignment.session_id].add(assignment.member_id);
      }
      if(page.length<1000)break;offset+=1000;
     }
    }
    if(!isCurrent())return false;
    for(const id of Object.keys(nextAssignmentCounts))nextAssignmentCounts[id]=nextAssignmentCounts[id].size;
    // Commit one coherent snapshot only after all core reads and relation pages succeed.
    state.allAccounts=accountResult.rows;state.accountDirectoryReady=accountResult.ready;
    if(accountResult.error)console.warn('[CountFlow Admin] account directory refresh failed; account totals are marked unavailable',accountResult.error);
    state.allMembers=memberRows;state.allSessions=sessions;state.allTeams=teams;state.allTeamMembers=teamMembers;
    state.teamRosterScopeReady=teamProjectIds.length===ids.length;state.teamScopeProjectIds=teamProjectIds;
    state.operationBranches=nextBranches;state.operationSites=nextSites;
    state.memberManageProjects=new Set(projects.filter(project=>platformOwner||(projectModeAccess.get(project.id)||{}).teamManage===true).map(project=>project.id));
    state.operationManageProjects=new Set(projects.filter(project=>platformOwner||(projectModeAccess.get(project.id)||{}).operationManage===true).map(project=>project.id));
    state.allAssignments=nextAssignments;state.assignmentCounts=nextAssignmentCounts;
    state.globalOperationsLoaded=true;state.teamOverviewReady=true;
    const connectionLabel=$('overviewConnectionState');if(connectionLabel&&state.overviewRealtimeStatus==='SUBSCRIBED')connectionLabel.textContent='مزامنة آنية متصلة · مراجعة دورية كل 30 ثانية';
    applyPermissionVisibility();applyProjectRoleNavigation();
    renderMembers();renderRoles();renderCustomRoles();renderGlobalOperations();
    if(!isCurrent())return false;
    if($('tab-teams')?.classList.contains('active'))await loadTeams().catch(error=>console.warn('[CountFlow Admin] team list refresh failed',error));
    if(!isCurrent())return false;
    if(state.selectedSession&&$('operationDetail')&&!$('operationDetail').classList.contains('hidden')){
     await Promise.all([loadOperationTeam(),loadOperationMetrics(),loadOperationRecentEntries()].map(promise=>promise.catch(error=>console.warn('[CountFlow Admin] operation detail refresh failed',error))));
```

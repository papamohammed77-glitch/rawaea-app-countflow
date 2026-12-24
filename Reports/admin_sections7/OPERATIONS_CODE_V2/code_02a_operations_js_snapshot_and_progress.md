# code_02a_operations_js_snapshot_and_progress.md

Source: countflow-admin.html:2680-2825 (verbatim; 146 lines)

```javascript
 async function loadGlobalOperations(){
  const requestToken=++state.globalOperationsRequestToken;
  const userId=state.user?.id||null;
  const platformOwner=state.platformOwner===true,projectRoleMode=state.projectRoleMode;
  const projects=(state.projects||[]).map(project=>({...project}));
  const ids=projects.map(project=>project.id).filter(Boolean);
  const projectScopeKey=JSON.stringify(projects.map(project=>[project.id,project.client_id,project.code,project.status]));
  const projectModeAccess=new Map(state.projectModeAccess||[]);
  const isCurrent=()=>requestToken===state.globalOperationsRequestToken&&state.user?.id===userId&&
   state.platformOwner===platformOwner&&state.projectRoleMode===projectRoleMode&&
   JSON.stringify((state.projects||[]).map(project=>[project.id,project.client_id,project.code,project.status]))===projectScopeKey;
  if(!isCurrent())return false;
  // Keep the last committed snapshot intact during background refreshes.
  if(!state.globalOperationsLoaded){
   state.teamOverviewReady=false;state.teamRosterScopeReady=false;state.teamScopeProjectIds=[];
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
     state.assignmentCounts={};state.operationTeamCounts={};state.allAssignments=[];state.teamOverviewReady=true;state.globalOperationsLoaded=true;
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
    const [memberRows,sessions,accountResult,teams,teamMembers,sessionTeamLinks]=await Promise.all([
     (async()=>{if(!memberProjectIds.length)return [];const result=await db.rpc('count_project_member_directory_v2',{p_project_ids:memberProjectIds});if(result.error)throw result.error;return result.data||[];})(),
     loadGlobalRows('count_sessions','id,project_id,name,status,supervisor_member_id,operation_type,operation_code,branch_location_id,site_location_id,planned_start_at,planned_end_at,schedule_timezone,priority,counting_mode,created_at,started_at,closed_at',ids,'created_at'),
     accountRequest,
     loadGlobalRows('count_teams','id,project_id,code,name,status,created_at',teamProjectIds,'created_at'),
     loadGlobalRows('count_team_members','id,project_id,team_id,member_id,team_role,status,created_at,updated_at',teamProjectIds,'created_at'),
     loadGlobalRows('count_session_teams','id,project_id,session_id,team_id,status,created_at,removed_at',teamProjectIds,'created_at')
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
    const nextOperationTeamCounts={};
    for(const link of sessionTeamLinks){if(link.status==='active')nextOperationTeamCounts[link.session_id]=(nextOperationTeamCounts[link.session_id]||0)+1;}
    // Commit one coherent snapshot only after all core reads and relation pages succeed.
    state.allAccounts=accountResult.rows;state.accountDirectoryReady=accountResult.ready;
    if(accountResult.error)console.warn('[CountFlow Admin] account directory refresh failed; account totals are marked unavailable',accountResult.error);
    state.allMembers=memberRows;state.allSessions=sessions;state.allTeams=teams;state.allTeamMembers=teamMembers;
    state.teamRosterScopeReady=teamProjectIds.length===ids.length;state.teamScopeProjectIds=teamProjectIds;
    state.operationBranches=nextBranches;state.operationSites=nextSites;state.operationTeamCounts=nextOperationTeamCounts;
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
    if(state.selectedSession&&$('operationDetailModal')&&!$('operationDetailModal').classList.contains('hidden')){
     await Promise.all([loadOperationTeam(),loadOperationMetrics(),loadOperationRecentEntries()].map(promise=>promise.catch(error=>console.warn('[CountFlow Admin] operation detail refresh failed',error))));
     if(!isCurrent())return false;
     if(!$('operationTeamKpiModal').classList.contains('hidden'))await loadOperationMemberKpis().catch(error=>console.warn('[CountFlow Admin] member KPI refresh failed',error));
    }
    if(!isCurrent())return false;
    if(!projectRoleMode)await loadAdminOverview().catch(error=>console.warn('[CountFlow Admin] dashboard query failed',error));
    if(!isCurrent())return false;
    renderGlobalOperations();
    return isCurrent();
   };
   if(state.globalOperationsLoaded)return await loadSnapshot();
   return await withTableSkeletons([['memberTable',5,6],['operationsTable',6,9]],loadSnapshot);
  }catch(error){
   if(!isCurrent())return false;
   throw error;
  }
 }
 function isOverviewQaProject(record){
  const hasMarker=value=>/^QA(?:[_\s-]|P\d|$)/i.test(String(value||'').trim());
  const code=record?.code??record?.project_code,name=record?.name??record?.project_name;
  return hasMarker(code)&&hasMarker(name);
 }
 async function loadAdminOverview(){
  const requestToken=(state.overviewRequestToken||0)+1;state.overviewRequestToken=requestToken;
  const projectIds=(state.projects||[]).map(p=>p.id).filter(Boolean);
  if(!projectIds.length){state.overviewRows=[];state.overviewLoadedAt=Date.now();state.overviewError=null;renderAdminOverview();return;}
  try{
   const rows=[];let offset=0;const pageSize=500,maxRows=10000;
   while(true){
    const {data,error}=await db.from('count_operation_overview')
     .select('client_id,project_id,project_name,project_code,session_id,operation_name,operation_status,active_products,counted_products,operation_created_at')
     .in('project_id',projectIds).order('operation_created_at',{ascending:false}).range(offset,offset+pageSize-1);
    if(error)throw error;
    const page=data||[];rows.push(...page);
    if(rows.length>maxRows)throw new Error('تجاوز عدد العمليات حد القراءة الآمن 10,000 صف؛ لم تُعرض قراءة جزئية للمؤشرات.');
    if(page.length<pageSize)break;offset+=pageSize;
   }
   if(requestToken!==state.overviewRequestToken)return;
   state.overviewRows=rows;state.overviewLoadedAt=Date.now();state.overviewError=null;renderAdminOverview();
```


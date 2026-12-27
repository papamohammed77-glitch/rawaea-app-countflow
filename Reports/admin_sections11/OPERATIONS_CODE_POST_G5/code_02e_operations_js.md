# Global Operations loader and data projection

**Source:** `countflow-admin.html` — lines 2838–2965.

```javascript
002838 |  async function loadGlobalOperations(){
002839 |   const requestToken=++state.globalOperationsRequestToken;
002840 |   const userId=state.user?.id||null;
002841 |   const platformOwner=state.platformOwner===true,projectRoleMode=state.projectRoleMode;
002842 |   const projects=(state.projects||[]).map(project=>({...project}));
002843 |   const ids=projects.map(project=>project.id).filter(Boolean);
002844 |   const projectScopeKey=JSON.stringify(projects.map(project=>[project.id,project.client_id,project.code,project.status]));
002845 |   const projectModeAccess=new Map(state.projectModeAccess||[]);
002846 |   const isCurrent=()=>requestToken===state.globalOperationsRequestToken&&state.user?.id===userId&&
002847 |    state.platformOwner===platformOwner&&state.projectRoleMode===projectRoleMode&&
002848 |    JSON.stringify((state.projects||[]).map(project=>[project.id,project.client_id,project.code,project.status]))===projectScopeKey;
002849 |   if(!isCurrent())return false;
002850 |   // Keep the last committed snapshot intact during background refreshes.
002851 |   if(!state.globalOperationsLoaded){
002852 |    state.teamOverviewReady=false;state.teamRosterScopeReady=false;state.teamScopeProjectIds=[];
002853 |   }
002854 |   try{
002855 |    const loadSnapshot=async()=>{
002856 |     const accountRequest=platformOwner
002857 |      ?db.rpc('count_user_directory').then(result=>{
002858 |        if(result.error)return {rows:state.allAccounts||[],ready:false,error:result.error};
002859 |        return {rows:result.data||[],ready:true,error:null};
002860 |       }).catch(error=>({rows:state.allAccounts||[],ready:false,error}))
002861 |      :Promise.resolve({rows:[],ready:false,error:null});
002862 |     if(!ids.length){
002863 |      const accountResult=await accountRequest;
002864 |      if(!isCurrent())return false;
002865 |      state.allAccounts=accountResult.rows;state.accountDirectoryReady=accountResult.ready;
002866 |      state.allMembers=[];state.allSessions=[];state.allTeams=[];state.allTeamMembers=[];
002867 |      state.teamRosterScopeReady=true;state.teamScopeProjectIds=[];
002868 |      state.operationBranches=new Map();state.operationSites=new Map();
002869 |      state.operationManageProjects=new Set();state.memberManageProjects=new Set();
002870 |      state.assignmentCounts={};state.operationTeamCounts={};state.allAssignments=[];state.teamOverviewReady=true;state.globalOperationsLoaded=true;
002871 |      applyPermissionVisibility();renderMembers();renderRoles();renderCustomRoles();renderGlobalOperations();
002872 |      if(!isCurrent())return false;
002873 |      if(!projectRoleMode)await loadAdminOverview().catch(error=>console.warn('[CountFlow Admin] dashboard refresh failed',error));
002874 |      return isCurrent();
002875 |     }
002876 |     const hasWorkflowPermission=projectId=>{
002877 |      if(platformOwner)return true;
002878 |      const access=projectModeAccess.get(projectId)||{};
002879 |      return access.teamRead===true||access.teamManage===true||access.controlRead===true;
002880 |     };
002881 |     const teamProjectIds=platformOwner?ids:ids.filter(hasWorkflowPermission);
002882 |     const memberProjectIds=projectRoleMode?teamProjectIds:ids;
002883 |     const [memberRows,sessions,accountResult,teams,teamMembers,sessionTeamLinks]=await Promise.all([
002884 |      (async()=>{if(!memberProjectIds.length)return [];const result=await db.rpc('count_project_member_directory_v2',{p_project_ids:memberProjectIds});if(result.error)throw result.error;return result.data||[];})(),
002885 |      loadGlobalRows('count_sessions','id,project_id,name,status,supervisor_member_id,operation_type,operation_code,branch_location_id,site_location_id,planned_start_at,planned_end_at,schedule_timezone,priority,counting_mode,instructions,show_expected_quantity,capture_images,require_images,allow_unknown_products,created_at,started_at,closed_at',ids,'created_at'),
002886 |      accountRequest,
002887 |      loadGlobalRows('count_teams','id,project_id,code,name,status,created_at',teamProjectIds,'created_at'),
002888 |      loadGlobalRows('count_team_members','id,project_id,team_id,member_id,team_role,status,created_at,updated_at',teamProjectIds,'created_at'),
002889 |      loadGlobalRows('count_session_teams','id,project_id,session_id,team_id,status,created_at,removed_at',teamProjectIds,'created_at')
002890 |     ]);
002891 |     if(!isCurrent())return false;
002892 |     const branchIds=[...new Set(sessions.map(session=>session.branch_location_id).filter(Boolean))];
002893 |     const siteIds=[...new Set(sessions.map(session=>session.site_location_id).filter(Boolean))];
002894 |     const permittedLocationProjects=projectRoleMode?new Set(ids.filter(projectId=>{
002895 |      const access=projectModeAccess.get(projectId);return Boolean(access&&(access.locationRead||access.locationManage));
002896 |     })):new Set(ids);
002897 |     const permittedLocationIds=new Set(sessions.filter(session=>permittedLocationProjects.has(session.project_id)).flatMap(session=>[session.branch_location_id,session.site_location_id]).filter(Boolean));
002898 |     const locationIds=[...new Set([...branchIds,...siteIds])].filter(id=>permittedLocationIds.has(id)),locationRows=[];
002899 |     for(let i=0;i<locationIds.length;i+=100){
002900 |      if(!isCurrent())return false;
002901 |      const {data,error}=await db.from('count_locations').select('id,project_id,parent_id,location_type,name,code').in('id',locationIds.slice(i,i+100));
002902 |      if(!isCurrent())return false;
002903 |      if(error)throw error;locationRows.push(...(data||[]));
002904 |     }
002905 |     const nextBranches=new Map(locationRows.filter(row=>branchIds.includes(row.id)).map(row=>[row.id,row]));
002906 |     const nextSites=new Map(locationRows.filter(row=>siteIds.includes(row.id)).map(row=>[row.id,row]));
002907 |     const sessionIds=sessions.filter(session=>teamProjectIds.includes(session.project_id)).map(session=>session.id);
002908 |     const nextAssignments=[],nextAssignmentCounts={};
002909 |     for(let i=0;i<sessionIds.length;i+=80){
002910 |      const chunk=sessionIds.slice(i,i+80);let offset=0;
002911 |      while(true){
002912 |       if(!isCurrent())return false;
002913 |       const {data,error}=await db.from('count_assignments').select('id,session_id,member_id,status,project_id').in('session_id',chunk).order('id',{ascending:true}).range(offset,offset+999);
002914 |       if(!isCurrent())return false;
002915 |       if(error)throw error;const page=data||[];
002916 |       nextAssignments.push(...page);
002917 |       for(const assignment of page){
002918 |        if(assignment.status==='done')continue;
002919 |        nextAssignmentCounts[assignment.session_id]??=new Set();nextAssignmentCounts[assignment.session_id].add(assignment.member_id);
002920 |       }
002921 |       if(page.length<1000)break;offset+=1000;
002922 |      }
002923 |     }
002924 |     if(!isCurrent())return false;
002925 |     for(const id of Object.keys(nextAssignmentCounts))nextAssignmentCounts[id]=nextAssignmentCounts[id].size;
002926 |     const nextOperationTeamCounts={};
002927 |     for(const link of sessionTeamLinks){if(link.status==='active')nextOperationTeamCounts[link.session_id]=(nextOperationTeamCounts[link.session_id]||0)+1;}
002928 |     // Commit one coherent snapshot only after all core reads and relation pages succeed.
002929 |     state.allAccounts=accountResult.rows;state.accountDirectoryReady=accountResult.ready;
002930 |     if(accountResult.error)console.warn('[CountFlow Admin] account directory refresh failed; account totals are marked unavailable',accountResult.error);
002931 |     state.allMembers=memberRows;state.allSessions=sessions;state.allTeams=teams;state.allTeamMembers=teamMembers;
002932 |     state.teamRosterScopeReady=teamProjectIds.length===ids.length;state.teamScopeProjectIds=teamProjectIds;
002933 |     state.operationBranches=nextBranches;state.operationSites=nextSites;state.operationTeamCounts=nextOperationTeamCounts;
002934 |     state.memberManageProjects=new Set(projects.filter(project=>platformOwner||(projectModeAccess.get(project.id)||{}).teamManage===true).map(project=>project.id));
002935 |     state.operationManageProjects=new Set(projects.filter(project=>platformOwner||(projectModeAccess.get(project.id)||{}).operationManage===true).map(project=>project.id));
002936 |     state.allAssignments=nextAssignments;state.assignmentCounts=nextAssignmentCounts;
002937 |     state.globalOperationsLoaded=true;state.teamOverviewReady=true;
002938 |     const connectionLabel=$('overviewConnectionState');if(connectionLabel&&state.overviewRealtimeStatus==='SUBSCRIBED')connectionLabel.textContent='مزامنة آنية متصلة · مراجعة دورية كل 30 ثانية';
002939 |     applyPermissionVisibility();applyProjectRoleNavigation();
002940 |     renderMembers();renderRoles();renderCustomRoles();renderGlobalOperations();
002941 |     if(!isCurrent())return false;
002942 |     if($('tab-teams')?.classList.contains('active'))await loadTeams().catch(error=>console.warn('[CountFlow Admin] team list refresh failed',error));
002943 |     if(!isCurrent())return false;
002944 |     if(state.selectedSession&&$('operationDetailModal')&&!$('operationDetailModal').classList.contains('hidden')){
002945 |      await Promise.all([loadOperationTeam(),loadOperationMetrics(),loadOperationRecentEntries()].map(promise=>promise.catch(error=>console.warn('[CountFlow Admin] operation detail refresh failed',error))));
002946 |      if(!isCurrent())return false;
002947 |      if(!$('operationTeamKpiModal').classList.contains('hidden'))await loadOperationMemberKpis().catch(error=>console.warn('[CountFlow Admin] member KPI refresh failed',error));
002948 |     }
002949 |     if(!isCurrent())return false;
002950 |     if(!projectRoleMode)await loadAdminOverview().catch(error=>console.warn('[CountFlow Admin] dashboard query failed',error));
002951 |     if(!isCurrent())return false;
002952 |     renderGlobalOperations();
002953 |     return isCurrent();
002954 |    };
002955 |    if(state.globalOperationsLoaded)return await loadSnapshot();
002956 |    return await withTableSkeletons([['memberTable',5,6],['operationsTable',6,9]],loadSnapshot);
002957 |   }catch(error){
002958 |    if(!isCurrent())return false;
002959 |    throw error;
002960 |   }
002961 |  }
002962 |  function isOverviewQaProject(record){
002963 |   const hasMarker=value=>/^QA(?:[_\s-]|P\d|$)/i.test(String(value||'').trim());
002964 |   const code=record?.code??record?.project_code,name=record?.name??record?.project_name;
002965 |   return hasMarker(code)&&hasMarker(name);
```

# Shared row loader and global operations loader — lines 2543-2668

```text
2543:  async function loadGlobalRows(table,columns,projectIds,orderColumn){
2544:   const result=[];const chunkSize=80,pageSize=500;
2545:   for(let i=0;i<projectIds.length;i+=chunkSize){const ids=projectIds.slice(i,i+chunkSize);let offset=0;
2546:    while(true){const {data,error}=await db.from(table).select(columns).in('project_id',ids).order(orderColumn,{ascending:false}).order('id',{ascending:true}).range(offset,offset+pageSize-1);if(error)throw error;const page=data||[];result.push(...page);if(page.length<pageSize)break;offset+=pageSize;}
2547:   }
2548:   return result;
2549:  }
2550:  async function loadGlobalOperations(){
2551:   const requestToken=++state.globalOperationsRequestToken;
2552:   const userId=state.user?.id||null;
2553:   const platformOwner=state.platformOwner===true,projectRoleMode=state.projectRoleMode;
2554:   const projects=(state.projects||[]).map(project=>({...project}));
2555:   const ids=projects.map(project=>project.id).filter(Boolean);
2556:   const projectScopeKey=JSON.stringify(projects.map(project=>[project.id,project.client_id,project.code,project.status]));
2557:   const projectModeAccess=new Map(state.projectModeAccess||[]);
2558:   const isCurrent=()=>requestToken===state.globalOperationsRequestToken&&state.user?.id===userId&&
2559:    state.platformOwner===platformOwner&&state.projectRoleMode===projectRoleMode&&
2560:    JSON.stringify((state.projects||[]).map(project=>[project.id,project.client_id,project.code,project.status]))===projectScopeKey;
2561:   if(!isCurrent())return false;
2562:   // Keep the last committed snapshot intact during background refreshes.
2563:   if(!state.globalOperationsLoaded){
2564:    state.teamOverviewReady=false;state.teamRosterScopeReady=false;state.teamScopeProjectIds=[];
2565:   }
2566:   try{
2567:    const loadSnapshot=async()=>{
2568:     const accountRequest=platformOwner
2569:      ?db.rpc('count_user_directory').then(result=>{
2570:        if(result.error)return {rows:state.allAccounts||[],ready:false,error:result.error};
2571:        return {rows:result.data||[],ready:true,error:null};
2572:       }).catch(error=>({rows:state.allAccounts||[],ready:false,error}))
2573:      :Promise.resolve({rows:[],ready:false,error:null});
2574:     if(!ids.length){
2575:      const accountResult=await accountRequest;
2576:      if(!isCurrent())return false;
2577:      state.allAccounts=accountResult.rows;state.accountDirectoryReady=accountResult.ready;
2578:      state.allMembers=[];state.allSessions=[];state.allTeams=[];state.allTeamMembers=[];
2579:      state.teamRosterScopeReady=true;state.teamScopeProjectIds=[];
2580:      state.operationBranches=new Map();state.operationSites=new Map();
2581:      state.operationManageProjects=new Set();state.memberManageProjects=new Set();
2582:      state.assignmentCounts={};state.allAssignments=[];state.teamOverviewReady=true;state.globalOperationsLoaded=true;
2583:      applyPermissionVisibility();renderMembers();renderRoles();renderCustomRoles();renderGlobalOperations();
2584:      if(!isCurrent())return false;
2585:      if(!projectRoleMode)await loadAdminOverview().catch(error=>console.warn('[CountFlow Admin] dashboard refresh failed',error));
2586:      return isCurrent();
2587:     }
2588:     const hasWorkflowPermission=projectId=>{
2589:      if(platformOwner)return true;
2590:      const access=projectModeAccess.get(projectId)||{};
2591:      return access.teamRead===true||access.teamManage===true||access.controlRead===true;
2592:     };
2593:     const teamProjectIds=platformOwner?ids:ids.filter(hasWorkflowPermission);
2594:     const memberProjectIds=projectRoleMode?teamProjectIds:ids;
2595:     const [memberRows,sessions,accountResult,teams,teamMembers]=await Promise.all([
2596:      (async()=>{if(!memberProjectIds.length)return [];const result=await db.rpc('count_project_member_directory_v2',{p_project_ids:memberProjectIds});if(result.error)throw result.error;return result.data||[];})(),
2597:      loadGlobalRows('count_sessions','id,project_id,name,status,supervisor_member_id,operation_type,operation_code,branch_location_id,site_location_id,planned_start_at,planned_end_at,schedule_timezone,priority,counting_mode,created_at,started_at,closed_at',ids,'created_at'),
2598:      accountRequest,
2599:      loadGlobalRows('count_teams','id,project_id,code,name,status,created_at',teamProjectIds,'created_at'),
2600:      loadGlobalRows('count_team_members','id,project_id,team_id,member_id,team_role,status,created_at,updated_at',teamProjectIds,'created_at')
2601:     ]);
2602:     if(!isCurrent())return false;
2603:     const branchIds=[...new Set(sessions.map(session=>session.branch_location_id).filter(Boolean))];
2604:     const siteIds=[...new Set(sessions.map(session=>session.site_location_id).filter(Boolean))];
2605:     const permittedLocationProjects=projectRoleMode?new Set(ids.filter(projectId=>{
2606:      const access=projectModeAccess.get(projectId);return Boolean(access&&(access.locationRead||access.locationManage));
2607:     })):new Set(ids);
2608:     const permittedLocationIds=new Set(sessions.filter(session=>permittedLocationProjects.has(session.project_id)).flatMap(session=>[session.branch_location_id,session.site_location_id]).filter(Boolean));
2609:     const locationIds=[...new Set([...branchIds,...siteIds])].filter(id=>permittedLocationIds.has(id)),locationRows=[];
2610:     for(let i=0;i<locationIds.length;i+=100){
2611:      if(!isCurrent())return false;
2612:      const {data,error}=await db.from('count_locations').select('id,project_id,parent_id,location_type,name,code').in('id',locationIds.slice(i,i+100));
2613:      if(!isCurrent())return false;
2614:      if(error)throw error;locationRows.push(...(data||[]));
2615:     }
2616:     const nextBranches=new Map(locationRows.filter(row=>branchIds.includes(row.id)).map(row=>[row.id,row]));
2617:     const nextSites=new Map(locationRows.filter(row=>siteIds.includes(row.id)).map(row=>[row.id,row]));
2618:     const sessionIds=sessions.filter(session=>teamProjectIds.includes(session.project_id)).map(session=>session.id);
2619:     const nextAssignments=[],nextAssignmentCounts={};
2620:     for(let i=0;i<sessionIds.length;i+=80){
2621:      const chunk=sessionIds.slice(i,i+80);let offset=0;
2622:      while(true){
2623:       if(!isCurrent())return false;
2624:       const {data,error}=await db.from('count_assignments').select('id,session_id,member_id,status,project_id').in('session_id',chunk).order('id',{ascending:true}).range(offset,offset+999);
2625:       if(!isCurrent())return false;
2626:       if(error)throw error;const page=data||[];
2627:       nextAssignments.push(...page);
2628:       for(const assignment of page){
2629:        if(assignment.status==='done')continue;
2630:        nextAssignmentCounts[assignment.session_id]??=new Set();nextAssignmentCounts[assignment.session_id].add(assignment.member_id);
2631:       }
2632:       if(page.length<1000)break;offset+=1000;
2633:      }
2634:     }
2635:     if(!isCurrent())return false;
2636:     for(const id of Object.keys(nextAssignmentCounts))nextAssignmentCounts[id]=nextAssignmentCounts[id].size;
2637:     // Commit one coherent snapshot only after all core reads and relation pages succeed.
2638:     state.allAccounts=accountResult.rows;state.accountDirectoryReady=accountResult.ready;
2639:     if(accountResult.error)console.warn('[CountFlow Admin] account directory refresh failed; account totals are marked unavailable',accountResult.error);
2640:     state.allMembers=memberRows;state.allSessions=sessions;state.allTeams=teams;state.allTeamMembers=teamMembers;
2641:     state.teamRosterScopeReady=teamProjectIds.length===ids.length;state.teamScopeProjectIds=teamProjectIds;
2642:     state.operationBranches=nextBranches;state.operationSites=nextSites;
2643:     state.memberManageProjects=new Set(projects.filter(project=>platformOwner||(projectModeAccess.get(project.id)||{}).teamManage===true).map(project=>project.id));
2644:     state.operationManageProjects=new Set(projects.filter(project=>platformOwner||(projectModeAccess.get(project.id)||{}).operationManage===true).map(project=>project.id));
2645:     state.allAssignments=nextAssignments;state.assignmentCounts=nextAssignmentCounts;
2646:     state.globalOperationsLoaded=true;state.teamOverviewReady=true;
2647:     const connectionLabel=$('overviewConnectionState');if(connectionLabel&&state.overviewRealtimeStatus==='SUBSCRIBED')connectionLabel.textContent='مزامنة آنية متصلة · مراجعة دورية كل 30 ثانية';
2648:     applyPermissionVisibility();applyProjectRoleNavigation();
2649:     renderMembers();renderRoles();renderCustomRoles();renderGlobalOperations();
2650:     if(!isCurrent())return false;
2651:     if($('tab-teams')?.classList.contains('active'))await loadTeams().catch(error=>console.warn('[CountFlow Admin] team list refresh failed',error));
2652:     if(!isCurrent())return false;
2653:     if(state.selectedSession&&$('operationDetail')&&!$('operationDetail').classList.contains('hidden')){
2654:      await Promise.all([loadOperationTeam(),loadOperationMetrics(),loadOperationRecentEntries()].map(promise=>promise.catch(error=>console.warn('[CountFlow Admin] operation detail refresh failed',error))));
2655:      if(!isCurrent())return false;
2656:      if(!$('operationTeamKpiModal').classList.contains('hidden'))await loadOperationMemberKpis().catch(error=>console.warn('[CountFlow Admin] member KPI refresh failed',error));
2657:     }
2658:     if(!isCurrent())return false;
2659:     if(!projectRoleMode)await loadAdminOverview().catch(error=>console.warn('[CountFlow Admin] dashboard query failed',error));
2660:     return isCurrent();
2661:    };
2662:    if(state.globalOperationsLoaded)return await loadSnapshot();
2663:    return await withTableSkeletons([['memberTable',5,6],['operationsTable',6,9]],loadSnapshot);
2664:   }catch(error){
2665:    if(!isCurrent())return false;
2666:    throw error;
2667:   }
2668:  }
```

# Eligibility, assignment buckets, and person-level model — lines 2696-2810

```text
2696:  function overviewCountEligibility(member){
2697:   if(!member||member.status!=='active')return 'ineligible';
2698:   const role=(state.roles||[]).find(item=>item.id===member.role_id);
2699:   if(!role)return 'unknown';
2700:   if(role.is_active!==true||role.scope!=='project'||role.role_key==='supervisor')return 'ineligible';
2701:   const hasPermissionCatalog=(state.permissions||[]).some(permission=>permission.code==='count.entry.create');
2702:   if(hasPermissionCatalog){
2703:    const grants=state.rolePermissions?.get(member.role_id);
2704:    return grants instanceof Set&&grants.has('count.entry.create')?'eligible':'ineligible';
2705:   }
2706:   const appPermissions=new Set(member.application_permissions||[]);
2707:   // count_project_assignable_roles is backed by count_can_assign_project_role(), which rejects app.counter.access roles without count.entry.create.
2708:   if(role.role_key==='counter'&&appPermissions.has('app.counter.access'))return 'eligible';
2709:   return 'unknown';
2710:  }
2711:  function overviewAssignmentBucket(assignment,session){
2712:   if(assignment.status==='done')return 'done';
2713:   if(!['assigned','active','paused'].includes(assignment.status))return 'integrity';
2714:   if(!session||session.id!==assignment.session_id||session.project_id!==assignment.project_id)return 'integrity';
2715:   if(['completed','cancelled','closed','archived'].includes(session.status))return 'integrity';
2716:   if(assignment.status==='paused'||session.status==='paused')return 'paused';
2717:   if(session.status==='planned')return 'planned';
2718:   if(session.status==='review')return 'review';
2719:   if(session.status==='active'&&['assigned','active'].includes(assignment.status))return 'running';
2720:   return 'integrity';
2721:  }
2722:  function getOverviewAssignmentModel(){
2723:   const excludedQaProjectIds=new Set((state.projects||[]).filter(isOverviewQaProject).map(project=>project.id));
2724:   const businessProjects=(state.projects||[]).filter(project=>!excludedQaProjectIds.has(project.id));
2725:   const businessProjectIds=new Set(businessProjects.map(project=>project.id));
2726:   const sessionsById=new Map((state.allSessions||[]).filter(session=>!excludedQaProjectIds.has(session.project_id)).map(session=>[session.id,session]));
2727:   const teamById=new Map((state.allTeams||[]).filter(team=>!excludedQaProjectIds.has(team.project_id)).map(team=>[team.id,team]));
2728:   const membershipRows=(state.allMembers||[]).filter(member=>businessProjectIds.has(member.project_id));
2729:   const membershipPeople=new Map(),membershipCounts={total:membershipRows.length,active:0,paused:0,removed:0,other:0,uniquePeople:0,byRole:{}};
2730:   const roleNames={counter:'عداد',supervisor:'مشرف',auditor:'مراقب',custom:'دور مخصص'};
2731:   for(const member of membershipRows){
2732:    const role=(state.roles||[]).find(item=>item.id===member.role_id);
2733:    const roleKey=role?.role_key||member.role||'other';
2734:    const roleName=role?.name||member.role_name||roleNames[roleKey]||roleKey;
2735:    const status=member.status||'other';
2736:    if(status==='active')membershipCounts.active++;else if(status==='paused')membershipCounts.paused++;else if(status==='removed')membershipCounts.removed++;else membershipCounts.other++;
2737:    if(!membershipCounts.byRole[roleKey])membershipCounts.byRole[roleKey]={key:roleKey,name:roleName,memberships:0,active:0,uniqueUsers:new Set()};
2738:    const group=membershipCounts.byRole[roleKey];group.memberships++;if(status==='active')group.active++;if(member.user_id)group.uniqueUsers.add(member.user_id);
2739:    if(member.user_id){
2740:     if(!membershipPeople.has(member.user_id))membershipPeople.set(member.user_id,{id:member.user_id,name:member.display_name||member.username||'عضو بدون اسم',memberships:[]});
2741:     membershipPeople.get(member.user_id).memberships.push(member);
2742:    }
2743:   }
2744:   membershipCounts.uniquePeople=membershipPeople.size;
2745:   Object.values(membershipCounts.byRole).forEach(group=>{group.uniqueUsers=group.uniqueUsers.size;});
2746:   const accountDirectoryAvailable=state.platformOwner===true&&state.accountDirectoryReady===true;
2747:   const accountRows=accountDirectoryAvailable?(state.allAccounts||[]):[];
2748:   const accountCounts={available:accountDirectoryAvailable,total:accountRows.length,active:0,paused:0,other:0,withProjectMembership:0,withoutProjectMembership:0,uniqueProjectPeople:membershipPeople.size,membersWithoutAccount:null,platformOwnerMemberships:0};
2749:   const accountByUserId=new Map(accountRows.map(account=>[account.user_id,account]));
2750:   accountCounts.platformOwnerMemberships=state.platformOwner===true?membershipRows.filter(member=>member.status==='active'&&member.user_id===state.user?.id).length:0;
2751:   accountCounts.membersWithoutAccount=accountDirectoryAvailable
2752:    ?new Set(membershipRows.filter(member=>member.status==='active'&&member.user_id&&!accountByUserId.has(member.user_id)&&!(state.platformOwner===true&&member.user_id===state.user?.id)).map(member=>member.user_id)).size
2753:    :null;
2754:   for(const account of accountRows){
2755:    if(account.status==='active')accountCounts.active++;else if(account.status==='paused')accountCounts.paused++;else accountCounts.other++;
2756:    const assignments=Array.isArray(account.project_assignments)?account.project_assignments:[];
2757:    const visibleMemberships=assignments.filter(item=>businessProjectIds.has(item.project_id)&&item.membership_status!=='removed');
2758:    if(visibleMemberships.length)accountCounts.withProjectMembership++;else accountCounts.withoutProjectMembership++;
2759:   }
2760:   const eligibleMembershipById=new Map(),people=new Map();
2761:   let unknownEligibilityMemberships=0;
2762:   for(const member of membershipRows){
2763:    if(member.status!=='active')continue;
2764:    const eligibility=overviewCountEligibility(member);
2765:    if(eligibility==='unknown'){unknownEligibilityMemberships++;continue;}
2766:    if(eligibility!=='eligible')continue;
2767:    eligibleMembershipById.set(member.id,member);
2768:    const personId=member.user_id||member.id;
2769:    let person=people.get(personId);
2770:    if(!person){person={id:personId,name:member.display_name||member.username||'عضو بدون اسم',memberships:[],projects:new Set(),teams:new Set(),assignments:[],status:'unassigned'};people.set(personId,person);}
2771:    const project=businessProjects.find(item=>item.id===member.project_id);
2772:    person.memberships.push(member);
2773:    if(project)person.projects.add(project.name);
2774:   }
2775:   const activeTeamIds=new Set([...teamById.values()].filter(team=>team.status==='active').map(team=>team.id));
2776:   const counterTeamPeople=new Set(),activeCounterTeamMemberships=[];
2777:   for(const row of state.allTeamMembers||[]){
2778:    if(row.status!=='active'||!activeTeamIds.has(row.team_id))continue;
2779:    const member=eligibleMembershipById.get(row.member_id);
2780:    if(!member||member.project_id!==row.project_id)continue;
2781:    const person=people.get(member.user_id||member.id);
2782:    const team=teamById.get(row.team_id);
2783:    if(!person||!team||team.project_id!==row.project_id)continue;
2784:    person.teams.add(team.name+' ('+(team.code||'')+')');
2785:    counterTeamPeople.add(person.id);
2786:    activeCounterTeamMemberships.push(row);
2787:   }
2788:   for(const assignment of state.allAssignments||[]){
2789:    const member=eligibleMembershipById.get(assignment.member_id);
2790:    if(!member)continue;
2791:    const session=sessionsById.get(assignment.session_id);
2792:    const person=people.get(member.user_id||member.id);
2793:    if(!person)continue;
2794:    if(!session||session.project_id!==assignment.project_id||member.project_id!==assignment.project_id){
2795:     person.assignments.push({bucket:'integrity',assignment,session:null});
2796:     continue;
2797:    }
2798:    const bucket=overviewAssignmentBucket(assignment,session);
2799:    if(bucket==='done')continue;
2800:    person.assignments.push({bucket,assignment,session});
2801:   }
2802:   const priority=['running','paused','planned','review','integrity'];
2803:   for(const person of people.values()){
2804:    const buckets=new Set(person.assignments.map(row=>row.bucket));
2805:    person.status=priority.find(status=>buckets.has(status))||'unassigned';
2806:   }
2807:   const counts={eligible:people.size,running:0,planned:0,paused:0,review:0,integrity:0,unassigned:0};
2808:   for(const person of people.values())counts[person.status]++;
2809:   return {people,counts,unknownEligibilityMemberships,activeTeams:activeTeamIds.size,activeCounterTeamMemberships:activeCounterTeamMemberships.length,counterTeamPeople:counterTeamPeople.size,teamById,sessionsById,eligibleMembershipById,teamMembers:state.allTeamMembers||[],allAssignments:state.allAssignments||[],teamScopeProjectIds:state.teamScopeProjectIds||[],membershipRows,membershipPeople,membershipCounts,accountRows,accountCounts,accountByUserId};
2810:  }
```

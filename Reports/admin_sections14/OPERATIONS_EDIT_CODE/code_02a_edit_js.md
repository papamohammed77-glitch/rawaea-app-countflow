# JavaScript — state, Owner and project permissions

## Initial state
Source: `countflow-admin.html:1026-1026`

```javascript
 const state={user:null,platformOwner:false,projectRoleMode:null,projectAdminMemberships:[],projectModeAccess:new Map(),canManageRoles:false,allowedApplicationCodes:new Set(),roleClientId:null,clientId:null,clientRole:null,clients:[],clientDirectoryRows:[],clientDirectoryManagers:[],clientDirectoryPage:1,clientDirectoryPageSize:25,clientDirectoryTotal:0,clientsRequestToken:0,clientSummaryRequestToken:0,clientDirectoryRequestToken:0,projectsRequestToken:0,projectDataRequestToken:0,globalOperationsRequestToken:0,globalOperationsLoaded:false,accountDirectoryReady:false,clientSort:'created_at',clientSortAsc:false,clientSearchTimer:null,roles:[],permissions:[],roleMap:new Map(),rolePermissions:new Map(),catalogProducts:[],catalogPage:1,catalogTotal:0,catalogSort:'name',catalogSortAsc:true,catalogImageUrls:new Map(),catalogImageToken:0,catalogRequestToken:0,catalogEditorImageToken:0,catalogSearchTimer:null,globalImagePreviewObjectUrl:null,globalImageCleared:false,catalogClientId:null,catalogOptionProducts:[],catalogClientRows:[],catalogView:'global',canManageClientCatalog:false,overviewRows:[],overviewLoadedAt:null,overviewRequestToken:0,overviewError:null,overviewRealtimeStatus:'CONNECTING',platformKpis:{},teamRows:[],teamRosterRows:[],allTeams:[],allTeamMembers:[],teamRosterScopeReady:false,teamScopeProjectIds:[],teamSelectedId:null,project:null,projects:[],products:[],members:[],locations:[],sessions:[],allMembers:[],allAccounts:[],allSessions:[],operationBranches:new Map(),operationSites:new Map(),operationManageProjects:new Set(),assignmentCounts:{},operationTeamCounts:{},operationMemberKpisRequestToken:0,productImageUrls:new Map(),productImageToken:0,editingProductImageRef:null,productImageCleared:false,productImagePreviewObjectUrl:null,passwordResetMemberId:null,selectedSession:null,workflowSessionId:null,workflowData:null,operationImportRows:[],operationImportRowCount:0,operationImportFormat:'csv',clientCatalogImport:{file:null,count:0,headers:[],sample:[],mapping:{},busy:false,checksum:'',sourceFormat:'',stats:{processed:0,catalogInserted:0,catalogMatched:0,clientInserted:0,clientUpdated:0,duplicates:0,rejected:0,errors:[]}},productImportChecksum:'',productImportRows:[],productImportRowCount:0,productImportHeaders:[],productImportMapping:{},productImportMappingId:null,productImportSourceFormat:'csv',productImportFileName:'',productPage:1,productTotal:0,productQuery:'',productScrollTop:0,operationSort:'created_at',operationSortAsc:false,operationPage:1,globalChannel:null,globalRefreshTimer:null,globalPollTimer:null,busy:false};
```

## Owner detection and app visibility
Source: `countflow-admin.html:1117-1126`

```javascript
 async function isPlatformOwner(){
  const {data,error}=await db.rpc('count_is_platform_owner');
  if(error)throw error;
  return data===true;
 }
 function showApp(){
  $('loginView').classList.add('hidden');$('appView').classList.remove('hidden');
  $('identity').textContent=(state.user?.email||'حساب CountFlow')+(state.platformOwner?' · مالك المنصة':state.projectRoleMode?' · صلاحيات المشروع':' · مدير العميل');
  document.querySelectorAll('[data-owner-only]').forEach(el=>el.classList.toggle('hidden',!state.platformOwner));
  $('projectClient').closest('.field').classList.toggle('hidden',!state.platformOwner);
```

## Edit state initialization
Source: `countflow-admin.html:1168-1168`

```javascript
 Object.assign(state,{operationEditSession:null,operationEditCurrentTeams:new Set(),operationEditCurrentMembers:new Set(),operationEditCurrentManualMembers:new Set(),operationEditTeamSnapshot:new Set(),operationEditMemberSnapshot:new Set()});
```

## Project workflow permission mapping
Source: `countflow-admin.html:1192-1208`

```javascript
 function projectWorkflowFlags(projectId){
  if(state.platformOwner)return {operationRead:true,operationManage:true,teamRead:true,teamManage:true,locationRead:true,locationManage:true,controlRead:true,reconciliationRead:true,reconciliationApprove:true,alertsManage:true,deviceManage:true};
  return state.projectModeAccess?.get(projectId)||{};
 }
 function hasProjectPermission(projectId,permissionCode){
  if(state.platformOwner)return true;
  const flags=projectWorkflowFlags(projectId);
  const key=({
   'operation.read':'operationRead','operation.manage':'operationManage',
   'team.read':'teamRead','team.manage':'teamManage',
   'location.read':'locationRead','location.manage':'locationManage',
   'control.read':'controlRead','reconciliation.read':'reconciliationRead',
   'reconciliation.approve':'reconciliationApprove','alerts.manage':'alertsManage',
   'device.manage':'deviceManage'
  })[permissionCode];
  return Boolean(key&&flags[key]===true);
 }
```

## Counter/Supervisor eligibility and supervisor assignment permission
Source: `countflow-admin.html:1433-1458`

```javascript
 function memberCanCount(member){
  if(!member||member.status!=='active')return false;
  const full=(state.allMembers||[]).find(x=>x.id===member.id)||member;
  const permissions=new Set(full.application_permissions||[]);
  const role=state.roles.find(r=>r.id===member.role_id);
  if(permissions.has('app.supervisor.access')||role?.role_key==='supervisor')return false;
  if(permissions.has('app.counter.access'))return true;
  return Boolean(role&&role.is_active&&role.scope==='project'&&role.role_key!=='supervisor'
    &&state.rolePermissions.get(member.role_id)?.has('count.entry.create'));
 }
 function memberCanSupervise(member){
  if(!member||member.status!=='active')return false;
  const full=(state.allMembers||[]).find(x=>x.id===member.id)||member;
  const permissions=new Set(full.application_permissions||[]);
  return permissions.has('app.supervisor.access')
    &&permissions.has('team.manage')
    &&permissions.has('operation.read');
 }
 function canSetOperationSupervisor(projectId){
  if(state.platformOwner)return true;
  const actor=(state.allMembers||[]).find(x=>x.project_id===projectId&&x.user_id===state.user?.id&&x.status==='active');
  const permissions=new Set(actor?.application_permissions||[]);
  return Boolean(actor&&permissions.has('app.admin.access')&&!permissions.has('app.supervisor.access')
    &&state.memberManageProjects?.has(projectId)&&state.operationManageProjects?.has(projectId));
 }
 function teamStatusName(status){return ({active:'نشط',paused:'متوقف مؤقتاً',archived:'مؤرشف'})[status]||status||'—';}
```

## Workflow read permission
Source: `countflow-admin.html:2540-2548`

```javascript
 function canViewSessionWorkflow(projectId){
  return state.platformOwner||[
   'operation.read','operation.manage','team.read','team.manage','control.read',
   'reconciliation.read','reconciliation.approve','alerts.manage','device.manage'
  ].some(code=>hasProjectPermission(projectId,code));
 }
 function canManageSessionAction(projectId,action){
  if(state.platformOwner)return true;
  const code=({
```

## Bootstrap Owner/non-Owner paths
Source: `countflow-admin.html:6146-6161`

```javascript
 async function bootstrap(){
  const {data:{user},error}=await db.auth.getUser();if(error)throw error;state.user=user||null;if(!state.user){showLogin();return;}
  state.platformOwner=await isPlatformOwner();
  if(state.platformOwner){state.canManageRoles=true;state.clientId=null;state.clientRole='platform_owner';showApp();await loadClients();state.roleClientId=null;state.catalogClientId=state.clientId||state.clients[0]?.id||null;if($('catalogClientScope'))$('catalogClientScope').value=state.catalogClientId||'';await loadProjects();syncCatalogScopeControls();await loadRoleCatalog();await refreshClientCatalogPermission();await loadCatalog().catch(error=>fail('تعذر تحميل دليل الأصناف الموحد',error));return;}
  const {data:members,error:memberError}=await db.from('count_client_members').select('id,client_id,role_id,display_name,username,status,count_roles(role_key,scope)').eq('user_id',state.user.id).eq('status','active').limit(10);
  if(memberError)throw memberError;const membership=(members||[]).find(x=>x.count_roles?.scope==='client');
  if(!membership){const {data:projectMemberships,error:projectMembershipError}=await db.rpc('count_my_project_admin_memberships');if(projectMembershipError)throw projectMembershipError;if(!projectMemberships?.length){await db.auth.signOut({scope:'local'});state.user=null;showLogin('لا توجد عضوية نشطة تسمح بدخول النظام الأم.');return;}
   state.projectRoleMode='project';state.projectAdminMemberships=projectMemberships;state.projectModeAccess=new Map(projectMemberships.map(m=>[m.project_id,{operationRead:m.operation_read===true,operationManage:m.operation_manage===true,teamRead:m.team_read===true,teamManage:m.team_manage===true,locationRead:m.location_read===true,locationManage:m.location_manage===true,controlRead:m.control_read===true}]));
   state.clientId=projectMemberships[0].client_id||null;state.clientRole='project_member';state.catalogClientId=state.clientId;const appCodes=['app.supervisor.access','app.counter.access','app.monitoring.access'];const appChecks=await Promise.all(appCodes.map(code=>db.rpc('count_my_project_app_memberships',{p_permission_code:code})));
   state.allowedApplicationCodes=new Set(['app.admin.access']);appChecks.forEach((r,i)=>{if(!r.error&&(r.data||[]).length)state.allowedApplicationCodes.add(appCodes[i]);});
   showApp();await loadProjects();await loadRoleCatalog();applyProjectRoleNavigation();applyPermissionVisibility();return;}
  state.clientId=membership.client_id;state.clientRole=membership.count_roles?.role_key||'client_admin';state.catalogClientId=state.clientId;state.roleClientId=state.clientId;
  const {data:canRead,error:permError}=await db.rpc('count_has_client_permission',{p_client_id:state.clientId,p_permission_code:'client.read'});if(permError||canRead!==true){await db.auth.signOut({scope:'local'});state.user=null;showLogin('الدور الحالي لا يملك صلاحية الدخول إلى مساحة العميل.');return;}
  const {data:canManageRoles,error:roleManageError}=await db.rpc('count_has_client_permission',{p_client_id:state.clientId,p_permission_code:'role.manage'});if(roleManageError)throw roleManageError;state.canManageRoles=canManageRoles===true;
  showApp();await loadClients();await loadProjects();syncCatalogScopeControls();await loadRoleCatalog();await refreshClientCatalogPermission();await loadCatalog().catch(error=>fail('تعذر تحميل دليل الأصناف الموحد',error));
 }
```

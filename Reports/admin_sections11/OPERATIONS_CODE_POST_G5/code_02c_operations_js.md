# Project data projection used by Operations/Edit

**Source:** `countflow-admin.html` — lines 1346–1368.

```javascript
001346 |  async function loadProjectData(){
001347 |   const requestToken=++state.projectDataRequestToken;
001348 |   const userId=state.user?.id||null,pid=state.project?.id||null;
001349 |   const isCurrent=()=>requestToken===state.projectDataRequestToken&&state.user?.id===userId&&state.project?.id===pid;
001350 |   if(!pid){clearProjectViews();return false;}
001351 |   return withTableSkeletons([['memberTable',5,6],['locationTable',5,4],['sessionTable',5,6]],async()=>{
001352 |    const [members,locations,sessions]=await Promise.all([
001353 |     db.from('count_members').select('id,user_id,display_name,username,role,role_id,status,last_seen_at,created_at').eq('project_id',pid).order('created_at',{ascending:false}).order('id',{ascending:true}).limit(500),
001354 |     loadProjectLocations(pid),
001355 |     db.from('count_sessions').select('id,project_id,name,status,instructions,show_expected_quantity,capture_images,require_images,allow_unknown_products,supervisor_member_id,started_at,closed_at,created_at,updated_at,sync_barrier_version,queue_barrier_action,queue_barrier_run_id,queue_barrier_requested_at').eq('project_id',pid).order('created_at',{ascending:false}).order('id',{ascending:true}).limit(200)
001356 |    ]);
001357 |    if(!isCurrent())return false;
001358 |    for(const [label,res] of [['الأعضاء',members],['الجلسات',sessions]])if(res.error)throw new Error(label+': '+res.error.message);
001359 |    state.products=[];state.productTotal=0;state.members=members.data||[];state.locations=locations;state.sessions=sessions.data||[];
001360 |    state.productPage=1;state.productQuery=$('catalogSearch').value.trim();state.productScrollTop=0;
001361 |    renderProject();
001362 |    await Promise.all([loadProductsPage(1,state.productQuery),loadAudit(),loadProductImportHistory()]);
001363 |    if(!isCurrent())return false;
001364 |    if(state.workflowSessionId&&state.sessions.some(x=>x.id===state.workflowSessionId))await loadSessionWorkflow(state.workflowSessionId);
001365 |    return isCurrent();
001366 |   });
001367 |  }
001368 |  
```

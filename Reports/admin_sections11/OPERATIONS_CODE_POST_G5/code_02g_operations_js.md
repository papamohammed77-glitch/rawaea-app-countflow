# Operation details, team counts and member KPIs

**Source:** `countflow-admin.html` — lines 3475–3658.

```javascript
003475 |  async function selectOperation(sessionId){
003476 |   const s=state.allSessions.find(x=>x.id===sessionId)||state.sessions.find(x=>x.id===sessionId);if(!s)return notify('العملية غير موجودة',true);
003477 |   state.operationRecentRequestToken++;state.operationMemberKpisRequestToken++;state.operationEntryPage=0;closeOperationTeamKpiModal();state.selectedSession=s;state.project=state.projects.find(p=>p.id===s.project_id)||null;
003478 |   if(!state.project)return notify('تعذر تحديد ملف التكليف',true);
003479 |   $('projectPicker').value=state.project.id;
003480 |   try{await loadProjectData();}catch(e){fail('تعذر تحميل ملف التكليف',e);return;}
003481 |   activateTab('operations');$('operationDetailModal').classList.remove('hidden');$('operationDetailModal').setAttribute('aria-hidden','false');
003482 |   $('operationDetailTitle').textContent=s.name;
003483 |   const client=state.clients.find(c=>c.id===state.project.client_id)||{};
003484 |   const branch=state.operationBranches?.get(s.branch_location_id)||{};
003485 |   const site=state.operationSites?.get(s.site_location_id)||state.locations.find(x=>x.id===s.site_location_id)||{};
003486 |   const schedule=[s.planned_start_at?date(s.planned_start_at):null,s.planned_end_at?date(s.planned_end_at):null].filter(Boolean).join(' — ')||'موعد البداية غير محدد';
003487 |   $('operationDetailMeta').textContent=[client.name||state.project.name,statusName(s.status),schedule].filter(Boolean).join(' · ');
003488 |   $('operationDetailBranch').textContent=[branch.name||'فرع غير محدد',site.name||'كامل الفرع'].join(' · ');
003489 |   $('operationDetailSchedule').textContent=schedule;
003490 |   $('operationDetailTeam').textContent='جار تحميل بيانات الفريق…';
003491 |   const currentSupervisor=(state.allMembers||[]).find(member=>member.id===s.supervisor_member_id&&member.project_id===s.project_id);
003492 |   $('operationDetailSupervisor').textContent=currentSupervisor?(currentSupervisor.display_name||currentSupervisor.username||'مشرف'):'لا يوجد مشرف محدد';
003493 |   $('operationManagementDetails').open=false;
003494 |   const canManageTeam=Boolean(state.platformOwner||state.memberManageProjects?.has(s.project_id));
003495 |   const canManageOperation=Boolean(state.platformOwner||state.operationManageProjects?.has(s.project_id));
003496 |   $('operationTeamKpiOpen').hidden=!Boolean(state.platformOwner||state.memberManageProjects?.has(s.project_id)||state.operationManageProjects?.has(s.project_id));
003497 |   const editable=['planned','active','paused','review'].includes(s.status);
003498 |   const canOpenEdit=Boolean(state.platformOwner||(editable&&canSetOperationSupervisor(s.project_id)));
003499 |   $('operationEditAssignmentOpen').classList.toggle('hidden',!canOpenEdit);
003500 |   ['operationImportFile','operationPreviewImport','operationCommitImport'].forEach(id=>{const el=$(id);if(!el)return;el.disabled=!editable||!canManageOperation;el.classList.toggle('hidden',!canManageOperation);});
003501 |   $('operationPreviewImport')?.closest('.actions')?.classList.toggle('hidden',!canManageOperation);
003502 |   $('exportClientBalance').disabled=s.status!=='completed';
003503 |   $('exportClientBalance').title=s.status==='completed'?'متاح بعد اعتماد التسوية النهائية':'يتاح بعد إغلاق المهمة واعتماد التسوية';
003504 |   $('operationDetailClose').focus({preventScroll:true});
003505 |   await Promise.all([loadOperationTeam(),loadOperationMetrics(),loadOperationRecentEntries(),loadOperationImportHistory(),loadOperationExportHistory(),loadOperationReconciliation(),loadSessionWorkflow(s.id)]);
003506 |  }
003507 |  async function openOperationDetails(sessionId){
003508 |   await selectOperation(sessionId);
003509 |  }
003510 | 
003511 |  async function loadScopedOperationRows(table,columns,filterColumn,filterValue,orderColumn='id'){
003512 |   const pageSize=1000,maxRows=200000;let all=[],offset=0;
003513 |   while(offset<maxRows){
003514 |    let q=db.from(table).select(columns).eq(filterColumn,filterValue).order(orderColumn,{ascending:true}).range(offset,offset+pageSize-1);
003515 |    const {data,error}=await q;if(error)throw error;
003516 |    const page=data||[];all.push(...page);if(page.length<pageSize)return all;offset+=pageSize;
003517 |   }
003518 |   const {count,error}=await db.from(table).select('id',{count:'exact',head:true}).eq(filterColumn,filterValue);
003519 |   if(error)throw error;if((count||0)>maxRows)throw new Error('تعذر تحميل جميع بيانات العملية المطلوبة دفعة واحدة. ضيّق نطاق العرض ثم أعد المحاولة.');
003520 |   return all;
003521 |  }
003522 | 
003523 |  async function loadOperationTeam(){
003524 |   const s=state.selectedSession;if(!s)return;
003525 |   const [assignments,links,teamResult]=await Promise.all([
003526 |    loadScopedOperationRows('count_assignments','id,member_id,location_id,status,assigned_at','session_id',s.id,'assigned_at'),
003527 |    db.from('count_session_teams').select('id,team_id,status,created_at').eq('project_id',s.project_id).eq('session_id',s.id).order('created_at',{ascending:false}),
003528 |    db.from('count_team_overview').select('team_id,team_name,team_code,status,active_members,active_operations').eq('project_id',s.project_id).order('team_name')
003529 |   ]);
003530 |   if(links.error)throw links.error;if(teamResult.error)throw teamResult.error;
003531 |   const linkIds=(links.data||[]).filter(row=>row.status==='active').map(row=>row.id);
003532 |   const snapshotResult=linkIds.length
003533 |    ?await db.from('count_session_team_members').select('session_team_id,assignment_id,member_id,status').in('session_team_id',linkIds)
003534 |    :{data:[],error:null};
003535 |   if(snapshotResult.error)throw snapshotResult.error;
003536 |   const activeSnapshots=(snapshotResult.data||[]).filter(row=>['assigned','active','paused'].includes(row.status));
003537 |   const teamAssignmentIds=new Set(activeSnapshots.map(row=>row.assignment_id).filter(Boolean));
003538 |   const people=new Set(activeSnapshots.map(row=>row.member_id).filter(Boolean));
003539 |   (assignments||[]).filter(row=>!teamAssignmentIds.has(row.id)&&['assigned','active'].includes(row.status)).forEach(row=>people.add(row.member_id));
003540 |   const teams=teamResult.data?.length?teamResult.data:(state.allTeams||[]).filter(team=>team.project_id===s.project_id).map(team=>({team_id:team.id,team_name:team.name,team_code:team.code,status:team.status}));
003541 |   const activeLinks=(links.data||[]).filter(row=>row.status==='active');
003542 |   const teamNames=activeLinks.map(link=>teams.find(team=>team.team_id===link.team_id)?.team_name).filter(Boolean);
003543 |   const supervisor=(state.allMembers||[]).find(member=>member.id===s.supervisor_member_id&&member.project_id===s.project_id);
003544 |   $('operationTeamCount').textContent=people.size.toLocaleString('ar-EG');
003545 |   $('operationDetailTeam').textContent=teamNames.length?teamNames.join('، ')+' · '+teamNames.length.toLocaleString('ar-EG')+' فريق':'لا توجد فرق مسندة لهذه العملية.';
003546 |   $('operationDetailSupervisor').textContent=supervisor?(supervisor.display_name||supervisor.username||'مشرف')+(supervisor.username?' · '+supervisor.username:''):(s.supervisor_member_id?'المشرف الحالي غير متاح ضمن العضويات النشطة.':'لا يوجد مشرف محدد.');
003547 |  }
003548 |  async function loadOperationMetrics(){
003549 |   const s=state.selectedSession;if(!s)return;
003550 |   const [ec,pc,k]=await Promise.all([
003551 |    db.from('count_entries').select('id',{count:'exact',head:true}).eq('session_id',s.id),
003552 |    db.from('count_products').select('id',{count:'exact',head:true}).eq('project_id',s.project_id).eq('is_active',true),
003553 |    db.rpc('count_session_kpis',{p_session_id:s.id})
003554 |   ]);
003555 |   if(ec.error||pc.error||k.error)throw(ec.error||pc.error||k.error);
003556 |   $('operationEntryCount').textContent=ec.count||0;$('operationProductCount').textContent=pc.count||0;
003557 |   const kpi=Array.isArray(k.data)?(k.data[0]||{}):(k.data||{}),expected=Number(kpi.expected_positions||0),counted=Number(kpi.counted_positions||0),totalProducts=Number(kpi.total_products||pc.count||0),countedProducts=Number(kpi.counted_products||0);
003558 |   const coverage=totalProducts>0?Math.min(100,countedProducts/totalProducts*100):(expected>0?Math.min(100,counted/expected*100):null);
003559 |   $('operationCoverage').textContent=coverage==null?'—':coverage.toFixed(1)+'%';
003560 |   $('operationProgressLabel').textContent=totalProducts>0?countedProducts.toLocaleString('ar-EG')+' من '+totalProducts.toLocaleString('ar-EG')+' صنف':(expected>0?counted.toLocaleString('ar-EG')+' من '+expected.toLocaleString('ar-EG')+' موضع':'لا توجد قاعدة أصناف/أرصدة مرجعية بعد');
003561 |   $('operationProgressBar').style.width=(coverage==null?0:coverage)+'%';
003562 |   $('operationProgressCaption').textContent=coverage==null?'يظهر تقدم التغطية بعد تحميل الأصناف أو الأرصدة المرجعية.':(coverage.toFixed(1)+'% من أصناف المهمة لها نتائج عد مسجلة.');
003563 |  }
003564 |  async function openOperationTeamKpiModal(){
003565 |   const s=state.selectedSession;
003566 |   if(!s||!(state.platformOwner||state.memberManageProjects?.has(s.project_id)||state.operationManageProjects?.has(s.project_id)))return notify('لا تملك صلاحية عرض مؤشرات فريق هذه المهمة.',true);
003567 |   $('operationTeamKpiModal').classList.remove('hidden');
003568 |   await loadOperationMemberKpis();
003569 |  }
003570 |  function closeOperationTeamKpiModal(){
003571 |   if(!$('operationTeamKpiModal'))return;
003572 |   $('operationTeamKpiModal').classList.add('hidden');state.operationMemberKpisRequestToken++;
003573 |  }
003574 |  async function loadOperationMemberKpis(){
003575 |   const s=state.selectedSession;if(!s)return;
003576 |   const token=++state.operationMemberKpisRequestToken;
003577 |   $('operationTeamKpiTable').innerHTML='<div class="empty">جار تحميل مؤشرات أعضاء الفريق…</div>';
003578 |   const [members,kpi]=await Promise.all([
003579 |    db.rpc('count_operation_member_kpis',{p_session_id:s.id}),
003580 |    db.rpc('count_session_kpis',{p_session_id:s.id})
003581 |   ]);
003582 |   if(members.error||kpi.error)throw(members.error||kpi.error);
003583 |   if(token!==state.operationMemberKpisRequestToken||state.selectedSession?.id!==s.id)return;
003584 |   const rows=Array.isArray(members.data)?members.data:[],summary=Array.isArray(kpi.data)?(kpi.data[0]||{}):(kpi.data||{});
003585 |   const events=rows.reduce((sum,x)=>sum+Number(x.count_events||0),0);
003586 |   $('operationTeamKpiStats').innerHTML=[
003587 |    ['أعضاء لهم إسناد أو نشاط',rows.length],
003588 |    ['أحداث المسح',events.toLocaleString('ar-EG')],
003589 |    ['أصناف معدودة فريدة للمهمة',Number(summary.counted_products||0).toLocaleString('ar-EG')],
003590 |    ['أعضاء متصلون',Number(summary.online_members||0).toLocaleString('ar-EG')]
003591 |   ].map(([label,value])=>'<article class="stat"><small>'+label+'</small><strong>'+value+'</strong></article>').join('');
003592 |   $('operationTeamKpiTable').innerHTML=rows.length?'<table><thead><tr><th>عضو الفريق</th><th>الدور</th><th>حالة الإسناد</th><th>الأصناف الفريدة</th><th>عمليات المسح</th><th>المواقع</th><th>آخر نشاط</th></tr></thead><tbody>'+rows.map(x=>'<tr><td><b>'+esc(x.display_name)+'</b><span class="sub">'+esc(x.username||'')+'</span></td><td>'+esc(roleName(x.member_role))+'</td><td>'+statusPill(x.assignment_status)+'</td><td><strong>'+Number(x.counted_products||0).toLocaleString('ar-EG')+'</strong></td><td>'+Number(x.count_events||0).toLocaleString('ar-EG')+'</td><td>'+Number(x.counted_locations||0).toLocaleString('ar-EG')+'</td><td>'+date(x.last_counted_at)+'</td></tr>').join('')+'</tbody></table>':'<div class="empty">لم يُسند أعضاء إلى هذه المهمة أو لم يبدأ أي عضو تسجيل العد بعد.</div>';
003593 |  }
003594 |  function operationLocationContext(locationId,locationMap){
003595 |   const trail=[];let current=locationMap.get(locationId),guard=0;
003596 |   while(current&&guard++<12){trail.push(current);current=current.parent_id?locationMap.get(current.parent_id):null;}
003597 |   const department=trail.find(x=>x.location_type==='department');
003598 |   const shelf=trail.find(x=>['shelf','aisle','bin','rack','zone'].includes(x.location_type));
003599 |   return {department:department?.name||'—',shelf:shelf?.name||(trail[0]?.name||'—')};
003600 |  }
003601 |  async function loadOperationRecentEntries(){
003602 |   const s=state.selectedSession;if(!s)return;
003603 |   const token=++state.operationRecentRequestToken,columns='id,product_id,location_id,member_id,quantity,unit,scan_code,counted_at';
003604 |   const offset=state.operationEntryPage*state.operationEntryPageSize;
003605 |   $('operationRecentEntries').innerHTML='<div class="empty">جار تحميل أحدث عمليات المسح…</div>';
003606 |   $('operationEntryTable').innerHTML='<div class="empty">جار تحميل سجل الأصناف…</div>';
003607 |   const [recentResult,pageResult]=await Promise.all([
003608 |    db.from('count_entries').select(columns).eq('session_id',s.id).order('counted_at',{ascending:false}).limit(10),
003609 |    db.from('count_entries').select(columns,{count:'exact'}).eq('session_id',s.id).order('counted_at',{ascending:false}).range(offset,offset+state.operationEntryPageSize-1)
003610 |   ]);
003611 |   if(recentResult.error||pageResult.error)throw(recentResult.error||pageResult.error);
003612 |   if(token!==state.operationRecentRequestToken||state.selectedSession?.id!==s.id)return;
003613 |   const recentRows=recentResult.data||[],pageRows=pageResult.data||[],total=Number(pageResult.count||0);
003614 |   const pageCount=Math.max(1,Math.ceil(total/state.operationEntryPageSize));
003615 |   if(state.operationEntryPage>=pageCount&&state.operationEntryPage>0){state.operationEntryPage=pageCount-1;return loadOperationRecentEntries();}
003616 |   $('operationEntryPageLabel').textContent=total?('صفحة '+(state.operationEntryPage+1).toLocaleString('ar-EG')+' من '+pageCount.toLocaleString('ar-EG')+' · '+total.toLocaleString('ar-EG')+' سجل'):'لا توجد سجلات';
003617 |   $('operationEntriesPrev').disabled=state.operationEntryPage<=0;
003618 |   $('operationEntriesNext').disabled=state.operationEntryPage>=pageCount-1||total===0;
003619 |   const rows=[...new Map([...recentRows,...pageRows].map(x=>[x.id,x])).values()];
003620 |   if(!rows.length){
003621 |    $('operationRecentEntries').innerHTML='<div class="empty">لم تُسجل عمليات مسح لهذه المهمة بعد.</div>';
003622 |    $('operationEntryTable').innerHTML='<div class="empty">ستظهر الأصناف هنا بعد أول عملية عد.</div>';
003623 |    return;
003624 |   }
003625 |   const productIds=[...new Set(rows.map(x=>x.product_id).filter(Boolean))],memberIds=[...new Set(rows.map(x=>x.member_id).filter(Boolean))],locationIds=[...new Set(rows.map(x=>x.location_id).filter(Boolean))];
003626 |   const [products,members]=await Promise.all([
003627 |    productIds.length?db.from('count_products').select('id,name,sku,barcode').eq('project_id',s.project_id).in('id',productIds):Promise.resolve({data:[],error:null}),
003628 |    memberIds.length?db.from('count_members').select('id,display_name,username').eq('project_id',s.project_id).in('id',memberIds):Promise.resolve({data:[],error:null})
003629 |   ]);
003630 |   if(products.error||members.error)throw(products.error||members.error);
003631 |   const locationMap=new Map((state.locations||[]).map(x=>[x.id,x]));
003632 |   let pending=locationIds.filter(id=>!locationMap.has(id)),depth=0;
003633 |   while(pending.length&&depth++<12){
003634 |    const {data,error:locationError}=await db.from('count_locations').select('id,parent_id,location_type,name,code').eq('project_id',s.project_id).in('id',pending);
003635 |    if(locationError)throw locationError;
003636 |    const next=[];(data||[]).forEach(x=>{locationMap.set(x.id,x);if(x.parent_id&&!locationMap.has(x.parent_id))next.push(x.parent_id);});
003637 |    pending=[...new Set(next)];
003638 |   }
003639 |   const productMap=new Map((products.data||[]).map(x=>[x.id,x])),memberMap=new Map((members.data||[]).map(x=>[x.id,x]));
003640 |   if(token!==state.operationRecentRequestToken||state.selectedSession?.id!==s.id)return;
003641 |   const rowHtml=items=>items.map(x=>{
003642 |    const product=productMap.get(x.product_id)||{},member=memberMap.get(x.member_id)||{},loc=operationLocationContext(x.location_id,locationMap);
003643 |    return '<tr><td>'+esc(loc.department)+'</td><td>'+esc(loc.shelf)+'</td><td><b>'+esc(product.name||product.sku||'صنف غير معروف')+'</b></td><td>'+esc(x.scan_code||product.barcode||product.sku||'—')+'</td><td>'+esc(x.unit||'—')+'</td><td><strong>'+esc(x.quantity)+'</strong></td><td>'+esc(member.display_name||member.username||'—')+'</td><td>'+date(x.counted_at)+'</td></tr>';
003644 |   }).join('');
003645 |   const headers='<thead><tr><th>القسم</th><th>الرف / الموقع</th><th>الصنف</th><th>الباركود</th><th>الوحدة</th><th>الكمية</th><th>مسؤول الجرد</th><th>وقت المسح</th></tr></thead>';
003646 |   $('operationRecentEntries').innerHTML=recentRows.length?'<table>'+headers+'<tbody>'+rowHtml(recentRows)+'</tbody></table>':'<div class="empty">لم تُسجل عمليات مسح لهذه المهمة بعد.</div>';
003647 |   $('operationEntryTable').innerHTML=pageRows.length?'<table>'+headers+'<tbody>'+rowHtml(pageRows)+'</tbody></table>':'<div class="empty">لا توجد نتائج في هذه الصفحة.</div>';
003648 |  }
003649 |  async function loadOperationImportHistory(){
003650 |   const s=state.selectedSession;if(!s)return;
003651 |   const {data,error}=await db.from('count_import_batches').select('id,source_name,source_format,row_count,accepted_count,rejected_count,status,created_at,metadata').eq('session_id',s.id).order('created_at',{ascending:false}).limit(30);
003652 |   if(error){$('operationImportHistory').textContent='تعذر تحميل سجل الاستيراد. حاول تحديث الصفحة.';return;}
003653 |   $('operationImportHistory').innerHTML=(data||[]).length?'<table><thead><tr><th>الملف</th><th>الحالة</th><th>صفوف</th><th>مقبول</th><th>مرفوض</th><th>التاريخ</th><th>الإجراء</th></tr></thead><tbody>'+(data||[]).map(x=>{
003654 |    const canResume=x.status==='committing'&&x.metadata?.import_surface!=='countflow-admin';
003655 |    return '<tr><td>'+esc(x.source_name)+'</td><td>'+statusPill(x.status)+'</td><td>'+x.row_count+'</td><td>'+x.accepted_count+'</td><td>'+x.rejected_count+'</td><td>'+date(x.created_at)+'</td><td><div class="actions">'+(canResume?'<button type="button" class="primary" data-resume-operation-import="'+x.id+'">استكمال الاعتماد</button>':'')+'<button type="button" class="soft" data-operation-import-detail="'+x.id+'">تفاصيل النتائج</button></div></td></tr>';
003656 |   }).join('')+'</tbody></table>':'<div class="empty">لا توجد دفعات استيراد لهذه العملية.</div>';
003657 |   $('operationImportHistory').querySelectorAll('[data-operation-import-detail]').forEach(b=>b.onclick=()=>showProductImportDetails(b.dataset.operationImportDetail,'operationImportDetails'));
003658 |   $('operationImportHistory').querySelectorAll('[data-resume-operation-import]').forEach(b=>b.onclick=()=>resumeImportBatchFromHistory(b.dataset.resumeOperationImport,'operation',b));
```

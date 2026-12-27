# Admin follow-up source — operation settings and team access

**Source:** `countflow-admin.html`  
**Source blob:** `83a9ca3a3e88253860b12611e46d48d1ef5e1e90`  
**Commit:** `96b76de4c79621403896d7e18e1ed888d669bf85`  
**Purpose:** Verbatim excerpts of the repaired advanced-setting projection/hydration and the direct operation-team access path.  
**Rule:** The excerpts below are copied from the source unchanged; headings identify their source line ranges.

## 1. Edit form — team and supervisor controls
Source lines 854–879.

```html
    <section id="tab-operation-edit" class="section">
     <div class="headrow"><div><h2>تعديل العملية</h2><p id="operationEditMeta" class="hint">تعديل بيانات العملية وإسناد فرقها وأفرادها.</p></div><div class="actions"><button id="operationEditBack" type="button" class="soft">← العودة إلى العمليات</button><button id="operationEditDelete" type="button" class="danger">حذف العملية</button></div></div>
     <div class="panel"><p id="operationEditNotice" class="hint" role="status" aria-live="polite"></p><form id="operationEditForm">
       <div class="fields cf-operation-create-essential">
        <div class="field"><label for="operationEdittaskClient">العميل</label><select id="operationEdittaskClient" required></select></div>
        <div class="field"><label for="operationEditsessionName">اسم العملية</label><input id="operationEditsessionName" required maxlength="160" placeholder="مثال: جرد يناير 2027 - فرع المعادي"></div>
        <div class="field"><label for="operationEdittaskBranchLocation">الفرع</label><select id="operationEdittaskBranchLocation" required><option value="">اختر الفرع</option></select></div>
        <div class="field"><label for="operationEditsessionStart">تاريخ البداية</label><input id="operationEditsessionStart" type="date" required></div>
        <div class="field"><label for="operationEditsessionTeams">الفريق</label><select id="operationEditsessionTeams" class="cf-team-select" multiple size="3"></select><small class="hint">اختر فريقاً أو أكثر. لعرض أسماء العدادات وحالاتهم وتعديل الإسناد، افتح «إدارة الفريق» من سجل العمليات.</small></div>
        <div class="field"><label for="operationEditSupervisor">المشرف المسؤول عن العملية</label><select id="operationEditSupervisor"><option value="">لا يوجد مشرف محدد</option></select><small class="hint">اختر مشرفاً نشطاً من عضويات هذا المشروع؛ سيظهر له التكليف في تطبيق المشرف بعد حفظ التعديلات.</small></div>
       </div>
       <p id="operationEdittaskWorkspaceNotice" class="hint" role="status" aria-live="polite">اختر فرعاً مسجلاً للعميل قبل حفظ المهمة.</p>
              <details class="cf-operation-extra" id="operationEditoperationCreateAdvanced">
        <summary>خيارات متقدمة</summary>
        <div class="fields">
         <div class="field"><label for="operationEdittaskSiteLocation">الموقع داخل الفرع (اختياري)</label><select id="operationEdittaskSiteLocation" disabled><option value="">بدون تحديد — كامل الفرع</option></select><small class="hint" id="operationEdittaskSiteHint">اختر فرعاً قائماً أولاً لعرض المواقع التابعة له.</small></div>
         <div class="field"><label for="operationEditsessionOperationType">نوع الجرد</label><select id="operationEditsessionOperationType"><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي / مفاجئ</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق ومراجعة</option><option value="other">أخرى</option></select></div>
         <div class="field"><label for="operationEditsessionOperationCode">كود العملية</label><input id="operationEditsessionOperationCode" maxlength="40" pattern="[A-Za-z0-9_-]{2,40}"></div>
         <div class="field"><label for="operationEditsessionTimezone">المنطقة الزمنية</label><select id="operationEditsessionTimezone"><option value="Africa/Cairo">القاهرة</option><option value="Asia/Riyadh">الرياض</option><option value="Asia/Dubai">دبي</option><option value="UTC">UTC</option></select></div>
         <div class="field"><label for="operationEditsessionEnd">موعد النهاية (اختياري)</label><input id="operationEditsessionEnd" type="datetime-local"></div>
         <div class="field"><label for="operationEditsessionPriority">الأولوية</label><select id="operationEditsessionPriority"><option value="1">حرجة</option><option value="2">عالية</option><option value="3" selected>عادية</option><option value="4">منخفضة</option><option value="5">لاحقاً</option></select></div>
         <div class="field"><label for="operationEditsessionMode">طريقة العد</label><select id="operationEditsessionMode"><option value="barcode">باركود</option><option value="mixed" selected>مختلط</option><option value="manual">يدوي</option></select></div>
         <div class="field full"><label for="operationEditsessionInstructions">تعليمات العملية</label><input id="operationEditsessionInstructions" maxlength="2000" placeholder="تعليمات مختصرة لفريق التنفيذ"></div>
        </div>
        <div class="cf-grid-2"><label><input id="operationEditsessionShowExpected" type="checkbox"> إظهار الرصيد الدفتري للمصرح لهم</label><label><input id="operationEditsessionCaptureImages" type="checkbox" checked> السماح بالصور</label><label><input id="operationEditsessionRequireImages" type="checkbox"> إلزام الصور</label><label><input id="operationEditsessionAllowUnknown" type="checkbox" checked> السماح بصنف غير معروف</label></div>
       </details>
```

## 2. Project-level operation projection
Source lines 1262–1267.

```javascript
   const [members,locations,sessions]=await Promise.all([
    db.from('count_members').select('id,user_id,display_name,username,role,role_id,status,last_seen_at,created_at').eq('project_id',pid).order('created_at',{ascending:false}).order('id',{ascending:true}).limit(500),
    loadProjectLocations(pid),
    db.from('count_sessions').select('id,project_id,name,status,instructions,show_expected_quantity,capture_images,require_images,allow_unknown_products,supervisor_member_id,started_at,closed_at,created_at,updated_at,sync_barrier_version,queue_barrier_action,queue_barrier_run_id,queue_barrier_requested_at').eq('project_id',pid).order('created_at',{ascending:false}).order('id',{ascending:true}).limit(200)
   ]);
   if(!isCurrent())return false;
```

## 3. Global operation projection
Source lines 2794–2796.

```javascript
     (async()=>{if(!memberProjectIds.length)return [];const result=await db.rpc('count_project_member_directory_v2',{p_project_ids:memberProjectIds});if(result.error)throw result.error;return result.data||[];})(),
     loadGlobalRows('count_sessions','id,project_id,name,status,supervisor_member_id,operation_type,operation_code,branch_location_id,site_location_id,planned_start_at,planned_end_at,schedule_timezone,priority,counting_mode,instructions,show_expected_quantity,capture_images,require_images,allow_unknown_products,created_at,started_at,closed_at',ids,'created_at'),
     accountRequest,
```

## 4. Operations register — team detail, preview and edit actions
Source lines 3241–3260.

```javascript
  const cols=[['name','اسم العملية'],['client','العميل'],['status','الحالة'],['progress','التقدم'],['team','الفرق'],['date','التاريخ'],['teamDetails','إدارة الفريق'],['preview','👁'],['edit','✎']];
  const head='<thead><tr>'+cols.map(([k,label])=>'<th><button type="button" class="link" data-sort-operation="'+k+'">'+label+(state.operationSort===k?(state.operationSortAsc?' ↑':' ↓'):'')+'</button></th>').join('')+'</tr></thead>';
  const body=page.map(x=>{
   const p=state.projects.find(v=>v.id===x.project_id)||{};
   const client=state.clients.find(c=>c.id===p.client_id)||{};
   const progress=progressFor(x),teamCount=teamCountFor(x);
   const progressMarkup=progress
    ?'<div class="cf-operation-progress-cell"><strong>'+progress.pct.toFixed(1)+'%</strong><span class="track" role="progressbar" aria-label="تقدم '+esc(x.name)+'" aria-valuemin="0" aria-valuemax="100" aria-valuenow="'+progress.pct.toFixed(1)+'"><span style="width:'+progress.pct.toFixed(1)+'%"></span></span><small>'+progress.counted.toLocaleString('ar-EG')+' / '+progress.total.toLocaleString('ar-EG')+' صنف</small></div>'
    :'<span class="hint" title="بيانات التقدم غير متاحة ضمن النطاق الحالي">—</span>';
   return '<tr class="cf-operation-row"><td><b>'+esc(x.name||'عملية بدون اسم')+'</b></td><td>'+esc(client.name||p.name||'—')+'</td><td>'+statusPill(x.status)+'</td><td>'+progressMarkup+'</td><td>'+(teamCount===null?'—':teamCount.toLocaleString('ar-EG'))+'</td><td>'+date(x.planned_start_at||x.created_at)+'</td><td><button type="button" class="soft cf-operation-action" data-operation-team="'+esc(x.id)+'" aria-label="عرض تفاصيل العملية وإدارة الفريق" title="إدارة الفريق">فتح</button></td><td><button type="button" class="soft cf-operation-action" data-operation-preview="'+esc(x.id)+'" aria-label="معاينة سجل العد والفروقات" title="معاينة">👁</button></td><td><button type="button" class="soft cf-operation-action" data-operation-edit="'+esc(x.id)+'" aria-label="تعديل العملية" title="تعديل">✎</button></td></tr>';
  }).join('');
  const hasExplicitFilters=Boolean(q||status||typeFilter||from||to||state.operationOverviewSessionIds);
  const emptyMessage=!all.length
   ?(excludedQaOperations?'لا توجد مهام عملاء مسجلة ضمن مساحات البيانات الحالية. توجد '+excludedQaOperations.toLocaleString('ar-EG')+' مهمة QA مستبعدة من هذا السجل.':'لا توجد مهام مسجلة ضمن مساحات البيانات الحالية. يمكنك إنشاء أول مهمة من زر «مهمة جديدة».')
   :(hasExplicitFilters?'لا توجد مهام تطابق المرشحات الحالية. امسح المرشحات لعرض السجل الكامل.':'لا توجد مهام ضمن نطاق الصلاحيات الحالي.');
  $('operationsTable').innerHTML=rows.length?'<table>'+head+'<tbody>'+body+'</tbody></table>':'<div class="empty">'+emptyMessage+'</div>';
  $('operationsPager').innerHTML='<span class="hint">صفحة '+state.operationPage+' من '+totalPages+' · '+rows.length.toLocaleString('ar-EG')+' مهمة</span><button class="soft" type="button" id="operationPrev" '+(state.operationPage<=1?'disabled':'')+'>السابق</button><button class="soft" type="button" id="operationNext" '+(state.operationPage>=totalPages?'disabled':'')+'>التالي</button>';
     document.querySelectorAll('#operationsTable [data-operation-team]').forEach(button=>button.onclick=()=>openOperationTeamDetails(button.dataset.operationTeam).catch(error=>fail('تعذر فتح تفاصيل العملية وفريقها',error)));
     document.querySelectorAll('#operationsTable [data-operation-preview]').forEach(button=>button.onclick=()=>openOperationPreview(button.dataset.operationPreview).catch(error=>fail('تعذر فتح سجل العد والفروقات',error)));
   document.querySelectorAll('#operationsTable [data-operation-edit]').forEach(button=>button.onclick=()=>openOperationEdit(button.dataset.operationEdit).catch(error=>fail('تعذر فتح صفحة تعديل العملية',error)));
```

## 5. Operation detail and team panel expansion
Source lines 3384–3422.

```javascript

 async function selectOperation(sessionId){
  const s=state.allSessions.find(x=>x.id===sessionId)||state.sessions.find(x=>x.id===sessionId);if(!s)return notify('العملية غير موجودة',true);
  state.operationRecentRequestToken++;state.operationMemberKpisRequestToken++;state.operationEntryPage=0;closeOperationTeamKpiModal();state.selectedSession=s;state.project=state.projects.find(p=>p.id===s.project_id)||null;
  if(!state.project)return notify('تعذر تحديد ملف التكليف',true);
  $('projectPicker').value=state.project.id;
  try{await loadProjectData();}catch(e){fail('تعذر تحميل ملف التكليف',e);return;}
  activateTab('operations');$('operationDetailModal').classList.remove('hidden');$('operationDetailModal').setAttribute('aria-hidden','false');
  $('operationDetailTitle').textContent=s.name;
  const client=state.clients.find(c=>c.id===state.project.client_id)||{};
  const branch=state.operationBranches?.get(s.branch_location_id)||{};
  const site=state.operationSites?.get(s.site_location_id)||state.locations.find(x=>x.id===s.site_location_id)||{};
  const schedule=[s.planned_start_at?date(s.planned_start_at):null,s.planned_end_at?date(s.planned_end_at):null].filter(Boolean).join(' — ')||'موعد البداية غير محدد';
  $('operationDetailMeta').textContent=[client.name||state.project.name,statusName(s.status),schedule].filter(Boolean).join(' · ');
  $('operationDetailBranch').textContent=[branch.name||'فرع غير محدد',site.name||'كامل الفرع'].join(' · ');
  $('operationDetailSchedule').textContent=schedule;
  $('operationDetailTeam').textContent='جار تحميل بيانات الفريق…';
  $('operationManagementDetails').open=false;
  $('operationTeamKpiOpen').hidden=!Boolean(state.platformOwner||state.memberManageProjects?.has(s.project_id)||state.operationManageProjects?.has(s.project_id));
  $('operationSupervisorPanel').classList.toggle('hidden',!canSetOperationSupervisor(s.project_id));
  const editable=['planned','active','paused','review'].includes(s.status);
  const canManageTeam=Boolean(state.platformOwner||state.memberManageProjects?.has(s.project_id)),canManageOperation=Boolean(state.platformOwner||state.operationManageProjects?.has(s.project_id));
  ['operationAddMember','operationAssignMember','operationAddTeam','operationAssignTeam'].forEach(id=>{const el=$(id);if(!el)return;el.disabled=!editable||!canManageTeam;el.classList.toggle('hidden',!canManageTeam);});
  $('operationAddMember')?.closest('.field')?.classList.toggle('hidden',!canManageTeam);$('operationAddTeam')?.closest('.field')?.classList.toggle('hidden',!canManageTeam);
  ['operationImportFile','operationPreviewImport','operationCommitImport'].forEach(id=>{const el=$(id);if(!el)return;el.disabled=!editable||!canManageOperation;el.classList.toggle('hidden',!canManageOperation);});
  $('operationPreviewImport')?.closest('.actions')?.classList.toggle('hidden',!canManageOperation);
  $('exportClientBalance').disabled=s.status!=='completed';
  $('exportClientBalance').title=s.status==='completed'?'متاح بعد اعتماد التسوية النهائية':'يتاح بعد إغلاق المهمة واعتماد التسوية';
  $('operationDetailClose').focus({preventScroll:true});
  await Promise.all([loadOperationTeam(),loadOperationMetrics(),loadOperationRecentEntries(),loadOperationImportHistory(),loadOperationExportHistory(),loadOperationReconciliation(),loadSessionWorkflow(s.id)]);
 }
 async function openOperationTeamDetails(sessionId){
  await selectOperation(sessionId);
  const details=$('operationManagementDetails');
  if(!details)return;
  details.open=true;
  details.querySelector('summary')?.scrollIntoView({behavior:'smooth',block:'center'});
  $('operationAddTeam')?.focus({preventScroll:true});
 }
```

## 6. Edit hydration from the refreshed project snapshot
Source lines 4142–4192.

```javascript
 async function openOperationEdit(sessionId){
  if(!state.platformOwner)return notify('تعديل العمليات متاح لمالك المنصة فقط.',true);
  let session=(state.allSessions||[]).find(row=>row.id===sessionId)||(state.sessions||[]).find(row=>row.id===sessionId);
  if(!session)return notify('العملية غير موجودة في النطاق الحالي.',true);
  const project=(state.projects||[]).find(row=>row.id===session.project_id);
  if(!project)return notify('تعذر تحديد مساحة بيانات العملية.',true);
  state.project=project;if($('projectPicker'))$('projectPicker').value=project.id;
  try{
   await loadProjectData();await loadTeams(project.id);
   const refreshedSession=(state.sessions||[]).find(row=>row.id===session.id);
   if(!refreshedSession)throw new Error('OPERATION_REFRESH_NOT_FOUND');
   session={...session,...refreshedSession};
  }catch(error){fail('تعذر تحميل بيانات العملية والفريق',error);return;}
  const [links,assignments]=await Promise.all([
   db.from('count_session_teams').select('id,team_id,status').eq('project_id',project.id).eq('session_id',session.id),
   db.from('count_assignments').select('id,member_id,location_id,status').eq('session_id',session.id).is('location_id',null)
  ]);
  if(links.error)throw links.error;if(assignments.error)throw assignments.error;
  const teamLinks=(links.data||[]).filter(row=>row.status==='active');
  const linkIds=teamLinks.map(row=>row.id);
  const snapshots=linkIds.length?await db.from('count_session_team_members').select('assignment_id,member_id,assignment_origin,status').in('session_team_id',linkIds):{data:[],error:null};
  if(snapshots.error)throw snapshots.error;
  const teamAssignmentIds=new Set((snapshots.data||[]).filter(row=>row.assignment_origin==='team_created').map(row=>row.assignment_id).filter(Boolean));
  const currentTeams=new Set(teamLinks.map(row=>row.team_id));
  const currentMembers=new Set((assignments.data||[]).filter(row=>!teamAssignmentIds.has(row.id)&&['assigned','active'].includes(row.status)).map(row=>row.member_id));
  state.operationEditSession=session;
  state.operationEditCurrentTeams=new Set(currentTeams);
  state.operationEditCurrentManualMembers=new Set(currentMembers);
  state.operationEditCurrentMembers=new Set(currentMembers);
  state.operationEditTeamSnapshot=new Set(currentTeams);
  state.operationEditMemberSnapshot=new Set(currentMembers);
  const client=(state.clients||[]).find(row=>row.id===project.client_id);
  $('operationEdittaskClient').innerHTML='<option value="'+esc(project.client_id)+'">'+esc(client?.name||project.name)+' · '+esc(client?.code||project.code||'')+'</option>';
  $('operationEdittaskClient').value=project.client_id||'';
  $('operationEdittaskClient').disabled=true;
  operationEditSetField('operationEditsessionName',session.name||'');
  operationEditFillLocations(session.branch_location_id,session.site_location_id);
  operationEditSetField('operationEditsessionStart',operationEditFormatLocalDate(session.planned_start_at));
  operationEditSetField('operationEditsessionEnd',session.planned_end_at?operationEditFormatLocalDate(session.planned_end_at)+'T'+new Date(session.planned_end_at).toISOString().slice(11,16):'');
  operationEditSetField('operationEditsessionOperationType',session.operation_type||'full_inventory');
  operationEditSetField('operationEditsessionOperationCode',session.operation_code||'');
  operationEditSetField('operationEditsessionTimezone',session.schedule_timezone||'Africa/Cairo');
  operationEditSetField('operationEditsessionPriority',String(session.priority??3));
  operationEditSetField('operationEditsessionMode',session.counting_mode||'mixed');
  operationEditSetField('operationEditsessionInstructions',session.instructions||'');
  operationEditSetField('operationEditsessionShowExpected',session.show_expected_quantity===true);
  operationEditSetField('operationEditsessionCaptureImages',session.capture_images!==false);
  operationEditSetField('operationEditsessionRequireImages',session.require_images===true);
  operationEditSetField('operationEditsessionAllowUnknown',session.allow_unknown_products!==false);
  operationEditPopulateSelectableRows(project.id,currentTeams,currentMembers);
  const supervisorSelect=$('operationEditSupervisor');
```

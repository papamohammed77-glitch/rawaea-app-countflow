# Operation Edit hydration and smart assignment pickers

**Source:** `countflow-admin.html` — lines 4104–4280.

```javascript
004104 |  function operationEditSetField(id,value){
004105 |   const element=$(id);if(!element)return;
004106 |   if(element.type==='checkbox')element.checked=value===true;
004107 |   else element.value=value??'';
004108 |  }
004109 |  function operationEditFormatLocalDate(value){
004110 |   if(!value)return '';
004111 |   const dateValue=new Date(value);if(!Number.isFinite(dateValue.getTime()))return '';
004112 |   const shifted=new Date(dateValue.getTime()-dateValue.getTimezoneOffset()*60000);
004113 |   return shifted.toISOString().slice(0,10);
004114 |  }
004115 |  function operationEditFillLocations(branchId,siteId){
004116 |   const branches=(state.locations||[]).filter(row=>row.location_type==='branch');
004117 |   $('operationEdittaskBranchLocation').innerHTML='<option value="">اختر الفرع</option>'+branches.map(row=>'<option value="'+esc(row.id)+'">'+esc(row.name)+(row.code?' · '+esc(row.code):'')+'</option>').join('');
004118 |   $('operationEdittaskBranchLocation').value=branches.some(row=>row.id===branchId)?branchId:'';
004119 |   const branch=$('operationEdittaskBranchLocation').value;
004120 |   const sites=(state.locations||[]).filter(row=>row.parent_id===branch&&['site','store','warehouse'].includes(row.location_type));
004121 |   $('operationEdittaskSiteLocation').innerHTML='<option value="">كامل الفرع</option>'+sites.map(row=>'<option value="'+esc(row.id)+'">'+esc(row.name)+' · '+esc(locationTypeName(row.location_type))+(row.code?' · '+esc(row.code):'')+'</option>').join('');
004122 |   $('operationEdittaskSiteLocation').value=sites.some(row=>row.id===siteId)?siteId:'';
004123 |   $('operationEdittaskSiteHint').textContent=sites.length?'اختر الموقع الفرعي أو كامل الفرع.':'لا توجد مواقع فرعية معرفة لهذا الفرع.';
004124 |   $('operationEdittaskSiteLocation').disabled=!sites.length;
004125 |  }
004126 |  function operationEditRenderTeamRoster(projectId,teamLinks,snapshots){
004127 |   const teamIds=new Set((teamLinks||[]).map(link=>link.id));
004128 |   const teamById=new Map((state.teamRows||[]).filter(row=>row.project_id===projectId).map(row=>[row.team_id,row]));
004129 |   const memberById=new Map((state.members||[]).map(row=>[row.id,row]));
004130 |   const rows=(snapshots||[]).filter(row=>teamIds.has(row.session_team_id)&&['assigned','active','paused','done'].includes(row.status));
004131 |   $('operationEditTeamRoster').innerHTML=rows.length
004132 |    ?'<table><thead><tr><th>الفريق</th><th>العداد</th><th>الدور</th><th>الحالة</th><th>مصدر الإسناد</th></tr></thead><tbody>'+rows.map(row=>{
004133 |      const team=teamById.get((teamLinks.find(link=>link.id===row.session_team_id)||{}).team_id)||{};
004134 |      const member=memberById.get(row.member_id)||{};
004135 |      const label={assigned:'مسند',active:'يعمل',paused:'موقوف مؤقتاً',done:'مكتمل'}[row.status]||row.status;
004136 |      return '<tr><td>'+esc(team.team_name||'فريق')+'</td><td><b>'+esc(member.display_name||member.username||'عضو')+'</b><span class="sub">'+esc(member.username||'')+'</span></td><td>'+esc(roleName(member.role,member.role_id))+'</td><td>'+esc(label)+'</td><td>'+esc(row.assignment_origin==='team_created'?'أنشأه إسناد الفريق':'إسناد سابق مرتبط بالفريق')+'</td></tr>';
004137 |     }).join('')+'</tbody></table>'
004138 |    :'<div class="empty">لا يوجد أعضاء حاليون ضمن الفرق المرتبطة بهذه العملية.</div>';
004139 |  }
004140 |  function operationEditRenderSmartPicker(searchId,resultsId,selectedId,selectId,mode){
004141 |   const search=$(searchId),results=$(resultsId),selectedBox=$(selectedId),select=$(selectId);
004142 |   if(!search||!results||!selectedBox||!select)return;
004143 |   const query=(search.value||'').trim().toLocaleLowerCase('ar');
004144 |   const options=[...select.options].filter(option=>!option.disabled).sort((a,b)=>a.textContent.trim().localeCompare(b.textContent.trim(),'ar',{numeric:true,sensitivity:'base'}));
004145 |   const selected=options.filter(option=>option.selected);
004146 |   const visible=options.filter(option=>!query||option.textContent.toLocaleLowerCase('ar').includes(query));
004147 |   selectedBox.innerHTML=selected.length?selected.map(option=>'<button type="button" class="cf-assignment-chip" data-assignment-remove="'+esc(option.value)+'" aria-label="إزالة '+esc(option.textContent.trim())+'"><span>'+esc(option.textContent.trim())+'</span><span aria-hidden="true">×</span></button>').join():'<span class="hint">لا يوجد اختيار حالي.</span>';
004148 |   selectedBox.querySelectorAll('[data-assignment-remove]').forEach(button=>button.onclick=()=>{
004149 |    const option=[...select.options].find(row=>row.value===button.dataset.assignmentRemove);
004150 |    if(!option)return;
004151 |    if(mode==='single')select.value='';else option.selected=false;
004152 |    operationEditRenderSmartPicker(searchId,resultsId,selectedId,selectId,mode);
004153 |    if(mode==='single')select.dispatchEvent(new Event('change',{bubbles:true}));
004154 |   });
004155 |   if(!visible.length){results.innerHTML='<div class="cf-assignment-empty">لا توجد نتائج مطابقة للبحث.</div>';return;}
004156 |   const maxResults=40,shown=visible.slice(0,maxResults);
004157 |   const inputType=mode==='single'?'radio':'checkbox';
004158 |   const inputName=mode==='single'?'operationEditSupervisorChoice':resultsId+'Choice';
004159 |   results.innerHTML=shown.map(option=>{
004160 |    const checked=option.selected?' checked':'',disabled=option.disabled?' disabled':'';
004161 |    return '<label class="cf-assignment-option"><input type="'+inputType+'" name="'+inputName+'" value="'+esc(option.value)+'"'+checked+disabled+'><span class="cf-assignment-option-main"><strong>'+esc(option.textContent.trim())+'</strong></span></label>';
004162 |   }).join()+(visible.length>maxResults?'<div class="cf-assignment-empty">تظهر أول '+maxResults.toLocaleString('ar-EG')+' نتيجة من '+visible.length.toLocaleString('ar-EG')+'؛ أضف حروفاً للبحث لتضييق النتائج.</div>':'');
004163 |   results.querySelectorAll('input').forEach(input=>input.onchange=()=>{
004164 |    if(mode==='single')select.value=input.value;
004165 |    else{const option=[...select.options].find(row=>row.value===input.value);if(option)option.selected=input.checked;}
004166 |    operationEditRenderSmartPicker(searchId,resultsId,selectedId,selectId,mode);
004167 |    if(mode==='single')select.dispatchEvent(new Event('change',{bubbles:true}));
004168 |   });
004169 |  }
004170 |  function operationEditRenderAllSmartPickers(){
004171 |   operationEditRenderSmartPicker('operationEditSupervisorSearch','operationEditSupervisorResults','operationEditSupervisorSelected','operationEditSupervisor','single');
004172 |   operationEditRenderSmartPicker('operationEditTeamsSearch','operationEditTeamsResults','operationEditTeamsSelected','operationEditsessionTeams','multiple');
004173 |   operationEditRenderSmartPicker('operationEditCountersSearch','operationEditCountersResults','operationEditCountersSelected','operationEditsessionTeam','multiple');
004174 |  }
004175 |  function operationEditPopulateSelectableRows(projectId,selectedTeams,selectedMembers){
004176 |   const teams=(state.teamRows||[]).filter(row=>row.project_id===projectId);
004177 |   const availableTeams=teams.filter(row=>row.status==='active'||selectedTeams.has(row.team_id));
004178 |   $('operationEditsessionTeams').innerHTML=availableTeams.length?availableTeams.map(row=>'<option value="'+esc(row.team_id)+'" '+(selectedTeams.has(row.team_id)?'selected':'')+'>'+esc(row.team_name)+' · '+esc(row.team_code||'')+' · '+Number(row.active_members||0)+' عضو'+(row.status==='active'?'':' · تاريخي')+'</option>').join():'<option value="" disabled>لا توجد فرق متاحة</option>';
004179 |   const members=(state.members||[]).filter(member=>memberCanCount(member));
004180 |   const memberMap=new Map(members.map(member=>[member.id,member]));
004181 |   for(const id of selectedMembers){
004182 |    if(!memberMap.has(id)){
004183 |     const historical=(state.allMembers||[]).find(member=>member.id===id)||{id,display_name:'عضو تاريخي',username:''};
004184 |     memberMap.set(id,historical);
004185 |    }
004186 |   }
004187 |   const rows=[...memberMap.values()];
004188 |   $('operationEditsessionTeam').innerHTML=rows.length?rows.map(member=>'<option value="'+esc(member.id)+'" '+(selectedMembers.has(member.id)?'selected':'')+'>'+esc(member.display_name||'عضو')+' · '+esc(member.username||'')+'</option>').join():'<option value="" disabled>لا يوجد أفراد مؤهلون</option>';
004189 |   const canManage=Boolean(state.platformOwner||state.memberManageProjects?.has(projectId));
004190 |   $('operationEditsessionTeams').disabled=!canManage;
004191 |   $('operationEditsessionTeam').disabled=!canManage;
004192 |   operationEditRenderAllSmartPickers();
004193 |  }
004194 |  async function openOperationEdit(sessionId){
004195 |   let session=(state.allSessions||[]).find(row=>row.id===sessionId)||(state.sessions||[]).find(row=>row.id===sessionId);
004196 |   if(!session)return notify('العملية غير موجودة في النطاق الحالي.',true);
004197 |   const project=(state.projects||[]).find(row=>row.id===session.project_id);
004198 |   if(!project)return notify('تعذر تحديد مساحة بيانات العملية.',true);
004199 |   const assignmentOnly=!state.platformOwner;
004200 |   if(assignmentOnly&&!canSetOperationSupervisor(project.id))return notify('لا تملك صلاحية إدارة إسناد هذه العملية.',true);
004201 |   if(!['planned','active','paused','review'].includes(session.status)&&assignmentOnly)return notify('هذه العملية مغلقة ولا تقبل تعديل الإسناد.',true);
004202 |   state.project=project;if($('projectPicker'))$('projectPicker').value=project.id;
004203 |   try{
004204 |    await loadProjectData();await loadTeams(project.id);
004205 |    const refreshedSession=(state.sessions||[]).find(row=>row.id===session.id);
004206 |    if(!refreshedSession)throw new Error('OPERATION_REFRESH_NOT_FOUND');
004207 |    session={...session,...refreshedSession};
004208 |   }catch(error){fail('تعذر تحميل بيانات العملية والفريق',error);return;}
004209 |   const [links,assignments]=await Promise.all([
004210 |    db.from('count_session_teams').select('id,team_id,status').eq('project_id',project.id).eq('session_id',session.id),
004211 |    db.from('count_assignments').select('id,member_id,location_id,status').eq('session_id',session.id).is('location_id',null)
004212 |   ]);
004213 |   if(links.error)throw links.error;if(assignments.error)throw assignments.error;
004214 |   const teamLinks=(links.data||[]).filter(row=>row.status==='active');
004215 |   const linkIds=teamLinks.map(row=>row.id);
004216 |   const snapshots=linkIds.length?await db.from('count_session_team_members').select('session_team_id,assignment_id,member_id,assignment_origin,status').in('session_team_id',linkIds):{data:[],error:null};
004217 |   if(snapshots.error)throw snapshots.error;
004218 |   const teamAssignmentIds=new Set((snapshots.data||[]).filter(row=>['assigned','active','paused'].includes(row.status)).map(row=>row.assignment_id).filter(Boolean));
004219 |   const currentTeams=new Set(teamLinks.map(row=>row.team_id));
004220 |   const currentMembers=new Set((assignments.data||[]).filter(row=>!teamAssignmentIds.has(row.id)&&['assigned','active'].includes(row.status)).map(row=>row.member_id));
004221 |   state.operationEditSession=session;
004222 |   state.operationEditCurrentTeams=new Set(currentTeams);
004223 |   state.operationEditCurrentManualMembers=new Set(currentMembers);
004224 |   state.operationEditCurrentMembers=new Set(currentMembers);
004225 |   state.operationEditTeamSnapshot=new Set(currentTeams);
004226 |   state.operationEditMemberSnapshot=new Set(currentMembers);
004227 |   const client=(state.clients||[]).find(row=>row.id===project.client_id);
004228 |   $('operationEdittaskClient').innerHTML='<option value="'+esc(project.client_id)+'">'+esc(client?.name||project.name)+' · '+esc(client?.code||project.code||'')+'</option>';
004229 |   $('operationEdittaskClient').value=project.client_id||'';
004230 |   $('operationEdittaskClient').disabled=true;
004231 |   operationEditSetField('operationEditsessionName',session.name||'');
004232 |   operationEditFillLocations(session.branch_location_id,session.site_location_id);
004233 |   operationEditSetField('operationEditsessionStart',operationEditFormatLocalDate(session.planned_start_at));
004234 |   operationEditSetField('operationEditsessionEnd',session.planned_end_at?operationEditFormatLocalDate(session.planned_end_at)+'T'+new Date(session.planned_end_at).toISOString().slice(11,16):'');
004235 |   operationEditSetField('operationEditsessionOperationType',session.operation_type||'full_inventory');
004236 |   operationEditSetField('operationEditsessionOperationCode',session.operation_code||'');
004237 |   operationEditSetField('operationEditsessionTimezone',session.schedule_timezone||'Africa/Cairo');
004238 |   operationEditSetField('operationEditsessionPriority',String(session.priority??3));
004239 |   operationEditSetField('operationEditsessionMode',session.counting_mode||'mixed');
004240 |   operationEditSetField('operationEditsessionInstructions',session.instructions||'');
004241 |   operationEditSetField('operationEditsessionShowExpected',session.show_expected_quantity===true);
004242 |   operationEditSetField('operationEditsessionCaptureImages',session.capture_images!==false);
004243 |   operationEditSetField('operationEditsessionRequireImages',session.require_images===true);
004244 |   operationEditSetField('operationEditsessionAllowUnknown',session.allow_unknown_products!==false);
004245 |   operationEditPopulateSelectableRows(project.id,currentTeams,currentMembers);
004246 |   operationEditRenderTeamRoster(project.id,teamLinks,snapshots.data||[]);
004247 |   const supervisorSelect=$('operationEditSupervisor');
004248 |   const supervisorCandidates=(state.allMembers||[]).filter(member=>member.project_id===project.id&&memberCanSupervise(member));
004249 |   const hasCurrentSupervisor=supervisorCandidates.some(member=>member.id===session.supervisor_member_id);
004250 |   const unavailableCurrentSupervisor=session.supervisor_member_id&&!hasCurrentSupervisor
004251 |    ?'<option value="'+esc(session.supervisor_member_id)+'" disabled>المشرف الحالي غير متاح أو لم تعد عضويته مؤهلة</option>':'';
004252 |   supervisorSelect.innerHTML='<option value="">لا يوجد مشرف محدد</option>'+unavailableCurrentSupervisor+supervisorCandidates.map(member=>'<option value="'+esc(member.id)+'">'+esc(member.display_name||member.username||'مشرف')+' · '+esc(member.username||'')+'</option>').join('');
004253 |   supervisorSelect.value=session.supervisor_member_id||'';
004254 |   const canEditAssignments=['planned','active','paused','review'].includes(session.status);
004255 |   supervisorSelect.disabled=!canSetOperationSupervisor(project.id)||!canEditAssignments;
004256 |   const updateSupervisorEditStatus=()=>{
004257 |    const selectedId=supervisorSelect.value||null;
004258 |    const selectedMember=(state.allMembers||[]).find(member=>member.id===selectedId);
004259 |    $('operationEditSupervisorStatus').textContent=selectedId
004260 |     ?'سيتم إسناد العملية إلى: '+(selectedMember?.display_name||selectedMember?.username||'المشرف المحدد')+' عند حفظ التعديلات.'
004261 |     :(session.supervisor_member_id?'سيتم إلغاء تكليف المشرف الحالي عند حفظ التعديلات.':'لا يوجد مشرف محدد لهذه العملية.');
004262 |    $('operationEditClearSupervisor').disabled=!canSetOperationSupervisor(project.id)||!canEditAssignments||!selectedId;
004263 |   };
004264 |   supervisorSelect.onchange=updateSupervisorEditStatus;
004265 |   $('operationEditClearSupervisor').onclick=()=>{supervisorSelect.value='';updateSupervisorEditStatus();};
004266 |   updateSupervisorEditStatus();
004267 |   operationEditRenderAllSmartPickers();
004268 |   const canManageTeam=Boolean(state.platformOwner||state.memberManageProjects?.has(project.id));
004269 |   $('operationEditsessionTeams').disabled=!canManageTeam||!canEditAssignments;
004270 |   $('operationEditsessionTeam').disabled=!canManageTeam||!canEditAssignments;
004271 |   const canEditSettings=session.status==='planned';
004272 |   $('operationEditMeta').textContent=(session.name||'عملية')+' · '+operationPreviewStatusLabel(session.status)+' · '+(canEditSettings?'كل الحقول المتاحة قابلة للتحرير':'بدأ العد؛ الحقول البنيوية والإعدادات مقفلة للحفاظ على سجل العد');
004273 |   $('operationEditNotice').textContent=canEditSettings
004274 |    ?'العميل ومساحة بياناته ثابتان. يمكن تحديث بيانات العملية وإسناد الفرق والأفراد.'
004275 |    :'بدأت هذه العملية بالفعل. الحقول البنيوية والإعدادات مقفلة، لكن يمكنك إدارة المشرف وفريق العدادات ما دامت العملية قابلة للإسناد.';
004276 |   const statusText=operationPreviewStatusLabel(session.status);
004277 |   $('operationEditTitle').textContent=assignmentOnly?'إدارة إسناد العملية':'تعديل العملية';
004278 |   $('operationEditStatus').textContent=statusText;
004279 |   $('operationEditBasicSection').classList.toggle('hidden',assignmentOnly);
004280 |   ['operationEdittaskClient','operationEditsessionName','operationEdittaskBranchLocation','operationEditsessionStart'].forEach(id=>{const el=$(id);if(el)el.required=!assignmentOnly;});
```

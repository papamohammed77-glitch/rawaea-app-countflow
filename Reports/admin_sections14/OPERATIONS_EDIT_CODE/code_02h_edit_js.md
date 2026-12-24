# JavaScript — Edit mode, field locks and assignment handlers

## Field hydration, permission predicates and operationEditSetMode
Source: `countflow-admin.html:3980-4002`

```javascript
 function operationEditSetField(id,value){
  const element=$(id);if(!element)return;
  if(element.type==='checkbox')element.checked=value===true;
  else element.value=value??'';
 }
 function operationEditCanAssignTeam(projectId){return Boolean(state.platformOwner||(state.memberManageProjects?.has(projectId)&&state.operationManageProjects?.has(projectId)));}
function operationEditCanManageCounterRows(){const session=state.operationEditSession;return Boolean(session&&state.operationEditMode&&['planned','active','paused','review'].includes(session.status)&&operationEditCanAssignTeam(session.project_id));}
function operationEditSetMode(editing){
 const session=state.operationEditSession;if(!session)return;
 const owner=Boolean(state.platformOwner),planned=session.status==='planned',assignable=['planned','active','paused','review'].includes(session.status);
 const canEditSupervisor=owner||canSetOperationSupervisor(session.project_id),canEditTeams=operationEditCanAssignTeam(session.project_id);
 state.operationEditMode=Boolean(editing&&assignable&&(owner||canEditSupervisor||(state.operationEditAssignedSupervisor&&canEditTeams)));const active=state.operationEditMode;
 ['operationEditsessionName','operationEditsessionInstructions'].forEach(id=>{if($(id))$(id).disabled=!active||!owner;});
 ['operationEdittaskBranchLocation','operationEditsessionStart','operationEditsessionEnd','operationEdittaskSiteLocation','operationEditsessionOperationType','operationEditsessionOperationCode','operationEditsessionTimezone','operationEditsessionPriority','operationEditsessionMode','operationEditsessionShowExpected','operationEditsessionCaptureImages','operationEditsessionRequireImages','operationEditsessionAllowUnknown'].forEach(id=>{if($(id))$(id).disabled=!active||!owner||!planned;});
 $('operationEditSupervisorSearch').disabled=!active||!canEditSupervisor||!assignable;$('operationEditClearSupervisor').disabled=!active||!canEditSupervisor||!assignable||!$('operationEditSupervisor').value;
 $('operationEditTeamsSearch').disabled=!active||!canEditTeams||!assignable;$('operationEditsessionTeams').disabled=!active||!canEditTeams||!assignable;
 $('operationEditMode').classList.toggle('hidden',active||!(owner||canEditSupervisor||(state.operationEditAssignedSupervisor&&canEditTeams)));$('operationEditSave').classList.toggle('hidden',!active);$('operationEditCancelMode').classList.toggle('hidden',!active);
 $('operationEditAddCounter').disabled=!operationEditCanManageCounterRows()||!canEditTeams;$('operationEditAddCounter').title=!canEditTeams?'إضافة عداد تتطلب صلاحيات إدارة الفريق والعملية في المشروع.':'';
 $('operationEditUnifiedCounterSearch').disabled=!active||!canEditTeams;$('operationEditSwitchSearch').disabled=!operationEditCanManageCounterRows();
 $('operationEditDangerZone').classList.toggle('hidden',!owner||session.status!=='planned');$('operationEditoperationCreateAdvanced').classList.toggle('hidden',!owner||!planned);
 $('operationEditForm').querySelector('.cf-operation-edit-actions')?.classList.add('hidden');if(!active){$('operationEditAddCounterPanel').classList.add('hidden');$('operationEditSwitchPanel').classList.add('hidden');}
 operationEditRenderUnifiedCounters(state.operationUnifiedCounterRows||[]);
}
```

## Branch/site selector
Source: `countflow-admin.html:4009-4018`

```javascript
 function operationEditFillLocations(branchId,siteId){
  const branches=(state.locations||[]).filter(row=>row.location_type==='branch');
  $('operationEdittaskBranchLocation').innerHTML='<option value="">اختر الفرع</option>'+branches.map(row=>'<option value="'+esc(row.id)+'">'+esc(row.name)+(row.code?' · '+esc(row.code):'')+'</option>').join('');
  $('operationEdittaskBranchLocation').value=branches.some(row=>row.id===branchId)?branchId:'';
  const branch=$('operationEdittaskBranchLocation').value;
  const sites=(state.locations||[]).filter(row=>row.parent_id===branch&&['site','store','warehouse'].includes(row.location_type));
  $('operationEdittaskSiteLocation').innerHTML='<option value="">كامل الفرع</option>'+sites.map(row=>'<option value="'+esc(row.id)+'">'+esc(row.name)+' · '+esc(locationTypeName(row.location_type))+(row.code?' · '+esc(row.code):'')+'</option>').join('');
  $('operationEdittaskSiteLocation').value=sites.some(row=>row.id===siteId)?siteId:'';
  $('operationEdittaskSiteHint').textContent=sites.length?'اختر الموقع الفرعي أو كامل الفرع.':'لا توجد مواقع فرعية معرفة لهذا الفرع.';
  $('operationEdittaskSiteLocation').disabled=!sites.length;
```

## Unified counters, candidates, Add/Remove/Replace and team pickers
Source: `countflow-admin.html:4020-4111`

```javascript
 function operationEditRenderUnifiedCounters(rows=[]){
 const host=$('operationEditTeamRoster');if(!host)return;
 const list=Array.isArray(rows)?rows:[];state.operationUnifiedCounterRows=list;$('operationEditUnifiedCounterCount').textContent=list.length.toLocaleString('ar-EG');
 const canChange=operationEditCanManageCounterRows();
 if(!list.length){host.innerHTML='<div class="empty">لا يوجد عدادون مسندون حالياً. أضف عداداً أو اربط فريقاً.</div>';return;}
 host.innerHTML='<table><thead><tr><th>العداد</th><th>مصدر الإسناد</th><th>الحالة</th><th>الإجراءات</th></tr></thead><tbody>'+list.map(row=>'<tr><td><b>'+esc(row.display_name||row.username||'عضو')+'</b><span class="sub">'+esc(row.username||'')+'</span></td><td><span class="pill">'+esc(row.source_label||'مباشر')+'</span></td><td>'+esc(row.status_label||'مسند')+'</td><td><div class="actions"><button type="button" class="soft" data-unified-switch="'+esc(row.member_id)+'" '+(!canChange?'disabled':'')+'>🔄 تبديل</button><button type="button" class="danger" data-unified-remove="'+esc(row.member_id)+'" '+(!canChange?'disabled':'')+'>× إزالة</button></div></td></tr>').join('')+'</tbody></table>';
 host.querySelectorAll('[data-unified-remove]').forEach(button=>button.onclick=()=>operationEditRemoveCounter(button.dataset.unifiedRemove).catch(error=>fail('تعذر إزالة إسناد العداد',error)));
 host.querySelectorAll('[data-unified-switch]').forEach(button=>button.onclick=()=>operationEditOpenSwitch(button.dataset.unifiedSwitch));
}
function operationEditEligibleCounterCandidates(excludeMemberId=null){
 const current=new Set((state.operationUnifiedCounterRows||[]).map(row=>row.member_id));
 return (state.members||[]).filter(member=>memberCanCount(member)&&member.id!==excludeMemberId&&!current.has(member.id));
}
function operationEditRenderCounterCandidates(targetId,inputId,kind,excludeMemberId=null){
 const host=$(targetId),query=String($(inputId)?.value||'').trim().toLocaleLowerCase('ar');if(!host)return;
 const rows=operationEditEligibleCounterCandidates(excludeMemberId).filter(member=>!query||[member.display_name,member.username,member.email].some(value=>String(value||'').toLocaleLowerCase('ar').includes(query))).slice(0,50);
 host.innerHTML=rows.length?rows.map(member=>'<button type="button" class="cf-assignment-option" data-'+kind+'="'+esc(member.id)+'"><span class="cf-assignment-option-main"><strong>'+esc(member.display_name||member.username||'عداد')+'</strong><small>'+esc(member.username||'')+'</small></span></button>').join(''):'<div class="cf-assignment-empty">لا توجد عضويات مشروع مؤهلة تطابق البحث.</div>';
 host.querySelectorAll('[data-'+kind+']').forEach(button=>button.onclick=()=>{const memberId=button.getAttribute('data-'+kind);if(kind==='unified-add')operationEditAddCounter(memberId).catch(error=>fail('تعذر إضافة العداد',error));else operationEditReplaceCounter(excludeMemberId,memberId).catch(error=>fail('تعذر تبديل العداد',error));});
}
function operationEditOpenAddCounter(){
 const session=state.operationEditSession;if(!operationEditCanManageCounterRows())return notify('افتح وضع التعديل أولاً.',true);
 if(!operationEditCanAssignTeam(session.project_id))return notify('إضافة عداد تتطلب صلاحيات إدارة الفريق والعملية في المشروع.',true);
 $('operationEditSwitchPanel').classList.add('hidden');$('operationEditAddCounterPanel').classList.remove('hidden');$('operationEditUnifiedCounterSearch').value='';
 operationEditRenderCounterCandidates('operationEditUnifiedCounterResults','operationEditUnifiedCounterSearch','unified-add');$('operationEditUnifiedCounterSearch').focus();
}
function operationEditOpenSwitch(memberId){
 const row=(state.operationUnifiedCounterRows||[]).find(item=>item.member_id===memberId);if(!row||!operationEditCanManageCounterRows())return notify('العداد غير موجود في قائمة العملية أو لا تملك صلاحية التبديل.',true);
 state.operationEditSwitchMemberId=memberId;$('operationEditAddCounterPanel').classList.add('hidden');$('operationEditSwitchPanel').classList.remove('hidden');
 $('operationEditSwitchCurrent').textContent='العداد الحالي: '+(row.display_name||row.username||'عداد')+' · '+(row.source_label||'مباشر');$('operationEditSwitchSearch').value='';
 operationEditRenderCounterCandidates('operationEditSwitchResults','operationEditSwitchSearch','unified-switch',memberId);$('operationEditSwitchSearch').focus();
}
async function operationEditAddCounter(memberId){
 const session=state.operationEditSession;if(!session||!operationEditCanManageCounterRows())throw new Error('OPERATION_EDIT_MODE_REQUIRED');
 if(!operationEditCanAssignTeam(session.project_id))throw new Error('TEAM_AND_OPERATION_MANAGE_PERMISSION_REQUIRED');
 if(!operationEditEligibleCounterCandidates().some(member=>member.id===memberId))throw new Error('SESSION_MEMBER_NOT_COUNT_CAPABLE');
 const {error}=await db.rpc('count_assign_member_to_session',{p_session_id:session.id,p_member_id:memberId});if(error)throw error;
 notify('تم إسناد العداد إلى العملية.');$('operationEditAddCounterPanel').classList.add('hidden');await loadOperationTeam();
}
async function operationEditRemoveCounter(memberId){
 const session=state.operationEditSession;if(!session||!operationEditCanManageCounterRows())throw new Error('OPERATION_EDIT_MODE_REQUIRED');
 const row=(state.operationUnifiedCounterRows||[]).find(item=>item.member_id===memberId);if(!row)throw new Error('SESSION_MEMBER_ASSIGNMENT_NOT_FOUND');
 if(!await confirmAction('سيتم إيقاف إسناد '+(row.display_name||row.username||'العداد')+' من هذه العملية مع الاحتفاظ بسجل العد. متابعة؟',{title:'إزالة العداد من العملية',confirmText:'إزالة الإسناد'}))return;
 const {error}=await db.rpc('count_rotate_session_member',{p_session_id:session.id,p_member_id:memberId,p_location_id:row.location_id||null,p_action:'pause',p_replacement_member_id:null});if(error)throw error;
 notify('تم إيقاف إسناد العداد مع الاحتفاظ بالسجل.');await loadOperationTeam();
}
async function operationEditReplaceCounter(outgoingMemberId,incomingMemberId){
 const session=state.operationEditSession;if(!session||!operationEditCanManageCounterRows())throw new Error('OPERATION_EDIT_MODE_REQUIRED');
 const row=(state.operationUnifiedCounterRows||[]).find(item=>item.member_id===outgoingMemberId);if(!row)throw new Error('OUTGOING_ASSIGNMENT_NOT_FOUND');
 const member=operationEditEligibleCounterCandidates(outgoingMemberId).find(item=>item.id===incomingMemberId);if(!member)throw new Error('REPLACEMENT_MEMBER_MUST_BE_ACTIVE_AND_COUNT_CAPABLE');
 if(!await confirmAction('سيتم تبديل '+(row.display_name||row.username||'العداد')+' بالعداد '+(member.display_name||member.username||'الجديد')+'، مع الاحتفاظ بتاريخ العد. متابعة؟',{title:'تبديل العداد',confirmText:'تبديل'}))return;
 const {error}=await db.rpc('count_rotate_session_member',{p_session_id:session.id,p_member_id:outgoingMemberId,p_location_id:row.location_id||null,p_action:'replace',p_replacement_member_id:incomingMemberId});if(error)throw error;
 notify('تم تبديل العداد عبر إجراء واحد مع الاحتفاظ بالتاريخ.');$('operationEditSwitchPanel').classList.add('hidden');state.operationEditSwitchMemberId=null;await loadOperationTeam();
}
function operationEditRenderSmartPicker(searchId,resultsId,selectedId,selectId,mode){
  const search=$(searchId),results=$(resultsId),selectedBox=$(selectedId),select=$(selectId);
  if(!search||!results||!selectedBox||!select)return;
  const query=(search.value||'').trim().toLocaleLowerCase('ar');
  const options=[...select.options].filter(option=>!option.disabled).sort((a,b)=>a.textContent.trim().localeCompare(b.textContent.trim(),'ar',{numeric:true,sensitivity:'base'}));
  const selected=options.filter(option=>option.selected);
  const visible=options.filter(option=>!query||option.textContent.toLocaleLowerCase('ar').includes(query));
  selectedBox.innerHTML=selected.length?selected.map(option=>'<button type="button" class="cf-assignment-chip" data-assignment-remove="'+esc(option.value)+'" aria-label="إزالة '+esc(option.textContent.trim())+'"><span>'+esc(option.textContent.trim())+'</span><span aria-hidden="true">×</span></button>').join():'<span class="hint">لا يوجد اختيار حالي.</span>';
  selectedBox.querySelectorAll('[data-assignment-remove]').forEach(button=>button.onclick=()=>{
   const option=[...select.options].find(row=>row.value===button.dataset.assignmentRemove);
   if(!option)return;
   if(mode==='single')select.value='';else option.selected=false;
   operationEditRenderSmartPicker(searchId,resultsId,selectedId,selectId,mode);
   if(mode==='single')select.dispatchEvent(new Event('change',{bubbles:true}));
  });
  if(!visible.length){results.innerHTML='<div class="cf-assignment-empty">لا توجد نتائج مطابقة للبحث.</div>';return;}
  const maxResults=40,shown=visible.slice(0,maxResults);
  const inputType=mode==='single'?'radio':'checkbox';
  const inputName=mode==='single'?'operationEditSupervisorChoice':resultsId+'Choice';
  results.innerHTML=shown.map(option=>{
   const checked=option.selected?' checked':'',disabled=option.disabled?' disabled':'';
   return '<label class="cf-assignment-option"><input type="'+inputType+'" name="'+inputName+'" value="'+esc(option.value)+'"'+checked+disabled+'><span class="cf-assignment-option-main"><strong>'+esc(option.textContent.trim())+'</strong></span></label>';
  }).join()+(visible.length>maxResults?'<div class="cf-assignment-empty">تظهر أول '+maxResults.toLocaleString('ar-EG')+' نتيجة من '+visible.length.toLocaleString('ar-EG')+'؛ أضف حروفاً للبحث لتضييق النتائج.</div>':'');
  results.querySelectorAll('input').forEach(input=>input.onchange=()=>{
   if(mode==='single')select.value=input.value;
   else{const option=[...select.options].find(row=>row.value===input.value);if(option)option.selected=input.checked;}
   operationEditRenderSmartPicker(searchId,resultsId,selectedId,selectId,mode);
   if(mode==='single')select.dispatchEvent(new Event('change',{bubbles:true}));
  });
 }
 function operationEditRenderAllSmartPickers(){
  operationEditRenderSmartPicker('operationEditSupervisorSearch','operationEditSupervisorResults','operationEditSupervisorSelected','operationEditSupervisor','single');
  operationEditRenderSmartPicker('operationEditTeamsSearch','operationEditTeamsResults','operationEditTeamsSelected','operationEditsessionTeams','multiple');
 }
 function operationEditPopulateSelectableRows(projectId,selectedTeams){
 const teams=(state.teamRows||[]).filter(row=>row.project_id===projectId),available=teams.filter(row=>row.status==='active'||selectedTeams.has(row.team_id));
 $('operationEditsessionTeams').innerHTML=available.length?available.map(row=>'<option value="'+esc(row.team_id)+'" '+(selectedTeams.has(row.team_id)?'selected':'')+'>'+esc(row.team_name)+' · '+esc(row.team_code||'')+' · '+Number(row.active_members||0)+' عضو'+(row.status==='active'?'':' · تاريخي')+'</option>').join():'<option value="" disabled>لا توجد فرق متاحة</option>';
 $('operationEditsessionTeams').disabled=!operationEditCanAssignTeam(projectId);operationEditRenderAllSmartPickers();
}
```

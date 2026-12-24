# Operation Edit save and delete flow

**Source:** `countflow-admin.html` — lines 4281–4387.

```javascript
004281 |   $('operationEditoperationCreateAdvanced').classList.toggle('hidden',assignmentOnly||!canEditSettings);
004282 |   $('operationEditDangerZone').classList.toggle('hidden',assignmentOnly||session.status!=='planned');
004283 |   $('operationEditDelete').classList.toggle('hidden',assignmentOnly||session.status!=='planned');
004284 |   const lockIds=['operationEdittaskBranchLocation','operationEdittaskSiteLocation','operationEditsessionStart','operationEditsessionEnd',
004285 |    'operationEditsessionOperationType','operationEditsessionOperationCode','operationEditsessionTimezone','operationEditsessionPriority',
004286 |    'operationEditsessionMode','operationEditsessionShowExpected','operationEditsessionCaptureImages','operationEditsessionRequireImages','operationEditsessionAllowUnknown'];
004287 |   lockIds.forEach(id=>{if($(id))$(id).disabled=!canEditSettings||assignmentOnly;});
004288 |   if(assignmentOnly){
004289 |    ['operationEditsessionName','operationEditsessionInstructions'].forEach(id=>{if($(id))$(id).disabled=true;});
004290 |    $('operationEditNotice').textContent='صلاحيتك الحالية تسمح بإدارة الإسناد فقط. بيانات العملية وإعداداتها غير قابلة للتعديل من هذا الحساب.';
004291 |   }else $('operationEditNotice').textContent=canEditSettings
004292 |    ?'يمكنك تعديل بيانات العملية، ثم تنظيم فريق التنفيذ. الإعدادات المتقدمة اختيارية.'
004293 |    :'بدأت العملية أو دخلت المراجعة؛ بياناتها البنيوية المقفلة لا تتغير، ويظل مسموحاً تعديل الاسم والتعليمات والإسناد وفق الصلاحيات.';
004294 |   $('operationEditMeta').textContent=(session.name||'عملية')+' · '+statusText;
004295 |   if(!canEditAssignments){$('operationEditsessionTeams').disabled=true;$('operationEditsessionTeam').disabled=true;$('operationEditClearSupervisor').disabled=true;}
004296 |   ['operationEditSupervisorSearch','operationEditTeamsSearch','operationEditCountersSearch'].forEach(id=>{if($(id))$(id).disabled=!canEditAssignments||(!state.platformOwner&&!canManageTeam);});
004297 |   state.operationEditAssignmentOnly=assignmentOnly;
004298 |   $('operationEdittaskBranchLocation').addEventListener('change',()=>operationEditFillLocations($('operationEdittaskBranchLocation').value,''));
004299 |   activateTab('operation-edit');
004300 |  }
004301 |  async function saveOperationEdit(event){
004302 |   event.preventDefault();
004303 |   const session=state.operationEditSession;if(!session)return notify('لا توجد عملية محددة للتعديل.',true);
004304 |   const assignmentOnly=!state.platformOwner;
004305 |   if(assignmentOnly&&!canSetOperationSupervisor(session.project_id))return notify('لا تملك صلاحية إدارة إسناد هذه العملية.',true);
004306 |   const form=event.currentTarget,name=assignmentOnly?session.name:$('operationEditsessionName').value.trim(),notes=assignmentOnly?(session.instructions||''):$('operationEditsessionInstructions').value.trim();
004307 |   if(!assignmentOnly&&!name)return notify('اسم العملية مطلوب.',true);
004308 |   const selectedTeams=new Set([...$('operationEditsessionTeams').selectedOptions].map(option=>option.value).filter(Boolean));
004309 |   const selectedMembers=new Set([...$('operationEditsessionTeam').selectedOptions].map(option=>option.value).filter(Boolean));
004310 |   const selectedSupervisorMemberId=$('operationEditSupervisor').value||null;
004311 |   const supervisorChanged=(session.supervisor_member_id||null)!==selectedSupervisorMemberId;
004312 |   if(supervisorChanged&&selectedSupervisorMemberId&&!((state.allMembers||[]).some(member=>member.id===selectedSupervisorMemberId&&member.project_id===session.project_id&&memberCanSupervise(member))))
004313 |    return notify('المشرف المحدد ليس عضوية مشرف نشطة وصالحة لهذا المشروع.',true);
004314 |   for(const id of selectedMembers){
004315 |    const member=(state.members||[]).find(row=>row.id===id);
004316 |    if(member&&!memberCanCount(member))return notify('أحد الأفراد المحددين لا يملك صلاحية تسجيل العد.',true);
004317 |   }
004318 |   setBusy(form,true);
004319 |   try{
004320 |    if(!assignmentOnly){
004321 |     const branchId=$('operationEdittaskBranchLocation').value||session.branch_location_id;
004322 |     const clientId=(state.projects||[]).find(row=>row.id===session.project_id)?.client_id;
004323 |     const startDate=$('operationEditsessionStart').value||operationEditFormatLocalDate(session.planned_start_at);
004324 |     const {error:baseError}=await db.rpc('count_update_operation_v1',{
004325 |      p_session_id:session.id,p_name:name,p_branch_id:branchId,p_client_id:clientId,
004326 |      p_start_date:startDate,p_notes:notes||null
004327 |     });
004328 |     if(baseError)throw baseError;
004329 |    }
004330 |    if(!assignmentOnly&&session.status==='planned'){
004331 |     const endValue=$('operationEditsessionEnd').value;
004332 |     const {error:settingsError}=await db.rpc('count_update_operation_settings_v1',{
004333 |      p_session_id:session.id,p_site_location_id:$('operationEdittaskSiteLocation').value||null,
004334 |      p_operation_code:$('operationEditsessionOperationCode').value.trim().toUpperCase()||null,
004335 |      p_operation_type:$('operationEditsessionOperationType').value,
004336 |      p_planned_end_at:endValue?new Date(endValue).toISOString():null,
004337 |      p_timezone:$('operationEditsessionTimezone').value,p_priority:Number($('operationEditsessionPriority').value),
004338 |      p_counting_mode:$('operationEditsessionMode').value,p_show_expected_quantity:$('operationEditsessionShowExpected').checked,
004339 |      p_capture_images:$('operationEditsessionCaptureImages').checked,p_require_images:$('operationEditsessionRequireImages').checked,
004340 |      p_allow_unknown_products:$('operationEditsessionAllowUnknown').checked
004341 |     });
004342 |     if(settingsError)throw settingsError;
004343 |    }
004344 |    if(supervisorChanged){
004345 |     const {data:supervisorResult,error:supervisorError}=await db.rpc('count_set_session_supervisor',{
004346 |      p_session_id:session.id,p_supervisor_member_id:selectedSupervisorMemberId
004347 |     });
004348 |     if(supervisorError)throw supervisorError;
004349 |     session.supervisor_member_id=supervisorResult?.supervisor_member_id??selectedSupervisorMemberId;
004350 |     for(const row of [state.allSessions,state.sessions]){
004351 |      const cached=(row||[]).find(item=>item.id===session.id);
004352 |      if(cached)cached.supervisor_member_id=session.supervisor_member_id;
004353 |     }
004354 |     if(state.selectedSession?.id===session.id)state.selectedSession.supervisor_member_id=session.supervisor_member_id;
004355 |    }
004356 |    const canManage=Boolean(state.platformOwner||state.memberManageProjects?.has(session.project_id));
004357 |    if(canManage&&['planned','active','paused','review'].includes(session.status)){
004358 |     for(const id of state.operationEditTeamSnapshot)if(!selectedTeams.has(id)){
004359 |      const result=await db.rpc('count_team_unassign_from_session',{p_team_id:id,p_session_id:session.id});if(result.error)throw result.error;
004360 |     }
004361 |     for(const id of selectedTeams)if(!state.operationEditTeamSnapshot.has(id)){
004362 |      const result=await db.rpc('count_team_assign_to_session',{p_team_id:id,p_session_id:session.id});if(result.error)throw result.error;
004363 |     }
004364 |     for(const id of state.operationEditMemberSnapshot)if(!selectedMembers.has(id)){
004365 |      const result=await db.rpc('count_remove_member_from_session',{p_session_id:session.id,p_member_id:id});if(result.error)throw result.error;
004366 |     }
004367 |     for(const id of selectedMembers)if(!state.operationEditMemberSnapshot.has(id)){
004368 |      const result=await db.rpc('count_assign_member_to_session',{p_session_id:session.id,p_member_id:id});if(result.error)throw result.error;
004369 |     }
004370 |    }
004371 |    notify('تم حفظ تعديلات العملية والفريق.');state.operationEditSession=null;
004372 |    activateTab('operations');await loadGlobalOperations();
004373 |   }catch(error){fail('تعذر حفظ كل التغييرات. قد تكون بعض الخطوات قد حُفظت قبل الخطأ؛ أعد فتح العملية لمراجعة الحالة قبل إعادة المحاولة.',error);}
004374 |   finally{setBusy(form,false);}
004375 |  }
004376 |  async function deleteOperationEdit(){
004377 |   const session=state.operationEditSession;if(!session)return;
004378 |   if(!state.platformOwner)return notify('حذف العملية متاح لمالك المنصة فقط.',true);
004379 |   if(session.status!=='planned')return notify('لا يمكن حذف عملية بدأت أو أُغلقت.',true);
004380 |   if(!await confirmAction('سيتم حذف العملية المخططة فقط إذا لم يكن لها أي سجل عد أو رصيد متوقع أو فريق أو بيانات مرتبطة. لا يمكن حذف العمليات ذات التاريخ التشغيلي.',{title:'حذف العملية',confirmText:'حذف العملية'}))return;
004381 |   try{
004382 |    const {data,error}=await db.rpc('count_delete_operation_v1',{p_session_id:session.id});if(error)throw error;
004383 |    notify(data?.deleted?'تم حذف العملية المخططة الخالية من السجلات.':'لم تؤكد قاعدة البيانات حذف العملية.');
004384 |    if(data?.deleted){state.operationEditSession=null;activateTab('operations');await loadGlobalOperations();}
004385 |   }catch(error){fail('رفضت قاعدة البيانات الحذف لحماية السجلات المرتبطة',error);}
004386 |  }
004387 | 
```

# Operation create validation and transactional create RPC

**Source:** `countflow-admin.html` — lines 6539–6582.

```javascript
006539 |  $('sessionForm').addEventListener('submit',async e=>{
006540 |   e.preventDefault();
006541 |   const clientId=$('taskClient').value;
006542 |   const client=state.clients.find(c=>c.id===clientId&&c.status==='active');
006543 |   if(!client)return notify('اختر عميلاً نشطاً صالحاً.',true);
006544 |   if(clientHasAmbiguousWorkspaces(clientId))return notify('لا يمكن إنشاء المهمة حتى تُحدد مساحة البيانات الأساسية للعميل؛ لم ندمج المساحات القديمة.',true);
006545 |   const startValue=$('sessionStart').value,endValue=$('sessionEnd').value;
006546 |   if(!startValue)return notify('حدد موعد بداية المهمة.',true);
006547 |   if(endValue&&new Date(endValue)<=new Date(startValue))return notify('موعد النهاية يجب أن يكون بعد موعد البداية.',true);
006548 |   const selectedMemberIds=[...$('sessionTeam').selectedOptions].map(o=>o.value).filter(Boolean);
006549 |   const selectedTeamIds=[...$('sessionTeams').selectedOptions].map(o=>o.value).filter(Boolean);
006550 |   if(selectedMemberIds.some(id=>!memberCanCount(state.members.find(m=>m.id===id))))return notify('يتضمن الاختيار فرداً لا يملك صلاحية تسجيل العد.',true);
006551 |   const form=e.currentTarget;setBusy(form,true);
006552 |   try{
006553 |    const toIso=id=>$(id).value?new Date($(id).value).toISOString():null;
006554 |    const payload={
006555 |     p_client_id:clientId,p_name:$('sessionName').value.trim(),p_branch_location_id:$('taskBranchLocation').value,p_site_location_id:$('taskSiteLocation').value||null,
006556 |     p_planned_start_at:toIso('sessionStart'),p_team_ids:selectedTeamIds,p_member_ids:selectedMemberIds,
006557 |     p_operation_code:$('sessionOperationCode').value.trim().toUpperCase()||null,p_operation_type:$('sessionOperationType').value,
006558 |     p_planned_end_at:toIso('sessionEnd'),p_timezone:$('sessionTimezone').value,p_priority:Number($('sessionPriority').value),
006559 |     p_counting_mode:$('sessionMode').value,p_show_expected_quantity:$('sessionShowExpected').checked,
006560 |     p_capture_images:$('sessionCaptureImages').checked,p_require_images:$('sessionRequireImages').checked,
006561 |     p_allow_unknown_products:$('sessionAllowUnknown').checked,p_instructions:$('sessionInstructions').value.trim()||null
006562 |    };
006563 |    const {data,error}=await db.rpc('count_create_task_for_client_v3',payload);
006564 |    if(error)throw error;
006565 |    const created=Array.isArray(data)?(data[0]||{}):(data||{});
006566 |    const sessionId=created.session_id,projectId=created.project_id;
006567 |    if(!sessionId||!projectId)throw new Error('لم تُرجع قاعدة البيانات معرف المهمة ومساحة العميل المنشأة.');
006568 |    form.reset();
006569 |    $('sessionCaptureImages').checked=true;$('sessionMode').value='mixed';$('sessionTimezone').value='Africa/Cairo';$('sessionPriority').value='3';$('sessionOperationType').value='full_inventory';
006570 |    closeOperationCreateModal();
006571 |    await loadClients();await loadProjects();
006572 |    state.project=state.projects.find(p=>p.id===projectId)||null;
006573 |    if(state.project){$('projectPicker').value=projectId;await loadProjectData();await loadTeams(projectId);}
006574 |    await loadGlobalOperations();await selectOperation(sessionId);
006575 |    const available=Number(created.client_products_available||0),attached=Number(created.client_products_attached||0),backfilled=Number(created.client_products_backfilled||0),already=Number(created.client_products_already_linked||0);
006576 |    const catalogSummary=available
006577 |     ? ' تم تجهيز '+available.toLocaleString('ar-EG')+' صنف من دليل العميل ('+(attached+backfilled).toLocaleString('ar-EG')+' ربط جديد، '+already.toLocaleString('ar-EG')+' موجود مسبقاً).'
006578 |     : ' لا توجد أصناف نشطة مرتبطة بالعميل بعد؛ يمكن استيرادها من تبويب الأصناف.';
006579 |    notify('تم إنشاء المهمة والفرع وإسناد الفريق داخل معاملة واحدة.'+catalogSummary+' لم تُسجل أي كميات أو حركة مخزون.');
006580 |   }catch(err){fail('تعذر إنشاء المهمة',err);}
006581 |   finally{setBusy(form,false);}
006582 |  });
```

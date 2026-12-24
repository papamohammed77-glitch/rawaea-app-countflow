# Operation create validation and transactional create RPC

**Source:** `countflow-admin.html` — lines 6543–6586.

```javascript
006543 |  $('sessionForm').addEventListener('submit',async e=>{
006544 |   e.preventDefault();
006545 |   const clientId=$('taskClient').value;
006546 |   const client=state.clients.find(c=>c.id===clientId&&c.status==='active');
006547 |   if(!client)return notify('اختر عميلاً نشطاً صالحاً.',true);
006548 |   if(clientHasAmbiguousWorkspaces(clientId))return notify('لا يمكن إنشاء المهمة حتى تُحدد مساحة البيانات الأساسية للعميل؛ لم ندمج المساحات القديمة.',true);
006549 |   const startValue=$('sessionStart').value,endValue=$('sessionEnd').value;
006550 |   if(!startValue)return notify('حدد موعد بداية المهمة.',true);
006551 |   if(endValue&&new Date(endValue)<=new Date(startValue))return notify('موعد النهاية يجب أن يكون بعد موعد البداية.',true);
006552 |   const selectedMemberIds=[...$('sessionTeam').selectedOptions].map(o=>o.value).filter(Boolean);
006553 |   const selectedTeamIds=[...$('sessionTeams').selectedOptions].map(o=>o.value).filter(Boolean);
006554 |   if(selectedMemberIds.some(id=>!memberCanCount(state.members.find(m=>m.id===id))))return notify('يتضمن الاختيار فرداً لا يملك صلاحية تسجيل العد.',true);
006555 |   const form=e.currentTarget;setBusy(form,true);
006556 |   try{
006557 |    const toIso=id=>$(id).value?new Date($(id).value).toISOString():null;
006558 |    const payload={
006559 |     p_client_id:clientId,p_name:$('sessionName').value.trim(),p_branch_location_id:$('taskBranchLocation').value,p_site_location_id:$('taskSiteLocation').value||null,
006560 |     p_planned_start_at:toIso('sessionStart'),p_team_ids:selectedTeamIds,p_member_ids:selectedMemberIds,
006561 |     p_operation_code:$('sessionOperationCode').value.trim().toUpperCase()||null,p_operation_type:$('sessionOperationType').value,
006562 |     p_planned_end_at:toIso('sessionEnd'),p_timezone:$('sessionTimezone').value,p_priority:Number($('sessionPriority').value),
006563 |     p_counting_mode:$('sessionMode').value,p_show_expected_quantity:$('sessionShowExpected').checked,
006564 |     p_capture_images:$('sessionCaptureImages').checked,p_require_images:$('sessionRequireImages').checked,
006565 |     p_allow_unknown_products:$('sessionAllowUnknown').checked,p_instructions:$('sessionInstructions').value.trim()||null
006566 |    };
006567 |    const {data,error}=await db.rpc('count_create_task_for_client_v3',payload);
006568 |    if(error)throw error;
006569 |    const created=Array.isArray(data)?(data[0]||{}):(data||{});
006570 |    const sessionId=created.session_id,projectId=created.project_id;
006571 |    if(!sessionId||!projectId)throw new Error('لم تُرجع قاعدة البيانات معرف المهمة ومساحة العميل المنشأة.');
006572 |    form.reset();
006573 |    $('sessionCaptureImages').checked=true;$('sessionMode').value='mixed';$('sessionTimezone').value='Africa/Cairo';$('sessionPriority').value='3';$('sessionOperationType').value='full_inventory';
006574 |    closeOperationCreateModal();
006575 |    await loadClients();await loadProjects();
006576 |    state.project=state.projects.find(p=>p.id===projectId)||null;
006577 |    if(state.project){$('projectPicker').value=projectId;await loadProjectData();await loadTeams(projectId);}
006578 |    await loadGlobalOperations();await selectOperation(sessionId);
006579 |    const available=Number(created.client_products_available||0),attached=Number(created.client_products_attached||0),backfilled=Number(created.client_products_backfilled||0),already=Number(created.client_products_already_linked||0);
006580 |    const catalogSummary=available
006581 |     ? ' تم تجهيز '+available.toLocaleString('ar-EG')+' صنف من دليل العميل ('+(attached+backfilled).toLocaleString('ar-EG')+' ربط جديد، '+already.toLocaleString('ar-EG')+' موجود مسبقاً).'
006582 |     : ' لا توجد أصناف نشطة مرتبطة بالعميل بعد؛ يمكن استيرادها من تبويب الأصناف.';
006583 |    notify('تم إنشاء المهمة والفرع وإسناد الفريق داخل معاملة واحدة.'+catalogSummary+' لم تُسجل أي كميات أو حركة مخزون.');
006584 |   }catch(err){fail('تعذر إنشاء المهمة',err);}
006585 |   finally{setBusy(form,false);}
006586 |  });
```

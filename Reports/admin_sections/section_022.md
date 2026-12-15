# Lines 5230-5462 (Total 233)
5230:   const members=(state.members||[]).filter(m=>memberCanCount(m));
5231:   const keepMembers=[...($('sessionTeam').selectedOptions||[])].map(x=>x.value);
5232:   $('sessionTeam').innerHTML=members.length?members.map(m=>'<option value="'+esc(m.id)+'" '+(keepMembers.includes(m.id)?'selected':'')+'>'+esc(m.display_name)+' · '+esc(m.username)+' · '+esc(roleName(m.role,m.role_id))+'</option>').join():'<option value="" disabled>لا يوجد أفراد جاهزون بعد</option>';
5233:   const keepTeams=[...($('sessionTeams').selectedOptions||[])].map(x=>x.value);
5234:   const teams=(state.teamRows||[]).filter(t=>t.project_id===workspace?.id&&t.status==='active');
5235:   $('sessionTeams').innerHTML=teams.length?teams.map(t=>'<option value="'+esc(t.team_id)+'" '+(keepTeams.includes(t.team_id)?'selected':'')+'>'+esc(t.team_name)+' · '+esc(t.team_code)+' · '+Number(t.active_members||0)+' عضو</option>').join():'<option value="" disabled>لا توجد فرق جاهزة لهذه المساحة</option>';
5236:   const canManage=Boolean(workspace&&state.memberManageProjects?.has(workspace.id));
5237:   $('sessionTeams').disabled=!canManage;$('sessionTeam').disabled=!canManage;
5238:   const notice=$('taskWorkspaceNotice');
5239:   if(clientHasAmbiguousWorkspaces(clientId)){
5240:    notice.textContent='لدى هذا العميل أكثر من مساحة بيانات تاريخية. لم ندمجها أو نغيّرها؛ يلزم تحديد المساحة الأساسية قبل إنشاء مهام جديدة.';
5241:    notice.dataset.state='warning';
5242:   }else if(workspace){
5243:    notice.textContent='ستُستخدم مساحة بيانات العميل الحالية وأصنافها ومواقعها؛ لن تُنشأ نسخة جديدة من الأصناف، ويمكن إسناد الفرق الحالية.';
5244:    notice.dataset.state='ready';
5245:   }else{
5246:    notice.textContent='هذه أول مهمة للعميل؛ ستُنشأ مساحة بياناته معها. بعد الحفظ يمكنك إنشاء الفرق وإسناد أعضائها للمهمة. لا تُنشأ بيانات عند إغلاق النافذة.';
5247:    notice.dataset.state='info';
5248:   }
5249:  }
5250:  async function openOperationCreateModal(){
5251:   const activeClients=state.clients.filter(c=>c.status==='active');
5252:   if(!activeClients.length){
5253:    notify(state.platformOwner?'أنشئ عميلاً نشطاً من دليل العملاء أولاً.':'لا يوجد عميل نشط مرتبط بهذا الحساب.',true);
5254:    if(state.platformOwner)activateTab('clients');
5255:    return;
5256:   }
5257:   const preferredClientId=state.platformOwner
5258:     ?(activeClients.some(c=>c.id===state.clientId)?state.clientId:activeClients[0].id)
5259:     :state.clientId;
5260:   if(!preferredClientId||!activeClients.some(c=>c.id===preferredClientId))return notify('لا يوجد عميل نشط متاح لإنشاء مهمة.',true);
5261:   $('taskClient').innerHTML=activeClients.map(c=>'<option value="'+esc(c.id)+'">'+esc(c.name)+' · '+esc(c.code)+'</option>').join();
5262:   $('taskClient').value=preferredClientId;
5263:   $('taskClient').disabled=!state.platformOwner;
5264:   const workspace=resolveClientWorkspace(preferredClientId);
5265:   state.project=workspace||null;
5266:   if(workspace){
5267:    $('projectPicker').value=workspace.id;
5268:    try{await loadProjectData();await loadTeams(workspace.id);}
5269:    catch(e){fail('تعذر تحميل بيانات العميل وفريقه',e);return;}
5270:   }else{
5271:    clearProjectViews();state.project=null;
5272:    await loadTeams().catch(e=>console.warn('[CountFlow Admin] team options not loaded',e));
5273:   }
5274:   renderOperationCreateOptions();
5275:   $('operationCreateModal').classList.remove('hidden');
5276:   $('sessionName').focus({preventScroll:true});
5277:  }
5278:  function closeOperationCreateModal(){$('operationCreateModal').classList.add('hidden');}
5279:  $('closeOperationCreateModalTop').onclick=closeOperationCreateModal;
5280:  $('closeOperationCreateModal').onclick=closeOperationCreateModal;
5281:  $('openSessionCreateFromTab').onclick=openOperationCreateModal;
5282:  $('operationCreateModal').addEventListener('click',e=>{if(e.target===$('operationCreateModal'))closeOperationCreateModal();});
5283:  $('taskBranchLocation').addEventListener('change',renderTaskLocationOptions);
5284:  $('manageTaskClientLocations').onclick=async()=>{const clientId=$('taskClient').value;closeOperationCreateModal();try{await openClientLocations(clientId,{forTask:true});await openOperationCreateModal();}catch(error){fail('تعذر إدارة فروع العميل',error);}};
5285:  $('taskClient').addEventListener('change',async()=>{
5286:   const workspace=resolveClientWorkspace($('taskClient').value);
5287:   state.project=workspace||null;
5288:   try{
5289:    if(workspace){$('projectPicker').value=workspace.id;await loadProjectData();await loadTeams(workspace.id);}
5290:    else{clearProjectViews();await loadTeams().catch(()=>{});}
5291:    renderOperationCreateOptions();
5292:   }catch(e){fail('تعذر تحميل مساحة العميل وفريقه',e);}
5293:  });
5294: 
5295:   $('newOperationButton').onclick=()=>{activateTab('operations');openOperationCreateModal();};
5296: $('overviewRefresh').onclick=()=>loadAdminOverview().then(()=>notify('تم تحديث مؤشرات الأداء')).catch(e=>fail('تعذر تحديث لوحة المؤشرات',e));
5297:  $('overviewNewOperation').onclick=()=>{activateTab('operations');openOperationCreateModal();};
5298:  $('overviewProjectFilter').addEventListener('change',()=>loadAdminOverview().catch(e=>fail('تعذر تحديث مؤشرات ملف التكليف',e)));
5299:  ['overviewStatusFilter','overviewFrom','overviewTo'].forEach(id=>$(id).addEventListener('change',renderAdminOverview));
5300:  $('overviewReset').onclick=()=>{['overviewProjectFilter','overviewStatusFilter','overviewFrom','overviewTo'].forEach(id=>$(id).value='');loadAdminOverview().catch(e=>fail('تعذر تحديث لوحة المؤشرات',e));};
5301:  $('refreshOperations').onclick=()=>loadGlobalOperations().then(()=>notify('تم تحديث جميع عمليات الجرد والمستخدمين')).catch(e=>fail('تعذر التحديث',e));
5302:  ['operationTypeFilter','operationFrom','operationTo'].forEach(id=>$(id).addEventListener('change',()=>{state.operationPage=1;renderGlobalOperations();}));
5303:  $('resetOperationFilters').onclick=()=>{['operationSearch','operationStatus','operationTypeFilter','operationFrom','operationTo'].forEach(id=>$(id).value='');state.operationPage=1;renderGlobalOperations();};
5304:  $('operationSearch').addEventListener('input',()=>{state.operationPage=1;renderGlobalOperations();});
5305:  $('operationStatus').addEventListener('change',()=>{state.operationPage=1;renderGlobalOperations();});
5306:  $('operationDetailClose').onclick=()=>{state.operationRecentRequestToken++;state.operationMemberKpisRequestToken++;closeOperationTeamKpiModal();state.selectedSession=null;state.workflowSessionId=null;state.workflowData=null;$('operationDetail').classList.add('hidden');$('sessionWorkflowPanel').classList.add('hidden');};
5307:  $('refreshOperationRecent').onclick=()=>loadOperationRecentEntries().catch(e=>fail('تعذر تحديث سجل العد',e));
5308:  $('operationEntriesPrev').onclick=()=>{if(state.operationEntryPage>0){state.operationEntryPage--;loadOperationRecentEntries().catch(e=>fail('تعذر تحميل صفحة الأصناف',e));}};
5309:  $('operationEntriesNext').onclick=()=>{state.operationEntryPage++;loadOperationRecentEntries().catch(e=>fail('تعذر تحميل صفحة الأصناف',e));};
5310:  $('operationAssignMember').onclick=operationAssignMember;
5311:  $('operationAssignTeam').onclick=operationAssignTeam;
5312:  $('operationAssignSupervisor').onclick=operationAssignSupervisor;
5313:  $('operationClearSupervisor').onclick=operationClearSupervisor;
5314:  
5315:  $('previewOperation').onclick=previewOperation;
5316:  $('exportOperationXlsx').onclick=()=>downloadOperationExport('xlsx');
5317:  $('exportClientBalance').onclick=()=>{if(!state.selectedSession||state.selectedSession.status!=='completed')return notify('تصدير نتائج العميل متاح بعد إغلاق المهمة واعتماد التسوية.',true);downloadOperationExport('xlsx','client_balance');};
5318:  $('exportOperationCsv').onclick=()=>downloadOperationExport('csv');
5319: 
5320:  document.addEventListener('visibilitychange',()=>{if(!document.hidden&&state.user)loadGlobalOperations().catch(e=>console.warn('[CountFlow Admin] visibility refresh failed',e));});
5321:  $('teamForm').addEventListener('submit',createTeamFromForm);
5322:  $('teamAddMembers').addEventListener('click',addMembersToTeam);
5323:  $('teamDetailClose').addEventListener('click',()=>{$('teamDetailPanel').classList.add('hidden');state.teamSelectedId=null;});
5324:  $('teamsRefresh').addEventListener('click',()=>loadTeams().then(()=>notify('تم تحديث فرق العمل')).catch(e=>fail('تعذر تحديث الفرق',e)));
5325:  $('teamProjectFilter').addEventListener('change',()=>loadTeams().catch(e=>fail('تعذر تصفية الفرق',e)));
5326:  $('teamStatusFilter').addEventListener('change',renderTeams);
5327:  $('teamSearch').addEventListener('input',renderTeams);
5328:  $('teamProject').addEventListener('change',()=>{const project=state.projects.find(p=>p.id===$('teamProject').value);if(project)state.project=project;});
5329:  $('memberForm').addEventListener('submit',async e=>{
5330:   e.preventDefault();
5331:   const targetProjectId=$('memberCreateProject').value||null;
5332:   const targetProject=targetProjectId?memberCreationProjects().find(p=>p.id===targetProjectId):null;
5333:   if(targetProjectId&&!targetProject)return notify('التكليف المحدد غير متاح ضمن صلاحياتك.',true);
5334:   if(!targetProjectId&&!state.platformOwner)return notify('إنشاء حساب مستقل دون تكليف متاح لمالك المنصة فقط.',true);
5335:   if(targetProject&&!state.platformOwner&&!state.memberManageProjects?.has(targetProject.id))return notify('لا تملك صلاحية إضافة مستخدمين إلى التكليف المحدد.',true);
5336:   const f=e.currentTarget;setBusy(f,true);
5337:   try{
5338:    const selectedRole=memberCreateAssignableRoles.find(r=>r.id===$('memberRole').value);
5339:    if(!selectedRole||selectedRole.scope!=='project'||selectedRole.is_active!==true)throw new Error('اختر دوراً نشطاً قابلاً للإسناد.');
5340:    if(memberCreateExistingAccount&&!targetProjectId)throw new Error('اختر ملف التكليف لربط الحساب الموجود بعضوية تشغيلية.');
5341:    if(state.platformOwner&&(!targetProject?selectedRole.client_id!==null:(selectedRole.client_id!==null&&selectedRole.client_id!==targetProject.client_id)))throw new Error('اختر دوراً عاماً أو دوراً مخصصاً لنفس عميل التكليف.');
5342:    if(!state.platformOwner&&(!targetProject||(!selectedRole.is_system&&selectedRole.client_id!==targetProject.client_id)))throw new Error('الدور المختار لا ينتمي إلى العميل المرتبط بالتكليف.');
5343:    if(!targetProject&&!memberCreateExistingAccount){
5344:     const rolePermissions=state.rolePermissions.get(selectedRole.id)||new Set();
5345:     const operationalApps=['app.counter.access','app.supervisor.access','app.monitoring.access'].filter(code=>rolePermissions.has(code));
5346:     if(operationalApps.length&&!await confirmAction('سيُنشأ حساب دخول مستقل دون عضوية في أي ملف تكليف. لن يستطيع هذا المستخدم فتح تطبيق العد أو المشرف أو المراقبة، حتى لو كان الدور يتضمن صلاحيات التطبيق، إلا بعد ربطه لاحقاً بعضوية مشروع نشطة. هل تريد إنشاء حساب مستقل فعلاً؟',{title:'الحساب لن يستطيع دخول التطبيقات',confirmText:'إنشاء حساب مستقل'}))return;
5347:    }
5348:    const email=(memberCreateExistingAccount?.email||$('memberEmail').value).trim().toLowerCase();
5349:    const body={action:'create',...(targetProjectId?{project_id:targetProjectId}:{}),email,password:$('memberPassword').value,display_name:$('memberName').value.trim(),username:email,role:selectedRole.role_key,role_id:selectedRole.id};
5350:    const {data,error}=await db.functions.invoke('counting-provision-member',{body});
5351:    if(error){let serverMessage='';try{const payload=await error.context?.clone?.().json();serverMessage=payload?.error||payload?.message||'';}catch(_){}throw new Error(serverMessage||error.message||'تعذر إنشاء الحساب.');}
5352:    if(data?.error)throw new Error(data.error);if(!data?.ok)throw new Error('استجابة إنشاء الحساب غير مكتملة');
5353:    const successMessage=data.account_only
5354:     ?(data.account_reused?'تم تحديث بيانات الحساب المستقل دون تغيير كلمة المرور أو ربطه بتكليف. لا يستطيع دخول التطبيقات التشغيلية حتى ربطه بعضوية مشروع نشطة.':'تم إنشاء الحساب المستقل. لا يستطيع دخول تطبيق العد أو المشرف أو المراقبة قبل ربطه بعضوية مشروع نشطة؛ استخدم «ربط بتكليف» من دليل المستخدمين.')
5355:     :data.membership_reused?'العضوية موجودة بالفعل في التكليف ولم يتم تغيير دورها. تحقق من صلاحيات دور العضوية نفسه.':data.account_reused?'تم ربط الحساب الموجود بالتكليف دون تغيير كلمة مروره.':'تم إنشاء الحساب وربطه بالتكليف بنجاح.';
5356:    notify(data.audit_warning?successMessage+' مع تحذير في سجل التدقيق.':successMessage);
5357:    f.reset();memberCreateExistingAccount=null;$('memberPassword').disabled=false;$('memberEmail').disabled=false;$('memberCreateTitle').textContent='مستخدم جديد';$('memberCreateSubmit').textContent='إنشاء الحساب';closeWorkspaceDialog('memberCreateModal');
5358:    if(targetProjectId)await reloadMemberViews(targetProjectId);else await loadGlobalOperations();
5359:   }catch(err){fail('تعذر حفظ المستخدم',err);}
5360:   finally{setBusy(f,false);syncMemberCreateSubmit();}
5361:  });
5362:  $('locationForm').addEventListener('submit',async e=>{e.preventDefault();if(!state.project)return notify('سجّل تكليفاً أولاً',true);const f=e.currentTarget;setBusy(f,true);try{
5363:   const row={project_id:state.project.id,parent_id:$('locationParent').value||null,location_type:$('locationType').value,code:$('locationCode').value.trim(),name:$('locationName').value.trim(),sort_order:state.locations.length};
5364:   const {error}=await db.from('count_locations').insert(row);if(error)throw error;notify('تم إضافة الموقع');f.reset();await loadProjectData();
5365:  }catch(err){fail('تعذر إضافة الموقع',err);}finally{setBusy(f,false);}});
5366:  $('sessionForm').addEventListener('submit',async e=>{
5367:   e.preventDefault();
5368:   const clientId=$('taskClient').value;
5369:   const client=state.clients.find(c=>c.id===clientId&&c.status==='active');
5370:   if(!client)return notify('اختر عميلاً نشطاً صالحاً.',true);
5371:   if(clientHasAmbiguousWorkspaces(clientId))return notify('لا يمكن إنشاء المهمة حتى تُحدد مساحة البيانات الأساسية للعميل؛ لم ندمج المساحات القديمة.',true);
5372:   const startValue=$('sessionStart').value,endValue=$('sessionEnd').value;
5373:   if(!startValue)return notify('حدد موعد بداية المهمة.',true);
5374:   if(endValue&&new Date(endValue)<=new Date(startValue))return notify('موعد النهاية يجب أن يكون بعد موعد البداية.',true);
5375:   const selectedMemberIds=[...$('sessionTeam').selectedOptions].map(o=>o.value).filter(Boolean);
5376:   const selectedTeamIds=[...$('sessionTeams').selectedOptions].map(o=>o.value).filter(Boolean);
5377:   if(selectedMemberIds.some(id=>!memberCanCount(state.members.find(m=>m.id===id))))return notify('يتضمن الاختيار فرداً لا يملك صلاحية تسجيل العد.',true);
5378:   const form=e.currentTarget;setBusy(form,true);
5379:   try{
5380:    const toIso=id=>$(id).value?new Date($(id).value).toISOString():null;
5381:    const payload={
5382:     p_client_id:clientId,p_name:$('sessionName').value.trim(),p_branch_location_id:$('taskBranchLocation').value,p_site_location_id:$('taskSiteLocation').value||null,
5383:     p_planned_start_at:toIso('sessionStart'),p_team_ids:selectedTeamIds,p_member_ids:selectedMemberIds,
5384:     p_operation_code:$('sessionOperationCode').value.trim().toUpperCase()||null,p_operation_type:$('sessionOperationType').value,
5385:     p_planned_end_at:toIso('sessionEnd'),p_timezone:$('sessionTimezone').value,p_priority:Number($('sessionPriority').value),
5386:     p_counting_mode:$('sessionMode').value,p_show_expected_quantity:$('sessionShowExpected').checked,
5387:     p_capture_images:$('sessionCaptureImages').checked,p_require_images:$('sessionRequireImages').checked,
5388:     p_allow_unknown_products:$('sessionAllowUnknown').checked,p_instructions:$('sessionInstructions').value.trim()||null
5389:    };
5390:    const {data,error}=await db.rpc('count_create_task_for_client_v3',payload);
5391:    if(error)throw error;
5392:    const created=Array.isArray(data)?(data[0]||{}):(data||{});
5393:    const sessionId=created.session_id,projectId=created.project_id;
5394:    if(!sessionId||!projectId)throw new Error('لم تُرجع قاعدة البيانات معرف المهمة ومساحة العميل المنشأة.');
5395:    form.reset();
5396:    $('sessionCaptureImages').checked=true;$('sessionMode').value='mixed';$('sessionTimezone').value='Africa/Cairo';$('sessionPriority').value='3';$('sessionOperationType').value='full_inventory';
5397:    closeOperationCreateModal();
5398:    await loadClients();await loadProjects();
5399:    state.project=state.projects.find(p=>p.id===projectId)||null;
5400:    if(state.project){$('projectPicker').value=projectId;await loadProjectData();await loadTeams(projectId);}
5401:    await loadGlobalOperations();await selectOperation(sessionId);
5402:    const available=Number(created.client_products_available||0),attached=Number(created.client_products_attached||0),backfilled=Number(created.client_products_backfilled||0),already=Number(created.client_products_already_linked||0);
5403:    const catalogSummary=available
5404:     ? ' تم تجهيز '+available.toLocaleString('ar-EG')+' صنف من دليل العميل ('+(attached+backfilled).toLocaleString('ar-EG')+' ربط جديد، '+already.toLocaleString('ar-EG')+' موجود مسبقاً).'
5405:     : ' لا توجد أصناف نشطة مرتبطة بالعميل بعد؛ يمكن استيرادها من تبويب الأصناف.';
5406:    notify('تم إنشاء المهمة والفرع وإسناد الفريق داخل معاملة واحدة.'+catalogSummary+' لم تُسجل أي كميات أو حركة مخزون.');
5407:   }catch(err){fail('تعذر إنشاء المهمة',err);}
5408:   finally{setBusy(form,false);}
5409:  });
5410:  
5411:   
5412:   document.querySelectorAll('.nav[data-tab],.nav-sub[data-subtab]').forEach(button=>button.addEventListener('click',()=>{
5413:    const tab=button.dataset.tab||button.dataset.subtab;
5414:    activateTab(tab);
5415:    if(tab==='audit')loadAudit().catch(e=>fail('تعذر تحديث سجل التدقيق',e));
5416:    if(tab==='license'&&state.platformOwner)loadLicenseSettings();
5417:    if(tab==='clients'&&state.platformOwner)loadClients();
5418:    if(tab==='roles'){renderRoles();loadRoleCatalog().catch(e=>fail('تعذر تحميل دليل الأدوار',e));}
5419:    if(tab==='members')renderMembers();
5420:    if(tab==='teams')loadTeams().catch(e=>fail('تعذر تحميل فرق العمل',e));
5421:    if(tab==='products')switchCatalogView(state.catalogView||'global');
5422:   }));
5423:   const ownerOperationsTools=$('ownerOperationsTools');
5424:   ownerOperationsTools?.addEventListener('toggle',()=>{
5425:    if(ownerOperationsTools.open&&state.platformOwner)
5426:     loadOwnerCockpit().catch(e=>fail('تعذر تحميل سجل العد والفروقات',e));
5427:   });
5428:  $('refreshBtn').onclick=async()=>{try{await loadProjects();notify('تم تحديث البيانات من قاعدة CountFlow');}catch(e){fail('تعذر التحديث',e);}};
5429:  $('logoutBtn').onclick=async()=>{stopGlobalRealtime();await db.auth.signOut({scope:'local'});state.user=null;state.project=null;showLogin();};
5430: 
5431:  const buttonIconRules=[
5432:   [/خروج/,'right-from-bracket'],[/دخول/,'right-to-bracket'],[/إزالة|حذف|إخراج/,'trash-can'],
5433:   [/إلغاء/,'xmark'],[/تحديث|إعادة تحميل/,'arrows-rotate'],[/تصدير|تسليم رصيد/,'file-export'],
5434:   [/استيراد|قراءة الملف|رفع/,'file-import'],[/بحث|تطبيق الفلاتر/,'filter'],
5435:   [/معاينة|فتح|عرض|تفاصيل|مراجعة/,'eye'],[/بدء|تشغيل/,'play'],[/إيقاف/,'pause'],
5436:   [/استئناف/,'rotate'],[/اعتماد|قبول|حفظ|حل التنبيه|إقرار/,'check'],
5437:   [/كلمة المرور/,'key'],[/إعادة العد|إعادة/,'rotate'],[/تجاوز/,'triangle-exclamation'],
5438:   [/التالي/,'chevron-left'],[/السابق/,'chevron-right'],[/طباعة/,'print'],
5439:   [/إضافة|إنشاء/,'plus'],[/إسناد|الفريق|المستخدم/,'users'],[/جلسة|العملية|التكليف/,'clipboard-list'],
5440:   [/صورة/,'image'],[/تفعيل/,'toggle-on'],[/دور/,'user-shield']
5441:  ];
5442:  function decorateButtons(root=document){
5443:   const buttons=root?.matches?.('button')?[root]:Array.from(root?.querySelectorAll?.('button')||[]);
5444:   for(const button of buttons){
5445:    if(button.dataset.iconDecorated==='true')continue;
5446:    const label=(button.textContent||'').replace(/\s+/g,' ').trim();
5447:    const iconName=button.dataset.icon||(buttonIconRules.find(([pattern])=>pattern.test(label))||[])[1]||'circle-dot';
5448:    const icon=document.createElement('i');icon.className='fa-solid fa-'+iconName+' cf-button-icon';icon.setAttribute('aria-hidden','true');
5449:    button.prepend(icon);button.classList.add('has-icon');button.dataset.iconDecorated='true';
5450:   }
5451:  }
5452:  decorateButtons(document);
5453:  if(window.MutationObserver){
5454:   const buttonIconObserver=new MutationObserver(records=>{for(const record of records)for(const node of record.addedNodes)if(node.nodeType===1||node.nodeType===11)decorateButtons(node);});
5455:   buttonIconObserver.observe(document.body,{childList:true,subtree:true});
5456:  }
5457: 
5458:  db.auth.onAuthStateChange((event,session)=>{if(event==='SIGNED_OUT'){stopGlobalRealtime();state.user=null;state.project=null;showLogin();}});
5459:  db.auth.getSession().then(({data,error})=>{if(error)throw error;if(!data.session)return;bootstrap().catch(e=>{console.error('[CountFlow Admin] bootstrap failed',e);if(state.user){showApp();fail('تعذر تحميل بعض بيانات النظام. تم الاحتفاظ بجلسة الدخول؛ أعد المحاولة من القسم المطلوب.',e);}else showLogin(friendlyErrorMessage(e));});}).catch(e=>{console.error('[CountFlow Admin] session restore failed',e);if(state.user){showApp();fail('تعذر استعادة بعض بيانات النظام. تم الاحتفاظ بجلسة الدخول؛ أعد المحاولة.',e);}else showLogin(friendlyErrorMessage(e));});
5460: })();
5461: </script>
5462: </body></html>
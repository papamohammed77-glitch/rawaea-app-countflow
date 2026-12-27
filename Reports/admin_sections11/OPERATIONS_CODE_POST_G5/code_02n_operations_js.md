# Operations filters, details, KPI and Preview event bindings

**Source:** `countflow-admin.html` — lines 6436–6509.

```javascript
006436 |  ['operationTypeFilter','operationFrom','operationTo'].forEach(id=>$(id).addEventListener('change',()=>{state.operationOverviewSessionIds=null;state.operationPage=1;renderGlobalOperations();}));
006437 |  $('resetOperationFilters').onclick=()=>{state.operationOverviewSessionIds=null;['operationSearch','operationStatus','operationTypeFilter','operationFrom','operationTo'].forEach(id=>$(id).value='');state.operationPage=1;renderGlobalOperations();};
006438 |  $('operationSearch').addEventListener('input',()=>{state.operationOverviewSessionIds=null;state.operationPage=1;renderGlobalOperations();});
006439 |  $('operationStatus').addEventListener('change',()=>{state.operationOverviewSessionIds=null;state.operationPage=1;renderGlobalOperations();});
006440 |  function closeOperationDetailModal(){
006441 |   const modal=$('operationDetailModal');if(!modal||modal.classList.contains('hidden'))return;
006442 |   state.operationRecentRequestToken++;state.operationMemberKpisRequestToken++;closeOperationTeamKpiModal();
006443 |   state.selectedSession=null;state.workflowSessionId=null;state.workflowData=null;
006444 |   $('sessionWorkflowPanel').classList.add('hidden');modal.classList.add('hidden');modal.setAttribute('aria-hidden','true');
006445 |  }
006446 |  $('operationDetailClose').onclick=closeOperationDetailModal;
006447 |  $('operationDetailModal').addEventListener('click',event=>{if(event.target===$('operationDetailModal'))closeOperationDetailModal();});
006448 |  document.addEventListener('keydown',event=>{if(event.key==='Escape'&&!$('operationDetailModal').classList.contains('hidden'))closeOperationDetailModal();});
006449 |  $('operationTeamKpiOpen').onclick=()=>openOperationTeamKpiModal().catch(error=>fail('تعذر تحميل مؤشرات الفريق',error));
006450 |   $('closeOperationTeamKpiModal').onclick=closeOperationTeamKpiModal;
006451 |   $('operationTeamKpiModal').addEventListener('click',event=>{if(event.target===$('operationTeamKpiModal'))closeOperationTeamKpiModal();});
006452 |   document.addEventListener('keydown',event=>{if(event.key==='Escape'&&!$('operationTeamKpiModal').classList.contains('hidden'))closeOperationTeamKpiModal();});
006453 |   $('operationEditAssignmentOpen').onclick=()=>{
006454 |   const session=state.selectedSession;if(!session)return;
006455 |   closeOperationDetailModal();
006456 |   openOperationEdit(session.id).catch(error=>fail('تعذر فتح إدارة إسناد العملية',error));
006457 |  };
006458 |  $('refreshOperationRecent').onclick=()=>loadOperationRecentEntries().catch(e=>fail('تعذر تحديث سجل العد',e));
006459 |  $('operationEntriesPrev').onclick=()=>{if(state.operationEntryPage>0){state.operationEntryPage--;loadOperationRecentEntries().catch(e=>fail('تعذر تحميل صفحة الأصناف',e));}};
006460 |  $('operationEntriesNext').onclick=()=>{state.operationEntryPage++;loadOperationRecentEntries().catch(e=>fail('تعذر تحميل صفحة الأصناف',e));};
006461 |  
006462 |  
006463 |  $('previewOperation').onclick=previewOperation;
006464 | 
006465 |   $('operationPreviewBack').onclick=async()=>{stopOperationPreviewPolling();await stopOperationPreviewScanner();activateTab('operations');loadGlobalOperations().catch(error=>console.warn('[CountFlow Preview] list refresh failed',error));};
006466 | 
006467 |   $('operationEditBack').onclick=()=>{state.operationEditSession=null;activateTab('operations');};
006468 |   $('operationEditCancel').onclick=()=>{state.operationEditSession=null;activateTab('operations');};
006469 |   $('operationEditForm').addEventListener('submit',saveOperationEdit);
006470 |   $('operationEditSupervisorSearch').addEventListener('input',operationEditRenderAllSmartPickers);
006471 |   $('operationEditTeamsSearch').addEventListener('input',operationEditRenderAllSmartPickers);
006472 |   $('operationEditCountersSearch').addEventListener('input',operationEditRenderAllSmartPickers);
006473 |   $('operationEditDelete').onclick=deleteOperationEdit;
006474 |   $('operationPreviewCamera').onclick=()=>{if(state.operationPreviewScannerActive)stopOperationPreviewScanner();else startOperationPreviewScanner();};
006475 |   $('operationPreviewCameraStop').onclick=stopOperationPreviewScanner;
006476 |   $('operationPreviewBranch').addEventListener('change',()=>{state.operationPreviewBranchId=$('operationPreviewBranch').value;state.operationPreviewShelfId='';state.operationPreviewPage=0;renderOperationPreviewTree();loadOperationPreviewRows(false).catch(error=>fail('تعذر تصفية الفرع',error));});
006477 |   $('operationPreviewTree').addEventListener('click',event=>{
006478 |    const button=event.target.closest('[data-preview-location]');if(!button)return;const id=button.dataset.previewLocation,kind=button.dataset.previewKind;
006479 |    if(kind==='branch'){state.operationPreviewBranchId=id;state.operationPreviewShelfId='';$('operationPreviewBranch').value=id;}
006480 |    else{const branch=operationPreviewFindBranch(id);state.operationPreviewBranchId=branch?.id||'';state.operationPreviewShelfId=id;$('operationPreviewBranch').value=state.operationPreviewBranchId;}
006481 |    state.operationPreviewPage=0;renderOperationPreviewTree();loadOperationPreviewRows(false).catch(error=>fail('تعذر تصفية الموقع',error));
006482 |   });
006483 |   $('operationPreviewStatus').addEventListener('change',()=>{state.operationPreviewPage=0;loadOperationPreviewRows(false).catch(error=>fail('تعذر تصفية حالة الأصناف',error));});
006484 |   $('operationPreviewSearch').addEventListener('input',()=>{if(state.operationPreviewSearchTimer)clearTimeout(state.operationPreviewSearchTimer);state.operationPreviewSearchTimer=setTimeout(()=>{state.operationPreviewPage=0;loadOperationPreviewRows(false).catch(error=>fail('تعذر البحث عن الصنف',error));},260);});
006485 |   $('operationPreviewPrev').onclick=()=>{if(state.operationPreviewPage>0){state.operationPreviewPage--;loadOperationPreviewRows(false).catch(error=>fail('تعذر تحميل الصفحة السابقة',error));}};
006486 |   $('operationPreviewNext').onclick=()=>{state.operationPreviewPage++;loadOperationPreviewRows(false).catch(error=>fail('تعذر تحميل الصفحة التالية',error));};
006487 |   $('operationPreviewCloseSession').onclick=()=>completeOperationPreviewSession().catch(error=>fail('تعذر إغلاق الجلسة',error));
006488 |   $('operationPreviewExcel').onclick=()=>{const s=state.allSessions?.find(row=>row.id===state.operationPreviewSessionId)||state.selectedSession;if(s?.status!=='completed')return notify('تصدير Excel متاح بعد اكتمال إغلاق الجلسة.',true);$('operationPreviewExcelModal').classList.remove('hidden');$('operationPreviewExcelModal').setAttribute('aria-hidden','false');};
006489 |   $('operationPreviewExcelClose').onclick=closeOperationPreviewExcelModal;$('operationPreviewExcelCancel').onclick=closeOperationPreviewExcelModal;
006490 |   $('operationPreviewExcelDownload').onclick=async()=>{const s=state.allSessions?.find(row=>row.id===state.operationPreviewSessionId)||state.selectedSession;if(!s||s.status!=='completed')return notify('لا يمكن تنزيل Excel قبل اكتمال الجلسة.',true);state.selectedSession=s;closeOperationPreviewExcelModal();await downloadOperationExport('xlsx','full');};
006491 |   document.addEventListener('visibilitychange',()=>{if(document.hidden)stopOperationPreviewScanner();});
006492 |   window.addEventListener('pagehide',()=>{stopOperationPreviewPolling();stopOperationPreviewScanner();});
006493 |  $('exportOperationXlsx').onclick=()=>downloadOperationExport('xlsx');
006494 |  $('exportClientBalance').onclick=()=>{if(!state.selectedSession||state.selectedSession.status!=='completed')return notify('تصدير نتائج العميل متاح بعد إغلاق المهمة واعتماد التسوية.',true);downloadOperationExport('xlsx','client_balance');};
006495 |  $('exportOperationCsv').onclick=()=>downloadOperationExport('csv');
006496 | 
006497 |  document.addEventListener('visibilitychange',()=>{if(!document.hidden&&state.user)loadGlobalOperations().catch(e=>console.warn('[CountFlow Admin] visibility refresh failed',e));});
006498 |  $('teamForm').addEventListener('submit',createTeamFromForm);
006499 |  $('teamAddMembers').addEventListener('click',addMembersToTeam);
006500 |  $('teamDetailClose').addEventListener('click',()=>{$('teamDetailPanel').classList.add('hidden');state.teamSelectedId=null;});
006501 |  $('teamsRefresh').addEventListener('click',()=>loadTeams().then(()=>notify('تم تحديث فرق العمل')).catch(e=>fail('تعذر تحديث الفرق',e)));
006502 |  $('teamProjectFilter').addEventListener('change',()=>loadTeams().catch(e=>fail('تعذر تصفية الفرق',e)));
006503 |  $('teamStatusFilter').addEventListener('change',renderTeams);
006504 |  $('teamSearch').addEventListener('input',renderTeams);
006505 |  $('teamProject').addEventListener('change',()=>{const project=state.projects.find(p=>p.id===$('teamProject').value);if(project)state.project=project;});
006506 |  $('memberForm').addEventListener('submit',async e=>{
006507 |   e.preventDefault();
006508 |   const targetProjectId=$('memberCreateProject').value||null;
006509 |   const targetProject=targetProjectId?memberCreationProjects().find(p=>p.id===targetProjectId):null;
```

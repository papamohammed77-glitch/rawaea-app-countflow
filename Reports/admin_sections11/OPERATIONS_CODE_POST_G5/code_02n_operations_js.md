# Operations filters, details, KPI and Preview event bindings

**Source:** `countflow-admin.html` — lines 6435–6505.

```javascript
006435 |  ['operationTypeFilter','operationFrom','operationTo'].forEach(id=>$(id).addEventListener('change',()=>{state.operationOverviewSessionIds=null;state.operationPage=1;renderGlobalOperations();}));
006436 |  $('resetOperationFilters').onclick=()=>{state.operationOverviewSessionIds=null;['operationSearch','operationStatus','operationTypeFilter','operationFrom','operationTo'].forEach(id=>$(id).value='');state.operationPage=1;renderGlobalOperations();};
006437 |  $('operationSearch').addEventListener('input',()=>{state.operationOverviewSessionIds=null;state.operationPage=1;renderGlobalOperations();});
006438 |  $('operationStatus').addEventListener('change',()=>{state.operationOverviewSessionIds=null;state.operationPage=1;renderGlobalOperations();});
006439 |  function closeOperationDetailModal(){
006440 |   const modal=$('operationDetailModal');if(!modal||modal.classList.contains('hidden'))return;
006441 |   state.operationRecentRequestToken++;state.operationMemberKpisRequestToken++;closeOperationTeamKpiModal();
006442 |   state.selectedSession=null;state.workflowSessionId=null;state.workflowData=null;
006443 |   $('sessionWorkflowPanel').classList.add('hidden');modal.classList.add('hidden');modal.setAttribute('aria-hidden','true');
006444 |  }
006445 |  $('operationDetailClose').onclick=closeOperationDetailModal;
006446 |  $('operationDetailModal').addEventListener('click',event=>{if(event.target===$('operationDetailModal'))closeOperationDetailModal();});
006447 |  document.addEventListener('keydown',event=>{if(event.key==='Escape'&&!$('operationDetailModal').classList.contains('hidden'))closeOperationDetailModal();});
006448 |  $('operationTeamKpiOpen').onclick=()=>openOperationTeamKpiModal().catch(error=>fail('تعذر تحميل مؤشرات الفريق',error));
006449 |   $('operationEditAssignmentOpen').onclick=()=>{
006450 |   const session=state.selectedSession;if(!session)return;
006451 |   closeOperationDetailModal();
006452 |   openOperationEdit(session.id).catch(error=>fail('تعذر فتح إدارة إسناد العملية',error));
006453 |  };
006454 |  $('refreshOperationRecent').onclick=()=>loadOperationRecentEntries().catch(e=>fail('تعذر تحديث سجل العد',e));
006455 |  $('operationEntriesPrev').onclick=()=>{if(state.operationEntryPage>0){state.operationEntryPage--;loadOperationRecentEntries().catch(e=>fail('تعذر تحميل صفحة الأصناف',e));}};
006456 |  $('operationEntriesNext').onclick=()=>{state.operationEntryPage++;loadOperationRecentEntries().catch(e=>fail('تعذر تحميل صفحة الأصناف',e));};
006457 |  
006458 |  
006459 |  $('previewOperation').onclick=previewOperation;
006460 | 
006461 |   $('operationPreviewBack').onclick=async()=>{stopOperationPreviewPolling();await stopOperationPreviewScanner();activateTab('operations');loadGlobalOperations().catch(error=>console.warn('[CountFlow Preview] list refresh failed',error));};
006462 | 
006463 |   $('operationEditBack').onclick=()=>{state.operationEditSession=null;activateTab('operations');};
006464 |   $('operationEditCancel').onclick=()=>{state.operationEditSession=null;activateTab('operations');};
006465 |   $('operationEditForm').addEventListener('submit',saveOperationEdit);
006466 |   $('operationEditSupervisorSearch').addEventListener('input',operationEditRenderAllSmartPickers);
006467 |   $('operationEditTeamsSearch').addEventListener('input',operationEditRenderAllSmartPickers);
006468 |   $('operationEditCountersSearch').addEventListener('input',operationEditRenderAllSmartPickers);
006469 |   $('operationEditDelete').onclick=deleteOperationEdit;
006470 |   $('operationPreviewCamera').onclick=()=>{if(state.operationPreviewScannerActive)stopOperationPreviewScanner();else startOperationPreviewScanner();};
006471 |   $('operationPreviewCameraStop').onclick=stopOperationPreviewScanner;
006472 |   $('operationPreviewBranch').addEventListener('change',()=>{state.operationPreviewBranchId=$('operationPreviewBranch').value;state.operationPreviewShelfId='';state.operationPreviewPage=0;renderOperationPreviewTree();loadOperationPreviewRows(false).catch(error=>fail('تعذر تصفية الفرع',error));});
006473 |   $('operationPreviewTree').addEventListener('click',event=>{
006474 |    const button=event.target.closest('[data-preview-location]');if(!button)return;const id=button.dataset.previewLocation,kind=button.dataset.previewKind;
006475 |    if(kind==='branch'){state.operationPreviewBranchId=id;state.operationPreviewShelfId='';$('operationPreviewBranch').value=id;}
006476 |    else{const branch=operationPreviewFindBranch(id);state.operationPreviewBranchId=branch?.id||'';state.operationPreviewShelfId=id;$('operationPreviewBranch').value=state.operationPreviewBranchId;}
006477 |    state.operationPreviewPage=0;renderOperationPreviewTree();loadOperationPreviewRows(false).catch(error=>fail('تعذر تصفية الموقع',error));
006478 |   });
006479 |   $('operationPreviewStatus').addEventListener('change',()=>{state.operationPreviewPage=0;loadOperationPreviewRows(false).catch(error=>fail('تعذر تصفية حالة الأصناف',error));});
006480 |   $('operationPreviewSearch').addEventListener('input',()=>{if(state.operationPreviewSearchTimer)clearTimeout(state.operationPreviewSearchTimer);state.operationPreviewSearchTimer=setTimeout(()=>{state.operationPreviewPage=0;loadOperationPreviewRows(false).catch(error=>fail('تعذر البحث عن الصنف',error));},260);});
006481 |   $('operationPreviewPrev').onclick=()=>{if(state.operationPreviewPage>0){state.operationPreviewPage--;loadOperationPreviewRows(false).catch(error=>fail('تعذر تحميل الصفحة السابقة',error));}};
006482 |   $('operationPreviewNext').onclick=()=>{state.operationPreviewPage++;loadOperationPreviewRows(false).catch(error=>fail('تعذر تحميل الصفحة التالية',error));};
006483 |   $('operationPreviewCloseSession').onclick=()=>completeOperationPreviewSession().catch(error=>fail('تعذر إغلاق الجلسة',error));
006484 |   $('operationPreviewExcel').onclick=()=>{const s=state.allSessions?.find(row=>row.id===state.operationPreviewSessionId)||state.selectedSession;if(s?.status!=='completed')return notify('تصدير Excel متاح بعد اكتمال إغلاق الجلسة.',true);$('operationPreviewExcelModal').classList.remove('hidden');$('operationPreviewExcelModal').setAttribute('aria-hidden','false');};
006485 |   $('operationPreviewExcelClose').onclick=closeOperationPreviewExcelModal;$('operationPreviewExcelCancel').onclick=closeOperationPreviewExcelModal;
006486 |   $('operationPreviewExcelDownload').onclick=async()=>{const s=state.allSessions?.find(row=>row.id===state.operationPreviewSessionId)||state.selectedSession;if(!s||s.status!=='completed')return notify('لا يمكن تنزيل Excel قبل اكتمال الجلسة.',true);state.selectedSession=s;closeOperationPreviewExcelModal();await downloadOperationExport('xlsx','full');};
006487 |   document.addEventListener('visibilitychange',()=>{if(document.hidden)stopOperationPreviewScanner();});
006488 |   window.addEventListener('pagehide',()=>{stopOperationPreviewPolling();stopOperationPreviewScanner();});
006489 |  $('exportOperationXlsx').onclick=()=>downloadOperationExport('xlsx');
006490 |  $('exportClientBalance').onclick=()=>{if(!state.selectedSession||state.selectedSession.status!=='completed')return notify('تصدير نتائج العميل متاح بعد إغلاق المهمة واعتماد التسوية.',true);downloadOperationExport('xlsx','client_balance');};
006491 |  $('exportOperationCsv').onclick=()=>downloadOperationExport('csv');
006492 | 
006493 |  document.addEventListener('visibilitychange',()=>{if(!document.hidden&&state.user)loadGlobalOperations().catch(e=>console.warn('[CountFlow Admin] visibility refresh failed',e));});
006494 |  $('teamForm').addEventListener('submit',createTeamFromForm);
006495 |  $('teamAddMembers').addEventListener('click',addMembersToTeam);
006496 |  $('teamDetailClose').addEventListener('click',()=>{$('teamDetailPanel').classList.add('hidden');state.teamSelectedId=null;});
006497 |  $('teamsRefresh').addEventListener('click',()=>loadTeams().then(()=>notify('تم تحديث فرق العمل')).catch(e=>fail('تعذر تحديث الفرق',e)));
006498 |  $('teamProjectFilter').addEventListener('change',()=>loadTeams().catch(e=>fail('تعذر تصفية الفرق',e)));
006499 |  $('teamStatusFilter').addEventListener('change',renderTeams);
006500 |  $('teamSearch').addEventListener('input',renderTeams);
006501 |  $('teamProject').addEventListener('change',()=>{const project=state.projects.find(p=>p.id===$('teamProject').value);if(project)state.project=project;});
006502 |  $('memberForm').addEventListener('submit',async e=>{
006503 |   e.preventDefault();
006504 |   const targetProjectId=$('memberCreateProject').value||null;
006505 |   const targetProject=targetProjectId?memberCreationProjects().find(p=>p.id===targetProjectId):null;
```

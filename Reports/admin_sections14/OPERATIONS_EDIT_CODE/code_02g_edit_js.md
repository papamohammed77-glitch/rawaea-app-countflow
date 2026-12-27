# JavaScript — Edit preview and event bindings

## Preview action tied to Edit header
Source: `countflow-admin.html:3930-3940`

```javascript
async function openOperationPreview(sessionId){
  let session=(state.allSessions||[]).find(row=>row.id===sessionId)||(state.sessions||[]).find(row=>row.id===sessionId);
  if(!session)return notify('لم تعد العملية موجودة ضمن نطاق الحساب.',true);
  const project=(state.projects||[]).find(row=>row.id===session.project_id);if(!project)return notify('مساحة بيانات العملية غير متاحة لهذا الحساب.',true);
  if(state.project?.id!==project.id){state.project=project;if($('projectPicker'))$('projectPicker').value=project.id;await loadProjectData();}
  session=(state.allSessions||[]).find(row=>row.id===sessionId)||(state.sessions||[]).find(row=>row.id===sessionId)||session;
  state.selectedSession=session;state.operationPreviewSessionId=sessionId;state.operationPreviewPage=0;state.operationPreviewBranchId='';state.operationPreviewShelfId='';state.operationPreviewExpanded.clear();
  $('operationPreviewSearch').value='';$('operationPreviewStatus').value='all';activateTab('operation-preview');
  await loadOperationPreviewLocations();await loadOperationPreviewRows(false);startOperationPreviewPolling();
 }
 async function completeOperationPreviewSession(){
```

## KPI/Edit mode/assignment/form/delete event bindings
Source: `countflow-admin.html:6359-6376`

```javascript
 $('operationTeamKpiOpen').onclick=()=>openOperationTeamKpiModal().catch(error=>fail('تعذر تحميل مؤشرات الفريق',error));
   $('closeOperationTeamKpiModal').onclick=closeOperationTeamKpiModal;
   $('operationTeamKpiModal').addEventListener('click',event=>{if(event.target===$('operationTeamKpiModal'))closeOperationTeamKpiModal();});
   document.addEventListener('keydown',event=>{if(event.key==='Escape'&&!$('operationTeamKpiModal').classList.contains('hidden'))closeOperationTeamKpiModal();});
   $('operationPreviewBack').onclick=async()=>{stopOperationPreviewPolling();await stopOperationPreviewScanner();activateTab('operations');loadGlobalOperations().catch(error=>console.warn('[CountFlow Preview] list refresh failed',error));};

  $('operationEditBack').onclick=()=>{state.operationEditSession=null;state.selectedSession=null;state.workflowSessionId=null;state.workflowData=null;closeOperationTeamKpiModal();activateTab('operations');};
  $('operationEditCancel').onclick=()=>{state.operationEditSession=null;state.selectedSession=null;state.workflowSessionId=null;state.workflowData=null;closeOperationTeamKpiModal();activateTab('operations');};
  $('operationEditMode').onclick=()=>operationEditSetMode(true);
   $('operationEditCancelMode').onclick=()=>{$('operationEditBack').click();};
   $('operationEditUnifiedCounterSearch').addEventListener('input',()=>operationEditRenderCounterCandidates('operationEditUnifiedCounterResults','operationEditUnifiedCounterSearch','unified-add'));
   $('operationEditSwitchSearch').addEventListener('input',()=>operationEditRenderCounterCandidates('operationEditSwitchResults','operationEditSwitchSearch','unified-switch',state.operationEditSwitchMemberId));
   $('operationEditAddCounter').onclick=operationEditOpenAddCounter;
   $('operationEditSwitchCancel').onclick=()=>{$('operationEditSwitchPanel').classList.add('hidden');state.operationEditSwitchMemberId=null;};
   $('operationEditForm').addEventListener('submit',saveOperationEdit);
  $('operationEditSupervisorSearch').addEventListener('input',operationEditRenderAllSmartPickers);
  $('operationEditTeamsSearch').addEventListener('input',operationEditRenderAllSmartPickers);
  $('operationEditDelete').onclick=deleteOperationEdit;
```

## Export button bindings
Source: `countflow-admin.html:6396-6398`

```javascript
 $('exportOperationXlsx').onclick=()=>downloadOperationExport('xlsx');
 $('exportClientBalance').onclick=()=>{if(!state.selectedSession||state.selectedSession.status!=='completed')return notify('تصدير نتائج العميل متاح بعد إغلاق المهمة واعتماد التسوية.',true);downloadOperationExport('xlsx','client_balance');};
 $('exportOperationCsv').onclick=()=>downloadOperationExport('csv');
```

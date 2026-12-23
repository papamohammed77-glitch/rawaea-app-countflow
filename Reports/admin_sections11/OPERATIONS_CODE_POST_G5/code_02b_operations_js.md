# Operations-specific shared state initialization

**Source:** `countflow-admin.html` — lines 1192–1208.

```javascript
001192 |  Object.assign(state,{
001193 |   operationPreviewSessionId:null,operationPreviewStatus:'',operationPreviewPage:0,operationPreviewLimit:500,
001194 |   operationPreviewRows:[],operationPreviewTotalRows:new Map(),operationPreviewExpanded:new Set(),
001195 |   operationPreviewLocations:[],operationPreviewBranchId:'',operationPreviewShelfId:'',
001196 |   operationPreviewSort:'product_name',operationPreviewSortAsc:true,operationPreviewPollTimer:null,operationPreviewPollBusy:false,
001197 |   operationPreviewSearchTimer:null,operationPreviewScannerActive:false,operationPreviewScannerFrame:null,
001198 |   operationPreviewScannerStream:null,operationPreviewHtml5Scanner:null,operationPreviewCameraDetector:null
001199 |  });
001200 |  
001201 |  Object.assign(state,{operationEditSession:null,operationEditCurrentTeams:new Set(),operationEditCurrentMembers:new Set(),operationEditCurrentManualMembers:new Set(),operationEditTeamSnapshot:new Set(),operationEditMemberSnapshot:new Set()});
001202 | const TAB_PRIMARY_FOR_VIEW=Object.freeze({
001203 |    overview:'overview',audit:'overview',license:'overview',
001204 |    clients:'clients',
001205 |    operations:'operations','operation-preview':'operations','operation-edit':'operations',
001206 |    products:'products',
001207 |    members:'members',
001208 |    teams:'members',
```

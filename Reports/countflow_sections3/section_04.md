# Section 4: Session Activation, Membership & Assigned Location Loading

**Line Range:** Lines 901 to 1200 (Total: 300 lines)
**Purpose:** Handles assigned-session activation, membership checks, boot flow, and loading only the locations permitted to the current counter.
**Contents:**
- HTML/CSS classes: `.loc-chip`, `.loc-empty`
- JavaScript functions: `openAssignedSession()`, `returnToToday()`, `loadAssignedSessionsForCurrentMember()`, `renderOperationSwitcher()`, `activateAssignedSession()`, `activateMembership()`, `showCounterBootFailure()`, `boot()`, `renderLocationNavigation()`, `handleLocationNavClick()`
- Supabase RPC calls: `count_my_project_app_memberships`, `count_get_assignment_scope`

---

## Verbatim Code

`````text
901: }
902: async function openAssignedSession(sessionId){
903:  const item=(assignedSessions||[]).find(row=>row.id===sessionId);
904:  if(!item){toast('لم يعد هذا التكليف متاحاً. حدّث قائمة عمليات اليوم.',true);return}
905:  if(item.status==='planned'){toast('هذه العملية مجدولة وتنتظر بدء المشرف.',true);return}
906:  if(!['active','paused','review'].includes(item.status)){toast('حالة العملية لا تسمح بفتحها حالياً.',true);return}
907:  await activateAssignedSession(item);
908: }
909: async function returnToToday(message){
910:  if(session){
911:   try{await persistCounterDraft(localPaused)}catch(error){console.warn('Counter draft preservation before Today navigation failed',error)}
912:   if(['active','paused'].includes(session.status)){
913:    try{await touchPresence('idle')}catch(error){console.warn('Counter presence idle update failed',error)}
914:   }
915:  }
916:  cameraStop('تم إيقاف الكاميرا عند العودة إلى قائمة العمليات.');
917:  resetShelfPhotoDraft();
918:  session=null;product=null;scannedProductCode=null;productLocationId=null;activeRecountTask=null;deviceReady=false;localPaused=false;
919:  clearCounterExpectedBalance();expectedSnapshot=null;expectedRequestSeq++;
920:  paintCounterTab('today');
921:  $('projectSwitch').classList.toggle('hidden',availableMemberships.length<2);$('projectSwitch').disabled=false;
922:  $('sessionName').textContent='لا توجد عملية محددة';$('sessionStatus').textContent='لم يتم اختيار عملية';$('workbenchOperationLabel').textContent='';
923:  updateCounterSaveState();updateShelfCameraAvailability();renderTodayView(message);
924: }
925: 
926: async function loadAssignedSessionsForCurrentMember(){
927:  if(!member?.id||!project?.id)return [];
928:  const assignments=[];
929:  for(let offset=0;offset<20000;offset+=1000){
930:   const {data,error}=await sb.from('count_assignments').select('session_id,status,location_id').eq('project_id',project.id).eq('member_id',member.id).in('status',['assigned','active']).range(offset,offset+999);
931:   if(error)throw error;assignments.push(...(data||[]));if((data||[]).length<1000)break;
932:  }
933:  const ids=[...new Set(assignments.map(x=>x.session_id).filter(Boolean))];if(!ids.length)return [];
934:  const sessions=[];
935:  for(let offset=0;offset<ids.length;offset+=100){
936:   const {data,error}=await sb.from('count_sessions').select('id,project_id,name,status,started_at,closed_at,created_at,updated_at,operation_code,operation_type,planned_start_at,planned_end_at,schedule_timezone,branch_location_id,site_location_id,sync_barrier_version,queue_barrier_action,queue_barrier_run_id,queue_barrier_requested_at,show_expected_quantity').eq('project_id',project.id).in('id',ids.slice(offset,offset+100)).in('status',['planned','active','paused','review']);
937:   if(error)throw error;sessions.push(...(data||[]));
938:  }
939:  return sessions.sort((a,b)=>String(a.planned_start_at||'9999').localeCompare(String(b.planned_start_at||'9999'))||String(a.id).localeCompare(String(b.id)));
940: }
941: function renderOperationSwitcher(){
942:  const wrap=$('operationSwitchWrap'),select=$('operationSwitch');
943:  if(wrap)wrap.classList.add('hidden');
944:  if(select){select.innerHTML='';select.disabled=true}
945: }
946: async function activateAssignedSession(next){
947:  if(!next){await returnToToday();return}
948:  if(next.status==='planned'){toast('هذه العملية مجدولة وتنتظر بدء المشرف.',true);return}
949:  if(session?.id&&session.id!==(next?.id||null))await persistCounterDraft(localPaused);
950:  cameraStop();resetShelfPhotoDraft();pendingSiteIntakeId=null;pendingShelfIntakeId=null;pendingIntakeDraft=null;session=next;myLogRows=[];myLogProducts={};myLogImageUrls={};myLogLoadedFor=null;localPaused=false;product=null;scannedProductCode=null;productLocationId=null;activeRecountTask=null;
951:  deviceReady=false;clearCounterExpectedBalance();expectedSnapshot=null;
952:  paintCounterTab('count');$('projectSwitch').classList.add('hidden');$('projectSwitchLabel').classList.add('hidden');$('workbenchOperationLabel').textContent=next.name||'عملية جرد';
953:  $('productInfo').classList.add('hidden');$('emptyProduct').classList.remove('hidden');$('saveBtn').textContent='تسجيل الكمية ومتابعة الصنف التالي';$('quantity').value='1';$('note').value='';$('evidenceFile').value='';
954:  $('sessionName').textContent=session?.name||'لا توجد عملية جرد مسندة إليك حالياً';$('sessionStatus').textContent=session?counterSessionStatusLabel(session.status):'بانتظار الإسناد';
955:  updateCounterSaveState();
956:  if(!session){await returnToToday();return}
957:  if(session.status==='planned'){await returnToToday('العملية مجدولة وتنتظر بدء المشرف.');return}
958:  const locationScopeReady=await loadLocations();await restoreCounterDraft();
959:  $('assignmentHint').textContent='—';$('saveBtn').disabled=session.status!=='active'||member.status!=='active';
960:  let ok=false;
961:  if(['active','paused'].includes(session.status)){ok=await touchPresence('online');if(ok){if(session.status==='active')await loadCounterExpectedBalance();await loadHistory()}}
962:  else if(session.status==='review')await loadHistory();
963:  if(session.status!=='review'){await queueCount();if(session.status==='active')await syncQueue()}
964:  if(session.status==='active'&&member.status==='active'&&ok&&locationScopeReady&&!localPaused)$('saveBtn').disabled=false;
965:  await loadRecountTasks();updateCounterSaveState();updateShelfCameraAvailability();
966: }
967: async function activateMembership(m){
968:  if(memberChannel){await sb.removeChannel(memberChannel);memberChannel=null}
969:  if(session&&session.id)await persistCounterDraft(localPaused).catch(error=>console.warn('Counter draft preservation during membership switch failed',error));
970:  resetShelfPhotoDraft();member=m;project={id:m.project_id};
971:  if(!project.id){toast('تعذر تحديد ملف التكليف المرتبط بالحساب.',true);return}
972:  deviceId=bindDeviceIdentity(member,project);session=null;assignedSessions=[];localPaused=false;productLocationId=null;
973:  myLogRows=[];myLogProducts={};myLogImageUrls={};myLogLoadedFor=null;
974:  clearCounterExpectedBalance();fastMode=true;updateCounterFastScanUI();activeRecountTask=null;product=null;scannedProductCode=null;deviceReady=false;
975:  $('productInfo').classList.add('hidden');$('emptyProduct').classList.remove('hidden');$('saveBtn').textContent='تسجيل الكمية ومتابعة الصنف التالي';
976:  $('projectSwitch').value=m.id;$('projectSwitch').classList.toggle('hidden',availableMemberships.length<2);
977:  $('projectSwitchLabel').classList.toggle('hidden',availableMemberships.length<2);
978:  showApp();
979:  try{
980:   assignedSessions=await loadAssignedSessionsForCurrentMember();renderTodayView();
981:  }catch(error){
982:   console.warn('Counter assigned operation lookup failed',error);assignedSessions=[];
983:   renderTodayView('تعذر التحقق من الإسنادات. لم نفتح أي عملية؛ أعد المحاولة بعد استقرار الاتصال.');
984:   toast('تعذر التحقق من إسنادات العمليات؛ لم يتم فتح أي عملية.',true);
985:  }
986:  renderOperationSwitcher();updateCounterSaveState();await subscribe();
987: }
988: function showCounterBootFailure(error){
989:  console.error('[CountFlow Counter] boot failed',{code:error?.code||null,message:error?.message||String(error),name:error?.name||null});
990:  $('workspace').classList.add('hidden');$('login').classList.remove('hidden');
991:  $('loginError').textContent='تعذر تشغيل تطبيق مسؤول الجرد بسبب مشكلة في التهيئة أو الاتصال. احتفظنا بجلسة الدخول ولم نسجل خروجك. أعد المحاولة، وإذا استمرت المشكلة استخدم «تبديل الحساب / تسجيل الخروج» ثم حاول مجدداً.';
992:  $('loginLogoutBtn').classList.remove('hidden');
993: }
994: async function boot(){
995:  const {data:authState,error:sessionError}=await sb.auth.getSession();
996:  if(sessionError){
997:   console.error('[CountFlow Counter] session restore failed',{message:sessionError.message||String(sessionError)});
998:   $('loginError').textContent='تعذر استعادة جلسة الدخول. تحقق من الاتصال ثم أعد المحاولة.';
999:   $('loginLogoutBtn').classList.remove('hidden');
1000:   return;
1001:  }
1002:  const s=authState?.session;
1003:  if(!s){$('loginLogoutBtn').classList.add('hidden');return;}
1004:  user=s.user;
1005:  const {data:members,error}=await sb.rpc('count_my_project_app_memberships',{p_permission_code:'app.counter.access'});
1006:  if(error){
1007:   console.error('[CountFlow Counter] membership lookup failed',{code:error.code||null,message:error.message||String(error)});
1008:   $('loginError').textContent='تم التحقق من الدخول، لكن تعذر التحقق من عضوية مسؤول الجرد حالياً. لم يتم تسجيل خروجك؛ تحقق من الاتصال وحاول مجدداً.';
1009:   $('loginLogoutBtn').classList.remove('hidden');
1010:   return;
1011:  }
1012:  const allowedMemberships=(Array.isArray(members)?members:[])
1013:   .filter(m=>m&&m.id&&m.project_id&&m.status==='active');
1014:  if(!allowedMemberships.length){
1015:   console.info('[CountFlow Counter] authenticated account has no active project membership for app.counter.access');
1016:   $('loginError').textContent='تم تسجيل الدخول بنجاح، لكن الحساب غير مرتبط بعضوية نشطة في ملف تكليف تمنحه صلاحية مسؤول الجرد. من النظام الأم افتح المستخدمين، ثم اختر «ربط بتكليف» وحدد ملف التكليف والدور المناسب. احتفظنا بجلسة الدخول؛ أعد المحاولة بعد الربط.';
1017:   $('loginLogoutBtn').classList.remove('hidden');
1018:   return;
1019:  }
1020:  // The membership RPC authorizes the user's app scope. RLS intentionally hides project
1021:  // rows from a Counter who has no operation assignment, so project metadata is not a boot dependency.
1022:  availableMemberships=allowedMemberships.map(m=>({...m,app_permission:'app.counter.access'}));
1023:  $('loginError').textContent='';
1024:  $('loginLogoutBtn').classList.add('hidden');
1025:  $('projectSwitch').innerHTML=availableMemberships.map((m,index)=>'<option value="'+m.id+'">ملف التكليف '+(index+1)+'</option>').join('');
1026:  $('projectSwitch').classList.toggle('hidden',availableMemberships.length<2);$('projectSwitchLabel').classList.toggle('hidden',availableMemberships.length<2);
1027:  $('projectSwitch').onchange=()=>{const next=availableMemberships.find(m=>m.id===$('projectSwitch').value);if(next)activateMembership(next)};
1028:  await activateMembership(availableMemberships[0]);
1029:  if(!appTimersStarted){
1030:   appTimersStarted=true;
1031:   setInterval(syncQueue,12000);
1032:   setInterval(async()=>{const ok=await touchPresence(document.hidden?'idle':'online');if(ok){await loadCounterExpectedBalance();await queueCount()}},30000);
1033:  }
1034: }
1035: function renderLocationNavigation(){const currentId=$('location')?.value||'',current=locations.find(v=>v.id===currentId);const renderChips=(items,container)=>{container.innerHTML=items.length?items.map(v=>'<button type="button" class="loc-chip '+(v.id===currentId?'active':'')+'" data-location-nav="'+v.id+'">'+esc(v.code||'')+' · '+esc(v.name)+'</button>').join(''):'<span class="loc-empty">لا توجد مواقع متاحة في هذا المستوى</span>'};if(!current){const site=counterSites.find(v=>v.id===selectedCounterSiteId);$('locBreadcrumb').textContent=site?site.name+' · اختر الرف':'لم يتم تحديد موقع';const roots=locations.filter(v=>!v.parent_id);renderChips(roots.length?roots:locations.slice(0,20),$('locSiblings'));$('locChildren').innerHTML='<span class="loc-empty">حدد رفاً لعرض المواقع الفرعية</span>';return}const byId=new Map(allLocations.map(v=>[v.id,v]));const chain=[];let node=current,seen=new Set();while(node&&!seen.has(node.id)){seen.add(node.id);chain.unshift(node);node=byId.get(node.parent_id)||null}$('locBreadcrumb').textContent=chain.map(v=>(v.code?v.code+' · ':'')+v.name).join('  /  ');const siblings=locations.filter(v=>v.parent_id===current.parent_id).sort((a,b)=>(a.sort_order||0)-(b.sort_order||0)||String(a.code).localeCompare(String(b.code)));const children=locations.filter(v=>v.parent_id===current.id).sort((a,b)=>(a.sort_order||0)-(b.sort_order||0)||String(a.code).localeCompare(String(b.code)));renderChips(siblings,$('locSiblings'));renderChips(children,$('locChildren'))}
1036: async function handleLocationNavClick(event){const button=event.target.closest('[data-location-nav]');if(!button)return;const id=button.dataset.locationNav;if(!locations.some(v=>v.id===id))return;await applyCounterLocation(id)}
1037: 
1038: function counterIsSiteLocation(row){
1039:  return ['site','branch','store','warehouse','market','hypermarket'].includes(String(row?.location_type||'').toLowerCase());
1040: }
1041: function counterIsDescendantOf(locationId,ancestorId){
1042:  if(!locationId||!ancestorId)return false;
1043:  const byId=new Map((allLocations||[]).map(row=>[row.id,row]));
1044:  let current=byId.get(locationId);const visited=new Set();
1045:  while(current&&!visited.has(current.id)){if(current.id===ancestorId)return true;visited.add(current.id);current=byId.get(current.parent_id)}
1046:  return false;
1047: }
1048: function counterScanSequenceState(siteId='',shelfId='',pendingSiteId=null,pendingShelfId=null){
1049:  if(pendingShelfId)return 2;
1050:  if(!siteId&&!pendingSiteId)return 0;
1051:  if(!shelfId)return 1;
1052:  const shelf=(locations||[]).find(row=>row.id===shelfId);
1053:  if(!shelf||counterIsSiteLocation(shelf))return 1;
1054:  if(siteId&&!counterIsDescendantOf(shelf.id,siteId))return 1;
1055:  if((allLocations||[]).some(row=>row.parent_id===shelf.id))return 1;
1056:  return 2;
1057: }
1058: function getCounterScanSequenceState(){return counterScanSequenceState(selectedCounterSiteId||$('counterSite')?.value||'',activeCounterShelfId||$('location')?.value||'',pendingSiteIntakeId,pendingShelfIntakeId)}
1059: function activeBarcodeInput(){const state=getCounterScanSequenceState();return $(state===0?'branchBarcodeInput':state===1?'shelfBarcodeInput':'itemBarcodeInput')}
1060: function counterSearchBox(stage=getCounterScanSequenceState()){return $(stage===0?'branchSearchResults':'itemSearchResults')}
1061: function counterSearchStatus(stage=getCounterScanSequenceState()){return $(stage===0?'branchSearchStatus':'itemSearchStatus')}
1062: function updateCounterScanSequenceUI(){
1063:  const state=getCounterScanSequenceState(),blocked=!session||session.status!=='active'||member?.status!=='active'||localPaused;
1064:  const branch=$('branchBarcodeInput'),shelfInput=$('shelfBarcodeInput'),item=$('itemBarcodeInput');
1065:  if(branch)branch.disabled=blocked||state!==0;if(shelfInput)shelfInput.disabled=blocked||state===0;if(item)item.disabled=blocked||state!==2;
1066:  for(const [id,disabled] of [['branchFindBtn',blocked||state!==0],['branchCameraBtn',blocked||state!==0],['shelfFindBtn',blocked||state!==1],['shelfCameraBtn',blocked||state!==1],['itemFindBtn',blocked||state!==2],['itemCameraBtn',blocked||state!==2]]){const node=$(id);if(node)node.disabled=disabled}
1067:  if(state!==0){$('branchSearchResults').classList.add('hidden');$('branchSearchStatus').classList.add('hidden')}
1068:  if(state!==2){$('itemSearchResults').classList.add('hidden');$('itemSearchStatus').classList.add('hidden')}
1069:  if($('locationScanState'))$('locationScanState').textContent=pendingShelfIntakeId?'الرف غير معروف · امسح الصنف الآن':pendingSiteIntakeId?'الفرع غير معروف · امسح الرف الآن':state===0?'امسح/اكتب الفرع أولاً':state===1?'الفرع محدد · امسح/اكتب الرف':'الفرع والرف محددان · امسح/اكتب الصنف';
1070:  const unknownBadge=$('unknownIntakeBadge');if(unknownBadge){const messages=[];if(pendingSiteIntakeId)messages.push('<b>الفرع غير معروف</b><small>احتُفظ بالباركود كسياق للعد.</small>');if(pendingShelfIntakeId)messages.push('<b>الرف غير معروف</b><small>احتُفظ بالباركود كسياق للعد.</small>');unknownBadge.innerHTML=messages.join('');unknownBadge.classList.toggle('hidden',!messages.length)}
1071:  const finish=$('finishShelfBtn'),change=$('changeLocationBtn');
1072:  if(finish){finish.classList.toggle('hidden',state!==2);finish.disabled=blocked||!!product||!!pendingIntakeDraft||!!shelfUploadInProgress}
1073:  if(change){change.classList.toggle('hidden',state===0);change.disabled=blocked||!!product||!!pendingIntakeDraft||!!shelfUploadInProgress}
1074:  renderCounterStatus();return state;
1075: }
1076: function renderCounterShelves(preferredId=null){
1077:  const siteId=selectedCounterSiteId||$('counterSite')?.value||'';
1078:  const allowed=(locations||[]).filter(row=>siteId&&counterIsDescendantOf(row.id,siteId)&&!counterIsSiteLocation(row));
1079:  const options=allowed.filter(row=>!(allLocations||[]).some(child=>child.parent_id===row.id));
1080:  const previous=preferredId||$('location')?.value||activeCounterShelfId||'';
1081:  const selected=options.find(row=>row.id===previous)||null;
1082:  $('location').value=selected?.id||'';activeCounterShelfId=selected?.id||null;
1083:  if(selected)$('shelfBarcodeInput').value=selected.code||selected.name||'';
1084:  else if(!pendingShelfIntakeId)$('shelfBarcodeInput').value='';
1085:  return options;
1086: }
1087: function renderCounterSites(preferredSiteId=null,preferredShelfId=null){
1088:  const explicit=[session?.site_location_id,session?.branch_location_id].filter(Boolean);
1089:  let candidates=explicit.map(id=>allLocations.find(row=>row.id===id)).filter(Boolean);
1090:  if(!candidates.length){
1091:   candidates=(allLocations||[]).filter(row=>counterIsSiteLocation(row)&&(locations||[]).some(assigned=>counterIsDescendantOf(assigned.id,row.id)));
1092:   const outer=candidates.filter(row=>!candidates.some(other=>other.id!==row.id&&counterIsDescendantOf(row.id,other.id)));
1093:   if(outer.length)candidates=outer;
1094:  }
1095:  const seen=new Set();counterSites=candidates.filter(row=>row&&!seen.has(row.id)&&seen.add(row.id));
1096:  let preferred=preferredSiteId||selectedCounterSiteId||'';
1097:  if(!preferred&&preferredShelfId)preferred=counterSites.find(site=>counterIsDescendantOf(preferredShelfId,site.id))?.id||'';
1098:  if(preferred&&!counterSites.some(row=>row.id===preferred))preferred='';
1099:  selectedCounterSiteId=preferred||null;$('counterSite').value=preferred||'';
1100:  if(preferred){const row=counterSites.find(item=>item.id===preferred);$('branchBarcodeInput').value=row.code||row.name||''}
1101:  renderCounterShelves(preferredShelfId);updateCounterScanSequenceUI();return counterSites;
1102: }
1103: async function chooseCounterSite(siteId,{silent=false}={}){
1104:  const site=counterSites.find(row=>row.id===siteId);if(!site){toast('الموقع غير متاح ضمن إسنادك.',true);return false}
1105:  const previousSiteId=selectedCounterSiteId||'';
1106:  if(getCounterScanSequenceState()===2&&previousSiteId!==siteId){$('counterSite').value=previousSiteId;toast('Finish the current shelf before changing location. Use Change Location first.',true);return false}
1107:  if(product&&productLocationId&&!counterIsDescendantOf(productLocationId,siteId)){$('counterSite').value=previousSiteId;toast('احفظ الصنف الحالي أو امسح المسودة قبل تغيير الموقع.',true);return false}
1108:  if(previousSiteId!==siteId){$('location').value='';activeCounterShelfId=null;productLocationId=null;pendingSiteIntakeId=null;pendingShelfIntakeId=null;clearCounterExpectedBalance()}
1109:  selectedCounterSiteId=site.id;$('counterSite').value=site.id;$('branchBarcodeInput').value=site.code||site.name||'';$('shelfBarcodeInput').value='';$('itemBarcodeInput').value='';const options=renderCounterShelves();
1110:  if(!options.some(row=>row.id===$('location').value)){$('location').value='';activeCounterShelfId=null;productLocationId=null;clearCounterExpectedBalance()}
1111:  updateCounterScanSequenceUI();renderLocationNavigation();updateShelfCameraAvailability();await persistCounterDraft();if(!silent)toast('تم تحديد الموقع: '+site.name);return true;
1112: }
1113: 
1114: async function loadLocations(){
1115:  locations=[];allLocations=[];counterSites=[];selectedCounterSiteId=null;activeCounterShelfId=null;$('counterSite').value='';$('location').value='';
1116:  if(!session||!member){$('assignmentHint').textContent='لا توجد عملية جرد مسندة إلى حسابك.';renderLocationNavigation();updateShelfCameraAvailability();return false}
1117:  const {data:scope,error:scopeErr}=await sb.rpc('count_get_assignment_scope',{p_session_id:session.id});
1118:  if(scopeErr||scope?.has_assignments!==true||(!scope.all_locations&&!(scope.location_ids||[]).length)){
1119:   console.warn('Counter assignment scope denied or unavailable',scopeErr||scope);$('assignmentHint').textContent='لا يوجد إسناد نشط مثبت لك في هذه العملية. تواصل مع المشرف.';$('saveBtn').disabled=true;renderLocationNavigation();updateShelfCameraAvailability();return false;
1120:  }
1121:  let assigned=[];
1122:  if(scope.all_locations){for(let offset=0;offset<20000;offset+=1000){
1123:   const {data:page,error}=await sb.from('count_locations').select('id,name,code,location_type,parent_id,sort_order').eq('project_id',project.id).order('sort_order').order('id').range(offset,offset+999);
1124:   if(error){console.warn('Counter locations load failed',error);toast('تعذر تحميل المواقع. حاول مرة أخرى.',true);return false}assigned.push(...(page||[]));if((page||[]).length<1000)break;
1125:  }}else{const ids=[...new Set(scope.location_ids||[])];for(let offset=0;offset<ids.length;offset+=200){
1126:   const {data,error}=await sb.from('count_locations').select('id,name,code,location_type,parent_id,sort_order').eq('project_id',project.id).in('id',ids.slice(offset,offset+200));
1127:   if(error){console.warn('Counter assigned locations load failed',error);toast('تعذر تحميل المواقع المسندة. حاول مرة أخرى.',true);return false}assigned.push(...(data||[]));
1128:  }}
1129:  const assignedRoots=[...assigned],byId=new Map(assignedRoots.map(x=>[x.id,x]));
1130:  const assignedLocationIds=new Set(assignedRoots.map(x=>x.id));
1131:  if(!scope.all_locations){
1132:   // Each explicit assignment is a subtree root. RLS exposes only its descendants plus ancestor navigation rows.
1133:   let descendantFrontier=[...assignedLocationIds];
1134:   for(let depth=0;descendantFrontier.length&&depth<25;depth++){
1135:    const next=[];
1136:    for(let off=0;off<descendantFrontier.length;off+=100){
1137:     let pageOffset=0;
1138:     while(true){
1139:      const {data,error}=await sb.from('count_locations').select('id,name,code,location_type,parent_id,sort_order')
1140:       .eq('project_id',project.id).in('parent_id',descendantFrontier.slice(off,off+100))
1141:       .order('sort_order').order('id').range(pageOffset,pageOffset+999);
1142:      if(error){console.warn('Counter assigned descendant lookup failed',error);toast('تعذر تحميل الرفوف التابعة للإسناد. أوقفنا الحفظ حتى اكتمال التحقق.',true);return false}
1143:      const rows=data||[];
1144:      for(const row of rows){
1145:       if(!byId.has(row.id))byId.set(row.id,row);
1146:       if(!assignedLocationIds.has(row.id)){assignedLocationIds.add(row.id);next.push(row.id)}
1147:      }
1148:      if(rows.length<1000)break;
1149:      pageOffset+=1000;
1150:     }
1151:    }
1152:    descendantFrontier=[...new Set(next)];
1153:   }
1154:   if(descendantFrontier.length){toast('شجرة المواقع أعمق من الحد الآمن للتحميل. أوقفنا الحفظ حتى مراجعة هيكل المواقع.',true);$('saveBtn').disabled=true;return false}
1155:  }
1156:  // Ancestors are loaded separately for breadcrumbs only; they do not expand the writable assignment.
1157:  let ancestorFrontier=[...new Set(assignedRoots.map(x=>x.parent_id).filter(x=>x&&!byId.has(x)))];
1158:  for(let depth=0;ancestorFrontier.length&&depth<24;depth++){
1159:   const next=[];
1160:   for(let off=0;off<ancestorFrontier.length;off+=200){
1161:    const {data,error}=await sb.from('count_locations').select('id,name,code,location_type,parent_id,sort_order')
1162:     .eq('project_id',project.id).in('id',ancestorFrontier.slice(off,off+200));
1163:    if(error){console.warn('Counter parent location lookup failed',error);toast('تعذر التحقق من مسار الموقع المسند. أوقفنا الحفظ حتى اكتمال التحقق.',true);return false}
1164:    for(const row of data||[])if(!byId.has(row.id)){byId.set(row.id,row);if(row.parent_id&&!byId.has(row.parent_id))next.push(row.parent_id)}
1165:   }
1166:   ancestorFrontier=[...new Set(next)];
1167:  }
1168:  if(ancestorFrontier.length){toast('تعذر التحقق من اكتمال مسار الموقع. أوقفنا الحفظ.',true);$('saveBtn').disabled=true;return false}
1169:  locations=[...byId.values()].filter(row=>assignedLocationIds.has(row.id));
1170:  allLocations=[...byId.values()];
1171:  $('assignmentHint').textContent=scope.all_locations?'تم إسناد العملية إليك على مستوى جميع مواقعها.':'تظهر لك المواقع المسندة إليك فقط؛ بقية مواقع المشروع غير متاحة في هذا التطبيق.';
1172:  const saved=productLocationId||$('location').value;
1173:  renderCounterSites(null,saved||null);
1174:  if(saved&&!locations.some(x=>x.id===saved)){$('location').value='';$('locationScanState').textContent='الرف المحفوظ في المسودة لم يعد ضمن نطاق إسنادك؛ اختر رفاً مسنداً قبل الحفظ.'}
1175:  else if(saved&&counterIsDescendantOf(saved,$('counterSite').value)){$('location').value=saved;activeCounterShelfId=saved;}
1176:  renderLocationNavigation();updateShelfCameraAvailability();return true;
1177: }
1178: const SHELF_IMAGE_MAX_BYTES=10*1024*1024;
1179: const SHELF_IMAGE_EXTENSIONS=Object.freeze({'image/jpeg':'jpg','image/png':'png','image/webp':'webp'});
1180: let shelfImageFile=null,shelfPreviewObjectUrl=null,shelfImageContextSnapshot=null,shelfUploadInProgress=false;
1181: function shelfCameraContext(){
1182:  const locationId=$('location')?.value||'';
1183:  if(!navigator.onLine)return {ok:false,message:'يلزم اتصال بالإنترنت لرفع صورة الرف وتسجيلها.'};
1184:  if(!user?.id||!member?.id||member.status!=='active'||member.app_permission!=='app.counter.access')return {ok:false,message:'يلزم الدخول بحساب مندوب جرد نشط.'};
1185:  if(!project?.id||!session?.id||session.status!=='active')return {ok:false,message:'تصوير الرف متاح داخل جلسة جرد نشطة فقط.'};
1186:  if(!locationId||!locations.some(item=>item.id===locationId))return {ok:false,message:'اختر موقع الرف المسند إليك أولاً.'};
1187:  return {ok:true,projectId:project.id,sessionId:session.id,memberId:member.id,locationId};
1188: }
1189: function updateShelfCameraAvailability(){
1190:  const button=$('shelf-camera-button');if(!button)return;
1191:  const context=shelfCameraContext();
1192:  button.disabled=shelfUploadInProgress;
1193:  button.title=context.ok?'التقاط صورة للرف':context.message;
1194:  $('shelf-camera-hint').textContent=context.ok?'سيتم ربط الصورة بالمشروع والجلسة والموقع المحدد دون تغيير عمليات العد.':context.message;
1195:  if(!$('shelf-camera-preview').classList.contains('hidden'))$('shelf-upload-button').disabled=!shelfImageFile||!context.ok||shelfUploadInProgress;
1196: }
1197: function resetShelfPhotoDraft(){
1198:  shelfImageFile=null;shelfImageContextSnapshot=null;
1199:  if(shelfPreviewObjectUrl){URL.revokeObjectURL(shelfPreviewObjectUrl);shelfPreviewObjectUrl=null;}
1200:  $('shelf-preview-image').removeAttribute('src');$('shelf-image-file-info').textContent='';$('shelf-image-input').value='';
`````

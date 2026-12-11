# Section 4: Assigned Operations, Boot & Location Hierarchy

**Line Range:** Lines 901 to 1200 (Total: 300 lines)
**Purpose:** Contains assigned-operation selection, membership activation, application boot and the location hierarchy used by the unified scanner.
**Contents:**
- Assigned session loading and operation switcher
- Membership activation and boot authorization
- Location loading, hierarchy and assignment scope
- Branch/shelf navigation and scan-sequence state

---

## Verbatim Code

```text
901:  $('todayMessage').textContent=message||'';
902: }
903: async function openAssignedSession(sessionId){
904:  const item=(assignedSessions||[]).find(row=>row.id===sessionId);
905:  if(!item){toast('لم يعد هذا التكليف متاحاً. حدّث قائمة عمليات اليوم.',true);return}
906:  if(item.status==='planned'){toast('هذه العملية مجدولة وتنتظر بدء المشرف.',true);return}
907:  if(!['active','paused','review'].includes(item.status)){toast('حالة العملية لا تسمح بفتحها حالياً.',true);return}
908:  await activateAssignedSession(item);
909: }
910: async function returnToToday(message){
911:  if(session){
912:   try{await persistCounterDraft(localPaused)}catch(error){console.warn('Counter draft preservation before Today navigation failed',error)}
913:   if(['active','paused'].includes(session.status)){
914:    try{await touchPresence('idle')}catch(error){console.warn('Counter presence idle update failed',error)}
915:   }
916:  }
917:  cameraStop('تم إيقاف الكاميرا عند العودة إلى قائمة العمليات.');
918:  resetShelfPhotoDraft();
919:  session=null;product=null;scannedProductCode=null;productLocationId=null;activeRecountTask=null;deviceReady=false;localPaused=false;
920:  clearCounterExpectedBalance();expectedSnapshot=null;expectedRequestSeq++;
921:  paintCounterTab('today');
922:  $('projectSwitch').classList.toggle('hidden',availableMemberships.length<2);$('projectSwitch').disabled=false;
923:  $('sessionName').textContent='لا توجد عملية محددة';$('sessionStatus').textContent='لم يتم اختيار عملية';$('workbenchOperationLabel').textContent='';
924:  updateCounterSaveState();updateShelfCameraAvailability();renderTodayView(message);
925: }
926: 
927: async function loadAssignedSessionsForCurrentMember(){
928:  if(!member?.id||!project?.id)return [];
929:  const assignments=[];
930:  for(let offset=0;offset<20000;offset+=1000){
931:   const {data,error}=await sb.from('count_assignments').select('session_id,status,location_id').eq('project_id',project.id).eq('member_id',member.id).in('status',['assigned','active']).range(offset,offset+999);
932:   if(error)throw error;assignments.push(...(data||[]));if((data||[]).length<1000)break;
933:  }
934:  const ids=[...new Set(assignments.map(x=>x.session_id).filter(Boolean))];if(!ids.length)return [];
935:  const sessions=[];
936:  for(let offset=0;offset<ids.length;offset+=100){
937:   const {data,error}=await sb.from('count_sessions').select('id,project_id,name,status,started_at,closed_at,created_at,updated_at,operation_code,operation_type,planned_start_at,planned_end_at,schedule_timezone,branch_location_id,site_location_id,sync_barrier_version,queue_barrier_action,queue_barrier_run_id,queue_barrier_requested_at,show_expected_quantity').eq('project_id',project.id).in('id',ids.slice(offset,offset+100)).in('status',['planned','active','paused','review']);
938:   if(error)throw error;sessions.push(...(data||[]));
939:  }
940:  return sessions.sort((a,b)=>String(a.planned_start_at||'9999').localeCompare(String(b.planned_start_at||'9999'))||String(a.id).localeCompare(String(b.id)));
941: }
942: function renderOperationSwitcher(){
943:  const wrap=$('operationSwitchWrap'),select=$('operationSwitch');
944:  if(wrap)wrap.classList.add('hidden');
945:  if(select){select.innerHTML='';select.disabled=true}
946: }
947: async function activateAssignedSession(next){
948:  if(!next){await returnToToday();return}
949:  if(next.status==='planned'){toast('هذه العملية مجدولة وتنتظر بدء المشرف.',true);return}
950:  if(session?.id&&session.id!==(next?.id||null))await persistCounterDraft(localPaused);
951:  cameraStop();resetShelfPhotoDraft();pendingSiteIntakeId=null;pendingShelfIntakeId=null;pendingIntakeDraft=null;session=next;myLogRows=[];myLogProducts={};myLogImageUrls={};myLogLoadedFor=null;localPaused=false;product=null;scannedProductCode=null;productLocationId=null;activeRecountTask=null;
952:  deviceReady=false;clearCounterExpectedBalance();expectedSnapshot=null;
953:  paintCounterTab('count');$('projectSwitch').classList.add('hidden');$('projectSwitchLabel').classList.add('hidden');$('workbenchOperationLabel').textContent=next.name||'عملية جرد';
954:  $('productInfo').classList.add('hidden');$('emptyProduct').classList.remove('hidden');$('saveBtn').textContent='تسجيل الكمية ومتابعة الصنف التالي';$('quantity').value='1';$('note').value='';$('evidenceFile').value='';
955:  $('sessionName').textContent=session?.name||'لا توجد عملية جرد مسندة إليك حالياً';$('sessionStatus').textContent=session?counterSessionStatusLabel(session.status):'بانتظار الإسناد';
956:  updateCounterSaveState();
957:  if(!session){await returnToToday();return}
958:  if(session.status==='planned'){await returnToToday('العملية مجدولة وتنتظر بدء المشرف.');return}
959:  const locationScopeReady=await loadLocations();await restoreCounterDraft();
960:  $('assignmentHint').textContent='—';$('saveBtn').disabled=session.status!=='active'||member.status!=='active';
961:  let ok=false;
962:  if(['active','paused'].includes(session.status)){ok=await touchPresence('online');if(ok){if(session.status==='active')await loadCounterExpectedBalance();await loadHistory()}}
963:  else if(session.status==='review')await loadHistory();
964:  if(session.status!=='review'){await queueCount();if(session.status==='active')await syncQueue()}
965:  if(session.status==='active'&&member.status==='active'&&ok&&locationScopeReady&&!localPaused)$('saveBtn').disabled=false;
966:  await loadRecountTasks();updateCounterSaveState();updateShelfCameraAvailability();
967: }
968: async function activateMembership(m){
969:  if(memberChannel){await sb.removeChannel(memberChannel);memberChannel=null}
970:  if(session&&session.id)await persistCounterDraft(localPaused).catch(error=>console.warn('Counter draft preservation during membership switch failed',error));
971:  resetShelfPhotoDraft();member=m;project={id:m.project_id};
972:  if(!project.id){toast('تعذر تحديد ملف التكليف المرتبط بالحساب.',true);return}
973:  deviceId=bindDeviceIdentity(member,project);session=null;assignedSessions=[];localPaused=false;productLocationId=null;
974:  myLogRows=[];myLogProducts={};myLogImageUrls={};myLogLoadedFor=null;
975:  clearCounterExpectedBalance();fastMode=true;updateCounterFastScanUI();activeRecountTask=null;product=null;scannedProductCode=null;deviceReady=false;
976:  $('productInfo').classList.add('hidden');$('emptyProduct').classList.remove('hidden');$('saveBtn').textContent='تسجيل الكمية ومتابعة الصنف التالي';
977:  $('projectSwitch').value=m.id;$('projectSwitch').classList.toggle('hidden',availableMemberships.length<2);
978:  $('projectSwitchLabel').classList.toggle('hidden',availableMemberships.length<2);
979:  showApp();
980:  try{
981:   assignedSessions=await loadAssignedSessionsForCurrentMember();renderTodayView();
982:  }catch(error){
983:   console.warn('Counter assigned operation lookup failed',error);assignedSessions=[];
984:   renderTodayView('تعذر التحقق من الإسنادات. لم نفتح أي عملية؛ أعد المحاولة بعد استقرار الاتصال.');
985:   toast('تعذر التحقق من إسنادات العمليات؛ لم يتم فتح أي عملية.',true);
986:  }
987:  renderOperationSwitcher();updateCounterSaveState();await subscribe();
988: }
989: function showCounterBootFailure(error){
990:  console.error('[CountFlow Counter] boot failed',{code:error?.code||null,message:error?.message||String(error),name:error?.name||null});
991:  $('workspace').classList.add('hidden');$('login').classList.remove('hidden');
992:  $('loginError').textContent='تعذر تشغيل تطبيق مسؤول الجرد بسبب مشكلة في التهيئة أو الاتصال. احتفظنا بجلسة الدخول ولم نسجل خروجك. أعد المحاولة، وإذا استمرت المشكلة استخدم «تبديل الحساب / تسجيل الخروج» ثم حاول مجدداً.';
993:  $('loginLogoutBtn').classList.remove('hidden');
994: }
995: async function boot(){
996:  const {data:authState,error:sessionError}=await sb.auth.getSession();
997:  if(sessionError){
998:   console.error('[CountFlow Counter] session restore failed',{message:sessionError.message||String(sessionError)});
999:   $('loginError').textContent='تعذر استعادة جلسة الدخول. تحقق من الاتصال ثم أعد المحاولة.';
1000:   $('loginLogoutBtn').classList.remove('hidden');
1001:   return;
1002:  }
1003:  const s=authState?.session;
1004:  if(!s){$('loginLogoutBtn').classList.add('hidden');return;}
1005:  user=s.user;
1006:  const {data:members,error}=await sb.rpc('count_my_project_app_memberships',{p_permission_code:'app.counter.access'});
1007:  if(error){
1008:   console.error('[CountFlow Counter] membership lookup failed',{code:error.code||null,message:error.message||String(error)});
1009:   $('loginError').textContent='تم التحقق من الدخول، لكن تعذر التحقق من عضوية مسؤول الجرد حالياً. لم يتم تسجيل خروجك؛ تحقق من الاتصال وحاول مجدداً.';
1010:   $('loginLogoutBtn').classList.remove('hidden');
1011:   return;
1012:  }
1013:  const allowedMemberships=(Array.isArray(members)?members:[])
1014:   .filter(m=>m&&m.id&&m.project_id&&m.status==='active');
1015:  if(!allowedMemberships.length){
1016:   console.info('[CountFlow Counter] authenticated account has no active project membership for app.counter.access');
1017:   $('loginError').textContent='تم تسجيل الدخول بنجاح، لكن الحساب غير مرتبط بعضوية نشطة في ملف تكليف تمنحه صلاحية مسؤول الجرد. من النظام الأم افتح المستخدمين، ثم اختر «ربط بتكليف» وحدد ملف التكليف والدور المناسب. احتفظنا بجلسة الدخول؛ أعد المحاولة بعد الربط.';
1018:   $('loginLogoutBtn').classList.remove('hidden');
1019:   return;
1020:  }
1021:  // The membership RPC authorizes the user's app scope. RLS intentionally hides project
1022:  // rows from a Counter who has no operation assignment, so project metadata is not a boot dependency.
1023:  availableMemberships=allowedMemberships.map(m=>({...m,app_permission:'app.counter.access'}));
1024:  $('loginError').textContent='';
1025:  $('loginLogoutBtn').classList.add('hidden');
1026:  $('projectSwitch').innerHTML=availableMemberships.map((m,index)=>'<option value="'+m.id+'">ملف التكليف '+(index+1)+'</option>').join('');
1027:  $('projectSwitch').classList.toggle('hidden',availableMemberships.length<2);$('projectSwitchLabel').classList.toggle('hidden',availableMemberships.length<2);
1028:  $('projectSwitch').onchange=()=>{const next=availableMemberships.find(m=>m.id===$('projectSwitch').value);if(next)activateMembership(next)};
1029:  await activateMembership(availableMemberships[0]);
1030:  if(!appTimersStarted){
1031:   appTimersStarted=true;
1032:   setInterval(syncQueue,12000);
1033:   setInterval(async()=>{const ok=await touchPresence(document.hidden?'idle':'online');if(ok){await loadCounterExpectedBalance();await queueCount()}},30000);
1034:  }
1035: }
1036: function renderLocationNavigation(){const currentId=$('location')?.value||'',current=locations.find(v=>v.id===currentId);const renderChips=(items,container)=>{container.innerHTML=items.length?items.map(v=>'<button type="button" class="loc-chip '+(v.id===currentId?'active':'')+'" data-location-nav="'+v.id+'">'+esc(v.code||'')+' · '+esc(v.name)+'</button>').join(''):'<span class="loc-empty">لا توجد مواقع متاحة في هذا المستوى</span>'};if(!current){const site=counterSites.find(v=>v.id===selectedCounterSiteId);$('locBreadcrumb').textContent=site?site.name+' · اختر الرف':'لم يتم تحديد موقع';const roots=locations.filter(v=>!v.parent_id);renderChips(roots.length?roots:locations.slice(0,20),$('locSiblings'));$('locChildren').innerHTML='<span class="loc-empty">حدد رفاً لعرض المواقع الفرعية</span>';return}const byId=new Map(allLocations.map(v=>[v.id,v]));const chain=[];let node=current,seen=new Set();while(node&&!seen.has(node.id)){seen.add(node.id);chain.unshift(node);node=byId.get(node.parent_id)||null}$('locBreadcrumb').textContent=chain.map(v=>(v.code?v.code+' · ':'')+v.name).join('  /  ');const siblings=locations.filter(v=>v.parent_id===current.parent_id).sort((a,b)=>(a.sort_order||0)-(b.sort_order||0)||String(a.code).localeCompare(String(b.code)));const children=locations.filter(v=>v.parent_id===current.id).sort((a,b)=>(a.sort_order||0)-(b.sort_order||0)||String(a.code).localeCompare(String(b.code)));renderChips(siblings,$('locSiblings'));renderChips(children,$('locChildren'))}
1037: async function handleLocationNavClick(event){const button=event.target.closest('[data-location-nav]');if(!button)return;const id=button.dataset.locationNav;if(!locations.some(v=>v.id===id))return;await applyCounterLocation(id)}
1038: 
1039: function counterIsSiteLocation(row){
1040:  return ['site','branch','store','warehouse','market','hypermarket'].includes(String(row?.location_type||'').toLowerCase());
1041: }
1042: function counterIsDescendantOf(locationId,ancestorId){
1043:  if(!locationId||!ancestorId)return false;
1044:  const byId=new Map((allLocations||[]).map(row=>[row.id,row]));
1045:  let current=byId.get(locationId);const visited=new Set();
1046:  while(current&&!visited.has(current.id)){if(current.id===ancestorId)return true;visited.add(current.id);current=byId.get(current.parent_id)}
1047:  return false;
1048: }
1049: function counterScanSequenceState(siteId='',shelfId='',pendingSiteId=null,pendingShelfId=null){
1050:  if(pendingShelfId)return 2;
1051:  if(shelfId&&(siteId||pendingSiteId))return 2;
1052:  if(pendingSiteId)return 1;
1053:  const site=(counterSites||[]).find(row=>row.id===siteId);if(!site)return 0;
1054:  if(!shelfId)return 1;
1055:  const shelf=(locations||[]).find(row=>row.id===shelfId);
1056:  if(!shelf||counterIsSiteLocation(shelf)||!counterIsDescendantOf(shelf.id,site.id))return 1;
1057:  if((allLocations||[]).some(row=>row.parent_id===shelf.id))return 1;
1058:  return 2;
1059: }
1060: function getCounterScanSequenceState(){return counterScanSequenceState(selectedCounterSiteId||$('counterSite')?.value||'',activeCounterShelfId||$('location')?.value||'',pendingSiteIntakeId,pendingShelfIntakeId)}
1061: function updateCounterScanSequenceUI(){
1062:  const state=getCounterScanSequenceState(),site=counterSites.find(row=>row.id===selectedCounterSiteId),shelf=locations.find(row=>row.id===(activeCounterShelfId||$('location')?.value||'')),input=$('unifiedBarcode');
1063:  const labels={0:'امسح باركود الفرع أو اكتب اسمه',1:'امسح باركود الرف',2:'امسح باركود الصنف أو اسمه'};
1064:  if(input){input.placeholder=labels[state];input.setAttribute('aria-label',labels[state]);input.dataset.scanState=String(state)}
1065:  if($('locationScanState'))$('locationScanState').textContent=pendingShelfIntakeId?'الرف غير معروف · انتقل الآن لمسح الصنف':pendingSiteIntakeId?'الفرع غير معروف · انتقل الآن لمسح الرف':state===0?'امسح باركود الفرع أو اكتب اسمه':state===1?'الفرع محدد · امسح باركود الرف':'الموقع والرف محددان · امسح باركود الصنف';
1066:  const unknownBadge=$('unknownIntakeBadge');if(unknownBadge){const messages=[];if(pendingSiteIntakeId)messages.push('<b>الفرع غير معروف</b><small>تم الاحتفاظ بالباركود كسياق للعد.</small>');if(pendingShelfIntakeId)messages.push('<b>الرف غير معروف</b><small>تم الاحتفاظ بالباركود كسياق للعد.</small>');unknownBadge.innerHTML=messages.join('');unknownBadge.classList.toggle('hidden',!messages.length)}
1067:  const blocked=!session||session.status!=='active'||member?.status!=='active'||localPaused,finish=$('finishShelfBtn'),change=$('changeLocationBtn');
1068:  if(finish){finish.classList.toggle('hidden',state!==2);finish.disabled=blocked||!!product||!!pendingIntakeDraft||!!shelfUploadInProgress}
1069:  if(change){change.classList.toggle('hidden',state===0);change.disabled=blocked||!!product||!!pendingIntakeDraft||!!shelfUploadInProgress}
1070:  renderCounterStatus();return state;
1071: }
1072: function renderCounterShelves(preferredId=null){
1073:  const siteId=$('counterSite')?.value||'';const select=$('location');if(!select)return [];
1074:  const allowed=(locations||[]).filter(row=>siteId&&counterIsDescendantOf(row.id,siteId)&&!counterIsSiteLocation(row));
1075:  const leaves=allowed.filter(row=>!(allLocations||[]).some(child=>child.parent_id===row.id));
1076:  const options=leaves,previous=preferredId||select.value;
1077:  select.innerHTML='<option value="">اختر الرف</option>'+options.map(row=>'<option value="'+esc(row.id)+'">'+esc(row.name)+' · '+esc(row.code||'')+'</option>').join('');
1078:  select.disabled=!siteId||!options.length;if(previous&&options.some(row=>row.id===previous))select.value=previous;else select.value='';
1079:  return options;
1080: }
1081: function renderCounterSites(preferredSiteId=null,preferredShelfId=null){
1082:  const select=$('counterSite');if(!select)return [];
1083:  const explicit=[session?.site_location_id,session?.branch_location_id].filter(Boolean);
1084:  let candidates=explicit.map(id=>allLocations.find(row=>row.id===id)).filter(Boolean);
1085:  if(!candidates.length){
1086:   candidates=(allLocations||[]).filter(row=>counterIsSiteLocation(row)&&(locations||[]).some(assigned=>counterIsDescendantOf(assigned.id,row.id)));
1087:   const outer=candidates.filter(row=>!candidates.some(other=>other.id!==row.id&&counterIsDescendantOf(row.id,other.id)));
1088:   if(outer.length)candidates=outer;
1089:  }
1090:  const seen=new Set();counterSites=candidates.filter(row=>row&&!seen.has(row.id)&&seen.add(row.id));
1091:  select.innerHTML='<option value="">اختر المخزن أو الماركت</option>'+counterSites.map(row=>'<option value="'+esc(row.id)+'">'+esc(row.name)+' · '+esc(row.code||'')+'</option>').join('');
1092:  let preferred=preferredSiteId||selectedCounterSiteId||'';
1093:  if(!preferred&&preferredShelfId)preferred=counterSites.find(site=>counterIsDescendantOf(preferredShelfId,site.id))?.id||'';
1094:  if(preferred&&counterSites.some(row=>row.id===preferred))select.value=preferred;else select.value='';
1095:  selectedCounterSiteId=select.value||null;renderCounterShelves(preferredShelfId);updateCounterScanSequenceUI();return counterSites;
1096: }
1097: async function chooseCounterSite(siteId,{silent=false}={}){
1098:  const site=counterSites.find(row=>row.id===siteId);if(!site){toast('الموقع غير متاح ضمن إسنادك.',true);return false}
1099:  const previousSiteId=selectedCounterSiteId||'';
1100:  if(getCounterScanSequenceState()===2&&previousSiteId!==siteId){$('counterSite').value=previousSiteId;toast('Finish the current shelf before changing location. Use Change Location first.',true);return false}
1101:  if(product&&productLocationId&&!counterIsDescendantOf(productLocationId,siteId)){$('counterSite').value=previousSiteId;toast('احفظ الصنف الحالي أو امسح المسودة قبل تغيير الموقع.',true);return false}
1102:  if(previousSiteId!==siteId){$('location').value='';activeCounterShelfId=null;productLocationId=null;pendingSiteIntakeId=null;pendingShelfIntakeId=null;clearCounterExpectedBalance()}
1103:  selectedCounterSiteId=site.id;$('counterSite').value=site.id;const options=renderCounterShelves();
1104:  if(!options.some(row=>row.id===$('location').value)){$('location').value='';activeCounterShelfId=null;productLocationId=null;clearCounterExpectedBalance()}
1105:  updateCounterScanSequenceUI();renderLocationNavigation();updateShelfCameraAvailability();await persistCounterDraft();if(!silent)toast('تم تحديد الموقع: '+site.name);return true;
1106: }
1107: 
1108: async function loadLocations(){
1109:  locations=[];allLocations=[];counterSites=[];selectedCounterSiteId=null;activeCounterShelfId=null;$('counterSite').innerHTML='<option value="">اختر الموقع</option>';$('location').innerHTML='<option value="">اختر الرف</option>';
1110:  if(!session||!member){$('assignmentHint').textContent='لا توجد عملية جرد مسندة إلى حسابك.';renderLocationNavigation();updateShelfCameraAvailability();return false}
1111:  const {data:scope,error:scopeErr}=await sb.rpc('count_get_assignment_scope',{p_session_id:session.id});
1112:  if(scopeErr||scope?.has_assignments!==true||(!scope.all_locations&&!(scope.location_ids||[]).length)){
1113:   console.warn('Counter assignment scope denied or unavailable',scopeErr||scope);$('assignmentHint').textContent='لا يوجد إسناد نشط مثبت لك في هذه العملية. تواصل مع المشرف.';$('saveBtn').disabled=true;renderLocationNavigation();updateShelfCameraAvailability();return false;
1114:  }
1115:  let assigned=[];
1116:  if(scope.all_locations){for(let offset=0;offset<20000;offset+=1000){
1117:   const {data:page,error}=await sb.from('count_locations').select('id,name,code,location_type,parent_id,sort_order').eq('project_id',project.id).order('sort_order').order('id').range(offset,offset+999);
1118:   if(error){console.warn('Counter locations load failed',error);toast('تعذر تحميل المواقع. حاول مرة أخرى.',true);return false}assigned.push(...(page||[]));if((page||[]).length<1000)break;
1119:  }}else{const ids=[...new Set(scope.location_ids||[])];for(let offset=0;offset<ids.length;offset+=200){
1120:   const {data,error}=await sb.from('count_locations').select('id,name,code,location_type,parent_id,sort_order').eq('project_id',project.id).in('id',ids.slice(offset,offset+200));
1121:   if(error){console.warn('Counter assigned locations load failed',error);toast('تعذر تحميل المواقع المسندة. حاول مرة أخرى.',true);return false}assigned.push(...(data||[]));
1122:  }}
1123:  const assignedRoots=[...assigned],byId=new Map(assignedRoots.map(x=>[x.id,x]));
1124:  const assignedLocationIds=new Set(assignedRoots.map(x=>x.id));
1125:  if(!scope.all_locations){
1126:   // Each explicit assignment is a subtree root. RLS exposes only its descendants plus ancestor navigation rows.
1127:   let descendantFrontier=[...assignedLocationIds];
1128:   for(let depth=0;descendantFrontier.length&&depth<25;depth++){
1129:    const next=[];
1130:    for(let off=0;off<descendantFrontier.length;off+=100){
1131:     let pageOffset=0;
1132:     while(true){
1133:      const {data,error}=await sb.from('count_locations').select('id,name,code,location_type,parent_id,sort_order')
1134:       .eq('project_id',project.id).in('parent_id',descendantFrontier.slice(off,off+100))
1135:       .order('sort_order').order('id').range(pageOffset,pageOffset+999);
1136:      if(error){console.warn('Counter assigned descendant lookup failed',error);toast('تعذر تحميل الرفوف التابعة للإسناد. أوقفنا الحفظ حتى اكتمال التحقق.',true);return false}
1137:      const rows=data||[];
1138:      for(const row of rows){
1139:       if(!byId.has(row.id))byId.set(row.id,row);
1140:       if(!assignedLocationIds.has(row.id)){assignedLocationIds.add(row.id);next.push(row.id)}
1141:      }
1142:      if(rows.length<1000)break;
1143:      pageOffset+=1000;
1144:     }
1145:    }
1146:    descendantFrontier=[...new Set(next)];
1147:   }
1148:   if(descendantFrontier.length){toast('شجرة المواقع أعمق من الحد الآمن للتحميل. أوقفنا الحفظ حتى مراجعة هيكل المواقع.',true);$('saveBtn').disabled=true;return false}
1149:  }
1150:  // Ancestors are loaded separately for breadcrumbs only; they do not expand the writable assignment.
1151:  let ancestorFrontier=[...new Set(assignedRoots.map(x=>x.parent_id).filter(x=>x&&!byId.has(x)))];
1152:  for(let depth=0;ancestorFrontier.length&&depth<24;depth++){
1153:   const next=[];
1154:   for(let off=0;off<ancestorFrontier.length;off+=200){
1155:    const {data,error}=await sb.from('count_locations').select('id,name,code,location_type,parent_id,sort_order')
1156:     .eq('project_id',project.id).in('id',ancestorFrontier.slice(off,off+200));
1157:    if(error){console.warn('Counter parent location lookup failed',error);toast('تعذر التحقق من مسار الموقع المسند. أوقفنا الحفظ حتى اكتمال التحقق.',true);return false}
1158:    for(const row of data||[])if(!byId.has(row.id)){byId.set(row.id,row);if(row.parent_id&&!byId.has(row.parent_id))next.push(row.parent_id)}
1159:   }
1160:   ancestorFrontier=[...new Set(next)];
1161:  }
1162:  if(ancestorFrontier.length){toast('تعذر التحقق من اكتمال مسار الموقع. أوقفنا الحفظ.',true);$('saveBtn').disabled=true;return false}
1163:  locations=[...byId.values()].filter(row=>assignedLocationIds.has(row.id));
1164:  allLocations=[...byId.values()];
1165:  $('assignmentHint').textContent=scope.all_locations?'تم إسناد العملية إليك على مستوى جميع مواقعها.':'تظهر لك المواقع المسندة إليك فقط؛ بقية مواقع المشروع غير متاحة في هذا التطبيق.';
1166:  const saved=productLocationId||$('location').value;
1167:  renderCounterSites(null,saved||null);
1168:  if(saved&&!locations.some(x=>x.id===saved)){$('location').value='';$('locationScanState').textContent='الرف المحفوظ في المسودة لم يعد ضمن نطاق إسنادك؛ اختر رفاً مسنداً قبل الحفظ.'}
1169:  else if(saved&&counterIsDescendantOf(saved,$('counterSite').value)){$('location').value=saved;activeCounterShelfId=saved;}
1170:  renderLocationNavigation();updateShelfCameraAvailability();return true;
1171: }
1172: const SHELF_IMAGE_MAX_BYTES=10*1024*1024;
1173: const SHELF_IMAGE_EXTENSIONS=Object.freeze({'image/jpeg':'jpg','image/png':'png','image/webp':'webp'});
1174: let shelfImageFile=null,shelfPreviewObjectUrl=null,shelfImageContextSnapshot=null,shelfUploadInProgress=false;
1175: function shelfCameraContext(){
1176:  const locationId=$('location')?.value||'';
1177:  if(!navigator.onLine)return {ok:false,message:'يلزم اتصال بالإنترنت لرفع صورة الرف وتسجيلها.'};
1178:  if(!user?.id||!member?.id||member.status!=='active'||member.app_permission!=='app.counter.access')return {ok:false,message:'يلزم الدخول بحساب مندوب جرد نشط.'};
1179:  if(!project?.id||!session?.id||session.status!=='active')return {ok:false,message:'تصوير الرف متاح داخل جلسة جرد نشطة فقط.'};
1180:  if(!locationId||!locations.some(item=>item.id===locationId))return {ok:false,message:'اختر موقع الرف المسند إليك أولاً.'};
1181:  return {ok:true,projectId:project.id,sessionId:session.id,memberId:member.id,locationId};
1182: }
1183: function updateShelfCameraAvailability(){
1184:  const button=$('shelf-camera-button');if(!button)return;
1185:  const context=shelfCameraContext();
1186:  button.disabled=shelfUploadInProgress;
1187:  button.title=context.ok?'التقاط صورة للرف':context.message;
1188:  $('shelf-camera-hint').textContent=context.ok?'سيتم ربط الصورة بالمشروع والجلسة والموقع المحدد دون تغيير عمليات العد.':context.message;
1189:  if(!$('shelf-camera-preview').classList.contains('hidden'))$('shelf-upload-button').disabled=!shelfImageFile||!context.ok||shelfUploadInProgress;
1190: }
1191: function resetShelfPhotoDraft(){
1192:  shelfImageFile=null;shelfImageContextSnapshot=null;
1193:  if(shelfPreviewObjectUrl){URL.revokeObjectURL(shelfPreviewObjectUrl);shelfPreviewObjectUrl=null;}
1194:  $('shelf-preview-image').removeAttribute('src');$('shelf-image-file-info').textContent='';$('shelf-image-input').value='';
1195:  $('shelf-camera-preview').classList.add('hidden');$('shelf-upload-button').disabled=true;$('shelf-camera-status').textContent='';
1196:  updateShelfCameraAvailability();
1197: }
1198: function shelfFileSizeLabel(bytes){return bytes>=1048576?(bytes/1048576).toFixed(2)+' MiB':Math.ceil(bytes/1024)+' KiB'}
1199: function handleShelfImageSelection(event){
1200:  const file=event.target.files?.[0];if(!file)return;
```

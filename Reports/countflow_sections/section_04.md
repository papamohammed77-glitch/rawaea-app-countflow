Section 4: Application Logic & Event Handlers
Line Range: Lines 901 to 1200 (Total: 300 lines)
Purpose: Contains the verbatim source lines 901–1200 from countflow.html, preserving their original order.
Contents:
- HTML/CSS/JavaScript source in this contiguous range
- HTML IDs: quantityPrecisionHint
- CSS classes/selectors: classList, auth, counter, m, id, target, dataset, byId, message, prototype, projectId, sessionId
- JavaScript functions: loadAssignedSessionsForCurrentMember, renderOperationSwitcher, activateAssignedSession, activateMembership, showCounterBootFailure, boot, renderLocationNavigation, handleLocationNavClick, loadLocations, shelfCameraContext, updateShelfCameraAvailability, resetShelfPhotoDraft

Verbatim Code
```text
901:    try{await touchPresence('idle')}catch(error){console.warn('Counter presence idle update failed',error)}
902:   }
903:  }
904:  cameraStop('تم إيقاف الكاميرا عند العودة إلى قائمة العمليات.');
905:  resetShelfPhotoDraft();
906:  session=null;product=null;scannedProductCode=null;productLocationId=null;activeRecountTask=null;deviceReady=false;localPaused=false;
907:  clearCounterExpectedBalance();expectedSnapshot=null;expectedRequestSeq++;
908:  paintCounterTab('today');
909:  $('projectSwitch').classList.toggle('hidden',availableMemberships.length<2);$('projectSwitch').disabled=false;
910:  $('sessionName').textContent='لا توجد عملية محددة';$('sessionStatus').textContent='لم يتم اختيار عملية';$('workbenchOperationLabel').textContent='';
911:  updateCounterSaveState();updateShelfCameraAvailability();renderTodayView(message);
912: }
913: 
914: async function loadAssignedSessionsForCurrentMember(){
915:  if(!member?.id||!project?.id)return [];
916:  const assignments=[];
917:  for(let offset=0;offset<20000;offset+=1000){
918:   const {data,error}=await sb.from('count_assignments').select('session_id,status,location_id').eq('project_id',project.id).eq('member_id',member.id).in('status',['assigned','active']).range(offset,offset+999);
919:   if(error)throw error;assignments.push(...(data||[]));if((data||[]).length<1000)break;
920:  }
921:  const ids=[...new Set(assignments.map(x=>x.session_id).filter(Boolean))];if(!ids.length)return [];
922:  const sessions=[];
923:  for(let offset=0;offset<ids.length;offset+=100){
924:   const {data,error}=await sb.from('count_sessions').select('id,project_id,name,status,started_at,closed_at,created_at,updated_at,operation_code,operation_type,planned_start_at,planned_end_at,schedule_timezone,branch_location_id,site_location_id,sync_barrier_version,queue_barrier_action,queue_barrier_run_id,queue_barrier_requested_at,show_expected_quantity').eq('project_id',project.id).in('id',ids.slice(offset,offset+100)).in('status',['planned','active','paused','review']);
925:   if(error)throw error;sessions.push(...(data||[]));
926:  }
927:  return sessions.sort((a,b)=>String(a.planned_start_at||'9999').localeCompare(String(b.planned_start_at||'9999'))||String(a.id).localeCompare(String(b.id)));
928: }
929: function renderOperationSwitcher(){
930:  const wrap=$('operationSwitchWrap'),select=$('operationSwitch');
931:  if(wrap)wrap.classList.add('hidden');
932:  if(select){select.innerHTML='';select.disabled=true}
933: }
934: async function activateAssignedSession(next){
935:  if(!next){await returnToToday();return}
936:  if(next.status==='planned'){toast('هذه العملية مجدولة وتنتظر بدء المشرف.',true);return}
937:  if(session?.id&&session.id!==(next?.id||null))await persistCounterDraft(localPaused);
938:  cameraStop();resetShelfPhotoDraft();session=next;counterCartRows=[];counterCartOffset=0;counterCartCursor=null;counterCartTotal=0;counterCartProducts={};counterCartImageUrls={};counterCartLocations={};counterCartServerTotalsByUnit={};counterCartTotalsLoadedAt=null;counterCartTotalsError=false;counterCartLocalConversionError=false;localPaused=false;product=null;scannedProductCode=null;productLocationId=null;activeRecountTask=null;
939:  deviceReady=false;clearCounterExpectedBalance();expectedSnapshot=null;
940:  paintCounterTab('count');$('projectSwitch').classList.add('hidden');$('projectSwitchLabel').classList.add('hidden');$('workbenchOperationLabel').textContent=next.name||'عملية جرد';
941:  $('productInfo').classList.add('hidden');$('emptyProduct').classList.remove('hidden');$('saveBtn').textContent='تسجيل الكمية ومتابعة الصنف التالي';$('quantity').value='1';$('note').value='';$('evidenceFile').value='';
942:  $('sessionName').textContent=session?.name||'لا توجد عملية جرد مسندة إليك حالياً';$('sessionStatus').textContent=session?counterSessionStatusLabel(session.status):'بانتظار الإسناد';
943:  updateCounterSaveState();
944:  if(!session){await returnToToday();return}
945:  if(session.status==='planned'){await returnToToday('العملية مجدولة وتنتظر بدء المشرف.');return}
946:  const locationScopeReady=await loadLocations();await restoreCounterDraft();
947:  $('assignmentHint').textContent='—';$('saveBtn').disabled=session.status!=='active'||member.status!=='active';
948:  let ok=false;
949:  if(['active','paused'].includes(session.status)){ok=await touchPresence('online');if(ok){if(session.status==='active')await loadCounterExpectedBalance();await loadHistory()}}
950:  else if(session.status==='review')await loadHistory();
951:  if(session.status!=='review'){await queueCount();if(session.status==='active')await syncQueue()}
952:  if(session.status==='active'&&member.status==='active'&&ok&&locationScopeReady&&!localPaused)$('saveBtn').disabled=false;
953:  await loadRecountTasks();updateCounterSaveState();updateShelfCameraAvailability();
954: }
955: async function activateMembership(m){
956:  if(memberChannel){await sb.removeChannel(memberChannel);memberChannel=null}
957:  if(session&&session.id)await persistCounterDraft(localPaused).catch(error=>console.warn('Counter draft preservation during membership switch failed',error));
958:  resetShelfPhotoDraft();member=m;project={id:m.project_id};
959:  if(!project.id){toast('تعذر تحديد ملف التكليف المرتبط بالحساب.',true);return}
960:  deviceId=bindDeviceIdentity(member,project);session=null;assignedSessions=[];localPaused=false;productLocationId=null;
961:  counterCartRows=[];counterCartOffset=0;counterCartCursor=null;counterCartTotal=0;counterCartProducts={};counterCartLocations={};counterCartServerTotalsByUnit={};
962:  clearCounterExpectedBalance();fastMode=false;activeRecountTask=null;product=null;scannedProductCode=null;deviceReady=false;
963:  $('productInfo').classList.add('hidden');$('emptyProduct').classList.remove('hidden');$('saveBtn').textContent='تسجيل الكمية ومتابعة الصنف التالي';
964:  $('projectSwitch').value=m.id;$('projectSwitch').classList.toggle('hidden',availableMemberships.length<2);
965:  $('projectSwitchLabel').classList.toggle('hidden',availableMemberships.length<2);
966:  showApp();
967:  try{
968:   assignedSessions=await loadAssignedSessionsForCurrentMember();renderTodayView();
969:  }catch(error){
970:   console.warn('Counter assigned operation lookup failed',error);assignedSessions=[];
971:   renderTodayView('تعذر التحقق من الإسنادات. لم نفتح أي عملية؛ أعد المحاولة بعد استقرار الاتصال.');
972:   toast('تعذر التحقق من إسنادات العمليات؛ لم يتم فتح أي عملية.',true);
973:  }
974:  renderOperationSwitcher();updateCounterSaveState();await subscribe();
975: }
976: function showCounterBootFailure(error){
977:  console.error('[CountFlow Counter] boot failed',{code:error?.code||null,message:error?.message||String(error),name:error?.name||null});
978:  $('workspace').classList.add('hidden');$('login').classList.remove('hidden');
979:  $('loginError').textContent='تعذر تشغيل تطبيق مسؤول الجرد بسبب مشكلة في التهيئة أو الاتصال. احتفظنا بجلسة الدخول ولم نسجل خروجك. أعد المحاولة، وإذا استمرت المشكلة استخدم «تبديل الحساب / تسجيل الخروج» ثم حاول مجدداً.';
980:  $('loginLogoutBtn').classList.remove('hidden');
981: }
982: async function boot(){
983:  const {data:authState,error:sessionError}=await sb.auth.getSession();
984:  if(sessionError){
985:   console.error('[CountFlow Counter] session restore failed',{message:sessionError.message||String(sessionError)});
986:   $('loginError').textContent='تعذر استعادة جلسة الدخول. تحقق من الاتصال ثم أعد المحاولة.';
987:   $('loginLogoutBtn').classList.remove('hidden');
988:   return;
989:  }
990:  const s=authState?.session;
991:  if(!s){$('loginLogoutBtn').classList.add('hidden');return;}
992:  user=s.user;
993:  const {data:members,error}=await sb.rpc('count_my_project_app_memberships',{p_permission_code:'app.counter.access'});
994:  if(error){
995:   console.error('[CountFlow Counter] membership lookup failed',{code:error.code||null,message:error.message||String(error)});
996:   $('loginError').textContent='تم التحقق من الدخول، لكن تعذر التحقق من عضوية مسؤول الجرد حالياً. لم يتم تسجيل خروجك؛ تحقق من الاتصال وحاول مجدداً.';
997:   $('loginLogoutBtn').classList.remove('hidden');
998:   return;
999:  }
1000:  const allowedMemberships=(Array.isArray(members)?members:[])
1001:   .filter(m=>m&&m.id&&m.project_id&&m.status==='active');
1002:  if(!allowedMemberships.length){
1003:   console.info('[CountFlow Counter] authenticated account has no active project membership for app.counter.access');
1004:   $('loginError').textContent='تم تسجيل الدخول بنجاح، لكن الحساب غير مرتبط بعضوية نشطة في ملف تكليف تمنحه صلاحية مسؤول الجرد. من النظام الأم افتح المستخدمين، ثم اختر «ربط بتكليف» وحدد ملف التكليف والدور المناسب. احتفظنا بجلسة الدخول؛ أعد المحاولة بعد الربط.';
1005:   $('loginLogoutBtn').classList.remove('hidden');
1006:   return;
1007:  }
1008:  // The membership RPC authorizes the user's app scope. RLS intentionally hides project
1009:  // rows from a Counter who has no operation assignment, so project metadata is not a boot dependency.
1010:  availableMemberships=allowedMemberships.map(m=>({...m,app_permission:'app.counter.access'}));
1011:  $('loginError').textContent='';
1012:  $('loginLogoutBtn').classList.add('hidden');
1013:  $('projectSwitch').innerHTML=availableMemberships.map((m,index)=>'<option value="'+m.id+'">ملف التكليف '+(index+1)+'</option>').join('');
1014:  $('projectSwitch').classList.toggle('hidden',availableMemberships.length<2);$('projectSwitchLabel').classList.toggle('hidden',availableMemberships.length<2);
1015:  $('projectSwitch').onchange=()=>{const next=availableMemberships.find(m=>m.id===$('projectSwitch').value);if(next)activateMembership(next)};
1016:  await activateMembership(availableMemberships[0]);
1017:  if(!appTimersStarted){
1018:   appTimersStarted=true;
1019:   setInterval(syncQueue,12000);
1020:   setInterval(async()=>{const ok=await touchPresence(document.hidden?'idle':'online');if(ok){await loadCounterExpectedBalance();await queueCount()}},30000);
1021:  }
1022: }
1023: function renderLocationNavigation(){const currentId=$('location')?.value||'',current=locations.find(v=>v.id===currentId);const renderChips=(items,container)=>{container.innerHTML=items.length?items.map(v=>'<button type="button" class="loc-chip '+(v.id===currentId?'active':'')+'" data-location-nav="'+v.id+'">'+esc(v.code||'')+' · '+esc(v.name)+'</button>').join(''):'<span class="loc-empty">لا توجد مواقع متاحة في هذا المستوى</span>'};if(!current){$('locBreadcrumb').textContent='امسح باركود الموقع أو اختره من قائمة المواقع';const roots=locations.filter(v=>!v.parent_id);renderChips(roots.length?roots:locations.slice(0,20),$('locSiblings'));$('locChildren').innerHTML='<span class="loc-empty">حدد موقعاً لعرض المواقع الفرعية</span>';return}const byId=new Map(allLocations.map(v=>[v.id,v]));const chain=[];let node=current,seen=new Set();while(node&&!seen.has(node.id)){seen.add(node.id);chain.unshift(node);node=byId.get(node.parent_id)||null}$('locBreadcrumb').textContent=chain.map(v=>(v.code?v.code+' · ':'')+v.name).join('  /  ');const siblings=locations.filter(v=>v.parent_id===current.parent_id).sort((a,b)=>(a.sort_order||0)-(b.sort_order||0)||String(a.code).localeCompare(String(b.code)));const children=locations.filter(v=>v.parent_id===current.id).sort((a,b)=>(a.sort_order||0)-(b.sort_order||0)||String(a.code).localeCompare(String(b.code)));renderChips(siblings,$('locSiblings'));renderChips(children,$('locChildren'))}
1024: async function handleLocationNavClick(event){const button=event.target.closest('[data-location-nav]');if(!button)return;const id=button.dataset.locationNav;if(!locations.some(v=>v.id===id))return;await applyCounterLocation(id)}
1025: async function loadLocations(){
1026:  locations=[];allLocations=[];$('location').innerHTML='<option value="">اختر موقع الرف</option>';
1027:  if(!session||!member){$('assignmentHint').textContent='لا توجد عملية جرد مسندة إلى حسابك.';renderLocationNavigation();updateShelfCameraAvailability();return false}
1028:  const {data:scope,error:scopeErr}=await sb.rpc('count_get_assignment_scope',{p_session_id:session.id});
1029:  if(scopeErr||scope?.has_assignments!==true||(!scope.all_locations&&!(scope.location_ids||[]).length)){
1030:   console.warn('Counter assignment scope denied or unavailable',scopeErr||scope);$('assignmentHint').textContent='لا يوجد إسناد نشط مثبت لك في هذه العملية. تواصل مع المشرف.';$('saveBtn').disabled=true;renderLocationNavigation();updateShelfCameraAvailability();return false;
1031:  }
1032:  let assigned=[];
1033:  if(scope.all_locations){for(let offset=0;offset<20000;offset+=1000){
1034:   const {data:page,error}=await sb.from('count_locations').select('id,name,code,location_type,parent_id,sort_order').eq('project_id',project.id).order('sort_order').order('id').range(offset,offset+999);
1035:   if(error){console.warn('Counter locations load failed',error);toast('تعذر تحميل المواقع. حاول مرة أخرى.',true);return false}assigned.push(...(page||[]));if((page||[]).length<1000)break;
1036:  }}else{const ids=[...new Set(scope.location_ids||[])];for(let offset=0;offset<ids.length;offset+=200){
1037:   const {data,error}=await sb.from('count_locations').select('id,name,code,location_type,parent_id,sort_order').eq('project_id',project.id).in('id',ids.slice(offset,offset+200));
1038:   if(error){console.warn('Counter assigned locations load failed',error);toast('تعذر تحميل المواقع المسندة. حاول مرة أخرى.',true);return false}assigned.push(...(data||[]));
1039:  }}
1040:  const byId=new Map(assigned.map(x=>[x.id,x]));let frontier=[...new Set(assigned.map(x=>x.parent_id).filter(x=>x&&!byId.has(x)))];
1041:  for(let depth=0;frontier.length&&depth<24;depth++){const next=[];for(let off=0;off<frontier.length;off+=200){
1042:   const {data,error}=await sb.from('count_locations').select('id,name,code,location_type,parent_id,sort_order').eq('project_id',project.id).in('id',frontier.slice(off,off+200));
1043:   if(error){console.warn('Counter parent location lookup failed',error);toast('تعذر التحقق من مسار الموقع المسند. أوقفنا الحفظ حتى اكتمال التحقق.',true);return false}for(const x of data||[])if(!byId.has(x.id)){byId.set(x.id,x);if(x.parent_id&&!byId.has(x.parent_id))next.push(x.parent_id)}
1044:  }frontier=[...new Set(next)]}
1045:  locations=assigned;allLocations=[...byId.values()];
1046:  $('assignmentHint').textContent=scope.all_locations?'تم إسناد العملية إليك على مستوى جميع مواقعها.':'تظهر لك المواقع المسندة إليك فقط؛ بقية مواقع المشروع غير متاحة في هذا التطبيق.';
1047:  $('location').innerHTML='<option value="">اختر موقع الرف</option>'+locations.map(x=>'<option value="'+x.id+'">'+esc(x.name)+' · '+esc(x.code||'')+'</option>').join('');for(const x of allLocations)counterCartLocations[x.id]=x;
1048:  const saved=productLocationId||$('location').value;if(saved&&!locations.some(x=>x.id===saved)){$('location').value='';$('locationBarcode').value='';$('locationScanState').textContent='الموقع المحفوظ في المسودة لم يعد ضمن نطاق إسنادك؛ اختر موقعاً مسنداً قبل الحفظ.'}else if(saved)$('location').value=saved;
1049:  renderLocationNavigation();updateShelfCameraAvailability();return true;
1050: }
1051: const SHELF_IMAGE_MAX_BYTES=10*1024*1024;
1052: const SHELF_IMAGE_EXTENSIONS=Object.freeze({'image/jpeg':'jpg','image/png':'png','image/webp':'webp'});
1053: let shelfImageFile=null,shelfPreviewObjectUrl=null,shelfImageContextSnapshot=null,shelfUploadInProgress=false;
1054: function shelfCameraContext(){
1055:  const locationId=$('location')?.value||'';
1056:  if(!navigator.onLine)return {ok:false,message:'يلزم اتصال بالإنترنت لرفع صورة الرف وتسجيلها.'};
1057:  if(!user?.id||!member?.id||member.status!=='active'||member.app_permission!=='app.counter.access')return {ok:false,message:'يلزم الدخول بحساب مندوب جرد نشط.'};
1058:  if(!project?.id||!session?.id||session.status!=='active')return {ok:false,message:'تصوير الرف متاح داخل جلسة جرد نشطة فقط.'};
1059:  if(!locationId||!locations.some(item=>item.id===locationId))return {ok:false,message:'اختر موقع الرف المسند إليك أولاً.'};
1060:  return {ok:true,projectId:project.id,sessionId:session.id,memberId:member.id,locationId};
1061: }
1062: function updateShelfCameraAvailability(){
1063:  const button=$('shelf-camera-button');if(!button)return;
1064:  const context=shelfCameraContext();
1065:  button.disabled=shelfUploadInProgress;
1066:  button.title=context.ok?'التقاط صورة للرف':context.message;
1067:  $('shelf-camera-hint').textContent=context.ok?'سيتم ربط الصورة بالمشروع والجلسة والموقع المحدد دون تغيير عمليات العد.':context.message;
1068:  if(!$('shelf-camera-preview').classList.contains('hidden'))$('shelf-upload-button').disabled=!shelfImageFile||!context.ok||shelfUploadInProgress;
1069: }
1070: function resetShelfPhotoDraft(){
1071:  shelfImageFile=null;shelfImageContextSnapshot=null;
1072:  if(shelfPreviewObjectUrl){URL.revokeObjectURL(shelfPreviewObjectUrl);shelfPreviewObjectUrl=null;}
1073:  $('shelf-preview-image').removeAttribute('src');$('shelf-image-file-info').textContent='';$('shelf-image-input').value='';
1074:  $('shelf-camera-preview').classList.add('hidden');$('shelf-upload-button').disabled=true;$('shelf-camera-status').textContent='';
1075:  updateShelfCameraAvailability();
1076: }
1077: function shelfFileSizeLabel(bytes){return bytes>=1048576?(bytes/1048576).toFixed(2)+' MiB':Math.ceil(bytes/1024)+' KiB'}
1078: function handleShelfImageSelection(event){
1079:  const file=event.target.files?.[0];if(!file)return;
1080:  const context=shelfCameraContext();
1081:  if(!context.ok){resetShelfPhotoDraft();toast(context.message,true);return;}
1082:  if(!Object.prototype.hasOwnProperty.call(SHELF_IMAGE_EXTENSIONS,file.type)){resetShelfPhotoDraft();toast('صيغة الصورة غير مدعومة. استخدم JPEG أو PNG أو WebP.',true);return;}
1083:  if(!Number.isFinite(file.size)||file.size<=0||file.size>SHELF_IMAGE_MAX_BYTES){resetShelfPhotoDraft();toast('حجم الصورة يجب أن يكون أكبر من صفر ولا يتجاوز 10 MiB.',true);return;}
1084:  if(shelfPreviewObjectUrl)URL.revokeObjectURL(shelfPreviewObjectUrl);
1085:  shelfImageFile=file;shelfImageContextSnapshot={projectId:context.projectId,sessionId:context.sessionId,memberId:context.memberId,locationId:context.locationId};
1086:  shelfPreviewObjectUrl=URL.createObjectURL(file);$('shelf-preview-image').src=shelfPreviewObjectUrl;
1087:  $('shelf-image-file-info').textContent=esc(file.name||'صورة الرف')+' · '+shelfFileSizeLabel(file.size)+' · '+esc(file.type);
1088:  $('shelf-camera-preview').classList.remove('hidden');$('shelf-upload-button').disabled=false;
1089:  $('shelf-camera-status').textContent='راجع الصورة قبل الحفظ. سيتم رفع الملف الأصلي دون ضغط أو إعادة تحجيم.';
1090:  updateShelfCameraAvailability();
1091: }
1092: async function uploadShelfImage(){
1093:  if(shelfUploadInProgress)return;
1094:  const context=shelfCameraContext();
1095:  if(!context.ok){toast(context.message,true);updateShelfCameraAvailability();return;}
1096:  const file=shelfImageFile,snapshot=shelfImageContextSnapshot;
1097:  if(!file||!snapshot){toast('التقط صورة الرف أولاً.',true);return;}
1098:  if(snapshot.projectId!==context.projectId||snapshot.sessionId!==context.sessionId||snapshot.memberId!==context.memberId||snapshot.locationId!==context.locationId){resetShelfPhotoDraft();toast('تغير المشروع أو الجلسة أو الموقع. التقط الصورة مرة أخرى بعد تحديد الموقع.',true);return;}
1099:  const extension=SHELF_IMAGE_EXTENSIONS[file.type];
1100:  if(!extension||file.size<=0||file.size>SHELF_IMAGE_MAX_BYTES){toast('ملف الصورة لم يعد صالحاً للرفع.',true);return;}
1101:  const fileName='shelf-'+Date.now()+'-'+crypto.randomUUID()+'.'+extension;
1102:  const storagePath=[context.projectId,context.sessionId,context.memberId,context.locationId,fileName].join('/');
1103:  const uploadButton=$('shelf-upload-button');
1104:  shelfUploadInProgress=true;uploadButton.disabled=true;uploadButton.textContent='جاري حفظ الصورة...';
1105:  $('shelf-camera-button').disabled=true;$('projectSwitch').disabled=true;$('location').disabled=true;
1106:  $('shelf-camera-status').textContent='جارٍ رفع الصورة الأصلية ثم تسجيل بياناتها للمراجعة.';
1107:  let uploaded=false;
1108:  try{
1109:   const {error:uploadError}=await sb.storage.from('shelf-images').upload(storagePath,file,{contentType:file.type,cacheControl:'3600',upsert:false});
1110:   if(uploadError)throw uploadError;uploaded=true;
1111:   const latest=shelfCameraContext();
1112:   if(!latest.ok||latest.projectId!==context.projectId||latest.sessionId!==context.sessionId||latest.memberId!==context.memberId||latest.locationId!==context.locationId){
1113:    const {error:cleanupError}=await sb.storage.from('shelf-images').remove([storagePath]);
1114:    if(cleanupError)console.error('Shelf image context-change cleanup failed',storagePath,cleanupError);else uploaded=false;
1115:    throw new Error('SHELF_IMAGE_CONTEXT_CHANGED');
1116:   }
1117:   const {error:recordError}=await sb.from('count_shelf_images').insert({
1118:    project_id:context.projectId,session_id:context.sessionId,member_id:context.memberId,location_id:context.locationId,
1119:    storage_path:storagePath,mime_type:file.type,size_bytes:file.size
1120:   });
1121:   if(recordError){
1122:    const {error:cleanupError}=await sb.storage.from('shelf-images').remove([storagePath]);
1123:    if(cleanupError)console.error('Shelf image rollback failed; retain this path for manual reconciliation:',storagePath,cleanupError);else uploaded=false;
1124:    throw recordError;
1125:   }
1126:   // Do not print public object URLs or storage paths to the browser console.
1127:   toast('تم حفظ صورة الرف وربطها بالمشروع والجلسة والموقع بنجاح.');resetShelfPhotoDraft();
1128:  }catch(error){
1129:   console.error('Shelf image upload failed',error,uploaded?{storagePath}:null);
1130:   $('shelf-camera-status').textContent=uploaded?'تعذر إكمال تسجيل الصورة؛ راجع سجل المتصفح قبل إعادة المحاولة.':'تعذر حفظ صورة الرف. راجع الاتصال وصلاحية الجلسة ثم أعد المحاولة.';
1131:   toast(error?.message==='SHELF_IMAGE_CONTEXT_CHANGED'?'تغير سياق الجرد أثناء الرفع؛ لم يتم اعتماد الصورة.':'تعذر حفظ الصورة. تحقق من الجلسة والاتصال.',true);
1132:  }finally{
1133:   shelfUploadInProgress=false;uploadButton.textContent='تأكيد وحفظ الصورة';$('projectSwitch').disabled=false;$('location').disabled=false;
1134:   updateShelfCameraAvailability();
1135:  }
1136: }
1137: 
1138: 
1139: function esc(s){return String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]))}
1140: const PRODUCT_IMAGE_FALLBACK='data:image/svg+xml,%3Csvg xmlns="http://www.w3.org/2000/svg" width="80" height="80"%3E%3Crect width="100%25" height="100%25" rx="12" fill="%23edf2f4"/%3E%3C/svg%3E';
1141: function isCatalogProductImagePath(reference,catalogProductId){
1142:  const value=String(reference??''),prefix='catalog/products/'+String(catalogProductId||'')+'/';
1143:  if(!catalogProductId||!value.startsWith(prefix))return false;
1144:  const filename=value.slice(prefix.length);
1145:  return /^[A-Za-z0-9][A-Za-z0-9._-]{0,180}$/.test(filename)&&/\.(jpg|jpeg|png)$/i.test(filename);
1146: }
1147: function isProjectProductImagePath(reference,projectId,catalogProductId=null){
1148:  const value=String(reference??''),prefix=String(projectId||'')+'/products/';
1149:  if(projectId&&value.startsWith(prefix)){
1150:   const filename=value.slice(prefix.length);
1151:   return /^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$/.test(filename)&&/\.(jpg|jpeg|png)$/i.test(filename);
1152:  }
1153:  return isCatalogProductImagePath(value,catalogProductId);
1154: }
1155: function safeExternalProductImageUrl(reference){
1156:  const value=String(reference??'').trim();
1157:  try{
1158:   const url=new URL(value);
1159:   if(url.protocol!=='https:'||!url.hostname||url.username||url.password||/[\\\s]/.test(value)
1160:      ||/\/storage\/v1\/object\/sign\//i.test(url.pathname)||url.searchParams.has('token')||url.searchParams.has('expiresIn'))return '';
1161:   return url.href;
1162:  }catch(_){return ''}
1163: }
1164: async function resolveProductImageUrl(reference,projectId,catalogProductId=null){
1165:  const externalUrl=safeExternalProductImageUrl(reference);
1166:  if(externalUrl)return externalUrl;
1167:  if(!isProjectProductImagePath(reference,projectId,catalogProductId))return '';
1168:  try{
1169:   const {data,error}=await sb.storage.from('counting-product-images').createSignedUrl(reference,3600);
1170:   if(error){console.warn('Counter product image signing failed',error);return ''}
1171:   return data?.signedUrl||'';
1172:  }catch(error){console.warn('Counter product image resolution failed',error);return ''}
1173: }
1174: async function showProductImage(reference,productId,projectId,catalogProductId=null){
1175:  const image=$('productImage');
1176:  image.onerror=()=>{image.onerror=null;image.src=PRODUCT_IMAGE_FALLBACK};
1177:  image.src=PRODUCT_IMAGE_FALLBACK;
1178:  image.alt='صورة '+String(product?.id===productId?(product.name||product.sku||'الصنف'):'الصنف');
1179:  const resolvedUrl=await resolveProductImageUrl(reference,projectId,catalogProductId);
1180:  if(!resolvedUrl||project?.id!==projectId||product?.id!==productId)return;
1181:  image.src=resolvedUrl;
1182: }
1183: function counterProductDecimalPrecision(product){
1184:  const units=Array.isArray(product?.units)?product.units:[],meta=units.find(row=>row&&typeof row==='object'&&row.__countflow_unit_meta===true);
1185:  const value=Number(meta?.decimal_precision);
1186:  if(Number.isInteger(value)&&value>=0&&value<=6)return value;
1187:  const unit=String(product?.base_unit||'').normalize('NFKC').trim().toLocaleLowerCase().replace(/[ًٌٍَُِّْـ]/g,'');
1188:  if(['each','ea','pc','pcs','piece','pieces','unit','units','عدد','قطعة','وحدة','حبة'].includes(unit))return 0;
1189:  return 3;
1190: }
1191: function counterProductQuantityStep(product){
1192:  const precision=counterProductDecimalPrecision(product);
1193:  return precision===0?'1':'0.'+'0'.repeat(Math.max(0,precision-1))+'1';
1194: }
1195: function applyCounterProductPrecision(product){
1196:  const precision=counterProductDecimalPrecision(product),input=$('quantity');
1197:  input.step=counterProductQuantityStep(product);input.inputMode='decimal';
1198:  let hint=$('quantityPrecisionHint');
1199:  if(!hint){hint=document.createElement('small');hint.id='quantityPrecisionHint';hint.className='muted';$('quantity').closest('.qty').insertAdjacentElement('afterend',hint);}
1200:  hint.textContent=precision===0?'هذا الصنف يُعد بأعداد صحيحة دون كسور.':'يسمح حتى '+precision+' منازل عشرية لهذا الصنف.';
```

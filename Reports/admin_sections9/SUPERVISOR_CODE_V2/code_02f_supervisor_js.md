# Supervisor JavaScript — 1021–1198

Source range: Countflow-supervisor.html 1021–1198 (verbatim).

~~~javascript
 const latest=new Map();for(const p of presence.data||[])if(!latest.has(p.member_id))latest.set(p.member_id,p);
 const loc=Object.fromEntries(locationRows.map(v=>[v.id,v.name]));
 const people=(team.data||[]).map(m=>{const p=latest.get(m.id),stale=!p||Date.now()-new Date(p.last_seen_at).getTime()>90000,state=stale?'offline':p.presence_state,label=state==='online'?'متصل':state==='idle'?'خامل':'غير متصل';return '<div class="row" style="padding:8px;border-bottom:1px solid #eee"><span class="grow">'+esc(m.display_name)+' <small class="muted">'+esc(roleLabel(m.role))+'</small></span><span class="pill">'+label+'</span><small class="muted">'+esc(loc[p?.current_location_id]||'—')+' · '+(p?new Date(p.last_seen_at).toLocaleTimeString('ar-EG'):'لم يسجل حضوراً')+'</small></div>'}).join('');
 const names=Object.fromEntries((team.data||[]).map(v=>[v.id,v.display_name]));
 const deviceRows=(devices.data||[]).map(d=>'<div class="row" style="padding:8px;border-bottom:1px solid #eee"><div class="grow"><b>'+esc(names[d.member_id]||'عضو')+' · '+esc(d.device_label||'جهاز ويب')+'</b><br><small class="muted">'+esc(d.platform==='android'?'هاتف Android':d.platform==='ios'?'هاتف iPhone':d.platform?'جهاز كمبيوتر':'جهاز غير محدد')+' · '+(d.last_seen_at?new Date(d.last_seen_at).toLocaleString('ar-EG'):'—')+'</small></div><span class="pill">'+(d.status==='active'?'نشط':d.status==='pending'?'بانتظار الاعتماد':'غير متاح')+'</span></div>').join('');
 $('teamPulse').innerHTML='<b>حضور الفريق</b>'+(people||'<p class="muted">لا يوجد فريق.</p>')+'<div style="margin-top:12px"><b>الأجهزة المسجلة — عرض فقط</b>'+(deviceRows||'<p class="muted">لا توجد أجهزة مسجلة.</p>')+'</div>';
}
let refreshTimer=null,cockpitRefreshBusy=false;
async function refreshCockpitAuthoritatively(){
 if(!project||document.hidden||cockpitRefreshBusy)return;cockpitRefreshBusy=true;
 try{
  const previousSessionId=session?.id||null;await loadSessions();
  if((session?.id||null)!==previousSessionId){
   if(!$('entryDetailModal').classList.contains('hidden'))closeEntryDetails();
   if(!$('rotationModal').classList.contains('hidden'))closeRotationModal();
   await Promise.all([loadProducts(),subscribe()]);
  }
  await loadSupervisorTab();
 }catch(e){console.warn('[CountFlow Supervisor] authoritative refresh failed:',e);toast('تعذر تحديث بيانات التبويب الحالية؛ ستتم إعادة المحاولة.')}
 finally{cockpitRefreshBusy=false}
}
async function handleMembershipBroadcast(msg){
 const p=msg.payload||msg,table=p.table||p.data?.table,row=p.record||p.new||p.data?.record;
 if(table==='count_sessions'){
  try{await loadProjects(row?.project_id||null);}
  catch(error){console.warn('[CountFlow Supervisor] membership refresh failed',error);toast('تعذر تحديث تكليفات المشرف. تحقق من الاتصال.',true)}
  return;
 }
 if(table==='count_members'&&(row?.id===member?.id||row?.user_id===user?.id)){
  try{
   const {data,error}=await sb.rpc('count_my_project_app_memberships',{p_permission_code:'app.supervisor.access'});
   if(error)throw error;
   supervisorMemberships=(Array.isArray(data)?data:[]).filter(x=>x&&x.id&&x.project_id&&x.status==='active');
   await loadProjects(project?.id||member?.project_id||null);
  }catch(error){console.warn('[CountFlow Supervisor] membership refresh failed',error)}
  return;
 }
 handleBroadcast(msg);
}
function handleBroadcast(msg){
 const p=msg.payload||msg,table=p.table||p.data?.table,row=p.record||p.new||p.data?.record;
 if(table==='count_entries'&&entryDetailState.productId&&row?.product_id===entryDetailState.productId&&!$('entryDetailModal').classList.contains('hidden')){
  entryDetailState.busy=false;loadEntryDetailPage(true);
 }
 if(['count_entries','count_presence','count_alerts','count_sessions','count_members','count_assignments','count_devices','count_session_teams','count_session_team_members','count_team_members','count_pending_intakes','count_pending_intake_resolutions'].includes(table))refreshCockpitAuthoritatively();
 else if(table==='count_locations')loadLocations();
 else refreshCockpit();
}
function refreshCockpit(){clearTimeout(refreshTimer);refreshTimer=setTimeout(()=>refreshCockpitAuthoritatively(),350)}
async function subscribe(){
 if(channel){await Promise.all(channel.map(c=>sb.removeChannel(c)))}
 await sb.realtime.setAuth();
 const status=s=>{
  $('connection').textContent=s==='SUBSCRIBED'?'● متابعة محدثة تلقائياً':'● التحديث الفوري غير متاح · تحقق دوري';
  $('liveBadge').textContent='مزامنة دورية';
 };
 const membershipChannels=(supervisorMemberships||[]).filter(x=>x.status==='active'&&x.id).map(x=>
  sb.channel('countflow:member:'+x.id,{config:{private:true}})
   .on('broadcast',{event:'INSERT'},handleMembershipBroadcast).on('broadcast',{event:'UPDATE'},handleMembershipBroadcast).on('broadcast',{event:'DELETE'},handleMembershipBroadcast)
   .subscribe(status)
 );
 const sessionChannel=session?sb.channel('countflow:session:'+session.id,{config:{private:true}})
  .on('broadcast',{event:'INSERT'},handleBroadcast).on('broadcast',{event:'UPDATE'},handleBroadcast).on('broadcast',{event:'DELETE'},handleBroadcast)
  .on('postgres_changes',{event:'INSERT',schema:'public',table:'count_shelf_images',filter:'session_id=eq.'+session.id},()=>{if(activeSupervisorTab()==='team')loadShelfImages()})
  .subscribe(status):null;
 channel=[...membershipChannels,...(sessionChannel?[sessionChannel]:[])];
}
async function retrySupervisorAuthentication(){
 const button=$('loginBtn');button.disabled=true;$('loginError').textContent='';
 try{
  const {data:current,error:sessionError}=await sb.auth.getSession();
  if(sessionError)throw sessionError;
  if(!current?.session){
   const email=$('email').value.trim(),password=$('password').value;
   if(!email||!password)throw new Error('أدخل البريد الإلكتروني وكلمة المرور.');
   const {error}=await sb.auth.signInWithPassword({email,password});if(error)throw error;
  }
  await auth();
 }catch(error){
  console.warn('[CountFlow Supervisor] authentication retry failed',error);
  $('loginError').textContent=friendlyErrorMessage(error);
  $('loginLogoutBtn').style.display='inline-flex';
 }finally{button.disabled=false}
}
$('loginBtn').onclick=retrySupervisorAuthentication;
window.addEventListener('online',()=>{if(user)auth().catch(error=>{console.warn('[CountFlow Supervisor] reconnect verification failed',error);$('loginError').textContent=friendlyErrorMessage(error)})});$('loginLogoutBtn').onclick=async()=>{const {error}=await sb.auth.signOut();if(error){$('loginError').textContent=friendlyErrorMessage(error);return}user=null;supervisorMemberships=[];member=null;$('loginError').textContent='';$('loginLogoutBtn').style.display='none'};
$('projectSelect').onchange=async()=>{
 project=projects.find(x=>x.id===$('projectSelect').value);
 member=supervisorMemberships.find(x=>x.project_id===project?.id&&x.status==='active')||null;
 session=null;heatmapLocationFilter=undefined;
 await loadAll();
};
$('assignTask').onclick=async()=>{
 if(!session)return toast('لا توجد عملية محددة.');
 if(!['planned','active','paused','review'].includes(session.status))return toast('لا يمكن تعديل فريق عملية مكتملة أو ملغاة.');
 const memberId=$('assignMember').value,locationId=$('assignLocation').value||null;if(!memberId)return toast('اختر مندوباً');
 if(!countCapableMembers.some(candidate=>String(candidate.id)===String(memberId)))return toast('المندوب المحدد غير متاح للإسناد إلى هذه العملية.',true);
 if(locationId&&!assignableLocationsForSession().some(row=>String(row.id)===String(locationId)))return toast('الموقع خارج نطاق العملية المحدد؛ اختر موقعاً تابعاً لها.',true);
 const existing=assignmentRows.find(x=>x.member_id===memberId&&(x.location_id||null)===locationId);
 if(existing&&['assigned','active','done'].includes(existing.status))return toast('هذا العضو مسند بالفعل إلى النطاق المحدد.',true);
 const overlapping=assignmentRows.some(x=>x.member_id===memberId&&x.id!==existing?.id&&['assigned','active','paused','done'].includes(x.status)&&supervisorAssignmentScopesOverlap(locationId,x.location_id||null));
 if(overlapping)return toast('هذا العضو مسند بالفعل إلى نطاق متداخل في العملية.',true);
 let error=null;
 if(existing?.status==='paused')({error}=await sb.rpc('count_rotate_session_member',{p_session_id:session.id,p_member_id:memberId,p_location_id:locationId,p_action:'resume',p_replacement_member_id:null}));
 else ({error}=await sb.from('count_assignments').upsert({project_id:project.id,session_id:session.id,member_id:memberId,location_id:locationId,status:'assigned'},{onConflict:'session_id,member_id,location_id'}));
 if(error){console.warn('Supervisor assignment failed',error);toast(friendlyErrorMessage(error),true)}
 else{toast(existing?.status==='paused'?'تم استئناف الإسناد.':'تم إسناد العضو إلى العملية.');await loadAssignments();await Promise.all([loadPresence(),loadKpis()])}
};
async function refreshSupervisorMembershipsIfAvailable(){
 if(!user||project||(supervisorMemberships||[]).length||document.hidden)return;
 const {data,error}=await sb.rpc('count_my_project_app_memberships',{p_permission_code:'app.supervisor.access'});
 if(error){console.warn('[CountFlow Supervisor] membership recheck failed',error);return}
 const active=(Array.isArray(data)?data:[]).filter(x=>x&&x.id&&x.project_id&&x.status==='active');
 if(!active.length)return;
 supervisorMemberships=active;member=active[0];await subscribe();await loadProjects(member.project_id);
}
setInterval(()=>{
 if(document.hidden)return;
 if(project)refreshCockpitAuthoritatively().catch(e=>console.warn('[CountFlow Supervisor] poll failed:',e));
 else if(user&&!(supervisorMemberships||[]).length)refreshSupervisorMembershipsIfAvailable().catch(e=>console.warn('[CountFlow Supervisor] membership poll failed:',e));
},30000);
document.addEventListener('visibilitychange',()=>{if(!document.hidden&&project)refreshCockpitAuthoritatively()});
document.addEventListener('click',event=>{const button=event.target.closest?.('[data-product-variance-detail]');if(button){event.preventDefault();openProductVarianceDetails(button.dataset.productVarianceDetail,button.dataset.productVarianceName||button.textContent.trim())}});
$('liveRows').addEventListener('click',event=>{const row=event.target.closest('tr[data-entry-product]');if(row)openEntryDetails(row.dataset.entryProduct,row.dataset.entryName)});
$('liveRows').addEventListener('keydown',event=>{if(event.key==='Enter'||event.key===' '){const row=event.target.closest('tr[data-entry-product]');if(row){event.preventDefault();openEntryDetails(row.dataset.entryProduct,row.dataset.entryName)}}});
$('closeEntryDetails').onclick=closeEntryDetails;
$('entryDetailModal').addEventListener('click',event=>{if(event.target===$('entryDetailModal'))closeEntryDetails()});
$('entryDetailPrev').onclick=()=>{if(entryDetailState.page>0){entryDetailState.page--;loadEntryDetailPage()}};
$('entryDetailNext').onclick=()=>{if((entryDetailState.page+1)*entryDetailState.pageSize<entryDetailState.total){entryDetailState.page++;loadEntryDetailPage()}};
$('refreshEntryDetails').onclick=()=>{entryDetailState.page=0;loadEntryDetailPage()};
$('entryDetailLocation').onchange=()=>{entryDetailState.locationId=$('entryDetailLocation').value;entryDetailState.page=0;loadEntryDetailPage()};
$('entryDetailMember').onchange=()=>{entryDetailState.memberId=$('entryDetailMember').value;entryDetailState.page=0;loadEntryDetailPage()};
$('entryDetailSearch').oninput=()=>{entryDetailState.search=$('entryDetailSearch').value;entryDetailState.page=0;clearTimeout(entryDetailSearchTimer);entryDetailSearchTimer=setTimeout(()=>loadEntryDetailPage(),250)};
document.addEventListener('keydown',event=>{if(event.key==='Escape'&&!$('entryDetailModal').classList.contains('hidden'))closeEntryDetails()});
$('refreshLive').onclick=()=>refreshCockpitAuthoritatively();$('refreshShelfImages').onclick=loadShelfImages;$('refreshPendingIntakes').onclick=loadPendingIntakes;$('refreshHeatmap').onclick=refreshHeatmapAuthoritatively;$('heatmapSearch').addEventListener('input',()=>renderHeatmap(heatmapData));$('heatmapFilter').addEventListener('change',()=>renderHeatmap(heatmapData));$('heatmapGrid').addEventListener('click',handleHeatmapClick);$('heatmapGrid').addEventListener('keydown',handleHeatmapKeydown);$('heatmapClear').onclick=()=>{heatmapLocationFilter=undefined;$('heatmapClear').classList.add('hidden');loadLive()};setInterval(()=>{if(project&&session&&!document.hidden&&activeSupervisorTab()==='today')refreshHeatmapAuthoritatively()},10000);document.addEventListener('visibilitychange',()=>{if(!document.hidden&&project&&session&&activeSupervisorTab()==='today')refreshHeatmapAuthoritatively()});
async function fetchAllRows(table,columns,filters=[]){const maxRows=200000,pageSize=1000;let all=[],offset=0;while(offset<maxRows){let q=sb.from(table).select(columns);for(const f of filters){if(f.op==='eq')q=q.eq(f.key,f.value);else if(f.op==='in')q=q.in(f.key,f.value)}const {data,error}=await q.order('id',{ascending:true}).range(offset,offset+pageSize-1);if(error)throw error;const rows=data||[];all=all.concat(rows);if(rows.length<pageSize)return all;offset+=pageSize}let countQuery=sb.from(table).select('id',{count:'exact',head:true});for(const f of filters){if(f.op==='eq')countQuery=countQuery.eq(f.key,f.value);else if(f.op==='in')countQuery=countQuery.in(f.key,f.value)}const {count,error}=await countQuery;if(error)throw error;if((count||0)>maxRows)throw new Error('FETCH_LIMIT_EXCEEDED:'+table+':'+maxRows);return all}
function activateSupervisorTab(button,moveFocus=false){
 const tab=button?.dataset.tab;if(!['today','operations','team','kpis'].includes(tab))return;
 document.querySelectorAll('.nav-tabs [data-tab]').forEach(item=>{
  const selected=item===button;item.classList.toggle('active',selected);item.setAttribute('aria-selected',selected?'true':'false');item.tabIndex=selected?0:-1;
 });
 ['today','operations','team','kpis'].forEach(name=>$('tab-'+name).classList.toggle('hidden',name!==tab));
 if(moveFocus)button.focus();
 const work=loadSupervisorTab(tab);
 Promise.resolve(work).catch(error=>{console.warn('[CountFlow Supervisor] tab load failed:',error);toast('تعذر تحميل بيانات هذا القسم. حاول التحديث.',true)});
}
const supervisorTablist=document.querySelector('.nav-tabs');
const supervisorTabButtons=[...supervisorTablist.querySelectorAll('[data-tab]')];
supervisorTabButtons.forEach(button=>button.addEventListener('click',()=>activateSupervisorTab(button)));
supervisorTablist.addEventListener('keydown',event=>{
 const current=event.target.closest('[data-tab]');if(!current)return;
 const index=supervisorTabButtons.indexOf(current);let next=index;
 if(event.key==='ArrowLeft')next=(index+1)%supervisorTabButtons.length;
 else if(event.key==='ArrowRight')next=(index-1+supervisorTabButtons.length)%supervisorTabButtons.length;
 else if(event.key==='Home')next=0;
 else if(event.key==='End')next=supervisorTabButtons.length-1;
 else return;
 event.preventDefault();activateSupervisorTab(supervisorTabButtons[next],true);
});
$('todayOperations').addEventListener('click',event=>{const card=event.target.closest('[data-open-session]');if(card)selectSession(card.dataset.openSession)});document.addEventListener('click',event=>{const button=event.target.closest?.('[data-open-mission-team]');if(button){event.preventDefault();event.stopPropagation();openMissionTeamManager(button.dataset.openMissionTeam)}});
$('operationsList').addEventListener('click',event=>{const card=event.target.closest('[data-open-session]');if(card)selectSession(card.dataset.openSession)});
$('operationSearch').addEventListener('input',renderOperationLists);$('operationStatusFilter').addEventListener('change',renderOperationLists);
$('assignmentList').addEventListener('click',event=>{
 const rotate=event.target.closest('[data-rotate-assignment]'),resume=event.target.closest('[data-resume-assignment]');
 if(rotate)openRotationModal(rotate.dataset.rotateAssignment,rotate.dataset.locationId||null);
 if(resume){rotationContext={memberId:resume.dataset.resumeAssignment,locationId:resume.dataset.locationId||null};runRotation('resume')}
});
$('closeRotation').onclick=closeRotationModal;$('rotationModal').addEventListener('click',event=>{if(event.target===$('rotationModal'))closeRotationModal()});
$('confirmRotation').onclick=()=>runRotation('replace');$('pauseOnly').onclick=()=>runRotation('pause');$('refreshKpis').onclick=loadKpis;
const installController=window.CF_Core.createInstallController(state=>{$('installApp').style.display=state.installed?'none':'inline-flex';$('installApp').disabled=false});
$('installApp').onclick=async()=>{
 try{const choice=await installController.prompt();if(choice){toast(choice.outcome==='accepted'?'تم تثبيت التطبيق.':'لم يكتمل التثبيت.');return}
  const ios=/iphone|ipad|ipod/i.test(navigator.userAgent),message=ios?'افتح التطبيق في Safari ثم اختر مشاركة ثم إضافة إلى الشاشة الرئيسية.':'من قائمة المتصفح اختر تثبيت التطبيق أو إضافة إلى الشاشة الرئيسية.';
  if(window.Swal?.fire)await window.Swal.fire({title:'تثبيت CountFlow Supervisor',text:message,confirmButtonText:'حسناً',confirmButtonColor:'#2563eb'});else toast(message);
 }catch(error){console.warn('Supervisor install prompt failed',error);toast('تعذر بدء التثبيت من المتصفح.',true)}
};
$('logout')?.addEventListener('click',()=>sb.auth.signOut().then(()=>location.reload()));auth().catch(e=>{console.error('[CountFlow Supervisor] boot failed',e);$('loginError').textContent=friendlyErrorMessage(e)});
})();
~~~

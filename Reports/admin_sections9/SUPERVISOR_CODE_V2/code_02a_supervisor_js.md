# Supervisor JavaScript — 3–23 + 92–260

Source range: Countflow-supervisor.html 3–23 + 92–260 (verbatim).

~~~javascript
/* Supervisor-only dependency bootstrap: a failed CDN must never leave a blank app shell. */
window.CF_SUPABASE_READY=(async function(){
 if(window.supabase&&typeof window.supabase.createClient==='function')return true;
 var sources=['https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2','https://unpkg.com/@supabase/supabase-js@2'];
 var failures=[];
 for(var i=0;i<sources.length;i++){
  try{
   await new Promise(function(resolve,reject){
    var script=document.createElement('script'),settled=false;
    var timer=setTimeout(function(){if(settled)return;settled=true;script.remove();reject(new Error('SUPABASE_CDN_TIMEOUT'))},12000);
    script.src=sources[i];script.async=true;
    script.onload=function(){if(settled)return;settled=true;clearTimeout(timer);resolve()};
    script.onerror=function(){if(settled)return;settled=true;clearTimeout(timer);script.remove();reject(new Error('SUPABASE_CDN_LOAD_FAILED'))};
    document.head.appendChild(script);
   });
   if(window.supabase&&typeof window.supabase.createClient==='function')return true;
   throw new Error('SUPABASE_CREATE_CLIENT_UNAVAILABLE');
  }catch(error){failures.push(String(error&&error.message||error))}
 }
 var error=new Error('COUNTFLOW_SUPABASE_LIBRARY_UNAVAILABLE');error.details=failures;throw error;
})();
<script>
(async()=>{
 try{
  await window.CF_SUPABASE_READY;
  if(!window.CF_Core||typeof window.CF_Core.createClient!=='function')throw new Error('COUNTFLOW_CORE_UNAVAILABLE');
 }catch(error){
  console.error('[CountFlow Supervisor] startup dependency unavailable',error);
  const message=document.getElementById('loginError'),button=document.getElementById('loginBtn');
  if(message)message.textContent='تعذر تحميل مكونات الدخول. تحقق من الاتصال ثم أعد المحاولة.';
  if(button){button.textContent='إعادة المحاولة';button.onclick=()=>location.reload()}
  return;
 }
 const URL=window.CF_Core.SUPABASE_URL,KEY=window.CF_Core.PUBLISHABLE_KEY;const sb=window.CF_Core.createClient({auth:{persistSession:true,autoRefreshToken:true,detectSessionInUrl:true}});const $=x=>document.getElementById(x);let user,member,supervisorMemberships=[],projects=[],project,session,sessionRows=[],channel,productRows=[],locationRows=[],assignmentRows=[],projectMembers=[],countCapableMembers=[],sessionKpiData=null,memberKpiRows=[],rotationContext=null,reconciliationRunId=null,importMapping={},importMappingId=null,importSourceFormat='csv',heatmapData=null,heatmapLocationFilter=undefined,heatmapPollBusy=false,supervisorPendingIntakes=[],supervisorPendingResolutions=[],supervisorPendingRequest=0,unknownCountEntriesRequest=0,productVarianceRequest=0,entryDetailSearchTimer=null,entryDetailMembers=[],locationVarianceRequest=0,entryDetailState={productId:null,productName:'',page:0,pageSize:50,total:0,busy:false,requestToken:0,locationId:'',memberId:'',search:''};
sb.auth.onAuthStateChange((event)=>{
 if(event!=='SIGNED_OUT')return;
 user=null;member=null;supervisorMemberships=[];projects=[];project=null;session=null;
 if(channel){channel.forEach(item=>sb.removeChannel(item).catch(error=>console.warn('[CountFlow Supervisor] channel cleanup failed',error)));channel=null}
 $('app').classList.add('hidden');$('login').classList.remove('hidden');$('who').textContent='غير متصل';$('logout').style.display='none';
 $('loginError').textContent='انتهت جلسة الدخول. سجّل الدخول مرة أخرى.';
});
function toast(s,bad=false){$('toast').textContent=s;$('toast').classList.toggle('bad',!!bad);$('toast').classList.remove('hidden');setTimeout(()=>$('toast').classList.add('hidden'),3600)}
function friendlyErrorMessage(error){const raw=String(error?.message||error||'');if(/invalid login credentials|invalid credentials/i.test(raw))return 'بيانات الدخول غير صحيحة. راجع البريد وكلمة المرور.';if(/network|fetch|timeout|503|502/i.test(raw))return 'تعذر الاتصال بالخدمة حالياً. تحقق من الاتصال ثم أعد المحاولة.';return 'تعذر إتمام العملية. حاول مرة أخرى أو تواصل مع مالك المنظومة.'}
function alertDetailsSummary(details){const d=details&&typeof details==='object'?details:{},parts=[];if(d.product_name||d.item_name)parts.push('الصنف: '+(d.product_name||d.item_name));if(d.location_name||d.location_code)parts.push('الموقع: '+(d.location_name||d.location_code));if(d.quantity!==undefined)parts.push('الكمية: '+d.quantity);if(d.threshold!==undefined)parts.push('الحد: '+d.threshold);if(d.reason)parts.push('السبب: '+d.reason);return parts.join(' · ')||'تفاصيل التنبيه محفوظة في سجل المتابعة.'}
function statusLabel(value){const map={planned:'مخططة',active:'قيد التنفيذ',paused:'متوقفة مؤقتاً',review:'قيد المراجعة',completed:'مكتملة',cancelled:'ملغاة',open:'مفتوحة',acknowledged:'تم الاطلاع',resolved:'تم الحل',online:'متصل',idle:'غير نشط',offline:'غير متصل',pending:'بانتظار الاعتماد',assigned:'مسندة',in_progress:'قيد التنفيذ',escalated:'مصعّدة',critical:'حرج',high:'مرتفع',medium:'متوسط',low:'منخفض',removed:'مسحوبة',revoked:'مبطل','غير مسند':'غير مسند'};return map[value]||'—'}
function alertTypeLabel(value){const map={quantity_spike:'ارتفاع غير معتاد في الكمية',duplicate_scan:'تكرار المسح',recount_variance:'فرق في إعادة العد',coverage_gap:'موقع لم يكتمل عده',unknown_product:'صنف غير معروف',duplicate_count:'تكرار العد',unexpected_product:'صنف غير متوقع',missed_location:'موقع لم تتم تغطيته',device_queue_pending:'عمليات تنتظر المزامنة'};return map[value]||'تنبيه تشغيلي'}
function roleLabel(value){const map={supervisor:'مشرف جرد',counter:'مندوب جرد',auditor:'مراجع'};return map[value]||'عضو'}
function esc(s){return String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]))}
async function confirmSupervisorAction(message){
 if(!window.Swal||typeof window.Swal.fire!=='function'){toast('تعذر تحميل نافذة التأكيد الآمنة؛ لم يتم تنفيذ الإجراء.',true);return false}
 const result=await window.Swal.fire({
  icon:'warning',title:'تأكيد الإجراء',text:String(message||'هل تريد متابعة هذا الإجراء؟'),
  showCancelButton:true,confirmButtonText:'تأكيد',cancelButtonText:'إلغاء',
  confirmButtonColor:'#dc2626',cancelButtonColor:'#64748b',reverseButtons:true,
  focusCancel:true,allowOutsideClick:false,allowEscapeKey:true
 });
 return result.isConfirmed===true;
}
async function auth(){
 const {data:authState,error:sessionError}=await sb.auth.getSession();
 if(sessionError){
  console.error('[CountFlow Supervisor] session restore failed',sessionError);
  $('loginError').textContent=friendlyErrorMessage(sessionError);
  $('loginLogoutBtn').classList.remove('hidden');$('loginLogoutBtn').style.display='inline-flex';
  return;
 }
 const s=authState?.session;if(!s){$('loginLogoutBtn').classList.add('hidden');return;}
 user=s.user;
 const {data:supervisors,error}=await sb.rpc('count_my_project_app_memberships',{p_permission_code:'app.supervisor.access'});
 if(error){
  console.error('[CountFlow Supervisor] membership lookup failed',{code:error.code||null,message:error.message||String(error)});
  $('loginError').textContent='تم التحقق من الدخول، لكن تعذر التحقق من عضوية المشرف حالياً. لم يتم تسجيل خروجك؛ تحقق من الاتصال وحاول مجدداً.';
  $('loginLogoutBtn').classList.remove('hidden');$('loginLogoutBtn').style.display='inline-flex';
  return;
 }
 const allowedSupervisors=(Array.isArray(supervisors)?supervisors:[]).filter(x=>x&&x.id&&x.project_id&&x.status==='active');
 if(!allowedSupervisors.length){
  const {data:accountSupervisorAccess,error:accountRoleError}=await sb.rpc('count_my_account_app_role',{p_permission_code:'app.supervisor.access'});
  if(accountRoleError){
   console.error('[CountFlow Supervisor] account role fallback lookup failed',{code:accountRoleError.code||null,message:accountRoleError.message||String(accountRoleError)});
   $('loginError').textContent='تم التحقق من الدخول، لكن تعذر التحقق من صلاحية حساب المشرف حالياً. لم يتم تسجيل خروجك؛ أعد المحاولة.';
   $('loginLogoutBtn').classList.remove('hidden');$('loginLogoutBtn').style.display='inline-flex';
   return;
  }
  if(accountSupervisorAccess!==true){
   console.info('[CountFlow Supervisor] authenticated account has no supervisor permission');
   $('loginError').textContent='هذا الحساب لا يملك صلاحية مشرف الجرد.';
   $('loginLogoutBtn').classList.remove('hidden');$('loginLogoutBtn').style.display='inline-flex';
   return;
  }
  supervisorMemberships=[];member=null;
  $('loginError').textContent='';$('loginLogoutBtn').classList.add('hidden');
  $('login').classList.add('hidden');$('app').classList.remove('hidden');
  $('supervisorNoMembership').classList.add('hidden');
  $('who').textContent=user.user_metadata?.counting_display_name||user.email||'مشرف الجرد';
  $('logout').style.display='inline-flex';
  try{await subscribe();await loadProjects()}catch(error){
   console.warn('[CountFlow Supervisor] empty-assignment bootstrap failed',error);
   $('loginError').textContent='تم تسجيل الدخول، لكن تعذر تحميل مساحة المشرف. تحقق من الاتصال ثم أعد المحاولة.';
   $('loginLogoutBtn').classList.remove('hidden');$('loginLogoutBtn').style.display='inline-flex';
  }
  return;
 }
 supervisorMemberships=allowedSupervisors;
 const allowedProjectIds=[...new Set(allowedSupervisors.map(x=>x.project_id).filter(Boolean))];
 if(!allowedProjectIds.length){
  $('loginError').textContent='لا توجد ملفات تكليف مرتبطة بعضوية مشرف نشطة.';
  $('loginLogoutBtn').classList.remove('hidden');$('loginLogoutBtn').style.display='inline-flex';
  return;
 }
 member=allowedSupervisors[0];
 $('loginError').textContent='';
 $('loginLogoutBtn').classList.add('hidden');
 $('login').classList.add('hidden');$('app').classList.remove('hidden');
 $('who').textContent=member.display_name||user.email;$('logout').style.display='inline-flex';
 try{await subscribe();await loadProjects()}catch(error){
  console.warn('[CountFlow Supervisor] project bootstrap failed',error);
  $('app').classList.add('hidden');$('login').classList.remove('hidden');
  $('loginError').textContent='تم التحقق من الحساب لكن تعذر تحميل ملف التكليف. تحقق من الاتصال ثم أعد المحاولة.';
  $('loginLogoutBtn').classList.remove('hidden');$('loginLogoutBtn').style.display='inline-flex';
  $('loginBtn').textContent='إعادة المحاولة';
  return;
 }
}
async function loadProjects(preferredProjectId=null){
 const allowedProjectIds=[...new Set((supervisorMemberships||[]).filter(x=>x.status==='active').map(x=>x.project_id).filter(Boolean))];
 if(!allowedProjectIds.length){
  projects=[];project=null;member=null;session=null;sessionRows=[];projectMembers=[];assignmentRows=[];countCapableMembers=[];locationRows=[];
  $('projectSelect').innerHTML='<option value="">لا يوجد تكليف نشط</option>';$('projectSelect').value='';$('projectSelect').disabled=true;
  $('monitorSessionSelect').innerHTML='<option value="">لا توجد مهام مسندة إليك حالياً</option>';$('monitorSessionSelect').value='';$('monitorSessionSelect').disabled=true;
  $('projectTitle').textContent='لا توجد مهام مسندة إليك حالياً';$('projectCode').textContent='';
  $('operationCount').textContent='0';$('todayCount').textContent='0';$('activeMembers').textContent='0';$('productTotal').textContent='0';$('locationTotal').textContent='0';
  $('assignmentList').innerHTML='<div class="heat-empty">لا توجد مهام مسندة إليك حالياً.</div>';$('membersList').innerHTML='<div class="heat-empty">لا توجد مهام مسندة إليك حالياً.</div>';
  renderOperationLists();renderSelectedOperationSummary();renderHeatmap(null);await loadSupervisorTab('today');await Promise.all([loadKpis(),loadAlerts()]);await subscribe();return;
 }
 try{projects=await fetchAllRows('count_projects','id,name,code,status,created_at,updated_at',[{op:'in',key:'id',value:allowedProjectIds}]);projects.sort((a,b)=>String(b.created_at||'').localeCompare(String(a.created_at||'')));}
 catch(e){console.warn('Supervisor engagement load failed',e);throw e}
 $('projectSelect').disabled=false;
 $('projectSelect').innerHTML=projects.map(p=>'<option value="'+p.id+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');
 if(!projects.length){
  project=null;member=null;session=null;sessionRows=[];projectMembers=[];assignmentRows=[];countCapableMembers=[];locationRows=[];
  $('monitorSessionSelect').innerHTML='<option value="">لا توجد مهام مسندة إليك حالياً</option>';$('monitorSessionSelect').disabled=true;
  $('projectTitle').textContent='لا توجد مهام مسندة إليك حالياً';$('projectCode').textContent='';
  $('operationCount').textContent='0';$('todayCount').textContent='0';$('activeMembers').textContent='0';$('productTotal').textContent='0';$('locationTotal').textContent='0';
  renderOperationLists();renderSelectedOperationSummary();renderHeatmap(null);await loadSupervisorTab('today');await Promise.all([loadKpis(),loadAlerts()]);await subscribe();return;
 }
 $('monitorSessionSelect').disabled=false;
 project=projects.find(p=>p.id===preferredProjectId)||projects.find(p=>p.id===member?.project_id)||projects[0];
 member=supervisorMemberships.find(x=>x.project_id===project.id&&x.status==='active')||supervisorMemberships[0]||null;
 $('projectSelect').value=project.id;await loadAll();
}
async function loadAll(){
 if(!project){await loadSupervisorTab('today');return}
 projectMembers=[];assignmentRows=[];countCapableMembers=[];
 $('projectTitle').textContent=project.name;$('projectCode').textContent=project.code+' · '+statusLabel(project.status);
 await loadSessions();
 await Promise.all([loadLocations(),loadProducts()]);
 renderOperationLists();
 await loadSupervisorTab();await subscribe();
}
function activeSupervisorTab(){return document.querySelector('.nav-tabs [data-tab][aria-selected="true"]')?.dataset.tab||'today'}
async function loadSupervisorTab(tab=activeSupervisorTab()){
 if(!project){
  if(tab==='today'){await loadLive();return}
  if(tab==='operations'){renderOperationLists();return}
  if(tab==='team'){
   $('assignmentList').innerHTML='<div class="heat-empty">لا توجد مهام مسندة إليك حالياً.</div>';$('membersList').innerHTML='<div class="heat-empty">لا توجد مهام مسندة إليك حالياً.</div>';
   $('teamPulse').innerHTML='<div class="heat-empty">لا يوجد فريق لعرضه.</div>';$('shelfImagesList').innerHTML='<div class="heat-empty">لا توجد مهام مسندة إليك حالياً.</div>';
   $('activeMembers').textContent='0';return;
  }
  if(tab==='kpis'){await Promise.all([loadKpis(),loadAlerts()]);return}
  return;
 }
 if(tab==='today'){await loadLive();return}
 if(tab==='operations'){renderOperationLists();return}
 if(tab==='team'){
  assignmentRows=[];
  $('assignmentList').innerHTML='<div class="heat-empty">جار تحميل توزيع الفريق…</div>';
  $('membersList').innerHTML='<div class="heat-empty">جار تحميل أعضاء التكليف…</div>';
  $('assignMember').innerHTML='<option value="">جار تحميل المندوبين…</option>';$('assignMember').disabled=true;
  $('assignLocation').innerHTML='<option value="">جار تحميل المواقع…</option>';$('assignLocation').disabled=true;
  $('assignTask').disabled=true;
  if(!session){
   $('assignmentList').innerHTML='<div class="heat-empty">لا توجد عملية مسندة محددة.</div>';
   $('membersList').innerHTML='<div class="heat-empty">اختر عملية مسندة لعرض فريق العدّادين.</div>';
   $('activeMembers').textContent='0';
   renderAssignmentLocationOptions();renderPendingIntakes();await loadUnknownCountEntries();
   await loadShelfImages();return;
  }
  await loadMembers();
~~~

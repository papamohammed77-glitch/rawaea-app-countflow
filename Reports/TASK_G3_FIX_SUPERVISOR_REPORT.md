# تقرير تنفيذ G3-FIX — تطبيق المشرف
**التاريخ:** 22 ديسمبر 2026 | **Repo:** papamohammed77-glitch/rawaea-app-countflow | **Branch:** main
**Supabase:** rawaea-staging / hfzznsiprnwkpayskzhu / ACTIVE_HEALTHY
**آخر كود:** 3bddbdc4620e9b4a6dc1c0480459579fa12060c4

## 1. النتيجة
| المحور | النتيجة | الإثبات |
|---|---|---|
| Login بلا assignment | shell كامل + كل التبويبات + Today فارغ برسالة «لا توجد مهام مسندة إليك حالياً». | مصدر وUnit PASS؛ JWT حقيقي UNKNOWN |
| حماية الحساب | يُرفض غير Supervisor؛ fallback يشترط account active وdefault system Supervisor role وصلاحياته. | RPC definition |
| عدة عمليات | Today يعرض جميع عمليات المشروع المختار؛ لكل بطاقة زر «الفريق». | مسار المصدر |
| Team per mission | modal للأعضاء/الأدوار/النطاق، بحث global في الحسابات النشطة Counter، add/remove عبر RPC محروس. | SQL contracts PASS؛ live transaction NOT RUN |
| True variance | غير المعدود لا يصبح صفراً؛ «لم يُعدّ» و«غير مكتمل». | helper Unit PASS |
| ACL | سياسة recount tasks session-bound؛ expected balances كان مقيداً بالفعل ولم يتغير. | SQL DO / pg_policies PASS؛ JWT row test UNKNOWN |
| QA | لم تنشأ fixtures؛ صفوف QA_G3FIX_ كلها صفر. | SQL PASS |
| CI | Quality Gate وCounter Quality على commit التقرير: run 51177512144 و51177511982؛ كل منهما 329/332 PASS و3 إخفاقات Admin/G2. Counter Browser E2E SKIPPED بعد فشل Unit. | Actions |
**حد القبول:** لا يوجد Supervisor-authenticated browser session. JWT login، JWT row filtering، live add/remove، Browser E2E وOwner CLICK_OK = UNKNOWN / NOT RUN. لم يُستخدم JWT مصطنع أو صلاحية إدارية لمحاكاة هوية المشرف.

## 2. commits على main
1. cc84eb2d896932a749a3d143dd64042e39dd500a — login without assignment.
2. dc48593b4f09c2565bf489d5c0bb9ad1c0cb1130 — RPCs + migration + team ACL test.
3. ac25dd0cebf2079b4eb5e9a11f8cc8733300b78c — per-mission UI correction.
4. b88b378f128552befe948c8e40b8abbe58253f63 — true variance.
5. 8d1ec6178775d4881c75ff207df48cbf11443341 — recount ACL.
6. 968806e12e950b4a9b4c1789af425b1c39a25435 — update tests + variance helper.
7. 3bddbdc4620e9b4a6dc1c0480459579fa12060c4 — modal summary binding fix.
ملاحظة: commit 2 احتوى DB/RPC/tests لكن HTML كانت النسخة القديمة؛ commit 3 نشر واجهة Team الفعلية بعد اكتشاف الخطأ.

## 3. الملفات المتغيرة
Countflow-supervisor.html؛ tests/unit/countflow-quality.test.mjs؛ migrations:
- database/migrations/20261222213000_countflow_supervisor_mission_team_add_remove_v1.sql
- database/migrations/20261222221500_countflow_supervisor_recount_tasks_session_select_v1.sql
- tests/countflow_supervisor_mission_team_rpc_acl.sql
- tests/countflow_supervisor_recount_tasks_rls.sql
- CURRENT_STATE.md؛ Reports/00_TAKEOVER_CARD.md؛ وهذا التقرير.
لا تغيير لـAdmin/Counter/Monitor/Items/Clients/Operations، ولا جداول أو أعمدة جديدة.

## 4. PHASE 1 — SQL / schema proof
RPC signatures:
- count_my_project_app_memberships(text) → TABLE(id uuid, project_id uuid, display_name text, username text, role text, role_id uuid, status text, created_at timestamptz), SECURITY DEFINER, auth=true, anon=false.
- count_my_account_app_role(text) → boolean, SECURITY DEFINER, auth=true, anon=false.
- count_project_count_capable_members(uuid) → TABLE(id uuid, display_name text, username text), SECURITY DEFINER, auth=true, anon=false.
- count_rotate_session_member(uuid,uuid,uuid,text,uuid) → jsonb, SECURITY DEFINER, auth=true, anon=false.
- count_assign_team_member: NOT FOUND. count_set_session_team: NOT FOUND.
- count_mission_team_candidates(uuid) → TABLE(user_id uuid, display_name text), SECURITY INVOKER, auth=true, anon=false.
- count_mission_team_add(uuid,uuid) → jsonb, SECURITY INVOKER, auth=true, anon=false.
- count_mission_team_remove(uuid,uuid) → jsonb, SECURITY INVOKER, auth=true, anon=false.
الدوال العامة والداخلية الجديدة لا تمنح anon أو service_role أو PUBLIC. authenticated لديه USAGE على counting_private وEXECUTE على helpers.
الأعمدة من information_schema.columns:
- count_assignments: id, session_id, member_id, location_id, status, assigned_at, project_id.
- count_sessions: id, project_id, name, status, started_at, closed_at, created_by, created_at, updated_at, sync barrier fields, operation_code, planning fields, schedule_timezone, priority, counting_mode, flags, instructions, branch_location_id, operation_type, site_location_id, supervisor_member_id uuid nullable.
- count_members: id, project_id, user_id, display_name, username, role, status, last_seen_at, created_at, role_id.
- count_user_accounts: user_id, display_name, default_role_id, status, created_by, updated_by, created_at, updated_at.
- count_recount_tasks: id, project_id, session_id, reconciliation_line_id, product_id, location_id, assigned_member_id, status, reason, first_count_quantity, second_count_quantity, variance_percent, created_by, reviewed_by, created/assigned/started/completed/reviewed timestamps, notes.
- count_expected_balances: id, project_id, session_id, product_id, location_id, expected_quantity, unit, source_batch_id, snapshot_at, created_at, updated_at.
RLS policies (names + using/with_check):
**count_assignments**
- count_assignments_read SELECT USING: counting_private.can_read_count_assignment(project_id,session_id,member_id).
- count_assignments_insert INSERT WITH CHECK: counting_private.can_write_counter_assignment(project_id,session_id,member_id).
- count_assignments_update UPDATE USING وWITH CHECK: same can_write_counter_assignment.
- count_assignments_delete DELETE USING: Owner OR (NOT Supervisor app permission AND legacy is_supervisor(project_id)). Supervisor deletion therefore goes through the guarded helper.
**count_entries**
- Supervisor sees own project entries SELECT USING: can_read_count_entry(...) AND active Supervisor membership for auth.uid()/project + count.entry.read.
- count_entries_other_authorized_read SELECT USING: NOT is_supervisor(project_id) AND can_read_count_entry(...).
- count_entries_insert INSERT WITH CHECK: counting_private.can_insert_count_entry(...).
**count_expected_balances**
- count_expected_read SELECT USING: Owner OR (Supervisor app permission AND is_assigned_session_supervisor(session_id)) OR legacy non-app Supervisor path.
- auth SELECT=true, anon=false؛ no policy change.
**count_recount_tasks**
- count_recount_tasks_read: legacy reconciliation/team/control/can_access_recount_task predicate.
- count_recount_tasks_assigned_supervisor_session_read SELECT TO authenticated USING:
  session_id/project_id non-null AND has_project_permission(project_id,'app.supervisor.access') AND is_assigned_session_supervisor(session_id) AND matching count_sessions id+project_id.
- auth SELECT=true, anon=false.
**Mission list semantics:** loadSessions filters count_sessions by project_id + supervisor_member_id and fills sessionRows up to 500. Today renderOperationLists filters and maps every eligible session row, so multiple missions appear within the selected project. session is only the selected mission's drill-down state. For several projects, the user switches via projectSelect; Today does not merge all projects into one feed.
**Expected grain:** unique index count_expected_scope_uq = UNIQUE(session_id, product_id, location_id) NULLS NOT DISTINCT. Thus operation × product × location, including a NULL-location bucket.
**Paused account:** count_my_account_app_role requires count_user_accounts.status='active', active default Supervisor system role, app.supervisor.access, team.manage and operation.read/operation.manage; paused accounts fail.

## 5. auth() and loadProjects() — exact current source
auth() — Countflow-supervisor.html lines 129–193:
~~~javascript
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
~~~
loadProjects() — lines 195–220:
~~~javascript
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
~~~

## 6. Implemented changes
**Login:** no-assignment path no longer hides children/tabs; account-level Supervisor stays in app. It clears project/member/session and selectors, renders Today empty state, and uses a 30s membership refresh to detect a later project assignment. Non-Supervisor remains denied.
**Null safety:** empty paths in loadProjects, loadAll, loadSupervisorTab, loadLocations, loadSessions, renderOperationLists, loadLive, loadKpis, loadAlerts and renderHeatmap. loadMembers/loadProducts already return safely without session.
**Mission team:** Today cards show «الفريق». Modal lists assignments by mission and displays name, role, location scope and status. Candidate lookup is platform-wide across active default system Counter accounts with count.entry.create. Add creates target-project Counter membership when missing, then mission assignment. Remove deletes only mission assignment and marks snapshot removed; count_entries and project membership remain. Existing count_members/count_assignments audit triggers capture changes.
**Eligibility boundary:** target-project paused/removed or custom-role memberships are not reactivated/overwritten; the candidate helper excludes them. Assignment needs an operation root because count_assignments guard requires it.
**Variance:** hasCount=false → counted=null; variance null until counted; UI shows — / «لم يُعدّ». Aggregate is «غير مكتمل» while any expected-backed product is uncounted. No-baseline counted quantity is separated from variance.
**ACL:** authenticated SELECT on count_recount_tasks + session-scoped supervisor policy. expected balances grant/policy unchanged. session_effective_counts remains SECURITY INVOKER. No global RLS weakening.

## 7. Tests / QA
Quality Gate run 51177512144 وCounter Quality run 51177511982 (على commit التقرير 9e1cae2d1776b02dda63d45af734a684d59a34ce): 332 tests, 329 PASS, 3 FAIL, 0 skipped. Three failures:
1. Test 40 expects itemCostPanel in countflow-admin.html.
2. Test 62 expects an Admin count_sessions query projection.
3. Test 322 expects G2 Edit projection fields in Admin.
These are outside G3 scope; Admin/G2 code untouched. All six G3 tests passed and were not in failing test list.
Counter Quality run 51177511982 completed FAILURE: 332 tests / 329 PASS / 3 FAIL؛ نفس اختبارات Admin/G2؛ Chromium installed ثم Counter Browser E2E SKIPPED لأن Unit step failed.
SQL contract DO blocks passed for mission RPCs and recount RLS.
QA_G3FIX_ read-only count output: projects=0, sessions=0, members=0, assignments=0, session_teams=0, team_members=0, audit_rows=0. No QA rows created, so no cleanup was required.
Cloudflare Pages showed Production deployment for commit 3bddbdc4620e9b4a6dc1c0480459579fa12060c4 at https://1abe906d.rawaea-app-countflow.pages.dev/; visual Supervisor click acceptance was not performed.

## 8. UNKNOWN / NOT RUN
- Real Supervisor JWT login without assignment: UNKNOWN.
- Real JWT row visibility for recount/expected: UNKNOWN (catalog grants/policies verified).
- Live mission team add/remove and resulting audit rows: NOT RUN.
- Browser E2E and Owner CLICK_OK: NOT RUN / PENDING.
- 90K details performance: UNKNOWN/out of scope.
- Multiple projects are selected one at a time; Today aggregates missions within selected project only.

## 9. Rollback
- UI/test revert commits 3bddbdc, 968806e, b88b378, ac25dd0, then cc84eb2 in reverse dependency order.
- Mission-team RPC rollback: stop UI callers, revoke authenticated EXECUTE, then drop public wrappers/private helpers only after confirming there are no other consumers. Never delete count_entries or audit history.
- Recount ACL rollback: drop count_recount_tasks_assigned_supervisor_session_read and revoke SELECT from authenticated only after checking no other required consumer.
- No table/column rollback is needed; none were added.
**الحالة:** source + DB policies/RPCs + source/SQL contracts committed on main. QA closure remains pending real Supervisor JWT, live team test, Browser E2E and Owner CLICK_OK.

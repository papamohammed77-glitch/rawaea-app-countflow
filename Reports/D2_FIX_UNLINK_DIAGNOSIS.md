# D2-FIX — تشخيص فك العضوية مقابل بوابة الدخول
**التاريخ:** 2026-12-20 · **المستودع:** `papamohammed77-glitch/rawaea-app-countflow` · **الفرع:** `main` · **HEAD قبل التقرير:** `f5bdd4dddf8ede1ba4050f16e59648c03874e859`
**النطاق:** قراءة المصدر وتعريفات SQL فقط؛ لا تعديل كود أو DB أو بيانات QA.
## 1) بوابة دخول Counter — `countflow.html`
- المصادقة: `signInWithPassword` في 2699؛ ثم `boot()` في 1145–1179 يستدعي:
```js
// countflow.html:1156
const {data:members,error}=await sb.rpc('count_my_project_app_memberships',{p_permission_code:'app.counter.access'});
// countflow.html:1163-1169
const allowedMemberships=(Array.isArray(members)?members:[])
 .filter(m=>m&&m.id&&m.project_id&&m.status==='active');
if(!allowedMemberships.length){
 console.info('[CountFlow Counter] authenticated account has no active project membership for app.counter.access');
 $('loginError').textContent='تم تسجيل الدخول بنجاح، لكن الحساب غير مرتبط بعضوية نشطة في ملف تكليف تمنحه صلاحية مسؤول الجرد. من النظام الأم افتح المستخدمين، ثم اختر «ربط بتكليف» وحدد ملف التكليف والدور المناسب. احتفظنا بجلسة الدخول؛ أعد المحاولة بعد الربط.';
 $('loginLogoutBtn').classList.remove('hidden');
 return;
}
```
- تعريف RPC الفعلي: DB routine `public.count_my_project_app_memberships(text)` (ليس له file:line في المستودع). يقرأ `count_members` + `count_roles` + `count_role_permissions`. شرط Counter الحاسم:
```sql
WHERE (SELECT auth.uid()) IS NOT NULL
 AND counting_private.is_countflow_account_active((SELECT auth.uid()))
 AND m.user_id=(SELECT auth.uid())
 AND m.status='active'
 AND r.scope='project' AND r.is_active
 AND NOT counting_private.is_platform_owner_actor(m.user_id)
 AND app_grant.permission_code=p_permission_code
 AND p_permission_code='app.counter.access'
 AND counting_private.has_project_permission(m.project_id,'count.entry.create')
```
- حالة الحساب لا تُقرأ مباشرة في HTML؛ يفحصها `counting_private.is_countflow_account_active(uuid)` عبر `count_user_accounts` (القسم 3).
- **`count_members.status='removed'` يمنع دخول مساحة Counter: YES.** والعضوية `paused` تمنعها كذلك؛ RPC لا يعيد إلا `active`.
## 2) معالج `unlink_membership` — Edge v15
**المصدر:** `functions/counting-provision-member/index.ts:139-196`. المعالج كاملاً:
```ts
    if (action === "unlink_membership") {
      const memberId = String(body.member_id || "");
      const projectId = String(body.project_id || "");
      if (!memberId || !projectId) return reply({ error: "INVALID_INPUT" }, 400);
      if (!isPlatformOwner && !(await callerPermission(caller, "count_can_manage_project_members", { p_project_id: projectId }))) {
        return reply({ error: "TEAM_MANAGE_PERMISSION_REQUIRED" }, 403);
      }

      const { data: target, error: targetError } = await admin.from("count_members")
        .select("id,user_id,role_id,status").eq("project_id", projectId).eq("id", memberId).maybeSingle();
      if (targetError || !target) return reply({ error: "MEMBER_NOT_FOUND" }, 404);
      if (target.user_id === ownerUserId) return reply({ error: "PLATFORM_OWNER_PROTECTED" }, 409);
      if (target.user_id === authData.user.id) return reply({ error: "CANNOT_CHANGE_OWN_MEMBERSHIP_STATUS" }, 409);
      if (target.status === "removed") {
        return reply({ ok: true, member_id: target.id, status: "removed", unchanged: true });
      }

      // Preserve the exact last-active-supervisor protection used by set_status.
      if (target.status === "active") {
        const supervisorCodes = ["app.admin.access", "app.supervisor.access", "team.manage", "operation.manage"];
        const { data: targetGrants, error: targetGrantError } = await admin.from("count_role_permissions")
          .select("permission_code").eq("role_id", target.role_id).in("permission_code", supervisorCodes);
        if (targetGrantError) return reply({ error: "ROLE_PERMISSION_LOOKUP_FAILED" }, 500);
        if ((targetGrants || []).length) {
          const { data: others, error: othersError } = await admin.from("count_members")
            .select("id,role_id").eq("project_id", projectId).eq("status", "active").neq("id", memberId);
          if (othersError) return reply({ error: "SUPERVISOR_MEMBERSHIP_LOOKUP_FAILED" }, 500);
          const roleIds = [...new Set((others || []).map((member: any) => member.role_id).filter(Boolean))];
          let anotherAdmin = false;
          for (let i = 0; i < roleIds.length; i += 100) {
            const { data: grants, error: grantsError } = await admin.from("count_role_permissions")
              .select("role_id").in("role_id", roleIds.slice(i, i + 100)).in("permission_code", supervisorCodes).limit(1);
            if (grantsError) return reply({ error: "ROLE_PERMISSION_LOOKUP_FAILED" }, 500);
            if ((grants || []).length) { anotherAdmin = true; break; }
          }
          if (!anotherAdmin) return reply({ error: "LAST_ACTIVE_PROJECT_SUPERVISOR" }, 409);
        }
      }

      const { data: updatedMember, error: updateError } = await caller.from("count_members")
        .update({ status: "removed" }).eq("project_id", projectId).eq("id", memberId)
        .select("id").maybeSingle();
      if (updateError) return reply({ error: updateError.message }, 400);
      if (!updatedMember) return reply({ error: "MEMBER_UNLINK_NOT_CONFIRMED" }, 409);

      // The audit trigger suppresses non-NULL platform-owner actor IDs. Preserve
      // its policy by writing NULL for Owner actions and the real actor for managers.
      const auditActorId = isPlatformOwner ? null : authData.user.id;
      const { error: auditError } = await admin.from("count_audit_log").insert({
        project_id: projectId, actor_id: auditActorId, action: "member.unlinked",
        entity_type: "member", entity_id: target.id,
      });
      if (auditError) {
        console.error("CountFlow membership unlink audit failed", auditError.message);
        return reply({ error: "UNLINK_AUDIT_FAILED", member_id: target.id, status_updated: true }, 500);
      }
      return reply({ ok: true, member_id: target.id, status: "removed" });
    }
```
- يضبط `count_members.status='removed'`: **YES** (178–180). لا يحدّث أو يحذف `count_assignments`: **NO**. لا يلمس `count_user_accounts`: **NO**. يضيف `member.unlinked` إلى `count_audit_log` (187–190).
- مسار الواجهة: `countflow-admin.html:1518` يستدعي Edge؛ 1520 يشترط `data.status==='removed'`؛ modal delegation في 1589 يستدعي `unlinkMembership(memberId,projectId)`:
```js
const {data,error}=await db.functions.invoke('counting-provision-member',{body:{action:'unlink_membership',project_id:projectId,member_id:memberId}});
if(!data?.ok||data.status!=='removed')throw new Error(data?.error||'لم يؤكد الخادم فك ربط العضوية.');
if(action==='unlink-membership')return runAfterClose(()=>unlinkMembership(memberId,projectId));
```
## 3) إيقاف الحساب — `set_account_status`
- Edge `index.ts:126-136` يقبل `active|paused` ويفوض إلى DB routine `count_set_user_account_status` الذي يحدث `count_user_accounts.status`.
- فحص الدخول من DB routine `counting_private.is_countflow_account_active(uuid)`:
```sql
ELSE NOT EXISTS (
 SELECT 1 FROM public.count_user_accounts ua
 WHERE ua.user_id=p_user_id AND ua.status <> 'active'
)
```
- قيد الجدول يحصر الحالة في `active|paused`. لذلك `count_user_accounts.status='paused'` يجعل الفحص false ويمنع RPC العضويات: **YES**. UI الإدارة يستدعي الإجراء في `countflow-admin.html:1602-1611`.
## 4) إيقاف العضوية — `set_status`
- Edge `index.ts:198-234`: يقبل `active|paused` (202)، يرفض العضوية `removed` (208)، ثم يحدث `count_members.status` (227–234).
- بما أن RPC الدخول يشترط `m.status='active'`: العضوية `paused` = **BLOCK**؛ والعضوية `removed` = **BLOCK**. `set_status` لا ينشئ `removed`؛ هذا مسار `unlink_membership`.
## 5) تحميل عمليات اليوم
**المصدر:** `countflow.html:1077-1090`:
```js
const {data,error}=await sb.from('count_assignments').select('session_id,status,location_id').eq('project_id',project.id).eq('member_id',member.id).in('status',['assigned','active']).range(offset,offset+999);
const ids=[...new Set(assignments.map(x=>x.session_id).filter(Boolean))];if(!ids.length)return [];
const {data,error}=await sb.from('count_sessions').select('id,project_id,name,status,started_at,closed_at,created_at,updated_at,operation_code,operation_type,planned_start_at,planned_end_at,schedule_timezone,branch_location_id,site_location_id,sync_barrier_version,queue_barrier_action,queue_barrier_run_id,queue_barrier_requested_at,show_expected_quantity').eq('project_id',project.id).in('id',ids.slice(offset,offset+100)).in('status',['planned','active','paused','review']);
```
- `renderTodayView()` في 1013–1048 يوزع النتائج حسب `planned_start_at` والمنطقة الزمنية ويعرض Empty State إذا لم توجد إسنادات.
- استعلام اليوم نفسه لا يقرأ `count_members` ولا يشترط حالة العضوية داخله: **NO**. لكنه يستدعى بعد بوابة العضوية النشطة في `boot()`، ويستخدم `member.id` و`project.id` (1121–1135).
- قيد `count_assignments.status` يسمح `assigned|active|paused|done`؛ استعلام اليوم يقرأ `assigned|active` فقط. حذف الإسناد له audit trigger، و`count_session_team_members.assignment_id` يستخدم `ON DELETE SET NULL`.
## 6) المقارنة المنطقية
- قيم الحساب المانعة: `paused` (قيد DB يسمح `active|paused`).
- قيم العضوية المانعة: `paused` و`removed` (قيد DB يسمح `active|paused|removed`؛ RPC يقبل `active` فقط).
- إيقاف الحساب يمنع الدخول **YES**؛ إيقاف/سحب العضوية يمنعان الدخول **YES**؛ و`unlink_membership` الحالي يضع `removed` **YES**.
- المصادقة قد تنجح؛ المنع يحدث بعد المصادقة في بوابة Counter، وتبقى الجلسة محفوظة برسالة عدم وجود عضوية نشطة.
## 7) حراسات `unlink_membership` — مصدر فقط
- حماية المالك موجودة في `index.ts:150`:
```ts
if (target.user_id === ownerUserId) return reply({ error: "PLATFORM_OWNER_PROTECTED" }, 409);
```
- حماية آخر مشرف نشط موجودة في `index.ts:157-175`:
```ts
if (!anotherAdmin) return reply({ error: "LAST_ACTIVE_PROJECT_SUPERVISOR" }, 409);
```
- **CODE VERIFIED فقط**؛ لا أدّعي اختباراً وقت التشغيل.
## 8) Verdict والتوصية
**الحكم:** العطل هو أن `unlink_membership` يحوّل عضوية المشروع إلى `removed` بينما بوابة Counter تقبل `active` فقط؛ السلوك الصحيح إبقاء الحساب والعضوية نشطين وإزالة إسنادات المشروع؛ والإصلاح الموصى به هو الخيار **(a)**.
- **(a)**: أزل صفوف `count_assignments` بحالتي `assigned|active` الخاصة بالعضو في المشروع المحدد، مع إبقاء `count_members.status='active'` و`count_user_accounts.status='active'`. يلزم تعديل شرط نجاح زر الإدارة الذي يتوقع `data.status==='removed'` في `countflow-admin.html:1518-1520`.
- هذا أضيق وأكثر أماناً: يفصل إسناد العمل لمشروع عن صلاحية الحساب للدخول، ولا يوقف العضو في مشروعاته الأخرى. الخيار (b) يغير معنى `paused` ويتطلب توسيع بوابة الدخول وضبط حواجز العد التي تشترط العضوية `active`.
- **NEXT STEP:** قرار المالك اعتماد (a) أو طلب بديل؛ لا تغييرات تنفيذية في هذا التشخيص.

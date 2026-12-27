# Account and membership state handlers — source evidence

## Admin account and membership status actions
Source: `countflow-admin.html:1984-2034` at main HEAD `1dd53b6f84eefabe01b3645a453bbd6c5cd80c02`.

```text
1984:  async function changeAccountStatus(userId){
1985:   const account=(state.allAccounts||[]).find(x=>x.user_id===userId);
1986:   if(!account||userId===state.user?.id)return notify('لا يمكن تغيير حالة هذا الحساب.',true);
1987:   const next=account.status==='active'?'paused':'active';
1988:   if(!await confirmAction(next==='paused'?'سيتم إيقاف حساب المستخدم في CountFlow وجميع التطبيقات. هل تريد المتابعة؟':'سيتم استئناف حساب المستخدم. هل تريد المتابعة؟',{title:'تأكيد حالة الحساب'}))return;
1989:   try{
1990:    const {data,error}=await db.functions.invoke('counting-provision-member',{body:{action:'set_account_status',user_id:userId,status:next}});
1991:    if(error)throw error;if(!data?.ok)throw new Error(data?.error||'تعذر تحديث حالة الحساب.');
1992:    notify(next==='paused'?'تم إيقاف الحساب.':'تم استئناف الحساب.');await loadGlobalOperations();
1993:   }catch(error){fail('تعذر تحديث حالة الحساب',error);}
1994:  }
1995:  let accountPasswordUserId=null;
1996:  async function openAccountPasswordDialog(userId){
1997:   const account=(state.allAccounts||[]).find(x=>x.user_id===userId);
1998:   if(!account||userId===state.user?.id)return notify('لا يمكن تغيير كلمة مرور هذا الحساب.',true);
1999:   accountPasswordUserId=userId;$('memberPasswordForm').reset();
2000:   $('memberPasswordTarget').textContent='الحساب: '+account.display_name+' · '+account.email;
2001:   $('memberPasswordStatus').textContent='سيتم تسجيل العملية في سجل تدقيق الحساب.';
2002:   $('memberPasswordModal').classList.remove('hidden');$('memberNewPassword').focus();
2003:  }
2004:  function roleName(r,id=null){return state.roleMap.get(id)?.name||(state.allMembers||[]).find(x=>x.role_id===id)?.role_name||({supervisor:'مشرف الجرد',counter:'مسؤول الجرد',auditor:'مراقب / مراجع',custom:'دور مخصص'})[r]||'عضو';}
2005:  function renderRoles(){renderCustomRoles();}
2006:  async function reloadMemberViews(projectId){
2007:   await loadGlobalOperations();
2008:   if(state.project?.id===projectId)await loadProjectData();
2009:  }
2010:  async function saveMemberRole(memberId,roleId){
2011:   const member=(state.allMembers||[]).find(x=>x.id===memberId);
2012:   if(!member||!roleId)return notify('اختر دوراً صالحاً قبل الحفظ.',true);
2013:   if(!state.memberManageProjects?.has(member.project_id))return notify('لا تملك صلاحية إدارة فريق هذا المشروع.',true);
2014:   if(member.user_id===state.user?.id)return notify('لا يمكن تغيير دور حسابك الحالي من هذه الشاشة.',true);
2015:   const role=state.roleMap.get(roleId),project=state.projects.find(p=>p.id===member.project_id);
2016:   if(!role||role.scope!=='project'||!role.is_active||(!role.is_system&&role.client_id!==project?.client_id))return notify('الدور المحدد غير صالح لهذا المشروع أو العميل.',true);
2017:   if(role.id===member.role_id)return notify('الدور المحدد هو الدور الحالي بالفعل.');
2018:   if(!await confirmAction('سيتم تغيير دور '+member.display_name+' إلى '+role.name+'؛ ستتغير صلاحياته التشغيلية وفق إعدادات الدور. هل تريد المتابعة؟',{title:'تغيير دور العضوية',confirmText:'حفظ الدور'}))return;
2019:   try{
2020:    const {data,error}=await db.rpc('count_update_project_member_role',{p_member_id:member.id,p_role_id:role.id});
2021:    if(error){if(String(error.message||'').includes('CANNOT_REMOVE_LAST_ACTIVE_PROJECT_SUPERVISOR'))throw new Error('لا يمكن خفض دور آخر مشرف نشط في هذا التكليف.');throw error;}
2022:    notify('تم تحديث دور العضوية.');await reloadMemberViews(member.project_id);
2023:   }catch(err){fail('تعذر تغيير دور العضوية',err);}
2024:  }
2025:  async function changeMemberStatus(memberId){
2026:   const m=(state.allMembers||[]).find(x=>x.id===memberId);if(!m||m.user_id===state.user?.id)return notify('لا يمكن تغيير حالة هذا الحساب.',true);if(!state.memberManageProjects?.has(m.project_id))return notify('لا تملك صلاحية إدارة هذا التكليف.',true);if(!['active','paused'].includes(m.status))return;
2027:   const next=m.status==='active'?'paused':'active';if(!await confirmAction(next==='paused'?'سيتم إيقاف العضوية مؤقتاً. هل تريد المتابعة؟':'سيتم استئناف العضوية. هل تريد المتابعة؟',{title:'تأكيد حالة العضوية'}))return;
2028:   try{const {data,error}=await db.functions.invoke('counting-provision-member',{body:{action:'set_status',project_id:m.project_id,member_id:m.id,status:next}});if(error){let code='';try{code=(await error.context?.clone?.().json())?.error||'';}catch(_){}if(code==='LAST_ACTIVE_PROJECT_SUPERVISOR')throw new Error('لا يمكن إيقاف آخر مسؤول نشط لهذا التكليف.');throw error;}if(!data?.ok)throw new Error(data?.error||'تعذر تغيير الحالة.');notify('تم تحديث حالة العضوية.');await reloadMemberViews(m.project_id);}catch(error){fail('تعذر تحديث حالة العضوية',error);}
2029:  }
2030:  async function openMemberEditDialog(memberId){const m=(state.allMembers||[]).find(x=>x.id===memberId);if(!m||m.user_id===state.user?.id||!state.memberManageProjects?.has(m.project_id))return notify('لا تملك صلاحية تعديل هذا المستخدم.',true);const result=await window.Swal.fire({title:'تعديل بيانات المستخدم',html:'<label>الاسم</label><input id="cfEditMemberName" class="swal2-input" value="'+esc(m.display_name||'')+'"><label>اسم الدخول الداخلي</label><input id="cfEditMemberUsername" class="swal2-input" value="'+esc(m.username||'')+'"><p>البريد: '+esc(m.email||'—')+' (تغييره يتطلب تحققاً مستقلاً)</p>',showCancelButton:true,confirmButtonText:'حفظ',cancelButtonText:'إلغاء',preConfirm:()=>{const display_name=$('cfEditMemberName').value.trim(),username=$('cfEditMemberUsername').value.trim();if(!display_name||!username){window.Swal.showValidationMessage('أدخل الاسم واسم الدخول.');return false;}return {display_name,username};}});if(!result.isConfirmed||!result.value)return;try{const {error}=await db.from('count_members').update(result.value).eq('id',m.id).eq('project_id',m.project_id);if(error)throw error;notify('تم حفظ بيانات المستخدم.');await reloadMemberViews(m.project_id);}catch(error){fail('تعذر تعديل بيانات المستخدم',error);}}
2031:  const productImportFields=[
2032:   {key:'sku',label:'كود الصنف SKU',aliases:['sku','code','item_code','product_code','كود الصنف','كود','رمز الصنف']},
2033:   {key:'barcode',label:'الباركود',aliases:['barcode','bar_code','ean','upc','باركود','الباركود']},
2034:   {key:'name',label:'اسم الصنف',aliases:['name','item_name','product_name','اسم الصنف','الصنف','الاسم']},
```

## Edge set_account_status
Source: `functions/counting-provision-member/index.ts:126-136` at main HEAD `1dd53b6f84eefabe01b3645a453bbd6c5cd80c02`.

```text
126:     if (action === "set_account_status") {
127:       if (!isPlatformOwner) return reply({ error: "PLATFORM_OWNER_REQUIRED" }, 403);
128:       const userId = String(body.user_id || "");
129:       const nextStatus = String(body.status || "");
130:       if (!userId || !["active", "paused"].includes(nextStatus)) return reply({ error: "INVALID_INPUT" }, 400);
131:       const { data, error } = await caller.rpc("count_set_user_account_status", {
132:         p_user_id: userId,
133:         p_status: nextStatus,
134:       });
135:       if (error) return reply({ error: error.message }, 409);
136:       return reply({ ok: true, action, ...(data || {}) });
```

## Edge set_status
Source: `functions/counting-provision-member/index.ts:217-254` at main HEAD `1dd53b6f84eefabe01b3645a453bbd6c5cd80c02`.

```text
217:     if (action === "set_status") {
218:       const memberId = String(body.member_id || "");
219:       const projectId = String(body.project_id || "");
220:       const nextStatus = String(body.status || "");
221:       if (!memberId || !projectId || !["active", "paused"].includes(nextStatus)) return reply({ error: "INVALID_INPUT" }, 400);
222:       if (!isPlatformOwner && !(await callerPermission(caller, "count_can_manage_project_members", { p_project_id: projectId }))) return reply({ error: "TEAM_MANAGE_PERMISSION_REQUIRED" }, 403);
223:       const { data: target, error: targetError } = await admin.from("count_members").select("id,user_id,role_id,status").eq("project_id", projectId).eq("id", memberId).maybeSingle();
224:       if (targetError || !target) return reply({ error: "MEMBER_NOT_FOUND" }, 404);
225:       if (target.user_id === authData.user.id) return reply({ error: "CANNOT_CHANGE_OWN_MEMBERSHIP_STATUS" }, 409);
226:       if (target.user_id === ownerUserId) return reply({ error: "PLATFORM_OWNER_PROTECTED" }, 409);
227:       if (!["active", "paused"].includes(target.status)) return reply({ error: "INVALID_MEMBERSHIP_STATUS" }, 409);
228:       if (target.status === nextStatus) return reply({ ok: true, action, member_id: target.id, status: nextStatus, unchanged: true });
229:       if (target.status === "active" && nextStatus === "paused") {
230:         const supervisorCodes = ["app.admin.access", "app.supervisor.access", "team.manage", "operation.manage"];
231:         const { data: targetGrants, error: targetGrantError } = await admin.from("count_role_permissions").select("permission_code").eq("role_id", target.role_id).in("permission_code", supervisorCodes);
232:         if (targetGrantError) return reply({ error: "ROLE_PERMISSION_LOOKUP_FAILED" }, 500);
233:         if ((targetGrants || []).length) {
234:           const { data: others, error: othersError } = await admin.from("count_members").select("id,role_id").eq("project_id", projectId).eq("status", "active").neq("id", memberId);
235:           if (othersError) return reply({ error: "SUPERVISOR_MEMBERSHIP_LOOKUP_FAILED" }, 500);
236:           const roleIds = [...new Set((others || []).map((m: any) => m.role_id).filter(Boolean))];
237:           let anotherAdmin = false;
238:           for (let i = 0; i < roleIds.length; i += 100) {
239:             const { data: grants, error: grantsError } = await admin.from("count_role_permissions").select("role_id").in("role_id", roleIds.slice(i, i + 100)).in("permission_code", supervisorCodes).limit(1);
240:             if (grantsError) return reply({ error: "ROLE_PERMISSION_LOOKUP_FAILED" }, 500);
241:             if ((grants || []).length) { anotherAdmin = true; break; }
242:           }
243:           if (!anotherAdmin) return reply({ error: "LAST_ACTIVE_PROJECT_SUPERVISOR" }, 409);
244:         }
245:       }
246:       const { data: updatedMember, error: updateError } = await caller.from("count_members")
247:         .update({ status: nextStatus }).eq("project_id", projectId).eq("id", memberId)
248:         .select("id").maybeSingle();
249:       if (updateError) return reply({ error: updateError.message }, 400);
250:       if (!updatedMember) return reply({ error: "MEMBER_STATUS_UPDATE_NOT_CONFIRMED" }, 409);
251:       // Keep the audit trigger on the caller JWT so the immutable owner actor is
252:       // suppressed correctly and non-owner actions retain their real actor ID.
253:       return reply({ ok: true, action, member_id: target.id, status: nextStatus, audit_warning: false });
254:     }
```

## public.count_set_user_account_status(p_user_id uuid, p_status text)
Live Staging definition. Line numbers are relative to `pg_get_functiondef` output.

```sql
-- 1: CREATE OR REPLACE FUNCTION public.count_set_user_account_status(p_user_id uuid, p_status text)
-- 2:  RETURNS jsonb
-- 3:  LANGUAGE plpgsql
-- 4:  SECURITY DEFINER
-- 5:  SET search_path TO ''
-- 6: AS $function$
-- 7: DECLARE
-- 8:   v_old_status text;
-- 9:   v_project_id uuid;
-- 10:   v_other_supervisors bigint;
-- 11:   v_has_supervisor boolean;
-- 12: BEGIN
-- 13:   IF NOT counting_private.is_platform_owner() THEN RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED' USING ERRCODE='42501'; END IF;
-- 14:   IF p_user_id IS NULL OR p_user_id=(SELECT auth.uid()) OR p_status NOT IN ('active','paused') THEN
-- 15:     RAISE EXCEPTION 'INVALID_ACCOUNT_STATUS';
-- 16:   END IF;
-- 17:   IF counting_private.is_platform_owner_actor(p_user_id) THEN RAISE EXCEPTION 'PLATFORM_OWNER_PROTECTED'; END IF;
-- 18: 
-- 19:   SELECT status INTO v_old_status FROM public.count_user_accounts WHERE user_id=p_user_id FOR UPDATE;
-- 20:   IF NOT FOUND THEN RAISE EXCEPTION 'USER_ACCOUNT_NOT_FOUND'; END IF;
-- 21:   IF v_old_status=p_status THEN RETURN jsonb_build_object('user_id',p_user_id,'status',p_status,'unchanged',true); END IF;
-- 22: 
-- 23:   IF p_status='paused' THEN
-- 24:     FOR v_project_id IN SELECT DISTINCT project_id FROM public.count_members WHERE user_id=p_user_id AND status='active'
-- 25:     LOOP
-- 26:       SELECT EXISTS (
-- 27:         SELECT 1 FROM public.count_members m
-- 28:         JOIN public.count_role_permissions rp ON rp.role_id=m.role_id
-- 29:         WHERE m.project_id=v_project_id AND m.user_id=p_user_id AND m.status='active'
-- 30:           AND rp.permission_code IN ('app.admin.access','app.supervisor.access','team.manage','operation.manage')
-- 31:       ) INTO v_has_supervisor;
-- 32:       IF v_has_supervisor THEN
-- 33:         SELECT count(*) INTO v_other_supervisors
-- 34:         FROM public.count_members m
-- 35:         WHERE m.project_id=v_project_id AND m.user_id<>p_user_id AND m.status='active'
-- 36:           AND counting_private.is_countflow_account_active(m.user_id)
-- 37:           AND EXISTS (
-- 38:             SELECT 1 FROM public.count_role_permissions rp
-- 39:             WHERE rp.role_id=m.role_id
-- 40:               AND rp.permission_code IN ('app.admin.access','app.supervisor.access','team.manage','operation.manage')
-- 41:           );
-- 42:         IF v_other_supervisors=0 THEN RAISE EXCEPTION 'CANNOT_PAUSE_LAST_ACTIVE_PROJECT_SUPERVISOR:%',v_project_id; END IF;
-- 43:       END IF;
-- 44:     END LOOP;
-- 45:   END IF;
-- 46: 
-- 47:   UPDATE public.count_user_accounts
-- 48:   SET status=p_status,updated_by=(SELECT auth.uid()),updated_at=now()
-- 49:   WHERE user_id=p_user_id;
-- 50:   INSERT INTO public.count_user_audit_log(user_id,actor_id,action,details)
-- 51:   VALUES(p_user_id,(SELECT auth.uid()),'account.status_changed',jsonb_build_object('previous_status',v_old_status,'status',p_status));
-- 52:   RETURN jsonb_build_object('user_id',p_user_id,'status',p_status);
-- 53: END;
-- 54: $function$
-- 55: 
```


# Users — shared Edge Function status and password actions

**Source:** `functions/counting-provision-member/index.ts`  
**Source blob:** `6c1a23961d1263fc5b49e19ecb306c41ebadfb06`  
**All source excerpts below are verbatim from `main`; line ranges are original source line numbers. No application source was edited.

## JWT validation and immutable Owner identity binding

**Source lines:** `94-124`

```typescript
    const authHeader = req.headers.get("Authorization") || "";
    if (!authHeader.startsWith("Bearer ")) return reply({ error: "UNAUTHORIZED" }, 401);
    const caller = createClient(url, anon, {
      global: { headers: { Authorization: authHeader } },
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: authData, error: authError } = await caller.auth.getUser();
    if (authError || !authData.user) return reply({ error: "UNAUTHORIZED" }, 401);

    const admin = createClient(url, service, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const body = await req.json();
    const action = String(body.action || "create");
    const email = String(body.email || "").trim().toLowerCase();
    const password = String(body.password || "");
    const displayName = String(body.display_name || "").trim();
    const username = String(body.username || email).trim();
    const { data: ownerBinding, error: ownerBindingError } = await admin
      .from("count_platform_settings")
      .select("owner_user_id")
      .eq("id", 1)
      .maybeSingle();
    if (ownerBindingError || !ownerBinding?.owner_user_id) {
      console.error("CountFlow immutable owner binding lookup failed", ownerBindingError?.message || "missing row");
      return reply({ error: "PLATFORM_OWNER_BINDING_UNAVAILABLE" }, 500);
    }
    const ownerUserId = String(ownerBinding.owner_user_id);
    const isPlatformOwner =
      authData.user.id === ownerUserId &&
      Boolean(authData.user.email_confirmed_at);
```

## Account-level pause/reactivate action (owner-only RPC)

**Source lines:** `126-138`

```typescript
    if (action === "set_account_status") {
      if (!isPlatformOwner) return reply({ error: "PLATFORM_OWNER_REQUIRED" }, 403);
      const userId = String(body.user_id || "");
      const nextStatus = String(body.status || "");
      if (!userId || !["active", "paused"].includes(nextStatus)) return reply({ error: "INVALID_INPUT" }, 400);
      const { data, error } = await caller.rpc("count_set_user_account_status", {
        p_user_id: userId,
        p_status: nextStatus,
      });
      if (error) return reply({ error: error.message }, 409);
      return reply({ ok: true, action, ...(data || {}) });
    }

```

## Project-membership pause/reactivate action and last-supervisor guard

**Source lines:** `139-176`

```typescript
    if (action === "set_status") {
      const memberId = String(body.member_id || "");
      const projectId = String(body.project_id || "");
      const nextStatus = String(body.status || "");
      if (!memberId || !projectId || !["active", "paused"].includes(nextStatus)) return reply({ error: "INVALID_INPUT" }, 400);
      if (!isPlatformOwner && !(await callerPermission(caller, "count_can_manage_project_members", { p_project_id: projectId }))) return reply({ error: "TEAM_MANAGE_PERMISSION_REQUIRED" }, 403);
      const { data: target, error: targetError } = await admin.from("count_members").select("id,user_id,role_id,status").eq("project_id", projectId).eq("id", memberId).maybeSingle();
      if (targetError || !target) return reply({ error: "MEMBER_NOT_FOUND" }, 404);
      if (target.user_id === authData.user.id) return reply({ error: "CANNOT_CHANGE_OWN_MEMBERSHIP_STATUS" }, 409);
      if (target.user_id === ownerUserId) return reply({ error: "PLATFORM_OWNER_PROTECTED" }, 409);
      if (target.status === "removed") return reply({ error: "MEMBERSHIP_REMOVED" }, 409);
      if (target.status === nextStatus) return reply({ ok: true, action, member_id: target.id, status: nextStatus, unchanged: true });
      if (target.status === "active" && nextStatus === "paused") {
        const supervisorCodes = ["app.admin.access", "app.supervisor.access", "team.manage", "operation.manage"];
        const { data: targetGrants, error: targetGrantError } = await admin.from("count_role_permissions").select("permission_code").eq("role_id", target.role_id).in("permission_code", supervisorCodes);
        if (targetGrantError) return reply({ error: "ROLE_PERMISSION_LOOKUP_FAILED" }, 500);
        if ((targetGrants || []).length) {
          const { data: others, error: othersError } = await admin.from("count_members").select("id,role_id").eq("project_id", projectId).eq("status", "active").neq("id", memberId);
          if (othersError) return reply({ error: "SUPERVISOR_MEMBERSHIP_LOOKUP_FAILED" }, 500);
          const roleIds = [...new Set((others || []).map((m: any) => m.role_id).filter(Boolean))];
          let anotherAdmin = false;
          for (let i = 0; i < roleIds.length; i += 100) {
            const { data: grants, error: grantsError } = await admin.from("count_role_permissions").select("role_id").in("role_id", roleIds.slice(i, i + 100)).in("permission_code", supervisorCodes).limit(1);
            if (grantsError) return reply({ error: "ROLE_PERMISSION_LOOKUP_FAILED" }, 500);
            if ((grants || []).length) { anotherAdmin = true; break; }
          }
          if (!anotherAdmin) return reply({ error: "LAST_ACTIVE_PROJECT_SUPERVISOR" }, 409);
        }
      }
      const { data: updatedMember, error: updateError } = await caller.from("count_members")
        .update({ status: nextStatus }).eq("project_id", projectId).eq("id", memberId)
        .select("id").maybeSingle();
      if (updateError) return reply({ error: updateError.message }, 400);
      if (!updatedMember) return reply({ error: "MEMBER_STATUS_UPDATE_NOT_CONFIRMED" }, 409);
      // Keep the audit trigger on the caller JWT so the immutable owner actor is
      // suppressed correctly and non-owner actions retain their real actor ID.
      return reply({ ok: true, action, member_id: target.id, status: nextStatus, audit_warning: false });
    }
```

## Account-level password reset (client_admin branch intentionally excluded)

**Source lines:** `178-200`

```typescript
    if (action === "reset_password") {
      const memberId = String(body.member_id || "");
      const newPassword = String(body.new_password || "");
      const memberType = String(body.member_type || "project");
      if (!memberId || newPassword.length < 10) return reply({ error: "INVALID_INPUT" }, 400);

      if (memberType === "account") {
        if (!isPlatformOwner) return reply({ error: "PLATFORM_OWNER_REQUIRED" }, 403);
        const userId = String(body.user_id || memberId || "");
        if (!userId) return reply({ error: "INVALID_INPUT" }, 400);
        if (userId === authData.user.id || userId === ownerUserId) {
          return reply({ error: "PLATFORM_OWNER_PROTECTED" }, 409);
        }
        const { data: target, error: targetError } = await admin.from("count_user_accounts")
          .select("user_id,status").eq("user_id", userId).maybeSingle();
        if (targetError || !target) return reply({ error: "USER_ACCOUNT_NOT_FOUND" }, 404);
        const { error: updateError } = await admin.auth.admin.updateUserById(userId, { password: newPassword });
        if (updateError) return reply({ error: updateError.message }, 400);
        const { error: auditError } = await admin.from("count_user_audit_log").insert({
          user_id: userId, actor_id: authData.user.id, action: "account.password_reset",
          details: { account_status: target.status },
        });
        return reply({ ok: true, action, user_id: userId, audit_warning: auditError?.message || null });
```

## Project-membership password reset (client_admin branch intentionally excluded)

**Source lines:** `220-237`

```typescript
      if (memberType !== "project") return reply({ error: "INVALID_MEMBER_TYPE" }, 400);
      const projectId = String(body.project_id || "");
      if (!projectId) return reply({ error: "INVALID_INPUT" }, 400);
      if (!isPlatformOwner && !(await callerPermission(caller, "count_can_manage_project_members", { p_project_id: projectId }))) {
        return reply({ error: "TEAM_MANAGE_PERMISSION_REQUIRED" }, 403);
      }
      const { data: target, error: targetError } = await admin.from("count_members")
        .select("id,user_id,role,display_name").eq("project_id", projectId).eq("id", memberId).maybeSingle();
      if (targetError || !target) return reply({ error: "MEMBER_NOT_FOUND" }, 404);
      if (target.user_id === ownerUserId) return reply({ error: "PLATFORM_OWNER_CREDENTIALS_LICENSE_ONLY" }, 409);
      const { error: updateError } = await admin.auth.admin.updateUserById(target.user_id, { password: newPassword });
      if (updateError) return reply({ error: updateError.message }, 400);
      const { error: auditError } = await admin.from("count_audit_log").insert({
        project_id: projectId, actor_id: authData.user.id, action: "member.password_reset",
        entity_type: "member", entity_id: target.id, details: { role: target.role },
      });
      return reply({ ok: true, action, member_id: target.id, audit_warning: auditError?.message || null });
    }
```

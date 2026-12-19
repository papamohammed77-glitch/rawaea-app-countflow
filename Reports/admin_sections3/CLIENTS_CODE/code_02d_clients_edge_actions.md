# Clients tab — shared Edge Function actions (TypeScript)

**Source:** `functions/counting-provision-member/index.ts`  
**Source blob:** `6c1a23961d1263fc5b49e19ecb306c41ebadfb06`  
**Rule:** verbatim excerpts from `main`; source line ranges are preserved in this header. No application code was edited.

## Authenticated caller and immutable platform-owner binding used by the downstream actions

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

## reset_password: client-member branch; other branches are retained here only because they share the enclosing handler

**Source lines:** `178-218`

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
      }

      if (memberType === "client") {
        const clientId = String(body.client_id || "");
        if (!clientId || !isPlatformOwner) return reply({ error: "PLATFORM_OWNER_REQUIRED" }, 403);
        const { data: target, error } = await admin.from("count_client_members")
          .select("id,user_id,role_id,display_name")
          .eq("client_id", clientId).eq("id", memberId).maybeSingle();
        if (error || !target) return reply({ error: "CLIENT_MEMBER_NOT_FOUND" }, 404);
        if (target.user_id === ownerUserId) return reply({ error: "PLATFORM_OWNER_CREDENTIALS_LICENSE_ONLY" }, 409);
        const { error: updateError } = await admin.auth.admin.updateUserById(target.user_id, { password: newPassword });
        if (updateError) return reply({ error: updateError.message }, 400);
        const { error: auditError } = await admin.from("count_client_audit_log").insert({
          client_id: clientId, actor_id: authData.user.id, action: "client_admin.password_reset",
          entity_type: "client_member", entity_id: target.id, details: { role_id: target.role_id },
        });
        return reply({ ok: true, action, member_id: target.id, audit_warning: auditError?.message || null });
      }
```

## create_client_admin: owner gate, active-client and role checks, Auth identity reuse, membership insert and audit

**Source lines:** `239-322`

```typescript
    if (action === "create_client_admin") {
      if (!isPlatformOwner) return reply({ error: "PLATFORM_OWNER_REQUIRED" }, 403);
      const clientId = String(body.client_id || "");
      if (!clientId || !email || !displayName || !username) return reply({ error: "INVALID_INPUT" }, 400);
      const roleIdInput = String(body.role_id || "");
      const { data: client, error: clientError } = await admin.from("count_clients")
        .select("id,status,name").eq("id", clientId).maybeSingle();
      if (clientError || !client || client.status !== "active") return reply({ error: "CLIENT_NOT_FOUND_OR_INACTIVE" }, 404);

      let roleQuery = admin.from("count_roles")
        .select("id,role_key,name,scope,client_id,is_system,is_active")
        .eq("scope", "client").eq("is_active", true);
      roleQuery = roleIdInput
        ? roleQuery.eq("id", roleIdInput)
        : roleQuery.eq("role_key", "client_admin").eq("is_system", true);
      const { data: role, error: roleError } = await roleQuery.maybeSingle();
      if (roleError || !role || (role.client_id && role.client_id !== clientId)) {
        return reply({ error: "CLIENT_ADMIN_ROLE_NOT_FOUND" }, 400);
      }
      if (role.role_key !== "client_admin") {
        const { data: perms, error: permsError } = await admin.from("count_role_permissions")
          .select("permission_code").eq("role_id", role.id);
        if (permsError) return reply({ error: "ROLE_PERMISSION_LOOKUP_FAILED" }, 500);
        const codes = new Set((perms || []).map((x: any) => x.permission_code));
        if (!codes.has("client.members.manage") || !codes.has("project.create")) {
          return reply({ error: "ROLE_DOES_NOT_HAVE_CLIENT_ADMIN_CAPABILITIES" }, 400);
        }
      }

      const { authUser, accountCreated, accountReused } =
        await ensureAuthIdentity(admin, email, password, displayName);

      if (authUser.id === ownerUserId) {

        await cleanupNewIdentity(admin, authUser.id, accountCreated);

        return reply({ error: "PLATFORM_OWNER_IDENTITY_CANNOT_BE_ADDED_AS_A_MEMBER" }, 409);

      }
      const { data: existing, error: lookupError } = await admin.from("count_client_members")
        .select("id,status,display_name,username")
        .eq("client_id", clientId).eq("user_id", authUser.id).maybeSingle();
      if (lookupError) {
        await cleanupNewIdentity(admin, authUser.id, accountCreated);
        return reply({ error: "CLIENT_MEMBERSHIP_LOOKUP_FAILED" }, 500);
      }
      if (existing) {
        if (existing.status !== "active") {
          await cleanupNewIdentity(admin, authUser.id, accountCreated);
          return reply({ error: "CLIENT_MEMBERSHIP_EXISTS_NOT_ACTIVE" }, 409);
        }
        const { error: auditError } = await admin.from("count_client_audit_log").insert({
          client_id: clientId, actor_id: authData.user.id, action: "client_admin.reused",
          entity_type: "client_member", entity_id: existing.id,
          details: { email, auth_identity_reused: true },
        });
        return reply({
          ok: true, user_id: authUser.id, member_id: existing.id,
          account_reused: true, membership_reused: true,
          existing_password_changed: false, audit_warning: auditError?.message || null,
        });
      }

      const { data: member, error: insertError } = await admin.from("count_client_members").insert({
        client_id: clientId, user_id: authUser.id, role_id: role.id,
        display_name: displayName, username, status: "active", created_by: authData.user.id,
      }).select("id").single();
      if (insertError || !member) {
        await cleanupNewIdentity(admin, authUser.id, accountCreated);
        return reply({ error: insertError?.message || "CLIENT_ADMIN_CREATE_FAILED" }, 409);
      }
      const { error: auditError } = await admin.from("count_client_audit_log").insert({
        client_id: clientId, actor_id: authData.user.id,
        action: accountReused ? "client_admin.attached_existing_auth" : "client_admin.created",
        entity_type: "client_member", entity_id: member.id,
        details: { email, username, role_key: role.role_key, account_reused: accountReused, password_initialized: accountCreated },
      });
      return reply({
        ok: true, user_id: authUser.id, member_id: member.id, username,
        role: role.role_key, account_reused: accountReused, membership_reused: false,
        existing_password_changed: false, password_initialized: accountCreated,
        audit_warning: auditError?.message || null,
      });
    }
```

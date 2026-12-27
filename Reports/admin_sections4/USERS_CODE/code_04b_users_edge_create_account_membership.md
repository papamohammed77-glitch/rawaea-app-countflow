# Users — Edge Function account creation and project membership provisioning

**Source:** `functions/counting-provision-member/index.ts`  
**Source blob:** `6c1a23961d1263fc5b49e19ecb306c41ebadfb06`  
**All source excerpts below are verbatim from `main`; line ranges are original source line numbers. No application source was edited.

## Account-first creation, existing Auth identity reuse, default-role assignment, optional project membership, role-scope checks and audit logging

**Source lines:** `324-548`

```typescript
    if (action !== "create") return reply({ error: "UNSUPPORTED_ACTION" }, 400);
    const projectId = String(body.project_id || "");
    const roleIdInput = String(body.role_id || "");
    if (!email || !displayName || !roleIdInput) return reply({ error: "INVALID_INPUT" }, 400);

    // Account-first path: no client or project is required to create an Auth identity.
    if (!projectId) {
      if (!isPlatformOwner) return reply({ error: "PLATFORM_OWNER_REQUIRED" }, 403);
      const { data: role, error: roleError } = await admin.from("count_roles")
        .select("id,role_key,name,scope,client_id,is_system,is_active")
        .eq("id", roleIdInput).eq("scope", "project").is("client_id", null)
        .eq("is_active", true).maybeSingle();
      if (roleError || !role || role.role_key === "client_admin") {
        return reply({ error: "GLOBAL_ROLE_NOT_FOUND_OR_INACTIVE" }, 400);
      }
      const { data: grants, error: grantsError } = await admin.from("count_role_permissions")
        .select("permission_code").eq("role_id", role.id);
      if (grantsError) return reply({ error: "ROLE_PERMISSION_LOOKUP_FAILED" }, 500);
      const codes = new Set((grants || []).map((x: any) => x.permission_code));
      if (codes.has("app.counter.access") && !codes.has("count.entry.create")) return reply({ error: "APP_COUNTER_REQUIRES_COUNT_ENTRY_CREATE" }, 400);
      if (codes.has("app.supervisor.access") && (!codes.has("team.manage") || !(codes.has("operation.read") || codes.has("operation.manage")))) return reply({ error: "APP_SUPERVISOR_REQUIRES_TEAM_AND_OPERATION_ACCESS" }, 400);
      if (codes.has("app.monitoring.access") && !codes.has("control.read")) return reply({ error: "APP_MONITORING_REQUIRES_CONTROL_READ" }, 400);
      if (codes.has("app.admin.access") && !["operation.read","operation.manage","team.read","team.manage","control.read"].some(code => codes.has(code))) return reply({ error: "APP_ADMIN_REQUIRES_SCREEN_PERMISSION" }, 400);

      // Resolve Auth identity once. A new email has no UUID to query in count_user_accounts.
      const existingAuthUser = await findAuthUserByEmail(admin, email);
      let existingAccount: { user_id: string; status: string } | null = null;
      if (existingAuthUser) {
        const { data, error: accountLookupError } = await admin.from("count_user_accounts")
          .select("user_id,status").eq("user_id", existingAuthUser.id).maybeSingle();
        if (accountLookupError) {
          console.error("CountFlow account profile lookup failed", {
            code: accountLookupError.code || "UNKNOWN",
          });
          return reply({ error: "ACCOUNT_LOOKUP_FAILED" }, 500);
        }
        existingAccount = data;
      }
      if (existingAccount?.status === "paused") return reply({ error: "USER_ACCOUNT_PAUSED" }, 409);

      const { authUser, accountCreated, accountReused } =
        await ensureAuthIdentity(admin, email, password, displayName, existingAuthUser);
      if (authUser.id === ownerUserId) {
        await cleanupNewIdentity(admin, authUser.id, accountCreated);
        return reply({ error: "PLATFORM_OWNER_IDENTITY_CANNOT_BE_ADDED_AS_A_MEMBER" }, 409);
      }
      if (existingAccount) {
        const { error: roleUpdateError } = await caller.rpc("count_set_user_default_role", {
          p_user_id: authUser.id,
          p_role_id: role.id,
        });
        if (roleUpdateError) {
          return reply({ error: roleUpdateError.message }, 409);
        }
        const { error: nameUpdateError } = await caller.rpc("count_update_user_account", {
          p_user_id: authUser.id,
          p_display_name: displayName,
        });
        if (nameUpdateError) return reply({ error: nameUpdateError.message }, 409);
      } else {
        const { error: profileError } = await admin.from("count_user_accounts").insert({
          user_id: authUser.id, display_name: displayName, default_role_id: role.id,
          status: "active", created_by: authData.user.id, updated_by: authData.user.id,
        });
        if (profileError) {
          await cleanupNewIdentity(admin, authUser.id, accountCreated);
          return reply({ error: profileError.message || "USER_ACCOUNT_CREATE_FAILED" }, 409);
        }
      }
      const { error: auditError } = await admin.from("count_user_audit_log").insert({
        user_id: authUser.id, actor_id: authData.user.id,
        action: accountReused ? "account.reused_and_updated" : "account.created",
        details: {
          email, role_id: role.id, account_reused: accountReused,
          password_initialized: accountCreated, project_attached: false,
        },
      });
      return reply({
        ok: true, user_id: authUser.id, account_id: authUser.id,
        role_id: role.id, role: role.role_key, account_only: true,
        account_reused: accountReused, membership_reused: false,
        password_initialized: accountCreated, existing_password_changed: false,
        audit_warning: auditError?.message || null,
      });
    }

    if (!username) return reply({ error: "INVALID_INPUT" }, 400);
    if (!isPlatformOwner && !(await callerPermission(caller, "count_can_manage_project_members", { p_project_id: projectId }))) {
      return reply({ error: "TEAM_MANAGE_PERMISSION_REQUIRED" }, 403);
    }

    const { data: project, error: projectError } = await admin.from("count_projects")
      .select("id,client_id").eq("id", projectId).maybeSingle();
    if (projectError || !project) return reply({ error: "PROJECT_NOT_FOUND" }, 404);

    const roleKeyInput = String(body.role || "counter");
    let roleQuery = admin.from("count_roles")
      .select("id,role_key,name,scope,client_id,is_system,is_active")
      .eq("scope", "project").eq("is_active", true);
    roleQuery = roleIdInput
      ? roleQuery.eq("id", roleIdInput)
      : roleQuery.eq("role_key", roleKeyInput).eq("client_id", "00000000-0000-0000-0000-000000000000");
    // System roles use a NULL client_id; query their key separately to avoid relying on implicit NULL filters.
    const { data: role, error: roleError } = roleIdInput
      ? await roleQuery.maybeSingle()
      : await admin.from("count_roles").select("id,role_key,name,scope,client_id,is_system,is_active")
          .eq("scope", "project").eq("role_key", roleKeyInput).eq("is_system", true).is("client_id", null).eq("is_active", true).maybeSingle();
    if (roleError || !role || (role.client_id && role.client_id !== project.client_id)) {
      return reply({ error: "PROJECT_ROLE_NOT_FOUND_OR_OUT_OF_SCOPE" }, 400);
    }
    if (role.role_key === "client_admin" || role.scope !== "project") {
      return reply({ error: "CLIENT_ADMIN_ROLE_CANNOT_BE_ASSIGNED_TO_PROJECT_TEAM" }, 400);
    }
    if (!(await callerPermission(caller, "count_can_assign_project_role", { p_project_id: projectId, p_role_id: role.id }))) {
      return reply({ error: "ROLE_ASSIGNMENT_PERMISSION_REQUIRED" }, 403);
    }

    const { authUser, accountCreated, accountReused } =
      await ensureAuthIdentity(admin, email, password, displayName);

    if (authUser.id === ownerUserId) {

      await cleanupNewIdentity(admin, authUser.id, accountCreated);

      return reply({ error: "PLATFORM_OWNER_IDENTITY_CANNOT_BE_ADDED_AS_A_MEMBER" }, 409);

    }
    const { data: existingMembership, error: membershipLookupError } = await admin.from("count_members")
      .select("id,role,role_id,status,display_name,username")
      .eq("project_id", projectId).eq("user_id", authUser.id).maybeSingle();
    if (membershipLookupError) {
      await cleanupNewIdentity(admin, authUser.id, accountCreated);
      return reply({ error: "MEMBERSHIP_LOOKUP_FAILED: " + membershipLookupError.message }, 500);
    }
    if (existingMembership) {
      if (existingMembership.status !== "active") {
        await cleanupNewIdentity(admin, authUser.id, accountCreated);
        return reply({
          error: "MEMBERSHIP_EXISTS_NOT_ACTIVE",
          membership_id: existingMembership.id,
          membership_status: existingMembership.status,
          message: "الحساب مرتبط بهذا التكليف بعضوية غير نشطة. لا نعيد تفعيلها تلقائياً؛ استخدم إدارة المستخدمين لاستئناف العضوية.",
        }, 409);
      }
      const { data: existingAccountProfile } = await admin.from("count_user_accounts")
        .select("user_id,status").eq("user_id", authUser.id).maybeSingle();
      if (existingAccountProfile?.status === "paused") return reply({ error: "USER_ACCOUNT_PAUSED" }, 409);
      if (!existingAccountProfile) {
        const { error: profileError } = await admin.from("count_user_accounts").insert({
          user_id: authUser.id, display_name: displayName, default_role_id: role.client_id === null ? role.id : null,
          status: "active", created_by: authData.user.id, updated_by: authData.user.id,
        });
        if (profileError) return reply({ error: "USER_ACCOUNT_PROFILE_CREATE_FAILED" }, 500);
      }

      const { error: auditError } = await admin.from("count_audit_log").insert({
        project_id: projectId, actor_id: authData.user.id, action: "member.reused",
        entity_type: "member", entity_id: existingMembership.id,
        details: { email, username: existingMembership.username, role: existingMembership.role, auth_identity_reused: true },
      });
      return reply({
        ok: true, user_id: authUser.id, member_id: existingMembership.id,
        username: existingMembership.username, role: existingMembership.role,
        role_id: existingMembership.role_id,
        account_reused: true, membership_reused: true,
        existing_password_changed: false, audit_warning: auditError?.message || null,
      });
    }

    const memberRole = role.is_system ? role.role_key : "custom";
    const { data: memberRecord, error: insertError } = await admin.from("count_members").insert({
      project_id: projectId, user_id: authUser.id, display_name: displayName,
      username, role: memberRole, role_id: role.id, status: "active",
    }).select("id,role,role_id").single();
    if (insertError || !memberRecord) {
      await cleanupNewIdentity(admin, authUser.id, accountCreated);
      return reply({ error: insertError?.message || "MEMBERSHIP_CREATE_FAILED" }, 409);
    }
    const { data: existingAccountProfile, error: profileLookupError } = await admin.from("count_user_accounts")
      .select("user_id,status").eq("user_id", authUser.id).maybeSingle();
    if (profileLookupError || existingAccountProfile?.status === "paused") {
      await admin.from("count_members").delete().eq("id", memberRecord.id).eq("project_id", projectId);
      await cleanupNewIdentity(admin, authUser.id, accountCreated);
      return reply({ error: profileLookupError?.message || "USER_ACCOUNT_PAUSED" }, 409);
    }
    if (!existingAccountProfile) {
      const { error: profileError } = await admin.from("count_user_accounts").insert({
        user_id: authUser.id, display_name: displayName, default_role_id: role.client_id === null ? role.id : null,
        status: "active", created_by: authData.user.id, updated_by: authData.user.id,
      });
      if (profileError) {
        await admin.from("count_members").delete().eq("id", memberRecord.id).eq("project_id", projectId);
        await cleanupNewIdentity(admin, authUser.id, accountCreated);
        return reply({ error: "USER_ACCOUNT_PROFILE_CREATE_FAILED: " + profileError.message }, 500);
      }
    }
    const { error: auditError } = await admin.from("count_audit_log").insert({
      project_id: projectId, actor_id: authData.user.id,
      action: accountReused ? "member.attached_existing_auth" : "member.created",
      entity_type: "member", entity_id: memberRecord.id,
      details: {
        email, username, role: memberRecord.role, role_id: memberRecord.role_id,
        account_reused: accountReused, existing_password_changed: false, password_initialized: accountCreated,
      },
    });
    return reply({
      ok: true, user_id: authUser.id, member_id: memberRecord.id, username,
      role: memberRecord.role, role_id: memberRecord.role_id,
      account_reused: accountReused, membership_reused: false,
      existing_password_changed: false, password_initialized: accountCreated,
      audit_warning: auditError?.message || null,
    });
  } catch (error) {
    const message = error instanceof Error ? error.message : "INTERNAL_ERROR";
    const known: Record<string, number> = {
      ACCOUNT_EXISTS_UNCONFIRMED: 409,
      PASSWORD_REQUIRED_FOR_NEW_ACCOUNT: 400,
      DUPLICATE_AUTH_EMAIL_IDENTITIES: 409,
      AUTH_USER_LOOKUP_LIMIT_REACHED: 503,
      LAST_ACTIVE_PROJECT_SUPERVISOR: 409,
    };
    return reply({ error: message }, known[message] || 500);
  }
});

```

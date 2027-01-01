import { test, expect, type Page } from "@playwright/test";

const ownerEmail = process.env.COUNTFLOW_OWNER_EMAIL || "";
const ownerPassword = process.env.COUNTFLOW_OWNER_PASSWORD || "";
const supervisorEmail = process.env.COUNTFLOW_SUPERVISOR_EMAIL || "";
const supervisorPassword = process.env.COUNTFLOW_SUPERVISOR_PASSWORD || "";
const counterEmail = process.env.COUNTFLOW_COUNTER_EMAIL || "";
const counterPassword = process.env.COUNTFLOW_COUNTER_PASSWORD || "";
const baseUrl = process.env.COUNTFLOW_BASE_URL || "";


async function installMockOwnerSession(page: Page, isOwner = true) {
  await page.route("**/supabase-js@2", route => route.fulfill({
    status: 200,
    contentType: "application/javascript",
    body: "window.supabase={createClient:function(){return window.__countflowMockDb;}};",
  }));
  await page.addInitScript((ownerFlag) => {
    const user = {
      id: ownerFlag ? "00000000-0000-4000-8000-000000000001" : "00000000-0000-4000-8000-000000000002",
      email: ownerFlag ? "owner@rawaea.com" : "qa.supervisor@example.invalid",
      email_confirmed_at: "2026-01-01T00:00:00.000Z",
      app_metadata: {},
      user_metadata: {},
    };
    const result = { data: [], error: null, count: 0 };
    const query = (singleData: any = null) => {
      const builder: any = {};
      for (const method of [
        "select", "insert", "upsert", "update", "delete", "eq", "neq", "gt", "gte",
        "lt", "lte", "is", "in", "not", "or", "filter", "order", "range", "limit",
        "match", "contains", "overlaps", "textSearch",
      ]) builder[method] = () => builder;
      builder.maybeSingle = async () => ({ data: singleData, error: null });
      builder.single = async () => ({ data: singleData, error: null });
      builder.then = (resolve: any, reject: any) => Promise.resolve(result).then(resolve, reject);
      return builder;
    };
    const authUpdates: any[] = [];
    (window as any).__countflowAuthUpdates = authUpdates;
    const mockDb: any = {
      auth: {
        getSession: async () => ({ data: { session: { access_token: "mock-owner-session", user } }, error: null }),
        getUser: async () => ({ data: { user }, error: null }),
        signInWithPassword: async (credentials: any) => ({
          data: { user: credentials?.email === user.email && credentials?.password ? user : null, session: { access_token: "mock-reauth-token", refresh_token: "mock-refresh" } },
          error: credentials?.email === user.email && credentials?.password ? null : { message: "Invalid login credentials" },
        }),
        updateUser: async (attributes: any) => {
          authUpdates.push(attributes);
          return { data: { user }, error: null };
        },
        onAuthStateChange: () => ({ data: { subscription: { unsubscribe() {} } } }),
        signOut: async () => ({ error: null }),
      },
      from: (table: string) => query(table === "count_user_accounts" ? {
        user_id: user.id, status: "active", default_role_id: "mock-supervisor-role",
      } : null),
      rpc: async (name: string) => {
        if (name === "count_is_platform_owner") return { data: ownerFlag, error: null };
        if (name === "count_my_project_admin_memberships" && !ownerFlag) return { data: [{
          member_id: "00000000-0000-4000-8000-000000000011",
          project_id: "00000000-0000-4000-8000-000000000021",
          project_name: "QA Supervisor Workspace", project_code: "QA-SUP-01", client_id: null,
          role_id: "00000000-0000-4000-8000-000000000012", role_key: "supervisor", role_name: "مشرف",
          display_name: "مشرف QA", operation_read: true, operation_manage: false, team_read: true,
          team_manage: true, location_read: true, location_manage: false, control_read: false,
        }], error: null };
        return { data: [], error: null };
      },
      channel: () => ({
        on() { return this; },
        subscribe() { return this; },
      }),
      removeChannel: async () => ({}),
      functions: { invoke: async () => ({ data: {}, error: null }) },
      storage: {
        from: () => ({
          createSignedUrl: async () => ({ data: { signedUrl: "https://example.invalid/signed" }, error: null }),
          createSignedUrls: async () => ({ data: [], error: null }),
          upload: async () => ({ data: {}, error: null }),
          remove: async () => ({ data: [], error: null }),
        }),
      },
    };
    (window as any).__countflowMockDb = mockDb;
  }, isOwner);
}


async function installMockOwnerPermissionWorkspace(page: Page) {
  await installMockOwnerImportSession(page);
  await page.addInitScript(() => {
    const state = (window as any).__countflowImportMock;
    const db = (window as any).__countflowMockDb;
    const client = state.tables.count_clients[0];
    const project = {
      id: "00000000-0000-4000-8000-000000000021",
      client_id: client.id,
      name: "QA Permission Workspace",
      code: "QA-PERM-01",
      status: "active",
      created_at: "2026-12-03T00:00:00.000Z",
      updated_at: "2026-12-03T00:00:00.000Z",
    };
    const secondProject = {
      id: "00000000-0000-4000-8000-000000000022",
      client_id: client.id,
      name: "QA Permission Workspace Second",
      code: "QA-PERM-02",
      status: "active",
      created_at: "2026-12-03T00:00:00.000Z",
      updated_at: "2026-12-03T00:00:00.000Z",
    };
    state.tables.count_projects.push(project, secondProject);
    state.tables.count_roles = [];
    state.tables.count_role_permissions = [];
    state.tables.count_members = [];
    state.tables.count_user_accounts = [];
    state.tables.count_permissions = [
      { code: "app.admin.access", name: "دخول النظام الأم", permission_group: "operations", scope: "project", is_sensitive: false },
      { code: "operation.read", name: "عرض العمليات", permission_group: "operations", scope: "project", is_sensitive: false },
      { code: "operation.manage", name: "إدارة عملية الجرد", permission_group: "operations", scope: "project", is_sensitive: false },
      { code: "team.read", name: "عرض الفريق", permission_group: "team", scope: "project", is_sensitive: false },
      { code: "team.manage", name: "إدارة الفريق", permission_group: "team", scope: "project", is_sensitive: true },
      { code: "app.supervisor.access", name: "دخول تطبيق المشرف", permission_group: "operations", scope: "project", is_sensitive: false },
      { code: "app.counter.access", name: "دخول تطبيق العد", permission_group: "counting", scope: "project", is_sensitive: false },
      { code: "count.entry.create", name: "تسجيل كميات الجرد", permission_group: "counting", scope: "project", is_sensitive: false },
      { code: "control.read", name: "المراقبة اللحظية", permission_group: "control", scope: "project", is_sensitive: false },
      { code: "app.monitoring.access", name: "دخول تطبيق المراقبة", permission_group: "control", scope: "project", is_sensitive: false },
    ];
    const originalRpc = db.rpc.bind(db);
    db.rpc = async (name: string, args: any) => {
      if (name === "count_can_manage_project_members" || name === "count_can_manage_operation") return { data: true, error: null };
      if (name === "count_project_assignable_roles") {
        const project = state.tables.count_projects.find((row: any) => row.id === args?.p_project_id);
        return { data: state.tables.count_roles.filter((role: any) => role.scope === "project" && role.is_active !== false && (role.is_system || role.client_id === null || role.client_id === project?.client_id)), error: null };
      }
      if (name === "count_project_member_directory_v2") return { data: state.tables.count_members.map((member: any) => {
        const role=state.tables.count_roles.find((item:any)=>item.id===member.role_id);
        const grants=state.tables.count_role_permissions.filter((grant:any)=>grant.role_id===member.role_id).map((grant:any)=>grant.permission_code);
        const memberIds=state.tables.count_members.filter((row:any)=>row.user_id===member.user_id).map((row:any)=>row.id);
        const openStatuses=["planned","active","paused","review"];
        const busyByCounter=state.tables.count_assignments.some((assignment:any)=>memberIds.includes(assignment.member_id)&&["assigned","active"].includes(assignment.status)&&openStatuses.includes(state.tables.count_sessions.find((session:any)=>session.id===assignment.session_id)?.status));
        const busyBySupervisor=state.tables.count_sessions.some((session:any)=>openStatuses.includes(session.status)&&memberIds.includes(session.supervisor_member_id));
        const busyByRecount=(state.tables.count_recount_tasks||[]).some((task:any)=>memberIds.includes(task.assigned_member_id)&&["assigned","in_progress","escalated"].includes(task.status)&&openStatuses.includes(state.tables.count_sessions.find((session:any)=>session.id===task.session_id)?.status));
        const account=state.tables.count_user_accounts.find((row:any)=>row.user_id===member.user_id);
        const accountActive=!account||account.status==="active";
        const application_permissions=[...grants];
        if(["active","removed"].includes(member.status)&&accountActive&&!busyByCounter&&!busyBySupervisor&&!busyByRecount)application_permissions.push("count.operation.assignable");
        return {...member,email:member.email||"qa.user@example.invalid",role_name:role?.name||member.role,application_permissions};
      }), error: null };
      if (name === "count_user_directory") return { data: state.tables.count_user_accounts.map((account: any) => {
        const role = state.tables.count_roles.find((item: any) => item.id === account.default_role_id);
        const rolePermissions = state.tables.count_role_permissions.filter((grant: any) => grant.role_id === account.default_role_id).map((grant: any) => grant.permission_code);
        const memberIds = state.tables.count_members.filter((member: any) => member.user_id === account.user_id).map((member: any) => member.id);
        const openStatuses = ["planned","active","paused","review"];
        const busyByCounter = state.tables.count_assignments.some((assignment: any) => memberIds.includes(assignment.member_id)
          && ["assigned","active"].includes(assignment.status)
          && openStatuses.includes(state.tables.count_sessions.find((session: any) => session.id === assignment.session_id)?.status));
        const busyBySupervisor = state.tables.count_sessions.some((session: any) => openStatuses.includes(session.status)
          && memberIds.includes(session.supervisor_member_id));
        const busyByRecount = (state.tables.count_recount_tasks || []).some((task: any) => memberIds.includes(task.assigned_member_id)
          && ["assigned","in_progress","escalated"].includes(task.status)
          && openStatuses.includes(state.tables.count_sessions.find((session: any) => session.id === task.session_id)?.status));
        const applicationPermissions = new Set<string>(Array.isArray(account.application_permissions) ? account.application_permissions : rolePermissions);
        applicationPermissions.delete("count.operation.assignable");
        if (account.status === "active" && !busyByCounter && !busyBySupervisor && !busyByRecount) applicationPermissions.add("count.operation.assignable");
        const projectAssignments = Array.isArray(account.project_assignments) && account.project_assignments.length
          ? account.project_assignments
          : state.tables.count_members.filter((member: any) => member.user_id === account.user_id).map((member: any) => {
            const membershipRole = state.tables.count_roles.find((item: any) => item.id === member.role_id);
            const permissions = state.tables.count_role_permissions.filter((grant: any) => grant.role_id === member.role_id).map((grant: any) => grant.permission_code);
            return { project_id: member.project_id, membership_status: member.status, membership_role_id: member.role_id,
              membership_role_key: membershipRole?.role_key || member.role, membership_role_name: membershipRole?.name || member.role,
              application_permissions: permissions, default_role_permissions: permissions };
          });
        return { ...account, user_id: account.user_id, email: account.email, display_name: account.display_name,
          role_id: account.default_role_id, role_key: role?.role_key || null, role_name: role?.name || null,
          status: account.status, created_at: account.created_at, updated_at: account.updated_at,
          application_permissions: [...applicationPermissions], project_assignments: projectAssignments };
      }), error: null };
      if (name === "count_update_role_permissions" || name === "count_update_system_role_permissions") {
        state.tables.count_role_permissions = state.tables.count_role_permissions.filter((grant: any) => grant.role_id !== args.p_role_id);
        for (const code of args.p_permission_codes || []) state.tables.count_role_permissions.push({ role_id: args.p_role_id, permission_code: code });
        state.rpcCalls.push({ name, roleId: args.p_role_id, codes: args.p_permission_codes || [] });
        return { data: { ok: true, updated: true }, error: null };
      }
      if (name === "count_update_custom_project_role") {
        const role = state.tables.count_roles.find((item: any) => item.id === args.p_role_id);
        if (!role || role.is_system) return { data: null, error: { message: "CUSTOM_PROJECT_ROLE_NOT_FOUND" } };
        role.name = args.p_name;
        role.description = args.p_description;
        state.tables.count_role_permissions = state.tables.count_role_permissions.filter((grant: any) => grant.role_id !== args.p_role_id);
        for (const code of args.p_permission_codes || []) state.tables.count_role_permissions.push({ role_id: args.p_role_id, permission_code: code });
        state.rpcCalls.push({ name, roleId: args.p_role_id, codes: args.p_permission_codes || [], roleName: role.name });
        return { data: { ok: true, updated: true }, error: null };
      }
      return originalRpc(name, args);
    };
    const originalFrom = db.from.bind(db);
    let roleSerial = 0;
    db.from = (table: string) => {
      const query = originalFrom(table);
      if (table === "count_roles") {
        let inserted: any = null, deleteRequested = false;
        const originalEq = query.eq.bind(query);
        query.insert = (value: any) => {
          inserted = { id: "mock-role-" + (++roleSerial), ...value };
          state.tables.count_roles.push(inserted);
          return query;
        };
        query.delete = () => { deleteRequested = true; return query; };
        query.eq = (column: string, value: any) => {
          if (deleteRequested && column === "id") {
            state.tables.count_roles = state.tables.count_roles.filter((role: any) => role.id !== value);
            state.tables.count_role_permissions = state.tables.count_role_permissions.filter((grant: any) => grant.role_id !== value);
          }
          return originalEq(column, value);
        };
        query.single = async () => ({ data: inserted, error: null });
      }
      return query;
    };
    state.provisionCalls = [];
    let authSerial = 0, membershipSerial = 0;
    db.functions.invoke = async (name: string, options: any) => {
      const body = options?.body || {};
      state.provisionCalls.push({ name, body });
      if (name !== "counting-provision-member" || body.action !== "create") {
        return { data: { ok: true, audit_warning: false }, error: null };
      }
      let account = state.tables.count_user_accounts.find((row: any) => row.email === body.email);
      const accountReused = Boolean(account);
      if (!account) {
        account = {
          user_id: "mock-auth-user-" + (++authSerial), email: body.email, display_name: body.display_name,
          default_role_id: body.role_id, status: "active", created_at: "2026-12-04T00:00:00.000Z",
          updated_at: "2026-12-04T00:00:00.000Z", project_assignments: [],
        };
        state.tables.count_user_accounts.push(account);
      }
      if (body.project_id) {
        const project = state.tables.count_projects.find((row: any) => row.id === body.project_id);
        const existing = state.tables.count_members.find((row: any) => row.project_id === body.project_id && row.user_id === account.user_id);
        if (!existing) state.tables.count_members.push({
          id: "mock-membership-" + (++membershipSerial), user_id: account.user_id, project_id: body.project_id,
          display_name: account.display_name, username: account.email, role: "custom", role_id: body.role_id, status: "active",
        });
        account.project_assignments = (account.project_assignments || []).filter((item: any) => item.project_id !== body.project_id);
        account.project_assignments.push({
          project_id: body.project_id, project_name: project?.name, project_code: project?.code,
          membership_status: "active", membership_role_name: state.tables.count_roles.find((role: any) => role.id === body.role_id)?.name,
          operation_count: 0,
        });
        return { data: { ok: true, account_only: false, user_id: account.user_id, account_reused: accountReused, membership_reused: Boolean(existing), audit_warning: false }, error: null };
      }
      return { data: { ok: true, account_only: true, user_id: account.user_id, role_id: body.role_id, role: body.role, account_reused: accountReused, membership_reused: false, audit_warning: false }, error: null };
    };
    (window as any).__countflowPermissionProjectId = project.id;
  });
}

function ean13(serial: number) {
  const base = String(200000000000 + serial).padStart(12, "0");
  const sum = [...base].reduce((total, digit, index) => total + Number(digit) * (index % 2 === 0 ? 1 : 3), 0);
  return base + String((10 - (sum % 10)) % 10);
}

async function installMockOwnerImportSession(page: Page, configureOwnerWorkflow = false, configureSupervisorWorkspace = false, configureSupervisorScopeScenario = false, configureSupervisorPendingScenario = false, configureSupervisorVarianceScenario = false, configureOperationsF2Scenario = false) {
  await page.route("**/supabase-js@2", route => route.fulfill({
    status: 200,
    contentType: "application/javascript",
    body: "window.supabase={createClient:function(){return window.__countflowMockDb;}};",
  }));
  await page.addInitScript((options: { configureOwnerWorkflow: boolean; configureSupervisorWorkspace: boolean; configureSupervisorScopeScenario: boolean; configureSupervisorPendingScenario: boolean; configureSupervisorVarianceScenario: boolean; configureOperationsF2Scenario: boolean }) => {
    const { configureOwnerWorkflow, configureSupervisorWorkspace, configureSupervisorScopeScenario, configureSupervisorPendingScenario, configureSupervisorVarianceScenario, configureOperationsF2Scenario } = options;
    const client = {
      id: "00000000-0000-4000-8000-000000000011",
      code: "QA-CARREFOUR",
      name: "QA Carrefour",
      industry: "retail",
      status: "active",
      default_timezone: "Africa/Cairo",
      default_currency: "EGP",
      created_at: "2026-12-01T00:00:00.000Z",
    };
    const existing = {
      id: "mock-catalog-existing",
      canonical_sku: "QA-EXISTING-0001",
      barcode: "4006381333931",
      name: "Existing Global Product",
      category: "QA",
      base_unit: "قطعة",
      units: [],
      is_active: true,
      image_storage_path: null,
    };
    const state: any = {
      tables: {
        count_clients: [client],
        count_projects: [],
        count_user_accounts: [],
        count_client_members: [],
        count_client_audit_log: [],
        count_roles: [],
        count_permissions: [],
        count_role_permissions: [],
        count_catalog_products: [existing],
        count_client_products: [],
        count_locations: [],
        count_members: [],
        count_sessions: [],
        count_assignments: [],
        count_teams: [],
        count_session_teams: [],
        count_session_team_members: [],
        count_recount_tasks: [],
      },
      // Indexed identity lookups keep the 50k-row browser E2E representative of
      // the indexed database path rather than turning the mock into O(n²) work.
      catalogBySku: new Map([[existing.canonical_sku.toLowerCase(), existing]]),
      catalogByBarcode: new Map([[existing.barcode.toLowerCase(), existing]]),
      clientMappingKeys: new Set<string>(),
      rpcCalls: [],
      realtimeTopics: [],
      catalogInserted: 0,
      catalogMatched: 0,
      clientInserted: 0,
      clientUpdated: 0,
      duplicates: 0,
      rejected: 0,
    };

    const ilike = (value: unknown, pattern: unknown) => {
      const needle = String(pattern ?? "").replace(/^%|%$/g, "").toLocaleLowerCase();
      return String(value ?? "").toLocaleLowerCase().includes(needle);
    };

    function makeQuery(table: string) {
      const filters: Array<(row: any) => boolean> = [];
      const orders: Array<{ key: string; ascending: boolean }> = [];
      let start = 0;
      let end = Number.POSITIVE_INFINITY;
      let head = false;
      let wantsCount = false;
      let operation: "select" | "insert" | "update" | "upsert" | "delete" = "select";
      let payload: any = null;
      const builder: any = {};
      builder.select = (_columns?: string, options?: any) => {
        if (options?.head) head = true;
        if (options?.count) wantsCount = true;
        return builder;
      };
      builder.insert = (value: any) => { operation = "insert"; payload = value; return builder; };
      builder.upsert = (value: any) => { operation = "upsert"; payload = value; return builder; };
      builder.update = (value: any) => { operation = "update"; payload = value; return builder; };
      builder.delete = () => { operation = "delete"; return builder; };
      builder.eq = (key: string, value: any) => { filters.push(row => row?.[key] === value); return builder; };
      builder.neq = (key: string, value: any) => { filters.push(row => row?.[key] !== value); return builder; };
      builder.gt = (key: string, value: any) => { filters.push(row => row?.[key] > value); return builder; };
      builder.gte = (key: string, value: any) => { filters.push(row => row?.[key] >= value); return builder; };
      builder.lt = (key: string, value: any) => { filters.push(row => row?.[key] < value); return builder; };
      builder.lte = (key: string, value: any) => { filters.push(row => row?.[key] <= value); return builder; };
      builder.is = (key: string, value: any) => { filters.push(row => row?.[key] === value); return builder; };
      builder.in = (key: string, values: any[]) => { const set = new Set(values || []); filters.push(row => set.has(row?.[key])); return builder; };
      builder.not = () => builder;
      builder.filter = (key: string, op: string, value: any) => {
        if (op === "eq") filters.push(row => row?.[key] === value);
        return builder;
      };
      builder.or = (expression: string) => {
        const tests = String(expression || "").split(",").map(part => {
          const match = part.match(/^([a-z0-9_]+)\.ilike\.(.*)$/i);
          return match ? (row: any) => ilike(row?.[match[1]], match[2]) : null;
        }).filter(Boolean) as Array<(row: any) => boolean>;
        if (tests.length) filters.push(row => tests.some(test => test(row)));
        return builder;
      };
      builder.order = (key: string, options?: any) => { orders.push({ key, ascending: options?.ascending !== false }); return builder; };
      builder.range = (from: number, to: number) => { start = from; end = to + 1; return builder; };
      builder.limit = (count: number) => { end = Math.min(end, start + count); return builder; };
      const execute = () => {
        let rows = [...(state.tables[table] || [])];
        rows = rows.filter(row => filters.every(filter => filter(row)));
        for (const order of [...orders].reverse()) {
          rows.sort((a, b) => {
            const av = a?.[order.key] ?? "";
            const bv = b?.[order.key] ?? "";
            const cmp = String(av).localeCompare(String(bv), "en", { numeric: true });
            return order.ascending ? cmp : -cmp;
          });
        }
        const count = rows.length;
        if (operation === "insert" || operation === "upsert") {
          const values = Array.isArray(payload) ? payload : [payload];
          const insertedRows = values.map((value: any) => ({ id: "mock-row-" + state.tables[table].length, ...value }));
          state.tables[table].push(...insertedRows);
          rows = insertedRows;
        } else if (operation === "update") {
          rows.forEach(row => {
            Object.assign(row, payload);
            if (table === "count_entries" && ("product_id" in payload || "quantity" in payload || "unit" in payload)) {
              row.base_quantity = Number(row.quantity || 0) * Number(row.unit_factor_to_base || 1);
            }
          });
        } else if (operation === "delete") {
          state.tables[table] = (state.tables[table] || []).filter(row => !rows.includes(row));
          rows = [];
        }
        const data = head ? null : rows.slice(start, end);
        return { data, error: null, count: wantsCount ? count : null };
      };
      builder.then = (resolve: any, reject: any) => Promise.resolve(execute()).then(resolve, reject);
      builder.maybeSingle = async () => {
        const result = execute();
        return { data: result.data?.[0] || null, error: null };
      };
      builder.single = async () => {
        const result = execute();
        return { data: result.data?.[0] || null, error: null };
      };
      return builder;
    }

    const mockDb: any = {
      auth: {
        getSession: async () => ({ data: { session: { access_token: "mock-owner-import-session", user: {
          id: "00000000-0000-4000-8000-000000000001",
          email: "owner@rawaea.com",
          email_confirmed_at: "2026-01-01T00:00:00.000Z",
          app_metadata: {},
          user_metadata: {},
        } } }, error: null }),
        getUser: async () => ({ data: { user: {
          id: "00000000-0000-4000-8000-000000000001",
          email: "owner@rawaea.com",
          email_confirmed_at: "2026-01-01T00:00:00.000Z",
          app_metadata: {},
          user_metadata: {},
        } }, error: null }),
        onAuthStateChange: () => ({ data: { subscription: { unsubscribe() {} } } }),
        signOut: async () => ({ error: null }),
      },
      from: (table: string) => makeQuery(table),
      rpc: async (name: string, args: any) => {
        state.rpcCalls.push({ name, args: args ? { ...args } : {}, rowCount: args?.p_rows?.length || 0, clientId: args?.p_client_id || null, sessionId: args?.p_session_id || null, memberId: args?.p_member_id || null, action: args?.p_action || null });
        if (name === "count_mission_team_active_roster") {
          const sessionTeamIds = new Set(state.tables.count_session_teams
            .filter((team: any) => team.session_id === args?.p_session_id)
            .map((team: any) => team.id));
          const removedMemberIds = new Set(state.tables.count_session_team_members.filter((snapshot: any) =>
            sessionTeamIds.has(snapshot.session_team_id) && snapshot.status === "removed"
          ).map((snapshot: any) => snapshot.member_id));
          const rows = state.tables.count_assignments.filter((assignment: any) =>
            assignment.session_id === args?.p_session_id
            && ["assigned", "active"].includes(assignment.status)
            && !removedMemberIds.has(assignment.member_id)
          );
          const byId = new Map(state.tables.count_members.map((member: any) => [member.id, member]));
          const data = [...new Map(rows.map((assignment: any) => {
            const member: any = byId.get(assignment.member_id);
            return [assignment.member_id, member ? {
              id: member.id, user_id: member.user_id, display_name: member.display_name,
              username: member.username, role: member.role, status: member.status,
              last_seen_at: member.last_seen_at || null, created_at: member.created_at || null,
            } : null];
          }).filter((entry: any) => entry[1] && entry[1].status === "active")).values()];
          return { data, error: null };
        }
        if (name === "count_mission_team_removed_assignment_ids") {
          const sessionTeamIds = new Set(state.tables.count_session_teams
            .filter((team: any) => team.session_id === args?.p_session_id)
            .map((team: any) => team.id));
          const removedRows = state.tables.count_session_team_members.filter((snapshot: any) =>
            sessionTeamIds.has(snapshot.session_team_id)
            && snapshot.status === "removed" && snapshot.assignment_id);
          return { data: [...new Map(removedRows.map((row: any) => [row.assignment_id, { assignment_id: row.assignment_id }])).values()], error: null };
        }
        if (name === "count_assignment_location_options") {
          const session=state.tables.count_sessions.find((row:any)=>row.id===args?.p_session_id);
          if(!session)return {data:null,error:{message:"SESSION_NOT_FOUND"}};
          const rootId=session.site_location_id||session.branch_location_id;
          const rows=(state.tables.count_locations||[]).filter((row:any)=>row.project_id===session.project_id);
          const byId=new Map(rows.map((row:any)=>[row.id,row]));
          const children=new Map<string,any[]>();
          for(const row of rows){const list=children.get(row.parent_id||"")||[];list.push(row);children.set(row.parent_id||"",list);}
          const seen=new Set<string>(),queue:string[]=rootId?[rootId]:[],options:any[]=[];
          for(let cursor=0;cursor<queue.length;cursor++){
            const id=queue[cursor];if(seen.has(id))continue;seen.add(id);
            const row=byId.get(id);
            if(row&&["store","warehouse"].includes(String(row.location_type||"").toLowerCase()))options.push(row);
            for(const child of children.get(id)||[])queue.push(child.id);
          }
          return {data:options.map((row:any)=>({location_id:row.id,code:row.code,name:row.name,location_type:row.location_type,depth:1})),error:null};
        }
        if (name === "count_assign_member_to_location") {
          const session=state.tables.count_sessions.find((row:any)=>row.id===args?.p_session_id);
          if(!session)return {data:null,error:{message:"SESSION_NOT_FOUND"}};
          let member=state.tables.count_members.find((row:any)=>row.project_id===session.project_id&&row.user_id===args?.p_user_id);
          if(!member){
            const stableMemberId=args.p_user_id==="a4600000-0000-4000-8000-000000000250"
              ?"a4600000-0000-4000-8000-000000000251"
              :"qa-new-counter-member-"+state.tables.count_members.length;
            member={id:stableMemberId,user_id:args.p_user_id,project_id:session.project_id,role:"counter",role_id:"mock-counter-role",status:"active",display_name:"QA New Counter",username:"qa-new-counter"};
            state.tables.count_members.push(member);
          }
          let assignment=state.tables.count_assignments.find((row:any)=>row.session_id===session.id&&row.member_id===member.id&&["assigned","active","paused"].includes(row.status));
          if(assignment){assignment.location_id=args.p_location_id;assignment.status="assigned";}
          else {assignment={id:"qa-location-assignment-"+state.tables.count_assignments.length,project_id:session.project_id,session_id:session.id,member_id:member.id,location_id:args.p_location_id,status:"assigned"};state.tables.count_assignments.push(assignment);}
          state.rpcCalls.push({name,args});
          return {data:{assignment_id:assignment.id,member_id:member.id,location_id:assignment.location_id,location_assignment_saved:true,status:assignment.status},error:null};
        }
        if (name === "count_mission_team_candidates") {
          const session = state.tables.count_sessions.find((row: any) => row.id === args?.p_session_id);
          if (!session) return { data: null, error: { message: "SESSION_NOT_FOUND" } };
          const openStatuses = ["planned", "active", "paused", "review"];
          const counterRole = state.tables.count_roles.find((role: any) =>
            role.role_key === "counter" && role.scope === "project" && role.client_id == null
            && role.is_system === true && role.is_active === true
            && ["count.entry.create", "app.counter.access"].every((permission: string) =>
              state.tables.count_role_permissions.some((grant: any) =>
                grant.role_id === role.id && grant.permission_code === permission)));
          if (!counterRole || !openStatuses.includes(session.status)) {
            return { data: [], error: null };
          }
          const candidates = state.tables.count_user_accounts.filter((account: any) => {
            if (account.status !== "active" || account.default_role_id !== counterRole.id
              || account.user_id === "00000000-0000-4000-8000-000000000001") return false;
            const memberships = state.tables.count_members.filter((row: any) => row.user_id === account.user_id);
            const targetMembership = memberships.find((row: any) => row.project_id === session.project_id);
            if (targetMembership && !(["active", "paused"].includes(targetMembership.status)
              && targetMembership.role_id === counterRole.id)) return false;
            const memberIds = new Set(memberships.map((row: any) => row.id));
            const currentSessionHistory = state.tables.count_assignments.some((assignment: any) =>
              assignment.session_id === session.id && assignment.project_id === session.project_id
              && memberIds.has(assignment.member_id)
              && (["assigned", "active", "done"].includes(assignment.status)
                || (assignment.status === "paused" && assignment.location_id != null
                  && !state.tables.count_session_team_members.some((snapshot: any) =>
                    snapshot.assignment_id === assignment.id && snapshot.status === "removed"))));
            if (currentSessionHistory) return false;
            const busyInAnyOpenOperation = state.tables.count_assignments.some((assignment: any) => {
              if (!memberIds.has(assignment.member_id) || !["assigned", "active"].includes(assignment.status)) return false;
              const otherSession = state.tables.count_sessions.find((row: any) => row.id === assignment.session_id);
              return !!otherSession && openStatuses.includes(otherSession.status);
            });
            if (busyInAnyOpenOperation) return false;
            const busyAsSupervisor = state.tables.count_sessions.some((otherSession: any) =>
              openStatuses.includes(otherSession.status) && memberIds.has(otherSession.supervisor_member_id));
            if (busyAsSupervisor) return false;
            const busyOnRecount = (state.tables.count_recount_tasks || []).some((task: any) => {
              if (!memberIds.has(task.assigned_member_id)
                || !["assigned", "in_progress", "escalated"].includes(task.status)) return false;
              const recountSession = state.tables.count_sessions.find((row: any) => row.id === task.session_id);
              return !!recountSession && openStatuses.includes(recountSession.status);
            });
            return !busyOnRecount;
          }).map((account: any) => ({ user_id: account.user_id, display_name: account.display_name || account.email || "عداد" }))
            .sort((left: any, right: any) => String(left.display_name).localeCompare(String(right.display_name), "ar")
              || String(left.user_id).localeCompare(String(right.user_id)));
          return { data: candidates, error: null };
        }
        if (name === "count_update_operation_v1") {
          const session = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
          if (!session) return { data: null, error: { message: "SESSION_NOT_FOUND" } };
          Object.assign(session, { name: args.p_name, branch_location_id: args.p_branch_id, planned_start_at: args.p_start_date, instructions: args.p_notes });
          const overview = (state.tables.count_operation_overview || []).find((row: any) => row.session_id === args.p_session_id);
          if (overview) overview.operation_name = args.p_name;
          return { data: session, error: null };
        }
        if (name === "count_update_operation_settings_v1") {
          const session = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
          if (!session) return { data: null, error: { message: "SESSION_NOT_FOUND" } };
          Object.assign(session, {
            site_location_id: args.p_site_location_id,
            operation_code: args.p_operation_code,
            operation_type: args.p_operation_type,
            planned_end_at: args.p_planned_end_at,
            schedule_timezone: args.p_timezone,
            priority: args.p_priority,
            counting_mode: args.p_counting_mode,
            show_expected_quantity: args.p_show_expected_quantity,
            capture_images: args.p_capture_images,
            require_images: args.p_require_images,
            allow_unknown_products: args.p_allow_unknown_products,
          });
          state.operationSettingsSave = { sessionId: args.p_session_id, saved: true };
          return { data: session, error: null };
        }
        if (name === "count_assign_member_to_session") {
          const session = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
          const assignment = { id: "mock-direct-assignment-" + (state.tables.count_assignments.length + 1), project_id: session?.project_id, session_id: args.p_session_id, member_id: args.p_member_id, location_id: null, status: "assigned", assigned_at: new Date().toISOString() };
          state.tables.count_assignments.push(assignment);
          if(args.p_member_id==="QA_F2_COUNTER_EXTRA_001"){
            state.tables.count_assignments.push({id:"QA_F2_USER_ASSIGNMENT_EXTRA_LOCATION",project_id:session?.project_id,session_id:args.p_session_id,member_id:args.p_member_id,location_id:"QA_F2_BRANCH_ALT",status:"assigned",assigned_at:new Date().toISOString()});
          }
          return { data: assignment, error: null };
        }
        if (name === "count_rotate_session_member") {
          const assignment = state.tables.count_assignments.find((row: any) => row.session_id === args.p_session_id && row.member_id === args.p_member_id && (row.location_id || null) === (args.p_location_id || null) && ["assigned", "active"].includes(row.status));
          if (!assignment) return { data: null, error: { message: "ASSIGNMENT_NOT_FOUND" } };
          assignment.status = "paused";
          if(args.p_action==="remove"){
            const team=state.tables.count_session_teams.find((row:any)=>row.session_id===args.p_session_id&&row.project_id===assignment.project_id&&row.status==="active");
            let snapshot=state.tables.count_session_team_members.find((row:any)=>row.session_team_id===team?.id&&row.member_id===args.p_member_id);
            if(!snapshot&&team){snapshot={id:"mock-removed-snapshot-"+args.p_member_id,project_id:assignment.project_id,session_team_id:team.id,member_id:args.p_member_id,assignment_id:assignment.id,assignment_origin:"preexisting",status:"assigned",removed_at:null};state.tables.count_session_team_members.push(snapshot);}
            if(snapshot){snapshot.status="removed";snapshot.removed_at=new Date().toISOString();}
          }else if(args.p_action==="pause"){
            for(const snapshot of state.tables.count_session_team_members.filter((row:any)=>row.assignment_id===assignment.id&&["assigned","active"].includes(row.status)))snapshot.status="paused";
          }
          if (args.p_action === "replace") {
            state.tables.count_assignments.push({ id: "mock-replacement-assignment-" + (state.tables.count_assignments.length + 1), project_id: assignment.project_id, session_id: args.p_session_id, member_id: args.p_replacement_member_id, location_id: args.p_location_id || null, status: "assigned", assigned_at: new Date().toISOString() });
            if(args.p_replacement_member_id==="QA_F2_COUNTER_C")state.tables.count_assignments.push({id:"QA_F2_SWITCH_EXTRA_LOCATION",project_id:assignment.project_id,session_id:args.p_session_id,member_id:args.p_replacement_member_id,location_id:"QA_F2_BRANCH_ALT",status:"assigned",assigned_at:new Date().toISOString()});
          }
          return { data: { action: args.p_action, count_history_preserved: true }, error: null };
        }
        if (name === "count_is_platform_owner") return { data: true, error: null };
        if (name === "count_user_directory" || name === "count_project_assignable_account_directory") {
          const projectIds = Array.isArray(args?.p_project_ids) ? args.p_project_ids : [];
          const openStatuses = ["planned","active","paused","review"];
          const accounts = (state.tables.count_user_accounts || []).filter((account: any) => account.user_id !== "00000000-0000-4000-8000-000000000001");
          const rows = accounts.map((account: any) => {
            const defaultRole = state.tables.count_roles.find((role: any) => role.id === account.default_role_id);
            const memberships = state.tables.count_members.filter((member: any) => member.user_id === account.user_id);
            const memberIds = memberships.map((member: any) => member.id);
            const permissions = new Set<string>([
              ...(state.tables.count_role_permissions.filter((grant: any) => grant.role_id === account.default_role_id).map((grant: any) => grant.permission_code)),
              ...(memberships.flatMap((member: any) => state.tables.count_role_permissions.filter((grant: any) => grant.role_id === member.role_id).map((grant: any) => grant.permission_code))),
            ]);
            const busyCounter = state.tables.count_assignments.some((assignment: any) => memberIds.includes(assignment.member_id)
              && ["assigned","active"].includes(assignment.status)
              && openStatuses.includes(state.tables.count_sessions.find((session: any) => session.id === assignment.session_id)?.status));
            const busySupervisor = state.tables.count_sessions.some((session: any) => openStatuses.includes(session.status)
              && memberIds.includes(session.supervisor_member_id));
            const busyRecount = (state.tables.count_recount_tasks || []).some((task: any) => memberIds.includes(task.assigned_member_id)
              && ["assigned","in_progress","escalated"].includes(task.status)
              && openStatuses.includes(state.tables.count_sessions.find((session: any) => session.id === task.session_id)?.status));
            const eligible = (defaultRole?.role_key === "supervisor"
              && ["app.supervisor.access","team.manage","operation.read"].every((code: string) => permissions.has(code)))
              || (defaultRole?.role_key === "counter"
                && ["app.counter.access","count.entry.create"].every((code: string) => permissions.has(code)))
              || memberships.some((member: any) => {
                const role = state.tables.count_roles.find((item: any) => item.id === member.role_id);
                const grants = new Set(state.tables.count_role_permissions.filter((grant: any) => grant.role_id === member.role_id).map((grant: any) => grant.permission_code));
                return (role?.role_key === "supervisor" && ["app.supervisor.access","team.manage","operation.read"].every((code: string) => grants.has(code)))
                  || (role?.role_key === "counter" && ["app.counter.access","count.entry.create"].every((code: string) => grants.has(code)));
              });
            permissions.delete("count.operation.assignable");
            if (account.status === "active" && eligible && !busyCounter && !busySupervisor && !busyRecount) permissions.add("count.operation.assignable");
            const projectAssignments = Array.isArray(account.project_assignments) && account.project_assignments.length
              ? account.project_assignments
              : memberships.map((member: any) => {
                const role = state.tables.count_roles.find((item: any) => item.id === member.role_id);
                const grants = state.tables.count_role_permissions.filter((grant: any) => grant.role_id === member.role_id).map((grant: any) => grant.permission_code);
                return { project_id: member.project_id, membership_status: member.status, membership_role_id: member.role_id,
                  membership_role_key: role?.role_key || member.role, membership_role_name: role?.name || member.role,
                  application_permissions: grants, default_role_permissions: grants };
              });
            return { ...account, role_id: account.default_role_id, role_key: defaultRole?.role_key || null,
              role_name: defaultRole?.name || null, application_permissions: [...permissions], project_assignments: projectAssignments };
          });
          const scopedRows = name === "count_project_assignable_account_directory"
            ? rows.filter((row: any) => projectIds.length > 0 && row.status === "active" && (row.application_permissions || []).includes("count.operation.assignable"))
            : rows;
          return { data: scopedRows, error: null };
        }
        if (name === "count_project_member_directory_v2") {
          const projectIds = Array.isArray(args?.p_project_ids) ? args.p_project_ids : [];
          const openStatuses = ["planned","active","paused","review"];
          const rows = (state.tables.count_members || []).filter((member: any) => !projectIds.length || projectIds.includes(member.project_id)).map((member: any) => {
            const role = state.tables.count_roles.find((item: any) => item.id === member.role_id);
            const account = state.tables.count_user_accounts.find((item: any) => item.user_id === member.user_id);
            const permissions = new Set<string>(state.tables.count_role_permissions.filter((grant: any) => grant.role_id === member.role_id).map((grant: any) => grant.permission_code));
            const memberIds = state.tables.count_members.filter((item: any) => item.user_id === member.user_id).map((item: any) => item.id);
            const busyCounter = (state.tables.count_assignments || []).some((assignment: any) => memberIds.includes(assignment.member_id)
              && ["assigned","active"].includes(assignment.status)
              && openStatuses.includes(state.tables.count_sessions.find((session: any) => session.id === assignment.session_id)?.status));
            const busySupervisor = state.tables.count_sessions.some((session: any) => openStatuses.includes(session.status)
              && memberIds.includes(session.supervisor_member_id));
            const busyRecount = (state.tables.count_recount_tasks || []).some((task: any) => memberIds.includes(task.assigned_member_id)
              && ["assigned","in_progress","escalated"].includes(task.status)
              && openStatuses.includes(state.tables.count_sessions.find((session: any) => session.id === task.session_id)?.status));
            const eligible = member.status === "active" && (account?.status === "active" || !account)
              && ((role?.role_key === "supervisor" && ["app.supervisor.access","team.manage","operation.read"].every((code: string) => permissions.has(code)))
                || (role?.role_key === "counter" && ["app.counter.access","count.entry.create"].every((code: string) => permissions.has(code))));
            permissions.delete("count.operation.assignable");
            if (eligible && !busyCounter && !busySupervisor && !busyRecount) permissions.add("count.operation.assignable");
            return { ...member, role_key: role?.role_key || member.role, application_permissions: [...permissions] };
          });
          return { data: rows, error: null };
        }
        const ensureMockMember = (userId: string, projectId: string) => {
          let member = state.tables.count_members.find((row: any) => row.user_id === userId && row.project_id === projectId);
          if (member) { member.status = "active"; return member; }
          const account = state.tables.count_user_accounts.find((row: any) => row.user_id === userId);
          const role = state.tables.count_roles.find((row: any) => row.id === account?.default_role_id);
          member = { id: "MOCK_MEMBER_" + userId, user_id: userId, project_id: projectId,
            display_name: account?.display_name || account?.email || userId, username: account?.email || userId,
            role: role?.role_key || "counter", role_id: role?.id || account?.default_role_id, status: "active" };
          state.tables.count_members.push(member);
          return member;
        };
        const addMockAssignment = (sessionId: string, memberId: string, locationId: string | null = null) => {
          const session = state.tables.count_sessions.find((row: any) => row.id === sessionId);
          if (!session) return null;
          let assignment = state.tables.count_assignments.find((row: any) => row.session_id === sessionId
            && row.member_id === memberId && (row.location_id || null) === locationId);
          if (assignment) {
            if (["paused","removed"].includes(assignment.status)) assignment.status = "assigned";
            return assignment;
          }
          assignment = { id: "MOCK_ASSIGNMENT_" + (state.tables.count_assignments.length + 1),
            project_id: session.project_id, session_id: sessionId, member_id: memberId,
            location_id: locationId, status: "assigned", assigned_at: new Date().toISOString() };
          state.tables.count_assignments.push(assignment);
          return assignment;
        };
        const removeMockAssignments = (sessionId: string, memberId: string, locationId?: string | null) => {
          const rows = state.tables.count_assignments.filter((row: any) => row.session_id === sessionId
            && row.member_id === memberId && ["assigned","active"].includes(row.status)
            && (locationId === undefined || (row.location_id || null) === locationId));
          if (!rows.length) return rows;
          state.tables.count_teams ||= [];
          state.tables.count_session_teams ||= [];
          state.tables.count_session_team_members ||= [];
          const session = state.tables.count_sessions.find((row: any) => row.id === sessionId);
          if (!session) return rows;
          for (const assignment of rows) {
            assignment.status = "paused";
            const linkedSnapshots = state.tables.count_session_team_members.filter((snapshot: any) =>
              snapshot.assignment_id === assignment.id
              && ["assigned","active","paused"].includes(snapshot.status)
              && state.tables.count_session_teams.some((link: any) =>
                link.id === snapshot.session_team_id && link.project_id === session.project_id
                && link.session_id === sessionId && link.status === "active"
              )
            );
            for (const snapshot of linkedSnapshots) {
              snapshot.status = "removed";
              snapshot.removed_at = new Date().toISOString();
            }
            const existingRemoval = state.tables.count_session_team_members.some((snapshot: any) =>
              snapshot.member_id === memberId && snapshot.status === "removed"
              && state.tables.count_session_teams.some((link: any) =>
                link.id === snapshot.session_team_id && link.project_id === session.project_id
                && link.session_id === sessionId && link.status === "active"
              )
            );
            if (!linkedSnapshots.length && !existingRemoval) {
              let historyTeam = state.tables.count_teams.find((row: any) =>
                row.project_id === session.project_id
                && String(row.description || "").startsWith("[countflow:auto-assignment-history]")
              );
              if (!historyTeam) {
                historyTeam = {
                  id: "MOCK_AUTO_HISTORY_TEAM_" + session.project_id,
                  project_id: session.project_id,
                  code: "MOCK-HISTORY-" + session.project_id,
                  name: "سجل إسنادات العمليات (آلي)",
                  description: "[countflow:auto-assignment-history] — archived history container; not an assignable team.",
                  status: "archived",
                };
                state.tables.count_teams.push(historyTeam);
              }
              let historyLink = state.tables.count_session_teams.find((link: any) =>
                link.project_id === session.project_id && link.session_id === sessionId
                && link.team_id === historyTeam.id
              );
              if (!historyLink) {
                historyLink = {
                  id: "MOCK_AUTO_HISTORY_LINK_" + sessionId,
                  project_id: session.project_id,
                  session_id: sessionId,
                  team_id: historyTeam.id,
                  status: "active",
                };
                state.tables.count_session_teams.push(historyLink);
              }
              state.tables.count_session_team_members.push({
                id: "MOCK_REMOVED_SNAPSHOT_" + assignment.id,
                project_id: session.project_id,
                session_team_id: historyLink.id,
                member_id: memberId,
                assignment_id: assignment.id,
                assignment_origin: "preexisting",
                status: "removed",
                removed_at: new Date().toISOString(),
              });
            }
          }
          return rows;
        };
        if (name === "count_ensure_membership_and_set_supervisor") {
          const session = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
          if (!session) return { data: null, error: { message: "SESSION_NOT_FOUND" } };
          const member = ensureMockMember(args.p_user_id, session.project_id);
          session.supervisor_member_id = member.id;
          return { data: { session_id: session.id, supervisor_member_id: member.id, user_id: args.p_user_id, member_id: member.id }, error: null };
        }
        if (name === "count_set_session_supervisor") {
          const session = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
          if (!session) return { data: null, error: { message: "SESSION_NOT_FOUND" } };
          session.supervisor_member_id = args.p_supervisor_member_id || null;
          return { data: { session_id: session.id, supervisor_member_id: session.supervisor_member_id }, error: null };
        }
        if (name === "count_ensure_membership_and_assign_member") {
          const session = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
          if (!session) return { data: null, error: { message: "SESSION_NOT_FOUND" } };
          const member = ensureMockMember(args.p_user_id, session.project_id);
          const assignment = addMockAssignment(session.id, member.id);
          // QA_F2 exercises one counter owning two location slices; mirror the old
          // fixture shape through the current G12 atomic assignment entry point.
          if (member.id === "QA_F2_COUNTER_EXTRA_001") {
            addMockAssignment(session.id, member.id, "QA_F2_BRANCH_ALT");
          }
          return { data: { assignment_id: assignment?.id, status: assignment?.status || "assigned", user_id: args.p_user_id, member_id: member.id }, error: null };
        }
        if (name === "count_assign_member_to_session") {
          const session = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
          const member = state.tables.count_members.find((row: any) => row.id === args.p_member_id);
          if (!session || !member) return { data: null, error: { message: "SESSION_OR_MEMBER_NOT_FOUND" } };
          const assignment = addMockAssignment(session.id, member.id);
          return { data: { assignment_id: assignment?.id, status: assignment?.status || "assigned", member_id: member.id }, error: null };
        }
        if (name === "count_ensure_membership_and_replace_counter") {
          const session = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
          const outgoing = state.tables.count_members.find((row: any) => row.id === args.p_outgoing_member_id);
          if (!session || !outgoing) return { data: null, error: { message: "SESSION_OR_OUTGOING_MEMBER_NOT_FOUND" } };
          const incoming = ensureMockMember(args.p_user_id, session.project_id);
          const outgoingAssignments = removeMockAssignments(session.id, outgoing.id);
          // Mirror the production removal-event contract: a paused assignment alone is
          // not enough; the archived history link must carry a removed snapshot.
          if (outgoingAssignments.length) {
            state.tables.count_teams ||= [];
            let historyTeam = state.tables.count_teams.find((row: any) =>
              row.project_id === session.project_id && String(row.description || "").startsWith("[countflow:auto-assignment-history]")
            );
            if (!historyTeam) {
              historyTeam = {
                id: "MOCK_AUTO_HISTORY_TEAM_" + session.project_id,
                project_id: session.project_id,
                code: "MOCK-HISTORY-" + session.project_id,
                name: "سجل إسنادات العمليات (آلي)",
                description: "[countflow:auto-assignment-history]",
                status: "archived",
              };
              state.tables.count_teams.push(historyTeam);
            }
            let historyLink = state.tables.count_session_teams.find((row: any) =>
              row.project_id === session.project_id && row.session_id === session.id && row.team_id === historyTeam.id
            );
            if (!historyLink) {
              historyLink = {
                id: "MOCK_AUTO_HISTORY_LINK_" + session.id,
                project_id: session.project_id,
                session_id: session.id,
                team_id: historyTeam.id,
                status: "active",
              };
              state.tables.count_session_teams.push(historyLink);
            }
            for (const assignment of outgoingAssignments) {
              let removalSnapshot = state.tables.count_session_team_members.find((row: any) =>
                row.assignment_id === assignment.id
              );
              if (!removalSnapshot) {
                removalSnapshot = {
                  id: "MOCK_REMOVED_SNAPSHOT_" + assignment.id,
                  project_id: session.project_id,
                  session_team_id: historyLink.id,
                  member_id: outgoing.id,
                  assignment_id: assignment.id,
                  assignment_origin: "preexisting",
                  status: "removed",
                  removed_at: new Date().toISOString(),
                };
                state.tables.count_session_team_members.push(removalSnapshot);
              } else {
                removalSnapshot.session_team_id = historyLink.id;
                removalSnapshot.status = "removed";
                removalSnapshot.removed_at = new Date().toISOString();
              }
            }
          }
          // A direct assignment has no active team snapshot to transfer. Production creates
          // only the outgoing removal event in the archived history container; the incoming
          // assignment remains active without being attached to that history-only team.
          const replacements = outgoingAssignments.map((assignment: any) =>
            addMockAssignment(session.id, incoming.id, assignment.location_id || null)
          );
          return { data: { ok: true, user_id: args.p_user_id, member_id: incoming.id, replacement_count: replacements.length }, error: null };
        }
        if (name === "count_remove_member_from_session") {
          const rows = removeMockAssignments(args.p_session_id, args.p_member_id);
          return { data: { session_id: args.p_session_id, member_id: args.p_member_id, removed: true, removed_assignment_count: rows.length }, error: null };
        }
        if (name === "count_rotate_session_member") {
          const rows = removeMockAssignments(args.p_session_id, args.p_member_id, args.p_location_id || null);
          if (args.p_action === "replace" && args.p_replacement_member_id) {
            const session = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
            const assignment = addMockAssignment(args.p_session_id, args.p_replacement_member_id, args.p_location_id || null);
            return { data: { assignment_id: assignment?.id, status: "assigned", member_id: args.p_replacement_member_id }, error: null };
          }
          return { data: { session_id: args.p_session_id, member_id: args.p_member_id, removed: rows.length > 0, assignment_status: "paused" }, error: null };
        }
        if (name === "count_remove_session_supervisor") {
          const session = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
          if (!session) return { data: null, error: { message: "SESSION_NOT_FOUND" } };
          session.supervisor_member_id = null;
          return { data: { session_id: session.id, removed: true }, error: null };
        }
        if (name === "count_has_client_permission") return { data: true, error: null };
        if (name === "count_upsert_items_chunk") {
          let catalogInserted = 0, catalogMatched = 0, clientInserted = 0, clientUpdated = 0, duplicates = 0, rejected = 0;
          for (const row of args.p_rows || []) {
            const sku = String(row.canonical_sku || row.sku || "").trim().toLowerCase();
            const barcode = String(row.barcode || "").trim().toLowerCase();
            let product =
              (sku ? state.catalogBySku.get(sku) : undefined) ||
              (barcode ? state.catalogByBarcode.get(barcode) : undefined);
            if (product) catalogMatched++;
            else {
              product = {
                id: "mock-catalog-" + (state.tables.count_catalog_products.length + 1),
                canonical_sku: row.canonical_sku || row.sku || null,
                barcode: row.barcode || null,
                name: row.name,
                category: row.category || null,
                base_unit: row.base_unit,
                units: row.units || [],
                is_active: true,
                image_storage_path: null,
              };
              state.tables.count_catalog_products.push(product);
              if (product.canonical_sku) state.catalogBySku.set(String(product.canonical_sku).toLowerCase(), product);
              if (product.barcode) state.catalogByBarcode.set(String(product.barcode).toLowerCase(), product);
              catalogInserted++;
            }
            if (args.p_client_id) {
              const mappingKey = args.p_client_id + "|" + product.id;
              if (state.clientMappingKeys.has(mappingKey)) clientUpdated++;
              else {
                state.clientMappingKeys.add(mappingKey);
                state.tables.count_client_products.push({
                  id: "mock-client-map-" + (state.tables.count_client_products.length + 1),
                  client_id: args.p_client_id,
                  catalog_product_id: product.id,
                  client_sku: row.client_sku || null,
                  client_barcode: row.client_barcode || null,
                  name_override: row.client_name_override || null,
                  is_active: true,
                });
                clientInserted++;
              }
            }
          }
          state.catalogInserted += catalogInserted;
          state.catalogMatched += catalogMatched;
          state.clientInserted += clientInserted;
          state.clientUpdated += clientUpdated;
          state.duplicates += duplicates;
          state.rejected += rejected;
          return { data: {
            processed: args.p_rows.length, catalog_inserted: catalogInserted, catalog_matched: catalogMatched,
            client_inserted: clientInserted, client_updated: clientUpdated, duplicates, rejected, errors: [],
          }, error: null };
        }
        return { data: [], error: null };
      },
      channel: (topic: string) => {
        state.realtimeTopics.push(topic);
        return { on() { return this; }, subscribe() { return this; } };
      },
      removeChannel: async () => ({}),
      functions: { invoke: async () => ({ data: {}, error: null }) },
      storage: {
        from: () => ({
          createSignedUrl: async () => ({ data: { signedUrl: "https://example.invalid/signed" }, error: null }),
          createSignedUrls: async () => ({ data: [], error: null }),
          upload: async () => ({ data: {}, error: null }),
          remove: async () => ({ data: [], error: null }),
        }),
      },
    };
    (window as any).__countflowImportMock = state;
    (window as any).__countflowMockDb = mockDb;

    if (configureOwnerWorkflow) {
        // Init-script-local alias used by the role-scoped RPC and Realtime mock overrides.
        const db = mockDb;
        const client = state.tables.count_clients[0];
        const project = {
          id: "00000000-0000-4000-8000-000000000131",
          client_id: client.id, name: "Supervisor Workflow", code: "SUP-01",
          status: "active", created_at: "2026-12-03T00:00:00.000Z", updated_at: "2026-12-03T00:00:00.000Z",
        };
        const session = {
          id: "00000000-0000-4000-8000-000000000141", project_id: project.id,
          name: "Supervisor Session", status: "paused", operation_type: "full_inventory",
          operation_code: "SUP-SESSION", branch_location_id: null, site_location_id: null,
          planned_start_at: "2026-12-03T10:00:00.000Z", planned_end_at: null,
          schedule_timezone: "Africa/Cairo", priority: 3, counting_mode: "mixed",
          created_at: "2026-12-03T09:00:00.000Z", started_at: "2026-12-03T10:00:00.000Z",
          closed_at: null, sync_barrier_version: 2,
        };
        state.tables.count_projects.push(project);
        state.tables.count_sessions = [session];
        state.tables.count_members = [{
          id: "00000000-0000-4000-8000-000000000192",
          user_id: "00000000-0000-4000-8000-000000000193",
          project_id: project.id, display_name: "علي العداد", username: "ali.counter",
          role: "counter", role_id: "mock-counter-role", status: "active",
        }];
        if (configureOperationsF2Scenario) {
          project.name = "QA_F2_Workspace";
          project.code = "F2-QA-WORKSPACE";
          session.name = "QA_F2_Operation";
          session.operation_code = "QA_F2_OP";
          session.status = "active";
          session.branch_location_id = "QA_F2_BRANCH_ID";
          session.planned_start_at = "2026-12-03T10:00:00.000Z";
          session.started_at = "2026-12-03T10:00:00.000Z";
          const role = {
            id: "QA_F2_COUNTER_ROLE", client_id: null, role_key: "counter",
            name: "QA_F2_Counter_Role", description: "", scope: "project",
            is_system: true, is_active: true,
          };
          const supervisorRole = {
            id: "QA_F2_SUPERVISOR_ROLE", client_id: null, role_key: "supervisor",
            name: "QA_F2_Supervisor_Role", description: "", scope: "project",
            is_system: true, is_active: true,
          };
          const auditorRole = {
            id: "QA_F2_AUDITOR_ROLE", client_id: null, role_key: "auditor",
            name: "QA_F2_Auditor_Role", description: "", scope: "project",
            is_system: true, is_active: true,
          };
          const branch = {
            id: "QA_F2_BRANCH_ID", project_id: project.id, parent_id: null,
            code: "QA_F2_BRANCH", name: "QA_F2_Branch", location_type: "branch", sort_order: 1,
          };
          const f2Store={id:"QA_F2_STORE_ID",project_id:project.id,parent_id:branch.id,
            code:"QA_F2_STORE",name:"QA_F2 Assigned Store",location_type:"store",sort_order:1};
          const f2Shelf={id:"QA_F2_SHELF_ID",project_id:project.id,parent_id:f2Store.id,
            code:"QA_F2_SHELF",name:"رف QA_F2",location_type:"shelf",sort_order:1};
          const member = state.tables.count_members[0];
          member.display_name = "QA_F2_Counter";
          member.username = "qa_f2_counter";
          member.role = "counter";
          member.role_id = role.id;
          state.tables.count_members.push(
            { id: "QA_F2_COUNTER_B", user_id: "QA_F2_USER_B", project_id: project.id, display_name: "QA_F2_Counter_B", username: "qa_f2_counter_b", role: "counter", role_id: role.id, status: "active" },
            { id: "QA_F2_COUNTER_C", user_id: "QA_F2_USER_C", project_id: project.id, display_name: "QA_F2_Counter_C", username: "qa_f2_counter_c", role: "counter", role_id: role.id, status: "active" },
            { id: "QA_F2_SUPERVISOR", user_id: "QA_F2_USER_SUPERVISOR", project_id: project.id, display_name: "مشرف جرد QA_F2", username: "qa_f2_supervisor", role: "supervisor", role_id: supervisorRole.id, status: "active" },
            { id: "QA_F2_AUDITOR", user_id: "QA_F2_USER_AUDITOR", project_id: project.id, display_name: "QA_F2_Auditor", username: "qa_f2_auditor", role: "auditor", role_id: auditorRole.id, status: "active" },
            { id: "QA_F2_COUNTER_STOPPED", user_id: "QA_F2_USER_STOPPED", project_id: project.id, display_name: "QA_F2_Counter_STOPPED", username: "qa_f2_counter_stopped", role: "counter", role_id: role.id, status: "active" },
            { id: "QA_F2_COUNTER_RECOUNT_BUSY", user_id: "QA_F2_USER_RECOUNT_BUSY", project_id: project.id, display_name: "QA_F2_Counter_Recount_Busy", username: "qa_f2_counter_recount_busy", role: "counter", role_id: role.id, status: "active" },
          );
          state.tables.count_user_accounts.push({user_id:"QA_F2_USER_STOPPED",email:"qa_f2_stopped@example.invalid",display_name:"QA_F2_Counter_STOPPED",default_role_id:role.id,status:"paused",project_assignments:[]});
          for(let index=0;index<501;index++){
            const serial=String(index+1).padStart(3,"0"),isLast=index===500;
            state.tables.count_members.push({
              id:isLast?"QA_F2_COUNTER_LAST":"QA_F2_COUNTER_EXTRA_"+serial,
              user_id:isLast?"QA_F2_USER_LAST":"QA_F2_USER_EXTRA_"+serial,
              project_id:project.id,
              display_name:isLast?"QA_F2_Counter_LAST":"QA_F2_Counter_Extra_"+serial,
              username:isLast?"qa_f2_counter_last":"qa_f2_counter_extra_"+serial,
              role:"counter",role_id:role.id,status:"active",
            });
          }
          const team = {
            id: "QA_F2_TEAM_ID", project_id: project.id,
            code: "QA_F2_TEAM", name: "QA_F2_Team", status: "active",
            created_at: "2026-12-03T08:00:00.000Z",
          };
          const teamMember = {
            id: "QA_F2_TEAM_MEMBER", project_id: project.id, team_id: team.id,
            member_id: member.id, team_role: "member", status: "active",
            created_at: "2026-12-03T08:10:00.000Z",
          };
          const sessionTeam = {
            id: "QA_F2_SESSION_TEAM", project_id: project.id,
            session_id: session.id, team_id: team.id, status: "active",
            created_at: "2026-12-03T08:15:00.000Z", removed_at: null,
          };
          const assignment = {
            id: "QA_F2_ASSIGNMENT", project_id: project.id, session_id: session.id,
            member_id: member.id, location_id: branch.id, status: "active",
            assigned_at: "2026-12-03T08:20:00.000Z",
          };
          state.tables.count_roles = [role,supervisorRole,auditorRole];
          state.tables.count_permissions = [{
            code: "count.entry.create", name: "تسجيل العد",
            permission_group: "counting", scope: "project", description: "", is_sensitive: false,
          }];
          state.tables.count_role_permissions = [
            { role_id: role.id, permission_code: "app.counter.access" },
            { role_id: role.id, permission_code: "count.entry.create" },
            { role_id: supervisorRole.id, permission_code: "app.supervisor.access" },
            { role_id: supervisorRole.id, permission_code: "team.manage" },
            { role_id: supervisorRole.id, permission_code: "operation.read" },
            { role_id: supervisorRole.id, permission_code: "count.entry.create" },
            { role_id: auditorRole.id, permission_code: "app.counter.access" },
            { role_id: auditorRole.id, permission_code: "count.entry.create" },
          ];
          for (const memberRow of state.tables.count_members) {
            if (state.tables.count_user_accounts.some((account: any) => account.user_id === memberRow.user_id)) continue;
            const grants = state.tables.count_role_permissions.filter((grant: any) => grant.role_id === memberRow.role_id).map((grant: any) => grant.permission_code);
            state.tables.count_user_accounts.push({
              user_id: memberRow.user_id, email: memberRow.username + "@example.invalid",
              display_name: memberRow.display_name, default_role_id: memberRow.role_id,
              status: memberRow.status === "active" ? "active" : "paused", application_permissions: grants,
              project_assignments: [{ project_id: memberRow.project_id, membership_status: memberRow.status,
                membership_role_id: memberRow.role_id, membership_role_key: memberRow.role,
                membership_role_name: memberRow.role, application_permissions: grants, default_role_permissions: grants }],
            });
          }
          state.tables.count_locations = [branch,f2Store,f2Shelf];
          state.tables.count_teams = [team];
          state.tables.count_team_members = [teamMember];
          state.tables.count_session_teams = [sessionTeam];
          state.tables.count_session_team_members = [{
            id: "QA_F2_TEAM_SNAPSHOT", project_id: project.id,
            session_team_id: sessionTeam.id, member_id: member.id,
            assignment_id: assignment.id, assignment_origin: "team_created", status: "active",
          }];
          state.tables.count_assignments = [assignment];
          state.tables.count_team_overview = [{
            team_id: team.id, project_id: project.id, team_code: team.code, team_name: team.name,
            status: "active", active_members: 1, active_operations: 1, completed_operations: 0,
            entry_events: 0, active_counters: 1, counted_products: 2, last_counted_at: null,
          }];
          state.tables.count_operation_overview = [{
            client_id: client.id, project_id: project.id, project_name: project.name,
            project_code: project.code, session_id: session.id, operation_name: session.name,
            operation_status: "active", active_products: 4, counted_products: 2,
            operation_created_at: "2026-12-03T09:00:00.000Z",
          }];
        }
        state.tables.count_reconciliation_runs = [{
          id: "00000000-0000-4000-8000-000000000151",
          project_id: project.id, session_id: session.id, run_number: 1, status: "computed",
          expected_rows: 10, counted_rows: 10, matched_rows: 8, variance_rows: 1, uncounted_rows: 0,
          total_expected: 100, total_counted: 101,
          created_at: "2026-12-03T11:00:00.000Z", computed_at: "2026-12-03T11:05:00.000Z",
          approved_at: null, entry_count_snapshot: 10,
        }];
        state.tables.count_recount_tasks = [{
          id: "00000000-0000-4000-8000-000000000161",
          project_id: project.id, session_id: session.id, product_id: null, location_id: null,
          assigned_member_id: null, status: "pending", reason: "QA variance", first_count_quantity: 10,
          second_count_quantity: null, variance_percent: 5, created_at: "2026-12-03T11:06:00.000Z",
        }, {
          id: "00000000-0000-4000-8000-000000000162",
          project_id: project.id, session_id: session.id, product_id: null, location_id: null,
          assigned_member_id: "00000000-0000-4000-8000-000000000192", status: "completed",
          reason: "QA completed recount", first_count_quantity: 10, second_count_quantity: 11,
          variance_percent: 10, created_at: "2026-12-03T11:07:00.000Z",
        }, {
          id: "QA_F2_ACTIVE_RECOUNT_BUSY", project_id: project.id, session_id: session.id, product_id: null, location_id: null,
          assigned_member_id: "QA_F2_COUNTER_RECOUNT_BUSY", status: "assigned",
          reason: "QA active recount assignment", first_count_quantity: 10, second_count_quantity: null,
          variance_percent: 12, created_at: "2026-12-03T11:08:00.000Z",
        }];
        state.tables.count_alerts = [{
          id: "00000000-0000-4000-8000-000000000171", project_id: project.id, session_id: session.id,
          alert_type: "qa", severity: "critical", status: "open", title: "QA open alert",
          details: {}, created_at: "2026-12-03T11:08:00.000Z",
        }];
        state.tables.count_presence = [{
          session_id: session.id, member_id: "00000000-0000-4000-8000-000000000192", device_id: "QA-SUP-DEVICE",
          presence_state: "online", last_seen_at: "2026-12-03T11:09:00.000Z",
          pending_queue_count: 3, pending_queue_digest: "qa-digest", queue_reported_at: "2026-12-03T11:09:00.000Z",
          acknowledged_lifecycle_version: 1, queue_resolution: null, queue_resolution_reason: null, queue_resolved_at: null,
        }];
        state.tables.count_devices = [{
          project_id: project.id, member_id: "00000000-0000-4000-8000-000000000192",
          device_id: "QA-SUP-DEVICE", device_label: "QA supervisor device", platform: "android",
          app_version: "qa", status: "active", last_seen_at: "2026-12-03T11:09:00.000Z", revoked_at: null,
        }];
        (window as any).__ownerWorkflowMatrixCalls = 0;
        const originalRpc = db.rpc.bind(db);
        db.rpc = async (name: string, args: any) => {
          if (name === "count_my_project_admin_memberships") return { data: [{
            project_id: project.id, client_id: client.id, project_name: project.name, project_code: project.code,
            operation_read: false, operation_manage: false, team_read: false, team_manage: false,
            location_read: true, location_manage: true, control_read: false,
          }], error: null };
          if (name === "count_my_project_workflow_permissions") {
            (window as any).__ownerWorkflowMatrixCalls++;
            return { data: [{
              project_id: project.id,
              operation_read: true, operation_manage: true, team_read: true, team_manage: true,
              location_read: false, location_manage: false, control_read: false,
              reconciliation_read: false, reconciliation_approve: false, alerts_manage: false, device_manage: false,
            }], error: null };
          }
          if (name === "count_my_project_app_memberships") return { data: [], error: null };
          if (name === "count_project_member_directory_v2") {
            if(!configureOperationsF2Scenario)return {data:state.tables.count_members.map((member:any)=>{
              const roleRow=state.tables.count_roles.find((row:any)=>row.id===member.role_id);
              const grants=state.tables.count_role_permissions.filter((row:any)=>row.role_id===member.role_id).map((row:any)=>row.permission_code);
              const memberIds=state.tables.count_members.filter((row:any)=>row.user_id===member.user_id).map((row:any)=>row.id);
              const openStatuses=["planned","active","paused","review"];
              const busyCounter=state.tables.count_assignments.some((assignment:any)=>memberIds.includes(assignment.member_id)&&["assigned","active"].includes(assignment.status)&&openStatuses.includes(state.tables.count_sessions.find((session:any)=>session.id===assignment.session_id)?.status));
              const busySupervisor=state.tables.count_sessions.some((session:any)=>openStatuses.includes(session.status)&&memberIds.includes(session.supervisor_member_id));
              const busyRecount=(state.tables.count_recount_tasks||[]).some((task:any)=>memberIds.includes(task.assigned_member_id)&&["assigned","in_progress","escalated"].includes(task.status)&&openStatuses.includes(state.tables.count_sessions.find((session:any)=>session.id===task.session_id)?.status));
              const account=state.tables.count_user_accounts.find((row:any)=>row.user_id===member.user_id),accountActive=!account||account.status==="active";
              const applicationPermissions=[...grants];
              if(member.status==="active"&&accountActive&&!busyCounter&&!busySupervisor&&!busyRecount)applicationPermissions.push("count.operation.assignable");
              return {...member,email:(member.username||"qa.user")+"@example.invalid",role_name:roleRow?.name||member.role,application_permissions:applicationPermissions};
            }),error:null};
            return {data:state.tables.count_members.map((member:any)=>{
              const roleRow=state.tables.count_roles.find((row:any)=>row.id===member.role_id);
              const grants=state.tables.count_role_permissions.filter((row:any)=>row.role_id===member.role_id).map((row:any)=>row.permission_code);
              const memberIds=state.tables.count_members.filter((row:any)=>row.user_id===member.user_id).map((row:any)=>row.id);
              const openStatuses=["planned","active","paused","review"];
              const busyByCounter=state.tables.count_assignments.some((assignment:any)=>memberIds.includes(assignment.member_id)&&["assigned","active"].includes(assignment.status)&&openStatuses.includes(state.tables.count_sessions.find((session:any)=>session.id===assignment.session_id)?.status));
              const busyBySupervisor=state.tables.count_sessions.some((session:any)=>openStatuses.includes(session.status)&&memberIds.includes(session.supervisor_member_id));
              const busyByRecount=(state.tables.count_recount_tasks||[]).some((task:any)=>memberIds.includes(task.assigned_member_id)&&["assigned","in_progress","escalated"].includes(task.status)&&openStatuses.includes(state.tables.count_sessions.find((session:any)=>session.id===task.session_id)?.status));
              const account=state.tables.count_user_accounts.find((row:any)=>row.user_id===member.user_id),accountActive=!account||account.status==="active";
              const applicationPermissions=[...grants];
              if(member.status==="active"&&accountActive&&!busyByCounter&&!busyBySupervisor&&!busyByRecount)applicationPermissions.push("count.operation.assignable");
              return {...member,email:(member.username||"qa.user")+"@example.invalid",role_name:roleRow?.name||member.role,application_permissions:applicationPermissions};
            }),error:null};
          }
          if(name==="count_set_session_supervisor"&&configureOperationsF2Scenario){
            const target=state.tables.count_sessions.find((session:any)=>session.id===args.p_session_id);
            if(!target)return {data:null,error:{message:"SESSION_NOT_FOUND"}};
            target.supervisor_member_id=args.p_supervisor_member_id||null;
            state.rpcCalls.push({name,args});
            return {data:{supervisor_member_id:target.supervisor_member_id},error:null};
          }
          if (name === "count_can_manage_team" || name === "count_can_manage_operation") return { data: true, error: null };
          return originalRpc(name, args);
        };

        if (configureSupervisorWorkspace) {
          const counterRole={id:"mock-counter-role",client_id:null,role_key:"counter",name:"مسؤول الجرد",description:"",scope:"project",is_system:true,is_active:true};
          const supervisorRole={id:"mock-supervisor-role",client_id:null,role_key:"supervisor",name:"مشرف الجرد",description:"",scope:"project",is_system:true,is_active:true};
          if(!state.tables.count_roles.some((role:any)=>role.id===counterRole.id))state.tables.count_roles.push(counterRole);
          if(!state.tables.count_roles.some((role:any)=>role.id===supervisorRole.id))state.tables.count_roles.push(supervisorRole);
          const grants=[
            {role_id:counterRole.id,permission_code:"count.entry.create"},
            {role_id:counterRole.id,permission_code:"app.counter.access"},
            {role_id:supervisorRole.id,permission_code:"app.supervisor.access"},
            {role_id:supervisorRole.id,permission_code:"team.manage"},
            {role_id:supervisorRole.id,permission_code:"operation.read"},
          ];
          for(const grant of grants)if(!state.tables.count_role_permissions.some((row:any)=>row.role_id===grant.role_id&&row.permission_code===grant.permission_code))state.tables.count_role_permissions.push(grant);
          const primary = state.tables.count_members[0];
          const supervisorMembership = {
            id: "00000000-0000-4000-8000-000000000198",
            user_id: "00000000-0000-4000-8000-000000000001",
            project_id: project.id, display_name: "مشرف QA", username: "qa.supervisor",
            role: "supervisor", role_id: "mock-supervisor-role", status: "active",
          };
          state.tables.count_members.push(supervisorMembership);
          state.tables.count_user_accounts.push({
            user_id: "00000000-0000-4000-8000-000000000001", email: "owner@rawaea.com",
            display_name: "مشرف QA", default_role_id: "mock-supervisor-role", status: "active",
            project_assignments: [{ project_id: project.id, project_name: project.name, project_code: project.code,
              membership_status: "active", membership_role_id: "mock-supervisor-role", membership_role_key: "supervisor",
              application_permissions: ["app.supervisor.access","team.manage","operation.read"], operation_count: 1 }],
            application_permissions: ["app.supervisor.access","team.manage","operation.read"],
          });
          session.supervisor_member_id = supervisorMembership.id;
          const replacement = {
            id: "00000000-0000-4000-8000-000000000194",
            user_id: "00000000-0000-4000-8000-000000000195",
            project_id: project.id, display_name: "سارة البديلة", username: "sara.counter",
            role: "counter", role_id: "mock-counter-role", status: "active",
          };
          state.tables.count_user_accounts.push({
            user_id: replacement.user_id, email: "sara.counter@example.invalid", display_name: replacement.display_name,
            default_role_id: "mock-counter-role", status: "active",
            project_assignments: [],
            application_permissions: ["app.counter.access","count.entry.create"],
          });
          const location = {
            id: "00000000-0000-4000-8000-000000000181", project_id: project.id,
            code: "QA-BR-01", name: "فرع QA", location_type: "branch", parent_id: null, sort_order: 1,
          };
          const site = {
            id: "00000000-0000-4000-8000-000000000185", project_id: project.id,
            code: "QA-SITE-01", name: "ماركت QA", location_type: "store", parent_id: location.id, sort_order: 1,
          };
          const shelf = {
            id: "00000000-0000-4000-8000-000000000186", project_id: project.id,
            code: "QA-SHELF-01", name: "رف A1", location_type: "shelf", parent_id: site.id, sort_order: 1,
          };
          const outsideBranch = {
            id: "00000000-0000-4000-8000-000000000187", project_id: project.id,
            code: "QA-BR-02", name: "فرع خارج النطاق", location_type: "branch", parent_id: null, sort_order: 2,
          };
          const outsideShelf = {
            id: "00000000-0000-4000-8000-000000000188", project_id: project.id,
            code: "QA-SHELF-OUT", name: "رف خارج النطاق", location_type: "shelf", parent_id: outsideBranch.id, sort_order: 1,
          };
          state.tables.count_members.push(replacement);
          state.tables.count_locations = [location, site, shelf, outsideBranch, outsideShelf];
          if (configureSupervisorVarianceScenario) {
            state.tables.count_locations.push({
              id: "QA_VARIANCE_SHELF_2", project_id: project.id, code: "QA-SHELF-02",
              name: "رف A2", location_type: "shelf", parent_id: site.id, sort_order: 2,
            });
          }
          session.site_location_id = site.id;
          if (configureSupervisorScopeScenario) {
            const secondBranch = {
              id: "QA_SCOPE_BRANCH_2", project_id: project.id, code: "QA-BR-03",
              name: "فرع العملية الثانية", location_type: "branch", parent_id: null, sort_order: 3,
            };
            const secondSite = {
              id: "QA_SCOPE_SITE_2", project_id: project.id, code: "QA-SITE-02",
              name: "مخزن العملية الثانية", location_type: "warehouse", parent_id: secondBranch.id, sort_order: 1,
            };
            const secondShelf = {
              id: "QA_SCOPE_SHELF_2", project_id: project.id, code: "QA-SHELF-02",
              name: "رف C2", location_type: "shelf", parent_id: secondSite.id, sort_order: 1,
            };
            state.tables.count_locations.push(secondBranch, secondSite, secondShelf);
            state.tables.count_sessions.push({
              ...session, id: "QA_SCOPE_SESSION_2", name: "QA Second Scoped Session",
              operation_code: "QA-SCOPE-02", status: "planned",
              branch_location_id: secondBranch.id, site_location_id: secondSite.id,
              planned_start_at: new Date().toISOString(), started_at: null, closed_at: null,
              created_at: new Date().toISOString(),
            }, {
              ...session, id: "QA_SCOPE_SESSION_LEGACY", name: "QA Legacy Unscoped Session",
              operation_code: "QA-SCOPE-LEGACY", status: "planned",
              branch_location_id: null, site_location_id: null,
              planned_start_at: new Date().toISOString(), started_at: null, closed_at: null,
              created_at: new Date().toISOString(),
            });
            const foreignSupervisor = {
              id: "QA_SCOPE_FOREIGN_SUPERVISOR", user_id: "QA_SCOPE_FOREIGN_USER",
              project_id: project.id, display_name: "مشرف آخر", username: "other.supervisor",
              role: "supervisor", role_id: "mock-supervisor-role", status: "active",
            };
            state.tables.count_members.push(foreignSupervisor);
            state.tables.count_sessions.push({
              ...session, id: "QA_SCOPE_SESSION_FOREIGN", name: "QA Foreign Supervisor Session",
              supervisor_member_id: foreignSupervisor.id, operation_code: "QA-SCOPE-FOREIGN",
              status: "planned", created_at: new Date().toISOString(),
            });
          }
          session.status = "paused";
          session.planned_start_at = new Date(Date.now() - 60 * 60 * 1000).toISOString();
          session.started_at = session.planned_start_at;
          session.schedule_timezone = "Africa/Cairo";
          session.branch_location_id = location.id;
          session.site_location_id = site.id;
          state.tables.count_assignments = [{
            id: "QA_ASSIGNMENT_1", project_id: project.id, session_id: session.id,
            member_id: primary.id, location_id: site.id, status: "active",
            assigned_at: new Date(Date.now() - 30 * 60 * 1000).toISOString(),
          }];
          state.tables.count_entries = [{
            id: "QA_ENTRY_KEEP_1", project_id: project.id, session_id: session.id,
            member_id: primary.id, product_id: "QA_PRODUCT_KEEP_1", location_id: site.id,
            quantity: 5, unit: "pcs", scan_code: "QA_SCAN_1", counted_at: new Date().toISOString(),
          }];
          state.tables.count_products = [];
          state.tables.count_presence = [];
          state.tables.count_devices = [];
          state.tables.count_alerts = [];
          state.tables.count_shelf_images = [];
          state.tables.count_entry_images = [];

          if (configureSupervisorPendingScenario) {
            const capturedAt = "2026-12-10T08:10:00.000Z";
            state.tables.count_pending_intakes = [
              { id:"QA_PENDING_SITE",project_id:project.id,session_id:session.id,member_id:primary.id,device_id:"QA-SUP-DEVICE",scan_kind:"site",scan_code:"QA_UNKNOWN_BRANCH",counted_at:capturedAt,created_at:capturedAt },
              { id:"QA_PENDING_SHELF",project_id:project.id,session_id:session.id,member_id:primary.id,device_id:"QA-SUP-DEVICE",scan_kind:"shelf",scan_code:"QA_UNKNOWN_SHELF",site_intake_id:"QA_PENDING_SITE",counted_at:capturedAt,created_at:capturedAt },
              { id:"QA_PENDING_PRODUCT_A",project_id:project.id,session_id:session.id,member_id:primary.id,device_id:"QA-SUP-DEVICE",scan_kind:"product",scan_code:"QA_UNKNOWN_PRODUCT",quantity:7,unit:"كرتونة",site_intake_id:"QA_PENDING_SITE",shelf_intake_id:"QA_PENDING_SHELF",counted_at:capturedAt,created_at:capturedAt },
              { id:"QA_PENDING_PRODUCT_B",project_id:project.id,session_id:session.id,member_id:primary.id,device_id:"QA-SUP-DEVICE",scan_kind:"product",scan_code:"QA_UNKNOWN_PRODUCT",quantity:2,unit:"كرتونة",site_intake_id:"QA_PENDING_SITE",shelf_intake_id:"QA_PENDING_SHELF",counted_at:"2026-12-10T08:11:00.000Z",created_at:"2026-12-10T08:11:00.000Z" },
              { id:"QA_PENDING_OTHER_SESSION",project_id:project.id,session_id:"QA_OTHER_SESSION",member_id:primary.id,device_id:"QA-SUP-DEVICE",scan_kind:"product",scan_code:"QA_SHOULD_NOT_LEAK",quantity:99,unit:"قطعة",counted_at:capturedAt,created_at:capturedAt },
            ];
            state.tables.count_pending_intake_resolutions = [
              { id:"QA_RESOLVED_SITE",intake_id:"QA_PENDING_SITE",project_id:project.id,session_id:session.id,resolved_location_id:site.id,resolved_by:"qa-auditor",resolved_at:capturedAt },
            ];
          }

          db.realtime = { setAuth: async () => ({}) };
          (window as any).Swal = { fire: async () => ({ isConfirmed: true }) };
          const rotationCalls: any[] = [];
          (window as any).__supervisorRotationCalls = rotationCalls;
          const supervisorBaseRpc = db.rpc.bind(db);
          db.rpc = async (name: string, args: any) => {
            if (name === "count_my_project_app_memberships") return { data: [{
              id: "00000000-0000-4000-8000-000000000198", user_id: "00000000-0000-4000-8000-000000000001",
              project_id: project.id, status: "active", display_name: "مشرف QA",
            }], error: null };
            if (name === "count_project_count_capable_members") return { data: [
              { id: primary.id, display_name: primary.display_name, username: primary.username },
              { id: replacement.id, display_name: replacement.display_name, username: replacement.username },
            ], error: null };
            if (name === "count_session_kpis") return { data: {
              expected_positions: 20, counted_positions: 8, total_products: 15,
              counted_products: 7, counted_locations: 1, count_events: 12,
              events_today: 12, events_last_minute: 2, online_members: 1, active_members: 1, members_with_activity: 1,
            }, error: null };
            if (name === "count_operation_member_kpis") return { data: [
              { member_id: primary.id, display_name: primary.display_name, username: primary.username,
                assignment_status: "paused", count_events: 8, counted_products: 5, counted_locations: 1,
                last_counted_at: new Date().toISOString() },
              { member_id: replacement.id, display_name: replacement.display_name, username: replacement.username,
                assignment_status: "assigned", count_events: 4, counted_products: 2, counted_locations: 1,
                last_counted_at: new Date().toISOString() },
            ], error: null };
            if (name === "count_session_heatmap") return { data: {
              expected_positions_total: 20, counted_positions_total: 8, coverage_percent_total: 40, locations: [],
            }, error: null };
            if (name === "count_ensure_membership_and_replace_counter") {
              rotationCalls.push({ name, args: {
                ...args, p_action: "replace", p_member_id: args.p_outgoing_member_id,
                p_location_id: site.id,
              } });
              // Reuse the shared atomic RPC mock so Supervisor and Admin replacement
              // exercise the same membership/assignment history semantics.
              return supervisorBaseRpc(name, args);
            }
            if (name === "count_rotate_session_member") {
              rotationCalls.push({ name, args });
              let team=state.tables.count_session_teams.find((item:any)=>item.session_id===args.p_session_id&&item.project_id===project.id&&item.status==="active");
              if (args?.p_action === "replace") {
                const outgoing = state.tables.count_assignments.find((row: any) => row.session_id===args.p_session_id&&row.member_id===args.p_member_id&&["assigned","active"].includes(row.status));
                if (outgoing) outgoing.status = "paused";
                if(!team){
                  team={id:"QA_G16A4_HISTORY_LINK_"+args.p_session_id,project_id:project.id,session_id:args.p_session_id,team_id:"QA_G16A4_HISTORY_TEAM",status:"active"};
                  state.tables.count_session_teams.push(team);
                }
                let removedSnapshot=state.tables.count_session_team_members.find((row:any)=>row.session_team_id===team.id&&row.member_id===args.p_member_id);
                if(!removedSnapshot){
                  removedSnapshot={id:"QA_G16A4_ROTATION_REMOVED_"+args.p_member_id,project_id:project.id,session_team_id:team.id,member_id:args.p_member_id,assignment_id:outgoing?.id||null,assignment_origin:"preexisting",status:"assigned",removed_at:null};
                  state.tables.count_session_team_members.push(removedSnapshot);
                }
                if(outgoing)removedSnapshot.assignment_id=outgoing.id;
                removedSnapshot.status="removed";removedSnapshot.removed_at=new Date().toISOString();
                const incoming={id:"QA_ASSIGNMENT_2",project_id:project.id,session_id:session.id,member_id:args.p_replacement_member_id,location_id:args.p_location_id,status:"assigned",assigned_at:new Date().toISOString()};
                state.tables.count_assignments.push(incoming);
                if(team)state.tables.count_session_team_members.push({id:"QA_F2_REPLACEMENT_SNAPSHOT",project_id:project.id,session_team_id:team.id,member_id:args.p_replacement_member_id,assignment_id:incoming.id,assignment_origin:"team_created",status:"assigned",removed_at:null});
              } else {
                const row = state.tables.count_assignments.find((item: any) =>
                  item.session_id === args.p_session_id && item.member_id === args.p_member_id &&
                  (item.location_id || null) === (args.p_location_id || null) && ["assigned","active"].includes(item.status));
                if (row) row.status = "paused";
                if(args?.p_action==="remove"&&team){
                  let snapshot=state.tables.count_session_team_members.find((item:any)=>item.session_team_id===team.id&&item.member_id===args.p_member_id);
                  if(!snapshot){snapshot={id:"QA_F2_REMOVED_SNAPSHOT_"+args.p_member_id,project_id:project.id,session_team_id:team.id,member_id:args.p_member_id,assignment_id:row?.id||null,assignment_origin:"preexisting",status:"assigned",removed_at:null};state.tables.count_session_team_members.push(snapshot);}
                  snapshot.status="removed";snapshot.removed_at=new Date().toISOString();
                }else if(args?.p_action==="pause"){
                  for(const snapshot of state.tables.count_session_team_members.filter((item:any)=>item.session_team_id===team?.id&&item.member_id===args.p_member_id&&["assigned","active"].includes(item.status)))snapshot.status="paused";
                }
              }
              return { data: { action: args?.p_action, count_history_preserved: true }, error: null };
            }
            return supervisorBaseRpc(name, args);
          };
        }
    
    }
  }, { configureOwnerWorkflow, configureSupervisorWorkspace, configureSupervisorScopeScenario, configureSupervisorPendingScenario, configureSupervisorVarianceScenario, configureOperationsF2Scenario });
}

function requireEnv(...values: string[]) {
  if (values.some(value => !value)) test.skip(true, "CountFlow E2E environment is not configured.");
}

test.describe("CountFlow supervisor", () => {
  test("authenticates and exposes monitoring, team assignment, and logout", async ({ page }) => {
    requireEnv(baseUrl, supervisorEmail, supervisorPassword);
    await page.goto("/Countflow-supervisor.html");
    await page.locator("#email").fill(supervisorEmail);
    await page.locator("#password").fill(supervisorPassword);
    await page.locator("#loginBtn").click();

    await expect(page.locator("#login")).toBeHidden({ timeout: 20000 });
    await expect(page.locator("#logout")).toBeVisible();
    await expect(page.locator("#app")).toBeVisible();
    await expect(page.locator("#tab-today")).toBeVisible();
    await expect(page.locator("[data-tab]")).toHaveCount(4);
    await expect(page.locator('[data-tab="today"]')).toBeVisible();
    await expect(page.locator('[data-tab="operations"]')).toBeVisible();
    await expect(page.locator('[data-tab="team"]')).toBeVisible();
    await expect(page.locator('[data-tab="kpis"]')).toBeVisible();
    await expect(page.locator("#installApp")).toBeVisible();
  });
});

test("Supervisor assignment locations stay inside the selected operation site and refresh when operations change", async ({ page }) => {
  await installMockOwnerImportSession(page, true, true, true);
  await page.route("**/sweetalert2.all.min.js", route => route.fulfill({
    status: 200, contentType: "application/javascript",
    body: "window.Swal={fire:async function(){return {isConfirmed:true};}};",
  }));
  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeHidden();
  await expect(page.locator('#monitorSessionSelect option[value="QA_SCOPE_SESSION_FOREIGN"]')).toHaveCount(0);
  await page.locator("#monitorSessionSelect").selectOption("00000000-0000-4000-8000-000000000141");
  await page.locator('[data-tab="team"]').click();
  await expect(page.locator("#assignLocationScopeHint")).toContainText("ماركت QA");
  const realtimeTopics = await page.evaluate(() => (window as any).__countflowImportMock.realtimeTopics);
  expect(realtimeTopics.some((topic:string)=>topic==="countflow:member:00000000-0000-4000-8000-000000000198")).toBe(true);
  expect(realtimeTopics.some((topic:string)=>topic==="countflow:session:00000000-0000-4000-8000-000000000141")).toBe(true);
  expect(realtimeTopics.some((topic:string)=>topic.startsWith("countflow:project:"))).toBe(false);
  const firstOptions = await page.locator("#assignLocation option").evaluateAll(options => options.map(option => ({
    value: (option as HTMLOptionElement).value, label: (option as HTMLOptionElement).textContent || "",
  })));
  expect(firstOptions.map(option => option.value)).toEqual([
    "", "00000000-0000-4000-8000-000000000185",
  ]);
  expect(firstOptions.some(option => option.label.includes("فرع خارج النطاق") || option.label.includes("رف خارج النطاق"))).toBe(false);
  await expect(page.locator("#assignLocationScopeHint")).toContainText("ماركت QA");
  await page.locator("#monitorSessionSelect").selectOption("QA_SCOPE_SESSION_2");
  await expect(page.locator("#tabBtn-team")).toHaveAttribute("aria-selected", "true");
  await expect(page.locator("#tab-team")).toBeVisible();
  await expect(page.locator("#teamSessionStatus")).toContainText("مخططة");
  const secondOptions = await page.locator("#assignLocation option").evaluateAll(options => options.map(option => ({
    value: (option as HTMLOptionElement).value, label: (option as HTMLOptionElement).textContent || "",
  })));
  expect(secondOptions.map(option => option.value)).toEqual(["", "QA_SCOPE_SITE_2"]);
  expect(secondOptions.some(option => option.label.includes("ماركت QA") || option.label.includes("رف خارج النطاق"))).toBe(false);
  await expect(page.locator("#assignLocationScopeHint")).toContainText("مخزن العملية الثانية");
  await page.locator("#monitorSessionSelect").selectOption("QA_SCOPE_SESSION_LEGACY");
  await expect(page.locator("#assignLocationScopeHint")).toContainText("العملية بلا موقع تشغيلي");
  const legacyOptions = await page.locator("#assignLocation option").evaluateAll(options => options.map(option => (option as HTMLOptionElement).value));
  expect(legacyOptions).toEqual([""]);
  await expect(page.locator("#assignMember")).toBeDisabled();
  await expect(page.locator("#assignTask")).toBeDisabled();
  await expect(page.locator("#assignLocation")).toBeDisabled();
});


test("Supervisor assignment picker never assigns a shelf or bin directly; Counter chooses descendants inside its store", async ({ page }) => {
  await installMockOwnerImportSession(page, true, true, true);
  await page.addInitScript(() => {
    const state=(window as any).__countflowImportMock;
    const shelf=state.tables.count_locations.find((row:any)=>row.id==="00000000-0000-4000-8000-000000000186");
    state.tables.count_locations.push({
      id:"QA_G18_SCOPE_BIN",project_id:shelf.project_id,code:"QA_G18_SCOPE_BIN",
      name:"خانة QA ضمن النطاق",location_type:"bin",parent_id:shelf.id,sort_order:2,
    });
  });
  await page.route("**/sweetalert2.all.min.js", route => route.fulfill({
    status: 200, contentType: "application/javascript",
    body: "window.Swal={fire:async function(){return {isConfirmed:true};}};",
  }));
  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeHidden();
  await page.locator("#monitorSessionSelect").selectOption("00000000-0000-4000-8000-000000000141");
  await page.locator('[data-tab="team"]').click();
  await expect(page.locator("#assignLocation option[value='QA_G18_SCOPE_BIN']")).toHaveCount(0);
  const options=await page.locator("#assignLocation option").evaluateAll(nodes=>nodes.map(node=>(node as HTMLOptionElement).value));
  expect(options).toEqual(["", "00000000-0000-4000-8000-000000000185"]);
  expect(options).not.toContain("00000000-0000-4000-8000-000000000188");
});

test("Supervisor renders direct unknown count_entries in yellow/red and clears the unknown-product card after product linking", async ({ page }) => {
  await installMockOwnerImportSession(page, true, true, false);
  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeHidden();
  await page.evaluate(() => {
    const state=(window as any).__countflowImportMock;
    const session=state.tables.count_sessions[0],member=state.tables.count_members[0];
    const branch=state.tables.count_locations.find((row:any)=>row.location_type==="branch");
    const shelf=state.tables.count_locations.find((row:any)=>row.location_type==="shelf"&&row.parent_id);
    state.tables.count_entries.push({
      id:"QA_DIRECT_UNKNOWN_SUPERVISOR",client_event_id:"QA_DIRECT_UNKNOWN_SUPERVISOR_EVENT",
      project_id:session.project_id,session_id:session.id,member_id:member.id,device_id:"QA-SUP-DEVICE",
      product_id:null,location_id:shelf.id,branch_location_id:branch.id,
      quantity:7,unit:"كرتونة",scan_code:"QA_UNKNOWN_SUP_ITEM",raw_barcode:"QA_UNKNOWN_SUP_ITEM",
      raw_shelf_barcode:null,raw_branch_barcode:null,counted_at:new Date().toISOString(),entry_kind:"count",
    });
    state.tables.count_products=[];
  });
  await page.locator('#todayOperations [data-open-session="00000000-0000-4000-8000-000000000141"]').click();
  await page.locator('[data-tab="team"]').click();
  await page.locator("#teamDiagnostics > summary").click();
  await expect(page.locator("#unknownCountEntriesPanel")).toBeVisible();
  await expect(page.locator("#unknownCountEntriesCount")).toHaveText("١");
  await expect(page.locator("#unknownCountEntriesRows .unknown-count-entry-card")).toHaveCount(1);
  await expect(page.locator("#unknownCountEntriesRows")).toContainText("صنف غير معروف");
  await expect(page.locator("#unknownCountEntriesRows")).toContainText("QA_UNKNOWN_SUP_ITEM");
  await expect(page.locator("#unknownCountEntriesRows")).toContainText("غير معروف");
  const visual=await page.locator("#unknownCountEntriesRows .unknown-count-entry-card").evaluate(element=>{
    const style=getComputedStyle(element);
    return {background:style.backgroundColor,border:style.borderTopColor,borderInlineStart:style.borderInlineStartColor};
  });
  expect(visual.background).toBe("rgb(255, 247, 204)");
  expect(visual.border).toBe("rgb(220, 38, 38)");
  expect(visual.borderInlineStart).toBe("rgb(220, 38, 38)");

  await page.evaluate(() => {
    const state=(window as any).__countflowImportMock;
    const row=state.tables.count_entries.find((entry:any)=>entry.id==="QA_DIRECT_UNKNOWN_SUPERVISOR");
    row.product_id="QA_PRODUCT_LINKED";
    state.tables.count_products.push({id:"QA_PRODUCT_LINKED",project_id:row.project_id,name:"QA Linked Product",barcode:row.raw_barcode,is_active:true});
  });
  await page.locator("#monitorSessionSelect").dispatchEvent("change");
  await expect(page.locator("#unknownCountEntriesCount")).toHaveText("٠");
  await expect(page.locator("#unknownCountEntriesRows .unknown-count-entry-card")).toHaveCount(0);
  await expect(page.locator("#unknownCountEntriesRows")).not.toContainText("QA_UNKNOWN_SUP_ITEM");
  await expect(page.locator("#unknownCountEntriesRows")).toContainText("لا توجد سجلات جرد غير معروفة");
});

test("Supervisor does not expose legacy system-private Pending intakes", async ({ page }) => {
  await installMockOwnerImportSession(page, true, true, false, true);
  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeHidden();
  await page.locator('#todayOperations [data-open-session="00000000-0000-4000-8000-000000000141"]').click();
  await page.locator('[data-tab="team"]').click();
  await page.locator("#teamDiagnostics > summary").click();
  await expect(page.locator("#unknownCountEntriesPanel")).toBeVisible();
  await expect(page.locator("#pendingIntakesPanel")).toHaveCount(0);
  await expect(page.locator("#pendingIntakeRows, #pendingIntakeCount, #refreshPendingIntakes")).toHaveCount(0);
});
  
test("G16-A Supervisor Today includes unassigned sessions and manually refreshes coverage", async ({ page }) => {
  await installMockOwnerImportSession(page, true, true);
  await page.addInitScript(() => {
    const state = (window as any).__countflowImportMock;
    const db = (window as any).__countflowMockDb;
    const baseSession = state.tables.count_sessions[0];
    const now = new Date().toISOString();
    const unassigned = {
      ...baseSession,
      id: "QA_G16A2_PLANNED_NULL_SUPERVISOR",
      name: "عملية G16-A2 مخططة بلا مشرف",
      operation_code: "QA-G16A2-NULL",
      status: "planned",
      supervisor_member_id: null,
      branch_location_id: null,
      site_location_id: null,
      planned_start_at: "2026-12-20T17:10:00.000Z",
      started_at: null,
      closed_at: null,
      created_at: now,
    };
    const assignedToOtherSupervisor = {
      ...baseSession,
      id: "QA_G16A2_PLANNED_OTHER_SUPERVISOR",
      name: "عملية G16-A2 مخططة لمشرف آخر",
      operation_code: "QA-G16A2-OTHER",
      status: "planned",
      supervisor_member_id: "QA_G16A2_OTHER_SUPERVISOR_MEMBER",
      branch_location_id: null,
      site_location_id: null,
      planned_start_at: "2026-12-20T17:10:00.000Z",
      started_at: null,
      closed_at: null,
      created_at: now,
    };
    state.tables.count_sessions.push(unassigned, assignedToOtherSupervisor);
    state.g16aHeatmapCalls = 0;
    const originalRpc = db.rpc.bind(db);
    db.rpc = async (name: string, args: any) => {
      if (name === "count_session_heatmap" && args?.p_session_id === unassigned.id) {
        state.g16aHeatmapCalls++;
        return { data: {
          expected_positions_total: 1,
          counted_positions_total: 0,
          coverage_percent_total: 0,
          locations: [{
            location_id: "QA_G16A_HEATMAP_LOCATION",
            code: "QA-G16A",
            name: "موقع اختبار G16-A",
            path: "فرع QA / موقع اختبار G16-A",
            status: "not_started",
            coverage_percent: 0,
            counted_positions: 0,
            expected_positions: 1,
            variance_quantity: 0,
            count_events: 0,
            last_count_at: null,
          }],
        }, error: null };
      }
      return originalRpc(name, args);
    };
  });

  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeHidden();
  await expect(page.locator("#tab-today")).toBeVisible();
  const unassignedCard = page.locator('#todayOperations [data-open-session="QA_G16A2_PLANNED_NULL_SUPERVISOR"]');
  const otherSupervisorCard = page.locator('#todayOperations [data-open-session="QA_G16A2_PLANNED_OTHER_SUPERVISOR"]');
  await expect(unassignedCard).toBeVisible();
  await expect(unassignedCard).toContainText("مخططة");
  await expect(unassignedCard).toContainText("بدون مشرف");
  // D3 contract: another Supervisor's open operation is excluded from every Supervisor surface.
  await expect(otherSupervisorCard).toHaveCount(0);
  await expect(page.locator("#monitorSessionSelect")).toBeVisible();
  await expect(page.locator("#monitorSessionSelect")).toHaveValue("00000000-0000-4000-8000-000000000141");
  await expect(page.locator('#monitorSessionSelect option[value="QA_G16A2_PLANNED_OTHER_SUPERVISOR"]')).toHaveCount(0);
  await page.locator('[data-tab="operations"]').click();
  await expect(page.locator('#operationsList [data-open-session="QA_G16A2_PLANNED_OTHER_SUPERVISOR"]')).toHaveCount(0);
  await page.locator('[data-tab="today"]').click();
  await unassignedCard.click();
  await expect(page.locator("#monitorSessionSelect")).toHaveValue("QA_G16A2_PLANNED_NULL_SUPERVISOR");

  await expect(page.locator("#tab-today")).toBeVisible();
  await expect(page.locator('[data-tab="today"]')).toHaveAttribute("aria-selected", "true");
  await expect(page.locator("#selectedOperationSummary")).toContainText("عملية G16-A2 مخططة بلا مشرف");
  await expect(page.locator("#selectedOperationSummary")).toContainText("بدون مشرف");

  await page.locator('[data-tab="team"]').click();
  await expect(page.locator("#tab-team")).toBeVisible();
  await expect(page.locator("#membersList")).toContainText("هذه العملية بلا مشرف مسند");
  await expect(page.locator("#assignMember")).toBeDisabled();
  await expect(page.locator("#assignTask")).toBeDisabled();

  await page.locator('[data-tab="today"]').click();
  await expect(page.locator("#tab-today")).toBeVisible();
  const callsBeforeRefresh = await page.evaluate(() => (window as any).__countflowImportMock.g16aHeatmapCalls);
  await page.locator("#refreshToday").click();
  await expect.poll(() => page.evaluate(() => (window as any).__countflowImportMock.g16aHeatmapCalls))
    .toBeGreaterThan(callsBeforeRefresh);
  await expect(page.locator("#tab-today")).toBeVisible();
  await expect(page.locator('[data-tab="today"]')).toHaveAttribute("aria-selected", "true");
  const heatmapCard = page.locator('[data-heatmap-location="QA_G16A_HEATMAP_LOCATION"]');
  await expect(heatmapCard).toBeVisible();
  await expect(heatmapCard).toHaveAttribute("role", "button");
  await expect(heatmapCard).toHaveAttribute("tabindex", "0");
});

test("G16-A-FIX-3 auto-selects and hides the selector for one NULL-supervisor operation", async ({ page }) => {
  await installMockOwnerImportSession(page, true, true);
  await page.addInitScript(() => {
    const state = (window as any).__countflowImportMock;
    state.tables.count_sessions[0].supervisor_member_id = null;
  });
  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeHidden();
  await expect(page.locator("#monitorSessionSelect")).toBeHidden();
  await expect(page.locator("#monitorSessionSelect")).toHaveValue("00000000-0000-4000-8000-000000000141");
  await expect(page.locator("#selectedOperationSummary")).toContainText("Supervisor Session");
  const todayCard = page.locator('#todayOperations [data-open-session="00000000-0000-4000-8000-000000000141"]');
  await expect(todayCard).toBeVisible();
  await todayCard.click();
  await expect(page.locator("#selectedOperationSummary")).toContainText("Supervisor Session");
  await expect(page.locator("#monitorSessionSelect")).toBeHidden();
});

test("G16-A-FIX-2 Supervisor Operations opens a read-only live variance ledger and polls", async ({ page }) => {
  await installMockOwnerImportSession(page, true, true);
  await page.addInitScript(() => {
    const db = (window as any).__countflowMockDb;
    const state = (window as any).__countflowImportMock;
    const originalRpc = db.rpc.bind(db);
    state.g16a2LedgerCalls = [];
    state.g16a2LedgerMode = "rows";
    db.rpc = async (name: string, args: any) => {
      if (name === "count_operation_live_variance") {
        state.g16a2LedgerCalls.push({ name, args });
        if (state.g16a2LedgerMode === "empty") return { data: [], error: null };
        return { data: [{
          product_id: "QA_G16A2_PRODUCT_001",
          barcode: "QA-G16A2-001",
          product_name: "صنف سجل الفروقات",
          image_url: null,
          unit_name: "قطعة",
          expected: 10,
          counted_total: 8,
          counted_by_location: [{
            location_id: "00000000-0000-4000-8000-000000000186",
            location_name: "رف A1",
            location_code: "QA-SHELF-01",
            location_type: "shelf",
            expected_quantity: 10,
            counted_quantity: 8,
            variance: -2,
            quantity: 8,
          }],
          variance: -2,
          locations_count: 1,
          notes: "QA_G16A2 ledger read-only note",
        }], error: null };
      }
      return originalRpc(name, args);
    };
  });

  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeHidden();
  await page.locator('[data-tab="operations"]').click();
  await expect(page.locator("#tab-operations")).toBeVisible();
  const operation = page.locator("#operationsList [data-open-session]").first();
  await expect(operation).toBeVisible();
  await operation.click();

  await expect(page.locator("#supervisorVarianceLedgerPanel")).toBeVisible();
  await expect(page.locator("#supervisorVarianceTable")).toContainText("QA-G16A2-001");
  await expect(page.locator("#supervisorVarianceTable")).toContainText("صنف سجل الفروقات");
  await expect(page.locator("#supervisorVarianceTable")).toContainText("متوقع");
  await expect(page.locator("#supervisorVarianceTable")).toContainText("معدود");
  await expect(page.locator("#supervisorVarianceTable")).toContainText("فرق");
  await expect(page.locator("#supervisorVarianceTable table thead")).toContainText("تفاصيل المواقع");
  await expect(page.locator("#supervisorVarianceTable table thead")).toContainText("فرع");
  await expect(page.locator("#supervisorVarianceTable table thead")).toContainText("ملاحظات");
  await expect(page.locator("#supervisorVarianceLedgerPanel button:has-text('تعديل'), #supervisorVarianceLedgerPanel button:has-text('حذف'), #supervisorVarianceLedgerPanel button:has-text('تصدير')")).toHaveCount(0);
  const initialCalls = await page.evaluate(() => (window as any).__countflowImportMock.g16a2LedgerCalls.length);
  await expect.poll(() => page.evaluate(() => (window as any).__countflowImportMock.g16a2LedgerCalls.length), { timeout: 5000 })
    .toBeGreaterThan(initialCalls);

  await page.evaluate(() => { (window as any).__countflowImportMock.g16a2LedgerMode = "empty"; });
  await page.locator("#refreshSupervisorVariance").click();
  await expect(page.locator("#supervisorVarianceTable")).toContainText("لا توجد أصناف في السجل بعد");
  const calls = await page.evaluate(() => (window as any).__countflowImportMock.g16a2LedgerCalls);
  expect(calls.length).toBeGreaterThan(1);
  expect(calls.every((call: any) => call.args.p_session_id === "00000000-0000-4000-8000-000000000141")).toBe(true);
  expect(calls.every((call: any) => call.args.p_limit === 500)).toBe(true);
});

test("G16-A-FIX-3 Supervisor removal creates a removed event, returns the counter to available, and exposes only remove/switch", async ({ page }) => {
  await installMockOwnerImportSession(page, true, true);
  await page.route("**/sweetalert2.all.min.js", route => route.fulfill({
    status: 200, contentType: "application/javascript",
    body: "window.Swal={fire:async function(){return {isConfirmed:true};}};",
  }));
  await page.addInitScript(() => {
    const db = (window as any).__countflowMockDb;
    const state = (window as any).__countflowImportMock;
    const originalRpc = db.rpc.bind(db);
    state.g16a3TeamCalls = [];
    state.tables.count_session_teams.push({
      id: "QA_G16A3_TEAM", project_id: "00000000-0000-4000-8000-000000000101",
      session_id: "00000000-0000-4000-8000-000000000141", team_id: "QA_G16A3_BASE_TEAM",
      status: "active",
    });
    db.rpc = async (name: string, args: any) => {
      if (name === "count_session_kpis") {
        const removedIds = new Set(state.tables.count_session_team_members
          .filter((row: any) => row.status === "removed").map((row: any) => row.assignment_id));
        const assignments = state.tables.count_assignments.filter((row: any) =>
          row.session_id === args.p_session_id
          && ["assigned", "active", "paused", "done"].includes(row.status)
          && !removedIds.has(row.id));
        return { data: {
          session_id: args.p_session_id, active_members: new Set(assignments.map((row: any) => row.member_id)).size,
          expected_positions: 20, counted_positions: 8, total_products: 15,
          counted_products: 7, counted_locations: 1, count_events: 12,
          events_today: 12, events_last_minute: 2, online_members: 1, members_with_activity: 1,
        }, error: null };
      }
      if (name === "count_mission_team_remove") {
        state.g16a3TeamCalls.push({ name, args });
        const rows = state.tables.count_assignments.filter((item: any) =>
          item.session_id === args.p_session_id && item.member_id === args.p_member_id
          && ["assigned", "active"].includes(item.status));
        for (const row of rows) {
          row.status = "paused"; // Keep immutable history; the relationship removal event is the team snapshot.
          let snapshot = state.tables.count_session_team_members.find((item: any) => item.assignment_id === row.id);
          if (!snapshot) {
            snapshot = {
              id: "QA_G16A3_REMOVED_SNAPSHOT_" + row.id,
              project_id: row.project_id, session_team_id: "QA_G16A3_TEAM",
              member_id: row.member_id, assignment_id: row.id,
              assignment_origin: "preexisting", status: "removed", removed_at: new Date().toISOString(),
            };
            state.tables.count_session_team_members.push(snapshot);
          } else {
            snapshot.status = "removed"; snapshot.removed_at = new Date().toISOString();
          }
        }
        state.rpcCalls.push({ name, args });
        return { data: { session_id: args.p_session_id, member_id: args.p_member_id,
          removed_assignments: rows.length, assignment_status: "paused",
          team_member_status: "removed", count_entries_preserved: true }, error: null };
      }
      return originalRpc(name, args);
    };
  });

  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeHidden();
  await page.locator("#todayOperations [data-open-session]").click();
  await page.locator('[data-tab="team"]').click();
  const primaryCard = page.locator('#membersList [data-assigned-member="00000000-0000-4000-8000-000000000192"]');
  await expect(primaryCard).toBeVisible();
  await expect(page.locator("#teamHistoryList")).toBeVisible();
  await expect(primaryCard.locator("[data-team-pause]")).toHaveCount(0);
  await expect(primaryCard.locator("[data-team-resume]")).toHaveCount(0);
  await expect(primaryCard.locator("[data-team-switch]")).toBeVisible();
  await expect(primaryCard.locator("[data-team-remove]")).toBeVisible();
  await expect(page.locator("#pauseOnly")).toHaveCount(0);
  await expect(page.locator("#membersList")).not.toContainText(/موقوف مؤقت|إيقاف مؤقت|استئناف|إراحة/);

  await page.locator('#membersList [data-team-switch]').click();
  await expect(page.locator("#supervisorSheet")).toBeVisible();
  await expect(page.locator("#supervisorSheetPanel")).toHaveAttribute("aria-modal","true");
  await expect(page.locator("#rotationModal")).toBeVisible();
  await expect(page.locator('#replacementMember option[value="00000000-0000-4000-8000-000000000195"]')).toHaveCount(1);
  await page.locator("#replacementMember").selectOption("00000000-0000-4000-8000-000000000195");
  await page.locator("#confirmRotation").click();
  const incomingCard = page.locator('#membersList [data-assigned-member="00000000-0000-4000-8000-000000000194"]');
  await expect(page.locator("#supervisorSheet")).toBeHidden();
  await expect(incomingCard).toBeVisible();
  await expect(incomingCard.locator("[data-team-remove]")).toBeVisible();

  await incomingCard.locator("[data-team-remove]").click();
  await expect(incomingCard).toHaveCount(0);
  await expect(page.locator("#assignmentList")).not.toContainText("سجل محفوظ");
  await expect(page.locator("#teamHistoryList")).toContainText("مزال من العملية");
  await expect(page.locator("#membersList")).not.toContainText("سارة البديلة");
  await expect(page.locator("#membersList")).not.toContainText(/موقوف مؤقت|إيقاف مؤقت|استئناف|إراحة/);
  const result = await page.evaluate(() => ({
    calls: (window as any).__countflowImportMock.g16a3TeamCalls,
    rpcCalls: (window as any).__countflowImportMock.rpcCalls,
    entries: (window as any).__countflowImportMock.tables.count_entries,
    incoming: (window as any).__countflowImportMock.tables.count_members.find((row: any) => row.id === "00000000-0000-4000-8000-000000000194"),
    assignments: (window as any).__countflowImportMock.tables.count_assignments,
    snapshots: (window as any).__countflowImportMock.tables.count_session_team_members,
  }));
  expect(result.calls.map((call: any) => call.name)).toEqual(["count_mission_team_remove"]);
  expect(result.rpcCalls.some((call: any) => call.name === "count_ensure_membership_and_replace_counter"
    && call.args?.p_session_id === "00000000-0000-4000-8000-000000000141"
    && call.args?.p_outgoing_member_id === "00000000-0000-4000-8000-000000000192"
    && call.args?.p_user_id === "00000000-0000-4000-8000-000000000195")).toBe(true);
  expect(result.entries).toHaveLength(1);
  expect(result.incoming?.status).toBe("active");
  expect(result.assignments.find((row: any) => row.member_id === "00000000-0000-4000-8000-000000000194")?.status).toBe("paused");
  expect(result.snapshots.find((row: any) => row.member_id === "00000000-0000-4000-8000-000000000194")?.status).toBe("removed");
  expect(result.snapshots.find((row: any) => row.member_id === "00000000-0000-4000-8000-000000000194")?.removed_at).toBeTruthy();
  expect(result.assignments.every((row: any) => row.session_id === "00000000-0000-4000-8000-000000000141")).toBe(true);
});

test("Supervisor workspace selects today's operation, rotates team members, and reports KPIs", async ({ page }) => {
  await installMockOwnerImportSession(page, true, true);
  await page.route("**/sweetalert2.all.min.js", route => route.fulfill({
    status: 200, contentType: "application/javascript",
    body: "window.Swal={fire:async function(){return {isConfirmed:true};}};",
  }));
  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeHidden();
  await expect(page.locator("#tab-today")).toBeVisible();
  await expect(page.locator("#selectedOperationSummary")).toContainText("Supervisor Session");
  await expect(page.locator("#monitorSessionSelect")).toBeHidden();
  await expect(page.locator("#monitorSessionSelect")).toHaveValue("00000000-0000-4000-8000-000000000141");
  await expect(page.locator("#todayOperations [data-open-session]")).toHaveCount(1);
  await page.locator("#todayOperations [data-open-session]").click();
  await expect(page.locator("#selectedOperationSummary")).toContainText("Supervisor Session");
  await expect(page.locator("#tab-today")).toBeVisible();
  await expect(page.locator('[data-tab="today"]')).toHaveAttribute("aria-selected", "true");
  await page.locator('[data-tab="operations"]').click();
  await expect(page.locator("#tabBtn-operations")).toHaveAttribute("aria-selected", "true");
  await expect(page.locator("#tab-operations")).toBeVisible();
  await expect(page.locator("#operationsList [data-open-session]")).toHaveCount(1);
  await expect(page.locator('#operationsList [data-open-session][aria-pressed="true"]')).toHaveCount(1);
  await expect(page.locator("#operationMonitorName")).toContainText("Supervisor Session");
  await expect(page.locator("#operationMonitorStatus")).toBeVisible();
  await expect(page.locator("#operationMonitorDisclosure")).not.toHaveAttribute("open", "");
  await page.locator("#operationMonitorDisclosure > summary").click();
  await expect(page.locator("#operationMonitorSummary .kpi-card")).toHaveCount(7);
  await expect(page.locator("#operationMonitorSummary")).toContainText("تغطية الجرد");
  await expect(page.locator("#operationMonitorSummary")).toContainText("الفريق المتصل");
  await expect(page.locator("#operationMonitorSummary")).toContainText("تنبيهات مفتوحة");
  await page.locator("#operationMonitorSummary .monitor-diagnostics > summary").click();
  await expect(page.locator("#operationMonitorSummary")).toContainText("عمليات العدّ");
  await expect(page.locator("#operationMonitorSummary")).toContainText("عمليات تنتظر المزامنة");

  await page.locator("#refreshOperationMonitor").click();
  await expect(page.locator("#operationMonitorSummary .kpi-card")).toHaveCount(7);
  await page.locator('[data-tab="today"]').click();

  await page.locator('[data-tab="team"]').click();
  await expect(page.locator("#assignmentList [data-rotate-assignment]")).toBeVisible();
  await page.locator("#assignmentList [data-rotate-assignment]").click();
  await expect(page.locator('#replacementMember option[value="00000000-0000-4000-8000-000000000195"]')).toHaveCount(1);
  await page.locator("#replacementMember").selectOption("00000000-0000-4000-8000-000000000195");
  await page.locator("#confirmRotation").click();
  await expect(page.locator("#assignmentList")).not.toContainText("سجل محفوظ");
  await expect(page.locator("#teamHistoryList")).toContainText("مزال من العملية");
  await expect(page.locator("#assignmentList")).toContainText("مسندة");
  await expect(page.locator("#assignmentList [data-resume-assignment]")).toHaveCount(0);
  await expect(page.locator("#pauseOnly")).toHaveCount(0);
  const rotationState = await page.evaluate(() => ({
    calls: (window as any).__supervisorRotationCalls,
    assignments: (window as any).__countflowImportMock.tables.count_assignments,
    entries: (window as any).__countflowImportMock.tables.count_entries,
  }));
  expect(rotationState.calls.map((x: any) => x.args.p_action)).toEqual(["replace"]);
  expect(rotationState.calls.map((x: any) => x.name)).toEqual([
    "count_ensure_membership_and_replace_counter",
  ]);
  expect(rotationState.calls[0].args.p_user_id).toBe("00000000-0000-4000-8000-000000000195");
  expect(rotationState.calls.every((x: any) => x.args.p_session_id === "00000000-0000-4000-8000-000000000141")).toBe(true);
  expect(rotationState.assignments).toHaveLength(2);
  const removalEvents = await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    return state.tables.count_session_team_members.filter((snapshot: any) =>
      snapshot.status === "removed" && snapshot.assignment_id &&
      state.tables.count_assignments.some((assignment: any) =>
        assignment.id === snapshot.assignment_id && assignment.status === "paused"
      )
    );
  });
  expect(removalEvents).toHaveLength(1);
  expect(removalEvents[0].removed_at).toBeTruthy();
  expect(rotationState.entries).toHaveLength(1);
  expect(rotationState.entries[0].id).toBe("QA_ENTRY_KEEP_1");

  await page.locator('[data-tab="kpis"]').click();
  await expect(page.locator("#kpiSummary .kpi-card")).toHaveCount(4);
  await expect(page.locator("#kpiSummary")).toContainText("أعضاء التكليف");
  await expect(page.locator("#kpiSummary")).toContainText("تنبيهات مفتوحة");
  await expect(page.locator("#kpiDiagnostics")).not.toHaveAttribute("open", "");
  await page.locator("#kpiDiagnostics > summary").click();
  await expect(page.locator("#activeMembers")).toHaveText("١");
  await expect(page.locator("#membersListCount")).toHaveText("١");
  await expect(page.locator("#memberKpiTable")).toContainText("علي العداد");
  await expect(page.locator("#memberKpiTable")).toContainText("سارة البديلة");

  await page.locator("#tabBtn-today").focus();
  await page.keyboard.press("ArrowLeft");
  await expect(page.locator("#tabBtn-operations")).toHaveAttribute("aria-selected", "true");
  await expect(page.locator("#tab-operations")).toBeVisible();
  await page.keyboard.press("End");
  await expect(page.locator("#tabBtn-kpis")).toHaveAttribute("aria-selected", "true");
  await page.keyboard.press("Home");
  await expect(page.locator("#tabBtn-today")).toHaveAttribute("aria-selected", "true");
  await expect(page.locator("#tab-today")).toBeVisible();
});


test("G16-B Phase 2 Supervisor mobile cards fit 390px viewport with 44px touch targets", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await installMockOwnerImportSession(page, true, true);
  await page.route("**/sweetalert2.all.min.js", route => route.fulfill({
    status: 200,
    contentType: "application/javascript",
    body: "window.Swal={fire:async function(){return {isConfirmed:true};}};",
  }));
  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeHidden();
  await expect(page.locator("#tab-today")).toBeVisible();

  // Mobile collapses the secondary Today disclosure by default; open it to audit its operation cards.
  const todayDetails = page.locator("#todayDetails");
  if (!(await todayDetails.evaluate(element => (element as HTMLDetailsElement).open))) {
    await todayDetails.locator(":scope > summary").click();
  }
  const todayOperationCard = page.locator("#todayOperations [data-open-session]").first();
  await expect(todayOperationCard).toBeVisible();
  await expect(page.locator("#todayPrimaryCard")).toBeVisible();

  const auditNoHorizontalOverflow = async (label: string) => {
    const metrics = await page.evaluate(() => ({
      viewport: window.innerWidth,
      document: document.documentElement.scrollWidth,
      body: document.body.scrollWidth,
      main: document.querySelector("main")?.scrollWidth || 0,
    }));
    expect(metrics.document, label + " document overflow").toBeLessThanOrEqual(metrics.viewport + 1);
    expect(metrics.body, label + " body overflow").toBeLessThanOrEqual(metrics.viewport + 1);
    expect(metrics.main, label + " main overflow").toBeLessThanOrEqual(metrics.viewport + 1);
  };
  const assertContained = async (locator: any, label: string) => {
    const box = await locator.boundingBox();
    expect(box, label + " should have a layout box").not.toBeNull();
    expect(box!.x, label + " left edge").toBeGreaterThanOrEqual(-0.5);
    expect(box!.x + box!.width, label + " right edge").toBeLessThanOrEqual(390.5);
  };
  const assertTouchTarget = async (locator: any, label: string) => {
    const box = await locator.boundingBox();
    expect(box, label + " should have a layout box").not.toBeNull();
    expect(box!.height, label + " height").toBeGreaterThanOrEqual(44);
    expect(box!.width, label + " width").toBeGreaterThanOrEqual(44);
  };

  await assertContained(todayOperationCard, "Today operation card");
  await auditNoHorizontalOverflow("Today");
  await page.locator('[data-tab="operations"]').click();
  const operationsCard = page.locator("#operationsList [data-open-session]").first();
  await expect(operationsCard).toBeVisible();
  await assertContained(operationsCard, "Operations card");
  await auditNoHorizontalOverflow("Operations");

  await page.locator('[data-tab="team"]').click();
  const teamMemberCard = page.locator("#membersList [data-assigned-member]").first();
  await expect(teamMemberCard).toBeVisible();
  await assertContained(teamMemberCard, "Team member card");
  const teamPrimaryAction = teamMemberCard.locator("button.primary,button.danger").first();
  await expect(teamPrimaryAction).toBeVisible();
  await assertTouchTarget(teamPrimaryAction, "Team member primary action");
  await assertTouchTarget(page.locator("#assignTask"), "Team assign action");
  await auditNoHorizontalOverflow("Team");

  await page.locator('[data-tab="kpis"]').click();
  const kpiCards = page.locator("#kpiSummary .kpi-card");
  await expect(kpiCards).toHaveCount(4);
  await expect(kpiCards.first()).toBeVisible();
  for (let index = 0; index < 4; index++) {
    await assertContained(kpiCards.nth(index), "KPI card " + (index + 1));
  }
  await assertTouchTarget(page.locator("#refreshKpis"), "KPI refresh action");
  await auditNoHorizontalOverflow("KPIs");
});

test("G16-B Phase 4 Supervisor skeletons, inline retry and pull-to-refresh work without changing data contracts", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await installMockOwnerImportSession(page, true, true);
  await page.route("**/sweetalert2.all.min.js", route => route.fulfill({
    status: 200, contentType: "application/javascript",
    body: "window.Swal={fire:async function(){return {isConfirmed:true};}};",
  }));
  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeHidden();
  await page.evaluate(() => {
    const db=(window as any).__countflowMockDb,original=db.rpc.bind(db);
    const state={rosterReads:0,delayFirst:true,failNext:false,kpiReads:0,delayKpi:false,failKpi:false,varianceReads:0,delayVariance:false,heatmapReads:0};
    (window as any).__g16b2PullState=state;
    db.rpc=async(name:string,args:any)=>{
      if(name==="count_mission_team_active_roster"){
        state.rosterReads++;
        if(state.delayFirst){state.delayFirst=false;await new Promise(resolve=>setTimeout(resolve,450));}
        if(state.failNext){state.failNext=false;return {data:null,error:{message:"QA_G16B2_FORCED_ROSTER_FAILURE"}};}
      }
      if(name==="count_session_kpis"){
        state.kpiReads++;
        if(state.delayKpi)await new Promise(resolve=>setTimeout(resolve,450));
        if(state.failKpi){state.failKpi=false;return {data:null,error:{message:"QA_G16B2_FORCED_KPI_FAILURE"}};}
      }
      if(name==="count_operation_live_variance"){
        state.varianceReads++;
        if(state.delayVariance)await new Promise(resolve=>setTimeout(resolve,450));
      }
      if(name==="count_session_heatmap")state.heatmapReads++;
      return original(name,args);
    };
  });

  await page.locator('[data-tab="team"]').click();
  await expect(page.locator("#membersList .cf-skeleton-card")).toHaveCount(2);
  await expect(page.locator("#teamPulse .cf-skeleton-card")).toHaveCount(2);
  await expect(page.locator("#membersList [data-assigned-member]").first()).toBeVisible();
  await expect(page.locator("#teamLastRefresh")).toContainText("آخر تحديث:");

  await page.evaluate(() => { (window as any).__g16b2PullState.failNext=true; });
  await page.locator('[data-tab="team"]').click();
  await expect(page.locator("#supervisorInlineRetry-team")).toBeVisible();
  await page.locator('[data-supervisor-retry="team"]').click();
  await expect(page.locator("#supervisorInlineRetry-team")).toBeHidden();
  await expect(page.locator("#membersList [data-assigned-member]").first()).toBeVisible();
  await expect(page.locator("#teamLastRefresh")).toContainText("آخر تحديث:");

  const readsBefore=await page.evaluate(()=> (window as any).__g16b2PullState.rosterReads);
  await page.evaluate(()=>{
    window.scrollTo(0,0);
    const host=document.querySelector("#tab-team")!;
    const start=new Event("touchstart",{bubbles:true});
    Object.defineProperty(start,"touches",{value:[{clientX:120,clientY:100}]});
    host.dispatchEvent(start);
    const end=new Event("touchend",{bubbles:true});
    Object.defineProperty(end,"changedTouches",{value:[{clientX:122,clientY:190}]});
    host.dispatchEvent(end);
  });
  await expect.poll(()=>page.evaluate(()=> (window as any).__g16b2PullState.rosterReads)).toBeGreaterThan(readsBefore);
  await expect(page.locator("#teamLastRefresh")).toContainText("آخر تحديث:");

  await page.evaluate(()=>{
    (window as any).__g16b2PullState.delayKpi=true;
    (window as any).__g16b2PullState.delayVariance=true;
  });
  await page.locator('[data-tab="operations"]').click();
  await expect(page.locator("#operationMonitorSummary .cf-skeleton-card")).toHaveCount(3);
  await expect(page.locator("#supervisorVarianceTable .cf-skeleton-card")).toHaveCount(3);
  await expect(page.locator("#operationMonitorSummary > .kpi-card")).toHaveCount(3);

  await page.evaluate(()=>{(window as any).__g16b2PullState.failKpi=true;});
  await page.locator('[data-tab="operations"]').click();
  await expect(page.locator("#supervisorInlineRetry-operations")).toBeVisible();
  await page.locator('[data-supervisor-retry="operations"]').click();
  await expect(page.locator("#supervisorInlineRetry-operations")).toBeHidden();
  await expect(page.locator("#operationMonitorSummary > .kpi-card")).toHaveCount(3);

  await page.evaluate(()=>{(window as any).__g16b2PullState.delayKpi=true;});
  await page.locator('[data-tab="kpis"]').click();
  await expect(page.locator("#kpiSummary .cf-skeleton-card")).toHaveCount(4);
  await expect(page.locator("#kpiSummary .kpi-card")).toHaveCount(4);
  await expect(page.locator("#kpiLastRefresh")).toContainText("آخر تحديث:");

  const kpiReadsBefore=await page.evaluate(()=> (window as any).__g16b2PullState.kpiReads);
  await page.evaluate(()=>{
    window.scrollTo(0,0);
    const host=document.querySelector("#tab-kpis")!;
    const start=new Event("touchstart",{bubbles:true});
    Object.defineProperty(start,"touches",{value:[{clientX:120,clientY:100}]});
    host.dispatchEvent(start);
    const end=new Event("touchend",{bubbles:true});
    Object.defineProperty(end,"changedTouches",{value:[{clientX:122,clientY:190}]});
    host.dispatchEvent(end);
  });
  await expect.poll(()=>page.evaluate(()=> (window as any).__g16b2PullState.kpiReads)).toBeGreaterThan(kpiReadsBefore);
  await expect(page.locator("#kpiLastRefresh")).toContainText("آخر تحديث:");

  await page.locator('[data-tab="today"]').click();
  await expect(page.locator("#todayLastRefresh")).toContainText("آخر تحديث:");
  const heatmapReadsBefore=await page.evaluate(()=> (window as any).__g16b2PullState.heatmapReads);
  await page.evaluate(()=>{
    window.scrollTo(0,0);
    const host=document.querySelector("#tab-today")!;
    const start=new Event("touchstart",{bubbles:true});
    Object.defineProperty(start,"touches",{value:[{clientX:120,clientY:100}]});
    host.dispatchEvent(start);
    const end=new Event("touchend",{bubbles:true});
    Object.defineProperty(end,"changedTouches",{value:[{clientX:122,clientY:190}]});
    host.dispatchEvent(end);
  });
  await expect.poll(()=>page.evaluate(()=> (window as any).__g16b2PullState.heatmapReads)).toBeGreaterThan(heatmapReadsBefore);
  await expect(page.locator("#todayLastRefresh")).toContainText("آخر تحديث:");
});

test("G16-B Phase 5 Supervisor dark theme, focus, reduced motion, RTL and touch targets", async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.emulateMedia({ colorScheme: "dark", reducedMotion: "reduce" });
  await installMockOwnerImportSession(page, true, true);
  await page.route("**/sweetalert2.all.min.js", route => route.fulfill({
    status: 200, contentType: "application/javascript",
    body: "window.Swal={fire:async function(){return {isConfirmed:true};}};",
  }));
  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeHidden();
  await page.locator('[data-tab="kpis"]').click();
  await expect(page.locator("#kpiSummary .kpi-card")).toHaveCount(4);

  const theme=await page.evaluate(()=>{
    const root=getComputedStyle(document.documentElement),body=getComputedStyle(document.body);
    const cards=document.querySelectorAll("#kpiSummary .kpi-card");
    const muted=cards[0]?.querySelector(".muted") as HTMLElement|null;
    const mutedStyle=muted?getComputedStyle(muted):null;
    const cardStyle=cards[0]?getComputedStyle(cards[0]):null;
    const rgb=(value:string)=>value.match(/[\d.]+/g)?.slice(0,3).map(Number)||[0,0,0];
    const luminance=(values:number[])=>{
      const channels=values.map(v=>v/255).map(v=>v<=0.04045?v/12.92:Math.pow((v+0.055)/1.055,2));
      return .2126*channels[0]+.7152*channels[1]+.0722*channels[2];
    };
    const contrast=(a:string,b:string)=>{
      const l1=luminance(rgb(a)),l2=luminance(rgb(b));
      return (Math.max(l1,l2)+.05)/(Math.min(l1,l2)+.05);
    };
    const panel=document.querySelector("#supervisorSheetPanel") as HTMLElement;
    return {
      dark:matchMedia("(prefers-color-scheme: dark)").matches,
      reduced:matchMedia("(prefers-reduced-motion: reduce)").matches,
      dir:document.documentElement.dir,
      bg:root.getPropertyValue("--bg").trim(),
      bodyContrast:contrast(body.color,body.backgroundColor),
      mutedContrast:muted&&cardStyle&&mutedStyle?contrast(mutedStyle.color,cardStyle.backgroundColor):0,
      transition:getComputedStyle(panel).transitionDuration,
      surface:root.getPropertyValue("--surface").trim(),
    };
  });
  expect(theme.dark).toBe(true);
  expect(theme.reduced).toBe(true);
  expect(theme.dir).toBe("rtl");
  expect(theme.bg).toBe("#0b1220");
  expect(theme.surface).toBe("#111827");
  expect(theme.bodyContrast).toBeGreaterThanOrEqual(4.5);
  expect(theme.mutedContrast).toBeGreaterThanOrEqual(4.5);
  expect(theme.transition).toBe("0s");

  await page.evaluate(()=>{ if(document.activeElement instanceof HTMLElement)document.activeElement.blur(); });
  let reachedKpiRefresh=false;
  for(let index=0;index<12;index++){
    await page.keyboard.press("Tab");
    if(await page.evaluate(()=>document.activeElement?.id==="refreshKpis")){reachedKpiRefresh=true;break;}
  }
  expect(reachedKpiRefresh).toBe(true);
  const focus=await page.evaluate(()=>{
    const active=document.activeElement as HTMLElement;
    const style=getComputedStyle(active);
    return {id:active.id,outline:style.outlineStyle,width:parseFloat(style.outlineWidth)};
  });
  expect(focus.id).toBe("refreshKpis");
  expect(focus.outline).not.toBe("none");
  expect(focus.width).toBeGreaterThanOrEqual(3);
  const refreshBox=await page.locator("#refreshKpis").boundingBox();
  expect(refreshBox?.height||0).toBeGreaterThanOrEqual(44);
  expect(refreshBox?.width||0).toBeGreaterThanOrEqual(44);
});

test("G16A4 HOTFIX Team tab enables branch-root selects, adds/removes counters, and keeps presence-only UI", async ({ page }) => {
  const pageErrors: string[] = [];
  page.on("pageerror", error => pageErrors.push(error.message));
  await installMockOwnerImportSession(page, true, true);
  await page.route("**/sweetalert2.all.min.js", route => route.fulfill({
    status: 200, contentType: "application/javascript",
    body: "window.Swal={fire:async function(){return {isConfirmed:true};}};",
  }));
  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeHidden();

  await page.evaluate(() => {
    const state=(window as any).__countflowImportMock,db=(window as any).__countflowMockDb;
    const session=state.tables.count_sessions[0],projectId=session.project_id;
    const branch=state.tables.count_locations.find((row:any)=>row.location_type==="branch");
    if(!branch)throw new Error("QA_G16A4H_BRANCH_FIXTURE_MISSING");
    session.site_location_id=null;
    session.branch_location_id=branch.id;
    const accountId="a4600000-0000-4000-8000-000000000250";
    state.tables.count_user_accounts.push({
      user_id:accountId,email:"qa_g16a4h_counter@example.invalid",
      display_name:"عداد G16A4H للإضافة",default_role_id:"mock-counter-role",status:"active",
      application_permissions:["app.counter.access","count.entry.create"],project_assignments:[],
    });
    state.tables.count_presence.push({
      project_id:projectId,session_id:session.id,member_id:"00000000-0000-4000-8000-000000000192",
      device_id:"QA_G16A4H_PRESENCE_DEVICE",presence_state:"online",
      last_seen_at:new Date().toISOString(),current_location_id:null,
    });
    state.tables.count_devices.push({
      id:"QA_G16A4H_DEVICE_ROW",project_id:projectId,
      member_id:"00000000-0000-4000-8000-000000000192",
      device_id:"QA_G16A4H_PRESENCE_DEVICE",device_label:"QA legacy device",
      platform:"web",app_version:"qa",status:"active",last_seen_at:new Date().toISOString(),
    });
    state.teamTabReads=[];
    state.teamTabRpcCalls=[];
    state.trackTeamReads=false;
    const originalFrom=db.from.bind(db);
    db.from=(table:string)=>{
      if(state.trackTeamReads)state.teamTabReads.push(table);
      return originalFrom(table);
    };
    const originalRpc=db.rpc.bind(db);
    db.rpc=async(name:string,args:any)=>{
      if(["count_assign_member_to_location","count_mission_team_remove"].includes(name))state.teamTabRpcCalls.push({name,args});
      if(name==="count_assign_member_to_location"){
        const target=state.tables.count_sessions.find((row:any)=>row.id===args.p_session_id);
        const candidate=state.tables.count_user_accounts.find((row:any)=>row.user_id===args.p_user_id);
        if(!target||!candidate||candidate.status!=="active")return {data:null,error:{message:"ACTIVE_COUNTER_REQUIRED"}};
        const memberId="a4600000-0000-4000-8000-000000000251",assignmentId="a4600000-0000-4000-8000-000000000252";
        state.tables.count_members.push({
          id:memberId,user_id:candidate.user_id,project_id:projectId,
          display_name:candidate.display_name,username:candidate.email,
          role:"counter",role_id:"mock-counter-role",status:"active",
        });
        state.tables.count_assignments.push({
          id:assignmentId,project_id:projectId,session_id:target.id,
          member_id:memberId,location_id:args.p_location_id,status:"assigned",assigned_at:new Date().toISOString(),
        });
        state.rpcCalls.push({name,args});
        return {data:{session_id:target.id,project_id:projectId,member_id:memberId,
          user_id:candidate.user_id,assignment_id:assignmentId,location_id:args.p_location_id,
          location_assignment_saved:true,status:"assigned"},error:null};
      }
      if(name==="count_mission_team_remove"){
        const target=state.tables.count_sessions.find((row:any)=>row.id===args.p_session_id);
        const assignment=state.tables.count_assignments.find((row:any)=>
          row.session_id===args.p_session_id&&row.member_id===args.p_member_id
          &&["assigned","active"].includes(row.status));
        if(!target||!assignment)return {data:null,error:{message:"MISSION_MEMBER_ASSIGNMENT_NOT_FOUND"}};
        assignment.status="paused";
        const historyTeamId="QA_G16A4H_HISTORY_TEAM";
        const historyLinkId="QA_G16A4H_HISTORY_LINK";
        if(!state.tables.count_teams.some((row:any)=>row.id===historyTeamId)){
          state.tables.count_teams.push({id:historyTeamId,project_id:projectId,
            code:"QA_G16A4H_HISTORY",name:"QA_G16A4H History",
            description:"[countflow:auto-assignment-history] QA_G16A4H",status:"archived"});
        }
        if(!state.tables.count_session_teams.some((row:any)=>row.id===historyLinkId)){
          state.tables.count_session_teams.push({id:historyLinkId,project_id:projectId,
            session_id:target.id,team_id:historyTeamId,status:"active"});
        }
        state.tables.count_session_team_members.push({
          id:"QA_G16A4H_SNAPSHOT",project_id:projectId,session_team_id:historyLinkId,
          member_id:args.p_member_id,assignment_id:assignment.id,
          assignment_origin:"preexisting",status:"removed",removed_at:new Date().toISOString(),
        });
        state.rpcCalls.push({name,args});
        return {data:{session_id:target.id,member_id:args.p_member_id,
          removed_assignments:1,team_snapshots_removed:1,assignment_status:"paused"},error:null};
      }
      return originalRpc(name,args);
    };
  });

  await page.evaluate(() => { (window as any).__countflowImportMock.trackTeamReads=true; });
  await page.locator('[data-tab="team"]').click();
  await expect(page.locator("#assignMember")).toBeEnabled();
  await expect(page.locator("#assignMember option[value='a4600000-0000-4000-8000-000000000250']")).toHaveCount(1);
  await expect(page.locator("#assignLocation")).toBeEnabled();
  await expect(page.locator("#assignLocation option[value='00000000-0000-4000-8000-000000000185']")).toHaveCount(1);
  await expect(page.locator("#assignLocation option[value='00000000-0000-4000-8000-000000000186']")).toHaveCount(0);
  await expect(page.locator("#assignLocation option[value='00000000-0000-4000-8000-000000000188']")).toHaveCount(0);
  await expect(page.locator("#assignLocation option[value='00000000-0000-4000-8000-000000000181']")).toHaveCount(0);
  const teamSectionReads=await page.evaluate(()=>{
    const state=(window as any).__countflowImportMock;
    state.trackTeamReads=false;
    return state.teamTabReads.slice();
  });
  expect(teamSectionReads).not.toContain("count_devices");

  await page.locator("#assignLocation").selectOption("00000000-0000-4000-8000-000000000185");
  await page.locator("#assignMember").selectOption("a4600000-0000-4000-8000-000000000250");
  await expect(page.locator("#assignTask")).toBeEnabled();
  await page.locator("#assignTask").click();
  const addedCard=page.locator('#membersList [data-assigned-member="a4600000-0000-4000-8000-000000000251"]');
  await expect(addedCard).toBeVisible();
  await expect(addedCard).toContainText("عداد G16A4H للإضافة");
  await addedCard.locator("[data-team-remove]").click();
  await expect(page.locator("#membersList [data-assigned-member='a4600000-0000-4000-8000-000000000251']")).toHaveCount(0);
  await expect(page.locator("#teamHistoryList")).toContainText("مزال من العملية");
  await page.locator("#teamDiagnostics > summary").click();
  await expect(page.locator("#teamPulse")).toContainText("حضور الفريق");
  await expect(page.locator("#teamPulse")).toContainText("علي العداد");
  await expect(page.locator("#teamPulse")).toContainText("متصل");
  await expect(page.locator("#teamPulse")).toContainText("آخر ظهور");
  await expect(page.locator("#teamPulse")).not.toContainText(/الأجهزة|جهاز|المزامنة|طابور/);
  await expect(page.locator("#teamPulse [data-team-device]")).toHaveCount(0);

  const state=await page.evaluate((reads:string[])=>({
    calls:(window as any).__countflowImportMock.teamTabRpcCalls,
    reads,
    assignment:(window as any).__countflowImportMock.tables.count_assignments.find((row:any)=>row.id==="a4600000-0000-4000-8000-000000000252"),
    snapshot:(window as any).__countflowImportMock.tables.count_session_team_members.find((row:any)=>row.id==="QA_G16A4H_SNAPSHOT"),
    roster:(window as any).__countflowImportMock.tables.count_members.find((row:any)=>row.id==="a4600000-0000-4000-8000-000000000251"),
  }),teamSectionReads);
  expect(state.calls.map((call:any)=>call.name)).toContain("count_assign_member_to_location");
  expect(state.calls.find((call:any)=>call.name==="count_assign_member_to_location")?.args.p_location_id).toBe("00000000-0000-4000-8000-000000000185");
  expect(state.calls.map((call:any)=>call.name)).toContain("count_mission_team_remove");
  expect(state.reads).not.toContain("count_devices");
  expect(state.assignment?.status).toBe("paused");
  expect(state.snapshot?.status).toBe("removed");
  expect(state.snapshot?.removed_at).toBeTruthy();
  expect(state.roster?.status).toBe("active");
  expect(pageErrors).toEqual([]);
});

test("Supervisor Today Team modal reports an empty platform candidate source distinctly", async ({ page }) => {
  await installMockOwnerImportSession(page, true, true);
  await page.route("**/sweetalert2.all.min.js", route => route.fulfill({
    status: 200,
    contentType: "application/javascript",
    body: 'window.Swal={_root:null,fire:async function(options){if(options&&options.html){const shell=document.createElement("div");shell.id="qa-swal-shell";shell.style.cssText="position:fixed;inset:8%;z-index:10000;background:white;padding:16px";const html=document.createElement("div");html.className="swal2-html-container";html.innerHTML=options.html;shell.appendChild(html);document.body.appendChild(shell);window.Swal._root=html;if(options.didOpen)await options.didOpen();}return {isConfirmed:true};},getHtmlContainer:function(){return window.Swal._root;}};',
  }));
  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeHidden();
  await page.locator("#todayOperations [data-open-session]").click();
  await expect(page.locator("#tab-today")).toBeVisible();
  await page.evaluate(()=>{
    const db=(window as any).__countflowMockDb,original=db.rpc.bind(db);
    db.rpc=async(name:string,args:any)=>{
      if(name==="count_mission_team_candidates")return {data:[],error:null};
      if(name==="count_mission_team_candidate_search")return {data:[],error:null};
      return original(name,args);
    };
  });
  await page.locator("#todayOperations [data-open-mission-team]").click();
  await expect(page.locator("#missionTeamDialog")).toBeVisible();
  await expect(page.locator("#supervisorSheet")).toBeVisible();
  await expect(page.locator("#supervisorSheetPanel")).toHaveAttribute("aria-modal","true");
  await expect(page.locator("#supervisorSheetTitle")).toHaveText("فريق العملية");
  await expect(page.locator("#missionTeamSearchFeedback")).toHaveText("لا يوجد عدادات متاحون في النظام");
  await expect(page.locator("#missionTeamSearch")).toBeDisabled();
  await expect(page.locator("#missionTeamCandidate option")).toHaveCount(1);
  expect(await page.evaluate(()=>document.activeElement?.closest("#supervisorSheet")!==null)).toBe(true);
  await page.locator("#supervisorSheetHandle").evaluate(element=>{
    const start=new Event("touchstart",{bubbles:true});Object.defineProperty(start,"touches",{value:[{clientY:220}]});element.dispatchEvent(start);
    const end=new Event("touchend",{bubbles:true});Object.defineProperty(end,"changedTouches",{value:[{clientY:120}]});element.dispatchEvent(end);
  });
  await expect(page.locator("#supervisorSheetPanel")).toHaveClass(/is-expanded/);
  await page.locator("#supervisorSheetHandle").evaluate(element=>{
    const start=new Event("touchstart",{bubbles:true});Object.defineProperty(start,"touches",{value:[{clientY:120}]});element.dispatchEvent(start);
    const end=new Event("touchend",{bubbles:true});Object.defineProperty(end,"changedTouches",{value:[{clientY:230}]});element.dispatchEvent(end);
  });
  await expect(page.locator("#supervisorSheetPanel")).not.toHaveClass(/is-expanded/);
  await page.locator("#supervisorSheetHandle").evaluate(element=>{
    const start=new Event("touchstart",{bubbles:true});Object.defineProperty(start,"touches",{value:[{clientY:120}]});element.dispatchEvent(start);
    const end=new Event("touchend",{bubbles:true});Object.defineProperty(end,"changedTouches",{value:[{clientY:230}]});element.dispatchEvent(end);
  });
  await expect(page.locator("#supervisorSheet")).toBeHidden();
  await expect(page.locator("#todayOperations [data-open-mission-team]")).toBeFocused();
});

test("Supervisor mission team preserves history and displays telemetry without a device approval gate", async ({ page }) => {
  const pageErrors: string[] = [];
  page.on("pageerror", error => pageErrors.push(error.message));
  await installMockOwnerImportSession(page, true, true);
  await page.route("**/sweetalert2.all.min.js", route => route.fulfill({
    status: 200,
    contentType: "application/javascript",
    body: 'window.Swal={_root:null,fire:async function(options){if(options&&options.html){const shell=document.createElement("div");shell.id="qa-swal-shell";shell.style.cssText="position:fixed;inset:8%;z-index:10000;background:white;border:1px solid #aaa;border-radius:12px;padding:16px;overflow:auto";const html=document.createElement("div");html.className="swal2-html-container";html.innerHTML=options.html;shell.appendChild(html);if(options.showCancelButton){const close=document.createElement("button");close.id="qa-swal-close";close.type="button";close.textContent=options.cancelButtonText||"إغلاق";close.onclick=()=>{shell.remove();window.Swal._root=null;};shell.appendChild(close);}document.body.appendChild(shell);window.Swal._root=html;if(options.didOpen)await options.didOpen();}return {isConfirmed:true,value:"QA_G16A waiver reason longer than ten characters"};},getHtmlContainer:function(){return window.Swal._root;},isVisible:function(){return !!window.Swal._root;},close:function(){document.getElementById("qa-swal-shell")?.remove();window.Swal._root=null;}};',
  }));
  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeHidden();
  await page.locator("#todayOperations [data-open-session]").click();
  await expect(page.locator("#tab-today")).toBeVisible();
  await expect(page.locator('[data-tab="today"]')).toHaveAttribute("aria-selected", "true");
  await expect(page.locator("#refreshToday")).toBeVisible();

  await page.evaluate(() => {
    const state=(window as any).__countflowImportMock,db=(window as any).__countflowMockDb;
    const session=state.tables.count_sessions[0],projectId=session.project_id;
    const primary=state.tables.count_members.find((row:any)=>row.id==="00000000-0000-4000-8000-000000000192");
    if(!state.tables.count_user_accounts.some((account:any)=>account.user_id===primary.user_id))state.tables.count_user_accounts.push({user_id:primary.user_id,email:"qa-primary-counter@example.invalid",display_name:primary.display_name,default_role_id:"mock-counter-role",status:"active",project_assignments:[]});
    const siteId=session.site_location_id,now=Date.now();
    const historyUser="QA_G15_HISTORY_USER",historyMember="QA_G15_HISTORY_MEMBER";
    const nullHistoryUser="QA_G15_NULL_HISTORY_USER",nullHistoryMember="QA_G15_NULL_HISTORY_MEMBER";
    const newUser="QA_G15_NEW_USER";
    state.tables.count_user_accounts.push(
      {user_id:historyUser,email:"qa-g15-history@example.invalid",display_name:"عداد له تاريخ موقوف",default_role_id:"mock-counter-role",status:"active",project_assignments:[]},
      {user_id:nullHistoryUser,email:"qa-g15-null-history@example.invalid",display_name:"عداد بسجل شامل موقوف",default_role_id:"mock-counter-role",status:"active",project_assignments:[]},
      {user_id:newUser,email:"qa-g15-new@example.invalid",display_name:"محمود البديل",default_role_id:"mock-counter-role",status:"active",project_assignments:[]},
    );
    state.tables.count_members.push(
      {id:historyMember,user_id:historyUser,project_id:projectId,display_name:"عداد له تاريخ موقوف",username:"qa-g15-history",role:"counter",role_id:"mock-counter-role",status:"active"},
      {id:nullHistoryMember,user_id:nullHistoryUser,project_id:projectId,display_name:"عداد بسجل شامل موقوف",username:"qa-g15-null-history",role:"counter",role_id:"mock-counter-role",status:"active"},
    );
    state.tables.count_assignments.push(
      {id:"QA_G15_PAUSED_HISTORY",project_id:projectId,session_id:session.id,member_id:historyMember,
        location_id:siteId,status:"paused",assigned_at:new Date(now-600000).toISOString()},
      {id:"QA_G15_PAUSED_NULL_HISTORY",project_id:projectId,session_id:session.id,member_id:nullHistoryMember,
        location_id:null,status:"paused",assigned_at:new Date(now-600000).toISOString()},
    );
    // Over 200 distinct assigned counters force member-id filters into bounded batches.
    for(let index=0;index<205;index++){
      const serial=String(index+1).padStart(3,"0"),userId="QA_G15_SCALE_USER_"+serial,memberId="QA_G15_SCALE_MEMBER_"+serial;
      const displayName="عداد نطاق "+serial;
      state.tables.count_members.push({
        id:memberId,user_id:userId,project_id:projectId,display_name:displayName,
        username:"qa-g15-scale-"+serial,role:"counter",role_id:"mock-counter-role",status:"active",
      });
      state.tables.count_user_accounts.push({
        user_id:userId,email:"qa-g15-scale-"+serial+"@example.invalid",display_name:displayName,
        default_role_id:"mock-counter-role",status:"active",application_permissions:["app.counter.access","count.entry.create"],
        project_assignments:[{project_id:projectId,membership_status:"active",membership_role_id:"mock-counter-role",
          membership_role_key:"counter",application_permissions:["app.counter.access","count.entry.create"]}],
      });
      state.tables.count_assignments.push({
        id:"QA_G15_SCALE_ASSIGNMENT_"+serial,project_id:projectId,session_id:session.id,
        member_id:memberId,location_id:siteId,status:"assigned",assigned_at:new Date(now-300000+index).toISOString(),
      });
    }
    const presence=(deviceId:string,pending:number,reportedAge:number)=>{
      const reported=new Date(now-reportedAge).toISOString();
      return {project_id:projectId,session_id:session.id,member_id:primary.id,device_id:deviceId,
        presence_state:"online",current_location_id:siteId,last_seen_at:new Date(now-10000).toISOString(),
        pending_queue_count:pending,pending_queue_digest:pending?"qa-digest":null,
        queue_reported_at:reported,queue_resolution:null};
    };
    state.tables.count_presence=[
      presence("QA_DEVICE_PENDING",3,10000),
      presence("QA_DEVICE_CLEAR",0,5000),
      presence("QA_DEVICE_STALE",2,180000),
    ];
    state.tables.count_devices=[
      {id:"QA_DEVICE_ROW_PENDING",project_id:projectId,member_id:primary.id,device_id:"QA_DEVICE_PENDING",device_label:"جهاز عليه طابور",platform:"android",app_version:"qa",status:"pending",last_seen_at:new Date(now-10000).toISOString()},
      {id:"QA_DEVICE_ROW_CLEAR",project_id:projectId,member_id:primary.id,device_id:"QA_DEVICE_CLEAR",device_label:"جهاز متزامن",platform:"ios",app_version:"qa",status:"active",last_seen_at:new Date(now-5000).toISOString()},
      {id:"QA_DEVICE_ROW_STALE",project_id:projectId,member_id:primary.id,device_id:"QA_DEVICE_STALE",device_label:"جهاز تقريره متأخر",platform:"web",app_version:"qa",status:"active",last_seen_at:new Date(now-10000).toISOString()},
    ];
    // Exceed the previous 200-device and 500-presence limits to prove full pagination.
    for(let index=0;index<502;index++){
      const suffix=String(index+1).padStart(3,"0"),deviceId="QA_DEVICE_EXTRA_"+suffix,seenAt=new Date(now-10000).toISOString();
      state.tables.count_presence.push(presence(deviceId,1,10000));
      state.tables.count_devices.push({
        id:"QA_DEVICE_ROW_EXTRA_"+suffix,project_id:projectId,member_id:primary.id,device_id:deviceId,
        device_label:"جهاز إضافي "+suffix,platform:"web",app_version:"qa",status:"active",last_seen_at:seenAt,
      });
    }
    state.teamSearchCalls=[];
    const availableTeamCandidates=(sessionId:string)=>{
      const sessionTeamIds=new Set(state.tables.count_session_teams.filter((team:any)=>team.session_id===sessionId).map((team:any)=>team.id));
      const removedMembers=new Set(state.tables.count_session_team_members.filter((snapshot:any)=>sessionTeamIds.has(snapshot.session_team_id)&&snapshot.status==="removed").map((snapshot:any)=>snapshot.member_id));
      const blocked=new Set(state.tables.count_assignments
        .filter((a:any)=>a.session_id===sessionId&&(["assigned","active","done"].includes(a.status)||(a.status==="paused"&&a.location_id!==null&&a.location_id!==undefined)||removedMembers.has(a.member_id)))
        .map((a:any)=>state.tables.count_members.find((m:any)=>m.id===a.member_id)?.user_id).filter(Boolean));
      return state.tables.count_user_accounts.filter((account:any)=>
        account.status==="active"&&account.default_role_id==="mock-counter-role"&&!blocked.has(account.user_id)
      ).map((account:any)=>({user_id:account.user_id,display_name:account.display_name}));
    };
    const originalRpc=db.rpc.bind(db);
    db.rpc=async(name:string,args:any)=>{
      if(name==="count_mission_team_candidates"){
        return {data:availableTeamCandidates(args.p_session_id),error:null};
      }
      if(name==="count_mission_team_candidate_search"){
        const term=String(args.p_search||"").trim().toLowerCase();
        state.teamSearchCalls.push(term);
        const available=availableTeamCandidates(args.p_session_id);
        const results=available.filter((candidate:any)=>{
          const account=state.tables.count_user_accounts.find((row:any)=>row.user_id===candidate.user_id);
          const membership=state.tables.count_members.find((row:any)=>
            row.user_id===candidate.user_id&&row.project_id===projectId
          );
          return String(candidate.display_name||"").toLowerCase().includes(term)
            ||String(account?.email||"").toLowerCase().includes(term)
            ||String(membership?.username||"").toLowerCase().includes(term);
        });
        return {data:results,error:null};
      }
      if(name==="count_mission_team_remove"){
        const target=state.tables.count_members.find((m:any)=>m.id===args.p_member_id);
        if(!target||target.project_id!==projectId)return {data:null,error:{message:"MISSION_MEMBER_NOT_FOUND"}};
        const removed=state.tables.count_assignments.filter((a:any)=>a.session_id===args.p_session_id&&a.member_id===args.p_member_id&&["assigned","active"].includes(a.status));
        for(const row of removed)row.status="paused";
        let team=state.tables.count_session_teams.find((item:any)=>item.session_id===args.p_session_id&&item.project_id===projectId&&item.status==="active");
        if(!team){
          team={id:"QA_G16A4_REMOVE_LINK_"+args.p_session_id,project_id:projectId,session_id:args.p_session_id,team_id:"QA_G16A4_REMOVE_TEAM",status:"active"};
          state.tables.count_session_teams.push(team);
        }
        for(const assignment of removed){
          let snapshot=state.tables.count_session_team_members.find((x:any)=>x.session_team_id===team.id&&x.member_id===args.p_member_id);
          if(!snapshot){
            snapshot={id:"QA_G16A4_REMOVE_SNAPSHOT_"+args.p_member_id,project_id:projectId,session_team_id:team.id,member_id:args.p_member_id,assignment_id:assignment.id,assignment_origin:"preexisting",status:"assigned",removed_at:null};
            state.tables.count_session_team_members.push(snapshot);
          }
          snapshot.assignment_id=assignment.id;snapshot.status="removed";snapshot.removed_at=new Date().toISOString();
        }
        state.rpcCalls.push({name,args});
        return {data:{session_id:args.p_session_id,member_id:args.p_member_id,removed_assignments:removed.length,assignment_status:"paused",count_entries_preserved:true},error:null};
      }
      if(name==="count_mission_team_add"){
        const targetSession=state.tables.count_sessions.find((s:any)=>s.id===args.p_session_id);
        const account=state.tables.count_user_accounts.find((a:any)=>a.user_id===args.p_user_id);
        if(!targetSession||!account||account.status!=="active")return {data:null,error:{message:"ACTIVE_COUNTER_REQUIRED"}};
        let member=state.tables.count_members.find((m:any)=>m.user_id===args.p_user_id&&m.project_id===projectId);
        if(!member){
          member={id:"QA_G15_ADDED_MEMBER",user_id:args.p_user_id,project_id:projectId,display_name:account.display_name,username:account.email,role:"counter",role_id:"mock-counter-role",status:"active"};
          state.tables.count_members.push(member);
        }else if(member.status==="paused")member.status="active";
        let assignment=state.tables.count_assignments.find((row:any)=>row.session_id===args.p_session_id&&row.member_id===member.id&&(row.location_id||null)===null);
        if(assignment){
          if(assignment.status!=="paused")return {data:null,error:{message:"COUNTER_ALREADY_ASSIGNED"}};
          assignment.status="assigned";assignment.assigned_at=new Date().toISOString();
        }else{
          assignment={id:"QA_G15_ADDED_ASSIGNMENT",project_id:projectId,session_id:args.p_session_id,member_id:member.id,location_id:null,status:"assigned",assigned_at:new Date().toISOString()};
          state.tables.count_assignments.push(assignment);
        }
        state.rpcCalls.push({name,args});
        return {data:{session_id:args.p_session_id,project_id:projectId,member_id:member.id,user_id:args.p_user_id,assignment_id:assignment.id,status:"assigned",project_membership_created:true},error:null};
      }
      return originalRpc(name,args);
    };
  });

  // Reselect after the large fixture is installed; Today must remain selected.
  await page.locator("#todayOperations [data-open-session]").click();
  await expect(page.locator("#tab-today")).toBeVisible();
  await expect(page.locator('[data-tab="today"]')).toHaveAttribute("aria-selected", "true");
  await page.locator('[data-tab="operations"]').click();
  await expect(page.locator("#tab-operations")).toBeVisible();
  await page.locator("#operationMonitorDisclosure > summary").click();
  await page.locator("#operationMonitorSummary .monitor-diagnostics > summary").click();
  const operationMonitorText=await page.locator("#operationMonitorSummary").innerText();
  const normalizedMonitorText=operationMonitorText.replace(/[٠-٩]/g,digit=>String("٠١٢٣٤٥٦٧٨٩".indexOf(digit)));
  expect(normalizedMonitorText).toContain("507");
  expect(normalizedMonitorText).toContain("504");
  await page.locator('[data-tab="today"]').click();
  await expect(page.locator("#tab-today")).toBeVisible();
  await page.locator("#todayOperations [data-open-mission-team]").click();
  await expect(page.locator("#missionTeamDialog")).toBeVisible();
  const primaryRow=page.locator('[data-mission-member-row="00000000-0000-4000-8000-000000000192"]');
  await primaryRow.locator("[data-request-mission-remove]").click();
  await primaryRow.locator("[data-confirm-mission-remove]").click();
  await expect(page.locator("#missionTeamDialog [data-mission-member-row=\"00000000-0000-4000-8000-000000000192\"]")).toHaveCount(0);
  const candidates=page.locator("#missionTeamCandidate option");
  const searchFeedback=page.locator("#missionTeamSearchFeedback");
  const waitForTeamSearch=async(term:string)=>{
    await page.waitForFunction((expected:string)=>{
      const state=(window as any).__countflowImportMock;
      return Array.isArray(state?.teamSearchCalls)&&state.teamSearchCalls.includes(expected);
    },term);
  };
  await page.locator("#missionTeamSearch").fill("عداد له تاريخ موقوف");
  await waitForTeamSearch("عداد له تاريخ موقوف");
  await expect(searchFeedback).toHaveText("لا يوجد عدادات متاحون مطابقون");
  await expect(candidates.filter({hasText:"عداد له تاريخ موقوف"})).toHaveCount(0);
  await page.locator("#missionTeamSearch").fill("qa-g15-null-history");
  await waitForTeamSearch("qa-g15-null-history");
  await expect(searchFeedback).toHaveText("");
  await expect(candidates.filter({hasText:"عداد بسجل شامل موقوف"})).toHaveCount(1);
  await page.locator("#missionTeamCandidate").selectOption("QA_G15_NULL_HISTORY_USER");
  await page.locator("[data-request-mission-add]").click();
  await page.locator("[data-confirm-mission-add]").click();
  await expect(page.locator("#missionTeamDialog")).toContainText("عداد بسجل شامل موقوف");
  await page.locator("#missionTeamSearch").fill("محمود البديل");
  await waitForTeamSearch("محمود البديل");
  await expect(searchFeedback).toHaveText("");
  await expect(candidates.filter({hasText:"محمود البديل"})).toHaveCount(1);
  await page.locator("#missionTeamSearch").fill("qa-g15-new@example.invalid");
  await waitForTeamSearch("qa-g15-new@example.invalid");
  await expect(searchFeedback).toHaveText("");
  await expect(candidates.filter({hasText:"محمود البديل"})).toHaveCount(1);
  await page.locator("#missionTeamCandidate").selectOption("QA_G15_NEW_USER");
  await page.locator("[data-request-mission-add]").click();
  await page.locator("[data-confirm-mission-add]").click();
  await expect(page.locator("#missionTeamDialog")).toContainText("محمود البديل");
  await page.locator("#closeSupervisorSheet").click();

  const lifecycle=await page.evaluate(()=>({
    calls:(window as any).__countflowImportMock.rpcCalls.filter((call:any)=>["count_mission_team_remove","count_mission_team_add"].includes(call.name)),
    searchCalls:(window as any).__countflowImportMock.teamSearchCalls,
    assignments:(window as any).__countflowImportMock.tables.count_assignments,
    members:(window as any).__countflowImportMock.tables.count_members,
    accounts:(window as any).__countflowImportMock.tables.count_user_accounts,
    entries:(window as any).__countflowImportMock.tables.count_entries,
  }));
  expect(lifecycle.calls.map((call:any)=>call.name)).toEqual(["count_mission_team_remove","count_mission_team_add","count_mission_team_add"]);
  expect(lifecycle.searchCalls).toEqual([
    "عداد له تاريخ موقوف","qa-g15-null-history","محمود البديل","qa-g15-new@example.invalid"
  ]);
  expect(lifecycle.assignments.find((row:any)=>row.id==="QA_ASSIGNMENT_1")?.status).toBe("paused");
  expect(lifecycle.assignments.find((row:any)=>row.id==="QA_G15_PAUSED_HISTORY")?.status).toBe("paused");
  expect(lifecycle.assignments.find((row:any)=>row.id==="QA_G15_PAUSED_NULL_HISTORY")?.status).toBe("assigned");
  expect(lifecycle.assignments.filter((row:any)=>row.member_id==="QA_G15_NULL_HISTORY_MEMBER"&&row.session_id==="00000000-0000-4000-8000-000000000141")).toHaveLength(1);
  expect(lifecycle.assignments.find((row:any)=>row.id==="QA_G15_ADDED_ASSIGNMENT")?.status).toBe("assigned");
  expect(lifecycle.members.find((row:any)=>row.id==="00000000-0000-4000-8000-000000000192")?.status).toBe("active");
  expect(lifecycle.members.find((row:any)=>row.id==="QA_G15_NULL_HISTORY_MEMBER")?.status).toBe("active");
  expect(lifecycle.accounts.find((row:any)=>row.user_id==="00000000-0000-4000-8000-000000000193")?.status).toBe("active");
  expect(lifecycle.accounts.find((row:any)=>row.user_id==="QA_G15_NULL_HISTORY_USER")?.status).toBe("active");
  expect(lifecycle.entries).toHaveLength(1);
  expect(lifecycle.entries[0].id).toBe("QA_ENTRY_KEEP_1");

  await page.locator('[data-tab="team"]').click();
  await expect(page.locator("#membersList")).toContainText("عداد نطاق 205");
  await page.locator("#teamDiagnostics > summary").click();
  await expect(page.locator("#teamPulse")).toContainText("حضور الفريق");
  await expect(page.locator("#teamPulse")).toContainText("آخر ظهور");
  await expect(page.locator("#teamPulse")).not.toContainText(/الأجهزة|جهاز|المزامنة|طابور|عملية معلقة/);
  await expect(page.locator("#teamPulse [data-team-device]")).toHaveCount(0);
  await expect(page.locator('[data-device-approve]')).toHaveCount(0);
  await expect(page.locator('[data-device-waive]')).toHaveCount(0);
  const deviceTelemetry=await page.evaluate(()=>{
    const state=(window as any).__countflowImportMock;
    return {
      pendingDevice:state.tables.count_devices.find((row:any)=>row.id==="QA_DEVICE_ROW_PENDING"),
      pendingPresence:state.tables.count_presence.find((row:any)=>row.device_id==="QA_DEVICE_PENDING"),
      supervisorDeviceActions:state.rpcCalls.filter((call:any)=>[
        "count_supervisor_set_device_status","count_waive_device_queue"
      ].includes(call.name)),
    };
  });
  expect(deviceTelemetry.pendingDevice?.status).toBe("pending");
  expect(deviceTelemetry.pendingPresence?.pending_queue_count).toBe(3);
  expect(deviceTelemetry.pendingPresence?.queue_resolution).toBeNull();
  expect(deviceTelemetry.supervisorDeviceActions).toHaveLength(0);
  expect(pageErrors).toEqual([]);
});

test("Supervisor product variance opens all locations with effective counts, variances and product image", async ({ page }) => {
  await installMockOwnerImportSession(page, true, true, false, false, true);
  await page.goto("/Countflow-supervisor.html");
  const varianceDiagnostics: string[] = [];
  page.on("console", async message => {
    if (message.type() === "warning" && message.text().includes("product variance detail failed")) {
      const args = await Promise.all(message.args().map(async argument => {
        try {
          return await argument.evaluate((value: any) => value instanceof Error
            ? { name: value.name, message: value.message, stack: value.stack }
            : value);
        } catch { return argument.jsonValue().catch(() => null); }
      }));
      varianceDiagnostics.push(JSON.stringify(args));
    }
  });
  page.on("pageerror", error => varianceDiagnostics.push(error.stack || error.message));
  await expect(page.locator("#login")).toBeHidden();
  await page.evaluate(async () => {
    const state = (window as any).__countflowImportMock;
    const db = (window as any).__countflowMockDb;
    const project = state.tables.count_projects[0];
    const session = state.tables.count_sessions[0];
    const firstShelf = state.tables.count_locations.find((row: any) => row.code === "QA-SHELF-01");
    const secondShelf = state.tables.count_locations.find((row: any) => row.id === "QA_VARIANCE_SHELF_2");
    if (!firstShelf || !secondShelf) throw new Error("QA location fixtures must exist before supervisor bootstrap");
    const productId = "QA_VARIANCE_PRODUCT_MULTI_LOCATION";
    state.tables.count_products = [{
      id: productId, project_id: project.id, sku: "QA-COCA-400", barcode: "QA-COCA-BC",
      name: "كوكاكولا 400 مل", category: "مشروبات", base_unit: "قطعة",
      image_url: project.id + "/products/qa-coca.jpg", catalog_product_id: null, is_active: true,
    }];
    state.tables.count_entries = [{
      id: "QA_VARIANCE_ENTRY_A", project_id: project.id, session_id: session.id,
      product_id: productId, location_id: firstShelf.id, base_quantity: 30,
      counted_at: "2026-12-19T08:00:00.000Z", recount_task_id: null,
    }, {
      id: "QA_VARIANCE_ENTRY_B", project_id: project.id, session_id: session.id,
      product_id: productId, location_id: secondShelf.id, base_quantity: 20,
      counted_at: "2026-12-19T08:05:00.000Z", recount_task_id: null,
    }];
    state.tables.count_expected_balances = [{
      id: "QA_VARIANCE_EXPECTED_A", project_id: project.id, session_id: session.id,
      product_id: productId, location_id: firstShelf.id, expected_quantity: 40, unit: "قطعة",
    }, {
      id: "QA_VARIANCE_EXPECTED_B", project_id: project.id, session_id: session.id,
      product_id: productId, location_id: secondShelf.id, expected_quantity: 30, unit: "قطعة",
    }];
    state.tables.count_recount_tasks = [];
    const originalRpc = db.rpc.bind(db.rpc);
    db.rpc = async (name: string, args: any) => {
      if (name === "count_session_heatmap") return { data: {
        expected_positions_total: 2, counted_positions_total: 2, coverage_percent_total: 100,
        locations: [{
          location_id: firstShelf.id, code: firstShelf.code, name: firstShelf.name,
          path: "فرع QA / ماركت QA / رف A1", status: "complete", coverage_percent: 100,
          counted_positions: 1, expected_positions: 1, variance_quantity: -10,
          count_events: 1, last_count_at: "2026-12-19T08:00:00.000Z",
        }],
      }, error: null };
      return originalRpc(name, args);
    };
    const getHost = () => {
      let host = document.getElementById("qa-swal-modal");
      if (!host) {
        host = document.createElement("div");
        host.id = "qa-swal-modal";
        host.style.cssText = "position:fixed;inset:0;z-index:99999;overflow:auto;background:#fff;padding:18px";
        document.body.appendChild(host);
      }
      return host;
    };
    (window as any).Swal = {
      fire: async (options: any) => {
        getHost().innerHTML = options.html || "";
        if (typeof options.didOpen === "function") options.didOpen();
        return { isConfirmed: false };
      },
      showLoading: () => {},
      hideLoading: () => {},
      isVisible: () => !!document.getElementById("qa-swal-modal"),
      update: (options: any) => {
        const host = getHost();
        if (Object.prototype.hasOwnProperty.call(options, "html")) host.innerHTML = options.html || "";
        host.dataset.title = options.title || "";
      },
      close: () => document.getElementById("qa-swal-modal")?.remove(),
    };
  });
  await page.locator("#todayOperations [data-open-session]").click();
  await expect(page.locator("#tab-today")).toBeVisible();
  await expect(page.locator('[data-tab="today"]')).toHaveAttribute("aria-selected", "true");
  await expect(page.locator('[data-heatmap-location="00000000-0000-4000-8000-000000000186"]')).toBeVisible();
  await page.locator('[data-heatmap-location="00000000-0000-4000-8000-000000000186"]').click();
  await expect(page.locator("#qa-swal-modal")).toContainText("كوكاكولا 400 مل");
  await page.locator("#qa-swal-modal [data-product-variance-detail='QA_VARIANCE_PRODUCT_MULTI_LOCATION']").click();
  const varianceTitle = await page.locator("#qa-swal-modal").getAttribute("data-title");
  if (varianceTitle !== "أماكن تواجد الصنف وفروقه") {
    const dialogText = await page.locator("#qa-swal-modal").innerText();
    throw new Error("Supervisor variance detail diagnostic — title: " + varianceTitle + "; dialog: " + dialogText + "; runtime: " + varianceDiagnostics.join(" | "));
  }
  await expect(page.locator("#qa-swal-modal")).toHaveAttribute("data-title", "أماكن تواجد الصنف وفروقه");
  await expect(page.locator("#qa-swal-modal")).toContainText("رف A1");
  await expect(page.locator("#qa-swal-modal")).toContainText("رف A2");
  const totalText = await page.locator("#qa-swal-modal").innerText();
  const latinTotals = totalText
    .replace(/[٠-٩]/g, digit => String("٠١٢٣٤٥٦٧٨٩".indexOf(digit)))
    .replace(/[\u061C\u200E\u200F\u202A-\u202E\u2066-\u2069\uFEFF]/g, "")
    .replace(/٬/g, ",").replace(/٫/g, ".");
  expect(latinTotals).toContain("المتوقع: 70");
  expect(latinTotals).toContain("المعدود: 50");
  expect(latinTotals).toContain("الفرق: -20");
  await expect(page.locator("#qa-swal-modal img[alt='صورة كوكاكولا 400 مل']")).toHaveAttribute("src", "https://example.invalid/signed");
  const totals = await page.evaluate(() => ({
    entries: (window as any).__countflowImportMock.tables.count_entries.length,
    expected: (window as any).__countflowImportMock.tables.count_expected_balances.length,
  }));
  expect(totals).toEqual({ entries: 2, expected: 2 });
});


async function expectCounterToday(page: Page, timeout = 15000) {
  await expect(page.locator("#login")).toBeHidden({ timeout });
  await expect(page.locator("#todayView")).toBeVisible({ timeout });
  await expect(page.locator("#counterWorkbench")).toBeHidden();
  await expect(page.locator("#counterBottomNav")).toBeVisible({ timeout });
  await expect(page.locator("#counterBottomNav button[data-tab]")).toHaveCount(5);
}

async function expectCounterLoggedIn(page: Page, timeout = 15000) {
  await expectCounterToday(page, timeout);
  const openable = page.locator("#todaySections button[data-open-session]:not([disabled])");
  if (await openable.count()) {
    await openable.first().click();
    await expect(page.locator("#counterWorkbench")).toBeVisible({ timeout });
  }
}

async function installMockNoMembershipApp(page: Page, membershipMode: "none" | "error" | "transient-error" = "none", accountRoleAccess = false, accountStatus: "active" | "paused" = "active", accountStatusLookupError = false) {
  await page.route("**/supabase-js@2", route => route.fulfill({
    status: 200,
    contentType: "application/javascript",
    body: "window.supabase={createClient:function(){return window.__countflowNoMembershipDb;}};",
  }));
  await page.route("**/countflow-sw.js", route => route.abort());
  await page.addInitScript((options: { membershipMode: "none" | "error" | "transient-error"; accountRoleAccess: boolean; accountStatus: "active" | "paused"; accountStatusLookupError: boolean }) => {
    const { membershipMode, accountRoleAccess, accountStatus, accountStatusLookupError } = options;
    const user = {
      id: "qa-no-membership-user",
      email: "qa.unlinked@example.invalid",
      email_confirmed_at: "2026-01-01T00:00:00.000Z",
      app_metadata: {}, user_metadata: {},
    };
    let authSession: any = null;
    const state = { signOutCount: 0, sessionActive: false, membershipCalls: [] as string[], accountRoleCalls: [] as string[] };
    const query = (table: string) => {
      const builder: any = {};
      for (const method of [
        "select", "insert", "upsert", "update", "delete", "eq", "neq", "gt", "gte",
        "lt", "lte", "is", "in", "not", "or", "filter", "order", "range", "limit",
        "match", "contains", "overlaps", "textSearch",
      ]) builder[method] = () => builder;
      builder.maybeSingle = async () => ({ data: table === "count_user_accounts" && !accountStatusLookupError ? { status: accountStatus } : null, error: table === "count_user_accounts" && accountStatusLookupError ? { message: "Simulated account status lookup failure" } : null });
      builder.single = async () => ({ data: table === "count_user_accounts" && !accountStatusLookupError ? { status: accountStatus } : null, error: table === "count_user_accounts" && accountStatusLookupError ? { message: "Simulated account status lookup failure" } : null });
      builder.then = (resolve: any, reject: any) => Promise.resolve({ data: [], error: null, count: 0 }).then(resolve, reject);
      return builder;
    };
    const db: any = {
      auth: {
        getSession: async () => ({ data: { session: authSession }, error: null }),
        getUser: async () => ({ data: { user: authSession?.user || null }, error: null }),
        signInWithPassword: async (credentials: any) => {
          const valid = credentials?.email === user.email && credentials?.password === "qa-unlinked-password";
          authSession = valid ? { access_token: "qa-unlinked-token", user } : null;
          state.sessionActive = Boolean(authSession);
          return { data: { user: valid ? user : null, session: authSession }, error: valid ? null : { message: "Invalid login credentials" } };
        },
        signOut: async () => {
          authSession = null;
          state.sessionActive = false;
          state.signOutCount++;
          return { error: null };
        },
        onAuthStateChange: () => ({ data: { subscription: { unsubscribe() {} } } }),
      },
      from: query,
      rpc: async (name: string) => {
        if (name === "count_my_account_app_role") {
          state.accountRoleCalls.push(name);
          return { data: accountRoleAccess, error: null };
        }
        if (name === "count_my_project_app_memberships") {
          state.membershipCalls.push(name);
          if (membershipMode === "error" || (membershipMode === "transient-error" && state.membershipCalls.length === 1)) {
            return { data: null, error: { message: "Simulated membership lookup failure" } };
          }
          if (membershipMode === "transient-error") return { data: [{
            id: "qa-supervisor-membership", project_id: "qa-supervisor-project",
            status: "active", display_name: "مشرف الاستعادة",
          }], error: null };
          return { data: [], error: null };
        }
        return { data: [], error: null };
      },
      realtime: { setAuth: async () => ({}) },
      channel: () => ({ on() { return this; }, subscribe(callback?: any) { callback?.("SUBSCRIBED"); return this; } }),
      removeChannel: async () => ({}),
    };
    (window as any).__countflowNoMembershipDb = db;
    (window as any).__countflowNoMembershipState = state;
  }, { membershipMode, accountRoleAccess, accountStatus, accountStatusLookupError });
}

async function installMockCounterSession(page: Page, seedEntries = 0, membershipMode: "active" | "none" = "active", assignmentMode: "assigned" | "none" | "hierarchical" | "empty-internal" | "operation-wide-fallback" = "assigned", projectVisibility: "visible" | "hidden" = "visible", sessionStatus: "active" | "planned" = "active", deviceStatus: "active" | "pending" | "revoked" = "active", accountStatus: "active" | "paused" = "active") {
  await page.route("**/supabase-js@2", route => route.fulfill({
    status: 200,
    contentType: "application/javascript",
    body: "window.supabase={createClient:function(){return window.__countflowMockDb;}};",
  }));
  await page.route("**/countflow-sw.js", route => route.abort());
  await page.route("https://qa-images.example.invalid/**", route => route.fulfill({ status: 200, contentType: "image/svg+xml", body: "<svg xmlns='http://www.w3.org/2000/svg' width='2' height='2'><rect width='2' height='2' fill='#ddd'/></svg>" }));
  page.on("pageerror", error => console.error("COUNTER_PAGE_ERROR", error.message, error.stack || ""));
  await page.addInitScript(() => {
    window.addEventListener("error", event => {
      const detail = event as ErrorEvent;
      if (detail.message === "Invalid or unexpected token") {
        console.error("COUNTER_SCRIPT_ERROR_LOCATION", JSON.stringify({
          message: detail.message, filename: detail.filename,
          line: detail.lineno, column: detail.colno,
          stack: (detail.error as Error | undefined)?.stack || null,
        }));
      }
    }, true);
    window.addEventListener("unhandledrejection", event => {
      const reason = (event as PromiseRejectionEvent).reason;
      if (reason?.message === "Invalid or unexpected token") {
        console.error("COUNTER_PROMISE_REJECTION", JSON.stringify({
          name: reason.name, message: reason.message, stack: reason.stack || null,
        }));
      }
    }, true);
  });
  page.on("console", message => {
    if (message.type() === "error" && message.text().includes("Invalid or unexpected token")) {
      const location = message.location();
      console.error("COUNTER_BROWSER_CONSOLE_ERROR", JSON.stringify({
        text: message.text(), url: location.url, line: location.lineNumber, column: location.columnNumber,
      }));
    }
  });

  await page.route("**/sweetalert2.all.min.js", route => route.fulfill({
    status: 200,
    contentType: "application/javascript",
    body: `window.Swal={fire:function(options){return new Promise(function(resolve){var container=document.createElement("div");container.className="swal2-container swal2-center swal2-backdrop-show";container.style.cssText="position:fixed;inset:0;display:grid;place-items:center;z-index:1300;pointer-events:auto;visibility:visible;opacity:1";var popup=document.createElement("div");popup.className="swal2-popup swal2-modal swal2-show";popup.style.cssText="display:flex;visibility:visible;opacity:1";var title=document.createElement("h2");title.className="swal2-title";title.textContent=options.title||"";var body=document.createElement("div");body.className="swal2-html-container";body.textContent=options.text||"";var cancel=document.createElement("button");cancel.className="swal2-cancel";cancel.textContent=options.cancelButtonText||"Cancel";var confirm=document.createElement("button");confirm.className="swal2-confirm";confirm.textContent=options.confirmButtonText||"Confirm";function close(isConfirmed){container.remove();resolve({isConfirmed:isConfirmed,isDismissed:!isConfirmed});}cancel.addEventListener("click",function(){close(false);});confirm.addEventListener("click",function(){close(true);});popup.append(title,body,cancel,confirm);container.appendChild(popup);document.body.appendChild(container);});}};`,
  }));
  await page.addInitScript((options: { seedEntries: number; membershipMode: "active" | "none"; assignmentMode: "assigned" | "none" | "hierarchical" | "empty-internal" | "operation-wide-fallback"; projectVisibility: "visible" | "hidden"; sessionStatus: "active" | "planned"; deviceStatus: "active" | "pending" | "revoked"; accountStatus: "active" | "paused" }) => {
    const seedEntries = options.seedEntries;
    const accountStatus = options.accountStatus;
    const membershipMode = options.membershipMode;
    const assignmentMode = options.assignmentMode;
    const projectVisibility = options.projectVisibility;
    const sessionStatus = options.sessionStatus;
    const deviceStatus = options.deviceStatus;
    const user = {
      id: "qa-counter-user",
      email: "qa.counter@example.invalid",
      email_confirmed_at: "2026-01-01T00:00:00.000Z",
      app_metadata: {}, user_metadata: {},
    };
    const project = {
      id: "qa-counter-project", name: "QA Counter Workspace", code: "QA-CF-01",
      status: "active", created_at: "2026-12-05T00:00:00.000Z", updated_at: "2026-12-05T00:00:00.000Z",
    };
    const member = {
      id: "qa-counter-member", user_id: user.id, project_id: project.id, role: "counter",
      status: "active", display_name: "QA Counter", username: "qa-counter",
    };
    const session = {
      id: "qa-counter-session", project_id: project.id, name: "QA Counter Session",
      status: sessionStatus, started_at: sessionStatus === "active" ? "2026-12-05T00:00:00.000Z" : null, created_at: "2026-12-05T00:00:00.000Z",
      planned_start_at: new Date(Date.now()).toISOString(), planned_end_at: null, schedule_timezone: "Africa/Cairo", operation_code: "QA-OP-001", operation_type: "full_inventory", branch_location_id: null, site_location_id: null,
      updated_at: "2026-12-05T00:00:00.000Z", sync_barrier_version: 1,
      queue_barrier_action: null, queue_barrier_run_id: null, queue_barrier_requested_at: null,
      show_expected_quantity: true,
    };
    const site = {
      id: "qa-counter-site", project_id: project.id, name: "QA Main Warehouse",
      code: "QA_SITE_MAIN", location_type: "warehouse", parent_id: null, sort_order: 0,
    };
    const location = {
      id: "qa-counter-location", project_id: project.id, name: "QA Aisle 01",
      code: "QA_LOC_A1", location_type: "shelf", parent_id: site.id, sort_order: 1,
    };
    const secondLocation = {
      id: "qa-counter-location-2", project_id: project.id, name: "QA Aisle 02",
      code: "QA_LOC_A2", location_type: "shelf", parent_id: site.id, sort_order: 2,
    };
    const product = {
      id: "qa-counter-product", project_id: project.id, sku: "QA-SKU-001",
      barcode: "QA_EAN_001", name: "QA Test Item", category: "QA",
      base_unit: "pcs", units: [{ name: "case", factor_to_base: 12, barcode: "QA_CASE_12" }],
      image_url: project.id + "/products/QA_Counter_001.png", catalog_product_id: null, is_active: true,
    };
    const secondProduct = {
      id: "qa-counter-product-2", project_id: project.id, sku: "QA-SKU-002",
      barcode: "QA_EAN_002", name: "QA Test Item 2", category: "QA",
      base_unit: "pcs", units: [{ name: "case", factor_to_base: 10, barcode: "QA_CASE_10" }],
      image_url: project.id + "/products/QA_Counter_002.png", catalog_product_id: null, is_active: true,
    };
    const tables: Record<string, any[]> = {
      count_projects: projectVisibility === "hidden" ? [] : [project], count_sessions: [session], count_members: [member],
      count_user_accounts: [{ user_id: user.id, status: accountStatus }],
      count_locations: [site, location, secondLocation], count_products: [product, secondProduct], count_entries: [],
      count_assignments: assignmentMode === "assigned" ? [
        { id: "qa-assignment-a", project_id: project.id, session_id: session.id, member_id: member.id, location_id: site.id, status: "assigned" },
      ] : [],
      count_recount_tasks: [], count_presence: [],
    };
    for (let index = 0; index < seedEntries; index++) {
      tables.count_entries.push({
        id: "qa-seed-entry-" + (index + 1),
        project_id: project.id, session_id: session.id, member_id: member.id,
        product_id: index % 2 === 0 ? product.id : secondProduct.id, location_id: Math.floor(index / 2) % 2 === 0 ? location.id : secondLocation.id,
        quantity: 1, unit: "case", unit_factor_to_base: index % 2 === 0 ? 12 : 10,
        base_quantity: index % 2 === 0 ? 12 : 10, scan_code: "QA_CASE_12", device_id: "qa-device",
        counted_at: new Date(Date.UTC(2026, 11, 5, 0, 0, index)).toISOString(),
        revision: 1, count_round: 1,
      });
    }
    let assignmentScope:any = assignmentMode==="none"
      ? {has_assignments:false,all_locations:false,location_ids:[]}
      : {has_assignments:true,all_locations:false,location_ids:[site.id]};
    if(assignmentMode==="hierarchical"){
      const assignedDepartment={id:"qa-counter-department",project_id:project.id,parent_id:site.id,location_type:"store",code:"QA_STORE_ASSIGNED",name:"المتجر المسند",sort_order:1};
      const assignedShelf={id:"qa-counter-assigned-shelf",project_id:project.id,parent_id:assignedDepartment.id,location_type:"shelf",code:"QA_SHELF_ASSIGNED",name:"رف داخل القسم المسند",sort_order:1};
      const siblingDepartment={id:"qa-counter-sibling-department",project_id:project.id,parent_id:site.id,location_type:"store",code:"QA_STORE_SIBLING",name:"متجر غير مسند",sort_order:2};
      const siblingShelf={id:"qa-counter-sibling-shelf",project_id:project.id,parent_id:siblingDepartment.id,location_type:"shelf",code:"QA_SHELF_SIBLING",name:"رف خارج الإسناد",sort_order:1};
      session.site_location_id=site.id;
      tables.count_locations=[site,assignedDepartment,assignedShelf,siblingDepartment,siblingShelf];
      tables.count_assignments=[{id:"qa-counter-parent-assignment",project_id:project.id,session_id:session.id,member_id:member.id,location_id:assignedDepartment.id,status:"assigned"}];
      assignmentScope={has_assignments:true,all_locations:false,location_ids:[assignedDepartment.id]};
    }else if(assignmentMode==="empty-internal"){
      session.site_location_id=site.id;
      session.branch_location_id=null;
      tables.count_locations=[site];
      tables.count_assignments=[{id:"qa-counter-assignment-empty",project_id:project.id,session_id:session.id,member_id:member.id,location_id:site.id,status:"assigned"}];
      assignmentScope={has_assignments:true,all_locations:false,location_ids:[site.id]};
    }else if(assignmentMode==="operation-wide-fallback"){
      const operationBranch={...site,id:"qa-counter-operation-branch",name:"QA Operation Branch",code:"QA_OPERATION_BRANCH",location_type:"branch"};
      session.site_location_id=null;
      session.branch_location_id=operationBranch.id;
      tables.count_locations=[operationBranch];
      tables.count_assignments=[{id:"qa-counter-assignment-operation-wide",project_id:project.id,session_id:session.id,member_id:member.id,location_id:null,status:"assigned"}];
      assignmentScope={has_assignments:true,all_locations:true,location_ids:[]};
    }
    const calls: any[] = [];
    const queryCalls: any[] = [];
    let authSession: any = null;
    const authState = { signOutCount: 0, sessionActive: false };
    const createQuery = (table: string) => {
      const filters: Array<{ column: string; op: string; value: any }> = [];
      const orders: Array<{ column: string; ascending: boolean }> = [];
      let limit: number | null = null;
      let range: [number, number] | null = null;
      let countRequested = false;
      let head = false;
      let operation = "select";
      let payload: any = null;
      const run = () => {
        queryCalls.push({ table, filters: filters.map(filter => ({ ...filter })), limit, operation, payload: operation === "insert" ? payload : null });
        let rows = [...(tables[table] || [])];
        for (const filter of filters) {
          rows = rows.filter(row => {
            const value = row[filter.column];
            if (filter.op === "eq") return value === filter.value;
            if (filter.op === "neq") return value !== filter.value;
            if (filter.op === "in") return filter.value.includes(value);
            if (filter.op === "contains") return Array.isArray(value) && filter.value.every((expected: any) =>
              value.some((actual: any) => Object.entries(expected).every(([key, expectedValue]) => actual?.[key] === expectedValue))
            );
            if (filter.op === "or") {
              return String(filter.value).split(",").some(condition => {
                const [column, operation, value] = condition.split(".");
                if (operation === "is" && value === "null") return row[column] === null || row[column] === undefined;
                if (operation === "not" && value === "is") return row[column] !== null && row[column] !== undefined;
                return false;
              });
            }
            if (filter.op === "textSearch") {
              const documentText = [row[filter.column], row.name, row.sku, row.barcode].filter(Boolean).join(" ").toLocaleLowerCase();
              const words = documentText.match(/[\p{L}\p{N}]+/gu) || [];
              const terms = String(filter.value).split("&").map(term => term.replace(/:\*/g, "").replace(/[^\p{L}\p{N}]/gu, "").toLocaleLowerCase()).filter(Boolean);
              return terms.every(term => words.some(word => word.startsWith(term)));
            }
            return true;
          });
        }
        for (const order of [...orders].reverse()) {
          rows.sort((left, right) => {
            const a = left[order.column], b = right[order.column];
            const result = a === b ? 0 : a == null ? -1 : b == null ? 1 : a < b ? -1 : 1;
            return order.ascending ? result : -result;
          });
        }
        const total = rows.length;
        if (operation === "insert" || operation === "upsert") {
          const values = Array.isArray(payload) ? payload : [payload];
          const inserted:any[] = [];
          for (const value of values) {
            const existing = table === "count_entries"
              ? tables.count_entries.find((row:any) => row.session_id === value.session_id && row.client_event_id === value.client_event_id)
              : null;
            if (existing) { inserted.push(existing); continue; }
            const row = table === "count_entries"
              ? { id: "qa-counter-direct-entry-" + (tables.count_entries.length + 1), unit_factor_to_base: 1, base_quantity: Number(value.quantity ?? 0), ...value }
              : { id: "mock-row-" + (tables[table] || []).length, ...value };
            (tables[table] ||= []).push(row); inserted.push(row);
          }
          rows = inserted;
        } else if (operation === "update") {
          rows.forEach((row:any) => Object.assign(row, payload));
        } else if (operation === "delete") {
          tables[table] = (tables[table] || []).filter((row:any) => !rows.includes(row));
          rows = [];
        }
        if (range) rows = rows.slice(range[0], range[1] + 1);
        if (limit !== null) rows = rows.slice(0, limit);
        return { data: head ? null : rows, error: null, count: countRequested ? total : null };
      };
      const builder: any = {};
      builder.select = (_columns?: string, options?: any) => {
        countRequested = options?.count === "exact";
        head = options?.head === true;
        return builder;
      };
      builder.insert = (value: any) => { operation = "insert"; payload = value; return builder; };
      builder.upsert = (value: any) => { operation = "upsert"; payload = value; return builder; };
      builder.update = (value: any) => { operation = "update"; payload = value; return builder; };
      builder.delete = () => { operation = "delete"; return builder; };
      builder.eq = (column: string, value: any) => { filters.push({ column, op: "eq", value }); return builder; };
      builder.neq = (column: string, value: any) => { filters.push({ column, op: "neq", value }); return builder; };
      builder.in = (column: string, value: any[]) => { filters.push({ column, op: "in", value }); return builder; };
      builder.contains = (column: string, value: any[]) => { filters.push({ column, op: "contains", value }); return builder; };
      builder.or = (value: string) => { filters.push({ column: "__or", op: "or", value }); return builder; };
      builder.textSearch = (column: string, value: string, options?: any) => { filters.push({ column, op: "textSearch", value, options }); return builder; };
      builder.order = (column: string, options?: any) => { orders.push({ column, ascending: options?.ascending !== false }); return builder; };
      builder.limit = (value: number) => { limit = value; return builder; };
      builder.range = (start: number, end: number) => { range = [start, end]; return builder; };
      builder.maybeSingle = async () => ({ data: run().data?.[0] ?? null, error: null });
      builder.single = async () => ({ data: run().data?.[0] ?? null, error: null });
      builder.then = (resolve: any, reject: any) => Promise.resolve(run()).then(resolve, reject);
      return builder;
    };
    const mockDb: any = {
      auth: {
        getSession: async () => ({ data: { session: authSession }, error: null }),
        getUser: async () => ({ data: { user }, error: null }),
        signInWithPassword: async (credentials: any) => {
          const valid = credentials?.email === user.email && credentials?.password === "qa-counter-password";
          authSession = valid ? { access_token: "qa-counter-session-token", user } : null;
          authState.sessionActive = Boolean(authSession);
          return { data: { user: valid ? user : null, session: authSession }, error: valid ? null : { message: "Invalid login credentials" } };
        },
        onAuthStateChange: () => ({ data: { subscription: { unsubscribe() {} } } }),
        signOut: async () => { authSession = null; authState.sessionActive = false; authState.signOutCount++; return { error: null }; },
      },
      from: createQuery,
      rpc: async (name: string, args: any) => {
        calls.push({ name, args });
        if (name === "count_my_project_app_memberships") return { data: membershipMode === "active" ? [{ ...member }] : [], error: null };
        if (name === "count_get_assignment_scope") return { data: assignmentScope, error: null };
        if (name === "count_touch_presence") {
          const resolvedDeviceStatus = (window as any).__countflowMockDeviceStatus || deviceStatus;
          return { data: resolvedDeviceStatus === "active"
            ? { ok: true, session_status: "active", device_status: "active" }
            : { ok: false, session_status: "active", device_status: resolvedDeviceStatus }, error: null };
        }
        if (name === "count_report_device_queue") return { data: { session_status: "active", pending_queue_count: args?.p_pending_count || 0 }, error: null };
        if (name === "count_get_gamification_snapshot") return { data: {
          member: { points: 0, counted_items: 0, completed_slots: 0, target_slots: 0, progress_percent: null },
          overall: { completed_slots: 0, target_slots: 0, progress_percent: null },
          badges: [], leaderboard: [],
        }, error: null };
        if (name === "count_get_counter_expected_balance") return { data: [{ expected_quantity: 48, unit: "pcs" }], error: null };
        if (name === "count_get_counter_my_log") {
          const ownRows = tables.count_entries.filter(row => row.session_id === args?.p_session_id && row.member_id === member.id);
          const groups = new Map<string, any>();
          for (const row of ownRows) {
            const key = row.product_id + ":" + row.location_id;
            const item = tables.count_products.find((candidate: any) => candidate.id === row.product_id);
            const baseUnit = String(item?.base_unit || "pcs");
            const current = groups.get(key) || { product_id: row.product_id, location_id: row.location_id, base_unit: baseUnit, counted_qty: 0, event_count: 0, last_event_at: null, unit_breakdown: [] };
            const quantity=Number(row.quantity??0),factor=Number(row.unit_factor_to_base??1),baseQuantity=Number(row.base_quantity??quantity*factor);
            current.counted_qty+=baseQuantity;current.event_count+=1;current.last_event_at=String(row.counted_at||new Date().toISOString());
            const unitKey=[row.unit||baseUnit,factor,row.entry_kind||"count",row.correction_action||""].join("|");
            let detail=current.unit_breakdown.find((unit:any)=>unit.key===unitKey);
            if(!detail){detail={key:unitKey,unit:row.unit||baseUnit,quantity:0,factor_to_base:factor,base_quantity:0,events:0,entry_kind:row.entry_kind||"count",correction_action:row.correction_action||null};current.unit_breakdown.push(detail)}
            detail.quantity+=quantity;detail.base_quantity+=baseQuantity;detail.events+=1;groups.set(key,current);
          }
          return {data:[...groups.values()].map((row:any)=>({...row,unit_breakdown:row.unit_breakdown.map(({key,...unit}:any)=>unit)})),error:null};
        }
        if (name === "count_record_correction_entry") {
          if ((window as any).__countflowRejectNextCorrection) {
            (window as any).__countflowRejectNextCorrection = false;
            return {data:null,error:{message:"QA simulated permanent correction rejection",status:400}};
          }
          const item=tables.count_products.find((candidate:any)=>candidate.id===args.p_product_id);
          const existing=tables.count_entries.find((row:any)=>row.session_id===args.p_session_id&&row.client_event_id===args.p_client_event_id);
          if(existing)return {data:{id:existing.id},error:null};
          const action=String(args.p_correction_action||"");
          const current=tables.count_entries.filter((row:any)=>row.session_id===args.p_session_id&&row.member_id===member.id&&row.product_id===args.p_product_id&&row.location_id===args.p_location_id).reduce((sum:number,row:any)=>sum+Number(row.base_quantity??row.quantity??0),0);
          const inputQuantity=args.p_input_quantity===null||args.p_input_quantity===undefined?null:Number(args.p_input_quantity);
          const inputUnit=String(args.p_input_unit||item?.base_unit||"pcs");
          const registeredUnit=item?.units?.find((unit:any)=>unit.name===inputUnit);
          const factor=action==="add_unit"?Number(registeredUnit?.factor_to_base||0):1;
          const targetAction=action==="bulk_replace"||action==="delete_card";
          const target=targetAction?Number(args.p_target_quantity):null;
          let delta=0;
          if(targetAction)delta=target-current;
          else if(action==="add_piece"&&inputQuantity!==null)delta=inputQuantity;
          else if(action==="add_unit"&&inputQuantity!==null&&factor>0)delta=inputQuantity*factor;
          else return {data:null,error:{message:"QA invalid correction mock payload",status:400}};
          const entry={id:"qa-counter-correction-"+(tables.count_entries.length+1),client_event_id:args.p_client_event_id,project_id:project.id,session_id:session.id,member_id:member.id,product_id:args.p_product_id,location_id:args.p_location_id,quantity:delta,unit:action==="add_unit"?inputUnit:(item?.base_unit||"pcs"),unit_factor_to_base:factor,base_quantity:delta,scan_code:item?.barcode||null,device_id:args.p_device_id,entry_kind:"correction",correction_action:action,correction_target_quantity:target,correction_input_quantity:inputQuantity,correction_input_unit:targetAction?null:inputUnit,counted_at:new Date().toISOString()};
          tables.count_entries.push(entry);
          return {data:{id:entry.id},error:null};
        }
        if (name === "count_get_counter_cart_page") {
          const locationOrder = new Map([[location.id, "0000000001:qa_loc_a1"], [secondLocation.id, "0000000002:qa_loc_a2"]]);
          let rows = tables.count_entries
            .filter(row => row.session_id === args?.p_session_id && row.member_id === member.id)
            .map(row => ({ ...row, location_order_key: locationOrder.get(row.location_id) || "~~~~~~~~" }))
            .sort((a, b) =>
              a.location_order_key.localeCompare(b.location_order_key) ||
              String(b.counted_at).localeCompare(String(a.counted_at)) ||
              String(b.id).localeCompare(String(a.id))
            );
          if (args?.p_after_entry_id) {
            const cursorIndex = rows.findIndex(row => row.id === args.p_after_entry_id);
            rows = cursorIndex >= 0 ? rows.slice(cursorIndex + 1) : [];
          }
          return { data: rows.slice(0, Number(args?.p_limit || 40)), error: null };
        }
        if (name === "count_get_counter_cart_totals") {
          const ownRows = tables.count_entries.filter(row => row.session_id === session.id && row.member_id === member.id);
          const totals = new Map<string, { unit: string; entry_count: number; quantity_total: number }>();
          for (const row of ownRows) {
            const item = tables.count_products.find((candidate: any) => candidate.id === row.product_id);
            const key = String(item?.base_unit || "unit");
            const value = totals.get(key) || { unit: key, entry_count: 0, quantity_total: 0 };
            value.entry_count += 1;
            value.quantity_total += Number(row.base_quantity ?? row.quantity ?? 0);
            totals.set(key, value);
          }
          return { data: [...totals.values()], error: null };
        }
        if (name === "count_resolve_location_barcode_alias") {
          return navigator.onLine ? { data: null, error: null } : { data: null, error: { message: "Failed to fetch", status: 0 } };
        }
        if (name === "count_record_entry") {
          
            const targetSession = tables.count_sessions.find((candidate: any) => candidate.id === args.p_session_id) || session;const item = tables.count_products.find((candidate: any) => candidate.id === args.p_product_id);
          const factor = args.p_unit === item?.base_unit ? 1 : Number(item?.units?.find((unit: any) => unit.name === args.p_unit)?.factor_to_base);
          const entry = {
            id: "qa-counter-entry-" + (tables.count_entries.length + 1),
            project_id: project.id, session_id: targetSession.id, member_id: member.id,
            product_id: args.p_product_id, location_id: args.p_location_id,
            quantity: Number(args.p_quantity), unit: args.p_unit, unit_factor_to_base: factor,
            base_quantity: Number(args.p_quantity) * factor, scan_code: args.p_scan_code,
            entry_kind: "count",
             counted_at: new Date().toISOString(),
          };
          tables.count_entries.push(entry);
           if (targetSession.status === "planned" && entry.entry_kind === "count") {
             const transitionAt = new Date().toISOString();
             targetSession.status = "active";
             targetSession.started_at = targetSession.started_at || transitionAt;
             targetSession.updated_at = transitionAt;
             const transitions = (window as any).__countflowAutoActiveTransitions || [];
             transitions.push({ session_id: targetSession.id, started_at: targetSession.started_at, updated_at: targetSession.updated_at });
             (window as any).__countflowAutoActiveTransitions = transitions;
           }
          return { data: { id: entry.id }, error: null };
        }
        return { data: [], error: null };
      },
      realtime: { setAuth: async () => ({}) },
      channel: () => ({ on() { return this; }, subscribe(callback?: any) { callback?.("SUBSCRIBED"); return this; } }),
      removeChannel: async () => ({}),
      functions: { invoke: async () => ({ data: {}, error: null }) },
      storage: { from: () => ({
        createSignedUrl: async () => ({ data: { signedUrl: null }, error: null }),
        createSignedUrls: async (paths: string[]) => ({ data: paths.map(path => ({ path, signedUrl: "https://qa-images.example.invalid/" + encodeURIComponent(path) })), error: null }),
        upload: async () => ({ data: {}, error: null }),
        remove: async () => ({ data: [], error: null }),
      }) },
    };
    (window as any).__countflowMockDb = mockDb;
    (window as any).__countflowMockTables = tables;
    (window as any).__countflowMockCalls = calls;
    (window as any).__countflowMockQueryCalls = queryCalls;
    (window as any).__countflowMockAuthState = authState;
  }, { seedEntries, membershipMode, assignmentMode, projectVisibility, sessionStatus, deviceStatus, accountStatus });
}

async function selectCounterSiteAndShelf(page: Page, shelfCode = "QA_LOC_A1") {
  await page.locator("#branchBarcodeInput").fill("QA_SITE_MAIN");
  await page.locator("#branchBarcodeInput").press("Enter");
  await expect(page.locator("#counterSite")).toHaveValue("qa-counter-site");
  await page.locator("#shelfBarcodeInput").fill(shelfCode);
  await page.locator("#shelfBarcodeInput").press("Enter");
  await expect(page.locator("#location")).toHaveValue(shelfCode === "QA_LOC_A2" ? "qa-counter-location-2" : "qa-counter-location");
}

test("Counter enters an empty Today workspace when no active project membership is returned", async ({ page }) => {
  await installMockCounterSession(page, 0, "none", "none", "hidden");
  await page.goto("/countflow.html");
  await page.locator("#email").fill("qa.counter@example.invalid");
  await page.locator("#password").fill("qa-counter-password");
  await page.locator("#loginBtn").click();

  await expectCounterToday(page);
  await expect(page.locator("#todayView")).toBeVisible();
  await expect(page.locator("#todayEmpty")).toContainText("لا توجد عمليات مسندة إليك حالياً");
  await expect(page.locator("#saveBtn")).toBeDisabled();
  const state = await page.evaluate(() => (window as any).__countflowMockAuthState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
});

test("Supervisor keeps the authenticated session and opens an empty workspace when membership lookup is unavailable", async ({ page }) => {
  await installMockNoMembershipApp(page, "transient-error");
  await page.goto("/Countflow-supervisor.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginBtn").click();
  await expect(page.locator("#login")).toBeHidden();
  await expect(page.locator("#app")).toBeVisible();
  await expect(page.locator("#supervisorNoMembership")).toBeVisible();
  await expect(page.locator("#tab-today")).toBeVisible();
  await expect(page.locator("#loginError")).toBeHidden();
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.membershipCalls).toHaveLength(1);
  expect(state.signOutCount).toBe(0);
});

test("Paused Supervisor account is blocked by account status before membership lookup", async ({ page }) => {
  await installMockNoMembershipApp(page, "none", false, "paused");
  await page.goto("/Countflow-supervisor.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginBtn").click();
  await expect(page.locator("#login")).toBeVisible();
  await expect(page.locator("#loginError")).toContainText("هذا الحساب موقوف");
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.membershipCalls).toHaveLength(0);
  expect(state.signOutCount).toBe(0);
});

test("Paused Counter account is blocked by account status before membership lookup", async ({ page }) => {
  await installMockCounterSession(page, 0, "none", "none", "hidden", "planned", "active", "paused");
  await page.goto("/countflow.html");
  await page.locator("#email").fill("qa.counter@example.invalid");
  await page.locator("#password").fill("qa-counter-password");
  await page.locator("#loginBtn").click();
  await expect(page.locator("#loginError")).toContainText("هذا الحساب موقوف");
  await expect(page.locator("#todayView")).toBeHidden();
  const state = await page.evaluate(() => (window as any).__countflowMockAuthState);
  expect(state.signOutCount).toBe(0);
});

test("Paused Monitoring account is blocked by account status before membership lookup", async ({ page }) => {
  await installMockNoMembershipApp(page, "none", false, "paused");
  await page.goto("/countflow-control.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginButton").click();
  await expect(page.locator("#loginPanel")).toBeVisible();
  await expect(page.locator("#loginError")).toContainText("هذا الحساب موقوف");
  await expect(page.locator("#appPanel")).toBeHidden();
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.membershipCalls).toHaveLength(0);
  expect(state.signOutCount).toBe(0);
});


test("Supervisor keeps a usable recovery screen when both Supabase CDN hosts are unavailable", async ({ page }) => {
  await installMockNoMembershipApp(page, "none");
  await page.route("https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2", route => route.abort());
  await page.route("https://unpkg.com/@supabase/supabase-js@2", route => route.abort());
  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeVisible();
  await expect(page.locator("#loginError")).toContainText("تعذر تحميل مكونات الدخول");
  await expect(page.locator("#loginBtn")).toHaveText("إعادة المحاولة");
});

test("Supervisor falls back to the secondary Supabase CDN when the primary script host fails", async ({ page }) => {
  await installMockNoMembershipApp(page, "none");
  await page.route("https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2", route => route.abort());
  await page.route("https://unpkg.com/@supabase/supabase-js@2", route => route.fulfill({
    status: 200, contentType: "application/javascript",
    body: "window.supabase={createClient:function(){return window.__countflowNoMembershipDb;}};",
  }));
  await page.goto("/Countflow-supervisor.html");
  await expect(page.locator("#login")).toBeVisible();
  await expect(page.locator("#loginBtn")).toBeEnabled();
  await expect(page.locator("#loginError")).toBeEmpty();
});

test("Admin opens an empty account workspace for an active account without membership", async ({ page }) => {
  await installMockNoMembershipApp(page);
  await page.goto("/countflow-admin.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginBtn").click();

  await expect(page.locator("#loginView")).toBeHidden();
  await expect(page.locator("#appView")).toBeVisible();
  await expect(page.locator("#accountNoAssignment")).toBeVisible();
  await expect(page.locator("#adminWorkspaceLayout")).toBeHidden();
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
});

test("Admin blocks a paused account before loading any project membership", async ({ page }) => {
  await installMockNoMembershipApp(page, "none", false, "paused");
  await page.goto("/countflow-admin.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginBtn").click();

  await expect(page.locator("#loginError")).toContainText("هذا الحساب موقوف");
  await expect(page.locator("#appView")).toBeHidden();
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.sessionActive).toBe(false);
  expect(state.signOutCount).toBe(1);
  expect(state.membershipCalls).toHaveLength(0);
});

test("Admin fails closed when account status cannot be verified", async ({ page }) => {
  await installMockNoMembershipApp(page, "none", false, "active", true);
  await page.goto("/countflow-admin.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginBtn").click();

  await expect(page.locator("#loginError")).toContainText("تعذر التحقق من حالة الحساب");
  await expect(page.locator("#appView")).toBeHidden();
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
});

test("Supervisor opens an empty workspace for any active account without membership or default role", async ({ page }) => {
  await installMockNoMembershipApp(page);
  await page.goto("/Countflow-supervisor.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginBtn").click();

  await expect(page.locator("#login")).toBeHidden();
  await expect(page.locator("#app")).toBeVisible();
  await expect(page.locator("#supervisorNoMembership")).toBeVisible();
  await expect(page.locator("#supervisorNoMembership")).toContainText("لا توجد عمليات مسندة إليك حاليًا");
  await expect(page.locator(".nav-tabs")).toBeVisible();
  await expect(page.locator("#tab-today")).toBeVisible();
  await expect(page.locator("#tab-operations")).toBeVisible();
  await expect(page.locator("#tab-team")).toBeVisible();
  await expect(page.locator("#tab-kpis")).toBeVisible();
  await expect(page.locator("#projectSelect")).toBeVisible();
  await expect(page.locator("#projectSelect")).toBeDisabled();
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
  expect(state.membershipCalls).toEqual(["count_my_project_app_memberships"]);
  expect(state.accountRoleCalls).toHaveLength(0);
});

test("Supervisor account-level role opens all tabs without exposing unassigned project data", async ({ page }) => {
  await installMockNoMembershipApp(page, "none", true);
  await page.goto("/Countflow-supervisor.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginBtn").click();

  await expect(page.locator("#login")).toBeHidden();
  await expect(page.locator("#app")).toBeVisible();
  await expect(page.locator("#supervisorNoMembership")).toBeVisible();
  await expect(page.locator("#supervisorNoMembership")).toContainText("لا توجد عمليات مسندة إليك حاليًا");
  await expect(page.locator(".nav-tabs")).toBeVisible();
  await expect(page.locator("#tab-today")).toBeVisible();
  await expect(page.locator("#tab-operations")).toBeVisible();
  await expect(page.locator("#tab-team")).toBeVisible();
  await expect(page.locator("#tab-kpis")).toBeVisible();
  await expect(page.locator("#tabBtn-today")).toBeVisible();
  await expect(page.locator("#projectSelect")).toBeVisible();
  await expect(page.locator("#projectSelect")).toBeDisabled();
  await expect(page.locator("#logout")).toBeVisible();

  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
  expect(state.membershipCalls).toEqual(["count_my_project_app_memberships"]);
  expect(state.accountRoleCalls).toEqual([]);
});

test("Monitoring app keeps the session and explains the required membership instead of silently signing out", async ({ page }) => {
  await installMockNoMembershipApp(page);
  await page.goto("/countflow-control.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginButton").click();

  await expect(page.locator("#loginPanel")).toBeHidden();
  await expect(page.locator("#appPanel")).toBeVisible();
  await expect(page.locator("#noAccessPanel")).toBeHidden();
  await expect(page.locator("#projectSelect")).toBeDisabled();
  await expect(page.locator("#sessionRows")).toContainText("لا توجد عمليات مسندة إليك حاليًا");
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
  expect(state.membershipCalls).toEqual(["count_my_project_app_memberships"]);
  await page.locator("#logout").click();
  const afterLogout = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(afterLogout.sessionActive).toBe(false);
  expect(afterLogout.signOutCount).toBe(1);
});


test("Monitoring app retains the session and exposes explicit logout when membership lookup fails", async ({ page }) => {
  await installMockNoMembershipApp(page, "error");
  await page.goto("/countflow-control.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginButton").click();

  await expect(page.locator("#loginPanel")).toBeHidden();
  await expect(page.locator("#appPanel")).toBeVisible();
  await expect(page.locator("#sessionRows")).toContainText("تعذر تحميل الإسنادات حاليًا");
  await expect(page.locator("#logout")).toBeVisible();
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
  expect(state.membershipCalls).toEqual(["count_my_project_app_memberships"]);
  await page.locator("#logout").click();
  const afterLogout = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(afterLogout.sessionActive).toBe(false);
  expect(afterLogout.signOutCount).toBe(1);
});


test.describe("CountFlow Counter assignment and boot regression", () => {
  test("active application membership boots when RLS hides the project row and no operation is assigned", async ({ page }) => {
    const pageErrors: string[] = [];
    page.on("pageerror", error => pageErrors.push(error.message));
    await installMockCounterSession(page, 0, "active", "none", "hidden");
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterLoggedIn(page);
    await expect(page.locator("#todayView")).toBeVisible();
    await expect(page.locator("#todayEmpty")).toContainText("لا توجد عمليات مسندة إليك حالياً");
    await expect(page.locator("#counterWorkbench")).toBeHidden();
    await expect(page.locator("#saveBtn")).toBeDisabled();
    await expect(page.locator("#counterShellOperationName")).toHaveText("لا توجد عملية محددة");
    await expect(page.locator("#counterShellOperationName")).not.toContainText("QA Counter Workspace");
    const mock = await page.evaluate(() => ({
      reads: (window as any).__countflowMockQueryCalls,
      calls: (window as any).__countflowMockCalls,
    }));
    expect(mock.reads.some((query: any) => query.table === "count_projects")).toBe(false);
    expect(mock.reads.some((query: any) => ["count_locations", "count_sessions", "count_entries", "count_products"].includes(query.table))).toBe(false);
    expect(mock.calls.some((call: any) => ["count_touch_presence", "count_get_assignment_scope", "count_get_counter_cart_page", "count_report_device_queue"].includes(call.name))).toBe(false);
    expect(pageErrors).toEqual([]);
  });

  test("active unlinked member enters Counter when membership RPC returns no rows and sees empty Today", async ({ page }) => {
    await installMockCounterSession(page, 0, "none", "none", "hidden");
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterLoggedIn(page);
    await expect(page.locator("#todayView")).toBeVisible();
    await expect(page.locator("#todayEmpty")).toContainText("لا توجد عمليات مسندة إليك حالياً");
    await expect(page.locator("#saveBtn")).toBeDisabled();
    const proof = await page.evaluate(() => ({
      queries: (window as any).__countflowMockQueryCalls,
      calls: (window as any).__countflowMockCalls,
    }));
    expect(proof.calls.some((call: any) => call.name === "count_my_project_app_memberships")).toBe(true);
    expect(proof.queries.some((query: any) => query.table === "count_user_accounts" && query.filters.some((filter: any) => filter.column === "user_id" && filter.value === "qa-counter-user"))).toBe(true);
    expect(proof.queries.some((query: any) => query.table === "count_members" && query.filters.some((filter: any) => filter.column === "status" && filter.value === "active"))).toBe(true);
    expect(proof.calls.some((call: any) => call.name === "count_touch_presence")).toBe(false);
  });

  test("paused Counter account remains blocked even when application membership RPC is empty", async ({ page }) => {
    await installMockCounterSession(page, 0, "none", "none", "hidden");
    await page.addInitScript(() => {
      const tables = (window as any).__countflowMockTables;
      tables.count_user_accounts[0].status = "paused";
    });
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expect(page.locator("#login")).toBeVisible();
    await expect(page.locator("#loginError")).toContainText("هذا الحساب موقوف");
    await expect(page.locator("#workspace")).toBeHidden();
    const state = await page.evaluate(() => (window as any).__countflowMockAuthState);
    expect(state.sessionActive).toBe(true);
    expect(state.signOutCount).toBe(0);
  });

  test("active member with assignments still sees Today operations when membership RPC returns no rows", async ({ page }) => {
    await installMockCounterSession(page, 0, "none", "assigned", "hidden");
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);
    const card = page.locator('#todaySections [data-session-id="qa-counter-session"]');
    await expect(card).toBeVisible();
    await expect(card).toContainText("QA Counter Session");
    const proof = await page.evaluate(() => ({
      calls: (window as any).__countflowMockCalls,
      reads: (window as any).__countflowMockQueryCalls,
    }));
    expect(proof.reads.some((query: any) => query.table === "count_assignments")).toBe(true);
    expect(proof.calls.some((call: any) => call.name === "count_my_project_app_memberships")).toBe(true);
  });

  test("assigned planned operation opens counting immediately without manager start", async ({ page }) => {
    await installMockCounterSession(page, 0, "active", "assigned", "visible", "planned");
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);
    const plannedCard = page.locator('#todaySections [data-session-id="qa-counter-session"]');
    await expect(plannedCard).toContainText("مُسندة وجاهزة للعد");
    await expect(plannedCard).toContainText("تم إسناد العملية إليك");
    await expect(plannedCard.locator("button[data-open-session]")).toBeEnabled();
    await plannedCard.locator("button[data-open-session]").click();
    await expect(page.locator("#counterWorkbench")).toBeVisible();
    await expect(page.locator("#tab-count")).toBeVisible();
    await expect(page.locator("#saveBtn")).toBeEnabled();
    const mock = await page.evaluate(() => ({
      reads: (window as any).__countflowMockQueryCalls,
      calls: (window as any).__countflowMockCalls,
    }));
    expect(mock.calls.some((call: any) => call.name === "count_touch_presence")).toBe(false);
    expect(mock.reads.some((query: any) => query.table === "count_locations")).toBe(true);
  });

  test("G19B future and past planned assignments remain visible in Counter Today at 390x844", async ({ page }) => {
    await installMockCounterSession(page, 0, "active", "assigned", "visible", "planned");
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto("/countflow.html");
    await page.evaluate(() => {
      const tables = (window as any).__countflowMockTables;
      const baseSession = tables.count_sessions[0];
      const baseAssignment = tables.count_assignments[0];
      const futureId = "qa-counter-session-upcoming";
      const overdueId = "qa-counter-session-overdue";
      tables.count_sessions.push(
        { ...baseSession, id: futureId, name: "QA Future Assigned Operation", planned_start_at: new Date(Date.now() + 2 * 86400000).toISOString() },
        { ...baseSession, id: overdueId, name: "QA Past Assigned Operation", planned_start_at: new Date(Date.now() - 2 * 86400000).toISOString() },
      );
      tables.count_assignments.push(
        { ...baseAssignment, id: "qa-assignment-upcoming", session_id: futureId },
        { ...baseAssignment, id: "qa-assignment-overdue", session_id: overdueId },
      );
    });
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);
    const futureCard = page.locator('#todaySections [data-session-id="qa-counter-session-upcoming"]');
    const overdueCard = page.locator('#todaySections [data-session-id="qa-counter-session-overdue"]');
    await expect(futureCard).toBeVisible();
    await expect(futureCard).toContainText("QA Future Assigned Operation");
    await expect(futureCard).toContainText("تم إسناد العملية إليك");
    await expect(futureCard.locator("button[data-open-session]")).toBeEnabled();
    await expect(overdueCard).toBeVisible();
    await expect(overdueCard).toContainText("QA Past Assigned Operation");
    await expect(overdueCard.locator("button[data-open-session]")).toBeEnabled();
    await expect(page.locator('#todaySections [data-today-section="upcoming"]')).toBeVisible();
    await expect(page.locator('#todaySections [data-today-section="overdue"]')).toBeVisible();
    const width = await page.evaluate(() => ({ viewport: window.innerWidth, document: document.documentElement.scrollWidth }));
    expect(width.document).toBeLessThanOrEqual(width.viewport + 1);
  });

  test("G19C-2A shows a visible empty-internal-location message and keeps count blocked", async ({ page }) => {
    await installMockCounterSession(page, 0, "active", "empty-internal", "visible", "active");
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterLoggedIn(page);
    await expect(page.locator("#counterFlowGuidance")).toBeVisible();
    await expect(page.locator("#counterFlowGuidance")).toContainText("لا توجد مواقع داخلية قابلة للجرد");
    await expect(page.locator("#counterFlowGuidance")).toContainText("اطلب من المشرف أو المدير إضافة مواقع داخلية");
    await expect(page.locator("#saveBtn")).toBeDisabled();
    await expect(page.locator("#itemBarcodeInput")).toBeDisabled();
    await expect(page.locator("#shelfLocationSelect option")).toHaveCount(1);
  });

  test("G19C-2A keeps Counter save disabled throughout activation when internal location scope is empty", async ({ page }) => {
    await installMockCounterSession(page, 0, "active", "empty-internal", "visible", "active");
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);

    await page.evaluate(() => {
      const button=document.querySelector<HTMLButtonElement>("#saveBtn");
      const enabledTransitions:number[]=[];
      if(!button)throw new Error("Counter save button missing");
      const observer=new MutationObserver(() => {
        if(!button.disabled)enabledTransitions.push(performance.now());
      });
      observer.observe(button,{attributes:true,attributeFilter:["disabled"]});
      (window as any).__g19c2aSaveEnabledTransitions=enabledTransitions;
    });

    const operation=page.locator('#todaySections [data-session-id="qa-counter-session"]');
    await expect(operation).toBeVisible();
    await operation.locator("button[data-open-session]").click();
    await expect(page.locator("#counterWorkbench")).toBeVisible();
    await expect(page.locator("#counterFlowGuidance")).toContainText("لا توجد مواقع داخلية قابلة للجرد");
    await expect(page.locator("#saveBtn")).toBeDisabled();
    await expect(page.locator("#branchBarcodeInput")).toBeDisabled();
    await expect(page.locator("#shelfLocationSelect")).toBeDisabled();
    await expect(page.locator("#itemBarcodeInput")).toBeDisabled();
    const enabledTransitions=await page.evaluate(()=>(window as any).__g19c2aSaveEnabledTransitions as number[]);
    expect(enabledTransitions).toEqual([]);
  });

  test("G20-A: operation-wide assigned Counter can select the session branch, scan an unregistered shelf, and save one count", async ({ page }) => {
    await installMockCounterSession(page,0,"active","operation-wide-fallback");
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);

    const operation=page.locator('#todaySections [data-session-id="qa-counter-session"]');
    await expect(operation).toBeVisible();
    await operation.locator("button[data-open-session]").click();
    await expect(page.locator("#tab-count")).toBeVisible();
    await expect(page.locator("#counterFlowGuidance")).toContainText("لا يوجد موقع داخلي مسند");
    await expect(page.locator("#branchBarcodeInput")).toBeEnabled();
    await expect(page.locator("#saveBtn")).toBeEnabled();

    await page.locator("#branchBarcodeInput").fill("QA_OPERATION_BRANCH");
    await page.locator("#branchBarcodeInput").press("Enter");
    await expect(page.locator("#counterSite")).toHaveValue("qa-counter-operation-branch");
    await expect(page.locator("#shelfBarcodeInput")).toBeEnabled();
    await expect(page.locator("#itemBarcodeInput")).toBeDisabled();

    await page.locator("#shelfBarcodeInput").fill("QA_G20A_RAW_SHELF");
    await page.locator("#shelfBarcodeInput").press("Enter");
    await expect(page.locator("#itemBarcodeInput")).toBeEnabled();

    await page.locator("#itemBarcodeInput").fill("QA_EAN_001");
    await page.locator("#itemBarcodeInput").press("Enter");
    await expect(page.locator("#productName")).toHaveText("QA Test Item");
    await page.locator("#quantity").fill("1");
    await expect(page.locator("#saveBtn")).toBeEnabled();
    await page.locator("#saveBtn").click();

    await expect.poll(()=>page.evaluate(()=>(
      (window as any).__countflowMockTables.count_entries||[]
    ).filter((row:any)=>row.entry_kind==="count"&&row.product_id==="qa-counter-product"&&Number(row.quantity)===1).length)).toBe(1);
    const saved=await page.evaluate(()=>(
      (window as any).__countflowMockTables.count_entries||[]
    ).find((row:any)=>row.entry_kind==="count"&&row.product_id==="qa-counter-product"&&Number(row.quantity)===1));
    expect(saved).toMatchObject({
      product_id:"qa-counter-product",location_id:null,branch_location_id:"qa-counter-operation-branch",
      raw_shelf_barcode:"QA_G20A_RAW_SHELF",quantity:1,unit:"pcs"
    });

    await page.locator('#counterBottomNav button[data-tab="history"]').click();
    await expect(page.locator("#tab-history")).toBeVisible();
    await expect(page.locator("#myLogCards")).toContainText("QA Test Item");
  });

  test("G19C-2A integrated Counter flow: planned assigned workbench + active count → My Log → Completed", async ({ page }) => {
    await installMockCounterSession(page);
    await page.addInitScript(() => {
      const tables=(window as any).__countflowMockTables;
      const active=tables.count_sessions[0],assignment=tables.count_assignments[0];
      const plannedId="qa-g19c2a-planned-locked";
      tables.count_sessions.push({...active,id:plannedId,name:"QA G19C2A Planned Guard",status:"planned",started_at:null});
      tables.count_assignments.push({...assignment,id:"qa-g19c2a-planned-assignment",session_id:plannedId,status:"assigned"});
    });
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);

    const planned=page.locator('#todaySections [data-session-id="qa-g19c2a-planned-locked"]');
    await expect(planned).toBeVisible();
    await expect(planned).toContainText("تم إسناد العملية إليك");
    await expect(planned.locator("button[data-open-session]")).toBeEnabled();
    await planned.locator("button[data-open-session]").click();
    await expect(page.locator("#counterWorkbench")).toBeVisible();
    await expect(page.locator("#saveBtn")).toBeEnabled();
    await page.locator('#counterBottomNav button[data-tab="today"]').click();
    await expectCounterToday(page);

    const active=page.locator('#todaySections [data-session-id="qa-counter-session"]');
    await expect(active).toBeVisible();
    await active.locator("button[data-open-session]").click();
    await expect(page.locator("#tab-count")).toBeVisible();
    await expect(page.locator('#counterBottomNav button[data-tab="count"]')).toHaveAttribute("aria-current","page");
    await expect(page.locator("#counterAssignedLocationHeader")).toContainText("موقعك: QA Main Warehouse");
    await expect(page.locator("#saveBtn")).toBeEnabled();

    await page.locator("#branchBarcodeInput").fill("QA_SITE_MAIN");
    await page.locator("#branchBarcodeInput").press("Enter");
    await expect(page.locator("#counterSite")).toHaveValue("qa-counter-site");
    await page.locator("#shelfLocationSelect").selectOption("qa-counter-location");
    await expect(page.locator("#location")).toHaveValue("qa-counter-location");
    await page.locator("#itemBarcodeInput").fill("QA_EAN_001");
    await page.locator("#itemBarcodeInput").press("Enter");
    await expect(page.locator("#productName")).toHaveText("QA Test Item");
    await page.locator("#quantity").fill("48");
    await expect(page.locator("#saveBtn")).toBeEnabled();
    await page.locator("#saveBtn").click();
    await expect.poll(()=>page.evaluate(()=> (window as any).__countflowMockTables.count_entries.length)).toBe(1);
    await expect(page.locator("#productInfo")).toBeHidden();

    await page.locator('#counterBottomNav button[data-tab="history"]').click();
    await expect(page.locator("#tab-history")).toBeVisible();
    await expect(page.locator("#myLogCards .my-log-card")).toHaveCount(1);
    await expect(page.locator("#myLogCards")).toContainText("QA Test Item");
    await expect(page.locator("#myLogCards")).toContainText("٤٨");

    await page.evaluate(()=>{
      const tables=(window as any).__countflowMockTables;
      tables.count_assignments.find((row:any)=>row.id==="qa-assignment-a").status="done";
      Object.assign(tables.count_sessions.find((row:any)=>row.id==="qa-counter-session"),{
        status:"completed",closed_at:new Date().toISOString(),updated_at:new Date().toISOString()
      });
    });
    await page.locator('#counterBottomNav button[data-tab="completed"]').click();
    await expect(page.locator("#tab-completed")).toBeVisible();
    await expect(page.locator("#completedOperationsList")).toContainText("QA Counter Session");
    const proof=await page.evaluate(()=>({
      assignment:(window as any).__countflowMockTables.count_assignments.find((row:any)=>row.id==="qa-assignment-a"),
      entry:(window as any).__countflowMockTables.count_entries[0],
      plannedCalls:(window as any).__countflowMockCalls.filter((call:any)=>call.name==="count_get_assignment_scope"&&call.args?.p_session_id==="qa-g19c2a-planned-locked")
    }));
    expect(proof.assignment.status).toBe("done");
    expect(proof.entry).toMatchObject({product_id:"qa-counter-product",location_id:"qa-counter-location",quantity:48});
    expect(proof.plannedCalls.length).toBeGreaterThan(0);
  });

  test("G19C-2A barcode with a null product name falls back to SKU, then barcode", async ({ page }) => {
    await installMockCounterSession(page);
    await page.addInitScript(()=>{
      const product=(window as any).__countflowMockTables.count_products[0];
      product.name=null;product.sku=null;product.barcode="QA_NULL_NAME_BARCODE";
    });
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);
    await page.locator('#todaySections [data-session-id="qa-counter-session"] button[data-open-session]').click();
    await expect(page.locator("#counterAssignedLocationHeader")).toContainText("QA Main Warehouse");
    await page.locator("#branchBarcodeInput").fill("QA_SITE_MAIN");
    await page.locator("#branchBarcodeInput").press("Enter");
    await page.locator("#shelfLocationSelect").selectOption("qa-counter-location");
    await page.locator("#itemBarcodeInput").fill("QA_NULL_NAME_BARCODE");
    await page.locator("#itemBarcodeInput").press("Enter");
    await expect(page.locator("#productInfo")).toBeVisible();
    await expect(page.locator("#productName")).toHaveText("QA_NULL_NAME_BARCODE");
    expect(await page.evaluate(()=> (window as any).__countflowMockTables.count_entries.length)).toBe(0);
  });

  test("G16-A-FIX-4 D1: device status is telemetry; active account + operation assignment allow counting", async ({ page }) => {
    await installMockCounterSession(page, 0, "active", "assigned", "visible", "active", "pending");
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);

    const card = page.locator('#todaySections [data-session-id="qa-counter-session"]');
    await card.locator("button[data-open-session]").click();
    await expect(page.locator("#counterWorkbench")).toBeVisible();
    await expect(page.locator("#assignmentHint")).not.toContainText("هذا الجهاز غير معتمد");
    await expect(page.locator("#saveBtn")).toBeEnabled();

    const pendingState = await page.evaluate(() => ({
      presenceCalls: (window as any).__countflowMockCalls.filter((call: any) => call.name === "count_touch_presence"),
      directDeviceWrites: (window as any).__countflowMockQueryCalls.filter((call: any) => call.table === "count_devices" && ["insert", "upsert", "update"].includes(call.operation)),
    }));
    expect(pendingState.presenceCalls.length).toBeGreaterThan(0);
    expect(pendingState.presenceCalls[0].args).toMatchObject({p_session_id:"qa-counter-session",p_state:"online"});
    expect(pendingState.directDeviceWrites).toHaveLength(0);

    await page.evaluate(() => { (window as any).__countflowMockDeviceStatus = "revoked"; });
    await page.locator('#counterBottomNav button[data-tab="today"]').click();
    await expectCounterToday(page);
    await card.locator("button[data-open-session]").click();
    await expect(page.locator("#assignmentHint")).not.toContainText("هذا الجهاز غير معتمد");
    await expect(page.locator("#saveBtn")).toBeEnabled();

    await page.evaluate(() => { (window as any).__countflowMockDeviceStatus = "active"; });
    await page.locator('#counterBottomNav button[data-tab="today"]').click();
    await expectCounterToday(page);
    await card.locator("button[data-open-session]").click();
    await expect(page.locator("#saveBtn")).toBeEnabled();
    const approvedState = await page.evaluate(() => ({
      calls: (window as any).__countflowMockCalls.filter((call: any) => call.name === "count_touch_presence"),
      directDeviceWrites: (window as any).__countflowMockQueryCalls.filter((call: any) => call.table === "count_devices" && ["insert", "upsert", "update"].includes(call.operation)),
    }));
    expect(approvedState.calls.length).toBeGreaterThanOrEqual(3);
    expect(approvedState.calls.every((call: any) => call.args.p_device_id)).toBe(true);
    expect(approvedState.directDeviceWrites).toHaveLength(0);
  });

  test("Today shows every assigned operation separately and opens the selected active or planned operation", async ({ page }) => {
    await installMockCounterSession(page);
    await page.addInitScript(() => {
      const tables = (window as any).__countflowMockTables;
      const base = tables.count_sessions[0];
      const now = Date.now();
      const isoToday = new Date(now).toISOString();
      const isoYesterday = new Date(now - 36 * 60 * 60 * 1000).toISOString();
      const isoTomorrow = new Date(now + 36 * 60 * 60 * 1000).toISOString();
      const planned = { ...base, id: "qa-today-planned", name: "QA Planned Today", status: "planned", started_at: null, planned_start_at: isoToday, planned_end_at: null, schedule_timezone: "Africa/Cairo", operation_code: "QA-PLAN" };
      const ongoing = { ...base, id: "qa-ongoing-active", name: "QA Ongoing Previous Day", status: "active", planned_start_at: isoYesterday, schedule_timezone: "Africa/Cairo", operation_code: "QA-ONGOING" };
      const future = { ...base, id: "qa-tomorrow-planned", name: "QA Tomorrow Assigned Operation", status: "planned", started_at: null, planned_start_at: isoTomorrow, schedule_timezone: "Africa/Cairo", operation_code: "QA-TOMORROW" };
      tables.count_sessions = [{ ...base, name: "QA Active Today", planned_start_at: isoToday, schedule_timezone: "Africa/Cairo", operation_code: "QA-ACTIVE" }, planned, ongoing, future];
      tables.count_assignments = tables.count_sessions.map((item: any, index: number) => ({
        id: "qa-today-assignment-" + index, project_id: item.project_id, session_id: item.id,
        member_id: "qa-counter-member", location_id: "qa-counter-location", status: "assigned",
      }));
    });
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);
    await expect(page.locator('#todaySections [data-today-section="today"] [data-session-id]')).toHaveCount(2);
    await expect(page.locator('#todaySections [data-today-section="ongoing"] [data-session-id]')).toHaveCount(1);
    const futureCard = page.locator('#todaySections [data-today-section="upcoming"] [data-session-id="qa-tomorrow-planned"]');
    await expect(futureCard).toContainText("QA Tomorrow Assigned Operation");
    await expect(futureCard).toContainText("تم إسناد العملية إليك");
    await expect(futureCard.locator("button[data-open-session]")).toBeEnabled();
    await expect(page.locator('#todaySections [data-today-section="upcoming"] [data-session-id]')).toHaveCount(1);
    const todayCard = page.locator('#todaySections [data-session-id="qa-counter-session"]');
    await expect(todayCard).toContainText("QA Active Today");
    await expect(page.locator('#todaySections [data-session-id="qa-today-planned"]')).toContainText("تم إسناد العملية إليك");
    await expect(page.locator('#todaySections [data-session-id="qa-today-planned"] button[data-open-session]')).toBeEnabled();
    await expect(page.locator('#todaySections [data-session-id="qa-ongoing-active"]')).toContainText("QA Ongoing Previous Day");
    await expect(page.locator("#counterWorkbench")).toBeHidden();
    await todayCard.locator("button[data-open-session]").click();
    await expect(page.locator("#counterWorkbench")).toBeVisible();
    await expect(page.locator("#counterShellOperationName")).toHaveText("QA Active Today");
    await page.locator("#openTodayBtn").click();
    await expectCounterToday(page);
    await expect(page.locator("#counterShellOperationName")).toHaveText("لا توجد عملية محددة");
  });

  test("five Counter destinations switch independently and recount remains secondary", async ({ page }) => {
    const pageErrors: string[] = [];
    page.on("pageerror", error => pageErrors.push(error.message));
    await installMockCounterSession(page);
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterLoggedIn(page);

    const nav=page.locator("#counterBottomNav");
    await expect(nav).toBeVisible();
    for(const [tab,label] of [["today","اليوم"],["count","الجرد"],["history","سجلي"],["completed","العمليات المكتملة"],["account","حسابي"]]){
      await expect(nav.locator('button[data-tab="'+tab+'"]')).toContainText(label);
    }
    await page.locator('#recountTasksDisclosure summary').click();
    await expect(page.locator("#tab-recounts")).toBeVisible();
    await nav.locator('button[data-tab="history"]').click();
    await expect(page.locator("#tab-history")).toBeVisible();
    await expect(page.locator("#myLogCards")).toBeVisible();
    await nav.locator('button[data-tab="completed"]').click();
    await expect(page.locator("#tab-completed")).toBeVisible();
    await nav.locator('button[data-tab="account"]').click();
    await expect(page.locator("#tab-account")).toBeVisible();
    await nav.locator('button[data-tab="today"]').click();
    await expectCounterToday(page);

    await page.locator("#todaySections button[data-open-session]").first().click();
    await expect(page.locator("#counterWorkbench")).toBeVisible();
    await nav.locator('button[data-tab="count"]').click();
    await expect(page.locator("#tab-count")).toBeVisible();
    for (const [id,label] of [["branchCameraBtn",/كاميرا الفرع/],["shelfCameraBtn",/كاميرا الرف/],["itemCameraBtn",/كاميرا الصنف/]] as const) {
      const cameraButton=page.locator("#"+id);
      await expect(cameraButton).toHaveAttribute("aria-label",label);
      await expect(cameraButton).toHaveText("");
      await expect(cameraButton.locator("i.fa-camera")).toHaveCount(1);
    }
    await expect(page.locator("#shelf-camera-container")).toHaveCount(0);
    await expect(page.locator("#shelf-camera-button")).toHaveCount(0);
    await expect(page.locator("#shelfCameraBtn")).toBeVisible();
    expect(pageErrors).toEqual([]);
  });


  test("Counter enforces Branch → Shelf → Item using three independent scanner fields and explicit shelf/location resets", async ({ page }) => {
    await installMockCounterSession(page);
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);
    await page.locator('#todaySections [data-session-id="qa-counter-session"] button[data-open-session]').click();
    await expect(page.locator("#counterWorkbench")).toBeVisible();

    await expect(page.locator("#branchBarcodeInput")).toBeEnabled();
    await expect(page.locator("#shelfBarcodeInput")).toBeDisabled();
    await expect(page.locator("#itemBarcodeInput")).toBeDisabled();
    await expect(page.locator("#finishShelfBtn")).toBeHidden();
    await expect(page.locator("#changeLocationBtn")).toBeHidden();

    // A shelf code in the Branch field is retained as an unresolved branch; it must never infer its parent.
    await page.locator("#branchBarcodeInput").fill("QA_LOC_A1");
    await page.locator("#branchBarcodeInput").press("Enter");
    await expect(page.locator("#unknownContextBadge")).toBeVisible();
    await expect(page.locator("#unknownContextBadge")).toContainText("الفرع غير معروف");
    await expect(page.locator("#counterSite")).toHaveValue("");
    await expect(page.locator("#shelfBarcodeInput")).toBeEnabled();
    await page.locator("#changeLocationBtn").click();
    await expect(page.locator("#unknownContextBadge")).toBeHidden();
    await expect(page.locator("#branchBarcodeInput")).toBeEnabled();

    await page.locator("#branchBarcodeInput").fill("QA_SITE_MAIN");
    await page.locator("#branchBarcodeInput").press("Enter");
    await expect(page.locator("#counterSite")).toHaveValue("qa-counter-site");
    await expect(page.locator("#shelfBarcodeInput")).toBeEnabled();
    await expect(page.locator("#itemBarcodeInput")).toBeDisabled();
    await expect(page.locator("#changeLocationBtn")).toBeVisible();

    await page.locator("#shelfBarcodeInput").fill("QA_LOC_A1");
    await page.locator("#shelfBarcodeInput").press("Enter");
    await expect(page.locator("#location")).toHaveValue("qa-counter-location");
    await expect(page.locator("#itemBarcodeInput")).toBeEnabled();
    await expect(page.locator("#finishShelfBtn")).toBeVisible();

    await page.locator("#itemBarcodeInput").fill("QA_EAN_001");
    await page.locator("#itemBarcodeInput").press("Enter");
    await expect(page.locator("#productInfo")).toBeVisible();
    await expect(page.locator("#productName")).toHaveText("QA Test Item");
    await expect(page.locator("#finishShelfBtn")).toBeDisabled();
    await expect(page.locator("#changeLocationBtn")).toBeDisabled();
    const unresolvedBranchContext = await page.evaluate(() =>
      (window as any).__countflowMockTables.count_entries.filter((row:any) => row.raw_branch_barcode === "QA_LOC_A1")
    );
    expect(unresolvedBranchContext).toHaveLength(1);
    expect(unresolvedBranchContext[0]).toMatchObject({ product_id: null, location_id: null, quantity: 0 });

    await page.locator("details.counter-session-controls > summary").click();
    await page.locator("#clearCounterDraftBtn").click();
    await expect(page.locator(".swal2-popup")).toBeVisible();
    await page.locator(".swal2-confirm").click();
    await expect(page.locator("#productInfo")).toBeHidden();
    await page.locator("#finishShelfBtn").click();
    await expect(page.locator("#shelfBarcodeInput")).toBeEnabled();
    await expect(page.locator("#itemBarcodeInput")).toBeDisabled();
    await page.locator("#shelfBarcodeInput").fill("QA_LOC_A2");
    await page.locator("#shelfBarcodeInput").press("Enter");
    await expect(page.locator("#location")).toHaveValue("qa-counter-location-2");
    await page.locator("#changeLocationBtn").click();
    await expect(page.locator("#counterSite")).toHaveValue("");
    await expect(page.locator("#location")).toHaveValue("");
    await expect(page.locator("#shelfBarcodeInput")).toBeDisabled();
    await expect(page.locator("#itemBarcodeInput")).toBeDisabled();
    const retainedBranchContext = await page.evaluate(() =>
      (window as any).__countflowMockTables.count_entries.filter((row:any) => row.raw_branch_barcode === "QA_LOC_A1")
    );
    expect(retainedBranchContext).toHaveLength(1);
    expect(retainedBranchContext[0]).toMatchObject({ product_id: null, location_id: null, quantity: 0 });
  });

  test("Counter loads descendant shelves for a department assignment without exposing sibling shelves", async ({ page }) => {
    await installMockCounterSession(page,0,"active","hierarchical");
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);
    await page.locator('#todaySections [data-session-id="qa-counter-session"] button[data-open-session]').click();
    await expect(page.locator("#counterWorkbench")).toBeVisible();
    await page.locator("#branchBarcodeInput").fill("QA_SITE_MAIN");
    await page.locator("#branchBarcodeInput").press("Enter");
    await expect(page.locator("#counterSite")).toHaveValue("qa-counter-site");
    // The Counter app keeps the selected location as a hidden id, not a select/options list.
    await expect(page.locator("#location")).toHaveAttribute("type","hidden");
    // An aggregate department is not a shelf; keep its barcode unresolved instead of linking it as a count location.
    await page.locator("#shelfBarcodeInput").fill("QA_DEPT_ASSIGNED");
    await page.locator("#shelfBarcodeInput").press("Enter");
    await expect(page.locator("#unknownContextBadge")).toBeVisible();
    await expect(page.locator("#unknownContextBadge")).toContainText("الرف غير معروف");
    await expect(page.locator("#location")).toHaveValue("");
    await page.locator("#changeLocationBtn").click();
    await page.locator("#branchBarcodeInput").fill("QA_SITE_MAIN");
    await page.locator("#branchBarcodeInput").press("Enter");
    await expect(page.locator("#counterSite")).toHaveValue("qa-counter-site");
    await page.locator("#shelfBarcodeInput").fill("QA_SHELF_ASSIGNED");
    await page.locator("#shelfBarcodeInput").press("Enter");
    await expect(page.locator("#location")).toHaveValue("qa-counter-assigned-shelf");
    await expect(page.locator("#itemBarcodeInput")).toBeEnabled();
    // Finish the assigned shelf, then prove a sibling shelf outside the assignment stays unresolved.
    await page.locator("#finishShelfBtn").click();
    await page.locator("#shelfBarcodeInput").fill("QA_SHELF_SIBLING");
    await page.locator("#shelfBarcodeInput").press("Enter");
    await expect(page.locator("#unknownContextBadge")).toBeVisible();
    await expect(page.locator("#unknownContextBadge")).toContainText("الرف غير معروف");
    await expect(page.locator("#location")).toHaveValue("");
    await expect(page.locator("#itemBarcodeInput")).toBeEnabled();
    expect(await page.evaluate(()=> (window as any).__countflowMockTables.count_entries.every((row:any)=>row.location_id!=="qa-counter-sibling-shelf"))).toBe(true);
  });

  test("Counter bottom navigation follows ERP operational-app layout on mobile and desktop", async ({ page }) => {
    await page.setViewportSize({ width: 390, height: 844 });
    await installMockCounterSession(page);
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);
    const nav=page.locator("#counterBottomNav");
    await expect(nav).toBeVisible();
    await expect(nav.locator("button")).toHaveCount(5);
    await expect(nav.locator('button[data-tab="today"]')).toHaveAttribute("aria-current","page");
    for(const size of [{width:390,height:844},{width:1280,height:900}]){
      await page.setViewportSize(size);
      const box=await nav.evaluate(element=>{
        const rect=element.getBoundingClientRect();
        const buttons=Array.from(element.querySelectorAll("button"));
        return {
          position:getComputedStyle(element).position,
          display:getComputedStyle(element).display,
          left:rect.left,right:rect.right,width:rect.width,
          viewportWidth:window.innerWidth,
          buttonWidths:buttons.map(button=>button.getBoundingClientRect().width),
          activeColor:getComputedStyle(element.querySelector("button.active")).color
        };
      });
      expect(box.position).toBe("fixed");
      expect(box.display).toBe("flex");
      expect(box.left).toBeLessThanOrEqual(1);
      expect(box.right).toBeGreaterThanOrEqual(box.viewportWidth-1);
      expect(Math.max(...box.buttonWidths)-Math.min(...box.buttonWidths)).toBeLessThan(1.5);
      expect(box.activeColor).toBe("rgb(37, 99, 235)");
    }
  });

  test("Counter offers a browser install prompt before login and handles appinstalled", async ({ page }) => {
    await installMockCounterSession(page);
    await page.goto("/countflow.html");
    const button=page.locator('#login [data-counter-install]');
    await expect(button).toBeVisible();
    await page.evaluate(()=>{
      (window as any).__counterInstallPromptCalls=0;
      const event=new Event("beforeinstallprompt",{cancelable:true});
      Object.defineProperties(event,{
        prompt:{value:async()=>{(window as any).__counterInstallPromptCalls++}},
        userChoice:{value:Promise.resolve({outcome:"accepted",platform:"web"})}
      });
      window.dispatchEvent(event);
      (window as any).__counterInstallDefaultPrevented=event.defaultPrevented;
    });
    expect(await page.evaluate(()=> (window as any).__counterInstallDefaultPrevented)).toBe(true);
    await expect(button).toContainText("تثبيت CountFlow");
    await button.click();
    await expect.poll(()=>page.evaluate(()=> (window as any).__counterInstallPromptCalls)).toBe(1);
    await page.evaluate(()=>window.dispatchEvent(new Event("appinstalled")));
    await expect(button).toBeHidden();
  });

  test("Counter opens Completed and Account directly from Today without a live operation", async ({ page }) => {
    await installMockCounterSession(page, 0, "active", "none", "visible");
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);
    const nav=page.locator("#counterBottomNav");
    await nav.locator('button[data-tab="completed"]').click();
    await expect(page.locator("#tab-completed")).toBeVisible();
    await expect(page.locator("#completedOperationsList")).toContainText("لا توجد عمليات مكتملة");
    await nav.locator('button[data-tab="account"]').click();
    await expect(page.locator("#tab-account")).toBeVisible();
    await expect(page.locator("#accountEmail")).toHaveText("qa.counter@example.invalid");
  });

  test("all five Counter destinations remain usable without an assigned operation and cannot save counts", async ({ page }) => {
    await installMockCounterSession(page, 0, "active", "none", "visible");
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);
    const nav=page.locator("#counterBottomNav");
    await nav.locator('button[data-tab="count"]').click();
    await expect(page.locator("#tab-count")).toBeVisible();
    await expect(page.locator("#counterNoSessionHint")).toContainText("اختر عملية من «عملياتي» لبدء الجرد.");
    await expect(page.locator("#openTodayBtn")).toContainText("عملياتي");
    await expect(page.locator("#saveBtn")).toBeDisabled();
    for (const selector of ["#branchBarcodeInput", "#shelfBarcodeInput", "#itemBarcodeInput", "#branchFindBtn", "#shelfFindBtn", "#itemFindBtn", "#branchCameraBtn", "#shelfCameraBtn", "#itemCameraBtn"]) {
      await expect(page.locator(selector)).toBeDisabled();
    }
    await nav.locator('button[data-tab="history"]').click();
    await expect(page.locator("#tab-history")).toBeVisible();
    await expect(page.locator("#myLogCards")).toBeVisible();
    await expect(page.locator("#myLogCards .my-log-card")).toHaveCount(0);
    await nav.locator('button[data-tab="completed"]').click();
    await expect(page.locator("#tab-completed")).toBeVisible();
    await expect(page.locator("#completedOperationsList")).toContainText("لا توجد عمليات مكتملة");
    await nav.locator('button[data-tab="account"]').click();
    await expect(page.locator("#tab-account")).toBeVisible();
    await expect(page.locator("#accountEmail")).toHaveText("qa.counter@example.invalid");
    await page.locator("#openTodayBtn").click();
    await expectCounterToday(page);
  });



  test("Counter smart product search is project-scoped, active-only, ranked, and requires an explicit selection", async ({ page }) => {
    await installMockCounterSession(page);
    await page.addInitScript(() => {
      const tables = (window as any).__countflowMockTables;
      const base = tables.count_products[0];
      tables.count_products.push(
        { ...base, id: "qa-counter-product-outsider", project_id: "qa-other-project", sku: "QA-OTHER-001", barcode: "QA_OTHER_001", name: "QA Restricted Item", is_active: true },
        { ...base, id: "qa-counter-product-inactive", sku: "QA-INACTIVE-001", barcode: "QA_INACTIVE_001", name: "QA Inactive Item", is_active: false }
      );
    });
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);
    await page.locator('#todaySections [data-session-id="qa-counter-session"] button[data-open-session]').click();
    await expect(page.locator("#counterWorkbench")).toBeVisible();
    await selectCounterSiteAndShelf(page);
    await page.locator("#itemBarcodeInput").fill("QA Test Item");
    await expect(page.locator("#itemSearchResults")).toBeVisible();
    await expect(page.locator("#itemSearchResults [data-product-search-id]")).toHaveCount(2);
    await expect(page.locator("#itemSearchResults")).not.toContainText("QA Restricted Item");
    await expect(page.locator("#itemSearchResults")).not.toContainText("QA Inactive Item");
    await expect(page.locator("#productInfo")).toBeHidden();
    const reads = await page.evaluate(() => (window as any).__countflowMockQueryCalls);
    const lookup = reads.find((query: any) => query.table === "count_products" && query.filters.some((filter: any) => filter.op === "textSearch"));
    expect(lookup).toBeTruthy();
    expect(lookup.filters).toContainEqual({ column: "project_id", op: "eq", value: "qa-counter-project" });
    expect(lookup.filters).toContainEqual({ column: "is_active", op: "eq", value: true });
    expect(lookup.filters.find((filter: any) => filter.op === "textSearch")).toMatchObject({
      column: "search_text", options: { config: "simple" },
    });
    expect(lookup.limit).toBe(20);
    await page.locator('#itemSearchResults [data-product-search-id="qa-counter-product"]').click();
    await expect(page.locator("#productInfo")).toBeVisible();
    await expect(page.locator("#productName")).toHaveText("QA Test Item");
    await expect(page.locator("#itemSearchResults")).toBeHidden();
    expect(await page.evaluate(() => (window as any).__countflowMockTables.count_entries.length)).toBe(0);
  });

  test("Counter camera uses ZXing when native BarcodeDetector is unavailable and stops cleanly", async ({ page }) => {
    await installMockCounterSession(page, 0);
    await page.route("**/@zxing/library@0.23.0/umd/index.min.js", route => route.fulfill({ status: 200, contentType: "application/javascript", body: "" }));
    await page.addInitScript(() => {
      Object.defineProperty(window, "BarcodeDetector", { configurable: true, value: undefined });
      (window as any).ZXing = { BrowserMultiFormatReader: class {
        decodeFromVideoElementContinuously(_video: HTMLVideoElement, callback: (result: any, error: any) => void) {
          (window as any).__cameraFallbackCallback = callback;
          callback({ getText: () => "QA_EAN_001" }, null);
          return Promise.resolve();
        }
        stopContinuousDecode() {}
        reset() {}
      }};
      Object.defineProperty(navigator, "mediaDevices", { configurable: true, value: {
        getUserMedia: async () => ({ getTracks: () => [{ stop: () => { (window as any).__cameraTrackStopped = true; } }] })
      }});
      Object.defineProperty(HTMLMediaElement.prototype, 'srcObject', { configurable: true, get() { return (this as any).__mockSrcObject || null; }, set(value) { (this as any).__mockSrcObject = value; } });
      HTMLMediaElement.prototype.play = function() { return Promise.resolve(); };
    });
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterLoggedIn(page);
    await selectCounterSiteAndShelf(page);
    await expect.poll(() => page.evaluate(() => typeof (window as any).__cameraFallbackCallback === "function")).toBe(true);
    await expect(page.locator("#cameraStatus")).toContainText("كاميرا الصنف جاهزة للمسح.");
    await expect(page.locator("#productInfo")).toBeVisible();
    await expect(page.locator("#productName")).toHaveText("QA Test Item");
    await page.locator("#itemCameraBtn").click();
    await expect(page.locator("#cameraStage")).toBeHidden();
    expect(await page.evaluate(() => (window as any).__cameraTrackStopped)).toBe(true);
  });

  test("Counter camera opens after shelf selection and scans items continuously with instant feedback and duplicate suppression", async ({ page }) => {
    await installMockCounterSession(page, 0);
    await page.addInitScript(() => {
      Object.defineProperty(window, "BarcodeDetector", { configurable: true, value: undefined });
      const feedback = (window as any).__counterScanFeedback = { vibrations: [] as number[], beeps: 0, suspended: 0 };
      Object.defineProperty(navigator, "vibrate", {
        configurable: true,
        value: (duration: number) => { feedback.vibrations.push(duration); return true; },
      });
      class FakeAudioContext {
        state = "running";
        currentTime = 0;
        destination = {};
        createOscillator() {
          return {
            type: "sine",
            frequency: { setValueAtTime() {} },
            connect() {},
            start() { feedback.beeps++; },
            stop() {},
            disconnect() {},
            onended: null as null | (() => void),
          };
        }
        createGain() {
          return {
            gain: { setValueAtTime() {}, exponentialRampToValueAtTime() {} },
            connect() {},
            disconnect() {},
          };
        }
        resume() { this.state = "running"; return Promise.resolve(); }
        suspend() { this.state = "suspended"; feedback.suspended++; return Promise.resolve(); }
      }
      Object.defineProperty(window, "AudioContext", { configurable: true, value: FakeAudioContext });
      (window as any).ZXing = {
        BrowserMultiFormatReader: class {
          decodeFromVideoElementContinuously(_video: HTMLVideoElement, callback: (result: any, error: any) => void) {
            (window as any).__cameraFallbackCallback = callback;
            return Promise.resolve();
          }
          stopContinuousDecode() {}
          reset() {}
        },
      };
      Object.defineProperty(navigator, "mediaDevices", { configurable: true, value: {
        getUserMedia: async () => ({ getTracks: () => [{ stop() {} }] }),
      }});
      Object.defineProperty(HTMLMediaElement.prototype, "srcObject", {
        configurable: true,
        get() { return (this as any).__mockSrcObject || null; },
        set(value) { (this as any).__mockSrcObject = value; },
      });
      HTMLMediaElement.prototype.play = function() { return Promise.resolve(); };
    });
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterLoggedIn(page);

    // No camera-button tap: a validated terminal rack selection starts scanning.
    await selectCounterSiteAndShelf(page);
    await expect(page.locator("#cameraStage")).toBeVisible();
    await expect.poll(() => page.evaluate(() => typeof (window as any).__cameraFallbackCallback)).toBe("function");
    await expect(page.locator("#itemBarcodeInput")).toBeEnabled();

    const scan = async (code: string) => page.evaluate((value: string) => {
      (window as any).__cameraFallbackCallback?.({ getText: () => value }, null);
    }, code);

    await scan("QA_EAN_001");
    await expect(page.locator("#productName")).toHaveText("QA Test Item");
    await expect(page.locator("#cameraStatus")).toContainText("كاميرا الصنف جاهزة للمسح.");
    await expect.poll(() => page.evaluate(() => {
      const state = (window as any).__counterScanFeedback;
      return { vibrations: state.vibrations.length, beeps: state.beeps };
    })).toEqual({ vibrations: 1, beeps: 1 });

    await scan("QA_EAN_001"); // Repeated decoded frame is ignored before feedback.
    await expect(page.locator("#quantity")).toHaveValue("1");
    await expect.poll(() => page.evaluate(() => {
      const state = (window as any).__counterScanFeedback;
      return { vibrations: state.vibrations.length, beeps: state.beeps };
    })).toEqual({ vibrations: 1, beeps: 1 });

    await page.locator("#saveBtn").click();
    await expect.poll(() => page.evaluate(() => (window as any).__countflowMockTables.count_entries.length)).toBe(1);
    await scan("QA_EAN_002");
    await expect(page.locator("#productName")).toHaveText("QA Test Item 2");
    await expect(page.locator("#cameraStage")).toBeVisible();
    await expect(page.locator("#itemCameraBtn")).toHaveAttribute("aria-expanded", "true");
    await expect.poll(() => page.evaluate(() => {
      const state = (window as any).__counterScanFeedback;
      return { vibrations: state.vibrations.length, beeps: state.beeps };
    })).toEqual({ vibrations: 2, beeps: 2 });

    // Finish the shelf, scan the next one through the still-open camera,
    // then continue with items without manually reopening the camera.
    await page.locator("#saveBtn").click();
    await expect.poll(() => page.evaluate(() => (window as any).__countflowMockTables.count_entries.length)).toBe(2);
    await page.locator("#finishShelfBtn").click();
    await expect(page.locator("#shelfBarcodeInput")).toBeEnabled();
    await scan("QA_LOC_A2");
    await expect(page.locator("#location")).toHaveValue("qa-counter-location-2");
    await expect(page.locator("#cameraStatus")).toContainText("كاميرا الصنف جاهزة للمسح.");
    await expect(page.locator("#cameraStage")).toBeVisible();
    await scan("QA_EAN_001");
    await expect(page.locator("#productName")).toHaveText("QA Test Item");
    await expect.poll(() => page.evaluate(() => {
      const state = (window as any).__counterScanFeedback;
      return { vibrations: state.vibrations.length, beeps: state.beeps };
    })).toEqual({ vibrations: 4, beeps: 4 });
  });

  test("Counter requests camera permission before remote decoder loading and keeps preview usable when decoding is unavailable", async ({ page }) => {
    await installMockCounterSession(page, 0);
    await page.route("**/@zxing/library@0.23.0/umd/index.min.js", route =>
      route.fulfill({ status: 200, contentType: "application/javascript", body: "" })
    );
    await page.addInitScript(() => {
      Object.defineProperty(window, "ZXing", {
        configurable: true,
        get: () => undefined,
        set: (_value: unknown) => { (window as any).__remoteZXingLoadAttempted = true; },
      });
      const originalAppendChild = Node.prototype.appendChild;
      Node.prototype.appendChild = function(node) {
        if (node instanceof HTMLScriptElement && String(node.src).includes("@zxing/library@0.23.0/umd/index.min.js")) {
          (window as any).__cameraDecoderRequested = true;
        }
        return originalAppendChild.call(this, node);
      };
      Object.defineProperty(window, "BarcodeDetector", { configurable: true, value: undefined });
      Object.defineProperty(navigator, "mediaDevices", { configurable: true, value: {
        getUserMedia: async () => {
          (window as any).__cameraPermissionBeforeDecoder = !(window as any).__cameraDecoderRequested;
          return { getTracks: () => [{ stop: () => { (window as any).__cameraTrackStopped = true; } }] };
        }
      }});
      Object.defineProperty(HTMLMediaElement.prototype, "srcObject", { configurable: true, get() { return (this as any).__mockSrcObject || null; }, set(value) { (this as any).__mockSrcObject = value; } });
      HTMLMediaElement.prototype.play = function() { return Promise.resolve(); };
    });
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterLoggedIn(page);
    await selectCounterSiteAndShelf(page);
    await expect(page.locator("#cameraStage")).toBeVisible();
    await expect(page.locator("#cameraStatus")).toContainText("قارئ الباركود غير متاح");
    expect(await page.evaluate(() => (window as any).__cameraPermissionBeforeDecoder)).toBe(true);
    await expect(page.locator("#itemCameraBtn")).toBeEnabled();
    await page.locator("#itemCameraBtn").click();
    await expect(page.locator("#cameraStage")).toBeHidden();
    expect(await page.evaluate(() => (window as any).__cameraTrackStopped)).toBe(true);
  });

  test("My Log shows aggregated product-location cards and duplicate highlighting", async ({ page }) => {
    await installMockCounterSession(page, 8);
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterLoggedIn(page);
    await page.locator('#counterBottomNav button[data-tab="history"]').click();
    await expect(page.locator("#myLogCards .my-log-card")).toHaveCount(4);
    await expect(page.locator("#myLogCards .duplicate-card")).toHaveCount(4);
    const first=page.locator("#myLogCards .my-log-card").first();
    await expect(first).toContainText("QA Test Item");
    const cardTotals=await page.locator("#myLogCards .my-log-card").evaluateAll((cards:any[])=>cards.map(card=>({
      key:card.dataset.mylogProduct+"|"+card.dataset.mylogLocation,
      total:card.querySelector(".my-log-card-total")?.textContent?.trim()
    })));
    expect(cardTotals).toHaveLength(4);
    const displayedTotals=Object.fromEntries(cardTotals.map((card:any)=>[card.key,card.total]));
    expect(displayedTotals["qa-counter-product|qa-counter-location"]).toBe((24).toLocaleString("ar-EG",{maximumFractionDigits:6})+" pcs");
    expect(displayedTotals["qa-counter-product|qa-counter-location-2"]).toBe((24).toLocaleString("ar-EG",{maximumFractionDigits:6})+" pcs");
    expect(displayedTotals["qa-counter-product-2|qa-counter-location"]).toBe((20).toLocaleString("ar-EG",{maximumFractionDigits:6})+" pcs");
    expect(displayedTotals["qa-counter-product-2|qa-counter-location-2"]).toBe((20).toLocaleString("ar-EG",{maximumFractionDigits:6})+" pcs");
    await expect(first.locator(".my-log-card-total")).toContainText("pcs");
    const style=await first.evaluate(element=>({background:getComputedStyle(element).backgroundColor,border:getComputedStyle(element).borderTopColor,width:getComputedStyle(element).borderTopWidth}));
    expect(style.background).toBe("rgb(254, 243, 199)");
    expect(style.border).toBe("rgb(220, 38, 38)");
    expect(style.width).toBe("2px");
    await expect(first).toContainText("⚠️");
    await first.click();
    await expect(page.locator("#myLogDetailModal")).toBeVisible();
    await expect(page.locator("#myLogDetailContent")).toContainText("الباركود:");
    await expect(page.locator("#myLogDetailContent")).toContainText("الإجمالي النهائي");
    for(const action of ["bulk","piece","unit","delete"]) {
      await expect(page.locator('#myLogDetailContent [data-mylog-action="'+action+'"]')).toBeVisible();
    }
  });

  test("My Log Bulk, piece, unit and delete actions append corrections and preserve original count events", async ({ page }) => {
    await installMockCounterSession(page, 4);
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterLoggedIn(page);
    await page.locator('#counterBottomNav button[data-tab="history"]').click();
    const first=page.locator("#myLogCards .my-log-card").first();
    const productId=await first.getAttribute("data-mylog-product");
    const locationId=await first.getAttribute("data-mylog-location");
    expect(productId).toBeTruthy();expect(locationId).toBeTruthy();
    const card=()=>page.locator('#myLogCards .my-log-card[data-mylog-product="'+productId+'"][data-mylog-location="'+locationId+'"]');
    const before=await page.evaluate(()=>(window as any).__countflowMockTables.count_entries.map((row:any)=>({
      id:row.id,quantity:row.quantity,base_quantity:row.base_quantity,entry_kind:row.entry_kind||"count"
    })));
    const factor=await page.evaluate((id:string)=>{
      const item=(window as any).__countflowMockTables.count_products.find((row:any)=>row.id===id);
      return Number(item?.units?.find((row:any)=>row.name==="case")?.factor_to_base||0);
    },productId!);
    expect(factor).toBeGreaterThan(0);

    await card().click();
    await expect(page.locator("#myLogDetailModal")).toBeVisible();
    for(const action of ["bulk","piece","unit","delete"]) await expect(page.locator('[data-mylog-action="'+action+'"]')).toBeVisible();
    await page.locator("#myLogBulkQuantity").fill("17");
    await page.locator('[data-mylog-action="bulk"]').click();
    await expect(card().locator(".my-log-card-total")).toHaveText((17).toLocaleString("ar-EG",{maximumFractionDigits:6})+" pcs");

    await card().click();
    await page.locator("#myLogPieceQuantity").fill("2");
    await page.locator('[data-mylog-action="piece"]').click();
    await expect(card().locator(".my-log-card-total")).toHaveText((19).toLocaleString("ar-EG",{maximumFractionDigits:6})+" pcs");

    await card().click();
    await page.locator("#myLogExtraUnit").selectOption("case");
    await page.locator("#myLogExtraQuantity").fill("2");
    await page.locator('[data-mylog-action="unit"]').click();
    const afterUnit=19+2*factor;
    await expect(card().locator(".my-log-card-total")).toHaveText(afterUnit.toLocaleString("ar-EG",{maximumFractionDigits:6})+" pcs");

    await card().click();
    await page.locator('[data-mylog-action="delete"]').click();
    await expect(page.locator(".swal2-popup")).toBeVisible();
    const deleteConfirmation=page.locator(".swal2-container:visible");
    await expect(deleteConfirmation).toBeVisible();
    await expect(deleteConfirmation).toHaveCSS("z-index","1300");
    await deleteConfirmation.locator(".swal2-confirm").click();
    await expect(card()).toHaveCount(0);

    const state=await page.evaluate(() => ({
      calls:(window as any).__countflowMockCalls,
      rows:(window as any).__countflowMockTables.count_entries
    }));
    const correctionCalls=state.calls.filter((call:any)=>call.name==="count_record_correction_entry");
    expect(correctionCalls.map((call:any)=>call.args.p_correction_action)).toEqual(["bulk_replace","add_piece","add_unit","delete_card"]);
    expect(correctionCalls[0].args).toMatchObject({p_target_quantity:17,p_input_quantity:null});
    expect(correctionCalls[1].args).toMatchObject({p_target_quantity:null,p_input_quantity:2,p_input_unit:"pcs"});
    expect(correctionCalls[2].args).toMatchObject({p_target_quantity:null,p_input_quantity:2,p_input_unit:"case"});
    expect(correctionCalls[3].args).toMatchObject({p_target_quantity:0,p_input_quantity:null});
    const correctionRows=state.rows.filter((row:any)=>row.entry_kind==="correction");
    expect(correctionRows).toHaveLength(4);
    expect(correctionRows.map((row:any)=>row.correction_action)).toEqual(["bulk_replace","add_piece","add_unit","delete_card"]);
    const originals=state.rows.filter((row:any)=>before.some((prior:any)=>prior.id===row.id)).map((row:any)=>({
      id:row.id,quantity:row.quantity,base_quantity:row.base_quantity,entry_kind:row.entry_kind||"count"
    }));
    expect(originals).toEqual(before);
    expect(correctionRows[2].base_quantity).toBe(2*factor);
    expect(correctionRows[3].correction_target_quantity).toBe(0);
  });
 
  test("Counter unified status bar reflects online, busy, paused, Draft, Queued and Rejected states", async ({ page }) => {
    await installMockCounterSession(page, 2);
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterLoggedIn(page);
    await expect(page.locator("#counterStatusBar")).toBeVisible();
    await expect(page.locator("#counterConnectionLabel")).toHaveText("متصل");
    await expect(page.locator("#counterSyncLabel")).toHaveText("Committed");
    await expect(page.locator("#counterSessionLabel")).toHaveText("جاهز");

    await page.locator("details.counter-session-controls > summary").click();
    await page.locator("#pauseCounterBtn").click();
    await expect(page.locator("#counterSessionLabel")).toHaveText("متوقف");
    await expect(page.locator("#counterPausedNote")).toBeHidden();
    await page.locator("#resumeCounterBtn").click();
    await expect(page.locator("#counterSessionLabel")).toHaveText("جاهز");

    await selectCounterSiteAndShelf(page);
    await page.evaluate(() => {
      const pendingRequest = new Promise((_, reject) => {
        (window as any).__rejectQACameraRequest = () =>
          reject(new DOMException("QA camera permission response", "NotAllowedError"));
      });
      Object.defineProperty(navigator,"mediaDevices",{configurable:true,value:{getUserMedia:()=>pendingRequest}});
    });
    await page.locator("#itemCameraBtn").click();
    await expect(page.locator("#counterSessionLabel")).toHaveText("مشغول");
    await page.evaluate(() => (window as any).__rejectQACameraRequest?.());
    await expect(page.locator("#counterSessionLabel")).toHaveText("جاهز");

    await page.locator("#itemBarcodeInput").fill("QA_EAN_001");
    await page.locator("#itemBarcodeInput").press("Enter");
    await expect(page.locator("#productInfo")).toBeVisible();
    await expect(page.locator("#counterSyncLabel")).toHaveText("Draft");
    await page.locator("#clearCounterDraftBtn").click();
    await expect(page.locator(".swal2-popup")).toBeVisible();
    await page.locator(".swal2-confirm").click();
    await expect(page.locator("#productInfo")).toBeHidden();
    await expect(page.locator("#counterSyncLabel")).toHaveText("Committed");

    await page.context().setOffline(true);
    await expect(page.locator("#counterConnectionLabel")).toHaveText("غير متصل");
    await page.context().setOffline(false);
    await expect(page.locator("#counterConnectionLabel")).toHaveText("متصل");

    await page.locator('#counterBottomNav button[data-tab="history"]').click();
    await page.locator("#myLogCards .my-log-card").first().click();
    await page.context().setOffline(true);
    await page.locator("#myLogBulkQuantity").fill("25");
    await page.locator('[data-mylog-action="bulk"]').click();
    await expect(page.locator("#myLogDetailModal")).toBeHidden();
    await expect(page.locator("#counterSyncLabel")).toHaveText("Queued");
    await page.evaluate(() => (window as any).__countflowRejectNextCorrection = true);
    await page.context().setOffline(false);
    await expect(page.locator("#counterConnectionLabel")).toHaveText("متصل");
    await expect(page.locator("#counterSyncLabel")).toHaveText("Rejected",{timeout:15000});
  });
});

test.describe("CountFlow counter local unit totals", () => {
  test("Blind Count saves a registered alternate unit offline without a book-balance confirmation", async ({ page }) => {
    await installMockCounterSession(page);
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterLoggedIn(page);

    await selectCounterSiteAndShelf(page);
    await page.locator("#fastMode").uncheck();
    await page.locator("#itemBarcodeInput").fill("QA_CASE_12");
    await page.locator("#itemBarcodeInput").press("Enter");
    await expect(page.locator("#unit")).toHaveValue("case");
    await page.locator("#quantity").fill("2");

    await page.context().setOffline(true);
    await page.locator("#saveBtn").click();
    await expect(page.locator(".swal2-popup")).toBeHidden();
    await expect(page.locator("#counterBottomNav")).toHaveCSS("pointer-events","auto");
    await expect(page.locator("#productInfo")).toBeHidden({ timeout: 10000 });

    const pending=await page.evaluate(async()=>{
      const opened=await new Promise<IDBDatabase>((resolve,reject)=>{const request=indexedDB.open("countflow-offline-v1",3);request.onsuccess=()=>resolve(request.result);request.onerror=()=>reject(request.error)});
      const rows=await new Promise<any[]>((resolve,reject)=>{const request=opened.transaction("queue").objectStore("queue").getAll();request.onsuccess=()=>resolve(request.result);request.onerror=()=>reject(request.error)});
      opened.close();return rows;
    });
    expect(pending).toHaveLength(1);
    expect(pending[0]).toMatchObject({product_id:"qa-counter-product",quantity:2,unit:"case"});
    await page.locator('#counterBottomNav button[data-tab="history"]').click();
    await expect(page.locator("#myLogCards")).toBeVisible();
    expect(await page.evaluate(() => (window as any).__countflowMockTables.count_entries.length)).toBe(0);
    expect(await page.evaluate(() => (window as any).__countflowMockCalls.filter((call: any) => call.name === "count_record_entry").length)).toBe(0);
  });
});

test.describe("CountFlow counter", () => {
  test("G19C1 Counter manually captures a description-only unknown item offline and syncs the queued row", async ({ page }) => {
   await installMockCounterSession(page);
   await page.goto("/countflow.html");
   await page.locator("#email").fill("qa.counter@example.invalid");
   await page.locator("#password").fill("qa-counter-password");
   await page.locator("#loginBtn").click();
   await expectCounterLoggedIn(page);
   await expect(page.locator("#counterAssignedLocationHeader")).toContainText("موقعك: QA Main Warehouse");
   await page.locator("#branchBarcodeInput").fill("QA_SITE_MAIN");
   await page.locator("#branchBarcodeInput").press("Enter");
   await expect(page.locator("#counterSite")).toHaveValue("qa-counter-site");
   await page.locator("#shelfLocationSelect").selectOption("qa-counter-location");
   await expect(page.locator("#location")).toHaveValue("qa-counter-location");
   await expect(page.locator("#unknownItemOpenBtn")).toBeEnabled();
   await page.context().setOffline(true);
   await page.locator("#unknownItemOpenBtn").click();
   await expect(page.locator("#unknownItemModal")).toBeVisible();
   await page.locator("#unknownItemDescription").fill("عبوة بلاستيكية شفافة 500 مل");
   await page.locator("#unknownItemQuantity").fill("3");
   await page.locator("#unknownItemKind").selectOption("piece");
   await expect(page.locator("#unknownItemUnit")).toHaveValue("وحدة");
   await expect(page.locator("#unknownItemUnit")).toHaveAttribute("readonly","");
   await page.locator("#unknownItemNotes").fill("الوحدة المطلوبة: قطعة. الملصق ممسوح ولا يظهر باركود");
   await page.locator("#unknownItemSaveBtn").click();
   await expect(page.locator("#unknownItemModal")).toBeHidden();
   const offlineState=await page.evaluate(async()=>{
     const opened=await new Promise<IDBDatabase>((resolve,reject)=>{const request=indexedDB.open("countflow-offline-v1",3);request.onsuccess=()=>resolve(request.result);request.onerror=()=>reject(request.error)});
     const rows=await new Promise<any[]>((resolve,reject)=>{const request=opened.transaction("queue").objectStore("queue").getAll();request.onsuccess=()=>resolve(request.result);request.onerror=()=>reject(request.error)});
     opened.close();
     return {rows,tables:(window as any).__countflowMockTables.count_entries};
   });
   expect(offlineState.rows).toHaveLength(1);
   expect(offlineState.rows[0]).toMatchObject({entry_kind:"unknown_count_entry",product_id:null,raw_barcode:null,quantity:3,unit:"وحدة",location_id:"qa-counter-location"});
   expect(offlineState.rows[0].note).toContain("وصف مجهول: عبوة بلاستيكية شفافة 500 مل");
   expect(offlineState.rows[0].note.replace(/\s+/g," ")).toContain("الوحدة المطلوبة: قطعة. الملصق ممسوح ولا يظهر باركود");
   expect(offlineState.tables).toHaveLength(0);
   await page.context().setOffline(false);
   await page.evaluate(()=>window.dispatchEvent(new Event("online")));
   await expect.poll(()=>page.evaluate(()=> (window as any).__countflowMockTables.count_entries.length)).toBe(1);
   const synced=await page.evaluate(()=> (window as any).__countflowMockTables.count_entries[0]);
   expect(synced).toMatchObject({product_id:null,raw_barcode:null,quantity:3,unit:"وحدة",location_id:"qa-counter-location"});
   expect(synced.note.replace(/\s+/g," ")).toContain("الوحدة المطلوبة: قطعة. الملصق ممسوح ولا يظهر باركود");
   await expect.poll(async()=>page.evaluate(async()=>{
     const opened=await new Promise<IDBDatabase>((resolve,reject)=>{const request=indexedDB.open("countflow-offline-v1",3);request.onsuccess=()=>resolve(request.result);request.onerror=()=>reject(request.error)});
     const rows=await new Promise<any[]>((resolve,reject)=>{const request=opened.transaction("queue").objectStore("queue").getAll();request.onsuccess=()=>resolve(request.result);request.onerror=()=>reject(request.error)});
     opened.close();return rows.length;
   })).toBe(0);
   expect(await page.evaluate(()=> (window as any).__countflowMockCalls.some((call:any)=>call.name==="count_record_entry"))).toBe(false);
 });

 test("G18 Counter selects a bin from the assigned subtree, caches locations offline and records the bin location_id", async ({ page }) => {
  await installMockCounterSession(page);
  await page.addInitScript(() => {
    const rows = (window as any).__countflowMockTables.count_locations;
    const shelf = rows.find((row:any) => row.id === "qa-counter-location");
    rows.push({
      id: "qa-counter-bin", project_id: shelf.project_id, name: "QA Bin 01",
      code: "QA_G18_BIN_01", location_type: "bin", parent_id: shelf.id, sort_order: 1,
    });
  });
  await page.goto("/countflow.html");
  await page.locator("#email").fill("qa.counter@example.invalid");
  await page.locator("#password").fill("qa-counter-password");
  await page.locator("#loginBtn").click();
  await expectCounterLoggedIn(page);
  await page.locator("#branchBarcodeInput").fill("QA_SITE_MAIN");
  await page.locator("#branchBarcodeInput").press("Enter");
  await expect(page.locator("#counterSite")).toHaveValue("qa-counter-site");
  await expect(page.locator("#shelfLocationSelect")).toBeEnabled();
  await expect(page.locator("#shelfLocationSelect option[value='qa-counter-bin']")).toContainText("QA Bin 01");
  await page.locator("#shelfLocationSelect").selectOption("qa-counter-bin");
  await expect(page.locator("#location")).toHaveValue("qa-counter-bin");
  await expect(page.locator("#itemBarcodeInput")).toBeEnabled();
  const cached = await page.evaluate(async () => {
    const opened = await new Promise<IDBDatabase>((resolve,reject) => {
      const request = indexedDB.open("countflow-offline-v1",3);
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    const rows = await new Promise<any[]>((resolve,reject) => {
      const request = opened.transaction("counter_state").objectStore("counter_state").getAll();
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    opened.close();
    return rows.map(row => row.location_cache).find(Boolean);
  });
  expect(cached?.locations?.some((row:any)=>row.id==="qa-counter-bin")).toBe(true);
  await page.locator("#itemBarcodeInput").fill("QA_EAN_001");
  await page.locator("#itemBarcodeInput").press("Enter");
  await expect(page.locator("#productInfo")).toBeVisible();
  await page.locator("#quantity").fill("4");
  await page.locator("#saveBtn").click();
  const confirmDiscrepancy = page.locator(".swal2-confirm");
  if (await confirmDiscrepancy.count()) await confirmDiscrepancy.click();
  await expect.poll(() => page.evaluate(() => (window as any).__countflowMockTables.count_entries.length)).toBe(1);
  const saved = await page.evaluate(() => (window as any).__countflowMockTables.count_entries);
  expect(saved).toHaveLength(1);
  expect(saved[0]).toMatchObject({product_id:"qa-counter-product",quantity:4,location_id:"qa-counter-bin"});
});

test("mock-only Counter resolves a primary item barcode to the base unit without creating a count", async ({ page }) => {
    await installMockCounterSession(page);
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterLoggedIn(page);
    await selectCounterSiteAndShelf(page);
    await page.locator("#itemBarcodeInput").fill("QA_EAN_001");
    await page.locator("#itemBarcodeInput").press("Enter");
    await expect(page.locator("#unit")).toHaveValue("pcs");
    await expect(page.locator("#quantity")).toHaveValue("1");
    page.once("dialog", dialog => dialog.accept());
    await page.locator("details.counter-session-controls > summary").click();
    await page.locator("#clearCounterDraftBtn").click();
    expect(await page.evaluate(() => (window as any).__countflowMockTables.count_entries.length)).toBe(0);
  });

  test("Fast Scan is ON by default, rejects alternative-unit barcodes, and saves product counts in the base unit", async ({ page }) => {
    await installMockCounterSession(page);
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterLoggedIn(page);

    await expect(page.locator("#fastMode")).toBeChecked();
    await expect(page.locator("#fastModeBadge")).toHaveText("ON · BASE UNIT ONLY");
    await expect(page.locator("#fastModeHint")).toContainText("العد بالوحدة الأساسية؛ الوحدات الأخرى من «سجلي».");
    await selectCounterSiteAndShelf(page);

    await page.locator("#itemBarcodeInput").fill("QA_CASE_12");
    await page.locator("#itemBarcodeInput").press("Enter");
    await expect(page.locator(".swal2-popup")).toBeVisible();
    await expect(page.locator(".swal2-html-container")).toContainText("Fast Scan يسمح بالوحدة الأساسية فقط. أوقفه لاختيار وحدة بديلة.");
    await page.locator(".swal2-confirm").click();
    await expect(page.locator("#productInfo")).toBeHidden();
    expect(await page.evaluate(() => (window as any).__countflowMockTables.count_entries.length)).toBe(0);

    await page.locator("#itemBarcodeInput").fill("QA_EAN_001");
    await page.locator("#itemBarcodeInput").press("Enter");
    await expect(page.locator("#productInfo")).toBeVisible();
    await expect(page.locator("#productName")).toHaveText("QA Test Item");
    await expect(page.locator("#unit")).toHaveValue("pcs");
    await expect(page.locator("#unit")).toBeDisabled();
    await expect(page.locator("#unitField")).toBeHidden();
    await expect(page.locator("#fastMode")).toBeChecked();

    // The expected balance is 48 pcs; Enter must use the Fast Scan save path and persist the base unit.
    await page.locator("#quantity").fill("48");
    await page.locator("#quantity").press("Enter");
    await expect(page.locator("#productInfo")).toBeHidden({ timeout: 15000 });
    const rows = await page.evaluate(() => (window as any).__countflowMockTables.count_entries);
    expect(rows).toHaveLength(1);
    expect(rows[0]).toMatchObject({ product_id: "qa-counter-product", quantity: 48, unit: "pcs", base_quantity: 48 });
    const recordCalls = await page.evaluate(() => (window as any).__countflowMockCalls.filter((call: any) => call.name === "count_record_entry"));
    expect(recordCalls).toHaveLength(1);
    expect(recordCalls[0].args).toMatchObject({ p_quantity: 48, p_unit: "pcs", p_scan_code: "QA_EAN_001" });
  });

  test("G20 Blind Count: alternative units and pause/resume work while expected balances stay hidden", async ({ page }) => {
    await installMockCounterSession(page);
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();

    await expectCounterLoggedIn(page);
    await expect(page.locator("#tab-count")).toBeVisible();

    await page.locator("#branchBarcodeInput").fill("QA_INVALID_LOC");
    await page.locator("#branchBarcodeInput").press("Enter");
    await expect(page.locator("#unknownContextBadge")).toContainText("الفرع غير معروف");
    await expect.poll(() => page.evaluate(() =>
      (window as any).__countflowMockTables.count_entries.filter((row:any)=>row.raw_branch_barcode==="QA_INVALID_LOC").length
    )).toBe(1);
    await page.locator("#changeLocationBtn").click();
    await expect(page.locator("#unknownContextBadge")).toBeHidden();
    await expect(page.locator("#counterSite")).toHaveValue("");
    await selectCounterSiteAndShelf(page);
    await page.locator("#fastMode").uncheck();

    await page.locator("#itemBarcodeInput").fill("QA_CASE_12");
    await page.locator("#itemBarcodeInput").press("Enter");
    await expect(page.locator("#unit")).toHaveValue("case");
    await expect(page.locator("#expectedPanel")).toBeHidden();
    // Blind Count remains in force even though the legacy test session flag is true.
    await expect(page.locator("#shelfBarcodeInput")).toBeDisabled();
    await expect(page.locator("#location")).toHaveValue("qa-counter-location");
    await expect(page.locator("#itemBarcodeInput")).toBeEnabled();
    await expect(page.locator("#productInfo")).toBeVisible();
    await expect(page.locator("#finishShelfBtn")).toBeDisabled();
    await expect(page.locator("#quantity")).toHaveValue("1");
    await expect(page.locator("#fastMode")).not.toBeChecked();

    await page.locator("#quantity").fill("3");
    await page.locator("details.counter-session-controls > summary").click();
    await page.locator("#pauseCounterBtn").click();
    await expect(page.locator("#counterSessionLabel")).toHaveText("متوقف");
    await expect(page.locator("#counterPausedNote")).toBeHidden();
    const persistedDrafts = await page.evaluate(async () => await new Promise<any[]>((resolve, reject) => {
      const request = indexedDB.open("countflow-offline-v1", 3);
      request.onerror = () => reject(request.error);
      request.onsuccess = () => {
        const database = request.result;
        if (!database.objectStoreNames.contains("counter_state")) {
          database.close();
          reject(new Error("counter_state object store is missing"));
          return;
        }
        const read = database.transaction("counter_state", "readonly").objectStore("counter_state").getAll();
        read.onsuccess = () => { const rows = read.result || []; database.close(); resolve(rows); };
        read.onerror = () => { const error = read.error; database.close(); reject(error); };
      };
    }));
    expect(persistedDrafts).toHaveLength(1);
    expect(persistedDrafts[0].paused).toBe(true);
    expect(persistedDrafts[0].quantity).toBe("3");
    expect(persistedDrafts[0].fast_mode).toBe(false);
    expect(persistedDrafts[0].product_location_id).toBe("qa-counter-location");

    await page.locator("#quantity").evaluate((element: HTMLInputElement) => { element.value = "999"; });
    await page.locator("#fastMode").evaluate((element: HTMLInputElement) => { element.checked = true; });
    await page.locator("#location").evaluate((element: HTMLSelectElement) => { element.value = "qa-counter-location-2"; });
    await page.locator("#resumeCounterBtn").click();
    await expect(page.locator("#counterSessionLabel")).toHaveText("جاهز");
    await expect(page.locator("#counterPausedNote")).toBeHidden();
    await expect(page.locator("#quantity")).toHaveValue("3");
    await expect(page.locator("#fastMode")).not.toBeChecked();
    await expect(page.locator("#location")).toHaveValue("qa-counter-location");
    await expect(page.locator("#itemBarcodeInput")).toBeEnabled();
    await expect(page.locator("#expectedPanel")).toBeHidden();

    const expectedRpcCalls = await page.evaluate(() =>
      (window as any).__countflowMockCalls.filter((call:any)=>call.name==="count_get_counter_expected_balance")
    );
    expect(expectedRpcCalls).toHaveLength(0);
    await page.locator("#saveBtn").click();
    await expect(page.locator("#productInfo")).toBeHidden({ timeout: 15000 });

    const retainedUnknownBranch = await page.evaluate(() =>
      (window as any).__countflowMockTables.count_entries.filter((row:any) => row.raw_branch_barcode === "QA_INVALID_LOC")
    );
    expect(retainedUnknownBranch).toHaveLength(1);
    expect(retainedUnknownBranch[0]).toMatchObject({ product_id: null, location_id: null, quantity: 0 });

    await page.locator('#counterBottomNav button[data-tab="history"]').click();
    await expect(page.locator("#myLogCards .my-log-card")).toBeVisible();
    const savedEntries = await page.evaluate(() => (window as any).__countflowMockTables.count_entries);
    expect(savedEntries).toHaveLength(2);
    expect(savedEntries.filter((row:any) => row.raw_branch_barcode === "QA_INVALID_LOC")).toHaveLength(1);
    const saved = savedEntries.find((row:any) => row.product_id === "qa-counter-product");
    expect(saved).toMatchObject({ quantity: 3, unit: "case", base_quantity: 36, location_id: "qa-counter-location" });
  });

  test("G19B authenticated assigned Counter sees an operation card in Today before opening it", async ({ page }) => {
    requireEnv(baseUrl, counterEmail, counterPassword);
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto("/countflow.html");
    await page.locator("#email").fill(counterEmail);
    await page.locator("#password").fill(counterPassword);
    await page.locator("#loginBtn").click();
    await expect(page.locator("#login")).toBeHidden({ timeout: 20000 });
    await expect(page.locator("#todayView")).toBeVisible({ timeout: 20000 });
    await expect(page.locator("#counterWorkbench")).toBeHidden();
    const assignedCards = page.locator("#todaySections .today-card[data-session-id]");
    await expect(assignedCards.first()).toBeVisible({ timeout: 20000 });
    await expect(assignedCards.first().locator("h3")).not.toBeEmpty();
    const mobileWidth = await page.evaluate(() => ({ viewport: window.innerWidth, document: document.documentElement.scrollWidth }));
    expect(mobileWidth.document).toBeLessThanOrEqual(mobileWidth.viewport + 1);
  });

  test("authenticates and loads the field-counting workspace", async ({ page }) => {
    requireEnv(baseUrl, counterEmail, counterPassword);
    await page.goto("/countflow.html");
    await page.locator("#email").fill(counterEmail);
    await page.locator("#password").fill(counterPassword);
    await page.locator("#loginBtn").click();

    await expectCounterLoggedIn(page, 20000);
    await expect(page.locator("#headerLogoutBtn")).toBeVisible();
    await expect(page.locator("#tab-count")).toBeVisible();
    await expect(page.locator("#branchBarcodeInput")).toBeVisible();
    await expect(page.locator("#location")).toBeVisible();
    await expect(page.locator("#quantity")).toBeVisible();
  });

  test("location barcode selection and repeated same-product scan increment quantity without saving", async ({ page }) => {
    const siteCode = process.env.COUNTFLOW_TEST_SITE_CODE || "";
    const shelfCode = process.env.COUNTFLOW_TEST_LOCATION_CODE || "";
    const productBarcode = process.env.COUNTFLOW_TEST_PRODUCT_BARCODE || "";
    requireEnv(baseUrl, counterEmail, counterPassword, siteCode, shelfCode, productBarcode);

    await page.goto("/countflow.html");
    await page.locator("#email").fill(counterEmail);
    await page.locator("#password").fill(counterPassword);
    await page.locator("#loginBtn").click();
    await expectCounterLoggedIn(page, 20000);

    await page.locator("#branchBarcodeInput").fill(siteCode);
    await page.locator("#branchBarcodeInput").press("Enter");
    await expect(page.locator("#counterSite")).not.toHaveValue("");
    await page.locator("#shelfBarcodeInput").fill(shelfCode);
    await page.locator("#shelfBarcodeInput").press("Enter");
    await expect(page.locator("#location")).not.toHaveValue("");

    await page.locator("#itemBarcodeInput").fill(productBarcode);
    await page.locator("#itemBarcodeInput").press("Enter");
    await expect(page.locator("#quantity")).toHaveValue("1");
    await page.locator("#itemBarcodeInput").fill(productBarcode);
    await page.locator("#itemBarcodeInput").press("Enter");
    await expect(page.locator("#quantity")).toHaveValue("2");
    await page.locator("details.counter-session-controls > summary").click();
    await page.locator("#pauseCounterBtn").click();
    await expect(page.locator("#counterSessionLabel")).toHaveText("متوقف");
    await expect(page.locator("#counterPausedNote")).toBeHidden();
    await expect(page.locator("#saveBtn")).toBeDisabled();
    await page.locator("#resumeCounterBtn").click();
    await expect(page.locator("#counterSessionLabel")).toHaveText("جاهز");
    await expect(page.locator("#counterPausedNote")).toBeHidden();
    await expect(page.locator("#quantity")).toHaveValue("2");
    await page.locator('#counterBottomNav button[data-tab="history"]').click();
    await expect(page.locator("#myLogCards")).toBeVisible();
    await page.locator('#counterBottomNav button[data-tab="count"]').click();
    page.once("dialog", dialog => dialog.accept());
    await page.locator("#clearCounterDraftBtn").click();

    // Deliberately do not click Save: this test is read-only against CountFlow data.
  });
});




test("CountFlow Control lists unknown field scans and resolves site, shelf and product in dependency order", async ({ page }) => {
  const project = { id: "qa-pending-project", name: "QA Pending Project", code: "QA-PEND", status: "active", created_at: "2026-12-10T08:00:00.000Z" };
  const session = { id: "qa-pending-session", project_id: project.id, name: "QA Pending Session", status: "active", created_at: "2026-12-10T08:00:00.000Z", started_at: "2026-12-10T08:05:00.000Z" };
  const member = { id: "qa-pending-auditor", project_id: project.id, user_id: "qa-pending-user", role: "auditor", status: "active", display_name: "QA Auditor", username: "qa-auditor" };
  await page.route("**/countflow-core.js", route => route.fulfill({
    status: 200, contentType: "application/javascript",
    body: "window.CF_Core={createClient:function(){return window.__pendingMonitorMock;}};",
  }));
  await page.addInitScript(({ project, session, member }) => {
    const user = { id: member.user_id, email: "qa.auditor@example.invalid", app_metadata: {}, user_metadata: {} };
    const tables: Record<string, any[]> = {
      count_projects: [project], count_sessions: [session], count_members: [member],
      count_user_accounts: [{ user_id: member.user_id, status: "active", default_role_id: "qa-auditor-role" }],
      count_locations: [], count_entries: [], count_products: [], count_presence: [], count_devices: [],
      count_alerts: [], count_control_reconciliation_runs: [],
      count_pending_intakes: [
        { id: "qa-site-unknown", project_id: project.id, session_id: session.id, member_id: member.id, device_id: "qa-device", scan_kind: "site", scan_code: "QA_UNKNOWN_BRANCH", counted_at: "2026-12-10T08:10:00.000Z", created_at: "2026-12-10T08:10:00.000Z", site_parent_location_id: null },
        { id: "qa-shelf-unknown", project_id: project.id, session_id: session.id, member_id: member.id, device_id: "qa-device", scan_kind: "shelf", scan_code: "QA_UNKNOWN_SHELF", counted_at: "2026-12-10T08:11:00.000Z", created_at: "2026-12-10T08:11:00.000Z", site_intake_id: "qa-site-unknown" },
        { id: "qa-product-unknown", project_id: project.id, session_id: session.id, member_id: member.id, device_id: "qa-device", scan_kind: "product", scan_code: "QA_UNKNOWN_PRODUCT", quantity: 7, unit: "كرتونة", counted_at: "2026-12-10T08:12:00.000Z", created_at: "2026-12-10T08:12:00.000Z", site_intake_id: "qa-site-unknown", shelf_intake_id: "qa-shelf-unknown" },
      ],
      count_pending_intake_resolutions: [],
    };
    const rpcCalls: any[] = [];
    const query = (table: string) => {
      const filters: any[] = [], orders: any[] = [];
      let offset = 0, limit = Number.MAX_SAFE_INTEGER;
      const run = () => {
        let rows = [...(tables[table] || [])];
        for (const f of filters) {
          if (f.op === "eq") rows = rows.filter(row => row[f.column] === f.value);
          if (f.op === "in") rows = rows.filter(row => (f.value || []).includes(row[f.column]));
          if (f.op === "or") {
            const fields = String(f.value).split(",").map(term => term.split(".")[0]);
            rows = rows.filter(row => fields.some(field => String(row[field] || "").toLowerCase().includes(String(f.term || "").toLowerCase())));
          }
        }
        for (const order of [...orders].reverse()) rows.sort((a,b) => String(a[order.column]||"").localeCompare(String(b[order.column]||""))*(order.ascending?1:-1));
        return rows.slice(offset, offset + limit);
      };
      const builder: any = {};
      builder.select = () => builder;
      builder.eq = (column: string, value: any) => { filters.push({op:"eq",column,value}); return builder; };
      builder.in = (column: string, value: any[]) => { filters.push({op:"in",column,value}); return builder; };
      builder.order = (column: string, options: any = {}) => { orders.push({column,ascending:options.ascending!==false}); return builder; };
      builder.range = (from: number, to: number) => { offset=from;limit=Math.max(0,to-from+1);return builder; };
      builder.limit = (value: number) => { limit=value;return builder; };
      builder.or = (value: string) => {
        const first=String(value).split(",")[0]||"", parts=first.split(".ilike.%");
        filters.push({op:"or",value,term:parts[1]?.replace(/%$/,"")||""});return builder;
      };
      builder.maybeSingle = async () => ({data:run()[0]||null,error:null});
      builder.single = async () => ({data:run()[0]||null,error:null});
      builder.then = (resolve: any, reject: any) => Promise.resolve({data:run(),error:null,count:(tables[table]||[]).length}).then(resolve,reject);
      return builder;
    };
    const mock: any = {
      auth: {
        getSession: async () => ({data:{session:{user,access_token:"qa-token"}},error:null}),
        signInWithPassword: async () => ({data:{user,session:{user,access_token:"qa-token"}},error:null}),
        onAuthStateChange: () => ({data:{subscription:{unsubscribe(){}}}}),
        signOut: async () => ({error:null}),
      },
      from: (table: string) => query(table),
      rpc: async (name: string,args: any) => {
        rpcCalls.push({name,args});
        if(name==="count_my_project_app_memberships")return {data:[{...member}],error:null};
        if(name==="count_resolve_pending_intake"){
          const intake=tables.count_pending_intakes.find((row:any)=>row.id===args.p_intake_id);
          let locationId=args.p_resolved_location_id||null;
          if(args.p_new_location){
            locationId="qa-created-location-"+args.p_intake_id;
            tables.count_locations.push({
              id:locationId,project_id:project.id,
              parent_id:args.p_new_location.parent_location_id||intake?.site_parent_location_id||null,
              code:intake?.scan_code||"QA_CREATED_LOCATION",name:args.p_new_location.name,
              location_type:args.p_new_location.location_type,sort_order:1
            });
          }
          const resolution={intake_id:args.p_intake_id,project_id:project.id,session_id:session.id,
            resolved_location_id:locationId,resolved_product_id:args.p_resolved_product_id||null,
            count_entry_id:args.p_new_product||args.p_resolved_product_id?"qa-approved-entry-"+args.p_intake_id:null,
            approved_unit:args.p_approved_unit||intake?.unit||null,
            resolved_by:user.id,resolved_at:new Date().toISOString()};
          tables.count_pending_intake_resolutions.push(resolution);
          return {data:{status:"resolved",...resolution},error:null};
        }
        return {data:[],error:null};
      },
      channel: () => ({on(){return this},subscribe(callback?:any){callback?.("SUBSCRIBED");return this}}),
      removeChannel: async () => ({}),
      storage:{from:()=>({createSignedUrls:async()=>({data:[],error:null}),createSignedUrl:async()=>({data:null,error:null})})},
    };
    (window as any).__pendingMonitorMock=mock;
    (window as any).__pendingMonitorTables=tables;
    (window as any).__pendingMonitorRpcCalls=rpcCalls;
  }, { project, session, member });

  await page.goto("/countflow-control.html");
  await expect(page.locator("#appPanel")).toBeVisible({timeout:30000});
  await expect(page.locator("#sessionRows")).toContainText("QA Pending Session");
  await page.locator('#sessionRows [data-session="qa-pending-session"]').click();
  await expect(page.locator("#pendingIntakesPanel")).toBeVisible();
  await expect(page.locator("#pendingIntakeCount")).toHaveText("٣");
  await expect(page.locator("#pendingIntakeRows")).toContainText("QA_UNKNOWN_BRANCH");
  await expect(page.locator("#pendingIntakeRows")).toContainText("QA_UNKNOWN_SHELF");
  await expect(page.locator("#pendingIntakeRows")).toContainText("QA_UNKNOWN_PRODUCT");

  await page.locator("#pendingNewName-qa-site-unknown").fill("فرع المعادي");
  await page.locator('[data-pending-create="qa-site-unknown"]').click();
  await expect(page.locator("#pendingIntakeCount")).toHaveText("٢");
  await expect(page.locator("#pendingNewParent-qa-shelf-unknown")).toBeVisible();
  await expect(page.locator("#pendingNewParent-qa-shelf-unknown option")).toHaveCount(1);
  const approvedSiteId = await page.locator("#pendingNewParent-qa-shelf-unknown").inputValue();
  await page.locator("#pendingNewName-qa-shelf-unknown").fill("رف A1");
  await page.locator('[data-pending-create="qa-shelf-unknown"]').click();
  await expect(page.locator("#pendingIntakeCount")).toHaveText("١");
  await page.locator("#pendingNewName-qa-product-unknown").fill("صنف تجريبي مجهول");
  await page.locator("#pendingNewUnit-qa-product-unknown").fill("كرتونة");
  await page.locator('[data-pending-create="qa-product-unknown"]').click();
  await expect(page.locator("#pendingIntakeCount")).toHaveText("٠");
  await expect(page.locator("#pendingIntakeRows")).toContainText("تم الاعتماد وإضافة قيد العد");
  const result = await page.evaluate(() => ({
    resolutions:(window as any).__pendingMonitorTables.count_pending_intake_resolutions,
    calls:(window as any).__pendingMonitorRpcCalls.filter((call:any)=>call.name==="count_resolve_pending_intake"),
  }));
  expect(result.resolutions).toHaveLength(3);
  expect(result.calls[0].args.p_new_location.location_type).toBe("branch");
  expect(result.calls[1].args.p_new_location.location_type).toBe("shelf");
  expect(result.calls[1].args.p_new_location.parent_location_id).toBe(approvedSiteId);
  expect(result.calls[2].args.p_new_product.base_unit).toBe("كرتونة");
  expect(result.calls[2].args.p_approved_unit).toBe("كرتونة");
  expect(result.resolutions[2].approved_unit).toBe("كرتونة");
});


test("Counter saves unknown branch, shelf and item directly into count_entries offline, syncs idempotently and shows only the signed-in member's rows", async ({ page }) => {
  // This full offline → IndexedDB → reload → reconnect sequence once exceeded the 30s
  // suite default under CI load, then passed in 1.6s on retry; keep step assertions strict.
  test.setTimeout(60000);
  await installMockCounterSession(page);
  await page.goto("/countflow.html");
  await page.locator("#email").fill("qa.counter@example.invalid");
  await page.locator("#password").fill("qa-counter-password");
  await page.locator("#loginBtn").click();
  await expectCounterToday(page);
  await page.locator('#todaySections [data-session-id="qa-counter-session"] button[data-open-session]').click();
  await expect(page.locator("#counterWorkbench")).toBeVisible();
  // Offline counting is allowed only after the device approval marker has been issued online.
  await expect(page.locator("#saveBtn")).toBeEnabled();
  await page.context().setOffline(true);

  await page.locator("#branchBarcodeInput").fill("QA_UNKNOWN_SITE_01");
  await page.locator("#branchBarcodeInput").press("Enter");
  await expect(page.locator("#unknownContextBadge")).toContainText("الفرع غير معروف");
  await expect(page.locator("#queueCount")).toHaveText("1");

  await page.locator("#shelfBarcodeInput").fill("QA_UNKNOWN_SHELF_01");
  await page.locator("#shelfBarcodeInput").press("Enter");
  await expect(page.locator("#locationScanState")).toContainText("الرف غير معروف");
  await expect(page.locator("#queueCount")).toHaveText("2");

  await page.locator("#itemBarcodeInput").fill("QA_UNKNOWN_PRODUCT_01");
  await page.locator("#itemBarcodeInput").press("Enter");
  await expect(page.locator("#productInfo")).toBeVisible();
  await expect(page.locator("#productName")).toHaveText("صنف غير معروف");
  await expect(page.locator("#unknownUnitField")).toBeVisible();
  await expect(page.locator("#unknownCountUnit")).toHaveValue("وحدة");
  await expect(page.locator("#unknownCountUnit")).toHaveAttribute("readonly","");
  await page.locator("#note").fill("الوحدة المطلوبة: كرتونة");
  await page.locator("#quantity").fill("7");
  await page.locator("#saveBtn").click();
  await expect(page.locator("#productInfo")).toBeHidden();
  await expect(page.locator("#queueCount")).toHaveText("3");

  const offlineState = await page.evaluate(async () => {
    const db = await new Promise<IDBDatabase>((resolve, reject) => {
      const request = indexedDB.open("countflow-offline-v1", 3);
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    const rows = await new Promise<any[]>((resolve, reject) => {
      const request = db.transaction("queue").objectStore("queue").getAll();
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    db.close();
    return {
      entries: rows.filter(row => row.entry_kind === "unknown_count_entry").sort((a,b)=>Number(a.queue_order||0)-Number(b.queue_order||0)),
      existingCountEntries: (window as any).__countflowMockTables.count_entries.length,
    };
  });
  expect(offlineState.entries).toHaveLength(3);
  expect(offlineState.existingCountEntries).toBe(0);
  expect(offlineState.entries.map(row => row.queue_order)).toEqual([...offlineState.entries.map(row => row.queue_order)].sort((a,b)=>a-b));
  expect(offlineState.entries[0]).toMatchObject({quantity:0,raw_branch_barcode:"QA_UNKNOWN_SITE_01",product_id:null,location_id:null});
  expect(offlineState.entries[1]).toMatchObject({quantity:0,raw_branch_barcode:"QA_UNKNOWN_SITE_01",raw_shelf_barcode:"QA_UNKNOWN_SHELF_01",product_id:null,location_id:null});
  expect(offlineState.entries[2]).toMatchObject({
    quantity:7,unit:"وحدة",raw_barcode:"QA_UNKNOWN_PRODUCT_01",
    raw_branch_barcode:"QA_UNKNOWN_SITE_01",raw_shelf_barcode:"QA_UNKNOWN_SHELF_01",product_id:null,location_id:null,
  });

  // Keep the application in offline mode while restoring transport only for the document reload.
  // playwright.config.ts blocks Service Workers for the mock E2E context so API/CDN routes remain authoritative after reload.
  await page.evaluate(() => {
    localStorage.setItem("qa-force-offline", "1");
    Object.defineProperty(navigator, "onLine", { configurable: true, get: () => false });
  });
  await page.addInitScript(() => {
    const nativeOnline = Object.getOwnPropertyDescriptor(Navigator.prototype, "onLine")?.get;
    Object.defineProperty(navigator, "onLine", {
      configurable: true,
      get: () => localStorage.getItem("qa-force-offline") === "1" ? false : Boolean(nativeOnline?.call(navigator)),
    });
  });
  await page.context().setOffline(false);
  // Simulate the browser process closing while the application remains offline. IndexedDB and the device approval marker must survive.
  await page.reload();
  const serviceWorkerRegistrations = await page.evaluate(async () =>
    "serviceWorker" in navigator ? (await navigator.serviceWorker.getRegistrations()).length : 0
  );
  expect(serviceWorkerRegistrations).toBe(0);
  await page.locator("#email").fill("qa.counter@example.invalid");
  await page.locator("#password").fill("qa-counter-password");
  await page.locator("#loginBtn").click();
  await expectCounterToday(page);
  await page.locator('#todaySections [data-session-id="qa-counter-session"] button[data-open-session]').click();
  await expect(page.locator("#counterWorkbench")).toBeVisible();
  await expect(page.locator("#queueCount")).toHaveText("3");
  const reloadedQueue = await page.evaluate(async () => {
    const database = await new Promise<IDBDatabase>((resolve, reject) => {
      const request = indexedDB.open("countflow-offline-v1", 3);
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    const rows = await new Promise<any[]>((resolve, reject) => {
      const request = database.transaction("queue").objectStore("queue").getAll();
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    database.close();
    return rows.filter(row => row.entry_kind === "unknown_count_entry")
      .sort((a,b) => Number(a.queue_order||0)-Number(b.queue_order||0));
  });
  expect(reloadedQueue).toHaveLength(3);
  expect(reloadedQueue.map(row => row.client_event_id)).toEqual(offlineState.entries.map(row => row.client_event_id));
  expect(await page.evaluate(() => (window as any).__countflowMockTables.count_entries.length)).toBe(0);

  await page.evaluate(() => {
    localStorage.setItem("qa-force-offline", "0");
    window.dispatchEvent(new Event("online"));
  });
  // Reconnect after reload drives the same idempotent queue; no pending-intake RPC or table is used.
  await expect.poll(() => page.evaluate(() => (window as any).__countflowMockTables.count_entries.length)).toBe(3);
  const synced = await page.evaluate(() => ({
    entries: (window as any).__countflowMockTables.count_entries,
    directCalls: (window as any).__countflowMockQueryCalls.filter((call: any) => call.table === "count_entries" && call.operation === "insert"),
    oldCalls: (window as any).__countflowMockCalls.filter((call: any) => call.name === "count_submit_pending_intake" || call.name === "count_record_unknown_entry"),
    knownCalls: (window as any).__countflowMockCalls.filter((call: any) => call.name === "count_record_entry"),
  }));;
  expect(synced.entries).toHaveLength(3);
  expect(synced.directCalls).toHaveLength(3);
  expect(synced.directCalls.map((call:any)=>call.payload.entry_kind)).toEqual(["count","count","count"]);
  expect(synced.oldCalls).toHaveLength(0);
  expect(synced.knownCalls).toHaveLength(0);
  expect(synced.entries[0]).toMatchObject({quantity:0,raw_branch_barcode:"QA_UNKNOWN_SITE_01"});
  expect(synced.entries[1]).toMatchObject({quantity:0,raw_branch_barcode:"QA_UNKNOWN_SITE_01",raw_shelf_barcode:"QA_UNKNOWN_SHELF_01"});
  expect(synced.entries[2]).toMatchObject({entry_kind:"count",product_id:null,quantity:7,unit:"وحدة",raw_barcode:"QA_UNKNOWN_PRODUCT_01",note:"الوحدة المطلوبة: كرتونة"});

  await page.evaluate(() => {
    (window as any).__countflowMockTables.count_entries.push({
      id:"QA_OTHER_COUNTER_ENTRY",client_event_id:"QA_OTHER_COUNTER_EVENT",
      project_id:"qa-counter-project",session_id:"qa-counter-session",member_id:"qa-other-member",
      device_id:"qa-other-device",product_id:null,location_id:null,quantity:99,unit:"قطعة",
      raw_barcode:"QA_OTHER_COUNTER_BARCODE",raw_branch_barcode:"QA_OTHER_COUNTER_BRANCH",
      counted_at:new Date().toISOString(),
    });
  });
  await page.locator('#counterBottomNav button[data-tab="history"]').click();
  await expect(page.locator("#myLogUnknownSummary")).toContainText("QA_UNKNOWN_SITE_01");
  await expect(page.locator("#myLogUnknownSummary")).toContainText("QA_UNKNOWN_SHELF_01");
  await expect(page.locator("#myLogUnknownSummary")).toContainText("QA_UNKNOWN_PRODUCT_01");
  await expect(page.locator("#myLogUnknownSummary .my-log-unknown-row")).toHaveCount(3);
  await expect(page.locator("#myLogUnknownSummary")).not.toContainText("QA_OTHER_COUNTER_BARCODE");
  await expect(page.locator("#myLogUnknownSummary")).not.toContainText("بانتظار المراجعة والاعتماد");
  const unresolvedVisual = await page.locator("#myLogUnknownSummary .my-log-unknown-row").first().evaluate((element) => {
    const style = getComputedStyle(element);
    return { background: style.backgroundColor, borderInlineStart: style.borderInlineStartColor, text: style.color };
  });
  expect(unresolvedVisual.background).toBe("rgb(255, 247, 204)");
  expect(unresolvedVisual.borderInlineStart).toBe("rgb(220, 38, 38)");
  expect(unresolvedVisual.text).toBe("rgb(127, 29, 29)");
});



test("six-tab navigation keeps role management separate from users for an isolated Owner session", async ({ page }) => {
  test.setTimeout(60000);
  const uncaughtPageErrors: string[] = [];
  page.on("pageerror", error => uncaughtPageErrors.push(error.message));
  await installMockOwnerSession(page);
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });

  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await expect(page.locator(".side .nav[data-tab]")).toHaveCount(7);
  await expect(page.locator(".side .nav-sub[data-subtab]")).toHaveCount(3);
  for (const tab of ["overview", "clients", "operations", "products", "unknown-items", "roles", "members"]) {
    await page.locator('.side .nav[data-tab="' + tab + '"]').click();
    await expect(page.locator("#tab-" + tab)).toBeVisible();
    await expect(page.locator('.side .nav[data-tab="' + tab + '"]')).toHaveAttribute("aria-current", "page");
  }
  for (const tab of ["audit", "license"]) {
    await page.locator('.side .nav-sub[data-subtab="' + tab + '"]').click();
    await expect(page.locator("#tab-" + tab)).toBeVisible();
    await expect(page.locator('.side .nav-sub[data-subtab="' + tab + '"]')).toHaveAttribute("aria-current", "page");
  }
  await page.locator('.side .nav[data-tab="members"]').click();
  await expect(page.locator("#tab-members")).toBeVisible();
  await expect(page.locator("#openRoleManagementModal")).toHaveCount(0);
  await expect(page.locator("#roleManagementPanel")).toBeHidden();
  await expect(page.locator("#memberTable")).toBeVisible();
  await expect(page.locator("#tab-teams")).toBeHidden();
  await expect(page.locator("#tab-roles")).toHaveCount(1);
  await expect(page.locator("#tab-roles")).toBeHidden();
  await page.locator("#sideToggle").click();
  await expect(page.locator(".layout")).toHaveClass(/cf-sidebar-collapsed/);
  for (const tab of ["audit", "license"]) {
    const item = page.locator('.side .nav-sub[data-subtab="' + tab + '"]');
    await expect(item).toBeVisible();
    await expect(item).toHaveAttribute("data-short");
    await item.click();
    await expect(page.locator("#tab-" + tab)).toBeVisible();
  }
  await page.locator("#sideToggle").click();
  await expect(page.locator("#tab-projects")).toBeHidden();
  await expect(page.locator("#tab-sessions")).toBeHidden();
  await expect(page.locator('.side [data-tab="projects"],.side [data-tab="sessions"]')).toHaveCount(0);
  expect(uncaughtPageErrors).toEqual([]);
});

test("G19C1 Owner resolves unknown rows to existing or new project products and sums all counted entries", async ({ page }) => {
  await installMockOwnerImportSession(page, true);
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    const project = state.tables.count_projects[0];
    const session = state.tables.count_sessions[0];
    const member = state.tables.count_members[0];
    const locationId = "QA_G19C1_INTERNAL_LOCATION";
    const existingProductId = "QA_G19C1_EXISTING_PRODUCT";
    state.tables.count_locations = [{
      id: locationId, project_id: project.id, parent_id: null, location_type: "shelf",
      name: "رف QA G19C1", code: "G19C1-S1", sort_order: 1,
    }];
    state.tables.count_products = [{
      id: existingProductId, project_id: project.id, sku: "QA-G19C1-EXISTING",
      barcode: "4006381333931", name: "صنف موجود للاختبار", base_unit: "قطعة",
      units: [{__countflow_unit_meta:true,unit_class:"count",decimal_precision:0,item_kind:"BARCODED",barcode_type:"AUTO"}],
      is_active: true,
    }];
    const marker = (description:string) => "وصف مجهول: " + description + "\nنوع العد: piece\nملاحظات العداد:\nملاحظة QA";
    state.tables.count_entries = [
      {
        id:"QA_G19C1_UNKNOWN_EXISTING", project_id:project.id, session_id:session.id,
        member_id:member.id, product_id:null, location_id:locationId, branch_location_id:null,
        quantity:3, unit:"قطعة", unit_factor_to_base:1, base_quantity:3,
        raw_barcode:null, scan_code:null, raw_shelf_barcode:null, raw_branch_barcode:null,
        note:marker("عبوة اختبار تحتاج ربطاً"), counted_at:"2026-12-31T08:00:00.000Z", device_id:"QA-G19C1",
      },
      {
        id:"QA_G19C1_UNKNOWN_NEW", project_id:project.id, session_id:session.id,
        member_id:member.id, product_id:null, location_id:locationId, branch_location_id:null,
        quantity:2, unit:"قطعة", unit_factor_to_base:1, base_quantity:2,
        raw_barcode:null, scan_code:null, raw_shelf_barcode:null, raw_branch_barcode:null,
        note:marker("صنف جديد يحتاج إنشاء"), counted_at:"2026-12-31T08:05:00.000Z", device_id:"QA-G19C1",
      },
      {
        id:"QA_G19C1_EXISTING_COUNT", project_id:project.id, session_id:session.id,
        member_id:member.id, product_id:existingProductId, location_id:locationId, branch_location_id:null,
        quantity:7, unit:"قطعة", unit_factor_to_base:1, base_quantity:7,
        raw_barcode:null, scan_code:"4006381333931", note:null,
        counted_at:"2026-12-31T07:55:00.000Z", device_id:"QA-G19C1-OTHER",
      },
    ];
  });
  await page.locator('.side .nav[data-tab="unknown-items"]').click();
  await expect(page.locator("#tab-unknown-items")).toBeVisible();
  await expect(page.locator("#unknownItemsTable")).toContainText("عبوة اختبار تحتاج ربطاً");
  await expect(page.locator("#unknownItemsTable tbody tr")).toHaveCount(2);
  await page.locator("#unknownItemsSession").selectOption("00000000-0000-4000-8000-000000000141");
  await page.locator("#unknownItemsLocation").selectOption("QA_G19C1_INTERNAL_LOCATION");
  await page.locator("#unknownItemsCounter").selectOption("00000000-0000-4000-8000-000000000192");
  await page.locator("#unknownItemsDate").fill("2026-12-31");
  await expect(page.locator("#unknownItemsTable tbody tr")).toHaveCount(2);
  await page.locator('[data-unknown-resolve-entry="QA_G19C1_UNKNOWN_EXISTING"]').click();
  await expect(page.locator("#unknownResolveModal")).toBeVisible();
  await expect(page.locator("#unknownResolveName")).toHaveValue("عبوة اختبار تحتاج ربطاً");
  await expect(page.locator("#unknownResolveQuantity")).toHaveValue("3");
  await page.locator("#unknownResolveName").fill("عبوة اختبار بعد المراجعة");
  await page.locator("#unknownResolveProductSearch").fill("صنف موجود للاختبار");
  await page.locator("#unknownResolveProductSearchBtn").click();
  await expect(page.locator('[data-unknown-resolve-product="QA_G19C1_EXISTING_PRODUCT"]')).toBeVisible();
  await page.locator('[data-unknown-resolve-product="QA_G19C1_EXISTING_PRODUCT"]').click();
  await page.evaluate(() => {
    const swal = (window as any).Swal;
    if (swal?.fire) {
      const original = swal.fire.bind(swal);
      swal.fire = async (options:any) => options?.showCancelButton
        ? { isConfirmed:true, isDismissed:false }
        : original(options);
    }
  });
  await page.locator("#unknownResolveSubmit").click();
  await expect(page.locator("#unknownResolveModal")).toBeHidden();
  const afterExisting = await page.evaluate(() => {
    const rows = (window as any).__countflowImportMock.tables.count_entries;
    return {
      resolved: rows.find((row:any)=>row.id==="QA_G19C1_UNKNOWN_EXISTING"),
      existing: rows.find((row:any)=>row.id==="QA_G19C1_EXISTING_COUNT"),
      status: document.querySelector("#unknownItemsStatus")?.textContent || "",
    };
  });
  expect(afterExisting.resolved.product_id).toBe("QA_G19C1_EXISTING_PRODUCT");
  expect(afterExisting.resolved.note).toContain("عبوة اختبار بعد المراجعة");
  expect(afterExisting.existing.product_id).toBe("QA_G19C1_EXISTING_PRODUCT");
  expect(afterExisting.status).toContain("قيد مجهول ظاهر من");
  await expect(page.locator("#unknownItemsTable tbody tr")).toHaveCount(1);
  await expect(page.locator("#unknownItemsTable")).toContainText("صنف جديد يحتاج إنشاء");

  await page.locator('[data-unknown-resolve-entry="QA_G19C1_UNKNOWN_NEW"]').click();
  await page.locator("#unknownResolveCreateProduct").check();
  await expect(page.locator("#unknownResolveBarcode")).toHaveValue("");
  await page.locator("#unknownResolveSku").fill("990000019C1");
  await page.locator("#unknownResolveName").fill("صنف جديد من شاشة الحل");
  await page.locator("#unknownResolveUnit").fill("قطعة");
  await page.locator("#unknownResolveQuantity").fill("2");
  await page.locator("#unknownResolveSubmit").click();
  await expect(page.locator("#unknownResolveModal")).toBeHidden();
  const afterCreate = await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    return {
      entry: state.tables.count_entries.find((row:any)=>row.id==="QA_G19C1_UNKNOWN_NEW"),
      product: state.tables.count_products.find((row:any)=>row.sku==="990000019C1"),
      unknownRows: state.tables.count_entries.filter((row:any)=>row.project_id==="00000000-0000-4000-8000-000000000131"&&!row.product_id).length,
      status: document.querySelector("#unknownItemsStatus")?.textContent || "",
    };
  });
  expect(afterCreate.product?.name).toBe("صنف جديد من شاشة الحل");
  expect(afterCreate.product?.sku).toBe("990000019C1");
  expect(afterCreate.product?.barcode).toBeNull();
  expect(afterCreate.entry.product_id).toBe(afterCreate.product.id);
  expect(afterCreate.entry.note).toContain("صنف جديد من شاشة الحل");
  expect(afterCreate.unknownRows).toBe(0);
  expect(afterCreate.status).toContain("قيد مجهول ظاهر من");
});



test("only the authenticated platform owner can access License and update owner credentials there", async ({ page }) => {
  await installMockOwnerSession(page, true);
  await page.goto((baseUrl || "https://rawaea-app-countflow.pages.dev") + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav-sub[data-subtab="license"]').click();
  await expect(page.locator("#tab-license")).toBeVisible();
  await expect(page.locator("#ownerCurrentEmail")).toHaveValue("owner@rawaea.com");
  await page.locator("#ownerCurrentPassword").fill("current-owner-password");
  await page.locator("#ownerNewEmail").fill("new-owner@example.invalid");
  await page.locator("#ownerNewPassword").fill("New-Owner-Password-2026!");
  await page.locator("#ownerNewPasswordConfirm").fill("New-Owner-Password-2026!");
  await page.locator("#saveOwnerCredentials").click();
  await expect(page.locator("#ownerCredentialsStatus")).toContainText("رابط تأكيد");
  const updates = await page.evaluate(() => (window as any).__countflowAuthUpdates);
  expect(updates).toEqual([{ email: "new-owner@example.invalid", password: "New-Owner-Password-2026!" }]);
  await expect(page.locator("#ownerCurrentPassword")).toHaveValue("");
  await expect(page.locator("#ownerNewPassword")).toHaveValue("");
  await expect(page.locator("#ownerNewPasswordConfirm")).toHaveValue("");

  const browser = page.context().browser();
  expect(browser).not.toBeNull();
  const nonOwnerContext = await browser!.newContext();
  const nonOwnerPage = await nonOwnerContext.newPage();
  await installMockOwnerSession(nonOwnerPage, false);
  await nonOwnerPage.goto((baseUrl || "https://rawaea-app-countflow.pages.dev") + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(nonOwnerPage.locator("#appView")).toBeVisible({ timeout: 30000 });
  await expect(nonOwnerPage.locator('.side .nav-sub[data-subtab="license"]')).toBeHidden();
  await expect(nonOwnerPage.locator('.side .nav[data-tab="unknown-items"]')).toBeHidden();
  await expect(nonOwnerPage.locator("#tab-unknown-items")).toBeHidden();
  await expect(nonOwnerPage.locator("#tab-license")).toBeHidden();
  await expect(nonOwnerPage.locator("#ownerNewPassword")).toBeHidden();
  await nonOwnerContext.close();
});

test("Owner count tools are scoped to the selected operation details", async ({ page }) => {
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await installMockOwnerImportSession(page, true);
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });

  await expect(page.locator(".side .nav[data-tab]")).toHaveCount(7);
  await expect(page.locator('.side .nav-sub[data-subtab="owner-cockpit"]')).toHaveCount(0);
  await page.locator('.side .nav[data-tab="operations"]').click();
  await expect(page.locator("#tab-operations")).toBeVisible();

  const sessionId = "00000000-0000-4000-8000-000000000141";
  const editButton = page.locator('[data-operation-edit="' + sessionId + '"]');
  await expect(editButton).toBeVisible();
  await editButton.click();
  await expect(page.locator("#tab-operation-edit")).toBeVisible();
  await expect(page.locator("#operationDetailModal")).toHaveCount(0);
  await expect(page.locator("#operationEditHub")).toBeVisible();
  await expect(page.locator("#operationEditBasicSection")).toBeVisible();
  await expect(page.locator("#operationEditTeamManagement")).toBeVisible();
  await expect(page.locator("#operationEditKpiPanel")).toBeHidden();
  await expect(page.locator("#operationEditSubtabs [data-operation-edit-subtab]")).toHaveCount(6);
  await page.locator("#operationEditTabKpi").focus();
  await page.locator("#operationEditTabKpi").press("ArrowLeft");
  await expect(page.locator("#operationEditTabWorkflow")).toBeFocused();
  await page.locator("#operationEditTabWorkflow").press("Home");
  await expect(page.locator("#operationEditTabKpi")).toBeFocused();
  await page.locator("#operationEditTabKpi").press("End");
  await expect(page.locator("#operationEditTabReconciliation")).toBeFocused();
  await page.locator("#operationEditTabReconciliation").click();
  await expect(page.locator("#operationEditHub")).toBeHidden();
  await expect(page.locator("#operationEditSubtabPanelReconciliation")).toBeVisible();
  await expect(page.locator("#operationEditPageBackReconciliation")).toBeVisible();
  await page.locator("#operationEditPageBackReconciliation").click();
  await expect(page.locator("#operationEditHub")).toBeVisible();
  await page.locator("#operationEditTabImport").click();
  await expect(page.locator("#operationImportPanel")).toBeVisible();
  await expect(page.locator("#operationEditPageBackImport")).toBeVisible();
  await page.locator("#operationEditPageBackImport").click();
  await page.locator("#operationEditTabReconciliation").click();
  await expect(page.locator("#operationReconciliation")).toBeVisible();
  await expect(page.locator("#operationExportPanel")).toBeVisible();
  await expect(page.locator("#operationManagementDetails")).toHaveCount(0);
  await expect(page.locator("#operationEditsessionName")).toBeEnabled();
  await expect(page.locator("#operationEditsessionInstructions")).toBeEnabled();
  await expect(page.locator("#operationEditMode")).toBeHidden();
  await expect(page.locator("#operationEditSave")).toBeVisible();
  await expect(page.locator("#operationEdittaskBranchLocation")).toBeDisabled();
  await expect(page.locator("#operationEditsessionStart")).toBeDisabled();
  await expect(page.locator("#operationEditTabAdvanced")).toBeDisabled();
  await expect(page.locator("#exportOperationXlsx")).toBeVisible();
  await expect(page.locator("#exportOperationCsv")).toBeVisible();
  await expect(page.locator("#exportClientBalance")).toBeDisabled();
  await expect(page.locator("#operationReconciliation")).toBeVisible();
});


test("Owner planned operation opens all editable fields and saves the visible advanced panel", async ({ page }) => {
  await installMockOwnerImportSession(page, true);
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    const session = state.tables.count_sessions[0];
    session.status = "planned";
    session.started_at = null;
    session.branch_location_id = "QA_G9_TOP_BRANCH";
    session.planned_start_at = "2026-12-03T10:00:00.000Z";
    session.planned_end_at = "2026-12-03T18:00:00.000Z";
    state.tables.count_locations = [
      { id: "QA_G9_TOP_BRANCH", project_id: session.project_id, parent_id: null, code: "QA_G9_TOP_BRANCH", name: "QA G9 Branch", location_type: "branch", sort_order: 1 },
      { id: "QA_G9_TOP_SITE", project_id: session.project_id, parent_id: "QA_G9_TOP_BRANCH", code: "QA_G9_TOP_SITE", name: "QA G9 Site", location_type: "site", sort_order: 1 },
    ];
    const overview = (state.tables.count_operation_overview || []).find((row: any) => row.session_id === session.id);
    if (overview) overview.operation_status = "planned";
  });
  await page.locator('.side .nav[data-tab="operations"]').click();
  await page.locator('[data-operation-edit="00000000-0000-4000-8000-000000000141"]').click();
  await expect(page.locator("#tab-operation-edit")).toBeVisible();

  const layout = await page.locator("#operationEditSubtabs").evaluate((tabs: HTMLElement) => {
    const form = document.querySelector("#operationEditForm") as HTMLElement;
    const header = document.querySelector(".cf-operation-edit-header") as HTMLElement;
    return {
      beforeForm: Boolean(tabs.compareDocumentPosition(document.querySelector("#operationEditNotice") as HTMLElement) & Node.DOCUMENT_POSITION_FOLLOWING),
      afterHeader: Boolean(header.compareDocumentPosition(tabs) & Node.DOCUMENT_POSITION_FOLLOWING),
      columns: getComputedStyle(tabs).gridTemplateColumns.split(" ").length,
      position: getComputedStyle(tabs).position,
      isNavigation: tabs.tagName === "NAV",
      withinForm: tabs.closest("form")?.id === "operationEditForm",
    };
  });
  expect(layout.beforeForm).toBe(true);
  expect(layout.afterHeader).toBe(true);
  expect(layout.columns).toBe(3);
  expect(layout.position).toBe("sticky");
  expect(layout.isNavigation).toBe(true);
  expect(layout.withinForm).toBe(true);
  const tabOrder = await page.locator("#operationEditSubtabs [data-operation-edit-subtab]").evaluateAll((items: HTMLElement[]) =>
    items.map(item => item.getAttribute("data-operation-edit-subtab")));
  expect(tabOrder).toEqual(["kpi", "workflow", "import", "reconciliation", "advanced", "danger"]);
  await expect(page.locator("#operationEditHub")).toBeVisible();

  await expect(page.locator("#operationEditMode")).toBeHidden();
  await expect(page.locator("#operationEditSave")).toBeVisible();
  const editableFields = [
    "operationEditsessionName", "operationEdittaskBranchLocation", "operationEditsessionStart",
    "operationEditsessionInstructions", "operationEditsessionEnd", "operationEdittaskSiteLocation",
    "operationEditsessionOperationType", "operationEditsessionOperationCode", "operationEditsessionTimezone",
    "operationEditsessionPriority", "operationEditsessionMode", "operationEditsessionShowExpected",
    "operationEditsessionCaptureImages", "operationEditsessionRequireImages", "operationEditsessionAllowUnknown",
  ];
  for (const id of editableFields.slice(0, 4)) {
    await expect(page.locator("#" + id)).toBeEnabled();
  }
  await page.locator("#operationEditsessionName").fill("QA_G9_TOP_Operation_Updated");
  await page.locator("#operationEditsessionInstructions").fill("QA G9 owner metadata edit verified");
  for (const key of ["kpi", "workflow", "import", "reconciliation", "advanced", "danger"]) {
    await page.locator('[data-operation-edit-subtab="' + key + '"]').click();
    const panel = page.locator("#operationEditSubtabPanel" + key[0].toUpperCase() + key.slice(1));
    await expect(page.locator("#operationEditHub")).toBeHidden();
    await expect(panel).toBeVisible();
    await expect(panel.locator("[data-operation-edit-back]")).toBeVisible();
    await page.locator("#operationEditPageBack" + key[0].toUpperCase() + key.slice(1)).click();
    await expect(page.locator("#operationEditHub")).toBeVisible();
    await expect(panel).toBeHidden();
  }
  await page.locator("#operationEditTabAdvanced").click();
  await expect(page.locator("#operationEditSubtabPanelAdvanced")).toBeVisible();
  await expect(page.locator("#operationEditHub")).toBeHidden();
  await expect(page.locator("#operationEditPageBackAdvanced")).toBeVisible();
  await expect(page.locator("#operationEditoperationCreateAdvanced")).toBeVisible();
  await expect(page.locator("#operationEditoperationCreateAdvanced details")).toHaveCount(0);
  for (const id of editableFields.slice(4)) {
    await expect(page.locator("#" + id)).toBeVisible();
    await expect(page.locator("#" + id)).toBeEnabled();
  }
  await page.locator("#operationEdittaskSiteLocation").selectOption("QA_G9_TOP_SITE");
  await page.locator("#operationEditsessionOperationType").selectOption("audit");
  await page.locator("#operationEditsessionOperationCode").fill("QA_G9_TOP");
  await page.locator("#operationEditsessionTimezone").selectOption("Asia/Riyadh");
  await page.locator("#operationEditsessionEnd").fill("2026-12-03T23:00");
  await page.locator("#operationEditsessionPriority").selectOption("2");
  await page.locator("#operationEditsessionMode").selectOption("barcode");
  await page.locator("#operationEditsessionShowExpected").check();
  await page.locator("#operationEditsessionCaptureImages").check();
  await page.locator("#operationEditsessionRequireImages").check();
  await page.locator("#operationEditsessionAllowUnknown").uncheck();
  await page.locator("#operationEditSave").click();
  await expect(page.locator("#tab-operations")).toBeVisible();
  await expect(page.locator("#tab-operation-edit")).toBeHidden();
  await expect(page.locator("#operationsTable")).toContainText("QA_G9_TOP_Operation_Updated");
  const persisted = await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    const session = state.tables.count_sessions[0];
    return {
      session,
      settingsSave: state.operationSettingsSave,
      saveCalls: state.rpcCalls.filter((call: any) =>
        ["count_update_operation_v1", "count_update_operation_settings_v1"].includes(call.name)),
    };
  });
  expect(persisted.session.name).toBe("QA_G9_TOP_Operation_Updated");
  expect(persisted.session.instructions).toBe("QA G9 owner metadata edit verified");
  expect(persisted.session.site_location_id).toBe("QA_G9_TOP_SITE");
  expect(persisted.session.operation_code).toBe("QA_G9_TOP");
  expect(persisted.session.operation_type).toBe("audit");
  expect(persisted.session.schedule_timezone).toBe("Asia/Riyadh");
  expect(persisted.session.priority).toBe(2);
  expect(persisted.session.counting_mode).toBe("barcode");
  expect(persisted.session.show_expected_quantity).toBe(true);
  expect(persisted.session.capture_images).toBe(true);
  expect(persisted.session.require_images).toBe(true);
  expect(persisted.session.allow_unknown_products).toBe(false);
  expect(persisted.settingsSave).toEqual({ sessionId: "00000000-0000-4000-8000-000000000141", saved: true });
  expect(persisted.saveCalls.map((call: any) => call.name)).toEqual([
    "count_update_operation_v1", "count_update_operation_settings_v1",
  ]);
});

test("G19A Operations Edit opens shared G18 editor for the operation branch and saves a scoped shelf", async ({ page }) => {
  await installMockOwnerImportSession(page, true);
  const branchA="QA_G19A_BRANCH_A",storeA="QA_G19A_STORE_A",branchB="QA_G19A_BRANCH_B",storeB="QA_G19A_STORE_B";
  await page.addInitScript(({branchA,storeA,branchB,storeB})=>{
    const state=(window as any).__countflowImportMock;
    const session=state.tables.count_sessions[0];
    session.status="planned";session.started_at=null;session.branch_location_id=branchA;session.site_location_id=storeA;
    session.planned_start_at="2026-12-03T10:00:00.000Z";session.planned_end_at="2026-12-03T18:00:00.000Z";
    const projectId=session.project_id;
    state.tables.count_locations=[
      {id:branchA,project_id:projectId,parent_id:null,location_type:"branch",code:"QA_G19A_BR_A",name:"فرع الجرد A",sort_order:1},
      {id:storeA,project_id:projectId,parent_id:branchA,location_type:"store",code:"QA_G19A_STORE_A",name:"مخزن A",sort_order:1},
      {id:branchB,project_id:projectId,parent_id:null,location_type:"branch",code:"QA_G19A_BR_B",name:"فرع آخر B",sort_order:2},
      {id:storeB,project_id:projectId,parent_id:branchB,location_type:"warehouse",code:"QA_G19A_STORE_B",name:"مستودع خارج السياق",sort_order:1},
    ];
    const overview=(state.tables.count_operation_overview||[]).find((row:any)=>row.session_id===session.id);
    if(overview)overview.operation_status="planned";
  },{branchA,storeA,branchB,storeB});
  await page.setViewportSize({width:390,height:844});
  const origin=baseUrl||"https://rawaea-app-countflow.pages.dev";
  await page.goto(origin+"/countflow-admin.html",{waitUntil:"domcontentloaded"});
  await expect(page.locator("#appView")).toBeVisible({timeout:30000});
  await page.locator('.side .nav[data-tab="operations"]').click();
  await page.locator('[data-operation-edit="00000000-0000-4000-8000-000000000141"]').click();
  await expect(page.locator("#operationEditInternalLocations")).toBeVisible();
  await expect(page.locator("#operationEditLocationTree")).toContainText("مخزن A");
  await expect(page.locator("#operationEditLocationTree")).not.toContainText("مستودع خارج السياق");
  await expect(page.locator("#operationEditLocationTree [data-location-tree-manage]")).toBeVisible();
  await page.locator("#operationEditLocationTree [data-location-tree-manage]").click();
  await expect(page.locator(".cf-client-location-manager")).toBeVisible();
  await expect(page.locator(".cf-location-readonly")).toContainText("لا تُعدّل من هنا");
  await expect(page.locator("#cfClientLocationRows")).toContainText("فرع الجرد A");
  await expect(page.locator("#cfClientLocationRows")).not.toContainText("مستودع خارج السياق");
  await expect(page.locator("#cfClientLocationBranch")).toBeDisabled();
  await expect(page.locator("#cfClientLocationType option[value='branch']")).toHaveCount(0);
  await page.locator("#cfClientLocationType").selectOption("shelf");
  await page.locator("#cfClientLocationParent").selectOption(storeA);
  await page.locator("#cfClientLocationName").fill("رف G19A من تعديل العملية");
  await page.locator("#cfClientLocationForm button[type='submit']").click();
  await expect(page.locator("#cfClientLocationRows")).toContainText("رف G19A من تعديل العملية");
  const saved=await page.evaluate(()=>{
    const state=(window as any).__countflowImportMock;
    const row=state.tables.count_locations.find((item:any)=>item.name==="رف G19A من تعديل العملية");
    return row?{project_id:row.project_id,parent_id:row.parent_id,location_type:row.location_type,code:row.code}:null;
  });
  expect(saved).toMatchObject({parent_id:storeA,location_type:"shelf"});
  await page.locator("#cfClientLocationsClose").click();
  await expect(page.locator("#operationEditLocationTree")).toContainText("رف G19A من تعديل العملية");
  const viewport=await page.evaluate(()=>({width:innerWidth,scrollWidth:document.documentElement.scrollWidth}));
  expect(viewport.scrollWidth).toBeLessThanOrEqual(viewport.width+1);
});

test("Live Owner confirms QA fixture projects stay out of the normal Operations register", async ({ page }) => {
  test.skip(!ownerEmail || !ownerPassword, "Read-only Owner acceptance requires protected Owner CI credentials.");
  test.setTimeout(90000);
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await page.locator("#email").fill(ownerEmail);
  await page.locator("#password").fill(ownerPassword);
  await page.locator("#loginForm button[type=submit]").click();
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="operations"]').click();
  await expect(page.locator("#operationsTable")).not.toContainText("QA_P3");
  await expect(page.locator("#ownerOperationsTools")).toHaveCount(0);
  await expect(page.locator("#ownerCockpitTable")).toHaveCount(0);
});

test("authenticated Owner sees seven primary domains including unknown-item resolution and the independent roles workspace", async ({ page }) => {
  test.skip(!ownerEmail || !ownerPassword, "Owner acceptance requires protected COUNTFLOW_OWNER_EMAIL and COUNTFLOW_OWNER_PASSWORD CI secrets.");
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html");
  await page.locator("#email").fill(ownerEmail);
  await page.locator("#password").fill(ownerPassword);
  await page.locator("#loginForm button[type=submit]").click();
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await expect(page.locator(".side .nav[data-tab]")).toHaveCount(7);
  for (const tab of ["audit", "license"]) {
    await page.locator('.side .nav-sub[data-subtab="' + tab + '"]').click();
    await expect(page.locator("#tab-" + tab)).toBeVisible();
  }
  await page.locator('.side .nav[data-tab="roles"]').click();
  await expect(page.locator("#tab-roles")).toBeVisible();
  await expect(page.locator("#roleCreateOpen")).toBeVisible();
  await page.locator('.side .nav[data-tab="members"]').click();
  await expect(page.locator("#openRoleManagementModal")).toHaveCount(0);
  await expect(page.locator("#roleManagementPanel")).toBeHidden();
  await expect(page.locator("#tab-members")).toBeVisible();
  await expect(page.locator("#tab-teams")).toBeHidden();
  await expect(page.locator("#tab-roles")).toHaveCount(1);
  await expect(page.locator("#tab-roles")).toBeHidden();
});

test("production login shell deployment matches the latest main source commit", async ({ request }) => {
  test.setTimeout(210000);
  const expected = process.env.COUNTFLOW_EXPECTED_COMMIT || "";
  test.skip(!expected, "Source commit parity is checked only in CI.");
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await expect.poll(async () => {
    try {
      const response = await request.get(origin + "/build-info.json", { timeout: 10000 });
      if (!response.ok()) return "";
      const info = await response.json();
      return String(info.commit || "");
    } catch {
      return "";
    }
  }, {
    timeout: 180000,
    intervals: [3000, 5000, 10000, 15000],
    message: "Cloudflare Pages Production must publish the exact Git commit under test",
  }).toBe(expected);
});

test("production login shells render in RTL on mobile without authenticated sessions", async ({ browser }) => {
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  const apps = [
    { path: "/countflow-admin.html", login: "#loginView" },
    { path: "/Countflow-supervisor.html", login: "#login" },
    { path: "/countflow.html", login: "#login" },
  ];
  for (const app of apps) {
    const context = await browser.newContext({ viewport: { width: 390, height: 844 } });
    const page = await context.newPage();
    await page.goto(origin + app.path, { waitUntil: "domcontentloaded" });
    await expect(page.locator(app.login)).toBeVisible({ timeout: 20000 });
    await expect(page.locator("#email")).toBeVisible();
    await expect(page.locator("#password")).toBeVisible();
    await expect(page.locator("#loginBtn")).toBeVisible();
    await expect(page.locator("html")).toHaveAttribute("dir", "rtl");
    const formBounds = await page.locator(app.login).boundingBox();
    expect(formBounds?.width || 0).toBeGreaterThan(280);
    expect(formBounds?.left ?? formBounds?.x ?? -1).toBeGreaterThanOrEqual(0);
    expect((formBounds?.x ?? -1) + (formBounds?.width ?? 0)).toBeLessThanOrEqual(390);
    await context.close();
  }
});

test("production login shell renders without an authenticated session", async ({ page }) => {
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html");
  await expect(page.locator("#loginView")).toBeVisible({ timeout: 20000 });
  // Owner and employee accounts use the same entry surface; authorization is server-resolved.
  await expect(page.locator("#loginView h2")).toHaveText("تسجيل الدخول");
  await expect(page.locator("#loginView")).not.toContainText("مالك المنصة المعتمد");
  await expect(page.locator("#email")).toHaveAttribute("placeholder", "البريد الإلكتروني");
  await expect(page.locator("#password")).toBeVisible();
  await expect(page.locator("#loginForm button[type=submit]")).toContainText("تسجيل الدخول");
});


test("G19A Clients separates read-only geographic branches from branch-scoped internal locations", async ({ page }) => {
  await installMockOwnerImportSession(page);
  const clientId = "00000000-0000-4000-8000-000000000011";
  const clientB = "00000000-0000-4000-8000-000000000012";
  const projectId = "00000000-0000-4000-8000-000000000021";
  const projectB = "00000000-0000-4000-8000-000000000022";
  const branchA = "00000000-0000-4000-8000-000000000031";
  const branchB = "00000000-0000-4000-8000-000000000032";
  const branchOther = "00000000-0000-4000-8000-000000000033";
  const siteA = "00000000-0000-4000-8000-000000000041";
  const siteB = "00000000-0000-4000-8000-000000000042";
  const siteOther = "00000000-0000-4000-8000-000000000043";
  await page.addInitScript(({ clientB, projectId, projectB, branchA, branchB, branchOther, siteA, siteB, siteOther }) => {
    const state = (window as any).__countflowImportMock;
    state.tables.count_clients.push({
      id: clientB, code: "QA-ZARA", name: "QA Zara", industry: "retail", status: "active",
      default_timezone: "Africa/Cairo", default_currency: "EGP",
      created_at: "2026-12-01T00:00:00.000Z",
    });
    state.tables.count_projects.push(
      {
        id: projectId, client_id: "00000000-0000-4000-8000-000000000011",
        name: "QA Carrefour", code: "CF-CLIENT-QA-CARREFOUR", status: "active",
        created_at: "2026-12-01T00:00:00.000Z",
      },
      {
        id: projectB, client_id: clientB,
        name: "QA Zara", code: "CF-CLIENT-QA-ZARA", status: "active",
        created_at: "2026-12-01T00:00:01.000Z",
      },
    );
    state.tables.count_locations.push(
      { id: branchA, project_id: projectId, parent_id: null, location_type: "branch", code: "QA-BR-A", name: "فرع القاهرة", sort_order: 0, created_at: "2026-12-01T00:00:00.000Z" },
      { id: siteA, project_id: projectId, parent_id: branchA, location_type: "store", code: "QA-SITE-A", name: "مخزن القاهرة", sort_order: 1, created_at: "2026-12-01T00:00:00.000Z" },
      { id: branchB, project_id: projectId, parent_id: null, location_type: "branch", code: "QA-BR-B", name: "فرع الإسكندرية", sort_order: 2, created_at: "2026-12-01T00:00:00.000Z" },
      { id: siteB, project_id: projectId, parent_id: branchB, location_type: "warehouse", code: "QA-SITE-B", name: "مخزن الإسكندرية", sort_order: 3, created_at: "2026-12-01T00:00:00.000Z" },
      { id: branchOther, project_id: projectB, parent_id: null, location_type: "branch", code: "QA-BR-OTHER", name: "فرع الجيزة", sort_order: 0, created_at: "2026-12-01T00:00:01.000Z" },
      { id: siteOther, project_id: projectB, parent_id: branchOther, location_type: "store", code: "QA-SITE-OTHER", name: "مخزن الجيزة", sort_order: 1, created_at: "2026-12-01T00:00:01.000Z" },
    );
  }, { clientB, projectId, projectB, branchA, branchB, branchOther, siteA, siteB, siteOther });

  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="clients"]').click();
  await page.locator('[data-client-locations="' + clientId + '"]').click();
  await expect(page.locator("#cfClientGeographicBranches")).toContainText("فرع القاهرة");
  await expect(page.locator("#cfClientGeographicBranches")).toContainText("فرع الإسكندرية");
  await expect(page.locator(".cf-location-readonly")).toContainText("لا تُعدّل من هنا");
  await expect(page.locator("#cfClientLocationBranch")).toHaveValue(branchA);
  await expect(page.locator("#cfClientLocationRows")).toContainText("مخزن القاهرة");
  await expect(page.locator("#cfClientLocationRows")).not.toContainText("مخزن الإسكندرية");
  await expect(page.locator('#cfClientLocationRows [data-client-location-edit="' + branchA + '"]')).toHaveCount(0);
  await expect(page.locator('#cfClientLocationRows [data-client-location-edit="' + branchB + '"]')).toHaveCount(0);
  await expect(page.locator("#cfClientLocationType option[value='branch']")).toHaveCount(0);
  await page.locator("#cfClientLocationBranch").selectOption(branchB);
  await expect(page.locator("#cfClientLocationRows")).toContainText("مخزن الإسكندرية");
  await expect(page.locator("#cfClientLocationRows")).not.toContainText("مخزن القاهرة");
  await page.locator("#cfClientLocationsClose").click();

  await page.locator('.side .nav[data-tab="operations"]').click();
  await page.locator("#newOperationButton").click();
  await expect(page.locator("#operationCreateModal")).toBeVisible();
  await page.locator("#taskClient").selectOption(clientId);
  await expect(page.locator('#taskBranchLocation option[value="' + branchA + '"]')).toHaveCount(1);
  await expect(page.locator("#taskBranchLocation")).toBeEnabled();
  await page.locator("#taskBranchLocation").selectOption(branchA);
  const sitesForA = await page.locator("#taskSiteLocation option").evaluateAll(options => options.map(option => (option as HTMLOptionElement).value));
  expect(sitesForA).toContain(siteA);
  expect(sitesForA).not.toContain(siteB);
  await page.locator("#taskBranchLocation").selectOption(branchB);
  const sitesForB = await page.locator("#taskSiteLocation option").evaluateAll(options => options.map(option => (option as HTMLOptionElement).value));
  expect(sitesForB).toContain(siteB);
  expect(sitesForB).not.toContain(siteA);

  await page.locator("#taskClient").selectOption(clientB);
  await expect(page.locator('#taskBranchLocation option[value="' + branchOther + '"]')).toHaveCount(1);
  await expect(page.locator('#taskBranchLocation option[value="' + branchA + '"]')).toHaveCount(0);
  await expect(page.locator('#taskBranchLocation option[value="' + branchB + '"]')).toHaveCount(0);
  await page.locator("#taskBranchLocation").selectOption(branchOther);
  const sitesForOtherClient = await page.locator("#taskSiteLocation option").evaluateAll(options => options.map(option => (option as HTMLOptionElement).value));
  expect(sitesForOtherClient).toContain(siteOther);
  expect(sitesForOtherClient).not.toContain(siteA);
  expect(sitesForOtherClient).not.toContain(siteB);
});


test("Admin login keeps the authenticated workspace visible when a session query fails after sign-in", async ({ page }) => {
  await installMockOwnerImportSession(page);
  const projectId = "00000000-0000-4000-8000-000000000021";
  await page.addInitScript(({ projectId }) => {
    const db = (window as any).__countflowMockDb;
    const state = (window as any).__countflowImportMock;
    const user = {
      id: "00000000-0000-4000-8000-000000000001",
      email: "owner@rawaea.com",
      email_confirmed_at: "2026-01-01T00:00:00.000Z",
      app_metadata: {},
      user_metadata: {},
    };
    state.tables.count_projects.push({
      id: projectId,
      client_id: state.tables.count_clients[0].id,
      name: "QA Admin Bootstrap Scope",
      code: "QA-ADMIN-BOOTSTRAP",
      status: "active",
      created_at: "2026-12-08T00:00:00.000Z",
      updated_at: "2026-12-08T00:00:00.000Z",
    });
    db.auth.getSession = async () => ({ data: { session: null }, error: null });
    db.auth.getUser = async () => ({ data: { user }, error: null });
    db.auth.signInWithPassword = async (credentials: any) => ({
      data: credentials?.email === user.email && credentials?.password
        ? { user, session: { access_token: "qa-admin-access", refresh_token: "qa-admin-refresh" } }
        : { user: null, session: null },
      error: credentials?.email === user.email && credentials?.password
        ? null
        : { message: "Invalid login credentials" },
    });
    const originalFrom = db.from.bind(db);
    db.from = (table: string) => {
      if (table !== "count_sessions") return originalFrom(table);
      const builder: any = {};
      for (const method of ["select", "eq", "order", "limit", "range"]) builder[method] = () => builder;
      builder.then = (resolve: any, reject: any) => Promise.resolve({
        data: null,
        error: { code: "42501", message: "permission denied for function is_countflow_account_active" },
      }).then(resolve, reject);
      return builder;
    };
  }, { projectId });

  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#loginView")).toBeVisible();
  await expect(page.locator("#appView")).toBeHidden();
  await page.locator("#email").fill("owner@rawaea.com");
  await page.locator("#password").fill("qa-password");
  await page.locator("#loginForm button[type='submit']").click();

  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await expect(page.locator("#loginView")).toBeHidden();
  await expect(page.locator("#identity")).toContainText("owner@rawaea.com");
});

test("Admin Overview separates team roster, task assignments and counter eligibility", async ({ page }) => {
  await installMockOwnerImportSession(page);
  const clientA = "00000000-0000-4000-8000-000000000011";
  const clientB = "00000000-0000-4000-8000-000000000012";
  const projectA = "00000000-0000-4000-8000-000000000021";
  const projectB = "00000000-0000-4000-8000-000000000022";
  const projectQA = "00000000-0000-4000-8000-000000000023";
  const sessionA = "00000000-0000-4000-8000-000000000031";
  const sessionB = "00000000-0000-4000-8000-000000000032";
  const sessionPaused = "00000000-0000-4000-8000-000000000033";
  const sessionPlanned = "00000000-0000-4000-8000-000000000034";
  const sessionQA = "00000000-0000-4000-8000-000000000035";
  const userA = "00000000-0000-4000-8000-000000000051";
  const userB = "00000000-0000-4000-8000-000000000052";
  const userD = "00000000-0000-4000-8000-000000000053";
  const userE = "00000000-0000-4000-8000-000000000054";
  const userQA = "00000000-0000-4000-8000-000000000055";
  const userAuditor = "00000000-0000-4000-8000-000000000056";
  const userSupervisorA = "00000000-0000-4000-8000-000000000057";
  const userSupervisorB = "00000000-0000-4000-8000-000000000058";
  const userNoProject = "00000000-0000-4000-8000-000000000059";
  const memberA1 = "00000000-0000-4000-8000-000000000061";
  const memberA2 = "00000000-0000-4000-8000-000000000062";
  const memberB = "00000000-0000-4000-8000-000000000063";
  const memberD = "00000000-0000-4000-8000-000000000064";
  const memberE = "00000000-0000-4000-8000-000000000065";
  const memberQA = "00000000-0000-4000-8000-000000000066";
  const memberAuditor = "00000000-0000-4000-8000-000000000067";
  const memberSupervisorA = "00000000-0000-4000-8000-000000000068";
  const memberSupervisorB = "00000000-0000-4000-8000-000000000069";
  const roleCounter = "00000000-0000-4000-8000-000000000071";
  const roleSupervisor = "00000000-0000-4000-8000-000000000072";
  const roleAuditor = "00000000-0000-4000-8000-000000000073";
  const roleCustomCounter = "00000000-0000-4000-8000-000000000074";
  const teamA = "00000000-0000-4000-8000-000000000081";
  const teamB = "00000000-0000-4000-8000-000000000082";
  const sessionTeamA = "00000000-0000-4000-8000-000000000091";
  const assignmentA = "00000000-0000-4000-8000-000000000101";
  const assignmentB = "00000000-0000-4000-8000-000000000102";
  const assignmentD = "00000000-0000-4000-8000-000000000103";
  const assignmentQA = "00000000-0000-4000-8000-000000000104";

  await page.addInitScript((ids: any) => {
    const cairoMonthParts=new Intl.DateTimeFormat("en-US",{timeZone:"Africa/Cairo",year:"numeric",month:"2-digit"}).formatToParts(new Date());
    const cairoYear=Number(cairoMonthParts.find(part=>part.type==="year")?.value||0);
    const cairoMonth=Number(cairoMonthParts.find(part=>part.type==="month")?.value||0);
    const currentCairoMonthAt=new Date(Date.UTC(cairoYear,cairoMonth-1,10,12,0,0)).toISOString();
    const previousCairoMonthAt=new Date(Date.UTC(cairoYear,cairoMonth-2,10,12,0,0)).toISOString();
    const state = (window as any).__countflowImportMock;
    state.tables.count_teams ||= [];
    state.tables.count_team_members ||= [];
    state.tables.count_session_teams ||= [];
    state.tables.count_session_team_members ||= [];
    state.tables.count_roles.push(
      { id: ids.roleCounter, client_id: null, role_key: "counter", name: "مسؤول الجرد", description: "", scope: "project", is_system: true, is_active: true },
      { id: ids.roleSupervisor, client_id: null, role_key: "supervisor", name: "مشرف", description: "", scope: "project", is_system: true, is_active: true },
      { id: ids.roleAuditor, client_id: null, role_key: "auditor", name: "مراقب", description: "", scope: "project", is_system: true, is_active: true },
      { id: ids.roleCustomCounter, client_id: null, role_key: "counter_delegate", name: "مساعد عدّ", description: "", scope: "project", is_system: false, is_active: true },
    );
    state.tables.count_permissions.push(
      { code: "count.entry.create", name: "تسجيل العد", permission_group: "counting", scope: "project", description: "", is_sensitive: false },
    );
    state.tables.count_role_permissions.push(
      { role_id: ids.roleCounter, permission_code: "app.counter.access" },
      { role_id: ids.roleCounter, permission_code: "count.entry.create" },
      { role_id: ids.roleCustomCounter, permission_code: "count.entry.create" },
      { role_id: ids.roleSupervisor, permission_code: "app.supervisor.access" },
      { role_id: ids.roleSupervisor, permission_code: "team.manage" },
      { role_id: ids.roleSupervisor, permission_code: "operation.read" },
      { role_id: ids.roleAuditor, permission_code: "app.monitoring.access" },
      { role_id: ids.roleAuditor, permission_code: "control.read" },
    );

    state.tables.count_projects.push(
      { id: ids.projectA, client_id: ids.clientA, name: "Carrefour Maadi Workspace", code: "CF-MD-01", status: "active", created_at: "2026-12-01T00:00:00.000Z" },
      { id: ids.projectB, client_id: ids.clientB, name: "Zara Alexandria Workspace", code: "ZR-AX-01", status: "active", created_at: "2026-12-02T00:00:00.000Z" },
      { id: ids.projectQA, client_id: null, name: "QA_P3 Owner Cockpit", code: "QAP3-OWNER-20261215", status: "active", created_at: "2026-12-02T00:00:01.000Z" },
    );
    state.tables.count_clients.push({
      id: ids.clientB, code: "ZR-AX", name: "Zara Alexandria", industry: "retail", status: "active",
      default_timezone: "Africa/Cairo", default_currency: "EGP", created_at: "2026-12-02T00:00:00.000Z",
    });
    state.tables.count_sessions.push(
      { id: ids.sessionA, project_id: ids.projectA, name: "Carrefour Maadi Count", status: "active", operation_type: "full_inventory", operation_code: "CF-OP-A", created_at: currentCairoMonthAt, planned_start_at: currentCairoMonthAt },
      { id: ids.sessionB, project_id: ids.projectB, name: "Zara Alexandria Count", status: "completed", operation_type: "full_inventory", operation_code: "ZR-OP-B", created_at: currentCairoMonthAt, closed_at: currentCairoMonthAt, planned_start_at: currentCairoMonthAt },
      { id: ids.sessionPaused, project_id: ids.projectB, name: "Zara Alexandria Recount", status: "paused", operation_type: "recount", operation_code: "ZR-OP-C", created_at: currentCairoMonthAt, planned_start_at: currentCairoMonthAt },
      { id: ids.sessionPlanned, project_id: ids.projectA, name: "Carrefour Maadi Follow-up", status: "planned", operation_type: "cycle_count", operation_code: "CF-OP-D", created_at: currentCairoMonthAt, planned_start_at: currentCairoMonthAt },
      { id: ids.sessionQA, project_id: ids.projectQA, name: "QA_P3 Owner Cockpit Operation", status: "active", operation_type: "full_inventory", operation_code: "QAP3-OP", created_at: "2026-12-03T03:00:00.000Z", planned_start_at: "2026-12-05T11:00:00.000Z" },
    );
    state.tables.count_operation_overview = [
      {
        client_id: ids.clientA, project_id: ids.projectA, project_name: "Carrefour Maadi Workspace", project_code: "CF-MD-01",
        session_id: ids.sessionA, operation_name: "Carrefour Maadi Count", operation_status: "active",
        active_products: 20, counted_products: 5, operation_created_at: currentCairoMonthAt,
      },
      {
        client_id: ids.clientB, project_id: ids.projectB, project_name: "Zara Alexandria Workspace", project_code: "ZR-AX-01",
        session_id: ids.sessionB, operation_name: "Zara Alexandria Count", operation_status: "completed",
        active_products: 10, counted_products: 10, operation_created_at: previousCairoMonthAt,
      },
      {
        client_id: ids.clientB, project_id: ids.projectB, project_name: "Zara Alexandria Workspace", project_code: "ZR-AX-01",
        session_id: ids.sessionPaused, operation_name: "Zara Alexandria Recount", operation_status: "paused",
        active_products: 0, counted_products: 0, operation_created_at: currentCairoMonthAt,
      },
      {
        client_id: ids.clientA, project_id: ids.projectA, project_name: "Carrefour Maadi Workspace", project_code: "CF-MD-01",
        session_id: ids.sessionPlanned, operation_name: "Carrefour Maadi Follow-up", operation_status: "planned",
        active_products: 0, counted_products: 0, operation_created_at: currentCairoMonthAt,
      },
      {
        client_id: null, project_id: ids.projectQA, project_name: "QA_P3 Owner Cockpit", project_code: "QAP3-OWNER-20261215",
        session_id: ids.sessionQA, operation_name: "QA_P3 Owner Cockpit Operation", operation_status: "active",
        active_products: 1, counted_products: 1, operation_created_at: "2026-12-03T03:00:00.000Z",
      },
    ];
    state.tables.count_members.push(
      { id: ids.memberA1, user_id: ids.userA, project_id: ids.projectA, display_name: "Counter A", username: "counter-a", role: "counter", role_id: ids.roleCounter, status: "active" },
      { id: ids.memberA2, user_id: ids.userA, project_id: ids.projectB, display_name: "Counter A · second membership", username: "counter-a", role: "counter", role_id: ids.roleCounter, status: "active" },
      { id: ids.memberB, user_id: ids.userB, project_id: ids.projectA, display_name: "Counter B", username: "counter-b", role: "counter_delegate", role_id: ids.roleCustomCounter, status: "active" },
      { id: ids.memberD, user_id: ids.userD, project_id: ids.projectB, display_name: "Counter D", username: "counter-d", role: "counter", role_id: ids.roleCounter, status: "active" },
      { id: ids.memberE, user_id: ids.userE, project_id: ids.projectB, display_name: "Counter E", username: "counter-e", role: "counter", role_id: ids.roleCounter, status: "paused" },
      { id: ids.memberQA, user_id: ids.userQA, project_id: ids.projectQA, display_name: "QA Counter", username: "qa-counter", role: "counter", role_id: ids.roleCounter, status: "active" },
      { id: ids.memberAuditor, user_id: ids.userAuditor, project_id: ids.projectA, display_name: "Auditor Not Counter", username: "auditor-a", role: "auditor", role_id: ids.roleAuditor, status: "active" },
      { id: ids.memberSupervisorA, user_id: ids.userSupervisorA, project_id: ids.projectA, display_name: "Supervisor A", username: "supervisor-a", role: "supervisor", role_id: ids.roleSupervisor, status: "active" },
      { id: ids.memberSupervisorB, user_id: ids.userSupervisorB, project_id: ids.projectB, display_name: "Supervisor B", username: "supervisor-b", role: "supervisor", role_id: ids.roleSupervisor, status: "active" },
    );
    state.tables.count_teams.push(
      { id: ids.teamA, project_id: ids.projectA, code: "TEAM-CF", name: "Carrefour Morning Team", status: "active", created_at: "2026-12-03T00:00:00.000Z" },
      { id: ids.teamB, project_id: ids.projectB, code: "TEAM-ZR", name: "Zara Warehouse Team", status: "active", created_at: "2026-12-03T00:10:00.000Z" },
    );
    state.tables.count_team_members.push(
      { id: "mock-team-member-a", project_id: ids.projectA, team_id: ids.teamA, member_id: ids.memberA1, team_role: "leader", status: "active", created_at: "2026-12-03T00:05:00.000Z" },
      { id: "mock-team-member-d", project_id: ids.projectB, team_id: ids.teamB, member_id: ids.memberD, team_role: "member", status: "active", created_at: "2026-12-03T00:15:00.000Z" },
    );
    state.tables.count_session_teams.push(
      { id: ids.sessionTeamA, project_id: ids.projectA, session_id: ids.sessionA, team_id: ids.teamA, status: "active", created_at: "2026-12-03T00:20:00.000Z", removed_at: null },
    );
    state.tables.count_assignments.push(
      { id: ids.assignmentA, project_id: ids.projectA, session_id: ids.sessionA, member_id: ids.memberA1, status: "assigned" },
      { id: ids.assignmentB, project_id: ids.projectA, session_id: ids.sessionPlanned, member_id: ids.memberB, status: "assigned" },
      { id: ids.assignmentD, project_id: ids.projectB, session_id: ids.sessionPaused, member_id: ids.memberD, status: "assigned" },
      { id: ids.assignmentQA, project_id: ids.projectQA, session_id: ids.sessionQA, member_id: ids.memberQA, status: "active" },
    );
    state.tables.count_session_team_members.push(
      { id: "mock-session-team-member-a", project_id: ids.projectA, session_team_id: ids.sessionTeamA, member_id: ids.memberA1, assignment_id: ids.assignmentA, assignment_origin: "team_created", status: "active", created_at: "2026-12-03T00:21:00.000Z", removed_at: null },
      { id: "mock-session-team-member-bad", project_id: ids.projectA, session_team_id: ids.sessionTeamA, member_id: ids.memberA1, assignment_id: ids.assignmentB, assignment_origin: "team_created", status: "active", created_at: "2026-12-03T00:22:00.000Z", removed_at: null },
    );
    state.tables.count_user_accounts ||= [];
    state.tables.count_user_accounts.push(
      { user_id: ids.userNoProject, email: "standalone@example.invalid", display_name: "Standalone active member", default_role_id: null, status: "active", project_assignments: [] },
      { user_id: ids.userA, email: "counter-a@example.invalid", display_name: "Counter A account", default_role_id: ids.roleAuditor, status: "active", project_assignments: [
        { project_id: ids.projectA, project_name: "Carrefour Maadi Workspace", project_code: "CF-MD-01", membership_status: "active", membership_role_name: "مسؤول الجرد", operation_count: 1 },
        { project_id: ids.projectB, project_name: "Zara Alexandria Workspace", project_code: "ZR-AX-01", membership_status: "active", membership_role_name: "مسؤول الجرد", operation_count: 0 },
      ] },
      { user_id: ids.userB, email: "counter-b@example.invalid", display_name: "Counter B", default_role_id: ids.roleCustomCounter, status: "active", project_assignments: [{ project_id: ids.projectA, project_name: "Carrefour Maadi Workspace", project_code: "CF-MD-01", membership_status: "active", membership_role_name: "مساعد عدّ", operation_count: 1 }] },
      { user_id: ids.userD, email: "counter-d@example.invalid", display_name: "Counter D", default_role_id: ids.roleCounter, status: "active", project_assignments: [{ project_id: ids.projectB, project_name: "Zara Alexandria Workspace", project_code: "ZR-AX-01", membership_status: "active", membership_role_name: "مسؤول الجرد", operation_count: 1 }] },
      { user_id: ids.userQA, email: "qa-counter@example.invalid", display_name: "QA Counter", default_role_id: ids.roleCounter, status: "active", project_assignments: [{ project_id: ids.projectQA, project_name: "QA_P3 Owner Cockpit", project_code: "QAP3-OWNER-20261215", membership_status: "active", membership_role_name: "مسؤول الجرد", operation_count: 1 }] },
      { user_id: ids.userAuditor, email: "auditor@example.invalid", display_name: "Auditor Not Counter", default_role_id: ids.roleAuditor, status: "active", project_assignments: [{ project_id: ids.projectA, project_name: "Carrefour Maadi Workspace", project_code: "CF-MD-01", membership_status: "active", membership_role_name: "مراقب", operation_count: 1 }] },
      { user_id: ids.userSupervisorA, email: "supervisor-a@example.invalid", display_name: "Supervisor A", default_role_id: ids.roleSupervisor, status: "active", project_assignments: [{ project_id: ids.projectA, project_name: "Carrefour Maadi Workspace", project_code: "CF-MD-01", membership_status: "active", membership_role_name: "مشرف", operation_count: 1 }] },
      { user_id: ids.userSupervisorB, email: "supervisor-b@example.invalid", display_name: "Supervisor B", default_role_id: ids.roleSupervisor, status: "active", project_assignments: [{ project_id: ids.projectB, project_name: "Zara Alexandria Workspace", project_code: "ZR-AX-01", membership_status: "active", membership_role_name: "مشرف", operation_count: 1 }] },
    );
    state.platformKpiCalls = [];
    const db = (window as any).__countflowMockDb;
    const originalRpc = db.rpc.bind(db);
    db.rpc = async (name: string, args: any) => {
      if (name === "count_user_directory") return { data: state.tables.count_user_accounts.map((account: any) => {
        const role = state.tables.count_roles.find((item: any) => item.id === account.default_role_id);
        return { ...account, role_id: account.default_role_id, role_key: role?.role_key || null, role_name: role?.name || null };
      }), error: null };
      if (name === "count_project_member_directory_v2") {
        return { data: [
          { id: ids.memberA1, user_id: ids.userA, project_id: ids.projectA, display_name: "Counter A", username: "counter-a", role: "counter", role_id: ids.roleCounter, status: "active", application_permissions: ["app.counter.access"] },
          { id: ids.memberA2, user_id: ids.userA, project_id: ids.projectB, display_name: "Counter A · second membership", username: "counter-a", role: "counter", role_id: ids.roleCounter, status: "active", application_permissions: ["app.counter.access"] },
          { id: ids.memberB, user_id: ids.userB, project_id: ids.projectA, display_name: "Counter B", username: "counter-b", role: "counter_delegate", role_id: ids.roleCustomCounter, status: "active", application_permissions: [] },
          { id: ids.memberD, user_id: ids.userD, project_id: ids.projectB, display_name: "Counter D", username: "counter-d", role: "counter", role_id: ids.roleCounter, status: "active", application_permissions: ["app.counter.access"] },
          { id: ids.memberE, user_id: ids.userE, project_id: ids.projectB, display_name: "Counter E", username: "counter-e", role: "counter", role_id: ids.roleCounter, status: "paused", application_permissions: ["app.counter.access"] },
          { id: ids.memberQA, user_id: ids.userQA, project_id: ids.projectQA, display_name: "QA Counter", username: "qa-counter", role: "counter", role_id: ids.roleCounter, status: "active", application_permissions: ["app.counter.access"] },
          { id: ids.memberAuditor, user_id: ids.userAuditor, project_id: ids.projectA, display_name: "Auditor Not Counter", username: "auditor-a", role: "auditor", role_id: ids.roleAuditor, status: "active", application_permissions: ["app.monitoring.access"] },
          { id: ids.memberSupervisorA, user_id: ids.userSupervisorA, project_id: ids.projectA, display_name: "Supervisor A", username: "supervisor-a", role: "supervisor", role_id: ids.roleSupervisor, status: "active", application_permissions: ["app.supervisor.access","team.manage","operation.read"] },
          { id: ids.memberSupervisorB, user_id: ids.userSupervisorB, project_id: ids.projectB, display_name: "Supervisor B", username: "supervisor-b", role: "supervisor", role_id: ids.roleSupervisor, status: "active", application_permissions: ["app.supervisor.access","team.manage","operation.read"] },
        ], error: null };
      }
      if (name === "count_admin_platform_kpis") {
        state.platformKpiCalls.push({ name, args });
        return { data: [{ operations_this_month: 99, active_operations: 99, completed_operations: 99 }], error: null };
      }
      return originalRpc(name, args);
    };
  }, {
    clientA, clientB, projectA, projectB, projectQA, sessionA, sessionB, sessionPaused, sessionPlanned, sessionQA,
    userA, userB, userD, userE, userQA, userAuditor, userSupervisorA, userSupervisorB, userNoProject, memberA1, memberA2, memberB, memberD, memberE, memberQA, memberAuditor, memberSupervisorA, memberSupervisorB,
    roleCounter, roleSupervisor, roleAuditor, roleCustomCounter, teamA, teamB, sessionTeamA,
    assignmentA, assignmentB, assignmentD, assignmentQA,
  });

  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await expect(page.locator("#loginView")).toBeHidden();
  await expect(page.locator("#overviewMonth")).toHaveValue("current");
  await expect(page.locator("#overviewMonthTitle")).toHaveText("هذا الشهر");
  await expect(page.locator("#overviewCompletedCount")).toHaveText("١");
  await expect(page.locator("#overviewActiveCount")).toHaveText("١");
  await expect(page.locator("#overviewAttentionCount")).toHaveText("٣");
  await expect(page.locator("#overviewCoverageCount")).toHaveText("25.0%");
  await expect(page.locator("#overviewAttentionList")).toContainText("Carrefour Maadi Count");
  await expect(page.locator("#overviewAttentionList")).toContainText("Zara Alexandria Recount");
  await expect(page.locator("#overviewAttentionList")).toContainText("Carrefour Maadi Follow-up");
  await expect(page.locator("#overviewAttentionList")).not.toContainText("QA_P3");
  await expect(page.locator("#overviewConnectionState")).toContainText("آخر تحديث");
  await expect(page.locator("#overviewNewOperation")).toBeVisible();
  await expect(page.locator("#overviewProjectFilter")).toHaveCount(0);

  await expect(page.locator("#overviewTeamText")).toHaveText("٣ يعملون · ٤ متاحون · ١ متوقف");
  await expect(page.locator("#overviewTeamPopulationText")).toHaveCount(0);
  await expect(page.locator("#overviewTeamBasis")).toHaveCount(0);

  await expect(page.locator("#overviewTeamDetails")).toHaveText("تفصيل الفريق والمهام");
  await page.locator("#overviewTeamDetails").click();
  const teamModal = page.locator("#overviewTeamDetailsModal");
  await expect(teamModal).toBeVisible();
  await expect(page.locator("#overviewTeamDetailsTitle")).toHaveText("تفصيل الفريق والمهام");
  const teamBreakdown = teamModal.locator("#overviewTeamDetailsContent table.cf-overview-team-breakdown");
  await expect(teamBreakdown).toHaveCount(1);
  await expect(teamBreakdown.locator("thead th")).toHaveText(["الفئة", "يعملون", "متاحون"]);
  const detailRows = teamBreakdown.locator("tbody tr");
  await expect(detailRows).toHaveCount(4);
  await expect(detailRows.nth(0).locator("th")).toHaveText("عدادات");
  await expect(detailRows.nth(0).locator("td")).toHaveText(["٢", "٠"]);
  await expect(detailRows.nth(1).locator("th")).toHaveText("مشرفون");
  await expect(detailRows.nth(1).locator("td")).toHaveText(["٠", "٢"]);
  await expect(detailRows.nth(2).locator("th")).toHaveText("مراقبون");
  await expect(detailRows.nth(2).locator("td")).toHaveText(["٠", "١"]);
  await expect(detailRows.nth(3).locator("th")).toHaveText("متوقفون");
  await expect(detailRows.nth(3).locator("td")).toHaveText(["—", "١"]);
  await expect(page.locator("#overviewTeamDetailsContent p")).toHaveCount(0);
  await expect(page.locator("#overviewTeamDetailsContent")).not.toContainText("بلا إسناد");
  await expect(page.locator("#overviewTeamDetailsContent")).not.toContainText("أخرى");
  const detailCardStyle = await teamModal.locator(".dialog-card").evaluate((element) => {
    const style = getComputedStyle(element);
    return { overflowY: style.overflowY, maxHeight: style.maxHeight };
  });
  expect(detailCardStyle.maxHeight).toBe("none");
  expect(["auto", "scroll"]).not.toContain(detailCardStyle.overflowY);
  await expect(page.locator("#overviewTeamDetailsContent")).not.toContainText("QA Counter");
  await page.locator("#overviewTeamDetailsClose").click();
  await expect(teamModal).toBeHidden();

  await page.locator('.side .nav[data-tab="operations"]').click();
  await expect(page.locator("#operationQaExclusionNotice")).toContainText("تم استبعاد ١ مهمة اختبار");
  await expect(page.locator("#operationResultCount")).toContainText("٤");
  await expect(page.locator("#operationsTable")).not.toContainText("QA_P3");
  await expect(page.locator("#operationsTable")).toContainText("Carrefour Maadi Count");
  const compactHeaders = await page.locator("#operationsTable thead th").allTextContents();
  expect(compactHeaders).toEqual(["العملية", "العميل", "الحالة", "التقدم", "الفرق", "تاريخ البداية", "الإجراءات"]);
  const activeOperationRow = page.locator("#operationsTable tbody tr.cf-operation-row").filter({ hasText: "Carrefour Maadi Count" });
  await expect(activeOperationRow).toBeVisible();
  await expect(activeOperationRow.locator("td").nth(3)).toContainText("25.0%");
  await expect(activeOperationRow.locator("td").nth(4)).toHaveText("١");
  await expect(activeOperationRow.locator("[data-operation-details]")).toHaveCount(0);
  await expect(activeOperationRow.locator("[data-operation-preview]")).toBeVisible();
  await expect(activeOperationRow.locator("[data-operation-edit]")).toBeVisible();
  await activeOperationRow.locator("[data-operation-edit]").click();
  await expect(page.locator("#tab-operation-edit")).toBeVisible();
  await expect(page.locator("#operationEditsessionName")).toHaveValue("Carrefour Maadi Count");
  await expect(page.locator("#operationDetailModal")).toHaveCount(0);
  await page.locator("#operationEditBack").click();
  await expect(page.locator("#tab-operations")).toBeVisible();
  await page.locator('.side .nav[data-tab="overview"]').click();

  await page.locator('[data-overview-metric="active"]').click();
  await expect(page.locator("#operationResultCount")).toHaveText("١ مهمة");
  await expect(page.locator("#operationsTable")).toContainText("Carrefour Maadi Count");
  await expect(page.locator("#operationsTable")).not.toContainText("QA_P3");
  await expect(page.locator("#operationsTable")).not.toContainText("Zara Alexandria Count");

  await page.locator('.side .nav[data-tab="overview"]').click();
  await page.locator('[data-overview-metric="completed"]').click();
  await expect(page.locator("#operationResultCount")).toHaveText("١ مهمة");
  await expect(page.locator("#operationsTable")).toContainText("Zara Alexandria Count");
  const completedHeaders = await page.locator("#operationsTable thead th").allTextContents();
  expect(completedHeaders).toEqual(["العملية", "العميل", "الحالة", "التقدم", "الفرق", "تاريخ البداية", "الإجراءات"]);
  const completedOperationRow = page.locator("#operationsTable tbody tr.cf-operation-row").filter({ hasText: "Zara Alexandria Count" });
  await expect(completedOperationRow.locator("td")).toHaveCount(7);
  await expect(completedOperationRow.locator("td").nth(5)).not.toHaveText("—");
  await expect(page.locator("#operationsTable")).not.toContainText("QA_P3");
  await expect(page.locator("#operationsTable")).not.toContainText("Carrefour Maadi Count");

  await page.locator('.side .nav[data-tab="overview"]').click();
  await page.locator('[data-overview-metric="attention"]').click();
  await expect(page.locator("#operationResultCount")).toHaveText("٣ مهمة");
  await expect(page.locator("#operationsTable")).toContainText("Carrefour Maadi Count");
  await expect(page.locator("#operationsTable")).toContainText("Zara Alexandria Recount");
  await expect(page.locator("#operationsTable")).toContainText("Carrefour Maadi Follow-up");
  await expect(page.locator("#operationsTable")).not.toContainText("QA_P3");

  const legacyKpiCalls = await page.evaluate(() => (window as any).__countflowImportMock.platformKpiCalls);
  expect(legacyKpiCalls).toHaveLength(0);
});

test("Admin Client Directory keeps the latest filtered snapshot when an older query completes late", async ({ page }) => {
  await installMockOwnerImportSession(page);
  const clientA = "00000000-0000-4000-8000-000000000111";
  const clientB = "00000000-0000-4000-8000-000000000112";
  await page.addInitScript((ids: any) => {
    const state = (window as any).__countflowImportMock;
    state.tables.count_clients = [
      { id: ids.clientA, code: "CLIENT-ALPHA", name: "Alpha Distribution", industry: "retail", contact_name: "Contact A", contact_email: "alpha@example.invalid", contact_phone: "01000000001", default_timezone: "Africa/Cairo", default_currency: "EGP", status: "active", created_at: "2026-12-01T00:00:00.000Z" },
      { id: ids.clientB, code: "CLIENT-BETA", name: "Beta Wholesale", industry: "distribution", contact_name: "Contact B", contact_email: "beta@example.invalid", contact_phone: "01000000002", default_timezone: "Africa/Cairo", default_currency: "EGP", status: "suspended", created_at: "2026-12-02T00:00:00.000Z" },
    ];
    state.tables.count_projects = [];
    state.tables.count_client_members = [];
    state.tables.count_user_accounts = [];
    state.delayNextClientListRequest = 0;
    const db = (window as any).__countflowMockDb;
    const originalFrom = db.from.bind(db);
    db.from = (table: string) => {
      const query = originalFrom(table);
      if (table === "count_clients") {
        const originalThen = query.then.bind(query);
        query.then = (resolve: any, reject: any) => originalThen((result: any) => {
          const delay = Number(state.delayNextClientListRequest || 0);
          if (delay > 0 && result.data) {
            state.delayNextClientListRequest = 0;
            return new Promise(done => setTimeout(() => done(resolve ? resolve(result) : result), delay));
          }
          return resolve ? resolve(result) : result;
        }, reject);
      }
      return query;
    };
  }, { clientA, clientB });

  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="clients"]').click();
  await expect(page.locator("#clientList")).toContainText("Alpha Distribution");
  await expect(page.locator("#clientList")).toContainText("Beta Wholesale");
  await expect(page.locator("#clientResultCount")).toContainText("٢ عميل");
  await expect(page.locator("#clientSummaryTotal")).toHaveText("٢");
  await expect(page.locator("#clientSummaryActive")).toHaveText("١");
  await expect(page.locator("#clientSummarySuspended")).toHaveText("١");
  await expect(page.locator("#clientSummaryManagers")).toHaveText("٠");

  await page.evaluate(() => { (window as any).__countflowImportMock.delayNextClientListRequest = 1100; });
  await page.locator("#clientSearch").fill("Alpha");
  await page.waitForTimeout(350);
  await page.locator("#clientSearch").fill("Beta");
  await expect(page.locator("#clientList")).toContainText("Beta Wholesale");
  await expect(page.locator("#clientList")).not.toContainText("Alpha Distribution");
  await page.waitForTimeout(1200);
  await expect(page.locator("#clientList")).toContainText("Beta Wholesale");
  await expect(page.locator("#clientList")).not.toContainText("Alpha Distribution");
  await expect(page.locator("#clientResultCount")).toContainText("عرض 1–1 من ١ عميل");

  await page.locator("#clientClearFilters").click();
  await expect(page.locator("#clientList")).toContainText("Alpha Distribution");
  await expect(page.locator("#clientList")).toContainText("Beta Wholesale");
  await page.waitForTimeout(500);
  await expect(page.locator("#clientList")).toContainText("Alpha Distribution");
  await expect(page.locator("#clientList")).toContainText("Beta Wholesale");
});
test("roles and users E2E edits a functional role from its row, then manages custom roles and accounts separately", async ({ page }) => {
  await installMockOwnerPermissionWorkspace(page);
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    state.tables.count_roles.push(
      { id: "mock-system-counter", client_id: null, role_key: "counter", name: "مسؤول الجرد", description: "دور العد الوظيفي", scope: "project", is_system: true, is_active: true },
      { id: "mock-system-client-admin", client_id: null, role_key: "client_admin", name: "مدير العميل", description: "دور إدارة العميل", scope: "client", is_system: true, is_active: true }
    );
    state.tables.count_role_permissions.push(
      { role_id: "mock-system-counter", permission_code: "app.counter.access" },
      { role_id: "mock-system-counter", permission_code: "count.entry.create" },
      { role_id: "mock-system-counter", permission_code: "operation.read" }
    );
  });
  await page.waitForFunction(() => Boolean((window as any).Swal?.fire));
  await page.evaluate(() => {
    const swal = (window as any).Swal;
    (window as any).__countflowOriginalSwalFire = swal.fire.bind(swal);
    swal.fire = async () => ({ isConfirmed: true, value: true });
  });
  await page.locator('.side .nav[data-tab="roles"]').click();
  await expect(page.locator("#tab-roles")).toBeVisible();
  await expect(page.locator("#systemRoleList")).toContainText("مسؤول الجرد");
  await expect(page.locator("#systemRoleList")).not.toContainText("مدير العميل");
  await page.locator('#systemRoleList tr[data-edit-system-role="mock-system-counter"]').click();
  await expect(page.locator("#roleManagementPanel")).toBeVisible();
  await expect(page.locator("#roleEditorModeNotice")).toContainText("مسؤول الجرد");
  await expect(page.locator("#customRoleName")).toHaveValue("مسؤول الجرد");
  await expect(page.locator("#customRoleName")).toBeDisabled();
  await expect(page.locator("#deleteCustomRoleFromEditor")).toBeHidden();
  await expect(page.locator("#rolePermissionApps")).toContainText("تطبيق العد");
  await expect(page.locator("#rolePermissionGranted")).toContainText("عرض العمليات");
  await expect(page.locator("#rolePermissionAvailable")).toContainText("عرض الفريق");
  await page.locator("#rolePermissionSearch").fill("الفريق");
  await expect(page.locator("#rolePermissionAvailable")).toContainText("عرض الفريق");
  await page.locator('#rolePermissionOptions input[value="team.read"]').check();
  // Keep the filter active through save; hidden grants must remain in the canonical selection.
  await page.locator("#rolePermissionSearch").fill("العمليات");
  await expect(page.locator('#rolePermissionOptions input[value="operation.read"]')).toBeChecked();
  await page.locator('#rolePermissionOptions input[value="operation.read"]').uncheck();
  await expect(page.locator("#rolePermissionGranted")).not.toContainText("عرض العمليات");
  await expect(page.locator("#rolePermissionAvailable")).toContainText("عرض العمليات");
  await page.locator("#saveCustomRole").click();
  await expect(page.locator("#roleManagementPanel")).toBeHidden();
  const systemEdit = await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    return {
      codes: state.tables.count_role_permissions.filter((item: any) => item.role_id === "mock-system-counter").map((item: any) => item.permission_code).sort(),
      calls: state.rpcCalls.filter((call: any) => call.name === "count_update_system_role_permissions"),
    };
  });
  expect(systemEdit.codes).toEqual(["app.counter.access", "count.entry.create", "team.read"].sort());
  expect(systemEdit.calls).toHaveLength(1);

  await page.locator('.side .nav[data-tab="members"]').click();
  await expect(page.locator("#tab-members")).toBeVisible();
  await expect(page.locator("#openRoleManagementModal")).toHaveCount(0);
  await page.locator('.side .nav[data-tab="roles"]').click();
  await expect(page.locator("#roleCreateOpen")).toBeVisible();
  await page.locator("#roleCreateOpen").click();
  await expect(page.locator("#roleManagementPanel")).toBeVisible();
  await expect(page.locator("#roleManagementPanel")).toHaveAttribute("aria-hidden", "false");
  await expect(page.locator("#roleClientScope")).toHaveValue("");
  await expect(page.locator('#rolePermissionOptions input[value="app.admin.access"]')).toBeAttached();


  await page.locator("#customRoleName").fill("مشرف جرد عام");
  await page.locator("#customRoleDescription").fill("إدارة العمليات والفريق واستخدام تطبيق المشرف.");
  for (const permission of ["app.admin.access", "operation.read", "team.manage", "app.supervisor.access"]) {
    await page.locator('#rolePermissionOptions input[value="' + permission + '"]').check();
  }
  await page.locator("#saveCustomRole").click();
  await expect(page.locator("#customRoleList")).toContainText("مشرف جرد عام");
  const savedRole = await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    const role = state.tables.count_roles.find((item: any) => item.name === "مشرف جرد عام");
    const codes = state.tables.count_role_permissions.filter((item: any) => item.role_id === role?.id).map((item: any) => item.permission_code).sort();
    return { role, codes };
  });
  expect(savedRole.role?.client_id).toBeNull();
  expect(savedRole.role?.scope).toBe("project");
  expect(savedRole.role?.is_system).toBe(false);
  expect(savedRole.codes).toEqual(["app.admin.access", "app.supervisor.access", "operation.read", "team.manage"].sort());

  // The saved role name itself is an accessible entry point to its editor.
  await page.locator('[data-edit-custom-role="' + savedRole.role.id + '"]').first().click();
  await expect(page.locator("#roleManagementPanel")).toBeVisible();
  await expect(page.locator("#customRoleId")).toHaveValue(savedRole.role.id);
  await expect(page.locator("#customRoleName")).toHaveValue("مشرف جرد عام");
  await expect(page.locator('#rolePermissionOptions input[value="operation.read"]')).toBeChecked();
  await page.locator("#customRoleName").fill("مشرف جرد معدل");
  await page.locator("#customRoleDescription").fill("وصف معدل مع اختبار استعادة الصلاحيات.");
  await page.locator('#rolePermissionOptions input[value="operation.read"]').uncheck();
  await page.locator('#rolePermissionOptions input[value="operation.manage"]').check();
  await page.locator("#saveCustomRole").click();
  await expect(page.locator("#customRoleList")).toContainText("مشرف جرد معدل");
  const editedRole = await page.evaluate((roleId: string) => {
    const state = (window as any).__countflowImportMock;
    const role = state.tables.count_roles.find((item: any) => item.id === roleId);
    const codes = state.tables.count_role_permissions.filter((item: any) => item.role_id === roleId).map((item: any) => item.permission_code).sort();
    return { role, codes };
  }, savedRole.role.id);
  expect(editedRole.role.name).toBe("مشرف جرد معدل");
  expect(editedRole.role.description).toBe("وصف معدل مع اختبار استعادة الصلاحيات.");
  expect(editedRole.codes).toEqual(["app.admin.access", "app.supervisor.access", "operation.manage", "team.manage"].sort());

  // Saving a custom role closes the editor after the atomic RPC succeeds.
  await expect(page.locator("#roleManagementPanel")).toBeHidden();
  const atomicRoleEdit = await page.evaluate(() => (window as any).__countflowImportMock.rpcCalls.filter((call: any) => call.name === "count_update_custom_project_role"));
  expect(atomicRoleEdit).toHaveLength(1);
  await page.locator('.side .nav[data-tab="members"]').click();
  await page.locator("#memberCreateOpen").click();
  await expect(page.locator("#memberCreateModal")).toBeVisible();
  await expect(page.locator("#memberCreateProject")).toHaveValue("");
  await page.locator("#memberName").fill("أحمد محمد");
  await page.locator("#memberEmail").fill("ahmed.qa@example.invalid");
  await page.locator("#memberPassword").fill("QA-Only-Password-123!");
  await page.locator("#memberRole").selectOption(String(savedRole.role.id));
  await expect(page.locator("#memberCreateSubmit")).toBeEnabled();
  await page.locator("#memberCreateSubmit").click();
  await expect(page.locator("#memberCreateModal")).toBeHidden();
  let provision = await page.evaluate(() => (window as any).__countflowImportMock.provisionCalls[0]);
  expect(provision.name).toBe("counting-provision-member");
  expect(provision.body.project_id).toBeUndefined();
  expect(provision.body.email).toBe("ahmed.qa@example.invalid");
  expect(provision.body.display_name).toBe("أحمد محمد");
  expect(provision.body.role_id).toBe(savedRole.role.id);
  expect(await page.locator("#memberTable")).toContainText("أحمد محمد");
  await expect(page.locator("#memberTable")).not.toContainText("لا يملك وصولاً تشغيلياً");

  const accountId = await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    const project = state.tables.count_projects.find((row: any) => row.id === "00000000-0000-4000-8000-000000000022");
    state.tables.count_roles.push({
      id: "qa-client-project-role", client_id: project.client_id,
      role_key: "qa_client_project", name: "مشرف خاص بالعميل",
      scope: "project", is_system: false, is_active: true,
    });
    return state.tables.count_user_accounts[0].user_id;
  });
  await page.evaluate(() => {
    const originalFire = (window as any).__countflowOriginalSwalFire;
    if (typeof originalFire !== "function") throw new Error("Original SweetAlert handler was not preserved");
    (window as any).Swal.fire = originalFire;
  });
  const accountRow = page.locator('[data-user-row="' + accountId + '"]');
  await accountRow.locator("td").first().click();
  await expect(page.locator(".swal2-popup")).toBeVisible();
  await expect(page.locator(".swal2-popup")).toContainText("ahmed.qa@example.invalid");
  await expect(page.locator(".swal2-popup .cf-user-manage-apps")).toContainText("الحساب نشط ويمكنه تسجيل الدخول");
  await expect(page.locator(".swal2-popup [data-manage-action='attach-project']")).toHaveText(/ربط بمشروع/);
  await page.locator(".swal2-popup .swal2-cancel").click();
  await page.locator('[data-user-manage="' + accountId + '"]').click();
  await expect(page.locator(".swal2-popup")).toBeVisible();
  await page.locator(".swal2-popup [data-manage-action='attach-project']").click();
  await expect(page.locator("#memberCreateModal")).toBeVisible();
  await expect(page.locator("#memberEmail")).toHaveValue("ahmed.qa@example.invalid");
  await expect(page.locator("#memberEmail")).toBeDisabled();
  await expect(page.locator("#memberPassword")).toBeDisabled();
  await page.locator("#memberCreateProject").selectOption("00000000-0000-4000-8000-000000000022");
  await expect(page.locator('#memberRole option[value="qa-client-project-role"]')).toHaveCount(1);
  await page.locator("#memberRole").selectOption("qa-client-project-role");
  await expect(page.locator("#memberCreateSubmit")).toBeEnabled();
  await page.locator("#memberCreateSubmit").click();
  await expect(page.locator("#memberCreateModal")).toBeHidden();
  provision = await page.evaluate(() => (window as any).__countflowImportMock.provisionCalls[1]);
  expect(provision.body.project_id).toBe("00000000-0000-4000-8000-000000000022");
  expect(provision.body.email).toBe("ahmed.qa@example.invalid");
  expect(provision.body.password).toBe("");
  expect(provision.body.role_id).toBe("qa-client-project-role");
  expect(await page.evaluate(() => (window as any).__countflowImportMock.tables.count_user_accounts[0].default_role_id)).toBe(savedRole.role.id);
  expect(await page.evaluate(() => (window as any).__countflowImportMock.tables.count_user_accounts.length)).toBe(1);
  expect(await page.evaluate(() => (window as any).__countflowImportMock.tables.count_members.length)).toBe(1);

  // An unused custom role can be deleted directly from its editor; system roles stay protected.
  await page.locator('.side .nav[data-tab="roles"]').click();
  await page.locator("#roleCreateOpen").click();
  await page.locator("#customRoleName").fill("دور قابل للحذف");
  await page.locator("#customRoleDescription").fill("دور مخصص غير مسند لاختبار الحذف.");
  await page.locator("#saveCustomRole").click();
  const deletableRole = await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    return state.tables.count_roles.find((role: any) => role.name === "دور قابل للحذف");
  });
  expect(deletableRole?.id).toBeTruthy();
  await page.locator('[data-edit-custom-role="' + deletableRole.id + '"]').first().click();
  await expect(page.locator("#roleManagementPanel")).toBeVisible();
  await expect(page.locator("#deleteCustomRoleFromEditor")).toBeVisible();
  await page.locator("#deleteCustomRoleFromEditor").click();
  await expect(page.locator("#roleManagementPanel")).toBeVisible();
  await expect(page.locator(".swal2-popup")).toContainText("سيُحذف الدور المخصص");
  await page.locator(".swal2-popup .swal2-confirm").click();
  await expect(page.locator("#roleManagementPanel")).toBeHidden();
  const deletion = await page.evaluate((id: string) => {
    const state = (window as any).__countflowImportMock;
    return {
      roleExists: state.tables.count_roles.some((role: any) => role.id === id),
      grants: state.tables.count_role_permissions.filter((grant: any) => grant.role_id === id),
    };
  }, deletableRole.id);
  expect(deletion.roleExists).toBe(false);
  expect(deletion.grants).toHaveLength(0);
});

test("Owner creates a new operational account without showing project linking in the create modal", async ({ page }) => {
  await installMockOwnerPermissionWorkspace(page);
  await page.addInitScript(() => {
    const state = (window as any).__countflowImportMock;
    state.tables.count_projects = state.tables.count_projects.filter((project: any) =>
      project.id === "00000000-0000-4000-8000-000000000021"
    );
    state.tables.count_roles = [{
      id: "qa-g12-create-counter-role", client_id: null, role_key: "counter",
      name: "مسؤول جرد QA", description: "", scope: "project", is_system: true, is_active: true,
    }];
    state.tables.count_role_permissions = [
      { role_id: "qa-g12-create-counter-role", permission_code: "app.counter.access" },
      { role_id: "qa-g12-create-counter-role", permission_code: "count.entry.create" },
    ];
  });
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="members"]').click();
  await page.locator("#memberCreateOpen").click();
  await expect(page.locator("#memberCreateModal")).toBeVisible();
  await expect(page.locator("#memberCreateProjectField")).toBeHidden();
  await expect(page.locator("#memberCreateProject")).toHaveValue("");
  await expect(page.locator("#memberCreateProjectScope")).toContainText("سيُنشأ الحساب نشطًا");
  await page.locator("#memberName").fill("QA G12 Active Counter");
  await page.locator("#memberEmail").fill("qa.g12.active@example.invalid");
  await page.locator("#memberPassword").fill("QaG12StrongPass123!");
  await page.locator("#memberRole").selectOption("qa-g12-create-counter-role");
  await expect(page.locator("#memberCreateSubmit")).toBeEnabled();

  await page.evaluate(() => {
    const db = (window as any).__countflowMockDb;
    const state = (window as any).__countflowImportMock;
    state.provisionCalls = [];
    db.functions = {
      invoke: async (name: string, options: any) => {
        state.provisionCalls.push({ name, body: { ...(options?.body || {}) } });
        if (name !== "counting-provision-member") return { data: null, error: { message: "UNEXPECTED_EDGE_FUNCTION" } };
        return { data: {
          ok: true, account_only: true, user_id: "QA_G12_ACTIVE_ACCOUNT",
          status: "active", role: "counter",
        }, error: null };
      },
    };
  });
  await page.locator("#memberCreateSubmit").click();
  await expect(page.locator("#memberCreateModal")).toBeHidden();
  const createCall = await page.evaluate(() => (window as any).__countflowImportMock.provisionCalls?.[0] || null);
  expect(createCall?.name).toBe("counting-provision-member");
  expect(createCall?.body?.action).toBe("create");
  expect(createCall?.body?.email).toBe("qa.g12.active@example.invalid");
  expect(createCall?.body?.role).toBe("counter");
  expect(createCall?.body?.project_id).toBeUndefined();
});

test("Owner Users Manage releases open operations and preserves active account, membership and count history", async ({ page }) => {
  await installMockOwnerImportSession(page);
  await page.addInitScript(() => {
    const state = (window as any).__countflowImportMock;
    const db = (window as any).__countflowMockDb;
    const projectId = "00000000-0000-4000-8000-000000000022";
    const roleId = "qa-d2-role";
    const sessionId = "qa-d2-owner-ui-session";
    const teamId = "qa-d2-owner-ui-session-team";
    const memberId = "qa-d2-owner-ui-member";
    const assignmentId = "qa-d2-owner-ui-assignment";
    const account = {
      user_id: "qa-d2-owner-ui-user", email: "qa.d2.user@example.invalid", display_name: "QA_D2 User",
      default_role_id: roleId, status: "active",
      project_assignments: [{ project_id: projectId, project_name: "QA Zara", project_code: "CF-CLIENT-QA-ZARA", membership_status: "active", membership_role_name: "مسؤول جرد QA D2", operation_count: 1 }],
    };
    const member = {
      id: memberId, user_id: account.user_id, project_id: projectId,
      display_name: account.display_name, username: "qa-d2-user", role: "counter", role_id: roleId,
      role_name: "مسؤول جرد QA D2", status: "active", application_permissions: ["app.counter.access","count.operation.assignable"],
    };
    state.tables.count_projects.push({
      id: projectId, client_id: "00000000-0000-4000-8000-000000000011",
      code: "CF-CLIENT-QA-ZARA", name: "QA Zara", status: "active",
      created_at: "2026-12-20T00:00:00.000Z",
    });
    state.tables.count_roles.push({
      id: roleId, client_id: null, role_key: "counter", name: "مسؤول جرد QA D2",
      scope: "project", is_system: true, is_active: true,
    });
    state.tables.count_user_accounts.push(account);
    state.tables.count_members.push(member);
    state.tables.count_sessions.push({
      id: sessionId, project_id: projectId, name: "QA D2 Operation", operation_code: "QA-D2-001",
      status: "active", supervisor_member_id: null, operation_type: "full_inventory",
    });
    state.tables.count_session_teams.push({
      id: teamId, project_id: projectId, session_id: sessionId, team_id: "qa-d2-team",
      status: "active", removed_at: null,
    });
    state.tables.count_assignments = [{
      id: assignmentId, project_id: projectId, session_id: sessionId,
      member_id: memberId, location_id: null, status: "assigned",
    }];
    state.tables.count_session_team_members = [{
      id: "qa-d2-owner-ui-snapshot", project_id: projectId, session_team_id: teamId,
      member_id: memberId, assignment_id: assignmentId, assignment_origin: "team_created",
      status: "assigned", removed_at: null,
    }];
    state.tables.count_recount_tasks = [{
      id: "qa-d2-owner-ui-recount", project_id: projectId, session_id: sessionId,
      assigned_member_id: memberId, status: "in_progress", assigned_at: "2026-12-20T10:00:00.000Z",
      started_at: "2026-12-20T10:05:00.000Z", created_at: "2026-12-20T09:00:00.000Z",
      product_id: "qa-d2-product", reason: "QA release task", first_count_quantity: 10,
      second_count_quantity: 9, variance_percent: 10,
    }];
    state.releaseCalls = [];
    state.auditRows = [];
    const originalRpc = db.rpc.bind(db);
    db.rpc = async (name: string, args: any) => {
      if (name === "count_user_directory") return { data: state.tables.count_user_accounts.map((row: any) => {
        const role = state.tables.count_roles.find((item: any) => item.id === row.default_role_id);
        return { ...row, role_id: row.default_role_id, role_name: role?.name || null, role_key: role?.role_key || null };
      }), error: null };
      if (name === "count_project_member_directory_v2") return { data: state.tables.count_members.filter((row: any) => row.user_id === account.user_id).map((row: any) => ({
        ...row, email: account.email, application_permissions: ["app.counter.access","count.entry.create","count.operation.assignable"],
        role_name: state.tables.count_roles.find((role: any) => role.id === row.role_id)?.name || null,
      })), error: null };
      if (name === "count_release_member_from_project_operations") {
        state.releaseCalls.push({ name, args });
        const target = state.tables.count_members.find((row: any) => row.id === args.p_member_id && row.project_id === args.p_project_id);
        if (!target) return { data: null, error: { message: "MEMBER_NOT_FOUND" } };
        const assignments = state.tables.count_assignments.filter((row: any) =>
          row.project_id === args.p_project_id && row.member_id === target.id && ["assigned","active"].includes(row.status));
        state.tables.count_teams ||= [];
        state.tables.count_session_teams ||= [];
        state.tables.count_session_team_members ||= [];
        const openSessions = state.tables.count_sessions.filter((row: any) =>
          row.project_id === args.p_project_id && ["planned","active","paused","review"].includes(row.status));
        const affectedSessionIds = new Set(assignments.map((row: any) => row.session_id));
        for (const session of openSessions.filter((row: any) => affectedSessionIds.has(row.id))) {
          const existingSnapshot = state.tables.count_session_team_members.some((snapshot: any) =>
            snapshot.project_id === args.p_project_id && snapshot.member_id === target.id
            && ["assigned","active","paused"].includes(snapshot.status)
            && state.tables.count_session_teams.some((link: any) =>
              link.id === snapshot.session_team_id && link.project_id === args.p_project_id
              && link.session_id === session.id && link.status === "active"
            )
          );
          if (!existingSnapshot) {
            let historyTeam = state.tables.count_teams.find((row: any) =>
              row.project_id === args.p_project_id
              && String(row.description || "").startsWith("[countflow:auto-assignment-history]")
            );
            if (!historyTeam) {
              historyTeam = {
                id: "MOCK_AUTO_HISTORY_TEAM_" + args.p_project_id,
                project_id: args.p_project_id,
                code: "MOCK-HISTORY-" + args.p_project_id,
                name: "سجل إسنادات العمليات (آلي)",
                description: "[countflow:auto-assignment-history] — archived history container; not an assignable team.",
                status: "archived",
              };
              state.tables.count_teams.push(historyTeam);
            }
            let historyLink = state.tables.count_session_teams.find((row: any) =>
              row.project_id === args.p_project_id && row.session_id === session.id && row.team_id === historyTeam.id
            );
            if (!historyLink) {
              historyLink = {
                id: "MOCK_AUTO_HISTORY_LINK_" + session.id,
                project_id: args.p_project_id,
                session_id: session.id,
                team_id: historyTeam.id,
                status: "active",
              };
              state.tables.count_session_teams.push(historyLink);
            }
            const assignment = assignments.find((row: any) => row.session_id === session.id);
            state.tables.count_session_team_members.push({
              id: "MOCK_REMOVED_SNAPSHOT_" + assignment?.id,
              project_id: args.p_project_id,
              session_team_id: historyLink.id,
              member_id: target.id,
              assignment_id: assignment?.id || null,
              assignment_origin: "preexisting",
              status: "removed",
              removed_at: new Date().toISOString(),
            });
          }
        }
        for (const assignment of assignments) assignment.status = "paused";
        const snapshots = state.tables.count_session_team_members.filter((snapshot: any) => {
          if (snapshot.project_id !== args.p_project_id || snapshot.member_id !== target.id
            || !["assigned","active","paused"].includes(snapshot.status)) return false;
          return state.tables.count_session_teams.some((link: any) =>
            link.id === snapshot.session_team_id && link.project_id === args.p_project_id
            && link.status === "active" && affectedSessionIds.has(link.session_id)
          );
        });
        for (const snapshot of snapshots) {
          snapshot.status = "removed";
          snapshot.removed_at = new Date().toISOString();
        }
        const sessions = state.tables.count_sessions.filter((row: any) =>
          row.project_id === args.p_project_id && row.supervisor_member_id === target.id && ["planned","active","paused","review"].includes(row.status));
        for (const session of sessions) session.supervisor_member_id = null;
        const recount = state.tables.count_recount_tasks.filter((row: any) =>
          row.project_id === args.p_project_id && row.assigned_member_id === target.id && ["assigned","in_progress","escalated"].includes(row.status));
        for (const task of recount) {
          task.assigned_member_id = null; task.status = "pending"; task.assigned_at = null; task.started_at = null;
          task.second_count_quantity = null; task.completed_at = null; task.reviewed_by = null; task.reviewed_at = null;
        }
        const operationCount = state.tables.count_user_accounts.find((row: any) => row.user_id === target.user_id)?.project_assignments?.find((row: any) => row.project_id === args.p_project_id);
        if(operationCount)operationCount.operation_count=0;
        const details = {
          assignments_released: assignments.length, operation_members_removed: snapshots.length,
          supervisor_links_removed: sessions.length, recount_tasks_released: recount.length,
        };
        state.auditRows.push({
          project_id: args.p_project_id, actor_id: null, action: "member.released_from_operations",
          entity_type: "member", entity_id: target.id, details,
        });
        return { data: {
          project_id: args.p_project_id, member_id: target.id,
          ...details, account_status: "active", account_status_unchanged: true,
          project_membership_status_unchanged: true, count_entries_preserved: true,
          availability_after_release: "available",
        }, error: null };
      }
      return originalRpc(name, args);
    };
  });
  await page.goto((baseUrl || "https://rawaea-app-countflow.pages.dev") + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="members"]').click();
  const row = page.locator('[data-user-row="qa-d2-owner-ui-user"]');
  await expect(row).toBeVisible();
  await row.click();
  await expect(page.locator(".swal2-popup")).toContainText("QA_D2 User");
  const release = page.locator('.swal2-popup [data-manage-action="release-from-operations"]');
  await expect(release).toHaveCount(1);
  await release.click();
  await expect(page.locator(".swal2-popup")).toContainText("تحرير المستخدم من العمليات");
  await expect(page.locator(".swal2-popup")).toContainText("ستبقى حالة الحساب وعضوية المشروع كما هما");
  await page.locator(".swal2-popup .swal2-confirm").click();
  await expect.poll(() => page.evaluate(() => (window as any).__countflowImportMock.releaseCalls.length)).toBe(1);
  await expect(page.locator(".swal2-popup")).toBeHidden();
  await expect(page.locator("#toast")).toContainText("تم تحرير المستخدم من العمليات المفتوحة");
  const proof = await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    return {
      call: state.releaseCalls[0],
      account: state.tables.count_user_accounts.find((row: any) => row.user_id === "qa-d2-owner-ui-user"),
      member: state.tables.count_members.find((row: any) => row.id === "qa-d2-owner-ui-member"),
      assignments: state.tables.count_assignments.filter((row: any) => row.member_id === "qa-d2-owner-ui-member"),
      snapshots: state.tables.count_session_team_members.filter((row: any) => row.member_id === "qa-d2-owner-ui-member"),
      recount: state.tables.count_recount_tasks.find((row: any) => row.id === "qa-d2-owner-ui-recount"),
      audit: state.auditRows,
    };
  });
  expect(proof.call.args).toMatchObject({ p_project_id: "00000000-0000-4000-8000-000000000022", p_member_id: "qa-d2-owner-ui-member" });
  expect(proof.account.status).toBe("active");
  expect(proof.member.status).toBe("active");
  expect(proof.assignments).toEqual([expect.objectContaining({ id: "qa-d2-owner-ui-assignment", status: "paused" })]);
  expect(proof.snapshots).toEqual([expect.objectContaining({ status: "removed" })]);
  expect(proof.recount).toMatchObject({ status: "pending", assigned_member_id: null, assigned_at: null, started_at: null });
  expect(proof.audit).toEqual([expect.objectContaining({
    actor_id: null, action: "member.released_from_operations", entity_id: "qa-d2-owner-ui-member",
    details: { assignments_released: 1, operation_members_removed: 1, supervisor_links_removed: 0, recount_tasks_released: 1 },
  })]);
});


test("Owner creates users with no clients and no projects; the form never presents a setup prerequisite", async ({ page }) => {
  await installMockOwnerImportSession(page);
  await page.addInitScript(() => {
    const state = (window as any).__countflowImportMock;
    const db = (window as any).__countflowMockDb;
    state.tables.count_clients = [];
    state.tables.count_projects = [];
    state.tables.count_user_accounts = [];
    state.provisionCalls = [];
    const originalRpc = db.rpc.bind(db);
    db.rpc = async (name: string, args: any) => {
      if (name === "count_user_directory") return { data: state.tables.count_user_accounts.map((account: any) => {
        const role = state.tables.count_roles.find((item: any) => item.id === account.default_role_id);
        return { ...account, role_key: role?.role_key || null, role_name: role?.name || null,
          application_permissions: state.tables.count_role_permissions.filter((grant: any) => grant.role_id === account.default_role_id).map((grant: any) => grant.permission_code) };
      }), error: null };
      return originalRpc(name, args);
    };
    db.functions.invoke = async (name: string, options: any) => {
      const body = options?.body || {};
      state.provisionCalls.push({ name, body });
      const account = { user_id: "mock-sara-account", email: body.email, display_name: body.display_name,
        default_role_id: body.role_id, status: "active", created_at: "2026-12-04T00:00:00.000Z", project_assignments: [] };
      state.tables.count_user_accounts.push(account);
      return { data: { ok: true, account_only: true, user_id: account.user_id, account_reused: false, role_id: body.role_id, role: body.role, audit_warning: false }, error: null };
    };
    state.tables.count_roles = [{
      id: "qa-global-counter-role", client_id: null, role_key: "qa_counter", name: "مسؤول جرد عام",
      description: "دور قابل لإعادة الاستخدام", scope: "project", is_system: false, is_active: true,
      created_by: "00000000-0000-4000-8000-000000000001",
    }];
    state.tables.count_role_permissions = [
      { role_id: "qa-global-counter-role", permission_code: "app.counter.access" },
      { role_id: "qa-global-counter-role", permission_code: "count.entry.create" },
    ];
  });
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="members"]').click();
  await expect(page.locator("#memberCreateOpen")).toBeVisible();
  await page.locator("#memberCreateOpen").click();
  await expect(page.locator("#memberCreateModal")).toBeVisible();
  await expect(page.locator("#memberCreateProject")).toBeEnabled();
  await expect(page.locator("#memberCreateProject")).toHaveValue("");
  await expect(page.locator("#memberCreatePrerequisite")).toBeHidden();
  await expect(page.locator("#memberCreateFields")).toBeVisible();
  await page.waitForFunction(() => Boolean((window as any).Swal?.fire));
  await page.evaluate(() => {
    const target = window as any;
    const swal = target.Swal;
    target.__g11OriginalSwalFire = swal.fire.bind(swal);
    swal.fire = async () => ({ isConfirmed: true, value: true });
  });
  await page.locator("#memberName").fill("سارة محمد");
  await page.locator("#memberEmail").fill("sara.qa@example.invalid");
  await page.locator("#memberPassword").fill("QA-Only-Password-456!");
  await page.locator("#memberRole").selectOption("qa-global-counter-role");
  await expect(page.locator("#memberCreateSubmit")).toBeEnabled();
  await page.locator("#memberCreateSubmit").click();
  await expect(page.locator("#memberCreateModal")).toBeHidden();
  const result = await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    return { call: state.provisionCalls[0], account: state.tables.count_user_accounts[0], projects: state.tables.count_projects.length, members: state.tables.count_members.length };
  });
  expect(result.call.body.project_id).toBeUndefined();
  expect(result.call.body.email).toBe("sara.qa@example.invalid");
  expect(result.account.display_name).toBe("سارة محمد");
  expect(result.projects).toBe(0);
  expect(result.members).toBe(0);
  await expect(page.locator("#memberTable")).toContainText("سارة محمد");
  await expect(page.locator("#memberTable")).not.toContainText("لا يملك وصولاً تشغيلياً");
  await page.evaluate(() => {
    const target = window as any;
    if (target.__g11OriginalSwalFire) {
      target.Swal.fire = target.__g11OriginalSwalFire;
      delete target.__g11OriginalSwalFire;
    }
  });
  await page.locator('[data-user-manage="mock-sara-account"]').click();
  await expect(page.locator(".swal2-popup .cf-user-manage-apps")).toContainText("الحساب نشط ويمكنه تسجيل الدخول");
  await page.locator(".swal2-popup .swal2-cancel").click();
});

test("monitor-only project member sees the Admin monitoring screen and no session mutation controls", async ({ page }) => {
  await installMockOwnerImportSession(page);
  await page.addInitScript(() => {
    const state = (window as any).__countflowImportMock;
    const db = (window as any).__countflowMockDb;
    const client = state.tables.count_clients[0];
    const project = {
      id: "00000000-0000-4000-8000-000000000031",
      client_id: client.id,
      name: "Monitor Read Only Workspace",
      code: "MON-01",
      status: "active",
      created_at: "2026-12-03T00:00:00.000Z",
      updated_at: "2026-12-03T00:00:00.000Z",
    };
    const session = {
      id: "00000000-0000-4000-8000-000000000041",
      project_id: project.id,
      name: "Read Only Monitoring Session",
      status: "paused",
      operation_type: "full_inventory",
      operation_code: "MON-SESSION",
      branch_location_id: null,
      site_location_id: null,
      planned_start_at: "2026-12-03T10:00:00.000Z",
      planned_end_at: null,
      schedule_timezone: "Africa/Cairo",
      priority: 3,
      counting_mode: "mixed",
      created_at: "2026-12-03T09:00:00.000Z",
      started_at: "2026-12-03T10:00:00.000Z",
      closed_at: null,
      sync_barrier_version: 2,
    };
    state.tables.count_projects.push(project);
    state.tables.count_sessions = [session];
    state.tables.count_reconciliation_runs = [{
      id: "00000000-0000-4000-8000-000000000051",
      project_id: project.id,
      session_id: session.id,
      run_number: 1,
      status: "computed",
      expected_rows: 10,
      counted_rows: 10,
      matched_rows: 8,
      variance_rows: 1,
      uncounted_rows: 0,
      total_expected: 100,
      total_counted: 101,
      created_at: "2026-12-03T11:00:00.000Z",
      computed_at: "2026-12-03T11:05:00.000Z",
      approved_at: null,
      entry_count_snapshot: 10,
    }];
    state.tables.count_recount_tasks = [{
      id: "00000000-0000-4000-8000-000000000061",
      project_id: project.id,
      session_id: session.id,
      product_id: null,
      location_id: null,
      assigned_member_id: null,
      status: "pending",
      reason: "QA variance",
      first_count_quantity: 10,
      second_count_quantity: null,
      variance_percent: 5,
      created_at: "2026-12-03T11:06:00.000Z",
    }, {
      id: "00000000-0000-4000-8000-000000000062",
      project_id: project.id,
      session_id: session.id,
      product_id: null,
      location_id: null,
      assigned_member_id: null,
      status: "completed",
      reason: "QA completed recount",
      first_count_quantity: 10,
      second_count_quantity: 11,
      variance_percent: 10,
      created_at: "2026-12-03T11:07:00.000Z",
    }];
    state.tables.count_alerts = [{
      id: "00000000-0000-4000-8000-000000000071",
      project_id: project.id,
      session_id: session.id,
      alert_type: "qa",
      severity: "critical",
      status: "open",
      title: "QA open alert",
      details: {},
      created_at: "2026-12-03T11:08:00.000Z",
    }];
    state.tables.count_presence = [{
      session_id: session.id,
      member_id: "00000000-0000-4000-8000-000000000081",
      device_id: "QA-DEVICE",
      presence_state: "online",
      last_seen_at: "2026-12-03T11:09:00.000Z",
      pending_queue_count: 3,
      pending_queue_digest: "qa-digest",
      queue_reported_at: "2026-12-03T11:09:00.000Z",
      acknowledged_lifecycle_version: 1,
      queue_resolution: null,
      queue_resolution_reason: null,
      queue_resolved_at: null,
    }];
    state.tables.count_devices = [{
      project_id: project.id,
      member_id: "00000000-0000-4000-8000-000000000081",
      device_id: "QA-DEVICE",
      device_label: "QA device",
      platform: "android",
      app_version: "qa",
      status: "active",
      last_seen_at: "2026-12-03T11:09:00.000Z",
      revoked_at: null,
    }];
    const monitor = {
      id: "00000000-0000-4000-8000-000000000091",
      email: "sara.monitor@example.invalid",
      email_confirmed_at: "2026-12-03T00:00:00.000Z",
      app_metadata: {},
      user_metadata: {},
    };
    state.tables.count_user_accounts.push({
      user_id: monitor.id, email: monitor.email, display_name: "سارة المراقبة",
      default_role_id: "mock-monitor-role", status: "active",
      project_assignments: [{ project_id: project.id, membership_status: "active",
        membership_role_id: "mock-monitor-role", membership_role_key: "monitor",
        application_permissions: ["app.monitor.access"] }],
      application_permissions: ["app.monitor.access"],
    });
    db.auth.getUser = async () => ({ data: { user: monitor }, error: null });
    db.auth.getSession = async () => ({ data: { session: { access_token: "qa-monitor-session", user: monitor } }, error: null });
    const originalRpc = db.rpc.bind(db);
    db.rpc = async (name: string, args: any) => {
      if (name === "count_is_platform_owner") return { data: false, error: null };
      if (name === "count_my_project_admin_memberships") return { data: [{
        project_id: project.id,
        client_id: client.id,
        project_name: project.name,
        project_code: project.code,
        operation_read: false,
        operation_manage: false,
        team_read: false,
        team_manage: false,
        location_read: false,
        location_manage: false,
        control_read: true,
      }], error: null };
      if (name === "count_my_project_workflow_permissions") return { data: [{
        project_id: project.id,
        operation_read: false, operation_manage: false, team_read: false, team_manage: false,
        location_read: false, location_manage: false, control_read: true,
        reconciliation_read: true, reconciliation_approve: false, alerts_manage: false, device_manage: false,
      }], error: null };
      if (name === "count_my_project_app_memberships") return { data: [], error: null };
      if (name === "count_can_manage_team" || name === "count_can_manage_operation") return { data: false, error: null };
      return originalRpc(name, args);
    };
    (window as any).__countflowMonitorSessionId = session.id;
  });
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await expect(page.locator('.side .nav[data-tab="operations"]')).toBeVisible();
  await expect(page.locator('.side .nav[data-tab="operations"]')).toContainText("المراقبة اللحظية");
  for (const tab of ["overview", "clients", "products", "members"]) {
    await expect(page.locator('.side .nav[data-tab="' + tab + '"]')).toBeHidden();
  }
  await expect(page.locator("#supervisorAppLink")).toBeHidden();
  await expect(page.locator("#counterAppLink")).toBeHidden();
  await expect(page.locator("#monitoringAppLink")).toBeHidden();
  await expect(page.locator("#memberCreateOpen")).toBeHidden();
  await page.locator('.side .nav[data-tab="operations"]').click();
  const sessionId = "00000000-0000-4000-8000-000000000041";
  const editButton = page.locator('[data-operation-edit="' + sessionId + '"]');
  await expect(editButton).toBeVisible();
  await editButton.click();
  await expect(page.locator("#tab-operation-edit")).toBeVisible();
  await expect(page.locator("#operationDetailModal")).toHaveCount(0);
  await expect(page.locator("#operationEditTabWorkflow")).toBeEnabled();
  await page.locator("#operationEditTabWorkflow").click();
  await expect(page.locator("#operationEditHub")).toBeHidden();
  await expect(page.locator("#operationEditPageBackWorkflow")).toBeVisible();
  await expect(page.locator("#sessionWorkflowPanel")).toBeVisible({ timeout: 20000 });
  await expect(page.locator("#sessionWorkflowContent")).toContainText("مراقبة دورة الجلسة");
  await expect(page.locator("#sessionWorkflowContent")).toContainText("وضع القراءة فقط");
  for (const selector of [
    "[data-session-action]", "[data-task-assign]", "[data-task-review]",
    "[data-alert-action]", "[data-device-waive]", "#workflowGenerateAssignee",
    "#workflowMinVariance",
  ]) {
    await expect(page.locator("#sessionWorkflowContent " + selector)).toHaveCount(0);
  }
  await expect(page.locator("#refreshSessionWorkflow")).toBeVisible();
  await expect(page.locator("#operationPreviewImport")).toBeHidden();
  await expect(page.locator("#exportOperationXlsx")).toBeHidden();
  await expect(page.locator("#exportOperationCsv")).toBeHidden();
  await expect(page.locator("#exportClientBalance")).toBeHidden();
});
test("assigned supervisor uses merged Operations page with read-only basic data and counter switching", async ({ page }) => {
  await installMockOwnerImportSession(page, true, true);
  await page.route("**/sweetalert2.all.min.js", route => route.fulfill({
    status: 200, contentType: "application/javascript",
    body: "window.Swal={fire:async function(){return {isConfirmed:true};}};",
  }));
  await page.addInitScript(() => {
    const db = (window as any).__countflowMockDb;
    const originalRpc = db.rpc.bind(db);
    const user = { id: "00000000-0000-4000-8000-000000000197", email: "qa.supervisor@example.invalid", email_confirmed_at: "2026-12-01T00:00:00.000Z", app_metadata: {}, user_metadata: {} };
    const state = (window as any).__countflowImportMock;
    state.tables.count_user_accounts.push({
      user_id: user.id, email: user.email, display_name: "مشرف QA",
      default_role_id: "mock-supervisor-role", status: "active",
      project_assignments: [{ project_id: "00000000-0000-4000-8000-000000000131", membership_status: "active",
        membership_role_id: "mock-supervisor-role", membership_role_key: "supervisor",
        application_permissions: ["app.supervisor.access","team.manage","operation.read"] }],
      application_permissions: ["app.supervisor.access","team.manage","operation.read"],
    });
    const assignedSupervisor = state.tables.count_members.find((member: any) => member.id === "00000000-0000-4000-8000-000000000198");
    if (assignedSupervisor) assignedSupervisor.user_id = user.id;
    const assignedSession = state.tables.count_sessions.find((session: any) => session.id === "00000000-0000-4000-8000-000000000141");
    if (assignedSession) assignedSession.supervisor_member_id = assignedSupervisor?.id || null;
    db.auth.getSession = async () => ({ data: { session: { access_token: "mock-supervisor-token", user } }, error: null });
    db.auth.getUser = async () => ({ data: { user }, error: null });
    db.rpc = async (name: string, args: any) => {
      if (name === "count_is_platform_owner") return { data: false, error: null };
      if (name === "count_my_project_admin_memberships") return { data: [{
        member_id: "00000000-0000-4000-8000-000000000198",
        project_id: "00000000-0000-4000-8000-000000000131",
        project_name: "Supervisor Workflow", project_code: "SUP-01", client_id: "00000000-0000-4000-8000-000000000011",
        role_id: "mock-supervisor-role", role_key: "supervisor", role_name: "مشرف",
        display_name: "مشرف QA", operation_read: true, operation_manage: false, team_read: true,
        team_manage: false, location_read: false, location_manage: false, control_read: false,
      }], error: null };
      if (name === "count_my_project_workflow_permissions") return { data: [{
        project_id: "00000000-0000-4000-8000-000000000131",
        operation_read: true, operation_manage: false, team_read: true, team_manage: false,
        location_read: false, location_manage: false, control_read: false,
        reconciliation_read: false, reconciliation_approve: false, alerts_manage: false, device_manage: false,
      }], error: null };
      return originalRpc(name, args);
    };
  });
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="operations"]').click();
  await page.locator('[data-operation-edit="00000000-0000-4000-8000-000000000141"]').click();
  await expect(page.locator("#tab-operation-edit")).toBeVisible();
  await expect(page.locator("#operationEditMode")).toBeVisible();
  await expect(page.locator("#operationEditsessionName")).toBeDisabled();
  await expect(page.locator("#sessionWorkflowPanel")).toBeHidden();
  await expect(page.locator("#operationImportPanel")).toBeHidden();
  await expect(page.locator("#operationExportPanel")).toBeHidden();
  await expect(page.locator("#operationEditSubtabs [data-operation-edit-subtab]")).toHaveCount(6);
  await expect(page.locator("#operationEditTabWorkflow")).toBeDisabled();
  await expect(page.locator("#operationEditTabImport")).toBeDisabled();
  await expect(page.locator("#operationEditTabAdvanced")).toBeDisabled();
  await expect(page.locator("#operationEditTabDanger")).toBeDisabled();
  await expect(page.locator("#operationEditKpiPanel")).toBeHidden();
  await page.locator("#operationEditTabReconciliation").click();
  await expect(page.locator("#operationEditSubtabPanelReconciliation")).toBeVisible();
  await page.locator("#operationEditPageBackReconciliation").click();
  await page.locator("#operationEditTabKpi").click();
  await expect(page.locator("#operationEditKpiPanel")).toBeVisible();
  await page.locator("#operationEditPageBackKpi").click();
  await page.locator("#operationEditMode").click();
  await expect(page.locator("#operationEditMode")).toBeHidden();
  await expect(page.locator("#operationEditSave")).toBeHidden();
  await expect(page.locator("#operationEditsessionName")).toBeDisabled();
  await expect(page.locator("#operationEditAddCounter")).toBeDisabled();
  await expect(page.locator("#operationEditUnifiedCounterSearch")).toBeDisabled();
  await expect(page.locator("#operationEditTeamsSearch")).toBeDisabled();
  await expect(page.locator("#operationEditSwitchSearch")).toBeEnabled();
  await expect(page.locator("#operationEditAccessGuidance")).toContainText("المشرف المسند");
  await expect(page.locator("#operationEditTeamRoster")).toContainText("علي العداد");
  await page.locator('[data-unified-switch="00000000-0000-4000-8000-000000000192"]').click();
  await page.locator("#operationEditSwitchSearch").fill("سارة البديلة");
  await expect(page.locator('[data-unified-switch="00000000-0000-4000-8000-000000000195"]')).toBeVisible({timeout:10000});
  await page.locator('[data-unified-switch="00000000-0000-4000-8000-000000000195"]').click();
  await expect(page.locator("#operationEditTeamRoster")).toContainText("سارة البديلة");
  await page.locator('[data-unified-remove="00000000-0000-4000-8000-000000000194"]').click();
  await expect(page.locator("#operationEditTeamRoster")).not.toContainText("سارة البديلة");
  const calls=await page.evaluate(()=>({
    rotations:(window as any).__supervisorRotationCalls,
    rpc:(window as any).__countflowImportMock.rpcCalls
  }));
  expect(calls.rpc.some((call:any)=>call.name==="count_ensure_membership_and_replace_counter"
    &&call.args?.p_session_id==="00000000-0000-4000-8000-000000000141"
    &&call.args?.p_outgoing_member_id==="00000000-0000-4000-8000-000000000192"
    &&call.args?.p_user_id==="00000000-0000-4000-8000-000000000195")).toBe(true);
  expect(calls.rpc.some((call:any)=>call.name==="count_remove_member_from_session"
    &&call.args?.p_session_id==="00000000-0000-4000-8000-000000000141"
    &&call.args?.p_member_id==="00000000-0000-4000-8000-000000000194")).toBe(true);
  expect(calls.rpc.some((call:any)=>call.name==="count_assign_member_to_session")).toBe(false);
});

test("platform owner bypasses every Admin permission gate and retains all workflow actions", async ({ page }) => {
  await installMockOwnerImportSession(page, true);
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await expect(page.locator("#identity")).toContainText("مالك المنصة");
  for (const tab of ["overview", "clients", "operations", "products", "unknown-items", "roles", "members"]) {
    await expect(page.locator('.side .nav[data-tab="' + tab + '"]')).toBeVisible();
  }
  await page.locator('.side .nav[data-tab="members"]').click();
  await expect(page.locator("#tab-members")).toBeVisible();
  await expect(page.locator("#openRoleManagementModal")).toHaveCount(0);
  await expect(page.locator("#memberCreateOpen")).toBeVisible();
  await expect(page.evaluate(() => (window as any).__ownerWorkflowMatrixCalls)).resolves.toBe(0);
  await page.locator('.side .nav[data-tab="roles"]').click();
  await expect(page.locator("#tab-roles")).toBeVisible();
  await page.locator("#roleCreateOpen").click();
  await expect(page.locator("#roleManagementPanel")).toBeVisible();
  await page.locator("#closeRoleManagementModal").click();
  await page.locator('.side .nav[data-tab="members"]').click();
  await page.locator("#memberCreateOpen").click();
  await expect(page.locator("#memberCreateModal")).toBeVisible();
  await page.locator("#closeMemberCreateModal").click();
  await page.locator('.side .nav[data-tab="operations"]').click();
  const sessionId = "00000000-0000-4000-8000-000000000141";
  const editButton = page.locator('[data-operation-edit="' + sessionId + '"]');
  await expect(editButton).toBeVisible();
  await editButton.click();
  await expect(page.locator("#tab-operation-edit")).toBeVisible();
  await expect(page.locator("#operationDetailModal")).toHaveCount(0);
  await page.locator("#operationEditTabWorkflow").click();
  await expect(page.locator("#operationEditHub")).toBeHidden();
  await expect(page.locator("#operationEditPageBackWorkflow")).toBeVisible();
  await expect(page.locator("#sessionWorkflowPanel")).toBeVisible({ timeout: 20000 });
  await expect(page.locator("#sessionWorkflowContent")).toContainText("إدارة دورة الجلسة");
  await expect(page.locator("#sessionWorkflowContent [data-session-action='resume']")).toBeVisible();
  await expect(page.locator("#sessionWorkflowContent [data-session-action='reconcile']")).toBeVisible();
  await expect(page.locator("#sessionWorkflowContent [data-session-action='approve']")).toBeVisible();
  await expect(page.locator("#sessionWorkflowContent [data-session-action='generate-recounts']")).toBeVisible();
  await expect(page.locator("#sessionWorkflowContent [data-task-assign]").first()).toBeVisible();
  await expect(page.locator("#sessionWorkflowContent [data-task-review]")).toHaveCount(3);
  await expect(page.locator("#sessionWorkflowContent [data-alert-action]")).toHaveCount(2);
  await expect(page.locator("#sessionWorkflowContent [data-device-waive]")).toBeVisible();
});

test("admin operation workspace renders site selection, progress, recent scans, and team KPI surfaces", async ({ page }) => {
  await installMockOwnerSession(page);
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="operations"]').click();
  await expect(page.locator("#tab-operations")).toBeVisible();
  for (const id of [
    "taskClient", "taskBranchLocation", "taskSiteLocation",
    "operationProgressBar", "operationTeamKpiModal", "operationTeamKpiTable",
  ]) await expect(page.locator("#" + id)).toHaveCount(1);
  for (const id of ["operationRecentEntries","operationEntryLedger","operationEntryTable","operationEntriesPrev","operationEntriesNext"])
    await expect(page.locator("#" + id)).toHaveCount(0);
  await expect(page.locator("#taskSiteLocation")).toBeDisabled();
  await expect(page.locator("#operationDetailModal")).toHaveCount(0);
  await expect(page.locator("#operationTeamKpiModal")).toBeHidden();
});

test("Owner team KPI modal closes by button, backdrop, and Escape", async ({ page }) => {
  await installMockOwnerImportSession(page, true);
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="operations"]').click();

  const editButton = page.locator('[data-operation-edit="00000000-0000-4000-8000-000000000141"]');
  await expect(editButton).toBeVisible();
  await editButton.click();
  await expect(page.locator("#tab-operation-edit")).toBeVisible();
  await expect(page.locator("#operationEditHub")).toBeVisible();
  await expect(page.locator("#operationTeamKpiOpen")).toBeHidden();
  await page.locator("#operationEditTabKpi").click();
  await expect(page.locator("#operationEditSubtabPanelKpi")).toBeVisible();
  await expect(page.locator("#operationEditPageBackKpi")).toBeVisible();
  await expect(page.locator("#operationTeamKpiOpen")).toBeVisible();

  await page.locator("#operationTeamKpiOpen").click();
  await expect(page.locator("#operationTeamKpiModal")).toBeVisible();
  await page.locator("#closeOperationTeamKpiModal").click();
  await expect(page.locator("#operationTeamKpiModal")).toBeHidden();

  await page.locator("#operationTeamKpiOpen").click();
  await expect(page.locator("#operationTeamKpiModal")).toBeVisible();
  await page.locator("#operationTeamKpiModal").click({ position: { x: 2, y: 2 } });
  await expect(page.locator("#operationTeamKpiModal")).toBeHidden();

  await page.locator("#operationTeamKpiOpen").click();
  await expect(page.locator("#operationTeamKpiModal")).toBeVisible();
  await page.keyboard.press("Escape");
  await expect(page.locator("#operationTeamKpiModal")).toBeHidden();
});



test("QA_F2_ single operation, one team and one counter exercise the compact Operations flow", async ({ page }) => {
  await installMockOwnerImportSession(page, true, false, false, false, false, true);
  await page.route("**/sweetalert2.all.min.js", route => route.fulfill({
    status: 200, contentType: "application/javascript",
    body: "(()=>{let popup=null,options=null,resolvePending=null;window.Swal={fire:async function(opts){if(opts?.title==='تعيين موقع العداد'){const value=(String(opts.html||'').match(/<option value=\"([^\"]+)\"/)||[])[1]||'';return {isConfirmed:!!value,value};}if(!opts||!opts.didOpen)return {isConfirmed:true,value:true};options=opts;popup=document.createElement('div');popup.className='swal2-popup';popup.innerHTML=opts.html||'';document.body.appendChild(popup);opts.didOpen();return await new Promise(resolve=>{resolvePending=resolve;});},getPopup(){return popup;},close(){const current=options;popup?.remove();popup=null;current?.didClose?.();const resolve=resolvePending;resolvePending=null;resolve?.({isConfirmed:false});}};})();",
  }));
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="operations"]').click();

  const headers = await page.locator("#operationsTable thead th").allTextContents();
  expect(headers).toEqual(["العملية", "العميل", "الحالة", "التقدم", "الفرق", "تاريخ البداية", "الإجراءات"]);
  await expect(page.locator("#operationResultCount")).toHaveText("١ مهمة");
  const row = page.locator("#operationsTable tbody tr.cf-operation-row").filter({ hasText: "QA_F2_Operation" });
  await expect(row).toBeVisible();
  await expect(row.locator("td").nth(0)).toContainText("QA_F2_Operation");
  await expect(row.locator("td").nth(3)).toContainText("50.0%");
  await expect(row.locator("td").nth(4)).toHaveText("١");
  await row.locator("[data-operation-edit]").click();
  await expect(page.locator("#operationDetailModal")).toHaveCount(0);
  await expect(page.locator("#tab-operation-edit")).toBeVisible();
  await expect(page.locator("#operationEditsessionName")).toHaveValue("QA_F2_Operation");
  await expect(page.locator("#operationEditClientName")).toContainText("QA Carrefour");
  await expect(page.locator("#operationEdittaskBranchLocation")).toHaveValue("QA_F2_BRANCH_ID");
  await expect(page.locator("#operationEditTeamRoster")).toContainText("QA_F2_Counter");
  await expect(page.locator("#operationEditTeamRoster")).toContainText("فريق QA_F2_Team");
  await expect(page.locator("#operationEditUnifiedCounterCount")).toHaveText("١");
  await page.locator("#operationEditSupervisorOpenCandidates").click();
  await page.locator("#operationEditSupervisorSearch").fill("qa_f2_supervisor");
  await expect(page.locator('[data-operation-supervisor-candidate="QA_F2_USER_SUPERVISOR"]')).toBeVisible({timeout:10000});
  await page.locator("#operationEditSupervisorPickerClose").click();
  await page.locator("#operationEditTabImport").click();
  await expect(page.locator("#operationEditSubtabPanelImport")).toBeVisible();
  await expect(page.locator("#operationEditPageBackImport")).toBeVisible();
  await expect(page.locator("#operationImportPanel")).toBeVisible();
  await expect(page.locator("#operationEditCountersSearch")).toHaveCount(0);
  await page.locator("#operationEditPageBackImport").click();
  await expect(page.locator("#operationEditHub")).toBeVisible();
  await expect(page.locator("#operationEdittaskClient")).toHaveCount(0);
  await expect(page.locator("#operationEditsessionName")).toBeEnabled();
  await expect(page.locator("#operationEditsessionInstructions")).toBeEnabled();
  await expect(page.locator("#operationEditMode")).toBeHidden();
  await expect(page.locator("#operationEditSave")).toBeVisible();
  await expect(page.locator("#operationEdittaskBranchLocation")).toBeDisabled();
  await expect(page.locator("#operationEditsessionStart")).toBeDisabled();
  await expect(page.locator("#operationEditTabAdvanced")).toBeDisabled();
  await expect(page.locator("#operationEditAddCounter")).toBeEnabled();
  await page.locator("#operationEditAddCounter").click();
  await page.locator("#operationEditUnifiedCounterSearch").fill("QA_F2_Auditor");
  await expect(page.locator("#operationEditUnifiedCounterResults")).toContainText("لا توجد نتائج مطابقة");
  await page.locator("#operationEditUnifiedCounterSearch").fill("QA_F2_Counter_STOPPED");
  await expect(page.locator("#operationEditUnifiedCounterResults")).toContainText("لا توجد نتائج مطابقة");
  await page.locator("#operationEditUnifiedCounterSearch").fill("QA_F2_Counter_Recount_Busy");
  await expect(page.locator("#operationEditUnifiedCounterResults")).toContainText("لا توجد نتائج مطابقة");
  await page.locator("#operationEditUnifiedCounterSearch").fill("QA_F2_Counter_B");
  await page.locator('[data-unified-add="QA_F2_USER_B"]').click();
  await expect(page.locator("#operationEditTeamRoster")).toContainText("QA_F2_Counter_B");
  await expect(page.locator("#operationEditTeamRoster")).toContainText("QA_F2 Assigned Store");
  const firstAssignedLocation=await page.evaluate(()=>((window as any).__countflowImportMock.tables.count_assignments.find((row:any)=>row.member_id==="QA_F2_COUNTER_B")||{}).location_id);
  expect(firstAssignedLocation).toBe("QA_F2_STORE_ID");
  expect(await page.locator('[data-unified-assign-location="QA_F2_COUNTER_B"]').count()).toBe(1);
  await page.locator('[data-unified-switch="QA_F2_COUNTER_B"]').click();
  await page.locator("#operationEditSwitchSearch").fill("QA_F2_Counter_C");
  await page.locator('[data-unified-switch="QA_F2_USER_C"]').click();
  await expect(page.locator("#operationEditTeamRoster")).toContainText("QA_F2_Counter_C");
  await expect(page.locator("#operationEditTeamRoster")).not.toContainText("QA_F2_Counter_B");
  await page.locator('[data-unified-remove="QA_F2_COUNTER_C"]').click();
  await expect.poll(()=>page.evaluate(()=>((window as any).__countflowImportMock.tables.count_assignments.filter((row:any)=>row.member_id==="QA_F2_COUNTER_C").map((row:any)=>row.status)))).toEqual(["paused"]);
  const removalSnapshot = await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    const assignment = state.tables.count_assignments.find((row: any) =>
      row.member_id === "QA_F2_COUNTER_C" && row.status === "paused"
    );
    return state.tables.count_session_team_members.find((row: any) =>
      row.assignment_id === assignment?.id && row.status === "removed" && row.removed_at
    ) || null;
  });
  expect(removalSnapshot).toBeTruthy();
  expect(removalSnapshot.status).toBe("removed");
  expect(removalSnapshot.removed_at).toBeTruthy();
  await expect.poll(()=>page.evaluate(()=>((window as any).__countflowImportMock.tables.count_members.find((row:any)=>row.id==="QA_F2_COUNTER_C")||{}).status)).toBe("active");
  await expect(page.locator("#operationEditTeamRoster")).not.toContainText("QA_F2_Counter_C");
  await page.locator("#operationEditAddCounter").click();
  await page.locator("#operationEditUnifiedCounterSearch").fill("QA_F2_Counter_LAST");
  await expect(page.locator('[data-unified-add="QA_F2_USER_LAST"]')).toBeVisible();
  await page.locator('[data-unified-add="QA_F2_USER_LAST"]').click();
  await expect(page.locator("#operationEditTeamRoster")).toContainText("QA_F2_Counter_LAST");
  await page.locator("#operationEditAddCounter").click();
  await page.locator("#operationEditUnifiedCounterSearch").fill("QA_F2_Counter_LAST");
  await expect(page.locator("#operationEditUnifiedCounterResults")).toContainText("لا توجد نتائج مطابقة");
  await page.locator("#operationEditsessionName").fill("QA_F2_Operation_Updated");
  await page.locator("#operationEditsessionInstructions").fill("QA_G8_INSTRUCTIONS");
  await page.locator("#operationEditSave").click();
  await expect(page.locator("#operationsTable")).toContainText("QA_F2_Operation_Updated");
  await expect(page.locator("#tab-operations")).toBeVisible();

  // Users tab: the project membership remains visible and assignable after Operations-created assignments.
  await page.locator('.side .nav[data-tab="members"]').click();
  await expect(page.locator('[data-user-row="QA_F2_USER_RECOUNT_BUSY"]')).toContainText("مشغول");
  await expect(page.locator('[data-user-row="QA_F2_USER_SUPERVISOR"]')).toBeVisible();
  await page.locator('[data-user-row="QA_F2_USER_SUPERVISOR"] td').first().click();
  const supervisorPicker=page.locator('.swal2-popup [data-member-operation-select="QA_F2_SUPERVISOR"]');
  await expect(supervisorPicker).toBeVisible();
  await supervisorPicker.selectOption("00000000-0000-4000-8000-000000000141");
  await page.locator('.swal2-popup [data-manage-action="assign-operation"][data-member-id="QA_F2_SUPERVISOR"]').click();
  await expect.poll(()=>page.evaluate(()=>((window as any).__countflowImportMock.tables.count_sessions.find((row:any)=>row.id==="00000000-0000-4000-8000-000000000141")||{}).supervisor_member_id)).toBe("QA_F2_SUPERVISOR");
  await expect.poll(()=>page.evaluate(()=>((window as any).__countflowImportMock.tables.count_members.find((row:any)=>row.id==="QA_F2_SUPERVISOR")||{}).status)).toBe("active");
  await page.locator('[data-user-row="QA_F2_USER_SUPERVISOR"] td').first().click();
  await expect(page.locator('.swal2-popup [data-manage-action="remove-operation-assignment"][data-member-id="QA_F2_SUPERVISOR"]')).toBeVisible();
  await page.locator('.swal2-popup [data-manage-action="remove-operation-assignment"][data-member-id="QA_F2_SUPERVISOR"]').click();
  await expect.poll(()=>page.evaluate(()=>((window as any).__countflowImportMock.tables.count_sessions.find((row:any)=>row.id==="00000000-0000-4000-8000-000000000141")||{}).supervisor_member_id)).toBeNull();

  await page.locator('[data-user-row="QA_F2_USER_EXTRA_001"] td').first().click();
  const counterPicker=page.locator('.swal2-popup [data-member-operation-select="QA_F2_COUNTER_EXTRA_001"]');
  await expect(counterPicker).toBeVisible();
  await counterPicker.selectOption("00000000-0000-4000-8000-000000000141");
  await page.locator('.swal2-popup [data-manage-action="assign-operation"][data-member-id="QA_F2_COUNTER_EXTRA_001"]').click();
  await expect.poll(()=>page.evaluate(()=>((window as any).__countflowImportMock.tables.count_members.find((row:any)=>row.id==="QA_F2_COUNTER_EXTRA_001")||{}).status)).toBe("active");
  await page.locator('[data-user-row="QA_F2_USER_EXTRA_001"] td').first().click();
  await expect(page.locator('.swal2-popup [data-manage-action="remove-operation-assignment"][data-member-id="QA_F2_COUNTER_EXTRA_001"]').first()).toBeVisible();
  await page.locator('.swal2-popup [data-manage-action="remove-operation-assignment"][data-member-id="QA_F2_COUNTER_EXTRA_001"]').first().click();

  // Remove the Counter assigned in Operation Edit from the Users tab; history is paused, not deleted.
  await page.locator('[data-user-row="QA_F2_USER_LAST"] td').first().click();
  await expect(page.locator('.swal2-popup [data-manage-action="remove-operation-assignment"][data-member-id="QA_F2_COUNTER_LAST"]')).toBeVisible();
  await page.locator('.swal2-popup [data-manage-action="remove-operation-assignment"][data-member-id="QA_F2_COUNTER_LAST"]').click();

  const userAssignmentHistory=await page.evaluate(()=>({
    supervisor:(window as any).__countflowImportMock.tables.count_sessions.find((row:any)=>row.id==="00000000-0000-4000-8000-000000000141")?.supervisor_member_id||null,
    counter:(window as any).__countflowImportMock.tables.count_assignments.filter((row:any)=>row.member_id==="QA_F2_COUNTER_EXTRA_001").map((row:any)=>row.status),
    last:(window as any).__countflowImportMock.tables.count_assignments.filter((row:any)=>row.member_id==="QA_F2_COUNTER_LAST").map((row:any)=>row.status),
  }));
  expect(userAssignmentHistory.supervisor).toBeNull();
  expect(userAssignmentHistory.counter).toEqual(["paused","paused"]);
  expect(userAssignmentHistory.last).toEqual(["paused"]);

  await page.locator('.side .nav[data-tab="operations"]').click();
  await expect(page.locator("#tab-operations")).toBeVisible();
  await page.locator("#newOperationButton").click();
  await expect(page.locator("#operationCreateModal")).toBeVisible();
  await expect(page.locator("#operationCreateAdvanced")).toHaveJSProperty("open", false);
  for (const id of ["taskClient", "sessionName", "taskBranchLocation", "sessionStart", "sessionTeams"]) {
    await expect(page.locator("#" + id)).toBeVisible();
  }
  await expect(page.locator("#sessionTeams")).toBeEnabled();
  await expect(page.locator("#sessionTeams option")).toContainText("QA_F2_Team");
  for (const id of ["taskSiteLocation", "sessionOperationType", "sessionOperationCode", "sessionPriority", "sessionMode", "sessionCaptureImages", "sessionAllowUnknown", "sessionInstructions"]) {
    await expect(page.locator("#" + id)).toBeHidden();
  }
  await page.locator("#closeOperationCreateModal").click();

  const fixture = await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    return {
      projects: state.tables.count_projects.filter((row: any) => row.name === "QA_F2_Workspace").length,
      operations: state.tables.count_sessions.filter((row: any) => row.id === "00000000-0000-4000-8000-000000000141" && row.name === "QA_F2_Operation_Updated").length,
      teams: state.tables.count_teams.filter((row: any) => row.name === "QA_F2_Team").length,
      counters: state.tables.count_members.filter((row: any) => row.display_name === "QA_F2_Counter").length,
      assignments: state.tables.count_assignments.filter((row: any) => row.id === "QA_F2_ASSIGNMENT").length,
    };
  });
  expect(fixture).toEqual({ projects: 1, operations: 1, teams: 1, counters: 1, assignments: 1 });
});

test("Admin operation creator shows only the five essentials until advanced options are expanded", async ({ page }) => {
  await installMockOwnerImportSession(page);
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="operations"]').click();
  await page.locator("#newOperationButton").click();
  await expect(page.locator("#operationCreateModal")).toBeVisible();
  await expect(page.locator("#operationCreateAdvanced")).toHaveJSProperty("open", false);
  for (const id of ["taskClient", "sessionName", "taskBranchLocation", "sessionStart", "sessionTeams"]) {
    await expect(page.locator("#" + id)).toBeVisible();
  }
  for (const id of ["taskSiteLocation", "sessionOperationType", "sessionOperationCode", "sessionPriority", "sessionMode", "sessionCaptureImages", "sessionAllowUnknown", "sessionInstructions"]) {
    await expect(page.locator("#" + id)).toBeHidden();
  }
  await page.locator("#operationCreateAdvanced summary").click();
  await expect(page.locator("#operationCreateAdvanced")).toHaveJSProperty("open", true);
  await expect(page.locator("#taskSiteLocation")).toBeVisible();
  await expect(page.locator("#sessionOperationType")).toBeVisible();
});

test("real Import button streams 50,000 CSV rows through 100 bounded RPC calls and safely replays the same file", async ({ page }) => {
  test.setTimeout(240000);
  await installMockOwnerImportSession(page);
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="products"]').click();
  await expect(page.locator("#catalogImportOpen")).toBeVisible();
  await expect(page.locator("#catalogClientScope")).toHaveValue("00000000-0000-4000-8000-000000000011");
  await page.locator("#catalogImportOpen").click();
  await expect(page.locator("#clientCatalogImportTools")).toHaveJSProperty("open", true);

  const lines = ["sku,barcode,name,base_unit,unit_class"];
  lines.push("QA-EXISTING-0001,4006381333931,Existing Global Product,قطعة,count");
  for (let i = 2; i <= 50000; i++) {
    lines.push("QA-IMPORT-" + String(i).padStart(6, "0") + "," + ean13(i) +
      ",QA Imported Product " + String(i).padStart(6, "0") + ",قطعة,count");
  }
  const csv = lines.join("\n");
  await page.locator("#clientCatalogImportFile").setInputFiles({
    name: "carrefour-50000.csv",
    mimeType: "text/csv",
    buffer: Buffer.from(csv, "utf8"),
  });
  await page.locator("#clientCatalogImportPreview").click();
  await expect(page.locator("#clientCatalogImportCommit")).toBeEnabled({ timeout: 30000 });
  await expect(page.locator("#clientCatalogImportPreviewText")).toContainText("50,000");

  await page.locator("#clientCatalogImportCommit").click();
  await expect(page.locator("#clientCatalogImportProgress")).toContainText("اكتمل الاستيراد", { timeout: 180000 });
  await expect(page.locator("#clientCatalogImportSummary")).toContainText("49,999", { timeout: 30000 });

  const firstRun = await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    const calls = state.rpcCalls.filter((x: any) => x.name === "count_upsert_items_chunk");
    return {
      calls: calls.length,
      rows: calls.reduce((sum: number, call: any) => sum + call.rowCount, 0),
      maxChunk: Math.max(0, ...calls.map((call: any) => call.rowCount)),
      minChunk: Math.min(...calls.map((call: any) => call.rowCount)),
      clients: [...new Set(calls.map((call: any) => call.clientId))],
      catalog: state.tables.count_catalog_products.length,
      mappings: state.tables.count_client_products.length,
      inserted: state.catalogInserted,
      matched: state.catalogMatched,
      linked: state.clientInserted,
      rejected: state.rejected,
    };
  });
  expect(firstRun.calls).toBe(100);
  expect(firstRun.rows).toBe(50000);
  expect(firstRun.maxChunk).toBe(500);
  expect(firstRun.minChunk).toBe(500);
  expect(firstRun.clients).toEqual(["00000000-0000-4000-8000-000000000011"]);
  expect(firstRun.catalog).toBe(50000);
  expect(firstRun.mappings).toBe(50000);
  expect(firstRun.inserted).toBe(49999);
  expect(firstRun.matched).toBe(1);
  expect(firstRun.linked).toBe(50000);
  expect(firstRun.rejected).toBe(0);

  // Replaying the same source file must reuse all existing catalogue identities and mappings.
  await page.locator("#clientCatalogImportCommit").click();
  await expect(page.locator("#clientCatalogImportProgress")).toContainText("اكتمل الاستيراد", { timeout: 180000 });
  const secondRun = await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    const calls = state.rpcCalls.filter((x: any) => x.name === "count_upsert_items_chunk");
    const replay = calls.slice(100);
    return {
      calls: replay.length,
      rows: replay.reduce((sum: number, call: any) => sum + call.rowCount, 0),
      catalog: state.tables.count_catalog_products.length,
      mappings: state.tables.count_client_products.length,
      inserted: state.catalogInserted - 49999,
      matched: state.catalogMatched - 1,
      linked: state.clientInserted - 50000,
      updated: state.clientUpdated,
    };
  });
  expect(secondRun.calls).toBe(100);
  expect(secondRun.rows).toBe(50000);
  expect(secondRun.catalog).toBe(50000);
  expect(secondRun.mappings).toBe(50000);
  expect(secondRun.inserted).toBe(0);
  expect(secondRun.matched).toBe(50000);
  expect(secondRun.linked).toBe(0);
  expect(secondRun.updated).toBe(50000);
});


test("client workspace exposes branches inside Clients and task creator requires a registered branch", async ({ page }) => {
  await installMockOwnerSession(page);
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="clients"]').click();
  await expect(page.locator("#tab-clients")).toBeVisible();
  await expect(page.locator('.nav-sub[data-subtab="locations"]')).toHaveCount(0);
  await expect(page.locator("#tab-locations")).toBeHidden();
  await page.locator('.side .nav[data-tab="operations"]').click();
  await expect(page.locator("#taskBranchLocation")).toHaveAttribute("required", "");
  await expect(page.locator("#taskBranchLocation")).toHaveJSProperty("tagName", "SELECT");
  await expect(page.locator("#manageTaskClientLocations")).toHaveCount(1);
  await expect(page.locator("#taskSiteLocation")).toBeDisabled();
});

test("G19A Owner Clients separates geographic branch creation and G18 internal tree/import", async ({ page }) => {
  await installMockOwnerImportSession(page);
  const clientId = "00000000-0000-4000-8000-000000000011";
  const projectId = "00000000-0000-4000-8000-000000000021";
  await page.addInitScript(({ clientId, projectId }) => {
    const state = (window as any).__countflowImportMock;
    state.tables.count_projects = [{
      id: projectId, client_id: clientId, name: "QA Carrefour Workspace",
      code: "CF-CLIENT-QA-CARREFOUR", status: "active",
      created_at: "2026-12-01T00:00:00.000Z", updated_at: "2026-12-01T00:00:00.000Z",
    }];
    state.tables.count_locations = [];
    state.tables.count_client_audit_log = [];
  }, { clientId, projectId });

  const refreshWarnings: string[] = [];
  const pageErrors: string[] = [];
  page.on("pageerror", error => pageErrors.push(error.message));
  page.on("console", message => {
    if (message.type() === "warning" && message.text().includes("location saved but refresh failed")) refreshWarnings.push(message.text());
    if (message.type() === "error") pageErrors.push(message.text());
  });

  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="clients"]').click();
  await expect(page.locator("#clientList")).toContainText("QA Carrefour");
  await page.locator('[data-client-edit="' + clientId + '"]').click();
  await expect(page.locator("#cfClientLocationSummary")).toContainText("الفروع: ٠");
  await expect(page.locator("#cfClientLocationSummary")).toContainText("المتاجر: ٠");
  await page.locator("#cfClientLocations").click();
  await expect(page.locator(".cf-client-location-manager")).toBeVisible();
  await expect(page.locator("#cfClientLocationCount")).toHaveText("٠ موقع داخلي");

  await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    const db = (window as any).__countflowMockDb;
    state.delayNextLocationRead = 900;
    const originalFrom = db.from.bind(db);
    db.from = (table: string) => {
      const query = originalFrom(table);
      if (table === "count_locations") {
        const originalThen = query.then.bind(query);
        query.then = (resolve: any, reject: any) => originalThen((result: any) => {
          const delay = Number(state.delayNextLocationRead || 0);
          if (delay > 0) {
            state.delayNextLocationRead = 0;
            return new Promise(done => setTimeout(() => done(resolve ? resolve(result) : result), delay));
          }
          return resolve ? resolve(result) : result;
        }, reject);
      }
      return query;
    };
  });

  await page.locator("#cfClientBranchName").fill("فرع QA السيوف");
  await page.locator("#cfClientBranchForm button[type='submit']").click();
  await page.waitForFunction(() => (window as any).__countflowImportMock.tables.count_locations.length === 1);
  await page.locator("#cfClientLocationsClose").click();
  await expect(page.locator(".cf-client-location-manager")).toHaveCount(0);
  // Reopen immediately while the first modal's delayed refresh is still in flight.
  await page.locator('[data-client-locations="' + clientId + '"]').click();
  await expect(page.locator(".cf-client-location-manager")).toBeVisible();
  await expect(page.locator("#cfClientLocationRows")).toContainText("فرع QA السيوف");
  await expect(page.locator("#cfClientLocationCount")).toHaveText("٠ موقع داخلي");
  await page.waitForTimeout(1100);
  expect(refreshWarnings).toHaveLength(0);
  expect(pageErrors).toHaveLength(0);

  await page.locator("#cfClientLocationType").selectOption("store");
  await expect(page.locator("#cfClientLocationParent option")).toContainText(["فرع QA السيوف"]);
  await page.locator("#cfClientLocationParent").selectOption("mock-row-0");
  await page.locator("#cfClientLocationName").fill("متجر QA داخل الفرع");
  await page.locator("#cfClientLocationForm button[type='submit']").click();
  await expect(page.locator("#cfClientLocationRows")).toContainText("متجر QA داخل الفرع");
  await expect(page.locator("#cfClientLocationRows")).toContainText("فرع QA السيوف");
  await expect(page.locator("#cfClientLocationCount")).toHaveText("١ موقع داخلي");

  await page.locator("#cfClientLocationType").selectOption("warehouse");
  await expect(page.locator("#cfClientLocationParent option")).toContainText(["فرع QA السيوف"]);
  await page.locator("#cfClientLocationParent").selectOption("mock-row-0");
  await page.locator("#cfClientLocationName").fill("مستودع QA داخل الفرع");
  await page.locator("#cfClientLocationForm button[type='submit']").click();
  await expect(page.locator("#cfClientLocationRows")).toContainText("مستودع QA داخل الفرع");
  await expect(page.locator("#cfClientLocationCount")).toHaveText("٢ موقع داخلي");

  const storeCode = await page.evaluate(() => (window as any).__countflowImportMock.tables.count_locations.find((row:any)=>row.name==="متجر QA داخل الفرع")?.code);
  await page.locator("#cfClientLocationImportFile").setInputFiles({
    name: "QA_G18_locations.csv", mimeType: "text/csv",
    buffer: Buffer.from("Code,Name,Type,Parent Code\nQA_G18_BIN_01,خانة QA 01,bin,QA_G18_SHELF_01\nQA_G18_SHELF_01,رف QA 01,shelf,"+storeCode),
  });
  await page.locator("#cfClientLocationImportPreview").click();
  await expect(page.locator("#cfClientLocationImportStatus")).toContainText("جاهزة: 2");
  await expect(page.locator("#cfClientLocationImportCommit")).toBeEnabled();
  await page.locator("#cfClientLocationImportCommit").click();
  await expect(page.locator("#cfClientLocationImportStatus")).toContainText("لا توجد أخطاء");
  await expect(page.locator("#cfClientLocationRows")).toContainText("خانة QA 01");
  await expect(page.locator("#cfClientLocationCount")).toHaveText("٤ موقع داخلي");

  const xlsxBase64 = await page.evaluate(() => {
    const worksheet = (window as any).XLSX.utils.aoa_to_sheet([
      ["Code","Name","Type","Parent Code"],
      ["QA_G18_SHELF_01","رف QA 01 — تحديث Excel","shelf",(window as any).__countflowImportMock.tables.count_locations.find((row:any)=>row.name==="متجر QA داخل الفرع")?.code],
    ]);
    const workbook = (window as any).XLSX.utils.book_new();
    (window as any).XLSX.utils.book_append_sheet(workbook,worksheet,"Locations");
    return (window as any).XLSX.write(workbook,{bookType:"xlsx",type:"base64"});
  });
  await page.locator("#cfClientLocationImportFile").setInputFiles({
    name: "QA_G18_locations.xlsx",
    mimeType: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
    buffer: Buffer.from(xlsxBase64,"base64"),
  });
  await page.locator("#cfClientLocationImportPreview").click();
  await expect(page.locator("#cfClientLocationImportStatus")).toContainText("جاهزة: 1");
  await page.locator("#cfClientLocationImportCommit").click();
  await expect(page.locator("#cfClientLocationImportStatus")).toContainText("لا توجد أخطاء");
  await expect(page.locator("#cfClientLocationRows")).toContainText("رف QA 01 — تحديث Excel");
  await expect(page.locator("#cfClientLocationCount")).toHaveText("٤ موقع داخلي");

  await page.locator('[data-client-location-edit="mock-row-1"]').click();
  await page.locator("#cfClientLocationName").fill("متجر QA داخل الفرع بعد التعديل");
  await page.locator("#cfClientLocationForm button[type='submit']").click();
  await expect(page.locator("#cfClientLocationRows")).toContainText("فرع QA السيوف");
  await expect(page.locator("#cfClientLocationRows")).toContainText("متجر QA داخل الفرع بعد التعديل");await expect(page.locator("#cfClientLocationRows")).toContainText("متجر QA داخل الفرع");

  const persisted = await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    return {
      locations: state.tables.count_locations.map((row: any) => ({
        id: row.id, type: row.location_type, name: row.name, parent_id: row.parent_id,
      })),
      audit: state.tables.count_client_audit_log.map((row: any) => row.action),
    };
  });
  expect(persisted.locations).toEqual([
    { id: "mock-row-0", type: "branch", name: "فرع QA السيوف", parent_id: null },
    { id: "mock-row-1", type: "store", name: "متجر QA داخل الفرع بعد التعديل", parent_id: "mock-row-0" },
    { id: "mock-row-2", type: "warehouse", name: "مستودع QA داخل الفرع", parent_id: "mock-row-0" },
    { id: "mock-row-3", type: "shelf", name: "رف QA 01 — تحديث Excel", parent_id: "mock-row-1" },
    { id: "mock-row-4", type: "bin", name: "خانة QA 01", parent_id: "mock-row-3" },
  ]);
  expect(persisted.audit).toEqual(["location.created", "location.created", "location.created", "location.created", "location.created", "location.renamed", "location.renamed"]);

  await page.locator("#cfClientLocationsClose").click();
  await page.locator('[data-client-edit="' + clientId + '"]').click();
  await expect(page.locator("#cfClientLocationSummary")).toContainText("الفروع: ١");
  await expect(page.locator("#cfClientLocationSummary")).toContainText("المتاجر: ١");
  await expect(page.locator("#cfClientLocationSummary")).toContainText("المستودعات: ١");
  await expect(page.locator("#cfClientLocationSummary")).toContainText("فرع QA السيوف");
  await expect(page.locator("#cfClientLocationSummary")).toContainText("متجر QA داخل الفرع بعد التعديل");
  await expect(page.locator("#cfClientLocationSummary")).toContainText("مستودع QA داخل الفرع");
  expect(pageErrors).toHaveLength(0);
});

test("Admin Operations ledger shows completed and cancelled sessions and filters without dropping history", async ({ page }) => {
  await installMockOwnerImportSession(page);
  const clientId = "00000000-0000-4000-8000-000000000011";
  const projectId = "00000000-0000-4000-8000-000000000021";
  await page.addInitScript(({ clientId, projectId }) => {
    const state = (window as any).__countflowImportMock;
    state.tables.count_projects = [{
      id: projectId, client_id: clientId, name: "Retail Client Workspace",
      code: "CF-CLIENT-QA-CARREFOUR", status: "active",
      created_at: "2026-12-01T00:00:00.000Z", updated_at: "2026-12-01T00:00:00.000Z",
    }];
    state.tables.count_sessions = [
      {
        id: "00000000-0000-4000-8000-000000000081", project_id: projectId,
        name: "Closed December Inventory", status: "completed", operation_type: "full_inventory",
        operation_code: "DEC-CLOSED", branch_location_id: null, site_location_id: null,
        planned_start_at: "2026-12-01T08:00:00.000Z", planned_end_at: "2026-12-01T18:00:00.000Z",
        schedule_timezone: "Africa/Cairo", priority: 3, counting_mode: "mixed",
        created_at: "2026-12-01T07:00:00.000Z", started_at: "2026-12-01T08:00:00.000Z",
        closed_at: "2026-12-01T17:30:00.000Z",
      },
      {
        id: "00000000-0000-4000-8000-000000000082", project_id: projectId,
        name: "Cancelled January Inventory", status: "cancelled", operation_type: "cycle_count",
        operation_code: "JAN-CANCELLED", branch_location_id: null, site_location_id: null,
        planned_start_at: "2026-12-10T08:00:00.000Z", planned_end_at: "2026-12-10T18:00:00.000Z",
        schedule_timezone: "Africa/Cairo", priority: 3, counting_mode: "mixed",
        created_at: "2026-12-10T07:00:00.000Z", started_at: null, closed_at: null,
      },
    ];
  }, { clientId, projectId });

  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="operations"]').click();
  await expect(page.locator("#operationsTable")).toContainText("Closed December Inventory");
  await expect(page.locator("#operationsTable")).toContainText("Cancelled January Inventory");
  await expect(page.locator("#operationsTable")).toContainText("مكتمل");
  await expect(page.locator("#operationsTable")).toContainText("ملغى");
  await expect(page.locator("#operationResultCount")).toHaveText("٢ مهمة");

  await page.locator("#operationStatus").selectOption("completed");
  await expect(page.locator("#operationsTable")).toContainText("Closed December Inventory");
  await expect(page.locator("#operationsTable")).not.toContainText("Cancelled January Inventory");
  await expect(page.locator("#operationResultCount")).toHaveText("١ مهمة");

  await page.locator("#operationStatus").selectOption("cancelled");
  await expect(page.locator("#operationsTable")).toContainText("Cancelled January Inventory");
  await expect(page.locator("#operationsTable")).not.toContainText("Closed December Inventory");
  await expect(page.locator("#operationResultCount")).toHaveText("١ مهمة");

  await page.locator(".cf-operation-filter-advanced > summary").click();
  await expect(page.locator(".cf-operation-filter-advanced")).toHaveJSProperty("open", true);
  await page.locator("#resetOperationFilters").click();
  await expect(page.locator("#operationsTable")).toContainText("Closed December Inventory");
  await expect(page.locator("#operationsTable")).toContainText("Cancelled January Inventory");
  await expect(page.locator("#operationResultCount")).toHaveText("٢ مهمة");
});


test("G13 Users modal assigns Supervisor and Counter through atomic RPCs and removes with audit lifecycle", async ({ page }) => {
  test.setTimeout(120000);
  await installMockOwnerImportSession(page, true, true);
  await page.addInitScript(() => {
    const state = (window as any).__countflowImportMock;
    const db = (window as any).__countflowMockDb;
    const session = state.tables.count_sessions.find((row: any) => row.id === "00000000-0000-4000-8000-000000000141");
    if (!session) throw new Error("G11_TEST_SESSION_MISSING");
    const branchId="QA_G13_OPERATION_BRANCH";
    const storeId="QA_G13_BRANCH_ALT";
    session.supervisor_member_id = null;
    session.branch_location_id=branchId;
    session.site_location_id=null;
    state.tables.count_locations ||= [];
    state.tables.count_locations.push(
      {id:branchId,project_id:session.project_id,parent_id:null,location_type:"branch",code:"QA_G13_BRANCH",name:"ماركت QA",sort_order:1},
      {id:storeId,project_id:session.project_id,parent_id:branchId,location_type:"store",code:"QA_G13_STORE",name:"متجر QA G13",sort_order:1}
    );
    state.tables.count_assignments = [];
    state.tables.count_session_teams = [];
    state.tables.count_session_team_members = [];
    state.tables.count_team_members = [];
    const makeAccount = (userId: string, displayName: string, email: string, roleId: string) => {
      if (!state.tables.count_user_accounts.some((row: any) => row.user_id === userId)) state.tables.count_user_accounts.push({
        user_id: userId, email, display_name: displayName, default_role_id: roleId,
        status: "active", project_assignments: [],
      });
    };
    makeAccount("00000000-0000-4000-8000-000000000193", "علي العداد", "ali.counter@example.invalid", "mock-counter-role");
    makeAccount("00000000-0000-4000-8000-000000000197", "مشرف QA", "supervisor@example.invalid", "mock-supervisor-role");
    makeAccount("00000000-0000-4000-8000-000000000195", "سارة البديلة", "sara.counter@example.invalid", "mock-counter-role");
    makeAccount("00000000-0000-4000-8000-000000000201", "مشرف بديل QA", "qa_g12_supervisor@example.invalid", "mock-supervisor-role");
    makeAccount("00000000-0000-4000-8000-000000000202", "عداد ثالث QA", "qa_g12_counter@example.invalid", "mock-counter-role");
    makeAccount("00000000-0000-4000-8000-000000000203", "عداد عضويته موقوفة", "qa_g12_paused_member@example.invalid", "mock-counter-role");
    makeAccount("00000000-0000-4000-8000-000000000204", "عداد بديل جديد QA", "qa_g14_counter@example.invalid", "mock-counter-role");
    makeAccount("00000000-0000-4000-8000-000000000205", "عداد له سجل موقع متداخل QA", "qa_g14_overlap@example.invalid", "mock-counter-role");
    state.tables.count_members.push({
      id: "QA_G14_OVERLAP_COUNTER", user_id: "00000000-0000-4000-8000-000000000205",
      project_id: session.project_id, display_name: "عداد له سجل موقع متداخل QA", username: "qa_g14_overlap",
      role: "counter", role_id: "mock-counter-role", status: "active",
    });
    state.tables.count_assignments.push({
      id: "QA_G14_OVERLAP_PAUSED_ASSIGNMENT", project_id: session.project_id, session_id: session.id,
      member_id: "QA_G14_OVERLAP_COUNTER", location_id: "QA_G14_OLD_OVERLAPPING_SCOPE",
      status: "paused", assigned_at: new Date().toISOString(),
    });
    state.tables.count_members.push({
      id: "QA_G12_PAUSED_MEMBER", user_id: "00000000-0000-4000-8000-000000000203",
      project_id: session.project_id, display_name: "عداد عضويته موقوفة", username: "qa_g12_paused_member",
      role: "counter", role_id: "mock-counter-role", status: "paused",
    });
    const originalRpc = db.rpc.bind(db);
    const ensureMember = (userId: string) => {
      const account = state.tables.count_user_accounts.find((row: any) => row.user_id === userId);
      if (!account || account.status !== "active") throw new Error("TARGET_ACCOUNT_NOT_ACTIVE");
      const existing = state.tables.count_members.find((row: any) => row.user_id === userId && row.project_id === session.project_id);
      if (existing) { existing.status = "active"; return existing; }
      const role = state.tables.count_roles.find((row: any) => row.id === account.default_role_id);
      const memberId = userId === "00000000-0000-4000-8000-000000000201" ? "QA_G11_SUPERVISOR_B"
        : userId === "00000000-0000-4000-8000-000000000202" ? "QA_G11_COUNTER_C"
        : "QA_G12_MEMBER_" + userId;
      const member = { id: memberId, user_id: userId, project_id: session.project_id,
        display_name: account.display_name, username: account.email?.split("@")[0] || userId,
        role: role?.role_key, role_id: account.default_role_id, status: "active" };
      state.tables.count_members.push(member);
      account.project_assignments = [...(account.project_assignments || []), {
        project_id: session.project_id, project_name: "Supervisor Workflow", project_code: "SUP-01",
        membership_status: "active", membership_role_id: account.default_role_id,
        membership_role_key: role?.role_key, membership_role_name: role?.name,
        application_permissions: state.tables.count_role_permissions.filter((row: any) => row.role_id === account.default_role_id).map((row: any) => row.permission_code),
        operation_count: 1 }];
      return member;
    };
    db.rpc = async (name: string, args: any) => {
      if (name === "count_assignment_location_options") {
        const target=state.tables.count_sessions.find((row:any)=>row.id===args.p_session_id);
        if(!target)return {data:null,error:{message:"SESSION_NOT_FOUND"}};
        if(target.project_id!==session.project_id)return {data:null,error:{message:"PROJECT_SCOPE_DENIED"}};
        return {data:[{location_id:storeId,code:"QA_G13_STORE",name:"متجر QA G13",location_type:"store",depth:1}],error:null};
      }
      if (name === "count_assign_member_to_location") {
        const target=state.tables.count_sessions.find((row:any)=>row.id===args.p_session_id);
        if(!target)return {data:null,error:{message:"SESSION_NOT_FOUND"}};
        if(args.p_location_id!==storeId)return {data:null,error:{message:"LOCATION_OUTSIDE_OPERATION_SCOPE"}};
        const hadMember=state.tables.count_members.some((row:any)=>row.user_id===args.p_user_id&&row.project_id===target.project_id);
        const member=ensureMember(args.p_user_id);
        let assignment=state.tables.count_assignments.find((row:any)=>
          row.session_id===target.id&&row.member_id===member.id&&["assigned","active","paused"].includes(row.status)
        );
        const previousLocationId=assignment?.location_id??null;
        if(assignment){assignment.location_id=args.p_location_id;assignment.status="assigned";assignment.assigned_at=new Date().toISOString();}
        else{
          assignment={id:"QA_G19C2A_ADMIN_ASSIGNMENT_"+member.id,project_id:target.project_id,
            session_id:target.id,member_id:member.id,location_id:args.p_location_id,
            status:"assigned",assigned_at:new Date().toISOString()};
          state.tables.count_assignments.push(assignment);
        }
        state.rpcCalls.push({name,args,member_id:member.id});
        return {data:{session_id:target.id,project_id:target.project_id,member_id:member.id,
          assignment_id:assignment.id,previous_location_id:previousLocationId,
          location_id:assignment.location_id,location_assignment_saved:true,
          membership_created:!hadMember,status:assignment.status},error:null};
      }
      if (name === "count_user_directory") {
        const openStatuses = ["planned", "active", "paused", "review"];
        return { data: state.tables.count_user_accounts.map((account: any) => {
          const role = state.tables.count_roles.find((row: any) => row.id === account.default_role_id);
          const members = state.tables.count_members.filter((row: any) => row.user_id === account.user_id);
          const memberIds = members.map((row: any) => row.id);
          const permissions = [...state.tables.count_role_permissions.filter((row: any) => row.role_id === account.default_role_id).map((row: any) => row.permission_code)];
          const busyCounter = state.tables.count_assignments.some((row: any) => memberIds.includes(row.member_id) && ["assigned", "active"].includes(row.status) && openStatuses.includes(state.tables.count_sessions.find((x: any) => x.id === row.session_id)?.status));
          const busySupervisor = state.tables.count_sessions.some((row: any) => memberIds.includes(row.supervisor_member_id) && openStatuses.includes(row.status));
          if (account.status === "active" && !busyCounter && !busySupervisor && (permissions.includes("app.counter.access") || permissions.includes("app.supervisor.access"))) permissions.push("count.operation.assignable");
          const projectAssignments = members.map((member: any) => {
            const memberRole = state.tables.count_roles.find((row: any) => row.id === member.role_id);
            return { project_id: member.project_id, project_name: "Supervisor Workflow", project_code: "SUP-01", membership_status: member.status, membership_role_id: member.role_id, membership_role_key: memberRole?.role_key, membership_role_name: memberRole?.name, application_permissions: state.tables.count_role_permissions.filter((row: any) => row.role_id === member.role_id).map((row: any) => row.permission_code), operation_count: 1 };
          });
          return { ...account, role_id: account.default_role_id, role_key: role?.role_key, role_name: role?.name, application_permissions: permissions, project_assignments: projectAssignments };
        }), error: null };
      }
      if (name === "count_ensure_membership_and_set_supervisor") {
        const target = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
        if (!target) return { data: null, error: { message: "SESSION_NOT_FOUND" } };
        const member = ensureMember(args.p_user_id);
        const previous = target.supervisor_member_id || null; target.supervisor_member_id = member.id;
        state.rpcCalls.push({ name, args, member_id: member.id });
        return { data: { session_id: target.id, member_id: member.id, supervisor_member_id: member.id, previous_supervisor_member_id: previous }, error: null };
      }
      if (name === "count_ensure_membership_and_assign_member") {
        const target = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
        if (!target) return { data: null, error: { message: "SESSION_NOT_FOUND" } };
        const member = ensureMember(args.p_user_id);
        // Match the live RPC: reactivate the existing NULL-location row instead of
        // creating a second assignment for the same operation scope.
        let assignment = state.tables.count_assignments.find((row: any) =>
          row.session_id === target.id && row.member_id === member.id && row.location_id == null);
        if (assignment && assignment.status === "paused") {
          assignment.status = "assigned";
          assignment.assigned_at = new Date().toISOString();
        } else if (!assignment) {
          assignment = { id: "QA_G12_ASSIGNMENT_" + member.id, project_id: target.project_id, session_id: target.id, member_id: member.id, location_id: null, status: "assigned", assigned_at: new Date().toISOString() };
          state.tables.count_assignments.push(assignment);
        } else if (!["assigned","active"].includes(assignment.status)) {
          return { data: null, error: { message: "SESSION_MEMBER_ASSIGNMENT_ALREADY_COMPLETED" } };
        }
        if (args.p_user_id === "00000000-0000-4000-8000-000000000193") {
          let secondLocation = state.tables.count_assignments.find((row: any) =>
            row.session_id === target.id && row.member_id === member.id && row.location_id === "QA_G13_BRANCH_ALT");
          if (secondLocation && secondLocation.status === "paused") {
            secondLocation.status = "assigned";
            secondLocation.assigned_at = new Date().toISOString();
          } else if (!secondLocation) {
            state.tables.count_assignments.push({ id: "QA_G13_ASSIGNMENT_SECOND_LOCATION", project_id: target.project_id, session_id: target.id, member_id: member.id, location_id: "QA_G13_BRANCH_ALT", status: "assigned", assigned_at: new Date().toISOString() });
          } else if (!["assigned","active"].includes(secondLocation.status)) {
            return { data: null, error: { message: "SESSION_MEMBER_ASSIGNMENT_ALREADY_COMPLETED" } };
          }
        }
        state.rpcCalls.push({ name, args, member_id: member.id });
        return { data: { member_id: member.id, assignment_id: assignment.id }, error: null };
      }
      if (name === "count_ensure_membership_and_replace_counter") {
        const target = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
        if (!target) return { data: null, error: { message: "SESSION_NOT_FOUND" } };
        const member = ensureMember(args.p_user_id);
        const incomingAssignments: any[] = [];
        const locationIds = [...new Set(state.tables.count_assignments
          .filter((row: any) => row.session_id === target.id && row.member_id === args.p_outgoing_member_id && ["assigned", "active"].includes(row.status))
          .map((row: any) => row.location_id || null))];
        if (!locationIds.length) return { data: null, error: { message: "ACTIVE_ASSIGNMENT_NOT_FOUND" } };
        for (const locationId of locationIds) {
          const outgoing = state.tables.count_assignments.find((row: any) => row.session_id === target.id && row.member_id === args.p_outgoing_member_id && (row.location_id || null) === (locationId || null) && ["assigned", "active"].includes(row.status));
          if (!outgoing) return { data: null, error: { message: "ASSIGNMENT_NOT_FOUND" } };
          outgoing.status = "paused";
          let replacement = state.tables.count_assignments.find((row: any) => row.session_id === target.id && row.member_id === member.id && (row.location_id || null) === (locationId || null));
          if (replacement && ["assigned", "active", "done"].includes(replacement.status)) return { data: null, error: { message: "REPLACEMENT_ALREADY_ASSIGNED_IN_THIS_SCOPE" } };
          if (replacement) {
            replacement.status = "assigned";
            replacement.assigned_at = new Date().toISOString();
          } else {
            replacement = { id: "QA_G12_REPLACEMENT_" + member.id + "_" + incomingAssignments.length, project_id: target.project_id, session_id: target.id, member_id: member.id, location_id: locationId || null, status: "assigned", assigned_at: new Date().toISOString() };
            state.tables.count_assignments.push(replacement);
          }
          incomingAssignments.push(replacement);
        }
        state.rpcCalls.push({ name, args, member_id: member.id, replacement_count: incomingAssignments.length });
        return { data: { ok: true, member_id: member.id, replacement_count: incomingAssignments.length, replacements: incomingAssignments }, error: null };
      }
      if (name === "count_remove_member_from_session") {
        const matching = state.tables.count_assignments.filter((row: any) => row.session_id === args.p_session_id && row.member_id === args.p_member_id && ["assigned", "active"].includes(row.status));
        if (!matching.length) return { data: null, error: { message: "SESSION_MEMBER_ASSIGNMENT_NOT_FOUND" } };
        for (const row of matching) row.status = "paused";
        for (const snapshot of state.tables.count_session_team_members.filter((row: any) => row.project_id === session.project_id && row.member_id === args.p_member_id && ["assigned", "active", "paused"].includes(row.status))) { snapshot.status = "removed"; snapshot.removed_at = new Date().toISOString(); }
        state.rpcCalls.push({ name, args, removed_assignment_count: matching.length });
        return { data: { removed: true, removed_assignment_count: matching.length }, error: null };
      }
      if (name === "count_remove_session_supervisor") {
        const target = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
        if (!target) return { data: null, error: { message: "SESSION_NOT_FOUND" } };
        const previous = target.supervisor_member_id || null; target.supervisor_member_id = null;
        state.rpcCalls.push({ name, args, previous_supervisor_member_id: previous });
        return { data: { removed: Boolean(previous), previous_supervisor_member_id: previous }, error: null };
      }
      if (name === "count_set_session_supervisor") {
        const target = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
        if (!target) return { data: null, error: { message: "SESSION_NOT_FOUND" } };
        const previous = target.supervisor_member_id || null;
        target.supervisor_member_id = args.p_supervisor_member_id || null;
        state.rpcCalls.push({ name, args });
        return { data: { session_id: target.id, previous_supervisor_member_id: previous,
          supervisor_member_id: target.supervisor_member_id, updated: true }, error: null };
      }
      if (name === "count_assign_member_to_session") {
        const session = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
        if (!session) return { data: null, error: { message: "SESSION_NOT_FOUND" } };
        const member = args.p_member_id;
        const existing = state.tables.count_assignments.find((row: any) => row.session_id === session.id && row.member_id === member);
        if (existing && ["paused","done"].includes(existing.status)) existing.status = "assigned";
        else if (!existing) state.tables.count_assignments.push({
          id: "QA_G11_ASSIGNMENT_" + member,
          project_id: session.project_id,
          session_id: session.id,
          member_id: member,
          location_id: args.p_location_id || null,
          status: "assigned",
          assigned_at: new Date().toISOString(),
        });
        state.rpcCalls.push({ name, args });
        return { data: { assignment_id: existing?.id || "QA_G11_ASSIGNMENT_" + member, status: "assigned" }, error: null };
      }
      if (name === "count_rotate_session_member") {
        const session = state.tables.count_sessions.find((row: any) => row.id === args.p_session_id);
        if (!session) return { data: null, error: { message: "SESSION_NOT_FOUND" } };
        const matching = state.tables.count_assignments.filter((row: any) =>
          row.session_id === session.id && row.member_id === args.p_member_id &&
          (args.p_location_id === undefined || (row.location_id || null) === (args.p_location_id || null)) &&
          ["assigned","active"].includes(row.status));
        if (args.p_action === "replace") {
          for (const row of matching) row.status = "paused";
          const incomingId = "QA_G11_ASSIGNMENT_" + args.p_replacement_member_id;
          if (!state.tables.count_assignments.some((row: any) => row.id === incomingId)) state.tables.count_assignments.push({
            id: incomingId, project_id: session.project_id, session_id: session.id,
            member_id: args.p_replacement_member_id, location_id: args.p_location_id || null,
            status: "assigned", assigned_at: new Date().toISOString(),
          });
        } else if (args.p_action === "remove" || args.p_action === "pause") {
          for (const row of matching) row.status = "paused";
          for (const snapshot of state.tables.count_session_team_members.filter((row: any) =>
            row.project_id === session.project_id && row.member_id === args.p_member_id &&
            ["assigned","active","paused"].includes(row.status))) {
            snapshot.status = args.p_action === "remove" ? "removed" : "paused";
            if (args.p_action === "remove") snapshot.removed_at = new Date().toISOString();
          }
        }
        state.rpcCalls.push({ name, args });
        return { data: { action: args.p_action, count_history_preserved: true }, error: null };
      }
      return originalRpc(name, args);
    };
  });

  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.evaluate(() => {
    const swal=(window as any).Swal;
    if(!swal?.fire)return;
    const original=swal.fire.bind(swal);
    swal.fire=async (options:any)=>{
      if(options?.title==="تعيين موقع العداد"){
        return {isConfirmed:true,isDismissed:false,value:"QA_G13_BRANCH_ALT"};
      }
      return original(options);
    };
  });
  const operationEditRpcCallsStart = await page.evaluate(() => (window as any).__countflowImportMock.rpcCalls.length);
  await page.locator('.side .nav[data-tab="operations"]').click();
  await page.locator('[data-operation-edit="00000000-0000-4000-8000-000000000141"]').click();
  await expect(page.locator("#tab-operation-edit")).toBeVisible();
  await expect(page.locator("#operationEditSupervisorOpenCandidates")).toBeEnabled();

  await page.locator("#operationEditSupervisorOpenCandidates").click();
  await page.locator("#operationEditSupervisorSearch").fill("مشرف QA");
  await expect(page.locator('[data-operation-supervisor-candidate="00000000-0000-4000-8000-000000000197"]')).toBeVisible({ timeout: 10000 });
  await page.locator('[data-operation-supervisor-candidate="00000000-0000-4000-8000-000000000197"]').click();
  await expect(page.locator("#operationEditSupervisorSelected")).toContainText("مشرف QA");

  await page.locator("#operationEditSupervisorOpenCandidates").click();
  await page.locator("#operationEditSupervisorSearch").fill("مشرف بديل QA");
  await expect(page.locator('[data-operation-supervisor-candidate="00000000-0000-4000-8000-000000000201"]')).toBeVisible({ timeout: 10000 });
  await page.locator('[data-operation-supervisor-candidate="00000000-0000-4000-8000-000000000201"]').click();
  await expect(page.locator("#operationEditSupervisorSelected")).toContainText("مشرف بديل QA");

  await page.locator("#operationEditAddCounter").click();
  await page.locator("#operationEditUnifiedCounterSearch").fill("علي العداد");
  await expect(page.locator('[data-unified-add="00000000-0000-4000-8000-000000000193"]')).toBeVisible({ timeout: 10000 });
  await page.locator('[data-unified-add="00000000-0000-4000-8000-000000000193"]').click();
  await expect(page.locator("#operationEditTeamRoster")).toContainText("علي العداد");

  await page.locator("#operationEditAddCounter").click();
  await page.locator("#operationEditUnifiedCounterSearch").fill("عداد عضويته موقوفة");
  await expect(page.locator('[data-unified-add="00000000-0000-4000-8000-000000000203"]')).toBeVisible({ timeout: 10000 });
  await page.locator('[data-unified-add="00000000-0000-4000-8000-000000000203"]').click();
  await expect(page.locator("#operationEditTeamRoster")).toContainText("عداد عضويته موقوفة");
  const reactivatedMembership = await page.evaluate(() => (window as any).__countflowImportMock.tables.count_members.find((row: any) => row.id === "QA_G12_PAUSED_MEMBER")?.status);
  expect(reactivatedMembership).toBe("active");
  await page.locator('[data-unified-remove="QA_G12_PAUSED_MEMBER"]').click();
  await expect(page.locator(".swal2-popup .swal2-confirm")).toBeVisible();
  await page.locator(".swal2-popup .swal2-confirm").click();
  const retainedMembershipAfterRemoval = await page.evaluate(() => ({
    status: (window as any).__countflowImportMock.tables.count_members.find((row: any) => row.id === "QA_G12_PAUSED_MEMBER")?.status,
    assignments: (window as any).__countflowImportMock.tables.count_assignments.filter((row: any) => row.member_id === "QA_G12_PAUSED_MEMBER").map((row: any) => row.status),
  }));
  expect(retainedMembershipAfterRemoval.status).toBe("active");
  expect(retainedMembershipAfterRemoval.assignments).toEqual(["paused"]);

  await page.locator("#operationEditAddCounter").click();
  await page.locator("#operationEditUnifiedCounterSearch").fill("سارة البديلة");
  await expect(page.locator('[data-unified-add="00000000-0000-4000-8000-000000000195"]')).toBeVisible({ timeout: 10000 });
  await page.locator('[data-unified-add="00000000-0000-4000-8000-000000000195"]').click();
  await expect(page.locator("#operationEditTeamRoster")).toContainText("سارة البديلة");

  await page.locator('[data-unified-switch="00000000-0000-4000-8000-000000000192"]').click();
  await page.locator("#operationEditSwitchSearch").fill("عداد ثالث QA");
  await expect(page.locator('[data-unified-switch="00000000-0000-4000-8000-000000000202"]')).toBeVisible({ timeout: 10000 });
  await page.locator('[data-unified-switch="00000000-0000-4000-8000-000000000202"]').click();
  await expect(page.locator(".swal2-popup .swal2-confirm")).toBeVisible();
  await page.locator(".swal2-popup .swal2-confirm").click();
  await expect(page.locator("#operationEditTeamRoster")).toContainText("عداد ثالث QA");
  await expect(page.locator("#operationEditTeamRoster")).not.toContainText("علي العداد");

  await page.locator("#operationEditClearSupervisor").click();
  await expect(page.locator(".swal2-popup .swal2-confirm")).toBeVisible();
  await page.locator(".swal2-popup .swal2-confirm").click();
  await expect(page.locator("#operationEditSupervisorSelected")).not.toContainText("مشرف بديل QA");

  for (const memberId of ["00000000-0000-4000-8000-000000000194", "QA_G11_COUNTER_C"]) {
    await page.locator('[data-unified-remove="' + memberId + '"]').click();
    await expect(page.locator(".swal2-popup .swal2-confirm")).toBeVisible();
    await page.locator(".swal2-popup .swal2-confirm").click();
    await expect(page.locator('[data-unified-remove="' + memberId + '"]')).toHaveCount(0);
  }
  await expect(page.locator("#operationEditTeamRoster")).toContainText("لا يوجد مسؤولو جرد مسندون");
  const editAvailability = await page.evaluate(async () => {
    const state = (window as any).__countflowImportMock;
    const db = (window as any).__countflowMockDb;
    const result = await db.rpc("count_project_member_directory_v2", { p_project_ids: ["00000000-0000-4000-8000-000000000131"] });
    return {
      supervisorId: state.tables.count_sessions.find((row: any) => row.id === "00000000-0000-4000-8000-000000000141")?.supervisor_member_id || null,
      assignments: state.tables.count_assignments.filter((row: any) => row.session_id === "00000000-0000-4000-8000-000000000141" && ["assigned","active"].includes(row.status)).length,
      available: (result.data || []).filter((row: any) => (row.application_permissions || []).includes("count.operation.assignable")).map((row: any) => row.id),
    };
  });
  expect(editAvailability.supervisorId).toBeNull();
  expect(editAvailability.assignments).toBe(0);
  expect(editAvailability.available).toContain("00000000-0000-4000-8000-000000000198");
  expect(editAvailability.available).toContain("00000000-0000-4000-8000-000000000192");
  expect(editAvailability.available).toContain("00000000-0000-4000-8000-000000000194");
  const userRpcCallsStart = await page.evaluate(() => (window as any).__countflowImportMock.rpcCalls.length);
  const operationName = await page.evaluate(() => (window as any).__countflowImportMock.tables.count_sessions.find((row: any) => row.id === "00000000-0000-4000-8000-000000000141")?.name || "QA operation");

  await page.locator('.side .nav[data-tab="members"]').click();
  const userIds = {
    supervisor: "00000000-0000-4000-8000-000000000197",
    counterA: "00000000-0000-4000-8000-000000000193",
    counterB: "00000000-0000-4000-8000-000000000195",
    counterC: "00000000-0000-4000-8000-000000000204",
  };
  const resolveMemberId = async (userId: string) => page.evaluate((id: string) => {
    const state = (window as any).__countflowImportMock;
    const session = state.tables.count_sessions.find((row: any) => row.id === "00000000-0000-4000-8000-000000000141");
    return state.tables.count_members.find((row: any) => row.user_id === id && row.project_id === session?.project_id)?.id || null;
  }, userId);
  const assignFromUsers = async (userId: string) => {
    const memberId = await resolveMemberId(userId);
    expect(memberId, "The account must retain its project membership after operation removal").toBeTruthy();
    await page.locator('[data-user-manage="' + userId + '"]').click();
    const modal = page.locator(".swal2-popup .cf-user-manage-content");
    await expect(modal).toBeVisible();
    await expect(modal).toContainText("إجمالي عمليات المشروع: 1");
    await expect(modal).toContainText("إسناد لعملية");
    await expect(modal).toContainText("غير مسند لأي عملية");
    const picker = page.locator('[data-member-operation-select="' + memberId + '"]');
    await expect(picker).toBeVisible();
    await picker.selectOption("00000000-0000-4000-8000-000000000141");
    await page.locator('[data-manage-action="assign-operation"][data-member-id="' + memberId + '"]').click();
    await expect(page.locator(".swal2-popup")).toBeHidden();
    return memberId as string;
  };
  const verifyAssignedSummary = async (userId: string) => {
    await page.locator('[data-user-manage="' + userId + '"]').click();
    const modal = page.locator(".swal2-popup .cf-user-manage-content");
    await expect(modal).toBeVisible();
    await expect(modal).toContainText("العمليات المسندة حالياً");
    await expect(modal).toContainText("مسند إلى: " + operationName);
    await page.locator(".swal2-popup .swal2-cancel").click();
    await expect(page.locator(".swal2-popup")).toBeHidden();
  };
  const removeFromUsers = async (userId: string) => {
    const memberId = await resolveMemberId(userId);
    expect(memberId).toBeTruthy();
    await page.locator('[data-user-manage="' + userId + '"]').click();
    await expect(page.locator(".swal2-popup .cf-user-manage-content")).toBeVisible();
    await page.locator('[data-manage-action="remove-operation-assignment"][data-member-id="' + memberId + '"]').click();
    await expect(page.locator(".swal2-popup .swal2-confirm")).toBeVisible();
    await page.locator(".swal2-popup .swal2-confirm").click();
    await expect(page.locator(".swal2-popup")).toBeHidden();
  };
  const replaceFromUsers = async (outgoingUserId: string, incomingUserId: string) => {
    const outgoingMemberId = await resolveMemberId(outgoingUserId);
    expect(outgoingMemberId).toBeTruthy();
    await page.locator('[data-user-manage="' + outgoingUserId + '"]').click();
    await expect(page.locator(".swal2-popup .cf-user-manage-content")).toBeVisible();
    const editButton = page.locator('[data-manage-action="replace-operation-counter"][data-member-id="' + outgoingMemberId + '"][data-session-id="00000000-0000-4000-8000-000000000141"]');
    await expect(editButton).toBeVisible();
    await editButton.click();
    const search = page.locator("#cfUserCounterReplacementSearch");
    await expect(search).toBeVisible();
    await search.fill("عداد له سجل موقع متداخل QA");
    await expect(page.locator('[data-user-counter-replacement="00000000-0000-4000-8000-000000000205"]')).toHaveCount(0);
    await expect(page.locator(".swal2-popup .cf-assignment-empty")).toContainText("لا توجد نتائج مطابقة أو لا يوجد عداد متاح.");
    await search.fill("عداد بديل جديد QA");
    const candidate = page.locator('[data-user-counter-replacement="' + incomingUserId + '"]');
    await expect(candidate).toBeVisible();
    await candidate.click();
    await expect(page.locator("#cfUserCounterReplacementSelected")).toContainText("عداد بديل جديد QA");
    await page.locator(".swal2-popup .swal2-confirm").click();
    await expect(page.locator(".swal2-popup")).toBeHidden();
    return { outgoingMemberId, incomingMemberId: await resolveMemberId(incomingUserId) };
  };

  const supervisorMemberId = await assignFromUsers(userIds.supervisor);
  await verifyAssignedSummary(userIds.supervisor);
  const counterAMemberId = await assignFromUsers(userIds.counterA);
  await verifyAssignedSummary(userIds.counterA);
  const counterBMemberId = await assignFromUsers(userIds.counterB);
  await verifyAssignedSummary(userIds.counterB);
  const userReplacement = await replaceFromUsers(userIds.counterA,userIds.counterC);
  expect(userReplacement.outgoingMemberId).toBe(counterAMemberId);
  expect(userReplacement.incomingMemberId).toBeTruthy();
  await verifyAssignedSummary(userIds.counterC);
  const replacementProof = await page.evaluate(({outgoingMemberId,incomingMemberId}: {outgoingMemberId:string,incomingMemberId:string}) => {
    const state = (window as any).__countflowImportMock;
    const sessionId = "00000000-0000-4000-8000-000000000141";
    return {
      outgoingStatuses: state.tables.count_assignments.filter((row: any) => row.session_id===sessionId&&row.member_id===outgoingMemberId).map((row: any) => row.status).sort(),
      incomingLocations: state.tables.count_assignments.filter((row: any) => row.session_id===sessionId&&row.member_id===incomingMemberId&&["assigned","active"].includes(row.status)).map((row: any) => row.location_id).sort(),
      replaceCalls: state.rpcCalls.filter((call: any) => call.name==="count_ensure_membership_and_replace_counter"&&call.args.p_outgoing_member_id===outgoingMemberId&&call.args.p_user_id==="00000000-0000-4000-8000-000000000204"),
    };
  },{outgoingMemberId:userReplacement.outgoingMemberId,incomingMemberId:userReplacement.incomingMemberId});
  expect(replacementProof.outgoingStatuses).toEqual(["paused","paused"]);
  expect(replacementProof.incomingLocations).toEqual(["QA_G13_BRANCH_ALT",null].sort());
  expect(replacementProof.replaceCalls).toHaveLength(1);
  expect(replacementProof.replaceCalls[0].replacement_count).toBe(2);
  const busyState = await page.evaluate(() => {
    const state = (window as any).__countflowImportMock;
    const session = state.tables.count_sessions.find((row: any) => row.id === "00000000-0000-4000-8000-000000000141");
    return {
      supervisor: session?.supervisor_member_id,
      assignments: state.tables.count_assignments.filter((row: any) => row.session_id === session?.id && ["assigned","active"].includes(row.status)).length,
    };
  });
  expect(busyState.supervisor).toBe(supervisorMemberId);
  expect(busyState.assignments).toBe(3);

  await removeFromUsers(userIds.supervisor);
  await removeFromUsers(userIds.counterC);
  await removeFromUsers(userIds.counterB);
  const finalState = await page.evaluate(async () => {
    const state = (window as any).__countflowImportMock;
    const db = (window as any).__countflowMockDb;
    const result = await db.rpc("count_project_member_directory_v2", { p_project_ids: ["00000000-0000-4000-8000-000000000131"] });
    return {
      supervisorId: state.tables.count_sessions.find((row: any) => row.id === "00000000-0000-4000-8000-000000000141")?.supervisor_member_id || null,
      activeAssignments: state.tables.count_assignments.filter((row: any) => row.session_id === "00000000-0000-4000-8000-000000000141" && ["assigned","active"].includes(row.status)).length,
      availableIds: (result.data || []).filter((row: any) => (row.application_permissions || []).includes("count.operation.assignable")).map((row: any) => row.id),
    };
  });
  expect(finalState.supervisorId).toBeNull();
  expect(finalState.activeAssignments).toBe(0);
  expect(finalState.availableIds).toContain(supervisorMemberId);
  expect(finalState.availableIds).toContain(counterAMemberId);
  expect(finalState.availableIds).toContain(counterBMemberId);
  const usersRpcNames = await page.evaluate((start: number) =>
    (window as any).__countflowImportMock.rpcCalls.slice(start).map((call: any) => call.name), userRpcCallsStart);
  expect(usersRpcNames.filter((name: string) => name === "count_ensure_membership_and_set_supervisor")).toHaveLength(1);
  expect(usersRpcNames.filter((name: string) => name === "count_ensure_membership_and_assign_member")).toHaveLength(2);
  expect(usersRpcNames.filter((name: string) => name === "count_remove_session_supervisor")).toHaveLength(1);
  expect(usersRpcNames.filter((name: string) => name === "count_remove_member_from_session")).toHaveLength(2);
  expect(usersRpcNames.filter((name: string) => name === "count_ensure_membership_and_replace_counter")).toHaveLength(1);
  const operationRpcNames = await page.evaluate((start: number) =>
    (window as any).__countflowImportMock.rpcCalls.slice(start).map((call: any) => call.name),operationEditRpcCallsStart);
  expect(operationRpcNames.filter((name: string) => name === "count_ensure_membership_and_replace_counter").length).toBeGreaterThanOrEqual(1);
  expect(usersRpcNames.filter((name: string) => ["count_set_session_supervisor", "count_assign_member_to_session", "count_rotate_session_member"].includes(name))).toHaveLength(0);


});

  test("G19C-2A first successful count on an assigned planned session auto-activates it", async ({ page }) => {
    await installMockCounterSession(page);
    await page.addInitScript(() => {
      const tables=(window as any).__countflowMockTables;
      const baseSession=tables.count_sessions[0],baseAssignment=tables.count_assignments[0];
      const plannedId="qa-g19c2a-first-entry";
      tables.count_sessions.push({...baseSession,id:plannedId,name:"QA First Entry Auto Active",status:"planned",started_at:null});
      tables.count_assignments.push({...baseAssignment,id:"qa-g19c2a-first-entry-assignment",session_id:plannedId,status:"assigned"});
    });
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);
    const planned=page.locator('#todaySections [data-session-id="qa-g19c2a-first-entry"]');
    await expect(planned).toBeVisible();
    await planned.locator("button[data-open-session]").click();
    await expect(page.locator("#counterWorkbench")).toBeVisible();
    await expect(page.locator("#saveBtn")).toBeEnabled();
    await page.locator("#branchBarcodeInput").fill("QA_SITE_MAIN");
    await page.locator("#branchBarcodeInput").press("Enter");
    await expect(page.locator("#counterSite")).toHaveValue("qa-counter-site");
    await page.locator("#shelfLocationSelect").selectOption("qa-counter-location");
    await page.locator("#itemBarcodeInput").fill("QA_EAN_001");
    await page.locator("#itemBarcodeInput").press("Enter");
    await expect(page.locator("#productName")).toHaveText("QA Test Item");
    await page.locator("#quantity").fill("48");
    await page.locator("#saveBtn").click();
    await expect.poll(()=>page.evaluate(()=>{
      const row=(window as any).__countflowMockTables.count_sessions.find((row:any)=>row.id==="qa-g19c2a-first-entry");
      return row?.status;
    })).toBe("active");
    await expect.poll(()=>page.evaluate(()=>{
      const row=(window as any).__countflowMockTables.count_sessions.find((row:any)=>row.id==="qa-g19c2a-first-entry");
      return row?.updated_at;
    })).not.toBe("2026-12-05T00:00:00.000Z");
    const firstAutoActiveUpdatedAt=await page.evaluate(()=> (window as any).__countflowMockTables.count_sessions.find((row:any)=>row.id==="qa-g19c2a-first-entry")?.updated_at);
    await page.locator("#itemBarcodeInput").fill("QA_EAN_002");
    await page.locator("#itemBarcodeInput").press("Enter");
    await expect(page.locator("#productName")).toHaveText("QA Test Item 2");
    await page.locator("#quantity").fill("48");
    await page.locator("#saveBtn").click();
    await expect.poll(()=>page.evaluate(()=> (window as any).__countflowMockTables.count_entries.length)).toBe(2);
    const secondCountProof=await page.evaluate(()=>{
      const tables=(window as any).__countflowMockTables;
      const target=tables.count_sessions.find((row:any)=>row.id==="qa-g19c2a-first-entry");
      return {status:target.status,updated_at:target.updated_at,transitions:(window as any).__countflowAutoActiveTransitions||[],entries:tables.count_entries};
    });
    expect(secondCountProof.status).toBe("active");
    expect(secondCountProof.updated_at).toBe(firstAutoActiveUpdatedAt);
    expect(secondCountProof.transitions).toHaveLength(1);
    expect(secondCountProof.entries).toHaveLength(2);
    await page.locator("details.counter-session-controls > summary").click();
    await page.locator("#pauseCounterBtn").click();
    await expect(page.locator("#counterSessionLabel")).toHaveText("متوقف");
    await page.locator("#resumeCounterBtn").click();
    await expect(page.locator("#counterSessionLabel")).toHaveText("جاهز");
    await expect.poll(()=>page.evaluate(()=> (window as any).__countflowMockTables.count_entries.length)).toBe(2);
    const proof=await page.evaluate(()=>{
      const tables=(window as any).__countflowMockTables;
      const target=tables.count_sessions.find((row:any)=>row.id==="qa-g19c2a-first-entry");
      return {status:target.status,started_at:target.started_at,updated_at:target.updated_at,firstEntry:tables.count_entries.find((row:any)=>row.product_id==="qa-counter-product"),secondEntry:tables.count_entries.find((row:any)=>row.product_id==="qa-counter-product-2"),entries:tables.count_entries,transitions:(window as any).__countflowAutoActiveTransitions||[]};
    });
    expect(proof.status).toBe("active");
    expect(proof.started_at).toBeTruthy();
    expect(proof.updated_at).toBeTruthy();
    expect(proof.firstEntry.session_id).toBe("qa-g19c2a-first-entry");
    expect(proof.firstEntry.entry_kind).toBe("count");
    expect(proof.firstEntry.quantity).toBe(48);
    expect(proof.secondEntry.session_id).toBe("qa-g19c2a-first-entry");
    expect(proof.secondEntry.entry_kind).toBe("count");
    expect(proof.secondEntry.quantity).toBe(48);
    expect(proof.entries).toHaveLength(2);
    expect(proof.transitions).toHaveLength(1);
  });


test("G19C-2A-FIX completed and cancelled operations stay blocked in Counter", async ({ page }) => {
  await installMockCounterSession(page,0,"active","assigned","visible","planned");
  await page.goto("/countflow.html");
  await page.locator("#email").fill("qa.counter@example.invalid");
  await page.locator("#password").fill("qa-counter-password");
  await page.locator("#loginBtn").click();
  await expectCounterToday(page);
  const plannedButton=page.locator('#todaySections button[data-open-session="qa-counter-session"]');
  await expect(plannedButton).toBeEnabled();
  const before=await page.evaluate(()=>({
    locationReads:(window as any).__countflowMockQueryCalls.filter((query:any)=>query.table==="count_locations").length
  }));
  await page.evaluate(()=>{
    (window as any).__countflowMockTables.count_sessions[0].status="completed";
  });
  await plannedButton.click();
  await expect(page.locator("#toast")).toHaveText("العملية مكتملة.");
  await expect(page.locator("#counterWorkbench")).toBeHidden();
  await page.evaluate(()=>{
    (window as any).__countflowMockTables.count_sessions[0].status="cancelled";
  });
  await plannedButton.click();
  await expect(page.locator("#toast")).toHaveText("العملية ملغاة.");
  await expect(page.locator("#counterWorkbench")).toBeHidden();
  const after=await page.evaluate(()=>({
    locationReads:(window as any).__countflowMockQueryCalls.filter((query:any)=>query.table==="count_locations").length
  }));
  expect(after.locationReads).toBe(before.locationReads);
});

test("G19C-2A-FIX Owner KPI surface renders derived per-Counter work-time metrics", async ({ page }) => {
  await installMockOwnerImportSession(page, true);
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="operations"]').click();
  const editButton = page.locator('[data-operation-edit="00000000-0000-4000-8000-000000000141"]');
  await expect(editButton).toBeVisible();
  await editButton.click();
  await page.locator("#operationEditTabKpi").click();
  await expect(page.locator("#operationTeamKpiOpen")).toBeVisible();
  await page.locator("#operationTeamKpiOpen").click();
  await expect(page.locator("#operationTeamKpiModal")).toBeVisible();
  const call = await page.evaluate(async () => {
    const renderer=(window as any).countflowRenderTimeKpis;
    if(typeof renderer!=="function")throw new Error("TIME_KPI_RENDERER_MISSING");
    let observed:any=null;
    await renderer({rpc:async(name:string,args:any)=>{
      observed={name,args};
      return {data:[{member_id:"qa-time-counter",member_label:"QA Counter",entry_count:5,first_counted_at:"2027-01-01T00:00:00Z",last_counted_at:"2027-01-01T00:22:00Z",active_duration_seconds:120,entries_per_hour:150,average_item_seconds:60,median_item_seconds:60,idle_gap_count:2,idle_seconds:1200}],error:null};
    }},"00000000-0000-4000-8000-000000000141","admin");
    return observed;
  });
  expect(call).toMatchObject({name:"count_operation_member_time_kpis",args:{p_session_id:"00000000-0000-4000-8000-000000000141"}});
  const panel=page.locator("#countflow-time-kpis-admin");
  await expect(panel).toContainText("QA Counter");
  await expect(panel).toContainText("150.00");
  await expect(panel).toContainText("60.0ث");
  await expect(panel).toContainText("20د 0ث");
});


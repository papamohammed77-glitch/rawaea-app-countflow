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
    const query = () => {
      const builder: any = {};
      for (const method of [
        "select", "insert", "upsert", "update", "delete", "eq", "neq", "gt", "gte",
        "lt", "lte", "is", "in", "not", "or", "filter", "order", "range", "limit",
        "match", "contains", "overlaps", "textSearch",
      ]) builder[method] = () => builder;
      builder.maybeSingle = async () => ({ data: null, error: null });
      builder.single = async () => ({ data: null, error: null });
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
      from: () => query(),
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
      if (name === "count_project_member_directory_v2") return { data: state.tables.count_members.map((member: any) => ({
        ...member, email: member.email || "qa.user@example.invalid", role_name: state.tables.count_roles.find((role: any) => role.id === member.role_id)?.name || member.role,
        application_permissions: state.tables.count_role_permissions.filter((grant: any) => grant.role_id === member.role_id).map((grant: any) => grant.permission_code),
      })), error: null };
      if (name === "count_user_directory") return { data: state.tables.count_user_accounts.map((account: any) => {
        const role = state.tables.count_roles.find((item: any) => item.id === account.default_role_id);
        return {
          user_id: account.user_id, email: account.email, display_name: account.display_name,
          role_id: account.default_role_id, role_key: role?.role_key || null, role_name: role?.name || null,
          status: account.status, created_at: account.created_at, updated_at: account.updated_at,
          application_permissions: state.tables.count_role_permissions.filter((grant: any) => grant.role_id === account.default_role_id).map((grant: any) => grant.permission_code),
          project_assignments: account.project_assignments || [],
        };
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

async function installMockOwnerImportSession(page: Page, configureOwnerWorkflow = false, configureSupervisorWorkspace = false, configureSupervisorScopeScenario = false) {
  await page.route("**/supabase-js@2", route => route.fulfill({
    status: 200,
    contentType: "application/javascript",
    body: "window.supabase={createClient:function(){return window.__countflowMockDb;}};",
  }));
  await page.addInitScript((options: { configureOwnerWorkflow: boolean; configureSupervisorWorkspace: boolean; configureSupervisorScopeScenario: boolean }) => {
    const { configureOwnerWorkflow, configureSupervisorWorkspace, configureSupervisorScopeScenario } = options;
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
      },
      // Indexed identity lookups keep the 50k-row browser E2E representative of
      // the indexed database path rather than turning the mock into O(n²) work.
      catalogBySku: new Map([[existing.canonical_sku.toLowerCase(), existing]]),
      catalogByBarcode: new Map([[existing.barcode.toLowerCase(), existing]]),
      clientMappingKeys: new Set<string>(),
      rpcCalls: [],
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
          for (const value of values) state.tables[table].push({ id: "mock-row-" + state.tables[table].length, ...value });
          rows = values;
        } else if (operation === "update") {
          rows.forEach(row => Object.assign(row, payload));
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
        state.rpcCalls.push({ name, rowCount: args?.p_rows?.length || 0, clientId: args?.p_client_id || null });
        if (name === "count_is_platform_owner") return { data: true, error: null };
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
      channel: () => ({ on() { return this; }, subscribe() { return this; } }),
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
          client_id: client.id, name: "QA Supervisor Workflow", code: "QA-SUP-01",
          status: "active", created_at: "2026-12-03T00:00:00.000Z", updated_at: "2026-12-03T00:00:00.000Z",
        };
        const session = {
          id: "00000000-0000-4000-8000-000000000141", project_id: project.id,
          name: "QA Supervisor Session", status: "paused", operation_type: "full_inventory",
          operation_code: "QA-SUP-SESSION", branch_location_id: null, site_location_id: null,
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
            operation_read: true, operation_manage: true, team_read: true, team_manage: true,
            location_read: true, location_manage: true, control_read: false,
          }], error: null };
          if (name === "count_my_project_workflow_permissions") {
            (window as any).__ownerWorkflowMatrixCalls++;
            return { data: [{
              project_id: project.id,
              operation_read: false, operation_manage: false, team_read: false, team_manage: false,
              location_read: false, location_manage: false, control_read: false,
              reconciliation_read: false, reconciliation_approve: false, alerts_manage: false, device_manage: false,
            }], error: null };
          }
          if (name === "count_my_project_app_memberships") return { data: [], error: null };
          if (name === "count_project_member_directory_v2") return { data: state.tables.count_members.map((member: any) => ({
            ...member, email: "ali.counter@example.invalid", role_name: "مسؤول الجرد",
            application_permissions: ["app.counter.access", "count.entry.create"],
          })), error: null };
          if (name === "count_can_manage_team" || name === "count_can_manage_operation") return { data: true, error: null };
          return originalRpc(name, args);
        };

        if (configureSupervisorWorkspace) {
          const primary = state.tables.count_members[0];
          const replacement = {
            id: "00000000-0000-4000-8000-000000000194",
            user_id: "00000000-0000-4000-8000-000000000195",
            project_id: project.id, display_name: "سارة البديلة", username: "sara.counter",
            role: "counter", role_id: "mock-counter-role", status: "active",
          };
          const location = {
            id: "00000000-0000-4000-8000-000000000181", project_id: project.id,
            code: "QA-BR-01", name: "فرع QA", location_type: "branch", parent_id: null, sort_order: 1,
          };
          const site = {
            id: "00000000-0000-4000-8000-000000000185", project_id: project.id,
            code: "QA-SITE-01", name: "ماركت QA", location_type: "site", parent_id: location.id, sort_order: 1,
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
          session.site_location_id = site.id;
          if (configureSupervisorScopeScenario) {
            const secondBranch = {
              id: "QA_SCOPE_BRANCH_2", project_id: project.id, code: "QA-BR-03",
              name: "فرع العملية الثانية", location_type: "branch", parent_id: null, sort_order: 3,
            };
            const secondSite = {
              id: "QA_SCOPE_SITE_2", project_id: project.id, code: "QA-SITE-02",
              name: "مخزن العملية الثانية", location_type: "site", parent_id: secondBranch.id, sort_order: 1,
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
          db.realtime = { setAuth: async () => ({}) };
          (window as any).Swal = { fire: async () => ({ isConfirmed: true }) };
          const rotationCalls: any[] = [];
          (window as any).__supervisorRotationCalls = rotationCalls;
          const supervisorBaseRpc = db.rpc.bind(db);
          db.rpc = async (name: string, args: any) => {
            if (name === "count_my_project_app_memberships") return { data: [{
              id: "00000000-0000-4000-8000-000000000198", project_id: project.id,
              status: "active", display_name: "مشرف QA",
            }], error: null };
            if (name === "count_project_count_capable_members") return { data: [
              { id: primary.id, display_name: primary.display_name, username: primary.username },
              { id: replacement.id, display_name: replacement.display_name, username: replacement.username },
            ], error: null };
            if (name === "count_session_kpis") return { data: {
              expected_positions: 20, counted_positions: 8, total_products: 15,
              counted_products: 7, counted_locations: 1, count_events: 12,
              events_today: 12, events_last_minute: 2, online_members: 1, members_with_activity: 1,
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
            if (name === "count_rotate_session_member") {
              rotationCalls.push({ name, args });
              if (args?.p_action === "replace") {
                const outgoing = state.tables.count_assignments.find((row: any) => row.member_id === args.p_member_id);
                if (outgoing) outgoing.status = "paused";
                state.tables.count_assignments.push({
                  id: "QA_ASSIGNMENT_2", project_id: project.id, session_id: session.id,
                  member_id: args.p_replacement_member_id, location_id: args.p_location_id,
                  status: "assigned", assigned_at: new Date().toISOString(),
                });
              } else {
                const row = state.tables.count_assignments.find((item: any) =>
                  item.session_id === args.p_session_id && item.member_id === args.p_member_id &&
                  (item.location_id || null) === (args.p_location_id || null));
                if (row) row.status = args.p_action === "pause" ? "paused" : "assigned";
              }
              return { data: { action: args?.p_action, count_history_preserved: true }, error: null };
            }
            return supervisorBaseRpc(name, args);
          };
        }
    
    }
  }, { configureOwnerWorkflow, configureSupervisorWorkspace, configureSupervisorScopeScenario });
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
  await page.locator("#monitorSessionSelect").selectOption("00000000-0000-4000-8000-000000000141");
  await page.locator('[data-tab="team"]').click();
  const firstOptions = await page.locator("#assignLocation option").evaluateAll(options => options.map(option => ({
    value: (option as HTMLOptionElement).value, label: (option as HTMLOptionElement).textContent || "",
  })));
  expect(firstOptions.map(option => option.value)).toEqual([
    "", "00000000-0000-4000-8000-000000000185", "00000000-0000-4000-8000-000000000186",
  ]);
  expect(firstOptions.some(option => option.label.includes("فرع خارج النطاق") || option.label.includes("رف خارج النطاق"))).toBe(false);
  await expect(page.locator("#assignLocationScopeHint")).toContainText("ماركت QA");
  await page.locator("#monitorSessionSelect").selectOption("QA_SCOPE_SESSION_2");
  await expect(page.locator("#teamSessionStatus")).toContainText("مخططة");
  const secondOptions = await page.locator("#assignLocation option").evaluateAll(options => options.map(option => ({
    value: (option as HTMLOptionElement).value, label: (option as HTMLOptionElement).textContent || "",
  })));
  expect(secondOptions.map(option => option.value)).toEqual(["", "QA_SCOPE_SITE_2", "QA_SCOPE_SHELF_2"]);
  expect(secondOptions.some(option => option.label.includes("ماركت QA") || option.label.includes("رف خارج النطاق"))).toBe(false);
  await expect(page.locator("#assignLocationScopeHint")).toContainText("مخزن العملية الثانية");
  await page.locator("#monitorSessionSelect").selectOption("QA_SCOPE_SESSION_LEGACY");
  const legacyOptions = await page.locator("#assignLocation option").evaluateAll(options => options.map(option => (option as HTMLOptionElement).value));
  expect(legacyOptions).toContain("00000000-0000-4000-8000-000000000187");
  expect(legacyOptions).toContain("00000000-0000-4000-8000-000000000188");
  await expect(page.locator("#assignLocationScopeHint")).toContainText("عملية قديمة بلا موقع محدد");
  await expect(page.locator("#assignMember")).toBeEnabled();
  await expect(page.locator("#assignLocation")).toBeEnabled();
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
  await expect(page.locator("#selectedOperationSummary")).toContainText("لا توجد عملية محددة.");
  await expect(page.locator("#monitorSessionSelect")).toHaveValue("");
  await expect(page.locator("#todayOperations [data-open-session]")).toHaveCount(1);
  await page.locator("#todayOperations [data-open-session]").click();
  await expect(page.locator("#selectedOperationSummary")).toContainText("QA Supervisor Session");

  await page.locator('[data-tab="operations"]').click();
  await expect(page.locator("#operationsList [data-open-session]")).toHaveCount(1);

  await page.locator('[data-tab="team"]').click();
  await expect(page.locator("#assignmentList [data-rotate-assignment]")).toBeVisible();
  await page.locator("#assignmentList [data-rotate-assignment]").click();
  await page.locator("#replacementMember").selectOption("00000000-0000-4000-8000-000000000194");
  await page.locator("#confirmRotation").click();
  await expect(page.locator("#assignmentList")).toContainText("راحة");
  await expect(page.locator("#assignmentList")).toContainText("مسندة");
  await page.locator("#assignmentList [data-resume-assignment]").click();
  await expect(page.locator("#assignmentList")).toContainText("مسندة");
  await page.locator("#assignmentList [data-rotate-assignment]").first().click();
  await page.locator("#pauseOnly").click();
  await expect(page.locator("#assignmentList")).toContainText("راحة");
  const rotationState = await page.evaluate(() => ({
    calls: (window as any).__supervisorRotationCalls,
    assignments: (window as any).__countflowImportMock.tables.count_assignments,
    entries: (window as any).__countflowImportMock.tables.count_entries,
  }));
  expect(rotationState.calls.map((x: any) => x.args.p_action)).toEqual(["replace", "resume", "pause"]);
  expect(rotationState.calls.every((x: any) => x.args.p_session_id === "00000000-0000-4000-8000-000000000141")).toBe(true);
  expect(rotationState.assignments).toHaveLength(2);
  expect(rotationState.entries).toHaveLength(1);
  expect(rotationState.entries[0].id).toBe("QA_ENTRY_KEEP_1");

  await page.locator('[data-tab="kpis"]').click();
  await expect(page.locator("#kpiSummary .kpi-card")).toHaveCount(8);
  await expect(page.locator("#memberKpiTable")).toContainText("علي العداد");
  await expect(page.locator("#memberKpiTable")).toContainText("سارة البديلة");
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

async function installMockNoMembershipApp(page: Page, membershipMode: "none" | "error" | "transient-error" = "none", accountRoleAccess = false) {
  await page.route("**/supabase-js@2", route => route.fulfill({
    status: 200,
    contentType: "application/javascript",
    body: "window.supabase={createClient:function(){return window.__countflowNoMembershipDb;}};",
  }));
  await page.route("**/countflow-sw.js", route => route.abort());
  await page.addInitScript((options: { membershipMode: "none" | "error" | "transient-error"; accountRoleAccess: boolean }) => {
    const { membershipMode, accountRoleAccess } = options;
    const user = {
      id: "qa-no-membership-user",
      email: "qa.unlinked@example.invalid",
      email_confirmed_at: "2026-01-01T00:00:00.000Z",
      app_metadata: {}, user_metadata: {},
    };
    let authSession: any = null;
    const state = { signOutCount: 0, sessionActive: false, membershipCalls: [] as string[], accountRoleCalls: [] as string[] };
    const query = () => {
      const builder: any = {};
      for (const method of [
        "select", "insert", "upsert", "update", "delete", "eq", "neq", "gt", "gte",
        "lt", "lte", "is", "in", "not", "or", "filter", "order", "range", "limit",
        "match", "contains", "overlaps", "textSearch",
      ]) builder[method] = () => builder;
      builder.maybeSingle = async () => ({ data: null, error: null });
      builder.single = async () => ({ data: null, error: null });
      builder.then = (resolve: any, reject: any) => Promise.resolve({ data: [], error: null, count: 0 }).then(resolve, reject);
      return builder;
    };
    const db: any = {
      auth: {
        getSession: async () => ({ data: { session: authSession }, error: null }),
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
  }, { membershipMode, accountRoleAccess });
}

async function installMockCounterSession(page: Page, seedEntries = 0, membershipMode: "active" | "none" = "active", assignmentMode: "assigned" | "none" | "hierarchical" = "assigned", projectVisibility: "visible" | "hidden" = "visible", sessionStatus: "active" | "planned" = "active") {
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
  await page.addInitScript((options: { seedEntries: number; membershipMode: "active" | "none"; assignmentMode: "assigned" | "none" | "hierarchical"; projectVisibility: "visible" | "hidden"; sessionStatus: "active" | "planned" }) => {
    const seedEntries = options.seedEntries;
    const membershipMode = options.membershipMode;
    const assignmentMode = options.assignmentMode;
    const projectVisibility = options.projectVisibility;
    const sessionStatus = options.sessionStatus;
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
      count_locations: [site, location, secondLocation], count_products: [product, secondProduct], count_entries: [],
      count_assignments: assignmentMode === "assigned" ? [
        { id: "qa-assignment-a", project_id: project.id, session_id: session.id, member_id: member.id, location_id: location.id, status: "assigned" },
        { id: "qa-assignment-b", project_id: project.id, session_id: session.id, member_id: member.id, location_id: secondLocation.id, status: "assigned" },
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
      : {has_assignments:true,all_locations:false,location_ids:[location.id,secondLocation.id]};
    if(assignmentMode==="hierarchical"){
      const assignedDepartment={id:"qa-counter-department",project_id:project.id,parent_id:site.id,location_type:"department",code:"QA_DEPT_ASSIGNED",name:"القسم المسند",sort_order:1};
      const assignedShelf={id:"qa-counter-assigned-shelf",project_id:project.id,parent_id:assignedDepartment.id,location_type:"shelf",code:"QA_SHELF_ASSIGNED",name:"رف داخل القسم المسند",sort_order:1};
      const siblingDepartment={id:"qa-counter-sibling-department",project_id:project.id,parent_id:site.id,location_type:"department",code:"QA_DEPT_SIBLING",name:"قسم غير مسند",sort_order:2};
      const siblingShelf={id:"qa-counter-sibling-shelf",project_id:project.id,parent_id:siblingDepartment.id,location_type:"shelf",code:"QA_SHELF_SIBLING",name:"رف خارج الإسناد",sort_order:1};
      session.site_location_id=site.id;
      tables.count_locations=[site,assignedDepartment,assignedShelf,siblingDepartment,siblingShelf];
      tables.count_assignments=[{id:"qa-counter-parent-assignment",project_id:project.id,session_id:session.id,member_id:member.id,location_id:assignedDepartment.id,status:"assigned"}];
      assignmentScope={has_assignments:true,all_locations:false,location_ids:[assignedDepartment.id]};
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
      const run = () => {
        queryCalls.push({ table, filters: filters.map(filter => ({ ...filter })), limit });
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
      for (const method of ["insert", "upsert", "update", "delete"]) builder[method] = () => builder;
      builder.eq = (column: string, value: any) => { filters.push({ column, op: "eq", value }); return builder; };
      builder.neq = (column: string, value: any) => { filters.push({ column, op: "neq", value }); return builder; };
      builder.in = (column: string, value: any[]) => { filters.push({ column, op: "in", value }); return builder; };
      builder.contains = (column: string, value: any[]) => { filters.push({ column, op: "contains", value }); return builder; };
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
        if (name === "count_touch_presence") return { data: { ok: true, session_status: "active", device_status: "active" }, error: null };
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
        if (name === "count_record_entry") {
          const item = tables.count_products.find((candidate: any) => candidate.id === args.p_product_id);
          const factor = args.p_unit === item?.base_unit ? 1 : Number(item?.units?.find((unit: any) => unit.name === args.p_unit)?.factor_to_base);
          const entry = {
            id: "qa-counter-entry-" + (tables.count_entries.length + 1),
            project_id: project.id, session_id: session.id, member_id: member.id,
            product_id: args.p_product_id, location_id: args.p_location_id,
            quantity: Number(args.p_quantity), unit: args.p_unit, unit_factor_to_base: factor,
            base_quantity: Number(args.p_quantity) * factor, scan_code: args.p_scan_code,
            counted_at: new Date().toISOString(),
          };
          tables.count_entries.push(entry);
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
  }, { seedEntries, membershipMode, assignmentMode, projectVisibility, sessionStatus });
}

async function selectCounterSiteAndShelf(page: Page, shelfCode = "QA_LOC_A1") {
  const shelfId = shelfCode === "QA_LOC_A2" ? "qa-counter-location-2" : "qa-counter-location";
  await page.locator("#unifiedBarcode").fill("QA_SITE_MAIN");
  await page.locator("#unifiedBarcode").press("Enter");

  await expect(page.locator("#counterSite")).toHaveValue("qa-counter-site");
  await expect(page.locator("#unifiedBarcode")).toHaveAttribute("placeholder", "امسح باركود الرف");
  await page.locator("#unifiedBarcode").fill(shelfCode);
  await page.locator("#unifiedBarcode").press("Enter");
  await expect(page.locator("#location")).toHaveValue(shelfId);
  await expect(page.locator("#unifiedBarcode")).toHaveAttribute("placeholder", "امسح باركود الصنف");
}

test("Counter preserves an authenticated session and explains how to obtain a project membership", async ({ page }) => {
  await installMockCounterSession(page, 0, "none");
  await page.goto("/countflow.html");
  await page.locator("#email").fill("qa.counter@example.invalid");
  await page.locator("#password").fill("qa-counter-password");
  await page.locator("#loginBtn").click();

  await expect(page.locator("#login")).toBeVisible();
  await expect(page.locator("#loginError")).toContainText("غير مرتبط بعضوية نشطة");
  await expect(page.locator("#loginLogoutBtn")).toBeVisible();
  const state = await page.evaluate(() => (window as any).__countflowMockAuthState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
});

test("Supervisor recovers from a transient membership lookup failure using the existing authenticated session", async ({ page }) => {
  await installMockNoMembershipApp(page, "transient-error");
  await page.goto("/Countflow-supervisor.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginBtn").click();
  await expect(page.locator("#loginError")).toContainText("تعذر التحقق من عضوية المشرف");
  await expect(page.locator("#loginLogoutBtn")).toBeVisible();
  await page.locator("#loginBtn").click();
  await expect(page.locator("#login")).toBeHidden();
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.membershipCalls).toHaveLength(2);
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

test("Supervisor does not sign out an account that has not been linked to an active project membership", async ({ page }) => {
  await installMockNoMembershipApp(page);
  await page.goto("/Countflow-supervisor.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginBtn").click();

  await expect(page.locator("#login")).toBeVisible();
  await expect(page.locator("#loginError")).toContainText("لا يملك عضوية مشرف جرد نشطة");
  await expect(page.locator("#loginLogoutBtn")).toBeVisible();
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
  expect(state.membershipCalls).toEqual(["count_my_project_app_memberships"]);
});

test("Supervisor account-level role opens a restricted shell without exposing unassigned project data", async ({ page }) => {
  await installMockNoMembershipApp(page, "none", true);
  await page.goto("/Countflow-supervisor.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginBtn").click();

  await expect(page.locator("#login")).toBeHidden();
  await expect(page.locator("#app")).toBeVisible();
  await expect(page.locator("#supervisorNoMembership")).toBeVisible();
  await expect(page.locator("#supervisorNoMembership")).toContainText("لم يتم ربطه بعضوية نشطة");
  await expect(page.locator("#tabBtn-today")).toBeHidden();
  await expect(page.locator("#projectSelect")).toBeHidden();
  await expect(page.locator("#logout")).toBeVisible();

  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
  expect(state.membershipCalls).toEqual(["count_my_project_app_memberships"]);
  expect(state.accountRoleCalls).toEqual(["count_my_account_app_role"]);
});

test("Monitoring app keeps the session and explains the required membership instead of silently signing out", async ({ page }) => {
  await installMockNoMembershipApp(page);
  await page.goto("/countflow-control.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginButton").click();

  await expect(page.locator("#loginPanel")).toBeHidden();
  await expect(page.locator("#noAccessPanel")).toBeVisible();
  await expect(page.locator("#noAccessMessage")).toContainText("غير مرتبط بعضوية مشروع نشطة");
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
  expect(state.membershipCalls).toEqual(["count_my_project_app_memberships"]);
  await page.locator("#noAccessLogout").click();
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

  await expect(page.locator("#loginPanel")).toBeVisible();
  await expect(page.locator("#loginError")).toContainText("تعذر تحميل البيانات");
  await expect(page.locator("#loginLogout")).toBeVisible();
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
  expect(state.membershipCalls).toEqual(["count_my_project_app_memberships"]);
  await page.locator("#loginLogout").click();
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
    await expect(page.locator("#todayEmpty")).toContainText("لا توجد عمليات جرد مسندة إليك حالياً");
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

  test("planned assigned operation appears but does not load locations, touch presence, or enable counting", async ({ page }) => {
    await installMockCounterSession(page, 0, "active", "assigned", "visible", "planned");
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterLoggedIn(page);
    await expect(page.locator("#todayView")).toBeVisible();
    const plannedCard = page.locator('#todaySections [data-session-id="qa-counter-session"]');
    await expect(plannedCard).toContainText("مجدولة");
    await expect(plannedCard.locator("button[data-open-session]")).toBeDisabled();
    await expect(plannedCard).toContainText("QA Counter Session");
    await expect(page.locator("#counterWorkbench")).toBeHidden();
    const mock = await page.evaluate(() => ({
      reads: (window as any).__countflowMockQueryCalls,
      calls: (window as any).__countflowMockCalls,
    }));
    expect(mock.reads.some((query: any) => query.table === "count_projects")).toBe(false);
    expect(mock.reads.some((query: any) => ["count_locations", "count_entries", "count_products", "count_recount_tasks"].includes(query.table))).toBe(false);
    expect(mock.calls.some((call: any) => ["count_touch_presence", "count_get_assignment_scope", "count_get_counter_cart_page", "count_report_device_queue"].includes(call.name))).toBe(false);
  });

  test("Today shows every assigned operation separately and opens only the selected active operation", async ({ page }) => {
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
      const future = { ...base, id: "qa-tomorrow-planned", name: "QA Tomorrow Must Not Be Today", status: "planned", started_at: null, planned_start_at: isoTomorrow, schedule_timezone: "Africa/Cairo", operation_code: "QA-TOMORROW" };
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
    await expect(page.locator("#todaySections")).not.toContainText("QA Tomorrow Must Not Be Today");
    const todayCard = page.locator('#todaySections [data-session-id="qa-counter-session"]');
    await expect(todayCard).toContainText("QA Active Today");
    await expect(page.locator('#todaySections [data-session-id="qa-today-planned"] button[data-open-session]')).toBeDisabled();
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
    const cameraButton = page.locator("#cameraBtn");
    await expect(cameraButton).toHaveAttribute("aria-label", /كاميرا الباركود/);
    await expect(cameraButton).toHaveText("");
    await expect(cameraButton.locator("i.fa-camera")).toHaveCount(1);
    await page.locator("#shelf-camera-container").locator("xpath=..").locator("summary").click();
    const shelfCamera = page.locator("#shelf-camera-button");
    await expect(shelfCamera).toHaveAttribute("aria-label", "التقاط صورة للرف");
    await expect(shelfCamera).toHaveText("");
    await expect(shelfCamera.locator("i.fa-camera")).toHaveCount(1);
    expect(pageErrors).toEqual([]);
  });


  test("Counter enforces Location → Shelf → Item and explicit shelf/location resets", async ({ page }) => {
    await installMockCounterSession(page);
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);
    await page.locator('#todaySections [data-session-id="qa-counter-session"] button[data-open-session]').click();
    await expect(page.locator("#counterWorkbench")).toBeVisible();
    await expect(page.locator("#unifiedBarcode")).toHaveAttribute("placeholder", "امسح باركود الموقع");
    await expect(page.locator("#locationScanState")).toContainText("امسح باركود الموقع");
    await expect(page.locator("#finishShelfBtn")).toBeHidden();
    await expect(page.locator("#changeLocationBtn")).toBeHidden();

    await page.locator("#unifiedBarcode").fill("QA_LOC_A1");
    await page.locator("#unifiedBarcode").press("Enter");
    await expect(page.locator(".swal2-popup")).toBeVisible();
    await expect(page.locator(".swal2-html-container")).toContainText("Please select a location first.");
    await page.locator(".swal2-confirm").click();
    await expect(page.locator("#counterSite")).toHaveValue("");
    await expect(page.locator("#location")).toHaveValue("");

    await page.locator("#unifiedBarcode").fill("QA_EAN_001");
    await page.locator("#unifiedBarcode").press("Enter");
    await expect(page.locator(".swal2-popup")).toBeVisible();
    await expect(page.locator(".swal2-html-container")).toContainText("Please select a location first.");
    await page.locator(".swal2-confirm").click();
    await expect(page.locator("#productInfo")).toBeHidden();

    await page.locator("#unifiedBarcode").fill("QA_SITE_MAIN");
    await page.locator("#unifiedBarcode").press("Enter");
    await expect(page.locator("#counterSite")).toHaveValue("qa-counter-site");
    await expect(page.locator("#unifiedBarcode")).toHaveAttribute("placeholder", "امسح باركود الرف");
    await expect(page.locator("#changeLocationBtn")).toBeVisible();

    await page.locator("#unifiedBarcode").fill("QA_CASE_12");
    await page.locator("#unifiedBarcode").press("Enter");
    await expect(page.locator(".swal2-popup")).toBeVisible();
    await expect(page.locator(".swal2-html-container")).toContainText("Please scan a shelf barcode first.");
    await page.locator(".swal2-confirm").click();
    await expect(page.locator("#productInfo")).toBeHidden();

    await page.locator("#unifiedBarcode").fill("QA_LOC_A1");
    await page.locator("#unifiedBarcode").press("Enter");
    await expect(page.locator("#location")).toHaveValue("qa-counter-location");
    await expect(page.locator("#unifiedBarcode")).toHaveAttribute("placeholder", "امسح باركود الصنف");
    await expect(page.locator("#finishShelfBtn")).toBeVisible();

    await page.locator("#unifiedBarcode").fill("QA_EAN_001");
    await page.locator("#unifiedBarcode").press("Enter");
    await expect(page.locator("#productInfo")).toBeVisible();
    await expect(page.locator("#productName")).toHaveText("QA Test Item");
    await expect(page.locator("#finishShelfBtn")).toBeDisabled();
    await expect(page.locator("#changeLocationBtn")).toBeDisabled();
    expect(await page.evaluate(() => (window as any).__countflowMockTables.count_entries.length)).toBe(0);

    await page.locator("details.counter-session-controls > summary").click();
    await page.locator("#clearCounterDraftBtn").click();
    await expect(page.locator(".swal2-popup")).toBeVisible();
    await page.locator(".swal2-confirm").click();
    await expect(page.locator("#productInfo")).toBeHidden();
    await page.locator("#finishShelfBtn").click();
    await expect(page.locator("#unifiedBarcode")).toHaveAttribute("placeholder", "امسح باركود الرف");
    await page.locator("#unifiedBarcode").fill("QA_LOC_A2");
    await page.locator("#unifiedBarcode").press("Enter");
    await expect(page.locator("#location")).toHaveValue("qa-counter-location-2");
    await page.locator("#changeLocationBtn").click();
    await expect(page.locator("#counterSite")).toHaveValue("");
    await expect(page.locator("#location")).toHaveValue("");
    await expect(page.locator("#unifiedBarcode")).toHaveAttribute("placeholder", "امسح باركود الموقع");
    expect(await page.evaluate(() => (window as any).__countflowMockTables.count_entries.length)).toBe(0);
  });

  test("Counter loads descendant shelves for a department assignment without exposing sibling shelves", async ({ page }) => {
    await installMockCounterSession(page,0,"active","hierarchical");
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
import { test, expect, type Page } from "@playwright/test";

const ownerEmail = process.env.COUNTFLOW_OWNER_EMAIL || "";
const ownerPassword = process    console.log("QA_HIERARCHICAL_FIXTURE",JSON.stringify(await page.evaluate(()=>({
      session:(window as any).__countflowMockTables.count_sessions[0],
      assignments:(window as any).__countflowMockTables.count_assignments,
      locations:(window as any).__countflowMockTables.count_locations,
      rpcCalls:(window as any).__countflowMockCalls,
      queries:(window as any).__countflowMockQueryCalls.filter((call:any)=>call.table==="count_locations")
    }))));
.env.COUNTFLOW_OWNER_PASSWORD || "";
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
    const query = () => {
      const builder: any = {};
      for (const method of [
        "select", "insert", "upsert", "update", "delete", "eq", "neq", "gt", "gte",
        "lt", "lte", "is", "in", "not", "or", "filter", "order", "range", "limit",
        "match", "contains", "overlaps", "textSearch",
      ]) builder[method] = () => builder;
      builder.maybeSingle = async () => ({ data: null, error: null });
      builder.single = async () => ({ data: null, error: null });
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
      from: () => query(),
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
      if (name === "count_project_member_directory_v2") return { data: state.tables.count_members.map((member: any) => ({
        ...member, email: member.email || "qa.user@example.invalid", role_name: state.tables.count_roles.find((role: any) => role.id === member.role_id)?.name || member.role,
        application_permissions: state.tables.count_role_permissions.filter((grant: any) => grant.role_id === member.role_id).map((grant: any) => grant.permission_code),
      })), error: null };
      if (name === "count_user_directory") return { data: state.tables.count_user_accounts.map((account: any) => {
        const role = state.tables.count_roles.find((item: any) => item.id === account.default_role_id);
        return {
          user_id: account.user_id, email: account.email, display_name: account.display_name,
          role_id: account.default_role_id, role_key: role?.role_key || null, role_name: role?.name || null,
          status: account.status, created_at: account.created_at, updated_at: account.updated_at,
          application_permissions: state.tables.count_role_permissions.filter((grant: any) => grant.role_id === account.default_role_id).map((grant: any) => grant.permission_code),
          project_assignments: account.project_assignments || [],
        };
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

async function installMockOwnerImportSession(page: Page, configureOwnerWorkflow = false, configureSupervisorWorkspace = false, configureSupervisorScopeScenario = false) {
  await page.route("**/supabase-js@2", route => route.fulfill({
    status: 200,
    contentType: "application/javascript",
    body: "window.supabase={createClient:function(){return window.__countflowMockDb;}};",
  }));
  await page.addInitScript((options: { configureOwnerWorkflow: boolean; configureSupervisorWorkspace: boolean; configureSupervisorScopeScenario: boolean }) => {
    const { configureOwnerWorkflow, configureSupervisorWorkspace, configureSupervisorScopeScenario } = options;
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
      },
      // Indexed identity lookups keep the 50k-row browser E2E representative of
      // the indexed database path rather than turning the mock into O(n²) work.
      catalogBySku: new Map([[existing.canonical_sku.toLowerCase(), existing]]),
      catalogByBarcode: new Map([[existing.barcode.toLowerCase(), existing]]),
      clientMappingKeys: new Set<string>(),
      rpcCalls: [],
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
          for (const value of values) state.tables[table].push({ id: "mock-row-" + state.tables[table].length, ...value });
          rows = values;
        } else if (operation === "update") {
          rows.forEach(row => Object.assign(row, payload));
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
        state.rpcCalls.push({ name, rowCount: args?.p_rows?.length || 0, clientId: args?.p_client_id || null });
        if (name === "count_is_platform_owner") return { data: true, error: null };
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
      channel: () => ({ on() { return this; }, subscribe() { return this; } }),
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
          client_id: client.id, name: "QA Supervisor Workflow", code: "QA-SUP-01",
          status: "active", created_at: "2026-12-03T00:00:00.000Z", updated_at: "2026-12-03T00:00:00.000Z",
        };
        const session = {
          id: "00000000-0000-4000-8000-000000000141", project_id: project.id,
          name: "QA Supervisor Session", status: "paused", operation_type: "full_inventory",
          operation_code: "QA-SUP-SESSION", branch_location_id: null, site_location_id: null,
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
            operation_read: true, operation_manage: true, team_read: true, team_manage: true,
            location_read: true, location_manage: true, control_read: false,
          }], error: null };
          if (name === "count_my_project_workflow_permissions") {
            (window as any).__ownerWorkflowMatrixCalls++;
            return { data: [{
              project_id: project.id,
              operation_read: false, operation_manage: false, team_read: false, team_manage: false,
              location_read: false, location_manage: false, control_read: false,
              reconciliation_read: false, reconciliation_approve: false, alerts_manage: false, device_manage: false,
            }], error: null };
          }
          if (name === "count_my_project_app_memberships") return { data: [], error: null };
          if (name === "count_project_member_directory_v2") return { data: state.tables.count_members.map((member: any) => ({
            ...member, email: "ali.counter@example.invalid", role_name: "مسؤول الجرد",
            application_permissions: ["app.counter.access", "count.entry.create"],
          })), error: null };
          if (name === "count_can_manage_team" || name === "count_can_manage_operation") return { data: true, error: null };
          return originalRpc(name, args);
        };

        if (configureSupervisorWorkspace) {
          const primary = state.tables.count_members[0];
          const replacement = {
            id: "00000000-0000-4000-8000-000000000194",
            user_id: "00000000-0000-4000-8000-000000000195",
            project_id: project.id, display_name: "سارة البديلة", username: "sara.counter",
            role: "counter", role_id: "mock-counter-role", status: "active",
          };
          const location = {
            id: "00000000-0000-4000-8000-000000000181", project_id: project.id,
            code: "QA-BR-01", name: "فرع QA", location_type: "branch", parent_id: null, sort_order: 1,
          };
          const site = {
            id: "00000000-0000-4000-8000-000000000185", project_id: project.id,
            code: "QA-SITE-01", name: "ماركت QA", location_type: "site", parent_id: location.id, sort_order: 1,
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
          session.site_location_id = site.id;
          if (configureSupervisorScopeScenario) {
            const secondBranch = {
              id: "QA_SCOPE_BRANCH_2", project_id: project.id, code: "QA-BR-03",
              name: "فرع العملية الثانية", location_type: "branch", parent_id: null, sort_order: 3,
            };
            const secondSite = {
              id: "QA_SCOPE_SITE_2", project_id: project.id, code: "QA-SITE-02",
              name: "مخزن العملية الثانية", location_type: "site", parent_id: secondBranch.id, sort_order: 1,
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
          db.realtime = { setAuth: async () => ({}) };
          (window as any).Swal = { fire: async () => ({ isConfirmed: true }) };
          const rotationCalls: any[] = [];
          (window as any).__supervisorRotationCalls = rotationCalls;
          const supervisorBaseRpc = db.rpc.bind(db);
          db.rpc = async (name: string, args: any) => {
            if (name === "count_my_project_app_memberships") return { data: [{
              id: "00000000-0000-4000-8000-000000000198", project_id: project.id,
              status: "active", display_name: "مشرف QA",
            }], error: null };
            if (name === "count_project_count_capable_members") return { data: [
              { id: primary.id, display_name: primary.display_name, username: primary.username },
              { id: replacement.id, display_name: replacement.display_name, username: replacement.username },
            ], error: null };
            if (name === "count_session_kpis") return { data: {
              expected_positions: 20, counted_positions: 8, total_products: 15,
              counted_products: 7, counted_locations: 1, count_events: 12,
              events_today: 12, events_last_minute: 2, online_members: 1, members_with_activity: 1,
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
            if (name === "count_rotate_session_member") {
              rotationCalls.push({ name, args });
              if (args?.p_action === "replace") {
                const outgoing = state.tables.count_assignments.find((row: any) => row.member_id === args.p_member_id);
                if (outgoing) outgoing.status = "paused";
                state.tables.count_assignments.push({
                  id: "QA_ASSIGNMENT_2", project_id: project.id, session_id: session.id,
                  member_id: args.p_replacement_member_id, location_id: args.p_location_id,
                  status: "assigned", assigned_at: new Date().toISOString(),
                });
              } else {
                const row = state.tables.count_assignments.find((item: any) =>
                  item.session_id === args.p_session_id && item.member_id === args.p_member_id &&
                  (item.location_id || null) === (args.p_location_id || null));
                if (row) row.status = args.p_action === "pause" ? "paused" : "assigned";
              }
              return { data: { action: args?.p_action, count_history_preserved: true }, error: null };
            }
            return supervisorBaseRpc(name, args);
          };
        }
    
    }
  }, { configureOwnerWorkflow, configureSupervisorWorkspace, configureSupervisorScopeScenario });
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
  await page.locator("#monitorSessionSelect").selectOption("00000000-0000-4000-8000-000000000141");
  await page.locator('[data-tab="team"]').click();
  const firstOptions = await page.locator("#assignLocation option").evaluateAll(options => options.map(option => ({
    value: (option as HTMLOptionElement).value, label: (option as HTMLOptionElement).textContent || "",
  })));
  expect(firstOptions.map(option => option.value)).toEqual([
    "", "00000000-0000-4000-8000-000000000185", "00000000-0000-4000-8000-000000000186",
  ]);
  expect(firstOptions.some(option => option.label.includes("فرع خارج النطاق") || option.label.includes("رف خارج النطاق"))).toBe(false);
  await expect(page.locator("#assignLocationScopeHint")).toContainText("ماركت QA");
  await page.locator("#monitorSessionSelect").selectOption("QA_SCOPE_SESSION_2");
  await expect(page.locator("#teamSessionStatus")).toContainText("مخططة");
  const secondOptions = await page.locator("#assignLocation option").evaluateAll(options => options.map(option => ({
    value: (option as HTMLOptionElement).value, label: (option as HTMLOptionElement).textContent || "",
  })));
  expect(secondOptions.map(option => option.value)).toEqual(["", "QA_SCOPE_SITE_2", "QA_SCOPE_SHELF_2"]);
  expect(secondOptions.some(option => option.label.includes("ماركت QA") || option.label.includes("رف خارج النطاق"))).toBe(false);
  await expect(page.locator("#assignLocationScopeHint")).toContainText("مخزن العملية الثانية");
  await page.locator("#monitorSessionSelect").selectOption("QA_SCOPE_SESSION_LEGACY");
  const legacyOptions = await page.locator("#assignLocation option").evaluateAll(options => options.map(option => (option as HTMLOptionElement).value));
  expect(legacyOptions).toContain("00000000-0000-4000-8000-000000000187");
  expect(legacyOptions).toContain("00000000-0000-4000-8000-000000000188");
  await expect(page.locator("#assignLocationScopeHint")).toContainText("عملية قديمة بلا موقع محدد");
  await expect(page.locator("#assignMember")).toBeEnabled();
  await expect(page.locator("#assignLocation")).toBeEnabled();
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
  await expect(page.locator("#selectedOperationSummary")).toContainText("لا توجد عملية محددة.");
  await expect(page.locator("#monitorSessionSelect")).toHaveValue("");
  await expect(page.locator("#todayOperations [data-open-session]")).toHaveCount(1);
  await page.locator("#todayOperations [data-open-session]").click();
  await expect(page.locator("#selectedOperationSummary")).toContainText("QA Supervisor Session");

  await page.locator('[data-tab="operations"]').click();
  await expect(page.locator("#operationsList [data-open-session]")).toHaveCount(1);

  await page.locator('[data-tab="team"]').click();
  await expect(page.locator("#assignmentList [data-rotate-assignment]")).toBeVisible();
  await page.locator("#assignmentList [data-rotate-assignment]").click();
  await page.locator("#replacementMember").selectOption("00000000-0000-4000-8000-000000000194");
  await page.locator("#confirmRotation").click();
  await expect(page.locator("#assignmentList")).toContainText("راحة");
  await expect(page.locator("#assignmentList")).toContainText("مسندة");
  await page.locator("#assignmentList [data-resume-assignment]").click();
  await expect(page.locator("#assignmentList")).toContainText("مسندة");
  await page.locator("#assignmentList [data-rotate-assignment]").first().click();
  await page.locator("#pauseOnly").click();
  await expect(page.locator("#assignmentList")).toContainText("راحة");
  const rotationState = await page.evaluate(() => ({
    calls: (window as any).__supervisorRotationCalls,
    assignments: (window as any).__countflowImportMock.tables.count_assignments,
    entries: (window as any).__countflowImportMock.tables.count_entries,
  }));
  expect(rotationState.calls.map((x: any) => x.args.p_action)).toEqual(["replace", "resume", "pause"]);
  expect(rotationState.calls.every((x: any) => x.args.p_session_id === "00000000-0000-4000-8000-000000000141")).toBe(true);
  expect(rotationState.assignments).toHaveLength(2);
  expect(rotationState.entries).toHaveLength(1);
  expect(rotationState.entries[0].id).toBe("QA_ENTRY_KEEP_1");

  await page.locator('[data-tab="kpis"]').click();
  await expect(page.locator("#kpiSummary .kpi-card")).toHaveCount(8);
  await expect(page.locator("#memberKpiTable")).toContainText("علي العداد");
  await expect(page.locator("#memberKpiTable")).toContainText("سارة البديلة");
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

async function installMockNoMembershipApp(page: Page, membershipMode: "none" | "error" | "transient-error" = "none", accountRoleAccess = false) {
  await page.route("**/supabase-js@2", route => route.fulfill({
    status: 200,
    contentType: "application/javascript",
    body: "window.supabase={createClient:function(){return window.__countflowNoMembershipDb;}};",
  }));
  await page.route("**/countflow-sw.js", route => route.abort());
  await page.addInitScript((options: { membershipMode: "none" | "error" | "transient-error"; accountRoleAccess: boolean }) => {
    const { membershipMode, accountRoleAccess } = options;
    const user = {
      id: "qa-no-membership-user",
      email: "qa.unlinked@example.invalid",
      email_confirmed_at: "2026-01-01T00:00:00.000Z",
      app_metadata: {}, user_metadata: {},
    };
    let authSession: any = null;
    const state = { signOutCount: 0, sessionActive: false, membershipCalls: [] as string[], accountRoleCalls: [] as string[] };
    const query = () => {
      const builder: any = {};
      for (const method of [
        "select", "insert", "upsert", "update", "delete", "eq", "neq", "gt", "gte",
        "lt", "lte", "is", "in", "not", "or", "filter", "order", "range", "limit",
        "match", "contains", "overlaps", "textSearch",
      ]) builder[method] = () => builder;
      builder.maybeSingle = async () => ({ data: null, error: null });
      builder.single = async () => ({ data: null, error: null });
      builder.then = (resolve: any, reject: any) => Promise.resolve({ data: [], error: null, count: 0 }).then(resolve, reject);
      return builder;
    };
    const db: any = {
      auth: {
        getSession: async () => ({ data: { session: authSession }, error: null }),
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
  }, { membershipMode, accountRoleAccess });
}

async function installMockCounterSession(page: Page, seedEntries = 0, membershipMode: "active" | "none" = "active", assignmentMode: "assigned" | "none" | "hierarchical" = "assigned", projectVisibility: "visible" | "hidden" = "visible", sessionStatus: "active" | "planned" = "active") {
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
  await page.addInitScript((options: { seedEntries: number; membershipMode: "active" | "none"; assignmentMode: "assigned" | "none" | "hierarchical"; projectVisibility: "visible" | "hidden"; sessionStatus: "active" | "planned" }) => {
    const seedEntries = options.seedEntries;
    const membershipMode = options.membershipMode;
    const assignmentMode = options.assignmentMode;
    const projectVisibility = options.projectVisibility;
    const sessionStatus = options.sessionStatus;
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
      count_locations: [site, location, secondLocation], count_products: [product, secondProduct], count_entries: [],
      count_assignments: assignmentMode === "assigned" ? [
        { id: "qa-assignment-a", project_id: project.id, session_id: session.id, member_id: member.id, location_id: location.id, status: "assigned" },
        { id: "qa-assignment-b", project_id: project.id, session_id: session.id, member_id: member.id, location_id: secondLocation.id, status: "assigned" },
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
      : {has_assignments:true,all_locations:false,location_ids:[location.id,secondLocation.id]};
    if(assignmentMode==="hierarchical"){
      const assignedDepartment={id:"qa-counter-department",project_id:project.id,parent_id:site.id,location_type:"department",code:"QA_DEPT_ASSIGNED",name:"القسم المسند",sort_order:1};
      const assignedShelf={id:"qa-counter-assigned-shelf",project_id:project.id,parent_id:assignedDepartment.id,location_type:"shelf",code:"QA_SHELF_ASSIGNED",name:"رف داخل القسم المسند",sort_order:1};
      const siblingDepartment={id:"qa-counter-sibling-department",project_id:project.id,parent_id:site.id,location_type:"department",code:"QA_DEPT_SIBLING",name:"قسم غير مسند",sort_order:2};
      const siblingShelf={id:"qa-counter-sibling-shelf",project_id:project.id,parent_id:siblingDepartment.id,location_type:"shelf",code:"QA_SHELF_SIBLING",name:"رف خارج الإسناد",sort_order:1};
      session.site_location_id=site.id;
      tables.count_locations=[site,assignedDepartment,assignedShelf,siblingDepartment,siblingShelf];
      tables.count_assignments=[{id:"qa-counter-parent-assignment",project_id:project.id,session_id:session.id,member_id:member.id,location_id:assignedDepartment.id,status:"assigned"}];
      assignmentScope={has_assignments:true,all_locations:false,location_ids:[assignedDepartment.id]};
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
      const run = () => {
        queryCalls.push({ table, filters: filters.map(filter => ({ ...filter })), limit });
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
      for (const method of ["insert", "upsert", "update", "delete"]) builder[method] = () => builder;
      builder.eq = (column: string, value: any) => { filters.push({ column, op: "eq", value }); return builder; };
      builder.neq = (column: string, value: any) => { filters.push({ column, op: "neq", value }); return builder; };
      builder.in = (column: string, value: any[]) => { filters.push({ column, op: "in", value }); return builder; };
      builder.contains = (column: string, value: any[]) => { filters.push({ column, op: "contains", value }); return builder; };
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
        if (name === "count_touch_presence") return { data: { ok: true, session_status: "active", device_status: "active" }, error: null };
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
        if (name === "count_record_entry") {
          const item = tables.count_products.find((candidate: any) => candidate.id === args.p_product_id);
          const factor = args.p_unit === item?.base_unit ? 1 : Number(item?.units?.find((unit: any) => unit.name === args.p_unit)?.factor_to_base);
          const entry = {
            id: "qa-counter-entry-" + (tables.count_entries.length + 1),
            project_id: project.id, session_id: session.id, member_id: member.id,
            product_id: args.p_product_id, location_id: args.p_location_id,
            quantity: Number(args.p_quantity), unit: args.p_unit, unit_factor_to_base: factor,
            base_quantity: Number(args.p_quantity) * factor, scan_code: args.p_scan_code,
            counted_at: new Date().toISOString(),
          };
          tables.count_entries.push(entry);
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
  }, { seedEntries, membershipMode, assignmentMode, projectVisibility, sessionStatus });
}

async function selectCounterSiteAndShelf(page: Page, shelfCode = "QA_LOC_A1") {
  const shelfId = shelfCode === "QA_LOC_A2" ? "qa-counter-location-2" : "qa-counter-location";
  await page.locator("#unifiedBarcode").fill("QA_SITE_MAIN");
  await page.locator("#unifiedBarcode").press("Enter");

  await expect(page.locator("#counterSite")).toHaveValue("qa-counter-site");
  await expect(page.locator("#unifiedBarcode")).toHaveAttribute("placeholder", "امسح باركود الرف");
  await page.locator("#unifiedBarcode").fill(shelfCode);
  await page.locator("#unifiedBarcode").press("Enter");
  await expect(page.locator("#location")).toHaveValue(shelfId);
  await expect(page.locator("#unifiedBarcode")).toHaveAttribute("placeholder", "امسح باركود الصنف");
}

test("Counter preserves an authenticated session and explains how to obtain a project membership", async ({ page }) => {
  await installMockCounterSession(page, 0, "none");
  await page.goto("/countflow.html");
  await page.locator("#email").fill("qa.counter@example.invalid");
  await page.locator("#password").fill("qa-counter-password");
  await page.locator("#loginBtn").click();

  await expect(page.locator("#login")).toBeVisible();
  await expect(page.locator("#loginError")).toContainText("غير مرتبط بعضوية نشطة");
  await expect(page.locator("#loginLogoutBtn")).toBeVisible();
  const state = await page.evaluate(() => (window as any).__countflowMockAuthState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
});

test("Supervisor recovers from a transient membership lookup failure using the existing authenticated session", async ({ page }) => {
  await installMockNoMembershipApp(page, "transient-error");
  await page.goto("/Countflow-supervisor.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginBtn").click();
  await expect(page.locator("#loginError")).toContainText("تعذر التحقق من عضوية المشرف");
  await expect(page.locator("#loginLogoutBtn")).toBeVisible();
  await page.locator("#loginBtn").click();
  await expect(page.locator("#login")).toBeHidden();
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.membershipCalls).toHaveLength(2);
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

test("Supervisor does not sign out an account that has not been linked to an active project membership", async ({ page }) => {
  await installMockNoMembershipApp(page);
  await page.goto("/Countflow-supervisor.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginBtn").click();

  await expect(page.locator("#login")).toBeVisible();
  await expect(page.locator("#loginError")).toContainText("لا يملك عضوية مشرف جرد نشطة");
  await expect(page.locator("#loginLogoutBtn")).toBeVisible();
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
  expect(state.membershipCalls).toEqual(["count_my_project_app_memberships"]);
});

test("Supervisor account-level role opens a restricted shell without exposing unassigned project data", async ({ page }) => {
  await installMockNoMembershipApp(page, "none", true);
  await page.goto("/Countflow-supervisor.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginBtn").click();

  await expect(page.locator("#login")).toBeHidden();
  await expect(page.locator("#app")).toBeVisible();
  await expect(page.locator("#supervisorNoMembership")).toBeVisible();
  await expect(page.locator("#supervisorNoMembership")).toContainText("لم يتم ربطه بعضوية نشطة");
  await expect(page.locator("#tabBtn-today")).toBeHidden();
  await expect(page.locator("#projectSelect")).toBeHidden();
  await expect(page.locator("#logout")).toBeVisible();

  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
  expect(state.membershipCalls).toEqual(["count_my_project_app_memberships"]);
  expect(state.accountRoleCalls).toEqual(["count_my_account_app_role"]);
});

test("Monitoring app keeps the session and explains the required membership instead of silently signing out", async ({ page }) => {
  await installMockNoMembershipApp(page);
  await page.goto("/countflow-control.html");
  await page.locator("#email").fill("qa.unlinked@example.invalid");
  await page.locator("#password").fill("qa-unlinked-password");
  await page.locator("#loginButton").click();

  await expect(page.locator("#loginPanel")).toBeHidden();
  await expect(page.locator("#noAccessPanel")).toBeVisible();
  await expect(page.locator("#noAccessMessage")).toContainText("غير مرتبط بعضوية مشروع نشطة");
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
  expect(state.membershipCalls).toEqual(["count_my_project_app_memberships"]);
  await page.locator("#noAccessLogout").click();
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

  await expect(page.locator("#loginPanel")).toBeVisible();
  await expect(page.locator("#loginError")).toContainText("تعذر تحميل البيانات");
  await expect(page.locator("#loginLogout")).toBeVisible();
  const state = await page.evaluate(() => (window as any).__countflowNoMembershipState);
  expect(state.sessionActive).toBe(true);
  expect(state.signOutCount).toBe(0);
  expect(state.membershipCalls).toEqual(["count_my_project_app_memberships"]);
  await page.locator("#loginLogout").click();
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
    await expect(page.locator("#todayEmpty")).toContainText("لا توجد عمليات جرد مسندة إليك حالياً");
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

  test("planned assigned operation appears but does not load locations, touch presence, or enable counting", async ({ page }) => {
    await installMockCounterSession(page, 0, "active", "assigned", "visible", "planned");
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterLoggedIn(page);
    await expect(page.locator("#todayView")).toBeVisible();
    const plannedCard = page.locator('#todaySections [data-session-id="qa-counter-session"]');
    await expect(plannedCard).toContainText("مجدولة");
    await expect(plannedCard.locator("button[data-open-session]")).toBeDisabled();
    await expect(plannedCard).toContainText("QA Counter Session");
    await expect(page.locator("#counterWorkbench")).toBeHidden();
    const mock = await page.evaluate(() => ({
      reads: (window as any).__countflowMockQueryCalls,
      calls: (window as any).__countflowMockCalls,
    }));
    expect(mock.reads.some((query: any) => query.table === "count_projects")).toBe(false);
    expect(mock.reads.some((query: any) => ["count_locations", "count_entries", "count_products", "count_recount_tasks"].includes(query.table))).toBe(false);
    expect(mock.calls.some((call: any) => ["count_touch_presence", "count_get_assignment_scope", "count_get_counter_cart_page", "count_report_device_queue"].includes(call.name))).toBe(false);
  });

  test("Today shows every assigned operation separately and opens only the selected active operation", async ({ page }) => {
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
      const future = { ...base, id: "qa-tomorrow-planned", name: "QA Tomorrow Must Not Be Today", status: "planned", started_at: null, planned_start_at: isoTomorrow, schedule_timezone: "Africa/Cairo", operation_code: "QA-TOMORROW" };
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
    await expect(page.locator("#todaySections")).not.toContainText("QA Tomorrow Must Not Be Today");
    const todayCard = page.locator('#todaySections [data-session-id="qa-counter-session"]');
    await expect(todayCard).toContainText("QA Active Today");
    await expect(page.locator('#todaySections [data-session-id="qa-today-planned"] button[data-open-session]')).toBeDisabled();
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
    const cameraButton = page.locator("#cameraBtn");
    await expect(cameraButton).toHaveAttribute("aria-label", /كاميرا الباركود/);
    await expect(cameraButton).toHaveText("");
    await expect(cameraButton.locator("i.fa-camera")).toHaveCount(1);
    await page.locator("#shelf-camera-container").locator("xpath=..").locator("summary").click();
    const shelfCamera = page.locator("#shelf-camera-button");
    await expect(shelfCamera).toHaveAttribute("aria-label", "التقاط صورة للرف");
    await expect(shelfCamera).toHaveText("");
    await expect(shelfCamera.locator("i.fa-camera")).toHaveCount(1);
    expect(pageErrors).toEqual([]);
  });


  test("Counter enforces Location → Shelf → Item and explicit shelf/location resets", async ({ page }) => {
    await installMockCounterSession(page);
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();
    await expectCounterToday(page);
    await page.locator('#todaySections [data-session-id="qa-counter-session"] button[data-open-session]').click();
    await expect(page.locator("#counterWorkbench")).toBeVisible();
    await expect(page.locator("#unifiedBarcode")).toHaveAttribute("placeholder", "امسح باركود الموقع");
    await expect(page.locator("#locationScanState")).toContainText("امسح باركود الموقع");
    await expect(page.locator("#finishShelfBtn")).toBeHidden();
    await expect(page.locator("#changeLocationBtn")).toBeHidden();

    await page.locator("#unifiedBarcode").fill("QA_LOC_A1");
    await page.locator("#unifiedBarcode").press("Enter");
    await expect(page.locator(".swal2-popup")).toBeVisible();
    await expect(page.locator(".swal2-html-container")).toContainText("Please select a location first.");
    await page.locator(".swal2-confirm").click();
    await expect(page.locator("#counterSite")).toHaveValue("");
    await expect(page.locator("#location")).toHaveValue("");

    await page.locator("#unifiedBarcode").fill("QA_EAN_001");
    await page.locator("#unifiedBarcode").press("Enter");
    await expect(page.locator(".swal2-popup")).toBeVisible();
    await expect(page.locator(".swal2-html-container")).toContainText("Please select a location first.");
    await page.locator(".swal2-confirm").click();
    await expect(page.locator("#productInfo")).toBeHidden();

    await page.locator("#unifiedBarcode").fill("QA_SITE_MAIN");
    await page.locator("#unifiedBarcode").press("Enter");
    await expect(page.locator("#counterSite")).toHaveValue("qa-counter-site");
    await expect(page.locator("#unifiedBarcode")).toHaveAttribute("placeholder", "امسح باركود الرف");
    await expect(page.locator("#changeLocationBtn")).toBeVisible();

    await page.locator("#unifiedBarcode").fill("QA_CASE_12");
    await page.locator("#unifiedBarcode").press("Enter");
    await expect(page.locator(".swal2-popup")).toBeVisible();
    await expect(page.locator(".swal2-html-container")).toContainText("Please scan a shelf barcode first.");
    await page.locator(".swal2-confirm").click();
    await expect(page.locator("#productInfo")).toBeHidden();

    await page.locator("#unifiedBarcode").fill("QA_LOC_A1");
    await page.locator("#unifiedBarcode").press("Enter");
    await expect(page.locator("#location")).toHaveValue("qa-counter-location");
    await expect(page.locator("#unifiedBarcode")).toHaveAttribute("placeholder", "امسح باركود الصنف");
    await expect(page.locator("#finishShelfBtn")).toBeVisible();

    await page.locator("#unifiedBarcode").fill("QA_EAN_001");
    await page.locator("#unifiedBarcode").press("Enter");
    await expect(page.locator("#productInfo")).toBeVisible();
    await expect(page.locator("#productName")).toHaveText("QA Test Item");
    await expect(page.locator("#finishShelfBtn")).toBeDisabled();
    await expect(page.locator("#changeLocationBtn")).toBeDisabled();
    expect(await page.evaluate(() => (window as any).__countflowMockTables.count_entries.length)).toBe(0);

    await page.locator("details.counter-session-controls > summary").click();
    await page.locator("#clearCounterDraftBtn").click();
    await expect(page.locator(".swal2-popup")).toBeVisible();
    await page.locator(".swal2-confirm").click();
    await expect(page.locator("#productInfo")).toBeHidden();
    await page.locator("#finishShelfBtn").click();
    await expect(page.locator("#unifiedBarcode")).toHaveAttribute("placeholder", "امسح باركود الرف");
    await page.locator("#unifiedBarcode").fill("QA_LOC_A2");
    await page.locator("#unifiedBarcode").press("Enter");
    await expect(page.locator("#location")).toHaveValue("qa-counter-location-2");
    await page.locator("#changeLocationBtn").click();
    await expect(page.locator("#counterSite")).toHaveValue("");
    await expect(page.locator("#location")).toHaveValue("");
    await expect(page.locator("#unifiedBarcode")).toHaveAttribute("placeholder", "امسح باركود الموقع");
    expect(await page.evaluate(() => (window as any).__countflowMockTables.count_entries.length)).toBe(0);
  });

  test("Counter loads descendant shelves for a department assignment without exposing sibling shelves", async ({ page }) => {
    await installMockCounterSession(page,0,"active","hierarchical");
    await page.goto("/countflow.html");
    await page.locator("#email").fill("qa.counter@example.invalid");
    await page.locator("#password").fill("qa-counter-password");
    await page.locator("#loginBtn").click();

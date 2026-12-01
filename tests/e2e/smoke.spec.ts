import { test, expect, type Page } from "@playwright/test";

const ownerEmail = process.env.COUNTFLOW_OWNER_EMAIL || "";
const ownerPassword = process.env.COUNTFLOW_OWNER_PASSWORD || "";
const supervisorEmail = process.env.COUNTFLOW_SUPERVISOR_EMAIL || "";
const supervisorPassword = process.env.COUNTFLOW_SUPERVISOR_PASSWORD || "";
const counterEmail = process.env.COUNTFLOW_COUNTER_EMAIL || "";
const counterPassword = process.env.COUNTFLOW_COUNTER_PASSWORD || "";
const baseUrl = process.env.COUNTFLOW_BASE_URL || "";


async function installMockOwnerSession(page: Page) {
  await page.route("**/supabase-js@2", route => route.fulfill({
    status: 200,
    contentType: "application/javascript",
    body: "window.supabase={createClient:function(){return window.__countflowMockDb;}};",
  }));
  await page.addInitScript(() => {
    const user = {
      id: "00000000-0000-4000-8000-000000000001",
      email: "owner@rawaea.com",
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
    const mockDb: any = {
      auth: {
        getSession: async () => ({ data: { session: { access_token: "mock-owner-session", user } }, error: null }),
        getUser: async () => ({ data: { user }, error: null }),
        onAuthStateChange: () => ({ data: { subscription: { unsubscribe() {} } } }),
        signOut: async () => ({ error: null }),
      },
      from: () => query(),
      rpc: async () => ({ data: [], error: null }),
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
  });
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
    await expect(page.locator("#tab-live")).toBeVisible();
    await expect(page.locator("[data-tab]")).toHaveCount(2);
    await expect(page.locator('[data-tab="team"]')).toBeVisible();
  });
});

test.describe("CountFlow counter", () => {
  test("authenticates and loads the field-counting workspace", async ({ page }) => {
    requireEnv(baseUrl, counterEmail, counterPassword);
    await page.goto("/countflow.html");
    await page.locator("#email").fill(counterEmail);
    await page.locator("#password").fill(counterPassword);
    await page.locator("#loginBtn").click();

    await expect(page.locator("#login")).toBeHidden({ timeout: 20000 });
    await expect(page.locator("#logoutBtn")).toBeVisible();
    await expect(page.locator("#tab-count")).toBeVisible();
    await expect(page.locator("#barcode")).toBeVisible();
    await expect(page.locator("#location")).toBeVisible();
    await expect(page.locator("#quantity")).toBeVisible();
  });

  test("location barcode selection and repeated same-product scan increment quantity without saving", async ({ page }) => {
    const locationCode = process.env.COUNTFLOW_TEST_LOCATION_CODE || "";
    const productBarcode = process.env.COUNTFLOW_TEST_PRODUCT_BARCODE || "";
    requireEnv(baseUrl, counterEmail, counterPassword, locationCode, productBarcode);

    await page.goto("/countflow.html");
    await page.locator("#email").fill(counterEmail);
    await page.locator("#password").fill(counterPassword);
    await page.locator("#loginBtn").click();
    await expect(page.locator("#login")).toBeHidden({ timeout: 20000 });

    await page.locator("#barcode").fill(locationCode);
    await page.locator("#barcode").press("Enter");
    await expect(page.locator("#location")).not.toHaveValue("");

    await page.locator("#barcode").fill(productBarcode);
    await page.locator("#barcode").press("Enter");
    await expect(page.locator("#quantity")).toHaveValue("1");
    await page.locator("#barcode").fill(productBarcode);
    await page.locator("#barcode").press("Enter");
    await expect(page.locator("#quantity")).toHaveValue("2");

    // Deliberately do not click Save: this test is read-only against CountFlow data.
  });
});



test("admin five-domain navigation works end to end with an isolated Owner session", async ({ page }) => {
  test.setTimeout(60000);
  await installMockOwnerSession(page);
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });

  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await expect(page.locator(".side .nav[data-tab]")).toHaveCount(5);
  await expect(page.locator(".side .nav-sub[data-subtab]")).toHaveCount(5);
  for (const tab of ["overview", "clients", "operations", "products", "members"]) {
    await page.locator('.side .nav[data-tab="' + tab + '"]').click();
    await expect(page.locator("#tab-" + tab)).toBeVisible();
    await expect(page.locator('.side .nav[data-tab="' + tab + '"]')).toHaveAttribute("aria-current", "page");
  }
  for (const tab of ["locations", "teams", "roles", "audit", "license"]) {
    await page.locator('.side .nav-sub[data-subtab="' + tab + '"]').click();
    await expect(page.locator("#tab-" + tab)).toBeVisible();
    await expect(page.locator('.side .nav-sub[data-subtab="' + tab + '"]')).toHaveAttribute("aria-current", "page");
  }
  await page.locator("#sideToggle").click();
  await expect(page.locator(".layout")).toHaveClass(/cf-sidebar-collapsed/);
  for (const tab of ["locations", "teams", "roles", "audit", "license"]) {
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
});

test("authenticated Owner sees exactly five primary domains and contextual destinations", async ({ page }) => {
  test.skip(!ownerEmail || !ownerPassword, "Owner acceptance requires protected COUNTFLOW_OWNER_EMAIL and COUNTFLOW_OWNER_PASSWORD CI secrets.");
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html");
  await page.locator("#email").fill(ownerEmail);
  await page.locator("#password").fill(ownerPassword);
  await page.locator("#loginForm button[type=submit]").click();
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await expect(page.locator(".side .nav[data-tab]")).toHaveCount(5);
  for (const tab of ["locations", "teams", "roles", "audit", "license"]) {
    await page.locator('.side .nav-sub[data-subtab="' + tab + '"]').click();
    await expect(page.locator("#tab-" + tab)).toBeVisible();
  }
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
  await expect(page.locator("#email")).toHaveValue("owner@rawaea.com");
  await expect(page.locator("#password")).toBeVisible();
  await expect(page.locator("#loginForm button[type=submit]")).toContainText("دخول آمن");
});


test("admin operation workspace renders site selection, progress, recent scans, and team KPI surfaces", async ({ page }) => {
  await installMockOwnerSession(page);
  const origin = baseUrl || "https://rawaea-app-countflow.pages.dev";
  await page.goto(origin + "/countflow-admin.html", { waitUntil: "domcontentloaded" });
  await expect(page.locator("#appView")).toBeVisible({ timeout: 30000 });
  await page.locator('.side .nav[data-tab="operations"]').click();
  await expect(page.locator("#tab-operations")).toBeVisible();
  for (const id of [
    "taskClient", "taskBranchName", "taskBranchOptions", "taskSiteLocation",
    "operationProgressBar", "operationRecentEntries", "operationEntryLedger", "operationEntryTable", "operationEntriesPrev", "operationEntriesNext", "operationTeamKpiModal",
    "operationTeamKpiTable",
  ]) {
    await expect(page.locator("#" + id)).toHaveCount(1);
  }
  await expect(page.locator("#taskSiteLocation")).toBeDisabled();
  await expect(page.locator("#operationDetail")).toBeHidden();
  await expect(page.locator("#operationTeamKpiModal")).toBeHidden();
});

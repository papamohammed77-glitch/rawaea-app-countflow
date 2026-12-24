# CountFlow Architectural Status Report

**Audit date:** 2026-12-13 (Africa/Cairo)  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch / source baseline:** `main` / `19f6c871cf568f9cd2ae311ccb0740400b963bcb`  
**Database:** Supabase `rawaea-staging` (`hfzznsiprnwkpayskzhu`)  
**Investigation mode:** Read-only source inspection and SELECT-only SQL. No application source, schema, policy, data, or runtime configuration was modified.

## 1. Expected Balances (الأرصدة الافتراضية)

**Finding — DATABASE VERIFIED:** The per-operation expected-balance snapshot is stored in the dedicated table `public.count_expected_balances`. It is not stored as a numeric field in `count_sessions`.

The live schema returned these columns for `count_expected_balances`:

| Column | Type | Nullable | Meaning established by schema / code |
|---|---|---:|---|
| `id` | uuid | No | Row identity |
| `project_id` | uuid | No | Engagement/project scope |
| `session_id` | uuid | No | Specific count operation |
| `product_id` | uuid | No | Project product |
| `location_id` | uuid | Yes | Location scope |
| `expected_quantity` | numeric | Yes | Expected/book quantity |
| `unit` | text | No | Unit stored with this expected balance |
| `source_batch_id` | uuid | Yes | Import batch reference |
| `snapshot_at` | timestamptz | No | Snapshot timestamp |
| `created_at` | timestamptz | No | Creation timestamp |
| `updated_at` | timestamptz | No | Last update timestamp |

The composite foreign keys enforce matching project scope for the session, product, and location. The live database identifies `count_expected_session_project_fk` as `(session_id, project_id) → count_sessions(id, project_id)`, `count_expected_product_project_fk` as `(product_id, project_id) → count_products(id, project_id)`, and `count_expected_location_project_fk` as `(location_id, project_id) → count_locations(id, project_id)`. The migration `database/migrations/20261119193620_countflow_expected_balance_snapshot_guard_v1.sql` additionally checks that the expected unit equals the product base unit and locks balance changes after the first count entry or after a reconciliation run.

**Important similarly named fields — do not conflate them:**

- `count_products.expected_qty` also exists as a nullable numeric column. It is a product-row field, not the current Counter RPC's session/product/location lookup.
- `count_sessions.show_expected_quantity` is a NOT NULL boolean (default false); it is a display/disclosure flag, not the expected quantity.
- `count_import_rows.expected_quantity` exists in the import-row schema.
- Reconciliation output tables also expose `expected_quantity`, alongside counted and variance values. The Control UI reads the calculated `count_control_reconciliation_lines` rows.

**Proof — read-only schema query:**

```sql
SELECT table_name, ordinal_position, column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema='public'
  AND table_name IN ('count_expected_balances','count_products','count_sessions','count_entries')
ORDER BY table_name, ordinal_position;
```

**Proof — actual Counter read path:** The migration `database/migrations/20261205024911_countflow_counter_expected_balance_private_rpc_v2.sql` defines `public.count_get_counter_expected_balance(...)`. Its private implementation returns:

```sql
SELECT b.expected_quantity, b.unit
FROM public.count_expected_balances AS b
WHERE b.session_id = p_session_id
  AND b.project_id = v_project_id
  AND b.product_id = p_product_id
  AND b.location_id = p_location_id
LIMIT 1;
```

Before returning the value, that implementation requires an authenticated user, an active session, `show_expected_quantity = true`, an active counter membership with `count.entry.create`, an active registered device, an active project product, a valid project location, and an assignment covering that location (when assignments exist). The earlier migration `20261203170920_countflow_counter_expected_balance_scoped_read_v1.sql` contains the original scoped RPC contract.

**Current live row counts — DATABASE VERIFIED:** `count_expected_balances = 0`, `count_sessions = 0`, and `count_entries = 0` at the time of this audit. This is a schema/implementation finding; no current expected-balance records were available to inspect.

```sql
SELECT 'count_expected_balances' AS table_name, count(*)::bigint AS rows FROM public.count_expected_balances
UNION ALL SELECT 'count_entries', count(*)::bigint FROM public.count_entries
UNION ALL SELECT 'count_sessions', count(*)::bigint FROM public.count_sessions;
```

## 2. Supervisor App (`Countflow-supervisor.html`)

**Finding — CODE VERIFIED:** The live file exists on `main`, is 750 lines, and has blob SHA `cfd222cb64d5115f6a874598a667fb4b38770fa9`.

The Supervisor top-level navigation contains **four** tabs (not three):

| Tab ID / data-tab | Arabic label | Main content |
|---|---|---|
| `tab-today` / `today` | اليوم | Today's operations, selected operation summary, live heartbeat, session progress, approved-location coverage heatmap, shelf photos, unresolved field records, latest count events, team/device pulse, alerts |
| `tab-operations` / `operations` | العمليات | Searchable operation register and status filter |
| `tab-team` / `team` | الفريق | Team in the selected operation, member assignment to an operation/location, and member list |
| `tab-kpis` / `kpis` | مؤشرات الأداء | Operation KPIs and member performance table |

The primary live dashboard therefore groups into: (1) operation status and coverage, (2) team/assignment management, and (3) operation history and performance.

**Does it display variances? — YES, as an aggregated location-level indicator; NOT as a detailed item reconciliation table.**

- The latest count-events table (HTML line 59) displays the absolute recorded `الكمية` and `الوحدة`; it has no expected-quantity or variance columns.
- The location heatmap renderer (JavaScript around line 609) displays `فرق: Number(r.variance_quantity)` for each location, in addition to counted/expected positions and coverage percentage. This is an aggregate `variance_quantity` per location returned by `count_session_heatmap`.
- The alert-type label map (line 107) also recognizes `recount_variance` as `فرق في إعادة العد`.
- The Supervisor does not render the detailed SKU/product × location expected/count/variance/variance-percent grid. That detailed reconciliation grid exists in the separate Control app (see section 3).

**Source proof:**

```html
<!-- Countflow-supervisor.html, line 43 -->
<button id="tabBtn-today" data-tab="today">اليوم</button>
<button id="tabBtn-operations" data-tab="operations">العمليات</button>
<button id="tabBtn-team" data-tab="team">الفريق</button>
<button id="tabBtn-kpis" data-tab="kpis">مؤشرات الأداء</button>
```

```js
// Countflow-supervisor.html, renderHeatmap() around line 609
'فرق: ' + Number(r.variance_quantity || 0).toLocaleString('ar-EG')
```

## 3. Observer / Monitor App (تطبيق المراقب)

**Finding — CODE VERIFIED:** A separate monitoring application exists: `countflow-control.html`. Its document title is `CountFlow Control — المراقب والمراجع` (line 5), and its login/screen labels identify it as the Observer / Reviewer application.

It is **not** an Admin tab with `data-tab="control"`. The Admin page's current main `data-tab` values are exactly:

```text
overview, clients, operations, products, roles, members
```

The Admin source contains no `data-tab="control"` and no `id="tab-control"`. Instead, it exposes the separate Control page through an external link:

```html
<!-- countflow-admin.html, line 409 -->
<a id="monitoringAppLink" href="./countflow-control.html">فتح شاشة المراقبة ←</a>
```

A second link to the same file is present in the relevant Admin navigation/content area (around line 507). The Admin also hides/shows the monitoring link according to `app.monitoring.access` (around line 1034).

The separate Control app:
- checks the active project membership for `app.monitoring.access` (JavaScript around line 109);
- displays operation selection, live count-event synchronization, field records requiring completion, reconciliation results, team status, and alerts (HTML lines 34–83);
- subscribes to private broadcast channels for refresh and retains a 15-second polling fallback when a session is selected (JavaScript around lines 102–105 and 156).

**Variance capability in Control:** The Control page reads `count_control_reconciliation_runs` and `count_control_reconciliation_lines`. Its line table explicitly displays `expected_quantity`, `counted_quantity`, `variance_quantity`, and `variance_percent` (JavaScript around lines 229–263). This is the detailed expected-vs-counted view not rendered as a line-item reconciliation table in the Supervisor.

## 4. Session & Entry Relationships

**Finding — DATABASE VERIFIED:** `public.count_entries` stores both relationship columns as required, non-null UUIDs:

- `session_id uuid NOT NULL` — directly references `public.count_sessions(id)` through FK `count_entries_session_id_fkey`; the live FK definition includes `ON DELETE CASCADE`.
- `member_id uuid NOT NULL` — directly references `public.count_members(id)` through FK `count_entries_member_id_fkey`.

The counter's Auth identity is related **indirectly**, not through a direct `count_entries.user_id` column: `count_entries.member_id → count_members.id`, and `count_members.user_id → auth.users.id` through FK `count_members_user_id_fkey`. The membership table also carries `project_id`, `status`, and `role_id`.

**Proof — live FK definitions:**

```sql
SELECT conrelid::regclass::text AS source_table,
       conname,
       pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE contype='f'
  AND conrelid IN (
    'public.count_entries'::regclass,
    'public.count_members'::regclass
  )
ORDER BY conrelid::regclass::text, conname;
```

Relevant returned definitions:

```text
count_entries_session_id_fkey:
  FOREIGN KEY (session_id) REFERENCES count_sessions(id) ON DELETE CASCADE

count_entries_member_id_fkey:
  FOREIGN KEY (member_id) REFERENCES count_members(id)

count_members_user_id_fkey:
  FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
```

The live column metadata also confirms `count_entries.session_id` and `count_entries.member_id` are both `NOT NULL`.

## 5. Permissions & RLS (الخصوصية)

**RLS state — DATABASE VERIFIED:** RLS is enabled on both requested tables. The live catalog query returned:

| Table | RLS enabled | FORCE RLS |
|---|---:|---:|
| `count_sessions` | true | false |
| `count_entries` | true | false |

**Live policies — exact policy names and predicates:**

| Table | Policy | Command | Predicate |
|---|---|---|---|
| `count_sessions` | `count_sessions_read` | SELECT | `USING (counting_private.can_read_count_session(id))` |
| `count_sessions` | `count_sessions_insert` | INSERT | Owner, or `created_by = auth.uid()` and project permission `operation.create` |
| `count_sessions` | `count_sessions_update` | UPDATE | Owner, or project permission `operation.manage` (both USING and WITH CHECK) |
| `count_sessions` | `count_sessions_delete` | DELETE | `counting_private.is_platform_owner()` |
| `count_entries` | `count_entries_read` | SELECT | `USING (counting_private.can_read_count_entry(project_id, member_id, session_id, location_id))` |
| `count_entries` | `count_entries_insert` | INSERT | `WITH CHECK (counting_private.can_insert_count_entry(...))` |

The complete policy evidence was retrieved with this SELECT:

```sql
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname='public'
  AND tablename IN ('count_sessions','count_entries')
ORDER BY tablename, policyname;
```

There are no UPDATE or DELETE policies on `count_entries` in the live policy result. Its current client-facing policy surface is SELECT and INSERT only.

**Can a Supervisor see sessions belonging to other Supervisors? — No per-Supervisor isolation predicate was found.**

The session SELECT policy delegates to `counting_private.can_read_count_session(id)`. The live function definition permits project-scoped reads for users with the qualifying application and project permissions; it does not filter sessions by `created_by = auth.uid()` or by a supervisor-owner column. The helper `counting_private.is_supervisor(p_project)` is project-level and returns true when the authenticated identity has `team.manage` or `operation.manage` for that project (or is the platform owner).

The entry SELECT policy delegates to `counting_private.can_read_count_entry(project_id, member_id, session_id, location_id)`. That helper permits a project supervisor (or auditor) to read the relevant project entries; otherwise, the counter path is constrained to the authenticated user's active membership and assigned location. Therefore, based on the live predicates, supervisors with the relevant project permissions can see other supervisors' operations/entries **within the same project scope**. This is not a global cross-project grant.

**Owner / Super Admin override — supported as an explicit RLS predicate, not as a PostgreSQL BYPASSRLS role.**

The live definition of `counting_private.is_platform_owner()` checks that:
1. `count_platform_settings.id = 1`;
2. `count_platform_settings.owner_user_id = auth.uid()`; and
3. the corresponding Auth user's `email_confirmed_at` is not null.

Both `can_read_count_session` and `can_read_count_entry` include an explicit `counting_private.is_platform_owner()` allow path. The `count_sessions` INSERT/UPDATE/DELETE policies also reference the platform-owner function. This is the current schema's Owner override for those policy paths.

However, the PostgreSQL role catalog confirms `authenticated.rolbypassrls = false`; the owner signs in as an authenticated application identity and does **not** acquire the PostgreSQL role attribute `BYPASSRLS`. The roles `service_role` and `postgres` have `rolbypassrls = true`, but these are database/service roles, not the Owner's normal authenticated JWT role.

The Owner override is therefore present for the explicit policy predicates, including SELECT on both requested tables, but it is not a blanket grant of every possible DML operation: `count_entries` still has no UPDATE/DELETE policy, and its INSERT predicate separately requires `count.entry.create`, an active membership, device, and assignment checks.

**Proof — role attributes:**

```sql
SELECT rolname, rolsuper, rolbypassrls, rolcanlogin
FROM pg_roles
WHERE rolname IN ('anon','authenticated','service_role','postgres','authenticator')
ORDER BY rolname;
```

Observed `rolbypassrls`: `authenticated=false`, `service_role=true`, `postgres=true`.

**Additional security finding from the public-schema metadata scan:** Supabase's table metadata advisory reported **65 public tables outside the three CountFlow target tables** with RLS disabled and described them as exposed to the `anon` and `authenticated` roles. Examples in the advisory included `companies`, `users`, `customers`, `orders`, and inventory/treasury tables. This report does not infer ownership or business scope for those co-resident tables, and no remediation was run. They require a separate, table-by-table ownership and authorization review; a blanket RLS enablement without matching policies could break legitimate access.

**Read-only boundary and handoff:** All database queries used for this report were SELECT/catalog reads. No DDL, DML, migration, policy, grant, trigger, or application source change was made. Only the two documentation files named in the task are intended to change in the reporting commit.

**Evidence classification:** CODE VERIFIED — current Admin, Supervisor, and Control source and the referenced migrations; DATABASE VERIFIED — current columns, foreign keys, RLS flags, policies, helper definitions, role attributes, and row counts; DOCUMENT ONLY — this report and the matching CURRENT_STATE checkpoint; UNKNOWN — how the application behaves for live populated sessions/memberships in a real authenticated UI run, because the three related operational tables currently returned zero rows.

**توصيات المرحلة التالية وتسليم الاستمرارية:** Keep the Owner's existing policy-level exception distinct from a true PostgreSQL `BYPASSRLS` role. Before changing the Supervisor visibility model, decide whether supervisors should be isolated per membership or retain project-wide `team.manage` / `operation.manage` visibility, then review both `can_read_count_session` and `can_read_count_entry` together. Track the 65-table RLS-disabled advisory separately and review each table's owner, grants, application consumers, and required policies before any change. No further implementation or database action was performed in this read-only task.

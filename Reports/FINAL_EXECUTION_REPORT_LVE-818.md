# FINAL EXECUTION REPORT — LVE-818
## Account-first CountFlow users, reusable global roles, and optional engagement membership

**Date:** 4 December 2026 — Africa/Cairo  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main` only  
**Supabase:** `rawaea-staging` — `hfzznsiprnwkpayskzhu`  
**Edge Function:** `counting-provision-member` v10 — ACTIVE — `verify_jwt=true`

## 1. Baseline and the exact gap

The last confirmed baseline was LVE-817. The existing Add User dialog still created a project-scoped `count_members` row and required a client/project before the account could be saved. The live staging database had no CountFlow projects, members or clients. This made the Add User workflow dependent on operational setup, even when the owner only wanted to create user identities for later allocation.

The root problem was a data-model mismatch: the application treated an Auth identity and a project membership as one creation event. Making `count_members.project_id` nullable would have hidden that mismatch and weakened the operational model. The correct separation is an independent account record plus zero or more optional memberships.

## 2. Implemented lifecycle

The lifecycle is now:

1. **Reusable role:** the owner may create a global custom role without choosing a client. Global custom roles use `scope='project'`, `client_id IS NULL`, `is_system=false`. System roles and client-scoped roles remain distinct.
2. **Standalone account:** the owner creates an Auth identity and its `count_user_accounts` profile with a display name, email, initial password and active global role. No client, project, membership, operation or assignment is needed.
3. **Optional engagement membership:** the owner may leave the project selector blank or choose a project inside the same dialog. A blank selector creates an account only. A selected project creates the corresponding `count_members` row.
4. **Later association:** the account directory has a “link to engagement” action. It reuses the same Auth identity and never creates another account or changes an existing password.
5. **Operation assignment:** the existing project member is assigned to a specific count operation through the existing operation/team workflow. Creating an account or project membership does not fabricate an operation assignment.

`count_members.project_id` remains NOT NULL. The tables keep their correct responsibilities:

| Record | Purpose | Requires a project? |
|---|---|---:|
| `auth.users` | Authentication identity | No |
| `count_user_accounts` | CountFlow account, default role and global status | No |
| `count_members` | Operational membership in one engagement | Yes |
| `count_assignments` / team snapshots | Assignment to a count operation/location | Yes |

## 3. Admin UI and account operations

The owner-facing Users tab now uses one row per account identity, not one row per engagement membership. It displays the default role, application permissions, account status and optional project associations, including operation counts. Accounts without project links are explicitly shown as unlinked.

The create dialog treats “Link to engagement” as optional. The owner can create an account while the clients/projects directory is empty. The owner can later select the account's “Link to engagement” action; the email and password fields become immutable in that path so the existing identity is reused.

Account actions are available from the same directory:
- edit display name;
- change default global role with an explicit Save action;
- reset the Auth password;
- pause/resume the CountFlow account;
- link the same account to an engagement.

Email changes remain out of scope for a profile edit because the Auth email identity needs its own verification flow.

The global role manager has a “Global — all clients and engagements” scope. Selecting a specific client continues to create a client-scoped role. The role directory loads reusable global roles alongside the selected client's roles so changing the editor's scope does not hide the global roles from account creation.

## 4. Database and authorization

The account-first migration created:
- `public.count_user_accounts`: Auth user FK, display name, default role, active/paused status, actor audit columns and timestamps;
- `public.count_user_audit_log`: account-level audit events;
- owner-only account directory and update RPCs;
- account-active permission helpers and updated authorization functions.

The migration also expanded the `count_roles_system_scope_check` constraint to permit non-system global project roles with `client_id IS NULL`, while preserving system roles and client-scoped roles.

The account status is enforced server-side, not only in the UI:
- project permission checks are disabled for paused CountFlow accounts;
- client permission checks are disabled for paused CountFlow accounts;
- old `count_is_member` delegates to the current account-aware check;
- app-membership lookup excludes paused users;
- project member directory reports the effective paused state and does not advertise their application permissions;
- team-member selection, team assignment, direct operation assignment and recount assignment reject paused accounts;
- KPI workforce counts exclude paused accounts.

The owner-only RPCs are used for role/status/profile updates. Account provisioning and password reset use the JWT-verified Edge Function with the service role for controlled Auth/account/audit writes. Existing Auth credentials are never overwritten when an already confirmed Auth identity is reused.

## 5. Privilege-hardening discovery and closure

The first migration applied successfully. A post-apply probe then found that the new tables still had effective authenticated INSERT/UPDATE/DELETE privileges, even though RLS policies existed. This was treated as a real security defect and corrected before continuing.

The follow-up migration revoked all table privileges from PUBLIC, anon and authenticated, then granted authenticated SELECT only. After applying it, live privilege checks returned:

| Table | authenticated SELECT | INSERT | UPDATE | DELETE | anon SELECT | anon INSERT | service_role INSERT |
|---|---:|---:|---:|---:|---:|---:|---:|
| `count_user_accounts` | true | false | false | false | false | false | true |
| `count_user_audit_log` | true | false | false | false | false | false | true |

RLS policies remain enabled. This is the final effective privilege result, not an assumption based only on the SQL text.

## 6. Live application evidence

**Migrations recorded in Supabase:**

| Live version | Migration |
|---|---|
| `20261204165012` | `countflow_account_first_user_identity_v1` |
| `20261204171613` | `countflow_account_table_privilege_hardening_v1` |

**Edge Function:** `counting-provision-member` v10, ACTIVE, `verify_jwt=true`.

**Post-migration counts:** `auth.users=1872`, `count_user_accounts=0`, `count_projects=0`, `count_members=0`, `count_client_members=0`.

The 1,872 existing Auth identities are not 1,872 CountFlow accounts. The staging system previously had no CountFlow memberships from which to backfill account profiles. Existing unrelated Auth identities were intentionally not bulk-imported into CountFlow. No test Auth users, clients, projects, memberships or operations were created.

### Account default role is not an engagement-membership role

A reusable account default role is a profile default, not an instruction to overwrite all existing memberships. Live migration `20261204173135` changes the owner-only `count_set_user_default_role` RPC to update only `count_user_accounts.default_role_id` and its account audit event. It deliberately leaves `count_members.role_id` and `count_members.role` unchanged, preserving any client-specific role already assigned to an engagement. New associations still receive the selected eligible role on that specific membership.

## 7. Effective application-permission display

A final live-source review found that `count_user_directory` and `count_project_member_directory_v2` could still include permission codes inherited from a paused project membership when computing the UI's application links. The authorization functions already denied access, so this was a display-consistency gap rather than a permission bypass. Migration `20261204172414` now:
- keeps account-default role permissions visible independently of project assignment;
- aggregates project-membership permissions only from memberships with `status='active'`;
- suppresses member-directory application permissions when either the project membership or the global account is paused.

The migration does not alter roles, memberships, assignments, Auth identities, or count records.

## 7. Automated test coverage and CI status

New source/unit checks cover:
- global custom role creation without selecting a client;
- standalone account creation without a project;
- the optional project selector and the later link-to-project path;
- same-identity reuse and no password replacement;
- account directory rendering and account-level actions;
- account pause enforcement in project/client permissions and workforce assignment routines;
- the read-only authenticated table ACL and service-role write boundary.

New mocked Playwright coverage exercises:
- creating a global role;
- creating a standalone account with no project;
- linking the same identity to a project later;
- creating an account when there are no clients and no projects.

These browser tests use isolated mocks and do not write to Supabase.

The first CI run `47380374334` passed Deno type-check and failed two Node assertions because they still expected the old membership-only deletion message and old role-scope expression. The assertions were updated to the new account-aware role usage and global role scope. A follow-up CI run is required to verify the latest test/source corrections; success is not claimed before that run completes.

## 8. Remaining acceptance boundary

Live authenticated browser acceptance has not been performed. There are currently no CountFlow clients/projects/members in staging, and this task deliberately did not create permanent test records. The mocked E2E tests cover the UI flow, while real Auth creation, subsequent real membership linking and real app login require an owner-approved, removable test identity and an engagement fixture with a documented cleanup plan.

This does not block the account model or account-only creation path; it limits only the final real-Auth acceptance evidence.

## 9. Files

- `countflow-admin.html`
- `database/migrations/20261204100000_countflow_account_first_user_identity_v1.sql`
- `database/migrations/20261204101500_countflow_account_table_privilege_hardening_v1.sql`
- `database/migrations/README.md`
- `functions/counting-provision-member/index.ts`
- `ARCHITECTURE.md`
- `CURRENT_STATE.md`
- `tests/unit/countflow-quality.test.mjs`
- `tests/e2e/smoke.spec.ts`

**Final boundary:** a CountFlow user account is now independent. Engagement membership and operation assignment remain explicit optional links; no operational data is fabricated during account creation.

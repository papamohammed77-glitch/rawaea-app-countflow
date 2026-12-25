# CountFlow — CURRENT STATE
**Updated:** 2026-12-25  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main` only  
**Code/source HEAD diagnosed:** `0513e37cb41e1e888795e7e3e7233c86ced55f76`  
**Supabase Staging:** `rawaea-staging` · `hfzznsiprnwkpayskzhu`

## 0. G10-DIAG — CURRENT VERIFIED STATE (2026-12-25)
- LAST LVE: G10-DIAG — Full System Diagnosis (A–E).
- Code HEAD diagnosed: `1dd53b6f84eefabe01b3645a453bbd6c5cd80c02` on `main`.
- NEXT STEP: Owner decision.
- READ-ONLY: no app code edits, DB writes, QA fixtures, tests or E2E.
- A: account and project-membership statuses match active/paused; availability is globally derived. MISMATCH: removed is also allowed on team/client relation rows.
- B: 0 assignments and 0 observed violations. Principal RPC paths perform global busy checks; direct supervisor INSERT via RLS does not.
- C: smart pickers perform local filtering of preloaded options; current Staging has no non-owner membership or team candidates.
- D: state changes are primarily UPDATE; assignment creation/replacement may INSERT. Admin release_from_operations is absent from live Edge v18.
- E: duplicate and requested QA checks are 0. Import checksum does not deduplicate new batch creation; count_entries is not strictly append-only at DB level.
- Report: `Reports/admin_sections15/G10_SYSTEM_DIAGNOSIS.md` (133 lines).
- Code excerpts: `Reports/admin_sections15/G10_DIAG_CODE/`; every file <=200 lines.
- Snapshot: 0 account profiles; 2 owner memberships; 1 planned session; 0 assignments, entries, products, imports and teams; 26 count audit rows; 8 user audit rows.

## 1. Owner-defined authoritative status model

- **حالة الحساب (Account status):** `count_user_accounts.status='active'|'paused'` = **نشط / موقوف**. نشط يعني ليس موقوفًا لأي سبب. موقوف يعني أوقفته المؤسسة أو تعذر عليه العمل مؤقتًا/تأديبيًا. لا يُستنتج من وجود الإسناد.
- **الإتاحة التشغيلية (Operational availability):** **متاح / مشغول**، وهي قيمة مشتقة لا عمود status للحساب. الحساب النشط يكون **مشغولًا** عند وجود Counter assignment أو Supervisor link أو Recount task نشطة على عملية مفتوحة، عبر كل المشاريع؛ ويكون **متاحًا** عند عدم وجود أي منها.
- **عضوية المشروع (Project membership):** `count_members.status='active'|'paused'` فقط. active = عضوية مفعلة بالمشروع، paused = العضوية موقوفة بالمشروع. قيد DB يمنع `removed` هنا.
- **إزالة من العملية (Operation removal):** `count_session_team_members.status='removed'` مع `removed_at`. هذا سجل حدث على مستوى العملية وليس حالة حساب ولا حالة عضوية مشروع. صف `count_assignments` يحتفظ بالتاريخ ويصبح `paused`.
- **الإكمال:** `count_assignments.status='done'` يعني إتمام العمل فقط، ولا يستخدم لإزالة الشخص من عملية.

## 2. Role contract

- Counter / مسؤول الجرد: exact active project role `role_key='counter'` plus `count.entry.create` + `app.counter.access`.
- Supervisor / مشرف الجرد: exact active project role `role_key='supervisor'` plus `app.supervisor.access`, `team.manage`, `operation.read`.
- Auditor/custom/client/other roles cannot masquerade as Counter/Supervisor through overlapping permissions.
- A paused account cannot write Counter entries even if an active project membership row exists.

## 3. Operation release semantics

- `count_rotate_session_member(... p_action='remove')`: pauses every selected assignment slice, sets the matching operation-team snapshot to `removed` + `removed_at`, and preserves count history.
- Admin source invokes Edge action `release_from_operations` (`countflow-admin.html:1877`); live Edge v18 and its matching `main` source contain no handler for this action. The DB RPC `count_release_member_from_project_operations(project_id,member_id)` exists, but the Edge wiring is CONFLICT.
- The atomic RPC pauses all Counter assignments in open operations in the selected project, marks active operation snapshots removed, clears Supervisor links, and releases open Recount tasks by setting `assigned_member_id=NULL`, `status='pending'`. It retains task rows and count-entry history.
- The release RPC does not update `count_user_accounts` or `count_members`. After release it calculates the user's global remaining work in all other projects: active account + no other open work = `available`; remaining work = `busy`; paused account = `not_applicable`.
- Recount task assignment is separate from new-operation availability: a Counter assigned to the current operation may be assigned Recount work in that same operation, while any other open operation blocks them.

## 4. Applied Staging migrations

| Version | Migration |
|---|---|
| `20261225001043` | `countflow_single_active_operation_assignment_v1` |
| `20261225002245` | `countflow_member_directory_operation_availability_v1` |
| `20261225110205` | `countflow_operation_availability_role_contract_v1` |
| `20261225111022` | `countflow_counter_write_active_account_guard_v1` |
| `20261225112600` | `countflow_recount_assignment_role_availability_guard_v1` |
| `20261225162633` | `countflow_account_membership_assignment_semantics_v2` |
| `20261225163312` | `countflow_removed_operation_state_contract_v3` |
| `20261225163652` | `countflow_atomic_member_release_from_operations_v1` |
| `20261225164544` | `countflow_account_operation_status_final_contract_v4` |
| `20261225165538` | `countflow_release_returns_global_operational_availability_v1` |
| `20261225171957` | `countflow_member_directory_separate_account_membership_availability_v5` |

The final v4 migration enforces the `count_members` check constraint to `active/paused` and includes exact live definitions for 17 role/availability/release functions. v5 corrects the return payload so release never reports globally available while work remains in another project. No table or column was added for account availability.

## 5. Staging cleanup and post-cleanup counts

### QA_P3 Owner Cockpit
The test operation, test count entry, expected balance, product, two locations and QA membership were removed in dependency-safe order. The project row remains as `أرشيف QA_P3 Owner Cockpit` with `status='archived'`; physical project deletion is blocked by the audit-history reference/trigger, so the audit guard was not disabled.
- Remaining QA_P3 sessions: 0
- Locations/products/memberships: 0
- Count entries/expected balances: 0
- Audit rows retained: 6

### Six test Auth identities
Six clearly named `countflow...@rawaea.com` identities were verified to have no assignments, entries, recount work, devices, presence, or other operational dependents. Their CountFlow `count_members` and `count_user_accounts` rows were deleted to remove test users from the application directory.
- Auth identities preserved: 6
- Auth sessions preserved: 19
- Pre-existing user audit rows preserved: 8
- No CountFlow profiles or memberships remain for these identities.
They cannot enter a project in CountFlow because they have no application profile or project membership. They were not hard-deleted from Auth.

### Current Staging data snapshot
| Measure | Value |
|---|---:|
| `count_user_accounts` rows (active / paused) | 0 / 0 |
| Active project memberships | 2 (platform owner only) |
| Paused project memberships | 0 |
| Legacy `count_members.status='removed'` | 0 |
| Active main assignments | 0 |
| Paused main assignments | 0 |
| Operation team snapshots marked removed | 0 |
| Active Recount tasks | 0 |
| Open operations | 1 |
| Count entries | 0 |

The platform owner has two legitimate active project membership rows and intentionally no `count_user_accounts` profile; do not fabricate one.

## 6. Code state on main

- Diagnosed application/code HEAD: \`0513e37cb41e1e888795e7e3e7233c86ced55f76\`.
- Admin, Supervisor, Counter and Control application files are present in this commit.
- Edge Function \`counting-provision-member\` is ACTIVE v18, \`verify_jwt=true\`; live source is byte-for-byte equal to \`functions/counting-provision-member/index.ts\` on main.
- The Admin UI invokes \`release_from_operations\`; that action is absent from the deployed Edge v18 source. The DB release RPC exists independently.
- The Staging migration ledger has 11 related migrations dated 2026-12-25. The main tree contains only five matching migration files; six applied migration versions, including v5, have no corresponding file in main (listed in G10 report).

## 7. Validation state

- Staging v4/v5 migrations applied and migration ledger verified.
- `count_members` constraint verified as active/paused only.
- Release RPC dry-run executed with Owner JWT claim inside an explicit `ROLLBACK`; no test operation or data was committed.
- Cleanup dependency checks returned zero dependent operational rows before deleting the six test application profiles/memberships.
- Post-cleanup readback confirms the table counts above.
- Latest source bundle is not yet on `main`; CI must be triggered after the source commit. Both CountFlow quality workflows and Browser E2E results must be inspected before closure.
- Real authenticated Owner/Supervisor visual acceptance: NOT RUN.
- Golden QA: NOT RUN.

## 8. Handover rules

1. Read this file and §0 of \`Reports/00_TAKEOVER_CARD.md\` first.
2. Actual \`main\` commit is the only code truth.
3. \`count_members.status='removed'\` is invalid; do not reintroduce it.
4. Never conflate account \`نشط/موقوف\` with operational \`متاح/مشغول\`.
5. \`removed\` belongs to relationship/removal records, not account or project-member state.

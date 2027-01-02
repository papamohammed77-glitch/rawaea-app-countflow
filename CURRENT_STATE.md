## 0. G20-A3-FINAL — IMPLEMENTED WITH OWNER CATALOG / LIVE CLICK_OK GATE (2027-01-02)

- **LAST LVE:** G20-A3-FINAL Phases 1–4. Counter assigned Store, smart root/rack selection, stale draft sanitation, switching, classification/unit fields, SQL-backed count proof and TEST cleanup are complete.
- **CODE / TEST HEAD:** 30fbfe77f970a1497061a7b3464f10715c0f9598; report commit 3303627752ee85730d906e837bcabb64988f1ae5; docs synchronization follows. Main only.
- **REAL ACCOUNT:** countflow1@rawaea.com, member 4b13d8a1-2f12-4d62-ac8a-d94ff524561a, Counter active; auth UID d85a1474-888d-4e4e-883b-abe245ba7d7a; project 5086b36c-ee5d-44ae-83e0-50b76c26029a; active session 53f08400-4f28-4b46-b767-ebf04eeeb58d.
- **PERMANENT ASSIGNMENT:** count_assignments row d8bdfcc7-d364-49cd-a486-fbb0ee805e98 → Store f48e83e1-27ff-485b-a903-16a7529c4e60. Final JWT scope contains only this Store; all_locations=false, has_assignments=true.
- **TEST DATA:** TEST-RACK-A3 and TEST-WH-RACK-A3 plus temporary Warehouse assignment were read via Counter JWT and cleaned. Final counts: TEST location names 0, TEST product names 0, test session entries 0, temporary Warehouse assignment 0; Store assignment preserved = 1.
- **PRODUCT BLOCKER:** active products = 0. INSERT was denied by PLATFORM_OWNER_REQUIRED_TO_CREATE_ITEM_MASTER; no bypass. Owner must create demo products using Owner Catalog before known-item lookup is demonstrable.
- **SOURCE:** assignment roots first; Store/Warehouse only; fallback uses session site then branch only if type is Store/Warehouse; rack dropdown terminal types only; stale raw branch/shelf text rejected; location switch between assigned roots allowed with unsaved-item guard; classification from active products; units from JSONB; G19C-1 unknown-item path intact.
- **VERIFICATION:** authenticated Counter JWT read assignments/racks; SQL transaction inserted two unknown-item count rows (24 Store, 11 Warehouse) with correct TEST rack location_id, grouped results by location, and ROLLBACK; cleanup queries returned zero TEST rows. This is SQL proof, not a real Counter Browser E2E.
- **CI:** Unit/Source suite passed on code/test HEAD 30fbfe77f970a1497061a7b3464f10715c0f9598; latest run statuses and browser results are recorded in the final report after Actions complete.
- **NO SCHEMA / SCOPE CHANGE:** no table, column, migration, RLS, function or GRANT change. No Admin, Supervisor, Items, Clients, Control, P1 or G17 edits.
- **MILESTONES:** M-01→M-29 definitions preserved; M-30 added for the Store/Warehouse assignment-first smart Counter flow. M-30 Owner CLICK_OK pending; M-29 remains in history while its geographic-branch fallback is superseded by the Store/Warehouse-only rule.
- **REPORT:** Reports/TASK_G20A3_FINAL_REPORT.md; QA/cleanup SQL tests/QA_G20A3_final_rollback.sql.
- **OWNER CLICK_OK:** pending: known-item lookup needs Owner-created TEST products; live DOM/visual checks need Counter browser login. Do not claim the full five-step client demo complete yet.
---
---

### Historical baseline — G19C-2A-FIX (2027-01-01)

---

### Historical baseline — G19B (2026-12-31)

### TASK G19B — COUNTER-ASSIGNED-OP FIXED / GOLDEN QA + BOTH CI PASS / OWNER CLICK_OK PENDING (2026-12-31)

- **LAST LVE:** TASK G19B — Counter Today keeps every assigned open operation visible across schedule dates.
- **BASELINE:** G19A final docs/main HEAD `d796ec85daa0c3a8897b007f544b410a8beeccb5`.
- **COMMITS:** diagnosis `bbe16f4c962b2562d3069aca52cf63c1d6deafcf`; Counter fix `af243b5871598bfd980d47c0717a5461f0b104fe`; tests + QA `0811169027b422cdc539fe331e6ed66ddc945696`; docs/milestones commit follows.
- **ROOT CAUSE:** Counter fetched assigned rows correctly, but `renderTodayView` placed `planned` rows only in Today or Unscheduled. A planned assignment with a different calendar date was omitted from all visible buckets.
- **FIX:** Today now has Today / ongoing / upcoming / unscheduled / overdue buckets. Every fetched open assigned session is represented. A `planned` card stays disabled until Supervisor activates the session; no bypass of the active-session gate.
- **QUERY / RLS:** `count_assignments` remains filtered by current project + member + assigned/active; `count_sessions` remains filtered by the assignment IDs and planned/active/paused/review. Real Counter JWT-claim SQL saw its active membership, assignment, and planned session. No RLS, RPC, GRANT, Realtime, schema, or migration change.
- **REAL DATA CAVEAT:** `countflow1@rawaea.com` has one visible `assigned` session, currently `planned`, scheduled 2026-12-31 19:10 Africa/Cairo. That is today's date, so this particular row does not reproduce the date-mismatch symptom. The project currently has no active products and the branch has no internal child locations; a full real count cannot be demonstrated with this fixture until those are prepared and the Supervisor starts the operation.
- **G18 / M-10:** Counter bin selection, IndexedDB/cache, `count_entries.location_id`, and Supervisor operation-scoped locations remain unchanged.
- **TESTS:** G19B upcoming/overdue mobile E2E on 390×844; existing Today active/planned operation flow; G18 Counter Bin + `location_id` E2E; Unit/source contract. Live-authenticated Counter E2E is present but skipped by CI because Counter credentials are not configured in the workflow environment.
- **GOLDEN QA:** `tests/QA_G19B_counter_assigned_op_rollback.sql` PASS on `rawaea-staging`; authenticated role saw 1 assignment and 1 planned session; BEGIN/ROLLBACK; `qa_g19b_residual_rows=0`.
- **CI G19B:** Quality `52897679260` SUCCESS — Browser E2E 86 PASS / 6 SKIP; Counter `52897679277` SUCCESS — Browser E2E 85 PASS / 7 SKIP. Both Browser E2E steps completed successfully; G19B mocked UI tests passed.
- **CI G19A SYNC:** Quality `52890223967` SUCCESS — Browser 84 PASS / 5 SKIP (1 flaky passed on retry); Counter `52890224008` SUCCESS — Browser 84 PASS / 6 SKIP.
- **REGRESSION:** M-01 → M-20 retained and re-run by both G19B workflows; M-21 records date-independent assigned-operation visibility.
- **SCOPE:** Counter source + tests + reports only. No Admin, Supervisor, Items, Control, P1, D-01–D-04, G17, or visual-polish work.
- **OWNER CLICK_OK:** PENDING — four-step live Counter→count→Supervisor checklist in `Reports/TASK_G19B_COUNTER_ASSIGNED_OP_REPORT.md`.
- **REPORT:** `Reports/TASK_G19B_COUNTER_ASSIGNED_OP_REPORT.md`.



### Historical baseline — G19A (2026-12-31)

- **MAIN:** main only. G19A app/test commit b2ee6026f0d0ab0b49779cff45e0743872ed29e2؛ docs commit follows.
- **CLIENTS diagnosis:** G18 combined branch with internal site/store/warehouse/floor/department/zone/aisle/rack/shelf/bin in one type selector and flat table. The Owner could not distinguish geographic branch setup from the locations inside that branch.
- **CLIENTS after:** geographic branches are a distinct, read-only section with a separate geographic-branch creation form. Internal locations have a separate branch picker, expandable hierarchy tree, internal type/parent form, and branch-scoped CSV/XLSX import.
- **SHARED RENDERER:** countflow-admin.html locationBranchDescendants + renderLocationTreeEditor؛ Clients and Operations Edit call the same renderer/editor. No duplicated G18 tree logic.
- **OPERATIONS EDIT:** panel operationEditInternalLocations؛ branch from count_sessions.branch_location_id؛ project from session.project_id؛ optional site_location_id stays an internal selector and is not used as the geographic branch. Missing branch shows instruction and no project-wide fallback.
- **AWAITED CLOSE:** openClientLocations now returns the SweetAlert Promise. Operations Edit waits for close/save before reloading the same operation-branch tree.
- **RPCs:** no location CRUD RPC exists or was added. Direct count_locations INSERT/UPDATE and existing RLS remain. Existing task/create/update/assignment/barcode/variance RPC contracts remain unchanged.
- **STAGING DB:** branch_location_id and site_location_id nullable uuid; project_id non-null uuid. count_locations remains 8 columns. No new table/column/migration/RPC/RLS/GRANT change.
- **SECURITY:** existing count_locations INSERT/UPDATE policies remain Owner or location.manage. Golden QA checks RLS enabled and policy permission predicates; service-level SQL QA is not a claim of authenticated JWT-denial testing.
- **OPERATIONAL FLOW:** G18 Counter continues reading assigned internal descendants and saving count_entries.location_id. G18 Supervisor stays scoped under M-10. Counter and Supervisor source files were not changed by G19A.
- **TESTS:** G19A Clients split, geographic-branch form, internal import/edit, Operations Edit shared editor/shelf E2E; G18 Supervisor scope E2E :1494 and Counter bin/cache/location_id E2E :4298; unit/source contracts; 390×844 viewport assertion.
- **GOLDEN QA:** tests/QA_G19A_internal_locations_branch_scope_rollback.sql PASS; transaction rolled back; QA_G19A residual rows = 0; RLS enabled.
- **CI:** Quality `52890223967` SUCCESS (Browser 84 PASS / 5 SKIP; 1 flaky passed on retry); Counter `52890224008` SUCCESS (Browser 84 PASS / 6 SKIP).
- **MILESTONES:** M-01 → M-19 retained; M-20 added.
- **SCORES:** functional 4/5; visual 4/5; competitive 3/5. Real Owner visual acceptance remains PENDING.
- **OPEN:** Owner CLICK_OK on Staging. G18 soft archive remains excluded by the existing schema/retention constraint.

---

### Historical baseline — G18 CORE MVP (2026-12-31)
## TASK G18 — PARTIAL / CORE INTERNAL AUDIT FLOW PASS (2026-12-31)

- **BRANCH:** `main` فقط؛ baseline `d0d03450c77c64fe29d5aff9a5768d3e432b01b6`; app/test HEAD `f750d8354f33de4880c2f65d68c04d05a14e410e`.
- **Admin:** محرر شجرة مواقع العميل الحالي موسّع؛ إضافة/تعديل Store/Warehouse/Rack/Shelf/Bin، وOwner/Admin عبر `location.manage`.
- **Import:** CSV + XLSX مع preview/upsert والتحقق؛ commit يحترم parent-first order حتى عند وجود الابن قبل الأب في الملف.
- **Counter:** قائمة مواقع الإسناد + scan field للرف/الخانة؛ `count_entries.location_id` محفوظ؛ IndexedDB `counter_state` cache دون تغيير إصدار DB.
- **Supervisor:** M-10 محفوظ؛ Bin يظهر داخل نطاق العملية ولا يتسرب موقع فرع آخر؛ الفروق لكل location متاحة من `count_operation_live_variance`.
- **DB:** `count_locations` ثمانية أعمدة فقط؛ `count_expected_balances.location_id` و`count_entries.location_id` موجودان. لا schema/migration/RPC/RLS تغييرات.
- **RLS:** Insert/Update لOwner أو `location.manage`; قراءة Supervisor/Counter scoped؛ السياسات الحالية محفوظة.
- **Golden QA:** `QA_G18_internal_locations_rollback.sql` PASS، `qa_g18_residual_rows=0`, RLS enabled.
- **CI Quality:** `52858636859` SUCCESS — 396 Unit/Source PASS؛ 84 Browser PASS / 0 FAIL / 5 SKIP.
- **CI Counter:** `52858636778` SUCCESS — 396 Unit/Source PASS؛ 83 Browser PASS / 0 FAIL / 6 SKIP.
- **Regression:** M-01 → M-18 PASS؛ M-19 سجل مسار المواقع الداخلية.
- **PARTIAL:** لا يوجد status/archive field في `count_locations`، والحذف المادي محمي بعلاقات FK عديدة. لم يُنفذ حذف مادي أو اصطناعي؛ soft archive يحتاج قرار schema مستقل.
- **OWNER CLICK_OK:** تحقق يدوي على فرع حقيقي بعد الدخول بحساب Admin مخوّل؛ checklist في `Reports/TASK_G18_INTERNAL_LOCATIONS_REPORT.md`.
## Historical baseline — G16B-CLOSE-2 — COMPLETE / ALL PHASES DONE (2026-12-30)

## Historical baseline — G16A4-HOTFIX — IMPLEMENTED / GOLDEN QA + BOTH CI PASS (2026-12-29)

- **ACTUAL MAIN HEAD (CODE / TEST):** e059fbd037e2b48fca603d243fe3026e13db05be.
- **BASELINE:** G16-A-FIX-4-CLOSE at 9dd42eb27c356bd7d83580980129cad862fef7db. Preserve D1–D5, D-RLS, D-EmptyState, Law 6 and Principle 11.
- **ROOT CAUSE:** commit c6499521be441b30beda7cb1126d5fc310d269ff changed location scope to require site_location_id only. The live Staging operation stores its root in branch_location_id; candidate and RPC permissions remain valid.
- **SELECTS / ADD / REMOVE:** PASS. Shared root helper uses site_location_id || branch_location_id; the all-operation option remains enabled with no internal leaf rows. Internal descendants remain filtered to store/warehouse/shelf/bin/rack.
- **PRESENCE:** PASS. Team heading is «حضور الفريق»; renderer reads count_presence only and shows member/name/status/last seen. Device list and queue details removed from this section; Counter device_id + count_touch_presence telemetry remains.
- **TEAM REMOVE REFRESH:** no longer refreshes the separate Operations device KPI summary from the Team remove handler.
- **GOLDEN QA:** PASS — tests/QA_G16A4H_team_hotfix_rollback.sql executed on rawaea-staging using the assigned Supervisor/session, add → active roster → remove → removed Snapshot/history → candidate reavailability. Transaction rolled back; QA locations/active assignments/snapshots = 0.
- **LIVE STAGING READBACK:** authenticated Supervisor candidate count = 2; branch root visible = 1; current internal location count = 0; active roster baseline = 0. The all-operation selector is the valid option for this current operation.
- **UNIT / SOURCE:** both workflows 388 PASS / 0 FAIL / 0 SKIP.
- **CI QUALITY GATE:** run 52454069020 SUCCESS; Browser E2E 78 PASS / 0 FAIL / 5 SKIP.
- **CI COUNTER QUALITY:** run 52454068967 SUCCESS; Browser E2E 77 PASS / 0 FAIL / 6 SKIP.
- **REPORT:** Reports/TASK_G16A4_HOTFIX_REPORT.md — diagnosis, diffs, verification, rollback and Owner CLICK_OK checklist.
- **SCOPE:** main only; no new table/column, migration, RLS/GRANT change; no shelf-photo or Storage history deleted; no G16-B/G17.
- **MANUAL ACCEPTANCE:** Owner CLICK_OK remains PENDING until a real authenticated Supervisor visual check in Staging completes §11 of the report.


## Historical baseline — G16-A-FIX-4-CLOSE — IMPLEMENTED / GOLDEN QA + CI PASS (2026-12-29)

- **CODE / TEST HEAD:** `fb09fbf583b25960218bd667fa0d39e88c17b09d`. This documentation sync follows that verified app/test commit; no application or test code changes are included in the sync commit.
- **BASELINE:** `96904ecbeaee8c4fe6a9fc2d47b3312ce4dc0e9a` (G16-A-FIX-3). G16-A-FIX-4 preserves the approved D1–D5, D-RLS, D-EmptyState decisions, Law 6 and Principle 11.
- **FORMAL REPORT:** `Reports/TASK_G16A_FIX4_REPORT.md` — current closure evidence, phases 0–8 and Owner CLICK_OK checklist.
- **E2E #1747:** PASS. Root cause fixed: Supervisor rotation now refreshes the authoritative member roster before rendering assignment rows; removal mocks mirror production snapshot semantics.
- **E2E #1827:** PASS. Test now verifies D1 telemetry/queue visibility and explicitly verifies there are no Supervisor approve/waive controls or Supervisor waiver RPC calls.
- **D3 SERVER:** PASS. Staging INSERT policies `count_shelf_images_insert` and `shelf_images_counter_upload` dropped. Table metadata, SELECT policies, limited DELETE policy, private bucket and historic data retained.
- **D-WAIVER:** PASS. `can_manage_session_device` permits platform Owner or Admin with both `app.admin.access` and `device.manage`; direct permission bypass removed from `count_waive_device_queue`. Admin caller retained; legacy Supervisor setter absent. Golden QA denied assigned Supervisor even with a `device.manage` role grant.
- **GOLDEN QA:** PASS — executed `tests/QA_G16A4_device_removal_rollback.sql` on `rawaea-staging`. Transaction completed with ROLLBACK; 13 QA residual categories = 0.
- **UNIT / SOURCE:** 387 PASS / 0 FAIL in each final workflow.
- **CI QUALITY GATE:** run `52444395259` (run 1876) SUCCESS; Browser E2E 77 PASS / 0 FAIL / 5 SKIP.
- **CI COUNTER QUALITY:** run `52444395251` (run 1117) SUCCESS; Browser E2E 76 PASS / 0 FAIL / 6 SKIP.
- **STAGING MIGRATIONS:** seven relevant G16-A-FIX-4 migrations are registered/applied: `20261229011403`, `20261229011807`, `20261229014043`, `20261229014810`, `20261229015740`, `20261229033408`, `20261229033453`.
- **D3 RETENTION STATE:** `count_shelf_images` RLS remains enabled with SELECT policy only; `shelf-images` remains private with SELECT and limited DELETE policies. Current Staging rows and bucket objects are both 0; no historic row/object was deleted.
- **SCOPE:** main only; no new tables or columns; no destructive cleanup; no G16-B or G17 implementation.
- **REMAINING MANUAL ACCEPTANCE:** physical phone behavior (Storage Persist grant / Wake Lock / physical-device identity) and real logged-in Staging visual checks remain UNKNOWN/PENDING. Owner CLICK_OK remains PENDING.
- **VERIFICATION LIMITS:** RLS denial was proven through authenticated-role SQL inserts inside Golden QA; no external HTTP REST upload request was issued. Historic SELECT policies were verified present, but there are no Staging historic records to read positively. Admin waiver function and caller were verified; a live browser waiver click by an authenticated Admin was not performed.


## Historical snapshot — G16A4-RECOVER — READ-ONLY DIAGNOSIS / FIX_PARTIAL RECOMMENDED (2026-12-29)

- **ACTUAL MAIN HEAD:** `81d37cc15d070f16169599057aff6a8bc710ed08` — `test(counter): distinguish device token ownership from physical phone reuse` — 2026-12-29 02:07:06Z.
- **BASELINE:** `96904ecbeaee8c4fe6a9fc2d47b3312ce4dc0e9a` (G16-A-FIX-3); main is 32 commits ahead.
- **LATEST APP/TEST HEAD:** `81d37cc15d070f16169599057aff6a8bc710ed08`. Card/CURRENT_STATE §0 last reflect docs commit `965b9a6162fc59f1c85253f8ef6512e5ad814452`; DEFERRED_ITEMS last changed at `18369dc6f66fc0b750c4ce63868ffeb085bd9981`.
- **G16-A-FIX-4 REPORT:** `Reports/TASK_G16A_FIX4_REPORT.md` is absent (404); this entry is the recovery record, not a claim FIX-4 is closed.
- **IMPLEMENTED:** Phase 0 docs; Supervisor location scope (Symptom B); active roster/removal snapshots (Symptom A implementation); D1 count-path device gate removal; D3 removal of shelf-photo UI; Counter storage.persist + Wake Lock source; five FIX-4 migrations applied in Staging.
- **PARTIAL / OPEN:** Symptom A E2E failure remains; D2 physical phone reuse not proven; D3 server upload policies remain; Supervisor queue-waiver authority conflicts with registry wording; actual device acceptance unknown.
- **TESTS:** Unit/Source 387 PASS / 0 FAIL in each workflow. Quality Gate #52430535344 = FAIL (75/2/5 Browser); Counter Quality #52430535370 = FAIL (74/2/6 Browser). Golden QA file exists; execution UNKNOWN.
- **STAGING:** `rawaea-staging` ACTIVE_HEALTHY; migrations 20261229011403, 011807, 014043, 014810, 015740 applied. Read-only QA_G16A4 residual counts = 0; this is not Golden QA execution evidence.
- **KEY E2E FAILURES:** #1747 removal-history display unresolved; #1827 still expects removed Supervisor device-approval controls and must be realigned to D1 without restoring them.
- **AUTHORITY CONFLICT:** active Supervisor role carries `device.manage`; live `can_manage_session_device` allows an assigned Supervisor queue-waiver path although DEFERRED_ITEMS says Admin-only.
- **OWNER CLICK_OK:** PENDING. Physical-device acceptance: PENDING.
- **RECOMMENDATION:** **FIX_PARTIAL**, not rollback. Preserve committed work and close proven gaps in a separately authorized implementation task.
- **NEXT:** Owner decision on queue-waiver scope and whether D3 must block direct server-side uploads. No fixes or QA were performed in this recovery.

## Historical snapshot — G16-A-FIX-4 Phase 0 state at initial documentation commit (superseded by G16A4-RECOVER)

- **LAST LVE:** G16-A-FIX-4 — docs-first phase recorded; diagnosis and implementation pending.
- **BASELINE APP/TEST HEAD:** 96904ecbeaee8c4fe6a9fc2d47b3312ce4dc0e9a (G16-A-FIX-3).
- **PHASE 0:** Added Reports/DEFERRED_ITEMS.md; updated Card §3 Principle 11, §4 Law 6 + no-deferred rule, and §7 registry pointer. This documentation change is committed before code.
- **OWNER DECISIONS:** D1 account-only access; D2 one phone per counter remains forbidden; D3 stop new shelf-photo capture while retaining historic rows + Storage; Counter storage persistence and screen Wake Lock.
- **DB STATUS:** rawaea-staging (hfzznsiprnwkpayskzhu) confirmed ACTIVE_HEALTHY; no G16-A-FIX-4 migration or data mutation applied in Phase 0.
- **SCOPE:** main only; no new tables or table-column/schema changes; G16-B and G17 work deferred.
- **NEXT:** Phase 1 must inspect source callers, pg_proc, information_schema, removal routes, location hierarchy and Counter browser APIs before changes.
- **QA / CI:** G16-A-FIX-4 tests, Golden QA and CI pending.
- **OWNER CLICK_OK:** PENDING.

### Historical archive — CURRENT_STATE snapshot from 2026-12-28 (G16-A-FIX-3)
**Updated:** 2026-12-28  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main` only  
**Last verified application/test HEAD:** `96904ecbeaee8c4fe6a9fc2d47b3312ce4dc0e9a`  
**Supabase Staging:** `rawaea-staging` · `hfzznsiprnwkpayskzhu`

---

## Historical baseline — G16-A-FIX-2-CLOSE (superseded by G16-A-FIX-3)
- G16-A-FIX-2 implementation and its own CI/Golden QA remain documented in `Reports/TASK_G16A_FIX2_CLOSE_REPORT.md`.
- G16-A-FIX-3 is the latest implementation state. Its CI runs #1833 and #1074 supersede all older run results for current acceptance.
- Owner CLICK_OK remains a manual, outstanding acceptance step.

## Historical baseline — G14-FIX (2026-12-27; superseded by G15)
- G14 added Counter Add/Edit/Replace/Remove parity between Operations Edit and Users modal, using the shared atomic all-location replacement RPC and history-compatible replacement filtering.
- G14 Staging rollback QA and its CI evidence remain in `Reports/TASK_G14_FIX_COUNTER_ASSIGNMENT_BOTH_TABS_REPORT.md`; G15 does not alter those Admin paths.
---

## Historical baseline — G12-READ (2026-12-26; superseded by G12-FIX)
- The READ report `Reports/admin_sections16/G12_READ_COMPREHENSION.md` diagnosed the create warning gate, Supervisor restricted shell regression, and project-member-only candidate source.
- Its current implementation findings are now superseded by G12-FIX; historical G10 invariants remain authoritative.
## Historical baseline — G10-FIX (2026-12-25; superseded for G12 account/access facts)
- **BASELINE LVE:** G10-FIX — System Fixes (release RPC, global assignment guards, import dedup, entry audit, removed semantics, migration source sync).
- **NEXT STEP AT G10 BASELINE (HISTORICAL):** At that point two browser-suite failures were still open. They were later diagnosed/fixed by subsequent G16 work; they are not the current CI state. Latest G16-A-FIX-3 runs #1833 and #1074 are SUCCESS.
- **Report:** `Reports/TASK_G10_FIX_SYSTEM_REPORT.md`.
- **C1 — PASS:** Admin now calls `count_release_member_from_project_operations(p_project_id,p_member_id)` directly. Edge v18 was not changed. Direct release preserves account + project-membership state, pauses assignment history, marks relationship snapshot removed, returns effective availability and audits the event.
- **C2 — PASS:** global open-operation exclusion is enforced by the assignment RLS helper + BEFORE assignment trigger, the direct Supervisor session-update trigger, and the Recount assignment RPC locks. Auth identity rows are serialized with `FOR UPDATE`. This intentionally replaces the proposed global `member_id` partial unique index: it would break legitimate multi-location slices within the same operation and count `paused` as occupied.
- **C3 — PASS:** project-scoped checksum idempotency. Committed duplicate returns the existing batch ID; a duplicate in a non-terminal state returns `DUPLICATE_IMPORT_BATCH`; failed/cancelled batches may be retried. Product and operation import screens handle the result.
- **C4 — PASS:** Owner `ALL` on `count_entries` remains. AFTER UPDATE/DELETE trigger stores before/after state in `count_audit_log`; resolver-driven updates are captured; no-op updates are skipped.
- **C5 — PASS:** Card §3 now defines `removed` as a relationship event, never an account or project-membership status. Operation assignment history remains `paused`.
- **C6 — PASS:** all 15 Staging migrations dated 2026-12-25 have source files under `database/migrations/` on `main`: 11 original applied migrations (six restored verbatim from Staging ledger) + four G10-FIX migrations.
- **QA:** rollback-only scenarios C1, C2 Counter, C2 direct Supervisor, C3, C4 all passed. Post-rollback QA accounts, memberships, sessions, assignments, entries, import batches, devices and audit rows = 0.
- **CI:** source/unit + script validation = 348 PASS / 0 FAIL. Public production browser E2E = 63 PASS / 2 FAIL / 6 SKIP. Counter Quality browser E2E = 62 PASS / 2 FAIL / 6 SKIP. The C1 browser flow “Owner Users Manage releases open operations…” passed. Full CI conclusion remains FAIL due to two out-of-scope UI tests documented in the G10-FIX report.
- **Known E2E failures:** (1) Owner user-management dialog expectation for `.cf-user-manage-apps` (“لا يملك وصولاً تشغيلياً”) not found. (2) Operations picker test cannot find `data-unified-switch` for “سارة البديلة” after smart search. No smart-search or unrelated user-management UI change was made in G10-FIX.
- **No live authenticated Owner visual acceptance in Staging:** not claimed. CI browser runs target the public Pages deployment; rollback SQL separately tests DB functions/policies/triggers directly.

## 1. Owner-defined authoritative status model
- **Account status:** `count_user_accounts.status='active'|'paused'` = نشط / موقوف. It is not an availability flag.
- **Operational availability:** متاح / مشغول is derived globally, not stored as an account status. Active Counter assignment, Supervisor link or Recount work in any open operation makes the identity مشغول; absence of all such work makes it متاح.
- **Project membership:** `count_members.status='active'|'paused'` only. A paused project membership does not mean the account itself is paused.
- **Operation removal:** relationship snapshot `count_session_team_members.status='removed'` + `removed_at`. The historical `count_assignments` row is `paused`; `removed` is not a value in that status check.
- **Completion:** `count_assignments.status='done'` is completed work, not member removal.

## 2. Assignment, release and import invariants
- Open-session statuses considered by availability/guards: `planned`, `active`, `paused`, `review`.
- Assignment statuses: `assigned`, `active`, `paused`, `done`; `review` and `removed` are not valid assignment statuses.
- Multiple disjoint location slices for one member in the same operation remain possible; the existing unique key is `(session_id,member_id,location_id) NULLS NOT DISTINCT`.
- A member cannot be assigned to another open operation while already occupied as Counter, Supervisor or Recount. The same Auth identity is locked to serialize the write paths.
- Release changes operation relationships and assignment records only; it does not change `count_user_accounts.status` or `count_members.status`.
- Import checksum scope is project + normalized checksum. A committed checksum is idempotent; pending/processing duplicate is rejected; failed/cancelled may retry.

## 3. Entry correction and audit
- Owner correction authority remains `ALL` on `count_entries`.
- Trigger `count_entries_audit_update_delete` writes `entry.updated` / `entry.deleted`, with `before`, `after`, operation and audit source in `count_audit_log`.
- Barcode-identifier resolver updates are also audited by the UPDATE trigger.
- Preview correction UI remains separate G11 work; no correction button was added in G10-FIX.

## 4. Staging snapshot after QA
| Measure | Rows |
|---|---:|
| `count_user_accounts` | 0 |
| `count_members` | 2 (platform-owner memberships) |
| `count_sessions` | 1 (planned/open) |
| `count_assignments` | 0 |
| `count_entries` | 0 |
| `count_products` | 0 |
| `count_import_batches` | 0 |
| `count_teams` / `count_team_members` | 0 / 0 |
| `count_audit_log` / `count_user_audit_log` | 26 / 8 |

The platform owner has two legitimate project membership rows and intentionally no `count_user_accounts` profile. Do not create a synthetic owner account.

## 5. December 25 migration source ledger
All 15 entries registered on Staging for 2026-12-25 have matching SQL source files on `main`:
- Original applied migrations: `20261225001043`, `20261225002245`, `20261225110205`, `20261225111022`, `20261225112600`, `20261225162633`, `20261225163312`, `20261225163652`, `20261225164544`, `20261225165538`, `20261225171957`.
- G10-FIX migrations: `20261225192938`, `20261225193213`, `20261225193310`, `20261225194309`.
- Six missing original sources were restored byte-for-byte from `supabase_migrations.schema_migrations.statements[1]`; no historical migration was re-applied during restoration.
- This is the December 25 CountFlow ledger reconciliation, not a claim that every historical migration across all dates is a standalone clean-install baseline.

## 6. G10-FIX change commits
- Admin direct release RPC: `41ee52f8234eb859f155b96b06042901dd6ce226`.
- Restore six applied migration sources: `6137d1fe2dd79c7e6ba480a4791753e0c930fbea`.
- Counter global guard + assignment RLS helper: `febcda3f37f91cc5e87b2ce540fd27094be502e4`.
- Import checksum dedup + Admin import handling: `8a10a295775fa24a578bb33549f2a391c36e8bb3`.
- Entry UPDATE/DELETE audit trigger: `042729aeb702fbf63721170968ebaeecf76f23d2`.
- Card removed semantics: `2a727e980ab9a3f87a9c2d5826d73941e7583398`.
- QA/source tests and E2E contract updates: `7c3495141d9858e20ba58afa22e0618e9ec928ea`, `c91bba86ee9abb10d7e772b67e9a8971377a3024`, `3b9cd590b289813c16f7a042f593bacb1ec87690`, `30bfbea97472326f77605d667036bb9ab9753df1`, `0c267f95b286c0393c89c854383d992ba084a5a6`, `d1b2c83b309cb74eccb14174d92a7c71f6d82876`.
- Direct Supervisor + Recount guard hardening: `c2040e54184a71946d6d9381e528e129793e482f`.

## 7. Authority and handover rules
1. `main` only. Actual commits are code truth; read this file and Card §0 first.
2. No new tables or breaking changes to existing table columns without a separately approved task.
3. Never use `removed` as account or `count_members` status.
4. Never conflate active/paused account or membership with global available/busy state.
5. Do not weaken RLS, remove audit triggers, or drop checksum/assignment guards as a rollback shortcut.
6. Treat the two current browser failures as open findings; do not describe the complete CI run as PASS.

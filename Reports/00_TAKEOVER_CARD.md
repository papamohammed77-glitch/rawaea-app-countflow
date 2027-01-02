# COUNTFLOW — TAKEOVER CARD
**Version:** 5.0 — READ THIS FIRST before any task.
**If missing or outdated → STOP and report to Owner.**

## 0. G20-A3-FINAL — CORE FLOW IMPLEMENTED · OWNER CATALOG / CLICK_OK OPEN (2027-01-02)

- **LAST LVE:** G20-A3-FINAL Phases 1–4 executed on Staging; data, Counter source, Smart Fields, SQL verification and cleanup completed. Full five-step known-product demo remains blocked by Owner Catalog permission.
- **MAIN / CODE:** Counter implementation + source-test HEAD 30fbfe77f970a1497061a7b3464f10715c0f9598; final report commit 3303627752ee85730d906e837bcabb64988f1ae5; documentation sync follows. Main only; no branches.
- **PHASE 1 — DATA:** original Counter assignment row d8bdfcc7-d364-49cd-a486-fbb0ee805e98 now permanently points to Store f48e83e1-27ff-485b-a903-16a7529c4e60. Temporary TEST racks under Store and Warehouse plus a temporary Warehouse assignment were created, read using Counter JWT, then deleted. Store assignment remains.
- **OWNER CATALOG GATE:** active products = 0. Creating TEST-PROD-1/2 hit PLATFORM_OWNER_REQUIRED_TO_CREATE_ITEM_MASTER in counting_private.ensure_project_item_master(). No trigger/RLS bypass and no TEST product row created. Owner Catalog action is required.
- **PHASE 2 — COUNTER:** visible Store/Warehouse dropdown from assignment scope; all assigned roots loaded; only internal Store/Warehouse roots accepted. Session site fallback precedes session branch fallback; branch accepted only when the actual row type is Store/Warehouse. Terminal shelf/rack/bin/zone/floor dropdown, explicit empty state, stale raw draft cleanup and ordinary multi-root switching implemented.
- **PHASE 3 — SMART FIELDS:** classification filter from active count_products.category; item search/scan only after root+rack; G19C-1 unknown-item path retained; units are sourced from existing count_products.units JSONB. count_product_units does not exist; no schema change.
- **PHASE 4 — PROOF / CLEANUP:** Counter JWT SQL scope PASS. SQL mock inserted quantity 24 at the Store TEST rack and 11 at Warehouse TEST rack with matching location_id; transaction ROLLBACK. Live cleanup: TEST locations 0, products 0, mock entries 0, temporary Warehouse assignment 0, permanent Store assignment 1. Final Counter scope: only Store, all_locations=false.
- **BROWSER LIMITATION:** no real Counter browser session was available. SQL-backed test is not represented as a browser E2E. Unit/Source passed at code/test HEAD; browser workflows and follow-up Actions are recorded in Reports/TASK_G20A3_FINAL_REPORT.md and current run evidence.
- **REPORT / QA:** Reports/TASK_G20A3_FINAL_REPORT.md (≤300 lines) and tests/QA_G20A3_final_rollback.sql. No new table/column/migration; no Admin, Supervisor, Items, Clients, Control, P1 or G17 scope changes.
- **MILESTONES:** M-01 → M-29 definitions preserved. M-30 records assignment-first Store/Warehouse-only root behavior and smart location flow. M-30 Owner acceptance is pending; its strict root policy supersedes only the old geographic-branch fallback aspect of historical M-29.
- **DEFERRED:** P1-IDENTITY, SEC-65-RLS and COUNTER-ASSIGNED-OP were not modified. Added G20A3 Owner Catalog/CLICK_OK blocker with exact security error and remediation.
- **OWNER CLICK_OK:** PENDING — step 3 (known item search) is blocked until Owner creates TEST products through the authorized catalog; browser steps 1, 2 and 5 still require live session confirmation. Do not mark full demo PASS before this checklist is completed.
---

### Historical baseline — G20-A (2027-01-02)

- **IMPLEMENTATION COMMIT:** `ed7240303e2700b984441bc360443ba022f0a7aa` (Counter source, Unit/E2E tests, rollback QA).
- **ROOT CAUSE:** Counter assignment had `location_id=NULL`; RPC validly returned `all_locations=true, location_ids=[]`; `loadLocations()` rejected the operation-wide result, leaving `counterLocationScopeReady=false` and every count field disabled.
- **FIX:** permit a fallback only to the exact `count_sessions.branch_location_id` when the assignment scope is operation-wide, `site_location_id` is NULL, and the loaded root is type `branch`. Other cases remain fail-closed.
- **LIVE SQL QA:** authenticated Counter direct count insert under the session branch succeeded; the AFTER INSERT trigger changed `planned→active`; transaction rolled back; residual QA rows = 0 and session returned to `planned`.
- **NO DB SHAPE CHANGE:** no tables, columns, migrations, RLS policies or grants changed by G20-A. Existing server scope and insert guards remain authoritative.
- **REPORT:** `Reports/TASK_G20A_UNLOCK_COUNTING_REPORT.md`; Phase 0 exact source/SQL evidence: `Reports/G20A_PHASE0_DIAGNOSIS.md`.
- **OWNER CLICK_OK:** PENDING — three-step live Counter checklist in the G20-A report.
- **CI SAME HEAD `18c6ccef7bfa336cbf143d34b778deeb00dc8efd`:** Quality #2040 SUCCESS — 410 Unit PASS + 97 Browser PASS / 6 SKIP; Counter #1281 SUCCESS — 410 Unit PASS + 96 Browser PASS / 7 SKIP. Both G20-A Browser suites completed successfully.

### G20-A Phase 0 — Diagnosis Quality & Delight

| dimension | 1–5 | evidence | before → after |
|---|---:|---|---|
| Functional | 4 | Live JWT scope + session/assignment/location SQL + source gate proved A. | Frozen 2 → diagnosed 4 |
| Visual / UX | 2 | All Counter fields inherited one blocked state. | 2 → 2 |
| Delight | 1 | Assigned Counter could not start the first item. | 1 → 1 |
| Competitive | 2 | Assignment-first workbench stopped before productive action. | 2 → 2 |

### G20-A Phase 1 — Unlock Quality & Delight

| dimension | 1–5 | evidence | before → after |
|---|---:|---|---|
| Functional | 4 | Authenticated Counter SQL insert + auto-active + rollback; dedicated Browser E2E and Unit contracts committed. | Frozen 2 → 4 |
| Visual / UX | 4 | Branch-only fallback message and active ordered fields; other scopes remain blocked. | 2 → 4 |
| Delight | 4 | First count can follow assignment without a missing internal root stopping branch selection. | 1 → 4 |
| Competitive | 3 | Practical assignment-first path; no independent comparative benchmark. | 2 → 3 |

**Regression:** M-01 → M-28 preserved. M-29 is registered for the operation-branch fallback; see `Reports/ACCEPTED_MILESTONES.md`.
**Deferred:** `Reports/DEFERRED_ITEMS.md` unchanged.

---

## Historical baseline — G19C-2A-FIX (2027-01-01)

### Phase 0 — Constitution Quality & Delight Card

| dimension | 1–5 | evidence | before → after |
|---|---:|---|---|
| Functional | 4/5 | Principle 12 + Law 9 committed before code. | 4 → 4 |
| Visual / UX | 4/5 | Constitution-only; app UI unchanged. | 4 → 4 |
| Delight / الإبهار | 4/5 | Owner-approved measurable leap declared. | 4 → 4 |
| Competitive vs Linear/Vercel/Notion | 4/5 | Evidence-based competitive gate formalized. | 4 → 4 |

### Phase 1 — Diagnosis Quality & Delight Card

| dimension | 1–5 | evidence | before → after |
|---|---:|---|---|
| Functional | 4/5 | UI/RPC/RLS gate, active setter and counted_at schema proven from source + SQL. | 2 → 4 |
| Visual / UX | 4/5 | Planned disabled CTA and manager blocked message located. | 2 → 4 |
| Delight / الإبهار | 4/5 | One avoidable start click quantified. | 1 → 4 |
| Competitive vs Linear/Vercel/Notion | 4/5 | Activation handoff diagnosed; time KPIs remain gap. | 2 → 4 |

### Phase 2 — Remove Start Gate Quality & Delight Card

| dimension | 1–5 | evidence | before → after |
|---|---:|---|---|
| Functional | 3/5 | Known/unknown/count/recount/correction paths aligned; assigned-tree read/write RLS helpers retained; final Unit and dual Browser CI PASS. | 2 → 3 |
| Visual / UX | 4/5 | Planned Today CTA enabled; future/overdue planned cards actionable. | 2 → 4 |
| Delight / الإبهار | 4/5 | Both known and unknown count no longer require manager start. | 1 → 4 |
| Competitive vs Linear/Vercel/Notion | 4/5 | Assignment-first flow removes coordination step. | 2 → 4 |

### Phase 3 — First-Entry Auto-Active Quality & Delight Card

| dimension | 1–5 | evidence | before → after |
|---|---:|---|---|
| Functional | 3/5 | Staging trigger/function/ACL readback; Golden QA PASS; auto-active E2E PASS in both CI workflows. | 2 → 3 |
| Visual / UX | 4/5 | No additional UI control; server transition after successful save. | 3 → 4 |
| Delight / الإبهار | 4/5 | First valid count activates planned automatically. | 2 → 4 |
| Competitive vs Linear/Vercel/Notion | 4/5 | Status derives from count event, not admin workflow. | 3 → 4 |


### Phase 4 — Derived Time KPI Quality & Delight Card

| dimension | 1–5 | evidence | before → after |
|---|---:|---|---|
| Functional | 3/5 | Staging time-KPI function applied; unit contract committed; sample SQL and dual CI pending P5. | 2 → 3 |
| Visual / UX | 4/5 | Supervisor and Admin operation-member views include matching read-only time metrics. | 3 → 4 |
| Delight / الإبهار | 4/5 | Counter productivity derives from entries, not manager-entered clocks. | 2 → 4 |
| Competitive vs Linear/Vercel/Notion | 4/5 | Adds per-member active time, entries/hour, item cadence and idle gaps. | 2 → 4 |



### Phase 5 — Golden QA & Dual CI Certification

| dimension | 1–5 | evidence | before → after |
|---|---:|---|---|
| Functional | 4/5 | Golden QA known/unknown entry, lifecycle, time calculation; rollback residuals 0; Quality 408 Unit + 95 E2E PASS; Counter 408 Unit + 94 E2E PASS. | 3 → 4 |
| Visual / UX | 4/5 | Browser verifies planned counter flow, terminal lock and Admin KPI surface. | 3 → 4 |
| Delight / الإبهار | 4/5 | Assigned → first count → active without manager wait; one transition only. | 3 → 4 |
| Competitive vs Linear/Vercel/Notion | 4/5 | Assignment-first workflow and per-member productivity/idle metrics certified in both gates. | 3 → 4 |

**Status:** DONE — Golden QA PASS, five residual groups 0, Quality #2023 SUCCESS (95/6), Counter #1264 SUCCESS (94/7), both at app/test HEAD `e6f06b54`.

### Phase 6 — Final Handover & Authority Sync

| dimension | 1–5 | evidence | before → after |
|---|---:|---|---|
| Functional | 4/5 | Final report, current state, accepted milestones M-26→M-28, phase closure addenda synchronized. | 3 → 4 |
| Visual / UX | 4/5 | Evidence and offline-time limitation are explicit; manual Owner acceptance is not falsely claimed. | 3 → 4 |
| Delight / الإبهار | 4/5 | One clear handover point; no completed implementation repeated. | 3 → 4 |
| Competitive vs Linear/Vercel/Notion | 4/5 | Engineering evidence linked to actual commits, database migration ledger and successful workflows. | 3 → 4 |

**Status:** DONE — report `Reports/TASK_G19C2AFIX_FINAL_REPORT.md`; Card 4.8; CURRENT_STATE and milestones synchronized. Owner CLICK_OK remains a manual acceptance item only.

### Historical baseline — G19B (2026-12-31)

### G19B — COUNTER-ASSIGNED-OP FIXED / GOLDEN QA + BOTH CI PASS / OWNER CLICK_OK PENDING (2026-12-31)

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

- **LAST LVE:** TASK G19A — فصل الفروع الجغرافية عن المواقع الداخلية في Clients، وإعادة استخدام محرر G18 من Operations Edit ضمن فرع العملية.
- **BASELINE:** G18 app/test f750d8354f33de4880c2f65d68c04d05a14e410e؛ G19A baseline docs 046be9ee173b5000ba97b4dac0ef9330855facb5.
- **COMMITS:** Clients split 67bb0ef08559d5e3582c80ceda041d9985547d3c؛ Operations Edit reuse 91b07919536d2ca14fcc4cb847e5a0b93bf24aa6؛ G19A tests + Golden QA b2ee6026f0d0ab0b49779cff45e0743872ed29e؛ docs/milestones commit follows.
- **DIAGNOSIS:** محرر G18 كان يعرض branch وsite/store/warehouse/floor/department/zone/aisle/rack/shelf/bin داخل نموذج وجدول واحد بلا فصل بصري يوضح الفرق بين فرع العميل والمستويات الداخلية.
- **CLIENTS:** قسم «الفروع الجغرافية» مستقل للقراءة فقط بالنص «فروع العميل الجغرافية — لا تُعدّل من هنا»، وإنشاء الفرع الجغرافي له نموذج منفصل. قسم «المواقع الداخلية لهذا الفرع» يعرض شجرة قابلة للطي؛ النوع والأب والإضافة والاستيراد مقيدة بالفرع المحدد.
- **OPERATIONS EDIT:** أضيف قسم «المواقع الداخلية للفرع» ويستخدم renderer G18 المشترك renderLocationTreeEditor. يمرر project_id وbranch_location_id للعملية إلى openClientLocations. عند غياب الفرع تظهر «حدد الفرع أولاً» ولا يوجد fallback عام. ينتظر فتح المحرر اكتمال Promise الإغلاق/الحفظ ثم يعيد تحميل الشجرة.
- **G18 PRESERVED:** CSV/XLSX preview/topological upsert، تعديل الاسم مع حفظ الهوية، audit logging، Counter location_id/cache، Supervisor M-10 scope والفروق حسب الموقع. لم يُعد بناء شيفرة Supervisor أو Counter.
- **RPC / DB:** لا توجد CRUD RPC جديدة؛ الكتابة تظل INSERT/UPDATE مباشرة على count_locations تحت RLS القائم. لا جداول أو أعمدة أو migrations أو RPCs أو RLS/GRANT changes.
- **RLS:** INSERT/UPDATE الحاليان Owner أو location.manage. M-10 وM-19 محفوظان.
- **TESTS:** Clients split E2E، geographic-branch creation + internal import/edit E2E، Operations Edit → shared editor → shelf E2E على 390×844، source/unit contracts، واختبارات G18 Supervisor/Counter الحالية.
- **GOLDEN QA:** tests/QA_G19A_internal_locations_branch_scope_rollback.sql PASS على rawaea-staging؛ BEGIN/ROLLBACK؛ qa_g19a_residual_rows=0؛ RLS enabled؛ parent hierarchy unchanged.
- **CI:** Quality `52890223967` SUCCESS — Browser 84 PASS / 5 SKIP (1 flaky passed on retry)؛ Counter `52890224008` SUCCESS — Browser 84 PASS / 6 SKIP. Both Browser steps completed.
- **REGRESSION:** M-01 → M-19 محمية؛ M-20 يضيف الفصل وإعادة الاستخدام. لا تغييرات على Counter / Supervisor / Items / Control / P1 / G17.
- **SCORES:** Functional 4/5؛ Visual 4/5؛ Competitive 3/5. لا يُدّعى قبول بصري فعلي دون Owner CLICK_OK.
- **OWNER CLICK_OK:** PENDING — ست خطوات Staging في Reports/TASK_G19A_LOCATIONS_CLARITY_REPORT.md.
- **REPORT:** Reports/TASK_G19A_LOCATIONS_CLARITY_REPORT.md.
- **NEXT:** Owner CLICK_OK على Staging. قيد G18 الخاص بالـsoft archive ما زال PARTIAL وخارج قرار G19A.

### Historical baseline — G18 CORE MVP (2026-12-31)
## G18 — CORE MVP IMPLEMENTED / PARTIAL ARCHIVE GAP (2026-12-31)

- **LAST LVE:** TASK G18 — Admin internal location tree, CSV/XLSX upsert, Counter Shelf/Rack/Bin selection + location_id, Supervisor scoped assignment/variance.
- **BASELINE:** main HEAD at task start `d0d03450c77c64fe29d5aff9a5768d3e432b01b6`.
- **APP / TEST HEAD:** `f750d8354f33de4880c2f65d68c04d05a14e410e`; docs sync follows.
- **COMMITS:** Tree `26df8d21`; import `50fe8398`; Counter `636526ac`; tests/QA/fixes `3dddf76a`, `9b6094ca`, `5ec072f5`, `7f5107cc`, `f750d835`.
- **CI QUALITY:** `52858636859` SUCCESS — 396 Unit/Source PASS; Browser E2E 84 PASS / 0 FAIL / 5 SKIP.
- **CI COUNTER:** `52858636778` SUCCESS — 396 Unit/Source PASS; Browser E2E 83 PASS / 0 FAIL / 6 SKIP.
- **G18 E2E:** Admin tree + CSV + real XLSX upsert; child-before-parent import; Supervisor Bin scope; Counter Bin selection + IndexedDB cache + location_id save.
- **REGRESSION:** M-01 → M-18 PASS; M-19 added for internal location tree/import/counter/supervisor flow.
- **GOLDEN QA:** `tests/QA_G18_internal_locations_rollback.sql` PASS on `rawaea-staging`; BEGIN/ROLLBACK; `QA_G18_` residual rows = 0; RLS enabled.
- **DB SCOPE:** no new tables/columns/migrations/RPCs and no RLS changes. Admin direct writes remain gated by Owner or `location.manage`; Supervisor/Counter read scope remains enforced.
- **PARTIAL LIMITATION:** `count_locations` has no `is_active/status/deleted_at/archived_at`; multiple operational FKs use RESTRICT. Soft delete is not implemented; hard delete is intentionally not exposed.
- **OWNER CLICK_OK:** READY for real create/import/count/variance check; actual Admin account + real branch verification remains manual. Soft archive requires separate schema decision.
- **REPORT:** `Reports/TASK_G18_INTERNAL_LOCATIONS_REPORT.md`.
- **NEXT:** Owner CLICK_OK for the core audit flow; keep G18 row PARTIAL until a safe soft-archive design is separately approved.
---

## Historical baseline — G16B-CLOSE-2 — COMPLETE / ALL G16-B PHASES DONE (2026-12-30)

- **LAST LVE:** G16B-CLOSE-2 — Mobile proof, skeleton/retry/pull-refresh, dark mode/accessibility, competitive review and final regression gate.
- **BASELINE:** CLOSE-1 main HEAD `681825fdb9c4aadf4a88b88e7c568a45042db35a`.
- **VERIFIED APP / TEST HEAD:** `a9870030e1a43eea649b1d5745e3014f00b717b2`; Supervisor implementation commits: Phase4 `e86c578c69ded1b9a1562e51a28229117449cd65`, Phase5 `af80fbc8640c1c3d5e055edd7cfbd322df0e2ff5`; Mobile proof test `789429f9bb9b8af7f3eb1c2ea1dcdd7cbbd67fc7`.
- **CI QUALITY:** run `52840473775` SUCCESS — 393/393 Unit/Source PASS; Chromium Browser E2E 82 PASS / 0 FAIL / 5 SKIP / 0 flaky.
- **CI COUNTER:** run `52840473728` SUCCESS — 393/393 Unit/Source PASS; Chromium Browser E2E 81 PASS / 0 FAIL / 6 SKIP / 0 flaky.
- **NEW TESTS:** 390×844 card proof; skeleton/retry/pull-refresh on Today/Team/KPIs; dark mode/contrast sample/focus/reduced-motion/RTL/44px targets. All three ran and passed in both Browser suites.
- **G16-B PHASES:** Phase 0 DONE; Phase 1 DONE; Phase 2 DONE; Phase 3 DONE; Phase 4 DONE; Phase 5 DONE; Phase 6 DONE; Phase 7 DONE; Phase 8 DONE.
- **REGRESSION:** M-01 → M-18 PASS; M-01 → M-15 retained; M-16 mobile cards; M-17 loading/retry/pull; M-18 dark/a11y/RTL.
- **AFTER-SCORES:** Functional 4/5 (baseline 4); Visual 4/5 (baseline 2); Competitive 3/5 (baseline 2).
- **GOLDEN QA:** `tests/QA_G16B2_supervisor_mobile_refresh_theme_rollback.sql` PASS; BEGIN/ROLLBACK; `QA_G16B2_` residual rows = 0.
- **SCOPE:** main only; Supervisor app/tests/docs only; no G18 work was included in G16B.
- **OWNER CLICK_OK:** READY / PENDING; visual acceptance checklist in `Reports/TASK_G16B_FINAL_REPORT.md`.
- **REPORT:** `Reports/TASK_G16B_FINAL_REPORT.md`.

---

## Historical baseline — G16A4-HOTFIX — IMPLEMENTED / GOLDEN QA + BOTH CI PASS (2026-12-29)

- **LAST LVE:** G16A4-HOTFIX — Team selectors/add/remove restored; Team presence simplified.
- **CODE / TEST HEAD:** e059fbd037e2b48fca603d243fe3026e13db05be on main.
- **DIAGNOSIS:** Regression introduced by c6499521be441b30beda7cb1126d5fc310d269ff: it discarded branch_location_id fallback. Staging has a valid branch root, 2 counter candidates and 0 internal child locations.
- **SELECTS / ADD / REMOVE:** PASS — root helper uses site-or-branch; all-operation option remains enabled when no internal locations exist; E2E covers scoped internal descendants; add/remove/history pass.
- **PRESENCE:** PASS — «حضور الفريق» only displays member, connected/disconnected and last seen. Device list and queue/sync sub-block removed from Team. Counter device/presence telemetry retained.
- **GOLDEN QA:** PASS — tests/QA_G16A4H_team_hotfix_rollback.sql, authenticated Supervisor add/remove lifecycle, Snapshot/audit verified, BEGIN/ROLLBACK, QA residuals = 0.
- **CI:** Quality Gate 52454069020 SUCCESS (388 Unit/Source PASS; 78 Browser PASS / 0 FAIL / 5 SKIP). Counter Quality 52454068967 SUCCESS (388 Unit/Source PASS; 77 Browser PASS / 0 FAIL / 6 SKIP).
- **NO DB SCHEMA CHANGE:** No new tables/columns, migration, RLS or GRANT changes. No shelf-photo/Storage history deleted.
- **SCOPE:** main only; D1–D5, D-RLS, D-EmptyState, Law 6, Principle 11 preserved; no G16-B/G17.
- **REPORT:** Reports/TASK_G16A4_HOTFIX_REPORT.md. **OWNER CLICK_OK:** PENDING — complete its Team checklist §11.

---

## Historical baseline — G16-A-FIX-4-CLOSE — IMPLEMENTED / GOLDEN QA + CI PASS (2026-12-29)

- **LAST LVE:** G16-A-FIX-4-CLOSE — E2E #1747/#1827, D3 server policies, D-WAIVER, Golden QA and both CI workflows closed successfully.
- **VERIFIED CODE/TEST HEAD:** `fb09fbf583b25960218bd667fa0d39e88c17b09d`; this report/state sync is documentation-only and follows that code/test commit.
- **BASELINE:** G16-A-FIX-3 `96904ecbeaee8c4fe6a9fc2d47b3312ce4dc0e9a`. Preserve approved D1–D5, D-RLS, D-EmptyState, Law 6 and Principle 11.
- **E2E #1747:** PASS — authoritative roster reload occurs before assignment rendering; removal Snapshot contract is represented by the test mock.
- **E2E #1827:** PASS — D1 telemetry is visible; approval/waiver controls and Supervisor waiver calls are absent.
- **D3:** PASS — removed `count_shelf_images_insert` and `shelf_images_counter_upload`; retained SELECT, limited DELETE, private bucket and historic data.
- **D-WAIVER:** PASS — platform Owner or Admin with `app.admin.access` + `device.manage` only; Admin waiver caller remains. Assigned Supervisor is denied even when role includes `device.manage`.
- **GOLDEN QA:** PASS — `tests/QA_G16A4_device_removal_rollback.sql` executed on Staging with BEGIN/ROLLBACK; 13 residual categories = 0.
- **CI:** Quality Gate #52444395259 SUCCESS (77 browser PASS / 0 FAIL / 5 SKIP; 387/387 Unit/Source). Counter Quality #52444395251 SUCCESS (76 browser PASS / 0 FAIL / 6 SKIP; 387/387 Unit/Source).
- **STAGING:** seven relevant FIX-4 migrations applied: `20261229011403`, `011807`, `014043`, `014810`, `015740`, `033408`, `033453`.
- **OPEN MANUAL ACCEPTANCE:** physical phone/device identity, Storage Persist grant, Wake Lock behavior, live Owner/Supervisor Staging visual review and Owner CLICK_OK remain PENDING.
- **LIMITS:** authenticated SQL RLS denial was tested; external HTTP upload was not. SELECT policies remain, but Staging has zero historic shelf metadata rows and zero shelf objects. No live Admin browser waiver action was exercised.
- **SCOPE:** main only; no new tables/columns; no G16-B/G17; no historic shelf data or Storage objects deleted.
- **REPORT:** `Reports/TASK_G16A_FIX4_REPORT.md`. **OWNER CLICK_OK:** PENDING — follow its 8-step checklist.


---


## 1. BUSINESS (WHAT WE ARE)
B2B logistics consulting agency. Global hypermarkets (Carrefour, Panda, Othaim) hire us for massive audits:
90,000+ items · multiple floors/warehouses · hundreds of concurrent counters · multiple clients in parallel.
**Final deliverable per task:** Excel to client = counted quantities + units + variances (Shortage/Overage) vs book balance. **No images in Excel** (images are operational only).

## 2. THE FOUR APPS (ROLES — STRICT)
- **Admin (`countflow-admin.html`)** — Owner/Manager ONLY. Creates clients, imports items, creates tasks, assigns teams, exports Excel. Full CRUD for Owner.
- **Supervisor (`Countflow-supervisor.html`)** — Field lead. Own project ONLY. Heatmap + variance drill-down + team management + sync monitor. Does NOT create accounts or import.
- **Counter (`countflow.html`)** — Field soldier. 3 separate fields: Branch → Shelf → Item. Fast. Offline (IndexedDB). Sees own data only.
- **Control (المراقب)** — Separate monitoring app. Read-only. All projects, all variances, live sync.

**Owner is NOT a separate tab.** Owner = permission state (full CRUD inside the same tabs). No "Owner Cockpit" tab.

## 3. THE 13 GOVERNING PRINCIPLES (NEVER BREAK)
1. Barcode = item identity (no duplicate items).
2. No "Global Catalog" concept; items exist linked to a client OR unlinked (future prep).
3. 3 separate input fields (Branch → Shelf → Item) — never a unified field.
4. Unknown barcode → saved directly in `count_entries` (`product_id = NULL`, `raw_barcode`). No temp tables. DB Trigger auto-links later.
5. Direct sync — no approval cycle.
6. Privacy: Counter = own data · Supervisor = own project · Owner = all.
7. Owner = absolute authority (CRUD + correction).

   **Status semantics:** `removed` is a relationship-removal event, not an account or project-membership status. Operation removal marks the applicable team snapshot `removed` + `removed_at`; the historical `count_assignments` row remains `paused`. Effective availability is recalculated globally and is `متاح` only when no other open-operation Counter, Supervisor or Recount work remains.
8. Target = variances (Expected vs Counted vs Diff).
9. 5 tabs per app (Admin: Overview, Clients, Operations, Items, Users&Roles; Counter: Today, Count, My Log, Completed, Account).
10. Simple & stunning UX (compete with SAP/Odoo) — no visible complexity for Counter.
11. Identity = user account, not device. App access depends only on account status (نشط / موقوف). Devices are tracking/analytics tools for presence and per-Counter KPIs, never an approval gate.
13. Smart Fields — Every field with synonyms or controlled values MUST be a search-and-select smart combobox: fuzzy/typeahead search existing valid values and choose from a dropdown. Creating a new value is Admin-only, with validation and duplicate/similarity warning. Counter branch/rack/classification/item/unit fields are selection-only: no free-text creation, no new location/rack/unit creation by Counter. Unknown items remain on the existing approved «إضافة صنف مجهول» path; this principle does not bypass that workflow or the database identity rules.

## 12. CONTINUOUS QUALITY, SELF-ASSESSMENT & DELIGHT

Every phase of every task ends with a mandatory **Quality & Delight Card**:

| dimension | 1–5 | evidence | before → after |
|---|---|---|---|
| Functional | … | tests · CI · SQL proof | … |
| Visual / UX | … | compare: Linear · Vercel · Notion | … |
| Delight / الإبهار | … | what the user FEELS or does FASTER | … |
| Competitive vs Linear/Vercel/Notion | … | one-line gap to close | … |

**RULES:**
- No phase closes without the card — the Owner reads it in every report.
- Any dimension < 4 → fix within scope, OR record 🔴 DEFERRED_ITEMS with a fix plan.
- Scores are recorded BEFORE and AFTER — no improvement claim without both.
- «No fake delight» — every score has evidence (file · test · screenshot · run ID).
- The final report of every task includes the consolidated card of ALL phases.

**Mandatory block in every prompt — pasted by Owner, kept by CTO.**


## 4. THE 9 LAWS (OPERATIONAL — NON-NEGOTIABLE)
1. `main` ONLY. No branches. No new tables. No guessing columns (inspect `information_schema` first).
   **Exception (Owner-approved additions):** New Edge actions or status values that are **necessary, non-breaking, and consistent with existing schema** may be added with explicit Owner approval — **no new tables, no schema breaking**. Document in the report.
2. Atomic steps: after each → update `CURRENT_STATE.md` + update §0 LIVE STATE + write report + commit + STOP.
3. Golden QA Protocol: create `QA_` → verify via SQL/RPC → delete `QA_` → prove `SELECT count(*) = 0`.
4. Every phase ends with `Reports/FINAL_EXECUTION_REPORT_LVE-….md` (or `PHASE_X_REPORT.md`).
5. No fake verification. No broken code on session expiry. If blocked → STOP and report, do not guess.
6. Complete removal: before removing any feature, grep source/tests and inspect pg_proc + information_schema for consumers. Remove all parts in the same task — UI, JS, RPC, tables, data and tests. No partial removal and no deferred leftovers. Preserve an explicit owner-approved data-retention exception; do not delete retained shelf-photo history under D3.
7. Protect accepted milestones. End of every task = update ACCEPTED_MILESTONES + run its regression tests as a gate before the next edit. Before touching accepted behavior → run its test. Fail → STOP and report. No silent regressions.
8. Competitive quality standard. Every phase self-assessment MUST rate functional quality (1–5), visual quality (1–5), and competitive rank against Linear / Vercel / Notion (1–5). If any rating is below 5/5, fix the gap in the same task when in scope; otherwise record 🔴 debt in DEFERRED_ITEMS.md with the exact remediation plan and evidence. Record before/after ratings; do not claim 5/5 without specific test/source/visual evidence.

## 9. REAL LEAP — NOT COSMETIC INCREMENT

- No task may be a letter / word / attribute change.
- Every task must produce a **MEASURABLE LEAP**:
  (a) a complete feature end-to-end, OR
  (b) removal of real complexity, OR
  (c) a real jump in experience / performance.
- Each task states in Phase 0: **«THE LEAP = …»** — and proves it in the final report with before/after evidence.
- If a task is genuinely small → merge into a bigger task instead of wasting a cycle.
- The Owner's question at every close: **«هل نحن في المرتبة الأولى تنافسياً؟»**
  If no → the gap is recorded as 🔴 with a plan to the top rank.

**No-deferred-without-record rule:** every postponed item MUST be in Reports/DEFERRED_ITEMS.md with id, title, reason, priority (🔴/🟡/🟢), date, status and reference. No exception.
**Re-evaluate before starting:** before executing any deferred item, verify it is still needed against the current product vision and priority. If obsolete, move it to «مُلغى» with the evidence/reason; do not implement stale backlog by default.

## 5. HISTORICAL MISTAKES (DO NOT REPEAT)

### Data Awareness — Owner directive (G20-A3-v3)
- All current Staging data is TEST/HISTORICAL and may not reflect the current product vision; existing rows may be incomplete, stale or wrong.
- Previous assistants did not clean up every historical artifact. Reports are evidence of past observations, not proof of current live state.
- Re-query the actual database before every data-dependent decision; inspect the current session, assignment, membership/role, hierarchy and product rows.
- Goal: verify that the data pattern is valid for the real system, not simulate a successful workflow using invented fixtures.
- When data is ambiguous or conflicts with the Owner's description, stop and ask the Owner. Do not create, repair, reassign or reinterpret operational data by assumption.

- 17 branches created & abandoned → `main` only.
- Skeleton UX without stunning UI.
- Single "unified" barcode field instead of 3.
- Temp tables (`count_pending_intakes`) instead of direct `count_entries`.
- Abandoned/broken code when session expired.
- Fake verification (claims without SQL/code proof).
- "Owner Cockpit" as separate tab (wrong — Owner is a permission).
- Duplicate barcodes / auto-link choosing first match blindly (OPEN: P1 identity contract).
- Reading only the last 200 lines of CURRENT_STATE without checking the phase reports.
- Blocking the whole task on a single unprovable element instead of dropping it with documentation.

## 6. CURRENT STATUS — HISTORICAL (VERIFY WITH CURRENT_STATE.md)
**Phase 1 — RLS Policies (Owner CRUD, Supervisor isolation, Counter append-only):**
- Status: VERIFIED (14/14 PASS) — may be re-opened by LVE-849/850.
- **Evidence reports:** `Reports/PHASE_1_QA_VERIFICATION.md`, `Reports/PHASE_1_REPORT.md`.

**Phase 2 — Supervisor Drill-Down UI (Heatmap → Variance modal):**
- Status: CLOSED (Owner click confirmed: expected 100 / counted 80 / variance -20).
- **Evidence reports:** `Reports/PHASE_2_FINAL_VERIFICATION.md`, `Reports/PHASE_2_REPORT.md`, `Reports/PHASE_2_BROWSER_CLICK_CONFIRMATION.md`.

**Phase 3 — Owner tools consolidation + CI + Owner Cockpit:**
- Part 1 (CI fix): CLOSED — commit `614bb965`.
- Part 2 (Owner Cockpit + Owner CLICK_OK + QA cleanup): PENDING — QA_P3 present.
- **Evidence reports:** `Reports/PHASE_3_CI_FIX.md`, `Reports/STATE_CONFLICT_RESOLUTION.md`.

**Phase 4:** physical-device acceptance OPEN.
**Phase 5:** usability acceptance OPEN.
**Phase 6:** OPEN.

**Related-reports index (read only the ones for your phase):**
- Overview simplification: `TAB_OVERVIEW_STUDY.md`, `TAB_OVERVIEW_REDESIGN.md`
- Permissions: `PHASE_1_QA_VERIFICATION.md`, `PHASE_3_PERMISSION_FIX.md`
- CI / workflows: `PHASE_3_CI_FIX.md`
- Barcode identity / duplicates: the P1 report in `CURRENT_STATE.md` LVE-850 section

> Authoritative status is in `CURRENT_STATE.md`. This section is context only.

## 7. DEFERRED ITEMS
> All postponed items live in Reports/DEFERRED_ITEMS.md.
> Card §7 = index only. Details → DEFERRED_ITEMS.md.
> Rule: No deferred item without a record.

## 8. WHAT TO READ (AND WHAT NOT)
**Always read (small):**
- `Reports/00_TAKEOVER_CARD.md` (this file)
- `CURRENT_STATE.md` — the last ~200 lines (live state)
- `Reports/HANDOVER_SNAPSHOT.md` (if

 present)

**Read only when the task needs them:**
- `Reports/CONSTITUTION.md` (for rules)
- The related-reports index (§6) — pick the ones for your phase.
- Task-specific reports named in your assignment.

**Do NOT read:** full history, all old LVE reports, huge admin_sections unless the task is about them. Long reads waste your session — read in slices if needed.

## 9. HOW TO UPDATE THIS CARD (who/when)
At the end of every commit (before push to `main`):
1. Update **§0 LIVE STATE** (LAST LVE, commit, gap, next step, QA list, CI status, updater).
2. Update **§6** evidence links if the phase status changed.
3. If a new debt appeared → add to **§7**.
4. Commit this file in the same commit as your work (or an immediately following docs commit).
5. The next assistant MUST trust §0 + CURRENT_STATE.md only — never guesses.

## 10. FIRST REPLY — 8 LINES (EXACT FORMAT)
```
- LAST LVE: [number + title from CURRENT_STATE.md — or UNKNOWN if truly absent]
- RULES: [the rule about new tables and branches — quoted]
- THE APPS: [4 apps + 1-line role each]
- CURRENT OPEN GAP: [1 line from CURRENT_STATE.md]
- QA PROTOCOL: [3 steps in 1 line]
- OATH: "I have read the Takeover Card and CURRENT_STATE. I commit to the 5 Laws. I am ready for the execution prompt."
```

## 11. IF YOU CANNOT READ / IF SOMETHING IS UNCLEAR
- Cannot read a file → reply: `BLOCKED: cannot read <path>. Need Owner to paste or split.`
- Contradiction between files → **STOP and ask**. Do NOT guess, do NOT invent.
- Missing number → say `UNKNOWN`; do not fabricate.
- Unprovable source → drop that element and document (do not block the whole task).

## 12. OWNER'S PREFERENCES (from long dialogue)
- SIMPLE UX. "ما قل وكفى خير مما كثر وألهي".
- Future-proof: dozens of operations now, thousands over time.
- Rejects the term "ملف التكليف" → use "مهمة/عملية".
- Rejects Owner as separate tab → permission only.
- Wants Variance visible with all locations + image for verification.
- Wants Excel WITHOUT images.
- Wants Control app as read-only, all-projects monitor.
- Owner performs one manual browser click when Playwright unavailable (Owner CLICK_OK).
- Zero noise: no charts, no long tables on Overview; 4 numbers + team line + attention list only.
```

---


### TASK D2 CLOSURE — 2026-12-20
- Edge deployed and post-deploy source-verified: `counting-provision-member` v15; `unlink_membership` present; JWT verification remains enabled.
- Live QA not run: no authenticated Owner Edge invocation path available. QA_D2 rows are 0 because no fixture was created; no audit row exists to verify.
- CI run 50563615184: 311/311 unit/source pass; browser 55 pass / 2 fail / 5 skipped; overall FAIL.
- CI run 50563615189: 311/311 unit/source pass; browser 54 pass / 2 fail / 6 skipped; overall FAIL.
- Owner CLICK_OK remains pending. Production Owner page snapshot shows the new Manage button, but row click/modal/unlink was not performed.
- Detailed evidence: `Reports/TASK_D2_USERS_UI_REPORT.md`; current state: `CURRENT_STATE.md`.


### TASK D2-FINAL UPDATE — 2026-12-20
- SQL fallback (2B): QA Counter status became `removed`; manual audit id 3186 has `member.unlinked` / `actor_id=NULL`; trigger audit id 3185 records the update. Not an Edge invocation.
- Edge v15 runtime Owner-protection and last-supervisor guards remain not live-tested. Static source-contract test #205 passed on both runs.
- Cleanup: 0 QA rows in count_projects, count_members, count_audit_log, count_user_audit_log, count_user_accounts, and auth.users.
- CI Unit/Source: 311/311 PASS (runs 50563615184 and 50563615189). Browser: SKIP for this closeout; previous failures remain documented.
- Owner CLICK_OK is READY / PENDING.
- Full evidence in `Reports/TASK_D2_USERS_UI_REPORT.md`; current handoff in `CURRENT_STATE.md`.

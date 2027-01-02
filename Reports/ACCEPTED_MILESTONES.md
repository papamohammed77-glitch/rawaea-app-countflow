# CountFlow — Accepted Milestones

**Rule:** Every accepted behavior is recorded. Before any edit → check whether it touches a milestone → run its regression tests → if any fails, STOP and report. A task must update this registry before handoff.

| id | behavior | accepted date | commit | evidence (test/file) |
|---|---|---|---|---|
| M-01 | تبويب Team: قائمتا assignMember / assignLocation تفتحان وتعرضان العدادات المؤهلين والمواقع الداخلية التابعة للعملية فقط. | 2026-12-30 | ac914b0b39b3266a029df9361c2c717e9ed6b0bf | Countflow-supervisor.html: operationLocationRoot / assignableLocationsForSession / renderAssignmentLocationOptions؛ tests/e2e/smoke.spec.ts: G16A4 HOTFIX Team selectors |
| M-02 | إضافة عدّاد من واجهة Team تنشئ/تعيد تفعيل عضوية العداد وتربطه بالعملية. | 2026-12-30 | e059fbd037e2b48fca603d243fe3026e13db05be | count_mission_team_add؛ tests/e2e/smoke.spec.ts: G16A4 HOTFIX Team tab |
| M-03 | إزالة عدّاد تحفظ سجل الإزالة «مزال من العملية» وتزيله من الروستر النشط دون حذف تاريخ العد. | 2026-12-30 | fb09fbf583b25960218bd667fa0d39e88c17b09d | count_mission_team_remove؛ E2E #1747؛ tests/QA_G16A4H_team_hotfix_rollback.sql |
| M-04 | تدوير العدّاد يظهر العضو البديل في الروستر بعد تحديث قائمة الأعضاء قبل الإسنادات. | 2026-12-30 | fb09fbf583b25960218bd667fa0d39e88c17b09d | G16-A-FIX-4 E2E #1747؛ Countflow-supervisor.html: runRotation / loadMembers / loadAssignments |
| M-05 | لوحة الحضور تعرض أعضاء الفريق وحالة الاتصال وآخر ظهور فقط، دون أجهزة أو كتلة مزامنة. | 2026-12-30 | 153236f410e08a0126547d1514b0423deb475c76 | Countflow-supervisor.html: loadPresence؛ tests/unit/countflow-quality.test.mjs: Supervisor Team presence |
| M-06 | لا توجد بوابة اعتماد جهاز تمنع العداد النشط المعيّن من بدء العد. | 2026-12-30 | 2b51de0b4235bd7110e286772f3841b0488116b9 | Migration 20261229011807_countflow_g16a_fix4_remove_device_approval_gate_v1؛ Counter E2E #1827 |
| M-07 | لا يوجد قسم «صور الأرفف» في Supervisor ولا التقاط صور رفوف في مسار Counter؛ منع الرفع الخادمي مع الاحتفاظ التاريخي قائم. | 2026-12-30 | 8411b2786c9b65bb0dca167f2cd4393c3b1503f8 | Countflow-supervisor.html / countflow.html؛ Migration 20261229033408؛ G16-A-FIX-4 report §5 |
| M-08 | Waiver لأجهزة/طابور المزامنة مقصور على Owner أو Admin المخوّل عبر can_manage_session_device. | 2026-12-30 | a541951d8ae0aad34a861f811173e278f51f0c81 | Migration 20261229033453؛ tests/QA_G16A4_device_removal_rollback.sql؛ G16-A-FIX-4 report §6 |
| M-09 | Counter source يطلب navigator.storage.persist ويستخدم Wake Lock أثناء العد فقط، مع تحريره عند الإيقاف. | 2026-12-30 | e059fbd037e2b48fca603d243fe3026e13db05be | countflow.html: requestCounterStoragePersistence / syncCounterWakeLock؛ tests/unit/countflow-quality.test.mjs |
| M-10 | قائمة موقع الإسناد تعرض المواقع الداخلية التابعة للعملية فقط، ولا تستخدم الفرع الجغرافي كخيار داخلي أو fallback عام. | 2026-12-30 | ac914b0b39b3266a029df9361c2c717e9ed6b0bf | Countflow-supervisor.html: assignableLocationsForSession؛ tests/e2e/smoke.spec.ts: branch-root scoped location assertions |
| M-11 | Operations → Today → Team modal: بحث المنصة بالاسم/اسم المستخدم/البريد مع debounce ≤250ms، حالات فراغ دقيقة، ونتائج لا تكشف إلا user_id/display_name؛ الإضافة تبقى عبر C2 RPC. | 2026-12-30 | e8a92eeb2c05f00ca9b1b8ff934d47f9479c0705 | Countflow-supervisor.html:731,871–894؛ tests/e2e/smoke.spec.ts:2084,2110؛ tests/unit/countflow-quality.test.mjs:6884؛ QA_G16A4H2 |
| M-12 | Supervisor primary navigation أربع وجهات مع safe-area وfocus-visible وتنقل لوحة المفاتيح. | 2026-12-30 | 65dbd6d183081b5729f77af89e0ebcbd562db660 | Unit #319 في tests/unit/countflow-quality.test.mjs؛ E2E Supervisor workspace في tests/e2e/smoke.spec.ts:1854 |
| M-13 | Shared bottom sheet موحد accessible لفريق العملية وتفاصيل الصنف والتدوير؛ فتح/إغلاق/Swipe/استعادة التركيز. | 2026-12-30 | 74e73c5ccbd2dc37ef26ec9cf2e8e39214d1e6c3 | Unit #391؛ E2E tests/e2e/smoke.spec.ts:2097–2141 |
| M-14 | Team workspace يعرض 3 مجموعات منفصلة: assignment / roster / history. | 2026-12-30 | 8298971c60f404e7ec066f3fb8e552ad8822fc00 | Unit #320؛ E2E tests/e2e/smoke.spec.ts:1952–2095 |
| M-15 | KPI primary summary يعرض 4 metrics، مع alert metric ديناميكي وتفاصيل progressive disclosure. | 2026-12-30 | 4e483b8c629877c3b0f65dd3a5c3f3a7e0d45fd3 | Unit #320 / dynamic KPI contract؛ E2E tests/e2e/smoke.spec.ts:1854–1937 |

| M-16 | Supervisor Mobile Cards على 390×844: Today operation / Operations / Team member / 4 KPI cards ظاهرة بلا horizontal overflow، وأزرار الإجراء الأساسية ≥44px. | 2026-12-30 | 789429f9bb9b8af7f3eb1c2ea1dcdd7cbbd67fc7 | E2E `tests/e2e/smoke.spec.ts:1952` — viewport 390×844 + overflow + touch targets |
| M-17 | Supervisor loading skeletons للأقسام الأولية، Inline Retry بعد فشل Team/Operations، وPull-to-Refresh في Today/Team/KPIs مع timestamps. | 2026-12-30 | e86c578c69ded1b9a1562e51a28229117449cd65 | E2E `tests/e2e/smoke.spec.ts:2026`؛ Unit `tests/unit/countflow-quality.test.mjs:6963` — مصادر RPC الحالية دون تغيير |
| M-18 | Supervisor system dark mode، focus-visible، reduced-motion، RTL logical properties، وحد لمس 44px. | 2026-12-30 | af80fbc8640c1c3d5e055edd7cfbd322df0e2ff5 | E2E `tests/e2e/smoke.spec.ts:2140`؛ Unit `tests/unit/countflow-quality.test.mjs:6992` — dark + reduced motion + contrast sample + keyboard focus |

| M-19 | Admin/Owner location tree create/update and CSV/XLSX topological upsert; Counter can select/scan assigned Shelf/Rack/Bin and persist location_id offline-capably; Supervisor sees scoped Bin assignment and location-level expected/count/variance. | 2026-12-31 | f750d8354f33de4880c2f65d68c04d05a14e410e | Admin E2E `smoke.spec.ts:6997` (tree + CSV + XLSX + child-before-parent); Supervisor E2E :1494; Counter E2E :4298; Unit :7043,:7060; `QA_G18_internal_locations_rollback.sql`; CI Quality 52858636859 / Counter 52858636778. Soft archive is explicitly excluded because no archive column exists. |
| M-20 | Admin separates geographic branches (read-only in the internal editor; separate geographic creation form) from a selected branch’s internal-location tree/import; Operations Edit reuses the same G18 renderer/editor pinned to the operation project and branch, with no project-wide fallback. Existing G18 Counter and M-10 Supervisor readers remain unchanged. | 2026-12-31 | b2ee6026f0d0ab0b49779cff45e0743872ed29e2 | E2E smoke.spec.ts:5283,7034,5133; G18 Supervisor scope E2E :1494; G18 Counter bin E2E :4298; Unit countflow-quality.test.mjs:3478,7039; Golden QA QA_G19A_internal_locations_branch_scope_rollback.sql. No schema change. Owner CLICK_OK pending. |

| M-21 | Counter Today shows every assigned open operation irrespective of scheduled day (Today / upcoming / past / unscheduled); planned sessions remain locked until Supervisor starts them; current project/member/RLS scope is unchanged. | 2026-12-31 | 0811169027b422cdc539fe331e6ed66ddc945696 | Unit `tests/unit/countflow-quality.test.mjs:315`; Counter E2E `tests/e2e/smoke.spec.ts:3631,3711`; G18 Bin + location_id E2E `:4338`; QA `tests/QA_G19B_counter_assigned_op_rollback.sql`; CI Quality 52897679260 / Counter 52897679277. Live Counter auth E2E skipped because CI credentials are not configured. |
| M-22 | Counter captures a description-only unknown item with optional raw_barcode through offline IndexedDB queue/sync; Owner resolves to existing/new project product; creation accepts SKU or barcode (SKU-only Master trigger supplies CFI barcode); sum all base_quantity entries after linking. | 2026-12-31 | 3cf3666a0b26abd0a27069b5d305533f17c1cb1f | Counter E2E smoke.spec.ts:4343; Admin SKU-only E2E :5029-5144; Unit countflow-quality.test.mjs:332,7120; Golden QA tests/QA_G19C1_integrity_rollback.sql PASS, total11 (prior7+resolved4), SKU-only CFI/catalog link PASS, joins2, orphans0, residual0; Quality 53042967480 (88 PASS/6 SKIP), Counter 53042967230 (87 PASS/7 SKIP). Owner audit suppression unchanged; CLICK_OK pending. |

| M-23 | Supervisor أو Admin يعيّن Counter إلى جذر داخلي واحد من نوع Store/Warehouse؛ يدعم active/new/paused membership؛ Counter يقرأ الجذر وذريته فقط، مع استمرار C2 guard وسياسات RLS الحالية. | 2027-01-01 | `ac2ac626` / `baa42f5d` / `85e14fcd` / `d31f2e10` | Migration `20261231231840_countflow_g19c2a_counter_location_assignment_v1`; Supervisor/Admin source; `QA_G19C2A_counter_location_assignment_rollback.sql`; CI #1998/#1239. |
| M-24 | تدفق Counter الموحّد Today → Counting → My Log → Completed؛ العملية planned تبقى مقفلة ولا تستدعي assignment scope أو تفعّل الحفظ مؤقتًا. | 2027-01-01 | `dc3f470a` / `39ccfc1b` | E2E `smoke.spec.ts:3735–3833`; Quality #1998 / Counter #1239 Browser PASS. |
| M-25 | G19C-1 unknown description-only/offline capture/sync وOwner resolution يعمل تحت الموقع المسند؛ barcode موجود مع `product.name IS NULL` يعرض barcode fallback عندما يكون SKU فارغًا. | 2027-01-01 | `440a58ec` / `dc3f470a` | E2E `smoke.spec.ts:3835,4529,5216`; Golden QA under assigned Warehouse; CI #1998/#1239. |

## G19C-2A — Regression certification (2027-01-01)

- M-01 → M-22 definitions are unchanged; both current Unit/Source suites passed and both Browser suites passed at HEAD `6391573a`.
- M-23 → M-25 are registered only for behavior covered by E2E, Staging rollback Golden QA and the two successful workflows.
- Quality Gate #1998: 92 PASS / 6 SKIP / 0 FAIL. Counter Quality #1239: 91 PASS / 7 SKIP / 0 FAIL.
- Owner live acceptance remains pending; automated Staging/mock evidence is not a substitute for Owner CLICK_OK.


## G19C-2A-FIX — Final certification (2027-01-01)

| id | behavior | accepted date | commit | evidence (test/file) |
|---|---|---|---|---|
| M-26 | الإسناد الداخلي يجعل planned قابلة للفتح والعد؛ أول إدخال count معروف أو مجهول ينقل planned→active مرة واحدة فقط؛ الإدخال اللاحق لا يغير updated_at أو يعيد الانتقال؛ paused/review لا تستأنف تلقائيًا؛ completed/cancelled مرفوضتان. | 2027-01-01 | `2b1e24a7` / `67909671` / `4f683086` / `e6f06b54` | Golden QA `QA_G19C2AFIX`; E2E `smoke.spec.ts:8194`; Quality #2023 / Counter #1264. Supersedes the earlier planned-lock behavior recorded historically in M-24. |
| M-27 | قراءة الموقع وصف العد المرتجع من RPC في planned مقصورة على شجرة الموقع المسند؛ count/recount/correction جميعها تقبل planned/active/paused/review وترفض الحالات النهائية، مع بقاء صلاحيات العضوية والحساب والجهاز والمنتج والموقع. | 2027-01-01 | `38b3a268` / `339ed209` / `44d056e3` / `e6f06b54` | Migrations `counter_location_read_planned`, `counter_entry_read_planned`, `recount_open_states`, `correction_open_states`; Unit source contracts; Golden QA; both CI gates. |
| M-28 | مؤشرات زمن كل Counter مشتقة من counted_at: productive gaps <=300s، idle gaps >300s؛ entries/hour وaverage/median gap وactive duration وidle gap/time في Supervisor وAdmin، من دون إدخال وقت يدوي أو صلاحية جديدة. | 2027-01-01 | `7fc3e41d` / `e6f06b54` | Migration `count_operation_member_time_kpis`; Golden QA deterministic sample; Admin KPI E2E; Unit/source contracts; Quality #2023 / Counter #1264. Offline counted_at reflects sync time under existing freshness policy.
| M-29 | العداد ذو الإسناد التشغيلي `location_id=NULL` يستطيع اختيار جذر `branch_location_id` للجلسة فقط عندما يصرح RPC بـ`all_locations=true`؛ ثم يمسح باركود رف داخل نفس الفرع ويحفظ أول count؛ الجلسة planned تصبح active فقط بعد الإدخال؛ بقية النطاقات تبقى fail-closed. | 2027-01-02 | `ed7240303e2700b984441bc360443ba022f0a7aa` | `countflow.html` loadLocations operationBranchFallback؛ E2E G20-A؛ Unit cache/scope contracts؛ Staging Golden QA `QA_G20A_counting_fallback_rollback.sql` (authenticated Counter; auto-active; rollback; residual 0); Quality #2040 / Counter #1281 SUCCESS. |
| M-30 | Counter يستخدم count_assignments.location_id أولاً لجميع جذور Store/Warehouse المسندة؛ وعند عدم وجود root assignment يستخدم session.site_location_id ثم session.branch_location_id فقط إذا كان الصف الداخلي من نوع Store/Warehouse. يمنع geographic branch؛ يدعم التبديل بين الجذور المسندة، قوائم terminal rack/shelf/bin/zone/floor، تنظيف location draft القديم، وتصنيف/وحدات الصنف الذكية. **التنفيذ مثبت؛ Owner CLICK_OK ليس قبولاً نهائياً بعد.** | 2027-01-02 | 42acf55e / 10b1fabf / cc6fa008 / 74e7232b / d9baa91e / 30fbfe77 | Unit/Source contracts PASS؛ Counter JWT assignment/rack reads؛ SQL count mock على موقعي TEST مع location_id الصحيح ثم ROLLBACK؛ cleanup صفر؛ known-item barcode + live Browser CLICK_OK pending بسبب Owner Catalog gate. |

**Final G19C-2A-FIX CI:** Quality #2023 — 408 Unit PASS, 95 Browser PASS / 6 SKIP; Counter #1264 — 408 Unit PASS, 94 Browser PASS / 7 SKIP. Both SUCCESS at app/test HEAD `e6f06b54cccd78636b81ac36498476044b4cae44`. Golden QA PASS; five residual groups = 0. Manual Owner CLICK_OK remains pending and is not inferred from CI.


## G20-A — Unlock Counting Tab (2027-01-02)

- Phase 0 diagnosis commit: `d67de0ac06081b8936081b73de174b2e80830960`.
- Phase 1 implementation commit: `ed7240303e2700b984441bc360443ba022f0a7aa`.
- M-01 → M-29 definitions remain unchanged as historical records. M-30 adds the stricter assignment-first Store/Warehouse Counter flow and supersedes only M-29's geographic-branch fallback behavior for current Counter root selection.
- Golden QA used a real authenticated Counter JWT, inserted one count row in the transaction, observed `planned→active`, then rolled back; residual QA rows = 0.
- Same-HEAD CI: Quality #2040 SUCCESS (410 Unit + 97 Browser / 6 SKIP); Counter #1281 SUCCESS (410 Unit + 96 Browser / 7 SKIP).
- Owner CLICK_OK remains manual and pending.


## G20-A3-FINAL — Counter multi-location counting flow (2027-01-02)

- Phase 1: permanent Store assignment; temporary Store/Warehouse TEST racks + temporary Warehouse assignment created/read under Counter JWT and removed; TEST product creation blocked by the Owner-only Item Master trigger.
- Phase 2/3: assignment-first Store/Warehouse roots, dropdown-only terminal rack selection, stale draft sanitation, ordinary location switching, active catalog classification filter, product JSONB units, G19C-1 unknown item flow retained.
- Phase 4: authenticated Counter JWT SQL mock saved quantity 24 under Store rack and 11 under Warehouse rack with exact location_id values, grouped per location and ROLLBACK; cleanup results zero TEST rows and preserved Store assignment 1.
- CI: Unit/Source PASS at code/test HEAD 30fbfe77; browser suite status is documented in TASK_G20A3_FINAL_REPORT.md. No real Counter browser login was claimed.
- M-30 is implemented but pending Owner CLICK_OK; known-item barcode demo is blocked until Owner Catalog creates TEST products. M-01→M-29 records remain intact; geographic branch fallback behavior from M-29 is superseded for current Counter root selection.
- Report: Reports/TASK_G20A3_FINAL_REPORT.md; rollback/cleanup SQL: tests/QA_G20A3_final_rollback.sql.


## G16B-CLOSE-2 — Final re-certification at `a9870030e1a43eea649b1d5745e3014f00b717b2`

**CI:** Quality `52840473775` SUCCESS (393 Unit PASS; 82 Browser PASS / 0 FAIL / 5 SKIP); Counter `52840473728` SUCCESS (393 Unit PASS; 81 Browser PASS / 0 FAIL / 6 SKIP). All 18 milestones passed their applicable regression tests. Phase2/4/5 Browser E2E ran in both workflows.

| id | state | final evidence |
|---|---|---|
| M-01 | **PASS** | E2E `smoke.spec.ts:1449,2171` — scoped selectors/locations |
| M-02 | **PASS** | E2E :2171 add counter; Unit :537 |
| M-03 | **PASS** | E2E :1741,2171 removal/history |
| M-04 | **PASS** | E2E :1854 rotation |
| M-05 | **PASS** | E2E :2171; Unit :595,6863 presence |
| M-06 | **PASS** | E2E :3560; Unit :233,497 device telemetry |
| M-07 | **PASS** | Unit :2865,4711 shelf-photo/barcode |
| M-08 | **PASS** | Unit :910 + previous Owner/Admin waiver Golden QA |
| M-09 | **PASS** | Unit :6878 Storage Persist/Wake Lock |
| M-10 | **PASS** | E2E :1449,2171; Unit :6841 |
| M-11 | **PASS** | E2E :2362; Unit :6935 smart search |
| M-12 | **PASS** | Unit #319; Supervisor workspace keyboard/nav E2E |
| M-13 | **PASS** | Unit #391; E2E :2316 sheet open/swipe/close/focus |
| M-14 | **PASS** | Unit #320; E2E :2171 Team group/roster workflow |
| M-15 | **PASS** | Unit #320; E2E :1854 four KPI cards |
| M-16 | **PASS** | E2E :1952 390×844 overflow/card/44px proof |
| M-17 | **PASS** | Unit #391; E2E :2026 skeleton/retry/pull on three tabs |
| M-18 | **PASS** | Unit #392; E2E :2140 dark/focus/reduced/RTL/touch |

### After-scores
Functional **4/5** · Visual **4/5** · Competitive **3/5**. Remaining aspect-level gaps are registered in `DEFERRED_ITEMS.md` as G16B-UX-* items with explicit remediation plans.

## G16B-CLOSE-1 — Regression re-certification at `54f81b9a35482abebd2894091dfe9922296e9bda`

**CI evidence:** Quality run `52832807922` SUCCESS (391 Unit PASS; 79 Browser PASS / 0 FAIL / 5 SKIP); Counter run `52832807901` SUCCESS (391 Unit PASS; 77 Browser PASS / 0 final FAIL / 6 SKIP / 1 unrelated flaky passed on retry).

| id | state | re-certification evidence |
|---|---|---|
| M-01 | **PASS** | E2E `smoke.spec.ts:1449,1952` — Team selectors and operation location scope |
| M-02 | **PASS** | E2E `:1952` — add counter and active roster; Unit `:537` |
| M-03 | **PASS** | E2E `:1741,1952` — remove, history snapshot, retained membership |
| M-04 | **PASS** | E2E `:1854` — rotation and refreshed roster |
| M-05 | **PASS** | E2E `:1952`; Unit `countflow-quality.test.mjs:595,6863` — presence only |
| M-06 | **PASS** | E2E `:3341`; Unit `:233,497` — device is telemetry, not count gate |
| M-07 | **PASS** | Unit `countflow-quality.test.mjs:2865,4711` — shelf-photo capture removed; barcode and private history preserved |
| M-08 | **PASS** | Unit `:910` plus existing `tests/QA_G16A4_device_removal_rollback.sql` permission proof |
| M-09 | **PASS** | Unit `countflow-quality.test.mjs:6878` — persist + Wake Lock lifecycle |
| M-10 | **PASS** | E2E `smoke.spec.ts:1449,1952`; Unit `countflow-quality.test.mjs:6841` |
| M-11 | **PASS** | Unit `:6935`; E2E `smoke.spec.ts:2143–2354` — smart search, privacy, and add lifecycle |

### G16-B additions
- **M-12 PASS:** four-tab bottom navigation — Unit #319 and Supervisor workspace E2E.
- **M-13 PASS:** reusable shared sheet — Unit #391 and E2E open/swipe/close/focus restoration.
- **M-14 PASS:** Team three groups — Unit #320 and Team E2E.
- **M-15 PASS:** four KPI cards — Unit #320 and KPI E2E.
- **Mobile Cards:** not registered as an accepted milestone yet; source contract exists but no dedicated 390px Browser viewport assertion.
- **Option 1:** UNKNOWN / not defined in the authority registry.


## G16B-CLOSE-2 — After-review scorecard (2026-12-30)

| الجانب | الدرجة بعد التحديث | فجوة 5/5 المسجلة |
|---|---:|---|
| Navigation | 4/5 | تخصيص/تثبيت وجهات للمشرف حسب الدور |
| Cards | 4/5 | إجراءات/تخطيطات بطاقات قابلة للتخصيص |
| Empty states | 3/5 | Empty state غني مع CTA وإرشاد سياقي |
| Feedback | 4/5 | لغة feedback موحدة عبر جميع الإجراءات وحالات الاتصال |
| Sheets | 4/5 | تعميم نمط sheet على بقية dialogs عند اعتماد النطاق |
| Search | 3/5 | بحث موحد/command palette ومرشحات محفوظة |
| Dark mode | 4/5 | تغطية كل القيم القديمة/inline وخيار High Contrast |
| Typography | 4/5 | مقياس tokens موحد للحجم/السطر/الوزن |
| Colors | 4/5 | قياس contrast شامل لكل الحالات والمكونات |
| Spacing | 4/5 | spacing scale tokens موحدة |
| Motion | 4/5 | micro-interactions موحدة مع بقاء reduced-motion |



## Quality baseline — before G16-B
**Recorded:** 2026-12-30 · **Baseline app/test commit:** `e8a92eeb2c05f00ca9b1b8ff934d47f9479c0705` · **Baseline docs HEAD:** `9743a1a9e36c6935641730c0d623a681774223f7`.

| dimension | baseline | evidence on current main | gap to 5/5 |
|---|---:|---|---|
| Functional quality | **4/5** | M-01→M-15 verified source/UI contracts; CLOSE-1 Quality 391 Unit PASS + 79 Browser PASS; Counter 391 Unit PASS + 77 Browser PASS, 1 unrelated flaky retry, both workflows SUCCESS. | Owner CLICK_OK and real-device visual acceptance remain pending. |
| Visual quality | **2/5** | G16-B has a four-item safe-area bottom nav, reusable sheets, card/progressive-disclosure structure, Team 3 groups and 4 primary KPI cards. Mobile card layout still needs a dedicated 390px browser proof; dark mode and loading/refresh polish remain open. | Validate mobile cards on device; complete remaining Phase 4/5 improvements without rebuilding accepted components. |
| Competitive rank vs Linear / Vercel / Notion | **2/5** | Existing source has a capable operations dashboard, but its navigation, modal model, density, theme, and gesture/feedback patterns do not yet meet the selected mobile-first benchmark. | Reach the 5/5 gate with a tested mobile navigation system, progressive disclosure, consistent surfaces, accessible sheets, system dark mode, and motion/refresh polish. |

**Baseline limitations:** The requested `Reports/CONSULT_MOBILE_DEVICE_REVIEW.md` was checked in the recursive `main` tree and returned NOT_FOUND; this baseline uses the current source plus available older Supervisor UX studies, not an invented reconstruction of that file. Ratings are an engineering baseline, not an external laboratory benchmark. Every G16-B phase must re-rate and attach evidence.
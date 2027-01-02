# CountFlow — Deferred Items Registry
**Last updated:** 2027-01-02 · G19B — COUNTER-ASSIGNED-OP closed · **Maintained by:** whoever commits
**Rule:** Every postponed item MUST be here. No exceptions. (Card §4)

**Re-evaluate before starting:** before executing any deferred item, verify that it is still needed against current product vision and priority. If obsolete, move it to «مُلغى» with evidence/reason; do not implement stale backlog by default.

**Field contract:** since is the first evidenced date or registry-entry date; status records whether the item is open, explicitly deferred, awaiting owner decision, or needs revalidation. Priority is shown in its table and row.

## 🔴 High Priority (blockers / principles / risk)
| id | title | reason | priority | since | status | reference |
|---|---|---|---|---|---|---|
| P1-IDENTITY | Duplicate barcode identity contract | Barcode identity/alias collision behavior remains an explicitly open integrity decision; do not change matching or auto-link policy without an approved contract. | 🔴 | 2026-12-28 (inherited) | OPEN — owner-approved plan required | Card §7; CURRENT_STATE LVE-850; G16-A-FIX-3 baseline |
| SEC-65-RLS | 65 public-schema tables without RLS | Security debt inherited from takeover; table ownership, exposure and least-privilege policy model require a complete inventory before remediation. | 🔴 | 2026-12-28 (inherited) | OPEN — verify live count before remediation | Card §7; G3 study §10 |
| COUNTER-ASSIGNED-OP | Assigned operation not shown in Counter | Counter Today omitted planned assignments whose scheduled calendar date differed from today after loading their valid member/project assignment. G19B keeps today/upcoming/unscheduled/overdue planned cards visible while the planned-start lock remains enforced. Real Counter JWT/RLS QA PASS; live UI CLICK_OK remains an Owner acceptance step. | 🔴 | 2026-12-29 (registry entry) | **CLOSED — G19B** (code + mock E2E + both CI + authenticated SQL QA); live Owner CLICK_OK pending | `TASK_G19B_COUNTER_ASSIGNED_OP_REPORT.md` §7 |
| G20A3-OWNER-CATALOG-CLICKOK | Counter known-item demo data + live five-step acceptance | Staging has zero active products. Creating TEST-PROD-1/2 through direct INSERT was denied by trigger counting_private.ensure_project_item_master() with PLATFORM_OWNER_REQUIRED_TO_CREATE_ITEM_MASTER; no bypass is allowed. Owner must create TEST catalog items through authorized Owner Catalog, then run real barcode search, save and live Counter Browser CLICK_OK. | 🔴 | 2027-01-02 | BLOCKED — Owner Catalog + live Owner CLICK_OK required | TASK_G20A3_FINAL_REPORT.md §§ REAL-DATA / CLICK_OK; Card §0; M-30 |
| SUP-G3-RECOUNT | Supervisor recount ACL + false-shortage classification | G3 recorded a read-ACL gap for count_recount_tasks and a false shortage when an uncounted location was treated as zero; actual Supervisor JWT runtime was not verified in that report. | 🔴 | 2026-12-22 | OPEN — owner decision / revalidation required | Reports/admin_sections8/SUPERVISOR_STUDY_AND_PLAN.md §§1,4,9 |
| QA-P3-RETAIN | QA_P3 fixture retention / cleanup | Card says not to delete this fixture before Owner CLICK_OK; retain until owner confirms cleanup is safe. | 🔴 | 2026-12-28 (inherited) | OPEN — retained pending Owner CLICK_OK | Card §7 |
| G18-INTERNAL-LOCATIONS | Internal locations under a branch | Core path delivered: Admin tree create/rename; CSV/XLSX preview + topological upsert; Counter shelf/rack/bin select/scan + `location_id`; Supervisor scoped assignment and per-location variance. Soft archive is not implementable with current `count_locations` columns (no status/is_active/deleted_at/archived_at); do not substitute hard delete because operational foreign keys RESTRICT historical rows. | 🔴 | 2026-12-30 | **PARTIAL** — core annual-audit workflow PASS; soft archive requires separate schema/retention decision | `TASK_G18_INTERNAL_LOCATIONS_REPORT.md` §§2–7; CI 52858636859 / 52858636778; QA_G18 |


## 🟡 Medium Priority (improvements postponed by decision)
| id | title | reason | priority | since | status | reference |
|---|---|---|---|---|---|---|
| D-01 | Excel بالصور | Carried from owner backlog. The final client deliverable is explicitly Excel without images; any distinct operational image export needs a separate scope decision. | 🟡 | 2026-12-29 (registry entry) | DEFERRED — clarify scope; no images in final client Excel | Owner task G16-A-FIX-4; Card §1 |
| D-02 | استيراد تكلفة في العمليات | Cost import in Operations is a separate workflow enhancement; import source, validation and audit behavior need approval. | 🟡 | 2026-12-29 (registry entry) | DEFERRED — outside G16-A-FIX-4 | Owner backlog D-02 |
| D-03 | RLS التكلفة (المشرف يقرأ) | Cost data is sensitive. Do not grant broad Supervisor access without an explicit least-privilege visibility contract and scoped verification. | 🟡 | 2026-12-29 (registry entry) | DEFERRED — visibility contract pending | Owner backlog D-03; G3 least-privilege findings |
| D-04 | عمود الفرق في Excel | Variance/difference export is a separate workbook enhancement; export contract and workbook tests need approval. | 🟡 | 2026-12-29 (registry entry) | DEFERRED — outside G16-A-FIX-4 | Owner backlog D-04 |
| LEGACY-E2E | Legacy E2E tests — Users/SweetAlert and Counter barcode | G16-A-FIX-4 target tests #1747 and #1827, QA_F2, and Owner Users release test now pass. Keep unrelated legacy/browser cases outside these verified closeouts under separate evidence-based review; G16A4-HOTFIX Team selectors, add/remove and presence-only tests also pass. | 🟡 | 2026-12-29 (registry entry) | OPEN — unrelated legacy cases need separate review; G16-A-FIX-4 target E2E closed | G16-A-FIX-4 report §§4,8; CI #52444395251/#52444395259 |
| SHELF-FULL-CLEANUP | Shelf-photo historic cleanup | D3 server close is complete: new metadata INSERT and Storage uploads are blocked. Retain the table, SELECT policies, private bucket, historic rows and objects; any data cleanup requires a separate G17 decision. | 🟡 | 2026-12-29 | DEFERRED TO G17 — retain historic data; no cleanup authorized | G16-A-FIX-4 report §5; D3 migrations 20261229033408 |
| DEVICE-RPC-CLEANUP | Legacy device/queue RPC cleanup | Supervisor device-approval setter is absent and queue waiver is Owner/Admin-only. Admin UI remains the authorized caller of count_waive_device_queue; do not remove the Admin function without a separate scope decision. | 🟡 | 2026-12-29 | CLOSED for Supervisor — Owner/Admin waiver gate verified; Admin path retained | G16-A-FIX-4 report §6; migration 20261229033453; Admin countflow-admin.html |
| OWNER-COCKPIT | Owner Cockpit inside Operations verification | Card records that this needs verification after simplification; no redesign or status change is authorized in this task. | 🟡 | 2026-12-28 (inherited) | OPEN — verify after simplification | Card §7 |
| G16A-CLICKOK | G16-A live Supervisor visual acceptance | Automated Playwright and Staging SQL/Golden QA pass; manual authenticated Owner/Supervisor visual review on Staging remains the acceptance gate. | 🟡 | 2026-12-28 (inherited) | OPEN — Owner CLICK_OK pending; use Team checklist in TASK_G16A4_HOTFIX_REPORT.md | Card §0; G16-A-FIX-4 report §10; G16A4-HOTFIX report §11 |
| PHYSICAL-DEVICE | Physical-device acceptance | Real phone/tablet behavior is not proven by browser CI: verify physical-device identity, Storage Persist grant and Wake Lock acquire/release on a representative device. | 🟡 | 2026-12-28 (inherited) | OPEN — live device proof pending; source and browser contract tests are not device acceptance | G16-A-FIX-4 report §10; Counter storage/Wake Lock source |
| XLS-IMPORT | XLS legacy import fails at commit | Explicitly listed as incomplete in Card §7; requires a separate reproduction using the current import contract and exact error. | 🟡 | 2026-12-28 (inherited) | OPEN — not changed in G16-A-FIX-4 | Card §7 |
| EXPORT-BUTTONS | Export buttons unlinked | Export actions are explicitly listed as incomplete in Card §7; validate each button and its authorization/data scope separately. | 🟡 | 2026-12-28 (inherited) | OPEN — not changed in G16-A-FIX-4 | Card §7 |
| PROJECT-IMAGES | Project image upload/delete incomplete | Project image upload/delete remains listed as incomplete; separate from historic shelf images and D3. | 🟡 | 2026-12-28 (inherited) | OPEN — not changed in G16-A-FIX-4 | Card §7 |

| G16B-UX-NAV-CARDS | تخصيص التنقل والبطاقات | Navigation وCards 4/5: التنقل ثابت بأربع وجهات والبطاقات مثبتة عند 390px، لكن لا توجد إعدادات تخصيص/تثبيت إجراءات أو layouts لكل المشرفين. | 🔴 | 2026-12-30 | OPEN — backlog UX iteration | خطة الإصلاح: تعريف إعدادات وجهات nav حسب دور/تفضيل، دعم pin للوجهات/الإجراءات، وإضافة E2E لتخصيص الترتيب/الحالة؛ لا تعديل قبل اعتماد النطاق. | TASK_G16B_FINAL_REPORT.md §6 |
| G16B-UX-EMPTY | Empty states سياقية | Empty states 3/5: بعض المساحات تعرض رسالة نصية دون CTA أو توجيه تالٍ. | 🔴 | 2026-12-30 | OPEN — backlog UX iteration | خطة الإصلاح: جرد حالات Today/Operations/Team/KPI، وإضافة عنوان/سبب/إجراء تالي بحسب الصلاحية وحالة البيانات، مع E2E لحالات no-project/no-team/no-products/no-activity. | TASK_G16B_FINAL_REPORT.md §6 |
| G16B-UX-FEEDBACK | توحيد feedback والحالة | Feedback 4/5: Skeleton/Retry/timestamps موجودة؛ لا توجد لغة موحدة لكل الإجراءات وحالات الاتصال/المزامنة. | 🔴 | 2026-12-30 | OPEN — backlog UX iteration | خطة الإصلاح: اعتماد مكوّن feedback موحد للنجاح/الفشل/offline/retry، ورسائل زمنية غير مزعجة، مع اختبارات وصول وE2E لكل تبويب. | TASK_G16B_FINAL_REPORT.md §6 |
| G16B-UX-SHEETS | توحيد dialogs إلى sheets | Sheets 4/5: المكوّن الموحد يغطي Team/details/rotation؛ بعض dialogs الأخرى ليست ضمن نظام sheet نفسه. | 🔴 | 2026-12-30 | OPEN — لا تعميم دون موافقة نطاق | خطة الإصلاح: جرد dialogs المتبقية، تحديد ما يستفيد من sheet مقابل inline panel، ثم تعميم focus/escape/gesture بعد اعتماد Owner، دون إعادة بناء المكونات المقبولة. | TASK_G16B_FINAL_REPORT.md §6 |
| G16B-UX-GLOBAL-SEARCH | البحث العام وCommand Palette | Search 3/5: البحث الذكي الحالي مقصور على مرشحي Team ولا يقدم بحثًا عامًا أو مرشحات محفوظة. | 🔴 | 2026-12-30 | OPEN — backlog UX iteration | خطة الإصلاح: تعريف بحث موحد محدود بالصلاحيات عبر العمليات/الأصناف/الفريق/المواقع، command palette وsaved filters، ثم اختبارات role isolation وprivacy. | TASK_G16B_FINAL_REPORT.md §6 |
| G16B-UX-THEME-COVERAGE | تغطية الألوان والثيم | Dark mode وColors 4/5: متابعة إعداد النظام تعمل؛ بعض القيم القديمة/inline وحالات الألوان لم تُغطَّ بقياس contrast شامل، ولا يوجد High Contrast selector. | 🔴 | 2026-12-30 | OPEN — backlog visual accessibility | خطة الإصلاح: inventory لكل hex/inline colors في Supervisor، نقلها إلى semantic tokens، اختبار contrast لجميع النصوص/الحدود/الحالات في Light/Dark، ثم تقرير الحاجة إلى High Contrast toggle. | TASK_G16B_FINAL_REPORT.md §6 |
| G16B-UX-TYPOGRAPHY | نظام الطباعة | Typography 4/5: Cairo hierarchy مقروءة لكنها ليست scale tokens كاملة للحجم/line-height/weight. | 🔴 | 2026-12-30 | OPEN — backlog design system | خطة الإصلاح: تعريف type scale موحد وربطه بالعناوين/labels/body/metadata والأرقام، ثم snapshot/visual test للـdesktop/mobile. | TASK_G16B_FINAL_REPORT.md §6 |
| G16B-UX-SPACING-MOTION | نظام المسافات والحركة | Spacing وMotion 4/5: logical properties وreduced-motion مثبتان، لكن لا يوجد spacing scale شامل ولا micro-interaction language موحدة. | 🔴 | 2026-12-30 | OPEN — backlog design system | خطة الإصلاح: tokens للمسافات والـradii، وتقنين transitions/micro-interactions مع اختبار reduced-motion وtouch/keyboard. | TASK_G16B_FINAL_REPORT.md §6 |
| NON-COUNTFLOW-CLEANUP | Non-CountFlow tables cleanup | Card records this cleanup as deferred; ownership/dependency inventory is required before any destructive change. | 🟡 | 2026-12-28 (inherited) | DEFERRED — no destructive cleanup authorized | Card §7 |
| LEGACY-CLEANUP-G17 | Legacy cleanup (old tables / old reports) | Explicitly deferred to G17; requires dependency and retention inventory before deletion. | 🟡 | 2026-12-29 | DEFERRED TO G17 — out of scope | Owner task G16-A-FIX-4 |
| WEIGHING-SCALE-G17 | Weighing scale integration | Explicitly deferred to G17; no scale integration in G16-A-FIX-4. | 🟡 | 2026-12-29 | DEFERRED TO G17 | Owner task G16-A-FIX-4 |
| OFFLINE-CACHE-G17 | Offline product cache in Counter | Explicitly deferred to G17; do not add an offline catalogue/cache in this task. | 🟡 | 2026-12-29 | DEFERRED TO G17 | Owner task G16-A-FIX-4 |
| BACKGROUND-SYNC-G17 | Background Sync / Push | Explicitly deferred to G17; no background sync or push infrastructure in this task. | 🟡 | 2026-12-29 | DEFERRED TO G17 | Owner task G16-A-FIX-4 |

## 🟢 Low Priority (nice-to-have)
| id | title | reason | priority | since | status | reference |
|---|---|---|---|---|---|---|
| — | — | No verified low-priority deferred item in current Card §7 or G16-A-FIX-4 scope. | 🟢 | 2026-12-29 | NONE RECORDED | — |

## ✅ Closed (with date + commit)
| id | title | closed | commit |
|---|---|---|---|
| G16A4-E2E | E2E #1747 removal history + #1827 D1 no-gate contract | 2026-12-29 | fb09fbf583b25960218bd667fa0d39e88c17b09d |
| G16A4-D1 | D1 device status removed from Counter write authorization; presence remains telemetry | 2026-12-29 | 2b51de0b4235bd7110e286772f3841b0488116b9 |
| G16A4-D3 | Removed shelf metadata and Storage INSERT policies; historic SELECT/retention preserved | 2026-12-29 | 8411b2786c9b65bb0dca167f2cd4393c3b1503f8 |
| G16A4-D-WAIVER | Restricted device queue waiver to platform Owner/Admin; Admin UI caller retained | 2026-12-29 | a541951d8ae0aad34a861f811173e278f51f0c81 |
| G16A4-GOLDEN-QA | Executed rollback Golden QA; all 13 QA residual categories returned 0 | 2026-12-29 | 2b51de0b4235bd7110e286772f3841b0488116b9 |
| G16A4-CI | Both Quality Gate and Counter Quality workflows green; both target E2E cases pass | 2026-12-29 | fb09fbf583b25960218bd667fa0d39e88c17b09d |
| G16A4-TEAM-MODAL-SEARCH | Operations Today → Team modal platform-wide smart search by display name, project username and Auth email; 250ms debounce; privacy-safe result contract; add path preserves C2 | 2026-12-30 | e8a92eeb2c05f00ca9b1b8ff934d47f9479c0705 |
| G16A4-HOTFIX2-QA-CI | Search regression E2E + Unit/Source + rollback Golden QA + both CI workflows PASS | 2026-12-30 | e8a92eeb2c05f00ca9b1b8ff934d47f9479c0705 |


## 🚫 مُلغى (Cancelled)
| id | title | cancelled | reason / evidence |
|---|---|---|---|
| — | لا توجد عناصر أُثبت أنها أصبحت غير مطلوبة حتى Phase 0. | — | لم يُنقل أي عنصر قديم إلى هذا القسم دون دليل على تغيّر الرؤية أو إلغاء المالك. العناصر المغلقة تظل في «Closed»، وليست «مُلغى». |

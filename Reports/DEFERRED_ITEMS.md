# CountFlow — Deferred Items Registry
**Last updated:** 2026-12-29 · **Maintained by:** whoever commits
**Rule:** Every postponed item MUST be here. No exceptions. (Card §4)

**Field contract:** since is the first evidenced date or registry-entry date; status records whether the item is open, explicitly deferred, awaiting owner decision, or needs revalidation. Priority is shown in its table and row.

## 🔴 High Priority (blockers / principles / risk)
| id | title | reason | priority | since | status | reference |
|---|---|---|---|---|---|---|
| P1-IDENTITY | Duplicate barcode identity contract | Barcode identity/alias collision behavior remains an explicitly open integrity decision; do not change matching or auto-link policy without an approved contract. | 🔴 | 2026-12-28 (inherited) | OPEN — owner-approved plan required | Card §7; CURRENT_STATE LVE-850; G16-A-FIX-3 baseline |
| SEC-65-RLS | 65 public-schema tables without RLS | Security debt inherited from takeover; table ownership, exposure and least-privilege policy model require a complete inventory before remediation. | 🔴 | 2026-12-28 (inherited) | OPEN — verify live count before remediation | Card §7; G3 study §10 |
| COUNTER-ASSIGNED-OP | Assigned operation not shown in Counter | Owner-reported workflow blocker: an assigned Counter may not see their operation. Must reproduce with an actual account/session and verify project/operation scope. | 🔴 | 2026-12-29 (registry entry) | OPEN — owner-reported, not yet revalidated on G16-A-FIX-4 | Owner task G16-A-FIX-4 |
| SUP-G3-RECOUNT | Supervisor recount ACL + false-shortage classification | G3 recorded a read-ACL gap for count_recount_tasks and a false shortage when an uncounted location was treated as zero; actual Supervisor JWT runtime was not verified in that report. | 🔴 | 2026-12-22 | OPEN — owner decision / revalidation required | Reports/admin_sections8/SUPERVISOR_STUDY_AND_PLAN.md §§1,4,9 |
| QA-P3-RETAIN | QA_P3 fixture retention / cleanup | Card says not to delete this fixture before Owner CLICK_OK; retain until owner confirms cleanup is safe. | 🔴 | 2026-12-28 (inherited) | OPEN — retained pending Owner CLICK_OK | Card §7 |

## 🟡 Medium Priority (improvements postponed by decision)
| id | title | reason | priority | since | status | reference |
|---|---|---|---|---|---|---|
| D-01 | Excel بالصور | Carried from owner backlog. The final client deliverable is explicitly Excel without images; any distinct operational image export needs a separate scope decision. | 🟡 | 2026-12-29 (registry entry) | DEFERRED — clarify scope; no images in final client Excel | Owner task G16-A-FIX-4; Card §1 |
| D-02 | استيراد تكلفة في العمليات | Cost import in Operations is a separate workflow enhancement; import source, validation and audit behavior need approval. | 🟡 | 2026-12-29 (registry entry) | DEFERRED — outside G16-A-FIX-4 | Owner backlog D-02 |
| D-03 | RLS التكلفة (المشرف يقرأ) | Cost data is sensitive. Do not grant broad Supervisor access without an explicit least-privilege visibility contract and scoped verification. | 🟡 | 2026-12-29 (registry entry) | DEFERRED — visibility contract pending | Owner backlog D-03; G3 least-privilege findings |
| D-04 | عمود الفرق في Excel | Variance/difference export is a separate workbook enhancement; export contract and workbook tests need approval. | 🟡 | 2026-12-29 (registry entry) | DEFERRED — outside G16-A-FIX-4 | Owner backlog D-04 |
| LEGACY-E2E | Legacy E2E tests — Users/SweetAlert and Counter barcode | Legacy UI expectations require separate fixture/contract review; do not weaken coverage in this task. | 🟡 | 2026-12-29 (registry entry) | OPEN — isolate and repair in a dedicated test task | Owner task G16-A-FIX-4 |
| SHELF-FULL-CLEANUP | Shelf-photo full cleanup | D3 disables new capture but explicitly retains the table, bucket, historic rows and objects. Data cleanup is not authorized in G16-A-FIX-4. | 🟡 | 2026-12-29 | DEFERRED — retain historic data; separate future owner decision required | D3; count_shelf_images; Storage shelf-images |
| DEVICE-RPC-CLEANUP | Legacy device/queue RPC cleanup | Counter device-status authorization is removed; the old Supervisor status setter and private status mutator are dropped. `count_waive_device_queue` remains only for the separate Admin sync-queue waiver path; do not remove it without an Admin-scope task. | 🟡 | 2026-12-29 | OPEN — Admin queue waiver lifecycle is outside G16-A-FIX-4; device gate paths closed | D1; G16-A-FIX-4 report; `count_waive_device_queue` in Admin |
| OWNER-COCKPIT | Owner Cockpit inside Operations verification | Card records that this needs verification after simplification; no redesign or status change is authorized in this task. | 🟡 | 2026-12-28 (inherited) | OPEN — verify after simplification | Card §7 |
| G16A-CLICKOK | G16-A live Supervisor visual acceptance | Automated Playwright used mocked functional data; live Staging owner visual review is a separate manual acceptance step. | 🟡 | 2026-12-28 (inherited) | OPEN — Owner CLICK_OK pending | Card §0; Reports/TASK_G16A_FIX3_REPORT.md §8 |
| PHYSICAL-DEVICE | Physical-device acceptance | Card records physical-device acceptance as open; automated browser tests do not replace representative phone/tablet testing. | 🟡 | 2026-12-28 (inherited) | OPEN — physical-device review pending | Card §6; CURRENT_STATE baseline |
| XLS-IMPORT | XLS legacy import fails at commit | Explicitly listed as incomplete in Card §7; requires a separate reproduction using the current import contract and exact error. | 🟡 | 2026-12-28 (inherited) | OPEN — not changed in G16-A-FIX-4 | Card §7 |
| EXPORT-BUTTONS | Export buttons unlinked | Export actions are explicitly listed as incomplete in Card §7; validate each button and its authorization/data scope separately. | 🟡 | 2026-12-28 (inherited) | OPEN — not changed in G16-A-FIX-4 | Card §7 |
| PROJECT-IMAGES | Project image upload/delete incomplete | Project image upload/delete remains listed as incomplete; separate from historic shelf images and D3. | 🟡 | 2026-12-28 (inherited) | OPEN — not changed in G16-A-FIX-4 | Card §7 |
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
| — | — | No G16-A-FIX-4 item was closed at registry creation. | — |

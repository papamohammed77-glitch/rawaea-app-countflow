# تقرير استعادة G16-A-FIX-2 — تشخيص الحالة بعد انتهاء المساعد السابق

**التاريخ:** 2026-12-28  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` · **main فقط**  
**نمط المهمة:** READ-ONLY للتطبيق وDB؛ توثيق فقط  
**HEAD عند بدء التشخيص:** `7206bb7379ea3660706ab553f2938c04bf1e4c48`

## 1. Phase 0 — تحديد موضع التوقف

### 1.1 مقارنة Git والحالة الحية
- آخر رأس معروف سليم للكود/الاختبارات: `24a14b7ec1d0e75e4b6778732d13a858eaae0351`.
- GitHub Compare: `ahead=15`, `behind=0`. من الـ15، commit `9dee3aa` هو توثيق G16-A-CI-FIX المعروف في خط الأساس؛ تبعه 14 commit تخص G16-A-FIX-2.
- لا يوجد branch جديد. GitHub REST لا يستطيع إثبات local uncommitted files؛ working tree المحلي = UNKNOWN.
- HEAD الكامل: `7206bb7379ea3660706ab553f2938c04bf1e4c48`; الرسالة `test(supervisor): QA_G16A2_ Golden QA rollback`; المؤلف والـcommitter `papamohammed77-glitch`; timestamp `2026-12-27T23:26:58Z`.

### 1.2 آخر 20 commit على main عند بدء التشخيص
| SHA | الرسالة | التاريخ UTC | المؤلف |
|---|---|---|---|
| `7206bb7379ea3660706ab553f2938c04bf1e4c48` | test(supervisor): QA_G16A2_ Golden QA rollback | 23:26:58 2026-12-27 | papamohammed77-glitch |
| `509e045c0160a3f9668c9e52beb3ab5f2c75ac55` | test(supervisor): QA_G16A2_ Golden QA rollback | 23:25:40 2026-12-27 | papamohammed77-glitch |
| `3ec607244cddb96ef3356b0ea95562f698f0c923` | test(supervisor): QA_G16A2_ Golden QA rollback | 23:25:17 2026-12-27 | papamohammed77-glitch |
| `2efd30ed7ccb5b52294cf740495ecc524bfdc424` | test(supervisor): QA_G16A2_ Golden QA rollback | 23:24:50 2026-12-27 | papamohammed77-glitch |
| `0066bbe49032869350e0c3c37256e39cede69deb` | test(supervisor): G16-A-FIX-2 KPI denominator coverage | 23:20:53 2026-12-27 | papamohammed77-glitch |
| `57ada7a2b8e0d76d0b81881fc0ac095318074cfd` | test(supervisor): G16-A-FIX-2 Team action coverage | 23:20:27 2026-12-27 | papamohammed77-glitch |
| `d543eea3d0c43fa52810af8e8bc89af3a10e366e` | test(supervisor): G16-A-FIX-2 ledger browser coverage | 23:20:02 2026-12-27 | papamohammed77-glitch |
| `dd999cbd0e6f56fd9f724b740b140b72d7f6b47e` | test(supervisor): G16-A-FIX-2 source contracts | 23:19:06 2026-12-27 | papamohammed77-glitch |
| `051aca01c0c6b5a7054b77c4e86ce4ba6c3a4da1` | test(supervisor): G16-A-FIX-2 browser coverage | 23:18:40 2026-12-27 | papamohammed77-glitch |
| `73e97b15a2732cd8299c19aee45c88615e97c808` | fix(supervisor): UI consistency — denominators, dots, counts, supervisor display | 23:15:34 2026-12-27 | papamohammed77-glitch |
| `ccc34deb7b3e1b9c0c570198b66dda7545d369ad` | feat(supervisor): team member remove/pause/resume/rotate actions | 23:13:38 2026-12-27 | papamohammed77-glitch |
| `66a57e60abcf80d029d10930e9b1f24f9e95fcb4` | feat(supervisor): live read-only variance ledger for supervisor | 23:12:21 2026-12-27 | papamohammed77-glitch |
| `fe259543f71b7cc77ee3cfe449acece4d323ca4a` | fix(supervisor): Today tab includes planned/no-supervisor ops + loads selected session data | 23:10:55 2026-12-27 | papamohammed77-glitch |
| `e3a99acf0bf32dc7928a4bd7f4f9505b41acd67a` | test(supervisor): G16-A-FIX-2 diagnosis | 23:09:38 2026-12-27 | papamohammed77-glitch |
| `9dee3aaf25f391b0f60e1c58c19e71d2e2b749c0` | docs(supervisor): G16-A-CI-FIX report + CLICK_OK checklist | 22:34:14 2026-12-27 | papamohammed77-glitch |
| `24a14b7ec1d0e75e4b6778732d13a858eaae0351` | test(supervisor): reuse atomic replacement harness | 22:28:56 2026-12-27 | papamohammed77-glitch |
| `9690713fd0df2f1bc5658a6f2515b56edeb7ba07` | test(supervisor): update tests to G16-A contract | 22:23:07 2026-12-27 | papamohammed77-glitch |
| `df7ffd208b958a8e7932ef748a86d03024d02754` | test(supervisor): update tests to G16-A contract | 22:22:33 2026-12-27 | papamohammed77-glitch |
| `a14685754ed141aed90cddd24316b2acff2a7973` | fix(supervisor): keep NULL-supervisor read-only notice visible | 22:21:53 2026-12-27 | papamohammed77-glitch |
| `c40acc1f0ce0301f760c9b3dfe06d048fb45ff31` | test(supervisor): update tests to G16-A contract | 22:21:15 2026-12-27 | papamohammed77-glitch |

### 1.3 CURRENT_STATE وCard §0 قبل هذا التشخيص
- `CURRENT_STATE.md`: LAST LVE = G16-A Today + D1–D5؛ Last application/test commit = `24a14b7`.
- Card §0: LAST LVE = G16-A-CI-FIX؛ APP/TEST HEAD = `24a14b7`؛ CI success على `52181313655` و`52181313735`.
- NEXT STEP صريح غير موجود في أي منهما = UNKNOWN.
- الوثيقتان كانتا قديمتين عن HEAD الحقيقي وCI الحالي؛ تم تحديثهما في هذا commit.

## 2. Phase 1 — diff منذ 24a14b7

### 2.1 الإحصاء
GitHub Compare (مكافئ diff stat): **10 ملفات، +1,060 / -122 سطرًا**.
| الملف | التغيير | الأسطر الحالية | النطاق |
|---|---:|---:|---|
| `CURRENT_STATE.md` | +12/-6 | 116 | توثيق خط الأساس |
| `Countflow-supervisor.html` | +200/-34 | 1,593 | Today/ledger/team/UI |
| `Reports/00_TAKEOVER_CARD.md` | +18/-17 | 181 | توثيق خط الأساس |
| `Reports/G16A_FIX2_PHASE0_DIAGNOSIS.md` | +79 | 80 | Phase 0 |
| `Reports/TASK_G16A_CI_FIX_REPORT.md` | +143/-53 | 155 | توثيق G16-A-CI-FIX المعروف |
| `database/migrations/20261228010000_countflow_g16a_fix2_supervisor_project_session_read_scope_v1.sql` | +46 | 46 | RLS read helper |
| `tests/e2e/smoke.spec.ts` | +211/-11 | 6,813 | Browser tests |
| `tests/g16a-fix2-phase0-readonly.sql` | +44 | 44 | READ-ONLY diagnostics |
| `tests/g16a-fix2-supervisor-qa-rollback.sql` | +247 | 248 | Golden QA transaction |
| `tests/unit/countflow-quality.test.mjs` | +60/-1 | 6,696 | Source contracts |

- Today: Supervisor loader/rendering + RLS migration + source/Browser tests.
- Ledger: Supervisor read-only surface + Unit/E2E/Golden QA coverage.
- Team: roster actions + Unit/E2E/Golden QA.
- UI consistency: KPI denominator/counts/supervisor labels.
- لا تغييرات Admin/Items/Clients/Counter أو G16-B app code. `9dee3aa` هو توثيق خط الأساس وليس feature خارج النطاق.

## 3. Phase 2 — CI وسلامة main

| Workflow | Run | Job | الحالة | الخطوة |
|---|---:|---:|---|---|
| Quality Gate | 52188026678 | 161380902699 | **FAIL** | #6 Validate application scripts and streamed XLSX import |
| Counter Quality | 52188026680 | 161380902899 | **FAIL** | #7 Run CountFlow unit and source-contract tests |

- كلاهما على SHA `7206bb7379ea3660706ab553f2938c04bf1e4c48`, الفرع main، completed.
- Unit/Source: **375 tests / 369 PASS / 6 FAIL / 0 SKIP**.
- Playwright browser steps: **SKIPPED** في التشغيلين؛ لم يبدأ E2E على HEAD الحالي.
- الاختبارات الفاشلة:
  1. #18 Today selection: حدود source slice تعكس ترتيب `renderOperationLists()` و`renderSelectedOperationSummary()`.
  2. #24 Operations monitor: assertion يتوقع loader القديم الذي يستدعي monitor وحده؛ التنفيذ يحمّل monitor + ledger.
  3. #259 ledger: assertion يبحث عن «القراءة فقط» بينما UI يحتوي «للقراءة فقط».
  4. #261 KPI: assertion يفرض صيغة `activeMembers.*sessionKpiData?.active_members`؛ التنفيذ يستخدم `kpi.active_members` لملخص العملية وprojection منفصلًا للـroster.
  5. #317 LVE-849 و#354 G5: كلاهما ما زال يفرض NULL/current supervisor filter؛ G16-A-FIX-2 وسّع القائمة إلى جميع open project sessions.
- تلك إخفاقات Source/Unit مثبتة. كثير منها assertions قديمة أو شديدة الارتباط بصياغة داخلية، لكن لا يمكن إعلان الإغلاق قبل تصحيح العقود وإعادة تشغيل E2E.
- HEAD الفعلي لا يطابق الحالة القديمة في Current/Card. CI success المدون كان على `24a14b7` وليس HEAD الحالي.

## 4. Phase 2 — Staging / RLS / QA / Reports

### 4.1 RLS وصلاحيات القراءة
- Supabase project `rawaea-staging / hfzznsiprnwkpayskzhu` = ACTIVE_HEALTHY.
- migration ledger: `name=countflow_g16a_fix2_supervisor_project_session_read_scope_v1`, version `20261227231107`.
- filename على main يحمل prefix `20261228010000`; **version metadata mismatch**. Body الدالة المنشورة يطابق SQL في الملف بعد trim.
- RLS `count_sessions_read` → `can_read_count_session` → `can_read_supervisor_session`.
- دالة القراءة الجديدة لا تقيد `s.status` رغم أن التعليق يقول “all open operations”. helper تستخدمه أيضًا سياسات `count_expected_read`, `count_products_read`, `count_entry_images_read`.
- هذا **تعارض scope مؤكد من SQL**: المشرف صاحب صلاحيات المشروع قد يُسمح له بقراءة sessions مغلقة أيضًا؛ لا يوجد صف مغلق في Staging الحالي (صف واحد planned) لإعادة إنتاج ذلك.
- `is_assigned_session_supervisor()` write gate بقي strict؛ remove/rotate RPCs ما زالت تتحقق من المشرف المسند نفسه. لم أعدلها.

### 4.2 QA rows وGolden QA
| القياس | QA rows |
|---|---:|
| Sessions / Accounts / Members | 0 / 0 / 0 |
| Products / Expected / Entries | 0 / 0 / 0 |
| Assignments / Devices / Presence / Audit | 0 / 0 / 0 / 0 |

- صفر الصفوف يثبت عدم وجود بقايا مطابقة لـQA_G16A2، لكنه لا يثبت تشغيل Golden QA. التنفيذ = **UNKNOWN**.
- Golden QA SQL يحتوي assertion audit نهائيًا يطلب `details.member_id='...0040'`. هذا id لعضوية المستخدم البديل في مشروع آخر. replacement RPC ينشئ عضوية جديدة في المشروع الهدف ويعيد `v_new_member`; remove يسجل `p_member_id`. المتوقّع في audit هو `v_new_member`، لذلك assertion الحالي مرشح للفشل.

### 4.3 Reports/
- تقرير G16-A-FIX-2 الجديد الوحيد: `Reports/G16A_FIX2_PHASE0_DIAGNOSIS.md` (80 سطرًا).
- `Reports/TASK_G16A_CI_FIX_REPORT.md` موجود سابقًا وتم توسيعه في commit `9dee3aa` المعروف لتوثيق G16-A-CI-FIX؛ لا يحتوي تقرير إغلاق G16-A-FIX-2.
- لم يوجد عند التشخيص `TASK_G16A_FIX2_REPORT.md` أو recovery report.
- أول 30 وآخر 30 سطرًا من Phase 0 report:

**أول 30**
```text
# G16-A-FIX-2 — Phase 0 diagnosis (read-only)

Date: 2026-12-28
Branch: main
Start head: 9dee3aaf25f391b0f60e1c58c19e71d2e2b749c0
Staging: rawaea-staging / hfzznsiprnwkpayskzhu

## 0A — Today

### Code evidence
- Countflow-supervisor.html:526-534: operationBucket() uses the local schedule day. A planned session with a prior planned_start_at becomes future.
- Countflow-supervisor.html:583: Today cards were limited to buckets today, ongoing, and unscheduled, plus a special NULL-supervisor exception. Thus a planned, date-past session with a non-NULL supervisor was excluded.
- Countflow-supervisor.html:607-624: loadSessions() fetches count_sessions for the selected project and then only keeps rows whose supervisor is NULL or the current member. It does not include other project operations supervised by another Supervisor and has no status filter.
- Countflow-supervisor.html:599-606: selectSession() preserves the active tab, sets the selected session, loads project KPI and subscribes, then calls loadSupervisorTab(sourceTab). Selecting on Today invokes loadLive(); selecting on Operations only invokes the monitor summary.
- Countflow-supervisor.html:788 onward: loadLive() reads count_entries for the selected project/session, calls count_session_kpis, builds progress and refreshes Heatmap when Today is active.
- Countflow-supervisor.html:804-817: KPI coverage falls back to 0.0% when expected_positions and total_products are both zero. Progress renders 0 / 0. This is misleading when no baseline exists.

### Actual Staging row (corrected identifier)
Owner's CF-CLIENT-000002 was not a count_projects.code. Staging has:
- Client code: CLIENT-000002, client: «سوبر ماركت الهدي والنور».
- Project code: CF-CLIENT-CLIENT-000002, project id 5086b36c-ee5d-44ae-83e0-50b76c26029a.
- Session id: 53f08400-4f28-4b46-b767-ebf04eeeb58d.
- Name: «جرد يناير 2027 فرع السيوف شماعة».
- Status: planned; planned_start_at 2026-12-20 17:10:00+00; timezone Africa/Cairo; created_at 2026-12-19 17:11:13.18792+00.
- supervisor_member_id 57168ee9-2af8-4e93-9862-be71aff5923c (NOT NULL).
- Assignment rows: 1; assigned Counter: 4b13d8a1-2f12-4d62-ac8a-d94ff524561a, status assigned, location_id NULL.
- Expected balance rows: 0; entry rows: 0; active project products: 0; project locations: 2.

### Identity discrepancy
The stored supervisor FK resolves to an active Supervisor membership 57168ee9-2af8-4e93-9862-be71aff5923c, user f99e12a4-c059-47d4-9174-f523042e3799, username countflow-supervisor1@rawaea.com, role_key supervisor. It is not NULL and is not a Counter. The sole assignment is a separate active Counter membership 4b13d8a1-2f12-4d62-ac8a-d94ff524561a, username countflow1@rawaea.com. Database evidence therefore contradicts the screenshot description «بدون مشرف مسند»; no supervisor FK will be nulled or reassigned as part of a UI fix.
```
**آخر 30**
```text
- Admin already has the required RPC and read-only source projection:
  - countflow-admin.html:4299 calls count_operation_live_variance.
  - countflow-admin.html:4320 onward renders barcode, product, image, unit, expected, counted, variance, locations and notes; cost columns are Owner-only.
  - countflow-admin.html:4364 onward opens the view and runs its three-second polling.
- Staging function: public.count_operation_live_variance(uuid,uuid,uuid,text,text,integer,integer); SECURITY INVOKER (not SECURITY DEFINER), EXECUTE authenticated=true, anon=false.
- It validates the session/project and reads expected/effective counts under normal RLS. counted_by_location supplies location_id, location_name, location_code and quantity. No new RPC or ACL expansion is needed if project-scoped session read RLS is corrected.
- JWT probe invoked the existing ledger successfully as the assigned Supervisor and returned an empty result because the session has no products, expected balances, or entries. This is the correct empty state.

## 0C — Team actions

- Countflow-supervisor.html:438-471: loadAssignments() renders per-assignment rotate and resume controls in «الفريق في العملية المحددة».
- Countflow-supervisor.html:472-481: renderAssignedRoster() renders «أعضاء التكليف» as static names/roles/scopes only; no remove, pause, resume or switch buttons. This is the direct reason the Owner's members panel has no actions.
- Countflow-supervisor.html:1411: existing data-rotate/data-resume delegation is only attached to #assignmentList, not #membersList.
- Existing public RPCs:
  - count_mission_team_remove(uuid,uuid), authenticated EXECUTE, private implementation checks exact is_assigned_session_supervisor, pauses all active assignments for that member in this session, marks team snapshots removed, preserves membership and count entries, writes audit.
  - count_rotate_session_member supports pause/resume and scoped replacement transitions (existing UI already calls it).
  - account-based replacement uses the pre-existing count_ensure_membership_and_replace_counter RPC used in the G16-A-CI-FIX.
- No new assignment RPC is necessary. UI actions must keep exact assigned-Supervisor checks. NULL-supervisor sessions remain read-only.

## 0D — UI consistency

- loadOperationMonitorSummary() around lines 297-372 independently derives online/active counts from assignment and presence sets. The online/denominator must use the same KPI server projection and avoid an invalid/missing denominator.
- count_session_kpis is the server source for active_members, online_members, counted_products, expected_positions, counted_positions and other KPIs. Its active_members query matches active/assigned/paused/done Counter assignment rows with active membership and Counter permission, excluding Supervisor role.
- Team list count should use that same active-member truth; retained/removed assignment history must be labeled separately rather than counted as currently assigned.
- roleLabel() correctly maps supervisor to «مشرف جرد» and counter to «مندوب جرد». SQL for this operation proves the actual assigned row is a Counter and the supervisor FK is a different Supervisor. The Counter label is correct for the member, not the supervisor.

## Phase 0 verdict / scope

Root causes confirmed: date-bucket filtering hides valid planned sessions; project read helper only admits NULL or exactly assigned Supervisor sessions; Operations selection has no ledger surface; Members roster is static; monitor denominator/coverage falls back to invalid zero-denominators. The target session's 0/0 source data is real: it has no products, expected balances or count entries. Fixes must preserve C2, D1-D5, strict write checks, and all Admin workflows. G16-B is out of scope.
```

## 5. Phase 3 — Gap analysis مقابل G16-A-FIX-2

| المتطلب | الحالة | الدليل |
|---|---|---|
| Today: planned + NULL supervisor + تحميل progress/coverage/heatmap | **PARTIAL** | open project sessions + preserve tab + live/KPI/Heatmap code موجود؛ CI/E2E لم يثبت. RLS status boundary متعارض. |
| Live variance ledger read-only بالأعمدة الـ11 | **PARTIAL** | RPC/UI/polling موجودة واختبار authored؛ Browser E2E skipped ولا row بيانات حقيقي في session الحالي. |
| Team remove/pause/resume/rotate | **PARTIAL** | controls وRPC handlers وحارس assigned Supervisor موجودة؛ E2E skipped وQA execution غير مثبت وaudit assertion خاطئ. |
| UI consistency: dots/denominators/counts/supervisor display | **PARTIAL** | em dash وKPI counts وlabels موجودة؛ source assertions ما زالت فاشلة. |
| Tests + QA + CI PASS | **NOT DONE** | 6 Unit/Source FAIL؛ E2E skipped؛ Golden QA UNKNOWN؛ QA residual counts 0. |

## 6. Phase 4 — القرار والتوصية

**التوصية: B) Resume — الاستكمال من آخر مرحلة سليمة دون إعادة البدء.**

السبب: تغييرات تطبيق فعلية ومتصلة بالنطاق موجودة؛ أضيفت اختبارات وملف Golden QA. لا توجد تغييرات Admin/Items/Clients خارج النطاق. لكن G16-A-FIX-2 لم يُغلق: CI أحمر، E2E لم يُنفذ، RLS read boundary غير محسوم، وGolden QA audit assertion غير صحيح.

**المتبقي بدقة:**
1. حسم read boundary: تقييد helper إلى statuses المفتوحة كما يقول التعليق، أو توثيق قرار Owner صريح لقراءة sessions التاريخية؛ وجعل RLS والاختبارات متطابقة.
2. تحديث assertions الستة لتختبر العقد والسلوك الجديد، لا ترتيب الدوال أو literal نصي أو عقد G16-A القديم.
3. تصحيح Golden QA audit assertion إلى `v_new_member`، ثم تشغيله داخل BEGIN/ROLLBACK وإثبات post-rollback counts.
4. توحيد migration filename/version مع ledger والتحقق قبل أي push تالٍ.
5. إعادة Quality Gate وCounter Quality حتى PASS، والتحقق من Browser E2E في التشغيلين.
6. إبقاء live Staging CLICK_OK والاختبار على جهاز فعلي كقبول منفصل.

### مخاطر A/B/C
- **A — Continue from 24a14b7:** غير مناسب؛ يتجاهل 14 commit G16-A-FIX-2 ومigration مطبقة.
- **B — Resume (الموصى به):** يحافظ على العمل الجزئي. الخطر: CI يبقى أحمر ونطاق قراءة التاريخ يبقى غير محسوم إلى أن يُغلق البند الأمني.
- **C — Rollback:** غير موصى به. عند قرار صريح لاحق فقط، أمر revert الموثّق (لا يُنفذ الآن):
```bash
git revert --no-commit 7206bb7 509e045 3ec6072 2efd30e 0066bbe 57ada7a d543eea dd999cb 051aca0 73e97b1 ccc34de 66a57e6 fe25954 e3a99ac 9dee3aa
```
ثم مراجعة conflicts وإنشاء commit واحد. بديل إعادة كتابة التاريخ `git reset --hard 24a14b7` ثم `git push --force-with-lease origin main` عالي المخاطر ولا يُستخدم دون موافقة صريحة. **Git revert لا يعيد دالة RLS في Staging**؛ أي DB rollback يحتاج قرارًا مستقلًا وSQL عكسيًا منفصلًا.

## 7. UNKNOWN وحدود الإثبات
- تشغيل Golden QA G16A2: UNKNOWN.
- Browser E2E على HEAD الحالي: SKIPPED؛ نتائج التفاعل الفعلية للـledger/team/today غير مثبتة.
- Login حي وCLICK_OK وجهاز فعلي: NOT RUN.
- closed-session read: شرط الكود يسمح به؛ لا توجد session مغلقة حالية لإعادة الإنتاج.
- local working tree غير متاح من GitHub REST.
- لم تحدث كتابة أو تعديل DB أثناء recovery؛ لم يتغير كود التطبيق.

## 8. Recovery commit
- التغيير المسموح: هذا التقرير + تحديث `CURRENT_STATE.md` + Card §0 فقط.
- commit message المطلوب: `docs(supervisor): G16-A-FIX-2 recovery diagnosis`.
- لا يتضمن هذا commit إصلاحًا أو rollback أو QA write. القرار التالي للمالك بعد مراجعة التقرير.

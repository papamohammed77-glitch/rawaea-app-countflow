# تقرير G16-A-FIX-2-RESUME — استكمال التوثيق والتحقق

**التحقق:** 2026-12-28 · **Repo:** `papamohammed77-glitch/rawaea-app-countflow` · **Branch:** `main` فقط  
**Staging:** `rawaea-staging` / `hfzznsiprnwkpayskzhu`  
**حدود هذه المهمة:** read-only للتطبيق والاختبارات وDB؛ لا تعديل code/tests/DB، لا QA جديد، لا rollback. التغيير المسموح: هذا التقرير وCURRENT_STATE/Card §0 فقط.

## 1. Position

- **Baseline:** `24a14b7ec1d0e75e4b6778732d13a858eaae0351`.
- **HEAD الحالي عند قطع الأدلة:** `e17caf9002f650e07aa7c964e5ec7769b0904689`.
- **رسالة/توقيت HEAD:** `test(supervisor): align Today contract with approved D3 scope` — 2026-12-28 04:18:19Z.
- **بعد baseline:** 39 commits، 19 مسارًا فريدًا تغيّر.
- **Latest docs commit قبل هذا التقرير:** `574278767ce1d9541f8031e60de0576fb0530785`; **Latest code/test commit:** `e17caf9`. كانت وثيقتا الحالة لا تزالان تذكران `7206bb7`.
- **Report file:** لم يكن موجودًا؛ GitHub أعاد 404 لـ`Reports/TASK_G16A_FIX2_RESUME_REPORT.md`.

### 1.1 git log آخر 25 وجميع commits بعد baseline

الجدول مرتّب من الأحدث إلى الأقدم؛ أول 25 صفًا هي `git log -25`. العمود الأخير = الملفات التي غيّرها commit حسب GitHub commit metadata. الجدول يتضمن الـ39 جميعًا:

| # | SHA | الرسالة | الملفات |
|---:|---|---|---:|
| 1 | `e17caf9002f650e07aa7c964e5ec7769b0904689` | test(supervisor): align Today contract with approved D3 scope | 1 |
| 2 | `0d38d7017687748f7139ea1b4d1e0019b5dfdd0d` | test(supervisor): align RLS policy proof with D3 gate | 1 |
| 3 | `fb692003d8a95c507c38f5ec4b370b15a8703388` | fix(supervisor): restore D3 own and unassigned session scope | 4 |
| 4 | `50914589af887cd3307b9d522fa035c46bb26b58` | fix(db): enforce D3 own-assigned or unassigned open scope | 1 |
| 5 | `d85ec4b33a19a445e7381e2cca4f32189353407b` | chore(db): sync member-read migration to Staging ledger | 1 |
| 6 | `6533cff12bf534c3c073a7c0ec985280baeb4cad` | test(supervisor): prove closed member and live variance isolation | 2 |
| 7 | `c27110126af0de899c6a13e06404e131f9876194` | fix(db): restrict Supervisor member visibility to open sessions | 1 |
| 8 | `893e5accfc8af24e5f68c223d85b0fab7e37280f` | chore(db): align applied migration source versions | 3 |
| 9 | `dcaedc72405b47b8d6e69f0c6e87f1416145002d` | test(supervisor): cover all session-scoped D-RLS policies | 2 |
| 10 | `374d8849cc4a54ca2959b4ac0d416dc89beb7542` | chore(db): align session read policy migration filename | 1 |
| 11 | `6a5e51c6629c07b783169d84e8969acb63c520b1` | fix(db): secure remaining Supervisor session read policies | 1 |
| 12 | `566f8324c551e7a7962853a12263c577f0d19793` | test(supervisor): verify D3 open-session policy closure | 2 |
| 13 | `af3b195e31967efdad907f8495f12c09c917ffef` | fix(db): enforce D3 open-only recount and media reads | 1 |
| 14 | `f544e4b798797084da3d267965651007ec085bb5` | test(supervisor): align 0/0 source contract and image scope | 1 |
| 15 | `fd062998f4364a40cdad3ae05d590522d85305e7` | fix(db): scope Supervisor product images to open sessions | 1 |
| 16 | `88cc8d608c9f49797a5b080413f5a95245411cf7` | test(supervisor): G16-A-FIX-2-RESUME tests | 3 |
| 17 | `3a330e4e4eb7b85cb411243ed38b0fe456f6432d` | fix(db): close Supervisor closed-session read bypasses | 1 |
| 18 | `5237f486fb7aa32546aa1b2634db2157146471be` | fix(supervisor): empty state for 0/0 (no items/expected yet) | 1 |
| 19 | `4f3bec1d90f671aac17996cbbcb6e57720bd1908` | chore(db): unify migration filename/ledger version | 2 |
| 20 | `bb8e909f59b5a1a50259d29f9766967e501e06db` | fix(qa): Golden QA assertion + run inside rollback | 1 |
| 21 | `0833ba1ccac75e659a9e99bd83b6a41e0a60953b` | test(supervisor): update 6 stale contract assertions | 1 |
| 22 | `54526fa8f8e2afd3d4215bbac18893a2461138fb` | fix(db): RLS — supervisor reads open sessions only (D-RLS) | 1 |
| 23 | `86b2eee3e9b5694f928e3514b77793bd369b9886` | test(supervisor): G16-A-FIX-2-RESUME — verify position + RLS scope | 1 |
| 24 | `574278767ce1d9541f8031e60de0576fb0530785` | docs(supervisor): G16-A-FIX-2 recovery diagnosis | 3 |
| 25 | `7206bb7379ea3660706ab553f2938c04bf1e4c48` | test(supervisor): QA_G16A2_ Golden QA rollback | 1 |
| 26 | `509e045c0160a3f9668c9e52beb3ab5f2c75ac55` | test(supervisor): QA_G16A2_ Golden QA rollback | 1 |
| 27 | `3ec607244cddb96ef3356b0ea95562f698f0c923` | test(supervisor): QA_G16A2_ Golden QA rollback | 1 |
| 28 | `2efd30ed7ccb5b52294cf740495ecc524bfdc424` | test(supervisor): QA_G16A2_ Golden QA rollback | 1 |
| 29 | `0066bbe49032869350e0c3c37256e39cede69deb` | test(supervisor): G16-A-FIX-2 KPI denominator coverage | 1 |
| 30 | `57ada7a2b8e0d76d0b81881fc0ac095318074cfd` | test(supervisor): G16-A-FIX-2 Team action coverage | 1 |
| 31 | `d543eea3d0c43fa52810af8e8bc89af3a10e366e` | test(supervisor): G16-A-FIX-2 ledger browser coverage | 1 |
| 32 | `dd999cbd0e6f56fd9f724b740b140b72d7f6b47e` | test(supervisor): G16-A-FIX-2 source contracts | 1 |
| 33 | `051aca01c0c6b5a7054b77c4e86ce4ba6c3a4da1` | test(supervisor): G16-A-FIX-2 browser coverage | 1 |
| 34 | `73e97b15a2732cd8299c19aee45c88615e97c808` | fix(supervisor): UI consistency — denominators, dots, counts, supervisor display | 1 |
| 35 | `ccc34deb7b3e1b9c0c570198b66dda7545d369ad` | feat(supervisor): team member remove/pause/resume/rotate actions | 1 |
| 36 | `66a57e60abcf80d029d10930e9b1f24f9e95fcb4` | feat(supervisor): live read-only variance ledger for supervisor | 1 |
| 37 | `fe259543f71b7cc77ee3cfe449acece4d323ca4a` | fix(supervisor): Today tab includes planned/no-supervisor ops + loads selected session data | 2 |
| 38 | `e3a99acf0bf32dc7928a4bd7f4f9505b41acd67a` | test(supervisor): G16-A-FIX-2 diagnosis | 2 |
| 39 | `9dee3aaf25f391b0f60e1c58c19e71d2e2b749c0` | docs(supervisor): G16-A-CI-FIX report + CLICK_OK checklist | 3 |

### 1.2 HEADs

- **App/Test HEAD:** `e17caf9002f650e07aa7c964e5ec7769b0904689`.
- **Docs HEAD السابق:** `574278767ce1d9541f8031e60de0576fb0530785`.
- **Baseline commit:** `24a14b7ec1d0e75e4b6778732d13a858eaae0351`.
- commit هذا التقرير سيضيف docs فقط ولا يغير كود التطبيق/الاختبارات المشار إليه أعلاه.

## 2. Implemented changes

### 2.1 D-RLS — Supervisor open-session read

**الملفات:** `database/migrations/20261228030657...sql`, `20261228034201...sql`, `20261228040820...sql`; والاختبارات `tests/g16a-fix2-resume-rls-rollback.sql`, `tests/unit/countflow-quality.test.mjs`.

**قبل — أول migration لم تضع status predicate في helper:**
```sql
WHERE s.id=p_session_id
 AND (counting_private.is_platform_owner()
 OR counting_private.is_assigned_session_supervisor(s.id)
 OR (counting_private.has_project_permission(s.project_id,'app.supervisor.access')
```
`20261227231107...` L14–23.

**بعد — الدالة النهائية:**
```sql
AND s.status IN ('planned','active','paused','review')
AND (counting_private.is_assigned_session_supervisor(s.id)
 OR (s.supervisor_member_id IS NULL AND ...))
```
`20261228040820...` L14–21. `can_read_supervisor_session` تسمح بالمالك أو `is_supervisor_session_in_scope`، L52–69.

**Callers الموحّدة:** `can_read_count_session`, `can_read_count_assignment`, `can_read_count_presence`, نسختا `can_read_count_entry`, `can_access_countflow_topic`, `count_operation_member_kpis`, `count_session_heatmap`, `count_session_kpis`.

**RLS policies المتأثرة في migrations:** `count_sessions_read` عبر `can_read_count_session`; `count_expected_read`; `count_entry_images_read`; `count_products_read`; `count_session_product_costs_read`; `count_exports_read`; `count_alerts_read`; `count_devices_read`; `count_locations_read`; `count_exports_storage_read`; `count_evidence_read`; `count_shelf_images_read`; `count_audit_read`; `count_pending_intake_resolutions_read`; `count_image_read`; `shelf_images_counter_read`. D3 استبدل status-only helper بنطاق Supervisor نفسه في المسارات التي تتضمن شرط Supervisor.

**Write gate لم يتوسع:** `is_assigned_session_supervisor()` ما زالت حاكمة لكتابة/إدارة فريق العملية؛ السماح بقراءة NULL-supervisor لا يمنح حق إدارة الفريق.

### 2.2 D3 — Today: own-assigned + unassigned open only

**`Countflow-supervisor.html:743–744`**

قبل تصحيح D3، كان loader يعرض كل open project sessions:
```js
sessionRows=projectSessions.filter(row=>openStatuses.has(row.status));
```
بعد:
```js
const openStatuses=new Set(['planned','active','paused','review']);
sessionRows=projectSessions.filter(row=>openStatuses.has(row.status)&&(row.supervisor_member_id==null||String(row.supervisor_member_id)===String(member.id)));
```
عملية مشرف آخر محجوبة؛ عملية المشرف الحالي أو NULL تظهر. عقد Unit #258 عُدّل في `e17caf9` ليتطابق مع ذلك.

### 2.3 D-EmptyState — حالة 0/0

**`Countflow-supervisor.html:938–942`; Unit #261 L4578–4587.**

قبل: غياب expected/products/events كان يظهر كأنه 0/0 أو 0.0%. بعد:
```js
noImportedData=total===0&&totalProducts===0&&Number(v.count_events||0)===0
coverage=total>0?done/total*100:(totalProducts>0?Number(v.counted_products||0)/totalProducts*100:null)
```
الرسالة: **«لا توجد أصناف/رصيد مستورد بعد — لم يبدأ الجرد»** ويظهر `لم يبدأ الجرد` بدل نسبة مضللة. المنتجات المسجلة بلا رصيد مرجعي تحتفظ بنسبة 0% صحيحة.

### 2.4 تحديث 6 stale assertions

الملف: `tests/unit/countflow-quality.test.mjs`. تحديث أول في `0833ba1`، واستكمال D3 في `fb69200` و`e17caf9`.

| assertion | الموضع الحالي | قبل → بعد |
|---|---|---|
| #18 Today selection/render order | L454–480 | حدّ slice كان يتداخل مع الدالة التالية → تحديد كتلة renderer ثم فحص `todayRows` مع بقاء Today نشطًا |
| #24 Operations refresh | L555–579 | KPI summary وحده → summary + ledger معًا عبر `Promise.all` وpolling |
| #259 read-only label | L4553–4562 | «القراءة فقط» → «للقراءة فقط» المطابقة للواجهة |
| #261 KPI denominator | L4578–4587 | توقع `sessionKpiData?.active_members` → تثبيت `kpi.active_members` ومصدر KPI الصحيح |
| #317 LVE-849 | L5645–5685 | عقد legacy/all-open خلال التوسعة → open status whitelist + current Supervisor أو NULL |
| #354 G5 | L6397–6425 | عقد الإسناد القديم → نفس نطاق D3، مع Counter مبني على assignment rows |

مقتطفات diff فعلية:
```js
// #24 before
if(tab==='operations'){renderOperationLists();await loadOperationMonitorSummary();return}
// after
if(tab==='operations'){renderOperationLists();await Promise.all([loadOperationMonitorSummary(),loadSupervisorVarianceLedger()]);startSupervisorVariancePolling();return}
```
```js
// #259 before → after
assert.match(supervisor,/القراءة فقط/);
assert.match(supervisor,/للقراءة فقط/);
```
#317 و#354 أُعيد تثبيتهما على own/NULL بعد تصحيح D3. اختبار #258 أضيف/وُحّد مع العقد نفسه في `e17caf9`.

### 2.5 Golden QA والاختبارات الأخرى

- `tests/g16a-fix2-supervisor-qa-rollback.sql`: Today/Team، منع كتابة العملية بلا مشرف، audit assertion يستخدم `qa.g16a2_new_member`، ثم `ROLLBACK` واستعلامات post-rollback.
- `tests/g16a-fix2-resume-rls-rollback.sql`: fixture داخل `BEGIN/ROLLBACK` لعمليات own/unassigned/foreign/completed/cross-project، Owner historical read، realtime وKPI وعضوية الفريق.
- وجود السكريبتين مثبت من Git؛ **لا يوجد log تنفيذ مباشر مؤكد** ضمن الأدلة الحالية. لم يُعَد تشغيل QA احترامًا للأمر.

### 2.6 تغييرات أخرى بعد baseline

`Countflow-supervisor.html`: Today loader/selection، read-only live variance ledger باستخدام RPC موجود وpolling 3 ثوانٍ، Team pause/resume/remove/switch، وتوحيد KPI/labels.  
`tests/e2e/smoke.spec.ts`: Browser coverage لهذه الوظائف.  
ملفات تشخيص read-only: `tests/g16a-fix2-phase0-readonly.sql`, `tests/g16a-fix2-resume-phase0-readonly.sql`.  
لا يدّعي التقرير إغلاق العمل ولا يغيّر أيًا من هذه الملفات.

## 3. D-RLS proof

**Snapshot Staging:** جلسة واحدة فقط `planned`، مشرفها معيّن؛ `active=0`, `completed=0`, `planned=1`. التعريف الحالي: `can_read_supervisor_session` = platform Owner OR `is_supervisor_session_in_scope`; والأخيرة تفحص الحالات الأربع وتسمح own-assigned أو NULL-supervisor ضمن الصلاحيات.

**SQL probe المنفذ read-only داخل rollback:**
```sql
BEGIN;
SELECT set_config('request.jwt.claim.sub','f99e12a4-c059-47d4-9174-f523042e3799',true);
SET LOCAL ROLE authenticated;
SELECT auth.uid(),
 counting_private.is_supervisor_session_in_scope('53f08400-4f28-4b46-b767-ebf04eeeb58d'),
 counting_private.can_read_supervisor_session('53f08400-4f28-4b46-b767-ebf04eeeb58d'),
 (SELECT count(*) FROM public.count_sessions WHERE id='53f08400-4f28-4b46-b767-ebf04eeeb58d');
RESET ROLE;
ROLLBACK;
```
**النتيجة:** UID = `f99e12a4-c059-47d4-9174-f523042e3799`; scope = true؛ read helper = true؛ RLS rows = 1. هذا يثبت الجلسة المخططة الحالية فقط.

**حدود الإثبات:** لا توجد active أو completed session حاليًا. لذلك منع Supervisor من completed وإتاحة completed للمالك غير مثبتين حيًا؛ فرع Owner ظاهر في تعريف الدالة لكن لا توجد عينة completed لتجربته. fixture SQL يحتوي هذه السيناريوهات، لكن تنفيذه غير مثبت هنا. **Source/policy = PASS؛ live planned = PASS؛ live active/completed = UNKNOWN.**

## 4. Tests

| النوع | Quality Gate | Counter Quality |
|---|---:|---:|
| Unit/Source | 375 PASS / 0 FAIL / 0 SKIP | 375 PASS / 0 FAIL / 0 SKIP |
| Browser E2E | 74 PASS / 2 FAIL / 5 SKIP | 73 PASS / 2 FAIL / 6 SKIP |
| Workflow | **FAIL** | **FAIL** |

وحدة الاختبارات من logs الفعلية: `# tests 375`, `# pass 375`, `# fail 0`, `# skipped 0` بكل workflow.

**E2E failures:**
1. Today test يتوقع ظهور `QA_G16A2_PLANNED_OTHER_SUPERVISOR`. هذا يخالف D3 الذي يحجب عملية مشرف آخر؛ test contract قديم.
2. Team test لا يجد البطاقة `data-assigned-member="00000000-0000-4000-8000-000000000194"` بعد التبديل. log يثبت فشل locator؛ سبب جذري غير مثبت.
الاختباران نُفذا وفشلا؛ الأعداد أعلاه توضح باقي pass/skip.

## 5. CI

التشغيلان على HEAD `e17caf9002f650e07aa7c964e5ec7769b0904689`، event push، status completed.

| Workflow | Run ID | Job ID | بدء UTC | Conclusion | الرابط |
|---|---:|---:|---|---|---|
| CountFlow quality gate | 52223156736 | 161493568685 | 2026-12-28 04:18:24Z | **FAILURE** | https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/52223156736 |
| CountFlow Counter Quality | 52223156631 | 161493567967 | 2026-12-28 04:18:24Z | **FAILURE** | https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/52223156631 |

Quality Gate انتهى 04:22:07Z؛ Counter Quality انتهى 04:21:12Z. فشل workflow بسبب E2E أعلاه وليس Unit/Source. **CI = FAIL** ولا يوجد PASS على HEAD التطبيق/الاختبارات هذا.

## 6. Golden QA

**UNKNOWN** — لا يوجد execution log مباشر يمكن التحقق منه، ولم يُعد تشغيل Golden QA في هذه المهمة. السكريبت: `tests/g16a-fix2-supervisor-qa-rollback.sql`، ويحتوي ROLLBACK وفحوص cleanup بعده.

**فحص cleanup المباشر read-only في Staging الآن:** كل النتائج صفر: sessions، accounts، members، products، expected balances، entries، images، session costs، exports، assignments، devices، presence، audit المطابقة لعلامات QA.  
إذًا **QA residual rows = 0**، لكن ذلك لا يثبت تنفيذ Golden QA.

## 7. Migration metadata

**ثمانية ملفات main تطابق prefix/ledger version:**
1. `20261227231107_countflow_g16a_fix2_supervisor_project_session_read_scope_v1.sql`
2. `20261228030657_countflow_g16a_fix2_resume_supervisor_open_session_read_v1.sql`
3. `20261228034201_countflow_g16a_fix2_resume_supervisor_closed_read_bypass_v1.sql`
4. `20261228034905_countflow_g16a_fix2_resume_product_image_open_session_scope_v1.sql`
5. `20261228035100_countflow_g16a_fix2_resume_d3_open_session_storage_recount_scope_v1.sql`
6. `20261228035345_countflow_g16a_fix2_resume_remaining_session_read_policies_v1.sql`
7. `20261228035649_countflow_g16a_fix2_resume_member_read_open_session_scope_v1.sql`
8. `20261228040820_countflow_g16a_fix2_resume_d3_assigned_or_unassigned_scope_v1.sql`

تم حل mismatch السابق بتوحيد مصدر النسخة الأولى إلى prefix `20261227231107`.

**فجوة جديدة مؤكدة:** ledger Staging يسجل `20261228041950_countflow_g16a_fix2_resume_member_read_own_or_unassigned_open_scope_v1`، لكن GitHub يعيد 404 لملف:
`database/migrations/20261228041950_countflow_g16a_fix2_resume_member_read_own_or_unassigned_open_scope_v1.sql`.
تعريف helper الحالي في DB يطبق own OR NULL open-session scope، لكن مصدر migration غير محفوظ على main. لا يمكن ادعاء source sync مكتمل. لم تُنشأ migration أو تُغيّر DB في هذا العمل.

## 8. Empty state

قبل: لا expected ولا products ولا count events، ومع ذلك كانت الواجهة تظهر 0/0 أو 0.0%.  
بعد: `Countflow-supervisor.html:938–942` يحدد `noImportedData` ويعرض **«لا توجد أصناف/رصيد مستورد بعد — لم يبدأ الجرد»** مع `لم يبدأ الجرد`. إذا وُجدت منتجات دون رصيد متوقع، تبقى 0% محسوبة وصحيحة.

## 9. What remains

1. تعديل عقد E2E Today ليتوقع حجب عملية المشرف الآخر وفق D3.
2. تحليل trace/artifact وإغلاق فشل Team بعد التبديل.
3. إعادة Quality Gate وCounter Quality بعد الإصلاح.
4. استعادة مصدر migration `20261228041950` إلى Git بمهمة منفصلة دون إعادة تطبيق DB migration.
5. تشغيل Golden QA لاحقًا وتوثيق log وpost-rollback counts.
6. إثبات active/completed live RLS في بيئة فيها هذه الحالات وبإذن QA مناسب.
7. Owner CLICK_OK والقبول على جهاز فعلي بعد إغلاق البنود السابقة.

## 10. Honest verdict

**NEEDS_FIXES**

السبب: CI workflowان FAIL بسبب E2E؛ واحد يناقض D3 والآخر يفشل بعد تبديل عضو؛ migration مسجلة في Staging لكن مصدرها غير موجود في Git؛ Golden QA وlive active/completed proof غير مثبتين. **المهمة ليست مغلقة وغير جاهزة لـOwner CLICK_OK.**

## 11. Owner CLICK_OK checklist

مؤجل؛ لا توجد قائمة CLICK_OK قابلة للتنفيذ قبل إغلاق E2E وmigration source gap وإثبات QA/CI.

## 12. UNKNOWN list

- Golden QA execution log: لا يوجد log مباشر ضمن الأدلة المتاحة ولم يُعد التشغيل.
- Active/completed live RLS cases: لا توجد جلسات بهذه الحالات في Staging الحالي.
- Team E2E root cause: المتاح locator failure فقط؛ الجذر غير مثبت.
- SQL source لنسخة migration `20261228041950`: ledger موجود وملف Git مفقود.
- أي CI على docs-only commit بعد كتابة هذا التقرير يجب التحقق منه مستقلًا؛ نتائج CI أعلاه تخص Code/Test HEAD `e17caf9`.

---
**حدود التنفيذ:** docs-only؛ لا code/test/DB changes، ولا QA جديد، ولا rollback، ولا إغلاق للمهمة.

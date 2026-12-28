# تقرير إغلاق G16-A-FIX-3 — Supervisor Removal Semantics + Operation Selector

**التاريخ:** 2026-12-28  
**الحالة التقنية:** CLOSED — **Owner CLICK_OK:** PENDING  
**مستودع التنفيذ:** `papamohammed77-glitch/rawaea-app-countflow` · `main` فقط  
**رأس التطبيق والاختبارات المتحقق منه:** `96904ecbeaee8c4fe6a9fc2d47b3312ce4dc0e9a`  
**Staging:** `rawaea-staging` · `hfzznsiprnwkpayskzhu`

## 1. الحكم التنفيذي وقرار العقد

تم تنفيذ الإصلاح المحدد في واجهة Supervisor، مصادر SQL، اختبارات Unit/Playwright وGolden QA.

**توضيح إلزامي بشأن كلمة removed:** قاعدة G10-FIX C5 المعتمدة في Card §3 و`CURRENT_STATE`، مع قيد Staging الفعلي `count_assignments_status_check`، تقرر أن الإزالة حدث علاقة وليس حالة لسجل الإسناد التاريخي. القيد يسمح فقط بـ`assigned / active / paused / done` ولا يسمح بـ`removed`. لذلك بقي سجل `count_assignments` التاريخي `paused` بعد الإزالة، بينما صار سجل العلاقة في `count_session_team_members` هو `removed` مع `removed_at`. لم أغيّر القيد أو أضف حالة/عمودًا مخالفًا للعقد. هذا يحقق معنى «إزالة حدثًا، لا إيقافًا مؤقتًا» دون إتلاف تاريخ العد أو تغيير حساب/عضوية المشروع.

## 2. PHASE 0 — DIAGNOSE (مصدر + Staging)

1. **زر إزالة Team:** `Countflow-supervisor.html:1555` يستدعي `sb.rpc('count_mission_team_remove',{p_session_id,p_member_id})`. يوجد كذلك مسار نافذة إدارة الفريق عند السطر 689 ويستدعي RPC نفسه. دالة `public.count_mission_team_remove(uuid,uuid)` تفوض إلى `counting_private.count_mission_team_remove_impl(uuid,uuid)`.
2. **SQL قبل/بعد:** داخل `count_mission_team_remove_impl`:
   - قبل: صفوف `count_assignments` النشطة حالتها `assigned/active`، وsnapshot العلاقة حالته `assigned/active/paused`.
   - بعد: تحديث الإسناد إلى `paused` لحفظ التاريخ؛ تحديث snapshot إلى `status='removed', removed_at=now()`؛ وكتابة تدقيق `operation.counter.removed`. الإسناد والعضوية وحركات العد تبقى محفوظة.
   - قيد Staging الفعلي: `count_assignments_status_check = assigned | active | paused | done`. لا توجد قيمة `removed` في هذا العمود.
3. **مصدر تسمية «متوقف/راحة»:** في رأس G16-A-FIX-2 المرجعي `60a0fb9`، `Countflow-supervisor.html:552-553` كان `count_assignments.status='paused'` يرسم «راحة» مع أفعال استئناف/إراحة، و`:568` كان يرسم «متوقف مؤقتاً» عندما يكون الإسناد `paused` وsnapshot `paused`. هذا هو مصدر الالتباس، وليس حالة حساب المستخدم. بعد الإصلاح: سجل الإسناد القديم يظهر «سجل محفوظ» فقط، والعضو الذي يحمل حدث إزالة يُستبعد من Team roster.
4. **حالة العضو المقصودة:** العضو يصبح «متاحًا» على مستوى المشروع إذا لم يكن له أي تكليف مفتوح آخر. إذا بقي تكليف مفتوح في عملية أخرى فلا يصبح متاحًا. تحقق Golden QA من الحالتين عبر `count.operation.assignable` وقائمة المرشحين.
5. **أفعال Team:** قبل الإصلاح: إزالة، إيقاف مؤقت، استئناف، وإراحة/تبديل. بعد الإصلاح: إزالة وتبديل فقط. لا توجد أزرار أو مسارات واجهة pause/resume في Team، ونافذة التبديل لا تعرض «إراحة فقط».
6. **محدد العملية:** `Countflow-supervisor.html:721-742` يحمّل العمليات ضمن مشروع المشرف ونطاق D3: المفتوحة والمسندة للمشرف الحالي أو ذات `supervisor_member_id IS NULL`. يحافظ على الاختيار الصريح السابق؛ وإلا يفضل عملية المشرف المسندة؛ وإذا بقيت عملية واحدة يختارها تلقائيًا. المحدد مخفي عند صفر/عملية واحدة ويظهر فقط إذا تعددت العمليات المرئية. اختيار بطاقة Today يمر عبر `selectSession` نفسه. محدد المشروع لم يُحذف ولم يتغير.
7. **استخدام paused:** استعلام Staging وجد 59 دالة في `public/counting_private` تحتوي `paused`، و36 دالة منها تذكر `count_assignments` و`paused` معًا. لذلك لم يُحذف دعم الحالة من النظام كله؛ فهي لازمة لحفظ التاريخ وإعادة الإسناد/التفعيل وبعض حالات العمليات. بيانات Staging وقت التحقق: `assigned=1`, `active=0`, `paused=1`, `done=0`, و`removed snapshots=0` بعد rollback. هذه أعداد قاعدة Staging الحالية وليست ادعاءً عن كل البيئات.

## 3. PHASE 1 — REMOVAL SEMANTICS

- إزالة أفعال pause/resume من Team renderer، قائمة الإسنادات، event handlers ونافذة التبديل.
- إظهار السجل التاريخي `paused` بصفته «سجل محفوظ» فقط، لا حالة تشغيل أو إجراء متاح.
- Team roster يستبعد صف الإسناد إذا كان ضمن معرّفات الإزالة.
- لا يقرأ Supervisor جدول snapshots مباشرةً؛ D-RLS كان يحجب صفوفه. أضيف RPC محدود `count_mission_team_removed_assignment_ids(uuid)` يعيد UUIDs للإسنادات المُزالة فقط بعد التحقق من `auth.uid()` ونطاق العملية عبر `can_read_supervisor_session` أو صلاحيات `team.read/team.manage/control.read`. التنفيذ لـ`authenticated` فقط؛ `anon/PUBLIC` لا يملكان EXECUTE. لم تتغير سياسة RLS.
- دالة `count_session_kpis` بقيت `SECURITY INVOKER`. أضيفت `counting_private.count_session_active_members_impl(uuid)` كدالة داخلية محدودة تعيد aggregate فقط، وتعيد فحص صلاحية العملية، لمنع RLS من إخفاء حدث الإزالة عن KPI. EXECUTE لـ`authenticated` فقط.
- لم تتغير الجداول أو الأعمدة أو القيود أو فهارس البيانات.

## 4. PHASE 2 — OPERATION SELECTOR

- اختيار تلقائي للأولوية: الاختيار الصريح السابق → العملية المسندة للمشرف → العملية الوحيدة المرئية (بما في ذلك NULL-supervisor).
- إخفاء selector عند صفر أو عملية واحدة، وإظهاره عند تعدد المرشحين فقط.
- بطاقات Today تستمر في تغيير العملية المختارة عبر مسار الاختيار نفسه.
- D3 وproject scoping وD-RLS (open-only) محفوظة؛ لا تعرض عمليات مشرف آخر.

## 5. PHASE 3 — TESTS / GOLDEN QA / CI

**Golden QA:** `tests/g16a-fix3-supervisor-removal-qa-rollback.sql` — PASS على Staging:
- نفّذ إزالة حقيقية بـ`count_mission_team_remove` تحت هوية Supervisor.
- تحقق من event `removed` و`removed_at`، حفظ سجل الإسناد والعضوية وحركة العد، وعدم احتساب العضو في KPI.
- تحقق من أن المشرف يستطيع قراءة ID عبر RPC المحدود بعد الحدث.
- لا تكليف آخر → `count.operation.assignable` حاضر والعضو يظهر مرشحًا.
- تكليف مفتوح آخر في مشروع/عملية أخرى → permission غائب والعضو لا يظهر مرشحًا.
- تنفيذ `ROLLBACK` ثم إثبات 11 فئة متبقية = صفر:

| الفئة | الناتج |
|---|---:|
| QA accounts | 0 |
| QA members | 0 |
| QA sessions | 0 |
| QA assignments | 0 |
| QA team snapshots | 0 |
| QA session teams | 0 |
| QA teams | 0 |
| QA team members | 0 |
| QA products | 0 |
| QA entries | 0 |
| QA audit | 0 |

**CI النهائي على رأس التطبيق `96904ec`:**

| المسار | GitHub Actions | Unit/Source | Production Playwright |
|---|---:|---:|---:|
| CountFlow Quality Gate | `52351224976` · #1833 · SUCCESS | 379/379 · 0 failed | 77 passed · 5 skipped · 0 failed |
| CountFlow Counter Quality | `52351225057` · #1074 · SUCCESS | 379/379 · 0 failed | 76 passed · 6 skipped · 0 failed |

اختبارا G16-A-FIX-3 الجديدان للإزالة ومحدد العملية اجتازا Playwright في التشغيلين. كما نجحت اختبارات المصدر التي تثبت حذف أزرار pause/resume، أولوية الاختيار، RPC القراءة المحدود، helper الـKPI، وعدم تغيير schema.

روابط التشغيل:
- [Quality Gate #1833](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/52351224976)
- [Counter Quality #1074](https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/52351225057)

## 6. الملفات والترحيلات

- `Countflow-supervisor.html` — Team actions, removed-ID read, member filtering, selector.
- `database/migrations/20261228172017_countflow_g16a_fix3_removed_assignment_effects_v1.sql` — candidate and active-member KPI exclusion for removed snapshots.
- `database/migrations/20261228172220_countflow_g16a_fix3_scoped_active_members_kpi_helper_v1.sql` — scoped aggregate helper.
- `database/migrations/20261228173533_countflow_g16a_fix3_removed_assignment_ids_read_rpc_v1.sql` — least-privilege removed-ID read RPC.
- `tests/unit/countflow-quality.test.mjs`, `tests/e2e/smoke.spec.ts`, `tests/g16a-fix3-supervisor-removal-qa-rollback.sql`.

## 7. COMMITS على main

- Removal core: `662910dfa66b5c1278bf7f6d93b034cfa617425b`
- Selector: `ddd69b525eaa580dc7d49e66737aae6a607b6329`
- Tests + QA baseline: `ce2b3cfa43a67288f95f68a3b56e94fcca471aff`
- KPI/RLS follow-up: `2c4f563b1545027544eb26fa0f6f35ecc5ebda59`
- Legacy unit contract update: `cc43eb4ed4407eb8311eaa2fd18799530b52359f`
- Migration ledger/source alignment: `d7bdbba27c20b5c488f2e573643444902b86347c`
- Roster reference/E2E correction: `ed3c02b469ee661f041cd581346379ff8c414ad1`
- Scoped removed-ID RPC: `ecbdd5ff78cc19816414f9519e9f5287fa063d85`
- QA ordering correction: `59d16d02d61368d4f013829a48123b36a2f02608`
- Unit assertion syntax repair: `b1a16c90da9a5b427f9c10e2da8196f7dc03bbd4`
- E2E fixture + roster expectation: `4b237809847fefadd703287688cd0d1027855bd3`
- Final selector cleanup: `96904ecbeaee8c4fe6a9fc2d47b3312ce4dc0e9a`

## 8. Owner CLICK_OK — قبول بصري يدوي (PENDING)

1. تسجيل الدخول بمستخدم Supervisor مسند إلى عملية واحدة: تظهر العملية المختارة تلقائيًا ويختفي selector.
2. عند تعدد العمليات المرئية: يظهر selector؛ والتحويل من بطاقة Today يغيّر العملية النشطة.
3. في Team: الأفعال الوحيدة إزالة وتبديل؛ لا تظهر «موقوف مؤقت» ولا إيقاف/استئناف.
4. إزالة عداد: يختفي من roster وتعود إتاحته في قائمة الإضافة إذا لم يكن له تكليف مفتوح آخر.
5. عضو له تكليف مفتوح آخر: يظل غير متاح ولا يظهر كمرشح.
6. تأكيد أن حدود المشروع وعمليات المشرفين الآخرين لم تتغير.

**الخلاصة:** G16-A-FIX-3 مغلقة تقنيًا على `main`; Golden QA = 0 residual rows؛ كلا مساري CI PASS. **لا يُدّعى Owner CLICK_OK** قبل مراجعة المالك للواجهة المنشورة.

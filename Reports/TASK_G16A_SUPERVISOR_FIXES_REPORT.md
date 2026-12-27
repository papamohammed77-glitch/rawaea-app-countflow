# CountFlow — تقرير تنفيذ G16-A: إصلاح Today وقرارات المالك D1–D5

**التاريخ:** 27 ديسمبر 2026 — Africa/Cairo  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` — `main` فقط  
**Staging:** `rawaea-staging` — `hfzznsiprnwkpayskzhu`  
**رأس التطبيق/الاختبارات:** `a9ba2de3367836848c94f4d6700d22585e6c370f`

## 1. الملخص التنفيذي

- **D6 / Today:** أصلحنا القفز من Today إلى Operations، وإخفاء العمليات التي `supervisor_member_id IS NULL`، وأضفنا تحديثاً يدوياً كاملاً مع الإبقاء على Heatmap polling/Broadcast.
- **D3:** القراءة للعمليات غير المسندة منفصلة عن الكتابة؛ helper الكتابة الصارم لم يتغير.
- **D1:** اعتماد/إعادة تفعيل/إلغاء جهاز وتجاوز موثق لطابور المزامنة للمشرف المسند للعملية فقط، مع التدقيق.
- **D2:** Team يستخدم مرشحي Counter النشطين والمتاحين على مستوى المنصة عبر RPC scoped بالعملية.
- **D4:** أزيل عرض/قراءة Pending legacy من Supervisor فقط؛ الجداول ومسارات Owner/Control/Counter باقية. عرض unknown `count_entries` الجديد باقٍ.
- **D5:** direct upsert للعضوية النشطة الموجودة، وRPC ذري لإنشاء/إعادة تفعيل العضوية؛ كلاهما خلف C2 guard.
- **Golden QA:** Staging RLS/RPC حقيقي داخل `BEGIN/ROLLBACK` PASS؛ كل QA counts بعد rollback = صفر.
- **CI:** تشغيل Quality Gate `52173102780` وCounter Quality `52173102762` انتهيا FAILURE على الرأس أعلاه. فشل الخطوة المحددة لم يكن قابلاً للاسترجاع من job-log endpoint في هذه الجلسة؛ السبب التفصيلي UNKNOWN، ولا ندّعي PASS.

## 2. Phase 0 — Diagnosis وSQL outputs

### 2.1 Today قبل الإصلاح

| العنصر | الحالة قبل G16-A |
|---|---|
| Loader | `loadSupervisorTab('today') → loadLive()`; KPI من `count_session_kpis` وHeatmap من `count_session_heatmap`. |
| قائمة العمليات | `loadSessions()` كانت تقيد `count_sessions` بشرط `supervisor_member_id = member.id`. |
| اختيار بطاقة Today | `selectSession()` كان يحول التبويب صراحةً إلى Operations. |
| Heatmap | RPC جلسة محددة؛ تحديث دوري كل 10 ثوانٍ أثناء Today وعند Broadcast/العودة. |
| التحديث اليدوي | تحديث Heatmap منفصل؛ لا زر واضح لتحديث Today/المؤشرات معاً. |
| Pending legacy | قراءة وعرض `count_pending_intakes` و`count_pending_intake_resolutions` بحد 500 صف. |

**Root causes:** (1) انتقال قسري من Today إلى Operations في `selectSession()`. (2) مرشح `supervisor_member_id = member.id` يحجب عمليات NULL. (3) عدم وجود إجراء Today واحد لتحديث القائمة والتقدم والHeatmap معاً.

### 2.2 قراءات Staging — SELECT فقط

| القياس | نتيجة Phase 0 |
|---|---:|
| Pending total / unresolved / resolved | 0 / 0 / 0 |
| عمليات `supervisor_member_id IS NULL` | 0 |
| حسابات Counter active / عضويات Counter active | 1 / 1 |
| Counters متاحة بلا إسناد مفتوح | 0 |
| `device.manage` في صلاحيات دور Supervisor الخام | 1 صف |
| ملفات `Reports/*SUPERVISOR_INDEPENDENT_REVIEW*.md` على main | غير موجودة |

`count_mission_team_candidates` كان platform-wide بالفعل في نافذة «فريق العملية»، لكن تبويب Team الرئيسي كان يستخدم `count_project_count_capable_members(project_id)`. كما أن صلاحية `device.manage` الخام كانت موجودة، لكن قائمة السماح داخل `has_project_permission()` لا تجعلها نافذة للمشرف.

**المراجع:** `Reports/G16A_PHASE0_DIAGNOSIS.md`، `tests/g16a-phase0-readonly.sql`.  
**المصدر:** `Countflow-supervisor.html` — الدوال `loadSessions()`, `selectSession()`, `renderOperationLists()`, `renderOperationCard()`, `loadLive()`, `refreshHeatmapAuthoritatively()`, `loadSupervisorTab()`.

## 3. Phase 1 — Today + D3

**الملفات:** `Countflow-supervisor.html`، `database/migrations/20261227193000_countflow_g16a_supervisor_unassigned_session_read_scope_v1.sql`.

**Before:** اختيار البطاقة يغيّر التبويب؛ العمليات غير المسندة غير موجودة في القائمة؛ لا وسم «بدون مشرف».  
**After:**
1. `selectSession()` يحفظ التبويب الحالي، يحدّث العملية المحددة ويعيد تحميل التبويب نفسه؛ لا انتقال تلقائي إلى Operations.
2. `loadSessions()` تجلب عمليات المشروع ثم تحتفظ بالعملية التي Supervisor لها NULL أو مسندة للمشرف الحالي.
3. بطاقة العملية والقائمة تعرض «بدون مشرف» عند NULL.
4. العمليات بلا مشرف قابلة للقراءة والمراقبة فقط؛ لا إسناد فريق أو تحكم في الأجهزة منها.
5. زر `refreshToday` ينفذ `refreshCockpitAuthoritatively()`؛ Heatmap auto-refresh وBroadcast والـfallback مستمرة.

**D3 Security:** أضيف `counting_private.can_read_supervisor_session(uuid)` للقراءة. يسمح بقراءة عملية NULL للمشرف النشط في المشروع وصاحب الصلاحيات المطلوبة، أو المالك، أو المشرف المسند للعملية. استُخدم في سياسات ودوال SELECT ذات الصلة فقط. بقي `is_assigned_session_supervisor()` كما هو، وبقي `can_write_counter_assignment()` وحارس C2 صارمين. لم تتحول صلاحية القراءة إلى صلاحية تعديل أو إسناد.

## 4. Phase 2 — D1 Device approval

**الملفات:** `Countflow-supervisor.html`، `database/migrations/20261227194500_countflow_g16a_supervisor_device_approval_scope_v1.sql`.

**Before:** لا أزرار اعتماد/تجاوز في Supervisor؛ `device.manage` لم تكن نافذة عبر allowlist العامة.  
**After:**
- `counting_private.can_manage_session_device(session_id)` يتحقق من العملية المفتوحة، ومشرف الجلسة المسند، وعضوية Supervisor النشطة وصلاحية `device.manage`.
- RPC جديد `public.count_supervisor_set_device_status(session_id,device_id,status)` يعتمد/يعيد تفعيل/يلغي جهاز Counter تابعاً لعضو مسند للعملية نفسها، ويسجل `device.approved` / `device.reactivated` / `device.revoked` في سجل التدقيق.
- RPC `count_waive_device_queue` الحالي مُدّد للسماح للمشرف المسند إلى الجلسة ذاتها؛ ويشترط أن يكون العداد نفسه مسنداً إليها. سبب التجاوز مطلوب (10 أحرف على الأقل).
- أضيفت أزرار «اعتماد الجهاز» و«تجاوز موثق» في عرض أجهزة الفريق، ولا تظهر إلا لمشرف العملية المسند.
- لا UPDATE عام على `count_devices`؛ ولا تغيير في واجهة Admin أو RPC الحالي الخاص به.

## 5. Phase 3 — D2 Platform-wide candidates

**الملف:** `Countflow-supervisor.html`.

**Before:** تبويب Team يقرأ `count_project_count_capable_members(project_id)` ويخفي Counter نشطاً في مشروع آخر أو بلا عضوية في المشروع الحالي.  
**After:** Team يقرأ `count_mission_team_candidates(p_session_id)` ويستخدم `user_id` من مرشحي المنصة. تبقى نتيجة المرشحين scoped بالعملية المختارة. عند قبول مرشح من مشروع آخر/بلا عضوية، تمر الإضافة عبر RPC ذري ينشئ العضوية ثم الإسناد؛ لا إنشاء يدوي غير محروس.

## 6. Phase 4 — D4 hide Pending legacy

**الملفات:** `Countflow-supervisor.html`، `database/migrations/20261227200000_countflow_g16a_pending_intakes_private_from_supervisor_v1.sql`.

**Before:** لوحة Pending، render/loader، زر Refresh، Broadcast subscriptions وقراءات `.limit(500)` في تطبيق المشرف.  
**After:** أزيلت اللوحة وجميع وظائف/استدعاءات Pending من Supervisor؛ أضيف التعليق:
`legacy — Owner decision — system-private`.
أزيل فرع Supervisor من سياسات SELECT للجدولين فقط. لم تُحذف الجداول ولم تُحذف بيانات. بقيت فروع Owner/Control/Counter، وبقيت قراءة unknown `count_entries` الجديدة عبر `loadUnknownCountEntries()`.

اختبار D4 في Golden QA يدرج سجل Pending مؤقتاً: Supervisor لا يراه تحت RLS، والمالك يراه؛ ثم Rollback.

## 7. Phase 5 — D5 both assignment methods

**الملف:** `Countflow-supervisor.html`.

- العضوية النشطة الموجودة في المشروع: مسار `count_assignments.upsert` المباشر محفوظ مع `project_id + session_id + member_id + location_id`.
- الإسناد الموقوف للنطاق نفسه يستأنف بواسطة `count_rotate_session_member` للحفاظ على التاريخ.
- إذا كانت عضوية Counter مفقودة/موقوفة: `count_mission_team_add(session_id,user_id)` الذري؛ يستدعي `count_ensure_membership_and_assign_member` لإنشاء/إعادة تفعيل العضوية والإسناد ضمن حارس C2.
- التداخل داخل العملية يعرض رسالة واضحة؛ وعند رفض DB بسبب إسناد مفتوح في عملية أخرى تظهر «العضو مسند لعملية أخرى — أزله أولاً».
- إذا اختير رف فرعي لمرشح يتطلب إنشاء عضوية جديدة، يمنع التطبيق التحويل الصامت إلى إسناد لكل العملية؛ يطلب «كل مواقع العملية» أولاً لأن RPC الذري ينشئ scope شاملاً.
- direct upsert وRPC الذري كلاهما اختُبرا ضد إعادة الإسناد إلى عملية مفتوحة أخرى.

## 8. Phase 6 — Golden QA وCI

### Golden QA — Staging

**الملف:** `tests/g16a-supervisor-qa-rollback.sql`.  
الاختبار يستخدم RPCs الحقيقية وسياسات RLS الحية وJWT claims داخل معاملة تنتهي بـ`ROLLBACK`.

| المجال | النتيجة |
|---|---|
| D3 | Supervisor يقرأ عملية NULL وKPI/Heatmap؛ strict write helper يرفض NULL؛ Supervisor آخر لا يقرأ عملية الأول. PASS |
| D1 | جهاز pending → active؛ طابور غير فارغ → waived؛ audit events موجودة. PASS |
| D2 | عدّاد من مشروع آخر يظهر مرشحاً، والـRPC ينشئ عضويته في المشروع الهدف ثم يسنده. PASS |
| D4 | Pending legacy مؤقت غير مقروء للمشرف ومقروء للمالك. PASS |
| D5 | Direct upsert لعضوية قائمة وatomic RPC لعضوية منصة جديدة. PASS |
| C2 | direct assignment وatomic RPC يرفضان إسناد الشخص نفسه لعملية مفتوحة ثانية. PASS |
| Cleanup | كل QA_G16A counts بعد ROLLBACK = 0. PASS |

**Counts بعد Rollback:** sessions=0, accounts=0, memberships=0, devices=0, presence=0, assignments=0, audit=0.

### Unit / Browser / CI

- Unit/source assertions القديمة التي كانت تتوقع القفز إلى Operations أو عرض Pending أو مرشحي المشروع فقط عُدلت إلى قرارات G16-A.
- أضيفت تغطية مصدرية لـD1–D5، وGolden QA contract، وتحديثات Playwright لإثبات البقاء في Today، إخفاء Pending، واستدعاء device approve/waive.
- أحدث تشغيلين على الرأس `a9ba2de3367836848c94f4d6700d22585e6c370f`: Quality Gate `52173102780` وCounter Quality `52173102762` = FAILURE. لم يكن محتوى الخطوة الفاشلة قابلاً للاسترجاع من log endpoint؛ لذلك **سبب الفشل، وعدد Browser pass/fail/skip في آخر تشغيل = UNKNOWN**. لا ندعي نجاح Playwright/CI.

## 9. سجل commits

**الـ8 atomic commits الأساسية:**
1. `a92c90c854459221246d9bd96c6d005ce02c2aa9` — test: G16-A diagnosis outputs.
2. `ebf33014f1ccd7434a3c8e894038cc1a5c81147d` — fix: Today + NULL-supervisor read scope.
3. `4966ffe11d5d4f6b7fa5af1c6bd1c1707d386e3d` — feat: D1 device approval.
4. `b8d961f6b694e6fbb317c7c5ad4df0c0ec4e3d69` — feat: D2 platform candidates.
5. `6d15b4fc51e3236d3a104d440ed2a94a2443e0a5` — fix: D4 hide Pending.
6. `c334339c2b9b8cb349f39edafbd0bb2d53450f19` — fix: D5 dual assignment paths.
7. `178ea2ced0a247445066f8a9a6b5eb027ec30461` — test: G16-A Unit/E2E + QA_G16A.
8. `[هذا commit]` — docs: G16-A report + current state + takeover card.

**تصحيحات Unit/QA لاحقة:** `098551404efd58080101fb2ac9c22eb3969ded22`, `e2d752ed48853ee3e31bce93b6f3982c13073a3f`, `58ee80dd9f23ab59f5c81faabaec75be44263e04`, `f3c759d93b05896f677a58945401dacc78b221b5`, `a9ba2de3367836848c94f4d6700d22585e6c370f`.

## 10. Rollback / حدود الإغلاق

- UI/source: التراجع يكون بـ`git revert` للـcommit المحدد على main؛ لا force-push.
- Migrations مطبقة forward-only؛ عند الحاجة لتصحيحها Migration تعويضية، لا حذف سجل Migration ولا إعادة صلاحية Pending للمشرف.
- لا جداول جديدة ولا تغييرات أعمدة/مخطط. لا Admin UI، Items، Clients، Counter، P1 duplicate-barcode، D-01–D-04 أو G16-B performance.
- Owner CLICK_OK، تسجيل الدخول الحقيقي بحسابات محمية، واختبار جهاز ميداني فعلي لم تُنفذ.
- **الحكم:** تنفيذ D1–D5 واختبارات Staging المعاملية PASS؛ Today source/RLS/SQL behavior ثابتة؛ قبول Browser/CI النهائي FAIL ويحتاج إصلاحاً/إعادة تشغيل قبل إعلان release acceptance.

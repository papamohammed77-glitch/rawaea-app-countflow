# تقرير G16-A-CI-FIX — تشخيص CI والإصلاح وإغلاق E2E

**التاريخ:** 2026-12-27  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow`  
**الفرع:** `main` فقط  
**رأس التطبيق/الاختبارات النهائي:** `24a14b7ec1d0e75e4b6778732d13a858eaae0351`  
**النتيجة:** Quality Gate PASS · Counter Quality PASS · Today Browser E2E PASS.

## 1. الملخص التنفيذي

- جُلبت سجلات GitHub Actions الأصلية، وحددت كل الإخفاقات التي أوقفت CI بعد G16-A، ثم أُصلحت الشيفرة والـtest harness والـassertions المرتبطة بها.
- أُصلح خلل حقيقي في استبدال العداد بحساب منصة: كان مصدر المرشحين يعيد `user_id` بينما واجهة Supervisor كانت تتعامل معه كأنه `count_members.id`.
- أُصلح عرض إشعار العملية بلا مشرف في Team tab، وصارت الرسالة تظهر بعد إعادة رسم قائمة الإسنادات مع تعطيل أدوات الكتابة.
- استُخدم RPC ذري موجود مسبقًا `count_ensure_membership_and_replace_counter` لتنفيذ الاستبدال في جميع النطاقات النشطة وحفظ السجل وحارس C2. لم يُنشأ RPC أو جدول أو عمود جديد.
- لا توجد تغييرات Supabase أو Staging ضمن G16-A-CI-FIX. لم تُنشأ QA fixtures دائمة.

## 2. المرحلة 0 — تشخيص CI من السجلات الفعلية

### 2.1 التشغيلان الأصليان

| Workflow | Run | Job | الخطوة الفاشلة | Head |
|---|---:|---|---|---|
| Quality Gate | 52173102780 | 161332680296 · `source-and-streaming-tests` | `Run public production browser E2E` | `a9ba2de3` |
| Counter Quality | 52173102762 | 161332609864 · `counter-quality` | `Run Counter browser E2E` | `a9ba2de3` |

أُعيد رصد مجموعة الإخفاقات نفسها على الرأس `bc404dd85975e03e020e183616c22259aaebbebe` في التشغيلين 52174078868 و52174078925. لم يكن الخلل في تثبيت Chromium أو اكتشاف الاختبارات أو Deno؛ كانت الإخفاقات الأصلية في Browser E2E.

### 2.2 كل إخفاق وسببه

**Failure 1 — حقل مرشح الإسناد مع عملية بلا موقع**
- الاختبار: `tests/e2e/smoke.spec.ts:1248` — Supervisor assignment locations stay inside the selected operation site and refresh when operations change.
- Assertion: السطر 1288، `#assignMember`، Expected enabled / Received disabled.
- السبب: واجهة G16-A تستدعي `count_mission_team_candidates(p_session_id)`؛ محاكاة Supabase المشتركة في Playwright لم تكن تنفذ هذا RPC، فأعادت القائمة الفارغة وأُغلق حقل الإسناد.
- التصنيف: عقد G16-A/D2 صحيح؛ مصدر البيانات الوهمي قديم.

**Failure 2 — قائمة البديل في تدوير فريق Supervisor**
- الاختبار: `tests/e2e/smoke.spec.ts:1351` — Supervisor workspace selects today's operation, rotates team members, and reports KPIs.
- Assertion الأصلي: السطر 1387 لم يجد خيار العضو ذي المعرّف `…194`.
- السبب المركب: المرشح القادم من RPC هو حساب منصة بمعرّف `user_id=…195`، وليس عضوية مشروع بمعرّف `count_members.id=…194`. كما أن كود نافذة التبديل كان يستخدم `candidate.id` ويمرر قيمة العضوية إلى RPC يتطلب `p_user_id`.
- التصنيف: خلل إنتاجي حقيقي في عقد D2/استبدال العداد، إضافة إلى اختبار كان يستخدم المعرف القديم.

**Failure 3 — حساب عدد أجهزة المزامنة**
- الاختبار: `tests/e2e/smoke.spec.ts:1424`، assertion عند السطر 1574.
- Expected substring: `505`.
- الحساب من Fixture: إجمالي الأجهزة 505؛ الأجهزة ذات طابور غير صفري 504؛ مجموع العمليات المنتظرة 507. الجهاز المتزامن بطابور صفر يدخل في إجمالي الأجهزة ولا يدخل في عدد الأجهزة ذات الطابور.
- القرار: تعديل assertion الخاص بعدد الأجهزة ذات الطابور إلى 504، مع إبقاء assertion إجمالي عناصر `[data-team-device]` = 505، وقيمة مجموع الطوابير = 507.

### 2.3 الإخفاقات الوسيطة التي ظهرت أثناء الإصلاح

- بعد تصحيح IDs، كشف المتصفح أن `loadAssignments()` يعيد رسم قائمة الفريق بعد عرض إشعار NULL-supervisor، فيمحو إشعار القراءة فقط. عُكس ترتيب العرض ليُرسم الإشعار بعد تحميل الإسنادات.
- كشف Playwright أن اختبار اختيار البديل ظل يستخدم `member_id`؛ حُوّل إلى `user_id` مع assertion صريح على الخيار.
- كشف Node unit test رقم 257 أن assertion المصدر كان يفرض عقد `candidate.id` القديم. حُدّث إلى عقد `user_id` والـRPC الذري، ثم صُحح literal إلى template literal لتجنب خطأ الاقتباس.
- في تشغيل وسيط على الرأس `9690713` كشف Browser E2E أن mock محليًا لاستبدال العداد يستدعي متغير `team` غير معرف، فيرمي `ReferenceError` قبل تحديث العرض. أُزيل التكرار وأصبح mock Supervisor يسجل النداء ثم يفوض التنفيذ إلى mock الذري المشترك. بذلك نجح أيضًا اختبار Operations المشترك الذي يستخدم نفس الـRPC.

## 3. المرحلة 1 — الإصلاحات

| الملف | الموقع | التعديل | سبب/عقد |
|---|---|---|---|
| `tests/e2e/smoke.spec.ts` | 441 وما بعدها | إضافة محاكاة `count_mission_team_candidates` في shared RPC mock، بمفاتيح `user_id` وشروط الدور والحساب والانشغال وسجل العملية | مطابق لعقد D2 بدل إرجاع قائمة فارغة |
| `Countflow-supervisor.html` | 278–285 | تحميل الإسنادات أولًا ثم إعادة عرض إشعار NULL-supervisor | منع `renderAssignedRoster` من محو إشعار القراءة فقط |
| `Countflow-supervisor.html` | 485–510 | مرشحو التبديل يُعرضون بـ`user_id`؛ الاستبدال يستخدم `count_ensure_membership_and_replace_counter`، والإراحة/الاستئناف يحتفظان بـ`count_rotate_session_member` | حساب منصة قد لا يملك عضوية مشروع بعد؛ RPC الذري ينشئ/يعيد تفعيل العضوية ويستبدل كل نطاق نشط ويحفظ التاريخ وحارس C2 |
| `tests/e2e/smoke.spec.ts` | 1220–1238 | توحيد mock Supervisor مع atomic shared RPC، بلا mutation مكرر أو متغير غير معرّف | منع divergence وReferenceError داخل الـfixture |
| `tests/e2e/smoke.spec.ts` | 1408 | إضافة E2E مستقل لـToday/NULL supervisor/«بدون مشرف»/البقاء في Today/الفريق للقراءة فقط/التحديث اليدوي/تفاعلية Heatmap | يغلق D6/D3 في Browser |
| `tests/e2e/smoke.spec.ts` | 1528 و1721 | اختيار البديل بـ`user_id` وتصحيح عدد الأجهزة ذات الطابور إلى 504 مع إبقاء إجمالي الأجهزة 505 ومجموع الطوابير 507 | تصحيح عقد الهوية وحساب Fixture |
| `tests/unit/countflow-quality.test.mjs` | اختبار المصدر #257 | تثبيت عقد `replacementCandidates` وRPC الاستبدال الذري | يمنع رجوع اختبار المصدر إلى سلوك G15 القديم |

### 3.1 سلوك الاستبدال النهائي

- نافذة Supervisor تعرض الحساب المؤهل باستخدام `candidate.user_id`.
- استبدال العضو يستدعي `count_ensure_membership_and_replace_counter(p_session_id,p_outgoing_member_id,p_user_id,p_location_ids)` مرة واحدة.
- `p_location_ids=null` يطلب من RPC أن يحدد النطاقات النشطة من قاعدة البيانات المقفلة؛ لا يعتمد على قائمة مواقع مرسلة من العميل.
- Pause/Resume يظلان على `count_rotate_session_member`.
- لم تتغير سياسات RLS أو أعمدة الجداول أو قيود C2.

## 4. المرحلة 2 — إعادة تشغيل CI النهائية

**الرأس الذي اختُبر:** `24a14b7ec1d0e75e4b6778732d13a858eaae0351`.

| Workflow | Run | Job | النتيجة |
|---|---:|---:|---|
| CountFlow quality gate | 52181313655 | 161359230929 | **SUCCESS** |
| CountFlow Counter Quality | 52181313735 | 161359230927 | **SUCCESS** |

- Quality Gate: Deno type-check PASS؛ Unit/Source **371 PASS / 0 FAIL**؛ Pages build PASS؛ Playwright discovery PASS؛ Pages production commit parity PASS؛ Browser E2E **74 PASS / 5 SKIP / 0 FAIL**.
- Counter Quality: Unit/Source **371 PASS / 0 FAIL**؛ Playwright discovery PASS؛ Browser E2E **73 PASS / 6 SKIP / 0 FAIL**.
- لا توجد Jobs فاشلة في أي من التشغيلين النهائيين. أعداد SKIP محفوظة كما أبلغ عنها Playwright، ولا تُحسب إخفاقات.

## 5. المرحلة 3 — Today Tab Browser E2E

**PASS في التشغيلين النهائيين.** الاختبار `G16-A Supervisor Today includes unassigned sessions and manually refreshes coverage` عند `tests/e2e/smoke.spec.ts:1408` أثبت:
1. ظهور العملية التي يكون فيها `supervisor_member_id IS NULL` ضمن Today.
2. ظهور تسمية «بدون مشرف».
3. اختيار العملية لا يغير التبويب؛ تبقى الصفحة في Today.
4. الملخص المحدد يبين العملية و«بدون مشرف».
5. Team tab يعرض إشعار أن العملية بلا مشرف، ويظل `assignMember` و`assignTask` معطلين.
6. زر «تحديث اليوم» ينفذ تحديث Heatmap فعليًا في الاختبار، وتبقى الصفحة في Today.
7. خلية Heatmap تظهر بعناصر `role=button` و`tabindex=0`.

كما نجح اختبار Supervisor workspace الذي يغطي التدوير وKPIs، واختبار قائمة الأجهزة والطوابير، واختبار عمليات اليوم والـheatmap.

### 5.1 Owner CLICK_OK — تحقق مرئي على Staging

اختبارات Browser CI تستخدم رابط Cloudflare Pages العام ومحاكاة Supabase للسيناريوهات الوظيفية. لم يتم تسجيل دخول بشري حي إلى Staging في هذه المهمة؛ لذلك يلزم تحقق المالك التالي قبل القبول المرئي:

1. تسجيل الدخول إلى تطبيق Supervisor ببيانات مشرف Staging.
2. التأكد من فتح تبويب Today.
3. الضغط على عملية من بطاقات اليوم والتأكد من بقاء التبويب Today وظهور ملخصها والتقدم.
4. التأكد من ظهور عملية بلا مشرف — عند وجودها — بتسمية «بدون مشرف».
5. الضغط على خلية تغطية في Heatmap، وفتح تفاصيل الموقع ثم إغلاقها.
6. الضغط على «تحديث اليوم» والتحقق من تجدد المؤشرات.
7. فتح Team للعملية بلا مشرف والتأكد أن أدوات الإسناد والكتابة معطلة وأن العرض للقراءة فقط.

**لا يُعد هذا التقرير نفسه Owner CLICK_OK.**

## 6. المرحلة 4 — التوثيق والتغييرات

### Commit chain

- `c27cc96` — تشخيص Phase 0 وسجل الفشل.
- `4f439c4` — shared candidate RPC mock.
- `8519f5b` — Today E2E وإصلاح عدد الطوابير.
- `3fb4183` — إصلاح استبدال الحساب على مستوى التطبيق عبر atomic RPC.
- `59fe5de` — توثيق عقد الاستبدال الذري في الاختبارات.
- `c40acc1` — تحديث اختبار المصدر لعقد G16-A.
- `a146857` — منع محو إشعار NULL-supervisor.
- `df7ffd2` — تصحيح اختيار البديل من member_id إلى user_id.
- `9690713` — تصحيح صياغة assertion المصدر.
- `24a14b7` — توحيد محاكاة atomic replacement في اختبارات Supervisor وOperations.
- docs commit — هذا التقرير وتحديث `CURRENT_STATE.md` وTakeover Card.

### الملفات المعتمدة

- `Reports/TASK_G16A_CI_FIX_REPORT.md` — هذا التقرير.
- `Reports/TASK_G16A_SUPERVISOR_FIXES_REPORT.md` — تفاصيل تنفيذ G16-A.
- `Reports/G16A_PHASE0_DIAGNOSIS.md` — تشخيص G16-A الأصلي.
- `CURRENT_STATE.md` — رأس الحالة الحي.
- `Reports/00_TAKEOVER_CARD.md` — §0 live state و§7 debt tracking.

## 7. Staging وQA وRollback

- لم تُطبق Migration جديدة، ولم يتغير Schema أو سياسات RLS في G16-A-CI-FIX.
- لم تُكتب QA بيانات إلى Staging ولم تُنفذ تغييرات على المخزون أو القيود التشغيلية.
- Golden QA الخاص بـG16-A، الذي يستخدم RLS/RPC الحقيقية داخل `BEGIN/ROLLBACK`، ظل PASS وفق التقرير الأساسي؛ Post-rollback QA sessions/accounts/members/devices/presence/assignments/audit = 0.
- لذلك QA rows = **0** لهذه المهمة.
- Rollback للتغييرات البرمجية يتم فقط عبر Git revert لالتزامات الكود/الاختبار ذات الصلة، بترتيب عكسي؛ لا يوجد DB rollback مطلوب.

## 8. المتبقي / حدود التحقق

- **CI failure:** لا يوجد على الرأس النهائي.
- **Today Browser E2E:** PASS في Quality Gate وCounter Quality.
- **Unknown في سبب فشل CI:** لا يوجد؛ أسباب الإخفاقات الأصلية موثقة أعلاه.
- **Owner CLICK_OK:** PENDING حتى ينفذ المالك قائمة Staging المرئية.
- **Physical-device acceptance:** لم يُنفذ ضمن هذه المهمة.
- **Out-of-scope CI failures:** لا توجد إخفاقات متبقية تستلزم إضافتها إلى Card §7.

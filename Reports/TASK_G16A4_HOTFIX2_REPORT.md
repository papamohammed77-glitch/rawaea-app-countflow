# تقرير تنفيذ G16A4-HOTFIX-2 — إصلاح البحث الذكي في فريق العملية

**التاريخ:** 2026-12-30  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` · **الفرع:** `main`  
**بيئة DB:** `rawaea-staging` · `hfzznsiprnwkpayskzhu`  
**CODE / TEST HEAD:** `e8a92eeb2c05f00ca9b1b8ff934d47f9479c0705`  
**الحالة:** IMPLEMENTED · DATABASE VERIFIED · GOLDEN QA PASS · BOTH CI PASS

## 1. النتيجة النهائية

- إصلاح بحث نافذة **Operations → Today → Team (فريق العملية)**: البحث بالاسم واسم المستخدم والبريد الإلكتروني؛ تحديث فوري مع debounce 250ms.
- مصدر المرشحين يبقى platform-wide عبر عقد D2 نفسه؛ لا مصدر مشروع قديم ولا توسيع RLS.
- البحث يعيد للواجهة `user_id` و`display_name` فقط؛ البريد واسم المستخدم لا يُكشفان في النتائج.
- الإضافة تظل عبر `count_mission_team_add`، وحارس C2 لم يتغير.
- Golden QA وUnit/Source وPlaywright وCI كلاهما PASS.

## 2. Phase 0 — التوثيق أولاً

**تم قبل أي تعديل كود.**
- Commit Phase 0 المطلوب: `a57976e5d3e426964ab98988a983c570992ce990`.
- Polish توثيقي Phase 0: `24158015048db5e05e803be3a01f0e5740268213`.
- أُنشئ `Reports/ACCEPTED_MILESTONES.md` وسُجلت M-01 إلى M-10.
- Card §4 أضيف إليه **Law 7** لحماية السلوكيات المقبولة، وقاعدة إعادة تقييم العناصر المؤجلة قبل البدء.
- `DEFERRED_ITEMS.md`: أضيف G18 وG16A4-TEAM-MODAL-SEARCH كعناصر 🔴؛ أضيف قسم «مُلغى». لم ننقل أي عنصر قديم إلى «مُلغى» لعدم وجود دليل على تغيّر الرؤية.
- التزامن النهائي للتوثيق موجود في Card §0 وCURRENT_STATE؛ انظر commit التسليم في §10.

## 3. Phase 1 — التشخيص والسبب الجذري

**النتيجة CONFIRMED:**
1. تبويب Team الرئيسي ونافذة Team modal كانا يستعملان المصدر نفسه: `public.count_mission_team_candidates(p_session_id)`. هذا RPC يعتمد مرشحي المنصة العالميين وفق D2، وليس قائمة أعضاء المشروع القديمة.
2. RPC الأصلي يعيد `user_id, display_name` فقط. دالة الـmodal القديمة كانت تصفي النتائج محلياً على `display_name` فقط؛ لا تطابق `count_members.username` أو بريد Auth.
3. كان هناك event handler مفوض على `root.oninput`، لذلك لم يكن غياب listener هو السبب. لكنه بلا debounce، وكان التحديث محلياً فقط.
4. تحت هوية المشرف المسند على Staging، RPC المرشحين عمل وأعاد مرشحاً مؤهلاً واحداً. صلاحية authenticated موجودة؛ لم يظهر حظر RLS.
5. الخلاصة: الخلل في **مدى البحث وآليته**، لا في platform-wide candidate source ولا في RLS.

### مخرجات Staging الحية

- `count_mission_team_candidate_search` بالاسم: **1**.
- بالـusername: **1**.
- بالبريد: **1**.
- مصطلح غير مطابق: **0**.
- `authenticated EXECUTE = true`، و`anon EXECUTE = false`.
- نتيجة RPC: `TABLE(user_id uuid, display_name text)` فقط.

## 4. Phase 2 — الإصلاح

### Frontend

**الملف:** `Countflow-supervisor.html`

- `populateMissionTeamDialog` يبدأ عند L731.
- ربط مباشر لحدث `input` عند L871.
- يستدعي `count_mission_team_candidate_search` عند L882.
- debounce = **250ms** عند L894؛ يتم إلغاء المؤقت السابق، وتجاهل النتائج القديمة بواسطة `searchRevision`.
- يطابق البحث الاسم واسم المستخدم والبريد من خلال الخادم، لا عبر تحميل هذه الحقول للمتصفح.
- الحالات:
  - مصدر المنصة فارغ فعلاً: «لا يوجد عدادات متاحون في النظام».
  - المصدر موجود لكن البحث لم يطابق: «لا يوجد عدادات متاحون مطابقون».
  - فشل الاتصال: رسالة خطأ مستقلة، لا تُعرض كقائمة فارغة.
- اختيار النتيجة يظل `user_id`، والإضافة عبر RPC الحالي مع الحفاظ على حارس C2.

### Database RPC

**Migration مطبقة:** `20261230165728_countflow_g16a4_hotfix2_mission_team_candidate_search_v1`.

- دالة داخلية `counting_private.count_mission_team_candidate_search_impl(uuid,text)` تعيد استخدام `count_mission_team_candidates_impl` نفسه؛ لا تعيد بناء الأهلية أو تتجاوز D2/C2.
- المطابقة: `display_name`، و`count_members.username` للمشروع المستهدف، و`auth.users.email`.
- لا تُرجع البريد أو اسم المستخدم. تعيد فقط `user_id/display_name`.
- الـwrapper العام SECURITY INVOKER؛ المساعد الخاص SECURITY DEFINER مع `search_path = ''`.
- التنفيذ للمستخدم المصادق فقط؛ anon محظور.
- لا جداول أو أعمدة أو سياسات RLS جديدة أو معدلة.

## 5. Phase 3 — اختبارات الانحدار

### Unit / Source

`tests/unit/countflow-quality.test.mjs:6884`:
- المصدر العالمي نفسه.
- RPC البحث الجديد.
- input listener و250ms debounce.
- منع النتائج المتأخرة.
- حالتا empty state منفصلتان.
- عدم تسريب email/username في مخرجات الواجهة.
- عقد صلاحيات wrapper وعدم وجود DDL.

### Playwright

`tests/e2e/smoke.spec.ts:2084`:
- مصدر فارغ فعلياً → رسالة «لا يوجد عدادات متاحون في النظام» وتعطيل حقل البحث.

`tests/e2e/smoke.spec.ts:2110`:
- مصطلح لا يطابق → رسالة «لا يوجد عدادات متاحون مطابقون».
- بحث بالاسم، ثم username، ثم الاسم والبريد.
- النتائج تظهر في الاختيار.
- إضافة العداد من النافذة عبر المسار الحالي.
- الحفاظ على سجل الفريق والتليمترية دون أخطاء Browser `pageerror`.
- الاختبار ينتظر استدعاء كل بحث بعد debounce قبل الانتقال للمصطلح التالي.

### بوابة حماية M-01 إلى M-10

قبل لمس الكود، نجحت اختبارات الأساس على HEAD `e059fbd037e2b48fca603d243fe3026e13db05be`:
- Quality Gate `52454069020`: 388 Unit/Source PASS، 78 Browser PASS.
- Counter Quality `52454068967`: 388 Unit/Source PASS، 77 Browser PASS.
ثم أعيد تشغيل كامل regression على رأس HOTFIX-2 النهائي؛ انظر §7.

## 6. Golden QA — Staging

**الملف:** `tests/QA_G16A4H2_team_modal_search_rollback.sql` (189 سطراً).

- استُخدمت العملية المفتوحة والمشرف والعداد المؤهل الموجودون بالفعل في Staging.
- اختُبر البحث بالاسم والبريد واسم المستخدم، والبحث غير المطابق.
- اختُبرت إضافة العداد إلى الروستر النشط، ثم إزالته، ثم اختفاءه من الروستر مع بقاء Snapshot `removed` و`removed_at` وسجل التدقيق.
- المعاملة انتهت بـ`ROLLBACK`، وتم التأكد من استعادة حالة الإسناد الموقوف وSnapshot/Audit السابقة تماماً.
- لم يتم إنشاء Session أو حساب أو موقع أو فريق QA في قاعدة البيانات.

**نتيجة post-rollback:** `qa_sessions=0` · `qa_locations=0` · `qa_teams=0` · `qa_members=0` · `qa_active_assignments=0`.

## 7. CI النهائي — نفس رأس الكود والاختبارات

| Workflow | Run | Unit / Source | Browser E2E | النتيجة |
|---|---:|---:|---:|---|
| CountFlow quality gate | `52799290883` (1900) | 389 PASS / 0 FAIL / 0 SKIP | 79 PASS / 0 FAIL / 5 SKIP | **SUCCESS** |
| CountFlow Counter Quality | `52799290714` (1141) | 389 PASS / 0 FAIL / 0 SKIP | 78 PASS / 0 FAIL / 6 SKIP | **SUCCESS** |

كلا التشغيلين على `e8a92eeb2c05f00ca9b1b8ff934d47f9479c0705`.
Quality Gate اجتاز أيضاً Deno Edge type-check، وفحص ملفات التطبيق وXLSX streaming، وبناء Cloudflare Pages، واكتشاف Playwright، واختبارات Pages Production.

## 8. ACCEPTED_MILESTONES وDEFERRED

- **M-01 إلى M-10:** محفوظة كما أكد المالك؛ لم تتغير عقودها.
- **M-11:** أضيف بعد نجاح البحث وGolden QA وCI؛ تفاصيله في `Reports/ACCEPTED_MILESTONES.md`.
- **Law 7:** باقٍ في Card §4، ويُلزم تحديث ACCEPTED_MILESTONES وتشغيل اختبارات السلوك المقبول قبل أي تعديل يلمسه.
- **G16A4-TEAM-MODAL-SEARCH:** أُغلق في `DEFERRED_ITEMS.md` بتاريخ 2026-12-30 ورأس الاختبارات النهائي.
- **G18:** بقي 🔴 OPEN ومؤجلاً؛ لا UI مواقع داخلية ولا Excel ولا bin/rack أو variance by bin نُفذت في هذه المهمة.
- لا G16-B ولا G17. لا عناصر قديمة نُقلت إلى «مُلغى» بلا إثبات.

## 9. الضوابط والتصنيف

- **CODE VERIFIED:** المصدر الموحد، input handler، debounce، النتائج، empty states، الإضافة عبر RPC، واختبارات Unit/Browser.
- **DATABASE VERIFIED:** دالة البحث وصلاحياتها، نتائج الاسم/username/email، وGolden QA/rollback.
- **DOCUMENT ONLY:** تحديث ACCEPTED_MILESTONES وCard وCURRENT_STATE وDEFERRED والتقرير.
- **UNKNOWN / PENDING:** لم تُلتقط جلسة Console يدوية منفصلة؛ اختبار Browser يثبت عدم وجود `pageerror`. Owner CLICK_OK للبحث المرئي الحقيقي ما زال مطلوباً.
- لم تتغير جداول أو أعمدة أو سياسات RLS. لم تُحذف صور أرفف أو سجلات أو Storage Objects.
- تم الحفاظ على D1–D5 وD-RLS وD-EmptyState وD1/D2/D3 وLaw 6 وLaw 7 وPrinciple 11.

## 10. commits والتراجع

**المراحل والـcommits:**
1. Phase 0 docs-first: `a57976e5d3e426964ab98988a983c570992ce990`؛ Polish: `24158015048db5e05e803be3a01f0e5740268213`.
2. Fix app + initial migration: `08518177358a3354a6d4937b409916c75dbf5d5f`.
3. Unit/Playwright tests: `ada95cd2751870a0ba20f8b3091cb87595db7403`؛ Golden QA SQL file: `a309d12aa39a53cbbb820e344cbaf3ea40d3d10b`.
4. Closeout docs sync: `587992788d51b4997563c0388c908e065626de7c`؛ هذا تحديث توثيقي لاحق لتدقيق أثر الاختبارات والـcommits.

**تصحيحات لاحقة ضمن السلسلة:** `eb24c95c1ced7d389e070ec13d98b7926e357906` (اختبار المصدر الفارغ)، `2e5b06b143cc11c01b77a917ae0839415cdce27b` (مطابقة مسار migration لرقم Staging)، `fbf79dca77f34c8b7e2babccb5f63e95352b8ed0` و`e8a92eeb2c05f00ca9b1b8ff934d47f9479c0705` (انتظار كل debounced search في Playwright).

- Rollback للواجهة والاختبارات: استخدام `git revert` على commits المعنية، لا reset أو force-push.
- Rollback للـRPC migration عند الحاجة: بعد تحقق عدم وجود callers، إسقاط wrapper العام ثم helper الخاص؛ لا توجد بيانات بحث محفوظة أو تغييرات جداول.
- Golden QA لم يترك أي صفوف دائمة.

## 11. Owner CLICK_OK — بحث فقط

1. افتح Supervisor على Staging ثم Operations → Today → فريق العملية.
2. ابحث باسم عداد متاح، ثم اسم المستخدم، ثم البريد؛ تأكد أن كل مصطلح يعرض نفس الحساب المؤهل.
3. أدخل مصطلحاً لا يطابق أحداً؛ يجب أن تظهر «لا يوجد عدادات متاحون مطابقون». تحقق أيضاً من رسالة المصدر الفارغ في عملية/بيئة لا يوجد بها عدادات مؤهلون.
4. لا تحتاج إلى تكرار اختبارات إضافة/إزالة المقبولة سابقاً؛ مسار الإضافة وC2 مغطيان في E2E وGolden QA.

**Owner CLICK_OK للبحث: PENDING** إلى أن يتم هذا الفحص المرئي الحقيقي.

## 12. توصيات المرحلة التالية وتسليم الاستمرارية

1. **P1 — Owner CLICK_OK:** نفّذ قائمة §11 للبحث فقط. لا تعِد فتح M-01–M-10 إلا إذا ظهر regression جديد.
2. **P2 — قانون Law 7:** أي تعديل لاحق يمس M-01 إلى M-11 يبدأ بفحص سجل ACCEPTED_MILESTONES وتشغيل regression الخاص قبل التعديل؛ عند الفشل توقف وسجّل السبب.
3. **خارج النطاق:** G18 يبقى مؤجلاً 🔴 ويعاد تقييم ضرورته قبل البدء؛ لا تبدأ G16-B أو G18 أو G17 ضمن هذا الإغلاق.

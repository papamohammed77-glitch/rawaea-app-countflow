# تقرير تنفيذ G16A4-HOTFIX — إصلاح تبويب الفريق وتبسيط الحضور

**التاريخ:** 2026-12-29  
**المستودع:** papamohammed77-glitch/rawaea-app-countflow  
**الفرع:** main فقط  
**قاعدة البيانات:** rawaea-staging · hfzznsiprnwkpayskzhu  
**CODE / TEST HEAD:** e059fbd037e2b48fca603d243fe3026e13db05be  
**الحالة:** IMPLEMENTED · GOLDEN QA PASS · BOTH CI WORKFLOWS PASS

## 1. النتيجة

- **Selects:** PASS — قائمتا العداد والموقع لم تعودا تتعطلان عند وجود جذر العملية في branch_location_id.
- **Add / Remove:** PASS — الإضافة والإزالة وإظهار سجل الإزالة اجتازت E2E وGolden QA.
- **Presence:** PASS — القسم أصبح «حضور الفريق» ويعرض الاسم والحالة وآخر ظهور فقط.
- **Tests / CI:** PASS — 388/388 Unit + Source في كل مسار؛ Quality Gate: 78 Browser PASS؛ Counter Quality: 77 Browser PASS.
- لا توجد تغييرات جداول أو أعمدة أو RLS/GRANT أو migrations. لم يُنشأ فرع.

## 2. Phase 0 — التشخيص والأدلة

### السبب الجذري CONFIRMED

المشكلة لم تكن نقص RPC أو حظر RLS. كان هناك انحراف بين شكل سجل العملية في Staging وشرط الواجهة:

- العملية الحية المختبرة: 53f08400-4f28-4b46-b767-ebf04eeeb58d.
- site_location_id = NULL، بينما branch_location_id يحتوي جذر فرع صحيحاً ومرئياً للمشرف.
- المشرف المعيّن للعملية هو 57168ee9-2af8-4e93-9862-be71aff5923c.
- تحت دور authenticated للمشرف: count_mission_team_candidates أعاد 2 مرشحين مؤهلين؛ جذر الفرع مرئي؛ count_mission_team_remove قابل للتنفيذ.
- لا توجد مواقع داخلية من الأنواع store / warehouse / shelf / bin / rack في هذا المشروع على Staging حالياً؛ لذلك يجب أن يظل خيار «كل مواقع العملية» صالحاً ومفعّلاً.

### commit الذي أدخل الانحدار

المسبب هو c6499521be441b30beda7cb1126d5fc310d269ff — وليس commit إصلاح ترتيب الروستر c216b0a أو fb09fbf.

مقتطف الفرق من المصدر:

    - const rootId=target.site_location_id||target.branch_location_id||null;
    + if(!target?.site_location_id)return [];
    ...
    - const rootId=session.site_location_id||session.branch_location_id||null;
    + const rootId=session.site_location_id||null;
    ...
    - const canAssign=canEdit&&countCapableMembers.length>0;
    + const canAssign=canEdit&&countCapableMembers.length>0&&!!session.site_location_id;

أدى ذلك إلى قائمة مواقع فارغة وتعطيل القائمتين وزر الإسناد رغم وجود جذر فرع ومرشحين وصلاحيات صحيحة. فرق الواجهة كان منطقياً/شرطياً؛ لا توجد أدلة على أن JavaScript exception هو السبب الأصلي. اختبار المتصفح الجديد يراقب pageerror ويثبت عدم صدور أخطاء أثناء الرحلة المختبرة.

## 3. Phase 1 — إصلاح القوائم والإضافة والإزالة

**الملف:** Countflow-supervisor.html

| موضع المصدر | التغيير |
|---|---|
| HTML L79 | إبقاء حقلَي الاختيار وزر الإسناد ضمن Team؛ تم تغيير عنوان لوحة الحضور. |
| operationLocationRoot L487 | دالة موحدة: site_location_id ثم branch_location_id. |
| assignableLocationsForSession L490–519 | يبدأ اجتياز شجرة المواقع من جذر العملية الفعلي، ويرجع المواقع الداخلية التابعة فقط. الفرع نفسه والمواقع خارج الفرع لا تظهر كخيارات داخلية. |
| renderAssignmentLocationOptions L522–552 | يبقي «كل مواقع العملية» قابلاً للاختيار عند وجود جذر صحيح حتى إن لم توجد مواقع داخلية حالياً. القائمتان والزر تتبع صلاحية المشرف وحالة العملية والجذر والمرشحين. |
| loadAssignments L574 | شرط canAssign يستخدم الجذر الموحد لا site_location_id وحده. |
| populateMissionTeamDialog L751 وما حولها | شرط إضافة عضو في نافذة فريق العملية يستخدم الجذر نفسه. |
| معالج assignTask L1343 وما حولها | لا يرفض العملية لمجرد أن site_location_id فارغ إذا كان branch_location_id جذرها الصحيح. |
| معالج الإزالة L1524 وما حولها | يحتفظ بـ count_mission_team_remove، ويحدّث الروستر والإسنادات والحضور وKPI دون إعادة تحميل ملخص الأجهزة من Team. |

لم أوسّع RLS أو صلاحيات RPC: تحقق Staging أثبت أن المرشحين والإزالة متاحان أصلاً للمشرف المعيّن. الإضافة تستخدم مسار العضوية/الإسناد الذري الموجود؛ والإزالة تستخدم RPC الحالي الذي يحفظ assignment.status = paused وSnapshot status = removed مع removed_at.

## 4. Phase 2 — حضور الفريق فقط

**الملف:** Countflow-supervisor.html

- L79: تغيير عنوان اللوحة إلى «حضور الفريق».
- L1212–1256: loadPresence تقرأ count_presence لأعضاء الروستر النشط فقط، ثم تعرض الاسم، و«متصل» إذا كانت آخر نبضة حديثة خلال 90 ثانية والحالة online وإلا «غير متصل»، ثم آخر ظهور.
- أُزيل من هذه اللوحة استعلام count_devices وقائمة الأجهزة و«لا توجد أجهزة مسجلة» وعدّادات الطابور ونصوص المزامنة.
- لا يوجد في هذا المسار نداء count_report_device_queue أو count_waive_device_queue أو إجراءات اعتماد/تجاوز أجهزة.
- معالج إزالة عضو Team لم يعد يستدعي loadOperationMonitorSummary كأثر جانبي؛ لذلك لا يجرّ معه قراءة الأجهزة من شاشة أخرى.
- **استمرارية Telemetry:** لم يتغير Counter. ما زال يرسل device_id عبر count_touch_presence ويكتب count_presence. قراءة أجهزة KPI المجمعة في لوحة Operations المستقلة باقية؛ فهي خارج لوحة «حضور الفريق»، ومتوافقة مع قرار الاحتفاظ بالـtelemetry للمؤشرات.

## 5. Phase 3 — اختبارات الانحدار

### Playwright

أُضيف الاختبار:
G16A4 HOTFIX Team tab enables branch-root selects, adds/removes counters, and keeps presence-only UI  
tests/e2e/smoke.spec.ts:1940

يتحقق من:
1. عملية جذرها branch_location_id مع site_location_id = NULL.
2. تمكين القائمتين وظهور مرشحي المنصة.
3. عرض المواقع الداخلية التابعة للجذر فقط، واستبعاد فرع آخر ورف تابع له.
4. الإضافة ثم ظهور العداد في الروستر.
5. الإزالة ثم اختفاء العداد من الروستر وظهور «مزال من العملية» في التاريخ.
6. عرض الاسم والحالة وآخر ظهور دون عناصر أجهزة/مزامنة.
7. عدم تسجيل Browser pageerror.

تم تحديث اختبار Team السابق الذي كان يتوقع ظهور تفاصيل طابور الأجهزة؛ العقد الحالي هو Presence-only مع بقاء تحقق Telemetry في قاعدة البيانات.

### Unit / Source

- tests/unit/countflow-quality.test.mjs:6790: عقد جذر الموقع site-or-branch وإتاحة «كل مواقع العملية» دون مواقع داخلية.
- اختبار Supervisor Team presence يثبت أن العرض يقصر على الأعضاء/الحالة/آخر ظهور، ولا يستدعي count_devices أو يعرض queue/sync، مع إثبات استمرار Counter count_touch_presence.

## 6. Golden QA — Staging

**الملف:** tests/QA_G16A4H_team_hotfix_rollback.sql (174 سطراً).

- BEGIN ثم تعيين هوية المشرف الفعلية في Staging ودور authenticated.
- أُنشئ رف QA تابع مؤقتاً لجذر الفرع لاختبار نطاق القراءة، دون إنشاء Session أو حساب أو عضوية جديدة.
- استُخدم عداد Staging مؤهل له إسناد تاريخي موقوف بنطاق NULL: إضافة/استعادة، تحقق من الروستر، إزالة، تحقق من معرّف الإسناد المُزال وعودته إلى قائمة المرشحين.
- تحقق مميز بصلاحية قاعدة البيانات من Snapshot removed وremoved_at ومن سجل التدقيق؛ تحقق المشرف نفسه تم عبر RPCs المقيدة.
- ROLLBACK ثم تحقق من عدم بقاء الرف أو إسناد نشط أو Snapshot QA، مع بقاء حالة الإسناد والسجل السابقين كما كانا قبل الاختبار.

**PASS — نتيجة ما بعد ROLLBACK:** qa_locations=0 · qa_active_assignments=0 · qa_snapshots=0. بقي صف الإسناد الأصلي paused وسجل الإزالة السابق محفوظاً.

المحاولة الأولى بإنشاء Session QA ثانية رفضها حارس التعيين لأن المشرف مرتبط بالفعل بعملية مفتوحة؛ لم تترك صفوفاً دائمة. عُدّل Golden QA ليعمل داخل العملية القائمة نفسها ثم اجتاز. لم نغيّر الحارس أو نخفف صلاحياته.

## 7. CI النهائي — نفس CODE / TEST HEAD

| Workflow | Run | Unit / Source | Browser E2E | النتيجة |
|---|---:|---:|---:|---|
| CountFlow quality gate | 52454069020 | 388 PASS / 0 FAIL / 0 SKIP | 78 PASS / 0 FAIL / 5 SKIP | SUCCESS |
| CountFlow Counter Quality | 52454068967 | 388 PASS / 0 FAIL / 0 SKIP | 77 PASS / 0 FAIL / 6 SKIP | SUCCESS |

كلا المسارين على e059fbd037e2b48fca603d243fe3026e13db05be. اجتاز Quality Gate أيضاً Deno Edge type-check وapplication script validation وallowlisted Pages build واكتشاف Playwright. الإخفاق السابق في الاختبار الجديد كان ReferenceError في تمرير متغير إلى browser context، وتم إصلاحه قبل التشغيلين النهائيين.

## 8. commits وملفات التسليم

| الغرض | Commit |
|---|---|
| إصلاح جذر الموقع والقوائم والإسناد | ac914b0b39b3266a029df9361c2c717e9ed6b0bf |
| تبسيط الحضور | 153236f410e08a0126547d1514b0423deb475c76 |
| تحديث عنوان اللوحة وعزل تحديث Team | 7fcc70609301b6e177b0ae6df6f80670a97b7f6f |
| اختبارات + Golden QA الأولية | 25a67a517f7ae17d344636ef808ce83679250e4 |
| آخر تصحيح اختبار Browser | e059fbd037e2b48fca603d243fe3026e13db05be |

تسلسل تعديلات الاختبارات وGolden QA الوسيطة: b9837f9, 5702555, f1057d7, fdc78ec, e031414, d8f56f0, c78d6da, 50c3479. جميعها على main، ولا توجد فروع.

الملفات:
- Countflow-supervisor.html
- tests/e2e/smoke.spec.ts
- tests/unit/countflow-quality.test.mjs
- tests/QA_G16A4H_team_hotfix_rollback.sql
- Reports/TASK_G16A4_HOTFIX_REPORT.md
- CURRENT_STATE.md
- Reports/00_TAKEOVER_CARD.md
- Reports/DEFERRED_ITEMS.md

## 9. الضوابط والتصنيف

- D1–D5 وD-RLS وD-EmptyState وD1/D2/D3 وLaw 6 وPrinciple 11 محفوظة.
- لا G16-B ولا G17. لم تُحذف صور أرفف أو سجلات تاريخية أو Storage Objects.
- لا جداول أو أعمدة أو migrations أو تغييرات RLS/GRANT. لم يُوسّع نطاق المشرف.
- **CODE VERIFIED:** شروط القوائم، جذر الفرع، مسار الإضافة/الإزالة، الحضور المختصر، اختبارات Browser/Unit.
- **DATABASE VERIFIED:** المرشحون، مرئية جذر الفرع، صلاحية RPCs، Golden QA، Snapshot/Audit، صفر بقايا QA.
- **DOCUMENT ONLY:** هذا التقرير وCard وCURRENT_STATE وتحديث سجل التأجيل.
- **UNKNOWN / PENDING:** قبول بصري يدوي بحساب المشرف الفعلي في Staging لم يُجرَ من جلسة المتصفح هذه؛ لذلك Owner CLICK_OK لا يزال معلقاً. العدد الحالي للمواقع الداخلية في المشروع المختبر = 0؛ وقد تحقق E2E منفصل من عرض المواقع الداخلية واستبعاد المواقع خارج الفرع.

## 10. Rollback

- لا يوجد تغيير DB مطلوب للتراجع.
- التراجع البرمجي يكون بـgit revert على commits الواجهة والاختبارات المذكورة، على main فقط؛ لا تستخدم reset/force push.
- لا تحذف بيانات أو صوراً أو سجلات. Golden QA معاملته مكتملة بـROLLBACK ولا توجد بقايا.

## 11. Owner CLICK_OK — قائمة قصيرة

1. افتح Supervisor في Staging بحساب المشرف المعيّن للعملية الفعلية.
2. افتح Team: تأكد أن «اختر عداداً نشطاً» و«الموقع / الرف» يفتحان؛ في العملية التي لا تحتوي مواقع فرعية يظهر «كل مواقع العملية».
3. أضف عداداً متاحاً، تحقق من ظهوره، ثم أزله وتأكد من اختفائه من النشط وظهور «مزال من العملية» في التاريخ.
4. تحقق أن «حضور الفريق» يعرض الاسم والحالة وآخر ظهور فقط، دون قائمة أجهزة أو تفاصيل مزامنة.

**Owner CLICK_OK: PENDING** حتى تأكيد المالك هذا الفحص الحقيقي.

## 12. توصيات المرحلة التالية وتسليم الاستمرارية

1. **الأولوية P1 — Owner CLICK_OK فقط:** نفّذ قائمة §11 في جلسة Supervisor حقيقية. الدليل المطلوب: تأكيد القائمتين، إضافة/إزالة، التاريخ، وحضور الفريق. لا يُعاد فتح إصلاح القوائم إلا إذا ظهر خلل جديد يمكن تكراره.
2. **الأولوية P2 — الاستمرارية:** ابدأ أي مهمة جديدة من Reports/00_TAKEOVER_CARD.md §0 ثم أول 200 سطر من CURRENT_STATE.md، وتحقق من main HEAD. آخر CODE/TEST HEAD هو e059fbd037e2b48fca603d243fe3026e13db05be.
3. **خارج النطاق:** لا تبدأ G16-B/G17 أو تغييرات أجهزة/مزامنة أو RLS ضمن هذا الإغلاق؛ سجل التأجيل الحالي ما زال يحفظ ما هو مفتوح.

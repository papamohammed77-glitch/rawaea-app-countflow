# G19C-2A — تقرير الاسترداد والتدقيق الجنائي

**النطاق:** قراءة فقط للكود والاختبارات وقاعدة البيانات؛ هذا التقرير لا يغلق G19C-2A ولا ينفذ إصلاحًا.

## 1. الملخص التنفيذي
- بعد خط الأساس `23e473f439d11dbbb279d8e5d663eac2a8f8f18f` وُجدت خمسة commits مرتبطة بـG19C-2A، ثم commit takeover توثيقي سابق؛ إجمالي commits قبل هذا التدقيق = 6.
- المساعد السابق أكمل Phase 0 بتقرير تشخيص، ثم نفّذ تغييرات Counter محدودة ورسائل حالة واختبارًا واحدًا لحالة غياب المواقع الداخلية.
- لم يُنفذ مسار إسناد الموقع كاملًا في Supervisor/Admin، ولم تُغلق اختبارات التدفق الشامل أو Golden QA أو تقرير الوظيفة الرسمي.
- شرط Phase 0B لم يوقف العمل: `count_assignments.location_id UUID NULL` موجود فعلًا، وأكدته قراءة `information_schema` الحية.
- التوصية: **RESUME** من Phase 2؛ لا دليل يبرر rollback، مع إبقاء قفل بدء العملية `planned` كما هو وعدم تطبيق G19C-2A-FIX.

## 2. حالة HEAD
- **HEAD الفعلي قبل تقرير الاسترداد:** `1c4d1c6741d15d8b05802687e1a743f7d01be20b` — `docs(takeover): g19c1-279e155 — takeover report`.
- **تاريخ آخر commit:** 2026-12-31 22:57:04 UTC (2027-01-01 00:57:04 بتوقيت القاهرة).
- **آخر كود:** `281dbaae69c568c72e10ec97deeab50a2dfcdcb9` — Counter scope-ready guard.
- **آخر كود/اختبارات:** `279e155ac9644ea0e12bd734d6592db8db07bdb0` — تعديل assertion لاختبار Admin Overview.
- **آخر docs:** `1c4d1c6741d15d8b05802687e1a743f7d01be20b`.
- **آخر LVE مكتمل:** G19C-1؛ G19C-2A غير مكتمل.
- **CI على HEAD `1c4d1c6741d15d8b05802687e1a743f7d01be20b`:** Counter Quality #1215 / `53051885325` = **SUCCESS**؛ Quality Gate #1974 / `53051885406` = **IN_PROGRESS** عند آخر قراءة؛ الحالة الإجمالية **PENDING**. خطوات source/unit/build/type-check في Quality Gate انتهت بنجاح، لكن Browser E2E لم يبدأ/ينتهِ بعد.

### آخر 30 commit على main قبل هذا التقرير
| # | SHA | الرسالة | المؤلف | التاريخ UTC |
|---:|---|---|---|---|
| 1 | `1c4d1c6741d15d8b05802687e1a743f7d01be20b` | docs(takeover): g19c1-279e155 — takeover report | papamohammed77-glitch | 2026-12-31T22:57:04Z |
| 2 | `279e155ac9644ea0e12bd734d6592db8db07bdb0` | test(admin): accept refreshed Overview status in E2E | papamohammed77-glitch | 2026-12-31T22:46:58Z |
| 3 | `281dbaae69c568c72e10ec97deeab50a2dfcdcb9` | fix(counter): keep save locked until location scope is ready | papamohammed77-glitch | 2026-12-31T22:42:19Z |
| 4 | `2a30deaa456a3fb7eab07f3ddddd0e32b6a3aad8` | test(admin): make Overview month fixture Cairo-date stable | papamohammed77-glitch | 2026-12-31T22:35:25Z |
| 5 | `6cbce92a7cb62dab5b90208c1dc9d360f7a3b2a2` | fix(counter): frozen fields — message clarity + activation flow | papamohammed77-glitch | 2026-12-31T22:32:01Z |
| 6 | `1815b22ac18c961d90c61f1862cd5a2aadaebe2e` | docs(counter): G19C-2A diagnosis — frozen fields · location assignment · tabs | papamohammed77-glitch | 2026-12-31T22:24:16Z |
| 7 | `23e473f439d11dbbb279d8e5d663eac2a8f8f18f` | docs: G19C1 SKU identity + final QA/CI sync | papamohammed77-glitch | 2026-12-31T21:48:23Z |
| 8 | `3cf3666a0b26abd0a27069b5d305533f17c1cb1f` | fix(admin): create unknown products by SKU or barcode | papamohammed77-glitch | 2026-12-31T21:42:36Z |
| 9 | `707b60923672c6ad6aeebaf46678bba7ab3acbcd` | docs: restore G19B state history + finalize G19C1 handover | papamohammed77-glitch | 2026-12-31T21:35:10Z |
| 10 | `d104cddcad572845a06d71900b533729180e92f9` | docs(counter): G19C-1 report + milestones | papamohammed77-glitch | 2026-12-31T21:30:57Z |
| 11 | `b208ae30a9207f58ed76bd8a0a2b3195582b6d43` | test: G19C-1 tests + QA_G19C1_ | papamohammed77-glitch | 2026-12-31T21:21:32Z |
| 12 | `d6a33a4feeff11c080aaa619c78f884866e1bca2` | feat(admin): unknown-item resolution — search · edit · link · aggregate | papamohammed77-glitch | 2026-12-31T21:04:45Z |
| 13 | `e48166fbe47c7ac16ac9e9b9fc2293961347bb6f` | feat(counter): unknown-item modal + save | papamohammed77-glitch | 2026-12-31T20:54:16Z |
| 14 | `d74e1e0d3e286caa32ac64508d6b1a52ae961544` | docs(counter): G19C-1 diagnosis + schema check | papamohammed77-glitch | 2026-12-31T20:46:32Z |
| 15 | `76016befd677d1b61867b7673bb30fdd429a7173` | docs(counter): G19B report + DEFERRED_ITEMS close + docs CI sync | papamohammed77-glitch | 2026-12-31T04:04:26Z |
| 16 | `0811169027b422cdc539fe331e6ed66ddc945696` | test(counter): G19B tests + QA_G19B_ | papamohammed77-glitch | 2026-12-31T03:58:05Z |
| 17 | `af243b5871598bfd980d47c0717a5461f0b104fe` | fix(counter): COUNTER-ASSIGNED-OP — assigned operation shown to counter | papamohammed77-glitch | 2026-12-31T03:52:44Z |
| 18 | `bbe16f4c962b2562d3069aca52cf63c1d6deafcf` | docs(counter): G19B COUNTER-ASSIGNED-OP diagnosis | papamohammed77-glitch | 2026-12-31T03:52:14Z |
| 19 | `d796ec85daa0c3a8897b007f544b410a8beeccb5` | docs(admin): G19A report + milestones | papamohammed77-glitch | 2026-12-31T02:58:01Z |
| 20 | `b2ee6026f0d0ab0b49779cff45e0743872ed29e2` | test(admin): G19A tests + QA_G19A_ | papamohammed77-glitch | 2026-12-31T02:56:09Z |
| 21 | `91b07919536d2ca14fcc4cb847e5a0b93bf24aa6` | feat(admin): internal locations editor in Operations Edit (reuses G18) | papamohammed77-glitch | 2026-12-31T02:55:51Z |
| 22 | `67bb0ef08559d5e3582c80ceda041d9985547d3c` | fix(admin): separate geographic branches from internal locations in Clients | papamohammed77-glitch | 2026-12-31T02:41:41Z |
| 23 | `046be9ee173b5000ba97b4dac0ef9330855facb5` | docs(takeover): g18 — takeover report | papamohammed77-glitch | 2026-12-31T02:07:41Z |
| 24 | `e0b1c8b10cbe5857b7dd26b10962139a4428a4a8` | docs: finalize G18 takeover card and deferred registry date | papamohammed77-glitch | 2026-12-30T23:10:18Z |
| 25 | `a8ecf63cf26ada73c3e1e68297cd6aa3ab39816a` | docs: G18 internal locations report, milestones and partial archive debt | papamohammed77-glitch | 2026-12-30T23:09:31Z |
| 26 | `f750d8354f33de4880c2f65d68c04d05a14e410e` | fix(admin): preserve parent-first order when importing nested locations | papamohammed77-glitch | 2026-12-30T23:04:53Z |
| 27 | `7f5107cc31201594b8def50b42f6d66e71f781a9` | test: exercise real XLSX location import and code-based update | papamohammed77-glitch | 2026-12-30T23:01:27Z |
| 28 | `5ec072f5bb5b2e37d13e11a0b64988849d12422f` | test: add G18 internal locations golden rollback QA | papamohammed77-glitch | 2026-12-30T23:00:28Z |
| 29 | `9b6094ca6bb75b1aeb93460cce08b318fe6c7c5f` | fix(counter): avoid IndexedDB startup race and exercise bin count sync | papamohammed77-glitch | 2026-12-30T22:07:37Z |
| 30 | `adb4aca190e62b00e4ab73049e27518a8884c563` | test: assert explicit invoker-safe G18 variance migration contract | papamohammed77-glitch | 2026-12-30T22:01:24Z |

## 3. Commits بعد 23e473f4
عددها عند بداية التدقيق **6**. الملفات المذكورة هي ملفات كل commit، وليس عددًا تقديريًا:

| SHA | الرسالة | الملفات المتغيرة | المرحلة/الأثر |
|---|---|---:|---|
| `1815b22ac18c961d90c61f1862cd5a2aadaebe2e` | docs(counter): G19C-2A diagnosis — frozen fields · location assignment · tabs | 1 — `Reports/TASK_G19C2A_PHASE0_DIAGNOSIS.md` | Phase 0؛ تشخيص موثق فقط. |
| `6cbce92a7cb62dab5b90208c1dc9d360f7a3b2a2` | fix(counter): frozen fields — message clarity + activation flow | 2 — `countflow.html`, `tests/e2e/smoke.spec.ts` | Phase 1؛ رسائل planned/الموقع الفارغ، ورسالة E2E للموقع الفارغ. |
| `2a30deaa456a3fb7eab07f3ddddd0e32b6a3aad8` | test(admin): make Overview month fixture Cairo-date stable | 1 — `tests/e2e/smoke.spec.ts` | استقرار fixture لتاريخ القاهرة؛ ليس إنجازًا وظيفيًا لـG19C-2A. |
| `281dbaae69c568c72e10ec97deeab50a2dfcdcb9` | fix(counter): keep save locked until location scope is ready | 2 — `countflow.html`, `tests/e2e/smoke.spec.ts` | Phase 1؛ حارس scope للحفظ وحقول المسح؛ تعديل الاختبار هنا خاص بتاريخ fixture في Admin. |
| `279e155ac9644ea0e12bd734d6592db8db07bdb0` | test(admin): accept refreshed Overview status in E2E | 1 — `tests/e2e/smoke.spec.ts` | استقرار assertion في Admin Overview؛ ليس إسناد موقع أو تدفق Counter. |
| `1c4d1c6741d15d8b05802687e1a743f7d01be20b` | docs(takeover): g19c1-279e155 — takeover report | 1 — `Reports/TAKEOVER_REPORT_G19C1_279E155.md` | توثيق takeover سابق؛ لا كود أو SQL أو اختبارات. |

**الخلاصة من diffs:** لا commit بعد خط الأساس عدّل `Countflow-supervisor.html` أو `countflow-admin.html` أو migration/SQL أو ملف Golden QA لـG19C-2A. التعديل البرمجي الوحيد كان في `countflow.html`.

## 4. حالة مراحل G19C-2A

| المرحلة | الحالة | الدليل |
|---|---|---|
| Phase 0 — Diagnosis | **DONE** | `Reports/TASK_G19C2A_PHASE0_DIAGNOSIS.md` موجود (140 سطرًا) ومضاف في `1815b22...`; يتضمن frozen fields، mechanism، tabs، unknown flow وتصميم المواقع. |
| Phase 0B — STOP check | **DONE — NOT BLOCKED** | قراءة حية لـ`information_schema.columns` تثبت `location_id uuid NULL`؛ لا حاجة schema change. |
| Phase 1 — Frozen fields | **DONE** | `countflow.html:964-973,1040-1050,1095-1099,1405-1500`؛ إرشاد مرئي لحالة planned/النطاق الفارغ، مع استمرار القفل. E2E جديد عند `smoke.spec.ts:3680-3693`. |
| Phase 2 — Supervisor/Admin location assignment | **PARTIAL** | Supervisor لديه selector/upsert لبعض العضويات النشطة فقط؛ المسار يرفض اختيار موقع لعضوية جديدة/موقوفة. Admin يضيف العداد عبر RPC دون اختيار موقع. لا تعديل لأي من التطبيقين بعد baseline. |
| Phase 3 — Tabs & flow | **PARTIAL** | التبويبات الخمسة ومبدّلها موجودة مسبقًا؛ My Log وCompleted لهما E2E منفصل. لا اختبار جديد شامل يثبت رحلة Today → عملية نشطة → Counting → My Log → Completed كمسار واحد. |
| Phase 4 — Unknown flow | **PARTIAL** | G19C-1 modal/queue/sync/resolve موجودة واختباراتها باقية؛ فُرض شرط scope جاهز. لم يضف Phase 4 اختبارًا للتدفق بعد إسناد موقع جديد أو حالة barcode مع name فارغ. |
| Phase 5 — Tests + QA + CI | **PARTIAL** | اختبار G19C-2A واحد للـempty internal location؛ لا ملف `QA_G19C2A_*` ولا Golden QA منفذة. Counter CI ناجح؛ Quality Gate ما زال IN_PROGRESS. |
| Phase 6 — Formal report/docs | **NOT_STARTED قبل هذا الاسترداد** | `Reports/TASK_G19C2A_COUNTER_FUNCTIONAL_REPORT.md` = 404؛ لا checklist إغلاق G19C-2A. Card وCURRENT_STATE ما زالا يعرضان G19C-1 كحالة حالية. |

## 5. Phase 0B — شرط التوقف
**النتيجة: NO — لم يتحقق BLOCKED-0B.**

الناتج الفعلي لاستعلام `information_schema.columns` على Staging، `public.count_assignments`:

| ordinal | column | type | nullable |
|---:|---|---|---|
| 1 | id | uuid | NO |
| 2 | session_id | uuid | NO |
| 3 | member_id | uuid | NO |
| 4 | **location_id** | **uuid** | **YES** |
| 5 | status | text | NO |
| 6 | assigned_at | timestamp with time zone | NO |
| 7 | project_id | uuid | NO |

قيود قاعدة البيانات المقروءة: FK `location_id → count_locations(id) ON DELETE SET NULL`؛ قيد uniqueness على `session_id, member_id, location_id`؛ وقيد status الحالي. لا يلزم عمود أو جدول جديد.

العينة الحية: assignment `d8bdfcc7-d364-49cd-a486-fbb0ee805e98` حالته `assigned` و`location_id=NULL`؛ session `53f08400-4f28-4b46-b767-ebf04eeeb58d` حالتها `planned`. هذا نقص بيانات/إسناد في العينة، وليس غياب العمود.

## 6. التناقضات
- **Phase 0 report مقابل SQL الحالي:** وصف وجود `location_id` صحيح؛ أعادت القراءة الحية نفس تعريف العمود. كما أعادت العينة الحالية نفس الحالة الجوهرية: planned + assignment location NULL.
- **Phase 0 report مقابل الكود:** التشخيص يقول إن المشرف يستطيع upsert الموقع لعضو Counter نشط فقط؛ المصدر الحالي يؤكد ذلك، ويرفض الموقع عند إنشاء/إعادة تفعيل عضوية غير نشطة. لم تُغلق هذه الفجوة.
- **Card §0 مقابل main:** Card v4.5 ما زالت تعرض G19C-1 وApp/Test HEAD `3cf3666...`؛ بينما main تحرك إلى `1c4d1c...` وظهر كود Counter عند `281dba...` واختبارات عند `279e155...`.
- **CURRENT_STATE §0 مقابل main:** ما زال يعرض نفس G19C-1 وHEAD القديم؛ لا يسجل commits تشخيص G19C-2A أو التغييرات الجزئية.
- **التقارير:** تقرير Phase 0 موجود؛ التقرير الوظيفي المطلوب غير موجود (404). تقرير takeover السابق لا يغطي G19C-2A.
- **الاختبارات وGolden QA:** يوجد E2E واحد خاص برسالة الموقع الفارغ؛ لا يوجد Golden QA SQL لـG19C-2A ولا ادعاء صحيح بتنفيذه.

## 7. الحالة المكسورة/الجزئية
1. إسناد الموقع ليس كاملًا: Supervisor يتيح اختيار الموقع للمستخدم ذي عضوية Counter نشطة فقط؛ المسار الذري لعضوية جديدة/موقوفة لا يقبل locationId. Team roster يعرض النطاق لكنه لا يوفر محرر تغيير موقع مستقل.
2. Admin Operation Edit لا يتيح اختيار الموقع عند إضافة Counter؛ مسار الإضافة يمرر session/user إلى `count_ensure_membership_and_assign_member` فقط، وقراءة roster تستبعد assignments ذات location غير NULL في أحد المسارات.
3. نطاق المواقع في Supervisor يعرض أنواعًا داخلية متعددة، ولا يفرض فقط store/warehouse root كما ورد في تشخيص Phase 0.
4. planned ما زالت مقفلة عمدًا؛ تظهر رسالة توجيهية ويظل زر العملية disabled. هذا ليس إزالة لقيد البدء ولا يجب تغييره ضمن recovery.
5. في `activateAssignedSession` يوجد تحديث مبكر لحالة زر الحفظ يعتمد على session/member قبل اكتمال بقية التدفق؛ لكن `saveCount` وحقول المسح تفحص `counterLocationScopeReady` أيضًا. لم يثبت مسار كتابة يتجاوز القيد؛ يلزم اختبار توقيت/واجهة للتحقق من عدم ظهور تمكين مؤقت مربك.
6. المسار ذو barcode واسم null له fallback مصدر `name || sku || barcode || 'صنف بدون اسم'` في `countflow.html:674`، لكن لا يوجد E2E مخصص له. استعلام Staging وجد 0 صنف نشط بلا اسم؛ لا يثبت ذلك edge case.
7. لا يوجد Golden QA G19C-2A ولا إثبات UI حقيقي لمسار إسناد جديد. لا توجد دلائل فساد بيانات من الاستعلامات المحددة.

## 8. التوصية
**RESUME — استكمال المراحل المتبقية من آخر نقطة مثبتة.**

الأسباب: Phase 0 committed، Phase 0B يثبت وجود الحقل، تغييرات Counter الحالية fail-closed ولا تزيل planned gate، Counter Quality نجح، وفحوصات orphan المحددة كلها صفر. لا يوجد دليل على corruption أو خلل يستدعي rollback. ابدأ بالمرحلة المتبقية Phase 2 وفق الحقل والقيود القائمة، ثم اختبارات الرحلة والـunknown flow وGolden QA وCI. لا تطبق G19C-2A-FIX ولا ترفع planned gate.

## 9. العمل المتبقي
1. **Phase 1:** مراجعة توقيت تفعيل زر الحفظ/الحقول وتأكيد رسائل كل حالات scope على E2E؛ لا تغيّر planned gate.
2. **Phase 2:** تنفيذ/إكمال مسار إسناد internal store/warehouse root إلى Counter النشط والجديد/الموقوف في Supervisor، وتحديد مسار Admin المناسب بصلاحيات محددة، دون توسيع RLS أو تعديل schema؛ أعد فحص overlap/project/session guards.
3. **Phase 3:** E2E واحد متكامل: Today → اختيار عملية نشطة → Counting → تسجيل → My Log → Completed، مع حالات no-assignment وplanned.
4. **Phase 4:** إعادة إثبات G19C-1 unknown offline queue/sync/Owner resolution تحت location assignment؛ إضافة barcode + NULL-name test؛ اختبار regression للـM-22.
5. **Phase 5:** Golden QA rollback لـ`QA_G19C2A_*`، إثبات صفر residuals، تشغيل/regression للـmilestones ذات الصلة، انتظار نجاح Quality Gate وCounter Quality مع حفظ run IDs.
6. **Phase 6:** إنشاء `TASK_G19C2A_COUNTER_FUNCTIONAL_REPORT.md` مع evidence وCLICK_OK موحد؛ دمج CLICK_OK الخاص بـG19C-1 هنا حسب قرار المالك.
7. حماية M-01 → M-22؛ لا تعديل `ACCEPTED_MILESTONES` أو `DEFERRED_ITEMS` ضمن هذا التدقيق.

## 10. قائمة UNKNOWN / UNVERIFIED
- Quality Gate #1974: ما زال IN_PROGRESS عند آخر قراءة؛ نتيجته النهائية وعدد Browser PASS/SKIP غير مثبتين.
- قبول بصري/فعلي من Owner لمسار إسناد موقع Counter في Staging: UNVERIFIED؛ لا CLICK_OK في الملفات.
- إسناد موقع عند إنشاء/إعادة تفعيل عضو جديد عبر Supervisor/Admin: غير مكتمل في المصدر الحالي؛ لم يجر اختبار حي.
- Edge case barcode مع `count_products.name IS NULL`: fallback موجود بالمصدر؛ اختبار E2E حي/مخصص غير موجود، وعينة Staging لا تحتوي صفًا يختبره.
- لم تُشغّل اختبارات محلية في بيئة هذه المراجعة؛ الاعتماد على CI الحالي فقط.
- استعلام orphan اقتصر على 9 علاقات/تطابقات بين assignment/entry وsession/member/location/product؛ لا يمثل تدقيقًا شاملًا لكل جداول النظام.
- بحث QA اعتمد marker `QA_G19C2A` عبر بيانات 42 جدول `count_*` في schema public؛ النتيجة 0 لكل جدول، ولا يثبت وجود Golden QA سبق تشغيله.

---

**Audit snapshot HEAD:** `1c4d1c6741d15d8b05802687e1a743f7d01be20b`
**Baseline:** `23e473f439d11dbbb279d8e5d663eac2a8f8f18f`
**Read-only evidence:** GitHub commits/diffs/source/tests + Staging SELECT only.
**No app/test/SQL/QA/milestone/deferred mutation performed.**

# تشخيص استرداد G16-A-FIX-4 بعد انتهاء جلسة المساعد

**التاريخ:** 2026-12-29  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` — **main فقط**  
**نوع المهمة:** READ-ONLY؛ لا تعديل App/DB/Tests ولا QA ولا Rollback.

## 1. موضع الاسترداد — PHASE 0

- **HEAD الفعلي:** `81d37cc15d070f16169599057aff6a8bc710ed08`
- **الرسالة:** `test(counter): distinguish device token ownership from physical phone reuse`
- **تاريخ HEAD:** 2026-12-29 02:07:06Z.
- **Baseline G16-A-FIX-3:** `96904ecbeaee8c4fe6a9fc2d47b3312ce4dc0e9a`.
- **المقارنة:** main متقدم 32 commit، ومتأخر صفرًا عن Baseline.
- **آخر رأس كود/اختبارات:** `81d37cc15d070f16169599057aff6a8bc710ed08`.
- **آخر تحديث Card وCURRENT_STATE:** `965b9a6162fc59f1c85253f8ef6512e5ad814452`؛ لا يعكس commits الكود اللاحقة.
- **آخر تحديث DEFERRED_ITEMS:** `18369dc6f66fc0b750c4ce63868ffeb085bd9981`.
- **TASK_G16A_FIX4_REPORT.md:** غير موجود؛ GitHub أعاد 404.
- **تغيرات المقارنة:** 14 ملفًا: CURRENT_STATE، Card، DEFERRED_ITEMS، تقرير FIX-3، Supervisor، Counter، خمس Migrations، Golden QA SQL، Unit tests، E2E tests. لم تتغير ملفات Admin أو Control أو Core أو Service Worker أو Edge Functions.

## 2. سجل جميع commits بعد 96904ec

من الأحدث إلى الأقدم. عدد الملفات مأخوذ من تفاصيل commit في GitHub:

| SHA | Commit message | Files |
|---|---|---:|
| `81d37cc15d070f16169599057aff6a8bc710ed08` | test(counter): distinguish device token ownership from physical phone reuse | 1 |
| `cffafceea2941f62cac10709d939036b82741cd2` | test(counter): accept schema-qualified D1 routine source names | 1 |
| `4610e88c9a5e439f5d31cb8ad2bb81ef61780a1c` | test(counter): assert D1 presence telemetry by routine behavior | 1 |
| `59e13e31aa7ba542957b34e56a9d9f4cfabe8fd9` | test(counter): align D1 presence tracking migration assertion | 1 |
| `5a951b35d211389c11c7b91103c61f814ca016a2` | test(counter): correct D2 device ownership contract assertion | 1 |
| `18369dc6f66fc0b750c4ce63868ffeb085bd9981` | test(counter): lock D1 account-only device semantics and update deferred registry | 2 |
| `bc759e5d133fb1d94af429700e7ce1887e0ac316` | test(counter): QA_G16A4 use assigned leaf shelf for revoked-device write | 1 |
| `9aaea1973c529f39146c27484c161df4f0b45ab0` | test(counter): QA_G16A4 proves revoked device status never gates count | 1 |
| `e91c2080179a0f01322940023bde90c2b674a14b` | fix(counter): D1 device status is telemetry, not authorization | 1 |
| `277b3560b0bf48e868bb02811dec090309f4aa3b` | test(supervisor): align archived history conflict assertion | 1 |
| `cd970b194325f6005f7c1a32637a2c06ea15bb92` | fix(supervisor): reuse archived history team for removal snapshots | 2 |
| `86332f46f12d6cef89643849ea544c1c64c0356f` | test(supervisor): assert removal snapshot through scoped RPC under RLS | 1 |
| `7ec9678084217869db8af47c4dcb7e444ad89f25` | test(supervisor): fix UUID aggregation in QA_G16A4 replacement check | 1 |
| `822e5c6890273dd4df5f28da849b985f3805b517` | test(supervisor): add direct Counter replacement to QA_G16A4 | 1 |
| `351e045a343ef10f048a28fffd60c035febfbfdf` | fix(test): align G16-A-FIX-4 migrations with Staging source | 2 |
| `4c4123f475b7d031a0da41d582a62dce11a50201` | test(supervisor): cover direct assignment removal snapshots and history | 2 |
| `6be301444084c9e7f206963cbfc67917b4fe7adb` | chore(db): align G16-A-FIX-4 migrations with Staging ledger versions | 2 |
| `03f90fb5c3e19fc9b6efcdfb7771120ce6e120aa` | test(supervisor): align site fixtures with operational location types | 1 |
| `67236b61b96df985c92274d6719a90ec556ebfbe` | test(supervisor): require explicit site for assignment locations | 1 |
| `869899678d9444a8b6614136a330f2c207d22e14` | test(supervisor): correct D1 device status and scoped roster assertions | 1 |
| `0cda27ddd9dbebc82a8dbf2daad82e9cfe3b49c9` | test(counter): align D1 D3 and Supervisor history contracts | 2 |
| `f4dfce5eb8f5fa444058179aa48b91c0dc3e1335` | test(supervisor): G16-A-FIX-4 E2E — active roster, no device gate, no shelf photos | 1 |
| `cfa85a5b720071de75fa1c441a0a19677648eb24` | test(supervisor): QA_G16A4 privileged retention assertion | 1 |
| `6bd0ded8762cfb470e157ebf829166cce4a23724` | test(supervisor): QA_G16A4 rollback fixture — direct removal + device presence | 1 |
| `7a62d3cb1f16f4d2eadfef9719e328594afeeebb` | test(supervisor): G16-A-FIX-4 tests + QA_G16A4_ | 1 |
| `491861b2aaf304e5223ce6c2a3dff0821ed1d1e4` | feat(counter): wakeLock + storage.persist() | 1 |
| `54dc6475d1c188154e55631a8c87e24d708064ab` | fix(supervisor): D3 shelf photos off (data kept) | 2 |
| `0d181f006a8738f5943b6195d7c6d9ded214e2c1` | feat(counter): D1 device approval gate removed | 3 |
| `c6499521be441b30beda7cb1126d5fc310d269ff` | fix(supervisor): Symptom B — locations = internal only | 1 |
| `f277925d99dd66a5431963e3b3232b1672c8f829` | fix(supervisor): Symptom A — unified active members + history | 2 |
| `965b9a6162fc59f1c85253f8ef6512e5ad814452` | docs(card): G16-A-FIX-4 decisions + DEFERRED_ITEMS.md registry + Law 6 + Principle 11 | 3 |
| `e0574d83da384298998f5bcf8dda735326ea2f51` | docs(supervisor): G16-A-FIX-3 report + checklist [skip ci] | 3 |

## 3. حالة عناصر G16-A-FIX-4 — A إلى J

| البند | الحالة | الدليل والحكم |
|---|---|---|
| **A — Phase 0 Docs** | **DONE** | Card v3.8 موجود؛ `Reports/DEFERRED_ITEMS.md` موجود؛ Principle 11 في §3، Law 6 في §4، ومؤشر §7 موجود. لكن §0 وCURRENT_STATE لم يُحدّثا بعد تغييرات الكود. |
| **B — Symptom A** | **PARTIAL** | Supervisor يستعمل `count_mission_team_active_roster` في `Countflow-supervisor.html:470–485` ويعرض التاريخ من assignment rows وRPC `count_mission_team_removed_assignment_ids` في `559–623`. `renderAssignedRoster` يستخدم `assignmentRows` و`projectMembers` في `625–650` ولا توجد عبارة «سجل محفوظ». مسارات الإزالة التي فُحصت تكتب Snapshot: `count_mission_team_remove_impl`، `count_rotate_session_member`، `count_release_member_from_project_operations`، `count_team_unassign_from_session`؛ وتستعمل `ensure_session_member_removal_snapshot` عند غياب Snapshot سابق. **لكن** مصدري القراءة ما زالا منفصلين (Roster RPC مقابل assignment query)، واختبار الدوران يفشل في عرض «مزال من العملية». لم يثبت الإغلاق المرئي النهائي. |
| **C — Symptom B** | **DONE (SOURCE)** | `assignableLocationsForSession` في `Countflow-supervisor.html:487–505` ينطلق من `site_location_id` ويتبع الأبناء، ويقبل `store/warehouse/shelf/bin/rack` ويستبعد `branch`. عند غياب الموقع يعرض «العملية بلا موقع تشغيلي» ويعطل الإسناد في `527–534`؛ والمسار التنفيذي يرفض العملية بلا موقع في `1345–1355`. Unit contract في `tests/unit/countflow-quality.test.mjs:6785–6797`. لا أدّعي قبولًا حيًا بحساب Supervisor. |
| **D — D1 Device gate** | **DONE (COUNT PATH)** | `register_count_device` يعيد الجهاز الحالي إلى `active` ويرفض إعادة ربط `device_id` بمالك مختلف؛ و`count_touch_presence` يستمر في كتابة `count_presence` وبيانات الجهاز. `can_insert_count_entry` ومسارات Expected/Cart/History لا تستخدم `count_devices` كشرط صلاحية. Counter لا يحتوي رسالة «هذا الجهاز غير معتمد»، وSupervisor لا يحتوي أزرار الاعتماد/التجاوز. Migrations `20261229011807` و`20261229015740` مطبقتان. قيم `pending/revoked` ما زالت مسموحة في CHECK constraint كتاريخ/Telemetry، لكنها لم تعد بوابة لكتابة العد. |
| **E — D3 Shelf photos** | **PARTIAL** | التقاط صور الأرفف ولوحة Supervisor أزيلا من التطبيقين؛ اختبار المصدر في `tests/unit/countflow-quality.test.mjs:2860–2871`. جدول `count_shelf_images` وBucket `shelf-images` الخاص باقِيان. لكن SQL الحي ما زال يحتوي سياسة INSERT على `count_shelf_images` وسياسة Storage `shelf_images_counter_upload`؛ لذلك إزالة الواجهة لا تغلق الرفع على الخادم. Metadata وكائنات Bucket الحالية صفر، ولا يمكن استخدام ذلك لإثبات وجود أو سلامة تاريخ سابق. |
| **F — Counter storage / Wake Lock** | **DONE (SOURCE) / DEVICE UNKNOWN** | `navigator.storage.persist()` موجودة في `countflow.html:451–459` ويطلبها `boot()` في `1173`. `navigator.wakeLock.request('screen')` موجودة في `474–490` مع شروط الجلسة/العضوية/الصلاحية وإجراءات release. اختبار المصدر في `tests/unit/countflow-quality.test.mjs:6799–6810`. منح التخزين أو ثبات Wake Lock على جهاز فعلي **UNKNOWN**. |
| **G — Tests** | **PARTIAL** | Unit/Source: 387/387 PASS في كلا التشغيلين. E2E: يوجد اختبارا FIX-4 للـSupervisor، لكنهما يفشلان. ملف Golden QA SQL موجود (395 سطرًا ويحتوي BEGIN/ROLLBACK)، ولا يوجد دليل تشغيل له في CI أو Execution log. |
| **H — CI** | **FAIL** | Quality Gate run `52430535344`: 75 PASS / 2 FAIL / 5 SKIP. Counter Quality run `52430535370`: 74 PASS / 2 FAIL / 6 SKIP. Deno/type check وJS syntax وPages build وPlaywright discovery نجحت؛ Browser E2E هي الخطوة الفاشلة. |
| **I — QA_G16A4 residue** | **ZERO RESIDUALS (READ-ONLY)** | SELECT حي أعاد صفرًا للحسابات والأعضاء والجلسات والإسنادات وSnapshots والفرق والأجهزة والحضور والأصناف والمواقع والقيود والتدقيق وShelf metadata وStorage objects الموسومة QA_G16A4. هذه قراءة نظافة حالية فقط؛ **ليست إثباتًا أن Golden QA نُفذت**. |
| **J — خارج النطاق / التناقضات** | **CONFLICTS FOUND** | لا تغييرات في Admin/Control/Core/SW ضمن المقارنة؛ Admin ما زال يستعمل `count_waive_device_queue` في `countflow-admin.html:3183`. لكن ادعاء DEFERRED_ITEMS أنه «Admin فقط» ليس صحيحًا كحد خادمي: SQL `can_manage_session_device` يسمح أيضًا للمشرف المعيّن إذا كان دوره يحمل `device.manage`، ودور Supervisor النشط في Staging يحتوي هذه الصلاحية. وسياسات Shelf upload الخادمية باقية. |

## 4. فشلَا E2E — التفسير من السجلات

1. **`smoke.spec.ts:1747` — Supervisor workspace / rotation.** ينتظر `#teamHistoryList` النص «مزال من العملية»، لكنه يستقبل إسنادًا سابقًا فقط. الاختبار يستخدم Mock؛ ومصدر الـMock ينشئ Snapshot بحالة `removed` و`removed_at` عند دوران العضو. رغم ذلك لا تظهر الحالة في الواجهة. السبب الجذري **UNKNOWN**: يلزم تتبع استجابة `count_mission_team_removed_assignment_ids` وتوقيت/مصدر إعادة تحميل التاريخ، وليس افتراض أن الاختبار قديم أو أن SQL معيب.
2. **`smoke.spec.ts:1827` — Supervisor mission team/device queues.** الاختبار ما زال يطلب `data-device-approve` ويستدعي `count_supervisor_set_device_status` و`count_waive_device_queue` من Mock. واجهة Supervisor الحالية أزالت هذه الأزرار عمدًا وفق D1؛ هذا الاختبار يحمل عقدًا قديمًا ومتناقضًا مع Unit contract الذي يمنع أدوات الاعتماد/التجاوز في Supervisor. المطلوب مستقبلًا تحديث الاختبار ليثبت Telemetry/queue visibility دون إعادة بوابة الجهاز.
3. تكرر الفشلان في Retry. أسرار كلمات مرور Owner/Supervisor/Counter في سجل التشغيل فارغة؛ هذه التشغيلات لا تثبت تسجيل دخول حقيقي بهذه الأدوار.

## 5. قاعدة البيانات وMigrations — حالة حية

- Supabase `rawaea-staging` (`hfzznsiprnwkpayskzhu`) حالته `ACTIVE_HEALTHY`.
- Migrations `20261229011403` و`20261229011807` و`20261229014043` و`20261229014810` و`20261229015740` مسجلة كمطبقة.
- فحص `information_schema` و`pg_proc` و`pg_policies` يؤكد الدوال وسياسات Shelf المشار إليها؛ لم ينفذ أي SQL تغييري أثناء الاسترداد.
- CHECK الخاص بـ`count_devices` ما زال يقبل `active/pending/revoked`؛ هذا لا يناقض إزالة شرط الموافقة من count write path.
- RPC `count_waive_device_queue` موجود وممنوح لـauthenticated؛ و`can_manage_session_device` يجيز Owner أو `device.manage` أو Supervisor المعيّن صاحب دور يحمل `device.manage`. دور Supervisor النشط في Staging يحمل هذه الصلاحية. لذلك «Admin-only» صحيح لواجهة الاستدعاء الموجودة، وليس لتفويض SQL الحالي.
- Bucket `shelf-images` ما زال private؛ سياسات INSERT/SELECT/DELETE للـStorage وسياسة INSERT للجدول باقية. صفوف الصور والكائنات الحالية = صفر.

## 6. سلامة HEAD والملفات

- **التحقق البنائي:** CI يؤكد نجاح Deno check وJS syntax وPages allowlist build وPlaywright discovery على HEAD الحالي.
- **الاختبارات:** Unit/Source 387/387؛ لا يمكن وصف المشروع بأنه أخضر لأن كلا Workflow انتهى FAILURE بسبب E2E.
- **المراجع المكسورة المؤكدة:** اختبار E2E الثاني يشير إلى زر/RPC لم يعد جزءًا من عقد Supervisor الحالي. أول فشل History لم يثبت سببه الجذري؛ لا أصفه كمرجع مكسور قبل تحليل الـMock/trace.
- **Card/CURRENT_STATE:** يزعمان أن الكود لم يبدأ وأن Golden QA/CI pending؛ الواقع أن كودًا وخمس Migrations وtests committed/applied وأن CI انتهى FAIL. كلاهما يحتاج تحديثًا. تقرير FIX-4 الرسمي مفقود.
- **DEFERRED_ITEMS:** إزالة بوابة الجهاز متوافقة مع الكود. بند DEVICE-RPC-CLEANUP يحتاج تقييد عبارة «Admin فقط» إلى UI caller، لأن الخادم يسمح بمسار Supervisor صاحب `device.manage`. بند SHELF-FULL-CLEANUP متوافق مع حفظ التاريخ، لكنه لا يصف بوضوح بقاء upload policies.

## 7. خريطة المتبقي مقابل مراحل 1–8

**تنبيه:** لم أعثر على تقرير FIX-4 الرسمي أو خطة مراحل مستقلة موثوقة؛ هذا تقسيم استرداد مُعاد بناؤه من commits وملفات SQL والاختبارات، وليس اقتباسًا لخطة رسمية.

| المرحلة المستعادة | الوضع | المتبقي الدقيق |
|---|---|---|
| 0 — Docs first | DONE | تم. توثيق الاسترداد الحالي كان مفقودًا. |
| 1 — Diagnosis / baseline | PARTIAL | تثبيت هذا التقرير والحالة؛ توثيق التناقض الخادمي في waiver وShelf upload. |
| 2 — Symptom A / removal history | PARTIAL | تفسير E2E #1747 وإثبات عرض Snapshot؛ توحيد/توقيت قراءة roster/history إن ثبتت الحاجة. |
| 3 — Symptom B / location scope | DONE (source) | قبول بصري بحساب Supervisor حقيقي؛ لا دليل حي حالي. |
| 4 — D1 / device authorization | DONE (count path) | إعادة عقد اختبار Supervisor؛ حسم هل queue waiver يبقى للمشرف أو يقصر بالـDB على Owner/Admin. |
| 5 — D3 / shelf capture | PARTIAL | قرار وتنفيذ خادمي منفصل لإيقاف INSERT/upload مع إبقاء SELECT والتاريخ، إن كان «التوقف» يشمل REST/Storage المباشر. |
| 6 — Counter persistence / Wake Lock | PARTIAL | قبول على جهاز/متصفح مستهدف وإثبات حالة persist grant وWake Lock؛ Unit source test ليس اختبار أجهزة. |
| 7 — QA / CI | PARTIAL / FAIL | Golden QA rollback غير مثبت التنفيذ؛ إصلاح E2E #1747، واستبدال عقد #1827 القديم، ثم إعادة تشغيل المسارين. |
| 8 — State / Owner acceptance | NOT COMPLETE | توثيق CI بعد الإصلاح؛ Owner CLICK_OK وPhysical-device acceptance؛ إغلاق التقرير والحالة بعد الدليل. |

## 8. القرار والتوصية

**RECOMMENDATION: FIX_PARTIAL.**

- هناك عمل حقيقي موجود ومطبق: 32 commit بعد Baseline، إصلاحات Supervisor وCounter، خمس Migrations مطبقة، واختبارات Unit ناجحة.
- لا يوجد دليل يبرر Rollback إلى `96904ec`؛ ذلك سيزيل إصلاحات قائمة وتغييرات قاعدة بيانات متكاملة. لم يُنفذ Rollback.
- لا يمكن الاكتفاء بـRESUME عادي لأن E2E يفشل، Symptom A لم يغلق، D3 ما زال يسمح بمسارات الرفع القديمة، وقرار waiver الخادمي غير متسق مع السجل.
- المسار الآمن هو إصلاح/إكمال الفجوات المثبتة فقط مع الحفاظ على Migrations الحالية، ثم Golden QA وCI وقبول المالك. لا تغييرات على G16-B/G17 أو عناصر مؤجلة أخرى دون قرار.

## 9. UNKNOWN / OPEN

1. السبب الجذري لاختبار History #1747 رغم أن Mock يكتب Snapshot removed.
2. هل upload عبر REST/Storage ما زال قابلًا فعليًا بحساب مصادق بعد إزالة عناصر الواجهة؛ السياسات الحية تسمح به لكن لم يُجرّب HTTP.
3. Golden QA SQL: لا يوجد Run ID أو execution log يثبت تشغيل الملف.
4. قبول تسجيل الدخول الحقيقي Owner/Supervisor/Counter؛ أسرار E2E ذات الصلة كانت فارغة.
5. هل `navigator.storage.persist()` مُنحت على الأجهزة المستهدفة؛ وهل Wake Lock يعمل فعليًا طوال العد.
6. منع إعادة استخدام الهاتف المادي بين حسابات Counter: غير مثبت؛ `device_id` مرتبط بـproject/member في Local Storage وليس هوية عتاد.
7. Owner CLICK_OK وPhysical-device acceptance: PENDING.
8. Staging الحالي لا يملك Shelf metadata أو Storage objects؛ لذلك حفظ تاريخ صور قديمة لا يمكن اختباره بهذه العينة.

---
**حدود الاسترداد:** قراءة GitHub وCI وSQL فقط. لم تتغير ملفات التطبيق أو الاختبارات أو قاعدة البيانات، ولم تُنفذ Golden QA أو Rollback أو كتابة QA. التغييرات المسموح بها في هذه المهمة محصورة في هذا التقرير وCard §0 وCURRENT_STATE.

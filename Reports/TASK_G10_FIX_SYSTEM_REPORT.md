# تقرير تنفيذ G10-FIX — إصلاحات التعريفات والإسناد والاستيراد والتدقيق

**التاريخ:** 25 ديسمبر 2026  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` · `main`  
**Supabase Staging:** `rawaea-staging` · `hfzznsiprnwkpayskzhu`  
**المرجع:** `Reports/admin_sections15/G10_SYSTEM_DIAGNOSIS.md`  
**النتيجة العامة:** تم تنفيذ تغييرات C1–C6 ونجحت اختبارات قاعدة البيانات المرتجعة. اختبارات المصدر نجحت؛ بوابتا المتصفح بقيتا FAIL بسبب إخفاقين خارج نطاق G10 موضحين أدناه.

## 1. Phase 0 — التحقق قبل التغيير

| البند | نتيجة التحقق |
|---|---|
| C1 RPC | `count_release_member_from_project_operations(p_project_id uuid,p_member_id uuid)` موجودة، SECURITY DEFINER، وتتحقق من هوية وصلاحية المنفذ. |
| C1 Edge v18 | لا يحتوي `release_from_operations` ولا يستدعي RPC التحرير. لم يتم تعديل Edge v18. |
| C2 Assignment RLS | `can_write_counter_assignment` كان يفحص صلاحية المشرف والعضو المستهدف، لكنه لا يمنع العضو المشغول عالمياً عبر كل مسارات الإدخال المباشر. |
| C2 Index | لا يوجد UNIQUE عالمي على `member_id`. الموجود هو PK وUNIQUE على `(session_id,member_id,location_id) NULLS NOT DISTINCT`. |
| C2 Status | قيد `count_assignments.status` يسمح فقط بـ`assigned/active/paused/done`. لذلك `review` و`removed` ليسا حالتين للإسناد. |
| C3 Import | الدالة الأصلية كانت تقبل `p_source_checksum` دون dedup، ولا يوجد قيد فريد على بصمة الملف. |
| C4 Entries | لم يكن هناك Trigger لتدقيق UPDATE/DELETE على `count_entries`. سياسة Owner ALL موجودة. |
| C5 Removed | `removed` لا يدخل في `count_user_accounts` أو `count_members`؛ هو حدث إزالة على سجلات العلاقة/لقطات الفريق. |
| C6 Migrations | Staging كان لديه 11 ترحيلاً من CountFlow في 25 ديسمبر، وخمسة مصادر فقط مطابقة في main؛ ستة مصادر كانت مفقودة. |

## 2. C1 — تحرير العمليات مباشرة من Admin

**التنفيذ**
- استبدال استدعاء Edge `counting-provision-member` بالإجراء `release_from_operations` باستدعاء مباشر:
  `db.rpc('count_release_member_from_project_operations',{p_project_id,p_member_id})`.
- إضافة تحقق من أن رد RPC يطابق المشروع والعضو المستهدفين.
- فحص ملفات Admin وSupervisor وCounter وControl للتأكد من عدم بقاء استدعاء إجراء Edge القديم.
- Edge v18 تُرك كما هو.

**ACL / Security**
- التوقيع: `p_project_id uuid, p_member_id uuid`، `SECURITY DEFINER`، و`search_path=''`.
- ACL الحالي يمنح EXECUTE لـ`authenticated` و`service_role` و`anon` ومالك الدالة `postgres`. الدالة تتحقق داخلياً من `auth.uid()` ومن صلاحية المالك/إدارة المشروع قبل التغيير؛ لذلك لم يمنح الاستدعاء المجهول حق تحرير فعلياً. لم أغير هذا المنح في G10-FIX، ويظل منح EXECUTE لـ`anon` ملاحظة Least-Privilege مستقلة للمراجعة.

**السلوك المؤكد**
- صف `count_assignments` التاريخي يتحول إلى `paused`.
- لقطة العلاقة تصبح `removed` مع `removed_at`.
- تبقى عضوية المشروع `active` وحالة الحساب كما هي.
- RPC يعيد `availability_after_release='available'` عندما لا يبقى عمل مفتوح آخر، ويكتب `member.released_from_operations` في `count_audit_log`.
- `actor_id` يُحجب (NULL) عند تنفيذ مالك المنصة؛ هذا سلوك إخفاء هوية قائم في عقد RPC ولم ألغِه.

**اختبار C1:** PASS داخل معاملة ROLLBACK. اختبار المتصفح `Owner Users Manage releases open operations and preserves active account, membership and count history` نجح.

## 3. C2 — منع انشغال العضو في عمليتين مفتوحتين

**لماذا لم أستخدم الفهرس المقترح حرفياً؟**
- فهرس UNIQUE على `member_id` وحده يمنع إسناد أكثر من موقع منفصل للعضو نفسه داخل العملية الواحدة، وهو سلوك مسموح به في نموذج المواقع.
- شرط `paused` ضمن الفهرس سيعتبر الإسناد المحرر «مشغولاً»، وهذا يخالف قاعدة الإتاحة المعتمدة.
- `review` ليس قيمة صالحة في قيد حالة `count_assignments`.

**التنفيذ البديل الذي يفرض نفس القاعدة دون كسر النموذج**
1. تحديث `counting_private.can_write_counter_assignment` ليمنع Counter مشغولاً في أي عملية مفتوحة أخرى، سواء عبر إسناد Counter أو رابط Supervisor أو مهمة Recount.
2. تحديث `counting_private.guard_count_assignment_no_overlap()` ليقفل صف Auth للمستخدم `FOR UPDATE` قبل فحص الإشغال العالمي، ثم يرفض الإدخال/التعديل برسالة `SESSION_MEMBER_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION`.
3. الإبقاء على فحص تداخل المواقع داخل العملية الواحدة.
4. تحديث `counting_private.guard_session_supervisor_member()` لحماية تحديث `count_sessions.supervisor_member_id` المباشر المسموح به عبر RLS، لا RPC فقط. يرفض ازدواج إشغال المشرف برسالة `SESSION_SUPERVISOR_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION`.
5. إضافة قفل الهوية نفسه في `count_assign_recount_task` و`count_generate_recount_tasks` لتنسيق مسارات Recount مع Counter وSupervisor.

**الاختبارات**
- C2 Counter: مشرف العملية الثانية حاول إدخال Counter يعمل في عملية مفتوحة بمشروع آخر. دالة RLS أعادت DENY، وTrigger رفض الإدخال. PASS.
- C2 Supervisor: تحديث مباشر لـ`supervisor_member_id` في عملية ثانية لنفس الهوية رُفض من Trigger. PASS.
- لم تُضف قيمة حالة جديدة، ولم يتغير أي عمود أو جدول.

## 4. C3 — Import checksum dedup

**التنفيذ**
- إضافة UNIQUE partial index على `(project_id,btrim(source_checksum))` عندما تكون البصمة غير فارغة والحالة ليست `failed/cancelled`.
- قفل advisory transaction على المشروع + البصمة لمنع سباق رفع الملف نفسه.
- عند العثور على دفعة `committed`: تعيد الدالة نفس `batch_id`.
- عند وجود دفعة غير نهائية: ترفض العملية بـ`DUPLICATE_IMPORT_BATCH` حتى لا تبدأ دفعة متزامنة فوق دفعة قائمة.
- حالات `failed/cancelled` لا تحجز البصمة، ويمكن إعادة المحاولة منها.
- تمت معالجة الرد في مساري استيراد الأصناف واستيراد العملية: رسالة واضحة عند الدفعة الجارية، وإيقاف آمن عند الدفعة المعتمدة دون إدخال أو staging جديد.

**اختبار C3:** PASS. أُنشئت دفعة مؤقتة، ورُفض تكرارها أثناء `uploading`، ثم أعادت إعادة الطلب بعد تحويلها إلى `committed` نفس المعرّف. ظهر سجل واحد فقط داخل المعاملة.

## 5. C4 — تدقيق تصحيح وحذف count_entries

**التنفيذ**
- إضافة الدالة `counting_private.audit_count_entry_mutation()` وTrigger `count_entries_audit_update_delete` بعد UPDATE أو DELETE.
- يسجل الحدث `entry.updated` أو `entry.deleted` مع `before`, `after`, نوع العملية ومصدر التدقيق داخل `count_audit_log`.
- التحديثات التي لا تغيّر أي قيمة يتم تخطيها.
- Trigger يلتقط أيضاً UPDATE اللاحق الذي تنفذه آلية ربط الباركود/الموقع المجهول.
- **Owner ALL بقيت كما وافق المالك**. تم منع تنفيذ دالة التدقيق مباشرة من أدوار التطبيق.
- لم تُضف واجهة تعديل في صفحة المعاينة؛ هذه ميزة G11 منفصلة.

**اختبار C4:** PASS. أُدخل سجل عد مؤقت، ثم عُدّل وحُذف؛ تحقق وجود قبل/بعد لكل حدث داخل المعاملة.

## 6. C5 — تعريف removed

تم تحديث Card §3:
- `removed` حدث إزالة من علاقة/لقطة فريق، وليس حالة مستخدم.
- لا تُغيّر الإزالة `count_user_accounts.status` أو `count_members.status`.
- إسناد العملية التاريخي يبقى `paused`.
- العضو يصبح «متاحاً» فقط عندما لا يوجد له إسناد Counter أو Supervisor link أو Recount نشط في أي عملية مفتوحة.

لا تغيير DB منفصل مطلوب لهذا المحور.

## 7. C6 — مزامنة migrations

- استعدت ستة ملفات SQL مفقودة حرفياً من `supabase_migrations.schema_migrations.statements[1]` بعد مطابقة `version/name` مع السجل الحي.
- لم أُعد تشغيل/تطبيق أي ترحيل تاريخي من هذه الملفات.
- أضفت أربعة ملفات ترحيل G10-FIX التي طُبقت على Staging.
- تم التحقق من وجود **15 ملفاً مطابقاً لترحيلات CountFlow المسجلة في Staging بتاريخ 25 ديسمبر** داخل `database/migrations/` على main.
- هذا توحيد لسجل يوم 25 ديسمبر فقط؛ لا أدّعي اكتمال كل التاريخ الأقدم كقاعدة تثبيت نظيفة. تفاصيل الاستعادة في `database/migrations/README.md`.

### ملفات G10-FIX الجديدة
- `20261225192938_countflow_global_single_open_operation_assignment_guard_g10_fix.sql`
- `20261225193213_countflow_import_batch_project_checksum_idempotency_g10_fix.sql`
- `20261225193310_countflow_count_entry_update_delete_audit_trigger_g10_fix.sql`
- `20261225194309_countflow_global_supervisor_and_recount_assignment_guard_g10_fix_v2.sql`

## 8. Golden QA ونتائج الاختبار

جميع أقسام `tests/g10-fix-staging-rollback.sql` نُفذت على Staging داخل معاملات صريحة وانتهت بـ`ROLLBACK`:
| الاختبار | النتيجة | إثبات ما بعد ROLLBACK |
|---|---|---|
| C1 direct release RPC | PASS | 0 QA assignments / members / accounts |
| C2 direct Counter assignment | PASS | 0 QA assignments / sessions / members / accounts |
| C2-v2 direct Supervisor update | PASS | 0 QA sessions / members / accounts |
| C3 checksum dedup | PASS | 0 QA import batches |
| C4 entry UPDATE + DELETE audit | PASS | 0 QA entries / audit rows / devices |

**قراءة DB النهائية بعد الاختبارات**
- QA accounts=0، QA memberships=0، QA sessions=0، QA entries=0، QA import batches=0، QA devices=0، QA entry-audit rows=0.
- Staging snapshot: `count_user_accounts=0`, `count_members=2` (مالك المنصة فقط)، `count_sessions=1` (planned)، `count_assignments=0`, `count_entries=0`, `count_products=0`, `count_import_batches=0`, `count_teams=0`, `count_team_members=0`, `count_audit_log=26`, `count_user_audit_log=8`.

**GitHub CI على Commit `d1b2c83b309cb74eccb14174d92a7c71f6d82876`**
- Source / unit / script validation: **348 PASS, 0 FAIL**.
- CountFlow public production browser E2E: **63 PASS, 2 FAIL, 6 SKIP**.
- Counter Quality browser E2E: **62 PASS, 2 FAIL, 6 SKIP**.
- المسار الخاص بتحرير المستخدم من العمليات عبر RPC المباشر نجح في المتصفح.
- إخفاقا المتصفح اللذان يمنعان إعلان CI PASS:
  1. `Owner creates users with no clients and no projects...`: اختبار إدارة المستخدم ينتظر العنصر `.cf-user-manage-apps` والنص «لا يملك وصولاً تشغيلياً»، ولم يجده. هذا ليس مسار C1 ولا تعديل G10.
  2. `assigned supervisor uses merged Operations page...`: بعد البحث عن «سارة البديلة»، لا يظهر عنصر التبديل المتوقع `data-unified-switch`. هذه فجوة بحث/قائمة مرشحين قائمة خارج نطاق G10-FIX؛ لم أغيّر البحث بناءً على قرار المالك بعدم تعديل واجهته في هذه المهمة.
- **الحكم الدقيق:** C1–C6 وGolden QA = PASS؛ CI العام = FAIL بسبب هذين الاختبارين. لا أخفي الإخفاق ولا أصف المجموعة بأنها خضراء.

## 9. سجل commits

- `41ee52f8234eb859f155b96b06042901dd6ce226` — Admin release RPC direct.
- `6137d1fe2dd79c7e6ba480a4791753e0c930fbea` — restore six migration sources.
- `febcda3f37f91cc5e87b2ce540fd27094be502e4` — global Counter assignment guard.
- `8a10a295775fa24a578bb33549f2a391c36e8bb3` — import checksum dedup.
- `042729aeb702fbf63721170968ebaeecf76f23d2` — count entry audit trigger.
- `2a727e980ab9a3f87a9c2d5826d73941e7583398` — removed event documentation.
- `7c3495141d9858e20ba58afa22e0618e9ec928ea`, `c91bba86ee9abb10d7e772b67e9a8971377a3024`, `3b9cd590b289813c16f7a042f593bacb1ec87690`, `30bfbea97472326f77605d667036bb9ab9753df1`, `0c267f95b286c0393c89c854383d992ba084a5a6`, `d1b2c83b309cb74eccb14174d92a7c71f6d82876` — QA, source contracts, E2E contract updates and corrective test commits.
- `c2040e54184a71946d6d9381e528e129793e482f` — direct Supervisor + Recount global guards.

## 10. Rollback notes

- **Admin C1:** يمكن عكس استدعاء Admin إلى النسخة السابقة بــrevert commit، لكن هذا يعيد مسار Edge المعطّل؛ لا أوصي به.
- **C2:** لا تحذف حراس التعيين/المشرف أو أقفال Auth كإجراء سريع؛ ذلك يعيد فجوة تعدد العمليات. أي rollback يحتاج migration تعويضية بعد قرار مالك صريح.
- **C3:** إزالة فهرس checksum أو استعادة الدالة القديمة تسمح بتكرار الدفعات؛ لا تنفذ دون قرار مالك وخطة تسوية للدفعات.
- **C4:** إزالة Trigger التدقيق تفقد سجل التعديلات والحذف؛ لا تنفذ دون بديل تدقيق.
- **C6:** يمكن عكس ملفات Git فقط، لكن إزالة مصادر migrations المستعادة تعيد اختلاف main عن سجل Staging.
- كل اختبارات QA نُفذت بـROLLBACK؛ لا توجد بيانات QA دائمة تحتاج cleanup.

## 11. توصيات المرحلة التالية وتسليم الاستمرارية

1. مراجعة إخفاقي المتصفح وإغلاقهما في مهمة مستقلة: عقد نافذة إدارة التطبيقات، ثم قائمة المرشحين/Smart Search لمشرف المشروع. لم تتغير الواجهات في G10-FIX.
2. إبقاء C1–C6 كما هي وعدم إعادة Edge v18 إلى مسار تحرير العمليات.
3. G11 مستقلة لإضافة زر تصحيح سجل العد في المعاينة مع سجل التدقيق الحالي.
4. إجراء Owner CLICK_OK بعد مراجعة التقرير والإقرار بأن CI العام ما زال يحمل إخفاقي المتصفح المذكورين.

# CountFlow — Gap Closure Status, Security Findings & Execution Plan
**التاريخ:** 15 ديسمبر 2026 — Africa/Cairo  
**الحالة العامة:** NOT COMPLETE — NOT RELEASE APPROVED  
**المستودع:** papamohammed77-glitch/rawaea-app-countflow  
**الفرع:** main فقط  
**قاعدة CountFlow:** rawaea-staging — hfzznsiprnwkpayskzhu  
**آخر خط أساس تطبيقي واختباري موثق:** d10fea3030efe9e5658ba909904c47c9fa248f6c  
**آخر مزامنة توثيقية معروفة:** 5d00f3548f610d65c174eb8199a90fb60fc05140 (توثيق فقط؛ لا يغير تطبيق خط الأساس).  
**آخر CI على أحدث HEAD توثيقي:** Counter Quality 49570389656 SUCCESS؛ Quality Gate 49570389819 SUCCESS.

---

## 1. القرار التنفيذي

الخطة لم تكتمل. توجد مراحل تنفيذية مغلقة بنتائج موثقة، لكن لا يمكن إعلان جاهزية CountFlow أو اكتمال سلطة المالك وعزل الموظفين قبل إغلاق بوابات القبول اليدوية، ومعالجة/حسم التعرض الأمني المكتشف في 65 جدولاً عاماً خارج عائلة CountFlow.

يجب التمييز بين:
- ما اجتاز CI أو اختبار قاعدة بيانات فعلياً.
- ما اجتاز اختباراً محاكياً باستخدام Playwright fixtures.
- ما يحتاج دخولاً حقيقياً بحساب موظف أو المالك في المتصفح.
- ما يحتاج جهاز عداد فعلياً.
- ما هو فحص صلاحيات قاعدة بيانات وقد يحتاج تحققاً موازياً من مسار PostgREST الخارجي.

لا تعني خضرة CI أن كل هذه الأنواع من القبول قد أُنجزت.

## 2. استعادة الحالة المستقرة وخط التقدم

### 2.1 الحالة الحالية

- Git branch inventory: main فقط.
- لا يوجد إنشاء فرع أو مستودع بديل.
- خط الأساس التطبيقي/الاختباري المثبت هو d10fea3.
- أحدث commit حالي 5d00f35 توثيقي، ويأتي بعد خط الأساس التطبيقي.
- لا توجد حاجة إلى rollback أو إعادة بناء عشوائية؛ نواصل فوق خط الأساس المثبت.
- تم الاحتفاظ بترتيب التبويبات المعتمد في Constitution v4.1: ستة جذور مستقلة: Overview، Clients، Operations، Items، Roles & Permissions، Users. أي وصف سابق بخمسة جذور يدمج Roles وUsers أصبح متجاوزاً بتوجيه المالك الأحدث.

### 2.2 نتائج CI المثبتة على آخر HEAD توثيقي

| الفحص | النتيجة |
|---|---:|
| Playwright discovery | 57 اختباراً |
| Unit / source-contract | 282 ناجحاً، صفر فشل |
| Counter Browser E2E | 51 ناجحاً، 6 متجاوزة |
| Production Browser E2E | 52 ناجحاً، 5 متجاوزة |
| Deno Edge Function type-check | PASS |
| App scripts / streamed XLSX validation | PASS |
| Allowlisted Cloudflare Pages build | PASS |
| Production commit parity | PASS |

روابط التشغيل:
- Counter Quality: https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/49570389656
- Quality Gate: https://github.com/papamohammed77-glitch/rawaea-app-countflow/actions/runs/49570389819

**قيد مهم:** حالات المتصفح التي تتطلب أسرار Owner محمية تم تخطيها. الاختبارات المحاكية لا تثبت تسجيل دخول موظف حقيقي على الموقع المنشور.

### 2.3 تعارضات التوثيق التاريخي

ملفات CURRENT_STATE وHANDOVER تحتوي سجلات تاريخية صحيحة وقت كتابتها، لكن بعض الجداول أو الفقرات اللاحقة ما زالت تشير إلى نتائج أقدم (281 أو 281/282 أو حالات سابقة لفحص قاعدة البيانات). هذا التقرير يثبت التسلسل الصحيح:
- أحدث ملخص CI: 282 وحدة/عقد مصدر، 51 Counter browser، 52 Production browser.
- Phase 4 live unknown-entry DB test: PASS مع ROLLBACK وzero post-state.
- أي حالة أقدم مكتوب فيها أن اختبار قاعدة البيانات BLOCKED أو UNVERIFIED superseded by هذا الإثبات الأحدث.
- لا تُحذف الأدلة التاريخية؛ تُوسم بأنها تاريخية حتى لا تعود كأنها الحالة الحالية.

---

## 3. ملخص الفجوات السبع

| # | الفجوة | الحالة | سبب عدم الإغلاق |
|---:|---|---|---|
| 1 | حدود سلطة المالك على المنصة والبيانات والتخزين مع حفظ سلامة البيانات | PARTIAL | صلاحيات Owner الأساسية مثبتة، لكن قيود Snapshot/Lifecycle تمنع بعض الكتابات حتى للمالك، وسجل Owner audit الحالي يُسقط بعض الأحداث |
| 2 | حماية وظائف وتبويبات المالك من الوصول المباشر/API/RPC/Storage | PARTIAL | عزل قاعدة البيانات جيد ومختبر لبعض المسارات، لكن قبول متصفح الموظف الحقيقي والاختبار الشامل للروابط المباشرة والمسارات غير المباشرة لم يُنفذ |
| 3 | منع تصعيد الصلاحيات والفصل بين Platform/Client/Project | PARTIAL — STRONG BACKEND EVIDENCE | هوية Owner مفردة وليست Role، وقيود RPC وقاعدة البيانات تمنع حالات تصعيد مختبرة؛ قبول المتصفح الحقيقي ومراجعة كل مسارات التفويض ما زالا مفتوحين |
| 4 | تعارض Direct Unknown Entries مع Legacy Pending Intake | OPEN | Counter الحالي يكتب في count_entries، بينما Supervisor/Control ما زالا يستهلكان count_pending_intakes ومسار الحل القديم |
| 5 | اختبار Counter واقعي | PARTIAL | CI وPlaywright reload/offline mocks واختبار قاعدة البيانات rollback-only نجحت؛ اختبار جهاز فعلي/وضع طيران/إغلاق وإعادة فتح لم يحدث |
| 6 | معيار قبول تبسيط UX | PARTIAL | خُفّضت النصوص ونجح CI، لكن لا توجد بعد قياسات مهام مستخدم فعلية لكل شاشة أو قياس خطوات/وقت/أخطاء |
| 7 | استعادة خط التقدم وعدم التراجع العشوائي | CLOSED FOR BASELINE RECOVERY | خط الأساس d10fea3 مستعاد وموثق، main فقط، وCI أخضر؛ يبقى تنظيف تباينات المستندات التاريخية ضمن هذه المراجعة |

---

## 4. تفاصيل الفجوات والأدلة

### GAP 1 — حدود سلطة المالك وسلامة البيانات

**المثبت:**
- Owner هو هوية منصة مفردة محفوظة في count_platform_settings.owner_user_id، وليس Role قابلاً للإسناد.
- فحص الهوية وOwner positive controls نجحا تحت authenticated DB role.
- اختبارات Owner الموثقة أكدت اجتياز صلاحيات كتالوج المنصة وصلاحيات المشروع/العميل المعروضة في الدليل.
- CountFlow inventory السابق أثبت 43/43 جدول CountFlow أساسي عليها RLS، و0/43 لها data grants مباشرة إلى anon، و58 public CountFlow SECURITY DEFINER functions، منها صفر قابلة للتنفيذ من anon، و4/4 Storage buckets خاصة.
- اختبار إنشاء عملية من Owner داخل معاملة نجح ثم أُجري ROLLBACK وأُثبت غياب بيانات الاختبار.

**المتبقي:**
- count_expected_balances_snapshot_guard يمنع تغيير Snapshot بعد بدء العد أو التسوية/الإغلاق حتى للمالك.
- count_sessions_lifecycle_guard يفرض انتقالات الجلسة وشروط إغلاقها حتى للمالك.
- Owner-originated count_audit_log rows تُسقط بواسطة trigger، ولذلك سبب تأكيد المالك لبعض التغييرات لا يُحفظ في سجل التدقيق المعتاد.

هذه ليست مبرراً لحذف الضوابط. المطلوب تعريف تفويض Owner آمن: تصحيح إداري بسبب إلزامي، سجل Append-only خاص بالمالك أو مسار تدقيق موثوق، وتحديد أثر كل تصحيح على التسوية والرصيد المتوقع والجلسة. لا تُنفذ أي استثناءات قبل تصميم هذه الضمانات.

**معيار الإغلاق:** مصفوفة CRUD وStorage كاملة لكل كيان؛ Owner يسمح له بكل العمليات الإدارية المقصودة، مع استمرار رفض كسر الأعمدة المولدة وقيود FK والـledger والـsession lifecycle إلا من خلال مسار تصحيح إداري مصمم ومدقق.

### GAP 2 — حماية أدوات المالك من الوصول المباشر

**المثبت:**
- روابط/شاشات Clients وLicense/Security وAudit وOwner Cockpit موسومة Owner-only في Admin shell.
- إظهارها يعتمد على server-resolved Owner identity.
- اختبارات DB حية تحت JWT claims لأدوار Auditor وCounter وSupervisor رفضت عدة Owner RPCs وأظهرت صفر صفوف في إعدادات المنصة والعملاء.
- تم اختبار بعض الاستدعاءات الحساسة مثل user directory وتغيير صورة الكتالوج وتغيير صلاحيات system roles؛ رُفضت لغير المالك.
- Edge Functions التي تمت مراجعتها تتحقق من Bearer identity قبل خدمة service-role.

**المتبقي:**
- لا يوجد قبول متصفح منشور بحساب موظف فعلي.
- اختبار mock للواجهة لا يثبت وحده أن الموظف لا يستطيع فتح URL مباشر أو استدعاء RPC/Edge Function أو Storage endpoint.
- يلزم جدول اختبار لكل وجهة Owner-only، ولكل RPC/Edge/Storage policy ذات صلة، باستخدام حسابات أدوار حقيقية.

**معيار الإغلاق:** دخول فعلي بحسابات Client Manager/Auditor/Supervisor/Counter؛ اختبار visibility وdirect URL وDOM-trigger وdirect RPC وEdge Function وStorage، وتسجيل نتيجة السماح/الرفض لكل طلب. أي حجب UI لا يُحسب حماية خلفية.

### GAP 3 — منع تصعيد الصلاحيات ونطاقات الأدوار

**المثبت:**
- Owner ليس role؛ قيود قاعدة البيانات تمنع مفاتيح/أسماء أدوار محجوزة مثل owner/platform_owner.
- عمليات تغيير الدور الافتراضي وحالة الحساب وصلاحيات System Role تتطلب Owner وتمنع استهداف حساب Owner.
- تعديل الأدوار المخصصة يفرض نطاق العميل/المشروع ويمنع إسناد صلاحيات تصعيد محددة إلى غير المالك.
- الاختبارات الحية منحت auditor/counter/supervisor JWT claims، وتأكدت أن Owner check false، ورُفضت عمليات Owner الحساسة، ورُفض إنشاء عملية عميل دون صلاحية.
- فحوص views أثبتت عدم ظهور سجلات خارج المشاريع النشطة للأدوار المختبرة.

**المتبقي:**
- قبول متصفح فعلي لكل من مدير عميل ومدير مشروع ومشرف ومراقب وعداد.
- اختبار مسارات تغيير Role والعضوية والمستخدم عبر جميع النطاقات (platform/client/project) ومراجعة كل RPC غير المغطى.
- توثيق مصفوفة صلاحيات قابلة للمراجعة تمنع الخلط بين system manager وplatform Owner.

**معيار الإغلاق:** لا يمكن لأي موظف إنشاء Owner أو تعديل هوية المالك أو منح نفسه صلاحيات خارج النطاق؛ كل دور له scope صريح، وbackend يفرضه لا الواجهة فقط.

### GAP 4 — توحيد مسار الباركود المجهول

**المثبت:**
- مسار Counter الحديث يحفظ سياق الفرع والرف والصنف المجهول مباشرة في count_entries، مع product_id = NULL وحقول الباركود الخام المناسبة.
- اختبارات Playwright أثبتت الحفظ دون اتصال، الاحتفاظ بالطابور عبر reload mock، إعادة المزامنة، وعدم تكرار حدث بالمعرّف نفسه.
- اختبار DB حي داخل transaction أدخل ثلاثة أحداث (فرع/رف/صنف)، أثبت base_quantity=7 للكمية المجهولة المحددة، ورفض تكرار client_event_id؛ ثم ROLLBACK مستقل وأثبت صفر جلسات/أجهزة/entries/presence QA.
- تم توثيق إصلاحات idempotency وresolver-aware duplicate payload وIndexedDB abort recovery.

**المتبقي:**
- Supervisor وControl ما زالا يقرآن ويعالجان count_pending_intakes وcount_pending_intake_resolutions.
- لا يجوز إزالة هذه الجداول أو RPCs لأن هناك قيود lifecycle ومراجع FK ومسار حل قديم يعتمد عليها.
- لم يتم بعد إعداد inventory عالمي لصفوف legacy، حالات resolution، FKs، triggers، RPC consumers وواجهات المستخدم القديمة.

**خطة الإغلاق:** قراءة شاملة لكل صفوف legacy وعلاقاتها؛ تعريف mapping من الأنواع القديمة إلى count_entries/entities المحلولة؛ بناء خطة ترحيل قابلة للتكرار مع reconcile counts؛ اختبار النسخة المزدوجة في staging؛ ثم ترحيل موثق مع احتفاظ بالتاريخ؛ حذف legacy فقط بعد إثبات صفر صفوف وصفر مستهلكين. لا تبدأ هذه الخطوة قبل فهم بيانات legacy.

### GAP 5 — اختبار العداد الواقعي

**المثبت:**
- 51 Counter browser tests ناجحة في أحدث CI، و6 حالات متخطاة.
- اختبار unknown barcode offline/reload mock نجح بعد عزل Service Worker من Playwright test harness.
- اختبار قاعدة البيانات rollback-only أثبت شكل البيانات والكمية الأساسية ومنع duplicate event key.
- تم إصلاح غلق IndexedDB connection عند success/error/abort، والاحتفاظ بالحدث محلياً إذا نجح Server commit وفشل dequeue المحلي لإعادة replay آمن.

**المتبقي:**
- جهاز حقيقي مع حساب عداد حقيقي وجلسة فعلية.
- Airplane mode أو فصل شبكة حقيقي، ثم scan branch → shelf → unknown item، وحفظ، إغلاق التطبيق بالكامل، إعادة فتحه، ثم إعادة الاتصال.
- التأكد من بقاء ثلاثة أحداث بالطابور بعد إعادة التشغيل، مزامنة كل حدث مرة واحدة، Queue = 0، ولا يوجد تكرار أو فقد أو نقل لسياق الجلسة.
- اختبار التكرار السريع، ضغط حفظ مزدوج، انتهاء الجلسة أثناء وجود queue، إلغاء الجهاز، فشل التخزين المحلي ومساحة الجهاز.

**معيار الإغلاق:** إثبات جهاز/متصفح فعلي مع logs آمنة ولقطات حالة قبل/بعد، أعداد events وunique client_event_id وqueue count وserver rows. لا تُعد المحاكاة بديلاً للجهاز.

### GAP 6 — معيار قبول تبسيط تجربة الاستخدام

**المثبت:**
- Admin login copy أصبح role-neutral.
- أزيلت تعليمات مكررة من دليل العملاء والكتالوج واستيراد البيانات مع الحفاظ على mapping rules وتحذير عدم إنشاء حركة مخزون/قيد مالي.
- أصلح عنصر live status بلوحة المالك لقارئات الشاشة.
- أزيل تكرار تعريف دوال product editor وأضيف اختبار يمنع تكراره.
- تم اختصار بعض الرسائل التفسيرية في Supervisor/Control، مع الحفاظ على تنبيه أن السجلات المجهولة لا تدخل الرصيد قبل ربطها.
- CI يشمل source-contract regression لاختبارات النصوص والحواجز.

**المتبقي:**
- مراجعة كل شاشة وظيفية بمهمة حقيقية (ليس مراجعة copy فقط).
- قياس عدد الخطوات والوقت ومعدل الإخفاق أو التراجع أو التصحيح.
- تجربة RTL والموبايل والشاشة الصغيرة والماسح والكاميرا وانقطاع الاتصال.
- اختبار الموظفين بمستويات الخبرة المختلفة والتأكد من فهم الحالة دون نصوص إرشادية مطولة.

**معيار الإغلاق المقترح:**
- لكل مهمة تشغيلية رئيسية: baseline steps/time/error rate ثم إعادة القياس بعد التبسيط.
- لا زيادة في الأخطاء أو فقد البيانات؛ تقليل الخطوات/الوقت دون إخفاء حالة المزامنة أو التحذير أو التحقق أو الوصول.
- توقيع قبول للمهام الجوهرية في Admin أولاً، ثم Counter، ثم Supervisor/Control.
- الحفاظ على بنية Admin بستة جذور منفصلة وفق Constitution v4.1؛ لا دمج Users وRoles.

### GAP 7 — استعادة الحالة المستقرة

**المثبت:** CLOSED FOR BASELINE RECOVERY.
- استُعيد خط الأساس التطبيقي/الاختباري من المستودع الحالي دون rollback عشوائي.
- ثبت d10fea3 كآخر commit تطبيقي/اختباري verified، مع تحديثات توثيقية لاحقة.
- main فقط.
- CI الأخضر الحالي أعاد 282/282 وحدة وعقود مصدر ونتائج Browser أعلاه.
- تم تتبع تغييرات Admin/Counter/Owner Cockpit/Service Worker/UX إلى commits وتقارير موجودة.

**ما يجب تحسينه في التوثيق:** فصل قسم الحالة الحية عن الأرشيف التاريخي، وإظهار أي حالة سابقة مثل 281/281 أو DB test BLOCKED على أنها تاريخية superseded، لا حالة حالية.

---

## 5. فجوة أمنية إضافية حرجة — 65 جدولاً عاماً بلا RLS

### 5.1 نتيجة الفحص الحي

تم تنفيذ فحص read-only في قاعدة hfzznsiprnwkpayskzhu:

| نطاق public schema | العدد |
|---|---:|
| Base tables إجمالاً | 113 |
| Base tables مع RLS | 48 |
| Base tables بلا RLS | **65** |
| Views | 4 |

من بين CountFlow tables الأساسية، تقرير Extended Audit أثبت 43/43 عليها RLS؛ أما الـ65 في الفحص الحالي فهي خارج مجموعة CountFlow المحمية ولا ينبغي خلطها بنتائج 43/43.

### 5.2 الامتيازات الفعلية

على الجداول الـ65 التي لا تحتوي على RLS، أثبت has_table_privilege:

| anon privilege | عدد الجداول |
|---|---:|
| SELECT | **65/65** |
| INSERT | **56/65** |
| UPDATE | **56/65** |
| DELETE | **56/65** |

كما أثبت SET LOCAL ROLE anon أن دور anon لديه USAGE على schema public ويمكن تنفيذ SELECT فعلي على الجداول المختارة. اختبارات عدّ فقط (لم تُقرأ محتويات الصفوف) أعادت:
- users: 1,871 صفاً مرئياً للدور anon.
- orders: صف واحد.
- app_settings: صف واحد.
- audit_log: صف واحد.
- customers: صفر.
- journal_entries: صفر.
- inventory_movements: صفر.

**لم يتم استرجاع أو عرض أي بيانات شخصية أو مالية من الصفوف. ولم يتم إجراء أي INSERT/UPDATE/DELETE.**

### 5.3 أسماء الجداول الـ65 المرصودة

app_settings, audit_log, branches, budgets, cash_box, categories, chart_of_accounts, cheques, companies, complaint_types, cost_centers, coupons, credit_block_events, credit_notes, customer_assignments, customer_followups, customer_ledger, customers, daily_settlements, driver_ledger, driver_liabilities, erp_operation_registry, installment_details, installments, inventory_count_details, inventory_counts, inventory_log, inventory_movement_types, inventory_movements, items, journal_entries, journal_lines, loyalty_points, movement_registry, notification_templates, notifications, order_details, orders, owner_profile, purchase_order_details, purchase_orders, receiving, receiving_details, return_reasons, role_permissions, roles, run_sheet_details, runsheets, service_complaints, stock_branches, stock_discrepancies, stock_voucher_details, stock_vouchers, supplier_ledger, suppliers, task028_concurrency_probe_log, treasury, users, vehicle_tracking, vehicles, work_order_details, work_orders, workflow_log, workflow_rules, workflows.

### 5.4 تصنيف الخطورة والحدود

**التصنيف: CRITICAL / P0 — يلزم احتواء وفحص عاجل.**

النتيجة تثبت امتيازات PostgreSQL للدور anon مع RLS غير مفعل. لم يجر بعد اختبار HTTP مستقل يثبت/ينفي وصول PostgREST من خارج SQL؛ وحتى ذلك الاختبار يجب التعامل معها كتعرض محتمل بسبب وجود صلاحيات القراءة والكتابة على جداول غير محمية. لا نطلق ادعاء اختراق أو تسريب بيانات؛ لم تُقرأ أي محتويات.

هذه الجداول تحمل أسماء ERP (مستخدمون، عملاء، قيود، خزينة، مخزون، طلبات، موردون، مستودعات، إلخ)، وليست ضمن مجموعة CountFlow الأساسية. لذلك:
- لا تطبق REVOKE ALL جماعياً دون تصنيف المالك والوظائف المعتمدة.
- لا تُعدّل RLS أو grants أو سياسات عامة قد تؤثر في تطبيق ERP آخر قبل تحديد consumers والعمليات التي تعتمد على anonymous access.
- يجب إجراء PostgREST API test read-only، وفحص جميع الامتيازات الفعلية والعمود-مستوى والسياسات والـfunctions والـviews.
- يُعدّ جدول تصنيف يحدد لكل جدول: مالك التطبيق، هل يجب أن يكون عاماً، الحقول الحساسة، عمليات القراءة/الكتابة المطلوبة، المستخدم المتوقع، سياسة RLS المقترحة، ومستهلكو API.
- بعد التصنيف، تُنفذ خطة احتواء على دفعات صغيرة، تبدأ بجداول الهوية والمالية/الدفاتر/المخزون، مع اختبارات regression للتطبيق المستهلك. لا يُسمح بالإغلاق حتى تصبح كل منحة anon مبررة ومقيدة أو ملغاة.

**لم تحدث أي تغييرات في هذه الجداول الـ65 خلال هذا التدقيق.**

---

## 6. الخطة التنفيذية المعدلة — بالترتيب المطلوب

### المرحلة 0 — استعادة الحالة المستقرة
**الحالة: CLOSED FOR BASELINE RECOVERY.**
- الاستمرار من d10fea3، وليس من ملفات أو فروع قديمة.
- اعتبار 5d00f35 مزامنة توثيقية.
- main فقط.
- تحديث current-state/handover من هذا التقرير.

### المرحلة 1 — الأمن وسلطة المالك وعزل الموظفين (P0)
**الحالة: PARTIAL.**
1. بدء احتواء ومراجعة الـ65 table exposure؛ تحديد التطبيقات المالكة قبل أي تغيير.
2. توثيق مصفوفة Platform / Client / Project role scopes.
3. مراجعة كل الجداول CountFlow، أعمدة CRUD، RLS policies، RPC/SECURITY DEFINER، Edge Functions، Storage buckets/policies.
4. استكمال Owner positive/negative CRUD لكل كيان وملف تخزين.
5. تصميم reason-bearing Owner correction/audit path يتعامل مع snapshot/session guards دون كسرها.
6. قبول متصفح بحسابات موظفين فعلية: Client Manager، Auditor، Supervisor، Counter.
7. اختبار tabs وdirect URL وDOM invocation وRPC وEdge وStorage؛ لا تقبل UI hiding وحده.
8. تسجيل نتائج كل اختبار وإعادة تنفيذ CI.

**بوابة الخروج:** لا تسريب من scope آخر، لا escalation للمالك، Owner rights مفهومة/مغطاة، ولا امتياز anon غير مبرر؛ Owner audit/correction policy موثقة.

### المرحلة 2 — استكمال تبسيط Admin (P1)
**الحالة: FIRST COPY PASS DONE; TASK ACCEPTANCE OPEN.**
1. تدقيق كل شاشة من الستة جذور.
2. إزالة الشرح المتكرر فقط؛ حفظ labels/errors/status/validations/confirmations/accessibility.
3. تجربة مهام حقيقية: client create/update، operation create، catalog edit/import، role create/change، user create/assign، export.
4. قياس steps/time/error rate قبل وبعد.
5. اختبار كل دور وظيفي لاختلاف ما يظهر له.
6. عدم دمج Users مع Roles & Permissions؛ ستة جذور هي التوجيه النافذ.

**بوابة الخروج:** جميع مهام Admin الأساسية مجتازة، مع قياسات قبول، ولا يوجد كشف Owner-only لأي موظف.

### المرحلة 3 — اختبارات Counter الواقعية (P0/P1)
**الحالة: SOURCE + CI + DATABASE PASS; PHYSICAL DEVICE OPEN.**
1. استخدام جهاز عداد معتمد وحساب حقيقي.
2. اختبار Branch → Shelf → Item دون تغيير hierarchy.
3. fast scan base unit وunit conversion.
4. تسجيل مجموعة كبيرة بسرعة، duplicate scans، double-submit، online/offline transitions.
5. airplane mode → حفظ unknown branch/shelf/item → إغلاق التطبيق بالكامل → إعادة فتحه → التحقق من IndexedDB → reconnect → verify exactly-once sync.
6. فحص queue zero وعدم فقد أو تكرار أي event.
7. اختبار انتهاء الجلسة/revoked device وفشل التخزين المحلي واستعادة الطابور.
8. جمع أدلة قبل/بعد مع counts وIDs دون بيانات حساسة.

**بوابة الخروج:** جهاز حقيقي، صفر فقد، صفر double commits، replay idempotent، queue zero، ولا تغيير غير مقصود في unit/base_quantity/scan sequence.

### المرحلة 4 — توحيد مساري الباركود المجهول (قبل تطوير Supervisor/Control)
**الحالة: OPEN.**
1. جرد كل legacy count_pending_intakes وresolutions والصفوف التابعة.
2. جرد جميع FKs/triggers/RPCs/Edge/UI consumers.
3. تحديد canonical event model في count_entries.
4. تصميم migration reconciliation تحفظ التاريخ والاعتماد والوحدة الأصلية.
5. اختبار ترحيل قابل للتكرار مع counts reconciliation.
6. تحويل Supervisor/Control لقراءة المسار الموحد مع الحفاظ على أثر حل السجلات القديمة.
7. حذف أي legacy table/RPC فقط بعد إثبات zero rows/zero dependencies وCI/DB acceptance.

### المرحلة 5 — Supervisor وMonitor UX
**الحالة: COPY SIMPLIFICATION DONE; TASK ACCEPTANCE OPEN.**
1. بعد نجاح convergence، مراجعة heatmap/drilldown/team assignment/unknown records/reconciliation/alerts/export.
2. قياس الخطوات والوقت والأخطاء.
3. اختبار صلاحيات supervisor مقابل auditor/monitor، وRTL والموبايل.
4. إبقاء الاختلاف بين المشرف الذي يدير الفريق والمراقب الذي يراجع ويحل السجلات واضحاً.

### المرحلة 6 — Owner Cockpit / Final QA / Release Closure
**الحالة: OPEN.**
1. الحصول على Owner confirmation الحرفي:
   CLICK_OK: expected=100; counted=80; variance=-20; coverage=100%
2. بعد هذه الموافقة فقط، حذف QA_P3 بترتيب FK آمن وإثبات zero rows.
3. إعادة CI الكامل، وفحص production parity.
4. إغلاق كل P0/P1 ومراجعة كل التقارير وCURRENT_STATE/HANDOVER.
5. إصدار قرار Release Readiness نهائي بالأدلة.

---

## 7. قيود تنفيذ لا يجوز تجاوزها

- لا تمسح QA_P3 قبل Owner CLICK_OK.
- لا تحذف legacy pending-intake أو RPC قبل فحص البيانات والـFK consumers.
- لا تضع blanket grants أو blanket revokes على 65 جدولاً قبل رسم ملكية التطبيقات ومسارات الاعتماد.
- لا تزل expected-balance snapshot أو session lifecycle triggers لتقديم CRUD شكلي للمالك.
- لا تمنح الموظفين صلاحية Owner أو تمنح Role matrix مفتاح Owner.
- لا تدمج CountFlow مع RAWAEA ERP كمنتج؛ لكن يجب فحص الجداول الموجودة في المشروع المشترك وتحديد مالكها قبل لمسها.
- لا تنشئ مستودعاً أو فرعاً أو قاعدة بيانات أو جدولاً أو Storage Bucket إضافياً.
- count_entries append-only لمسارات العداد؛ أي تصحيح يجب أن يحافظ على سجل الأحداث.
- لا تعتمد نتائج mocks أو JWT simulation وحدها كبديل لقبول الحساب الحقيقي.
- لا تعلن Release Ready ما دام أي P0/P1 أو بوابة Owner/Device يدوية مفتوحة.

---

## 8. الأدلة والملفات المرجعية

- Reports/CONSTITUTION.md — الدستور v4.1 وتوجيهات Owner UX.
- Reports/HANDOVER_SNAPSHOT.md — حالة التسليم الحية، مع هذا التقرير كآخر gap audit.
- CURRENT_STATE.md — تسلسل الحالة والاختبارات.
- Reports/LVE-2026-12-15_OWNER_AUTHORIZATION_EXTENDED_AUDIT.md — فحص Owner/Employee/RPC/Edge/Storage.
- Reports/LVE-2026-12-15_PHASE4_COUNTER_RELIABILITY_AND_LIVE_E2E.md — إصلاح SW وعملية unknown-entry DB rollback E2E.
- Reports/PHASE_3_OWNER_COCKPIT_QA_PREP.md — تعليمات Owner CLICK_OK وQA_P3 cleanup.
- CI Counter Quality: run 49570389656.
- CI Quality Gate: run 49570389819.

**الخلاصة:** ما أُنجز سابقاً محفوظ ومثبت، ولا نعيده. الخطة الآن تستمر من خط الأساس الحالي، وتضيف فجوات المالك والموظفين والباركود والاختبار الواقعي وقياس UX. لكن فحص 65 جدولاً كشف بوابة أمنية حرجة يجب احتواؤها وتصنيفها قبل الموافقة على الإطلاق.

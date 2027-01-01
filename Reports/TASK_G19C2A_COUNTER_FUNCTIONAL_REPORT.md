# TASK G19C-2A — التقرير الوظيفي النهائي للعداد وإسناد الموقع

**الحالة:** IMPLEMENTED · Golden QA PASS · CI PASS · Owner CLICK_OK PENDING  
**التاريخ:** 2027-01-01 · **الفرع:** `main` فقط  
**آخر HEAD للتطبيق والاختبارات الذي اجتاز CI:** `6391573a4fef6e8b299a9275c739b677fe72fd37`

## 1. خلاصة التنفيذ

تم استكمال G19C-2A من Phase 2 دون rollback أو إعادة بناء ما سبق. Supervisor وAdmin يستطيعان إسناد Counter إلى جذر داخلي واحد من نوع Store أو Warehouse. يظهر الجذر للعداد للقراءة فقط، وتُحصر رفوفه/أرففه/خاناته في الشجرة التابعة له فقط. تدفق Today/Counting/My Log/Completed واختبارات Unknown الحالية تعمل، مع بقاء قفل `planned` كما هو.

- **Phase 0:** DONE — موضع الاستئناف وCI والعقد الحالي مثبتة في `Reports/G19C2A_RESUME_POSITION.md`، commit `9f1943ea`.
- **Phase 1:** DONE — مراجعة توقيت زر الحفظ وإبقاء `counterLocationScopeReady` هو الحاكم قبل المسح/الحفظ؛ commit `39ccfc1b`.
- **Phase 2:** DONE — Supervisor + Admin assignment/roster، RPCs المقيّدة، Counter single-root subtree؛ commits `ac2ac626`, `d14ad5c4`, `baa42f5d`, `85e14fcd`, `d31f2e10`.
- **Phase 3:** DONE — E2E موحّد Today → Counting → My Log → Completed مع إثبات قفل planned؛ commit `dc3f470a`.
- **Phase 4:** DONE — Unknown flow ضمن الموقع المسند + barcode الذي اسمه NULL؛ commit `440a58ec`.
- **Phase 5:** DONE — Golden QA، rollback، residual sweep، Unit/Source + Browser CI؛ الأدلة في `Reports/G19C2A_GOLDEN_QA_EVIDENCE.md`، commits `f431a4b6`, `3a9dc668`, `54f40cd5`, `4ce04c7b`, `dbd80059`.
- **Phase 6:** DONE — هذا التقرير، Card §0، CURRENT_STATE، وM-23 → M-25. `DEFERRED_ITEMS.md` لم يتغير.

## 2. Phase 2 — إسناد الموقع

### Supervisor

- `Countflow-supervisor.html:978–1015`: جذر العملية = `site_location_id || branch_location_id`، ثم بناء الشجرة التابعة.
- `:1004–1045`: الخيارات تتضمن Store/Warehouse فقط؛ الفرع الجغرافي لا يصبح جذر إسناد. نص النطاق يعرض موقع العملية.
- `:1120+`: الروستر يعرض موقع كل Counter، مع اختيار [تعيين موقع] / تغيير الموقع.
- `:2010+`: التغيير والإضافة يمران عبر `count_assign_member_to_location`، ولا يوجد direct client upsert إلى `count_assignments`.
- إعادة تحميل قائمة الاختيارات عند تغيير العملية أو المرشح أو الموقع.

### Admin — Operations Edit

- `countflow-admin.html:5076+`: قراءة الروستر تشمل `location_id` وعرض عمود «موقع العداد».
- `:5165–5220`: يحمّل الخيارات عبر `count_assignment_location_options`؛ والإضافة أو تغيير الموقع يمر عبر `count_assign_member_to_location`.
- أزيل قيد `location_id IS NULL` من مسار roster؛ الإسنادات ذات الموقع غير مستبعدة من القراءة.
- لم يُوسّع العمل إلى Users/Clients/Items/Control؛ تعديل Admin محدود بقسم Team/roster في Operations Edit.

### RPC / Migration

Migration المسجلة في Staging:
`20261231231840_countflow_g19c2a_counter_location_assignment_v1`

- `counting_private.assign_counter_location_impl(uuid,uuid,uuid)`: يتحقق من الحساب/الدور/العضوية/الجلسة/الموقع وصلاحية مدير العملية أو Supervisor المعين؛ يستعمل المسار الذري الحالي للعضوية والإسناد، ويستأنف paused عبر `count_rotate_session_member`.
- `counting_private.counter_assignment_location_options_impl(uuid)`: يعيد Store/Warehouse من شجرة موقع العملية فقط.
- الواجهتان العامتان: `count_assign_member_to_location` و`count_assignment_location_options`.
- Golden QA أثبت الإسناد للعضوية النشطة، إعادة تفعيل العضوية والإسناد الموقوفين، وإنشاء عضوية جديدة لحساب نشط لا يملك عضوية مشروع.

### Counter scope

- `countflow.html:616`: زر الحفظ يبقى تابعًا لحالة scope.
- `:1142+`: الانتقال إلى العملية لا يرفع القفل قبل اكتمال التحقق.
- `:1295+`: رأس «موقعك: [Store/Warehouse]».
- `:1403–1520`: تحميل الجذر الوحيد والتحقق من النوع، ثم جلب ذريته فقط؛ cache غير المتصل يحفظ الجذر والشجرة المعتمدة. `all_locations` أو أكثر من جذر أو جذر ليس Store/Warehouse يفشل مغلقًا.
- حقول العد لا تعمل إلا بعد `counterLocationScopeReady`؛ يختار Counter Shelf/Rack/Bin ضمن الموقع المسند.

## 3. Phase 0–1 — الحماية والتوقيت

- `count_assignments.location_id`: العمود الرابع، `uuid NULL`، والجدول ما زال 7 أعمدة.
- Phase 1 لم يزل قفل `planned`. اختبار Browser يتحقق من عدم حدوث أي انتقال مؤقت لزر الحفظ إلى enabled أثناء فتح عملية ذات جذر بلا رفوف داخلية.
- رسالة الفراغ مرتبطة بالموقع المسند، وليس بغياب كل مواقع العملية. لا يوجد fallback إلى جميع مواقع المشروع.

## 4. Phase 3 — التبويبات والتدفق المتكامل

`tests/e2e/smoke.spec.ts:3767` يثبت:

1. تظهر عملية planned في Today برسالة «المشرف لم يبدأ العملية بعد» وزر معطل.
2. لا يستدعي التطبيق scope لعملية planned.
3. فتح العملية active يبدّل إلى Counting ويعرض الموقع المسند.
4. اختيار رف تابع، مسح صنف، إدخال 48، وحفظ القيد.
5. يظهر القيد في «سجلي» ثم يظهر التشغيل في «المكتملة» بعد إغلاقه.
6. إثبات SQL/mock للصف المحفوظ: المنتج والموقع والكمية.

اختبارات الفراغ والقفل: `:3720` و`:3735`.

## 5. Phase 4 — Unknown flow واسم الصنف الفارغ

- `tests/e2e/smoke.spec.ts:4529`: G19C-1 description-only unknown عبر offline IndexedDB queue ثم sync، مع وجود رأس الموقع المسند قبل بدء العد.
- `:5216`: Owner resolution للصفوف المجهولة إلى منتج مشروع موجود/جديد ثم تجميع الإدخالات.
- `:3835`: barcode موجود و`count_products.name IS NULL`، وSKU فارغ؛ واجهة Counter تعرض barcode كـfallback ولا تنشئ unknown entry بدل الصنف الموجود.
- Golden QA الحقيقي أعاد ربط unknown entry بالمنتج، وكان مجموع `base_quantity = 5` من صفين (known 3 + unknown 2).

## 6. Phase 5 — Golden QA وCI

### Golden QA الحقيقي على rawaea-staging

الملف: `tests/QA_G19C2A_counter_location_assignment_rollback.sql`

- `BEGIN` → إدخال مواقع/منتج QA مؤقتة → Supervisor assignment → paused resume → new membership → Owner/Admin reassignment إلى Warehouse → Counter scope/RLS → known + unknown → Owner link → aggregate → `ROLLBACK`.
- النتيجة: **PASS**؛ مجموع 5 عبر صفين.
- Residual sweep: **43 جدولًا من 43 جدولًا** من `public.count_*`، وكل `residual_rows = 0`.
- بعد rollback: الحساب الجديد عاد إلى `auditor` وبدون عضوية المشروع؛ العضوية الموقوفة عادت إلى active مع إسناد paused الأصلي؛ عينة الجلسة بقيت planned وإسنادها الأصلي `location_id = NULL`.

### CI على HEAD `6391573a`

| Workflow | Run | Result | Browser E2E |
|---|---:|---|---:|
| CountFlow quality gate | #1998 / `53059365843` | **SUCCESS** | 92 PASS / 6 SKIP / 0 FAIL |
| CountFlow Counter Quality | #1239 / `53059365682` | **SUCCESS** | 91 PASS / 7 SKIP / 0 FAIL |

كلا التشغيلين أكمل Unit/Source checks وBrowser E2E. Quality Gate أكمل أيضًا Edge Function type-check وapplication scripts/streamed XLSX validation وPages build validation وPlaywright discovery.

## 7. DB / RLS / C2 guard

- لا جدول جديد ولا عمود جديد ولا تعديل schema للجدول `count_assignments`.
- Migration تضيف دوال فقط؛ لا تغير سياسات RLS.
- سياسات `count_assignments` الأربع (SELECT/INSERT/UPDATE/DELETE) بقيت كما هي.
- دوال التنفيذ الداخلية `SECURITY DEFINER` مع `search_path = ''`؛ الواجهات العامة `SECURITY INVOKER`؛ EXECUTE لـ`authenticated` فقط، ورفض `anon`.
- Triggers الموجودة على `count_assignments` بقيت مفعلة، بما فيها project/location scope وoverlap serialization/C2 guard؛ لم تُحذف أو تُرخّص.
- التغيير المسموح هنا هو إضافة Functions، وليس توسيع RLS أو الالتفاف على C2.

## 8. Milestones

- M-01 → M-22: محفوظة دون تعديل، وجميع فحوص Unit/Source وBrowser المطبقة اجتازت التشغيلين #1998 و#1239.
- M-23: إسناد Store/Warehouse من Supervisor أو Admin إلى Counter، مع active/new/paused وحصر نطاق Counter تحت جذر واحد.
- M-24: Today → Counting → My Log → Completed مع planned guard.
- M-25: Unknown flow يعمل تحت الموقع المسند وbarcode موجود/اسم NULL يعرض barcode fallback.

## 9. Rollback / UNKNOWN

- Golden QA data: لا rollback يدوي مطلوب؛ transaction انتهت بـROLLBACK وresidual=0.
- Application: يمكن التراجع عبر revert commits التطبيق/الاختبارات على main. Migration إضافية فقط؛ rollback DB يحتاج migration عكسية تسقط public wrappers أولًا ثم private implementations بالترتيب العكسي، ولا يتطلب حذف بيانات.
- **UNKNOWN / خارج الإثبات الآلي:** live browser login باستخدام حساب Counter/Supervisor حقيقي لم يُنفذ لأن credentials غير مهيأة في CI؛ Golden QA نفذ claims/RLS على Staging. قبول المالك البصري/العملي لم يتم بعد. لا يُدّعى قبول هاتف/جهاز فعلي.
- قفل planned بقي كما وافق المالك؛ فتح planned مؤجل إلى G19C-2A-FIX.
- `Reports/DEFERRED_ITEMS.md` لم يُعدل ولم يُنفذ أي عنصر مؤجل.

## 10. Unified Owner CLICK_OK — G19C-1 + G19C-2A

1. افتح Admin → Operations Edit لعملية مرتبطة بفرع جغرافي معروف؛ تأكد أن اختيار الموقع الداخلي لا يتجاوز الشجرة التابعة للعملية.
2. من Team أضف Counter جديدًا واختر Store أو Warehouse؛ تأكد من ظهور اسمه والموقع في roster.
3. غيّر موقع Counter موجود إلى Store/Warehouse آخر؛ تأكد من بقاء إسناد نشط واحد وعدم ظهور Shelf/Bin كجذر قابل للإسناد.
4. افتح Supervisor → العملية نفسها → Team؛ تحقق من ظهور الموقع بجوار كل Counter، وعيّن/غيّر موقع عدّاد ضمن خيارات العملية فقط.
5. سجّل الدخول بحساب Counter؛ تأكد أن Today يعرض العملية active، بينما planned ما زالت ظاهرة ومقفلة.
6. افتح active operation؛ تحقق من «موقعك» ومن أن قائمة Shelf/Rack/Bin داخل المتجر/المستودع المسند فقط. احفظ صنفًا معروفًا.
7. افتح «سجلي» وتحقق من القيد؛ بعد إنهاء العملية تحقق من «المكتملة» ومن فرق الكميات.
8. امسح باركود غير معروف مع إدخال وصف/وحدة؛ اختبر offline queue ثم reconnect/sync، ولا تفقد القيد.
9. في Owner Admin حلّ unknown entry إلى منتج موجود أو أنشئ منتجًا ثم اربطه؛ تحقق أن إجمالي `base_quantity` يتضمن كل القيود ولا توجد orphan entries.
10. كرر على عملية planned وتأكد أن زر الفتح والحفظ يظلان مقفلين، وأن كل Counter لا يرى ولا يعد خارج الموقع المسند.

**قرار القبول:** CLICK_OK ينتظر Owner بعد تنفيذ الخطوات على Staging. **NEXT:** G19C-2A-FIX (planned gate فقط)، وأي تحسين بصري يُترك إلى G19C-2B.

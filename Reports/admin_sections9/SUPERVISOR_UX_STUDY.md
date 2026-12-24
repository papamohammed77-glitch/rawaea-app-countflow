# دراسة UX لتطبيق المشرف — ما بعد G3-FIX (TASK G4)

**التاريخ:** 23 ديسمبر 2026 | **المستودع:** rawaea-app-countflow / main
**Snapshot:** Countflow-supervisor.html — SHA d976ec44bc4922e93eba769338e54e81ca498a64 — 1,199 سطراً
**قاعدة البيانات:** rawaea-staging / ACTIVE_HEALTHY. لا تعديل كود أو DB في G4.

## 1. ما الموجود الآن — كل تبويب

| التبويب/النطاق | العنصر | الملف:السطر | المصدر | الغرض |
|---|---|---|---|---|
| مشترك | دخول/تبديل حساب/حالة الاتصال/تثبيت PWA | Countflow-supervisor.html:35–40,129–193,1088–1106,1190–1197 | Supabase Auth؛ count_my_project_app_memberships؛ count_my_account_app_role؛ CF_Core | دخول Supervisor، fallback بلا عضوية، عرض الحالة وتثبيت التطبيق. |
| مشترك | اختيار المشروع والعملية | :41,195–220,479–499 | count_projects؛ count_sessions؛ supervisor_member_id | التنقل بين مشروعات المستخدم وعملياته؛ عملية واحدة محددة للتفاصيل في كل مرة. |
| مشترك | التبويبات والتنقل بلوحة المفاتيح | :43,1157–1179 | DOM state | أربعة أقسام مع ARIA وArrow/Home/End. |
| اليوم | ملخص العملية وقائمة عمليات اليوم/الجارية | :45–47,419–428,459–472 | sessionRows من count_sessions | اختيار عملية، موعدها وحالتها وموقعها، مع تقدمها. |
| اليوم | زر «الفريق» على بطاقة كل عملية | :424–458 | count_assignments؛ count_members؛ count_mission_team_candidates/add/remove | فتح إدارة فريق العملية المحددة، لا فريق المشروع عموماً. |
| اليوم | Heatmap التغطية والبحث والتصفية والتحديث | :48–52,750–752,992–1004,1197–1198 | count_session_heatmap | تغطية المواقع ونسبة الإنجاز وحالات مكتمل/قيد التنفيذ/لم يبدأ/غير متوقع/بلا رصيد؛ فتح تفاصيل الفرق بالنقر. |
| العمليات | قائمة العمليات والبحث والحالة | :54–56,464–478,1181–1182 | sessionRows؛ count_sessions | استعراض كل عمليات Supervisor في المشروع المحدد وتصفية الحالة أو الاسم/الكود/الموقع. |
| الفريق | توزيع الإسناد والروستر ونموذج الإسناد | :57–62,269–360,310–360,1183–1188 | count_assignments؛ count_members؛ count_project_count_capable_members | إسناد Counter لموقع/رف، عرض الحالات والنطاق، إراحة/تبديل/استئناف. |
| الفريق | حضور الفريق والأجهزة | :63,1011–1028 | count_presence؛ count_members؛ count_devices | بيان Online/Idle/Offline والجهاز وآخر ظهور، للقراءة فقط. |
| الفريق | صور الأرفف | :64,562–590 | count_shelf_images؛ Storage bucket shelf-images | دليل بصري مرتبط بالموقع والعداد والتوقيت؛ يعرض آخر 80 صورة. |
| الفريق | سجلات ميدانية قديمة | :65–70,592–633,693–721 | count_pending_intakes؛ count_pending_intake_resolutions | مسار قديم للبيانات غير المكتملة، عرض فقط؛ التعليق يذكر أن Control يتولى استكماله. |
| الفريق | باركودات/سياقات مجهولة حديثة | :71–72,634–692 | count_entries حيث product_id/location_id/branch_location_id NULL؛ count_products؛ count_locations | إظهار unknown item/shelf/branch من مسار Counter المباشر، دون تعديل. |
| مؤشرات الأداء | ملخص المشروع وأعضاء/أصناف/مواقع | :73–75,738–749 | count_session_kpis؛ count_members؛ count_products؛ count_locations | عدد أعضاء العملية والأصناف والمواقع وتغطية العملية. |
| مؤشرات الأداء | أداء أعضاء الفريق | :77,738–749 | count_operation_member_kpis | نشاط كل عضو وعدد العدود والأصناف والمواقع وآخر نشاط. |
| مؤشرات الأداء | آخر عمليات العد والأدلة | :76,78,722–737 | count_entries (آخر 150)؛ count_members/products/locations؛ count_entry_images؛ Storage counting-evidence/counting-product-images | سجل نشاط حديث قابل لفتح تفاصيل الصنف والدليل. |
| مؤشرات الأداء | التنبيهات | :79,1005–1010 | count_alerts (حتى 100) | متابعة تنبيهات العملية. |
| مودالات مشتركة | تفاصيل سجل الصنف وفلاترها وترقيمها | :83–90,500–561,1180–1188 | count_entries؛ count_entry_images؛ count_members؛ count_locations؛ Storage counting-evidence | بحث الباركود/الملاحظات وتصفية موقع/عضو، 50 صفاً في الصفحة. |
| مودالات مشتركة | إراحة/تبديل/استئناف Counter | :91,380–403 | count_rotate_session_member | انتقالات خادمية تحفظ سجل العد والإسناد. |
| مودالات مشتركة | تفاصيل فرق الصنف/الموقع | :779–899,901–1004 | count_entries؛ count_expected_balances؛ count_recount_tasks؛ count_products؛ count_shelf_images | مقارنة expected/actual لكل موقع مع صور الأرفف، وفتح التفاصيل من Heatmap. |

**أزرار/فلاتر أخرى:** تحديث KPI والنشاط وصور الأرفف والسجلات القديمة وHeatmap، البحث داخل العمليات، فلتر حالة العملية، بحث/فلتر Heatmap، فلاتر سجل الصنف، أزرار إغلاق/سابق/التالي، تثبيت PWA وتسجيل الخروج (:50,55,86–88,1190–1197). لا توجد Edge Function invocation في صفحة Supervisor (بحث المصدر 1–1199: صفر تطابق).

## 2. الضرورة والتكرار

| العنصر | القرار | السبب المختصر |
|---|---|---|
| دخول/حساب ومحدد المشروع | Keep | حدود الأمان واختيار مشروع Supervisor. |
| محدد العملية أعلى الصفحة + بطاقات اليوم | Simplify | واجهتان لاختيار العملية؛ إبقاء البطاقات أساسية والمحدد كاختصار ثانوي. |
| بطاقات اليوم + ملخص/تقدم | Keep | أهم نقطة دخول للعمل الميداني. |
| Heatmap + بحث/حالة | Keep | جوهر متابعة التغطية والفروقات. |
| قائمة العمليات + البحث/الحالة | Keep/Simplify | ضرورية للمكتملة والمخططة وخارج اليوم؛ يمكن تقليل المعلومات المتكررة بالبطاقة. |
| نموذج إسناد Team tab | Keep | يتيح إسناد عضو مشروع إلى موقع/رف محدد. |
| Mission Team modal من بطاقة اليوم | Simplify | يتيح اختيار Counter نشط من المنصة كلها؛ يوجد تداخل مع الإسناد القديم، لكن نطاق المرشحين وسلوك إنشاء عضوية المشروع مختلفان. |
| roster وأزرار الإراحة/التبديل/الاستئناف | Keep | عمل المشرف اليومي المباشر مع حفظ السجل. |
| الحضور والأجهزة | Simplify | مهم لمراقبة المزامنة، لكن يعرض كملخص متصل/غير متصل/آخر ظهور؛ التفاصيل عند الطلب. |
| صور الأرفف في Team tab | Simplify | دليل مفيد، لكنه مكرر جزئياً في مودال تفاصيل الصنف الذي يعرض صور الموقع؛ Staging لا يحتوي صوراً حالياً. |
| pending intakes | Simplify/Conditional | Legacy read-only، لا توجد صفوف في Staging، ويعتمد استكماله على Control؛ أخفه عندما يكون العدد صفراً ولا تحذفه قبل ترحيل المسار. |
| unknown entries | Keep | استثناءات فعلية من مبدأ الباركود المجهول؛ يجب إبقاؤها في قائمة انتباه. |
| ملخص KPIs للعملية | Keep/Simplify | مؤشرات خاصة بالعملية لا يعوضها Admin؛ اختصرها إلى أهم أربعة. |
| جدول أداء الأعضاء | Simplify | يبقى ملخصاً/تفصيلاً عند طلب المشرف، لا جدولاً بارزاً دائماً. |
| آخر 150 عملية عد | Simplify | نشاط تفصيلي وليس مؤشراً أولياً؛ انقله إلى سجل الصنف/تفصيل عند الطلب. |
| التنبيهات | Keep | قائمة انتباه مرتبطة بالعملية؛ أظهرها فقط عند وجود تنبيه. |
| مودال تفاصيل العد والفروقات | Keep | أساس تحقق الفرق والدليل. |
| تثبيت PWA | Keep | مناسب لقائد ميداني، لا يزاحم سير العمل. |

**التداخل مع Admin:** Admin Overview (countflow-admin.html:451–480,2876–2895) شهري وعلى مستوى مشروعات/عمليات متعددة: منتهية، جارية، تحتاج انتباه، تغطية الكتالوج، Team Now وقائمة الانتباه. Supervisor KPI مختلف في الحبيبة: جلسة مختارة، مواضع متوقعة ومعدودة، نشاط آخر دقيقة، أفراد العملية وأداؤهم. إذن KPI ليس نسخة Admin، لكن جدول آخر 150 وسرد الفريق المطول زائدان نسبياً على Supervisor.

## 3. الاكتمال مقابل دور المشرف في قصة النظام

| واجب الدور (Card §2/§3) | الدعم الحالي | الفجوة |
|---|---|---|
| Own project / own operations | projectSelect + count_sessions filtered by project_id/supervisor_member_id؛ سياسات RLS مفعّلة على الجداول التشغيلية | Today يعرض المشروع المختار فقط؛ لا يجمع عمليات مشروعات متعددة في feed واحد. |
| Heatmap | count_session_heatmap يعيد ملخص المواقع على الخادم | جيد؛ لا يوجد cross-project heatmap موحد. |
| Variance Expected vs Counted vs Diff | مودالا الصنف والموقع؛ effective count يضم reviewed recount؛ صور رفوف في تفاصيل الصنف | القراءة تفصيلية كثيفة؛ الأداء عند 90K غير مثبت. |
| Team management | إسناد بنطاق الموقع، rotation، mission add/remove، roster | مدخلا إسناد متداخلان وعمليات الفريق موزعة عبر أكثر من موضع. |
| Sync monitor | Realtime قنوات member/session + polling 30 ثانية + Heatmap كل 10 ثوانٍ | لا listener لـoffline رغم وجوده في Core؛ لا يظهر وقت آخر مزامنة واضح للمستخدم. |
| Unknown barcode | count_entries raw barcode يعرض غير المعروف/السياق الناقص | جيد؛ legacy intake يعرض مساراً منفصلاً وقد يربك المستخدم. |
| Direct sync / no approval | عرض حالة ومزامنة، لا دورة اعتماد في Supervisor | لا مشكلة وظيفية مثبتة. |

## 4. البساطة — اختبار 30 ثانية

| التبويب | التقييم | السبب |
|---|---:|---|
| اليوم | 3/5 | المهمة والتقدم واضحان، لكن ملخصاً + بطاقات + Heatmap + بحث + فلتر تتطلب اختيار عملية وفهم مستويات متعددة. |
| العمليات | 4/5 | قائمة وبحث وحالة وفتح عملية؛ أكثر الأقسام وضوحاً. |
| الفريق | 2/5 | إسناد، نطاق موقع، roster، تدوير، حضور، أجهزة، صور، pending قديم، unknown rows، إضافة/إزالة من modal آخر. |
| مؤشرات الأداء | 2/5 | ثمانية مقاييس، جدول أعضاء، آخر 150 حدثاً، أدلة وتنبيهات؛ أكثر من المطلوب لمعرفة ما يحتاج تدخل المشرف الآن. |

## 5. الأداء

- **90K items:** UNKNOWN؛ لا توجد عينة Staging تمثل هذا الحمل.
- Heatmap محسوب عبر RPC count_session_heatmap، فلا يسحب كل entries إلى المتصفح.
- تفاصيل الموقع والصنف تستخدم fetchLocationScopeRows/fetchProductScopeRows: صفحات 1,000 حتى 200,000 صف لكل جدول، ثم تجميع في JavaScript. حد 200K في هاتين الدالتين ينتهي بخطأ عند بلوغه؛ ليس اختبار تحمل.
- مودال الموقع يقرأ entries + expected_balances + recount_tasks للموقع؛ مودال الصنف يقرأ الجداول الثلاثة للصنف ثم صور الرفوف. هذا قد يحمل ذاكرة المتصفح مع جلسة ضخمة.
- loadSessions يقرأ حتى 500 عملية للمشروع بلا pagination؛ يجب الانتباه إلى المشاريع ذات آلاف العمليات.
- loadLive محدود بآخر 150 حدثاً؛ count_pending_intakes ≤500؛ unknown entries ≤200؛ shelf images ≤80؛ alerts ≤100؛ presence ≤500؛ devices ≤200؛ entry detail صفحة 50.
- لا يظهر N+1 صفّي واضح: بيانات الصفوف تجمع عبر IN وباتشات 100، وPromise.all للتجميع؛ الخطر الأكبر حجم الصفوف الكلي والتجميع في الذاكرة.
- KPI يعيد استدعاء count_session_kpis مرتين عند دخول KPI tab: loadLive يستدعيه، وloadKpis يستدعيه مرة أخرى؛ تكرار مصدر واحد.
- الفهارس المتوفرة: count_sessions_supervisor_member_idx(supervisor_member_id,project_id)؛ count_entries_session_idx(session_id,counted_at DESC)؛ count_entries_product_location_idx(session_id,product_id,location_id,counted_at DESC)؛ count_entries_member_idx(session_id,member_id,counted_at DESC)؛ count_expected_session_product_idx(session_id,product_id,location_id)؛ count_recount_tasks_queue_idx(project_id,session_id,status,created_at DESC)؛ count_shelf_images project/session/created وlocation/created.
- **مواضع تستحق قياس EXPLAIN:** location detail يفلتر entries بـproject_id + session_id + location_id ويرتب id؛ لا يظهر index مركب مطابق session/location. expected/recount location fetch كذلك لا يملكان في الكتالوج الظاهر فهرساً يبدأ بـsession_id ثم location_id. لا أجزم بأثره دون EXPLAIN وبيانات حقيقية.
- Staging الحالي: supervisor_linked_sessions=0، pending_intakes=0، resolutions=0، shelf_images=0، presence=0، devices=0، alerts=0، unknown_product_entries=0؛ لا يمكن تعميم زمن الأداء أو شيوع هذه الأقسام.
- Core يوفّر online وoffline listeners، لكن صفحة Supervisor تربط online فقط (:1088–1106). Service Worker يخزن shell/assets؛ طلبات Supabase Auth/REST/Storage/Edge network-only، ولا يوجد مخزن بيانات عمل Supervisor offline.

## 6. الاتساق مع Card §3 و§12

| المبدأ | الحالة | الدليل |
|---|---|---|
| 1 Barcode identity | Honored | Supervisor لا ينشئ هوية جديدة؛ يعرض raw unknown entries دون تغييرها. |
| 2 لا Global Catalog | Honored | القراءة عبر count_products ضمن project؛ لا إدارة كتالوج عالمي في Supervisor. |
| 3 Branch→Shelf→Item منفصلة | Not applicable | لا يغيّر المشرف إدخال Counter أو يدمج حقوله. |
| 4 unknown barcode مباشرة في count_entries | Honored | unknown panel يقرأ product_id/location/branch NULL والحقول raw؛ pending_intakes مسار قديم مستقل read-only. |
| 5 Direct sync بلا approval cycle | Honored | Realtime + polling؛ لا دورة اعتماد داخل التطبيق. |
| 6 الخصوصية | Honored | عمليات المشروع والجلسة المحددة؛ قنوات Member/Session؛ RLS. |
| 7 Owner authority | Honored | لا Owner tab؛ صلاحية حساب منفصلة، والمشرف لا يصلح/يعتمد الرصيد. |
| 8 Expected vs Counted vs Diff | Honored | مودالات الصنف/الموقع، المواقع والصور؛ «لم يُعدّ» لا يصبح صفراً. |
| 9 خمس تبويبات | Needs clarification | Card يذكر أسماء خمسة تبويبات صراحةً لـAdmin وCounter؛ Supervisor الحالي أربعة، وهو ما يتوافق مع تقسيم دوره في §2 ولا يفرض تبويباً خامساً. |
| 10 Simple UX | Partial | اليوم والعمليات قابلان للفهم؛ الفريق ومؤشرات الأداء مزدحمان. |
| §12 البساطة | Partial | الصور والسجل والأجهزة والتنبيهات كلها ظاهرة داخل صفحات أساسية. |
| §12 تجنب «ملف التكليف» | Minor mismatch | رسالة استثناء قديمة تستخدم «ملفات تكليف» في Countflow-supervisor.html:177؛ اللفظ غير مركزي لكنه يخالف تفضيل المصطلح. |
| §12 صور إثبات الفروقات | Honored/Partial | صور الرفوف تظهر في product variance؛ ليست مدمجة في كل سطر من location variance. |
| §12 Admin Overview هادئ | Not applicable to Supervisor | القاعدة تخص Admin Overview؛ KPI Supervisor يعرض جدول نشاط طويل يتطلب تهذيباً منفصلاً. |
| §12 Owner CLICK_OK | Pending | لا جلسة Browser Supervisor فعلية؛ قائمة التحقق في TASK_G4_VERIFICATION_REPORT.md. |

## 7. خيارا التبسيط

### الخيار 1 — Field-first layering مع الإبقاء على 4 تبويبات (الموصى به)
- **الملفات:** Countflow-supervisor.html؛ tests/unit/countflow-quality.test.mjs؛ تقرير/دليل sections9.
- **التغيير:** إبقاء Today/Operations/Team/KPIs. في Team: إبراز الإسناد والروستر والتدوير، وتجميع الحضور/الأجهزة/الصور والـlegacy intakes في أقسام ثانوية؛ إظهار pending فقط عند وجود صفوف. توحيد مدخلي الإسناد في مسار واضح مع إبقاء فرق scope/location. في KPI: 4 مقاييس تدخلية أولاً، أداء العضو عند الطلب، وآخر 150 في سجل منفصل، والتنبيهات عند وجودها. إزالة ازدواج KPI call مع الحفاظ على نفس المؤشرات.
- **المخاطر:** متوسطة منخفضة؛ إعادة ترتيب عناصر قد تخفي وظيفة معتادة إن لم تُختبر.
- **Rollback:** revert واحد لالتزام الواجهة والاختبارات؛ لا تغيير DB/RLS/RPC.

### الخيار 2 — لوحة ميدانية بثلاثة أقسام
- **الملفات:** Countflow-supervisor.html؛ tests/unit/countflow-quality.test.mjs؛ Playwright/UX report.
- **التغيير:** دمج عمليات اليوم وكل العمليات في قائمة مهام واحدة بمرشحات اليوم/الحالة، وإدراج التقدم والـHeatmap في تفاصيل المهمة؛ الإبقاء على الفريق والمؤشرات كقسمين منفصلين، فيصبح التنقل ثلاثة أقسام.
- **المخاطر:** أعلى؛ تغيير نموذج التنقل، وقد يصعب العثور على العمليات المكتملة/المخططة ويحتاج تدريباً واختباراً شاملاً.
- **Rollback:** revert لالتزام UI مع إعادة تبويبات الأربع.

**التوصية:** الخيار 1. يحافظ على فصل أربعة سياقات معروفة، ويقلل كثافة Team/KPI دون حذف وظائف أو إدخال تبويب جديد أو تغيير DB/RLS.

## 8. أسئلة / غموض مفتوح

1. هل يبقى pending_intakes القديم ظاهراً عند عدم وجود صفوف، أم يُعرض فقط إذا كان unresolved count أكبر من صفر؟ لا يُحذف قبل إغلاق اعتماد Control.
2. هل يصبح زر «الفريق» في بطاقة اليوم واجهة الإسناد الوحيدة، أم يحتفظ Team tab بإسناد حسب الموقع/الرف ويستخدم المودال فقط لإضافة Counter من المنصة؟ الفرق الوظيفي يحتاج قرار UX.
3. ما أهم أربعة مؤشرات يريد Supervisor رؤيتها أولاً في KPI؟
4. Today يعرض عمليات المشروع المختار فقط؛ هل يريد المالك تجميع كل مشروعات المشرف في feed واحد أم الإبقاء على محدد المشروع؟

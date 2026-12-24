# CountFlow Counter App — Deep UX Audit

**Date:** 8 December 2026

**Consultant:** Manus AI

## 1. Executive summary

- **CODE VERIFIED:** مسار العد موجود وظيفياً من اختيار عملية اليوم إلى الموقع ثم الصنف والوحدة والكمية والحفظ، لكنه موزع على طبقات كثيرة من الواجهة والدوال. مصدر التعقيد الأكبر هو الجمع بين شاشة اليوم، ورشة العملية، التبويبات الخمسة، السلة، التاريخ، إعادة العد، الحساب، ومسودة الجهاز في صفحة واحدة. [1] [2] [3]
- **CODE VERIFIED:** البحث يدعم الباركود وSKU والاسم والباركود البديل للوحدة، وكاميرا الصنف وكاميرا الموقع موجودتان، كما توجد مسودة IndexedDB وطابور مزامنة. لذلك فإن الفجوات الأساسية ليست غياباً وظيفياً، بل ضعفاً في ترتيب هذه القدرات حول رحلة `scan → qty → save → next`. [4] [5] [6]
- **CODE VERIFIED:** شاشة الموقع تعرض حقل مسح مستقلاً، وزراً، وكاميرا، وبحثاً من القائمة، ثم تعرض الموقع النشط ومواقع الأشقاء والأبناء. هذا يكرر القرار نفسه في أكثر من مكان ويؤخر ظهور حقل الصنف، رغم أن الرؤية المطلوبة Location-first. [1] [4]
- **CODE VERIFIED:** وضع الإدخال السريع محفوظ في المسودة ويستجيب للضغط على Enter، لكنه يظهر كـ checkbox داخل لوحة التحكم بجانب حالة الإسناد والطابور وأزرار الإيقاف والمسح والسجل. ينبغي أن يصبح جزءاً مرئياً من شريط الحالة لا خياراً ثانوياً. [1] [2] [7]
- **CODE VERIFIED:** POS المرجعي ينجح في جعل البحث/الباركود نقطة الدخول، ويعرض سلة تفاعلية، ويوحد التحكم في التعليق والاستئناف والمسح داخل منطقة تشغيل واضحة. المطلوب في Counter هو استعارة هذا التنظيم والسرعة فقط، مع حذف الأسعار والدفع والمرتجعات والخزينة لأنها خارج نطاق الجرد. [8]
- **DATABASE VERIFIED / DOCUMENT ONLY:** سجل الحالة يثبت وجود `count_sessions`, `count_assignments`, `count_locations`, `count_products`, `count_entries` وRPCs الحفظ والسلة، ويثبت أن staging كان خالياً من الجلسات والإسنادات والأصناف عند آخر فحص. لا يوجد دليل يبرر migration جديدة لهذا التدقيق. [10]
- **القرار:** نفّذ أولاً إعادة تركيب واجهة آمنة بلا schema changes: شاشة عد واحدة، شريط حالة موحد، Fast Mode بارز، وسلة جانبية تفاعلية. لا تضف جدولاً أو RPC قبل التحقق من عقد الأعمدة وواجهات RPC الحالية في `rawaea-staging`.

## 2. Section-by-section audit

### 2.1 Section 1 — HTML/CSS والواجهة الأولية، الأسطر الأصلية 1–300

#### Summary

يحتوي القسم على CSS وshell الصفحة ومشهد الدخول ومساحة العمل وشاشة اليوم و`counterWorkbench` وشريط التنقل السفلي. كما يعرّف بنية شاشة المسح، الموقع، المنتج، الكمية، الحقول الاختيارية، التحكم في الجلسة، السلة، العمليات المكتملة، والحساب. [1]

#### Complexity sources

- رأس الصفحة في السطر 153 يعرض اسم CountFlow ووصف المحطة، و`userLabel` و`syncState`. بعده مباشرة تعرض لوحة مساحة العمل في السطر 157 اسم المشروع وحالة العملية ومحدد العملية وزر الخروج. ثم تعرض لوحة الإحصاءات في السطر 158 ثلاثة أرقام. هذه طبقات قبل حقل المسح لا يحتاجها العداد أثناء التنفيذ.
- `todayView` في الأسطر 160–168 هو بوابة تشغيل صحيحة، لكنه يضيف hero وإحصاءات ورسالة وأقساماً ورابط العمليات المكتملة قبل الوصول إلى `counterWorkbench` في السطر 170. هذا مناسب لاختيار العملية، لكنه يصبح عبئاً إذا ظل ظاهراً أثناء العد.
- منطقة المسح في الأسطر 174–193 تجمع كاميرا الصنف، حالة الكاميرا، حقل الموقع، زر تحديد الموقع، كاميرا الموقع، حالة الموقع، حقل الصنف، زر البحث، نتائج البحث، وحالة البحث. وجود كل هذه العناصر في أول viewport يضع موقعاً وصنفاً ونتيجة بحث داخل مساحة واحدة دون تمييز واضح للخطوة الحالية.
- حقل الموقع في السطر 186 يتكرر وظيفياً مع تنقل الموقع في الأسطر 215–221. الأول يطلب كوداً أو كاميرا، والثاني يسمح باختيار الأشقاء والأبناء. يجب أن يكون التنقل بالقائمة بديلاً ثانوياً داخل drawer أو `details`، لا مساراً موازياً ظاهراً أثناء كل عملية.
- صورة الرف في الأسطر 195–213 داخل `details`، وهذا جيد من ناحية الإخفاء، لكن تنبيه الخصوصية، المعاينة، الإلغاء، والرفع يظلون جزءاً من بنية الشاشة الأساسية عند فتح القسم. الصورة ليست خطوة في `scan → qty → save`، لذلك لا ينبغي أن تنافس زر الحفظ.
- بطاقة المنتج في السطر 223 تعرض الوحدة والموقع المخفي والرصيد المتوقع والوحدة والكمية وأزرار الزيادة والنقصان. وجود `location` مخفياً مع `tabindex=-1` في السطر نفسه يدل على بقاء نموذج قديم داخل DOM حتى بعد نقل القرار إلى حقل الموقع.
- لوحة الحالة في الأسطر 224–226 تخلط `assignmentHint` و`queueBarrierState` وFast Mode والإيقاف والاستئناف ومسح المسودة وفتح السجل. هذه حالات مختلفة: صلاحية، اتصال، إعداد إدخال، وإجراء خطر. جمعها في لوحة واحدة يرفع الحمل المعرفي.
- السلة في الأسطر 232–242 موجودة داخل تبويب التاريخ، لا بجانب شاشة العد. هذا يحقق التخزين والعرض لكنه لا يحقق نمط السلة التفاعلية في POS؛ العداد لا يرى آخر عمليات الموقع أثناء إدخال السطر الحالي إلا بعد الانتقال إلى تبويب آخر.
- شريط التنقل في الأسطر 276–282 يحتوي خمسة تبويبات: اليوم، الجرد، السلة، العمليات المكتملة، حسابي. هذا متوافق مع سجل الحالة والرؤية العامة، لكنه أكثر من المطلوب أثناء Fast Mode. ينبغي إبقاؤه للتنقل العام مع جعل شاشة الجرد مستقلة بصرياً عن بقية الوجهات.
- توجد CSS classes للـgamification في الأسطر الأصلية 26–39 و55–56. **CODE VERIFIED:** الأسلوب موجود. **UNKNOWN:** لا يثبت هذا وحده أن markup أو runtime يعرض اللعبة في النسخة الحالية؛ يجب فحص `querySelector` أو markup إضافي قبل حذف منطقها.

#### UX friction in `scan → qty → save → next`

- قبل المسح يحتاج المستخدم إلى فهم هل يبدأ من موقع أم من صنف. الأسطر 185–191 تعرض المسارين معاً ولا تعرض حالة step واضحة مثل `1 الموقع / 2 الصنف / 3 الكمية`.
- بعد اختيار الموقع من الكاميرا أو الزر يظهر `locationScanState` في السطر 187، بينما يعرض `locBreadcrumb` الحالة النهائية في السطر 216. وجود رسالتي حالة للموقع يزيد زمن التفسير.
- بعد اختيار الصنف ينتقل المستخدم إلى بطاقة المنتج في السطر 223، ثم يختار الوحدة ويعدل الكمية، ثم يعود إلى زر حفظ أسفل البطاقة. الحقل الرئيسي لا يتحول تلقائياً إلى الكمية إلا حسب `fastMode` في منطق لاحق؛ لا توجد إشارة مرئية قوية في هذا القسم بأن Enter سيحفظ وينتقل.
- زر الحفظ في السطر 223 يكتب «تسجيل الكمية ومتابعة الصنف التالي»، لكنه يتشارك الشاشة مع حقول الملاحظة والصورة والرصيد المتوقع. هذا يجعل الإجراء الأساسي أقل بروزاً من الحقول الاختيارية.
- بعد الحفظ، السلة ليست بجانب التدفق، بل في `tab-history` في السطر 232. هذا يمنع مراجعة آخر الإدخالات دون مغادرة الشاشة.

#### Gaps vs POS

- POS يضع حقل البحث/الباركود في hero واضح في السطر 84، مع زر كاميرا داخله، بينما Counter يوزع الموقع والصنف في صفين وبأزرار منفصلة في الأسطر 185–203. [8]
- POS يعرض سلة جانبية وأفعالها في بنية مرئية مباشرة في الأسطر 97–112؛ Counter يؤجل السلة إلى تبويب التاريخ في الأسطر 232–242. [8]
- POS يجمع التعليق والاستئناف والمسح في منطقة السلة في الأسطر 103–110؛ Counter يضعها أسفل لوحة الإسناد في الأسطر 224–226 ويخلطها بمؤشرات الطابور. [8]
- POS يعرض اتصالاً ومزامنة في الرأس في الأسطر 69–78؛ Counter يوزع حالة الاتصال في `syncState`، ورسالة الإسناد في `assignmentHint`، وحاجز الطابور في `queueBarrierState`، وحالة الكاميرا في `cameraStatus`. [8]
- POS يوفر bottom navigation للوجهات الرئيسية في الأسطر 115–121؛ Counter يملك النمط نفسه في الأسطر 276–282، وهذه نقطة تطابق يجب الحفاظ عليها لا إعادة بنائها.
- POS يحتوي منطقاً لا يصلح نسخه: الأسعار والدفع والمرتجعات والخزينة والوردية. هذه ليست فجوات Counter ولا يجب إضافتها. [8]

#### Gaps vs desired vision

- الرؤية تطلب شاشة واحدة ومساراً واحداً. البنية الحالية تفصل اليوم والجرد والسلة والتاريخ والحساب إلى وجهات، ثم تضع شاشة العد نفسها داخل workbench متعدد التبويبات.
- الرؤية تطلب barcode hero. الحقل موجود، لكنه يأتي بعد حقل الموقع وداخل scanbox مزدحم.
- الرؤية تطلب سلة تفاعلية مرتبة بالموقع ثم الرف ثم الوقت. السلة الحالية موجودة وظيفياً، لكن عرضها في تبويب منفصل يقطع التدفق.
- الرؤية تطلب Fast Mode بارزاً. العنصر موجود في السطر 224، لكنه checkbox داخل لوحة ثانوية.
- الرؤية تطلب إخفاء الحقول الاختيارية. الملاحظات والصورة مخفيتان داخل `details`، أما صورة الرف فهي اختيارية أيضاً، وهذه نقطة جيدة. يجب فقط إبقاءها خارج المسار الرئيسي حتى عند اختيار منتج.

### 2.2 Section 2 — shell والتنقل والطابور وIndexedDB، الأسطر الأصلية 301–600

#### Summary

يحتوي القسم على حراس SweetAlert، هوية الجهاز، IndexedDB، عدّ الطابور، تعطيل عناصر workflow، حفظ واستعادة المسودة، الإيقاف والاستئناف، مسح المسودة، وتصيير جزء كبير من السلة. [2]

#### Complexity sources

- `initCounterModalNavigationGuard` في الأسطر 349–366 يضيف حارساً عالمياً لتفاعل SweetAlert مع bottom navigation. هذا ضروري بسبب تداخل الطبقات، لكنه دليل على أن navigation وmodal يتشاركان مساحة حساسة ويحتاجان عقداً بصرياً موحداً.
- `bindDeviceIdentity` في السطر 389 يحافظ على مفتاح جهاز مرتبط بالمشروع والعضو مع دعم legacy key. هذا يحل التوافق، لكنه يزيد الحالات التي يجب شرحها عند تغيير الحساب أو الجهاز.
- `db()` في السطر 407 يفتح `countflow-offline-v1` بإصدار 2 ويعرّف stores `queue` و`counter_state`. استخدام IndexedDB صحيح، لكن وجود draft وqueue كمسارين منفصلين يتطلب تمييزاً واضحاً: المسودة غير محفوظة، والطابور محفوظ وينتظر الخادم.
- `queuePut` في السطر 408 يغلق الاتصال ثم يعيد حساب العداد. كثرة الفتح والإغلاق قد لا تكون مشكلة وظيفية، لكنها تزيد عدد نقاط الفشل وتبرر إبقاء مؤشر الطابور واضحاً.
- `updateCounterSaveState` في الأسطر 420–429 يعطل مجموعة كبيرة من العناصر دفعة واحدة، بما فيها الحقول والكاميرات. هذا آمن، لكنه يجعل السبب غير واضح إن لم تُعرض حالة موحدة للمستخدم.
- `persistCounterDraft` في السطر 431 يحفظ المنتج والرمز والموقع والوحدة والكمية والملاحظة وملف الصورة وFast Mode. حفظ `File` داخل IndexedDB يحتاج اختبار جهاز فعلي، وهو **requires verification** لأن المصدر يثبت المحاولة ولا يثبت قبول كل المتصفحات للملف بعد إعادة فتح التطبيق.
- `restoreCounterDraft` في السطر 432 يعيد عدداً كبيراً من الحقول والحالات. هذه حماية مهمة من الانقطاع، لكنها تعيد أيضاً حقولاً اختيارية قد لا يحتاجها المستخدم في المسار السريع.
- `pauseCounter` و`resumeCounter` في الأسطر 434–435 يوقفان الكاميرا ويحفظان المسودة ويعيدان تحميل الرصيد المتوقع. وجود الإيقاف المحلي منفصلاً عن حالة `count_sessions.status` يجب أن يظهر صراحةً كـ«متوقف على هذا الجهاز» حتى لا يظنه المستخدم إيقافاً للعملية كلها.
- `clearCounterDraft` في السطر 436 يضيف تأكيداً جيداً، لكنه يضيف أيضاً قراراً جديداً في المسار. يجب أن يظل داخل قائمة إجراءات ثانوية لا بجانب حفظ السطر.
- `renderCounterCart` في السطر 544 وRPCs السلة في السطر 593 تجعل السلة paginated ومفيدة، لكن وضعها داخل تبويب التاريخ يمنع الاستفادة اللحظية منها.

#### UX friction

- عند انقطاع الاتصال، يتغير الطابور والمسودة وحالة الحفظ من دوال مختلفة. المستخدم يحتاج معرفة هل السطر لم يحفظ أصلاً أم حفظ محلياً وينتظر المزامنة.
- الإيقاف يحفظ المسودة، ثم الاستئناف يعيد تحميل الرصيد المتوقع ويركز الحقل حسب وجود المنتج. هذا صحيح وظيفياً، لكنه يحتاج رسالة واحدة في شريط الحالة بدل toast منفصل فقط.
- مسح المسودة قد يبدو للمستخدم قريباً من مسح عمليات الطابور بسبب قرب الزر من `queueBarrierState`. يجب إبعاد الإجراء أو تسميته «إلغاء السطر غير المحفوظ».
- السلة تعاد قراءتها بعد كل خطوة عبر `renderCounterCart`، لكن لا يرى المستخدم النتيجة إلا عند فتح تبويب السلة.

#### Gaps vs POS

- POS يجعل «تعليق/استئناف/مسح» أفعالاً مرتبطة مباشرة بالسلة؛ Counter يملكها لكن خارج منطقة السلة. [8]
- POS لا يفرض على المستخدم تفسير طبقتين من local draft وserver queue أثناء البيع؛ Counter يحتاج هذا لأن offline count حقيقي، لكن يجب أن يقدمه في حالة واحدة واضحة.
- POS يعرض cart items تفاعلية ومباشرة؛ Counter يحتاج تحويل ناتج `renderCounterCart` من قائمة عرض إلى بطاقات قابلة للنقر تعيد فتح السطر أو الموقع، إن كان ذلك متوافقاً مع سياسة append-only.

#### Gaps vs desired vision

- لا توجد فجوة تخزين أساسية؛ توجد فجوة عرض: Fast Mode وpause/resume والطابور يجب أن تكون في شريط واحد.
- السلة تحتاج أن تكون مرئية أثناء العد، مع إبقاء التصفح التاريخي في تبويب مستقل.
- لا ينبغي أن يؤدي تبسيط الواجهة إلى حذف `queue` أو `counter_state`؛ هذه آليات بقاء مطلوبة.

### 2.3 Section 3 — queue/sync/presence/today/session navigation، الأسطر الأصلية 601–900

#### Summary

يحتوي القسم على عرض الطابور، المزامنة، heartbeat والحضور، تسمية حالة الجلسة، رسم التبويبات، التنقل بين اليوم والجرد، حفظ المسودة قبل العودة إلى اليوم، وحسابات اليوم الزمنية. [3]

#### Complexity sources

- `syncQueue` في السطر 694 يتحقق من جلسة الخادم ثم يرسل كل عنصر إلى `count_record_entry` أو `count_record_recount_entry` في السطر 715. هذا فصل سليم، لكنه يجعل «حفظاً واحداً» يمر عبر local queue ثم RPC ثم إعادة تحميل history وrecount tasks.
- عند فشل sync، يكتب السطر 720 رسالة الخطأ و`failed_at` إلى الطابور. الحالات الممكنة كثيرة: pending، failed، synced، session closed، member inactive. لا ينبغي عرضها في أماكن مختلفة.
- `touchPresence` في السطر 729 يتحقق من approval key وحالة session والعضو ثم يقرأ العضوية من الخادم. هذا أمان مطلوب، لكنه يزيد احتمالات أن يصبح زر الحفظ معطلاً بسبب حالة لا تظهر للمستخدم إلا في `assignmentHint` أو toast.
- `counterSessionStatusLabel` في السطر 768 يدعم planned وactive وpaused وreview. وجود `localPaused` بالتوازي مع حالة الجلسة يخلق مفهومين لـpause يجب تسميتهما صراحةً.
- `paintCounterTab` و`openCounterTab` في الأسطر 769–798 يديران خمس وجهات، ويوقفان الكاميرا عند مغادرة count. هذا سلوك سليم، لكنه يعني أن الانتقال إلى السلة يوقف أداة المسح ويغير السياق.
- `renderTodaySection` و`renderTodayView` في الأسطر 833–850 يعرضان مجموعات اليوم والمستمرة والمجدولة. هذه واجهة اختيار عملية، وليست واجهة عد. يجب ألا تتداخل بصرياً مع workbench بعد الاختيار.
- `openAssignedSession` و`returnToToday` في الأسطر 890–899 يحفظان المسودة قبل الرجوع. هذا يمنع فقدان البيانات، لكنه يضيف زمن انتظار غير ظاهر إذا كانت IndexedDB بطيئة.

#### UX friction

- الانتقال من اليوم إلى العملية ثم العودة يحفظ المسودة ويعيد رسم الشاشة. إذا كان المستخدم يبدل لمراجعة السلة، فهو يخرج من المسار الأساسي ويستعيده لاحقاً.
- المزامنة الدورية كل 12 ثانية في السطر 1019 من القسم التالي قد تغير مؤشرات الحالة أثناء إدخال المستخدم. ينبغي أن يكون المؤشر غير مزعج ولا يغير focus.
- presence كل 30 ثانية، وvisibilitychange، وonline/offline كلها قد تغير `deviceReady`. دون شريط موحد قد يرى المستخدم رسالة اتصال، ثم رسالة جهاز، ثم رسالة إسناد مختلفة لنفس السبب.
- planned تمنع المسح والكاميرا والحفظ، وهذا صحيح. لكن الحالة يجب أن تكون بطاقة العملية المقفلة في اليوم، لا رسالة تعطيل داخل كل عنصر من workbench.

#### Gaps vs POS

- POS يبدل views مع الحفاظ على cart state المرئي في منطقة ثابتة؛ Counter يبدل tabs ويعيد إدارة الكاميرا والطابور والسلة عبر دوال منفصلة. [8]
- POS يستخدم keyboard shortcuts واضحة لـF2 وF3 وF4 وF9 وEscape في الأسطر 2229–2237؛ Counter لا يعرض اختصارات عملية مماثلة في التدفق الأساسي. [8]
- POS يضع feedback التشغيل في header/cart؛ Counter يوزعه بين Today وworkbench وtoast وaccount.

#### Gaps vs desired vision

- المطلوب «one flow» لا يعني حذف شاشة اليوم؛ يعني أن اليوم يكون بوابة اختيار فقط، وبعد فتح العملية تصبح شاشة العد مستقلة ومباشرة.
- المطلوب أن يرى العداد عملية وموقعه فقط. الكود يحمّل الإسنادات من `count_assignments` ويستخدم scope، لكن الواجهة ما زالت تعرض مفاهيم المشروع والعضوية والإحصاءات العامة أكثر مما يلزم.
- المطلوب pause/resume في شريط الحالة. الدوال موجودة، لكن placement في Section 2/1 وليس في حالة تشغيل موحدة.

### 2.4 Section 4 — boot، العضويات، العمليات، المواقع، shelf camera، الأسطر الأصلية 901–1200

#### Summary

يحتوي القسم على تحميل العمليات المسندة، اختيار العضوية والعملية، boot، رسم التنقل بالمواقع، تحميل scope والمواقع، وإدارة صورة الرف ورفعها إلى Storage وتسجيلها في `count_shelf_images`. [4]

#### Complexity sources

- `loadAssignedSessionsForCurrentMember` في الأسطر 914–924 يقرأ assignments ثم sessions ويحمّل حقول الجدولة والمنطقة الزمنية والفرع. هذا يعكس منطقاً صحيحاً، لكنه يخلق مرحلتين من البيانات قبل أن يرى المستخدم بطاقات اليوم.
- `renderOperationSwitcher` في السطر 929 يبقى موجوداً، بينما `operationSwitchWrap` مخفي في markup السطر 157. وجود select مخفي بعد إضافة Today cards هو duplicate navigation logic.
- `activateAssignedSession` في السطر 934 يصفر عدداً كبيراً من caches والحالات قبل التفعيل. هذا ضروري لعزل العمليات، لكنه يوضح أن الشاشة الواحدة تحمل حالات متعددة يجب فصلها في controller واحد.
- `activateMembership` في السطر 955 يعيد رسم switcher ويشترك في realtime ويحفظ المسودة. الجمع بين membership وsession switch في مسار واحد يزيد صعوبة التتبع.
- `boot` في السطر 982 ينسق auth، العضوية، العملية، queue، presence، الاشتراك، والتوقيتات. هذه نقطة تعقيد مركزية ويجب ألا تستقبل UX changes كبيرة قبل الحفاظ على عقودها.
- `loadLocations` في السطر 1025 يحاول assignment scope أولاً، ثم يطبق fail-closed في السطر 1029 تقريباً. هذا قرار أمان صحيح.
- تحميل المواقع في الأسطر 1034–1042 يدعم pagination وبناء hierarchy، ثم يحفظ location في المسودة. هذا يثبت أن schema الحالي يدعم التنقل الهرمي دون الحاجة إلى جدول جديد في هذه المهمة.
- `shelfCameraContext`, `updateShelfCameraAvailability`, `handleShelfImageSelection`, و`uploadShelfImage` في الأسطر 1054–1134 تضيف دورة مستقلة لالتقاط الصورة والتحقق والرفع والتنظيف عند الفشل. هذه ليست جزءاً من العد السريع ويجب إبقاؤها في action ثانوي.

#### UX friction

- اختيار العملية قد يحدث من Today card أو select مخفي أو realtime callback. وجود أكثر من مصدر يجعل سلوك `selected operation` أقل قابلية للتنبؤ.
- location scope قد يعرض رسالة «لا يوجد إسناد نشط» ويعطل الحفظ، بينما قد تكون المشكلة في RPC أو اتصال. الرسالة الحالية صحيحة أمنياً لكنها تحتاج الحالة الموحدة لتمييز `permission`, `offline`, و`empty scope`.
- صورة الرف تعطل أزرار الكاميرا والمشروع والموقع أثناء الرفع في السطر 1105 تقريباً. هذا يمنع تناقض السياق، لكنه يحتاج progress واضحاً لا مجرد status text.
- بعد تحديد الموقع، يمكن للمستخدم تغيير الموقع من breadcrumb/chips أو scan. يجب أن يكون التغيير قبل اختيار الصنف واضحاً، وبعد اختيار الصنف يحتاج تأكيداً يمنع نقل السطر إلى موقع آخر بالخطأ.

#### Gaps vs POS

- POS لا يملك مفهوم assignment scope، ولذلك لا ينبغي نسخ بساطته الأمنية. لكن يمكن نسخ وضع «اختيار سياق التشغيل أولاً ثم بقاءه ثابتاً» من دورة POS/branch.
- POS يعرض switching view واضحاً؛ Counter لديه operation switcher مخفي وToday cards. المطلوب إزالة المسار المخفي بعد التأكد من عدم وجود compatibility dependency.
- POS يعرض scanner داخل hero؛ Counter يملك كاميرا موقع فعلية، لكن موقعها الحالي قبل barcode يجعل hero أقل وضوحاً.

#### Gaps vs desired vision

- automatic location resolution موجود عبر `findLocation`، وكاميرا الموقع موجودة عبر `locationCameraBtn` و`cameraTarget`. الفجوة هي أن UX لا يعرضهما كخطوة واحدة مختصرة.
- counter sees only assigned operation/location يتحقق في البيانات وحارس scope، لكن يجب ألا تعرض الواجهة project switch أو operation select إذا لم تكن هناك حاجة فعلية.
- shelf camera موجودة ومحمية، ولا ينبغي دمجها في Fast Mode.

### 2.5 Section 5 — الوحدات، تحويل الكميات، location/product search/save، الأسطر الأصلية 1201–1500

#### Summary

يحتوي القسم على تعريف وحدات الصنف وتحويل الكمية، اختيار الموقع، البحث النصي، حل الباركود، تفعيل المنتج، فحص فرق الكمية، وحفظ العد. [5]

#### Complexity sources

- `counterUnitRows` في السطر 1203 يبني الوحدة الأساسية والوحدات البديلة من `product.units` ويضيف باركود كل وحدة. هذا يدعم الواقع التشغيلي، لكنه يحتاج عرضاً مختصراً لا شرح تحويل دائم.
- `counterQuantityToBaseUnit` في السطر 1213 يحول الكمية إلى base unit، بينما `counterExpectedQuantityInSelectedUnit` في السطر 1246 يحول الرصيد المتوقع للعرض. وجود التحويل في أكثر من نقطة يستحق توحيداً داخلياً في utility واحدة مع اختبار عقدي.
- `updateCounterUnitHint` في السطر 1239 يعرض صيغة التحويل والباركود. هذه معلومة مفيدة عند اختلاف الوحدة، لكنها لا يجب أن تظهر في Fast Mode عندما تكون الوحدة محسومة من الباركود.
- `counterDiscrepancyExceedsThreshold` و`confirmCounterDiscrepancy` في الأسطر 1257–1290 يضيفان modal وقراراً إضافياً عند فرق كبير. هذا ضروري لضمان الجودة، لكنه يجب أن يأتي بعد Enter مباشرة دون إعادة المستخدم إلى حقول أخرى.
- `applyCounterLocation` في السطر 1291 و`findLocation` في السطر 1312 يعالجان اختيار الموقع بالID والكود. وجودهما طبيعي، لكن يجب أن يكون لهما output state واحد.
- `counterSearchTokens`, `buildCounterSearchTsQuery`, `normalizeCounterSearchText`, و`rankCounterSearchProducts` في الأسطر 1321–1345 تبني بحثاً ذكياً بالاسم وSKU والباركود. هذا أقوى من lookup البسيط لكنه يضيف مساراً غير ضروري إذا كان المستخدم يستخدم scanner ويحتاج نتيجة دقيقة فقط.
- `runCounterSmartSearch` في السطر 1376 يقرأ `count_products` مع `search_text`/الحقول المحددة ويعرض حتى 20 نتيجة. يجب أن يظل اقتراحاً صريحاً لا اختياراً تلقائياً عند الغموض.
- `activateCounterProduct` في السطر 1422 يملأ product، metadata، الوحدة، ويركز الكمية في Fast Mode أو barcode بدونه. هذه نقطة ممتازة لتجميع المسار في state machine واحدة.
- `findProduct` في السطر 1445 يحل أولاً barcode الأساسي، ثم SKU، ثم `units` عبر `contains`. هذا يحقق item/unit barcode resolution، لكنه ينفذ عدة استعلامات متتابعة وقد يطيل استجابة الكاميرا على اتصال ضعيف.
- في السطر 1459، إذا كان الكود يطابق الوحدة الحالية، يرفع الكمية بواحد ويحفظ المسودة ويرسم السلة. هذا سلوك Fast Mode جيد لكنه مخفي عن المستخدم إذا لم يفعّل checkbox.
- `saveCount` في السطر 1493 يجمع صلاحية session/member/device، location، file، precision، والكمية قبل الإرسال. هذا مركز أمان مهم يجب الحفاظ عليه عند إعادة بناء الواجهة.

#### UX friction

- المستخدم الذي يمسح unit barcode قد يرى اختيار وحدة أو رسالة تعارض إذا كان السطر الحالي بوحدة مختلفة. الرسالة في الأسطر 1454–1459 صحيحة، لكنها تظهر بعد بدء السطر وقد تبدو كفشل scanner.
- البحث النصي بالاسم يعرض اقتراحات؛ barcode الدقيق يمر عبر عدة lookups. يجب إظهار حالة `جارٍ التحقق` قصيرة حتى لا يكرر المستخدم المسح.
- الرصيد المتوقع وفرق الكمية يضيفان قراراً قبل الحفظ. ينبغي ألا يظهر الرصيد المتوقع كأنه quantity مطلوب، بل كمرجع صغير داخل بطاقة المنتج.
- `saveCount` يتحقق من deviceReady وmember/session مرة أخرى رغم تعطيل UI. هذا صحيح دفاعياً، لكنه يستوجب status reason موحداً عند الرفض.
- after save يجب إعادة focus تلقائياً إلى barcode أو quantity حسب Fast Mode. منطق focus موجود في `activateCounterProduct` وresume، لكن يجب ربطه بنتيجة الحفظ بوضوح في handler نهاية `saveCount`.

#### Gaps vs POS

- POS `_handleBarcode` في الأسطر 2216–2227 يبحث في cache المحلي ثم يضيف للسلة أو يحول الرمز إلى بحث، وهو سريع، بينما Counter يعتمد على استعلامات Supabase مرتبة للباركود الأساسي وSKU والوحدة. لا ينبغي نسخ cache POS قبل قياس ذاكرة/تحديث الكتالوج؛ المطلوب نسخ أولوية exact match فقط. [8]
- POS يدعم إضافة item إلى cart مباشرة بعد scan، بينما Counter يحتاج location وunit وquantity وaudit controls. يمكن جعل exact item match يملأ البطاقة ويضع focus على quantity، لا إضافة كمية صامتة إلا في unit-scan المتكرر.
- POS يعرض نتيجة «صنف غير معروف» داخل toast ويترك البحث؛ Counter لديه رسائل أكثر تفصيلاً. يجب توحيدها في منطقة status دون إخفاء الخطأ.

#### Gaps vs desired vision

- automatic item/unit/location resolution موجود جزئياً وكاميرا الموقع موجودة. المطلوب توحيد resolver contract، لا إنشاء وظائف جديدة من الصفر.
- Fast Mode موجود في المسودة والـevent handlers، لكن يحتاج مساراً واحداً صريحاً: barcode → exact resolve → quantity → Enter → save → focus barcode.
- location-first موجود عبر guard السطر 1450 تقريباً الذي يمنع product lookup دون location، لكنه يظل موزعاً بين حقلين؛ الواجهة يجب أن تعرض location context ثابتاً بعد الاختيار.

### 2.6 Section 6 — العمليات المكتملة، التاريخ، الحساب، realtime، camera runtime، الأسطر الأصلية 1501–1800

#### Summary

يحتوي القسم على العمليات المكتملة ونتائجها، حساب المستخدم، تاريخ العد، cart pagination/totals، broadcasts الخاصة بالعضو، ومنظومة الكاميرا مع BarcodeDetector وZXing fallback. [6]

#### Complexity sources

- `loadCompletedOperations` في السطر 1511 و`hydrateCompletedResultDetails` في السطر 1525 يعيدان تحميل sessions/products/images/locations لعرض تاريخي. هذا مفيد للمراجعة، لكنه ليس جزءاً من تشغيل العداد ويجب عزله عن boot ومسار scan.
- `renderCompletedResults` و`loadCompletedResultsPage` في الأسطر 1556–1597 يعرضان نتائج append-only مع pagination. لا ينبغي جعل هذه البنية مرئية أثناء العد الأساسي.
- `renderCounterAccount` في السطر 1603 يعرض profile والجهاز وآخر sync والطابور والعملية. هذه بيانات جيدة في Account، لكنها لا ينبغي أن تتكرر في header وstatus bar.
- `openCompletedWorkspace` و`loadHistory` في الأسطر 1617–1633 يضيفان طريقاً آخر لمشاهدة النتائج بجانب cart. ينبغي تعريف الفرق: السلة الحالية للعمليات الأخيرة، والتاريخ للقراءة والتصفية.
- `handleMemberBroadcast` في السطر 1660 يرد على revoke/pending/active ويغير `deviceReady`. هذا أمان realtime مهم، لكنه يحتاج حالة واحدة لا toast متتابع.
- `subscribe` في السطر 1697 يربط channel خاصاً بالعضو. هذا يثبت وجود live assignment control، لكنه يزيد حالات تغيير السياق أثناء العمل.
- متغيرات الكاميرا في السطر 1698 كثيرة: `scanning`, `lastCameraCode`, `lastCameraSeen`, `cameraStarting`, `cameraAttemptId`, `cameraScanErrors`, `cameraLookupBusy`. هي حراسة تقنية سليمة، لكن UX يجب ألا يعرض أكثر من حالة واحدة.
- `toggleCameraFor` في السطر 1707 يبدل بين هدف الصنف والموقع، و`handleCameraCode` في السطر 1728 يوجه الرمز إلى `findLocation` أو `findProduct` حسب `cameraTarget`. هذه أفضل نقطة معمارية لتوحيد barcode resolver.
- `cameraStart` في السطر 1738 يحرس session/status/secure context/mediaDevices ويجرب BarcodeDetector ثم ZXing. هذا ليس gap capability؛ أي تغيير يجب أن يحافظ على fallback والتوقف الآمن.
- `scanFrame` في السطر 1788 و`cameraStop` في السطر 1795 يمنعان النتائج المتأخرة ويوقفان tracks. لا تعِد بناءهما لتغيير الشكل فقط.

#### UX friction

- camera status مستقل عن sync/session/assignment. عند رفض camera بسبب جلسة غير نشطة في السطر 1739، يجب أن يظهر السبب في الشريط الموحد لا كحالة كاميرا فقط.
- عند وصول broadcast بإبطال الجهاز، قد يتوقف الحفظ والكاميرا بينما يبقى المنتج والكمية على الشاشة. الواجهة تحتاج حالة `محفوظ محلياً/موقوف` واضحة مع منع أي إرسال.
- العمليات المكتملة والنتائج التاريخية يمكن أن تحمل صوراً وبيانات كثيرة. يجب عدم تحميلها في نفس initial path الذي يحتاجه العداد.
- pagination للسلة مرتبة حسب `location_order_key`, `counted_at`, `id` في RPCs الأسطر 1582–1584، وهذا يحقق الترتيب المطلوب جزئياً، لكن البطاقات يجب أن تكون قابلة للتفاعل لا مجرد نص.

#### Gaps vs POS

- POS يملك modal scanner بسيطاً في الأسطر 2187–2213، بينما Counter يملك runtime أقوى يدعم هدفين وfallback. لا ينبغي استبدال Counter بمودال POS؛ ينبغي فقط جعل preview والحالة ضمن hero واحد. [8]
- POS يعرض idle logout بعد 3 دقائق وhidden logout بعد 15 ثانية في الأسطر 2242–2297. Counter لا يثبت في الأقسام المقروءة نفس سياسة logout؛ لا تضفها دون متطلب أمني صريح، لأن هذا قد يفقد مسودة إن لم تحفظ قبل الخروج.
- POS يضع invoices/returns/treasury في views تشغيلية، أما Counter فيفصل completed/history/account. المقارنة هنا تنظيمية فقط، وليست دعوة لإضافة POS functions.

#### Gaps vs desired vision

- camera for location موجودة بالفعل. الفجوة هي label/status/placement، لا دعم API.
- interactive side cart يحتاج إعادة عرض محتوى `counterCartItems` في rail مرئي داخل `counter-layout` مع الحفاظ على RPC pagination.
- status unification غير مكتمل؛ المتغيرات والحالات موجودة لكن لا توجد دالة واحدة تجمعها في status bar.

### 2.7 Section 7 — event handlers، online/offline، initialization، الأسطر الأصلية 1801–1821

#### Summary

يربط القسم عناصر DOM بالدوال، ويربط Enter والـFast Mode والكمية والمسودة، ويعالج visibility/pagehide/online/offline، ويثبت bottom navigation. [7]

#### Complexity sources

- السطر 1813 يربط في سطر واحد `findProduct`, `findLocation`, Enter للموقع، change للموقع، change لـFast Mode، input للكمية، وhandlers أخرى. هذا يقلل عدد الأسطر لكنه يصعب اختبار ترتيب الأحداث وتشخيص الفشل.
- نفس السطر يحفظ المسودة مع كل input في quantity ومع change في location/Fast Mode. هذا مناسب للاستمرارية، لكنه قد يسبب كتابات متكررة إلى IndexedDB أثناء ضغط المستخدم على +/−.
- السطر 1814 يربط visibilitychange بـcameraStop وtouchPresence وqueueCount، وonline بتغيير `syncState` و`update...`. جمع lifecycle والاتصال والحضور والمزامنة في callback واحد يجعل أي خطأ يؤثر على أكثر من حالة.
- السطر 1815 يربط bottom navigation مرة أخرى، بينما Section 3 يحتوي منطق الرسم والتنقل. يجب وجود binder واحد فقط.
- initialization العام يجعل ترتيب تحميل الدوال والـDOM والـsession حساساً. أي إعادة ترتيب للواجهة يجب أن تحافظ على IDs الحالية أو تحدث العقود والاختبارات معاً.

#### UX friction

- Enter في حقل الكمية قد ينفذ الحفظ أو يغير التركيز حسب Fast Mode، لكن لا يظهر في markup اختصار واضح للمستخدم.
- online event يكتب نص اتصال مباشر، بينما offline/queue/sync لها حالات أخرى. هذه نقطة مباشرة لتطبيق `renderCounterStatus`.
- visibilitychange قد يوقف الكاميرا ويغير presence في اللحظة نفسها. يجب أن تعرض الواجهة «الكاميرا أوقفت عند مغادرة التطبيق» كسبب مؤقت لا كفشل دائم.
- event handlers الكثيفة ترفع خطر double binding عند إعادة boot أو تبديل membership. يجب أن يكون binding idempotent.

#### Gaps vs POS

- POS يملك hotkeys مركزية في `handleHotkeys`، بينما Counter يعتمد على listeners موزعة. [8]
- POS يجعل scanner action في زر واحد، بينما Counter يملك target camera مع زرين. هذا ضروري لأن الموقع والصنف مختلفان، لكنهما يحتاجان مظهراً موحداً.
- POS يعرض feedback بعد scan داخل cart/header؛ Counter يحتاج ربط event result بالـstatus bar.

#### Gaps vs desired vision

- المطلوب one flow يتطلب نقل منطق Enter وFast Mode وsave-next إلى controller واحد.
- المطلوب status bar موحد يتطلب استبدال الكتابة المباشرة إلى `syncState` و`cameraStatus` و`assignmentHint` بواجهة render مشتركة، مع بقاء ARIA live.
- المطلوب location-first يتطلب تركيزاً آلياً واضحاً: إذا لم يوجد location، focus locationBarcode؛ إذا وجد location ولم يوجد product، focus barcode؛ بعد product، focus quantity عند Fast Mode.

## 3. Cross-section analysis

### 3.1 Data flow: barcode to database save

المسار الفعلي المثبت في الكود هو التالي:

1. يختار المستخدم عملية مسندة من Today عبر `openAssignedSession`، ثم يحمّل `loadLocations` ويطبق assignment scope. العملية والموقع لا يفتحان العد إلا بعد session/member/device guards. [3] [4]
2. يحدد المستخدم الموقع عبر إدخال `locationBarcode`, زر `findLocation`, كاميرا `locationCameraBtn`, أو chips في `renderLocationNavigation`. `handleCameraCode` يوجه الرمز إلى `findLocation` عندما تكون `cameraTarget === 'location'`. [1] [5] [6]
3. `findLocation` يطابق الكود ضمن المواقع المسموح بها ويستدعي `applyCounterLocation`. ثم يحفظ location في المسودة ويعيد تحميل expected balance ويرسم cart. [5]
4. يقرأ المستخدم barcode أو SKU أو الاسم، أو تصل قيمة من كاميرا الصنف. `findProduct` ينفذ exact barcode lookup، ثم SKU، ثم `contains('units',[{barcode:code}])` للوحدة البديلة. البحث النصي المؤجل يستخدم `count_products` وحقول البحث ويطلب اختياراً صريحاً عند تعدد النتائج. [5]
5. `counterUnitByBarcode` و`counterUnitRows` يحددان الوحدة الأساسية أو البديلة وعامل التحويل. `activateCounterProduct` يملأ بطاقة المنتج والوحدة ويضع focus على quantity في Fast Mode. [5]
6. يغير المستخدم quantity أو يستخدم +/−. listener الكمية يحفظ draft ويرسم cart. في unit barcode المتكرر، يرفع الكمية بواحد ويحفظ المسودة مباشرة في السطر 1459 تقريباً. [5] [7]
7. عند `saveCount`, يتحقق الكود من product/session/local pause/session status/member status/device readiness، ويقرأ location/unit/quantity/evidence والـprecision. إذا كان هناك فرق كبير، يمر عبر `confirmCounterDiscrepancy`. [5]
8. النتيجة لا تذهب بالضرورة إلى الخادم فوراً. `queuePut` يخزن حدثاً في IndexedDB store `queue`, ثم `syncQueue` يتحقق من session ويستدعي `count_record_entry` أو `count_record_recount_entry`. [2] [3]
9. عند نجاح RPC، يحذف `queueDelete`, يحدث queue count، ويكتب وقت آخر sync في localStorage، ثم يعيد تحميل history وrecount tasks. عند الفشل يبقى الحدث مع `sync_error` و`failed_at` ليعاد لاحقاً. [3]
10. السلة والنتائج تقرأ عبر `count_get_counter_cart_page` و`count_get_counter_cart_totals` بترتيب الموقع/وقت العد/المعرف، بينما التاريخ وcompleted views تقرأ `count_entries` وبيانات products/locations والصور. [2] [6]

**الحكم:** السلسلة مكتملة وظيفياً. نقطة التحسين ليست إضافة مرحلة حفظ جديدة، بل تقليل عدد التحولات البصرية بين الخطوات 2–7 وإظهار نتيجة الخطوة 8 في شريط واحد.

### 3.2 State management and offline survival

- **Auth/session state:** Supabase client يستخدم `persistSession`, `autoRefreshToken`, و`detectSessionInUrl` في القسم 1. حالة الجلسة التشغيلية تأتي من `count_sessions`; العضوية من `count_members`/membership RPC؛ والجهاز من approval key وpresence. [1] [3] [4]
- **Local draft:** IndexedDB `countflow-offline-v1`, store `counter_state`, key مشتق من project/member/device/session حسب `counterStateKey()`. يحفظ product وlocation وunit وquantity وnote وfile وFast Mode وpaused. [2]
- **Offline queue:** IndexedDB store `queue`, key `client_event_id`. كل حدث يحوي بيانات الحفظ وحالة sync/error، ويظل محلياً حتى نجاح RPC. [2] [3]
- **Small metadata:** localStorage يحفظ device identity، device approval، ووقت آخر sync الناجح. هذه ليست بديلاً عن queue أو draft. [2] [3] [6]
- **Server state:** RPCs `count_record_entry` و`count_record_recount_entry` تسجل append-only entries، وحالة session/assignment يقرؤها التطبيق ويستقبل تحديثاتها عبر realtime. [3] [6]
- **Camera state:** runtime memory فقط، ويُوقف عند visibilitychange أو مغادرة الصفحة أو تغيير tab. لا يجب حفظ stream في IndexedDB. [6] [7]

**فجوة الإدارة:** توجد ثلاث حالات يجب عدم خلطها: `draft` لم يُسجل، `queued` سُجل محلياً وينتظر الخادم، و`committed` أكدته RPC. الشريط الموحد يجب أن يعرض واحدة منها مع connection/session/device context، لا ثلاث رسائل متنافسة.

### 3.3 Duplicate logic

- **Operation selection:** Today cards في Section 3، و`renderOperationSwitcher`/select في Section 4، و`activateAssignedSession` في Section 4. التوصية: اجعل Today المصدر المرئي الوحيد، وأبقِ `activateAssignedSession` كـservice/controller، واحذف select بعد التأكد من عدم وجود test أو external hook يعتمد عليه. [3] [4]
- **Location selection:** scan/find/apply في Section 5، camera routing في Section 6، navigation chips في Section 4، hidden select في Section 1. التوصية: API داخلي واحد `resolveLocation(code|id|camera)` يعيد `{location, source, error}`، وتستدعيه كل الواجهات. [1] [4] [5] [6]
- **Product/unit resolution:** exact barcode وSKU وunit barcode داخل `findProduct`، smart search في `runCounterSmartSearch`, unit mapping في `counterUnitByBarcode`, camera routing في `handleCameraCode`. التوصية: resolver واحد بترتيب exact item → exact SKU → exact unit → text search fallback، مع مصدر النتيجة. [5] [6]
- **Status rendering:** `syncState`, `cameraStatus`, `locationScanState`, `productSearchStatus`, `assignmentHint`, `queueBarrierState`, `counterPausedNote`, account values. التوصية: state model موحد مع adapters للحقول القديمة خلال migration الواجهة. [1] [5] [6] [7]
- **Cart/history:** `renderCounterCart` و`renderCounterResults` وcompleted results كلها تعرض entries بدرجات مختلفة. التوصية: component data model واحد، مع modes `live-cart`, `history`, `completed-readonly`. لا تكرر query أو formatting في كل view. [2] [6]
- **Pause:** session status labels في Section 3 وlocal `pauseCounter/resumeCounter` في Section 2. التوصية: لا تدمج الحالتين في enum واحد؛ اعرض `جلسة العملية` و`هذا الجهاز` داخل status model نفسه بوضوح. [2] [3]

### 3.4 Missing logic

- **Missing UI composition:** لا ينقص resolver أو camera capability؛ ينقص composition يجعل location context ثابتاً، barcode hero، quantity focus، save-next، وcart مرئيين في شاشة واحدة.
- **Missing unified status function:** لا توجد دالة ظاهرة في الأقسام المقروءة تجمع connection + sync + session + device + local pause. أضف `renderCounterStatus(state)` مع `aria-live="polite"`، واترك handlers الحالية تحدث state فقط.
- **Missing explicit Fast Mode controller:** يوجد checkbox وlisteners ومنطق focus، لكن لا يوجد contract مركزي لـ`onEnter`. أضف `handleFastModeEnter()` يميز barcode، quantity، وconfirm discrepancy.
- **Missing interactive cart action contract:** توجد pagination وترتيب server-side، لكن لا يثبت المصدر وجود click action يعيد المستخدم إلى موقع/صنف محفوظ. أضف action فقط إذا كانت سياسة append-only تسمح بإعادة فتح العرض دون تعديل entry.
- **Missing offline catalog policy:** لا يوجد دليل أن catalog كامل مخزن محلياً. البحث الحالي عند الطلب. لا تضف catalog cache قبل قياس حجم 90,000+ item و freshness وRLS؛ هذه النقطة **requires verification** عبر اختبار device/network وقياس الذاكرة.
- **Missing unit/location schema proof:** الكود يتوقع `count_locations.code` و`count_products.units[].barcode`. وجود الاستعلام لا يثبت قيود uniqueness أو تغطية كل السجلات. يلزم catalog audit read-only قبل أي migration.

### 3.5 Dead code and dormant paths

- `operationSwitchWrap` و`operationSwitch` في Section 1، مع `renderOperationSwitcher` في Section 4، هما مسار محتمل خامل لأن wrapper مخفي. صنّفهما **DORMANT / CODE VERIFIED** وليس dead نهائياً حتى يفحص test inventory والـDOM consumers.
- hidden `location` select في product panel، السطر 223 تقريباً، يبدو hook legacy بعد اعتماد `locationBarcode` و`applyCounterLocation`. صنّفه **DORMANT CANDIDATE**؛ احذفه فقط بعد grep كامل في source/tests والتأكد من عدم استخدامه في form serialization.
- CSS gamification classes في Section 1 موجودة. لا يصح وصفها بأنها dead runtime code دون إثبات غياب markup وselectors في الأقسام الأخرى. صنّفها **CSS DORMANT CANDIDATE**. [1]
- `fastMode` ليس dead؛ يُحفظ ويُقرأ ويؤثر في focus. المشكلة placement لا الاستخدام. [2] [7]
- shelf camera ليس dead؛ له selection/upload/storage record وحراس context. لا تحذفه من أجل التبسيط. [1] [4]
- completed/history/account ليست dead؛ هي وجهات bottom navigation مستخدمة. المطلوب فصلها عن live scan لا حذفها. [1] [6]

## 4. The complete solution

### 4.1 Ideal screen layout — text wireframe

```text
┌──────────────────────────────────────────────────────────────┐
│ CountFlow Counter                         [● متصل] [⏸ إيقاف] │
│ عملية: {assigned session}  ·  الموقع: {active location}       │
│ الحالة: محفوظ محلياً / بانتظار المزامنة / متصل               │
├──────────────────────────────────────────────────────────────┤
│ LOCATION CONTEXT                                              │
│ [موقع نشط: A-01 / رف 03] [تغيير] [📷]                         │
├──────────────────────────────────────────────────────────────┤
│ HERO SCAN                                                     │
│ [📷]  امسح باركود الصنف أو اكتب SKU/الاسم       [بحث]         │
│ نتيجة محددة: {name} · {sku} · الوحدة: {unit}                  │
├──────────────────────────────────────────────────────────────┤
│ COUNT                                                        │
│ الوحدة [حبة ▼]     الكمية [ 1.00 ]  [−] [+]                   │
│ [Fast Mode: ON]       Enter = حفظ والانتقال للصنف التالي      │
│                                                              │
│ [تسجيل الكمية ومتابعة الصنف التالي]                           │
├───────────────────────────────────────┬──────────────────────┤
│ اختياري: [ملاحظة] [صورة دليل العد]   │ LIVE CART            │
│ يفتح من زر «المزيد» فقط              │ A-01 · رف 03          │
│                                       │ صنف 1 · 2 حبة        │
│                                       │ صنف 2 · 1 كرتون      │
│                                       │ [تحميل الأقدم]        │
├───────────────────────────────────────┴──────────────────────┤
│ [اليوم] [الجرد] [السلة] [المكتملة] [حسابي]                    │
└──────────────────────────────────────────────────────────────┘
```

التغيير الجوهري هو أن `todayView` يظل بوابة قبل الدخول، ثم يختفي عند فتح العملية. داخل `counterWorkbench` لا يظهر اسم مشروع أو إحصاء عام أو select تشغيل ثانٍ. يبقى اسم العملية والموقع في header ثابتاً، ويصبح barcode هو العنصر الأكبر، وتظهر السلة في rail أو bottom sheet حسب عرض الجهاز. هذه التوصية مرتبطة بالـDOM في الأسطر 157–223 وبـ`openCounterTab` في Section 3. [1] [3]

### 4.2 Barcode resolution logic — pseudocode

```text
resolveScan(code, target, context):
    require context.session.status == 'active'
    require context.member.status == 'active'
    require context.deviceReady == true

    normalized = normalize(code)

    if target == 'location' or explicitLocationScan:
        location = find allowed count_locations by:
            project_id = context.projectId
            id/code = normalized
            assignment scope contains location.id
        if exactly one location:
            applyCounterLocation(location.id)
            renderStatus('location', 'resolved')
            focus barcode input
        else if none:
            renderStatus('location', 'not_found')
        else:
            renderStatus('location', 'ambiguous')
        return

    product = find count_products where:
        project_id = context.projectId
        is_active = true
        barcode = normalized
    if exactly one product:
        unit = base unit
        activateCounterProduct(product, unit)
        focus quantity if fastMode else quantity/product confirmation
        return

    product = find count_products where:
        project_id = context.projectId
        is_active = true
        sku = normalized
    if exactly one product:
        activateCounterProduct(product, base unit)
        return

    candidates = find count_products where:
        project_id = context.projectId
        is_active = true
        units contains { barcode: normalized }
    if exactly one candidate:
        unit = counterUnitByBarcode(candidate, normalized)
        if unit is valid:
            activateCounterProduct(candidate, unit)
            if the current line has the same unit:
                increment quantity by 1
            else:
                focus quantity and ask for confirmation
            return

    candidates = smart text search by name/SKU/barcode
    if exactly one high-confidence result:
        show result and require explicit selection unless exact match policy permits
    else if multiple:
        render selectable suggestions, never auto-select
    else:
        renderStatus('product', 'not_found')
```

هذا pseudocode يعكس الترتيب الموجود في `findProduct` و`counterUnitByBarcode` و`handleCameraCode` ولا يفترض RPC جديداً. بالنسبة لجدول الموقع، الكود الحالي يستخدم `count_locations` وحقول `id,name,code,location_type,parent_id,sort_order`; بالنسبة للصنف يستخدم `count_products` و`barcode,sku,units`. **DATABASE VERIFIED جزئياً:** هذه الأعمدة مستعملة في المصدر. **requires verification:** uniqueness، نوع `units` الفعلي، وسياسات RLS، ويجب التحقق منها بقراءة `information_schema.columns`, `pg_indexes`, وRPC definitions على `rawaea-staging` دون DML. [4] [5] [6]

### 4.3 Status bar unification

أنشئ state model واحداً:

```js
const counterStatus = {
  connection: 'online',       // online | offline | reconnecting
  sync: 'synced',             // synced | pending | failed | syncing
  session: 'active',          // planned | active | paused | review | none
  device: 'ready',            // ready | pending | revoked | unknown
  draft: 'none',              // none | editing | paused
  message: ''
};

function renderCounterStatus(next) {
  Object.assign(counterStatus, next);
  const label = deriveStatusLabel(counterStatus);
  const bar = document.getElementById('counterStatusBar');
  if (!bar) return;
  bar.dataset.state = label.state;
  bar.textContent = label.text;
  bar.setAttribute('aria-label', label.accessibleText);
}
```

قواعد الأولوية المقترحة:

1. `device revoked/pending` قبل كل شيء، لأن الحفظ ممنوع.
2. `session planned/none` بعده، لأن العمل لم يبدأ.
3. `offline + pending queue` يظهر «محفوظ على الجهاز، بانتظار الاتصال» ولا يظهر كفشل.
4. `sync failed` يظهر عدد العناصر الفاشلة مع زر «إعادة المحاولة» داخل drawer، لا داخل hero.
5. `localPaused` يظهر «متوقف على هذا الجهاز» وزر استئناف.
6. الحالة الطبيعية تظهر «متصل · جاهز للعد».

المصادر الحالية التي يجب أن تحدث هذا النموذج بدلاً من الكتابة المباشرة هي `touchPresence`, `syncQueue`, `cameraStart/cameraStop`, online/offline handlers في Section 7، و`pauseCounter/resumeCounter`. لا تحذف `cameraStatus` فوراً؛ اجعله compatibility output إلى أن تثبت الاختبارات أن status bar يغطيه. [2] [3] [6] [7]

### 4.4 Tab simplification

- **Keep:** `today`, `count`, `history/cart`, `completed`, `account`. هذه هي الوجهات الخمس المثبتة في markup الأسطر 276–282 والدستور يقرر عدم إضافة وجهات جديدة. [1] [9]
- **Today:** بوابة اختيار العملية فقط. لا تعرض أدوات العد ولا تكرر operation switcher.
- **Count:** الشاشة الأساسية بكل عناصر `scan → quantity → save`; لا تعرض فيها قائمة تاريخ منفصلة.
- **Cart:** سلة حية وتاريخ قريب، مع بطاقات تفاعلية للقراءة وإعادة التركيز على context فقط. لا تسمح بتعديل entry append-only.
- **Completed:** قراءة النتائج المغلقة فقط.
- **Account:** الجهاز، العضوية، الاتصال، آخر sync، pending queue، وتثبيت التطبيق.
- **Achievements/gamification:** لا مكان لها في المسار التشغيلي. إن ثبت وجود runtime فعلي، انقلها إلى Account كقسم مطوي، أو أزلها بعد موافقة المنتج. CSS وحده لا يكفي للحذف. [1]
- **Recounts:** أبقها داخل Count كـ`details` ثانوي كما في السطر 231، لكنها لا تظهر في Fast Mode إلا عند وجود مهام.

### 4.5 Fast Mode

Fast Mode يجب أن يتحول من checkbox ثانوي في السطر 224 إلى toggle صغير في status bar، مع بقاء `fastMode` في `counter_state`.

التدفق:

1. إذا لم يوجد موقع: focus `locationBarcode` ولا يسمح ببحث الصنف.
2. إذا وجد الموقع ولم يوجد product: focus `barcode`.
3. بعد exact product/unit match: focus `quantity`, select all current value، واعرض unit فقط إذا كانت غير أساسية.
4. Enter في quantity يستدعي `saveCount`.
5. بعد نجاح queuePut أو commit: يفرغ product/quantity/note/evidence فقط، يحافظ على location، ويركز barcode.
6. إذا كان offline: يعرض «تم الحفظ على الجهاز» ويستمر دون modal.
7. إذا تجاوز الفرق threshold: يفتح confirm واحداً، وبعد التأكيد يكمل نفس save flow.
8. إذا كان barcode unit لنفس المنتج والوحدة الحالية: يزيد quantity بواحد كما يفعل الكود الحالي في السطر 1459 تقريباً.

لا تجعل Fast Mode يتجاوز `saveCount` guards أو RLS أو discrepancy confirmation. السرعة هنا تقليل النقرات، لا تخفيف التحقق. [5]

### 4.6 Location camera

القدرة موجودة بالفعل: `locationCameraBtn` في السطر 186، `cameraTarget` و`toggleCameraFor` في Section 6، و`handleCameraCode` يرسل الرمز إلى `findLocation`. لذلك لا توجد Phase DB لإضافة camera.

التحسين المطلوب:

- ضع زر الكاميرا داخل compact location context أعلى hero، لا كصف يزاحم barcode.
- بعد نجاح الموقع، أغلق الكاميرا تلقائياً، اعرض chip ثابتاً باسم الموقع، وانقل focus إلى barcode.
- عند فشل الكود، أبقِ preview مفتوحاً مع رسالة «الموقع غير مسند» أو «الكود غير موجود»؛ لا تمسح input بصمت.
- إذا كان المستخدم داخل location scan، لا تسمح لكاميرا الصنف بتبديل target دون إيقاف stream الحالي.
- استخدم نفس `cameraStart` و`cameraStop` وfallback ZXing الموجودين. لا تنشئ scanner ثانياً.
- اختبر Android Chrome وiOS Safari على عملية active حقيقية؛ سجل الحالة الحالية يقول إن قبول الكاميرا الحقيقية ما زال OPEN بسبب غياب جلسة/إسناد تشغيلية. [6] [10]

### 4.7 Complexity removal plan

#### Remove from live count surface

- لوحة `projectName`/project switch عندما لا توجد حاجة عملية للمستخدم، مع الحفاظ على project_id في state والـguards. مصدرها السطر 157.
- إحصاءات «عملياتي/زمن الاستجابة» أثناء العد من السطر 158؛ انقلها إلى Today أو Account.
- operation select في `operationSwitchWrap` بعد التحقق من أنه dormant؛ استخدم Today cards فقط. [1] [4]
- `queueBarrierState` كنص مستقل؛ استبدله بجملة داخل status bar.
- تفاصيل الخصوصية وصورة الرف من المسار الرئيسي؛ اتركها داخل More/`details`.

#### Keep but move behind secondary actions

- `note`, `evidenceFile`, expected balance details، recount tasks، clear draft، completed history.
- location siblings/children drawer، لا تحذفها لأنها بديل مفيد عن scanner.
- Account and install controls.

#### Refactor without behavior change

- `resolveLocation`, `resolveProduct`, `resolveUnit`, `renderCounterStatus`, `handleFastModeEnter`.
- binder واحد بدلاً من callback الطويل في Section 7.
- cart view model واحد يغذي live/history/completed modes.

## 5. Implementation plan (phased)

### Phase 1 — safe UI composition, up to 30 minutes

**Scope:** لا schema ولا RPC ولا تغيير في queue.

1. أضف `counterStatusBar` في `counterWorkbench` بعد toolbar، واربِطه مبدئياً بـ`syncState`, `assignmentHint`, `queueBarrierState`, `counterPausedNote`.
2. انقل Fast Mode وpause/resume إلى الشريط، مع إبقاء IDs الحالية وإخفاء النسخة القديمة بدلاً من حذفها.
3. أعد ترتيب DOM بصرياً: location context، barcode hero، product/quantity، live cart. لا تغير `findProduct`, `findLocation`, `saveCount`, أو camera runtime.
4. أخفِ project stats وoperation select في live count، واتركها في Today/Account.
5. اجعل optional fields collapsed افتراضياً، وانقل shelf camera إلى action ثانوي.
6. اختبر source contracts وUnit وPlaywright الحاليين، ثم اختبار keyboard/Enter وoffline mock.

**Safe:** CSS، ترتيب DOM، visibility، render adapters، عدم تغيير IDs.

**Risk:** كسر selectors أو `aria-controls` أو focus؛ لذلك لا تحذف hooks في هذه المرحلة.

**Acceptance:** دخول Today، فتح عملية، location scan، product scan، quantity save، Fast Mode، pause/resume، camera stop، وbottom navigation تعمل كما قبل.

### Phase 2 — state/resolver consolidation, up to 30 minutes

**Scope:** refactor JavaScript، ولا migration قبل verification.

1. أنشئ `renderCounterStatus` وstate model، واجعل handlers الحالية تحدثه.
2. أنشئ `resolveLocation` حول `findLocation/applyCounterLocation`، و`resolveProduct` حول exact barcode/SKU/unit/text fallback.
3. أنشئ `handleFastModeEnter` واحتفظ بـ`saveCount` كحارس نهائي.
4. حوّل cart renderer إلى cards مع source metadata وقراءة فقط؛ لا تعدل entries القديمة.
5. اختبر event binding idempotency بعد boot/membership switch وvisibilitychange.
6. قارن calls إلى RPCs قبل وبعد refactor للتأكد من عدم إضافة DML أو تغيير arguments.

**Safe:** refactor داخلي مع contract tests.

**Risky:** تغيير ترتيب lookups أو التعامل مع unit barcode؛ يحتاج اختبار ambiguity وduplicate rows.

**Acceptance:** نفس RPC names والـpayloads، لا duplicate sync، status واحد مفهوم، وFast Mode يحفظ draft/queue بالنتيجة السابقة.

### Phase 3 — database verification and field polish, up to 30 minutes

**Scope:** تحقق قراءة فقط أولاً، ثم migration فقط إن ظهر نقص مثبت.

1. افحص `information_schema.columns` لـ`count_locations.code`, `count_products.units`, `count_sessions` status/schedule، و`count_entries` fields.
2. افحص indexes/constraints وdefinitions لـ`count_record_entry`, `count_record_recount_entry`, `count_get_counter_cart_page`, `count_get_counter_cart_totals`.
3. افحص RLS policies وgrants على الجداول/RPCs في `rawaea-staging`.
4. شغّل test على بيانات تشغيلية معتمدة فقط؛ لا تنشئ QA data وفق سجل الحالة الحالي.
5. اختبر Android Chrome/iOS Safari على session active، location barcode، unit barcode، offline queue، وresume.
6. حدّث test contracts والتوثيق، ثم راجع bundle size وfocus/ARIA.

**Safe:** read-only verification والاختبارات المحاكية.

**Risky:** أي DDL أو تغيير RPC أو index؛ لا ينفذ إلا بدليل فجوة، migration موثقة، واختبار rollback.

**Acceptance:** لا schema change إذا كانت الأعمدة والعقود الحالية كافية؛ قبول ميداني موثق فقط عند توفر حساب وsession وassignment وcatalog حقيقي.

### Phase 4 — polish and cleanup, up to 30 minutes

1. احذف أو أوقف `operationSwitchWrap` وhidden location select وCSS gamification فقط بعد grep للـDOM/tests وعدم وجود consumers.
2. أضف telemetry محلية غير حساسة لزمن resolve وsync failure count، إن كان ذلك مسموحاً، دون تسجيل barcode أو بيانات مستخدم.
3. أعد تشغيل Unit/Counter Quality/Quality Gate وراجع production SHA parity.
4. وثّق آخر SHA والحالات المفتوحة في `CURRENT_STATE.md` وفق الدستور. [9] [10]

## 6. Database requirements

### Schema changes

**النتيجة الحالية: لا يوجد دليل مثبت يلزم schema change لهذه الترقية.** الكود يستخدم الجداول والحقول التالية بالفعل:

- `count_sessions`: session id/status وحقول العملية والجدولة.
- `count_assignments`: session/member/status/location scope.
- `count_locations`: id/code/name/type/parent/sort order.
- `count_products`: id/sku/barcode/name/category/base_unit/units/image fields.
- `count_entries`: السجل append-only الذي تقرأه history/cart/completed.
- `count_recount_tasks`: مهام إعادة العد.
- `count_shelf_images` وStorage bucket القائم لصورة الرف.

هذه **CODE VERIFIED** من select/insert/RPC calls في الأقسام، وليست بديلاً عن فحص catalog حي. لا تضف table لـlocation barcodes أو unit barcodes قبل التحقق من أن `count_locations.code` و`count_products.units[].barcode` لا يغطيان الحالة الحالية.

### Location barcodes

- **CODE VERIFIED:** `findLocation` يبحث من `locationBarcode`، و`loadLocations` يحمل `code`، وكاميرا الموقع تمرر الرمز إلى نفس المسار. [4] [5] [6]
- **DATABASE VERIFIED جزئياً:** الحقل `code` مستعمل في select، لكن uniqueness والـnullability والتغطية غير مثبتة في الملفات المقروءة.
- **requires verification:** نفّذ read-only query على `information_schema.columns`, `pg_constraint`, `pg_indexes`، ثم اختبر duplicate codes داخل نفس project وداخل assignment scope.
- **التوصية:** أعد استخدام `count_locations.code`. أضف unique constraint أو migration فقط إذا أثبت الفحص وجود duplicate يسبب ambiguity، وبعد تصميم نطاق uniqueness الصحيح (`project_id + code` أو نطاق آخر مثبت من schema).

### Unit barcodes

- **CODE VERIFIED:** `counterUnitRows` يقرأ `product.units`, و`counterUnitByBarcode` يطابق `unit.barcode`، و`findProduct` يستخدم `contains('units',[{barcode:code}])`. [5]
- **requires verification:** نوع العمود، JSON shape، وجود وحدات فارغة أو باركود مكرر، وهل RPC `count_record_entry` يعيد حساب factor من الخادم أم يثق بالpayload.
- **التوصية:** أعد استخدام `units` و`counterUnitByBarcode`. لا تنشئ `count_product_unit_barcodes` قبل إثبات أن JSON الحالي غير كافٍ للأداء أو integrity على catalog حقيقي.
- **أمان:** يجب أن يعيد الخادم التحقق من product/unit/factor، لا أن يعتمد على client-calculated base quantity وحده. تحقق من تعريف RPC قبل أي تعديل؛ هذه النقطة **requires verification**.

### Session state

- **CODE VERIFIED:** حالة العملية تأتي من `count_sessions.status`، وحالة الجهاز المحلية من `counter_state.paused` وapproval key، والطابور من IndexedDB. [2] [3] [4]
- **التوصية:** لا تضف `session_state` table. `count_sessions.status` يمثل state الخادم، وlocal draft يمثل state الجهاز. لا تخلط `localPaused` مع إيقاف العملية الخادمي.
- **requires verification:** تحقق من allowed status values، transitions، وRLS/RPC ownership في `count_sessions` و`count_assignments` قبل توثيق أي state machine جديدة.

### RPC and RLS verification checklist

قبل Phase 2/3، اقرأ definition وACL لكل من:

- `count_record_entry`
- `count_record_recount_entry`
- `count_get_counter_cart_page`
- `count_get_counter_cart_totals`
- `count_get_assignment_scope`
- `count_my_project_app_memberships`

ثم تحقق من `auth.uid()`, project/member/session scope، device id، idempotency key، وappend-only behavior. لا تفترض payload names أو SECURITY DEFINER أو search_path من واجهة JavaScript وحدها.

## 7. Risks and recommendations

### R1 — إدخال تكراري بسبب offline retry

`queuePut` ثم `syncQueue` يحاولان إبقاء الحدث محلياً حتى النجاح. خطر التكرار يعتمد على idempotency داخل RPC، وهو **requires verification**. راجع unique key/duplicate handling في `count_record_entry` واختبر retry بعد timeout دون إنشاء بيانات دائمة.

### R2 — خلط draft مع queued

المستخدم قد يمسح المسودة ظناً أنه يمسح عملية معلقة. غيّر النص والأماكن: «إلغاء السطر غير المحفوظ» للمسودة، و«عمليات تنتظر المزامنة» للطابور. المرجع البرمجي هو `clearCounterDraft` و`queueIssues` في Section 2/3.

### R3 — تغيير الواجهة مع بقاء service worker القديم

سجل الحالة يثبت أن shell/cache version موضوع متكرر في الإصدارات السابقة. أي تعديل في HTML/CSS يحتاج تحديث build/cache contract وتشغيل Pages parity، وإلا قد يرى الجهاز markup قديماً. [10]

### R4 — حذف operation switcher قبل فحص المستهلكين

`operationSwitchWrap` مخفي لكنه قد يبقى hook لاختبارات أو compatibility. نفّذ grep على source/tests أولاً، ثم احذف في Phase 4 فقط.

### R5 — جعل السلة قابلة للتعديل

السجل append-only. اجعل cart cards قابلة للنقر للعرض أو إعادة focus على context فقط، ولا تسمح بتعديل entry محفوظ إلا عبر recount flow الموجود. [1] [5]

### R6 — إضافة catalog cache كبير

العمل يستهدف 90,000+ صنف بحسب التكليف. لا تنقل الكتالوج كله إلى IndexedDB أو تضف RPC بحث جديداً دون قياس حجم وRLS وحداثة البيانات. المسار الحالي عند الطلب يستفيد من البحث النصي والفهرس بحسب سجل الحالة. [5] [10]

### R7 — اختبار ميداني غير متاح حالياً

سجل الحالة يثبت عدم وجود sessions/assignments/products في staging عند آخر فحص، وأن الاختبارات الحية للحساب والكاميرا مفتوحة. لذلك أي نتيجة نهائية عن كاميرا حقيقية أو تدفق عد ميداني ستكون **UNKNOWN** حتى توفر بيانات تشغيلية معتمدة. [10]

## 8. Summary

- لا يحتاج Counter في هذه المرحلة إلى جدول جديد أو RPC جديد؛ يحتاج تركيباً أفضل للقدرات الموجودة.
- اجعل Today بوابة اختيار فقط، ثم اعرض شاشة Count واحدة فيها location context وbarcode hero وquantity وlive cart.
- وحّد connection، sync، session، device، draft، وpause في `counterStatusBar` واحد.
- ارفع Fast Mode إلى الشريط، مع الحفاظ على كل guards وdiscrepancy confirmation وoffline queue.
- اعتبر `operationSwitchWrap` وhidden location select وgamification CSS مرشحات إزالة، لا dead code مؤكداً، حتى يثبت grep غياب المستهلكين.
- لا تنفذ schema migration إلا بعد read-only verification لعقود location codes وunit JSON وRPC idempotency وRLS.

## References

[1]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/main/Reports/countflow_sections/section_01.md "CountFlow Counter section 1"
[2]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/main/Reports/countflow_sections/section_02.md "CountFlow Counter section 2"
[3]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/main/Reports/countflow_sections/section_03.md "CountFlow Counter section 3"
[4]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/main/Reports/countflow_sections/section_04.md "CountFlow Counter section 4"
[5]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/main/Reports/countflow_sections/section_05.md "CountFlow Counter section 5"
[6]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/main/Reports/countflow_sections/section_06.md "CountFlow Counter section 6"
[7]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/main/Reports/countflow_sections/section_07.md "CountFlow Counter section 7"
[8]: https://raw.githubusercontent.com/papamohammed77-glitch/erp-frontend/refs/heads/main/companies/company-1/sales/pos.html "ERP reference POS"
[9]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/main/Reports/CONSTITUTION.md "CountFlow Constitution"
[10]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/main/CURRENT_STATE.md "CountFlow current state"

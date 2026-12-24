# CountFlow Counter App — Consultation Report

**Date:** 5 December 2026 — Africa/Cairo  
**Consultant:** Manus AI  
**Scope:** تشخيص استشاري فقط. لم يتم تعديل `countflow.html` أو أي ملف في المستودع، ولم تُنفذ كتابة على Supabase أو تغييرات schema.

## 1. Executive Summary

تطبيق Counter الحالي ليس ناقصاً وظيفياً؛ بل يحمل وظائف كثيرة داخل شاشة العداد نفسها. الكود يثبت وجود تسجيل الدخول، تحديد المشروع/الجلسة، تحديد الموقع، قراءة باركود الصنف أو وحدة التعبئة، الكاميرا، الكمية والوحدة، صورة الدليل، IndexedDB، الطابور غير المتصل، المزامنة، إعادة العد، السجل، الإيقاف المؤقت، والوضع السريع (`countflow.html:78-166`, `173-999`). المشكلة الأساسية هي أن رحلة العداد السريعة مختلطة مع خمس وجهات تنقل وميزات gamification وصورة الرف وإدارة سجل مطولة.

التصميم المقترح هو **Counter Workbench** صغير: حالة اتصال ثابتة، شريط جلسة واحد، موقع نشط واحد، حقل باركود رئيسي، بطاقة صنف مختصرة، كمية/وحدة، زر حفظ واضح، وسلة مرتبة حسب الموقع ثم الرف ثم وقت الإدخال. تكون الرحلة الافتراضية: **location → barcode → quantity → unit → save → next**. تُنقل إعادة العد والسجل والحساب إلى قائمة ثانوية، وتُزال لوحة الصدارة والشارات من واجهة العداد؛ لأنها تكشف أسماء/ترتيب عدّادين آخرين وتنافس متعارض مع هدف السرعة.

لا أوصي بإضافة جداول جديدة في هذه المرحلة. معظم الحل يمكن بناؤه فوق `count_sessions`, `count_members`, `count_locations`, `count_products`, `count_entries`, `count_recount_tasks` وRPCs الحالية. توجد نقاط يجب التحقق منها قبل التنفيذ، خصوصاً دلالة «لا توجد تعيينات» في `count_get_assignment_scope`، ونطاق `count_get_counter_cart_totals`، وضمانات uniqueness والأداء لباركودات 90,000+ صنف.

## 2. Current State Analysis

### 2.1 HTML Structure

`countflow.html` ملف Vanilla HTML/CSS/JavaScript واحد بطول 999 سطراً، ويحمّل SweetAlert2 وSupabase و`countflow-core.js`. بعد تسجيل الدخول يعرض رأساً، معلومات المشروع والجلسة، ثلاث مؤشرات، لوحة gamification، ثم خمس وجهات: `count`, `recounts`, `history`, `account`, و`achievements` (`countflow.html:78-98`).

داخل وجهة الجرد توجد كتلة مسح تجمع كاميرا المنتج وكاميرا الموقع وحقلي الباركود، ثم تصوير الرف، التنقل الهرمي للمواقع، بطاقة الصنف، الموقع، الوحدة، الرصيد المتوقع، الكمية، الملاحظة، صورة الدليل، وتعليمات المهمة (`countflow.html:99-145`). على سطح المكتب توجد سلة جانبية sticky بعرض يقارب 285–330px، وعلى الهاتف تتحول أسفل المحتوى (`countflow.html:75`, `146-156`). هذا قريب من فكرة POS ذات عمود إدخال وسلة، لكنه مثقل بعناصر ليست جزءاً من عملية البيع أو العد الأساسية.

الأجزاء الزائدة عن مسار العداد اليومي هي:

- `gamification-summary` و`tab-achievements`: نقاط، شارات، leaderboard ونسبة ترتيب.
- تصوير الرف، وهو مسار أدلة منفصل يحتاج اتصالاً ورفع Storage.
- ثلاثة تبويبات إضافية ظاهرة بجانب الجرد.
- `expectedPanel` و«مطابقة المتوقع»، وهي مفيدة للتحقيق أو فرق الجرد لكنها ليست لازمة لكل عد سريع.
- حقلا الملاحظة وصورة الدليل داخل المسار الرئيسي بدلاً من جعلهما خياراً متقدماً.

هذه ليست دعوة لحذف الوظائف من النظام. المقترح هو نقلها إلى `More/Review` أو جعلها متاحة عند الحاجة، مع إبقاء المسار المرئي قصيراً.

### 2.2 JavaScript Logic

الحالة العالمية في الكود تجمع المستخدم والعضو والمشروع والجلسة والصنف والموقع والطابور والكاميرا والإيقاف والوضع السريع والتوقعات والسلة في نطاق واحد (`countflow.html:173-176`). هذا يوضح أن التطبيق يملك منطقاً عملياً جيداً، لكن نقطة الدخول ليست مقسمة إلى وحدات مفهومة بصرياً.

**تحديد نطاق المستخدم والجلسة.** عند boot يستدعي التطبيق `count_my_project_app_memberships` بصلاحية `app.counter.access`، ثم يقرأ `count_projects`. عند تفعيل العضوية يختار أحدث جلسة حالتها `active` أو `paused` أو `review` للمشروع، مع `limit(1)` (`countflow.html:442-496`). هذا يحقق عزلاً على مستوى العضوية والمشروع في المصدر، لكنه لا يفرض وحده قاعدة «عملية واحدة فقط» إذا وُجدت عضويات متعددة؛ الواجهة تعرض `projectSwitch` عند تعدد العضويات. يلزم قرار منتج/خادم: هل يمنع العداد من رؤية أكثر من عملية، أم يختار الخادم عضوية نشطة واحدة؟ لا ينبغي حل ذلك بإخفاء selector فقط.

**تحديد الموقع.** يحمل التطبيق المواقع على دفعات 1,000 حتى حد 20,000، ثم يستدعي `count_get_assignment_scope`. إذا كان هناك تعيين، يرشح `locations` إلى `location_ids`; وإذا لم توجد تعيينات، يسمح حالياً بكل مواقع المشروع (`countflow.html:504-506`). البحث عن الموقع يطابق `code` تطابقاً تاماً، ويرفض الكود المكرر بدلاً من التخمين (`countflow.html:773-779`). هذا جيد ضد العد في موقع خاطئ، لكن شرط المستخدم «يرى موقعه المخصص فقط» يتطلب اعتماد سياسة fail-closed عند غياب التعيين أو إثبات أن RPC/RLS يمنع الوصول رغم عرض كل المواقع.

**حل باركود الصنف.** `findProduct` يعمل بهذا الترتيب:

1. إذا كان هناك صنف مفتوح، يفسر المسح على أنه باركود الصنف الأساسي أو SKU أو باركود إحدى الوحدات، ويزيد الكمية واحداً فقط إذا طابقت الوحدة المختارة.
2. إذا لم يوجد صنف مفتوح، يبحث في `count_products` داخل المشروع وبحالة active بواسطة `barcode`.
3. عند عدم العثور، يبحث بواسطة `sku`.
4. عند عدم العثور، يستخدم `contains('units',[{barcode:code}])` لباركود وحدة بديلة.
5. يرفض أكثر من نتيجة ولا يختار عشوائياً، ثم يحمّل الوحدات والتحويلات (`countflow.html:781-828`).

هذا يغطي barcode item/unit/location فعلياً، لكن ثلاث استدعاءات متتالية قد تكون بطيئة في بيئة 90,000+ صنف. كما أن مسار الوحدة البديلة يعتمد على بنية `units` المضمّنة في المنتج؛ يجب التحقق من الفهرسة وشكل البيانات الفعلي قبل تحسينه أو تغييره.

**الحفظ والمزامنة.** بدون صورة دليل، ينشئ التطبيق event محلياً بمعرف `client_event_id` ثم يضعه في IndexedDB، ويحاول `syncQueue`. المزامنة تستدعي `count_record_entry` أو `count_record_recount_entry`، ولا تحذف الصف المحلي إلا بعد نجاح RPC (`countflow.html:367-400`, `830`). عند انقطاع الاتصال تبقى العملية محفوظة، وعند فشل غير مؤقت تُسجل `sync_error` وتُعرض للمراجعة. كما يرسل التطبيق digest للطابور إلى `count_report_device_queue` حتى لا تُعتمد الجلسة قبل تأكيد الطابور (`countflow.html:289-329`).

الإيقاف المؤقت محلي للجهاز: يحفظ المسودة في object store باسم `counter_state` ويعطل الإدخال، ولا يغير حالة جلسة المشرف (`countflow.html:247-256`). هذه دلالة صحيحة ويجب الحفاظ عليها، مع توضيحها في الواجهة كي لا يظن العداد أنه أوقف الجلسة كلها.

**الوحدات والدقة.** `counterUnitRows` يبني الوحدة الأساسية ووحدات التعبئة مع `factor_to_base` وباركود الوحدة، و`counterQuantityToBaseUnit` يحسب التحويل محلياً للعرض بينما عقد الحفظ يرسل الكمية والوحدة إلى الخادم (`countflow.html:658-700`). يجب عدم دمج إدخالات وحدات مختلفة بصرياً من دون إظهار الوحدة؛ فـ`1 case` ليست `1 piece`.

**التنبيهات.** معظم التنبيهات تمر عبر `toast`، لكن تأكيد مسح المسودة يستخدم `window.confirm`، بينما فرق الرصيد يستخدم SweetAlert2 مع fallback إلى `window.confirm` (`countflow.html:241`, `735-745`). هذا يسبب تجربة غير موحدة. طبقة UI موحدة مطلوبة، لكن لا ينبغي وضع استدعاءات Supabase داخل إعدادات SweetAlert.

### 2.3 Database Calls

الاستدعاءات المثبتة مباشرة في المصدر هي:

- RPCs: `count_my_project_app_memberships`, `count_get_assignment_scope`, `count_touch_presence`, `count_report_device_queue`, `count_get_counter_expected_balance`, `count_get_counter_cart_totals`, `count_get_gamification_snapshot`.
- RPCs للحفظ والمزامنة: `count_record_entry` و`count_record_recount_entry`.
- الجداول/المصادر: `count_projects`, `count_sessions`, `count_locations`, `count_products`, `count_entries`, `count_recount_tasks`, `count_members`, `count_devices`, `count_assignments`، وmetadata لصورة الرف/الدليل.
- Storage buckets المستخدمة في المصدر: `counting-evidence`, `shelf-images`, و`counting-product-images`.

القراءة الحالية تقصر التاريخ على `session_id` و`member_id`، وتستخدم `device_id` في الطابور والإجمالي؛ وهذا يدعم مبدأ أن العداد يرى عملياته فقط. مع ذلك، لا أعتبر نطاق RPCs مثبتاً من HTML وحده. قبل التنفيذ يجب فحص SQL/RLS/definitions الحية لكل RPC، خصوصاً:

- هل `count_get_counter_cart_totals(p_session_id,p_device_id)` يعيد عمليات جهاز واحد أم كل عمليات العضو؟
- هل `count_record_entry` يرفض server-side منتجاً أو موقعاً خارج نطاق العضو؟
- هل `count_get_assignment_scope` يعيد `has_assignments=false` عند خطأ أو عند غياب التعيين الحقيقي؟
- هل uniqueness لحقول `count_products.barcode`, `count_products.sku`, وكود الموقع scoped إلى المشروع؟
- هل `units` JSONB أو عمود آخر، وهل توجد فهارس مناسبة للبحث عن باركود الوحدة؟

هذه بنود `requires verification`، وليست أساساً لإضافة schema.

### 2.4 Complexity Sources

التعقيد المرئي يأتي من خمسة مصادر مترابطة:

1. **اختلاط الوحدة التشغيلية بالوحدات الثانوية:** العد، إعادة العد، السجل، الحساب، والإنجازات كلها ظاهرة كوجهات متساوية.
2. **اختلاط المسار الإجباري بالمسار الاختياري:** الملاحظة، صورة الدليل، الرصيد المتوقع، وتصوير الرف تظهر بالقرب من الحفظ الأساسي.
3. **تعدد حالات الجلسة:** جلسة الخادم، اعتماد الجهاز، الإيقاف المحلي، والطابور غير المتزامن تحتاج رسائل مختلفة لكنها تظهر متجاورة.
4. **ازدواج معنى السلة:** هي سجل محفوظ، وطابور محلي، ومسودة حالية، وإجمالي محول إلى وحدة الأساس في الوقت نفسه.
5. **اختلاف توقعات POS:** POS يركز على حقل بحث واحد وشبكة منتجات وسلة واختصارات، بينما Counter يركز على الموقع أولاً ولا يحتاج أسعاراً أو دفعاً أو عميل بيع (`pos.html:81-121`). نسخ POS حرفياً سيضيف ضوضاء، لكن نمطه في كثافة الإدخال والسلة مفيد.

### 2.5 UX Pain Points

- العداد يرى عنواناً ومؤشرات وgamification قبل الوصول إلى الحقل الذي سيستخدمه آلاف المرات.
- وجود `projectSwitch` يسمح نظرياً بالتنقل بين عمليات/ملفات متعددة، بينما المطلوب عملية واحدة فقط.
- الموقع يُحدد مرتين: باركود الموقع، ثم select، مع chips للأشقاء والأبناء؛ هذا مفيد للموقع الهرمي لكنه زائد في المسار المتكرر إذا كان الباركود متاحاً.
- بعد مسح الصنف يجب أحياناً اختيار الوحدة يدوياً، رغم أن باركود الوحدة قد يحددها. يجب جعل المسح يحدد الوحدة تلقائياً ويعرضها مع إمكانية التغيير.
- السلة مرتبة زمنياً ولا توجد أولوية للموقع/الرف، مع أن العامل الميداني يحتاج مراجعة ما عُدّ في الموقع الحالي.
- leaderboard يعرض `leaders` وليس المستخدم الحالي فقط (`countflow.html:210-213`)؛ هذا يناقض خصوصية دور العداد وعزل بياناته.
- «وضع الإدخال السريع» لا يملك حماية تشغيلية كافية من مسح جديد أثناء حفظ صورة أو من انتقال العامل إلى موقع آخر؛ الكود يمنع بعض الحالات، لكن يجب تعريف state machine مرئية.
- اتصال/طابور/جلسة/جهاز كلها رسائل منفصلة؛ يلزم شريط حالة واحد يشرح: «جاهز للحفظ»، «محفوظ على الجهاز»، «بانتظار المزامنة»، أو «متوقف بسبب الجلسة/الجهاز».

## 3. Gap Analysis vs. POS

POS المرجعي يثبت نمط تشغيل كثيف السرعة، لا نموذج بيانات يجب نسخه. فهو يضع حقل بحث/باركود واحداً في أعلى منطقة التشغيل، زر كاميرا، فلاتر سريعة، مساحة نتائج، وسلة ثابتة في العمود المقابل (`pos.html:81-112`). كما يعرض الاتصال والطابور في الرأس، ويدعم تعليق/استئناف ومسحاً سريعاً عبر اختصارات (`pos.html:69-121`). يستخدم POS Dexie وRPC bootstrap واحداً (`pos.html:215-230`, `813-858`)، بينما Counter يستخدم IndexedDB native وطابور أحداث أكثر تحفظاً (`countflow.html:243-250`, `367-400`).

| البند | Counter الحالي | POS المرجعي | القرار المقترح |
|---|---|---|---|
| نقطة البدء | موقع + صنف + كاميرا + عناصر مساعدة | حقل بحث/باركود hero | تبني hero input لكن يبقى الموقع أولاً في Counter |
| السلة | موجودة، sticky، chronologically ordered | موجودة، ثابتة، إجراءات واضحة | الإبقاء مع فرز موقع/رف وإظهار pending/draft بوضوح |
| تعليق/استئناف | إيقاف محلي للجهاز مع IndexedDB | تعليق/استئناف فاتورة | الإبقاء، مع تسمية «إيقاف إدخالي على هذا الجهاز» |
| Offline | طابور event وRPC sync وحاجز جهاز | cache/bootstrap وpending updates | لا تستبدل طابور Counter؛ حسّن عرض حالته |
| اتصال | `syncState` ورقم queue ورسائل متعددة | connection dot + pending badge + sync button | شريط واحد دائم مع حالات أربع |
| باركود الوحدة | fallback بواسطة `units` ورفع الوحدة المختارة | بحث بيع أساسي، تفاصيل الوحدة محدودة | اجعل unit barcode يختار الوحدة تلقائياً، ولا تضف مخزوناً أو سعراً |
| الموقع/الرف | باركود، select، hierarchy chips | فرع فقط | Counter يحتفظ بالموقع؛ يخفي hierarchy إلا عند الحاجة |
| اختصارات | Enter في quantity عند fast mode | F2/F3/F4/ESC/Space | Enter للحفظ، مع منع التكرار وضبط التركيز؛ لا تستخدم Space كحفظ غير آمن |
| عمليات جانبية | Recounts/history/account/achievements tabs | bottom navigation للوظائف POS | نقلها لقائمة ثانوية؛ لا تُظهر leaderboard |
| الهوية | مشروع/جلسة/عضو/جهاز | مستخدم/فرع/وردية | Counter يستخدم session/member/device ولا يضيف shift مالي |
| التسعير والدفع | غير موجود | جوهر POS | ممنوع نقله إلى Counter |

الفجوة الأكبر ليست غياب وظيفة؛ بل غياب **ترتيب أولويات**. Counter لديه معظم الآليات اللازمة، لكنه لا يضع «أين أعد الآن؟ وما الكود التالي؟» في مركز الشاشة بالقدر الذي يضع فيه POS «امسح/ابحث الآن».

## 4. Proposed Solution

### 4.1 Screen Layout / Text Wireframe

التصميم المقترح، مع بقاء Vanilla HTML/CSS/JavaScript:

```text
┌─────────────────────────────────────────────────────────────┐
│ CountFlow Counter     [جلسة: جرد فرع X] [موقع: A-03]        │
│ ● جاهز للحفظ   محفوظ محلياً: 0   بانتظار المزامنة: 0   ⋮    │
├─────────────────────────────────────────────────────────────┤
│ الموقع النشط: A-03 · رف المشروبات                  [تغيير] │
│ [امسح باركود الصنف أو الوحدة........................] [كاميرا]│
│ آخر نتيجة: [اسم الصنف] [SKU] [الوحدة المكتشفة: كرتون]       │
│ الوحدة [كرتون ▼]       الكمية [−] [ 1 ] [+]                │
│ [حفظ والانتقال للصنف التالي]                                │
│ ملاحظة/صورة الدليل (اختياري) ▼                             │
├───────────────────────────────────┬─────────────────────────┤
│ تعليمات قصيرة / أخطاء المسح       │ سجل الموقع الحالي        │
│                                    │ A-03 · 12 إدخالاً         │
│                                    │ مسودة / بانتظار / محفوظ  │
│                                    │ [الأحدث أولاً] [المزيد]  │
└───────────────────────────────────┴─────────────────────────┘
```

قواعد الشاشة:

- لا تعرض gamification أو leaderboard أو شارات في الشاشة الأساسية.
- لا تعرض `projectSwitch` إذا كان الحساب مربوطاً بعملية واحدة. إذا تعددت العضويات، اعرض شاشة اختيار قبل الدخول أو اطلب من الخادم عضوية نشطة واحدة؛ لا تجعل التبديل جزءاً من العد.
- الموقع النشط ثابت بصرياً، ويُغيّر فقط بعد حفظ المسودة أو إلغائها. يمكن فتح شجرة المواقع من زر `تغيير`، لكن لا تُعرض chips باستمرار.
- بعد نجاح مسح barcode المنتج أو الوحدة ينتقل التركيز إلى الكمية. بعد الحفظ ينتقل مباشرة إلى barcode.
- `note`, `evidenceFile`, `expectedPanel`, وshelf photo تكون داخل «خيارات إضافية» أو bottom sheet، ولا تمنع العد العادي إلا عندما تفرضها سياسة المهمة.
- السلة لا تعرض بيانات عدادات آخرين. تعرض إدخالات العضو/الجهاز/الجلسة المسموح بها فقط، مع الحالات المحلية.

### 4.2 Barcode Resolution Logic / Pseudocode

```text
resolveScan(code, state):
  normalized = normalizeCode(code)
  reject if empty

  if state.activeLocation is null:
      return error("حدد الموقع أولاً")

  if state.currentProduct exists:
      unit = matchBaseBarcodeOrSku(state.currentProduct, normalized)
             OR matchUnitBarcode(state.currentProduct.units, normalized)
      if unit is null:
          return error("احفظ السطر الحالي قبل الانتقال لصنف آخر")
      if state.selectedUnit != unit.name:
          return error("باركود الوحدة لا يطابق الوحدة المختارة")
      increment quantity by 1
      persistDraft()
      return UNIT_ADDED

  product = lookup project-scoped active product by exact barcode
  if product is ambiguous:
      return error("باركود مكرر؛ لا تخمن")

  if product is null:
      product = lookup by exact SKU

  if product is null:
      candidates = lookup unit barcode within project
      if candidates.length != 1:
          return error("باركود الوحدة غير موجود أو غير فريد")
      product = candidates[0]
      detectedUnit = matchUnitBarcode(product.units, normalized)

  if product is null:
      return error("الصنف غير موجود في نطاق هذه العملية")

  state.currentProduct = product
  state.selectedUnit = detectedUnit?.name OR product.base_unit
  state.productLocation = state.activeLocation.id
  persistDraft()
  focus quantity
  return PRODUCT_READY
```

إضافة مهمة: عند مسح باركود وحدة في سطر جديد يجب ألا يكتفي التطبيق بفتح الصنف؛ يجب أن يختار تلك الوحدة ويعرض عامل التحويل صراحة. وعند تكرار مسح الوحدة في السطر نفسه، يزداد عدد الوحدات من النوع المحدد، لا العدد الأساسي بصمت.

### 4.3 Session Management / Pseudocode

```text
bootCounter():
  authenticate user
  memberships = server.getCounterMemberships(user, app.counter.access)
  if memberships.length == 0: show access error; stop
  if memberships.length > 1: show explicit operation picker; do not enter counter

  scope = server.getEffectiveCounterScope(membership)
  if scope.session_count != 1: show "تحتاج معالجة من المشرف"; stop
  if scope.member_status != active: block save
  if scope.session_status != active:
      show read-only state (paused/review/closed)

  deviceId = stable local device identity for project + member
  deviceState = server.checkDeviceApproval(deviceId)
  if not approved: allow read-only draft recovery; block save

  load assigned locations only
  restore draft keyed by project/session/member/device
  render ready state
```

```text
pauseLocalEntry():
  persist {draft, fastMode, paused:true} in IndexedDB
  stop camera
  disable scan/location/quantity/save
  show "متوقف على هذا الجهاز"; do not update session.status

resumeLocalEntry():
  reload and validate session/member/device
  if all active: paused=false; persist; focus quantity or barcode
```

جلسة الخادم لا تتغير عند الإيقاف المحلي. أما تغيير حالة الجلسة عبر realtime فيجب أن يحول الشاشة فوراً إلى read-only ويمسك الطابور، كما يفعل الكود حالياً في `handleMemberBroadcast`، لكن الرسالة يجب أن تكون موحدة.

### 4.4 Cart Sorting Logic

لا تستخدم `counted_at` وحده. أنشئ ترتيب العرض في الذاكرة بعد جلب الصفوف المسموحة:

```text
cartKey(row) =
  location.path_sort_key
  + location.sort_order
  + product.shelf_sort_key (if proven available)
  + row.counted_at descending
  + row.id descending

rows = draft + pending + saved
rows = filter to current project/session/member/device scope
rows = stableSort(rows, by cartKey)

group display by:
  location_id -> product_id -> unit
```

المبدأ الحاسم: **لا تدمج منتجاً واحداً في سجل واحد إذا كان في موقعين مختلفين**. مفتاح العرض يجب أن يحتوي `location_id`; فإذا كان المنتج نفسه في A-03 وB-07 يظهر في مجموعتين منفصلتين. ولا تدمج وحدتين مختلفتين إلا بعد تحويل واضح إلى وحدة الأساس في ملخص منفصل؛ الإدخالات التفصيلية تبقى بوحدتها الأصلية.

اعرض الحالات بهذا الترتيب داخل كل مجموعة: `draft`، ثم `pending sync`، ثم `saved`. ضع شارة واضحة لكل حالة. إذا فشل تحميل إجمالي الخادم، لا تعرض صفراً؛ اعرض «الإجمالي غير متاح» كما تفعل الحماية الحالية في `cartTotalsState`.

### 4.5 Fast Mode Logic

الوضع السريع ليس مجرد checkbox. يجب أن يكون state machine صغيرة:

```text
fastMode = off | on
saveState = idle | resolving | saving | queued | error

on barcode resolved:
  if fastMode: focus quantity

on Enter in quantity:
  if fastMode and saveState == idle:
      lock scan controls
      saveCount()
      if success or queued:
          clear product draft
          saveState = idle
          focus barcode
      if error:
          saveState = error
          keep product and quantity
          focus the failed field
      unlock controls
```

ضوابط الأخطاء:

- `fastSavePending` يبقى حارساً ضد double Enter، لكن يجب أن يشمل زر الحفظ والمسح والكاميرا أثناء `saving`.
- لا ينتقل إلى صنف جديد إذا فشل الحفظ أو بقيت العملية في حالة خطأ غير قابلة لإعادة المحاولة.
- يسمح بالحفظ المحلي عند انقطاع الشبكة للعد العادي، ويعرض «محفوظ على الجهاز» لا «تم الحفظ» فقط.
- يمنع fast mode عندما تكون هناك صورة دليل إلزامية أو إعادة عد تحتاج إغلاقاً فورياً على الخادم.
- يعرض عدّاد الطابور، ولا يخفي أن العملية لم تصل إلى الخادم.
- عند تغير الموقع، يجب إيقاف الوضع السريع حتى يحفظ السطر الحالي أو يمسح المسودة.

### 4.6 Unit Barcode Scanning

القاعدة المقترحة هي: barcode الأساسي أو SKU يحدد المنتج والوحدة الأساسية؛ barcode الوحدة البديلة يحدد المنتج والوحدة البديلة؛ حقل الوحدة يصبح اختياراً احتياطياً لا خطوة إجبارية بعد مسح ناجح. يعرض التطبيق مثلاً: `1 كرتون = 24 قطعة`، ويحتفظ بالقيمة المدخلة والوحدة في event، بينما يعرض إجمالي الوحدة الأساسية فقط كملخص.

عند وجود أكثر من منتج يطابق barcode الوحدة، يجب الرفض برسالة تشغيلية ورفع الحالة للمشرف. لا يجوز اختيار أول نتيجة. كما يجب التحقق من تطابق `units[].barcode` و`factor_to_base` خادمياً عند `count_record_entry`; التحقق في المتصفح وحده ليس عقداً أمنياً.

### 4.7 Complexity Removal Plan

1. **إخفاء غير حذف:** انقل `recounts`, `history`, `account`, و`achievements` إلى قائمة ثانوية. اجعل `recounts` و`history` متاحين من زر واضح، لا تبويبات أولية.
2. **إزالة gamification من Counter:** أوقف render وRPC `count_get_gamification_snapshot` في المسار الأساسي، ولا تعرض leaderboard. إذا كانت المكافآت مطلوبة تنظيمياً، انقل ملخصاً شخصياً فقط إلى الحساب أو المشرف.
3. **دمج الحالة:** أنشئ `counterStatusBar` بدلاً من تكرار `syncState`, `queueBarrierState`, و`counterCartStatus` برسائل متضاربة.
4. **تبسيط الموقع:** احتفظ بالباركود والselect كبديلين، واجعل hierarchy drawer اختيارياً.
5. **تبسيط الأدلة:** اجعل تصوير الرف وصورة الدليل ضمن Advanced، مع إبقاء الحفظ العادي دون اتصال كما هو.
6. **توحيد الحوار:** استبدل `window.confirm` وtoast المتضارب بطبقات `uiNotify`, `uiConfirm`, `uiBusy`, مع fallback صريح إذا غاب SweetAlert2.
7. **الحفاظ على البيانات:** لا تدمج `count_projects` أو `count_sessions` أو `count_locations`; التغيير في IA والعرض، لا في ملكية الكيانات.

## 5. Implementation Plan — Phases ≤30 Minutes

هذه خطة تنفيذ مقترحة وليست تنفيذًا تم بالفعل. كل مرحلة يجب أن تنتهي باختبار وتوثيق قبل التالية.

| المرحلة | الزمن | العمل المحدد | اختبار الإغلاق |
|---|---:|---|---|
| 1 | 20 دقيقة | قراءة HEAD الفعلي على `main`، وإعادة فحص مصدر `countflow.html` وRPC contracts وRLS read-only | لا كتابة؛ قائمة evidence/unknown مكتملة |
| 2 | 25 دقيقة | إضافة طبقة state/status model دون تغيير الحفظ: `ready`, `offline`, `pending`, `blocked`, `paused` | Unit tests لكل انتقال؛ لا تغير RPC payload |
| 3 | 25 دقيقة | إعادة ترتيب HTML إلى header/status/location/barcode/product/save/cart، مع إبقاء IDs القديمة مؤقتاً | DOM duplicate-ID scan و`node --check` للسكريبت المستخرج |
| 4 | 25 دقيقة | نقل tabs الثانوية إلى secondary menu وإخفاء gamification/leaderboard من primary view | اختبار أن counter يرى نفسه/سجلاته فقط ولا يرى leaderboard |
| 5 | 25 دقيقة | تنفيذ فرز السلة بالموقع ثم الرف ثم الزمن مع حفظ draft/pending/saved منفصلة | اختبار منتج واحد في موقعين ووحدتين مختلفتين |
| 6 | 25 دقيقة | توحيد barcode resolver: location ثم item ثم unit، وتحسين التركيز والرسائل | حالات base barcode، SKU، unit barcode، duplicate، unknown |
| 7 | 25 دقيقة | تقوية fast mode state machine ومنع double save وتغيير الموقع أثناء draft | Enter مرتين، offline، RPC failure، session pause |
| 8 | 20 دقيقة | نقل note/evidence/shelf photo/expected balance إلى Advanced دون كسر IDs أو Storage paths | مسار عد عادي بلا evidence، ومسار evidence online |
| 9 | 20 دقيقة | توحيد SweetAlert/toast/confirm في helper مستقل | success/error/cancel/busy/CDN unavailable |
| 10 | 25 دقيقة | مراجعة server contract: RLS، RPCs، uniqueness، indexes، scope semantics | توثيق DATABASE VERIFIED أو UNKNOWN لكل ادعاء |
| 11 | 25 دقيقة | اختبارات mocked E2E وread-only browser على desktop/mobile RTL | location→barcode→quantity→unit→save→next، pause/resume، offline |
| 12 | 20 دقيقة | تحديث `CURRENT_STATE.md` وتقرير LVE مستقل، ثم commit واحد فقط إذا كان التنفيذ معتمداً | CI وProduction parity؛ لا بيانات QA أو ملفات مؤقتة متروكة |

لا تبدأ مرحلة 3 قبل إغلاق المرحلة 1؛ خصوصاً لا تغيّر schema أو RPC لمجرد تحسين العرض.

## 6. Database Requirements

### 6.1 ما يمكن إعادة استخدامه

المسار الحالي يحتوي على معظم البيانات المطلوبة. إعادة الاستخدام المبدئية هي:

- `count_sessions` لهوية الجلسة وحالتها ودورة الحياة.
- `count_members` لهوية العداد وحالته.
- `count_locations` للموقع والرمز والأب والترتيب.
- `count_products` للصنف، SKU، barcode، الوحدة الأساسية، و`units`.
- `count_entries` لسجل العد المرتبط بالجلسة والعضو والمنتج والموقع والوحدة.
- `count_recount_tasks` لإعادة العد.
- `count_devices`/حالة اعتماد الجهاز كما يقرأها الكود الحالي.
- `count_entry_images` وStorage الحالي للأدلة، و`count_shelf_images` لصورة الرف.
- RPCs الحفظ والطابور الحالية، مع عدم تغيير payloads حتى يثبت احتياج ذلك.

### 6.2 تحقق مطلوب قبل أي schema change

يجب تنفيذ read-only contract review أو SQL tests في `rawaea-staging` للتحقق من:

1. uniqueness الفعلي لباركود المنتج وSKU وكود الموقع على نطاق المشروع.
2. فهرسة lookup على `project_id + barcode`, `project_id + sku`, وباركود الوحدة داخل `units` إن كان JSONB.
3. server-side enforcement للعضو/الموقع/الجلسة في `count_record_entry` و`count_record_recount_entry`.
4. exact scope الذي يعيده `count_get_assignment_scope` في الحالات: تعيين واحد، تعيينات متعددة، لا تعيينات، عضوية غير نشطة.
5. نطاق الإجمالي الذي يعيده `count_get_counter_cart_totals` عند تعدد الأجهزة.
6. idempotency بواسطة `client_event_id` ضد تكرار الحفظ بعد timeout.
7. عقود `factor_to_base`, precision، وقبول صفر ككمية صالحة.
8. RLS تمنع العداد من قراءة منتجات أو مواقع أو إدخالات عداد آخر حتى لو غُيّر DOM أو request من المتصفح.

### 6.3 هل نحتاج إلى migration؟

**التوصية الحالية: لا migration.** إعادة ترتيب UX، state bar، فرز السلة، إزالة leaderboard من العرض، ونقل الحقول الثانوية لا تتطلب جداول جديدة. لا تضف جدول `counter_cart`؛ السلة الحالية مشتقة من `count_entries` + IndexedDB draft/queue.

قد يلزم index أو constraint فقط إذا أثبت فحص قاعدة البيانات أن lookup الحالي لا يحمي uniqueness أو لا يتحمل الحجم. يجب أن يكون ذلك migration منفصلاً، موثقاً بدليل `DATABASE VERIFIED` واختبار أداء قبل/بعد. لا يجوز إضافة constraint uniqueness إذا كانت البيانات الحالية تحتوي تكرارات غير معالجة؛ يلزم تقرير تضارب وخطة تصحيح أولاً.

## 7. Risks and Recommendations

**R1 — كشف بيانات عدّادين آخرين.** `gamificationLeaderboard` يبني قائمة `snapshot.leaderboard` كاملة؛ هذا يخالف خصوصية العداد. التوصية P0: إزالته من واجهة Counter، ثم مراجعة RPC إذا لم يعد هناك مستهلك آخر. القبول: لا يظهر اسم أو نقاط عضو آخر في HTML أو response الخاص بالعداد، أو يكون العرض الشخصي فقط.

**R2 — الوصول إلى كل المواقع عند غياب التعيينات.** الكود يضع `locations=data` إذا `scope.has_assignments` false. التوصية P0: حسم المعنى مع مالك المنتج ومراجعة RLS/RPC؛ إن كانت قاعدة العمل «الموقع المخصص فقط»، فالحالة غير المعيّنة يجب أن تكون blocked لا all-project. القبول: مستخدم counter غير المسند لا يستطيع اختيار أو حفظ موقع خارج scope حتى مع request مباشر.

**R3 — أكثر من عملية/عضوية.** `projectSwitch` يسمح بتعدد المشاريع/العضويات، بينما المطلوب عملية واحدة. التوصية P0: منع الدخول عند أكثر من active assignment أو إرجاع assignment واحد من server contract. القبول: لا يستطيع العداد تبديل العملية من داخل Workbench بعد بدء الجلسة.

**R4 — باركود الوحدة والأداء.** query `contains('units',[{barcode:code}])` قد يصبح مكلفاً عند عشرات الآلاف، وقد يفشل بسبب شكل JSONB أو عدم الفهرسة. التوصية P1: قياس query plan ووقت P50/P95 قبل إعادة كتابة البحث. لا تنشئ جدول barcode mapping قبل إثبات الحاجة.

**R5 — خلط الحالات.** «محفوظ»، «مزامن»، «بانتظار»، و«اعتمد» ليست مترادفات. التوصية P0: شريط status واحد وعقد رسائل موحد. القبول: بعد offline يظهر `محفوظ على الجهاز/بانتظار المزامنة`، وبعد نجاح RPC فقط يظهر `مزامن`.

**R6 — تكرار أو فقدان الحفظ.** `client_event_id` والحارس `fastSavePending` جيدان، لكن يجب اختبار timeout بعد وصول RPC وقبل عودة response. التوصية P1: إثبات idempotency من RPC باختبار rollback/duplicate read-only أو QA موسوم حسب الدستور، ثم منع أي double toast أو انتقال مزدوج.

**R7 — صورة الدليل ومسار العد.** مسار evidence يسجل العد أولاً ثم يرفع الملف؛ فشل الرفع قد يترك عدّاً بلا صورة، وهو سلوك معلن برسالة تحذير. التوصية P1: إبقاء هذا السلوك للصور الاختيارية، لكن إذا أصبحت الصورة إلزامية فلابد من عقد ذري أو حالة pending evidence؛ لا تفرض ذلك على العد العادي.

**R8 — نقل منطق POS حرفياً.** POS يملك عملاء وأسعاراً ودفعاً ووردية وخزينة؛ إدخالها إلى Counter سيخلق صلاحيات ومفاهيم خاطئة. التوصية P0: اقتبس فقط كثافة hero input والسلة والاختصارات، ولا تنسخ payment/return/treasury.

**R9 — SweetAlert والفشل الشبكي.** CDN قد لا يكون متاحاً. التوصية P1: helper مستقل يستخدم SweetAlert عند توفره وinline/toast fallback عند غيابه، مع عدم تعطيل الحفظ أو استعادة المسودة بسبب فشل مكتبة العرض.

**R10 — الحمل والاستهلاك.** تحميل المواقع حتى 20,000 ثم بناء options وchips كلها في DOM قد يثقل الأجهزة. التوصية P1: لا تغيّر ذلك إلى pagination عمياء قبل فهم حاجة barcode؛ الأفضل تحميل المواقع المخصصة فقط من الخادم أو استخدام search/drawer افتراضي عند كثرة المواقع. القبول: زمن boot وفتح barcode ضمن baseline مقاس على جهاز ميداني ممثل.

## 8. Summary

Counter الحالي يملك أساساً قوياً للحفظ الآمن والعمل دون اتصال، ويحقق كثيراً من متطلبات barcode/location/unit/session بالفعل. إعادة التصميم المطلوبة هي تقليل الواجهة لا إعادة بناء قاعدة البيانات: عملية واحدة، موقع واحد، باركود واحد في كل مرة، كمية واضحة، حفظ قابل للتتبع، وسلة مراجعة مرتبة حسب الرف.

الأولوية التنفيذية هي: إزالة كشف leaderboard والتبويبات من المسار، حسم scope العملية والموقع server-side، بناء شريط حالة موحد، ترتيب السلة بالموقع، ثم تقوية fast mode وunit barcode. بعد ذلك فقط تُراجع الفهارس أو أي migration. لا يوجد في الدليل الحالي ما يثبت ضرورة جدول جديد.

## References

[1]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/refs/heads/main/countflow.html "CountFlow Counter source"
[2]: https://raw.githubusercontent.com/papamohammed77-glitch/erp-frontend/refs/heads/main/companies/company-1/sales/pos.html "ERP POS reference source"
[3]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/refs/heads/main/Reports/CONSTITUTION.md "CountFlow Constitution"
[4]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/refs/heads/main/CURRENT_STATE.md "CountFlow current state"
[5]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/refs/heads/main/Reports/FINAL_EXECUTION_REPORT_LVE-2026-12-01-OPERATIONS-TASK-WORKFLOW.md "Operations workflow execution report"
[6]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/refs/heads/main/Reports/FINAL_EXECUTION_REPORT_LVE-828.md "Latest CountFlow execution report LVE-828"
[7]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/refs/heads/main/Reports/FINAL_EXECUTION_REPORT_LVE-827.md "CountFlow roles execution report LVE-827"
[8]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/refs/heads/main/Reports/FINAL_EXECUTION_REPORT_LVE-826.md "CountFlow roles modal execution report LVE-826"

## الخطوات العملية لتنفيذ وتبسيط الواجهة الرئيسية. أفضل طريقة هي إزالة التعقيد تدريجياً دون حذف وظائف قاعدة البيانات أو كسر المعرفات التي يعتمد عليها JavaScript.
1. تثبيت النسخة الحالية قبل التعديل
قبل أي تغيير:
تحقق من الفرع main والـSHA الحالي.
احفظ نسخة مرجعية من countflow.html.
شغّل فحصاً آلياً للمعرفات:
عدم وجود duplicate IDs.
استخراج JavaScript وتشغيل node --check.
لا تعدّل قاعدة البيانات أو RPCs في هذه المرحلة.
سجل المعرفات التي يجب إبقاؤها مؤقتاً، مثل:
barcode
locationBarcode
location
unit
quantity
saveBtn
counterCartItems
fastMode
pauseCounterBtn
resumeCounterBtn
الهدف هو تبسيط العرض أولاً، وليس إعادة بناء المنطق.
2. اعتماد الواجهة الرئيسية الجديدة
اجعل الشاشة الأساسية تحتوي فقط على هذه المناطق:
text
Header
 ├─ اسم التطبيق
 ├─ اسم العملية والجلسة
 └─ حالة الاتصال والمزامنة

Active Location
 ├─ الموقع الحالي
 └─ زر تغيير الموقع

Barcode Workbench
 ├─ barcode
 ├─ camera
 ├─ product summary
 ├─ unit
 ├─ quantity
 └─ save and next

Current Location Cart
 ├─ المحفوظ
 ├─ بانتظار المزامنة
 └─ المسودة الحالية
في countflow.html، الواجهة الأساسية يجب أن تبدأ فعلياً من:
sessionName
sessionStatus
locationBarcode
barcode
productPanel
unit
quantity
saveBtn
counterCart
أما المعلومات الثانوية فتُنقل خارج المسار الرئيسي.
3. إزالة لوحة gamification من الواجهة الأساسية
العناصر التي يجب إخفاؤها أولاً:
HTML
<div class="panel gamification-summary">
وكذلك:
HTML
<div id="tab-achievements">
لا تحذف الدوال مباشرة في أول مرحلة، بل نفذ الآتي:
أخفِ gamification-summary من HTML أو انقله إلى قسم الحساب.
أزل زر:
HTML
<button data-tab="achievements">
أوقف الاستدعاء الدوري:
JavaScript
setInterval(() => {
  if (!document.hidden) refreshGamification({quiet:true});
}, 20000);
أوقف الاستدعاءات التالية من activateMembership وsaveCount:
JavaScript
refreshGamification({quiet:true})
لا تحذف renderGamification أو clearGamification حتى تتأكد أن أي مسار قديم لا يستدعيها.
بعد نجاح الاختبارات، يمكن حذف:
refreshGamification
renderGamification
clearGamification
paintProgress
count_get_gamification_snapshot
لكن حذف RPC لا يتم إلا بعد التأكد أنه غير مستخدم في Counter أو Supervisor أو أي شاشة أخرى.
سبب الإزالة
الـleaderboard الحالي يعرض بيانات عدّادين آخرين، وهذا لا يتفق مع خصوصية العداد. إذا كانت المكافآت مطلوبة لاحقاً، اعرض للعداد رقمه الشخصي فقط داخل صفحة الحساب، دون أسماء أو ترتيب بقية الفريق.
4. تحويل التبويبات الخمسة إلى مسار رئيسي وقائمة ثانوية
الوضع الحالي يعرض:
الجرد
مهام إعادة العد
سجلي
حسابي
إنجازاتي
اجعل العرض الرئيسي يحتوي على زر واحد فقط:
HTML
<button class="active" data-tab="count">الجرد</button>
ثم انقل البقية إلى زر ثانوي مثل:
text
المزيد
 ├─ مهام إعادة العد
 ├─ السجل
 └─ حسابي
لا تحذف الأقسام التالية:
HTML
#tab-recounts
#tab-history
#tab-account
بل اجعلها غير مرئية افتراضياً وافتحها من قائمة المزيد.
مهم
لا تنقل recounts إلى مسار منفصل بالكامل؛ زر «بدء إعادة العد» يجب أن يعيد المستخدم إلى:
JavaScript
document.querySelector('[data-tab="count"]').click()
مع تحميل المنتج والموقع المحددين.
5. إزالة projectSwitch من مسار التشغيل
العادّ يجب أن يرى عملية واحدة فقط. حالياً يعرض التطبيق projectSwitch عندما توجد عضويات متعددة.
لا يكفي إخفاء العنصر بصرياً. نفذ خطوتين:
واجهة المستخدم
استبدل:
JavaScript
$('projectSwitch').classList.toggle(
  'hidden',
  availableMemberships.length < 2
);
بمنطق واضح:
JavaScript
if (availableMemberships.length !== 1) {
  showCounterBlockedState(
    'يجب ربط الحساب بعملية جرد واحدة قبل بدء العد.'
  );
  return;
}
ثم فعّل العضوية الوحيدة فقط.
التحقق الخادمي
قبل اعتماد هذا التغيير، تحقق من أن:
count_my_project_app_memberships يعيد العضويات الصحيحة.
RPC الحفظ يرفض جلسة لا تخص العضو.
العضو لا يستطيع تبديل project_id في الطلب من المتصفح.
إذا كانت هناك حاجة حقيقية لتعدد العمليات، فلا تعرضها أثناء العد؛ اجعل الاختيار شاشة دخول منفصلة قبل فتح Workbench.
6. تبسيط الموقع النشط
احتفظ بالآتي:
HTML
<input id="locationBarcode">
<button id="findLocationBtn">
<select id="location">
لكن غيّر ترتيب الأولوية:
مسح باركود الموقع.
عرض الموقع النشط.
السماح بالـselect كبديل.
إخفاء locSiblings وlocChildren من الشاشة الرئيسية.
اجعل hierarchy داخل نافذة أو drawer يفتح عند الضغط على:
text
تغيير الموقع
ولا تسمح بتغيير الموقع عندما توجد مسودة غير محفوظة. الكود الحالي لديه حماية في applyCounterLocation، ويجب الإبقاء عليها:
JavaScript
if (product && productLocationId &&
    productLocationId !== selected.id) {
  // منع تغيير الموقع قبل الحفظ أو مسح المسودة
}
7. نقل الحقول الاختيارية إلى قسم متقدم
انقل هذه العناصر من المسار الرئيسي:
note
evidenceFile
expectedPanel
matchExpectedBtn
تصوير الرف:
shelf-camera-container
shelf-camera-button
shelf-upload-button
إلى قسم:
text
خيارات إضافية
ويكون مغلقاً افتراضياً.
لا تجعل فتحه يغير منطق الحفظ الأساسي. يجب أن يبقى المسار العادي:
text
موقع → باركود → كمية → وحدة → حفظ
استثناءات
إذا كانت صورة الدليل إلزامية في نوع عملية معين، افتح القسم تلقائياً.
إذا كانت مطابقة الرصيد مطلوبة من إعدادات الجلسة، اعرض expectedPanel فقط عند توفر الرصيد.
تصوير الرف يجب أن يبقى متاحاً، لكن لا يظهر لكل عملية عد.
8. إنشاء شريط حالة موحد
بدلاً من توزيع الرسائل بين:
syncState
queueBarrierState
counterCartStatus
assignmentHint
أضف عنصراً واحداً:
HTML
<div id="counterStatusBar" role="status" aria-live="polite">
  جاهز للحفظ
</div>
ثم أنشئ دالة موحدة:
JavaScript
function setCounterStatus(type, message) {
  var bar = document.getElementById('counterStatusBar');
  if (!bar) return;

  bar.dataset.state = type;
  bar.textContent = message;
}
الحالات الأساسية:
text
ready       جاهز للحفظ
offline     محفوظ على الجهاز — بانتظار الاتصال
syncing     جارٍ إرسال العمليات
synced      تمت المزامنة
paused      الإدخال متوقف على هذا الجهاز
blocked     لا يمكن الحفظ حالياً
error       توجد عملية تحتاج إلى مراجعة
استدعها من:
syncQueue
queueCount
pauseCounter
resumeCounter
touchPresence
handleMemberBroadcast
أحداث online وoffline
ولا تعرض رسالة «تم الحفظ» إذا بقيت العملية في IndexedDB فقط؛ استخدم:
text
تم حفظها على الجهاز — بانتظار المزامنة
9. إعادة بناء السلة لتخدم الموقع الحالي
السلة الحالية تعرض المسودة والطابور والسجلات، لكنها مرتبة زمنياً. عدّل renderCounterCart لتعرض:
text
الموقع الحالي
 ├─ مسودة غير محفوظة
 ├─ بانتظار المزامنة
 └─ محفوظة على الخادم

مواقع أخرى
 └─ إدخالات سابقة
مفتاح الترتيب يجب أن يحتوي على:
JavaScript
location_id
product_id
unit
counted_at
ولا يجوز دمج نفس المنتج إذا كان في موقعين مختلفين.
مثال:
text
A-03
 ├─ مياه 500ml — 12 قطعة
 └─ عصير — 4 كراتين

B-07
 └─ مياه 500ml — 8 قطع
لا تعرض السجلات خارج نطاق:
text
current project
current session
current member
current device
ويجب التحقق من هذا النطاق في الخادم، وليس في JavaScript فقط.
10. تحسين المسار السريع
الوضع السريع يجب أن يعمل بهذه الصورة:
text
مسح المنتج
   ↓
تحديد الوحدة تلقائياً
   ↓
التركيز على الكمية
   ↓
Enter
   ↓
حفظ أو حفظ محلي
   ↓
مسح المنتج التالي
قبل الحفظ:
JavaScript
if (fastSavePending) return;
fastSavePending = true;
أثناء الحفظ عطّل:
barcode
locationBarcode
unit
quantity
saveBtn
أزرار الكاميرا
بعد النجاح أو الحفظ المحلي:
JavaScript
clearCurrentProductDraft();
$('barcode').focus();
بعد الفشل:
JavaScript
keepCurrentProductAndQuantity();
$('quantity').focus();
لا تنتقل إلى المنتج التالي بعد خطأ غير محسوم.
11. توحيد النوافذ والتنبيهات
استبدل الاستخدام المباشر لـ:
JavaScript
window.confirm(...)
بطبقة موحدة:
JavaScript
function uiConfirm(options) {
  if (window.Swal && window.Swal.fire) {
    return window.Swal.fire({
      icon: options.icon || 'warning',
      title: options.title,
      text: options.text,
      showCancelButton: true,
      confirmButtonText: options.confirmText || 'تأكيد',
      cancelButtonText: options.cancelText || 'إلغاء',
      reverseButtons: true
    }).then(function(result) {
      return !!result.isConfirmed;
    });
  }

  return Promise.resolve(window.confirm(options.text));
}
استخدمها في:
مسح المسودة.
تأكيد فرق الكمية.
تسجيل الخروج أثناء وجود طابور.
حذف أو إلغاء صورة الرف.
ولا تستخدم SweetAlert لرسائل الحالة المتكررة؛ استخدم شريط الحالة أو toast.
12. ترتيب التنفيذ في مراحل قصيرة
المرحلة 1 — 20 دقيقة
تثبيت نسخة المصدر.
فحص IDs وJavaScript.
إضافة counterStatusBar.
لا حذف وظائف.
المرحلة 2 — 25 دقيقة
إخفاء gamification من الشاشة.
إخفاء تبويب achievements.
تعطيل استدعاء snapshot الدوري.
اختبار الدخول والحفظ.
المرحلة 3 — 25 دقيقة
إبقاء count كواجهة رئيسية.
نقل recounts, history, وaccount إلى قائمة ثانوية.
اختبار فتح كل قسم والعودة للجرد.
المرحلة 4 — 25 دقيقة
منع تعدد العمليات داخل Workbench.
إخفاء projectSwitch.
اختبار عدم إمكان تبديل project_id أثناء الجلسة.
المرحلة 5 — 25 دقيقة
تبسيط الموقع النشط.
نقل hierarchy إلى drawer.
اختبار منع تغيير الموقع مع وجود مسودة.
المرحلة 6 — 25 دقيقة
نقل الأدلة والتوقعات وتصوير الرف إلى Advanced.
اختبار العد العادي دون صورة ودون اتصال.
المرحلة 7 — 25 دقيقة
إعادة ترتيب السلة حسب الموقع ثم المنتج ثم الحالة.
اختبار نفس المنتج في موقعين مختلفين.
المرحلة 8 — 25 دقيقة
تقوية Fast Mode.
اختبار Enter مرتين، وفشل RPC، وانقطاع الشبكة، والجلسة المتوقفة.
المرحلة 9 — 20 دقيقة
توحيد SweetAlert وtoast.
اختبار النجاح والإلغاء والخطأ وفشل CDN.
المرحلة 10 — 25 دقيقة
تشغيل اختبارات RTL وmobile.
اختبار الرحلة الكاملة:
text
login
→ location
→ barcode
→ unit
→ quantity
→ save
→ next
→ offline
→ sync
→ pause
→ resume
معيار القبول النهائي
لا تعتبر التبسيط ناجحاً إلا إذا تحققت الشروط التالية:
العداد يرى عملية واحدة وموقعه المسموح فقط.
الشاشة الرئيسية لا تعرض leaderboard أو شارات أو تحليلات.
المسار الأساسي لا يتجاوز ست خطوات.
المنتج والوحدة يتحددان من الباركود دون اختيار زائد.
نفس المنتج في موقعين يظهر كسطرين منفصلين.
الحفظ دون اتصال يظهر بوضوح كحفظ محلي.
الإيقاف المؤقت لا يغير جلسة المشرف.
لا تُحذف أي عملية محفوظة عند مسح المسودة.
لا توجد تغييرات schema إلا بعد دليل صريح من قاعدة البيانات.
لا تظهر بيانات عدّاد آخر في أي جزء من Counter."

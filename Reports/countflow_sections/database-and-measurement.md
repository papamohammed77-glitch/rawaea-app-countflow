# Database, data flow, and UX measurement playbook

## 1. تنفيذ قاعدة البيانات دون تخمين

ابدأ بقراءة فقط على البيئة الصحيحة. لا تستخدم DML أو بيانات QA إلا إذا أجاز التكليف ذلك، ووسم بيانات الاختبار `QA_` واحذفها في نهاية الاختبار.

نفّذ التحقق بهذا الترتيب:

1. **Columns and types:** افحص `information_schema.columns` للجداول `count_locations`, `count_products`, `count_sessions`, `count_assignments`, `count_entries`, و`count_recount_tasks`.
2. **Constraints and indexes:** افحص `pg_constraint`, `pg_indexes`, و`pg_class` لمعرفة uniqueness، foreign keys، وindexes الخاصة بـ`project_id`, `barcode`, `sku`, `code`, وحقول الحالة.
3. **RPC contracts:** اقرأ definition وACL و`proconfig` للـRPCs الخاصة بالعضوية، scope، الحفظ، recount، cart page، وcart totals. لا تستنتج `SECURITY DEFINER`, `search_path`, أو idempotency من JavaScript.
4. **RLS:** افحص policies لكل جدول تشغيل، وتأكد من `auth.uid()`, project/member/session scope، device identity، ومنع القراءة أو الكتابة خارج assignment.
5. **Data quality:** اقرأ counts وduplicates وnulls فقط. لا تنشئ rows إذا كان staging خالياً من بيانات تشغيلية؛ سجّل أن field acceptance غير قابل للتنفيذ.

القرار الافتراضي هو `No schema change required` عندما يغطي `count_locations.code` باركود الموقع، ويغطي `count_products.barcode/sku/units[].barcode` حل الصنف والوحدة، وتمثل `count_sessions.status` حالة الخادم، وتمثل IndexedDB draft/queue حالة الجهاز. أنشئ migration فقط إذا كان الفحص يثبت فجوة محددة مثل duplicate ambiguity، غياب index يؤثر على قياس حقيقي، أو نقص integrity لا يمكن إصلاحه في التطبيق.

## 2. تدفق البيانات المقترح

```text
location scan/manual
  → resolve allowed location
  → active location context
  → item scan/manual
  → exact item barcode
  → exact SKU
  → exact unit barcode
  → text suggestion only when exact lookup fails
  → selected product + unit factor
  → quantity input / Fast Mode Enter
  → client guards: session, member, device, location, quantity
  → local draft for unsaved line
  → queue event with client_event_id/idempotency key
  → RPC count_record_entry or count_record_recount_entry
  → delete queue row only after confirmed success
  → cart/history refresh
```

حافظ على الفرق بين:

- **Draft:** سطر لم يرسل بعد، قابل للإلغاء دون حذف سجل محفوظ.
- **Queued:** حدث محفوظ محلياً وينتظر الخادم.
- **Committed:** أكدته RPC ويظهر في cart/history.
- **Rejected:** بقي في queue مع error وfailed_at ويحتاج retry أو تصحيحاً واضحاً.

اجعل resolver يعيد `{kind, product/location, unit, source, confidence, error}`. لا تجعل camera handler يعرف تفاصيل SQL؛ اجعله يمرر الرمز إلى resolver نفسه. عند تعدد النتائج لا تختَر تلقائياً. عند timeout لا تحذف queue event. اختبر retry بعد timeout للتأكد من عدم التكرار.

## 3. مقاييس نجاح UX والحل التقني

### خط أساس قبل التغيير

سجّل baseline على build ثابت، مع نفس نوع الجهاز والاتصال والكتالوج. لا تقارن mock E2E بزمن مستخدم ميداني. استخدم عينة من مهام حقيقية أو سيناريوهات محاكية متطابقة.

### مقاييس أساسية

| المقياس | التعريف | مصدر القياس | هدف قبول أولي |
|---|---|---|---|
| زمن إكمال السطر | من نجاح location/product resolve إلى queue/commit success | performance marks حول resolver وsave | انخفاض 25% دون زيادة الأخطاء |
| زمن أول scan | من focus barcode إلى exact product/unit resolution | camera/input events | انخفاض 20% |
| عدد التفاعلات | clicks/keypresses من location إلى next focus | event instrumentation محلي غير حساس | انخفاض 30% في Fast Mode |
| معدل resolver success | exact item + exact unit + location من أول محاولة | resolver result counters | ≥98% للرموز الصالحة |
| false resolution | اختيار product/location غير صحيح ثم تصحيح | test logs أو user review | صفر في السيناريوهات الحرجة |
| save rejection rate | محاولات save المرفوضة بسبب session/device/RLS/validation | structured client error code + server logs | لا زيادة عن baseline |
| queue durability | events التي بقيت بعد reload/offline/online | IndexedDB reconciliation | 100% عدم فقدان |
| duplicate commit rate | نفس client_event_id يظهر أكثر من مرة | server idempotency audit | صفر |
| sync recovery | queue event من offline إلى committed بعد عودة الشبكة | status transition timestamps | ≥99% دون تدخل يدوي |
| draft restore | مسودة تعود بعد pagehide/reload | Playwright/mobile test | 100% للحقول الأساسية |
| task completion | خطوط ناجحة من إجمالي خطوط المهمة | session/entry aggregate | زيادة مع ثبات الجودة |
| error recovery time | من sync failure إلى successful retry | queue status timestamps | انخفاض 30% |

الأهداف أعلاه أهداف قبول أولية وليست حقائق عن النظام. عدّلها بعد baseline حقيقي.

### تصميم المقارنة

استخدم مقارنة قبل/بعد على نفس السيناريو:

1. **Control:** النسخة الحالية، نفس session/location/catalog وحالة اتصال محددة.
2. **Treatment:** النسخة ذات status bar وFast Mode وlive cart وresolver orchestration.
3. نفّذ السيناريوهات: online exact item، unit barcode، location camera، offline save، failed sync، resume draft، ambiguous text search، revoked device.
4. استخدم median وp90 للزمن، لا المتوسط وحده. افصل Android/iOS وسرعة الشبكة.
5. راقب safety guardrails: duplicate commits، wrong location، wrong unit، dropped queue، RLS leakage، وغياب focus.
6. لا تعتبر تحسن الزمن نجاحاً إذا زادت أخطاء الوحدة أو الموقع أو الإدخالات المكررة.

### اختبار ميداني

اختبر مع عدّادين أو أكثر على عملية حقيقية مصرح بها، وسجّل فقط identifiers غير حساسة وtimestamps وevent types. اجمع بعد كل جلسة ثلاثة أسئلة قصيرة: وضوح الموقع، وضوح حالة الحفظ، وسهولة الانتقال للصنف التالي، بمقياس 1–5. اعتبر التحسين فعلياً عندما يتحسن الزمن والتفاعلات ووضوح الحالة معاً، ولا تعتمد على انطباع بصري منفرد.

### شروط الإغلاق

أغلق الحل فقط عندما:

- لا توجد زيادة في duplicate commits أو queue loss.
- location/item/unit resolution يمر بالسيناريوهات المحددة.
- status bar يميز draft وqueued وcommitted وrejected.
- Fast Mode يحافظ على session/member/device/discrepancy guards.
- live cart لا تسمح بتعديل append-only entry.
- migration decision موثق كـ`No schema change required` أو مرتبط بدليل schema محدد وrollback.
- Unit وPlaywright وquality gate تمر، ثم يثبت field acceptance على جهاز حقيقي عندما تتوفر بيانات تشغيلية.

---
name: countflow-counter-ux-audit
description: تدقيق UX وتقنية قابل لإعادة الاستخدام لتطبيقات CountFlow Counter أو تطبيقات الجرد المشابهة. استخدمها عند تحليل شاشة العداد، مقارنة تطبيق تشغيل سريع بمرجع POS، تتبع scan-to-save/offline flow، تحديد فجوات schema/RPC، أو إعداد خطة تحسين ومقاييس قبول ميداني.
---

# CountFlow Counter UX audit

نفّذ تدقيقاً قائماً على الأدلة لتطبيق عدّ ميداني. ركّز على رحلة `location → scan → unit → quantity → save → next`، ولا تحول التقرير إلى نصائح UX عامة.

## سير العمل

1. اقرأ التكليف كاملاً، ثم اقرأ المصدر المستهدف كاملاً وبالترتيب. إذا كان المصدر مقسماً، احتفظ بأرقام الأسطر الأصلية داخل كل قسم.
2. اقرأ دستور المشروع، سجل الحالة، وآخر تقرير تنفيذ ذي صلة قبل اقتراح تعديل أو schema change.
3. اقرأ مرجع POS أو picker قراءة كاملة. استعر نمط السرعة والتنظيم فقط؛ لا تنسخ الأسعار أو الدفع أو المرتجعات أو الخزينة إلى Counter.
4. استخرج من المصدر: IDs، الدوال، event handlers، RPCs، استعلامات الجداول، IndexedDB/localStorage، camera/barcode paths، وService Worker/cache hooks.
5. صنّف كل حقيقة بإحدى العلامات: `CODE VERIFIED`, `DATABASE VERIFIED`, `DOCUMENT ONLY`, `UNKNOWN`, أو `requires verification`.
6. اكتب لكل قسم: ملخصاً، مصادر التعقيد، احتكاك `scan → qty → save → next`، الفجوة مقابل POS، والفجوة مقابل الرؤية، مع أرقام الأسطر.
7. ابنِ خريطة تدفق كاملة من barcode/location إلى local draft/queue إلى RPC إلى cart/history، مع تحديد نقاط الفشل وإعادة المحاولة.
8. افصل state الخادم عن state الجهاز: session/assignment/device approval مقابل draft/queue/local pause.
9. افحص التكرار والخمول قبل اقتراح الحذف. اعتبر العنصر `DORMANT CANDIDATE` حتى يثبت grep على المصدر والاختبارات غياب المستهلكين.
10. صمّم الحل في طبقات: تركيب الواجهة، state/resolver refactor، تحقق قاعدة البيانات، ثم polish. اجعل كل مرحلة ≤30 دقيقة.
11. لا تقترح migration أو RPC جديداً لمجرد تحسين الواجهة. استخدم schema الحالي أولاً، واقترح read-only verification قبل أي DDL.
12. ضع مقاييس قبل/بعد قابلة للملاحظة: زمن إكمال السطر، عدد التفاعلات، أخطاء resolver، فشل المزامنة، استرجاع المسودة، وإتمام المهام. اربط كل metric بمصدر قياس واختبار قبول.
13. أنشئ تقرير Markdown بعنوان `CountFlow Counter App — Deep UX Audit`، مع مراجع قريبة من الادعاءات وقسم `References` في النهاية.
14. تحقّق من وجود الأقسام السبعة، Data Flow، State Management، Duplicate Logic، Missing Logic، Dead Code، wireframe، pseudocode، status bar، tab simplification، Fast Mode، location camera، implementation plan، database requirements، risks، وقياس النجاح.

## قواعد قرار قاعدة البيانات

- اعتبر `count_locations.code` مرشحاً أولياً لباركود الموقع، و`count_products.barcode`, `sku`, و`units[].barcode` مرشحات باركود الصنف والوحدة فقط إذا أثبتها المصدر.
- اعتبر `count_sessions.status` حالة الخادم، وIndexedDB `counter_state` مسودة الجهاز، وIndexedDB `queue` أحداثاً تنتظر المزامنة. لا تنشئ `session_state` جديداً دون دليل.
- افحص `information_schema.columns`, `pg_constraint`, `pg_indexes`, definitions/ACL/RLS للـRPCs قبل أي migration.
- تحقق من uniqueness وnullability وJSON shape وidempotency وserver-side validation. لا تثق في factor أو base quantity المحسوب في العميل قبل قراءة RPC.
- إذا كانت الأعمدة والعقود الحالية كافية، اكتب صراحة: `No schema change required`، واذكر ما بقي `requires verification`.

## قواعد الحل المقترح

- اجعل Today بوابة اختيار العملية فقط، ثم اعرض شاشة Count واحدة.
- اجعل location context ثابتاً، وbarcode hero، وquantity focus، وlive cart ظاهراً أثناء العد.
- وحّد connection، sync، session، device، draft، وpause في `renderCounterStatus(state)` دون حذف الحراس القديمة قبل اكتمال الاختبارات.
- اجعل Fast Mode عقداً صريحاً: exact resolve → quantity → Enter → save/queue → next focus.
- أعد استخدام camera runtime الحالي للصنف والموقع. لا تنشئ scanner ثانياً.
- اجعل cart تفاعلية للعرض وإعادة التركيز فقط إذا كان السجل append-only؛ استخدم recount لأي تصحيح.

## شكل الإخراج

استخدم هذا الهيكل:

```markdown
# CountFlow Counter App — Deep UX Audit
Date / Consultant

## 1. Executive summary
## 2. Section-by-section audit
### 2.1 Section 1 ...
...
### 2.7 Section 7 ...
## 3. Cross-section analysis
### 3.1 Data Flow
### 3.2 State Management
### 3.3 Duplicate Logic
### 3.4 Missing Logic
### 3.5 Dead Code
## 4. The complete solution
### 4.1 Screen Layout
### 4.2 Barcode Resolution Logic
### 4.3 Status Bar Unification
### 4.4 Tab Simplification
### 4.5 Fast Mode
### 4.6 Location Camera
### 4.7 Complexity Removal Plan
## 5. Implementation plan (phased)
## 6. Database requirements
## 7. Risks and recommendations
## 8. Success measurement
## References
```

اكتب الجمل التقنية المرتبطة بالدوال والسطور مباشرة. لا تضع ادعاء schema أو RPC غير مقروء تحت `CODE VERIFIED`. اقرأ `references/database-and-measurement.md` عند إعداد خطة قاعدة البيانات أو مقاييس UX.
# تقرير تنفيذ G2 — إعادة بناء إدارة العمليات

**التاريخ:** 22 ديسمبر 2026  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow`  
**الفرع:** `main` فقط  
**قاعدة البيانات:** `rawaea-staging` — `hfzznsiprnwkpayskzhu`  
**HEAD قبل تقرير الإغلاق:** `bd5d88b4ec8cad6c469074ff4e30d89a3b824c0d`

## 1. النتيجة التنفيذية

- أعيد بناء قائمة العمليات، وأضيفت صفحتا المعاينة والتحرير، وأضيفت RPCs جديدة دون تغيير الجداول أو الأعمدة أو سياسات RLS.
- **مكتمل مصدريًا:** قائمة Operations، صفحة Preview، صفحة Edit، وربط الدوال على الواجهة.
- **RPC A — اختبار تشغيل:** PASS بعد إصلاح اسم عمود في migration تصحيحية؛ استدعاء قراءة فقط أعاد صفًا واحدًا: المتوقع 100، المعدود الفعّال 80، الفرق -20، موقع واحد.
- **RPC B / إعدادات / حذف — التنفيذ والنشر:** PASS من حيث إنشاء الدوال والتحقق من ACL/SECURITY؛ **اختبار معاملات تحديث/تدقيق فعلي:** UNKNOWN، لم يُنفّذ عبر جلسة Owner مصادق عليها.
- **اختبارات المصدر:** اجتازت خطوة Unit/source-contract في آخر تشغيل معروف. **اختبارات المتصفح العامة:** بقيت قيد التشغيل عند آخر قراءة؛ لا أسجل CI كاملًا PASS.
- **Golden QA_G2:** NOT RUN. لم تُنشأ بيانات QA_G2 ولم تُنفّذ حالة الصنف في موقعين. فحص البادئة أظهر صفرًا من صفوف QA_G2 في نطاق الجداول التي جرى فحصها.
- **Owner CLICK_OK:** PENDING. لم يتوفر تبويب Admin متصل بحساب المالك لإتمام القبول البصري الحقيقي.

## 2. التغييرات قبل / بعد

| الجزء | قبل | بعد |
|---|---|---|
| قائمة العمليات | 4 بطاقات KPI، مرشح متقدم مطوي، 6 أعمدة وصف قابل للنقر | لا بطاقات KPI، مرشحات في صف واحد، عنوان «العمليات»، 8 أعمدة تشمل 👁 و✎، النقر على الصف معطل |
| دفتر المالك المركزي | دفتر عام وHeatmap داخل Operations | أزيلت اللوحة وجلبها؛ تفاصيل العملية وسجلها التشغيلي بقيت |
| المعاينة | لا توجد صفحة كاملة مستقلة | صفحة «سجل العد والفروقات» ببحث ومرشحات وفرز وترقيم وتفاصيل المواقع |
| التحرير | لا توجد صفحة مستقلة ولا RPC تحديث مخصصة | صفحة تحرير مستقلة وحفظ وإسناد فرق/أفراد وحذف مقيد |
| التصدير | ملف Full متاح من مسار التصدير السابق | واجهة وزر Full XLSX مقيدان بحالة completed |
| التحديث الحي | غير متاح في هذه الصفحة | polling كل 4.5 ثانية للجلسات غير المكتملة |

## 3. مواقع التغييرات وأرقام الأسطر

الأرقام أدناه محسوبة من محتوى الملفات على HEAD `bd5d88b4ec8cad6c469074ff4e30d89a3b824c0d`:

- `countflow-admin.html`:
  - قسم قائمة العمليات: 783–852.
  - قسم صفحة التحرير: 852–884.
  - قسم صفحة المعاينة: 884–917.
  - `renderGlobalOperations()` ومعالجات القائمة: 3191–3381.
  - منطق المعاينة/التحديث الحي/الكاميرا/الإغلاق: 3845–4210.
  - منطق التحرير والحفظ والحذف: 4042–4210.
- `database/migrations/20261222030000_countflow_operations_redesign_g2_v1.sql`:
  - RPC A: 57–378.
  - RPC B: 379–274.
  - RPC إعدادات العملية: 275–4.
  - RPC الحذف المقيد: 5–498.
- `database/migrations/20261222033000_countflow_operations_g2_live_variance_expected_alias_fix.sql`: 5–227.
- `tests/unit/countflow-quality.test.mjs`: اختبارات G2 الجديدة/المحدثة تبدأ عند الأسطر:
  - 867: `Admin Operations register uses eight columns`
  - 1456: `Operations no longer renders`
  - 2853: `Admin Operations row navigation is disabled`
  - 2940: `Admin Operations section has one root`
  - 5547: `G2 Operations tab has inline filters`
  - 5557: `G2 RPC A source aggregates`
  - 5573: `G2 RPC B and delete enforce`
  - 5586: `G2 Preview page implements`
  - 5596: `G2 Edit page copies`
  - 5606: `G2 Preview and Edit source`

## 4. RPCs وSQL والأمن

1. `count_operation_live_variance(uuid,uuid,uuid,text,text,integer,integer)`
   - `SECURITY INVOKER`، ويقرأ من `counting_private.session_effective_counts` لا من جمع أحداث `count_entries` الخام.
   - يربط الرصيد الدفتري من `count_expected_balances` على مستوى الصنف × الموقع، ويجمع إلى صف واحد لكل صنف.
   - يعيد توزيع الكمية على المواقع في JSON، ويحدد التكرار عندما يتجاوز عدد المواقع المعدودة واحدًا.
   - بحث باركود/اسم، فرع/موقع، حالة، وحدود Paging بحد أقصى 500.
2. `count_update_operation_v1(uuid,text,uuid,uuid,date,text)`
   - Owner-only، `SECURITY INVOKER`؛ يتحقق من العميل المرتبط بالمشروع ولا يسمح بنقل المشروع إلى عميل آخر.
   - يحدّث الاسم والفرع وتاريخ البداية والتعليمات، ويقفل الفرع/البداية بعد بدء العد.
3. `count_update_operation_settings_v1(...)`
   - Owner-only، `SECURITY INVOKER`؛ يقتصر على الجلسات المخططة، ويثبت صحة المنطقة الزمنية والنوع والإعدادات وموقع الفرع.
4. `count_delete_operation_v1(uuid)`
   - Owner-only، `SECURITY INVOKER`؛ يرفض حذف أي جلسة ليست planned أو لها أي سجل/رصيد/استيراد/إسناد/تسوية/صورة/تكلفة مرتبطة.
   - حذف Hard Delete للعملية المخططة الخالية فقط؛ لم أسمّه أرشفة، لأنه لا يوجد حقل أرشفة في الجدول ولا تغيير Schema مسموح.

**ACL:** تحققت من أن الدوال الأربع SECURITY INVOKER، مع EXECUTE لـ`authenticated`، ومنع `anon` وPUBLIC. لم تُضعف أي سياسة RLS. لا توجد تغييرات Tables/Columns أو جداول جديدة.

**Audit:** جدول التدقيق ومشغل `countflow_audit_row_change` موجودان على `count_sessions`؛ تحديث/حذف الصف يمر عبر المشغل. لم أنفذ معاملة تعديل حقيقية لإثبات Audit row لـG2.

## 5. دورة إغلاق الجلسة

زر «إغلاق الجلسة نهائيًا» لمالك المنصة فقط. المسار في الواجهة:
1. إيقاف الجلسة النشطة إلى paused.
2. استخدام آخر reconciliation computed أو استدعاء `count_reconcile_session`.
3. اعتماد الجولة بواسطة `count_approve_reconciliation`.
4. إكمال الجلسة عبر `count_transition_session(...,'completed')`.
5. فتح نافذة Excel بعد نجاح الإغلاق فقط.

تبقى حواجز الخادم الحالية قائمة؛ لم يتم تجاوز queue/recount/critical-alert checks. رفض أي خطوة يوقف بقية التسلسل ويعرض الخطأ.

## 6. الاختبارات وQA

- اختبارات المصدر: آخر حالة معروفة لخطوة Unit/source-contract هي PASS، وتشمل التغييرات الجديدة أعلاه.
- فحوص JS وEdge وCloudflare Pages في آخر دورة: PASS.
- اختبارات المتصفح العامة: IN_PROGRESS عند آخر قراءة؛ غير محسوبة PASS.
- اختبار RPC A الحي: PASS بعد تصحيح مرجع `expected_quantity`؛ الاستدعاء كان SELECT فقط على بيانات جلسة موجودة.
- Golden سيناريو موقعين / صنف واحد: NOT RUN.
- RPC B update + audit وRPC الحذف: لم تنفذ معاملات QA فعلية عبر Owner؛ لذلك نتائجها التشغيلية UNKNOWN.
- `QA_G2_` rows: 0؛ لم تُنشأ سجلات اختبار ولم يكن هناك تنظيف سجلات G2 مطلوبًا. هذا لا يثبت سيناريو التكرار.

## 7. قيود وفجوات معروفة

- القيود الدفترية على مستوى الصنف × الموقع؛ RPC يجمّعها في مستوى الصنف ويطبق فلترة الفرع/الموقع.
- الإدخالات ذات `product_id IS NULL` (باركود مجهول لم يُحل بعد) لا تظهر في مصدر `session_effective_counts` وبالتالي لا تظهر في جدول Preview الحالي.
- فرز الأعمدة Client-side على الصفحة المعروضة، وليس فرزًا عالميًا عبر جميع صفحات الخادم.
- تلميح إجمالي العملية أثناء ترشيح رف يستند إلى استدعاء صفحة أولى محدودة؛ قد لا يغطي كل الأصناف إذا تجاوز العدد حد الصفحة.
- RPC لا يعيد `currency_code`؛ لذلك لا تعرض صفحة المعاينة عملة تكلفة الوحدة.
- الأعمدة المالية في Preview تُعرض للمالك فقط.
- صفحة التحرير تقفل إعدادات الهيكل/الجدولة بعد بدء العد وفق حواجز الخادم؛ لا يمكن إتاحة كل الحقول في كل حالات الجلسة بأمان.
- حفظ Edit سلسلة استدعاءات RPC مستقلة وليست معاملة ذرية واحدة؛ عند فشل خطوة لاحقة قد تكون خطوة سابقة قد ثبتت. يلزم فحص الحالة قبل إعادة المحاولة.
- الحذف ليس أرشفة؛ يقتصر على عملية مخططة خالية من أي تاريخ مرتبط.

## 8. الملفات المتأثرة

- `countflow-admin.html`
- `tests/unit/countflow-quality.test.mjs`
- `database/migrations/20261222030000_countflow_operations_redesign_g2_v1.sql`
- `database/migrations/20261222030500_countflow_operations_redesign_g2_settings_validation_v1.sql`
- `database/migrations/20261222033000_countflow_operations_g2_live_variance_expected_alias_fix.sql`
- `CURRENT_STATE.md`
- `Reports/00_TAKEOVER_CARD.md`
- `Reports/TASK_G2_OPERATIONS_REDESIGN_REPORT.md`

لم تُعدّل تطبيقات Counter أو Supervisor أو Control ولا P1 ولا التبويبات الأخرى. لم تُعدّل جداول أو سياسات قاعدة البيانات.

## 9. Commits

- `44e976ec01b5910b975f36b061c2561402f11348` — RPCs والتحقق وSQL migrations.
- `fc95c38edd63024a8d3abbb99da287a257ba1a38` — قائمة Operations.
- `cd39b07a931627e592fc61b9e9008e5bd4e41786` — صفحة Preview.
- `7c01c318bf6ec6ba3885bf9e1f94adc66c7d71d7` — صفحة Edit.
- `22134a335841296808e12576ec9aec703349b901` — اختبارات G2 وتصحيح CSS.
- `915b4b3dce56eaca449f9556bcbc59100fa67a3c` — تصحيح escaping للاختبارات.
- `b76362db1de6d9974e37e48d2b6f49320f19d956` — صلاحية المالك لإسناد الفرق وتصحيح اختبار الأزرار الديناميكية.
- `52ba6f3872a8611a24d48db53b9bb1110d692b3f` — إصلاح SQL alias الفعلي في RPC A.
- Commit متابعة لاحق: تحصين assertion للـhotfix؛ يُعتمد SHA الحالي من رأس `main` أعلاه.
 
## 10. الرجوع (Rollback)

- رجوع الواجهة: Revert لالتزامي قائمة Operations وPreview وEdit، ثم Revert لالتزامات إصلاح الواجهة/الاختبارات حسب الحاجة.
- رجوع قاعدة البيانات: Git revert وحده لا يعكس migrations المطبقة على Supabase. يتطلب الرجوع تنفيذ `CREATE OR REPLACE FUNCTION` بالتعريف السابق أو `DROP FUNCTION` للتواقيع الجديدة بعد التأكد من عدم اعتماد أي كود عليها.
- لم تُنفذ تغييرات جداول أو RLS؛ لا يوجد rollback خاص بهما.
- لا تحذف بيانات تشغيلية أثناء rollback.

## 11. قرار الاستلام

**المصدر والربط:** مكتملان مبدئيًا.  
**RPC A:** قراءة تشغيلية ناجحة.  
**RPC B/C:** النشر والصلاحيات مثبتة؛ التحقق المعاملي الفعلي غير منفذ.  
**Golden QA / Owner CLICK_OK / Browser E2E:** pending / UNKNOWN.  
**الحالة النهائية:** جاهز لمراجعة المالك والقبول البصري، وليس ادعاءً بأن Golden QA قد نجح.

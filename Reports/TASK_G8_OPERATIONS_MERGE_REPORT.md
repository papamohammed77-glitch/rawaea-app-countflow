
# G8 — تقرير دمج تفاصيل وتعديل العمليات

**تاريخ التحقق:** 2026-12-24  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow`  
**فرع التنفيذ:** `main` فقط  
**HEAD وقت إعداد التقرير:** `49f1b00fbdfc3d1c70dd67e460db85204b6ca997`  
**تاريخ Commit:** `2026-12-24 03:49:18 UTC`

## 1. النتيجة التنفيذية

- تم نقل محتويات نافذة «تفاصيل» وأدوات العملية إلى صفحة `tab-operation-edit` لتصبح صفحة العمل الموحدة.
- أزيلت نافذة `operationDetailModal`، وزر/وظيفة `previewOperation` القديمة، وسجل الأصناف، وآخر 10 مسحات.
- جدول العمليات يحتفظ بإجراءي «معاينة» و«تعديل».
- أضيفت قائمة عدادات موحدة تجمع الإسناد المباشر ولقطات عضوية الفرق مع إزالة التكرار حسب `member_id`.
- وضع القراءة الافتراضي يعطل حقول التعديل؛ زر «تعديل» يفعّل الحقول المسموح بها.
- حفظ معلومات العملية ما زال تسلسلياً عبر أكثر من RPC، وليس معاملة ذرية واحدة.

## 2. الملفات التي تغيرت

| الملف | نطاق التغيير |
|---|---|
| `countflow-admin.html` | صفحة Edit الموحدة، قائمة العدادات، الصلاحيات، حذف Details/Preview القديم/سجل المسح |
| `tests/e2e/smoke.spec.ts` | تحديث مسارات Details إلى Edit، تحديث اختبارات السجل، اختبار دورة الإضافة/التبديل/الإزالة، واختبار Supervisor |
| `tests/unit/countflow-quality.test.mjs` | تحديث اختبار بنية Operations وسلوك فتح الصفحة الموحدة |
| `Reports/admin_sections13/G7_VERIFY_FLOW_AUDIT.md` | حفظ تدقيق G7 السابق |
| `CURRENT_STATE.md` و`Reports/00_TAKEOVER_CARD.md` | تحديث حالة G7 قبل التنفيذ؛ تحديث G8 النهائي موثق بهذه الحالة |

## 3. البنية النهائية في صفحة Edit

| القسم | موضع المصدر الحالي |
|---|---:|
| رأس الصفحة واسم العميل للقراءة فقط | `870` |
| البيانات الأساسية | `873` |
| المشرف المسؤول | `888` |
| قائمة العدادات الموحدة | `897` |
| مؤشرات العملية ومؤشرات الأعضاء | `903` |
| دورة الجلسة | `907` |
| الاستيراد | `909` |
| التسوية ونتائج الجرد | `921` |
| التصدير وسجل الملفات | `917` |
| الخيارات المتقدمة | `922` |
| الحذف المقيّد | `939` |

## 4. قائمة العدادات الموحدة

- مصدر القائمة: `count_assignments` و`count_session_teams` و`count_session_team_members`.
- إزالة التكرار: خريطة حسب `member_id`.
- مصدر العرض: اسم الفريق أو «مباشر»، ويمكن إظهار المصدرين إذا كان العضو مرتبطاً بالطريقتين.
- المرشحون: عضويات المشروع فقط، ويُطبق عليها `memberCanCount`.
- إضافة: `count_assign_member_to_session(p_session_id,p_member_id)`.
- إزالة: `count_rotate_session_member(...,p_action='pause')`.
- تبديل: `count_rotate_session_member(...,p_action='replace',p_replacement_member_id)`.
- تُحتفظ سجلات الإسناد/العد السابقة؛ لا يستخدم مسار القائمة حذفاً لسجل العد.
- موضع العرض والوظائف: `3453`، `4013`.

## 5. مصفوفة الصلاحيات

| القسم/الفعل | Owner | Supervisor المعيّن | Monitor |
|---|---|---|---|
| البيانات الأساسية | تعديل | قراءة فقط | قراءة فقط |
| المشرف | وفق صلاحية إسناد المشرف | وفق صلاحيات المشروع | قراءة فقط |
| العدادات | إضافة/إزالة/تبديل | وفق `team.manage` و`operation.manage` | قراءة فقط |
| KPIs | قراءة | قراءة عند كونه المشرف المعيّن | وفق الصلاحية |
| التسوية | قراءة | قراءة وفق RLS | قراءة وفق `control.read` أو صلاحيات التسوية |
| دورة الجلسة | إدارة حسب الصلاحيات | مخفية عن المشرف المعيّن في صفحة الإسناد | عرض/إدارة وفق صلاحيات Workflow |
| Import / Export | متاح | مخفي | مخفي |
| Advanced / Delete | Owner فقط | مخفي | مخفي |

مرجع الصلاحيات: أدوار قاعدة البيانات الحية التي تتضمن `team.manage` و`operation.manage` لدور Supervisor؛ كما أن سياسات RLS للتسوية والتكلفة تبقى خارج هذا التعديل.

## 6. العناصر التي أزيلت

| العنصر | نتيجة فحص المصدر |
|---|---|
| `operationDetailModal` | `REMOVED` |
| `previewOperation` القديمة | `REMOVED` |
| `operationEntryLedger` | `REMOVED` |
| `operationRecentEntries` | `REMOVED` |
| `loadOperationRecentEntries` | `REMOVED` |
| زر `data-operation-details` | `REMOVED` |

## 7. وضع القراءة والتعديل

- فتح صفحة Edit يبدأ بوضع القراءة: `operationEditSetMode(false)`.
- زر Edit يفعّل وضع التعديل.
- الحقول الأساسية لا يحررها غير المالك.
- عمليات الإسناد المباشرة تنفذ عبر RPCs مستقلة، وحفظ معلومات العملية/المشرف/الفرق يتم بالتتابع.
- **مخاطرة موثقة:** إذا نجح RPC ثم فشل RPC لاحق، قد تكون بعض تغييرات العملية قد حُفظت قبل فشل بقية الحفظ؛ لذلك العملية ليست Atomic.

## 8. التحقق الآلي

**GitHub Actions على HEAD الحالي:** CountFlow quality gate: completed/failure (#1509); CountFlow Counter Quality: completed/failure (#750)

**حالة اختبارات G8:** FAIL — توجد نتيجة فشل في Actions على HEAD الحالي.

**تكرار تعريفات وربط عناصر وضع التعديل:**
- `operationEditSetMode`: 1
- `operationEditCanAssignTeam`: 1
- `operationEditCanManageCounterRows`: 1
- زر Edit: 1
- زر Add Counter: 1
- بحث الإضافة: 1
- بحث التبديل: 1

القيمة المتوقعة لكل عنصر أعلاه = 1. نتيجة الفحص البنيوي: PASS.

## 9. Golden QA

**الحالة:** NOT RUN. لم أُنشئ سجلات QA_G8_ أو أعدّل بيانات تشغيلية في قاعدة البيانات خلال هذه المهمة. السبب: بيئة المصادقة المتاحة لم تقدم جلسة دخول ثانية قابلة للتحقق لحساب Supervisor منفصل عن المالك، ولم أختلق حساباً أو أستخدم هوية موظف حقيقية على أنها حساب اختبار.

**استعلام قراءة فقط عن بادئة QA_G8_ في الجداول المستهدفة:**
```
UNKNOWN — TypeError: rows.map is not a function
```

**نتيجة صفر السجلات:** UNKNOWN — no QA rows were created by this task, but the final database count result was not confirmed.

لا يوجد ادعاء بأن اختبار Owner/Supervisor حقيقي أو أن حفظ الاسم/الإسناد قد تم التحقق منه على بيانات QA فعلية.

## 10. التحذيرات والقيود

1. لم يُنفذ Golden QA في Supabase.
2. اختبارات Playwright وCI على HEAD `49f1b00…` أصبحت PASS؛ مع ذلك لا تُعامل Mock Supervisor E2E على أنه authenticated Golden QA.
3. الحفظ المتسلسل غير ذري كما سبق.
4. لم تتغير الجداول أو سياسات RLS أو RPCs الخلفية أو تطبيقات Counter/Supervisor/Control أو Items/Clients/Users.
5. تغييرات Excel Images وVariance وCost Import وCost RLS مستثناة عمداً لأنها G9.

## 11. سجل التغييرات والرجوع

التغييرات نُفذت على `main` عبر commits صغيرة تشمل:
- حفظ G7-VERIFY وتصحيح رأس Card.
- إزالة حقل العميل المعطل.
- دمج المحتوى في صفحة Edit.
- توحيد قائمة العدادات.
- إزالة Details والطباعة القديمة وسجل المسح.
- تحديث اختبارات الوحدة وPlaywright.
- تصحيحات لاحقة لربط الأحداث وقراءة الصلاحيات.

يمكن الرجوع عن كل وحدة على حدة باستخدام `git revert <commit_sha>` بترتيب عكسي، مع مراجعة تعارضات الملفات الناتجة وعدم إعادة نشر تغييرات غير متوافقة.

## 12. الحكم

**Details → Edit merge:** SOURCE STRUCTURE PASS  
**Unified counter list:** SOURCE PASS; Browser E2E PASS — Owner / Supervisor mock scenarios, including Add / Replace / Remove.  
**Read mode:** SOURCE PASS; Browser E2E PASS — default read-only fields and role-scoped editing.  
**assignmentOnly:** SOURCE PASS; mock Supervisor Browser E2E PASS; authenticated real Supervisor login QA NOT RUN.  
**Unit / Source Tests:** PASS — 340/340 في Quality Gate #1524 وCounter Quality #765.  
**Browser E2E:** PASS — Quality production: 64 passed / 5 skipped؛ Counter local browser: 63 passed / 6 skipped.  
**Cloudflare Pages parity:** PASS — check مكتمل على `49f1b00fbdfc3d1c70dd67e460db85204b6ca997`.  
**Golden QA:** NOT RUN — لا توجد جلسة Supervisor حقيقية أو بيانات QA فعلية في Supabase ضمن هذه المهمة.  
**QA_G8 database prefix count:** UNKNOWN — الاستعلام النهائي السابق لم ينتج count موثوقاً.  
**CLICK_OK readiness:** NO — نجاح CI وMock E2E لا يغني عن Golden QA ومصادقة Supervisor الحقيقية.

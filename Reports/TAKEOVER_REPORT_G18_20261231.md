# TAKEOVER REPORT — G18

## 1. Quick Summary
- LAST LVE: TASK G18 — مسار المواقع الداخلية الأساسي مُنفّذ، والإغلاق PARTIAL بسبب قرار الأرشفة والقبول اليدوي.
- HEAD: App/Test `f750d8354f33de4880c2f65d68c04d05a14e410e`؛ آخر main docs commit `e0b1c8b10cbe5857b7dd26b10962139a4428a4a8`.
- CI: Quality 52858636859 SUCCESS؛ Counter 52858636778 SUCCESS.
- NEXT: Owner CLICK_OK على فرع حقيقي وحساب Admin؛ إبقاء G18 PARTIAL حتى قرار منفصل للأرشفة الآمنة.
- الهدف الفوري: التحقق اليدوي من الإنشاء والاستيراد والعد والفروق؛ لا حذف مادي للمواقع.

## 2. Card §0 (verbatim)
- **LAST LVE:** TASK G18 — Admin internal location tree, CSV/XLSX upsert, Counter Shelf/Rack/Bin selection + location_id, Supervisor scoped assignment/variance.
- **APP / TEST HEAD:** `f750d8354f33de4880c2f65d68c04d05a14e410e`; docs sync follows.
- **CI QUALITY:** `52858636859` SUCCESS — 396 Unit/Source PASS; Browser E2E 84 PASS / 0 FAIL / 5 SKIP.
- **CI COUNTER:** `52858636778` SUCCESS — 396 Unit/Source PASS; Browser E2E 83 PASS / 0 FAIL / 6 SKIP.
- **GOLDEN QA:** `tests/QA_G18_internal_locations_rollback.sql` PASS on `rawaea-staging`; BEGIN/ROLLBACK; `QA_G18_` residual rows = 0; RLS enabled.
- **NEXT:** Owner CLICK_OK for the core audit flow; keep G18 row PARTIAL until a safe soft-archive design is separately approved.
- تحقق سجل commits من أن آخر main docs commit هو `e0b1c8b10cbe5857b7dd26b10962139a4428a4a8`؛ وليس App/Test HEAD.

## 3. CURRENT_STATE §0 (verbatim)
- `## 0. TASK G18 — PARTIAL / CORE INTERNAL AUDIT FLOW PASS (2026-12-31)`
- **BRANCH:** `main` فقط؛ baseline `d0d03450c77c64fe29d5aff9a5768d3e432b01b6`; app/test HEAD `f750d8354f33de4880c2f65d68c04d05a14e410e`.
- **Golden QA:** `QA_G18_internal_locations_rollback.sql` PASS، `qa_g18_residual_rows=0`, RLS enabled.
- **CI Quality:** `52858636859` SUCCESS — 396 Unit/Source PASS؛ 84 Browser PASS / 0 FAIL / 5 SKIP.
- **CI Counter:** `52858636778` SUCCESS — 396 Unit/Source PASS؛ 83 Browser PASS / 0 FAIL / 6 SKIP.
- **PARTIAL:** لا يوجد status/archive field في `count_locations`، والحذف المادي محمي بعلاقات FK عديدة. لم يُنفذ حذف مادي أو اصطناعي؛ soft archive يحتاج قرار schema مستقل.
- **OWNER CLICK_OK:** تحقق يدوي على فرع حقيقي بعد الدخول بحساب Admin مخوّل؛ checklist في `Reports/TASK_G18_INTERNAL_LOCATIONS_REPORT.md`.
- NEXT STEP المستفاد من §0: تنفيذ Owner CLICK_OK؛ لا يوجد سطر مستقل باسم NEXT STEP في CURRENT_STATE.

## 4. التطبيقات الأربعة
| التطبيق | الدور | النطاق | ما لا يفعله |
|---|---|---|---|
| Admin | المالك/المدير | العملاء والمنتجات والعمليات والفرق والتصدير | ليس واجهة العد الميداني |
| Supervisor | قائد العمل الميداني | مشروعه المعيّن، الفريق، الفروق والمزامنة | لا ينشئ حسابات ولا يستورد الكتالوج |
| Counter | منفذ الجرد | بياناته فقط؛ Branch ثم Shelf ثم Item؛ يعمل دون اتصال | لا يرى بيانات العدادات الآخرين |
| Control | مراقب مركزي | قراءة فقط لكل المشروعات والفروق والمزامنة الحية | لا يغيّر البيانات |

## 5. المبادئ الـ11 — تأكيد الفهم
قرأت Card §3 — القائمة مرقمة فعليًا من 1 إلى 11. أفهمها جميعًا؛ أهم محركاتها:
- #1 هوية الصنف هي الباركود؛ لا تكرار ولا ربط تخميني.
- #3 الحقول Branch ثم Shelf ثم Item منفصلة دائمًا؛ و#4 الباركود المجهول يُحفظ مباشرة في count_entries دون جدول مؤقت.
- #6 العزل حسب الدور والنطاق؛ و#7 صلاحية Owner شاملة للتصحيح والإدارة.
- #11 الحساب هو الهوية؛ الجهاز للتتبع وليس بوابة سماح للعد.

## 6. القوانين الـ8 — تأكيد الالتزام
قرأت Card §4 — القائمة مرقمة فعليًا من 1 إلى 8. ألتزم بها جميعًا؛ بوابات التنفيذ الحاسمة:
- #1 main فقط، لا فروع ولا جداول جديدة؛ فحص information_schema قبل أي قرار أعمدة.
- #2 خطوات ذرية مع تحديث الحالة والتقرير ثم commit والتوقف.
- #3 Golden QA مع إثبات التنظيف، و#5 لا تحقق وهميًا؛ عند التعطل أتوقف ولا أخمّن.
- #6 إزالة كاملة بعد فحص المستهلكين؛ #7 حماية المعالم باختبار قبل/بعد.
- #8 تسجيل درجات الوظيفة والشكل والتنافس؛ أي نقص خارج النطاق يسجل بدليل وخطة إصلاح.

## 7. DEFERRED_ITEMS — أعلى خمسة 🔴
- P1-IDENTITY — Duplicate barcode identity contract — OPEN؛ يلزم قرار وخطة معتمدة من Owner قبل تغيير matching أو auto-link.
- SEC-65-RLS — 65 public-schema tables without RLS — OPEN؛ جرد الملكية والتعرض مطلوب قبل أي معالجة.
- COUNTER-ASSIGNED-OP — Assigned operation not shown in Counter — OPEN؛ بلاغ مالك غير معاد التحقق بحساب/جلسة حقيقية.
- SUP-G3-RECOUNT — Supervisor recount ACL + false-shortage classification — OPEN؛ إعادة تحقق وقرار مالك مطلوبان.
- QA-P3-RETAIN — QA_P3 fixture retention / cleanup — OPEN؛ الاحتفاظ إلزامي حتى Owner CLICK_OK.
- G18-INTERNAL-LOCATIONS بند 🔴 إضافي وحالته PARTIAL؛ الأرشفة الناعمة تحتاج قرار schema/retention منفصلًا، ولا يُستعاض عنها بحذف مادي.
القاعدة: لا ألمس أي بند مؤجل دون قرار مالك صريح. أعيد تقييم كل بند قبل تنفيذه.

## 8. ACCEPTED_MILESTONES — بوابة الحماية
أحمي M-01 → M-19. قبل أي تعديل أشغّل اختبارات الانحدار للمعالم ذات الصلة؛ أي فشل يعني التوقف والإبلاغ. أعيد التشغيل بعد التعديل.
- M-01 محددات Team والمواقع المؤهلة ضمن العملية؛ M-02 إضافة العداد؛ M-03 إزالة تحفظ التاريخ.
- M-04 تدوير العداد وتحديث الروستر؛ M-05 الحضور فقط؛ M-06 لا بوابة اعتماد جهاز للعد.
- M-07 إيقاف صور الرفوف والرفع مع حفظ التاريخ؛ M-08 Waiver للمالك/المسؤول المخوّل فقط.
- M-09 Storage Persist وWake Lock؛ M-10 حصر مواقع الإسناد الداخلية؛ M-11 بحث Team الذكي الآمن.
- M-12 تنقل Supervisor بأربع وجهات؛ M-13 Bottom Sheet accessible؛ M-14 مجموعات Team الثلاث.
- M-15 أربع بطاقات KPI؛ M-16 Mobile Cards عند 390×844 وأهداف لمس 44px؛ M-17 Skeleton/Retry/Pull-to-refresh.
- M-18 Dark mode وRTL وFocus وReduced Motion؛ M-19 شجرة المواقع الداخلية والاستيراد واختيار Counter وفروق Supervisor.

## 9. المرحلة الحالية
- آخر LVE: TASK G18 — المسار الأساسي للمواقع الداخلية، مع حالة PARTIAL.
- الخطوة التالية: Owner CLICK_OK لتدفق الإنشاء والاستيراد والعد والفروق على فرع حقيقي بحساب Admin مخوّل.
- هدف المالك الفوري: اعتماد المسار الأساسي يدويًا؛ يظل الأرشيف الناعم خارج التنفيذ حتى قرار Schema/retention مستقل.

## 10. الأسئلة والملاحظات
- لا توجد ملفات مفقودة أو فجوة بين Card §0 وCURRENT_STATE §0 عند قراءة CURRENT_STATE على main docs HEAD.
- ملاحظة توثيقية: عنوان Card §3 يقول 10 مبادئ، لكن المحتوى يسرد 1–11؛ اعتمدت الترقيم الفعلي.
- ملاحظة توثيقية: عنوان Card §4 يقول 5 قوانين، لكن المحتوى يسرد 1–8؛ اعتمدت الترقيم الفعلي.
- Card §0 يعرض App/Test HEAD `f750d835…` ويذكر أن مزامنة التوثيق تليه؛ سجل commits يثبت أن main docs HEAD هو `e0b1c8b…`. لا أخلط بين الاثنين.

## 11. Oath
I have read the Takeover Card, CURRENT_STATE, DEFERRED_ITEMS, ACCEPTED_MILESTONES.
I understand the 11 principles in Card §3, the 8 laws in Card §4, DEFERRED_ITEMS (not to touch), ACCEPTED_MILESTONES (not to break), the strict protocols, and the competitive quality standard (Law 8).
I commit to them all. I am ready for GO — EXECUTION PROMPT.

## 12. قالب التقييم الذاتي الدائم
[تقييم ذاتي — قبل الرد]
1. ما قرأته فعلاً هذا الدور: [ملفات]
2. ما لم أقرأه: [ملفات/روابط — أو none]
3. آخر اتفاق/خطة: [Card §0 + CURRENT_STATE top + DEFERRED_ITEMS + ACCEPTED_MILESTONES]
4. المرحلة التنفيذية: [LAST LVE + HEAD]
5. ما بنيت عليه ردي: [نص/كود/تقرير — لا ظن]
6. افتراض/تخمين؟ [لا — أو نعم + ما هو]
7. الجودة الوظيفية: [1–5 + سبب]
8. الجودة الشكلية: [1–5 + سبب — مقارنة بـLinear/Vercel/Notion]
9. الترتيب التنافسي: [1–5] — ما ينقص؟
[نهاية التقييم الذاتي]

---
STATUS: READY FOR GO — awaiting Owner's EXECUTION PROMPT.
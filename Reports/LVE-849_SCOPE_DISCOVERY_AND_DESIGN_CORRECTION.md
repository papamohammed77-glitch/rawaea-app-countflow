# LVE-849 — تقرير اكتشاف وتصحيح تصميم ربط المشرف بالعملية

**التاريخ:** 15 ديسمبر 2026  
**الحالة:** Discovery complete / No DB schema change applied  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` — `main`  
**قاعدة البيانات:** `rawaea-staging`

## ما تمت مراجعته

- Constitution v4.1, HANDOVER_SNAPSHOT, CURRENT_STATE, خطة LVE-849 وGap Closure report.
- live information_schema/foreign keys/triggers/RLS/functions في جداول count_sessions/count_members/count_assignments/count_session_teams.
- Admin operation detail flow (`loadOperationTeam`, `memberCanCount`, `count_assign_member_to_session`).
- Supervisor authentication/project/session loading/Realtime subscriptions.
- Supabase RLS and private Realtime authorization model.

## النتيجة المعمارية

لا يوجد في المخطط الحالي رابط مستقل يربط مشرف المشروع بعملية محددة. `count_sessions` لا يحتوي حقل مشرف، ولم يظهر جدول خاص بذلك.

لم يكن استخدام `count_assignments` صحيحًا: trigger `set_count_assignment_project_id` وRPC `count_assign_member_to_session` يشترطان `count.entry.create`؛ و`count_session_teams` يكوّن لقطات فرق العدّادين. لذلك هذه الجداول ليست سجل تكليف المشرف ولا يجوز تحويل معناها.

الدستور §3 يمنع إنشاء جداول جديدة. يعتمد التصميم المصحح على إضافة حقل اختياري واحد `count_sessions.supervisor_member_id` يربط العملية بعضوية المشرف في `count_members`. القيمة تتحقق من النشاط، وتطابق project_id، وصلاحيات `app.supervisor.access`, `team.manage`, `operation.read`. لا يتم تعيين المشرف كسجل عدّاد.

## الفجوات التي ثبتت

1. `loadSessions()` يجلب كل عمليات المشروع.
2. `can_read_count_session` يفتح العمليات عبر `is_supervisor(project_id)` بمستوى المشروع.
3. Supervisor يشترك في `countflow:project:<project_id>`؛ Realtime يسمح له بقنوات المشروع والعمليات على نطاق المشروع.
4. `countflow_broadcast_changes()` يرسل تحديث الجلسات إلى جميع قنوات الأعضاء.
5. Admin لا يعرض إلا قائمة Count-capable users عبر `memberCanCount()`، ولا يوجد رابط مستقل لمشرف العملية.
6. دور Supervisor الحي يضم `app.admin.access`, `count.entry.create`, `operation.manage`, `location.manage`, `device.manage`, `export.create`, `reconciliation.approve`، وغيرها. هذا يتعارض مع حدود Supervisor في Constitution §8.

## خطأ ترحيل SQL ومحاولة الإغلاق

- تم إيداع ترحيل LVE-849 أولي يعيد استخدام `count_assignments`، ثم رفضه Supabase بسبب `42702: column reference "project_id" is ambiguous` عند `CREATE POLICY`.
- بعد مراجعة الدستور والمخطط، تبين أن التصميم ذاته غير صالح حتى بعد إصلاح الالتباس.
- حُذف الملف من `main` في commit `e81d02dfc34ed63ddfb7f80eb6146b861f40dc83` قبل أي إعادة تطبيق.
- فحص live بعد الفشل: سجل migrations لا يحتوي LVE-849؛ `to_regprocedure('counting_private.supervisor_has_session_assignment(uuid)')` = NULL؛ عمود `count_sessions.supervisor_member_id` = NULL.
- دور Supervisor بقي كما كان. لا RLS policies أو data أو assignments تغيرت بسبب تلك المحاولة.

## ما لم يتم

- لم يطبق أي تغيير DDL/RLS/RPC/Storage على Supabase.
- لم تُغير صلاحيات الدور المدمج، لأن تحديث System Role مسار Owner-only، ولا يجوز تزوير JWT/هوية Owner.
- لم يتم تنفيذ UI changes أو E2E.
- لا توجد QA rows جديدة، ولا branch أو table جديدة.

## نقطة الاستئناف الدقيقة

Phase 1 يجب أن يبدأ بترحيل صغير additive: عمود `count_sessions.supervisor_member_id` مع FK إلى `count_members(id)`، trigger تحقق من العضوية/المشروع/الصلاحية، وRPC Owner/Admin لتعيين وإلغاء المشرف. تبقى `count_assignments` و`count_session_teams` counter-only بلا تغيير. ثم يُستكمل تضييق RLS/Realtime/Storage والواجهات مع اختبارات CI.


# G20 — Phase 6 توقف مشروط: إعادة فتح المكتمل وتجميع الزمن

**التاريخ:** 2027-01-01  
**المستودع:** papamohammed77-glitch/rawaea-app-countflow · main فقط  
**Staging:** rawaea-staging · hfzznsiprnwkpayskzhu  
**القرار:** 🔴 STOP — انتظار قرار Owner. لا تعديل تطبيق أو قاعدة بيانات في هذه المرحلة.

## الأدلة الفعلية من PostgreSQL

قراءة `information_schema.columns` على `public.count_sessions` أثبتت وجود:
- `started_at timestamptz`
- `closed_at timestamptz`

ولم تُظهر:
- `end_time`
- `duration`
- `total_duration`
- حقل بداية/نهاية لكل فترة فتح أو استئناف.

تخزين الزمن المشتق من سجل التدقيق موجود، وقد أضيف في Phase 5 حساب read-only للثواني النشطة الحالية من انتقالات `count_sessions.status` في `count_audit_log`. هذا لا يعادل وجود سجل دائم معتمد لفترات reopen ولا يحول نتيجة حسابية مؤقتة إلى `total_duration` محفوظة.

## حواجز completed الحالية

- `counting_private.guard_session_lifecycle()` يرفض انتقالات الحالات غير المدرجة؛ لا يسمح `completed → active`.
- `count_transition_session(uuid,text)` لا ينفذ reopen؛ وإن حاول أي مسار UPDATE مباشر تغيير الحالة، فإن Trigger lifecycle يرفض الانتقال.
- إكمال الجلسة يستلزم أحدث reconciliation بحالة approved، وعدم وجود uncounted rows أو pending intakes أو recount tasks مفتوحة أو critical alerts أو device queues غير المفرغة.
- لا يوجد زر Reopen في Counter Completed flow.

## ما لم نفعله

- لم نضف عموداً أو جدولاً أو Trigger لإعادة الفتح.
- لم نعدل lifecycle guard للسماح `completed → active`.
- لم نكتب في أي جلسة مكتملة أو بيانات إنتاج.
- لم نستخدم `counted_at` كتقدير بديل للمدة؛ فهو وقت إدخال/مزامنة وليس سجل فترات تشغيل مؤكداً.
- لم نعتبر `closed_at` وحده حلاً للتراكم؛ فهو وقت نهاية واحد فقط.

## قرار مطلوب قبل استئناف Phase 6

هناك تعارض بين القيد الحالي «لا schema changes» وشرط M12 «تجميع مدة كل دورات الفتح». يلزم قرار Owner موثق حول اعتماد audit-derived active intervals كمصدر رسمي لـ`total_duration` دون تخزين، أو السماح بإضافة حقل/سجل زمني مخصص. لا ينفذ المساعد هذا القرار بالافتراض.

## النتيجة

**M12 = 🔴 BLOCKED / OWNER DECISION REQUIRED.** Phase 6 لم تُنفذ. يُستكمل العمل المستقل في duplicate detection وrecount وrole separation دون المساس بحالة الجلسات المكتملة.

## Quality & Delight Gate

| البعد | الدرجة | الدليل | قبل → بعد |
|---|---:|---|---|
| Functional | 4/5 | رصد مباشر للحقول والـTrigger والحالة الممنوعة قبل أي كتابة. | افتراض إمكانية reopen → حاجز مثبت. |
| Visual / UX | 3/5 · 🔴 DEFERRED | لا تعديل UI قبل حسم سلوك reopen وتراكم الوقت. | لا تغيير. |
| Delight | 3/5 · 🔴 DEFERRED | لا يُدّعى إبهار غير منفذ. | لا تغيير. |
| Competitive | 3/5 · 🔴 DEFERRED | المقارنة لا تبرر تخطي حاجز البيانات. | لا تغيير. |

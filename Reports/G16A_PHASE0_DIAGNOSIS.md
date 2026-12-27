# G16-A — تشخيص المرحلة 0 (قراءة فقط)

**التاريخ:** 27 ديسمبر 2026 — Africa/Cairo  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` — `main`  
**المرجع السابق:** `c8766bffc0d65690752e97e5707248f33cf7fa07`  
**Supabase:** `rawaea-staging` — `hfzznsiprnwkpayskzhu`  
**النطاق:** Phase 0 فقط؛ لا تغييرات تطبيقية أو SQL دائمة ولا QA fixtures.

## 1. ملخص القرار

**D6 مؤكد من الكود:** Today يعرض عمليات اليوم/الجارية فقط، واختيار العملية من البطاقة ينقل المستخدم صراحةً إلى Operations.  
**D3 مؤكد من الكود:** تحميل الجلسات يشترط `supervisor_member_id = member.id`، فيستبعد الجلسات ذات `NULL`.  
**D1 مؤكد من المخطط:** يوجد `device.manage` في دور المشرف، لكن قائمة السماح داخل `has_project_permission()` تستبعده؛ وبالتالي لا تصبح الصلاحية فعالة لمجرد وجود صف في جدول الصلاحيات. توجد دالة اعتماد/إلغاء حالة الجهاز، لكنها ليست مستعملة في صفحة المشرف.  
**D2 جزئي/متوافق:** RPC `count_mission_team_candidates` يستند إلى `count_user_accounts` على مستوى المنصة، ويستخدمه زر «الفريق» في بطاقات Today. تبويب Team التقليدي ما زال يستعمل `count_project_count_capable_members(project_id)` المقيد بالمشروع.  
**D4 مؤكد:** تطبيق المشرف يقرأ `count_pending_intakes` وقراراتها، ويعرضها في لوحة مستقلة، ويطلب حتى 500 صف.  
**D5 قائم لكنه مزدوج:** تبويب Team يكتب `count_assignments.upsert` مباشرة، بينما نافذة فريق بطاقة Today تستخدم `count_mission_team_add`. الـC2 guard موجود على المسار المباشر، والـRPC الذري يطبق حارس الإسناد كذلك؛ لا يجوز إزالة أحد المسارين.

## 2. 0A — Today: تدفق البيانات والسلوك

| البند | النتيجة | دليل المصدر الحالي |
|---|---|---|
| Loader | `loadSupervisorTab('today') → loadLive() → count_entries + count_session_kpis`، ثم `count_session_heatmap` | `Countflow-supervisor.html:254-267, 848-862, 876-878` |
| مصدر قائمة العمليات | `loadSessions()` يقرأ `count_sessions` لمشروع المشرف | `:598-612` |
| مرشح العملية | يفرض `project_id = project.id` و`supervisor_member_id = member.id` | `:603-606` |
| الانتقال عند الاختيار | `selectSession()` ينفذ `activateSupervisorTab(operationsTab)` إذا كان المصدر Today | `:586-597` |
| خريطة التغطية | `count_session_heatmap(p_session_id)`; تعرض عدد المواضع ونسبة التغطية والفروقات بحسب الموقع | `:876-878` |
| التحديث | Heatmap كل 10 ثوانٍ في Today؛ authoritative polling كل 30 ثانية؛ Broadcast؛ وعند عودة الصفحة | `:1192-1205, 1223-1232, 1300-1305, 1318` |
| التحديث اليدوي | زر `refreshHeatmap` يحدّث Heatmap فقط؛ `refreshLive` موجود بتبويب KPIs لا Today | `:49-50, 82, 1318` |
| Progress | `count_session_kpis`; يحسب المواضع المعدودة/المتوقعة أو الأصناف عند غياب expected positions | `:848-862` |
| عناصر Today | اختيار المشروع/العملية، بطاقات العمليات، البحث/فلتر Heatmap، تحديث Heatmap، مسح الفلتر، بطاقات Heatmap (نقر/لوحة مفاتيح) | `:40-52, 1376` |
| أخطاء Console | لم يتم تشغيل متصفح مصادق على Staging في Phase 0. **UNKNOWN / NOT REPRODUCED** | لا توجد بيانات عملية حية أو أسرار اعتماد صالحة ضمن هذه المراجعة |

**السبب الجذري المؤكد لـD6:** Today يعرض واجهة عملية محددة، لكنه يبدل التبويب عند تحديد عملية، ويخفي عمليات بلا مشرف من المصدر قبل رسم البطاقات. كما أن Refresh اليدوي الكامل غير موجود داخل Today.

## 3. 0B + 0D — قراءات Staging

تم تنفيذ استعلامات SELECT فقط على قاعدة Staging. المخرجات الفعلية:

| القياس | النتيجة |
|---|---:|
| `count_pending_intakes` إجمالي | 0 |
| Pending غير المحسوم (بلا صف في `count_pending_intake_resolutions`) | 0 |
| Pending المحسوم | 0 |
| عمليات `supervisor_member_id IS NULL` عبر جميع المشاريع | 0 |
| حسابات/عضويات Counter نشطة | 1 شخص / 1 عضوية |
| أشخاص Counter نشطون بلا إسناد مفتوح | 0 |
| `device.manage` ضمن صلاحيات دور Supervisor | 1 صف |

لا توجد عينة Staging حية لتجربة D3 أو D1 أو D2 تفاعلياً؛ لذا لا تُستخدم الأرقام الصفرية كدليل على صحة واجهة Today. سيتم إثبات هذه المسارات ببيانات QA داخل معاملة تنتهي بـROLLBACK.

### نتائج تفسيرية إضافية

1. `count_mission_team_candidates(uuid)` يستند إلى حسابات المنصة النشطة ودور Counter الافتراضي؛ ويرشح الحسابات غير المشغولة عبر العمليات المفتوحة/الإشراف/إعادة العد، مع إبقاء تصحيح G15 الخاص بسجل الإسناد الشامل الموقوف.
2. `count_mission_team_add(uuid,uuid)` يستدعي `count_ensure_membership_and_assign_member`، ما يتيح إنشاء عضوية المشروع وإسناداً ذرياً مع حارس C2.
3. `count_set_device_status(uuid,text)` wrapper متاح لـauthenticated؛ والدالة الداخلية `counting_private.set_device_status` تسجل حدث التدقيق. لكن صلاحيتها الحالية ليست مقيدة بعملية Supervisor المعينة.
4. `count_waive_device_queue(uuid,uuid,text,text)` RPC متاح لـauthenticated ويدقق سبب التجاوز (10–1000 حرف)، لكنه يعتمد حالياً `has_project_permission(project_id,'device.manage')` التي لا تقبلها قائمة Supervisor الخاصة.
5. حارس C2 في `counting_private.guard_count_assignment_no_overlap()` يفرض قفل هوية Auth، ويمنع الإسناد إلى عملية مفتوحة أخرى، ويمنع تداخل نطاقات المواقع. هذا الحارس يجب أن يبقى دون تغيير.

## 4. 0C — تقارير المراجعة المستقلة

لم توجد ملفات تطابق `Reports/*SUPERVISOR_INDEPENDENT_REVIEW*.md` في شجرة `main` الحالية. لذلك لم أختلق نتائج E1–E4/E6–E8/E18، ولا أدّعي تأكيدها من تقارير غير متاحة. تم التحقق بدلاً من ذلك من ملفات المصدر وتعريفات قاعدة البيانات الحية، وستُضاف مطابقة أي نتائج مستقلة عندما تكون ملفاتها موجودة في المستودع.

## 5. ملفات ومراجع التحقيق

- المصدر: `Countflow-supervisor.html` (Today, team, heatmap, presence, broadcast).
- الصلاحيات: `counting_private.has_project_permission(uuid,text)`، `counting_private.is_assigned_session_supervisor(uuid)`.
- RPCs: `count_mission_team_candidates`, `count_mission_team_add`, `count_ensure_membership_and_assign_member`, `count_set_device_status`, `count_waive_device_queue`.
- السياسات: `count_sessions`, `count_entries`, `count_expected_balances`, `count_recount_tasks`, `count_devices`, `count_presence`, `count_locations`, `count_products`, `count_alerts`, `count_shelf_images`.
- ملف إعادة إنتاج SELECT: `tests/g16a-phase0-readonly.sql`.

## 6. ما سيُنفذ في مراحل G16-A

- D3: وظيفة قراءة فقط `can_read_supervisor_session`، منفصلة عن `is_assigned_session_supervisor` المستخدم في الكتابة؛ السماح بقراءة العملية ذات المشرف NULL من مشرف نشط بالمشروع، دون فتح team write/assignment.
- D6: اختيار عملية Today يبقى في Today؛ تحديث بيانات Today كاملاً يدوياً وبشكل دوري؛ إظهار «بدون مشرف» وإخفاء إجراءات إدارة الفريق عن هذه العملية.
- D1: إضافة RPC اعتماد جهاز scoped إلى العملية، وتوسيع RPC التجاوز الموثق ليقبل المشرف المسند لنفس الجلسة فقط؛ لا UPDATE واسع على جدول الأجهزة.
- D2/D5: مصدر مرشحين المنصة في تبويب Team؛ المسار المباشر upsert للعضوية القائمة، والمسار الذري RPC لحسابات المنصة التي تحتاج إنشاء/استعادة عضوية؛ إبقاء حارس C2 ورسالة عربية واضحة عند الرفض.
- D4: إزالة شاشة Pending وقراءاتها من Supervisor فقط، مع الاحتفاظ بجدول قاعدة البيانات وControl والمسار الجديد `count_entries` للباركود المجهول.

**Phase 0 = PASS.** لا تغييرات دائمة في قاعدة البيانات أو الملفات في هذا الالتزام.

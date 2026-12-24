# تقرير التحقق الميداني من G3-FIX — TASK G4

**التاريخ:** 23 ديسمبر 2026 — **الفرع:** main — **Staging:** rawaea-staging / hfzznsiprnwkpayskzhu
**HEAD عند التحقق:** dba6cbaca849065b980f099fcae5594565ec5965

## الحكم التنفيذي

**PARTIAL.** اختبارات SQL المحكومة بهوية Supervisor نجحت؛ إضافة/إزالة Counter نجحت مع أثر تدقيق؛ اختبار الفرق دون حركة أظهر «لم يُعدّ» و«غير مكتمل»، وسيناريو 30 يعطي -70. تعذر إثبات HTTP JWT وواجهة المتصفح الفعلية؛ لم تُنشأ بيانات Auth ولم يُستخدم Playwright بJWT حقيقي.

## 1.1 — حساب Supervisor وQA_G4_

- تعذر إنشاء Auth user أو استدعاء Edge Function عبر الأدوات المتاحة: لا Auth Admin API أو Edge invoke/HTTP action، ولا كلمة مرور/جلسة Owner JWT صالحة لإرسال الطلب. لم أحاول اختلاق كلمة مرور أو JWT.
- استُخدم حساب موجود: countflow-supervisor2@rawaea.com، user_id = bbbd49e7-d671-4dad-9d2e-19ddb5030f0e، account status = active، default role = Supervisor active. عضويته القديمة الوحيدة كانت status=removed؛ لم أعد تفعيلها.
- أُنشئ QA project: id c19f00ee-2d9d-4730-a077-80ad716bd891، name QA_G4_Supervisor Field Verification، code QA_G4_SUPERVISOR_20261223. QA branch: c40e7d7e-e305-43b0-9efc-f4c2b7e53779. أضيفت عضوية QA فقط للمشرف والعداد، مع مهمة مؤقتة. لم يُنشأ Auth user جديد.

## 1.2 — اختبار no-assignment RPC

لم يُرسل POST /auth/v1/token?grant_type=password، ولم يُلتقط JWT. نفّذ SQL subject-context test عبر SET ROLE authenticated وrequest.jwt.claim.sub؛ وهذا **محاكاة داخل PostgreSQL وليس مصادقة HTTP**.

~~~json
{"current_user":"authenticated","session_user":"postgres","auth_uid":"bbbd49e7-d671-4dad-9d2e-19ddb5030f0e","memberships":[],"account_supervisor_access":true}
~~~

الناتج يثبت RPC fallback للحساب الموجود تحت role/subject context فقط. JWT الحقيقي = UNKNOWN.

## 1.3 — منطق التطبيق

- Countflow-supervisor.html:129–193 — عند memberships=[] يستدعي count_my_account_app_role؛ عند true يزيل login ويظهر #app ويخفي #supervisorNoMembership ولا يخفي التبويبات.
- Countflow-supervisor.html:195–205 — loadProjects يصفّر project/member/session والقوائم، يعطّل selectors، ويعرض «لا توجد مهام مسندة إليك حالياً» ثم يرسم Today الفارغ.
- التبويبات الأربعة معرفة في HTML: اليوم، العمليات، الفريق، مؤشرات الأداء (الأسطر 43–80). تأكيد DOM الفعلي عبر المتصفح = UNKNOWN.

## 1.4 — Team add/remove

- QA mission: eedaaf6c-70d4-4f7a-989f-3eb54f8ec45d؛ Supervisor member: 59ad75ec-3f0b-4d74-adff-ddb4c156504b؛ Counter member: bedd0446-6cd0-4eef-a716-fbc203b9609c؛ Counter user: d85a1474-888d-4e4e-883b-abe245ba7d7a.
- تحت current_user=authenticated وauth.uid=bbbd49e7-d671-4dad-9d2e-19ddb5030f0e: mission ظهرت في SELECT، وcount_mission_team_candidates أعاد حسابَي Counter النشطين على المنصة.
- add RPC output: {status:assigned, assignment_id:674aa3a4-97c8-4a2e-b8eb-0bdd635ea6f2, project_membership_created:false, audit_triggers_preserve_history:true}. بعد الاستدعاء ظهر assignment واحد بالجلسة وحالة assigned.
- remove RPC output: {removed_assignments:1, count_entries_preserved:true, member_project_membership_preserved:true, audit_log_written_by_existing_triggers:true}. بعد الاستدعاء assignments=[]؛ عضوية Counter بالمشروع بقيت active؛ count_entries=0.
- Audit actions المرصودة لاختباري الإضافة/الإزالة: countflow.count_assignments.insert ×2 وcountflow.count_assignments.delete ×2؛ جرت دورتان أثناء التحقق، وانتهى كل منهما دون assignment باقٍ. لا يوجد JWT أو Browser E2E.

## 1.5 — الفروقات

- QA expected row: id f28d1219-5ed9-4eaa-b281-63ae6b60953a، product 8ad0afa9-08ed-4eb3-8477-2ad1c5cca905، location QA branch، expected=100.0000 قطعة. الاستعلام أعاد matching_count_entries=0 وrecount_tasks=0.
- الكود الحالي (Countflow-supervisor.html:962–986): hasCount=false يجعل counted=null وvariance=null؛ عمودا المعدود والفرق يعرضان «—»، والتصنيف «لم يُعدّ»، والإجمالي «غير مكتمل». لا يحسب عجز -100.
- سيناريو حسابي منفصل (غير مخزن في count_entries): expected=100, counted=30, variance=30−100=−70؛ UI formatter ar-EG يعرض ٣٠ و؜-٧٠ والتصنيف «عجز». لم أكتب count entry لأن حارسه يتطلب جلسة active وجهازاً مسجلاً وعدّاداً مسنداً.

## 1.6 — Browser E2E / Owner CLICK_OK

**NOT RUN.** لا توجد جلسة Supervisor-authenticated browser؛ أداة المتصفح المتاحة للقراءة فقط، ولا يمكن تمرير JWT أو تنفيذ clicks/Playwright بصفة الحساب.

### Owner CLICK_OK checklist
1. افتح Countflow-supervisor.html وسجّل دخول countflow-supervisor2@rawaea.com بكلمة المرور التي يملكها Owner.
2. تأكد من نجاح الدخول وظهور التبويبات الأربعة دون رسالة منع أو حجب #app.
3. عندما لا توجد عملية مسندة، تحقق من Today: «لا توجد مهام مسندة إليك حالياً»؛ افتح تبويب العمليات والفريق ومؤشرات الأداء وتأكد من empty states بلا أخطاء.
4. أنشئ مهمة QA_G4_ مؤقتة من Admin، وأسندها إلى هذا المشرف وعداد QA نشط؛ عُد إلى Supervisor وتأكد أن بطاقة المهمة تظهر في Today.
5. افتح «الفريق» من بطاقة المهمة؛ أضف عداداً ثم أزله، وتحقق من ظهور نجاح العملية ومن اختفاء assignment دون حذف عضوية المشروع أو سجل العد.
6. ضع رصيداً متوقعاً 100 لصنف QA_G4_ دون حركة عدّ: تحقق من «لم يُعدّ» و«—» و«غير مكتمل». أضف عدّاً فعلياً 30 عبر Counter المعتمد وتحقق من -70 / «عجز».
7. راجع مؤشر الاتصال/المزامنة، ثم نظّف كل QA_G4_ عبر مسار التنظيف المعتمد وأعد استعلام الصفر.

## 1.7 — Cleanup / zero proof

حُذفت QA expected balance، العملية، الصنف المحلي، client mapping، catalog master/identifier، العضويات، الموقع، المشروع وسجلات تدقيق المشروع بترتيب يحترم FK. لا Auth users جديدة، ولا count_user_accounts جديدة أو معدلة.

~~~json
{"count_projects":0,"count_sessions":0,"count_members":0,"count_assignments":0,"count_audit_log":0,"count_user_audit_log":0,"count_user_accounts":0,"auth_users":0,"count_products":0,"count_catalog_products":0,"count_client_products":0,"count_catalog_product_identifiers":0,"count_expected_balances":0,"count_locations":0}
~~~

## UNKNOWN / حدود القبول

- HTTP password sign-in + real JWT claims: UNKNOWN (blocked by unavailable Auth Admin/HTTP invocation and unknown credentials).
- Browser DOM / Playwright as real Supervisor: NOT RUN.
- SQL identity-context RPC + add/remove + variance logic: PASS at database/source level only; not a substitute for real JWT.
- QA_G4_ rows: 0; no schema changes and no app code changed.
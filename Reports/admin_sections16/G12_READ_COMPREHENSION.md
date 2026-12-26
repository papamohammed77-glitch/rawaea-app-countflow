# G12-READ — استيعاب إنشاء الحسابات ودخول التطبيقات

**التاريخ:** 26 ديسمبر 2026 (Africa/Cairo)  
**المستودع:** papamohammed77-glitch/rawaea-app-countflow — main فقط  
**SOURCE HEAD قبل هذا التوثيق:** db9543359bcc33e674523140d3ccc63942a8b657  
**النطاق:** قراءة الكود وGit وتعريفات Staging وقيوده وسياساته بـSELECT فقط. لا تعديل تطبيقات، لا SQL writes، لا QA، لا اختبار متصفح جديد.  
**النتيجة:** تمت الإجابة عن A–J. توجد مخالفة مثبتة للمنهجية في create UI وSupervisor shell، وفجوة عقد خادمي في G11.

## المنهجية المتفق عليها — اقتباس حرفي

> After G11, the Owner reports:
> - Account is created **active (نشط) / available (متاح)** — whether linked or not.
> - User can log in to their app immediately. If no assignment → app opens, tabs visible, «اليوم» empty.
> - Linking to a project/operation is an **assignment (إسناد)** — done later from: (a) Users tab → edit user; (b) Operations tab → edit operation.
> - Removing a member from an operation = event → returns to «متاح».
> - **No «linking required» gate at account creation.**
> - Reference: G3-FIX (supervisor without assignment logs in; empty Today) + G10-FIX C5 (removed = event).

---

## A — رسالة التحذير

1. **المكان والنص الحرفي:** countflow-admin.html:7069.
2. **شرط الظهور:** لا يوجد targetProject، وليس وضع ربط حساب موجود، والدور المحدد يحتوي صلاحية واحدة أو أكثر من app.counter.access / app.supervisor.access / app.monitoring.access.
3. **التأكيد:** confirmAction؛ العنوان «الحساب لن يستطيع دخول التطبيقات»، وزر التأكيد «إنشاء حساب مستقل». الرفض يوقف submit.

~~~js
if(!targetProject&&!memberCreateExistingAccount){
 const rolePermissions=state.rolePermissions.get(selectedRole.id)||new Set();
 const operationalApps=[...].filter(code=>rolePermissions.has(code));
 if(operationalApps.length&&!await confirmAction('...لن يستطيع هذا المستخدم فتح تطبيق العد أو المشرف أو المراقبة...'))return;
}
~~~

**الحكم:** التحذير يناقض المنهجية صراحةً؛ ومضمونه غير صحيح لمسار Supervisor account-role وللمساحة الفارغة في Counter.

## B — حقل «ربط بتكليف (اختياري)» في نافذة الإنشاء

1. **المكان:** countflow-admin.html:776–777؛ الحقل في نموذج إنشاء المستخدم وبجواره memberCreatePrerequisite.
2. **ما يستدعيه:** تغيير الاختيار في :6804 يعيد loadMemberCreateAssignableRoles؛ واختيار مشروع يستدعي RPC count_project_assignable_roles(p_project_id uuid) في :6294–6298. الحفظ ليس RPC ربط مستقلاً: يرسل Edge function counting-provision-member بجسم action=create وproject_id اختياري (7071–7073).
3. **هل يمكن الحفظ دون اختيار؟** نعم للحساب الجديد عندما يكون المنفذ Owner والدور عاماً؛ شرط syncMemberCreateSubmit في :6279 يسمح بـprojectId فارغاً إذا لم يكن memberCreateExistingAccount. اختبار mock في tests/e2e/smoke.spec.ts:4242–4253 يثبت خروج الطلب بلا project_id. أما وضع ربط حساب موجود فيتطلب اختيار المشروع.

~~~js
const projectAllowed=!projectId
 ?Boolean(state.platformOwner&&!memberCreateExistingAccount)
 :Boolean(project&&(state.platformOwner||state.memberManageProjects?.has(project.id)));
~~~

**الحكم:** الاختيار ليس شرطاً تقنياً لإنشاء حساب مستقل؛ لكنه معروض في نافذة الإنشاء بصياغة تجعل الربط يبدو شرط دخول.

## C — تدفق إنشاء المستخدم

1. **ما يُستدعى:** countflow-admin.html:7071–7073 يستدعي Edge function counting-provision-member. المصدر functions/counting-provision-member/index.ts:107 يقرأ action، و:402 يقبل create، و:403 يقرأ project_id الاختياري.
2. **هل الربط مطلوب أو يمنع الإنشاء؟** لا. Edge يفتح Account-first path عند غياب project_id في :407–409؛ يطلب أن يكون المنفذ Platform Owner ويتحقق من الدور العام وصلاحياته، ثم ينشئ هوية Auth وملف الحساب دون عضوية مشروع.
3. **الحالات المكتوبة:**
   - Account-only: count_user_accounts.status = active عند إدراج الحساب في Edge :462–465؛ لا يُدرج count_members في هذا الفرع؛ الاستجابة account_only=true في :479–483.
   - عند وجود project_id: ينشئ count_members.status = active في Edge :572–575؛ وملف الحساب الجديد، إن لم يكن موجوداً، يُنشأ active في :550. الحساب الموجود يُعاد استخدامه.
   - تأكيد Staging: قيود status الحالية تسمح فقط active/paused في count_user_accounts وcount_members؛ removed ليس حالة لأي منهما. Assignment status يقبل assigned/active/paused/done، وcount_session_team_members وحده يقبل removed.

~~~ts
if (!projectId) {
  // Account-first path: no client or project is required
  ...
  status: "active"
}
~~~

**الحكم:** Backend creation يدعم الحساب المستقل؛ بوابة الربط رسالة وواجهة فقط، وليست شرطاً في Edge.

## D — ربط المستخدم من نافذة الإدارة

1. **المكان:** دليل الحسابات في Users يعرض زر إدارة الحساب؛ countflow-admin.html:1904 يبدأ openUserManageDialog، وزر «ربط بمشروع» موجود في :1933.
2. **الاستقلال عن الإنشاء:** الحدث في :1961 يستدعي openMemberCreateDialog(entityId). الدالة في :6320 تعرف الحساب الموجود عبر accountId، وتعطل البريد وكلمة المرور، وتعرض نافذة «ربط المستخدم بتكليف». عند الحفظ ترسل project_id مع نفس Edge action=create؛ لا تنشئ Auth identity ثانية. دليل mock E2E:4283–4301 يثبت أن password فارغ، وعدد الحسابات يظل واحداً، ويُنشأ count_members واحد.
3. **هل يوجد Gate تأكيدي؟** لا يوجد confirmAction الخاص برسالة A في وضع الحساب الموجود؛ شرط A يستثني memberCreateExistingAccount. لكن يوجد نص معلوماتي غير صحيح في نافذة الحساب: countflow-admin.html:1917–1922 تعرض «لا يملك وصولاً تشغيلياً» عندما لا توجد عضوية نشطة ولا يقع الحساب في استثناء Supervisor الحالي. هذا ليس زر تأكيد، لكنه يضلل خصوصاً حساب Counter المستقل.

~~~js
if(action==='attach-project')
 return runAfterClose(()=>openMemberCreateDialog(entityId));
~~~

**الحكم:** مسار Users → إدارة الحساب → ربط بمشروع موجود فعلاً ويجب الحفاظ عليه.

## E — شاشة منع Supervisor بلا عضوية مشروع

1. **مكان النص:** Countflow-supervisor.html:40، داخل العنصر supervisorNoMembership.
2. **شرط الظهور:** auth() يقرأ count_my_project_app_memberships(app.supervisor.access) في :139–146. إذا كانت النتيجة فارغة يستدعي count_my_account_app_role في :147–155. إذا عاد true، يسمح بالدخول ثم يستدعي setSupervisorNoMembershipView(true) في :164. ويعيد loadProjects تفعيلها إذا لم توجد project IDs في :203–209.
3. **هل هذا مسار supervisorNoMembership القديم؟** نعم؛ نفس DOM id supervisorNoMembership. الدالة في :195–201 لا تعرض رسالة فقط، بل تخفي project selector وnav-tabs وجميع tab panels الأربعة.
4. **هل تراجع G3-FIX؟** نعم. G3-FIX commit cc84eb2d896932a749a3d143dd64042e39dd500a سمح بحساب Supervisor ذي صلاحية حسابية دون عضوية أن يدخل التطبيق ويشاهد الأقسام، مع Today فارغ. Commit d1a0d5bd7212f3c2e40e5ad0b82e017b5034ff9c بتاريخ 24 ديسمبر أعاد restricted shell وأدخل setSupervisorNoMembershipView التي تخفي التبويبات. الاختبار الحالي في tests/e2e/smoke.spec.ts:1885–1903 يثبت هذا التراجع لأنه يتوقع إخفاء كل التبويبات.
5. **قيد أمني محفوظ:** عدم وجود عضوية يعني عدم تحميل أي مشروع أو بيانات. المطلوب إظهار shell فارغ فقط، وليس توسيع RLS أو كشف مشروع.

~~~js
function setSupervisorNoMembershipView(enabled){
 const active=!!enabled;
 $('supervisorNoMembership').classList.toggle('hidden',!active);
 document.querySelector('.nav-tabs')?.classList.toggle('hidden',active);
}
~~~

## F — تطبيق Counter بلا إسناد

1. لا توجد شاشة منع مماثلة في countflow.html. يوجد مسار صريح activateEmptyCounterWorkspace في :1145–1155.
2. إذا لم ترجع عضوية app.counter.access، ولا توجد عضوية مشروع نشطة بديلة، ينفذ boot():1206–1208 الدالة ويفتح التطبيق. الحساب الموقوف يُمنع قبل ذلك في :1168–1178.
3. السلوك مطابق للمنهجية: تظهر مساحة اليوم الفارغة. member.id وproject وsession تكون null وapp_permission=null؛ لذلك لا يسمح هذا المسار بتسجيل عد أو قراءة بيانات مشروع.

~~~js
if(!activeMemberRows.length){
 await activateEmptyCounterWorkspace();
 return;
}
~~~

## G — Operations Edit (G11)

1. **زر إضافة المشرف:** handler في countflow-admin.html:6998–7004 يحمّل دليل أعضاء المشروع ثم يفتح picker. اختيار المرشح يستدعي operationEditSetSupervisor في :4469–4476، والذي يستدعي RPC count_set_session_supervisor({p_session_id, p_supervisor_member_id}). توقيع Staging الفعلي: (p_session_id uuid, p_supervisor_member_id uuid).
2. **مصدر المرشحين:** operationEditSupervisorProjectMembers في :4387–4390 يستخدم state.allMembers فقط، بفلتر project_id. تحميله في :4574–4591 يستدعي count_project_member_directory_v2(p_project_ids uuid[])؛ هذا دليل عضويات count_members، وليس دليل حسابات count_user_accounts. operationEditSupervisorCandidates في :4401–4407 يضيف فلترة الدور والصلاحية والإتاحة.
3. **سبب «لا توجد عضويات في هذا المشروع»:** operationEditSupervisorEmptyMessage في :4409–4421 يعرض النص في :4417 عندما ينتهي تحميل الدليل ولا يجد أي count_members للمشروع. الحسابات المستقلة لا تظهر في المصدر أصلاً؛ لذلك الرسالة لا تعني عدم وجود حسابات.
4. **سبب «لم يُسند مشرف جرد لهذه العملية»:** operationEditRenderUnifiedCounters في :4567–4569 يقرأ session.supervisor_member_id. إن كان null يعرض هذه العبارة؛ وإن كان موجوداً ولم يوجد العضو في state.allMembers يعرض «المشرف الحالي غير ظاهر في الدليل». إذن العبارة لا تنتج من empty candidates وحدها. SELECT حي على Staging أظهر عملية مخططة واحدة وsupervisor_member_id فارغاً؛ لذلك العبارة صحيحة لتلك العملية الوحيدة وقت الفحص. لا أستطيع ربطها بعملية شاهدها المالك دون معرفها.
5. **زر إضافة العداد:** handler :6995 يستدعي operationEditOpenAddCounter؛ المرشحون في :4604–4608 من state.allMembers وبالدور/الإتاحة. الحفظ في :4632–4637 يستدعي count_assign_member_to_session({p_session_id,p_member_id}). توقيع Staging الفعلي: (p_session_id uuid,p_member_id uuid).

**حقيقة خادمية مهمة:** RPC الحالية count_set_session_supervisor وcount_assign_member_to_session تتلقيان member_id لا user_id، وتتحققان من وجود count_members نشطة في المشروع. لا تنشئان عضوية مشروع للحساب المستقل. تم التحقق من تعريفهما الحي في Staging بعملية SELECT، ومن ملفي المصدر database/migrations/20261215181450_countflow_supervisor_session_link_phase1.sql:173–175 وdatabase/migrations/20261127140000_countflow_count_capable_individual_assignment_v1.sql:198–205.

## H — تحقق G3-FIX

- التقرير: Reports/TASK_G3_FIX_SUPERVISOR_REPORT.md؛ أهم أجزاء التنفيذ :178–184، والحدود المفتوحة :197–203.
- commits الأساسية: cc84eb2d (الدخول بلا عضوية وToday فارغ)، dc48593b (RPCs إدارة فريق العملية)، ac25dd0c (واجهة الفريق لكل عملية)، b88b378f (غير المعدود لا يصبح صفراً)، 968806e (اختبارات/مساعد variance)، 3bddbdc (إصلاح ملخص المودال).
- **ما زال موجوداً:** Mission Team modal وإضافة/إزالة الأعضاء في Countflow-supervisor.html:439–459؛ معالجة variance الفعلية في :887–940؛ وسياسة قراءة recount supervisor/session في Staging باسم count_recount_tasks_assigned_supervisor_session_read (DATABASE VERIFIED).
- **ما تراجع:** دخول Supervisor على مستوى الحساب دون عضوية كان يبقي tabs ظاهرة. هذا السلوك استُبدل لاحقاً في d1a0d5b، وأصبح الاختبار الحالي يثبت الإخفاء بدلاً من منع التراجع.
- **لا ادعاء قبول حي:** G3 report نفسه يضع real Supervisor JWT وlive add/remove وOwner CLICK_OK ضمن UNKNOWN/NOT RUN.

## I — الحالات المطلوبة

| الإجراء | الحالة الفعلية المتوقعة | دخول التطبيق |
|---|---|---|
| إنشاء حساب بلا إسناد | count_user_accounts=active؛ لا count_members ولا operation assignment؛ الإتاحة المحسوبة = متاح | يدخل التطبيق الممنوح بدوره؛ tabs ظاهرة وToday فارغ |
| إسناد لعملية | account يبقى active؛ membership تنشأ/تبقى active؛ Supervisor link أو Counter assignment = assigned؛ الإتاحة = مشغول | يدخل ويرى نطاق عمليته فقط |
| إزالة من عملية | account وmembership لا يتغيران؛ إزالة العلاقة حدث؛ snapshot=removed وassignment التاريخي=paused؛ الإتاحة متاح إذا لا عمل مفتوح آخر، وإلا مشغول | يبقى قادراً على الدخول؛ Today فارغ إذا لم يبقَ إسناد |
| إيقاف الحساب | count_user_accounts.status=paused؛ العضوية والتاريخ لا يُحذفان؛ availability=not_applicable | دخول التطبيقات التشغيلية مرفوض حتى إعادة التفعيل |

**ملاحظة:** متاح/مشغول ليست قيمة status مستقلة؛ بل نتيجة مشتقة عالمياً من Counter assignments وSupervisor links وRecount tasks في العمليات المفتوحة. تعريف G10-FIX C5 في TASK_G10_FIX_SYSTEM_REPORT.md:88–96 يؤكد أن removed حدث علاقة، ولا يغير account/member status، وأن assignment history يبقى paused.

## J — خطة الإصلاح (بدون تنفيذ)

| الملف / السطور | التغيير المطلوب | السبب |
|---|---|---|
| countflow-admin.html:776–777، 6320–6353 | إخفاء/إزالة حقل ربط التكليف من وضع «مستخدم جديد» فقط؛ الإبقاء عليه في وضع attach-existing-account. إزالة memberCreatePrerequisite ونص «لا يتيح دخول التطبيقات حتى الربط». | الحساب ينشأ مستقلاً؛ الربط خطوة لاحقة لا شرط دخول. |
| countflow-admin.html:6274–6318، 7066–7080 | إزالة confirmAction ورسالة التحذير ونصوص ما بعد الحفظ التي تنفي دخول التطبيقات. الحفاظ على التحقق من دور عام صالح، account active، audit result، وEdge account-first path. | لا confirmation gate ولا وصف خاطئ للقدرات. |
| countflow-admin.html:1679–1694، 1917–1922 | جعل عرض App links في Manage يحسب وصول الحساب من دوره الافتراضي أيضاً، لا من application_permissions المشتقة من عضويات المشاريع فقط. عدم عرض «لا يملك وصولاً تشغيلياً» لحساب active مؤهل لدخول Counter/Supervisor shell. | count_user_directory الحالي يبني application_permissions أساساً من memberships؛ استثناء Supervisor جزئي فقط ولا يغطي Counter. |
| Countflow-supervisor.html:40، 147–169، 195–212 | إزالة وضع الحجب وإخفاء nav/tabs عند account-level Supervisor بلا project membership. إبقاء تسجيل الدخول، إظهار الأقسام الأربعة، وإظهار empty Today دون project selector/بيانات. | استعادة G3-FIX مع عدم توسيع الوصول للبيانات. |
| countflow-admin.html:4387–4419، 4574–4591، 4469–4476، 4593–4637، 6995–7004 | مصدر مرشحي Operations Edit يصبح حسابات count_user_directory (state.allAccounts) مع فحص default role، account active، صلاحيات التطبيق، والتوافر العالمي. | الحساب المستقل غير موجود في count_project_member_directory_v2. |
| DB RPC contract + countflow-admin.html G11 handlers | إضافة/تعديل RPC ذري يقبل user/account identity، يتحقق من الصلاحية والدور/الإتاحة/النطاق والتزامن، ينشئ أو يعيد استخدام count_members active ثم يعيّن Supervisor أو Counter في المعاملة نفسها. لا تستبدل member_id بمدخل غير متحقق ولا تنفذ INSERT من المتصفح. | RPC الحالية تتطلب member_id موجوداً؛ تغيير مصدر البحث وحده لا يكفي. افحص GRANT/RLS/locking/idempotency قبل التنفيذ. |
| countflow-admin.html:4417–4421، 4567–4569 | استبدال رسالة «أضف مشرفاً بعضوية مشروع أولاً» برسائل عدم وجود حساب مؤهل/دور/إتاحة. استمر في قراءة حالة المشرف الحالي من session.supervisor_member_id؛ لا تقل «لم يُسند» إذا كان المعرف موجوداً ولم يُحمّل صفه. | labels يجب أن تشرح سبب الفراغ بدقة. إبقاء «لا يوجد مشرف مسند» فقط عندما يكون supervisor_member_id فارغاً فعلاً. |
| countflow-admin.html:1933، 1961، 6320–6353 | KEEP: ربط مشروع من Users → إدارة المستخدم → ربط بمشروع؛ يظل دون إنشاء Auth identity جديدة أو تغيير كلمة المرور. | هذا مسار مستقل صحيح حالياً. |
| countflow.html:1145–1208 | KEEP: activateEmptyCounterWorkspace؛ اختبره ولا تستبدله بشاشة منع. | يحقق Empty Today بلا صلاحية كتابة أو بيانات. |
| G10-FIX C5 | KEEP: account.status وmembership.status لا يتغيران عند إزالة الإسناد؛ snapshot removed وassignment paused؛ availability يحسب عبر كل العمليات. | حماية التاريخ والحالات وعدم اعتبار removed حالة مستخدم. |

### بوابة الاختبارات بعد الإصلاح — لم تُنفذ في G12-READ

1. Update E2E الحالي tests/e2e/smoke.spec.ts:1885–1903: بدلاً من restricted shell، تحقق من بقاء nav/tabs الأربعة ظاهرة وToday فارغاً بلا project data.
2. Update tests/e2e/smoke.spec.ts:4126–4301: إنشاء حساب جديد دون project_id بلا confirm؛ التحقق من active/available وApp links المناسبة، ثم Users attach-project على الهوية نفسها. أزل توقع «لا يملك وصولاً تشغيلياً» عندما يكون الدور يمنح دخول التطبيق.
3. أضف Counter no-membership E2E: التطبيق يفتح، Today فارغ، وكل write controls مقفلة.
4. Operations Edit E2E: حساب Supervisor/Counter account-only يظهر كمرشح مؤهل؛ الإسناد ينشئ membership + operation link ذرياً، ويمنع الدور الخاطئ/الحساب الموقوف/المشغول/النطاق غير الصحيح.
5. Lifecycle: assign → busy؛ remove → snapshot removed + assignment paused + account/member active؛ remains busy if another open operation exists؛ pause account → not_applicable and app access denied.
6. اختبار concurrency/idempotency وJWT/RLS الحقيقي، ثم CI كامل مع مراجعة جميع skips والـtraces. لا يُسمى Mock E2E قبولاً مصادقاً حقيقياً.

## حالة الأدلة / UNKNOWN / NOT FOUND

- **CODE VERIFIED:** نص التحذير، شرطه، modal selector، submit payload، Edge account-first branch، Edit attach-project، Supervisor restricted shell، Counter empty workspace، G11 candidate source والـhandlers.
- **DATABASE VERIFIED (Staging, SELECT only):** تعريفات RPC الفعلية، signatures، count_user_directory، account/member/assignment status constraints، Supervisor account-role fallback، project-membership lookup، Recount RLS policies.
- **DATABASE VERIFIED — snapshot لحظة القراءة:** count_user_accounts = 2 active؛ count_members = 2 active؛ count_sessions = 1 planned بلا supervisor؛ count_assignments = 0. هذه لقطة إجمالية ولا تحدد حساباً بعينه.
- **NOT FOUND (1):** لم أجد اختباراً يثبت السلوك المطلوب بعد G3: account-level Supervisor بلا عضوية مع tabs ظاهرة وToday فارغ. البحث في smoke.spec.ts عن no-membership / without assignment / supervisorNoMembership وجد العكس: الاختبار :1885–1903 يثبت restricted shell.
- **UNKNOWN (1):** لم أتحقق من دخول JWT حقيقي لحساب Owner/Supervisor/Counter في المتصفح ضمن G12-READ؛ المصدر وRPCs لا يغنيان عن E2E مصادق.
- **UNKNOWN (2):** لم يُحدد معرف الحساب/العملية التي شاهد المالك عليها رسالة «لم يُسند مشرف». لقطة Staging الوحيدة المخططة بلا supervisor، لكن لا يمكن ربطها بحالة شاشة بعينها.
- **NOT CLAIMED:** لم يُشغّل CI أو Browser E2E في هذه المهمة؛ تم فحص المصدر والتاريخ وقراءة DB فقط.

## ما لم أقرأه

- HANDOVER_SNAPSHOT.md لم يُقرأ عمداً؛ سلطة المهمة تستبعده.
- لم أقرأ نص كل تقرير تاريخي في Reports ولا Diff كل commit في المستودع؛ قرأت G3/G10 ومواد المعمارية والحالة وcommits ذات الصلة مباشرة.
- لم أراجع كامل countflow-control.html أو countflow-core.js أو countflow-sw.js؛ ليست ضمن مسارات A–H.
- لم أفتح جلسة متصفح مصادقة حقيقية ولم أتحقق من نسخة Edge المنشورة؛ تمت مراجعة مصدر Edge على main وتعريفات DB الحية.
- لم أنفذ أي تغيير في التطبيق أو قاعدة البيانات، ولم أنشئ QA، ولم أشغّل الاختبارات.

**التوصية التالية:** Owner review لهذه النتيجة والخطة. لا يبدأ التنفيذ حتى يعتمد المالك نطاق التغييرات؛ وأول تنفيذ يكون ذرياً، مع تحديث اختبارات lifecycle، ثم CI وE2E مصادق حسب البوابة.

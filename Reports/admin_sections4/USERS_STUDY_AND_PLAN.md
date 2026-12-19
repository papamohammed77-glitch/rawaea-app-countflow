# دراسة وتخطيط تبويب «إدارة المستخدمين» — TASK D1

**الحالة:** STUDY COMPLETE — READ-ONLY — OWNER DECISION PENDING  
**التاريخ:** 2026-12-20  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` — `main`  
**HEAD قبل التوثيق:** `b739f773e0b89498e7b70c294a37f5cccc9c15aa`  
**مصدر Admin:** `countflow-admin.html` — blob `5d8a574127e323e63b8f761ab913a95459606563`  
**مصدر Edge Function:** `functions/counting-provision-member/index.ts` — blob `6c1a23961d1263fc5b49e19ecb306c41ebadfb06`  
**قاعدة البيانات:** `rawaea-staging` / `hfzznsiprnwkpayskzhu` — ACTIVE_HEALTHY، PostgreSQL 17.6.  
**النطاق:** قراءة وثائق وكود ومخطط وسياسات فقط. لا تعديل تطبيق أو DB أو QA أو Auth.

> **مصدر الخام:** محاولة فتح GitHub raw مع `?nocache=1` لم تنجح في أداة القراءة. جرى استخدام GitHub Contents API على `main` وتثبيت blob SHA أعلاه. لا أدّعي نجاح raw/nocache.

## 1. الخلاصة التنفيذية

تبويب «المستخدمون» يعرض نوعين مختلفين من الكيانات بحسب صلاحية المستخدم:
- **مالك المنصة:** دليل حسابات CountFlow العامة `count_user_accounts` مع عضويات كل مشروع المرتبطة به.
- **مدير مشروع مخوّل:** عضويات المشروع فقط `count_members` ضمن نطاق المشاريع التي يملك صلاحية الفريق فيها.

إدارة الأدوار موجودة حاليًا في تبويب علوي منفصل `roles`، بينما عضويات/حسابات المستخدمين في `members`. هذا لا يطابق حرفيًا هدف Card §3#9 الذي يسرد تبويب Admin واحدًا باسم Users&Roles. لا ينبغي دمج بيانات الحساب والعضوية والدور في كيان واحد؛ المطلوب المقترح هو جمع واجهتيهما داخل مساحة تنقل واحدة مع بقاء العقود منفصلة.

**نطاق المالك في هذه الدراسة:** إدارة حسابات Admin والأدوار وعضويات المشاريع فقط. لا تُدرج إدارة دخول `client_admin` أو `count_client_members`؛ إفادة المالك أن المديرين ليسوا مستخدمين نشطين حاليًا مسجلة كحد نطاق لهذا التقرير.

## 2. ما يوجد الآن

| العنصر | الملف والأسطر | الموجود الآن | المصدر |
|---|---|---|---|
| التنقل | `countflow-admin.html:382,386` | «الأدوار والصلاحيات» `data-tab=roles` منفصل عن «المستخدمون» `data-tab=members`. | HTML؛ لا استعلام |
| غلاف الأدوار | `countflow-admin.html:526-551` | نطاق دور حسب العميل؛ مؤشرات أدوار نظامية/مخصصة/مستخدمة؛ بحثان وقائمتا أدوار. | `count_roles`, `count_role_permissions`, `count_permissions` |
| غلاف المستخدمين | `countflow-admin.html:552-565` | زر مستخدم جديد؛ 4 مؤشرات؛ بحث ومرشحات مشروع/حالة؛ حاوية جدول. | RPCs الحساب والعضوية |
| أعمدة دليل المالك | JS `1426-1474` | 7 أعمدة: الاسم، البريد، الدور الافتراضي، التطبيقات، المشاريع/العضويات وعدد العمليات، حالة الحساب، إدارة الحساب. | `count_user_directory` |
| أعمدة دليل مدير المشروع | JS `1466-1474` | 6 أعمدة: الاسم، البريد، دور المشروع، التطبيقات، حالة العضوية، إجراءات العضوية. | `count_project_member_directory_v2` |
| البحث والمرشحات | HTML `559-565`; JS `1426-1474` | بحث بالاسم/البريد/الدور/المشروع؛ فلتر مشروع بما فيه غير المرتبط؛ فلتر active/paused/removed. البحث والفلترة في الواجهة بعد تحميل الصفوف. | بيانات RPC في الذاكرة |
| إضافة/ربط حساب | HTML `607-624`; JS `4866-4934,5577-5618` | إنشاء حساب مستقل للمالك أو إنشاء مع عضوية مشروع؛ ربط حساب موجود دون إنشاء هوية جديدة؛ اختيار دور. | Edge `counting-provision-member`; `count_user_accounts`; `count_members` |
| تعديل بيانات الحساب | JS `1485-1491` | تعديل الاسم الظاهر فقط؛ البريد معروض وغير قابل للتعديل من هذه الشاشة. | RPC `count_update_user_account` |
| تعديل بيانات العضوية | JS `1539-1540` | تعديل اسم العرض واسم الدخول الداخلي للعضوية؛ البريد لا يتغير هنا. | `count_members` UPDATE |
| إيقاف/استئناف الحساب | JS `1492-1503`; Edge `126-138` | يوقف حساب CountFlow على مستوى المنصة؛ ليس مجرد إيقاف عضوية مشروع. | Edge `set_account_status` ثم RPC `count_set_user_account_status` |
| إيقاف/استئناف العضوية | JS `1534-1538`; Edge `139-176` | يغيّر حالة عضوية واحدة في مشروع محدد إلى active/paused؛ لا يساوي إيقاف الحساب كله. | Edge `set_status`; `count_members` |
| إعادة تعيين كلمة المرور | HTML `858-868`; JS `5396-5430`; Edge `178-200,220-237` | نافذة مشتركة؛ كلمة المرور للحساب نفسه عبر المشاريع. للحساب يفرض Edge المالك؛ للمشروع يفرض مالكًا أو صلاحية إدارة الفريق. | Auth Admin API عبر Edge؛ `count_user_audit_log` أو `count_audit_log` |
| الدور الافتراضي للحساب | JS `1475-1484` | حفظ دور عام افتراضي للحساب؛ يوضح النص أن أدوار العضويات تبقى مستقلة. | RPC `count_set_user_default_role` |
| دور عضوية المشروع | JS `1518-1533` | تغيير الدور داخل مشروع واحد مع التحقق من انتماء الدور لعميل المشروع وعدم التغيير الذاتي. | RPC `count_update_project_member_role` |
| إدارة الأدوار والصلاحيات | HTML `567-606`; JS `4935-5120` | بحث الأدوار؛ محرر نظامي ومخصص؛ تطبيقات/تبويبات وصلاحيات تشغيلية؛ إنشاء/تعديل/نسخ/حذف الدور المخصص. | `count_roles`, `count_permissions`, `count_role_permissions`; RPCs |
| إظهار/إخفاء بحسب الصلاحية | JS `981-1010,2558-2647` | المالك يرى دليل الحسابات والأدوار؛ مدير المشروع يرى العضويات ضمن نطاق team.read/team.manage؛ `rolesNav` لا يظهر في وضع صلاحيات المشروع. | `count_user_directory`, `count_project_member_directory_v2`, `count_project_assignable_roles` |

## 3. تمييز الكيانات (لا تدمجها)

| الكيان | المعنى | الأثر |
|---|---|---|
| Auth identity | هوية تسجيل الدخول والبريد في Supabase Auth. | أساس المصادقة؛ قد تسبق إنشاء العضوية. |
| Account | صف `count_user_accounts`، وله حالة عامة ودور افتراضي. | إيقافه يؤثر في دخول الحساب إلى CountFlow وتطبيقاته عبر كل المشاريع. |
| Project membership | صف `count_members` يربط المستخدم بمشروع بعينه. | حالة ودور واسم دخول خاصان بتلك العضوية فقط. |
| Operation assignment | إسناد العضو إلى جلسة/عملية. | نطاق أدنى من عضوية المشروع، ولا يساوي حساب مستخدم. |
| Role + permissions | `count_roles` و`count_role_permissions`. | الدور الوظيفي/المخصص يحدد صلاحيات الحساب الافتراضية أو العضوية وفق السياق. |

**قاعدة حاسمة مثبتة:** تغيير `default_role_id` لا يغير `count_members.role_id` في المشاريع. حساب مستقل بلا عضوية لا يحصل على دخول تشغيلي لمجرد امتلاكه دورًا افتراضيًا.

## 4. مصدر البيانات — الإثبات

### CODE VERIFIED
- `renderAccountDirectory()` يستخدم بيانات `state.allAccounts` التي تأتي من RPC المالك؛ ويعرض علاقات المشاريع و`operation_count` التي يعيدها RPC.
- `loadGlobalOperations()` يستدعي `count_user_directory()` للمالك فقط، ويستدعي `count_project_member_directory_v2(p_project_ids)` لعضويات المشاريع.
- `loadRoleCatalog()` يقرأ أدوار `count_roles` وكتالوج `count_permissions` ومنح `count_role_permissions`؛ للمدير محدود الصلاحية يستخدم `count_project_assignable_roles`.
- الإضافة/الربط وتغيير حالات العضويات وإعادة كلمة المرور تمر عبر Edge `counting-provision-member`. تحديث دور الحساب والاسم وتحديث دور العضوية وتحرير الدور تستخدم RPCs محددة.
- لا تُستخدم `count_client_members` لإدارة مستخدمي D1؛ فرع `memberType === "client"` في Edge خارج نطاق D1.

### DATABASE VERIFIED — `rawaea-staging`

| الجدول | الأعمدة ذات الصلة المثبتة | RLS |
|---|---|---|
| `count_user_accounts` | user_id, display_name, default_role_id, status, created_by, updated_by | ON |
| `count_user_audit_log` | id, user_id, actor_id, action, details, created_at | ON |
| `count_members` | id, project_id, user_id, display_name, username, role, role_id, status, last_seen_at, created_at | ON |
| `count_projects` | id, name, code, status, created_by, client_id, timestamps | ON |
| `count_roles` | id, client_id, role_key, name, description, scope, is_system, is_active | ON |
| `count_permissions` | code, name, permission_group, scope, description, is_sensitive | ON |
| `count_role_permissions` | role_id, permission_code, created_at | ON |
| `count_audit_log` | id, project_id, actor_id, action, entity_type, entity_id, details, created_at | ON |
| `count_assignments` | id, project_id, session_id, member_id, location_id, status | ON |

RPC/وظائف تم التحقق من وجودها وتعريفها:
- `count_user_directory()`: يعيد الحسابات العامة؛ RETURNS TABLE وفيه email, default role, application_permissions, project_assignments JSONB. `SECURITY DEFINER`، Owner gate داخل الدالة، `search_path=""`.
- `count_project_member_directory_v2(uuid[])`: يعيد عضويات المشاريع وأدوارها وصلاحيات التطبيقات؛ يرفض نطاقًا أكبر من 2000 مشروع، ويقصر النتائج على صلاحية كل مشروع. `SECURITY DEFINER`، `search_path=""`.
- `count_project_assignable_roles(uuid)`: لا يعيد إلا الأدوار النشطة المؤهلة للمشروع؛ يستبعد `client_admin` عبر عقد الإسناد.
- `count_can_manage_project_members(uuid)`: Owner أو صلاحية `team.manage` مع منع وضع supervisor من إدارة عضويات مشروعه.
- `count_set_user_default_role(uuid,uuid)`, `count_update_user_account(uuid,text)`, `count_set_user_account_status(uuid,text)`, `count_update_project_member_role(uuid,uuid)`, `count_update_system_role_permissions(uuid,text[])`, `count_update_custom_project_role(uuid,text,text,text[])`, `count_update_role_permissions(uuid,text[])`.

**حدود الاستعلام:** لم أقرأ صفوف حسابات أو عضويات فعلية، ولم أحسب عدد المستخدمين؛ الإثبات هنا للمخطط وتعريف الدوال وسياسات RLS فقط.

### ضوابط قاعدة البيانات والصلاحيات
- `count_user_accounts`: RLS يتيح القراءة للمالك أو صاحب الحساب؛ INSERT/UPDATE مقيدان بالمالك. امتياز authenticated المباشر المثبت هو SELECT فقط؛ الخدمة لها الامتيازات اللازمة.
- `count_members`: RLS للقراءة والإضافة والتحديث والحذف يقيّد الوصول بالمالك/صلاحيات الفريق ونطاق المشروع؛ سياسات التحديث فيها USING وWITH CHECK، ولا تسمح بإدارة هوية المالك.
- `count_roles` و`count_role_permissions`: سياسات القراءة/التعديل تحدد الدور النظامي أو مالك المنصة/role.manage، وتمنع تصعيد صلاحيات خارج النطاق. الجداول ذات الصلة جميعها RLS ON.
- RPCs وEdge تفحص هوية المالك أو صلاحية المشروع؛ تغيير حالة آخر مشرف نشط محميّ برفض الخادم.

### ملاحظة تدقيق منفصلة — تحتاج قرارًا لاحقًا
**CODE VERIFIED / POLICY INTENT UNKNOWN:** واجهة `openMemberPasswordDialog()` تمنع فتح تغيير كلمة مرور العضوية للحساب الحالي. لكن فرع Edge `memberType === "project"` في إعادة التعيين لا يطبق فحصًا مماثلًا `target.user_id !== authData.user.id`؛ ما زال يتحقق من صلاحية إدارة الفريق، ويمنع استهداف المالك، ويسجل التدقيق. لا أجزم أن السماح الذاتي المقيد بالـteam.manage ثغرة؛ لكنه اختلاف بين قيد الواجهة وعقد الخادم، ويستحق قرارًا أمنيًا مستقلًا. لم أغيره.

## 5. الفجوة مقابل رؤية المالك

| الحالي | المستهدف | الفجوة |
|---|---|---|
| تبويبا تنقل مستقلان: Members وRoles، مع إخفاء Role حسب الصلاحية. | Card §3#9: Admin يحتوي Users&Roles كتَبويب واحد. | عدم تطابق في بنية التنقل، رغم أن الوظائف مترابطة. |
| دليل حسابات المالك 7 أعمدة، ودليل العضوية 6 أعمدة، وأربع مؤشرات. | §12: بسيط، دون زحام أو عرض تفاصيل غير لازمة. | كثافة بيانات عالية؛ الحساب والعضوية والدور تظهر في جدول طويل. |
| الدور الافتراضي للحساب ودور كل عضوية منفصلان في واجهة واحدة/أكثر. | إدارة واضحة لا تخلط معنى الصلاحية. | يلزم إبقاء الفصل الدلالي مع تنظيم الوصول بصريًا، لا دمج الحقول. |
| المالك يرى كل الحسابات؛ مدير المشروع يرى العضويات المسموح بها فقط. | صلاحيات واضحة، دون إظهار مستخدمين خارج النطاق. | يجب ألا يؤدي التوحيد إلى توسيع الوصول أو إظهار global account directory لغير المالك. |
| إنشاء الحساب المستقل وربطه بمشروع اختياري؛ إضافة مدير عميل مسار آخر. | التركيز على Admin-side accounts, roles, project membership. | استبعاد مسار client_admin من D1 صراحةً؛ لا يضاف إلى الشاشة الجديدة. |

**اختبارات قائمة تثبت الفصل الحالي:** `tests/unit/countflow-quality.test.mjs:3233-3251`، و`3294-3315`؛ وPlaywright `tests/e2e/smoke.spec.ts:3670-3777,4120-4141`. هذه الاختبارات تتوقع روابط تبويبي roles وmembers منفصلة، لذا يلزم تحديثها إن اختير Option 1. لم أشغّل الاختبارات.

## 6. خيارات التنفيذ (لا يشمل هذا التقرير تنفيذًا)

### Option 1 — مساحة واحدة «المستخدمون والأدوار» بداخلها عرضان
- **الفكرة:** تبويب Admin واحد يطابق Users&Roles؛ داخله مفتاحان/تبويبان داخليان: «الحسابات والعضويات» و«الأدوار والصلاحيات». تبقى جداول الحسابات والعضويات والأدوار منفصلة بعقودها الحالية، وتظهر الأزرار وفق صلاحية المستخدم.
- **الملفات:** `countflow-admin.html`؛ الاختبارات `tests/unit/countflow-quality.test.mjs` و`tests/e2e/smoke.spec.ts`. لا Edge ولا SQL ولا migrations.
- **التغيير التقديري:** حذف/استبدال 8–14 سطرًا من بنية nav الحالية؛ إضافة 20–35 سطرًا لهيكل العرض الداخلي وإدارة الحالة/aria؛ تعديل 15–30 سطر JS للتنقل والظهور؛ CSS نحو 8–15 سطرًا. تقديرات تخطيطية وليست diff مقاسًا.
- **المخاطر:** متوسطة؛ تغيّر selectors والتنقل، وقد تتأثر مصفوفة إظهار التبويبات في وضع projectRoleMode. يجب عدم جعل Roles متاحة لمستخدم لا يملك صلاحية إدارة الأدوار.
- **QA بعد الاعتماد:** مالك المنصة يرى الحسابات والدورين؛ manager يرى فقط عضويات مشاريعه المخولة؛ account-only create؛ ربط حساب موجود؛ عدم إنشاء هوية مكررة؛ default role لا يغير membership role؛ تغيير role للعضوية مع منع خفض آخر مشرف؛ إيقاف الحساب واستئنافه مستقلًا عن العضوية؛ إيقاف/استئناف العضوية فقط؛ password reset للحساب/العضوية؛ صلاحيات الدور الحساس؛ client-scoped role match؛ منع عرض client_admin؛ RTL/responsive/keyboard.
- **الاختبارات التي ستُحدّث:** تأكيدات الفصل بين `rolesNav` و`members` في Unit، والتنقل المزدوج في Playwright؛ مع الإبقاء على جميع assertions الوظيفية الموجودة.

### Option 2 — إبقاء التبويبين الحاليين وتقليل كثافة دليل المستخدمين
- **الفكرة:** الإبقاء على Roles وMembers منفصلين كما هما، مع تلخيص جدول الحسابات إلى أعمدة أقل وإظهار بيانات المشاريع/التطبيقات في تفاصيل عند الطلب؛ تبقى أعمدة عضوية المشروع أقصر.
- **الملفات:** `countflow-admin.html` فقط مبدئيًا، مع تحديث selectors في الاختبارات عند الحاجة. لا Edge ولا SQL.
- **التغيير التقديري:** إزالة/دمج 10–18 سطرًا من بناء الخلايا والأعمدة؛ إضافة 15–25 سطرًا لعرض التفاصيل؛ CSS من 5 إلى 12 سطرًا. تقديرات وليست diff.
- **المخاطر:** منخفضة إلى متوسطة؛ تحافظ على navigation الحالي وتقلل عرض التفاصيل في الجدول. لكنها لا تحقق حرفيًا تبويب Users&Roles واحدًا كما في Card §3#9.
- **QA بعد الاعتماد:** البحث والحالات والمشاريع؛ إظهار/إخفاء التفاصيل؛ جميع إجراءات الحساب والعضوية والأدوار؛ responsive؛ التحقق أن account and membership scope لا يتسرب بين المشاريع.

## 7. التوصية

**أوصي بـOption 1**: يجمع مساحة المستخدمين والأدوار في تبويب واحد مطابق لخريطة Admin، مع فصل داخلي واضح بين الحسابات/العضويات والأدوار. يحسن البساطة دون دمج مفاهيم البيانات أو تغيير صلاحياتها.

## 8. الأسئلة/الغموض

**NONE** لاختيار هيكل التبويب. الغموض الوحيد المسجل هو قصد سياسة إعادة تعيين كلمة مرور العضوية الذاتية المذكور في §4؛ لا يمنع قرار الواجهة، ولا يُصلح في D1.

## 9. حالة التنفيذ والقيود

- **CODE VERIFIED:** عناصر HTML، الـrenderers، loaders، handlers، scope checks، test contracts، Edge Function قرئت من HEAD المثبت.
- **DATABASE VERIFIED:** الجداول وRPCs المذكورة موجودة، وRLS مفعّل على جداول D1 المحددة؛ سياسات الحساب والعضوية والدور قرئت.
- **DOCUMENT ONLY:** الهدف من Card §3#9، وتفضيلات البساطة من §12، وحصر client_admin بناءً على توجيه المالك.
- **UNKNOWN / NOT TESTED:** counts الفعلية للحسابات والعضويات؛ الاختبارات لم تُشغّل؛ الأداء البصري في browser لم يُفحص.
- **NOT FOUND within D1 scope:** واجهة لتحرير بريد Auth أو تغيير البريد من دليل المستخدمين؛ البحث لم يظهر حقلاً قابلاً للتحرير، والنموذج يعرض البريد للقراءة فقط.
- لا تعديل `countflow-admin.html` أو Edge Function أو SQL/RLS/RPC/Triggers أو QA data.
- لا تعديل Task B أو ملفات C1 أو P1. لم يُلمس placeholder `Reports/admin_sections4/test`.
- لا CI لأن المهمة قراءة وتوثيق فقط.
- الفرع الوحيد `main`.

## توصيات المرحلة التالية وتسليم الاستمرارية

1. يختار المالك Option 1 أو Option 2؛ لا يبدأ تغيير الواجهة قبل قراره.
2. بعد الاختيار، يُحدّث مخطط التنقل والاختبارات فقط ضمن D1، مع الإبقاء على فصل الحساب/العضوية/الدور وعقود الصلاحيات.
3. يُفتح اختلاف self-password reset كقرار منفصل إن أراد المالك؛ لا يخلط مع توحيد التبويب، ولا يُجرى أي DB/Edge تعديل دون تفويض مستقل.

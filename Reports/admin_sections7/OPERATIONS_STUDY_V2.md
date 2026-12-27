# دراسة G1 — إدارة العمليات (Operations Tab) — Study v2

**النطاق:** قراءة فقط؛ المستودع papamohammed77-glitch/rawaea-app-countflow، main. لا تعديل تطبيق، لا DB writes/DDL، لا QA rows، ولا تشغيل اختبارات.

## 0) نقطة الحقيقة وحدود التحقق
- رأس المستودع عند بدء G1: b74518276e9aa2b81ab5c5114fa04254599e2a15 (main). رأس التطبيق/الاختبارات بعد F2: f96cfcfa7b830fc66d471dceeb4500bde1e46edc.
- مقارنة GitHub تثبت أن main يتقدم على F2 باثنين من commits توثيق فقط (9130969 وb745182). تغيرت CURRENT_STATE.md وبطاقة الاستلام وتقرير F2، وأضيف ملف Reports/admin_sections7/test ذو سطر فارغ؛ لم يتغير كود التطبيق أو الاختبارات بعد F2.
- F2 موثق على أنه منفذ، لكن قبول المالك المرئي الحقيقي ما زال PENDING؛ لا أرفعه إلى CLICK_OK.
- لم أستخدم دراسة admin_sections6 كمصدر. بحث GitHub code search أعاد 0 نتائج للاستعلامات المطلوبة، وحالة فهرسة المستودع غير متاحة. تم التعويض بقراءة/بحث يدوي في واجهات Admin وCounter وSupervisor وControl وEdge والاختبارات ذات الصلة؛ لا أدعي أن فهرس GitHub أثبت الغياب في كل وثائق Markdown التاريخية.

## 1) ما يوجد الآن بعد F2 — جرد كامل

| العنصر | الملف والأسطر | مصدر البيانات / RPC |
|---|---|---|
| التنقل/الجذر | countflow-admin.html:399–401, 758–760 | زر واحد data-tab=operations؛ لا يوجد sub-tab لـOperations في Admin. |
| KPI أعلى التبويب | countflow-admin.html:761; 3126–3140 | أربع بطاقات: قيد التنفيذ، مخططة/متوقفة، قيد المراجعة، الإجمالي. حساب محلي من state.allSessions/count_sessions؛ لا RPC خاص بها. |
| المرشحات الظاهرة | countflow-admin.html:763–765; 5777–5781 | بحث العميل/الفرع/اسم العملية/الكود + الحالة. Client-side بعد تحميل بيانات النطاق. |
| المرشحات المخفية | countflow-admin.html:766–770; 5778–5779 | نوع الجرد ومن/إلى تاريخ الإنشاء داخل details «تصفية متقدمة»؛ مع زر مسح المرشحات. |
| تحميل سجل العمليات | countflow-admin.html:2680–2788 | count_sessions, count_members عبر count_project_member_directory_v2, count_teams, count_team_members, count_session_teams, count_assignments, count_locations؛ قراءات المشروع تُجزّأ من الخادم 500 صفاً. |
| مصدر التقدم | countflow-admin.html:2785–2825; 3141–3156 | View count_operation_overview؛ يستخدم active_products وcounted_products وsession_id وoperation_created_at. النسبة = counted_products/active_products. |
| مصدر عدد الفرق | countflow-admin.html:2731–2780; 3150–3152 | count_session_teams ذات status='active'؛ عدد الفرق المرتبطة لا عدد أفرادها. |
| أعمدة القائمة/النقر | countflow-admin.html:3126–3207 | ستة أعمدة: اسم العملية، العميل، الحالة، التقدم، الفريق، التاريخ. الصف كله قابل للنقر ويفتح selectOperation نافذة التفاصيل؛ Enter/Space أيضاً. |
| البحث/الفرز/الصفحات | countflow-admin.html:3140–3207 | بحث وفرز وفلاتر وترقيم في المتصفح؛ 50 صفاً/صفحة. البحث يشمل العميل/مساحة العميل/اسم وكود العملية/الفرع/الموقع. لا كاميرا. |
| نموذج الإنشاء | countflow-admin.html:724–756; 5690–5759 | خمسة حقول ظاهرة: العميل، اسم العملية، الفرع، تاريخ البداية، الفريق. متقدم مطوي: الموقع، النوع، الكود، المنطقة الزمنية، النهاية، الأولوية، طريقة العد، التعليمات، إظهار الرصيد/الصور/السماح بالمجهول. «أفراد إضافيون» قسم مستقل مطوي. |
| حفظ الإنشاء | countflow-admin.html:5855–5903 | RPC count_create_task_for_client_v3؛ لا يوجد مسار تعديل موازٍ للعملية. |
| نافذة التفاصيل | countflow-admin.html:775–824; 3323–3351 | تفتح من الصف؛ تعرض العميل والحالة والفرع/الموقع والمواعيد والفريق والتقدم، وأقسام الفريق والاستيراد والتصدير والتسوية وWorkflow. |
| أزرار رأس التفاصيل | countflow-admin.html:779–780 | إغلاق، إدارة الفريق، مؤشرات الفريق، معاينة/طباعة، تقرير تشغيلي Excel، نتائج العميل Excel (بدون صور)، CSV. التصدير Owner-only؛ Client Balance معطل مبدئياً ويضبط وفق حالة العملية وآخر تسوية. |
| الفريق/المشرف/الأفراد | countflow-admin.html:791–810; 3353–3474 | count_assignments, count_members, count_session_teams, count_session_team_members, count_team_overview؛ RPCs الإسناد والفصل وتحديد المشرف. |
| KPI الفريق | countflow-admin.html:825; 3490–3519 | نافذة operationTeamKpiModal؛ count_operation_member_kpis وcount_session_kpis. |
| آخر 10 عمليات مسح | countflow-admin.html:789; 3527–3583 | count_entries أحدث 10 حسب counted_at، مع إثراء count_products/count_members/count_locations. الأعمدة: القسم، الرف/الموقع، الصنف، الباركود، الوحدة، الكمية، مسؤول الجرد، وقت المسح. |
| سجل الأصناف للعملية | countflow-admin.html:790; 3527–3583 | نفس أحداث count_entries لكن بترقيم مستقل 50 صفاً/صفحة. ليس سجل expected/count/variance. |
| سجل الاستيراد | countflow-admin.html:791–820; 3577–3737 | count_import_batches وcount_import_rows؛ دفعات الملفات، أخطاء/تحذيرات، واستكمال بعض الدفعات. |
| التسوية داخل التفاصيل | countflow-admin.html:820; 3751–3760 | count_reconciliation_runs وآخر حتى 5000 صف من count_reconciliation_lines؛ SKU، الصنف، الموقع، الوحدة، المتوقع، المعدود، الفرق، النتيجة. Snapshot بعد احتساب التسوية. |
| معاينة التقرير الحالية | countflow-admin.html:779; 3761–3790 | previewOperation تفتح نافذة طباعة ثابتة؛ تقرأ count_session_kpis وcount_entries وcount_assignments وآخر reconciliation. ليست صفحة حية تفاعلية ولا تشمل الصور/التكلفة المطلوبة. |
| سجل العد والفروقات — Owner | countflow-admin.html:826–856; 3790–3920; 5913–5916 | details#ownerOperationsTools داخل Operations، Owner-only ويُحمّل عند فتحه. سجل عام من count_entries مع فلاتر المشروع/العملية/الباركود، 50/صفحة وتعديل/حذف للمالك؛ الفروقات من count_session_heatmap حسب الموقع لا الصنف. |
| النوافذ والأقسام | countflow-admin.html:724–756; 775–824; 825 | ثلاث نوافذ: إنشاء، تفاصيل، KPI الفريق. operationManagementDetails وownerOperationsTools أقسام details وليستا نوافذ. previewOperation نافذة طباعة منفصلة. |
| Supervisor variance | Countflow-supervisor.html:560–575; 687–832; 866–919 | في تطبيق المشرف: heatmap للمواقع وتفاصيل الصنف/الموقع مع العدد الفعال والمتوقع والفرق وصور المنتج/الرف. |
| Control reconciliation | countflow-control.html:72–79; 230–270 | تطبيق مراقبة للقراءة فقط؛ نتائج تسوية على مستوى SKU/صنف/موقع/وحدة/متوقع/معدود/فرق/نسبة/حالة. |
| Counter personal log | countflow.html:311–355; 2330–2587 | «سجلي» و«العمليات المكتملة» خاصتان بالعداد وسجله/تصحيحاته؛ ليستا سجل عمليات المنصة أو Owner ledger. |

### نتائج المصطلحات والبحث

- data-tab=operations و«إدارة العمليات»: countflow-admin.html:399–401؛ الجذر tab-operations عند 758.
- «سجل جميع المهام»: countflow-admin.html:774؛ عنوان جدول العمليات الرئيسي نفسه، وليس جدولاً منفصلاً ثانياً.
- «سجل العد والفروقات»: countflow-admin.html:827؛ لوحة Owner عامة. كذلك سجل أحداث العملية عند 789–790.
- «سجل العد» يظهر أيضاً في شاشة المشرف كنص يشير إلى تسجيل intake مرتبط؛ Counter يعرض «سجلي» عند countflow.html:311.
- «الفروقات»: Admin/Owner، Supervisor، وControl؛ تختلف البيانات والصلاحيات.
- «تقرير العملية» وpreview: countflow-admin.html:3761–3790؛ تقرير طباعة وليس صفحة حيّة.
- count_operation_overview: countflow-admin.html:2816؛ counting-export-session: countflow-admin.html:3742 وfunctions/counting-export-session/index.ts.
- «إنهاء العملية»: NOT FOUND بهذه العبارة في Admin Operations؛ الموجود «إغلاق الجلسة نهائياً» في Workflow.
- «تصفية متقدمة»: countflow-admin.html:766.
- GitHub code search أعاد 0 نتائج لكل كلمات الاستعلام؛ لا يُعدّ ذلك إثبات غياب بسبب حالة فهرسة المستودع غير المتاحة. نتائج NOT FOUND أعلاه محصورة في واجهات Admin التي فُحصت.

### TODO/FIXME/تعليقات/مقاطع

- لم تظهر TODO/FIXME/XXX/HACK/not implemented/coming soon ضمن نطاق HTML/JS الحالي لـOperations بعد البحث بهذه الكلمات.
- التعليقات ذات الصلة في التحميل العام عند countflow-admin.html:2692 و2770 (الحفاظ على آخر لقطة سليمة ثم اعتماد لقطة متسقة). لم يظهر كود عمليات معلّق أو مقطوع في النطاقات المفتوحة.

## 2) الفجوة مقابل رؤية المالك الجديدة

| العنصر | الحالي المثبت | الهدف | الفجوة |
|---|---|---|---|
| KPI | أربع بطاقات محسوبة محلياً من count_sessions أعلى Operations. | بلا بطاقات في Operations؛ المؤشرات في Overview. | إزالة التكرار/نقلها بعد اعتماد التصميم. |
| المرشحات | البحث والحالة ظاهران؛ النوع والتاريخ داخل «تصفية متقدمة». | كل المرشحات في صف واحد. | إعادة توزيع HTML/CSS؛ التصفية الحالية Client-side. |
| الجدول | ستة أعمدة؛ الصف كله يفتح التفاصيل. | إضافة Preview وEdit. | لا عمود Preview/Edit حالياً. |
| Preview | نافذة طباعة ثابتة، مع سجل أحداث وصفحة تسوية محدودة داخل التفاصيل. | صفحة مستقلة حيّة بصفوف صنف × موقع، بحث/كاميرا/إنهاء/Excel. | لا يوجد مصدر حي لصفوف الصنف × الموقع الفعالة. heatmap موقعية فقط؛ reconciliation lines Snapshot. |
| Edit | لا Edit modal ولا Update RPC للعملية في المصدر/RPC inventory. | نافذة تعديل مطابقة للإنشاء. | عقد خادمي وصلاحيات وتحديد حقول آمنة بعد بدء العد. |
| نقر الصف | يفتح نافذة التفاصيل. | قرار المالك. | لا تغيير قبل القرار. |
| إنهاء العملية | «إغلاق الجلسة نهائياً» ضمن Workflow. | زر في صفحة Preview. | يجب الإبقاء على pause/reconcile/approve/complete وحاجز الأجهزة؛ لا اختصار يتجاوز الضوابط. |
| Excel | Full XLSX/CSV متاح قبل الإنهاء؛ Client Balance XLSX بعد completed + latest approved. | Excel enabled only after end. | تحديد الملف المقصود؛ الشرطان والمحتوى مختلفان. |
| سجل العد والفروقات | Owner ledger عام + heatmap حسب الموقع + سجل حدث العملية + Supervisor/Control. | سجل عملية موحد في Preview. | فصل سجل المنصة العام عن سجل العملية وعدم دمج مصادر مختلفة الصلاحيات/الدلالة. |
| سجل جميع المهام | عنوان لوحة الجدول الرئيسية. | موضع/اسم أبسط. | ليس هناك جدول ثاني بهذا الاسم؛ يمكن تسمية اللوحة «العمليات» بعد اعتماد المالك. |
| التكرار | آخر 10 أحداث، سجل أحداث كامل، ملخص تسوية، Owner ledger، heatmap، Control reconciliation. | Preview واحد واضح للعملية. | تحديد وظيفة ومصدر كل سجل. |

## 3) مصادر البيانات — إثباتات SQL قراءة فقط

### 3.1 حالة العملية والإنهاء

قيد count_sessions_status_check من information_schema/pg_constraint:
CHECK ((status = ANY (ARRAY['planned'::text, 'active'::text, 'paused'::text, 'review'::text, 'completed'::text, 'cancelled'::text])))

الأعمدة: count_sessions.status, started_at, closed_at. مشغل count_sessions_lifecycle_guard يستدعي counting_private.guard_session_lifecycle() قبل INSERT/UPDATE. تعريفه يثبت:
- الإنشاء planned مع started_at/closed_at=NULL.
- planned→active يحدد started_at من الخادم؛ active→paused وpaused→active يحافظان على وقت البداية.
- الاعتماد ينقل الجلسة إلى review فقط بعد أحدث reconciliation معتمد وحاجز الأجهزة.
- الإكمال إلى completed يفرض أحدث Run approved، تطابق عدد الأحداث مع snapshot، عدم وجود مواضع غير معدودة، مهام إعادة عد مفتوحة، تنبيهات حرجة مفتوحة/مُقَر بها، منتجات مستوردة غير معدودة، أو طوابير أجهزة غير مؤكدة؛ الخادم يحدد closed_at.
- cancelled في CHECK، لكن count_transition_session لا يقبل cancelled كهدف ولا يوجد زر إلغاء في واجهة Operations الحالية؛ المسار: UNKNOWN/غير مثبت.

| RPC | تحقق الصلاحية داخل الخادم | EXECUTE من SQL | الاستخدام |
|---|---|---|---|
| count_transition_session(uuid,text) | operation.manage؛ SECURITY INVOKER | anon=false; authenticated=true | بدء/إيقاف/استئناف/إكمال. |
| count_reconcile_session(uuid) | operation.manage؛ SECURITY DEFINER | anon=false; authenticated=true | إنشاء Run للتسوية. |
| count_approve_reconciliation(uuid) | reconciliation.approve؛ SECURITY DEFINER؛ يتطلب session paused وآخر Run computed | anon=false; authenticated=true | اعتماد Run ونقل session إلى review. |

وجود EXECUTE للمصادَق عليه لا يعني صلاحية عامة؛ التفويض داخل الدوال والمشغّل. واجهة الحالي: countflow-admin.html:2513–2623؛ زر الإغلاق لا يظهر إلا عند review وآخر Run approved، ثم يستدعي count_transition_session. لا يوجد زر «إنهاء العملية» أعلى القائمة.

### 3.2 التصدير وشرط Excel

المصدر: countflow-admin.html:3738–3750 وfunctions/counting-export-session/index.ts:260–555, 559–835.
- Edge يتحقق من count_platform_settings.owner_user_id والبريد المؤكد؛ غير المالك 403. أزرار التصدير Owner-only.
- scope=full يقبل XLSX/CSV ولا يشترط completed. XLSX فيه 13 ورقة: ملخص، عمليات العد، التسوية، سجل التسويات، أداء المندوبين، تغطية المواقع، التنبيهات، إعادة العد، دفعات الاستيراد، أخطاء الاستيراد، أدلة الصور، الأجهزة والحضور، سجل التدقيق. CSV لأحداث العد.
- scope=client_balance: XLSX فقط؛ يشترط session.status=completed وآخر reconciliation.status=approved وعدم وجود imports غير نهائية. يشمل ملخص المهمة ونتائج الأصناف ومواضع الجرد؛ images_embedded=0.
- Client Balance يعرض expected/counted/variance وتكلفة شراء مشتقة وملاحظات. Full export لا يتطلب الإغلاق حالياً.
- لذا شرط المالك أقرب إلى client_balance لكنه ليس قراراً مؤكداً؛ يجب أن يحدد المقصود.

### 3.3 التكلفة والصور

SQL exact result للأعمدة cost_price, unit_cost, total_cost, price في count_*:
[]
لا توجد أعمدة بهذه الأسماء.

المتاح في count_session_product_costs: purchase_unit_cost numeric NULL؛ currency_code text NULL؛ purchase_unit text NULL؛ unit_factor_to_base numeric NULL؛ source_type/source_reference/source_date/warning_codes. لا يوجد unit_cost أو total_cost مخزن. Edge يشتق base unit cost = purchase_unit_cost / unit_factor_to_base ويشتق total value من counted base quantity؛ metadata تقر بأن pricing_policy=UNKNOWN وNOT_OWNER_APPROVED، بلا FX أو تقييم محاسبي. **Unit Cost/Total Cost مشتقان، لا عمودان مثبتان.**

RLS count_session_product_costs_read يسمح Owner أو is_supervisor(project_id)، لا كل صاحب operation.manage.

مصادر الصور المثبتة:
- count_products.image_url: صورة المنتج.
- count_catalog_products.image_storage_path وcount_client_products.image_storage_path_override: صور الكتالوج/تجاوز العميل.
- count_entry_images.storage_path: دليل صورة حدث العد.
- count_shelf_images.storage_path: صورة رف.
Storage buckets المعنية counting-product-images وcounting-evidence وshelf-images وcounting-exports؛ جميعها private. يلزم Signed URL ضمن صلاحية RLS.
عمود Image المقصود غير محسوم: صورة المنتج أم صورة دليل العد/الرف.

### 3.4 View والتيم ومصدر الصف الحي

حقول count_operation_overview المثبتة: client_id, project_id, project_name, project_code, session_id, operation_name, operation_status, active_products, entry_events, counted_products, counted_locations, active_counters, assigned_members, active_assignments, location_count, last_counted_at, operation_created_at, operation_type, active_teams, active_team_members، مع حقول الجدولة/الصور/الأولوية. Admin يستخدم subset في countflow-admin.html:2816–2825. هذه View تلخيصية وليست صفوف صنف × موقع.

مصدر الفرق: count_session_teams(id,project_id,session_id,team_id,status,created_at,removed_at)، وcount_session_team_members(session_team_id,member_id,status)، مع count_assignments للأفراد.

count_session_heatmap(uuid) SECURITY INVOKER ومصرح للمستخدمين ضمن نطاقات Owner/مشرف الجلسة/Control؛ لكنه يرجع تجميع location only. count_session_kpis(uuid) إجماليات فقط. count_reconciliation_lines فيها صفوف الصنف × الموقع بعد احتساب Run، وليست live current.

count_entries الخام لا يكفي وحده لأنه لا يساوي الكمية الفعالة عند وجود تصحيحات وتحويل وحدات/مراجعات. لم يوجد RPC حالي يعيد live item×location rows مع expected + session_effective_counts + variance + note + image + cost. **هذا المصدر غير موجود/UNPROVEN في السطح الحالي.** يلزم RPC قراءة فقط، paginated/searchable، يستخدم counting_private.session_effective_counts وصلاحيات كل حقل، بلا جدول جديد.

RLS إضافي: count_expected_balances القراءة Owner أو مشرف الجلسة المرتبط؛ count_reconciliation_lines القراءة Owner أو operation.manage أو reconciliation/control permissions. لا يجوز افتراض أن جميع أصحاب operation.manage يستطيعون قراءة المتوقع أو التكلفة.

### 3.5 الاختبارات الموجودة (لم تُشغّل في G1)

| الملف/الأسطر | ما تغطيه |
|---|---|
| tests/unit/countflow-quality.test.mjs:867 | six columns/progress/team/row navigation. |
| tests/unit/countflow-quality.test.mjs:1129, 3214 | Client Balance completed + approved/latest run. |
| tests/unit/countflow-quality.test.mjs:1334, 2849, 2875, 2928 | five essentials/create form/advanced/detail modal. |
| tests/unit/countflow-quality.test.mjs:1463 | Owner ledger/variance embedded and Owner-only. |
| tests/unit/countflow-quality.test.mjs:3029, 3044, 3067, 3089, 3098 | filters/site/recent 10/member KPI/paged ledger. |
| tests/unit/countflow-quality.test.mjs:5348, 5390, 5515 | paging/filter, QA exclusion, completed/cancelled history. |
| tests/e2e/smoke.spec.ts:4427, 4447, 4499, 4748 | Admin operations surface, F2 mocked row/detail/create, completed/cancelled ledger. |
| tests/operations-task-create-rollback.sql | workspace/branch reuse + lifecycle; transaction rollback. |
| tests/operations-site-and-member-kpis-rollback.sql | selected branch/site, invalid site rejection, KPIs, premature close protection; rollback. |
| tests/team-operation-rollback.sql | team snapshot, unassign/reassign, assignment and overview; rollback. |
| tests/countflow_approval_finality_rollback.sql | stale data/latest run/approval freeze/post-approval insert guards; rollback. |

تم تحديد الاختبارات من ملفاتها فقط؛ لم تُشغّلها ضمن G1.

## 4) خيارات التنفيذ (حد أقصى خيارين)

### Option 1 — تركيب سريع من اللقطات الحالية (غير موصى به)
- صفحة تعتمد count_reconciliation_lines إذا وجد Run، وعلى count_entries للأحداث فقط.
- لا تنتج تقريراً حياً كاملاً؛ قبل التسوية لا توجد صفوف expected/counted/variance موحدة. إعادة تسمية الأحداث الخام كأنها أعداد فعالة ستكون مضللة؛ أعمدة التكلفة/ملاحظات التصحيح ستبقى ناقصة.
- الملفات المتوقعة: Admin HTML/JS/CSS وربما Edge. عدد الأسطر المضافة/المحذوفة: UNKNOWN قبل التصميم.
- الخطر: مرتفع دلالياً وتكرار للشاشة الحالية. QA: لا ادعاء live قبل وجود مصدر مؤهل. Rollback: الرجوع عن ملفات الواجهة فقط، وترك DB كما هي.

### Option 2 — صفحة Preview بمصدر قراءة حي (موصى به)
- صفحة مستقلة لكل عملية داخل Admin، لا modal؛ جدول الصنف × الفرع × الرف: expected/effective counted/variance/unit/barcode/product image/notes؛ بحث اسم/باركود وكاميرا؛ زر إنهاء يستدعي Workflow الحالي بالتتابع؛ Excel بعد حسم نوع الملف والتحقق من شروطه.
- يتطلب RPC قراءة فقط (لا جدول جديد) يعيد الصفوف على صفحات ويستخدم counting_private.session_effective_counts مع count_expected_balances، مع تطبيق صلاحيات كل صف/حقل. ربط صورة المنتج عبر count_products.image_url/Signed URL، وتكلفة Snapshot فقط ضمن RLS. لا اشتقاق للكميات من count_entries الخام.
- Edit modal عمل مستقل؛ لا يوجد update RPC للعملية اليوم. يلزم عقد خادمي يحدد المسموح ويمنع تعديل حقول غير آمنة بعد بدء العد، مع الحفاظ على snapshots والروابط. عدد الأسطر: UNKNOWN قبل اعتماد سياسة التعديل.
- الملفات المتوقعة عند التنفيذ: countflow-admin.html، migration SQL لإضافة RPC، اختبارات Unit/Rollback/E2E، وربما functions/counting-export-session/index.ts فقط إذا قرر المالك تغيير ملف/شرط Excel. لا تعديل مطلوب الآن للتطبيقات الأخرى.
- المخاطر: متوسطة/مرتفعة (RLS expected/cost، أحجام البيانات، تصحيحات/تحويل وحدات، Signed URLs، حاجز المزامنة). QA: تعدد المواقع، صفر/غير معدود/غير متوقع، تصحيحات ووحدات بديلة، تكاليف غير صالحة/عملات مختلفة، خصوصية الأدوار، paging/search/camera، منع الإغلاق المبكر، Excel بعد الشروط. Rollback: إزالة الواجهة والتراجع عن RPC الإضافي فقط بعد إثبات عدم وجود مستهلك؛ لا حذف بيانات ولا تعديل الجداول القائمة.

## 5) التوصية

**Option 2.** الوحيد الذي يحقق سجل عد وفروقات حي من دون تحريف الأحداث الخام أو عرض إجماليات الموقع كأنها صفوف أصناف. يجب أن يبقى Lifecycle الحالي السلطة الوحيدة للإنهاء.

## 6) قرارات/غموض مطلوب من المالك

1. سلوك نقر الصف: يبقى فتح التفاصيل الحالي أم يفتح Preview؟
2. Excel: Client Balance النهائي فقط (completed + latest approved) أم Full Operational Export (متاح حالياً قبل الإنهاء)؟
3. Edit: هل يسمح بعد بدء العد/أول سجل؟ وأي حقول أساسية قابلة للتعديل؟ لا يوجد Update RPC حالياً.
4. Image: صورة المنتج أم صور الدليل المرتبطة بالعد/الرف؟
5. Cost: هل تبقى Owner-only أم تُمنح لمشرفين؟ RLS الحالية لا تساوي operation.manage بصلاحية التكلفة.
6. إنهاء العملية: هل زر الرأس يطلب الإكمال فقط بعد review وapproved كما اليوم، أم ينتقل إلى Preview مع بقاء جميع حواجز lifecycle؟

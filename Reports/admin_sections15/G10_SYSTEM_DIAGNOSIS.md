# G10-DIAG — التشخيص النظامي الكامل
**الحالة:** READ-ONLY · **المصدر:** \`main\` · **Code HEAD:** \`0513e37cb41e1e888795e7e3e7233c86ced55f76\`
**البيئة:** Supabase Staging \`rawaea-staging\` · \`hfzznsiprnwkpayskzhu\`
**تاريخ القراءة:** 2026-12-25

> لا تغييرات على كود التطبيق أو قاعدة البيانات. لا QA fixtures. جميع نتائج قاعدة البيانات أدناه ناتجة عن SELECT وقراءة تعريفات PostgreSQL.

## A — تعريفات الحالات ومواقعها

| المصطلح | التعريف الفعلي في DB / التطبيق | الدليل | الحكم |
|---|---|---|---|
| **نشط** | حالة مستقلة للحساب في \`count_user_accounts.status='active'\` ولعضوية المشروع في \`count_members.status='active'\`. هي بوابة أهلية وليست وحدها دليلاً على امتلاك الدور/الصلاحيات المطلوبة. | قيود DB: \`count_user_accounts_status_check\` و\`count_members_status_check\`؛ Admin \`countflow-admin.html:1525-1534\`؛ Counter RPC \`count_record_entry:18-27\`. | MATCH |
| **موقوف** | \`paused\` للحساب أو لعضوية المشروع، وكل منهما مستقل عن الآخر. إيقاف الحساب لا يساوي إزالة إسناد. | Edge v18 \`functions/counting-provision-member/index.ts:217-253\`؛ RPC \`count_set_user_account_status:47-51\`. | MATCH |
| **متاح** | ليس عموداً ولا حالة محفوظة. تُضاف صلاحية مشتقة \`count.operation.assignable\` عندما تكون العضوية نشطة والحساب غير موقوف ولا يوجد عمل مفتوح من Counter أو Supervisor أو Recount. | DB \`count_project_member_directory_v2:28-56\`؛ Admin \`countflow-admin.html:1523-1548\`. | MATCH |
| **مشغول** | ليس عموداً للحساب. النتيجة المشتقة المقابلة لوجود أي إسناد Counter أو رابط Supervisor أو مهمة Recount في عملية مفتوحة. الحسبة **عالمية عبر المشاريع** وليست محصورة في المشروع المعروض. | DB \`count_project_member_directory_v2:30-53\`؛ \`count_release_member_from_project_operations:146-194\`؛ \`count_assign_member_to_session:34-54\`. | MATCH |
| **removed** | غير مسموح في حساب المستخدم أو عضوية المشروع أو \`count_assignments\`. لكنه ليس حصرياً لصف العملية: DB يسمح به أيضاً في علاقات \`count_team_members\` و\`count_client_members\`، إضافة إلى \`count_session_teams\` و\`count_session_team_members\`. | قيود DB: \`count_user_accounts_status_check\`, \`count_members_status_check\`, \`count_assignments_status_check\`; مقابل قيود \`count_team_members_status_check\`, \`count_client_members_status_check\`, \`count_session_teams_status_check\`, \`count_session_team_members_status_check\`. | **MISMATCH — النطاق أوسع من إزالة العملية فقط** |

**نتيجة A: 1 mismatch.** لا يوجد \`removed\` في حالة الحساب أو عضوية المشروع، لكن توجد حالات إزالة محفوظة على علاقات الفريق والعميل أيضاً. الواجهة تعرض \`count_members.status='removed'\` كحالة عضوية غير صالحة في \`countflow-admin.html:1382-1385\`؛ وقيد DB يمنع إدخالها.

**استثناء المالك في البيانات الحالية:** \`count_user_accounts\` فارغ، ومع ذلك توجد عضويتان نشطتان للمالك. دالة \`counting_private.is_countflow_account_active\` تعيد true لهوية مالك المنصة حتى دون سجل حساب؛ و\`count_project_member_directory_v2\` تستبعد هوية المالك من دليل المرشحين.

## B — نموذج الإسناد

### SQL المطلوب — النتيجة الحية
الاستعلام المطلوب على \`count_assignments\` مع الحالات \`assigned / active / paused / review\` أعاد **0 صفوف** (\`[]\`). عدد صفوف الجدول نفسه **0**؛ لذلك المخالفات المرصودة حالياً = **0**.

### schema والقيود والفهارس
- الأعمدة: \`id uuid PK\`, \`session_id uuid NOT NULL\`, \`member_id uuid NOT NULL\`, \`location_id uuid NULL\`, \`status text NOT NULL DEFAULT 'assigned'\`, \`assigned_at timestamptz\`, \`project_id uuid NOT NULL\`.
- قيد الحالة يقبل فقط \`assigned / active / paused / done\`؛ القيمة \`review\` الواردة في استعلام المالك ليست حالة صالحة للجدول.
- الفهرس الفريد الوحيد لمفتاح الإسناد هو \`count_assignments_session_member_location_uq(session_id,member_id,location_id) NULLS NOT DISTINCT\`. لا يوجد UNIQUE على \`member_id\` عالمياً، ولا على \`(session_id,member_id)\` وحدهما.
- Trigger \`guard_count_assignment_no_overlap\` يقفل النطاق على مستوى **نفس session_id + member_id** ويمنع تداخل المواقع في العملية نفسها؛ لا يفحص جلسات أخرى (\`guard_count_assignment_no_overlap:23-48\`).
- تعدد صفوف الشخص داخل العملية الواحدة ممكن لمواقع مستقلة غير متداخلة. لذلك استعلام \`GROUP BY member_id\` المقدم يخلط بين تعدد المواقع داخل العملية والتعدد بين العمليات، كما يشمل \`paused\` التاريخية.

### أين يُمنع التعدد العالمي؟
- RPC \`count_assign_member_to_session:34-54\` يقفل سجل \`auth.users\` ثم يفحص Counter assignments وSupervisor links وRecount tasks في **كل العمليات المفتوحة الأخرى** قبل الإسناد.
- RPCs إسناد الفريق/المشرف وإبدال العداد تحتوي فحوصاً مماثلة للإسنادات المفتوحة الأخرى.
- لكن RLS تسمح أيضاً للمشرف المسند إلى الجلسة بإدخال إسناد مباشر: policy \`count_assignments_insert\` تستدعي \`can_write_counter_assignment\`. هذه الدالة تتحقق من صلاحية المشرف في الجلسة المستهدفة وأهلية العداد، ولا تفحص وجود إسناد في جلسة أخرى (\`can_write_counter_assignment:14-28\`). وTrigger الجدول لا يضيف فحصاً عالمياً.
- النتيجة: قاعدة «إسناد نشط واحد عالمياً» مفروضة في مسارات RPC الأساسية، **وليست invariant مضموناً بقيد جدول أو بجميع مسارات DML المسموحة**.

### هل تظهر عضوية العملية B في لوحة العملية A؟
- Admin \`loadOperationTeam\` يجلب \`count_assignments\` بواسطة \`session_id = s.id\`، وروابط الفرق بواسطة \`session_id = s.id\`، ثم يبني الصفوف من هذه النتائج فقط: \`countflow-admin.html:3725-3762\`.
- لا يوجد فحص هنا يستبعد العضو بسبب إسناد عالمي في جلسة أخرى أو بسبب حالة الحساب/العضوية بعد جلب صف الإسناد. إذا كان للشخص إسناد في A وآخر في B فسيظهر في لوحة A بسبب صف A، ويظهر في B بسبب صف B.
- Supervisor \`loadSessionCounterMembers\` كذلك يقرأ صفوف الجلسة المحددة فقط، ويشمل حالات \`assigned / active / paused / done\`: \`Countflow-supervisor.html:500-510\`.

**نتيجة B:** 0 مخالفات بيانات حالية؛ لكن منع الإسناد العالمي ليس قيداً شاملاً على كل مسارات DB. اللوحات تفصل الصفوف حسب session_id ولا تطبق إقصاءً عالمياً للأشخاص.

## C — Smart Search

### الحقول والمعالجات
- \`operationEditSupervisorSearch\`: HTML في \`countflow-admin.html:950-954\`.
- \`operationEditUnifiedCounterSearch\`: \`countflow-admin.html:962\`.
- \`operationEditSwitchSearch\`: \`countflow-admin.html:963\`.
- \`operationEditTeamsSearch\`: \`countflow-admin.html:964\`.
- الاسم \`operationEditCountersSearch\` **غير موجود**؛ الاسم الفعلي لبحث الإضافة هو \`operationEditUnifiedCounterSearch\`.
- المعالجات: input لبحث الإضافة والتبديل في \`countflow-admin.html:6816-6817\`، وinput للمشرف والفرق في \`6821-6822\`. لا يوجد debounce لهذه الحقول.

### مسار البحث ومصدر النتائج
- \`operationEditRenderCounterCandidates:4438-4444\` يقرأ \`state.allMembers\` ويصفّي محلياً باستخدام \`includes\` على \`display_name / username / email\`.
- \`operationEditRenderSmartPicker:4486-4524\` يصفّي \`option.textContent\` من عناصر select الموجودة مسبقاً. لا يوجد RPC أو \`ILIKE\` عند الكتابة؛ الإدخال يطلق إعادة رسم للقائمة المحملة مسبقاً.
- مرشحو المشرف ينتجون من \`state.allMembers\` بواسطة \`memberCanSupervise\` ثم يُحوّلون إلى options في \`countflow-admin.html:4590-4596\`. مرشحو العدادون يستخدمون \`memberCanCount\` في \`1523-1534\` و\`4432-4444\`.
- \`state.allMembers\` يُحمّل من \`count_project_member_directory_v2\` في \`countflow-admin.html:3084-3102\`. فرق التنفيذ تُحمّل من \`count_team_overview\` عبر \`loadTeams\` في \`1557-1578\`، ثم تُحوّل إلى خيارات في \`4530-4532\`.
- فرق التنفيذ تعتمد على View \`count_team_overview\` ذات \`security_invoker=true\`؛ RLS على \`count_teams\` تسمح بقراءة الفريق وفق \`team.read / team.manage / control.read\`.

### سبب عدم ظهور النتائج في Staging الحالي
- \`count_user_accounts = 0\`.
- \`count_members = 2\`، والصفان عضويتان نشطتان للمالك فقط؛ لا توجد عضوية لمستخدم عادي ولا Counter membership.
- دالة دليل العضويات تستبعد مالك المنصة صراحةً (\`count_project_member_directory_v2:62-64\`). لذلك لا يتحول صفا المالك إلى مرشحين، ولا يوجد اسم مستخدم آخر في المصدر المحلي كي يطابقه البحث.
- \`count_teams = 0\` و\`count_team_members = 0\`؛ لذلك select الفرق فارغ أيضاً.
- إذن حقل البحث ومعالج input يعملان حسب الشيفرة؛ **مصدر الخيارات نفسه فارغ**. البحث المحلي لا ينشئ مرشحاً من مستخدم Auth غير مرتبط بعضوية مشروع/فريق.
- مسار صلاحيات إضافي: Admin يضم مشاريع \`control.read\` إلى نطاق التحميل في \`3084\`، لكن SQL الخاص بـ\`count_project_member_directory_v2\` يسمح بـ\`team.read / team.manage\` أو صلاحيات عضوية العميل ولا يضيف \`control.read\` في شرط قراءة الدليل (\`62-75\`). لذلك مستخدم مشروع بصلاحية Control فقط قد يحصل على قائمة عضويات فارغة من الدالة حتى لو شملته قائمة JS.

**المقارنة:** \`clientSearch\` يستخدم debounce 260ms ثم تحميل دليل العملاء؛ \`memberSearch\` و\`teamSearch\` يصفّيان قوائم محمّلة. هذه الحقول ليست نفس مسار Smart Picker.

**إعادة إنتاج UI مصادق عليها:** NOT RUN. لا توجد سجلات مرشحين حالية ولا اختُبر متصفح Owner مصادق في هذه المهمة. سبب الفراغ أعلاه مثبت من استعلامات DB ومسار المصدر؛ ولا أدعي اختبار كتابة الاسم بصرياً.

## D — تغييرات الحالة: INSERT أم UPDATE؟

| الإجراء | المسار | أثر الصف | الدليل |
|---|---|---|---|
| حالة العملية \`planned → active → paused → completed\` | \`count_transition_session\` | UPDATE على صف \`count_sessions\` الحالي؛ لا INSERT. عند الإكمال يحدّث assignments المفتوحة إلى \`done\`. | DB \`count_transition_session:38-47\`. Trigger \`guard_session_lifecycle:65-153\` يقبل انتقالات محددة؛ \`planned→active\`, \`active→paused\`, \`paused→active\`, ثم \`active/paused/review→completed\` بشروط التسوية/المراجعة والإغلاق. |
| إسناد عداد جديد | \`count_assign_member_to_session\` | إذا لا يوجد صف مطابق للعملية/العضو/كل المواقع: INSERT. إذا وجد صف \`paused\`: UPDATE إلى \`assigned\`. إذا كان \`assigned/active\`: يرجع نفس الصف؛ إذا \`done\`: يرفض. | DB \`count_assign_member_to_session:66-85\`. |
| إتمام/إزالة إسناد قائم | \`count_transition_session\`, \`count_rotate_session_member\` | الإتمام UPDATE إلى \`done\`. إزالة العملية في المسار الحالي UPDATE \`count_assignments\` إلى \`paused\` ويضع snapshot إلى \`removed\`. | DB \`count_transition_session:43-47\`; \`count_rotate_session_member:48-63\`. |
| مسار إزالة قديم | \`count_mission_team_remove\` | يحدّث snapshot إلى \`removed\` ثم ينفذ DELETE على صفوف \`count_assignments\`؛ ليس UPDATE محفوظاً للصف الأساسي. | DB \`count_mission_team_remove_impl:45-58\`. |
| تغيير عضوية المشروع \`active ↔ paused\` | Edge action \`set_status\` | UPDATE على \`count_members\` الحالي. لا يقبل \`removed\`. | Edge \`functions/counting-provision-member/index.ts:217-253\`؛ قيد \`count_members_status_check\`. |
| تغيير حالة الحساب \`active ↔ paused\` | Edge \`set_account_status\` → \`count_set_user_account_status\` | UPDATE على \`count_user_accounts\` ويضيف سجل تدقيق في \`count_user_audit_log\`. | Edge \`126-136\`; DB \`count_set_user_account_status:47-51\`. |
| إعادة إسناد إلى عملية أخرى | \`count_assign_member_to_session\` بعد تحرير الإسناد السابق | صف العملية القديمة يبقى \`paused\` عبر مسار الإزالة، ويُنشأ صف INSERT جديد للعملية المستهدفة (أو UPDATE إذا كان هناك صف paused مطابق داخل العملية الهدف). | DB \`count_rotate_session_member:49-63\`, \`218-220\`; \`count_assign_member_to_session:66-85\`. |
| تغيير المشرف | \`count_set_session_supervisor\` | UPDATE على \`count_sessions.supervisor_member_id\` للصف الحالي؛ لا ينشئ صف إسناد في \`count_assignments\`. | DB \`count_set_session_supervisor:108-110\`. |

**عدد مسارات INSERT المحتملة في \`count_assignments\` ضمن المصفوفة: 2** — إنشاء إسناد للهدف عند عدم وجود صف مطابق، وإدخال/UPSERT إسناد العضو البديل عند التبديل. نقل الشخص إلى عملية أخرى يستعمل مسار إنشاء الإسناد للهدف. لا توجد مقارنة row-count قبل/بعد فعلية؛ لم يُنفّذ أي تغيير حالة أو DML في مهمة التشخيص.

**تعارض حي مؤثر:** Admin يستدعي \`counting-provision-member\` بالإجراء \`release_from_operations\` في \`countflow-admin.html:1877\`. لكن Edge Function المنشورة v18، ومصدرها المطابق على \`main\`، لا يحتويان هذا الإجراء ولا استدعاء \`count_release_member_from_project_operations\`. RPC التحرير موجود في DB، لكن ربطه بهذا الإجراء غير موجود في Edge v18. لذلك ادعاء Card §0 بأن إجراء Edge ينفذ التحرير الذري **غير مطابق للمصدر المنشور**.

## E — البيانات والتضخم والازدواج

### أعداد الصفوف الحية
| الجدول | الصفوف | الحكم |
|---|---:|---|
| \`count_sessions\` | 1 | OK — عملية واحدة مخططة |
| \`count_assignments\` | 0 | OK |
| \`count_entries\` | 0 | OK |
| \`count_products\` | 0 | OK |
| \`count_audit_log\` | 26 | OK — سجلات تدقيق، لا بيانات تشغيل مكررة ظاهرة |
| \`count_user_audit_log\` | 8 | OK — سجل سابق محفوظ |
| \`count_reconciliation_runs\` | 0 | OK |
| \`count_control_reconciliation_runs\` | 0 | OK |
| \`count_import_batches\` / \`count_import_rows\` | 0 / 0 | OK |
| \`count_teams\` / \`count_team_members\` | 0 / 0 | OK |

### التكرار وQA
- \`count_sessions\`: تكرار \`(project_id,name)\` = 0 مجموعات؛ \`id\` محمي بـPRIMARY KEY. لا يوجد UNIQUE على \`(project_id,name)\`.
- \`count_assignments\`: تكرار \`(session_id,member_id)\` = 0 مجموعات حالياً؛ الـUNIQUE الفعلي يشمل \`location_id\` أيضاً.
- \`count_products\`: تكرار \`(project_id,barcode)\` = 0 مجموعات؛ يوجد partial UNIQUE على \`(project_id,btrim(barcode))\`.
- استعلام QA_ المطلوب أعاد: sessions = 0، assignments = 0، products = 0.
- توجد 3 مشاريع، أحدها \`أرشيف QA_P3 Owner Cockpit\` بحالة archived. هو صف مشروع أرشيفي محفوظ؛ لا توجد له جلسات أو عضويات أو منتجات أو إسنادات أو إدخالات. لم يظهر ضمن استعلام QA التشغيلي المحدد لأنه ليس Session/Product.

### التدقيق، الاستيراد، وcount_entries
- \`count_audit_log\`: 26 سجلًا في ديسمبر 2026؛ التوزيع اليومي: 4 ديسمبر=2، 14 ديسمبر=3، 20 ديسمبر=6، 25 ديسمبر=15.
- **Import dedup: PROBLEM (سلوك كود، وليس تضخماً حالياً).** \`count_create_import_batch_impl\` يستقبل \`p_source_checksum\` لكنه لا يبحث عن checksum سابق؛ ينفذ INSERT مباشرة. لا يوجد UNIQUE index على \`source_checksum\`. لذلك رفع الملف نفسه مرة أخرى ينشئ Batch جديداً. حالياً 0 batches و0 checksummed rows.
- **Append-only: PROBLEM (ليس invariant مطلقاً).** \`count_record_entry\` يسجل العد عبر INSERT ويدعم idempotency على \`(session_id,client_event_id)\`. لكن Trigger \`aaa_resolve_count_entry_identifiers\` يستدعي \`resolve_count_entry_identifiers\` التي تنفذ UPDATE على \`product_id / branch_location_id / location_id\` بعد الإدخال. كذلك سياسة \`Owner full access entries\` هي ALL وتسمح للمالك بالتحديث/الحذف عبر RLS. إذن إدخال العد append-first، لكنه **ليس append-only محمياً على مستوى DB**.

**نتيجة E:** لا توجد حالياً مجموعات ازدواج أو صفوف QA تشغيلية غير مرغوبة مثبتة: **0 current bloat problems**. يوجد سلوك dedup ناقص للاستيراد، وقيود append-only غير مطلقة؛ وهما مشكلتا عقد/سلوك وليستا صفوف تضخم حالية.

## F — UNKNOWN / CONFLICT / NOT FOUND

1. **NOT RUN:** لا E2E مصادق لحقول Smart Search؛ لا يوجد حالياً اسم Counter أو Supervisor غير المالك يمكن استخدامه كتجربة دون إنشاء بيانات، وهذا محظور في هذه المهمة.
2. **UNKNOWN:** لا توجد قياسات row-count بعد تغيير حالة فعلي؛ تم تحديد INSERT/UPDATE من تعريفات الدوال فقط.
3. **CONFLICT:** سجل Staging يسجل 11 migration ذات صلة بتاريخ 25 ديسمبر، بينما شجرة \`main\` تحتوي 5 ملفات فقط من هذه الدفعة. الملفات المسجلة الحية وغير الموجودة على main: \`20261225001043\`, \`20261225002245\`, \`20261225162633\`, \`20261225163312\`, \`20261225163652\`, \`20261225171957\` (v5).
4. **CONFLICT:** Edge v18 لا يضم \`release_from_operations\` رغم أن Admin وCard يفترضان وجوده؛ مصدر Edge على main مطابق للمنشور.
5. **NOT ENFORCED:** لا قيد UNIQUE عالمي على \`member_id\`; الفحوص العالمية موجودة داخل RPC، لكن مسار RLS المباشر للمشرف لا يكررها.
6. **NOT FOUND:** لم يوجد حقل \`count_members.status='removed'\` صالح؛ قيد DB يقتصر على active/paused. كما لم يوجد \`operationEditCountersSearch\`؛ الاسم الفعلي \`operationEditUnifiedCounterSearch\`.

---
**الخلاصة المصدرية:** code HEAD \`0513e37cb41e1e888795e7e3e7233c86ced55f76\`; DB counts كما في الجداول أعلاه؛ لم تتغير أي بيانات أو ملفات تطبيق.
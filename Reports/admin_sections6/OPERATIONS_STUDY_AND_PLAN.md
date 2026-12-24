# دراسة تبويب إدارة العمليات وخطة تطويره — TASK F1
**التاريخ:** 2026-12-21 | **المستودع:** `papamohammed77-glitch/rawaea-app-countflow` | **الفرع:** `main`
**رأس المصدر:** `3d61a598b0af5601887159415f80e9eebbee6094` | **Supabase:** `rawaea-staging` / `hfzznsiprnwkpayskzhu`
**النطاق:** قراءة ساكنة للمصدر وكتالوج قاعدة البيانات وEdge؛ لا كود أو DB أو QA.

## 1. ما يوجد الآن

| العنصر | الملف / الأسطر | مصدر البيانات |
|---|---|---|
| غلاف التبويب وأزرار الإنشاء/التحديث | `countflow-admin.html:743–745` | `count_sessions`, `count_projects` |
| البحث والفلاتر | HTML `746–757`; ربط `5712–5732`; تطبيق `3097–3119` | جلسات محملة + العميل/الفرع/الموقع |
| سجل العمليات والأعمدة | HTML `759`; عرض `3142–3166` | `count_sessions`, `count_assignments`, `count_locations`, المشاريع والعملاء |
| إنشاء مهمة لاحقة | نموذج `sessionForm` `707–742`; helpers `5642–5705`; submit `5793–5835` | `count_create_task_for_client_v3` |
| تهيئة أول مساحة/عملية | handler `5537–5544` | `count_create_operation_with_teams` |
| تحرير/حذف عام للمهمة | بحث: `operationForm`, `editOperation`, `operationEdit`, `updateOperation`, `sessionEdit`, `deleteOperation`, `deleteSession`, `count_sessions UPDATE` | **NOT FOUND**؛ الموجود lifecycle والإسناد وتعيين المشرف |
| دورة الحالة والتسوية | `2387–2601` | `count_transition_session`, `count_reconcile_session`, `count_approve_reconciliation`, `count_generate_recount_tasks` |
| الفريق والإسناد والمشرف | `3282–3424`; bindings `5737–5740` | `count_assignments`, `count_teams`, `count_team_members`, `count_session_teams`, `count_session_team_members` |
| expected balances | الاستيراد `3657–3677`; التسوية `2577–2580` | `count_expected_balances` عبر RPC، لا استعلام مباشر من UI |
| الاستيراد | `3526–3680`; commit helper `2190–2202` | `count_import_batches`, `count_import_rows`; create/stage/commit RPCs |
| التصدير وسجل الملفات | `3681–3699`; bindings `5742–5745` | `count_exports` + Edge `counting-export-session` |
| المؤشرات وKPI الفريق | `3105–3108`, `3425–3470` | statuses + `count_session_kpis` + `count_operation_member_kpis` |
| التفاصيل | Workflow `2416–2550`; المسحات/دفتر العد `3471–3525`; التسوية `3700–3711` | entries, products, locations, reconciliation, alerts, devices, recount tasks |

**ما يفعله المصدر الآن**
- `operationForm` **NOT FOUND**؛ النموذج الحقيقي هو `sessionForm`.
- السجل يعرض 9 أعمدة بيانات (العميل، الفرع، الموقع، المهمة، الحالة، النوع، الأفراد المسندون، الإنشاء، الإغلاق) + «فتح المهمة»، ويقسم العرض إلى 50 صفاً.
- البحث والحالة ظاهران؛ النوع والتاريخ داخل «تصفية متقدمة». الفلاتر الزمنية حسب تاريخ الإنشاء.
- تفاصيل المهمة لا تُحمّل إلا بعد فتحها؛ تعرض 4 مؤشرات وتقدم الأصناف، آخر 10 مسحات، دفتر أصناف بصفحات، Workflow، وأقساماً مطوية للفريق والاستيراد/التصدير والتسوية.
- استيراد العملية يدعم CSV وXLSX وXLS؛ فرع XLS القديم يستخدم `parseProductImportFile` ثم يرسل الصفوف في دفعات 1000.
- تصدير العميل لا يتاح إلا بعد إغلاق المهمة واعتماد آخر تسوية؛ شرط الخادم أيضاً.
- إنشاء أول مساحة/عملية يمر عبر `projectForm`; إنشاء مهمة لاحقة عبر `sessionForm`. هما مساران/‏RPCs مختلفان.

## 2. الفجوة مقابل رؤية المالك

| الحالي | المستهدف | الفجوة |
|---|---|---|
| 9 أعمدة بيانات + إجراء | قائمة قصيرة: العميل/الفرع/المهمة/الحالة/التفاصيل | معلومات زائدة قبل اختيار المهمة؛ نقل النوع والتواريخ وعدد المسندين إلى التفاصيل |
| 4 مؤشرات حالة أساسية | بسيط بلا رسوم ولا لوحات إضافية | قريب من الهدف؛ لا حاجة إلى Dashboard جديد |
| الفلاتر المتقدمة مطوية | إظهار الضروري وإخفاء الباقي | النمط موجود؛ يحتاج تهذيباً بصرياً فقط |
| تفاصيل بها جداول متعددة ومجموعات | «تفاصيل» واضحة مع أقسام مرتبة | التفاصيل مخفية من مستوى السجل، لكن بعد الفتح كثيفة؛ أبقِ الأقسام الاختيارية مطوية |
| نموذج إنشاء بسيط ثم إعدادات اختيارية | خطوات مفهومة لا ترهق المستخدم | جيد أساساً؛ يمكن توحيد العرض بين أول عملية والعمليات اللاحقة |
| لا يوجد محرر عام بعد الإنشاء | تصحيح بيانات المهمة وفق ضوابط | فجوة منتج؛ يلزم تحديد ما يجوز تعديله أثناء/بعد العد |

**مرجع Card:** المبدأ الذي يذكر خمس وجهات Admin هو §3 **#9** في البطاقة الحالية؛ §3 #8 يخص Expected vs Counted vs Diff.

## 3. مصدر البيانات (إثبات)

### الجداول وحقولها
- `count_projects`: `id, client_id, name, code, status, created_by, created_at, updated_at`.
- `count_sessions`: `id, project_id, name, status, started_at, closed_at, created_by, created_at, updated_at, sync_barrier_version, queue_barrier_action, queue_barrier_run_id, queue_barrier_requested_at, operation_code, planned_start_at, planned_end_at, schedule_timezone, priority, counting_mode, show_expected_quantity, capture_images, require_images, allow_unknown_products, instructions, branch_location_id, operation_type, site_location_id, supervisor_member_id`.
- `count_assignments`: `id, session_id, member_id, location_id, status, assigned_at, project_id`.
- `count_expected_balances`: `id, project_id, session_id, product_id, location_id, expected_quantity, unit, source_batch_id, snapshot_at, created_at, updated_at`.
- `count_entries`: `id, session_id, project_id, product_id, location_id, member_id, client_event_id, quantity, unit, scan_code, device_id, counted_at, revision, supersedes_id, note, count_round, recount_task_id, unit_factor_to_base, base_quantity, entry_kind, correction_action, correction_target_quantity, raw_barcode, raw_shelf_barcode, raw_branch_barcode, branch_location_id`.
- `count_products`: `id, project_id, sku, barcode, name, category, base_unit, units, expected_qty, image_url, is_active, search_text, created_at, updated_at, catalog_product_id, client_product_id`.
- `count_locations`: `id, project_id, parent_id, location_type, code, name, sort_order, created_at`; `count_members`: `id, project_id, user_id, display_name, username, role, status, last_seen_at, created_at, role_id`.
- `count_teams`: `id, project_id, code, name, description, status, created_by, created_at, updated_at`; `count_team_members`: `id, project_id, team_id, member_id, team_role, status, added_by, created_at, updated_at`.
- `count_session_teams`: `id, project_id, session_id, team_id, status, assigned_by, created_at, updated_at, removed_at`; `count_session_team_members`: `id, project_id, session_team_id, member_id, assignment_id, assignment_origin, status, created_at, removed_at`.
- `count_import_batches`: `id, project_id, imported_by, source_name, row_count, accepted_count, rejected_count, status, error_report, created_at, session_id, source_format, source_checksum, started_at, completed_at, metadata, updated_at, mapping_id`.
- `count_import_rows`: `id, batch_id, project_id, row_number, raw_row, sku, barcode, product_name, category, base_unit, units, expected_quantity, location_code, location_id, product_id, row_status, error_codes, error_detail, created_at, processed_at, image_url, purchase_unit_cost, currency_code, purchase_unit, unit_factor_to_base, cost_source_type, cost_source_reference, cost_source_date, warning_codes`.
- `count_reconciliation_runs`: `id, project_id, session_id, run_number, status, expected_rows, counted_rows, matched_rows, variance_rows, uncounted_rows, total_expected, total_counted, created_by, approved_by, created_at, computed_at, approved_at, metadata, entry_count_snapshot`.
- `count_reconciliation_lines`: `id, project_id, run_id, session_id, product_id, location_id, product_sku, product_name, location_path, unit, expected_quantity, counted_quantity, variance_quantity, variance_percent, counted_events, counter_count, result_status, computed_at, expected_scope`.
- `count_recount_tasks`: `id, project_id, session_id, reconciliation_line_id, product_id, location_id, assigned_member_id, status, reason, first_count_quantity, second_count_quantity, variance_percent, created_by, reviewed_by, created_at, assigned_at, started_at, completed_at, reviewed_at, notes`.
- `count_alerts`, `count_presence`, `count_devices`: دعم التنبيهات وشدة/حالة التنبيه، الحضور/طابور المزامنة، والجهاز والمنصة والإصدار والحالة.
- `count_exports`: `id, project_id, session_id, requested_by, export_format, export_scope, status, storage_path, row_count, file_size_bytes, sha256, error_message, metadata, created_at, completed_at, expires_at`.

### Views وRPCs
- `count_operation_overview` VIEW موجود؛ أعمدته: `client_id, project_id, project_name, project_code, project_status, session_id, operation_name, operation_code, operation_status, planned_start_at, planned_end_at, schedule_timezone, priority, counting_mode, show_expected_quantity, capture_images, require_images, branch_location_id, active_products, entry_events, counted_products, counted_locations, active_counters, assigned_members, active_assignments, location_count, last_counted_at, operation_created_at, operation_type, active_teams, active_team_members`. يستخدمه Overview عند 2787–2789، **وليس** مصدر سجل Operations الذي يقرأ `count_sessions` عند 2703.
- `count_team_overview` VIEW موجود؛ أعمدته: `team_id, project_id, team_code, team_name, description, status, created_at, updated_at, active_members, assigned_operations, active_operations, completed_operations, entry_events, active_counters, counted_products, last_counted_at`.
- الإنشاء: `count_create_task_for_client_v3` (18 وسيطاً) و`count_create_operation_with_teams` (19 وسيطاً) موجودتان في `pg_proc` وتطابقان named args عند 5817 و5541.
- lifecycle: `count_transition_session(uuid,text)`, `count_reconcile_session(uuid)`, `count_approve_reconciliation(uuid)`, `count_generate_recount_tasks(uuid,uuid,numeric)`.
- KPI: `count_session_kpis(uuid)`; `count_operation_member_kpis(uuid)` يعيد بيانات العضو/الدور/حالة الإسناد/عدد المسحات والأصناف والمواقع وآخر نشاط.
- إسناد الفريق/الأفراد: `count_team_assign_to_session(uuid,uuid)`, `count_team_unassign_from_session(uuid,uuid)`, `count_assign_member_to_session(uuid,uuid)`, `count_remove_member_from_session(uuid,uuid)`, `count_set_session_supervisor(uuid,uuid)`.
- الاستيراد: `count_create_import_batch(uuid,uuid,text,text,text)`, `count_stage_import_rows(uuid,jsonb,integer)`, `count_commit_import_batch(uuid)`. التواقيع والـreturn types التي يستدعيها المصدر موجودة في `pg_proc`.
- مساعدات الدليل: `count_project_member_directory_v2(uuid[])`, `count_user_directory()` موجودتان.
- `count_expected_balances` snapshot per session/product/location؛ لا تقرأه صفحة Operations مباشرة. `count_reconcile_session` يجمعه مع effective counts ويحفظ runs/lines.

### Edge Functions
- `counting-export-session`: ACTIVE v19, `verify_jwt=true`, SHA256 `3680e7bb9cb0eba9db2fa5f9ddf3f67b27d370935f8f6703ef28b7496b903823`.
- يستدعيه المصدر عند 3693؛ يمرر `session_id` المختارة وformat/scope. يتحقق من Owner binding، يقرأ صف `count_sessions` المستهدف، يسجل `count_exports`، يكتب الناتج في `counting-exports` ويعيد Signed URL. نطاق client balance يتطلب المهمة مكتملة وآخر تسوية معتمدة وXLSX.
- **NOT FOUND** Edge actions للإنشاء أو الإسناد أو الاستيراد أو دورة الحالة؛ هذه RPCs PostgreSQL.

## 4. الخيارات

### Option 1 — قائمة مختصرة وتفاصيل مرتبة (موصى به)
- **الملفات:** `countflow-admin.html`, `tests/unit/countflow-quality.test.mjs`, `tests/e2e/smoke.spec.ts`; لا DB/Edge.
- **التقدير:** إزالة 50–90 سطراً وإضافة 35–65 سطراً (estimate، لا diff).
- **التغيير:** الأعمدة الأساسية: العميل/الفرع/المهمة/الحالة/فتح التفاصيل؛ انقل النوع والتواريخ والعداد المسند إلى meta؛ أبقِ الفلاتر؛ رتّب التفاصيل واجعل الفريق والاستيراد والتسوية/التصدير مطوية افتراضياً.
- **المخاطر:** منخفضة–متوسطة؛ تحافظ على IDs وRPCs والبيانات والصلاحيات.
- **QA بعد اعتماد التنفيذ:** Owner وClient Manager؛ الإنشاء الأول واللاحق؛ الفلاتر والحالات والترقيم؛ الإسناد والمشرف؛ دورة الحالة والتسوية والاعتماد وإعادة العد؛ CSV/XLSX/XLS والاستيراد المرجعي؛ التصدير لنفس session؛ RTL وموبايل وkeyboard.
- **Rollback:** revert للكود والاختبارات؛ لا rollback DB.

### Option 2 — قائمة + تنقل فرعي داخل تفاصيل المهمة
- **الملفات:** نفس الملفات؛ لا DB/Edge.
- **التقدير:** إزالة 120–200 سطر وإضافة 170–280 سطراً (estimate).
- **التغيير:** أقسام متنقلة: الملخص، الفريق، العد، الاستيراد، التسوية، التصدير؛ رحلة موحدة بصرياً لأول عملية والمهام التالية مع بقاء RPCs منفصلة.
- **المخاطر:** متوسطة–مرتفعة لتغيير التنقل والحالة والتحميل ومصفوفة الصلاحيات.
- **QA:** كامل QA للخيار 1، إضافة إلى التنقل/الرجوع/إعادة فتح المهمة وتبديل الدور وعدم تسرب بيانات session أخرى.
- **Rollback:** revert كود/اختبارات فقط؛ لا DB.

## 5. التوصية
**Option 1**: يحقق القائمة المختصرة والتفاصيل عند الطلب بأقل مخاطرة، ويحافظ على عقود RPC والبيانات التاريخية والتسوية والتصدير.

## 6. الأسئلة/الغموض
1. هل يريد المالك تحرير حقول المهمة العامة بعد الإنشاء (الاسم/النوع/المواعيد/الإعدادات)، أم يكتفي بالحالة والإسناد؟
2. هل تكون تهيئة أول عميل/عملية والمهام اللاحقة رحلة مرئية واحدة مع الاحتفاظ بمعاملتي RPC الحاليتين؟
3. ما تفاصيل المهمة التي ينبغي أن تبقى مفتوحة افتراضياً بعد فتحها؟

**حدود الإثبات:** فحص ساكن للمصدر، وقراءة `information_schema`/`pg_proc`/Views وEdge v19؛ لا QA/E2E/SQL writes ولا تعديلات كود أو Schema.

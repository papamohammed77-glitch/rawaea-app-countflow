# تقرير G19C-1 — الإغلاق النهائي لمسار الصنف المجهول

**الحالة:** G19C-1 IMPLEMENTED · Golden QA PASS · Quality + Counter CI PASS · Owner CLICK_OK PENDING  
**التاريخ:** 2026-12-31 · **الفرع:** main فقط  
**Baseline:** `76016befd677d1b61867b7673bb30fdd429a7173` · Phase 3 HEAD `b208ae30a9207f58ed76bd8a0a2b3195582b6d43` · docs HEAD `d104cddcad572845a06d71900b533729180e92f9` · Staging: `rawaea-staging` / `hfzznsiprnwkpayskzhu`  
**الحوكمة:** Card §0 + أول 200 سطر من CURRENT_STATE + تقرير G19B + milestones M-01→M-21 تمت قراءتها. `Reports/DEFERRED_ITEMS.md` تمت قراءته ولم يتغير.

## 0A — Counter: الوضع الحالي

### التنقل والتبويبات — `countflow.html`
| التبويب | الغرض | الدليل |
|---|---|---|
| اليوم | عرض العمليات المسندة حسب الحالة/الموعد وفتح العملية | `countflow.html:323-329`, `:1027-1076` |
| الجرد | التسلسل Branch → Shelf → Item، تحديد الموقع والكمية والحفظ | `:240-268` |
| سجلي | الملخص الشخصي حسب الموقع، تفاصيل القيود، السجلات غير المرتبطة | `:282-289`, `:2365-2429` |
| العمليات المكتملة | عرض العمليات والنتائج التاريخية | `:290-300`, `:2007-2085` |
| حسابي | بيانات العضوية/الجهاز وتسجيل الخروج | `:302-320` |

- لا يوجد bottom-tab إضافي باسم الصنف المجهول؛ الزر المستهدف غير موجود.
- شاشة الجرد الحالية بها بحث/مسح للصنف، كاميرا، بطاقة الصنف والكمية، حقل الملاحظة، وزر الحفظ: `:254-268`.
- يوجد مسار Inline لصنف غير معروف بعد فشل التعرف على باركود؛ ليس Modal لإدخال صنف يدوي بلا باركود/اسم: `:1650-1658`, `:1681-1723`.
- `note` الحالي ملاحظة عامة لعملية العد. `unknownCountUnit` وحدة ميدانية للصنف غير المعروف ذي الباركود.
- المسارات المهمة: `count_my_project_app_memberships` عند boot (`:1204-1255`)، `count_record_entry` للمنتج المعروف، `count_record_recount_entry` للإعادة، و`count_record_correction_entry` للتصحيح؛ الإدخال unknown الحالي يمر بإدراج مباشر idempotent في `count_entries` (`:802-820`, `:840-856`).
- الجداول المقروءة في Counter: `count_members`, `count_assignments`, `count_sessions`, `count_locations`, `count_products`, `count_entries`, `count_expected_balances`, `count_entry_images`; مزامنة العد unknown المباشرة تستخدم `count_entries` وStorage للأدلة عند وجودها.
- IndexedDB: قاعدة `countflow-offline-v1` بالإصدار 3، stores: `queue` بمفتاح `client_event_id`، `counter_state` بمفتاح `key`، `queue_meta` بمفتاح `key`: `:522-598`. الحفظ إلى queue ثم المزامنة/حذف المحلي بعد تأكيد الخادم: `:523-562`, `:822-903`.
- كاميرا الباركود: Native `BarcodeDetector` formats المتاحة من `ean_13, ean_8, upc_a, upc_e, code_128, code_39, itf, qr_code` ثم fallback إلى ZXing BrowserMultiFormatReader: `:2617-2677`.

## 0B — ما هو موجود اليوم للصنف المجهول

| القدرة | الحالة | الدليل |
|---|---|---|
| حفظ مجهول بباركود | YES | `beginUnknownProductDraft` ثم `saveDirectUnknownCountEntry`؛ `product_id=NULL`, `raw_barcode` = الباركود: `countflow.html:1681-1723` |
| حفظ مجهول بلا باركود مع وصف يدوي | NO | `saveDirectUnknownCountEntry` يرفض `!rawProduct`; حارس Staging يرفض null product/null raw barcode إذا الكمية غير صفر: SQL أدناه |
| Modal الحقول الستة المعتمد | NO | لا يوجد عنصر/معرّف/handler لـ«إضافة صنف مجهول»؛ الحقول الحالية Inline: `:254-268` |
| ربط تلقائي عند إضافة منتج ذي باركود مطابق | YES | `aaa_resolve_count_entry_identifiers` + `trg_resolve_products`؛ موجودان فعليًا، ولن يُنشأ Trigger مكرر |
| شاشة Admin للأصناف المجهولة | NO | قائمة التنقل تحوي Overview/Clients/Operations/Products/Roles/Members؛ ولا شاشة `count_entries WHERE product_id IS NULL`: `countflow-admin.html:533-562`, `:645-720` |
| تعديل سطر مجهول من Admin | NO في UI | لا محرر لسطر `count_entries`; شاشة محرر المنتجات تعدل كتالوج المنتج فقط: `:5747-5787` |
| ربط يدوي بسجل منتج موجود | NO في UI | لا Action من سطر العد؛ الربط الحالي آلي بالباركود فقط |
| إنشاء منتج جديد | YES ككتالوج عام | محرر المنتجات/‏`count_upsert_item_unified`: `countflow-admin.html:5747-5787`; لا يربط سطر unknown يدويًا |
| جمع الإدخالات بعد ربط product_id | YES | `counting_private.session_effective_counts` يجمع حسب `product_id, location_id`; `count_operation_live_variance` يجمع النتائج بحسب المنتج والموقع؛ SQL أدناه. الإدخال null مستثنى حتى يصبح مربوطًا |
| تعديل/حذف count_entries | Owner فقط حاليًا | RLS: `Owner full access entries` وINSERT/SELECT policies؛ UPDATE/DELETE trigger يسجل `count_audit_log`. لا تغيير هنا في Phase 0 |

### Triggers مثبتة على Staging — لا نكرر الموجود
1. `aaa_resolve_count_entry_identifiers`: AFTER INSERT → `public.resolve_new_count_entry_identifiers()` → `counting_private.resolve_count_entry_identifiers(NEW.id)`. يربط product_id الفارغ بمنتج نشط في نفس المشروع عند تطابق `raw_barcode`؛ ثم يحاول حل branch/shelf identifiers. الدالة لا تحتاج نسخة ثانية.
2. `trg_resolve_products`: AFTER INSERT OR UPDATE OF barcode, units, base_unit على `count_products` → `public.resolve_pending_product_entries()`; تمر على قيود المشروع التي `product_id IS NULL` وتطابق `raw_barcode` مع باركود المنتج ثم تستدعي الدالة القائمة ذاتها.
3. `count_entries_unit_conversion_guard`: BEFORE INSERT OR UPDATE OF product_id, quantity, unit؛ يحسب `unit_factor_to_base` ويعيد حساب `base_quantity` المولّد.
4. `count_entries_unknown_scope_guard`: BEFORE INSERT؛ يفرض نطاق الجلسة/العضوية/الفرع/الرف وشرط تعريف الصنف المجهول.
5. `count_entries_audit_update_delete`: AFTER UPDATE OR DELETE؛ يسجل before/after في `count_audit_log`.
6. `count_entries_auto_anomaly_alerts` و`count_entries_auto_anomaly_alerts_on_resolution` و`count_entries_queue_barrier_guard` و`countflow_broadcast_changes_trigger` محفوظة دون تعديل في Phase 0.

## 0C — Schema: `information_schema.columns` كاملًا

الاستعلام الفعلي المنفذ:
```sql
select ordinal_position,column_name,data_type,udt_schema,udt_name,is_nullable,
       column_default,character_maximum_length,numeric_precision,numeric_scale
from information_schema.columns
where table_schema='public' and table_name='count_entries'
order by ordinal_position;
```

| # | column | data_type | NULL | ملحوظة |
|---:|---|---|---|---|
| 1 | id | uuid | NO | gen_random_uuid() |
| 2 | session_id | uuid | NO | |
| 3 | project_id | uuid | NO | |
| 4 | product_id | uuid | YES | يدعم NULL للصنف المجهول |
| 5 | location_id | uuid | YES | |
| 6 | member_id | uuid | NO | |
| 7 | client_event_id | uuid | NO | idempotency |
| 8 | quantity | numeric | NO | |
| 9 | unit | text | NO | |
| 10 | scan_code | text | YES | |
| 11 | device_id | text | YES | |
| 12 | counted_at | timestamp with time zone | NO | now() |
| 13 | revision | integer | NO | default 1 |
| 14 | supersedes_id | uuid | YES | |
| 15 | note | text | YES | قابل لإعادة الاستخدام بصيغة منظمة مع المحافظة على ملاحظات العد |
| 16 | count_round | smallint | NO | default 1 |
| 17 | recount_task_id | uuid | YES | |
| 18 | unit_factor_to_base | numeric | NO | default 1 |
| 19 | base_quantity | numeric | YES | GENERATED ALWAYS AS quantity * unit_factor_to_base |
| 20 | entry_kind | text | NO | default 'count' |
| 21 | correction_action | text | YES | |
| 22 | correction_target_quantity | numeric | YES | |
| 23 | raw_barcode | text | YES | معرف الباركود الخام للصنف |
| 24 | raw_shelf_barcode | text | YES | |
| 25 | raw_branch_barcode | text | YES | |
| 26 | branch_location_id | uuid | YES | |

### إجابات أسماء الحقول المطلوبة
- `notes`: NO (الموجود `note TEXT` مفرد).
- `description`: NO كعمود مستقل.
- `is_weight`: NO.
- `unit_id`: NO.
- `entry_unit`: NO (الموجود `unit TEXT`).
- `weight_grams`: NO.
- `quantity`: YES.
- `unit`: YES.
- `base_quantity`: YES، generated.
- `note TEXT`: YES؛ reuse possible.
- **STOP CHECK:** لا ينطبق؛ الوصف اليدوي يمكن حفظه داخل `note` الموجود دون عمود جديد. قرار الترميز التنفيذي: قيمة `note` لسطر unknown الجديد ستحتوي وصفًا وملاحظة ونوع عدّ مُعنونين بصيغة قابلة للفك؛ السجلات القديمة ذات الملاحظات العادية تبقى كما هي. لا DDL ولا عمود جديد مطلوب.

### SQL مخرجات إضافية حقيقية
- RLS: `count_entries.relrowsecurity=true`; `count_products.relrowsecurity=true`; `count_audit_log.relrowsecurity=true`.
- Policies على `count_entries`: Owner full access = ALL؛ `count_entries_insert` = `can_insert_count_entry(...)`؛ SELECT للمشرف/المخول وفق `can_read_count_entry`. لا policy UPDATE/DELETE لمستخدم Counter أو Admin غير Owner. Trigger التدقيق موجود للتغييرات المسموحة.
- Triggers: `aaa_resolve_count_entry_identifiers`, `count_entries_audit_update_delete`, `count_entries_auto_anomaly_alerts`, `count_entries_auto_anomaly_alerts_on_resolution`, `count_entries_queue_barrier_guard`, `count_entries_unit_conversion_guard`, `count_entries_unknown_scope_guard`, `countflow_broadcast_changes_trigger` — جميعها ENABLED (`O`).
- عينة Staging وقت التشخيص: `total_entries=0`, `product_unknown=0`, `barcode_unknown=0`, `description_candidate_unknown=0`. لذلك لا توجد سجلات تشغيلية قديمة في العينة لتعديلها.

## 0D — قرار الانتقال
**Phase 0 PASS — يسمح بالانتقال إلى Phase 1.** إعادة استخدام `note` ممكنة دون schema change. يلزم في Phase 1 توسيع الحارسين الحاليين للسماح بسطر مجهول موصوف بلا باركود فقط، مع إبقاء شرط نطاق الجلسة والعضوية والموقع؛ وعدم إنشاء/تعديل Trigger `aaa_resolve_count_entry_identifiers` أو `trg_resolve_products`.

**لم يتم في Phase 0:** أي تعديل كود/SQL، أي إدخال بيانات، أي تعديل RLS/GRANT، وأي تعديل على DEFERRED_ITEMS أو milestones.

**الالتزام بالتسلسل:** تم التحقق من كل commit على main قبل بدء المرحلة التالية.


## PHASE 1 — Counter unknown-item modal + save (COMMIT VERIFIED)

**Commit:** e48166fbe47c7ac16ac9e9b9fc2293961347bb6f.

- زر «إضافة صنف مجهول» والمودال ذي الحقول الستة: الوصف، الكمية، قطعة/وزن، الوحدة، باركود اختياري، ملاحظات: countflow.html:257,332-344.
- التفعيل يتطلب جلسة نشطة وعضوية Counter فعالة وفرعًا ورفًا محددين وعدم وجود مسودة أخرى: countflow.html:600-621,1304-1311,1751-1808.
- الوصف والنوع والملاحظات تحفظ في note TEXT بعلامة واضحة، والباركود الاختياري في raw_barcode وscan_code، مع product_id=NULL أولًا: :1659-1668,1766-1797.
- الإدخال يستخدم طابور IndexedDB الحالي queue ثم syncQueue وsyncUnknownCountEntryDirectly؛ لا store جديد ولا RPC بديل: :522-562,817-836.
- «سجلي» يعرض الوصف من الطابور أو الخادم: :2457-2510.
- Counter E2E tests/e2e/smoke.spec.ts:4343-4390 PASS؛ offline queue ثم online sync ثم إفراغ الطابور. Unit: tests/unit/countflow-quality.test.mjs:332-347 PASS.

### Staging guard changes
تم توسيع counting_private.guard_unknown_count_entry_scope() وcounting_private.set_count_entry_unit_factor() فقط لقبول marker الوصف بلا باركود، مع بقاء ضوابط الجلسة/العضوية/المشروع/الفرع/الرف. ملفات الترحيل:
- database/migrations/20261231090000_countflow_g19c1_unknown_description_support_v1.sql
- database/migrations/20261231090100_countflow_g19c1_unknown_description_marker_fix_v2.sql

لا DDL، لا جدول/عمود جديد، لا RLS/GRANT/policy، ولا تعديل على aaa_resolve_count_entry_identifiers أو trg_resolve_products. بقي count_entries 26 عمودًا ومشغل AAA واحدًا.

## PHASE 2 — Admin resolution + aggregation (COMMIT VERIFIED)

**Commit:** d6a33a4feeff11c080aaa619c78f884866e1bca2.

- شاشة Owner-only unknownItemsNav / tab-unknown-items: countflow-admin.html:554,722-740.
- المرشحات: project/session/location/counter/date/search: :725-735. القائمة تجلب product_id IS NULL وتعرض وصف/كمية/موقع/عداد/وقت: :1603-1644.
- محرر الباركود والاسم والوحدة والكمية والنوع والملاحظات: :1145-1174,1645-1663.
- بحث وربط منتج نشط من نفس المشروع: :1664-1703؛ أو إنشاء منتج جديد بهوية واحدة على الأقل (باركود أو SKU) مع الاسم والوحدة: :1718-1804. اختُبر إنشاء SKU-only فعليًا؛ trigger Master القائم أنشأ CFI barcode وربط catalog_product_id.
- اسم السطر المعدل محفوظ في note marker؛ لا يُعاد تسمية Master Product عند ربط منتج موجود.
- aggregateUnknownResolvedProduct يقرأ كل إدخالات count_entries للمنتج ويجمع base_quantity: :1704-1716.
- Unit Admin contract tests/unit/countflow-quality.test.mjs:7120-7137 PASS؛ Owner E2E tests/e2e/smoke.spec.ts:5029-5142 PASS.

## PHASE 3 — Integrity + Golden QA + CI (COMMIT VERIFIED)

**Commits:** implementation + baseline QA b208ae30a9207f58ed76bd8a0a2b3195582b6d43؛ SKU-only identity follow-up 3cf3666a0b26abd0a27069b5d305533f17c1cb1f.

- Golden QA: tests/QA_G19C1_integrity_rollback.sql:1-191، على Staging داخل BEGIN/ROLLBACK.
- qa_status=PASS؛ السطر المحلول product_id=c19c1000-0000-4000-8000-000000000001، quantity=4، unit_factor_to_base=1، base_quantity=4. كان للمنتج إدخال سابق 7؛ الإجمالي بعد الربط 11 من إدخالين.
- Join count_assignments→count_sessions→count_entries→count_products = 2؛ orphan counts كلها صفر.
- محاولتا Counter UPDATE/DELETE أعادتا 0 صفوف؛ counter_update_delete_gate=PASS. سياسات UPDATE/DELETE لغير المالك=0.
- SKU-only: `count_products` أُدخل بـSKU وbarcode=NULL؛ `ensure_project_item_master` الحالي ولّد CFI barcode وربط `catalog_product_id`. Golden QA أكد الكيان الناتج؛ بعد ROLLBACK بقيت QA entries/products/catalog=0 والجلسة planned. count_entries_columns=26؛ aaa_resolve_trigger_count=1.

### CI — final Phase 3 HEAD
| Workflow | Run ID | Result |
|---|---:|---|
| Quality | 53042967480 | SUCCESS — 399 Unit PASS; Browser 88 PASS / 6 SKIP / 0 FAIL |
| Counter | 53042967230 | SUCCESS — 399 Unit PASS; Browser 87 PASS / 7 SKIP / 0 FAIL |

Counter offline→sync E2E وAdmin existing/new/SKU-only product resolution E2E اجتازا في المسارين. M-01→M-21 محفوظة؛ regression gate PASS.

## Integrity boundaries / UNKNOWN

1. Trigger count_entries_audit_update_delete مفعّل. لكن count_audit_skip_platform_owner_actor القائم على count_audit_log يحجب إدخالات Owner بإرجاع NULL. Golden QA أثبت owner_entry_audit_suppressed_by_existing_policy=1 وowner_entry_audit_log_rows=0. لم أغير هذه السياسة العامة؛ تسجيل عمليات Owner يتطلب قرارًا حوكميًا مستقلًا.
2. Live Owner CLICK_OK لم ينفذ بحساب حي؛ CI يستخدم Mock E2E، بينما SQL أثبت المسار على Staging الحقيقي داخل rollback.
3. لا عمود description/is_weight/weight_grams؛ استخدمنا note marker. note مفرد وليس notes.
4. ربط صنف قائم لا يغير اسمه العام؛ الوصف المعدل يبقى في note. إنشاء صنف جديد يقبل SKU أو barcode؛ عند SKU-only ولّد الـMaster trigger باركود CFI كما أثبت SQL QA.
5. DEFERRED_ITEMS لم يتغير. لم نلمس Supervisor/Items/Clients/Control أو G17/P1 أو visual polish.

## PHASE 4 — Report + milestones + handover

M-22: Counter description-only unknown capture + offline sync + Owner resolution to existing/new project product; create by SKU or barcode including SKU-only with generated CFI barcode; aggregate all base_quantity entries. Evidence: Counter E2E :4343, Admin SKU-only E2E :5029-5144, Golden QA, Quality 53042967480, Counter 53042967230.

### Owner CLICK_OK — six steps
1. سجّل الدخول إلى Counter بحساب فعّال وافتح عملية نشطة مسندة إليك.
2. حدّد الفرع والرف/الخانة واضغط «إضافة صنف مجهول».
3. أدخل الوصف والكمية والنوع (قطعة/وزن) والوحدة؛ اترك الباركود فارغًا، وأضف ملاحظات ثم احفظ.
4. اختبر offline وتأكد من وجود الصف في IndexedDB queue؛ أعد الاتصال وانتظر تأكيد المزامنة وإفراغ الطابور.
5. كمالك المنصة افتح «الأصناف المجهولة»، استخدم مرشحات العملية/الموقع/العداد/التاريخ، ثم عدّل السطر واربطه بمنتج قائم أو أنشئ منتجًا جديدًا بهوية SKU أو Barcode.
6. تحقق من اختفاء السطر من قائمة المجهول، وثبوت product_id، وأن إجمالي المنتج يشمل الإدخالات السابقة والجديدة بوحدة الأساس.

قبل CLICK_OK: جلسة Staging عادت planned بعد rollback؛ يجب أن يبدأ المشرف عملية حقيقية ويكون للعداد رف داخلي مسند وسياق منتج/جرد مناسب. لا تُحسب تجربة Owner المباشرة من CI/SQL.

### Rollback
Counter يحتفظ بالقيود في IndexedDB حتى تأكيد الخادم؛ لا تحذف queue يدويًا. المنتج الجديد لا يُحذف آليًا بعد ارتباط إدخالات به. Golden QA كله BEGIN/ROLLBACK وresidual=0. Rollback الكودي بالعكس P2 ثم P1 ثم P0؛ لا تحذف migrations أو function changes يدويًا. مراجعة Owner audit suppression قرار منفصل.

**Final:** G19C-1 implementation + Golden QA + both CI workflows PASS. Owner CLICK_OK PENDING.

Phase commits:
- P0 d74e1e0d3e286caa32ac64508d6b1a52ae961544
- P1 e48166fbe47c7ac16ac9e9b9fc2293961347bb6f
- P2 d6a33a4feeff11c080aaa619c78f884866e1bca2
- P3 b208ae30a9207f58ed76bd8a0a2b3195582b6d43 + SKU-only identity follow-up 3cf3666a0b26abd0a27069b5d305533f17c1cb1f
- P4 this report/milestones commit.

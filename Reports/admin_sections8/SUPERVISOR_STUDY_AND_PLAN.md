# دراسة تطبيق المشرف وخطة التبسيط — G3

**التاريخ:** 22 ديسمبر 2026 — Africa/Cairo  
**المستودع:** `papamohammed77-glitch/rawaea-app-countflow` — `main`  
**Main HEAD:** `c803030c70e6121c56cc241e197cfcd04520a1a1`  
**المصدر:** `Countflow-supervisor.html` — 1,109 سطر — Blob `cd30eb1a859f84160f019fd15957e188b731aa3a`  
**Supabase:** `rawaea-staging` — `hfzznsiprnwkpayskzhu` — ACTIVE_HEALTHY  
**النطاق:** قراءة فقط؛ لا تعديل تطبيق أو قاعدة بيانات، ولا QA ولا E2E.

## 1. خلاصة CTO

لا يبدأ G3 من الصفر. LVE-848 سبق أن فصل التبويبات إلى: اليوم، العمليات، الفريق، مؤشرات الأداء؛ وأدخل التحميل الكسول والتنقل بلوحة المفاتيح. المرحلة الحالية هي تثبيت صحة الفروقات، ثم التهذيب دون فقد الوظائف.

**فجوتان مثبتتان:**
1. لا يملك `authenticated` امتياز SELECT على `count_recount_tasks` رغم أن تفاصيل الفروقات تقرأه مباشرة، ومحرك الكميات الفعلية الذي تستعمله Heatmap/KPI يقرأه أيضاً. فجوة ACL مؤكدة؛ لم يُختبر الاستدعاء بجلسة JWT لمشرف حقيقي.
2. نافذة فرق الموقع تتعامل مع غياب العد ككمية صفر، وتحسب `0 - expected` وتعرض عجزاً. الموضع غير المعدود يجب أن يكون «لم يكتمل العد». نافذة تفاصيل الصنف تميّز هذه الحالة بصورة صحيحة.

أداء 90K صنف = **UNKNOWN**؛ بيانات Staging صغيرة ولا تمثل هذا الحمل.

## 2. جرد التطبيق الحالي

| العنصر | الملف / السطور | مصدر البيانات / الدور |
|---|---|---|
| تسجيل الدخول والجلسة | 35–41، 129–189، 1010–1109 | Supabase Auth؛ `count_my_project_app_memberships` و`count_my_account_app_role` |
| اختيار المشروع والعملية | 41، 190–213، 376–437 | `count_projects` و`count_sessions` |
| اليوم والتقدم | 43–53، 660–689 | عمليات اليوم والجارية، التقدم، Heatmap |
| Heatmap | 49–52، 687–689 | `count_session_heatmap` |
| العمليات | 54–56، 376–437، 1090–1092 | قائمة، بحث، حالة، اختيار العملية |
| الفريق | 57–74، 214–241 | أعضاء، إسناد، حضور، أجهزة، صور واستثناءات |
| إسناد/إراحة/تبديل/استئناف | 242–375، 1036–1050، 1093–1099 | `count_assignments` upsert و`count_rotate_session_member` |
| عدادات مؤهلون | 232–238 | `count_project_count_capable_members` |
| صور الأرفف | 500–529 | `count_shelf_images` وStorage `shelf-images` |
| intake قديم | 67، 530–659 | `count_pending_intakes` و`count_pending_intake_resolutions` — عرض فقط |
| باركود مجهول جديد | 620–659 | `count_entries` حيث `product_id IS NULL` — عرض فقط |
| مؤشرات الأداء | 75–83، 674–686 | `count_session_kpis` و`count_operation_member_kpis` |
| آخر العدود والأدلة | 660–674 | آخر 150 حدثاً من `count_entries` و`count_entry_images` |
| التنبيهات | 927–932 | `count_alerts` — عرض فقط |
| تفاصيل سجل الصنف | 85–88، 438–499، 1057–1064 | بحث، تصفية، صفحات، تحديث وإغلاق |
| تفاصيل فروق الموقع/الصنف | 735–913 | entries + expected + recount tasks + products |
| نافذة تدوير العضو | 90–91، 320–375 | استبدال/إراحة/استئناف دون حذف سجل العد |
| تثبيت PWA | 35، 1100–1106 | `CF_Core.createInstallController` |

**التبويبات:** اليوم (العملية/التقدم/التغطية)، العمليات (قائمة وبحث وحالة)، الفريق (إسناد وروستر وحضور وأجهزة وصور وسجلات)، مؤشرات الأداء (ملخص وأداء وآخر عدود وتنبيهات).

**كل التفاعلات:** تسجيل الدخول والخروج وتبديل الحساب، تثبيت التطبيق، اختيار المشروع/العملية، التنقل بالماوس والأسهم وHome/End، فتح بطاقات العمليات، بحث وتصفية، تحديث Heatmap، فتح تفاصيل الموقع/الصنف، إسناد عداد، إراحة/تبديل/استئناف عضو، تحديث الصور والاستثناءات وKPI والنشاط، بحث/تصفية/صفحات تفاصيل العد، فتح الأدلة. لا توجد أزرار لإنشاء حسابات أو استيراد أو تعديل أرصدة أو اعتماد تسوية أو إغلاق عملية.

**TODO/FIXME:** لا توجد كلمات `TODO`, `FIXME`, `XXX`, `HACK`, `NOT_IMPLEMENTED`. يوجد تعليق يثبت أن `count_pending_intakes` مسار تاريخي مستقل، ويظل للعرض فقط في المشرف.

## 3. مصادر البيانات والكتابة

**الجداول المقروءة مباشرة:**  
`count_projects`, `count_sessions`, `count_locations`, `count_assignments`, `count_members`, `count_entries`, `count_products`, `count_expected_balances`, `count_recount_tasks`, `count_pending_intakes`, `count_pending_intake_resolutions`, `count_entry_images`, `count_shelf_images`, `count_presence`, `count_devices`, `count_alerts`, `count_session_teams`, `count_session_team_members`, `count_team_members`.

**RPCs:** `count_my_project_app_memberships`, `count_my_account_app_role`, `count_project_count_capable_members`, `count_session_heatmap`, `count_session_kpis`, `count_operation_member_kpis`, `count_rotate_session_member`.

**الكتابة في التطبيق:** upsert على `count_assignments`، وRPC تدوير العضو فقط. لا كتابة من واجهة المشرف إلى entries أو expected balances أو products أو alerts أو sessions أو devices.

## 4. إثبات قاعدة البيانات — SELECT فقط

### RLS وعزل العمليات

كل الجداول الـ18 التالية لديها `relrowsecurity=true`: `count_alerts`, `count_assignments`, `count_devices`, `count_entries`, `count_entry_images`, `count_expected_balances`, `count_locations`, `count_members`, `count_pending_intake_resolutions`, `count_pending_intakes`, `count_presence`, `count_products`, `count_projects`, `count_recount_tasks`, `count_session_team_members`, `count_session_teams`, `count_sessions`, `count_shelf_images`.

`count_sessions.supervisor_member_id` موجود كـ UUID nullable. `is_assigned_session_supervisor(session_id)` يطابق عضوية المشرف النشطة بالجلسة. `count_projects_read` لا يكشف مشروعاً بلا عملية مرتبطة، و`count_sessions_read` يعتمد `can_read_count_session(id)`. تحديث الجلسة يستثني المشرف. قراءة العد/الأرصدة/الأعضاء/الحضور/الأجهزة/الصور/التنبيهات مقيدة بالعملية أو أعضاء العدادات المسندين إليها. الإسناد نفسه session-scoped وإلى عداد مؤهل.

### ACL إعادة العد — فجوة مثبتة

**الناتج المقروء:**
```text
authenticated SELECT count_entries           = true
authenticated SELECT count_expected_balances = true
authenticated SELECT count_recount_tasks     = false
```

واجهة تفاصيل الموقع والصنف تستعلم مباشرة من `count_recount_tasks`. سياسة الجدول تسمح عبر `reconciliation.read/approve` أو `team.manage` أو `control.read` أو `can_access_recount_task`. لكن `has_project_permission()` تحجب هذه الصلاحيات عن System Supervisor، و`can_access_recount_task` تستبعد دور المشرف. لذلك لا تمنح علاقة الإسناد وحدها قراءة الجدول.

كذلك `count_session_heatmap` و`count_session_kpis` SECURITY INVOKER وتستعملان `counting_private.session_effective_counts`؛ وهذه الدالة SECURITY INVOKER وتقرأ `count_recount_tasks`. ACL وتعريف الدوال يشيران إلى احتمال قوي لفشل RPC عند التنفيذ تحت authenticated. **لم يتم استدعاء RPC باستخدام JWT مشرف حقيقي؛ نص الخطأ runtime غير مثبت.**

لا أوصي بمنح SELECT عام. يلزم RLS أو RPC يقيّد القراءة بالعملية المسندة، مع حفظ عزل بقية الأدوار.

### الصلاحيات الفعلية

توجد صفوف منح تاريخية واسعة في `count_role_permissions`، لكن `has_project_permission()` تطبق قائمة سماح خاصة بدور System Supervisor، ولا تسمح فعلياً إلا بـ`app.supervisor.access`, `operation.read`, `count.entry.read`, `catalog.read`, `project.read`. المنح الخام الأخرى ليست دليلاً على صلاحيات نافذة.

### RPC / Realtime

- `count_session_heatmap`, `count_session_kpis`, `count_operation_member_kpis`: SECURITY INVOKER؛ authenticated EXECUTE=true؛ anon=false.
- `count_rotate_session_member`: SECURITY DEFINER مع فحوص العضوية والعملية والنطاق؛ anon ممنوع.
- `countflow_private_topic_read`: قناة المشروع ممنوعة عن Supervisor app؛ قناة الجلسة مشروطة بربط المشرف.

## 5. الأداء والاتصال

- Heatmap يجمع المواقع والمتوقع والفعلي على الخادم للجلسة المختارة، ولا يسحب كل العدود للمتصفح.
- الفهارس: `count_entries_session_idx(session_id,counted_at DESC)`; `count_entries_product_location_idx(session_id,product_id,location_id,counted_at DESC)`; `count_entries_member_idx(session_id,member_id,counted_at DESC)`; `count_expected_session_product_idx(session_id,product_id,location_id)`; `count_recount_tasks_queue_idx(project_id,session_id,status,created_at DESC)`.
- آخر النشاط محدود بـ150. تفاصيل الموقع/الصنف تجلب صفحات 1,000 صف حتى 200,000 صف لكل جدول ثم تجمع في JavaScript.
- KPI يستدعي `count_session_kpis` مرتين بمسار تبويب KPI (عبر `loadLive` و`loadKpis`).
- تقديرات Staging: entries=1، expected=1، sessions=2، locations=6، members=9، recount_tasks=0؛ ليست اختبار حمل. 90K = UNKNOWN.
- Realtime على member/session channels؛ polling عام 30 ثانية وHeatmap كل 10 ثوانٍ في تبويب اليوم؛ تحديث عند العودة. يوجد listener لـ`online` ولا يظهر listener لـ`offline`.
- لا IndexedDB أو localStorage في Supervisor. Service Worker يخزن shell/assets فقط؛ Auth/REST/Storage/Edge network-only. المشرف ليس تطبيق العد Offline.

## 6. الفجوات مقابل رؤية المالك

| الحالي | المستهدف | الفجوة |
|---|---|---|
| أربع تبويبات سبق فصلها | وصول سريع للعملية والفريق والفروقات | تهذيب موضعي، لا إعادة بناء |
| غير المعدود يتحول إلى عجز | تمييز «لم يكتمل العد» | خطأ حساب/عرض مثبت |
| مهام إعادة العد لا تُقرأ | الفعلي يتضمن إعادة العد | فجوة ACL/RLS |
| التفاصيل تجمع في المتصفح | أداء ملائم لعمليات كبيرة | 90K غير مقاس |
| Realtime + polling | اتصال مفهوم دون تكرار | KPI query مكرر وتوقيتا تحديث |

## 7. الخيارات

### الخيار 1 — إصلاح صحة الفروقات أولاً (موصى به)

إتاحة قراءة آمنة ومقيدة لمهام إعادة العد ومحرك الفعلي للجلسة المسندة، ثم تعديل نافذة فرق الموقع لعرض الموضع غير المعدود كـ«لم يكتمل العد». بعدها تهذيب بصري خفيف.

- الملفات المحتملة: `Countflow-supervisor.html`، migration additive، اختبارات RLS/RPC/Unit/Playwright وتقارير.
- عدد الأسطر: UNKNOWN قبل اعتماد طريقة الإصلاح.
- المخاطر: كشف مهام خارج العملية؛ يجب تقييد القراءة بـsession داخل RLS/RPC.
- QA: عملية `QA_` فيها expected غير معدود ومهمة إعادة عد؛ JWT لمشرف مسند وغير مسند؛ اختبار Heatmap والتفاصيل؛ تنظيف وإثبات صفر.
- Rollback: عكس migration بعد مراجعة المستهلكين وإرجاع commit التطبيق؛ لا حذف بيانات تشغيل.

### الخيار 2 — تهذيب بصري فقط الآن

تبسيط بطاقات الفريق والمؤشرات والأزرار، منع تكرار KPI query وتحسين حالة الاتصال دون تغيير DB أو التبويبات.

- الملفات: `Countflow-supervisor.html` والاختبارات والتقرير.
- عدد الأسطر: UNKNOWN قبل اختيار الشاشات.
- المخاطر: تبقى فجوة إعادة العد والعجز الكاذب.
- QA: Unit/Playwright وقراءة حقيقية؛ قبول الفروقات يظل معلقاً.
- Rollback: revert لالتزام UI واحد على main.

## 8. التوصية

**الخيار 1 أولاً.** لا يصح تجميل شاشة الفروقات قبل ضمان قراءة إعادة العد ومنع ظهور الموضع غير المعدود كعجز. بعدها نكمل التبسيط دون تبويبات إضافية أو حذف ميزات.

## 9. الغموض

- JWT مشرف حقيقي: NOT RUN.
- أداء 90K: UNKNOWN.
- قبول المالك البصري على Main الحالي: PENDING.
- GitHub Code Search أعاد صفراً في المستودع الخاص؛ جُلب الملف كاملاً وفُحص مباشرةً مع Tree. صفر البحث ليس دليلاً على غياب عنصر.
- LVE-848 browser evidence تاريخي بتاريخ 15 ديسمبر ولا يثبت E2E على HEAD الحالي.

## 10. الحدود

- لا تعديل تطبيق أو migration أو ACL/RLS أو RPC أو Edge أو Storage أو Realtime.
- لا DDL/DML، لا QA data، ولا E2E في G3.
- الدين العام: 65 جدولاً في public بلا RLS، مؤجل ولم يُمس. الجداول الـ18 الخاصة بمسارات المشرف مفعّل عليها RLS.
- CI منفصل: Quality Gate run `51137205116` وCounter Quality run `51137204991` على commit `4cbaa45772dc0577b0213d8b32d4806eb52bb02f` انتهيا FAILURE؛ لا push runs مرجعة على HEAD الحالي. السبب لم يُشخّص في G3.

**NEXT:** Owner يختار الخيار 1 أو 2؛ الموصى به الخيار 1.

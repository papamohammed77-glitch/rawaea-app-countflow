# CountFlow — Accepted Milestones

**Rule:** Every accepted behavior is recorded. Before any edit → check whether it touches a milestone → run its regression tests → if any fails, STOP and report. A task must update this registry before handoff.

| id | behavior | accepted date | commit | evidence (test/file) |
|---|---|---|---|---|
| M-01 | تبويب Team: قائمتا assignMember / assignLocation تفتحان وتعرضان العدادات المؤهلين والمواقع الداخلية التابعة للعملية فقط. | 2026-12-30 | ac914b0b39b3266a029df9361c2c717e9ed6b0bf | Countflow-supervisor.html: operationLocationRoot / assignableLocationsForSession / renderAssignmentLocationOptions؛ tests/e2e/smoke.spec.ts: G16A4 HOTFIX Team selectors |
| M-02 | إضافة عدّاد من واجهة Team تنشئ/تعيد تفعيل عضوية العداد وتربطه بالعملية. | 2026-12-30 | e059fbd037e2b48fca603d243fe3026e13db05be | count_mission_team_add؛ tests/e2e/smoke.spec.ts: G16A4 HOTFIX Team tab |
| M-03 | إزالة عدّاد تحفظ سجل الإزالة «مزال من العملية» وتزيله من الروستر النشط دون حذف تاريخ العد. | 2026-12-30 | fb09fbf583b25960218bd667fa0d39e88c17b09d | count_mission_team_remove؛ E2E #1747؛ tests/QA_G16A4H_team_hotfix_rollback.sql |
| M-04 | تدوير العدّاد يظهر العضو البديل في الروستر بعد تحديث قائمة الأعضاء قبل الإسنادات. | 2026-12-30 | fb09fbf583b25960218bd667fa0d39e88c17b09d | G16-A-FIX-4 E2E #1747؛ Countflow-supervisor.html: runRotation / loadMembers / loadAssignments |
| M-05 | لوحة الحضور تعرض أعضاء الفريق وحالة الاتصال وآخر ظهور فقط، دون أجهزة أو كتلة مزامنة. | 2026-12-30 | 153236f410e08a0126547d1514b0423deb475c76 | Countflow-supervisor.html: loadPresence؛ tests/unit/countflow-quality.test.mjs: Supervisor Team presence |
| M-06 | لا توجد بوابة اعتماد جهاز تمنع العداد النشط المعيّن من بدء العد. | 2026-12-30 | 2b51de0b4235bd7110e286772f3841b0488116b9 | Migration 20261229011807_countflow_g16a_fix4_remove_device_approval_gate_v1؛ Counter E2E #1827 |
| M-07 | لا يوجد قسم «صور الأرفف» في Supervisor ولا التقاط صور رفوف في مسار Counter؛ منع الرفع الخادمي مع الاحتفاظ التاريخي قائم. | 2026-12-30 | 8411b2786c9b65bb0dca167f2cd4393c3b1503f8 | Countflow-supervisor.html / countflow.html؛ Migration 20261229033408؛ G16-A-FIX-4 report §5 |
| M-08 | Waiver لأجهزة/طابور المزامنة مقصور على Owner أو Admin المخوّل عبر can_manage_session_device. | 2026-12-30 | a541951d8ae0aad34a861f811173e278f51f0c81 | Migration 20261229033453؛ tests/QA_G16A4_device_removal_rollback.sql؛ G16-A-FIX-4 report §6 |
| M-09 | Counter source يطلب navigator.storage.persist ويستخدم Wake Lock أثناء العد فقط، مع تحريره عند الإيقاف. | 2026-12-30 | e059fbd037e2b48fca603d243fe3026e13db05be | countflow.html: requestCounterStoragePersistence / syncCounterWakeLock؛ tests/unit/countflow-quality.test.mjs |
| M-10 | قائمة موقع الإسناد تعرض المواقع الداخلية التابعة للعملية فقط، ولا تستخدم الفرع الجغرافي كخيار داخلي أو fallback عام. | 2026-12-30 | ac914b0b39b3266a029df9361c2c717e9ed6b0bf | Countflow-supervisor.html: assignableLocationsForSession؛ tests/e2e/smoke.spec.ts: branch-root scoped location assertions |
| M-11 | Operations → Today → Team modal: بحث المنصة بالاسم/اسم المستخدم/البريد مع debounce ≤250ms، حالات فراغ دقيقة، ونتائج لا تكشف إلا user_id/display_name؛ الإضافة تبقى عبر C2 RPC. | 2026-12-30 | e8a92eeb2c05f00ca9b1b8ff934d47f9479c0705 | Countflow-supervisor.html:731,871–894؛ tests/e2e/smoke.spec.ts:2084,2110؛ tests/unit/countflow-quality.test.mjs:6884؛ QA_G16A4H2 |

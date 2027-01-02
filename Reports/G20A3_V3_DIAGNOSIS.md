# G20-A3-v3 — Phase 0B: إعادة تشخيص البيانات الحقيقية بعد إضافات المالك

**التاريخ:** 2027-01-02 · **المستودع:** papamohammed77-glitch/rawaea-app-countflow · **main فقط**
**Staging:** rawaea-staging / hfzznsiprnwkpayskzhu
**Card v5.0:** Phase 0A commits cb7b4816c3b43e4ea600eae7be01b6226fadd336 وeeb16b32a0093b26c41dfece261e0eb8f1729538
**Code baseline:** ed7240303e2700b984441bc360443ba022f0a7aa — لا تعديل كود في Phase 0.

## 0. التقييم الذاتي — قبل الرد

[تقييم ذاتي — قبل الرد]
1. ما قرأته فعلاً هذا الدور: Card v4.9 ثم v5.0 بعد تحديث Principle 13؛ CURRENT_STATE أول 200 سطر؛ DEFERRED_ITEMS؛ ACCEPTED_MILESTONES؛ CountFlow Counter source ومقاطع المسح والحفظ واستعادة المسودة؛ SQL مباشر من Staging؛ وملف Takeover v3.4 من مكتبة الملفات لاستخراج قالب التقييم الذاتي الحرفي.
2. ما لم أقرأه: بقية التاريخ والتقارير غير المرتبطة بـG20-A3؛ لم أفتح جلسة المتصفح الحية ولم أتحقق من DOM الفعلي على جهاز العداد.
3. آخر اتفاق/خطة: Card §0 + CURRENT_STATE top + DEFERRED_ITEMS + ACCEPTED_MILESTONES؛ G20-A/M-29 محفوظان؛ Phase 0A يسبق أي تعديل كود.
4. المرحلة التنفيذية: G20-A3-v3 Phase 0B · main HEAD بعد Phase 0A: eeb16b32a0093b26c41dfece261e0eb8f1729538.
5. ما بنيتُ عليه ردّي: مخرجات SQL أدناه، كود countflow.html بالأرقام المذكورة، وملف Takeover v3.4 المسترجع.
6. افتراض/تخمين؟ لا. احتمال أن «خانة» نص مسودة محلية قديمة مُعلّم كاحتمال مصدره الكود، وليس حقيقة UI مثبتة.
7. الجودة الوظيفية: 1/5 — لا توجد شجرة رفوف ولا أصناف نشطة ولا إسناد لمتجر/مخزن؛ لا يمكن حفظ Count مرتبط برف حقيقي.
8. الجودة الشكلية: 2/5 — الحقول الحالية تسمح باستعادة نص قديم ولا تفرض اختيار الجذر الداخلي من قائمة صالحة؛ لم يتم قبول بصري حي.
9. الترتيب التنافسي: 2/5 — غياب ربط الجذر الداخلي والرفوف يمنع إكمال المسح المتتابع؛ المطلوب قبل المنافسة هو بيانات منظمة وحقل اختيار موثوق.
10. الإبهار (Delight): 1/5 — العداد لا يستطيع إتمام «رف → صنف → كمية» في الحالة الحقيقية الحالية.
[نهاية التقييم الذاتي]

## DEFERRED_ITEMS — أعلى 3 بنود 🔴 كما في السجل

| P1-IDENTITY | Duplicate barcode identity contract | Barcode identity/alias collision behavior remains an explicitly open integrity decision; do not change matching or auto-link policy without an approved contract. | 🔴 | OPEN — owner-approved plan required |
| SEC-65-RLS | 65 public-schema tables without RLS | Security debt inherited from takeover; table ownership, exposure and least-privilege policy model require a complete inventory before remediation. | 🔴 | OPEN — verify live count before remediation |
| COUNTER-ASSIGNED-OP | Assigned operation not shown in Counter | G19B keeps planned assignments visible across schedule dates; code/SQL QA closed. | 🔴 | CLOSED — G19B; live Owner CLICK_OK pending |

لن ألمس أي بند مؤجل بدون قرار مالك صريح. سأعيد تقييم كل بند قبل تنفيذه، فقد يكون قديماً ولم تعد له حاجة. البنود الثلاثة لم تُمس في G20-A3-v3.

## REAL-DATA VERIFICATION — الحساب الحقيقي قبل أي تغيير

**Counter account:** countflow1@rawaea.com
**user_id:** d85a1474-888d-4e4e-883b-abe245ba7d7a
**member_id:** 4b13d8a1-2f12-4d62-ac8a-d94ff524561a
**project_id:** 5086b36c-ee5d-44ae-83e0-50b76c26029a
**session_id:** 53f08400-4f28-4b46-b767-ebf04eeeb58d

### SQL 1 — الجلسة

~~~json
[{"id":"53f08400-4f28-4b46-b767-ebf04eeeb58d","name":"جرد يناير 2027 فرع السيوف شماعة","status":"active","branch_location_id":"65457b2a-a5d5-4c41-90fa-358c21aaf2c1","site_location_id":null,"supervisor_member_id":"57168ee9-2af8-4e93-9862-be71aff5923c","project_id":"5086b36c-ee5d-44ae-83e0-50b76c26029a"}]
~~~

### SQL 2 — Schema ثم الشجرة الحالية

فُحص information_schema.columns أولاً. جدول count_locations لا يحتوي branch_location_id؛ الأعمدة الثمانية هي:
~~~json
[
 {"column_name":"id","data_type":"uuid"},
 {"column_name":"project_id","data_type":"uuid"},
 {"column_name":"parent_id","data_type":"uuid"},
 {"column_name":"location_type","data_type":"text"},
 {"column_name":"code","data_type":"text"},
 {"column_name":"name","data_type":"text"},
 {"column_name":"sort_order","data_type":"integer"},
 {"column_name":"created_at","data_type":"timestamp with time zone"}
]
~~~
لذلك استُخرجت الشجرة الصحيحة عبر project_id + parent_id، لا عبر عمود غير موجود.

**كل مواقع المشروع الحالية:**
~~~json
[
 {"id":"e08cf309-1f19-4145-a0e2-b7fc386c7472","name":"السيوف شماعة - الاسكندرية","location_type":"branch","parent_id":null,"code":"CF-BRANCH-2BC34189023F4D00"},
 {"id":"65457b2a-a5d5-4c41-90fa-358c21aaf2c1","name":"فرع السيوف شماعة","location_type":"branch","parent_id":null,"code":"CF-BRANCH-059F187B737442D4"},
 {"id":"f48e83e1-27ff-485b-a903-16a7529c4e60","name":"المتجر","location_type":"store","parent_id":"65457b2a-a5d5-4c41-90fa-358c21aaf2c1","code":"CF-STORE-4703B5527303490F"},
 {"id":"07855f8b-2307-4a37-9375-616282585ad9","name":"المخزن","location_type":"warehouse","parent_id":"65457b2a-a5d5-4c41-90fa-358c21aaf2c1","code":"CF-WAREHOUSE-1DA96A61979547FF"}
]
~~~

**الشجرة التابعة لجذر الجلسة مباشرةً (Recursive CTE):**
~~~json
[
 {"id":"65457b2a-a5d5-4c41-90fa-358c21aaf2c1","name":"فرع السيوف شماعة","location_type":"branch","parent_id":null,"code":"CF-BRANCH-059F187B737442D4","depth":0},
 {"id":"f48e83e1-27ff-485b-a903-16a7529c4e60","name":"المتجر","location_type":"store","parent_id":"65457b2a-a5d5-4c41-90fa-358c21aaf2c1","code":"CF-STORE-4703B5527303490F","depth":1},
 {"id":"07855f8b-2307-4a37-9375-616282585ad9","name":"المخزن","location_type":"warehouse","parent_id":"65457b2a-a5d5-4c41-90fa-358c21aaf2c1","code":"CF-WAREHOUSE-1DA96A61979547FF","depth":1}
]
~~~

**العد حسب النوع:**
~~~json
{"project_location_count":4,"stores":1,"warehouses":1,"racks":0,"shelves":0,"zones":0,"floors":0,"bins":0,"branches":2}
~~~
المتجر والمخزن ابنان مباشران للفرع الجغرافي، ولا يوجد لأي منهما أبناء حالياً.

### SQL 3 — إسناد العداد للموقع

~~~json
[{"member_id":"4b13d8a1-2f12-4d62-ac8a-d94ff524561a","location_id":null,"status":"assigned","location_name":null,"location_type":null,"location_parent_id":null}]
~~~

### SQL 4 — عضوية الحساب والدور

~~~json
[{"member_id":"4b13d8a1-2f12-4d62-ac8a-d94ff524561a","user_id":"d85a1474-888d-4e4e-883b-abe245ba7d7a","role":"counter","status":"active","project_id":"5086b36c-ee5d-44ae-83e0-50b76c26029a","display_name":"مندوب جرد1 - حساب تجريبي","email":"countflow1@rawaea.com"}]
~~~

### SQL 5 — الأصناف النشطة

~~~json
[{"active_products":0}]
~~~

### SQL 6 — نطاق الإسناد تحت JWT الحقيقي للعداد

داخل BEGIN/ROLLBACK مع SET LOCAL ROLE authenticated وJWT للحساب نفسه:
~~~json
[{"scope_as_real_counter":{"auth_uid":"d85a1474-888d-4e4e-883b-abe245ba7d7a","assignment_scope":{"location_ids":[],"all_locations":true,"has_assignments":true}}]
~~~

### SQL 7 — آخر إدخال حي لهذا الحساب/الجلسة

~~~json
[{"id":"d6a8505e-e380-4d8f-a995-b6b1b60a6171","product_id":null,"location_id":null,"quantity":"0.0000","unit":"وحدة","scan_code":"مننن","note":"UNKNOWN_BRANCH_CONTEXT","raw_barcode":null,"raw_shelf_barcode":null,"raw_branch_barcode":"مننن","branch_location_id":null,"entry_kind":"count","counted_at":"2027-01-01 23:46:51.703+00"}]
~~~
هذا ليس عدّاً لصنف داخل رف: product_id=NULL وlocation_id=NULL وكمية صفر.

### SQL 8 — مصدر الوحدات

~~~json
[{"count_product_units_table":null,"count_products_table":"count_products","count_products_units_type":"jsonb","active_products":0}]
~~~
لا يوجد جدول public.count_product_units في Staging. بيانات الوحدات الحالية في count_products.units من نوع JSONB؛ لم يُنشأ جدول ولم يُغيّر المخطط.

### BEFORE / AFTER
- **BEFORE:** النتائج أعلاه هي الحالة الفعلية بعد إضافة المالك للمتجر والمخزن، وقبل أي تعديل Counter.
- **AFTER:** NOT RUN — لم أغيّر إسناداً أو موقعاً أو منتجاً، ولم أنشئ إدخالاً تجريبياً أو حقيقياً. لا توجد كتابة بيانات تشغيلية في G20-A3-v3.

## Phase 0 — Code evidence

**1. Branch source — countflow.html:1383–1398**
~~~js
function renderCounterSites(preferredSiteId=null,preferredShelfId=null){
 const explicit=[session?.site_location_id,session?.branch_location_id].filter(Boolean);
 let candidates=explicit.map(id=>allLocations.find(row=>row.id===id)).filter(Boolean);
 if(!candidates.length){
  candidates=(allLocations||[]).filter(row=>counterIsSiteLocation(row)&&(locations||[]).some(assigned=>counterIsDescendantOf(assigned.id,row.id)));
  const outer=candidates.filter(row=>!candidates.some(other=>other.id!==row.id&&counterIsDescendantOf(row.id,other.id)));
  if(outer.length)candidates=outer;
 }
 ...
 if(preferred){const row=counterSites.find(item=>item.id===preferred);$('branchBarcodeInput').value=row.code||row.name||''}
}
~~~
- الترتيب الحالي: session.site_location_id ثم session.branch_location_id.
- لا يقرأ count_assignments.location_id داخل renderCounterSites().
- لا يوجد فلتر location_type IN ('store','warehouse') في اختيار explicit؛ لذلك يمكن أن يُعرض الجذر الجغرافي branch.
- counterIsSiteLocation() في countflow.html:1308–1310 تعتبر branch/store/warehouse ضمن مواقع المستوى الأعلى، ولا تجعل الفرع الجغرافي متجراً.

**2. Scope load — countflow.html:1457–1477**
G20-A يفتح fallback عندما has_assignments=true, all_locations=true, location_ids=[]، وsite_location_id فارغ مع وجود branch_location_id؛ ثم يتحقق أن الجذر هو branch الجلسة. مع الحالة الحية الحالية، هذا يجعل counterAssignedLocation جذر الفرع الجغرافي، لا المتجر أو المخزن.

**3. Rack list — countflow.html:1366–1381**
renderCounterShelves() يأخذ أحفاد الموقع المختار، يستبعد counterIsSiteLocation، ثم يعرض أوراق الشجرة فقط. لا يفلتر بقائمة أنواع ثابتة؛ يمكنه عرض leaf من الأنواع الداخلية. لكن تحت الفرع الحالي لا يوجد أي Rack/Shelf/Bin/Zone/Floor، كما أن Store/Warehouse مستبعدان من خيارات الرف لأنهما مواقع مستوى أعلى.

**4. «خانة» في الصورة — countflow.html:1169, 650–664**
activateAssignedSession() ينفذ loadLocations() ثم restoreCounterDraft(). والأخيرة تعيد saved.branch_barcode_value مباشرةً إلى branchBarcodeInput. لذلك يمكن أن يعرض الحقل قيمة قديمة محفوظة محلياً حتى لو لم تعد موقعاً في الشجرة الحالية. SQL الحالي لا يحتوي أي bin؛ لا أستطيع إثبات النص المرئي الفعلي دون فحص المتصفح/IndexedDB على الجهاز. **النتيجة:** «خانة» ليست Location مسجلة في بيانات المشروع الحالية؛ احتمال أنها قيمة draft قديمة مدعوم بالكود لكنه غير مثبت على الجهاز.

**5. Smart fields current gap**
- Branch: text input مع typeahead/مسح، لكن النص غير المطابق يُحوّل حالياً إلى UNKNOWN_BRANCH_CONTEXT ويُحفظ كسياق خام.
- Shelf: text input + select؛ الباركود غير المعروف يُحفظ كسياق UNKNOWN_SHELF_CONTEXT.
- Item: بحث/مسح، مع مسار مستقل «إضافة صنف مجهول» — يجب الحفاظ عليه.
- Unit: قائمة مبنية من count_products.units JSONB؛ لا يوجد count_product_units table.
- لا يوجد حقل Classification مستقل في markup الحالي؛ حقل الموقع الداخلي هو Shelf/Rack/Bin picker.
- لذلك Principle 13 لم يكتمل في التطبيق بعد؛ لم أغيّر هذه الحقول في Phase 0.

## Root-cause decision (A/B/C/D/E)

- **A — branch_location_id = bin:** NO. الجذر الحالي branch، وليس bin.
- **B — branch root type filter missing:** SOURCE BUG CONFIRMED. الاختيار الصريح في renderCounterSites() لا يقيد الجذر إلى store/warehouse. لكن لا يوجد Bin في الشجرة الحية لتفسير الصورة.
- **C — rack filter wrong:** NOT CONFIRMED. Query يعرض الأوراق الداخلية؛ لا يوجد أي رف أو ورقة حالياً لتمريرها عبر الفلتر.
- **D — assignment location ignored:** SOURCE BUG CONFIRMED — renderCounterSites() يتجاهل الإسناد ويقرأ session roots أولاً. لكن الإسناد الحي location_id=NULL; لذلك ليس لدينا Store معين يمكن إثبات أن الكود تجاهله.
- **E — live data prerequisite missing:** CONFIRMED. site_location_id=NULL؛ assignment location NULL؛ session root = geographic branch؛ يوجد Store واحد وWarehouse واحد تحت branch، ولا يوجد Rack/Shelf/Bin/Zone/Floor، وعدد الأصناف النشطة صفر. الـRPC تحت JWT يعلن operation-wide scope فقط.

## Current-state answer

- Internal locations now present? YES: Store=1 وWarehouse=1 (أُضيفا تحت branch).
- Assignment location set? NO: NULL.
- Products? NO: active_products=0.
- Is the flow possible now? NO: لا يوجد جذر داخلي مسند للعداد، ولا أبناء رفوف، ولا أصناف يمكن اختيارها؛ لا يمكن إثبات count يحفظ location_id لرف.
- Is «خانة» a real registered location or placeholder? NOT A CURRENT DB LOCATION — لا Bin موجود. قد تكون قيمة draft قديمة restored من IndexedDB؛ لا يمكن تأكيد محتوى المتصفح دون فحص الجهاز.

## Quality & Delight — Phase 0B diagnosis only

| dimension | before → after | evidence |
|---|---|---|
| Functional | 1/5 → 1/5 | Root assignment NULL; no rack/shelf; active products 0; no real count can be stored at a rack. |
| Visual / UX | 2/5 → 2/5 | Inputs exist; root type not filtered and stale draft text may reappear; no live visual acceptance. |
| Delight | 1/5 → 1/5 | Counter cannot complete the first real rack count. |
| Competitive | 2/5 → 2/5 | Assignment-first / smart-selection flow is incomplete; hierarchy and data must be grounded. |

**THE LEAP:** لم يحدث leap وظيفي بعد. Phase 0 أثبت أن سبب التعذر مركب من أولوية/فلترة الجذر في الكود، إضافةً إلى نقص بيانات التشغيل (إسناد Store/Warehouse، child rack، products). لا يجوز الادعاء أن قائمة الرفوف أصبحت تعمل أو أن إدخالاً حُفظ.

## STOP — OWNER DECISION REQUIRED BEFORE PHASE 1

الفرع الحالي يحتوي خيارين داخليين صالحين من حيث النوع: المتجر والمخزن، بينما count_assignments.location_id=NULL وsession.site_location_id=NULL. لن أختار أحدهما تلقائياً أو أغيّر الإسناد بالنيابة عن Owner.

**BLOCKED — tried (1) SQL session/schema/tree, (2) assignment/membership/role/products/entries + JWT scope, (3) current Counter code + draft restore + units schema. The cause is known; the assigned internal root and real rack/product data are absent.**

**Need Owner decision (one clear question):** هل الموقع الذي تريد إسناده إلى العداد لهذه العملية هو **«المتجر»** أم **«المخزن»**؟

بعد تثبيت اختيار الموقع وإضافة رف داخلي وصنف حقيقي تحته من Admin، يمكن إكمال Phase 1–2 والتحقق النهائي على نفس الحساب دون إنشاء QA data أو تعديل بيانات تشغيلية بالتخمين.

## Scope protection
- Phase 0A Card commits completed; Phase 0B diagnosis is read-only.
- No Counter code, SQL write, assignment change, location/product creation, schema, RLS, function, policy or GRANT change.
- No Admin, Supervisor, Items, Clients, Control, P1 or G17 work.
- M-01 → M-29 preserved; M-30 NOT ADDED because rack→item→count is not proven.
- No QA rows created; no existing bad/historical entry deleted or edited.
- Phase 1, Phase 2 and Owner 5-step CLICK_OK remain pending the Owner decision and the required real hierarchy/product rows.

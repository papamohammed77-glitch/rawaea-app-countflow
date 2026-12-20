# تدقيق D-PRE — «العمليات المرتبطة»
**التاريخ:** 2026-12-20 | **التصنيف:** READ-ONLY SQL AUDIT  
**DB:** rawaea-staging / `hfzznsiprnwkpayskzhu` / PostgreSQL 17.6  
**Repo:** `papamohammed77-glitch/rawaea-app-countflow` / `main`  
**Base HEAD:** `249e75a202813bf86e5ff5f13a9f7b82b16aa0f2`  
**Admin source blob:** `5d8a574127e323e63b8f761ab913a95459606563`

الحدود: SELECT وقراءة تعريفات الدوال فقط. لا DDL/DML/GRANT/RLS/RPC writes/QA ولا كود تطبيق.

## 1. المشاريع: العدد والأسماء والمعرفات
```sql
SELECT id, name, code, client_id FROM count_projects ORDER BY created_at DESC LIMIT 20;
SELECT count(*) AS projects_total FROM count_projects;
```
`projects_total=3`. ناتج الاستعلام (كل الصفوف):
- `5086b36c-ee5d-44ae-83e0-50b76c26029a` | سوبر ماركت الهدي والنور | `CF-CLIENT-CLIENT-000002` | client `3a00708e-5a0e-46e7-bd98-7b3d94f3bb5d`.
- `d3000003-0000-4000-8000-000000000002` | QA_P3 Owner Cockpit | `QAP3-OWNER-20261215` | client NULL.
- `46a64b12-a436-47da-bf8c-0a8de27fbd2b` | مؤسسة الشيخ للتجارة والتوزيع | `CF-CLIENT-CLIENT-000001` | client `7a323973-1951-4e52-bed9-b28a26bad9cf`.

## 2. العضويات: العدد والعينة والتوزيع
الاستعلام المطلوب:
```sql
SELECT project_id, member_id, user_id, role, status FROM count_members ORDER BY created_at DESC LIMIT 20;
```
فشل. خطأ PostgreSQL حرفيًا:
```
ERROR: 42703: column "member_id" does not exist
LINE 1: SELECT project_id, member_id, user_id, role, status FROM count_members ORDER BY created_at DESC LIMIT 20;
                           ^
```
فحص `information_schema.columns` أثبت أن مفتاح العضوية هو `id`؛ لا يوجد عمود `member_id` في `count_members`. الاستعلام البديل الناجح:
```sql
SELECT project_id, id AS membership_id, user_id, role, status FROM count_members ORDER BY created_at DESC LIMIT 20;
SELECT count(*) AS members_total FROM count_members;
SELECT project_id, count(*) AS members_count FROM count_members GROUP BY project_id ORDER BY members_count DESC;
```
`members_total=9`. عينة العضويات التسع (project / membership id / user / role / status):
- `5086b36c-ee5d-44ae-83e0-50b76c26029a` / `273db87b-25b6-4389-82ae-81f9bc0bd8ca` / `19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c` / supervisor / active.
- `d3000003-0000-4000-8000-000000000002` / `efe06001-79f3-4285-ac59-17c8bc79849e` / `19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c` / supervisor / active.
- `46a64b12-a436-47da-bf8c-0a8de27fbd2b` / `1123124d-6231-4c77-8478-6203ebd4a8ee` / `a720bfc2-b3de-4aa6-8020-1b8ba48ed295` / auditor / active.
- `46a64b12-a436-47da-bf8c-0a8de27fbd2b` / `78a89fea-1ead-45cf-b40d-b1172533cab5` / `f99e12a4-c059-47d4-9174-f523042e3799` / supervisor / active.
- `46a64b12-a436-47da-bf8c-0a8de27fbd2b` / `286af61b-02fd-4a50-9ecf-2e651429dff3` / `bbbd49e7-d671-4dad-9d2e-19ddb5030f0e` / supervisor / active.
- `46a64b12-a436-47da-bf8c-0a8de27fbd2b` / `6ca8c814-a2d4-49d1-8ea5-ace38663e7f5` / `d85a1474-888d-4e4e-883b-abe245ba7d7a` / counter / active.
- `46a64b12-a436-47da-bf8c-0a8de27fbd2b` / `91a42ffe-e14d-49d7-9f50-4f41521028f8` / `4857b07c-4a54-4718-b8a2-daa5991a2acb` / counter / active.
- `46a64b12-a436-47da-bf8c-0a8de27fbd2b` / `3201fabc-dcf7-4b68-b20e-511e9c0c79ba` / `5aea70a2-810c-432f-bb78-7c04db5355a7` / auditor / active.
- `46a64b12-a436-47da-bf8c-0a8de27fbd2b` / `d65a3d81-52bc-4d1e-ba98-0d41f349cf62` / `19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c` / supervisor / active.

توزيع العدد: `46a64b12-a436-47da-bf8c-0a8de27fbd2b=7`؛ `5086b36c-ee5d-44ae-83e0-50b76c26029a=1`؛ `d3000003-0000-4000-8000-000000000002=1`.

## 3. عينة RPC
استدعيت RPC بالمعرفات الثلاثة الحقيقية:
```sql
SELECT * FROM count_project_member_directory_v2(ARRAY[
'5086b36c-ee5d-44ae-83e0-50b76c26029a',
'd3000003-0000-4000-8000-000000000002',
'46a64b12-a436-47da-bf8c-0a8de27fbd2b'
]::uuid[]);
```
الاستدعاء رُفض قبل إرجاع الصفوف بسبب غياب جلسة JWT في سياق SQL:
```
ERROR: P0001: AUTHENTICATION_REQUIRED
CONTEXT: PL/pgSQL function public.count_project_member_directory_v2(uuid[]) line 3 at RAISE
```
استدعاء `SELECT * FROM count_user_directory() LIMIT 3;` رُفض أيضًا:
```
ERROR: 42501: PLATFORM_OWNER_REQUIRED
CONTEXT: PL/pgSQL function public.count_user_directory() line 4 at RAISE
```
لذلك RPC output runtime = **UNVERIFIED** من جلسة SQL؛ الخطأ ليس «نتيجة صفرية». لم يتم تجاوز المصادقة أو انتحال Owner.

## 4. عدد المشاريع لكل مستخدم
```sql
SELECT user_id, count(DISTINCT project_id) AS projects_count FROM count_members
GROUP BY user_id ORDER BY projects_count DESC LIMIT 10;
```
الناتج: `19cfaec4-aa31-4ad0-93bd-1c2e11fe0f5c=3`؛ وكل مستخدم من الآتين = 1: `4857b07c-4a54-4718-b8a2-daa5991a2acb`, `5aea70a2-810c-432f-bb78-7c04db5355a7`, `a720bfc2-b3de-4aa6-8020-1b8ba48ed295`, `bbbd49e7-d671-4dad-9d2e-19ddb5030f0e`, `d85a1474-888d-4e4e-883b-abe245ba7d7a`, `f99e12a4-c059-47d4-9174-f523042e3799`.

استعلام الربط المباشر `count_user_accounts LEFT JOIN count_members ON m.user_id=ua.user_id` أعاد 6 حسابات؛ كل واحد له عضوية واحدة ومشروع واحد:
- مراقب جرد تجريبي 1 (`5aea70a2…5355a7`) ومراقب جرد تجريبي2 (`a720bfc2…8ed295`).
- مسئول جرد تجريبي 1 (`d85a1474…d7a7`) ومسئول جرد تجريبي 2 (`4857b07c…2acb`).
- مشرف جرد تجريبي 1 (`f99e12a4…d9174e`) ومشرف جرد تجريبي2 (`bbbd49e7…ddb5030f0e`).
الحسابات الستة كلها في `CF-CLIENT-CLIENT-000001`. المستخدم `19cfaec4…1fe0f5c` هو صاحب 3 عضويات، ولا يظهر في صفوف `count_user_accounts` الستة.

**فحص عدد العمليات لكل عضوية:** query مطابق لمنطق الدالة أعاد `operation_count=0` للتسع عضويات. مشروع `000001` لديه 0 جلسات. المشروعان الآخران لديهما جلسة واحدة لكل منهما، لكن لا سجلات `count_assignments` تربط تلك الجلسات بأعضاء؛ لذا العدد المسند لكل عضوية يظل صفرًا.

## 5. مصدر التبويب والاستعلام

مصدر `countflow-admin.html` على HEAD أعلاه، blob `5d8a574127e323e63b8f761ab913a95459606563`.

**حسابات المالك — الأسطر 2561–2566 (نص المصدر):**
```js
const accountRequest=platformOwner
 ?db.rpc('count_user_directory').then(result=>{
   if(result.error)return {rows:state.allAccounts||[],ready:false,error:result.error};
   return {rows:result.data||[],ready:true,error:null};
  }).catch(error=>({rows:state.allAccounts||[],ready:false,error}))
 :Promise.resolve({rows:[],ready:false,error:null});
```

**RPC العضويات المستقل — أسطر 2588–2591:**
```js
const [memberRows,sessions,accountResult,teams,teamMembers]=await Promise.all([
 (async()=>{if(!memberProjectIds.length)return [];const result=await db.rpc('count_project_member_directory_v2',{p_project_ids:memberProjectIds});if(result.error)throw result.error;return result.data||[];})(),
 loadGlobalRows('count_sessions','id,project_id,name,status,supervisor_member_id,operation_type,operation_code,branch_location_id,site_location_id,planned_start_at,planned_end_at,schedule_timezone,priority,counting_mode,created_at,started_at,closed_at',ids,'created_at'),
 accountRequest,
```
إذن `count_project_member_directory_v2` يغذي `memberRows`؛ بينما دليل حسابات المالك يستقبل `accountRequest` من `count_user_directory()`.

**عرض `project_assignments` — أسطر 1434 و1442–1444:**
```js
const assignments=Array.isArray(account.project_assignments)?account.project_assignments:[];
const assignments=Array.isArray(account.project_assignments)?account.project_assignments:[];
const activeMemberships=assignments.filter(p=>p.membership_status==='active');
const associations=assignments.length?assignments.map(p=>'<div><b>'+esc(p.project_name||'تكليف')+'</b><span class="sub">'+esc(p.project_code||'')+' · '+esc(p.membership_status==='active'?'عضوية نشطة':p.membership_status==='paused'?'عضوية متوقفة':'عضوية')+' · '+Number(p.operation_count||0)+' عملية</span></div>').join(''):'...';
```

**مقتطف `public.count_user_directory()` الحي من قاعدة البيانات:**
```sql
'operation_count', (
  SELECT count(DISTINCT a.session_id)
  FROM public.count_assignments a
  JOIN public.count_sessions s ON s.id = a.session_id
  WHERE a.member_id = m.id
    AND s.project_id = m.project_id
)
...
FROM public.count_members m
JOIN public.count_projects p ON p.id = m.project_id
...
WHERE m.user_id = ua.user_id
  AND m.status <> 'removed'
```
هذا ربط مقيّد بالمستخدم `ua.user_id` وبمعرف المشروع والعضوية؛ لا يوجد في المصدر join ثابت يفرض المشروع نفسه على كل الحسابات.

## 6. الحكم النهائي: DATA أم BUG

**VERDICT: DATA — لا يوجد دليل على join/query bug.**

الأدلة: (1) الحسابات الستة الظاهرة لها فعلًا عضوية واحدة نشطة في المشروع `CF-CLIENT-CLIENT-000001`. (2) هذا المشروع بلا جلسات، ولا توجد إسنادات جلسات في `count_assignments`؛ لذا `0 عمليات` صحيح. (3) SQL الدالة يطابق `ua.user_id → m.user_id → m.id → a.member_id` ويطابق `m.project_id → p.id / s.project_id`. (4) RPC runtime وحده لم يمكن إثباته من SQL لقيود المصادقة؛ لا أستنتج منه نتيجة فارغة.

### توصيات المرحلة التالية وتسليم الاستمرارية
- لا تغيّر في الكود أو DB لمعالجة العرض الحالي؛ البيانات تفسره.
- أي إعادة توزيع للعضويات تحتاج مهمة مستقلة تحدد المستخدمين والمشاريع وموافقة كتابة صريحة.
- إثبات RPC runtime لاحقًا يكون بجلسة Owner حقيقية في Admin دون تجاوز الحماية.
- قرار D1 (Option 1/2) يظل مستقلًا ومعلّقًا.

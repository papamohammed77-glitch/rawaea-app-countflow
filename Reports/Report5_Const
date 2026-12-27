# تقرير تنفيذ المرحلتين الأولى والثانية في CountFlow Counter

**التاريخ:** 5 ديسمبر 2026  
**النطاق:** أمثلة تنفيذية للواجهة فقط، مع تحليل متطلبات Supabase/PostgreSQL.  
**الحالة:** لم يتم تعديل المستودع أو قاعدة البيانات. الأمثلة أدناه تحتاج إدماجاً واختبارات قبل اعتمادها.

## 1. الهدف

المرحلة الأولى تثبت نسخة Counter الحالية وتضيف شريط حالة موحداً دون تغيير مسار الحفظ. المرحلة الثانية تخفي Gamification من الواجهة الأساسية وتوقف تحميل بياناتها غير الضرورية، مع إبقاء الكود القديم مؤقتاً لتقليل مخاطر الانحدار.

الهدف النهائي هو أن يرى العداد: الجلسة، الموقع، الباركود، المنتج، الكمية، الوحدة، الحفظ، وحالة المزامنة. لا تظهر له لوحة الصدارة أو الشارات أو بيانات العدادات الآخرين. هذا متوافق مع بنية Counter الحالية التي تحتوي على `gamification-summary`, `tab-achievements`, وRPC `count_get_gamification_snapshot` [1].

## 2. قبل كتابة الكود

نفذ هذه الفحوص read-only أولاً:

1. تحقق من أن النسخة الحية هي `main` وأن مصدر `countflow.html` يطابق الـSHA الذي تم اعتماده.
2. انسخ الملف إلى `_scratch/` أو مجلد عمل محلي، ولا تستبدل المصدر مباشرة.
3. استخرج JavaScript من HTML وشغّل `node --check` عليه.
4. افحص تكرار IDs، خصوصاً `counterStatusBar` إذا كان قد أضيف في محاولة سابقة.
5. سجل عدد استدعاءات `refreshGamification` و`count_get_gamification_snapshot` قبل التغيير.
6. لا تنفذ `ALTER TABLE`, `CREATE INDEX`, أو تعديل RPC أثناء مرحلتي الواجهة.

### فحص بسيط للنسخة

```bash
set -e
mkdir -p _scratch/countflow-phase-1
curl -L --fail \
  'https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/refs/heads/main/countflow.html' \
  -o _scratch/countflow-phase-1/countflow.html

sha256sum _scratch/countflow-phase-1/countflow.html
wc -l -c _scratch/countflow-phase-1/countflow.html
```

إذا كان العمل داخل مستودع محلي:

```bash
git status --short
git branch --show-current
git rev-parse HEAD
git diff -- countflow.html
```

لا تعتبر هذه الأوامر بديلاً عن فحص `HEAD` الفعلي على `main` قبل الكتابة.

## 3. المرحلة الأولى — تثبيت النسخة وإضافة الحالة الموحدة

### 3.1 إضافة HTML لشريط الحالة

أضف الشريط داخل `#workspace` مباشرة بعد بطاقة الجلسة، وقبل لوحة الجرد. لا تحذف `syncState` في البداية؛ سيبقى كـfallback إلى أن تنقل كل المسارات إلى الشريط الجديد.

```html
<div
  id="counterStatusBar"
  class="counter-status-bar"
  data-state="ready"
  role="status"
  aria-live="polite"
  aria-atomic="true">
  <span id="counterStatusIcon" aria-hidden="true">●</span>
  <span id="counterStatusText">جاهز للحفظ</span>
  <span id="counterStatusDetail" class="counter-status-detail"></span>
</div>
```

### 3.2 CSS المقترح

```css
.counter-status-bar {
  display: flex;
  align-items: center;
  gap: 8px;
  min-height: 42px;
  margin: 10px 0;
  padding: 10px 12px;
  border: 1px solid #bfdbfe;
  border-radius: 12px;
  background: #eff6ff;
  color: #1e3a8a;
  font-size: 12px;
  font-weight: 800;
}

.counter-status-detail {
  margin-inline-start: auto;
  color: #475569;
  font-size: 11px;
  font-weight: 600;
}

.counter-status-bar[data-state="offline"],
.counter-status-bar[data-state="pending"] {
  border-color: #fcd34d;
  background: #fffbeb;
  color: #92400e;
}

.counter-status-bar[data-state="syncing"] {
  border-color: #c4b5fd;
  background: #f5f3ff;
  color: #5b21b6;
}

.counter-status-bar[data-state="synced"] {
  border-color: #86efac;
  background: #f0fdf4;
  color: #166534;
}

.counter-status-bar[data-state="paused"],
.counter-status-bar[data-state="blocked"],
.counter-status-bar[data-state="error"] {
  border-color: #fecaca;
  background: #fef2f2;
  color: #991b1b;
}
```

### 3.3 تعريف الحالات في JavaScript

ضع هذا الجزء بالقرب من `toast` أو بعد تعريف `$`، ولا تضع فيه أي استدعاء Supabase:

```javascript
const COUNTER_STATUS = Object.freeze({
  READY: 'ready',
  OFFLINE: 'offline',
  PENDING: 'pending',
  SYNCING: 'syncing',
  SYNCED: 'synced',
  PAUSED: 'paused',
  BLOCKED: 'blocked',
  ERROR: 'error'
});

const COUNTER_STATUS_COPY = Object.freeze({
  ready:   { text: 'جاهز للحفظ', detail: '' },
  offline: { text: 'لا يوجد اتصال', detail: 'يمكن حفظ العد محلياً' },
  pending: { text: 'محفوظ على الجهاز', detail: 'بانتظار المزامنة' },
  syncing: { text: 'جارٍ إرسال العمليات', detail: '' },
  synced:  { text: 'تمت المزامنة', detail: '' },
  paused:  { text: 'الإدخال متوقف', detail: 'هذا الجهاز فقط' },
  blocked: { text: 'الحفظ غير متاح', detail: 'راجع الجلسة أو اعتماد الجهاز' },
  error:   { text: 'توجد عملية تحتاج إلى مراجعة', detail: '' }
});

function setCounterStatus(state, detailOverride) {
  const bar = document.getElementById('counterStatusBar');
  const text = document.getElementById('counterStatusText');
  const detail = document.getElementById('counterStatusDetail');
  const icon = document.getElementById('counterStatusIcon');
  if (!bar || !text || !detail) return;

  const safeState = COUNTER_STATUS_COPY[state]
    ? state
    : COUNTER_STATUS.ERROR;
  const copy = COUNTER_STATUS_COPY[safeState];

  bar.dataset.state = safeState;
  text.textContent = copy.text;
  detail.textContent = detailOverride == null
    ? copy.detail
    : String(detailOverride);

  if (icon) {
    icon.textContent = safeState === COUNTER_STATUS.SYNCED
      ? '✓'
      : safeState === COUNTER_STATUS.ERROR
        ? '!'
        : '●';
  }
}
```

استخدام `textContent` هنا مقصود؛ لا تمرر رسائل Supabase الخام عبر `innerHTML`.

### 3.4 ربط شريط الحالة بالمسارات الحالية

#### عند بداية التطبيق

في `activateMembership` بعد التأكد من حالة الجلسة:

```javascript
if (!session) {
  setCounterStatus(COUNTER_STATUS.BLOCKED, 'لا توجد جلسة جرد متاحة');
} else if (session.status !== 'active') {
  setCounterStatus(COUNTER_STATUS.BLOCKED, 'الجلسة ليست نشطة');
} else if (member?.status !== 'active' || !deviceReady) {
  setCounterStatus(COUNTER_STATUS.BLOCKED, 'العضوية أو الجهاز غير معتمد');
} else if (!navigator.onLine) {
  setCounterStatus(COUNTER_STATUS.OFFLINE);
} else {
  setCounterStatus(COUNTER_STATUS.READY);
}
```

ملاحظة: إذا استُخدم `deviceReady` قبل تحديثه من `touchPresence`, استدعِ `setCounterStatus` مرة أخرى بعد نتيجة `touchPresence`.

#### عند الإيقاف والاستئناف

```javascript
async function pauseCounter() {
  // اترك التحقق والحفظ الحاليين كما هما
  await persistCounterDraft(true);
  localPaused = true;
  updateCounterSaveState();
  setCounterStatus(COUNTER_STATUS.PAUSED);
  toast('تم حفظ المسودة وإيقاف الإدخال على هذا الجهاز.');
}

async function resumeCounter() {
  await restoreCounterDraft();
  localPaused = false;
  await persistCounterDraft(false);
  updateCounterSaveState();
  setCounterStatus(
    navigator.onLine ? COUNTER_STATUS.READY : COUNTER_STATUS.OFFLINE
  );
}
```

لا تستبدل جسم الدوال الحالية بالكامل بهذه العينة؛ ادمج استدعاء `setCounterStatus` بعد نجاح العمليات الموجودة، حتى لا تفقد حمايات الجلسة والجهاز.

#### عند انقطاع الاتصال وعودته

```javascript
window.addEventListener('offline', () => {
  setCounterStatus(COUNTER_STATUS.OFFLINE);
  $('syncState').textContent = '● وضع دون اتصال';
  $('syncState').classList.add('off');
});

window.addEventListener('online', async () => {
  setCounterStatus(COUNTER_STATUS.SYNCING, 'تمت استعادة الاتصال');
  $('syncState').textContent = '● اتصال مباشر';
  $('syncState').classList.remove('off');

  try {
    await queueCount();
    const synced = await syncQueue();
    setCounterStatus(
      synced ? COUNTER_STATUS.SYNCED : COUNTER_STATUS.PENDING
    );
  } catch (error) {
    console.warn('Counter online recovery failed', error);
    setCounterStatus(COUNTER_STATUS.ERROR, 'تعذر إكمال المزامنة');
  }
});
```

#### عند تعديل `syncQueue`

أضف الحالة حول منطق المزامنة الحالي:

```javascript
async function syncQueue() {
  if (!navigator.onLine || !session || !member || !project) {
    if (!navigator.onLine) setCounterStatus(COUNTER_STATUS.OFFLINE);
    return false;
  }

  setCounterStatus(COUNTER_STATUS.SYNCING);

  try {
    // ضع هنا منطق syncQueue الحالي دون تغييره
    const result = await syncQueueOriginalLogic();
    const remaining = await queueAll();

    if (remaining.length) {
      setCounterStatus(
        COUNTER_STATUS.PENDING,
        `${remaining.length} عملية بانتظار المزامنة`
      );
    } else {
      setCounterStatus(COUNTER_STATUS.SYNCED);
    }
    return result;
  } catch (error) {
    console.warn('Counter sync failed', error);
    setCounterStatus(COUNTER_STATUS.ERROR, 'احتُفظ بالعمليات ولم تُحذف');
    return false;
  }
}
```

في التطبيق الفعلي لا تنشئ دالة باسم `syncQueueOriginalLogic` إلا إذا أعدت تسمية الدالة الحالية بعناية. الأسلم هو إضافة أسطر الحالة داخل `syncQueue` الحالية بدلاً من إنشاء wrapper يسبب استدعاءً دائرياً.

### 3.5 اختبار المرحلة الأولى

اختبر الحالات الآتية دون كتابة بيانات حقيقية:

- جلسة نشطة وجهاز معتمد: `جاهز للحفظ`.
- إيقاف الشبكة: `لا يوجد اتصال`.
- حفظ دون اتصال: `محفوظ على الجهاز — بانتظار المزامنة`.
- عودة الشبكة مع نجاح المزامنة: `تمت المزامنة`.
- إيقاف محلي: `الإدخال متوقف — هذا الجهاز فقط`.
- جلسة paused أو جهاز pending: `الحفظ غير متاح`.
- RPC فاشل: `توجد عملية تحتاج إلى مراجعة`.

معيار الإغلاق: لا يغير شريط الحالة payloads أو RPCs، ولا يخفي رسالة خطأ ضرورية، ولا يعرض «تمت المزامنة» مع وجود صفوف pending.

## 4. المرحلة الثانية — إخفاء Gamification بأمان

### 4.1 إخفاء HTML مع إبقاء IDs

في البداية استخدم `hidden` بدلاً من حذف العناصر:

```html
<div
  class="panel gamification-summary hidden"
  id="gamificationSummary"
  aria-hidden="true">
  <!-- المحتوى الحالي يبقى مؤقتاً للرجوع الآمن -->
</div>
```

أضف `id="gamificationSummary"` إذا لم يكن موجوداً. أما قسم `tab-achievements` فاجعله:

```html
<div id="tab-achievements" class="hidden" aria-hidden="true">
  <!-- يبقى مؤقتاً، لكنه لا يدخل في التنقل -->
</div>
```

ثم احذف زر التنقل أو أخفه:

```html
<button
  data-tab="achievements"
  class="hidden"
  aria-hidden="true"
  tabindex="-1">
  إنجازاتي
</button>
```

الأفضل بعد نجاح الاختبارات حذف الزر نهائياً من markup، لكن إبقاء القسم في أول مرحلة يقلل خطر `getElementById` null إذا بقيت دوال قديمة.

### 4.2 إيقاف التحديثات الدورية

في `boot` يوجد مؤقت لتحديث gamification. غيّره من التنفيذ المباشر إلى flag مؤقت:

```javascript
const ENABLE_COUNTER_GAMIFICATION = false;
```

ثم:

```javascript
if (ENABLE_COUNTER_GAMIFICATION && !appTimersStarted) {
  setInterval(() => {
    if (!document.hidden) refreshGamification({ quiet: true });
  }, 20000);
}
```

والأفضل إزالة إنشاء المؤقت بالكامل عندما تكون القيمة `false`:

```javascript
if (ENABLE_COUNTER_GAMIFICATION && !appTimersStarted) {
  appTimersStarted = true;
  setInterval(() => {
    if (!document.hidden) refreshGamification({ quiet: true });
  }, 20000);
}
```

لا تستخدم flag لإخفاء HTML فقط؛ يجب أن يمنع أيضاً RPC.

### 4.3 إيقاف استدعاءات snapshot

في `activateMembership` غيّر:

```javascript
await refreshGamification({ quiet: true });
```

إلى:

```javascript
if (ENABLE_COUNTER_GAMIFICATION) {
  await refreshGamification({ quiet: true });
}
```

وفي `saveCount` بعد نجاح الحفظ:

```javascript
if (ENABLE_COUNTER_GAMIFICATION) {
  await refreshGamification({ quiet: true });
}
```

وفي event فتح تبويب الإنجازات، إذا بقي الزر مؤقتاً:

```javascript
if (b.dataset.tab === 'achievements' && ENABLE_COUNTER_GAMIFICATION) {
  refreshGamification({ quiet: true });
}
```

بما أن الزر مخفي، لا ينبغي للمستخدم الوصول إليه عبر المسار الطبيعي. لكن لا تعتمد على الإخفاء الأمني؛ بيانات leaderboard يجب ألا تُعاد من RPC إن لم يعد هناك مستهلك لها.

### 4.4 منع leaderboard من كشف العدادات الآخرين

حتى قبل حذف RPC، أضف حماية عرضية:

```javascript
function renderGamification(snapshot) {
  if (!ENABLE_COUNTER_GAMIFICATION) return;

  // المحتوى الحالي بعد هذا الشرط
}
```

لكن هذه حماية UI فقط. إذا كانت خصوصية البيانات شرطاً أمنياً، يجب مراجعة تعريف RPC `count_get_gamification_snapshot` وRLS؛ لا يكفي ألا تعرض البيانات في DOM إذا أُرسلت إلى المتصفح.

### 4.5 تنظيف المرحلة الثانية بعد الاختبار

بعد نجاح اختبارات الدخول والحفظ والمزامنة:

1. احذف زر `achievements` من navigation.
2. احذف `gamification-summary` و`tab-achievements` من HTML.
3. احذف استدعاءات `refreshGamification` من Counter.
4. احذف مؤقت gamification.
5. لا تحذف الدوال فوراً إذا كانت مشتركة مع تطبيق آخر أو ملف آخر.
6. ابحث في المستودع عن:

```bash
grep -R "count_get_gamification_snapshot\|refreshGamification\|renderGamification" -n .
```

7. احذف RPC أو غيّرها فقط إذا أثبت البحث أنها خاصة بـCounter وغير مستخدمة في Supervisor/Admin/Reports.

## 5. متطلبات Supabase/PostgreSQL

### 5.1 ما لا يحتاج إلى تعديل قاعدة البيانات

الآتي لا يحتاج migration بحد ذاته:

- إضافة `counterStatusBar`.
- إخفاء gamification من HTML.
- نقل التبويبات بصرياً.
- ترتيب عرض السلة في JavaScript.
- تغيير التركيز بين barcode والكمية.
- منع double Enter في المتصفح.

لا تنشئ جدول `counter_cart`؛ السلة الحالية مشتقة من `count_entries` وIndexedDB draft/queue [1].

### 5.2 ما يجب التحقق منه قبل أي تعديل

المصدر الحالي يثبت استخدام هذه الكيانات وRPCs، لكنه لا يثبت تعريفاتها الكاملة. يجب فحصها read-only في `rawaea-staging`:

- `count_members`: هل العضوية مربوطة بـ`project_id` و`user_id` وrole/status؟
- `count_sessions`: هل `project_id` وstatus محميان من تغيير العداد؟
- `count_locations`: هل الموقع والكود محصوران في المشروع؟
- `count_entries`: هل insert يتطلب session/member/product/location صحيحة؟
- `count_get_assignment_scope`: ما معنى `has_assignments=false`؟
- `count_record_entry`: هل يتحقق من member/session/device/location server-side؟
- `count_my_project_app_memberships`: هل يعيد فقط العضويات الفعالة التي يملك المستخدم حق رؤيتها؟

الحالة الحالية لكل بند: **requires verification** ما لم يوجد عقد SQL أو تقرير قاعدة بيانات حديث يثبتها. لا تستخدم أسماء أعمدة إضافية في migration قبل قراءة schema الفعلي.

### 5.3 حماية العضويات — التوصية الآمنة

التصميم المطلوب هو fail-closed من جهة الخادم:

```text
current_user → active membership → assigned project/session/location
```

وعند كل حفظ:

```text
JWT user_id
  = count_members.user_id
  AND member.status = active
  AND member.project_id = session.project_id
  AND session.status = active
  AND location_id is within effective assignment scope
  AND device_id is approved for this member/session
```

تنفيذ هذا قد يكون عبر RPCs الحالية، وليس بالضرورة عبر جدول جديد. لا تضف migration قبل التحقق من أن `count_record_entry` يفرض هذه الشروط فعلاً.

### 5.4 إذا ثبت وجود نقص: خيارات التعديل

**الخيار A — الأفضل: تقوية RPC الحفظ الحالية.**

إذا كان RPC موجوداً لكنه لا يتحقق من العضوية أو الموقع، أضف فحوصاً داخل transaction/`SECURITY DEFINER` مع `search_path` آمن، وأبقِ الـpayload الحالي متوافقاً. يجب اختبار:

- مستخدم يحاول استخدام `member_id` آخر.
- جلسة من مشروع آخر.
- موقع خارج التعيين.
- جلسة paused أو closed.
- جهاز غير معتمد.
- إعادة إرسال نفس `client_event_id`.

**الخيار B — تقوية RLS.**

إذا كانت القراءة نفسها تسمح بتسريب بيانات، عدّل سياسات RLS بدلاً من الاعتماد على إخفاء HTML. يجب اختبار القراءة بدور authenticated مع عضويتين ومشروعين مختلفين، دون ترك بيانات QA.

**الخيار C — فهرسة الأداء فقط.**

إذا أثبت `EXPLAIN` أن البحث بطيء، راجع الفهارس الموجودة أولاً. أمثلة محتملة فقط بعد التحقق من أسماء الأعمدة والبيانات:

```sql
-- مثال توضيحي، لا تنفذه قبل التحقق من schema والـduplicates
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_count_products_project_barcode_active
ON public.count_products (project_id, barcode)
WHERE is_active = true;
```

بالنسبة لباركود الوحدة داخل JSONB، لا تضف فهرساً عشوائياً. افحص نوع العمود، شكل JSON، واستعلام `contains` أولاً. قد يكون الحل الأفضل RPC بحث مخصص أو جدول mapping، لكن ذلك يحتاج دليلاً أداءً واضحاً ولا يُفترض مسبقاً.

### 5.5 قيود uniqueness

قبل إضافة unique constraint يجب تنفيذ كشف duplicates على نطاق المشروع. لا يمكن افتراض أن barcode عالمي فريد؛ بعض الشركات تستخدم نفس barcode عبر مشاريع أو وحدات مختلفة.

القاعدة المقترحة مبدئياً:

- barcode الأساسي فريد داخل `project_id` بين المنتجات النشطة.
- SKU فريد داخل `project_id` إذا كان هذا هو عقد المؤسسة.
- location code فريد داخل `project_id`.
- unit barcode لا يطابق أكثر من منتج داخل المشروع.

هذه توصيات تصميمية، وليست حقائق مثبتة من HTML. يجب تصنيفها `UNKNOWN` حتى يثبتها schema أو مالك البيانات.

### 5.6 RPC Gamification بعد الإخفاء

لا تحذف `count_get_gamification_snapshot` مباشرة. اتبع التسلسل:

1. ابحث عن كل المستهلكين في المستودع.
2. تحقق من استدعاءات Admin/Supervisor/Reports.
3. افصل Counter عن RPC أولاً.
4. شغّل الاختبارات.
5. إذا لم يوجد مستهلك آخر، ضع خطة إزالة مستقلة للـRPC والـgrants.
6. لا تحذف بيانات النقاط أو الجداول المرتبطة في نفس مرحلة الواجهة.

إخفاء الميزة لا يعني تلقائياً حذف بياناتها؛ قد تكون مطلوبة للتقارير أو التاريخ.

## 6. مثال تكاملي مختصر

الشكل التالي يوضح موضع شريط الحالة وربطه بالحفظ دون إعادة كتابة `saveCount` بالكامل:

```html
<div id="counterStatusBar" class="counter-status-bar" data-state="ready" role="status" aria-live="polite">
  <span id="counterStatusIcon" aria-hidden="true">●</span>
  <span id="counterStatusText">جاهز للحفظ</span>
  <span id="counterStatusDetail" class="counter-status-detail"></span>
</div>
```

```javascript
function updateStatusAfterSave(stillPending) {
  if (stillPending) {
    setCounterStatus(
      navigator.onLine ? COUNTER_STATUS.PENDING : COUNTER_STATUS.OFFLINE,
      navigator.onLine
        ? 'العملية محفوظة محلياً وتنتظر المزامنة'
        : 'العملية محفوظة على الجهاز'
    );
    return;
  }

  setCounterStatus(COUNTER_STATUS.SYNCED, 'تم قبول العملية من الخادم');
}
```

وفي `saveCount`، بعد معرفة قيمة `stillPending`:

```javascript
updateStatusAfterSave(stillPending);
```

إذا فشل الحفظ:

```javascript
catch (error) {
  console.warn('Counter save failed', error);
  setCounterStatus(COUNTER_STATUS.ERROR, friendlyErrorMessage(error));
  toast(friendlyErrorMessage(error), true);
}
```

## 7. خطة اختبار المرحلتين

### المرحلة الأولى

- JavaScript syntax: PASS.
- DOM IDs: لا يوجد duplicate لـ`counterStatusBar`.
- logged-in active session: الحالة `ready`.
- offline save: الطابور يزيد ولا تُحذف العملية.
- online sync: الحالة لا تصبح `synced` قبل حذف event من IndexedDB.
- session paused: save disabled والحالة `blocked`.
- local pause: الحالة `paused` ولا تتغير حالة session في الخادم.

### المرحلة الثانية

- لا يظهر `gamification-summary`.
- لا يظهر زر `achievements`.
- لا يُستدعى `count_get_gamification_snapshot` أثناء boot أو save.
- لا تتأثر `saveCount`, `syncQueue`, `loadHistory`, `loadRecountTasks`.
- لا يرى العداد أسماء أو نقاط عدادات أخرى.
- بعد reload لا تعود عناصر Gamification إلى الواجهة.

## 8. ترتيب الإغلاق والتوثيق

بعد نجاح المرحلتين:

1. حدّث `CURRENT_STATE.md` بوصف المرحلة والاختبارات والملفات المعدلة.
2. أنشئ تقرير تنفيذ LVE مستقل.
3. اذكر ما بقي مفتوحاً، خصوصاً قبول Owner الحقيقي أو اختبارات الحسابات الحية إن لم تتوفر.
4. اذكر صراحة عدم وجود DDL/DML أو بيانات QA.
5. نفّذ commit واحداً فقط على `main` وفق دستور CountFlow، إذا كان التنفيذ معتمداً.
6. لا تعلن أن حماية العضويات مكتملة اعتماداً على UI؛ يلزم دليل RPC/RLS خادمي.

## الخلاصة

ابدأ بإضافة شريط الحالة دون تغيير منطق التخزين، ثم عطّل Gamification من العرض ومن استدعاء RPC، وبعدها اختبر المسار الأساسي. لا تحتاج المرحلتان إلى تعديل Supabase. التعديل الخادمي يصبح ضرورياً فقط إذا أثبت فحص SQL أن العضوية أو الموقع أو الجلسة أو الجهاز غير محمية في RPC/RLS الحالية. وفي هذه الحالة تكون الأولوية لتقوية `count_record_entry` وقراءة تعريف `count_get_assignment_scope`، لا لإضافة جداول جديدة بشكل افتراضي.

## References

[1]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/refs/heads/main/countflow.html "CountFlow Counter source"
[2]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/refs/heads/main/Reports/CONSTITUTION.md "CountFlow Constitution"
[3]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/refs/heads/main/CURRENT_STATE.md "CountFlow current state"
[4]: https://raw.githubusercontent.com/papamohammed77-glitch/rawaea-app-countflow/refs/heads/main/Reports/FINAL_EXECUTION_REPORT_LVE-2026-12-01-OPERATIONS-TASK-WORKFLOW.md "Operations workflow execution report"

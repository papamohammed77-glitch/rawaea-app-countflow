# Admin Edit — Supervisor and counter-team controls (verbatim)

**Source:** `countflow-admin.html`  
**Source blob:** `70592469dda9609acaf762192484ab935ea0f8fe`  
**Main code SHA:** `1d8c563767fc30cb2cffe9fde78e621d5452de7a`

## 1. Edit form — Supervisor clear + team-management controls (source lines 862–904)

```html
        <div class="field">
         <label for="operationEditSupervisor">المشرف المسؤول عن العملية</label>
         <select id="operationEditSupervisor"><option value="">لا يوجد مشرف محدد</option></select>
         <div class="actions"><button id="operationEditClearSupervisor" type="button" class="soft">إلغاء تكليف المشرف</button></div>
         <small id="operationEditSupervisorStatus" class="hint" role="status" aria-live="polite">اختر مشرفاً نشطاً أو اترك الاختيار فارغاً لإلغاء التكليف عند الحفظ.</small>
        </div>
       </div>
       <p id="operationEdittaskWorkspaceNotice" class="hint" role="status" aria-live="polite">اختر فرعاً مسجلاً للعميل قبل حفظ المهمة.</p>
              <details class="cf-operation-extra" id="operationEditoperationCreateAdvanced">
        <summary>خيارات متقدمة</summary>
        <div class="fields">
         <div class="field"><label for="operationEdittaskSiteLocation">الموقع داخل الفرع (اختياري)</label><select id="operationEdittaskSiteLocation" disabled><option value="">بدون تحديد — كامل الفرع</option></select><small class="hint" id="operationEdittaskSiteHint">اختر فرعاً قائماً أولاً لعرض المواقع التابعة له.</small></div>
         <div class="field"><label for="operationEditsessionOperationType">نوع الجرد</label><select id="operationEditsessionOperationType"><option value="full_inventory">جرد شامل</option><option value="cycle_count">جرد دوري</option><option value="spot_check">جرد جزئي / مفاجئ</option><option value="recount">إعادة جرد</option><option value="audit">تدقيق ومراجعة</option><option value="other">أخرى</option></select></div>
         <div class="field"><label for="operationEditsessionOperationCode">كود العملية</label><input id="operationEditsessionOperationCode" maxlength="40" pattern="[A-Za-z0-9_-]{2,40}"></div>
         <div class="field"><label for="operationEditsessionTimezone">المنطقة الزمنية</label><select id="operationEditsessionTimezone"><option value="Africa/Cairo">القاهرة</option><option value="Asia/Riyadh">الرياض</option><option value="Asia/Dubai">دبي</option><option value="UTC">UTC</option></select></div>
         <div class="field"><label for="operationEditsessionEnd">موعد النهاية (اختياري)</label><input id="operationEditsessionEnd" type="datetime-local"></div>
         <div class="field"><label for="operationEditsessionPriority">الأولوية</label><select id="operationEditsessionPriority"><option value="1">حرجة</option><option value="2">عالية</option><option value="3" selected>عادية</option><option value="4">منخفضة</option><option value="5">لاحقاً</option></select></div>
         <div class="field"><label for="operationEditsessionMode">طريقة العد</label><select id="operationEditsessionMode"><option value="barcode">باركود</option><option value="mixed" selected>مختلط</option><option value="manual">يدوي</option></select></div>
         <div class="field full"><label for="operationEditsessionInstructions">تعليمات العملية</label><input id="operationEditsessionInstructions" maxlength="2000" placeholder="تعليمات مختصرة لفريق التنفيذ"></div>
        </div>
        <div class="cf-grid-2"><label><input id="operationEditsessionShowExpected" type="checkbox"> إظهار الرصيد الدفتري للمصرح لهم</label><label><input id="operationEditsessionCaptureImages" type="checkbox" checked> السماح بالصور</label><label><input id="operationEditsessionRequireImages" type="checkbox"> إلزام الصور</label><label><input id="operationEditsessionAllowUnknown" type="checkbox" checked> السماح بصنف غير معروف</label></div>
       </details>
       <section id="operationEditTeamManagement" class="panel cf-operation-edit-team-management">
        <div class="headrow"><div><h3>إدارة فريق العملية</h3><p class="hint">أضف أو افصل الفرق، وأضف أو أزل العدادات المسندين مباشرة إلى هذه العملية.</p></div></div>
        <div class="fields">
         <div class="field full">
          <label for="operationEditsessionTeams">فرق العدادات المرتبطة بالعملية</label>
          <select id="operationEditsessionTeams" class="cf-team-select" multiple size="6"></select>
          <small class="hint">الفرق المحددة حالياً مرتبطة بالعملية. حدّد فريقاً نشطاً لإضافته، وألغِ تحديد فريق مرتبط لفصله عند الضغط على «حفظ التعديلات».</small>
         </div>
         <div class="field full">
          <label>العدادون ضمن الفرق المرتبطة حالياً</label>
          <div id="operationEditTeamRoster" class="tablewrap" aria-live="polite"><div class="empty">جار تحميل أعضاء الفرق المرتبطة…</div></div>
          <small class="hint">هذه قائمة أعضاء الفرق نفسها، وليست الإسنادات الفردية المباشرة. فصل الفريق لا يحذف حسابات الأعضاء أو سجل العد.</small>
         </div>
         <div class="field full">
          <label for="operationEditsessionTeam">العدادون المسندون مباشرة إلى العملية</label>
          <select id="operationEditsessionTeam" class="cf-team-select" multiple size="8"></select>
          <small class="hint">العناصر المحددة هي الإسنادات المباشرة الحالية. حدّد عداداً غير محدد لإضافته، أو ألغِ تحديد عداد لإزالته من العملية عند الحفظ. الإزالة تحفظ الحساب وعضوية المشروع وسجل العد.</small>
         </div>
        </div>
       </section>
```

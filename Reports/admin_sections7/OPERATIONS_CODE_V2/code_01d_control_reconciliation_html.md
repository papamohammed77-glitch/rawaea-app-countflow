# code_01d_control_reconciliation_html.md

Source: countflow-control.html:70-80 (verbatim; 11 lines)

```html
  </section>
  <section class="panel" id="reconPanel">
   <div class="bar"><div><h3 style="margin:0"><i class="fa-solid fa-scale-balanced"></i> نتائج التسوية والمراجعة</h3><small id="reconMeta" class="muted">آخر جولة للعملية المحددة</small></div><span id="reconStatus" class="pill">—</span></div>
   <div class="kpis">
    <div class="kpi"><div class="kpi-label">المواقع المتوقعة</div><div id="reconExpected" class="kpi-value">—</div></div>
    <div class="kpi"><div class="kpi-label">المواقع المعدودة</div><div id="reconCounted" class="kpi-value">—</div></div>
    <div class="kpi"><div class="kpi-label">مواقع بها فروقات</div><div id="reconVariance" class="kpi-value">—</div></div>
    <div class="kpi"><div class="kpi-label">مواقع لم تُعدّ</div><div id="reconUncounted" class="kpi-value">—</div></div>
   </div>
   <div class="table-scroll"><table><thead><tr><th>SKU</th><th>الصنف</th><th>الموقع</th><th>الوحدة</th><th>الدفترية</th><th>المعدود</th><th>الفرق</th><th>الفرق %</th><th>عمليات العد</th><th>عدد العدادين</th><th>الحالة</th></tr></thead><tbody id="reconRows"><tr><td colspan="11" class="empty">اختر عملية لمشاهدة نتائج التسوية.</td></tr></tbody></table></div>
   <div class="pager"><span id="reconPageInfo" class="muted small">—</span><div class="pager-actions"><button id="reconPrev" class="outline" type="button" disabled>السابق</button><button id="reconNext" class="outline" type="button" disabled>التالي</button></div></div>
```


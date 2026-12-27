# Operation Edit and Preview UI

**Source:** `countflow-admin.html` — lines 991–1051.

```html
000991 |       <div class="cf-operation-preview-filters">
000992 |        <div class="field"><label for="operationPreviewBranch">الفرع</label><select id="operationPreviewBranch"><option value="">كل الفروع</option></select></div>
000993 |        <div class="field"><label for="operationPreviewStatus">حالة الصنف</label><select id="operationPreviewStatus"><option value="all">الكل</option><option value="counted">معدود</option><option value="uncounted">غير معدود</option><option value="duplicate">مكرر في مواقع</option></select></div>
000994 |        <div class="field"><label>فلترة شجرية</label><div id="operationPreviewTree" class="cf-operation-preview-tree"><span class="hint">اختر عملية لعرض الفروع والرفوف.</span></div></div>
000995 |       </div>
000996 |      </div>
000997 |      <div class="panel">
000998 |       <div class="headrow"><div><h3>الأصناف والرصيد الدفتري</h3><span id="operationPreviewCount" class="hint">—</span></div><span id="operationPreviewLive" class="pill">—</span></div>
000999 |       <div id="operationPreviewTable" class="tablewrap"><div class="empty">اختر عملية للبدء.</div></div>
001000 |       <div class="actions cf-operation-preview-pager"><button id="operationPreviewPrev" type="button" class="soft" disabled>السابق</button><span id="operationPreviewPageLabel" class="hint">—</span><button id="operationPreviewNext" type="button" class="soft" disabled>التالي</button></div>
001001 |      </div>
001002 |     </section>
001003 |     <div id="operationPreviewExcelModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="operationPreviewExcelTitle" aria-hidden="true">
001004 |      <div class="dialog-card"><div class="headrow"><h3 id="operationPreviewExcelTitle">حفظ ملف Excel الكامل</h3><button id="operationPreviewExcelClose" type="button" class="soft">إغلاق</button></div>
001005 |       <p>اكتمل إغلاق الجلسة واعتماد التسوية. يمكنك الآن تجهيز ملف Excel الكامل لهذه العملية.</p>
001006 |       <div class="actions"><button id="operationPreviewExcelDownload" type="button" class="primary">تنزيل Excel</button><button id="operationPreviewExcelCancel" type="button" class="soft">لاحقاً</button></div>
001007 |      </div>
001008 |     </div>
001009 | 
001010 | <section id="tab-license" class="section" data-owner-only>
001011 |      <div class="headrow"><h2>إعدادات المالك والتراخيص</h2></div>
001012 |      <div class="panel">
001013 |       <h3>بيانات دخول مالك CountFlow</h3>
001014 |       <div class="field"><label for="ownerCurrentEmail">البريد الحالي المعتمد</label><input id="ownerCurrentEmail" type="email" readonly></div>
001015 |       <p class="hint">تغيير البريد لا يغيّر هوية المالك الثابتة. سيُرسل رابط تأكيد إلى البريد الجديد، ويظل البريد الحالي فعالاً حتى إتمام التأكيد. إعادة تعيين بيانات دخول المالك متاحة من هذه الشاشة وحدها.</p>
001016 |       <div class="field"><label for="ownerCurrentPassword">كلمة المرور الحالية للتأكيد</label><input id="ownerCurrentPassword" type="password" autocomplete="current-password" required></div>
001017 |       <div class="field"><label for="ownerNewEmail">البريد الإلكتروني الجديد (اختياري)</label><input id="ownerNewEmail" type="email" autocomplete="email" placeholder="name@example.com"></div>
001018 |       <div class="field"><label for="ownerNewPassword">كلمة المرور الجديدة (اختياري، 12 حرفاً على الأقل)</label><input id="ownerNewPassword" type="password" minlength="12" autocomplete="new-password"></div>
001019 |       <div class="field"><label for="ownerNewPasswordConfirm">تأكيد كلمة المرور الجديدة</label><input id="ownerNewPasswordConfirm" type="password" minlength="12" autocomplete="new-password"></div>
001020 |       <div class="actions"><button id="saveOwnerCredentials" class="primary" type="button">حفظ بيانات الدخول</button></div>
001021 |       <div id="ownerCredentialsStatus" class="hint" role="status" aria-live="polite" style="margin-top:10px"></div>
001022 |      </div>
001023 |      <div class="panel">
001024 |       <h3>عناوين البريد المرتبطة بالتراخيص والإشعارات</h3>
001025 |       <p class="hint">أضف أي عدد من عناوين البريد، عنواناً في كل سطر.  تُحفظ هذه القائمة في إعدادات CountFlow ولا تُستخدم لمنح صلاحية دخول أو مالك.</p>
001026 |       <div class="field"><label for="licenseEmails">قائمة عناوين البريد</label><textarea id="licenseEmails" rows="9" style="width:100%;padding:12px;border:1px solid var(--line);border-radius:10px;font:inherit;resize:vertical" placeholder="owner@rawaea.com&#10;accounts@example.com"></textarea></div>
001027 |       <div class="actions"><button id="saveLicenseEmails" class="primary" type="button">حفظ قائمة البريد</button><button id="reloadLicenseEmails" class="soft" type="button">إعادة تحميل</button></div>
001028 |       <div id="licenseEmailStatus" class="hint" style="margin-top:10px"></div>
001029 |      </div>
001030 |     </section>
001031 |     <section id="tab-audit" class="section" data-owner-only>
001032 |      <div class="headrow"><h2>سجل التدقيق</h2></div><div class="panel"><div id="auditTable" class="tablewrap"><div class="empty">لا توجد أحداث تدقيق بعد.</div></div></div>
001033 |     </section>
001034 | 
001035 |     
001036 |    </main>
001037 |   </div>
001038 |  </div>
001039 | </div>
001040 | <div id="memberPasswordModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="memberPasswordTitle">
001041 |  <form id="memberPasswordForm" class="dialog-card">
001042 |   <div class="headrow"><h3 id="memberPasswordTitle">تعيين كلمة مرور جديدة</h3><button type="button" id="closeMemberPasswordModal" class="soft">إغلاق</button></div>
001043 |   <p id="memberPasswordTarget" class="hint">تغيير كلمة المرور لحساب المستخدم المحدد.</p>
001044 |   <div class="field"><label for="memberNewPassword">كلمة المرور الجديدة (10 أحرف على الأقل)</label><input id="memberNewPassword" type="password" minlength="10" autocomplete="new-password" required></div>
001045 |   <div class="field"><label for="memberNewPasswordConfirm">تأكيد كلمة المرور</label><input id="memberNewPasswordConfirm" type="password" minlength="10" autocomplete="new-password" required></div>
001046 |   <p class="hint">سيؤثر التغيير على حساب الدخول نفسه في جميع التكليفات المرتبطة بهذا المستخدم. أبلغ المستخدم بكلمة المرور الجديدة عبر قناة آمنة.</p>
001047 |   <div class="actions"><button type="submit" id="saveMemberPassword" class="primary">حفظ كلمة المرور</button><button type="button" id="cancelMemberPasswordModal" class="soft">إلغاء</button></div>
001048 |   <div id="memberPasswordStatus" class="hint" role="status" aria-live="polite"></div>
001049 |  </form>
001050 | </div>
001051 | <div id="toast" class="toast hidden" role="status" aria-live="polite"></div>
```

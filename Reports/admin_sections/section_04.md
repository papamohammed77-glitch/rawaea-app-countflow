# Section 4: Owner Tools, License/Audit Views and Script Foundation

**Line Range:** Lines 901 to 1200 (Total: 300 lines)
**Purpose:** Completes operation and Owner-focused markup, including the central count ledger, variance view, license settings, and audit view, then begins shared JavaScript helpers.
**Contents:**
- Operation detail and team KPI markup, central count ledger, and expected-balance variance view.
- Owner license/credential settings and audit-view markup.
- Shared JavaScript helpers include `$`, `esc`, `notify`, `confirmAction`, `promptReason`, and `exportScopeLabel`.

---

## Verbatim Code

```text
0901 |     </div>
0902 |     <div id="operationTeamKpiModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="operationTeamKpiTitle"><div class="dialog-card cf-modal-wide"><div class="headrow"><div><h3 id="operationTeamKpiTitle">مؤشرات أداء فريق المهمة</h3></div><button id="closeOperationTeamKpiModal" type="button" class="soft">إغلاق</button></div><div id="operationTeamKpiStats" class="cf-operation-team-stats"></div><div id="operationTeamKpiTable" class="tablewrap"><div class="empty">اختر مؤشرات الفريق لتحميل البيانات.</div></div></div></div>
0903 |<details id="ownerOperationsTools" class="panel cf-owner-operations-tools" data-owner-only>
0904 |     <summary>سجل العد والفروقات</summary>
0905 |     <div class="cf-owner-operations-content">
0906 |     <div class="headrow"><div><h3>إدارة سجلات العد</h3></div>
0907 |      <div class="actions" style="margin-top:0"><span id="ownerCockpitSecurityState" class="pill ok">تم التحقق من هوية المالك</span><button id="ownerCockpitRefresh" type="button" class="soft">تحديث اللوحة</button></div>
0908 |     </div>
0909 |     <div class="cf-owner-cockpit-kpis">
0910 |      <div class="stat"><small>إجمالي سجلات العد</small><strong id="ownerCockpitTotalCount">—</strong><span class="hint">كل العمليات المسجلة</span></div>
0911 |      <div class="stat"><small>سجلات بدون صنف مرتبط</small><strong id="ownerCockpitUnknownCount">—</strong><span class="hint">باركود غير معروف أو سياق غير محلول</span></div>
0912 |      <div class="stat"><small>ملفات التكليف</small><strong id="ownerCockpitProjectCount">—</strong><span class="hint">ضمن المنصة</span></div>
0913 |      <div class="stat"><small>عمليات الجرد</small><strong id="ownerCockpitSessionCount">—</strong><span class="hint">ضمن المنصة</span></div>
0914 |     </div>
0915 |     <div class="panel">
0916 |      <div class="headrow"><div><h3>سجل العد المركزي</h3></div><span id="ownerCockpitPageLabel" class="pill">—</span></div>
0917 |      <div class="cf-owner-cockpit-filters">
0918 |       <div class="field"><label for="ownerCockpitProjectFilter">ملف التكليف</label><select id="ownerCockpitProjectFilter"><option value="">كل الملفات</option></select></div>
0919 |       <div class="field"><label for="ownerCockpitSessionFilter">عملية الجرد</label><select id="ownerCockpitSessionFilter"><option value="">كل العمليات</option></select></div>
0920 |       <div class="field"><label for="ownerCockpitSearch">بحث بالباركود</label><input id="ownerCockpitSearch" type="search" maxlength="100" placeholder="باركود الصنف أو الباركود الخام"></div>
0921 |       <button id="ownerCockpitApplyFilters" type="button" class="primary">تطبيق</button><button id="ownerCockpitClearFilters" type="button" class="soft">مسح الفلاتر</button>
0922 |      </div>
0923 |      
0924 |      <span id="ownerCockpitLedgerStatus" class="sr-only" role="status" aria-live="polite">لم يبدأ تحميل سجل العد.</span>
0925 |      <div id="ownerCockpitTable" class="tablewrap cf-owner-cockpit-ledger" aria-live="polite"><div class="empty">جارٍ تحميل سجل العد عند فتح اللوحة.</div></div>
0926 |      <div class="cf-owner-cockpit-pager"><div><button id="ownerCockpitPrev" type="button" class="soft" disabled>السابق</button><button id="ownerCockpitNext" type="button" class="soft" disabled>التالي</button><span id="ownerCockpitPagerLabel" class="hint">—</span></div><span class="hint">50 سجلاً في الصفحة</span></div>
0927 |     </div>
0928 |     <div class="panel">
0929 |      <div class="headrow"><div><h3>لوحة فروقات الرصيد المتوقع</h3></div>
0930 |       <div class="field" style="min-width:min(360px,100%)"><label for="ownerCockpitVarianceSession">عملية الجرد</label><select id="ownerCockpitVarianceSession"><option value="">اختر عملية لعرض الفروقات</option></select></div></div>
0931 |      <div id="ownerCockpitVarianceSummary" class="cf-owner-cockpit-variance-kpis"><div class="stat"><small>المتوقع</small><strong>—</strong></div><div class="stat"><small>المعدود</small><strong>—</strong></div><div class="stat"><small>الفرق</small><strong>—</strong></div><div class="stat"><small>التغطية</small><strong>—</strong></div></div>
0932 |      <div class="cf-owner-cockpit-note">الرصيد المتوقع Snapshot محمي بعد بدء العد أو التسوية. لا توجد أوامر تعديل للأرصدة المرجعية في لوحة المالك؛ تعديل سجل العد لا يغيّر ملف الرصيد المتوقع.</div>
0933 |      <div id="ownerCockpitVarianceTable" class="tablewrap" style="margin-top:12px"><div class="empty">اختر عملية جرد لعرض فروقات المواقع.</div></div>
0934 |     </div>
0935 |     <div class="cf-owner-cockpit-note">تتطلب عمليات التعديل والحذف سبباً وتأكيداً. سياسة الهوية الحالية تسقط إدخالات تدقيق مالك المنصة عمداً، لذلك لا تُنشأ سجلات count_audit_log لهذه الإجراءات، والسبب لا يُحفظ في سجل التدقيق. قد تمنع قيود الارتباط حذف سجل مرتبط بتنبيه أو صورة أو حلّ باركود أو حدث لاحق؛ لا تحذف اللوحة هذه الأدلة تلقائياً.</div>
0936 |     </div>
0937 |    </details>
0938 |    </section>
0939 |    <section id="tab-license" class="section" data-owner-only>
0940 |     <div class="headrow"><h2>إعدادات المالك والتراخيص</h2></div>
0941 |     <div class="panel">
0942 |      <h3>بيانات دخول مالك CountFlow</h3>
0943 |      <div class="field"><label for="ownerCurrentEmail">البريد الحالي المعتمد</label><input id="ownerCurrentEmail" type="email" readonly></div>
0944 |      <p class="hint">تغيير البريد لا يغيّر هوية المالك الثابتة. سيُرسل رابط تأكيد إلى البريد الجديد، ويظل البريد الحالي فعالاً حتى إتمام التأكيد. إعادة تعيين بيانات دخول المالك متاحة من هذه الشاشة وحدها.</p>
0945 |      <div class="field"><label for="ownerCurrentPassword">كلمة المرور الحالية للتأكيد</label><input id="ownerCurrentPassword" type="password" autocomplete="current-password" required></div>
0946 |      <div class="field"><label for="ownerNewEmail">البريد الإلكتروني الجديد (اختياري)</label><input id="ownerNewEmail" type="email" autocomplete="email" placeholder="name@example.com"></div>
0947 |      <div class="field"><label for="ownerNewPassword">كلمة المرور الجديدة (اختياري، 12 حرفاً على الأقل)</label><input id="ownerNewPassword" type="password" minlength="12" autocomplete="new-password"></div>
0948 |      <div class="field"><label for="ownerNewPasswordConfirm">تأكيد كلمة المرور الجديدة</label><input id="ownerNewPasswordConfirm" type="password" minlength="12" autocomplete="new-password"></div>
0949 |      <div class="actions"><button id="saveOwnerCredentials" class="primary" type="button">حفظ بيانات الدخول</button></div>
0950 |      <div id="ownerCredentialsStatus" class="hint" role="status" aria-live="polite" style="margin-top:10px"></div>
0951 |     </div>
0952 |     <div class="panel">
0953 |      <h3>عناوين البريد المرتبطة بالتراخيص والإشعارات</h3>
0954 |      <p class="hint">أضف أي عدد من عناوين البريد، عنواناً في كل سطر.  تُحفظ هذه القائمة في إعدادات CountFlow ولا تُستخدم لمنح صلاحية دخول أو مالك.</p>
0955 |      <div class="field"><label for="licenseEmails">قائمة عناوين البريد</label><textarea id="licenseEmails" rows="9" style="width:100%;padding:12px;border:1px solid var(--line);border-radius:10px;font:inherit;resize:vertical" placeholder="owner@rawaea.com&#10;accounts@example.com"></textarea></div>
0956 |      <div class="actions"><button id="saveLicenseEmails" class="primary" type="button">حفظ قائمة البريد</button><button id="reloadLicenseEmails" class="soft" type="button">إعادة تحميل</button></div>
0957 |      <div id="licenseEmailStatus" class="hint" style="margin-top:10px"></div>
0958 |     </div>
0959 |    </section>
0960 |    <section id="tab-audit" class="section" data-owner-only>
0961 |     <div class="headrow"><h2>سجل التدقيق</h2></div><div class="panel"><div id="auditTable" class="tablewrap"><div class="empty">لا توجد أحداث تدقيق بعد.</div></div></div>
0962 |    </section>
0963 |
0964 |    
0965 |   </main>
0966 |  </div>
0967 | </div>
0968 |</div>
0969 |<div id="memberPasswordModal" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-labelledby="memberPasswordTitle">
0970 | <form id="memberPasswordForm" class="dialog-card">
0971 |  <div class="headrow"><h3 id="memberPasswordTitle">تعيين كلمة مرور جديدة</h3><button type="button" id="closeMemberPasswordModal" class="soft">إغلاق</button></div>
0972 |  <p id="memberPasswordTarget" class="hint">تغيير كلمة المرور لحساب المستخدم المحدد.</p>
0973 |  <div class="field"><label for="memberNewPassword">كلمة المرور الجديدة (10 أحرف على الأقل)</label><input id="memberNewPassword" type="password" minlength="10" autocomplete="new-password" required></div>
0974 |  <div class="field"><label for="memberNewPasswordConfirm">تأكيد كلمة المرور</label><input id="memberNewPasswordConfirm" type="password" minlength="10" autocomplete="new-password" required></div>
0975 |  <p class="hint">سيؤثر التغيير على حساب الدخول نفسه في جميع التكليفات المرتبطة بهذا المستخدم. أبلغ المستخدم بكلمة المرور الجديدة عبر قناة آمنة.</p>
0976 |  <div class="actions"><button type="submit" id="saveMemberPassword" class="primary">حفظ كلمة المرور</button><button type="button" id="cancelMemberPasswordModal" class="soft">إلغاء</button></div>
0977 |  <div id="memberPasswordStatus" class="hint" role="status" aria-live="polite"></div>
0978 | </form>
0979 |</div>
0980 |<div id="toast" class="toast hidden" role="status" aria-live="polite"></div>
0981 |<script>
0982 |(()=> {
0983 | 'use strict';
0984 | const SUPABASE_URL=window.CF_Core.SUPABASE_URL;
0985 | const SUPABASE_PUBLISHABLE_KEY=window.CF_Core.PUBLISHABLE_KEY;
0986 | const db=window.CF_Core.createClient({auth:{persistSession:true,autoRefreshToken:true,detectSessionInUrl:true}});
0987 | const $=id=>document.getElementById(id);
0988 | const state={user:null,platformOwner:false,projectRoleMode:null,projectAdminMemberships:[],projectModeAccess:new Map(),canManageRoles:false,allowedApplicationCodes:new Set(),roleClientId:null,clientId:null,clientRole:null,clients:[],clientDirectoryRows:[],clientDirectoryManagers:[],clientDirectoryPage:1,clientDirectoryPageSize:25,clientDirectoryTotal:0,clientSort:'created_at',clientSortAsc:false,clientSearchTimer:null,roles:[],permissions:[],roleMap:new Map(),rolePermissions:new Map(),catalogProducts:[],catalogPage:1,catalogTotal:0,catalogSort:'name',catalogSortAsc:true,catalogImageUrls:new Map(),catalogImageToken:0,catalogRequestToken:0,catalogEditorImageToken:0,catalogSearchTimer:null,globalImagePreviewObjectUrl:null,globalImageCleared:false,catalogClientId:null,catalogOptionProducts:[],catalogClientRows:[],catalogView:'global',canManageClientCatalog:false,overviewRows:[],overviewLoadedAt:null,overviewRequestToken:0,overviewError:null,overviewRealtimeStatus:'CONNECTING',platformKpis:{},teamRows:[],teamRosterRows:[],teamSelectedId:null,project:null,projects:[],products:[],members:[],locations:[],sessions:[],allMembers:[],allAccounts:[],allSessions:[],operationBranches:new Map(),operationSites:new Map(),operationManageProjects:new Set(),assignmentCounts:{},operationRecentRequestToken:0,operationMemberKpisRequestToken:0,operationEntryPage:0,operationEntryPageSize:50,ownerCockpitRows:[],ownerCockpitPage:1,ownerCockpitPageSize:50,ownerCockpitTotal:0,ownerCockpitUnknownTotal:0,ownerCockpitRequestToken:0,ownerCockpitProducts:new Map(),ownerCockpitLocations:new Map(),ownerCockpitMembers:new Map(),ownerCockpitSearch:'',productImageUrls:new Map(),productImageToken:0,editingProductImageRef:null,productImageCleared:false,productImagePreviewObjectUrl:null,passwordResetMemberId:null,selectedSession:null,workflowSessionId:null,workflowData:null,operationImportRows:[],operationImportRowCount:0,operationImportFormat:'csv',clientCatalogImport:{file:null,count:0,headers:[],sample:[],mapping:{},busy:false,checksum:'',sourceFormat:'',stats:{processed:0,catalogInserted:0,catalogMatched:0,clientInserted:0,clientUpdated:0,duplicates:0,rejected:0,errors:[]}},productImportChecksum:'',productImportRows:[],productImportRowCount:0,productImportHeaders:[],productImportMapping:{},productImportMappingId:null,productImportSourceFormat:'csv',productImportFileName:'',productPage:1,productTotal:0,productQuery:'',productScrollTop:0,operationSort:'created_at',operationSortAsc:false,operationPage:1,globalChannel:null,globalRefreshTimer:null,globalPollTimer:null,busy:false};
0989 | const IMPORT_DETAIL_PAGE_SIZE=500,MAX_PRODUCT_IMAGE_BYTES=1024*1024;let importDetailBatchId=null,importDetailTargetId='productImportDetails',importDetailOffsets={errors:0,warnings:0},importDetailTotals={errors:0,warnings:0};
0990 | const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
0991 | const notify=(msg,bad=false)=>{const el=$('toast');el.textContent=msg;el.style.background=bad?'#8f2630':'var(--navy)';el.classList.remove('hidden');clearTimeout(notify.timer);notify.timer=setTimeout(()=>el.classList.add('hidden'),3600)};
0992 | let tableSkeletonSequence=0;
0993 | function renderTableSkeleton(targetId,rowCount=5,columnCount=5){
0994 |  const host=$(targetId);if(!host)return null;
0995 |  const token=String(++tableSkeletonSequence);host.dataset.cfSkeletonToken=token;host.setAttribute('aria-busy','true');
0996 |  const headers=Array.from({length:columnCount},()=>'<th><span class="cf-skeleton-line"></span></th>').join('');
0997 |  const body=Array.from({length:rowCount},(_,row)=>'<tr>'+Array.from({length:columnCount},(_,column)=>{const width=48+((row*17+column*23)%43);return '<td><span class="cf-skeleton-line" style="--skeleton-width:'+width+'%"></span></td>';}).join('')+'</tr>').join('');
0998 |  host.innerHTML='<table class="cf-skeleton-table" role="presentation" aria-hidden="true"><thead><tr>'+headers+'</tr></thead><tbody>'+body+'</tbody></table>';
0999 |  return token;
1000 | }
1001 | function finishTableSkeleton(targetId,token,failed=false){
1002 |  const host=$(targetId);if(!host||!token||host.dataset.cfSkeletonToken!==token)return;
1003 |  host.removeAttribute('aria-busy');delete host.dataset.cfSkeletonToken;
1004 |  if(host.querySelector('.cf-skeleton-table'))host.innerHTML=failed?'<div class="empty" role="status">تعذر تحميل البيانات. حاول تحديث الجدول.</div>':'<div class="empty" role="status">لا توجد بيانات للعرض.</div>';
1005 | }
1006 | async function withTableSkeletons(targets,loader){
1007 |  const active=targets.map(([id,rows,columns])=>({id,token:renderTableSkeleton(id,rows,columns)}));
1008 |  try{return await loader();}
1009 |  catch(error){for(const item of active)finishTableSkeleton(item.id,item.token,true);throw error;}
1010 |  finally{for(const item of active)finishTableSkeleton(item.id,item.token,false);}
1011 | }
1012 | async function confirmAction(message,options={}){
1013 |  if(!window.Swal||typeof window.Swal.fire!=='function'){notify('تعذر تحميل نافذة التأكيد الآمنة؛ لم يتم تنفيذ الإجراء.',true);return false;}
1014 |  const result=await window.Swal.fire({
1015 |   icon:options.icon||'warning',title:options.title||'تأكيد الإجراء',text:String(message||'هل تريد متابعة هذا الإجراء؟'),
1016 |   showCancelButton:true,confirmButtonText:options.confirmText||'تأكيد',cancelButtonText:'إلغاء',
1017 |   confirmButtonColor:'#dc2626',cancelButtonColor:'#64748b',reverseButtons:true,focusCancel:true,
1018 |   allowOutsideClick:false,allowEscapeKey:true,customClass:{popup:'cf-swal-popup'}
1019 |  });
1020 |  return result.isConfirmed===true;
1021 | }
1022 | async function promptReason(message,options={}){
1023 |  if(!window.Swal||typeof window.Swal.fire!=='function'){notify('تعذر تحميل نافذة إدخال السبب؛ لم يتم تنفيذ الإجراء.',true);return null;}
1024 |  const result=await window.Swal.fire({
1025 |   icon:'warning',title:options.title||'سبب الإجراء',text:String(message||'اكتب سبباً موثقاً للمتابعة.'),
1026 |   input:'textarea',inputPlaceholder:'اكتب السبب هنا (10 أحرف على الأقل)',inputAttributes:{'aria-label':options.title||'سبب الإجراء','maxlength':'1000','rows':'4'},
1027 |   showCancelButton:true,confirmButtonText:options.confirmText||'متابعة',cancelButtonText:'إلغاء',
1028 |   confirmButtonColor:'#dc2626',cancelButtonColor:'#64748b',reverseButtons:true,focusCancel:true,
1029 |   allowOutsideClick:false,allowEscapeKey:true,customClass:{popup:'cf-swal-popup'},
1030 |   inputValidator:value=>String(value||'').trim().length<10?'سبب الإجراء يجب ألا يقل عن 10 أحرف.':undefined
1031 |  });
1032 |  return result.isConfirmed?String(result.value||'').trim():null;
1033 | }
1034 |
1035 | function friendlyErrorMessage(error){
1036 |  const raw=String(error?.message||error||'');
1037 |  if(/invalid login credentials|invalid credentials/i.test(raw))return 'بيانات الدخول غير صحيحة. راجع البريد وكلمة المرور ثم أعد المحاولة.';
1038 |  if(/SESSION_HAS_UNACKNOWLEDGED_DEVICE_QUEUES/i.test(raw))return 'لم تكتمل مزامنة جميع أجهزة العد بعد. اطلب من أصحاب الأجهزة فتح التطبيق ومزامنة العمليات المعلقة.';
1039 |  if(/SESSION_HAS_UNCOUNTED_POSITIONS|UNCOUNTED_POSITIONS_REMAINING/i.test(raw))return 'لا يمكن اعتماد الجرد قبل استكمال عد جميع المواقع المطلوبة.';
1040 |  if(/RECOUNT_REVIEW_REQUIRED|SESSION_HAS_OPEN_RECOUNT_TASKS/i.test(raw))return 'ما زالت هناك مهام إعادة عد تحتاج إلى مراجعة.';
1041 |  if(/CRITICAL_ALERTS_UNRESOLVED|SESSION_HAS_UNRESOLVED_CRITICAL_ALERTS/i.test(raw))return 'توجد تنبيهات حرجة لم تُحل بعد.';
1042 |  if(/PASSWORD_REQUIRED_FOR_NEW_ACCOUNT/i.test(raw))return 'هذا البريد لا يرتبط بحساب مؤكد موجود. أدخل كلمة مرور أولية لا تقل عن 10 أحرف لإنشاء الحساب الجديد.';
1043 |  if(/ACCOUNT_EXISTS_UNCONFIRMED/i.test(raw))return 'يوجد حساب بهذا البريد لم يؤكد بعد. أكمل تأكيده أولاً؛ لم نغير كلمة مروره.';
1044 |  if(/UNKNOWN_LOCATION_CODE/i.test(raw))return 'تعذر التعرف على أحد المواقع في الملف. راجع كود الموقع في الصف المحدد.';
1045 |  if(/NETWORK|FETCH|TIMEOUT|Failed to fetch|503|502/i.test(raw))return 'تعذر الاتصال بالخدمة حالياً. تحقق من الاتصال ثم أعد المحاولة.';
1046 |  return 'تعذر إتمام العملية. راجع البيانات وحاول مرة أخرى.';
1047 | }
1048 | const fail=(label,error)=>{console.error(label,error);notify(label+': '+friendlyErrorMessage(error),true)};
1049 | const setBusy=(form,busy)=>{const b=form.querySelector('button[type="submit"],button:not([type])');if(b){b.disabled=busy;b.dataset.oldText??=b.textContent;b.textContent=busy?'جار التنفيذ…':b.dataset.oldText}};
1050 | let activeWorkspaceDialog=null,workspaceDialogPreviousFocus=null,workspaceDialogPreviousOverflow='';
1051 | function openWorkspaceDialog(id,focusId){
1052 |  const modal=$(id);if(!modal)return false;
1053 |  if(activeWorkspaceDialog&&activeWorkspaceDialog!==id)closeWorkspaceDialog(activeWorkspaceDialog,false);
1054 |  if(activeWorkspaceDialog===id)return true;
1055 |  workspaceDialogPreviousFocus=document.activeElement;workspaceDialogPreviousOverflow=document.body.style.overflow;
1056 |  activeWorkspaceDialog=id;modal.classList.remove('hidden');modal.setAttribute('aria-hidden','false');document.body.style.overflow='hidden';
1057 |  const target=focusId?$(focusId):modal.querySelector('button:not([disabled]),input:not([disabled]),select:not([disabled]),textarea:not([disabled])');
1058 |  requestAnimationFrame(()=>{if(target&&!target.disabled)target.focus();else modal.focus();});
1059 |  return true;
1060 | }
1061 | function closeWorkspaceDialog(id,restoreFocus=true){
1062 |  if(activeWorkspaceDialog!==id)return;
1063 |  const modal=$(id);if(modal){modal.classList.add('hidden');modal.setAttribute('aria-hidden','true');}
1064 |  activeWorkspaceDialog=null;document.body.style.overflow=workspaceDialogPreviousOverflow;
1065 |  const previous=workspaceDialogPreviousFocus;workspaceDialogPreviousFocus=null;
1066 |  if(restoreFocus&&previous&&typeof previous.focus==='function')previous.focus();
1067 | }
1068 | document.addEventListener('keydown',event=>{
1069 |  if(!activeWorkspaceDialog)return;
1070 |  const modal=$(activeWorkspaceDialog);if(!modal)return;
1071 |  if(event.key==='Escape'){event.preventDefault();closeWorkspaceDialog(activeWorkspaceDialog);return;}
1072 |  if(event.key!=='Tab')return;
1073 |  const candidates=[...modal.querySelectorAll('a[href],button:not([disabled]),input:not([disabled]),select:not([disabled]),textarea:not([disabled]),[tabindex]:not([tabindex="-1"])')].filter(el=>!el.closest('.hidden')&&el.getAttribute('aria-hidden')!=='true'&&el.getClientRects().length);
1074 |  if(!candidates.length){event.preventDefault();modal.focus();return;}
1075 |  const first=candidates[0],last=candidates[candidates.length-1];
1076 |  if(event.shiftKey&&(document.activeElement===first||!modal.contains(document.activeElement))){event.preventDefault();last.focus();}
1077 |  else if(!event.shiftKey&&document.activeElement===last){event.preventDefault();first.focus();}
1078 | });
1079 | async function isPlatformOwner(){
1080 |  const {data,error}=await db.rpc('count_is_platform_owner');
1081 |  if(error)throw error;
1082 |  return data===true;
1083 | }
1084 | function showApp(){
1085 |  $('loginView').classList.add('hidden');$('appView').classList.remove('hidden');
1086 |  $('identity').textContent=(state.user?.email||'حساب CountFlow')+(state.platformOwner?' · مالك المنصة':state.projectRoleMode?' · صلاحيات المشروع':' · مدير العميل');
1087 |  document.querySelectorAll('[data-owner-only]').forEach(el=>el.classList.toggle('hidden',!state.platformOwner));
1088 |  $('projectClient').closest('.field').classList.toggle('hidden',!state.platformOwner);
1089 |  applyPermissionVisibility();
1090 | }
1091 | function showLogin(message=''){ $('appView').classList.add('hidden');$('loginView').classList.remove('hidden');$('loginError').textContent=message; }
1092 | function applyProjectRoleNavigation(){
1093 |  if(!state.projectRoleMode||state.platformOwner)return;
1094 |  const a=[...(state.projectModeAccess?.values?.()||[])],hasOperationScope=a.some(x=>x.operationRead||x.operationManage),monitorOnly=a.some(x=>x.controlRead)&&!hasOperationScope,ops=hasOperationScope||monitorOnly,team=a.some(x=>x.teamRead||x.teamManage);
1095 |  document.querySelectorAll('.nav[data-tab]').forEach(b=>{const ok=b.dataset.tab==='operations'?ops:b.dataset.tab==='members'?team:false;b.classList.toggle('hidden',!ok);b.disabled=!ok;});
1096 |  const operationsNav=document.querySelector('.nav[data-tab="operations"]'),operationsLabel=monitorOnly?'المراقبة اللحظية':'إدارة العمليات';
1097 |  if(operationsNav){const labelNode=[...operationsNav.childNodes].reverse().find(node=>node.nodeType===3&&String(node.textContent||'').trim());if(labelNode)labelNode.textContent=operationsLabel;else operationsNav.append(document.createTextNode(operationsLabel));operationsNav.setAttribute('aria-label',operationsLabel);}
1098 |  const operationsSection=$('tab-operations'),operationsHeading=operationsSection?.querySelector('.headrow h2'),operationsDescription=operationsSection?.querySelector('.headrow .hint');
1099 |  if(operationsHeading)operationsHeading.textContent=operationsLabel;
1100 |  if(operationsDescription)operationsDescription.textContent=monitorOnly?'عرض المهام وحالة الجرد ونتائج المتابعة للقراءة فقط. لا تتضمن هذه الشاشة إدارة الفريق أو تعديل العمليات.':'كل صف يمثل مهمة جرد مرتبطة بعميل وفرع. افتح المهمة لمتابعة التنفيذ والفريق والنتائج.';
1101 |  $('rolesNav')?.classList.add('hidden');
1102 |  $('supervisorAppLink')?.classList.toggle('hidden',!state.allowedApplicationCodes.has('app.supervisor.access'));
1103 |  $('counterAppLink')?.classList.toggle('hidden',!state.allowedApplicationCodes.has('app.counter.access'));
1104 |  $('monitoringAppLink')?.classList.toggle('hidden',!state.allowedApplicationCodes.has('app.monitoring.access'));
1105 |  if(ops)activateTab('operations');else if(team)activateTab('members');
1106 | }
1107 | function memberCreationProjects(){const rows=state.projects||[];return state.platformOwner?rows:rows.filter(project=>state.memberManageProjects?.has(project.id));}
1108 | function applyPermissionVisibility(){
1109 |  const id=state.project?.id,canManageAnyTeam=Boolean(state.platformOwner||memberCreationProjects().length>0);
1110 |  $('memberCreateOpen')?.classList.toggle('hidden',!canManageAnyTeam);
1111 |  const canManageRoles=Boolean(state.platformOwner||(!state.projectRoleMode&&state.canManageRoles));
1112 |  $('rolesNav')?.classList.toggle('hidden',!canManageRoles);
1113 |  if(state.projectRoleMode&&!state.platformOwner){
1114 |   $('newOperationButton')?.classList.toggle('hidden',!Boolean(id&&state.operationManageProjects?.has(id)));
1115 |   $('overviewNewOperation')?.classList.toggle('hidden',!Boolean(id&&state.operationManageProjects?.has(id)));
1116 |  }
1117 | }
1118 | const TAB_PRIMARY_FOR_VIEW=Object.freeze({
1119 |   overview:'overview',audit:'overview',license:'overview',
1120 |   clients:'clients',
1121 |   operations:'operations',
1122 |   products:'products',
1123 |   members:'members',
1124 |   roles:'roles'
1125 |  });
1126 |  function activateTab(tab){
1127 |   const requested=String(tab||'overview'),view=requested==='teams'?'members':requested,primary=TAB_PRIMARY_FOR_VIEW[view]||view;
1128 |   document.querySelectorAll('.nav[data-tab]').forEach(button=>{
1129 |    const active=button.dataset.tab===primary;
1130 |    button.classList.toggle('active',active);
1131 |    if(active)button.setAttribute('aria-current','page');else button.removeAttribute('aria-current');
1132 |   });
1133 |   document.querySelectorAll('.nav-sub[data-subtab]').forEach(button=>{
1134 |    const active=button.dataset.subtab===view;
1135 |    button.classList.toggle('active',active);
1136 |    if(active)button.setAttribute('aria-current','page');else button.removeAttribute('aria-current');
1137 |   });
1138 |   document.querySelectorAll('.section').forEach(section=>section.classList.toggle('active',section.id==='tab-'+view));
1139 |  }
1140 | function projectWorkflowFlags(projectId){
1141 |  if(state.platformOwner)return {operationRead:true,operationManage:true,teamRead:true,teamManage:true,locationRead:true,locationManage:true,controlRead:true,reconciliationRead:true,reconciliationApprove:true,alertsManage:true,deviceManage:true};
1142 |  return state.projectModeAccess?.get(projectId)||{};
1143 | }
1144 | function hasProjectPermission(projectId,permissionCode){
1145 |  if(state.platformOwner)return true;
1146 |  const flags=projectWorkflowFlags(projectId);
1147 |  const key=({
1148 |   'operation.read':'operationRead','operation.manage':'operationManage',
1149 |   'team.read':'teamRead','team.manage':'teamManage',
1150 |   'location.read':'locationRead','location.manage':'locationManage',
1151 |   'control.read':'controlRead','reconciliation.read':'reconciliationRead',
1152 |   'reconciliation.approve':'reconciliationApprove','alerts.manage':'alertsManage',
1153 |   'device.manage':'deviceManage'
1154 |  })[permissionCode];
1155 |  return Boolean(key&&flags[key]===true);
1156 | }
1157 | async function loadProjectWorkflowPermissions(){
1158 |  const projects=state.projects||[];
1159 |  let rows=[];
1160 |  if(state.platformOwner){
1161 |   rows=projects.map(project=>({project_id:project.id,operation_read:true,operation_manage:true,team_read:true,team_manage:true,location_read:true,location_manage:true,control_read:true,reconciliation_read:true,reconciliation_approve:true,alerts_manage:true,device_manage:true}));
1162 |  }else if(projects.length){
1163 |   const {data,error}=await db.rpc('count_my_project_workflow_permissions');
1164 |   if(error)throw error;
1165 |   const allowedIds=new Set(projects.map(project=>project.id));
1166 |   rows=(data||[]).filter(row=>allowedIds.has(row.project_id));
1167 |  }
1168 |  state.projectModeAccess=new Map(rows.map(row=>[row.project_id,{
1169 |   operationRead:row.operation_read===true,operationManage:row.operation_manage===true,
1170 |   teamRead:row.team_read===true,teamManage:row.team_manage===true,
1171 |   locationRead:row.location_read===true,locationManage:row.location_manage===true,
1172 |   controlRead:row.control_read===true,reconciliationRead:row.reconciliation_read===true,
1173 |   reconciliationApprove:row.reconciliation_approve===true,alertsManage:row.alerts_manage===true,
1174 |   deviceManage:row.device_manage===true
1175 |  }]));
1176 |  state.memberManageProjects=new Set(projects.filter(project=>hasProjectPermission(project.id,'team.manage')).map(project=>project.id));
1177 |  state.operationManageProjects=new Set(projects.filter(project=>hasProjectPermission(project.id,'operation.manage')).map(project=>project.id));
1178 |  applyProjectRoleNavigation();
1179 |  applyPermissionVisibility();
1180 | }
1181 | async function loadProjects(){
1182 |  return withTableSkeletons([['projectList',4,4]],async()=>{
1183 |   let rows=[];if(state.projectRoleMode){rows=(state.projectAdminMemberships||[]).map(m=>({id:m.project_id,client_id:m.client_id,name:m.project_name,code:m.project_code,status:'active'}));}else{let offset=0,pageSize=500;while(true){const {data,error}=await db.from('count_projects').select('id,client_id,name,code,status,created_at,updated_at').order('created_at',{ascending:false}).range(offset,offset+pageSize-1);if(error)throw error;const page=data||[];rows.push(...page);if(page.length<pageSize)break;offset+=pageSize;}}state.projects=rows;await loadProjectWorkflowPermissions();
1184 |   if($('memberProjectFilter')){const keepProjectFilter=$('memberProjectFilter').value;$('memberProjectFilter').innerHTML='<option value="">كل ملفات التكليف</option>'+(state.platformOwner?'<option value="__unlinked__">غير مرتبط بأي تكليف</option>':'')+rows.map(p=>'<option value="'+esc(p.id)+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');if(rows.some(p=>p.id===keepProjectFilter)||keepProjectFilter==='__unlinked__')$('memberProjectFilter').value=keepProjectFilter;}
1185 |   if($('overviewProjectFilter')){const keepOverviewFilter=$('overviewProjectFilter').value;$('overviewProjectFilter').innerHTML='<option value="">جميع العملاء وملفات التكليف</option>'+rows.map(p=>'<option value="'+esc(p.id)+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');if(rows.some(p=>p.id===keepOverviewFilter))$('overviewProjectFilter').value=keepOverviewFilter;}
1186 |   $('projectPicker').innerHTML=state.projects.map(p=>'<option value="'+p.id+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');
1187 |   $('projectList').innerHTML=state.projects.length?'<div class="tablewrap"><table><thead><tr><th>التكليف</th><th>الكود</th><th>الحالة</th><th>تاريخ الإنشاء</th></tr></thead><tbody>'+state.projects.map(p=>'<tr><td>'+esc(p.name)+'</td><td>'+esc(p.code)+'</td><td>'+statusPill(p.status)+'</td><td>'+date(p.created_at)+'</td></tr>').join('')+'</tbody></table></div>':'<div class="empty">لا توجد تكليفات مرتبطة بهذا الحساب. سجّل تكليفاً من النموذج.</div>';
1188 |   $('kProjects').textContent=state.projects.length;
1189 |   if(!state.projects.length){state.project=null;state.memberManageProjects=new Set();state.operationManageProjects=new Set();$('projectPicker').innerHTML='<option value="">لا توجد جهة</option>';clearProjectViews();state.allMembers=[];state.allSessions=[];await loadGlobalOperations();renderRoles();applyPermissionVisibility();subscribeGlobalRealtime();return;}
1190 |   const keep=state.project&&state.projects.some(p=>p.id===state.project.id)?state.project.id:state.projects[0].id;
1191 |   $('projectPicker').value=keep;state.project=state.projects.find(p=>p.id===keep);await loadProjectData();await loadGlobalOperations();subscribeGlobalRealtime();
1192 |  });
1193 | }
1194 |
1195 | function clearProjectViews(){state.products=[];state.productTotal=0;state.productQuery='';state.productScrollTop=0;state.members=[];state.locations=[];state.sessions=[];state.productPage=1;state.productImportRows=[];state.productImportRowCount=0;state.productImportMapping={};state.productImportMappingId=null;if($('productImportHistory'))$('productImportHistory').innerHTML='<div class="empty">اختر تكليفاً لعرض سجل الاستيراد.</div>';if($('productImportDetails'))$('productImportDetails').innerHTML='';['kProducts','kMembers','kSessions'].forEach(id=>$(id).textContent='0');['itemsTable','memberTable','locationTable','sessionTable','auditTable','recentSessions'].forEach(id=>$(id).innerHTML='<div class="empty">سجّل أو اختر تكليفاً لعرض البيانات.</div>');$('projectSummary').textContent='لا يوجد تكليف محدد.';}
1196 |function statusName(s){const key=String(s||'').toLowerCase(),labels={active:'قيد التنفيذ',ready:'جاهز',completed:'مكتمل',paused:'متوقف مؤقتاً',review:'قيد المراجعة',planned:'مخطط',draft:'مسودة',closed:'مغلق',archived:'مؤرشف',cancelled:'ملغى',removed:'موقوف',open:'مفتوح',acknowledged:'تم الاطلاع',resolved:'تم الحل',dismissed:'مستبعد',committed:'تم الاعتماد',committing:'قيد الاعتماد',failed:'لم يكتمل',processing:'جارٍ الفحص',staged:'قيد الفحص',pending:'بانتظار الاعتماد',assigned:'مسند',in_progress:'قيد التنفيذ',online:'متصل',idle:'غير نشط',offline:'غير متصل',revoked:'موقوف',waived:'تم التجاوز بتوثيق',critical:'حرج',high:'مرتفع',medium:'متوسط',low:'منخفض',info:'معلومات',computed:'تم الاحتساب',approved:'معتمد',matched:'متطابق',variance:'يوجد فرق',uncounted:'غير معدود',unexpected:'غير متوقع',no_baseline:'لا يوجد رصيد متوقع',not_started:'لم يبدأ العد',complete:'مكتمل','نشط':'نشط','موقوف':'موقوف'};return labels[key]||'غير محدد';}
1197 |  function locationTypeName(s){return ({site:'موقع',store:'متجر',warehouse:'مستودع',department:'قسم',zone:'منطقة',aisle:'ممر',shelf:'رف',bin:'خانة',role:'موقع مخصص',branch:'فرع',other:'موقع آخر'})[String(s||'').toLowerCase()]||'موقع مخصص';}
1198 |  function statusPill(s){const key=String(s||'').toLowerCase(),cls=['active','ready','completed','committed','resolved','online','approved','matched','نشط'].includes(key)?'ok':['paused','review','planned','draft','pending','committing','open','processing','staged','assigned','in_progress','idle','critical','high','medium','computed','variance'].includes(key)?'warn':['closed','archived','cancelled','removed','failed','dismissed','revoked','offline','low','uncounted','unexpected','موقوف'].includes(key)?'off':'';return '<span class="pill '+cls+'">'+esc(statusName(key))+'</span>';}
1199 |  function alertTypeLabel(s){return ({quantity_spike:'ارتفاع غير معتاد في الكمية',duplicate_scan:'تكرار المسح',recount_variance:'فرق في إعادة العد',coverage_gap:'موقع لم يكتمل عده',unknown_product:'صنف غير معروف',duplicate_count:'تكرار العد',unexpected_product:'صنف غير متوقع',missed_location:'موقع لم تتم تغطيته',device_queue_pending:'عمليات تنتظر المزامنة',excessive_quantity:'كمية غير معتادة',variance:'فرق في الجرد',critical_variance:'فرق كبير في الجرد'})[String(s||'').toLowerCase()]||'تنبيه تشغيلي';}
1200 |  function exportScopeLabel(s){return s==='client_balance'?'تسليم رصيد العميل':'تقرير نتائج الجرد';}
```

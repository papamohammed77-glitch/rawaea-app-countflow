# Lines 997-1245 (Total 249)
997:   const body=Array.from({length:rowCount},(_,row)=>'<tr>'+Array.from({length:columnCount},(_,column)=>{const width=48+((row*17+column*23)%43);return '<td><span class="cf-skeleton-line" style="--skeleton-width:'+width+'%"></span></td>';}).join('')+'</tr>').join('');
998:   host.innerHTML='<table class="cf-skeleton-table" role="presentation" aria-hidden="true"><thead><tr>'+headers+'</tr></thead><tbody>'+body+'</tbody></table>';
999:   return token;
1000:  }
1001:  function finishTableSkeleton(targetId,token,failed=false){
1002:   const host=$(targetId);if(!host||!token||host.dataset.cfSkeletonToken!==token)return;
1003:   host.removeAttribute('aria-busy');delete host.dataset.cfSkeletonToken;
1004:   if(host.querySelector('.cf-skeleton-table'))host.innerHTML=failed?'<div class="empty" role="status">تعذر تحميل البيانات. حاول تحديث الجدول.</div>':'<div class="empty" role="status">لا توجد بيانات للعرض.</div>';
1005:  }
1006:  async function withTableSkeletons(targets,loader){
1007:   const active=targets.map(([id,rows,columns])=>({id,token:renderTableSkeleton(id,rows,columns)}));
1008:   try{return await loader();}
1009:   catch(error){for(const item of active)finishTableSkeleton(item.id,item.token,true);throw error;}
1010:   finally{for(const item of active)finishTableSkeleton(item.id,item.token,false);}
1011:  }
1012:  async function confirmAction(message,options={}){
1013:   if(!window.Swal||typeof window.Swal.fire!=='function'){notify('تعذر تحميل نافذة التأكيد الآمنة؛ لم يتم تنفيذ الإجراء.',true);return false;}
1014:   const result=await window.Swal.fire({
1015:    icon:options.icon||'warning',title:options.title||'تأكيد الإجراء',text:String(message||'هل تريد متابعة هذا الإجراء؟'),
1016:    showCancelButton:true,confirmButtonText:options.confirmText||'تأكيد',cancelButtonText:'إلغاء',
1017:    confirmButtonColor:'#dc2626',cancelButtonColor:'#64748b',reverseButtons:true,focusCancel:true,
1018:    allowOutsideClick:false,allowEscapeKey:true,customClass:{popup:'cf-swal-popup'}
1019:   });
1020:   return result.isConfirmed===true;
1021:  }
1022:  async function promptReason(message,options={}){
1023:   if(!window.Swal||typeof window.Swal.fire!=='function'){notify('تعذر تحميل نافذة إدخال السبب؛ لم يتم تنفيذ الإجراء.',true);return null;}
1024:   const result=await window.Swal.fire({
1025:    icon:'warning',title:options.title||'سبب الإجراء',text:String(message||'اكتب سبباً موثقاً للمتابعة.'),
1026:    input:'textarea',inputPlaceholder:'اكتب السبب هنا (10 أحرف على الأقل)',inputAttributes:{'aria-label':options.title||'سبب الإجراء','maxlength':'1000','rows':'4'},
1027:    showCancelButton:true,confirmButtonText:options.confirmText||'متابعة',cancelButtonText:'إلغاء',
1028:    confirmButtonColor:'#dc2626',cancelButtonColor:'#64748b',reverseButtons:true,focusCancel:true,
1029:    allowOutsideClick:false,allowEscapeKey:true,customClass:{popup:'cf-swal-popup'},
1030:    inputValidator:value=>String(value||'').trim().length<10?'سبب الإجراء يجب ألا يقل عن 10 أحرف.':undefined
1031:   });
1032:   return result.isConfirmed?String(result.value||'').trim():null;
1033:  }
1034: 
1035:  function friendlyErrorMessage(error){
1036:   const raw=String(error?.message||error||'');
1037:   if(/invalid login credentials|invalid credentials/i.test(raw))return 'بيانات الدخول غير صحيحة. راجع البريد وكلمة المرور ثم أعد المحاولة.';
1038:   if(/SESSION_HAS_UNACKNOWLEDGED_DEVICE_QUEUES/i.test(raw))return 'لم تكتمل مزامنة جميع أجهزة العد بعد. اطلب من أصحاب الأجهزة فتح التطبيق ومزامنة العمليات المعلقة.';
1039:   if(/SESSION_HAS_UNCOUNTED_POSITIONS|UNCOUNTED_POSITIONS_REMAINING/i.test(raw))return 'لا يمكن اعتماد الجرد قبل استكمال عد جميع المواقع المطلوبة.';
1040:   if(/RECOUNT_REVIEW_REQUIRED|SESSION_HAS_OPEN_RECOUNT_TASKS/i.test(raw))return 'ما زالت هناك مهام إعادة عد تحتاج إلى مراجعة.';
1041:   if(/CRITICAL_ALERTS_UNRESOLVED|SESSION_HAS_UNRESOLVED_CRITICAL_ALERTS/i.test(raw))return 'توجد تنبيهات حرجة لم تُحل بعد.';
1042:   if(/PASSWORD_REQUIRED_FOR_NEW_ACCOUNT/i.test(raw))return 'هذا البريد لا يرتبط بحساب مؤكد موجود. أدخل كلمة مرور أولية لا تقل عن 10 أحرف لإنشاء الحساب الجديد.';
1043:   if(/ACCOUNT_EXISTS_UNCONFIRMED/i.test(raw))return 'يوجد حساب بهذا البريد لم يؤكد بعد. أكمل تأكيده أولاً؛ لم نغير كلمة مروره.';
1044:   if(/UNKNOWN_LOCATION_CODE/i.test(raw))return 'تعذر التعرف على أحد المواقع في الملف. راجع كود الموقع في الصف المحدد.';
1045:   if(/NETWORK|FETCH|TIMEOUT|Failed to fetch|503|502/i.test(raw))return 'تعذر الاتصال بالخدمة حالياً. تحقق من الاتصال ثم أعد المحاولة.';
1046:   return 'تعذر إتمام العملية. راجع البيانات وحاول مرة أخرى.';
1047:  }
1048:  const fail=(label,error)=>{console.error(label,error);notify(label+': '+friendlyErrorMessage(error),true)};
1049:  const setBusy=(form,busy)=>{const b=form.querySelector('button[type="submit"],button:not([type])');if(b){b.disabled=busy;b.dataset.oldText??=b.textContent;b.textContent=busy?'جار التنفيذ…':b.dataset.oldText}};
1050:  let activeWorkspaceDialog=null,workspaceDialogPreviousFocus=null,workspaceDialogPreviousOverflow='';
1051:  function openWorkspaceDialog(id,focusId){
1052:   const modal=$(id);if(!modal)return false;
1053:   if(activeWorkspaceDialog&&activeWorkspaceDialog!==id)closeWorkspaceDialog(activeWorkspaceDialog,false);
1054:   if(activeWorkspaceDialog===id)return true;
1055:   workspaceDialogPreviousFocus=document.activeElement;workspaceDialogPreviousOverflow=document.body.style.overflow;
1056:   activeWorkspaceDialog=id;modal.classList.remove('hidden');modal.setAttribute('aria-hidden','false');document.body.style.overflow='hidden';
1057:   const target=focusId?$(focusId):modal.querySelector('button:not([disabled]),input:not([disabled]),select:not([disabled]),textarea:not([disabled])');
1058:   requestAnimationFrame(()=>{if(target&&!target.disabled)target.focus();else modal.focus();});
1059:   return true;
1060:  }
1061:  function closeWorkspaceDialog(id,restoreFocus=true){
1062:   if(activeWorkspaceDialog!==id)return;
1063:   const modal=$(id);if(modal){modal.classList.add('hidden');modal.setAttribute('aria-hidden','true');}
1064:   activeWorkspaceDialog=null;document.body.style.overflow=workspaceDialogPreviousOverflow;
1065:   const previous=workspaceDialogPreviousFocus;workspaceDialogPreviousFocus=null;
1066:   if(restoreFocus&&previous&&typeof previous.focus==='function')previous.focus();
1067:  }
1068:  document.addEventListener('keydown',event=>{
1069:   if(!activeWorkspaceDialog)return;
1070:   const modal=$(activeWorkspaceDialog);if(!modal)return;
1071:   if(event.key==='Escape'){event.preventDefault();closeWorkspaceDialog(activeWorkspaceDialog);return;}
1072:   if(event.key!=='Tab')return;
1073:   const candidates=[...modal.querySelectorAll('a[href],button:not([disabled]),input:not([disabled]),select:not([disabled]),textarea:not([disabled]),[tabindex]:not([tabindex="-1"])')].filter(el=>!el.closest('.hidden')&&el.getAttribute('aria-hidden')!=='true'&&el.getClientRects().length);
1074:   if(!candidates.length){event.preventDefault();modal.focus();return;}
1075:   const first=candidates[0],last=candidates[candidates.length-1];
1076:   if(event.shiftKey&&(document.activeElement===first||!modal.contains(document.activeElement))){event.preventDefault();last.focus();}
1077:   else if(!event.shiftKey&&document.activeElement===last){event.preventDefault();first.focus();}
1078:  });
1079:  async function isPlatformOwner(){
1080:   const {data,error}=await db.rpc('count_is_platform_owner');
1081:   if(error)throw error;
1082:   return data===true;
1083:  }
1084:  function showApp(){
1085:   $('loginView').classList.add('hidden');$('appView').classList.remove('hidden');
1086:   $('identity').textContent=(state.user?.email||'حساب CountFlow')+(state.platformOwner?' · مالك المنصة':state.projectRoleMode?' · صلاحيات المشروع':' · مدير العميل');
1087:   document.querySelectorAll('[data-owner-only]').forEach(el=>el.classList.toggle('hidden',!state.platformOwner));
1088:   $('projectClient').closest('.field').classList.toggle('hidden',!state.platformOwner);
1089:   applyPermissionVisibility();
1090:  }
1091:  function showLogin(message=''){ $('appView').classList.add('hidden');$('loginView').classList.remove('hidden');$('loginError').textContent=message; }
1092:  function applyProjectRoleNavigation(){
1093:   if(!state.projectRoleMode||state.platformOwner)return;
1094:   const a=[...(state.projectModeAccess?.values?.()||[])],hasOperationScope=a.some(x=>x.operationRead||x.operationManage),monitorOnly=a.some(x=>x.controlRead)&&!hasOperationScope,ops=hasOperationScope||monitorOnly,team=a.some(x=>x.teamRead||x.teamManage);
1095:   document.querySelectorAll('.nav[data-tab]').forEach(b=>{const ok=b.dataset.tab==='operations'?ops:b.dataset.tab==='members'?team:false;b.classList.toggle('hidden',!ok);b.disabled=!ok;});
1096:   const operationsNav=document.querySelector('.nav[data-tab="operations"]'),operationsLabel=monitorOnly?'المراقبة اللحظية':'إدارة العمليات';
1097:   if(operationsNav){const labelNode=[...operationsNav.childNodes].reverse().find(node=>node.nodeType===3&&String(node.textContent||'').trim());if(labelNode)labelNode.textContent=operationsLabel;else operationsNav.append(document.createTextNode(operationsLabel));operationsNav.setAttribute('aria-label',operationsLabel);}
1098:   const operationsSection=$('tab-operations'),operationsHeading=operationsSection?.querySelector('.headrow h2'),operationsDescription=operationsSection?.querySelector('.headrow .hint');
1099:   if(operationsHeading)operationsHeading.textContent=operationsLabel;
1100:   if(operationsDescription)operationsDescription.textContent=monitorOnly?'عرض المهام وحالة الجرد ونتائج المتابعة للقراءة فقط. لا تتضمن هذه الشاشة إدارة الفريق أو تعديل العمليات.':'كل صف يمثل مهمة جرد مرتبطة بعميل وفرع. افتح المهمة لمتابعة التنفيذ والفريق والنتائج.';
1101:   $('rolesNav')?.classList.add('hidden');
1102:   $('supervisorAppLink')?.classList.toggle('hidden',!state.allowedApplicationCodes.has('app.supervisor.access'));
1103:   $('counterAppLink')?.classList.toggle('hidden',!state.allowedApplicationCodes.has('app.counter.access'));
1104:   $('monitoringAppLink')?.classList.toggle('hidden',!state.allowedApplicationCodes.has('app.monitoring.access'));
1105:   if(ops)activateTab('operations');else if(team)activateTab('members');
1106:  }
1107:  function memberCreationProjects(){const rows=state.projects||[];return state.platformOwner?rows:rows.filter(project=>state.memberManageProjects?.has(project.id));}
1108:  function applyPermissionVisibility(){
1109:   const id=state.project?.id,canManageAnyTeam=Boolean(state.platformOwner||memberCreationProjects().length>0);
1110:   $('memberCreateOpen')?.classList.toggle('hidden',!canManageAnyTeam);
1111:   const canManageRoles=Boolean(state.platformOwner||(!state.projectRoleMode&&state.canManageRoles));
1112:   $('rolesNav')?.classList.toggle('hidden',!canManageRoles);
1113:   if(state.projectRoleMode&&!state.platformOwner){
1114:    $('newOperationButton')?.classList.toggle('hidden',!Boolean(id&&state.operationManageProjects?.has(id)));
1115:    $('overviewNewOperation')?.classList.toggle('hidden',!Boolean(id&&state.operationManageProjects?.has(id)));
1116:   }
1117:  }
1118:  const TAB_PRIMARY_FOR_VIEW=Object.freeze({
1119:    overview:'overview',audit:'overview',license:'overview',
1120:    clients:'clients',
1121:    operations:'operations',
1122:    products:'products',
1123:    members:'members',
1124:    roles:'roles'
1125:   });
1126:   function activateTab(tab){
1127:    const requested=String(tab||'overview'),view=requested==='teams'?'members':requested,primary=TAB_PRIMARY_FOR_VIEW[view]||view;
1128:    document.querySelectorAll('.nav[data-tab]').forEach(button=>{
1129:     const active=button.dataset.tab===primary;
1130:     button.classList.toggle('active',active);
1131:     if(active)button.setAttribute('aria-current','page');else button.removeAttribute('aria-current');
1132:    });
1133:    document.querySelectorAll('.nav-sub[data-subtab]').forEach(button=>{
1134:     const active=button.dataset.subtab===view;
1135:     button.classList.toggle('active',active);
1136:     if(active)button.setAttribute('aria-current','page');else button.removeAttribute('aria-current');
1137:    });
1138:    document.querySelectorAll('.section').forEach(section=>section.classList.toggle('active',section.id==='tab-'+view));
1139:   }
1140:  function projectWorkflowFlags(projectId){
1141:   if(state.platformOwner)return {operationRead:true,operationManage:true,teamRead:true,teamManage:true,locationRead:true,locationManage:true,controlRead:true,reconciliationRead:true,reconciliationApprove:true,alertsManage:true,deviceManage:true};
1142:   return state.projectModeAccess?.get(projectId)||{};
1143:  }
1144:  function hasProjectPermission(projectId,permissionCode){
1145:   if(state.platformOwner)return true;
1146:   const flags=projectWorkflowFlags(projectId);
1147:   const key=({
1148:    'operation.read':'operationRead','operation.manage':'operationManage',
1149:    'team.read':'teamRead','team.manage':'teamManage',
1150:    'location.read':'locationRead','location.manage':'locationManage',
1151:    'control.read':'controlRead','reconciliation.read':'reconciliationRead',
1152:    'reconciliation.approve':'reconciliationApprove','alerts.manage':'alertsManage',
1153:    'device.manage':'deviceManage'
1154:   })[permissionCode];
1155:   return Boolean(key&&flags[key]===true);
1156:  }
1157:  async function loadProjectWorkflowPermissions(){
1158:   const projects=state.projects||[];
1159:   let rows=[];
1160:   if(state.platformOwner){
1161:    rows=projects.map(project=>({project_id:project.id,operation_read:true,operation_manage:true,team_read:true,team_manage:true,location_read:true,location_manage:true,control_read:true,reconciliation_read:true,reconciliation_approve:true,alerts_manage:true,device_manage:true}));
1162:   }else if(projects.length){
1163:    const {data,error}=await db.rpc('count_my_project_workflow_permissions');
1164:    if(error)throw error;
1165:    const allowedIds=new Set(projects.map(project=>project.id));
1166:    rows=(data||[]).filter(row=>allowedIds.has(row.project_id));
1167:   }
1168:   state.projectModeAccess=new Map(rows.map(row=>[row.project_id,{
1169:    operationRead:row.operation_read===true,operationManage:row.operation_manage===true,
1170:    teamRead:row.team_read===true,teamManage:row.team_manage===true,
1171:    locationRead:row.location_read===true,locationManage:row.location_manage===true,
1172:    controlRead:row.control_read===true,reconciliationRead:row.reconciliation_read===true,
1173:    reconciliationApprove:row.reconciliation_approve===true,alertsManage:row.alerts_manage===true,
1174:    deviceManage:row.device_manage===true
1175:   }]));
1176:   state.memberManageProjects=new Set(projects.filter(project=>hasProjectPermission(project.id,'team.manage')).map(project=>project.id));
1177:   state.operationManageProjects=new Set(projects.filter(project=>hasProjectPermission(project.id,'operation.manage')).map(project=>project.id));
1178:   applyProjectRoleNavigation();
1179:   applyPermissionVisibility();
1180:  }
1181:  async function loadProjects(){
1182:   return withTableSkeletons([['projectList',4,4]],async()=>{
1183:    let rows=[];if(state.projectRoleMode){rows=(state.projectAdminMemberships||[]).map(m=>({id:m.project_id,client_id:m.client_id,name:m.project_name,code:m.project_code,status:'active'}));}else{let offset=0,pageSize=500;while(true){const {data,error}=await db.from('count_projects').select('id,client_id,name,code,status,created_at,updated_at').order('created_at',{ascending:false}).range(offset,offset+pageSize-1);if(error)throw error;const page=data||[];rows.push(...page);if(page.length<pageSize)break;offset+=pageSize;}}state.projects=rows;await loadProjectWorkflowPermissions();
1184:    if($('memberProjectFilter')){const keepProjectFilter=$('memberProjectFilter').value;$('memberProjectFilter').innerHTML='<option value="">كل ملفات التكليف</option>'+(state.platformOwner?'<option value="__unlinked__">غير مرتبط بأي تكليف</option>':'')+rows.map(p=>'<option value="'+esc(p.id)+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');if(rows.some(p=>p.id===keepProjectFilter)||keepProjectFilter==='__unlinked__')$('memberProjectFilter').value=keepProjectFilter;}
1185:    if($('overviewProjectFilter')){const keepOverviewFilter=$('overviewProjectFilter').value;$('overviewProjectFilter').innerHTML='<option value="">جميع العملاء وملفات التكليف</option>'+rows.map(p=>'<option value="'+esc(p.id)+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');if(rows.some(p=>p.id===keepOverviewFilter))$('overviewProjectFilter').value=keepOverviewFilter;}
1186:    $('projectPicker').innerHTML=state.projects.map(p=>'<option value="'+p.id+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');
1187:    $('projectList').innerHTML=state.projects.length?'<div class="tablewrap"><table><thead><tr><th>التكليف</th><th>الكود</th><th>الحالة</th><th>تاريخ الإنشاء</th></tr></thead><tbody>'+state.projects.map(p=>'<tr><td>'+esc(p.name)+'</td><td>'+esc(p.code)+'</td><td>'+statusPill(p.status)+'</td><td>'+date(p.created_at)+'</td></tr>').join('')+'</tbody></table></div>':'<div class="empty">لا توجد تكليفات مرتبطة بهذا الحساب. سجّل تكليفاً من النموذج.</div>';
1188:    $('kProjects').textContent=state.projects.length;
1189:    if(!state.projects.length){state.project=null;state.memberManageProjects=new Set();state.operationManageProjects=new Set();$('projectPicker').innerHTML='<option value="">لا توجد جهة</option>';clearProjectViews();state.allMembers=[];state.allSessions=[];await loadGlobalOperations();renderRoles();applyPermissionVisibility();subscribeGlobalRealtime();return;}
1190:    const keep=state.project&&state.projects.some(p=>p.id===state.project.id)?state.project.id:state.projects[0].id;
1191:    $('projectPicker').value=keep;state.project=state.projects.find(p=>p.id===keep);await loadProjectData();await loadGlobalOperations();subscribeGlobalRealtime();
1192:   });
1193:  }
1194: 
1195:  function clearProjectViews(){state.products=[];state.productTotal=0;state.productQuery='';state.productScrollTop=0;state.members=[];state.locations=[];state.sessions=[];state.productPage=1;state.productImportRows=[];state.productImportRowCount=0;state.productImportMapping={};state.productImportMappingId=null;if($('productImportHistory'))$('productImportHistory').innerHTML='<div class="empty">اختر تكليفاً لعرض سجل الاستيراد.</div>';if($('productImportDetails'))$('productImportDetails').innerHTML='';['kProducts','kMembers','kSessions'].forEach(id=>$(id).textContent='0');['itemsTable','memberTable','locationTable','sessionTable','auditTable','recentSessions'].forEach(id=>$(id).innerHTML='<div class="empty">سجّل أو اختر تكليفاً لعرض البيانات.</div>');$('projectSummary').textContent='لا يوجد تكليف محدد.';}
1196: function statusName(s){const key=String(s||'').toLowerCase(),labels={active:'قيد التنفيذ',ready:'جاهز',completed:'مكتمل',paused:'متوقف مؤقتاً',review:'قيد المراجعة',planned:'مخطط',draft:'مسودة',closed:'مغلق',archived:'مؤرشف',cancelled:'ملغى',removed:'موقوف',open:'مفتوح',acknowledged:'تم الاطلاع',resolved:'تم الحل',dismissed:'مستبعد',committed:'تم الاعتماد',committing:'قيد الاعتماد',failed:'لم يكتمل',processing:'جارٍ الفحص',staged:'قيد الفحص',pending:'بانتظار الاعتماد',assigned:'مسند',in_progress:'قيد التنفيذ',online:'متصل',idle:'غير نشط',offline:'غير متصل',revoked:'موقوف',waived:'تم التجاوز بتوثيق',critical:'حرج',high:'مرتفع',medium:'متوسط',low:'منخفض',info:'معلومات',computed:'تم الاحتساب',approved:'معتمد',matched:'متطابق',variance:'يوجد فرق',uncounted:'غير معدود',unexpected:'غير متوقع',no_baseline:'لا يوجد رصيد متوقع',not_started:'لم يبدأ العد',complete:'مكتمل','نشط':'نشط','موقوف':'موقوف'};return labels[key]||'غير محدد';}
1197:   function locationTypeName(s){return ({site:'موقع',store:'متجر',warehouse:'مستودع',department:'قسم',zone:'منطقة',aisle:'ممر',shelf:'رف',bin:'خانة',role:'موقع مخصص',branch:'فرع',other:'موقع آخر'})[String(s||'').toLowerCase()]||'موقع مخصص';}
1198:   function statusPill(s){const key=String(s||'').toLowerCase(),cls=['active','ready','completed','committed','resolved','online','approved','matched','نشط'].includes(key)?'ok':['paused','review','planned','draft','pending','committing','open','processing','staged','assigned','in_progress','idle','critical','high','medium','computed','variance'].includes(key)?'warn':['closed','archived','cancelled','removed','failed','dismissed','revoked','offline','low','uncounted','unexpected','موقوف'].includes(key)?'off':'';return '<span class="pill '+cls+'">'+esc(statusName(key))+'</span>';}
1199:   function alertTypeLabel(s){return ({quantity_spike:'ارتفاع غير معتاد في الكمية',duplicate_scan:'تكرار المسح',recount_variance:'فرق في إعادة العد',coverage_gap:'موقع لم يكتمل عده',unknown_product:'صنف غير معروف',duplicate_count:'تكرار العد',unexpected_product:'صنف غير متوقع',missed_location:'موقع لم تتم تغطيته',device_queue_pending:'عمليات تنتظر المزامنة',excessive_quantity:'كمية غير معتادة',variance:'فرق في الجرد',critical_variance:'فرق كبير في الجرد'})[String(s||'').toLowerCase()]||'تنبيه تشغيلي';}
1200:   function exportScopeLabel(s){return s==='client_balance'?'تسليم رصيد العميل':'تقرير نتائج الجرد';}
1201:   function exportFormatLabel(s){return String(s||'').toLowerCase()==='csv'?'CSV':'Excel';}
1202:   function resultStatusLabel(s){return statusName(s);}
1203:  function date(v){return v?new Date(v).toLocaleString('ar-EG'):'—';}
1204:  async function loadProjectLocations(projectId){
1205:   if(!projectId)return [];
1206:   const rows=[],pageSize=500;let offset=0;
1207:   while(true){
1208:    const {data,error}=await db.from('count_locations').select('id,project_id,parent_id,location_type,code,name,sort_order,created_at').eq('project_id',projectId).order('sort_order',{ascending:true}).order('created_at',{ascending:true}).order('id',{ascending:true}).range(offset,offset+pageSize-1);
1209:    if(error)throw new Error('تعذر تحميل فروع ومواقع العميل: '+error.message);
1210:    const page=data||[];rows.push(...page);
1211:    if(page.length<pageSize)break;
1212:    offset+=pageSize;
1213:   }
1214:   return rows;
1215:  }
1216:  async function loadProjectData(){
1217:   if(!state.project){clearProjectViews();return;}
1218:   return withTableSkeletons([['memberTable',5,6],['locationTable',5,4],['sessionTable',5,6]],async()=>{
1219:    const pid=state.project.id;
1220:    const [members,locations,sessions]=await Promise.all([
1221:     db.from('count_members').select('id,user_id,display_name,username,role,role_id,status,last_seen_at,created_at').eq('project_id',pid).order('created_at',{ascending:false}).limit(500),
1222:     loadProjectLocations(pid),
1223:     db.from('count_sessions').select('id,project_id,name,status,supervisor_member_id,started_at,closed_at,created_at,updated_at,sync_barrier_version,queue_barrier_action,queue_barrier_run_id,queue_barrier_requested_at').eq('project_id',pid).order('created_at',{ascending:false}).limit(200)
1224:    ]);
1225:    for(const [label,res] of [['الأعضاء',members],['الجلسات',sessions]])if(res.error)throw new Error(label+': '+res.error.message);
1226:    state.products=[];state.productTotal=0;state.members=members.data||[];state.locations=locations;state.sessions=sessions.data||[];
1227:    state.productPage=1;state.productQuery=$('catalogSearch').value.trim();state.productScrollTop=0;
1228:    renderProject();
1229:    await Promise.all([loadProductsPage(1,state.productQuery),loadAudit(),loadProductImportHistory()]);
1230:    if(state.workflowSessionId&&state.sessions.some(x=>x.id===state.workflowSessionId))await loadSessionWorkflow(state.workflowSessionId);
1231:   });
1232:  }
1233: 
1234:  function renderProductImportSessions(){
1235:   const select=$('productImportSession');if(!select)return;
1236:   const keep=select.value;
1237:   const eligible=(state.sessions||[]).filter(s=>['planned','active','paused','review'].includes(s.status));
1238:   select.innerHTML='<option value="">بيانات الأصناف فقط</option>'+eligible.map(s=>'<option value="'+s.id+'">'+esc(s.name)+' · '+esc(statusName(s.status))+'</option>').join('');
1239:   if(eligible.some(s=>s.id===keep))select.value=keep;
1240:  }
1241:  function renderProject(){
1242:   const p=state.project;$('projectSummary').innerHTML='<b>'+esc(p.name)+'</b><p class="muted">الكود: '+esc(p.code)+'</p><p>الحالة: '+statusPill(p.status)+'</p><p class="hint">تم الإنشاء '+date(p.created_at)+'</p>';
1243:   $('kProducts').textContent=state.productTotal;$('kMembers').textContent=state.members.filter(x=>x.status==='active').length;$('kSessions').textContent=state.sessions.length;
1244:   $('productCount').textContent=state.productTotal+' صنف';renderProductImportSessions();renderProducts();renderMembers();renderRoles();renderLocations();renderSessions();renderRecent();
1245:  }
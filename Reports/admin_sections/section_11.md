# Section 11: Operation Supervisor/Team Assignment and KPIs

**Line Range:** Lines 3001 to 3300 (Total: 300 lines)
**Purpose:** Implements operation supervisor assignment, team and member assignment, operation metrics, and team KPI modal behavior.
**Contents:**
- Supervisor assignment handlers: `saveOperationSupervisor`, `operationAssignSupervisor`, and `operationClearSupervisor`.
- Counter/team assignment handlers: `operationAssignTeam` and `operationAssignMember`.
- Operation metrics and team KPI modal handlers: `loadOperationMetrics`, `openOperationTeamKpiModal`, and `closeOperationTeamKpiModal`.

---

## Verbatim Code

```text
3001 |  const snapshotCounts=new Map();
3002 |  (snapshotResult.data||[]).forEach(x=>snapshotCounts.set(x.session_team_id,(snapshotCounts.get(x.session_team_id)||0)+1));
3003 |  assignments.sort((a,b)=>String(b.assigned_at||'').localeCompare(String(a.assigned_at||'')));
3004 |  const map=Object.fromEntries(members.map(x=>[x.id,x])),used=new Set(assignments.map(x=>x.member_id));
3005 |  const canManage=Boolean(state.memberManageProjects?.has(s.project_id));
3006 |  const canSetSupervisor=canSetOperationSupervisor(s.project_id);
3007 |  const supervisorCandidates=(state.allMembers||[]).filter(m=>m.project_id===s.project_id&&memberCanSupervise(m));
3008 |  $('operationAddSupervisor').innerHTML='<option value="">لا يوجد مشرف محدد</option>'+supervisorCandidates.map(m=>'<option value="'+esc(m.id)+'">'+esc(m.display_name||m.username||'مشرف')+' · '+esc(m.username||'')+'</option>').join('');
3009 |  $('operationAddSupervisor').value=supervisorCandidates.some(m=>m.id===s.supervisor_member_id)?s.supervisor_member_id:'';
3010 |  $('operationAddSupervisor').disabled=!canSetSupervisor||!['planned','active','paused','review'].includes(s.status);
3011 |  $('operationAssignSupervisor').disabled=!canSetSupervisor||!['planned','active','paused','review'].includes(s.status);
3012 |  $('operationClearSupervisor').disabled=!canSetSupervisor||!s.supervisor_member_id||!['planned','active','paused','review'].includes(s.status);
3013 |  const currentSupervisor=supervisorCandidates.find(m=>m.id===s.supervisor_member_id);
3014 |  $('operationSupervisorStatus').textContent=currentSupervisor
3015 |    ?'المشرف الحالي: '+(currentSupervisor.display_name||currentSupervisor.username||'مشرف')
3016 |    :(s.supervisor_member_id?'المشرف الحالي غير موجود ضمن العضويات النشطة.':'لا يوجد مشرف محدد لهذه العملية.');
3017 |  $('operationAddMember').innerHTML='<option value="">اختر مستخدماً متاحاً</option>'+members.filter(m=>memberCanCount(m)&&!used.has(m.id)).map(m=>'<option value="'+esc(m.id)+'">'+esc(m.display_name)+' · '+esc(m.username)+' · '+esc(roleName(m.role,m.role_id))+'</option>').join('');
3018 |  $('operationAddMember').disabled=!canManage||!['planned','active','paused','review'].includes(s.status);
3019 |  $('operationAssignMember').disabled=!canManage||!['planned','active','paused','review'].includes(s.status);
3020 |  $('operationTeamCount').textContent=used.size.toLocaleString('ar-EG');
3021 |  const teams=teamResult.data||[];
3022 |  const activeLinks=(links.data||[]).filter(x=>x.status==='active');
3023 |  const assignedTeamIds=new Set(activeLinks.map(x=>x.team_id));
3024 |  $('operationAddTeam').innerHTML='<option value="">اختر فريقاً</option>'+teams.filter(t=>t.status==='active'&&!assignedTeamIds.has(t.team_id)).map(t=>'<option value="'+esc(t.team_id)+'">'+esc(t.team_name)+' · '+esc(t.team_code)+' · '+Number(t.active_members||0)+' عضو</option>').join('');
3025 |  $('operationAddTeam').disabled=!canManage||!['planned','active','paused','review'].includes(s.status);
3026 |  $('operationAssignTeam').disabled=!canManage||!['planned','active','paused','review'].includes(s.status);
3027 |  $('operationTeamAssignments').innerHTML=(links.data||[]).length?'<table><thead><tr><th>الفريق</th><th>أعضاء لقطة الإسناد</th><th>عمليات نشطة للفريق</th><th>حالة الإسناد</th><th>تاريخ الإسناد</th><th>الإجراء</th></tr></thead><tbody>'+(links.data||[]).map(link=>{
3028 |   const t=teams.find(x=>x.team_id===link.team_id)||{};
3029 |   const action=canManage&&link.status==='active'&&['planned','active','paused','review'].includes(s.status)?'<button type="button" class="danger" data-unassign-operation-team="'+esc(link.team_id)+'">فصل الفريق</button>':'—';
3030 |   return '<tr><td><b>'+esc(t.team_name||link.team_id)+'</b><span class="sub">'+esc(t.team_code||'')+'</span></td><td>'+Number(snapshotCounts.get(link.id)||0)+'</td><td>'+Number(t.active_operations||0)+'</td><td>'+statusPill(link.status==='active'?'active':'paused')+' <small>'+esc(link.status==='active'?'مسند':'مفصول')+'</small></td><td>'+date(link.created_at)+'</td><td>'+action+'</td></tr>';
3031 |  }).join('')+'</tbody></table>':'<div class="empty">لا توجد فرق مسندة لهذه العملية.</div>';
3032 |  $('operationTeamAssignments').querySelectorAll('[data-unassign-operation-team]').forEach(btn=>btn.onclick=async()=>{
3033 |   if(!await confirmAction('فصل الفريق عن هذه العملية؟ سيظل سجل العد محفوظاً، ولن يُحذف الفريق أو أعضاؤه.',{title:'فصل فريق عن العملية',confirmText:'فصل الفريق'}))return;
3034 |   try{const {error}=await db.rpc('count_team_unassign_from_session',{p_team_id:btn.dataset.unassignOperationTeam,p_session_id:s.id});if(error)throw error;notify('تم فصل الفريق وحفظ سجل العملية.');await loadOperationTeam();await loadGlobalOperations();}
3035 |   catch(e){fail('تعذر فصل الفريق عن العملية',e);}
3036 |  });
3037 |  $('operationTeamList').innerHTML=assignments.length?'<table><thead><tr><th>المستخدم</th><th>الدور</th><th>نطاق الإسناد</th><th>الحالة</th><th>تاريخ الإسناد</th><th>إجراء</th></tr></thead><tbody>'+assignments.map(a=>{const m=map[a.member_id]||{},loc=state.locations.find(x=>x.id===a.location_id);const action=canManage&&a.status!=='done'?'<button type="button" class="danger" data-remove-operation-member="'+esc(a.member_id)+'">إزالة من العملية</button>':'—';return '<tr><td><b>'+esc(m.display_name||'عضو')+'</b><span class="sub">'+esc(m.username||'')+'</span></td><td>'+esc(roleName(m.role,m.role_id))+'</td><td>'+esc(loc?.name||'كل المواقع')+'</td><td>'+statusPill(a.status)+'</td><td>'+date(a.assigned_at)+'</td><td>'+action+'</td></tr>';}).join('')+'</tbody></table>':'<div class="empty">لم يتم إسناد أفراد لهذه العملية بعد.</div>';
3038 |  $('operationTeamList').querySelectorAll('[data-remove-operation-member]').forEach(b=>b.onclick=async()=>{
3039 |   const current=state.selectedSession;if(!current||!['planned','active','paused','review'].includes(current.status))return notify('العملية غير قابلة لتعديل الفريق في حالتها الحالية.',true);
3040 |   if(!await confirmAction('إخراج المستخدم من هذه العملية فقط؟ سيبقى حسابه وعضويته وسجل العد السابق محفوظاً.',{title:'إخراج عضو من العملية',confirmText:'إخراج من العملية'}))return;
3041 |   const {error}=await db.rpc('count_remove_member_from_session',{p_session_id:current.id,p_member_id:b.dataset.removeOperationMember});
3042 |   if(error)return fail('تعذر إخراج المستخدم',error);
3043 |   notify('تم إخراج المستخدم من هذه العملية فقط.');await loadOperationTeam();await loadGlobalOperations();
3044 |  });
3045 | }
3046 | async function saveOperationSupervisor(supervisorMemberId){
3047 |  const s=state.selectedSession;
3048 |  if(!s||!canSetOperationSupervisor(s.project_id))return notify('لا تملك صلاحية تعيين مشرف لهذه العملية.',true);
3049 |  if(!['planned','active','paused','review'].includes(s.status))return notify('لا يمكن تغيير تكليف المشرف بعد إغلاق العملية.',true);
3050 |  if(supervisorMemberId&&!((state.allMembers||[]).some(m=>m.id===supervisorMemberId&&m.project_id===s.project_id&&memberCanSupervise(m))))
3051 |   return notify('المستخدم المحدد ليس عضوية مشرف نشطة وصالحة لهذا التكليف.',true);
3052 |  const action=supervisorMemberId?'تعيين هذا المشرف للعملية؟':'إلغاء تكليف المشرف عن هذه العملية؟';
3053 |  if(!await confirmAction(action,{title:'تكليف مشرف العملية',confirmText:'تأكيد'}))return;
3054 |  try{
3055 |   const {data,error}=await db.rpc('count_set_session_supervisor',{p_session_id:s.id,p_supervisor_member_id:supervisorMemberId||null});
3056 |   if(error)throw error;
3057 |   s.supervisor_member_id=supervisorMemberId||null;
3058 |   const globalSession=(state.allSessions||[]).find(x=>x.id===s.id);if(globalSession)globalSession.supervisor_member_id=s.supervisor_member_id;
3059 |   const projectSession=(state.sessions||[]).find(x=>x.id===s.id);if(projectSession)projectSession.supervisor_member_id=s.supervisor_member_id;
3060 |   notify(supervisorMemberId?'تم تعيين مشرف العملية.':'تم إلغاء تكليف المشرف.');
3061 |   await loadOperationTeam();
3062 |   return data;
3063 |  }catch(error){fail('تعذر تحديث تكليف مشرف العملية',error);return null}
3064 | }
3065 | async function operationAssignSupervisor(){
3066 |  const supervisorMemberId=$('operationAddSupervisor').value||null;
3067 |  if(!supervisorMemberId)return notify('اختر مشرفاً أولاً أو استخدم إلغاء التكليف.',true);
3068 |  await saveOperationSupervisor(supervisorMemberId);
3069 | }
3070 | async function operationClearSupervisor(){
3071 |  if(!state.selectedSession?.supervisor_member_id)return notify('لا يوجد مشرف مرتبط بهذه العملية.');
3072 |  await saveOperationSupervisor(null);
3073 | }
3074 |
3075 | async function operationAssignTeam(){
3076 |  const s=state.selectedSession,teamId=$('operationAddTeam').value;
3077 |  if(!s||!teamId)return notify('اختر فريقاً نشطاً أولاً.',true);
3078 |  if(!state.memberManageProjects?.has(s.project_id))return notify('لا تملك صلاحية إسناد فرق لهذا الملف.',true);
3079 |  if(!['planned','active','paused','review'].includes(s.status))return notify('لا يمكن إسناد فرق إلى عملية مغلقة.',true);
3080 |  try{const {data,error}=await db.rpc('count_team_assign_to_session',{p_team_id:teamId,p_session_id:s.id});if(error)throw error;notify('تم إسناد الفريق ('+Number(data?.member_count||0)+' عضو) إلى العملية.');await loadOperationTeam();await loadGlobalOperations();}
3081 |  catch(e){fail('تعذر إسناد الفريق إلى العملية',e);}
3082 | }
3083 |
3084 | async function operationAssignMember(){
3085 |  const s=state.selectedSession,memberId=$('operationAddMember').value;
3086 |  if(!s||!memberId)return notify('اختر مستخدماً متاحاً أولاً.',true);
3087 |  if(!state.memberManageProjects?.has(s.project_id))return notify('لا تملك صلاحية إدارة فريق هذا المشروع.',true);
3088 |  if(!['planned','active','paused','review'].includes(s.status))return notify('لا يمكن إضافة أعضاء إلى عملية مكتملة أو ملغاة.',true);
3089 |  const {error}=await db.rpc('count_assign_member_to_session',{p_session_id:s.id,p_member_id:memberId});
3090 |  if(error)return fail('تعذر إضافة المستخدم للعملية',error);
3091 |  notify('تمت إضافة المستخدم إلى العملية.');await loadOperationTeam();await loadGlobalOperations();
3092 | }
3093 | async function loadOperationMetrics(){
3094 |  const s=state.selectedSession;if(!s)return;
3095 |  const [ec,pc,k]=await Promise.all([
3096 |   db.from('count_entries').select('id',{count:'exact',head:true}).eq('session_id',s.id),
3097 |   db.from('count_products').select('id',{count:'exact',head:true}).eq('project_id',s.project_id).eq('is_active',true),
3098 |   db.rpc('count_session_kpis',{p_session_id:s.id})
3099 |  ]);
3100 |  if(ec.error||pc.error||k.error)throw(ec.error||pc.error||k.error);
3101 |  $('operationEntryCount').textContent=ec.count||0;$('operationProductCount').textContent=pc.count||0;
3102 |  const kpi=Array.isArray(k.data)?(k.data[0]||{}):(k.data||{}),expected=Number(kpi.expected_positions||0),counted=Number(kpi.counted_positions||0),totalProducts=Number(kpi.total_products||pc.count||0),countedProducts=Number(kpi.counted_products||0);
3103 |  const coverage=totalProducts>0?Math.min(100,countedProducts/totalProducts*100):(expected>0?Math.min(100,counted/expected*100):null);
3104 |  $('operationCoverage').textContent=coverage==null?'—':coverage.toFixed(1)+'%';
3105 |  $('operationProgressLabel').textContent=totalProducts>0?countedProducts.toLocaleString('ar-EG')+' من '+totalProducts.toLocaleString('ar-EG')+' صنف':(expected>0?counted.toLocaleString('ar-EG')+' من '+expected.toLocaleString('ar-EG')+' موضع':'لا توجد قاعدة أصناف/أرصدة مرجعية بعد');
3106 |  $('operationProgressBar').style.width=(coverage==null?0:coverage)+'%';
3107 |  $('operationProgressCaption').textContent=coverage==null?'يظهر تقدم التغطية بعد تحميل الأصناف أو الأرصدة المرجعية.':(coverage.toFixed(1)+'% من أصناف المهمة لها نتائج عد مسجلة.');
3108 | }
3109 | async function openOperationTeamKpiModal(){
3110 |  const s=state.selectedSession;
3111 |  if(!s||!(state.platformOwner||state.memberManageProjects?.has(s.project_id)||state.operationManageProjects?.has(s.project_id)))return notify('لا تملك صلاحية عرض مؤشرات فريق هذه المهمة.',true);
3112 |  $('operationTeamKpiModal').classList.remove('hidden');
3113 |  await loadOperationMemberKpis();
3114 | }
3115 | function closeOperationTeamKpiModal(){
3116 |  if(!$('operationTeamKpiModal'))return;
3117 |  $('operationTeamKpiModal').classList.add('hidden');state.operationMemberKpisRequestToken++;
3118 | }
3119 | async function loadOperationMemberKpis(){
3120 |  const s=state.selectedSession;if(!s)return;
3121 |  const token=++state.operationMemberKpisRequestToken;
3122 |  $('operationTeamKpiTable').innerHTML='<div class="empty">جار تحميل مؤشرات أعضاء الفريق…</div>';
3123 |  const [members,kpi]=await Promise.all([
3124 |   db.rpc('count_operation_member_kpis',{p_session_id:s.id}),
3125 |   db.rpc('count_session_kpis',{p_session_id:s.id})
3126 |  ]);
3127 |  if(members.error||kpi.error)throw(members.error||kpi.error);
3128 |  if(token!==state.operationMemberKpisRequestToken||state.selectedSession?.id!==s.id)return;
3129 |  const rows=Array.isArray(members.data)?members.data:[],summary=Array.isArray(kpi.data)?(kpi.data[0]||{}):(kpi.data||{});
3130 |  const events=rows.reduce((sum,x)=>sum+Number(x.count_events||0),0);
3131 |  $('operationTeamKpiStats').innerHTML=[
3132 |   ['أعضاء لهم إسناد أو نشاط',rows.length],
3133 |   ['أحداث المسح',events.toLocaleString('ar-EG')],
3134 |   ['أصناف معدودة فريدة للمهمة',Number(summary.counted_products||0).toLocaleString('ar-EG')],
3135 |   ['أعضاء متصلون',Number(summary.online_members||0).toLocaleString('ar-EG')]
3136 |  ].map(([label,value])=>'<article class="stat"><small>'+label+'</small><strong>'+value+'</strong></article>').join('');
3137 |  $('operationTeamKpiTable').innerHTML=rows.length?'<table><thead><tr><th>عضو الفريق</th><th>الدور</th><th>حالة الإسناد</th><th>الأصناف الفريدة</th><th>عمليات المسح</th><th>المواقع</th><th>آخر نشاط</th></tr></thead><tbody>'+rows.map(x=>'<tr><td><b>'+esc(x.display_name)+'</b><span class="sub">'+esc(x.username||'')+'</span></td><td>'+esc(roleName(x.member_role))+'</td><td>'+statusPill(x.assignment_status)+'</td><td><strong>'+Number(x.counted_products||0).toLocaleString('ar-EG')+'</strong></td><td>'+Number(x.count_events||0).toLocaleString('ar-EG')+'</td><td>'+Number(x.counted_locations||0).toLocaleString('ar-EG')+'</td><td>'+date(x.last_counted_at)+'</td></tr>').join('')+'</tbody></table>':'<div class="empty">لم يُسند أعضاء إلى هذه المهمة أو لم يبدأ أي عضو تسجيل العد بعد.</div>';
3138 | }
3139 | function operationLocationContext(locationId,locationMap){
3140 |  const trail=[];let current=locationMap.get(locationId),guard=0;
3141 |  while(current&&guard++<12){trail.push(current);current=current.parent_id?locationMap.get(current.parent_id):null;}
3142 |  const department=trail.find(x=>x.location_type==='department');
3143 |  const shelf=trail.find(x=>['shelf','aisle','bin','rack','zone'].includes(x.location_type));
3144 |  return {department:department?.name||'—',shelf:shelf?.name||(trail[0]?.name||'—')};
3145 | }
3146 | async function loadOperationRecentEntries(){
3147 |  const s=state.selectedSession;if(!s)return;
3148 |  const token=++state.operationRecentRequestToken,columns='id,product_id,location_id,member_id,quantity,unit,scan_code,counted_at';
3149 |  const offset=state.operationEntryPage*state.operationEntryPageSize;
3150 |  $('operationRecentEntries').innerHTML='<div class="empty">جار تحميل أحدث عمليات المسح…</div>';
3151 |  $('operationEntryTable').innerHTML='<div class="empty">جار تحميل سجل الأصناف…</div>';
3152 |  const [recentResult,pageResult]=await Promise.all([
3153 |   db.from('count_entries').select(columns).eq('session_id',s.id).order('counted_at',{ascending:false}).limit(10),
3154 |   db.from('count_entries').select(columns,{count:'exact'}).eq('session_id',s.id).order('counted_at',{ascending:false}).range(offset,offset+state.operationEntryPageSize-1)
3155 |  ]);
3156 |  if(recentResult.error||pageResult.error)throw(recentResult.error||pageResult.error);
3157 |  if(token!==state.operationRecentRequestToken||state.selectedSession?.id!==s.id)return;
3158 |  const recentRows=recentResult.data||[],pageRows=pageResult.data||[],total=Number(pageResult.count||0);
3159 |  const pageCount=Math.max(1,Math.ceil(total/state.operationEntryPageSize));
3160 |  if(state.operationEntryPage>=pageCount&&state.operationEntryPage>0){state.operationEntryPage=pageCount-1;return loadOperationRecentEntries();}
3161 |  $('operationEntryPageLabel').textContent=total?('صفحة '+(state.operationEntryPage+1).toLocaleString('ar-EG')+' من '+pageCount.toLocaleString('ar-EG')+' · '+total.toLocaleString('ar-EG')+' سجل'):'لا توجد سجلات';
3162 |  $('operationEntriesPrev').disabled=state.operationEntryPage<=0;
3163 |  $('operationEntriesNext').disabled=state.operationEntryPage>=pageCount-1||total===0;
3164 |  const rows=[...new Map([...recentRows,...pageRows].map(x=>[x.id,x])).values()];
3165 |  if(!rows.length){
3166 |   $('operationRecentEntries').innerHTML='<div class="empty">لم تُسجل عمليات مسح لهذه المهمة بعد.</div>';
3167 |   $('operationEntryTable').innerHTML='<div class="empty">ستظهر الأصناف هنا بعد أول عملية عد.</div>';
3168 |   return;
3169 |  }
3170 |  const productIds=[...new Set(rows.map(x=>x.product_id).filter(Boolean))],memberIds=[...new Set(rows.map(x=>x.member_id).filter(Boolean))],locationIds=[...new Set(rows.map(x=>x.location_id).filter(Boolean))];
3171 |  const [products,members]=await Promise.all([
3172 |   productIds.length?db.from('count_products').select('id,name,sku,barcode').eq('project_id',s.project_id).in('id',productIds):Promise.resolve({data:[],error:null}),
3173 |   memberIds.length?db.from('count_members').select('id,display_name,username').eq('project_id',s.project_id).in('id',memberIds):Promise.resolve({data:[],error:null})
3174 |  ]);
3175 |  if(products.error||members.error)throw(products.error||members.error);
3176 |  const locationMap=new Map((state.locations||[]).map(x=>[x.id,x]));
3177 |  let pending=locationIds.filter(id=>!locationMap.has(id)),depth=0;
3178 |  while(pending.length&&depth++<12){
3179 |   const {data,error:locationError}=await db.from('count_locations').select('id,parent_id,location_type,name,code').eq('project_id',s.project_id).in('id',pending);
3180 |   if(locationError)throw locationError;
3181 |   const next=[];(data||[]).forEach(x=>{locationMap.set(x.id,x);if(x.parent_id&&!locationMap.has(x.parent_id))next.push(x.parent_id);});
3182 |   pending=[...new Set(next)];
3183 |  }
3184 |  const productMap=new Map((products.data||[]).map(x=>[x.id,x])),memberMap=new Map((members.data||[]).map(x=>[x.id,x]));
3185 |  if(token!==state.operationRecentRequestToken||state.selectedSession?.id!==s.id)return;
3186 |  const rowHtml=items=>items.map(x=>{
3187 |   const product=productMap.get(x.product_id)||{},member=memberMap.get(x.member_id)||{},loc=operationLocationContext(x.location_id,locationMap);
3188 |   return '<tr><td>'+esc(loc.department)+'</td><td>'+esc(loc.shelf)+'</td><td><b>'+esc(product.name||product.sku||'صنف غير معروف')+'</b></td><td>'+esc(x.scan_code||product.barcode||product.sku||'—')+'</td><td>'+esc(x.unit||'—')+'</td><td><strong>'+esc(x.quantity)+'</strong></td><td>'+esc(member.display_name||member.username||'—')+'</td><td>'+date(x.counted_at)+'</td></tr>';
3189 |  }).join('');
3190 |  const headers='<thead><tr><th>القسم</th><th>الرف / الموقع</th><th>الصنف</th><th>الباركود</th><th>الوحدة</th><th>الكمية</th><th>مسؤول الجرد</th><th>وقت المسح</th></tr></thead>';
3191 |  $('operationRecentEntries').innerHTML=recentRows.length?'<table>'+headers+'<tbody>'+rowHtml(recentRows)+'</tbody></table>':'<div class="empty">لم تُسجل عمليات مسح لهذه المهمة بعد.</div>';
3192 |  $('operationEntryTable').innerHTML=pageRows.length?'<table>'+headers+'<tbody>'+rowHtml(pageRows)+'</tbody></table>':'<div class="empty">لا توجد نتائج في هذه الصفحة.</div>';
3193 | }
3194 | async function loadOperationImportHistory(){
3195 |  const s=state.selectedSession;if(!s)return;
3196 |  const {data,error}=await db.from('count_import_batches').select('id,source_name,source_format,row_count,accepted_count,rejected_count,status,created_at,metadata').eq('session_id',s.id).order('created_at',{ascending:false}).limit(30);
3197 |  if(error){$('operationImportHistory').textContent='تعذر تحميل سجل الاستيراد. حاول تحديث الصفحة.';return;}
3198 |  $('operationImportHistory').innerHTML=(data||[]).length?'<table><thead><tr><th>الملف</th><th>الحالة</th><th>صفوف</th><th>مقبول</th><th>مرفوض</th><th>التاريخ</th><th>الإجراء</th></tr></thead><tbody>'+(data||[]).map(x=>{
3199 |   const canResume=x.status==='committing'&&x.metadata?.import_surface!=='countflow-admin';
3200 |   return '<tr><td>'+esc(x.source_name)+'</td><td>'+statusPill(x.status)+'</td><td>'+x.row_count+'</td><td>'+x.accepted_count+'</td><td>'+x.rejected_count+'</td><td>'+date(x.created_at)+'</td><td><div class="actions">'+(canResume?'<button type="button" class="primary" data-resume-operation-import="'+x.id+'">استكمال الاعتماد</button>':'')+'<button type="button" class="soft" data-operation-import-detail="'+x.id+'">تفاصيل النتائج</button></div></td></tr>';
3201 |  }).join('')+'</tbody></table>':'<div class="empty">لا توجد دفعات استيراد لهذه العملية.</div>';
3202 |  $('operationImportHistory').querySelectorAll('[data-operation-import-detail]').forEach(b=>b.onclick=()=>showProductImportDetails(b.dataset.operationImportDetail,'operationImportDetails'));
3203 |  $('operationImportHistory').querySelectorAll('[data-resume-operation-import]').forEach(b=>b.onclick=()=>resumeImportBatchFromHistory(b.dataset.resumeOperationImport,'operation',b));
3204 | }
3205 | function operationValue(row,aliases){const keys=Object.keys(row||{});for(const alias of aliases){const key=keys.find(k=>String(k).trim().toLowerCase()===alias.toLowerCase());if(key!==undefined)return row[key];}return '';}
3206 |  function normalizeOperationImportRow(row,rowNumber){
3207 |   let units=operationValue(row,['units','unit_options','الوحدات']);
3208 |   if(typeof units==='string'&&units.trim()){try{units=JSON.parse(units);}catch(_){units=[];}}
3209 |   if(!Array.isArray(units))units=[];
3210 |   const value=aliases=>String(operationValue(row,aliases)??'').trim();
3211 |   return {
3212 |    _row_number:Number(rowNumber)||2,_source_row:row,
3213 |    sku:value(['sku','item_code','code','كود الصنف'])||null,
3214 |    barcode:value(['barcode','bar_code','ean','upc','باركود'])||null,
3215 |    name:value(['name','product_name','item_name','اسم الصنف'])||null,
3216 |    category:value(['category','group','الفئة','التصنيف'])||null,
3217 |    base_unit:value(['base_unit','unit','uom','الوحدة','وحدة القياس'])||null,
3218 |    units,
3219 |    expected_qty:value(['expected_qty','expected_quantity','book_qty','الكمية الدفترية','الرصيد الدفتري']),
3220 |    location_code:value(['location_code','location','bin','shelf','الموقع','كود الموقع']),
3221 |    image_url:value(['image_url','image','photo','رابط الصورة'])||null
3222 |   };
3223 |  }
3224 |  async function streamOperationImportChunks(file,onChunk){
3225 |   const ext=(file.name.split('.').pop()||'').toLowerCase();
3226 |   if(ext==='xlsx'){
3227 |    let pending=[],count=0;
3228 |    const parsed=await streamXlsxProductRows(file,async row=>{
3229 |     count++;pending.push({row,rowNumber:Number(row.__countflowRowNumber)||count+1});
3230 |     if(pending.length>=1000){const chunk=pending;pending=[];await onChunk(chunk);}
3231 |    });
3232 |    if(pending.length)await onChunk(pending);
3233 |    if(parsed.count!==count)throw new Error('تغير عدد سجلات XLSX أثناء الاستيراد.');
3234 |    return {count,parseErrors:0};
3235 |   }
3236 |   if(ext==='csv'){
3237 |    if(!window.Papa)throw new Error('مكتبة قراءة CSV غير متاحة. أعد تحميل الصفحة ثم حاول مرة أخرى.');
3238 |    return await new Promise((resolve,reject)=>{
3239 |     let pending=[],count=0,parseErrors=0,sourceRowNumber=2,chain=Promise.resolve(),settled=false;
3240 |     const failParse=error=>{if(settled)return;settled=true;reject(error);};
3241 |     Papa.parse(file,{header:true,skipEmptyLines:false,dynamicTyping:false,transformHeader:x=>String(x||'').trim(),
3242 |      step:(result,parser)=>{
3243 |       const currentSourceRow=sourceRowNumber++;
3244 |       if(result.errors?.length){parseErrors+=result.errors.length;return;}
3245 |       const row=result.data||{};
3246 |       if(!Object.keys(row).some(k=>String(row[k]??'').trim()!==''))return;
3247 |       count++;pending.push({row,rowNumber:currentSourceRow});
3248 |       if(pending.length>=1000){
3249 |        parser.pause();const chunk=pending;pending=[];
3250 |        chain=chain.then(()=>onChunk(chunk)).then(()=>{if(!settled)parser.resume();}).catch(error=>{parser.abort();failParse(error);});
3251 |       }
3252 |      },
3253 |      complete:()=>{
3254 |       if(settled)return;
3255 |       chain.then(async()=>{
3256 |        if(pending.length)await onChunk(pending);
3257 |        if(!count)throw new Error('لم يتم العثور على صفوف بيانات صالحة في CSV.');
3258 |        settled=true;resolve({count,parseErrors});
3259 |       }).catch(failParse);
3260 |      },
3261 |      error:failParse
3262 |     });
3263 |    });
3264 |   }
3265 |   if(ext==='xls'){
3266 |    const parsed=await parseProductImportFile(file),rows=parsed.rows||[];
3267 |    if(!rows.length)throw new Error('لم يتم العثور على صفوف بيانات صالحة في XLS.');
3268 |    for(let offset=0;offset<rows.length;offset+=1000){
3269 |     const chunk=rows.slice(offset,offset+1000).map((row,index)=>({row,rowNumber:offset+index+2}));
3270 |     await onChunk(chunk);
3271 |    }
3272 |    return {count:rows.length,parseErrors:0};
3273 |   }
3274 |   throw new Error('امتداد الملف غير مدعوم. استخدم XLSX أو CSV أو XLS حتى 8MB.');
3275 |  }
3276 |  $('operationImportFile').addEventListener('change',()=>{
3277 |   state.operationImportRows=[];state.operationImportRowCount=0;
3278 |   $('operationImportPreview').textContent='';$('operationImportResult').textContent='';
3279 |   $('operationCommitImport').disabled=true;
3280 |  });
3281 |  function operationImportSampleSummary(row){
3282 |  const value=aliases=>String(operationValue(row,aliases)||'').trim();
3283 |  const name=value(['name','product_name','item_name','اسم الصنف']);
3284 |  const sku=value(['sku','item_code','code','كود الصنف']);
3285 |  const barcode=value(['barcode','bar_code','ean','upc','باركود']);
3286 |  const unit=value(['base_unit','unit','uom','الوحدة','وحدة القياس']);
3287 |  const quantity=value(['expected_qty','expected_quantity','book_qty','الكمية الدفترية','الرصيد الدفتري']);
3288 |  const location=value(['location_code','location','bin','shelf','الموقع','كود الموقع']);
3289 |  const parts=['الصنف: '+(name||'اسم غير متاح')];
3290 |  if(sku)parts.push('الكود: '+sku);
3291 |  if(barcode)parts.push('الباركود: '+barcode);
3292 |  if(unit)parts.push('الوحدة: '+unit);
3293 |  if(quantity)parts.push('الرصيد المرجعي: '+quantity);
3294 |  if(location)parts.push('الموقع: '+location);
3295 |  return parts.join(' · ');
3296 | }
3297 | $('operationPreviewImport').addEventListener('click',async()=>{
3298 |   const file=$('operationImportFile').files[0];if(!file)return notify('اختر ملف CSV أو Excel أولاً.',true);
3299 |   const button=$('operationPreviewImport');button.disabled=true;
3300 |   try{
```

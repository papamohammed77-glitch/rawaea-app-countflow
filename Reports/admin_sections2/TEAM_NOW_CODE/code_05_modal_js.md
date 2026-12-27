# Dashboard data loader — RPC call site and row sources — lines 2593-2601

```text
2593:     const teamProjectIds=platformOwner?ids:ids.filter(hasWorkflowPermission);
2594:     const memberProjectIds=projectRoleMode?teamProjectIds:ids;
2595:     const [memberRows,sessions,accountResult,teams,teamMembers]=await Promise.all([
2596:      (async()=>{if(!memberProjectIds.length)return [];const result=await db.rpc('count_project_member_directory_v2',{p_project_ids:memberProjectIds});if(result.error)throw result.error;return result.data||[];})(),
2597:      loadGlobalRows('count_sessions','id,project_id,name,status,supervisor_member_id,operation_type,operation_code,branch_location_id,site_location_id,planned_start_at,planned_end_at,schedule_timezone,priority,counting_mode,created_at,started_at,closed_at',ids,'created_at'),
2598:      accountRequest,
2599:      loadGlobalRows('count_teams','id,project_id,code,name,status,created_at',teamProjectIds,'created_at'),
2600:      loadGlobalRows('count_team_members','id,project_id,team_id,member_id,team_role,status,created_at,updated_at',teamProjectIds,'created_at')
2601:     ]);
```

# Modal open handler — lines 2903-2909

```text
2903:   $('overviewTeamDetails').onclick=async()=>{
2904:    const dialog=$('overviewTeamDetailsModal');dialog.classList.remove('hidden');dialog.setAttribute('aria-hidden','false');
2905:    $('overviewTeamDetailsContent').innerHTML='<div class="empty">جار تحميل تفاصيل الإسناد…</div>';
2906:    $('overviewTeamDetailsClose').focus();
2907:    try{await renderOverviewTeamDetails();}
2908:    catch(error){$('overviewTeamDetailsSummary').textContent='تعذر تحميل جميع علاقات الفريق والمهمة. لم تُعرض قراءة جزئية.';$('overviewTeamDetailsContent').innerHTML='<div class="cf-overview-empty" role="alert">تعذر قراءة علاقات الفرق وإسنادات المهام. أعد المحاولة بعد تحديث البيانات.</div>';console.error('[CountFlow Admin] overview assignment details failed',error);}
2909:   };
```

# Modal data loading, mapping, and rendering — lines 2915-2976

```text
2915:  async function renderOverviewTeamDetails(){
2916:   const summary=$('overviewTeamDetailsSummary'),content=$('overviewTeamDetailsContent');
2917:   if(!summary||!content)return;
2918:   const model=state.overviewTeamModel||getOverviewAssignmentModel();
2919:   if(!state.teamRosterScopeReady){summary.textContent='لا تتوفر صلاحية قراءة سجل الفرق لكل المشاريع ضمن النطاق الحالي؛ لم يتم استنتاج غياب الفرق من بيانات غير مقروءة.';content.innerHTML='<div class="cf-overview-empty">تعذر التحقق من سجل الفرق ضمن الصلاحيات الحالية.</div>';return;}
2920:   content.innerHTML='<div class="empty">جار تحميل روابط الفريق والمهمة من قاعدة البيانات…</div>';
2921:   const [sessionTeamLinks,sessionTeamMembers]=model.teamScopeProjectIds.length?await Promise.all([
2922:    loadGlobalRows('count_session_teams','id,project_id,session_id,team_id,status,created_at,removed_at',model.teamScopeProjectIds,'created_at'),
2923:    loadGlobalRows('count_session_team_members','id,project_id,session_team_id,member_id,assignment_id,assignment_origin,status,created_at,removed_at',model.teamScopeProjectIds,'created_at')
2924:   ]):[[],[]];
2925:   const sessionTeamById=new Map(sessionTeamLinks.map(link=>[link.id,link])),canonicalAssignmentById=new Map((model.allAssignments||[]).map(assignment=>[assignment.id,assignment]));
2926:   const snapshotByAssignmentId=new Map(),invalidSnapshotAssignmentIds=new Set(),invalidTeamLinkIds=new Set();let invalidTeamLinks=0,invalidTeamSnapshots=0;
2927:   for(const link of sessionTeamLinks){const team=model.teamById.get(link.team_id),session=model.sessionsById.get(link.session_id);if(link.status==='active'&&(!team||team.status!=='active'||team.project_id!==link.project_id||!session||session.project_id!==link.project_id||!['planned','active','paused','review'].includes(session.status))){invalidTeamLinks++;invalidTeamLinkIds.add(link.id);}}
2928:   for(const snapshot of sessionTeamMembers){
2929:    if(snapshot.status==='removed')continue;
2930:    const link=sessionTeamById.get(snapshot.session_team_id),team=link?model.teamById.get(link.team_id):null,assignment=snapshot.assignment_id?canonicalAssignmentById.get(snapshot.assignment_id):null,session=link?model.sessionsById.get(link.session_id):null;
2931:    const valid=Boolean(snapshot.assignment_id&&link&&link.status==='active'&&link.project_id===snapshot.project_id&&team&&team.status==='active'&&team.project_id===snapshot.project_id&&session&&session.id===link.session_id&&session.project_id===snapshot.project_id&&assignment&&assignment.project_id===snapshot.project_id&&assignment.member_id===snapshot.member_id&&assignment.session_id===link.session_id);
2932:    if(!valid){invalidTeamSnapshots++;if(snapshot.assignment_id)invalidSnapshotAssignmentIds.add(snapshot.assignment_id);continue;}
2933:    snapshotByAssignmentId.set(snapshot.assignment_id,{team,origin:snapshot.assignment_origin});
2934:   }
2935:   const priority={running:0,paused:1,planned:2,review:3,integrity:4,unassigned:5};
2936:   const statusLabels={running:'مهمة جارية',planned:'مهمة مخططة',paused:'مهمة متوقفة',review:'قيد المراجعة',integrity:'علاقة تحتاج مراجعة',unassigned:'بلا إسناد مفتوح'};
2937:   const rows=[...model.people.values()].map(person=>{
2938:    const tasks=person.assignments.map(row=>{
2939:     const source=snapshotByAssignmentId.get(row.assignment.id),origin=invalidSnapshotAssignmentIds.has(row.assignment.id)?'تعارض في ربط لقطة الفريق بالإسناد الأساسي — يحتاج مراجعة':source?.origin==='team_created'?'إسناد أنشأه الفريق: '+source.team.name:source?.origin==='preexisting'?'إسناد فردي سابق؛ الفريق ارتبط بالمهمة لاحقاً':'إسناد فردي';
2940:     return (statusLabels[row.bucket]||row.bucket)+': '+(row.session?.name||'مهمة غير معروفة')+' — '+origin;
2941:    });
2942:    const projectNames=[...new Set(person.memberships.map(member=>(state.projects||[]).find(item=>item.id===member.project_id)?.name||'مساحة غير مسماة'))];
2943:    return {...person,projectNames,teamNames:[...person.teams],tasksText:tasks.join('، ')||'لا يوجد إسناد مفتوح حالياً'};
2944:   }).sort((a,b)=>priority[a.status]-priority[b.status]||a.name.localeCompare(b.name,'ar'));
2945:   const x=model.counts,membership=model.membershipCounts,account=model.accountCounts,fmt=fmtOverviewNumber,projectName=id=>(state.projects||[]).find(project=>project.id===id)?.name||'مشروع خارج النطاق المعروض';
2946:   const metric=(label,value)=>'<article class="stat"><small>'+label+'</small><strong>'+fmt(value)+'</strong></article>';
2947:   const roleRows=Object.values(membership.byRole).sort((a,b)=>a.name.localeCompare(b.name,'ar'));
2948:   const roleHtml='<section class="cf-overview-population-section"><h4>عضويات المشاريع — تفصيل العدد الظاهر خارج النافذة</h4><p class="hint">كل صف هنا عضوية مستقلة، وليس شخصاً فريداً. قد يظهر الشخص نفسه في أكثر من مشروع. هذه الأرقام لا تعني أن جميع الأعضاء عدّادون.</p><div class="cf-role-stat-grid">'+metric('إجمالي العضويات',membership.total)+metric('عضويات نشطة',membership.active)+metric('أشخاص فريدون',membership.uniquePeople)+metric('عضويات غير نشطة',membership.paused+membership.removed+membership.other)+'</div><table class="cf-overview-team-table cf-overview-membership-role-table"><thead><tr><th>دور العضوية</th><th>كل العضويات</th><th>النشطة</th><th>أشخاص فريدون</th></tr></thead><tbody>'+(roleRows.length?roleRows.map(group=>'<tr><td>'+esc(group.name)+'</td><td>'+fmt(group.memberships)+'</td><td>'+fmt(group.active)+'</td><td>'+fmt(group.uniqueUsers)+'</td></tr>').join(''):'<tr><td colspan="4">لا توجد عضويات ضمن النطاق.</td></tr>')+'</tbody></table></section>';
2949:   const missingAccountPeople=new Map();
2950:   if(account.available)for(const member of model.membershipRows){
2951:    if(member.status!=='active'||!member.user_id||model.accountByUserId.has(member.user_id)||(state.platformOwner&&member.user_id===state.user?.id))continue;
2952:    if(!missingAccountPeople.has(member.user_id))missingAccountPeople.set(member.user_id,{name:member.display_name||member.username||'عضو دون اسم',memberships:[]});
2953:    const roleName=member.role_name||(state.roles||[]).find(role=>role.id===member.role_id)?.name||member.role||'دور غير محدد';
2954:    missingAccountPeople.get(member.user_id).memberships.push(projectName(member.project_id)+' — '+roleName);
2955:   }
2956:   const missingAccountRows=[...missingAccountPeople.values()];
2957:   const accountHtml=account.available
2958:    ?'<section class="cf-overview-population-section"><h4>دليل حسابات الموظفين — منفصل عن عضويات المشاريع</h4><p class="hint">هذا الدليل يضم الحسابات المُدارة، وليس كل هوية لها عضوية مشروع. عضويات مالك المنصة تُدار خارج دليل حسابات الموظفين؛ لذلك لا تُعدّ كسجل حساب مفقود.</p><div class="cf-role-stat-grid">'+metric('حسابات الدخول',account.total)+metric('حسابات نشطة',account.active)+metric('حسابات متوقفة',account.paused)+metric('بلا عضوية مشروع',account.withoutProjectMembership)+metric('أشخاص بلا سجل حساب',account.membersWithoutAccount)+metric('عضويات مالك المنصة خارج الدليل',account.platformOwnerMemberships)+'</div>'+
2959:     (missingAccountRows.length?'<table class="cf-overview-team-table cf-overview-missing-account-table"><thead><tr><th>عضو المشروع</th><th>العضويات النشطة المرتبطة به</th></tr></thead><tbody>'+missingAccountRows.map(person=>'<tr><td>'+esc(person.name)+'</td><td>'+esc(person.memberships.join('، '))+'</td></tr>').join('')+'</tbody></table>':'<p class="hint">كل أعضاء المشروع من غير مالك المنصة لديهم سجل في دليل حسابات الموظفين؛ عضويات مالك المنصة خارج هذا الدليل.</p>')+'</section>'
2960:    :'<section class="cf-overview-population-section"><h4>دليل حسابات الموظفين</h4><p class="hint">دليل حسابات الموظفين غير متاح ضمن صلاحيات هذه الجلسة؛ لم تُعرض أعداد افتراضية.</p></section>';
2961:   const activeTeamRows=[...model.teamById.values()].filter(team=>team.status==='active').map(team=>{
2962:    const roster=(model.teamMembers||[]).filter(row=>row.status==='active'&&row.team_id===team.id&&row.project_id===team.project_id).map(row=>model.eligibleMembershipById.get(row.member_id)).filter(Boolean);
2963:    const links=sessionTeamLinks.filter(link=>link.team_id===team.id&&link.project_id===team.project_id&&link.status==='active');
2964:    const taskNames=links.map(link=>invalidTeamLinkIds.has(link.id)?'رابط يحتاج مراجعة':model.sessionsById.get(link.session_id)?.name||'مهمة غير متاحة');return {team,roster,taskNames};
2965:   }).sort((a,b)=>a.team.name.localeCompare(b.team.name,'ar'));
2966:   const teamHtml='<section class="cf-overview-population-section"><h4>الفرق المسجلة والربط بالمهام</h4><p class="hint">عدد الفرق وعضويات العدّادين هنا هو نفس العدد المعروض في الملخص الخارجي. ربط الفريق بمهمة يظهر مستقلاً عن عضوية الفريق الدائمة.</p>'+(activeTeamRows.length?'<table class="cf-overview-team-table cf-overview-team-roster-table"><thead><tr><th>الفريق</th><th>المشروع</th><th>العدّادون المؤهلون في الفريق</th><th>مهام الفريق المرتبطة</th></tr></thead><tbody>'+activeTeamRows.map(item=>'<tr><td><b>'+esc(item.team.name)+'</b><span class="sub" dir="ltr">'+esc(item.team.code||'—')+'</span></td><td>'+esc(projectName(item.team.project_id))+'</td><td>'+fmt(item.roster.length)+(item.roster.length?'<span class="sub">'+item.roster.map(member=>esc(member.display_name||member.username||'عضو دون اسم')).join('، ')+'</span>':'<span class="sub">لا توجد عضوية عدّاد مؤهلة</span>')+'</td><td>'+esc(item.taskNames.join('، ')||'لا توجد مهمة مرتبطة')+'</td></tr>').join('')+'</tbody></table>':'<div class="cf-overview-empty">لا توجد فرق نشطة مسجلة في نطاق المشاريع الحالي.</div>')+'<p class="hint">روابط الفرق النشطة إلى المهام: '+fmt(sessionTeamLinks.filter(link=>link.status==='active').length)+' · لقطات أعضاء الفريق غير المسحوبة: '+fmt(sessionTeamMembers.filter(row=>row.status!=='removed').length)+'.</p></section>';
2967:   const counterHtml='<section class="cf-overview-population-section"><h4>العدّادون المؤهلون — نفس الأشخاص المحسوبين في الملخص</h4><p class="hint">يضم هذا الجدول الأشخاص الفريدين ذوي عضوية نشطة وصلاحية count.entry.create، بعد استبعاد المشرفين والمراقبين. يُحسب كل شخص مرة واحدة حسب أعلى حالة إسناد؛ وقد يكون له أكثر من إسناد محفوظ.</p>'+(rows.length?'<table class="cf-overview-team-table cf-overview-counter-table"><thead><tr><th>العدّاد</th><th>المشاريع</th><th>الفرق المسجل بها</th><th>الحالة المحسوبة</th><th>تفاصيل المهام المفتوحة</th></tr></thead><tbody>'+rows.map(person=>'<tr><td><b>'+esc(person.name)+'</b></td><td>'+esc(person.projectNames.join('، ')||'—')+'</td><td>'+esc(person.teamNames.join('، ')||'لا ينتمي إلى فريق مسجل')+'</td><td><span class="team-state '+person.status+'">'+statusLabels[person.status]+'</span></td><td>'+esc(person.tasksText)+'</td></tr>').join('')+'</tbody></table>':'<div class="cf-overview-empty">لا توجد عضويات عدّ مؤكدة الصلاحية ضمن نطاق صلاحياتك.</div>')+'</section>';
2968:   const assignmentRows=rows.flatMap(person=>person.assignments.map(row=>{
2969:    const source=snapshotByAssignmentId.get(row.assignment.id),sourceLabel=invalidSnapshotAssignmentIds.has(row.assignment.id)?'تعارض لقطة الفريق مع الإسناد الأساسي':source?.origin==='team_created'?'أنشأه الفريق: '+source.team.name:source?.origin==='preexisting'?'إسناد فردي سابق؛ رُبط الفريق لاحقاً':'إسناد فردي';return {person,row,sourceLabel};
2970:   }));
2971:   const assignmentHtml='<section class="cf-overview-population-section"><h4>سجل الإسنادات الفعلية — صف لكل إسناد محفوظ</h4><p class="hint">هذا الجدول يعدّ سجلات الإسناد، بينما الملخص الخارجي يعدّ الأشخاص الفريدين. لذلك قد يختلف عدد صفوفه عن عدد الأشخاص إذا كان للشخص أكثر من مهمة.</p>'+(assignmentRows.length?'<table class="cf-overview-team-table cf-overview-assignment-table"><thead><tr><th>العدّاد</th><th>المشروع</th><th>المهمة</th><th>حالة الإسناد</th><th>مصدر الإسناد</th></tr></thead><tbody>'+assignmentRows.map(item=>'<tr><td>'+esc(item.person.name)+'</td><td>'+esc(projectName(item.row.assignment.project_id))+'</td><td>'+esc(item.row.session?.name||'مهمة غير معروفة')+'</td><td>'+esc(statusLabels[item.row.bucket]||item.row.bucket)+'</td><td>'+esc(item.sourceLabel)+'</td></tr>').join('')+'</tbody></table>':'<div class="cf-overview-empty">لا توجد سجلات إسناد مفتوحة محفوظة في count_assignments.</div>')+'</section>';
2972:   summary.textContent='مطابقة الملخص الخارجي: '+fmt(x.eligible)+' عدّاد مؤهل · '+fmt(model.activeTeams)+' فريق نشط · '+fmt(model.activeCounterTeamMemberships)+' عضوية عدّاد في فريق · '+fmt(model.counterTeamPeople)+' عدّاد داخل الفرق · '+fmt(x.running)+' جارية · '+fmt(x.planned)+' مخططة · '+fmt(x.paused)+' متوقفة · '+fmt(x.review)+' قيد المراجعة · '+fmt(x.unassigned)+' بلا إسناد مفتوح. عضويات المشاريع: '+fmt(membership.total)+'؛ أشخاص فريدون: '+fmt(membership.uniquePeople)+'.';
2973:   if(model.unknownEligibilityMemberships)summary.textContent+=' تعذر التحقق من أهلية '+fmt(model.unknownEligibilityMemberships)+' عضوية.';
2974:   summary.textContent+=' روابط فرق غير صالحة: '+fmt(invalidTeamLinks)+' · لقطات أعضاء غير متطابقة: '+fmt(invalidTeamSnapshots)+'.';
2975:   content.innerHTML='<section class="cf-overview-population-section"><h4>مطابقة مؤشرات الفريق مع الملخص الخارجي</h4><div class="cf-role-stat-grid">'+metric('العدّادون المؤهلون',x.eligible)+metric('الفرق النشطة',model.activeTeams)+metric('عضويات العدّادين في الفرق',model.activeCounterTeamMemberships)+metric('عدّادون داخل فرق',model.counterTeamPeople)+metric('أشخاص لديهم مهمة جارية',x.running)+metric('أشخاص لديهم مهمة مخططة',x.planned)+metric('أشخاص بمهمة متوقفة',x.paused)+metric('أشخاص قيد المراجعة',x.review)+metric('بلا إسناد مفتوح',x.unassigned)+'</div><p class="hint">التوزيع حسب حالة الشخص وليس عدد المهام. إذا كان للشخص أكثر من إسناد، يظهر كل سجل في جدول «سجل الإسنادات الفعلية» أدناه، بينما يُحسب الشخص مرة واحدة في الملخص.</p></section>'+roleHtml+accountHtml+teamHtml+counterHtml+assignmentHtml+'<section class="cf-overview-population-section"><h4>سلامة العلاقات</h4><p class="hint">روابط فرق غير صالحة: '+fmt(invalidTeamLinks)+' · لقطات أعضاء غير متطابقة مع الإسناد الأساسي: '+fmt(invalidTeamSnapshots)+'. لا تُحتسب العلاقة غير المتطابقة كإسناد فريق صحيح.</p></section>';
2976:  }
```

# Number formatting helper used by the modal — lines 2978-2978

```text
2978:  function fmtOverviewNumber(value){return Number(value||0).toLocaleString('ar-EG');}
```

# Modal close, backdrop, and Escape handlers — lines 5598-5607

```text
5598:  $('overviewTeamDetailsClose').onclick=()=>{
5599:   const dialog=$('overviewTeamDetailsModal');dialog.classList.add('hidden');dialog.setAttribute('aria-hidden','true');$('overviewTeamDetails').focus();
5600:  };
5601:  $('overviewTeamDetailsModal').addEventListener('click',event=>{
5602:   if(event.target===$('overviewTeamDetailsModal'))$('overviewTeamDetailsClose').click();
5603:  });
5604:  document.addEventListener('keydown',event=>{
5605:   const dialog=$('overviewTeamDetailsModal');
5606:   if(event.key==='Escape'&&!dialog.classList.contains('hidden'))$('overviewTeamDetailsClose').click();
5607:  });
```

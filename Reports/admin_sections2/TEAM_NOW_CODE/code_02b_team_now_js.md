# Overview renderer and Team Now update — lines 2812-2914

```text
2812:  function renderAdminOverview(){
2813:   const fmt=value=>Number(value||0).toLocaleString('ar-EG');
2814:   const monthKey=value=>{
2815:    if(!value)return '';const dateValue=new Date(value);if(Number.isNaN(dateValue.getTime()))return '';
2816:    const parts=new Intl.DateTimeFormat('en-US',{timeZone:'Africa/Cairo',year:'numeric',month:'2-digit'}).formatToParts(dateValue);
2817:    const year=parts.find(x=>x.type==='year')?.value||'',month=parts.find(x=>x.type==='month')?.value||'';
2818:    return year&&month?year+'-'+month:'';
2819:   };
2820:   const currentParts=new Intl.DateTimeFormat('en-US',{timeZone:'Africa/Cairo',year:'numeric',month:'2-digit'}).formatToParts(new Date());
2821:   const currentYear=Number(currentParts.find(x=>x.type==='year')?.value||0),currentMonth=Number(currentParts.find(x=>x.type==='month')?.value||0);
2822:   const previousDate=new Date(Date.UTC(currentYear,currentMonth-2,1));
2823:   const previousKey=previousDate.getUTCFullYear()+'-'+String(previousDate.getUTCMonth()+1).padStart(2,'0');
2824:   const selectedMonth=$('overviewMonth')?.value==='previous'?'previous':'current';
2825:   const selectedKey=selectedMonth==='previous'?previousKey:currentYear+'-'+String(currentMonth).padStart(2,'0');
2826:   const allOverviewRows=state.overviewRows||[];
2827:   const qaRows=allOverviewRows.filter(isOverviewQaProject);
2828:   const businessRows=allOverviewRows.filter(item=>!isOverviewQaProject(item));
2829:   const monthRows=businessRows.filter(item=>monthKey(item.operation_created_at)===selectedKey);
2830:   const qaMonthRows=qaRows.filter(item=>monthKey(item.operation_created_at)===selectedKey);
2831:   const completionSessionById=new Map((state.allSessions||[]).map(session=>[session.id,session]));
2832:   const completedBusinessRows=businessRows.filter(item=>item.operation_status==='completed');
2833:   const completedRows=completedBusinessRows.filter(item=>monthKey(completionSessionById.get(item.session_id)?.closed_at)===selectedKey);
2834:   const completionDateMissing=completedBusinessRows.filter(item=>!completionSessionById.get(item.session_id)?.closed_at);
2835:   const completionMetricReady=completionDateMissing.length===0;
2836:   const number=value=>Number.isFinite(Number(value))?Number(value):0;
2837:   const denominator=item=>number(item.active_products);
2838:   const coverageFor=item=>denominator(item)>0?number(item.counted_products)/denominator(item)*100:null;
2839:   const measurableRows=monthRows.filter(item=>denominator(item)>0);
2840:   const coverageDenominator=measurableRows.reduce((total,item)=>total+denominator(item),0);
2841:   const coverageNumerator=measurableRows.reduce((total,item)=>total+number(item.counted_products),0);
2842:   const monthlyCoverage=coverageDenominator>0?coverageNumerator/coverageDenominator*100:null;
2843:   const attentionRows=monthRows.filter(item=>item.operation_status==='paused'||item.operation_status==='planned'||(item.operation_status==='active'&&coverageFor(item)!==null&&coverageFor(item)<70));
2844:   const visibleRows=state.overviewError?[]:monthRows,visibleAttention=state.overviewError?[]:attentionRows;
2845:   const visibleCompleted=state.overviewError||!completionMetricReady?[]:completedRows;
2846:   $('overviewMonthTitle').textContent=selectedMonth==='previous'?'الشهر السابق':'هذا الشهر';
2847:   $('overviewCompletedCount').textContent=state.overviewError||!completionMetricReady?'—':fmt(visibleCompleted.length);
2848:   const completedMetricButton=document.querySelector('[data-overview-metric="completed"]');
2849:   if(completedMetricButton){
2850:    completedMetricButton.disabled=Boolean(state.overviewError||!completionMetricReady);
2851:    completedMetricButton.title=completionMetricReady?'':'تعذر تحديد شهر الإغلاق لبعض المهام المنتهية لغياب تاريخ الإغلاق.';
2852:   }
2853:   $('overviewActiveCount').textContent=state.overviewError?'—':fmt(visibleRows.filter(x=>x.operation_status==='active').length);
2854:   $('overviewAttentionCount').textContent=state.overviewError?'—':fmt(visibleAttention.length);
2855:   $('overviewCoverageCount').textContent=state.overviewError?'—':monthlyCoverage===null?'—':monthlyCoverage.toFixed(1)+'%';
2856:   const updatedAt=state.overviewLoadedAt?'آخر تحديث '+new Date(state.overviewLoadedAt).toLocaleTimeString('ar-EG',{hour:'2-digit',minute:'2-digit'}):'جارٍ تحميل البيانات…';
2857:   const qaNotice=qaMonthRows.length?' · استُبعدت '+fmt(qaMonthRows.length)+' مهمة اختبار موسومة QA من مؤشرات الأعمال':'';
2858:   const completionNotice=completionDateMissing.length?' · تعذر تحديد شهر الإغلاق لـ'+fmt(completionDateMissing.length)+' مهام منتهية لغياب تاريخ الإغلاق':'';
2859:   $('overviewConnectionState').textContent=state.overviewError?'تعذر تحديث البيانات؛ أعد المحاولة لاحقاً':updatedAt+qaNotice+completionNotice;
2860:   const assignmentModel=getOverviewAssignmentModel();
2861:   if(state.teamOverviewReady===true&&state.teamRosterScopeReady===true){
2862:    state.overviewTeamModel=assignmentModel;
2863:    const x=assignmentModel.counts;
2864:    state.overviewTeamCounts=x;
2865:    const teamCount=fmt(assignmentModel.activeTeams);
2866:    $('overviewTeamText').textContent='عدادون مؤهلون: '+fmt(x.eligible)+' · فرق مسجلة نشطة: '+teamCount+' · عضويات العدّادين في الفرق: '+fmt(assignmentModel.activeCounterTeamMemberships)+' · عدّادون داخل فرق: '+fmt(assignmentModel.counterTeamPeople)+' · مسندون لمهام جارية: '+fmt(x.running)+' · مخططة: '+fmt(x.planned)+' · متوقفة: '+fmt(x.paused)+' · قيد المراجعة: '+fmt(x.review)+' · بلا إسناد مفتوح: '+fmt(x.unassigned);
2867:    const membership=assignmentModel.membershipCounts,account=assignmentModel.accountCounts,roleCount=key=>membership.byRole[key]?.memberships||0;
2868:    $('overviewTeamPopulationText').textContent=(state.platformOwner&&!account.available?'تعذر تحميل دليل حسابات الدخول؛ لم تُعرض أعداد افتراضية. ':'')+(account.available?'حسابات الموظفين في الدليل: '+fmt(account.total)+' (نشطة '+fmt(account.active)+' · متوقفة '+fmt(account.paused)+') · مرتبطة بعضوية مشروع: '+fmt(account.withProjectMembership)+' · بلا عضوية مشروع: '+fmt(account.withoutProjectMembership)+' · أشخاص بعضوية نشطة بلا سجل في دليل الحسابات: '+fmt(account.membersWithoutAccount)+' · عضويات مالك المنصة خارج دليل حسابات الموظفين: '+fmt(account.platformOwnerMemberships)+' · ':'')+'عضويات المشاريع: '+fmt(membership.total)+' (نشطة '+fmt(membership.active)+' · متوقفة '+fmt(membership.paused)+') · أشخاص فريدون: '+fmt(membership.uniquePeople)+' · حسب دور العضوية: عدّاد '+fmt(roleCount('counter'))+' · مشرف '+fmt(roleCount('supervisor'))+' · مراقب '+fmt(roleCount('auditor'))+' · أخرى '+fmt(Math.max(0,membership.total-roleCount('counter')-roleCount('supervisor')-roleCount('auditor')));
2869:    $('overviewTeamBasis').textContent='حالة حساب الدخول منفصلة عن حالة عضويته في كل مشروع، والدور الافتراضي للحساب ليس بالضرورة دور عضويته. مؤشرات الفريق تخص صلاحية count.entry.create والإسنادات المحفوظة؛ لا تثبت الاتصال أو الحضور الميداني.'+(assignmentModel.unknownEligibilityMemberships?' تعذر التحقق من أهلية '+fmt(assignmentModel.unknownEligibilityMemberships)+' عضوية أخرى.':'');
2870:    $('overviewTeamDetails').disabled=false;
2871:    $('overviewTeamLine').hidden=false;
2872:   }else if(state.teamOverviewReady===true){
2873:    state.overviewTeamCounts=null;
2874:    $('overviewTeamText').textContent='تعذر التحقق من توزيع إسناد العدادين ضمن صلاحيات القراءة الحالية.';
2875:    $('overviewTeamPopulationText').textContent='لا تُعرض أعداد الفرق أو العضويات عندما لا تسمح صلاحيات القراءة بالتحقق من النطاق الكامل.';
2876:    $('overviewTeamBasis').textContent='لم تُعرض أصفار افتراضية؛ سجل الفرق أو العضويات غير متاح للقراءة ضمن هذا النطاق.';
2877:    $('overviewTeamDetails').disabled=true;
2878:    $('overviewTeamLine').hidden=false;
2879:   }else{
2880:    state.overviewTeamCounts=null;
2881:    $('overviewTeamLine').hidden=true;
2882:   }
2883:   const statusLabel={active:'جارية',paused:'متوقفة',planned:'لم تبدأ'},statusClass={active:'active',paused:'paused',planned:'planned'};
2884:   $('overviewAttentionList').innerHTML=state.overviewError?'<div class="cf-overview-empty" role="alert">تعذر تحميل المهام التي تحتاج إلى انتباه.</div>':
2885:    visibleAttention.length?visibleAttention.slice(0,5).map(item=>{
2886:     const project=(state.projects||[]).find(p=>p.id===item.project_id),client=(state.clients||[]).find(c=>c.id===(item.client_id||project?.client_id));
2887:     const taskName=item.operation_name||'مهمة غير مسماة',clientName=client?.name||'عميل غير محدد',coverage=coverageFor(item);
2888:     return '<div class="cf-overview-attention-row"><div class="cf-overview-attention-task">'+esc(taskName)+' · '+esc(clientName)+'</div><div class="cf-overview-attention-coverage">'+(coverage===null?'—':coverage.toFixed(1)+'%')+'</div><span class="cf-overview-status '+(statusClass[item.operation_status]||'')+'">'+esc(statusLabel[item.operation_status]||item.operation_status||'—')+'</span><button class="cf-overview-open" type="button" data-overview-open-operation="'+esc(item.session_id)+'">افتح</button></div>';
2889:    }).join(''):'<div class="cf-overview-empty">لا توجد مهام تحتاج إلى انتباه في هذه الفترة.</div>';
2890:   const openOperationsForRows=rows=>{
2891:    state.operationOverviewSessionIds=new Set(rows.map(item=>item.session_id).filter(Boolean));state.operationPage=1;
2892:    ['operationSearch','operationStatus','operationTypeFilter','operationFrom','operationTo'].forEach(id=>{if($(id))$(id).value='';});
2893:    activateTab('operations');renderGlobalOperations();
2894:   };
2895:   document.querySelectorAll('[data-overview-metric]').forEach(button=>button.onclick=()=>{
2896:    const kind=button.dataset.overviewMetric;
2897:    if(kind==='completed'&&completionMetricReady)openOperationsForRows(visibleCompleted);
2898:    else if(kind==='active')openOperationsForRows(visibleRows.filter(item=>item.operation_status==='active'));
2899:    else if(kind==='attention')openOperationsForRows(visibleAttention);
2900:    else if(kind==='coverage')openOperationsForRows(measurableRows.filter(item=>visibleRows.includes(item)));
2901:   });
2902:   $('overviewShowAllAttention').onclick=()=>openOperationsForRows(visibleAttention);
2903:   $('overviewTeamDetails').onclick=async()=>{
2904:    const dialog=$('overviewTeamDetailsModal');dialog.classList.remove('hidden');dialog.setAttribute('aria-hidden','false');
2905:    $('overviewTeamDetailsContent').innerHTML='<div class="empty">جار تحميل تفاصيل الإسناد…</div>';
2906:    $('overviewTeamDetailsClose').focus();
2907:    try{await renderOverviewTeamDetails();}
2908:    catch(error){$('overviewTeamDetailsSummary').textContent='تعذر تحميل جميع علاقات الفريق والمهمة. لم تُعرض قراءة جزئية.';$('overviewTeamDetailsContent').innerHTML='<div class="cf-overview-empty" role="alert">تعذر قراءة علاقات الفرق وإسنادات المهام. أعد المحاولة بعد تحديث البيانات.</div>';console.error('[CountFlow Admin] overview assignment details failed',error);}
2909:   };
2910:   document.querySelectorAll('[data-overview-open-operation]').forEach(button=>button.onclick=()=>{
2911:    const id=button.dataset.overviewOpenOperation,item=visibleAttention.find(row=>row.session_id===id);
2912:    if(!item)return;openOperationsForRows([item]);selectOperation(id).catch(error=>fail('تعذر فتح المهمة',error));
2913:   });
2914:  }
```

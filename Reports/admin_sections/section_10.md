# Section 10: Platform Overview, Global Operations and Realtime

**Line Range:** Lines 2701 to 3000 (Total: 300 lines)
**Purpose:** Implements platform-level metrics, global operation rendering, sorting, pagination, and realtime refresh coordination.
**Contents:**
- Platform metric formatters and global operation rendering: `renderGlobalOperations`.
- Global sorting, realtime shutdown, and scheduled refresh: `sortValue`, `stopGlobalRealtime`, and `scheduleGlobalRefresh`.
- Overview visualization classes include `.cf-overview-legend-item`, `.cf-overview-donut`, and `.cf-overview-legend`.

---

## Verbatim Code

```text
2701 |   const plannedDay=String(item.planned_start_at||'').slice(0,10);
2702 |   return (!projectFilter||item.project_id===projectFilter)&&(!statusFilter||item.operation_status===statusFilter)&&(!from||(plannedDay&&plannedDay>=from))&&(!to||(plannedDay&&plannedDay<=to));
2703 |  });
2704 |  const number=value=>Number.isFinite(Number(value))?Number(value):0;
2705 |  const fmt=value=>number(value).toLocaleString('ar-EG');
2706 |  const percent=value=>value==null?'—':number(value).toFixed(1)+'%';
2707 |  const sum=(list,key)=>list.reduce((total,item)=>total+number(item[key]),0);
2708 |  const platformKpis=state.platformKpis||{};
2709 |  const detailMetricsAvailable=!state.overviewError||platformRows.length>0;
2710 |  const countedProductTotal=sum(platformRows,'counted_products');
2711 |  const activeProductTotal=sum(platformRows,'active_products');
2712 |  const countedLocationTotal=sum(platformRows,'counted_locations');
2713 |  const totalLocationPositions=sum(platformRows,'location_count');
2714 |  const productCoverage=activeProductTotal>0?Math.min(100,countedProductTotal/activeProductTotal*100):null;
2715 |  const locationCoverage=totalLocationPositions>0?Math.min(100,countedLocationTotal/totalLocationPositions*100):null;
2716 |  const totalEntries=sum(platformRows,'entry_events');
2717 |  const activeOperations=number(platformKpis.active_operations);
2718 |  const completedOperations=number(platformKpis.completed_operations);
2719 |  const activeAssignments=sum(platformRows,'active_assignments');
2720 |  $('overviewOperationsThisMonth').textContent=fmt(platformKpis.operations_this_month);
2721 |  $('overviewActiveTeams').textContent=fmt(platformKpis.active_teams);
2722 |  $('overviewActiveTeamPeople').textContent=fmt(platformKpis.active_team_people);
2723 |  $('overviewAssignedPeople').textContent=fmt(platformKpis.active_assigned_people);
2724 |  $('overviewTotalOperations').textContent=fmt(platformKpis.total_operations);
2725 |  $('overviewActiveOperations').textContent=fmt(activeOperations);
2726 |  $('overviewEntryEvents').textContent=detailMetricsAvailable?fmt(totalEntries):'—';
2727 |  $('overviewCoverage').textContent=detailMetricsAvailable?percent(productCoverage):'—';
2728 |  $('overviewCoverageCaption').textContent=!detailMetricsAvailable?'تعذر تحميل تفاصيل تغطية الأصناف.':activeProductTotal>0?fmt(countedProductTotal)+' من '+fmt(activeProductTotal)+' صنفاً عبر جميع العمليات ضمن نطاقك':'لا توجد قائمة أصناف نشطة تسمح بحساب التغطية';
2729 |  $('overviewCompletedTotal').textContent=fmt(completedOperations);
2730 |  $('overviewAssignmentsTotal').textContent=detailMetricsAvailable?fmt(activeAssignments):'—';
2731 |  $('overviewLocationCoverage').textContent=detailMetricsAvailable?percent(locationCoverage):'—';
2732 |  const lastActivity=platformRows.map(x=>x.last_counted_at).filter(Boolean).sort((a,b)=>new Date(b)-new Date(a))[0]||null;
2733 |  $('overviewLastActivity').textContent=lastActivity?new Date(lastActivity).toLocaleTimeString('ar-EG',{hour:'2-digit',minute:'2-digit'}):'—';
2734 |  $('overviewLastActivity').title=lastActivity?new Date(lastActivity).toLocaleString('ar-EG'):'لا يوجد نشاط عدّ مسجل';
2735 |  $('overviewLastUpdated').textContent=state.overviewLoadedAt?'آخر تحديث: '+new Date(state.overviewLoadedAt).toLocaleString('ar-EG'):'لم يتم تحديث المؤشرات بعد';
2736 |
2737 |  const statusOrder=['active','planned','paused','review','completed','cancelled'];
2738 |  const statusCounts=statusOrder.map(key=>({key,label:statusNames[key],count:rows.filter(x=>x.operation_status===key).length})).filter(x=>x.count>0);
2739 |  const knownCount=statusCounts.reduce((total,item)=>total+item.count,0);
2740 |  const otherCount=Math.max(0,rows.length-knownCount);
2741 |  if(otherCount)statusCounts.push({key:'other',label:statusNames.other,count:otherCount});
2742 |  if(state.overviewError){
2743 |   $('overviewConnectionState').textContent='تعذر تحديث المؤشرات؛ تُعرض آخر قراءة ناجحة إن وجدت';
2744 |   $('overviewStatusChart').innerHTML='<div class="empty" role="alert">تعذر تحميل ملخص الحالات. تحقق من الاتصال والصلاحية ثم أعد المحاولة.</div>';
2745 |  }else if(!rows.length){
2746 |   $('overviewConnectionState').textContent='لا توجد عمليات ضمن نطاق المرشحات';
2747 |   $('overviewStatusChart').innerHTML='<div class="empty">لا توجد عمليات ضمن المرشحات المحددة.</div>';
2748 |  }else{
2749 |   const total=statusCounts.reduce((n,item)=>n+item.count,0);
2750 |   let cursor=0;
2751 |   const stops=statusCounts.map(item=>{
2752 |    const start=cursor;cursor+=item.count/total*100;
2753 |    return statusColors[item.key]+' '+start.toFixed(2)+'% '+cursor.toFixed(2)+'%';
2754 |   });
2755 |   const gradient='conic-gradient('+(stops.length?stops.join(', '):'#e2e8f0 0% 100%')+')';
2756 |   const legend=statusCounts.map(item=>'<div class="cf-overview-legend-item"><span class="cf-overview-legend-label"><i class="cf-overview-swatch" style="background:'+statusColors[item.key]+'"></i>'+esc(item.label)+'</span><b>'+fmt(item.count)+'</b></div>').join('');
2757 |   $('overviewStatusChart').innerHTML='<div class="cf-overview-donut" role="img" aria-label="توزيع '+fmt(total)+' عملية حسب الحالة" style="background:'+gradient+'"><div class="cf-overview-donut-center"><strong>'+fmt(total)+'</strong><small>عملية</small></div></div><div class="cf-overview-legend">'+legend+'</div>';
2758 |  }
2759 |
2760 |  const ranked=[...rows].sort((a,b)=>{
2761 |   const ac=number(a.active_products)>0?number(a.counted_products)/number(a.active_products):-1;
2762 |   const bc=number(b.active_products)>0?number(b.counted_products)/number(b.active_products):-1;
2763 |   return bc-ac||number(b.entry_events)-number(a.entry_events);
2764 |  }).slice(0,12);
2765 |  $('overviewPerformanceChart').innerHTML=state.overviewError&&!state.overviewRows?.length?'<div class="empty" role="alert">لا تتوفر بيانات أداء مؤكدة حالياً.</div>':ranked.length?'<div class="tablewrap"><table><thead><tr><th>العملية / ملف التكليف</th><th>الحالة</th><th>أحداث العد</th><th>الأصناف التي سُجل لها عدّ</th><th>نسبة الأصناف</th><th>آخر نشاط</th><th>فتح</th></tr></thead><tbody>'+ranked.map(item=>{
2766 |   const denominator=number(item.active_products),numerator=number(item.counted_products);
2767 |   const pct=denominator>0?Math.min(100,numerator/denominator*100):null;
2768 |   const last=item.last_counted_at?new Date(item.last_counted_at).toLocaleString('ar-EG',{dateStyle:'short',timeStyle:'short'}):'—';
2769 |   return '<tr><td><b>'+esc(item.operation_name||'عملية غير مسماة')+'</b><span class="sub">'+esc(item.project_name||'')+' · '+esc(item.project_code||'')+'</span></td><td>'+statusPill(item.operation_status)+'</td><td>'+fmt(item.entry_events)+'</td><td>'+fmt(numerator)+' / '+fmt(denominator)+'</td><td><div class="cf-overview-progress-cell"><div class="cf-overview-progress-track"><span style="width:'+(pct==null?0:pct).toFixed(1)+'%"></span></div><b>'+percent(pct)+'</b></div></td><td>'+last+'</td><td><button type="button" class="cf-overview-operation-button" data-open-overview-operation="'+esc(item.session_id)+'" '+(!item.session_id?'disabled':'')+'>فتح العملية</button></td></tr>';
2770 |  }).join('')+'</tbody></table></div>':'<div class="empty">لا توجد عمليات لعرض أدائها.</div>';
2771 |  $('overviewPerformanceChart').querySelectorAll('[data-open-overview-operation]').forEach(button=>button.addEventListener('click',()=>{
2772 |   const id=button.dataset.openOverviewOperation;
2773 |   if(id)selectOperation(id);
2774 |  }));
2775 |
2776 |  const activity=[...rows].filter(item=>item.last_counted_at).sort((a,b)=>new Date(b.last_counted_at)-new Date(a.last_counted_at)).slice(0,4);
2777 |  $('overviewRecentActivity').innerHTML=activity.length?activity.map(item=>'<div class="cf-overview-activity-item"><span class="cf-overview-activity-icon"><i class="fa-solid fa-barcode" aria-hidden="true"></i></span><div class="cf-overview-activity-main"><b>'+esc(item.operation_name||'عملية غير مسماة')+'</b><small>'+esc(item.project_name||'')+' · '+new Date(item.last_counted_at).toLocaleString('ar-EG',{dateStyle:'short',timeStyle:'short'})+'</small></div><div class="cf-overview-activity-meta"><b>'+fmt(item.entry_events)+'</b> حدث عدّ</div></div>').join(''):'<div class="empty">'+(state.overviewError?'تعذر تحميل النشاط من قاعدة البيانات.':'لم يُسجل نشاط عدّ ضمن العمليات المعروضة بعد.')+'</div>';
2778 |
2779 |  if(!state.overviewError&&state.overviewLoadedAt){
2780 |   const realtimeStatus=state.overviewRealtimeStatus;
2781 |   $('overviewConnectionState').textContent=realtimeStatus==='SUBSCRIBED'?'متصل':realtimeStatus==='POLLING'?'تحديث دوري':'حالة الاتصال غير مؤكدة';
2782 |  }
2783 | }
2784 |
2785 | function renderGlobalOperations(){
2786 |  const all=state.allSessions||[];
2787 |  $('kActiveOperations').textContent=all.filter(x=>x.status==='active').length;
2788 |  $('kPendingOperations').textContent=all.filter(x=>['planned','paused'].includes(x.status)).length;
2789 |  $('kReviewOperations').textContent=all.filter(x=>x.status==='review').length;
2790 |  $('kAllOperations').textContent=all.length;
2791 |  const q=($('operationSearch')?.value||'').trim().toLowerCase();
2792 |  const status=$('operationStatus')?.value||'',typeFilter=$('operationTypeFilter')?.value||'',from=$('operationFrom')?.value||'',to=$('operationTo')?.value||'';
2793 |  const rows=all.filter(x=>{
2794 |   const p=state.projects.find(v=>v.id===x.project_id)||{};
2795 |   const client=state.clients.find(c=>c.id===p.client_id)||{};
2796 |   const branch=state.operationBranches?.get(x.branch_location_id)||{},site=state.operationSites?.get(x.site_location_id)||{};
2797 |   const hay=[client.name,client.code,p.name,p.code,x.name,x.operation_code,branch.name,branch.code,site.name,site.code].join(' ').toLowerCase();
2798 |   const day=String(x.created_at||'').slice(0,10);
2799 |   return (!q||hay.includes(q))&&(!status||x.status===status)&&(!typeFilter||x.operation_type===typeFilter)&&(!from||day>=from)&&(!to||day<=to);
2800 |  });
2801 |  const sortValue=(x,key)=>{
2802 |   const p=state.projects.find(v=>v.id===x.project_id)||{};
2803 |   const client=state.clients.find(c=>c.id===p.client_id)||{};
2804 |   const branch=state.operationBranches?.get(x.branch_location_id)||{};
2805 |   if(key==='client')return client.name||p.name||'';
2806 |   if(key==='branch')return branch.name||'';
2807 |   if(key==='site')return state.operationSites?.get(x.site_location_id)?.name||'';
2808 |   if(key==='team')return Number(state.assignmentCounts[x.id]||0);
2809 |   return x[key]??'';
2810 |  };
2811 |  rows.sort((a,b)=>{
2812 |   const av=sortValue(a,state.operationSort),bv=sortValue(b,state.operationSort);
2813 |   let cmp;
2814 |   if(state.operationSort==='team')cmp=Number(av)-Number(bv);
2815 |   else if(['created_at','started_at','closed_at'].includes(state.operationSort))cmp=new Date(av||0)-new Date(bv||0);
2816 |   else cmp=String(av).localeCompare(String(bv),'ar',{numeric:true,sensitivity:'base'});
2817 |   return state.operationSortAsc?cmp:-cmp;
2818 |  });
2819 |  $('operationResultCount').textContent=rows.length.toLocaleString('ar-EG')+' مهمة';
2820 |  const pageSize=50,totalPages=Math.max(1,Math.ceil(rows.length/pageSize));
2821 |  state.operationPage=Math.min(state.operationPage,totalPages);
2822 |  const page=rows.slice((state.operationPage-1)*pageSize,state.operationPage*pageSize);
2823 |  const cols=[['client','العميل'],['branch','الفرع'],['site','الموقع'],['name','المهمة'],['status','الحالة'],['operation_type','نوع الجرد'],['team','الأفراد المسندون'],['created_at','تاريخ الإنشاء']];
2824 |  const head='<thead><tr>'+cols.map(([k,label])=>'<th><button type="button" class="link" data-sort-operation="'+k+'">'+label+(state.operationSort===k?(state.operationSortAsc?' ↑':' ↓'):'')+'</button></th>').join('')+'<th>إجراء</th></tr></thead>';
2825 |  const body=page.map(x=>{
2826 |   const p=state.projects.find(v=>v.id===x.project_id)||{};
2827 |   const client=state.clients.find(c=>c.id===p.client_id)||{};
2828 |   const branch=state.operationBranches?.get(x.branch_location_id)||{},site=state.operationSites?.get(x.site_location_id)||{};
2829 |   const type=({full_inventory:'جرد شامل',cycle_count:'جرد دوري',spot_check:'جرد جزئي',recount:'إعادة جرد',audit:'تدقيق',other:'أخرى'})[x.operation_type]||'غير مصنف';
2830 |   return '<tr><td><b>'+esc(client.name||p.name||'—')+'</b><span class="sub">'+esc(client.code||'')+'</span></td><td>'+esc(branch.name||'—')+(branch.code?'<span class="sub">'+esc(branch.code)+'</span>':'')+'</td><td>'+esc(site.name||'—')+(site.code?'<span class="sub">'+esc(site.code)+'</span>':'')+'</td><td><b>'+esc(x.name)+'</b><span class="sub">'+esc(x.operation_code||'')+'</span></td><td>'+statusPill(x.status)+'</td><td>'+type+'</td><td>'+Number(state.assignmentCounts[x.id]||0).toLocaleString('ar-EG')+'</td><td>'+date(x.created_at)+'</td><td><button type="button" class="soft" data-open-operation="'+x.id+'">فتح المهمة</button></td></tr>';
2831 |  }).join('');
2832 |  $('operationsTable').innerHTML=rows.length?'<table>'+head+'<tbody>'+body+'</tbody></table>':'<div class="empty">لا توجد مهام تطابق البحث أو المرشحات. أنشئ مهمة جديدة أو امسح المرشحات.</div>';
2833 |  $('operationsPager').innerHTML='<span class="hint">صفحة '+state.operationPage+' من '+totalPages+' · '+rows.length.toLocaleString('ar-EG')+' مهمة</span><button class="soft" type="button" id="operationPrev" '+(state.operationPage<=1?'disabled':'')+'>السابق</button><button class="soft" type="button" id="operationNext" '+(state.operationPage>=totalPages?'disabled':'')+'>التالي</button>';
2834 |  document.querySelectorAll('[data-sort-operation]').forEach(b=>b.onclick=()=>{
2835 |   const key=b.dataset.sortOperation;
2836 |   if(state.operationSort===key)state.operationSortAsc=!state.operationSortAsc;
2837 |   else{state.operationSort=key;state.operationSortAsc=true;}
2838 |   renderGlobalOperations();
2839 |  });
2840 |  document.querySelectorAll('[data-open-operation]').forEach(b=>b.onclick=()=>selectOperation(b.dataset.openOperation));
2841 |  $('operationPrev').onclick=()=>{state.operationPage=Math.max(1,state.operationPage-1);renderGlobalOperations();};
2842 |  $('operationNext').onclick=()=>{state.operationPage=Math.min(totalPages,state.operationPage+1);renderGlobalOperations();};
2843 | }
2844 | 
2845 | function stopGlobalRealtime(){
2846 |  if(state.globalChannel){if(typeof state.globalChannel.stop==='function')state.globalChannel.stop();else db.removeChannel(state.globalChannel).catch(()=>{});state.globalChannel=null;}
2847 |  if(state.globalPollTimer){clearInterval(state.globalPollTimer);state.globalPollTimer=null;}
2848 |  if(state.globalRefreshTimer){clearTimeout(state.globalRefreshTimer);state.globalRefreshTimer=null;}
2849 | }
2850 | function scheduleGlobalRefresh(){
2851 |  clearTimeout(state.globalRefreshTimer);state.globalRefreshTimer=setTimeout(()=>loadGlobalOperations().catch(e=>fail('تعذر تحديث العمليات العامة',e)),450);
2852 | }
2853 | function subscribeGlobalRealtime(){
2854 |  stopGlobalRealtime();
2855 |  if(!state.projects.length||!state.user){state.overviewRealtimeStatus='IDLE';return;}
2856 |  const filters=[];state.projects.forEach(p=>['count_sessions','count_members','count_entries','count_assignments','count_teams','count_team_members','count_session_teams','count_session_team_members'].forEach(table=>filters.push({table,filter:'project_id=eq.'+p.id,event:'*'})));
2857 |  state.globalChannel=window.CF_Core.watchPostgresChanges(db,{
2858 |   channelName:'countflow-admin-global-'+state.user.id,
2859 |   filters,onInvalidate:scheduleGlobalRefresh,reconcileMs:30000,
2860 |   onStatus:status=>{
2861 |    state.overviewRealtimeStatus=status;
2862 |    const label=$('overviewConnectionState');
2863 |    if(label&&!state.overviewError){
2864 |     label.textContent=status==='SUBSCRIBED'?'مزامنة آنية متصلة · مراجعة دورية كل 30 ثانية':(status==='CHANNEL_ERROR'||status==='TIMED_OUT'||status==='CLOSED'?'القناة الآنية غير متصلة · المراجعة الدورية مستمرة':'جارٍ الاتصال بالمزامنة الآنية…');
2865 |    }
2866 |    if(status==='SUBSCRIBED')scheduleGlobalRefresh();
2867 |   }
2868 |  });
2869 |  if(!state.globalChannel){
2870 |   state.overviewRealtimeStatus='POLLING';
2871 |   state.globalPollTimer=setInterval(()=>{if(!document.hidden)loadGlobalOperations().catch(e=>console.warn('[CountFlow Admin] polling refresh failed',e));},30000);
2872 |  }
2873 | }
2874 | function renderRecent(){ $('recentSessions').innerHTML=state.sessions.slice(0,6).map(x=>'<div style="padding:9px 0;border-bottom:1px solid var(--line)"><b>'+esc(x.name)+'</b><span style="float:left">'+statusPill(x.status)+'</span><div class="sub muted">'+date(x.created_at)+'</div></div>').join('')||'<div class="empty">لا توجد جلسات بعد.</div>'; }
2875 | async function loadLicenseSettings(){
2876 |  const status=$('licenseEmailStatus');status.textContent='جار تحميل الإعدادات…';
2877 |  const {data,error}=await db.from('count_platform_settings').select('license_emails,updated_at').eq('id',1).maybeSingle();
2878 |  if(error){status.textContent='تعذر تحميل إعدادات البريد المرتبطة بالتراخيص.';return;}
2879 |  $('licenseEmails').value=(data?.license_emails||[]).join('\n');
2880 |  $('ownerCurrentEmail').value=state.user?.email||'';
2881 |  status.textContent=data?.updated_at?'آخر تحديث: '+date(data.updated_at):'لم تُحفظ إعدادات بعد.';
2882 |  $('ownerCredentialsStatus').textContent='تُحمى هوية المالك بمعرّف الحساب، وليس بعنوان البريد الحالي.';
2883 | }
2884 | async function saveLicenseSettings(){
2885 |  const raw=$('licenseEmails').value.split(/[\r\n,;]+/).map(x=>x.trim().toLowerCase()).filter(Boolean);
2886 |  const unique=[...new Set(raw)];
2887 |  const invalid=unique.filter(x=>!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(x));
2888 |  if(invalid.length){$('licenseEmailStatus').textContent='عناوين غير صحيحة: '+invalid.slice(0,8).join('، ');return;}
2889 |  const b=$('saveLicenseEmails');b.disabled=true;
2890 |  try{
2891 |   const payload={license_emails:unique,updated_by:state.user.id,updated_at:new Date().toISOString()};
2892 |   const result=await db.from('count_platform_settings').update(payload).eq('id',1).select('id').maybeSingle();
2893 |   if(result.error)throw result.error;
2894 |   if(!result.data)throw new Error('PLATFORM_SETTINGS_SINGLETON_NOT_FOUND');
2895 |   $('licenseEmailStatus').textContent='تم حفظ '+unique.length+' عنوان بريد دون حد أقصى محدد.';
2896 |   notify('تم حفظ إعدادات البريد المرتبطة بالتراخيص.');
2897 |  }catch(e){$('licenseEmailStatus').textContent='تعذر حفظ إعدادات البريد. راجع البيانات وحاول مرة أخرى.';}
2898 |  finally{b.disabled=false;}
2899 | }
2900 | $('saveLicenseEmails').addEventListener('click',saveLicenseSettings);
2901 | $('reloadLicenseEmails').addEventListener('click',loadLicenseSettings);
2902 | async function saveOwnerCredentials(){
2903 |  const status=$('ownerCredentialsStatus'),button=$('saveOwnerCredentials');
2904 |  if(!state.platformOwner||!state.user?.id){status.textContent='لا تملك صلاحية تعديل بيانات دخول المالك.';return;}
2905 |  const currentPassword=$('ownerCurrentPassword').value;
2906 |  let newEmail=$('ownerNewEmail').value.trim().toLowerCase();
2907 |  const newPassword=$('ownerNewPassword').value;
2908 |  const passwordConfirm=$('ownerNewPasswordConfirm').value;
2909 |  if(!currentPassword){status.textContent='أدخل كلمة المرور الحالية لإعادة التحقق من الهوية.';return;}
2910 |  if(newEmail&&!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(newEmail)){status.textContent='أدخل بريداً إلكترونياً صحيحاً.';return;}
2911 |  if(newEmail===String(state.user.email||'').trim().toLowerCase())newEmail='';
2912 |  if(newPassword&&newPassword.length<12){status.textContent='كلمة المرور الجديدة يجب ألا تقل عن 12 حرفاً.';return;}
2913 |  if(newPassword!==passwordConfirm){status.textContent='تأكيد كلمة المرور الجديدة غير مطابق.';return;}
2914 |  if(!newEmail&&!newPassword){status.textContent='لم تحدد بريداً جديداً أو كلمة مرور جديدة.';return;}
2915 |  button.disabled=true;status.textContent='جارٍ التحقق من كلمة المرور الحالية…';
2916 |  try{
2917 |   const {data:reauth,error:reauthError}=await db.auth.signInWithPassword({email:state.user.email,password:currentPassword});
2918 |   if(reauthError||reauth?.user?.id!==state.user.id)throw new Error('OWNER_REAUTHENTICATION_FAILED');
2919 |   const {data:ownerVerified,error:ownerCheckError}=await db.rpc('count_is_platform_owner');
2920 |   if(ownerCheckError||ownerVerified!==true)throw new Error('PLATFORM_OWNER_REQUIRED');
2921 |   const attributes={};
2922 |   if(newEmail)attributes.email=newEmail;
2923 |   if(newPassword)attributes.password=newPassword;
2924 |   const {data:updateData,error:updateError}=await db.auth.updateUser(attributes);
2925 |   if(updateError)throw updateError;
2926 |   const {data:currentData,error:currentError}=await db.auth.getUser();
2927 |   if(currentError)throw currentError;
2928 |   if(currentData?.user?.id!==state.user.id)throw new Error('OWNER_IDENTITY_CHANGED_UNEXPECTEDLY');
2929 |   state.user=currentData.user||updateData?.user||reauth.user;
2930 |   $('ownerCurrentEmail').value=state.user.email||'';
2931 |   const messages=[];
2932 |   if(newPassword)messages.push('تم تحديث كلمة مرور المالك.');
2933 |   if(newEmail)messages.push('أُرسل رابط تأكيد إلى البريد الجديد؛ لن يتغير بريد الدخول قبل إتمام التأكيد.');
2934 |   status.textContent=messages.join(' ');
2935 |   $('ownerNewEmail').value='';
2936 |   notify('تم تحديث بيانات دخول المالك وفق التحقق المطلوب.');
2937 |  }catch(error){
2938 |   const message=String(error?.message||'');
2939 |   status.textContent=message==='OWNER_REAUTHENTICATION_FAILED'?'كلمة المرور الحالية غير صحيحة أو تعذر إعادة التحقق.':message==='PLATFORM_OWNER_REQUIRED'?'رفض الخادم العملية: الحساب الحالي ليس هوية المالك المعتمدة.':'تعذر تحديث بيانات دخول المالك. تحقق من كلمة المرور والبريد وإعدادات تأكيد البريد ثم أعد المحاولة.';
2940 |   console.error('[CountFlow Owner Credentials] update failed',error);
2941 |  }finally{
2942 |   $('ownerCurrentPassword').value='';
2943 |   $('ownerNewPassword').value='';
2944 |   $('ownerNewPasswordConfirm').value='';
2945 |   button.disabled=false;
2946 |  }
2947 | }
2948 | $('saveOwnerCredentials').addEventListener('click',saveOwnerCredentials);
2949 |
2950 | async function selectOperation(sessionId){
2951 |  const s=state.allSessions.find(x=>x.id===sessionId)||state.sessions.find(x=>x.id===sessionId);if(!s)return notify('العملية غير موجودة',true);
2952 |  state.operationRecentRequestToken++;state.operationMemberKpisRequestToken++;state.operationEntryPage=0;closeOperationTeamKpiModal();state.selectedSession=s;state.project=state.projects.find(p=>p.id===s.project_id)||null;
2953 |  if(!state.project)return notify('تعذر تحديد ملف التكليف',true);
2954 |  $('projectPicker').value=state.project.id;
2955 |  try{await loadProjectData();}catch(e){fail('تعذر تحميل ملف التكليف',e);return;}
2956 |  activateTab('operations');$('operationDetail').classList.remove('hidden');
2957 |  $('operationDetailTitle').textContent=s.name;
2958 |  const operationTypeLabel=({full_inventory:'جرد شامل',cycle_count:'جرد دوري',spot_check:'جرد جزئي / مفاجئ',recount:'إعادة جرد',audit:'تدقيق ومراجعة',other:'أخرى'})[s.operation_type]||'غير مصنف';
2959 |  $('operationDetailMeta').textContent=state.project.name+' · '+state.project.code+' · '+operationTypeLabel+' · '+statusName(s.status)+' · أنشئت '+date(s.created_at);
2960 |  const client=state.clients.find(c=>c.id===state.project.client_id)||{};
2961 |  const branch=state.operationBranches?.get(s.branch_location_id)||{};
2962 |  const site=state.operationSites?.get(s.site_location_id)||state.locations.find(x=>x.id===s.site_location_id)||{};
2963 |  $('operationDetailMeta').textContent=[client.name||state.project.name,branch.name||'فرع غير محدد',site.name||'كامل الفرع',state.project.code,operationTypeLabel,statusName(s.status)].filter(Boolean).join(' · ')+' · أنشئت '+date(s.created_at);
2964 |  $('operationTeamKpiOpen').hidden=!Boolean(state.platformOwner||state.memberManageProjects?.has(s.project_id)||state.operationManageProjects?.has(s.project_id));
2965 |  $('operationSupervisorPanel').classList.toggle('hidden',!canSetOperationSupervisor(s.project_id));
2966 |  const editable=['planned','active','paused','review'].includes(s.status);
2967 |  const canManageTeam=Boolean(state.platformOwner||state.memberManageProjects?.has(s.project_id)),canManageOperation=Boolean(state.platformOwner||state.operationManageProjects?.has(s.project_id));
2968 |  ['operationAddMember','operationAssignMember','operationAddTeam','operationAssignTeam'].forEach(id=>{const el=$(id);if(!el)return;el.disabled=!editable||!canManageTeam;el.classList.toggle('hidden',!canManageTeam);});
2969 |  $('operationAddMember')?.closest('.field')?.classList.toggle('hidden',!canManageTeam);$('operationAddTeam')?.closest('.field')?.classList.toggle('hidden',!canManageTeam);
2970 |  ['operationImportFile','operationPreviewImport','operationCommitImport'].forEach(id=>{const el=$(id);if(!el)return;el.disabled=!editable||!canManageOperation;el.classList.toggle('hidden',!canManageOperation);});
2971 |  $('operationPreviewImport')?.closest('.actions')?.classList.toggle('hidden',!canManageOperation);
2972 |  $('exportClientBalance').disabled=s.status!=='completed';
2973 |  $('exportClientBalance').title=s.status==='completed'?'متاح بعد اعتماد التسوية النهائية':'يتاح بعد إغلاق المهمة واعتماد التسوية';
2974 |  $('operationDetail').scrollIntoView({behavior:'smooth',block:'start'});
2975 |  await Promise.all([loadOperationTeam(),loadOperationMetrics(),loadOperationRecentEntries(),loadOperationImportHistory(),loadOperationExportHistory(),loadOperationReconciliation(),loadSessionWorkflow(s.id)]);
2976 | }
2977 | async function loadScopedOperationRows(table,columns,filterColumn,filterValue,orderColumn='id'){
2978 |  const pageSize=1000,maxRows=200000;let all=[],offset=0;
2979 |  while(offset<maxRows){
2980 |   let q=db.from(table).select(columns).eq(filterColumn,filterValue).order(orderColumn,{ascending:true}).range(offset,offset+pageSize-1);
2981 |   const {data,error}=await q;if(error)throw error;
2982 |   const page=data||[];all.push(...page);if(page.length<pageSize)return all;offset+=pageSize;
2983 |  }
2984 |  const {count,error}=await db.from(table).select('id',{count:'exact',head:true}).eq(filterColumn,filterValue);
2985 |  if(error)throw error;if((count||0)>maxRows)throw new Error('تعذر تحميل جميع بيانات العملية المطلوبة دفعة واحدة. ضيّق نطاق العرض ثم أعد المحاولة.');
2986 |  return all;
2987 | }
2988 |
2989 | async function loadOperationTeam(){
2990 |  const s=state.selectedSession;if(!s)return;
2991 |  const [assignments,members,links,teamResult]=await Promise.all([
2992 |   loadScopedOperationRows('count_assignments','id,member_id,location_id,status,assigned_at','session_id',s.id,'assigned_at'),
2993 |   loadScopedOperationRows('count_members','id,display_name,username,role,role_id,status','project_id',s.project_id,'display_name'),
2994 |   db.from('count_session_teams').select('id,team_id,status,created_at,removed_at').eq('project_id',s.project_id).eq('session_id',s.id).order('created_at',{ascending:false}),
2995 |   db.from('count_team_overview').select('*').eq('project_id',s.project_id).order('team_name')
2996 |  ]);
2997 |  if(links.error)throw links.error;if(teamResult.error)throw teamResult.error;
2998 |  const linkIds=(links.data||[]).map(x=>x.id);
2999 |  const snapshotResult=linkIds.length?await db.from('count_session_team_members').select('session_team_id,member_id,status').in('session_team_id',linkIds):{data:[],error:null};
3000 |  if(snapshotResult.error)throw snapshotResult.error;
```

# Admin Smart Search — source evidence

## Search inputs
Source: `countflow-admin.html:950-964` at main HEAD `1dd53b6f84eefabe01b3645a453bbd6c5cd80c02`.

```text
950:         <label for="operationEditSupervisorSearch">المشرف المسؤول عن العملية</label>
951:         <input id="operationEditSupervisorSearch" type="search" autocomplete="off" placeholder="ابحث باسم المشرف أو اسم المستخدم…">
952:         <div id="operationEditSupervisorSelected" class="cf-assignment-selected" aria-live="polite"></div>
953:         <div id="operationEditSupervisorResults" class="cf-assignment-results" role="radiogroup" aria-label="المشرفون المؤهلون"></div>
954:         <select id="operationEditSupervisor" hidden aria-hidden="true"><option value="">لا يوجد مشرف محدد</option></select>
955:         <div class="actions"><button id="operationEditClearSupervisor" type="button" class="soft">إلغاء تكليف المشرف</button></div>
956:         <small id="operationEditSupervisorStatus" class="hint" role="status" aria-live="polite">اختر مشرفاً نشطاً أو اترك الاختيار فارغاً لإلغاء التكليف عند الحفظ.</small>
957:        </div>
958:        <div class="cf-operation-unified-counters">
959: <div class="headrow"><div><h3>العدادون المسندون للعملية</h3><p class="hint">قائمة واحدة تجمع العدادات القادمة من الفرق والإسناد المباشر.</p></div><span id="operationEditUnifiedCounterCount" class="pill">0</span></div>
960: <div id="operationEditTeamRoster" class="tablewrap cf-operation-edit-roster" aria-live="polite"><div class="empty">جار تحميل قائمة العدادات الموحدة…</div></div>
961: <div class="actions"><button id="operationEditAddCounter" type="button" class="soft">+ إضافة عداد</button></div>
962: <div id="operationEditAddCounterPanel" class="panel hidden" style="margin-top:10px"><div class="field"><label for="operationEditUnifiedCounterSearch">البحث بين عدادات المشروع المؤهلين</label><input id="operationEditUnifiedCounterSearch" type="search" autocomplete="off" placeholder="اسم العداد أو اسم المستخدم…"></div><div id="operationEditUnifiedCounterResults" class="cf-assignment-results"></div></div>
963: <div id="operationEditSwitchPanel" class="panel hidden" style="margin-top:10px"><div class="headrow"><div><h4>تبديل العداد</h4><p id="operationEditSwitchCurrent" class="hint"></p></div><button id="operationEditSwitchCancel" type="button" class="soft">إلغاء</button></div><div class="field"><label for="operationEditSwitchSearch">العداد البديل من عضويات المشروع</label><input id="operationEditSwitchSearch" type="search" autocomplete="off" placeholder="ابحث عن عداد بديل…"></div><div id="operationEditSwitchResults" class="cf-assignment-results"></div></div>
964: <details id="operationEditTeamLinkTools" class="cf-operation-extra" style="margin-top:12px"><summary>+ ربط فريق عدادات</summary><div class="field"><label for="operationEditTeamsSearch">فرق العدادات المتاحة في المشروع</label><input id="operationEditTeamsSearch" type="search" autocomplete="off" placeholder="ابحث باسم الفريق أو الكود…"></div><div id="operationEditTeamsSelected" class="cf-assignment-selected" aria-live="polite"></div><div id="operationEditTeamsResults" class="cf-assignment-results" role="group" aria-label="فرق العدادات"></div><select id="operationEditsessionTeams" class="cf-team-select" multiple hidden aria-hidden="true"></select><small class="hint">أفراد الفرق المرتبطة يظهرون تلقائياً في القائمة الموحدة.</small></details>
```

## Counter candidate filtering
Source: `countflow-admin.html:4422-4444` at main HEAD `1dd53b6f84eefabe01b3645a453bbd6c5cd80c02`.

```text
4422: function operationEditCounterCandidateEmptyMessage(projectId,query=''){
4423:  const members=(state.allMembers||[]).filter(member=>member.project_id===projectId);
4424:  const accountActiveMembers=members.filter(member=>member.status==='active');
4425:  const eligible=accountActiveMembers.filter(memberHasCounterRole),available=eligible.filter(memberHasOperationAvailability);
4426:  if(!members.length)return 'لا توجد عضويات في هذا المشروع.';
4427:  if(!accountActiveMembers.length)return 'لا يوجد مستخدم نشط بعضوية متاحة؛ الحسابات الموقوفة أو العضويات الموقوفة لا تظهر للإسناد.';
4428:  if(!eligible.length)return 'لا توجد عضوية بدور «مسؤول الجرد» في هذا المشروع. الأدوار الوظيفية الأخرى لا تظهر في قائمة العدادين.';
4429:  if(!available.length)return 'مسؤولو الجرد المؤهلون مشغولون بعمليات جرد مفتوحة أخرى.';
4430:  return query?'لا توجد نتائج تطابق عبارة البحث.':'لا توجد نتائج متاحة.';
4431: }
4432: function operationEditEligibleCounterCandidates(excludeMemberId=null){
4433:  const session=state.operationEditSession;if(!session)return [];
4434:  const current=new Set((state.operationUnifiedCounterRows||[]).map(row=>row.member_id));
4435:  const supervisorUserId=(state.allMembers||[]).find(member=>member.id===session.supervisor_member_id)?.user_id||null;
4436:  return (state.allMembers||[]).filter(member=>member.project_id===session.project_id&&memberCanCount(member)&&member.id!==excludeMemberId&&!current.has(member.id)&&(!supervisorUserId||member.user_id!==supervisorUserId));
4437: }
4438: function operationEditRenderCounterCandidates(targetId,inputId,kind,excludeMemberId=null){
4439:  const host=$(targetId),query=String($(inputId)?.value||'').trim().toLocaleLowerCase('ar');if(!host)return;
4440:  const session=state.operationEditSession||state.selectedSession;
4441:  const rows=operationEditEligibleCounterCandidates(excludeMemberId).filter(member=>!query||[member.display_name,member.username,member.email].some(value=>String(value||'').toLocaleLowerCase('ar').includes(query))).slice(0,50);
4442:  const emptyMessage=query?'لا توجد نتائج مطابقة لعبارة البحث.':operationEditCounterCandidateEmptyMessage(session?.project_id,query);
4443:  host.innerHTML=rows.length?rows.map(member=>'<button type="button" class="cf-assignment-option" data-'+kind+'="'+esc(member.id)+'"><span class="cf-assignment-option-main"><strong>'+esc(member.display_name||member.username||'مسؤول جرد')+'</strong><small>'+esc(member.username||'')+'</small></span></button>').join(''):'<div class="cf-assignment-empty">'+esc(emptyMessage)+'</div>';
4444:  host.querySelectorAll('[data-'+kind+']').forEach(button=>button.onclick=()=>{const memberId=button.getAttribute('data-'+kind);if(kind==='unified-add')operationEditAddCounter(memberId).catch(error=>fail('تعذر إضافة مسؤول الجرد',error));else operationEditReplaceCounter(excludeMemberId,memberId).catch(error=>fail('تعذر تبديل مسؤول الجرد',error));});
```

## Smart picker filtering
Source: `countflow-admin.html:4486-4529` at main HEAD `1dd53b6f84eefabe01b3645a453bbd6c5cd80c02`.

```text
4486: function operationEditRenderSmartPicker(searchId,resultsId,selectedId,selectId,mode){
4487:   const search=$(searchId),results=$(resultsId),selectedBox=$(selectedId),select=$(selectId);
4488:   if(!search||!results||!selectedBox||!select)return;
4489:   const query=(search.value||'').trim().toLocaleLowerCase('ar');
4490:   const options=[...select.options].filter(option=>option.value).sort((a,b)=>a.textContent.trim().localeCompare(b.textContent.trim(),'ar',{numeric:true,sensitivity:'base'}));
4491:   const selected=options.filter(option=>option.selected);
4492:   const visible=options.filter(option=>!option.disabled&&(!query||option.textContent.toLocaleLowerCase('ar').includes(query)));
4493:   selectedBox.innerHTML=selected.length?selected.map(option=>'<button type="button" class="cf-assignment-chip" data-assignment-remove="'+esc(option.value)+'" aria-label="إزالة '+esc(option.textContent.trim())+'"><span>'+esc(option.textContent.trim())+'</span><span aria-hidden="true">×</span></button>').join():'<span class="hint">لا يوجد اختيار حالي.</span>';
4494:   selectedBox.querySelectorAll('[data-assignment-remove]').forEach(button=>button.onclick=()=>{
4495:    const option=[...select.options].find(row=>row.value===button.dataset.assignmentRemove);
4496:    if(!option)return;
4497:    if(mode==='single')select.value='';else option.selected=false;
4498:    operationEditRenderSmartPicker(searchId,resultsId,selectedId,selectId,mode);
4499:    if(mode==='single')select.dispatchEvent(new Event('change',{bubbles:true}));
4500:   });
4501:   if(!visible.length){
4502:    const projectId=state.operationEditSession?.project_id||state.selectedSession?.project_id;
4503:    const members=(state.allMembers||[]).filter(member=>member.project_id===projectId),accountActiveMembers=members.filter(member=>member.status==='active');
4504:    const eligible=accountActiveMembers.filter(memberHasSupervisorRole),available=eligible.filter(memberHasOperationAvailability);
4505:    const emptyMessage=selectId!=='operationEditSupervisor'||query?'لا توجد نتائج مطابقة لعبارة البحث.':
4506:     !members.length?'لا توجد عضويات في هذا المشروع.':
4507:     !accountActiveMembers.length?'لا يوجد مشرف حسابه نشط وعضويته متاحة للإسناد في هذا المشروع.':
4508:     !eligible.length?'لا توجد عضوية بدور «مشرف الجرد» بالصلاحيات المطلوبة في هذا المشروع.':
4509:     !available.length?'مشرفو الجرد المؤهلون مشغولون بعمليات جرد مفتوحة أخرى.':'لا توجد نتائج متاحة.';
4510:    results.innerHTML='<div class="cf-assignment-empty">'+esc(emptyMessage)+'</div>';return;
4511:   }
4512:   const maxResults=40,shown=visible.slice(0,maxResults);
4513:   const inputType=mode==='single'?'radio':'checkbox';
4514:   const inputName=mode==='single'?'operationEditSupervisorChoice':resultsId+'Choice';
4515:   results.innerHTML=shown.map(option=>{
4516:    const checked=option.selected?' checked':'',disabled=option.disabled?' disabled':'';
4517:    return '<label class="cf-assignment-option"><input type="'+inputType+'" name="'+inputName+'" value="'+esc(option.value)+'"'+checked+disabled+'><span class="cf-assignment-option-main"><strong>'+esc(option.textContent.trim())+'</strong></span></label>';
4518:   }).join()+(visible.length>maxResults?'<div class="cf-assignment-empty">تظهر أول '+maxResults.toLocaleString('ar-EG')+' نتيجة من '+visible.length.toLocaleString('ar-EG')+'؛ أضف حروفاً للبحث لتضييق النتائج.</div>':'');
4519:   results.querySelectorAll('input').forEach(input=>input.onchange=()=>{
4520:    if(mode==='single')select.value=input.value;
4521:    else{const option=[...select.options].find(row=>row.value===input.value);if(option)option.selected=input.checked;}
4522:    operationEditRenderSmartPicker(searchId,resultsId,selectedId,selectId,mode);
4523:    if(mode==='single')select.dispatchEvent(new Event('change',{bubbles:true}));
4524:   });
4525:  }
4526:  function operationEditRenderAllSmartPickers(){
4527:   operationEditRenderSmartPicker('operationEditSupervisorSearch','operationEditSupervisorResults','operationEditSupervisorSelected','operationEditSupervisor','single');
4528:   operationEditRenderSmartPicker('operationEditTeamsSearch','operationEditTeamsResults','operationEditTeamsSelected','operationEditsessionTeams','multiple');
4529:  }
```

## Input event bindings
Source: `countflow-admin.html:6816-6822` at main HEAD `1dd53b6f84eefabe01b3645a453bbd6c5cd80c02`.

```text
6816:    $('operationEditUnifiedCounterSearch').addEventListener('input',()=>operationEditRenderCounterCandidates('operationEditUnifiedCounterResults','operationEditUnifiedCounterSearch','unified-add'));
6817:    $('operationEditSwitchSearch').addEventListener('input',()=>operationEditRenderCounterCandidates('operationEditSwitchResults','operationEditSwitchSearch','unified-switch',state.operationEditSwitchMemberId));
6818:    $('operationEditAddCounter').onclick=operationEditOpenAddCounter;
6819:    $('operationEditSwitchCancel').onclick=()=>{$('operationEditSwitchPanel').classList.add('hidden');state.operationEditSwitchMemberId=null;};
6820:    $('operationEditForm').addEventListener('submit',saveOperationEdit);
6821:   $('operationEditSupervisorSearch').addEventListener('input',operationEditRenderAllSmartPickers);
6822:   $('operationEditTeamsSearch').addEventListener('input',operationEditRenderAllSmartPickers);
```


# Section 19: Final UI Binding and Startup Completion

**Line Range:** Lines 5401 to 5462 (Total: 62 lines)
**Purpose:** Completes final startup and UI binding logic, including final button decoration and operation selection.
**Contents:**
- Final startup/event sequence and deferred UI decoration.
- Button decoration helper `decorateButtons` and final selected-operation load.

---

## Verbatim Code

```text
5401 |   await loadGlobalOperations();await selectOperation(sessionId);
5402 |   const available=Number(created.client_products_available||0),attached=Number(created.client_products_attached||0),backfilled=Number(created.client_products_backfilled||0),already=Number(created.client_products_already_linked||0);
5403 |   const catalogSummary=available
5404 |    ? ' تم تجهيز '+available.toLocaleString('ar-EG')+' صنف من دليل العميل ('+(attached+backfilled).toLocaleString('ar-EG')+' ربط جديد، '+already.toLocaleString('ar-EG')+' موجود مسبقاً).'
5405 |    : ' لا توجد أصناف نشطة مرتبطة بالعميل بعد؛ يمكن استيرادها من تبويب الأصناف.';
5406 |   notify('تم إنشاء المهمة والفرع وإسناد الفريق داخل معاملة واحدة.'+catalogSummary+' لم تُسجل أي كميات أو حركة مخزون.');
5407 |  }catch(err){fail('تعذر إنشاء المهمة',err);}
5408 |  finally{setBusy(form,false);}
5409 | });
5410 | 
5411 |  
5412 |  document.querySelectorAll('.nav[data-tab],.nav-sub[data-subtab]').forEach(button=>button.addEventListener('click',()=>{
5413 |   const tab=button.dataset.tab||button.dataset.subtab;
5414 |   activateTab(tab);
5415 |   if(tab==='audit')loadAudit().catch(e=>fail('تعذر تحديث سجل التدقيق',e));
5416 |   if(tab==='license'&&state.platformOwner)loadLicenseSettings();
5417 |   if(tab==='clients'&&state.platformOwner)loadClients();
5418 |   if(tab==='roles'){renderRoles();loadRoleCatalog().catch(e=>fail('تعذر تحميل دليل الأدوار',e));}
5419 |   if(tab==='members')renderMembers();
5420 |   if(tab==='teams')loadTeams().catch(e=>fail('تعذر تحميل فرق العمل',e));
5421 |   if(tab==='products')switchCatalogView(state.catalogView||'global');
5422 |  }));
5423 |  const ownerOperationsTools=$('ownerOperationsTools');
5424 |  ownerOperationsTools?.addEventListener('toggle',()=>{
5425 |   if(ownerOperationsTools.open&&state.platformOwner)
5426 |    loadOwnerCockpit().catch(e=>fail('تعذر تحميل سجل العد والفروقات',e));
5427 |  });
5428 | $('refreshBtn').onclick=async()=>{try{await loadProjects();notify('تم تحديث البيانات من قاعدة CountFlow');}catch(e){fail('تعذر التحديث',e);}};
5429 | $('logoutBtn').onclick=async()=>{stopGlobalRealtime();await db.auth.signOut({scope:'local'});state.user=null;state.project=null;showLogin();};
5430 |
5431 | const buttonIconRules=[
5432 |  [/خروج/,'right-from-bracket'],[/دخول/,'right-to-bracket'],[/إزالة|حذف|إخراج/,'trash-can'],
5433 |  [/إلغاء/,'xmark'],[/تحديث|إعادة تحميل/,'arrows-rotate'],[/تصدير|تسليم رصيد/,'file-export'],
5434 |  [/استيراد|قراءة الملف|رفع/,'file-import'],[/بحث|تطبيق الفلاتر/,'filter'],
5435 |  [/معاينة|فتح|عرض|تفاصيل|مراجعة/,'eye'],[/بدء|تشغيل/,'play'],[/إيقاف/,'pause'],
5436 |  [/استئناف/,'rotate'],[/اعتماد|قبول|حفظ|حل التنبيه|إقرار/,'check'],
5437 |  [/كلمة المرور/,'key'],[/إعادة العد|إعادة/,'rotate'],[/تجاوز/,'triangle-exclamation'],
5438 |  [/التالي/,'chevron-left'],[/السابق/,'chevron-right'],[/طباعة/,'print'],
5439 |  [/إضافة|إنشاء/,'plus'],[/إسناد|الفريق|المستخدم/,'users'],[/جلسة|العملية|التكليف/,'clipboard-list'],
5440 |  [/صورة/,'image'],[/تفعيل/,'toggle-on'],[/دور/,'user-shield']
5441 | ];
5442 | function decorateButtons(root=document){
5443 |  const buttons=root?.matches?.('button')?[root]:Array.from(root?.querySelectorAll?.('button')||[]);
5444 |  for(const button of buttons){
5445 |   if(button.dataset.iconDecorated==='true')continue;
5446 |   const label=(button.textContent||'').replace(/\s+/g,' ').trim();
5447 |   const iconName=button.dataset.icon||(buttonIconRules.find(([pattern])=>pattern.test(label))||[])[1]||'circle-dot';
5448 |   const icon=document.createElement('i');icon.className='fa-solid fa-'+iconName+' cf-button-icon';icon.setAttribute('aria-hidden','true');
5449 |   button.prepend(icon);button.classList.add('has-icon');button.dataset.iconDecorated='true';
5450 |  }
5451 | }
5452 | decorateButtons(document);
5453 | if(window.MutationObserver){
5454 |  const buttonIconObserver=new MutationObserver(records=>{for(const record of records)for(const node of record.addedNodes)if(node.nodeType===1||node.nodeType===11)decorateButtons(node);});
5455 |  buttonIconObserver.observe(document.body,{childList:true,subtree:true});
5456 | }
5457 |
5458 | db.auth.onAuthStateChange((event,session)=>{if(event==='SIGNED_OUT'){stopGlobalRealtime();state.user=null;state.project=null;showLogin();}});
5459 | db.auth.getSession().then(({data,error})=>{if(error)throw error;if(!data.session)return;bootstrap().catch(e=>{console.error('[CountFlow Admin] bootstrap failed',e);if(state.user){showApp();fail('تعذر تحميل بعض بيانات النظام. تم الاحتفاظ بجلسة الدخول؛ أعد المحاولة من القسم المطلوب.',e);}else showLogin(friendlyErrorMessage(e));});}).catch(e=>{console.error('[CountFlow Admin] session restore failed',e);if(state.user){showApp();fail('تعذر استعادة بعض بيانات النظام. تم الاحتفاظ بجلسة الدخول؛ أعد المحاولة.',e);}else showLogin(friendlyErrorMessage(e));});
5460 |})();
5461 |</script>
5462 |</body></html>
```

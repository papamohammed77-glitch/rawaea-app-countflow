# Lines 3736-3984 (Total 249)
3736:  if(backing)backing.value=value;
3737:  return value;
3738: }
3739: function setGlobalBaseUnit(value='',preserveExisting=true){
3740:  const select=$('globalBaseUnitChoice'),backing=$('globalBaseUnit');
3741:  if(!select||!backing)return;
3742:  const current=String(value||'').trim(),unitClass=$('globalUnitClass')?.value||'other';
3743:  const choices=CF_BASE_UNIT_SUGGESTIONS[unitClass]||[];
3744:  const legacy=!!(preserveExisting&&current&&!choices.includes(current));
3745:  select.innerHTML='<option value="">اختر الوحدة الأساسية</option>'+choices.map(item=>'<option value="'+esc(item)+'">'+esc(item)+'</option>').join('')+(legacy?'<option value="'+esc(current)+'" data-legacy="true">'+esc(current)+' — وحدة محفوظة من سجل سابق</option>':'');
3746:  select.value=current&&(choices.includes(current)||legacy)?current:'';
3747:  backing.value=select.value;
3748:  const hint=$('globalBaseUnitHint');
3749:  if(hint)hint.textContent=unitClass==='mass'?'وحدات الكتلة المتاحة: كجم، جرام، ملجم، طن، رطل وغيرها من الوحدات المعتمدة.':unitClass==='count'?'وحدات العدد المتاحة: قطعة، علبة، كرتونة، عبوة وغيرها.':'اختر وحدة من القائمة المقيدة حسب نمط القياس؛ القيم القديمة تظهر للقراءة والتحرير فقط.';
3750: }
3751: function setClientBaseUnit(value='',preserveExisting=true){
3752:  const select=$('clientProductUnit');if(!select)return;
3753:  const current=String(value||'').trim(),unitClass=$('clientUnitClass')?.value||'other';
3754:  const choices=CF_BASE_UNIT_SUGGESTIONS[unitClass]||[];
3755:  const legacy=!!(preserveExisting&&current&&!choices.includes(current));
3756:  select.innerHTML='<option value="">اختر الوحدة الأساسية</option>'+choices.map(item=>'<option value="'+esc(item)+'">'+esc(item)+'</option>').join('')+(legacy?'<option value="'+esc(current)+'" data-legacy="true">'+esc(current)+' — وحدة محفوظة</option>':'');
3757:  select.value=current&&(choices.includes(current)||legacy)?current:'';
3758: }
3759: function bindGlobalBaseUnitSelector(){
3760:  const select=$('globalBaseUnitChoice'),unitClass=$('globalUnitClass'),clientUnitClass=$('clientUnitClass');
3761:  if(!select||select.dataset.bound==='true')return;
3762:  select.dataset.bound='true';
3763:  select.addEventListener('change',()=>getGlobalBaseUnitValue());
3764:  unitClass?.addEventListener('change',()=>{
3765:   const current=getGlobalBaseUnitValue(),dimension=inferProductUnitClass(current);
3766:   const keep=current&&(CF_BASE_UNIT_SUGGESTIONS[unitClass.value]||[]).includes(current);
3767:   setGlobalBaseUnit(keep?current:(unitClass.value==='mass'?'كجم':''),false);
3768:  });
3769:  clientUnitClass?.addEventListener('change',()=>{
3770:   const current=$('clientProductUnit')?.value||'';
3771:   const choices=CF_BASE_UNIT_SUGGESTIONS[clientUnitClass.value]||[];
3772:   setClientBaseUnit(choices.includes(current)?current:'',false);
3773:  });
3774: }
3775: function updateCatalogFilterSummary(){
3776:  const summary=$('catalogFilterSummary');if(!summary)return;
3777:  const view=state.catalogView==='project'?'أصناف التكليف الحالي':'كل الأصناف';
3778:  const client=$('catalogClientScope');
3779:  const clientName=client?.selectedOptions?.[0]?.textContent?.trim()||'غير محددة';
3780:  const statusLabels={active:'النشطة',inactive:'الموقوفة',all:'كل الحالات'};
3781:  const status=statusLabels[$('catalogStatusFilter')?.value||'active']||'النشطة';
3782:  const category=String($('catalogCategoryFilter')?.value||'').trim();
3783:  const term=String($('catalogSearch')?.value||'').trim();
3784:  const parts=[view];
3785:  if(state.catalogView==='global')parts.push('بيانات المؤسسة: '+clientName);
3786:  else if(state.project?.client_id)parts.push('المؤسسة المرتبطة: '+clientName);
3787:  parts.push('الحالة: '+status);
3788:  if(category)parts.push('التصنيف: '+category);
3789:  if(term)parts.push('بحث: '+term.slice(0,28)+(term.length>28?'…':''));
3790:  summary.textContent=parts.join(' · ');
3791: }
3792: function syncCatalogScopeControls(){
3793:  const select=$('catalogClientScope');if(!select)return;
3794:  const projectMode=state.catalogView==='project';
3795:  if(projectMode){
3796:   const projectClient=state.project?.client_id||'';
3797:   select.value=projectClient;
3798:   state.catalogClientId=projectClient||null;
3799:  }else if(state.catalogClientId!==undefined){
3800:   select.value=state.catalogClientId||'';
3801:  }
3802:  select.disabled=projectMode;
3803:  // The client-scope selector remains fully functional; helper prose is intentionally not rendered.
3804:  updateCatalogFilterSummary();
3805: }
3806: function switchCatalogView(view){
3807:   const allowed=['global','project'];state.catalogView=allowed.includes(view)?view:'global';
3808:   syncCatalogScopeControls();
3809:   $('catalogGlobalView').classList.toggle('hidden',state.catalogView!=='global');
3810:   $('projectProductsView').classList.toggle('hidden',state.catalogView!=='project');
3811:   $('itemsListWorkspace').classList.remove('hidden');
3812:   $('projectProductScopeNotice').classList.toggle('hidden',!!state.project);
3813:   $('projectProductsContent').classList.toggle('hidden',!state.project);
3814:   $('catalogProductEditor').classList.add('hidden');
3815:   if($('catalogMode'))$('catalogMode').value=state.catalogView;
3816:   if(state.catalogView==='project'){
3817:    renderProductImportSessions();
3818:    if(state.project)loadProductsPage(1,$('catalogSearch')?.value.trim()||'').catch(e=>fail('تعذر تحميل أصناف ملف التكليف',e));
3819:   }else{
3820:    refreshClientCatalogPermission().then(()=>loadCatalog()).catch(e=>fail('تعذر تحميل دليل الأصناف الموحد',e));
3821:   }
3822:  }
3823:  async function attachClientCatalogProductToProject(clientProductId,button=null){
3824:  const project=state.project,clientId=state.catalogClientId;
3825:  if(!project?.id||!project.client_id)return notify('ملف التكليف الحالي غير مرتبط بمؤسسة؛ لا يمكن ربط أصناف دليل المؤسسة به.',true);
3826:  if(clientId!==project.client_id)return notify('اختر نفس المؤسسة المرتبطة بملف التكليف قبل الإضافة.',true);
3827:  if(!state.platformOwner&&!state.canManageClientCatalog)return notify('لا تملك صلاحية إدارة دليل المؤسسة.',true);
3828:  if((state.sessions||[]).some(item=>['active','paused','review'].includes(item.status)))return notify('قائمة الأصناف مقفلة أثناء جلسة جرد نشطة أو متوقفة أو قيد المراجعة. أتمم الجلسة أولاً.',true);
3829:  const mapping=(state.catalogClientRows||[]).find(item=>item.id===clientProductId&&item.is_active);
3830:  if(!mapping)return notify('مواءمة المؤسسة غير نشطة أو لم تعد متاحة. حدّث الدليل ثم أعد المحاولة.',true);
3831:  const product=(state.catalogProducts||[]).find(item=>item.id===mapping.catalog_product_id);
3832:  if(!product||!product.is_active)return notify('الصنف غير نشط أو لم يعد متاحاً.',true);
3833:  const projectId=project.id;
3834:  if(button)button.disabled=true;
3835:  try{
3836:   const {data,error}=await db.rpc('count_attach_catalog_product',{
3837:    p_project_id:projectId,p_client_product_id:clientProductId,p_expected_qty:null
3838:   });
3839:   if(error)throw error;
3840:   if(state.project?.id!==projectId)return;
3841:   await loadProductsPage(1,state.productQuery||'');
3842:   $('kProducts').textContent=String(state.productTotal||0);
3843:   notify(data?.already_linked
3844:    ?'هذا الصنف مرتبط بالفعل بملف التكليف؛ لم يُنشأ سجل مكرر.'
3845:    :'تم إضافة الصنف ونسخ وحدته الأساسية ووحداته البديلة وباركوداتها إلى أصناف التكليف. لم يُنشأ رصيد مرجعي أو حركة جرد.');
3846:  }catch(error){
3847:   fail('تعذر ربط صنف المؤسسة بملف التكليف',error);
3848:  }finally{if(button)button.disabled=false;}
3849: }
3850: function updateCatalogImportActions(){
3851:  const client=state.catalogClientId?state.clients.find(item=>item.id===state.catalogClientId&&item.status==='active'):null;
3852:  const target=$('clientCatalogImportTarget');if(target)target.textContent=client?'وجهة الاستيراد: '+client.name+' · مطابقة أو إنشاء وربط تلقائي.':'وجهة الاستيراد: غير مرتبط بمؤسسة.';
3853: }
3854: function bindCatalogImportActions(){
3855:  $('clientCatalogImportPreview').onclick=previewClientCatalogImport;$('clientCatalogImportCommit').onclick=commitClientCatalogImport;$('clientCatalogImportReset').onclick=resetClientCatalogImport;
3856: }
3857: function openItemsImportModal(){
3858:  const modal=$('itemsImportModal');
3859:  if(state.catalogView==='project'){
3860:   if(!state.project)return notify('اختر ملف التكليف أولاً.',true);
3861:   $('clientCatalogImportContext').classList.add('hidden');$('projectProductImportContext').classList.remove('hidden');
3862:   $('itemsImportContext').textContent='الوجهة: التكليف الحالي؛ الكمية المرجعية والموقع والجلسة تبقى في مسار الاستيراد التشغيلي.';
3863:   modal.classList.remove('hidden');$('projectProductImportTools').open=true;$('productImportFile').focus();return;
3864:  }
3865:  if(!state.platformOwner)return notify('استيراد الأصناف متاح لمالك المنصة فقط.',true);
3866:  const client=state.catalogClientId?state.clients.find(item=>item.id===state.catalogClientId&&item.status==='active'):null;
3867:  if(state.catalogClientId&&!client)return notify('المؤسسة المحددة غير نشطة. غيّر النطاق إلى غير مرتبط أو اختر مؤسسة نشطة.',true);
3868:  if(client&&!state.canManageClientCatalog)return notify('لا تملك صلاحية إدارة أصناف المؤسسة.',true);
3869:  $('projectProductImportContext').classList.add('hidden');$('clientCatalogImportContext').classList.remove('hidden');
3870:  $('clientCatalogImportTarget').textContent=client?'وجهة الاستيراد: '+client.name+'.':'وجهة الاستيراد: غير مرتبط بمؤسسة.';
3871:  $('itemsImportContext').textContent=client?'الوجهة: '+client.name+'؛ تتم مطابقة الصنف أو إنشاؤه ثم ربطه.':'الوجهة: غير مرتبط؛ تتم مطابقة الصنف أو إنشاؤه دون مواءمة مؤسسة.';
3872:  modal.classList.remove('hidden');$('clientCatalogImportTools').open=true;$('clientCatalogImportFile').focus();
3873: }
3874: function closeItemsImportModal(){$('itemsImportModal').classList.add('hidden');}
3875: $('catalogImportOpen').onclick=openItemsImportModal;
3876: $('itemsImportClose').onclick=closeItemsImportModal;
3877: $('itemsImportModal').addEventListener('click',event=>{if(event.target===$('itemsImportModal'))closeItemsImportModal();});
3878: function resetItemUnitsEditor(units=[]){
3879:  const host=$('itemUnitsEditor');if(!host)return;
3880:  const rows=productUnitRows(Array.isArray(units)?units:[]).map(u=>({name:String(u?.name||''),factor:String(u?.factor_to_base??u?.conversion_factor??u?.factor??''),barcode:String(u?.barcode||'')}));
3881:  host.innerHTML=(rows.length?rows:[{name:'',factor:'',barcode:''}]).map(u=>'<div class="product-unit-row" data-item-unit-row><div class="field"><label>اسم الوحدة</label><input data-item-unit-name maxlength="40" value="'+esc(u.name)+'"></div><div class="field"><label>معامل التحويل</label><input data-item-unit-factor type="number" min="0.000001" step="0.000001" value="'+esc(u.factor)+'"></div><div class="field"><label>باركود الوحدة (اختياري)</label><input data-item-unit-barcode maxlength="120" value="'+esc(u.barcode)+'"></div><button type="button" class="danger" data-item-unit-remove>إزالة</button></div>').join('');
3882:  host.querySelectorAll('[data-item-unit-remove]').forEach(b=>b.onclick=()=>{b.closest('[data-item-unit-row]')?.remove();if(!host.querySelector('[data-item-unit-row]'))resetItemUnitsEditor([]);});
3883: }
3884: function readItemUnits(baseUnit,primaryBarcode){
3885:  const host=$('itemUnitsEditor'),units=[],names=new Set(),codes=new Set([String(primaryBarcode||'').toLowerCase()]);
3886:  for(const row of host.querySelectorAll('[data-item-unit-row]')){
3887:   const name=row.querySelector('[data-item-unit-name]').value.trim(),raw=row.querySelector('[data-item-unit-factor]').value.trim(),barcode=row.querySelector('[data-item-unit-barcode]').value.trim();
3888:   if(!name&&!raw&&!barcode)continue;
3889:   if(!name||!raw)throw new Error('أكمل اسم الوحدة ومعامل التحويل.');
3890:   const key=normalizeUnitName(name),factor=Number(raw);
3891:   if(key===normalizeUnitName(baseUnit)||names.has(key))throw new Error('الوحدة البديلة مكررة أو تطابق وحدة الأساس.');
3892:   if(!Number.isFinite(factor)||factor<=0||factor>1000000000)throw new Error('معامل التحويل غير صالح.');
3893:   const item={name,factor_to_base:factor};
3894:   if(barcode){const normalized=barcode.toLowerCase();if(codes.has(normalized))throw new Error('لا يمكن تكرار الباركود بين الصنف ووحداته.');item.barcode=barcode;item.barcode_type=cfResolveBarcodeType(barcode,'AUTO');codes.add(normalized);}
3895:   names.add(key);units.push(item);
3896:  }
3897:  return units;
3898: }
3899: function renderItemBaseUnits(current='',method=null){
3900:  const type=method||$('itemCountingMethod')?.value||'count',choices=CF_BASE_UNIT_SUGGESTIONS[type]||CF_BASE_UNIT_SUGGESTIONS.count,select=$('itemBaseUnit');
3901:  if(!select)return;
3902:  const value=String(current||'').trim(),legacy=value&&!choices.includes(value);
3903:  select.innerHTML='<option value="">اختر وحدة الأساس</option>'+choices.map(x=>'<option value="'+esc(x)+'">'+esc(x)+'</option>').join('')+(legacy?'<option value="'+esc(value)+'" data-legacy="true">'+esc(value)+' — وحدة محفوظة سابقاً</option>':'');
3904:  select.value=value||'';
3905: }
3906: function renderItemCategories(current=''){
3907:  const select=$('itemCategory');if(!select)return;
3908:  const values=[...new Set([...(CF_PRODUCT_CATEGORY_SUGGESTIONS||[]),...(state.catalogProducts||[]).map(x=>x?.category).filter(Boolean),current].filter(Boolean))].sort((a,b)=>a.localeCompare(b,'ar'));
3909:  select.innerHTML='<option value="">بدون تصنيف</option>'+values.map(x=>'<option value="'+esc(x)+'">'+esc(x)+'</option>').join('');select.value=current||'';
3910: }
3911: function generateInternalItemBarcode(){const bytes=new Uint8Array(16);crypto.getRandomValues(bytes);return 'CFI-'+Array.from(bytes,x=>x.toString(16).padStart(2,'0')).join('').toUpperCase();}
3912: function setItemBarcodeStatus(){
3913:  const code=String($('itemBarcode')?.value||'').trim(),status=$('itemBarcodeStatus');if(!status)return;
3914:  if(!code){status.dataset.state='empty';status.textContent='';return;}
3915:  try{const type=cfResolveBarcodeType(code,'AUTO');status.dataset.state=type==='INTERNAL'?'internal':'valid';status.textContent=type==='INTERNAL'?'معرّف CountFlow داخلي.':'تم التحقق من صيغة الباركود ورقم التحقق عند الحاجة.';}
3916:  catch(error){status.dataset.state='invalid';status.textContent='الباركود غير صالح: '+String(error?.message||error);}
3917: }
3918: function resetItemImagePreview(){if(state.itemImagePreviewUrl){URL.revokeObjectURL(state.itemImagePreviewUrl);state.itemImagePreviewUrl=null;}$('itemImagePreview').classList.add('hidden');$('itemImagePreviewImg').removeAttribute('src');$('itemImageFile').value='';}
3919: function showItemImagePreview(url,title,note){if(!url)return;$('itemImagePreviewImg').src=url;$('itemImagePreviewTitle').textContent=title||'صورة الصنف';$('itemImagePreviewNote').textContent=note||'ستحفظ الصورة في مساحة CountFlow الخاصة.';$('itemImagePreview').classList.remove('hidden');}
3920: async function resolveItemIdentity(barcode,name,clientId,projectId,projectProductId=null,catalogProductId=null,sku=null,clientSku=null){
3921:  const {data,error}=await db.rpc('count_resolve_item_identity_scoped',{
3922:   p_barcode:barcode||null,p_sku:sku||null,p_client_sku:clientSku||null,
3923:   p_client_id:clientId||null,p_project_id:projectId||null,
3924:   p_project_product_id:projectProductId||null,p_catalog_product_id:catalogProductId||null
3925:  });
3926:  if(error)throw error;return data||{status:'NOT_FOUND',matches:[]};
3927: }
3928: async function showItemIdentityConflict(){
3929:  const message='تعذر تحديد سجل واحد مطابق لهذا الصنف. لم يتم الحفظ لتجنب إنشاء نسخة أو تعديل سجل غير محدد. ارجع إلى قائمة الأصناف وابحث بالباركود أو كود الصنف، ثم افتح السجل الموجود للتعديل. إذا استمر التعارض، اطلب مراجعة مسؤول النظام.';
3930:  if(window.Swal?.fire)await Swal.fire({icon:'warning',title:'تعذر تحديد الصنف',text:message,confirmButtonText:'حسناً'});
3931:  else notify(message,true);
3932: }
3933: async function openItemEditor(product=null,projectProduct=null){
3934:  if(projectProduct&&projectProduct.catalog_product_id&&!product){
3935:   const loaded=await db.from('count_catalog_products').select('id,canonical_sku,barcode,name,category,base_unit,units,is_active,image_storage_path').eq('id',projectProduct.catalog_product_id).maybeSingle();
3936:   if(loaded.error)throw loaded.error;product=loaded.data||null;
3937:  }
3938:  const projectMode=state.catalogView==='project'&&!!state.project?.id,projectId=projectMode?state.project.id:null;
3939:  const requestedClient=projectMode?(state.project?.client_id||null):(state.catalogClientId||null);
3940:  let mapping=null,canEditClient=false;
3941:  if(requestedClient){
3942:   if(state.platformOwner)canEditClient=true;
3943:   else{const perm=await db.rpc('count_has_client_permission',{p_client_id:requestedClient,p_permission_code:'catalog.manage'});if(perm.error)throw perm.error;canEditClient=perm.data===true;}
3944:   if(product){const m=await db.from('count_client_products').select('id,client_id,catalog_product_id,client_sku,client_barcode,name_override,is_active').eq('client_id',requestedClient).eq('catalog_product_id',product.id).maybeSingle();if(m.error)throw m.error;mapping=m.data||null;}
3945:  }
3946:  state.itemEditorContext={clientId:canEditClient?requestedClient:null,projectId,projectProductId:projectProduct?.id||null,canEditClient};
3947:  state.itemMethodTouched=false;state.itemImageCleared=false;state.itemLegacyUnitClass=null;
3948:  $('itemId').value=product?.id||'';$('itemProjectProductId').value=projectProduct?.id||'';
3949:  $('itemSku').value=product?.canonical_sku||projectProduct?.sku||'';
3950:  $('itemName').value=product?.name||projectProduct?.name||'';
3951:  $('itemBarcode').value=product?.barcode||projectProduct?.barcode||'';
3952:  $('itemClientSku').value=mapping?.client_sku||'';$('itemClientBarcode').value=mapping?.client_barcode||'';$('itemClientName').value=mapping?.name_override||'';
3953:  const units=product?.units||projectProduct?.units||[],baseUnit=product?.base_unit||projectProduct?.base_unit||'',meta=readProductUnitMeta(units,baseUnit),stored=meta.unit_class||'count';
3954:  if(!['count','mass','volume'].includes(stored))state.itemLegacyUnitClass=stored;
3955:  $('itemCountingMethod').value=['count','mass','volume'].includes(stored)?stored:'count';
3956:  renderItemBaseUnits(baseUnit,state.itemLegacyUnitClass||$('itemCountingMethod').value);renderItemCategories(product?.category||projectProduct?.category||'');
3957:  resetItemUnitsEditor(units);$('itemImagePath').value=product?.image_storage_path||'';
3958:  $('itemClientFields').classList.toggle('hidden',!state.itemEditorContext.clientId);
3959:  $('itemBarcodeStatus').dataset.state=$('itemBarcode').value?'valid':'empty';$('itemBarcodeStatus').textContent='';
3960:  resetItemImagePreview();
3961:  if(product?.image_storage_path&&String(product.image_storage_path).startsWith('catalog/products/'+product.id+'/')){
3962:   const image=await db.storage.from('counting-product-images').createSignedUrl(product.image_storage_path,3600);
3963:   if(!image.error&&image.data?.signedUrl)showItemImagePreview(image.data.signedUrl,'الصورة الحالية للصنف','صورة محفوظة في مساحة CountFlow الخاصة.');
3964:  }
3965:  $('itemEditorTitle').textContent=product||projectProduct?'تعديل الصنف':'إضافة صنف';
3966:  $('itemsListWorkspace').classList.add('hidden');$('catalogProductEditor').classList.remove('hidden');window.scrollTo({top:0,behavior:'smooth'});
3967: }
3968: function closeItemEditor(){stopItemBarcodeCamera();$('catalogProductEditor').classList.add('hidden');$('itemsListWorkspace').classList.remove('hidden');resetItemImagePreview();}
3969: function resetProductForm(){closeItemEditor();}
3970: async function openUnifiedCatalogItem(product){if(product)await openItemEditor(product,null);}
3971: async function editProduct(id){const p=(state.products||[]).find(x=>x.id===id);if(p)await openItemEditor(null,p);}
3972: async function removeUnusedCatalogImageObject(path,catalogProductId){
3973:  if(!path||!catalogProductId||!String(path).startsWith('catalog/products/'+catalogProductId+'/'))return;
3974:  const [projectRefs,clientRefs]=await Promise.all([
3975:   db.from('count_products').select('id',{count:'exact',head:true}).eq('image_url',path),
3976:   db.from('count_client_products').select('id',{count:'exact',head:true}).eq('image_storage_path_override',path)
3977:  ]);
3978:  if(projectRefs.error||clientRefs.error){console.warn('Old catalogue image retained because references could not be verified',projectRefs.error||clientRefs.error);return;}
3979:  if(Number(projectRefs.count||0)>0||Number(clientRefs.count||0)>0)return;
3980:  const removed=await db.storage.from('counting-product-images').remove([path]);
3981:  if(removed.error)console.warn('Old catalogue image cleanup needs review',removed.error);
3982: }
3983: async function saveItemFromEditor(event){
3984:  event?.preventDefault();const form=$('itemEditorForm');if(!form)return;setBusy(form,true);
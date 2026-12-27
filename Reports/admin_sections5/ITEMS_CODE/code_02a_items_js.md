# Project items loader and renderer
> Verbatim source excerpts from main; no app source edits.
### countflow-admin.html:1201-1282

```javascript
 async function loadProductsPage(page=1,query=state.productQuery){
  if(!state.project)return;
  return withTableSkeletons([['itemsTable',7,7]],async()=>{
   const pid=state.project.id,requestToken=++state.productImageToken,limit=100,q=String(query||'').trim().replace(/[(),]/g,' ').replace(/[%_]/g,' ').slice(0,100);
   let request=db.from('count_products').select('*',{count:'exact'}).eq('project_id',pid);
   if(q)request=request.or(['name','sku','barcode'].map(k=>k+'.ilike.%'+q+'%').join(','));const category=$('catalogCategoryFilter')?.value.trim();if(category)request=request.ilike('category','%'+category+'%');const status=$('catalogStatusFilter')?.value||'active';if(status==='active')request=request.eq('is_active',true);else if(status==='inactive')request=request.eq('is_active',false);
   const {data,error,count}=await request.order('name',{ascending:true}).order('id',{ascending:true}).range((Math.max(1,page)-1)*limit,Math.max(1,page)*limit-1);
   if(error)throw error;
   if(state.project?.id!==pid||state.productImageToken!==requestToken)return;
   state.productImageUrls.clear();
   await loadProductImageUrls(data||[],pid,requestToken);
   if(state.project?.id!==pid||state.productImageToken!==requestToken)return;
   state.products=data||[];state.productTotal=count||0;state.productPage=Math.max(1,page);state.productQuery=query||'';state.productScrollTop=0;
   renderProducts();
  });
 }

 function isCatalogProductImagePath(reference,catalogProductId){
  const value=String(reference??''),prefix='catalog/products/'+String(catalogProductId||'')+'/';
  if(!catalogProductId||!value.startsWith(prefix))return false;
  const filename=value.slice(prefix.length);
  return /^[A-Za-z0-9][A-Za-z0-9._-]{0,180}$/.test(filename)&&/\.(jpg|jpeg|png)$/i.test(filename);
 }
 function isProjectProductImagePath(reference,projectId,catalogProductId=null){
  const value=String(reference??''),prefix=String(projectId||'')+'/products/';
  if(projectId&&value.startsWith(prefix)){
   const filename=value.slice(prefix.length);
   return /^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$/.test(filename)&&/\.(jpg|jpeg|png)$/i.test(filename);
  }
  return isCatalogProductImagePath(value,catalogProductId);
 }
 function safeExternalProductImageUrl(reference){
  const value=String(reference??'').trim();
  try{
   const url=new URL(value);
   if(url.protocol!=='https:'||!url.hostname||url.username||url.password||/[\\\s]/.test(value)
      ||/\/storage\/v1\/object\/sign\//i.test(url.pathname)||url.searchParams.has('token')||url.searchParams.has('expiresIn'))return '';
   return url.href;
  }catch(_){return ''}
 }
 async function loadProductImageUrls(rows,projectId,token){
  const paths=[...new Set((rows||[]).filter(p=>
   isProjectProductImagePath(p.image_url,projectId,p.catalog_product_id)
  ).map(p=>String(p.image_url||'').trim()))];
  if(!paths.length)return;
  const {data,error}=await db.storage.from('counting-product-images').createSignedUrls(paths,3600);
  if(error){console.warn('Product image signing failed',error);return;}
  if(state.project?.id!==projectId||state.productImageToken!==token)return;
  for(const item of data||[])if(item.path&&item.signedUrl)state.productImageUrls.set(projectId+'|'+item.path,item.signedUrl);
 }
 function productImageDisplayUrl(product){
  const reference=String(product?.image_url||'').trim();
  const externalUrl=safeExternalProductImageUrl(reference);
  if(externalUrl)return externalUrl;
  const projectId=state.project?.id||'';
  if(!isProjectProductImagePath(reference,projectId,product?.catalog_product_id))return '';
  return state.productImageUrls.get(projectId+'|'+reference)||'';
 }

 function renderProducts(){
 const rows=state.products||[],pageSize=100,totalPages=Math.max(1,Math.ceil(state.productTotal/pageSize)),windowSize=30,rowHeight=76;
 state.productPage=Math.min(Math.max(1,state.productPage),totalPages);
 const first=Math.min(Math.max(0,Math.floor((state.productScrollTop||0)/rowHeight)),Math.max(0,rows.length-windowSize)),visible=rows.slice(first,first+windowSize);
 const rowHtml=x=>{
  const imageUrl=productImageDisplayUrl(x),hasImageReference=Boolean(String(x.image_url||'').trim());
  const units=productUnitRows(Array.isArray(x.units)?x.units:[]),unitSummary=units.length?units.length+' وحدات بديلة':'';
  const image=imageUrl?'<a class="product-image-link" href="'+esc(imageUrl)+'" target="_blank" rel="noopener noreferrer" aria-label="فتح صورة '+esc(x.name||'الصنف')+'"><img class="product-thumb" data-product-image="1" src="'+esc(imageUrl)+'" alt="'+esc(x.name||'صورة الصنف')+'" loading="lazy" decoding="async" referrerpolicy="no-referrer"></a>':'<span class="product-image-placeholder">'+(hasImageReference?'الصورة غير متاحة':'بدون صورة')+'</span>';
  const actions='<button class="soft" data-edit-product="'+esc(x.id)+'" type="button">تعديل</button> <button class="'+(x.is_active?'danger':'soft')+'" data-toggle-product="'+esc(x.id)+'" type="button">'+(x.is_active?'إيقاف':'تفعيل')+'</button>';
  const linkStatus=x.catalog_product_id?'مرتبط':'غير مرتبط';
  return '<tr tabindex="0" role="button" data-open-project-product="'+esc(x.id)+'" aria-label="فتح الصنف '+esc(x.name||'')+'"><td>'+image+'</td><td><b>'+esc(x.name||'اسم غير متوفر')+'</b></td><td><span dir="ltr">'+esc(x.barcode||'—')+'</span></td><td>'+esc(x.base_unit||'—')+(unitSummary?'<span class="sub">'+unitSummary+'</span>':'')+'</td><td>'+esc(x.category||'—')+'</td><td>'+esc(linkStatus)+'</td><td>'+statusPill(x.is_active?'active':'paused')+'<div class="cf-inline-actions">'+actions+'</div></td></tr>';
 };
 const top=first*rowHeight,bottom=Math.max(0,(rows.length-first-visible.length)*rowHeight);
 $('productCount').textContent=state.productTotal.toLocaleString('ar-EG')+' صنف';
 $('itemsTable').innerHTML=rows.length?'<div id="productVirtualScroller" style="max-height:520px;overflow:auto;position:relative"><table><thead><tr><th>الصورة</th><th><button type="button" class="table-sort" data-sort-catalog="canonical_sku">اسم الصنف</button></th><th>الباركود</th><th>الوحدة</th><th>التصنيف</th><th>حالة الارتباط</th><th>الحالة</th></tr></thead><tbody>'+(top?'<tr aria-hidden="true"><td colspan="7" style="height:'+top+'px;padding:0;border:0"></td></tr>':'')+visible.map(x=>rowHtml(x)).join('')+(bottom?'<tr aria-hidden="true"><td colspan="7" style="height:'+bottom+'px;padding:0;border:0"></td></tr>':'')+'</tbody></table></div>':'<div class="empty">لا توجد نتائج مطابقة.</div>';
 $('itemsTable').querySelectorAll('[data-product-image]').forEach(img=>img.addEventListener('error',()=>{const fallback=document.createElement('span');fallback.className='product-image-placeholder';fallback.textContent='الصورة غير متاحة';(img.closest('.product-image-link')||img).replaceWith(fallback);},{once:true}));
 $('itemsPagination').innerHTML=state.productTotal>pageSize?'<span class="hint">إجمالي '+state.productTotal.toLocaleString('ar-EG')+' صنف</span><button type="button" class="soft" data-product-page="'+Math.max(1,state.productPage-1)+'" '+(state.productPage===1?'disabled':'')+'>السابق</button><button type="button" class="soft" data-product-page="'+Math.min(totalPages,state.productPage+1)+'" '+(state.productPage===totalPages?'disabled':'')+'>التالي</button>':'';
 const scroller=$('productVirtualScroller');if(scroller){scroller.scrollTop=state.productScrollTop||0;scroller.onscroll=()=>{state.productScrollTop=scroller.scrollTop;renderProducts();};}
 $('itemsTable').querySelectorAll('[data-open-project-product]').forEach(row=>{const open=()=>editProduct(row.dataset.openProjectProduct).catch(e=>fail('تعذر فتح الصنف',e));row.addEventListener('click',e=>{if(e.target.closest('button,a,input,select'))return;open();});row.addEventListener('keydown',e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();open();}});});
 $('itemsTable').querySelectorAll('[data-edit-product]').forEach(b=>b.onclick=e=>{e.stopPropagation();editProduct(b.dataset.editProduct).catch(err=>fail('تعذر فتح الصنف',err));});
 $('itemsTable').querySelectorAll('[data-toggle-product]').forEach(b=>b.onclick=e=>{e.stopPropagation();toggleProduct(b.dataset.toggleProduct).catch(err=>fail('تعذر تحديث حالة الصنف',err));});
 $('itemsPagination').querySelectorAll('[data-product-page]').forEach(b=>b.onclick=()=>loadProductsPage(Number(b.dataset.productPage),state.productQuery).catch(e=>fail('تعذر تحميل صفحة الأصناف',e)));
}
```

# Section 5: Project, Location and Product Data Loading

**Line Range:** Lines 1201 to 1500 (Total: 300 lines)
**Purpose:** Implements project and location data loading plus project and product-row rendering and import-session support.
**Contents:**
- Project and location loaders: `loadProjectLocations`, `loadProjectData`, `renderProject`, and `loadProjectRows`.
- Product import-session rendering and project/product data presentation.
- Virtual product listing element `productVirtualScroller`.

---

## Verbatim Code

```text
1201 |  function exportFormatLabel(s){return String(s||'').toLowerCase()==='csv'?'CSV':'Excel';}
1202 |  function resultStatusLabel(s){return statusName(s);}
1203 | function date(v){return v?new Date(v).toLocaleString('ar-EG'):'—';}
1204 | async function loadProjectLocations(projectId){
1205 |  if(!projectId)return [];
1206 |  const rows=[],pageSize=500;let offset=0;
1207 |  while(true){
1208 |   const {data,error}=await db.from('count_locations').select('id,project_id,parent_id,location_type,code,name,sort_order,created_at').eq('project_id',projectId).order('sort_order',{ascending:true}).order('created_at',{ascending:true}).order('id',{ascending:true}).range(offset,offset+pageSize-1);
1209 |   if(error)throw new Error('تعذر تحميل فروع ومواقع العميل: '+error.message);
1210 |   const page=data||[];rows.push(...page);
1211 |   if(page.length<pageSize)break;
1212 |   offset+=pageSize;
1213 |  }
1214 |  return rows;
1215 | }
1216 | async function loadProjectData(){
1217 |  if(!state.project){clearProjectViews();return;}
1218 |  return withTableSkeletons([['memberTable',5,6],['locationTable',5,4],['sessionTable',5,6]],async()=>{
1219 |   const pid=state.project.id;
1220 |   const [members,locations,sessions]=await Promise.all([
1221 |    db.from('count_members').select('id,user_id,display_name,username,role,role_id,status,last_seen_at,created_at').eq('project_id',pid).order('created_at',{ascending:false}).limit(500),
1222 |    loadProjectLocations(pid),
1223 |    db.from('count_sessions').select('id,project_id,name,status,supervisor_member_id,started_at,closed_at,created_at,updated_at,sync_barrier_version,queue_barrier_action,queue_barrier_run_id,queue_barrier_requested_at').eq('project_id',pid).order('created_at',{ascending:false}).limit(200)
1224 |   ]);
1225 |   for(const [label,res] of [['الأعضاء',members],['الجلسات',sessions]])if(res.error)throw new Error(label+': '+res.error.message);
1226 |   state.products=[];state.productTotal=0;state.members=members.data||[];state.locations=locations;state.sessions=sessions.data||[];
1227 |   state.productPage=1;state.productQuery=$('catalogSearch').value.trim();state.productScrollTop=0;
1228 |   renderProject();
1229 |   await Promise.all([loadProductsPage(1,state.productQuery),loadAudit(),loadProductImportHistory()]);
1230 |   if(state.workflowSessionId&&state.sessions.some(x=>x.id===state.workflowSessionId))await loadSessionWorkflow(state.workflowSessionId);
1231 |  });
1232 | }
1233 |
1234 | function renderProductImportSessions(){
1235 |  const select=$('productImportSession');if(!select)return;
1236 |  const keep=select.value;
1237 |  const eligible=(state.sessions||[]).filter(s=>['planned','active','paused','review'].includes(s.status));
1238 |  select.innerHTML='<option value="">بيانات الأصناف فقط</option>'+eligible.map(s=>'<option value="'+s.id+'">'+esc(s.name)+' · '+esc(statusName(s.status))+'</option>').join('');
1239 |  if(eligible.some(s=>s.id===keep))select.value=keep;
1240 | }
1241 | function renderProject(){
1242 |  const p=state.project;$('projectSummary').innerHTML='<b>'+esc(p.name)+'</b><p class="muted">الكود: '+esc(p.code)+'</p><p>الحالة: '+statusPill(p.status)+'</p><p class="hint">تم الإنشاء '+date(p.created_at)+'</p>';
1243 |  $('kProducts').textContent=state.productTotal;$('kMembers').textContent=state.members.filter(x=>x.status==='active').length;$('kSessions').textContent=state.sessions.length;
1244 |  $('productCount').textContent=state.productTotal+' صنف';renderProductImportSessions();renderProducts();renderMembers();renderRoles();renderLocations();renderSessions();renderRecent();
1245 | }
1246 | function loadProjectRows(table,columns,projectId,orderColumn,pageSize=500){
1247 |  return (async()=>{const all=[];let offset=0;while(true){const {data,error}=await db.from(table).select(columns).eq('project_id',projectId).order(orderColumn,{ascending:true}).range(offset,offset+pageSize-1);if(error)throw error;const page=data||[];all.push(...page);if(all.length>200000)throw new Error('تعذر تحميل جميع بيانات التكليف المطلوبة. أعد المحاولة أو تواصل مع الدعم.');if(page.length<pageSize)break;offset+=pageSize;}return all;})();
1248 | }
1249 | async function loadProductsPage(page=1,query=state.productQuery){
1250 |  if(!state.project)return;
1251 |  return withTableSkeletons([['itemsTable',7,7]],async()=>{
1252 |   const pid=state.project.id,requestToken=++state.productImageToken,limit=100,q=String(query||'').trim().replace(/[(),]/g,' ').replace(/[%_]/g,' ').slice(0,100);
1253 |   let request=db.from('count_products').select('*',{count:'exact'}).eq('project_id',pid);
1254 |   if(q)request=request.or(['name','sku','barcode'].map(k=>k+'.ilike.%'+q+'%').join(','));const category=$('catalogCategoryFilter')?.value.trim();if(category)request=request.ilike('category','%'+category+'%');const status=$('catalogStatusFilter')?.value||'active';if(status==='active')request=request.eq('is_active',true);else if(status==='inactive')request=request.eq('is_active',false);
1255 |   const {data,error,count}=await request.order('name',{ascending:true}).order('id',{ascending:true}).range((Math.max(1,page)-1)*limit,Math.max(1,page)*limit-1);
1256 |   if(error)throw error;
1257 |   if(state.project?.id!==pid||state.productImageToken!==requestToken)return;
1258 |   state.productImageUrls.clear();
1259 |   await loadProductImageUrls(data||[],pid,requestToken);
1260 |   if(state.project?.id!==pid||state.productImageToken!==requestToken)return;
1261 |   state.products=data||[];state.productTotal=count||0;state.productPage=Math.max(1,page);state.productQuery=query||'';state.productScrollTop=0;
1262 |   renderProducts();
1263 |  });
1264 | }
1265 |
1266 | function isCatalogProductImagePath(reference,catalogProductId){
1267 |  const value=String(reference??''),prefix='catalog/products/'+String(catalogProductId||'')+'/';
1268 |  if(!catalogProductId||!value.startsWith(prefix))return false;
1269 |  const filename=value.slice(prefix.length);
1270 |  return /^[A-Za-z0-9][A-Za-z0-9._-]{0,180}$/.test(filename)&&/\.(jpg|jpeg|png)$/i.test(filename);
1271 | }
1272 | function isProjectProductImagePath(reference,projectId,catalogProductId=null){
1273 |  const value=String(reference??''),prefix=String(projectId||'')+'/products/';
1274 |  if(projectId&&value.startsWith(prefix)){
1275 |   const filename=value.slice(prefix.length);
1276 |   return /^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$/.test(filename)&&/\.(jpg|jpeg|png)$/i.test(filename);
1277 |  }
1278 |  return isCatalogProductImagePath(value,catalogProductId);
1279 | }
1280 | function safeExternalProductImageUrl(reference){
1281 |  const value=String(reference??'').trim();
1282 |  try{
1283 |   const url=new URL(value);
1284 |   if(url.protocol!=='https:'||!url.hostname||url.username||url.password||/[\\\s]/.test(value)
1285 |      ||/\/storage\/v1\/object\/sign\//i.test(url.pathname)||url.searchParams.has('token')||url.searchParams.has('expiresIn'))return '';
1286 |   return url.href;
1287 |  }catch(_){return ''}
1288 | }
1289 | async function loadProductImageUrls(rows,projectId,token){
1290 |  const paths=[...new Set((rows||[]).filter(p=>
1291 |   isProjectProductImagePath(p.image_url,projectId,p.catalog_product_id)
1292 |  ).map(p=>String(p.image_url||'').trim()))];
1293 |  if(!paths.length)return;
1294 |  const {data,error}=await db.storage.from('counting-product-images').createSignedUrls(paths,3600);
1295 |  if(error){console.warn('Product image signing failed',error);return;}
1296 |  if(state.project?.id!==projectId||state.productImageToken!==token)return;
1297 |  for(const item of data||[])if(item.path&&item.signedUrl)state.productImageUrls.set(projectId+'|'+item.path,item.signedUrl);
1298 | }
1299 | function productImageDisplayUrl(product){
1300 |  const reference=String(product?.image_url||'').trim();
1301 |  const externalUrl=safeExternalProductImageUrl(reference);
1302 |  if(externalUrl)return externalUrl;
1303 |  const projectId=state.project?.id||'';
1304 |  if(!isProjectProductImagePath(reference,projectId,product?.catalog_product_id))return '';
1305 |  return state.productImageUrls.get(projectId+'|'+reference)||'';
1306 | }
1307 |
1308 | function renderProducts(){
1309 | const rows=state.products||[],pageSize=100,totalPages=Math.max(1,Math.ceil(state.productTotal/pageSize)),windowSize=30,rowHeight=76;
1310 | state.productPage=Math.min(Math.max(1,state.productPage),totalPages);
1311 | const first=Math.min(Math.max(0,Math.floor((state.productScrollTop||0)/rowHeight)),Math.max(0,rows.length-windowSize)),visible=rows.slice(first,first+windowSize);
1312 | const rowHtml=x=>{
1313 |  const imageUrl=productImageDisplayUrl(x),hasImageReference=Boolean(String(x.image_url||'').trim());
1314 |  const units=productUnitRows(Array.isArray(x.units)?x.units:[]),unitSummary=units.length?units.length+' وحدات بديلة':'';
1315 |  const image=imageUrl?'<a class="product-image-link" href="'+esc(imageUrl)+'" target="_blank" rel="noopener noreferrer" aria-label="فتح صورة '+esc(x.name||'الصنف')+'"><img class="product-thumb" data-product-image="1" src="'+esc(imageUrl)+'" alt="'+esc(x.name||'صورة الصنف')+'" loading="lazy" decoding="async" referrerpolicy="no-referrer"></a>':'<span class="product-image-placeholder">'+(hasImageReference?'الصورة غير متاحة':'بدون صورة')+'</span>';
1316 |  const actions='<button class="soft" data-edit-product="'+esc(x.id)+'" type="button">تعديل</button> <button class="'+(x.is_active?'danger':'soft')+'" data-toggle-product="'+esc(x.id)+'" type="button">'+(x.is_active?'إيقاف':'تفعيل')+'</button>';
1317 |  const linkStatus=x.catalog_product_id?'مرتبط':'غير مرتبط';
1318 |  return '<tr tabindex="0" role="button" data-open-project-product="'+esc(x.id)+'" aria-label="فتح الصنف '+esc(x.name||'')+'"><td>'+image+'</td><td><b>'+esc(x.name||'اسم غير متوفر')+'</b></td><td><span dir="ltr">'+esc(x.barcode||'—')+'</span></td><td>'+esc(x.base_unit||'—')+(unitSummary?'<span class="sub">'+unitSummary+'</span>':'')+'</td><td>'+esc(x.category||'—')+'</td><td>'+esc(linkStatus)+'</td><td>'+statusPill(x.is_active?'active':'paused')+'<div class="cf-inline-actions">'+actions+'</div></td></tr>';
1319 | };
1320 | const top=first*rowHeight,bottom=Math.max(0,(rows.length-first-visible.length)*rowHeight);
1321 | $('productCount').textContent=state.productTotal.toLocaleString('ar-EG')+' صنف';
1322 | $('itemsTable').innerHTML=rows.length?'<div id="productVirtualScroller" style="max-height:520px;overflow:auto;position:relative"><table><thead><tr><th>الصورة</th><th><button type="button" class="table-sort" data-sort-catalog="canonical_sku">اسم الصنف</button></th><th>الباركود</th><th>الوحدة</th><th>التصنيف</th><th>حالة الارتباط</th><th>الحالة</th></tr></thead><tbody>'+(top?'<tr aria-hidden="true"><td colspan="7" style="height:'+top+'px;padding:0;border:0"></td></tr>':'')+visible.map(x=>rowHtml(x)).join('')+(bottom?'<tr aria-hidden="true"><td colspan="7" style="height:'+bottom+'px;padding:0;border:0"></td></tr>':'')+'</tbody></table></div>':'<div class="empty">لا توجد نتائج مطابقة.</div>';
1323 | $('itemsTable').querySelectorAll('[data-product-image]').forEach(img=>img.addEventListener('error',()=>{const fallback=document.createElement('span');fallback.className='product-image-placeholder';fallback.textContent='الصورة غير متاحة';(img.closest('.product-image-link')||img).replaceWith(fallback);},{once:true}));
1324 | $('itemsPagination').innerHTML=state.productTotal>pageSize?'<span class="hint">إجمالي '+state.productTotal.toLocaleString('ar-EG')+' صنف</span><button type="button" class="soft" data-product-page="'+Math.max(1,state.productPage-1)+'" '+(state.productPage===1?'disabled':'')+'>السابق</button><button type="button" class="soft" data-product-page="'+Math.min(totalPages,state.productPage+1)+'" '+(state.productPage===totalPages?'disabled':'')+'>التالي</button>':'';
1325 | const scroller=$('productVirtualScroller');if(scroller){scroller.scrollTop=state.productScrollTop||0;scroller.onscroll=()=>{state.productScrollTop=scroller.scrollTop;renderProducts();};}
1326 | $('itemsTable').querySelectorAll('[data-open-project-product]').forEach(row=>{const open=()=>editProduct(row.dataset.openProjectProduct).catch(e=>fail('تعذر فتح الصنف',e));row.addEventListener('click',e=>{if(e.target.closest('button,a,input,select'))return;open();});row.addEventListener('keydown',e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();open();}});});
1327 | $('itemsTable').querySelectorAll('[data-edit-product]').forEach(b=>b.onclick=e=>{e.stopPropagation();editProduct(b.dataset.editProduct).catch(err=>fail('تعذر فتح الصنف',err));});
1328 | $('itemsTable').querySelectorAll('[data-toggle-product]').forEach(b=>b.onclick=e=>{e.stopPropagation();toggleProduct(b.dataset.toggleProduct).catch(err=>fail('تعذر تحديث حالة الصنف',err));});
1329 | $('itemsPagination').querySelectorAll('[data-product-page]').forEach(b=>b.onclick=()=>loadProductsPage(Number(b.dataset.productPage),state.productQuery).catch(e=>fail('تعذر تحميل صفحة الأصناف',e)));
1330 |}
1331 |
1332 | function memberCanCount(member){
1333 |  if(!member||member.status!=='active')return false;
1334 |  const full=(state.allMembers||[]).find(x=>x.id===member.id)||member;
1335 |  const permissions=new Set(full.application_permissions||[]);
1336 |  const role=state.roles.find(r=>r.id===member.role_id);
1337 |  if(permissions.has('app.supervisor.access')||role?.role_key==='supervisor')return false;
1338 |  if(permissions.has('app.counter.access'))return true;
1339 |  return Boolean(role&&role.is_active&&role.scope==='project'&&role.role_key!=='supervisor'
1340 |    &&state.rolePermissions.get(member.role_id)?.has('count.entry.create'));
1341 | }
1342 | function memberCanSupervise(member){
1343 |  if(!member||member.status!=='active')return false;
1344 |  const full=(state.allMembers||[]).find(x=>x.id===member.id)||member;
1345 |  const permissions=new Set(full.application_permissions||[]);
1346 |  return permissions.has('app.supervisor.access')
1347 |    &&permissions.has('team.manage')
1348 |    &&permissions.has('operation.read');
1349 | }
1350 | function canSetOperationSupervisor(projectId){
1351 |  if(state.platformOwner)return true;
1352 |  const actor=(state.allMembers||[]).find(x=>x.project_id===projectId&&x.user_id===state.user?.id&&x.status==='active');
1353 |  const permissions=new Set(actor?.application_permissions||[]);
1354 |  return Boolean(actor&&permissions.has('app.admin.access')&&!permissions.has('app.supervisor.access')
1355 |    &&state.memberManageProjects?.has(projectId)&&state.operationManageProjects?.has(projectId));
1356 | }
1357 | function teamStatusName(status){return ({active:'نشط',paused:'متوقف مؤقتاً',archived:'مؤرشف'})[status]||status||'—';}
1358 | async function loadTeams(preferredProjectId=null){
1359 |  const ids=state.projects.map(p=>p.id).filter(Boolean);
1360 |  if(!ids.length){state.teamRows=[];renderTeams();return;}
1361 |  const rows=[];let offset=0,pageSize=500;
1362 |  while(true){
1363 |   const {data,error}=await db.from('count_team_overview').select('*').in('project_id',ids).order('created_at',{ascending:false}).range(offset,offset+pageSize-1);
1364 |   if(error)throw error;
1365 |   const page=data||[];rows.push(...page);if(page.length<pageSize)break;offset+=pageSize;
1366 |  }
1367 |  state.teamRows=rows;
1368 |  const projectOptions='<option value="">كل ملفات التكليف</option>'+state.projects.map(p=>'<option value="'+esc(p.id)+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');
1369 |  const currentFilter=$('teamProjectFilter')?.value||'';
1370 |  if($('teamProjectFilter')){$('teamProjectFilter').innerHTML=projectOptions;if(ids.includes(currentFilter))$('teamProjectFilter').value=currentFilter;else if(preferredProjectId&&ids.includes(preferredProjectId))$('teamProjectFilter').value=preferredProjectId;}
1371 |  if($('teamProject')){$('teamProject').innerHTML='<option value="">اختر ملف التكليف</option>'+state.projects.map(p=>'<option value="'+esc(p.id)+'">'+esc(p.name)+' · '+esc(p.code)+'</option>').join('');const p=preferredProjectId||state.project?.id;if(p&&ids.includes(p))$('teamProject').value=p;}
1372 |  const projectForKpi=$('teamProjectFilter')?.value||null;
1373 |  const {data:kpiData,error:kpiError}=await db.rpc('count_admin_platform_kpis',{p_project_id:projectForKpi});
1374 |  if(kpiError)console.warn('[CountFlow Admin] team KPI query failed',kpiError);
1375 |  const kpi=Array.isArray(kpiData)?(kpiData[0]||{}):(kpiData||{});
1376 |  $('teamsTotalCount').textContent=rows.length.toLocaleString('ar-EG');
1377 |  $('teamsActiveCount').textContent=rows.filter(x=>x.status==='active').length.toLocaleString('ar-EG');
1378 |  $('teamsActiveOperations').textContent=rows.reduce((n,x)=>n+Number(x.active_operations||0),0).toLocaleString('ar-EG');
1379 |  $('teamsActiveMembers').textContent=Number(kpi.active_team_people??0).toLocaleString('ar-EG');
1380 |  renderTeams();
1381 |  if(state.teamSelectedId&&rows.some(x=>x.team_id===state.teamSelectedId))await loadTeamDetail(state.teamSelectedId);
1382 | }
1383 | function renderTeams(){
1384 |  if(!$('teamTable'))return;
1385 |  const projectId=$('teamProjectFilter')?.value||'',status=$('teamStatusFilter')?.value||'',q=($('teamSearch')?.value||'').trim().toLowerCase();
1386 |  const rows=(state.teamRows||[]).filter(t=>{
1387 |   const p=state.projects.find(x=>x.id===t.project_id);
1388 |   return (!projectId||t.project_id===projectId)&&(!status||t.status===status)&&(!q||[t.team_name,t.team_code,p?.name,p?.code].some(v=>String(v||'').toLowerCase().includes(q)));
1389 |  });
1390 |  $('teamTable').innerHTML=rows.length?'<table><thead><tr><th>الفريق</th><th>ملف التكليف</th><th>الأعضاء المؤهلون</th><th>العمليات النشطة</th><th>العمليات المكتملة</th><th>أحداث العد</th><th>الحالة</th><th>إدارة</th></tr></thead><tbody>'+rows.map(t=>{
1391 |   const p=state.projects.find(x=>x.id===t.project_id);
1392 |   const canManage=state.memberManageProjects?.has(t.project_id);
1393 |   const actions='<div class="cf-team-table-actions"><button type="button" class="soft" data-open-team="'+esc(t.team_id)+'">الأعضاء والأداء</button>'+(canManage&&t.status==='active'?'<button type="button" class="soft" data-pause-team="'+esc(t.team_id)+'">إيقاف</button>':'')+(canManage&&t.status!=='archived'?'<button type="button" class="danger" data-archive-team="'+esc(t.team_id)+'">أرشفة</button>':'')+'</div>';
1394 |   return '<tr><td><b>'+esc(t.team_name)+'</b><span class="sub">'+esc(t.team_code)+'</span></td><td>'+esc(p?.name||'—')+'</td><td>'+Number(t.active_members||0).toLocaleString('ar-EG')+'</td><td>'+Number(t.active_operations||0).toLocaleString('ar-EG')+'</td><td>'+Number(t.completed_operations||0).toLocaleString('ar-EG')+'</td><td>'+Number(t.entry_events||0).toLocaleString('ar-EG')+'</td><td>'+statusPill(t.status==='active'?'active':t.status==='paused'?'paused':'completed')+' <small>'+esc(teamStatusName(t.status))+'</small></td><td>'+actions+'</td></tr>';
1395 |  }).join('')+'</tbody></table>':'<div class="empty">لا توجد فرق تطابق المرشحات. أنشئ فريقاً أو غيّر نطاق البحث.</div>';
1396 |  $('teamTable').querySelectorAll('[data-open-team]').forEach(b=>b.onclick=()=>loadTeamDetail(b.dataset.openTeam).catch(e=>fail('تعذر تحميل أعضاء الفريق',e)));
1397 |  $('teamTable').querySelectorAll('[data-pause-team]').forEach(b=>b.onclick=()=>setTeamStatus(b.dataset.pauseTeam,'paused'));
1398 |  $('teamTable').querySelectorAll('[data-archive-team]').forEach(b=>b.onclick=()=>setTeamStatus(b.dataset.archiveTeam,'archived'));
1399 | }
1400 | async function loadTeamDetail(teamId){
1401 |  const team=state.teamRows.find(x=>x.team_id===teamId);if(!team)return notify('الفريق غير موجود في النطاق الحالي.',true);
1402 |  state.teamSelectedId=teamId;
1403 |  const {data,error}=await db.from('count_team_members').select('id,member_id,team_role,status,created_at,updated_at').eq('team_id',teamId).order('created_at',{ascending:true});
1404 |  if(error)throw error;
1405 |  state.teamRosterRows=data||[];
1406 |  const project=state.projects.find(p=>p.id===team.project_id);
1407 |  $('teamDetailPanel').classList.remove('hidden');
1408 |  $('teamDetailTitle').textContent=team.team_name;
1409 |  $('teamDetailMeta').textContent=team.team_code+' · '+(project?.name||'ملف التكليف')+' · '+teamStatusName(team.status);
1410 |  $('teamDetailMembers').textContent=Number(team.active_members||0).toLocaleString('ar-EG');
1411 |  $('teamDetailAssignedOperations').textContent=Number(team.assigned_operations||0).toLocaleString('ar-EG');
1412 |  $('teamDetailActiveOperations').textContent=Number(team.active_operations||0).toLocaleString('ar-EG');
1413 |  $('teamDetailEntries').textContent=Number(team.entry_events||0).toLocaleString('ar-EG');
1414 |  const activeMemberIds=new Set(state.teamRosterRows.filter(x=>x.status==='active').map(x=>x.member_id));
1415 |  const options=(state.allMembers||[]).filter(m=>m.project_id===team.project_id&&memberCanCount(m)&&!activeMemberIds.has(m.id));
1416 |  $('teamMemberSelect').innerHTML=options.length?options.map(m=>'<option value="'+esc(m.id)+'">'+esc(m.display_name)+' · '+esc(m.username)+' · '+esc(roleName(m.role,m.role_id))+'</option>').join(''):'<option value="" disabled>لا يوجد أعضاء مؤهلون جدد للإضافة</option>';
1417 |  const map=new Map((state.allMembers||[]).map(m=>[m.id,m]));
1418 |  $('teamRosterTable').innerHTML=state.teamRosterRows.length?'<table><thead><tr><th>المستخدم</th><th>الدور في الفريق</th><th>حالة العضوية</th><th>تاريخ الإضافة</th><th>إجراء</th></tr></thead><tbody>'+state.teamRosterRows.map(tm=>{
1419 |   const m=map.get(tm.member_id)||{};
1420 |   const canManage=state.memberManageProjects?.has(team.project_id);
1421 |   const roleControl=canManage&&tm.status==='active'?'<select class="cf-team-roster-role" data-team-member-role="'+esc(tm.member_id)+'"><option value="member" '+(tm.team_role==='member'?'selected':'')+'>عضو</option><option value="leader" '+(tm.team_role==='leader'?'selected':'')+'>قائد فريق</option></select>':esc(tm.team_role==='leader'?'قائد فريق':'عضو');
1422 |   const action=canManage&&tm.status==='active'?'<button type="button" class="danger" data-remove-team-member="'+esc(tm.member_id)+'">إزالة من الفريق</button>': '—';
1423 |   return '<tr><td><b>'+esc(m.display_name||'عضو غير معروف')+'</b><span class="sub">'+esc(m.username||'')+' · '+esc(roleName(m.role,m.role_id))+'</span></td><td>'+roleControl+'</td><td>'+statusPill(tm.status==='active'?'active':'paused')+' <small>'+esc(tm.status)+'</small></td><td>'+date(tm.created_at)+'</td><td>'+action+'</td></tr>';
1424 |  }).join('')+'</tbody></table>':'<div class="empty">لم تتم إضافة أعضاء لهذا الفريق بعد.</div>';
1425 |  $('teamMemberSelect').disabled=!state.memberManageProjects?.has(team.project_id)||team.status!=='active';
1426 |  $('teamAddMembers').disabled=!state.memberManageProjects?.has(team.project_id)||team.status!=='active';
1427 |  $('teamPauseButton').disabled=!state.memberManageProjects?.has(team.project_id)||team.status!=='active';
1428 |  $('teamArchiveButton').disabled=!state.memberManageProjects?.has(team.project_id)||team.status==='archived';
1429 |  $('teamPauseButton').textContent=team.status==='paused'?'الفريق متوقف':'إيقاف مؤقت';
1430 |  $('teamPauseButton').disabled=team.status!=='active'||!state.memberManageProjects?.has(team.project_id);
1431 |  $('teamArchiveButton').disabled=team.status==='archived'||!state.memberManageProjects?.has(team.project_id);
1432 |  $('teamRosterTable').querySelectorAll('[data-team-member-role]').forEach(sel=>sel.onchange=async()=>{
1433 |   try{const {error}=await db.rpc('count_team_set_member_role',{p_team_id:teamId,p_member_id:sel.dataset.teamMemberRole,p_team_role:sel.value});if(error)throw error;notify('تم تحديث دور العضو داخل الفريق.');await loadTeams(team.project_id);}
1434 |   catch(e){fail('تعذر تحديث دور العضو',e);await loadTeamDetail(teamId);}
1435 |  });
1436 |  $('teamRosterTable').querySelectorAll('[data-remove-team-member]').forEach(btn=>btn.onclick=async()=>{
1437 |   if(!await confirmAction('إزالة هذا العضو من قائمة الفريق المستقبلية؟ لن تتغير لقطة العضوية في العمليات السابقة.',{title:'إزالة عضو من الفريق',confirmText:'إزالة'}))return;
1438 |   try{const {error}=await db.rpc('count_team_remove_member',{p_team_id:teamId,p_member_id:btn.dataset.removeTeamMember});if(error)throw error;notify('تمت إزالة العضو من الفريق مع الحفاظ على سجلات العمليات السابقة.');await loadTeams(team.project_id);}
1439 |   catch(e){fail('تعذر إزالة العضو من الفريق',e);}
1440 |  });
1441 |  $('teamDetailPanel').scrollIntoView({behavior:'smooth',block:'nearest'});
1442 | }
1443 | async function setTeamStatus(teamId,status){
1444 |  const team=state.teamRows.find(x=>x.team_id===teamId);if(!team)return;
1445 |  const label=status==='archived'?'أرشفة الفريق':'إيقاف الفريق مؤقتاً';
1446 |  if(!await confirmAction((status==='archived'?'أرشفة':'إيقاف')+' "'+team.team_name+'"؟ سيتم الحفاظ على العضويات والعمليات السابقة ولن تُحذف البيانات.',{title:label,confirmText:status==='archived'?'أرشفة':'إيقاف'}))return;
1447 |  try{const {error}=await db.rpc('count_team_set_status',{p_team_id:teamId,p_status:status});if(error)throw error;notify(status==='archived'?'تمت أرشفة الفريق دون حذف تاريخه.':'تم إيقاف الفريق مؤقتاً.');await loadTeams(team.project_id);}
1448 |  catch(e){fail('تعذر تغيير حالة الفريق',e);}
1449 | }
1450 | async function createTeamFromForm(e){
1451 |  e.preventDefault();const projectId=$('teamProject').value,name=$('teamName').value.trim(),description=$('teamDescription').value.trim();
1452 |  if(!projectId||!name)return notify('اختر ملف التكليف واكتب اسم الفريق.',true);
1453 |  if(!state.memberManageProjects?.has(projectId))return notify('لا تملك صلاحية إدارة فرق هذا الملف.',true);
1454 |  const form=e.currentTarget;setBusy(form,true);
1455 |  try{const {data,error}=await db.rpc('count_team_create',{p_project_id:projectId,p_name:name,p_description:description||null});if(error)throw error;
1456 |   form.reset();$('teamProject').value=projectId;notify('تم إنشاء الفريق '+(data?.code||'')+' بنجاح.');await loadTeams(projectId);if(data?.id)await loadTeamDetail(data.id);
1457 |  }catch(err){fail('تعذر إنشاء الفريق',err);}finally{setBusy(form,false);}
1458 | }
1459 | async function addMembersToTeam(){
1460 |  const team=state.teamRows.find(x=>x.team_id===state.teamSelectedId);if(!team)return;
1461 |  const memberIds=[...$('teamMemberSelect').selectedOptions].map(o=>o.value).filter(Boolean);
1462 |  if(!memberIds.length)return notify('اختر عضواً واحداً على الأقل.',true);
1463 |  try{const {data,error}=await db.rpc('count_team_add_members',{p_team_id:team.team_id,p_member_ids:memberIds});if(error)throw error;notify('تمت إضافة '+Number(data?.added_or_reactivated||memberIds.length)+' عضو إلى الفريق.');await loadTeams(team.project_id);}
1464 |  catch(e){fail('تعذر إضافة أعضاء الفريق',e);}
1465 | }
1466 |
1467 | function accountAppLinks(account){
1468 |  const codes=new Set(account.application_permissions||[]),links=[];
1469 |  const defaultRole=state.roles.find(r=>r.id===account.role_id);
1470 |  const supervisorEntryOnly=account.status==='active'&&defaultRole?.is_active&&defaultRole.scope==='project'&&defaultRole.client_id===null&&state.rolePermissions.get(defaultRole.id)?.has('app.supervisor.access')&&!codes.has('app.supervisor.access');
1471 |  if(codes.has('app.admin.access')){
1472 |   const screens=[];
1473 |   if(codes.has('operation.read')||codes.has('operation.manage'))screens.push('العمليات');
1474 |   if(codes.has('team.read')||codes.has('team.manage'))screens.push('الفريق');
1475 |   if(codes.has('control.read'))screens.push('المراقبة');
1476 |   links.push('<a class="link" href="./countflow-admin.html" target="_blank">النظام الأم'+(screens.length?' ('+screens.join('، ')+')':'')+'</a>');
1477 |  }
1478 |  if(codes.has('app.supervisor.access'))links.push('<a class="link" href="./Countflow-supervisor.html" target="_blank">تطبيق المشرف</a>');
1479 |  else if(supervisorEntryOnly)links.push('<a class="link" href="./Countflow-supervisor.html" target="_blank">تطبيق المشرف (دخول الحساب فقط)</a>');
1480 |  if(codes.has('app.counter.access'))links.push('<a class="link" href="./countflow.html" target="_blank">تطبيق العد</a>');
1481 |  if(codes.has('app.monitoring.access'))links.push('<a class="link" href="./countflow-control.html" target="_blank">تطبيق المراقبة</a>');
1482 |  return links.join(' · ')||'—';
1483 | }
1484 | function renderAccountDirectory(){
1485 |  const all=state.allAccounts||[],q=$('memberSearch')?.value.trim().toLowerCase()||'';
1486 |  const projectFilter=$('memberProjectFilter')?.value||'',statusFilter=$('memberStatusFilter')?.value||'';
1487 |  $('memberTotalCount').textContent=all.length;
1488 |  $('memberActiveCount').textContent=all.filter(x=>x.status==='active').length;
1489 |  $('memberPausedCount').textContent=all.filter(x=>x.status==='paused').length;
1490 |  $('memberCustomCount').textContent=all.filter(x=>x.role_id&&!state.roles.some(r=>r.id===x.role_id&&r.is_system)).length;
1491 |  const rows=all.filter(account=>{
1492 |   const assignments=Array.isArray(account.project_assignments)?account.project_assignments:[];
1493 |   const projectMatch=!projectFilter||(projectFilter==='__unlinked__'?!assignments.length:assignments.some(p=>p.project_id===projectFilter));
1494 |   const textMatch=[account.display_name,account.email,account.role_name,account.role_key].some(v=>String(v||'').toLowerCase().includes(q))
1495 |    ||assignments.some(p=>[p.project_name,p.project_code].some(v=>String(v||'').toLowerCase().includes(q)));
1496 |   return projectMatch&&textMatch&&(!statusFilter||account.status===statusFilter);
1497 |  });
1498 |  const globalRoles=(state.roles||[]).filter(r=>r.scope==='project'&&r.client_id===null&&r.is_active);
1499 |  $('memberTable').innerHTML=rows.length?'<table><thead><tr><th>الاسم</th><th>البريد الإلكتروني</th><th>الدور</th><th>التطبيقات المسموحة</th><th>العمليات المرتبط بها</th><th>الحالة</th><th>إدارة الحساب</th></tr></thead><tbody>'+rows.map(account=>{
1500 |   const assignments=Array.isArray(account.project_assignments)?account.project_assignments:[];
```

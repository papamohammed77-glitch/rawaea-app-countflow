# Operation Preview scanner and live results

**Source:** `countflow-admin.html` — lines 3835–4010.

```javascript
003835 |  async function previewOperation(){
003836 |   const s=state.selectedSession,p=state.project;if(!s||!p)return;
003837 |   const win=window.open('','_blank');if(!win)return notify('اسمح بالنوافذ المنبثقة لمعاينة وطباعة التقرير.',true);
003838 |   win.document.write('<!doctype html><html lang="ar" dir="rtl"><meta charset="utf-8"><title>تقرير '+esc(s.name)+'</title><body style="font-family:Arial;padding:24px">جار تجهيز التقرير…</body></html>');win.document.close();
003839 |   try{
003840 |    const [k,ec,pc,assign,runs]=await Promise.all([
003841 |     db.rpc('count_session_kpis',{p_session_id:s.id}),
003842 |     db.from('count_entries').select('id',{count:'exact',head:true}).eq('session_id',s.id),
003843 |     db.from('count_products').select('id',{count:'exact',head:true}).eq('project_id',p.id).eq('is_active',true),
003844 |     db.from('count_assignments').select('member_id,status,location_id').eq('session_id',s.id),
003845 |     db.from('count_reconciliation_runs').select('id,run_number,status,expected_rows,counted_rows,matched_rows,variance_rows,uncounted_rows,total_expected,total_counted').eq('session_id',s.id).order('run_number',{ascending:false}).limit(1)
003846 |    ]);
003847 |    for(const x of [k,ec,pc,assign,runs])if(x.error)throw x.error;
003848 |    const latest=runs.data?.[0]||null;let lines=[];
003849 |    if(latest){const q=await db.from('count_reconciliation_lines').select('product_sku,product_name,location_path,unit,expected_quantity,counted_quantity,variance_quantity,variance_percent,result_status').eq('run_id',latest.id).order('product_sku').limit(5000);if(q.error)throw q.error;lines=q.data||[];}
003850 |    const memberIds=[...new Set((assign.data||[]).map(x=>x.member_id))],mr=memberIds.length?await db.from('count_members').select('id,display_name,username,role').in('id',memberIds):{data:[],error:null};if(mr.error)throw mr.error;
003851 |    const mm=Object.fromEntries((mr.data||[]).map(x=>[x.id,x]));
003852 |    const kpi=k.data||{},expected=Number(kpi.expected_positions||0),counted=Number(kpi.counted_positions||0),totalProducts=Number(kpi.total_products||pc.count||0),countedProducts=Number(kpi.counted_products||0),coveragePct=expected>0?counted/expected*100:(totalProducts>0?countedProducts/totalProducts*100:null);
003853 |    const css='body{font-family:Arial,sans-serif;color:#172d3d;margin:24px}table{width:100%;border-collapse:collapse;margin-top:14px}th,td{border:1px solid #ccd6dc;padding:7px;text-align:right;font-size:12px}th{background:#eef3f5}.meta{color:#52616b;margin:12px 0}.stats{display:flex;gap:10px;flex-wrap:wrap;margin:16px 0}.stats div{border:1px solid #ccd6dc;padding:12px;min-width:120px}.stats b{display:block;font-size:20px;margin-top:5px}@media print{.print-actions{display:none}body{margin:10mm}}';
003854 |    const html='<!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><title>'+esc(s.name)+'</title><style>'+css+'</style></head><body><div class="print-actions"><button onclick="window.print()">طباعة / حفظ PDF</button></div><h1>تقرير عملية الجرد</h1><h2>'+esc(p.name)+' · '+esc(s.name)+'</h2><div class="meta">رقم التكليف: '+esc(p.code)+' · الحالة: '+esc(statusName(s.status))+' · الإنشاء: '+esc(date(s.created_at))+' · البدء: '+esc(date(s.started_at))+' · الإغلاق: '+esc(date(s.closed_at))+'</div><div class="stats"><div>عمليات العد<b>'+(ec.count||0)+'</b></div><div>الأصناف<b>'+(pc.count||0)+'</b></div><div>أعضاء العملية<b>'+memberIds.length+'</b></div><div>التغطية<b>'+(coveragePct==null?'—':coveragePct.toFixed(1)+'%')+'</b></div></div><h2>الفريق</h2><table><thead><tr><th>المستخدم</th><th>اسم المستخدم</th><th>الدور</th></tr></thead><tbody>'+(mr.data||[]).map(x=>'<tr><td>'+esc(x.display_name)+'</td><td>'+esc(x.username)+'</td><td>'+esc(roleName(x.role))+'</td></tr>').join('')+'</tbody></table><h2 style="margin-top:22px">نتائج التسوية '+(latest?'رقم '+latest.run_number+' · '+esc(statusName(latest.status)):'—')+'</h2>'+(latest?'<p>متوقع '+latest.expected_rows+' · معدود '+latest.counted_rows+' · مطابق '+latest.matched_rows+' · فروقات '+latest.variance_rows+' · غير معدود '+latest.uncounted_rows+'</p>':'<p>لم يتم احتساب تسوية بعد.</p>')+(lines.length?'<table><thead><tr><th>SKU</th><th>الصنف</th><th>الموقع</th><th>الوحدة</th><th>المتوقع</th><th>المعدود</th><th>الفرق</th><th>٪</th><th>النتيجة</th></tr></thead><tbody>'+lines.map(x=>'<tr><td>'+esc(x.product_sku)+'</td><td>'+esc(x.product_name)+'</td><td>'+esc(x.location_path)+'</td><td>'+esc(x.unit)+'</td><td>'+x.expected_quantity+'</td><td>'+x.counted_quantity+'</td><td>'+x.variance_quantity+'</td><td>'+x.variance_percent+'</td><td>'+esc(x.result_status)+'</td></tr>').join('')+'</tbody></table>':'');
003855 |    win.document.open();win.document.write(html);win.document.close();
003856 |   }catch(e){console.error('Operation report preview failed',e);win.document.body.textContent='تعذر تجهيز التقرير. أعد تحميل بيانات العملية ثم حاول مرة أخرى.';fail('تعذر تجهيز التقرير',e);}
003857 |  }
003858 | 
003859 | 
003860 |   
003861 |  function operationPreviewFormatNumber(value){
003862 |   if(value===null||value===undefined||value==='')return '—';const number=Number(value);
003863 |   return Number.isFinite(number)?number.toLocaleString('ar-EG',{maximumFractionDigits:3}):'—';
003864 |  }
003865 |  function operationPreviewStatusLabel(status){
003866 |   return ({planned:'مخططة',active:'قيد التنفيذ',paused:'متوقفة مؤقتاً',review:'قيد المراجعة',completed:'مكتملة',cancelled:'ملغاة'})[status]||status||'—';
003867 |  }
003868 |  function stopOperationPreviewPolling(){if(state.operationPreviewPollTimer){clearInterval(state.operationPreviewPollTimer);state.operationPreviewPollTimer=null;}}
003869 |  function startOperationPreviewPolling(){
003870 |   stopOperationPreviewPolling();
003871 |   const session=state.selectedSession,sessionId=state.operationPreviewSessionId;
003872 |   if(!session||!sessionId||session.status==='completed'||session.status==='cancelled')return;
003873 |   state.operationPreviewPollTimer=setInterval(async()=>{
003874 |    if(document.hidden||$('tab-operation-preview')?.classList.contains('active')!==true||state.operationPreviewPollBusy)return;
003875 |    if(state.operationPreviewSessionId!==sessionId)return;
003876 |    state.operationPreviewPollBusy=true;
003877 |    try{
003878 |     const statusResult=await db.from('count_sessions').select('id,status').eq('id',sessionId).maybeSingle();
003879 |     if(statusResult.error)console.warn('[CountFlow Preview] session status polling failed',statusResult.error);
003880 |     else if(statusResult.data){
003881 |      const status=statusResult.data.status;
003882 |      state.allSessions=(state.allSessions||[]).map(row=>row.id===sessionId?{...row,status}:row);
003883 |      state.sessions=(state.sessions||[]).map(row=>row.id===sessionId?{...row,status}:row);
003884 |      if(state.selectedSession?.id===sessionId)state.selectedSession={...state.selectedSession,status};
003885 |     }
003886 |     if(state.operationPreviewSessionId!==sessionId)return;
003887 |     const current=state.allSessions?.find(row=>row.id===sessionId)||state.selectedSession;
003888 |     if(!current){stopOperationPreviewPolling();return;}
003889 |     await loadOperationPreviewRows(true);
003890 |     if(['completed','cancelled'].includes(current.status))stopOperationPreviewPolling();
003891 |    }catch(error){
003892 |     console.warn('[CountFlow Preview] live refresh failed',error);
003893 |    }finally{
003894 |     state.operationPreviewPollBusy=false;
003895 |    }
003896 |   },3000);
003897 |  }
003898 | async function stopOperationPreviewScanner(){
003899 |   state.operationPreviewScannerActive=false;
003900 |   if(state.operationPreviewScannerFrame){cancelAnimationFrame(state.operationPreviewScannerFrame);state.operationPreviewScannerFrame=null;}
003901 |   if(state.operationPreviewScannerStream){state.operationPreviewScannerStream.getTracks().forEach(track=>track.stop());state.operationPreviewScannerStream=null;}
003902 |   const video=$('operationPreviewCameraVideo');if(video){video.pause();video.srcObject=null;video.classList.add('hidden');}
003903 |   if(state.operationPreviewHtml5Scanner){
003904 |    try{await state.operationPreviewHtml5Scanner.stop();}catch(error){console.warn('[CountFlow Preview] scanner stop warning',error);}
003905 |    try{await state.operationPreviewHtml5Scanner.clear();}catch(_){}
003906 |    state.operationPreviewHtml5Scanner=null;
003907 |   }
003908 |   $('operationPreviewCameraPanel')?.classList.add('hidden');$('operationPreviewCameraStatus').textContent='الكاميرا غير نشطة.';
003909 |  }
003910 |  async function ensureOperationPreviewHtml5Qrcode(){
003911 |   if(typeof window.Html5Qrcode==='function')return true;
003912 |   if(state.operationPreviewHtml5Loader)return state.operationPreviewHtml5Loader;
003913 |   state.operationPreviewHtml5Loader=new Promise(resolve=>{
003914 |    const script=document.createElement('script');script.src='https://unpkg.com/html5-qrcode@2.3.8/html5-qrcode.min.js';script.crossOrigin='anonymous';
003915 |    script.onload=()=>resolve(typeof window.Html5Qrcode==='function');script.onerror=()=>resolve(false);document.head.appendChild(script);
003916 |   }).finally(()=>{if(typeof window.Html5Qrcode!=='function')state.operationPreviewHtml5Loader=null;});
003917 |   return state.operationPreviewHtml5Loader;
003918 |  }
003919 |  async function operationPreviewOnBarcodeFound(value){
003920 |   const code=String(value||'').trim();if(!code)return;await stopOperationPreviewScanner();
003921 |   $('operationPreviewSearch').value=code;state.operationPreviewPage=0;await loadOperationPreviewRows(false);notify('تم التقاط الباركود وعرض نتائج البحث.');
003922 |  }
003923 |  async function startOperationPreviewScanner(){
003924 |   const panel=$('operationPreviewCameraPanel');
003925 |   if(!navigator.mediaDevices?.getUserMedia){notify('الكاميرا غير متاحة في هذا المتصفح أو يلزم HTTPS.',true);return;}
003926 |   panel.classList.remove('hidden');$('operationPreviewCameraStatus').textContent='جارٍ تشغيل الكاميرا…';
003927 |   try{
003928 |    if(typeof window.BarcodeDetector==='function'){
003929 |     let detector=null;
003930 |     try{const allowed=['ean_13','ean_8','upc_a','upc_e','code_128','code_39','itf','qr_code'];
003931 |      const supported=typeof BarcodeDetector.getSupportedFormats==='function'?await BarcodeDetector.getSupportedFormats():allowed;
003932 |      const formats=allowed.filter(format=>supported.includes(format));if(formats.length)detector=new BarcodeDetector({formats});
003933 |     }catch(error){console.info('[CountFlow Preview] native detector unavailable; use html5-qrcode.',error);}
003934 |     if(detector){
003935 |      state.operationPreviewCameraDetector=detector;state.operationPreviewScannerStream=await navigator.mediaDevices.getUserMedia({video:{facingMode:{ideal:'environment'}},audio:false});
003936 |      const video=$('operationPreviewCameraVideo');video.classList.remove('hidden');video.srcObject=state.operationPreviewScannerStream;await video.play();
003937 |      state.operationPreviewScannerActive=true;$('operationPreviewCameraStatus').textContent='وجّه الكاميرا إلى الباركود.';
003938 |      const scan=async()=>{if(!state.operationPreviewScannerActive)return;try{const found=await detector.detect(video);if(found?.length&&found[0].rawValue){await operationPreviewOnBarcodeFound(found[0].rawValue);return;}}
003939 |       catch(error){$('operationPreviewCameraStatus').textContent='جارٍ البحث عن باركود واضح…';}
003940 |       if(state.operationPreviewScannerActive)state.operationPreviewScannerFrame=requestAnimationFrame(scan);
003941 |      };state.operationPreviewScannerFrame=requestAnimationFrame(scan);return;
003942 |     }
003943 |    }
003944 |    const loaded=await ensureOperationPreviewHtml5Qrcode();if(!loaded)throw new Error('HTML5_QRCODE_UNAVAILABLE');
003945 |    const mount=$('operationPreviewScannerMount');mount.innerHTML='';
003946 |    const scanner=new window.Html5Qrcode('operationPreviewScannerMount');state.operationPreviewHtml5Scanner=scanner;state.operationPreviewScannerActive=true;
003947 |    await scanner.start({facingMode:'environment'},{fps:10,qrbox:{width:260,height:130}},
003948 |     decodedText=>{operationPreviewOnBarcodeFound(decodedText).catch(error=>fail('تعذر البحث بالباركود',error));},()=>{});
003949 |    $('operationPreviewCameraStatus').textContent='وجّه الكاميرا إلى الباركود.';
003950 |   }catch(error){
003951 |    await stopOperationPreviewScanner();const message=error?.name==='NotAllowedError'?'لم يتم منح إذن الكاميرا.':error?.message==='HTML5_QRCODE_UNAVAILABLE'?'تعذر تحميل قارئ الكاميرا الاحتياطي.':'تعذر تشغيل الكاميرا؛ تحقق من HTTPS وإذن الكاميرا.';
003952 |    $('operationPreviewCameraStatus').textContent=message;notify(message,true);
003953 |   }
003954 |  }
003955 |  function operationPreviewFindBranch(locationId){
003956 |   let row=state.operationPreviewLocations.find(item=>item.id===locationId),guard=0;
003957 |   while(row&&row.location_type!=='branch'&&guard++<100)row=state.operationPreviewLocations.find(item=>item.id===row.parent_id);
003958 |   return row||null;
003959 |  }
003960 |  function renderOperationPreviewTree(){
003961 |   const branches=state.operationPreviewLocations.filter(row=>row.location_type==='branch');
003962 |   if(!branches.length){$('operationPreviewTree').innerHTML='<span class="hint">لا توجد فروع مسجلة لهذه العملية.</span>';return;}
003963 |   const childrenOf=parentId=>state.operationPreviewLocations.filter(row=>row.parent_id===parentId).sort((a,b)=>(a.sort_order||0)-(b.sort_order||0)||String(a.name).localeCompare(String(b.name),'ar'));
003964 |   const out=[];const renderNode=(row,depth)=>{
003965 |    const selected=row.id===state.operationPreviewShelfId||row.id===state.operationPreviewBranchId,kind=row.location_type==='branch'?'branch':'shelf';
003966 |    const label=(row.code?esc(row.code)+' · ':'')+esc(row.name||'موقع');
003967 |    out.push('<button type="button" class="'+(kind==='shelf'?'cf-preview-child ':'')+(selected?'active':'')+'" style="--depth:'+depth+'" data-preview-location="'+esc(row.id)+'" data-preview-kind="'+kind+'">'+(kind==='branch'?'▣ ':'↳ ')+label+'</button>');
003968 |    if(depth<12)childrenOf(row.id).forEach(child=>renderNode(child,depth+1));
003969 |   };branches.forEach(row=>renderNode(row,0));$('operationPreviewTree').innerHTML=out.join('');
003970 |  }
003971 |  async function loadOperationPreviewLocations(){
003972 |   const session=state.allSessions?.find(row=>row.id===state.operationPreviewSessionId)||state.selectedSession;if(!session)return;
003973 |   const {data,error}=await db.from('count_locations').select('id,project_id,parent_id,location_type,code,name,sort_order').eq('project_id',session.project_id).order('sort_order');
003974 |   if(error)throw error;state.operationPreviewLocations=data||[];
003975 |   const select=$('operationPreviewBranch'),previous=state.operationPreviewBranchId,branches=state.operationPreviewLocations.filter(row=>row.location_type==='branch');
003976 |   select.innerHTML='<option value="">كل الفروع</option>'+branches.map(row=>'<option value="'+esc(row.id)+'">'+esc(row.name)+(row.code?' · '+esc(row.code):'')+'</option>').join('');
003977 |   if(branches.some(row=>row.id===previous))select.value=previous;else{state.operationPreviewBranchId='';select.value='';}
003978 |   renderOperationPreviewTree();
003979 |  }
003980 |  function operationPreviewRpcArgs(sessionId,options){
003981 |   return {p_session_id:sessionId,p_branch_id:options.branchId||null,p_shelf_id:options.shelfId||null,p_status:options.status||'all',
003982 |    p_search:options.search||null,p_limit:state.operationPreviewLimit,p_offset:state.operationPreviewPage*state.operationPreviewLimit};
003983 |  }
003984 |  async function loadOperationPreviewRows(preserveScroll){
003985 |    const session=state.allSessions?.find(row=>row.id===state.operationPreviewSessionId)||state.selectedSession;
003986 |    if(!session)return;
003987 |    const table=$('operationPreviewTable'),scrollTop=preserveScroll?table.scrollTop:0;
003988 |    const opts={branchId:state.operationPreviewBranchId,shelfId:state.operationPreviewShelfId,status:$('operationPreviewStatus').value||'all',search:$('operationPreviewSearch').value.trim()};
003989 |    const result=await db.rpc('count_operation_live_variance',operationPreviewRpcArgs(session.id,opts));
003990 |    if(result.error)throw result.error;
003991 |    const rows=Array.isArray(result.data)?result.data:[];
003992 |    state.operationPreviewRows=rows;
003993 |    const owner=state.platformOwner===true,expanded=state.operationPreviewExpanded,sortKey=state.operationPreviewSort||'product_name';
003994 |    const sorted=[...rows].sort((a,b)=>{
003995 |     let av=a[sortKey],bv=b[sortKey];
003996 |     if(av===null||av===undefined)return bv===null||bv===undefined?0:1;
003997 |     if(bv===null||bv===undefined)return -1;
003998 |     if(typeof av==='number'||typeof bv==='number'){av=Number(av);bv=Number(bv);return (av-bv)*(state.operationPreviewSortAsc?1:-1);}
003999 |     return String(av).localeCompare(String(bv),'ar',{numeric:true,sensitivity:'base'})*(state.operationPreviewSortAsc?1:-1);
004000 |    });
004001 |    const columns=[['barcode','باركود'],['product_name','صنف'],['image_url','صورة'],['unit_name','وحدة'],['expected','المتوقع (دفتري)'],['counted_total','المعدود'],['variance','الفرق']];
004002 |    if(owner){columns.push(['unit_cost','تكلفة الوحدة']);columns.push(['total_cost','إجمالي التكلفة']);}
004003 |    columns.push(['locations_count','عدد المواقع'],['notes','ملاحظات']);
004004 |    const head='<thead><tr>'+columns.map(([key,label])=>'<th scope="col"><button type="button" data-preview-sort="'+key+'">'+label+(sortKey===key?(state.operationPreviewSortAsc?' ↑':' ↓'):'')+'</button></th>').join('')+'</tr></thead>';
004005 |    const body=sorted.map(row=>{
004006 |     const duplicate=Boolean(row.is_duplicate||Number(row.locations_count)>1),expandedRow=expanded.has(row.product_id);
004007 |     const image=row.image_url?'<img class="cf-preview-item-image" src="'+esc(row.image_url)+'" alt="صورة '+esc(row.product_name||'الصنف')+'" loading="lazy">':'—';
004008 |     const locations=Array.isArray(row.counted_by_location)?row.counted_by_location:[];
004009 |     const totalAcrossLocations=locations.reduce((sum,location)=>sum+(Number(location.quantity)||0),0);
004010 |     const badge=duplicate?'<button class="cf-operation-preview-location-badge" type="button" data-preview-expand="'+esc(row.product_id)+'">مواقع: '+Number(row.locations_count||locations.length)+'</button>':operationPreviewFormatNumber(row.locations_count||0);
```

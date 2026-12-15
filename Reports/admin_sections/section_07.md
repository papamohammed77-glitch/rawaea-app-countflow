# Section 7: Catalog Import Mapping and Identity Validation

**Line Range:** Lines 1801 to 2100 (Total: 300 lines)
**Purpose:** Implements catalog-import identity reservation, client catalog mapping, preview, error reporting, and row normalization.
**Contents:**
- Catalog import identity keys and duplicate-identity reservation.
- Client catalog import mapping, preview, error reporting, progress, and row normalization.
- Mapping controls include `productImportMappingName`, `productImportMappingDefault`, and `saveProductImportMapping`.

---

## Verbatim Code

```text
1801 |  const rowNumber=Number(sourceRowNumber||row.__countflowRowNumber||index+2);
1802 |  const name=value('name'),baseUnit=value('base_unit');
1803 |  if(!name)throw new Error('اسم الصنف مطلوب.');
1804 |  if(name.length>240)throw new Error('اسم الصنف يتجاوز 240 حرفاً.');
1805 |  if(!baseUnit&&!allowMissingBaseUnit)throw new Error('وحدة الأساس مطلوبة.');
1806 |  if(baseUnit.length>40)throw new Error('اسم وحدة الأساس يتجاوز 40 حرفاً.');
1807 |  let sku=value('sku')||null,barcode=value('barcode')||null;
1808 |  if(sku&&sku.length>100)throw new Error('SKU يتجاوز 100 حرف.');
1809 |  if(barcode&&barcode.length>120)throw new Error('الباركود يتجاوز 120 حرفاً.');
1810 |  const unitClassRaw=value('unit_class'),unitClass=['count','mass','volume','length','area','other'].includes(unitClassRaw)?unitClassRaw:inferProductUnitClass(baseUnit);
1811 |  const precisionRaw=value('decimal_precision'),decimalPrecision=precisionRaw===''?defaultProductUnitPrecision(unitClass):Number(precisionRaw);
1812 |  let itemKind=value('item_kind').toUpperCase(),barcodeType=barcode?cfResolveBarcodeType(barcode,value('barcode_type')||'AUTO'):'INTERNAL';
1813 |  const deterministic='CFI-'+String(checksum||'IMPORT').replace(/[^A-F0-9]/gi,'').slice(-12).toUpperCase().padStart(12,'0')+'-'+String(rowNumber).padStart(7,'0');
1814 |  if(!sku)sku=deterministic;
1815 |  if(!itemKind)itemKind=unitClass==='mass'?'WEIGHED':(barcode?'BARCODED':'NO_BARCODE');
1816 |  if(!['BARCODED','WEIGHED','NO_BARCODE'].includes(itemKind))throw new Error('نوع الصنف غير مدعوم.');
1817 |  if(itemKind==='WEIGHED'&&unitClass!=='mass'&&!allowMissingBaseUnit)throw new Error('الصنف الوزني يجب أن يستخدم فئة قياس الوزن.');
1818 |  if(itemKind==='BARCODED'&&(!barcode||barcodeType==='INTERNAL')&&!allowMissingBaseUnit)throw new Error('الصنف المحدد كصنف بباركود يحتاج باركوداً خارجياً صالحاً.');
1819 |  if(itemKind==='NO_BARCODE'&&barcode&&barcodeType!=='INTERNAL')throw new Error('الصنف بدون باركود لا يقبل رمزاً خارجياً.');
1820 |  const parsedUnits=cfParseUnitRows(value('units'));
1821 |  if(!Array.isArray(parsedUnits)||parsedUnits.length>50)throw new Error('عدد الوحدات البديلة يجب ألا يتجاوز 50 وحدة.');
1822 |  const seenNames=new Set(),seenCodes=new Set();if(barcode)seenCodes.add(barcode.toLocaleLowerCase());
1823 |  const units=parsedUnits.map(entry=>{
1824 |   if(!entry||typeof entry!=='object'||Array.isArray(entry))throw new Error('صيغة إحدى الوحدات البديلة غير صحيحة.');
1825 |   const unitName=String(entry.name??'').trim(),factor=Number(entry.factor_to_base??entry.conversion_factor??entry.factor);
1826 |   if(!unitName||unitName.length>40)throw new Error('اسم الوحدة البديلة مطلوب ولا يتجاوز 40 حرفاً.');
1827 |   const key=normalizeUnitName(unitName);
1828 |   if(key===normalizeUnitName(baseUnit)||seenNames.has(key))throw new Error('الوحدة البديلة مكررة أو تطابق وحدة الأساس.');
1829 |   if(!Number.isFinite(factor)||factor<=0||factor>1000000000)throw new Error('معامل تحويل الوحدة البديلة غير صالح.');
1830 |   const unit={name:unitName,factor_to_base:factor},unitBarcode=String(entry.barcode??'').trim();
1831 |   if(unitBarcode){
1832 |    if(unitBarcode.length>120)throw new Error('باركود الوحدة البديلة أطول من الحد المسموح.');
1833 |    const codeKey=unitBarcode.toLocaleLowerCase();
1834 |    if(seenCodes.has(codeKey))throw new Error('باركود الصنف أو إحدى وحداته مكرر.');
1835 |    seenCodes.add(codeKey);unit.barcode=unitBarcode;unit.barcode_type=cfResolveBarcodeType(unitBarcode,entry.barcode_type||'AUTO');
1836 |   }
1837 |   seenNames.add(key);return unit;
1838 |  });
1839 |  const brand=value('brand'),category=value('category');
1840 |  if(brand.length>120)throw new Error('اسم العلامة التجارية يتجاوز 120 حرفاً.');
1841 |  if(category.length>120)throw new Error('اسم التصنيف يتجاوز 120 حرفاً.');
1842 |  return {_row_number:rowNumber,canonical_sku:sku,barcode:barcode||null,name,brand:brand||null,category:category||null,base_unit:baseUnit,units:withProductUnitMeta(units,unitClass,decimalPrecision,{item_kind:itemKind,barcode_type:barcodeType})};
1843 | }
1844 | function catalogImportIdentityKeys(row){
1845 | const keys=[],add=(kind,value)=>{const normalized=String(value||'').trim().toLocaleLowerCase();if(normalized)keys.push(kind+':'+normalized);};
1846 | add('sku',row?.canonical_sku);add('sku',row?.sku);add('client-sku',row?.client_sku);
1847 | add('barcode',row?.barcode);add('barcode',row?.client_barcode);add('client-sku',row?.client_sku);
1848 | for(const unit of Array.isArray(row?.units)?row.units:[])add('barcode',unit?.barcode);
1849 | for(const unit of [...(Array.isArray(row?.client_units)?row.client_units:[]),...(Array.isArray(row?.client_units_override)?row.client_units_override:[])])add('barcode',unit?.barcode);
1850 | return [...new Set(keys)];
1851 |}
1852 |function reserveCatalogImportIdentities(row,seen){
1853 | const keys=catalogImportIdentityKeys(row);
1854 | if(keys.some(key=>seen.has(key)))return false;
1855 | keys.forEach(key=>seen.add(key));return true;
1856 |}
1857 | const clientCatalogImportFields=[
1858 | {key:'sku',label:'كود الصنف (اختياري)',aliases:['sku','code','item_code','product_code','canonical_sku','كود الصنف','كود','رمز الصنف']},
1859 | {key:'barcode',label:'الباركود',aliases:['barcode','bar_code','ean','upc','gtin','باركود','الباركود']},
1860 | {key:'name',label:'اسم الصنف (مطلوب)',aliases:['name','item_name','product_name','اسم الصنف','الصنف','الاسم']},
1861 | {key:'category',label:'التصنيف',aliases:['category','group','الفئة','التصنيف']},
1862 | {key:'base_unit',label:'وحدة الأساس (مطلوبة)',aliases:['base_unit','unit','uom','الواحدة','الوحدة','وحدة القياس']},
1863 | {key:'units',label:'الوحدات البديلة ومعاملاتها',aliases:['units','unit_options','الوحدات','وحدات التعبئة']},
1864 | {key:'unit_class',label:'طريقة العد (اختياري)',aliases:['unit_class','measurement_class','فئة الوحدة','نمط القياس','نوع القياس']},
1865 | {key:'client_sku',label:'كود المؤسسة (اختياري)',aliases:['client_sku','tenant_sku','organization_sku','كود المؤسسة','sku المؤسسة']},
1866 | {key:'client_barcode',label:'باركود المؤسسة (اختياري)',aliases:['client_barcode','tenant_barcode','organization_barcode','باركود المؤسسة']},
1867 | {key:'client_name_override',label:'اسم المؤسسة (اختياري)',aliases:['client_name','client_name_override','tenant_name','اسم المؤسسة']}
1868 |];
1869 |function clientCatalogImportValue(row,key,mapping=state.clientCatalogImport.mapping){
1870 | const header=mapping?.[key];return header&&Object.prototype.hasOwnProperty.call(row,header)?row[header]:'';
1871 |}
1872 |function renderClientCatalogImportMapping(){
1873 | const g=state.clientCatalogImport,host=$('clientCatalogImportMapping'),headers=g.headers||[];
1874 | if(!headers.length)throw new Error('لم يتم العثور على عناوين أعمدة في ملف المؤسسة.');
1875 | g.mapping=g.mapping||{};
1876 | for(const field of clientCatalogImportFields){
1877 |  if(!Object.prototype.hasOwnProperty.call(g.mapping,field.key)){
1878 |   const aliases=field.aliases.map(x=>String(x).trim().toLocaleLowerCase());
1879 |   g.mapping[field.key]=headers.find(h=>aliases.includes(String(h).trim().toLocaleLowerCase()))||'';
1880 |  }
1881 | }
1882 | host.classList.remove('hidden');
1883 | host.innerHTML='<div class="panel" style="box-shadow:none;margin:0;padding:12px"><b>مطابقة أعمدة ملف المؤسسة</b><p class="hint">اسم الصنف ومعرّف SKU أو باركود مطلوب. وحدة الأساس مطلوبة، والباركود نفسه يحدد هوية الصنف في جميع النطاقات.</p><div class="fields">'+clientCatalogImportFields.map(f=>'<div class="field"><label>'+esc(f.label)+'</label><select data-client-catalog-import-map="'+f.key+'"><option value="">— تجاهل الحقل —</option>'+headers.map(h=>'<option value="'+esc(h)+'" '+(g.mapping[f.key]===h?'selected':'')+'>'+esc(h)+'</option>').join('')+'</select></div>').join('')+'</div></div>';
1884 | host.querySelectorAll('[data-client-catalog-import-map]').forEach(select=>select.onchange=()=>{
1885 |  g.mapping[select.dataset.clientCatalogImportMap]=select.value;
1886 |  $('clientCatalogImportCommit').disabled=!!g.busy||!g.mapping.name||!g.mapping.base_unit;
1887 | });
1888 | $('clientCatalogImportCommit').disabled=!!g.busy||!g.mapping.name||!g.mapping.base_unit;
1889 |}
1890 |function renderClientCatalogImportPreview(){
1891 | const g=state.clientCatalogImport,headers=g.headers||[],rows=(g.sample||[]).slice(0,8);
1892 | const sample=rows.length?'<div class="tablewrap"><table><thead><tr>'+headers.slice(0,8).map(h=>'<th>'+esc(h)+'</th>').join('')+'</tr></thead><tbody>'+rows.map(r=>'<tr>'+headers.slice(0,8).map(h=>'<td>'+esc(String(r[h]??'').slice(0,80))+'</td>').join('')+'</tr>').join('')+'</tbody></table></div>':'';
1893 | $('clientCatalogImportPreviewText').innerHTML='<b>معاينة الملف: '+Number(g.count||0).toLocaleString('en-US')+' صف</b><span class="sub"> أول 8 صفوف · '+headers.length+' عمود</span>'+sample;
1894 |}
1895 |function renderClientCatalogImportErrors(){
1896 | const errors=state.clientCatalogImport?.stats?.errors||[];
1897 | $('clientCatalogImportErrors').innerHTML=errors.length?'<table><thead><tr><th>صف الملف</th><th>SKU</th><th>الباركود</th><th>سبب الرفض</th></tr></thead><tbody>'+errors.map(e=>'<tr><td>'+Number(e.row_number||0)+'</td><td>'+esc(e.sku||'')+'</td><td>'+esc(e.barcode||'')+'</td><td>'+esc(e.error||'تعذر قبول الصف')+'</td></tr>').join('')+'</tbody></table>':'';
1898 |}
1899 |function updateClientCatalogImportProgress(){
1900 | const g=state.clientCatalogImport,stats=g.stats||{},total=Math.max(0,Number(g.count||0)),processed=Math.min(total,Number(stats.processed||0)),percent=total?Math.min(100,Math.round(processed/total*100)):0;
1901 | $('clientCatalogImportProgressFill').style.width=percent+'%';
1902 | $('clientCatalogImportProgress').textContent='المعالجة '+processed.toLocaleString('en-US')+' / '+total.toLocaleString('en-US')+' · أصناف جديدة '+Number(stats.catalogInserted||0).toLocaleString('en-US')+' · مطابقة مع الأصناف الموجودة '+Number(stats.catalogMatched||0).toLocaleString('en-US')+' · ربط جديد '+Number(stats.clientInserted||0).toLocaleString('en-US')+' · مواءمات محدثة '+Number(stats.clientUpdated||0).toLocaleString('en-US')+' · مكرر متجاهل '+Number(stats.duplicates||0).toLocaleString('en-US')+' · مرفوض '+Number(stats.rejected||0).toLocaleString('en-US');
1903 | renderClientCatalogImportErrors();
1904 |}
1905 |function normalizeClientCatalogImportRow(row,index,sourceRowNumber,checksum,mapping){
1906 | const value=key=>String(importRowValue(row,key,mapping)??'').trim();
1907 | const source=normalizeGlobalCatalogImportRow(row,index,sourceRowNumber,checksum,mapping,false);
1908 | const meta=(source.units||[]).find(x=>x&&x[CF_UNIT_META_FLAG]===true);
1909 | const unitClass=meta?.unit_class||inferProductUnitClass(source.base_unit);
1910 | if(!source.base_unit)throw new Error('وحدة الأساس مطلوبة لكل صنف.');
1911 | if(!['count','mass','volume'].includes(unitClass))throw new Error('طريقة العد يجب أن تكون عدد أو وزن أو حجم.');
1912 | if(!value('sku'))source.canonical_sku=null;
1913 | const localSku=value('client_sku')||null,localBarcode=value('client_barcode')||null,localName=value('client_name_override')||null;
1914 | const incomingBarcode=value('barcode')||null;
1915 | let primaryBarcode=incomingBarcode;
1916 | if(!primaryBarcode&&!localBarcode&&!value('sku')&&!localSku){
1917 |  if(unitClass!=='mass')throw new Error('يجب توفير SKU أو باركود للصنف أو المؤسسة. التوليد التلقائي متاح للصنف الوزني.');
1918 |  const token=String(checksum||'WEIGHT').replace(/[^A-F0-9]/gi,'').slice(-12).toUpperCase().padStart(12,'0');
1919 |  primaryBarcode='CFI-'+token+'-'+String(sourceRowNumber||index+2).padStart(7,'0');
1920 | }
1921 | source.barcode=primaryBarcode||null;source.unit_class=unitClass;
1922 | if(!primaryBarcode){
1923 |  source.units=withProductUnitMeta(productUnitRows(source.units),unitClass,unitClass==='count'?0:3,{item_kind:unitClass==='mass'?'WEIGHED':'NO_BARCODE',barcode_type:'INTERNAL'});
1924 | }
1925 | if(localSku&&localSku.length>100)throw new Error('SKU المؤسسة يتجاوز 100 حرف.');
1926 | if(localBarcode){if(localBarcode.length>120)throw new Error('باركود المؤسسة يتجاوز 120 حرفاً.');cfResolveBarcodeType(localBarcode,'AUTO');}
1927 | if(localName&&localName.length>240)throw new Error('اسم المؤسسة يتجاوز 240 حرفاً.');
1928 | return {...source,client_sku:localSku,client_barcode:localBarcode,client_name_override:localName};
1929 |}
1930 |async function commitClientCatalogChunk(rows,clientId){
1931 | if(!rows.length)return;
1932 | const {data,error}=await db.rpc('count_upsert_items_chunk',{p_client_id:clientId||null,p_rows:rows});
1933 | if(error)throw error;
1934 | if(!data||typeof data!=='object')throw new Error('استجابة ربط أصناف المؤسسة غير صالحة.');
1935 | const stats=state.clientCatalogImport.stats;
1936 | stats.processed+=rows.length;
1937 | stats.catalogInserted+=Number(data.catalog_inserted||0);
1938 | stats.catalogMatched+=Number(data.catalog_matched||0);
1939 | stats.clientInserted+=Number(data.client_inserted||0);
1940 | stats.clientUpdated+=Number(data.client_updated||0);
1941 | stats.duplicates+=Number(data.duplicates||0);
1942 | stats.rejected+=Number(data.rejected||0);
1943 | for(const item of Array.isArray(data.errors)?data.errors:[]){
1944 |  if(stats.errors.length>=120)break;
1945 |  stats.errors.push({row_number:item.row_number,sku:item.sku,barcode:item.barcode,error:item.error||'رفض الخادم الصف'});
1946 | }
1947 | updateClientCatalogImportProgress();
1948 |}
1949 |function resetClientCatalogImport(){
1950 | const g=state.clientCatalogImport;if(g?.busy)return notify('لا يمكن إلغاء الملف أثناء تنفيذ دفعة؛ انتظر اكتمال الاستدعاء الحالي.',true);
1951 | state.clientCatalogImport={file:null,count:0,headers:[],sample:[],mapping:{},busy:false,checksum:'',sourceFormat:'',stats:{processed:0,catalogInserted:0,catalogMatched:0,clientInserted:0,clientUpdated:0,duplicates:0,rejected:0,errors:[]}};
1952 | $('clientCatalogImportFile').value='';$('clientCatalogImportMapping').classList.add('hidden');$('clientCatalogImportMapping').innerHTML='';
1953 | $('clientCatalogImportPreviewText').textContent='';$('clientCatalogImportProgress').textContent='لم يبدأ الاستيراد';
1954 | $('clientCatalogImportProgressFill').style.width='0%';$('clientCatalogImportErrors').innerHTML='';$('clientCatalogImportSummary').innerHTML='';
1955 | $('clientCatalogImportPreview').disabled=false;$('clientCatalogImportCommit').disabled=true;$('clientCatalogImportReset').disabled=false;
1956 |}
1957 |async function previewClientCatalogImport(){
1958 | if(!state.platformOwner)return notify('استيراد الأصناف متاح لمالك المنصة فقط.',true);
1959 | const client=state.clients.find(item=>item.id===state.catalogClientId&&item.status==='active');
1960 | if(state.catalogClientId&&!client)return notify('المؤسسة المحددة غير نشطة. اجعل النطاق غير مرتبط أو اختر مؤسسة نشطة.',true);
1961 | const file=$('clientCatalogImportFile').files?.[0];if(!file)return notify('اختر ملف أصناف المؤسسة أولاً.',true);
1962 | if(state.clientCatalogImport?.busy)return;
1963 | const preview=$('clientCatalogImportPreview'),commit=$('clientCatalogImportCommit'),reset=$('clientCatalogImportReset');
1964 | preview.disabled=true;commit.disabled=true;reset.disabled=true;
1965 | $('clientCatalogImportTarget').textContent=client?'وجهة الاستيراد: '+client.name+' · '+client.code+'.':'وجهة الاستيراد: غير مرتبط بمؤسسة.';
1966 | $('clientCatalogImportProgress').textContent='جار فحص الملف وقراءة عينة من الصفوف…';$('clientCatalogImportErrors').innerHTML='';
1967 | try{
1968 |  const parsed=await parseProductImportFile(file),ext=(file.name.split('.').pop()||'').toLowerCase();
1969 |  if(!parsed.count)throw new Error('لا توجد صفوف بيانات قابلة للقراءة.');
1970 |  if(parsed.count>CF_MAX_ITEM_ROWS)throw new Error('ملف الأصناف كبير جداً لمعالجته دفعة واحدة. قسّمه إلى ملفات أصغر ثم أعد المحاولة.');
1971 |  if(!['csv','xlsx'].includes(ext))throw new Error('يدعم الاستيراد CSV وXLSX فقط.');
1972 |  state.clientCatalogImport={file,clientId:client?.id||null,count:parsed.count,headers:parsed.headers||Object.keys((parsed.sample||parsed.rows||[])[0]||{}),sample:parsed.sample||parsed.rows||[],mapping:{},busy:false,checksum:'',sourceFormat:ext,stats:{processed:0,catalogInserted:0,catalogMatched:0,clientInserted:0,clientUpdated:0,duplicates:0,rejected:0,errors:[]}};
1973 |  renderClientCatalogImportMapping();renderClientCatalogImportPreview();
1974 |  $('clientCatalogImportProgress').textContent=(parsed.streaming?'تمت معاينة الملف بالقراءة المتدفقة. ':'تمت قراءة الملف. ')+parsed.count.toLocaleString('en-US')+' صف؛ راجع مطابقة الأعمدة قبل التنفيذ.';
1975 | }catch(error){
1976 |  resetClientCatalogImport();$('clientCatalogImportProgress').textContent='تعذرت معاينة الملف: '+friendlyErrorMessage(error);fail('تعذرت معاينة ملف المؤسسة',error);
1977 | }finally{
1978 |  preview.disabled=false;reset.disabled=false;
1979 |  commit.disabled=!state.clientCatalogImport.count||!state.clientCatalogImport.mapping?.name||!state.clientCatalogImport.mapping?.base_unit;
1980 | }
1981 |}
1982 |async function commitClientCatalogImport(){
1983 | if(!state.platformOwner)return notify('استيراد الأصناف متاح لمالك المنصة فقط.',true);
1984 | const g=state.clientCatalogImport,file=$('clientCatalogImportFile').files?.[0],client=state.catalogClientId?state.clients.find(item=>item.id===state.catalogClientId&&item.status==='active'):null;
1985 | if(g.busy)return;
1986 | if((g.clientId||null)!==(client?.id||null)||(state.catalogClientId&&!client))return notify('تغير نطاق الاستيراد. أعد معاينة الملف قبل التنفيذ.',true);
1987 | if(!g.file||!file||file!==g.file)return notify('الملف الحالي تغير؛ أعد معاينته قبل الاستيراد.',true);
1988 | if(!g.mapping?.name)return notify('اربط عمود اسم الصنف أولاً.',true);if(!g.mapping.base_unit)return notify('اربط عمود وحدة الأساس أولاً.',true);
1989 | if(g.count<1||g.count>CF_MAX_ITEM_ROWS)return notify('حجم ملف الاستيراد غير مناسب. اختر ملفاً أصغر أو قسّمه إلى دفعات.',true);
1990 | g.busy=true;g.stats={processed:0,catalogInserted:0,catalogMatched:0,clientInserted:0,clientUpdated:0,duplicates:0,rejected:0,errors:[]};
1991 | const controls=['clientCatalogImportPreview','clientCatalogImportCommit','clientCatalogImportReset'];controls.forEach(id=>$(id).disabled=true);
1992 | $('clientCatalogImportFile').disabled=true;$('clientCatalogImportErrors').innerHTML='';
1993 | $('clientCatalogImportProgress').textContent='جار حساب بصمة الملف وتجهيز دفعات المؤسسة…';
1994 | let pending=[],rowIndex=0,parseErrors=0,importRowsCommitted=false;const seenIdentities=new Set();
1995 | const recordError=(row,rowNumber,error)=>{
1996 |  const stats=state.clientCatalogImport.stats;stats.processed++;stats.rejected++;
1997 |  if(stats.errors.length<120)stats.errors.push({row_number:rowNumber,sku:String(importRowValue(row,'sku',g.mapping)||''),barcode:String(importRowValue(row,'barcode',g.mapping)||''),error:error?.message||String(error)});
1998 |  updateClientCatalogImportProgress();
1999 | };
2000 | const acceptRow=(row,rowNumber)=>{
2001 |  try{
2002 |   const normalized=normalizeClientCatalogImportRow(row,rowIndex,rowNumber,g.checksum,g.mapping);
2003 |   if(!reserveCatalogImportIdentities(normalized,seenIdentities)){
2004 |    const stats=state.clientCatalogImport.stats;stats.processed++;stats.duplicates++;updateClientCatalogImportProgress();
2005 |   }else pending.push(normalized);
2006 |  }catch(error){recordError(row,rowNumber,error);}
2007 |  rowIndex++;
2008 | };
2009 | const flush=async()=>{if(!pending.length)return;const chunk=pending;pending=[];await commitClientCatalogChunk(chunk,client?.id||null);};
2010 | try{
2011 |  g.checksum=await hashFileInChunks(file);
2012 |  if(g.sourceFormat==='csv'){
2013 |   await new Promise((resolve,reject)=>{
2014 |    let chain=Promise.resolve(),sourceRow=2,settled=false;
2015 |    const failParse=error=>{if(settled)return;settled=true;reject(error);};
2016 |    Papa.parse(file,{header:true,skipEmptyLines:'greedy',dynamicTyping:false,transformHeader:x=>String(x||'').trim(),
2017 |     step:(result,parser)=>{
2018 |      const current=sourceRow++;
2019 |      if(result.errors?.length){parseErrors+=result.errors.length;recordError(result.data||{},current,new Error('تعذر تحليل صف CSV: '+result.errors.map(x=>x.message).join('، ')));return;}
2020 |      const row=result.data||{};if(!Object.keys(row).some(k=>String(row[k]??'').trim()!==''))return;
2021 |      acceptRow(row,current);
2022 |      if(pending.length>=500){parser.pause();const chunk=pending;pending=[];chain=chain.then(()=>commitClientCatalogChunk(chunk,client?.id||null)).then(()=>parser.resume()).catch(error=>{parser.abort();failParse(error);});}
2023 |     },
2024 |     complete:async()=>{if(settled)return;try{await chain;await flush();if(!rowIndex&&!state.clientCatalogImport.stats.rejected)throw new Error('لم يتم العثور على صفوف بيانات قابلة للقراءة.');settled=true;resolve();}catch(error){failParse(error);}},
2025 |     error:failParse
2026 |    });
2027 |   });
2028 |  }else{
2029 |   const parsed=await streamXlsxProductRows(file,async row=>{
2030 |    const number=Number(row.__countflowRowNumber||rowIndex+2);acceptRow(row,number);if(pending.length>=500)await flush();
2031 |   });
2032 |   if(parsed.count!==g.count)throw new Error('تغير عدد صفوف XLSX بعد المعاينة؛ أعد معاينة الملف.');await flush();
2033 |  }
2034 |  if(rowIndex>g.count)throw new Error('عدد صفوف الاستيراد تجاوز العدد الذي تمت معاينته.');
2035 |  // From this point every valid chunk has a successful server response. A catalog refresh failure is not an import failure.
2036 |  importRowsCommitted=true;
2037 |  const s=g.stats;
2038 |  $('clientCatalogImportProgressFill').style.width='100%';
2039 |  $('clientCatalogImportProgress').textContent='اكتمل الاستيراد بعد معالجة '+s.processed.toLocaleString('en-US')+' صف.';
2040 |  $('clientCatalogImportSummary').innerHTML=[
2041 |   ['أصناف جديدة',s.catalogInserted],['أصناف موجودة',s.catalogMatched],
2042 |   ['مواءمات مؤسسة جديدة',s.clientInserted],['مواءمات محدثة',s.clientUpdated],
2043 |   ['صفوف مكررة تم تجاهلها',s.duplicates],['صفوف مرفوضة',s.rejected]
2044 |  ].map(([label,value])=>'<span>'+label+'<b>'+Number(value||0).toLocaleString('en-US')+'</b></span>').join('');
2045 |  renderClientCatalogImportErrors();notify(client?'اكتمل استيراد وربط أصناف مؤسسة '+client.name+'.':'اكتمل استيراد الأصناف غير المرتبطة بمؤسسة.');
2046 |  state.catalogPage=1;await loadCatalog();
2047 | }catch(error){
2048 |  if(importRowsCommitted){
2049 |   $('clientCatalogImportProgress').textContent='اكتمل حفظ بيانات الاستيراد. تعذر تحديث عرض الدليل فقط؛ اضغط «تحديث» لقراءة النتيجة المحفوظة دون إعادة الاستيراد.';
2050 |   fail('اكتمل الاستيراد لكن تعذر تحديث عرض الدليل',error);
2051 |  }else{
2052 |   $('clientCatalogImportProgress').textContent='توقف الاستيراد عند '+Number(g.stats.processed||0).toLocaleString('en-US')+' صف. الدفعات الناجحة محفوظة، ويمكن إعادة تشغيل الملف نفسه بصورة آمنة. '+friendlyErrorMessage(error);
2053 |   fail('تعذر استكمال استيراد الأصناف',error);
2054 |  }
2055 | }finally{
2056 |  g.busy=false;$('clientCatalogImportFile').disabled=false;controls.forEach(id=>$(id).disabled=false);
2057 |  $('clientCatalogImportCommit').disabled=!g.count||!g.mapping?.name||!g.mapping?.base_unit;
2058 | }
2059 |}
2060 | function resetProductImport(){
2061 |  state.productImportRows=[];state.productImportRowCount=0;state.productImportHeaders=[];state.productImportMapping={};state.productImportMappingId=null;state.productImportFileName='';
2062 |  $('productImportFile').value='';$('productImportMapping').classList.add('hidden');$('productImportMapping').innerHTML='';
2063 |  $('productImportPreview').textContent='';$('productImportResult').textContent='';$('productImportCommitBtn').disabled=true;
2064 |  $('productImportDetails').innerHTML='';
2065 | }
2066 | async function renderProductImportMapping(){
2067 |  const headers=Object.keys(state.productImportRows[0]||{});if(!headers.length)throw new Error('لم يتم العثور على عناوين أعمدة في الصف الأول.');
2068 |  const {data:saved,error}=await db.from('count_import_mappings').select('id,name,column_mapping,is_default').eq('project_id',state.project.id).eq('source_format',state.productImportSourceFormat).eq('is_default',true).order('created_at',{ascending:false}).limit(1).maybeSingle();
2069 |  if(error)throw error;
2070 |  state.productImportMappingId=saved?.id||null;state.productImportMapping={};
2071 |  for(const f of productImportFields){const candidate=saved?.column_mapping?.[f.key];state.productImportMapping[f.key]=headers.includes(candidate)?candidate:guessProductImportHeader(headers,f.key);}
2072 |  $('productImportMapping').classList.remove('hidden');
2073 |  $('productImportMapping').innerHTML='<div class="panel" style="box-shadow:none;margin:0;padding:12px"><b>مطابقة أعمدة الملف مع بيانات CountFlow</b><p class="hint">يجب ربط SKU أو الباركود والوحدة الأساسية. لا تُنشئ عمليات الاستيراد وحدات تحويل أو تكلفة غير موجودة في الملف.</p><div class="fields">'+productImportFields.map(f=>'<div class="field"><label>'+f.label+'</label><select data-product-import-map="'+f.key+'"><option value="">— تجاهل الحقل —</option>'+headers.map(h=>'<option value="'+esc(h)+'" '+(state.productImportMapping[f.key]===h?'selected':'')+'>'+esc(h)+'</option>').join('')+'</select></div>').join('')+'</div><div class="actions"><input id="productImportMappingName" placeholder="اسم تخطيط الأعمدة" value="'+esc(saved?.name||'')+'" style="min-width:180px;padding:9px;border:1px solid var(--line);border-radius:10px"><label class="hint"><input id="productImportMappingDefault" type="checkbox" '+(saved?.is_default?'checked':'')+'> جعله التخطيط الافتراضي لهذا النوع من الملفات</label><button type="button" id="saveProductImportMapping" class="soft">حفظ تخطيط الأعمدة</button></div></div>';
2074 |  $('productImportMapping').querySelectorAll('[data-product-import-map]').forEach(s=>s.onchange=()=>{state.productImportMapping[s.dataset.productImportMap]=s.value;state.productImportMappingId=null;});
2075 |  $('saveProductImportMapping').onclick=saveProductImportMapping;
2076 | }
2077 | async function saveProductImportMapping(){
2078 |  if(!state.project)return notify('اختر تكليفاً أولاً.',true);
2079 |  const mapping=state.productImportMapping;
2080 |  if(!mapping.name)return notify('اربط عمود اسم الصنف.',true);
2081 |  if(!mapping.base_unit)return notify('اربط عمود الوحدة الأساسية.',true);
2082 |  const name=$('productImportMappingName').value.trim()||('تخطيط '+exportFormatLabel(state.productImportSourceFormat));
2083 |  const makeDefault=$('productImportMappingDefault').checked;
2084 |  try{
2085 |   if(makeDefault){
2086 |    const {error}=await db.from('count_import_mappings').update({is_default:false}).eq('project_id',state.project.id).eq('source_format',state.productImportSourceFormat);
2087 |    if(error)throw error;
2088 |   }
2089 |   const {data,error}=await db.from('count_import_mappings').upsert({project_id:state.project.id,name,source_format:state.productImportSourceFormat,column_mapping:mapping,is_default:makeDefault,created_by:state.user.id},{onConflict:'project_id,name'}).select('id').single();
2090 |   if(error)throw error;state.productImportMappingId=data.id;notify('تم حفظ تخطيط الأعمدة وإعادة استخدامه لهذا التكليف.');
2091 |  }catch(err){fail('تعذر حفظ تخطيط الأعمدة',err);}
2092 | }
2093 | function productImportValue(row,key){
2094 |  const header=state.productImportMapping[key];
2095 |  return header&&Object.prototype.hasOwnProperty.call(row,header)?row[header]:'';
2096 | }
2097 | function normalizeProductImportRow(row,index,sourceRowNumber=null){
2098 |  const value=key=>String(productImportValue(row,key)??'').trim(),rowNumber=Number(sourceRowNumber||row.__countflowRowNumber||index+2);
2099 |  let units=cfParseUnitRows(productImportValue(row,'units'));
2100 |  const baseUnit=value('base_unit'),rawClass=value('unit_class'),rawPrecision=value('decimal_precision');
```

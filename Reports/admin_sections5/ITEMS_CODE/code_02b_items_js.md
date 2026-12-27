# CSV / XLSX / XLS file readers
> Verbatim source excerpts from main; no app source edits.
### countflow-admin.html:1653-1849

```javascript
 const productImportFields=[
  {key:'sku',label:'كود الصنف SKU',aliases:['sku','code','item_code','product_code','كود الصنف','كود','رمز الصنف']},
  {key:'barcode',label:'الباركود',aliases:['barcode','bar_code','ean','upc','باركود','الباركود']},
  {key:'name',label:'اسم الصنف',aliases:['name','item_name','product_name','اسم الصنف','الصنف','الاسم']},
  {key:'category',label:'الفئة / التصنيف',aliases:['category','group','الفئة','التصنيف']},
  {key:'base_unit',label:'الوحدة الأساسية (مطلوبة للصنف الجديد)',aliases:['base_unit','unit','uom','الوحدة','وحدة القياس']},
  {key:'units',label:'الوحدات والتحويلات',aliases:['units','unit_options','الوحدات']},
  {key:'unit_class',label:'فئة وحدة القياس',aliases:['unit_class','measurement_class','فئة الوحدة','نوع القياس']},
  {key:'decimal_precision',label:'دقة الكمية',aliases:['decimal_precision','quantity_precision','دقة الكمية','المنازل العشرية']},
  {key:'expected_qty',label:'الكمية الدفترية المرجعية (تتطلب جلسة)',aliases:['expected_qty','expected_quantity','book_qty','الكمية الدفترية','الرصيد الدفتري']},
  {key:'location_code',label:'كود الموقع (يتطلب جلسة)',aliases:['location_code','location','bin','shelf','الموقع','كود الموقع']},
  {key:'image_url',label:'رابط الصورة HTTPS',aliases:['image_url','image','photo','رابط الصورة']},
  {key:'purchase_unit_cost',label:'سعر شراء الوحدة (اختياري)',aliases:['purchase_unit_cost','purchase_price','unit_cost','price','سعر الشراء','سعر الشراء للوحدة']},
  {key:'currency_code',label:'العملة',aliases:['currency_code','currency','العملة','عملة السعر']},
  {key:'purchase_unit',label:'وحدة الشراء',aliases:['purchase_unit','purchase_uom','unit_of_purchase','وحدة الشراء','وحدة سعر الشراء']},
  {key:'unit_factor_to_base',label:'معامل التحويل للوحدة الأساسية',aliases:['unit_factor_to_base','purchase_unit_factor_to_base','conversion_factor_to_base','معامل التحويل للوحدة الأساسية']},
  {key:'cost_source_type',label:'نوع مصدر السعر',aliases:['cost_source_type','price_source','source_type','مصدر السعر']},
  {key:'cost_source_reference',label:'مرجع مصدر السعر',aliases:['cost_source_reference','invoice_reference','price_reference','مرجع السعر']},
  {key:'cost_source_date',label:'تاريخ السعر',aliases:['cost_source_date','price_date','تاريخ السعر']}
 ];
 function guessProductImportHeader(headers,key){
  const field=productImportFields.find(x=>x.key===key);
  return headers.find(h=>field.aliases.includes(String(h).trim().toLowerCase()))||'';
 }
 function zipRead16(view,offset){return view.getUint16(offset,true);}
 function zipRead32(view,offset){return view.getUint32(offset,true);}
 async function openXlsxZip(file){
  if(!file||typeof file.slice!=='function'||!file.stream)throw new Error('المتصفح لا يدعم قراءة ملفات Excel المتدفقة.');
  if(file.size>256*1024*1024)throw new Error('حجم ملف XLSX يتجاوز الحد الآمن 256MB. قسّم الملف إلى أجزاء أصغر.');
  const tailSize=Math.min(file.size,65557),tail=new Uint8Array(await file.slice(file.size-tailSize).arrayBuffer()),tailView=new DataView(tail.buffer,tail.byteOffset,tail.byteLength);
  let eocd=-1;for(let i=tail.length-22;i>=0;i--){if(zipRead32(tailView,i)===0x06054b50){eocd=i;break;}}
  if(eocd<0)throw new Error('ملف XLSX غير صالح أو لا يحتوي على ZIP directory.');
  if(zipRead16(tailView,eocd+4)!==0||zipRead16(tailView,eocd+6)!==0)throw new Error('ملفات Excel متعددة الأقراص غير مدعومة.');
  const entries=zipRead16(tailView,eocd+10),entriesOnDisk=zipRead16(tailView,eocd+8),directorySize=zipRead32(tailView,eocd+12),directoryOffset=zipRead32(tailView,eocd+16),commentLength=zipRead16(tailView,eocd+20);
  const eocdAbsolute=file.size-tailSize+eocd;
  if(entries!==entriesOnDisk||entries===0xffff||directorySize===0xffffffff||directoryOffset===0xffffffff||eocd+22+commentLength!==tail.length)throw new Error('صيغة XLSX ZIP64 أو بنية أرشيف غير مدعومة.');
  if(entries>10000||directorySize>32*1024*1024||directoryOffset+directorySize>eocdAbsolute)throw new Error('بيانات فهرس XLSX تتجاوز الحدود الآمنة.');
  const directory=new Uint8Array(await file.slice(directoryOffset,directoryOffset+directorySize).arrayBuffer()),view=new DataView(directory.buffer,directory.byteOffset,directory.byteLength),map=new Map();let offset=0;
  for(let i=0;i<entries;i++){
   if(offset+46>directory.length||zipRead32(view,offset)!==0x02014b50)throw new Error('فهرس XLSX المركزي تالف.');
   const flags=zipRead16(view,offset+8),method=zipRead16(view,offset+10),crc32=zipRead32(view,offset+16),compressedSize=zipRead32(view,offset+20),uncompressedSize=zipRead32(view,offset+24),nameLength=zipRead16(view,offset+28),extraLength=zipRead16(view,offset+30),comment=zipRead16(view,offset+32),disk=zipRead16(view,offset+34),localOffset=zipRead32(view,offset+42);
   if(disk!==0||(flags&1)||(flags&0x40)||![0,8].includes(method)||compressedSize===0xffffffff||uncompressedSize===0xffffffff||localOffset===0xffffffff)throw new Error('ملف XLSX يحتوي على تشفير أو ضغط أو امتداد ZIP غير مدعوم.');
   if(offset+46+nameLength+extraLength+comment>directory.length)throw new Error('بيانات اسم ملف داخل XLSX غير مكتملة.');
   const name=new TextDecoder('utf-8').decode(directory.slice(offset+46,offset+46+nameLength)).replace(/\\/g,'/');
   if(name.startsWith('/')||name.split('/').includes('..'))throw new Error('مسار داخلي غير صالح في ملف XLSX.');
   if(map.has(name))throw new Error('أرشيف XLSX يحتوي على اسم عنصر مكرر.');
   map.set(name,{name,flags,method,crc32,compressedSize,uncompressedSize,localOffset});
   offset+=46+nameLength+extraLength+comment;
  }
  if(offset!==directory.length)throw new Error('حجم فهرس ZIP لا يطابق عدد عناصر XLSX.');
  if(!map.has('xl/workbook.xml'))throw new Error('لم يتم العثور على xl/workbook.xml؛ الملف ليس XLSX صالحاً.');
  return map;
 }
 const xlsxCrcTable=(()=>{const table=new Uint32Array(256);for(let n=0;n<256;n++){let c=n;for(let k=0;k<8;k++)c=(c&1)?(0xedb88320^(c>>>1)):(c>>>1);table[n]=c>>>0;}return table;})();
 async function streamZipEntry(file,entry,maxBytes,onChunk){
  if(!entry)throw new Error('عنصر مطلوب غير موجود داخل ملف XLSX.');
  if(entry.uncompressedSize>maxBytes)throw new Error('ورقة Excel أو جدول النصوص يتجاوز حد القراءة الآمن ('+Math.round(maxBytes/1024/1024)+'MB). قسّم الملف.');
  const header=new DataView(await file.slice(entry.localOffset,entry.localOffset+30).arrayBuffer());
  if(header.byteLength<30||zipRead32(header,0)!==0x04034b50)throw new Error('رأس عنصر XLSX المحلي غير صالح.');
  const nameLength=zipRead16(header,26),extraLength=zipRead16(header,28),dataStart=entry.localOffset+30+nameLength+extraLength,dataEnd=dataStart+entry.compressedSize;
  if(dataEnd>file.size)throw new Error('بيانات عنصر XLSX تتجاوز نهاية الملف.');
  let stream=file.slice(dataStart,dataEnd).stream();
  if(entry.method===8){
   if(typeof DecompressionStream!=='function')throw new Error('هذا المتصفح لا يدعم فك ضغط XLSX المتدفق. استخدم متصفحاً حديثاً أو صدّر الملف CSV.');
   try{stream=stream.pipeThrough(new DecompressionStream('deflate-raw'));}catch(e){throw new Error('تعذر تهيئة فك ضغط XLSX المتدفق: '+(e?.message||e));}
  }
  const reader=stream.getReader();let total=0,crc=0xffffffff;
  try{
   while(true){
    const {value,done}=await reader.read();if(done)break;if(!value)continue;
    total+=value.byteLength;if(total>maxBytes||total>entry.uncompressedSize){await reader.cancel();throw new Error('حجم المحتوى المفكوك في XLSX يتجاوز الحدود المعلنة.');}
    for(let i=0;i<value.length;i++)crc=xlsxCrcTable[(crc^value[i])&255]^(crc>>>8);
    await onChunk(value);
   }
  }catch(error){try{await reader.cancel(error);}catch(_){}throw error;}finally{reader.releaseLock();}
  if(total!==entry.uncompressedSize)throw new Error('حجم عنصر XLSX بعد فك الضغط لا يطابق الفهرس.');
  if(((crc^0xffffffff)>>>0)!==(entry.crc32>>>0))throw new Error('فشل التحقق من سلامة CRC لبيانات XLSX.');
 }
 async function readXlsxEntryText(file,entry,maxBytes){
  const decoder=new TextDecoder('utf-8',{fatal:false});let text='';
  await streamZipEntry(file,entry,maxBytes,chunk=>{text+=decoder.decode(chunk,{stream:true});if(text.length>maxBytes)throw new Error('ملف XML داخل XLSX أكبر من الحد الآمن.');});
  text+=decoder.decode();return text;
 }
 function xmlAttr(source,name){
  const doubleQuoted=new RegExp('\\b'+name+'\\s*=\\s*"([^"]*)"','i').exec(source||'');
  if(doubleQuoted)return doubleQuoted[1];
  const singleQuoted=new RegExp("\\b"+name+"\\s*=\\s*'([^']*)'","i").exec(source||'');
  return singleQuoted?singleQuoted[1]:'';
 }
 function xmlText(value){return String(value??'').replace(/&#x([0-9a-f]+);/gi,(_,h)=>String.fromCodePoint(parseInt(h,16))).replace(/&#([0-9]+);/g,(_,n)=>String.fromCodePoint(parseInt(n,10))).replace(/&lt;/g,'<').replace(/&gt;/g,'>').replace(/&quot;/g,'"').replace(/&apos;/g,"'").replace(/&amp;/g,'&');}
 async function streamXmlRecords(file,entry,tag,maxBytes,maxRecordBytes,onRecord){
  const decoder=new TextDecoder('utf-8',{fatal:false}),startRe=new RegExp('<'+tag+'\\b[^>]*>','i'),close='</'+tag+'>';let pending='';
  const drain=async()=>{
   while(true){
    const start=pending.search(startRe);if(start<0){pending=pending.slice(-64);return;}
    if(start>0)pending=pending.slice(start);
    const openEnd=pending.indexOf('>');if(openEnd<0)return;
    if(pending[openEnd-1]==='/'){pending=pending.slice(openEnd+1);continue;}
    const closeAt=pending.indexOf(close,openEnd+1);if(closeAt<0)return;
    const record=pending.slice(0,closeAt+close.length);pending=pending.slice(closeAt+close.length);
    if(record.length>maxRecordBytes)throw new Error('صف Excel واحد يتجاوز حد الحجم الآمن.');
    await onRecord(record);
   }
  };
  await streamZipEntry(file,entry,maxBytes,async chunk=>{pending+=decoder.decode(chunk,{stream:true});await drain();if(pending.length>maxRecordBytes+128)throw new Error('سجل XML في XLSX أكبر من الحد الآمن.');});
  pending+=decoder.decode();await drain();
  if(pending.includes('<'+tag))throw new Error('انتهى ملف XLSX داخل سجل XML غير مكتمل.');
 }
 function parseXlsxSharedString(record){let result='';for(const m of record.matchAll(/<t\b[^>]*>([\s\S]*?)<\/t>/g))result+=xmlText(m[1]);return result;}
 function parseXlsxStyles(xml){
  const custom=new Map(),formats=/<numFmts\b[^>]*>([\s\S]*?)<\/numFmts>/i.exec(xml||'');
  for(const m of (formats?.[1]||'').matchAll(/<numFmt\b([^>]*)\/?>/gi))custom.set(Number(xmlAttr(m[1],'numFmtId')),xmlAttr(m[1],'formatCode'));
  const block=/<cellXfs\b[^>]*>([\s\S]*?)<\/cellXfs>/i.exec(xml||''),result=[],builtin=new Set([14,15,16,17,18,19,20,21,22,27,28,29,30,31,32,33,34,35,36,45,46,47,50,51,52,53,54,55,56,57,58]);
  for(const m of (block?.[1]||'').matchAll(/<xf\b([^>]*)\/?>/gi)){const id=Number(xmlAttr(m[1],'numFmtId')||0),fmt=String(custom.get(id)||'').replace(/"[^"]*"/g,'').replace(/\\./g,'').replace(/\[[^\]]*\]/g,'');result.push(builtin.has(id)||(/[ymdhs]/i.test(fmt)&&id>=164));}
  return result;
 }
 function excelColumnIndex(reference){const letters=/^[A-Z]+/i.exec(reference||'')?.[0]?.toUpperCase()||'';let n=0;for(const c of letters)n=n*26+c.charCodeAt(0)-64;return n?n-1:-1;}
 function excelSerialDate(serial,date1904){const base=date1904?Date.UTC(1904,0,1):Date.UTC(1899,11,30),d=new Date(base+Number(serial)*86400000);return Number.isNaN(d.getTime())?'':(Number(serial)%1?d.toISOString():d.toISOString().slice(0,10));}
 function xlsxCellValue(cellXml,attrs,shared,styles,date1904){
  const type=xmlAttr(attrs,'t'),style=Number(xmlAttr(attrs,'s')||0);
  if(type==='inlineStr'){let text='';for(const m of cellXml.matchAll(/<t\b[^>]*>([\s\S]*?)<\/t>/g))text+=xmlText(m[1]);return text;}
  const v=/<v\b[^>]*>([\s\S]*?)<\/v>/i.exec(cellXml)?.[1];if(v===undefined)return '';
  const raw=xmlText(v);
  if(type==='s'){const i=Number(raw);if(!Number.isInteger(i)||i<0||i>=shared.length)throw new Error('مرجع shared string غير صالح في XLSX.');return shared[i];}
  if(type==='b')return raw==='1'?'TRUE':'FALSE';
  if(type==='e'||type==='d')return raw;
  if(styles[style]&&raw!==''&&Number.isFinite(Number(raw)))return excelSerialDate(raw,date1904);
  return raw;
 }
 function makeUniqueXlsxHeaders(values){
  const used=new Set();return values.map((v,i)=>{const base=String(v??'').trim()||('Column '+(i+1));let name=base,n=2;while(used.has(name.toLowerCase()))name=base+' ('+(n++)+')';used.add(name.toLowerCase());return name;});
 }
 async function streamXlsxProductRows(file,onRow){
  const zip=await openXlsxZip(file),workbook=await readXlsxEntryText(file,zip.get('xl/workbook.xml'),4*1024*1024),rels=await readXlsxEntryText(file,zip.get('xl/_rels/workbook.xml.rels'),4*1024*1024);
  const firstSheet=/<sheet\b([^>]*)\/?>/i.exec(workbook)?.[1];if(!firstSheet)throw new Error('لا توجد ورقة عمل داخل ملف XLSX.');
  const rid=xmlAttr(firstSheet,'r:id');if(!rid)throw new Error('تعذر تحديد علاقة ورقة العمل الأولى.');
  let target='';for(const m of rels.matchAll(/<Relationship\b([^>]*)\/?>/gi)){if(xmlAttr(m[1],'Id')===rid){if(/TargetMode\s*=\s*["']External/i.test(m[1]))throw new Error('رابط خارجي لورقة العمل غير مسموح.');target=xmlAttr(m[1],'Target');break;}}
  if(!target)throw new Error('مسار ورقة العمل الأولى غير موجود في علاقات XLSX.');
  const rawTarget=target.startsWith('/')?target.slice(1):'xl/'+target,parts=[];
  for(const part of rawTarget.split('/')){if(part==='.'||!part)continue;if(part==='..'){if(!parts.length)throw new Error('مسار ورقة عمل غير آمن.');parts.pop();}else parts.push(part);}
  const sheetPath=parts.join('/'),sheet=zip.get(sheetPath);if(!sheet)throw new Error('ملف XML الخاص بورقة العمل الأولى غير موجود: '+sheetPath);
  let shared=[];const sharedEntry=zip.get('xl/sharedStrings.xml');
  if(sharedEntry){let totalChars=0;await streamXmlRecords(file,sharedEntry,'si',64*1024*1024,1024*1024,record=>{const value=parseXlsxSharedString(record);totalChars+=value.length;if(shared.length>=300000||totalChars>48*1024*1024)throw new Error('جدول النصوص المشتركة في Excel يتجاوز الحد الآمن. قسّم الملف.');shared.push(value);});}
  let styles=[];const stylesEntry=zip.get('xl/styles.xml');if(stylesEntry)styles=parseXlsxStyles(await readXlsxEntryText(file,stylesEntry,8*1024*1024));
  const date1904=/\<workbookPr\b[^>]*date1904\s*=\s*["'](?:1|true)["']/i.test(workbook);
  let headers=null,headerRowNumber=0,count=0;
  await streamXmlRecords(file,sheet,'row',384*1024*1024,2*1024*1024,async record=>{
   const rowAttrs=/<row\b([^>]*)>/i.exec(record)?.[1]||'',rowNumber=Number(xmlAttr(rowAttrs,'r'))||0,cells=new Map();let highest=-1;
   for(const m of record.matchAll(/<c\b([^>]*)>([\s\S]*?)<\/c>|<c\b([^>]*)\/>/g)){
    const attrs=m[1]||m[3]||'',body=m[2]||'',index=excelColumnIndex(xmlAttr(attrs,'r'));if(index<0)continue;
    if(index>255)throw new Error('ورقة Excel تحتوي على أكثر من 256 عموداً في سجل واحد.');
    cells.set(index,xlsxCellValue(body,attrs,shared,styles,date1904));if(index>highest)highest=index;
   }
   if(highest<0)return;
   if(!headers){headers=makeUniqueXlsxHeaders(Array.from({length:highest+1},(_,i)=>cells.get(i)??''));headerRowNumber=rowNumber||1;return;}
   const recordRow={};headers.forEach((h,i)=>recordRow[h]=cells.get(i)??'');
   if(!headers.some(h=>String(recordRow[h]??'').trim()!==''))return;
   Object.defineProperty(recordRow,'__countflowRowNumber',{value:rowNumber||headerRowNumber+count+1,enumerable:false});
   count++;if(onRow)await onRow(recordRow);
  });
  if(!headers)throw new Error('لم يتم العثور على صف عناوين في ورقة Excel الأولى.');
  return {headers,count};
 }
 async function parseProductImportFile(file){
  const ext=(file.name.split('.').pop()||'').toLowerCase();
  if(ext==='xlsx'){
   const sample=[],parsed=await streamXlsxProductRows(file,row=>{if(sample.length<20)sample.push(row);});
   return {rows:null,sample,count:parsed.count,headers:parsed.headers,streaming:true};
  }
  if(ext==='xls'){
   if(file.size>8*1024*1024)throw new Error('ملفات XLS الثنائية القديمة محدودة بـ8MB لتجنب استهلاك الذاكرة. احفظ الملف بصيغة XLSX ثم أعد المحاولة.');
   if(!window.XLSX)throw new Error('مكتبة قراءة ملفات XLS القديمة غير متاحة.');
   const book=XLSX.read(await file.arrayBuffer(),{type:'array',cellDates:false});
   if(!book.SheetNames?.length)throw new Error('ملف XLS لا يحتوي على أوراق عمل.');
   const rows=XLSX.utils.sheet_to_json(book.Sheets[book.SheetNames[0]],{defval:'',raw:false,blankrows:false});
   return {rows,sample:rows.slice(0,20),count:rows.length,headers:Object.keys(rows[0]||{}),streaming:false,legacyBinary:true};
  }
  if(ext==='csv'){
   if(!window.Papa)throw new Error('مكتبة قراءة CSV غير متاحة. أعد تحميل الصفحة ثم حاول مرة أخرى.');
   return await new Promise((resolve,reject)=>{
    const sample=[],headers=[];let count=0,parseErrors=0;
    Papa.parse(file,{header:true,skipEmptyLines:'greedy',dynamicTyping:false,transformHeader:x=>String(x||'').trim(),
     step:r=>{if(r.errors?.length){parseErrors+=r.errors.length;return;}const row=r.data||{};if(!Object.keys(row).some(k=>String(row[k]??'').trim()!==''))return;if(!headers.length)headers.push(...(r.meta?.fields||Object.keys(row)));count++;if(sample.length<20)sample.push(row);},
     complete:()=>resolve({rows:null,sample,count,headers,streaming:true,parseErrors}),error:reject});
   });
  }
  throw new Error('امتداد الملف غير مدعوم. استخدم XLSX أو CSV أو XLS صغيراً حتى 8MB.');
 }
 async function hashFileInChunks(file){
  let previous=new Uint8Array(32),offset=0;const chunkSize=1024*1024;
  while(offset<file.size){
   const part=new Uint8Array(await file.slice(offset,Math.min(file.size,offset+chunkSize)).arrayBuffer());
   const input=new Uint8Array(previous.length+part.length);input.set(previous);input.set(part,previous.length);
   previous=new Uint8Array(await crypto.subtle.digest('SHA-256',input));offset+=part.length;
  }
  return 'sha256-chain-v1:'+Array.from(previous,v=>v.toString(16).padStart(2,'0')).join('');
 }
```

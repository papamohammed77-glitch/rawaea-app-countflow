import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import vm from "node:vm";
import { deflateRawSync } from "node:zlib";
import { fileURLToPath } from "node:url";
import path from "node:path";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const read = (p) => fs.readFileSync(path.join(root, p), "utf8");

function createClassList() {
  const values = new Set();
  return {
    toggle(name, force) {
      if (force === undefined) force = !values.has(name);
      if (force) values.add(name); else values.delete(name);
      return force;
    },
    contains(name) { return values.has(name); },
  };
}

function inlineScripts(html) {
  const scripts = [];
  let cursor = 0;
  const lower = html.toLowerCase();
  while (cursor < html.length) {
    const start = lower.indexOf("<script", cursor);
    if (start < 0) break;
    const openEnd = html.indexOf(">", start);
    if (openEnd < 0) break;
    const closeStart = lower.indexOf("</script>", openEnd + 1);
    if (closeStart < 0) break;
    const source = html.slice(openEnd + 1, closeStart);
    if (source.trim()) scripts.push(source);
    cursor = closeStart + 9;
  }
  return scripts;
}

function crc32(bytes) {
  let crc = 0xffffffff;
  for (const byte of bytes) {
    crc ^= byte;
    for (let bit = 0; bit < 8; bit++) {
      crc = (crc & 1) ? (0xedb88320 ^ (crc >>> 1)) : (crc >>> 1);
    }
  }
  return (crc ^ 0xffffffff) >>> 0;
}

function zipArchive(entries, corruptEntry = null) {
  const localParts = [];
  const directoryParts = [];
  let localOffset = 0;
  for (const [name, content] of entries) {
    const fileName = Buffer.from(name, "utf8");
    const data = Buffer.from(content, "utf8");
    const compressed = deflateRawSync(data, { level: 6 });
    const checksum = (crc32(data) ^ (name === corruptEntry ? 1 : 0)) >>> 0;
    const local = Buffer.alloc(30);
    local.writeUInt32LE(0x04034b50, 0);
    local.writeUInt16LE(20, 4);
    local.writeUInt16LE(0, 6);
    local.writeUInt16LE(8, 8);
    local.writeUInt32LE(checksum, 14);
    local.writeUInt32LE(compressed.length, 18);
    local.writeUInt32LE(data.length, 22);
    local.writeUInt16LE(fileName.length, 26);
    local.writeUInt16LE(0, 28);
    localParts.push(local, fileName, compressed);

    const central = Buffer.alloc(46);
    central.writeUInt32LE(0x02014b50, 0);
    central.writeUInt16LE(20, 4);
    central.writeUInt16LE(20, 6);
    central.writeUInt16LE(0, 8);
    central.writeUInt16LE(8, 10);
    central.writeUInt32LE(checksum, 16);
    central.writeUInt32LE(compressed.length, 20);
    central.writeUInt32LE(data.length, 24);
    central.writeUInt16LE(fileName.length, 28);
    central.writeUInt16LE(0, 30);
    central.writeUInt16LE(0, 32);
    central.writeUInt16LE(0, 34);
    central.writeUInt32LE(0, 38);
    central.writeUInt32LE(localOffset, 42);
    directoryParts.push(central, fileName);
    localOffset += local.length + fileName.length + compressed.length;
  }
  const directory = Buffer.concat(directoryParts);
  const eocd = Buffer.alloc(22);
  eocd.writeUInt32LE(0x06054b50, 0);
  eocd.writeUInt16LE(entries.length, 8);
  eocd.writeUInt16LE(entries.length, 10);
  eocd.writeUInt32LE(directory.length, 12);
  eocd.writeUInt32LE(localOffset, 16);
  return Buffer.concat([...localParts, directory, eocd]);
}

function makeXlsx(rowCount, { corruptSheetCrc = false, traversalEntry = false } = {}) {
  const shared = ["SKU", "Name", "Category", "Price", "Count Date", "General"];
  const sharedXml = '<?xml version="1.0" encoding="UTF-8"?>' +
    '<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" count="6" uniqueCount="6">' +
    shared.map((v) => '<si><t>' + v + '</t></si>').join("") + '</sst>';
  const workbook = '<?xml version="1.0" encoding="UTF-8"?>' +
    '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" ' +
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">' +
    '<workbookPr date1904="0"/><sheets><sheet name="Products" sheetId="1" r:id="rId1"/></sheets></workbook>';
  const rels = '<?xml version="1.0" encoding="UTF-8"?>' +
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">' +
    '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>' +
    '</Relationships>';
  const styles = '<?xml version="1.0" encoding="UTF-8"?>' +
    '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">' +
    '<numFmts count="1"><numFmt numFmtId="164" formatCode="yyyy-mm-dd"/></numFmts>' +
    '<cellXfs count="2"><xf numFmtId="0"/><xf numFmtId="164"/></cellXfs></styleSheet>';
  let sheet = '<?xml version="1.0" encoding="UTF-8"?>' +
    '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>' +
    '<row r="1">' +
    '<c r="A1" t="s"><v>0</v></c><c r="B1" t="s"><v>1</v></c>' +
    '<c r="C1" t="s"><v>2</v></c><c r="D1" t="s"><v>3</v></c><c r="E1" t="s"><v>4</v></c></row>';
  for (let i = 1; i <= rowCount; i++) {
    const row = i + 1;
    sheet += '<row r="' + row + '">' +
      '<c r="A' + row + '" t="inlineStr"><is><t>SKU-' + String(i).padStart(6, "0") + '</t></is></c>' +
      '<c r="B' + row + '" t="inlineStr"><is><t>Product ' + i + '</t></is></c>' +
      (i % 7 ? '<c r="C' + row + '" t="s"><v>5</v></c>' : '') +
      (i % 11 ? '<c r="D' + row + '"><v>' + (i / 10) + '</v></c>' : '') +
      '<c r="E' + row + '" s="1"><v>46000</v></c></row>';
  }
  sheet += '</sheetData></worksheet>';
  const entries = [
    ["[Content_Types].xml", '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"/>'],
    ["xl/workbook.xml", workbook],
    ["xl/_rels/workbook.xml.rels", rels],
    ["xl/sharedStrings.xml", sharedXml],
    ["xl/styles.xml", styles],
    ["xl/worksheets/sheet1.xml", sheet],
  ];
  if (traversalEntry) entries.push(["../outside.xml", "<x/>"]);
  return zipArchive(entries, corruptSheetCrc ? "xl/worksheets/sheet1.xml" : null);
}

function getXlsxReader() {
  const html = read("countflow-admin.html");
  const scripts = inlineScripts(html);
  const script = scripts.find((s) => s.includes("function zipRead16") && s.includes("async function streamXlsxProductRows"));
  assert.ok(script, "CountFlow XLSX streaming implementation must exist in the admin app");
  const start = script.indexOf("function zipRead16");
  const end = script.indexOf("async function parseProductImportFile(file)", start);
  assert.ok(start >= 0 && end > start, "Could not isolate the XLSX streaming helpers");
  const source = script.slice(start, end) + "\n globalThis.__countflowStreamXlsx = streamXlsxProductRows;";
  const context = vm.createContext({
    Blob, DataView, DecompressionStream, Map, Set, TextDecoder, Uint8Array,
    Date, Number, String, RegExp, Error, Math, Object,
  });
  vm.runInContext(source, context, { timeout: 10000 });
  return context.__countflowStreamXlsx;
}

test("all operational application scripts pass JavaScript syntax checks", () => {
  for (const file of ["countflow-admin.html", "Countflow-supervisor.html", "countflow.html"]) {
    const scripts = inlineScripts(read(file));
    assert.ok(scripts.length, file + " must contain its application script");
    for (const [index, source] of scripts.entries()) {
      try {
        new vm.Script(source, { filename: file + "#script" + index });
      } catch (error) {
        assert.fail(file + " script " + index + " syntax error: " + String(error?.stack || error));
      }
    }
  }
  for (const file of ["countflow-core.js", "countflow-sw.js"]) {
    assert.doesNotThrow(() => new vm.Script(read(file), { filename: file }));
  }
});

test("XLSX reader streams a 90,000-row sheet with shared strings, inline values and dates", async () => {
  const parse = getXlsxReader();
  const file = new Blob([makeXlsx(90000)]);
  let count = 0;
  let first;
  let seventh;
  let eleventh;
  let last;
  const result = await parse(file, (row) => {
    count++;
    if (count === 1) first = row;
    if (count === 7) seventh = row;
    if (count === 11) eleventh = row;
    if (count === 90000) last = row;
  });
  assert.equal(count, 90000);
  assert.deepEqual(Array.from(result.headers), ["SKU", "Name", "Category", "Price", "Count Date"]);
  assert.equal(first.SKU, "SKU-000001");
  assert.equal(first.Name, "Product 1");
  assert.equal(first.Category, "General");
  assert.equal(first.Price, "0.1");
  assert.equal(first["Count Date"], "2025-12-09");
  assert.equal(first.__countflowRowNumber, 2);
  assert.equal(Object.keys(first).includes("__countflowRowNumber"), false);
  assert.equal(seventh.Category, "");
  assert.equal(eleventh.Price, "");
  assert.equal(last.SKU, "SKU-090000");
  assert.equal(last.__countflowRowNumber, 90001);
});

test("XLSX reader rejects a corrupted worksheet CRC", async () => {
  const parse = getXlsxReader();
  const file = new Blob([makeXlsx(120, { corruptSheetCrc: true })]);
  await assert.rejects(() => parse(file, () => {}), /CRC/);
});

test("XLSX reader rejects unsafe ZIP entry paths", async () => {
  const parse = getXlsxReader();
  const file = new Blob([makeXlsx(2, { traversalEntry: true })]);
  await assert.rejects(() => parse(file, () => {}), /مسار داخلي غير صالح/);
});


test("CSV and XLSX import retain source row numbers during skipped rows", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /function normalizeProductImportRow\(row,index,sourceRowNumber=null\)/);
  assert.match(admin, /sourceRowNumber\|\|row\.__countflowRowNumber\|\|index\+2/);
  assert.match(admin, /const currentSourceRow=sourceRowNumber\+\+/);
  assert.match(admin, /skipEmptyLines:false/);
  assert.match(admin, /streamXlsxProductRows\(file,async row=>/);
  assert.match(admin, /pending\.push\(normalizeProductImportRow\(row,rowIndex\)\)/);
});

test("G16-A-FIX-4 D1: Counter access follows account + operation assignment; device is telemetry only",()=>{
 const counter=read("countflow.html");
 const supervisor=read("Countflow-supervisor.html");
 const migration=read("database/migrations/20261229011807_countflow_g16a_fix4_remove_device_approval_gate_v1.sql");
 assert.doesNotMatch(counter,/deviceReady|approvalKey|countflow-device-approved|DEVICE_NOT_APPROVED|ACTIVE_APPROVED_DEVICE_REQUIRED|هذا الجهاز غير معتمد/);
 assert.match(counter,/bindDeviceIdentity\(member,project\)/);
 assert.match(counter,/rpc\('count_touch_presence'/);
 assert.match(counter,/rpc\('count_touch_presence'/);
 assert.match(counter,/function updateCounterSaveState\(\)[\s\S]*?member\?\.app_permission==='app\.counter\.access'[\s\S]*?localPaused/);
 assert.doesNotMatch(supervisor,/data-device-approve|data-device-waive|count_supervisor_set_device_status|count_waive_device_queue|اعتماد الجهاز|تجاوز موثق/);
 assert.match(supervisor,/async function loadPresence\(\)/);
 assert.match(supervisor,/fetchAllRows\('count_presence'/);
 assert.doesNotMatch(supervisor,/حضور الفريق والأجهزة والمزامنة|جهاز للتتبع|لا توجد أجهزة مسجلة/);
 assert.match(migration,/status='active'/);
 assert.match(migration,/VALUES\([^;]*'active'/s);
 assert.doesNotMatch(migration,/\bstatus\s*=\s*'pending'|\bstatus\s*=\s*'revoked'|THEN 'pending'|DEVICE_PENDING_APPROVAL|DEVICE_REVOKED/i);
 assert.match(migration,/DROP FUNCTION public\.count_supervisor_set_device_status/);
 const admin=read("countflow-admin.html");
 assert.match(admin,/count_waive_device_queue/,"The Admin queue workflow is intentionally outside Supervisor device approval");
});

test("Counter camera authorization depends on account and active operation, never device approval",()=>{
 const counter=read("countflow.html");
 assert.match(counter,/async function cameraStart\(\)[\s\S]*?member\?\.app_permission!=='app\.counter\.access'/);
 assert.match(counter,/async function touchPresence\(state\)[\s\S]*?rpc\('count_touch_presence'/);
 assert.doesNotMatch(counter,/deviceReady|countflow-device-approved|DEVICE_NOT_APPROVED/);
});

test("Counter boot uses the authorized membership scope without requiring a visible project row", () => {
  const counter = read("countflow.html");
  const bootStart = counter.indexOf("async function boot()");
  const bootEnd = counter.indexOf("function renderLocationNavigation()", bootStart);
  assert.ok(bootStart >= 0 && bootEnd > bootStart, "Counter boot block must exist");
  const boot = counter.slice(bootStart, bootEnd);
  assert.doesNotMatch(boot, /from\('count_projects'\)/, "RLS-hidden project metadata must not block app boot");
  assert.match(boot, /availableMemberships=allowedMemberships\.map/);
  assert.match(counter, /member=m;project=\{id:m\.project_id\}/);
  assert.doesNotMatch(counter, /project\.name|availableProjects/);
});


test("Counter Today uses each operation's IANA timezone to classify the scheduled day", () => {
  const counter = read("countflow.html");
  const start = counter.indexOf("function counterTimeZone(");
  const end = counter.indexOf("function counterScheduleLabel(", start);
  assert.ok(start >= 0 && end > start, "Counter schedule timezone helpers must exist");
  const source = counter.slice(start, end) + "\nglobalThis.__counterTimeZone = counterTimeZone; globalThis.__counterDateKey = counterDateKeyInZone;";
  const context = vm.createContext({ Intl, Date, String });
  vm.runInContext(source, context, { timeout: 10000 });
  const instant = "2026-12-07T22:30:00.000Z";
  assert.equal(context.__counterDateKey(instant, "Africa/Cairo"), "2026-12-08");
  assert.equal(context.__counterDateKey(instant, "Asia/Riyadh"), "2026-12-08");
  assert.equal(context.__counterDateKey(instant, "Asia/Dubai"), "2026-12-08");
  assert.equal(context.__counterDateKey(instant, "UTC"), "2026-12-07");
  assert.equal(context.__counterTimeZone("Invalid/Unknown"), "Africa/Cairo");
});

test("Counter does not select the first assigned operation after authentication", () => {
  const counter = read("countflow.html");
  assert.ok(counter.includes('id="todayView"'));
  assert.ok(counter.includes("data-open-session="));
  assert.ok(counter.includes("async function openAssignedSession("));
  assert.ok(counter.includes("function renderTodayView(message)"));
  assert.ok(!counter.includes("activateAssignedSession(assignedSessions[0]"));
  assert.ok(counter.includes("counterSessionAllowsCounting(next.status)"));
  assert.ok(counter.includes("returnToToday"));
  assert.ok(counter.includes("schedule_timezone"));
});

test("Counter count-entry flow allows planned, active, paused and review while terminal sessions remain closed", () => {
  const counter=read("countflow.html");
  assert.ok(counter.includes("const COUNTER_OPEN_SESSION_STATES=new Set(['planned','active','paused','review'])"));
  assert.ok(counter.includes("function counterSessionAllowsCounting(status)"));
  assert.ok(counter.includes("const retryable=failed.filter(x=>x.entry_kind!=='legacy_unknown_capture'&&currentSessionId&&x.session_id===currentSessionId&&counterSessionAllowsCounting(session?.status))"));
  assert.ok(counter.includes("counterCanHoldScreenLock"));
  assert.ok(!counter.includes("const beforeStart=session?.status==='planned'"));
  assert.ok(!counter.includes("المشرف لم يبدأ العملية بعد"));
  const resolverStart=counter.indexOf("async function resolveBarcode(");
  const resolverEnd=counter.indexOf("\nasync function ",resolverStart+10);
  assert.ok(resolverStart>=0&&resolverEnd>resolverStart);
  assert.ok(counter.slice(resolverStart,resolverEnd).includes("counterSessionAllowsCounting(session.status)"));
  const queueStart=counter.indexOf("async function syncQueue()");
  const queueEnd=counter.indexOf("\nasync function ",queueStart+10);
  assert.ok(queueStart>=0&&queueEnd>queueStart);
  assert.ok(!counter.slice(queueStart,queueEnd).includes("session.status==='planned'"));
  const cameraStart=counter.indexOf("async function cameraStart()");
  const cameraEnd=counter.indexOf("\nasync function ",cameraStart+10);
  assert.ok(cameraStart>=0&&cameraEnd>cameraStart);
  assert.ok(counter.slice(cameraStart,cameraEnd).includes("counterSessionAllowsCounting(session.status)"));
  const migration=read("supabase/migrations/20270101004626_countflow_g19c2afix_remove_start_gate.sql");
  assert.ok(migration.includes("status IN ('planned','active','paused','review')"));
  assert.ok(migration.includes("SESSION_COMPLETED"));
  assert.ok(migration.includes("SESSION_CANCELLED"));
  const unknownMigration=read("supabase/migrations/20270101005933_countflow_g19c2afix_unknown_entry_start_gate.sql");
  assert.ok(unknownMigration.includes("public.count_record_unknown_entry"));
  assert.ok(unknownMigration.includes("counting_private.guard_unknown_count_entry_scope"));
  assert.ok(unknownMigration.includes("status IN (''planned'',''active'',''paused'',''review'')"));
  assert.ok(unknownMigration.includes("SESSION_COMPLETED"));
  assert.ok(unknownMigration.includes("SESSION_CANCELLED"));
});

test("time KPI migration derives entries/hour, productive gaps and idle gaps from counted_at", () => {
  const migration=read("supabase/migrations/20270101012500_countflow_g19c2afix_time_kpis.sql");
  assert.ok(migration.includes("count_operation_member_time_kpis"));
  assert.ok(migration.includes("SECURITY INVOKER"));
  assert.ok(migration.includes("STABLE"));
  assert.ok(migration.includes("counted_at"));
  assert.ok(migration.includes("PARTITION BY e.member_id"));
  assert.ok(migration.includes("gap_seconds BETWEEN 0 AND 300"));
  assert.ok(migration.includes("gap_seconds>300"));
  assert.ok(migration.includes("entries_per_hour"));
  assert.ok(migration.includes("average_item_seconds"));
  assert.ok(migration.includes("median_item_seconds"));
  assert.ok(migration.includes("idle_gap_count"));
  assert.ok(!migration.includes("CREATE TABLE"));
  assert.ok(!migration.includes("ALTER TABLE"));
});

test("first successful count insert auto-activates a planned session", () => {
  const migration=read("supabase/migrations/20270101011046_countflow_g19c2afix_auto_active_first_count.sql");
  assert.ok(migration.includes("counting_private.auto_activate_session_after_first_count"));
  assert.ok(migration.includes("SECURITY DEFINER"));
  assert.ok(migration.includes("SET search_path TO ''"));
  assert.ok(migration.includes("NEW.entry_kind IS DISTINCT FROM 'count'"));
  assert.ok(migration.includes("SET status='active'"));
  assert.ok(migration.includes("AND status='planned'"));
  assert.ok(migration.includes("AFTER INSERT ON public.count_entries"));
  assert.ok(migration.includes("WHEN (NEW.entry_kind='count')"));
  assert.ok(migration.includes("REVOKE ALL ON FUNCTION counting_private.auto_activate_session_after_first_count() FROM PUBLIC, anon, authenticated"));
});

test("G19B Counter Today keeps planned assignments visible across schedule dates", () => {
  const counter = read("countflow.html");
  const start = counter.indexOf("function renderTodayView(message){");
  const end = counter.indexOf("async function openAssignedSession(", start);
  const renderer = counter.slice(start, end);
  assert.ok(renderer.includes("buckets={today:[],ongoing:[],upcoming:[],unscheduled:[],overdue:[]}"));
  assert.ok(renderer.includes("buckets.unscheduled.push(item)"));
  assert.ok(renderer.includes("buckets.overdue.push(item)"));
  assert.ok(renderer.includes("buckets.today.push(item)"));
  assert.ok(renderer.includes("buckets.upcoming.push(item)"));
  assert.ok(renderer.includes("عمليات قادمة مسندة إليك"));
  assert.ok(renderer.includes("عمليات مجدولة بموعد سابق"));
  assert.ok(counter.includes("counterSessionIsTerminal(item.status)"));
});

test("assigned planned session opens the Counter workbench; context clears only when switching", () => {
  const counter=read("countflow.html");
  const activateStart=counter.indexOf("async function activateAssignedSession(next)");
  const activateEnd=counter.indexOf("async function activateMembership",activateStart);
  assert.ok(activateStart>=0&&activateEnd>activateStart);
  const activate=counter.slice(activateStart,activateEnd);
  assert.ok(activate.includes("counterSessionAllowsCounting(next.status)"));
  assert.ok(!activate.includes("returnToToday('العملية مجدولة"));
  assert.ok(activate.includes("cameraStop();rawBranchBarcode=null;rawShelfBarcode=null;unknownCountDraft=null;session=next"));
  assert.ok(counter.includes("async function openAssignedSession(sessionId)"));
  assert.ok(counter.includes("counterSessionIsTerminal(item.status)"));
  const todayStart=counter.indexOf("function renderTodaySection(");
  const todayEnd=counter.indexOf("function renderTodayView(",todayStart);
  const todayCard=counter.slice(todayStart,todayEnd);
  assert.ok(todayCard.includes("data-open-session="));
  assert.ok(!todayCard.includes("disabled aria-disabled"));
});

test("G19C1 Counter unknown-item entry supports description-only, unit kind and offline IndexedDB sync", () => {
  const counter=read("countflow.html");
  assert.match(counter,/id="unknownItemOpenBtn"[^>]*>إضافة صنف مجهول/);
  for(const id of ["unknownItemDescription","unknownItemQuantity","unknownItemKind","unknownItemUnit","unknownItemBarcode","unknownItemNotes"]) assert.match(counter,new RegExp('id="'+id+'"'));
  assert.match(counter,/id="unknownItemUnit" type="text" value="وحدة" readonly/);
  assert.match(counter,/id="unknownCountUnit" value="وحدة" readonly/);
  assert.match(counter,/الوحدة المطلوبة في الملاحظات/);
  assert.match(counter,/function counterNormalizeUnknownUnitEvent\(context=\{\}\)/);
  assert.match(counter,/function counterUnknownItemNote\(description,kind,notes\)/);
  assert.match(counter,/function counterParseUnknownItemNote\(note\)/);
  assert.match(counter,/raw_barcode:barcode/);
  assert.match(counter,/await queuePut\(eventRow\);\s*const syncOk=await syncQueue\(\)/);
  assert.match(counter,/row\.entry_kind==='unknown_count_entry'&&!row\.product_id&&\s*\(\!\!row\.raw_barcode\|\|\!\!counterParseUnknownItemNote\(row\.note\)\)/);
  assert.match(counter,/unknownItemOpenBtn.*getCounterScanSequenceState\(\)!==2/);
});

test("assigned planned sessions can enter the Counter workbench and session switches clear prior context", () => {
  const counter=read("countflow.html");
  const activateStart=counter.indexOf("async function activateAssignedSession(next)");
  const activateEnd=counter.indexOf("async function activateMembership",activateStart);
  assert.ok(activateStart>=0&&activateEnd>activateStart);
  const activate=counter.slice(activateStart,activateEnd);
  const openGate=activate.indexOf("if(!counterSessionAllowsCounting(next.status))");
  const firstContextMutation=activate.indexOf("cameraStop()");
  assert.ok(openGate>=0&&firstContextMutation>openGate,"open-state check precedes context mutation");
  assert.ok(!activate.includes("returnToToday('العملية مجدولة"));
  assert.ok(activate.includes("cameraStop();rawBranchBarcode=null;rawShelfBarcode=null;unknownCountDraft=null;session=next"));
  assert.ok(counter.includes("async function openAssignedSession(sessionId)"));
  assert.ok(counter.includes("counterSessionIsTerminal(item.status)"));
  const todayCard=counter.slice(counter.indexOf("function renderTodaySection("),counter.indexOf("function renderTodayView("));
  assert.ok(todayCard.includes("data-open-session="));
  assert.ok(!todayCard.includes("disabled aria-disabled"));
});

test("separate Supervisor app exposes Today, Operations, Team and KPI workspaces without admin lifecycle controls", () => {
  const admin = read("countflow-admin.html");
  const supervisor = read("Countflow-supervisor.html");
  assert.match(admin, /sessionWorkflowPanel/);
  assert.match(admin, /count_transition_session/);
  assert.match(admin, /count_reconcile_session/);
  assert.match(admin, /count_approve_reconciliation/);
  assert.match(admin, /count_generate_recount_tasks/);
  assert.match(admin, /count_set_alert_status/);
  assert.match(admin, /count_waive_device_queue/);
  for (const tab of ["today", "operations", "team", "kpis"]) {
    assert.ok(supervisor.includes('data-tab="' + tab + '"'));
    assert.ok(supervisor.includes('id="tabBtn-' + tab + '"'));
    assert.ok(supervisor.includes('aria-controls="tab-' + tab + '"'));
    assert.ok(supervisor.includes('role="tabpanel" aria-labelledby="tabBtn-' + tab + '"'));
  }
  const globalHeader = supervisor.match(/(?:^|})header\{([^}]*)\}/i)?.[1] || "";
  assert.ok(globalHeader, "Supervisor global header rule must exist");
  assert.doesNotMatch(globalHeader, /position\s*:\s*(?:sticky|fixed)/i, "The application header must scroll with the page");
  assert.match(supervisor, /th\{color:var\(--muted\);position:sticky;top:0/, "Table headings remain locally pinned");
  assert.doesNotMatch(supervisor, /غرفة قيادة الجرد والمراقبة|ستظهر تغطية المواقع بعد اختيار جلسة جرد|الضغط على العملية يفتح بياناتها الحية|كل نتيجة تظهر بعددها ووحدتها وموقعها ومندوبها/);
  assert.ok(supervisor.includes("fetchAllRows('count_assignments'"), "Assignments must be paginated rather than silently truncated");
  assert.ok(supervisor.includes("{op:'eq',key:'project_id',value:project.id},{op:'eq',key:'session_id',value:session.id}"));
  assert.ok(supervisor.includes("fetchAllRows('count_members'"), "Counter roster must be paginated within the selected project");
  assert.ok(supervisor.includes(".eq('project_id',project.id).in('id',locIds)"));
  assert.ok(supervisor.includes(".eq('project_id',project.id).in('entry_id',entryIds)"));
  assert.ok(supervisor.includes(".from('count_alerts').select('id,title,severity,status,details,created_at,alert_type').eq('project_id',project.id).eq('session_id',session.id)"));
  assert.match(supervisor, /count_session_kpis/);
  assert.match(supervisor, /count_operation_member_kpis/);
  assert.match(supervisor, /count_assign_member_to_location/);
  const assignmentMigration=read("database/migrations/20261231231840_countflow_g19c2a_counter_location_assignment_v1.sql");
  assert.match(assignmentMigration,/count_rotate_session_member/);
  assert.doesNotMatch(supervisor, /count_create_import_batch|count_commit_import_batch|count_set_alert_status|count_transition_session|count_approve_reconciliation/);
});

test("operation imports share bounded CSV/XLSX streaming and server-side 1,000-row batches", () => {
  const admin = read("countflow-admin.html");
  const start = admin.indexOf("function operationValue(row,aliases)");
  const end = admin.indexOf("async function loadOperationExportHistory()", start);
  assert.ok(start >= 0 && end > start, "Operation import block must exist");
  const operationImport = admin.slice(start, end);
  assert.match(operationImport, /async function streamOperationImportChunks\(file,onChunk\)/);
  assert.match(operationImport, /streamXlsxProductRows\(file,async row=>/);
  assert.match(operationImport, /Papa\.parse\(file,\{header:true,skipEmptyLines:false/);
  assert.match(operationImport, /pending\.length>=1000/);
  assert.match(operationImport, /streamOperationImportChunks\(file,stage\)/);
  assert.match(operationImport, /count_stage_import_rows/);
  assert.match(operationImport, /parsed\.count!==state\.operationImportRowCount/);
  assert.doesNotMatch(operationImport, /FileReader|arrayBuffer\(\)|complete:\s*r\s*=>\s*resolve\(r\.data/);
});

test("operation import preserves per-row partial failure semantics for optional and malformed values", () => {
  const admin = read("countflow-admin.html");
  const start = admin.indexOf("function normalizeOperationImportRow(row,rowNumber)");
  const end = admin.indexOf("async function streamOperationImportChunks", start);
  assert.ok(start >= 0 && end > start);
  const normalizer = admin.slice(start, end);
  assert.match(normalizer, /catch\(_\)\{units=\[\];\}/);
  assert.match(normalizer, /if\(!Array\.isArray\(units\)\)units=\[\]/);
  assert.match(normalizer, /category:value\(\['category','group','الفئة','التصنيف'\]\)\|\|null/);
  assert.match(normalizer, /base_unit:value\(\['base_unit','unit','uom','الوحدة','وحدة القياس'\]\)\|\|null/);
  assert.match(normalizer, /sku:value\(\['sku','item_code','code','كود الصنف'\]\)\|\|null/);
  assert.match(normalizer, /barcode:value\(\['barcode','bar_code','ean','upc','باركود'\]\)\|\|null/);
});

test("operation import row rejections retain original CSV source row numbers", () => {
  const admin = read("countflow-admin.html");
  const start = admin.indexOf("async function streamOperationImportChunks(file,onChunk)");
  const end = admin.indexOf("$('operationImportFile').addEventListener('change',()=>{", start);
  assert.ok(start >= 0 && end > start);
  const csvStream = admin.slice(start, end);
  assert.match(csvStream, /sourceRowNumber=2/);
  assert.match(csvStream, /skipEmptyLines:false/);
  assert.match(csvStream, /const currentSourceRow=sourceRowNumber\+\+/);
  assert.match(csvStream, /pending\.push\(\{row,rowNumber:currentSourceRow\}\)/);
});


test("Supervisor uses server-authoritative polling when Broadcast delivery is unavailable", () => {
  const supervisor = read("Countflow-supervisor.html");
  assert.match(supervisor, /setInterval\(\(\)=>\{\s*if\(document\.hidden\)return;\s*if\(project\)refreshCockpitAuthoritatively\(\)/);
  assert.match(supervisor, /else if\(user&&!\(supervisorMemberships\|\|\[\]\)\.length\)refreshSupervisorMembershipsIfAvailable/);
  assert.match(supervisor, /async function refreshSupervisorMembershipsIfAvailable\(\)/);
  assert.match(supervisor, /document\.addEventListener\('visibilitychange',\(\)=>\{if\(!document\.hidden&&project\)refreshCockpitAuthoritatively\(\)\}\)/);
  assert.match(supervisor, /async function refreshCockpitAuthoritatively\(\)/);
  assert.match(supervisor, /مزامنة دورية/);
  assert.doesNotMatch(supervisor, /liveBadge\)\.textContent=s==='SUBSCRIBED'\?'مباشر'/);
  assert.match(supervisor, /fetchAllRows\('count_sessions'/);
  assert.match(supervisor, /fetchAllRows\('count_assignments'/);
});

test("Supervisor roster, monitor, and device sync read all operation rows through bounded pagination", () => {
  const supervisor = read("Countflow-supervisor.html");
  const helperStart = supervisor.indexOf("async function fetchAllRows(");
  const helperEnd = supervisor.indexOf("function activateSupervisorTab(", helperStart);
  assert.ok(helperStart >= 0 && helperEnd > helperStart);
  const helper = supervisor.slice(helperStart, helperEnd);
  assert.match(helper, /maxRows=200000,pageSize=1000,inBatchSize=200/);
  assert.match(helper, /orderColumns=\['id'\]/);
  assert.match(helper, /largeInIndex=filters\.findIndex/);
  assert.match(helper, /values\.slice\(offset,offset\+inBatchSize\)/);
  assert.match(helper, /for\(const column of orderKeys\)q=q\.order\(column/);
  assert.match(helper, /select\(orderKeys\[0\],\{count:'exact',head:true\}\)/);

  const monitorStart = supervisor.indexOf("async function loadOperationMonitorSummary()");
  const monitorEnd = supervisor.indexOf("async function loadMembers()", monitorStart);
  const monitor = supervisor.slice(monitorStart, monitorEnd);
  for (const table of ["count_assignments", "count_presence", "count_alerts", "count_devices"]) {
    assert.ok(monitor.includes("fetchAllRows('" + table + "'"), "Operation monitor must paginate " + table);
  }
  assert.doesNotMatch(monitor, /\.limit\(/, "Operation summary counts must not silently truncate large operations");

  const presenceStart = supervisor.indexOf("async function loadPresence()");
  const presenceEnd = supervisor.indexOf("let refreshTimer=null,cockpitRefreshBusy=false;", presenceStart);
  const presence = supervisor.slice(presenceStart, presenceEnd);
  assert.ok(presence.includes("fetchAllRows('count_presence'"));
  assert.ok(presence.includes("['session_id','member_id','device_id']"), "Composite presence key must provide stable pagination");
  assert.doesNotMatch(presence,/count_devices|pending_queue_count|queue_reported_at|device_label/);
  assert.doesNotMatch(presence, /\.limit\((?:200|500)\)/);

  const assignmentsStart = supervisor.indexOf("async function loadAssignments()");
  const assignmentsEnd = supervisor.indexOf("function renderAssignedRoster()", assignmentsStart);
  const assignments = supervisor.slice(assignmentsStart, assignmentsEnd);
  assert.ok(assignments.includes("fetchAllRows('count_assignments'"));
  assert.doesNotMatch(assignments, /\.limit\(2000\)/);

  const missionStart = supervisor.indexOf("async function populateMissionTeamDialog(");
  const missionEnd = supervisor.indexOf("async function openMissionTeamManager(", missionStart);
  const mission = supervisor.slice(missionStart, missionEnd);
  assert.ok(mission.includes("fetchAllRows('count_assignments'"));
  assert.ok(mission.includes("fetchAllRows('count_members'"));
  assert.doesNotMatch(mission, /\.limit\(2000\)/);
});

test("G16-A Supervisor Today selection stays on Today and includes unassigned operations", () => {
  const supervisor = read("Countflow-supervisor.html");
  const start = supervisor.indexOf("async function selectSession(sessionId)");
  const end = supervisor.indexOf("async function loadSessions()", start);
  assert.ok(start >= 0 && end > start, "Supervisor operation selection handler must exist");
  const selection = supervisor.slice(start, end);
  assert.match(selection, /session=next/);
  assert.match(selection, /monitorSessionSelect/);
  assert.match(selection, /await Promise\.all\(\[loadProducts\(\),subscribe\(\)\]\)/);
  assert.match(selection, /const sourceTab=activeSupervisorTab\(\)/);
  assert.match(selection, /await loadSupervisorTab\(sourceTab\)/);
  assert.doesNotMatch(selection, /activateSupervisorTab\(operationsTab\)|data-tab="operations"/,
    "Selecting a Today card must not navigate away from Today");
  const sessionsStart=supervisor.indexOf("async function loadSessions()");
  const sessionsEnd=supervisor.indexOf("async function loadMembers()",sessionsStart);
  const loader=supervisor.slice(sessionsStart,sessionsEnd);
  assert.match(loader,/projectSessions=await fetchAllRows\('count_sessions'/);
  assert.match(loader,/new Set\(\['planned','active','paused','review'\]\)/);
  assert.match(loader,/sessionRows=projectSessions\.filter\(row=>openStatuses\.has\(row\.status\)&&\(row\.supervisor_member_id==null\|\|String\(row\.supervisor_member_id\)===String\(member\.id\)\)\)/,"D3 includes only own-assigned or unassigned open sessions");
  const todayStart=supervisor.indexOf("function renderOperationLists()");
  const todayEnd=supervisor.indexOf("\n}",todayStart);
  assert.ok(todayStart>=0&&todayEnd>todayStart,"Today list renderer must be a complete function block");
  const todayRenderer=supervisor.slice(todayStart,todayEnd);
  assert.match(todayRenderer,/todayRows=sessionRows\.filter\(x=>\['planned','active','paused','review'\]\.includes\(x\.status\)\)/);
  assert.match(supervisor,/supervisor_member_id==null\?'بدون مشرف'/);
  assert.match(supervisor,/id="refreshToday"/);
  assert.match(supervisor,/\$\('refreshToday'\)\.onclick=async/);
  assert.match(supervisor,/setInterval\(\(\)=>\{[\s\S]*?refreshCockpitAuthoritatively\(\)/);
  assert.match(supervisor,/count_session_heatmap/);
  assert.match(supervisor,/refreshHeatmapAuthoritatively/);
  assert.match(supervisor,/todayOperations'\)\.addEventListener\('click',event=>\{const card=event\.target\.closest\('\[data-open-session\]'\);if\(card\)selectSession\(card\.dataset\.openSession\)\}/);
});

test("G16-A D1 Supervisor has no device approval or waiver action; presence stays read-only tracking",()=>{
 const supervisor=read("Countflow-supervisor.html");
 const counter=read("countflow.html");
 const migration=read("database/migrations/20261229011807_countflow_g16a_fix4_remove_device_approval_gate_v1.sql");
 assert.doesNotMatch(supervisor,/data-device-approve|data-device-waive|count_supervisor_set_device_status|count_waive_device_queue|اعتماد الجهاز|تجاوز موثق/);
 assert.match(supervisor,/حضور الفريق/);
 assert.match(supervisor,/count_presence/);
 assert.doesNotMatch(supervisor,/حضور الفريق والأجهزة والمزامنة|جهاز للتتبع|لا توجد أجهزة مسجلة/);
 assert.match(counter,/bindDeviceIdentity\(member,project\)/);
 assert.match(counter,/count_touch_presence/);
 assert.match(migration,/status='active'/);
 assert.doesNotMatch(migration,/\bstatus\s*=\s*'pending'|\bstatus\s*=\s*'revoked'|DEVICE_PENDING_APPROVAL|DEVICE_REVOKED/);
 assert.match(migration,/DROP FUNCTION public\.count_supervisor_set_device_status/);
});

test("G16-A D2 Team tab reads platform-wide candidates by selected session", () => {
  const supervisor=read("Countflow-supervisor.html");
  const start=supervisor.indexOf("async function loadSupervisorTab(");
  const end=supervisor.indexOf("async function loadOperationMonitorSummary",start);
  const team=supervisor.slice(start,end);
  assert.match(team,/count_mission_team_candidates/);
  assert.match(team,/p_session_id:session\.id/);
  assert.match(team,/candidate\.user_id/);
  assert.doesNotMatch(team,/count_project_count_capable_members/);
});

test("G16-A D4 Supervisor does not read legacy Pending intake tables", () => {
  const supervisor=read("Countflow-supervisor.html");
  const migration=read("database/migrations/20261227200000_countflow_g16a_pending_intakes_private_from_supervisor_v1.sql");
  assert.match(supervisor,/legacy — Owner decision — system-private/);
  assert.doesNotMatch(supervisor,/loadPendingIntakes|renderPendingIntakes|refreshPendingIntakes|\.from\(['"]count_pending_intakes|\.from\(['"]count_pending_intake_resolutions|\.limit\(500\)/);
  assert.equal((supervisor.match(/count_pending_intakes/g)||[]).length,1,"Pending table name may appear only in the Owner decision comment.");
  assert.equal((supervisor.match(/count_pending_intake_resolutions/g)||[]).length,1,"Pending resolutions may appear only in the Owner decision comment.");
  assert.match(supervisor,/loadUnknownCountEntries/);
  assert.match(supervisor,/count_entries/);
  assert.match(migration,/ALTER POLICY/);
  assert.match(migration,/is_platform_owner/);
  assert.doesNotMatch(migration,/DROP TABLE|DROP POLICY/i);
});

test("G19C-2A Supervisor assigns one internal store/warehouse root through the guarded location RPC", () => {
  const supervisor=read("Countflow-supervisor.html");
  const start=supervisor.indexOf("$('assignTask').onclick=async()=>{");
  const end=supervisor.indexOf("async function refreshSupervisorMembershipsIfAvailable()",start);
  assert.ok(start>=0&&end>start);
  const assignment=supervisor.slice(start,end);
  assert.match(supervisor,/assignableCounterRootsForSession\(target=session\)/);
  assert.match(supervisor,/return assignableLocationsForSession\(target\)\.filter\(row=>\['store','warehouse'\]/);
  assert.match(supervisor,/data-team-assign-location/);
  assert.match(assignment,/count_assign_member_to_location/);
  assert.match(assignment,/p_session_id:session\.id,p_user_id:userId,p_location_id:locationId/);
  assert.match(assignment,/assignableCounterRootsForSession\(\)/);
  assert.match(supervisor,/\$\('assignMember'\)\.onchange=\(\)=>renderAssignmentLocationOptions\(\)/);
  assert.match(supervisor,/\$\('assignLocation'\)\.onchange=\(\)=>renderAssignmentLocationOptions\(\)/);
  const migration=read("database/migrations/20261231231840_countflow_g19c2a_counter_location_assignment_v1.sql");
  assert.match(migration,/count_ensure_membership_and_assign_member/);
  assert.match(migration,/count_rotate_session_member/);
  assert.match(migration,/SET location_id=p_location_id/);
  assert.match(migration,/guard_count_assignment_no_overlap|session_location_in_scope/);
});

test("G16-A-FIX-4 Golden QA is rollback-only and covers removal snapshots + D1 device auto-approval",()=>{
 const qa=read("tests/QA_G16A4_device_removal_rollback.sql");
 assert.match(qa,/BEGIN;/);
 assert.match(qa,/ROLLBACK;/);
 assert.match(qa,/QA_G16A4_/);
 assert.match(qa,/count_mission_team_active_roster/);
 assert.match(qa,/count_mission_team_remove/);
 assert.match(qa,/count_touch_presence/);
 assert.match(qa,/count_devices/);
 assert.match(qa,/count_presence/);
 assert.match(qa,/ROLLBACK/);
 assert.doesNotMatch(qa,/CREATE\s+TABLE|ALTER\s+TABLE/i);
});

test("Supervisor Operations tab aggregates a permission-scoped live monitor for the selected operation", () => {
  const supervisor = read("Countflow-supervisor.html");
  assert.match(supervisor, /id="operationMonitorPanel"/);
  assert.match(supervisor, /id="operationMonitorSummary"/);
  assert.match(supervisor, /id="operationMonitorName"/);
  assert.match(supervisor, /id="operationMonitorStatus"/);
  assert.ok(supervisor.indexOf('id="operationMonitorPanel"')<supervisor.indexOf('id="operationsList"'),
    "The selected operation monitor must appear before the operation catalogue");
  const start = supervisor.indexOf("async function loadOperationMonitorSummary()");
  const end = supervisor.indexOf("async function loadMembers()", start);
  assert.ok(start >= 0 && end > start, "Selected-operation monitor loader must exist");
  const monitor = supervisor.slice(start, end);
  assert.match(monitor, /count_session_kpis/);
  assert.match(monitor, /count_assignments/);
  assert.match(monitor, /count_presence/);
  assert.match(monitor, /count_devices/);
  assert.match(monitor, /count_alerts/);
  assert.match(monitor, /pending_queue_count/);
  assert.match(monitor, /queue_reported_at/);
  assert.match(monitor, /highAlerts/);
  assert.match(supervisor,/if\(tab==='operations'\)\{renderOperationLists\(\);await Promise\.all\(\[loadOperationMonitorSummary\(\),loadSupervisorVarianceLedger\(\)\]\);startSupervisorVariancePolling\(\);return\}/,
    "Operations tab must load the KPI monitor and live ledger together, then start ledger polling");
  assert.match(supervisor,/refreshOperationMonitor'\)\.onclick=async\(\)=>\{await Promise\.all\(\[loadOperationMonitorSummary\(\),loadSupervisorVarianceLedger\(\)\]\)\}/,
    "Manual refresh updates both the selected-operation KPI summary and the read-only live variance ledger");
});

test("Supervisor Team presence lists members, connection status and last-seen only; Counter keeps DB telemetry writes", () => {
  const supervisor = read("Countflow-supervisor.html");
  const counter = read("countflow.html");
  const start = supervisor.indexOf("async function loadPresence()");
  const end = supervisor.indexOf("let refreshTimer=null,cockpitRefreshBusy=false;", start);
  assert.ok(start >= 0 && end > start);
  const presence = supervisor.slice(start, end);
  assert.match(presence, /fetchAllRows\('count_presence'/);
  assert.match(presence, /presence_state/);
  assert.match(presence, /last_seen_at/);
  assert.match(presence, /متصل/);
  assert.match(presence, /غير متصل/);
  assert.match(presence, /آخر ظهور/);
  assert.doesNotMatch(presence, /count_devices|pending_queue_count|queue_reported_at|queue_resolution|device_label|data-team-device|المزامنة|طابور/);
  assert.match(supervisor, /<b>حضور الفريق<\/b>/);
  assert.doesNotMatch(supervisor, /حضور الفريق والأجهزة والمزامنة|لا توجد أجهزة مسجلة/);
  assert.match(counter, /rpc\('count_touch_presence'/);
  assert.match(counter, /device_id/);
  assert.match(counter, /count_touch_presence/);
});

test("Supervisor mission team candidate migration excludes every retained paused assignment", () => {
  const migration = read("database/migrations/20261227161626_countflow_supervisor_mission_team_candidate_history_guard_v1.sql");
  assert.match(migration, /count_mission_team_candidates_impl\(p_session_id uuid\)/);
  assert.match(migration, /is_assigned_session_supervisor\(p_session_id\)/);
  assert.match(migration, /a\.status IN \('assigned','active','paused','done'\)/);
  assert.match(migration, /SECURITY DEFINER/);
  assert.match(migration, /G15_PAUSED_MISSION_HISTORY_FILTER_NOT_INSTALLED/);
  assert.doesNotMatch(migration, /CREATE\s+TABLE|ALTER\s+TABLE|CREATE\s+INDEX|CREATE\s+TRIGGER|CREATE\s+POLICY/i);
});

test("Supervisor mission-team candidates preserve safe NULL-scope reactivation and block paused location history", () => {
  const migration = read("database/migrations/20261227174501_countflow_supervisor_mission_team_candidate_scope_reactivation_v2.sql");
  assert.ok(migration.includes("a.status IN ('assigned','active','done') OR (a.status='paused' AND a.location_id IS NOT NULL)"));
  assert.match(migration, /G15_SCOPE_REACTIVATION_FILTER_NOT_INSTALLED/);
  assert.match(migration, /has_function_privilege\('authenticated'/);
  assert.doesNotMatch(migration, /CREATE\s+TABLE|ALTER\s+TABLE|CREATE\s+INDEX|CREATE\s+TRIGGER|CREATE\s+POLICY/i);

  const e2e = read("tests/e2e/smoke.spec.ts");
  assert.ok(e2e.includes("QA_G15_PAUSED_NULL_HISTORY"), "E2E must include a retained NULL-scope paused row");
  assert.ok(e2e.includes("QA_G15_NULL_HISTORY_MEMBER"), "E2E must reactivate the original member row");
  assert.ok(e2e.includes('selectOption("QA_G15_NULL_HISTORY_USER")'));
});

test("device queue barrier digest includes canonical count payload, not identifiers alone", () => {
  const counter = read("countflow.html");
  const start = counter.indexOf("async function reportDeviceQueue()");
  const end = counter.indexOf("async function queueCount()", start);
  assert.ok(start >= 0 && end > start);
  const reporter = counter.slice(start, end);
  for (const key of ["client_event_id", "project_id", "session_id", "member_id", "device_id", "product_id", "location_id", "recount_task_id", "quantity", "unit", "scan_code", "note", "entry_kind", "correction_action", "correction_target_quantity"]) {
    assert.ok(reporter.includes(key), "queue digest must include " + key);
  }
  assert.ok(reporter.includes(".sort((a,b)=>a.client_event_id.localeCompare(b.client_event_id))"));
  assert.ok(reporter.includes("JSON.stringify(canonicalQueue)"));
  assert.ok(reporter.includes("count_report_device_queue"));
  assert.ok(reporter.includes("p_pending_count:rows.length,p_queue_digest:digest"));
  assert.ok(!reporter.includes("eventIds.join"));
});

test("admin UI hides raw database errors and serialized audit payloads", () => {
  const admin = read("countflow-admin.html");
  for (const label of [
    "تعذر تحميل سجل الاستيراد. حاول تحديث الصفحة.",
    "تعذر تحميل إعدادات البريد المرتبطة بالتراخيص.",
    "تعذر تحميل سجل التصدير. حاول تحديث الصفحة.",
    "تعذر تحميل نتائج التسوية. حاول تحديث الصفحة.",
    "تعذر تحميل سجل الأحداث. حاول تحديث الصفحة."
  ]) assert.ok(admin.includes(label));
  assert.match(admin, /function friendlyErrorMessage\(error\)/);
  const auditStart = admin.indexOf("async function loadAudit()");
  const auditEnd = admin.indexOf("async function editProduct", auditStart);
  assert.ok(auditStart >= 0 && auditEnd > auditStart);
  const audit = admin.slice(auditStart, auditEnd);
  assert.doesNotMatch(audit, /JSON\.stringify\(x\.details/);
  assert.doesNotMatch(audit, /esc\(x\.actor_id/);
  assert.match(audit, /auditDetailsSummary\(x\.details\)/);
});



test("export preflight counts task-scoped rows and enforces memory before loading large relations", () => {
  const source = read("functions/counting-export-session/index.ts");
  const countRows = source.indexOf("async function countRows(");
  const clientPreflight = source.indexOf("const [lineCount,locationCount,costCount,entryCount]");
  const clientBulkReads = source.indexOf("const [lines,locations,costs]");
  const fullPreflight = source.indexOf("const [runs,imports,entryCount,productCount,locationCount,memberCount,alertCount,recountCount]");
  const fullBulkReads = source.indexOf("const [entries,products,locations,members,alerts,recounts]");
  assert.ok(countRows >= 0 && clientPreflight > countRows && clientBulkReads > clientPreflight);
  assert.ok(fullPreflight > clientBulkReads && fullBulkReads > fullPreflight);
  const clientPreflightBlock = source.slice(clientPreflight, clientBulkReads);
  const fullPreflightBlock = source.slice(fullPreflight, fullBulkReads);
  assert.match(clientPreflightBlock, /countRows\(admin,/);
  assert.match(clientPreflightBlock, /EXPORT_MEMORY_BUDGET_EXCEEDED:client_balance_preflight/);
  assert.match(clientPreflightBlock, /count_reconciliation_lines/);
  assert.match(clientPreflightBlock, /count_session_product_costs/);
  assert.match(fullPreflightBlock, /countRows\(admin,/);
  assert.match(fullPreflightBlock, /EXPORT_COMBINED_ROW_LIMIT:250000/);
  assert.match(fullPreflightBlock, /EXPORT_MEMORY_BUDGET_EXCEEDED:full_preflight/);
});


test("Client Balance report reads numeric reconciliation snapshots and never fetches product images", () => {
  const source=read("functions/counting-export-session/index.ts");
  const start=source.indexOf('if (scope === "client_balance") {');
  const end=source.indexOf("// Count the large relations",start);
  const branch=source.slice(start,end);
  assert.ok(start>=0&&end>start);
  assert.match(branch,/count_reconciliation_lines/);
  assert.match(branch,/expected_quantity,counted_quantity,variance_quantity,variance_percent/);
  assert.match(branch,/sumReconciliationQuantity\(productLines,"expected_quantity"\)/);
  assert.match(branch,/differenceFromExpected\(totalScaled,expectedQuantity\)/);
  assert.match(branch,/const productLocations=orderedLines\.filter/);
  assert.doesNotMatch(branch,/counting-product-images|image_url|catalog_product_id|embeddedImages|readResponseBounded/);
  assert.match(branch,/images_embedded:0/);
  assert.doesNotMatch(source,/MAX_CLIENT_BALANCE_IMAGE_BYTES|async function readResponseBounded/);
});


test("Counter evidence upload failure branch remains valid and reports a safe warning", () => {
  const counter = read("countflow.html");
  assert.match(counter, /if\(uploadError\)\{console\.warn\('Counter evidence upload failed',uploadError\);evidenceWarning='تم تسجيل العد، لكن تعذر إرفاق الصورة حالياً\.';\}else\{/);
  assert.doesNotMatch(counter, /if\(uploadError\)console\.warn\([^;]+;evidenceWarning=[^;]+;else\{/);
});

test("all three operational pages keep technical implementation details out of user-facing copy", () => {
  const visible = html => html
    .replace(/<script[\s\S]*?<\/script>/gi, " ")
    .replace(/<style[\s\S]*?<\/style>/gi, " ")
    .replace(/<!--[\s\S]*?-->/g, " ")
    .replace(/<[^>]+>/g, " ")
    .replace(/&nbsp;|&#160;/g, " ")
    .replace(/&amp;/g, "&")
    .replace(/\s+/g, " ")
    .trim();
  const admin = visible(read("countflow-admin.html"));
  const supervisor = visible(read("Countflow-supervisor.html"));
  const counter = visible(read("countflow.html"));
  const control = visible(read("countflow-control.html"));
  for (const [name, text] of [["Admin", admin], ["Supervisor", supervisor], ["Counter", counter], ["Control", control]]) {
    assert.doesNotMatch(text, /project_id|RLS|Realtime|Edge Function|service_role|Supabase Auth|PostgREST|UUID|JWT|SHA-256|IndexedDB|OOXML/i, name + " must not expose internal terminology");
  }
  assert.doesNotMatch(admin, />\s*supervisor\s*</i);
  assert.doesNotMatch(admin, />\s*counter\s*</i);
  assert.doesNotMatch(admin, />\s*auditor\s*</i);
  assert.doesNotMatch(supervisor, /JSON\.stringify/i);
  assert.doesNotMatch(counter, /JSON\.stringify/i);
  assert.doesNotMatch(supervisor, /غرفة قيادة الجرد والمراقبة|ستظهر تغطية المواقع بعد اختيار جلسة جرد|الضغط على العملية يفتح بياناتها الحية/);
  assert.doesNotMatch(counter, /ادخل بحساب الجرد المخصص لك|اختر العملية التي ستعمل عليها الآن|ستظهر هنا العمليات المرتبطة بحسابك|اختر عملية من قائمة اليوم لبدء العد|امسح باركود الصنف للبدء|تعليمات المهمة|أعد العد بشكل مستقل|يعرض السجلات المحفوظة لهذه الجلسة|هذه الصفحة لعرض حالة حسابك|يمكنك تثبيت التطبيق من المتصفح|وضع الإدخال السريع: Enter/);
  assert.doesNotMatch(control, /شاشة المتابعة اللحظية|قراءة ومراجعة فقط · لا توجد أدوات تعديل أو توزيع|تظهر هنا الجهات وعمليات الجرد المصرح لك بمراجعتها|الضغط على العملية يفتح بياناتها الحية|كل نتيجة تظهر بعددها ووحدتها/);
  assert.doesNotMatch(read("Countflow-supervisor.html"), /header\\{[^}]*position:sticky/i);
  assert.doesNotMatch(read("countflow.html"), /header\\{[^}]*position:sticky/i);
  assert.doesNotMatch(read("countflow-control.html"), /\\.top\\{[^}]*position:sticky/i);
  assert.match(read("countflow.html"), /id="unitConversionHint"/);
  assert.match(read("countflow.html"), /data-counter-install-note/);
});

test("Counter UI translates role and hides device queue identifiers from the member", () => {
  const counter = read("countflow.html");
  assert.match(counter, /function roleLabel\(role\)/);
  assert.match(counter, /\$\('userLabel'\)\.textContent=member\?\.display_name\|\|'مندوب الجرد'/);
  assert.match(counter, /'حالة المزامنة: '\+Number\(data\?\.pending_queue_count\|\|0\)\+' عملية بانتظار الإرسال'/);
  assert.doesNotMatch(counter, /esc\(x\.session_id/);
  assert.doesNotMatch(counter, /esc\(x\.product_id/);
  assert.match(counter, /friendlyErrorMessage\(x\.sync_error\)/);
});


test("Counter barcode camera exposes accessible states, safe permission errors and automatic stream cleanup", () => {
  const counter = read("countflow.html");
  assert.ok(counter.includes('id="cameraStage"'), "Missing bounded camera preview container");
  assert.match(counter, /font-awesome\/7\.3\.1\/css\/all\.min\.css/);
  for(const id of ["branchCameraBtn","shelfCameraBtn","itemCameraBtn"])assert.ok(counter.includes('id="'+id+'"'));
  for(const id of ["branchCameraBtn","shelfCameraBtn","itemCameraBtn"])assert.equal((counter.match(new RegExp('id="'+id+'"',"g"))||[]).length,1);
  assert.ok(!counter.includes('id="cameraBtn"'));
  assert.ok(counter.includes("async function handleCameraCode(raw)"));
  assert.match(counter, /id="shelfCameraBtn"[^>]*aria-label="فتح كاميرا الرف أو الخانة"/);
  assert.doesNotMatch(counter, /امسح كود الموقع أولاً، ثم باركود الصنف|امسح كود الموقع أولاً ثم الصنف|تكرار مسح الصنف يزيد الكمية تلقائياً|الكاميرا متوقفة\. يمكنك استخدام قارئ باركود/);
  assert.match(counter, /id="cameraStatus" data-state="idle" role="status" aria-live="polite"/);
  assert.ok(counter.includes('id="cameraStatus" data-state="idle" role="status" aria-live="polite"'), "Camera status must be announced accessibly");
  assert.ok(counter.includes('aria-controls="video" aria-expanded="false"'), "Camera toggle must expose its controlled preview and initial state");
  assert.match(counter, /<video\b[^>]*playsinline(?=[^>]*\bmuted\b)(?=[^>]*\bautoplay\b)[^>]*aria-label="معاينة كاميرا قراءة الباركود"/, "Camera preview must be inline, muted and autoplay-enabled");
  assert.match(counter, /function setCameraState\(state,message\)/);
  assert.match(counter, /if\(!window\.isSecureContext\)/);
  assert.match(counter, /navigator\.mediaDevices\.getUserMedia/);
  const cameraStart = counter.slice(counter.indexOf("async function cameraStart()"), counter.indexOf("async function scanFrame()"));
  assert.ok(cameraStart.indexOf("await navigator.mediaDevices.getUserMedia") >= 0 && cameraStart.indexOf("await ensureZXingReader()") > cameraStart.indexOf("await navigator.mediaDevices.getUserMedia"), "Camera permission must precede remote decoder loading");
  assert.match(cameraStart, /الكاميرا تعمل، لكن قارئ الباركود غير متاح حالياً/);
  assert.match(counter, /window\.BarcodeDetector\.getSupportedFormats/);
  assert.match(counter, /cameraStarting=true/);
  assert.match(counter, /function prepareCounterScanFeedback\(\)/);
  assert.match(counter, /function counterScanFeedback\(\)/);
  assert.match(counter, /navigator\.vibrate/);
  assert.match(counter, /window\.AudioContext\|\|window\.webkitAudioContext/);
  assert.match(counter, /lastCameraCode=code;counterScanFeedback\(\)/);
  const entryStart = counter.slice(counter.indexOf("async function handleCounterBarcodeEntry("), counter.indexOf("function counterSearchTokens("));
  assert.ok(entryStart.indexOf("prepareCounterScanFeedback()") >= 0
    && entryStart.indexOf("prepareCounterScanFeedback()") < entryStart.indexOf("await resolveBarcode"),
    "Manual barcode interaction must prime audio before the first asynchronous lookup.");
  assert.match(counter, /if\(!stream&&!cameraStarting\)\{cameraTarget='item';void cameraStart\(\)\}/);
  assert.match(counter, /counterScanAudioContext\.suspend\(\)/);
  const scanStart = counter.slice(counter.indexOf("async function cameraStart()"), counter.indexOf("async function scanFrame()"));
  assert.ok(scanStart.indexOf("prepareCounterScanFeedback()") >= 0
    && scanStart.indexOf("prepareCounterScanFeedback()") < scanStart.indexOf("await navigator.mediaDevices.getUserMedia"),
    "AudioContext preparation must happen before awaiting camera permission.");
  assert.match(counter, /attempt!==cameraAttemptId\|\|document\.hidden/);
  assert.match(counter, /openedStream\.getTracks\(\)\.forEach\(track=>track\.stop\(\)\)/);
  assert.match(counter, /async function scanFrame\(\)[\s\S]*?finally\{[\s\S]*?if\(stream&&detector&&!document\.hidden\)requestAnimationFrame\(scanFrame\)/);
  assert.match(counter, /function cameraStop\(message='تم إيقاف الكاميرا\.'\)/);
  assert.match(counter, /video\.pause\(\);video\.srcObject=null/);
  assert.match(counter, /document\.hidden&&\(stream\|\|cameraStarting\)\)cameraStop\(/);
  assert.match(counter, /if\(tab!=='count'&&\(stream\|\|cameraStarting\)\)cameraStop\(/);
  assert.match(counter, /addEventListener\('pagehide',\(\)=>\{cameraStop\(/);
  assert.match(counter, /now-lastCameraFrameAt<200|now-lastScanFrameAt<200/);
  const barcodeCamera = counter.slice(counter.indexOf("function setCameraState"), counter.indexOf("function cameraStop"));
  assert.doesNotMatch(barcodeCamera, /count_shelf_images|uploadShelfImage|shelf-image-input/i, "Barcode camera lifecycle must remain separate from shelf-photo capture");

  const start = counter.indexOf("function cameraErrorMessage(error)");
  const end = counter.indexOf("async function ensureZXingReader()", start);
  assert.ok(start >= 0 && end > start, "Missing camera permission error mapper");
  const cameraErrorMessage = vm.runInNewContext("(" + counter.slice(start, end).trim() + ")");
  assert.match(cameraErrorMessage({ name: "NotAllowedError" }), /إذن الكاميرا/);
  assert.match(cameraErrorMessage({ name: "NotFoundError" }), /كاميرا متاحة/);
  assert.match(cameraErrorMessage({ name: "NotReadableError" }), /قيد الاستخدام/);
  assert.match(cameraErrorMessage({ name: "OverconstrainedError" }), /الكاميرا الخلفية/);
  assert.match(cameraErrorMessage({ name: "UnknownError" }), /تعذر تشغيل الكاميرا/);
});



test("Counter smart product search builds safe prefix queries and ranks explicit candidates", () => {
  const counter = read("countflow.html");
  const start = counter.indexOf("function counterSearchTokens(");
  const end = counter.indexOf("function clearCounterSmartSearch(", start);
  assert.ok(start >= 0 && end > start, "Missing isolated smart-search helpers");
  const helpers = counter.slice(start, end);
  const api = vm.runInNewContext("(()=>{" + helpers + "return {counterSearchTokens,buildCounterSearchTsQuery,normalizeCounterSearchText,rankCounterSearchProducts};})()");
  assert.deepEqual(Array.from(api.counterSearchTokens("QA & ITEM:* 'DROP")), ["qa", "item", "drop"]);
  assert.equal(api.buildCounterSearchTsQuery("QA & ITEM:* 'DROP"), "qa:* & item:* & drop:*");
  assert.equal(api.buildCounterSearchTsQuery("x ! *"), "");
  const ranked = api.rankCounterSearchProducts([
    { id: "b", name: "Beta Product", sku: "SKU-B" },
    { id: "a", name: "Alpha Product", sku: "SKU-A" }
  ], "beta");
  assert.equal(ranked[0].id, "b");
  assert.match(counter, /\.textSearch\('search_text',tsQuery,\{config:'simple'\}\)\.limit\(20\)/);
  assert.match(counter, /\.eq\('project_id',projectId\)\.eq\('is_active',true\)/);
  assert.match(counter, /data-product-search-id=.+esc\(row\.id\)/);
  assert.match(counter, /async function selectCounterSearchProduct\(productId\)/);
  assert.match(counter, /await activateCounterProduct\(matched,null,null\)/);
  assert.doesNotMatch(counter, /\.ilike\('(name|sku|barcode)'/);
});

test("Counter camera serializes decoded lookups and cancels stale results after stop", () => {
  const counter = read("countflow.html");
  assert.match(counter, /let scanning=false,[\s\S]*?cameraLookupBusy=false/);
  assert.match(counter, /async function handleCameraCode\(raw\)[\s\S]*?cameraLookupBusy\|\|code===lastCameraCode/);
  assert.match(counter, /handleCounterBarcodeEntry\(\{source:'camera',stage,code,isCurrent:\(\)=>attempt===cameraAttemptId&&!!stream\}\)/);
  assert.match(counter, /cameraLookupBusy=false;\s*scanning=false;\s*const activeStream=stream/);
  assert.match(counter,/handleCameraCode\(raw\)[\s\S]*?handleCounterBarcodeEntry\(\{source:'camera',stage,code,isCurrent:/);
  assert.match(counter,/captureUnknownLocationBarcode\(code,sequenceAtStart\)/);
  assert.match(counter,/beginUnknownProductDraft\(code\)/);
});

test("operation importer does not throw when a staging RPC succeeds and keeps completion text valid", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /if\(error\)\{console\.warn\('Operation import staging failed',error\);throw new Error\(/);
  assert.doesNotMatch(admin, /if\(error\)console\.warn\('Operation import staging failed',error\);throw new Error/);
  assert.match(admin, /تم حفظ النتيجة في السجل'\+\(parseErrors\?/);
  assert.doesNotMatch(admin, /تم حفظ النتيجة في السجل\+\(parseErrors\?/);
});


test("import rejection reasons are human-readable and every failed/warning row is pageable in both import surfaces", () => {
  const admin = read("countflow-admin.html");
  const serverCodes = [
    "INVALID_ROW_SHAPE",
    "MISSING_PRODUCT_IDENTIFIER",
    "PRODUCT_IDENTITY_MATCHES_MULTIPLE_PRODUCTS",
    "MISSING_BASE_UNIT",
    "INVALID_IMAGE_REFERENCE",
    "INVALID_EXPECTED_QUANTITY",
    "NEGATIVE_EXPECTED_QUANTITY",
    "SESSION_REQUIRED_FOR_EXPECTED_QTY",
    "LOCATION_REQUIRED_FOR_EXPECTED_QUANTITY",
    "UNKNOWN_LOCATION_CODE",
    "AMBIGUOUS_LOCATION_CODE",
    "DUPLICATE_PRODUCT_IDENTIFIER_AT_SAME_LOCATION",
    "INVALID_PURCHASE_UNIT_COST",
    "INVALID_CURRENCY_CODE",
    "INVALID_UNIT_FACTOR",
    "INVALID_COST_SOURCE_DATE",
    "COST_DATA_INCOMPLETE",
    "COST_REQUIRES_OPERATION_SCOPE"
  ];
  assert.match(admin, /function importIssueLabel\(code,kind='error'\)/);
  for (const code of serverCodes) assert.ok(admin.includes(code + ":"), "Missing Arabic label mapping for " + code);
  assert.match(admin, /function importIssueRowsHtml\(rows,key,kind\)/);
  assert.match(admin, /count:'exact'/);
  assert.match(admin, /range\(offset,offset\+IMPORT_DETAIL_PAGE_SIZE-1\)/);
  assert.match(admin, /عرض 500 نتيجة أخرى/);
  assert.match(admin, /showProductImportDetails\(b\.dataset\.productImportDetail\)/);
  assert.match(admin, /data-operation-import-detail/);
  assert.match(admin, /showProductImportDetails\(b\.dataset\.operationImportDetail,'operationImportDetails'\)/);
  assert.match(admin, /لا توجد سجلات في هذه الفئة/);
});


test("large import commit resumes in bounded server chunks for both catalog and operation import", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /committing:'قيد الاعتماد'/);
  const start = admin.indexOf("async function commitImportBatchInChunks(batchId,onProgress)");
  const end = admin.indexOf("async function commitProductImport()", start);
  assert.ok(start >= 0 && end > start);
  const helper = admin.slice(start, end);
  assert.match(helper, /while\(attempt\+\+<10000\)/);
  assert.match(helper, /status==='committed'/);
  assert.match(helper, /status!=='committing'/);
  assert.match(helper, /onProgress\(result\)/);
  assert.match(admin, /Number\(progress\.remaining_rows\|\|0\)/);
  assert.equal((admin.match(/commitImportBatchInChunks\(batchId,/g) || []).length, 4);
  assert.match(admin, /data-resume-product-import/);
  assert.match(admin, /data-resume-operation-import/);
  assert.ok(admin.includes('async function resumeImportBatchFromHistory(batchId,scope,button)'));
  assert.ok(admin.includes('loadProductImportHistory()'));
  assert.ok(admin.includes('loadOperationImportHistory()'));
  const withoutHelper = admin.slice(0, start) + admin.slice(end);
  assert.doesNotMatch(withoutHelper, /db\.rpc\('count_commit_import_batch',\{p_batch_id:batchId\}\)/);
});

test("session workflow device acknowledgement rows are safely escaped and device waiver is permission-gated", () => {
  const admin = read("countflow-admin.html");
  const start = admin.indexOf("const deviceHtml=!canReadDevices?");
  const end = admin.indexOf("const generateControls=", start);
  assert.ok(start >= 0 && end > start);
  const deviceHtml = admin.slice(start, end);
  assert.match(deviceHtml, /return '<tr><td>'\+esc\(workflowMemberName\(person\.member_id\)\)/);
  assert.match(deviceHtml, /devicePlatformLabel\(device\.platform\)/);
  assert.match(deviceHtml, /Number\(person\.pending_queue_count\|\|0\)/);
  assert.match(deviceHtml, /canManageDevices&&!ack&&!waived/);
  assert.match(deviceHtml, /\+action\+\(waived\?/);
});

test("resumable import SQL migration bounds each commit transaction and finalizes only after remaining rows reach zero", () => {
  const sql = read("database/migrations/20261121214000_countflow_import_commit_chunked_batches.sql");
  assert.match(sql, /LIMIT 1000/);
  assert.ok(sql.includes("IF v_batch.status NOT IN (''preview'',''committing'') THEN"));
  assert.match(sql, /row_status=''staged''/);
  assert.match(sql, /remaining_rows/);
  assert.match(sql, /IF v_remaining>0 THEN/);
  assert.match(sql, /v_initial_status=''committing'' THEN ''committing'' ELSE ''failed'' END/);
  assert.match(sql, /COMMENT ON FUNCTION counting_private\.count_commit_import_batch_impl/);
});


test("large import progress and errors do not expose internal batch identifiers or raw RPC messages", () => {
  const admin = read("countflow-admin.html");
  const commitStart = admin.indexOf("async function commitImportBatchInChunks(batchId,onProgress)");
  const commitEnd = admin.indexOf("async function resumeImportBatchFromHistory", commitStart);
  const commitHelper = admin.slice(commitStart, commitEnd);
  assert.match(commitHelper, /console\.warn\('CountFlow import commit chunk failed',error\)/);
  assert.match(commitHelper, /تعذر اعتماد جزء من الاستيراد حالياً/);
  assert.doesNotMatch(commitHelper, /error\.message/);
  assert.doesNotMatch(commitHelper, /String\(result\.status/);

  const stageStart = admin.indexOf("const stage=async(chunk,offset)=>");
  const stageEnd = admin.indexOf("if(state.productImportSourceFormat==='csv')", stageStart);
  const catalogStage = admin.slice(stageStart, stageEnd);
  assert.match(catalogStage, /console\.warn\('CountFlow product import staging failed',error\)/);
  assert.match(catalogStage, /تعذر فحص بيانات الملف بدءاً من الصف/);
  assert.doesNotMatch(catalogStage, /error\.message/);
  assert.doesNotMatch(catalogStage, /فحص الدفعة '\+batchId/);

  assert.match(admin, /metadata\?\.import_surface==='countflow-admin'/);
  assert.match(admin, /data-resume-product-import/);
  assert.match(admin, /data-resume-operation-import/);
  assert.match(admin, /تعذر استكمال اعتماد الاستيراد/);
});

test("an import already committed is not reported as failed when only a follow-up view refresh fails", () => {
  const admin = read("countflow-admin.html");
  const start = admin.indexOf("async function resumeImportBatchFromHistory");
  const end = admin.indexOf("async function commitProductImport()", start);
  const resume = admin.slice(start, end);
  assert.match(resume, /committed\?\.status!=='committed'/);
  assert.match(resume, /اكتمل استكمال دفعة الاستيراد/);
  assert.match(resume, /catch\(refreshError\)/);
  assert.match(resume, /اكتمل اعتماد الدفعة لكن تعذر تحديث العرض/);
  assert.ok(resume.indexOf("اكتمل استكمال دفعة الاستيراد") < resume.indexOf("catch(refreshError)"));
});

test("Admin dynamic metadata, import history and team roles use Arabic operator labels", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /function locationTypeName\(s\)/);
  assert.match(admin, /esc\(locationTypeName\(x\.location_type\)\)/);
  assert.match(admin, /statusName\(s\.status\)/);
  assert.match(admin, /roleName\(x\.role,x\.role_id\)/);
  assert.match(admin, /exportFormatLabel\(b\.source_format\)/);
  assert.match(admin, /committing:'قيد الاعتماد'/);
  assert.match(admin, /'نشط':'نشط','موقوف':'موقوف'/);
  assert.doesNotMatch(admin, /esc\(x\.location_type\)|esc\(m\.role\)|state\.project\.code\+' · '\+s\.status/);
});


test("Client Balance decimal arithmetic preserves purchase-unit to base-unit value", () => {
  const source = read("functions/counting-export-session/index.ts");
  const start = source.indexOf("function decimalToScaled(");
  const end = source.indexOf("function excelColumn(", start);
  assert.ok(start >= 0 && end > start, "Client Balance decimal helpers must exist");
  const helpers = source.slice(start, end)
    .replace(/value: unknown/g, "value")
    .replace(/scale: number/g, "scale")
    .replace(/numerator: bigint/g, "numerator")
    .replace(/denominator: bigint/g, "denominator")
    .replace(/value: bigint/g, "value")
    .replaceAll(": bigint | null", "")
    .replace(/: bigint/g, "")
    .replace(/: number/g, "");
  const { decimalToScaled, roundDivide, scaledToNumber } =
    new Function(helpers + "; return {decimalToScaled,roundDivide,scaledToNumber};")();

  const purchasePrice = decimalToScaled("120.00", 6);
  const unitsPerBox = decimalToScaled("12", 6);
  assert.equal(purchasePrice, 120000000n);
  assert.equal(unitsPerBox, 12000000n);

  const baseUnitCost = roundDivide(purchasePrice * 1000000n, unitsPerBox);
  assert.equal(baseUnitCost, 10000000n);
  assert.equal(scaledToNumber(baseUnitCost, 6), 10);

  const completeBaseQuantity = decimalToScaled("25.5", 4);
  const finalValue = roundDivide(completeBaseQuantity * baseUnitCost, 10000n);
  assert.equal(finalValue, 255000000n);
  assert.equal(scaledToNumber(finalValue, 6), 255);

  assert.equal(decimalToScaled("1.2345678", 6), 1234568n);
  assert.equal(decimalToScaled("-1.2345678", 6), -1234568n);
  assert.equal(decimalToScaled("", 6), null);
  assert.equal(decimalToScaled(null, 6), null);
  assert.equal(roundDivide(-5n, 2n), -3n);
  assert.throws(() => decimalToScaled("1e3", 6), /INVALID_DECIMAL_VALUE/);
  assert.throws(() => roundDivide(100n, 0n), /INVALID_DECIMAL_DENOMINATOR/);
});

test("Client Balance aggregates total variance across locations including unexpected counted locations", () => {
  const source=read("functions/counting-export-session/index.ts");
  const decimalStart=source.indexOf("function decimalToScaled(");
  const decimalEnd=source.indexOf("function excelColumn(",decimalStart);
  const sumStart=source.indexOf("function sumReconciliationQuantity(",decimalEnd);
  const sumEnd=source.indexOf("\nfunction clientSheetXml(",sumStart);
  assert.ok(decimalStart>=0&&decimalEnd>decimalStart&&sumStart>=decimalEnd&&sumEnd>sumStart);

  const decimalHelpers=source.slice(decimalStart,decimalEnd)
    .replace(/value: unknown/g,"value")
    .replace(/scale: number/g,"scale")
    .replace(/numerator: bigint/g,"numerator")
    .replace(/denominator: bigint/g,"denominator")
    .replace(/value: bigint/g,"value")
    .replaceAll(": bigint | null","")
    .replace(/: bigint/g,"")
    .replace(/: number/g,"");
  const {decimalToScaled,scaledToNumber}=new Function(decimalHelpers+"; return {decimalToScaled,scaledToNumber};")();

  const aggregationHelpers=source.slice(sumStart,sumEnd);
  const {sumReconciliationQuantity,differenceFromExpected}=new Function(
    "decimalToScaled","scaledToNumber",
    aggregationHelpers+"; return {sumReconciliationQuantity,differenceFromExpected};"
  )(decimalToScaled,scaledToNumber);

  const locations=[
    {expected_quantity:"40.25",counted_quantity:"30.25",variance_quantity:"-10",result_status:"under"},
    {expected_quantity:"59.75",counted_quantity:"49.75",variance_quantity:"-10",result_status:"under"},
    {expected_quantity:null,counted_quantity:"5",variance_quantity:null,result_status:"not_expected"},
  ];
  const expected=sumReconciliationQuantity(locations,"expected_quantity");
  const countedScaled=locations
    .filter(row=>row.counted_quantity!==null&&row.result_status!=="not_counted")
    .reduce((sum,row)=>sum+(decimalToScaled(row.counted_quantity,4)??0n),0n);
  assert.equal(expected,100);
  assert.equal(scaledToNumber(countedScaled,4),85);
  assert.equal(differenceFromExpected(countedScaled,expected),-15);
  assert.equal(differenceFromExpected(countedScaled,null),null);

  const whollyUnbooked=[{expected_quantity:null,counted_quantity:"5",variance_quantity:null,result_status:"not_expected"}];
  assert.equal(sumReconciliationQuantity(whollyUnbooked,"expected_quantity"),null);
  assert.equal(differenceFromExpected(countedScaled,null),null);
  assert.equal(sumReconciliationQuantity([{expected_quantity:"0"}],"expected_quantity"),0);
});;;
test("Client Balance workbook is RTL and contains no image or drawing parts", () => {
  const source=read("functions/counting-export-session/index.ts");
  assert.match(source,/rightToLeft="1"/);
  assert.match(source,/function buildClientBalanceXlsx\(sheets:/);
  assert.doesNotMatch(source,/imageRows|options\.drawing|twoCellAnchor|xl\/media\/|drawing1\.xml|a:blip/);
  assert.doesNotMatch(source,/xl\/drawings/);
  assert.match(source,/expected_quantity,counted_quantity,variance_quantity,variance_percent/);
});


test("Admin bootstrap isolates the immutable UUID-bound platform owner from scoped client administrators", () => {
  const admin = read("countflow-admin.html");
  assert.ok(admin.includes("async function isPlatformOwner()"));
  assert.ok(admin.includes("db.rpc('count_is_platform_owner')"));
  assert.ok(!admin.includes("function isPlatformOwner(user)"));
  const start = admin.indexOf("async function bootstrap()");
  const end = admin.indexOf("\n }", start);
  assert.ok(start >= 0 && end > start);
  const bootstrap = admin.slice(start, end);
  assert.ok(bootstrap.includes("db.auth.getUser()"));
  assert.ok(bootstrap.includes("state.platformOwner=await isPlatformOwner()"));
  assert.ok(bootstrap.includes("if(state.platformOwner)"));
  assert.ok(bootstrap.includes("from('count_client_members')"));
  assert.ok(bootstrap.includes("count_roles(role_key,scope)"));
  assert.ok(bootstrap.includes("count_has_client_permission"));
  assert.ok(bootstrap.includes("client.read"));
  assert.ok(bootstrap.includes("db.auth.signOut({scope:'local'})"));
  assert.ok(!bootstrap.includes("platform.license.manage"));
});

test("Admin Operations register keeps Preview + Edit and opens one merged operation page", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf("function renderGlobalOperations()");
 const end=admin.indexOf("async function openOperationPreview(",start);
 assert.ok(start>=0&&end>start);
 const render=admin.slice(start,end);
 for(const header of [/\['name','العملية'\]/,/\['client','العميل'\]/,/\['status','الحالة'\]/,/\['progress','التقدم'\]/,/\['team','الفرق'\]/,/\['date','تاريخ البداية'\]/])assert.match(render,header);
 assert.doesNotMatch(render,/teamDetails/);
 assert.doesNotMatch(render,/data-operation-details=/);
 assert.match(render,/data-operation-preview=/);assert.match(render,/data-operation-edit=/);
 assert.match(admin,/async function openOperationEdit\(sessionId\)/);
 assert.match(admin,/id="tab-operation-edit"/);
 assert.match(admin,/id="operationEditClientName"/);
 assert.match(admin,/id="operationEditKpiPanel"/);
 assert.match(admin,/id="operationEditUnifiedCounterCount"/);
 assert.match(admin,/id="sessionWorkflowPanel"/);
 assert.match(admin,/id="operationImportPanel"/);
 assert.match(admin,/id="operationReconciliation"/);
 assert.match(admin,/id="operationExportPanel"/);
 const counterGuardStart=admin.indexOf("function operationEditCanManageCounterRows()");
 const counterGuardEnd=admin.indexOf("\n}",counterGuardStart)+2;
 const counterGuard=admin.slice(counterGuardStart,counterGuardEnd);
 assert.ok(counterGuardStart>=0&&counterGuardEnd>counterGuardStart);
 assert.match(counterGuard,/operationEditCanAssignTeam\(session\.project_id\)/);
 assert.match(counterGuard,/managerInEditMode=Boolean\(assignable&&state\.operationEditMode&&operationEditCanAssignTeam\(session\.project_id\)\)/);
 assert.match(counterGuard,/assignedSupervisor=Boolean\(assignable&&state\.operationEditAssignedSupervisor\)/);
 assert.match(counterGuard,/return managerInEditMode\|\|assignedSupervisor/);
 assert.doesNotMatch(counterGuard,/canSetOperationSupervisor/);
 for(const removed of ['id="operationDetailModal"','id="previewOperation"','id="operationEntryLedger"','id="operationRecentEntries"'])assert.doesNotMatch(admin,new RegExp(removed));
 for(const id of ["operationTeamAssignments","operationTeamList","operationAssignTeam","operationAssignMember","operationAssignSupervisor","operationAddSupervisor","operationAddTeam","operationAddMember"])assert.doesNotMatch(admin,new RegExp('id="'+id+'"'));
});;


test("Owner can edit an audited purchase-cost snapshot from the project item editor without direct table writes", () => {
 const admin=read("countflow-admin.html");
 const editor=admin.slice(admin.indexOf('id="catalogProductEditor"'),admin.indexOf('id="itemCameraModal"'));
 for(const id of ["itemCostPanel","itemCostSession","itemCostAmount","itemCostCurrency","itemCostPurchaseUnit","itemCostUnitFactor","itemCostSourceType","itemCostSourceReference","itemCostSourceDate","itemCostClear"])assert.ok(editor.includes('id="'+id+'"'),id);
 assert.match(admin,/async function loadItemCostSnapshot\(/);
 assert.match(admin,/from\('count_session_product_costs'\)\s*\.select\(/);
 assert.match(admin,/function itemCostAvailableSessions\(projectId\)/);
 assert.match(admin,/session\.status==='planned'/);
 assert.match(admin,/async function saveItemCostDraft\(projectProductId,draft\)/);
 assert.match(admin,/rpc\('count_upsert_session_product_cost_v1'/);
 assert.match(admin,/PURCHASE_UNIT_FACTOR_MISMATCH/);
 assert.match(admin,/state\.itemCostClearRequested/);
 assert.match(admin,/p_clear:draft\.clear/);
 assert.match(admin,/itemCostGlobalHint/);
 const migration=read("database/migrations/20261222182110_countflow_owner_session_product_cost_editor_v1.sql");
 assert.match(migration,/counting_private\.upsert_session_product_cost_v1/);
 assert.match(migration,/SECURITY DEFINER/);
 assert.match(migration,/public\.count_upsert_session_product_cost_v1/);
 assert.match(migration,/SECURITY INVOKER/);
 assert.match(migration,/counting_private\.is_platform_owner\(\)/);
 assert.match(migration,/COST_SNAPSHOT_LOCKED_AFTER_COUNTING_STARTS/);
 assert.match(migration,/PURCHASE_UNIT_FACTOR_MISMATCH/);
 assert.match(migration,/REVOKE ALL ON FUNCTION public\.count_upsert_session_product_cost_v1/);
 assert.match(migration,/GRANT EXECUTE ON FUNCTION public\.count_upsert_session_product_cost_v1[\s\S]*TO authenticated/);
 assert.doesNotMatch(migration,/GRANT (INSERT|UPDATE|DELETE).*count_session_product_costs/i);
 assert.match(migration,/p_clear/);
});

test("Unified item editor keeps private storage upload after catalogue creation, signed preview and strict image validation", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf("async function saveItemFromEditor(event)");
 const end=admin.indexOf("function setItemMethod(method)",start);
 assert.ok(start>=0&&end>start);
 const save=admin.slice(start,end);
 assert.match(save,/from\('counting-product-images'\)\.upload\(uploadedPath,file/);
 assert.ok(save.indexOf("count_upsert_item_unified")<save.indexOf(".upload(uploadedPath,file"));
 assert.match(save,/catalog\/products\/.*data\.catalog_product_id/);
 assert.match(save,/count_set_catalog_product_image/);
 assert.match(admin,/createSignedUrl\(path,3600\)/);
 assert.match(save,/file\.size>1024\*1024/);
 assert.match(save,/image\/jpeg/);assert.match(save,/image\/png/);
 assert.match(admin,/function resetItemImagePreview/);
 assert.match(admin,/function showItemImagePreview/);
 assert.match(admin,/state\.itemImageCleared/);
 assert.doesNotMatch(admin,/createPublicUrl\(/);
});

test("Admin can reuse an existing confirmed Auth account without requesting or changing its password", () => {
  const admin = read("countflow-admin.html");
  const passwordField = admin.match(/<input id="memberPassword"[^>]*>/)?.[0] || '';
  assert.match(passwordField, /minlength="10"/);
  assert.doesNotMatch(passwordField, /required/);
  assert.match(admin, /data\.account_reused\?/);
  assert.match(admin, /دون تغيير كلمة مروره/);
  assert.match(admin, /error\.context\?\.clone\?\.\(\)\.json\(\)/);
  const provision = read("functions/counting-provision-member/index.ts");
  assert.match(provision, /if \(password.length < 10\) throw new Error\("PASSWORD_REQUIRED_FOR_NEW_ACCOUNT"\)/);
  assert.match(provision, /existing_password_changed: false/);
  assert.match(provision, /if \(!authUser.email_confirmed_at\)/);
});

test("Unified item editor validates alternative-unit conversion factors", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/function resetItemUnitsEditor\(units=\[\]\)/);
 assert.match(admin,/function readItemUnits\(/);
 assert.match(admin,/data-item-unit-factor/);
 assert.match(admin,/factor<=0\|\|factor>1000000000/);
 assert.match(admin,/base_unit:baseUnit,category:\$\('itemCategory'\)\.value\|\|null,units,/);
 assert.match(admin,/image_storage_path:\(file\|\|clearImage\)\?null:currentImagePath/);
 assert.match(admin,/count_set_catalog_product_image/);
 assert.match(admin,/readItemUnits\(baseUnit,barcode\)/);
});

test("Admin user management exposes audited password reset without self-reset", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /data-manage-action="reset-member-password"/);
  assert.match(admin, /action:'reset_password'/);
  assert.match(admin, /new_password:password/);
  assert.match(admin, /password\.length<10/);
  assert.match(admin, /password!==confirmation/);
  assert.match(admin, /member\.user_id===state\.user\?\.id/);
  assert.match(admin, /audit_warning/);
});


test("confirmed platform owner can read CountFlow Admin data independently of project membership", () => {
  const sql = read("database/migrations/20261121220000_countflow_platform_owner_read_and_image_storage_access.sql");
  const policies = ["count_projects_read","count_products_read","count_sessions_read","count_locations_read","count_members_read","count_assignments_read","count_audit_read","count_alerts_read","count_anomaly_rules_read","count_devices_read","count_entries_read","count_entry_images_read","count_expected_read","count_exports_read","count_import_read","count_import_mappings_read","count_import_rows_read","count_presence_read","count_recon_lines_read","count_recon_runs_read","count_recount_tasks_read","count_session_product_costs_read"];
  for (const policy of policies) {
    const start = sql.indexOf("ALTER POLICY " + policy + " ON public.");
    assert.ok(start >= 0, "Missing owner-aware read policy " + policy);
    const end = sql.indexOf(";", start);
    assert.ok(sql.slice(start, end + 1).includes("counting_private.is_platform_owner()"));
  }
  for (const policy of ["count_image_read", "count_image_upload", "count_image_update"]) {
    const start = sql.indexOf("ALTER POLICY " + policy + " ON storage.objects");
    assert.ok(start >= 0, "Missing private image Storage owner path " + policy);
    const end = sql.indexOf(";", start);
    const statement = sql.slice(start, end + 1);
    assert.ok(statement.includes("counting_private.is_platform_owner()"));
    assert.ok(statement.includes("counting-product-images"));
  }
  assert.ok(sql.includes("m.role='supervisor'"));
  assert.ok(sql.includes("m.status='active'"));
  assert.ok(sql.includes("m.status IN ('active','paused')"));
  const storageFix = read("database/migrations/20261121210000_countflow_storage_owner_path_qualifier_fix.sql");
  assert.equal(storageFix.split("storage.foldername(objects.name)").length - 1, 8);
  assert.equal(storageFix.includes("storage.foldername(p.name)"), false);

  for (const forbidden of ["CREATE POLICY","DROP POLICY","INSERT INTO public.","UPDATE public.","DELETE FROM public.","TRUNCATE","TO anon","storage.buckets"]) {
    assert.equal(sql.includes(forbidden), false, "Forbidden policy/data-scope change: " + forbidden);
  }
});


test("Counter removes cross-member gamification UI while preserving server-owned scoring schema", () => {
  const counter = read("countflow.html");
  const migration = read("database/migrations/20261123173951_countflow_gamification_snapshot_v1.sql");
  for (const id of ["gamificationPoints","gamificationProgressFill","gamificationProgressText","gamificationLeaderboard","gamificationBadges","gamificationMemberProgressFill"])
    assert.doesNotMatch(counter, new RegExp('id="' + id + '"'));
  assert.doesNotMatch(counter, /data-tab="achievements"/);
  assert.doesNotMatch(counter, /count_get_gamification_snapshot|refreshGamification/);
  assert.match(migration, /counting_private\.count_gamification_snapshot/);
  assert.match(migration, /SECURITY DEFINER\s+SET search_path TO ''/);
  assert.doesNotMatch(migration, /ALTER TABLE\s+(?:public\.)?count_members\s+ADD COLUMN\s+(?:IF NOT EXISTS\s+)?points/i);
});

test("Gamification scoring is server-authoritative, idempotent and Counter-only", () => {
  const migration = read("database/migrations/20261123173951_countflow_gamification_snapshot_v1.sql");
  assert.match(migration, /counting_private\.count_gamification_snapshot/);
  assert.match(migration, /SECURITY DEFINER\s+SET search_path TO ''/);
  assert.match(migration, /public\.count_get_gamification_snapshot[\s\S]*?SECURITY INVOKER/);
  assert.match(migration, /auth\.uid\(\)/);
  assert.match(migration, /m\.role = 'counter'/);
  assert.match(migration, /m\.status = 'active'/);
  assert.match(migration, /SELECT DISTINCT e\.member_id, e\.product_id, e\.location_id/);
  assert.match(migration, /e\.recount_task_id IS NULL/);
  assert.match(migration, /e\.count_round = 1/);
  assert.match(migration, /e\.revision = 1/);
  assert.match(migration, /public\.count_expected_balances/);
  assert.match(migration, /public\.count_assignments/);
  assert.match(migration, /REVOKE ALL ON FUNCTION counting_private\.count_gamification_snapshot\(uuid\) FROM PUBLIC/);
  assert.match(migration, /REVOKE ALL ON FUNCTION public\.count_get_gamification_snapshot\(uuid\) FROM anon/);
  assert.match(migration, /GRANT EXECUTE ON FUNCTION public\.count_get_gamification_snapshot\(uuid\) TO authenticated/);
  assert.doesNotMatch(migration, /GRANT EXECUTE ON FUNCTION public\.count_get_gamification_snapshot\(uuid\) TO anon/);
});


test("Gamification snapshot rejects counters who are not assigned to an explicitly assigned session", () => {
  const guard = read("database/migrations/20261123174943_countflow_gamification_session_assignment_guard_v1.sql");
  assert.match(guard, /counting_private\.assert_gamification_session_participation/);
  assert.match(guard, /m\.user_id = v_user_id/);
  assert.match(guard, /m\.role = 'counter'/);
  assert.match(guard, /m\.status = 'active'/);
  assert.match(guard, /SELECT EXISTS \([\s\S]*?FROM public\.count_assignments a[\s\S]*?a\.session_id = p_session_id/);
  assert.match(guard, /v_has_assignments AND NOT EXISTS \([\s\S]*?a\.member_id = v_member_id[\s\S]*?a\.status IN \('assigned','active'\)/);
  assert.match(guard, /COUNTER_NOT_ASSIGNED_TO_SESSION/);
  assert.match(guard, /PERFORM counting_private\.assert_gamification_session_participation\(p_session_id\)/);
  assert.match(guard, /public\.count_get_gamification_snapshot[\s\S]*?SECURITY INVOKER/);
  assert.match(guard, /REVOKE ALL ON FUNCTION counting_private\.assert_gamification_session_participation\(uuid\) FROM anon/);
  assert.match(guard, /GRANT EXECUTE ON FUNCTION counting_private\.assert_gamification_session_participation\(uuid\) TO authenticated/);
});
test("Product image reference helpers allow scoped project and linked catalogue objects plus stable HTTPS URLs", () => {
  const admin = read("countflow-admin.html");
  const catalogStart = admin.indexOf("function isCatalogProductImagePath(reference,catalogProductId)");
  const urlStart = admin.indexOf("function safeExternalProductImageUrl(reference)", catalogStart);
  const loadStart = admin.indexOf("async function loadProductImageUrls", urlStart);
  assert.ok(catalogStart >= 0 && urlStart > catalogStart && loadStart > urlStart);
  const helpers = admin.slice(catalogStart,urlStart);
  const isPath = vm.runInNewContext("(()=>{" + helpers + ";return isProjectProductImagePath;})()");
  const externalUrl = vm.runInNewContext("(" + admin.slice(urlStart,loadStart).trim() + ")", { URL });
  const projectId = "10ade334-e211-4a32-a0bd-41f7bf41eb1d";
  const catalogId = "550e8400-e29b-41d4-a716-446655440000";
  assert.equal(isPath(projectId + "/products/project-image.png", projectId, catalogId), true);
  assert.equal(isPath(projectId + "/products/nested/image.png", projectId, catalogId), false);
  assert.equal(isPath(projectId + "/evidence/image.png", projectId, catalogId), false);
  assert.equal(isPath("00000000-0000-0000-0000-000000000000/products/image.png", projectId, catalogId), false);
  assert.equal(isPath(projectId + "/products/../image.png", projectId, catalogId), false);
  assert.equal(isPath(projectId + "/products/%2e%2e.png", projectId, catalogId), false);
  assert.equal(isPath("catalog/products/"+catalogId+"/image.png", projectId, catalogId), true);
  assert.equal(isPath("catalog/products/"+catalogId+"/nested/image.png", projectId, catalogId), false);
  assert.equal(isPath("catalog/products/00000000-0000-0000-0000-000000000000/image.png", projectId, catalogId), false);
  assert.equal(externalUrl("https://cdn.example.com/products/item.png"), "https://cdn.example.com/products/item.png");
  assert.equal(externalUrl("http://cdn.example.com/products/item.png"), "");
  assert.equal(externalUrl("https://user:password@cdn.example.com/item.png"), "");
  assert.equal(externalUrl("https://project.supabase.co/storage/v1/object/sign/counting-product-images/path.png?token=temporary"), "");
});

test("Counter resolves project and linked catalogue images through one helper for scan and recount", () => {
  const counter = read("countflow.html");
  assert.match(counter, /async function resolveProductImageUrl\(reference,projectId,catalogProductId=null\)/);
  assert.match(counter, /async function showProductImage\(reference,productId,projectId,catalogProductId=null\)/);
  assert.match(counter, /await showProductImage\(product\.image_url,product\.id,project\.id,product\.catalog_product_id\)/);
  assert.match(counter, /await showProductImage\(item\.image_url,item\.id,project\.id,item\.catalog_product_id\)/);
  assert.match(counter, /image\.onerror=\(\)=>\{image\.onerror=null;image\.src=PRODUCT_IMAGE_FALLBACK\}/);
  assert.match(counter, /project\?\.id!==projectId\|\|product\?\.id!==productId/);
  assert.match(counter, /select\('id,sku,name,barcode,base_unit,units,image_url,catalog_product_id'\)/);
  assert.equal((counter.match(/createSignedUrl\(reference,3600\)/g) || []).length, 1);
  assert.doesNotMatch(counter, /storage\.from\('counting-product-images'\)\.createSignedUrl\(item\.image_url/);
});

test("Database image hardening keeps private Storage and rejects cross-project, missing and unsupported references", () => {
  const migration = read("database/migrations/20261123182553_countflow_product_image_reference_hardening_v1.sql");
  const ephemeral = read("database/migrations/20261123182644_countflow_reject_ephemeral_product_image_urls_v1.sql");
  assert.match(migration, /CREATE OR REPLACE FUNCTION counting_private\.is_valid_product_image_reference/);
  assert.match(migration, /cardinality\(storage\.foldername\(name\)\)=2/);
  assert.match(migration, /\(storage\.foldername\(name\)\)\[2\]='products'/);
  assert.match(migration, /CREATE TRIGGER count_products_product_image_reference_guard/);
  assert.match(migration, /is_valid_product_image_reference\(v_batch\.project_id,v_image_url,false\)/);
  assert.match(migration, /is_valid_product_image_reference\(v_batch\.project_id,v_image_url,true\)/);
  assert.match(migration, /metadata->>'mimetype'/);
  assert.match(migration, /BETWEEN 1 AND 1048576/);
  assert.match(ephemeral, /storage\/v1\/object\/sign/);
  assert.doesNotMatch(migration, /UPDATE\s+storage\.objects/i);
  assert.doesNotMatch(migration, /ALTER\s+TABLE\s+public\.count_products\s+ADD\s+COLUMN\s+image_url/i);
});

test("Admin startup event listeners target existing DOM elements and exclude removed account prerequisite buttons", () => {
  const admin = read("countflow-admin.html");
  assert.doesNotMatch(admin,/memberCreateGoClients|memberCreateGoOperations/);
  const start = admin.indexOf("$('projectPicker').addEventListener('change'");
  const end = admin.indexOf("function closeMemberPasswordDialog()", start);
  assert.ok(start >= 0 && end > start, "Admin event initialization block must exist");
  const initialization = admin.slice(start, end);
  const targets = [...initialization.matchAll(/\$\('([^']+)'\)\.addEventListener\(/g)].map(match => match[1]);
  const markupIds = new Set([...admin.matchAll(/\bid=["']([^"']+)["']/g)].map(match => match[1]));
  const missingTargets = [...new Set(targets.filter(id => !markupIds.has(id)))];
  assert.deepEqual(missingTargets, [], "Startup event listeners must only bind existing DOM elements");
  for (const id of ["memberName", "memberEmail", "memberPassword"]) {
    assert.ok(markupIds.has(id), "Missing account editor input: " + id);
  }
});

test("Admin UI uses grouped accessible navigation, icons, SweetAlert2 and sticky table headers", () => {
  const admin = read("countflow-admin.html");
  const navTabs = [...admin.matchAll(/class="nav[^"]*" data-tab="([^"]+)"/g)].map((match) => match[1]);
  assert.deepEqual(navTabs, ["overview", "clients", "operations", "products", "unknown-items", "roles", "members"]);
  assert.equal(new Set(navTabs).size, 7);
  assert.ok(navTabs.includes("operations"));
  assert.ok(!navTabs.includes("projects") && !navTabs.includes("sessions"));
  const subTabs = [...admin.matchAll(/<button class="nav-sub" data-subtab="([^"]+)"/g)].map((match) => match[1]);
  assert.deepEqual(subTabs, ["audit", "license", "teams"]);
  assert.match(admin, /<button class="nav-sub" data-subtab="teams"[^>]*>إدارة فرق العمل<\/button>/);
  assert.doesNotMatch(admin, /<section id="tab-teams"[^>]*\shidden(?:\s|>)/);
  assert.match(admin, /class="nav-group"/);
  assert.match(admin, /class="nav-group-title"/);
  assert.match(admin, /data-icon="gauge-high"/);
  assert.match(admin, /font-awesome\/7\.3\.1\/css\/all\.min\.css/);
  assert.match(admin, /sweetalert2@11\.26\.25\/dist\/sweetalert2\.all\.min\.js/);
  assert.match(admin, /confirmButtonColor:'#dc2626'/);
  assert.match(admin, /async function confirmAction\(/);
  assert.match(admin, /async function promptReason\(/);
  assert.match(admin, /inputValidator:value=>String\(value\|\|''\)\.trim\(\)\.length<10/);
  assert.doesNotMatch(admin, /\b(?:window\.)?confirm\s*\(/);
  assert.doesNotMatch(admin, /\b(?:window\.)?prompt\s*\(/);
  assert.match(admin, /\.tablewrap thead th\{position:sticky;top:0/);
  assert.match(admin, /#memberTable thead th/);
  assert.match(admin, /#operationsTable thead th,#auditTable thead th/);
  assert.match(admin, /#productVirtualScroller thead th/);
  assert.match(admin, /async function withTableSkeletons\(/);
  for (const target of ["projectList", "memberTable", "locationTable", "sessionTable", "itemsTable", "operationsTable", "auditTable"]) {
    assert.ok(admin.includes("['" + target + "'"), "Missing skeleton loading target: " + target);
  }
  assert.match(admin, /new MutationObserver\(/);
  assert.match(admin, /button\.prepend\(icon\)/);
});


test("Client Balance export is scoped to a completed task and approved counted results only", () => {
  const source = read("functions/counting-export-session/index.ts");
  const start = source.indexOf('if (scope === "client_balance") {');
  const end = source.indexOf("    // Count the large relations", start);
  assert.ok(start >= 0 && end > start, "Client Balance task-result branch must exist");
  const branch = source.slice(start, end);
  assert.match(branch, /session\.status !== "completed"/);
  assert.match(branch, /latestRun\.status !== "approved"/);
  assert.match(branch, /const countedLines=lines\.filter/);
  assert.match(branch, /counted_quantity!==null/);
  assert.match(branch, /counted_quantity!==undefined/);
  assert.match(branch, /result_status!=="not_counted"/);
  assert.match(branch, /const countedProductIds=\[\.\.\.new Set\(countedLines\.map/);
  assert.match(branch, /\["id","in",countedProductIds\]/);
  assert.match(branch, /uncounted_products_included:0/);
  assert.match(branch, /uncounted_positions_included:0/);
  assert.match(branch, /prior_session_balances_included:false/);
  assert.match(branch, /expected_balances_exported:false/);
  assert.match(branch, /name:"نتائج الأصناف"/);
  assert.match(branch, /name:"مواضع الجرد"/);
  assert.match(branch, /name:"ملخص المهمة"/);
  assert.match(branch, /purchase_unit_cost/);
  assert.match(branch, /unit_factor_to_base/);
  assert.match(branch, /valueMicro/);
  assert.match(branch,/expected_quantity,counted_quantity,variance_quantity,variance_percent/);
  assert.match(branch,/expected_quantities_included:true/);
  assert.match(branch,/variance_quantities_included:true/);
  assert.match(branch,/expected_quantity_source:"latest_approved_reconciliation_lines"/);
  assert.doesNotMatch(branch, /const products=await fetchAll\(admin,"count_products",[\s\S]{0,220}\[\["project_id","eq",session\.project_id\]\],MAX_PRODUCTS\)/);
  assert.match(branch, /"الصفر".*"الكمية صفر نتيجة معدودة صحيحة/s);
  assert.equal(0 !== null && 0 !== undefined, true, "An explicitly counted zero remains a valid counted result");
});

test("Supervisor live rows open a paginated, filtered, read-only count detail view with realtime refresh", () => {
  const supervisor = read("Countflow-supervisor.html");
  assert.ok(supervisor.includes('id="entryDetailModal"'), "Missing accessible count detail dialog");
  assert.ok(supervisor.includes('role="dialog" aria-modal="true"'), "Detail view must be announced as a modal dialog");
  assert.ok(supervisor.includes('data-entry-product="'), "Live count rows must expose a product drilldown target");
  assert.match(supervisor, /async function openEntryDetails\(productId,productName\)/);
  assert.match(supervisor, /async function loadEntryDetailPage\(quiet=false\)/);
  assert.ok(supervisor.includes(".eq('session_id',sessionId).eq('product_id',productId)"), "Detail query must stay inside the selected session and product");
  assert.ok(supervisor.includes(".range(from,from+entryDetailState.pageSize-1)"), "Detail results must be paginated");
  assert.ok(supervisor.includes("entryDetailLocation"), "Location filter is required");
  assert.ok(supervisor.includes("entryDetailMember"), "Team-member filter is required");
  assert.ok(supervisor.includes("count_entry_images"), "Count evidence metadata must be included");
  assert.ok(supervisor.includes("createSignedUrls(paths,3600)"), "Evidence links must use temporary signed URLs");
  assert.ok(supervisor.includes("row?.product_id===entryDetailState.productId"), "Realtime events for the open product must refresh the detail table");
  assert.ok(supervisor.includes("entryDetailNext"), "Detail pagination must expose a next-page control");

  assert.ok(supervisor.includes("requestToken!==entryDetailState.requestToken"), "Newer filter results must supersede stale responses");
  assert.ok(supervisor.includes("entryDetailSearchTimer=setTimeout"), "Detail search must debounce input");
  assert.match(supervisor, /font-awesome\/7\.3\.1\/css\/all\.min\.css/);
  assert.match(supervisor, /sweetalert2@11\.26\.25\/dist\/sweetalert2\.all\.min\.js/);
  assert.match(supervisor, /async function confirmSupervisorAction\(/);
  assert.ok(supervisor.includes("confirmButtonColor:'#dc2626'"), "Supervisor confirmations must be red and explicit");
  assert.doesNotMatch(supervisor, /confirm\(/, "Read-only drilldown must not trigger native mutation confirmations");
});

test("Admin exposes one unified operations entry and distinct client/task scopes", () => {
  const admin = read("countflow-admin.html");
  const navTabs = [...admin.matchAll(/data-tab="([^"]+)"/g)].map((match) => match[1]);
  assert.ok(navTabs.includes("operations"));
  assert.ok(!navTabs.includes("projects") && !navTabs.includes("sessions"));
  assert.match(admin, /id="tab-projects" class="section hidden"/);
  assert.match(admin, /id="tab-sessions" class="section hidden"/);
  assert.ok(navTabs.includes("clients") && navTabs.includes("products"));
  assert.ok(admin.includes('id="newOperationButton"'), "Missing dedicated create-task action");
  assert.match(admin, /newOperationButton'\)\.onclick=\(\)=>\{state\.operationOverviewSessionIds=null;activateTab\('operations'\);renderGlobalOperations\(\);openOperationCreateModal\(\);\}/);
  assert.match(admin, /id="operationCreateModal"/);
  assert.match(admin, /id="taskClient"/);
  assert.match(admin, /id="taskBranchLocation"/);
  assert.match(admin, /id="sessionTeam"[^>]*multiple/);
  assert.match(admin, /db\.rpc\('count_create_task_for_client_v3',payload\)/);
  assert.ok(admin.includes("أصناف ملف التكليف") && admin.includes("دليل الأصناف"));
  assert.ok(admin.includes("ENGINEERING INVARIANT: project catalog products are durable master records") && admin.includes("Closing a count session must never delete them"));
  assert.ok(admin.includes("ملف التكليف المحدد"));
  assert.ok(admin.includes("إدارة العمليات"));
});


test("Control requires an active auditor membership and is strictly read-only", () => {
  const control = read("countflow-control.html");
  assert.match(control, /count_my_project_app_memberships',\{p_permission_code:'app\.monitoring\.access'\}/);
  assert.doesNotMatch(control, /eq\('role','auditor'\)/);
  assert.match(control, /async function acceptUser\(user\)/);
  assert.ok(control.includes("countflow:project:"+ "'+project.id"), "Control must subscribe only to its authorized project topic");
  assert.ok(control.includes("countflow:session:"+ "'+id"), "Control must subscribe to the selected session topic");
  assert.ok(control.includes("config:{private:true}"), "Control realtime channels must be private");
  assert.ok(control.includes("count_control_reconciliation_runs"), "Control must read the safe reconciliation run projection");
  assert.ok(control.includes("count_control_reconciliation_lines"), "Control must read paginated reconciliation detail");
  assert.ok(control.includes("from('counting-evidence').createSignedUrls(paths,3600)"), "Evidence must use expiring private signed URLs");
  assert.ok(control.includes("from('counting-product-images').createSignedUrls(productPaths,3600)"), "Product images must use private signed URLs");
  assert.match(control, /\.range\(from,from\+state\.pageSize-1\)/);
  assert.doesNotMatch(control, /\.from\([^)]*\)\.(?:insert|update|upsert|delete)\(/, "Control must not write to CountFlow tables");
  assert.doesNotMatch(control, /count_audit_log|count_exports|count_platform_settings/, "Control must not read owner administration or license data");
});

test("Control portal, Pages build, and Service Worker include the separate reviewer app", () => {
  const portal = read("index.html");
  const build = read("scripts/build-pages.sh");
  const sw = read("countflow-sw.js");
  assert.ok(portal.includes('href="./countflow-admin.html"'));
  assert.ok(portal.includes('href="./Countflow-supervisor.html"'));
  assert.ok(portal.includes('href="./countflow.html"'));
  assert.ok(portal.includes('href="./countflow-control.html"'));
  assert.ok(build.includes('"$SCRIPT_DIR/countflow-control.html"'), "Pages build must publish Control");
  assert.ok(build.includes("Countflow-supervisor.html countflow-control.html countflow-core.js"));
  assert.ok(sw.includes("'./countflow-control.html'"), "Service Worker shell must precache Control");
  assert.ok(sw.includes("'./Countflow-supervisor.html'"), "Service Worker shell must precache Supervisor");
  assert.match(sw, /var CF_SW_BUILD = 'countflow-sw-20261227-6'/, "Supervisor release must invalidate prior installed shell caches");
  assert.match(sw, /var CF_SW_BUILD = 'countflow-sw-\d{8}-\d+';/, "Service Worker cache must carry a dated build version");
});

test("Control reconciliation views omit owner identity and are gated by active project authorization", () => {
  const migration = read("database/migrations/20261124183136_countflow_control_safe_reconciliation_views_and_owner_realtime_redaction_v1.sql");
  const runsView = migration.slice(migration.indexOf("CREATE OR REPLACE VIEW public.count_control_reconciliation_runs"), migration.indexOf("CREATE OR REPLACE VIEW public.count_control_reconciliation_lines"));
  const linesView = migration.slice(migration.indexOf("CREATE OR REPLACE VIEW public.count_control_reconciliation_lines"), migration.indexOf("REVOKE ALL ON public.count_control_reconciliation_runs"));
  assert.match(runsView, /counting_private\.is_auditor\(project_id\)/);
  assert.match(linesView, /counting_private\.is_auditor\(project_id\)/);
  assert.doesNotMatch(runsView, /created_by|approved_by/);
  assert.doesNotMatch(linesView, /created_by|approved_by/);
  assert.ok(migration.includes("v_session_new.created_by:=NULL"));
  assert.ok(migration.includes("v_run_new.approved_by:=NULL"));
  assert.ok(migration.includes("v_run_new.metadata:='{}'::jsonb"));
  assert.ok(migration.includes("v_alert_new.acknowledged_by:=NULL"));
  assert.ok(migration.includes("v_recount_new.reviewed_by:=NULL"));
});

test("Auditor evidence storage remains private and grants read only to registered project evidence", () => {
  const migration = read("database/migrations/20261124182507_countflow_auditor_evidence_read_v1.sql");
  assert.ok(migration.includes("bucket_id = 'counting-evidence'"));
  assert.ok(migration.includes("counting_private.is_platform_owner()"));
  assert.ok(migration.includes("counting_private.is_auditor"));
  assert.ok(migration.includes("FROM public.count_entry_images"));
  assert.ok(migration.includes("NOT counting_private.is_platform_owner_actor(i.uploaded_by)"));
  assert.doesNotMatch(migration, /CREATE POLICY|FOR INSERT|FOR UPDATE|FOR DELETE/);
});

test("Control team monitor reads realtime presence, device status, current location and pending sync queue", () => {
  const control = read("countflow-control.html");
  assert.ok(control.includes("from('count_presence')"), "Live presence must be read from the session scope");
  assert.ok(control.includes("from('count_devices')"), "Registered device state must be read from the project scope");
  assert.ok(control.includes("pending_queue_count"), "Pending offline queue count must be visible");
  assert.ok(control.includes("current_location_id"), "Current field location must be visible");
  assert.ok(control.includes("device_label,platform,app_version,status,last_seen_at"), "Device model and version must be displayed");
  assert.ok(control.includes("Promise.all([refreshMonitor(true),loadAlerts(),loadSessionTeam()])"), "Realtime refresh must refresh all live Control panels");
  assert.ok(control.includes("document.hidden&&state.session"), "Background tabs must not run unnecessary polling");
});

test("authenticated clients cannot select platform-owner identity columns from projects or sessions", () => {
  const migration = read("database/migrations/20261124184201_countflow_hide_owner_actor_columns_from_clients_v1.sql");
  assert.match(migration, /REVOKE SELECT ON TABLE public\.count_projects FROM PUBLIC, anon, authenticated/);
  assert.match(migration, /GRANT SELECT \(id,name,code,status,created_at,updated_at\)[\s\S]*ON TABLE public\.count_projects TO authenticated/);
  assert.match(migration, /REVOKE SELECT ON TABLE public\.count_sessions FROM PUBLIC, anon, authenticated/);
  assert.match(migration, /id,project_id,name,status,started_at,closed_at,created_at,updated_at,[\s\S]*sync_barrier_version,queue_barrier_action,queue_barrier_run_id,queue_barrier_requested_at/);
  assert.match(migration, /ON TABLE public\.count_sessions TO authenticated/);
  assert.doesNotMatch(migration, /GRANT SELECT ON TABLE public\.count_projects TO authenticated/);
  assert.doesNotMatch(migration, /GRANT SELECT ON TABLE public\.count_sessions TO authenticated/);

  const admin = read("countflow-admin.html");
  const counter = read("countflow.html");
  const supervisor = read("Countflow-supervisor.html");
  const control = read("countflow-control.html");
  assert.ok(admin.includes("count_projects').select('id,client_id,name,code,status,created_at,updated_at')"));
  assert.doesNotMatch(admin, /count_projects'\)\.select\([^)]*created_by/);
  assert.ok(admin.includes("count_sessions').select('id,project_id,name,status,instructions,show_expected_quantity,capture_images,require_images,allow_unknown_products,supervisor_member_id,started_at,closed_at,created_at,updated_at"));
  assert.doesNotMatch(counter, /count_projects'\)\.select\(/, "Counter must not depend on project metadata or its RLS visibility");
  assert.ok(counter.includes("count_sessions').select('id,project_id,name,status,started_at,closed_at,created_at,updated_at"));
  assert.ok(supervisor.includes("fetchAllRows('count_projects','id,name,code,status,created_at,updated_at'"));
  assert.ok(control.includes("count_projects').select('id,name,code,status,created_at'"));
  assert.doesNotMatch([admin,counter,supervisor,control].join("\\n"), /count_projects'\)\.select\('\*'\)|count_sessions'\)\.select\('\*'\)/);
});

test("Supervisor scopes project visibility and team reassignment without deleting history", () => {
  const supervisor = read("Countflow-supervisor.html");
  assert.ok(supervisor.includes("supervisorMemberships=allowedSupervisors"), "Permission-authorized supervisor memberships must be retained as the authorization scope");
  assert.ok(supervisor.includes("count_my_project_app_memberships',{p_permission_code:'app.supervisor.access'"), "Supervisor app entry must use its application permission");
  assert.ok(supervisor.includes("count_mission_team_candidates"), "Supervisor roster must use platform-wide session candidates");
  assert.ok(supervisor.includes("p_session_id:session.id"), "Team candidates must be scoped to the selected session");
  assert.ok(supervisor.includes("fetchAllRows('count_projects','id,name,code,status,created_at,updated_at',[{op:'in',key:'id',value:allowedProjectIds}])"), "Project visibility in the UI must match supervisor memberships");
  assert.ok(supervisor.includes("data-rotate-assignment"), "Active assignments must expose a safe rotation action");
  assert.doesNotMatch(supervisor, /data-resume-assignment|data-team-pause|data-team-resume|pauseOnly|إيقاف مؤقت|استئناف|إراحة/, "Supervisor must not expose pause/resume actions");
  assert.ok(supervisor.includes('id="teamHistoryList"'), "Paused/done/removed assignments have a dedicated history panel");
  assert.ok(supervisor.includes("const historyRows=assignmentRows.filter("), "History reads remain separate from the active roster");
  assert.ok(supervisor.includes("count_assign_member_to_location"), "Supervisor location assignment uses the authenticated scope-checked RPC");
  assert.ok(supervisor.includes("data-team-assign-location"), "Each active counter exposes a location reassignment control");
  const assignmentMigration=read("database/migrations/20261231231840_countflow_g19c2a_counter_location_assignment_v1.sql");
  assert.ok(assignmentMigration.includes("count_rotate_session_member"), "Paused assignments resume through the existing server-side lifecycle RPC");
  assert.ok(supervisor.includes(".eq('project_id',project.id).eq('session_id',session.id)"), "Assignment reads must stay scoped to the authorized project and selected operation");
  assert.match(supervisor,/sb\.rpc\('count_assign_member_to_location',[\s\S]*?p_session_id:session\.id,p_user_id:userId,p_location_id:locationId/);
  assert.match(supervisor,/assignableCounterRootsForSession\(\)/);
  assert.doesNotMatch(supervisor,/\.from\('count_assignments'\)\.upsert\(/,"Assignment scope changes must go through the guarded RPC, not direct client upsert");
  assert.match(assignmentMigration,/guard_count_assignment_no_overlap|count_rotate_session_member/);
  assert.doesNotMatch(supervisor, /data-remove-assignment|\.from\('count_assignments'\)\.delete\(/, "Assignment history must not be physically deleted by the supervisor app");
});

test("other owner actor columns remain inaccessible while operational columns stay readable", () => {
  const migration = read("database/migrations/20261124184611_countflow_hide_owner_actor_audit_columns_v1.sql");
  const restricted = [
    ["count_presence", "queue_resolved_by"],
    ["count_devices", "revoked_by"],
    ["count_recount_tasks", "created_by"],
    ["count_recount_tasks", "reviewed_by"],
    ["count_reconciliation_runs", "created_by"],
    ["count_reconciliation_runs", "approved_by"],
    ["count_reconciliation_runs", "metadata"]
  ];
  for (const [table, column] of restricted) {
    assert.ok(migration.includes("REVOKE SELECT ON TABLE public." + table + " FROM PUBLIC, anon, authenticated"));
    assert.match(migration, new RegExp("GRANT SELECT \\([\\s\\S]*?\\) ON TABLE public\\." + table + " TO authenticated"));
    assert.ok(!new RegExp("GRANT SELECT \\([^)]*\\b" + column + "\\b[^)]*\\) ON TABLE public\\." + table).test(migration), "Restricted owner column must not be granted: " + table + "." + column);
  }
});


test("Admin task creation is a dedicated client/branch-first modal with team assignment", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /id="operationCreateModal"/);
  assert.match(admin, /id="taskClient"/);
  assert.match(admin, /id="taskBranchLocation"/);
  assert.match(admin, /id="sessionStart" type="datetime-local" required/);
  assert.match(admin, /id="sessionTeam"[^>]*multiple/);
  assert.match(admin, /async function openOperationCreateModal\(\)/);
  assert.match(admin, /newOperationButton'\)\.onclick=\(\)=>\{state\.operationOverviewSessionIds=null;activateTab\('operations'\);renderGlobalOperations\(\);openOperationCreateModal\(\);\}/);
  assert.match(admin, /db\.rpc\('count_create_task_for_client_v3',payload\)/);
  assert.match(admin, /id="sessionTeams"/);
  assert.match(admin, /count_create_operation_with_teams/);
  assert.doesNotMatch(admin, /from\('count_assignments'\)\.upsert\(assignmentRows/);
  assert.match(admin, /p_branch_location_id:\$\(\'taskBranchLocation\'\)\.value/);
  assert.doesNotMatch(admin, /newOperationButton'\)\.onclick=\(\)=>\{[\s\S]{0,300}sessionForm'\)\.scrollIntoView/);
  assert.equal((admin.match(/id="sessionForm"/g) || []).length, 1);
  assert.equal((admin.match(/id="sessionTable"/g) || []).length, 1);
});


test("Overview exposes the real date basis and denominator for monthly metrics", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/id="overviewMetricBasis"/);
 assert.match(admin,/الجارية والتنبيه حسب شهر إنشاء المهمة؛ المنتهية حسب شهر إغلاقها/);
 assert.match(admin,/تغطية الكتالوج = الأصناف الفريدة المعدودة/);
 assert.match(admin,/الأصناف النشطة في كتالوج المشروع لكل عملية/);
 assert.match(admin,/<span>تغطية الكتالوج<\/span>/);
 assert.match(admin,/لا تعني اكتمال مواقع الجرد أو الأرصدة المتوقعة/);
 assert.match(admin,/monthKey\(completionSessionById\.get\(item\.session_id\)\?\.closed_at\)===selectedKey/);
 assert.match(admin,/monthKey\(item\.operation_created_at\)===selectedKey/);
});
 
test("Admin overview uses the safe operation view and four requested monthly metrics", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/from\('count_operation_overview'\)/);assert.match(admin,/operation_created_at/);assert.match(admin,/active_products/);assert.match(admin,/counted_products/);assert.match(admin,/Africa\/Cairo/);
 for(const id of ["overviewMonth","overviewCompletedCount","overviewActiveCount","overviewAttentionCount","overviewCoverageCount","overviewTeamLine","overviewAttentionList"])assert.ok(admin.includes('id="'+id+'"'),"Missing Overview element: "+id);
 assert.match(admin,/loadAdminOverview\(\)\.catch/);
});

test("Overview completion KPI is based on the server-managed closed_at timestamp", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/const completionSessionById=new Map\(\(state\.allSessions\|\|\[\]\)\.map\(session=>\[session\.id,session\]\)\)/);
 assert.match(admin,/const completedBusinessRows=businessRows\.filter\(item=>item\.operation_status==='completed'\)/);
 assert.match(admin,/monthKey\(completionSessionById\.get\(item\.session_id\)\?\.closed_at\)===selectedKey/);
 assert.match(admin,/const completionDateMissing=completedBusinessRows\.filter\(item=>!completionSessionById\.get\(item\.session_id\)\?\.closed_at\)/);
 assert.match(admin,/state\.overviewError\|\|!completionMetricReady\?'—':fmt\(visibleCompleted\.length\)/);
 assert.match(admin,/kind==='completed'&&completionMetricReady\)openOperationsForRows\(visibleCompleted\)/);
 assert.match(admin,/تعذر تحديد شهر الإغلاق لـ.*مهام منتهية لغياب تاريخ الإغلاق/);
});
 
test("Overview excludes marked QA operations and derives distinct people from verified count-entry roles", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/project_name,project_code,session_id/);
 assert.match(admin,/function isOverviewQaProject\(record\)/);
 assert.match(admin,/hasMarker\(code\)&&hasMarker\(name\)/);
 assert.match(admin,/const qaRows=allOverviewRows\.filter\(isOverviewQaProject\)/);
 assert.match(admin,/const businessRows=allOverviewRows\.filter\(item=>!isOverviewQaProject\(item\)/);
 assert.match(admin,/استُبعدت .* مهمة اختبار موسومة QA من مؤشرات الأعمال/);
 assert.match(admin,/function overviewCountEligibility\(member\)/);
 assert.match(admin,/grants\.has\('count\.entry\.create'\)/);
 assert.match(admin,/role\.scope!=='project'\|\|role\.role_key==='supervisor'/);
 assert.match(admin,/const personId=member\.user_id\|\|member\.id/);
 assert.match(admin,/const globalPeople=new Map\(\),globalMemberById=new Map\(\)/);
 assert.match(admin,/activeCounterTeamMemberships/);
 assert.match(admin,/counterTeamPeople/);
 assert.doesNotMatch(admin,/activeTeamMemberships|teamPeople/);
 assert.match(admin,/state\.allTeams/);
 assert.match(admin,/state\.allTeamMembers/);
 const start=admin.indexOf("function renderAdminOverview()");
 const end=admin.indexOf("function renderOverviewTeamDetails()",start);
 const summary=admin.slice(start,end);
 assert.match(summary,/const teamLine=\[fmt\(x\.running\)\+' يعملون',fmt\(x\.unassigned\)\+' متاحون'\]/);
 assert.match(summary,/if\(x\.paused>0\)teamLine\.push\(fmt\(x\.paused\)\+' متوقف'\)/);
 assert.match(summary,/teamLine\.join\(' · '\)/);
 assert.doesNotMatch(summary,/عضويات العدّادين في الفرق:|عدّادون داخل فرق:|حسابات الموظفين في الدليل:/);
 assert.doesNotMatch(summary,/x\.planned|x\.review|x\.integrity|x\.eligible/);
 assert.match(admin,/data-overview-open-operation=/);
 assert.match(admin,/openOperationEdit\(id\)\.catch/);
});
test("Admin bootstrap does not access workspace KPI nodes removed by the Overview redesign", () => {
 const admin=read("countflow-admin.html");
 for(const id of ["kProjects","kProducts","kMembers","kSessions"]){
  assert.ok(!admin.includes('id="'+id+'"'),"Retired KPI node unexpectedly reintroduced: "+id);
  assert.ok(!admin.includes("$('"+id+"')"),"Retired KPI DOM selector remains: "+id);
  assert.ok(!admin.includes('$("'+id+'")'),"Retired KPI DOM selector remains: "+id);
 }
});

test("Unified item identity retains stable records and owner-only deactivate controls", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/id="itemId"/);
 assert.match(admin,/data-edit-catalog=/);
 assert.match(admin,/data-catalog-state=/);
 assert.match(admin,/async function toggleCatalogProduct\(id\)/);
 assert.match(admin,/is_active:!p\.is_active/);
 assert.match(admin,/ستظل بياناته وروابطه التاريخية محفوظة/);
 assert.doesNotMatch(admin,/from\('count_catalog_products'\)\.delete/);
});

test("Admin roles and memberships have dedicated search, usage metrics, clickable system roles and scope filters", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /id="systemRoleList"/);
  assert.match(admin, /id="tab-roles"/);
  assert.match(admin, /id="customRoleSearch"/);
  assert.match(admin, /const roleClientId=state\.platformOwner\?state\.roleClientId:\(state\.clientId\|\|state\.project\?\.client_id\|\|null\)/);
  assert.match(admin, /eq\(\x27client_id\x27,roleClientId\)/);
  assert.match(admin, /payload=\{client_id:roleClientId/);
  assert.match(admin, /data-clone-custom-role=/);
  assert.match(admin, /data-edit-system-role=/);
  assert.match(admin, /openRoleEditor\(role,'system'\)/);
  assert.match(admin, /لا يمكن حذف الدور لأنه مسند إلى حساب أو عضوية/);
  assert.match(admin, /accountUsage/);
  assert.match(admin, /data-default-role/);
  assert.match(admin, /data-manage-action="save-default-role"/);
  for (const id of ["memberTotalCount", "memberActiveCount", "memberPausedCount", "memberProjectFilter", "memberStatusFilter"]) {
    assert.ok(admin.includes('id="' + id + '"'), "Missing membership management element: " + id);
  }
});

test("Platform owner-only client administration, licensing and audit remain hidden as complete navigation surfaces", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /<section id="tab-clients" class="section" data-owner-only>/);
  assert.match(admin, /<section id="tab-license" class="section" data-owner-only>/);
  assert.match(admin, /data-tab="clients"[^>]*data-owner-only/);
  assert.match(admin, /data-subtab="license"[^>]*data-owner-only/);
  assert.ok(admin.includes("قائمة عناوين البريد") && admin.includes("ولا تُستخدم لمنح صلاحية دخول أو مالك"));
});


test("Operations no longer renders or fetches the retired Owner global ledger; Preview is the replacement", () => {
 const admin=read("countflow-admin.html");
 const operationsStart=admin.indexOf('<section id="tab-operations"');
 const previewStart=admin.indexOf('<section id="tab-operation-preview"');
 assert.ok(operationsStart>=0&&previewStart>operationsStart);
 const operations=admin.slice(operationsStart,previewStart);
 assert.doesNotMatch(operations,/ownerOperationsTools|ownerCockpit/);
 assert.doesNotMatch(admin,/ownerOperationsTools|loadOwnerCockpit|count_session_heatmap/);
 assert.match(admin,/id="tab-operation-preview"/);assert.match(admin,/id="operationPreviewTable"/);
 assert.match(admin,/data-owner-only[^>]*>إغلاق الجلسة نهائياً/);
 assert.match(admin,/count_operation_live_variance/);
});


test("Admin keeps the task register and project-scoped product data distinct inside one unified product navigation", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /إدارة العمليات/);
  assert.match(admin, /جلسات الجرد داخل ملف التكليف المحدد/);
  assert.match(admin, /دليل الأصناف/);
  assert.match(admin, /أصناف ملف التكليف/);
  assert.match(admin, /id="sideToggle"/);
  assert.equal((admin.match(/data-tab="products"/g)||[]).length,1);
  assert.doesNotMatch(admin,/data-tab="catalog"/);
  assert.doesNotMatch(admin,/<section id="tab-catalog"/);
  assert.equal((admin.match(/<section id="tab-products"/g)||[]).length,1);
  assert.match(admin,/id="catalogWorkspaceSelector"/);
  assert.match(admin,/<details id="catalogWorkspaceSelector" class="cf-catalog-tools cf-catalog-search-manager"/);
  assert.match(admin,/id="catalogClientScope"/);
  assert.match(admin,/id="catalogMode"/);
  const searchManagerStart=admin.indexOf('<details id="catalogWorkspaceSelector"');
  const searchManagerEnd=admin.indexOf('</details>',searchManagerStart);
  assert.ok(searchManagerStart>=0&&searchManagerEnd>searchManagerStart,"Search controls must share one disclosure panel");
  const searchManager=admin.slice(searchManagerStart,searchManagerEnd);
  for(const filterId of ["catalogClientScope","catalogMode","catalogCategoryFilter","catalogStatusFilter"]) {
    assert.ok(searchManager.includes('id="'+filterId+'"'),"Filter is outside search management: "+filterId);
  }
  assert.match(searchManager,/إدارة البحث والتصفية/);
  assert.match(searchManager,/<option value="">بدون تحديد مؤسسة<\/option>/);
  assert.doesNotMatch(searchManager,/<option value="">غير مرتبط بمؤسسة<\/option>/);
  assert.match(admin,/function syncCatalogScopeControls\(\)/);
  assert.match(admin,/select\.disabled=projectMode/);
  assert.doesNotMatch(admin,/data-catalog-view=/);
  assert.doesNotMatch(admin,/id="catalogClientView"/);
  assert.match(admin,/id="projectProductsView"/);
  assert.match(admin,/id="projectProductsContent"/);
  assert.match(admin,/function switchCatalogView\(view\)/);
  assert.match(admin,/openUnifiedCatalogItem\(product\)/);
  assert.match(admin,/in\('catalog_product_id',productIds\)/);
});


test("Items editor removes the duplicate existing-item lookup while preserving server-side identity resolution", () => {
  const admin = read("countflow-admin.html");
  for (const obsolete of ['itemLookupInput', 'itemLookupButton', 'itemLookupResults', 'cf-catalog-lookup', 'searchExistingItems', 'searchGlobalCatalogBeforeManualAdd']) {
    assert.ok(!admin.includes(obsolete), "Obsolete editor lookup remains: " + obsolete);
  }
  assert.match(admin, /async function resolveItemIdentity\(/);
  assert.match(admin, /resolveItemIdentity\(barcode\|\|clientBarcode/);
  assert.match(admin, /rpc\('count_upsert_item_unified'/);
  assert.match(admin, /if\(resolution\.status==='CONFLICT'\)/);
  assert.match(admin, /data\?\.status==='CONFLICT'/);
  assert.match(admin, /data\?\.status!=='SAVED'/);
  assert.match(admin, /بحث بالاسم أو كود الصنف أو الباركود/);
});


test("Items identity conflicts show operator guidance without internal record IDs or technical match types", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf("async function showItemIdentityConflict()");
 const end=admin.indexOf("async function openItemEditor(",start);
 assert.ok(start>=0&&end>start,"identity conflict guidance function");
 const conflict=admin.slice(start,end);
 assert.match(conflict,/لم يتم الحفظ لتجنب إنشاء نسخة أو تعديل سجل غير محدد/);
 assert.match(conflict,/ارجع إلى قائمة الأصناف وابحث بالباركود أو كود الصنف/);
 assert.match(conflict,/Swal\.fire\(\{icon:'warning',[\s\S]*?text:message/);
 for(const technical of ["row.catalog_product_id","row.project_product_id","row.kind","<code>","catalog_product_id||"]) {
  assert.ok(!conflict.includes(technical),"Technical identity detail is exposed to the user: "+technical);
 }
});

test("Admin script declarations remain syntactically unique after UI refactors", () => {
  const admin = read("countflow-admin.html");
  assert.doesNotMatch(admin, /function\s+([A-Za-z_$][\w$]*)\s*\([^)]*\)\s*function\s+\1/);
  assert.doesNotMatch(admin, /async\s+function\s+([A-Za-z_$][\w$]*)\s*\([^)]*\)\s*async\s+function\s+\1/);
});

test("Admin member role reassignment requires the database team-management permission and protects the last supervisor", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /async function loadProjectWorkflowPermissions\(expectedRequestToken=null\)/);
  assert.match(admin, /db\.rpc\('count_my_project_workflow_permissions'\)/);
  assert.match(admin, /state\.memberManageProjects=new Set\(projects\.filter\(project=>hasProjectPermission\(project\.id,'team\.manage'\)\)/);
  assert.match(admin, /data-manage-action="save-member-role"/);
  assert.match(admin, /async function saveMemberRole\(memberId,roleId\)/);
  assert.match(admin, /state\.memberManageProjects\?\.has\(member\.project_id\)/);
  assert.match(admin, /rpc\('count_update_project_member_role'/);
  assert.doesNotMatch(admin, /role==='supervisor'/);
  const provision = read("functions/counting-provision-member/index.ts");
  assert.match(provision, /LAST_ACTIVE_PROJECT_SUPERVISOR/);
  assert.match(admin, /لا يمكن تغيير دور حسابك الحالي/);
});


test("Platform owner custom-role scope is explicitly selected and client administrators remain client-bound", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /id="roleClientScope"/);
  assert.match(admin, /state\.platformOwner\?state\.roleClientId:\(state\.clientId\|\|state\.project\?\.client_id\|\|null\)/);
  assert.match(admin, /roleClientScope'\)\?\.addEventListener\('change'/);
  assert.match(admin, /state\.roleClientId=clientId/);
  assert.match(admin, /if\(!client\)\{await loadRoleCatalog\(\);if\(\$\('roleClientScope'\)\)\$\('roleClientScope'\)\.value=clientId;await loadCatalog\(\);\}/);
  assert.match(admin, /client_id:roleClientId\|\|null/);
  assert.match(admin, /roleClientScope.*عام — لجميع العملاء والتكليفات/s);
  assert.match(admin, /الدور عام ومستقل عن أي عميل أو تكليف/);
});

 
test("Admin project bootstrap selects only authenticated-readable project columns", () => {
  const admin = read("countflow-admin.html");
  const queryLine = admin.split(String.fromCharCode(10)).find(line =>
    line.includes("db.from('count_projects').select(")
  );
  assert.ok(queryLine, "Admin must have an explicit count_projects projection");
  const selectStart = queryLine.indexOf(".select('") + ".select('".length;
  const selectEnd = queryLine.indexOf("')", selectStart);
  assert.ok(selectEnd > selectStart, "project query must use an explicit select list");
  const projection = queryLine.slice(selectStart, selectEnd);
  assert.equal(projection, "id,client_id,name,code,status,created_at,updated_at");
  assert.equal(projection.includes("created_by"), false);
  assert.equal(projection.includes("*"), false);
});

test("Admin overview calculates weighted monthly coverage and excludes zero denominators", () => {
 const admin=read("countflow-admin.html");assert.match(admin,/db\.from\('count_operation_overview'\)/);assert.match(admin,/const measurableRows=monthRows\.filter\(item=>denominator\(item\)>0\)/);assert.match(admin,/coverageDenominator>0\?coverageNumerator\/coverageDenominator\*100:null/);assert.match(admin,/operation_created_at/);assert.doesNotMatch(admin,/overviewStatusChart|overviewPerformanceChart|overviewRecentActivity/);
});
test("Overview team counts fail closed when RLS team-read scope is incomplete", () => {
 const admin=read("countflow-admin.html");
 const loaderStart=admin.indexOf("async function loadGlobalOperations()");
 const loaderEnd=admin.indexOf("function isOverviewQaProject",loaderStart);
 const loader=admin.slice(loaderStart,loaderEnd);
 assert.match(loader,/const hasWorkflowPermission=projectId=>\{[\s\S]*?return access\.teamRead===true\|\|access\.teamManage===true\|\|access\.controlRead===true;[\s\S]*?const teamProjectIds=platformOwner\?ids:ids\.filter\(hasWorkflowPermission\)/);
 assert.match(loader,/const memberProjectIds=projectRoleMode\?teamProjectIds:ids/);
 assert.match(loader,/teamRosterScopeReady=teamProjectIds\.length===ids\.length/);
 assert.match(loader,/teamScopeProjectIds=teamProjectIds/);
 assert.match(loader,/const sessionIds=sessions\.filter\(session=>teamProjectIds\.includes\(session\.project_id\)\)\.map\(session=>session\.id\)/);
 const modelStart=admin.indexOf("function getOverviewAssignmentModel()");
 const renderStart=admin.indexOf("function renderAdminOverview()",modelStart);
 const model=admin.slice(modelStart,renderStart);
 assert.match(model,/teamScopeProjectIds:state\.teamScopeProjectIds\|\|\[\]/);
 const modalStart=admin.indexOf("function renderOverviewTeamDetails()",renderStart);
 const render=admin.slice(renderStart,modalStart);
 assert.match(render,/state\.teamOverviewReady===true&&state\.teamRosterScopeReady===true/);
 assert.match(render,/تعذر التحقق من بيانات الفريق ضمن صلاحيات القراءة الحالية/);
 assert.match(render,/overviewTeamDetails'\)\.disabled=true/);
 const modalEnd=admin.indexOf("function renderGlobalOperations()",modalStart);
 const detail=admin.slice(modalStart,modalEnd);
 assert.match(detail,/state\.teamOverviewReady!==true\|\|state\.teamRosterScopeReady!==true\|\|!model/);
 assert.match(detail,/تعذر التحقق من بيانات الفريق ضمن الصلاحيات الحالية/);
 assert.doesNotMatch(detail,/loadGlobalRows\(|count_session_teams|count_session_team_members|db\.from\(/);
});
test("Admin Overview re-evaluates assignment eligibility after role permissions are loaded", () => {
 const admin=read("countflow-admin.html");
 const loaderStart=admin.indexOf("async function loadRoleCatalog()");
 const loaderEnd=admin.indexOf("function rolePermissionGroupLabel",loaderStart);
 assert.ok(loaderStart>=0&&loaderEnd>loaderStart);
 const loader=admin.slice(loaderStart,loaderEnd);
 assert.match(loader,/state\.roles=\[\.\.\.\(systemResult\.data\|\|\[\]\)/);
 assert.match(loader,/state\.permissions=permissionResult\.data\|\|\[\]/);
 assert.match(loader,/state\.rolePermissions=new Map\(\)/);
 assert.match(loader,/renderMembers\(\);if\(state\.teamOverviewReady===true\)renderAdminOverview\(\)/);
 assert.match(loader,/renderMembers\(\);if\(state\.teamOverviewReady===true\)renderAdminOverview\(\);return/);
});
 
test("Team Now uses global active people, active assignments and standalone accounts", () => {
 const admin=read("countflow-admin.html");
 const eligibilityStart=admin.indexOf("function overviewCountEligibility(member)");
 const modelStart=admin.indexOf("function getOverviewAssignmentModel()",eligibilityStart);
 const renderStart=admin.indexOf("function renderAdminOverview()",modelStart);
 assert.ok(eligibilityStart>=0&&modelStart>eligibilityStart&&renderStart>modelStart);
 const helpers=admin.slice(eligibilityStart,modelStart);
 const model=admin.slice(modelStart,renderStart);
 const qaHelper="function isOverviewQaProject(record){\n  const hasMarker=value=>/^QA(?:[_\\s-]|P\\d|$)/i.test(String(value||'').trim());\n  const code=record?.code??record?.project_code,name=record?.name??record?.project_name;\n  return hasMarker(code)&&hasMarker(name);\n}";
 const state={
  platformOwner:true,accountDirectoryReady:true,user:{id:"owner"},
  projects:[{id:"p",name:"Business Project",code:"CF-01"},{id:"qa",name:"QA_D2F2 Project",code:"QA_D2F2_01"}],
  allMembers:[
   {id:"m-available",user_id:"u-available",project_id:"p",status:"active",role:"counter",role_id:"counter"},
   {id:"m-running",user_id:"u-running",project_id:"p",status:"active",role:"counter",role_id:"counter"},
   {id:"m-paused",user_id:"u-paused",project_id:"p",status:"paused",role:"counter",role_id:"counter"},
   {id:"m-removed",user_id:"u-removed",project_id:"p",status:"removed",role:"counter",role_id:"counter"},
   {id:"m-qa",user_id:"u-qa",project_id:"qa",status:"active",role:"counter",role_id:"counter"}
  ],
  allAccounts:[
   {user_id:"u-available",status:"active",project_assignments:[{project_id:"p",membership_status:"active"}]},
   {user_id:"u-running",status:"active",project_assignments:[{project_id:"p",membership_status:"active"}]},
   {user_id:"u-paused",status:"active",project_assignments:[{project_id:"p",membership_status:"paused"}]},
   {user_id:"u-removed",status:"active",project_assignments:[{project_id:"p",membership_status:"removed"}]},
   {user_id:"u-standalone",status:"active",project_assignments:[]},
   {user_id:"u-qa",status:"active",project_assignments:[{project_id:"qa",membership_status:"active"}]}
  ],
  roles:[{id:"counter",role_key:"counter",scope:"project",client_id:null,is_active:true}],
  permissions:[{code:"count.entry.create"}],
  rolePermissions:new Map([["counter",new Set(["count.entry.create"])]]),
  allSessions:[{id:"s",project_id:"p",status:"active"}],
  allAssignments:[{id:"a",project_id:"p",session_id:"s",member_id:"m-running",status:"assigned"}],
  allTeams:[],allTeamMembers:[],teamScopeProjectIds:["p"]
 };
 const code=qaHelper+"\n"+helpers+"\n"+model+"\n"+ "getOverviewAssignmentModel().counts";
 const counts=vm.runInNewContext(code,{state,Map,Set,Number,Object,String,Array,Boolean,Math});
 assert.equal(counts.active,4);
 assert.equal(counts.eligible,4);
 assert.equal(counts.running,1);
 assert.equal(counts.unassigned,3);
 assert.equal(counts.paused,1);
});

test("Team Now role buckets classify counters, supervisors and auditors without changing global totals", () => {
 const admin=read("countflow-admin.html");
 const eligibilityStart=admin.indexOf("function overviewCountEligibility(member)");
 const modelStart=admin.indexOf("function getOverviewAssignmentModel()",eligibilityStart);
 const renderStart=admin.indexOf("function renderAdminOverview()",modelStart);
 const helpers=admin.slice(eligibilityStart,modelStart);
 const model=admin.slice(modelStart,renderStart);
 const qaHelper="function isOverviewQaProject(record){\n  const hasMarker=value=>/^QA(?:[_\\s-]|P\\d|$)/i.test(String(value||'').trim());\n  const code=record?.code??record?.project_code,name=record?.name??record?.project_name;\n  return hasMarker(code)&&hasMarker(name);\n}";
 const state={
  platformOwner:true,accountDirectoryReady:false,user:{id:"owner"},
  projects:[{id:"p",name:"Team Role Fixture",code:"CF-TEAM-ROLE"}],
  allMembers:[
   {id:"m-counter-available",user_id:"u-counter-available",project_id:"p",status:"active",role:"counter",role_id:"counter",application_permissions:["app.counter.access"]},
   {id:"m-counter-running",user_id:"u-counter-running",project_id:"p",status:"active",role:"counter",role_id:"counter",application_permissions:["app.counter.access"]},
   {id:"m-supervisor",user_id:"u-supervisor",project_id:"p",status:"active",role:"supervisor",role_id:"supervisor",application_permissions:["app.supervisor.access"]},
   {id:"m-auditor",user_id:"u-auditor",project_id:"p",status:"active",role:"auditor",role_id:"auditor",application_permissions:["app.monitoring.access"]}
  ],
  allAccounts:[],
  roles:[
   {id:"counter",role_key:"counter",scope:"project",client_id:null,is_active:true},
   {id:"supervisor",role_key:"supervisor",scope:"project",client_id:null,is_active:true},
   {id:"auditor",role_key:"auditor",scope:"project",client_id:null,is_active:true}
  ],
  permissions:[],rolePermissions:new Map(),
  allSessions:[{id:"s",project_id:"p",status:"active"}],
  allAssignments:[{id:"a",project_id:"p",session_id:"s",member_id:"m-counter-running",status:"assigned"}],
  allTeams:[],allTeamMembers:[],teamScopeProjectIds:["p"]
 };
 const code=qaHelper+"\n"+helpers+"\n"+model+"\ngetOverviewAssignmentModel().counts";
 const counts=vm.runInNewContext(code,{state,Map,Set,Number,Object,String,Array,Boolean,Math});
 assert.equal(counts.active,4);
 assert.equal(counts.running,1);
 assert.equal(counts.unassigned,3);
 assert.equal(JSON.stringify(counts.byRole),JSON.stringify({
  counters:{running:1,unassigned:1},
  supervisors:{running:0,unassigned:1},
  auditors:{running:0,unassigned:1}
 }));
});
test("Admin Overview uses database-verified assignment states, not employee presence or availability", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/function overviewCountEligibility\(member\)/);
 assert.match(admin,/grants\.has\('count\.entry\.create'\)/);
 assert.match(admin,/function overviewAssignmentBucket\(assignment,session\)/);
 assert.match(admin,/assignment\.status==='done'\)return 'done'/);
 assert.match(admin,/assignment\.status==='paused'\|\|session\.status==='paused'\)return 'paused'/);
 assert.match(admin,/session\.status==='planned'\)return 'planned'/);
 assert.match(admin,/session\.status==='review'\)return 'review'/);
 assert.match(admin,/session\.status==='active'&&\['assigned','active'\]\.includes\(assignment\.status\)/);
 assert.match(admin,/nextAssignments\.push\(\.\.\.page\)/);
 assert.match(admin,/state\.allAssignments=nextAssignments/);
 const modelStart=admin.indexOf("function getOverviewAssignmentModel()");
 const renderStart=admin.indexOf("function renderAdminOverview()",modelStart);
 const modalStart=admin.indexOf("function renderOverviewTeamDetails()",renderStart);
 const renderer=admin.slice(modelStart,renderStart);
 const summary=admin.slice(renderStart,modalStart);
 const detailEnd=admin.indexOf("function renderGlobalOperations()",modalStart);
 const detail=admin.slice(modalStart,detailEnd);
 assert.doesNotMatch(renderer,/last_seen_at/);
 assert.match(summary,/fmt\(x\.running\)\+' يعملون'/);
 assert.match(summary,/fmt\(x\.unassigned\)\+' متاحون'/);
 assert.match(summary,/if\(x\.paused>0\)teamLine\.push\(fmt\(x\.paused\)\+' متوقف'\)/);
 assert.match(renderer,/const rolePeople=/);
 assert.match(renderer,/const byRole=\{/);
 assert.match(summary,/fmt\(x\.running\)\+' يعملون'/);
 assert.match(summary,/fmt\(x\.unassigned\)\+' متاحون'/);
 assert.match(detail,/const counts=model\.counts\|\|\{\},byRole=counts\.byRole\|\|\{\}/);
 assert.match(detail,/\['عدادات',byRole\.counters\|\|\{\}\]/);
 assert.match(detail,/\['مشرفون',byRole\.supervisors\|\|\{\}\]/);
 assert.match(detail,/\['مراقبون',byRole\.auditors\|\|\{\}\]/);
 assert.match(detail,/pausedMarkup=Number\(counts\.paused\)>0\?/);
 assert.match(detail,/cf-overview-team-breakdown/);
 assert.doesNotMatch(detail,/أخرى|بلا إسناد/);
 assert.doesNotMatch(summary,/last_seen_at|آخر ظهور|الحضور الميداني/);
});
test("Admin overview leaves coverage unavailable when denominator is zero", () => {
 const admin=read("countflow-admin.html");assert.match(admin,/denominator\(item\)>0\?number\(item\.counted_products\)\/denominator\(item\)\*100:null/);assert.match(admin,/coverageDenominator>0\?coverageNumerator\/coverageDenominator\*100:null/);
});
test("Admin overview has only four metrics, team line, and attention list", () => {
 const admin=read("countflow-admin.html");const start=admin.indexOf('<section id="tab-overview"'),end=admin.indexOf('<section id="tab-clients"',start);assert.ok(start>=0&&end>start);
 const overview=admin.slice(start,end);for(const id of ["overviewMonth","overviewNewOperation","overviewCompletedCount","overviewActiveCount","overviewAttentionCount","overviewCoverageCount","overviewTeamLine","overviewAttentionList"])assert.ok(overview.includes('id="'+id+'"'),"Missing element "+id);
 for(const removed of ["overviewProjectFilter","overviewStatusFilter","overviewFrom","overviewTo","overviewAdvancedFilters","overviewMoreDetails","overviewStatusChart","overviewRecentActivity","overviewPerformanceChart","projectSummary","recentSessions"])assert.ok(!overview.includes(removed),"Removed element remains "+removed);
 for(const label of ["نظرة عامة","هذا الشهر","الشهر السابق","منتهية","جارية","تحتاج انتباه","تغطية","تحتاج انتباهك","عرض الكل","+ مهمة جديدة"])assert.ok(overview.includes(label),"Missing exact label "+label);
 assert.match(admin,/cf-overview-kpis/);assert.match(admin,/@media\(max-width:520px\)\{\.cf-overview-toolbar/);assert.match(admin,/data-overview-open-operation/);
});

test("Admin overview launch action opens the existing operation-create workflow and Realtime subscribes to count entries", () => {
 const admin=read("countflow-admin.html");assert.match(admin,/overviewNewOperation'\)\.onclick=\(\)=>\{state\.operationOverviewSessionIds=null;activateTab\('operations'\);renderGlobalOperations\(\);openOperationCreateModal\(\);\}/);assert.match(admin,/'count_sessions','count_members','count_entries'/);assert.match(admin,/reconcileMs:30000/);assert.match(admin,/state\.overviewRealtimeStatus=status/);
});

test("Overview global team and assignment pagination has deterministic primary-key ordering", () => {
 const admin=read("countflow-admin.html");
 const globalLoader=admin.slice(admin.indexOf("async function loadGlobalRows"),admin.indexOf("async function loadGlobalOperations"));
 assert.match(globalLoader,/\.order\(orderColumn,\{ascending:false\}\)\.order\('id',\{ascending:true\}\)\.range\(offset,offset\+pageSize-1\)/);
 assert.match(admin,/from\('count_assignments'\)\.select\('id,session_id,member_id,location_id,status,project_id'\)\.in\('session_id',chunk\)\.order\('id',\{ascending:true\}\)\.range\(offset,offset\+999\)/);
});
 
test("Team Now modal uses the loaded assignment snapshot while operation-team and Realtime readers remain separate", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/overviewMonth'\)\.addEventListener\('change',renderAdminOverview\)/);
 assert.match(admin,/state\.operationOverviewSessionIds=new Set\(rows\.map\(item=>item\.session_id\)/);
 assert.match(admin,/state\.operationOverviewSessionIds&&!state\.operationOverviewSessionIds\.has\(x\.id\)/);
 assert.match(admin,/loadGlobalRows\('count_teams'/);
 assert.match(admin,/loadGlobalRows\('count_team_members'/);
 assert.match(admin,/db\.from\('count_session_teams'\)/);
 assert.match(admin,/db\.from\('count_session_team_members'\)/);
 assert.match(admin,/count_session_teams','count_session_team_members/);
 const modalStart=admin.indexOf("function renderOverviewTeamDetails()");
 const modalEnd=admin.indexOf("function renderGlobalOperations()",modalStart);
 assert.ok(modalStart>=0&&modalEnd>modalStart,"Team Now modal renderer must exist.");
 const modal=admin.slice(modalStart,modalEnd);
 assert.match(modal,/state\.overviewTeamModel\|\|getOverviewAssignmentModel\(\)/);
 assert.doesNotMatch(modal,/count_session_teams|count_session_team_members|loadGlobalRows\(|db\.from\(/);
 assert.match(modal,/class="cf-overview-team-breakdown"/);
 assert.match(admin,/id="overviewTeamDetailsModal"/);
 assert.match(admin,/overviewTeamDetails'\)\.onclick=\(\)=>/);
 assert.doesNotMatch(admin,/overviewTeamDetails'\)\.onclick=async/);
 assert.doesNotMatch(admin,/overviewTeamDetails'\)\.onclick=\(\)=>activateTab\('members'\)/);
 assert.match(admin,/overviewShowAllAttention'\)\.onclick=\(\)=>openOperationsForRows\(visibleAttention\)/);
});
test("Unified item editor stores base and alternative units while preserving barcode text", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/id="itemUnitsEditor"/);
 assert.match(admin,/readItemUnits\(baseUnit(?:,barcode)?\)/);
 assert.match(admin,/base_unit:baseUnit,category:/);
 assert.match(admin,/id="itemBarcode" required inputmode="text"/);
 assert.match(admin,/data-item-unit-barcode/);
 assert.match(admin,/data-item-unit-factor/);
 assert.match(admin,/data-sort-catalog="canonical_sku"/);
 assert.match(admin,/id="catalogCategoryFilter"/);
});

test("Institution-specific item identity is limited to the three approved local fields", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/id="catalogClientScope"/);
 assert.match(admin,/id="itemClientFields"/);
 assert.match(admin,/id="itemClientSku"/);assert.match(admin,/id="itemClientBarcode"/);assert.match(admin,/id="itemClientName"/);
 assert.match(admin,/p_client_id:clientId/);
 assert.match(admin,/count_client_products/);
 assert.doesNotMatch(admin,/itemClientUnits|itemClientBaseUnit|itemClientImage/);
});

test("CountFlow presents global and institution fields together while preserving independent project records", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/id="catalogGlobalView"/);
 assert.doesNotMatch(admin,/id="catalogClientView"/);
 assert.match(admin,/id="tab-products"/);
 assert.match(admin,/أصناف ملف التكليف/);
 assert.match(admin,/from\('count_catalog_products'\)/);
 assert.match(admin,/from\('count_client_products'\)/);
 assert.match(admin,/from\('count_products'\)/);
 assert.match(admin,/is_active:!p\.is_active/);
 assert.doesNotMatch(admin,/from\('count_catalog_products'\)\.delete/);
 assert.doesNotMatch(admin,/from\('count_client_products'\)\.delete/);
});

test("Institution fields are part of the unified item editor and atomic save RPC", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/id="itemClientFields"/);
 assert.match(admin,/data-edit-client-map=/);
 assert.match(admin,/async function openItemEditor\(/);
 assert.match(admin,/async function saveItemFromEditor\(/);
 assert.match(admin,/count_upsert_item_unified/);
 assert.match(admin,/client:\s*clientId\?/);
 assert.match(admin,/p_payload:payload/);
});

test("Admin client directory uses searchable server-side pagination, status filtering and stable sorting", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/id="clientSearch"/);
 assert.match(admin,/id="clientStatusFilter"/);
 assert.match(admin,/id="clientPagination"/);
 assert.match(admin,/clientDirectoryPageSize:25/);
 assert.match(admin,/\.range\(\(page-1\)\*size,page\*size-1\)/);
 assert.match(admin,/state\.clientSortAsc/);
 assert.match(admin,/managerClientIds\.join\(','\)/);
 assert.doesNotMatch(admin,/clientForm/);
 assert.doesNotMatch(admin,/clientAdminForm/);
 assert.doesNotMatch(admin,/clientAdminTarget/);
});

test("Admin client directory reads the complete client contact schema and client-scoped manager memberships", () => {
 const admin=read("countflow-admin.html");
 for(const field of ["contact_name","contact_email","contact_phone","default_timezone","default_currency"]) assert.ok(admin.includes(field));
 assert.match(admin,/from\('count_client_members'\)\.select\('id,client_id,user_id,role_id,display_name,username,status,created_at,count_roles!inner\(role_key,name,scope\)'\)/);
 assert.match(admin,/\.in\('client_id',clientIds\)/);
 assert.match(admin,/\.eq\('count_roles\.role_key','client_admin'\)/);
 assert.match(admin,/\.eq\('count_roles\.scope','client'\)/);
});

test("Client codes are generated sequentially, read-only in the modal and collision-safe on concurrent creation", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/async function generateNextClientCode\(\)/);
 assert.match(admin,/from\('count_clients'\)\.select\('code'\)/);
 assert.match(admin,/\.range\(offset,offset\+size-1\)/);
 assert.match(admin,/CLIENT-/);
 assert.match(admin,/padStart\(6,'0'\)/);
 assert.match(admin,/function isClientCodeUniqueConflict\(error\)/);
 assert.match(admin,/isClientCodeUniqueConflict\(result\.error\)/);
 assert.match(admin,/\$\(\x27cfClientCode\x27\)\.value=code/);
 assert.match(admin,/attempt<5/);
 assert.match(admin,/id="cfClientCode" readonly required maxlength="40"/);
 assert.match(admin,/CLIENT CODE INVARIANT: system-generated sequential read-only code/);
 assert.doesNotMatch(admin,/يولّد النظام الكود التسلسلي التالي تلقائياً/);
 assert.doesNotMatch(admin,/cfClientCode" required maxlength="40" pattern=/);
 assert.doesNotMatch(admin,/from\('count_clients'\)\.delete/);
});
test("Admin simplified role and item editors keep operational controls but omit instructional copy", () => {
 const admin=read("countflow-admin.html");
 assert.ok(admin.includes('id="roleSearch"'));
 assert.ok(admin.includes('id="rolePermissionApps"'));
 assert.ok(admin.includes('id="rolePermissionGranted"'));
 assert.ok(admin.includes('id="rolePermissionAvailable"'));
 assert.ok(admin.includes("UNIT INVARIANT: factor_to_base is the count of base units"));
 assert.ok(admin.includes("CLIENT CODE INVARIANT: system-generated sequential read-only code"));
 for(const instructional of [
  "اضغط على أي سطر لفتح محرر الصلاحيات",
  "حدد التطبيقات التي يستطيع مستخدمو هذا الدور الدخول إليها",
  "إلغاء علامة الصح يسحب الصلاحية من الدور",
  "ضع علامة الصح لمنح الصلاحية لهذا الدور",
  "المعامل هو عدد وحدات الأساس داخل الوحدة البديلة",
  "الكود معرّف ثابت لا يتغير بعد إنشاء العميل",
  "يولّد النظام الكود التسلسلي التالي تلقائياً",
  "غيّر عبارة البحث أو حالة العميل، أو أنشئ عميلاً جديداً",
 ]) assert.ok(!admin.includes(instructional),"Rendered Admin copy must not contain routine helper: "+instructional);
 assert.ok(admin.includes('class="hint sr-only"') && admin.includes("memberCreateProjectHelp"));
 assert.ok(admin.includes("ولا تُستخدم لمنح صلاحية دخول أو مالك"));
 assert.ok(admin.includes("إنشاء العملية لا يسجل كميات ولا ينشئ حركة مخزون"));
});

test("Client create and edit modal preserves immutable identity and updates only existing CountFlow columns", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/async function openClientModal\(client=null\)/);
 assert.match(admin,/function saveClientModal\(event,client\)/);
 assert.match(admin,/payload=\{name,industry:/);
 assert.match(admin,/db\.from\('count_clients'\)\.update\(payload\)\.eq\('id',client\.id\)/);
 assert.match(admin,/code=client\?\.code/);
 assert.match(admin,/payload\.status='active';payload\.created_by=state\.user\.id/);
});

test("Client create and update actions are recorded in the client audit log without swallowing audit failures", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/async function writeClientAudit\(clientId,action,entityType,entityId,details=\{\}\)/);
 assert.match(admin,/from\('count_client_audit_log'\)\.insert/);
 assert.match(admin,/client\?'client\.updated':'client\.created'/);
 assert.match(admin,/if\(auditError\)notify\('تم حفظ العميل، لكن تعذر تسجيل حدث التدقيق/);
});

test("Client manager management uses the existing provisioning Edge action and never exposes cross-client membership rows", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/action:'create_client_admin',client_id:clientId,email,password,display_name:displayName,username/);
 assert.match(admin,/async function openClientManagers\(clientId\)/);
 assert.match(admin,/clientDirectoryManagers\.filter\(m=>m\.client_id===clientId\)/);
 assert.match(admin,/membership_reused/);
 assert.match(admin,/account_reused/);
});

test("Client manager profile editing is scoped by both member and client identifiers", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/from\('count_client_members'\)\.update\(\{display_name:displayName,username\}\)\.eq\('id',manager\.id\)\.eq\('client_id',clientId\)/);
 assert.match(admin,/client_manager\.updated/);
});

test("Client manager suspension is reversible and never physically deletes an Auth membership", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/async function toggleClientManagerStatus\(client,manager\)/);
 assert.match(admin,/const next=manager\.status==='active'\?'paused':'active'/);
 assert.match(admin,/from\('count_client_members'\)\.update\(\{status:next\}\)\.eq\('id',manager\.id\)\.eq\('client_id',client\.id\)/);
 assert.match(admin,/client_manager\.paused/);
 assert.match(admin,/client_manager\.reactivated/);
 assert.doesNotMatch(admin,/from\('count_client_members'\)\.delete/);
});

test("Client manager password reset delegates to the existing authenticated Edge Function action", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/action:'reset_password',member_type:'client',client_id:client\.id,member_id:manager\.id,new_password/);
 assert.match(admin,/كلمة المرور يجب ألا تقل عن 10 أحرف/);
});

test("Client directory summary counts are read-only and distinguish active, suspended and active managers", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/async function loadClientDirectorySummary\(\)/);
 assert.match(admin,/count:'exact',head:true/);
 assert.match(admin,/clientSummaryTotal/);
 assert.match(admin,/clientSummaryActive/);
 assert.match(admin,/clientSummarySuspended/);
 assert.match(admin,/clientSummaryManagers/);
 assert.doesNotMatch(admin,/from\('count_client_members'\)\.insert/);
});

test("Client directory responsive styles preserve mobile access to search, filters, table and pagination", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/@media\(max-width:900px\)\{\.cf-client-summary/);
 assert.match(admin,/@media\(max-width:560px\)\{\.cf-client-summary/);
 assert.match(admin,/cf-client-manager-list/);
 assert.match(admin,/cf-client-pagination/);
});


test("Client and manager status labels use customer lifecycle language instead of count-session workflow labels", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/function clientStatusLabel\(status\)/);
 assert.match(admin,/function clientStatusPill\(status\)/);
 assert.match(admin,/clientStatusPill\(client\.status\)/);
 assert.match(admin,/clientStatusPill\(m\.status\)/);
 assert.match(admin,/active:'نشط',suspended:'موقوف',archived:'مؤرشف',paused:'معلق',removed:'أزيل'/);
});


test("Account state, project membership, and client lifecycle labels remain independent", () => {
 const admin=read("countflow-admin.html");
 const memberStart=admin.indexOf("function renderMembers()");
 const memberEnd=admin.indexOf("async function saveAccountRole(",memberStart);
 assert.ok(memberStart>=0&&memberEnd>memberStart);
 const memberView=admin.slice(memberStart,memberEnd);
 assert.match(memberView,/membershipStatusPill\(x\.status\)/);
 assert.ok(memberView.includes("<th>العضوية بالمشروع</th><th>الإدارة</th>"));
 assert.ok(!memberView.includes("التطبيقات المسموحة"));
 assert.ok(!memberView.includes("accountAppLinks("));
 assert.doesNotMatch(memberView,/clientStatusPill/);
 assert.doesNotMatch(memberView,/statusPill\(x\.status\)/);
 const accountManageStart=admin.indexOf("async function openUserManageDialog");
 const accountManageEnd=admin.indexOf("async function openAccountEditDialog",accountManageStart);
 const accountManage=admin.slice(accountManageStart,accountManageEnd);
 assert.match(accountManage,/accountStatusPill\(account\.status\)/);
 assert.match(accountManage,/membershipStatusPill\(member\.status\)/);
 const clientStart=admin.indexOf("async function loadClientDirectory()");
 const clientEnd=admin.indexOf("function openClientModal",clientStart);
 assert.ok(clientStart>=0&&clientEnd>clientStart);
 assert.match(admin.slice(clientStart,clientEnd),/clientStatusPill\(client\.status\)/);
});

test("All assistants are governed by the user-first engineering protocol and preserve CountFlow product scope boundaries", () => {
 const protocol=read("USER_FIRST_ENGINEERING_PROTOCOL.md");
 const agents=read("AGENTS.md");
 for(const phrase of ["ضع نفسك مكان المستخدم","تقليل العبء الذهني","count_catalog_products","count_client_products","count_products","تعارض Unique","UNKNOWN"])assert.ok(protocol.includes(phrase), "Missing protocol principle: "+phrase);
 assert.match(agents,/USER_FIRST_ENGINEERING_PROTOCOL/);
 assert.match(agents,/CURRENT_STATE\.md/);
});


test("CountFlow product units preserve measurement class and decimal precision without turning metadata into a selectable unit", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf("const CF_UNIT_CLASSES=");
 const end=admin.indexOf("function renderCatalogUnitEditor",start);
 assert.ok(start>=0&&end>start,"Missing unit metadata helpers");
 const source=admin.slice(start,end);
 const helpers=vm.runInNewContext("(()=>{"+source+";return {inferProductUnitClass,defaultProductUnitPrecision,productUnitRows,readProductUnitMeta,withProductUnitMeta}})()");
 assert.equal(helpers.inferProductUnitClass("كجم"),"mass");
 assert.equal(helpers.inferProductUnitClass("جرام"),"mass");
 assert.equal(helpers.inferProductUnitClass("قطعة"),"count");
 assert.equal(helpers.inferProductUnitClass("لتر"),"volume");
 assert.equal(helpers.defaultProductUnitPrecision("count"),0);
 assert.equal(helpers.defaultProductUnitPrecision("mass"),3);
 const weighted=helpers.withProductUnitMeta([{name:"جرام",factor_to_base:0.001}], "mass", 3);
 assert.equal(helpers.productUnitRows(weighted).length,1);
 assert.equal(helpers.readProductUnitMeta(weighted,"كجم").unit_class,"mass");
 assert.equal(helpers.readProductUnitMeta(weighted,"كجم").decimal_precision,3);
 assert.equal(helpers.productUnitRows(weighted).some(row=>row._countflow_unit_meta),false);
 const legacy=helpers.readProductUnitMeta([{name:"كرتونة",factor_to_base:12}],"قطعة");
 assert.equal(legacy.unit_class,"count");
 assert.equal(legacy.inferred,true);
});


test("Imported product units keep the dimension class and precision metadata in the existing units JSON field", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf("function normalizeProductImportRow(");
 const end=admin.indexOf("\n }",start)+3;
 assert.ok(start>=0&&end>start);
 const source=admin.slice(start,end);
 assert.match(source,/unit_class/);
 assert.match(source,/decimal_precision/);
 assert.match(source,/withProductUnitMeta\(units,unitClass,decimalPrecision(?:,\{)/);
});


test("Counter applies product-specific decimal precision and blocks quantities with excess fractional digits", () => {
 const counter=read("countflow.html");
 assert.match(counter,/function counterProductDecimalPrecision\(product\)/);
 assert.match(counter,/function counterProductQuantityStep\(product\)/);
 assert.match(counter,/function applyCounterProductPrecision\(product\)/);
 assert.match(counter,/applyCounterProductPrecision\(product\)/);
 assert.match(counter,/الكمية تتجاوز دقة الصنف المسموح بها/);
 assert.match(counter,/هذا الصنف لا يقبل الكسور/);
 assert.match(counter,/Math\.abs\(scaled-Math\.round\(scaled\)\)>1e-7/);
});


test("Admin product unit summaries exclude precision metadata from alternate-unit counts", () => {
 const admin = read("countflow-admin.html");
 // Engagement, global catalog, and client mapping lists must count selectable UoM rows only.
 assert.ok(admin.includes("const units=productUnitRows(Array.isArray(x.units)?x.units:[]),unitSummary="));
 assert.ok(admin.includes("const units=productUnitRows(Array.isArray(p.units)?p.units:[]),m=localByProduct.get(p.id)"));
 assert.ok(admin.includes("productUnitRows(Array.isArray(p.units)?p.units:[])"));
 const start = admin.indexOf("const CF_UNIT_CLASSES=");
 const end = admin.indexOf("function renderCatalogUnitEditor", start);
 assert.ok(start >= 0 && end > start, "Missing CountFlow UoM metadata helpers");
 const helperSource = admin.slice(start, end);
 const helpers = vm.runInNewContext("(()=>{" + helperSource + ";return {productUnitRows,withProductUnitMeta}})()");
 const saved = helpers.withProductUnitMeta([{name:"case",factor_to_base:12}], "count", 0);
 assert.equal(helpers.productUnitRows(saved).length, 1);
 assert.equal(helpers.productUnitRows(saved)[0].name, "case");
 const sw = read("countflow-sw.js");
 assert.match(sw, /countflow-sw-20261227-6/);
});

test("Standalone global import is removed; institution and project import remain routed", () => {
 const admin=read("countflow-admin.html");
 for (const removed of ["globalCatalogImportTools","globalCatalogImportPreview","globalCatalogImportCommit","previewGlobalCatalogImport","commitGlobalCatalogImport","count_upsert_catalog_products_chunk","catalogOpenGlobalImport"]) assert.equal(admin.includes(removed),false);
 for (const kept of ["catalogImportOpen","itemsImportModal","function openItemsImportModal()","previewClientCatalogImport","commitClientCatalogImport","count_upsert_items_chunk","count_stage_import_rows","catalogImportIdentityKeys","reserveCatalogImportIdentities"]) assert.ok(admin.includes(kept),kept);
});

test("Unified catalogue filters preserve the PostgREST builder across async enrichment and pagination", async () => {
 const admin=read("countflow-admin.html");
 const helperStart=admin.indexOf("function applyCatalogFilters(query,filters){");
 const helperEnd=admin.indexOf("async function exportGlobalCatalogCsv(){",helperStart);
 assert.ok(helperStart>=0&&helperEnd>helperStart,"Unified filter helpers must remain extractable as a unit");
 const helperSource=admin.slice(helperStart,helperEnd);
 function makeBuilder(response){
  const calls={then:0,range:[],or:[],eq:0,ilike:0};
  const builder={
   select(){return this;},
   eq(){calls.eq++;return this;},
   ilike(){calls.ilike++;return this;},
   or(expression){calls.or.push(expression);return this;},
   order(){return this;},
   range(from,to){calls.range.push([from,to]);return this;},
   then(resolve,reject){calls.then++;return Promise.resolve(response).then(resolve,reject);}
  };
  return {builder,calls};
 }
 const catalog=makeBuilder({data:[],error:null});
 const client=makeBuilder({data:[{catalog_product_id:"product-1"}],error:null});
 const sandbox={db:{from(table){return table==="count_client_products"?client.builder:catalog.builder;}}};
 vm.runInNewContext(helperSource+"\nthis.testApplyUnifiedCatalogFilters=applyUnifiedCatalogFilters;",sandbox);
 const baseFilters={status:"active",category:"",term:"",sort:"name",ascending:true};
 const plain=await sandbox.testApplyUnifiedCatalogFilters(catalog.builder,baseFilters,null);
 assert.equal(plain.query,catalog.builder,"The helper must return the original builder inside a non-thenable wrapper");
 assert.equal(catalog.calls.then,0,"Returning the builder must not execute the catalogue request");
 plain.query.range(0,49);
 assert.deepEqual(catalog.calls.range,[[0,49]],"Pagination must still be available after async filter preparation");
 const clientFilters={...baseFilters,term:"sugar"};
 const scoped=await sandbox.testApplyUnifiedCatalogFilters(catalog.builder,clientFilters,"client-1");
 assert.equal(scoped.query,catalog.builder,"The institution search must also preserve the catalogue builder");
 assert.equal(client.calls.then,1,"Only the explicit institution-ID lookup should execute inside the helper");
 assert.deepEqual(client.calls.range,[[0,499]],"Institution identifier lookup must remain bounded");
 assert.equal(catalog.calls.then,0,"The final catalogue query must not execute before the caller awaits it");
 assert.match(catalog.calls.or.at(-1),/id\.in\.\(product-1\)/,"Institution-specific matches must be included in the final unified search");
 assert.match(admin,/const filtered=await applyUnifiedCatalogFilters\(q,f,clientId\);q=filtered\.query\.range\(offset,offset\+pageSize-1\)/,"CSV export must paginate the preserved builder");
 assert.match(admin,/const filtered=await applyUnifiedCatalogFilters\(q,filters,state\.catalogClientId\);[\s\S]{0,180}q=filtered\.query\.range\(\(page-1\)\*size,page\*size-1\)/,"Catalogue list must paginate the preserved builder");
});

test("Catalogue bootstrap failures do not discard a valid authenticated session", () => {
 const admin=read("countflow-admin.html");
 assert.equal((admin.match(/await loadCatalog\(\)\.catch\(error=>fail\('تعذر تحميل دليل الأصناف الموحد',error\)\)/g)||[]).length,2,
  "Both owner and client bootstrap paths must isolate catalogue loading failures");
 assert.match(admin,/if\(state\.user\)\{showApp\(\);fail\('تعذر تحميل بعض بيانات النظام\./,
  "A recoverable startup data failure must preserve the authenticated app shell");
 assert.ok(admin.includes('role="alert">تعذر تحميل دليل الأصناف الآن.'),"A failed catalogue request must replace the loading state with a recoverable message");
 assert.ok(admin.includes('id="catalogRefresh"'),"The catalogue retry action must remain available");
 assert.match(admin,/showLogin\(friendlyErrorMessage\(e\)\)/,
  "Only a bootstrap failure without an authenticated user should return to login");
  assert.match(admin,/if\(!projectMemberships\?\.length\)\{state\.noAssignedScope=true;state\.projectRoleMode=true;[\s\S]*?showApp\(\);return;/,
   "Active account without project membership opens a safe empty Admin workspace");
});

test("Items workspace uses one table, one editor and one Import entry point", () => {
 const admin=read("countflow-admin.html");
 for (const id of ["itemsListWorkspace","catalogWorkspaceSelector","catalogClientScope","catalogMode","catalogProductEditor","itemEditorForm","itemClientFields","itemClientSku","itemClientBarcode","itemClientName","itemsTable","itemsPagination"]) assert.ok(admin.includes('id="'+id+'"'),id);
 assert.equal((admin.match(/id="itemsTable"/g)||[]).length,1);
 assert.equal((admin.match(/id="itemsPagination"/g)||[]).length,1);
 for (const removed of ['id="catalogTable"','id="productTable"','id="productSearch"','id="productPager"','id="globalProductForm"','id="clientProductForm"','id="productForm"']) assert.equal(admin.includes(removed),false,removed);
 assert.ok(admin.includes('id="catalogImportOpen"')&&admin.includes('id="itemsImportModal"'));
 assert.ok(admin.includes("count_upsert_item_unified"));
});

test("The unified item editor is flat and derives technical metadata without technical controls", () => {
 const admin=read("countflow-admin.html");
 for (const removed of ["globalProductEditorTabs","globalProductTab-basic","globalProductTab-units","globalProductTab-advanced","globalProductPanel-advanced"]) assert.equal(admin.includes(removed),false);
 for (const id of ["itemName","itemBarcode","itemCountingMethod","itemBaseUnit","itemCategory","itemImageFile","itemUnitsEditor"]) assert.ok(admin.includes('id="'+id+'"'),id);
 for (const id of ["globalItemKind","globalBarcodeType","globalUnitPrecision","unitItemKind","unitBarcodeType","unitPrecision","clientItemKind","clientBarcodeType","clientUnitPrecision"]) assert.equal(admin.includes('id="'+id+'"'),false);
 for (const helper of ["function deriveItemMetadata(","function setItemMethod(","function renderItemBaseUnits(","function readItemUnits("]) assert.ok(admin.includes(helper),helper);
 assert.match(admin,/count_upsert_item_unified/);
});

test("Unified item images use private storage, signed preview and explicit unlink state", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf("async function saveItemFromEditor(event)");
 const end=admin.indexOf("function setItemMethod(method)",start);
 assert.ok(start>=0&&end>start);
 const save=admin.slice(start,end);
 assert.match(save,/from\('counting-product-images'\)\.upload\(uploadedPath,file/);
 assert.match(save,/catalog\/products\/.*data\.catalog_product_id/);
 assert.match(admin,/createSignedUrl\(path,3600\)/);
 assert.match(admin,/id="itemImagePreview"/);
 assert.match(save,/state\.itemImageCleared/);
 assert.match(save,/clear_image:false/);
 assert.match(save,/image_storage_path:\(file\|\|clearImage\)\?null:currentImagePath/);
 assert.match(save,/count_set_catalog_product_image/);
 assert.doesNotMatch(admin,/getPublicUrl\(/);
});

test("Item exports are paginated and list queries reject stale responses", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/async function exportGlobalCatalogCsv\(/);
 assert.match(admin,/async function exportProjectCatalogCsv\(/);
 assert.match(admin,/function downloadCatalogCsv\(/);
 assert.match(admin,/range\(offset,offset\+pageSize-1\)/);
 assert.match(admin,/state\.catalogRequestToken=\(state\.catalogRequestToken\|\|0\)\+1/);
 assert.match(admin,/state\.catalogSearchTimer=setTimeout/);
 assert.match(admin,/async function applyUnifiedCatalogFilters\(query,filters,clientId\)/);
 assert.match(admin,/client_barcode.*name_override/);
});

test("Unified item editor presents essential fields, image and alternative units on one page", () => {
 const admin=read("countflow-admin.html");
 for (const removed of ["globalProductEditorTabs","globalProductTab-basic","globalProductTab-units","globalProductTab-advanced","globalProductPanel-advanced"]) assert.equal(admin.includes(removed),false);
 const editor=admin.slice(admin.indexOf('id="catalogProductEditor"'),admin.indexOf('id="itemCameraModal"'));
 for(const id of ['id="itemName"','id="itemBarcode"','id="itemCountingMethod"','id="itemBaseUnit"','id="itemCategory"','id="itemImageFile"','id="itemUnitsEditor"'])assert.ok(editor.includes(id),id);
 assert.ok(editor.indexOf('id="itemImageFile"')>editor.indexOf('id="itemName"'));
 assert.ok(editor.indexOf('id="itemUnitsEditor"')>editor.indexOf('id="itemName"'));
});

test("Counting method offers three new classes and preserves legacy unit classes for existing rows", () => {
 const admin=read("countflow-admin.html");
 const editor=admin.slice(admin.indexOf('id="catalogProductEditor"'),admin.indexOf('id="itemCameraModal"'));
 assert.match(editor,/id="itemCountingMethod" required><option value="count">عدد<\/option><option value="mass">وزن<\/option><option value="volume">حجم<\/option>/);
 assert.match(admin,/function renderItemBaseUnits\(/);
 assert.match(admin,/state\.itemLegacyUnitClass/);
 assert.match(admin,/data-legacy="true"/);
 assert.match(admin,/if\(!name\|\|!baseUnit\)throw new Error/);
});

test("Unified item category picker preserves existing categories without adding a taxonomy table", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/id="itemCategory"/);
 assert.match(admin,/function renderItemCategories\(/);
 assert.match(admin,/getCatalogCategoryChoices\(/);
 assert.match(admin,/data-legacy="true"/);
 assert.doesNotMatch(admin,/from\('count_product_categories'\)/);
});

test("LVE-2026-11-28-ITEMS-TAB: generated internal RCN-13 uses prefix 20 and the GS1 Mod-10 check digit", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf("function cfGs1CheckDigit(");
 const end=admin.indexOf("function cfParseUnitRows(",start);
 assert.ok(start>=0&&end>start,"GS1 check-digit and barcode helpers must remain a contiguous testable unit");
 const source=admin.slice(start,end);
 const sandbox={crypto:{getRandomValues(bytes){bytes.fill(7);return bytes;}}};
 vm.runInNewContext(source+";this.generator=cfGenerateInternalBarcode;this.valid=cfIsValidGtin;this.check=cfGs1CheckDigit;this.restricted=cfIsRestrictedCirculationBarcode;this.resolve=cfResolveBarcodeType;",sandbox);
 const code=sandbox.generator();
 assert.match(code,/^20[0-9]{11}$/,"Generated local barcode must use the requested 20 prefix and be 13 digits");
 assert.equal(code.length,13);
 assert.equal(sandbox.valid(code),true,"Generated RCN-13 must have a valid GS1 Mod-10 check digit");
 assert.equal(Number(code.slice(-1)),sandbox.check(code.slice(0,12)),"The final digit must be the GS1 Mod-10 check digit");
 assert.equal(sandbox.restricted(code),true,"The UI must recognize the generated code as a restricted-circulation number");
 assert.equal(sandbox.resolve(code,"EAN13"),"EAN13","RCN-13 uses the EAN-13 carrier/type in the existing CountFlow server contract");
 assert.equal(sandbox.restricted("4006381333931"),false,"An ordinary EAN-13 must not be mislabeled as a local restricted code");
 assert.equal(sandbox.valid("2001234567894"),false,"Invalid check digits must be rejected");
});
test("Barcode entry supports camera scan, external scanner, manual entry and automatic weighted IDs", () => {
 const admin=read("countflow-admin.html"),counter=read("countflow.html");
 assert.match(admin,/id="itemCameraOpen"[^>]*aria-label="فتح كاميرا كود الصنف"><i class="fa-solid fa-camera" aria-hidden="true"><\/i><\/button>/);
 assert.doesNotMatch(admin, /يمكن مسح الرمز بالماسح الخارجي أو إدخاله يدوياً/);
 assert.match(admin, /id="itemCameraStatus" class="hint sr-only"/);
 assert.match(admin,/navigator\.mediaDevices\?\.getUserMedia/);
 assert.match(admin,/new BarcodeDetector/);
 assert.match(admin,/function generateInternalItemBarcode\(/);
 assert.match(admin,/if\(method==='mass'&&!String\(\$\('itemBarcode'\)\.value\|\|''\)\.trim\(\)\)/);
 assert.match(admin,/id="itemBarcode" required inputmode="text"/);
 assert.match(counter,/\.eq\('barcode',raw\)/);
 assert.match(counter,/\.contains\('units',\[\{barcode:raw\}\]\)/);
 assert.match(counter,/scan_code:scannedProductCode\|\|product\.barcode\|\|product\.sku/);
});

test("Barcode metadata is derived automatically without exposing technical selectors", () => {
 const admin=read("countflow-admin.html");
 assert.equal((admin.match(/id="itemBarcode"/g)||[]).length,1);
 assert.ok(admin.includes("function deriveItemMetadata("));
 assert.ok(admin.includes("function applyDerivedItemMetadata("));
 assert.ok(admin.includes("decimal_precision:defaultProductUnitPrecision(selected)"));
 assert.ok(admin.includes("NO_BARCODE"));
 for (const id of ["globalItemKind","globalBarcodeType","globalUnitPrecision","itemBarcodeType","itemPrecision"]) assert.equal(admin.includes('id="'+id+'"'),false);
});

test("Unified item editor preserves barcode, image and multi-UOM server contracts", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/function generateInternalItemBarcode\(/);
 assert.match(admin,/CFI-/);
 assert.match(admin,/function resetItemUnitsEditor\(units=\[\]\)/);
 assert.match(admin,/function readItemUnits\(/);
 assert.match(admin,/factor_to_base/);
 assert.match(admin,/data-item-unit-barcode/);
 assert.match(admin,/createSignedUrl\(product\.image_storage_path,3600\)/);
 assert.match(admin,/counting-product-images/);
 assert.match(admin,/count_upsert_item_unified/);
 assert.doesNotMatch(admin,/count_product_units|count_save_product|measure_type/);
 assert.doesNotMatch(admin,/id="item-cost"|id="item-sales"|id="item-supplier"/);
});

test("One Import button routes to institution, unlinked, or project import by current scope", () => {
 const admin=read("countflow-admin.html");
 for (const part of ['id="catalogImportOpen"','id="itemsImportModal"','clientCatalogImportContext','projectProductImportContext','id="clientCatalogImportFile"','id="productImportFile"']) assert.ok(admin.includes(part),part);
 for (const part of ["function openItemsImportModal()","previewClientCatalogImport","commitClientCatalogImport","count_upsert_items_chunk","count_stage_import_rows","function updateCatalogImportActions()"]) assert.ok(admin.includes(part),part);
 assert.match(admin,/غير مرتبط بمؤسسة/);
 assert.equal(admin.includes("globalCatalogImport"),false);
 assert.equal(admin.includes("catalogOpenGlobalImport"),false);
 assert.equal(admin.includes("catalogOpenClientImport"),false);
 assert.equal(admin.includes("count_upsert_catalog_products_chunk"),false);
});

test("LVE-790: batch client catalogue import enforces owner-only RPC and row-level reconciliation", () => {
 const migration=read("database/migrations/20261126190000_countflow_client_catalog_import_upsert_v1.sql");
 const hardening=read("database/migrations/20261126190500_countflow_client_catalog_import_upsert_row_atomicity_v2.sql");
 for(const sql of [migration,hardening]){
  assert.match(sql,/CREATE OR REPLACE FUNCTION public\.count_upsert_client_catalog_chunk\([\s\S]{0,80}p_client_id uuid,[\s\S]{0,40}p_rows jsonb/);
  assert.match(sql,/SECURITY DEFINER/);
  assert.match(sql,/SET search_path TO ''/);
  assert.match(sql,/auth\.uid\(\)/);
  assert.match(sql,/counting_private\.is_platform_owner\(\)/);
  assert.match(sql,/jsonb_array_length\(p_rows\) > 500/);
  assert.match(sql,/count_catalog_product_identifiers/);
  assert.match(sql,/count_client_products/);
  assert.match(sql,/ON CONFLICT \(client_id, catalog_product_id\) DO UPDATE/);
  assert.doesNotMatch(sql,/UPDATE public\.count_catalog_products/,"A matched global master must not be overwritten by institution import");
  assert.match(sql,/REVOKE ALL ON FUNCTION public\.count_upsert_client_catalog_chunk\(uuid, jsonb\) FROM PUBLIC, anon/);
  assert.match(sql,/GRANT EXECUTE ON FUNCTION public\.count_upsert_client_catalog_chunk\(uuid, jsonb\) TO authenticated/);
 }
 assert.match(hardening,/v_seen_products := array_append\(v_seen_products, v_product_id\)/);
 assert.ok(hardening.indexOf("v_seen_products := array_append")>hardening.indexOf("INSERT INTO public.count_client_products"),"A product is marked seen only after client mapping succeeds");
 assert.ok(hardening.indexOf("v_catalog_inserted := v_catalog_inserted + 1")>hardening.indexOf("INSERT INTO public.count_client_products"),"New-master counters are committed only after client mapping succeeds");
});

test("LVE-790: institution alternate-unit differences are stored as client overrides, never global updates", () => {
 const sql=read("database/migrations/20261126191000_countflow_client_catalog_import_uom_override_v3.sql");
 assert.match(sql,/CREATE OR REPLACE FUNCTION public\.count_upsert_client_catalog_chunk/);
 assert.match(sql,/jsonb_agg\(jsonb_build_array\([\s\S]{0,600}factor_to_base/);
 assert.match(sql,/v_client_base_unit := coalesce\(v_client_base_unit, v_catalog\.base_unit\)/);
 assert.match(sql,/v_client_units := v_units/);
 assert.match(sql,/v_client_units IS NULL/);
 assert.doesNotMatch(sql,/UPDATE public\.count_catalog_products/);
 assert.match(sql,/GRANT EXECUTE ON FUNCTION public\.count_upsert_client_catalog_chunk\(uuid, jsonb\) TO authenticated/);
 const readme=read("database/migrations/README.md");
 for(const version of ["20261126185715","20261126185813","20261126191110"])assert.ok(readme.includes(version),"Migration README must map live ledger version "+version);
});

test("Institution import preserves blank master SKU and resolves identity from provided identifiers", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf("function normalizeClientCatalogImportRow("),end=admin.indexOf("async function commitClientCatalogChunk(",start);
 assert.ok(start>=0&&end>start);
 const normalizer=admin.slice(start,end);
 assert.match(normalizer,/if\(!value\('sku'\)\)source\.canonical_sku=null/);
 assert.match(normalizer,/source\.barcode=primaryBarcode\|\|null/);
 assert.match(normalizer,/if\(!primaryBarcode&&!localBarcode&&!value\('sku'\)&&!localSku\)/);
 assert.match(normalizer,/توفير SKU أو باركود/);
});

test("LVE-790: client catalog link to a project uses the scoped attach RPC and no expected balance", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/async function attachClientCatalogProductToProject\(clientProductId,button=null\)/);
 assert.match(admin,/project\.client_id\)/);
 assert.match(admin,/clientId!==project\.client_id/);
 assert.match(admin,/state\.catalogClientRows\|\|\[\]\)\.find\(item=>item\.id===clientProductId&&item\.is_active\)/);
 assert.match(admin,/db\.rpc\('count_attach_catalog_product',\{[\s\S]{0,160}p_expected_qty:null/);
 assert.match(admin,/\['active','paused','review'\]\.includes\(item\.status\)/);
 assert.match(admin,/data-attach-client-catalog-product=/);
 assert.match(admin,/attachClientCatalogProductToProject\(b\.dataset\.attachClientCatalogProduct,b\)/);
 assert.match(admin,/data\?\.already_linked/);
 assert.match(admin,/لم يُنشأ رصيد مرجعي أو حركة جرد/);
 const attachStart=admin.indexOf("async function attachClientCatalogProductToProject(");
 const attachEnd=admin.indexOf("function updateCatalogImportActions()",attachStart);
 assert.ok(attachStart>=0&&attachEnd>attachStart,"Project attach helper must be extractable");
 const attachHelper=admin.slice(attachStart,attachEnd);
 assert.doesNotMatch(attachHelper,/from\('count_products'\)\.insert/);
 const counter=read("countflow.html");
 assert.match(counter,/\.contains\('units',\[\{barcode:raw\}\]\)/);
 assert.match(counter,/scan_code:scannedProductCode\|\|product\.barcode\|\|product\.sku/);
});

test("LVE-790: server identity alias matching and project attachment session guard are enforced", () => {
 const aliases=read("database/migrations/20261126191500_countflow_client_import_identity_alias_resolution_v4.sql");
 const aliasStart=aliases.indexOf("CREATE OR REPLACE FUNCTION public.count_upsert_client_catalog_chunk(");
 const aliasEnd=aliases.indexOf("REVOKE ALL ON FUNCTION public.count_upsert_client_catalog_chunk",aliasStart);
 assert.ok(aliasStart>=0&&aliasEnd>aliasStart);
 const rpc=aliases.slice(aliasStart,aliasEnd);
 assert.match(rpc,/catalog-sku:' \|\| lower\(v_client_sku\)/);
 assert.match(rpc,/catalog-barcode:' \|\| lower\(v_client_barcode\)/);
 assert.match(rpc,/catalog-uom-barcode:' \|\| lower\(v_client_barcode\)/);
 assert.match(rpc,/lower\(btrim\(coalesce\(p\.canonical_sku, ''\)\)\) = lower\(v_client_sku\)/);
 assert.match(rpc,/lower\(btrim\(coalesce\(p\.barcode, ''\)\)\) = lower\(v_client_barcode\)/);
 assert.match(rpc,/v_client_barcode IS NOT NULL AND lower\(btrim\(coalesce\(u\.value->>'barcode', ''\)\)\) = lower\(v_client_barcode\)/);
 assert.match(rpc,/pg_advisory_xact_lock/);
 const attach=read("database/migrations/20261126192000_countflow_catalog_attach_open_session_guard_v1.sql");
 assert.match(attach,/CREATE OR REPLACE FUNCTION counting_private\.count_attach_catalog_product_impl/);
 assert.match(attach,/FROM public\.count_projects p[\s\S]{0,100}FOR UPDATE/);
 assert.match(attach,/s\.status IN \('active','paused','review'\)/);
 assert.match(attach,/PROJECT_CATALOG_ATTACHMENT_BLOCKED_DURING_OPEN_SESSION/);
 assert.match(attach,/has_project_permission\(p_project_id,'catalog\.attach'\)/);
 assert.match(attach,/has_client_permission\(v_client_id,'catalog\.manage'\)/);
 assert.match(attach,/p_expected_qty/);
 assert.doesNotMatch(attach,/INSERT INTO public\.count_entries|UPDATE public\.count_entries|INSERT INTO public\.count_expected_balances/);
 const readme=read("database/migrations/README.md");
 assert.match(readme,/20261126194742/);
 assert.match(readme,/20261126194745/);
});

test("LVE-790: alternate-unit barcode aliases are never persisted as the client primary barcode", () => {
 const sql=read("database/migrations/20261126192500_countflow_client_import_uom_barcode_primary_conflict_v5.sql");
 const start=sql.indexOf("CREATE OR REPLACE FUNCTION public.count_upsert_client_catalog_chunk(");
 const end=sql.indexOf("REVOKE ALL ON FUNCTION public.count_upsert_client_catalog_chunk",start);
 assert.ok(start>=0&&end>start);
 const rpc=sql.slice(start,end);
 assert.match(rpc,/IF v_client_barcode IS NOT NULL THEN/);
 assert.match(rpc,/lower\(v_client_barcode\) = lower\(coalesce\(v_catalog\.barcode, ''\)\)/);
 assert.match(rpc,/lower\(btrim\(coalesce\(u\.value->>'barcode', ''\)\)\) = lower\(v_client_barcode\)/);
 assert.match(rpc,/OR v_barcode_matches_alt_uom THEN\s+v_client_barcode := NULL/);
 assert.match(rpc,/v_client_barcode IS NULL AND v_barcode IS NOT NULL/);
 assert.match(sql,/REVOKE ALL ON FUNCTION public\.count_upsert_client_catalog_chunk\(uuid, jsonb\) FROM PUBLIC, anon/);
 assert.match(sql,/GRANT EXECUTE ON FUNCTION public\.count_upsert_client_catalog_chunk\(uuid, jsonb\) TO authenticated/);
});

test("LVE-790: counter resolves alternate-unit barcodes, selects the scanned unit and sends raw quantity plus actual identifier", () => {
 const counter=read("countflow.html");
 assert.match(counter,/function counterUnitRows\(product\)/);
 assert.match(counter,/function counterUnitByBarcode\(product,code\)/);
 assert.match(counter,/factor_to_base/);
 assert.match(counter,/\.contains\('units',\[\{barcode:raw\}\]\)/);
 assert.match(counter,/renderCounterProductUnits\(product,selectedUnit=null\)/);
 assert.match(counter,/select\.value=selected;select\.disabled=!!\(fastMode\|\|rows\.length<=1/);
 assert.match(counter,/await activateCounterProduct\(matched,matchedUnit,code,isCurrent\)/);
 assert.match(counter,/scan_code:scannedProductCode\|\|product\.barcode\|\|product\.sku/);
 assert.match(counter,/scannedProductCode=null/);
 assert.match(counter,/unitConversionHint/);
 assert.match(counter,/يحس(?:ب|ب) الخادم التحويل عند الحفظ/);
 const saveStart=counter.indexOf("async function saveCount(){"),saveEnd=counter.indexOf("async function loadRecountTasks(){",saveStart);
 assert.ok(saveStart>=0&&saveEnd>saveStart,"Counter save path must remain extractable");
 assert.doesNotMatch(counter.slice(saveStart,saveEnd),/qty\s*\*\s*(?:unit|factor_to_base)|quantity\s*\*\s*.*factor_to_base/);
 const helperStart=counter.indexOf("function counterUnitRows(product){"),helperEnd=counter.indexOf("async function handleCounterFastModeChange(",helperStart);
 assert.ok(helperStart>=0&&helperEnd>helperStart);
 const elements={
  unit:{innerHTML:"",value:"",onchange:null,disabled:false},
  unitConversionHint:{textContent:""},
  unitField:{classList:{hidden:false,toggle(_name,value){this.hidden=!!value}}},
  fastMode:{checked:false},
  fastModeBadge:{dataset:{},textContent:""},
  fastModeHint:{textContent:""}
 };
 const sandbox={counterSessionAllowsCounting:status=>["planned","active","paused","review"].includes(String(status||"")),esc:value=>String(value??''),$ : id=>elements[id],fastMode:false,session:{status:"active"},member:{status:"active",app_permission:"app.counter.access"},localPaused:false};
 vm.runInNewContext(counter.slice(helperStart,helperEnd)+"\nthis.renderCounterUnits=renderCounterProductUnits;this.counterUnitByBarcode=counterUnitByBarcode;",sandbox);
 const product={base_unit:"قطعة",units:[{name:"كرتونة",factor_to_base:12,barcode:"BOX-12"},{name:"باكيت",factor_to_base:6,barcode:"PACK-6"}]};
 sandbox.renderCounterUnits(product,"كرتونة");
 assert.equal(sandbox.counterUnitByBarcode(product,"BOX-12").name,"كرتونة");
 assert.equal(elements.unit.value,"كرتونة");
 assert.equal(elements.unit.disabled,false);
 assert.match(elements.unit.innerHTML,/كرتونة — 1 كرتونة = 12 قطعة · باركود: BOX-12/);
 assert.match(elements.unit.innerHTML,/باكيت — 1 باكيت = 6 قطعة · باركود: PACK-6/);
 assert.equal(elements.unitField.classList.hidden,false,"unit selector stays visible in optional unit mode");
 sandbox.fastMode=true;
 sandbox.renderCounterUnits(product,"كرتونة");
 assert.equal(elements.unit.value,"قطعة","Fast Scan forces the base unit");
 assert.equal(elements.unit.disabled,true,"Fast Scan disables unit selection");
 assert.equal(elements.unitField.classList.hidden,true,"Fast Scan hides the complete unit field");
 assert.equal(elements.fastModeBadge.textContent,"ON · BASE UNIT ONLY");
 sandbox.fastMode=false;
 sandbox.renderCounterUnits(product,"كرتونة");
 assert.equal(elements.unit.value,"كرتونة","unit selection remains available only when Fast Scan is OFF");
 assert.equal(elements.unit.disabled,false);
 assert.equal(elements.unitField.classList.hidden,false);
});


test("LVE-791: client balance export is restricted to completed task counted results", () => {
  const source=read("functions/counting-export-session/index.ts");
  const start=source.indexOf('if (scope === "client_balance") {');
  const end=source.indexOf("    // Count the large relations",start);
  assert.ok(start>=0&&end>start,"Client Balance task results branch must exist");
  const branch=source.slice(start,end);
  assert.match(branch,/session\.status !== "completed"/);
  assert.match(branch,/latestRun\.status !== "approved"/);
  assert.match(branch,/const countedLines=lines\.filter/);
  assert.match(branch,/counted_quantity!==null/);
  assert.match(branch,/counted_quantity!==undefined/);
  assert.match(branch,/result_status!=="not_counted"/);
  assert.match(branch,/\["id","in",countedProductIds\]/);
  assert.match(branch,/countRows\(admin,"count_reconciliation_lines"/);
  assert.match(branch,/CLIENT_BALANCE_IMPORTS_NOT_FINALIZED/);
  assert.match(branch,/uncounted_products_included:0/);
  assert.match(branch,/uncounted_positions_included:0/);
  assert.match(branch,/prior_session_balances_included:false/);
  assert.match(branch,/expected_balances_exported:false/);
  assert.match(branch,/counting-task-results-ooxml-v2/);
  assert.match(branch,/expected_quantity,counted_quantity,variance_quantity,variance_percent/);
  assert.match(branch,/expected_quantities_included:true/);
  assert.match(branch,/variance_quantities_included:true/);
  assert.match(branch,/expected_quantity_source:"latest_approved_reconciliation_lines"/);
  assert.doesNotMatch(branch,/const products=await fetchAll\(admin,"count_products",[\s\S]{0,220}\[\["project_id","eq",session\.project_id\]\],MAX_PRODUCTS\)/);
});


test("LVE-791: purchase value is blocked when purchase UoM factor mismatches product configuration", () => {
  const source=read("functions/counting-export-session/index.ts");
  assert.match(source,/\"PURCHASE_UNIT_FACTOR_MISMATCH\"/);
  const migration=read("database/migrations/20261126213000_countflow_purchase_unit_factor_integrity_v1.sql");
  assert.match(migration,/counting_private\.unit_factor_to_base\(\s*NEW\.product_id,\s*NEW\.purchase_unit\s*\)/);
  assert.match(migration,/round\(v_expected_factor, 6\) <> round\(NEW\.unit_factor_to_base, 6\)/);
  assert.match(migration,/count_import_rows_purchase_unit_guard/);
  assert.match(migration,/count_session_product_costs_purchase_unit_guard/);
  assert.match(migration,/REVOKE ALL ON FUNCTION counting_private\.validate_purchase_cost_unit_snapshot\(\) FROM PUBLIC, anon/);
  const aclMigration=read("database/migrations/20261126215000_countflow_purchase_cost_trigger_acl_v1.sql");
  assert.ok(aclMigration.includes("REVOKE ALL ON FUNCTION counting_private.validate_purchase_cost_unit_snapshot()"));
  assert.ok(aclMigration.includes("FROM PUBLIC, anon, authenticated, service_role;"));
  assert.match(aclMigration,/trigger-only SECURITY DEFINER/);
  const rollback=read("tests/cost-unit-integrity-rollback.sql");
  assert.match(rollback,/QA90K-000001/);
  assert.match(rollback,/QA_INVALID_PURCHASE_UNIT/);
  assert.match(rollback,/ROLLBACK;/);
});


test("Admin catalog surface removes redundant guidance while preserving import and inventory safeguards", () => {
  const admin=read("countflow-admin.html");
  assert.ok(!admin.includes("استخدم البحث والفرز والتنقل بين الصفحات للوصول إلى العميل."));
  assert.ok(!admin.includes("ابحث عن صنف، أو أضف صنفاً جديداً، أو استورد قائمة أصناف."));
  assert.ok(admin.includes("الصنف المطابق يُربط دون تعديل بياناته العامة؛ الصنف الناقص يُنشأ ثم يُربط بالمؤسسة."));
  assert.ok(admin.includes("إنشاء العملية لا يسجل كميات ولا ينشئ حركة مخزون."));
  assert.ok(admin.includes("إنشاء المهمة لا يسجل كميات ولا يرحّل مخزوناً أو قيوداً مالية."));
  assert.ok(admin.includes("ولا تُستخدم لمنح صلاحية دخول أو مالك."));
});

test("Admin product editor lifecycle helpers are declared exactly once", () => {
  const admin=read("countflow-admin.html");
  for(const name of ["editProduct","resetProductForm"]){
    const count=(admin.match(new RegExp("\\bfunction\\s+"+name+"\\s*\\(","g"))||[]).length;
    assert.equal(count,1,name+" must not be shadowed by duplicate function declarations");
  }
});

test("CountFlow team overview view is no longer granted to anon", () => {
  const migration=read("database/migrations/20261215124234_countflow_revoke_anon_team_overview_view_access_v1.sql");
  assert.match(migration,/REVOKE ALL ON TABLE public\.count_team_overview FROM anon/);
  assert.doesNotMatch(migration,/REVOKE ALL ON TABLE public\.count_team_overview FROM authenticated/);
});

test("Owner Admin reusable teams, operation taxonomy and guarded assignment workflows are wired end-to-end", () => {
  const admin = read("countflow-admin.html");
  const foundation = read("database/migrations/20261127100000_countflow_enterprise_team_operation_foundation_v1.sql");
  const reactivation = read("database/migrations/20261127110000_countflow_team_assignment_snapshot_reactivation_v1.sql");
  const permissionGuard = read("database/migrations/20261127120000_countflow_team_member_count_permission_v1.sql");
  const permissionRevocation = read("database/migrations/20261127130000_countflow_team_roster_permission_revocation_guard_v1.sql");
  const individual = read("database/migrations/20261127140000_countflow_count_capable_individual_assignment_v1.sql");
  const overviewSecurity = read("database/migrations/20261127160000_countflow_operation_overview_invoker_security_v1.sql");
  const rollback = read("tests/team-operation-rollback.sql");

  for (const table of ["count_teams", "count_team_members", "count_session_teams", "count_session_team_members"]) {
    assert.match(foundation, new RegExp("CREATE TABLE IF NOT EXISTS public\\." + table));
    assert.match(foundation, new RegExp("ALTER TABLE public\\." + table + " ENABLE ROW LEVEL SECURITY"));
    assert.match(foundation, new RegExp("CREATE POLICY " + table + "_read"));
  }
  assert.match(foundation, /operation_type text NOT NULL DEFAULT 'unclassified'/);
  assert.match(foundation, /count_assignments_project_scope_guard/);
  assert.match(foundation, /count_team_assign_to_session_impl/);
  assert.match(foundation, /assignment_origin/);
  assert.match(foundation, /CREATE OR REPLACE VIEW public\.count_team_overview/);
  assert.match(foundation, /CREATE OR REPLACE FUNCTION public\.count_admin_platform_kpis/);
  assert.match(foundation, /CREATE OR REPLACE FUNCTION public\.count_create_session_with_teams/);
  assert.match(reactivation, /v_previous_origin/);
  assert.match(reactivation, /TEAM_MEMBER_ASSIGNMENT_PAUSED/);
  assert.match(permissionGuard, /count\.entry\.create/);
  assert.match(permissionRevocation, /LEFT JOIN public\.count_roles r/);
  assert.match(permissionRevocation, /r\.id IS NULL OR rp\.role_id IS NULL/);
  assert.match(individual, /count_assign_member_to_session/);
  assert.match(individual, /count_remove_member_from_session/);
  assert.match(individual, /SESSION_MEMBER_NOT_COUNT_CAPABLE/);
  assert.match(individual, /MEMBER_ASSIGNED_VIA_TEAM_USE_TEAM_UNASSIGN/);
  assert.match(individual, /SET status='paused'/);
  assert.match(overviewSecurity, /security_invoker = true/);
  assert.match(overviewSecurity, /REVOKE ALL ON public\.count_operation_overview FROM anon/);
  assert.match(overviewSecurity, /GRANT SELECT ON public\.count_projects TO authenticated/);

  assert.match(admin, /id="tab-teams" class="section hidden" aria-hidden="true"/);
  assert.match(admin, /<button class="nav-sub" data-subtab="teams"/);
  assert.match(admin, /id="tab-teams"/);
  assert.match(admin, /async function loadTeams\(/);
  assert.match(admin, /async function loadTeamDetail\(/);
  assert.match(admin, /count_team_create/);
  assert.match(admin, /count_team_add_members/);
  assert.match(admin, /count_team_set_member_role/);
  assert.match(admin, /count_team_remove_member/);
  assert.match(admin, /count_team_set_status/);
  assert.match(admin, /id="sessionOperationType"/);
  assert.match(admin, /id="sessionTeams"/);
  assert.match(admin, /count_create_task_for_client/);
  assert.match(admin, /count_create_operation_with_teams/);
  assert.match(admin, /count_team_assign_to_session/);
  assert.match(admin, /count_team_unassign_from_session/);
  assert.match(admin, /count_ensure_membership_and_assign_member/);
  assert.match(admin, /count_remove_member_from_session/);
  assert.match(admin, /count_remove_session_supervisor/);
  assert.match(admin,/count_ensure_membership_and_replace_counter/);
  assert.match(admin,/p_location_ids/);
  assert.match(admin, /'count_assignments','count_teams','count_team_members','count_session_teams','count_session_team_members'/);
  assert.match(admin, /memberCanCount/);
  assert.match(admin, /countflow-control\.html/);
  assert.match(rollback, /LVE792_AUDITOR_WAS_ALLOWED_IN_COUNT_TEAM/);
  assert.match(rollback, /LVE792_AUDITOR_WAS_ALLOWED_DIRECT_ASSIGNMENT/);
  assert.match(rollback, /count_assign_member_to_session/);
  assert.match(rollback, /count_remove_member_from_session/);
  assert.match(rollback.trim(), /ROLLBACK;$/);
});



test("G16-A-FIX-4 D3 disables shelf-photo capture but preserves barcode scanning and historical storage",()=>{
 const counter=read("countflow.html");
 const supervisor=read("Countflow-supervisor.html");
 const privateBucket=read("database/migrations/20261207161447_countflow_shelf_images_private_bucket_align_v1.sql");
 assert.doesNotMatch(counter,/shelf-camera-container|shelf-camera-button|shelf-image-input|shelf-preview-image|uploadShelfImage|SHELF_IMAGE|count_shelf_images|from\('shelf-images'\)/);
 assert.doesNotMatch(supervisor,/shelfImagesPanel|loadShelfImages|count_shelf_images|shelf-images|صور الأرفف/);
 assert.match(counter,/id="shelfCameraBtn"/,"Shelf barcode camera remains part of barcode scanning.");
 assert.match(counter,/id="shelfBarcodeInput"/);
 assert.match(privateBucket,/SET public=false/);
 assert.match(privateBucket,/SHELF_IMAGES_BUCKET_MUST_BE_PRIVATE/);
 assert.match(read("database/migrations/20261229011403_countflow_g16a_fix4_supervisor_active_roster_and_removal_snapshots_v1.sql"),/CREATE OR REPLACE FUNCTION/);
 // Existing RLS contract tests below continue to cover count_shelf_images_insert/read.
});

test("LVE-793: CountFlow FK performance indexes and RLS verification contract are tracked", () => {
  const migration = read("database/migrations/20261128000731_countflow_fk_performance_indexes_v1.sql");
  const verification = read("tests/countflow-fk-indexes-verify.sql");
  const expected = [["idx_count_assignments_member_project_fk","count_assignments","member_id, project_id"],["idx_count_assignments_session_project_fk","count_assignments","session_id, project_id"],["idx_count_session_team_members_link_project_fk","count_session_team_members","session_team_id, project_id"],["idx_count_session_team_members_member_project_fk","count_session_team_members","member_id, project_id"],["idx_count_session_teams_assigned_by","count_session_teams","assigned_by"],["idx_count_session_teams_session_project_fk","count_session_teams","session_id, project_id"],["idx_count_session_teams_team_project_fk","count_session_teams","team_id, project_id"],["idx_count_sessions_queue_barrier_run_id","count_sessions","queue_barrier_run_id"],["idx_count_team_members_added_by","count_team_members","added_by"],["idx_count_team_members_member_project_fk","count_team_members","member_id, project_id"],["idx_count_team_members_team_project_fk","count_team_members","team_id, project_id"],["idx_count_teams_created_by","count_teams","created_by"]];

  assert.equal(expected.length, 12);
  assert.equal(new Set(expected.map(([name]) => name)).size, expected.length);
  for (const [indexName, tableName, columns] of expected) {
    const pattern = new RegExp(
      "CREATE INDEX IF NOT EXISTS\\s+" + indexName + "\\s+ON\\s+public\\." + tableName + "\\s*\\(\\s*" + columns.replace(/, /g, "\\s*,\\s*") + "\\s*\\)",
      "i",
    );
    assert.match(migration, pattern, "Missing or incorrect index definition: " + indexName);
  }

  assert.match(verification, /COUNTFLOW_EXPECTED_INDEX_MISSING_OR_INVALID/);
  assert.match(verification, /COUNTFLOW_TABLE_WITHOUT_RLS_POLICY/);
  assert.match(verification, /indisvalid/);
  assert.match(verification, /indisready/);
  assert.match(verification, /relrowsecurity/);
  assert.match(verification, /pg_policy/);
  assert.doesNotMatch(migration, /public\.(?!count_)[a-z0-9_]+/i);
});


// LVE-2026-11-28: Items tab simplified workspace contract.
test("Items workspace has one shared list and one import entry point", async () => {
  const { readFile } = await import("node:fs/promises");
  const source = await readFile(new URL("../../countflow-admin.html", import.meta.url), "utf8");
  if ((source.match(/id="itemsTable"/g) || []).length !== 1) throw new Error("Expected one shared Items table host");
  if (!source.includes('id="catalogImportOpen"') || !source.includes('id="itemsImportModal"')) throw new Error("Expected one Import button and its modal");
  if (source.includes('id="catalogOpenGlobalImport"') || source.includes('id="catalogOpenClientImport"') || source.includes("globalCatalogImport")) throw new Error("Global catalog import must stay removed");
});

test("Items editor is flat and derives technical item metadata automatically", async () => {
  const { readFile } = await import("node:fs/promises");
  const source = await readFile(new URL("../../countflow-admin.html", import.meta.url), "utf8");
  if (source.includes('id="globalProductEditorTabs"')) throw new Error("Nested editor tabs must be removed");
  if (source.includes('id="globalProductPanel-advanced"')) throw new Error("Advanced panel must be removed");
  if (!source.includes("function deriveItemMetadata") || !source.includes("function applyDerivedItemMetadata")) throw new Error("Automatic barcode and precision derivation is missing");
  if (!source.includes("function setProjectBaseUnit")) throw new Error("Method-based base-unit selector is missing");
});

test("Items import keeps current institution/unlinked and project processors", async () => {
  const { readFile } = await import("node:fs/promises");
  const source = await readFile(new URL("../../countflow-admin.html", import.meta.url), "utf8");
  for (const id of ["clientCatalogImportTools", "projectProductImportTools"]) assert.ok(source.includes('id="'+id+'"'),id);
  for (const rpc of ["count_upsert_items_chunk", "count_stage_import_rows"]) assert.ok(source.includes(rpc),rpc);
});

test("Items workspace opens project items by row click and keyboard without hijacking row actions", async () => {
  const { readFile } = await import("node:fs/promises");
  const source = await readFile(new URL("../../countflow-admin.html", import.meta.url), "utf8");
  assert.match(source, /data-open-project-product=/);
  assert.match(source, /querySelectorAll\('\[data-open-project-product\]'\)/);
  assert.match(source, /e\.key==='Enter'\|\|e\.key===' '/);
  assert.match(source, /e\.target\.closest\('button,a,input,select'\)/);
  assert.match(source, /data-open-catalog-item=/);
});

test("Unified item editor has a valid required barcode field and generates weighted identifiers", async () => {
  const { readFile } = await import("node:fs/promises");
  const source = await readFile(new URL("../../countflow-admin.html", import.meta.url), "utf8");
  assert.match(source, /<input id="itemBarcode" required inputmode="text" maxlength="120" autocomplete="off"/);
  assert.doesNotMatch(source, /maxlength="120 autocomplete=/);
  assert.match(source, /if\(!barcode&&method==='mass'\)/);
  assert.match(source, /if\(!barcode\)throw new Error\('الباركود مطلوب/);
});

test("Items toolbar copy hides implementation capacity and uses user-facing scope labels", async () => {
  const { readFile } = await import("node:fs/promises");
  const source = await readFile(new URL("../../countflow-admin.html", import.meta.url), "utf8");
  assert.match(source, /<label for="catalogMode">عرض الأصناف<\/label>/);
  assert.match(source, /<option value="global">كل الأصناف<\/option>/);
  assert.doesNotMatch(source, /يدعم الدليل حتى 250,000 صنف/);
});

test("Items main screen keeps the primary search visible and groups secondary filters under search management", () => {
 const admin=read("countflow-admin.html");
 const tabStart=admin.indexOf('<section id="tab-products"');
 const tableStart=admin.indexOf('id="itemsTable"',tabStart);
 const workspace=admin.slice(tabStart,tableStart);
 const searchIndex=workspace.indexOf('<label for="catalogSearch">بحث بالاسم أو كود الصنف أو الباركود</label>');
 const managerStart=workspace.indexOf('<details id="catalogWorkspaceSelector"');
 const managerEnd=workspace.indexOf('</details>',managerStart);
 assert.ok(searchIndex>=0&&managerStart>searchIndex,"Primary search must stay visible above the collapsed filter panel");
 assert.ok(managerEnd>managerStart,"Search management disclosure must be closed correctly");
 const manager=workspace.slice(managerStart,managerEnd);
 assert.match(manager,/<summary><span>إدارة البحث والتصفية/);
 for(const filterId of ["catalogClientScope","catalogMode","catalogCategoryFilter","catalogStatusFilter"]) {
  assert.ok(manager.includes('id="'+filterId+'"'),"Missing search filter: "+filterId);
 }
 assert.doesNotMatch(workspace,/تصفية إضافية/);
 assert.match(admin,/كود الصنف لدى المؤسسة/);
 assert.doesNotMatch(workspace,/SKU المؤسسة/);
});

test("Unified item editor delegates reserved unit metadata to the server normalizer", async () => {
 const { readFile } = await import("node:fs/promises");
 const source = await readFile(new URL("../../countflow-admin.html", import.meta.url), "utf8");
 const start = source.indexOf("const units=readItemUnits(baseUnit,barcode);");
 const end = source.indexOf("const file=$('itemImageFile')", start);
 assert.ok(start>=0 && end>start, "unified item payload block");
 const payloadUnits = source.slice(start,end);
 assert.match(payloadUnits,/const units=readItemUnits\(baseUnit,barcode\);/);
 assert.doesNotMatch(payloadUnits,/withProductUnitMeta|__countflow_unit_meta/);
 assert.match(source,/count_upsert_item_unified/);
});

test("CountFlow item read policies cache uncorrelated owner/catalog gates without weakening row scope", () => {
 const migration=read("database/migrations/20261130232211_countflow_item_read_policy_owner_initplan_v1.sql");
 assert.match(migration,/ALTER POLICY count_products_read[\s\S]*?USING \(\(SELECT counting_private\.is_platform_owner\(\)\) OR counting_private\.is_member\(project_id\)\)/);
 assert.match(migration,/ALTER POLICY count_catalog_products_read[\s\S]*?USING \(\(SELECT counting_private\.can_browse_catalog\(\)\)\)/);
 assert.match(migration,/ALTER POLICY count_catalog_identifiers_read[\s\S]*?USING \(\(SELECT counting_private\.can_browse_catalog\(\)\)\)/);
 assert.match(migration,/has_client_permission\(client_id,'catalog\.read'::text\)/);
 assert.match(migration,/has_project_permission\(p\.id,'catalog\.read'::text\)/);
 assert.doesNotMatch(migration,/DROP POLICY|DISABLE ROW LEVEL SECURITY|GRANT|REVOKE/);
});

test("Project item search covers name, project SKU and barcode in one field", async () => {
 const { readFile } = await import("node:fs/promises");
 const source = await readFile(new URL("../../countflow-admin.html", import.meta.url), "utf8");
 const start=source.indexOf("async function loadProductsPage(");
 const end=source.indexOf("function isProjectProductImagePath",start);
 assert.ok(start>=0&&end>start);
 const loader=source.slice(start,end);
 assert.match(loader,/request\.or\(\['name','sku','barcode'\]/);
 assert.match(source,/<label for="catalogSearch">بحث بالاسم أو كود الصنف أو الباركود<\/label>/);
});

test("User-facing item/import messages hide implementation row limits and raw table identifiers", async () => {
 const { readFile } = await import("node:fs/promises");
 const source = await readFile(new URL("../../countflow-admin.html", import.meta.url), "utf8");
 const userCopy = source
  .split("\n")
  .filter(line => /throw new Error\(|return notify\(|\.textContent\s*=/.test(line))
  .join("\n");
 assert.doesNotMatch(userCopy,/250,000|200,000|FETCH_LIMIT_EXCEEDED/);
 assert.doesNotMatch(userCopy,/تجاوز عدد سجلات '\+table/);
});

test("new item image upload follows catalogue creation and uses the secured catalogue image setter", () => {
  const admin = read("countflow-admin.html");
  const start = admin.indexOf("async function saveItemFromEditor(event)");
  const end = admin.indexOf("function setItemMethod(method)", start);
  assert.ok(start >= 0 && end > start);
  const save = admin.slice(start, end);
  assert.ok(save.indexOf("db.rpc('count_upsert_item_unified'") < save.indexOf(".storage.from('counting-product-images').upload(uploadedPath"));
  assert.ok(save.includes("catalog/products/'+data.catalog_product_id"));
  assert.match(save, /db\.rpc\('count_set_catalog_product_image'/);
  assert.match(save, /removeUnusedCatalogImageObject/);
  assert.match(save, /file\.size>1024\*1024/);
  assert.match(save, /\['image\/jpeg','image\/png'\]/);
});

test("all item consumers resolve only project-owned or matching catalogue image paths", () => {
  const admin = read("countflow-admin.html");
  const counter = read("countflow.html");
  const supervisor = read("Countflow-supervisor.html");
  const control = read("countflow-control.html");
  assert.match(admin, /isCatalogProductImagePath\(reference,catalogProductId\)/);
  assert.match(admin, /isProjectProductImagePath\(p\.image_url,projectId,p\.catalog_product_id\)/);
  assert.match(counter, /resolveProductImageUrl\(reference,projectId,catalogProductId=null\)/);
  assert.match(counter, /catalog_product_id/);
  assert.match(supervisor, /catalog_product_id/);
  assert.match(supervisor, /catalogPrefix=x\.catalog_product_id\?/);
  assert.match(control, /isControlProjectImagePath/);
  assert.match(control, /catalog_product_id/);
});

test("Customer Excel excludes photos while operational applications retain product image access", () => {
  const exporter=read("functions/counting-export-session/index.ts");
  const start=exporter.indexOf('if (scope === "client_balance") {');
  const end=exporter.indexOf("// Count the large relations",start);
  const report=exporter.slice(start,end);
  assert.doesNotMatch(report,/counting-product-images|image_url|catalog_product_id/);
  const counter=read("countflow.html");
  const supervisor=read("Countflow-supervisor.html");
  const control=read("countflow-control.html");
  const admin=read("countflow-admin.html");
  assert.match(counter,/resolveProductImageUrl|showProductImage/);
  assert.match(supervisor,/counting-product-images|catalogPrefix/);
  assert.match(control,/isControlProjectImagePath|counting-product-images/);
  assert.match(admin,/itemImagePreview|counting-product-images/);
});

test("operation item import uses streaming, staging batches and resumable server commits", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /count_create_import_batch/);
  assert.match(admin, /count_stage_import_rows/);
  assert.match(admin, /count_commit_import_batch/);
  assert.match(admin, /streamOperationImportChunks/);
  assert.match(admin, /pending\.length>=1000/);
  assert.match(admin, /commitImportBatchInChunks/);
});

test("items import/image rollback E2E script is transaction-scoped and asserts downstream report contracts", () => {
  const sql = read("tests/items-import-image-e2e-rollback.sql");
  assert.ok(sql.trimEnd().endsWith("ROLLBACK;"));
  assert.match(sql, /count_upsert_items_chunk/);
  assert.match(sql, /count_create_import_batch/);
  assert.match(sql, /count_stage_import_rows/);
  assert.match(sql, /count_commit_import_batch/);
  assert.match(sql, /count_session_kpis/);
  assert.match(sql, /count_session_heatmap/);
  assert.match(sql, /count_reconcile_session/);
  assert.match(sql, /CATALOG_PRODUCT_IMAGE_OBJECT_NOT_FOUND_OR_INVALID/);
});

test("image/identity migration enforces barcode SKU conflicts and real storage objects", () => {
  const migration = read("database/migrations/20261201030000_countflow_item_image_identity_e2e_v1.sql");
  assert.match(migration, /barcode_sku_mismatch/);
  assert.match(migration, /CATALOG_PRODUCT_IMAGE_OBJECT_NOT_FOUND_OR_INVALID/);
  assert.match(migration, /can_read_catalog_image/);
  assert.match(migration, /count_set_catalog_product_image/);
});


test("Admin operations keep five essentials visible and collapse the advanced create fields", () => {
  const admin = read("countflow-admin.html");
  assert.equal((admin.match(/<button[^>]*data-tab="operations"/g)||[]).length, 1);
  assert.doesNotMatch(admin, /data-tab="projects"|data-tab="sessions"/);
  assert.match(admin, /id="tab-projects" class="section hidden"/);
  assert.match(admin, /id="tab-sessions" class="section hidden"/);
  const formStart = admin.indexOf('<form id="sessionForm">');
  const advancedStart = admin.indexOf('<details class="cf-operation-extra" id="operationCreateAdvanced">', formStart);
  const formEnd = admin.indexOf('</form>', formStart);
  assert.ok(formStart >= 0 && advancedStart > formStart && formEnd > advancedStart);
  const essentials = admin.slice(formStart, advancedStart);
  for (const id of ["taskClient", "sessionName", "taskBranchLocation", "sessionStart", "sessionTeams"]) {
    assert.match(essentials, new RegExp('id="' + id + '"'));
  }
  for (const id of ["taskSiteLocation", "sessionOperationType", "sessionOperationCode", "sessionPriority", "sessionMode", "sessionCaptureImages", "sessionAllowUnknown", "sessionInstructions"]) {
    assert.doesNotMatch(essentials, new RegExp('id="' + id + '"'));
  }
  assert.match(admin, /id="operationCreateAdvanced"/);
  assert.match(admin, /<summary>خيارات متقدمة<\/summary>/);
  assert.match(admin, /db\.rpc\('count_create_task_for_client_v3',payload\)/);
  assert.match(admin, /db\.rpc\('count_create_operation_with_teams'/);
  assert.doesNotMatch(admin, /db\.rpc\('count_create_session_with_teams',payload\)/);
  assert.match(admin, /id="taskWorkspaceNotice"/);
  assert.match(admin, /clientHasAmbiguousWorkspaces/);
});

test("Admin Operations row navigation is disabled while detail workflow and explicit Preview/Edit actions remain", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/state\.operationBranches=new Map\(\)/);
 assert.match(admin,/branch_location_id,site_location_id,planned_start_at/);
 assert.match(admin,/state\.operationBranches\?\.get\(x\.branch_location_id\)/);
 assert.doesNotMatch(admin,/data-open-operation=/);
 assert.match(admin,/data-operation-preview=/);assert.match(admin,/data-operation-edit=/);
 assert.match(admin,/showWorkflow\?loadSessionWorkflow\(session\.id\):Promise\.resolve\(\)/);
 assert.match(admin,/session\.status==='planned'.*بدء الجرد/);
 assert.match(admin,/selected\?\.status==='completed'&&latest\.status==='approved'/);
 assert.doesNotMatch(admin,/id="operationDetailModal"|id="operationDetailClose"|id="operationEditAssignmentOpen"|id="operationManagementDetails"/);
 assert.match(admin,/id="operationEditTeamManagement"/);
 assert.match(admin,/id="operationEditTeamRoster"/);
});


test("client workspace and atomic task creation migrations are tracked and RLS-safe", () => {
  const workspace = read("database/migrations/20261201142128_countflow_client_workspace_and_atomic_task_creation_v1.sql");
  const priorityFix = read("database/migrations/20261201142722_countflow_task_priority_smallint_contract_fix_v1.sql");
  assert.match(workspace, /count_ensure_client_workspace/);
  assert.match(workspace, /count_create_task_for_client/);
  assert.match(workspace, /CLIENT_HAS_MULTIPLE_WORKSPACES/);
  assert.match(workspace, /pg_advisory_xact_lock/);
  assert.match(workspace, /SECURITY DEFINER/);
  assert.match(workspace, /SET search_path TO ''/);
  assert.match(workspace, /REVOKE ALL ON FUNCTION/);
  assert.match(priorityFix, /coalesce\(p_priority, 3::smallint\)/);
  assert.match(priorityFix, /count_create_session_with_teams/);
});

test("operations task creation rollback E2E covers workspace reuse, branch reuse, lifecycle and cleanup", () => {
  const sql = read("tests/operations-task-create-rollback.sql");
  assert.ok(sql.trimEnd().endsWith("ROLLBACK;"));
  assert.match(sql, /count_ensure_client_workspace/);
  assert.match(sql, /count_create_task_for_client/);
  assert.match(sql, /count_transition_session/);
  assert.match(sql, /count_operation_overview/);
  assert.match(sql, /QA_OPS_TASK_/);
  assert.match(sql, /ASSERTION_FAILED/);
});


test("Admin hides Edge-function export actions from client administrators when the export endpoint is platform-owner-only", () => {
  const admin = read("countflow-admin.html");
  const exporter = read("functions/counting-export-session/index.ts");
  for (const id of ["exportOperationXlsx","exportClientBalance","exportOperationCsv"]) {
    assert.match(admin, new RegExp('id="' + id + '" data-owner-only'));
  }
  assert.match(admin, /<div class="panel" id="operationExportPanel" data-owner-only><h3>ملفات التصدير السابقة/);
  assert.match(exporter, /if \(!isPlatformOwner\) return json\(\{ error: "PLATFORM_OWNER_REQUIRED" \}, 403\)/);
  assert.match(admin, /document\.querySelectorAll\('\[data-owner-only\]'\)/);
});


test("Task creator shows five essential fields and hides advanced settings by default", () => {
  const admin = read("countflow-admin.html");
  const modalStart = admin.indexOf('<div id="operationCreateModal"');
  const modalEnd = admin.indexOf('<section id="tab-operations"', modalStart);
  assert.ok(modalStart >= 0 && modalEnd > modalStart);
  const modal = admin.slice(modalStart, modalEnd);
  const advancedStart = modal.indexOf('<details class="cf-operation-extra" id="operationCreateAdvanced">');
  const advancedEnd = modal.indexOf('</details>', advancedStart);
  assert.ok(advancedStart > 0 && advancedEnd > advancedStart);
  const primary = modal.slice(modal.indexOf('<form id="sessionForm">'), advancedStart);
  for (const id of ["taskClient", "sessionName", "taskBranchLocation", "sessionStart", "sessionTeams"]) {
    assert.ok(primary.includes('id="' + id + '"'), "Essential field missing from first view: " + id);
  }
  for (const id of ["taskSiteLocation", "sessionOperationType", "sessionOperationCode", "sessionPriority", "sessionMode", "sessionCaptureImages", "sessionRequireImages", "sessionAllowUnknown", "sessionInstructions"]) {
    assert.ok(!primary.includes('id="' + id + '"'), "Advanced field must be collapsed: " + id);
    assert.ok(modal.slice(advancedStart, advancedEnd).includes('id="' + id + '"'), "Advanced field must remain available: " + id);
  }
  assert.match(modal, /<summary>خيارات متقدمة<\/summary>/);
  assert.match(modal, /id="operationAdditionalMembers"/);
  assert.match(modal, /id="sessionTeam"/);
  assert.doesNotMatch(modal, /<details[^>]*\sopen(?:=|\s|>)/, "All optional task sections must start collapsed");
  assert.match(admin, /بعد الحفظ يمكنك إنشاء الفرق وإسناد أعضائها للمهمة/);
});

test("Admin Overview keeps a stable platform title separate from the active client workspace", () => {
 const admin=read("countflow-admin.html"),start=admin.indexOf("function renderProject()"),end=admin.indexOf("function loadProjectRows(",start);assert.ok(start>=0&&end>start);
 const projectRenderer=admin.slice(start,end);assert.ok(admin.includes('<h2 class="cf-overview-title">نظرة عامة</h2>'));assert.ok(!projectRenderer.includes("cf-overview-title"));assert.ok(!admin.includes('overviewProjectFilter'));assert.ok(!admin.includes('overviewMoreDetails'));assert.match(admin,/id="operationResultCount">0 مهمة</);
});

test("Admin Overview uses one authorized project scope and Cairo operation-created month", () => {
 const admin=read("countflow-admin.html"),loadStart=admin.indexOf("async function loadAdminOverview()"),loadEnd=admin.indexOf("function renderAdminOverview()",loadStart),renderEnd=admin.indexOf("function renderGlobalOperations()",loadEnd);assert.ok(loadStart>=0&&loadEnd>loadStart&&renderEnd>loadEnd);
 const load=admin.slice(loadStart,loadEnd),render=admin.slice(loadEnd,renderEnd);assert.ok(load.includes("db.from('count_operation_overview')"));assert.ok(load.includes(".in('project_id',projectIds)"));assert.ok(load.includes("operation_created_at"));assert.ok(!load.includes("count_admin_platform_kpis"));assert.ok(render.includes("Africa/Cairo"));assert.ok(render.includes("const allOverviewRows=state.overviewRows||[]"));assert.ok(render.includes("const businessRows=allOverviewRows.filter(item=>!isOverviewQaProject(item))"));assert.ok(render.includes("const monthRows=businessRows.filter"));assert.ok(render.includes("const qaMonthRows=qaRows.filter"));assert.ok(render.includes("const measurableRows=monthRows.filter"));assert.ok(render.includes("const attentionRows=monthRows.filter"));const teamModel=admin.slice(admin.indexOf("function getOverviewAssignmentModel()"),admin.indexOf("function renderAdminOverview()"));assert.ok(teamModel.includes("state.allMembers"));assert.ok(teamModel.includes("state.allAssignments"));assert.ok(teamModel.includes("state.allTeamMembers"));assert.ok(render.includes("getOverviewAssignmentModel()"));assert.doesNotMatch(render, /\bstate\.project\b/);
});

test("Admin Operations section has one root and balanced list-panel markup with the new title", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf('<section id="tab-operations"'),end=admin.indexOf('<section id="tab-operation-edit"',start);
 assert.ok(start>=0&&end>start);
 const operations=admin.slice(start,end);
 assert.equal((admin.match(/<section id="tab-operations"/g)||[]).length,1);
 assert.ok(operations.startsWith('<section id="tab-operations" class="section">'));
 assert.equal((operations.match(/<div/g)||[]).length,operations.split("</div>").length-1);
 assert.ok(operations.includes('<div class="panel"><div class="row"><h3 class="grow">العمليات</h3><span class="pill" id="operationResultCount">'));
 assert.doesNotMatch(operations,/ownerOperationsTools|تصفية متقدمة|kActiveOperations|data-open-operation=/);
});


test("Admin primary navigation activates the correct contextual parent and child section", () => {
  const admin = read("countflow-admin.html");
  const script = inlineScripts(admin).find(source => source.includes("const TAB_PRIMARY_FOR_VIEW=Object.freeze") && source.includes("function activateTab(tab)"));
  assert.ok(script, "Missing domain-aware navigation activation");
  const start = script.indexOf("const TAB_PRIMARY_FOR_VIEW=Object.freeze");
  const end = script.indexOf("async function loadProjects()", start);
  assert.ok(start >= 0 && end > start, "Could not isolate navigation state resolver");
  const primary = ["overview", "clients", "operations", "products", "unknown-items", "members", "roles"].map(tab => ({
    dataset: { tab }, classList: createClassList(), attributes: {},
    setAttribute(name, value) { this.attributes[name] = value; },
    removeAttribute(name) { delete this.attributes[name]; },
  }));
  const secondary = ["audit", "license", "teams"].map(subtab => ({
    dataset: { subtab }, classList: createClassList(), attributes: {},
    setAttribute(name, value) { this.attributes[name] = value; },
    removeAttribute(name) { delete this.attributes[name]; },
  }));
  const sections = [...primary.map(x => x.dataset.tab), ...secondary.map(x => x.dataset.subtab)].map(tab => ({
    id: "tab-" + tab, classList: createClassList(),
  }));
  const document = {
    querySelectorAll(selector) {
      if (selector === ".nav[data-tab]") return primary;
      if (selector === ".nav-sub[data-subtab]") return secondary;
      if (selector === ".section") return sections;
      throw new Error("Unexpected selector: " + selector);
    },
  };
  const source = script.slice(start, end) + "\nglobalThis.__activateTab = activateTab;";
  const context = vm.createContext({ document, Object, String });
  vm.runInContext(source, context, { timeout: 10000 });
  for (const [view, expectedPrimary, expectedSection] of [
    ["teams", "members", "teams"], ["roles", "roles", "roles"],
    ["unknown-items", "unknown-items", "unknown-items"],
    ["audit", "overview", "audit"], ["license", "overview", "license"],
  ]) {
    context.__activateTab(view);
    assert.equal(primary.find(x => x.classList.contains("active"))?.dataset.tab, expectedPrimary);
    assert.equal(sections.find(x => x.classList.contains("active"))?.id, "tab-" + expectedSection);
    const activeSecondary=secondary.find(x => x.classList.contains("active"));
    if (view === "audit" || view === "license" || view === "teams") {
      assert.equal(activeSecondary?.dataset.subtab, view);
      assert.equal(secondary.find(x => x.dataset.subtab === view)?.attributes["aria-current"], "page");
    } else assert.equal(activeSecondary, undefined);
  }
});

test("Operations filter controls contain no hidden inert Apply action", () => {
  const admin = read("countflow-admin.html");
  assert.doesNotMatch(admin, /id="applyOperationFilters"/);
  assert.match(admin, /\$\('resetOperationFilters'\)\.onclick=/);
  assert.match(admin, /operationSearch'\)\.addEventListener\('input'/);
  assert.match(admin, /operationStatus'\)\.addEventListener\('change'/);
});
test("opening the audit contextual destination refreshes the current project audit log", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /if\(tab==='audit'\)loadAudit\(\)\.catch\(e=>fail\('تعذر تحديث سجل التدقيق',e\)\)/);
  assert.match(admin, /async function loadAudit\(\)[\s\S]*?from\('count_audit_log'\)[\s\S]*?eq\('project_id',state\.project\.id\)/);
});



test("operation task creator binds an optional site to the selected existing branch", () => {
  const admin = read("countflow-admin.html");
  const migration = read("database/migrations/20261202100000_countflow_operation_site_and_member_kpis_v1.sql");
  const branchMigration = read("database/migrations/20261202150000_countflow_task_branch_identity_rpc_v1.sql");
  const creatorStart = admin.indexOf("function renderTaskLocationOptions()");
  const creatorEnd = admin.indexOf("function renderOperationCreateOptions()", creatorStart);
  assert.ok(creatorStart >= 0 && creatorEnd > creatorStart);
  const resolver = admin.slice(creatorStart, creatorEnd);
  assert.match(admin, /id="taskBranchLocation" required><option value="">اختر الفرع/);
  assert.match(admin, /id="taskSiteLocation"/);
  assert.match(resolver, /x\.parent_id===branch\.id/);
  assert.match(resolver, /\['site','store','warehouse'\]/);
  assert.match(resolver, /branches\.find\(x=>x\.id===branchInput\.value\)/);
  assert.match(admin, /p_site_location_id:\$\('taskSiteLocation'\)\.value\|\|null/);
  assert.match(admin, /db\.rpc\('count_create_task_for_client_v3',payload\)/);
  assert.match(migration, /FOREIGN KEY \(site_location_id, project_id\)/);
  assert.match(migration, /SITE_NOT_IN_SELECTED_BRANCH/);
  assert.match(branchMigration, /count_create_task_for_client_v3/);
  assert.match(branchMigration, /BRANCH_NOT_FOUND_OR_NOT_IN_CLIENT/);
  assert.match(branchMigration, /FOR SHARE/);
  assert.match(migration, /count_sessions_site_project_fk_idx/);
});

test("operation monitoring keeps KPIs and team metrics in merged Edit without a scan-history ledger", () => {
  const admin = read("countflow-admin.html");
  const migration = read("database/migrations/20261202100000_countflow_operation_site_and_member_kpis_v1.sql");
  const branchMigration = read("database/migrations/20261202150000_countflow_task_branch_identity_rpc_v1.sql");
  const sqlTest = read("tests/operations-site-and-member-kpis-rollback.sql");
  assert.match(admin, /id="operationEditKpiPanel"/);
  assert.match(admin, /id="operationProgressBar"/);
  assert.match(admin, /id="operationTeamKpiModal"/);
  assert.match(admin, /async function loadOperationMetrics\(/);
  assert.match(admin, /async function loadOperationMemberKpis\(/);
  assert.match(admin, /count_operation_member_kpis/);
  assert.doesNotMatch(admin, /id="operationRecentEntries"|id="operationEntryLedger"|id="operationEntryTable"/);
  assert.doesNotMatch(admin, /loadOperationRecentEntries|operationRecentEntries|operationEntryLedger/);
  assert.match(migration, /count\(DISTINCT e\.product_id\)::bigint AS counted_products/);
  assert.match(migration, /SECURITY INVOKER/);
  assert.match(migration, /SESSION_NOT_FOUND_OR_FORBIDDEN/);
  assert.ok(sqlTest.trimEnd().endsWith("ROLLBACK;"));
  assert.match(sqlTest, /SITE_NOT_IN_SELECTED_BRANCH/);
  assert.match(sqlTest, /42501/);
  assert.match(sqlTest, /count_transition_session\(v_session,'active'\)/);
  assert.match(sqlTest, /count_transition_session\(v_session,'paused'\)/);
  assert.match(sqlTest, /SESSION_CLOSE_REQUIRES_LATEST_APPROVED_RECONCILIATION/);
});

test("operation member KPI reads are scoped to the selected operation and stale responses are ignored", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /async function loadOperationMemberKpis\(\)[\s\S]*?count_operation_member_kpis[\s\S]*?p_session_id:s\.id/);
  assert.match(admin, /state\.operationMemberKpisRequestToken/);
  assert.match(admin, /state\.selectedSession\?\.id!==s\.id/);
  assert.match(admin, /async function openOperationTeamKpiModal\(\)[\s\S]*?state\.operationManageProjects\?\.has\(s\.project_id\)/);
});

test("operation results remain in Preview while merged Edit contains no duplicate scan ledger", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /id="tab-operation-preview"/);
  assert.match(admin, /id="operationPreviewTable"/);
  assert.match(admin, /data-operation-preview=/);
  assert.match(admin, /data-operation-edit=/);
  for (const retired of ["operationRecentEntries","operationEntryLedger","operationEntryTable","operationEntriesPrev","operationEntriesNext"]) {
    assert.doesNotMatch(admin, new RegExp('id="' + retired + '"'));
    assert.doesNotMatch(admin, new RegExp(retired));
  }
  assert.doesNotMatch(admin, /loadOperationRecentEntries/);
});

test("first task creation atomically materializes every active client item mapping in its workspace", () => {
  const admin = read("countflow-admin.html");
  const migration = read("database/migrations/20261202120000_countflow_sync_client_catalog_on_task_create_v1.sql");
  const sqlTest = read("tests/client-catalog-auto-sync-rollback.sql");
  assert.match(migration, /FUNCTION counting_private\.sync_client_catalog_to_project/);
  assert.match(migration, /CLIENT_CATALOG_HAS_DUPLICATE_IDENTITIES/);
  assert.match(migration, /PROJECT_PRODUCT_IDENTITY_CONFLICT/);
  assert.match(migration, /PROJECT_CATALOG_ATTACHMENT_BLOCKED_DURING_OPEN_SESSION/);
  assert.match(migration, /pg_advisory_xact_lock/);
  assert.match(migration, /expected_qty,[\s\S]*?NULL/);
  assert.match(migration, /counting_private\.sync_client_catalog_to_project\(p_client_id,v_project_id\)/);
  assert.match(migration, /client_products_attached/);
  assert.match(migration, /REVOKE ALL ON FUNCTION counting_private\.sync_client_catalog_to_project/);
  assert.match(admin, /client_products_available/);
  assert.match(admin, /client_products_attached/);
  assert.match(admin, /client_products_already_linked/);
  assert.match(admin, /تم تجهيز '\+available\.toLocaleString/);
  assert.match(sqlTest, /count_upsert_items_chunk/);
  assert.match(sqlTest, /count_create_task_for_client_v2/);
  assert.match(sqlTest, /expected_qty IS NULL/);
  assert.match(sqlTest, /ROLLBACK;/);
  assert.ok(sqlTest.trimEnd().endsWith("ROLLBACK;"));
});

test("client product import retains bounded chunking for 50k item files", () => {
  const admin = read("countflow-admin.html");
  const migration = read("database/migrations/20261202120000_countflow_sync_client_catalog_on_task_create_v1.sql");
  assert.match(admin, /const CF_MAX_ITEM_ROWS=250000/);
  assert.match(admin, /pending\.length>=500/);
  assert.match(migration, /count_client_products cp[\s\S]*?JOIN public\.count_catalog_products c/);
  assert.match(migration, /INSERT INTO public\.count_products/);
});




test("client catalog Import marks committed data separately from a failed follow-up UI refresh", () => {
  const admin = read("countflow-admin.html");
  const start = admin.indexOf("async function commitClientCatalogImport()");
  const end = admin.indexOf("function resetProductImport()", start);
  assert.ok(start >= 0 && end > start);
  const importer = admin.slice(start, end);
  assert.ok(importer.includes("importRowsCommitted=false"));
  assert.ok(importer.includes("importRowsCommitted=true;"));
  assert.ok(importer.includes("if(importRowsCommitted){"));
  assert.ok(importer.includes("اكتمل حفظ بيانات الاستيراد. تعذر تحديث عرض الدليل فقط"));
  assert.ok(importer.includes("تعذر استكمال استيراد الأصناف"));
  assert.ok(admin.includes("async function commitClientCatalogChunk(rows,clientId)"));
  assert.ok(admin.includes("db.rpc('count_upsert_items_chunk'"));
  assert.ok(importer.includes("pending.length>=500"));
  assert.ok(importer.includes("await commitClientCatalogChunk(chunk,client?.id||null)"));
});

test("institution Import button routes the selected global-catalog scope to the client importer", () => {
  const admin = read("countflow-admin.html");
  for (const id of ["catalogImportOpen", "clientCatalogImportFile", "clientCatalogImportPreview", "clientCatalogImportCommit"]) {
    assert.ok(admin.includes('id="' + id + '"'));
  }
  const start = admin.indexOf("function openItemsImportModal()");
  const end = admin.indexOf("function closeItemsImportModal()", start);
  assert.ok(start >= 0 && end > start);
  const route = admin.slice(start, end);
  assert.ok(route.includes("state.catalogView==='project'"));
  assert.ok(route.includes("clientCatalogImportContext"));
  assert.ok(route.includes("state.catalogClientId"));
  assert.ok(admin.includes("$('catalogImportOpen').onclick=openItemsImportModal"));
});

test("50k client import E2E contract validates chunking, existing-identity reuse and idempotent replay", () => {
  const e2e = read("tests/e2e/smoke.spec.ts");
  const sql = read("tests/client-catalog-import-50k-rollback.sql");
  assert.ok(e2e.includes("real Import button streams 50,000 CSV rows through 100 bounded RPC calls"));
  assert.ok(e2e.includes("clientCatalogImportPreview"));
  assert.ok(e2e.includes("clientCatalogImportCommit"));
  assert.ok(e2e.includes("expect(firstRun.calls).toBe(100)"));
  assert.ok(e2e.includes("expect(secondRun.updated).toBe(50000)"));
  assert.ok(sql.trimEnd().endsWith("ROLLBACK;"));
  for (const contract of [
    "count_upsert_items_chunk",
    "count_create_task_for_client_v2",
    "v_total_processed<>50000",
    "client_products_attached",
    "expected_qty IS NULL",
    "client_products_already_linked",
  ]) assert.ok(sql.includes(contract), "50k SQL E2E contract missing: " + contract);
});



test("50k live catalog E2E fixture isolates every identity and records rollback evidence", () => {
  const sql = read("tests/client-catalog-import-50k-rollback.sql");
  assert.match(sql, /SET LOCAL statement_timeout='600s'/);
  assert.match(sql, /v_sku_prefix:='QA50K-SKU-'/);
  assert.match(sql, /v_client_sku_prefix:='CAR-50K-'/);
  assert.match(sql, /v_barcode_prefix:=lpad\(mod\(abs\(hashtextextended\(gen_random_uuid\(\)::text,0\)\),10000000\)/);
  assert.match(sql, /'canonical_sku',v_sku_prefix\|\|lpad\(row_num::text,6,'0'\)/);
  assert.match(sql, /'client_sku',v_client_sku_prefix\|\|lpad\(row_num::text,6,'0'\)/);
  assert.match(sql, /'QA50K_FINAL_RESULT/);
  assert.doesNotMatch(sql, /200000000000|QA50K-SKU-000002|CAR-50K-000002/);
  assert.ok(sql.trimEnd().endsWith("ROLLBACK;"));
});

test("Client Balance export is limited to counted rows from the latest approved run in the current task", () => {
  const source = read("functions/counting-export-session/index.ts");
  const start = source.indexOf('if (scope === "client_balance")');
  const end = source.indexOf("// Count the large relations before allocating their result arrays.", start);
  assert.ok(start >= 0 && end > start, "Client Balance path must be isolated before the full operational export");
  const client = source.slice(start, end);
  assert.match(client, /session\.status !== "completed"/);
  assert.match(client, /latestRun\.status !== "approved"/);
  assert.match(client, /count_reconciliation_lines/);
  assert.match(client, /\[\["run_id","eq",latestRun\.id\]\]/);
  assert.match(client, /line\.counted_quantity!==null/);
  assert.match(client, /line\.counted_quantity!==undefined/);
  assert.match(client, /line\.result_status!=="not_counted"/);
  assert.match(client, /CLIENT_BALANCE_NO_COUNTED_RESULTS/);
  assert.match(client, /countedProductIds/);
  assert.match(client, /\["id","in",countedProductIds\]/);
  assert.match(client, /prior_session_balances_included:false/);
  assert.match(client, /expected_balances_exported:false/);
  assert.match(client, /مواضع الجرد التي لها كمية معدودة/);
  assert.doesNotMatch(client, /from\("count_expected_balances"\)/);
});


test("G19A separates geographic branches from the shared branch-scoped internal location editor", () => {
  const admin=read("countflow-admin.html");
  const migration=read("database/migrations/20261202140000_countflow_client_branch_name_integrity_v1.sql");
  const taskMigration=read("database/migrations/20261202150000_countflow_task_branch_identity_rpc_v1.sql");
  const sql=read("tests/client-locations-and-task-branch-rollback.sql");
  assert.doesNotMatch(admin,/data-subtab="locations"/);
  assert.match(admin,/data-client-locations=/);
  assert.match(admin,/فروع العميل الجغرافية — لا تُعدّل من هنا/);
  assert.match(admin,/المواقع الداخلية لهذا الفرع/);
  assert.match(admin,/id="cfClientBranchForm"/);
  assert.match(admin,/id="cfClientGeographicBranches"/);
  assert.match(admin,/function renderLocationTreeEditor\(container,branchId,options=\{\}\)/);
  assert.match(admin,/locationBranchDescendants\(rows,branchId\)/);
  assert.match(admin,/const branchPinned=Boolean\(options\.branchId\)/);
  assert.match(admin,/internalFormAllowed=\(\)=>Boolean\(canAddLocations&&selectedBranchId\(\)\)/);
  assert.match(admin,/الموقع الأب خارج الفرع المحدد؛ لم يتم حفظ أي تغيير/);
  assert.match(admin,/importScope=\[locations\.find\(row=>row\.id===importBranchId\),\.\.\.locationBranchDescendants\(locations,importBranchId\)\]/);
  assert.match(admin,/id="cfClientLocationImportFile"/);
  assert.match(admin,/Papa\.parse\(await file\.text\(\)/);
  assert.match(admin,/XLSX\.read\(await file\.arrayBuffer\(\)/);
  assert.match(admin,/writeClientAudit\(clientId,'location\.created','location',data\.id/);
  assert.match(admin,/async function operationEditRefreshLocationEditor\(\)/);
  assert.match(admin,/openClientLocations\(clientId,\{forTask:true,projectId,branchId\}\)/);
  assert.match(admin,/حدد الفرع أولاً لعرض المواقع الداخلية\. لا يتم استخدام كل مواقع المشروع كبديل/);
  assert.match(admin,/id="operationEditInternalLocations"/);
  assert.match(migration,/CREATE UNIQUE INDEX IF NOT EXISTS count_locations_project_branch_name_uq/);
  assert.match(sql,/unique_violation/);
  assert.match(sql,/SITE_NOT_IN_SELECTED_BRANCH/);
  assert.match(taskMigration,/count_create_task_for_client_v3/);
  assert.match(taskMigration,/BRANCH_NOT_FOUND_OR_NOT_IN_CLIENT/);
  assert.ok(sql.trimEnd().endsWith("ROLLBACK;"));
});

test("all project branches and sites are loaded beyond the first PostgREST page", () => {
  const admin = read("countflow-admin.html");
  const loader = admin.slice(admin.indexOf("async function loadProjectLocations"),admin.indexOf("async function loadProjectData"));
  assert.match(loader,/const rows=\[\],pageSize=500;let offset=0/);
  assert.match(loader,/\.range\(offset,offset\+pageSize-1\)/);
  assert.match(loader,/if\(page.length<pageSize\)break/);
  assert.match(admin,/const children=locations\.filter\(x=>x\.parent_id===branch\.id&&\['site','store','warehouse'\]\.includes\(x\.location_type\)\)/);
});

test("client UI does not expose internal implementation notes as user-facing helper text", () => {
  const admin = read("countflow-admin.html");
  assert.doesNotMatch(admin, /المستخدم الذي لا يحمل صلاحية count\.entry\.create/);
  assert.match(admin, /INTERNAL ENGINEERING CONTEXT — NEVER RENDER AS USER-FACING COPY/);
  for (const phrase of [
    "صلاحية المالك تُثبت من قاعدة البيانات",
    "النتائج محمّلة من قاعدة البيانات بصفحات",
    "سيحدد النظام وجهة الاستيراد وفق سجل العرض المحدد",
    "يُنفذ الاستيراد عبر دفعات CountFlow المعتمدة",
    "ستُستخدم مساحة بيانات العميل عند حفظ المهمة الأولى",
    "حساب Auth مؤكد",
  ]) assert.ok(!admin.includes(phrase), "Internal implementation copy leaked into UI: " + phrase);
  assert.doesNotMatch(admin, /RPC\s+(?:معتمد|داخلي)/i);
  assert.doesNotMatch(admin, /إرشادات للمساعد|تعليمات للمبرمج|ملاحظات للمطور/i);
});


test("operation supervisor KPI visibility matches the database supervisor authorization boundary", () => {
  const admin = read("countflow-admin.html");
  const migration = read("database/migrations/20261202100000_countflow_operation_site_and_member_kpis_v1.sql");
  const branchMigration = read("database/migrations/20261202150000_countflow_task_branch_identity_rpc_v1.sql");
  assert.match(admin, /db\.rpc\('count_my_project_workflow_permissions'\)/);
  assert.match(admin, /state\.operationManageProjects=new Set\(projects\.filter\(project=>hasProjectPermission\(project\.id,'operation\.manage'\)\)/);
  assert.match(admin, /const canReadKpi=Boolean\(state\.platformOwner\|\|state\.memberManageProjects\?\.has\(project\.id\)\|\|state\.operationManageProjects\?\.has\(project\.id\)\|\|state\.operationEditAssignedSupervisor\)/);
  assert.match(admin, /operationTeamKpiOpen'\)\.hidden=!canReadKpi/);
  assert.match(admin, /async function openOperationTeamKpiModal\(\)[\s\S]*?state\.operationManageProjects\?\.has\(s\.project_id\)/);
  assert.match(migration, /counting_private\.is_supervisor\(v_project_id\)/);
});


test("project delete audit trigger does not insert a child row after its parent is deleted", () => {
  const migration = read("database/migrations/20261202180000_countflow_project_delete_audit_fk_guard_v1.sql");
  const sql = read("tests/project-delete-audit-rollback.sql");
  assert.match(migration, /TG_TABLE_NAME='count_projects' AND TG_OP='DELETE'/);
  assert.match(migration, /RETURN OLD;/);
  assert.match(migration, /count_audit_log\.project_id/);
  assert.match(sql, /DELETE FROM public\.count_projects WHERE id=v_project AND client_id=v_client/);
  assert.match(sql, /DELETE FROM public\.count_clients WHERE id=v_client/);
  assert.ok(sql.trimEnd().endsWith("ROLLBACK;"));
});


test("application access is permission-driven rather than hard-coded to role enum values", () => {
  const counter = read("countflow.html");
  const supervisor = read("Countflow-supervisor.html");
  const monitoring = read("countflow-control.html");
  assert.ok(counter.includes("count_my_project_app_memberships',{p_permission_code:'app.counter.access'"));
  assert.ok(supervisor.includes("count_my_project_app_memberships',{p_permission_code:'app.supervisor.access'"));
  assert.ok(supervisor.includes("count_mission_team_candidates"));
  assert.ok(supervisor.includes("p_session_id:session.id"));
  assert.ok(monitoring.includes("count_my_project_app_memberships',{p_permission_code:'app.monitoring.access'"));
  assert.doesNotMatch(counter, /\.eq\('role','counter'\)/);
  assert.doesNotMatch(supervisor, /x\.role==='supervisor'/);
  assert.doesNotMatch(monitoring, /\.eq\('role','auditor'\)/);
});

test("Counter can enter an empty workspace when app membership RPC is empty without weakening account or count-entry permission gates", () => {
  const counter = read("countflow.html");
  assert.match(counter, /from\('count_user_accounts'\)\.select\('status'\)\.eq\('user_id',user\.id\)\.maybeSingle\(\)/);
  assert.match(counter,/accountRow\?\.status!=='active'/);
  assert.match(counter, /from\('count_members'\)[\s\S]*?\.eq\('user_id',user\.id\)\.eq\('status','active'\)/);
  assert.match(counter, /activateEmptyCounterWorkspace/);
  assert.match(counter, /member\?\.app_permission==='app\.counter\.access'/);
  assert.match(counter, /member\?\.app_permission!=='app\.counter\.access'/);
  assert.match(counter, /لا توجد عمليات مسندة إليك حالياً/);
  assert.match(counter, /count_my_project_app_memberships/);
});

test("monitor-only project roles see the live-monitoring label rather than an administration label", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /monitorOnly=a\.some\(x=>x\.controlRead\)&&!hasOperationScope/);
  assert.match(admin, /operationsLabel=monitorOnly\?'المراقبة اللحظية':'إدارة العمليات'/);
  assert.match(admin, /لا تتضمن هذه الشاشة إدارة الفريق أو تعديل العمليات/);
});

test("admin role management is separated from user and membership management", () => {
  const admin = read("countflow-admin.html");
  assert.ok(admin.includes('id="roleManagementPanel"'));
  assert.ok(admin.includes('id="rolesNav"'));
  assert.ok(admin.includes('id="tab-roles"'));
  assert.doesNotMatch(admin, /id="openRoleManagementModal"/);
  assert.ok(admin.includes('id="memberCreateOpen"'));
  assert.ok(admin.includes('id="memberCreateModal"'));
  assert.ok(admin.includes('id="memberTable"'));
  assert.ok(admin.includes("count_my_project_admin_memberships"));
  assert.ok(admin.includes("count_project_member_directory_v2"));
  assert.ok(admin.includes("application_permissions"));
  assert.ok(admin.includes("count_update_project_member_role"));
  assert.ok(admin.includes("count_project_assignable_roles"));
  assert.ok(admin.includes("data-manage-role"));
  assert.ok(admin.includes("data-manage-action=\"save-member-role\""));
  assert.doesNotMatch(admin, /<details id="roleManagementPanel"/);
  assert.match(admin, /<button class="nav-sub" data-subtab="teams"/);
  assert.doesNotMatch(admin, /id="memberUsername"/);
});

test("platform owner bypasses all Admin workflow permission gates; scoped users receive independent action controls", () => {
  const admin = read("countflow-admin.html");
  assert.ok(admin.includes("if(state.platformOwner)return true;"));
  assert.ok(admin.includes("function hasProjectPermission(projectId,permissionCode)"));
  assert.ok(admin.includes("function canManageSessionAction(projectId,action)"));
  assert.ok(admin.includes("start:'operation.manage'"));
  assert.ok(admin.includes("approve:'reconciliation.approve'"));
  assert.ok(admin.includes("'generate-recounts':'reconciliation.approve'"));
  assert.ok(admin.includes("hasProjectPermission(session.project_id,'team.manage')"));
  assert.ok(admin.includes("hasProjectPermission(session.project_id,'reconciliation.approve')"));
  assert.ok(admin.includes("hasProjectPermission(session.project_id,'alerts.manage')"));
  assert.ok(admin.includes("hasProjectPermission(session.project_id,'device.manage')"));
  assert.ok(admin.includes("if(!canManageSessionAction(s.project_id,action))return notify"));
  assert.ok(admin.includes("if(!hasProjectPermission(state.workflowData?.session?.project_id,'team.manage'))return notify"));
  assert.ok(admin.includes("if(!hasProjectPermission(state.workflowData?.session?.project_id,'reconciliation.approve'))return notify"));
  assert.ok(admin.includes("if(!hasProjectPermission(state.workflowData?.session?.project_id,'alerts.manage'))return notify"));
  assert.ok(admin.includes("if(!session||!hasProjectPermission(session.project_id,'device.manage'))return notify"));
  assert.ok(admin.includes("async function loadProjectWorkflowPermissions(expectedRequestToken=null)"));
  assert.ok(admin.includes("count_my_project_workflow_permissions"));
});

test("workflow data reads are permission-scoped and expose unavailable sections instead of falsely empty data", () => {
  const admin = read("countflow-admin.html");
  assert.ok(admin.includes("const canReadReconciliation=Boolean(state.platformOwner||flags.operationManage||flags.reconciliationRead||flags.reconciliationApprove||flags.controlRead)"));
  assert.ok(admin.includes("const canReadTasks=Boolean(state.platformOwner||flags.reconciliationRead||flags.reconciliationApprove||flags.teamManage||flags.controlRead)"));
  assert.ok(admin.includes("const canReadAlerts=Boolean(state.platformOwner||flags.alertsManage||flags.controlRead)"));
  assert.ok(admin.includes("const canReadDevices=Boolean(state.platformOwner||flags.deviceManage||flags.teamRead||flags.teamManage||flags.controlRead)"));
  assert.ok(admin.includes("لا تتضمن صلاحيات هذا المستخدم عرض التنبيهات"));
});

test("permission-driven session RPC and RLS migrations preserve owner bypass and distinct workflow scopes", () => {
  const workflow = read("database/migrations/20261203170437_countflow_permission_driven_session_workflow_v1.sql");
  const readScope = read("database/migrations/20261203171108_countflow_permission_workflow_reconciliation_read_v2.sql");
  for (const code of ["operation.manage","reconciliation.approve","team.manage","alerts.manage","device.manage"]) assert.ok(workflow.includes(code));
  assert.ok(workflow.includes("REVOKE ALL ON FUNCTION public.count_my_project_workflow_permissions() FROM PUBLIC, anon"));
  assert.ok(workflow.includes("TO authenticated, service_role"));
  assert.ok(workflow.includes("count_recount_tasks_read"));
  assert.ok(workflow.includes("count_alerts_read"));
  assert.ok(readScope.includes("counting_private.has_project_permission(project_id,'operation.manage')"));
});

test("user and role editors hide project assignment from fresh account creation", () => {
  const admin=read("countflow-admin.html");
  for(const id of ["roleManagementPanel","memberCreateModal"]) {
    assert.match(admin,new RegExp('id="'+id+'" class="dialog-backdrop hidden" role="dialog" aria-modal="true" aria-hidden="true"'));
  }
  assert.match(admin,/function openWorkspaceDialog\(/);
  assert.match(admin,/function closeWorkspaceDialog\(/);
  assert.match(admin,/function syncRoleScopeGuidance\(/);
  assert.match(admin,/roleClientScope.*عام — لجميع العملاء والتكليفات/s);
  assert.match(admin,/الدور عام ومستقل عن أي عميل أو تكليف/);
  assert.match(admin,/client_id:roleClientId\|\|null/);
  assert.match(admin,/id="memberCreateProjectField" class="field full hidden"/);
  assert.match(admin,/id="memberCreateProject"/);
  assert.match(admin,/memberCreateProjectField.*classList\.toggle\('hidden',!memberCreateExistingAccount\)/);
  assert.doesNotMatch(admin,/ربط بتكليف \(اختياري\)/);
  assert.doesNotMatch(admin,/إنشاء الحساب دون ربط حالي/);
  assert.doesNotMatch(admin,/حساب مستقل بلا عضوية مشروع/);
  assert.doesNotMatch(admin,/لن يستطيع دخول أي تطبيق تشغيلي حتى يتم ربطه لاحقاً بعضوية نشطة/);
  assert.match(admin,/سيُنشأ الحساب نشطًا \(متاحًا\) ويمكنه تسجيل الدخول فورًا/);
  assert.match(admin,/لا توجد صلاحيات تطبيق محددة في الدور الحالي/);
  assert.match(admin,/count_user_directory/);
  assert.match(admin,/function renderAccountDirectory\(/);
  assert.match(admin,/data-user-manage=/);
  assert.match(admin,/openWorkspaceDialog\('memberCreateModal','memberName'\)/);
  assert.match(admin,/openWorkspaceDialog\('roleManagementPanel',mode==='system'\?'rolePermissionOptions':'customRoleName'\)/);
});

test("Owner can create and manage a standalone account when there are no clients or projects", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /state\.platformOwner\|\|memberCreationProjects\(\)\.length>0/);
  assert.match(admin, /if\(!targetProjectId&&!state\.platformOwner\)/);
  assert.match(admin, /\?db\.rpc\('count_user_directory'\)/);
  assert.match(admin, /count_user_accounts/);
  assert.match(admin, /id="memberCreateFields"/);
  assert.doesNotMatch(admin, /لا يوجد عميل نشط حتى الآن/);
  assert.doesNotMatch(admin, /لن يُنشأ حساب دون ربطه بملف تكليف/);
  assert.match(admin, /account_only/);
  assert.match(admin, /data-manage-action="account-status"/);
  assert.match(admin, /data-manage-action="reset-account-password"/);
});

test("owner may use a client-scoped custom role only when linking an account to a project for that same client", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin,/db\.rpc\('count_project_assignable_roles',\{p_project_id:project\.id\}\)/);
  assert.match(admin,/role\.client_id===null\|\|Boolean\(project&&role\.client_id===project\.client_id\)/);
  assert.match(admin,/selectedRole\.client_id!==targetProject\.client_id/);
  assert.match(admin,/role\.client_id\?' · مخصص للعميل':' · عام'/);
});

test("project association is optional at account creation and can be attached later without a new identity", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /const targetProjectId=\$\('memberCreateProject'\)\.value\|\|null/);
  assert.match(admin, /\.\.\.\(targetProjectId\?\{project_id:targetProjectId\}:\{\}\)/);
  assert.match(admin, /memberCreateExistingAccount/);
  assert.match(admin, /openMemberCreateDialog\(entityId\)/);
  assert.match(admin, /memberCreateExistingAccount\?\.email/);
  assert.match(admin, /data-manage-action="attach-project"/);
  assert.match(admin, /membership_reused/);
  assert.match(admin, /account_reused/);
  assert.doesNotMatch(admin.slice(admin.indexOf("async function openMemberCreateDialog"),admin.indexOf("async function loadRoleCatalog")), /if\(!projects\.length\)\s*\{/);
});

test("changing an account default role never overwrites project-specific membership roles", () => {
  const migration = read("database/migrations/20261204173000_countflow_separate_account_default_and_membership_roles_v1.sql");
  const start = migration.indexOf("CREATE OR REPLACE FUNCTION public.count_set_user_default_role");
  const end = migration.indexOf("$function$;", start);
  assert.ok(start >= 0 && end > start);
  const fn = migration.slice(start, end);
  assert.match(fn,/UPDATE public\.count_user_accounts/);
  assert.doesNotMatch(fn,/UPDATE public\.count_members/);
  assert.match(fn,/membership_roles_unchanged',true/);
  assert.match(fn,/count_user_audit_log/);
  const admin = read("countflow-admin.html");
  assert.match(admin,/تم حفظ الدور الافتراضي للحساب\. أدوار عضوياته تظل مستقلة حسب كل تكليف/);
  assert.doesNotMatch(admin,/تطبيقه على عضويات التكليف الحالية/);
});

test("application-permission columns exclude paused project memberships while preserving active account-default roles", () => {
  const migration = read("database/migrations/20261204172414_countflow_account_directory_effective_application_permissions_v1.sql");
  assert.match(migration,/membership\.status='active'/);
  assert.match(migration,/WHERE m\.status='active'[\s\S]*?counting_private\.is_countflow_account_active\(m\.user_id\)/);
});

test("account table privilege hardening removes direct client writes while preserving read-only access", () => {
  const migration = read("database/migrations/20261204101500_countflow_account_table_privilege_hardening_v1.sql");
  assert.match(migration,/REVOKE ALL ON TABLE public\.count_user_accounts FROM PUBLIC, anon, authenticated/);
  assert.match(migration,/REVOKE ALL ON TABLE public\.count_user_audit_log FROM PUBLIC, anon, authenticated/);
  assert.match(migration,/GRANT SELECT ON TABLE public\.count_user_accounts TO authenticated/);
  assert.match(migration,/GRANT SELECT ON TABLE public\.count_user_audit_log TO authenticated/);
});

test("standalone accounts and reusable global roles are protected by database RLS and owner-only RPCs", () => {
  const migration = read("database/migrations/20261204100000_countflow_account_first_user_identity_v1.sql");
  for (const table of ["count_user_accounts","count_user_audit_log"]) {
    assert.match(migration,new RegExp("CREATE TABLE IF NOT EXISTS public\\."+table));
    assert.match(migration,new RegExp("ALTER TABLE public\\."+table+" ENABLE ROW LEVEL SECURITY"));
  }
  assert.match(migration,/counting_private\.is_countflow_account_active/);
  assert.match(migration,/CREATE OR REPLACE FUNCTION public\.count_user_directory/);
  assert.match(migration,/CREATE OR REPLACE FUNCTION public\.count_set_user_default_role/);
  assert.match(migration,/CREATE OR REPLACE FUNCTION public\.count_set_user_account_status/);
  assert.match(migration,/client_id IS NULL AND is_system = false AND scope = 'project'/);
  assert.match(migration,/count_members_read/);
  assert.match(migration,/CANNOT_REMOVE_LAST_ACTIVE_PROJECT_SUPERVISOR/);
  assert.match(migration,/INSERT INTO public\.count_user_accounts/);
  assert.match(migration,/counting_private\.has_client_permission/);
  assert.match(migration,/counting_private\.is_countflow_account_active\(m\.user_id\)/);
  assert.match(migration,/count_project_count_capable_members/);
  assert.match(migration,/TEAM_MEMBERS_MUST_BE_ACTIVE_COUNT_CAPABLE_IN_SAME_PROJECT/);
  assert.match(migration,/OPERATION_MEMBERS_MUST_BE_ACTIVE_IN_PROJECT/);
  assert.match(migration,/counting_private\.is_countflow_account_active\(m\.user_id\)/);
  assert.match(migration,/CASE WHEN counting_private\.is_countflow_account_active\(m\.user_id\) THEN m\.status ELSE 'paused' END/);
  assert.match(migration,/CREATE OR REPLACE FUNCTION public\.count_is_member/);
  assert.match(migration,/CREATE OR REPLACE FUNCTION public\.count_my_project_app_memberships/);
  assert.match(migration,/AND counting_private\.is_countflow_account_active\(\(SELECT auth\.uid\(\)\)\)/);
  assert.match(migration,/CREATE OR REPLACE FUNCTION counting_private\.is_my_countflow_account_active/);
  assert.match(migration,/CREATE OR REPLACE FUNCTION counting_private\.is_project_account_active/);
  assert.match(migration,/GRANT EXECUTE ON FUNCTION counting_private\.is_my_countflow_account_active\(\) TO authenticated/);
  assert.match(migration,/GRANT EXECUTE ON FUNCTION counting_private\.is_project_account_active\(uuid,uuid\) TO authenticated/);
  assert.match(migration,/GRANT SELECT ON public\.count_user_accounts TO authenticated/);
  assert.doesNotMatch(migration,/GRANT INSERT, UPDATE ON public\.count_user_accounts TO authenticated/);
});

test("account-first provisioning skips UUID profile lookup when Auth identity does not yet exist", () => {
  const source = read("functions/counting-provision-member/index.ts");
  const helperStart = source.indexOf("async function ensureAuthIdentity(");
  const helperEnd = source.indexOf("\nasync function cleanupNewIdentity", helperStart);
  assert.ok(helperStart >= 0 && helperEnd > helperStart);
  const helper = source.slice(helperStart, helperEnd);
  assert.match(helper, /knownAuthUser === undefined/);
  assert.match(helper, /: knownAuthUser/);

  const accountStart = source.indexOf("// Account-first path:");
  const projectMembershipStart = source.indexOf("\n    if (!username)", accountStart);
  assert.ok(accountStart >= 0 && projectMembershipStart > accountStart);
  const accountOnly = source.slice(accountStart, projectMembershipStart);
  assert.match(accountOnly, /const existingAuthUser = await findAuthUserByEmail\(admin, email\)/);
  assert.match(accountOnly, /let existingAccount: \{ user_id: string; status: string \} \| null = null/);
  assert.match(accountOnly, /if \(existingAuthUser\) \{[\s\S]*?\.eq\("user_id", existingAuthUser\.id\)\.maybeSingle\(\)/);
  assert.match(accountOnly, /ensureAuthIdentity\(admin, email, password, displayName, existingAuthUser\)/);
  assert.doesNotMatch(accountOnly, /\.eq\("user_id",[^\n]*\|\|\s*""/);
});

test("account provisioning supports no-project creation and audited account-level operations", () => {
  const source = read("functions/counting-provision-member/index.ts");
  assert.match(source,/if \(!projectId\)/);
  assert.match(source,/account_only: true/);
  assert.match(source,/count_user_accounts/);
  assert.match(source,/action === "set_account_status"/);
  assert.match(source,/memberType === "account"/);
  assert.match(source,/account\.password_reset/);
  assert.match(source,/project_id: projectId/);
});

test("default system auditor receives only the Admin monitoring screen and no separate monitoring app", () => {
  const migration = read("database/migrations/20261203162731_countflow_system_auditor_admin_monitoring_only_v1.sql");
  assert.match(migration, /role_key\s*=\s*'auditor'/);
  assert.match(migration, /permission_code IN \('operation\.read', 'team\.read', 'app\.monitoring\.access'\)/);
  assert.match(migration, /'app\.admin\.access'/);
  assert.match(migration, /'control\.read'/);
  assert.match(migration, /count_members/);
});

test("unlink_membership is owner-or-team.manage scoped, closes active assignments, preserves member status and protects owner/supervisor invariants", () => {
  const source = read("functions/counting-provision-member/index.ts");
  const start = source.indexOf('if (action === "unlink_membership")');
  const end = source.indexOf('if (action === "set_status")', start);
  assert.ok(start >= 0 && end > start, "the new Edge action must be a distinct branch before set_status");
  const action = source.slice(start, end);
  assert.match(action, /count_can_manage_project_members/);
  assert.match(action, /target\.user_id === ownerUserId/);
  assert.match(action, /target\.user_id === authData\.user\.id/);
  assert.match(action, /target\.status === "removed"/);
  assert.match(action, /LAST_ACTIVE_PROJECT_SUPERVISOR/);
  assert.match(action, /admin\s*\.from\("count_assignments"\)/);
  assert.match(action, /\.update\(\{ status: "done" \}, \{ count: "exact" \}\)/);
  assert.match(action, /\.eq\("project_id", projectId\)/);
  assert.match(action, /\.eq\("member_id", memberId\)/);
  assert.match(action, /\.in\("status", \["assigned", "active"\]\)/);
  assert.doesNotMatch(action, /\.update\(\{ status: "removed" \}\)/);
  assert.doesNotMatch(action, /\.from\("count_members"\)\s*\.update/);
  assert.match(action, /member_status: target\.status/);
  assert.match(action, /assignments_updated/);
  assert.match(action, /details: \{ assignments_updated: assignmentsUpdated \}/);
  assert.match(action, /const auditActorId = isPlatformOwner \? null : authData\.user\.id/);
  assert.match(action, /action: "member\.unlinked"/);
  assert.match(action, /entity_type: "member", entity_id: target\.id/);
});

test("Counter login still accepts active membership and Today ignores completed assignments after unlink", () => {
  const counter = read("countflow.html");
  assert.match(counter, /m\.status==='active'/);
  assert.match(counter, /\.in\('status',\['assigned','active'\]\)/);
});

test("provisioning validates role assignment and server-guards last administrator status", () => {
  const source = read("functions/counting-provision-member/index.ts");
  assert.ok(source.includes("count_can_assign_project_role"));
  assert.ok(source.includes('action === "set_status"'));
  assert.ok(source.includes("LAST_ACTIVE_PROJECT_SUPERVISOR"));
  assert.ok(source.includes('caller.from("count_members")'));
  assert.ok(source.includes("PLATFORM_OWNER_PROTECTED"));
});


test("admin uses one effective server-authorized role update handler", () => {
  const admin = read("countflow-admin.html");
  assert.equal((admin.match(/async function saveMemberRole\(memberId,roleId\)\{/g) || []).length, 1);
  assert.ok(admin.includes("rpc('count_update_project_member_role'"));
  assert.ok(admin.includes("CANNOT_REMOVE_LAST_ACTIVE_PROJECT_SUPERVISOR"));
});


test("operation details do not retain a second fixed-role user-creation path", () => {
  const admin = read("countflow-admin.html");
  assert.doesNotMatch(admin, /id="operationCreateMember"/);
  assert.doesNotMatch(admin, /async function operationCreateMember\(/);
  assert.match(admin, /const canManageTeam=hasProjectPermission\(session\.project_id,'team\.manage'\)/);
  assert.match(admin, /const canManageOperation=hasProjectPermission\(session\.project_id,'operation\.manage'\)/);
  assert.match(admin, /operationImportPanel'\)\.classList\.toggle\('hidden',assignmentOnly\)/);
  assert.match(admin, /operationExportPanel'\)\.classList\.toggle\('hidden',assignmentOnly\)/);
});


test("dynamic app roles enforce application and operational permission dependencies", () => {
  const admin = read("countflow-admin.html");
  const migration = read("database/migrations/20261203153000_countflow_dynamic_app_permissions_and_rls_v1.sql");
  assert.ok(admin.includes("تطبيق العد يتطلب أيضاً صلاحية تسجيل عمليات العد count.entry.create."));
  assert.ok(admin.includes("تطبيق المشرف يتطلب إدارة الفريق team.manage وعرض العمليات أو إدارتها."));
  assert.ok(migration.includes("APP_COUNTER_REQUIRES_COUNT_ENTRY_CREATE"));
  assert.ok(migration.includes("APP_SUPERVISOR_REQUIRES_TEAM_AND_OPERATION_ACCESS"));
  assert.ok(migration.includes("APP_MONITORING_REQUIRES_CONTROL_READ"));
  assert.ok(migration.includes("APP_ADMIN_REQUIRES_SCREEN_PERMISSION"));
  assert.doesNotMatch(migration, /m\.role\s*=\s*'(supervisor|counter|auditor)'/);
  assert.ok(migration.includes("has_project_permission(project_id,'control.read')"));
});


test("member directory reports main-system screen scopes separately from app launch permissions", () => {
  const admin = read("countflow-admin.html");
  const migration = read("database/migrations/20261203160000_countflow_member_directory_screen_access_v1.sql");
  assert.ok(admin.includes("screens.push('العمليات')"));
  assert.ok(admin.includes("screens.push('الفريق')"));
  assert.ok(admin.includes("screens.push('المراقبة')"));
  assert.ok(migration.includes("'operation.read','operation.manage','team.read','team.manage','control.read'"));
});


test("Counter exposes three separate barcode inputs; My Log is separate from completed-result history", () => {
 const source=read("countflow.html"),markup=source.slice(0,source.lastIndexOf("<script>"));
 for(const id of ["branchBarcodeInput","shelfBarcodeInput","itemBarcodeInput"])assert.equal((markup.match(new RegExp('id="'+id+'"',"g"))||[]).length,1);
 for(const id of ["unifiedBarcode","findUnifiedBtn","cameraBtn","productSearchResults","productSearchStatus"])assert.equal((markup.match(new RegExp('id="'+id+'"',"g"))||[]).length,0);
 for(const id of ["branchCameraBtn","shelfCameraBtn","itemCameraBtn"])assert.ok(markup.includes('id="'+id+'"'));
 assert.ok(markup.includes('id="branchSearchResults"')&&markup.includes('id="itemSearchResults"'));
 assert.ok(markup.includes('id="myLogCards"')&&!markup.includes('id="counterCart"'));
 assert.ok(markup.includes('type="hidden" id="counterSite"')&&markup.includes('type="hidden" id="location"'));
 assert.ok(source.includes("async function resolveBarcode(code,options={})")&&source.includes("async function handleCounterBarcodeEntry(options={})"));
 assert.ok(source.includes("handleCounterBarcodeEntry({source:'camera',stage,code"));
 const myLogStart=source.indexOf("async function loadMyLog(force=false)"),myLogEnd=source.indexOf("function closeMyLogDetail(",myLogStart);
 assert.ok(myLogStart>=0&&myLogEnd>myLogStart);assert.ok(!source.slice(myLogStart,myLogEnd).includes("count_get_counter_cart_page"));assert.ok(!source.slice(myLogStart,myLogEnd).includes("count_get_counter_cart_totals"));
 const completedStart=source.indexOf("async function loadCompletedResultsPage("),completedEnd=source.indexOf("function ",completedStart+20);
 assert.ok(completedStart>=0&&completedEnd>completedStart);
 assert.ok(source.slice(completedStart,completedEnd).includes("count_get_counter_cart_page"));assert.ok(source.slice(completedStart,completedEnd).includes("count_get_counter_cart_totals"));
 assert.ok(!source.includes(".from('count_entries').delete("));
});
test("Counter scan sequence maps only valid site/shelf context to its three states", () => {
  const source=read("countflow.html");
  const start=source.indexOf("function counterScanSequenceState(");
  const end=source.indexOf("function getCounterScanSequenceState(",start);
  assert.ok(start>=0&&end>start);
  const helper=source.slice(start,end);
  const allLocations=[];
  const state=vm.runInNewContext("(()=>{"+helper+";return counterScanSequenceState})()",{
    counterSites:[{id:"site-1",location_type:"warehouse"}],
    locations:[{id:"shelf-1",location_type:"shelf",parent_id:"site-1"},{id:"other-shelf",location_type:"shelf",parent_id:"site-2"}],
    allLocations,
    counterIsSiteLocation:row=>["site","branch","store","warehouse","market","hypermarket"].includes(String(row?.location_type||"").toLowerCase()),
    counterIsDescendantOf:(child,parent)=>child==="shelf-1"&&parent==="site-1"
  });
  assert.equal(state("",""),0);
  assert.equal(state("site-1",""),1);
  assert.equal(state("site-1","shelf-1"),2);
  allLocations.push({id:"qa-child-under-shelf",parent_id:"shelf-1"});
  assert.equal(state("site-1","shelf-1"),1,"A hierarchy container cannot satisfy the final shelf step");
  assert.equal(state("site-1","other-shelf"),1);
});

test("Counter scan gates, reset controls, and save boundary follow Location → Shelf → Item", () => {
  const source=read("countflow.html");
  assert.match(source,/Please select a location first\./);
  assert.match(source,/Please scan a shelf barcode first\./);
  assert.match(source,/activeCounterShelfId&&activeCounterShelfId!==selected\.id/);
  assert.match(source,/async function finishCounterShelf\(/);
  assert.match(source,/async function changeCounterLocation\(/);
  assert.match(source,/function updateCounterScanSequenceUI\(/);
  assert.match(source,/if\(shelfInput\)shelfInput\.disabled=blocked\|\|state!==1/);assert.match(source,/if\(item\)item\.disabled=blocked\|\|state!==2/);
  assert.ok(source.includes('id="finishShelfBtn"'));
  assert.ok(source.includes('id="changeLocationBtn"'));
  for(const id of ["branchBarcodeInput","shelfBarcodeInput","itemBarcodeInput"])assert.ok(source.includes('id="'+id+'"'));
  assert.ok(source.includes('id="shelfBarcodeInput"')&&source.includes('id="itemBarcodeInput"'));
  assert.match(source,/bindCounterBarcodeField\('branchBarcodeInput',0,'branch'\)/);assert.match(source,/bindCounterBarcodeField\('shelfBarcodeInput',1,null\)/);assert.match(source,/bindCounterBarcodeField\('itemBarcodeInput',2,'item'\)/);
  assert.doesNotMatch(source,/nearestSite=ancestors/);
  assert.doesNotMatch(source,/\.from\('count_entries'\)\.update\(/);
  assert.doesNotMatch(source,/\.from\('count_entries'\)\.delete\(/);
});

test("counter pause and resume use a separate project-session-member-device IndexedDB snapshot", () => {
  const source = read("countflow.html");
  assert.ok(source.includes("indexedDB.open(DB,3)"));
  assert.ok(source.includes("createObjectStore('queue',{keyPath:'client_event_id'})"));
  assert.ok(source.includes("createObjectStore('counter_state',{keyPath:'key'})"));
  assert.ok(source.includes("[project.id,session.id,member.id,deviceId].join(':')"));
  assert.ok(source.includes("async function pauseCounter()"));
  assert.ok(source.includes("async function resumeCounter()"));
  assert.ok(source.includes("await restoreCounterDraft()"));
  assert.ok(source.includes("async function clearCounterDraft()"));
  assert.ok(source.includes("ستظل قيود المزامنة وباركود الفرع والرف محفوظة"));
  assert.ok(source.includes("!localPaused"));
  assert.doesNotMatch(source, /from\('count_entries'\)\.delete\(/);
});
test("Task 8 unified status renderer covers connection, sync and session states", () => {
  const source=read("countflow.html");
  const start=source.indexOf("function renderCounterStatus(state={}){");
  const end=source.indexOf("function db(){",start);
  assert.ok(start>=0&&end>start,"The unified renderer must remain independently testable.");
  const rendererSource=source.slice(start,end);
  const element=()=>({textContent:"",dataset:{},value:"",classList:{toggle(name,enabled){this[name]=!!enabled}}});
  const elements={
    counterStatusBar:element(),counterConnectionDot:element(),counterConnectionLabel:element(),
    counterSyncLabel:element(),counterSessionLabel:element(),counterShellOperationName:element(),
    counterShellLocation:element(),counterSite:element(),location:element()
  };
  const context={
    counterSessionAllowsCounting:status=>["planned","active","paused","review"].includes(String(status||"")),
    $:id=>elements[id]||null,
    document:{querySelector:()=>null},
    navigator:{onLine:true},
    counterQueuePendingCount:0,counterQueueRejectedCount:0,product:null,
    counterBusyReasons:new Set(),fastSavePending:false,cameraStarting:false,cameraLookupBusy:false,
    localPaused:false,session:{status:"active",name:"QA operation"},member:{status:"active"},
    counterSites:[],locations:[],selectedCounterSiteId:null,activeCounterShelfId:null
  };
  const render=vm.runInNewContext("(()=>{"+rendererSource+";return renderCounterStatus})()",context);
  const clean={online:true,pending:0,rejected:0,draft:false};
  render(clean);
  assert.equal(elements.counterConnectionLabel.textContent,"متصل");
  assert.equal(elements.counterSyncLabel.textContent,"Committed");
  assert.equal(elements.counterSyncLabel.dataset.status,"Committed");
  assert.equal(elements.counterSessionLabel.textContent,"جاهز");
  assert.equal(elements.counterSessionLabel.dataset.status,"ready");
  assert.equal(elements.counterStatusBar.dataset.connection,"online");
  render({...clean,draft:true});
  assert.equal(elements.counterSyncLabel.textContent,"Draft");
  render({...clean,pending:2});
  assert.equal(elements.counterSyncLabel.textContent,"Queued");
  render({...clean,pending:2,rejected:1});
  assert.equal(elements.counterSyncLabel.textContent,"Rejected","Rejected work takes precedence over queued entries.");
  context.counterBusyReasons.add("scan");
  render(clean);
  assert.equal(elements.counterSessionLabel.textContent,"مشغول");
  assert.equal(elements.counterSessionLabel.dataset.status,"busy");
  context.counterBusyReasons.clear();
  context.localPaused=true;
  render(clean);
  assert.equal(elements.counterSessionLabel.textContent,"متوقف");
  assert.equal(elements.counterSessionLabel.dataset.status,"paused");
  render({...clean,online:false});
  assert.equal(elements.counterConnectionLabel.textContent,"غير متصل");
  assert.equal(elements.counterConnectionDot.classList["is-offline"],true);
  assert.equal(elements.counterStatusBar.dataset.connection,"offline");
});


test("custom roles edit from the dedicated roles catalogue and persist through the atomic RPC", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /class="soft cf-role-name-link" data-edit-custom-role=/);
  assert.match(admin, /customList\.querySelectorAll\('\[data-edit-custom-role\]'\)/);
  assert.match(admin, /db\.rpc\('count_update_custom_project_role'/);
  assert.equal((admin.match(/\$\('roleClientScope'\).*?addEventListener\('change'/g) || []).length, 1);
});

test("functional project roles open a grouped modal with separate granted and available permission boxes", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /id="rolesNav"[^>]*data-tab="roles"/);
  assert.match(admin, /id="tab-roles"/);
  assert.doesNotMatch(admin, /id="openRoleManagementModal"/);
  assert.match(admin, /data-edit-system-role=/);
  assert.match(admin, /openRoleEditor\(role,'system'\)/);
  assert.match(admin, /id="roleManagementPanel"[^>]*role="dialog"/);
  assert.match(admin, /id="rolePermissionApps"/);
  assert.match(admin, /id="rolePermissionGranted"/);
  assert.match(admin, /id="rolePermissionAvailable"/);
  assert.match(admin, /id="rolePermissionSearch"/);
  assert.match(admin, /function rolePermissionGroupLabel\(group\)/);
  assert.match(admin, /state\.roleEditorPermissions=set/);
  assert.match(admin, /db\.rpc\('count_update_system_role_permissions'/);
  assert.match(admin, /currentRole\?\.is_system/);
  assert.match(admin, /function renderRoles\(\)\{renderCustomRoles\(\);\}/);
  assert.match(admin, /const requested=String\(tab\|\|'overview'\),view=requested,primary=TAB_PRIMARY_FOR_VIEW\[view\]\|\|view/);
  assert.match(admin, /teams:'members'/);
});

test("custom role editor exposes guarded deletion only for unused project-scoped custom roles", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /id="deleteCustomRoleFromEditor"[^>]*class="danger hidden"/);
  assert.match(admin, /const deletable=Boolean\(currentRole&&!currentRole\.is_system&&currentRole\.scope==='project'&&\(state\.platformOwner\|\|\(!state\.projectRoleMode&&state\.canManageRoles&&currentRole\.client_id===roleClientId\)\)\)/);
  assert.match(admin, /async function deleteCustomProjectRole\(id,\{fromEditor=false\}=\{\}\)/);
  assert.match(admin, /db\.from\('count_members'\)[\s\S]*db\.from\('count_user_accounts'\)[\s\S]*db\.from\('count_client_members'/);
  assert.match(admin, /role\.is_system\|\|role\.scope!=='project'/);
  assert.match(admin, /deleteCustomRoleFromEditor'\)\.onclick/);
});

test("role permission submit preserves the full selection while search filters the rendered controls", () => {
  const admin = read("countflow-admin.html");
  const submitStart = admin.indexOf("$('customRoleForm').addEventListener('submit'");
  const submitEnd = admin.indexOf("$('resetCustomRole').onclick", submitStart);
  assert.ok(submitStart >= 0 && submitEnd > submitStart, "role save handler must exist");
  const submitHandler = admin.slice(submitStart, submitEnd);
  assert.match(submitHandler, /const codes=\[\.\.\.\(state\.roleEditorPermissions\|\|\[\]\)\]\.sort\(\)/);
  assert.doesNotMatch(submitHandler, /querySelectorAll\('input:checked'\)/);
});

test("system role permission RPC migration is owner-only, atomic and limited to project roles", () => {
  const migration = read("database/migrations/20261204224121_countflow_owner_system_role_permissions_scalar_guard_v2.sql");
  assert.match(migration, /SECURITY DEFINER/i);
  assert.match(migration, /SET search_path = ''/i);
  assert.match(migration, /counting_private\.is_platform_owner\(\)/);
  assert.match(migration, /v_role_scope IS DISTINCT FROM 'project'/);
  assert.match(migration, /REVOKE ALL ON FUNCTION/);
  assert.match(migration, /GRANT EXECUTE ON FUNCTION[\s\S]*TO authenticated, service_role/);
});


test("Platform owner identity is UUID-bound, its credentials are managed only in License, and owner audit rows are suppressed", () => {
  const admin = read("countflow-admin.html");
  const provision = read("functions/counting-provision-member/index.ts");
  const exporter = read("functions/counting-export-session/index.ts");
  const migration = read("database/migrations/20261205000715_countflow_platform_owner_immutable_identity_owner_credentials_audit_suppression_v1.sql");
  assert.ok(admin.includes("db.rpc('count_is_platform_owner')"));
  assert.ok(admin.includes("db.auth.signInWithPassword({email:state.user.email,password:currentPassword})"));
  assert.ok(admin.includes("db.auth.updateUser(attributes)"));
  assert.ok(admin.includes('id="ownerCurrentPassword"'));
  assert.ok(admin.includes('id="ownerNewEmail"'));
  assert.ok(admin.includes('id="ownerNewPassword"'));
  assert.ok(!admin.includes('value="owner@rawaea.com"'));
  assert.ok(!admin.includes("function isPlatformOwner(user)"));
  assert.ok(provision.includes('.select("owner_user_id")'));
  assert.ok(provision.includes("authData.user.id === ownerUserId"));
  assert.ok(provision.includes("authUser.id === ownerUserId"));
  assert.ok(!provision.includes("owner@rawaea.com"));
  assert.ok(exporter.includes('user.id === String(ownerBinding.owner_user_id)'));
  assert.ok(exporter.includes('row.actor_id !== String(ownerBinding.owner_user_id)'));
  assert.ok(!exporter.includes("owner@rawaea.com"));
  assert.ok(migration.includes("count_roles_reserved_platform_owner_key_check"));
  assert.ok(migration.includes("count_roles_reserved_platform_owner_name_check"));
  assert.ok(migration.includes("suppress_platform_owner_audit_insert"));
  assert.ok(migration.includes("NOT counting_private.is_platform_owner_actor(actor_id)"));
  assert.ok(migration.includes("GRANT UPDATE (license_emails, updated_by, updated_at)"));
  assert.ok(!migration.includes("GRANT UPDATE ON TABLE public.count_platform_settings TO authenticated"));

  const clientReset = provision.slice(provision.indexOf('if (memberType === "client")'), provision.indexOf('if (memberType !== "project")'));
  const projectReset = provision.slice(provision.indexOf('if (memberType !== "project")'), provision.indexOf('if (action === "create_client_admin")'));
  const memberStatus = provision.slice(provision.indexOf('if (action === "set_status")'), provision.indexOf('if (action === "reset_password")'));
  assert.match(memberStatus, /target\.user_id === ownerUserId/);
  assert.match(memberStatus, /caller\.from\("count_members"\)[\s\S]*?\.update/);
  assert.doesNotMatch(memberStatus, /admin\.from\("count_members"\)\.update/);
  assert.match(provision, /if \(userId === authData\.user\.id \|\| userId === ownerUserId\)/);
  assert.match(clientReset, /target\.user_id === ownerUserId[\s\S]*PLATFORM_OWNER_CREDENTIALS_LICENSE_ONLY/);
  assert.match(projectReset, /target\.user_id === ownerUserId[\s\S]*PLATFORM_OWNER_CREDENTIALS_LICENSE_ONLY/);
  assert.equal((provision.match(/PLATFORM_OWNER_CREDENTIALS_LICENSE_ONLY/g) || []).length, 2,
    "Project and client password reset routes must both protect the immutable owner identity.");
});


test("Task 7: Fast Scan defaults ON, rejects alternate-unit scans, hides unit choice, and saves the base unit", () => {
  const source=read("countflow.html");
  assert.ok(source.includes('id="fastMode" type="checkbox" checked'));
  assert.ok(source.includes('id="fastModeBadge"'));
  assert.ok(source.includes("function updateCounterFastScanUI("));
  assert.ok(source.includes("async function handleCounterFastModeChange("));
  assert.ok(source.includes("if(fastMode&&resolved.type==='unit')"));
  assert.ok(source.includes("In Fast Scan mode, only base unit items can be scanned. Use 'سجلي' to add alternative units."));
  assert.ok(source.includes('id="unitField"'));
  assert.ok(source.includes("select.disabled=!!(fastMode||"));
  assert.ok(source.includes("const selected=fastMode?product.base_unit:"));
  assert.ok(source.includes("unitToSave=fastMode?baseUnit:selectedUnit"));
  assert.ok(source.includes("unit:unitToSave"));
  assert.ok(source.includes("fastMode=saved.fast_mode!==false"));
  assert.ok(source.includes("if(fastMode&&(!baseUnit||selectedUnit.toLocaleLowerCase()!==baseUnit.toLocaleLowerCase()))"));
  assert.ok(source.includes("event.key!=='Enter'||!fastMode"));
  assert.ok(source.includes("await saveCount()"));
  assert.ok(source.includes("fast_mode:!!fastMode"));
  assert.doesNotMatch(source,/\.from\('count_entries'\)\.update\(/);
  assert.doesNotMatch(source,/\.from\('count_entries'\)\.delete\(/);
});


test("Task 9: runtime Fast Scan guidance stays Arabic and legacy pause notice stays hidden", () => {
  const source=read("countflow.html");
  assert.ok(source.includes("العد بالوحدة الأساسية؛ الوحدات الأخرى من «سجلي»."));
  assert.doesNotMatch(source,/Fast Scan: enter quantity in/);
  assert.ok(source.includes("$('counterPausedNote').classList.add('hidden');"),
    "Only the unified status bar displays the paused session state.");
  assert.ok(source.includes(".swal2-container{z-index:1300!important}"),
    "SweetAlert confirmations must appear above My Log detail dialogs.");
});


test("G20 Blind Count: Counter has no expected-balance API or visible expected quantity; Owner export remains server-authorized", () => {
  const counter = read("countflow.html");
  const admin = read("countflow-admin.html");
  const migration = read("supabase/migrations/20270101221956_countflow_g20_blind_count_lockdown_v1.sql");
  assert.doesNotMatch(counter, /count_get_counter_expected_balance/);
  assert.doesNotMatch(counter, /confirmCounterDiscrepancy|counterExpectedQuantityInSelectedUnit|counterDiscrepancyExceedsThreshold/);
  assert.doesNotMatch(counter, /expectedPanel['"]?\)?\.classList\.remove\(['"]hidden/);
  assert.match(counter, /id="expectedPanel" class="counter-expected hidden"/);
  assert.match(counter, /function clearCounterExpectedBalance\(\)/);
  assert.doesNotMatch(counter, /from\(['"]count_expected_balances['"]\)/);
  assert.doesNotMatch(admin, /from\(['"]count_products['"]\)\.select\(['"]\*['"]/);
  assert.match(admin, /db\.rpc\(['"]count_owner_export_project_catalog_page['"]/);
  assert.match(migration, /REVOKE ALL ON FUNCTION public\.count_get_counter_expected_balance/);
  assert.match(migration, /REVOKE ALL ON FUNCTION counting_private\.count_get_counter_expected_balance_impl/);
  assert.match(migration, /REVOKE SELECT ON TABLE public\.count_products FROM authenticated/);
  assert.match(migration, /GRANT SELECT \([\s\S]*?base_unit[\s\S]*?units[\s\S]*?image_url[\s\S]*?\) ON TABLE public\.count_products TO authenticated/);
  assert.match(migration, /count_owner_export_project_catalog_page/);
  assert.match(migration, /PLATFORM_OWNER_REQUIRED/);
  assert.match(migration, /SECURITY DEFINER[\s\S]*?SET search_path TO ''/);
  assert.match(migration, /SECURITY INVOKER[\s\S]*?SET search_path TO ''/);
});

test("registered CountFlow item units remain sourced from the product's base_unit and units JSONB", () => {
  const source = read("countflow.html");
  const admin = read("countflow-admin.html");
  const unitStart = source.indexOf("function counterUnitRows(product){");
  const unitEnd = source.indexOf("function counterQuantityToBaseUnit", unitStart);
  assert.ok(unitStart >= 0 && unitEnd > unitStart);
  const unitSource = source.slice(unitStart, unitEnd);
  const helpers = vm.runInNewContext("(()=>{" + unitSource + ";return {counterUnitRows}})()");
  const item = { base_unit: "pcs", barcode: "QA_EAN", units: [{ name: "case", factor_to_base: 12, barcode: "QA_CASE" }] };
  assert.deepEqual(JSON.parse(JSON.stringify(helpers.counterUnitRows(item))), [
    { name: "pcs", factor_to_base: 1, isBase: true, barcode: "QA_EAN" },
    { name: "case", factor_to_base: 12, barcode: "QA_CASE" },
  ]);
  assert.match(admin, /base_unit,units/);
});

test("an uncommitted counter line stays bound to its original location across scanner, selector and location chips", () => {
  const source = read("countflow.html");
  assert.ok(source.includes("productLocationId=$('location').value||null"));
  assert.ok(source.includes("productLocationId!==selected.id"));
  assert.ok(source.includes("await applyCounterLocation(id)"));
  assert.ok(source.includes("await applyCounterLocation(id)"));
  assert.ok(source.includes("stage=Number.isInteger(options.stage)?options.stage:getCounterScanSequenceState()"));
  assert.ok(source.includes("productLocationId=task.location_id||null"));
  assert.ok(source.includes("productLocationId=null"));
});


test("G20 Blind Count ACL QA asserts Counter denial, safe product columns and Owner-only export", () => {
  const sql = read("tests/countflow_counter_expected_balance_rpc_acl.sql");
  const migration = read("supabase/migrations/20270101221956_countflow_g20_blind_count_lockdown_v1.sql");
  assert.match(sql, /has_function_privilege\('authenticated',v_public_expected,'EXECUTE'\)/);
  assert.match(sql, /has_function_privilege\('authenticated',v_private_expected,'EXECUTE'\)/);
  assert.match(sql, /has_column_privilege\('authenticated',\s*'public\.count_products',\s*'expected_qty',\s*'SELECT'\)/);
  assert.match(sql, /has_column_privilege\('authenticated',\s*'public\.count_products',\s*'id',\s*'SELECT'\)/);
  assert.match(sql, /count_expected_read/);
  assert.match(migration, /REVOKE SELECT ON TABLE public\.count_products FROM authenticated/);
  assert.match(migration, /GRANT SELECT \([\s\S]*?units[\s\S]*?\) ON TABLE public\.count_products TO authenticated/);
  assert.match(migration, /GRANT EXECUTE ON FUNCTION counting_private\.count_owner_export_project_catalog_page_impl/);
  assert.match(migration, /GRANT EXECUTE ON FUNCTION public\.count_owner_export_project_catalog_page/);
  assert.doesNotMatch(sql, /\b(INSERT|UPDATE|DELETE|TRUNCATE)\s+INTO?\b/i);
});

test("Counter expected-value panel is permanently hidden, including after session refresh or resume", () => {
  const source = read("countflow.html");
  assert.match(source, /id="expectedPanel" class="counter-expected hidden"/);
  assert.match(source, /function clearCounterExpectedBalance\(\)/);
  assert.doesNotMatch(source, /expectedPanel['"]?\)?\.classList\.remove\(['"]hidden/);
  assert.doesNotMatch(source, /count_get_counter_expected_balance|confirmCounterDiscrepancy/);
  const touchStart = source.indexOf("async function touchPresence(state)");
  const touchEnd = source.indexOf("function showApp()", touchStart);
  const presence = source.slice(touchStart, touchEnd);
  assert.match(presence, /clearCounterExpectedBalance\(\)/);
});

test("Counter current-session My Log uses grouped member aggregates; legacy aggregate RPCs are history-only", () => {
  const source=read("countflow.html");
  const styleStart=source.indexOf("<style>"),styleEnd=source.indexOf("</style>",styleStart);
  assert.ok(styleStart>=0&&styleEnd>styleStart);
  const styles=source.slice(styleStart,styleEnd);
  assert.doesNotMatch(styles,/\.counter-cart|\.cart-/);
  const markupEnd=source.lastIndexOf("<script>");
  assert.ok(markupEnd>0);
  const staticMarkup=source.slice(0,markupEnd);
  assert.doesNotMatch(staticMarkup,/id=["'][^"']*counterCart|class=["'][^"']*counter-cart/);
  for(const name of ["renderCounterCart","renderCounterResults","loadMoreCounterCart"]){
    const occurrences=[...source.matchAll(new RegExp("\\b"+name+"\\s*\\(","g"))];
    assert.equal(occurrences.length,1,name+" must remain a dormant definition without call sites");
  }
  assert.match(source,/count_get_counter_my_log/);
  assert.match(source,/async function loadMyLog\(force=false\)/);
  const myLogStart=source.indexOf("async function loadMyLog(force=false)");
  const myLogEnd=source.indexOf("function closeMyLogDetail(",myLogStart);
  assert.ok(myLogEnd>myLogStart);
  assert.doesNotMatch(source.slice(myLogStart,myLogEnd),/count_get_counter_cart_page|count_get_counter_cart_totals|from\('count_entries'\)/);
  const completedStart=source.indexOf("async function loadCompletedResultsPage(");
  const completedEnd=source.indexOf("function ",completedStart+20);
  assert.ok(completedEnd>completedStart);
  const completed=source.slice(completedStart,completedEnd);
  assert.match(completed,/count_get_counter_cart_page/);
  assert.match(completed,/count_get_counter_cart_totals/);
  assert.match(completed,/completedRows/);
});
test("local pending quantities convert by each product's own UoM factor before they are totalled", () => {
  const source = read("countflow.html");
  const start = source.indexOf("function counterUnitRows(product){");
  const end = source.indexOf("function counterUnitByBarcode", start);
  assert.ok(start >= 0 && end > start);
  const helpers = source.slice(start, end);
  const convert = vm.runInNewContext("(()=>{" + helpers + ";return counterQuantityToBaseUnit})()");
  const productA = { base_unit: "pcs", units: [{ name: "case", factor_to_base: 12 }] };
  const productB = { base_unit: "pcs", units: [{ name: "case", factor_to_base: 10 }] };
  const a = convert({ quantity: 2, unit: "case" }, productA);
  const b = convert({ quantity: 2, unit: "case" }, productB);
  assert.equal(a.unit, "pcs");
  assert.equal(a.quantity, 24);
  assert.equal(b.unit, "pcs");
  assert.equal(b.quantity, 20);
  assert.equal(a.quantity + b.quantity, 44);
  assert.equal(convert({ quantity: 2, unit: "unknown" }, productA), null);
});


test("Counter session quantity summary preserves product base quantities up to fourteen decimal places", () => {
  const source = read("countflow.html");
  assert.ok(source.includes("Number(q).toLocaleString('ar-EG',{maximumFractionDigits:14})"));
});


test("CI retains complete Playwright failure diagnostics while bounding the visible job log", () => {
  const workflow = read(".github/workflows/countflow-quality.yml");
  assert.match(workflow, /npm run test:e2e > "\$RUNNER_TEMP\/countflow-playwright\.log" 2>&1/);
  assert.match(workflow, /tail -n 300 "\$RUNNER_TEMP\/countflow-playwright\.log"/);
  assert.match(workflow, /uses: actions\/upload-artifact@v4/);
  assert.match(workflow, /countflow-playwright-failure-/);
  assert.match(workflow, /tests\/e2e\/test-results\//);
});


test("Playwright Counter login helpers assert the Today-first route and never recurse", () => {
  const source = read("tests/e2e/smoke.spec.ts");
  const start = source.indexOf("async function expectCounterToday(page: Page, timeout = 15000)");
  const loginStart = source.indexOf("async function expectCounterLoggedIn(page: Page, timeout = 15000)", start);
  const end = source.indexOf("async function installMockCounterSession", loginStart);
  assert.ok(start >= 0 && loginStart > start && end > loginStart, "Counter Today/login helpers must exist before the mock session installer");
  const helpers = source.slice(start, end);
  assert.match(helpers, /await expect\(page\.locator\("#login"\)\)\.toBeHidden\(\{ timeout \}\)/);
  assert.match(helpers, /await expect\(page\.locator\("#todayView"\)\)\.toBeVisible\(\{ timeout \}\)/);
  assert.match(helpers, /await expect\(page\.locator\("#counterWorkbench"\)\)\.toBeHidden\(\)/);
  const loginHelper = source.slice(loginStart, end);
  assert.match(loginHelper, /await expectCounterToday\(page, timeout\)/);
  assert.doesNotMatch(loginHelper, /await expectCounterLoggedIn\(page\)/);
});


test("field apps gate entry by account status and render empty workspaces without assignments", () => {
  const counter = read("countflow.html");
  const supervisor = read("Countflow-supervisor.html");
  const monitoring = read("countflow-control.html");

  const counterStart=counter.indexOf("async function boot(){");
  const counterEnd=counter.indexOf("function renderLocationNavigation()",counterStart);
  assert.ok(counterStart>=0&&counterEnd>counterStart);
  const counterBoot=counter.slice(counterStart,counterEnd);
  assert.ok(counterBoot.includes("count_user_accounts"));
  assert.ok(counterBoot.includes("accountRow?.status!=='active'"));
  assert.ok(counterBoot.includes("count_my_project_app_memberships"));
  assert.ok(counterBoot.includes("activateEmptyCounterWorkspace"));
  assert.ok(!counterBoot.includes("await sb.auth.signOut()"));

  const supervisorStart=supervisor.indexOf("async function auth(){");
  const supervisorEnd=supervisor.indexOf("async function loadProjects(",supervisorStart);
  assert.ok(supervisorStart>=0&&supervisorEnd>supervisorStart);
  const supervisorAuth=supervisor.slice(supervisorStart,supervisorEnd);
  assert.ok(supervisorAuth.includes("count_user_accounts"));
  assert.ok(supervisorAuth.includes("accountRow?.status!=='active'"));
  assert.ok(supervisorAuth.includes("count_my_project_app_memberships"));
  assert.ok(!supervisorAuth.includes("count_my_account_app_role"));
  assert.ok(supervisorAuth.includes("supervisorMemberships=[];member=null"));
  assert.ok(supervisorAuth.includes("await loadProjects()"));
  assert.ok(!supervisorAuth.includes("await sb.auth.signOut()"));
  assert.ok(supervisor.includes("document.querySelector('.nav-tabs')?.classList.remove('hidden')"));
  assert.ok(supervisor.includes("لا توجد عمليات مسندة إليك حاليًا"));

  const monitorStart=monitoring.indexOf("async function acceptUser(user){");
  const monitorEnd=monitoring.indexOf("async function authenticate()",monitorStart);
  assert.ok(monitorStart>=0&&monitorEnd>monitorStart);
  const monitorAuth=monitoring.slice(monitorStart,monitorEnd);
  assert.ok(monitorAuth.includes("count_user_accounts"));
  assert.ok(monitorAuth.includes("accountRow?.status!=='active'"));
  assert.ok(monitorAuth.includes("count_my_project_app_memberships"));
  assert.ok(monitorAuth.includes("لا توجد عمليات مسندة إليك حاليًا"));
  assert.ok(!monitorAuth.includes("sb.auth.signOut"));
});

test("Users rows expose a single Manage entry point and permission-scoped unified modal", () => {
  const admin = read("countflow-admin.html");
  const ownerStart = admin.indexOf("function renderAccountDirectory()");
  const ownerEnd = admin.indexOf("function renderMembers()", ownerStart);
  const managerEnd = admin.indexOf("async function saveAccountRole", ownerEnd);
  assert.ok(ownerStart >= 0 && ownerEnd > ownerStart && managerEnd > ownerEnd);
  const owner = admin.slice(ownerStart, ownerEnd);
  const manager = admin.slice(ownerEnd, managerEnd);
  assert.ok(owner.includes('data-user-manage="'));
  assert.ok(owner.includes('data-user-row="'));
  assert.ok(owner.includes("row.addEventListener('click',open)"));
  assert.ok(owner.includes("row.addEventListener('keydown'"));
  assert.doesNotMatch(owner, /data-account-edit|data-account-attach|data-account-password|data-account-status|data-account-role|data-save-account-role/);
  assert.ok(manager.includes('data-member-manage="'));
  assert.doesNotMatch(manager, /data-member-state|data-member-reset-password|data-member-edit|data-member-role|data-save-member-role/);
  assert.ok(admin.includes("async function openUserManageDialog(entityType,entityId,trigger)"));
  assert.ok(admin.includes("if(ownerView&&!state.platformOwner)"));
  assert.ok(admin.includes("if(!canManage)return notify"));
  for (const action of ["edit-account-name","attach-project","reset-account-password","account-status","save-default-role","member-status","release-from-operations","edit-member","reset-member-password","save-member-role"]) {
    assert.ok(admin.includes('data-manage-action="'+action+'"'), "missing modal action: "+action);
  }
  for (const label of ["إدارة","تعديل الاسم","ربط بمشروع","كلمة المرور","إيقاف الحساب","إعادة تفعيل","إيقاف العضوية","حفظ الدور الافتراضي","إزالة الإسناد"]) {
    assert.ok(admin.includes(label), "missing Arabic label: "+label);
  }
  assert.match(admin, /function restoreUserManageFocus\(/);
});

test("owner account directory keeps the grid compact and defers app/project details to Manage", () => {
  const admin=read("countflow-admin.html");
  const start=admin.indexOf("function renderAccountDirectory()");
  const end=admin.indexOf("function renderMembers()",start);
  assert.ok(start>=0&&end>start);
  const directory=admin.slice(start,end);

  assert.ok(directory.includes("<th>حالة الحساب</th><th>الإتاحة</th><th>الإدارة</th>"));
  assert.ok(directory.includes("accountStatusPill(account.status)"));
  assert.ok(directory.includes("getAccountOpenOperationAssignments(account.user_id)"));
  assert.ok(directory.includes("'مشغول'"));
  assert.ok(directory.includes("'متاح'"));
  assert.ok(directory.includes("data-user-manage="));
  assert.ok(directory.includes("data-user-row="));
  assert.ok(directory.includes("openUserManageDialog("));
  assert.doesNotMatch(directory,/activeMemberships=assignments\.filter/);
  assert.doesNotMatch(directory,/accountAppLinks\(account\)/);
  assert.doesNotMatch(directory,/التطبيقات المسموحة|المشاريع والعضويات/);
  assert.ok(!directory.includes("memberCustomCount"));

  const manageStart=admin.indexOf("async function openUserManageDialog");
  const manageEnd=admin.indexOf("async function openAccountEditDialog",manageStart);
  assert.ok(manageStart>=0&&manageEnd>manageStart);
  const manage=admin.slice(manageStart,manageEnd);
  assert.ok(manage.includes("accountAppLinks(account)"));
  assert.ok(manage.includes("const activeMemberships=memberships.filter(row=>row.status==='active')"));
  assert.ok(manage.includes("const operationalAccessDisplay="));
  assert.ok(admin.includes("هذا الحساب موقوف."));
  assert.ok(admin.includes("العضوية موقوفة في هذا المشروع؛ أعد تفعيلها قبل الإسناد."));
  assert.ok(admin.includes("الحساب مشغول بإسناد أو مهمة جرد مفتوحة أخرى"));
  assert.ok(!manage.includes("لا يملك وصولاً تشغيلياً"));
  assert.ok(manage.includes("الحساب نشط ويمكنه تسجيل الدخول"));
  assert.ok(manage.includes("accountStatusPill(account.status)"));
  assert.ok(manage.includes("membershipStatusPill(member.status)"));
  assert.ok(manage.includes("لا توجد عضويات مشاريع مرتبطة بهذا الحساب."));

  const formStart=admin.indexOf("async function openMemberCreateDialog(accountId=null)");
  const formEnd=admin.indexOf("async function loadRoleCatalog()",formStart);
  assert.ok(formStart>=0&&formEnd>formStart);
  const form=admin.slice(formStart,formEnd);
  assert.ok(form.includes("activeProjects=projects.filter(project=>project.status==='active')"));
  assert.ok(form.includes("activeProjects.length===1"));
  assert.ok(admin.includes("سيُنشأ الحساب نشطًا (متاحًا) ويمكنه تسجيل الدخول فورًا"));
  assert.ok(!admin.includes("لن يستطيع دخول أي تطبيق تشغيلي"));
  assert.ok(form.includes("memberCreateProjectField"));
  assert.ok(!admin.includes("await confirmAction('سيُنشأ حساب دخول مستقل دون عضوية"));
});

test("account directory migration removes default-role grants from effective application permissions", () => {
  const migration = read("database/migrations/20261205145836_countflow_effective_app_access_requires_active_membership_v1.sql");
  assert.ok(migration.includes("CREATE OR REPLACE FUNCTION public.count_user_directory()"));
  assert.ok(migration.includes("SECURITY DEFINER"));
  assert.ok(migration.includes("SET search_path TO ''"));
  assert.ok(migration.includes("FROM public.count_members membership"));
  assert.ok(migration.includes("membership.status = 'active'"));
  assert.ok(migration.includes("membership_role.scope = 'project'"));
  assert.ok(migration.includes("membership_role.is_active"));
  assert.ok(migration.includes("'app.counter.access'"));
  assert.ok(migration.includes("'app.monitoring.access'"));
  assert.ok(migration.includes("'count.entry.create'"));
  assert.ok(migration.includes("'team.manage'"));
  assert.ok(migration.includes("'control.read'"));
  assert.ok(!migration.includes("granted.role_id = ua.default_role_id"));
  assert.ok(migration.includes("REVOKE ALL ON FUNCTION public.count_user_directory() FROM PUBLIC, anon"));
  assert.ok(migration.includes("GRANT EXECUTE ON FUNCTION public.count_user_directory() TO authenticated, service_role"));
});

test("CountFlow service worker invalidates old field-app shells after the membership boot repair", () => {
  const worker = read("countflow-sw.js");
  assert.ok(worker.includes("countflow-sw-20261227-6"));
  assert.ok(worker.includes("Auth, REST, Storage and Edge Functions are network-only"));
  assert.ok(worker.includes("countflow.html"));
  assert.ok(worker.includes("Countflow-supervisor.html"));
  assert.ok(worker.includes("countflow-control.html"));
});


test('Counter My Log displays private effective cards and never reads individual events', () => {
  const source = read("countflow.html");
  assert.ok(source.includes('id="myLogCards"'));
  assert.ok(source.includes('id="myLogDetailModal"'));
  assert.ok(source.includes("async function loadMyLog(force=false)"));
  assert.ok(source.includes("count_get_counter_my_log"));
  assert.ok(source.includes("function renderMyLog()"));
  assert.ok(source.includes("buildMyLogViewModel"));
  assert.ok(source.includes("my-log-shelf-group"));
  assert.ok(source.includes("my-log-card-location"));
  assert.ok(source.includes("duplicate-card"));
  assert.ok(source.includes("my-log-warning"));
  assert.ok(source.includes("#fef3c7"));
  assert.ok(source.includes("#dc2626"));
  const start=source.indexOf("async function loadMyLog(force=false)");
  const end=source.indexOf("function closeMyLogDetail(",start);
  assert.ok(end>start);
  assert.doesNotMatch(source.slice(start,end),/from\('count_entries'\)/);
  assert.ok(source.includes("data-mylog-action=\"bulk\""));
  assert.ok(source.includes("data-mylog-action=\"piece\""));
  assert.ok(source.includes("data-mylog-action=\"unit\""));
  assert.ok(source.includes("data-mylog-action=\"delete\""));
  assert.ok(source.includes("count_record_correction_entry"));
});
test("G19C-2A Counter requires one assigned store/warehouse root and only exposes its descendant shelf scope", () => {
 const counter=read("countflow.html");
 assert.ok(counter.includes("counterAssignedLocationHeader"));
 assert.match(counter,/counterAssignedLocation\.location_type\|\|''\)\.toLowerCase\(\)\)\s*\n\s*\&\&\(locations/);
 assert.match(counter,/scope\.all_locations===true&&locationIds.length===0/);
 assert.match(counter,/!session\.site_location_id&&!!session\.branch_location_id/);
 assert.match(counter,/const assignedRootId=operationBranchFallback\?session\.branch_location_id:locationIds\[0\]/);
 assert.match(counter,/root\.id!==session\.branch_location_id/);
 assert.match(counter,/!selectableLocations.length&&!operationBranchFallback/);
 assert.match(counter,/\['store','warehouse'\]\.includes\(String\(root\.location_type/);
 assert.match(counter,/\.in\('parent_id',descendantFrontier/);
 assert.match(counter,/locations=\[\.\.\.byId\.values\(\)\]\.filter\(row=>assignedLocationIds\.has\(row\.id\)\)/);
 assert.match(counter,/assigned_location:counterAssignedLocation/);
 assert.match(counter,/counterAssignedLocation=\(cachedRoot&&\['store','warehouse'\]\.includes\(String\(cachedRoot\.location_type\|\|''\)\.toLowerCase\(\)\)\s*\&\&locations\.some\(row=>row\.id===cachedRoot\.id\)\|\|operationBranchFallback\)\?cachedRoot:null/);
 assert.match(counter,/cachedRoot\?\.id===session\?\.branch_location_id/);
 assert.match(counter,/counterLocationScopeReady=false/);
 assert.match(counter,/if\(\(allLocations\|\|\[\]\)\.some\(row=>row\.parent_id===shelf\.id\)\)return 1/);
 const migration=read("database/migrations/20261210121353_countflow_counter_assigned_subtree_scope_v1.sql");
 const serialized=read("database/migrations/20261210121827_countflow_assignment_overlap_serialization_v1.sql");
 for(const fragment of ["is_location_descendant_or_self","member_has_location_assignment","member_can_read_location_assignment","counter_can_read_location","count_assignments_no_overlapping_scope","COUNT_ASSIGNMENT_SCOPE_OVERLAP"]) assert.ok(migration.includes(fragment),"Missing subtree-scope contract: "+fragment);
 assert.ok(migration.includes("counting_private.member_can_read_location_assignment(p_session_id,v_member_id,e.location_id)"));
 assert.ok(serialized.includes("pg_advisory_xact_lock"));
 assert.match(migration,/existing\.status IN \('assigned','active','paused','done'\)/);
});
test("Supervisor replacement and direct assignments reject any hierarchical scope overlap", () => {
 const supervisor=read("Countflow-supervisor.html");
 assert.match(supervisor,/function supervisorLocationDescendantOrSelf\(/);
 assert.match(supervisor,/function supervisorAssignmentScopesOverlap\(/);
 // G16 D2 candidates are platform accounts keyed by user_id, not project member IDs.
 assert.match(supervisor,/function replacementCandidates\(memberId\)[\s\S]*?candidate\.user_id/);
 assert.ok(supervisor.includes(`candidates.map(x=>'<option value="'+esc(x.user_id)+'">`));
 // Replacement creates/reactivates the target membership and replaces all active scopes atomically.
 assert.ok(supervisor.includes("sb.rpc('count_ensure_membership_and_replace_counter'"));
 assert.ok(supervisor.includes("p_outgoing_member_id:rotationContext.memberId,p_user_id:replacement"));
 assert.match(supervisor,/assignableCounterRootsForSession\(\)/);
 assert.match(supervisor,/count_assign_member_to_location/);
 assert.match(supervisor,/\['assigned','active','paused','done'\]/);
 const assignmentMigration=read("database/migrations/20261231231840_countflow_g19c2a_counter_location_assignment_v1.sql");
 assert.match(assignmentMigration,/count_rotate_session_member/);
});

test("G16-A-FIX-2 Today includes own and unassigned open sessions only", () => {
 const supervisor=read("Countflow-supervisor.html");
 const migration=read("database/migrations/20261228040820_countflow_g16a_fix2_resume_d3_assigned_or_unassigned_scope_v1.sql");
 assert.match(supervisor,/new Set\(\['planned','active','paused','review'\]\)/);
 assert.match(supervisor,/sessionRows=projectSessions\.filter\(row=>openStatuses\.has\(row\.status\)&&\(row\.supervisor_member_id==null\|\|String\(row\.supervisor_member_id\)===String\(member\.id\)\)\)/);
 assert.match(supervisor,/todayRows=sessionRows\.filter\(x=>\['planned','active','paused','review'\]\.includes\(x\.status\)\)/);
 assert.match(supervisor,/مشرف آخر مسند/);
 assert.match(supervisor,/العملية مسندة إلى مشرف آخر/);
 assert.match(migration,/s\.supervisor_member_id IS NULL/);
  assert.match(migration,/is_assigned_session_supervisor\(s\.id\)/);
  assert.match(migration,/s\.status IN \('planned','active','paused','review'\)/);
 assert.match(migration,/r\.role_key='supervisor'/);
 assert.match(migration,/rp\.permission_code='team\.manage'/);
 assert.match(migration,/rp\.permission_code='operation\.read'/);
 assert.doesNotMatch(migration,/CREATE TABLE|ALTER TABLE/);
 assert.match(read("database/migrations/20261227194500_countflow_g16a_supervisor_device_approval_scope_v1.sql"),/is_assigned_session_supervisor/);
});

test("G16-A-FIX-2 Supervisor live ledger reuses read RPC and polls within five seconds", () => {
 const supervisor=read("Countflow-supervisor.html");
 assert.match(supervisor,/id="supervisorVarianceLedgerPanel"/);
 assert.match(supervisor,/sb\.rpc\('count_operation_live_variance'/);
 assert.match(supervisor,/p_session_id:sessionId,p_branch_id:null,p_shelf_id:null,p_status:status/);
 assert.match(supervisor,/p_limit:supervisorVariancePageSize,p_offset:supervisorVariancePage\*supervisorVariancePageSize/);
 assert.match(supervisor,/setInterval\(\(\)=>\{[\s\S]*?loadSupervisorVarianceLedger\(true\)[\s\S]*?\},3000\)/);
  assert.match(supervisor,/للقراءة فقط/,"Ledger explicitly states that its view is read-only");
 assert.match(supervisor,/لا توجد أصناف في السجل بعد/);
 assert.doesNotMatch(supervisor.slice(supervisor.indexOf("async function loadSupervisorVarianceLedger"),supervisor.indexOf("async function loadMembers")),/\.update\(|\.delete\(|exportTo/);
});

test("G16-A-FIX-3 Supervisor removal hides removed roster rows and exposes only remove/switch", () => {
 const supervisor=read("Countflow-supervisor.html");
 assert.doesNotMatch(supervisor,/data-team-pause|data-team-resume|data-resume-assignment|pauseOnly|إيقاف مؤقت|استئناف|إراحة/);
 assert.match(supervisor,/data-team-switch/);
 assert.match(supervisor,/data-team-remove/);
 assert.match(supervisor,/sb\.rpc\('count_mission_team_remove'/);
 assert.match(supervisor,/!removedAssignmentIds\.has\(String\(row\.id\)\)/);
 assert.match(supervisor,/id="teamHistoryList"/);
 assert.match(supervisor,/const historyRows=assignmentRows\.filter\(/);
 assert.match(supervisor,/مزال من العملية/);
 assert.doesNotMatch(supervisor,/سجل محفوظ/);
 const rotation=supervisor.slice(supervisor.indexOf("async function runRotation"),supervisor.indexOf("async function loadProducts"));
 assert.match(rotation,/count_ensure_membership_and_replace_counter/);
 assert.doesNotMatch(rotation,/count_rotate_session_member|pause|resume/i);
 assert.ok(supervisor.includes("String(session.supervisor_member_id||'')===String(member.id)"));
 assert.ok(supervisor.includes("count_mission_team_removed_assignment_ids"),"Removed assignment IDs are exposed only by the scoped RPC.");
 assert.match(supervisor,/removedAssignmentIds\.has\(String\(row\.id\)\)/);
});

test("G16-A-FIX-3 selector prefers assigned operation and hides at zero/one visible operation", () => {
 const supervisor=read("Countflow-supervisor.html");
 assert.match(supervisor,/previousSelection=sessionRows\.find/);
 assert.match(supervisor,/assignedSelection=sessionRows\.find\(x=>String\(x\.supervisor_member_id\|\|''\)===String\(member\.id\)\)/);
 assert.match(supervisor,/sessionRows\.length===1\?sessionRows\[0\]:null/);
 assert.match(supervisor,/selector\.hidden=sessionRows\.length<=1/);
 assert.match(supervisor,/supervisor_member_id==null\|\|String\(row\.supervisor_member_id\)===String\(member\.id\)/);
});

test("G16-A-FIX-3 migration excludes removed snapshots from candidates and active member KPIs without schema changes", () => {
 const migration=read("database/migrations/20261228172017_countflow_g16a_fix3_removed_assignment_effects_v1.sql");
 assert.match(migration,/count_mission_team_candidates_impl/);
 assert.match(migration,/count_session_team_members removed_snapshot/);
 assert.match(migration,/removed_snapshot\.status='removed'/);
 assert.match(migration,/count_session_kpis/);
 assert.doesNotMatch(migration,/ALTER\s+TABLE|CREATE\s+TABLE|DROP\s+POLICY/i);
});
test("G16-A-FIX-2 KPI denominators use session KPI source and show em dash when baseline is absent", () => {
 const supervisor=read("Countflow-supervisor.html");
 assert.match(supervisor,/coverage=total>0\?done\/total\*100:[\s\S]*?:null/);
 assert.match(supervisor,/coverage===null\?'—':coverage\.toFixed\(1\)\+'%'/);
 assert.match(supervisor,/done\.toLocaleString\('ar-EG'\)\+' \/ '\+\(total>0\?total\.toLocaleString\('ar-EG'\):'—'\)/);
  assert.match(supervisor,/const assignedMembers=Math\.max\(0,Number\(kpi\.active_members\)\|\|0\)/,
    "Operation monitor denominator must use the active_members KPI returned for the selected session");
 assert.match(supervisor,/أعضاء التكليف/);
 assert.match(supervisor,/assignedMembers\.toLocaleString\('ar-EG'\)/);
 assert.doesNotMatch(supervisor,/activeMemberIds\.size\.toLocaleString\('ar-EG'\)/);
 assert.doesNotMatch(supervisor,/progressText','0 \/ 0'/);
 assert.match(supervisor,/totalProducts=Number\(v\.total_products\|\|0\),noImportedData=total===0&&totalProducts===0&&Number\(v\.count_events\|\|0\)===0/);
 assert.match(supervisor,/noImportedData\?'لم يبدأ الجرد':coverage===null\?'—':coverage\.toFixed\(1\)\+'%'/);
 assert.match(supervisor,/لا توجد أصناف\/رصيد مستورد بعد — لم يبدأ الجرد/);
 assert.match(supervisor,/totalProducts>0\?Number\(v\.counted_products\|\|0\)\/totalProducts\*100:null/,
   "Imported products without count rows retain a valid numeric 0% coverage");
 const openOnlyMigration=read("database/migrations/20261228034201_countflow_g16a_fix2_resume_supervisor_closed_read_bypass_v1.sql");
 for(const helper of ["can_read_count_session","can_read_count_assignment","can_read_count_presence","can_read_count_entry","can_access_countflow_topic","count_session_kpis","count_session_heatmap","count_operation_member_kpis"])assert.ok(openOnlyMigration.includes(helper),helper+" must have explicit open-session handling");
 assert.match(openOnlyMigration,/NOT counting_private\.is_supervisor/);
 assert.match(openOnlyMigration,/ALTER POLICY count_audit_read/);
 assert.match(openOnlyMigration,/ALTER POLICY count_evidence_read/);
 const productImageScope=read("database/migrations/20261228034905_countflow_g16a_fix2_resume_product_image_open_session_scope_v1.sql");
 assert.match(productImageScope,/can_read_supervisor_session\(s\.id\)/);
 assert.match(productImageScope,/is_open_count_session\(s\.id\)/);
 const d3ReadScope=read("database/migrations/20261228035100_countflow_g16a_fix2_resume_d3_open_session_storage_recount_scope_v1.sql");
 assert.match(d3ReadScope,/ALTER POLICY count_recount_tasks_read/);
 assert.match(d3ReadScope,/is_open_count_session\(count_recount_tasks\.session_id\)/);
 assert.match(d3ReadScope,/can_read_supervisor_session\(e\.session_id\)/);
 assert.match(d3ReadScope,/can_read_supervisor_session\(i\.session_id\)/);
 const remainingSessionScope=read("database/migrations/20261228035345_countflow_g16a_fix2_resume_remaining_session_read_policies_v1.sql");
 for(const policy of ["count_import_read","count_pending_intakes_read","count_recon_lines_read","count_recon_runs_read","count_session_teams_read"])assert.ok(remainingSessionScope.includes(policy),policy+" must be limited to open sessions");
 assert.match(remainingSessionScope,/is_open_count_session\(count_pending_intakes\.session_id\)/);
 assert.match(remainingSessionScope,/is_open_count_session\(count_reconciliation_lines\.session_id\)/);
 assert.match(remainingSessionScope,/is_open_count_session\(count_reconciliation_runs\.session_id\)/);
 assert.match(remainingSessionScope,/is_open_count_session\(count_session_teams\.session_id\)/);
 const memberReadScope=read("database/migrations/20261228035649_countflow_g16a_fix2_resume_member_read_open_session_scope_v1.sql");
 assert.match(memberReadScope,/s\.status IN \('planned','active','paused','review'\)/);
 assert.match(memberReadScope,/supervisor_member\.id=p_target_member_id/);
 assert.match(memberReadScope,/s\.supervisor_member_id=supervisor_member\.id/);
 const d3ScopeMigration=read("database/migrations/20261228040820_countflow_g16a_fix2_resume_d3_assigned_or_unassigned_scope_v1.sql");
 assert.match(d3ScopeMigration,/s\.supervisor_member_id IS NULL/);
 assert.match(d3ScopeMigration,/is_assigned_session_supervisor\(s\.id\)/);
 assert.match(d3ScopeMigration,/s\.status IN \('planned','active','paused','review'\)/);
 const rlsRuntimeProof=read("tests/g16a-fix2-resume-rls-rollback.sql");
 assert.match(rlsRuntimeProof,/QA_G16A2_R2_SUPERVISOR_COMPLETED_HELPER_ALLOWED/);
 assert.match(rlsRuntimeProof,/QA_G16A2_R2_OWNER_CLOSED_HELPER_DENIED/);
 assert.match(rlsRuntimeProof,/ROLLBACK;/);
});

test('Counter operation and location access fail closed without an explicit assignment', () => {
  const source = read("countflow.html");
  assert.match(source, /loadAssignedSessionsForCurrentMember/);
  assert.match(source, /count_get_assignment_scope/);
  assert.ok(source.includes("const workflowBlocked=!session||!counterSessionAllowsCounting(session.status)||member?.status!=='active'||member?.app_permission!=='app.counter.access'||paused"));
  assert.match(source, /\['counterSite','branchBarcodeInput','branchFindBtn','branchCameraBtn','shelfBarcodeInput','shelfLocationSelect','shelfFindBtn','shelfCameraBtn','itemBarcodeInput','itemFindBtn','itemCameraBtn','fastMode','location','unit','unknownCountUnit','quantity','note','plus','minus','evidenceFile'\]/);
  assert.match(source, /<div id="counterNoSessionHint" class="panel hidden">اختر عملية من «عملياتي» لبدء الجرد\.<\/div>/);
  assert.match(source, /id="openTodayBtn">عملياتي<\/button>/);
  assert.match(source, /\$\('openTodayBtn'\)\.onclick=\(\)=>openCounterTab\('today'\)/);
  assert.match(source, /scope\?\.has_assignments!==true/);
  assert.match(source, /لا توجد عمليات مسندة إليك حالياً/);
  assert.match(source, /loadAssignedSessionsForCurrentMember\(\)/);
  assert.doesNotMatch(source, /setInterval\(\(\)=>\{if\(!document\.hidden\)refreshGamification/);
});

test('Completed counter results keep each product/location count row independent', () => {
  const source = read("countflow.html");
  assert.match(source, /function counterLocationPath\(locationId\)/);
  assert.doesNotMatch(source, /async function counterLocationPath\(locationId\)/);
  assert.match(source, /const place=counterLocationPath\(row\.location_id\)/);
  assert.match(source, /for\(const row of counterCartRows\)/);
  assert.match(source, /row\.location_id/);
  assert.match(source, /counterCartRows\.push\(\.\.\.rows\)/);
  assert.doesNotMatch(source, /count_entries[^;]{0,120}\.(?:update|delete)\s*\(/s);
});


test('Counter My Log details support Bulk, piece additions, registered units and append-only deletion', () => {
  const source=read("countflow.html");
  assert.ok(source.includes('id="myLogCards"'));
  assert.ok(source.includes('id="myLogDetailModal"'));
  assert.doesNotMatch(source,/myLogSaveActions|saveMyLogActions|myLogActionDrafts/);
  assert.ok(source.includes('data-mylog-action="bulk"'));
  assert.ok(source.includes('data-mylog-action="piece"'));
  assert.ok(source.includes('data-mylog-action="unit"'));
  assert.ok(source.includes('data-mylog-action="delete"'));
  assert.ok(source.includes("counterUnitRows(item).find(unit=>!unit.isBase&&unit.name===inputUnit)"));
  assert.ok(source.includes("correction_action:action"));
  assert.ok(source.includes("count_record_correction_entry"));
  assert.doesNotMatch(source,/\.from\('count_entries'\)\.(?:update|delete)\s*\(/);
});
test('Counter location navigation remains available but is secondary and collapsed by default', () => {
  const source = read("countflow.html");
  assert.match(source, /<details class="loc-nav-more">[\s\S]*?<summary>تغيير الموقع من القائمة<\/summary>/);
  assert.match(source, /id="locSiblings"/);
  assert.match(source, /id="locChildren"/);
  assert.match(source, /<input id="branchBarcodeInput"/);assert.match(source, /<input id="shelfBarcodeInput"/);assert.match(source, /<input id="itemBarcodeInput"/);
});


test('Counter and Admin cameras support ZXing fallback and recoverable icon actions',()=>{
 const counter=read('countflow.html'),admin=read('countflow-admin.html'),worker=read('countflow-sw.js');
 assert.ok(counter.includes('window.ZXing?.BrowserMultiFormatReader'));
 assert.ok(counter.includes('decodeFromVideoElementContinuously'));
 assert.ok(counter.includes('fallbackReader.stopContinuousDecode'));
 assert.ok(counter.includes("btn.disabled=state==='starting'"));
 assert.ok(counter.includes('btn.disabled=state===\'starting\''));
 assert.ok(!counter.includes('shelfUploadInProgress'), 'Shelf photo capture no longer blocks barcode scanning.');
 assert.ok(admin.includes('window.ZXing?.BrowserMultiFormatReader'));
 assert.ok(admin.includes('state.itemCameraReader.stopContinuousDecode'));
 assert.ok(worker.includes('countflow-sw-20261227-6'));
 assert.ok(worker.includes('@zxing/library@0.23.0/umd/index.min.js'));
 assert.ok(worker.includes('var CF_LAZY_CDN'));
 assert.ok(worker.includes('CF_LAZY_CDN.indexOf(url.href)'));
 assert.ok(!worker.slice(worker.indexOf('var CF_CDN'),worker.indexOf('var CF_LAZY_CDN')).includes('@zxing/library'));
});

test('G16-A-FIX-4 Supervisor no longer displays shelf-photo panels or reads the historic bucket',()=>{
 const supervisor=read('Countflow-supervisor.html');
 assert.doesNotMatch(supervisor,/from\('count_shelf_images'\)|from\('shelf-images'\)|loadShelfImages|shelfImagesPanel|صور الأرفف/);
 assert.ok(supervisor.includes('data-product-variance-detail'));
 assert.ok(supervisor.includes('counting-product-images'));
});

test('Counter exposes one persistent five-destination navigation and keeps recount secondary',()=>{
 const source=read('countflow.html');
 const nav=source.match(/<nav id="counterBottomNav"[\s\S]*?<\/nav>/)?.[0]||'';
 assert.ok(nav);
 for(const [tab,label] of [['today','اليوم'],['count','الجرد'],['history','سجلي'],['completed','العمليات المكتملة'],['account','حسابي']]){
  assert.ok(nav.includes('data-tab="'+tab+'"'));
  assert.ok(nav.includes(label));
 }
 assert.equal((nav.match(/data-tab=/g)||[]).length,5);
 for(const target of ['todayView','tab-count','tab-history','tab-completed','tab-account'])assert.ok(nav.includes('aria-controls="'+target+'"'));
 assert.match(source,/\.counter-bottom-nav\{[^}]*position:fixed[^}]*display:flex[^}]*justify-content:space-around/);
 assert.match(source,/\.counter-bottom-nav button\{[^}]*flex:1 1 0/);
 assert.match(source,/\.counter-bottom-nav button\.active\{[^}]*color:#2563eb/);
 assert.match(source,/padding:4px 4px max\(10px,env\(safe-area-inset-bottom\)\)/);
 assert.doesNotMatch(source,/@media\(min-width:720px\)\{\.counter-bottom-nav/);
 assert.match(source,/\.swal2-container\{z-index:1300!important\}/);
 assert.match(source,/function initCounterModalNavigationGuard\(\)/);
 assert.match(source,/activeCounterModalCount\+\+/);
 assert.match(source,/nav\.style\.setProperty\('pointer-events','none','important'\)/);
 assert.match(source,/result\.finally\(release\)/);
 assert.match(source,/nav\.style\.removeProperty\('pointer-events'\)/);
 assert.match(source,/Object\.defineProperty\(swal,'__counterBottomNavGuard'/);
 assert.match(source,/initCounterModalNavigationGuard\(\);/);
 assert.match(source,/!session\|\|!member\?'<div class="muted"[^>]*>لا توجد عملية جرد لعرض السجل/);
 assert.ok(source.includes('function paintCounterTab(tab)'));
 assert.ok(source.includes('async function openCounterTab(tab)'));
 assert.ok(source.includes('id="recountTasksDisclosure"'));
 assert.ok(!source.includes('data-tab="recounts"'));
 assert.ok(!source.includes('<div class="tabs">'));
 assert.ok(source.includes('</div><!-- /#counterWorkbench -->') && source.indexOf('</div><!-- /#counterWorkbench -->') < source.indexOf('<nav id="counterBottomNav"'),"The persistent navigation must be a sibling of the hidden workbench");
 assert.ok(source.includes("status','done'"));
 assert.ok(source.includes("status','completed'"));
 assert.ok(source.includes('count_get_counter_cart_page'));
 assert.ok(source.includes('completedLoadMoreBtn'));
});




test('Counter Realtime member channel refreshes on DELETE as well as INSERT and UPDATE',()=>{
 const source=read('countflow.html');
 const start=source.indexOf('async function subscribe()'),end=source.indexOf('let scanning=',start);
 assert.ok(start>=0&&end>start);
 const subscribe=source.slice(start,end);
 assert.match(subscribe, /\.on\('broadcast',\{event:'INSERT'\},handleMemberBroadcast\)/);
 assert.match(subscribe, /\.on\('broadcast',\{event:'UPDATE'\},handleMemberBroadcast\)/);
 assert.match(subscribe, /\.on\('broadcast',\{event:'DELETE'\},handleMemberBroadcast\)/);
 assert.match(source,/async function handleMemberBroadcast\(msg\)/);
});

test('Counter PWA manifest opens the Counter app and publishes installable PNG icons',()=>{
 const manifest=JSON.parse(read('countflow-counter.webmanifest'));
 assert.equal(manifest.start_url,'./countflow.html');
 assert.equal(manifest.scope,'./');
 assert.equal(manifest.display,'standalone');
 assert.ok(manifest.display_override.includes('standalone'));
 const html=read('countflow.html'),worker=read('countflow-sw.js'),build=read('scripts/build-pages.sh');
 assert.ok(html.includes('<link rel="manifest" href="./countflow-counter.webmanifest">'));
 assert.ok(html.includes('<link rel="apple-touch-icon" href="./countflow-counter-180.png">'));
 assert.ok(html.includes('<meta name="apple-mobile-web-app-capable" content="yes">'));
 assert.ok(html.includes('<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">'));
 const expected=[['./countflow-counter-180.png','180x180'],['./countflow-counter-192.png','192x192'],['./countflow-counter-512.png','512x512']];
 for(const [src,size] of expected){
  assert.ok(manifest.icons.some(icon=>icon.src===src&&icon.sizes===size));
  const bytes=fs.readFileSync(path.join(root,src.replace(/^\.\//,'')));
  assert.equal(bytes.subarray(0,8).toString('hex'),'89504e470d0a1a0a');
  assert.ok(worker.includes("'"+src+"'"));
  assert.ok(build.includes(src.slice(2)));
 }
 assert.ok(worker.includes("countflow-counter.webmanifest"));
 assert.ok(build.includes("countflow-counter.webmanifest"));
 assert.match(read('_headers'),/Content-Type: application\/manifest\+json/);
});


test('Counter install UX supports native browser prompts, installed state and iOS home-screen instructions',()=>{
 const source=read('countflow.html');
 assert.ok(source.includes('data-counter-install'));
 assert.match(source,/window\.addEventListener\('beforeinstallprompt'/);
 assert.match(source,/window\.addEventListener\('appinstalled'/);
 assert.match(source,/installEvent\.prompt\(\)/);
 assert.match(source,/installEvent\.userChoice/);
 assert.match(source,/window\.navigator\.standalone===true/);
 assert.match(source,/counterInstallConfirmed=true/);
 assert.match(source,/إضافة إلى الشاشة الرئيسية/);
 assert.match(source,/counterIsIOS\(\)/);
 assert.match(source,/initCounterInstall\(\);\s*boot\(\)/);
 const login=source.slice(source.indexOf('<section id="login"'),source.indexOf('<section id="workspace"'));
 const account=source.slice(source.indexOf('<div id="tab-account"'),source.indexOf('</div><!-- /#counterWorkbench -->'));
 assert.ok(login.includes('data-counter-install'),'Install action must be available before authentication');
 assert.ok(account.includes('data-counter-install'),'Install action must remain available from Account');
});

test('Shelf image Storage bucket remains private although photo capture and display are disabled',()=>{
 const migration=read('database/migrations/20261207161447_countflow_shelf_images_private_bucket_align_v1.sql');
 const supervisor=read('Countflow-supervisor.html'),counter=read('countflow.html');
 assert.match(migration,/SET public=false/);
 assert.match(migration,/SHELF_IMAGES_BUCKET_MUST_BE_PRIVATE/);
 assert.doesNotMatch(supervisor,/from\('count_shelf_images'\)|from\('shelf-images'\)/);
 assert.doesNotMatch(counter,/from\('count_shelf_images'\)|from\('shelf-images'\)/);
});

test('Completed counter history is bound to atomic assignment closure and retains live device enforcement',()=>{
 const migration=read('database/migrations/20261207160638_countflow_completed_counter_history_assignment_close_v1.sql');
 assert.ok(migration.includes("SET status='done'"));
 assert.ok(migration.includes("status IN ('assigned','active','paused')"));
 assert.ok(migration.includes("v_session_status <> 'completed'"));
 assert.ok(migration.includes("a.status='done'"));
 assert.ok(!migration.includes('SECURITY DEFINER'));
});


test('Account tab reports device tracking and last successful sync without approval gating',()=>{
 const source=read('countflow.html');
 assert.ok(source.includes('accountLastSync'));
 assert.ok(source.includes('countflow-last-successful-sync:'));
 assert.match(source,/مسجل للحضور ومؤشرات الأداء/);
 assert.doesNotMatch(source,/countflow-device-approved:|اعتماد الجهاز|غير معتمد/);
 assert.doesNotMatch(source,/إدارة المستخدمين والأدوار والصلاحيات تظل في النظام الإداري/);
});

test('Counter product-read RLS is consolidated without losing completed-assignment access',()=>{
 const migration=read('database/migrations/20261207162417_count_products_read_policy_consolidation_v1.sql');
 assert.ok(migration.includes('count_products_completed_counter_history_read'));
 assert.ok(migration.includes("s.status='completed'"));
 assert.ok(migration.includes("a.status='done'"));
 assert.ok(migration.includes('counter_can_read_location'));
 assert.ok(migration.includes('CREATE POLICY count_products_read'));
});

test("Supervisor PWA has an app-specific launch target and is included in Pages and service-worker assets", () => {
  const manifest = JSON.parse(read("countflow-supervisor.webmanifest"));
  assert.equal(manifest.start_url, "./Countflow-supervisor.html");
  assert.equal(manifest.id, "./Countflow-supervisor.html");
  assert.equal(manifest.display, "standalone");
  assert.ok(manifest.icons.some((icon) => icon.sizes === "192x192"));
  assert.ok(manifest.icons.some((icon) => icon.sizes === "512x512"));
  assert.ok(read("Countflow-supervisor.html").includes('rel="manifest" href="./countflow-supervisor.webmanifest"'));
  assert.ok(read("countflow-sw.js").includes("'./countflow-supervisor.webmanifest'"));
  assert.ok(read("scripts/build-pages.sh").includes("countflow-supervisor.webmanifest"));
  assert.ok(read("_headers").includes("/countflow-supervisor.webmanifest"));
});

test("Shared CountFlow core owns the PWA installation lifecycle", () => {
  const core = read("countflow-core.js");
  const supervisor = read("Countflow-supervisor.html");
  assert.match(core, /function createInstallController\(onState\)/);
  assert.match(core, /beforeinstallprompt/);
  assert.match(core, /appinstalled/);
  assert.match(core, /createInstallController: createInstallController/);
  assert.match(supervisor, /CF_Core\.createInstallController\(state=>/);
});

test("Supervisor rotation migration is permission-gated, transactional and preserves count history", () => {
  const migration = read("database/migrations/20261208000226_countflow_supervisor_team_rotation_v1.sql");
  assert.match(migration, /SECURITY DEFINER/);
  assert.match(migration, /SET search_path TO ''/);
  assert.match(migration, /counting_private\.has_project_permission/);
  assert.match(migration, /count\.entry\.create/);
  assert.match(migration, /count_session_team_members/);
  assert.match(migration, /count_history_preserved/);
  assert.match(migration, /REVOKE ALL ON FUNCTION public\.count_rotate_session_member/);
  assert.match(migration, /GRANT EXECUTE ON FUNCTION public\.count_rotate_session_member[\s\S]*TO authenticated/);
  assert.doesNotMatch(migration, /^\s*DELETE\s+/im);
});



test("Counter Today empty-state renderer does not depend on removed guidance nodes", () => {
  const counter = read("countflow.html");
  const start = counter.indexOf("function renderTodayView(message){");
  const end = counter.indexOf("async function openAssignedSession(", start);
  assert.ok(start >= 0 && end > start, "Today renderer must remain a bounded controller function");
  const renderer = counter.slice(start, end);
  assert.ok(!renderer.includes("empty.querySelector('span')"), "No secondary coaching span exists in the empty-state DOM");
  assert.ok(renderer.includes("$('todayMessage').textContent=message||'';"), "Default Today guidance must not be rendered");
  assert.ok(counter.includes('<div id="todayEmpty" class="today-empty hidden"><strong>'), "The neutral empty state retains its heading");
});

test("Counter top-level labels are neutral operational states, not navigation instructions", () => {
  const counter = read("countflow.html");
  for (const phrase of [
    "تظهر هنا عملياتك المسندة فقط",
    "اختر عملية من قائمة اليوم",
    "يظهر هنا نطاق الموقع المسند إليك فقط",
    "اختر بطاقة لفتح العملية",
  ]) assert.ok(!counter.includes(phrase), "Removed user guidance: "+phrase);
  assert.ok(counter.includes("$('projectName').textContent='CountFlow';"));
  assert.ok(counter.includes("$('sessionName').textContent='لا توجد عملية محددة';"));
});

test("Supervisor Playwright mock defines the database alias inside its owner-workflow init script", () => {
  const e2e = read("tests/e2e/smoke.spec.ts");
  const start = e2e.indexOf("if (configureOwnerWorkflow) {");
  const end = e2e.indexOf("if (configureSupervisorWorkspace)", start);
  assert.ok(start >= 0 && end > start, "Owner workflow fixture must have a bounded init-script scope");
  const fixture = e2e.slice(start, end);
  assert.ok(fixture.includes("const db = mockDb;"), "Role-scoped RPC mocks require the local database alias");
  assert.ok(fixture.includes("db.rpc = async (name: string, args: any) =>"), "The mock must override the scoped RPC handler");
});

test("Supervisor app entry is status-only and preserves the full empty workspace without membership", () => {
  const supervisor=read("Countflow-supervisor.html");
  assert.ok(supervisor.includes("count_user_accounts"));
  assert.ok(supervisor.includes("accountRow?.status!=='active'"));
  assert.ok(!supervisor.includes("count_my_account_app_role"));
  assert.ok(supervisor.includes("لا توجد عمليات مسندة إليك حاليًا"));
  assert.ok(supervisor.includes("document.querySelector('.nav-tabs')?.classList.remove('hidden')"));
  assert.ok(supervisor.includes("['tab-today','tab-operations','tab-team','tab-kpis'].forEach(id=>$(id)?.classList.remove('hidden'))"));
  assert.ok(supervisor.includes("supervisorMemberships=[];member=null"));
  assert.ok(supervisor.includes("await loadProjects()"));
});

test("Supervisor startup retries its Supabase CDN dependency and reuses the existing session after transient lookup failures", () => {
  const supervisor = read("Countflow-supervisor.html");
  assert.ok(supervisor.includes("window.CF_SUPABASE_READY"), "Supervisor must wait for an explicit dependency bootstrap");
  assert.ok(supervisor.includes("https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2"));
  assert.ok(supervisor.includes("https://unpkg.com/@supabase/supabase-js@2"), "A secondary CDN must recover a blocked primary host");
  assert.ok(supervisor.includes("SUPABASE_CDN_TIMEOUT"), "A stalled CDN request must not leave the app waiting indefinitely");
  assert.ok(supervisor.includes("async function retrySupervisorAuthentication()"));
  assert.ok(supervisor.includes("if(!current?.session)"), "A retry must reuse a valid stored session rather than forcing password re-entry");
  assert.ok(supervisor.includes("window.addEventListener('online'"), "Membership verification must recover after connectivity returns");
  assert.ok(supervisor.includes("sb.auth.onAuthStateChange((event)=>{"), "A revoked session must return the user to the login screen");
  assert.ok(supervisor.includes("if(event!=='SIGNED_OUT')return;"), "Only a confirmed signed-out event clears the supervisor workspace");
  assert.ok(supervisor.includes("try{await subscribe();await loadProjects()}catch(error){"), "The personal membership topic must be connected before operation discovery");
  assert.ok(supervisor.includes("إعادة المحاولة"), "A failed project bootstrap must expose an explicit retry action");
  assert.ok(supervisor.includes("if(user)auth()"), "Reconnect must re-check membership without signing out the authenticated user");
});


test("Admin login retains an authenticated session when post-auth bootstrap data loading fails", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf("$('loginForm').addEventListener('submit'");
 const end=admin.indexOf("async function loadClients()",start);
 assert.ok(start>=0&&end>start,"Could not isolate the Admin login submit handler");
 const handler=admin.slice(start,end);
 assert.match(handler,/catch\(err\)\{console\.error\('Admin sign-in failed',err\);if\(state\.user&&state\.accountAccessVerified\)\{showApp\(\);fail\('تعذر تحميل بعض بيانات النظام\./,
  "A valid authenticated user must keep the Admin shell visible after recoverable bootstrap failure, but only after status verification");
 assert.match(handler,/else showLogin\(friendlyErrorMessage\(err\)\)/,
  "A failed sign-in without a verified authenticated user must still show the login error");
 assert.match(admin,/if\(state\.accountAccessVerified!==true\)\{\$\('appView'\)\.classList\.add\('hidden'\)/,
  "Admin must fail closed and keep the app shell hidden until account status is verified");
 assert.match(admin,/if\(accountStatusError\)\{showLogin\('تعذر التحقق من حالة الحساب/,
  "A failed account-status lookup must not be treated as an active account");
 assert.equal((admin.match(/db\.auth\.signOut\(\)/g)||[]).length,0,
  "Admin must not revoke all user sessions during local access denial or logout");
  assert.equal((admin.match(/db\.auth\.signOut\(\{scope:'local'\}\)/g)||[]).length,2,
  "All Admin logout paths must terminate only the local session");
 const counter=read("countflow.html");
 assert.equal((counter.match(/sb\.auth\.signOut\(\)/g)||[]).length,0,
  "Counter must not revoke all user sessions when leaving this device");
 assert.equal((counter.match(/sb\.auth\.signOut\(\{scope:'local'\}\)/g)||[]).length,2,
  "Both Counter logout paths must use local scope");
});

test("Account-active RLS policies use the authenticated-user wrapper without exposing the generic helper", () => {
 const migration=read("database/migrations/20261208040333_countflow_account_active_rls_policy_wrapper_v1.sql");
 for(const policy of [
  "count_products_read",
  "count_sessions_read",
  "count_shelf_images_insert",
  "count_shelf_images_read",
  "shelf_images_counter_delete_unregistered_own",
  "shelf_images_counter_read",
  "shelf_images_counter_upload",
 ]) assert.ok(migration.includes("'" + policy + "'"),"Missing policy repair: "+policy);
 assert.ok(migration.includes("counting_private.is_my_countflow_account_active()"),"The RLS migration must use the current-user wrapper");
 assert.match(migration,/has_function_privilege\('authenticated', 'counting_private\.is_countflow_account_active\(uuid\)', 'EXECUTE'\)/,
  "The generic account-id helper must remain uncallable by authenticated users");
 assert.match(migration,/COUNTFLOW_GENERIC_ACCOUNT_HELPER_MUST_REMAIN_PRIVATE/);
 assert.match(migration,/ALTER POLICY/);
 assert.doesNotMatch(migration,/GRANT EXECUTE ON FUNCTION counting_private\.is_countflow_account_active/);
});

test("Counter My Log uses the member-scoped aggregate instead of reading individual count rows", () => {
  const counter = read("countflow.html");
  const start = counter.indexOf("async function loadMyLog(force=false)");
  const end = counter.indexOf("function closeMyLogDetail(", start);
  assert.ok(start >= 0 && end > start);
  const loader = counter.slice(start, end);
  assert.match(loader, /count_get_counter_my_log/);
  assert.match(loader, /p_session_id:session\.id,p_device_id:deviceId/);
  assert.doesNotMatch(loader, /from\('count_entries'\)/);
  assert.match(counter, /function renderMyLog\(\)/);
  assert.match(counter, /buildMyLogViewModel/);
  assert.match(counter, /my-log-shelf-group/);
  assert.match(counter, /count_record_correction_entry/);
  assert.match(counter, /myLogCards'\)\.addEventListener\('click'/);
});
test("Counter Bulk and card deletion are append-only correction events", () => {
  const counter = read("countflow.html");
  assert.match(counter, /rpcName='count_record_correction_entry'/);
  assert.match(counter, /correction_action:action/);
  assert.match(counter, /entry_kind:'correction'/);
  assert.doesNotMatch(counter, /\.from\('count_entries'\)\.(update|delete)\(/);
});

test("Counter My Log groups effective rows by site then shelf then product", () => {
  const source=read("countflow.html");
  const start=source.indexOf("function buildMyLogViewModel(");
  const end=source.indexOf("function myLogUnitBreakdownText(",start);
  assert.ok(start>=0&&end>start);
  const helper=source.slice(start,end);
  const build=vm.runInNewContext("(()=>{"+helper+";return buildMyLogViewModel})()");
  const locationRows=[
    {id:"site-b",name:"الموقع ب",code:"B",location_type:"market",parent_id:null,sort_order:2},
    {id:"shelf-b1",name:"B1",code:"B1",location_type:"shelf",parent_id:"site-b",sort_order:1},
    {id:"site-a",name:"الموقع أ",code:"A",location_type:"warehouse",parent_id:null,sort_order:1},
    {id:"shelf-a2",name:"A2",code:"A2",location_type:"shelf",parent_id:"site-a",sort_order:2},
    {id:"shelf-a1",name:"A1",code:"A1",location_type:"shelf",parent_id:"site-a",sort_order:1}
  ];
  const products={p1:{id:"p1",name:"تفاح",base_unit:"قطعة"},p2:{id:"p2",name:"مياه",base_unit:"قطعة"},p3:{id:"p3",name:"أرز",base_unit:"قطعة"}};
  const rows=[
    {product_id:"p3",location_id:"shelf-b1"},
    {product_id:"p3",location_id:"shelf-a2"},
    {product_id:"p2",location_id:"shelf-a1"},
    {product_id:"p1",location_id:"shelf-a1"}
  ];
  const groups=JSON.parse(JSON.stringify(build(rows,products,locationRows,locationRows.filter(row=>row.location_type==="market"||row.location_type==="warehouse"))));
  assert.deepEqual(groups.map(site=>site.siteLabel),["الموقع أ","الموقع ب"]);
  assert.deepEqual(groups[0].shelves.map(shelf=>shelf.shelfLabel),["A1","A2"]);
  assert.deepEqual(groups[0].shelves[0].cards.map(card=>card.name),["تفاح","مياه"]);
  assert.deepEqual(groups[1].shelves[0].cards.map(card=>card.name),["أرز"]);
});
test("Counter My Log creates one product-location-shelf card and preserves server totals in base units", () => {
  const source=read("countflow.html");
  const start=source.indexOf("function buildMyLogViewModel(");
  const end=source.indexOf("function myLogUnitBreakdownText(",start);
  assert.ok(start>=0&&end>start);
  const build=vm.runInNewContext("(()=>{"+source.slice(start,end)+";return buildMyLogViewModel})()");
  const locations=[
    {id:"site-1",name:"الموقع",code:"S",location_type:"warehouse",parent_id:null,sort_order:1},
    {id:"shelf-1",name:"رف 1",code:"S1",location_type:"shelf",parent_id:"site-1",sort_order:1},
    {id:"shelf-2",name:"رف 2",code:"S2",location_type:"shelf",parent_id:"site-1",sort_order:2}
  ];
  const products={p1:{id:"p1",name:"صنف أ",base_unit:"pcs"},p2:{id:"p2",name:"صنف ب",base_unit:"pcs"}};
  const rows=[
    {product_id:"p1",location_id:"shelf-1",counted_qty:24,base_unit:"pcs"},
    {product_id:"p1",location_id:"shelf-2",counted_qty:12,base_unit:"pcs"},
    {product_id:"p2",location_id:"shelf-1",counted_qty:20,base_unit:"pcs"}
  ];
  const groups=JSON.parse(JSON.stringify(build(rows,products,locations,[locations[0]])));
  const cards=groups.flatMap(site=>site.shelves.flatMap(shelf=>shelf.cards));
  assert.equal(cards.length,3,"One visible card is produced for each unique product/location shelf key.");
  const totals=new Map(cards.map(card=>[card.row.product_id+"|"+card.row.location_id,{
    quantity:card.row.counted_qty,unit:card.row.base_unit
  }]));
  assert.deepEqual([...totals.entries()].sort(),[
    ["p1|shelf-1",{quantity:24,unit:"pcs"}],
    ["p1|shelf-2",{quantity:12,unit:"pcs"}],
    ["p2|shelf-1",{quantity:20,unit:"pcs"}]
  ]);
});



test("Counter My Log highlights every repeated product card across three locations and leaves unique products plain", () => {
  const source = read("countflow.html");
  const start = source.indexOf("function buildMyLogViewModel(");
  const end = source.indexOf("async function renderMyLogUnknownEntries(", start);
  assert.ok(start >= 0 && end > start, "My Log view-model and renderer must remain a bounded display path");
  const renderer = source.slice(start, end);
  const box = { innerHTML: "" };
  const locationRows = [
    { id: "site-a", name: "مخزن أ", code: "A", location_type: "warehouse", parent_id: null, sort_order: 1 },
    { id: "shelf-a1", name: "A1", code: "A1", location_type: "shelf", parent_id: "site-a", sort_order: 1 },
    { id: "shelf-a2", name: "A2", code: "A2", location_type: "shelf", parent_id: "site-a", sort_order: 2 },
    { id: "site-b", name: "ماركت ب", code: "B", location_type: "market", parent_id: null, sort_order: 2 },
    { id: "shelf-b1", name: "B1", code: "B1", location_type: "shelf", parent_id: "site-b", sort_order: 1 }
  ];
  const rows = [
    { product_id: "p-duplicate", location_id: "shelf-a1", counted_qty: 12, base_unit: "قطعة", unit_breakdown: [] },
    { product_id: "p-duplicate", location_id: "shelf-a2", counted_qty: 7, base_unit: "قطعة", unit_breakdown: [] },
    { product_id: "p-duplicate", location_id: "shelf-b1", counted_qty: 4, base_unit: "قطعة", unit_breakdown: [] },
    { product_id: "p-unique", location_id: "shelf-a1", counted_qty: 3, base_unit: "قطعة", unit_breakdown: [] }
  ];
  const products = {
    "p-duplicate": { id: "p-duplicate", name: "صنف متعدد", barcode: "1001", base_unit: "قطعة" },
    "p-unique": { id: "p-unique", name: "صنف فريد", barcode: "1002", base_unit: "قطعة" }
  };
  const context = {
    $: id => id === "myLogCards" ? box : null,
    session: { id: "session-1" },
    member: { id: "member-1" },
    myLogRows: rows,
    myLogProducts: products,
    allLocations: locationRows,
    counterSites: locationRows.filter(row => row.location_type === "warehouse" || row.location_type === "market"),
    myLogImageUrls: {},
    PRODUCT_IMAGE_FALLBACK: "fallback.png",
    esc: value => String(value)
  };
  vm.runInNewContext(renderer + "\nrenderMyLog();", context);
  const html = box.innerHTML;
  assert.equal((html.match(/class="my-log-card duplicate-card"/g) || []).length, 3,
    "Every card for the product present in three locations must be highlighted");
  assert.equal((html.match(/class="my-log-card"/g) || []).length, 1,
    "A product present in one location must remain unhighlighted");
  assert.equal((html.match(/class="my-log-warning"/g) || []).length, 3,
    "Every duplicated card must display its warning icon");
  assert.equal((html.match(/⚠️/g) || []).length, 3,
    "The warning icon must appear only on repeated product cards");
});

test("Counter My Log correction queue payload maps every supported reason to an append-only event", () => {
  const source=read("countflow.html"),start=source.indexOf("function buildMyLogCorrectionQueueEvent("),end=source.indexOf("async function createCorrectionEvent(",start);
  assert.ok(start>=0&&end>start);
  const helper=source.slice(start,end),build=vm.runInNewContext("(()=>{"+helper+";return buildMyLogCorrectionQueueEvent})()");
  const common={clientEventId:"evt-1",createdAt:"2026-12-10T12:00:00.000Z",projectId:"project-1",memberId:"member-1",sessionId:"session-1",deviceId:"device-1",productId:"product-1",locationId:"shelf-1",baseUnit:"قطعة",scanCode:"1001"};
  const bulk=build({...common,reason:"BULK_EDIT",quantityDelta:-3,targetQuantity:7});
  assert.equal(bulk.entry_kind,"correction");assert.equal(bulk.correction_action,"bulk_replace");assert.equal(bulk.correction_target_quantity,7);assert.equal(bulk.quantity,-3);
  const piece=build({...common,reason:"ADD_PIECE",quantityDelta:2,inputQuantity:2,inputUnit:"قطعة"});
  assert.equal(piece.correction_action,"add_piece");assert.equal(piece.correction_target_quantity,null);assert.equal(piece.correction_input_quantity,2);assert.equal(piece.unit,"قطعة");
  const carton=build({...common,reason:"ADD_UNIT",quantityDelta:24,inputQuantity:2,inputUnit:"كرتونة",factorToBase:12});
  assert.equal(carton.correction_action,"add_unit");assert.equal(carton.correction_input_quantity,2);assert.equal(carton.correction_input_unit,"كرتونة");assert.equal(carton.quantity,2);assert.equal(carton.unit,"كرتونة");
  const deleted=build({...common,reason:"DELETE_CARD",quantityDelta:-7,targetQuantity:0});
  assert.equal(deleted.correction_action,"delete_card");assert.equal(deleted.correction_target_quantity,0);
  assert.throws(()=>build({...common,reason:"ADD_UNIT",quantityDelta:1,inputQuantity:1,inputUnit:"قطعة",factorToBase:1}),/ADD_UNIT_FACTOR_MISMATCH/);
  assert.throws(()=>build({...common,reason:"UNREGISTERED",quantityDelta:1}),/INVALID_MY_LOG_CORRECTION_REASON/);
});

test("Counter My Log view model omits zero and negative effective totals after correction", () => {
  const source=read("countflow.html"),start=source.indexOf("function buildMyLogViewModel("),end=source.indexOf("function myLogUnitBreakdownText(",start);
  assert.ok(start>=0&&end>start);
  const helper=source.slice(start,end),build=vm.runInNewContext("(()=>{"+helper+";return buildMyLogViewModel})()");
  const locations=[{id:"site-1",name:"الموقع",code:"S",location_type:"warehouse",parent_id:null,sort_order:1},{id:"shelf-1",name:"رف 1",code:"S1",location_type:"shelf",parent_id:"site-1",sort_order:1}];
  const rows=[{product_id:"deleted",location_id:"shelf-1",counted_qty:0},{product_id:"negative",location_id:"shelf-1",counted_qty:-2},{product_id:"active",location_id:"shelf-1",counted_qty:4}];
  const products={deleted:{id:"deleted",name:"محذوف"},negative:{id:"negative",name:"سالب"},active:{id:"active",name:"باقٍ"}};
  const groups=JSON.parse(JSON.stringify(build(rows,products,locations,[locations[0]])));
  assert.equal(groups.length,1);assert.deepEqual(groups[0].shelves[0].cards.map(card=>card.row.product_id),["active"]);
});

test("Counter resolveBarcode classifies assigned locations, registered units, products and unknown codes", async () => {
  const counter=read("countflow.html");
  const start=counter.indexOf("function normalizeCounterBarcode(");
  const end=counter.indexOf("async function showCounterBarcodeAlert(",start);
  assert.ok(start>=0&&end>start,"Typed resolver source must be isolated");
  const resolverSource=counter.slice(start,end);
  const product={id:"p1",project_id:"project-1",sku:"SKU-1",barcode:"PRODUCT-1",name:"صنف تجريبي",base_unit:"قطعة",units:[{name:"كرتونة",factor_to_base:12,barcode:"UNIT-12"}]};
  const calls=[],rpcCalls=[];
  const fakeSb={rpc:async(name,args)=>{rpcCalls.push({name,args});return {data:null,error:null}},from(table){
    const filters={table};
    const query={
      select(){return query},
      eq(key,value){filters[key]=value;return query},
      contains(key,value){filters[key]=value;return query},
      limit(){calls.push({...filters});let data=[];
        if(table==="count_products"&&filters.units)data=filters.units[0].barcode==="UNIT-12"?[product]:[];
        else if(table==="count_products"&&filters.barcode)data=filters.barcode==="PRODUCT-1"?[product]:[];
        else if(table==="count_products"&&filters.sku)data=filters.sku==="SKU-1"?[product]:[];
        return Promise.resolve({data,error:null});
      }
    };
    return query;
  }};
  const site={id:"site-1",code:"SITE-1",name:"المخزن",location_type:"warehouse",parent_id:null};
  const location={id:"loc-1",code:"LOC-1",name:"رف 1",location_type:"shelf",parent_id:"site-1"};
  let testScanStage=1;
  const context={
    counterSessionAllowsCounting:status=>["planned","active","paused","review"].includes(String(status||"")),
    session:{status:"active"},member:{status:"active",app_permission:"app.counter.access"},project:{id:"project-1"},sb:fakeSb,navigator:{onLine:true},getCounterScanSequenceState:()=>testScanStage,
    counterSites:[site],locations:[location],allLocations:[site,location],selectedCounterSiteId:null,
    counterIsSiteLocation:row=>["site","warehouse","market"].includes(row.location_type),
    counterIsDescendantOf:(id,ancestor)=>id===ancestor||(id==="loc-1"&&ancestor==="site-1"),
    counterUnitRows:item=>[{name:item.base_unit,isBase:true,barcode:item.barcode},...item.units.map(unit=>({...unit,isBase:false}))],
    $:id=>({value:""})
  };
  const resolve=vm.runInNewContext("(()=>{"+resolverSource+";return resolveBarcode})()",context);
  const shelf=await resolve("LOC-1");
  assert.equal(shelf.type,"location");assert.equal(shelf.data.kind,"shelf");assert.equal(shelf.data.location.id,"loc-1");
  assert.equal(calls.length,0,"Assigned location code must resolve before product/unit queries");
  testScanStage=0;
  const siteResult=await resolve("SITE-1");
  assert.equal(siteResult.type,"location");assert.equal(siteResult.data.kind,"site");
  testScanStage=2;
  const unit=await resolve("UNIT-12");
  assert.equal(unit.type,"unit");assert.equal(unit.data.product.id,"p1");assert.equal(unit.data.unit.name,"كرتونة");
  const item=await resolve("PRODUCT-1");
  assert.equal(item.type,"product");assert.equal(item.data.product.id,"p1");
  const unknown=await resolve("NOT-FOUND");
  assert.equal(unknown.type,"unknown");
  assert.ok(calls.some(row=>row.barcode==="PRODUCT-1"),"Product lookup must use count_products.barcode");
  assert.ok(calls.some(row=>row.units),"Unit lookup must query the existing units JSONB");
});

test("Counter three-field handler saves unknown branch, shelf and item identifiers directly to count_entries", () => {
  const source=read("countflow.html");
  assert.ok(source.includes("async function handleCounterBarcodeEntry(options={})"));
  assert.ok(source.includes("await captureUnknownLocationBarcode(code,sequenceAtStart)"));
  assert.ok(source.includes("await beginUnknownProductDraft(code)"));
  assert.ok(source.includes("async function saveDirectUnknownCountEntry()"));
  assert.ok(source.includes("return saveDirectUnknownCountEntry()"));
  assert.ok(source.includes("async function syncUnknownCountEntryDirectly(x)"));
  assert.ok(source.includes("sb.from('count_entries').insert(payload)"));
  assert.ok(!source.includes("count_record_unknown_entry"));
  for (const retired of ["count_submit_pending_intake","count_pending_intakes","count_pending_intake_resolutions"]) {
    assert.ok(!source.includes(retired), "Counter must not access retired table/RPC "+retired);
  }
  for (const id of ["branchBarcodeInput","shelfBarcodeInput","itemBarcodeInput"]) assert.ok(source.includes('id="'+id+'"'));
  assert.doesNotMatch(source,/unifiedBarcode|handleUnifiedBarcodeEntry/);
  assert.doesNotMatch(source,/async function findLocation\(\)/);
});

test("Counter unknown-entry idempotency accepts either exact legacy or normalized unknown-unit pairs", () => {
  const source=read("countflow.html");
  const start=source.indexOf("function counterUnknownDuplicatePayloadMatches(");
  const end=source.indexOf("async function syncUnknownCountEntryDirectly(",start);
  assert.ok(start>=0&&end>start,"Unknown-event replay validator must remain independently testable");
  const helper=source.slice(start,end);
  const matches=vm.runInNewContext("(()=>{"+helper+";return counterUnknownDuplicatePayloadMatches})()",{
    Number,Boolean,COUNTER_UNKNOWN_ITEM_NOTE_PREFIX:"وصف مجهول: "
  });
  const legacy={
    project_id:"project-1",session_id:"session-1",member_id:"member-1",client_event_id:"event-1",device_id:"device-1",
    product_id:null,location_id:null,branch_location_id:null,quantity:7,unit:"كرتونة",scan_code:"6221000998877",
    counted_at:"2026-12-15T10:00:00.000Z",note:"عبوة مفتوحة",raw_barcode:"6221000998877",
    raw_shelf_barcode:"SHELF-UNKNOWN",raw_branch_barcode:"BRANCH-UNKNOWN",entry_kind:"count",revision:1,count_round:1,
    correction_action:null,correction_target_quantity:null,supersedes_id:null,recount_task_id:null
  };
  const payload={...legacy,unit:"وحدة",note:["عبوة مفتوحة","الوحدة المطلوبة: كرتونة"].join(String.fromCharCode(10))};
  const normalized={id:"entry-1",...payload};
  assert.equal(matches(normalized,payload,legacy),true,"The normalized same-event payload is idempotent");
  assert.equal(matches({...legacy,id:"legacy-entry"},payload,legacy),true,"The exact pre-migration unit/note pair remains retryable");
  assert.equal(matches({...normalized,product_id:"resolved-product",location_id:"resolved-shelf",branch_location_id:"resolved-branch"},payload,legacy),true,"Resolver-linked IDs may be filled from original raw identifiers");
  assert.equal(matches({...normalized,location_id:"wrong-shelf",raw_shelf_barcode:"OTHER-SHELF"},payload,legacy),false,"A changed raw shelf context is rejected");
  assert.equal(matches({...normalized,branch_location_id:"wrong-branch",raw_branch_barcode:"OTHER-BRANCH"},payload,legacy),false,"A changed raw branch context is rejected");
  assert.equal(matches({...normalized,member_id:"other-member"},payload,legacy),false,"An event key cannot be replayed by another member");
  assert.equal(matches({...normalized,quantity:8},payload,legacy),false,"An event key cannot be replayed with another quantity");
  assert.equal(matches({...normalized,unit:"قطعة"},payload,legacy),false,"A mixed unit/note pair is rejected");
  assert.equal(matches({...normalized,note:"غير مطابق"},payload,legacy),false,"A changed note is rejected");
  assert.equal(matches({...normalized,counted_at:"2026-12-15T10:00:01.000Z"},payload,legacy),true,"counted_at is sync time and may differ");
  assert.ok(source.includes("counted_at:new Date().toISOString()"),"Authenticated unknown-entry inserts use current sync time");
  assert.ok(source.includes("five-minute freshness window"),"The sync timestamp policy remains documented");
  assert.ok(source.includes("IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD"));
});

test("Counter direct unknown count queue payload preserves raw identifiers and generic unknown units while registered units remain intact", () => {
  const source=read("countflow.html");
  const start=source.indexOf("function buildCounterUnknownCountQueueEvent(");
  const end=source.indexOf("function renderUnknownCountProductDraft(",start);
  const helperStart=source.indexOf("const COUNTER_UNKNOWN_ITEM_NOTE_PREFIX=");
  assert.ok(start>=0&&end>start&&helperStart>=0,"Direct unknown event and unit normalizer must remain independently testable");
  const helper=source.slice(helperStart,end);
  const build=vm.runInNewContext("(()=>{"+helper+";return buildCounterUnknownCountQueueEvent})()",{
    id:()=>"event-unknown-1",session:{id:"session-1"},project:{id:"project-1"},member:{id:"member-1"},deviceId:"device-1",Date,String,Number
  });
  const event=build({
    product_id:null,location_id:null,branch_location_id:null,quantity:7,unit:"كرتونة",
    scan_code:"6221000998877",note:"عبوة مفتوحة",raw_barcode:"6221000998877",
    raw_shelf_barcode:"QA_SHELF_UNKNOWN",raw_branch_barcode:"QA_BRANCH_UNKNOWN"
  });
  assert.equal(event.entry_kind,"unknown_count_entry");
  assert.equal(event.client_event_id,"event-unknown-1");
  assert.equal(event.project_id,"project-1");
  assert.equal(event.session_id,"session-1");
  assert.equal(event.member_id,"member-1");
  assert.equal(event.device_id,"device-1");
  assert.equal(event.product_id,null);
  assert.equal(event.location_id,null);
  assert.equal(event.quantity,7);
  assert.equal(event.unit,"وحدة");
  assert.deepEqual(event.note.split(String.fromCharCode(10)),["عبوة مفتوحة","الوحدة المطلوبة: كرتونة"]);
  assert.equal(event.scan_code,"6221000998877");
  assert.equal(event.raw_barcode,"6221000998877");
  assert.equal(event.raw_shelf_barcode,"QA_SHELF_UNKNOWN");
  assert.equal(event.raw_branch_barcode,"QA_BRANCH_UNKNOWN");
  assert.ok(event.created_at);

  const known=build({product_id:"known-product",quantity:2,unit:"كرتونة",note:"معلومة"});
  assert.equal(known.unit,"كرتونة","Known products retain the Admin-registered unit");
  assert.equal(known.note,"معلومة");

  const descriptionOnly=build({product_id:null,quantity:3,unit:"قطعة",note:["وصف مجهول: عبوة","نوع العد: piece","ملاحظات العداد:",""].join(String.fromCharCode(10))});
  assert.equal(descriptionOnly.unit,"وحدة");
  assert.match(descriptionOnly.note,/الوحدة المطلوبة: قطعة/);

  const marker=build({product_id:null,quantity:0,unit:"وحدة",scan_code:"QA_BRANCH_UNKNOWN",raw_branch_barcode:"QA_BRANCH_UNKNOWN"});
  assert.equal(marker.quantity,0);
  assert.equal(marker.raw_branch_barcode,"QA_BRANCH_UNKNOWN");
  assert.equal(marker.raw_shelf_barcode,null);
});

test("Counter three-step scan context accepts saved unknown raw branch and shelf barcodes without inventing database locations", () => {
  const source=read("countflow.html");
  const start=source.indexOf("function counterScanSequenceState(");
  const end=source.indexOf("function getCounterScanSequenceState(",start);
  assert.ok(start>=0&&end>start);
  const helper=source.slice(start,end);
  const state=vm.runInNewContext("(()=>{"+helper+";return counterScanSequenceState})()",{
    locations:[{id:"shelf-1",location_type:"shelf",parent_id:"site-1"}],allLocations:[],
    counterIsSiteLocation:row=>["site","warehouse"].includes(row.location_type),
    counterIsDescendantOf:(child,parent)=>child==="shelf-1"&&parent==="site-1"
  });
  assert.equal(state("","",null,null),0);
  assert.equal(state("","", "QA_BRANCH_UNKNOWN", null),1);
  assert.equal(state("","", "QA_BRANCH_UNKNOWN", "QA_SHELF_UNKNOWN"),2);
  assert.equal(state("site-1","",null,"QA_SHELF_UNKNOWN"),2);
  assert.equal(state("site-1","shelf-1",null,null),2);
});

test("Counter routes unresolved offline barcodes into direct count entry events instead of rejecting them or creating pending intakes", () => {
  const source=read("countflow.html");
  assert.ok(source.includes("await captureUnknownLocationBarcode(code,sequenceAtStart)"));
  assert.ok(source.includes("await beginUnknownProductDraft(code)"));
  assert.ok(source.includes("async function syncUnknownCountEntryDirectly(x)"));
  assert.ok(source.includes("sb.from('count_entries').insert(payload)"));
  assert.ok(!source.includes("count_record_unknown_entry"));
  assert.ok(source.includes("entry_kind:'unknown_count_entry'"));
  assert.ok(source.includes("raw_barcode:rawProduct"));
  assert.ok(source.includes("raw_shelf_barcode:rawShelfBarcode"));
  assert.ok(source.includes("raw_branch_barcode:rawBranchBarcode"));
  assert.ok(source.includes("entry_kind==='legacy_unknown_capture'"));
  assert.doesNotMatch(source,/count_submit_pending_intake|count_pending_intakes|count_pending_intake_resolutions/);
  assert.doesNotMatch(source,/unifiedBarcode|handleUnifiedBarcodeEntry/);
});


test("Supervisor and Control concise unknown-record notices preserve ledger isolation and legacy resolution ownership", () => {
  const supervisor=read("Countflow-supervisor.html");
  const control=read("countflow-control.html");
  assert.ok(supervisor.includes("unknown-count-entry-card"), "Supervisor continues to show direct unknown count_entries as read-only operational records.");
  assert.doesNotMatch(supervisor,/\.from\(['"]count_pending_intakes|\.from\(['"]count_pending_intake_resolutions|loadPendingIntakes|renderPendingIntakes/);
  assert.ok(supervisor.includes("legacy — Owner decision — system-private"));
  assert.ok(!supervisor.includes("سجلات مجهولة من المسار السابق"), "Supervisor UI must not expose legacy implementation detail.");
  assert.ok(supervisor.includes("assignLocationScopeHint"));
  assert.ok(control.includes("الأصفر مع الأحمر: معلومة مجهولة عند المسح، ولا تدخل الرصيد المعتمد قبل الربط"));
  assert.ok(control.includes("LEGACY INTAKE RESOLUTION: this app continues to resolve count_pending_intakes"));
  assert.ok(control.includes("count_resolve_pending_intake"));
});

test("Control monitor displays pending field intakes and resolves them through the atomic server RPC", () => {
  const source=read("countflow-control.html");
  assert.ok(source.includes('id="pendingIntakesPanel"'));
  assert.ok(source.includes("count_pending_intakes"));
  assert.ok(source.includes("count_pending_intake_resolutions"));
  assert.ok(source.includes("async function loadPendingIntakes()"));
  assert.ok(source.includes("async function applyPendingIntakeResolution("));
  assert.ok(source.includes("count_resolve_pending_intake"));
  assert.ok(source.includes("p_new_location:choice.newLocation||null"));
  assert.ok(source.includes("p_new_product:choice.newProduct||null"));
  assert.ok(source.includes("data-pending-choice"));
  assert.ok(source.includes('id="pendingNewParent-'));
  assert.ok(source.includes("parent_location_id:parentId"));
  assert.ok(source.includes("isPendingLocationDescendant(parentId,"));
  assert.ok(source.includes("if(choice.newLocation)await loadProjectResources()"));
});
test("Control monitor requires a resolved site and explicit in-tree parent before creating an unknown shelf", () => {
  const source=read("countflow-control.html");
  assert.ok(source.includes("const missingPrerequisite=row.scan_kind==='shelf'?!resolvedSiteId"));
  assert.ok(source.includes("const parentChoices=row.scan_kind==='shelf'&&resolvedSiteId?"));
  assert.ok(source.includes("!['shelf','bin'].includes(String(location.location_type||'').toLowerCase())"));
  assert.ok(source.includes("NEW_SHELF_PARENT_OUTSIDE_RESOLVED_SITE") || source.includes("parent_location_id:parentId"));
});


test("Counter resolves a previously approved project barcode alias without writing a new pending intake", async () => {
  const counter=read("countflow.html");
  const start=counter.indexOf("function normalizeCounterBarcode(");
  const end=counter.indexOf("async function showCounterBarcodeAlert(",start);
  assert.ok(start>=0&&end>start);
  const resolverSource=counter.slice(start,end);
  const product={id:"legacy-p1",sku:"LEGACY-1",barcode:"PRIMARY-1",name:"صنف قديم",category:null,base_unit:"قطعة",units:[],image_url:null,catalog_product_id:null};
  const rpcCalls=[];
  const queryCalls=[];
  const fakeSb={
    rpc:async(name,args)=>{rpcCalls.push({name,args});if(name==="count_resolve_product_barcode_alias"&&args.p_barcode==="ALIAS-OLD")return {data:product,error:null};return {data:null,error:null}},
    from(table){const filters={table};const q={select(){return q},eq(k,v){filters[k]=v;return q},contains(k,v){filters[k]=v;return q},limit(){queryCalls.push({...filters});return Promise.resolve({data:[],error:null})}};return q}
  };
  const context={
    counterSessionAllowsCounting:status=>["planned","active","paused","review"].includes(String(status||"")),
    session:{id:"session-1",status:"active"},member:{status:"active",app_permission:"app.counter.access"},project:{id:"project-1"},sb:fakeSb,navigator:{onLine:true},
    counterSites:[],locations:[],allLocations:[],selectedCounterSiteId:null,
    getCounterScanSequenceState:()=>2,counterIsSiteLocation:()=>false,counterIsDescendantOf:()=>false,
    counterUnitRows:()=>[], $:()=>({value:""})
  };
  const resolve=vm.runInNewContext("(()=>{"+resolverSource+";return resolveBarcode})()",context);
  const result=await resolve("ALIAS-OLD");
  assert.equal(result.type,"product");
  assert.equal(result.data.product.id,"legacy-p1");
  assert.equal(result.data.matchedBy,"barcode-alias");
  assert.ok(!rpcCalls.some(call=>call.name==="count_resolve_location_barcode_alias"),"Item-stage alias resolution must not query the location alias path.");
  assert.ok(rpcCalls.some(call=>call.name==="count_resolve_product_barcode_alias"&&call.args.p_barcode==="ALIAS-OLD"));
  assert.ok(!queryCalls.some(call=>call.sku==="ALIAS-OLD"),"The approved alias must resolve before falling through to SKU search.");
});
test("Counter IndexedDB queue deletion closes connections on abort and preserves retry safety after a server commit", async () => {
  const source=read("countflow.html");
  const start=source.indexOf("async function queueDelete(");
  const end=source.indexOf("function counterStateKey(",start);
  assert.ok(start>=0&&end>start,"Queue delete helper must be independently testable");
  const helper=source.slice(start,end);
  let transaction=null,closed=0,deletedKey=null;
  const fakeDb=async()=>({
    transaction(store,mode){
      transaction={
        objectStore(name){return {delete(key){deletedKey=key;return {};}}},
        oncomplete:null,onerror:null,onabort:null,error:null
      };
      return transaction;
    },
    close(){closed++;}
  });
  const queueDelete=vm.runInNewContext("(()=>{"+helper+";return queueDelete})()",{db:fakeDb,Promise,Error});
  const first=queueDelete("event-success");
  await new Promise(resolve=>setTimeout(resolve,0));
  assert.equal(deletedKey,"event-success");
  transaction.oncomplete();
  await first;
  assert.equal(closed,1,"Successful IndexedDB delete must close its database connection");

  const second=queueDelete("event-abort");
  await new Promise(resolve=>setTimeout(resolve,0));
  transaction.onabort();
  await assert.rejects(second,/COUNTER_QUEUE_DELETE_ABORTED/);
  assert.equal(closed,2,"Aborted IndexedDB delete must also close its database connection");

  const syncStart=source.indexOf("async function syncQueue(){");
  const syncEnd=source.indexOf("let syncQueueInFlight=null;",syncStart);
  const syncCore=source.slice(syncStart,syncEnd);
  assert.ok(syncCore.includes("The server commit is already confirmed")||syncCore.includes("server commit is already confirmed"));
  assert.ok(syncCore.includes("local queue removal failed"));
  assert.ok(syncCore.includes("await queueCount();"));
  assert.ok(syncCore.includes("return false;"),"A failed local dequeue must leave the event queued for safe idempotent replay");
});

test("Counter queue persists an atomic insertion order for dependent offline intake records", () => {
  const source=read("countflow.html");
  assert.ok(source.includes("indexedDB.open(DB,3)"));
  assert.ok(source.includes("createObjectStore('queue_meta',{keyPath:'key'})"));
  assert.ok(source.includes("queue_order:order"));
  assert.match(source,/Number\(a\.queue_order\|\|0\)-Number\(b\.queue_order\|\|0\)/);
  assert.ok(source.includes("prior=Math.max(0,Number(value.queue_order)||0)"));
  assert.ok(source.includes("order=prior||current+1"));
});


test("Control monitor flags repeated pending scans independently from unknown-entity styling", () => {
  const source=read("countflow-control.html");
  assert.ok(source.includes("const duplicateCounts=new Map()"));
  assert.ok(source.includes("const duplicateCount=duplicateCounts.get(duplicateKey)||0"));
  assert.ok(source.includes("pending-intake-duplicate"));
  assert.ok(source.includes("مكرر ×"));
  assert.ok(source.includes("pending-intake-card"));
});

test("Pending intake lifecycle barrier blocks review and completion while unresolved", () => {
  const source=read("database/migrations/20261210_countflow_pending_unknown_intake_current_snapshot.sql");
  assert.ok(source.includes("SESSION_HAS_UNRESOLVED_PENDING_INTAKES"));
  assert.ok(source.includes("OLD.status IN ('active','paused') AND NEW.status='review'"));
  assert.ok(source.includes("OLD.status IN ('active','paused','review') AND NEW.status='completed'"));
  assert.ok(source.includes("NOT EXISTS (SELECT 1 FROM public.count_pending_intake_resolutions"));
});

test("Pending field unit remains immutable while the auditor chooses a validated approval unit", () => {
  const monitor=read("countflow-control.html");
  const snapshot=read("database/migrations/20261210_countflow_pending_unknown_intake_current_snapshot.sql");
  assert.ok(monitor.includes("p_approved_unit:choice.approvedUnit||null"));
  assert.ok(monitor.includes("approvedUnit:String($('pendingNewUnit-'+intakeId)?.value||row.unit||'').trim()"));
  assert.ok(monitor.includes("الوحدة المعتمدة"));
  assert.ok(snapshot.includes("approved_unit text"));
  assert.ok(snapshot.includes("p_approved_unit text DEFAULT NULL::text"));
  assert.ok(snapshot.includes("v_approved_unit"));
});


test("Control session opener loads pending intakes and team data in the active project", () => {
  const source=read("countflow-control.html");
  const declarations=source.match(/async function openSession\(id\)/g)||[];
  assert.equal(declarations.length,1,"There must be only one session opener; duplicate declarations silently override pending-data loading.");
  const start=source.indexOf("async function openSession(id){");
  const end=source.indexOf("$('loginButton').onclick=",start);
  assert.ok(start>=0&&end>start,"The active openSession implementation must be found before event binding.");
  const opener=source.slice(start,end);
  assert.ok(opener.includes("loadSessionTeam()"));
  assert.ok(opener.includes("loadPendingIntakes()"));
});

test("Counter coalesces overlapping reconnect and user-triggered queue synchronization", () => {
  const source=read("countflow.html");
  const start=source.indexOf("let syncQueueInFlight=null;");
  const end=source.indexOf("async function touchPresence(",start);
  assert.ok(start>=0&&end>start);
  const wrapper=source.slice(start,end);
  assert.ok(wrapper.includes("let syncQueueInFlight=null"));
  assert.ok(wrapper.includes("if(syncQueueInFlight)return syncQueueInFlight"));
  assert.ok(wrapper.includes("syncQueueInFlight=running"));
  assert.ok(wrapper.includes("syncQueueInFlight===running"));
});

test("Unknown location regression E2E verifies direct count_entries captures for the three barcode fields", () => {
  const source=read("tests/e2e/smoke.spec.ts");
  const start=source.indexOf('test("Counter saves unknown branch, shelf and item directly into count_entries offline');
  const end=source.indexOf('test("',start+10);
  assert.ok(start>=0&&end>start);
  const reconnect=source.slice(start,end);
  for(const id of ["#branchBarcodeInput","#shelfBarcodeInput","#itemBarcodeInput"]) assert.ok(reconnect.includes(id));
  for(const identifier of ["unknown_count_entry","raw_branch_barcode","raw_shelf_barcode","raw_barcode"]) assert.ok(reconnect.includes(identifier));
  assert.ok(reconnect.includes('call.table === "count_entries" && call.operation === "insert"'));
  assert.ok(reconnect.includes("expect(synced.directCalls).toHaveLength(3)"));
  assert.ok(reconnect.includes("expect(synced.oldCalls).toHaveLength(0)"));
  assert.ok(!reconnect.includes("count_pending_intakes"));
  assert.ok(reconnect.includes("expect(synced.oldCalls).toHaveLength(0)"));
  assert.ok(!reconnect.includes("#unifiedBarcode"));
});


test("G16-A Supervisor hides legacy system-private Pending intakes but retains direct unknown entries", () => {
  const supervisor=read("Countflow-supervisor.html");
  const control=read("countflow-control.html");
  assert.doesNotMatch(supervisor,/id="pendingIntakesPanel"|id="pendingIntakeCount"|id="pendingIntakesRows"/);
  assert.doesNotMatch(supervisor,/async function loadPendingIntakes\(|function renderPendingIntakes\(|refreshPendingIntakes|\.from\(['"]count_pending_intakes|\.from\(['"]count_pending_intake_resolutions|\.limit\(500\)/);
  assert.ok(supervisor.includes("legacy — Owner decision — system-private"));
  assert.ok(supervisor.includes('id="unknownCountEntriesPanel"'));
  assert.ok(supervisor.includes("async function loadUnknownCountEntries()"));
  assert.ok(supervisor.includes("sb.from('count_entries')"));
  assert.ok(supervisor.includes("unknown-count-entry-card"));
  assert.doesNotMatch(supervisor,/count_resolve_pending_intake/,"Supervisor must not receive legacy resolution actions.");
  assert.ok(control.includes("count_resolve_pending_intake"),"Control retains the legacy resolution entry point.");
  assert.ok(control.includes("p_approved_unit:choice.approvedUnit||null"));
});


test("Counter My Log lists unresolved raw count_entries for the signed-in member and device only", () => {
  const source=read("countflow.html");
  assert.ok(source.includes("async function renderMyLogUnknownEntries()"));
  assert.ok(source.includes("sb.from('count_entries')"));
  assert.ok(source.includes(".eq('project_id',project.id).eq('session_id',session.id).eq('member_id',member.id).eq('device_id',deviceId)"));
  assert.ok(source.includes(".or('product_id.is.null,location_id.is.null,raw_branch_barcode.not.is.null,raw_shelf_barcode.not.is.null')"));
  assert.ok(source.includes("raw_barcode,raw_shelf_barcode,raw_branch_barcode"));
  assert.ok(source.includes("my-log-unknown-row"));
  assert.ok(source.includes("سجلات تحتاج ربطاً تلقائياً"));
  assert.ok(source.includes("تُربط القيود تلقائياً"));
  assert.ok(source.includes("myLogUnknownSummary"));
  assert.doesNotMatch(source,/count_pending_intakes|count_pending_intake_resolutions|بانتظار المراجعة والاعتماد/);
});


test("Supervisor Team no-session path clears unknown-entry panel through the existing loader", () => {
  const source=read("Countflow-supervisor.html");
  assert.ok(source.includes("renderAssignmentLocationOptions();await loadUnknownCountEntries();"));
  assert.doesNotMatch(source,/renderPendingIntakes|loadPendingIntakes|pendingIntakesPanel/);
  assert.doesNotMatch(source,/renderUnknownCountEntries\s*\(/);
  assert.ok(source.includes("if(!projectId||!sessionId){panel.classList.add('hidden');rowsEl.innerHTML='';countEl.textContent='0';return}"));
});

test("Supervisor displays direct unresolved count_entries read-only within the selected project and session", () => {
  const source=read("Countflow-supervisor.html");
  assert.ok(source.includes('id="unknownCountEntriesPanel"'));
  assert.ok(source.includes("async function loadUnknownCountEntries()"));
  assert.ok(source.includes(".from('count_entries')"));
  assert.ok(source.includes(".eq('project_id',projectId).eq('session_id',sessionId)"));
  assert.ok(source.includes("unknown-count-entry-card"));
  assert.ok(source.includes(">غير معروف</span>"));
  assert.doesNotMatch(source,/unknownCountEntriesRows[\\s\\S]{0,1800}?(اعتماد|قبول|رفض|resolve_pending)/i);
  assert.ok(source.includes("const token=++unknownCountEntriesRequest,projectId=project?.id||null,sessionId=session?.id||null"));
  assert.ok(source.includes("loadUnknownCountEntries()])"));
  assert.ok(source.includes("background:#fff7cc"));
  assert.ok(source.includes("border:1px solid #dc2626"));
});




test("Supervisor product variance drill-down keeps product images and location totals without shelf-photo history UI",()=>{
 const source=read("Countflow-supervisor.html");
 assert.ok(source.includes("async function fetchProductScopeRows(table,columns,projectId,sessionId,productId)"));
 assert.match(source,/\.eq\('project_id',projectId\)\.eq\('session_id',sessionId\)\.eq\('product_id',productId\)/);
 assert.ok(source.includes("async function openProductVarianceDetails(productId,productName)"));
 assert.ok(source.includes("buildEffectiveLocationCountMap(locationEntries,locationTasks)"));
 assert.ok(source.includes("count_expected_balances"));
 assert.ok(source.includes("count_recount_tasks"));
 assert.ok(source.includes("counting-product-images"));
 assert.ok(!source.includes("count_shelf_images"));
 assert.ok(!source.includes("shelf-images"));
 assert.ok(source.includes("supervisorProductImageReference(product,projectId)"));
 assert.ok(source.includes("data-product-variance-detail"));
 assert.ok(source.includes("fullyCounted"));
 assert.ok(source.includes("غير نهائي — توجد مواقع لم يكتمل عدها"));
});

test("G16-B Phase 1 Supervisor primary navigation is a four-item accessible safe-area bottom bar",()=>{
 const source=read("Countflow-supervisor.html");
 const start=source.indexOf('<nav id="supervisorBottomNav"');
 const end=source.indexOf('</nav>',start);
 assert.ok(start>=0&&end>start,"Supervisor bottom navigation must exist after the tab panels.");
 const nav=source.slice(start,end+6);
 for(const [tab,id,label] of [
  ["today","tabBtn-today","اليوم"],
  ["operations","tabBtn-operations","العمليات"],
  ["team","tabBtn-team","الفريق"],
  ["kpis","tabBtn-kpis","مؤشرات الأداء"]
 ]){
  assert.match(nav,new RegExp('data-tab="'+tab+'"'));
  assert.match(nav,new RegExp('id="'+id+'"'));
  assert.match(nav,new RegExp('aria-controls="tab-'+tab+'"'));
  assert.ok(nav.includes('aria-label="'+label+'"')||nav.includes('<span>'+label+'</span>'));
 }
 assert.match(nav,/role="tablist"/);
 assert.match(nav,/aria-orientation="horizontal"/);
 assert.match(source,/\.supervisor-bottom-nav button\{[\s\S]*?min-width:44px;min-height:56px/);
 assert.match(source,/safe-area-inset-bottom/);
 assert.match(source,/\.supervisor-bottom-nav button:focus-visible/);
 assert.match(source,/function activateSupervisorTab\(button,moveFocus=false\)/);
 assert.match(source,/supervisorTablist\.addEventListener\('keydown'/);
 assert.doesNotMatch(source,/<div class="tabs nav-tabs" role="tablist"/);
});

test("Supervisor task workspaces separate monitoring, team exceptions and performance while preserving source paths", () => {
  const supervisor = read("Countflow-supervisor.html");
  const todayStart = supervisor.indexOf('<div id="tab-today"');
  const operationsStart = supervisor.indexOf('<div id="tab-operations"');
  const teamStart = supervisor.indexOf('<div id="tab-team"');
  const kpisStart = supervisor.indexOf('<div id="tab-kpis"');
  const sheetStart = supervisor.indexOf('</section></main><div id="supervisorSheet" class="supervisor-sheet hidden"');
  const sheetEnd = supervisor.indexOf('<div id="toast"', sheetStart);
  assert.ok(todayStart >= 0 && operationsStart > todayStart && teamStart > operationsStart && kpisStart > teamStart
    && sheetStart > kpisStart && sheetEnd > sheetStart,
    "Supervisor workspaces must precede the shared sheet shell.");

  const appStart = supervisor.indexOf('<section id="app"');
  const navStart = supervisor.indexOf('<nav id="supervisorBottomNav"');
  const projectContext = supervisor.slice(appStart, todayStart);
  assert.ok(navStart > kpisStart && navStart < sheetStart,
    "Primary navigation must follow the tab workspaces and stay inside the Supervisor app.");
  const today = supervisor.slice(todayStart, operationsStart);
  const operations = supervisor.slice(operationsStart, teamStart);
  const team = supervisor.slice(teamStart, kpisStart);
  const kpis = supervisor.slice(kpisStart, sheetStart);
  const sharedSheet = supervisor.slice(sheetStart, sheetEnd);
  assert.match(sharedSheet, /id="entryDetailModal" class="supervisor-sheet-view hidden"/,
    "Entry details must live inside the shared Supervisor sheet, not beside the app shell.");

  assert.doesNotMatch(projectContext, /id="(?:activeMembers|productTotal|entryTotal|locationTotal)"/,
    "The project selector must not mix project totals with the selected-session count.");
  assert.match(kpis, /id="activeMembers"/);
  assert.match(kpis, /id="productTotal"/);
  assert.match(kpis, /id="locationTotal"/);
  assert.doesNotMatch(kpis, /id="entryTotal"/);
  assert.match(today, /id="selectedOperationSummary"/);
  assert.match(today, /id="heatmapPanel"/);
  assert.doesNotMatch(today, /pendingIntakesPanel|unknownCountEntriesPanel|teamPulse|liveRows|alertsList/,
    "Today must remain a focused operational overview.");
  assert.match(today,/id="todayPrimaryCard"/);
  assert.match(today,/id="todayDetailsOpen"/);
  assert.match(today,/id="todayDetails"/);
  assert.match(today,/id="todayActivityEvents"/);
  assert.match(today,/id="todayActivityMinute"/);
  assert.match(operations, /id="operationSearch"/);
  assert.match(operations, /id="operationStatusFilter"/);
  for (const id of ["assignmentList", "assignMember", "assignLocation", "assignTask", "membersList", "teamHistoryList", "teamPulse", "unknownCountEntriesPanel"]) {
    assert.ok(team.includes('id="' + id + '"'), "Team workspace missing " + id);
  }
  assert.match(team,/data-team-section="assignment"/);
  assert.match(team,/data-team-section="roster"/);
  assert.match(team,/data-team-section="history"/);
  assert.match(team,/<details id="teamDiagnostics"/);
  assert.match(team,/حضور الفريق/);
  for (const id of ["kpiSummary", "memberKpiTable", "liveRows", "alertsList", "liveToday", "liveMinute", "activeMembers", "productTotal", "locationTotal"]) {
    assert.ok(kpis.includes('id="' + id + '"'), "KPI workspace missing " + id);
  }
  assert.match(kpis,/<details id="kpiDiagnostics"/);
  assert.match(supervisor,/id="supervisorAlertCount"/);
  assert.match(supervisor,/function renderSupervisorAlertMetric\(\)/);
  assert.match(supervisor,/supervisorAlertCount=rows\.filter\(row=>row\.status!=='resolved'\)\.length/);
  assert.match(operations,/<details id="operationMonitorDisclosure"/);
  assert.match(operations,/id="operationMonitorSummary"/);

  assert.match(supervisor, /async function loadSupervisorTab\(tab=activeSupervisorTab\(\)\)/);
  assert.match(supervisor, /if\(tab==='team'\)\{\s*assignmentRows=\[\];[\s\S]*?\$\('assignMember'\)\.disabled=true;[\s\S]*?\$\('assignTask'\)\.disabled=true/);
    assert.match(supervisor, /if\(tab==='team'\)\{[\s\S]*?count_mission_team_candidates[\s\S]*?await loadAssignments\(\);[\s\S]*?loadPresence\(\),loadUnknownCountEntries\(\)/);
  assert.match(supervisor,/count_mission_team_active_roster/);
  assert.match(supervisor,/id="teamHistoryList"/);
  assert.match(supervisor, /if\(tab==='kpis'\)\{await Promise\.all\(\[loadMembers\(\),loadLive\(\),loadKpis\(\),loadAlerts\(\)\]\);return\}/);
  assert.match(supervisor, /const setText=\(id,value\)=>\{const element=\$\(id\);if\(element\)element\.textContent=value\}/);
  assert.match(supervisor, /const progressBar=\$\('progressBar'\);if\(progressBar\)progressBar\.style\.width/);
  assert.match(supervisor, /async function loadAll\(\)[\s\S]*?await loadSessions\(\);[\s\S]*?await Promise\.all\(\[loadLocations\(\),loadProducts\(\)\]\);[\s\S]*?await loadSupervisorTab\(\);await subscribe\(\)/);
  assert.doesNotMatch(supervisor.slice(supervisor.indexOf("async function refreshCockpitAuthoritatively"),supervisor.indexOf("function handleBroadcast")), /await loadAssignments\(\)/,
    "Assignment data must not refresh in workspaces that do not use Team.");
  assert.doesNotMatch(supervisor.slice(supervisor.indexOf("async function selectSession"),supervisor.indexOf("async function loadSessions")), /await loadAssignments\(\)/,
    "Selecting an operation must defer assignment data until Team is opened.");
  assert.match(supervisor, /if\(project&&session&&!document\.hidden&&activeSupervisorTab\(\)==='today'\)refreshHeatmapAuthoritatively\(\)/);
  assert.match(supervisor, /event\.key==='ArrowLeft'/);
  assert.match(supervisor, /event\.key==='ArrowRight'/);
  assert.match(supervisor, /event\.key==='Home'/);
  assert.match(supervisor, /event\.key==='End'/);
  assert.match(supervisor, /setAttribute\('aria-selected',selected\?'true':'false'\)/);
  assert.match(supervisor, /count_assign_member_to_location/);
  assert.match(supervisor, /canAssign=canEdit&&countCapableMembers\.length>0/);
  const assignmentMigration=read("database/migrations/20261231231840_countflow_g19c2a_counter_location_assignment_v1.sql");
  assert.match(assignmentMigration,/count_rotate_session_member/);
  assert.match(supervisor, /assignmentLocationOptionLabel\(location,locationById\)/);
  assert.match(supervisor, /countCapableMembers\.find\(row=>String\(row\.user_id\)===String\(userId\)\)/);
  assert.match(supervisor, /لا يوجد عدّاد نشط متاح للإسناد/);
  assert.match(supervisor, /legacy — Owner decision — system-private/);
  assert.doesNotMatch(supervisor,/\.from\(['"]count_pending_intakes|\.from\(['"]count_pending_intake_resolutions|loadPendingIntakes/);
  assert.match(supervisor, /count_entries/);
  assert.doesNotMatch(supervisor, /سجلات مجهولة من المسار السابق/,
    "Internal legacy-path explanation must not be shown to supervisors.");

  const bodyMarkup = supervisor.slice(supervisor.indexOf("<body>"), supervisor.indexOf("<script>", supervisor.indexOf("<body>")));
  const staticIds = [...bodyMarkup.matchAll(/\bid="([^"]+)"/g)].map((match) => match[1]);
  const duplicates = staticIds.filter((id, index) => staticIds.indexOf(id) !== index);
  assert.deepEqual([...new Set(duplicates)], [], "Supervisor markup must not contain duplicate static element IDs.");
});


test("LVE-849 Supervisor assignment is independent from Counter assignments and project-wide access", () => {
  const admin=read("countflow-admin.html");
  const supervisor=read("Countflow-supervisor.html");
  const migration=read("database/migrations/20261215210000_countflow_supervisor_session_kpi_scope_v1.sql");

  assert.ok(admin.includes('id="operationEditSupervisor"'));
  assert.doesNotMatch(admin,/id="operationDetailSupervisor"/);
  assert.ok(admin.includes("db.rpc('count_set_session_supervisor'"));
  assert.ok(admin.includes("p_supervisor_member_id:selectedSupervisorMemberId"));
  assert.doesNotMatch(admin,/id="operationAddSupervisor"/);
  assert.match(admin,/function memberHasSupervisorRole\([\s\S]*?role\.role_key==='supervisor'[\s\S]*?app\.supervisor\.access[\s\S]*?team\.manage[\s\S]*?operation\.read/);
  assert.match(admin,/function memberHasCounterRole\([\s\S]*?count\.entry\.create[\s\S]*?app\.counter\.access/);
  assert.match(admin,/function memberHasOperationAvailability\([\s\S]*?count\.operation\.assignable/);

  const sessionStart=supervisor.indexOf("async function loadSessions(){");
  const sessionEnd=supervisor.indexOf("async function loadSessionCounterMembers",sessionStart);
  assert.ok(sessionStart>=0&&sessionEnd>sessionStart);
  const sessionLoader=supervisor.slice(sessionStart,sessionEnd);
  assert.ok(sessionLoader.includes("fetchAllRows('count_sessions'"));
  assert.ok(sessionLoader.includes("{op:'eq',key:'project_id',value:project.id}"));
  assert.match(sessionLoader,/projectSessions=await fetchAllRows\('count_sessions'/);
  assert.match(sessionLoader,/new Set\(\['planned','active','paused','review'\]\)/);
  assert.match(sessionLoader,/sessionRows=projectSessions\.filter\(row=>openStatuses\.has\(row\.status\)&&\(row\.supervisor_member_id==null\|\|String\(row\.supervisor_member_id\)===String\(member\.id\)\)\)/,
    "D3 shows own-assigned or NULL-supervisor open sessions; other Supervisors' sessions are hidden");

  const subscribeStart=supervisor.indexOf("async function subscribe(){");
  const subscribeEnd=supervisor.indexOf("async function retrySupervisorAuthentication()",subscribeStart);
  assert.ok(subscribeStart>=0&&subscribeEnd>subscribeStart);
  const subscriptions=supervisor.slice(subscribeStart,subscribeEnd);
  assert.match(subscriptions,/countflow:member:/);
  assert.match(subscriptions,/countflow:session:/);
  assert.doesNotMatch(subscriptions,/countflow:project:/);
  assert.ok(supervisor.includes("async function loadSessionCounterMembers(sessionId)"));
  assert.ok(supervisor.includes("loadSessionCounterMembers(session.id)"));
  assert.match(supervisor,/async function loadProducts\(\)[\s\S]*?rpc\('count_session_kpis'/);
  assert.ok(supervisor.includes("count_mission_team_active_roster"), "Active members and the team KPI use one authoritative scoped RPC");
  assert.ok(supervisor.includes("count_mission_team_removed_assignment_ids"), "Removed history is exposed only through its scoped read RPC");

  assert.match(migration,/a\.session_id=p_session_id/);
  assert.match(migration,/'active_members',[\s\S]*?a\.session_id=p_session_id/);
  assert.match(migration,/'members_with_activity',[\s\S]*?e\.session_id=p_session_id/);
  assert.match(migration,/'online_members',[\s\S]*?p\.session_id=p_session_id/);
  assert.match(migration,/r\.role_key IS DISTINCT FROM 'supervisor'/);
});


test("LVE-849 project product Storage images are readable only for assigned-session products", () => {
  const migration=read("database/migrations/20261215210200_countflow_supervisor_project_product_image_scope_v1.sql");
  assert.match(migration,/DROP POLICY IF EXISTS count_image_read ON storage\.objects/);
  assert.match(migration,/p\.image_url=objects\.name/);
  assert.match(migration,/counting_private\.is_assigned_session_supervisor\(s\.id\)/);
  assert.match(migration,/FROM public\.count_expected_balances eb[\s\S]*?eb\.session_id=s\.id[\s\S]*?eb\.product_id=p\.id/);
  assert.match(migration,/FROM public\.count_entries e[\s\S]*?e\.session_id=s\.id[\s\S]*?e\.product_id=p\.id/);
  assert.match(migration,/counting_private\.is_platform_owner\(\)/);
  assert.match(migration,/counting_private\.has_active_counter_catalog_assignment\(m\.project_id\)/);
});


test("Admin Client Directory is last-request-wins and commits a complete client-manager snapshot atomically", () => {
 const admin=read("countflow-admin.html");
 const clientsStart=admin.indexOf("async function loadClients()");
 const clientsEnd=admin.indexOf("function clientById",clientsStart);
 const clients=admin.slice(clientsStart,clientsEnd);
 assert.match(clients,/const requestToken=\+\+state\.clientsRequestToken/);
 assert.match(clients,/state\.clientDirectoryRequestToken\+\+/);
 assert.match(clients,/state\.clientSummaryRequestToken\+\+/);
 assert.match(clients,/if\(!isCurrent\(\)\)return false/);
 const directoryStart=admin.indexOf("async function loadClientDirectory()");
 const directoryEnd=admin.indexOf("async function generateNextClientCode",directoryStart);
 const directory=admin.slice(directoryStart,directoryEnd);
 assert.match(directory,/const requestToken=\+\+state\.clientDirectoryRequestToken/);
 assert.match(directory,/const isCurrent=\(\)=>requestToken===state\.clientDirectoryRequestToken/);
 assert.match(directory,/const managerRows=\[\]/);
 assert.match(directory,/await db\.from\('count_client_members'\)/);
 assert.match(directory,/if\(!isCurrent\(\)\)return false/);
 assert.ok(directory.indexOf("state.clientDirectoryRows=clientRows")>directory.indexOf("managerRows.push(...managerPage)"),"Client rows must not commit before manager relations finish loading.");
 assert.match(directory,/if\(isCurrent\(\)\)host\.removeAttribute\('aria-busy'\)/);
 assert.match(admin,/async function loadClientDirectorySummary\(\)[\s\S]*?const requestToken=\+\+state\.clientSummaryRequestToken/);
});

test("Admin defaults a fresh Owner workspace selection to business data before a newer QA fixture", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf("async function loadProjects()");
 const end=admin.indexOf("function clearProjectViews()",start);
 const loader=admin.slice(start,end);
 assert.match(loader,/const defaultBusinessProject=state\.projects\.find\(project=>!isOverviewQaProject\(project\)\)\|\|state\.projects\[0\]/);
 assert.match(loader,/const keep=state\.project&&state\.projects\.some\(project=>project\.id===state\.project\.id\)\?state\.project\.id:defaultBusinessProject\.id/);
 assert.match(admin,/function isOverviewQaProject\(record\)/);
});

test("Operations compact register preserves filtering, paging and accurate empty-scope messages", () => {
  const admin=read("countflow-admin.html");
  const start=admin.indexOf("function renderGlobalOperations()");
  const end=admin.indexOf("async function selectOperation(sessionId)",start);
  const renderer=admin.slice(start,end);
  assert.match(renderer,/const hasExplicitFilters=Boolean\(q\|\|status\|\|typeFilter\|\|from\|\|to\|\|state\.operationOverviewSessionIds\)/);
  assert.match(renderer,/pageSize=50/);
  assert.match(renderer,/operationPrev/);
  assert.match(renderer,/operationNext/);
  assert.match(renderer,/لا توجد مهام عملاء مسجلة ضمن مساحات البيانات الحالية/);
  assert.match(renderer,/لا توجد مهام مسجلة ضمن مساحات البيانات الحالية/);
  assert.match(renderer,/لا توجد مهام تطابق المرشحات الحالية/);
});

test("Admin global Operations and selected Project loads ignore stale asynchronous responses", () => {
 const admin=read("countflow-admin.html");
 const globalStart=admin.indexOf("async function loadGlobalOperations()");
 const globalEnd=admin.indexOf("function isOverviewQaProject",globalStart);
 const global=admin.slice(globalStart,globalEnd);
 assert.match(global,/const requestToken=\+\+state\.globalOperationsRequestToken/);
 assert.match(global,/const isCurrent=\(\)=>requestToken===state\.globalOperationsRequestToken/);
 assert.match(global,/if\(!isCurrent\(\)\)return false/);
 const assignmentsStart=global.indexOf("const nextAssignments");
 const fullSnapshotCommit=global.lastIndexOf("state.allAccounts=accountResult.rows;");
 const finalSnapshotGuard=global.lastIndexOf("if(!isCurrent())return false;",fullSnapshotCommit);
 assert.ok(assignmentsStart>=0&&finalSnapshotGuard>assignmentsStart&&fullSnapshotCommit>finalSnapshotGuard,"The full project snapshot must commit only after assignment pages finish and the request is still current.");
 assert.match(global,/if\(!isCurrent\(\)\)return false;[\s\S]*?renderGlobalOperations\(\)/);
 const projectsStart=admin.indexOf("async function loadProjects()");
 const projectsEnd=admin.indexOf("function clearProjectViews()",projectsStart);
 const projects=admin.slice(projectsStart,projectsEnd);
 assert.match(projects,/const requestToken=\+\+state\.projectsRequestToken/);
 assert.match(projects,/state\.globalOperationsRequestToken\+\+/);
 assert.match(projects,/state\.projectDataRequestToken\+\+/);
 assert.match(projects,/if\(!isCurrent\(\)\)return false/);
 const dataStart=admin.indexOf("async function loadProjectData()");
 const dataEnd=admin.indexOf("function renderProductImportSessions()",dataStart);
 const data=admin.slice(dataStart,dataEnd);
 assert.match(data,/const requestToken=\+\+state\.projectDataRequestToken/);
 assert.match(data,/state\.project\?\.id===pid/);
 assert.match(data,/if\(!isCurrent\(\)\)return false/);
});

test("Customer Operations excludes QA projects consistently from counters, filters and visible rows", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf("function renderGlobalOperations()");
 const end=admin.indexOf("function stopGlobalRealtime()",start);
 const renderer=admin.slice(start,end);
 assert.match(renderer,/const qaProjectIds=new Set\(\(state\.projects\|\|\[\]\)\.filter\(isOverviewQaProject\)/);
 assert.match(renderer,/const excludedQaOperations=rawSessions\.filter\(session=>qaProjectIds\.has\(session\.project_id\)\)\.length/);
 assert.match(renderer,/const all=rawSessions\.filter\(session=>!qaProjectIds\.has\(session\.project_id\)\)/);
 assert.match(renderer,/operationQaExclusionNotice/);
 assert.match(renderer,/مهمة اختبار من سجلات التشغيل/);
 const markup=admin.slice(admin.indexOf('id="operationResultCount"')-160,admin.indexOf('id="operationResultCount"')+260);
 assert.match(markup,/id="operationQaExclusionNotice"/);
});

test("Overview retains account/membership calculations without rendering the retired population metrics in Team Now", () => {
 const admin=read("countflow-admin.html");
 const modelStart=admin.indexOf("function getOverviewAssignmentModel()");
 const renderStart=admin.indexOf("function renderAdminOverview()",modelStart);
 const modalStart=admin.indexOf("function renderOverviewTeamDetails()",renderStart);
 const model=admin.slice(modelStart,renderStart);
 const summary=admin.slice(renderStart,modalStart);
 const modalEnd=admin.indexOf("function renderGlobalOperations()",modalStart);
 const detail=admin.slice(modalStart,modalEnd);
 assert.match(model,/const membershipRows=\(state\.allMembers\|\|\[\]\)\.filter/);
 assert.match(model,/const accountDirectoryAvailable=state\.platformOwner===true&&state\.accountDirectoryReady===true/);
 assert.match(model,/const accountRows=accountDirectoryAvailable\?\(state\.allAccounts\|\|\[\]\):\[\]/);
 assert.match(model,/membershipCounts\.uniquePeople=membershipPeople\.size/);
 assert.match(model,/accountCounts/);
 assert.match(model,/teamMembers:state\.allTeamMembers\|\|\[\]/);
 assert.match(model,/allAssignments:state\.allAssignments\|\|\[\]/);
 assert.match(model,/membersWithoutAccount:null/);
 assert.match(model,/platformOwnerMemberships:0/);
 assert.match(model,/member\.user_id===state\.user\?\.id/);
 assert.match(model,/accountCounts\.membersWithoutAccount=accountDirectoryAvailable/);
 assert.match(model,/withProjectMembership/);
 assert.match(summary,/state\.overviewTeamModel=assignmentModel/);
 assert.doesNotMatch(summary,/accountCounts|membershipCounts|accountRows|membershipRows|حسابات الموظفين في الدليل:|أشخاص بعضوية نشطة بلا سجل في دليل الحسابات|عضويات المشاريع:/);
 assert.match(detail,/const counts=model\.counts\|\|\{\}/);
 assert.doesNotMatch(detail,/accountCounts|membershipCounts|accountRows|membershipRows|دليل حسابات الموظفين|عضويات المشاريع/);
 assert.equal((detail.match(/<table\b/g)||[]).length,1);
 assert.match(detail,/class="cf-overview-team-breakdown"/);
});
test("Admin global refresh keeps the last committed snapshot until a complete replacement succeeds", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf("async function loadGlobalOperations()");
 const end=admin.indexOf("function isOverviewQaProject",start);
 const loader=admin.slice(start,end);
 assert.match(loader,/if\(!state\.globalOperationsLoaded\)\{[\s\S]*?state\.teamOverviewReady=false/);
 assert.match(loader,/const loadSnapshot=async\(\)=>\{/);
 assert.match(loader,/const nextAssignments=\[\],nextAssignmentCounts=\{\}/);
 assert.match(loader,/nextAssignments\.push\(\.\.\.page\)/);
 assert.match(loader,/state\.allAssignments=nextAssignments;state\.allRecountTasks=recountTasks;state\.assignmentCounts=nextAssignmentCounts/);
 assert.match(loader,/if\(state\.globalOperationsLoaded\)return await loadSnapshot\(\)/);
 assert.match(loader,/return await withTableSkeletons\(\[\['memberTable',5,6\],\['operationsTable',6,9\]\],loadSnapshot\)/);
 assert.match(admin,/function handleGlobalRefreshFailure\(error\)/);
 assert.match(admin,/تعذر تحديث البيانات؛ يعرض النظام آخر لقطة ناجحة دون مسح السجلات/);
 const realtimeStart=admin.indexOf("function subscribeGlobalRealtime()");
 const realtimeEnd=admin.indexOf("function renderRecent()",realtimeStart);
 const realtime=admin.slice(realtimeStart,realtimeEnd);
 assert.doesNotMatch(realtime,/status==='SUBSCRIBED'\)scheduleGlobalRefresh\(\)/);
 assert.match(realtime,/reconcileMs:30000/);
});

test("Owner account-directory failure cannot block Operations or leak zero-account metrics into Team Now", () => {
 const admin=read("countflow-admin.html");
 const loader=admin.slice(admin.indexOf("async function loadGlobalOperations()"),admin.indexOf("function isOverviewQaProject"));
 const accountRequestStart=loader.indexOf("const accountRequest=");
 const accountRequestEnd=loader.indexOf("if(!ids.length)",accountRequestStart);
 const accountRequest=loader.slice(accountRequestStart,accountRequestEnd);
 assert.ok(accountRequestStart>=0&&accountRequestEnd>accountRequestStart,"Owner account directory must remain independently recoverable.");
 assert.match(accountRequest,/db\.rpc\('count_user_directory'\)/);
 assert.match(accountRequest,/if\(result\.error\)return \{rows:state\.allAccounts\|\|\[\],ready:false,error:result\.error\}/);
 assert.match(accountRequest,/catch\(error=>\(\{rows:state\.allAccounts\|\|\[\],ready:false,error\}\)\)/);
 assert.match(loader,/const \[memberRows,sessions,accountResult,teams,teamMembers,sessionTeamLinks,recountTasks\]=await Promise\.all/);
 assert.match(loader,/loadGlobalRows\('count_session_teams','id,project_id,session_id,team_id,status,created_at,removed_at',teamProjectIds,'created_at'\)/);
 assert.match(loader,/nextOperationTeamCounts/);
 assert.match(loader,/loadGlobalRows\('count_sessions'/);
 assert.match(loader,/accountDirectoryReady=accountResult\.ready/);
 const modelStart=admin.indexOf("function getOverviewAssignmentModel()");
 const renderStart=admin.indexOf("function renderAdminOverview()",modelStart);
 const modalStart=admin.indexOf("function renderOverviewTeamDetails()",renderStart);
 const model=admin.slice(modelStart,renderStart);
 const summary=admin.slice(renderStart,modalStart);
 const modalEnd=admin.indexOf("function renderGlobalOperations()",modalStart);
 const detail=admin.slice(modalStart,modalEnd);
 assert.match(model,/const accountDirectoryAvailable=state\.platformOwner===true&&state\.accountDirectoryReady===true/);
 assert.match(model,/const accountRows=accountDirectoryAvailable\?\(state\.allAccounts\|\|\[\]\):\[\]/);
 assert.doesNotMatch(summary,/حسابات الموظفين في الدليل:|تعذر تحميل دليل حسابات الدخول؛ لم تُعرض أعداد افتراضية|accountCounts|membershipCounts/);
 assert.doesNotMatch(detail,/دليل حسابات الموظفين|accountCounts|membershipCounts/);
 assert.equal((detail.match(/<table\b/g)||[]).length,1);
 assert.match(detail,/class="cf-overview-team-breakdown"/);
});
test("Client directory and project refresh tokens protect the current owner and selected project scope", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/const requestToken=\+\+state\.clientsRequestToken/);
 assert.match(admin,/requestToken===state\.clientsRequestToken&&Boolean\(userId\)/);
 assert.match(admin,/const requestToken=\+\+state\.clientDirectoryRequestToken/);
 assert.match(admin,/requestToken===state\.clientDirectoryRequestToken&&state\.platformOwner===true/);
 assert.match(admin,/const requestToken=\+\+state\.projectsRequestToken/);
 assert.match(admin,/const requestToken=\+\+state\.projectDataRequestToken/);
 assert.match(admin,/state\.project\?\.id===pid/);
});

test("Client location refresh is scoped to its live popup and cannot throw after modal close", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf("async function openClientLocations(");
 const end=admin.indexOf("\n async function ",start+30);
 assert.ok(start>=0&&end>start,"Client location manager must remain discoverable.");
 const manager=admin.slice(start,end);
 assert.match(manager,/didOpen:popup=>/);
 assert.match(manager,/didClose:\(\)=>\{managerOpen=false;renderLocationRows=\(\)=>\{\};\}/);
 assert.match(manager,/const locationRequestToken=\(state\.clientLocationRequestToken\|\|0\)\+1;state\.clientLocationRequestToken=locationRequestToken/);
 assert.match(manager,/state\.clientLocationRequestToken!==locationRequestToken/);
 assert.match(manager,/if\(!managerOpen\|\|!popup\?\.isConnected\)return/);
 assert.match(manager,/const branchSelect=popupElement\('cfClientLocationBranch'\)/);
 assert.match(manager,/const branchPinned=Boolean\(options\.branchId\)/);
 assert.match(manager,/renderLocationTreeEditor\(locationRows,branchId/);
 assert.match(manager,/فروع العميل الجغرافية — لا تُعدّل من هنا/);
 assert.match(manager,/branchForm\?\.addEventListener\('submit'/);
 assert.match(manager,/const branchTypes=\['site','store','warehouse'\]/);
 assert.match(manager,/if\(!internalFormAllowed\(\)\)return notify/);
});

test("Operations ledger loads all persisted session statuses, including completed and cancelled history", () => {
 const admin=read("countflow-admin.html");
 const loaderStart=admin.indexOf("async function loadGlobalOperations()");
 const loaderEnd=admin.indexOf("function isOverviewQaProject",loaderStart);
 const loader=admin.slice(loaderStart,loaderEnd);
 const sessionRead=loader.slice(loader.indexOf("loadGlobalRows('count_sessions'"),loader.indexOf("accountRequest,"));
 assert.match(sessionRead,/loadGlobalRows\('count_sessions'/);
 assert.doesNotMatch(sessionRead,/\.eq\('status'/);
 const rendererStart=admin.indexOf("function renderGlobalOperations()");
 const rendererEnd=admin.indexOf("function stopGlobalRealtime()",rendererStart);
 const renderer=admin.slice(rendererStart,rendererEnd);
 assert.match(renderer,/const all=rawSessions\.filter\(session=>!qaProjectIds\.has\(session\.project_id\)\)/);
 assert.match(admin,/option value="completed">مكتملة/);
 assert.match(admin,/option value="cancelled">ملغاة/);
 assert.match(renderer,/state\.operationOverviewSessionIds/);
});

test("Client detail displays persisted branch, store and warehouse records from its canonical workspace", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf("async function renderClientLocationSummary(");
 const end=admin.indexOf("async function openClientModal(",start);
 assert.ok(start>=0&&end>start,"Client detail location summary must exist.");
 const summary=admin.slice(start,end);
 assert.match(summary,/db\.from\('count_projects'\)[\s\S]*?\.eq\('client_id',clientId\)/);
 assert.match(summary,/canonicalCode=\('CF-CLIENT-'/);
 assert.match(summary,/loadProjectLocations\(workspace\.id\)/);
 assert.match(summary,/location_type==='branch'/);
 assert.match(summary,/location_type==='store'/);
 assert.match(summary,/location_type==='warehouse'/);
 assert.match(summary,/host\.isConnected/);
 assert.match(admin,/id="cfClientLocationSummary"/);
 assert.match(admin,/renderClientLocationSummary\(client\.id,popup\)/);
});


test("Overview Team Now keeps the global summary and renders only the role breakdown table", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf("function renderOverviewTeamDetails()");
 const end=admin.indexOf("function renderGlobalOperations()",start);
 assert.ok(start>=0&&end>start,"Overview Team Now modal renderer must exist.");
 const detail=admin.slice(start,end);
 const summary=admin.slice(admin.indexOf("function renderAdminOverview()"),start);
 assert.match(admin,/aria-controls="overviewTeamDetailsModal">تفصيل الفريق والمهام<\/button>/);
 assert.match(detail,/const model=state\.overviewTeamModel\|\|getOverviewAssignmentModel\(\)/);
 assert.match(summary,/fmt\(x\.running\)\+' يعملون'/);
 assert.match(summary,/fmt\(x\.unassigned\)\+' متاحون'/);
 assert.match(detail,/const counts=model\.counts\|\|\{\},byRole=counts\.byRole\|\|\{\}/);
 assert.match(detail,/\['عدادات',byRole\.counters\|\|\{\}\]/);
 assert.match(detail,/\['مشرفون',byRole\.supervisors\|\|\{\}\]/);
 assert.match(detail,/\['مراقبون',byRole\.auditors\|\|\{\}\]/);
 assert.match(detail,/cf-overview-team-breakdown/);
 assert.match(detail,/<table\b[\s\S]*?الفئة[\s\S]*?يعملون[\s\S]*?متاحون/);
 assert.match(detail,/pausedMarkup=Number\(counts\.paused\)>0\?/);
 assert.doesNotMatch(detail,/أخرى|بلا إسناد|count_session_teams|count_session_team_members|loadGlobalRows\(|db\.from\(/);
 assert.equal((detail.match(/<table\b/g)||[]).length,1);
 assert.match(admin,/overviewTeamDetails'\)\.onclick=\(\)=>/);
 assert.match(admin,/overviewTeamDetailsClose'\)\.onclick=\(\)=>/);
 assert.match(admin,/event\.target===\$\('overviewTeamDetailsModal'\)/);
 assert.match(admin,/event\.key==='Escape'/);
});


test("G2 Operations tab has inline filters, no four KPI cards, no old Owner ledger and no row click", () => {
 const admin=read("countflow-admin.html");
 const start=admin.indexOf('<section id="tab-operations"'),end=admin.indexOf('<section id="tab-operation-edit"',start);
 assert.ok(start>=0&&end>start);const operations=admin.slice(start,end);
 for(const id of ['operationSearch','operationStatus','operationTypeFilter','operationFrom','operationTo'])assert.match(operations,new RegExp('id="'+id+'"'));
 assert.match(operations,/cf-operation-inline-filters/);
 assert.doesNotMatch(operations,/تصفية متقدمة|kActiveOperations|kPendingOperations|kReviewOperations|kAllOperations|ownerOperationsTools/);
 assert.doesNotMatch(operations,/data-open-operation=/);assert.match(admin,/data-operation-preview=/);assert.match(admin,/data-operation-edit=/);
});

test("G2 RPC A source aggregates effective item-location counts into one product row and flags duplicate locations", () => {
 const migration=read("database/migrations/20261222030000_countflow_operations_redesign_g2_v1.sql");
 assert.match(migration,/CREATE OR REPLACE FUNCTION public\.count_operation_live_variance/);
 assert.match(migration,/counting_private\.session_effective_counts\(p_session_id\)/);
 assert.match(migration,/FULL OUTER JOIN counted_positions/);assert.match(migration,/GROUP BY x\.product_id/);
 assert.match(migration,/count\(DISTINCT x\.location_id\)/);assert.match(migration,/locations_json/);
 assert.match(migration,/is_duplicate/);assert.match(migration,/SECURITY INVOKER/);
 assert.match(migration,/GRANT EXECUTE ON FUNCTION public\.count_operation_live_variance[\s\S]*TO authenticated/);
 assert.doesNotMatch(migration,/CREATE TABLE|ALTER TABLE/);
 const hotfix=read("database/migrations/20261222033000_countflow_operations_g2_live_variance_expected_alias_fix.sql");
 assert.match(hotfix,/rr.expected_quantity,rr.counted_total/);
 assert.match(hotfix,/rr.expected_quantity IS NOT NULL/);
 assert.doesNotMatch(hotfix,/rr\\.expected(?:,|\\s+IS)/);

});

test("G2 RPC B and delete enforce Owner and safe update/delete audit through existing row-change trigger", () => {
 const migration=read("database/migrations/20261222030000_countflow_operations_redesign_g2_v1.sql");
 assert.match(migration,/CREATE OR REPLACE FUNCTION public\.count_update_operation_v1/);
 assert.match(migration,/counting_private\.is_platform_owner\(\)/);
 assert.match(migration,/CLIENT_WORKSPACE_IS_IMMUTABLE/);
 assert.match(migration,/BRANCH_AND_START_DATE_LOCKED_AFTER_COUNTING_STARTS/);
 assert.match(migration,/CREATE OR REPLACE FUNCTION public\.count_delete_operation_v1/);
 assert.match(migration,/ONLY_PLANNED_OPERATIONS_CAN_BE_DELETED/);
 assert.match(migration,/OPERATION_HAS_HISTORY_OR_LINKED_DATA/);
 assert.match(migration,/SECURITY INVOKER/);
 assert.doesNotMatch(migration,/CREATE TABLE|ALTER TABLE|CREATE POLICY|DROP POLICY/);
});

test("G2 Preview page implements duplicate expand, sort, branch filters, camera and final-only Excel gate", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/id="tab-operation-preview"/);assert.match(admin,/data-preview-expand=/);
 assert.match(admin,/cf-preview-duplicate/);assert.match(admin,/مواقع: /);assert.match(admin,/data-preview-sort=/);
 assert.match(admin,/id="operationPreviewBranch"/);assert.match(admin,/id="operationPreviewStatus"/);
 assert.match(admin,/BarcodeDetector/);assert.match(admin,/Html5Qrcode/);assert.match(admin,/},3000\)/);
 assert.match(admin,/s\.status!=='completed'/);assert.match(admin,/count_reconcile_session/);
 assert.match(admin,/count_approve_reconciliation/);assert.match(admin,/p_target_status:'completed'/);
});

test("G8 merged Edit page keeps guarded updates, unified counter roster and safe delete", () => {
  const admin=read("countflow-admin.html");
  assert.match(admin,/id="tab-operation-edit"/);
  assert.match(admin,/id="operationEditForm"/);
  assert.match(admin,/async function saveOperationEdit/);
  assert.match(admin,/count_update_operation_v1/);
  assert.match(admin,/count_update_operation_settings_v1/);
  assert.match(admin,/count_team_assign_to_session/);
  assert.match(admin,/count_team_unassign_from_session/);
  assert.match(admin,/count_ensure_membership_and_assign_member/);
  assert.match(admin,/count_remove_member_from_session/);
  assert.match(admin,/count_remove_session_supervisor/);
  assert.match(admin,/count_ensure_membership_and_replace_counter/);
  assert.match(admin,/p_location_ids/);
  assert.match(admin,/count_delete_operation_v1/);
  assert.match(admin,/function operationEditCanAssignTeam\(projectId\)/);
  assert.match(admin,/function operationEditCanManageCounterRows\(\)/);
  assert.match(admin,/function operationEditRenderUnifiedCounters\(rows=\[\]\)/);
  assert.match(admin,/document\.body\.appendChild\(modal\)/);
  assert.match(admin,/loadTeams\(project\.id,\{skipPlatformKpi:true\}\)/);
  assert.match(admin,/data-unified-remove=/);
  assert.match(admin,/data-unified-switch=/);
  assert.match(admin,/count_remove_member_from_session/);
  assert.doesNotMatch(admin,/function operationEditRenderTeamRoster/);
  assert.match(admin,/id="operationEditClearSupervisor"/);
  assert.match(admin,/id="operationEditSupervisorStatus"/);
  assert.match(admin,/id="operationEditTeamManagement"/);
  assert.match(admin,/id="operationEditTeamRoster"/);
});

test("G8 unified team roster combines linked-team and direct counter assignments", () => {
  const admin=read("countflow-admin.html");
  assert.match(admin,/id="operationEditSupervisor"/);
  assert.match(admin,/id="operationEditClearSupervisor"/);
  assert.ok(admin.includes("operationEditRenderSupervisorAssignment"));
  assert.ok(admin.includes("operationEditSupervisorOpenCandidates"));
  assert.ok(admin.includes("operationEditSetSupervisor(userId)"));
  assert.ok(admin.includes("operationEditRemoveSupervisor()"));
  assert.ok(admin.includes("operationEditSupervisorPickerClose"));
 assert.ok(admin.includes("مشرف مسند حالياً"));
 assert.ok(admin.includes("العضوية الحالية غير موجودة ضمن المرشحين النشطين"));
  assert.match(admin,/id="operationEditsessionTeams"[^>]*multiple/);
  assert.match(admin,/id="operationEditTeamRoster"/);
  assert.match(admin,/function operationEditRenderUnifiedCounters/);
  assert.match(admin,/select\('session_team_id,assignment_id,member_id,assignment_origin,status'\)/);
  assert.match(admin,/count_team_assign_to_session/);
  assert.match(admin,/count_team_unassign_from_session/);
  assert.match(admin,/count_ensure_membership_and_assign_member/);
  assert.match(admin,/count_ensure_membership_and_replace_counter/);
  assert.match(admin,/count_ensure_membership_and_set_supervisor/);
  assert.match(admin,/state\.operationEditMode&&\['planned','active','paused','review'\]\.includes\(session\.status\)/);
  assert.match(admin,/filter\(row=>!teamAssignmentIds\.has\(row\.id\)&&\['assigned','active'\]\.includes\(row\.status\)\)/);
  assert.match(admin,/filter\(row=>\['assigned','active','paused'\]\.includes\(row\.status\)\)\.map\(row=>row\.assignment_id\)/);
  assert.match(admin,/data-unified-remove=/);
  assert.match(admin,/data-unified-switch=/);
  assert.doesNotMatch(admin,/id="operationDetailSupervisor"|id="operationEditCountersSearch"/);
});

test("G8 operation Edit provides searchable supervisor, team and unified-counter pickers", () => {
  const admin=read("countflow-admin.html");
  for(const id of ["operationEditSupervisorSearch","operationEditTeamsSearch","operationEditUnifiedCounterSearch","operationEditSwitchSearch","operationEditSupervisorResults","operationEditTeamsResults","operationEditUnifiedCounterResults","operationEditSwitchResults"]) {
   assert.match(admin,new RegExp('id="' + id + '"'));
  }
  assert.ok(admin.includes("function operationEditRenderSmartPicker("));
  assert.ok(admin.includes("function operationEditRenderCounterCandidates("));
  assert.match(admin,/assignmentOnly=!state\.platformOwner/);
  assert.match(admin,/if\(!assignmentOnly\)\{[\s\S]*count_update_operation_v1/);
  assert.match(admin,/if\(!assignmentOnly&&session\.status==='planned'\)/);
  assert.match(admin,/assignmentOnly&&!canSetOperationSupervisor\(project\.id\)/);
  assert.match(admin,/assignmentOnly&&!canSetOperationSupervisor\(session\.project_id\)/);
  assert.match(admin,/function operationEditSupervisorCandidates\(/);
  assert.match(admin,/operationEditSupervisorSearchTimer/);
  assert.ok(admin.includes("operationEditSupervisorResults"));
  assert.match(admin,/operationEditTeamsSearch','operationEditTeamsResults'/);
  assert.match(admin,/operationEditUnifiedCounterResults','operationEditUnifiedCounterSearch'/);
  assert.match(admin,/operationEditSwitchResults','operationEditSwitchSearch'/);
});

test("G10 assignment pickers use paged member directory, strict roles, account-wide availability, and both Users/Operations entry points", () => {
  const admin=read("countflow-admin.html");
  const loaderStart=admin.indexOf("async function loadGlobalOperations()");
  const loaderEnd=admin.indexOf("function isOverviewQaProject",loaderStart);
  const loader=admin.slice(loaderStart,loaderEnd);
  assert.match(loader,/count_project_assignable_account_directory/);
  assert.match(loader,/request\.range\(offset,offset\+pageSize-1\)/);
  assert.match(loader,/pageSize=500,maxRows=200000/);
  assert.match(admin,/function memberHasOperationAvailability\([\s\S]*?count\.operation\.assignable/);
  assert.match(admin,/roleKey===?'supervisor'[\s\S]*?app\.supervisor\.access[\s\S]*?team\.manage[\s\S]*?operation\.read/);
  assert.match(admin,/const roleKey=role\?\.role_key\|\|full\.role_key\|\|full\.role/);
  assert.match(admin,/const countCreateGranted=[\s\S]*?count\.entry\.create/);
  assert.match(admin,/roleKey==='counter'[\s\S]*?countCreateGranted&&permissions\.has\('app\.counter\.access'\)/);
  assert.match(admin,/operationEditEnsureProjectMembersLoaded[\s\S]*?count_project_member_directory_v2/);
  assert.match(admin,/full\.status!=='active'/);
  const candidateStart=admin.indexOf("function operationEditEligibleCounterCandidates(");
  const candidateEnd=admin.indexOf("function operationEditRenderCounterCandidates(",candidateStart);
  const candidateSource=admin.slice(candidateStart,candidateEnd);
  assert.match(candidateSource,/operationEditAccountCandidates\('counter'\)/);
  assert.match(candidateSource,/memberCanCount\(account\)/);
  assert.match(candidateSource,/memberCanCount\(account\)/);
  assert.doesNotMatch(candidateSource,/state\.members/);
  assert.match(admin,/function operationEditCounterCandidateEmptyMessage/);
  assert.match(admin,/function getAccountDirectoryRows\([\s\S]*?missingAccountProfile:true/);
  assert.match(admin,/function renderUserMembershipOperationControls\([\s\S]*?memberHasOperationAvailability/);
  assert.match(admin,/async function assignUserMembershipToOperation\([\s\S]*?count_ensure_membership_and_set_supervisor[\s\S]*?count_ensure_membership_and_assign_member/);
  assert.match(admin,/async function removeUserMembershipFromOperation\([\s\S]*?count_remove_session_supervisor[\s\S]*?count_remove_member_from_session/);
  assert.match(admin,/data-manage-action="assign-operation"/);
  assert.match(admin,/data-manage-action="remove-operation-assignment"/);
});

test("LVE separates account status, operational availability, project membership, and operation removal", () => {
  const admin=read("countflow-admin.html");
  const edge=read("functions/counting-provision-member/index.ts");
  const e2e=read("tests/e2e/smoke.spec.ts");
  const finalContract=read("database/migrations/20261225164544_countflow_account_operation_status_final_contract_v4.sql");
  const globalAvailability=read("database/migrations/20261225165538_countflow_release_returns_global_operational_availability_v1.sql");
  const writeGuard=read("database/migrations/20261225111022_countflow_counter_write_active_account_guard_v1.sql");
  const recountMigration=read("database/migrations/20261225112600_countflow_recount_assignment_role_availability_guard_v1.sql");

  assert.ok(admin.includes("accountStatusPill(account.status)"));
  assert.ok(admin.includes("memberHasOperationAvailability"));
  assert.ok(admin.includes("full.status!=='active'"));
  assert.ok(!admin.includes("!['active','removed'].includes(full.status)"));
  assert.ok(admin.includes("account.status!=='active'"));
  assert.ok(admin.includes("مشغول"));
  assert.ok(admin.includes("متاح"));

  assert.ok(finalContract.includes("CHECK (status = ANY (ARRAY['active'::text,'paused'::text]))"));
  assert.ok(finalContract.includes("target_member.status='active'"));
  assert.ok(!finalContract.includes("UPDATE public.count_members SET status='active'"));
  assert.ok(admin.includes("عضوية موقوفة بالمشروع"));
  assert.ok(!admin.includes('<option value="removed">'));

  assert.ok(admin.includes("role.role_key==='counter'"));
  assert.ok(admin.includes("role.role_key==='supervisor'"));
  assert.ok(writeGuard.includes("counting_private.is_countflow_account_active(target_member.user_id)"));
  assert.ok(writeGuard.includes("target_role.role_key='counter'"));
  assert.ok(finalContract.includes("app.counter.access"));
  assert.ok(finalContract.includes("app.supervisor.access"));
  assert.ok(finalContract.includes("count_mission_team_remove_impl"));

  assert.ok(admin.includes('data-manage-action="release-from-operations"'));
  assert.ok(admin.includes("db.rpc('count_release_member_from_project_operations'"));
  assert.ok(!admin.includes("action:'release_from_operations'"));
  assert.ok(admin.includes("count_remove_session_supervisor"));
  assert.ok(admin.includes("count_remove_member_from_session"));
  assert.ok(admin.includes("removed:'أزيل من العملية'"));
  assert.ok(finalContract.includes("p_action NOT IN ('pause','remove','resume','replace')"));
  assert.ok(finalContract.includes("SET status='removed',removed_at=now()"));
  assert.ok(finalContract.includes("account_status_unchanged"));
  assert.ok(finalContract.includes("project_membership_status_unchanged"));

  const releaseStart=finalContract.indexOf("CREATE OR REPLACE FUNCTION public.count_release_member_from_project_operations");
  const releaseEnd=finalContract.indexOf("\n$function$;",releaseStart);
  const releaseFn=finalContract.slice(releaseStart,releaseEnd);
  assert.ok(releaseStart>=0 && releaseEnd>releaseStart);
  assert.match(releaseFn,/UPDATE public\.count_assignments a[\s\S]*SET status='paused'/);
  assert.match(releaseFn,/UPDATE public\.count_session_team_members stm[\s\S]*SET status='removed'/);
  assert.match(releaseFn,/UPDATE public\.count_recount_tasks rt[\s\S]*assigned_member_id=NULL/);
  assert.doesNotMatch(releaseFn,/UPDATE public\.count_members/);
  assert.doesNotMatch(releaseFn,/UPDATE public\.count_user_accounts/);

  assert.ok(globalAvailability.includes("v_other_open_work boolean"));
  assert.ok(globalAvailability.includes("FROM public.count_assignments"));
  assert.ok(globalAvailability.includes("FROM public.count_recount_tasks"));
  assert.ok(globalAvailability.includes("WHEN v_other_open_work THEN 'busy'"));
  assert.ok(globalAvailability.includes("ELSE 'available'"));
  assert.ok(globalAvailability.includes("WHEN v_account_status<>'active' THEN 'not_applicable'"));
  assert.ok(admin.includes("availability==='busy'"));
  assert.ok(admin.includes("availability==='available'"));

  assert.ok(!edge.includes('action === "release_from_operations"'));
  assert.ok(!edge.includes('count_release_member_from_project_operations'));
  assert.ok(edge.includes("TEAM_MANAGE_PERMISSION_REQUIRED"));
  assert.ok(!edge.includes("MEMBERSHIP_REMOVED"));

  assert.ok(admin.includes("state.allRecountTasks=recountTasks"));
  assert.ok(admin.includes("function memberCanRecountInSession"));
  assert.ok(admin.includes("memberCanRecountInSession(member,session.id)"));
  assert.ok(recountMigration.includes("r.role_key='counter'"));
  assert.ok(recountMigration.includes("counter_permission.permission_code='app.counter.access'"));
  assert.ok(recountMigration.includes("RECOUNT_ASSIGNEE_ALREADY_BUSY"));

  assert.ok(e2e.includes('QA_F2_USER_STOPPED'));
  assert.ok(e2e.includes('status:"paused",project_assignments:[]'));
  assert.ok(e2e.includes('snapshot.status="removed";snapshot.removed_at'));
  assert.ok(e2e.includes('count_release_member_from_project_operations'));
  assert.ok(e2e.includes('member.released_from_operations'));
  assert.ok(e2e.includes('expect(proof.account.status).toBe("active")'));
  assert.ok(e2e.includes('expect(proof.member.status).toBe("active")'));
  assert.ok(e2e.includes('status: "paused"'));
  assert.ok(e2e.includes('status: "removed"'));
});


test("G8 Operations UX uses one merged assignment workspace and role-scoped controls", () => {
  const admin=read("countflow-admin.html");
  const listStart=admin.indexOf("function renderGlobalOperations()");
  const listEnd=admin.indexOf("function stopGlobalRealtime()",listStart);
  const render=admin.slice(listStart,listEnd);
  assert.match(admin,/class="cf-operation-filter-advanced"/);
  assert.match(admin,/مرشحات إضافية/);
  assert.match(render,/\['name','العملية'\]/);
  assert.match(render,/\['date','تاريخ البداية'\]/);
  assert.doesNotMatch(render,/teamDetails/);
  assert.match(render,/cf-operation-row-actions/);
  assert.doesNotMatch(admin,/id="operationDetailSupervisor"|id="operationDetailModal"|id="operationEditAssignmentOpen"/);
  assert.match(admin,/data-operation-edit=/);
  assert.match(admin,/button\.onclick=\(\)=>openOperationEdit\(button\.dataset\.operationEdit\)/);
  for(const id of ["operationEditBasicSection","operationEditTeamManagement","operationEditoperationCreateAdvanced","operationEditDangerZone","operationEditUnifiedCounterCount","operationEditTeamRoster"]) {
   assert.match(admin,new RegExp('id="' + id + '"'));
  }
  assert.ok(admin.indexOf('id="operationEditBasicSection"')<admin.indexOf('id="operationEditTeamManagement"'));
  assert.ok(admin.indexOf('id="operationEditTeamManagement"')<admin.indexOf('id="operationEditoperationCreateAdvanced"'));
  assert.match(admin,/classList\.toggle\('hidden',assignmentOnly\)/);
  assert.match(admin,/data-unified-remove=/);
  assert.match(admin,/\.slice\(0,50\)/);
  assert.doesNotMatch(admin,/id="operationAddSupervisor"|id="operationAssignTeam"/);
});

test("G2 Edit reloads persisted advanced settings and enables unknown products by default", () => {
 const admin=read("countflow-admin.html");
 assert.ok(admin.includes("db.from('count_sessions').select('id,project_id,name,status,instructions,show_expected_quantity,capture_images,require_images,allow_unknown_products,supervisor_member_id,started_at,closed_at,created_at,updated_at,sync_barrier_version,queue_barrier_action,queue_barrier_run_id,queue_barrier_requested_at')"));
 assert.ok(admin.includes("loadGlobalRows('count_sessions','id,project_id,name,status,supervisor_member_id,operation_type,operation_code,branch_location_id,site_location_id,planned_start_at,planned_end_at,schedule_timezone,priority,counting_mode,instructions,show_expected_quantity,capture_images,require_images,allow_unknown_products,created_at,started_at,closed_at',ids,'created_at')"));
 for(const id of ["allowUnknownProducts","sessionAllowUnknown","operationEditsessionAllowUnknown"])assert.ok(admin.includes(`id="${id}" type="checkbox" checked>`),id);
 assert.ok(admin.includes("operationEditSetField('operationEditsessionAllowUnknown',session.allow_unknown_products!==false)"));
 assert.ok(admin.includes("const refreshedSession=(state.sessions||[]).find(row=>row.id===session.id)"));
 assert.ok(admin.includes("if(!refreshedSession)throw new Error('OPERATION_REFRESH_NOT_FOUND')"));
 assert.ok(admin.includes("session={...session,...refreshedSession}"));
 assert.ok(admin.includes("p_allow_unknown_products:$('operationEditsessionAllowUnknown').checked"));
});

test("G2 Preview and Edit source are unique and include polling and form submit event wiring", () => {
 const admin=read("countflow-admin.html");
 assert.equal((admin.match(/id="tab-operation-preview"/g)||[]).length,1);
 assert.equal((admin.match(/id="tab-operation-edit"/g)||[]).length,1);
 assert.match(admin,/operationPreviewPollTimer=setInterval/);
 assert.ok(admin.includes("$('operationEditForm').addEventListener('submit',saveOperationEdit)"));
});


test("G2 Preview always renders the full header row even when the result set is empty", () => {
 const admin=read("countflow-admin.html");
 assert.ok(admin.includes("table.innerHTML='<table class=\"cf-operation-preview-table\" aria-label=\"سجل العد والفروقات\">'+head+'<tbody>'+(body||emptyRow)+'</tbody></table>'"));
 for(const token of ["['barcode','باركود']","['product_name','صنف']","['image_url','صورة']","['unit_name','وحدة']","['expected','المتوقع (دفتري)']","['counted_total','المعدود']","['variance','الفرق']","['locations_count','عدد المواقع']","['notes','ملاحظات']"])assert.ok(admin.includes(token),token);
 assert.ok(admin.includes("if(owner){columns.push(['unit_cost','تكلفة الوحدة']);columns.push(['total_cost','إجمالي التكلفة']);}"));
 assert.ok(admin.includes("إجمالي كل المواقع:"));
});

test("G2 Preview polls session status and effective counts every three seconds without popup notifications", () => {
 const admin=read("countflow-admin.html");
 assert.ok(admin.includes("db.from('count_sessions').select('id,status').eq('id',sessionId).maybeSingle()"));
 assert.ok(admin.includes("loadOperationPreviewRows(true)"));
 assert.ok(admin.includes("},3000);"));
 assert.ok(admin.includes("if(['completed','cancelled'].includes(current.status))stopOperationPreviewPolling();"));
 assert.ok(admin.includes("console.warn('[CountFlow Preview] live refresh failed'"));
});

test("G2 Preview RPC keeps expected and duplicate location totals global while counted quantity follows shelf scope", () => {
 const migration=read("database/migrations/20261222180000_countflow_g2_preview_global_expected_and_location_totals.sql");
 for(const token of ["expected_all AS","expected_scoped AS","counted_all AS","counted_scoped AS","global_location_rollup AS","ea.expected_quantity","rr.scoped_locations_count>0","rr.locations_count"])assert.ok(migration.includes(token),token);
 const securityMigration=read("database/migrations/20261222181500_countflow_g2_preview_explicit_invoker.sql");
 assert.ok(securityMigration.includes("SECURITY INVOKER"));
 assert.ok(securityMigration.includes("TO authenticated"));
 assert.ok(securityMigration.includes("FROM anon"));
 assert.ok(!migration.includes("CREATE TABLE"));
});


const g3SupervisorSource = read("Countflow-supervisor.html");

test("G3-FIX: active Supervisor account enters without membership; no assignment is not an app gate", () => {
  const authStart=g3SupervisorSource.indexOf("async function auth()");
  const projectStart=g3SupervisorSource.indexOf("async function loadProjects(");
  assert.ok(authStart>=0&&projectStart>authStart);
  const authBlock=g3SupervisorSource.slice(authStart,projectStart);
  assert.match(authBlock,/accountRow\?\.status!=='active'/);
  assert.doesNotMatch(authBlock,/count_my_account_app_role|accountSupervisorAccess/);
  assert.match(authBlock,/supervisorMemberships=\[\];member=null/);
  assert.match(authBlock,/await loadProjects\(\)/);
  assert.doesNotMatch(authBlock,/querySelectorAll\(':scope > \*'\)/);
  assert.match(authBlock,/\$\('app'\)\.classList\.remove\('hidden'\)/);
});

test("G3-FIX: no-assignment Supervisor state retains tabs and renders the Today empty state", () => {
  assert.match(g3SupervisorSource, /لا توجد مهام مسندة إليك حالياً/);
  assert.match(g3SupervisorSource, /async function loadProjects[\s\S]*?if\(!allowedProjectIds\.length\)[\s\S]*?renderOperationLists\(\)/);
  assert.match(g3SupervisorSource, /async function loadSupervisorTab[\s\S]*?if\(!project\)[\s\S]*?if\(tab==='today'\)/);
  assert.match(g3SupervisorSource, /async function loadSessions\(\)[\s\S]*?if\(!project\|\|!member\?\.id\)/);
});

test("G3-FIX: null project/session loaders render empty states without null-ID queries", () => {
  for (const loader of ["loadLive", "loadKpis", "loadAlerts", "loadMembers", "loadProducts", "loadLocations"]) {
    assert.match(g3SupervisorSource, new RegExp("async function " + loader + "\\("), loader + " exists");
  }
  assert.match(g3SupervisorSource, /const emptyMessage=\(!project\|\|!sessionRows\.length\)/);
  assert.match(g3SupervisorSource, /function renderHeatmap\(data\)[\s\S]*?if\(!heatmapData\)/);
});


test("G3-FIX: per-mission team action is attached to Today mission rows", () => {
  assert.match(g3SupervisorSource, /function renderOperationCard\(row,showTeamAction=false\)/);
  assert.match(g3SupervisorSource, /todayRows\.map\(row=>renderOperationCard\(row,true\)\)/);
  assert.match(g3SupervisorSource, /data-open-mission-team/);
  assert.match(g3SupervisorSource, /async function openMissionTeamManager\(sessionId\)/);
});

test("G3-FIX: team management lists assigned members and uses scoped add/remove RPCs", () => {
  for (const rpc of ["count_mission_team_candidates", "count_mission_team_add", "count_mission_team_remove"]) assert.ok(g3SupervisorSource.includes(rpc), rpc);
  assert.match(g3SupervisorSource, /data-confirm-mission-remove/);
  assert.match(g3SupervisorSource, /data-confirm-mission-add/);
  assert.match(g3SupervisorSource, /إزالة العضو من هذه العملية مع حفظ سجل العد/);
  assert.match(g3SupervisorSource, /البحث بين العدّادين النشطين على مستوى المنصة/);
});


test("G3-FIX: location variance separates uncounted, recorded zero and no-baseline totals", () => {
  const start = g3SupervisorSource.indexOf("async function openLocationVarianceDetails(");
  const end = g3SupervisorSource.indexOf("function handleHeatmapClick", start);
  const detail = g3SupervisorSource.slice(start, end);
  assert.ok(start >= 0 && end > start, "location variance function exists");
  assert.match(detail, /counted=hasCount\?actual\.get\(id\):null/);
  assert.match(detail, /variance:exp===null\|\|!hasCount\?null:counted-exp/);
  assert.match(detail, /const summary=summarizeLocationVarianceRows\(rows\)/);
  assert.match(g3SupervisorSource, /function summarizeLocationVarianceRows\(rows\)/);
  assert.ok(detail.includes("الفرق: '+varianceLabel"), "Location variance HTML must render the computed summary value");
  assert.ok(!detail.includes("الفرق: '+varianceSummary"), "No stale free varianceSummary identifier may remain");
  assert.match(detail, /!r\.hasCount\?'لم يُعدّ'/);
  assert.match(detail, /r\.hasCount\?varianceNumber\(r\.counted\):'—'/);

  const helperStart = g3SupervisorSource.indexOf("function summarizeLocationVarianceRows(rows){");
  const helperEnd = g3SupervisorSource.indexOf("async function openLocationVarianceDetails", helperStart);
  assert.ok(helperStart >= 0 && helperEnd > helperStart);
  const helperSource = g3SupervisorSource.slice(helperStart, helperEnd);
  const summarize = vm.runInNewContext("(()=>{const varianceNumber=value=>String(value);" + helperSource + ";return summarizeLocationVarianceRows;})()", { Number });
  const incomplete = summarize([
    { expected: 12, counted: null, hasCount: false, variance: null },
    { expected: 5, counted: 0, hasCount: true, variance: -5 },
    { expected: null, counted: 4, hasCount: true, variance: null }
  ]);
  assert.equal(incomplete.hasExpected, true);
  assert.equal(incomplete.fullyCounted, false);
  assert.equal(incomplete.varianceTotal, null);
  assert.equal(incomplete.varianceSummary, "غير مكتمل");
  assert.equal(incomplete.countTotal, 0);
  assert.equal(incomplete.unbaselinedCountTotal, 4);
  const complete = summarize([
    { expected: 5, counted: 0, hasCount: true, variance: -5 },
    { expected: 9, counted: 8, hasCount: true, variance: -1 },
    { expected: null, counted: 6, hasCount: true, variance: null }
  ]);
  assert.equal(complete.fullyCounted, true);
  assert.equal(complete.varianceTotal, -6);
  assert.equal(complete.varianceSummary, "-6");
  assert.equal(complete.countTotal, 8);
  assert.equal(complete.unbaselinedCountTotal, 6);
});


test("G5: Operation Edit assigns or clears the Supervisor using the authoritative session RPC", () => {
  const admin=read("countflow-admin.html");
  const editStart=admin.indexOf("async function openOperationEdit(");
  const saveStart=admin.indexOf("async function saveOperationEdit(",editStart);
  const deleteStart=admin.indexOf("async function deleteOperationEdit(",saveStart);
  assert.ok(editStart>=0&&saveStart>editStart&&deleteStart>saveStart);

  const edit=admin.slice(editStart,saveStart);
  const save=admin.slice(saveStart,deleteStart);
  assert.ok(admin.includes('id="operationEditSupervisor"'));
  assert.doesNotMatch(edit,/operationEditEnsureProjectMembersLoaded/);
  assert.match(admin,/operationEditSupervisorOpenCandidates'\)\.onclick=async\(\)=>\{[\s\S]*?await operationEditEnsureProjectMembersLoaded\(state\.operationEditSession\?\.project_id\)/);
  assert.match(admin,/async function operationEditOpenAddCounter\(\)[\s\S]*?await operationEditEnsureProjectMembersLoaded\(session\.project_id\)/);
  assert.match(admin,/async function operationEditOpenSwitch\(memberId\)[\s\S]*?await operationEditEnsureProjectMembersLoaded\(state\.operationEditSession\.project_id\)/);
  assert.match(edit,/operationEditSyncSupervisorSelect\(session\)/);
  assert.ok(admin.includes("function operationEditSupervisorCandidates("));
  assert.ok(admin.includes("memberCanSupervise(member)"));
  assert.ok(admin.includes("operationEditSetSupervisor(userId)"));
  assert.ok(admin.includes("async function operationEditRemoveSupervisor()"));
  assert.ok(admin.includes("count_remove_session_supervisor"));
  assert.match(save,/selectedSupervisorMemberId=\$\('operationEditSupervisor'\)\.value\|\|null/);
  assert.match(save,/supervisorChanged=canChangeSupervisor&&\(session\.supervisor_member_id\|\|null\)!==selectedSupervisorMemberId/);
  assert.match(save,/db\.rpc\('count_set_session_supervisor'/);
  assert.match(save,/p_supervisor_member_id:selectedSupervisorMemberId/);
  assert.match(save,/if\(supervisorChanged\)/);
});

test("G5: Supervisor mission team and Counter Today use the same assigned mission rows", () => {
  const supervisor=read("Countflow-supervisor.html");
  const counter=read("countflow.html");

  const loadSessionsStart=supervisor.indexOf("async function loadSessions(){");
  const loadSessionsEnd=supervisor.indexOf("async function loadSessionCounterMembers",loadSessionsStart);
  assert.ok(loadSessionsStart>=0&&loadSessionsEnd>loadSessionsStart);
  const supervisorSessionLoader=supervisor.slice(loadSessionsStart,loadSessionsEnd);
  assert.ok(supervisorSessionLoader.includes("fetchAllRows('count_sessions'"));
  assert.match(supervisorSessionLoader,/projectSessions=await fetchAllRows\('count_sessions'/);
  assert.match(supervisorSessionLoader,/new Set\(\['planned','active','paused','review'\]\)/);
  assert.match(supervisorSessionLoader,/sessionRows=projectSessions\.filter\(row=>openStatuses\.has\(row\.status\)&&\(row\.supervisor_member_id==null\|\|String\(row\.supervisor_member_id\)===String\(member\.id\)\)\)/,
    "D3 includes only the current Supervisor's own open operations and unassigned open operations");

  assert.ok(supervisor.includes("count_mission_team_candidates"));
  assert.ok(supervisor.includes("count_mission_team_add"));
  assert.ok(supervisor.includes("count_mission_team_remove"));
  assert.ok(supervisor.includes("count_assign_member_to_location"));
  const assignmentMigration=read("database/migrations/20261231231840_countflow_g19c2a_counter_location_assignment_v1.sql");
  assert.ok(assignmentMigration.includes("count_rotate_session_member"));
  assert.match(supervisor,/async function populateMissionTeamDialog\([\s\S]*?count_mission_team_candidates[\s\S]*?count_mission_team_add[\s\S]*?count_mission_team_remove/);

  const counterStart=counter.indexOf("async function loadAssignedSessionsForCurrentMember(){");
  const counterEnd=counter.indexOf("function renderOperationSwitcher()",counterStart);
  assert.ok(counterStart>=0&&counterEnd>counterStart);
  const counterLoader=counter.slice(counterStart,counterEnd);
  assert.match(counterLoader,/from\('count_assignments'\)[\s\S]*?\.eq\('member_id',member\.id\)[\s\S]*?\.in\('status',\['assigned','active'\]\)/);
  assert.match(counterLoader,/from\('count_sessions'\)[\s\S]*?\.in\('id',ids\.slice\(offset,offset\+100\)\)[\s\S]*?\.in\('status',\['planned','active','paused','review'\]\)/);
});


test("Admin operation team KPI action opens the existing permission-checked KPI modal", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/async function openOperationTeamKpiModal\(\)/);
 assert.ok(admin.includes("$('operationTeamKpiOpen').onclick=()=>openOperationTeamKpiModal().catch"));
});

test("Admin operation team KPI modal can be closed by its button, backdrop and Escape", () => {
 const admin=read("countflow-admin.html");
 assert.ok(admin.includes("$('closeOperationTeamKpiModal').onclick=closeOperationTeamKpiModal"));
 assert.ok(admin.includes("$('operationTeamKpiModal').addEventListener('click',event=>{if(event.target===$('operationTeamKpiModal'))closeOperationTeamKpiModal();})"));
 assert.ok(admin.includes("event.key==='Escape'&&!$('operationTeamKpiModal').classList.contains('hidden')"));
});

test("Supervisor product variance summary uses the declared completeness-aware value", () => {
 const supervisor=read("Countflow-supervisor.html");
 const start=supervisor.indexOf("async function openProductVarianceDetails(");
 const end=supervisor.indexOf("\nfunction detailTimestamp(",start);
 assert.ok(start >= 0 && end > start, "product variance detail function must exist");
 const fn=supervisor.slice(start,end);
 assert.match(fn,/const varianceSummary=/);
 assert.ok(fn.includes("varianceSummary"), "rendered summary must use the declared completeness-aware value");
 assert.doesNotMatch(fn,/\\bvarianceLabel\\b/, "undefined legacy variable must not be referenced");
});


test("G9 Operation Edit exposes six independent operation pages from a navigation home", () => {
 const admin=read("countflow-admin.html");
 const buttonIds=["operationEditTabKpi","operationEditTabWorkflow","operationEditTabImport","operationEditTabReconciliation","operationEditTabAdvanced","operationEditTabDanger"];
 const panelIds=["operationEditSubtabPanelKpi","operationEditSubtabPanelWorkflow","operationEditSubtabPanelImport","operationEditSubtabPanelReconciliation","operationEditSubtabPanelAdvanced","operationEditSubtabPanelDanger"];
 const keys=["kpi","workflow","import","reconciliation","advanced","danger"];
 assert.match(admin,/<nav id="operationEditSubtabs"[^>]*aria-label="أقسام العملية"/);
 assert.match(admin,/<div id="operationEditHub">/);
 for(let i=0;i<keys.length;i++){
  assert.ok(admin.includes('id="'+buttonIds[i]+'"'),buttonIds[i]);
  assert.ok(admin.includes('data-operation-edit-subtab="'+keys[i]+'"'),keys[i]);
  assert.ok(admin.includes('aria-controls="'+panelIds[i]+'"'),keys[i]+' controls');
  assert.match(admin,new RegExp('id="'+panelIds[i]+'"[^>]*role="region"[^>]*aria-hidden="true" hidden'));
  assert.ok(admin.includes('id="operationEditPageBack'+keys[i][0].toUpperCase()+keys[i].slice(1)+'"'),keys[i]+' back button');
  if(i<keys.length-1)assert.ok(admin.indexOf('data-operation-edit-subtab="'+keys[i]+'"')<admin.indexOf('data-operation-edit-subtab="'+keys[i+1]+'"'));
 }
 assert.match(admin,/function operationEditSetSubtab\(key,focus=false\)/);
 assert.match(admin,/function operationEditShowHub\(\{focus=false\}=\{\}\)/);
 assert.match(admin,/operationEditShowHub\(\{focus:true\}\)/);
 assert.match(admin,/event.key==='ArrowLeft'||event.key==='ArrowRight'/);
 assert.match(admin,/event.key==='Home'/);
 assert.match(admin,/event.key==='End'/);
 assert.doesNotMatch(admin,/id="operationEditSubtabs"[^>]*role="tablist"/);
 assert.doesNotMatch(admin,/<button id="operationEditTab\w+"[^>]*role="tab"/);
 assert.doesNotMatch(admin,/\.cf-operation-edit-subtabs \[role="tab"\]/);
});
test("G9 follow-up places section navigation first and preserves Owner edit lifecycle rules", () => {
 const admin=read("countflow-admin.html");
 const tabs=admin.indexOf('<nav id="operationEditSubtabs"');
 const form=admin.indexOf('<form id="operationEditForm"');
 const header=admin.indexOf('class="headrow cf-operation-edit-header"');
 const notice=admin.indexOf('id="operationEditNotice"');
 assert.ok(header>=0&&form>header&&tabs>form&&tabs<notice,"navigation must be inside the form home below the operation header and above common sections");
 assert.match(admin,/<div id="operationEditHub">[\s\S]*?<nav id="operationEditSubtabs"/);
 assert.match(admin,/\.cf-operation-edit-subtabs\{[\s\S]*?display:grid;[\s\S]*?grid-template-columns:repeat\(3,minmax\(0,1fr\)\)/);
 assert.match(admin,/grid-template-columns:repeat\(2,minmax\(0,1fr\)\)/);
 assert.match(admin,/position:sticky;top:8px/);
 assert.match(admin,/\.cf-operation-edit-page-heading/);
 assert.match(admin,/data-operation-edit-back/);
 assert.match(admin,/operationEditSetMode\(state\.platformOwner===true\)/);
 assert.match(admin,/<section id="operationEditoperationCreateAdvanced" class="panel cf-operation-extra cf-operation-edit-advanced">/);
 assert.doesNotMatch(admin,/<details[^>]*id="operationEditoperationCreateAdvanced"/);
 const modeStart=admin.indexOf("function operationEditSetMode(");
 const modeEnd=admin.indexOf("function operationEditFormatLocalDate(",modeStart);
 assert.match(admin.slice(modeStart,modeEnd),/disabled=!active\|\|!owner\|\|!planned/);
 for(const id of ["operationEditsessionName","operationEditsessionInstructions","operationEdittaskBranchLocation","operationEditsessionStart","operationEditsessionEnd","operationEdittaskSiteLocation","operationEditsessionOperationType","operationEditsessionOperationCode","operationEditsessionTimezone","operationEditsessionPriority","operationEditsessionMode","operationEditsessionShowExpected","operationEditsessionCaptureImages","operationEditsessionRequireImages","operationEditsessionAllowUnknown"])assert.ok(admin.includes('id="'+id+'"'),id);
});

test("G9 safe unlock aligns assigned Supervisor rotation with the existing RPC without granting add/team/basic edits", () => {
 const admin=read("countflow-admin.html");
 const helperStart=admin.indexOf("function operationEditCanManageCounterRows()");
 const helperEnd=admin.indexOf("function operationEditSetMode(",helperStart);
 assert.ok(helperStart>=0&&helperEnd>helperStart);
 const helper=admin.slice(helperStart,helperEnd);
 assert.match(helper,/managerInEditMode=Boolean\(assignable&&state\.operationEditMode&&operationEditCanAssignTeam\(session\.project_id\)\)/);
 assert.match(helper,/assignedSupervisor=Boolean\(assignable&&state\.operationEditAssignedSupervisor\)/);
 assert.match(helper,/return managerInEditMode\|\|assignedSupervisor/);
 const modeStart=admin.indexOf("function operationEditSetMode(");
 const modeEnd=admin.indexOf("function operationEditFormatLocalDate(",modeStart);
 const mode=admin.slice(modeStart,modeEnd);
 assert.match(mode,/const canEnterEdit=owner\|\|canEditSupervisor\|\|Boolean\(state\.operationEditAssignedSupervisor\)/);
 assert.match(mode,/const canSaveForm=owner\|\|canEditSupervisor\|\|canEditTeams/);
 assert.match(mode,/operationEditAddCounter'\)\.disabled=!operationEditCanManageCounterRows\(\)\|\|!canEditTeams/);
 assert.match(mode,/!assignable\|\|!canEnterEdit/);
 const addStart=admin.indexOf("async function operationEditAddCounter(");
 const addEnd=admin.indexOf("async function operationEditRemoveCounter(",addStart);
 assert.match(admin.slice(addStart,addEnd),/if\(!operationEditCanAssignTeam\(session\.project_id\)\)/);
  assert.match(admin.slice(addStart,addEnd),/operationEditApplyCounterLocation\(userId\)/);
  assert.match(admin,/count_assignment_location_options/);
  assert.match(admin,/count_assign_member_to_location/);
  assert.match(admin,/select\('id,member_id,location_id,status'\)\.eq\('session_id',session\.id\)/);
  const assignmentMigration=read("database/migrations/20261231231840_countflow_g19c2a_counter_location_assignment_v1.sql");
  assert.match(assignmentMigration,/count_ensure_membership_and_assign_member/);
 const rotateStart=admin.indexOf("async function operationEditReplaceCounter(");
 const rotateEnd=admin.indexOf("function operationEditRenderSmartPicker(",rotateStart);
  assert.match(admin.slice(rotateStart,rotateEnd),/replaceCounterOnOperation\(session\.id,outgoingMemberId,incomingUserId\)/);
 const sharedStart=admin.indexOf("async function replaceCounterOnOperation(");
 const sharedEnd=admin.indexOf("async function operationEditReplaceCounter(",sharedStart);
 assert.match(admin.slice(sharedStart,sharedEnd),/count_ensure_membership_and_replace_counter/);
 assert.match(admin.slice(sharedStart,sharedEnd),/ATOMIC_COUNTER_REPLACEMENT_NOT_CONFIRMED/);
 assert.match(admin,/هذا الحساب يدير إجراءات تدوير العدادات مباشرة/);
});




test("G11: Operations Edit exposes direct Supervisor candidates from project membership and debounces the picker", () => {
 const admin=read("countflow-admin.html");
 assert.ok(admin.includes("operationEditSupervisorOpenCandidates"));
 assert.ok(admin.includes("operationEditSupervisorProjectMembers"));
 assert.ok(admin.includes("memberCanSupervise(member)"));
  assert.ok(admin.includes("count_ensure_membership_and_set_supervisor"));
 assert.ok(admin.includes("operationEditSupervisorSearchTimer"));
 assert.ok(admin.includes("setTimeout(()=>operationEditRenderSupervisorAssignment(),260)"));
  assert.ok(admin.includes("لا توجد حسابات نشطة بدور «مشرف الجرد» وصلاحياته المطلوبة."));
 assert.ok(admin.includes("لا توجد نتائج مطابقة لعبارة البحث"));
});

test("G11: operation rotation RPC explicitly permits platform-owner counter removal", () => {
 const migration=read("database/migrations/20261225202914_countflow_admin_owner_counter_removal_g11.sql");
 assert.ok(migration.includes("counting_private.is_platform_owner() OR counting_private.is_assigned_session_supervisor"));
 assert.ok(migration.includes("p_action IN ('pause','remove')"));
});

test("G11: team picker has a team-specific empty state and does not mislabel member availability", () => {
 const admin=read("countflow-admin.html");
 assert.ok(admin.includes("لا توجد فرق نشطة مسجلة في هذا المشروع"));
 assert.ok(admin.includes("لا توجد فرق متاحة للربط بهذه العملية"));
 assert.ok(admin.includes("teamScopeReady"));
 assert.ok(admin.includes("لا توجد فرق مطابقة لعبارة البحث"));
});
test("G11: project member directory exposes count creation permission for eligible Counter selection", () => {
 const admin=read("countflow-admin.html");
 const migration=read("database/migrations/20261225205823_count_project_member_directory_include_counter_create_permission_g11.sql");
 assert.ok(admin.includes("role?.role_key||full.role_key||full.role"));
 assert.ok(admin.includes("permissions.has('count.entry.create')"));
 assert.ok(admin.includes("count_project_member_directory_v2"));
 assert.ok(migration.includes("'count.entry.create','operation.read'"));
});

test("G11/G12: counter add uses eligible accounts and replacement scope is derived atomically by the database", () => {
 const admin=read("countflow-admin.html");
 const replacementMigration=read("database/migrations/20261227000400_countflow_g12_atomic_replace_scope_v1.sql");
 assert.ok(admin.includes("operationEditEnsureProjectMembersLoaded"));
 assert.ok(admin.includes("await operationEditEnsureProjectMembersLoaded(session.project_id)"));
 assert.ok(admin.includes("memberCanCount(member)"));
 assert.ok(admin.includes("operationEditAddCounterSearchTimer"));
 assert.ok(admin.includes("operationEditSwitchSearchTimer"));
  assert.ok(admin.includes("count_remove_member_from_session"));
  assert.ok(admin.includes("count_ensure_membership_and_replace_counter"));
 assert.match(admin,/operationEditAccountCandidates\('counter'\)/);
 assert.match(admin,/memberCanCount\(account\)/);
 assert.ok(admin.includes("p_location_ids:[]"));
 assert.match(replacementMigration,/FOR v_location_id IN[\s\S]*SELECT DISTINCT a\.location_id/);
 assert.ok(replacementMigration.includes("count_rotate_session_member"));
});

test("G13: Users modal uses G12 atomic assignment/removal and accurate membership labels", () => {
 const admin=read("countflow-admin.html");
 const assignStart=admin.indexOf("async function assignUserMembershipToOperation");
 const removeStart=admin.indexOf("async function removeUserMembershipFromOperation",assignStart);
 const directoryStart=admin.indexOf("function getAccountDirectoryRows()",removeStart);
 assert.ok(assignStart>=0&&removeStart>assignStart&&directoryStart>removeStart);
 const assign=admin.slice(assignStart,removeStart);
 const remove=admin.slice(removeStart,directoryStart);
 assert.match(assign,/count_ensure_membership_and_set_supervisor/);
 assert.match(assign,/count_ensure_membership_and_assign_member/);
 assert.match(assign,/p_user_id:member\.user_id/);
 assert.doesNotMatch(assign,/count_set_session_supervisor|count_assign_member_to_session/);
 assert.match(remove,/count_remove_session_supervisor/);
 assert.match(remove,/count_remove_member_from_session/);
 assert.doesNotMatch(remove,/count_rotate_session_member|count_set_session_supervisor/);
 assert.match(admin,/<h4>إسناد لعملية<\/h4>/);
 assert.match(admin,/لا توجد عمليات قابلة للإسناد في هذا المشروع/);
 assert.match(admin,/غير مسند لأي عملية/);
 assert.match(admin,/مسند إلى:/);
 assert.ok(admin.includes("const projectOperationCount=(state.allSessions||[]).filter(session=>session.project_id===member.project_id).length;"));
 assert.match(admin,/إجمالي عمليات المشروع:/);
 assert.match(admin,/تعيين كمشرف/);
 assert.match(admin,/إضافة كعداد/);
});

test("G14: Users modal edits an assigned Counter through the same atomic all-location replacement used by Operations Edit", () => {
 const admin=read("countflow-admin.html");
 assert.match(admin,/data-manage-action="replace-operation-counter"/);
 assert.match(admin,/async function openUserCounterReplacementDialog/);
 assert.match(admin,/function getUserModalCounterReplacementCandidates/);
 assert.match(admin,/async function replaceUserCounterOnOperation/);
 assert.match(admin,/async function replaceCounterOnOperation\(sessionId,outgoingMemberId,incomingUserId\)/);
 assert.match(admin,/count_ensure_membership_and_replace_counter/);
 assert.match(admin,/p_outgoing_member_id:outgoingMemberId,p_user_id:incomingUserId,p_location_ids:\[\]/);
 assert.match(admin,/ATOMIC_COUNTER_REPLACEMENT_NOT_CONFIRMED/);
 assert.match(admin,/await replaceCounterOnOperation\(session\.id,outgoingMemberId,incomingUserId\)/);
 assert.match(admin,/await replaceCounterOnOperation\(session\.id,outgoingMemberId,incomingUserId\)/);
 assert.match(admin,/row\.role_key==='counter'&&canManageCounter/);
 assert.match(admin,/function counterReplacementHistoryCompatible\(session,outgoingMemberId,incomingUserId\)/);
 assert.match(admin,/return history\.every\(row=>row\.status==='paused'&&targetLocations\.has\(row\.location_id\|\|null\)\)/);
 assert.match(admin,/counterReplacementHistoryCompatible\(session,excludeMemberId,account\.user_id\)/);
 assert.match(admin,/!excludeMemberId\|\|counterReplacementHistoryCompatible\(session,excludeMemberId,account\.user_id\)/);
 assert.match(admin,/counterReplacementHistoryCompatible\(session,outgoingMember\.id,account\.user_id\)/);
 assert.match(admin,/لا يوجد عداد نشط ومتاح ومؤهل يمكنه استبدال العداد الحالي/);
 assert.match(admin,/<h4>تعديل العداد<\/h4>/);
 assert.match(admin,/>تعديل العداد<\/button>/);
 assert.match(admin,/{title:'تعديل العداد',confirmText:'تعديل'}/);
});
test("G10-FIX: Admin releases operation assignments through the atomic RPC, not the Edge action", () => {
 const admin=read("countflow-admin.html");
 assert.ok(admin.includes("db.rpc('count_release_member_from_project_operations'"));
 assert.ok(!admin.includes("body:{action:'release_from_operations'"));
});

test("G10-FIX: both Admin import surfaces stop on committed checksum reuse and pending duplicates", () => {
 const admin=read("countflow-admin.html");
 assert.ok(admin.includes("DUPLICATE_IMPORT_BATCH"));
 assert.ok(admin.includes("سبق اعتماده لهذا التكليف"));
 assert.ok(admin.includes("سبق اعتماده لهذه العملية"));
 assert.ok(admin.includes(".select('status').eq('id',batchId).eq('project_id',projectId).maybeSingle()"));
 assert.ok(admin.includes(".select('status').eq('id',batchId).eq('project_id',p.id).maybeSingle()"));
});

test("G10-FIX: database migrations enforce cross-operation assignments, checksum idempotency and entry audit", () => {
 const assignment=read("database/migrations/20261225192938_countflow_global_single_open_operation_assignment_guard_g10_fix.sql");
 const imports=read("database/migrations/20261225193213_countflow_import_batch_project_checksum_idempotency_g10_fix.sql");
 const audit=read("database/migrations/20261225193310_countflow_count_entry_update_delete_audit_trigger_g10_fix.sql");
 const crossAssignment=read("database/migrations/20261225194309_countflow_global_supervisor_and_recount_assignment_guard_g10_fix_v2.sql");
 assert.ok(assignment.includes("FOR UPDATE"));
 assert.ok(assignment.includes("SESSION_MEMBER_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION"));
 assert.ok(assignment.includes("can_write_counter_assignment"));
 assert.ok(imports.includes("CREATE UNIQUE INDEX IF NOT EXISTS count_import_batches_project_checksum_live_uq"));
 assert.ok(imports.includes("DUPLICATE_IMPORT_BATCH"));
 assert.ok(imports.includes("IF v_status='committed' THEN"));
 assert.ok(audit.includes("CREATE TRIGGER count_entries_audit_update_delete"));
 assert.ok(audit.includes("entry.updated"));
 assert.ok(audit.includes("entry.deleted"));
 assert.ok(audit.includes("details"));
 assert.ok(crossAssignment.includes("SESSION_SUPERVISOR_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION"));
 assert.ok(crossAssignment.includes("auth.users u WHERE u.id=v_user_id FOR UPDATE"));
 assert.ok(crossAssignment.includes("auth.users u WHERE u.id=v_member_user_id FOR UPDATE"));
});

test("G12 assigned supervisors can read scoped eligible accounts and add counters atomically", () => {
  const addMigration = read("database/migrations/20261227001800_countflow_g12_assigned_supervisor_add_counter_v1.sql");
  const directoryMigration = read("database/migrations/20261227002000_countflow_g12_assigned_supervisor_candidate_directory_v1.sql");

  assert.match(addMigration, /count_assign_member_to_session/);
  assert.match(addMigration, /count_ensure_membership_and_assign_member/);
  assert.equal((addMigration.match(/is_assigned_session_supervisor\(p_session_id\)/g) || []).length, 2,
    "Both the atomic wrapper and the underlying assignment RPC must authorize the assigned supervisor");
  assert.match(directoryMigration, /supervisor_member\.user_id=\(SELECT auth\.uid\(\)\)/);
  assert.match(directoryMigration, /s\.project_id=p\.id/);
  assert.match(directoryMigration, /s\.status IN \('planned','active','paused','review'\)/);
  assert.doesNotMatch(directoryMigration, /CREATE\s+TABLE|ALTER\s+TABLE/i,
    "The assigned-supervisor directory fix must not change the schema");
});

test("G12 project navigation preserves an open Operation Edit workspace during permission refresh", () => {
 const source=read("countflow-admin.html");
 assert.ok(source.includes("const activeOperationWorkspace=document.querySelector('#tab-operation-edit.active,#tab-operation-preview.active');"));
 assert.ok(source.includes("if(ops){if(!activeOperationWorkspace)activateTab('operations');}"));
});

test("G12 Supervisor mission removal preserves assignment history as paused and audits the relationship event", () => {
 const migration=read("database/migrations/20261226233907_countflow_supervisor_mission_remove_preserve_history_v1.sql");
 const supervisor=read("Countflow-supervisor.html");
 assert.ok(migration.includes("UPDATE public.count_assignments a"));
 assert.ok(migration.includes("SET status='paused'"));
 assert.ok(!migration.includes("DELETE FROM public.count_assignments"));
 assert.ok(migration.includes("UPDATE public.count_session_team_members stm"));
 assert.ok(migration.includes("SET status='removed'"));
 assert.ok(migration.includes("'operation.counter.removed'"));
 assert.ok(migration.includes("assignment_history_preserved"));
 assert.ok(supervisor.includes("count_mission_team_remove"));
 assert.ok(supervisor.includes("item.statuses.some(status=>['assigned','active'].includes(status))"));
});

test("G12 app access is fail-closed on account status only across Admin, Supervisor, Counter and Control", () => {
 const migration=read("database/migrations/20261227015147_countflow_g12_strict_active_account_profile_v1.sql");
 const admin=read("countflow-admin.html");
 const supervisor=read("Countflow-supervisor.html");
 const counter=read("countflow.html");
 const control=read("countflow-control.html");

 assert.match(migration,/WHEN p_user_id IS NULL THEN false/);
 assert.match(migration,/WHEN counting_private\.is_platform_owner_actor\(p_user_id\) THEN true/);
 assert.match(migration,/WHERE ua\.user_id = p_user_id\s+AND ua\.status = 'active'/);
 assert.doesNotMatch(migration,/NOT EXISTS/i);

 assert.match(admin,/accountStatus\?\.status!==?'active'/);
 assert.match(admin,/هذا الحساب موقوف/);
 assert.match(supervisor,/accountRow\?\.status!==?'active'/);
 assert.match(supervisor,/هذا الحساب موقوف/);
 assert.match(supervisor,/document\.querySelector\('\.nav-tabs'\)\?\.classList\.remove\('hidden'\)/);
 assert.match(counter,/accountRow\?\.status!==?'active'/);
 assert.match(counter,/activateEmptyCounterWorkspace/);
 assert.match(control,/accountRow\?\.status!==?'active'/);
 assert.match(control,/هذا الحساب موقوف/);
 assert.match(control,/لا توجد عمليات مسندة إليك حاليًا/);
});

test("G12 explicit assignment reactivates paused project membership without changing account status", () => {
  const migration = read("database/migrations/20261227002200_countflow_g12_reactivate_paused_membership_on_assignment_v1.sql");
  const admin = read("countflow-admin.html");
  const smoke = read("tests/e2e/smoke.spec.ts");

  assert.match(migration, /count_user_directory\(\)/);
  assert.match(migration, /count_project_assignable_account_directory\(uuid\[\]\)/);
  assert.match(migration, /UPDATE public\.count_members SET status='active' WHERE id=v_member_id/);
  assert.match(migration, /count_ensure_membership_and_set_supervisor/);
  assert.match(migration, /count_ensure_membership_and_assign_member/);
  assert.match(migration, /count_ensure_membership_and_replace_counter/);
  assert.match(admin, /function operationEditAccountCandidates/);
  assert.doesNotMatch(admin, /if\(target&&target\.membership_status!==?'active'\)return false/);
  assert.doesNotMatch(admin, /if\(currentMember&&currentMember\.status!==?'active'\)return false/);
  assert.match(smoke, /QA_G12_PAUSED_MEMBER/);
  assert.match(smoke, /reactivatedMembership\)\.toBe\("active"\)/);
});

test("G16-A-FIX-3 active-member KPI uses a scoped helper so Supervisor RLS cannot hide removal snapshots", () => {
 const migration=read("database/migrations/20261228172220_countflow_g16a_fix3_scoped_active_members_kpi_helper_v1.sql");
 assert.match(migration,/count_session_active_members_impl/);
 assert.match(migration,/SECURITY DEFINER/);
 assert.match(migration,/can_read_supervisor_session/);
 assert.match(migration,/removed_snapshot\.status='removed'/);
 assert.match(migration,/GRANT EXECUTE ON FUNCTION counting_private\.count_session_active_members_impl\(uuid\) TO authenticated/);
 assert.match(migration,/count_session_kpis/);
 assert.match(migration,/KPI_SHOULD_REMAIN_SECURITY_INVOKER/);
});

test("G16-A-FIX-3 removed-assignment ID RPC is narrowly scoped to readable sessions", () => {
 const migration=read("database/migrations/20261228173533_countflow_g16a_fix3_removed_assignment_ids_read_rpc_v1.sql");
 assert.match(migration,/can_read_supervisor_session\(p_session_id\)/);
 assert.match(migration,/snapshot\.status='removed'/);
 assert.match(migration,/snapshot\.assignment_id IS NOT NULL/);
 assert.match(migration,/REVOKE ALL ON FUNCTION public\.count_mission_team_removed_assignment_ids/);
 assert.match(migration,/GRANT EXECUTE ON FUNCTION public\.count_mission_team_removed_assignment_ids\(uuid\) TO authenticated/);
});


test("G16-A-FIX-4 Symptom A uses one server-authoritative active roster and keeps removed assignments in history",()=>{
 const supervisor=read("Countflow-supervisor.html");
 const migration=read("database/migrations/20261229011403_countflow_g16a_fix4_supervisor_active_roster_and_removal_snapshots_v1.sql");
 assert.match(supervisor,/sb\.rpc\('count_mission_team_active_roster',\{p_session_id:session\.id\}\)/);
 assert.match(supervisor,/const count=projectMembers\.length/);
 assert.match(supervisor,/id="teamHistoryList"/);
 assert.match(supervisor,/const historyRows=assignmentRows\.filter/);
 assert.doesNotMatch(supervisor,/سجل محفوظ/);
 assert.match(migration,/ensure_session_member_removal_snapshot/);
 assert.match(migration,/status='removed',removed_at=now\(\)/);
 assert.match(migration,/CREATE OR REPLACE FUNCTION public\.count_mission_team_active_roster/);
 assert.match(migration,/GRANT EXECUTE ON FUNCTION public\.count_mission_team_active_roster/);
 assert.match(migration,/count_release_member_from_project_operations/);
 assert.match(migration,/count_team_unassign_from_session/);
});

test("G16A4 HOTFIX uses site-or-branch root and keeps all-operation assignment available without internal leaves",()=>{
 const supervisor=read("Countflow-supervisor.html");
 assert.match(supervisor,/function operationLocationRoot\(target=session\)\{\s*return target\?\.site_location_id\|\|target\?\.branch_location_id\|\|null;/);
 const start=supervisor.indexOf("function assignableLocationsForSession(target=session){");
 const end=supervisor.indexOf("function assignmentLocationOptionLabel(",start);
 assert.ok(start>=0&&end>start);
 const fn=supervisor.slice(start,end);
 assert.match(fn,/const rootId=operationLocationRoot\(target\)/);
 assert.match(fn,/new Set\(\['store','warehouse','shelf','bin','rack'\]\)/);
 assert.match(fn,/queue=\[String\(rootId\)\]/);
 assert.doesNotMatch(fn,/target\.site_location_id/);
 const renderStart=supervisor.indexOf("function renderAssignmentLocationOptions(){");
 const renderEnd=supervisor.indexOf("async function loadLocations(){",renderStart);
 const render=supervisor.slice(renderStart,renderEnd);
 assert.match(render,/const rootId=operationLocationRoot\(session\)/);
 assert.match(render,/select\.disabled=!canEdit\|\|!hasScopedRoot/);
 assert.doesNotMatch(render,/hasAssignableLocations/);
 assert.match(supervisor,/const canAssign=canEdit&&countCapableMembers\.length>0&&!!operationLocationRoot\(session\)/);
 assert.match(supervisor,/const canAdd=canEdit&&!!operationLocationRoot\(operation\)/);
 assert.match(supervisor,/if\(!operationLocationRoot\(session\)\)return toast\('العملية بلا موقع تشغيلي'/);
});

test("G16A4 HOTFIX Team presence loads presence only and renders member status without device or queue UI",()=>{
 const supervisor=read("Countflow-supervisor.html");
 const start=supervisor.indexOf("async function loadPresence(){");
 const end=supervisor.indexOf("\nlet refreshTimer=null,cockpitRefreshBusy=false;",start);
 assert.ok(start>=0&&end>start);
 const fn=supervisor.slice(start,end);
 assert.match(fn,/fetchAllRows\('count_presence'/);
 assert.match(fn,/projectMembers/);
 assert.match(fn,/آخر ظهور/);
 assert.doesNotMatch(fn,/count_devices|count_report_device_queue|count_waive_device_queue|pending_queue|data-team-device|المزامنة|طابور/);
 assert.match(supervisor,/id="teamPulse"/);
 assert.match(supervisor,/حضور الفريق/);
 assert.doesNotMatch(supervisor,/حضور الفريق والأجهزة والمزامنة/);
});

test("G16-A-FIX-4 Counter requests persistent IndexedDB storage and holds screen Wake Lock only while counting",()=>{
 const counter=read("countflow.html");
 assert.match(counter,/async function requestCounterStoragePersistence\(\)/);
 assert.match(counter,/navigator\.storage\.persist\(\)/);
 assert.match(counter,/await requestCounterStoragePersistence\(\)/);
 assert.match(counter,/async function syncCounterWakeLock\(\)/);
 assert.match(counter,/navigator\.wakeLock\.request\('screen'\)/);
 assert.match(counter,/counterCanHoldScreenLock\(\)[\s\S]*?session\?\.status==='active'[\s\S]*?member\?\.status==='active'/);
 assert.match(counter,/async function pauseCounter\(\)[\s\S]*?await releaseCounterWakeLock\(\)/);
 assert.match(counter,/async function activateAssignedSession\(next\)[\s\S]*?await syncCounterWakeLock\(\)/);
 assert.match(counter,/addEventListener\('pagehide',[\s\S]*?releaseCounterWakeLock/);
 assert.match(counter,/document\.addEventListener\('visibilitychange',[\s\S]*?syncCounterWakeLock/);
});

test("G16-A-FIX-4 replacement of a direct assignment creates its removal snapshot even without a prior team",()=>{
 const migration=read("database/migrations/20261229014043_countflow_g16a_fix4_replace_counter_removal_snapshot_v1.sql");
 assert.match(migration,/CREATE OR REPLACE FUNCTION public\.count_rotate_session_member/);
 assert.match(migration,/GET DIAGNOSTICS v_snapshot_count=ROW_COUNT/);
 assert.match(migration,/counting_private\.ensure_session_member_removal_snapshot\(/);
 assert.match(migration,/p_action='replace'/);
 assert.match(migration,/status='removed',removed_at=now\(\)/);
});


test("G16-A-FIX-4 reuses one archived history team per project",()=>{
 const migration=read("database/migrations/20261229014810_countflow_g16a_fix4_reuse_archived_history_team_v1.sql");
 assert.match(migration,/description LIKE '\[countflow:auto-assignment-history\]%'/);
 assert.doesNotMatch(migration,/description='\[countflow:auto-assignment-history\]'/);
 assert.match(migration,/ON CONFLICT\s*\(session_team_id,member_id\)/);
});


test("G16-A-FIX-4 D1 database: device status never gates count writes, expected balance, cart or Counter history",()=>{
 const migration=read("database/migrations/20261229015740_countflow_g16a_fix4_device_status_not_authorization_v1.sql");
 assert.doesNotMatch(migration,/FROM public\.count_devices|count_devices d/);
 assert.doesNotMatch(migration,/DEVICE_NOT_REGISTERED_OR_REVOKED|ACTIVE_APPROVED_DEVICE_REQUIRED|DEVICE_PENDING_APPROVAL|DEVICE_REVOKED/);
 for(const name of [
  "can_insert_count_entry","count_get_counter_expected_balance_impl","guard_unknown_count_entry_scope",
  "record_recount_entry","count_get_counter_cart_page","count_get_counter_cart_totals",
  "count_get_counter_my_log","count_record_correction_entry","count_record_entry",
  "count_record_unknown_entry","count_report_device_queue","count_submit_pending_intake"
 ])assert.ok(migration.includes(name+"("),"Function migration must retain routine definition (schema-qualified where applicable): "+name);
 assert.match(migration,/DROP FUNCTION IF EXISTS public\.count_set_device_status/);
 assert.match(migration,/DROP FUNCTION IF EXISTS counting_private\.set_device_status/);
 assert.match(migration,/INSERT INTO public\.count_presence AS cp/);
 assert.doesNotMatch(migration,/ALTER\s+TABLE|CREATE\s+TABLE|DROP\s+TABLE|CREATE\s+INDEX|DROP\s+INDEX/i);
});

test("G16-A-FIX-4 D2: device_id cannot be rebound to another Counter; physical-phone reuse is not proven",()=>{
 const register=read("database/migrations/20261229011807_countflow_g16a_fix4_remove_device_approval_gate_v1.sql");
 const counter=read("countflow.html");
 assert.match(register,/WHERE project_id=p_project_id AND device_id=p_device_id FOR UPDATE/);
 assert.match(register,/IF v_device\.member_id<>p_member_id THEN RAISE EXCEPTION 'DEVICE_OWNED_BY_ANOTHER_MEMBER'/);
 assert.match(counter,/const key='countflow-device-id:'\+p\.id\+':'\+m\.id/);
});


test("G16A4-HOTFIX-2 Team modal search uses the platform candidate source, server-side identity matching, debounce and privacy-safe results",()=>{
 const supervisor=read("Countflow-supervisor.html");
 const migration=read("database/migrations/20261230165728_countflow_g16a4_hotfix2_mission_team_candidate_search_v1.sql");
 const start=supervisor.indexOf("async function populateMissionTeamDialog(sessionId,root){");
 const end=supervisor.indexOf("async function openMissionTeamManager(sessionId){",start);
 assert.ok(start>=0&&end>start);
 const modal=supervisor.slice(start,end);
 assert.match(modal,/sb\.rpc\('count_mission_team_candidates',\{p_session_id:sessionId\}\)/);
 assert.match(modal,/sb\.rpc\('count_mission_team_candidate_search',\{[\s\S]*?p_session_id:sessionId,[\s\S]*?p_search:term/);
 assert.match(modal,/searchInput\.addEventListener\('input'/);
 assert.match(modal,/clearTimeout\(searchTimer\)/);
 assert.match(modal,/setTimeout\(async\(\)=>/);
 assert.match(modal,/\},250\)/);
 assert.match(modal,/searchRevision/);
 assert.match(modal,/لا يوجد عدادات متاحون مطابقون/);
 assert.match(modal,/لا يوجد عدادات متاحون في النظام/);
 assert.match(modal,/candidateOptions=rows=>/);
 assert.doesNotMatch(modal,/row\.email|row\.username|candidate\.email|candidate\.username/);
 assert.match(migration,/counting_private\.count_mission_team_candidates_impl\(p_session_id\)/);
 assert.match(migration,/account_auth\.email/);
 assert.match(migration,/target_membership\.username/);
 assert.match(migration,/RETURNS TABLE\(user_id uuid, display_name text\)/);
 assert.match(migration,/REVOKE ALL ON FUNCTION public\.count_mission_team_candidate_search\(uuid,text\) FROM PUBLIC,anon/);
 assert.match(migration,/GRANT EXECUTE ON FUNCTION public\.count_mission_team_candidate_search\(uuid,text\) TO authenticated/);
 assert.doesNotMatch(migration,/CREATE\s+TABLE|ALTER\s+TABLE|ADD\s+COLUMN/i);
});


test("G16-B Phase 4 Supervisor renders loading skeletons, retries and pull refresh timestamps",()=>{
 const source=read("Countflow-supervisor.html");
 for(const marker of [
  "function renderSupervisorSkeleton(",
  "function renderSupervisorInitialSkeletons()",
  "function renderSupervisorInlineRetry(",
  "function updateSupervisorLastRefresh(",
  "data-supervisor-retry=",
  "document.addEventListener('touchstart'",
  "document.addEventListener('touchend'",
  "supervisorPullBusy",
  "id=\"teamLastRefresh\"",
  "id=\"kpiLastRefresh\"",
  "id=\"todayLastRefresh\""
 ])assert.ok(source.includes(marker),"Missing Phase 4 contract: "+marker);
 for(const rpc of ["count_mission_team_active_roster","count_mission_team_removed_assignment_ids","count_mission_team_candidates","count_presence","count_session_kpis","count_operation_member_kpis","count_session_heatmap"])assert.ok(source.includes(rpc),"Phase 4 must retain existing data source "+rpc);
 assert.match(source,/aria-busy/);
 assert.match(source,/touch\.clientY-start\.y<72/);
 assert.match(source,/refreshCockpitAuthoritatively\(\)/);
 assert.ok(source.includes("renderSupervisorInlineRetry('operations','تعذر تحميل ملخص متابعة العملية"));
 assert.ok(source.includes("renderSupervisorInlineRetry('operations','تعذر تحميل سجل الفروقات"));
 assert.ok(source.includes("if(!quiet&&!host.hasAttribute('aria-busy'))"));
 assert.ok(source.includes("renderSupervisorSkeleton('operationsList',2,'card')"));
 assert.ok(source.includes("renderSupervisorSkeleton('operationMonitorSummary',3,'kpi')"));
 assert.ok(source.includes("renderSupervisorSkeleton('supervisorVarianceTable',3,'line')"));
 assert.ok(source.includes("renderSupervisorSkeleton('teamPulse',2,'line')"));
 assert.ok(source.includes("renderSupervisorSkeleton('kpiSummary',4,'kpi')"));
});

test("G16-B Phase 5 Supervisor supports dark tokens, visible focus, reduced motion, logical RTL and 44px targets",()=>{
 const source=read("Countflow-supervisor.html");
 assert.match(source,/@media\(prefers-color-scheme:dark\)/);
 assert.match(source,/color-scheme:dark/);
 for(const token of ["--bg:#0b1220","--ink:#f8fafc","--muted:#cbd5e1","--surface:#111827","--surface-soft:#1e293b"])assert.ok(source.includes(token),"Missing dark token "+token);
 assert.match(source,/:focus-visible/);
 assert.match(source,/@media\(prefers-reduced-motion:reduce\)/);
 assert.match(source,/animation:none!important/);
 assert.match(source,/scroll-behavior:auto!important/);
 assert.match(source,/padding-inline/);
 assert.match(source,/margin-inline/);
 assert.match(source,/inset-inline/);
 assert.match(source,/min-height:44px/);
 assert.match(source,/text-align:start/);
});

test("G16-B Phase 3 Supervisor uses one reusable accessible bottom sheet for mission team, item details and rotation",()=>{
 const source=read("Countflow-supervisor.html");
 assert.match(source,/id="supervisorSheet" class="supervisor-sheet hidden"/);
 assert.match(source,/id="supervisorSheetPanel" class="supervisor-sheet-panel" role="dialog" aria-modal="true"/);
 for(const id of ["entryDetailModal","rotationModal"])assert.match(source,new RegExp('id="'+id+'" class="supervisor-sheet-view hidden"'));
 assert.match(source,/id="missionTeamDialog" class="supervisor-sheet-view hidden mission-team-sheet"/,
  "Mission team keeps its dedicated sheet styling class.");
 assert.match(source,/root\.querySelectorAll\('\.supervisor-sheet-view'\)\.forEach\(item=>item\.classList\.add\('hidden'\)\)/);
 assert.match(source,/view\.classList\.remove\('hidden'\)/);
 assert.match(source,/view\?\.classList\.add\('hidden'\)/);
 assert.match(source,/root\.classList\.remove\('hidden'\)/);
 assert.match(source,/root\.classList\.add\('hidden'\)/);
 assert.match(source,/openSupervisorSheet\('missionTeamDialog','فريق العملية'/);
 assert.match(source,/function openSupervisorSheet\(viewId,title,trigger=document\.activeElement\)/);
 assert.match(source,/function closeSupervisorSheet\(\)/);
 assert.match(source,/function handleSupervisorSheetKeydown\(event\)/);
 assert.match(source,/event\.key==='Escape'/);
 assert.match(source,/event\.key!=='Tab'/);
 assert.match(source,/supervisorSheetFocusable\(\)/);
 assert.match(source,/supervisorSheetHandle.*addEventListener\('touchstart'/);
 assert.match(source,/supervisorSheetHandle.*addEventListener\('touchend'/);
 assert.match(source,/\$\('supervisorSheetPanel'\)\.classList\.add\('is-expanded'\)/);
 assert.match(source,/panel\.classList\.remove\('is-expanded'\)/);
 assert.match(source,/supervisorSheetBackdrop.*onclick=closeSupervisorSheet/);
 assert.match(source,/if\(closingView==='entryDetailModal'\)/);
 assert.match(source,/if\(closingView==='rotationModal'\)/);
 assert.match(source,/function confirmSupervisorAction\(message\)/);
 assert.match(source,/window\.Swal\.fire\(/);
 assert.match(source,/supervisor-sheet-panel\.is-expanded/);
 assert.match(source,/prefers-reduced-motion:reduce/);
 assert.doesNotMatch(source,/<div id="(?:entryDetailModal|rotationModal)" class="cf-modal/);
 assert.doesNotMatch(source,/window\.Swal\.fire\(\{title:'فريق العملية'/);
});


test("G19A Admin Clients and Operations Edit share branch-scoped G18 internal locations", () => {
 const admin=read("countflow-admin.html");
 assert.ok(admin.includes("cfClientLocationImportFile"));
 assert.ok(admin.includes("cfClientLocationImportPreview"));
 assert.ok(admin.includes("cfClientLocationImportCommit"));
 assert.match(admin,/options\.forTask!==true\|\|!hasAdminApp/);
 assert.match(admin,/const permitted=\(state\.projects\|\|\[\]\)\.filter\(p=>p\.client_id===clientId&&hasProjectPermission\(p\.id,'location\.manage'\)\)/);
 assert.match(admin,/const canAddLocations=client\.status==='active'&&\(state\.platformOwner\|\|adminLocationContext\)/);
 assert.match(admin,/internalLocationTypes=new Set\(\['site','store','warehouse','floor','department','zone','aisle','rack','shelf','bin'\]\)/);
 assert.match(admin,/Papa\.parse\(await file\.text\(\)/);
 assert.match(admin,/XLSX\.read\(await file\.arrayBuffer\(\)/);
 assert.match(admin,/parentCode\.toLocaleLowerCase\('en'\)/);
 assert.match(admin,/locationImportOrdered=ordered;/);
 assert.doesNotMatch(admin,/locationImportOrdered=ordered\.sort/);
 assert.match(admin,/count_locations'\)\.insert\(\{project_id:projectId,parent_id:parentRow\.id/);
 assert.match(admin,/الكود موجود بالفعل تحت موقع أب مختلف؛ لم يتم نقل السجل/);
 assert.match(admin,/source:'excel_import'/);
 assert.match(admin,/async function operationEditRefreshLocationEditor\(\)/);
 assert.match(admin,/openClientLocations\(clientId,\{forTask:true,projectId,branchId\}\)/);
 assert.match(admin,/id="operationEditInternalLocations"/);
});

test("G18 Counter exposes assigned rack, shelf and bin picker, preserves scoped offline IndexedDB cache and saves location_id", () => {
 const counter=read("countflow.html"),supervisor=read("Countflow-supervisor.html");
 assert.ok(counter.includes('id="shelfLocationSelect"'));
 assert.match(counter,/row\.location_type==='bin'\?'خانة':row\.location_type==='rack'\?'رف تخزيني'/);
 assert.match(counter,/async function cacheCounterLocations\(scope\)/);
 assert.match(counter,/location_cache:\{project_id:project\.id,session_id:session\.id,member_id:member\.id,device_id:deviceId/);
 assert.match(counter,/restoreCachedCounterLocations\(cachedLocationTree\)/);
 assert.match(counter,/async function persistCounterDraft[\s\S]*?\.\.\.previousState/);
 assert.match(counter,/p_location_id:event\.location_id/);
 assert.match(supervisor,/new Set\(\['store','warehouse','shelf','bin','rack'\]\)/);
 assert.match(supervisor,/assignableLocationsForSession\(target=session\)/);
});


test("G18 Supervisor location ledger exposes per-location expected, counted and variance from the scoped SQL function", () => {
 const supervisor=read("Countflow-supervisor.html");
 const migration=read("database/migrations/20261230220000_countflow_g18_per_location_variance_v1.sql");
 assert.match(migration,/SECURITY INVOKER/);
 assert.match(migration,/CREATE OR REPLACE FUNCTION public\.count_operation_live_variance/);
 assert.match(migration,/expected_scoped[\s\S]*GROUP BY b\.product_id,b\.location_id/);
 assert.match(migration,/'expected_quantity',x\.expected_quantity/);
 assert.match(migration,/'counted_quantity',coalesce\(x\.counted_quantity,0\)/);
 assert.match(migration,/'variance',CASE[\s\S]*coalesce\(x\.counted_quantity,0\)-x\.expected_quantity/);
 assert.match(supervisor,/function supervisorVarianceLocationDetails\(items\)/);
 assert.match(supervisor,/متوقع '\+expected\+' · معدود '\+counted\+' · فرق '\+variance/);
 assert.match(supervisor,/رف \/ تفاصيل المواقع/);
});


test("G19C1 Admin unknown resolution is Owner-gated and updates count_entries before summing project totals", () => {
  const admin = read("countflow-admin.html");
  assert.match(admin, /id="unknownItemsNav"[^>]*data-owner-only/);
  assert.match(admin, /id="tab-unknown-items" class="section" data-owner-only/);
  assert.match(admin, /\.is\('product_id',null\)/);
  for (const id of ["unknownItemsSession","unknownItemsProject","unknownItemsLocation","unknownItemsCounter","unknownItemsDate","unknownResolveCreateProduct","unknownResolveSku"]) {
    assert.match(admin, new RegExp('id="'+id+'"'));
  }
  assert.match(admin, /db\.from\('count_products'\)\.insert\(/);
  assert.match(admin, /if\(create&&!barcode&&!sku\)/);
  assert.match(admin, /project_id:row\.project_id,sku,barcode,name,base_unit:unit,units,is_active:true/);
  assert.match(admin, /db\.from\('count_entries'\)\.update\(/);
  assert.match(admin, /async function aggregateUnknownResolvedProduct\(projectId,productId\)/);
  assert.match(admin, /sum\+Number\(item\.base_quantity\?\?0\)/);
  assert.match(admin, /if\(!state\.platformOwner\)return notify\('لا تملك صلاحية حلّ الأصناف المجهولة/);
});


test("G19C-2A-FIX time KPI is wired into Supervisor and Admin operation member views", () => {
  const admin=read("countflow-admin.html");
  const supervisor=read("Countflow-supervisor.html");
  for(const [source,role] of [[admin,"admin"],[supervisor,"supervisor"]]){
    assert.ok(source.includes("countflowRenderTimeKpis("));
    assert.ok(source.includes("count_operation_member_time_kpis"));
    assert.ok(source.includes("const panelId='countflow-time-kpis-'+role;"));
    assert.ok(source.includes("entries_per_hour"));
    assert.ok(source.includes("active_duration_seconds"));
    assert.ok(source.includes("idle_gap_count"));
  }
});


test("G19C-2A-FIX planned Counter can read only the assigned location subtree", () => {
  const migration=read("supabase/migrations/20270101012800_countflow_g19c2afix_counter_location_read_planned.sql");
  assert.ok(migration.includes("counter_can_read_location"));
  assert.ok(migration.includes("s.status IN ('planned','active','paused','review')"));
  assert.ok(migration.includes("a.status IN ('assigned','active','done')"));
  assert.ok(migration.includes("is_location_descendant_or_self(p_location_id,a.location_id"));
  assert.ok(migration.includes("session_location_in_scope(s.id,p_location_id)"));
  assert.ok(migration.includes("s.status='completed' AND a.status='done'"));
  assert.ok(!/USING\s*\(\s*true\s*\)/i.test(migration));
});


test("G19C-2A-FIX planned Counter can read/return assigned count rows only inside the assigned tree", () => {
  const migration=read("supabase/migrations/20270101013000_countflow_g19c2afix_counter_entry_read_planned.sql");
  assert.ok(migration.includes("member_can_read_location_assignment"));
  assert.ok(migration.includes("can_read_count_entry"));
  assert.equal((migration.match(/'planned','active','paused','review'/g)||[]).length,2);
  assert.ok(migration.includes("s.status='completed' AND a.status='done'"));
  assert.ok(migration.includes("is_location_descendant_or_self(p_location_id,a.location_id"));
  assert.ok(!/USING\s*\(\s*true\s*\)/i.test(migration));
});


test("G19C-2A-FIX terminal sessions are not countable or openable", () => {
  const counter=read("countflow.html");
  assert.match(counter,/function counterSessionAllowsCounting\(status\)\{return COUNTER_OPEN_SESSION_STATES\.has\(String\(status\|\|''\)\)\}/);
  assert.match(counter,/function counterSessionIsTerminal\(status\)\{return status==='completed'\|\|status==='cancelled'\}/);
  const start=counter.indexOf("async function openAssignedSession(sessionId)");
  const end=counter.indexOf("\nasync function returnToToday",start);
  assert.ok(start>=0&&end>start);
  assert.match(counter.slice(start,end),/counterSessionIsTerminal\(item\.status\)/);
  assert.match(counter,/SESSION_COMPLETED/);
  assert.match(counter,/SESSION_CANCELLED/);
});


test("G19C-2A-FIX recount entries accept all four open session states and block terminal states", () => {
  const migration=read("supabase/migrations/20270101013400_countflow_g19c2afix_recount_open_states.sql");
  assert.ok(migration.includes("v_session.status NOT IN ('planned','active','paused','review')"));
  assert.ok(migration.includes("SESSION_COMPLETED"));
  assert.ok(migration.includes("SESSION_CANCELLED"));
  assert.ok(!/v_session\.status\s*<>\s*'active'/.test(migration));
  assert.ok(migration.includes("SECURITY DEFINER"));
  assert.ok(migration.includes("SET search_path TO ''"));
});


test("G19C-2A-FIX My Log correction controls use the same four open session states", () => {
  const counter=read("countflow.html");
  const migration=read("supabase/migrations/20270101013600_countflow_g19c2afix_correction_open_states.sql");
  assert.ok(counter.includes("const editable=counterSessionAllowsCounting(session?.status)"));
  assert.ok(counter.includes("!counterSessionAllowsCounting(session.status)||!member||member.status!=='active'"));
  assert.ok(counter.includes("!counterSessionAllowsCounting(session?.status)||member?.status!=='active'||localPaused"));
  assert.ok(migration.includes("count_record_correction_entry(uuid,uuid,uuid,numeric,text,uuid,text)"));
  assert.ok(migration.includes("count_record_correction_entry(uuid,uuid,uuid,numeric,text,uuid,text,numeric,text)"));
  assert.ok(migration.includes("v_session.status NOT IN ('planned','active','paused','review')"));
  assert.ok(migration.includes("SESSION_COMPLETED"));
  assert.ok(migration.includes("SESSION_CANCELLED"));
});

test("G20 M9 server resolver links unknown products only after the requested Admin unit is registered", () => {
  const directGuard=read("supabase/migrations/20270101224421_countflow_g20_unknown_unit_direct_guard_v1.sql");
  const resolver=read("supabase/migrations/20270101225059_countflow_g20_unknown_unit_registered_resolver_v1.sql");
  const qa=read("tests/QA_G20_unknown_unit_registered_relink_rollback.sql");
  assert.match(directGuard,/NEW\.unit := 'وحدة'/);
  assert.match(directGuard,/الوحدة المطلوبة:/);
  assert.match(resolver,/v_entry\.unit='وحدة'/);
  assert.match(resolver,/unit_factor_to_base\(v_product_id,v_requested_unit\) IS NOT NULL/);
  assert.match(resolver,/v_requested_unit<>'وحدة'/);
  assert.match(resolver,/SET product_id=v_product_id,unit=v_link_unit/);
  assert.match(resolver,/v_link_unit := NULL/);
  assert.match(qa,/UPDATE public\.count_products\s+SET units=/);
  assert.match(qa,/v_base_qty IS DISTINCT FROM 84/);
});


test("G20-A operation-wide fallback unlocks only the operation branch and preserves cached scope", () => {
  const counter=read("countflow.html");
  assert.match(counter,/cache\.all_locations===true/);
  assert.match(counter,/cachedRoot\?\.id===session\?\.branch_location_id/);
  assert.match(counter,/const operationBranchFallback=scope\?\.has_assignments===true[\s\S]{0,180}scope\.all_locations===true/);
  assert.match(counter,/locationIds\.length===0[\s\S]{0,90}!session\.site_location_id&&!!session\.branch_location_id/);
  assert.match(counter,/location_type\|\|''\)\.toLowerCase\(\)!=='branch'/);
  assert.match(counter,/لا يوجد موقع داخلي مسند — اختر فرع العملية ثم امسح باركود الرف/);
  assert.match(counter,/counterLocationScopeReady=counterHasSelectableInternalLocation\(\)\|\|operationBranchFallback/);
});


test("G20-A3-FINAL: assigned Store/Warehouse roots override session hints and support multiple roots", () => {
  const counter = read("countflow.html");
  const start = counter.indexOf("function counterIsAllowedRoot(");
  const end = counter.indexOf("function renderCounterAssignedLocation(", start);
  assert.ok(start >= 0 && end > start, "Counter root policy helpers must exist");
  const source = counter.slice(start, end) +
    "\nglobalThis.__rootIds = counterAssignedRootIds; globalThis.__resolveRoots = counterResolveRootRows; globalThis.__validRoot = counterIsAllowedRoot;";
  const context = vm.createContext({ Array, Map, Set, String });
  vm.runInContext(source, context, { timeout: 10000 });

  const store = { id: "store", location_type: "store" };
  const warehouse = { id: "warehouse", location_type: "warehouse" };
  const geographic = { id: "branch", location_type: "branch" };
  assert.deepEqual(Array.from(context.__rootIds({ location_ids: ["warehouse", "store"] }, {
    site_location_id: "site", branch_location_id: "branch"
  })), ["warehouse", "store"]);
  assert.deepEqual(Array.from(context.__resolveRoots({ location_ids: ["warehouse", "store"] }, {}, [store, warehouse])),
    [warehouse, store]);

  const fallbackIds = context.__rootIds({ location_ids: [] }, {
    site_location_id: "branch", branch_location_id: "store"
  });
  assert.deepEqual(Array.from(fallbackIds), ["branch", "store"]);
  assert.deepEqual(Array.from(context.__resolveRoots({ location_ids: [] }, {
    site_location_id: "branch", branch_location_id: "store"
  }, [geographic, store])), [store]);
  assert.deepEqual(Array.from(context.__resolveRoots({ location_ids: [] }, {
    site_location_id: null, branch_location_id: "branch"
  }, [geographic])), []);
  assert.equal(context.__validRoot(geographic), false);
});

test("G20-A3-FINAL: Counter rack selector is restricted to terminal shelf/rack/bin/zone/floor nodes", () => {
  const counter = read("countflow.html");
  const start = counter.indexOf("function counterIsSelectableRack(");
  const end = counter.indexOf("function counterAssignedRootIds(", start);
  assert.ok(start >= 0 && end > start, "Counter rack type policy must exist");
  const context = vm.createContext({ String });
  vm.runInContext(counter.slice(start, end) + "\nglobalThis.__rack = counterIsSelectableRack;", context, { timeout: 10000 });
  for (const type of ["shelf", "rack", "bin", "zone", "floor"]) {
    assert.equal(context.__rack({ location_type: type }), true, type);
  }
  for (const type of ["branch", "store", "warehouse", "aisle", "department", "role"]) {
    assert.equal(context.__rack({ location_type: type }), false, type);
  }
  assert.match(counter, /لا توجد أرفف — اطلب من المدير إضافتها/);
});

test("G20-A3-FINAL: Counter uses dropdowns for location context and has no restorable raw branch/shelf text", () => {
  const counter = read("countflow.html");
  assert.match(counter, /<select id="counterSite"/);
  assert.match(counter, /<select id="shelfLocationSelect"/);
  assert.match(counter, /<input type="hidden" id="branchBarcodeInput"/);
  assert.match(counter, /<input type="hidden" id="shelfBarcodeInput"/);
  const start = counter.indexOf("async function restoreCounterDraft()");
  const end = counter.indexOf("// Pause is device-local", start);
  const restore = counter.slice(start, end);
  assert.match(restore, /rawBranchBarcode=null;rawShelfBarcode=null/);
  assert.doesNotMatch(restore, /saved\.raw_branch_barcode|saved\.raw_shelf_barcode|saved\.branch_barcode_value|saved\.shelf_barcode_value/);
  assert.match(counter, /if\(stage!==2\)return \{error:'اختر المتجر والرف من القوائم قبل البحث عن الصنف\.'\}/);
});

test("G20-A3-FINAL: location switching stays open between assigned roots and preserves unsaved-item guard", () => {
  const counter = read("countflow.html");
  const updateStart = counter.indexOf("function updateCounterScanSequenceUI()");
  const updateEnd = counter.indexOf("function renderCounterShelves(", updateStart);
  const update = counter.slice(updateStart, updateEnd);
  assert.match(update, /rootSelect\.disabled=blocked\|\|!!product\|\|!!unknownCountDraft/);
  const chooseStart = counter.indexOf("async function chooseCounterSite(");
  const chooseEnd = counter.indexOf("async function cacheCounterLocations(", chooseStart);
  const choose = counter.slice(chooseStart, chooseEnd);
  assert.match(choose, /if\(product\|\|unknownCountDraft\)/);
  assert.doesNotMatch(choose, /getCounterScanSequenceState\(\)===2/);
  assert.match(counter, /async function loadMyLog/);
  assert.match(counter, /const groups=buildMyLogViewModel\(myLogRows,myLogProducts,allLocations,counterSites\)/);
});

test("G20-A3-FINAL: classification is a catalog-backed dropdown; units remain product JSONB and G19C unknown flow remains", () => {
  const counter = read("countflow.html");
  assert.match(counter, /<select id="counterClassification"/);
  assert.doesNotMatch(counter, /<input[^>]+id="counterClassification"/);
  assert.match(counter, /sb\.from\('count_products'\)\.select\('category'\)/);
  assert.match(counter, /counterClassificationValues=\[\.\.\.new Set/);
  assert.match(counter, /Array\.isArray\(product\?\.units\)/);
  assert.doesNotMatch(counter, /from\('count_product_units'\)/);
  assert.match(counter, /unknownItemOpenBtn/);
  assert.match(counter, /beginUnknownProductDraft\(code\)/);
  assert.match(counter, /اسم الوحدة المطلوبة هنا إذا لم تكن مسجلة/);
});

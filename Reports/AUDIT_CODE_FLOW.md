# AUDIT PHASE 2 — CODE FLOW CHECK

**Status:** COMPLETED — static source audit only.  
**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Branch:** `main` (the only listed branch)  
**Baseline commit:** `fedcaac81fe35e390b795264c075974b0c5a88ec`  
**Audited source:** `countflow.html` — blob `7e9045f13160f2bd6ab672725a95fa7b1fc9423d`  
**Source size:** 2,647 lines. Line numbers below refer to this exact source blob.

## 1. The three input fields — CODE VERIFIED

The HTML contains three distinct input elements, each with its own ID and its own visible scan-stage container:

```html
259: <div class="scan-input-row counter-scan-field" data-scan-stage="branch"><label for="branchBarcodeInput">الفرع (الماركت/المخزن)</label>
260:  <div class="scan-input-wrap"><input id="branchBarcodeInput" type="text" placeholder="امسح باركود الفرع أو اكتب اسمه" ...>
262: <div class="scan-input-row counter-scan-field" data-scan-stage="shelf"><label for="shelfBarcodeInput">الرف</label>
263:  <div class="scan-input-wrap"><input id="shelfBarcodeInput" type="text" placeholder="امسح باركود الرف" ... disabled>
264: <div class="scan-input-row counter-scan-field" data-scan-stage="item"><label for="itemBarcodeInput">الصنف</label>
265:  <div class="scan-input-wrap"><input id="itemBarcodeInput" type="text" placeholder="امسح باركود الصنف أو اكتب اسمه" ... disabled>
```

Additional source proof:

```js
1117: function getCounterScanSequenceState(){return counterScanSequenceState(selectedCounterSiteId||$('counterSite')?.value||'',activeCounterShelfId||$('location')?.value||'',rawBranchBarcode,rawShelfBarcode)}
1118: function activeBarcodeInput(){const state=getCounterScanSequenceState();return $(state===0?'branchBarcodeInput':state===1?'shelfBarcodeInput':'itemBarcodeInput')}
1123: const branch=$('branchBarcodeInput'),shelfInput=$('shelfBarcodeInput'),item=$('itemBarcodeInput');
1124: if(branch)branch.disabled=blocked||state!==0;
1125: if(shelfInput)shelfInput.disabled=blocked||state!==1;
1126: if(item)item.disabled=blocked||state!==2;
1128: for(const [id,index] of [['branchBarcodeInput',0],['shelfBarcodeInput',1],['itemBarcodeInput',2]]){ ... }
```

**Interpretation:** the DOM has three separate editable inputs and three separate camera controls. A shared sequence controller gates the order Branch → Shelf → Item; it does not merge the values into one unified barcode input. The sequence controller is therefore shared, while the input controls and their values are separate.

## 2. Unknown item flow and Save function — CODE VERIFIED

### 2.1 Unknown barcode becomes an unsaved unknown-product draft

The active field is selected by stage, then the code is resolved. An unresolved code at the item stage is sent to `beginUnknownProductDraft(code)`:

```js
1710: async function handleCounterBarcodeEntry(options={}){
1711:  const sourceType=options.source||'manual',isCurrent=typeof options.isCurrent==='function'?options.isCurrent:()=>true,stage=Number.isInteger(options.stage)?options.stage:getCounterScanSequenceState();
1712:  const input=$(stage===0?'branchBarcodeInput':stage===1?'shelfBarcodeInput':'itemBarcodeInput');
1722:  if(resolved?.type==='unknown'){if(sequenceAtStart<2){await captureUnknownLocationBarcode(code,sequenceAtStart);return}await beginUnknownProductDraft(code);return}
1724:  if(resolved.error==='PENDING_UNRESOLVED_OFFLINE'||resolved.error==='الباركود غير معروف'){if(sequenceAtStart<2){await captureUnknownLocationBarcode(code,sequenceAtStart);return}...await beginUnknownProductDraft(code);return}
```

The draft stores the scanned item code and explicitly represents an unknown product with a null product ID:

```js
1570: async function beginUnknownProductDraft(code){
1571:  const context={product_id:null,scan_code:String(code||'').trim(),unit:'وحدة',
1572:   branch_location_id:rawBranchBarcode?null:(selectedCounterSiteId||$('counterSite').value||null),
1573:   location_id:rawShelfBarcode?null:(activeCounterShelfId||$('location').value||null),
1574:   raw_branch_barcode:rawBranchBarcode||null,raw_shelf_barcode:rawShelfBarcode||null};
1577:  scannedProductCode=context.scan_code;renderUnknownCountProductDraft(context);...
```

The unknown-product draft renderer uses a placeholder product with `id:null` when no product ID exists (lines 1539–1546).

### 2.2 Save button routing

The Save button invokes `saveCount` (line 2634). Its first routing condition sends an unknown product or unresolved raw branch/shelf context to `saveDirectUnknownCountEntry`:

```js
1889: async function saveCount(){if(!product||!session)return;if(!product.id||rawBranchBarcode||rawShelfBarcode||unknownCountDraft)return saveDirectUnknownCountEntry(); ...
```

### 2.3 Exact queued payload construction

The direct-save helper determines whether the product is unknown, derives the scanned code, and sets `rawProduct` to that code only for an unknown product. It builds an `unknown_count_entry` event with a null product ID and the raw barcode, then persists the event locally before asking the queue synchronizer to send it:

```js
1580: async function saveDirectUnknownCountEntry(){
1583:  const qty=Number($('quantity').value),isUnknownProduct=!product.id;
1586:  const itemCode=String(scannedProductCode||product.barcode||product.sku||'').trim(),rawProduct=isUnknownProduct?itemCode:null,file=$('evidenceFile').files[0]||null;
1598:  const event=buildCounterUnknownCountQueueEvent({product_id:product.id||null,location_id:shelfId,branch_location_id:branchId,quantity:qty,unit,
1599:   scan_code:itemCode,note:$('note').value||null,raw_barcode:rawProduct,raw_shelf_barcode:rawShelfBarcode||null,raw_branch_barcode:rawBranchBarcode||null,evidence_file:file});
1602:  await queuePut(event);const syncOk=await syncQueue(),retained=(await queueAll()).some(row=>row.client_event_id===event.client_event_id);
```

The shared event builder preserves `product_id` as null and carries the raw barcode:

```js
1530: function buildCounterUnknownCountQueueEvent(context={}){
1532:  return {client_event_id:eventId,project_id:project.id,member_id:member.id,session_id:session.id,device_id:deviceId,
1533:   product_id:context.product_id||null,location_id:context.location_id||null,branch_location_id:context.branch_location_id||null,
1534:   quantity:Number(context.quantity),unit:String(context.unit||'وحدة').trim(),scan_code:String(context.scan_code||'').trim()||null,
1535:   note:String(context.note||'').trim()||null,raw_barcode:String(context.raw_barcode||'').trim()||null,
1536:   raw_shelf_barcode:String(context.raw_shelf_barcode||'').trim()||null,raw_branch_barcode:String(context.raw_branch_barcode||'').trim()||null,
1537:   entry_kind:'unknown_count_entry',evidence_file:context.evidence_file||null,created_at:createdAt};
```

### 2.4 Actual server insert into count_entries

The queue dispatcher routes `entry_kind === 'unknown_count_entry'` to the direct insert helper, not to an RPC:

```js
747:  }else if(x.entry_kind==='unknown_count_entry'){
748:   directUnknownEntry=true;
...
757:  const {data:syncResult,error}=directUnknownEntry?await syncUnknownCountEntryDirectly(x):await sb.rpc(rpcName,args);
```

That helper constructs the Supabase payload and inserts it into `count_entries`:

```js
697: async function syncUnknownCountEntryDirectly(x){
698:  const payload={
699:   session_id:x.session_id,project_id:x.project_id,product_id:x.product_id||null,location_id:x.location_id||null,branch_location_id:x.branch_location_id||null,
700:   member_id:x.member_id,client_event_id:x.client_event_id,quantity:Number(x.quantity),unit:String(x.unit||'وحدة').trim(),
701:   scan_code:String(x.scan_code||'').trim()||null,device_id:x.device_id,counted_at:new Date().toISOString(),
702:   revision:1,count_round:1,entry_kind:'count',correction_action:null,correction_target_quantity:null,supersedes_id:null,recount_task_id:null,
703:   note:String(x.note||'').trim()||null,raw_barcode:String(x.raw_barcode||'').trim()||null,
704:   raw_shelf_barcode:String(x.raw_shelf_barcode||'').trim()||null,raw_branch_barcode:String(x.raw_branch_barcode||'').trim()||null
705:  };
706:  const inserted=await sb.from('count_entries').insert(payload).select('id').single();
```

**Save timing qualification:** the click first stores the event in IndexedDB (`queuePut`). If online and the session is active, `syncQueue` sends it through the direct `count_entries` INSERT. If offline or a transient sync error occurs, it remains locally queued for retry; the source does not claim that the server insert has already succeeded merely because the local save completed.

## 3. Pending Intakes bypass check — CODE VERIFIED

A case-insensitive full-file search of the audited 2,647-line `countflow.html` source found:

| Search term | Occurrences |
|---|---:|
| `count_pending_intakes` | 0 |
| `savePendingIntakeDraft` | 0 |

**Confirmed: Pending Intakes bypassed.**

One legacy compatibility branch still recognizes old local queue events whose `entry_kind` is `pending_intake` (lines 749–752). It converts them to `legacy_unknown_capture`, records a local sync warning, and continues without sending them to a Pending Intakes table or legacy RPC. This is local preservation of historical IndexedDB data, not use of the server-side Pending Intakes workflow.

## 4. Two-line conclusion

1. **Are the 3 fields separate?** Yes — three distinct HTML input IDs and values; a common sequencer only enforces Branch → Shelf → Item.
2. **Does the save function bypass the pending table?** Yes — unknown counts are queued locally, then inserted directly into `count_entries` with `product_id = NULL` and `raw_barcode = scanned item code`; **Confirmed: Pending Intakes bypassed.**

## 5. Evidence classification and limits

- **CODE VERIFIED:** all findings above are from the live `main` source blob `7e9045f13160f2bd6ab672725a95fa7b1fc9423d`, not copied from a historical report.
- **DOCUMENT ONLY:** Phase 1's live DB audit is recorded in `Reports/AUDIT_DB_REALITY.md`; this Phase 2 audit did not re-query Supabase.
- **UNKNOWN / NOT TESTED:** this audit did not execute browser interactions, online/offline synchronization, or E2E tests. No E2E claim is made.
- No database, schema, RPC, trigger, policy, or application source was changed in this phase.

## 6. Execution record

- Baseline `main` HEAD: `fedcaac81fe35e390b795264c075974b0c5a88ec`.
- Branch inventory before write: `main` only.
- Files to be committed: `Reports/AUDIT_CODE_FLOW.md` and `CURRENT_STATE.md`.
- CI: not run; this is documentation-only and contains no application or test-source change.
- Test data created: none. Database writes: none. Temporary files: none. Additional branches: none.

## توصيات المرحلة التالية وتسليم الاستمرارية

1. **P1 — E2E only after owner instruction:** `countflow.html`, functions `saveCount`, `saveDirectUnknownCountEntry`, `syncQueue`, and `syncUnknownCountEntryDirectly` are CODE VERIFIED for their static path. When authorized, run the requested browser/Playwright E2E to verify the real Save click, IndexedDB persistence, reconnect/retry, and the resulting `count_entries` row with `product_id IS NULL` and the scanned `raw_barcode`. Do not seed or post QA data outside an approved rollback-only test; verify cleanup. **Current task instruction: E2E has NOT started; stop here.**
2. **P2 — Preserve legacy offline rows:** the local `pending_intake` compatibility path at lines 749–752 intentionally holds old IndexedDB rows as `legacy_unknown_capture`. Do not delete or auto-resubmit those rows; any migration/settlement must first inventory affected devices and prove no unsynchronized quantity is lost.
3. **Phase status:** Audit Phase 1 (DB) COMPLETED; Audit Phase 2 (Code) COMPLETED; E2E / next phase NOT STARTED. Last verified pre-audit commit: `fedcaac81fe35e390b795264c075974b0c5a88ec`; branch `main` only. CI not run for this docs-only audit. Changed files: `Reports/AUDIT_CODE_FLOW.md`, `CURRENT_STATE.md`. No test data, new branches, or temporary files were created.

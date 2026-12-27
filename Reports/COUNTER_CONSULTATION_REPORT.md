# CountFlow Counter App — Consultation Report

**Date:** 2026-12-05
**Consultant:** AI model (Claude), acting as Senior ERP Architect, UX Engineer and Frontend Performance Specialist
**Baseline:** `papamohammed77-glitch/rawaea-app-countflow` @ `main` = `55f45e0` (read-only clone; not re-verified against the live `rawaea-staging` database)
**Repository writes by this consultation:** none. No branches, commits, Supabase writes or test data were created.

## Reading coverage (disclosed)

| Source | Coverage |
|---|---|
| `countflow.html` (999 lines) | Full read: markup, IndexedDB layer, sync, barcode/location resolution, expected balance, shelf photos, camera, realtime, boot. |
| `pos.html` (2,305 lines, reference) | Full structural map (IDs, 76 `self.*` methods, 12 internal functions); full read of markup, product grid/card, cart, search, barcode, scanner, hotkeys, offline boot. Payment, shift, returns and treasury read at outline level only (not relevant to counting). |
| `Reports/CONSTITUTION.md` (258 lines) | Full read, English and Arabic sections. |
| `CURRENT_STATE.md` (4,335 lines, 493 KB) | Not read line by line. Read: head (LVE-828), counter-related entries (LVE-777, LVE-763 gamification), and the COUNTER-UPGRADE Phase 2/3 section in full. The remaining sections were not reviewed. |

**Evidence labels:** `[CODE]` verified in source on `main`; `[MIG]` verified in a migration SQL file; `[DOC]` documentation statement only; `[UNKNOWN]` not verified.

---

## 1. Executive Summary

- **The brief describes an older counter.** On `main`, the counter already has location-first scanning, alternate-unit barcode resolution, device-local pause/resume, a session cart, and a shelf-photo flow (LVE-777 and the COUNTER-UPGRADE Phase 2/3 work). Several brief claims are false on `main` (see §1.1). Scope must be re-based before redesign work starts.
- **Three issues outrank visual polish:**
  1. A counter can see other counters' names, ranks and points (leaderboard). This conflicts with the brief's own rule that counters see only their own data.
  2. The counter can copy the expected balance into the count with one tap. This undermines blind counting, which is the core control of an inventory audit.
  3. Shelf photos are stored in a **public** bucket by design (`[MIG]`). Anyone with the URL can view them.
- **Speed is limited by the network, not the UI.** The counter has no offline product index. Every scan can cost up to three sequential round-trips, and each device runs three background timers.
- **Structure is the main cognitive load.** Five tabs and an always-visible gamification panel sit above the count. The POS reference solves this with five bottom-nav modes and one product grid, but POS must not be copied blindly (§3.2).
- **Plan:** Phase 1 is client-only and safe. Phase 2 needs owner approval because it changes server behaviour or storage visibility. Phase 3 is hardware and polish.

### 1.1 Corrections to the brief (Constitution §2)

| Brief says | Evidence on `main` |
|---|---|
| Counter has "no unit barcode scanning" | False. `counterUnitByBarcode` (line 677) and the `units` JSONB containment lookup (line 811) resolve carton barcodes `[CODE]`. |
| "Hidden fast mode toggle" | Visible checkbox in the cart footer (line 152) `[CODE]`. |
| "Duplicate location fields (one barcode field, one dropdown)" | Three synchronized location controls: barcode input (111), location select (143), and breadcrumb/chips (138–142) `[CODE]`. |
| "Non-interactive side cart" | Saved rows are read-only by design (line 148: "السجلات المعتمدة لا تُحذف من هنا؛ التصحيح عبر إعادة العد"). The unsaved draft is editable in the product panel, not in the cart. The brief's concern is valid for the draft, but read-only saved rows are a correct audit control and must not be changed into editable cards. |
| POS: "Pause/Resume session buttons in the status bar" | POS has hold/resume of invoices (F3/F4, lines 104–105), not session pause `[CODE]`. |
| POS: "Scanning a carton barcode auto-detects the unit" | Not found. `_handleBarcode` (line 2216) adds the item by `item_code` only `[CODE]`. The counter is ahead of POS here. |

---

## 2. Current State Analysis

### 2.1 HTML Structure `[CODE]`

- **Header (line 78):** user label, sync state.
- **Login panel (line 80).**
- **Workspace (lines 81–156):**
  - Project card with three stats (line 82).
  - Gamification summary panel, always visible (lines 83–96).
  - Five tabs (line 97): الجرد، مهام إعادة العد، سجلّي، حسابي، إنجازاتي.
  - Count tab (lines 98–156), containing:
    - Scan box (99–136): camera toggle, location input with find and camera (111), item input with find (116), shelf-photo block with privacy note (118–136).
    - Location navigation (138–142): breadcrumb, sibling chips, child chips.
    - Product panel (143): image, name, unit select, location select (duplicate), expected-quantity panel, quantity stepper, note, evidence upload, save.
    - Assignment hint and queue barrier (144).
    - Side cart (146–156): saved and pending counts, quantity summary, item list, pagination, fast-mode checkbox (152), pause/resume (154), clear draft, full history.
- **Achievements tab (161–165):** leaderboard, badges, member scope.

### 2.2 JavaScript Logic `[CODE]`

- **State:** single IIFE with module-level state (line 173).
- **Auth and membership:** Supabase Auth via `CF_Core`; memberships via RPC `count_my_project_app_memberships` (line 454); projects via `count_projects` (line 470); active session via `count_sessions` (line 442).
- **Offline store:** IndexedDB `countflow-offline-v1`, version 2, with stores `queue` (keyed by `client_event_id`) and `counter_state` (lines 243–250). **There is no product or location store.**
- **Save path (line 830):**
  - Saves without a photo are written to the local queue first, then `syncQueue()` calls `count_record_entry` or `count_record_recount_entry` sequentially (lines 367–401).
  - `client_event_id` makes retries idempotent on the server.
  - Transient errors stop the loop and keep the rows. Non-transient errors mark the row with `sync_error`.
  - **Saves with a photo bypass the queue.** They call the RPC directly and throw on failure, so nothing is kept locally.
- **Barcode resolution (lines 781–829):**
  - If a product is active and the code matches its barcode or SKU, quantity increases by one.
  - If the code matches an alternate unit barcode, quantity increases only when the unit matches the current selection. Otherwise the scan is rejected (line 790–793).
  - Otherwise, three sequential lookups: barcode (line 799), SKU (line 805), then alternate-unit containment (line 811). Multiple matches are refused, not guessed (lines 802, 807, 814).
- **Location resolution (lines 773–780):** exact code match within assigned locations; duplicate codes are refused.
- **Expected balance (lines 717–750):** loaded through `count_get_counter_expected_balance` when `session.show_expected_quantity` is set. `matchCounterExpected` (lines 746–750) writes the expected value into the quantity field.
- **Discrepancy guard (lines 735–745):** ±20% threshold. Falls back to native `window.confirm`.
- **Background timers (lines 499–501):** queue sync every 12 s; presence heartbeat every 30 s (also reloads expected balance and queue count); gamification snapshot every 20 s.
- **Realtime (line 894):** one private broadcast channel per member for session, member, device, assignment and recount changes.
- **Camera (lines 913–977):** `BarcodeDetector` only. The browser check is at line 916. Unsupported browsers see guidance, not a crash.
- **Shelf photos (lines 507–591):** upload to bucket `shelf-images` (line 564), then insert into `count_shelf_images`. A compensating delete runs on failure.

### 2.3 Database Calls

| Call | Kind | Purpose | Evidence |
|---|---|---|---|
| `count_my_project_app_memberships` | RPC | counter memberships | `[CODE]` line 454 |
| `count_projects`, `count_sessions`, `count_members` | select | project, session, member state | `[CODE]` |
| `count_touch_presence` | RPC | device heartbeat and approval | `[CODE]` line 418 |
| `count_report_device_queue` | RPC | sync barrier digest | `[CODE]` line 313 |
| `count_record_entry`, `count_record_recount_entry` | RPC | append-only count write | `[CODE]` lines 388, 830 |
| `count_entries` | select | history, 40 rows per page | `[CODE]` lines 284, 840 |
| `count_get_counter_cart_totals` | RPC | unit-aware cart totals | `[CODE]` line 842; `[MIG]` 20261205031033 |
| `count_products` | select | barcode, SKU, unit-barcode lookup | `[CODE]` lines 799–811 |
| `count_locations` | select | paged, up to 20,000 rows per load | `[CODE]` line 506 |
| `count_get_assignment_scope` | RPC | location assignment check | `[CODE]` line 506 |
| `count_get_counter_expected_balance` | RPC | expected balance | `[CODE]` line 721 |
| `count_get_gamification_snapshot` | RPC | points, badges, leaderboard | `[CODE]` line 233; `[MIG]` 20261123173951 |
| `count_recount_tasks` | select | assigned recounts | `[CODE]` line 831 |
| `counting-product-images` | storage | signed image URLs, 3600 s | `[CODE]` line 624 |
| `counting-evidence` | storage | evidence upload | `[CODE]` line 830; `[MIG]` private (migration comment) |
| `shelf-images` | storage | shelf photos | `[CODE]` line 564; `[MIG]` `public = true` (20261123211241) |
| `count_shelf_images`, `count_entry_images` | insert | photo metadata | `[CODE]`; `[MIG]` RLS enabled (20261123211241) |

**Verified indexes `[MIG]`:**
- `count_products_project_barcode_ci_idx` (20261130202005).
- GIN `jsonb_path_ops` on `count_products.units` (20261125223000, line 310). This supports the alternate-unit containment lookup.

**Unverified `[UNKNOWN]`:**
- Whether the live database matches these migrations.
- Whether the idempotency constraint `unique (session_id, client_event_id)` exists as a migration file. It appears in the archived ledger `[DOC]`, which describes applied migrations.

### 2.4 Complexity Sources

| # | Element | Why it adds complexity | Evidence |
|---|---|---|---|
| C1 | Five tabs | Work, recounts, history, account and achievements compete for attention | line 97 |
| C2 | Gamification panel above the count | Always visible; consumes the first screen | lines 83–96 |
| C3 | Leaderboard and badges | Shows other counters' names and points; off-task | lines 162–163, 213 |
| C4 | Three location controls | Barcode input, select and chips must stay in sync | lines 111, 138–143 |
| C5 | Expected-quantity panel and copy button | Adds a fourth number to read and a path that defeats blind counting | lines 143, 746–750 |
| C6 | Shelf-photo block | Always visible, even before a location is set | lines 118–136 |
| C7 | Fast-mode checkbox in cart footer | Mode control placed far from the input it changes | line 152 |
| C8 | Pause/resume in cart | Session control placed in a data panel | line 154 |
| C9 | Native `window.confirm` | Inconsistent with the rest of the app; not styled | lines 256, 744 |
| C10 | Privacy paragraph and long hints | Repeated text on the main screen | lines 134, 136–137 |

### 2.5 UX Pain Points (scan → quantity → save → next)

Current path to count one product on a shelf:
1. Focus the location field and scan or tap a location (1–2 actions).
2. Scan the product barcode (1 action). Focus stays on the barcode field (line 828).
3. If the item is a carton, change the unit select (1 action).
4. Tap the quantity field, because focus did not move (1 action).
5. Type the quantity and press Enter, or tap save (1 action).

**Minimum is about six interactions per product**, and fast mode does not remove step 4. Fast mode saves on Enter (line 993) but does not focus the quantity after a scan.

---

## 3. Gap Analysis vs. POS (`pos.html`)

### 3.1 Feature matrix

| Feature | POS has `[CODE]` | Counter has `[CODE]` | Missing in counter | Redundant or do not copy |
|---|---|---|---|---|
| One search/barcode field | Yes (line 84), camera button inside | Two fields (location and item) | Acceptable: location-first is a counting requirement | Keep two fields |
| Camera scanner | `BarcodeDetector` only (2187) | `BarcodeDetector` only (916) | Fallback for unsupported browsers | Neither has a fallback |
| Keyboard shortcuts | F2, F3, F4, F9, Esc, Space (2229) | Enter only | Shortcuts for save and next | Do not copy Space (it types into fields) |
| Product grid with images | Yes (1061) | No; one product at a time | Not needed for counting | Do not copy: grid is for selling |
| Offline product catalog | Yes: `db.items` in IndexedDB (2137) | **No** | **Critical** | — |
| Inline +/- quantity | Yes (1073) | Stepper in product panel | Acceptable | — |
| Interactive cart cards | Yes (1156–1175) | Read-only saved rows, draft in panel | Draft editing is in the panel | Keep saved rows read-only (audit) |
| Bottom navigation (modes) | Five (116–120) | Five tabs at top (97) | Reduce to three | — |
| Status bar (connection, pending, sync) | Yes (73–76) | Partial (header, queue count in stats) | Pending badge in status bar | — |
| Pause/resume | Invoice hold (104–105) | Device-local pause (154) | Move control to status bar | Pause must not change server status (already correct) |
| Stock cap at add | Yes (1130) | No | — | **Do not copy.** Counting measures reality; capping at system stock hides shortages. |
| Haptic feedback | Yes (1135) | No | Add on successful scan | — |
| Confirm dialogs | `RW_UI.showConfirm` (1176) | Native `window.confirm` (256, 744) | Unified dialog | Use the shared dialog |
| Empty and loading states | Skeleton and empty state (1043–1045) | Text placeholders | Skeleton for product lookup | — |
| Unit-barcode resolution | No (2216) | Yes (677, 811) | — | Counter is ahead |
| Search | Local, 200 ms debounce, 20 results (2107–2111) | Server lookup only | Local index | — |

### 3.2 POS patterns that must not be copied

- **Full-table scan for barcodes.** `_handleBarcode` (line 2218) and `_searchProducts` (line 2137) filter every item in memory. At 90,000 items this is slow. The counter needs an indexed lookup (the barcode index already exists `[MIG]`).
- **Unescaped HTML in product cards.** `_productCard` (lines 1069–1073) builds markup by concatenation, using only single-quote escaping for `nm` and no escaping for `item_code`. Use `esc()` as the counter does (line 594).
- **Stock cap** (line 1130). Counting is not selling.
- **Dependency on another core.** POS calls `RW_DB.getDB('POS')` (line 220). `RW_DB` is not defined in `countflow-core.js` `[CODE]` (0 matches). POS and counter therefore depend on different core libraries.

---

## 4. Proposed Solution

### 4.1 Screen layout (text wireframe)

```
┌─────────────────────────────────────────────────────────────────┐
│ CountFlow · Session ST-…  ● online  ⏳ 2 pending  ↻   ⏸ Pause  ⚡ Fast │
├─────────────────────────────────────────────────────────────────┤
│ 📍 Location  [ scan or type location …………………… ]  [camera]          │
│    Aisle 3 › Shelf B2 · siblings: [B1] [B3]  children: —         │
│                                                                 │
│ 🔎 Product   [ scan or type barcode / SKU ……………… ]  [camera]       │
├─────────────────────────────────────────────────────────────────┤
│  [product image]  Name                          Unit [ carton ▾ ] │
│                   SKU · barcode                                   │
│                   Qty  [ − ][   12   ][ + ]          [ Save ↵ ]   │
│                   ▸ Options: note · evidence · shelf photo         │
├─────────────────────────────────────────────────────────────────┤
│ This shelf: saved (read-only) 14 · pending 2 · draft 1          │
│   Item A · 12 pcs ✓    Item B · 3 cartons ✓    …                │
├─────────────────────────────────────────────────────────────────┤
│  [ Count ]          [ Recounts (if assigned) ]     [ My log ]    │
└─────────────────────────────────────────────────────────────────┘
```

Changes from current: location controls become one control with chips; expected-quantity panel removed; gamification removed; pause and fast mode move to the status bar; shelf photo and options are behind toggles.

### 4.2 Barcode resolution (pseudocode)

```
function resolveScan(code, ctx):
    if not ctx.session.active: return BLOCKED_SESSION
    if ctx.device.not_approved: return BLOCKED_DEVICE

    // Location is resolved only from the location field, never from the item field
    loc = assignedLocations.byCode(code)            // exact, case-insensitive
    if loc is not None: return SET_LOCATION(loc)    // refused if draft is unsaved on another location
    // (item codes are never treated as locations and vice versa)

    if not ctx.location: return REQUIRE_LOCATION    // keep the code in the field; do not lose the scan

    hits = localIndex.byBarcode(code) ∪ localIndex.bySku(code) ∪ localIndex.byUnitBarcode(code)
    if hits is empty and online: hits = serverLookup(code)   // ONE RPC: product + units
    if hits is empty: return NOT_FOUND              // offer manual search; never auto-create
    if |hits| > 1: return AMBIGUOUS                 // stop; never guess

    item = hits[0]
    unit = item.unitMatching(code) ?? item.baseUnit
    if ctx.draft.item == item and ctx.draft.unit == unit: return INCREMENT
    if ctx.draft.item == item and ctx.draft.unit != unit: return UNIT_CHANGE_REQUIRED
    if ctx.draft.item is not None: return DRAFT_UNSAVED    // save or discard explicitly
    return ACTIVATE(item, unit, qty = 1)
```

Rules: scans never silently switch unit or item; unknown codes never create records; ambiguous codes stop the flow.

### 4.3 Session management

- **Pause and resume are already correct** `[CODE]`: device-local, persisted in `counter_state`, and they do not change server session status. Keep this model.
- **Move the controls** to the status bar, so pause, fast mode and sync state are visible at all times.
- **Connection loss:** the current online/offline handlers (lines 993–994) are correct. Add a visible "saved locally, will sync" message that counts pending rows, which the pending badge already does `[CODE]`.
- **Gap:** the product catalog is not cached, so a counter who loses connection cannot look up items. Fix in Phase 2 (§5).

### 4.4 Cart sorting

- **Session log (audit):** keep newest-first, append-only. It is the audit trail.
- **Shelf view (new):** group saved rows by location in the order of `count_locations.sort_order`, then by product name. Show one header per shelf with its own subtotal. The same item on two shelves appears as two rows under two headers.
- **Constraint:** the server returns pages sorted by `counted_at`. A correct global sort needs a server-side RPC, so Phase 1 sorts only the loaded page on the client, and Phase 2 adds the RPC.

### 4.5 Fast mode

States: `IDLE → PRODUCT_ACTIVE → (type qty + Enter) → SAVE_QUEUED → IDLE`.

- After a successful product scan with fast mode on, **focus and select the quantity field**. Today focus stays on the barcode field (line 828). This is the one change that makes "scan → qty → Enter → next" work.
- **Errors:**
  - Not found: stay on the barcode field, clear it, show a toast.
  - Invalid quantity: keep focus on the quantity field.
  - Location code during fast mode: applies only when there is no unsaved draft; otherwise refused with a message (existing behaviour, line 761).
- **Acceptance:** in fast mode, 10 scan/qty/Enter cycles require no pointer input (automated test).

### 4.6 Unit barcode scanning

- **Already implemented** `[CODE]`. Improve the mismatch case.
- **Current:** a carton scan while a single-unit draft is active is rejected with a message (line 792).
- **Proposed:** show a single choice: "Save current line (12 pcs) and start 1 carton?" with two buttons. The user decides; the system never guesses.
- **Unknown unit barcode:** the current "not verified" message (line 815) is correct. Add the product name so the user can confirm the item.

### 4.7 Complexity removal plan

| Element | Action | Rationale | Risk |
|---|---|---|---|
| Gamification summary (83–96) | Remove from count tab; show only "My count: N" in status bar | Off-task; consumes first screen | Low |
| Achievements tab (161–165) | Move to supervisor app | Not counting work | Low |
| Leaderboard (162, 213) | Remove from counter | Shows other counters' data | Low (UI); see Phase 2 for server |
| Tabs (97) | Reduce to Count, Recounts, My log | Five modes is too many | Medium: recount tasks must stay reachable |
| Location select (143) | Remove; chips become the control | Duplicate source of truth | Low |
| Expected quantity copy (143, 746–750) | Remove the copy button; keep read-only expected only if the session flag is set and the supervisor enabled it | Breaks blind counting | Low |
| Fast mode checkbox (152) | Move to status bar as a toggle | Control far from input | Low |
| Pause (154) | Move to status bar | Session control in data panel | Low |
| Shelf-photo block (118–136) | Collapse behind "📷" button, visible only when a location is set | Always visible, rarely used per item | Low |
| Native confirm (256, 744) | Use shared dialog | Consistency | Low |
| Long hints (134, 136–137) | Shorten to one line each | Repetition | Low |

---

## 5. Implementation Plan (phased, each phase ≤ 30 minutes of work)

### Phase 1 — client-only, safe (no database, no RPC)

1. **1a. Remove leaderboard, badges, gamification panel and the 20-second timer** (lines 83–96, 162–163, 501). Test: counter DOM contains no other member's name or rank. Rollback: revert the file.
2. **1b. Remove the "match expected" action** (line 143 button, lines 746–750). Test: no code path writes the expected value into the quantity field.
3. **1c. Fast-mode focus flow** (end of `findProduct`, line 828; quantity keydown, line 993). Test: automated 10-cycle scan/qty/Enter run without pointer input.
4. **1d. Unify dialogs** (lines 256, 744) using the shared dialog layer. Test: `grep window.confirm countflow.html` returns 0.
5. **1e. Single location control** (remove select at line 143; chips are authoritative). Test: location changes from barcode, chips and select all produce one state.
6. **1f. Tabs: five → three** (Count, Recounts, My log). Recount tasks must remain reachable from Count when assigned. Test: assigned recount reachable in two taps or fewer.

### Phase 2 — requires owner approval and staging migration

2a. **Leaderboard restriction.** Either remove other members from `count_get_gamification_snapshot` for counter callers, or move the leaderboard to a supervisor-only RPC. Test: counter RPC response contains only the caller's row. Risk: medium (function change; no table change).
2b. **Shelf-photo visibility** `[MIG]`. Bucket `shelf-images` is public by design. Decision required: keep public and accept the URL-disclosure risk, or switch to private storage with signed reads (the UI already has signed-URL logic for products, line 624). Test if changed: anonymous GET of an object URL returns 400/403. Risk: medium (storage setting; no new bucket).
2c. **Product catalog to IndexedDB.** Delta sync RPC returning products changed since a cursor, stored by `barcode`, `sku` and unit barcode, with lookups local-first and server fallback. Test: airplane mode scan returns cached items. Risk: high (new RPC, sync volume at 90,000 items). Requires verifying `count_products.updated_at` exists (`[UNKNOWN]`).
2d. **One lookup RPC** returning product and units, replacing three sequential queries (lines 799–811). Test: one round-trip per unknown scan. Risk: medium.

### Phase 3 — hardware and polish

3a. **Camera fallback** for browsers without `BarcodeDetector`, lazy-loaded, only after measuring how many counters need it.
3b. **Shelf view grouping** (§4.4), client-side first, server sort after 2a/2d.
4. **Scale or weight entry:** no evidence in the brief or the catalog that a SKU needs weight entry. Do not build until a SKU requires it (`[UNKNOWN]`).

**Safe vs risky:** Phase 1 is client-only and testable with the existing Playwright mock suite. Phase 2 changes server behaviour and storage visibility and needs staging validation, ACL guard runs, and a rollback migration.

---

## 6. Database Requirements

- **Phase 1: no schema change.** `[CODE]`
- **Phase 2 may need:** one function change (2a), a storage visibility setting (2b, not a new bucket), one new RPC (2c), one function (2d). A timestamp column for 2c only if `count_products.updated_at` is missing; that is a schema change and needs architect review (Constitution §10.6).
- **Read-only verification (for the owner to run on `rawaea-staging`):**

```sql
-- 1. Shelf bucket visibility (expected: public = true, per migration)
select id, public, file_size_limit from storage.buckets where id = 'shelf-images';

-- 2. Does count_products have an update timestamp? (needed for 2c)
select column_name from information_schema.columns
where table_schema = 'public' and table_name = 'count_products'
  and column_name in ('updated_at', 'created_at');

-- 3. Is the barcode index live? (migration 20261130202005)
select indexname from pg_indexes
where schemaname = 'public' and tablename = 'count_products'
  and indexname like '%barcode%';

-- 4. How many sessions show expected quantity? (drives the blind-count risk)
select show_expected_quantity, count(*) from count_sessions group by 1;

-- 5. Does the idempotency constraint exist live?
select conname from pg_constraint
where conrelid = 'public.count_entries'::regclass and contype = 'u';
```

Note: query 4 assumes the column `show_expected_quantity` exists on `count_sessions`; the counter reads it from the session row (line 720), so it is expected but `[UNKNOWN]` until run.

---

## 7. Risks and Recommendations

| # | Risk | Severity | Recommendation |
|---|---|---|---|
| R1 | Counters see other counters' names and points | High (data exposure) | Phase 1a immediately; Phase 2a on approval |
| R2 | Expected quantity can be copied into the count | High (count integrity) | Phase 1b immediately; decide default blind-count policy (D2) |
| R3 | Shelf photos publicly readable by URL | High if sensitive content appears | Decision D3; the UI already warns (line 134) |
| R4 | No offline product lookup | High for remote warehouses | Phase 2c after cost estimate |
| R5 | Three background timers per device | Medium (server load at hundreds of counters) | Remove the 20 s gamification timer (1a); measure request rate per device before further changes |
| R6 | Camera depends on `BarcodeDetector` | Medium (iOS and many browsers) | Phase 3a after measuring demand; the external-scanner path already works (Enter key, line 993) |
| R7 | Photo saves bypass the offline queue | Medium | Route photo metadata through the queue, or disable photo capture offline with a clear message |
| R8 | **Governance:** a local branch `ui/cf-sidebar-dashboard-dialogs` and unpushed local commits from earlier sessions exist in a scratch clone | Governance breach (Constitution §3: single branch `main`, one commit per push) | Owner decision D5 |
| R9 | CI for the COUNTER-UPGRADE Phase 2 is recorded as pending | Unknown runtime status | Run CI on the current `main` before Phase 1 changes |
| R10 | POS copied without review (stock cap, full-scan lookup, unescaped HTML) | Medium | Use §3.2 as the checklist |

---

## 8. Summary

- The counter is further along than the brief assumes. Re-base the scope on `main` before redesigning.
- Fix data exposure and blind counting first (Phase 1a and 1b). Both are client-side and low risk.
- The biggest speed gain is the offline product index (Phase 2c). It needs cost and volume estimates before approval.
- Reduce the screen to one scan path, three modes, and no gamification on the count screen.
- Four owner decisions are needed before Phase 2 (see the last section).

---

## توصيات المرحلة التالية وتسليم الاستمرارية

**المراحل المكتملة في هذه الاستشارة:**
- قراءة `countflow.html` كاملاً، وقراءة `pos.html` قراءة هيكلية كاملة مع المسارات الحرجة، وقراءة `CONSTITUTION.md` كاملاً.
- قراءة `CURRENT_STATE.md` جزئياً: الرأس (LVE-828)، والإدخالات المتعلقة بالعدّاد، وقسم COUNTER-UPGRADE Phase 2/3 كاملاً.
- التحقق من الترحيلات: فهرس الباركود، وGIN على `units`، وسياسة مخزن صور الرف (`public = true`)، وسياسة مخزن الدليل (خاص)، وتعريف لوحة الصدارة.

**المراحل التي لم تبدأ:**
- Phase 1 (البنود 1a–1f)، وPhase 2 (2a–2d)، وPhase 3 (3a–3b، و4 مؤجل).
- قراءة 4,000+ سطر من `CURRENT_STATE.md` سطراً بسطر.
- التحقق الحي من قاعدة `rawaea-staging` (غير متاح من هذه البيئة).

**آخر commit تمت قراءته:** `55f45e0` على الفرع `main` (قراءة فقط).
**الفرع:** `main`. لم يُنشأ أي فرع في هذه الاستشارة.
**نتيجة CI لـ `55f45e0`:** UNKNOWN. آخر نتيجة مسجّلة في ملف الحالة: Run #709 لـ `01f65fa` بنجاح، وCI مرحلة COUNTER-UPGRADE Phase 2 مسجّل بحالة "pending".

**الملفات المتغيرة:** لا يوجد تغيير في المستودع. المخرج الوحيد هو هذا التقرير خارج المستودع.
**البيانات والمخلفات المفتوحة:** لم يُنشأ أي سجل في Supabase. مخلفات محلية خارج هذه الاستشارة: فرع `ui/cf-sidebar-dashboard-dialogs` وعدة commits غير مدفوعة في نسخة محلية منفصلة (R8). يلزم قرار المالك قبل أي دفع.
**القيود التي منعت الإغلاق:** لا يوجد رمز GitHub في البيئة، ولا وصول إلى قاعدة `rawaea-staging` من البيئة، ولا يمكن تشغيل CI من هنا.

**ابدأ من هنا:**
1. اقرأ أعلى `CURRENT_STATE.md` (LVE-828) وقسم `LVE-2026-12-03-COUNTER-UPGRADE` (نحو السطر 4192).
2. اجلب HEAD الحالي لـ `main` وتحقق هل نجح CI لمرحلة Phase 2.
3. نفّذ Phase 1 بنداً بنداً مع اختبار لكل بند. لا تعد تنفيذ Phase 2 الموثّق في ملف الحالة.
4. قبل أي تغيير في قاعدة البيانات، شغّل استعلامات القسم 6 للقراءة فقط.

**قرارات مطلوبة من المالك:**
- **D1:** مكان لوحة الصدارة. هل تُنقل إلى تطبيق المشرف، أم تُحذف من العدّاد نهائياً؟
- **D2:** سياسة الجرد الأعمى. هل يكون الرصيد المتوقع مخفياً افتراضياً لكل الجلسات؟
- **D3:** صور الرف. هل تبقى عامة مع قبول خطر الكشف، أم تُنقل إلى تخزين خاص بروابط موقعة؟
- **D4:** فهرس المنتجات المحلي (Phase 2c). هل يُعتمد التصميم بعد تقدير الحجم وتكلفة المزامنة؟
- **D5:** الفرع المحلي والـ commits غير المدفوعة. هل تُحذف، أم تُدمج في commit واحد على `main` بعد الموافقة؟

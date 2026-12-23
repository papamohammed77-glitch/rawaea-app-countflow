# OPERATIONS CODE — POST-G5 / G6

**Repository:** `papamohammed77-glitch/rawaea-app-countflow`  
**Source branch:** `main`  
**Source Admin blob before this documentation pack:** `e310c8d9dd915ab764555ce1c0f18d38ebb7ca16`  
**Post-recovery Admin source blob:** `0e10607e11d99233553f2dc0b8958bd58b9f1beb`  
**Inventory report:** `Reports/admin_sections11/OPERATIONS_INVENTORY_POST_G5.md`

## Files (23 source extracts + this index = 24 files)

### HTML
1. `code_01a_operations_html.md` — Create modal, Operations register, details modal entry; `countflow-admin.html` lines 811–990.
2. `code_01b_operations_html.md` — Edit and Preview sections; lines 991–1051.
3. `code_01c_operations_navigation_html.md` — Operations navigation; line 468.

### JavaScript
4. `code_02a_operations_js.md` — Project-role navigation; lines 1163–1180.
5. `code_02b_operations_js.md` — Operations-specific state extension; lines 1192–1208.
6. `code_02c_operations_js.md` — Project loader/session projection used by Operations and Edit; lines 1346–1368.
7. `code_02d_operations_js.md` — Workflow, reconciliation, recount, alert and device-queue actions; lines 2671–2837.
8. `code_02e_operations_js.md` — Global Operations data loader; lines 2838–2965.
9. `code_02f_operations_js.md` — Register rendering, filters, pagination and realtime; lines 3284–3398.
10. `code_02g_operations_js.md` — Details, team aggregation and member KPI modal; lines 3475–3658.
11. `code_02h_operations_js.md` — Import/export/reconciliation tools; lines 3659–3834.
12. `code_02i_operations_js.md` — Preview scanner and live results; lines 3835–4010.
13. `code_02j_operations_js.md` — Preview rendering, completion and Excel flow; lines 4011–4103.
14. `code_02k_operations_js.md` — Edit hydration and smart pickers; lines 4104–4280.
15. `code_02l_operations_js.md` — Edit save/delete flow; lines 4281–4387.
16. `code_02m_operations_js.md` — Create options/modal and launch actions; lines 6320–6428.
17. `code_02n_operations_js.md` — Filters, detail, KPI and Preview event bindings; lines 6435–6505.
18. `code_02o_operations_js.md` — Create validation and RPC submit; lines 6539–6582.

### CSS and deployed Edge Function
19. `code_03a_operations_css.md` — Operations table/summary styling; CSS lines 265–315.
20. `code_03b_operations_css.md` — detail/workflow/operation styling; lines 368–407.
21. `code_03c_operations_css.md` — Preview duplicate/location badge styling; lines 410–426.
22. `code_03d_operations_css.md` — shared font declaration; line 38.
23. `code_04_operations_edge_actions.md` — deployed `counting-export-session` excerpts at source lines 310–375 and 594–640.

## Extraction boundaries
- The source snippets retain the original source line number on every copied line.
- The monolithic `const state={...}` declaration is intentionally **not** isolated here: it mixes state from Admin tabs unrelated to Operations. The Operations-specific `Object.assign(state,{...})` extension is included in file 02b.
- These are source excerpts, not independently executable modules. Read the adjacent inventory report for role gates, data dependencies, RPC call sites, and known gaps.

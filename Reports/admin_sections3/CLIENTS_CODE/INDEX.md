# CLIENTS_CODE — INDEX

**Base:** `main` at `c5aa96bb19aa6e003a182f0cb8f3d314edf43cad`  
**Admin source blob:** `5d8a574127e323e63b8f761ab913a95459606563`  
**Shared Edge Function blob:** `6c1a23961d1263fc5b49e19ecb306c41ebadfb06`  
**All excerpts are verbatim.** The source itself was not modified.

| File | Source line ranges | Purpose |
|---|---:|---|
| `code_01_clients_html.md` | Admin 368; 428-452 | Owner-only Clients navigation item; tab shell, KPI summary, filters, list host and pagination host. |
| `code_02a_clients_js.md` | Admin 4321-4459; 5666 | `loadClients`, summary queries, search/filter, dynamic 9-column renderer, sorting, pagination, row actions, tab activation. |
| `code_02b_clients_js.md` | Admin 4460-4658 | Client-code generator/conflict detection; workspace and branch/location manager; add/rename and location-summary flow. |
| `code_02c_clients_js.md` | Admin 4659-4804 | Client add/edit modal and save; manager list/form; create/link/edit/status/password actions; event binding. |
| `code_02d_clients_edge_actions.md` | Edge 94-124; 178-218; 239-322 | Shared authenticated Edge Function: owner binding, client member password reset, create/link client admin and audit. |
| `code_03_clients_css.md` | Admin 151-192; 328-331 | Dedicated client summary/directory/table/modal/responsive/location styles; shared style dependencies listed separately. |

**Count:** 6 source-code excerpt files + this index = **7 files** in `CLIENTS_CODE/`. Each excerpt block is under 250 source lines. The shared Edge Function is TypeScript and is included only to document the server-side action contract invoked by Clients.

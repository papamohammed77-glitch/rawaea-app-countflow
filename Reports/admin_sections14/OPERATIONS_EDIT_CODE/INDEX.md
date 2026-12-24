# INDEX — Operations Edit code split (post-G8)

Source: countflow-admin.html on main; verified blob 767e5b69f75d6a2f4b6b21cb1759f7dd33bdda2f; 6,539 lines.
Database source: Supabase rawaea-staging (hfzznsiprnwkpayskzhu); pg_proc SELECT only.
Source excerpts are verbatim and retain original line ranges. Each code excerpt is no more than 200 original source lines.

| File | Original source lines | Purpose |
|---|---:|---|
| code_01_edit_html.md | 864; 869–943 | KPI modal and complete Edit tab HTML |
| code_02a_edit_js.md | 1026; 1117–1126; 1168; 1192–1208; 1433–1458; 2540–2548; 6146–6161 | State, Owner authority, project permissions, eligibility, bootstrap |
| code_02b_edit_js.md | 2569–2595; 2642–2718 | Workflow loading and render |
| code_02c_edit_js.md | 2719–2808 | Workflow action handlers |
| code_02d_edit_js.md | 3457–3550 | Unified roster, operation metrics and member KPIs |
| code_02e_edit_js.md | 3551–3650 | Import history, parsing and preview |
| code_02f_edit_js.md | 3651–3743 | Import commit/stream, export and reconciliation |
| code_02g_edit_js.md | 3930–3940; 6359–6376; 6396–6398 | Edit preview and UI event bindings |
| code_02h_edit_js.md | 3980–4002; 4009–4018; 4020–4111 | Mode, locks, assignment actions |
| code_02i_edit_js.md | 4112–4228 | openOperationEdit |
| code_02j_edit_js.md | 4229–4312 | saveOperationEdit and deleteOperationEdit |
| code_03_edit_css.md | 70; 259–296; 368–372; 411–425 | Edit layout, progress, picker styles |
| code_04a_edit_rpcs.md | pg_proc | count_update_operation_v1 |
| code_04b_edit_rpcs.md | pg_proc | count_update_operation_settings_v1 |
| code_04c_edit_rpcs.md | pg_proc | count_set_session_supervisor and count_delete_operation_v1 |
| code_04d_edit_rpcs.md | pg_proc | Direct counter assignment and team link/unlink |
| code_04e_edit_rpcs.md | pg_proc | count_rotate_session_member |
| code_04f_edit_rpcs.md | pg_proc | Internal team-assignment implementation |
| INDEX.md | — | This index and provenance |

Notes:
- operationTeamKpiModal is at HTML line 864 outside tab-operation-edit; included because the Edit page opens it.
- Assignment picker CSS is shared with other Admin panels but used by Edit.
- The public team-assign RPC is a wrapper; its private implementation is included because it performs the assignment.

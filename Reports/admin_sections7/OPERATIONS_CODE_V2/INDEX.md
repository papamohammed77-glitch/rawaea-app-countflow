# OPERATIONS_CODE_V2 — INDEX

| File | Source line range(s) | Purpose |
|---|---|---|
| code_01_operations_html.md | countflow-admin.html:724–856 | Current Admin create form, Operations tab shell, list, detail modal, per-operation logs, team KPI modal and Owner global ledger/variance panel. |
| code_01b_other_apps_log_html.md | countflow.html:311–355 | Counter personal سجلي/completed surfaces and navigation; distinguishes personal history from Admin-wide logs. |
| code_01c_supervisor_operations_html.md | Countflow-supervisor.html:43–65 | Supervisor operations subarea shell; separate app and data scope. |
| code_01d_control_reconciliation_html.md | countflow-control.html:70–80 | Control read-only reconciliation shell and variance table headings. |
| code_02a_operations_js_snapshot_and_progress.md | countflow-admin.html:2680–2825 | Global session/team/assignment reads and count_operation_overview loading used by list progress. |
| code_02b_operations_js_register.md | countflow-admin.html:3126–3207 | KPI computation, filters, client-side sorting, 50-row pagination, columns and row-click handler. |
| code_02c_operations_js_detail_and_team.md | countflow-admin.html:3323–3474 | Opening detail modal; role/status control visibility; team/supervisor/member management. |
| code_02d_operations_js_metrics_and_entry_ledger.md | countflow-admin.html:3474–3583 | Session KPIs, latest ten count events and paginated per-operation count-entry ledger. |
| code_02e_operations_js_import_history.md | countflow-admin.html:3577–3737 | Existing import history, detail/resume paths and import workflow. |
| code_02f_operations_js_exports_and_print_preview.md | countflow-admin.html:3738–3790 | Edge export invocation, reconciliation display and current popup print preview. |
| code_02g_operations_js_lifecycle_and_workflow.md | countflow-admin.html:2411–2465; 2513–2623 | Workflow permissions, reconciliation/device queue controls and session lifecycle action calls. |
| code_02h_operations_js_owner_global_ledger.md | countflow-admin.html:3790–3920 | Owner-only platform-wide count-entry ledger, edit/delete handling and location-level heatmap. |
| code_02i_operations_js_create_and_event_bindings.md | countflow-admin.html:5690–5761; 5777–5815; 5855–5903 | Create modal options, open/close bindings, filters and task-create RPC. |
| code_02j_supervisor_variance_sources.md | Countflow-supervisor.html:560–575; 687–832; 866–919 | Supervisor unknown-entry visibility, heatmap and product/location variance drill-down with image evidence. |
| code_02k_control_reconciliation_sources.md | countflow-control.html:210–270 | Control read-only reconciliation run and item/location variance table. |
| code_02l_counter_my_log_view_sources.md | countflow.html:2330–2458 | Counter personal history view model, product/location/image hydration and rendering. |
| code_02m_counter_my_log_actions_sources.md | countflow.html:2459–2587 | Counter personal log loading, correction actions and detail modal. |
| code_03_operations_css.md | countflow-admin.html:265–288; 327–344; 346–365 | Operations register/detail/create styling and Owner ledger/variance styling. |
| code_04_operations_edge_actions.md | functions/counting-export-session/index.ts:260–455; 456–555; 559–733; 734–835 | Owner-authorized full and client-balance export paths, validation, workbook content and storage delivery. |

All excerpts are verbatim from main at repository HEAD b74518276e9aa2b81ab5c5114fa04254599e2a15. Each fenced source block is no more than 200 lines. Where excerpts come from another app, the source file is stated explicitly.

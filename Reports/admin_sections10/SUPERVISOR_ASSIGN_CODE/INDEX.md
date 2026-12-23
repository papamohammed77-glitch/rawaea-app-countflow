# SUPERVISOR_ASSIGN_CODE

- Source branch: `main`.
- Source base commit: `dcb36cd05cdb75900a64e179b84a7f63fc231ec7`.
- Database source: `rawaea-staging` / `hfzznsiprnwkpayskzhu`.
- All SQL code bodies are verbatim `pg_get_functiondef(oid)` output.
- No database schema, RPC, or RLS change was made.

| File | Lines | Purpose |
|---|---:|---|
| `code_01_admin_edit_assignment.md` | 185 | Verbatim code |
| `code_02_supervisor_team_modal.md` | 106 | Verbatim code |
| `code_03_assignment_rpcs.md` | 196 | Verbatim code |
| `code_03b_mission_team_rpcs.md` | 131 | Verbatim code |
| `code_03c_team_assignment_impl.md` | 191 | Verbatim code |
| `code_03d_mission_team_add_impl.md` | 134 | Verbatim code |
| `code_03e_mission_team_remove_impl.md` | 88 | Verbatim code |
| `code_03f_rotation_rpc.md` | 186 | Verbatim code |
| `code_03g_supervisor_visibility_helpers.md` | 121 | Verbatim code |
| `code_03h_counter_assignment_access_helpers.md` | 94 | Verbatim code |

## Source hashes
- `countflow-admin.html`: `fb267cf8fef491a319b9d306c3d97a9cb061aa5e`
- `Countflow-supervisor.html`: `d976ec44bc4922e93eba769338e54e81ca498a64`
- `countflow.html`: `e490827c7354d8000623c76574ac1c47238a0ce2`

All source-dump files are at most 200 lines.


## G5 Follow-up — current Admin settings/team-access source

- Follow-up commit: `96b76de4c79621403896d7e18e1ed888d669bf85`.
- Current Admin source blob after the follow-up: `83a9ca3a3e88253860b12611e46d48d1ef5e1e90`.
- `code_04_admin_settings_and_team_access_followup.md`: verbatim excerpts from the current Admin source (under 200 lines); includes advanced-setting projections, operations-register team action, detail expansion, and Edit hydration.
- Follow-up report: `Reports/TASK_G5_FOLLOWUP_EDIT_SETTINGS_TEAM_ACCESS_REPORT.md`.
- The original `code_01`–`code_03h` files remain the historical G5 source/DB snapshot; use `code_04` for the follow-up UI path.


## G5 Edit — explicit Supervisor and counter-team management

- Code commits: `8b965c961982ca536adfce9bb9baa6ca6b823b23`, `8e9fb74c3f060073cdcc575e049ca97380389e62`, `1d8c563767fc30cb2cffe9fde78e621d5452de7a`.
- Current Admin source blob: `70592469dda9609acaf762192484ab935ea0f8fe`.
- `code_05_admin_edit_team_manager_ui.md`: verbatim Edit form and team roster renderer.
- `code_06_admin_edit_team_manager_workflow.md`: verbatim load/save path and assignment state separation.
- Report: `Reports/TASK_G5_EDIT_TEAM_MANAGER_FIX_REPORT.md`.


## G5 — Smart operation assignment pickers and manager permissions

- Code commits: `cc008470ccabd9d3ab94b497c8427c9403da6e0b`, `450630af143bc4371d6c32b01e25931740967d77`, `4300ad94eec54ee92385fe7a717692f180002b1e`.
- Report: `Reports/TASK_G5_SMART_ASSIGNMENT_PICKERS_REPORT.md`.
- Admin Edit now has smart search for Supervisor, counter teams and direct counters, plus selected chips.
- Authorized project Admins get assignment-only mode; Owner-only update/settings RPCs remain Owner-only.

# TEAM NOW CODE — INDEX

Source: countflow-admin.html on main, blob SHA 89ee1795a06ac71f844d678496acec3deccb788c.
Extraction method: exact source lines, with 1-based original line numbers. No source code was edited.

| File | Original source ranges | Purpose |
|---|---:|---|
| code_01_team_now_html.md | 421-424 | Team Now summary container, text nodes, and details trigger. |
| code_02a_team_now_js.md | 2543-2668; 2696-2810 | Shared loader, data sources, eligibility, assignment classification, person-level counts. |
| code_02b_team_now_js.md | 2812-2914 | Overview rendering and Team Now click/open wiring. |
| code_03_team_now_css.md | 92-97; 123 | Team line styling and mobile alignment. Line 97 and line 123 include shared selectors/rules. |
| code_04_modal_html.md | 425-430 | Details modal markup. |
| code_05_modal_js.md | 2593-2601; 2903-2909; 2915-2976; 2978; 5598-5607 | RPC call site, open handler, modal reads/mapping/rendering, helper, close/backdrop/Escape. |
| code_06_modal_css.md | 98-109 | Dialog sizing/scrolling, table width, and table state styles. |

## Split note
The Team Now JavaScript block spans more than 300 source lines when loader/model/renderer sections are combined. It is therefore split into code_02a and code_02b. Each output file remains below 300 extracted source lines.

## Search results
- `فريقك الآن`: NOT FOUND as a literal string in countflow-admin.html. The relevant block was positively identified by IDs `overviewTeamLine`, `overviewTeamText`, and `overviewTeamDetails` at lines 421-424.
- `تفصيل الفريق والمهام`: FOUND at line 423; modal element found at lines 425-430.
- `المؤهلون`: FOUND in the modal renderer at lines 2967 and 2975.
- `count_project_member_directory_v2`: FOUND at line 2596.

## Notes
- The modal renderer uses model helpers extracted in code_02a; code_05 includes the modal's own source and duplicates the RPC-loader excerpt to make its data dependency explicit.
- Generic/shared styles such as `.dialog-backdrop`, `.dialog-card`, `.headrow`, `.hint`, `.tablewrap`, `.cf-overview-empty`, and `.cf-role-stat-grid` are not duplicated as modal-exclusive CSS.
- A pre-existing one-byte file `Reports/admin_sections2/test` was present in the parent folder at the reviewed HEAD; it was not opened, altered, or deleted.

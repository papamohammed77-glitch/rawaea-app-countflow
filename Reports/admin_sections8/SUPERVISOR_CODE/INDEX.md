# SUPERVISOR_CODE — الفهرس

- Repository: `papamohammed77-glitch/rawaea-app-countflow`
- Branch: `main`
- Main HEAD at capture: `c803030c70e6121c56cc241e197cfcd04520a1a1`
- Supervisor source blob SHA: `cd30eb1a859f84160f019fd15957e188b731aa3a`
- Source lines: 1109.
- المقتطفات حرفية؛ كل جزء JavaScript لا يتجاوز 200 سطر. CSS مضمن في HTML ولا يوجد ملف CSS مستقل.

| File | Source lines | Purpose |
|---|---:|---|
| `code_01_supervisor_html.md` | 1–91 | HTML shell, bootstrap, inline CSS, login, tabs, modals |
| `code_02a_supervisor_js_0092-0260.md` | 92–260 | bootstrap, auth, memberships, projects, tab loading |
| `code_02b_supervisor_js_0261-0430.md` | 261–430 | members, locations, assignment, rotation, sessions |
| `code_02c_supervisor_js_0431-0600.md` | 431–600 | entry details, pagination, shelf and pending intake |
| `code_02d_supervisor_js_0601-0770.md` | 601–770 | live activity, KPIs, heatmap, paged readers |
| `code_02e_supervisor_js_0771-0940.md` | 771–940 | product/location variance, images, alerts, presence |
| `code_02f_supervisor_js_0941-1109.md` | 941–1109 | refresh, broadcasts, Realtime, event wiring |
| `code_03_supervisor_css.md` | 26–33 | exact inline CSS |
| `code_04_supervisor_edge_actions.md` | NOT FOUND | Edge invocation search result |
| `INDEX.md` | this file | source manifest |

## Runtime dependencies inspected (not copied as Supervisor source)
- `countflow-core.js`: 1 lines; SHA `d1663b244b85d0097096f20c73e2fbdf90a3c9f7`. Supabase client, Service Worker registration, Realtime/connectivity/install helpers. Supervisor uses install helper and wires own Realtime channels.
- `countflow-sw.js`: 1 lines; SHA `94eabf016b45e06f4847447711391cda21b87c4f`. Static shell/assets only; Supabase Auth/REST/Storage/Edge are network-only.
- `countflow-supervisor.webmanifest`: SHA `c54e1ce2be0d70d7d8414a8a8114efc7139015e7`; RTL standalone PWA metadata.

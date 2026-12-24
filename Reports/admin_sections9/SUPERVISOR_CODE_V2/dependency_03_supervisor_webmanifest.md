# Supervisor Web Manifest dependency

Source range: countflow-supervisor.webmanifest lines 1–21 (verbatim).

~~~json
{
  "id": "./Countflow-supervisor.html",
  "name": "CountFlow — مشرف الجرد",
  "short_name": "مشرف الجرد",
  "description": "تطبيق مشرف الجرد لمتابعة عمليات اليوم والفريق ومؤشرات الأداء.",
  "lang": "ar",
  "dir": "rtl",
  "start_url": "./Countflow-supervisor.html",
  "scope": "./",
  "display": "standalone",
  "display_override": ["standalone", "minimal-ui"],
  "orientation": "any",
  "background_color": "#f3f6f8",
  "theme_color": "#102b3f",
  "icons": [
    {"src": "./countflow-counter-192.png", "sizes": "192x192", "type": "image/png", "purpose": "any"},
    {"src": "./countflow-counter-512.png", "sizes": "512x512", "type": "image/png", "purpose": "any maskable"},
    {"src": "./countflow-counter-180.png", "sizes": "180x180", "type": "image/png", "purpose": "any"}
  ]
}

~~~

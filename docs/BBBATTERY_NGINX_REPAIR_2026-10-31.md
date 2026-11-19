# BBBattery Nginx repair — 2026-10-31

- Updated `/etc/nginx/sites-available/bbbattery-ai-backoffice.appsystemyou.com`: upstream `http://127.0.0.1:3041` → `http://192.168.1.7:3041`.
- Server backup: `/etc/nginx/sites-available/bbbattery-ai-backoffice.appsystemyou.com.bak-20261031-120753`.
- `nginx -t` passed; Nginx reloaded successfully. Existing TLS protocol warnings remain.
- Public HTTPS verified from the deployment server and local computer: root redirects to `/search`, which returns 200. Five referenced JS/CSS assets return 200.
- Apichart Farm frontend health check in the configured runner file `config/deployments.json` already uses `https://apichartfarm.appsystemyou.com/`; no edit needed. Public HTTPS follows redirect to login and returns 200; five referenced JS/CSS assets return 200.
- Local runner health endpoint on port 7010 was unavailable during verification. No external monitor configuration was identified or changed.
- No application image or database changes. Authenticated workflows and the historical Node heap exhaustion were not investigated.

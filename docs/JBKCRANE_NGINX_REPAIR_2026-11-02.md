# JBK Crane Nginx repair — 2026-11-02

- Symptom: public HTTPS connected but returned no HTTP response before the 15-second timeout.
- Confirmed `http://127.0.0.1:3045/` timed out on the manager; `http://192.168.1.7:3045/` returned 307. Swarm frontend service reported 1/1 replicas on DockerSwarmWorker1-NEW.
- Changed only frontend upstream in `/etc/nginx/sites-available/crane-service.appsystemyou.com`: `127.0.0.1:3045` → `192.168.1.7:3045`.
- Server backup: `/etc/nginx/sites-available/crane-service.appsystemyou.com.bak-20261102-jbkcrane`.
- `nginx -t` passed; Nginx reload succeeded. Existing protocol-options warnings remain.
- Public verification: `/` returns 307 to `/login`; following redirects returns HTTP 200 in 0.197 seconds.
- No image or database changes. Login and authenticated workflows were not tested. The proxy depends on node address 192.168.1.7; revisit if node placement or addressing changes. The underlying Swarm localhost routing issue was not repaired.

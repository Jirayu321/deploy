# Intouch UAT Nginx repair — 2026-11-06

Public HTTPS completed TCP/TLS but returned no response within 18 seconds. Frontend task was Running on DockerSwarmWorker1-NEW. From the manager, port 3022 timed out via 127.0.0.1 and 192.168.1.9, while 192.168.1.7 returned HTTP 307 in 0.061 seconds. This isolates the observed failure to the manager's published-port path; the underlying ingress defect was not fully traced.

Changed exactly one proxy_pass in the intouch-uat.appsystemyou.com server block of /etc/nginx/sites-available/intouch.appsystemyou.com: http://127.0.0.1:3022 -> http://192.168.1.7:3022.

Server backup: /etc/nginx/sites-available/intouch.appsystemyou.com.bak-20261106205443-intouch-uat (server timestamp).

nginx -t passed with existing protocol-options warnings; systemctl reload nginx succeeded. The immediate server-side request still timed out during reload, but subsequent external verification followed the redirect to /auth and returned HTTP 200 in 0.761 seconds.

No application deployment, service restart, database changes, or image changes were performed. This is a routing workaround tied to worker address 192.168.1.7; reassess if that node becomes unavailable. Authenticated workflows were not tested. Restore the backed-up config and validate/reload Nginx only after the localhost ingress path is healthy.

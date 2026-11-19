# Apichart Farm URL change — 2026-10-29

- New URL: https://apichartfarm.appsystemyou.com
- Added Nginx hostname forwarding to existing frontend at 192.168.1.7:3194.
- Issued dedicated Let's Encrypt certificate; automatic renewal configured.
- Updated frontend build URLs and health check in config/deployments.json and company runbooks.
- Verified HTTPS /login = 200; /api/version SHA e253e0d1556ab28580a77fc1b37f63bcd821e62f; anonymous /api/product-options = 401.
- Existing application image unchanged. Source search found no browser usage of NEXT_PUBLIC_API_URL or NEXT_PUBLIC_SITE_URL; Flash Express route prefers KINGNUT_BACKEND_URL, which is unchanged.
- Old hostname did not resolve from the server during verification; no redirect claimed.
- Authenticated login and third-party OAuth were not tested.

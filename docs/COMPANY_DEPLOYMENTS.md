> ขั้นตอนล่าสุดสำหรับ frontend ทั้งสามบริษัท ณ 2026-10-15: [COMPANY_FRONTEND_DEPLOY_RUNBOOK.md](COMPANY_FRONTEND_DEPLOY_RUNBOOK.md) — ใช้ standalone image และ branch ถูก push แล้ว ส่วนสถานะวันที่ 14 ด้านล่างเป็นประวัติ

# Company deployments

The three company deployments use OwnLy's Swarm layout, database connection, storage bucket, and operational defaults. Each has its own frontend, backend, Redis, JWT secrets, POS key, notification secret, domain, and company-bound database session.

| Company | Company ID | Backoffice | API | Web/API ports |
|---|---|---|---|---|
| Aero B | 2 | https://aerob.appsystemyou.com | https://api-aerob.appsystemyou.com | 3192 / 8592 |
| Option | 3 | https://option-bangsaen.appsystemyou.com | https://api-option-bangsaen.appsystemyou.com | 3193 / 8593 |
| U Apichart Farm | 4 | https://apichartfarm.appsystemyou.com | https://api-u-apichart-farm.appsystemyou.com | 3194 / 8594 |

## Runtime configuration

Server environment files: `/home/deploy/deploy/env/<company>-frontend-prod.env` and `<company>-backend-prod.env`. Original values are backed up alongside them with `.before-ownly-reference-<UTC timestamp>` suffixes. Files are root-owned, group `deploy`, mode `640`, allowing the configured deploy user to read them.

Database: `99OwnLy_2026`. The company sources bind each physical SQL connection to `ownly_company_2`, `ownly_company_3`, or `ownly_company_4` using `EXECUTE AS USER ... WITH NO REVERT`. Row-level security covers 74 company-keyed tables. The deployment company is compiled into the source and checked against `TENANT_COMP_ID`. API headers, frontend login and tokens reject mismatched company IDs. Existing OwnLy connections retain their original visibility. This restricts access from the new company services; it is not bidirectional isolation because the legacy OwnLy SQL principal remains unrestricted.

The company RLS migration was tested inside a rollback transaction before application. It verifies cross-company reads/writes are blocked and that the original database principal retains its visibility. The migration source is retained in each frontend checkout at `scripts/company-rls.mjs`.

Storage uses the existing OwnLy bucket and credentials; it is shared storage, not a separate bucket access boundary. Application database records are company scoped.

Payment, SMS and shipping credentials remain separately configurable. Google login now uses each company's own Firebase web OAuth client ID. Apple client IDs match the company bundle IDs. On 2026-10-14, with explicit user approval, independent Firebase Admin SDK keys were generated for all three projects and installed as versioned Docker secrets at `/run/secrets/firebase-admin.json`. Stack definitions and server environment files persist the corresponding project IDs and secret mounts. No Admin SDK key is bundled in a mobile application or committed to Git.

All three `/notify/status` endpoints report Firebase and order-status notification configuration ready. Each project passed an OAuth token exchange and FCM HTTP v1 `validate_only` request with HTTP 200; no notification was delivered by this validation. Results are in `data/company-fcm-verification.json`. Actual device receipt still requires a device integration test. APNs setup for iOS remains incomplete; see the mobile release notes.

## Source and repeat deployment

The six isolated source checkouts are under `data/repos/<deployment-id>`. They contain the OwnLy committed base plus the prepared company-binding changes, without unrelated unfinished feature edits from the working directories. Each checkout has its own company branch and local commit. Branches have not been pushed to GitHub.

Deployment configuration uses these explicit `localPath` values and `pullBeforeBuild: false`; future manual deploys build those checkouts. Keep these directories until their company branches are pushed and the configuration is deliberately switched to remote pulls. The original OwnLy working directories and branches are preserved.

Images and source commits are recorded in `data/company-images.json`; deployed image records are in `data/company-deployed.json`. Build logs are in `data/company-build-logs/`. Stack definitions are in `config/stacks/`.

Nginx configuration `/etc/nginx/sites-enabled/ownly-company-split.conf` already forwards each hostname to its assigned Swarm port with TLS. It returns the pending-deployment message only when an upstream fails. OwnLy's existing routes and services are unchanged.

## Verification on 2026-10-14

All six entries are enabled. All frontend login pages returned HTTP 200, unauthenticated roots redirected to login (307), banner database reads returned 200, and invalid logins returned 401. API readiness and company homepage reads returned 200; mismatched company headers returned 403. OwnLy login and backend readiness remained 200. Frontend version stamps matched the recorded image source commits. These are deployment smoke checks, not a full checkout/payment test. Detailed results: `data/company-verification.json`.

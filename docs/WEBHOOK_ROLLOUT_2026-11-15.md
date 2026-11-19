# Webhook migration — 2026-11-15

Dashboard: https://console.appsystemyou.com/deploy/

Branch audit: GitHub branch heads, workflow definitions and latest successful runs, and live Swarm service images. Existence alone does not prove a branch is the intended deployment source.

NGN frontend/backend are the first live test pair. Their migration is not complete because image push is blocked by registry permission. Remaining entries are staged; their old Actions remain enabled until their own configuration and deployment checks pass.

Known corrections and holds:

- FoodOrder UAT: `promote`, not `main-uat` (last successful workflow and live image agree).
- Deedclub frontend UAT: `promote`, not `main-uat` (workflow and live image agree).
- Deedclub backend UAT: workflow uses `promote`; live commit is an ancestor of `promote` and diverges from `main-uat`.
- PBPOS frontend PRD: `develop`; legacy UAT workflow: `develop-uat`, but live UAT image equals the `main-madam` head. On 2026-11-16 the user selected `main-madam` for frontend UAT; it remains staged pending registry permission and deployment verification.
- Four configured services do not exist: Suratip backoffice/frontend/backend UAT, and duplicate Thunderbee frontend UAT. They are not enabled.
- Preserve manual production hotfixes and tenant-specific branches until build parity is verified.

| Project | Environment | Branch | Exists | Live service | Rollout |
|---|---|---|---|---|---|
| bbbattery-backend-prod | prod | `master` | yes | yes | staged |
| bbbattery-frontend-prod | prod | `master` | yes | yes | staged |
| bbbattery-backend-uat | uat | `master` | yes | no | staged |
| bbbattery-frontend-uat | uat | `master` | yes | no | staged |
| bbbattery-bigdata-backend-prod | prod | `main` | yes | yes | staged |
| bbbattery-bigdata-frontend-prod | prod | `main` | yes | yes | staged |
| ngn-network-backend-prod | prod | `main` | yes | yes | enabled |
| ngn-network-frontend-prod | prod | `main` | yes | yes | enabled |
| ngn-network-backend-uat | uat | `main-uat` | yes | yes | enabled |
| ngn-network-frontend-uat | uat | `main-uat` | yes | yes | enabled |
| intouch-backend-uat | uat | `main-uat` | yes | yes | staged |
| intouch-frontend-uat | uat | `main-uat` | yes | yes | staged |
| intouch-backend-prod | prod | `main` | yes | yes | staged |
| intouch-frontend-prod | prod | `main` | yes | yes | staged |
| inter-spray-backoffice-uat | uat | `main-uat` | yes | yes | staged |
| inter-spray-backoffice-prod | prod | `main` | yes | yes | staged |
| encotech-backoffice-uat | uat | `main-uat` | no | yes | staged |
| encotech-backoffice-prod | prod | `main` | no | yes | staged |
| crane-service-api-prod | prod | `master` | yes | yes | staged |
| crane-service-frontend-prod | prod | `master` | yes | yes | staged |
| crane-service-api-uat | uat | `main-uat` | yes | yes | staged |
| crane-service-frontend-uat | uat | `main-uat` | yes | yes | staged |
| kingnut-backend-uat | uat | `main-uat` | yes | yes | staged |
| kingnut-backend-prod | prod | `main` | yes | yes | staged |
| kingnut-backoffice-uat | uat | `main-uat` | yes | yes | staged |
| kingnut-backoffice-prod | prod | `main` | yes | yes | staged |
| joborder-api-prod | prod | `main` | yes | yes | staged |
| joborder-app-prod | prod | `main` | yes | yes | staged |
| pbpos-backoffice-prod | prod | `develop` | yes | yes | staged |
| pbpos-backoffice-uat | uat | `main-madam` | yes | yes | staged |
| pbpos-backend-prod | prod | `main` | yes | yes | staged |
| pbpos-all-thailand-backoffice-prod | prod | `main-madam` | yes | yes | staged |
| pbpos-all-thailand-backend-prod | prod | `main-madam` | yes | yes | staged |
| samui-backend-prod | prod | `main` | yes | yes | staged |
| samui-backoffice-prod | prod | `main` | yes | yes | staged |
| samui-vansale-prod | prod | `main` | yes | yes | staged |
| samui-backend-uat | uat | `main-uat` | yes | yes | staged |
| samui-backoffice-uat | uat | `main-uat` | yes | yes | staged |
| samui-vansale-uat | uat | `main-uat` | yes | yes | staged |
| foodorder-backoffice-prod | prod | `main` | yes | yes | staged |
| foodorder-backoffice-uat | uat | `promote` | yes | yes | staged |
| qrcodedeedclub-frontend-prod | prod | `main` | yes | yes | staged |
| qrcodedeedclub-frontend-uat | uat | `promote` | yes | yes | staged |
| qrcodedeedclub-backend-prod | prod | `main` | yes | yes | staged |
| qrcodedeedclub-backend-uat | uat | `promote` | yes | yes | staged |
| suratip-backoffice-prod | prod | `suratip` | yes | yes | staged |
| suratip-backoffice-uat | uat | `suratip` | yes | no | staged |
| suratip-frontend-prod | prod | `suratip` | yes | yes | staged |
| suratip-frontend-uat | uat | `suratip` | yes | no | staged |
| suratip-backend-prod | prod | `suratip` | yes | yes | staged |
| suratip-backend-uat | uat | `suratip` | yes | no | staged |
| thunderbee-backend-uat | uat | `main-uat` | yes | yes | staged |
| thunderbee-backoffice-uat | uat | `main-uat` | yes | yes | staged |
| usl-backoffice-prod | prod | `main` | yes | yes | staged |
| usl-backoffice-uat | uat | `main-uat` | yes | yes | staged |
| ticket-booking-backend-prod | prod | `main` | yes | yes | staged |
| ticket-booking-frontend-prod | prod | `master` | yes | yes | staged |
| thunderbee-new-prod | prod | `main` | yes | yes | staged |
| thunderbee-backend-new-prod | prod | `main` | yes | yes | staged |
| thunderbee-frontend-uat | uat | `main-uat` | yes | no | staged |
| thunderbee-backoffice-prod | prod | `main` | yes | yes | staged |
| ownlyyou-frontend-prod | prod | `main` | yes | yes | staged |
| ownlyyou-backend-prod | prod | `main` | yes | yes | staged |
| thunderbee-backend-prod | prod | `main` | yes | yes | staged |
| spp-backend-uat | uat | `main-uat` | yes | yes | staged |
| spp-frontend-uat | uat | `main-uat` | yes | yes | staged |
| spp-backend-prod | prod | `main` | yes | yes | staged |
| spp-frontend-prod | prod | `main` | yes | yes | staged |
| aero-b-frontend-prod | prod | `aero-b` | yes | yes | staged |
| aero-b-backend-prod | prod | `aero-b` | yes | yes | staged |
| option-bangsaen-frontend-prod | prod | `option-bangsaen` | yes | yes | staged |
| option-bangsaen-backend-prod | prod | `option-bangsaen` | yes | yes | staged |
| u-apichart-farm-frontend-prod | prod | `u-apichart-farm` | yes | yes | staged |
| u-apichart-farm-backend-prod | prod | `u-apichart-farm` | yes | yes | staged |
| url-privacy | prod | `main` | yes | yes | staged |
| entech-products-frontend-prod | prod | `entech-products` | yes | yes | staged |
| entech-products-backend-prod | prod | `entech-products` | yes | yes | staged |

## Installation and rollback

- Runner: `/opt/deploy-system`, container `deploy-system`, host bind `127.0.0.1:17010`.
- Target Docker commands run locally on the manager (`DEPLOY_TARGET=local`).
- Git credentials and registry credentials are stored on the server with restricted access; do not copy their values into this report.
- Nginx backup: `/etc/nginx/conf.d/minio.conf.before-deploy-webhook-20261115112522`.
- MinIO console and existing backup endpoints retain their original routes.
- Before removing a hook or enabling an old deploy workflow, pause new triggers and ensure no job is running. For each migrated workflow, the original GitHub workflow ID is kept in the rollout evidence so it can be enabled again.

## Test evidence

- Unit/regression tests: 19 passed (`npm test`), server syntax passed (`npm run check`), dashboard JavaScript syntax passed.
- Public dashboard and `/deploy/api/health`: HTTP 200 over valid HTTPS.
- GitHub-generated push tests for NGN frontend/backend reached the runner with HTTP 202, ref `refs/heads/main` (about 1.6–1.8 seconds).
- Signed UAT push tests used the existing release commits: frontend `3022d9a10926d26f80b9fd93b33ae45bae2177a4`, backend `26976e1add5960331ff9c925d0609d9588294624`.
- Both UAT builds passed. Both image pushes failed with GHCR HTTP 403. Neither reached the service update step. This is NOT a successful UAT deployment test.
- PRD frontend commit `336d3050ef331a5667b1afe8e23fce4928d0cdbc` and backend commit `841a222045ecea26f0c3e027fdd9a3079849c0b7` remain `pending_approval`.
- Wrong webhook secret: 401. Invalid admin token for approval: 401.
- Runner restart retained both pending production jobs, with the same commit IDs.
- All 91 pre-existing application service image references remained unchanged.
- GitHub/runner credential scopes: `gist, repo, workflow`; it has no `write:packages`.
- Automatic approval review rejected copying root's registry credential into the runner because that creates a persistent additional access path. That action was not executed; no indirect workaround was attempted. Explicit user approval or a dedicated package-push credential is needed to continue live deployment verification.
- All four NGN deploy workflows were checked and remain active. No Actions workflows have been disabled anywhere.
- Existing local build environment settings are available for other projects. Encotech's release branches lack a Dockerfile; matching local Dockerfiles are prepared in `config/dockerfiles/` as explicit overrides, without pushing changes to application branches.
- Remaining projects are staged, and their GitHub hooks have not been created. They must not be described as migrated.

Next steps after registry access is approved: retry NGN UAT, verify Swarm convergence and HTTPS health, verify duplicate suppression and polling on the live runner, then disable only its four deploy workflows. Continue remaining repositories against the audited branch and build mapping; keep PBPOS UAT paused until build parity and live deployment verification pass. Its `main-madam` branch was confirmed by the user on 2026-11-16.

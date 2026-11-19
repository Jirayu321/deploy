# Deploy System

Self-hosted deploy runner for Docker Swarm. This project replaces GitHub Actions for the common flow:

1. receive a manual deploy request or GitHub webhook
2. clone/pull the repository
3. build a Docker image
4. push the image to a registry such as GHCR
5. update a Docker Swarm service or deploy a stack

The app is intentionally small and dependency-free. Run it on a Docker Swarm manager node that can access Docker and the target repositories.

## What You Get

- Web dashboard for manual deploys
- REST API for deploy triggers
- GitHub webhook endpoint
- Per-project deploy config in JSON
- Single-job queue to avoid overlapping deploys
- Deploy logs written to disk
- Docker Swarm service update or stack deploy support
- Discord deploy notifications for queued, running, success, and failed jobs

## Folder Layout

```text
.
????????? config/
???   ????????? deployments.example.json
????????? data/
???   ????????? logs/
???   ????????? repos/
????????? public/
???   ????????? index.html
????????? scripts/
???   ????????? install-server.sh
????????? src/
???   ????????? server.js
????????? docker-stack.yml
????????? Dockerfile
????????? package.json
????????? .env.example
```

## Quick Start On The Swarm Server

Clone this project on the Docker Swarm manager node.

```bash
git clone <this-repo-url> deploy-system
cd deploy-system
cp .env.example .env
cp config/deployments.example.json config/deployments.json
```

Edit `.env`:

```bash
ADMIN_TOKEN=change-this-long-random-token
WEBHOOK_SECRET=change-this-if-using-github-webhooks
PORT=7010
DISCORD_WEBHOOK_URL=https://discord.com/api/webhooks/...
DISCORD_DEPLOY_NOTIFICATIONS=true
DEPLOY_BASE_URL=http://SERVER_IP:7010
```

Edit `config/deployments.json` and add your applications.

For a service that needs runtime environment values, set `serviceEnv` on its project. The runner passes each `KEY=value` entry to `docker service update --env-add` during deployment. For example, SPP Backend UAT uses `"serviceEnv": ["DB_NAME=39SPP_2026_UAT"]`.

Log in to your registry once on the server:

```bash
echo "$GHCR_TOKEN" | docker login ghcr.io -u system-you --password-stdin
```

Run locally:

```bash
npm start
```

Open:

```text
http://SERVER_IP:7010
```

Or deploy this runner itself as a Swarm service:

```bash
docker stack deploy -c docker-stack.yml deploy-system
```

## Manual Deploy API

```bash
curl -X POST http://SERVER_IP:7010/api/deploy \
  -H "Authorization: Bearer YOUR_ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"project":"intouch-backend-prod"}'
```

## Backup Upload API (MinIO)

Configure `MINIO_ENDPOINT`, `MINIO_BUCKET`, and `MINIO_PREFIX` for the backup API service. Call `POST https://console.appsystemyou.com/api/backups/login` with a backup-only MinIO access key and secret key to receive a 30-minute bearer token, then call `PUT /api/backups?filename=...` with that token and the raw file body. The API streams the file to MinIO without buffering the whole backup in memory. The deployed API service is defined by `Dockerfile.backup-api`; it does not mount the Docker socket.

```bash
curl -X POST "https://console.appsystemyou.com/api/backups/login" \
  -H "Content-Type: application/json" \
  -d '{"accessKey":"MINIO_ACCESS_KEY","secretKey":"MINIO_SECRET_KEY"}'

curl -X PUT "https://console.appsystemyou.com/api/backups?filename=database-2026-04-01.sql.gz" \
  -H "Authorization: Bearer SHORT_LIVED_TOKEN" \
  -H "Content-Type: application/gzip" \
  --data-binary @database-2026-04-01.sql.gz
```

Successful uploads return `201` with the bucket, object key, size, and ETag. See [docs/BACKUP_API.md](docs/BACKUP_API.md) for the full request/response format and PowerShell example.

Optional overrides:

```json
{
  "project": "intouch-backend-prod",
  "ref": "main",
  "tag": "prod-manual-20260627"
}
```

## GitHub Webhook

In GitHub repository settings, add a webhook:

- Payload URL: `https://YOUR_DEPLOY_DOMAIN/webhooks/github`
- Content type: `application/json`
- Secret: same as `WEBHOOK_SECRET`
- Events: `push`

This system does not use GitHub Actions minutes. GitHub only sends a webhook when code is pushed.

- `WEBHOOK_SECRET` is required; missing configuration returns 503 and invalid signatures return 401.
- Matching uses repository URL and branch. Deleted branches, tags, disabled projects and `autoDeploy.enabled: false` are ignored. Repository URL must match GitHub's SSH or HTTPS clone URL exactly.
- Automatic triggers default to enabled. UAT (`environment: "uat"`) deploys automatically; every other environment, including `prod` / `prd`, enters `pending_approval`. Legacy `autoDeploy.allowProd` cannot bypass approval.
- Approve the displayed commit in dashboard history, or `POST /api/jobs/<id>/approve` with the admin bearer token. A direct authenticated manual deploy remains an explicit operator deployment.
- Duplicate project/commit requests reuse the existing job. New commits supersede waiting automatic jobs; replacement production jobs require fresh approval. Late push deliveries are ignored when their SHA is no longer the remote branch tip. The runner needs Git read access for this check; failures return a non-2xx response.
- Jobs fetch and checkout the exact commit detached before building. Dirty source checkouts fail instead of building uncommitted changes.
- Queue state is saved atomically in `DATA_DIR/queue.json`. Keep this directory on persistent storage and run exactly one runner. Pending jobs survive restarts. Interrupted running jobs require operator review and approval before retrying because a deployment may already have changed a service.
- Enable the missed-event reconciliation with `CRON_ENABLED=true` and `CRON_INTERVAL_MINUTES=15`. The same queue and approval policy apply to polling. Docker stack defaults enable this; `npm start` requires the environment settings. Polling is not an automatic rollback or a replacement for build/test checks.

Configure and test one repository webhook before disabling its existing Actions deploy workflow. Any tests/security checks in that workflow must be retained or moved separately. Configure HTTPS on the runner's reverse proxy, use a long random webhook secret and admin token, and verify a signed push appears in the queue. Production approval uses the existing admin token; there are no separate reviewer accounts.

## Config Example

See [config/deployments.example.json](config/deployments.example.json). For the current Docker Swarm services from the attached server snapshot, see [config/deployments.swarm.example.json](config/deployments.swarm.example.json).

Important fields:

- `id`: unique deploy id used by API and dashboard
- `repo`: SSH or HTTPS git URL
- `branch`: branch that triggers this deploy
- `image`: target Docker image name without tag
- `tagPrefix`: usually `prod` or `uat`
- `dockerfile`: Dockerfile path inside the repo
- `context`: Docker build context inside the repo
- `service`: Docker Swarm service name to update
- `stackFile`: optional compose file for `docker stack deploy`
- `stackName`: required when using `stackFile`
- `discordNotifications`: optional per-project switch for deploy alerts

## Recommended Server Setup

Install these on the Swarm manager node:

- Docker Engine with Swarm enabled
- Git
- SSH deploy keys for private GitHub repositories
- GHCR token with package write permission

For private repos, prefer SSH URLs:

```json
"repo": "git@github.com:system-you/intouch-backend.git"
```

## Notes

- Only expose this app behind VPN, firewall, or reverse proxy with HTTPS.
- Keep `ADMIN_TOKEN` and `WEBHOOK_SECRET` strong.
- The container mounts `/var/run/docker.sock`, which gives it high privileges on the host.
- Start with one or two UAT services before moving every project over.


## Discord Deploy Notifications

Set `DISCORD_WEBHOOK_URL` in `.env` to send deploy lifecycle messages to Discord. The runner sends an embed when a job is queued, starts running, completes, or fails.

Use `DEPLOY_BASE_URL` so Discord messages can link back to the dashboard. Set `DISCORD_DEPLOY_NOTIFICATIONS=false` to mute deploy notifications globally, or set `"discordNotifications": false` on one project in `config/deployments.json`.


## Local Build + Remote Deploy

Phase 1 runs the deploy console on this workstation. It builds images with local Docker Desktop, pushes to `ghcr.io/system-you/...`, then connects to the Swarm manager over SSH to update the service. The manager and workers do not build source code.

Default flow:

1. Check updates for local/remote/running versions.
2. Notify Discord when a version is waiting for deploy.
3. Confirm deploy from the dashboard.
4. Build locally from `localPath`.
5. Push to GHCR.
6. SSH to the manager and submit `docker service update --detach=true`, then poll until Swarm reports `completed` and every desired replica runs the requested image. SSH submissions time out after 60 seconds and status queries after 30 seconds.
7. Run domain and remote/internal health checks.
8. Run safe local builder cleanup.

Production defaults to manual deploy. Auto deploy is a per-project option and should stay disabled until the manual flow is stable.

## Remote Runtime Configuration

For server-side environment changes without a full application build, follow [the remote runtime configuration runbook](docs/REMOTE_RUNTIME_CONFIG.md).

## Linux manager deployment

For a runner installed on the Swarm manager, set `DEPLOY_TARGET=local`; Docker service commands and health checks then run locally through Bash. The default `ssh` target retains the Windows/Plink workflow. The dashboard supports reverse-proxy subpaths when the URL ends in `/`.

The 2026-11-15 server installation, audited branches, test results, blockers, and rollback references are recorded in [the webhook rollout report](docs/WEBHOOK_ROLLOUT_2026-11-15.md). Do not disable deploy workflows for projects whose live verification has not passed.

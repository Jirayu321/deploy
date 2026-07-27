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

- Payload URL: `http://SERVER_IP:7010/webhooks/github`
- Content type: `application/json`
- Secret: same as `WEBHOOK_SECRET`
- Events: `push`

This system does not use GitHub Actions minutes. GitHub only sends a webhook when code is pushed.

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
6. SSH to the manager and run `docker service update`.
7. Run domain and remote/internal health checks.
8. Run safe local builder cleanup.

Production defaults to manual deploy. Auto deploy is a per-project option and should stay disabled until the manual flow is stable.

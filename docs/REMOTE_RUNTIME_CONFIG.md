# Remote Runtime Configuration Updates

Use this runbook when a user asks to change runtime environment values on a server.

## Before connecting

- Read the target project's deployment entry and stack/service definition. The deploy API (`POST /api/deploy`) builds and pushes an image; it is not a config-only operation.
- For OwnLy backend PROD, the stack is `ownlyyou-backend`, service `ownlyyou-backend_backend`, and the server env file is `/home/deploy/deploy/env/ownlyyou-backend-prod.env`.
- The stack file refers to that server-side `env_file`. Updating the file alone does not update an already-running Swarm service: the values have already been copied into the service spec.
- The `scripts/update-server-config.sh` helper is specific to BBBattery domains and restarts deploy-system. Do not use it for application runtime configuration.

## Connect with deploy-system credentials

- Load `DEPLOY_HOST`, `DEPLOY_USER`, `DEPLOY_PORT`, `DEPLOY_SSH_HOSTKEY`, and `DEPLOY_PASSWORD` from deploy-system's local `.env` without printing them.
- Use the configured PuTTY Plink executable and the same argument pattern used in `src/server.js`: `-ssh user@host -P port -batch -hostkey hostkey -pw password`. Build arguments with `ProcessStartInfo.ArgumentList` or an equivalent argument-safe API; do not interpolate credentials into a shell command.
- A `-pwfile` file made with PowerShell `ConvertFrom-SecureString` is not a compatible Plink password file and results in `Access denied`. Do not repeat that approach.
- Verify SSH using a harmless marker command before any write. On failures, show only a sanitized error; never print credentials.

## Update an env file and the running service

1. Confirm the exact requested values and target service. For Flash training, validate the official training endpoint, merchant ID, and production-disabled flag. Never put credentials in deploy-system config, source control, logs, build arguments, or user-facing output.
2. Read the existing server env file and preserve unrelated settings. Back it up on the server before editing. Write to a temporary file in the same directory and atomically rename it into place; preserve its permissions. Replace duplicate definitions of updated keys with one value.
3. Send the maintenance script and values over the authenticated SSH stdin channel (for example, Plink running `bash -s`). Do not put application secrets in the remote command string, shell history, or deploy logs.
4. Apply each changed value to the running Swarm service with `docker service update --env-add KEY=value ... --force SERVICE`. This causes a task restart. Do not print or log the full update arguments. Keep the env file updated too, so a later `docker stack deploy` retains the values.
5. Wait for the expected replica count to converge. Verify both the env file and `docker service inspect` service spec match the intended values. Report booleans or key names only; never return secret values. Keep the backup path for rollback.
6. If the service update fails, report the failure without exposing credentials. The env-file backup is available for restoring the previous configuration; verify the service state before attempting rollback or another restart.

For POS integrations, confirm the user-approved `POS_API_KEY` and make it match between the backoffice and backend. Do not replace an existing key with a guessed or default value.
# Apichart Farm monitor correction — 2026-10-31

The Discord alert came from `/usr/local/bin/swarm-discord-monitor.sh`, scheduled by `swarm-discord-monitor.timer` every minute. It discovers domains from `nginx -T`. A retired frontend vhost in `ownly-company-split.conf` kept the old hostname in that list even though deployment config already used the replacement.

Added only `u-apichart-farm.appsystemyou.com` to `MONITOR_IGNORE_DOMAINS` in `/etc/swarm-monitor.env`, preserving existing exclusions and automatic domain discovery. The new hostname `apichartfarm.appsystemyou.com` is discovered from Nginx and returns HTTPS 200 after redirects. The API hostname is unchanged.

Backup: `/etc/swarm-monitor.env.bak-20261031-121243`.

Verified the naturally scheduled 12:13 run (Asia/Bangkok) ended `OK`. No manual Discord test message was sent.

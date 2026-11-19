#!/usr/bin/env bash
set -eu
read -r worker before after status extra
[[ ! ${extra:-} && $worker =~ ^worker[12]$ && $before =~ ^[0-9]{1,14}$ && $after =~ ^[0-9]{1,14}$ && $status =~ ^(OK|ALERT|ERROR)$ ]] || exit 2
source /etc/swarm-monitor.env
payload=$(python3 - "$worker" "$before" "$after" "$status" <<'PY'
import json,sys
worker,before,after,status=sys.argv[1:]
before,after=int(before),int(after)
msg=f"Swarm Alert • {worker} • {status}\nพื้นที่ว่างก่อนล้าง {before/1048576:.2f} GiB\nคืนพื้นที่สุทธิ {max(0,after-before)/1048576:.2f} GiB\nพื้นที่ว่างหลังล้าง {after/1048576:.2f} GiB"
print(json.dumps({"content":msg,"allowed_mentions":{"parse":[]}}))
PY
)
curl -fsS --max-time 20 -H 'Content-Type: application/json' --data-binary "$payload" "$DISCORD_WEBHOOK_URL" >/dev/null

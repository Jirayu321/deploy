#!/usr/bin/env bash
set -u

# Run on the manager as the existing SSH account; never prune volumes or containers.
check_only=${1:-}
if [[ -n "$check_only" && "$check_only" != --check-only ]]; then
  echo 'Usage: worker-disk-guard.sh [--check-only]' >&2
  exit 2
fi
result=0
for worker in 192.168.1.7 192.168.1.8; do
  echo "$(date -Is) worker=$worker check_only=${check_only:-false}"
  output=$(timeout 300 ssh -T -o BatchMode=yes -o StrictHostKeyChecking=yes \
    -o ConnectTimeout=10 -o ServerAliveInterval=10 -o ServerAliveCountMax=2 \
    "$worker" bash -s -- "$check_only" <<'REMOTE'
set -u
check_only=${1:-}
read -r used available < <(df -Pk / | awk 'NR==2 {gsub(/%/, "", $5); print $5, $4}')
if [[ ! "$used" =~ ^[0-9]+$ || ! "$available" =~ ^[0-9]+$ ]]; then
  echo 'ERROR: cannot read root filesystem usage' >&2
  exit 1
fi
echo "before used=${used}% available_kib=$available"
if (( used < 85 && available >= 15728640 )); then
  echo 'OK: below cleanup threshold'
  exit 0
fi
echo 'WARNING: disk threshold reached (85% used or less than 15 GiB available)'
if [[ "$check_only" == --check-only ]]; then
  echo 'CHECK_ONLY: would prune unused build cache and dangling images older than 3 days'
  exit 0
fi
# Only dangling images qualify. Docker preserves tagged and container-referenced images.
before=$available
status=OK
timeout 60 docker builder prune -f --filter until=72h || status=ERROR
timeout 180 docker image prune -f --filter until=72h || status=ERROR
read -r used available < <(df -Pk / | awk 'NR==2 {gsub(/%/, "", $5); print $5, $4}')
echo "after used=${used}% available_kib=$available"
if [[ ! "$used" =~ ^[0-9]+$ || ! "$available" =~ ^[0-9]+$ ]]; then
  exit 1
fi
if (( used >= 85 || available < 15728640 )); then
  [[ $status == ERROR ]] || status=ALERT
  echo 'ALERT: disk remains at risk; inspect application data and log retention manually' >&2
fi
echo "DISK_RESULT $before $available $status"
[[ $status == OK ]]
REMOTE
  ) || result=1
  printf '%s\n' "$output"
  name=worker1; [[ $worker == 192.168.1.7 ]] || name=worker2
  if [[ $output =~ (^|$'\n')DISK_RESULT\ ([0-9]+)\ ([0-9]+)\ (OK|ALERT|ERROR)$ ]]; then
    printf '%s %s %s %s\n' "$name" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}" "${BASH_REMATCH[4]}" | sudo -n /usr/local/sbin/worker-disk-notify || result=1
  fi
done
exit "$result"

#!/usr/bin/env bash
set -eu
test_dir=$(mktemp -d)
trap 'rm -f "$test_dir/remote.sh" "$test_dir/prunes"; rmdir "$test_dir"' EXIT
awk '/^set -u$/ {count++} count==2 && $0!="REMOTE" {print} $0=="REMOTE" {exit}' \
  "$(dirname "$0")/worker-disk-guard.sh" > "$test_dir/remote.sh"
df() { printf 'Filesystem 1024-blocks Used Available Capacity Mounted\n/dev/test 100 1 %s %s%% /\n' "$available" "$used"; }
docker() { printf '%s\n' "$*" >> "$prunes"; }
timeout() { shift; "$@"; }
export -f df docker timeout
export used available prunes
prunes=$test_dir/prunes
used=84 available=20000000 bash "$test_dir/remote.sh"
test ! -e "$prunes"
used=85 available=20000000 bash "$test_dir/remote.sh" --check-only
test ! -e "$prunes"
for scenario in '85 20000000' '50 10000000'; do
  read -r used available <<< "$scenario"
  : > "$prunes"
  if bash "$test_dir/remote.sh"; then echo 'Expected persistent-risk exit' >&2; exit 1; fi
  test "$(wc -l < "$prunes")" -eq 2
  grep -q '^builder prune -f --filter until=72h$' "$prunes"
  grep -q '^image prune -f --filter until=72h$' "$prunes"
done
if used=invalid available=20000000 bash "$test_dir/remote.sh"; then exit 1; fi
echo 'PASS: healthy disk, threshold, low free space, check-only, and invalid usage'

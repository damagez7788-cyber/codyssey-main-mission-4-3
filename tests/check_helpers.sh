#!/usr/bin/env bash
set -euo pipefail
[[ $(cat /etc/codyssey-lab-id 2>/dev/null) == codyssey-isolated-lab-20261211 && $(whoami) == agent-admin ]] || exit 1
source <(sed '/^rotate$/,$d' /srv/agent-app/bin/monitor.sh)
LOG_DIR=/var/log/agent-app/monitor-qa
mkdir -p "$LOG_DIR"
for i in {1..9};do
  printf 'QA archive only\n' > "$LOG_DIR/monitor.log.$i"
  printf 'QA archive only\n' > "$LOG_DIR/monitor-warn.log.$i"
done
printf 'QA active only\n' > "$LOG_DIR/monitor-warn.log"
truncate -s 9999995 "$LOG_DIR/monitor.log"
append_log "$LOG_DIR/monitor.log" 'QA boundary line'
archive_bytes=$(stat -c %s "$LOG_DIR/monitor.log.1")
[[ $archive_bytes -eq 9999995 ]]
[[ $(stat -c %s "$LOG_DIR/monitor.log") -lt 10000000 ]]
rotate
count=$(find "$LOG_DIR" -maxdepth 1 -regextype posix-extended -type f -regex '.*/monitor(-warn)?\.log(\.[1-9])?' | wc -l)
[[ $count -le 10 ]]
if greater 20 20;then exit 1;fi
greater 20.01 20
if greater 10 10;then exit 1;fi
greater 10.01 10
if greater 80 80;then exit 1;fi
greater 80.01 80
printf 'HELPER_CHECKS_PASSED count=%s active_bytes=%s archive_bytes=%s\n' "$count" "$(stat -c %s "$LOG_DIR/monitor.log")" "$archive_bytes"
printf 'Only helper fixtures were tested; official agent normal/cron/load scenarios remain unverified.\n'

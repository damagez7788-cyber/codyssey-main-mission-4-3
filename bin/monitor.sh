#!/usr/bin/env bash
# 공식 monitor.sh의 경로/함수/분기/로그/종료 틀을 채운 구현. 원본은 provided/에 보존.
set -euo pipefail
[[ $(cat /etc/codyssey-lab-id 2>/dev/null) == codyssey-isolated-lab-20261211 ]] || { echo '전용 실습 컨테이너에서만 실행하세요.';exit 1; }
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export AGENT_HOME=/srv/agent-app AGENT_PORT=15034 AGENT_UPLOAD_DIR=/srv/agent-app/upload_files AGENT_KEY_PATH=/srv/agent-app/api_keys
LOG_DIR=/var/log/agent-app
[[ $(whoami) == agent-admin && -d $LOG_DIR && ! -L $LOG_DIR ]] || { echo 'agent-admin 및 전용 로그 폴더가 필요합니다.';exit 1; }
umask 0002
append_log(){
  local file=$1 line=$2 size=0 bytes
  [[ ! -L $file ]] || { echo '심볼릭 링크 로그는 거절합니다.';exit 1; }
  [[ ! -f $file ]] || size=$(stat -c %s "$file")
  bytes=$(printf '%s\n' "$line" | wc -c)
  if ((size+bytes>10000000));then
    local i
    for ((i=8;i>=1;i--));do [[ ! -f $file.$i ]] || mv -- "$file.$i" "$file.$((i+1))";done
    [[ ! -f $file ]] || mv -- "$file" "$file.1"
  fi
  printf '%s\n' "$line" >> "$file"
}
warn(){ local line="[$(date '+%Y-%m-%d %H:%M:%S')] [WARNING] $*";printf '%s\n' "$line";append_log "$LOG_DIR/monitor-warn.log" "$line"; }
rotate(){
  local file
  for file in "$LOG_DIR/monitor.log" "$LOG_DIR/monitor-warn.log";do
    [[ ! -L $file ]] || { echo '심볼릭 링크 로그는 거절합니다.';exit 1; }
    if [[ -f $file && $(stat -c %s "$file") -gt 10000000 ]];then
      local i
      for ((i=8;i>=1;i--));do [[ ! -f $file.$i ]] || mv -- "$file.$i" "$file.$((i+1))";done
      mv -- "$file" "$file.1";: > "$file"
    fi
  done
  # 두 활성 파일과 회전 파일을 합쳐 10개 이하. 다른 앱 로그는 손대지 않는다.
  local archives count excess stamp candidate
  count=$(find "$LOG_DIR" -maxdepth 1 -regextype posix-extended -type f -regex '.*/monitor(-warn)?\.log(\.[1-9])?' | wc -l)
  excess=$((count-10))
  if ((excess>0));then
    while read -r stamp candidate;do
      [[ $candidate == "$LOG_DIR/monitor.log."[1-9] || $candidate == "$LOG_DIR/monitor-warn.log."[1-9] ]] || exit 1
      rm -- "$candidate"
    done < <(find "$LOG_DIR" -maxdepth 1 -regextype posix-extended -type f -regex '.*/monitor(-warn)?\.log\.[1-9]' -printf '%T@ %p\n' | sort -n | head -n "$excess")
  fi
}
check_process(){ PID=$(pgrep -u "$(id -u)" -f '^/srv/agent-app/agent-app-linux-(x86|arm64)( |$)' | head -n 1 || true);[[ -n $PID ]]; }
check_port(){ ss -tlnH | awk '$4 ~ /:15034$/ {found=1} END {exit !found}'; }
greater(){ awk -v value="$1" -v limit="$2" 'BEGIN{exit !(value>limit)}'; }
check_firewall(){ sudo -n /usr/sbin/ufw status 2>/dev/null | grep -q '^Status: active'; }
collect_usage(){
# /proc/stat의 idle+iowait를 대기로 보고 전체 CPU의 1초 차이를 집계한다.
read -r total1 idle1 < <(awk '/^cpu / {total=0;for(i=2;i<=9;i++)total+=$i;print total,$5+$6;exit}' /proc/stat)
sleep 1
read -r total2 idle2 < <(awk '/^cpu / {total=0;for(i=2;i<=9;i++)total+=$i;print total,$5+$6;exit}' /proc/stat)
CPU=$(awk -v t1="$total1" -v t2="$total2" -v i1="$idle1" -v i2="$idle2" 'BEGIN{d=t2-t1;printf "%.2f",(d>0?100*(d-(i2-i1))/d:0)}')
MEM=$(awk '/^MemTotal:/ {total=$2} /^MemAvailable:/ {available=$2} END {printf "%.2f",100*(total-available)/total}' /proc/meminfo)
DISK=$(df -P / | awk 'NR==2 {gsub(/%/,"",$5);print $5}')
}
rotate
if ! check_process;then warn 'agent process not found';rotate;exit 1;fi
if ! check_port;then warn 'agent port 15034 not listening';rotate;exit 1;fi
if ! check_firewall;then warn 'firewall inactive or status unavailable';fi
collect_usage
if greater "$CPU" 20;then warn "CPU ${CPU}% > 20%";fi
if greater "$MEM" 10;then warn "MEM ${MEM}% > 10%";fi
if greater "$DISK" 80;then warn "DISK_USED ${DISK}% > 80%";fi
append_log "$LOG_DIR/monitor.log" "[$(date '+%Y-%m-%d %H:%M:%S')] PID:$PID CPU:$CPU% MEM:$MEM% DISK_USED:$DISK%"
rotate

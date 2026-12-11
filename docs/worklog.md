# 상태 점검 수행 내역

강준권 · 2026-12-11 · 작성·실행 지원: 루미짱(Codex).

공식 ZIP의 monitor.sh와 setup.sh를 읽었습니다. 제공 앱은 4-2에서 설치한 동일 해시의 공식 프로그램을 유지했고, 공식 monitor.sh 틀의 다섯 구간을 구현에 대응시켰습니다. 기존 실습 계정·ACL·절대 경로를 보존하여 공식 setup.sh를 재실행하지 않았습니다.

| 항목 | 실제 확인 방법 | 실제 결과와 근거 |
|---|---|---|
| 원본 대조 | 공식 틀과 구현의 역할 비교 | evidence/template-comparison.md |
| 함수 틀 | check_process/check_port/check_firewall/collect_usage | 같은 책임으로 구현, 코드에서 확인 |
| 문법·소유자 | bash -n, install -o agent-dev -g agent-core -m 750 | agent-admin 실행, 개발자 소유·핵심 그룹 읽기/실행 |
| 정상 실행 | 일반 역할 계정으로 monitor.sh 실행 | PID·CPU·MEM·DISK_USED 누적 행. evidence/normal.txt |
| 실제 앱 중지 | 소유한 정확한 앱 PID 둘에 TERM 후 관제 | WARNING, exit 1, 정상 로그 2행→2행. evidence/app-stopped.txt |
| 방화벽 중지 | 전용 컨테이너 UFW disable 후 관제 | 방화벽 WARNING 후 정상 행 기록·exit 0, 즉시 enable 복구. evidence/firewall-off.txt |
| CPU 부하 | 소유한 yes 프로세스 2개만 짧게 실행 후 종료 | 시스템 CPU 25.15~26.32%, >20% WARNING. evidence/cpu-load.txt |
| 임계값 경계 | 20/20.01,10/10.01,80/80.01 | 같은 값은 초과 아님, 큰 값은 초과. evidence/helper-checks.txt |
| 로그 회전 | 별도 monitor-qa 가상 로그 경계 검사 | 9,999,995B 파일을 다음 행 전 회전, 합계 10개. 실제 앱 로그 검사와 구분 |
| 예약 실행 | agent-admin crontab 및 cron 서비스, 로그 행수 비교 | 00:16:44 UTC 6행 → 00:17:02 예약 행 포함 7행. evidence/cron-start.txt·cron-after.txt |

1분마다 실행하는 예약 줄은 `* * * * * /srv/agent-app/bin/monitor.sh`입니다. 다섯 별표는 매분·매시·매일·매월·매요일을 뜻하고 뒤는 실행 파일의 절대 경로입니다. 기존 예약 목록을 먼저 보존했고 같은 줄을 중복 추가하지 않았습니다. cron 로그 행은 수동 실행 후 다음 분 경계에 추가되어 수동 실행과 구분됩니다. 실습 뒤 cron 서비스를 중지하므로 컴퓨터에서 상시 감시하는 작업은 아닙니다.

정상 경로 검증 중 CPU awk 식의 괄호 누락을 발견해 수정했고 다시 검증했습니다. 공식 앱·SSH·UFW·제출 파일 검증과 사용자 설명 연습은 별개입니다. Linux 시각은 UTC이며 한국시간은 +9시간입니다. 코디세이 공식 제출·평가는 별도 단계입니다.

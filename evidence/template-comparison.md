# 공식 관제 틀과 작성한 코드의 대응

공식 ZIP의 원본은 교육 사이트에서 받습니다. 원본 파일의 해시는 [공식 파일 기록](provided-manifest.md)에 남겼습니다.

| 관제 단계 | 구현 | 실제 확인 |
|---|---|---|
| 프로세스·포트 | `check_process`, `check_port` | [정상 실행](normal.txt), [앱 중지](app-stopped.txt) |
| 방화벽 | `check_firewall` | [비활성 경고 후 계속](firewall-off.txt) |
| 자원 사용량 | `collect_usage`, `greater` | [CPU 부하 경고](cpu-load.txt) |
| 로그 저장·회전 | `append_log`, `rotate` | [로그 제한 검사](helper-checks.txt) |
| 스케줄 | 절대 경로와 일반 계정 cron | [예약 전](cron-start.txt), [예약 후](cron-after.txt) |

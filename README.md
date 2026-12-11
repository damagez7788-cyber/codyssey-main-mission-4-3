# 서버 상태 점검 스크립트

강준권 · 본과정 4-3 · 작성·실행 지원: 루미짱(Codex).
4-1·4-2 전용 컨테이너에서만 실행합니다. 공식 ZIP의 monitor.sh·setup.sh를 읽고 원본을 provided/에 보존했습니다. bin/monitor.sh는 공식 틀의 경로·함수·분기·로그·종료 조건을 채운 구현이며, 공식 틀에 대응하는 구현과 확인 결과는 evidence/template-comparison.md에 정리했습니다. 기존 실습 계정과 /srv/agent-app을 보존하려고 setup.sh를 다시 실행하지 않았습니다.

프로세스와 포트가 없으면 WARNING과 종료 코드 1이며 정상 monitor.log 행을 쓰지 않습니다. 방화벽 비활성·확인 불가는 WARNING을 기록하되 나머지 점검은 계속합니다. CPU는 /proc/stat 전체 CPU의 1초 변화량, MEM은 시스템 (MemTotal-MemAvailable)/MemTotal, DISK는 루트 파일시스템의 사용률입니다. CPU>20%, MEM>10%, DISK>80%일 때만 초과 경고입니다. 컨테이너 /proc 지표는 호스트 전체를 보일 수 있어 cgroup 메모리 사용량과 다르며 원문 요구의 시스템 지표를 사용합니다.

정상 행은 `[YYYY-MM-DD HH:MM:SS] PID:... CPU:..% MEM:..% DISK_USED:..%`이며 app 전체 이름을 pgrep -f로 찾아 15자 이름 제한을 피합니다. 로그는 /var/log/agent-app의 monitor.log와 monitor-warn.log만 사용합니다. 한 줄을 추가하면 10MB(10,000,000바이트)를 넘게 될 경우 추가 전에 회전하고 두 활성 파일을 포함해 최대 10개를 유지하도록 오래된 회전본만 정리합니다. 두 활성 파일과 회전본을 합쳐 10개를 넘지 않게 관리하며 다른 앱의 파일은 정리하지 않습니다.

```sh
sudo install -o agent-dev -g agent-core -m 750 bin/monitor.sh /srv/agent-app/bin/monitor.sh
sudo -u agent-admin /srv/agent-app/bin/monitor.sh
sudo -u agent-admin crontab -l
```

install은 소유자·그룹·실행 권한 750으로 설치, 다음 줄은 관리자 역할의 일반 계정으로 실행, 마지막은 그 계정의 예약 내용을 읽는 명령입니다. cron에는 `* * * * * /srv/agent-app/bin/monitor.sh` 한 줄을 넣고 cron 서비스를 켭니다. 스크립트 내부에서 PATH·환경변수·절대 경로를 고정해 로그인 셸과 차이를 줄입니다. 기존 crontab은 덮어쓰지 않고 먼저 보존한 뒤 해당 줄만 추가합니다.

공식 앱 정상 실행·앱 중지·방화벽 비활성·제한된 CPU 부하를 실제 재현하고 복구했습니다. agent-admin의 실제 cron 실행으로 00:17:02 UTC에 로그 한 행이 추가됐습니다. 상세 명령과 출력은 docs/worklog.md 및 evidence/를 확인합니다. 예약은 실습 컨테이너 안에만 설치했고 실습 종료 시 서비스를 중지합니다.

실제 정상 경로 검사에서 awk 삼항식의 비교 연산이 출력 리다이렉션으로 해석되는 오류를 발견해 괄호를 추가했습니다. 이후 정상 로그와 25~26% CPU 경고를 동일 환경에서 재검증했습니다. 10MB 회전·최대 10개와 경계값은 별도 QA 로그로 검사했으며 운영 로그를 임의로 크게 만들지 않았습니다.

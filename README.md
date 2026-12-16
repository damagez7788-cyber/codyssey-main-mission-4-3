# 서버 상태 점검 스크립트

강준권 · 본과정 4-3.
4-1·4-2 전용 컨테이너에서만 실행합니다. 공식 ZIP의 monitor.sh·setup.sh를 읽고 원본을 provided/에 보존했습니다. bin/monitor.sh는 공식 틀의 경로·함수·분기·로그·종료 조건을 채운 구현이며, 공식 틀에 대응하는 구현과 확인 결과는 evidence/template-comparison.md에 정리했습니다. 기존 실습 계정과 /srv/agent-app을 보존하려고 setup.sh를 다시 실행하지 않았습니다.

프로세스와 포트가 없으면 WARNING과 종료 코드 1이며 정상 monitor.log 행을 쓰지 않습니다. 방화벽 비활성·확인 불가는 WARNING을 기록하되 나머지 점검은 계속합니다. CPU는 /proc/stat 전체 CPU의 1초 변화량, MEM은 시스템 (MemTotal-MemAvailable)/MemTotal, DISK는 루트 파일시스템의 사용률입니다. CPU>20%, MEM>10%, DISK>80%일 때만 초과 경고입니다. 컨테이너 /proc 지표는 호스트 전체를 보일 수 있어 cgroup 메모리 사용량과 다르며 원문 요구의 시스템 지표를 사용합니다.

정상 행은 `[YYYY-MM-DD HH:MM:SS] PID:... CPU:..% MEM:..% DISK_USED:..%`이며 app 전체 이름을 pgrep -f로 찾아 15자 이름 제한을 피합니다. 로그는 /var/log/agent-app의 monitor.log와 monitor-warn.log만 사용합니다. 한 줄을 추가하면 10MB(10,000,000바이트)를 넘게 될 경우 추가 전에 회전하고 두 활성 파일을 포함해 최대 10개를 유지하도록 오래된 회전본만 정리합니다. 두 활성 파일과 회전본을 합쳐 10개를 넘지 않게 관리하며 다른 앱의 파일은 정리하지 않습니다.

## 과제 목표와 확인 위치

아래는 과제에서 연습하는 내용을 구현과 실행 기록에 연결한 설명입니다. 각 항목 끝에서 평가자에게 보여줄 자료를 바로 열 수 있습니다.

### 1. 정상 상태와 경고를 다르게 기록하기

앱 프로세스와 수신 포트를 먼저 확인합니다. 앱이 중지돼 있으면 경고를 기록하고 정상 기록을 남기지 않습니다. 실행 중에는 CPU·메모리·디스크 수치를 읽어 기준 초과를 판단합니다.

**평가자에게 보여줄 곳**

앱 중지 기록과 CPU 부하 기록을 비교합니다. [점검 스크립트](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/bin/monitor.sh) · [앱 중지](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/evidence/app-stopped.txt#L15-L17) · [CPU 경고](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/evidence/cpu-load.txt#L8-L12)

### 2. 예약 실행과 로그 관리

cron은 정해진 시간에 명령을 실행합니다. 전용 컨테이너에서 예약 후 실제로 로그가 추가되는지 확인했고, 로그가 커지면 새 파일로 넘어가도록 회전 조건을 확인했습니다.

**평가자에게 보여줄 곳**

예약 목록과 실행 시각, 로그 회전 검증 결과를 보여줍니다. [실제 cron 기록](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/evidence/cron-after.txt#L1-L8) · [회전과 경계값 검사](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/evidence/helper-checks.txt)

```sh
sudo install -o agent-dev -g agent-core -m 750 bin/monitor.sh /srv/agent-app/bin/monitor.sh
sudo -u agent-admin /srv/agent-app/bin/monitor.sh
sudo -u agent-admin crontab -l
```

install은 소유자·그룹·실행 권한 750으로 설치, 다음 줄은 관리자 역할의 일반 계정으로 실행, 마지막은 그 계정의 예약 내용을 읽는 명령입니다. cron에는 `* * * * * /srv/agent-app/bin/monitor.sh` 한 줄을 넣고 cron 서비스를 켭니다. 스크립트 내부에서 PATH·환경변수·절대 경로를 고정해 로그인 셸과 차이를 줄입니다. 기존 crontab은 덮어쓰지 않고 먼저 보존한 뒤 해당 줄만 추가합니다.

공식 앱 정상 실행·앱 중지·방화벽 비활성·제한된 CPU 부하를 실제 재현하고 복구했습니다. agent-admin의 실제 cron 실행으로 00:17:02 UTC에 로그 한 행이 추가됐습니다. 상세 명령과 출력은 docs/worklog.md 및 evidence/를 확인합니다. 예약은 실습 컨테이너 안에만 설치했고 실습 종료 시 서비스를 중지합니다.

실제 정상 경로 검사에서 awk 삼항식의 비교 연산이 출력 리다이렉션으로 해석되는 오류를 발견해 괄호를 추가했습니다. 이후 정상 로그와 25~26% CPU 경고를 동일 환경에서 재검증했습니다. 10MB 회전·최대 10개와 경계값은 별도 QA 로그로 검사했으며 운영 로그를 임의로 크게 만들지 않았습니다.

## 운영 확인과 대응 순서

- 정상 실행 후 echo $?의 0을 확인하고 monitor.log를 tail로 읽습니다. 비정상은 먼저 프로세스 → 수신 포트 → 방화벽 → 예약·권한 순서로 확인합니다. 앱·포트 미검출은 점검 자체 실패로 종료 1이며 즉시 복구 대상입니다. CPU·메모리·디스크 경고와 방화벽 확인 오류는 흐름을 계속하되 첫 시각, 지속 여부, 같은 시간대의 서비스 상태를 확인합니다.
- 임계값은 실습 기준입니다. 단기는 지속 경고의 프로세스·디스크를 확인하고, 중기는 정상 시간대 자료를 모아 환경별 임계값과 보존 기간을 다시 정합니다. 10MB와 최대 10개 정책은 디스크 사용을 제한하면서 장애 전후 로그를 남깁니다. 운영 보존 기간은 실제 로그 증가 속도로 산정합니다.
- 앱 이름·수신 포트를 바꾸는 경우 bin/monitor.sh의 프로세스 검색·포트 조건과 예약 경로를 함께 확인합니다. 별도 네임스페이스의 포트는 그 네임스페이스 안에서 확인해야 하며, IPv6 전용 포트와 IPv4 매핑도 구분합니다. 컨테이너 /proc의 전체 지표와 프로세스별 cgroup 지표를 같은 값으로 비교하지 않습니다.
- 설치 권한은 관리자 작업으로 구분하고, 실행은 필요한 그룹만 읽고 실행할 수 있게 제한합니다. 분 단위 예약 로그 후속 확인은 연속 두 차례를 비교하고, 부하 실험은 시작·해제 시간을 별도 남겨 누적 로그의 경고 시각과 비교합니다.

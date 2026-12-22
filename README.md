# 서버 상태 점검 스크립트

강준권 · 본과정 4-3.
4-1·4-2 전용 컨테이너에서만 실행합니다. 공식 ZIP의 monitor.sh·setup.sh를 읽고 원본을 provided/에 보존했습니다. bin/monitor.sh는 공식 틀의 경로·함수·분기·로그·종료 조건을 채운 구현이며, 공식 틀에 대응하는 구현과 확인 결과는 evidence/template-comparison.md에 정리했습니다. 기존 실습 계정과 /srv/agent-app을 보존하려고 setup.sh를 다시 실행하지 않았습니다.

프로세스와 포트가 없으면 WARNING과 종료 코드 1이며 정상 monitor.log 행을 쓰지 않습니다. 방화벽 비활성·확인 불가는 WARNING을 기록하되 나머지 점검은 계속합니다. CPU는 /proc/stat 전체 CPU의 1초 변화량, MEM은 시스템 (MemTotal-MemAvailable)/MemTotal, DISK는 루트 파일시스템의 사용률입니다. CPU>20%, MEM>10%, DISK>80%일 때만 초과 경고입니다. 컨테이너 /proc 지표는 호스트 전체를 보일 수 있어 cgroup 메모리 사용량과 다르며 원문 요구의 시스템 지표를 사용합니다.

정상 행은 `[YYYY-MM-DD HH:MM:SS] PID:... CPU:..% MEM:..% DISK_USED:..%`이며 app 전체 이름을 pgrep -f로 찾아 15자 이름 제한을 피합니다. 로그는 /var/log/agent-app의 monitor.log와 monitor-warn.log만 사용합니다. 한 줄을 추가하면 10MB(10,000,000바이트)를 넘게 될 경우 추가 전에 회전하고 두 활성 파일을 포함해 최대 10개를 유지하도록 오래된 회전본만 정리합니다. 두 활성 파일과 회전본을 합쳐 10개를 넘지 않게 관리하며 다른 앱의 파일은 정리하지 않습니다.

## 과제 목표와 확인 위치

**서버 점검표를 자동으로 남기는 과정** · 인용문은 코디세이의 과제 목표 원문입니다.

점검 스크립트가 앱의 실행 상태와 컴퓨터의 자원 사용량을 확인한 뒤 무엇을 기록하고 언제 멈추는지 실제 로그로 확인합니다.

### 1. 실행 중인 프로그램과 자원 사용량을 한 줄로 기록하기

> 셸 스크립트로 프로세스, 포트, 리소스 상태를 수집하고 로그로 남기는 흐름을 설명할 수 있다.

**쉽게 이해하기**

프로그램이 살아 있는지, 연결을 받는지, 컴퓨터에 여유가 있는지는 서로 다른 질문입니다. 같은 시각의 결과를 한 줄에 모아 두면 장애 전후를 비교할 수 있습니다.

**구현 원리**

**셸 스크립트**는 터미널 명령을 정해진 순서로 실행하는 파일입니다. `pgrep`으로 앱의 프로세스 번호(PID)를 찾고 `ss`로 15034 포트가 요청을 기다리는지 확인합니다. 이어 CPU·메모리·디스크 사용률을 계산합니다.

**예시와 확인 방법**

CPU는 1초 간격으로 읽은 시스템 전체의 시간 차이로 구합니다. 메모리는 전체와 사용 가능한 양을 비교하고 디스크는 루트 파일 시스템을 확인합니다. 일반 로그 한 줄에서 시각, PID, 세 사용률을 차례로 읽습니다.

**관련 소스코드**

- [실행 상태와 사용량 수집 · `bin/monitor.sh` 44~56줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/bin/monitor.sh#L44-L56)
- [일반 로그 출력 · `bin/monitor.sh` 61~66줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/bin/monitor.sh#L61-L66)
- [시각별 관측값 · `evidence/cron-after.txt` 4~8줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/evidence/cron-after.txt#L4-L8)

### 2. 실패로 종료하는 조건과 경고만 남기는 조건

> 실패로 종료할 항목과 경고만 남길 항목을 나누는 기준을 설명할 수 있다.

**쉽게 이해하기**

종료 코드는 점검이 끝났을 때 다음 프로그램에 알려 주는 숫자입니다. 서비스를 쓸 수 없는 상황은 실패로 알리고, 계속 확인할 수 있는 상황은 경고와 함께 나머지 측정값도 남깁니다.

**구현 원리**

앱 프로세스가 없거나 포트가 열리지 않으면 기본 서비스 조건이 충족되지 않아 경고를 남기고 종료 코드 1로 끝냅니다. 방화벽 상태를 확인할 수 없거나 CPU 20%, 메모리 10%, 디스크 80%를 각각 초과하면 경고를 남기고 나머지 측정은 계속합니다.

**예시와 확인 방법**

앱 중지 실험에서는 `monitor_exit=1`이고 일반 로그가 2행에서 늘지 않았습니다. CPU 부하 실험에서는 26.32%가 경고로 남으면서 같은 시각의 자원 값도 일반 로그에 기록됐습니다. 기준과 정확히 같은 값은 초과에 포함하지 않습니다.

**관련 소스코드**

- [중단과 경고 분기 · `bin/monitor.sh` 57~66줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/bin/monitor.sh#L57-L66)
- [앱 중지 결과 · `evidence/app-stopped.txt` 15~17줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/evidence/app-stopped.txt#L15-L17)
- [CPU 경고 기록 · `evidence/cpu-load.txt` 8~12줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/evidence/cpu-load.txt#L8-L12)

### 3. 매분 자동 점검을 예약하고 실제 실행 확인하기

> 스케줄 실행으로 관제를 주기화하는 방법과 확인 방법을 설명할 수 있다.

**쉽게 이해하기**

예약표는 앞으로 실행하라는 지시입니다. 실제 실행을 확인하려면 손으로 실행하지 않은 다음 분의 시간과 기록 줄 수가 함께 바뀌었는지 봅니다.

**구현 원리**

**cron**은 정해 둔 시간에 명령을 실행하는 예약 도구입니다. 실행 계정의 예약표에 별표 다섯 개와 스크립트의 전체 경로를 등록해 매분 점검하도록 했습니다. 예약 실행은 터미널과 환경이 다를 수 있어 경로와 필요한 설정도 스크립트에 적었습니다.

**예시와 확인 방법**

예약표의 첫 줄을 읽고 이전 기록과 다음 분의 로그를 비교합니다. 00시 16분 44초에 6행이던 파일에 00시 17분 02초 기록이 추가돼 7행이 됐습니다. 등록과 실제 실행을 구분해서 확인할 수 있습니다.

**관련 소스코드**

- [실행 환경 · `bin/monitor.sh` 4~8줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/bin/monitor.sh#L4-L8)
- [예약 전후 비교 · `docs/worklog.md` 18~20줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/docs/worklog.md?plain=1#L18-L20)
- [예약식과 추가된 행 · `evidence/cron-after.txt` 1~8줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/evidence/cron-after.txt#L1-L8)

### 4. 로그 크기와 보관 개수를 제한하는 이유

> 로그 보존 정책이 왜 필요한지 설명할 수 있다.

**쉽게 이해하기**

매분 한 줄만 기록해도 하루면 1,440줄입니다. 현재 기록을 별도 파일로 옮겨 보관하고 오래된 파일 수를 제한하면 새 기록을 쓸 공간을 확보할 수 있습니다.

**구현 원리**

매분 쌓이는 기록을 계속 보관하면 디스크가 가득 차 새 기록을 쓰기 어려워집니다. 다음 줄을 추가하면 파일이 10,000,000바이트를 넘는 경우 기존 파일에 번호를 붙이고 새 파일에 기록합니다. 일반·경고 로그와 보관본을 합해 최대 10개를 유지합니다.

**예시와 확인 방법**

번호를 붙여 옮기는 부분과 오래된 보관본을 정리하는 부분을 확인합니다. 별도 시험 파일에서 `count=10`과 현재 파일·보관 파일의 크기를 대조했습니다. 운영 중인 앱의 다른 로그는 정리 대상에서 제외했습니다.

**관련 소스코드**

- [크기 계산과 파일 교체 · `bin/monitor.sh` 10~20줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/bin/monitor.sh#L10-L20)
- [최대 개수 관리 · `bin/monitor.sh` 33~43줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/bin/monitor.sh#L33-L43)
- [시험용 파일 검사 · `evidence/helper-checks.txt` 1줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/evidence/helper-checks.txt#L1)

### 5. 스크립트 작성자와 실행 계정이 다를 때 필요한 권한

> 스크립트의 소유자와 실행 계정이 다를 때 필요한 권한 조건을 설명할 수 있다.

**쉽게 이해하기**

점검표를 만든 사람과 매일 작성하는 사람이 다를 수 있습니다. 실행 계정에는 스크립트를 읽고 실행하는 권한과 결과를 남길 폴더의 쓰기 권한이 각각 필요합니다.

**구현 원리**

스크립트 소유자는 `agent-dev`이고 예약 실행 계정은 `agent-admin`입니다. 파일 권한 750은 소유자에게 읽기·쓰기·실행을, 같은 그룹에는 읽기·실행을 허용하고 그 외에는 접근을 허용하지 않습니다. 실행 계정은 `agent-core` 그룹을 통해 스크립트를 실행합니다.

**예시와 확인 방법**

실행 계정이 상위 경로를 통과하고 로그 폴더에 쓸 수 있는지도 확인합니다. 방화벽 상태 조회는 비밀번호 입력을 기다리지 않도록 `sudo -n`으로 실행합니다. 권한이 없어 상태 조회가 실패해도 경고가 기록됩니다.

**관련 소스코드**

- [설치 소유자와 실행 계정 · `docs/worklog.md` 11줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/docs/worklog.md?plain=1#L11)
- [실행 계정과 로그 폴더 검사 · `bin/monitor.sh` 4~9줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/bin/monitor.sh#L4-L9)
- [방화벽 상태 조회 · `bin/monitor.sh` 47줄](https://github.com/damagez7788-cyber/codyssey-main-mission-4-3/blob/main/bin/monitor.sh#L47)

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

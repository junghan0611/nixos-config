---
name: oracle-reboot
description: "Oracle 분기 유지보수·계획 재부팅 — 명시 승인, 범위별 정리, 명령별 sudo 권한, 유효기간 있는 실제 OpenClaw 유휴 게이트, 재접속 후 수동 복구·공개면 확인을 단계별로 수행한다. 자동 재부팅기/업데이트기가 아니다. 트리거: oracle reboot, 오라클 재부팅, 분기 정리, 정리하고 재부팅, 재접속 점검, 부팅됐어."
user_invocable: true
---

# oracle-reboot — 정리 → 한 번 재부팅 → 복구 확인

이 리포 전용 운영 절차의 **정본**이다. GLG가 약3개월마다 수동 작업 시간을 잡을 때 사용한다. 달력·uptime 자체는 실행 승인이 아니다. 보안 패치/장애를 분기까지 미뤄도 된다는 뜻도 아니다.

## 0. 경계와 정본

- **Oracle만.** `~/.current-device`의 첫 하이픈 앞 토큰이 `oracle`인지 확인하고 KST 시각을 기록한다.
- **이번 범위를 먼저 말한다:** 상태 조회 / 정확한 삭제 대상 / 재부팅 / 필요한 수동 서비스 복구. 조회 승인을 삭제·재부팅 승인으로 확대하지 않는다. commit/push도 별도다.
- **비목표:** flake update, 새 Nix 구성 적용, 외부 패키지/이미지 갱신, OpenClaw 버전업·DB 이관, auth/scope 변경, 재임베딩, 모델 smoke/prewarm. 필요하면 별도로 판단한다.
- cron·watcher·숨은 helper agent·자동 재시도·자동 롤백을 설치하지 않는다. 긴 작업은 사용자 기본소켓의 보이는 tmux, stdout도 화면에 남긴다.
- 상태 수집 = `../../../scripts/oracle-maintenance-preflight.sh`(`run.sh d`, Oracle 분기). 캐시/GC 정리 = `../../../scripts/diskclean.sh`. **데이터·리포·작업 잔여물의 수명과 provider 가용성 검토** = [기기 공통 데이터 퇴역 절차](../../../docs/data-retirement.md). 이 스킬은 Oracle 재부팅에 그 검토를 연결할 뿐, 별도 삭제 관리자나 전체 home 자동 청소를 만들지 않는다.
- Oracle 호스트·복귀용 Docker 경계는 [ORACLE.md](../../../ORACLE.md), 공개면은 [nixos-config](../nixos-config/SKILL.md) §5, 네이티브 Gateway의 버전별 사실·유휴/복구 계약은 Oracle `~/.openclaw/AGENTS.md`가 맡는다. 소유자 정본을 임의 수정하지 않는다.

## 1. 상태 수집 — 아직 아무것도 지우지 않는다

리포 루트에서:

```bash
bash scripts/oracle-maintenance-preflight.sh
# 목표 구성을 실제로 비교해야 할 때만:
bash scripts/oracle-maintenance-preflight.sh --nix-plan
```

- 실행별 영수증은 `.agent-reports/oracle-maintenance/<KST>.<고유접미사>/`에 보존한다. 디렉터리700·파일600. 진행 중/미검토 영수증을 지우거나 `/tmp`만이 정본이 되게 하지 않는다. 종료 뒤 필요한 결론·출처·검증을 내구 문서에 승격하고 원시 로그/중복 사본의 보존·퇴역을 별도 결정한다. 모든 원시 자료를 무기한 쌓는다는 뜻은 아니다.
- 로그와 정본 소스 사본·해시를 함께 보존한다. `source/`는 당시 바이트의 증거이지 독립 실행/복구용 checkout이 아니다. 재현은 기록한 리포 SHA·변경과 원래 상대 경로를 확인해 진행한다. 토큰·env 전체·세션 원문·auth/config 덤프는 수집하지 않는다. CLI는 기존 인증을 내부에서 사용하게 한다.
- `COLLECTION_COMPLETE`는 **수집 명령 완료일 뿐 서비스 정상/삭제 허가가 아니다.** 실패 unit의 행, 실제 probe, Docker 상태를 읽는다. `ESTIMATE_UNAUDITED`는 정리 dry-run이 일부 du/find 오류를 숨긴다는 뜻이다.
- 기본 수집은 Nix 평가/다운로드를 하지 않는다. `--nix-plan`은 `--offline --no-update-lock-file`이어도 소스 store 복사·평가 캐시 쓰기가 가능하다. store쓰기0/네트워크0을 보장하지 않는다.
- root(Docker/Nix)와 home(봇 상태/사용자 데이터)을 따로 본다. 이미지 논리 크기, narSize, du 합계, reclaimable은 실제 회수량이 아니다.
- Git branch·변경·upstream을 확인한다. main 복귀/pull이 필요하면 변경 보존부터 결정하며 reset/discard하지 않는다. 현재 `system`과 목표가 같으면 재switch를 의식처럼 반복하지 않는다.

### 1.1 분기 데이터·리포·가용성 검토 — 캐시 견적과 별도

preflight의 `Zombie processes by parent`: 한 부모 아래 10개를 넘으면 그 부모가 자식을 거두지 않는 것이다(2026-11-15 geworfen PID 1·init 없음 → emacsclient 963개, `init: true`로 수선). 재부팅으로 덮지 말고 부모와 원인을 적어 담당에게 넘긴다.

기본 preflight의 `DATA_REVIEW_PENDING`은 이 검토가 아직 수동으로 남았다는 표시다. 시스템 수집 성공을 home 전수 조사나 검토 완료로 읽지 않는다. [기기 공통 절차](../../../docs/data-retirement.md)의 읽기전용 명령으로 합의한 루트만 재고, 이번 영수증에 `storage-review.md`로 아래 판단과 근거를 남긴다.

- **실측/예산:** root와 home의 사용자 가용 바이트, 리포별 `.git`/데이터/의존성/빌드·검증물 비중을 구분한다. 심볼릭 별칭·공유 inode의 귀속 크기는 실제 회수량이 아니다. 목표 여유와 주기마다 회수할 양도 다르며 고정 GiB/보존일수를 임의로 만들지 않는다.
- **재현/복구:** 각 후보의 원본성, SHA·원격·미푸시/미커밋/ignored·LFS/annex 콘텐츠 위치, 실제 복구 가능한 사본/재생성 입력과 활성·차용 참조를 확인한다. GitHub 코드가 DB·세션·사진을 복원한다는 뜻은 아니다. SDK 이름의 SQLite/WAL/SHM 사본을 패키지 캐시로 오인하지 않는다.
- **복구점/권한:** 전체 cold 사본·개별 migration bak·로그·import 원문·실행 capture를 분리하고 버전/스키마/이미지와 보존 의도를 연결한다. UID와 읽기전용 모드, 파일과 부모 디렉터리의 쓰기 권한을 구분한다. `.tmp-verify`/`.agent-reports`/`tmp`라는 이름만으로 폐기하지도 영구 보관하지도 않는다.
- **결정/책임:** 상주 / 재생성물 회수 / 이관 / 로컬 얕은 사본 / README만 유지 / 명시적 영구 폐기 중 정확한 집합을 GLG가 고른다. 미확인 항목은 미확인으로 남기고 추가 승인 없이 지우지 않는다. 예산 초과는 담당 리포에 축소 권고를 남겨 로직 소유자와 대응하게 하며 운영자가 기억/인덱스 로직을 대신 설계하지 않는다.
- **가용성/중지:** provider·봇·heartbeat·cron의 운영 중지와 비용 제약을 Oracle `~/.openclaw/AGENTS.md`가 가리키는 네이티브 정본과 승인 범위에서 확인한다. 저장된 primary 이름·과거 성공을 현재 호출 허가로 읽지 않는다. 정지된 레일을 doctor/자동 fallback/모델 prewarm으로 되살리지 않는다. 다른 유료 모델이나 API 키로 대체하지 않는다.

삭제/이관/권한 변경은 위 검토만으로 승인되지 않는다. 재부팅에 데이터 작업 승인이 없다면 **변경 없음**과 후속 판단만 기록하고 원래 부팅·접근·복귀·유휴 게이트를 그대로 지킨다.

## 2. 범위 승인 → 개별 정리 → 실제 전후 비교

삭제 후보는 **정확한 경로/링크 대상·소유자·참조 관계·재생성 방법**으로 제시하고 승인받는다. 어제의 측정/승인 범위가 오늘도 같은지 실행 직전 확인한다.

### Nix

- 현재 system, booted system, 현행 Home Manager, 별도 사용자 profile/crypto, 최소1개 사용 가능한 복귀 세대를 확인·보존한다. 오래된 standalone HM과 현행 NixOS 모듈 HM을 이름만으로 혼동하지 않는다.
- 승인된 root 은퇴 전 링크 대상/보호 대상을 **텍스트/메타데이터로** 기록한다. 링크 복원은 GC 전에는 가능하지만, GC 후 삭제된 store 경로를 링크만 되살려 복구할 수 있다고 말하지 않는다.
- 범위가 root 은퇴라면 **나이/세대 삭제 없는 `nix-store --gc`**를 선택할 수 있다. 명령 exit·실제 `df` 증감·보호 대상 생존을 확인한다.
- `--delete-older-than 14d/30d`는 복귀 세대1개 보존을 보장하지 않는다. 기존 `nix-gc.timer` 다음 시각·규칙도 확인한다. 보호 root/정책 변경이 필요하면 GLG와 결정하며 몰래 timer를 바꾸지 않는다.

### 일괄 정리 도구의 한계

- `diskclean.sh safe/deep`는 **전체 묶음**이다. 부분 승인에는 실행하지 말고 승인된 개별 명령을 쓴다. `--yes`는 승인이 아니다.
- 알려진 Emacs prefix를 제외해도 일반적인 `/tmp` 활성 사용 감지는 아니다. 크기0 init-directory, socket, borrower, 영수증도 보호 대상이다. 오래됐다는 이유로 전체 삭제하지 않는다.
- pnpm store는 라이브 Node/Pi/봇의 마운트된 의존성과 얽힌다. 다른 에이전트가 닫혔어도 우리 세션은 살아 있다. 실행 중 prune하지 않는다.
- Docker는 현재/승인된 복귀 이미지 보존. `prune -a` 기본 금지, dangling도 실행 직전 정확한 집합을 재확인한다. Oracle journal은 선언된1GiB 진단 보존을 유지하며 추가 vacuum하지 않는다.
- 각 명령의 실패를 확인하고 멈춘다. 스크립트 마지막 exit0만으로 중간 실패를 덮지 않는다.

## 3. 재부팅 전 준비 — 유휴 게이트보다 먼저

1. **부트:** current/booted/기본 선택, 실제 kernel/initrd/init 파일과 복귀 엔트리를 확인한다. 같은 kernel 체인과 구성 전체 동일은 다른 주장이다.
2. **접근:** SSH/tailnet·필요시 클라우드 콘솔, GLG의 재접속 방법을 준비한다.
3. **권한은 실제 명령별로:**
   ```bash
   sudo -n -l /run/current-system/sw/bin/systemctl reboot
   sudo -n -ll
   ```
   `sudo -n true` 실패로 reboot까지 불가능하다고 단정하지 않는다. 해당 명령의 `!authenticate`/NOPASSWD를 확인한다. 인증이 필요하면 **같은 보이는 터미널**에서 먼저 로컬 인증한다. 비밀번호를 채팅/스크립트로 받지 않는다.
4. **복구 주체·방법:** 아래 표를 라이브 상태와 소유자 정본으로 확인한다. 프로세스 수명이 길거나 PPID1이라는 이유로 수동/자동을 추측하지 않는다. system unit의 실행 파일도 살아 있는지 본다.
5. **검토 영수증:** §1.1의 검토 결과·명시적 보류/변경 없음·이번 승인 집합과 재현/복구 출처를 `storage-review.md`에 남긴다. 다른 머신의 경로/실측/승인을 복사해 실행하지 않는다. 데이터 이관·annex 도입과 provider 가용성 변경은 재부팅 승인과 별개다.
6. **NEXT:** 마지막 완료 단계, 다음 복구 검사, 절대 영수증 경로, 실행 승인/미승인 경계를 남긴다. 새 실행의700 영수증 디렉터리 `$R`에 `(umask 077; set -C; printf '%s\n' "$(</proc/sys/kernel/random/boot_id)" > "$R/boot-id.before")`로 이전 boot ID를600으로 한 번만 기록한다(기존 파일 덮어쓰기 금지). 재접속 시 이 파일을 먼저 비교하고 덮어쓰지 않는다. 이 모델이 자동 재개된다고 가정하지 않는다. 기록/DM/인증을 게이트 취득 뒤에 길게 하지 않는다.

| 대상 | 확인과 복구 |
|---|---|
| agenda용 Emacs `server` | 현행은 의도적 수동 기동. geworfen/GLG 정본 `~/repos/gh/geworfen/ops/tmux/agent-emacs.sh start`. 정상 데몬을 중복 기동/임의 수선하지 않는다. unit 자동화로 설계를 바꾸지 않는다. |
| Pi용 Emacs/TTY | 필요할 때 GLG/하네스 기존 절차. 모델 자동 재개를 가정하지 않는다. |
| translation-server `:1969` | `systemctl show translation-server.service`로 실제 loaded/enabled/active와 실행 파일을 확인한다. 현행 자동 기동 여부는 실측하며 npm 명령을 발명하지 않는다. |
| 네이티브 Gateway·전용 Cloudflare connector | 각각의 실제 프로세스/리스너와 부팅 뒤 복구 주체를 Oracle `~/.openclaw/AGENTS.md`에서 확인한다. 수동 운용을 자동으로 복구된다고 추정하지 않는다. 기존 Docker 복귀본은 별도 승인 없이 시작하지 않는다. |
| Docker·네트워크 | docker enabled·컨테이너 restart policy, tailscaled 등의 실제 상태를 기록한다. restart와 recreate를 섞지 않는다. |

## 4. 최종 유휴 게이트와 재부팅 — 끊지 않고 같은 셸에서

1. §3의 접근·복귀 절차와 명령별 권한, 영수증 디렉터리, 현재 boot ID와 미실행 상태를 확인한다. 인증이 필요하면 **유휴 게이트 취득 전에** 같은 TTY에서 준비한다.
2. 네이티브 Gateway를 **먼저 정상 종료하도록 승인받았으면**, 소유자 절차로 정확한 인스턴스의 활성 턴·상태 쓰기·실행 중이거나 임박한 예약을 확인한 뒤 종료한다. 종료한 PID와 리스너 해제를 영수증에 남기고, 재부팅 직전에도 재기동되지 않았는지 같은 셸에서 확인한다. 확인된 정지 상태에서는 suspend 없이 승인된 reboot를 한 번 요청할 수 있다. 비정상 종료·활성 상태 불명·재기동 발견 시 중단한다.
3. 네이티브 Gateway가 실행 중이면 **그 버전·그 인스턴스에 대해 소유자가 검증한 suspend·resume 절차**로 실제 유휴를 입증한다. “봇이 방금 턴을 끝냄”, HTTP health, 정지한 Docker의 상태는 증거가 아니다. 네이티브에서 검증된 방법이 없거나 비활성/정지 여부가 불명확하면 **재부팅하지 않는다**. Docker 유휴 예시는 [고정 이력](../../../docs/openclaw-legacy.md)이며 현재 Gateway를 대신하지 않는다.
4. suspend 경로에서는 private 영수증에 요청/응답, requestId, 받은 suspensionId와 만료를 덮어쓰지 않고 보존한다. `ready`, 정수 activeCount 0, 빈 blockers, 유효한 suspensionId 및 현재 시각 기준 남은 TTL이 **측정한 종료 예산(최소 60초)보다 길다**는 조건을 모두 확인한 때만, 같은 셸에서 바로 승인된 `sudo -n /run/current-system/sw/bin/systemctl reboot`를 한 번 요청한다. 검증과 요청 사이에 모델 턴·작업·설명을 끼우지 않는다.
5. busy, unknown, 파싱/명령 실패, 짧은 TTL이면 reboot하지 않고, 자신이 취득했을 수 있는 hold의 상태·ID를 확인해 소유자 절차로 해제한다. 강제 중단이나 맹목 재시도는 없다.
6. 시도 직전 시각과 반환 시 exit를 별개로 기록한다. 단절·exit 0은 실제 새 부팅 증거가 아니다. 결과 불명은 재접속해서 §5부터 확인하고, 승인된 재시도도 이전 hold/부팅을 판독한 뒤 새 영수증으로 시작한다.

## 5. 재접속 — 이전 단계 재실행 말고 먼저 실측

1. 이전 boot ID와 `/proc/sys/kernel/random/boot_id`를 비교한다. 새 부팅인지, current/booted·kernel·기본 엔트리가 계획과 맞는지 확인한다. 오래된 background 완료 통지는 이미 끝낸 GC/reboot를 반복할 이유가 아니다.
2. system/user failed unit과 Docker 기동/health를 확인한다. 네이티브 Gateway·전용 connector는 합의한 방식으로 복구하고 실제 리스너·인증된 RPC·Access 경계를 확인한다. `/health`만으로 정상이나 hold 해제를 추정하지 않는다. 자신이 취득한 hold는 런타임 소유자 정본에 따라 판독하고 필요하면 해제한다.
3. Emacs `server` absent가 예상이면 승인된 소유자 정본으로 기동한 뒤:
   ```bash
   timeout 8 emacsclient -s server --alternate-editor=false --eval '(+ 1 1)'
   ```
   자동 daemon 기동 없는 probe다. 무응답/새 설정 문제가 있으면 geworfen 담당과 조율하며 여기서 daemon/config를 임의 수선하지 않는다.
4. 그 다음 [nixos-config §5](../nixos-config/SKILL.md)의 공개 URL 전체·comments ping. map302와 comments루트404는 정상 기대값이다. agenda 검사만 먼저 해서 Emacs 수동 기동을 새 장애로 오판하지 않는다.
5. translation-server 등 자동 서비스의 복귀를 확인한다. OpenClaw의 전후 오류·대기/미완료 턴은 네이티브 소유자 절차에서 읽기 전용으로 확인한다. 구 Docker 전용 turnwatch로 판정하지 않는다. 과거 실패 행을 새 부팅 장애와 구분하고 private 원문을 덤프하거나 DB를 수선하지 않는다.
6. root/home 사용자 가용 바이트와 재시작 수를 다시 기록한다. startup ELOOP 등 오류가 있었으면 영향·복구·현재 안정성·미해결 원인을 분리해 적는다. **재시작 수가 계속 증가하거나 RPC가 정한 deadline 안에 응답하지 않으면 정상 완료로 닫지 않고 멈춰 GLG와 판단한다.** 건강 대기 deadline 초과나 이 판단은 추가 restart/recreate/rollback 허가가 아니다. 실제로 나중에 healthy가 됐다면 읽기전용 검증으로 이어가며 실패 영수증을 성공으로 덮지 않는다. timeout 난 Docker exec도 명령/잔여 실행/설정·파일의 실제 결과를 확인하기 전 재실행하지 않는다.
7. 부팅 전의 **운영 중지 상태**가 유지되는지 provider enabled/status, 해당 계정·heartbeat·cron 메타데이터를 확인한다. 새 유료 레일을 택하거나 모델 호출로 검증하지 않는다. 삭제/이관한 자산과 보존한 원본·실행 의존성·복구점, README 퇴역 표지와 복원 출처를 전후 대조한다. 캐시가 재생성됐으면 숨기지 않고 정상/피크 예산에 반영한다.

**종료 조건:** 계획한 부팅 확인 + 필수 서비스 복구 + 전체 공개면 기대 상태 + Gateway RPC/재시작 안정 + 영수증/NEXT 갱신. 실제 봇 동작은 다음 자연 대화/자동화로 관찰한다. 임의 smoke/prewarm 모델 턴은 만들지 않는다. 오래 걸려 GLG가 자리를 비웠다면 완료/판단 필요 사건당 DM1회, 보고 있는 동안은 채팅으로 답한다.

## 6. 갈무리와 다음 단계

- 완료한 GC/재부팅을 반복하지 않도록 NEXT 현재 좌표를 닫는다. 남은 home 공간, 복귀 보존 정책, 미관찰 자연 동작은 별도 상자에 둔다.
- OpenClaw 다음 릴리즈는 **별도 읽기 전용 검토부터** 시작한다. 호스트 재부팅 승인이 이미지 pull/스키마 이관/인덱스 초기화 승인은 아니다.
- 사전 수집 코드가 바뀌면 `python3 -B scripts/test-oracle-maintenance-preflight.py`와 `bash -n`을 먼저 수행한다. 합성 fixture 통과를 실서비스 정상 증거로 확대하지 않는다.

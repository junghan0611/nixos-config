# NEXT — 18-openclaw-native (OpenClaw Gateway를 Docker 없이 네이티브로)

> 브랜치 레인 핸드오프. 정본은 [#18](https://github.com/junghan0611/nixos-config/issues/18) 본문과 스레드다. 본문과 스레드가 어긋나면 스레드가 이긴다.
> 이 파일은 머지 전에 지운다. 지속 사실은 ORACLE.md·docs로 옮긴다. main `NEXT.md`(#17 정정, GLG 미커밋)는 이 레인과 별개다.
> 이 브랜치의 push는 설계 체크포인트다. 운영 승인이 아니다.

# RAIL — 현재 좌표

- [x] **1. R1 격리 리허설** — 같은 11.10 앱·상태 사본, bwrap, 네트워크 없음. 통과(2026-11-29 08:50)
- [x] **2. R2 준비 1차** — 유닛 초안·preflight·R2-pre·역방향 단일 writer (2026-11-29 19:50, [댓글](https://github.com/junghan0611/nixos-config/issues/18#issuecomment-7254564243))
- [ ] **3. 전제 복구 + 결정** ← CURRENT: 20:30 Auto-B 실제 결과 확인 → 스킬 경로 복구 창(D10) → D2/5/6/7/11/12/13 결정 반영
- [ ] **4. 컷오버(R2 본전환)** ← PAUSED: 3 미완료, GLG 창 승인 필요
- [ ] **5. 안정 관측 → 재부팅 별창 → 퇴역 정리 → 11.12 별건** ← PAUSED: 4 뒤

현재 좌표: 2 완료 → 3 진행(Auto-B 결과 대기) → 4·5 보류

# NOW

- Current: 네이티브 유닛 초안은 이 브랜치에만 있다. 기본은 비활성이고 main에 머지하지 않았다. 라이브는 18:39에 recreate한 컨테이너(같은 이미지 `67683ca9`, 절대경로 entrypoint override)로 healthy다. 다만 `~/.claude/skills` footgun 때문에 컨테이너 안 PATH 조회와 claude-cli 스킬이 ELOOP 상태다.
- Next:
  1. 20:30 Auto-B가 실제로 끝났는지 본다: `docker exec openclaw-gateway node openclaw.mjs cron runs --id e94ed49d-847e-4c1e-b127-c914171d5c5b --limit 3 --sort desc --json` → `runAtIso` 20:30, finished, delivered 여부와 오류(ELOOP·스킬 미로드)를 기록한다.
  2. GLG가 있는 창에서 스킬 경로를 복구한다(아래 「D10 절차」). 검증이 통과해야 다음으로 간다.
  3. 결정 D2/5/6/7/11/12/13을 모아 `modules/openclaw-native.nix`에 반영한다 → eval·`systemd-analyze verify`·preflight 재실행.
- Blocker: 권한(GLG 결정·sudo switch). 환경 블로커는 없다.
- Read: #18 본문 「현재 좌표」·D 목록, 댓글 R1(…7247710000)·R2 준비 1차(…7254564243), `modules/openclaw-native.nix`, `ORACLE.md` 「`~/.claude/skills` footgun」.
- Do not touch:
  - main `NEXT.md`는 스테이징하지도 고치지도 않는다.
  - `docker compose up`·recreate·prune을 하지 않는다.
  - 라이브 상태 DB·`openclaw-agent.sqlite`를 직접 쓰지 않는다.
  - R1/R2 산출물과 cold 백업을 승인 없이 지우지 않는다.
  - 11.12를 이 컷오버와 섞지 않는다.

# 정지선 — 순서와 각 단계의 검증·승인

각 단계는 앞 단계의 검증이 통과하고 GLG가 승인한 뒤에만 연다. "운영"이라고 적힌 단계는 GLG가 있는 창에서만 한다.

## A. Auto-B 결과 확인 (읽기 전용)

- 검증: 20:30 run이 finished·delivered인가, 실패했다면 ELOOP·스킬 때문인가.
- 정지선: 결과를 #18에 기록하고 GLG에게 보고한다. 복구는 별도 창에서 한다.

## B. D10 스킬 경로 복구 (운영, 별도 창)

원인(실측 2026-11-29):
- 호스트 `~/.claude/skills`가 agent-config/skills를 가리키는 심볼릭 하나다.
- compose의 중첩 bind `config/claude-skills → /home/node/.claude/skills`가 그 심볼릭을 따라가, claude-skills를 거울 경로 `/home/junghan/repos/gh/agent-config/skills` 위에 마운트한다.
- claude-skills 항목들은 그 거울 경로를 가리키는 절대 심볼릭이라, 마운트 뒤 각 항목이 자기 자신을 가리킨다(ELOOP).
- PATH 맨 앞 skill 디렉터리들이 이 경로를 지나므로 glibc execvp식 조회(`env node`, node spawn)가 실패한다.
- systemd도 똑같이 해석한다(사용자 유닛으로 실측).

절차 초안:
1. 유휴 게이트: 활성 봇 턴이 없고 예약 job이 가깝지 않은지 확인한다(`openclaw-update` 스킬 점검 스크립트 참조).
2. `~/.claude/skills.new`를 실 디렉터리로 만들고, `agent-config/skills/*`마다 per-skill 심볼릭을 건다. 개수가 지금 링크 대상과 같은지(50) 확인한다.
3. `mv -T ~/.claude/skills.new ~/.claude/skills`로 원자 교체한다(rename이 심볼릭을 대체). 되돌리기는 `ln -sfn` 원복이다.
4. `docker restart openclaw-gateway`(recreate 아님). entrypoint가 `doctor --fix`를 다시 돌린다.
5. 검증:
   - Doctor가 끝나고 healthy·RPC ok인가
   - 컨테이너 안에서 `ls -L /home/junghan/repos/gh/agent-config/skills/bibcli`가 되는가
   - `env node --version`이 되는가
   - `/home/node/.claude/skills/*/SKILL.md` 34/34를 읽을 수 있는가
   - 호스트 Claude Code의 스킬 목록이 그대로인가

관찰만(행동 없음): claude-skills에 `.trash/`·`synced/`가 18:41에 새로 생겼다(라이브 컨테이너가 쓴 것으로 보임).

## C. 결정 반영 (코드, 이 브랜치)

| D | 내용 | 현 제안 |
|---|---|---|
| D2 | 권한 모델. 네이티브는 호스트 loopback 전용 서비스 8개(브라우저 디버그 포트·동기화 GUI·RDP·터널 metrics·docker 서비스 둘 등)에 새로 닿는다 | 운영자 계정 + 하드닝. loopback은 수용 또는 전용 수신 주소 + `IPAddressDeny=localhost` |
| D5 | node·도구 | 시스템 `nodejs_24`(24.22.3 / SQLite 3.53.3) + `restartIfChanged=false`. claude 2.1.332(이미지 2.1.322) 단일화 여부. yt-dlp·jsonschema는 같은 버전 |
| D6 | 공개면 | Tailscale Serve용 `trustedProxies`에 `127.0.0.1/32` 추가(필수, 추가만이라 컨테이너에 무해). `claw.*`는 유지(bind lan + Caddy 출처만 여는 방화벽 + Caddy 업스트림 변경·reload) 또는 은퇴(bind loopback) |
| D7 | entwurf 책상 | host→책상 shim의 `docker exec`(`users/junghan/modules/openclaw-entwurf.nix:21`)를 직접 CLI로, 책상→host SSH `from="172.26.0.2"`(`machines/oracle.nix:70`)를 로컬 래퍼로 바꾼다. 컷오버 switch에 함께 묶인다 |
| D10 | 스킬 경로 복구 | 위 B. 네이티브 preflight도 이게 풀려야 기동한다 |
| D11 | compose `.env`의 `$VAR` 참조 3줄 | literal로 바꾼다(compose 결과가 같아 config-hash 불변 확인). systemd `EnvironmentFile`은 펼치지 않는다(25키 해시 비교 실측) |
| D12 | 앱 영구 위치 | nix store 경로(sudo 불필요, 시스템이 GC root) / `/var/lib/openclaw-native/app-2026.11.10`(sudo 1회). `/var/tmp`는 `Q /var/tmp 30d`라 쓸 수 없다 |
| D13 | 18:39 compose override | 파일로 고정할지(openclaw-config). 지금은 GLG 명령에만 있다 |

- 반영 뒤 검증: off일 때 유닛 0개 / on일 때 빌드 + `systemd-analyze verify` / preflight 재실행 / 필요하면 R2-pre 재실행(`~/openclaw/backups/native-rehearsal-20261129/bin/r2pre-launch.sh`, cron 끔).
- `native.env`(0600, 비공개)에 GOG_ACCOUNT를 넣는다. compose `environment:`에만 있고 `.env`에는 없다.

## D. 컷오버 (운영, GLG 창 승인)

전제: B 통과, C의 결정이 반영된 커밋, 앱이 영구 위치에 있음, `native.env` 존재, `trustedProxies`에 `127.0.0.1/32` 추가. 창은 예약 job과 거리가 있어야 한다. 정지 구간이 예약 시각을 넘으면 네이티브가 기동 직후 catch-up을 돌린다(R2-pre 실측). switch·dockerd 재시작과도 겹치지 않는다(`live-restore=false`).

1. 유휴 게이트(`gateway.suspend.prepare` 또는 실제 턴 0 확인).
2. `docker update --restart no openclaw-gateway` → `docker stop openclaw-gateway`. 정상 정지를 확인한다.
3. owner lease 0행을 확인한다. 남아 있으면 `openclaw gateway recover-lock --json` → `--confirm <fingerprint>`.
4. cold 백업 v40/v42를 새로 뜬다. 기존 cold B는 11.8 스키마 전용이다(Sol). 정지 상태 사본 + `quick_check`.
5. `services.openclawNative.enable = true`로 `sudo nixos-rebuild switch`. 유닛이 `wantedBy`로 기동한다. preflight가 footgun·앱·컨테이너 상태를 확인한다. 거부되면 StartLimit 3회/600초에서 멈춘다.
6. 검증:
   - health·RPC
   - Telegram 계정 connected
   - cron 6개 id·다음 실행시각
   - memory meta(bge-m3 1024d)
   - 상태 심볼릭 3개가 `/app`을 가리키는지
   - ELOOP 없음
   - 책상 왕복(D7)
   - Tailscale Serve UI·Android 노드
   - `claw.*`(D6)
7. 정지선: 봇의 자연 실행(깨움 1–2주기, Auto-B 포함)을 관측한다. 이전 맥락을 회상하고 자기 기록을 이어 쓰는지 본다(#18 수용 기준 댓글). UI·RPC 정상만으로 성공을 선언하지 않는다.

복귀(실패 시):
1. `systemctl stop openclaw-gateway` + 유닛 비활성(switch revert 또는 mask).
2. `docker update --restart unless-stopped` → `docker start openclaw-gateway`. recreate하지 않는다.
3. entrypoint Doctor 종료와 RPC ok를 확인한다. 기존 ID로 `docker start`해도 Doctor `--fix`가 돈다. marker는 capture만 건너뛴다.
4. 스키마가 바뀌었으면 4의 cold 백업으로 돌아간다.
5. 컨테이너를 잃었으면 recreate에 18:39 override 조건(절대경로 tini entrypoint, init true)이 필요하다. plain compose up은 해시가 달라 금지다(D13).

## E. 이후 (각각 별도 창)

- 재부팅 별창: 네이티브가 안정된 뒤 `oracle-reboot` 스킬로 한다. 검증: 네이티브 자동 기동, 컨테이너 정지 유지(restart no), Tailscale Serve, emacs 소켓(없어도 기동하는 `-` bind).
- 퇴역 정리(D8): 안정 관측 뒤 집합 승인으로만 한다. 후보(`/` 기준):
  - OpenClaw 이미지 11.10·11.8 + base, 약 6.1G
  - 컨테이너 쓰기층(Doctor capture 337M 포함)
  - cold 백업(11.10 컷오버분 1.2G, 11.3 빈 디렉터리)
  - R1/R2 산출물 `/var/tmp/openclaw-native/`: 앱 1.5G, 상태 사본 1.8G(비밀 포함, 우선 후보), r2root·r2-fake-claude·r2pre-out
  - nix store 리허설 경로
  - `/home` 회수는 0이다. 상태는 원래 `/home`에 있다.
- 11.12(D9): 네이티브 11.10이 안정된 뒤 따로 한다. 릴리즈 노트·계보·스키마·핫픽스 v6 적용성·복귀점을 검증한다. 컷오버·재부팅과 한 창에 묶지 않는다.

# Docker 의존 지도 — 컷오버가 끊는 것

- 설정
  - `openclaw.json`의 `gateway.bind=lan`. 유닛은 `--bind`로 덮는다.
  - `trustedProxies`가 브리지 대역 + 브리지 게이트웨이 /32다(D6).
  - `controlUi.allowedOrigins`에 `claw.*`가 있다.
  - compose `ZOTERO_TRANSLATION_SERVER`가 브리지 주소다. 유닛은 `127.0.0.1:1969`로 바꾼다.
  - `/etc/gitconfig` bind는 유닛에서 `GIT_CONFIG_SYSTEM`으로 대체한다.
  - `.env` `$VAR` 확장(D11), GOG_ACCOUNT(`native.env`).
- 공개면
  - Tailscale Serve → `127.0.0.1:18789`. 대상은 그대로지만 출처가 loopback이 된다.
  - Caddy `claw.*` → docker DNS `openclaw-gateway:18789`(D6).
  - 호스트 방화벽 컨테이너 /32 → 1969는 전환 뒤 불필요하다.
- 책상: shim `docker exec`, SSH `from=` 컨테이너 /32(D7).
- 도구(이미지 `/usr/local/bin`)
  - claude 2.1.322
  - `summarize-bot` 래퍼 → 유닛 compat bin
  - yt-dlp·jsonschema → 호스트(같은 버전)
  - `bb`·emacs-nox store bind → 호스트
  - `openclaw`·`fdfind`·`nodejs` 별칭 → compat bin
  - 호스트에 없는 것: pip·yarn(봇 사용 여부 미확인)
- 경로
  - compose volumes 목적지 1:1(HOME=`/home/node`, `/home/junghan/...` 거울 포함, `/run/user/1000/emacs → /run/emacs`)
  - 앱은 `/app`(상태 심볼릭 3개가 가리킴)
  - compose의 `self-tracking-data` 자기 bind는 상위 bind가 덮어 생략한다
  - 컨테이너 쓰기층에만 있던 `.claude.json`·`.cache/openclaw`·`.local/state/gh`는 tmpfs다(recreate와 동등)

# 단일 writer·복귀점·Doctor — 실측 요약

- 정방향(R1): 컨테이너가 잡은 lease가 따라온 사본에서 네이티브가 95초 대기 뒤 자동 회수를 거부했다. `recover-lock` 확인 → `--confirm`으로 회수했다.
- 역방향(R2-pre): 네이티브가 잡은 사본에 임시 컨테이너(`--rm`, 네트워크 없음)를 붙였다. entrypoint Doctor가 95초 뒤 "cannot verify Gateway ownership"으로 rc=1 종료했고 네이티브는 계속 정상이었다. restart 정책이 `no`가 아니면 이것이 재시작 루프가 된다.
- preflight 단일 writer 판정: 가짜 docker로 7개 상태를 시험했다(없음/실행/재시작/정지+unless-stopped/정지+no/daemon 불통/inspect 실패). 기대대로였다.
- 부팅 순서: 유닛 `After=docker.service`, preflight가 판정한다. 실제 재부팅 관측은 E에서 한다.
- Doctor: 컨테이너 entrypoint는 매 기동마다 `doctor --fix --non-interactive`를 돌린다(`docker-entrypoint.mjs` 71–140). 네이티브 유닛은 돌리지 않는다(고정 11.10 바이트, upstream 네이티브 관례).

# RECENT

- [2026-11-29 19:50] R2 준비 1차.
  - 유닛 초안(이 브랜치): off일 때 유닛 0개, on일 때 빌드·verify 통과.
  - R2-pre 2차(사본, 네트워크 없음, cron 끔, 빈 루트 + footgun 고친 형태 흉내): health 23초, 종료 36초, 깨움 경로 6개 존재, 도구 30개 해석, 비밀·소켓·sudo 차단.
  - `.env`는 실제 유닛 형태에서 두 별칭 모두 차단을 따로 실측했다.
- [2026-11-29 18:39] GLG: Oracle switch(rc 4, 새 세대 활성, node 24.22.3 / SQLite 3.53.3). 직후 컨테이너 ELOOP가 나서 절대경로 entrypoint override로 recreate했고 healthy다.
- [2026-11-29 08:50] R1 통과. 산출물은 `/var/tmp/openclaw-native/`에, 비공개 영수증은 `~/openclaw/backups/native-rehearsal-20261129/`에 있다.

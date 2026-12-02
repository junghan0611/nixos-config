---
name: nixos-config
description: "NixOS 호스트 운영 — 디바이스 식별, run.sh, rebuild와 rollback, Oracle 호스트·SSH·RDP·디스크·공개면과 재부팅 승인 경계. 네이티브 OpenClaw 내부 작업은 Oracle의 ~/.openclaw/AGENTS.md로 라우팅한다."
user_invocable: true
---

# nixos-config — 오퍼레이터의 운영 면

Repo: `~/repos/gh/nixos-config` (심볼릭 → `/home/junghan/nixos-config`, 같은 real dir).
멀티 디바이스 NixOS와 Oracle 호스트의 운영 반사신경을 담는다. 운영판·모델·업데이트 기준은 이 문서에 복제하지 않는다.

> ⚠️ 이건 generic NixOS 문서가 아니다. **이 repo 오퍼레이터의 핸드북**이다.
> 실사용자(가족 포함)가 oracle 봇에 의존한다 — oracle 작업은 service reliability 작업이다.

## 0. 자리 인식 먼저 (correctness starts here)

어느 디바이스인지 모르면 아무것도 하지 마라. SessionStart hook이 `device=`/`time_kst=`를 준다.
안 보이면:
```bash
cat ~/.current-device
TZ='Asia/Seoul' date '+%Y%m%dT%H%M%S'
```
`run.sh` normalization: `oracle-nixos` → `oracle` (첫 `-` 앞 토큰 = flake profile 이름).

**핵심 분리 원칙**: `oracle`이 아니면 OpenClaw를 볼 필요가 없다. oracle/openclaw 작업이 아니면
`ORACLE.md`를 열지 마라 — `AGENTS.md`만으로 충분하다.

## 1. 문서 라우팅 — 뭘 열까

| 작업 맥락 | 펼칠 문서 |
|---|---|
| **home 데이터·리포 퇴역·작업 잔여물 정리** | → `../../../docs/data-retirement.md` — 기기 공통 실측/분류/승인/복원 표지의 정본. `.tmp-verify`·`.agent-reports`를 이름만으로 일괄 삭제하지도 무기한 보관하지도 않음. 예산 초과는 운영자 권고 → 담당 리포/로직 소유자의 축소안 → 필요시 승인된 로컬 퇴역·README 표지 |
| **Oracle 정리·계획 재부팅·재접속 점검** | → **`oracle-reboot` 스킬** — 승인·실유휴게이트·권한·복구 순서의 정본 |
| **네이티브 OpenClaw 설정·자동화·버전업** | Oracle `~/.openclaw/AGENTS.md` — 런타임 소유자 정본 |
| **Oracle 호스트, SSH·connector·Docker 복귀 경계** | [ORACLE.md](../../../ORACLE.md) |
| thinkpad 로컬 AI (Ollama) | `THINKPAD.md` |
| nuc/laptop 일반 NixOS | `AGENTS.md` + 표준 NixOS 흐름 |
| 지금 무슨 상태인가 | `AGENTS.md` (날짜 박히면 → ROADMAP로 이관 신호) |
| 앞으로 할 일·후속 검증 | `NEXT.md` (끝난 항목 지우고 새 후속 추가) |
| 어떻게 여기까지 왔나(버전·결정 이력) | `ROADMAP.md` |

## 2. run.sh — 오퍼레이터 엔트리

사람+에이전트 공용 인터페이스. 이미 `run.sh` 경로가 있는 작업이면 중복 만들지 말고 확장하라.
범위: flake update, rebuild/switch/rollback, cleanup, Oracle host/RDP 서비스. Docker OpenClaw의 이전 메뉴는 [복귀용 색인](../../../docs/openclaw-legacy.md)을 참고한다. 네이티브 메뉴는 `~/.openclaw/run.sh`다.

`br` 쓰지 마라. rigid tracker 대신 **agenda 스탬프**를 쓴다(이 repo 선호).

## 3. 표준 rebuild / rollback (nuc/laptop/thinkpad)

```bash
sudo nixos-rebuild switch --flake .#<profile>   # profile = oracle|nuc|laptop|thinkpad
```
문제 시 rollback: `run.sh` 또는 `sudo nixos-rebuild switch --rollback`. NixOS는 generation이
롤백 표면이다. 디스크 여유 부족하면(oracle 특히) 정리부터 — 먼저 `scripts/diskclean.sh safe --dry-run`으로 재고,
여유가 부족할 때만 `run.sh C)` deep을 검토한다. 단 Oracle 분기 유지보수는 **`oracle-reboot` 스킬**과 `run.sh d)`가 우선이다. safe도 전체 묶음·나이 기반 세대 삭제이므로 부분 승인에 실행하지 않는다.

## 4. Oracle 호스트와 런타임 경계

- [ORACLE.md](../../../ORACLE.md)는 Node/PATH·SSH·connector·복귀용 Docker 자산을 맡는다. 정확한 Gateway 버전·모델·자동화·배포 절차는 Oracle의 `~/.openclaw/AGENTS.md`부터 읽는다.
- 기존 `~/openclaw`와 `docker/openclaw/`는 Docker 복귀본/참조본으로 유지한다. 설정·DB·secret을 새 `~/.openclaw`에 복제하거나 Docker 서비스와 네이티브를 동시에 기동하지 않는다. 정지 보존은 폐기 승인이 아니다.

## 5. 반사신경 — 다시 당하지 말 것

- **공개면 변경 = 관련 URL과 인접 서비스 확인.** 경로·인증 경계·정상 코드를 먼저 확인하고, 공개면이나 공유 Caddy/Cloudflare 설정을 바꿨으면 대상과 인접 서비스의 전후 상태를 모두 기록한다.
  - Caddy: `agenda`, `analytics`, `ax`, `forge`, `ha`는 200, `map`은 Access 정책상 302, `comments`의 루트 404는 정상이며 `/api/v1/ping`으로 확인한다. 기준은 승인된 변경에 따라 재대조한다.
  - Caddy 밖: `aionsclubs.org` Cloudflare Tunnel도 별도로 확인한다. 이전 `claw.junghanacs.com` 및 Tailscale Serve 루트는 OpenClaw 복구의 양성 기대값이 아니다.
  - OpenClaw 전용 Access/connector와 인증된 Gateway 상태는 런타임 소유자 절차를 따른다. 비인증 redirect/health만으로 UI·WS·RPC를 정상 판정하지 않는다.
- **계획 재부팅·재접속 복구는 [oracle-reboot](../oracle-reboot/SKILL.md)**가 정본이다.
- **ax.junghanacs.com = 첫 static vhost(관리 대상)**: 기존 6개는 `reverse_proxy`지만 ax는
  백엔드 없이 caddy `file_server`가 `/srv/ax`(호스트 `docker-data/ax` ro 마운트)를 직접 서빙.
  web root는 junghan0611 repo `apply/ax make publish`가 채운다(재시작 불요, 즉시 라이브·leak
  gate 유일 관문). **compose 볼륨 추가/제거는 `restart` 아니라 `up -d --force-recreate`**.
  향후 umami/remark는 정본에 스니펫으로(caddy 주입 금지). ax 요청은 이 레인이 대응.
- **agenda 000 ≠ caddy**: `agenda.junghanacs.com`(geworfen)은 호스트 emacs `server` 데몬에
  의존한다. 데몬 hang이면 caddy와 무관하게 agenda 000. `emacsclient -s server --eval '(+ 1 1)'`
  타임아웃이면 데몬이 근인. 복구는 **geworfen 담당자에게 entwurf 핸드오프** — 호스트 데몬을
  nixos-config에서 직접 만지지 마라.
- **Caddyfile 편집 후 reload 아니라 `docker restart caddy`**: single-file bind-mount inode
  함정 — atomic rename이 새 inode를 만들어 `caddy reload`가 "unchanged"로 무시한다. 재시작 후
  `docker exec caddy grep <domain> /etc/caddy/Caddyfile`로 컨테이너가 새 내용을 보는지 확인.
- **디스크 보수적으로** — oracle storage 압박의 첫 수는 `run.sh d)` 사전 점검과 영수증 보존이다.
  `oracle-reboot` 스킬에 따라 범위별 승인 후 개별 명령으로 실행한다. safe도 전체 묶음이며
  14일 조건은 복귀 세대1개 보존을 보장하지 않는다. 전체 safe/deep 대상 승인이 있을 때만 실행한다(`docker system df` 명목치 ≠ 실 회수량, builder prune이 본 회수원). safe의 `--yes`는
  스크립트 확인만 넘긴다. root GC 같은 `sudo` 단계는 명령별 권한에 따라 비대화형 실패가 날 수 있으므로,
  출력의 실패를 확인하고 필요하면 visible terminal에서 sudo 인증 후 처리한다. 현재 journal은
  선언적 1GiB 상한으로 사후 진단 여지를 보존한다.

## 6. 커밋 / 릴리즈 규율

- 커밋 전 `commit` 스킬, 릴리즈 전 `tag-release` 스킬. 로그 깨끗하게(“Generated with Claude”·
  Co-Authored-By 금지). 에이전트는 commit workflow에서만 커밋, **push는 GLG**.
- **git-hooks 안전벽** (global `core.hooksPath`): 공개 repo(`junghan0611/*`·`junghanacs/*`)
  added line의 **정체성 용어** + 모든 repo의 **secret**를 차단. nixos-config는 공개 repo다 —
  실제 이메일/비번/토큰을 커밋 다이어그램에 넣지 마라(실파일은 gitignore, 템플릿은 플레이스홀더).
  `AGENT_ALLOW_UNSAFE_COMMIT=1`·`--no-verify`·`core.hooksPath` 변경 **금지**(GLG 명시 예외만).
- 막히면: hook 출력 읽고 → 다이어그램에서 용어/secret 제거(private은 `PRIVATE.md`/`.env.local`
  또는 플레이스홀더) → 재스테이지 → 재시도. false positive 같으면 멈추고 hook 출력 그대로 보고.
- push 후 agenda 스탬프(commit/release 스킬 규약).

## 7. 영속 사실이 사는 곳 (썩는 문서 말고)

| 사실 | 집 |
|---|---|
| 현재 운영 상태 | `AGENTS.md` |
| 다음 할 일·후속 검증 | `NEXT.md` (완료분은 지우고 ROADMAP으로 흘림) |
| 버전·업그레이드·운영 결정 이력 | `ROADMAP.md` |
| Oracle 호스트 핸드북 | [ORACLE.md](../../../ORACLE.md) |
| 네이티브 OpenClaw 운영 및 이력 | Oracle `~/.openclaw/AGENTS.md` |
| Docker 운영의 고정 이력 | [Docker 색인](../../../docs/openclaw-legacy.md) |

이 스킬 자체(`.claude/skills/nixos-config/SKILL.md`)는 **양쪽 하네스가 읽는다**: Claude Code는
`.claude/skills/`를 네이티브로, pi는 `.pi/settings.json`의 `["../.claude/skills"]`로. 스킬을
고치면 두 하네스에 동시에 반영된다 — 커밋해서 다른 기기로도 펼친다.

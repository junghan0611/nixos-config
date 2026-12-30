# Changelog

이 NixOS 설정의 주요 변경 기록.

`v2026.5.31`부터 **CalVer 날짜 태그**(`vYYYY.M.D`, 선택적 `-beta.N`/`-rc.N`)를 쓴다 —
이 repo는 버전 라이브러리가 아니라 재현 가능한 인프라라, 의미는 날짜가 담는다.
아래 `0.1.0`~`0.3.2`는 이전 SemVer 이력으로 그대로 보존한다. 서사(왜/어떻게)는
[ROADMAP.md](ROADMAP.md)에, 이 파일은 "무엇이 바뀌었나" 로그다.

## Unreleased

## v2026.12.30 — KakaoTalk on Cyborg and shared tools

- Added a Cyborg-only [KakaoTalk installer and launcher](scripts/cyborg-kakaotalk.sh) using Nixpkgs Wine WoW64 and a pinned official Windows installer. Verified Korean input, chat capture, Korean filenames in the save dialog, and saving and opening attachments in the dedicated receive directory. No NixOS switch or Flatpak is needed for this setup.
- Added local CUPS and the printer configuration GUI on all hosts except Oracle. Verified driverless IPP printing on Cyborg; printer queues remain local.
- Added Azure CLI (`az`) to all host profiles and verified `az version` on Cyborg.

## v2026.12.21 — Opt-in Node 26 and host maintenance

- Added `node26` and `with-node26` to all six NixOS profiles. Node 26.15.1 has a separate pin; default Node 24, pnpm, and the shared nixpkgs pin remain unchanged. Evaluated all six profiles and verified the selectors and npm child processes on Oracle AArch64.
- Improved Korean switching and XIM inline composition: Caps Lock can trigger Fcitx5 via the Menu mapping, and input-mode popups are hidden without disabling inline preedit.
- Added Pillow to the shared embedded Python environment.
- Replaced stale Oracle and Docker OpenClaw handoff tasks with current host follow-ups and links to the native operations repository. Preserved Docker recovery references and clarified Caddy bind-mount checks before reload or restart.

## v2026.12.13 — Desktop input, screenshots, and QHD

- Restored Korean input in ChatGPT Desktop on Cyborg. The app now comes from the host's stable nixpkgs instead of the older Ghostty pin, so its GLib can load the system Fcitx5 GTK module. Verified Fcitx5 registration and Korean input on the running desktop.
- Added `Super+p` for Flameshot region capture on keyboards without Print Screen. i3 starts its tray service at login, and systemd restarts it on failure. Existing `scrot` shortcuts remain available.
- Added a Cyborg autorandr profile for the ThinkVision P24q-20. The monitor runs at 2560×1440 above the laptop display, with the existing FHD fallback unchanged.

## v2026.12.8 — NixOS 26.11 and Tower

- Moved the shared baseline to NixOS and Home Manager 26.11 without changing the state-version settings. Added Tower as a local host, preserving its existing installation and provisioning a 16 GiB swapfile. Tower and Cyborg were checked after reboot; the operator also confirmed the NUC, laptop, and Oracle upgrades. ThinkPad deployment status remains to be checked.
- Migrated 26.11 console, initrd, journald, and desktop configuration. Emacs 31.1 now comes from the stable package set; the unused zmx declaration was removed. Oracle retains a scoped ARM git-annex fallback and omits Enca on ARM after a build failure.
- Added Cyborg CUDA Ollama at boot, conservative rebuild limits, and 32 GiB swap. Shared embedded tools and USB access cover ST-LINK, PyUSB, esptool, the S3 UART, and DEWE-43A on the relevant development hosts; Tower now imports the same module.
- Removed Nix-managed Herdr App/Core and gerbv. Added the official Herdr installer and NixOS App adaptation command. Added Xarchiver MIME defaults, tmux window naming, Ghostty-to-tmux scroll key passthrough, and the D2 diagram CLI.
- Added the manual nixpkgs audit skill for lock and closure inspection. Local deep cleanup now protects current and booted system generations in its count-based pruning pass. Updated Oracle reboot and cleanup gates; native OpenClaw runtime operations remain with their owner.

## v2026.11.25-openclaw.2 — OpenClaw 기억 색인 BGE-M3 전환

### OpenClaw memory search: Qwen 4096d → BGE-M3 1024d

- GLG 직접 승인으로 6봇 memory search 모델을 `qwen/qwen3-embedding-8b` 4096d에서 `baai/bge-m3` 1024d로 바꿨다. config 변경은 `memory.search.model` 한 줄이고, `tools.deny=["memory_search"]`·sources·fallback·cron은 그대로다.
- 11.10에서는 세션 원본이 봇 DB(`agents/<id>/agent/openclaw-agent.sqlite`) 안에 있음을 실측했다. 그래서 파일 삭제 대신 공식 `memory reset`으로 파생 색인과 캐시만 비우고 `memory index`로 다시 지었다. memory CLI가 offline-only라 21:38–22:06 게이트웨이를 정지하고 one-off 컨테이너로 돌렸다(canary gemini 먼저).
- 실측 결과: 6봇 모두 meta `baai/bge-m3`·1024d, 합계 10,619 chunks, Qwen 행 0. 세션 원본은 봇마다 정지 중 백업과 해시로 대조해 기존 본문 변경 0을 확인했다. 재색인이 cold 세션을 hot으로 되살리는 부수 효과가 있었고, 되살린 본문은 cold 파일과 같았다(gemini 128/128). 6봇 DB는 1.48GB에서 0.63GB로 줄었다. 임시 백업 1.4GB는 GLG 지시대로 검증 뒤 지웠다.
- 비용은 $0.05 미만으로 추정했다($0.01/M, 청크 약 10.6k). OpenRouter 실제 청구액은 확인하지 않았다. Andenken 쪽 수확·재색인은 cyborg에서 따로 진행 중이며 이 릴리즈에 들어 있지 않다.
- 문서: ORACLE 임베딩 표·저장 위치·무결성 점검 경로, gotchas 「11.10 기억 색인 BGE-M3 전환」(CLI offline-only, DB 파일 삭제 금지, cold-restore, one-off 함정), `openclaw-update` 함정 ⑦, `nixos-config` 스킬 점검 항목, ROADMAP 2026-11-25. NEXT의 memory 인덱스 동결 항목을 닫았다.

### OpenClaw 11.10 첫 자연 Auto-B

- 11-25 20:30 Auto-B가 ok·delivered로 통과했다(claude-cli, fallback 없음, 도구 34회로 11.8 범위, owner-only 도구 0). bbot `USER.md` 4000자 주입 상한 경고는 workspace-bbot 쪽에서 고쳤다.

## v2026.11.25-openclaw.1 — OpenClaw 11.10 메이저 컷오버

### OpenClaw 2026.11.10 메이저 컷오버

- 게이트웨이를 11.8 `2d4ab29`에서 11.10 `6ea542f`로 올렸다. state 36→40 / agent 38→42이고, 11.10은 main 11-16 분기 계열이라 11.8과 diverged다. 11.9(MINOR)는 대안 정보로만 검토했다.
- hotfix v6을 11.10에 재이식했다. corpus-policy blob `ff6b892`는 미수정이고, 분류기 사본은 4개에서 3개로 줄었다. 빌드 안에서 12 × 3 GREEN, candidate `67683ca9…`. `docker/openclaw/` 미러도 함께 갱신했다.
- `--network none` 리허설로 lease 해제, in-place Doctor 마이그레이션, config 변경 경로 9개, Skill Workshop off 보존을 먼저 확인했다. hot 스냅샷에 라이브 gateway-owner lease가 따라오는 함정은 gotchas에 적었다.
- Doctor가 보고한 예약 실행 권한 변화(CLI 백엔드 job이 owner-only 도구를 받음, Auto-B `toolsAllow: ['*']`)를 GLG가 수용했다. allowlist는 바꾸지 않았다.
- 교체: idle gate → 정상 정지 → cold B 봉인(1.28GB) → restart:no override로 recreate → RPC ok(465초) → 정책 복원.
- 판정: verify PASS 42 / FAIL 2(기존) / UNKNOWN 1(리허설과 같은 config 경로). telegram 5/5, cron 6개 정의 불변, 책상 세션 불변, Skill Workshop off.
- 뒷정리(GLG 직접): Doctor `.bak` 11개 0.55GB, 리허설 사본 3.4G, `/tmp` 스크래치, BuildKit 캐시 1.206GB. `/` +3.55GB, `/home` +0.59GB. 롤백 짝(11.8 이미지·base + cold B)은 첫 자연 Auto-B 관측 뒤 판단하려고 남겼다.

## v2026.11.25 — Cyborg 실기기 온보딩

### Cyborg

- 수선한 내장 NVMe 부팅, i3/X11, 터치패드를 검수했다. Intel 기본 렌더링과 RTX 4060 PRIME 오프로딩을 실측했고 Gerber 뷰어 `gerbv`를 추가했다.
- 회사 HDMI FHD 화면을 위, 내장 화면을 아래에 두는 자동 전환을 확인하고 Cyborg 전용 `autorandr` 프로필을 선언했다.
- Qwen3-Embedding 8B/4B가 RTX 4060에서 각각 4096/2560차원으로 100% GPU 구동됨을 확인했다. 측정 조건과 Andenken 전환 전 남은 호환성 검증은 [CYBORG.md](CYBORG.md)에 남겼다.
- 기기 이관과 재사용 가능한 설정 순서를 [온보딩 기록](https://github.com/junghan0611/nixos-config/commit/1f80886)에 남겼다. ISO 설치 자체와 절전·오디오 등은 별도 검수다.

### OpenClaw 11.8 관측·뒷정리

- 11.8 첫 자연 메멘토(11-25 02:30)를 관측했다: ok·delivered, 386초, claude-cli fable-5-2, fallback 없음, RestartCount 1 유지, 이관 disabled job 미발화.
- 뒷정리(GLG 집합 승인): 11.7 롤백 이미지 `9ead8629…`와 base `cded4be5…`, `/tmp/oc-1108`(354,704,822B), live와 같은 pre-swap config 사본. `/` +425MB(지운 레이어를 BuildKit 캐시가 붙잡음, prune은 하지 않음). 11.8의 롤백 이미지는 없다 — 같은 스키마라 11.7은 Dockerfile 이력 digest로 재빌드할 수 있다.
- BuildKit 캐시 전체(113 레코드, 2.517GB)를 GLG 승인으로 회수했다. 지운 이미지 레이어까지 풀려 `/` +3.17GB(68%, 32.03G free).

## v2026.11.24 — OpenClaw 11.8 마이너 교체

### OpenClaw 2026.11.8 마이너 교체

- OpenClaw 2026.11.7 → **2026.11.8**(`2d4ab29`) 마이너 교체(11-24 21:46 idle gate·recreate, 21:52 RPC ok, +348초). state 36 / agent DB 38 불변, config schema는 11.7과 바이트 동일, 같은 config의 격리 validate 경고 집합도 동일. 릴리즈 노트에 config·auth·plugin 계약 변화 없음.
- hotfix **v6 (11.8)** 재이식: corpus-policy 소스 blob `ff6b892`와 helper 청크 3개는 11.7과 같고, 분류기 사본 4개의 바이트·파일명만 바뀌었다. 미패치 base에서 baseline GREEN / default RED, 빌드 안에서 12 assertions × 4 GREEN, 멱등. 공개 미러 `docker/openclaw/` 3종 동기화.
- 교체는 SKILL §1-7 마이너 명령(plain compose, `unless-stopped`)으로 했다. tini ELOOP 1회는 자동 회복(RestartCount 1). 라벨의 compose 파일은 plain 하나가 됐지만 config-hash는 여전히 `config --hash`와 달라 plain `up`·rebuild 금지는 유지한다(함정 ④).
- verify PASS 44 / FAIL 2 / UNKNOWN 0. FAIL 2개는 11.7과 같은 기존 항목(deliveryQueues 기존 2행, 퇴역한 heartbeat 키 검사)이고, Doctor는 config를 바꾸지 않았다. 책상 `agent:main:entwurf`·enabled cron 2개·플러그인 79개는 교체 전과 같다.
- 같은 스키마 롤백 수단은 11.7 이미지 `openclaw-custom:11.7-candidate-20261123`와 base `fb0f19c9…`. 첫 자연 메멘토(11-25 02:30)와 뒷정리는 NEXT에 남겼다.
- 실무 코디 Claude Code Opus가 운영 코디의 지시로 단독 writer로 진행했다.

### OpenClaw 11.7 뒷정리

- 11.7 첫 bbot memento(11-23 20:30)를 관측했다: ok·delivered, claude-cli fable-5-2, fallback 없음, 이관 disabled job 미발화, verify FAIL/UNKNOWN 컷오버 직후와 동일. 11-24 08:00 모닝 cron도 ok·delivered. 첫 요청 cache-write 74,350→22,344 토큰. B의 관측(isolated 깨움에 `MEMORY.md` 미주입, `USER.md` 4,000자 상한)을 깨움 초안에 반영했다 — memento 봇의 standing order는 `AGENTS.md`에 둔다.
- 뒷정리(GLG 승인, 정확한 집합): Doctor 마이그레이션 bak 10개(1,499,340,800B), `/tmp`의 11.3 산출물·11.7 검토 추출본·빌드 자료, entwurf sdk13/14 백업 6항목(799,968,375B), **cold C**(1,272,479,182B — "돌아갈 일 없어"), 11.4 이미지 `openclaw-custom:11.4-candidate-20261116`와 base(`2a97ff33…`). 이 컷오버의 11.4 복귀 수단은 없다. `/home` +2.27GB, `/` +6.02GB. gateway health ok, RestartCount 0.

### Cyborg

- 설치 대상 initrd에 VMD를 넣고, gerbv 뷰어를 추가했다(오프라인 설치 밖에서 따로 설치).

## v2026.11.23 — OpenClaw 11.7 메이저 컷오버와 깨움 표준 초안

### OpenClaw 2026.11.7 메이저 컷오버

- OpenClaw 2026.11.4 → **2026.11.7**(`e31bbf0`) 메이저 컷오버(11-23 19:00 정지, 19:09 health ok, 다운타임 8분 23초). shared state 22→36 / agent DB 27→38이고 점프는 11.5에서 일어났다. Doctor 340초, tini ELOOP 0, RestartCount 0, 기동 경합 없음. 정책은 recreate 없이 `unless-stopped`로 복원했다.
- hotfix **v6**: 11.7 dist에서 cron 부모 분류기 사본이 3→4개로 늘어(`config/sessions/` corpus-policy 청크 신설) 4곳 모두 이식했다. 미패치 base에서 baseline GREEN / default RED, 빌드 안에서 12 assertions × 4 GREEN. 공개 미러 `docker/openclaw/` 3종 동기화.
- config 계약 변화: 11.7에서 heartbeat 설정이 퇴역했다. 기동 Doctor가 heartbeat 키 3곳을 지우고 bbot·gemini monitor를 disabled automation job으로 옮겼다. 이관 결과는 verify와 별도로 cron 단언(cron-assert)으로 확인했다: 새로 활성화된 job은 0이고 enabled job 집합은 그대로다.
- verify 원시 결과 PASS 43 / FAIL 2 / UNKNOWN 1(전체 PASS 아님). FAIL·UNKNOWN은 모두 원인이 확인됐다: 기존 deliveryQueues 2행(11.4 교체 전과 동일), config heartbeat 검사(키 퇴역), 예상된 config 경로 변화(heartbeat 3 + Doctor bookkeeping 3).
- 복귀점은 cold C(config + auth-profile-secrets, 정지 상태 봉인)와 11.4 이미지 짝이다. 롤백 복원은 루트 컨테이너 tar로 gid를 보존한다. 컷오버 전 `/home`에서 캐시 4.68GB를 GLG 승인으로 회수했다. 11.3 컨테이너 쓰기층의 `.update-captures` 1.61G는 recreate로 옛 컨테이너와 함께 사라졌다. recreate·plain `compose up` 금지 규칙은 11.7 컨테이너로 이어진다(config-hash가 plain과 다르다).
- 실무팀: 실무 코디 Claude Code Opus와 W1 Terra(소스 판독), W2 Opus(교차 검수). 운영 코디는 범위·결정만 맡았다.

### OpenClaw 깨움 표준 (#13)

- 11.7 기준 깨움 표준 정본 초안 [docs/openclaw-wake.md](docs/openclaw-wake.md)를 추가했다: 봇 하나에 automation job 하나와 책상 하나, memento(isolated)와 책상 이어 가기 중 역할·비용으로 고르는 기준, 공통 job 틀, 봇별 역할·모드 표(결정 칸은 GLG), 닷(glgdot) 새 집. 근거는 11.7 이미지 안 공식 문서와 소스다.
- #10(mini heartbeat 역할)을 닫고 #13으로 흡수했다. #13에 11.7 현행화와 GLG 방향(모든 봇 깨움·모든 봇 책상·OpenClaw로 커스텀)을 남겼다.
- ORACLE `LIVE` 줄을 11.7로 바꾸고 heartbeat `0m` 문장을 11.7 이전 기록으로 표시했다. gotchas에 11.7 heartbeat 퇴역 절, openclaw-update 스킬에 v6·11.7 선례를 넣었다.

### 데스크톱·패키지

- laptop에 새 Teams for Linux, MarkItDown을 넣고 MIME 기본값을 로컬로 유지했다. 외부 패키지에 Microsoft 365 CLI를 추가했다.
- X11 터치패드 토글 명령(`touchpad`)과 laptop 보조 저장소 문서를 추가했다.

## v2026.11.22 — Cyborg 설치 준비와 데스크톱 선택지

- Cyborg의 XFCE 라이브 설치 ISO에 대상 시스템 closure와 UEFI 설치기를 담고, 기본 KLEVV NVMe 자동 선택 외에 명시적 SATA/NVMe 대상을 지원했다. 대상 확인과 삭제 승인을 요구하며, 실패 시 무작정 재실행하지 않는다. 회사 실기기와 오프라인 설치는 아직 검증 전이다.
- RX 470 데스크톱에서 Ventoy UEFI 부팅과 설치 후 i3 실행을 관찰하고 첫 설치 실패 원인 미상·라이브 잠금 우회법을 기록했다. 다음 ISO용으로 라이브 XFCE의 자동 잠금만 비활성화했다. 현재 매체에는 미반영이고 새 설정의 실동작은 미검증이다.
- ThinkPad는 i3 기본에 GNOME·Plasma·XFCE, laptop·Cyborg·NUC는 i3 기본에 XFCE 부팅 선택지를 두었다. NUC 변경은 평가만 했고 적용하지 않았다.
- 기존 운영자를 유지하면서 추가 사용자의 NixOS·Home Manager 모듈을 선택적으로 받는 최소 구조와 평가 예시를 추가했다. 운영자 교체, 권한, 동기화와 개인 설정은 별도 경계로 남겼다.
- ThinkPad·Oracle에 herdr 데스크톱 앱과 core 패키지를 추가했다.

### OpenClaw 11.4 뒷정리

- 11.4 뒷정리 2차(GLG 승인 11-17, 정확한 집합): acpx 2026.11.3 `plugins uninstall`(entry·allowlist·install record·npm 디렉터리, hot reload, health ok·config valid), `~/openclaw/config/agy/`(#17 pin 프록시·agy 바이너리), 11.3 컷오버 Doctor DB 백업 `openclaw.sqlite.doctor-cron-…bak`, 안 쓰는 docker 이미지 3개(`entwurf-herdr-raw-install` 1.8G, `node:24-bookworm`, `forgejo:15`), BuildKit 캐시 전부(`until=168h` 657.5MB + 나머지 `prune -a` 3.18GB). `/` 21.52→32.89G(+11.4G), `/home` 8.04→8.42G(+0.37G; du 합계 약 1.07G보다 적다, 원인 미확인). 다음 빌드는 캐시 없이 처음부터 받는다. 11.5(메이저, state 22→36·agent 27→38, diverged)는 며칠 관찰 뒤 검토.
- 11.4 교체 뒷정리(GLG 승인, 정확한 집합): 11.3 롤백 짝(`openclaw-custom:11.3-candidate-20261113` `85a21cf5…`, base `35194a1d…`)과 10.4·10.7·10.8·10.9 base 이미지 4개, 영수증 안 dist 사본, 정비용 `/tmp` 자료(11.3 소스 sparse clone, heartbeat 검수, #17 리뷰 원문, 이슈 초안)를 지웠다. `/` 여유 20.41→24.47G(+4.05G), `/home` +0.10G. 이 교체의 이미지 롤백 수단은 이제 없다(같은 스키마 재빌드는 base digest로 가능). Build cache 회수 가능분 1.9GB는 건드리지 않았다.

## v2026.11.16-openclaw.1 — OpenClaw 2026.11.4 마이너 교체

- OpenClaw 2026.11.3 → **2026.11.4** 마이너 교체(11-16 17:58 recreate, 18:08 health ok). hotfix v5를 11.4의 이름 바뀐 세 사본에 재고정했다. verify PASS 43 / FAIL 1(기존 10-27 행) / UNKNOWN 0. acpx는 재설치하지 않았다. 롤백 이미지 `openclaw-custom:11.3-candidate-20261113`. 공개 미러 `docker/openclaw/` 3종 동기화.

## v2026.11.16 — entwurf 책상 첫 설치, bbot memento 6h, 기본 모델 6.1-sol, agy·acpx 시도와 원복

### OpenClaw — entwurf 책상 (#160)

- oracle에서 Gateway가 컨테이너에 있으므로 entwurf OpenClaw 어댑터가 부를 host shim을 home-manager 모듈로 선언했다(`users/junghan/modules/openclaw-entwurf.nix`, oracle 전용). argv를 `docker exec -i openclaw-gateway openclaw`로 넘기며, PATH 밖 `~/.local/libexec/entwurf/`에 두고 `OPENCLAW_CONFIG_PATH`는 거부한다.
- 반대 방향으로 컨테이너가 `entwurf openclaw-send`에 닿도록 단일 목적 ed25519 키를 `restrict`·`from=172.26.0.2`·forced command로 authorized_keys에 선언했다(`machines/oracle.nix`). `SSH_ORIGINAL_COMMAND`는 읽지 않는다.
- 책상 세션을 살리는 운영 규칙 넷(전역 `session.reset` 금지 포함)과 설치·첫 사용 절차를 문서화했다([docs/openclaw-entwurf-desk.md](docs/openclaw-entwurf-desk.md), gotchas 책상 절).
- 11-15 실사용 A 창: main 책상 `agent:main:entwurf` → garden `20261115T215046-12438c`, pin·왕복 통과(1–12단계). 13단계 영수증은 entwurf 릴리즈 뒤 재측정, mini 책상과 압축 뒤 같은 garden 답신(F2) 관측은 NEXT에 남았다.

### OpenClaw — bbot memento 3h → 6h

- bbot memento는 표준 heartbeat로 옮기지 않고 cron을 유지한다(11-14 GLG·B 합의). 11-15 07:47 GLG 승인으로 `30 2,8,14,20 * * *` Asia/Seoul `--exact`로 바꿨다(id 유지, B 스크립트 정렬 workspace-bbot `9694af1`). 첫 6h 비트 11-15 08:33, 첫 day-close 11-16 02:32 모두 ok/delivered(fable-5-2).

### OpenClaw — 기본 모델을 gpt-6.1-sol로

- GLG 지시로 `agents.defaults.model.primary`, `agents.defaults.subagents.model`, 정지 중인 gemini의 보존 primary를 `openai/gpt-5.6-terra`/`zai/glm-5.3`에서 `openai/gpt-6.1-sol`로 바꿨다. catch-all(`agents.defaults.modelPolicy.allow` 1번)도 6.1-sol로 올리고 terra는 2번에 남겼다. `agents.defaults.models["openai/gpt-6.1-sol"].agentRuntime.id=openclaw`를 명시했다. 모두 hot reload, 재시작 0.
- `openai/gpt-6.1-terra`는 11.3 `models list --all`에는 보이지만 openai provider `models[]`에 없어 config 검증이 거부한다. 수동 등록은 하지 않았다.

### OpenClaw — agy(Antigravity) via acpx 시도와 원복 (#17)

- `@openclaw/acpx@2026.11.3`을 `--pin --no-enable`로 설치했다. config 볼륨에 사는 npm 플러그인은 이미지 교체 때 새 버전으로 재설치해야 한다는 절차를 openclaw-update 스킬에 넣었다.
- agy ACP는 모든 새 세션을 Gemini 4 Argon으로 시작하고 settings·`--model`을 무시한다. 세션 시작 때 Hydrogen으로 바꾸는 얇은 stdio 프록시를 비공개 openclaw-config에 두었고(`config/agy/agy-acp-pin.mjs`) 핀은 동작했다.
- 실제 Telegram DM topic에서는 `/acp spawn --bind here`가 저장한 conversation id와 일반 inbound가 찾는 id가 달라, 다음 일반 메시지가 agy가 아니라 gemini의 네이티브 모델로 갔다. config로 고칠 수 없는 업스트림 결함이라 GLG 결정으로 원복했다: gemini account disabled, `acp.enabled:false`, acpx disabled(설치 유지), gemini `runtime` 제거. 업스트림 이슈는 내지 않는다. 근거는 #17.

### 기반 — 저장소·유지보수

- rclone과 Google Drive 콜드 저장소 기반을 선언했다(`machines/shared.nix`, [data-retirement §11](docs/data-retirement.md)). laptop·oracle 인증 완료, oracle rebuild 반영.
- geworfen이 init 없이 PID 1로 돌아 healthcheck가 남긴 고아 emacsclient를 회수하지 못해 좀비 963개가 쌓였다. compose에 `init: true`를 넣어 tini가 PID 1이 되게 했다.
- 유지보수 preflight가 좀비 프로세스를 부모별로 센다.

### 문서·이슈

- 현재값처럼 읽히던 옛 모델 서술(gemini의 zai/Copilot 레일, 08-04 기준 분기, automations 표의 3h)을 봇 표 기준으로 고쳤다.
- 이슈 정리: #3 닫음, #5는 #13으로 흡수하고 닫음, #13 제목에서 버전 제거, #10·#12·#16·#17 현행화.

### 뒷정리 (11-14 발행 직후)

- OpenClaw 10.9-cc322 복귀 이미지 `b3bbcd9c`도 GLG 승인으로 삭제했다(빌드 캐시 1.2GB 추가 회수, `/` 여유 19G). 이 단계에서는 cold B만 남았으며, 이미지 재빌드가 필요한 상태였다.
- 이어서 GLG 승인으로 마지막 cold B 아카이브(1,380,924,853B)만 삭제했다. `/` 가용 공간이 1,381,007,360B 증가했고 `/home` 회수는 없다. 11.3 컨테이너는 같은 이미지·healthy·재시작 0을 유지했다. 운영 데이터와 영수증은 보존했지만, 10.9 전환 직전 전체 데이터 복귀점은 없어졌다. 과거 이미지를 재빌드해도 삭제한 데이터는 복원되지 않는다. 기존 발행 태그·릴리즈는 변경하지 않았다.

## v2026.11.14 — OpenClaw 11.3 메이저 컷오버, claude-cli 모델 5.5 정리, 현재값 SSOT 단일화

### OpenClaw — 10.9 → 2026.11.3 메이저 컷오버

- 운영 OpenClaw를 2026.11.3(`847611d`)으로 올렸다. 이미지는 `85a21cf5…`, base는 arm64 `adc5f5e9…`다. 선형 업그레이드가 아니어서(state v20→v22, agent DB v25→v27, memory chunking 5→6) 메이저 절차로 진행했다: GATE-1 빌드·격리 validate, cold B sealed, `restart: "no"` override로 recreate. Doctor 498초, 첫 다운타임 645.8초.
- 기억 패치를 **v5 3사본 이식**으로 바꿨다. 11.3 dist에서는 `collectCronGeneratedSessionKeys`가 main chunk, 53MB sqlite-store worker 번들, worker chunk 세 곳에 있다. 사본마다 behavior 단언 12개를 돌리고, 사본 간 판정 일치와 AST lexical binding도 단언한다. 교차 리뷰는 Blocker 0으로 끝났다. 공개 미러 `docker/openclaw/` 3개 파일은 runtime과 바이트가 같다.
- 기동할 때 glg가 upstream #195208 경합으로 degraded됐다. 같은 컨테이너를 restart했더니 tini ELOOP로 정지했고(restart:no라 자동 재시도도 없었다), 승인을 받아 수동 `docker start` 1회로 회복했다. 두 번째 다운타임은 약 10.7분이다. 안정 관측 뒤 recreate 없이 `docker update --restart unless-stopped`로 정책을 되돌렸다.
- 이튿날 memento 4회가 모두 ok·delivered였다. 11.3에서 claude-cli `claude-fable-5-2` 실서빙을 확인했다.
- 메이저 복귀 짝은 이미지 `b3bbcd9c…`와 cold B다. 근본 원인 3개는 아직 고치지 못했다: entwurf #162/#163(ACP 형제 실행 가시성·중단), upstream #195208, tini ELOOP.

### OpenClaw 봇 모델 — claude-cli 유효본을 셋으로 정리

- glg와 mini는 primary가 `claude-sonnet-5`라서 실제로는 **Sonnet 5**로 서빙되고 있었다. 컨테이너 jsonl의 `message.model`을 집계했고(glg 76건, mini 1057건), 11.3 alias 표도 같았다(`sonnet-5`≠5.5, `sonnet`과 `opus`만 5.5를 가리킨다).
- GLG 정책에 따라 claude-cli 유효본을 `claude-sonnet-5-5`, `claude-opus-5-5`, `claude-fable-5-2` 셋으로 한정했다. glg/mini primary와 모닝 cron은 sonnet-5-5로 바꿨다. bbot에는 fable-5-2와 opus-5-5만, main에는 opus-5-5만 남겼다. allow와 defaults에서 비유효 claude 항목을 지웠다. GPT, zai, xai 항목과 순서, catch-all(terra)은 그대로다. 변경은 `config patch` 1회와 hot reload 1회로 했고 범위 밖 diff는 0이다.
- 격리 no-deliver probe 3회(glg, mini, main) 모두 `winnerProvider=claude-cli`, 모델 일치, `fallbackUsed=false`였다. jsonl `message.model`도 같았다. 모닝 cron 자연 실행은 11-15 08:00에 본다.

### 뒷정리 — 10.x 복귀 자산 퇴역

- GLG 승인으로 다음을 삭제했다: 리허설용 cold A, 이전 candidate `1918f03e`, 10.9/10.8/10.7/10.4 이미지 5개(`709acab4`, `3623dcc2`, `e122cbd2`, `7e39b0b2`, `17dab88f`), DB24 cold24 아카이브, Doctor 사전 마이그레이션 bak 8개. 결과는 `/` 여유 13.35→15.87GB(+2.5GB, 나머지 레이어는 BuildKit 캐시가 붙들고 있음), `/home` 5.26→8.05GB다. 남은 복귀 짝은 `b3bbcd9c` + cold B 하나다.

- 이어서 GLG 승인으로 Docker build cache를 `docker builder prune -f`로 정리해 2.645GB를 회수했다. 최종 여유는 `/` 약 18G, `/home` 약 7.5G다. 남은 복귀 수단은 `b3bbcd9c` + cold B 하나다.

### 검수 도구 — verify.py가 hotfix v5를 읽는다

- `openclaw-update/scripts/verify.py`가 patch를 실행하지 않고 AST로 읽는다. v5 TARGETS의 사본별 sha, helper sha, live dist 분류기 사본 집합이 일치하는지 대조한다. v4 형식은 10.9 롤백을 위해 남겨 두었다. 오프라인 selftest는 124/124(신규 24)다. live 결과는 PASS 43 / FAIL 1(기존 큐 행) / UNKNOWN 0이다.

### Emacs

- 모든 기기(oracle 포함)에서 GUI Emacs 빌드를 쓴다(`df3a3d8`). oracle에는 아직 rebuild하지 않았다.

### 문서 — 현재값은 한 곳에서만

- 운영 버전의 현재값은 `ORACLE.md` Model routing 절의 **`LIVE` 줄 하나**에만 둔다. 봇과 모델의 현재값은 같은 절의 봇 표 하나에만 둔다. 다른 문서의 "9.8 기준"이나 "현재(10.7)" 같은 문장에는 시점을 명시했다. VERSIONS.md, 공개 미러 README, ROADMAP, NEXT, openclaw-config README는 이 SSOT를 가리킨다. AGENTS.md 라우팅표에 이 규칙을 적었다.
- 기억축 검수: 6봇 memory 인덱스가 모두 chunking 5에서 멈췄다. 컷오버 뒤 들어온 신규 행은 0이고 임베딩 비용도 0이다. `memory_search` deny 때문에 repair가 발화하지 않는다고 보고 있다(가설). Andenken export가 읽는 테이블과 컬럼은 v27에서도 그대로라 호환된다. 동결을 유지할지 통제 재구축을 할지는 NEXT에서 결정한다.

## v2026.11.13 — bbot·메멘토 Fable 5.2(Claude Code 2.1.322), Oracle RDP를 junghan 계정으로, Cyborg 설치 준비

### OpenClaw — bbot과 메멘토를 Fable 5.2로

- OpenClaw는 10.9에 그대로 두었다. base digest `bfa6ab15…`와 스키마(state 20 / agent 25)도 바꾸지 않았다. 10.10과 11.x는 스키마가 v22/v27로 바뀌는 비선형 메이저 업그레이드라서 따로 판단한다.
- 이미지에서 바뀐 것은 Claude Code 핀 한 줄이다(2.1.288 → 2.1.322). 2.1.288은 `claude-fable-5-2`를 알지 못했다. 공개 미러 `docker/openclaw/Dockerfile`은 runtime과 바이트가 같다. 기억 패치 v4는 applied/verified 상태이고, behavior assertions 12개를 통과했다. 새 이미지는 `b3bbcd9c…`다.
- 설정 변경 세 가지: bbot primary, bbot per-agent `models["anthropic/claude-fable-5-2"].agentRuntime.id=claude-cli`, 메멘토 cron의 model override. 10.9 정적 카탈로그에는 이 모델이 없어서 `models list`에는 보이지 않는다.
- 승인받은 격리 bbot 1턴이 `runner=cli`, `winnerProvider=claude-cli`, `winnerModel=claude-fable-5-2`, `fallbackUsed=false`, `stopReason=completed`로 끝났다. 그 뒤 꺼져 있던 메멘토를 다시 켰다(3시간 간격). 켠 직후 바로 실행되지는 않았다.
- **아직 남은 것:**
  - 메멘토의 첫 자연 실행, 그리고 glg·mini의 2.1.322 자연 턴은 아직 관측하지 못했다.
  - verify는 PASS 38 / FAIL 1 / UNKNOWN 0이다. FAIL은 `deliveryQueues.failed`의 session 행이다. count와 oldestFailedAt이 10-27·10-30 영수증과 같지만, 11-13 교체 직전 스냅샷은 없고 원인도 모른다. 고친 것이 아니다.
  - 새 컨테이너 RestartCount는 3이다(기동 중 tini ELOOP 3회). health ok 이후로는 늘지 않았다.
- 롤백 짝으로 이전 이미지 `709acab4…`, 비공개 config 사본, cron 메타를 보존한다. 비공개 `~/openclaw` 리포의 핀 한 줄은 기존에 커밋하지 않은 작업과 섞여 있어 아직 커밋하지 않았다(NEXT).

### #14 Oracle RDP — GLG 본인 계정 한 작업실로

- RDP 데스크톱이 별도 계정 `browser` 대신 `junghan`으로 로그인한다. 에이전트 uid, 홈, Emacs 소켓, Agent Chrome(CDP 루프백 9222)이 한 작업실이 된다. `tsusers`는 junghan만 두고 MaxSessions는 1이다. Chrome 자동 시작은 Home Manager가 맡는다(`3eae590`).
- 버스 활성화된 XFCE 서비스(notifyd, GTK portal)가 DISPLAY 없이 실패하던 문제를 고쳤다. autostart 항목이 DISPLAY와 XAUTHORITY만 넘긴다. startwm.sh 변경은 xrdp를 재시작시켜 접속을 끊으므로 쓰지 않았다(`4c3e2c4`).
- 이 변경은 main `0caf67f`(gen79)로 xrdp 재시작 없이 적용했다. 재부팅 검증, autostart 순서 race, 로그아웃 뒤 남는 DISPLAY는 아직 열려 있다(NEXT §#14).

### Oracle·기기

- Oracle 계획 재부팅은 11-04에 읽기 전용 사전점검만 하고 보류했다. 접근·부트 사실과 수동 복구 담당을 기록했다(`143a80b`).
- MSI Cyborg 15 설치를 준비했다. flake 프로필, 미검증 하드웨어 초안, `CYBORG.md`를 추가했다(`c6d871d`). 실물 설치·검증은 NEXT에 있다.

## v2026.11.4 — Oracle 공유 GUI 브라우저(RDP) 배포, thinkpad SSH 강화·Ghostty 1.4·ChatGPT 프리뷰

### #14 Oracle 공유 GUI 브라우저 — Cloudflare Access 뒤의 RDP

- 에이전트와 GLG가 같이 쓰는 GUI 브라우저 하나를 Oracle에만 두었다([#14](https://github.com/junghan0611/nixos-config/issues/14)). xrdp는 `127.0.0.1:3389`에만 열고, 외부 경로는 Cloudflare Access 앱 + 전용 터널 + DNS 하나뿐이다(11-02 생성, Cloudflare 쪽 자산이며 이 리포는 선언하지 않는다). 세션은 하나(`MaxSessions=1`)이고 접속이 끊겨도 남는다(`KillDisconnected=false`). XFCE가 Agent Chrome을 autostart하며 프로필은 하나, CDP 9222는 루프백만이다. 구성·사용법은 [ORACLE.md §5.5](https://github.com/junghan0611/nixos-config/blob/v2026.11.4/ORACLE.md#55-공유-gui-브라우저--rdp-14).
- **UID 충돌과 고정:** 첫 적용(gen73)에서 GUI 사용자 browser가 자동 할당으로 UID 1001을 받았는데, 이 호스트의 umami·remark42 컨테이너 프로세스도 host UID 1001이었다. 같은 UID라 browser 세션이 그 프로세스 환경을 읽을 수 있는 상태였다(커널 규칙에 따른 추론이며 시험하거나 내용을 읽지 않았다). 로그인 0회인 채로 gen72로 되돌렸고, browser uid/gid를 1990으로 고정했다.
- **암호:** `hashedPasswordFile`(Git·store 밖, 600)로 준다. `mutableUsers=true`에서는 계정을 처음 만들 때만 반영된다. 첫 로그인이 PAM 단계에서 실패해 GLG가 해시를 다시 만들었고, browser가 없는 gen72 toplevel을 `--store-path`로 한 번 켜서 계정을 지운 뒤 다시 적용해 새로 만들었다(gen75→gen76).
- **검증(11-04, GLG 실사용):** ThinkPad에서 Access 로그인 → RDP 로그인·PAM → XFCE → Agent Chrome·CDP 루프백 → 접속을 끊었다가 다시 붙어 같은 세션으로 돌아오는 것까지 확인했다.
- **운영 메뉴:** `run.sh` → `R`. Oracle에서는 전용 connector를 시작·상태·정지한다(tmux, `timeout 10800` 3시간, 연장·재시작 루프·systemd 상주 없음). 같은 tunnel id로 떠 있는 connector는 경로가 달라도 찾아 중복 시작을 거부하고, 정지는 시작 시각을 다시 확인한 그 PID에만 보낸다. 클라이언트 기기에서는 `cloudflared access rdp`로 `127.0.0.1:13389`를 연다. 두 helper는 오프라인 테스트(6·5건)가 있으며, 테스트 PATH는 실 cloudflared에 닿지 않도록 격리했다.
- **배포 출처:** Oracle 세대가 빌드한 Git 커밋을 기록한다(`system.configurationRevision`, Oracle만, 다른 세 기기 drvPath 불변). 실제 배포 커밋은 main `0b927ab`이고 gen77 `yn74mfdj…`로 적용했다(11-04 14:16, post 25항목 PASS, 세션·xrdp PID 유지). 이 태그는 그 뒤의 문서 전용 커밋에 찍혔다 — 태그 커밋을 다시 배포하지 않는다.
- **세대 정리:** 실패·중복 세대 73–76의 링크와 부트 엔트리를 지웠다. 부팅 검증된 72(복귀용)와 77만 남았고 새 세대 번호는 생기지 않았다. GC를 하지 않았으므로 store 용량 회수는 아니다.
- **남긴 것:** 이 구성으로 재부팅한 적이 없다. 로그인 화면에서 xrdp 연결별 자식이 `xrdp_wm_mouse_touch`에서 SIGSEGV로 2회 죽었다(원인 미상, 수선 안 함). Cloudflare 자산은 유지한다. → [NEXT.md §#14](https://github.com/junghan0611/nixos-config/blob/v2026.11.4/NEXT.md).

### thinkpad·데스크톱

- thinkpad sshd의 비밀번호·keyboard-interactive 인증을 껐다(공개키 접근 유지). 저장소 스캔(`glg`·`greview.py`)이 권한 오류에서 멈추지 않고, 도구가 실패해도 메뉴가 살아 있게 했다. laptop 점검은 남았다.
- Ghostty를 데스크톱 프로필(nuc·laptop·thinkpad)에만 1.4.0으로 고정했다. thinkpad에 적용·수용됐고 Oracle에서는 이번 rebuild로 옛 설정 링크가 빠졌다.
- thinkpad에 공식 ChatGPT Linux 프리뷰를 추가했다(flake.lock 불변, `~/.codex` 공유 상태 수용).
- 외부 세션 코퍼스 후속은 agent-config 담당으로 넘기고 NEXT에서 뺐다.

## v2026.10.30 — OpenClaw 10.9 보안·복구 업데이트와 깨움 설계 분리 (verify 39PASS/기존 FAIL1)

### OpenClaw 10.9 — 교차검토와 같은 스키마의 교체

- Oracle Gateway를 **2026.10.9 (`8b18b557`)**, candidate **`709acab4…`**로 교체했다. ARM64 base `bfa6ab15…`의 revision이 태그와 같고 preflight exit0, ahead43/behind0, shared state20/agent25 선언이 같다. 양쪽 격리 config는 같은 경고로 valid이며 config schema도2548012B 바이트 동일이다. 운영 중지 provider·기존 primary/fallback·Utility·Corepack10.33.0·runner/parser·권한 설정은 바꾸지 않았다.
- Opus가 릴리스·candidate를 독립 검토하고 코디가 패치·배포·문서를 교차 확인했다. main PR만으로 offline Doctor 전용이라고 보았던 FTS 복구를 정확10.9 태그에서 정정했다. 릴리스에는 **canonical FTS-only 손상을 기동 시 배타 lease·백업 뒤 복구**하는 경로도 포함된다. 원본 table row 삭제·강제 임베딩과 구분하며, 관측 로그에는 FTS-rebuild/quarantine 문구가 없었다. 같은 선언 스키마가 모든 기동 DB 쓰기0을 뜻하지는 않는다.
- cron-parent 기억 admission은 상류 corpus blob `5cbb0ea1`이 같아 미수정이었다. v4를10.9 Docker dist의 chunk `CP0kHK5p`에 상수만 재이식했다(원본 `e53053ae…`, 결과 `839ae12e…`, helper `984caee8…` 동일). 미패치 baseline GREEN12→기본 RED→구버전 가드 거부→이식 GREEN12/멱등, 실제 candidate의 별도 독립 테스트를 확인했다. 잘못된 argv의 실패나 grep 종료코드를 기대한 RED로 세지 않는 운영 함정도 남겼다.
- 최신 native 유휴 게이트 ready/activeCount0/blockers[]와 TTL·config·이미지를 다시 확인하고12:38:15KST에 retag/recreate1회 했다. 첫 RPC ok는12:42:49(약274초)다. Node24.22.1/SQLite3.53.4는 이전 이미지와 같다. 초기 tini ELOOP2회와 MaxListeners(exit listeners11)1회는 원인 해소로 판정하지 않는다.

### 첫 자연 실행과 남긴 검수 예외

- 13:26:53→13:45:35KST 첫 자연 B 메멘토는 **1122477ms(18분42초), ok/succeeded/delivered**다. 실제 로그에서 Claude CLI/Fable5.1·useResume=false와 해당 봇의 Telegram 전송을 대조했다. 추가 모델 smoke·수동 cron 없이 관측했으며54샘플 모두RestartCount2, 읽기 오류0이었다.
- 교체 전·직후·첫 자연 실행 뒤 verify는 모두 **39PASS/1FAIL/0UNKNOWN**이다. 이번에는 세 시점 native health를 보존했고, 기존 outbound/session 실패의 count·oldestFailedAt 요약과 live config 바이트가 같음을 확인했다. FAIL의 원인·귀속은 미확정이며 행 삭제·reset·기준 확장으로 녹색을 만들지 않았다. glg/mini/bbot dirty도 별도 미해결이다.
- 자연 실행에는 auth-unknown·slow SQLite reclamation·slow session lifecycle 경고가 각각1회 남았다. 직전10.8 실행보다 길었지만 업무와 입력이 다른 한 표본이므로 속도·품질·stall 해결을 인증하지 않는다. 첫 자연 배달의 성공을 모든 모델/도구의 정상으로 확대하지 않는다.

### 주말 판단 좌표와 운영 문서

- **연속성을 유지하면서 전체 맥락 반복 입력 비용과 매 tick 새 세션/파일 증식을 줄이는 깨움**을 [#13](https://github.com/junghan0611/nixos-config/issues/13)에10.9 기준으로 남겼다. 깨우기·퇴근·기억·검증의 공통 기준이며, 기존[#5](https://github.com/junghan0611/nixos-config/issues/5) 기억 생산 계약·[#10](https://github.com/junghan0611/nixos-config/issues/10) mini 역할과 연결했다. fresh를 기본값으로 정하거나 이번 교체에서 heartbeat·역할·주기·기억·CLI 보존 정책을 바꾸지 않았다.
- ORACLE·ROADMAP·비공개 runtime README의 버전·rollback·FTS·검수 예외를 맞추고 Opus 문서 교차검토를 반영했다. Corepack은10.9 이미지의 격리 검증과 live 재측정을 구분했으며, update 스킬의 낡은 버전 수식은 제거했다. 비공개 설정·자격증명·대화·혼재된 runtime 리포 WIP는 이 공개 릴리스에 포함하지 않는다.

### 승인된 뒷정리와 복구 경계

- 정확한 임시 디렉터리2개(`/tmp/oc109-review`, `/tmp/oc109-ctx`)와 끝난 작업 helper7세션만 승인받아 정리했다. 직전 UID·파일 집합·해시·PID·자식 프로세스·cwd/FD 참조를 대조하고 helper를 먼저 종료한 뒤 사본을 회수했다. 변경 파일/커밋 목록과 편집 가능한 upstream 릴리스 본문은 작은600 영수증으로 먼저 보존했다.
- 대상 allocated와 root 가용량 증가 실측은 모두 **5,275,648B(약5.3MB)**였다. home은 영수증 기록 구간에8KiB 감소했으며 추가 회수로 세지 않았다. 다른 세션·공유 BuildKit 캐시·이미지 prune/GC는 건드리지 않았고 Opus 시민 세션도 유지했다.
- 현재10.9 이미지/base, 직전10.8 `3623dcc2…`와 pre-port 원본3파일, 더 이전10.7 `e122cbd2…`, **DB24 cold24+7e39 한 짝**은 보존했다. DB25에 old DB24 이미지만 start하지 않는다. 실제 rollback에도 새로운 유휴 게이트가 필요하며 검수/빌드용 host patch 상수는 실행 버전과 맞춘다. 복구 능력의 퇴역은 별도 선택이다.

## v2026.10.28 — OpenClaw 10.8 교체와 첫 자연 메멘토, 집 수선과 뒷정리 (verify 39PASS/1FAIL 원인 미확정)

### OpenClaw 10.8 — 같은 스키마의 마이너 교체

- Oracle Gateway를 **2026.10.8 (`dc2523e`)**로 교체했다. preflight exit0, 10.7·10.8 모두 shared state20/agent DB25로 스키마가 같고, compare는 ahead188/behind0이다. ARM64 base `b1b6f18b…`를 digest로 pull했고 실행 이미지는 **`3623dcc2…`**다. live `openclaw.json`은 교체 전 사본과 바이트 동일(`84232bf8…`)하며, ZAI·xAI·codex 정지와 Gemini 입력false·heartbeat0m 정책을 그대로 유지했다.
- 계약 검토: #178742(sandbox로 분류된 위임 child의 host CLI backend 거부)는 6봇 모두 sandbox off·sessionIsSandboxed false라 현재 구성에서 발동하지 않음을 `sandbox explain`으로 확인했다(미래의 모든 child에 대한 보장은 아니며, 피하려고 설정을 바꾸지 않았다). #183618은 명시 `accounts.default`가 있어 기존 동작이 유지된다. #180075는 CLI history owner가 바뀔 때 provider 전환을 멈추는 변경이며, 현행 fallbacks가 `[]`라 추가 fallback 대상을 쓰지 않는다는 범위에서만 확인했다(오류 형태·동작 전체가 무영향이라는 판정은 아니다). #183765 `managedNativeTools`는 켜지 않았다. config schema diff는 added13(모두 managedNativeTools)/removed0/changed0이다. compare 파일 목록이 300개에서 잘려 관심 커밋만 개별 조회했으며, 격리 validate와 schema diff는 보조 근거일 뿐 전체 runtime·auth·권한 검토를 대신하지 않는다.
- cron 부모 기억 admission 패치를 **10.8 한정 v4**로 재이식했다. 상류 소스 blob이 10.7과 같아(미수정) 번들 chunk 이름·원본/결과 해시·marker 상수만 바꿨다. 오프라인으로 미패치 baseline GREEN12·기본 RED·구 10.7 스크립트 fail-closed·이식본 GREEN12/멱등을 확인했고, 빌드 안 applied/verified와 **12개 behavior 단언**, companion6, 100fixtures를 통과했다. 공개 미러의 summarize 테스트가 10.7 때부터 10단언을 기대하던 누락을 12로 맞췄다.
- 실제 `gateway.suspend.prepare` 유휴 게이트(ready·activeCount0·blockers[])를 통과한 뒤 latest 재태그·recreate를 1회 했다. tini ELOOP로 1회 재시작(원인 미확인)한 뒤 RPC health까지 272초가 걸렸다. 기동 Doctor 경고는 10.7 영수증과 같은 대상·개수였고, `MaxListenersExceededWarning`(exit listeners 11) 1회가 새로 보였다. 모델 smoke·수동 cron·재색인·로그인/권한 변경은 하지 않았다.

### 첫 자연 메멘토 — 한정 증거

- 교체 뒤 첫 정기 `bbot-memento-autopilot`을 watcher로만 관측했다: **10/28 01:26:52 KST 기동 → 약 01:42:00 종료(15분 8초), `cron runs` ok/succeeded, Telegram delivered**, consecutiveErrors0. 본문 없는 게이트웨이 메타 로그로 claude-cli `claude-fable-5-1`의 cron 실행과 bbot outbound send ok를 확인했다. 직전 10.7 실행(595,215ms)보다 길었고, 1회 표본이라 원인은 조사하지 않았다.
- 이 한 회는 실행·배달 사실이다. memento 품질, 모든 Claude 경로의 정상, 15분 stall 계열 상류 수정의 해소, 속도 개선을 증명하지 않는다. 같은 구간의 경고색 로그 3종(`history refused across auth boundary: reason=auth-unknown`, `slow SQLite reclamation`, `slow session lifecycle`)은 10.7 비교 영수증이 없어 신규 여부가 미확정이다. 관측 134샘플 동안 재시작1·리스너 경고1에서 추가 증가는 없었다.

### 원문 FAIL과 미관측 보존

- verify는 교체 직후와 자연 실행 뒤 모두 **PASS39 / FAIL1 / UNKNOWN0**이다. FAIL은 `deliveryQueues.failed`의 두 번째 `session` 실패행(completed_permanent, 메타 없음)이다. 기록 시각은 교체 7시간 전이지만 교체 전 health 스냅샷이 없어 **업그레이드 회귀 여부와 원인은 미확정**이며, 실행 전후 count·시각 증감은 0이었다. 기준값 확장·행 삭제·reset으로 녹색을 만들지 않았다.
- mini·bbot 기억 색인은 dirty로 남았고 자연 수렴은 관측하지 못했다(forceindex 없음). 08:00 family reminder와 실제 대화는 이 컷 시점에 관측 전이다.

### 롤백과 보존 경계

- 10.8→10.7 롤백은 같은 스키마의 `e122cbd2…` 재태그 + 같은 유휴 게이트다. 그보다 옛 DB24로 내리는 복귀는 여전히 **cold24 + old 7e39 한 짝**이며, DB25에 old 이미지만 start하지 않는다. 10.8 base·e122·7e39+cold24·비공개 영수증을 보존했다. 비공개 openclaw-config 소스·설정·자격증명·대화 원문은 이 릴리즈에 포함하지 않는다.

### 버전업 뒤처리 — 이번 컷에서 실행

- GLG가 "버전업하면 남긴 사본과 이전 도커 이미지 등, 항상 뒷정리"를 지시했다. 이번 레인의 생성물과 불필요해진 이전 이미지를 인벤토리했다. 항목마다 full ID/경로, 참조, 원본/재생성물/복구 분류를 적었다. 그중 복구 능력과 무관한 정확한 집합만 승인받아 정리했다. 대상은 태그 없는 10.3 base 1개, 대체된 10.4 빌드 2개(`docker rmi`, -f/prune 없음), live와 바이트 동일했던 pre-swap 사본·빌드 컨텍스트, 재생성 가능한 schema·dist 사본, 끝난 감시 창 3개다. **df 실측 회수는 `/` +4.45GB, `/home` +5.2MB**다. 이 값은 Nix 평가가 함께 돌던 구간의 df 가용량 차이라, 삭제만의 기여로 단정하지 않는다. 지운 사본의 해시와 결과 줄은 비공개 최소 handoff로 먼저 옮겼다.
- 남긴 복구 자산은 다음과 같다. 현행 10.8 `3623dcc2…`, 10.8→10.7 롤백 `e122`(soak까지 유지), 더 옛 DB24 복귀 짝 cold24 + 7e39(10.4-tools·10.4 base 레이어 공유)다. 이 짝은 유일하게 검증된 DB24 cold 복구점이라, 퇴역 여부는 GLG의 별도 선택으로 남겼다(e122는 이미지 롤백이지 DB 스냅샷의 대체가 아니다). 다른 레인의 이미지·빌드 캐시는 손대지 않았다.
- `openclaw-update` 스킬에 **마감 단계**를 추가했다: 인벤토리 → 복구 능력 선택 분리 → 정확 집합 승인·실측 → 복구 경로 문서 정합 → CHANGELOG·tag/Release 갈무리. 자동 삭제나 고정 보존 세대를 만들지 않았고, commit·push·release 승인을 대신하지 않는다.

### 집 수선과 10.7 뒷정리 (10/26)

- README가 이 리포를 사람과 AI 형제가 함께 살며 일하는 기계이자 집으로, OpenClaw를 그 거주자가 사는 집으로 설명한다: 공개 운영 집과 비공개 라이브 짝, 의도된 넓은 호스트·Emacs 접근, 이웃 프로젝트와의 소유 경계, 그리고 옛 읽기 전용 메모를 현재 마운트 권한 모델에 맞췄다.
- 10.7 업그레이드 뒷정리는 GLG가 승인한 고정 집합만 직전 재확인 후 은퇴했다(native 기동 Doctor 사본8개, 닫힌 10.3 후보 이미지1개, 닫힌 gate·peer-facts 임시물, dead tmux3창). 실측 `/home` +1.35GB · `/` +1.21GB, 보호 집합(cold24 sha, 7e39·e122, live DB, native run manifest) 불변을 재확인했다. prune·광역 정리는 하지 않았다.
- 1,114줄이던 NEXT를 열린 항목만 남게 압축하고 원문은 `git show 07849d5:NEXT.md`에 보존했다. 이슈는 #9 종결(10.7 재측정), #5를 "OpenClaw 기억 로직 재검토"로 재정의, #10·#3에 현행성 코멘트, #12 보존으로 정리했다. ORACLE과 자동화 SSOT에 10.7 Workshop off, 사라진 review job, 미검증 symlink guard 후계, 봇이 native memory_search가 아니라 Andenken으로 검색한다는 사실을 반영했다.

## v2026.10.26 — OpenClaw 10.7과 메멘토 복구, 데이터 퇴역 절차

### OpenClaw 10.7 — 승인된 비선형 메이저 전환

- Oracle Gateway를 **2026.10.7 (`157d8c2`)**로 교체했다. 기본 선형 preflight의 FAIL은 보존하고, 정확 commit의 비선형 전환과 agent DB **24→25**를 별도 승인받았다. 정지 writer의 cold24 사본을 봉인하고, old 이미지의 복원 admission과 네트워크 없는 별도 사본 이관을 검증한 뒤 실제 원본을 native Doctor로 이관했다. agent DB7개 모두25·owner 일치, shared state20을 확인했으며 이관 사본을 원본에 덮어쓰지 않았다.
- cron 부모 기억 admission 패치를 **10.7 한정 v4**로 이식했다. 미패치 characterization GREEN·기본 RED를 확인한 뒤 import1줄과 classifier1호출만 바꿨으며 상류 cycle 전파를 보존했다. 정확 버전·번들·원본/결과/helper 해시 가드, **12개 behavior 단언**, node-user companion6검사와 무네트워크 Corepack 핀 검증을 통과했다. Andenken pin10.33.0·dependency·lockfile·runner/parser는 그대로이며 새 base의 기본 pnpm은12.15.0이다.
- ZAI·xAI·codex 정지, Gemini 입력false·heartbeat0m, 기존 primary/fallback/defaults를 보존했다. 검수 도구에 명시적 disabled 계약을 추가해 config와 runtime을 함께 검사하며, 활성5계정·누락/형식 오류·필수 플러그인·설정 drift 경계를 **오프라인100fixtures**로 검증했다. provider를 다시 켜거나 검사를 약하게 만들어 통과시키지 않았다.
- Workshop의 제거된 propose 모드는 **명시 off**로 이관하고 approvalPolicy를 정식 제거했다. pending/quarantined4묶음의 draft/support5파일을 비활성 archive에 보존하고 바이트 일치를 확인했다. 설정 차이는 native 버전 bookkeeping과 이 두 Workshop 경로뿐이었다. 옛 수동승인 큐 기능이 유지되는 것은 아니며, mode unset으로 auto를 상속하지 않는다.
- 실제 이미지는 **e122cbd2…**, ARM64 base는3cf9182f…다. RPC·활성5계정·정지 정책·핫픽스·공개면을 확인했다. 원래24 비교는37PASS/2FAIL/1UNKNOWN, 별도 post-native/pre-gateway 비교는38PASS/2FAIL/0UNKNOWN이며 추가 startup config drift는0이었다. 당시 두 cron 실패는 cold24와 같은 기존 오류로 분류했고, 원문 FAIL/UNKNOWN과 이관3경로 판독을 보존했다. 전체 verifier를 녹색으로 고치지 않았다.

### 쿼터 복귀 뒤 메멘토의 자연 실행 확인

- Claude 한도로 실패하던 `bbot-memento-autopilot`이 **10회 연속 오류 뒤 자동 비활성화**됐음을 다음 아침 확인했다. GLG 승인으로 native cron enable을1회 수행해 기존3시간 anchor·Fable 모델·Telegram 배달을 유지하고 다음 자연 슬롯을 복원했다. enable이 내장 수행한 실패 카운터 초기화와 과거 실패의 해소 증명을 구분하고, SQL 조작·강제 cron 실행은 하지 않았다.
- **10/26 07:26:52 KST 정기 기동 → 07:47:02 정상 완료·Telegram delivered**, 소요1,210,608ms를 확인했다. 다음 예약은10:26:52다. Fable/claude-cli의 실제 서빙과 배달은 이 자연 실행으로 닫았으며, 수동 호출을 정기 성공으로 대신하지 않았다. 관측 로그는 상태 변경 때만 기록했으며 경과 시간만으로 성공·실패를 판정하지 않았다.
- 전날 승인된 mini 정상 요청1회는 사용한도에 막혔다. 그 앞의 권한 거부 요청은 exact-image guard와 자체 probe metadata로 model0을 확인했으며, backend 위장·embedded fallback·다른 모델/키 우회는 하지 않았다. 다음 아침 추가 mini 검수는 GLG 지시로 생략했다. 메멘토 성공을 mini/Sonnet·가족 cron·모든 Claude 모델의 검수로 확대하지 않는다.

### 데이터 퇴역을 공통 운영 절차로 통합

- `docs/data-retirement.md`에 기기 공통 **원본/재생성물 구분 → 정확 후보·활성/차용 참조 확인 → 집합 승인 → 실행/복원 표지** 절차를 마련했다. README·AGENTS·운영 스킬과 Oracle 유지보수의 storage review를 연결하고, 사전 수집에 정본 사본·용량·승인 미결 상태를 남겼다. 자료·백업·작업 잔여물을 캐시 이름이나 보존 일수만으로 일괄 삭제하지 않는다.
- 승인된 역사적 사본·개발/빌드 잔여물은 원본과 현행 봇 DB·auth를 보호하며 퇴역시켰다. 업그레이드 작업의 **임시4디렉터리·실패 후보2이미지**만 별도 참조 검토 후 정리해 home 가용량 약6.57GiB 증가를 관측했다. 이미지 논리 크기를 실제 회수량으로 세지 않았고 광역 prune는 하지 않았다. 중단 지시 이후 추가 삭제는 없었다.
- 공통 Home Manager에 git-annex를 선언하고 네 프로필을 평가했다. 설치 전환·annex init/add/drop/전송은 하지 않았으며, 세션 코퍼스의 목적지·독립 사본·reader/manifest 계약은 후속 설계로 남겼다. 다른 리포의 용량 축소 권고를 그 리포 데이터 삭제나 기억축 재설계 승인으로 확대하지 않았다.

### 보존·미완 경계

- **복귀는 검증된 cold24 + old7e39 이미지의 짝**이다. DB25에 old 이미지만 start하지 않는다. 이관 뒤 새 대화·토큰 회전은 과거 사본 복원으로 보호된다고 가정하지 않으며 복귀 전에 별도 보존 판단이 필요하다. cold·현재/복귀 이미지·필수 FAIL/차단 영수증은 보호했다.
- 당시 family cron 오류4의 원인, mini/Sonnet 재검수, 기억 색인 자연 수렴, 초기 tini/ELOOP의 근본 원인은 별도 미완이다. 남은 startup backup/capture·SDK 백업·작업창·기존 이미지 등은 새 inventory와 승인부터이며 이번 컷을 추가 삭제 허가로 삼지 않는다. 비공개 설정·자격증명·대화 원문·실행 사본은 공개 릴리즈에 포함하지 않는다.

## v2026.10.25 — Oracle 분기 유지보수와 재부팅 절차

### 재부팅을 문서가 아닌 운영 스킬로

- **[oracle-reboot 스킬](https://github.com/junghan0611/nixos-config/blob/v2026.10.25/.claude/skills/oracle-reboot/SKILL.md)**을 리포 전용 정본으로 추가했다. 범위 승인 → 상태 수집 → 개별 정리 → 명령별 권한 확인 → 실제 Gateway 유휴 게이트 → 재부팅1회 → 재접속 복구를 연결한다. 기존 유지보수 문서는 진입 링크만 남기고, AGENTS·NixOS 운영 스킬·README의 라우팅을 통일했다. 새 자동 재부팅기·cron·watcher나 봇용 스킬 배포는 만들지 않았다.
- 교차 검수에서 **SSH 로그인 셸의 옵션 오염, 짧은 게이트 만료, 인증 실패 뒤 hold 잔존, 시도와 수락 기록의 혼동**을 찾아 보완했다. 마지막 동작은 서브셸로 격리하고, 실제 권한을 prepare 전에 확인하며, 남은 TTL이 최소60초의 셧다운 예산을 충족할 때만 진행한다. 예산은 더 긴 정지 지연에 맞춰 늘려 판단하며 고정 TTL로 가정하지 않는다. transport 실패도 저장된 ID로 수동 resume 안내를 제공하고, attempt·명령 exit·실제 새 boot ID를 구분한다. 덮어쓰기와 불명 결과의 자동 재시도는 차단한다.
- Oracle `run.sh d)`에 **삭제 없는 영속 사전 수집**을 연결했다. system/user 실패 유닛·부트 기본 선택·GC root·프로세스 메타데이터·Docker·자동 기동 없는 Emacs probe·정리 예상치를 기록하고, 실행 당시 정본5파일의 사본과 해시를700/600 영수증에 보존한다. Git index의 기회적 갱신을 피하고 Nix 평가는 opt-in·lock 갱신 금지로 구분했다. `COLLECTION_COMPLETE`는 수집 완료이지 서비스 정상이나 실행 승인이 아니며, dry-run 내부 오류 은폐 가능성도 표시한다.
- **오프라인11검사**에 정본 누락·권한·부분 실패·비Oracle 거절·메뉴의 SSH 소켓 보존·Emacs 임시 경로·Oracle 저널 보존을 남겼다. 문서의 실제 Python 게이트를 추출해14합성 응답을 검사하고, Bash4블록은 실행 없이 문법·격리 구조를 확인했다. bool 카운트·누락·블로커·만료·셧다운 예산 부족을 통과시키지 않는다. 합성 검사를 실서비스 정상 증거로 확대하지 않았다. 릴리즈 gate의 `nix flake check --no-build --offline --no-update-lock-file`로 네 프로필 평가도 통과했으며 패키지 빌드·시스템 전환은 하지 않았다.

### 승인된 공간 회수와 실제 복구

- 현행 NixOS 모듈 Home Manager와 별개인 **옛 standalone HM23 링크2개**만 은퇴시키고, 나이·시스템 세대 삭제 없는 사용자 GC를 실행했다. Nix는 약2.2만 경로·22.2GiB 해제를 표시했고, `df`의 실제 root 여유 증가는 **약23.6GiB(5.5→29GiB)**였다. 현행 HM·별도 사용자 profile과 crypto·현재/booted system·복귀71을 보존했다. pnpm store·봇 상태·백업·타 레인 산출물은 이 범위에 포함하지 않았다.
- 실제 ready·active0·blockers없음·유효기간을 검증한 뒤 **Oracle을 재부팅1회** 수행했다. 새 boot ID와 current=booted인 세대72로 실제 부팅을 확인했다. 이후 root 여유36GiB·home5.2GiB를 관측했으며, GC 직후보다 추가 증가한 root 공간의 원인은 단정하지 않았다. Nix 구성 변경·재switch·OpenClaw 버전업은 없었다.
- 의도적으로 자동 기동되지 않는 **agenda용 Emacs server를 geworfen 정본으로 복구**한 뒤, 컨테이너14개 기동·health 대상 정상·Gateway RPC·공개 URL 기대 상태·comments ping·system/user 실패 유닛0을 확인했다. translation-server는 장수 프로세스라는 이유로 수동 기동이라 추측하지 않고 실제 enabled unit과 실행 파일을 확인했다. 턴 관측의 미완료 행은0이었고 과거 실패 기록은 보존했다. 인증된 앱 세션·실제 봇 답변까지 HTTP 결과로 일반화하지 않았으며 강제 모델 smoke/prewarm은 하지 않았다.
- Gateway는 **10.4와 같은 이미지**를 유지했다. 기동 초기 tini ELOOP1회 뒤 재시작 수1로 안정됐으나 근본 원인이 해결됐다는 뜻은 아니다. home 공간과 주간 나이 기반 GC의 복귀 세대 보존 정책은 별도 판단으로 남겼다. 비공개 설정·인증·원문·실행 영수증은 릴리즈에 포함하지 않는다.

### 정리 도구와 전 기기 메뉴의 안전 경계

- `diskclean.sh deep`의 마지막 safe 전용 조건이 정상 dry-run을 exit1로 끝내던 오류를 고쳤다. 알려진 `emacs*`·`agent-emacs*` 임시 경로를 제외하고 Oracle journal의 추가200M vacuum을 없애 선언된1GiB 진단 보존을 유지했다. 이는 일반적인 활성 사용 감지나 중간 모든 명령의 오류 전파를 구현했다는 뜻은 아니다.
- safe/deep가 **전체 묶음**이라는 점과 나이 기반 GC가 복귀 세대1개 보존을 보장하지 않는 점을 메뉴·스킬·README에서 분명히 했다. 부분 승인에는 개별 명령을 사용한다. **네 프로필 모두** `run.sh` 시작 시 자동으로 수행하던 GitHub SSH 제어 소켓 삭제를 없애고, 필요한 때 명시적으로 선택하는 **g** 메뉴로 분리했다. Oracle 이외의 d 분기는 기존 동작을 유지했다.

### 직전 태그 이후의 Andenken 환경 수선·업데이트 경계

- `93d90bb`의 **정확한 pnpm10.33.0 Corepack 캐시 사전 공급**을 갈무리했다. 이미지 기본 pnpm12.5.1과 root 소유 캐시는 유지하고 `--activate`나 쓰기 권한 확대를 사용하지 않았다. Andenken의 packageManager·dependency·lockfile·runner/parser와 호스트 Nix pnpm을 바꾸지 않았으며, 핀 변경과 이미지 캐시의 자동 동기화도 만들지 않았다. 당시 fresh/offline 합성 읽기13검사×3과 운영 검증32 PASS를 확인했고 실제 private 히트는 다음 자연 사용 관찰로 남겼다.
- `e881e65`의 **10.5 보류 결정**도 포함했다. 선언 agent 스키마24→25와 분기 계보 때문에 마이너 교체로 다루지 않았으며, 이관 후 이미지 재태그만으로10.4를 복구할 수 없음을 기록했다. 이번 컷은10.4를 유지한 호스트 유지보수이며,10.7은 공간·스키마·계보를 읽기 전용으로 검토할 다음 단계다. 이미지 다운로드·DB 이관 승인을 포함하지 않는다.

## v2026.10.17 — 내장 요약과 호스트·봇 도구 정렬

### 본문 추출은 도구로, 요약은 현재 봇의 턴에서

- Oracle 호스트와 봇의 **gog0.45.0·summarize0.25.2**를 정렬했다. gog는 ARM64 정적 바이너리를 스킬 트리 밖에 두고, 호스트 원본과 봇용 사본을 구별했다. 바이너리 갱신에 재인증·scope 확대를 섞지 않았다.
- **6봇 모두 OpenClaw 내장 summarize 스킬**을 선택하도록 커스텀 링크6개만 해제하고 배포 제외 목록에 추가했다. 본문 추출 결과는 현재 봇의 기존 턴에서 요약한다. 별도 Pi CLI 설치와 OpenClaw agent 재호출 방식은 채택하지 않았으며, 호스트의 Pi/Codex 구독 설정은 봇과 분리했다.
- `summarize`와 `summarizer` 두 실행 경로에 **추출 전용 가드**를 붙였다. 중앙 agent-config 래퍼의 종량 API 키 제거를 재사용하고, 모델·CLI·LLM Markdown·전사 설정·설치/daemon·JSON 출력을 거부한다. 모든 입력에 Firecrawl off와 원문20000자 상한을 강제하며, readability 변환은 웹 URL에만 적용한다. 임의 셸 실행까지 막는 보안 샌드박스는 아니고, 공유된 중앙 래퍼 변경은 봇에도 반영된다.
- 교차 검수에서 대소문자 명령·전사 옵션 변형·별칭 우회·Firecrawl 인수 충돌·JSON의 원문 중복 출력을 찾아 보완했다. **영구 회귀6테스트**에 차단19사례와 실제 웹 추출·인수 순서·파일/URL 전달 차이·상한·별칭·키 제거·기존 기억 패치를 남겼다. 컨테이너 검사는 외부 네트워크·인증 마운트·별도 요약 모델 호출 없이 수행했다.
- GLG가 IANA 문서 URL을 **gpt 봇과 mini(Sonnet) 봇에 직접 보내 스킬 사용과 한국어 요약 성공을 확인**했다. 이는 사용자 실사용 확인이며, 모든 봇의 대화나 모든 파일 형식을 검사했다는 뜻은 아니다. 일반 텍스트는 직접 읽고, PDF의 uvx/markitdown 부재·실네트워크 YouTube 추출·전사는 별도 경계로 남겼다.

### 운영 반영과 복구 경계

- 후보 설정을 네트워크 없는 읽기 전용 환경에서 검증하고, 실제 원자적 idle gate의 ready·active0·blockers없음·writeCustody없음을 확인한 뒤 **Gateway를 재생성**했다. OpenClaw 본체는2026.10.4와 기존 기억 패치를 유지하고 도구층만 교체했다. Dockerfile·가드의 공개 미러와 운영 사본을 일치시켰으며 최소 빌드 컨텍스트에도 새 가드를 포함하도록 절차를 보완했다.
- **운영 검증32 PASS·FAIL0·UNKNOWN0**,6봇 bundled/eligible, 두 CLI 별칭의 버전과 실제 봇 컨테이너의 합성 HTTP 본문 추출19956자를 확인했다. 설정 내용은 교체 전후 동일했다. 검증용 별도 요약 모델·Google API 호출은0회이며, 승인된 교차 검수 턴이나 기존 봇 자동화 전체가0회였다는 뜻은 아니다.
- 기동 직후 **tini ELOOP4회가 자동 복구**됐고 RPC 준비 후 재시작 수4로 안정·healthy를 확인했다. 지속 crash-loop는 아니지만 ELOOP가 수정됐다는 주장도 하지 않는다. 직전10.4 이미지·10.3 롤백과 링크별 복원 좌표를 보존했으며, 이미지 롤백과 gog 바이너리 롤백은 별개다. 전체 스킬 재배포·이미지/캐시 prune·추가 Doctor 리허설은 수행하지 않았다.
- ORACLE에 호스트/봇 역할·비용 경계·검사 방법을 정리했다. 비공개 설정·인증·사용자 원문·로그·백업과 빌드 산출물은 공개 릴리즈에서 제외한다.

### 직전 태그 이후의 호스트 도구·접속 확인

- gog 설치기가 두 tar 경로 형식을 수용하고, 릴리즈·아키텍처·정적 바이너리를 검증하며 실패 시 기존 설치를 보존하도록 보완했다. 격리 fixture7시나리오를 추가했다. 미사용 Netlify CLI·TypeScript language server는 외부 패키지 선언에서 제외하고 TypeScript 컴파일러는 유지했다. Oracle의 기설치본 제거까지 수행한 것은 아니다.
- GLG의 Control UI·Android 기본 연결 확인을 운영 후속에 반영했다. Android TLS 불일치의 인증서 갱신 시점은10.4 교체보다 앞선 사건으로 구분했고, 개별 WebSocket·선택 패널의 모든 동작까지 확인했다고 확대하지 않았다.

## v2026.10.16-openclaw.1 — OpenClaw 10.4 운영 교체

### OpenClaw 10.3 → 10.4

- Oracle Gateway를 **2026.10.4**(`383c124`)로 교체했다. ARM64 기반 이미지 digest를 고정하고, 선언 스키마 state20·agent24가 직전10.3과 같음을 확인했다. GitHub compare의 파일300개 상한을 보완하기 위해 trees API로 변경431파일을 식별하고 주요 런타임 경로의 diff를 검토했다. 이는 실제 대화의 모든 동작을 검증했다는 뜻은 아니다.
- **cron 부모 세션 기억 admission 패치**를 실제10.4 Docker 번들 기준으로 재이식했다. 미패치 characterization GREEN·기본 검사 RED에서 패치 후10개 단언 GREEN으로 닫았고, 버전·번들 위치·원본·결과·helper 해시의 fail-closed 가드를 유지했다. 기반 이미지는 `sha256:e79f0168…c8bb16`이며, Dockerfile·패치·검출기의 공개 미러를 운영 사본과 대조했다.
- GLG의 마이너 업데이트 방식에 따라 새 cold archive·Doctor 리허설·전체 복원 시험 없이 진행했다. 격리된 네트워크·읽기 전용 설정으로 후보를 검증한 뒤, 원자적 idle gate의 ready·active0·blockers없음을 확인하고 교체했다. 기동 Doctor를 포함해 약6분 뒤 RPC가 준비됐고, 이번 기동의 ELOOP·재시작은0회였다. 원인이 수정됐다는 일반화는 하지 않는다.
- **모델 호출0회**, 운영 검증32개 PASS·FAIL0·UNKNOWN0을 확인했다. Telegram6계정 연결, 플러그인·패치 해시·서빙 URL·comments ping을 검사했고, 코디가 실제10.4 이미지·healthy·재시작0·10.3 롤백 이미지 보존을 독립 확인했다. 설정 내용은 교체 전후 변경0경로였지만, Doctor의 delivery row 정규화 등 모든 쓰기가 없었다는 뜻은 아니다.
- 교체 직후6봇 sessions의 files/eligible 수가 모두 같음을 확인했다. 이는 verify의 정보(INFO) 항목이며, mini·bbot 일반 기억 색인의 일부 지연과 dirty 상태는 다음 정기 동기화 관찰로 남겼다. 첫 실제 대화·자연 cron·인증 후 Control UI WebSocket·Android도 이번 점검으로 닫지 않았다.

### 공간·복구 경계와 운영 문서

- 승인된 미참조 Nix GC는 시스템·프로필·롤백 세대를 삭제하지 않고 약582MiB를 회수했다. 이후 공간 정리가 끝난 뒤 root 여유16.7GiB를 재측정하고 추가 삭제 없이 후보 빌드·교체를 진행했다. 다운로드·빌드의 디스크 증가량과 준비 시간을 운영 스킬에 관측값으로 남겼다.
- GLG 승인으로 옛10.2 이미지를 은퇴시켰으며 **직전10.3 candidate는 보존**했다. 이미지 삭제만으로 디스크가 풀리지 않고 BuildKit cache가 레이어를 보유하는 사례를 기록했다. cache의 표시 크기·이미지 논리 크기와 실제 회수량을 구분하며 전체 prune를 자동 허용하지 않는다.
- ORACLE의 현재 버전·롤백·hotfix, ROADMAP의 교체 영수증, NEXT의 후속 관찰과 업데이트 스킬을 현행화했다. 컨테이너 층의 Doctor capture는 휘발성 사본이며 지속 보존·복원 검증을 하지 않았다. 비공개 설정·인증·개인 로그·원본 백업은 공개 릴리즈에서 제외한다. 모델·보조 호출·전사·채널 권한 정책은 바꾸지 않았다.

## v2026.10.16 — 재현 가능한 작업장의 대문 정리

### README 현행화와 프로젝트 소개

- README를 현재 선언과 깃 이력에 맞춰 재구성했다. NixOS·home-manager 26.05 기준, 패키지 통제 3층, 호스트와 편집기·스킬·연결·기억 저장소의 소유권을 명시했다. 선언된 패키지와 각 호스트의 실제 전환 상태를 구별했다.
- 폐기된 ACP 경로·옛 모델 목록·서비스 배포 단정·삭제된 안내서 링크를 걷어냈다. OpenClaw 최신 라우팅과 운영 절차는 담당 핸드북으로 연결하고, 공개 Docker 참조와 비공개 라이브 상태의 경계를 분명히 했다. 설치 예시는 활성화 전 build와 호스트 검토를 먼저 안내한다.
- homepage에 `nixos-config` 한영 프로젝트 소개글을 작성해 홈페이지 코디에게 인계했다. 재현 가능한 작업장, 패키지 출처, 설치 이후의 돌봄과 복구 경계를 설명하며 개인 운영 상세는 싣지 않았다. 홈페이지 코디의 편집 검토와 격리 통합 gate #252(Hugo·Eval·JSON-LD·한영 카드·페이지 메타·입력 해시 일치)를 확인했다. 실제 브라우저 검증과 홈페이지 커밋·배포는 이 소스 저장소 릴리즈에 포함하지 않는다.

### OpenClaw 10.3 사후 관찰

- 직전 태그 이후의 `659c5d0` 기록을 갈무리했다. 첫 자연 bbot 메멘토의 실행·발행·Telegram 배달 확인으로 해당 대기 항목을 닫았다. 근거는 당시 운영자의 측정 전달과 GLG가 제공한 배달 원문이며, 이번 세션에서 런타임을 재호출하거나 개인 원문을 공개하지 않았다. 첫 수동 실대화·가족 cron 도구 권한·기억 수렴·인증 후 Control UI·Android 검수는 계속 열린 후속이다.

## v2026.10.14 — OpenClaw 10.3와 단계별 업데이트 절차

### OpenClaw 10.3 운영 교체

- Oracle 게이트웨이를 **2026.10.3**(`59cb447`)으로 교체했다. ARM64 기반 이미지를 digest로 고정하고, cron 부모 세션 기억 admission 패치를 실제 Docker 번들 기준 **v3**로 이식했다. 미패치 기본 검사의 RED와 패치 후 10개 단언 GREEN을 확인했으며, 버전·원본·결과·helper 해시 가드는 유지했다.
- 선언 스키마는 shared state **20**, agent **24**로 같았다. GLG 결정에 따라 이번 마이너 업데이트는 새 cold archive·Doctor 리허설·전체 복원 시험 없이 유휴 상태에서 교체했다. 실제 기동의 자동 Doctor는 실행됐다. 교체 전후 설정 변경 경로는 0개였고, Codex 비활성 설정을 유지했다.
- **모델 호출 0회**의 운영 점검으로 RPC readiness, Telegram 6계정 연결, 플러그인·서빙 경로를 확인했다. 첫 실제 대화·자연 cron, 인증 후 Control UI WebSocket·Android는 별도 관찰로 남겼다. 기동 tini ELOOP 4회는 재시작 정책으로 회복했으며, RPC 준비와 Docker health 표시의 지연을 구분했다.
- 승인받은 9.8 이미지를 정리하고 직전 **10.2 candidate 이미지는 보존**했다. 같은 스키마와 이미지 보존만으로 기동 후 config·auth·외부 OAuth 효과까지 되돌릴 수 있다고 주장하지 않는다. 비공개 설정·로그·자격증명·영수증은 릴리즈에 첨부하지 않는다.

### 업데이트 절차 내재화

- 흩어져 있던 판정·패치 이식·기동·복귀·함정을 **[당시 openclaw-update 스킬](https://github.com/junghan0611/nixos-config/blob/de0ae50c3a2d70ce54b76bdcdd2a0520d12df1b8/.claude/skills/openclaw-update/SKILL.md)**로 모았다. 자동 교체기가 아니라 사람이 단계별 결과를 확인하는 절차서이며, 기존 OpenClaw·NixOS 스킬과 운영 문서에서 연결했다.
- 읽기 전용 preflight·verify 점검면을 추가하고 교차 검수로 실패 시 닫히도록(fail-closed) 수선했다. 조회 실패·잘못된 스키마를 마이너로 오판하거나 RPC 실패를 마지막 URL 성공으로 덮는 경로를 오프라인 실패 fixture로 재현·차단했다. 설정 사본·패치·이미지 비교 누락은 UNKNOWN, 설정 변경은 경로명만 출력해 사람의 판단을 받는다. Linux ARM64 이미지 선택과 전체 패치 해시도 검증한다. 스키마 선언은 초기 분류 근거이지 모든 미래 릴리즈의 실행 승인이나 롤백 안전성 증명이 아니다. 실제 모델 smoke·삭제·push 권한은 별도로 구분한다.

### 음성 접점 조사

- **[음성 전사 조사 #12](https://github.com/junghan0611/nixos-config/issues/12)**를 열어 기존 OpenAI 구독 안의 공식 무추가비용 경로를 조사 대상으로 삼았다. Oracle 로컬 전사 모델 운영과 유료 API·fallback 활성화는 제외했다. 공식 Sign in with ChatGPT 공유 flow의 전사 API 제한과, 기존 OpenClaw OAuth 구현의 미확인 사용권·과금을 구분하고 적용을 보류했다. 더 넓은 STT·TTS·STS 접점 탐색까지 불가로 닫지는 않았다.

## v2026.10.12 — OpenClaw 10.2 직행 컷오버

### OpenClaw 9.8 → 10.2

- Oracle 게이트웨이를 9.9·10.1을 건너 **2026.10.2**(`b8952d4`)로 올렸다. shared state는 v19→v20으로 이관했고 agent DB는 v24 그대로다. 모델·채널·권한 설정은 바꾸지 않았다. 기반 이미지는 ARM64 digest로 고정했고, Claude Code·summarize·yt-dlp·jsonschema는 운영 실측 버전으로 핀했다.
- **cron 부모 세션 기억 admission 패치를 10.2 번들 기준 v2로 다시 썼다.** 상류 10.2도 부모 키를 놓친다. 패치는 import 1줄과 호출 2곳만 바꾸고, 원본·결과·helper 해시를 고정해 다른 버전이나 번들 변형이면 빌드를 거부한다. 패치 전 baseline은 부모 분류에서 실패하고 패치 후 10개 단언을 통과한다. 컷오버 뒤 6봇의 세션 색인 수가 대상 수와 같다.
- 전환 전에 정지 상태 cold 사본을 떠서 검증했다. 사본에 네트워크를 차단한 Doctor를 돌려 스키마 이관과 설정 무변경을 확인했고, 백업을 전부 복원해 9.8이 복원본을 받고 이관된 상태는 거부함을 확인했다. 실제 전환은 idle 확인 → 정지 → writer를 멈춘 상태의 백업(live와 비교 일치) → 이미지 교체 순서였다. 기동 Doctor를 포함해 약 6분 만에 준비됐고 재시작은 없었다.
- 6봇 무배달 응답이 모두 예비 모델 없이 성공했다. Telegram 6계정이 연결됐고 서빙 URL 8+3개가 기대값과 같았다. Control UI·Android 앱 인증 접속, 첫 자연 cron, 첫 기억 검색은 사후 관찰로 남겼다.
- 롤백은 9.8 패치 이미지와 정지 상태 백업의 짝이다. 이미지만 되돌리면 9.8이 v20 상태를 거부한다. CLI 홈 디렉터리와 전환 뒤 갱신된 OAuth 토큰은 백업 범위 밖이다. 9.7 롤백 이미지와 이전 cold backup, 검증용 사본은 정리했다.
- [운영 함정](https://github.com/junghan0611/nixos-config/blob/v2026.10.12/docs/openclaw-gotchas.md)에 이번에 밟은 다섯 가지를 남겼다. 복사한 상태의 Doctor는 OAuth 갱신을 시도하므로 네트워크를 끊는다. Doctor 플래그 이름이 버전마다 다르다. 기동 판정은 Docker health 표시가 아니라 RPC로 한다. 기동 Doctor의 DB 사전 백업이 1GiB를 넘는다. codex 비활성 설정을 유지해야 한다.

### OpenClaw 운영 정책·문서

- 공통 보조 호출(utility) 모델을 명시적인 `openai/gpt-6-luna`로 정하고, 운영자에게 알려진 목적만 허용하는 정책을 [자동화 문서](https://github.com/junghan0611/nixos-config/blob/v2026.10.12/docs/openclaw-automations.md)에 정리했다. 실제 확인한 것은 제목 생성 1회다. 다른 소비자와 과거 Anthropic 보조 호출의 인증·과금 경로는 미확인으로 남겼다.
- 9.9 업데이트를 검토한 뒤 보류했다(이번 10.2 직행으로 대체). 에이전트 검수 보고서는 저장소에 두지 않고 로컬 전용(`.agent-reports/`)으로 옮겼으며, 오래된 설치·실험 가이드 17개를 archive로 이동했다.

## v2026.10.8 — OpenClaw 9.8 안정화와 Telegram 토픽

### OpenClaw 운영·복구

- Oracle 게이트웨이를 9.6 → 9.7 → **2026.9.8**로 올렸다. 9.7에서 shared state v19·agent DB v24로 이관했고, 9.8은 추가 마이그레이션 없이 적용했다. main·gpt 기본 모델은 ChatGPT 구독 경로의 `openai/gpt-6.1-sol`로 전환하고 격리 실응답을 확인했다. 현재 롤백은 9.7 이미지와 대응 cold backup을 함께 사용한다. 업그레이드 영수증·세션 모델 선택의 제한은 [운영 함정](https://github.com/junghan0611/nixos-config/blob/v2026.10.8/docs/openclaw-gotchas.md)에 남겼다.
- **cron 부모 세션의 기억 admission 분류**를 수선했다. 시스템 메시지만 있는 부모를 일반 대화로 잘못 세어 영구 dirty를 만드는 불일치를, 기존 cron 키 파서와 계보 분류를 사용하는 9.8 한정 이미지 패치로 막았다. 10개 단언의 회귀 검사를 보존했고 6봇의 clean·identity 상태와 기존 청크 보존을 확인했다. 다음 정기 실행의 수렴 관측과 상류 수정 후 패치 회수는 후속으로 남겼다.
- Home Assistant 자격증명 파일을 저장소 밖에서 read-only 마운트해 lifetract 도구에 연결했다. 저널 스크린샷도 두 HOME 경로에서 읽을 수 있게 했다. read-only 파일 마운트가 외부 API의 쓰기 권한을 제한하는 것은 아니며, 새 자동화 권한을 부여하지 않는다.
- 익명·읽기 전용 GitHub 링크 리더 플러그인을 활성화하고, main의 typing 표시를 기본값으로 되돌렸다. 쓰지 않는 이전 이미지·cold backup을 정리했으며 현재 복구에 필요한 9.7 롤백 짝은 유지했다.

### Telegram 그룹·DM 토픽

- 기존 사용자별 DM은 유지하면서 별도 가족 그룹에 **호출 시 응답·방별 발신자 허용**을 적용했다. 구성원은 일반 멤버면 되고, 봇의 토픽 관리 권한으로 토픽 생성·수정 도구를 사용할 수 있다. 그룹 토픽 실사용 성공을 확인했으며 Sonnet 5·Claude CLI 경로를 유지했다.
- **6봇 모두 DM Threaded Mode와 사용자 토픽 생성을 활성화했다.** BotFather Mini App → Bot Settings → Threads Settings 경로를 명확히 했고, 일반 DM 설정이나 `/mybots` 텍스트 메뉴로 활성화할 수 있다는 혼동을 제거했다. 각 Bot API 플래그와 OpenClaw probe를 확인한 뒤 Telegram 플러그인만 새로고침했다. Gateway 재시작·기존 DM 리셋·모델 변경 없이 6계정 정상 연결을 재검수했다.
- [Telegram 운영 문서](https://github.com/junghan0611/nixos-config/blob/v2026.10.8/docs/openclaw-telegram-topics.md)에 그룹·토픽 세션, Telegram 권한과 OpenClaw 발신 허용의 차이, 토픽 관리 도구 범위, 개인 DM의 비공개 내용 전달 금지 지침을 정리했다. 토픽별 세션 분리는 workspace 기억의 강제 격리가 아니고, 기존 flat DM 맥락의 자동 이관도 보장하지 않는다. 비공개 설정·사용자/방 ID·토큰·원본 백업은 공개 릴리즈에서 제외했다.

### Cloudflare 이전 후속

- apex·www·notes의 Workers 전환과 DNS 검수를 완료했다. junghanacs.com DNSSEC 서명·resolver 검증을 확인하고 Netlify DNS zone을 삭제했다. Netlify 사이트는 Free·자동 배포 해제 상태로 보관하며, 등록기관 정리는 완료 상태로 정정했다. 담당 이슈는 [#11](https://github.com/junghan0611/nixos-config/issues/11)이다.
- DNS 관측은 Oracle·DoH·TCP를 사용하고, DNSSEC 해제 시 DS를 먼저 제거하는 순서를 기록했다. 독립 터널 이전·기존 프록시 철거는 접근제어·클라이언트·복구 절차를 먼저 굳히기 전까지 보류한다.

### 남긴 검수·보류

- DM 토픽의 첫 실대화 세션·답변 위치 검수, 다음 메멘토 이후 기억 분류 수렴, `gpt-6.1-sol` 세션 선택 경로와 Android 사용자 핀 확인은 NEXT에 남겼다. 채널 운영·Telegram 봇 간 대화는 이번 컷에 포함하지 않았다.

## v2026.9.30 — Cloudflare 이전을 맡다: 도구와 토큰

### Cloudflare 웹 퍼블리시 ([#11](https://github.com/junghan0611/nixos-config/issues/11))

- homepage#2 "웹 퍼블리시를 Cloudflare 하나로"를 이 리포의 #11로 이관했다(GLG). 계정·토큰·DNS·터널·도구 설치는 nixos-config가, 사이트 설정·실배포·검증은 사이트 리포(homepage#3, garden)가 맡는다. oracle은 상시 배포 플랫폼이고 노트북은 켜져 있을 때의 검수대다.
- wrangler와 공식 Cloudflare CLI `cf`(beta)를 pnpm 2층에 선언했다(`scripts/external-packages.sh`). 처음에는 nixpkgs 26.05의 wrangler 4.93을 home-manager에 넣었지만, 주 단위 릴리즈를 nixpkgs가 못 따라가(unstable 4.141, npm 4.144) 최신을 쓰기로 하고 내렸다. 사유와 회수조건은 스크립트 헤더에 있다. npm판 workerd는 nix-ld 위에서 `wrangler dev` 응답까지 실측했다.
- Cloudflare CLI 텔레메트리를 `shell.nix` sessionVariables로 껐다(`CF_SEND_TELEMETRY`, `WRANGLER_SEND_METRICS`). API 토큰은 전역 env에 두지 않고 호출마다 `CLOUDFLARE_API_TOKEN=$(<~/.cf-token-glg)`로 싣는다.
- 토큰은 `glg-cloudflare` 하나로 정했고(GLG, 관리 비용) #11에 필요한 권한을 다 담았다. 권한 판정은 probe 응답(GET 통과·403·400)이 아니라 정책 원문(`cf user tokens get`)으로 한다 — 이 판정이 두 번 흔들린 경위는 #11 영수증 코멘트에 남겼다. 임시 Worker 배포 → workers.dev 응답 → 삭제를 토큰 하나로 실측했다.

### 도구

- `external-packages.sh check`가 프리릴리즈 버전(`1.0.0-beta.5`)을 `.5`로, 짧은 라벨(`cf`)을 부분일치로 읽던 것을 npm 이름 정확 매칭으로 고쳤다.

## v2026.9.28 — Oracle 9.6, 구독 레일 이관과 워크스페이스 독립

### OpenClaw 운영

- Oracle 게이트웨이를 9.5에서 **2026.9.6**으로 올렸다. 유휴 상태에서 정지·전체 cold backup을 확보하고 Doctor로 shared state v18, agent DB 7개 v23을 이관했다. 5봇 무배달 응답과 Telegram 6계정 연결을 확인했다. 롤백은 `openclaw-custom:9.5-rollback` + `~/openclaw/backups/pre-9.6-20260928T155205/live-state.tar.zst` 전체 상태가 한 짝이며, 새 DB에 구 이미지만 붙이지 않는다. 이전 9.5 컷오버 때도 8.2 상태를 cold backup과 함께 보존했고, 만료된 OpenAI OAuth는 공식 기기 인증으로 복구했다.
- gemini 방의 Copilot 403 경로를 제거하고 **Z.AI Coding Plan `zai/glm-5.3` 기본값 + SuperGrok OAuth `xai/grok-4.7` 선택지**로 바꿨다. 일반 종량제 엔드포인트로 우회하지 않고 두 모델의 격리 실응답을 확인했다. Copilot auth 프로필·agent SQLite 상태를 정지 중 백업 후 제거, 플러그인을 비활성화하고 호스트 CLI를 외부 패키지 목록에서 은퇴시켰다. 재기동 뒤 gateway healthy·6계정 `works`, GLM 텔레그램 실대화도 확인했다. GitHub 측 Copilot 앱 권한 취소는 사람 후속이다.
- `workspace-gemini`가 private 독립 리포로 이사했다. `openclaw-config` 부모의 추적 61개를 인덱스에서만 해제하고 전체 폴더를 ignore해 봇의 로컬 파일은 보존했다. main·mini·gpt 워크스페이스도 각자 독립 Git 소유권으로 정리했다.
- bbot 3시간 메멘토를 heartbeat에서 isolated cron으로 옮기고 Fable 5.1 실행 경로를 보강했다. Tailnet 브리지 네트워크를 고정해 Android 연결을 안정화했다.

### 호스트·보안

- Oracle Emacs 31.1 의존성 노출(Jinx 컴파일), Forge 15.0.8 보안 갱신, 번역 서비스 브리지와 babashka 홈 패키지를 반영했다.

## v2026.9.9 — 하트비트를 사실로 만지기, 그리고 그 방법을 스킬로

### Added

- **`openclaw` 스킬**(`.claude/skills/openclaw/`)을 만들었다. OpenClaw 런타임을 기억이 아니라 **그 버전의 사실**로 만지는 절차다 — 첫 수는 upstream 의 `openclaw docs` / `config schema`, 소스는 라이브와 같은 태그로 고정한 클론에서만 인용, dist 번들 경로는 인용 금지(해시가 버전마다 바뀐다), `config set` 은 `--merge` 가 기본이 아니다. `nixos-config` 스킬과 **일부러 분리**했다: 그쪽은 디바이스·rebuild·배포, 이쪽은 런타임 자체다. 전역이 아니라 이 리포 스코프인 이유도 적었다 — 런타임은 oracle 하나에만 있고 담당자는 이 리포의 에이전트다.
- **[docs/openclaw-reference-map.md](docs/openclaw-reference-map.md)** — 주제별 소스 좌표표(설정 스키마 루트·agents·bindings·heartbeat·cron payload·delivery·gateway·plugins/skills/memory)를 `src/…:줄` 로 정리했다. `~/repos/3rd/openclaw` 를 라이브와 같은 커밋(`v2026.8.2` = `0965053`)으로 고정하고 작성했다. 미확인 항목은 미확인이라고 적혀 있다. **문서는 저절로 안 읽히므로** `AGENTS.md` 와 `nixos-config` 스킬에 라우팅 줄을 함께 넣었다.
- **`dm` 스킬**(agent-config) — 세션을 아무도 안 보고 있을 때 에이전트가 GLG 에게 텔레그램으로 한 통 보내는 경로. 양식은 `DM <기기> <리포> <하네스/모델>` + 본문. 유휴 봇의 Bot API 에 직접 POST 라 **게이트웨이가 죽어도 나가고**, 어느 봇 세션에도 쌓이지 않는다.

### Changed

- **bbot 하트비트를 `30m` → `3h`** 로 늘렸다(하루 48턴 → 8턴). cadence 는 config 에서만 바뀐다 — `cron list` 의 `heartbeat-bbot` 은 그 투영이라 `cron edit` 으로 박은 값은 다음 reconcile 에서 되돌아간다. restart 는 불필요하고(hot reload), `anchorMs` 는 `sha256(seed:agentId) % intervalMs` 라 interval 이 위상 입력이므로 위상이 옮겨간다.
- **하트비트 배달 계정을 `accountId: "bbot"` 으로 고정**했다. 그전에는 `agent:bbot:main` 세션에 채널이 없어 채널 기본 계정으로 떨어져 **B 의 하트비트가 main 봇 방으로 갔다**. 14:41 비트 실측: `[heartbeat] using explicit accountId` → `outbound send ok accountId=bbot messageId=2775`.
- 소스 클론 `~/repos/3rd/openclaw` 를 5월 HEAD(+5월부터 멈춘 rebase)에서 **라이브와 같은 `v2026.8.2`** 로 맞췄다. 낡은 클론을 읽고 라이브 배선을 판정하는 사고가 실제로 났었다.

### Fixed

- **문서가 실은 지뢰를 제거했다.** 하트비트 주기 변경 예시가 `--merge` 없이 객체를 통째로 `config set` 하는 형태여서, 그대로 실행하면 `accountId` 가 조용히 사라져 방금 고친 것을 되돌린다. 교차검수(`openai-codex/gpt-5.6-terra`)가 잡았다.
- 자동화 SSOT 의 낡은 서술 정정: 모델명 `claude-fable-5` → `claude-fable-5-1`, 기준 시각 8.1 → 8.2, `agents.list` → `agents.entries`, 그리고 **"매번 sentinel 만 반환한다"** 는 이제 거짓이다(scratch 로 판단 순서를 주자 같은 하트비트가 도구를 쓰고 커밋을 떨어뜨렸다).
- `docs/openclaw-gotchas.md` 의 "config-only 변경이면 compose restart 로 충분" 을 정밀화했다. `heartbeat.every` 는 restart 없이 붙는다(실측). 등록 자체가 바뀌는 경우까지 hot reload 가 덮는지는 **재보지 않았다**고 적었다.

### 문서화한 배관 (그동안 코드로만 있던 것)

- 하트비트 배달은 cron 잡의 `delivery` 와 **무관한 러너 자체 경로**다 — 잡이 `deliveryStatus: not-requested` 인데도 배달된다.
- `heartbeat.target` 이 undefined 면 owner DM. 계정 해석 순서는 `heartbeat.accountId` → (채널이 같을 때) 세션 accountId → 채널 기본 계정.
- upstream 이 **첫 배달 한 번에만** 붙이는 안내문(`agents.defaults.heartbeat.target:"none"` 을 걸라는 것)은 따르면 안 된다 — defaults 에 걸면 유일하게 살아 있는 배달까지 죽는다.
- 깨움 문장의 계약면은 `HEARTBEAT.md` 가 아니라 **cron scratch** 다. 손을 썼는지의 지표는 트랜스크립트가 아니라 **비트 시각 안의 커밋**이다(이 런타임의 전사는 tool 이벤트를 안 남긴다).

### 상류 후보 추가

- **안드로이드 앱이 heartbeat automation 의 상세를 못 연다.** `apps/android/…/CronJobDetail.kt:160` 의 payload kind 화이트리스트가 `systemEvent/agentTurn/command/script` 넷만 받고 `heartbeat` 를 빼서, 상세 파서가 null 을 돌려주고 앱이 자기 에러를 낸다. 목록 파서는 kind 를 안 걸러서 **목록엔 뜨고 상세만 깨진다**.


## v2026.9.8 — OpenClaw 안정화·관측·작업공간 경계

### Added

- **silent model demotion 감지면**을 추가했다. claude-cli 봇의 모델 거절이 다른 모델로 조용히 떨어지는 상황을 운영자가 구별할 수 있게 했고, bbot은 Fable 5.1로 승격했다.
- **Datasette를 1층 Nix 오버레이로 수용**했다. `asgi-csrf`의 multipart POST 비호환 경계는 명시하고, Forge SQLite의 읽기 전용 탐색은 선언 환경에서 가능하게 했다.
- **Oracle Emacs 31.1 client/server 스큐 검사**를 추가하고 OpenClaw 컨테이너 client를 31.1로 맞췄다. 큰 agenda 응답이 조용히 깨질 수 있는 구형 client 경로와 geworfen autoheal을 제거했다.

### Changed

- **OpenClaw 8.2를 안정화 baseline으로 고정**하고, 9.x 업그레이드는 다음 판으로 보류했다. dreaming 4월 화석과 reset/deleted 세션 아카이브를 인덱스에서 분리해 **1,715 청크(35%)**를 회수했고 6봇을 `dirty:no`로 정렬했다.
- **`~/repos/gh`·`~/repos/work`를 OpenClaw의 두 절대경로에 RW로 열었다**(GLG 승인). 가족봇과 작업공간이 실제 리포지터리를 수선·발행할 수 있게 하되, 기록된 작업공간 규율은 그대로 둔다.
- **aionsclubs의 옛 host clone 전용 bind mount를 제거**했다. B의 정본 clone은 `workspace-bbot/aionsclubs`이고, publish는 그 clone의 HEAD를 `docker-data/aions` release로 원자 전환한다.

### Fixed

- **Android Control UI의 tailnet 연결을 복구**했다. Docker network 재생성 뒤 Tailscale Serve proxy(`172.19.0.1`)를 `gateway.trustedProxies`에 좁게 추가하고, 문서의 죽은 SSH tunnel 경로를 tailnet URL로 바꿨다.
- rate-limit으로 끝난 GPT run이 세션 락을 남겨 무응답이 되던 상황을 `sessions.abort`로 복구하고, 압축이 원인이 아니라는 진단과 다음 알림 설계의 기준을 남겼다.

## v2026.9.2-emacs.1 — Emacs 31.1 베이스 이관 (thinkpad GREEN)

### Emacs 30.2 → 31.1 — unstable 오버레이 예외 세 번째

- **전 디바이스 베이스를 Emacs 31.1로 옮겼다** (`1c4ecbf`). Emacs 31이 릴리스되고 Doom 권장 버전이 31로 올라갔으며 doomemacs-config도 31 채널이다. 26.05에는 **`emacs31` attr 자체가 없다**(26.05 attrNames는 `emacs30*`뿐, `emacs`/`emacs-gtk`/`emacs-nox` 전부 30.2) — 그래서 tdlib/zmx에 이어 오버레이 예외 셋째로 unstable에서 끌어온다. 현재 lock된 `nixpkgs-unstable`(`ac6b216`)이 이미 31.1을 갖고 있어 **flake update 없이** 잡혔고, cache.nixos.org에 x86 `emacs31-gtk3`/`emacs31-nox`·aarch64 `emacs31-nox`가 전부 있어(narinfo 200) 로컬 빌드가 0이다.
- **바꾼 이름은 둘뿐 — 폭발 반경을 그렇게 좁혔다.** `emacs-gtk = unstable.emacs31-gtk3`, `emacs-nox = unstable.emacs31-nox`. `pkgs.emacs`는 일부러 두었다: `pkgs.mu`의 빌드 입력이라 전역 override하면 mu가 로컬 재빌드된다. elisp 세트도 26.05를 그대로 쓴다(HM이 `pkgs.emacsPackagesFor`를 부르므로 자동) — unstable epkgs를 끌어오면 mu4e가 1.14.3이 되어 26.05 `mu`(1.12.13)와 어긋난다. **그 조합이 실제로 빌드되는 것을 먼저 확인하고 골랐다**: `emacs-gtk3-with-packages-31.1` → `GNU Emacs 31.1`, `locate-library`로 vterm(`vterm-module.so` 컴파일 성공)·mu4e 1.12.13 로드 확인.
- **thinkpad switch GREEN.** dry-run 실측 — 받아온 경로는 `emacs-nox-31.1` **하나**(99 MiB), 나머지 44개는 전부 system/HM glue, **mu 재빌드 없음, 연쇄 없음**. 전환 후: `/run/current-system/sw/bin/emacs` → `emacs-nox-31.1`, `/etc/profiles/per-user/junghan/bin/emacs` → `emacs-gtk3-with-packages-31.1`, `emacs --version` → `GNU Emacs 31.1`. oracle/nuc/laptop은 각자 rebuild할 때 따라온다([NEXT.md](NEXT.md)).
- **곁다리로 세 번째 emacs 클로저(1.0 GiB)를 없앴다.** i3 scratchpad(`i3.nix:488`)가 emacsclient 하나 때문에 `pkgs.emacs`를 통째로 붙들고 있었다 — 같은 파일 501행은 이미 `programs.emacs.finalPackage`를 쓰고 있었으니 488만 어긋나 있었다. `ps`로 실물 확인 후 정정.
- **안 쓰는 것 주석 처리 — 지우지 않고 되살릴 조건과 함께 남겼다.** `epkgs.vterm`/`epkgs.mu4e`와 메일 도구(`mu`/`isync`/`offlineimap`). doom 쪽에서 이미 꺼져 있어(`doomemacs-config/init.el:136` `;; vterm`, `:208` ":email 비활성", `:210` `;; (mu4e ...)`) nix가 **아무도 `require`하지 않는 것을 실어 나르고 있었다.**

### 전환 직후 걸린 것 — nix가 아니라 Emacs 31의 새 검사였다

- `ep`(pi 데몬 TTY 클라이언트)가 `Face inheritance results in inheritance cycle: gnus-group-news-low`로 죽었다. **Emacs 31이 face 상속 순환 검사를 새로 넣었다** — `strings emacs-31.1`엔 그 문자열이 있고 `emacs-30.2`엔 없다. 최소 재현으로 30.2는 `bold`를 반환하고 31.1은 에러를 던지는 것까지 대조했다.
- 순환은 doom-themes가 `gnus-group-news-low-empty`를 `gnus-group-news-low`에 상속시킨 데서 났다. 후자의 spec이 display-conditional이라 프레임 생성 중 어떤 clause에도 안 맞으면 Gnus 자체 defface(`:inherit gnus-group-news-low-empty`)로 폴백해 고리가 닫힌다. 격리 재현: `emacs-31.1 -Q --batch` + `(require 'gnus)` + `(load-theme 'doom-one t)` → 같은 에러. 살아 있던 pi 데몬의 `custom-enabled-themes`가 `nil`이었던 것(테마 로드 자체가 중단)이 그 증거다.
- **upstream doom-themes가 `d114523`(2026-08-21)로 이미 고쳐둔 버그였다.** 우리 포크 `ko` 브랜치는 당일 upstream 머지로 정렬됐고, 문제는 doom이 실제로 로드하는 **straight 체크아웃**(`~/doomemacs/.local/straight/repos/doom-themes`, 3월 `b48cc73`)이 별개 클론이라 뒤처져 있었던 것. fast-forward + `doom sync`로 해소. 교훈은 [NEXT.md](NEXT.md)에 남겼다 — 리포를 고쳐놨는데 증상이 그대로면 straight 체크아웃부터 본다.

### 문서

- ROADMAP 운영 결정 이력에 전환 서사를 박고, NEXT에는 남은 것만 남겼다 (`929bb10`). 곁가지로 "오버레이 제거로 input = nixpkgs/disko/home-manager만"이라는 **현재 위치 서술이 화석**이 돼 있어(zmx 복귀 시점에 이미 틀렸다) 실제 예외 셋(tdlib/zmx/emacs)으로 정정했다.
- **heartbeat.target을 배달처 스위치로 못 박았다** (`429ee23`). `agents.defaults.heartbeat.target: none`을 억제책 후보로 올렸다가 GLG 확인으로 **bbot을 죽이는 설정**임이 드러났다 — bbot 배달은 라이브 기능이고 나머지 4봇의 침묵은 고장이 아니라 검수 목적의 의도적 off다. 억제가 필요하면 defaults가 아니라 봇별 `agents.entries.<id>.heartbeat.target`으로 건다. 번들 해시는 빌드마다 바뀌므로 파일명이 아니라 심볼로 찾으라는 것도 함께.

## v2026.9.2 — OpenClaw 8.2 한 줄 컷오버 + 부팅 레이스·SIGTERM 감사 마감

### OpenClaw 2026.8.2 — 이번엔 진짜 `FROM` 한 줄이었다 (15초)

- **`2026.8.1` → `2026.8.2` (0965053) 라이브 bump** (`c12219c`). 정지 → 기동 **15초**, 총 다운타임 약 2분(대부분 이미지 빌드). 직전 릴리즈의 8.1 컷오버가 39분이었던 것과 정반대다.
- **그 차이를 가른 건 릴리즈 노트가 아니라 이미지 안의 세 상수다.** 8.1 노트도 읽을 땐 "핀 교체 + recreate"로 보였고 그래서 부팅이 거부됐다. 8.2 노트의 `breaking` 0건 역시 그 자체로는 근거가 못 된다. 그래서 **올리기 전에** 새 이미지를 받아 라이브 컨테이너와 대조했다(컨테이너 미접촉, 3분): ① state 마이그레이션 ID 목록 **15개 완전 동일**(최대 `conversation-binding-targets-v15`) ② `OPENCLAW_AGENT_SCHEMA_VERSION` **19=19**, `targetVersion` 19(+16 레거시 수리) 동일 ③ `npm` **12.0.2 동일**(⇒ claude-code `allowScripts` 3단 처방 그대로 유효). 여기에 **라이브 `openclaw.json`을 8.2 이미지로 격리 파싱**(격리 HOME + `--network none`)해 `Config valid` · retired key 0을 확인했다. ⇒ 8.1을 39분으로 만든 3대 요인(state 스키마 거부 · agent DB v1→v19 · retired config 키)이 **전부 부재**임을 올리기 전에 확정. 예측대로 **부팅 로그 마이그레이션/repair/error 0줄, config 편집 0건.**
- **판정 절차를 [docs/openclaw-gotchas.md](docs/openclaw-gotchas.md)에 새 항목으로 박았다** — *"bump가 '한 줄'인지 '마이그레이션'인지는 릴리즈 노트로 판정하지 마라 — 이미지를 열어라"*. 추출 명령이 재현 가능한 형태로 들어 있고, **초록을 의심하는 단계**까지 포함한다: config 격리 파싱 1차 시도는 `OPENCLAW_CONFIG` env로 경로를 주려다 모든 키가 `unset`으로 나왔다(CLI는 `$HOME/.openclaw/openclaw.json`만 본다). 그대로 믿었으면 **아무 파일도 안 읽고** "우리 config는 안전하다"를 선언할 뻔했다.
- **8.2는 upstream이 우리 8.1 상처 둘을 이름 붙여 고친 릴리즈다** — doctor가 자기 DB 리스를 놓지 않아 재시작이 막히던 것(#134429), agent DB maintenance가 owner와 조율되지 않던 것(#133563). 직전 릴리즈 표의 "리스를 잃고 나머지 DB를 skip" 이 그것이다. **다만 이번 bump는 마이그레이션이 0이라 그 코드 경로를 지나지 않으므로 검증은 다음 메이저 hop으로 이월한다.**
- **안 고쳐진 것**: cron 경로가 `agentRuntime` 오버라이드를 잃고 disabled `codex`로 낙하하는 8.1 회귀(노트 전문 grep에서 `agentRuntime` 0건 · `model polic` 0건). **`--model` 명시 우회는 계속 필요하다.** 9/2 08:00 가족 cron이 `provider: "claude-cli"` · `model: "claude-sonnet-5"` · `delivered: true`로 **우회를 직접 실증**했다(그 전날은 형제 잡을 통한 간접 실증뿐이었다).
- **규모 대조(방증)**: 7.1-2→8.1 = 27일 · 19,750커밋 · Changes 149/Fixes 349 · breaking 2 / 8.1→8.2 = 1.5일 · 794커밋 · Changes 12/Fixes 92 · breaking 0. **Fixes:Changes 비가 2.3:1 → 7.7:1** 로 뒤집힌 게 기능 릴리즈와 수정 릴리즈를 가르는 지표다. 단 판정은 위 세 상수가 한다.
- **검수 전항목 통과**: claude 바이너리 215,014,736 B(8.1의 500B shim 함정 없음) · 6봇 model prefix · **6봇 정체성 스모크 6/6**(각자 올바른 모델을 자기 입으로 보고) · catch-all 1번 `openai/gpt-5.6-terra` · `agentRuntime` 오버라이드 보존 · `fallbacks: []` · telegram 6/6 · cron 10건 생존 · memory 6봇 전부 4096d. 검수 중 mini(30/33)·bbot 인덱스 `Dirty: yes`를 정비해 **6봇 전부 `Dirty: no`** 로 맞췄고, 정비 후 웜 재시험에서 gemini가 "8.1 컷오버"를 기억에서 정확히 인출했다. 사전 검토·실행 전문은 [issue #8](https://github.com/junghan0611/nixos-config/issues/8).
- 롤백면: 이미지 `openclaw-custom:8.1-rollback`(`ed2a67c2f90b`) 하나. 8.2가 state를 안 건드렸으므로 복원이 필요 없다.

### 8.1 회귀 대응 — 관측면부터 만들었다

- **`scripts/turnwatch.sh` + `run.sh w)`** (`6ddc428`). 자율 트리거 인벤토리 · 잡별 모델/상태 · 턴 원장 · 최근 턴 · cron receipt · 실패 목록 · **아직 안 끝난 턴**을 한 화면에 세운다. "사람 없이 무엇이 도는가"를 매번 다시 조사하지 않기 위한 자리이고, 이번 8.2 컷오버에서 **"진행 중인 턴 없음"을 판정한 근거**가 바로 §7이었다.
- **8.1 runtime-override 회귀 기록 + 자동화 SSOT** (`e7567b2`). `agents.defaults.models["openai/*"].agentRuntime = "openclaw"` 오버라이드를 **cron 경로가 잃고** disabled `codex`로 떨어진다(일반 세션 경로는 멀쩡). 가족 아침 알림 2건이 조용히 실패했고, 로그가 telegram poll diag로 100% 덮여 있어 아무도 몰랐다. 봇별 크론/heartbeat 현황은 [docs/openclaw-automations.md](docs/openclaw-automations.md)가 SSOT.
- **main `typingMode=never`** (`5d16ea7`). 8.1이 heartbeat에 typing을 새로 붙여 **턴이 없어도 owner DM에 typing이 뜬다**(`target ?? "owner"`). 원인 판정과 별개로 사용자 가시 신호부터 억제했다. 진단이 두 번 빗나간 순서 자체가 교훈으로 남았다 — **관측면이 없는 증상은 코드 판독이나 한 번의 on/off로 단정하지 말고, 한 번에 한 변수만 바꿔라.**

### 부팅 레이스 ② geworfen/agenda — 8/16 예견이 그대로 터졌고, 그 자리를 닫았다

- **`emacs-socket-dir.service` 신설** (`d86d9d8`). 9/1 21:15 재부팅에서 8/16에 적어둔 예측(*"다음 재부팅에 docker가 또 이기면 재발한다"*)이 **문자 그대로 재현**됐다: docker가 먼저 떠 `/run/user/1000/emacs`를 root 소유로 만들고 → `agent-emacs`가 *"is not a safe directory"* 로 기동 실패 → geworfen healthcheck 실패 → autoheal이 geworfen을 재시작. `After=user-runtime-dir@1000` · `Before=docker.service docker.socket` · `install -d -o junghan -g users -m 0700`으로 항구 차단.
- **후보 ⓒ(systemd-tmpfiles)가 왜 못 쓰는지 근거째로 남겼다** — `/run/user/1000`은 logind가 거는 tmpfs라 tmpfiles가 먼저 만들어도 **나중에 덮인다**. `user-runtime-dir@1000` 뒤 · `docker` 앞이 유일한 창이다. 다음 사람이 같은 후보를 다시 시도하지 않도록 [NEXT.md](NEXT.md)에 근거를 박았다.

### uid 전체 SIGTERM 사건 — 못 밝혔다. 대신 다음엔 한 줄로 나오게 했다

- **`sudo audit-query {rules|status|term|kill|recent|size}` 도입** (`9a308b1`). 2026-09-01 20:42:53, **93ms 안에 uid 1000 프로세스 전체가 SIGTERM**을 맞았다(SSH 5개 · tmux 판 전부 · emacs · syncthing · `systemd --user` · 호스트 uid 1000이던 컨테이너 3개). root 컨테이너 11개는 무사 — 컨테이너 단위도 도커 단위도 아닌 **uid 단위 신호**, `kill(-1, SIGTERM)`의 서명이다. 공격도 OOM도 아니었다.
- **발신자를 못 밝혔다** — auditd가 꺼져 있었기 때문이다. 그래서 범인 추적 대신 **관측면을 세웠다**: 이제 발신 pid·ppid·comm·exe·uid·auid·세션까지 나오고, 실패한 kill도 `exit=ESRCH`로 남는다. 정상 상태 잡음 실측 2분에 1건, 로그 64MiB 상한. **재발하면 `sudo audit-query term` 한 줄.**
- **journald 1G 상한 선언** (`deb63b6`). `diskclean.sh`의 200M vacuum은 `sudo journalctl`이 NOPASSWD가 아니라 매번 건너뛰고 있었다 — 그게 실제로 200M였다면 이번 사후 분석 자체가 불가능했다. 선언적 상한이 그 역할을 대신한다.

### 그 밖

- **`acp-zombie-reaper` 은퇴** (`e283d92`). 4월 acpx 시절 손으로 설치한 청소기가, 보호 대상이 6월에 사라진 뒤에도 **4개월 더 돌면서 남의 agent 세션을 15분마다 저격**하고 있었다. 함정의 정체는 **argv 부분문자열은 술어가 될 수 없다**는 것 — `ps` 한 줄 전체에 `claude-agent-acp`가 있으면 900초 넘은 것을 SIGTERM했고, 그 문자열은 **프롬프트 텍스트에도 들어간다.**
- **8.1 디스크 회수 절차를 기억으로 실행해도 안전하게 고쳤다** (`c530c24`). `upgrade-lab`을 통째로 지우면 lab 단계 **유일본 26M**이 같이 날아간다 — "먼저 구하고, 그다음 지운다" 순서와, 태그만 다른 같은 이미지 두 쌍(`8.1-candidate3` = 라이브 `latest`)을 명시했다.

## v2026.8.31 — OpenClaw 8.1 오프라인 컷오버 + aionsclubs 공개면

### OpenClaw 2026.8.1 — 버전 bump가 아니라 순서 있는 마이그레이션이었다

- **7.1-2 → `2026.8.1` (ea80657) 라이브 컷오버** (`cfeb9a5`). 게이트웨이를 정지하고 **오프라인으로** 옮겼다 — 다운타임 **20:36:40 → 21:15:54 KST**(약 39분, 재작업 포함). **`Dockerfile` `FROM` 한 줄 + `--force-recreate`로는 부팅이 거부된다**(19:14 실측: `Invalid config` 7키 + `OpenClawStateDatabaseSchemaMigrationRequiredError`) — 8.1은 **옛 state를 거부**한다. 순서가 강제된다: ① 게이트웨이 정지 후 `doctor --fix` **직렬 재시도**로 agent DB 7개를 v19까지(`core:agent-database-maintenance/global` 리스를 도중에 잃어 나머지를 건너뛴다 — lab·라이브 양쪽 재현) → ② 그제야 startup config repair가 커밋된다(repair는 state migration이 clean하게 끝난 뒤에만 커밋한다) → ③ 세션 스토어는 `--fix`가 아니라 `doctor --session-sqlite {dry-run,import,validate}`라는 **별도 경로**.
- **어려웠던 이유는 실패가 전부 `healthy`로 보였기 때문이다 — 조용한 실패 11겹.** 컨테이너 `healthy` + 텔레그램 6/6 `works`가 찍히는 동안 봇은 답을 못 하거나(7·10·11), 정체성 없이 답하거나(8), 텔레그램 계정에 소유자가 없었다(9). **그래서 검수를 3층으로 못박았다**: 컨테이너 `healthy`(아무것도 보장하지 않는다) → `channels status --probe`("붙었다" ≠ "답한다") → **6봇 격리 프로브**(이걸 안 하면 8·9·10·11을 전부 놓친다). 11겹 표와 재현 절차는 [docs/openclaw-gotchas.md](docs/openclaw-gotchas.md), 서사는 [ROADMAP.md](ROADMAP.md), 삽질 전문은 [issue #7](https://github.com/junghan0611/nixos-config/issues/7).
- **격리 lab은 절반만 준다.** 사전 lab 2개로 1~5번을 미리 잡았으나 6·7(cold archive에 `credentials/`·`exec-approvals.json` 미포함)과 8·9·10·11은 못 잡았다 — lab이 `--network none`이라 **실제 턴을 한 번도 안 돌렸기 때문이다.** 나머지 절반은 라이브 턴에서만 나온다.
- **사람이 정한 config 편집 6건** (자동 수선 대상이 아니다 — 전부 정책 결정. 개수는 백업 config ↔ 라이브 config 대조 실측): `agents.ownership="explicit"`(8.1 스키마가 에이전트 2개↑ + default 마커 0을 거부, `zod-schema.agents.ts:79-85`) · `bindings`에 `telegram:default → main`(위 결정의 직접 귀결 — 7.1은 암묵적 기본 에이전트가 받아줬다) · `plugins.allow`에서 은퇴한 `phone-control` 제거 · `skills.workshop` 3키 명시(`autonomous.mode:"off"` / `approvalPolicy:"pending"` / `allowSymlinkTargetWrites:false`) · 6봇 `workspace` 명시 · `openai/gpt-5.6-{terra,sol,luna}`의 `agentRuntime` 명시. 나머지 **17건 semantic 변환은 startup repair가 결정적으로 수행**했다(`agents.list`→`agents.entries`, `agents.defaults.memorySearch`→`memory.search`, `tools.exec.security/ask`→`tools.exec.mode`, legacy 모델맵→`modelPolicy.allow`). **lab config를 통째로 복사하지 않았다** — doctor가 model auth/wizard 경로까지 건드리기 때문.
- **catch-all 규율이 사는 자리가 이사했다.** legacy 모델맵이 `modelPolicy.allow`로 복사되며 **순서가 보존**됐고 1번은 `openai/gpt-5.6-terra` 그대로다. 이제 규율은 `agents.defaults.models`의 **키 순서**가 아니라 **`agents.defaults.modelPolicy.allow`의 배열 순서**다. ORACLE.md의 옛 문구는 이 자리에서 무효.
- **`skills.workshop`을 명시적 `off`로 박고 받았다.** 8.1은 미설정 기본값을 자동 적용 쪽으로 뒤집는데(#115576), 릴리즈 노트가 보호한다는 것도 *"explicit off or propose"*이지 **미설정이 아니다** — 우리에겐 `off`라는 명시 자체가 없었다. 근거: `workspace-skill-write.ts:420-440`이 `allowSymlinkTargetWrites=false`면 심링크 타깃 쓰기를 throw하지만 **auto create는 로컬 real dir에 가능하고 `run.sh k)`가 그걸 지운다** — 우리 스킬 트리는 agent-config SSOT로의 심볼릭이라 자율 쓰기 경로를 열어둘 수 없다.
- **2026-08-07 codex 결정이 미완이었음이 드러나 완결됐다.** 그때 `plugins.entries.codex.enabled=false`로 껐지만 `openai/gpt-5.6-*` 세 모델은 `{}`인 채라 **여전히 Codex 런타임으로 해상**되고 있었다. 7.1은 doctor 경고 7건으로 봐줬고 우리는 그걸 소음으로 취급했다 — **8.1은 fail-closed 한다.** 세 모델에 `agentRuntime:{id:"openclaw"}`를 명시해 결정을 완성했다. doctor 경고 **7 → 0**. ⚠️ 고친 뒤 프로브가 `⚠️ API rate limit reached` / `rawError=Codex error: The usage limit has been reached`로 떨어지면 그건 **성공 신호다**(런타임이 OpenAI에 도달했고 벽은 구독 쿼터) — 수정 전 문자열 `runtime "codex" is unavailable`과 반드시 구분할 것.
- **검수 결과**: 컨테이너 `healthy`·restart 0, boot WARN 0, 채널 **6/6 `works`**, 6봇 모델 prefix·워크스페이스·라우팅 불변, catch-all 1번 유지, doctor codex 경고 0. **서빙 실턴 6/6** — main(opus-5)·glg(sonnet-5)·mini(sonnet-5)·bbot(fable-5)·gemini(`github-copilot/gemini-3.7-flash`) 5봇은 컷오버 직후 **격리 프로브**로 정체성·모델 정확 확인. **gpt는 22:12 KST 쿼터 리셋 뒤 GLG가 6봇 전수 실대화로 확인**했다 — 컷오버 시점의 `rate limit` 응답이 결함이 아니라 구독 쿼터 벽이었다는 판정이 그대로 맞았다. 두 receipt의 성격이 다르다: 5봇은 격리 프로브, gpt는 운영자 실대화다.
- **세션·트랜스크립트 손실 0.** `doctor --session-sqlite import` = 42 → 42 entries·0 issues. 미참조 `.jsonl`은 **삭제가 아니라 아카이브**(`config/agents/<id>/session-sqlite-import-archive/*.imported-<ts>`). 부수 효과로 DB compact 약 870MB 회수. 오래 남아 있던 **orphan transcript 104건이 이 과정에서 해소**됐고, 옛 전제 *"`--fix`는 gemini를 깨므로 못 쓴다"*도 이번 실행에서 드리프트 0으로 반증됐다.
- **롤백면은 백업 2종이 합쳐져야 온전하다** — 컷오버 백업 `backups/pre-8.1-cutover-20260831T203708/`(1.8G, 마이그레이션 대상 + gate 증거 + `ROLLBACK.sh`)에는 **`.jsonl` 트랜스크립트가 0개**다. 트랜스크립트는 `backups/pre-8.1-20260831T190622/config-state-cold.tar.zst`(837M) 쪽에 있다. 이미지 태그 `openclaw-custom:7.1-rollback`. **마이그레이션된 state로는 롤백하지 않는다 — cold 백업이 롤백 원본이다.**
- **릴리즈 교차검토가 문서 네 곳의 드리프트를 잡았다** (`3be5e83`). 원인은 하나다 — **같은 사실을 issue #7·ROADMAP·gotchas 세 곳에 손으로 옮겨 적었다.** 표가 11행으로 자란 뒤에도 두 곳이 "9겹"이라 불렀고(그중 하나는 존재하지 않는 이름의 표를 가리키는 자기참조였다), gotchas 소제목이 10·11번을 한 겹으로 세면서 **8.1 그 자체인 11번을 "8.1과 무관한"으로 묶었고**, config 편집 개수가 4(ROADMAP) / 5(issue)로 갈렸고, `bin/claude.exe` 바이트가 두 값이었다. 넷 다 receipt로 닫았다 — 편집 개수는 백업 config 대조로 **6**, 바이트는 `openclaw-custom:7.1-rollback` 이미지에서 `stat`로 **285457336**. **개수를 산문에서 빼는 건 싼 수선이고, receipt에서 뽑는 게 진짜 수선이다.**

#### 폐기된 반사신경 3건 — 옛 규칙을 그대로 따르면 사고가 난다

1. ~~업그레이드 = `Dockerfile` `FROM` 한 줄~~ → **패치/마이너 hop인지 메이저 hop인지 먼저 판정한다.** 8.1은 한 달치 메이저 + breaking 2건이었고, 그 사이 stable이 없었다(6.34는 백포트).
2. ~~`doctor --fix` 금지~~ → **8.1에선 필수 절차다.** 금지 사유였던 gemini `google/` 재작성은 2026-08-27 Copilot 이관으로 **이미 대상이 소멸**했고, 이번 실행에서 드리프트 0을 확인했다.
3. ~~gemini는 DOWN 유지~~ → **화석이다.** `github-copilot/gemini-3.7-flash`로 살아 있다.

### Added

- **`aionsclubs.org` 격리 클럽하우스 스택** (`97c1360`) — 로컬 관리 터널 `aions` + 전용 docker 네트워크, **호스트 포트 publish 0**. web root는 `/srv/aions/current`(부모 bind `docker-data/aions`), 자격증명은 리포 밖. 이어서 **creator-mode publish**(`86d5152`) — 리포 HEAD를 `docker-data` releases로 스냅샷하고 `current`를 원자적으로 재지향, 게이트는 시크릿 유사 경로에만 거는 soft gate(홈페이지 작업은 열어둔다). `deploy.sh`는 리포 publish 스크립트에 위임(`8e900bb`). **`www` 는 ingress에서 뺐다**(`c2292d8`) — 엣지 Single Redirect가 301로 apex에 보내고 **Redirect Rule이 오리진보다 먼저 평가**되므로 404가 아니다(확인: www → 301, apex → 200). remark42에 aionsclubs 댓글 사이트 추가(`8adcfc8`), `cloudflared` 유틸리티 패키지 추가(`121e923`).
- **heartbeat per-agent 블록 함정 박제** (`ebbe31e`) — 한 봇 주기만 바꾸려 `agents.list[]`에 `heartbeat` 블록을 하나 넣으면 `isHeartbeatEnabledForAgent()`가 **명시 목록 모드로 뒤집혀** 블록 없는 봇이 **에러도 경고도 없이 전부 멈춘다**. `defaults.heartbeat`는 아무도 명시하지 않았을 때만 도는 폴백이다. 2026-08-12 적용: main/glg/gpt/mini 1h, bbot 30m, gemini는 블록 미부여로 OFF.
- **컨테이너 안전레일을 시스템 gitconfig에 배선** (`308f397`, `78fbade`) — 봇 컨테이너에는 `~/.gitconfig`도 `/etc/gitconfig`도 **없었다**. 결과가 두 갈래로 갈렸다: plain `git push`는 credential helper가 없어 exit 128로 **시끄럽게** 막히고, global `core.hooksPath`가 없어 봇 커밋이 신원/secret 스캔을 **조용히** 건너뛰었다. 한쪽만 고치면 열어놓고 지키지 않는 상태가 된다. ⚠️ bind source 파일이 없으면 docker가 그 자리에 **빈 디렉터리**를 만들어 `/etc/gitconfig`가 디렉터리가 되고 컨테이너 git이 통째로 깨진다 — compose 마운트 줄만 옮기고 파일을 빼먹지 말 것.
- 패키지: `lean4`·`ledger`(`d32bfe4`), `appimage-run` + GUI AppImage 샌드박스 주석(`de54a05`).

### Changed

- **gemini 서빙 레일 — 2026-08-16 "github-copilot 전면 제거"는 2026-08-27에 뒤집혔다. 현재 사실은 8/27이다.**
  - **8/16 제거** (`20d03a7`, GLG "이제 안 쓴다"): 네 층을 걷어냈다 — 라이브 config 3곳(`auth.profiles."github-copilot:github"` / `plugins.entries.github-copilot` / `plugins.allow` 14→13) → **auth sqlite 3곳**(`auth_profile_store.primary.profiles` / `auth_profile_state.primary.lastGood` / `usageStats`) → 호스트 `~/.copilot/`. 백업 `openclaw.json.bak-copilot-purge-20260816T102602` + `backups/openclaw-agent.sqlite.bak-copilot-purge-20260816T102602`. **함정 박제: `config unset`은 자격증명을 안 지운다** — `auth.profiles`는 *선언*일 뿐이고 토큰 실물은 `openclaw-agent.sqlite`에 있어 unset + restart 뒤에도 `models status`가 토큰을 그대로 뿜었다. CLI에 프로필 삭제 명령이 없어 sqlite를 직접 손봐야 완결된다 — **copilot만의 얘기가 아니라 모든 provider 은퇴에 해당한다.**
  - **8/19 재도입** (`a8d5655`): `@github/copilot` CLI를 pnpm SSOT(`scripts/external-packages.sh`)에 되돌림.
  - **8/27 복귀** (`9665500`): **gemini 챗봇의 서빙 레일로 Copilot을 되돌렸다** — `github-copilot/gemini-3.7-flash`, 플러그인 재활성 + `plugins.allow` 14개 + **새 device-code 로그인**(옛 토큰 재사용 금지). Google Gemini 구독·gemini-cli·agy는 쫓지 않는다(GLG 결정). 8/16 상태를 baseline으로 읽으면 틀린다. 남은 부채는 **8/16에 샌 옛 토큰의 revoke**뿐 — 새 로그인 토큰과 별개다([NEXT.md](NEXT.md)).
  - 이력 문서(CHANGELOG / `docker/openclaw/Dockerfile` 주석 / `openclaw.json.reference` 스냅샷 / `docker/openclaw/README.md` 날짜 라벨)는 **지우지 않았다** — 지우면 gemini의 경로 이동사가 통째로 사라진다. AGENTS.md 세 문서 분업 원칙 그대로.
- **`workspace-glg` 서사 git 졸업** (`9665500`, 체크리스트 `fcc2606`) — 집사봇 workspace가 `junghan0611/workspace-glg`(private)로 독립. bbot(2026-08-27)에 이은 두 번째. **호스트가 레일만 깔고**(private 리포·origin·훅 loose·부모 gitignore) **봇이 커밋·푸시를 소유**한다. 폴더명 = 리포명. 권한 확대가 아니다 — public 리포 생성·훅 끄기·다른 봇 workspace 수정은 그대로 막혀 있다. 남은 후보는 `workspace/`·`workspace-gpt/`·`workspace-gemini/`·`workspace-mini/`.
- **봇 스킬 배포를 rsync 복사 → agent-config SSOT 절대 심볼릭으로 전환** (`4904439`) — `run.sh k)` 개편, `~/.claude/skills` overlay footgun 문서화, gog 바이너리 SSOT를 스킬 트리 **밖**(`openclaw-config/bin`)으로 이동.
- **whole-org rw 마운트 미러 + ORACLE.md 갱신** (`6ab049d`). `docker/openclaw/README.md`는 **2026-04-22 화석**으로 표기(`85ab35e`) — 라이브 운영 정본은 ORACLE.md다.
- **compose를 라이브 openclaw-config와 정합** (`271f678`) — mount fence(gh ro / aionsclubs rw / `docker-data/aions`)와 gog env 복원. 백업 재배포가 creator-mode 배선을 지우지 못하게 하는 것이 목적.
- **zmx 재도입** (`965583b`) — 26.05 이관 때 제외했던 사유 *"zig15 ↔ 26.05 zig16 충돌"*은 **실측 결과 기우였다**(zmx flake는 zig2nix로 자기 zig 툴체인을 격리해 시스템 zig와 무관). 26.05에는 zmx 0.7.0이 미등록이라 `nixpkgs-unstable` 예외로 되돌렸고, 이번엔 upstream flake의 Zig 0.15 빌드가 아니라 **cache.nixos.org 바이너리**를 쓴다. unstable 예외는 이제 **tdlib + zmx 둘**이며 26.05가 따라잡으면 오버레이와 input을 함께 지운다. (자립성 계약 — entwurf 설치면이 zmx를 스스로 확보하는가 — 은 [entwurf #47](https://github.com/junghan0611/entwurf/issues/47)에 그대로 남는다. 이제 PATH에 있으므로 그쪽에서 "우연히 만족"을 경계할 것.)
- **tmux 상태바를 두 줄로 쪼갰다** (`49de039`) — 한 줄이던 시절엔 디바이스 배지·세션명·시계가 폭을 먼저 먹어 창 목록이 **조각으로** 렌더됐다. `status-format[0]/[1]`로 창 목록을 자기 전폭 줄에 두고, 현재 창은 `#I`를 앞에 세워 배경을 반전한다(뒤따르던 `*` 플래그 하나로만 구분되던 것). 현재 창의 `*`는 떼고 `Z`는 남긴다 — zoom된 pane을 잃어버린 것으로 오해하지 않도록. `status-bg`/`status-fg`는 문서화된 `status-style`로 접었다.

### Fixed

- **claude-cli 4봇이 매 턴 1.1초에 죽던 침묵 회귀 — 8.1이 아니라 base 이미지의 npm이 범인이었다** (`cfeb9a5`). npm **11.13.0 → 12.0.2**가 install script를 `allowScripts`로 **기본 차단**한다 → `@anthropic-ai/claude-code` postinstall 미실행 → `bin/claude.exe`가 **500 B 에러 shim**으로 남고(7.1 base에서는 `285457336 B`) 진짜 213MB 네이티브는 `node_modules/@anthropic-ai/claude-code-linux-arm64/claude`에 방치된다. **빌드는 성공했다** — 로그에 남은 건 error가 아니라 `npm warn install-scripts` 한 줄뿐이고, 부팅도 채널 프로브도 전부 통과한다. Dockerfile 3단으로 고정: ① `--allow-scripts=@anthropic-ai/claude-code` ② `node install.cjs` 명시 실행(멱등) ③ **`claude --version` 빌드 게이트**. **③이 본체다** — 없으면 같은 회귀가 다음 bump에서 또 조용히 지나간다.
- **caddy 443 — tailscale이 먼저 선점하면 `junghanacs.com` 서브도메인이 통째로 죽는다** (`c11b1db`). 커널 `7.1.2 → 7.1.4` 재부팅에서 tailscaled가 docker보다 먼저 올라와 tailnet IP `100.67.72.1:443`을 잡았고, 리눅스는 `0.0.0.0:443`과 특정IP `:443`을 공존시키지 않으므로 caddy가 `exit 128 / address already in use`로 죽었다 — **5시간 무응답**. 지난 부팅(7/2)엔 caddy가 이겼을 뿐 **설정은 내내 충돌 상태였다.** 조치: caddy 포트를 enp0s6 NIC(`10.0.0.157`)에만 묶어 tailnet 443과 공존. 공인 IPv6가 없고 A레코드만 쓰므로 외부 손실 0. ⚠️ 같은 재부팅에서 터진 **emacs 소켓 dir 레이스(geworfen/agenda)는 수동 복구만 했고 항구 차단은 미결**이며, `10.0.0.157` 하드코딩과 "tailscale serve 443을 계속 쓸 것인가"라는 근본 판단도 남아 있다 — 전부 [NEXT.md](NEXT.md).
- **thinkpad 내장 마이크가 빈 잭에 묶여 죽던 문제** (`462842b`). 원인은 [alsa-ucm-conf#785](https://github.com/alsa-project/alsa-ucm-conf/issues/785) — ALC257 + AMD ACP 조합엔 `Input Source` 셀렉터가 없어 UCM이 `HDA/HiFi-mic.conf` fallback 분기를 타고, 그 분기가 **내장** 아날로그 마이크(`HiFi__Mic2`)에 **외부** 잭 컨트롤 `Mic Jack`을 붙인다. 잭이 비면 포트가 `not available` → WirePlumber가 기본 후보에서 빼고 → **열거만 되고 캡처는 완전 무음**인 AMD ACP `Digital Microphone`(`HiFi__Mic1`)을 고른다. 실측 최대 진폭 **Mic2 `0.999969` / Mic1 `0.000000`**. 조치: 잭 바인딩만 걷어낸 UCM 트리를 만들어 pipewire/wireplumber 유닛에 `ALSA_CONFIG_UCM2`로 물렸다 — **`alsa-ucm-conf`를 overlay로 직접 패치하면 alsa-lib 체인이 딸려와 로컬 빌드가 764개**가 되므로 패키지는 건드리지 않는다(현 방식은 11개, 실제 새 빌드는 UCM 트리 하나). 검증: 임시 조치 전부 제거 후 설정만으로 Mic2가 기본 소스로 선택되고 **376832 샘플 캡처**.
- **`~/.config/mimeapps.list` 심링크 파손 — home-manager가 매 switch마다 죽고 있었다** (`1d77cb0`). Chrome 등이 기본 핸들러를 등록하며 심링크를 일반 파일로 갈아치웠고, home-manager는 그 파일을 낯선 것으로 보고 백업하려 하는데 **4월치 `.hm-backup`이 자리를 막고 있어** `home-manager-junghan.service`가 `exit 1`로 죽었다(시스템 부분만 적용되는 상태). 홈 파일 쪽이 최신이라 **그 내용을 리포 SSOT로 승격**했다 — 기본 브라우저 firefox → google-chrome, `github-handler`(github-app/ghapp/gh)·slack 스킴 핸들러, about/unknown 추가.
- **Doom Emacs를 데스크톱 엔트리에서 직접 기동** (`9852477`).
- **컨테이너 YouTube 쿠키를 rw로 + `yt-dlp>=2026.8.19` 핀** (`80202aa`) — oracle에서 EJS challenge solver를 타려면 컨테이너가 쿠키를 재작성할 수 있어야 하고 yt-dlp가 그만큼 새로워야 한다. 라이브 openclaw-config 미러.


## v2026.8.10 — 26.05.20260808 hop + 리포 자기 수선 협업

### Added
- **tailscale constrained node gateway wrapper** (`49280ba`).

### Changed
- **flake lock → nixpkgs `8b8c811`(26.05.20260808) / home-manager `d4fd246` / nixpkgs-unstable `70ce234`** (`9837ed1`). thinkpad `test` → `switch` 통과, **세대 148**, 실패 유닛 0(시스템·유저). 커널 **7.1.4 → 7.1.7** 은 부트 엔트리·`loader.conf` default가 148로 박혔으므로 다음 재부팅부터 탄다.
- **rebuild 비용 실측 — 사전 추정이 3~4배 보수적이었다.** dry-run은 `3.5 GiB 다운로드 → 10.1 GiB unpacked` + 로컬 빌드 74개였고 여기서 store 순증 15~20 GiB를 추정했으나, **실제 순증은 약 5G**(46G→41G). unpacked 대부분이 기존 store path와 겹쳐 하드링크로 흡수되고, 로컬 빌드 74개는 대부분 작은 config derivation이었다(`texlive-combined`는 실체 복사가 아니라 심볼릭 링크 farm). **다음 hop에서도 dry-run의 unpacked 수치를 순증으로 읽지 말 것.**

### 운영 결정 — 리포 자기 수선 handoff는 코드로 굳히지 않는다
- **`.diskclean-owned` 마커 제안 거절** (GLG 결정). 리포에 표식 파일을 두면 `diskclean.sh` 0단계가 그것을 발견해 지우지 않고 담당 스킬 이름만 인쇄하고 넘어가는 방식을 제안했으나, **마커 자체가 관리 대상이 된다**(리포가 늘 때마다, 스킬 이름이 바뀔 때마다 손이 간다)는 이유로 채택하지 않았다. 코드 변경 0.
- **따라서 `scripts/diskclean.sh:157-163`은 여전히 `.zig-cache`/`.direnv`를 통째로 지운다.** 담당자가 남기려고 판정한 하위 디렉토리도 함께 날아간다. **깊은 정리 전에 담당자에게 묻는 습관이 유일한 방어다** — 코드가 막아주지 않는다. §2.6의 정리 순서와 함께 기억할 자리.
- 실사례: 다른 리포의 Zig object 캐시 9.1G를 중앙에서 밀지 않고 담당자에게 넘겨 **df 실측 9.05 GiB 회수**(apparent 12,375,675,933 B와 다르다 — 하드링크/sparse). 담당자는 남길 하위 60M을 판정해 보존했다. 중앙이 밀었으면 그 60M도 잃었다.
- 그 협업에서 이 repo가 발신한 **repo-local 스킬 정본**(`<repo>/.claude/skills/<name>/SKILL.md` 실물 하나 + `<repo>/.pi/settings.json` = `{"skills":["../.claude/skills"]}`, 복제 없이 두 하네스가 같은 파일을 읽는 구조 — 2026-08-10 기준 16개 리포가 같은 문법)과 삭제 계약은 봇로그 `20260227T031800`으로 공개했다.

### Fixed
- **`boot.tmp.cleanOnBoot = true` — NEXT.md 기록이 19일간 stale이었다.** "`nix flake check`만 통과, rebuild 안 했다"고 적혀 있었으나 실제로는 **세대 143(2026-07-22)부터 적용돼 있었다**. 검증: `tmpfiles.d/00-nixos.conf`의 `D! /tmp 1777 root root`가 세대 141·142에는 없고 143~148에 있다. 항목은 NEXT.md에서 제거.

## v2026.8.7 — Control UI 공개면 + codex 런타임 이탈

### Added
- **`claw.junghanacs.com` — OpenClaw Control UI 공개면** (2026-08-06). 자물쇠를 **통합하지 않고 3겹 그대로 쌓았다**: `Internet → Caddy HTTPS → Authelia forward_auth(operator만) → gateway token → device pairing → Control UI`. 통합을 안 한 이유가 핵심이다 — `openclaw-gateway`가 `proxy` 도커 네트에 붙어 있어 **같은 네트 컨테이너는 Authelia를 건너뛰고 18789에 직결한다**(실측: caddy→gateway `/` = 200 무인증 HTML). **진짜 경계는 token+pairing이지 forward_auth가 아니다.** 게다가 이 게이트웨이는 전 봇 `exec security=full`·`sandbox=off`라 Control UI admin 세션은 사실상 **oracle 원격 셸**이다. Authelia에 `glg`(groups: `operator`) 계정 신설 + claw 규칙 3단(bypass → operator one_factor → **deny catch-all**), 적용 전 `check-policy` 4건 판정(operator=one_factor / family=deny / 포털=bypass / map 회귀 무영향). OpenClaw 쪽은 `controlUi.allowedOrigins` 갱신(화석 `openclaw.junghanacs.com` 제거) + `auth.rateLimit` 신설로 `security audit` WARN 해소. caddy 8-세트 검수 회귀 0, 브라우저 실연결(pairing 승인 → RPC 왕복)까지 확인. 설계는 gpt 봇과 4라운드 cross-review로 굳혔다.
- **tmux copy-mode Alt 레이어** — 한글 입력 상태에서도 도는 vi 이동. 이어서 Alt 층을 확장해 **Ctrl 없이 복사 한 사이클**이 닫힌다. `M-\` = 다음 분할(pane 이동)도 같은 문제의식 — 한글 입력 중 Ctrl 조합이 죽는 자리를 Alt로 우회.
- **tdlib unstable 1.8.66 오버레이** — telega.el 하한 충족.

### Changed
- **codex 런타임 의존성 제거 — 내장 `openclaw`(구 `pi`) 런타임으로 일원화** (2026-08-07, GLG 결정). `agentRuntime` 미지정이 곧 OpenClaw 자체 에이전트 루프이고, **그 루프의 옛 이름이 `pi`다**(런타임 코드에 `"pi" → "openclaw"` 별칭 1줄로 잔존). 같은 파일에 whole-agent 런타임 선택이 `@deprecated`로 박혀 있다 — 런타임은 이제 모델별 정책이다. openai가 `openai/oauth`(ChatGPT 구독)로 내장 런타임에서 그대로 서빙되므로 codex CLI를 경유할 이유가 없었다. subagents `gpt-5.4`→`gpt-5.6-terra`, active-memory recall lane `gpt-5.4-mini`→`gpt-5.6-luna`, `gpt-5.4`/`-mini` 카탈로그 삭제, `plugins.entries.codex` disable. 부수 효과로 **31.5s Codex CLI 서브프로세스 콜드스타트**가 recall lane에서 사라졌다 — 오래 남아 있던 recall 23~35s 지연의 유력 원인.
- **`thinkingDefault: "medium"` 신설** — 그동안 이 키는 **미설정**이었고 모델 카탈로그 기본값에 맡겨져 있었다. 기본을 medium으로 두고 필요할 때 올린다(GLG: 턴 속도). ⚠️ upstream 기본이 sol=`low`/terra=`medium`/luna=`medium`이라 **gpt 봇에겐 인하가 아니라 인상**이다. 세션 sticky가 이 값을 이기므로 이미 도는 세션은 안 바뀐다.
- **`subagents.maxConcurrent` 8 → 4** — 에이전트 턴 상한과 동일하게. oracle은 aarch64 VM 한 대에 6봇 + caddy + authelia + forge + HA가 얹혀 있어 8 동시는 봇 턴과 자원을 다툰다.
- **OpenClaw 7.1 → 7.1-2 correction release 적용** (2026-08-04). 다운타임 16초, 모델 드리프트 0, doctor Errors 0. 7.1 대비 실제로 바뀐 파일은 7개뿐(codex 5 + memory-core 2) — 메모리 엔진은 무변경.
- **6봇 모델 전면 정렬** (2026-08-04). main `opus-4-8` → `claude-opus-5`, `gpt-5.5`/`sonnet-4-6` 전면 제거. **config primary ↔ 라이브 DM 세션 쌍 정렬**이 핵심 관리 단위라는 규칙이 여기서 나왔다.
- **autorandr 4K** — LG 4K 사무실 프로파일 scale 0.75, 이어서 scale을 `postswitch`로 고정해 상하 겹침 제거.
- `tm`/`tml`을 `.bashrc.local`에서 repo로 회수. Nix flake inputs 갱신.

### Fixed
- **auto-fallback catch-all 연쇄 함정 차단** — `openai/gpt-5.4`는 `defaults.models` **1번 = catch-all**이었다. codex 제거로 그냥 지웠으면 1번이 gemini(403 DOWN) → `claude-fable-5`(bbot 정체성 모델)로 밀려 **2026-06-13 deepseek 사건과 같은 정체성 훼손**이 재현될 뻔했다. allowlist를 재정렬해 catch-all을 `gpt-5.6-terra`로 고정. 부수 정정: "allowlist 키 순서는 지정 불가"는 **`config set` 경로에 한정**이고, JSON 파일 직접 편집으로는 순서가 선다.
- **`models auth list`의 `expires` 오독 정정** — 거기 찍히는 건 8시간짜리 **액세스 토큰**이고 자동 회전한다. 실제 기한은 `~/.claude/.credentials.json`의 `refreshTokenExpiresAt`(2026-09-05)이며 `models auth list`는 그 값을 안 보여준다. **`expires`가 오늘/내일이어도 정상** — 매일 만료 알람으로 읽으면 있지도 않은 부채가 생긴다. 손댈 조건 3개(mtime 정체 / 리프레시 임박 / 실제 서빙 실패)를 판정 규칙으로 명시.
- **`-2` Control UI 업데이트 알림은 상시 오탐** (2026-08-06 확정). correction release가 `package.json` version 문자열을 안 올려서, UI가 릴리즈 태그(`v2026.7.1-2`)와 실행 중 버전 문자열(`2026.7.1`)을 비교하면 영원히 어긋난다. diff_ids 대조로 라이브가 `-2`임을 확정 — 이 알림은 계속 뜨고, 무시한다.
- **active-memory `agents` 문서 드리프트 정정** — 문서는 오래 `["main","gpt"]` 2개로 적혀 있었으나 라이브는 `["main"]` 단독이었다. gpt는 active-memory가 실질적으로 잘 동작하지 않아 GLG가 뺀 것. 현재 active-memory는 **main 한 봇에만 남은 실험 lane**이다.
- tmux 안에서만 멈추던 커서 깜빡임 복구.

## v2026.7.22 — OpenClaw 7.1 + 디스크 정리 루틴 + tmux 작업면

### Added
- **`scripts/diskclean.sh` — 디바이스 인식 디스크 정리 루틴** — thinkpad 실측 396G → 305G(**91G 회수**). 프로파일은 `~/.current-device`로 갈린다: oracle은 headless + OpenClaw 런타임이라 GC 보존 14일에 휴지통·브라우저·repo 캐시 단계를 건너뛰고, nuc/laptop/thinkpad는 그 반대. **핵심은 순서** — `.direnv`/`result`가 GC root라 flake input을 붙들고 있으므로 repo 빌드 캐시를 **GC보다 먼저(0단계)** 지운다. 자동 GC가 이미 돈 직후였는데도 이 순서만으로 **19.9GiB가 추가 회수**됐다. 회수량의 대부분은 애초에 nix 밖이다(uv 16.7G·zig-cache 11G·Trash 6.3G·`/tmp` 3.8G). pnpm(repo `node_modules`와 하드링크 공유)·docker(oracle에선 OpenClaw 런타임)는 opt-in. `run.sh c)`(safe)/`C)`(deep) 연결, 개념·순서 근거는 AGENTS.md §2.6.
- **tmux 작업면 — 디바이스 배지 + 창 이동 + 세션 fzf** — `status-left` 맨 왼쪽에 `~/.current-device` 배지를 두고 디바이스별로 색까지 가른다(oracle 주황 / nuc 파랑 / laptop 초록 / thinkpad 보라). hostname이 아니라 `.current-device`가 SSOT — `run.sh`·`diskclean.sh`가 프로파일을 고르는 그 값과 같아야 상태바와 실제 동작이 안 갈라진다. `status-left-length`가 tmux 기본 10이라 `#H`가 이미 잘려 있던 것도 함께 수정. `M-[`/`M-]`로 창 이동(ESC `[`=CSI, ESC `]`=OSC라 위험한 조합이지만 pty로 raw 바이트 실측: `\033[`만 오면 키로 처리되고 `\033[A`·`\033[1;5D`는 CSI 파싱이 먼저 이겨 방향키를 삼키지 않는다). `prefix + s`는 세션 fzf 팝업, 기본 `choose-tree`는 `prefix + S`로 보존. `KEYBINDINGS.md`에 tmux 면 신설 — 층위(세션/창/분할) 혼동 방지표를 맨 앞에 두고, 표의 키는 전부 `list-keys`로 대조한 것만.
- **`ax.junghanacs.com` 정적 vhost + 액세스 로그** — caddy 첫 `file_server` 사이트(`/srv/ax` ← `~/docker-data/ax` ro). 이어서 `log { output stderr; format json }` 활성화 — dossier 정체성이 "검증 가능한 증거"인데 방문 기록이 없던 상태(caddy 기본값 off) 해소. Umami는 JS라 크롤러/에이전트를 못 잡으므로 서버 로그가 유일한 관측면. stderr → 컨테이너 log driver가 journald라 회전/보존을 journald가 맡아 compose 무변경(`docker restart caddy`만으로 반영). 7-세트 검수 통과.
- **obsidian — GUI 디바이스 전용** (oracle headless 제외).
- **thinkpad 방화벽 개방** — 8883(SK 테스트베드 MQTT/TLS), 18080(앱↔서버 REST).

### Changed
- **OpenClaw 6.11 → 2026.7.1 업그레이드 + GPT-5.6 승격** — 6봇 전수 GREEN, boot WARN 0, 모델 드리프트 0, 메모리 4096d 정상. gpt → `openai/gpt-5.6-sol`, glg(가족) → `openai/gpt-5.6-terra`(둘 다 격리 probe → 라이브 primary 턴 `fallbackUsed=false` 2단 검증). 단가상 인상이 아니다 — sol은 5.5와 동일($5/$30), terra는 절반($2.50/$15).
- **glg 가족봇 → Sonnet 5 + 대칭 "정직한 거울" 규칙** — terra가 각 DM에서 화자 프레임을 승인(사이코팬시)해 양쪽을 각자 옳다고 세워주던 **"두 에코챔버"** 문제. 모델 스왑만으로는 안 풀려 **USER.md 대칭 규칙이 핵심 방어**. 정한·미례 동일 모델로 낙하(정한 세션의 `gpt-5.6-sol` user 핀을 `sessions.json`에서 직접 제거 — `/reset`·`/new`로는 안 풀린다).
- **bbot → fable-5 재승격, mini → sonnet-5 승격** (6.11 서빙 재개).
- **gog를 `openclaw/gogcli` 공개 정적 릴리즈로 전환** — `go install` 빌드에서 벗어남. 앞선 심볼릭 단일화(마스터 2벌 + SSOT 절대경로 심볼릭 6개)로 300M → 75M.
- **openclaw memory 운영 노하우 문서화** — restart/recreate 구분 + prewarm.

### Fixed
- **OpenClaw 컨테이너 `TZ=Asia/Seoul` — 봇의 '지금'이 UTC였다.**
- **pnpm `global-bin-dir` PATH 가드 + check 거짓 성공 제거** — pnpm은 `global-bin-dir`이 PATH에 없으면 `add -g`/`list -g`를 전부 거부한다. 레지스트리/캐시 문제로 보이지만 원인은 PATH다. `external-packages.sh`가 preflight로 진단하도록.
- **pnpm 설치 실패 시 캐시 재시도 + 패키지별 폴백.**
- **tmux `default-shell` 고정** — 지정하지 않으면 tmux는 서버가 처음 뜨는 순간의 `$SHELL`을 전역 옵션으로 굳힌다. nix devshell 안에서 서버가 태어나면 readline 없는 빌드용 bash가 박혀 그 서버의 모든 pane이 bind/complete 없는 셸을 받았다.
- **tmux — ghostty가 삼키던 `M-u`/`M-v`를 copy-mode 반쪽 스크롤로 회수** (doom의 `evil-scroll-up`/`down` 방향에 맞춤).
- **i3 scratchpad-toggle 새 창 감지를 focus → window-id diff로 전환.**
- **geworfen docker-compose store path를 26.05 세대로 갱신.**
- **문서 정정 2건** — GPT-5.6 승격은 비용 인상이 아니었다(비용축 정정), 모델 승격이 안 먹는 진짜 이유는 `/reset`이 user 핀을 못 푼다는 것.

### Removed
- **미사용 `.beads` 트래킹 제거.**

## v2026.7.2 — NixOS 25.11 → 26.05 이관

### Changed
- **NixOS 25.11(EOL 2026-06-30) → 26.05 "Yarara" 이관** — `nixpkgs`·home-manager `release-26.05` bump. 안전 순서로 진행: thinkpad switch+재부팅 선검증(x86 canary) → oracle `nixos-rebuild build .#oracle`(aarch64 게이트, closure `26.05.20260630.95ca1e2`) → switch → **재부팅 콜드부팅 GREEN**(gen #59 current·#58 롤백 보존, `systemctl --failed` 0, 12컨테이너 자동복구, caddy 6-세트 서빙, openclaw 6봇 healthy·auth pre-warmed). switch-to-configuration exit 4는 dbus-broker/syncthing-init/vconsole live-reload 레이스로 양성(콜드부팅 clean 확증). laptop/nuc는 thinkpad 동일구성 + 부재라 별도 switch 불요.
- **오버레이 전면 제거 + 버전핀 이름 정리** — `overlays=[ ]`, input=nixpkgs/disko/home-manager만. `nodejs_24`/`python312` → unversioned `nodejs`/`python3`. 26.05 회귀 일괄 대응: ollama acceleration→package, neofetch→fastfetch, xorg·xfce top-level, nixfmt-classic→nixfmt, gnome/gdm 옵션 rename, neovim withRuby/withPython3/gtk4.theme legacy 고정.
- **pnpm 전역 단일화** — NixOS 소유 단일 pnpm 11.x(`manage-package-manager-versions=false` + `~/.config/pnpm/rc` global-bin-dir 고정). 흩어진 글로벌(pnpm10 global/5·.tools·orphan shim) 회수 → 정확히 SSOT 6개. `package.json` `packageManager:` 핀과의 전역 싸움 종식(반-nixos 규율).
- **패키지 통제 3층 모델 문서화**(AGENTS.md §2.5) — ① nix store(담을 수 있는 전부) ② `external-packages.sh`(nix 못 담는 것 SSOT) ③ per-repo devShell. 원칙: 복제 없음·한 창고·중앙 통제.
- **bbot fable-5 시도 → opus-4-8 환원** — 번들 claude CLI가 `claude-fable-5`를 인지하나 구독/CLI 서빙 아직 불가(응답 실패). opus-4-8로 환원, 서빙되면 GLG가 세션 `/model`로 수동 승격.

### Added
- **`scripts/external-packages.sh` — 외부 패키지 설치/버전체크 SSOT** — 목록을 run.sh에서 분리해 코드 옆 주석으로 산다. `run.sh e)/E)`는 이 스크립트만 호출. 대상: pnpm 글로벌(netlify-cli·clawhub·@steipete/summarize·@openai/codex·ts-lsp·pi) + curl harness(claude·agy) + `go install`(gog). codex는 curl 인스톨러 GitHub API rate-limit(403) 회피로 pnpm 이관.

### Removed
- **`EXTERNAL_PACKAGES.md` / `~/update-claude.sh` 폐기** — 문서→스크립트 SSOT로 일원화(문서는 썩는다). 미사용 CLI 정리: gt/bd/bv/br·CLIProxyAPI·gemini·ccr·copilot·cline·gccli/gdcli/gmcli·grammy.
- **글로벌 모델 allowlist에서 deepseek 제거 — auto-fallback 정체성 훼손 차단** — configured primary 실패 시 auto-fallback이 allowlist 첫 작동모델로 떨어지는데 `deepseek/deepseek-v4-pro`가 1번이라, bbot이 fable-5(서빙 실패) primary로 올라갔을 때 **deepseek로 응답하는 정체성 훼손** 발생. deepseek pro/flash를 `agents.defaults.models`에서 제거(참조 봇 0) → `openai/gpt-5.5`가 catch-all 1번. ORACLE.md에 "auto-fallback catch-all 함정" 박음.

### Fixed
- **picom v13 deprecated 옵션 6개 + flameshot checkForUpdates + ghostty confirm-close-surface** 26.05 정리.

## v2026.6.13

### Changed
- **OpenClaw 2026.6.5 → 6.6 업그레이드**: `docker/openclaw/Dockerfile` FROM bump (runtime SSOT는 openclaw-config repo). 보안 경계 강화 위주 patch — host env 상속/MCP stdio/sandbox bind 하드닝(emacs-agent env·소켓 주입 생존 확인) + Telegram 라우팅·스트리밍·콜백 수정 + compaction 기본 타임아웃 180s. 업글 후 `doctor --fix` 의무(SQLite auth 마이그레이션 정리), Errors 0.
- **glg 가족봇 기본 모델 5.4 → 5.5 재승격**: cross-DM 가드 완료로 강등 사유 해소 → 가족 실무 답변 품질 우선. 기본값 변경은 신규 세션부터 적용(기존 DM 세션은 저장된 model 유지).

### Added
- **ORACLE.md — gemini OAuth 스코프-403 함정**: 무응답 진단(`models status --probe`로 `insufficient authentication scopes` 식별) + device-code 재로그인 절차 + api-key(`google/`, 나노바나나 전용) 폴백 금지 경고.
- **ORACLE.md — gemini agy 이관 드리프트 운영 원칙**: `google-gemini-cli` deprecation → agy(Antigravity) 이관 진행 중. `doctor --fix`/업글이 gemini를 `google/`로 자동 재작성하는 드리프트(6.6에서 실측·되돌림)가 당분간 구조적 — 흔들리지 말고 "이관 사안"으로 인지·검토하라는 원칙 + 한시적 방어(prefix 재확인·되돌림).

## v2026.6.10

### Changed
- **OpenClaw 2026.6.1 → 6.5 업그레이드**: `docker/openclaw/Dockerfile` FROM bump. Anthropic/Codex/ACP recovery 수정 + MCP tool-result coercion + auth profiles SQLite 마이그레이션(`doctor --fix`). 모델 전부 보존, doctor Errors 0.
- **gemini 봇 ACP → 네이티브 OAuth 전환**: `pi-shell-acp` ACP route를 OpenClaw 네이티브 `google-gemini-cli/gemini-3.1-pro-preview`(OAuth, **Pro 쿼터**)로 교체. fallback 없음. provider prefix가 과금 경로를 가른다 — `google/`(api-key) 아닌 `google-gemini-cli/` 必(함정: `/status` `🔑` auth 라인이 진실, ROADMAP 기록).
- **glg 가족봇 모델 라우팅**: gpt-5.5 승격 후 **gpt-5.4 강등**(cross-DM 판단 과잉 억제) + cross-DM **원문-only 전달 규칙** 신설.

### Added
- **tmux**: ctrl-friendly copy mode.

### Removed
- **pi-shell-acp 제거**: gemini 네이티브 전환으로 사용처 0 → `plugins.entries.pi-shell-acp.enabled=false`. 이 배포에서 third-party ACP 완전 소멸.

## v2026.6.4

### Changed
- **git 커밋 귀속을 `junghan0611` GitHub 계정으로**: identity를 `hosts/*/vars.nix`의 `gitName`/`gitEmail`로 분리. OS username(`junghan`)·실메일(`junghanacs@gmail.com`)과 독립, noreply 이메일로 귀속
- **Firefox**: HTML 기본 핸들러 설정 + Doom Emacs 데스크톱 항목 이름 정리
- **openclaw Syncthing 관리 중단**: `~/repos/gh`로 이전, `.stignore`에서 전체 무시

### Removed
- **한국어 OCR 스택 철회**: tesseract/ocrmypdf/gImageReader 제거 (v2026.6.2에서 추가했으나 용량·유지보수 부담으로 되돌림)

## v2026.6.2

### Added
- **문서/OCR 데스크톱 스택**: zathura(기본 PDF 뷰어, vim 키바인딩, mupdf 백엔드) + readest·foliate(EPUB) + mupdf + libreoffice. apvlv 대체
- **한국어 OCR**: tesseract(eng+kor+osd, 전체 1.1GiB→경량) + ocrmypdf(엔진 공유) + gImageReader(GUI 프론트엔드)
- **calibre**: ebook 관리 (thinkpad)

### Changed
- **`run.sh C)` 공격적 정리**: Nix GC 7→3일 + `nix-store --optimise` + pnpm store prune + journal vacuum 200M + Docker prune 전 디바이스(oracle 전용 해제)
- **mimeapps.list 가변화**: nix store 불변 심볼릭 → 레포 out-of-store 심볼릭. Thunar 런타임 기본앱 변경 + rebuild 없이 레포 편집 즉시 반영 (pdf=zathura, epub=foliate, doc/docx/odt=libreoffice writer)

> 위 데스크톱 항목은 전부 `!isOracle` — 헤드리스 oracle 제외.

## v2026.5.31

첫 CalVer 스냅샷 — 마지막 SemVer 릴리즈(`0.3.2`, 2026-02-22) 이후 전부를 접어 넣는다.
OpenClaw 봇런타임 버전 hop(2026.2.x → 5.28)은 여기선 요약하고, 전체 운영 이력은
[ROADMAP.md](ROADMAP.md)에 있다.

### Added
- **Forge**: Oracle에 셀프호스팅 Forgejo 15 스택 (`forge.junghanacs.com`, Caddy + Postgres 16)
- **Home Assistant**: Oracle 가동 (Health Connect → lifetract 파이프라인)
- **agenda.junghanacs.com** 라이브
- **글로벌 git 안전레일**: `core.hooksPath` 훅 + gitleaks + trufflehog — 커밋/푸시 시 시크릿·식별어 차단
- **파일매니저**: Thunar(XFCE) 주력 — `programs.thunar` + `gvfs` + `tumbler`, archive/volman 플러그인 (pcmanfm 폴백 유지)
- **문서 체계**: NEXT.md(후속), ROADMAP.md(이력), 디바이스 핸드북 ORACLE.md / THINKPAD.md, MEMORY.md, openclaw-gotchas.md
- **geworfen**: Docker healthcheck + autoheal(stale emacs 소켓 자가복구), stats 데이터 마운트
- **봇멘트 인프라**: remark42 셀프호스팅 댓글 (`comments.junghanacs.com`)
- **패키지**: bun, scrcpy, qemu(pi-chat micro-VM), asciinema/gifski, ghostscript, UNIX 데이터 도구
- **thinkpad**: Ollama Vulkan 서비스 (qwen3-embedding:4b)

### Changed
- **OpenClaw**: 2026.2.x → 5.28; claude-cli native 경로 + Opus 4.8 canonical, active-memory, Qwen3-Embedding-8B 4096d (상세 → ROADMAP)
- **입력기**: kime → fcitx5 복원 (per-app group 분리, 한글 passthrough)
- **터미널**: WezTerm cell-widths / 유니코드 drift 해소, ghostty/wezterm config live symlink, 커서 색 통일(#ff4769)
- **폰트**: 시스템 + WezTerm 이모지 monochrome 전환
- **AGENTS.md**: 멀티디바이스 operator brief로 재구조화 후 슬림화 (이력 → ROADMAP)
- **Emacs**: 소켓 분리(user=GUI / server=agent), 데스크탑 호스트 emacs-gtk + GTK dark
- **툴체인**: nodejs 22 → 24; flake/home-manager **nixos-25.11** 채널로 bump
- **i3/xkb**: CapsLock → Menu 매핑(Emacs 한/영 토글), Mod+e → 어디서나 emacs

### Fixed
- **shell**: pnpm v11 global bin 경로; 비대화형 SSH의 PNPM_HOME/PATH
- **oracle**: headless 프로파일 슬림화(xrdp 제거, vconsole/kmscon 비활성); NOPASSWD sudoers의 systemctl stable 경로
- **thinkpad**: Ollama 자동시작 비활성
- **브라우저**: Chrome 145 SIGTRAP → 146; microsoft-edge 144 크래시 → pinned 145
- **remark42**: Dev-auth 자기참조 DNS
- **geworfen**: Docker TZ=Asia/Seoul (KST 날짜 보정)

### Removed
- **gpu-03**: 미사용 machine scaffold 제거 (`machines/gpu-03.nix` + hardware config, flake 미등록)

## [0.3.2] - 2026-02-22

### Added
- **fortune**: `fortune` 패키지 + Kevin Kelly advice 데이터
  - `fortunes/advice/`: *Excellent Advice for Living*, 68 Bits, 99 Additional Bits
  - `~/.fortunes`로 home-manager 배포
- **OpenClaw**: Docker 환경 강화
  - 커스텀 Dockerfile: `gh` CLI, `curl`, `ripgrep`, `fd`, `jq`, `tree` 추가
  - 스킬(skills) 설치 기능 추가
  - shared rw 폴더 + 이미지/서브에이전트 설정 동기화
  - `env_file` 지원 (GROQ_API_KEY)
  - gh CLI 인증 마운트
  - IPv6 비활성화
- **Umami**: 셀프호스팅 웹 애널리틱스 추가 (`docker/umami/`)
- **peon-ping**: NixOS shebang 패치, `peon-setup` 전역 명령어, `--langs` 옵션
- **WezTerm**: 타이틀바 활성화 및 키바인딩 문서 정비

### Changed
- **Docker**: 데이터 볼륨을 `~/docker-data/`로 분리
- **tdlib**: unstable로 전환 (telega.el >= 1.8.60 요구)
- **telegram-desktop**: 비활성화 (한글 입력 불가)
- **flake.lock**: nixpkgs 최신 업데이트

### Fixed
- **OpenClaw**: 2026.2.19 → 2026.2.17 롤백 (서브에이전트 호환성 문제)
- **OpenClaw**: Telegram 멀티계정 모드 — default 계정 `accounts`에 명시 필수
- **OpenClaw**: main 에이전트 model 미설정 수정
- **microsoft-edge**: nixpkgs-pinned(144)로 고정 (빌드 실패 해결)
- **home-manager**: GLG 스크립트 파일 충돌 해결 (force=true)
- **claude-focus.sh**: ● 대기 상태 패턴 추가
- **umami**: .env 시크릿 제거, .gitignore 추가

## [0.3.1] - 2026-02-17

### Added
- **run.sh**: Oracle VM 원격 관리 메뉴 추가 (Remote 섹션)
  - `t) OpenClaw SSH 터널 시작/종료` (`ssh -N -L 18789:127.0.0.1:18789 oracle`)
  - `r) Oracle Docker 서비스 재시작` (openclaw-gateway / caddy+mattermost / 전체)
  - `s) Oracle Docker 서비스 상태` (`docker ps`)
- **OpenClaw**: Mattermost 채널 연동 (`@openclaw` 봇, `chat.junghanacs.com`)
  - Gmail SMTP 설정 (smtp.gmail.com:587 STARTTLS)
  - 방문자 초대 링크 채널
- **OpenClaw**: 멀티 에이전트 — 힣(glg) 에이전트
  - 두 번째 Telegram 봇 (`@glg_junghanacs_bot`)
  - `agents/glg/SOUL.md`, `agents/glg/IDENTITY.md` 생성
  - 디지털 가든 안내자 페르소나 (notes.junghanacs.com)
- **OpenClaw**: Control UI (대시보드) 접속 절차 문서화
  - Docker 환경 device pairing 이슈 해결: `docker exec` 방식
  - `SETUP.org` 재현 가능한 device pairing 절차 추가

### Changed
- **README/README-KO**: Docker 서비스 테이블에 Mattermost, Caddy 추가
- **README/README-KO**: run.sh Oracle 관리 단축키 안내 추가
- **docs links**: Mattermost SETUP.org 링크 추가

## [0.3.0] - 2026-02-17

### Added
- **Docker services (Oracle VM)**
  - **Remark42**: 셀프호스팅 댓글 시스템 (`comments.junghanacs.com`)
    - Let's Encrypt 자동 SSL, GitHub/Google/Telegram/Anonymous 인증
    - `docker/remark42/` — compose, 설정 가이드
  - **OpenClaw**: AI 어시스턴트 게이트웨이 (Telegram + Claude)
    - `ghcr.io/openclaw/openclaw:latest` (ARM64 multi-arch)
    - Telegram 봇으로 모바일 상시 AI 접근
    - repos/gh, repos/work, org read-only 마운트
    - boot-md, session-memory hooks 활성화
    - `docker/openclaw/` — compose, 설정 템플릿, 상세 가이드
- **Oracle VM 방화벽**: HTTP/HTTPS (80, 443) 포트 개방 (Remark42용)
- **i3**: Claude Code 창 순환 키바인딩 (Win+Tab/Shift+Tab)
- **shell**: GLG 도구 모음 NixOS 배포
- **home-manager**: `telegram-bot-api`, `telegram-desktop` 추가
- **edge-tts**: Text-to-Speech 패키지 추가

### Changed
- **README**: Docker 서비스 섹션, 문서 링크 추가 (영/한)
- **EXTERNAL_PACKAGES.md**: OpenClaw을 Docker 배포로 이전

### Fixed
- **greview**: 2단계 디렉토리 스캔 지원
- **whisper**: `/usr/bin/pass`를 `pass`로 변경 (NixOS 호환)

## [0.2.0] - 2026-02-02

### Added
- **thinkpad host** - ThinkPad P16s Gen 2 AMD 지원 추가
  - autorandr 시스템 서비스 활성화 및 수동 전환 스크립트
  - 워크스페이스-모니터 매핑 설정
  - i3 디스플레이 및 resume 개선
- **qwen-code** - Qwen AI code assistant CLI tool (from nixpkgs-unstable)

### Changed
- **i3/dunst**: 폰트명 통일 (D2Coding ligature)
- **i3status**: 모듈에 min_width 추가로 레이아웃 안정화
- **i3status**: 디스크/시간 모듈 여백 추가
- **ghostty**: copy-on-select를 clipboard로 변경
- **gpg**: pinentry-curses로 전환 (SSH 터미널 호환성)

### Fixed
- **gpg**: GPG 캐시 동작 설명 주석 추가 (nixos-rebuild 후 첫 입력 필요)
- **home-manager**: google-chrome을 aarch64-linux(Oracle)에서 제외

## [0.1.0] - 2025-11-17

### Added

#### AI CLI Tools (from nixpkgs-unstable)
- **gemini-cli** - Google Gemini CLI interface for AI-powered assistance
- **codex** - OpenAI Codex CLI for code generation and completion
- **opencode** - Open source code assistant tool
- **claude-code** - Anthropic Claude Code CLI for AI-powered development
- **claude-code-monitor** - Monitoring tool for Claude Code sessions
- **claude-code-acp** - Claude Code ACP (Agent Communication Protocol) integration
- **claude-code-router** - Routing utility for Claude Code requests

All AI CLI tools are sourced from `nixpkgs-unstable` via overlay configuration to ensure access to the latest versions.

#### Configuration Changes
- Added overlay configuration in `flake.nix` for AI CLI tools from unstable channel
- Updated user packages in `users/junghan/home-manager.nix` with AI CLI tools

### Technical Details
- **Modified files**:
  - `flake.nix` (lines 39-46): Added AI CLI tools to overlays
  - `users/junghan/home-manager.nix` (lines 71-78): Added packages to user environment
- **Channel**: nixpkgs-unstable (for latest versions)
- **Scope**: User packages (home-manager)

---

## Version History

### Version Naming Convention
- Major version (X.0.0): Significant configuration restructuring or breaking changes
- Minor version (0.X.0): New features, packages, or modules added
- Patch version (0.0.X): Bug fixes, minor tweaks, configuration updates

### Tags
- [Added] for new features, packages, or configurations
- [Changed] for changes in existing functionality
- [Deprecated] for soon-to-be removed features
- [Removed] for now removed features
- [Fixed] for any bug fixes
- [Security] for vulnerability fixes

---

## How to Use This Changelog

When making changes to the configuration:

1. **Add entry under [Unreleased]** section with appropriate tag
2. **Include date** when releasing a version
3. **Move [Unreleased] items** to a new version section when ready
4. **Update version number** following semantic versioning
5. **Commit with meaningful message** referencing the changelog

### Example Entry Format

```markdown
## [X.Y.Z] - YYYY-MM-DD

### Added
- Feature description with technical details
- File locations and line numbers if relevant

### Changed
- What changed and why
- Impact on existing configuration

### Fixed
- What was broken
- How it was fixed
```

---

## Previous Configurations

Notable configuration state before changelog tracking:

### NixOS Base Configuration
- **NixOS Version**: 25.11
- **Architecture Support**: x86_64-linux, aarch64-linux
- **Systems**: oracle (ARM VM), nuc (Intel NUC), laptop (Samsung NT930SBE)
- **Window Manager**: i3wm (default), GNOME (specialization)
- **Home Manager**: Integrated for user configuration

### Key Features Already Configured
- Disk management with disko
- Korean language support (input methods, fonts)
- Development environment (Python, Node.js, Emacs)
- Syncthing for file synchronization
- Tailscale for networking
- Docker for containerization
- Claude Desktop with MCP support

### Package Management
- Flake-based configuration
- Overlay system for unstable packages
- Ghostty terminal from unstable
- Comprehensive CLI tools (bat, eza, fd, ripgrep, fzf, etc.)

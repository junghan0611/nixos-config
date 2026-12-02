# ORACLE.md — Oracle 호스트 운영 핸드북

Oracle에서 작업할 때 펼친다. 공통 기준은 [AGENTS.md](AGENTS.md), 호스트 유지보수는 [oracle-reboot](.claude/skills/oracle-reboot/SKILL.md), 전환 이력은 [#18](https://github.com/junghan0611/nixos-config/issues/18)이다. 클라우드 VM도 실사용 호스트다. 서비스 상태·접근·복귀를 검토하지 않고 정리나 재부팅을 실행하지 않는다.

## 1. 소유권

| 대상 | 정본과 경계 |
|---|---|
| Oracle 호스트 | 이 리포. NixOS 세대·부팅, Node/npm·사용자 PATH, SSH/Tailscale, RDP connector, 디스크·Docker 기반 |
| 네이티브 OpenClaw | Oracle의 `~/.openclaw/AGENTS.md`부터. 설치 핀, Gateway 실행 메뉴, 전용 Cloudflare connector/Access 접속 계약, 봇·모델·자동화·스킬·버전업은 그 운영 리포 |
| 기존 Docker OpenClaw | `~/openclaw`의 기존 Compose 프로젝트·컨테이너·이미지·설정·상태·workspace와 [공개 참조본](docker/openclaw/). 정지 보존이며 네이티브의 설치 원본이 아니다 |
| 비-NixOS 호스트용 구성 | `openglg-config`. NixOS 선언·설치 상태와 섞지 않는다 |

## 2. 호스트 계약

- Node/npm 제공은 [hosts/oracle/configuration.nix](hosts/oracle/configuration.nix), 로그인 PATH는 [shell.nix](users/junghan/modules/shell.nix) 및 실제 사용자 환경에서 확인한다. 로그인·tmux·비대화형 SSH의 PATH가 동일하다고 가정하지 않는다. 네이티브 런타임이 기대하는 Node와 CLI 절대경로(`~/.npm-global/bin/openclaw`) 및 npm 설치 핀은 `~/.openclaw/AGENTS.md`에서 확인한다. 호스트 rebuild가 npm 런타임도 업그레이드한다는 뜻이 아니다.
- SSH·tailnet·클라우드 콘솔은 복귀 수단이다. Cloudflare의 OpenClaw 전용 connector와 RDP connector는 별도다. 한쪽의 자격·구성·프로세스를 다른 쪽에 재사용하지 않는다. 구 Caddy claw vhost와 Tailscale Serve의 OpenClaw 경로는 네이티브 접속 경로가 아니다. 복구 순서는 각 소유자 정본과 [oracle-reboot](.claude/skills/oracle-reboot/SKILL.md)를 따른다.
- 기존 Docker 전용 Nix 선언(Entwurf 제한 SSH 키·호스트 shim, 고정 주소의 translation-server 접근 등)은 Docker 복귀 의존성이다. 이관이 곧 키·방화벽·마운트 폐기 승인은 아니다. 토큰·인증 DB·대화·로그는 공개 Git에 넣지 않는다.
- `~/openclaw`는 `~/.openclaw`와 다르다. 보존된 Docker 데이터·설정을 삭제, 병합, 재초기화하거나 네이티브 도구로 열지 않는다. 승인된 복귀의 경우 새 writer와 포트 해제를 먼저 확인하고 보존한 정확한 컨테이너를 사용한다. 임의 Compose up/recreate나 prune으로 복귀 경계를 훼손하지 않는다. [#18 전환 영수증과 복귀점](https://github.com/junghan0611/nixos-config/blob/de0ae50c3a2d70ce54b76bdcdd2a0520d12df1b8/NEXT--18-openclaw-native.md).

## 3. 기존 Docker 자료 — 운영 명령이 아닌 고정 이력

- [기존 ORACLE.md 원문](https://github.com/junghan0611/nixos-config/blob/de0ae50c3a2d70ce54b76bdcdd2a0520d12df1b8/ORACLE.md): Bot workspace git 졸업, 모델·DM 라우팅, HA 자격/스크린샷 마운트, Docker 실행/되돌림, 스킬 배포와 Corepack을 포함한다. `~/openclaw` 문서의 옛 섹션 참조는 이 스냅샷을 펼친다.
- [Docker 운영 자료 색인](docs/openclaw-legacy.md): 자동화·깨움·장애·Entwurf·스킬 및 소비자. 현재 네이티브 동작의 증거가 아니다.

## 5.5 공유 GUI 작업실 — RDP ([#14](https://github.com/junghan0611/nixos-config/issues/14))

GLG가 자기 계정(`junghan`)으로 들어가는 원격 데스크톱 하나. 에이전트도 같은 uid라 홈·리포·Emacs 소켓·Agent Chrome(CDP)을 같이 쓴다. Oracle에만 있다(`users/junghan/xrdp.nix`, 다른 기기에서는 no-op).

**구성**

- xrdp는 `127.0.0.1:3389`에만 연다(ExecStart override, 방화벽 개방 없음). 외부 경로는 Cloudflare Access + 전용 터널 하나뿐이다.
- sesman: `MaxSessions=1`, `KillDisconnected=false`(접속이 끊겨도 세션이 남고 재접속하면 같은 세션에 붙는다), `tsusers` 그룹 검사. `tsusers`에는 `junghan`만 있다.
- 로그인은 `junghan`의 기존 로컬 암호(PAM)다. SSH 암호 인증은 계속 꺼져 있고, sudo 규칙도 그대로다.
- XFCE 세션이 Agent Chrome을 autostart한다(Home Manager `~/.config/autostart/agent-chrome.desktop`). 프로필은 `~/.local/share/agent-chrome` 하나이고, CDP 9222는 Chrome 기본 루프백이다. sandbox·기본 키링은 그대로다. 루프백 9222에 닿는 로컬 프로세스는 이 프로필을 다룰 수 있다.
- 같은 autostart에 `import-display.desktop`이 있다. 세션의 `DISPLAY`·`XAUTHORITY` 두 값만 user D-Bus·systemd 활성화 환경에 넘긴다. 이게 없으면 xfce4-notifyd·xdg-desktop-portal-gtk가 "cannot open display"로 실패했다. startwm에 넣지 않은 이유: startwm을 바꾸면 switch가 xrdp를 재시작해 접속이 끊긴다. 또 xrdp-sesman이 다시 시작되기 전에는 새 startwm이 쓰이지 않는다. 남은 문제가 둘 있다. 첫 활성화와의 순서 race는 미실측이고, 로그아웃 뒤 죽은 DISPLAY 값이 남는다.
- Oracle의 Emacs는 nox 빌드라 이 세션에서 `emacsclient -c`는 터미널 프레임으로 붙는다. GUI Emacs는 별도 단계다.

**접속** — 두 쪽 모두 `run.sh` → `R`. 기기에 따라 역할이 갈린다.

| 어디서 | 하는 일 |
|---|---|
| Oracle | `scripts/oracle-rdp-connector.sh start\|status\|stop`. 전용 connector를 tmux `oracle-rdp-connector`에서 `timeout 10800`(3시간)으로 띄운다. 연장·재시작 루프·systemd 상주 없음. config `~/.cloudflared/oracle-rdp.yml`(600, 비공개, credential은 옆의 `oracle-rdp.json`), 로그 `~/.local/state/oracle-rdp/connector.log`. 같은 tunnel id를 쓰는 connector가 이미 있으면 경로가 달라도 찾아서 중복 시작을 거부한다. stop은 그 PID만(시작 시각 재확인 뒤) TERM하고, 다른 터널(aions·sorge)과 XFCE·Chrome은 건드리지 않는다 |
| 클라이언트(thinkpad 등) | `scripts/oracle-rdp-client.sh`. `cloudflared access rdp --hostname oracle-rdp.junghanacs.com --url rdp://127.0.0.1:13389`를 연다(포트는 `ORACLE_RDP_LOCAL_PORT`). 브라우저에서 Access 로그인을 승인한 뒤 RDP 클라이언트로 `127.0.0.1:13389`, 사용자 `junghan`. Ctrl-C로 터널만 닫힌다 |

- connector가 끝나면 네트워크 경로만 닫힌다. XFCE·Chrome 세션은 계속 돈다.
- 서버 인증서 SHA256 — 첫 접속 때 대조한다: `EB:FC:D2:76:FA:A6:19:4A:BF:CC:49:1D:87:B5:D1:74:64:E4:5A:98:D3:BF:EE:41:B6:2A:20:C2:AF:DD:D1:FD`
- Access 앱·Allow 정책·터널·DNS는 Cloudflare 쪽에 있고 이 리포는 선언하지 않는다. 바꾸거나 퇴역시키려면 `cloudflare` 스킬로 dry-run 뒤 따로 승인받는다.

**검증 범위 (2026-11-04)** — 별도 계정 `browser`(uid 1990) 구성에서 RDP 로그인·PAM·XFCE·Agent Chrome·CDP 루프백, 단절 후 같은 세션으로 재접속까지 확인했다. `junghan` 단일 세션 구성은 아직 실제 RDP 로그인으로 확인하지 않았다. 이 구성으로 **재부팅**한 적도 없다. 로그인 화면에서 마우스 입력 중 xrdp 연결별 자식 프로세스가 `xrdp_wm_mouse_touch`에서 SIGSEGV로 두 번 죽었다. 원인은 미상이다. 연결 단위 자식이라 그 연결만 끊겼고, xrdp 데몬은 계속 돌아 이후 로그인은 재시작 없이 됐다.

**세대 출처와 복귀**

- Oracle 세대는 빌드한 Git 커밋을 기록한다: `nixos-version --configuration-revision`(`machines/oracle.nix`, 다른 기기는 불변). dirty 트리면 `-dirty` 값이 들어가니 배포는 깨끗한 커밋에서 빌드한다.
- 특정 세대로 정확히 돌아가야 할 때는 `--rollback`(직전 번호로 감) 대신 `sudo -n /run/current-system/sw/bin/nixos-rebuild switch --store-path <toplevel> --no-reexec`를 쓴다. 세대를 지우지 않고 그 toplevel을 새 번호로 켠다(nixos-rebuild-ng `__init__.py` 301–310, `services.py` 297–303, `nix.py` 641–672).

## 6. 호스트 명령

신호 감사는 `sudo audit-query term`, `sudo audit-query kill`, `sudo audit-query recent`, `sudo audit-query rules`를 쓴다. `auditctl` 자체를 NOPASSWD로 열지 않는다.

공통 명령은 [AGENTS.md](AGENTS.md), 분기 사전 수집은 [Oracle 유지보수](docs/oracle-maintenance.md).

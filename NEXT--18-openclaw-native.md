# NEXT — #18 Oracle 호스트에서 OpenClaw 2026.11.12 순정 시작

> 운영 방향은 GLG가 정한 새 설치 순서다. [#18](https://github.com/junghan0611/nixos-config/issues/18)의 기존 이관안과 [`9f387799`](https://github.com/junghan0611/nixos-config/commit/9f3877992b48f2d189a4ab82b46bf3ce3d8167a3)는 이전 설계의 기록이다. 첫 검수 뒤 OpenClaw 자체 운영 지침과 변경 이력은 `/home/junghan/.openclaw`의 Git 리포가 맡는다.

# RAIL — 현재 좌표

- [x] **1. 설치 경로 결정** — Oracle 호스트의 Node 24 사용, npm의 `openclaw@2026.11.12`, `junghan`의 실제 HOME, 직접 실행.
- [x] **2. Docker 종료 → 순정 설치와 첫 커밋** — 기존 컨테이너 정상 종료·보존, 11.12 설치·baseline, 실제 `~/.openclaw`의 첫 로컬 커밋 `5614e99`.
- [x] **3. 전용 Zero Trust 웹 접속 경계** — 새 Cloudflare Web 연결 확인, 구 Caddy claw vhost와 Serve `/`→18789 퇴역, NixOS 전용 래퍼·임시 sudo 규칙 제거. Android 네이티브 앱은 후속.
- [x] **4. 기본 봇 검수와 운영 리포** — GPT·Claude 웹 턴과 모델 전환 확인. 별도 private 운영 리포와 메뉴형 `run.sh` 마련.
- [ ] **5. OpenClaw 운영 이관** ← CURRENT: private 운영 리포에서 직접 검수한다. nixos-config의 기존 자산을 참고해 필요한 절차를 넘기고, 완료 확인 뒤 기존 OpenClaw 항목을 정리한다.

# NOW

- Current: OpenClaw 11.12는 `~/.openclaw/run.sh`로 직접 실행 중이다. Cloudflare Web에서 GPT 6.1 Terra와 Claude Opus 5.5 전환·응답을 확인했다. 기존 Docker는 정지 상태로 보존 중이다. OpenClaw 운영 기록과 메뉴는 별도 private 리포가 맡는다.
- Next: 운영코디가 새 OpenClaw pi-durable 코디와 이관을 맞춘다. 새 리포에서 웹·Gateway·설정 이력과 남은 운영 검수를 이어가고, 구 자산 중 필요한 절차와 호스트 의존성을 대조한다.
- Read: [공식 설치 스크립트](https://openclaw.ai/install.sh), [설치 동작](https://docs.openclaw.ai/install/installer), [11.12 baseline setup](https://github.com/openclaw/openclaw/blob/v2026.11.12/docs/cli/setup.md), 운영자가 지정한 비공개 여름 실험 리포의 `AGENTS.md`와 `run-gateway.sh`.
- Scope: 기본 봇 1개를 로컬 CLI와 Cloudflare 뒤 웹에서 검수한다. 기존 Docker 설정·상태·워크스페이스·봇·핫픽스는 가져오지 않는다. 검수는 `~/.openclaw`에서 진행한다. `~/openclaw`는 기존 Docker 운영 리포다.

## 2. 설치와 첫 Git 기준점

- 2026-11-29 21:44 KST 실측: `docker exec <정확한 ID> /usr/local/bin/node /app/openclaw.mjs cron list --all --json`에서 6개(활성 2), 실행 중 0, 다음 예약 11-30 02:30 KST. `gateway call gateway.suspend.prepare --json`은 `ready`, `activeCount=0`, `blockers=[]`, 남은 TTL은 종료 예산 충족. 같은 셸에서 기존 ID `6559f01861d7`(이미지 `67683ca969f8…`)에 `docker update --restart=no` → `docker stop -t 60` → `exited`, PID/exit 0, OOM 없음과 `ss -H -lnt '( sport = :18789 )'` 빈 결과 확인. 컨테이너·기존 마운트 상태는 보존, 자동 재기동만 끔. 비공개 영수증 `/var/tmp/openclaw-1112-start.D9TnBcQK/`.
- 복귀점: 승인 시 새 foreground writer를 종료하고 18790 종료 및 18789 미사용을 확인한 뒤 보존된 동일 Docker ID를 시작한다. Compose up/recreate 금지. 같은 ID도 entrypoint Doctor를 실행하므로 종료·RPC 확인 뒤 원래 `unless-stopped`를 복원한다. 새 `~/.openclaw`와 기존 `~/openclaw`는 섞지 않는다.
- 21:44–21:45 KST 실측: 호스트 Node 24.22.3/SQLite 3.53.3/npm 11.19.1에서 정확 npm 설치, CLI `2026.11.12 (d8f98b6)`; 363 패키지, 의존성 3개 lifecycle 미허용 경고만 기록하고 권한 확대하지 않음. 설치 직후 `~/.openclaw` 및 18789 리스너 없음. `setup --baseline` 후에만 실제 HOME 아래 `openclaw.json`과 사본, client credentials SQLite, agent/shared/control SQLite, 기본 workspace와 별도 workspace `.git`이 생겼다. `agents/main/sessions`는 생겼으나 파일 없음. 로컬 목록 `home.before-baseline`, `home.after-baseline.tsv`에서 경계 비교. 루트 Git `5614e99`에는 `.gitignore`, `AGENTS.md`, `BASELINE.md`만 추적한다.
- 이후 버전 비교도 정지·순정 초기 상태 → 기본값/로딩면 → 인증/실턴/모델 전환 → 파일 수명 관측 순서를 재사용한다. 이번은 11.12만 검증하며, 설치·복원 스킬 제작과 설정 선별 복원은 후속이다.

- 공식 `install.sh`는 기본값으로 npm의 `latest`를 글로벌 설치한다. Node 버전과 SQLite 능력을 검사해 지원되는 Node가 있으면 재사용하고, 설치 경로 권한에 따라 npm 사용자 prefix와 셸 PATH를 손볼 수 있다. 순정 상태에서 TTY가 있으면 onboarding을 호출한다. 기존 설정을 발견하면 `--no-onboard`를 줘도 Doctor 복구와 로드된 서비스 재시작 분기가 있다.
- 이 단계의 설치 경로는 직접 npm을 실행해 정확한 버전을 고정하며, 현재 prefix는 `/home/junghan/.npm-global`이다. `npm install -g --allow-scripts=openclaw openclaw@2026.11.12` 후 설치한 CLI 절대경로로 버전을 확인한다. 홈이나 PATH 설정은 기존 값을 사용한다.
- `~/.openclaw`을 별도 로컬 Git 리포로 시작한다. 11.12의 `openclaw setup --baseline`으로 기본 설정 및 workspace를 만들고, 루트 `AGENTS.md`와 추적 경계를 세운 뒤 첫 커밋을 남긴다. 설정의 민감값은 별도 주입하거나 가린 형태를 기록한다. OAuth, API 키, Gateway 토큰, `.env`, 인증 DB는 Git 밖에서 관리하고 첫 스테이징부터 확인한다.
- 첫 직접 기동 실측(21:46:51–21:47:10 KST): 실제 HOME·호스트 Node, 운영자 비밀 env 미주입 상태에서 `openclaw gateway --bind loopback --port 18789`. 127.0.0.1/::1 리스너, `/health` 200+`ok`, 직접 TERM 후 exit 0 및 포트 해제. 기동 시 락과 agent WAL/SHM 생성, 종료 뒤 락·WAL/SHM 제거 및 설정 last-good·DB seal 관찰. 세션 파일 변화는 없었다. `home.before-first-gateway.tsv`, `home.first-gateway-healthy.tsv`, `home.after-first-gateway.tsv`에 로컬 비교 자료가 있다.
- 접속 경계: 첫 종료 뒤 `tailscale serve status`에서 기존 tailnet-only Serve가 `127.0.0.1:18789`를 여전히 가리킴을 확인했다. tailnet 실접속은 미검증. 인증 단계의 장시간 기동은 별도 비-Serve loopback 포트와 검수 클라이언트 경계를 조율한 뒤 진행; 기존 Serve/Caddy 설정은 이 단계에서 바꾸지 않는다.

## 3. 로그인, 기본 턴, 파일 관찰

- GLG 순서: **OpenClaw 내장 GPT + Sign in with ChatGPT(SIWC) 첫 턴**을 우선한다. Codex 플러그인/app-server 설치·기동과 개인 Codex HOME 공유는 하지 않고 비교 검증으로 이월한다. Claude도 지원 인증·실제 런타임을 별도로 검수한다.
- 22:03 KST, 실제 HOME에서 `openclaw models auth login --agent main --provider openai --method siwc`를 비공개 tmux `oracle-openclaw-siwc`에 시작했다. 11.12 태그 문서 [SIWC](https://github.com/openclaw/openclaw/blob/v2026.11.12/docs/providers/openai/setup.md#sign-in-with-chatgpt)와 동일하며 시도별 IPv4 loopback callback은 GLG 브라우저에서 SSH 로컬 전달 후 token sharing 승인한다. 승인 전에는 실제 턴 없음. 네이티브 Gateway·Cloudflare 작업과 분리한다.
- 첫 SIWC 턴 통과(22:09 KST). GLG 브라우저 승인 뒤 `models auth list --agent main --provider openai --json`으로 **유일 OpenAI OAuth 프로필의 Sign in with ChatGPT 라벨**을 확인했다. 일반 `models list`는 0개였고 `models list --agent main --all --provider openai --refresh --json`에서 10개 및 `openai/gpt-6-astra` 사용 가능 확인. `agents.defaults.models["openai/gpt-6-astra"].agentRuntime.id=openclaw`를 dry-run 뒤 설정하고 `openclaw agent --local --agent main --model openai/gpt-6-astra --session-id <새 ID> --message <도구 없는 검수 문장> --timeout 75 --json` 실행. 완료 metadata는 `agentHarnessId=openclaw`, runner `embedded`, credentialSource `profile`, `openai/gpt-6-astra`, fallback false, 시도·응답 각 1, 도구 0, 7.9초, 정해진 응답 일치. 기존 개인 Codex 홈/플러그인/app-server는 변경·기동하지 않았다.
- 첫 턴 `sessionFile` 값은 파일이 아닌 `agent:main:explicit:…` 논리 키였다. `agents/main/sessions/`에 새 일반 파일 없음. agent SQLite 및 seal 변경, agent WAL/SHM 생성, shared SQLite WAL/SHM 제거. 인증/목록/실턴마다 메타데이터 비교; `home.before-siwc.tsv`, `home.after-siwc.tsv`, `home.before-first-siwc-turn.tsv`, `home.after-first-siwc-turn.tsv`는 비공개 영수증 디렉터리에 둔다. 응답 원문/토큰/로그인 링크는 Git에 넣지 않는다. 이 로컬 턴은 공개 Web·Android 접속 성공을 뜻하지 않는다.
- 순정 11.12의 기본값과 초기화가 실제로 쓴 설정, 로그인/전환으로 달라진 설정을 구분해 나열한다. 번들 플러그인·스킬 전체 목록과 활성·로드·사용 가능 상태를 함께 기록한다. 호스트에 이미 있는 CLI와 로컬 스킬이 자동 탐지되면 그 출처를 표시한다.
- 오프라인 기준점(21:48 KST): `plugins list --json`은 전부 bundled 79(loaded 48 / disabled 31, diagnostics 0), `skills list --json`은 58(eligible 27; bundled 출처 52 / custodian 4 / extra 2). `browser-automation`, `canvas` 두 extra는 순정 패키지 확장으로 연결된 링크로 이 CLI 조회 중 생성됐다. 별도 로컬/외부 스킬을 연결한 것이 아니다. 같은 조회에서 shared SQLite의 WAL/SHM 파일이 다시 나타났으므로 ‘목록 조회’도 파일 관찰 단계로 분리한다. 현 오프라인 registry에 `openai`·`anthropic`은 loaded, `codex` 행은 없음(설정 이름 존재만으로 runtime 사용 가능 판정 금지). 원본 목록과 전후 인벤토리는 비공개 영수증 디렉터리의 `plugins-baseline.json`, `skills-baseline.json`, `home.before-catalog.tsv`, `home.after-catalog.tsv`.
- 초기화 전, 첫 기동 전후, 로그인·모델 전환·턴 직후, 종료 후의 파일 목록을 비교한다. 세션마다 상대경로, 생성·변경·삭제, 크기와 관련 턴을 남긴다. 무시되는 파일도 관찰 목록에 포함하고, 비밀이나 대화 원문을 담은 파일은 본문 대신 로컬 목록에 남긴다. 기본 검수 결과와 추적할 설정 변경을 두 번째 커밋에 기록한다.
- 새 리포의 루트 `AGENTS.md`에서 직접 실행·정지, 설정 변경 검토, 파일 관찰, Git 커밋 경계를 관리한다. 여름 리포에서는 운영 지침 구조와 직접 실행 사례를 참고한다.

## 기본 검수 뒤

- `~/.openclaw` 운영 리포의 개인 GitHub private 원격 `openclaw.junghanacs.com`을 연결했다. Git은 운영 문서·메뉴만 추적한다. 모델 전환 행은 운영 리포의 `VALIDATION.md`에 기록한다.
- OpenClaw 내장 스킬을 먼저 사용하고, 필요한 ClawHub 스킬과 개인 스킬은 하나씩 추가해 검수한다. Codex app-server 비교와 Android 앱은 독립 후속이다. Telegram은 필요할 때 한 세션을 연결하는 옵션으로 둔다.
- 직접 실행 검수 뒤 Gateway와 전용 Cloudflare connector의 부팅·재시작 방식을 결정한다. 버전마다 순정 설치와 같은 검수를 반복할 수 있도록 절차를 운영 리포에 옮기고, 선별 복원을 설치·복원 스킬의 후속으로 둔다.
- 이관 완료를 확인할 때까지 기존 OpenClaw 문서·설정·스크립트·Docker 보존본을 유지한다. 새 운영 리포의 `AGENTS.md`에는 고정 커밋의 참고 링크를 둔다.
- 이관 완료 판단은 새 리포에서 웹·Gateway·설정 추적·복귀 절차를 운영할 수 있고 기존 자산에 남은 사용처를 파악했는지에 둔다. 완료 확인 뒤 nixos-config에 남은 OpenClaw 문서·기록, Docker 참조본, 구 `run.sh` 항목, 미사용 Nix 유닛·Entwurf 및 방화벽 전용 설정을 대상으로 정리한다. 실제 호스트 의존성과 복귀용 Docker 데이터는 적용 또는 폐기 전에 대조한다.

## 우선 접속 경계 — Cloudflare Zero Trust

- 2026-11-29 22:00 KST 전후 적용: GLG 승인 exact 이메일 1개 + **168h**. scoped CLI 정확 dry-run → 전용 Access 앱 `OpenClaw Oracle`과 전용 `allow` 정책을 먼저 적용·재조회(`168h`, 정책은 앱 상속, 단일 exact email, 지정 IdP). 계정 전역 설정은 변경하지 않았다. 발급된 실제 브라우저 토큰의 TTL은 로그인 검수 시 확인할 항목이다.
- 이후 전용 local-managed `oracle-openclaw`를 생성했다. connector의 `~/.cloudflared/oracle-openclaw.yml`·자격 파일은 0600, 유일 ingress는 승인 host → `127.0.0.1:18790`이며 Access JWT team/AUD 검증 필수 및 나머지 404, `cloudflared tunnel ingress validate` 통과. 전용 tmux `oracle-openclaw-connector`에서 edge 등록 4개 확인 후 proxied CNAME 적용·재조회. 계정/정책/cred 및 HTTP 원본 영수증은 비공개 `/var/tmp/oc-cf-preview.1sZwdefc/`.
- 최초 로컬 리졸버는 이전 NXDOMAIN을 반환했으나 공용 1.1.1.1/8.8.8.8은 새 edge A 응답. origin 정지 중에도 공용 edge의 HTTPS `/`·`/health`와 WSS Upgrade는 Access 로그인 302였다.
- 22:16 KST Web 복구: 기존 Access/Tunnel을 그대로 둔 채 11.12 tagged [Cloudflare 가이드](https://github.com/openclaw/openclaw/blob/v2026.11.12/docs/gateway/cloudflare-access.md)를 보고 `gateway.bind=loopback`, `port=18790`, 정확한 `publicOrigin`, `trustedProxies=[127.0.0.1/32]`, `auth.mode=token`만 batch dry-run 후 반영. `publicOrigin`을 Control UI 기본 origin으로 쓴다. 가이드의 헤더 기반 trusted-proxy auth나 Access bypass는 사용하지 않는다. 비공개 변경 전 config와 batch 영수증은 `/var/tmp/openclaw-1112-start.D9TnBcQK/`에 있다.
- 현재 `~/.openclaw/run.sh`는 0600 토큰 파일을 읽어 프로세스 환경으로 전달한다. tmux `oracle-openclaw-gateway`가 18790 루프백에서 실행 중이며 로컬 `/health` 200과 RPC 정상, 18789 비리스닝, 구 Docker stop/no를 확인했다. origin 기동 뒤 비로그인 root/health/WS는 모두 Access 로그인 302였다. GLG가 휴대폰 브라우저로 Access와 Web Control UI 연결을 확인했다. Android 네이티브 앱과 발급 토큰 TTL은 미검증이다.

- 읽기(21:52–21:54 KST): exact `openclaw.junghanacs.com` DNS 및 zone apex wildcard DNS 없음, 일치 Access 앱 및 별도 hostname route 없음. 기존 self-hosted Access 앱 3개, 계정 IdP 1개; 운영 앱 기존 정책은 명시 이메일 allow. piharness의 service-token 정책은 별도 선례이며 이 호스트에 복제하지 않는다. 로컬 관리 터널 aions/RDP/sorge를 재사용·변경하지 않는 전용 `oracle-openclaw` 안. `18789`, `18790` 모두 미리스닝, OpenClaw용 Serve 루트 `/`는 `127.0.0.1:18789`에만 매핑.
- 1) 앱 `OpenClaw Oracle` (`self_hosted`, 정확한 호스트 전체 경로, 계정의 기존 IdP, 승인 168h)과 전용 `allow` 승인 identity만(기본 거부, bypass·everyone·service-token 없음). 앱과 정책을 다시 읽어 일치할 때만 다음 단계.
- 2) 전용 로컬관리 Tunnel, 이 호스트의 `http://127.0.0.1:18790` 한 항목 + `http_status:404` 기본. Connector의 Access JWT 검증(`originRequest.access.required`, 계정 team 및 해당 앱 AUD)을 사용하고 자격 파일은 Git 밖 0600. 실제 connector credential 발급·전달 경로와 수명은 승인 창에서 지정한다. `cloudflared tunnel ingress validate`는 예시 config 통과. 기존 터널 설정은 건드리지 않는다.
- 3) `openclaw.junghanacs.com`의 proxied CNAME → 전용 tunnel UUID `cfargotunnel.com` (auto TTL). Access 앱, 전용 정책, 로컬관리 tunnel, DNS의 CLI `--dry-run`은 요청 형태만 확인. 테스트 identity/ID/secret은 preview 자리표시자이며 실제 권한·실행 승인 증거가 아니다. 비공개 preview 디렉터리 `/var/tmp/oc-cf-preview.1sZwdefc/`.
- 4) **Gateway 기동 전** 쿠키/토큰 없는 HTTPS·WSS가 origin에 닿지 않는지 검증(Access 로그인 redirect 또는 거부, 101/앱 응답 아님). 이후 `--bind loopback --port 18790`, Gateway token·device pairing 유지. 필요한 정확한 `https://openclaw.junghanacs.com` Control UI origin 및 좁은 loopback trusted proxy만 검토하며 trusted-proxy auth 전환/와일드카드 금지. Web: Access → Gateway 인증 → WS/기본 턴. Android: 설치 앱에서 Access 통과와 TLS/WSS + pairing/실턴/재연결을 따로 검수. Tagged Android 문서는 WSS와 Gateway 인증을 설명하지만 Access 상호운용을 보증하지 않는다. Access 로그인 처리 불가면 Android 단계 보류, 공개·우회 금지.
- 5) GLG Web 양성 확인 후 구 Caddy `claw.junghanacs.com` 블록만 제거. 22:25 KST `caddy validate` 및 동일 inode mount에서 `caddy reload`; 기존 Caddy PID/start/restart count 동일, live admin JSON에서 구 host/18789 upstream 없음. 기존 claw 302→TLS/HTTP 미응답(000), 인접 9개 점검은 전후 동일. 새 18790 health와 Access root/WSS 302도 유지. 복귀 전 config 및 active JSON·before/after HTTP는 `/var/tmp/openclaw-retire-old.9AhFAWfR/`에 보존; 복귀 승인 시 원래 Caddyfile 내용과 live config를 검증 후 reload.
- 6) Serve의 기존 HTTPS 443 `/` → `http://127.0.0.1:18789` 단독 매핑은 system-84에서 남았다. 22:39 KST에 GLG가 지정한 한 명령만 허용하는 임시 `NOPASSWD` 후보(`1amsagy…`)를 활성화해 대상 확인 뒤 `tailscale serve --https=443 --set-path=/ off`를 실행했다. 같은 권한에서 `serve reset`이 허용되지 않는 것도 확인했다. 기존 `yhr4z9wp…` 구성으로 다시 전환해 system-86을 활성화했고, 임시 규칙을 소스에서도 제거했다. `serve status --json`은 `{}`, tailnet Running/Online, Gateway·connector·tailscaled·Docker·sshd PID 동일, 18790 health 200 및 Cloudflare 미인증 Access 302를 확인했다. 복귀가 필요하면 승인 후 해당 매핑 한 건을 재등록한다.
- 7) GLG 지시로 22:34 KST 검증된 `yhr4z9wp…`를 `nixos-rebuild switch --store-path … --no-reexec`로 적용했다(rc 0, system-84, 직전 system-83). 활성 세대에서 `tailscale-openclaw-node`와 sudoers 항목이 사라졌다. tailscaled·Docker·sshd와 Gateway·connector tmux PID는 동일했고, tailnet Online, 18790 health 200, Cloudflare 미인증 Access 302를 확인했다. 전환 중 D-Bus를 reload했고 polkit·accounts-daemon을 재시작했다.

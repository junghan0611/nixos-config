# NEXT — #18 Oracle OpenClaw 네이티브 운영 분리

[#18](https://github.com/junghan0611/nixos-config/issues/18) · [초기 설치·접속 검수 및 Docker 복귀점](https://github.com/junghan0611/nixos-config/blob/de0ae50c3a2d70ce54b76bdcdd2a0520d12df1b8/NEXT--18-openclaw-native.md)

# RAIL — 현재 좌표

- [x] **1. 순정 설치 경로 결정과 초기 기준점** — Oracle 호스트 Node/npm, 실제 HOME, 직접 실행.
- [x] **2. 기존 Docker 정지·보존과 네이티브 접속 분리** — 전용 Cloudflare Web 경계, 구 Caddy/Serve OpenClaw 접속 경로 퇴역.
- [x] **3. 기본 봇 검수와 네이티브 운영 리포** — GPT·Claude Web 전환 관측, 별도 운영 메뉴·이력.
- [x] **4. 문서·운영자 스킬 정본 이관** — 목적지 원격과 파일·수동 발견 경로 검수, 호스트 가이드와 기존 Docker 이력 분리.
- [ ] **5. 운영 검수 및 남은 호스트 의존성** ← CURRENT: 네이티브 운영 리포의 `NEXT.md`에서 별도 승인과 실제 검수 범위를 확인한다.

# NOW

- Current: 네이티브 OpenClaw 운영 문서와 스킬은 Oracle `~/.openclaw/AGENTS.md`에서 시작한다. 이 리포는 Node/npm·PATH, SSH·connector, 호스트 재부팅, 정지한 Docker 복귀 의존성을 맡는다.
- Next: 런타임 후속은 `~/.openclaw/NEXT.md`로 간다. 호스트에서 기존 선언·도구의 퇴역이 필요하면 [Docker 색인](docs/openclaw-legacy.md)의 소비자와 복귀점을 다시 대조한 뒤 GLG의 별도 범위 승인을 받는다.
- Blocker: 네이티브 Gateway의 버전별 유휴·hold 해제 절차가 검증되기 전에는 가동 중인 상태에서 계획 재부팅을 진행하지 않는다. 미확인 소비자와 로컬 전용 민감 도구는 현 위치에 보존한다.
- Read: [Oracle 호스트 계약](ORACLE.md), [Oracle 재부팅](.claude/skills/oracle-reboot/SKILL.md), `~/.openclaw/AGENTS.md` 및 `OPERATIONS.md`.
- Do not touch: `~/openclaw`와 Docker 상태·설정은 재초기화·삭제·병합하지 않는다. 스킬 이관은 라이브 배포, 새 모델 턴, 버전업 또는 main 병합 승인이 아니다.

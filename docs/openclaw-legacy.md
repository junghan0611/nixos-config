# Oracle의 기존 Docker OpenClaw 자료

이 페이지는 **정지 보존한 Docker 배포의 색인**이다. 네이티브 운영은 Oracle의 `~/.openclaw/AGENTS.md`, 호스트 운영은 [ORACLE.md](../ORACLE.md)가 맡는다. Docker용 명령, 설정, 포트, 모델, 스키마, 이미지 절차를 현재 네이티브 운영에 재사용하지 않는다.

| 기존 자료 | #18 전환 기준 원문 |
|---|---|
| 호스트·컨테이너 경계, workspace git, 모델 및 배포 | [고정 원문](https://github.com/junghan0611/nixos-config/blob/de0ae50c3a2d70ce54b76bdcdd2a0520d12df1b8/ORACLE.md) |
| 자동화 목록 및 Utility | [고정 원문](https://github.com/junghan0611/nixos-config/blob/de0ae50c3a2d70ce54b76bdcdd2a0520d12df1b8/docs/openclaw-automations.md) |
| 깨움 설계 | [고정 원문](https://github.com/junghan0611/nixos-config/blob/de0ae50c3a2d70ce54b76bdcdd2a0520d12df1b8/docs/openclaw-wake.md) |
| 장애·함정·복귀 선례 | [고정 원문](https://github.com/junghan0611/nixos-config/blob/de0ae50c3a2d70ce54b76bdcdd2a0520d12df1b8/docs/openclaw-gotchas.md) |
| 당시 upstream 소스 좌표 | [고정 원문](https://github.com/junghan0611/nixos-config/blob/de0ae50c3a2d70ce54b76bdcdd2a0520d12df1b8/docs/openclaw-reference-map.md) |
| Entwurf 책상 및 제한 SSH 운용 | [고정 원문](https://github.com/junghan0611/nixos-config/blob/de0ae50c3a2d70ce54b76bdcdd2a0520d12df1b8/docs/openclaw-entwurf-desk.md) |
| Telegram 그룹·토픽 | [고정 원문](https://github.com/junghan0611/nixos-config/blob/de0ae50c3a2d70ce54b76bdcdd2a0520d12df1b8/docs/openclaw-telegram-topics.md) |
| OpenClaw 운영 스킬 | [고정 원문](https://github.com/junghan0611/nixos-config/blob/de0ae50c3a2d70ce54b76bdcdd2a0520d12df1b8/.claude/skills/openclaw/SKILL.md) |
| Docker 업데이트 스킬과 도구 | [고정 원문](https://github.com/junghan0611/nixos-config/blob/de0ae50c3a2d70ce54b76bdcdd2a0520d12df1b8/.claude/skills/openclaw-update/SKILL.md) |
| Docker용 재부팅 유휴 게이트 예시 ([회귀 검증용 사본](openclaw-legacy-reboot.md)) | [고정 원문](https://github.com/junghan0611/nixos-config/blob/de0ae50c3a2d70ce54b76bdcdd2a0520d12df1b8/.claude/skills/oracle-reboot/SKILL.md) |
| 순정 설치부터 구 접속 경로 퇴역 및 Docker 복귀점 | [고정 원문](https://github.com/junghan0611/nixos-config/blob/de0ae50c3a2d70ce54b76bdcdd2a0520d12df1b8/NEXT--18-openclaw-native.md) |

## 남겨 둔 소비자와 경계

- `~/openclaw`는 비공개 Docker 운영 리포·복귀 데이터다. 그 AGENTS/README의 이전 ORACLE.md 항목은 위의 고정 원문을 뜻한다. [공개 Docker 참조본](../docker/openclaw/)과 실제 배포 설정은 별개이며, 현재 자료는 회수하거나 덮어쓰지 않는다.
- [run.sh](../run.sh)의 Docker용 터널(`t`), 재시작(`r` 중 OpenClaw 항목), 페어링(`a`), 배포(`k`), 턴·모델 감시(`w/W`)는 네이티브 지원이 아니다. 특히 `k`의 source는 agent-config의 `skills/`이며 구 Docker의 `config/workspace*/skills`와 `config/claude-skills`가 대상이다. 네이티브 workspace의 링크나 발견 설정을 이 메뉴로 쓰지 않는다.
- `scripts/turnwatch.sh`, `scripts/model-demotion-check.sh`, Docker 업데이트 verifier, 기존 Nix 모듈·SSH·방화벽 선언은 보존한다. Oracle 사전 수집의 기존 Docker inspect와 자동화 문서 해시는 복귀 증거일 뿐 네이티브 health·자동화 상태의 검수 결과가 아니다.
- 저장소 로컬 Pi와 Claude Code의 발견 경로는 `.pi/settings.json`의 `../.claude/skills`와 `.claude/skills`다. 비공개 로컬 스킬은 공개 이관 대상이 아니며 소유자가 별도로 검수하기 전까지 원위치 보존한다. 미확인 외부 소비자는 이동·삭제·재배포하지 않는다.

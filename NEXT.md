# NEXT.md — 다음 할 일

현재 운영은 [AGENTS.md](AGENTS.md), 호스트 이력은 [ROADMAP.md](ROADMAP.md), 릴리즈는 [CHANGELOG.md](CHANGELOG.md). 11월 Docker 운영·RDP·재부팅 원문은 `git show 00998a0:NEXT.md`에 보존한다. 옛 목록의 미검증 항목을 완료로 판정하지 않는다.

## RAIL — 우선 확인할 것

1. **공용 Node 26 선택기:** Oracle 적용 확인. 다른 기기는 평소 정규 적용 때 기본 `node` 24와 opt-in `node26`·`with-node26`을 각각 확인한다. Node 24 보안 패치는 공용 핀 갱신으로 따로 검토한다.
2. **Oracle:** 26.11 부팅·주요 서비스 복구는 완료. RDP의 실제 로그인·재접속은 아래 별도 검수. Umami 업그레이드는 현재/목표 버전, PostgreSQL 백업·복원, 집계 검증을 갖춘 별도 창으로 진행한다. Remark42는 그 작업에 포함하지 않는다.
3. **공용 구성과 저장공간:** 관리 기기의 실제 사용 경로를 확인하고, 사용하지 않는 데이터는 [퇴역 절차](docs/data-retirement.md)에 따라 정확한 집합을 따로 승인한다.

## 기기·공용 구성

- Cyborg: GPU 추론·CUDA 캐시, 절전 복귀 뒤 NVMe, Wi-Fi·오디오/Teams·NVIDIA DP를 확인한다. 다음 ISO 때 XFCE 잠금 방지·오프라인 설치를 실검수한다. [CYBORG.md](CYBORG.md)
- Cyborg Claude Desktop: 적용은 GLG와 조율한다. i3에서 실제 로그인과 재실행 후 로그인 유지, Fcitx5 한글 조합을 검수한다.
- ThinkPad: 적용 상태와 계속 검수할 기기인지부터 재확인한다. Sway 실험은 i3 기본을 유지하고 별도 테스트 기기를 정한 뒤 진행한다.
- NUC: `/nix` 이관과 XFCE 대체 부팅은 보류. 다음 큰 전환 전 용량과 현재 선언을 재확인한다. Tower 폴더 이관은 용량 측정과 dry-run부터 한다.
- Laptop: 실제 SSH 키 접속과 공용 SSH 정책 상속을 확인한다. ChatGPT Linux 앱의 `~/.codex` 공유와 캐시 정리, Ghostty SSH/terminfo 및 전용 핀 유지 여부는 다음 버전 검수에서 확인한다.
- 추가 사용자: [비활성 초안](docs/additional-users.md)과 `tests/additional-users.nix`를 검토한다. 계정 생성·기존 운영자 변경은 별도 승인이다.
- 프로젝트 핀은 [nixpkgs-audit](.claude/skills/nixpkgs-audit/SKILL.md)로 재측정한다. TDLib·Herdr·Node 26 전용 핀을 일괄 변경하지 않는다.

## Oracle 호스트·공개면

- [#14 RDP](https://github.com/junghan0611/nixos-config/issues/14): `run.sh R` → 실제 로그인·재접속, DISPLAY/XAUTHORITY 초기화와 로그아웃 후 상태, 알림 데몬 중복 및 HM PATH를 확인한다. 일반 호스트 부팅 성공을 RDP 로그인 성공으로 보지 않는다. `/home/browser`·이전 Chrome 프로필·connector 설정은 별도 승인 전 보존. [운영 절차](ORACLE.md#55-공유-gui-작업실--rdp-14)
- 다음 정비는 [oracle-reboot](.claude/skills/oracle-reboot/SKILL.md) 절차로 새 기준선을 수집한다. 현재·실제 부팅·사용 가능한 복귀 세대를 보호하고 부분 승인으로 `run.sh C` 전체를 돌리지 않는다.
- Caddy 바인딩과 bind-mount 갱신, map 로그인, ax 스니펫, Forge 백업 확인은 각 서비스의 실제 경로를 다시 잰 뒤 따로 진행한다. 옛 보안 관측(Copilot 토큰·공개면)은 `00998a0:NEXT.md`를 근거로 현재 유효 여부와 소유자를 먼저 확인한다.
- [#11](https://github.com/junghan0611/nixos-config/issues/11) 이후 웹 퍼블리시 7·8단계는 보류. [homepage#2](https://github.com/junghan0611/homepage/issues/2)·[#3](https://github.com/junghan0611/homepage/issues/3)와 접근 정책·복귀 경계를 대조하기 전 Caddy·Authelia·DNS를 철거하지 않는다.

## 데이터와 OpenClaw 소유권

- `~/repos/gh/session`을 Oracle에서 줄이려면 agent-config·Andenken과 현재 소비 경로, Annex 키·콘텐츠, Cyborg/독립 저장 사본을 대조하고 표본 복원부터 한다. Git 원격이나 과거 매니페스트만으로 현재 콘텐츠 복구를 가정하지 않는다. 원본 이동·drop·재색인은 별도 승인이다.
- 장기 보존은 [데이터 퇴역 절차](docs/data-retirement.md)로 관리한다. 옛 SDK 백업·worktree·검수 자료·laptop의 비정본 password-store는 삭제 전 원본성과 복구점을 확인한다.
- 네이티브 OpenClaw의 모델·채널·자동화·Android·TUI 검수는 Oracle `~/.openclaw/AGENTS.md`와 해당 리포의 `NEXT.md`를 따른다. [#18](https://github.com/junghan0611/nixos-config/issues/18)은 완료. 이전 [#13](https://github.com/junghan0611/nixos-config/issues/13)·[#17](https://github.com/junghan0611/nixos-config/issues/17) 문맥은 이력으로 참조하며 옛 지시를 현행에 재적용하지 않는다.
- 정지 Docker 및 복귀 자산의 정본은 [고정 이력과 복귀 자료](docs/openclaw-legacy.md). 구 메뉴·검증 스크립트나 상태는 이 문서 정리로 퇴역시키지 않는다.
